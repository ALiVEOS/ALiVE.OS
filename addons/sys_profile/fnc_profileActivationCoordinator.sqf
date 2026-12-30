#include "\x\alive\addons\sys_profile\script_component.hpp"
SCRIPT(profileActivationCoordinator);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_profileActivationCoordinator

Description:
Owns profile activation claims and the centralized spawn/despawn queues.
Profile activators publish desired-active claims; the profile spawner consumes
the resulting queues.

"approach" looks after waiting enemy groups that are on their way to a player:
they go first, a quiet group makes room for them, and none of them walks up to a
player while it is still virtual (#1393).

Parameters:
HashMap - Coordinator instance, or nil for create
String - Operation
Any - Operation arguments

Returns:
Any

Author:
SpyderBlack723
Jman
---------------------------------------------------------------------------- */

// A waiting enemy group on its way to a player (#1393). On foot it goes first from this far, a place is made for it from
// CLOSE_ROOM on, and it doesn't come nearer than CLOSE_LINE until it has one. A vehicle is as far as it drives in the
// seconds given
#define CLOSE_FIRST 600
#define CLOSE_ROOM 500
#define CLOSE_LINE 300
#define CLOSE_FIRST_SECONDS 60
#define CLOSE_ROOM_SECONDS 50
#define CLOSE_LINE_SECONDS 20
#define CLOSE_MOST 1500
// a quiet group is chosen to make room at most this often, and the one waiting goes one over the Active Limiter if it still
// has no place this long after
#define ROOM_INTERVAL 5
#define ROOM_WAIT 20
// what makes room is this far from every player and from every spawned enemy of its own, and stays virtual this long
#define ROOM_NEAR_PLAYER 500
#define ROOM_VIEW 1200
#define ROOM_ENEMY 800
#define ROOM_AWAY 90
// the costly look at who could see it, at most for this many groups at a time
#define ROOM_LOOKS 5
// with a long queue the look is spread over several frames, this many waiting groups in each
#define APPROACH_BATCH 15

params [
    "_logic",
    ["_operation", ""],
    ["_args", []]
];
private _result = nil;

switch (_operation) do {
    case "create": {
        private _activators = [];
        private _claimsByActivator = createHashMap;
        private _completedIterations = createHashMap;
        private _claimCounts = createHashMap;

        _result = createHashMapFromArray [
            ["activators", _activators],
            ["activatorByID", createHashMap],
            ["claimsByActivator", _claimsByActivator],
            ["completedIterations", _completedIterations],
            ["claimCounts", _claimCounts],
            [
                "claimState",
                [
                    _activators,
                    _completedIterations,
                    _claimCounts
                ]
            ],
            ["activatorReady", createHashMap],
            ["spawnQueue", []],
            ["spawnQueueMembership", createHashMap],
            ["pendingSpawns", createHashMap],
            ["nearestSources", []],
            ["nearestSourcesAt", 0],
            ["spawnQueueSweepCursor", 0],
            ["limiterFullSince", 0],
            ["despawnQueue", []],
            ["lastSpawnTime", 0],
            ["paused", false],
            ["approach", createHashMap],        // waiting enemy group on its way to a player -> [furthest it was, when room was made (-1: not yet), may it go over the limit]
            ["approachOrder", []],              // those of them that go first, the soonest there first
            ["approachAt", -1e9],
            ["approachLook", []],               // a look that isn't finished yet: groups still to look at, players' places, and what it has found so far
            ["roomAt", -1e9]
        ];
        ALiVE_approachHold = createHashMap;     // group -> [player's place, how near it may come], read by the profile simulator
        ALiVE_madeRoom = createHashMap;         // group that made room -> when, left out of the claims by the player activator
    };

    case "registerActivator": {
        private _activator = _args;
        private _activatorID = _activator get "id";
        private _implementation = _activator get "implementation";
        private _activatorByID = _logic get "activatorByID";

        if (
            _activatorID isEqualTo "" ||
            {isNil "_implementation"} ||
            {!isNil {_activatorByID get _activatorID}}
        ) exitWith {
            _result = false;
        };

        (_logic get "activators") pushBack _activator;
        _activatorByID set [_activatorID,_activator];
        (_logic get "claimsByActivator") set [_activatorID,createHashMap];
        (_logic get "completedIterations") set [_activatorID,0];
        (_logic get "activatorReady") set [_activatorID,false];

        _result = true;
    };

    case "unregisterActivator": {
        private _activatorID = _args;
        private _activatorByID = _logic get "activatorByID";
        private _activator = _activatorByID get _activatorID;

        if (isNil "_activator") exitWith {
            _result = false;
        };

        private _activators = _logic get "activators";
        private _activatorIndex = _activators find _activator;
        private _claimsByActivator = _logic get "claimsByActivator";
        private _activatorClaims = _claimsByActivator get _activatorID;
        private _claimCounts = _logic get "claimCounts";

        {
            private _claimCount = _claimCounts get _x;

            if (_claimCount <= 1) then {
                _claimCounts deleteAt _x;
            } else {
                _claimCounts set [_x,_claimCount - 1];
            };
        } forEach (keys _activatorClaims);

        if (_activatorIndex >= 0) then {
            _activators deleteAt _activatorIndex;
        };

        _activatorByID deleteAt _activatorID;
        _claimsByActivator deleteAt _activatorID;
        (_logic get "completedIterations") deleteAt _activatorID;
        (_logic get "activatorReady") deleteAt _activatorID;

        _result = true;
    };

    case "applyBatch": {
        // Batch: [activatorID,iteration,complete,claims,collectDespawns]
        _args params [
            "_activatorID",
            "_iteration",
            "_complete",
            "_claims",
            "_collectDespawns"
        ];

        private _claimState = _logic get "claimState";
        private _completedIterations = _claimState select 1;
        private _claimCounts = _claimState select 2;
        private _claimsByActivator = _logic get "claimsByActivator";
        private _activatorClaims = _claimsByActivator get _activatorID;

        if (isNil "_activatorClaims") exitWith {
            _result = false;
        };

        private _spawnQueue = _logic get "spawnQueue";
        private _spawnQueueMembership = _logic get "spawnQueueMembership";
        private _profilesById = [MOD(profileHandler),"profilesById"] call ALIVE_fnc_hashGet;

        if (isNil "_profilesById" || {typeName _profilesById != "HASHMAP"}) then {
            _profilesById = createHashMap;
        };

        {
            if (isNil {_activatorClaims get _x}) then {
                private _claimCount = _claimCounts get _x;
                _claimCounts set [
                    _x,
                    if (isNil "_claimCount") then {
                        1
                    } else {
                        _claimCount + 1
                    }
                ];
            };

            _activatorClaims set [_x,_iteration];

            if (isNil {_spawnQueueMembership get _x}) then {
                private _profile = _profilesById get _x;

                if (
                    !isNil "_profile" &&
                    {_profile isEqualType []} &&
                    {count _profile > 2} &&
                    {(_profile select 2) isEqualType []} &&
                    {count (_profile select 2) > 5} &&
                    {(_profile select 2 select 1) isEqualType false} &&
                    {!(_profile select 2 select 1)}
                ) then {
                    private _profileData = _profile select 2;
                    private _shouldQueue = (_profileData select 5) isEqualTo "entity";

                    if (!_shouldQueue) then {
                        private _vehicleAssignments = [_profile,"vehicleAssignments"] call ALiVE_fnc_hashGet;
                        _shouldQueue =
                            isNil "_vehicleAssignments" ||
                            {!(_vehicleAssignments isEqualType [])} ||
                            {count _vehicleAssignments <= 1} ||
                            {!((_vehicleAssignments select 1) isEqualType [])} ||
                            {(_vehicleAssignments select 1) isEqualTo []} ||
                            // every group it names is gone, so none of them will ever spawn it: the spawner drops
                            // those links and spawns it as an empty vehicle (RSS7 static guns, 14 Nov)
                            {((_vehicleAssignments select 1) findIf { !isNil {_profilesById get _x} }) == -1};
                    };

                    if (_shouldQueue) then {
                        _spawnQueue pushBack _x;
                        _spawnQueueMembership set [_x,true];
                    };
                };
            };
        } forEach _claims;

        if (_complete) then {
            _completedIterations set [_activatorID,_iteration];

            {
                private _claimIteration = _activatorClaims get _x;

                if (_claimIteration < _iteration) then {
                    _activatorClaims deleteAt _x;

                    private _claimCount = _claimCounts get _x;

                    if (_claimCount <= 1) then {
                        _claimCounts deleteAt _x;
                    } else {
                        _claimCounts set [_x,_claimCount - 1];
                    };
                };
            } forEach (keys _activatorClaims);

            (_logic get "activatorReady") set [_activatorID,true];
        };

        if (
            _complete &&
            {_collectDespawns} &&
            {(_logic get "despawnQueue") isEqualTo []}
        ) then {
            private _allActivatorsReady = true;
            private _readyByActivator = _logic get "activatorReady";

            {
                if !(_readyByActivator get (_x get "id")) exitWith {
                    _allActivatorsReady = false;
                };
            } forEach (_logic get "activators");

            if (_allActivatorsReady) then {
                private _despawnQueue = _logic get "despawnQueue";
                private _iterationSnapshot = createHashMap;

                {
                    private _registeredActivatorID = _x get "id";
                    _iterationSnapshot set [_registeredActivatorID,_completedIterations get _registeredActivatorID];
                } forEach (_logic get "activators");

                private _activeProfiles = [MOD(profileHandler),"profilesActive"] call ALiVE_fnc_hashGet;
                private _byID = [MOD(profileHandler),"profilesById"] call ALiVE_fnc_hashGet;
                if (isNil "_byID" || {!(_byID isEqualType createHashMap)}) then { _byID = createHashMap };

                {
                    if (isNil {_claimCounts get _x}) then {
                        _despawnQueue pushBack [_x,_iterationSnapshot];
                    } else {
                        // A group whose men were all deleted (not killed) stays active with nobody in it while a
                        // player is near, so it never despawns and never comes back (arismagicgr, #1178). It goes
                        // through the despawn anyway, which takes deleted men off and retires a profile left with
                        // none. Only when every man is gone: a profile with anyone still in it is left alone
                        private _p = _byID get _x;
                        private _isGhost = {
                            // every man of an active entity profile deleted: none killed (a kill takes him off the list), none left alive
                            // or dead, and not a spawn that left gaps of its own or a player's group
                            private _d = _this select 2;
                            (_d select 5) == "entity" && {_d select 1} && {(_d select 21) isNotEqualTo []} && {((_d select 21) findIf { !isNull _x }) < 0}
                            && {!([_this, "spawnIncomplete", false] call ALIVE_fnc_hashGet)} && {!([_this, "isPlayer", false] call ALIVE_fnc_hashGet)}
                        };
                        if (!isNil "_p" && {_p call _isGhost}) then {
                            _despawnQueue pushBack [_x,_iterationSnapshot];
                        };
                    };
                } forEach _activeProfiles;
            };
        };

        _result = true;
    };

    // Once a second, from the spawner. A group in range but over the Active Limiter waits virtual and goes on walking: it
    // could walk right up to a player and appear next to them when a place came free. Now an enemy group on its way there
    // goes before everyone else, a quiet group a long way off makes room for it, and it waits further out until it is in.
    // Returns whether the look is finished: until it is, the spawner calls again in the next frame, and what the last one
    // found stays in force
    case "approach": {
        private _approach = _logic getOrDefault ["approach",createHashMap,true];
        private _pending = _logic get "pendingSpawns";
        private _claimCounts = _logic get "claimCounts";
        private _profilesById = [MOD(profileHandler),"profilesById"] call ALiVE_fnc_hashGet;
        // someone flying isn't walked up to, and sees them from far off anyway
        private _players = ((allPlayers - entities "HeadlessClient_F")
            + (ALiVE_SpawnSources select { _x isEqualType objNull && {_x getVariable ["ALiVE_fairShareSource",false]} })) select { alive _x };
        private _look = _logic getOrDefault ["approachLook",[]];
        if (count _look == 0) then {
            _logic set ["approachAt",time];
            private _spots = [];
            {
                private _vehicle = vehicle _x;
                private _place = getPosATL _x;
                private _side = side group _x;
                if (
                    !(_vehicle isKindOf "Air" && {((getPos _vehicle) select 2) > 10}) &&
                    {_spots findIf { (_x select 1) isEqualTo _side && {(_x select 0) distance2D _place < 30} } == -1}
                ) then { _spots pushBack [_place,_side,["EAST","WEST","GUER"] select { (_side getFriend ([_x] call ALIVE_fnc_sideTextToObject)) < 0.6 }] };
            } forEach _players;
            _look = [if (_spots isEqualTo []) then { [] } else { +(_logic get "spawnQueue") },_spots,createHashMap,createHashMap,[]];
            _logic set ["approachLook",_look];
        };
        _look params ["_queue","_spots","_now","_hold","_order"];

        ///////////////////////////////////////
        //   Who Is on the Way to a Player
        ///////////////////////////////////////

        private _batch = _queue select [0,APPROACH_BATCH];
        _queue deleteRange [0,APPROACH_BATCH];
        if (_batch isNotEqualTo []) then {
            private _waiting = [];
            private _positions = [];
            {
                private _profile = _profilesById get _x;
                if (!isNil "_profile" && {!isNil {_claimCounts get _x}} && {!(_x in _pending)}) then {
                    private _data = _profile select 2;
                    if (
                        (_data select 5) == "entity" && {!(_data select 1)} && {!(_data select 30)} &&
                        {(_data select 16) isNotEqualTo []} && {(_data select 9) isEqualTo []} &&
                        {(_data select 3) in ["EAST","WEST","GUER"]} && {!surfaceIsWater (_data select 2)}
                    ) then {
                        _waiting pushBack [_x,_profile];
                        _positions pushBack (_data select 2);
                    };
                };
            } forEach _batch;

            private _nearest = createHashMap;   // place in _waiting -> [distance, player's place]
            {
                _x params ["_place","","_enemySides"];
                {
                    if (((((_waiting select _x) select 1) select 2) select 3) in _enemySides) then {
                        private _distance = (_positions select _x) distance2D _place;
                        if (_distance < ((_nearest getOrDefault [_x,[1e10]]) select 0)) then { _nearest set [_x,[_distance,_place]] };
                    };
                } forEach (_positions inAreaArrayIndexes [_place,CLOSE_MOST,CLOSE_MOST,0,false]);
            } forEach _spots;

            {
                _y params ["_distance","_place"];
                (_waiting select _x) params ["_id","_profile"];
                private _data = _profile select 2;
                private _speed = ((_data select 22) param [1,4]) max 1;
                private _onFoot = (_data select 8) isEqualTo [];
                ([[CLOSE_FIRST,CLOSE_ROOM,CLOSE_LINE],[
                    (CLOSE_FIRST max (_speed * CLOSE_FIRST_SECONDS)) min CLOSE_MOST,
                    (CLOSE_ROOM max (_speed * CLOSE_ROOM_SECONDS)) min CLOSE_MOST,
                    (CLOSE_LINE max (_speed * CLOSE_LINE_SECONDS)) min CLOSE_MOST
                ]] select !_onFoot) params ["_first","_room","_line"];
                if (
                    _distance <= _first &&
                    // left as they were: aircraft and boats, anyone still in the air, a task's wave, a delivery on its way
                    {((_data select 2) param [2,0]) < 20} &&
                    {(_data select 28) isEqualTo []} &&
                    {([_profile,"simProtectUntil",-1] call ALiVE_fnc_hashGet) <= time} &&
                    {!((_data select 33) isEqualTo true && {([_profile,"busyReason",""] call ALiVE_fnc_hashGet) isEqualTo "logistics"})} &&
                    {(_data select 8) findIf {
                        private _vehicle = _profilesById get _x;
                        !isNil "_vehicle" && { private _class = (_vehicle select 2) select 11; _class isKindOf "Air" || {_class isKindOf "Ship"} }
                    } == -1}
                ) then {
                    private _was = _approach getOrDefault [_id,[_distance,-1,false]];
                    _was set [0,(_was select 0) max _distance];
                    _now set [_id,_was];
                    _hold set [_id,[_place,_line]];
                    // nearer than it was, so it really is coming, or as good as at the line. One passing by, or a patrol walking
                    // its round, waits its turn like the others until it gets there
                    private _atLine = _distance <= _line + (50 max ([0,_speed * 10] select !_onFoot));
                    if (_atLine || {!(_data select 25) && {_distance < (_was select 0) - 10}}) then {
                        _order pushBack [_distance / _speed,_id,_atLine || {_distance <= _room},_data select 3];
                    };
                };
            } forEach _nearest;
        };
        if (_queue isNotEqualTo []) exitWith { _result = false };

        _result = true;
        // someone may have come in or been taken away since the first frame of the look
        _order = _order select { private _profile = _profilesById get (_x select 1); !isNil "_profile" && {!((_profile select 2) select 1)} };
        _order sort true;
        _logic set ["approachLook",[]];
        _logic set ["approach",_now];
        _logic set ["approachOrder",_order apply { _x select 1 }];
        ALiVE_approachHold = _hold;

        ///////////////////////////////////////
        //   Those That Made Room Earlier
        ///////////////////////////////////////

        {
            private _at = ALiVE_madeRoom get _x;
            private _profile = _profilesById get _x;
            if (
                isNil "_profile" ||
                {
                    // still spawned: a Zeus, a drone or a kill box holds it. Virtual: its time is up, or a player is close to it
                    if ((_profile select 2) select 1) then { time - _at > ROOM_WAIT } else {
                        private _position = (_profile select 2) select 2;
                        time - _at > ROOM_AWAY || {_players findIf { _x distance2D _position < ROOM_NEAR_PLAYER } > -1}
                    }
                }
            ) then { ALiVE_madeRoom deleteAt _x };
        } forEach (keys ALiVE_madeRoom);

        ///////////////////////////////////////
        //   Make Room for the Next One
        ///////////////////////////////////////

        private _limit = [MOD(profileSystem),"activeLimiter"] call ALiVE_fnc_profileSystem;
        private _active = [MOD(profileHandler),"getActiveEntities"] call ALiVE_fnc_profileHandler;
        // 0 is "spawn nothing", so nobody goes over that
        if (_limit < 1 || {count _active + count _pending < _limit}) exitWith {};

        { private _call = _now get (_x select 1); if ((_call select 1) >= 0 && {time - (_call select 1) > ROOM_WAIT}) then { _call set [2,true] } } forEach _order;
        // one that asked before and still waits asks again: another may have had the place
        private _next = _order findIf { (_x select 2) && { private _at = (_now get (_x select 1)) select 1; _at < 0 || {time - _at > ROOM_WAIT} } };
        if (_next < 0 || {time - (_logic getOrDefault ["roomAt",-1e9]) < ROOM_INTERVAL}) exitWith {};
        _logic set ["roomAt",time];

        // who is on the map, for "no enemy near it": those on their way in count as well
        private _onMap = [];
        {
            private _leader = leader _x;
            if (alive _leader && {side _x in [west,east,resistance]}) then { _onMap pushBack [getPosATL _leader,side _x] };
        } forEach allGroups;
        { _onMap pushBack [((_profilesById get (_x select 1)) select 2) select 2,[_x select 3] call ALIVE_fnc_sideTextToObject] } forEach _order;

        private _spawnedAt = _logic getOrDefault ["spawnedAt",createHashMap];
        private _upFor = missionNamespace getVariable ["ALiVE_despawnHold",90];
        private _ranked = [];
        {
            private _profile = _profilesById get _x;
            if (
                !isNil "_profile" && {!(_x in ALiVE_madeRoom)} &&
                {!(_x in (missionNamespace getVariable ["ALiVE_fairLetGo",createHashMap]))} &&
                {!(_x in (missionNamespace getVariable ["ALiVE_fairCalled",createHashMap]))} &&
                {time - (_spawnedAt getOrDefault [_x,-1e9]) >= _upFor}
            ) then {
                private _data = _profile select 2;
                private _position = _data select 2;
                // standing guard, on foot, with no job for another module
                if (
                    !(_data select 30) && {(_data select 3) in ["EAST","WEST","GUER"]} &&
                    {(_data select 16) isEqualTo []} && {(_data select 8) isEqualTo []} && {(_data select 9) isEqualTo []} && {(_data select 28) isEqualTo []} &&
                    {!((_data select 33) isEqualTo true) || {([_profile,"busyReason",""] call ALiVE_fnc_hashGet) isEqualTo "post"}}
                ) then {
                    private _distance = selectMin (_players apply { _x distance2D _position });
                    if (_distance > ROOM_NEAR_PLAYER) then {
                        private _side = [_data select 3] call ALIVE_fnc_sideTextToObject;
                        if (_onMap findIf { (_side getFriend (_x select 1)) < 0.6 && {(_x select 0) distance2D _position < ROOM_ENEMY} } == -1) then { _ranked pushBack [_distance,_x] };
                    };
                };
            };
        } forEach _active;
        _ranked sort false;     // the furthest from any player first

        private _given = "";
        {
            if (_forEachIndex >= ROOM_LOOKS) exitWith {};
            private _id = _x select 1;
            if ([_logic,"quiet",(_profilesById get _id) select 2] call ALiVE_fnc_profileActivationCoordinator) exitWith { _given = _id };
        } forEach _ranked;

        private _call = _now get ((_order select _next) select 1);
        if (_given != "") then {
            ALiVE_madeRoom set [_given,time];
            _call set [1,time];
        } else {
            // nobody can: it may go one over the limit, one at a time (the spawner)
            _call set [1,time];
            _call set [2,true];
        };
        ["ALiVE_fnc_profileActivationCoordinator - %1 is on its way to a player and the Active Limiter is full: %2",
            (_order select _next) select 1, if (_given != "") then { format ["%1, a quiet group nobody can see, makes room",_given] } else { "no quiet group can make room, so it may go one over the limit" }] call ALiVE_fnc_dump;
    };

    // Can this spawned group go virtual unnoticed? None of its men in a fight, near a player or in sight of one. Asked when it is
    // chosen and again as it is put away. _args: the profile's data
    case "quiet": {
        private _men = (units (_args select 13)) select { alive _x };
        private _players = ((allPlayers - entities "HeadlessClient_F")
            + (ALiVE_SpawnSources select { _x isEqualType objNull && {_x getVariable ["ALiVE_fairShareSource",false]} })) select { alive _x };
        _result = _men isNotEqualTo [] && {
            _men findIf {
                private _man = vehicle _x;
                (behaviour _x) in ["COMBAT","STEALTH"] || {
                    _players findIf {
                        private _distance = _x distance _man;
                        _distance < ROOM_NEAR_PLAYER || {_distance < ROOM_VIEW && {!isNull objectParent _x || {[_x,_man] call ALIVE_fnc_canSee}}}
                    } > -1
                }
            } == -1
        };
    };

    case "hasClaim": {
        _result = !isNil {(_logic get "claimCounts") get _args};
    };

    case "reset": {
        (_logic get "spawnQueue") resize 0;
        (_logic get "despawnQueue") resize 0;
        _logic set ["spawnQueueMembership", createHashMap];
        _logic set ["lastSpawnTime", 0];
        // pendingSpawns is deliberately NOT cleared. Reset runs when the
        // modules pause, which does not stop a spawn already running, so
        // emptying it here would leave those groups uncounted and let the
        // first frames after an unpause dispatch into slots they are about
        // to take. The spawner prunes it every frame anyway.
        _logic set ["spawnQueueSweepCursor", 0];
        _logic set ["limiterFullSince", 0];
        _logic set ["nearestSources", []];
        _logic set ["nearestSourcesAt", 0];
        _logic set ["approach", createHashMap];
        _logic set ["approachOrder", []];
        _logic set ["approachLook", []];
        ALiVE_approachHold = createHashMap;
        ALiVE_madeRoom = createHashMap;

        (_logic get "claimState") params [
            "_activators",
            "_completedIterations",
            "_claimCounts"
        ];
        private _claimsByActivator = _logic get "claimsByActivator";
        private _readyByActivator = _logic get "activatorReady";

        {
            _claimCounts deleteAt _x;
        } forEach (keys _claimCounts);

        {
            private _activatorID = _x get "id";
            _claimsByActivator set [_activatorID,createHashMap];
            _completedIterations set [_activatorID,0];
            _readyByActivator set [_activatorID,false];

            [_x,"reset"] call (_x get "implementation");
        } forEach _activators;

        _result = true;
    };

    case "destroy": {
        [_logic,"reset"] call ALiVE_fnc_profileActivationCoordinator;
        (_logic get "activators") resize 0;
        _logic set ["activatorByID", createHashMap];
        _logic set ["claimsByActivator", createHashMap];
        _logic set ["completedIterations", createHashMap];
        _logic set ["claimCounts", createHashMap];
        _logic set ["claimState", []];
        _logic set ["activatorReady", createHashMap];
        _result = true;
    };
};

[nil, _result] select (!isNil "_result")
