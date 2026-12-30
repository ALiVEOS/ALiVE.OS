#include "\x\alive\addons\sys_profile\script_component.hpp"
SCRIPT(profileSpawner);

/* ----------------------------------------------------------------------------
Function: ALiVE_fnc_profileSpawner

Description:
Executes queued profile spawn and despawn transitions. Profile selection and
queue population are owned by profile activators and the activation
coordinator.

Notes:
    - Processes at most one pending despawn per frame
    - Paces spawns server-wide: after each profile, waits one smooth-spawn
      interval per unit and vehicle it brings out
    - Holds a profile it spawned for ALiVE_despawnHold seconds (90) before it
      may be despawned
    - Validates queue entries immediately before executing them
    - A profile that cannot get an Active Limiter slot stays queued and virtual;
      freed slots go to the queued profile nearest a spawn source, or with
      Share Places between Players on to the player with the fewest groups up.
      A waiting enemy group on its way to a player goes before them all

Parameters:
HashMap - Profile activation coordinator

Returns:
Nil

Author:
SpyderBlack723
Jman
---------------------------------------------------------------------------- */

params ["_coordinator"];

private _claimState = _coordinator get "claimState";
private _activators = _claimState select 0;
private _completedIterations = _claimState select 1;
private _claimCounts = _claimState select 2;
private _profilesById = [MOD(profileHandler),"profilesById"] call ALiVE_fnc_hashGet;

// A group counts as active only once its last man is in, and the spawn sleeps
// one smooth-spawn interval per man, so a freshly dispatched group is invisible
// to the active count for a moment. Left uncounted, a single free slot would
// let one group through every interval until the first of them finished. What
// is in flight is tracked here and counted against the limit below.
//
// The value is a DEADLINE, not the dispatch time: the wait is one interval per
// man and the interval is a free-text setting with no upper bound, so a fixed
// timeout expires while a big group on a slow setting is still spawning, and
// the cap is then overshot by one for every such group. The deadline is worked
// out once, where the group is in hand, so this runs without a lookup.
//
// Pruned before the queue sweep rather than inside the spawn block, so the
// sweep and the waiting count below both read an honest map on every frame.
private _pendingSpawns = _coordinator getOrDefault ["pendingSpawns",createHashMap,true];

{
    private _pendingProfile = _profilesById get _x;

    if (isNil "_pendingProfile") then {
        _pendingSpawns deleteAt _x;
    } else {
        // "locked" brackets the whole spawn: it goes on before the first man is
        // made and comes off after the group has been registered active, so
        // while it is set the group really is on its way in and cannot be
        // counted any other way yet. Trust that over the deadline, because a
        // spawn runs scheduled and shares a small per-frame budget with every
        // other one, so on a busy mission start it takes considerably longer
        // than the sleeps inside it.
        private _deadline = _pendingSpawns get _x;
        private _spawning = [_pendingProfile,"locked",false] call ALiVE_fnc_hashGet;

        // The deadline is still the get-out, and the wider one is there because
        // something other than a spawn can hold that lock. A held lock must not
        // keep a slot reserved for the rest of the mission.
        if (
            (!_spawning && {((_pendingProfile select 2) select 1) || {time > _deadline}}) ||
            {time > (_deadline + 60)}
        ) then {
            _pendingSpawns deleteAt _x;
        };
    };
} forEach (keys _pendingSpawns);

///////////////////////////////////////
//          Despawn Profiles
///////////////////////////////////////

// When each profile this spawner dispatched went out, for the despawn hold below. A group killed while
// active never comes back through the despawn queue, so expired entries are cleared every half minute.
private _spawnedAtByID = _coordinator getOrDefault ["spawnedAt",createHashMap,true];
private _despawnHold = missionNamespace getVariable ["ALiVE_despawnHold", 90];

if (time > (_coordinator getOrDefault ["spawnedAtPrunedAt",0]) + 30) then {
    _coordinator set ["spawnedAtPrunedAt",time];
    {
        if (time - (_spawnedAtByID get _x) >= _despawnHold) then { _spawnedAtByID deleteAt _x };
    } forEach (keys _spawnedAtByID);
};

private _despawnQueue = _coordinator get "despawnQueue";

if !(_despawnQueue isEqualTo []) then {
    private _despawnEntry = _despawnQueue select 0;
    _despawnEntry params ["_profileID","_despawnIterations"];

    private _allActivatorsAdvanced = true;

    {
        private _activatorID = _x get "id";
        private _queuedIteration = _despawnIterations get _activatorID;

        if (isNil "_queuedIteration") then {
            _queuedIteration = 0;
        };

        if (
            (_completedIterations get _activatorID) <=
            _queuedIteration
        ) exitWith {
            _allActivatorsAdvanced = false;
        };
    } forEach _activators;

    if (_allActivatorsAdvanced) then {
        _despawnQueue deleteAt 0;

        // Despawn hold: a group put away seconds after it spawned was paid for twice, and a player moving
        // along the edge of the spawn ring (a helicopter circling a town, the worst case on KH 13 Nov) had
        // the same groups spawning and despawning together. Anything spawned less than the hold time ago
        // stays out; the next round of claims offers it again once the hold has run.
        private _spawnedAt = _spawnedAtByID get _profileID;
        // an active group with every man deleted (see the coordinator) goes now, claimed or held or not (#1178)
        private _ghostProfile = _profilesById get _profileID;
        private _isGhost = {
            // every man of an active entity profile deleted: none killed (a kill takes him off the list), none left alive
            // or dead, and not a spawn that left gaps of its own or a player's group
            private _d = _this select 2;
            (_d select 5) == "entity" && {_d select 1} && {(_d select 21) isNotEqualTo []} && {((_d select 21) findIf { !isNull _x }) < 0}
            && {!([_this, "spawnIncomplete", false] call ALIVE_fnc_hashGet)} && {!([_this, "isPlayer", false] call ALIVE_fnc_hashGet)}
        };
        private _ghost = !isNil "_ghostProfile" && {_ghostProfile call _isGhost};
        // Not while the Active Limiter is turning groups away: a held group nobody is near would keep a
        // slot from one next to a player.
        // Nor while Auto Pause is putting groups away on an empty server: nobody is there to see one come straight
        // back, and the profile system waits on them before it pauses (a minute more, 19 Nov).
        private _held = !_ghost && {!isNil "_spawnedAt"} &&
            {time - _spawnedAt < _despawnHold} &&
            {(_coordinator getOrDefault ["limiterFullSince",0]) == 0} &&
            {isNil "ALiVE_main_PAUSEMODULES_PAUSED"};

        if (!_held && {_ghost || {isNil {_claimCounts get _profileID}}}) then {
            _spawnedAtByID deleteAt _profileID;
            private _profile = _profilesById get _profileID;

            // Share Places between Players: a guard let go a moment ago that is in a fight by now, or near or in sight of a
            // player, stays where it is
            if (
                !_ghost && {!isNil "_profile"} &&
                {missionNamespace getVariable ["ALiVE_fairShare",false]} &&
                {(_profile select 2) select 1} &&
                {_profileID in (missionNamespace getVariable ["ALiVE_fairLetGo",createHashMap])}
            ) then {
                private _at = _activators findIf { (_x get "id") isEqualTo "playerProximity" };
                if (_at > -1 && {[_activators select _at,"fairKeep",_profile select 2] call ALiVE_fnc_profileActivatorPlayerProximity}) then { _profile = nil };
            };

            // the same for one that was to make room for an enemy on its way to a player
            if (!_ghost && {!isNil "_profile"} && {(_profile select 2) select 1} && {_profileID in ALiVE_madeRoom}) then {
                if !([_coordinator,"quiet",_profile select 2] call ALiVE_fnc_profileActivationCoordinator) then { ALiVE_madeRoom deleteAt _profileID; _profile = nil };
            };

            if (!isNil "_profile") then {
                private _profileData = _profile select 2;
                private _leader = _profileData select 10;

                // Preserve the current rule: airborne profiles do not despawn.
                if ((getPos _leader) select 2 < 3) then {
                    if ((_profileData select 5) == "entity") then {
                        [_profile,"despawn"] call ALiVE_fnc_profileEntity;
                    } else {
                        private _vehicleAssignments = [_profile,"vehicleAssignments"] call ALiVE_fnc_hashGet;

                        if (
                            isNil "_vehicleAssignments" ||
                            {(_vehicleAssignments select 1) isEqualTo []}
                        ) then {
                            [_profile,"despawn"] call ALiVE_fnc_profileVehicle;
                        };
                    };
                };
            };
        };
    };
};

///////////////////////////////////////
//        Sweep the Spawn Queue
///////////////////////////////////////

// Nothing leaves this queue except through this function. While the Active
// Limiter is full nothing is popped, so a queue that only ever lost its head
// would silt up with every profile that wandered into range and then died or
// walked out of it. Walk a few entries from a rotating cursor every frame
// instead, so stale entries anywhere in the queue are gone within seconds and
// the count reported below is the real one.
private _spawnQueue = _coordinator get "spawnQueue";
private _spawnQueueMembership = _coordinator get "spawnQueueMembership";
private _sweepCursor = _coordinator getOrDefault ["spawnQueueSweepCursor",0];
private _sweepChecksRemaining = 10 min (count _spawnQueue);

while {
    _sweepChecksRemaining > 0 &&
    {_spawnQueue isNotEqualTo []}
} do {
    if (_sweepCursor >= count _spawnQueue) then {
        _sweepCursor = 0;
    };

    private _profileID = _spawnQueue select _sweepCursor;

    private _profile = if (isNil {_claimCounts get _profileID}) then {
        nil
    } else {
        _profilesById get _profileID
    };

    // In flight counts as gone from the queue. A dispatched group clears its
    // membership before it finishes spawning, so the next activator pass puts
    // it straight back in while it is still inactive. Left there it would
    // inflate the waiting count in the report and push the selection below
    // into nearest-first when arrival order would have done.
    if (
        isNil "_profile" ||
        {(_profile select 2) select 1} ||
        {!isNil {_pendingSpawns get _profileID}}
    ) then {
        _spawnQueue deleteAt _sweepCursor;
        _spawnQueueMembership deleteAt _profileID;
    } else {
        _sweepCursor = _sweepCursor + 1;
    };

    _sweepChecksRemaining = _sweepChecksRemaining - 1;
};

_coordinator set ["spawnQueueSweepCursor",_sweepCursor];

// read by the player activator while places are shared between players: what is on its way in, when each group came in
// and since when the Active Limiter has been turning groups away
if (missionNamespace getVariable ["ALiVE_fairShare",false]) then {
    ALiVE_fairPending = _pendingSpawns;
    ALiVE_fairSpawnedAt = _spawnedAtByID;
    ALiVE_fairFullSince = _coordinator getOrDefault ["limiterFullSince",0];
};

// Enemy groups on their way to a player, looked at once a second while anyone waits (#1393). A look that isn't finished goes on
if (
    count (_coordinator getOrDefault ["approachLook",[]]) > 0 || {
        time - (_coordinator getOrDefault ["approachAt",-1e9]) >= 1 &&
        {_spawnQueue isNotEqualTo [] || {count ALiVE_approachHold > 0} || {count ALiVE_madeRoom > 0}}
    }
) then { [_coordinator,"approach"] call ALiVE_fnc_profileActivationCoordinator };

// Contention can end by the queue draining rather than by a slot freeing, and
// the block below never runs on an empty queue, so clear the settle timer here.
if (
    _spawnQueue isEqualTo [] &&
    {(_coordinator getOrDefault ["limiterFullSince",0]) != 0}
) then {
    _coordinator set ["limiterFullSince",0];
};

///////////////////////////////////////
//          Spawn Profiles
///////////////////////////////////////

private _lastProfileSpawnedTime = _coordinator get "lastSpawnTime";

// #1027: Smooth Spawn does two jobs and 0 suits one of them and never this one. At 0 the
// per-man sleep gives an instant spawn, which somebody may well want, but the test below
// is then true on every frame and the whole selection runs on all of them. That scan was
// measured at 1.52 ms: half a percent of CPU once per 0.3 s, nearer 8 percent of a 20 ms
// frame every frame. The floor is on the SELECTION only, so a deliberate 0 keeps its
// instant per-man spawn and just stops rebuilding the queue dozens of times a second.
// At 0.05 s that is one frame at 20 fps, so nobody watching can tell.
//
// The gap after a dispatch is one Smooth Spawn interval per man in the group (and per vehicle it brings),
// so the server makes one unit per interval whatever is queued. It used to be one interval per GROUP while
// each group spawned its own men an interval apart, so ten queued groups made ten men every interval: the
// 25-35 AI bursts behind the KH frame drops (13 Nov). A short floor keeps a deliberate 0 working as above.
if (
    _spawnQueue isNotEqualTo [] &&
    {time - _lastProfileSpawnedTime > ((ALiVE_smoothSpawn max 0.05) max (_coordinator getOrDefault ["spawnGap",0]))}
) then {
    // The limit counts active groups only. Vehicle profiles never enter
    // entitiesActive, so they neither count toward it nor free a slot.
    private _activeLimiter = [MOD(profileSystem),"activeLimiter"] call ALiVE_fnc_profileSystem;
    private _activeEntityCount =
        count ([MOD(profileHandler),"getActiveEntities"] call ALiVE_fnc_profileHandler) +
        count _pendingSpawns;
    private _freeSlots = _activeLimiter - _activeEntityCount;

    ///////////////////////////////////////
    //   Report Profiles Held Back
    ///////////////////////////////////////

    // A group that reached the front of the queue while the Active Limiter was
    // full used to be thrown away. Now it waits, virtual, and the nearest
    // waiting profile takes each slot as one frees up. Anyone tuning placement
    // density still needs to know the limiter is why a group has not appeared.
    //
    // The thing worth reporting is CONTENTION, not an instant with no free
    // slot. A running mission frees a slot every second or two as groups die
    // or walk out of range and fills it on the next frame, so a test for zero
    // free slots restarts the settle below every time and the line never
    // prints while a hundred groups wait. More queued than there is room for
    // is the real condition, and it is the same test the selection uses.
    private _contended = count _spawnQueue > _freeSlots;

    if (_contended) then {
        private _heldSince = _coordinator getOrDefault ["limiterFullSince",0];

        if (_heldSince isEqualTo 0) then {
            _heldSince = time;
            _coordinator set ["limiterFullSince",time];
        };

        // Two seconds before the first line, so a brief spike on a busy
        // frame says nothing, then at most one line every ten seconds.
        if (
            time - _heldSince >= 2 &&
            {time - (_coordinator getOrDefault ["limiterLastReport",-100000]) >= 10}
        ) then {
            ["ALIVE_fnc_profileSpawner - more profiles are in range than the Active Limiter allows: %1 waiting to spawn, against a limit of %2 group(s). They stay virtual and take slots as they free up, nearest to a player first. Raise the Active Limiter on the Virtual AI System module if you want more of them active at once.",
                count _spawnQueue, _activeLimiter] call ALiVE_fnc_dump;

            _coordinator set ["limiterLastReport",time];
        };
    } else {
        if ((_coordinator getOrDefault ["limiterFullSince",0]) != 0) then {
            _coordinator set ["limiterFullSince",0];
        };
    };

    // Share Places between Players: one called in for an enemy near it, or that a player joined or watches, with no guard able to
    // make room for it, comes in one over the limit. Never more than one at a time on top of what is up: the next waits until
    // the last one is gone or the count is back within the limit. The count can already be over it, as a joining player's group
    // counts too, and that mustn't keep out a guard with an enemy on it
    // The same for an enemy group on its way to a player that no quiet group could make room for
    private _overID = "";
    private _approach = _coordinator getOrDefault ["approach",createHashMap];
    private _approachOrder = _coordinator getOrDefault ["approachOrder",[]];
    private _fnc_canGo = {
        params ["_id"];
        private _profile = _profilesById get _id;
        _id in _spawnQueueMembership && {!(_id in _pendingSpawns)} && {!isNil {_claimCounts get _id}} && {!isNil "_profile"}
            && {!((_profile select 2) select 1)} && {!([_profile,"locked",false] call ALiVE_fnc_hashGet)}
    };
    if (_freeSlots >= 0) then { ALiVE_fairOver = "" };
    if (_freeSlots <= 0 && {_approachOrder isNotEqualTo [] || {missionNamespace getVariable ["ALiVE_fairShare",false]}}) then {
        private _lastOver = missionNamespace getVariable ["ALiVE_fairOver",""];
        private _lastProfile = _profilesById get _lastOver;
        if (!isNil "_lastProfile" && {(_lastProfile select 2) select 1 || {_lastOver in _pendingSpawns}}) exitWith {};
        if (missionNamespace getVariable ["ALiVE_fairShare",false]) then {
            { if (_y param [2,false] && {[_x] call _fnc_canGo}) exitWith { _overID = _x } } forEach (missionNamespace getVariable ["ALiVE_fairCalled",createHashMap]);
        };
        if (_overID == "") then {
            { if (((_approach getOrDefault [_x,[]]) param [2,false]) && {[_x] call _fnc_canGo}) exitWith { _overID = _x } } forEach _approachOrder;
        };
    };

    if (_freeSlots > 0 || {_overID != ""}) then {
        private _profileToSpawn = nil;
        private _spawnIndex = 0;
        if (_overID != "") then {
            _spawnIndex = _spawnQueue find _overID;
            if (_spawnIndex > -1) then { _profileToSpawn = _profilesById get _overID };
        };

        // an enemy group on its way to a player has the place before anyone else
        private _closeID = "";
        if (_overID == "") then {
            { if ([_x] call _fnc_canGo) exitWith { _closeID = _x } } forEach _approachOrder;
            if (_closeID != "") then {
                _spawnIndex = _spawnQueue find _closeID;
                if (_spawnIndex > -1) then { _profileToSpawn = _profilesById get _closeID } else { _spawnIndex = 0; _closeID = "" };
            };
        };

        // Nearest first too whenever more than a few are waiting. With spawns paced one unit at a time,
        // 25 squads claimed together take about a minute to come in, and arrival order (the spatial grid's
        // order, not distance) could leave the squad 100 m away until last.
        if (_overID == "" && {_closeID == ""} && {_contended || {count _spawnQueue > 3}}) then {
            ///////////////////////////////////////
            //   Pick the Nearest Queued Profile
            ///////////////////////////////////////

            // More queued than there is room for, so the queue order (the order
            // the activators happened to meet them) is the wrong order. Measure
            // each one against every spawn source and take the closest, the way
            // the civilian cluster activator fills its limit. Done here rather
            // than carried through the claims because a stored distance is
            // stale the moment a player moves, and this only runs when a slot
            // is actually free, at most once per smooth-spawn interval.
            // Collapsing the sources costs a comparison per pair, so a full
            // server runs to thousands of them, and this sits in a per-frame
            // handler with no budget to spend. Nobody moves far enough in two
            // seconds to change which profile is nearest when the gaps being
            // ranked are hundreds of metres, so the list is built at most that
            // often and kept on the coordinator in between.
            private _sourcePositions = _coordinator getOrDefault ["nearestSources",[]];

            if (time > ((_coordinator getOrDefault ["nearestSourcesAt",-1000]) + 2)) then {
                // Nothing prunes ALiVE_SpawnSources, so a mission that puts its
                // own objects in there leaves null entries behind when they
                // die, and getPos on a null object reads as the map origin,
                // which would make a profile in that corner look nearest to
                // everything.
                private _spawnSources = (
                    (allPlayers - entities "HeadlessClient_F") +
                    (allUnitsUAV select {isUavConnected _x}) +
                    (allUnits select {!isNull (_x getVariable ["bis_fnc_moduleRemoteControl_owner", objNull])}) +
                    ALiVE_SpawnSources
                ) select {!isNull _x};

                if ([MOD(profileSystem),"zeusSpawn"] call ALiVE_fnc_hashGet) then {
                    _spawnSources append (allCurators select {isPlayer (getAssignedCuratorUnit _x)});
                };

                // Same 30 m collapse as the proximity activator: a squad
                // standing together is one source, not four.
                _sourcePositions = [];

                {
                    private _sourcePosition = getPos _x;

                    if (_sourcePositions findIf {_x distance _sourcePosition <= 30} == -1) then {
                        _sourcePositions pushBack _sourcePosition;
                    };
                } forEach _spawnSources;

                _coordinator set ["nearestSources",_sourcePositions];
                _coordinator set ["nearestSourcesAt",time];
            };

            // Bounded on the WORK, not the entry count: this measures one
            // distance per entry per source, so a server with sources spread
            // across the map looks at fewer entries per pass to keep the
            // product in the same place. Entries past the budget wait their
            // turn as the head shrinks; nothing is ever skipped for good.
            private _bestDistance = 1e10;
            // Share Places between Players: empty with the setting off or fewer than two players, and then this is nearest first
            private _fairAreas = if (missionNamespace getVariable ["ALiVE_fairShare",false]) then { missionNamespace getVariable ["ALiVE_fairAreas",[]] } else { [] };
            private _index = 0;
            private _scanBudget = 1 max (100 min floor (2000 / (1 max (count _sourcePositions))));

            while {
                _index < count _spawnQueue &&
                {_scanBudget > 0}
            } do {
                private _profileID = _spawnQueue select _index;

                private _profile = if (isNil {_claimCounts get _profileID}) then {
                    nil
                } else {
                    _profilesById get _profileID
                };

                private _invalid = isNil "_profile" ||
                    {(_profile select 2) select 1} ||
                    {!isNil {_pendingSpawns get _profileID}};

                if (!_invalid) then {
                    private _position = (_profile select 2) select 2;
                    private _distance = 1e10;

                    {
                        _distance = _distance min (_position distance _x);
                    } forEach _sourcePositions;

                    // the player with the fewest groups up goes first, then the nearest. Out of everyone's reach: last, as before
                    if (_fairAreas isNotEqualTo []) then {
                        private _fewest = 500;
                        { if ((_x select 3) < _fewest && {_position distance2D (_x select 0) <= (_x select 1)}) then { _fewest = _x select 3 } } forEach _fairAreas;
                        _distance = _distance + _fewest * 1e5;
                        // a guard called back for an enemy near it, or the group a player was moved to, goes before everyone
                        if (_profileID in (missionNamespace getVariable ["ALiVE_fairCalled",createHashMap])) then { _distance = -1 };
                    };

                    if (isNil "_profileToSpawn" || {_distance < _bestDistance}) then {
                        // Locked is checked only on a would-be winner: it is a
                        // linear key search on the profile hash, and most of
                        // the queue never becomes the best seen.
                        if ([_profile,"locked",false] call ALiVE_fnc_hashGet) then {
                            _invalid = true;
                        } else {
                            _bestDistance = _distance;
                            _spawnIndex = _index;
                            _profileToSpawn = _profile;
                        };
                    };
                };

                if (_invalid) then {
                    _spawnQueue deleteAt _index;
                    _spawnQueueMembership deleteAt _profileID;
                } else {
                    _index = _index + 1;
                };

                _scanBudget = _scanBudget - 1;
            };
        } else {
            // Room for everything queued: take them in the order they arrived.
            // Its own budget, deliberately. The sweep above spends a separate
            // one every frame, and sharing a counter with it would leave this
            // loop nothing to spend and stop the spawner dead under the cap.
            private _fifoChecksRemaining = [0,10] select (_overID == "" && {_closeID == ""});

            while {
                _fifoChecksRemaining > 0 &&
                {_spawnQueue isNotEqualTo []} &&
                {isNil "_profileToSpawn"}
            } do {
                private _profileID = _spawnQueue select 0;
                private _stale = isNil {_claimCounts get _profileID};

                private _profile = if (_stale) then {
                    nil
                } else {
                    _profilesById get _profileID
                };

                private _invalid = _stale ||
                    {isNil "_profile"} ||
                    {(_profile select 2) select 1} ||
                    {[_profile,"locked",false] call ALiVE_fnc_hashGet};

                if (_invalid) then {
                    _spawnQueue deleteAt 0;
                    _spawnQueueMembership deleteAt _profileID;
                    _fifoChecksRemaining = _fifoChecksRemaining - 1;
                } else {
                    _profileToSpawn = _profile;
                };
            };
        };

        // Share Places between Players: a guard on its way back doesn't appear where a player sees it. It was out of sight when
        // it was put in the queue, but that can be a while ago. It is let go again for now (the activator looks every few
        // seconds) and the next one in the queue has the place. One called back for an enemy, or joined or watched, comes in
        if (!isNil "_profileToSpawn" && {missionNamespace getVariable ["ALiVE_fairShare",false]}) then {
            private _data = _profileToSpawn select 2;
            private _id = _data select 4;
            private _back = (missionNamespace getVariable ["ALiVE_fairBack",createHashMap]) get _id;
            if (!isNil "_back") then {
                _back params ["_letAt","_from"];
                [nil,"fairPlaces",_profileToSpawn] call ALiVE_fnc_profileActivatorPlayerProximity;
                if (!(_id in ALiVE_fairCalled) && {time >= _from} && {[nil,"fairSeen",_data] call ALiVE_fnc_profileActivatorPlayerProximity}) then {
                    _spawnQueue deleteAt _spawnIndex;
                    _spawnQueueMembership deleteAt _id;
                    ALiVE_fairLetGo set [_id,_letAt];
                    _profileToSpawn = nil;
                } else {
                    ALiVE_fairLetGo deleteAt _id;
                };
            };
        };

        if (!isNil "_profileToSpawn") then {
            private _profileID = _spawnQueue deleteAt _spawnIndex;
            _spawnQueueMembership deleteAt _profileID;
            if (_overID != "") then { ALiVE_fairOver = _overID };

            private _profileData = _profileToSpawn select 2;
            private _spawnCost = 1;

            if ((_profileData select 5) == "entity") then {
                // not next to an enemy player, or in front of one (#1393)
                [_coordinator,"lastLook",_profileToSpawn] call ALiVE_fnc_profileActivationCoordinator;
                [_profileToSpawn,"spawn"] spawn ALiVE_fnc_profileEntity;

                // The men, plus each vehicle the group brings out with it.
                _spawnCost =
                    (count (_profileData select 11)) +
                    (count (_profileData select 8)) +
                    (count (_profileData select 9));

                // One interval per man, plus a margin for the rest of the
                // spawn, so a big group on a slow setting is still counted
                // while it is on its way in.
                _pendingSpawns set [
                    _profileID,
                    time +
                    ((count ([_profileToSpawn,"unitClasses",[]] call ALiVE_fnc_hashGet)) * ALiVE_smoothSpawn) +
                    15
                ];
            } else {
                private _vehicleAssignments = [_profileToSpawn,"vehicleAssignments"] call ALiVE_fnc_hashGet;

                // A vehicle with a group in it is spawned by that group. When every group it names is gone, nothing
                // ever spawns it: four empty static guns stayed virtual all night with players beside them, each still
                // tied to a dead enemy group (RSS7, 14 Nov). Links to groups that no longer exist are dropped here, so
                // it spawns as the empty vehicle it is; a saved campaign carrying such links heals the same way.
                if (
                    !isNil "_vehicleAssignments" &&
                    {!((_vehicleAssignments select 1) isEqualTo [])} &&
                    {((_vehicleAssignments select 1) findIf { !isNil {_profilesById get _x} }) == -1}
                ) then {
                    ["ALiVE Profile Spawner - %1 was still tied to %2, which no longer exist: links cleared so it can spawn",
                        _profileID, _vehicleAssignments select 1] call ALiVE_fnc_dump;
                    [_profileToSpawn,"vehicleAssignments", [] call ALIVE_fnc_hashCreate] call ALIVE_fnc_hashSet;
                    [_profileToSpawn,"entitiesInCommandOf", []] call ALIVE_fnc_hashSet;
                    [_profileToSpawn,"entitiesInCargoOf", []] call ALIVE_fnc_hashSet;
                    _vehicleAssignments = [_profileToSpawn,"vehicleAssignments"] call ALiVE_fnc_hashGet;
                };

                if (
                    isNil "_vehicleAssignments" ||
                    {(_vehicleAssignments select 1) isEqualTo []}
                ) then {
                    [_profileToSpawn,"spawn"] spawn ALiVE_fnc_profileVehicle;
                };
            };

            _coordinator set ["lastSpawnTime",time];
            // Capped, as Smooth Spawn is free text: a 1 s setting and a mechanised group would otherwise
            // stall every other spawn for 15 s.
            _coordinator set ["spawnGap",((_spawnCost max 1) * ALiVE_smoothSpawn / ((missionNamespace getVariable ["ALiVE_spawnStreams",1]) max 1)) min 5];
            _spawnedAtByID set [_profileID,time];

            if (missionNamespace getVariable ["ALiVE_fairShare",false]) then {
                if ((_profileData select 5) == "entity") then {
                    // counted at once, as the areas are only listed again at the end of the activator's round
                    { if ((_profileData select 2) distance2D (_x select 0) <= (_x select 2)) then { _x set [3,(_x select 3) + 1] } } forEach (missionNamespace getVariable ["ALiVE_fairAreas",[]]);
                };
                // A guard that was let go and comes back near a player: its garrison order may seat it straight away
                // (fnc_garrison.sqf). Kept off the profile, which would be saved with a time that means nothing after a load
                if (_profileID in (missionNamespace getVariable ["ALiVE_fairLetAt",createHashMap])) then {
                    if (isNil "ALiVE_fairBackAt") then { ALiVE_fairBackAt = createHashMap };
                    { if (time - (ALiVE_fairBackAt get _x) > 60) then { ALiVE_fairBackAt deleteAt _x } } forEach (keys ALiVE_fairBackAt);
                    ALiVE_fairBackAt set [_profileID,time];
                };
            };
        };
    };
    // Limiter full: everything queued stays queued and virtual. lastSpawnTime
    // is left alone so the first slot to free up is filled on the next frame.
};
