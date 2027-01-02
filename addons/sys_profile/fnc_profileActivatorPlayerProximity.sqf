#include "\x\alive\addons\sys_profile\script_component.hpp"
SCRIPT(profileActivatorPlayerProximity);

/* ----------------------------------------------------------------------------
Function: ALiVE_fnc_profileActivatorPlayerProximity

Description:
Profile activator that reproduces the traditional player-distance activation
policy. It processes one spawn source per tick and returns a compact claim
batch for the centralized activation coordinator.

With Share Places between Players on (ALiVE_fairShare) it also lists the areas
round the players for the spawner and lets quiet guards go from the player with
the most groups while another player waits for some. See "fairShare".

Parameters:
HashMap - Activator instance, or nil for create
String - Operation
Any - Operation arguments

Returns:
Any

Author:
SpyderBlack723
Jman
---------------------------------------------------------------------------- */

// seconds between choices
#define FAIR_INTERVAL 5
// how long the Active Limiter has to have been full, and how long a player has to have been in one place (metres), before
// anyone makes room for them: somebody driving or flying through doesn't put a garrison away
#define FAIR_FULL_FOR 10
#define FAIR_SETTLED_FOR 20
#define FAIR_SETTLED_RANGE 200
// the one who has the most gives up groups while they have at least this many more than the one waiting, this many per choice
#define FAIR_GAP 2
#define FAIR_LET_GO 2
// a guard is never let go this close to a player, or where a player within this range sees it, or this close to a virtual
// enemy, as the two would fight as soon as it was virtual
#define FAIR_NEAR_PLAYER 200
#define FAIR_VIEW_RANGE 800
#define FAIR_VIRTUAL_ENEMY 300
// each spawned enemy group within FAIR_ENEMY_RANGE keeps the FAIR_DEFENDERS guards nearest to it, and all within
// FAIR_ENEMY_CLOSE. None of those is let go, and one that was comes back at once, ahead of everyone else in the queue. One
// list for both, or a guard let go would be woken by the same enemy a moment later
#define FAIR_ENEMY_RANGE 800
#define FAIR_ENEMY_CLOSE 400
#define FAIR_DEFENDERS 4
// how long one called back stays ahead in the queue
#define FAIR_CALLED_FOR 120
// one that was in sight, or too near a virtual enemy, isn't looked at again for this long
#define FAIR_LOOK_AGAIN 15
// one let go stays virtual this long, then comes back where no player would see it appear: none this close, and none this
// far off with a place of one of its men in front of them (FAIR_POP_ANGLE either side) and nothing in the way. The spawner
// looks again as it goes out (fnc_profileSpawner.sqf), also at one that was free to come back because a player was moved there,
// once that is FAIR_MOVED seconds ago. The same group isn't let go again for FAIR_AGAIN seconds, so none
// goes round in a loop, except to make room for one called in when nobody else can
#define FAIR_RETURN 300
#define FAIR_AGAIN 600
#define FAIR_POP_CLOSE 100
#define FAIR_POP_VIEW 400
#define FAIR_POP_ANGLE 75
// still up this long after it was let go: a Zeus, a drone or a kill box holds it, so it's left alone
#define FAIR_STUCK 20
// one called in that still isn't up this long after, though a guard made room for it, may go one over the Active Limiter
#define FAIR_ROOM_WAIT 20
// a player who just joined, respawned or was moved there (Spectate and the AI Commander's join orders wait for the group
// to spawn) has the guards this close back at once
#define FAIR_MOVED 60
#define FAIR_MOVED_RANGE 150
// and the one they were moved to, named by those orders, goes before everyone in the queue for up to this long
#define FAIR_MOVED_WAIT 300

params [
    "_logic",
    ["_operation", ""],
    ["_args", []]
];
private _result = nil;

switch (_operation) do {
    case "create": {
        // a restarted system, or proximity spawning switched off and on, starts with nobody let go
        ALiVE_fairAreas = [];
        ALiVE_fairLetGo = createHashMap;
        ALiVE_fairCalled = createHashMap;
        ALiVE_fairBack = createHashMap;
        _result = createHashMapFromArray [
            ["id", "playerProximity"],
            ["implementation",ALiVE_fnc_profileActivatorPlayerProximity],
            ["iteration", 0],
            ["spawnSources", []],
            ["claims", []],
            ["fairRound", []],                  // this round's areas so far, see "fairShare"
            ["fairPlayers", createHashMap],     // player -> [place, since when they are there, position last time, when they arrived]
            ["fairPickedAt", -1e9],
            ["fairLookedAt", createHashMap]     // guard -> when it was last found in sight
        ];
    };

    case "tick": {
        private _spawnSources = _logic get "spawnSources";
        private _claims = _logic get "claims";

        _claims resize 0;

        private _iteration = _logic get "iteration";
        private _complete = false;
        private _collectDespawns = false;

        if (_spawnSources isEqualTo []) then {
            _iteration = _iteration + 1;
            _logic set ["iteration",_iteration];
            _logic set ["fairRound",[]];

            private _spawnSourcesUnfiltered =
                (allPlayers - entities "HeadlessClient_F") +
                (allUnitsUAV select {isUavConnected _x}) +
                // A unit a Zeus is remote-controlling keeps itself and its
                // surroundings live, or it could be put away mid-control.
                (allUnits select {!isNull (_x getVariable ["bis_fnc_moduleRemoteControl_owner", objNull])}) +
                ALiVE_SpawnSources;

            private _zeusSpawn = [MOD(profileSystem),"zeusSpawn"] call ALiVE_fnc_hashGet;

            if (_zeusSpawn) then {
                _spawnSourcesUnfiltered append (allCurators select {isPlayer (getAssignedCuratorUnit _x)});
            };

            while {!(_spawnSourcesUnfiltered isEqualTo [])} do {
                private _spawnSource = _spawnSourcesUnfiltered deleteAt 0;
                _spawnSources pushBack _spawnSource;

                _spawnSourcesUnfiltered =
                    _spawnSourcesUnfiltered select {
                        // A kill box (#541) is never folded into a player stood on it, or its radius is lost.
                        _x distance _spawnSource > 30 || {(_x getVariable ["ALiVE_spawnSourceRadius", 0]) > 0}
                    };
            };

            // With no source at all (an empty server) nothing holds anything spawned, so the round
            // still has to let the coordinator collect despawns. Without this, whatever was spawned
            // when the last player left stayed spawned until someone joined again.
            if (_spawnSources isEqualTo []) then {
                _complete = true;
                _collectDespawns = true;
            };
        } else {
            private _spawnSource = _spawnSources deleteAt 0;
            private _center = getPos _spawnSource;
            private _radius = ALIVE_spawnRadius;
            private _spawnSourceVehicle = vehicle _spawnSource;

            // Fast Helicopter Spawn Radius: a helicopter crossing the map at speed woke every area it passed,
            // 25-35 AI in a few seconds each time, and the server dropped from 45 to 25 FPS as players flew over
            // town after take-off (KH, Red Sector Seven, 13 Nov). While one is airborne and above 150 km/h it only
            // wakes what lies within this shorter radius, plus anti-air. What is already spawned is still held out to
            // the full helicopter radius, so speeding up never puts anything away. 600 by default (a blank field too); 0 is off.
            private _claimRadius = -1;

            if (_spawnSourceVehicle isKindOf "Helicopter") then {
                _radius = ALIVE_spawnRadiusHeli;

                private _fastRadius = missionNamespace getVariable ["ALIVE_spawnRadiusHeliFast", 0];
                if (
                    _fastRadius > 0 &&
                    {_fastRadius < _radius} &&
                    {speed _spawnSourceVehicle > 150} &&
                    {((getPos _spawnSourceVehicle) select 2) > 10}
                ) then {
                    _claimRadius = _fastRadius;
                };
            } else {
                if (_spawnSourceVehicle isKindOf "Plane") then {
                    _radius = ALIVE_spawnRadiusJet;
                };
            };

            if (unitIsUAV _spawnSource) then {
                _radius = [
                    ALIVE_spawnRadiusUAV,
                    ALIVE_spawnRadius + 800
                ] select (ALIVE_spawnRadiusUAV == -1);
            };

            // A source that brings its own radius, a kill box (#541) for one, uses it for everything.
            private _sourceRadius = _spawnSource getVariable ["ALiVE_spawnSourceRadius", 0];
            if (_sourceRadius > 0) then { _radius = _sourceRadius; _claimRadius = -1 };
            if (unitIsUAV _spawnSource) then { _claimRadius = -1 };

            // Vehicle Spawn Distance (#422): around someone on the ground, vehicles and the groups in
            // them spawn this far out, so they're seen driving in rather than appearing. Blank or 0,
            // or less than the normal distance, keeps the normal distance. Each profile is held by its
            // own distance once spawned too, or a vehicle beyond the normal one would be put away again.
            private _vehicleRadius = _radius;
            if (_spawnSourceVehicle == _spawnSource && {!(unitIsUAV _spawnSource)} && {_sourceRadius <= 0}) then {
                _vehicleRadius = _radius max (missionNamespace getVariable ["ALIVE_spawnRadiusVehicle", 0]);
            };
            private _fnc_inVehicle = {
                params ["_data", "_profile"];
                ((_data select 5) == "vehicle")
                || {!(([_profile, "vehiclesInCommandOf", []] call ALiVE_fnc_hashGet) isEqualTo [])}
                || {!(([_profile, "vehiclesInCargoOf", []] call ALiVE_fnc_hashGet) isEqualTo [])}
            };

            // Anti-air keeps the full helicopter radius under the fast one: for a player's aircraft nothing else
            // wakes it (the Air Defence activator only follows AI Commander aircraft). The test is cached per class.
            private _fnc_isAntiAir = {
                params ["_data"];
                if ((_data select 5) == "vehicle") exitWith { [_data select 11] call ALiVE_fnc_isAntiAirCapable };
                private _profilesById = [MOD(profileHandler),"profilesById"] call ALiVE_fnc_hashGet;
                ((_data select 8) findIf {
                    private _vehicleProfile = _profilesById get _x;
                    !isNil "_vehicleProfile" && {[(_vehicleProfile select 2) select 11] call ALiVE_fnc_isAntiAirCapable}
                }) > -1
            };

            // Share Places between Players: guards let go are left out round players. A drone, a Zeus, a unit under remote
            // control, a kill box and a mission's own spawn source go on holding whatever is near them
            private _fairShare = missionNamespace getVariable ["ALiVE_fairShare",false];
            private _player = _sourceRadius <= 0
                && {_spawnSource isKindOf "CAManBase"}
                && {isPlayer _spawnSource || {_spawnSource getVariable ["ALiVE_fairShareSource",false]}}
                && {isNull (_spawnSource getVariable ["bis_fnc_moduleRemoteControl_owner",objNull])};
            private _fairPlayer = _fairShare && {_player};
            // the same for a quiet group that made room for an enemy on its way to a player (#1393)
            private _madeRoom = if (_player) then { missionNamespace getVariable ["ALiVE_madeRoom",createHashMap] } else { createHashMap };
            private _fairAway = if (_fairPlayer) then { missionNamespace getVariable ["ALiVE_fairLetGo",createHashMap] } else { createHashMap };
            private _fairWaiting = 0;

            private _profilesInDeactivationRange = [_center,(_radius max _vehicleRadius) * 1.2,["all","all"],true] call ALiVE_fnc_getNearProfiles;

            {
                private _profileData = _x select 2;
                private _ownRadius = if (_vehicleRadius > _radius && {[_profileData, _x] call _fnc_inVehicle}) then { _vehicleRadius } else { _radius };

                if ((_profileData select 5) != "entity" || {!(_profileData select 30)}) then {
                    if !(_profileData select 1) then {
                        private _claimDistance = (_profileData select 2) distance _center;
                        if (
                            _claimDistance <= _ownRadius &&
                            {_claimRadius < 0 || {_claimDistance <= _claimRadius} || {[_profileData] call _fnc_isAntiAir}}
                        ) then {
                            private _isShip = false;
                            private _isWater = false;

                            ([_x, ["position","objectType","vehicleAssignments","vehiclesInCommandOf","vehiclesInCargoOf"]] call ALiVE_fnc_hashGetMany) params [
                                "_position",
                                "_objectTypeRaw",
                                "_vehicleAssignments",
                                ["_vehiclesInCommandOf", []],
                                ["_vehiclesInCargoOf", []]
                            ];

                            private _objectType = toLower _objectTypeRaw;

                            if (surfaceIsWater _position) then {
                                _isWater = true;
                            };

                            if (_objectType == "ship") then {
                                _isShip = true;
                            };

                            if (
                                !_isShip && {
                                    !(
                                        (_vehicleAssignments select 1)
                                        isEqualTo []
                                    )
                                }
                            ) then {
                                if (
                                    _objectType find "boat" >= 0 ||
                                    { _objectType find "ship" >= 0 }
                                ) then {
                                    _isWater = false;
                                };
                            };

                            // An empty vehicle parked on a ship's deck or a pier waits over water too, and was never made again.
                            // Its kept spot (#1350) says where it stood: it comes back while there is still a deck under that
                            // spot and nothing has taken it, never into the sea.
                            if (_isWater && {!_isShip} && {(_profileData select 5) != "entity"} && {_vehiclesInCommandOf isEqualTo []} && {_vehiclesInCargoOf isEqualTo []}) then {
                                private _stoodAt = [_x, "stoodAt", []] call ALiVE_fnc_hashGet;
                                if (
                                    _stoodAt isEqualType [] && {count _stoodAt == 4} &&
                                    {(_position distance2D (_stoodAt select 0)) <= 1} &&
                                    {[_x, "spotFree", [_stoodAt, _profileData select 11, _profileData select 4]] call ALiVE_fnc_profileVehicle}
                                ) then {
                                    _isWater = false;
                                };
                            };

                            if !(
                                _isWater &&
                                {!_isShip} &&
                                { _vehiclesInCommandOf isEqualTo [] } &&
                                { _vehiclesInCargoOf isEqualTo [] }
                            ) then {
                                if !((_profileData select 4) in _fairAway || {(_profileData select 4) in _madeRoom}) then {
                                    _claims pushBack (_profileData select 4);
                                    if ((_profileData select 5) == "entity") then { _fairWaiting = _fairWaiting + 1 };
                                };
                            };
                        };
                    } else {
                        if ((_profileData select 2) distance _center <= _ownRadius * 1.2) then {
                            if (
                                isNull (_profileData select 10) &&
                                {(_profileData select 5) == "entity"}
                            ) then {
                                private _leader = leader (_profileData select 13);

                                if (!isNull _leader) then {
                                    [_x,"leader",_leader] call ALiVE_fnc_hashSet;
                                };
                            };

                            if !((_profileData select 4) in _fairAway || {(_profileData select 4) in _madeRoom}) then { _claims pushBack (_profileData select 4) };
                        };
                    };
                };
            } forEach _profilesInDeactivationRange;

            if (_fairShare) then {
                private _reach = _radius max _vehicleRadius;
                // [position, reach, reach that holds a spawned group, groups up (filled in below), groups waiting, player or objNull]
                (_logic get "fairRound") pushBack [_center,[_claimRadius,_reach] select (_claimRadius < 0),_reach * 1.2,0,_fairWaiting,[objNull,_spawnSource] select _fairPlayer];
            };

            if (_spawnSources isEqualTo []) then {
                _complete = true;
                _collectDespawns = true;
                if (_fairShare) then { [_logic,"fairShare"] call ALiVE_fnc_profileActivatorPlayerProximity };
            };
        };

        _result = [
            _logic get "id",
            _iteration,
            _complete,
            _claims,
            _collectDespawns
        ];
    };

    // Share Places between Players, at the end of every round:
    // - counts the groups up round each player (and drone, Zeus and so on), for the spawner: a free place goes to whoever has
    //   the fewest. A group near two players counts for both, so a squad in one base is one claim on the places, and players
    //   walking apart become two a group at a time instead of at some distance
    // - every few seconds, with the Active Limiter full and a player waiting, lets quiet guards go from whoever has the most
    // With fewer than two players there is nothing to share and everything is as with the setting off.
    case "fairShare": {
        private _startedAt = diag_tickTime;
        private _areas = _logic get "fairRound";
        private _profilesById = [MOD(profileHandler),"profilesById"] call ALiVE_fnc_hashGet;
        if ({!isNull (_x select 5)} count _areas < 2) then { _areas = [] };

        if (_areas isNotEqualTo []) then {
            private _up = +([MOD(profileHandler),"getActiveEntities"] call ALiVE_fnc_profileHandler);
            { _up pushBackUnique _x } forEach (keys (missionNamespace getVariable ["ALiVE_fairPending",createHashMap]));
            private _positions = [];
            {
                private _profile = _profilesById get _x;
                if (!isNil "_profile") then { _positions pushBack ((_profile select 2) select 2) };
            } forEach _up;
            { _x set [3,count (_positions inAreaArrayIndexes [_x select 0,_x select 2,_x select 2,0,false])] } forEach _areas;
        };
        ALiVE_fairAreas = _areas;
        _result = true;

        if (time - (_logic get "fairPickedAt") < FAIR_INTERVAL) exitWith {};
        _logic set ["fairPickedAt",time];

        if (isNil "ALiVE_fairLetGo") then { ALiVE_fairLetGo = createHashMap };     // let go and not back yet -> when
        if (isNil "ALiVE_fairCalled") then { ALiVE_fairCalled = createHashMap };   // called in ahead of the queue, still virtual -> [when, has a guard made room for it, may it go over the limit]
        if (isNil "ALiVE_fairLetAt") then { ALiVE_fairLetAt = createHashMap };     // every one let go lately -> when
        if (isNil "ALiVE_fairBack") then { ALiVE_fairBack = createHashMap };       // on its way back, still virtual -> [when it was let go, from when it waits while a player would see it]
        {
            private _profile = _profilesById get _x;
            if (isNil "_profile" || {(_profile select 2) select 1}) then { ALiVE_fairBack deleteAt _x };
        } forEach (keys ALiVE_fairBack);
        {
            private _profile = _profilesById get _x;
            if (isNil "_profile" || {(_profile select 2) select 1} || {time - ((ALiVE_fairCalled get _x) select 0) > FAIR_CALLED_FOR}) then { ALiVE_fairCalled deleteAt _x };
        } forEach (keys ALiVE_fairCalled);
        { if (time - (ALiVE_fairLetAt get _x) > FAIR_AGAIN) then { ALiVE_fairLetAt deleteAt _x } } forEach (keys ALiVE_fairLetAt);

        private _players = (allPlayers - entities "HeadlessClient_F") select { alive _x };
        _players append (ALiVE_SpawnSources select { _x isEqualType objNull && {alive _x} && {_x getVariable ["ALiVE_fairShareSource",false]} });
        private _known = _logic get "fairPlayers";
        private _knownNow = createHashMap;
        private _settled = createHashMap;
        private _moved = [];
        {
            private _id = _x call BIS_fnc_netId;
            private _position = getPosATL _x;
            (_known getOrDefault [_id,[_position,time,_position,time]]) params ["_there","_since","_last","_arrived"];
            // on foot and further than anyone runs in that time: moved there
            if (isNull objectParent _x && {_position distance2D _last > 40 + 10 * FAIR_INTERVAL}) then { _arrived = time };
            if (_x distance2D _there > FAIR_SETTLED_RANGE) then { _there = _position; _since = time };
            _knownNow set [_id,[_there,_since,_position,_arrived]];
            if (time - _since >= FAIR_SETTLED_FOR) then { _settled set [_id,true] };
            // Spectate hides the player it moves, the join orders mark theirs
            if (isObjectHidden _x || {time - _arrived < FAIR_MOVED} || {time - ((_x getVariable ["ALiVE_fairMovedTo",["",-1e9]]) select 1) < FAIR_MOVED}) then { _moved pushBack _x };
        } forEach _players;
        _logic set ["fairPlayers",_knownNow];

        private _fullSince = missionNamespace getVariable ["ALiVE_fairFullSince",0];
        private _full = _fullSince != 0 && {time - _fullSince >= FAIR_FULL_FOR};
        if (count ALiVE_fairLetGo == 0 && {!_full || {_areas isEqualTo [] && {count ALiVE_fairCalled == 0}}}) exitWith { ALiVE_fairState = [time,count _areas,0,0,0,(diag_tickTime - _startedAt) * 1000] };

        // everyone with a leader on the map, CQB and mission-placed groups too. Aeroplanes don't count
        private _onMap = [];
        {
            private _leader = leader _x;
            if (alive _leader && {side _x in [west,east,resistance]} && {!((vehicle _leader) isKindOf "Plane")}) then { _onMap pushBack [getPosATL _leader,side _x,_leader] };
        } forEach allGroups;

        // the guards the spawned enemies keep, spawned ones and those let go alike
        private _active = [MOD(profileHandler),"getActiveEntities"] call ALiVE_fnc_profileHandler;
        private _defend = createHashMap;
        private _ownSides = _players apply { side group _x };
        {
            _x params ["_side","_sideText"];
            private _foes = _onMap select { (_side getFriend (_x select 1)) < 0.6 };
            if (_foes isNotEqualTo [] && {_ownSides findIf { (_x getFriend _side) >= 0.6 } > -1}) then {
                private _ids = [];
                private _positions = [];
                {
                    private _profile = _profilesById get _x;
                    if (!isNil "_profile" && {((_profile select 2) select 3) == _sideText} && {!((_profile select 2) select 30)}) then {
                        _ids pushBack _x;
                        _positions pushBack ((_profile select 2) select 2);
                    };
                } forEach (_active + (keys ALiVE_fairLetGo));
                {
                    private _enemy = _x select 0;
                    private _near = (_positions inAreaArrayIndexes [_enemy,FAIR_ENEMY_RANGE,FAIR_ENEMY_RANGE,0,false]) apply { [(_positions select _x) distance2D _enemy,_ids select _x] };
                    _near sort true;
                    { if (_forEachIndex < FAIR_DEFENDERS || {(_x select 0) < FAIR_ENEMY_CLOSE}) then { _defend set [_x select 1,true] } } forEach _near;
                } forEach _foes;
            };
        } forEach [[west,"WEST"],[east,"EAST"],[resistance,"GUER"]];

        ///////////////////////////////////////
        //   Guards Let Go Earlier
        ///////////////////////////////////////

        {
            private _id = _x;
            private _at = ALiVE_fairLetGo get _id;
            private _profile = _profilesById get _id;
            private _quiet = false;
            private _back = isNil "_profile" || {
                private _data = _profile select 2;
                private _position = _data select 2;
                if (_data select 1) then { time - _at > FAIR_STUCK } else {
                    _moved findIf { _x distance2D _position < FAIR_MOVED_RANGE } > -1
                    || {_id in _defend}
                    || {
                        _quiet = (time - _at > FAIR_RETURN || {_areas isEqualTo []})
                            && {!([_logic,"fairSeen",_data] call ALiVE_fnc_profileActivatorPlayerProximity)};
                        _quiet
                    }
                }
            };
            if (_back) then {
                ALiVE_fairLetGo deleteAt _id;
                if (isNil "_profile" || {(_profile select 2) select 1}) then { ALiVE_fairBack deleteAt _id } else {
                    // freed for a player moved there: at once, whoever sees it, but only for the first minute
                    private _from = if (_quiet || {_id in _defend}) then { 0 } else { (ALiVE_fairBack getOrDefault [_id,[0,time + FAIR_MOVED]]) select 1 };
                    ALiVE_fairBack set [_id,[_at,_from]];
                };
                if (_id in _defend && {!isNil "_profile"} && {!((_profile select 2) select 1)}) then { ALiVE_fairCalled set [_id,[time,false]] };
            };
        } forEach (keys ALiVE_fairLetGo);

        // Spectate and the join orders wait for the group they moved the player to. It would stand behind the groups of
        // whoever has fewer, so it is called in like a guard with an enemy near it
        {
            (_x getVariable ["ALiVE_fairMovedTo",["",-1e9]]) params ["_id","_at"];
            if (_id != "" && {time - _at < FAIR_MOVED_WAIT}) then {
                private _profile = _profilesById get _id;
                if (isNil "_profile" || {(_profile select 2) select 1}) then {
                    _x setVariable ["ALiVE_fairMovedTo",["",_at]];      // it is in, or gone
                } else {
                    if !(_id in ALiVE_fairCalled) then { ALiVE_fairCalled set [_id,[time,false]] };
                };
            };
        } forEach _players;

        ///////////////////////////////////////
        //   Guards to Let Go Now
        ///////////////////////////////////////

        private _letGo = 0;
        private _least = -1;
        private _waiting = 0;
        private _calling = [];
        // has this player fewer groups than they could give up from? [area]
        private _fnc_short = { (_this select 3) < _least + FAIR_GAP && {!(_this param [6,false])} };
        if (_full) then {
            // whoever has the fewest of those waiting in one place
            {
                _x params ["","","","_count","_queued","_player"];
                if (!isNull _player && {_queued > 0} && {(_player call BIS_fnc_netId) in _settled} && {_least < 0 || {_count < _least}}) then { _least = _count; _waiting = _queued };
            } forEach _areas;

            // one called back for an enemy needs a place too. One quiet guard of the same player makes room for it, however
            // many that player has
            private _pending = missionNamespace getVariable ["ALiVE_fairPending",createHashMap];
            {
                private _profile = _profilesById get _x;
                if (isNil "_profile" || {(_profile select 2) select 1} || {time - ((ALiVE_fairCalled get _x) select 0) > FAIR_CALLED_FOR}) then {
                    ALiVE_fairCalled deleteAt _x;
                } else {
                    // room was made, but the count was over the limit and swallowed it: it may go over like the ones nobody made room for
                    private _call = ALiVE_fairCalled get _x;
                    if ((_call select 1) && {!(_x in _pending)} && {time - (_call select 0) > FAIR_ROOM_WAIT}) then { _call set [2,true] };
                    if (!(_call select 1) && {!(_x in _pending)}) then {
                        private _position = (_profile select 2) select 2;
                        _calling pushBack _x;
                        { if (!isNull (_x select 5) && {_position distance2D (_x select 0) <= (_x select 2)}) then { _x set [6,true] } } forEach _areas;
                    };
                };
            } forEach (keys ALiVE_fairCalled);
            if (_calling isNotEqualTo []) then {
                _waiting = _waiting max (count _calling);
                if (_least < 0) then { _least = 1e4 };
            };
        };
        if (_least >= 0 && {_areas findIf { !isNull (_x select 5) && {!(_x call _fnc_short)} } > -1}) then {
            private _spawnedAt = missionNamespace getVariable ["ALiVE_fairSpawnedAt",createHashMap];
            private _hold = missionNamespace getVariable ["ALiVE_despawnHold",90];

            // Left alone: aircraft, anti-air, artillery, transport and what it carries, anything with a job for another module,
            // and a vehicle two groups share, as letting one go takes the other with it
            private _fnc_isExempt = {
                params ["_data","_profile"];
                if (
                    (_data select 9) isNotEqualTo [] ||
                    {(_data select 28) isNotEqualTo []} ||
                    {(_data select 33) isEqualTo true && {([_profile,"busyReason",""] call ALiVE_fnc_hashGet) isNotEqualTo "post"}}
                ) exitWith { true };
                ((_data select 8) findIf {
                    private _vehicleProfile = _profilesById get _x;
                    !isNil "_vehicleProfile" && {
                        private _vehicleData = _vehicleProfile select 2;
                        private _class = _vehicleData select 11;
                        _class isKindOf "Air"
                        || {count ((_vehicleData select 8) + (_vehicleData select 9)) > 1}
                        || {(_vehicleData select 22) isNotEqualTo []}
                        || {[_class] call ALiVE_fnc_isAntiAirCapable}
                        || {[_class] call ALiVE_fnc_isArtillery}
                    }
                }) > -1
            };
            // Someone in a vehicle counts as looking: the line of sight test would stop at their own hull. A man in a vehicle is
            // looked for by his vehicle, for the same reason
            private _fnc_seen = {
                private _target = vehicle _this;
                _players findIf { _x distance _target < FAIR_VIEW_RANGE && {!isNull objectParent _x || {[_x,_target] call ALIVE_fnc_canSee}} } > -1
            };

            private _looked = _logic get "fairLookedAt";
            { if (time - (_looked get _x) > FAIR_LOOK_AGAIN) then { _looked deleteAt _x } } forEach (keys _looked);

            private _ranked = [];
            {
                private _profile = _profilesById get _x;
                if (!isNil "_profile" && {!(_x in _defend)} && {!(_x in ALiVE_fairLetGo)} && {!(_x in ALiVE_fairLetAt) || {_calling isNotEqualTo []}} && {!(_x in _looked)} && {time - (_spawnedAt getOrDefault [_x,-1e9]) >= _hold}) then {
                    private _data = _profile select 2;
                    private _position = _data select 2;
                    private _side = [_data select 3] call ALIVE_fnc_sideTextToObject;
                    private _near = _areas select { _position distance2D (_x select 0) <= (_x select 2) };
                    // a guard: everyone it is near is a living player of its own side, and all of them have more than enough
                    if (
                        !(_data select 30) &&
                        {(_data select 3) in ["EAST","WEST","GUER"]} &&
                        {_near isNotEqualTo []} &&
                        {_near findIf { private _player = _x select 5; isNull _player || {!alive _player} || {_x call _fnc_short} || {((side group _player) getFriend _side) < 0.6} } == -1}
                    ) then {
                        // one let go lately only makes room for one called in, and only when the others can't
                        _ranked pushBack [(selectMin (_near apply { _position distance2D (_x select 0) })) - ([0,1e6] select (_x in ALiVE_fairLetAt)),_x,_near];
                    };
                };
            } forEach _active;
            _ranked sort false;     // the furthest from any player first

            private _most = FAIR_LET_GO min _waiting;
            {
                if (_letGo >= _most) exitWith {};
                _x params ["","_id","_near"];
                private _profile = _profilesById get _id;
                private _data = _profile select 2;
                private _position = _data select 2;
                private _side = [_data select 3] call ALIVE_fnc_sideTextToObject;
                private _group = _data select 13;
                private _leader = leader _group;
                if (
                    !isNull _leader &&
                    {_calling isNotEqualTo [] || {!(_id in ALiVE_fairLetAt)}} &&
                    {_near findIf { _x call _fnc_short } == -1} &&       // one let go a moment ago may have made it level
                    {!((behaviour _leader) in ["COMBAT","STEALTH"])} &&
                    // every man counts, as in the last look (fairKeep): one of them can be far from the leader
                    {(units _group) findIf { alive _x && { private _man = vehicle _x; _players findIf { _x distance _man < FAIR_NEAR_PLAYER } > -1 } } == -1} &&
                    {!([_data,_profile] call _fnc_isExempt)}
                ) then {
                    // the costly tests, only for a guard nothing else keeps: a virtual enemy near it, a spawned one that sees it, a
                    // man of it fighting or in sight of a player
                    private _eyes = eyePos _leader;
                    if (
                        ([_position,FAIR_VIRTUAL_ENEMY,[["EAST","WEST","GUER"] select { (_side getFriend ([_x] call ALIVE_fnc_sideTextToObject)) < 0.6 },"entity"],true] call ALiVE_fnc_getNearProfiles) isNotEqualTo []
                        || {_onMap findIf {
                            (_side getFriend (_x select 1)) < 0.6 && {(_x select 0) distance2D _position < FAIR_ENEMY_RANGE} && {
                                private _enemyEyes = eyePos (_x select 2);
                                !(terrainIntersectASL [_enemyEyes,_eyes]) && {!(lineIntersects [_enemyEyes,_eyes,vehicle (_x select 2),vehicle _leader])}
                            }
                        } > -1}
                        || {(units _group) findIf { alive _x && {(behaviour _x) == "COMBAT" || {_x call _fnc_seen}} } > -1}
                    ) exitWith { _looked set [_id,time] };

                    ALiVE_fairLetGo set [_id,time];
                    ALiVE_fairLetAt set [_id,time];
                    if (_calling isNotEqualTo []) then { (ALiVE_fairCalled get (_calling deleteAt 0)) set [1,true] };
                    _letGo = _letGo + 1;
                    { _x set [3,(_x select 3) - 1] } forEach _near;
                };
            } forEach _ranked;

            if (_letGo > 0 && {_least < 1e4} && {time - (_logic getOrDefault ["fairLoggedAt",-1e9]) > 60}) then {
                _logic set ["fairLoggedAt",time];
                ["ALiVE_fnc_profileActivatorPlayerProximity - Share Places between Players: the Active Limiter is full, a player with %1 group(s) round them waits for %2 more, so quiet guards nobody can see make room. %3 are virtual for now",
                    _least,_waiting,count ALiVE_fairLetGo] call ALiVE_fnc_dump;
            };
        };
        // nobody can make room for one that was called in: it may go over the Active Limiter, one at a time (the spawner). Nothing
        // else comes in until the count is back under the limit
        if (_letGo == 0 && {_calling isNotEqualTo []}) then {
            private _call = ALiVE_fairCalled get (_calling select 0);
            if !(_call param [2,false]) then {
                _call set [2,true];
                ["ALiVE_fnc_profileActivatorPlayerProximity - Share Places between Players: no guard can make room for %1, which was called in, so it may go one over the Active Limiter",_calling select 0] call ALiVE_fnc_dump;
            };
        };
        ALiVE_fairState = [time,count _areas,_least,_letGo,count ALiVE_fairLetGo,(diag_tickTime - _startedAt) * 1000];
    };

    // A guard about to come back on foot: where each man will stand, settled before anyone is asked whether a player sees it. One
    // that has walked about while virtual has no place of its own for each man, and they would come in in formation, 20 m off
    // and more. Those get places close round the group, with nothing in between. _args: the profile
    case "fairPlaces": {
        private _data = _args select 2;
        if ((_data select 8) isNotEqualTo [] || {(_data select 9) isNotEqualTo []} || {((_data select 2) select 2) > 2} || {surfaceIsWater (_data select 2)}) exitWith {};
        [_args] call ALIVE_fnc_profileGetGoodSpawnPosition;
        private _position = _data select 2;
        private _places = _data select 18;
        private _middle = AGLToASL [_position select 0,_position select 1,0.5];
        private _spots = [];
        {
            private _radius = _x;
            {
                private _spot = _position getPos [_radius,_x];
                private _at = AGLToASL [_spot select 0,_spot select 1,0.5];
                if (!surfaceIsWater _spot && {(lineIntersectsSurfaces [_middle,_at,objNull,objNull,true,1,"GEOM","NONE"]) isEqualTo []}) then { _spots pushBack [_spot select 0,_spot select 1,0] };
            } forEach [0,135,270,45,180,315,90,225];
        } forEach [3,6];
        {
            private _place = _places param [_forEachIndex,[]];
            if (!(_place isEqualType []) || {count _place < 2}) then { _place = _position };
            if (_forEachIndex > 0 && {_place distance2D _position < 0.5}) then {
                _place = if (_spots isEqualTo []) then { _position getPos [1 + 0.2 * _forEachIndex,45 * _forEachIndex] } else { _spots deleteAt 0 };
            };
            _places set [_forEachIndex,+_place];
        } forEach (_data select 11);
    };

    // Would a player see this group appear? Asked when one let go may come back and again as it spawns: it can wait in the
    // queue in between, and the player moves on. Each man's own place is looked at, and some room round the middle. _args: the
    // profile's data
    case "fairSeen": {
        private _position = _args select 2;
        private _spots = (_args select 18) select { _x isEqualType [] && {count _x > 1} };
        _spots pushBack _position;
        private _height = 1.7;
        private _room = [10];
        // its vehicles are put where they fit, so more room round it, and they are taller
        if ((_args select 8) isNotEqualTo [] || {(_args select 9) isNotEqualTo []}) then { _height = 2.5; _room = [10,25] };
        { private _radius = _x; { _spots pushBack (_position getPos [_radius,_x]) } forEach [0,45,90,135,180,225,270,315] } forEach _room;
        _spots = _spots apply { AGLToASL [_x select 0,_x select 1,((_x param [2,0]) max 0) + _height] };

        _result = (((allPlayers - entities "HeadlessClient_F") + (ALiVE_SpawnSources select { _x isEqualType objNull && {_x getVariable ["ALiVE_fairShareSource",false]} })) select { alive _x }) findIf {
            private _player = _x;
            private _eyes = eyePos _player;
            _spots findIf {
                private _distance = _player distance2D _x;
                _distance < FAIR_POP_CLOSE || {_distance < FAIR_POP_VIEW && {
                    !isNull objectParent _player || {
                        private _dir = _player getRelDir (ASLToAGL _x);
                        (_dir < FAIR_POP_ANGLE || {_dir > 360 - FAIR_POP_ANGLE}) && {!(terrainIntersectASL [_eyes,_x])} && {!(lineIntersects [_eyes,_x,_player])}
                    }
                }}
            } > -1
        } > -1;
    };

    // Has anything changed since this guard was let go? It is put away some seconds later, and by then it can be in a fight, or a
    // player can be near or have it in sight. Asked by the spawner as it's about to put it away. _args: the profile's data
    case "fairKeep": {
        private _why = "";
        private _men = (units (_args select 13)) select { alive _x };
        private _players = ((allPlayers - entities "HeadlessClient_F") + (ALiVE_SpawnSources select { _x isEqualType objNull && {_x getVariable ["ALiVE_fairShareSource",false]} }))
            select { alive _x };
        {
            private _target = vehicle _x;
            if ((behaviour _x) == "COMBAT") exitWith { _why = "in combat" };
            {
                private _distance = _x distance _target;
                if (_distance < FAIR_NEAR_PLAYER) exitWith {
                    // the nearest man is the one to log
                    { private _man = vehicle _x; { _distance = _distance min (_x distance _man) } forEach _players } forEach _men;
                    _why = format ["%1 m from a player",round _distance];
                };
                if (_distance < FAIR_VIEW_RANGE && {!isNull objectParent _x || {[_x,_target] call ALIVE_fnc_canSee}}) exitWith { _why = format ["in sight of a player %1 m away",round _distance] };
            } forEach _players;
            if (_why != "") exitWith {};
        } forEach _men;
        _result = _why != "";
        // it stays, and isn't looked at again for a while
        if (_result) then {
            private _id = _args select 4;
            ALiVE_fairLetGo deleteAt _id;
            ALiVE_fairLetAt deleteAt _id;
            (_logic get "fairLookedAt") set [_id,time];
            // if it was making room for one that was called in, another has to
            { _y set [1,false] } forEach ALiVE_fairCalled;
            ["ALiVE_fnc_profileActivatorPlayerProximity - Share Places between Players: %1 was to make room but stays: %2",_id,_why] call ALiVE_fnc_dump;
        };
    };

    case "reset": {
        (_logic get "spawnSources") resize 0;
        (_logic get "claims") resize 0;
        _logic set ["iteration",0];
        _logic set ["fairRound",[]];
        _logic set ["fairPlayers",createHashMap];
        _logic set ["fairPickedAt",-1e9];
        _logic set ["fairLookedAt",createHashMap];
        ALiVE_fairAreas = [];
        ALiVE_fairLetGo = createHashMap;
        ALiVE_fairCalled = createHashMap;
        ALiVE_fairBack = createHashMap;
        _result = true;
    };

    case "destroy": {
        [_logic,"reset"] call ALiVE_fnc_profileActivatorPlayerProximity;
        _result = true;
    };
};

[nil, _result] select (!isNil "_result")
