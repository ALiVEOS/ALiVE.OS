#include "\x\alive\addons\sys_profile\script_component.hpp"
SCRIPT(profileEntity);

/* ----------------------------------------------------------------------------
Function: MAINCLASS
Description:
Entity profile class

Parameters:
Nil or Object - If Nil, return a new instance. If Object, reference an existing instance.
String - The selected function
Array - The selected parameters

Returns:
Any - The new instance or the result of the selected function and parameters

Attributes:
Boolean - debug - Debug enable, disable or refresh
Boolean - state - Store or restore state
String - profileID - Set the profile object id
String - companyID - Set the profile company id
Array - unitClasses - Set the profile class names
Array - position - Set the profile group position
Array - positions - Set the profile units positions
Array - damages - Set the profile units damages
Array - ranks - Set the profile units ranks
String - side - Set the profile side
String - leaderID - Set the profile group leader profile object id
String - vehicleIDs - Set the profile vehicle profile object id
Boolean - active - Flag for if the agents are spawned
Object - unit - Reference to the spawned units
None - unitCount - Returns the count of group units
None - unitIndexes - Returns the count of group units
Array - speedPerSecond - Returns the speed per second array
Hash - addVehicleAssignment - Add a profile vehicle assignment array to the profile waypoint array
None - clearVehicleAssignments - Clear the profile vehicle assignments array
Hash - addWaypoint - Add a profile waypoint object to the profile waypoint array
None - clearWaypoints - Clear the profile waypoint array
Array - rebuildWaypointPaths - Repair applied waypoints and requeue pending orders from the current position
Array - mergePositions - Sets the position of all sub units to the passed position
Array - addUnit - Add a unit to the group [_class,_position,_damage]
Scalar - removeUnit - Remove a unit from the group
None - spawn - Spawn the group from the profile data
None - despawn - De-Spawn the group from the profile data

Examples:
(begin example)
// create a profile
_logic = [nil, "create"] call ALIVE_fnc_profileEntity;

// init the profile
_result = [_logic, "init"] call ALIVE_fnc_profileEntity;

// set the profile id
_result = [_logic, "profileID", "agent_01"] call ALIVE_fnc_profileEntity;

// set the profile company id
_result = [_logic, "companyID", "company_01"] call ALIVE_fnc_profileEntity;

// set the unit class of the profile
_result = [_logic, "unitClasses", ["B_Soldier_F","B_Soldier_F"]] call ALIVE_fnc_profileEntity;

// set the profile position
_result = [_logic, "position", getPos player] call ALIVE_fnc_profileEntity;

// set the profile units positions
_result = [_logic, "positions", [getPos player,getPos player]] call ALIVE_fnc_profileEntity;

// set the unit damage of the profile
_result = [_logic, "damages", [true,true]] call ALIVE_fnc_profileEntity;

// set the unit rank of the profile
_result = [_logic, "ranks", ["PRIVATE","CORPORAL"]] call ALIVE_fnc_profileEntity;

// set the profile side
_result = [_logic, "side", "WEST"] call ALIVE_fnc_profileEntity;

// set the vehicle object ids
_result = [_logic, "vehicleIDs", ["vehicle_01","vehicle_02"]] call ALIVE_fnc_profileEntity;

// set the profile is active
_result = [_logic, "active", true] call ALIVE_fnc_profileEntity;

// get the group leader
_result = [_logic, "leader"] call ALIVE_fnc_profileEntity;

// set the profile group
_result = [_logic, "group", _group] call ALIVE_fnc_profileEntity;

// set the profile units object references
_result = [_logic, "units", [_unit,_unit]] call ALIVE_fnc_profileEntity;

// get the profile units count
_result = [_logic, "unitCount"] call ALIVE_fnc_profileEntity;

// get the profile units indexes
_result = [_logic, "unitIndexes"] call ALIVE_fnc_profileEntity;

// get the profile speed per second
_result = [_logic, "speedPerSecond"] call ALIVE_fnc_profileEntity;

// add a vehicle assignment to the profile vehicle assignment array
_result = [_logic, "addVehicleAssignment", _profileVehicleAssignment] call ALIVE_fnc_profileEntity;

// clear all vehicle assignments in the profiles vehicle assignment array
_result = [_logic, "clearVehicleAssignments"] call ALIVE_fnc_profileEntity;

// add a waypoint to the profile waypoint array
_result = [_logic, "addWaypoint", _profileWaypoint] call ALIVE_fnc_profileEntity;

// clear all waypoints in the profiles waypoint array
_result = [_logic, "clearWaypoints"] call ALIVE_fnc_profileEntity;

// set all unit positions to the current profile position
_result = [_logic, "mergePositions"] call ALIVE_fnc_profileEntity;

// add a unit to the group profile
_result = [_logic, "addUnit", ["B_Soldier_F",getPos player,0]] call ALIVE_fnc_profileEntity;

// remove a unit from the group profile by unit index
_result = [_logic, "removeUnit", 1] call ALIVE_fnc_profileEntity;

// spawn the group from the profile
_result = [_logic, "spawn"] call ALIVE_fnc_profileEntity;

// despawn the group from the profile
_result = [_logic, "despawn"] call ALIVE_fnc_profileEntity;

(end)

See Also:

Author:
ARJay
Jman
Goldwep

Peer reviewed:
nil
---------------------------------------------------------------------------- */

#define SUPERCLASS ALIVE_fnc_profile
#define MAINCLASS ALIVE_fnc_profileEntity

#define MTEMPLATE "ALiVE_PROFILEENTITY_%1"

TRACE_1("profileEntity - input",_this);

params [
    ["_logic", objNull, [objNull,[]]],
    ["_operation", "", [""]],
    ["_args", objNull, [objNull,grpNull,[],"",0,true,false]]
];

private _result = true;

PROFILE_SCOPE(OPERATION, _operation)

switch(_operation) do {

    case "create": {

        _result = [] call ALiVE_fnc_hashCreate;

    };

    case "init": {
        if (isServer) then {
            [_logic,"init"] call SUPERCLASS;

            [_logic, [
                ["type", "entity"],                                                  // select 2 select 5
                ["vehiclesInCommandOf", []],                                         // select 2 select 8
                ["vehiclesInCargoOf", []],                                           // select 2 select 9
                ["leader", objNull],                                                 // select 2 select 10
                ["unitClasses", []],                                                 // select 2 select 11
                ["unitCount", 0],                                                    // select 2 select 12
                ["group", grpNull],                                                  // select 2 select 13
                ["companyID", ""],                                                   // select 2 select 14
                ["groupID", ""],                                                     // select 2 select 15
                ["waypoints", []],                                                   // select 2 select 16
                ["waypointsCompleted", []],                                          // select 2 select 17
                ["positions", []],                                                   // select 2 select 18
                ["damages", []],                                                     // select 2 select 19
                ["ranks", []],                                                       // select 2 select 20
                ["units", []],                                                       // select 2 select 21
                ["speedPerSecond", "Man" call ALIVE_fnc_vehicleGetSpeedPerSecond],   // select 2 select 22
                ["despawnPosition", [0,0]],                                          // select 2 select 23
                ["hasSimulated", false],                                             // select 2 select 24
                ["isCycling", false],                                                // select 2 select 25
                ["activeCommands", []],                                              // select 2 select 26
                ["inactiveCommands", []],                                            // select 2 select 27
                ["spawnType", []],                                                   // select 2 select 28
                ["faction", []],                                                     // select 2 select 29
                ["isPlayer", false],                                                 // select 2 select 30
                ["_rev", ""],                                                        // select 2 select 31
                ["_id", ""],                                                         // select 2 select 32
                ["busy", false],                                                     // select 2 select 33
                ["pendingWaypointPaths", []],                                        // select 2 select 34
                ["isSPE", false],                                                    // select 2 select 35
                ["aiBehaviour", "SAFE"],                                             // select 2 select 36
                ["onEachSpawn", ""],                                                 // select 2 select 37
                ["onEachSpawnOnce", true],                                           // select 2 select 38
                ["combatScanPending", true],                                         // select 2 select 39
                // The simulator writes this on every tick. It was missing from this
                // list, so the first write APPENDED it and every entity profile ran
                // 41 values long while the list here said 40. Nothing read past 39 so
                // nothing broke, but the declared layout was untrue and the next field
                // added at 40 would have landed on top of it.
                //
                // -1 means never simulated, and it has to be a sentinel rather than a
                // real time: init runs before the simulator, so ALiVE_simulationTime
                // may not exist yet. It must not be 0 either. The reader turns this
                // into the seconds elapsed since the last tick, which drives move
                // distance and combat damage, so a profile created ten minutes into a
                // mission would take a single step worth ten minutes.
                ["timeLastSim", -1]                                                  // select 2 select 40
            ]] call ALiVE_fnc_hashSetMany;
        };
    };

    case "debug": {
        // Only the profile handler turns a profile's debug on. A refresh already under way when debug was turned off
        // (a move, a spawn) asked for its markers again just after, and they stayed on the map for good (#1242)
        if (_args isEqualType true && {_args} && {!isNil "ALIVE_profileHandler"} && {!([ALIVE_profileHandler, "debug", false] call ALIVE_fnc_hashGet)}) then { _args = false };
        if (_args isEqualType true) then {
            [_logic,"debug", _args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"debug"] call ALIVE_fnc_hashGet;
        };

        [_logic,"deleteDebugMarkers"] call MAINCLASS;

        if (_args) then {
            [_logic,"createDebugMarkers"] call MAINCLASS;
        };
    };

    case "active": {
        if (_args isEqualType true) then {
            [_logic,"active", _args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"active"] call ALIVE_fnc_hashGet;
        };
    };

    case "profileID": {
        if (_args isEqualType "") then {
            [_logic,"profileID", _args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"profileID"] call ALIVE_fnc_hashGet;
        };
    };

    case "side": {
        if (_args isEqualType "") then {
            [_logic,"side", _args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"side"] call ALIVE_fnc_hashGet;
        };
    };

    case "faction": {
        if (_args isEqualType "") then {
            // as the faction class spells it, whatever case the group or unit wrote it in
            [_logic,"faction", _args call ALIVE_fnc_profileFactionName] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"faction"] call ALIVE_fnc_hashGet;
        };
    };

    case "objectType": {
        if (_args isEqualType "") then {
            [_logic,"objectType", _args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"objectType"] call ALIVE_fnc_hashGet;
        };
    };

    case "companyID": {
        if (_args isEqualType "") then {
            [_logic,"companyID", _args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"companyID"] call ALIVE_fnc_hashGet;
        };
    };

    case "unitClasses": {
        if (_args isEqualType []) then {
            [_logic,"unitClasses", _args] call ALIVE_fnc_hashSet;
            [_logic,"unitCount", count _args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"unitClasses"] call ALIVE_fnc_hashGet;
        };
    };

    case "position": {
        if (_args isEqualType []) then {
            // Refuse the map corner as well as an empty pair: the position of a group
            // whose leader is gone reads [0,0,0], and storing it moved the group there
            // (the Command tablet then drew it in the bottom-left corner)
            if (count _args >= 2 && {(_args select [0,2]) isNotEqualTo [0,0]}) then {
                if (count _args == 2) then  {
                    _args pushback 0;
                };

                PROFILE_SCOPE(ENTITYSETPOS, "ALiVE profileEntity: position update")
                private _spacialGrid = [ALiVE_profileSystem,"spacialGridProfiles"] call ALiVE_fnc_hashGet;

                private _currPos = _logic select 2 select 2;
                [_logic,"position", _args] call ALIVE_fnc_hashSet;
                PROFILE_SCOPE(SPACIALGRIDMOVE, "ALiVE profileEntity: spacial grid move")
                _spacialGrid call ["move", [_currPos, _args, _logic]];
                PROFILE_SCOPE_END(SPACIALGRIDMOVE)

                if ([_logic,"debug"] call ALIVE_fnc_hashGet) then {
                    // Throttle marker refreshes to at most once every 2s per profile.
                    // Position updates can fire per frame for active profiles; without this
                    // the debug path rebuilds markers per frame and tanks FPS (issue #838).
                    private _last = [_logic,"debugMarkerLastRefresh",0] call ALIVE_fnc_hashGet;
                    if (diag_tickTime - _last >= 2) then {
                        [_logic,"debugMarkerLastRefresh", diag_tickTime] call ALIVE_fnc_hashSet;
                        [_logic,"debug", true] call MAINCLASS;
                    };
                };

                PROFILE_SCOPE_END(ENTITYSETPOS)
            };
        } else {
            _result = _logic select 2 select 2;
        };
    };

    case "despawnPosition": {
        if (_args isEqualType []) then {
            [_logic,"despawnPosition", _args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"despawnPosition"] call ALIVE_fnc_hashGet;
        };
    };

    case "positions": {
        if (_args isEqualType []) then {
            [_logic,"positions", _args] call ALIVE_fnc_hashSet;
        } else {
            _result = _logic select 2 select 18; //[_logic,"positions"] call ALIVE_fnc_hashGet;
        };
    };

    case "damages": {
        if (_args isEqualType []) then {
            [_logic,"damages", _args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"damages"] call ALIVE_fnc_hashGet;
        };
    };

    case "ranks": {
        if (_args isEqualType []) then {
            [_logic,"ranks", _args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"ranks"] call ALIVE_fnc_hashGet;
        };
    };

    case "leader": {
        if (_args isEqualType objnull) then {
            [_logic,"leader", _args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"leader"] call ALIVE_fnc_hashGet;
        };
    };

    case "group": {
        if (_args isEqualType grpNull) then {
            [_logic,"group", _args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"group"] call ALIVE_fnc_hashGet;
        };
    };

    case "units": {
        if (_args isEqualType []) then {
            [_logic,"units", _args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"units"] call ALIVE_fnc_hashGet;
        };
    };

    case "spawnType": {
        if (_args isEqualType []) then {
            [_logic,"spawnType", _args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"spawnType"] call ALIVE_fnc_hashGet;
        };
    };

    case "isPlayer": {
        if (_args isEqualType true) then {
            [_logic,"isPlayer", _args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"isPlayer"] call ALIVE_fnc_hashGet;
        };
    };

    case "busy": {
        if (_args isEqualType true) then {
            [_logic,"busy", _args] call ALIVE_fnc_hashSet;
            // why it's held, shown by the War Room, goes with the hold
            if (!_args) then { [_logic,"busyReason", ""] call ALIVE_fnc_hashSet };
        } else {
            _result = [_logic,"busy"] call ALIVE_fnc_hashGet;
        };
    };
    
    case "isSPE": {
        if (_args isEqualType true) then {
            [_logic,"isSPE",_args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"isSPE"] call ALIVE_fnc_hashGet;
        };
    };
    
    case "aiBehaviour": {
        if (_args isEqualType "") then {
            [_logic,"aiBehaviour", _args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"aiBehaviour"] call ALIVE_fnc_hashGet;
        };
    };

    // A pathfinding procedure for this group alone (#1059), by name: "LandRoad" to keep a group
    // to roads, or one the mission added with addPathfindingProcedure. "" goes back to the one its
    // vehicle decides. A name the pathfinder doesn't know is ignored when the route is planned.
    case "pathfindingProcedure": {
        if (_args isEqualType "") then {
            [_logic,"pathfindingProcedure", _args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"pathfindingProcedure",""] call ALIVE_fnc_hashGet;
        };
    };

    case "onEachSpawn": {
        if (_args isEqualType "") then {
            [_logic,"onEachSpawn", _args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"onEachSpawn"] call ALIVE_fnc_hashGet;
        };
    };

    case "onEachSpawnOnce": {
        if (_args isEqualType true) then {
            [_logic,"onEachSpawnOnce", _args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"onEachSpawnOnce"] call ALIVE_fnc_hashGet;
        };
    };
    
    case "ignore_HC": {
        if (_args isEqualType true) then {
            [_logic,"ignore_HC", _args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"ignore_HC"] call ALIVE_fnc_hashGet;
        };
    };

    case "unitCount": {
        private _unitClasses = _logic select 2 select 11; //[_logic,"unitClasses"] call ALIVE_fnc_hashGet;
        private _unitCount = count _unitClasses;
        [_logic,"unitCount",_unitCount] call ALIVE_fnc_hashSet;

        _result = _unitCount;
    };

    case "unitIndexes": {
        private _unitCount = [_logic, "unitCount"] call MAINCLASS;
        private _unitIndexes = [];

        for "_i" from 0 to _unitCount - 1 do {
            _unitIndexes pushback _i;
        };

        _result = _unitIndexes;
    };

    case "speedPerSecond": {
        if (_args isEqualType []) then {
            [_logic,"speedPerSecond",_args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"speedPerSecond"] call ALIVE_fnc_hashGet;
        };
    };

    case "addVehicleAssignment": {
        if (_args isEqualType []) then {
            private _assignment = _args;

            _assignment params ["_vehicleID","_entityID","_assignmentData"];

            private _assignments = _logic select 2 select 7; //[_logic,"vehicleAssignments"] call ALIVE_fnc_hashGet;
            [_assignments,_vehicleID, _args] call ALIVE_fnc_hashSet;

            // take assignments and determine if this entity is in command of any of them
            private _vehiclesInCommandOf = [_assignments,_logic] call ALIVE_fnc_profileVehicleAssignmentsGetInCommand;
            [_logic,"vehiclesInCommandOf", _vehiclesInCommandOf] call ALIVE_fnc_hashSet;

            // take assignments and determine if this entity is in cargo of any of them
            private _vehiclesInCargoOf = [_assignments,_logic] call ALIVE_fnc_profileVehicleAssignmentsGetInCargo;
            [_logic,"vehiclesInCargoOf", _vehiclesInCargoOf] call ALIVE_fnc_hashSet;

            // take assignments and determine the max speed per second for the entire group
            private _newSpeedPerSecond = [_assignments,_logic] call ALIVE_fnc_profileVehicleAssignmentsGetSpeedPerSecond;
            [_logic,"speedPerSecond", _newSpeedPerSecond] call ALIVE_fnc_hashSet;

            // if spawned make the unit get in
            private _active = _logic select 2 select 1; //[_logic,"active"] call ALIVE_fnc_hashGet
            if (_active) then {
                [_args, _logic, true] call ALIVE_fnc_profileVehicleAssignmentToVehicleAssignment;
            };
        };
    };

    case "clearVehicleAssignments": {
        // remove this entity from referenced vehicles
        private _vehiclesInCommandOf = [_logic,"vehiclesInCommandOf",[]] call ALIVE_fnc_hashGet;
        private _vehiclesInCargoOf = [_logic,"vehiclesInCargoOf",[]] call ALIVE_fnc_hashGet;
        {
            private _vehicleProfile = [ALiVE_ProfileHandler,"getProfile",_x] call ALIVE_fnc_ProfileHandler;

            if (!isnil "_vehicleProfile") then {
                [_logic,_vehicleProfile] call ALIVE_fnc_removeProfileVehicleAssignment;
            };
        } foreach (_vehiclesInCommandOf + _vehiclesInCargoOf);

        // reset data
        [_logic,"vehicleAssignments",[] call ALIVE_fnc_hashCreate] call ALIVE_fnc_hashSet;
        [_logic,"vehiclesInCommandOf",[]] call ALIVE_fnc_hashSet;
        [_logic,"vehiclesInCargoOf",[]] call ALIVE_fnc_hashSet;
    };

    case "profileWaypointToWaypoint": {

        private _waypoint = _args;

        // Defensive: index 21 is "units" array on entity profiles, but
        // "hasSimulated" Bool on vehicle profiles. A vehicle profile being
        // mistakenly routed through this case (e.g. via addWaypoint on the
        // wrong profile object) used to throw "Type Bool, expected Array"
        // when the select 0 ran - aborting whatever transport / convoy /
        // dismount path called it. Type-check before reaching the array
        // op so the no-op falls out cleanly and surfaces the wrong-routing
        // bug at the call site instead of crashing the calling thread.
        private _units = _logic select 2 select 21; //[_logic,"units"] call ALIVE_fnc_hashGet;
        if (typeName _units != "ARRAY") exitWith {
            ["ALiVE profileEntity profileWaypointToWaypoint: profile %1 has non-array units (got %2). Likely a vehicle profile routed through entity API at the call site - skipping.",
                _logic select 2 select 4, typeName _units] call ALiVE_fnc_dump;
        };

        private _unit = _units select 0;

        if !(isnil "_unit") then {
            [_waypoint, group _unit] call ALIVE_fnc_profileWaypointToWaypoint;
        };

    };

    // Men a garrison held on their posts (ALIVE_fnc_groupGarrison) are let go: free to move and
    // to take whatever stance again, and back with their leader. Called when the profile's commands
    // are cleared for a new order and when it is given somewhere to go, so a new order never finds
    // them pinned. A garrison that has simply finished keeps them. A garrison given again holds them again.
    // Given men instead ([objNull, "releaseGarrisonHold", [men]]), it lets those go: a man leaving his
    // group for a player's, or a player joining his, must not stay pinned.
    // Their building patrols end too (mil_command buildingPatrol.fsm): a patrol had the whole group
    // search a building every few minutes, which kept a group given a new order in combat, its
    // waypoints locked and its leader wandering. Let go as a group, it is also put back to its
    // usual behaviour, with the search's leftovers cleared, where the group is local.
    case "releaseGarrisonHold": {
        private _men = [];
        if (_args isEqualType [] && {_args isNotEqualTo []}) then {
            _men = _args select { _x isEqualType objNull && {!isNull _x} };
        } else {
            private _group = if (_logic isEqualType []) then { _logic select 2 select 13 } else { grpNull };
            if (_group isEqualType grpNull && {!isNull _group}) then { _men = units _group };
        };
            // Let go on a high tower, men walked over the rail and fell to their deaths on the way down (#1457). Those who have
            // somewhere else to be and whom no player can see are set down beside the building instead. Looked at over the next
            // minute, as the new order can take a while to come, and a garrison given again puts them back on their posts
            private _high = _men select {
                alive _x && {_x getVariable ["ALiVE_garrisonHeld", false]} && {!isPlayer _x} && {!isPlayer leader _x} && {isNull objectParent _x} && {((getPosATL _x) select 2) > 5}
                    // not one a garrison takes over from the tower floor he spawned on: he is about to get a post
                    && {!((_x getVariable ["ALiVE_floorHeld", false]) && {(group _x) getVariable ["ALiVE_floorGarrison", false]})}
            };
            if (_high isNotEqualTo []) then {
                { _high pushBackUnique _x } forEach (_high apply { leader _x });
                _high spawn {
                    private _high = _this;
                    private _since = time;
                    // a garrison order with patrols lets its men go as it lays their route, just before it gives them their posts
                    private _fnc_garrisoning = {
                        params ["_man"];
                        private _profile = if (isNil "ALIVE_profileHandler") then { nil } else { [ALIVE_profileHandler, "getProfile", _man getVariable ["profileID", ""]] call ALIVE_fnc_profileHandler };
                        if (isNil "_profile" || {!(_profile isEqualType [])}) exitWith { false };
                        private _orders = [_profile, "activeCommands", []] call ALIVE_fnc_hashGet;
                        _orders isEqualType [] && {(_orders findIf { _x isEqualType [] && {(_x param [0, ""]) isEqualTo "ALIVE_fnc_garrison"} }) > -1}
                    };
                    private _fnc_down = {
                        params ["_man"];
                        private _at = getPosASL _man;
                        // a building he could climb down from, not a bridge or a cliff
                        private _under = ((lineIntersectsSurfaces [_at vectorAdd [0, 0, 0.5], _at vectorAdd [0, 0, -2], _man, objNull, true, 1, "GEOM", "ROADWAY"]) param [0, []]) param [3, objNull];
                        if (isNull _under || {(_under buildingPos -1) isEqualTo []}) exitWith {};
                        private _group = group _man;
                        private _leader = leader _man;
                        private _goal = if (currentWaypoint _group < count waypoints _group) then { waypointPosition [_group, currentWaypoint _group] } else { [0, 0, 0] };
                        if (_goal isEqualTo [0, 0, 0] || {(_goal distance2D _man) < 50}) then {
                            _goal = if (_leader != _man && {(_leader distance2D _man) > 30} && {((getPosATL _leader) select 2) < 3}) then { getPosATL _leader } else { [] };
                        };
                        if (_goal isEqualTo []) exitWith {};
                        if ((allPlayers - entities "HeadlessClient_F") findIf { (_x distance2D _man) < 100 } > -1 || {[_man, 800] call ALiVE_fnc_anyPlayerCanSee}) exitWith {};
                        (boundingBoxReal _under) params ["_lo", "_hi"];
                        private _from = vectorMagnitude [((_hi select 0) - (_lo select 0)) / 2, ((_hi select 1) - (_lo select 1)) / 2, 0];
                        private _dir = _under getDir _goal;
                        private _spot = [];
                        {
                            private _out = _from + _x;
                            {
                                private _p = (_under getPos [_out, _dir + _x]) findEmptyPosition [0, 3, "CAManBase"];
                                if (_p isNotEqualTo [] && {!surfaceIsWater _p} && {(nearestObjects [_p, ["CAManBase"], 1.2]) isEqualTo []}) then {
                                    // open to the sky
                                    private _ground = [_p select 0, _p select 1, (getTerrainHeightASL _p) + 0.3];
                                    if ((lineIntersectsSurfaces [_ground, _ground vectorAdd [0, 0, 30], objNull, objNull, true, 1, "GEOM", "VIEW"]) isEqualTo []) then { _spot = [_p select 0, _p select 1, 0] };
                                };
                                if (_spot isNotEqualTo []) exitWith {};
                            } forEach [0, 20, -20, 40, -40, 60, -60, 90, -90, 120, -120, 150, -150, 180];
                            if (_spot isNotEqualTo []) exitWith {};
                        } forEach [2, 5, 8, 12, 16];
                        if (_spot isEqualTo []) exitWith {};
                        _man setPosATL _spot;
                        if (_leader != _man) then { if (local _man) then { _man doFollow _leader } else { [_man, _leader] remoteExecCall ["doFollow", _man] } };
                    };
                    {
                        sleep _x;
                        _high = _high select {
                            alive _x && {isNull objectParent _x} && {!isPlayer _x} && {!isPlayer leader _x} && {((getPosATL _x) select 2) > 5}
                        };
                        {
                            // one on a post again, or on his way to one, or on a building patrol stays up
                            private _man = _x;
                            if (!surfaceIsWater getPosATL _man && {(["ALiVE_garrisonHeld", "ALiVE_garrisonWalk", "ALiVE_garrisonPatrol"] findIf { !((_man getVariable [_x, 0]) in [0, false]) }) < 0}
                                && {time - _since > 12 || {!([_man] call _fnc_garrisoning)}}) then { [_man] call _fnc_down };
                        } forEach _high;
                        if (_high isEqualTo []) exitWith {};
                    } forEach [1, 1, 1, 2, 2, 3, 5, 5, 10, 15, 15];
                };
            };

            private _heldGone = 0;
            {
                // a walk to his post still under way ends here too, so he isn't put on it after his new order (groupGarrison)
                if ((_x getVariable ["ALiVE_garrisonWalk", 0]) isNotEqualTo 0) then { _x setVariable ["ALiVE_garrisonWalk", 0] };
                if (_x getVariable ["ALiVE_garrisonHeld", false]) then {
                    _heldGone = _heldGone + 1;
                    _x setVariable ["ALiVE_garrisonHeld", false, true];
                    _x setVariable ["ALiVE_floorHeld", nil];
                    if (local _x) then {
                        _x enableAI "PATH";
                        _x setUnitPos "AUTO";
                        _x doFollow (leader _x);
                    } else {
                        [_x, "PATH"] remoteExecCall ["enableAI", _x];
                        [_x, "AUTO"] remoteExecCall ["setUnitPos", _x];
                        [_x, leader _x] remoteExecCall ["doFollow", _x];
                    };
                };
            } forEach _men;

            private _patrolled = _men select { (_x getVariable ["ALiVE_garrisonPatrol", 0]) isNotEqualTo 0 };
            {
                _x setVariable ["ALiVE_garrisonPatrol", 0, true];
            } forEach _patrolled;

            private _group = if (_logic isEqualType []) then { _logic select 2 select 13 } else { grpNull };
            if ((_patrolled isNotEqualTo [] || {_heldGone > 0}) && {_group isEqualType grpNull} && {!isNull _group}) then {
                private _fnc_unSearch = {
                    params ["_group", "_behaviour"];
                    // the regroup waypoint CBA's building search leaves, as buildingPatrol.fsm clears it
                    for "_i" from (count (waypoints _group)) - 1 to 0 step -1 do {
                        if (((waypointStatements [_group, _i]) select 0) isEqualTo "({unitReady _x || !(alive _x)} count thisList) == count thisList") then {
                            deleteWaypoint [_group, _i];
                        };
                    };
                    _group lockWP false;
                    _group setBehaviour _behaviour;
                    { if (alive _x) then { _x doFollow (leader _group) } } forEach (units _group);
                    // A leader stopped on his post or at the end of a patrol leg stays stopped through doFollow,
                    // and so does his whole group: the group sat on its new waypoints. A move to where he
                    // stands ends the stop, and he takes the group on to its waypoints.
                    private _leader = leader _group;
                    if (alive _leader && {currentCommand _leader == "STOP"}) then { _leader doMove (getPosATL _leader) };
                };
                private _behaviour = [_logic, "aiBehaviour", "AWARE"] call ALIVE_fnc_hashGet;
                if (!(_behaviour isEqualType "") || {_behaviour == ""}) then { _behaviour = "AWARE" };
                private _unSearchArgs = [_group, _behaviour];
                if (local _group) then { _unSearchArgs call _fnc_unSearch } else { [_unSearchArgs, _fnc_unSearch] remoteExecCall ["call", leader _group] };
            } else {
                {
                    if (local _x) then { _x doFollow (leader _x) } else { [_x, leader _x] remoteExecCall ["doFollow", _x] };
                } forEach _patrolled;
            };
    };

    // A new order takes the group more than 100 m from a fixed gun one of its men took over: he gets off it and goes with
    // them, or he stayed behind on it for good. A gun the group came with, and a pinned group's guns, keep their crew.
    case "leaveBorrowedGun": {
        if (_logic isEqualType [] && {_logic select 2 select 1}) then {
            private _to = [_args, "position", []] call ALIVE_fnc_hashGet;
            private _id = _logic select 2 select 4;
            if (_to isEqualType [] && {count _to > 1} && {isNil "ALIVE_profileStationary" || {!([ALIVE_profileStationary, _id, false] call ALIVE_fnc_hashGet)}}) then {
                private _own = ([_logic, "vehicleAssignments", ["",[],[],nil]] call ALIVE_fnc_hashGet) select 1;
                {
                    private _gun = vehicle _x;
                    if (alive _x && {!isPlayer _x} && {_gun isKindOf "StaticWeapon"} && {!((_gun getVariable ["profileID", ""]) in _own)} && {(_gun distance2D _to) > 100}) then {
                        if (local _x) then {
                            unassignVehicle _x;
                            [_x] orderGetIn false;
                            _x doFollow (leader _x);
                        } else {
                            _x remoteExecCall ["unassignVehicle", _x];
                            [[_x], false] remoteExecCall ["orderGetIn", _x];
                            [_x, leader _x] remoteExecCall ["doFollow", _x];
                        };
                    };
                } forEach (_logic select 2 select 21);
            };
        };
    };

    case "insertWaypoint": {
      [_logic, "releaseGarrisonHold"] call MAINCLASS;
      [_logic, "leaveBorrowedGun", _args] call MAINCLASS;
      private _waypoint = _args;
      private _isSPE = [_logic, "isSPE", false] call ALIVE_fnc_hashGet;
      if (isNil "_isSPE") then { _isSPE = false; };
      if (typeName _isSPE != "BOOL") then { _isSPE = false; };
      if !(_isSPE) then {
        private _pathfindingEnabled = [MOD(profileSystem),"pathfinding"] call ALiVE_fnc_hashGet;
        if (!_pathfindingEnabled) then {
            [{ [_logic,"insertWaypointInternal", _waypoint] call MAINCLASS }, []] call CBA_fnc_directCall;
        } else {
            [{ [_logic,"addPendingWaypoint", ["insertWaypoint",_waypoint]] call MAINCLASS }, []] call CBA_fnc_directCall;
        };
      };
        _result = _waypoint;
    };

    case "addWaypoint": {
      [_logic, "releaseGarrisonHold"] call MAINCLASS;
      [_logic, "leaveBorrowedGun", _args] call MAINCLASS;
      private _waypoint = _args;
      private _isSPE = [_logic, "isSPE", false] call ALIVE_fnc_hashGet;
      if (isNil "_isSPE") then { _isSPE = false; };
      if (typeName _isSPE != "BOOL") then { _isSPE = false; };
      if !(_isSPE) then {
        //private _compRad = [_waypoint,"completionRadius"] call ALiVE_fnc_hashGet;
        //systemchat format ["adding waypoint with radius: %1 ||| From - %2", _compRad,_fnc_scriptnameparent];

        private _pathfindingEnabled = [MOD(profileSystem),"pathfinding"] call ALiVE_fnc_hashGet;
        if (!_pathfindingEnabled) then {
            [{ [_logic,"addWaypointInternal", _waypoint] call MAINCLASS }, []] call CBA_fnc_directCall;
        } else {
            [{ [_logic,"addPendingWaypoint", ["addWaypoint",_waypoint]] call MAINCLASS }, []] call CBA_fnc_directCall;
        };
			};
        _result = _waypoint;
    };

    case "addPendingWaypoint": {
      _args params ["_insertionMethod","_waypoint", ["_ready", false]];

      // Same default as the advance case below: the first waypoint queued against a
      // profile finds no list there yet, and without a default the push would throw.
      private _pendingWaypoints = [_logic,"pendingWaypointPaths",[]] call ALiVE_fnc_hashGet;
      private _pendingPath = [_ready,_insertionMethod,[],_waypoint];
      private _isSPE = [_logic, "isSPE", false] call ALIVE_fnc_hashGet; 
      if (isNil "_isSPE") then { _isSPE = false; };
      if (typeName _isSPE != "BOOL") then { _isSPE = false; };
      if !(_isSPE) then {
        _pendingWaypoints pushback _pendingPath;

        private _countPendingWaypoints = count _pendingWaypoints;

        if (_ready) then {
            private _waypointPosition = [_waypoint,"position"] call ALiVE_fnc_hashGet;
            _pendingPath set [2, [_waypointPosition]];

            if (_countPendingWaypoints == 1) then {
                [_logic,"advancePendingWaypoints"] call MAINCLASS;
            };
        } else {
            private _previousWaypoint = if (_countPendingWaypoints == 1) then {nil} else {(_pendingWaypoints select (_countPendingWaypoints - 2)) select 3};
            private _startPosition = if (isnil "_previousWaypoint" || _insertionMethod == "insertWaypoint") then { [_logic,"position"] call ALiVE_fnc_hashGet } else {[_previousWaypoint,"position"] call Alive_fnc_hashGet;};
            private _profileID = [_logic,"profileID"] call ALiVE_fnc_hashGet;
            private _profileSide = [_logic,"side"] call ALiVE_fnc_hashGet;   // for side-coloured debug-draw of the route
            private _pathfindingProcedure = [_logic] call ALiVE_fnc_profileGetPathfindingProcedure;

            // The first point of a route has nothing before it. Setting a variable to nil
            // leaves it undefined rather than empty, so naming it here threw "Undefined
            // variable" every time and the route was never asked for at all, leaving that
            // profile to move without one. The line above dodges it by testing the name as
            // a string; this one could not, because it reads the value.
            //
            // Hand over the nil keyword instead, which the pathfinder reads as "nothing
            // before this" exactly as intended. Same trap, and the same answer, as the
            // resupply dispatch in mil_logistics.
            private _findPathArgs = [_startPosition, _pathFindingProcedure, _waypoint, nil, [_profileID,_pendingPath,_profileSide],{
                params ["_callbackArgs","_path"];

                _callbackArgs params ["_profileID","_pendingPath"];

                private _profile = [ALiVE_profileHandler,"getProfile", _profileID] call ALiVE_fnc_profileHandler;
                if (!isnil "_profile" && {(_pendingPath select 1) != "cancelled"}) then {
                    _pendingPath set [0,true];
                    _pendingPath set [2,_path];
                    [_profile,"advancePendingWaypoints"] call ALIVE_fnc_profileEntity;
                };
            }];

            if !(isNil "_previousWaypoint") then { _findPathArgs set [3, _previousWaypoint] };

            [ALiVE_Pathfinder,"findPath",_findPathArgs] call ALiVE_fnc_pathfinder;

            // Front-insert used to rebuild every stored route point here as a
            // not-ready "addWaypoint" job, meaning to re-path the existing legs from
            // the new waypoint. But no findPath was ever dispatched for them, so they
            // could never go ready: the drain stalled on the first one and anything
            // queued behind it (later OPCOM orders, sea-travel legs) silently stopped
            // applying. The existing route stays applied regardless -- insertWaypointInternal
            // prepends, it never clears -- so re-queueing it was unnecessary as well as
            // broken. Dropped; the new insert job is already queued and pathed above.
            // Properly re-routing the existing legs from the new waypoint is separate
            // scope (the stored "waypoints" array holds expanded path points, so it
            // needs a designed + tested chained-findPath pass, not this). (#936)
        };
      };
        _result = _pendingPath;
    };

    case "rebuildWaypointPaths": {
        private _orders = +_args;
        private _pending = [_logic,"pendingWaypointPaths",[]] call ALiVE_fnc_hashGet;
        // Copy destinations before cancelling: old jobs still own their waypoint hashes.
        // An insert laid in part is in the orders already, its last point first, and the first point gets a new path below.
        private _pendingOrders = (_pending select {!((_x select 1) == "insertWaypoint" && {count _x > 5})}) apply {[_x select 1, +(_x select 3)]};
        {_x set [1,"cancelled"]} forEach _pending;
        [_logic,"pendingWaypointPaths",[]] call ALiVE_fnc_hashSet;
        [ALiVE_Pathfinder,"cancelProfilePaths",[_logic,"profileID"] call ALiVE_fnc_hashGet] call ALiVE_fnc_pathfinder;
        // Integrate: the same orders are laid again, so the LAMBS task serving them goes on
        ["sameOrders", [_logic]] call ALiVE_fnc_lambs;
        [_logic,"clearWaypoints"] call MAINCLASS;

        // Repair the spawn connection first; the remaining applied nodes stay ready.
        {
            [_logic,"addPendingWaypoint",["addWaypoint",_x,_forEachIndex > 0]] call MAINCLASS;
        } forEach _orders;
        // Later orders need fresh predecessors, even if their old routes were ready.
        {
            [_logic,"addPendingWaypoint",_x] call MAINCLASS;
        } forEach _pendingOrders;
    };

    case "advancePendingWaypoints": {
        // Default to an empty list. Asked for a key it does not hold, the hash returns
        // nothing at all, and assigning nothing in this language leaves the variable
        // UNDEFINED rather than empty - so counting it a few lines down threw, and the
        // whole flush was abandoned. A profile that had never queued a waypoint hit this
        // every time it was asked to advance one: the path was drawn and the unit never
        // moved.
        private _pendingWaypoints = [_logic,"pendingWaypointPaths",[]] call ALiVE_fnc_hashGet;

        // #943 - boat profiles need their terminal order waypoint kept on water (below).
        // Commanding-a-ship entities and ship vehicle profiles qualify; groups riding a
        // boat as cargo keep land destinations (they disembark and walk).
        private _isShipProfile = false;
        if ((_logic select 2 select 5) == "entity") then {
            private _vehiclesInCommandOf = _logic select 2 select 8;
            if (count _vehiclesInCommandOf > 0) then {
                private _vehicleProfile = [ALiVE_profileHandler,"getProfile", _vehiclesInCommandOf select 0] call ALiVE_fnc_profileHandler;
                if (!isnil "_vehicleProfile") then {
                    _isShipProfile = (tolower (_vehicleProfile select 2 select 6)) == "ship";
                };
            };
        } else {
            _isShipProfile = (tolower (_logic select 2 select 6)) == "ship";
        };

        // Drain READY entries from the front in order (the loop below stops at the first
        // not-ready one). This was gated on the LAST entry being ready, but an
        // insertWaypoint reorder parks a permanently-not-ready rebuilt addWaypoint job at
        // the tail -- so a completed front path (e.g. a boat / near-shore route) never
        // flushed: path drawn, unit never moved (#936). The lazy {} also avoids a
        // select -1 when the queue is empty.
        if ((count _pendingWaypoints > 0) && {(_pendingWaypoints select 0) select 0}) then {

            // The pathfinder answers each waypoint of an order in a script of its own, so two or three of these runs
            // can be going at once for one group. Each laid the whole route, mixed in with the others', and groups
            // ended up with 176 waypoints at 64 places (F645). So the points to lay are kept on the entry (a fifth
            // field, from the first run to work them out) and each is taken off as it's laid: whichever run takes it,
            // every point is laid once and in order, and if a run stops half way the next one carries on from there.
            // A few at a time, as a long route on a spawned group takes 50 ms and more; a virtual one takes about 3.
            // The entry leaves the queue with its last point. New orders cancel it, and then the rest isn't laid on
            // top of theirs. The sixth field says some of it has been laid.
            private _fnc_layNext = {
                private _insertionMethod = ["addWaypointInternal","insertWaypointInternal"] select ((_firstPending select 1) == "insertWaypoint");
                private _more = true;
                while {_more} do {
                    isNil {
                        for "_i" from 1 to ([15, 3] select (((_logic select 2) param [1, false]) isEqualTo true)) do {
                            private _left = _firstPending select 4;
                            if ((_firstPending select 1) == "cancelled" || {_left isEqualTo []}) exitWith { _more = false };

                            private _point = _left deleteAt 0;
                            _firstPending set [5, true];
                            if (_left isEqualTo []) then {
                                private _queue = [_logic,"pendingWaypointPaths",[]] call ALiVE_fnc_hashGet;
                                private _done = _queue findIf { (_x param [4, 0]) isEqualTo [] };
                                if (_done >= 0) then { _queue deleteAt _done };
                            };
                            [_logic,_insertionMethod, _point] call MAINCLASS;
                        };
                    };
                };
                // the next one, on the queue as it is now: new orders start a new one
                _firstPending = ([_logic,"pendingWaypointPaths",[]] call ALiVE_fnc_hashGet) param [0, [false]];
            };

            private _firstPending = _pendingWaypoints select 0;
            while {_firstPending select 0} do {
                // its points are worked out already: lay them
                if ((_firstPending param [4, 0]) isEqualType []) then { call _fnc_layNext; continue };

                // Another run still going is working them out: it lays them too. Two or three doing the same work side
                // by side took as long as laying them. Until they're ready the fifth field is the script at work. This
                // run waits for it, and takes over if it ended early.
                private _taken = false;
                private _by = scriptNull;
                isNil {
                    _by = _firstPending param [4, scriptNull];
                    if (_by isEqualType scriptNull) then {
                        _taken = !scriptDone _by && {isNil "_thisScript" || {_by isNotEqualTo _thisScript}};
                        if (!_taken && {!isNil "_thisScript"}) then { _firstPending set [4, _thisScript] };
                    };
                };
                // If this run is cut short with no other waiting (the rest came while the first leg was still being
                // worked out, and left), the group would stand there until its next order. So the route is picked up
                // once more. Only once, or a route that always fails would be tried for ever.
                if (!_taken && {!isNil "_thisScript"} && {!(_args isEqualTo true)}) then {
                    [_logic, _firstPending, _thisScript] spawn {
                        params ["_logic", "_entry", "_run"];
                        waitUntil { sleep 5; scriptDone _run || {(_entry select 1) == "cancelled"} || {(_entry param [4, 0]) isEqualTo []} };
                        if ((_entry select 1) == "cancelled" || {(_entry param [4, 0]) isEqualTo []} || {(_logic param [2, []]) isEqualTo []}) exitWith {};
                        [_logic,"advancePendingWaypoints",true] call ALIVE_fnc_profileEntity;
                    };
                };
                if (_taken && {!canSuspend}) exitWith {};
                if (_taken) then {
                    waitUntil { sleep 1; scriptDone _by || {(_firstPending select 1) == "cancelled"} || {(_firstPending param [4, 0]) isEqualTo []} };
                    _firstPending = ([_logic,"pendingWaypointPaths",[]] call ALiVE_fnc_hashGet) param [0, [false]];
                    continue;
                };

                private _insertionMethod = if ((_firstPending select 1) == "addWaypoint") then {"addWaypointInternal"} else {"insertWaypointInternal"};
                private _path = +(_firstPending select 2); // a copy: another run can be working on this entry too
                private _waypoint = _firstPending select 3;
                private _navalRoute = ([_waypoint,"name",""] call ALiVE_fnc_hashGet) == "pathfound:naval";
                // Recapture preserves name and completion radius; placement radius resets to zero.
                [_waypoint,"name", ["pathfound","pathfound:naval"] select _navalRoute] call ALiVE_fnc_hashSet;

                if (_navalRoute) then {
                    [_waypoint,"radius",0] call ALiVE_fnc_hashSet;
                    private _completion = (missionNamespace getVariable ["ALiVE_pathfinding_navalCompletionRadius",1.5]) max 0.5 min 5;
                    [_waypoint,"completionRadius",_completion] call ALiVE_fnc_hashSet;
                };
                private _waypointTemplate = +_waypoint;
                //[_waypointTemplate,"timeout", []] call ALiVE_fnc_hashSet;
                [_waypointTemplate,"type", "MOVE"] call ALiVE_fnc_hashSet;
                [_waypointTemplate,"description", ""] call ALiVE_fnc_hashSet;
                [_waypointTemplate,"attachVehicle", ""] call ALiVE_fnc_hashSet;
                // The template blanks statements because a terminal's completion statement, such
                // as the commander's "completed" callback, must fire once at the end of the route
                // and not at every node along it.
                //
                // One entry is not a statement though. Ambient movement and sea patrols mark every
                // waypoint they lay with a disableSimulation entry, and that mark is what the
                // despawn recapture reads to leave a filler wander behind rather than carry it into
                // virtual movement. Blanking it here let a whole ambient route through that filter
                // as ordinary move waypoints, so a group despawned mid-wander walked the leftover
                // path while virtual, which is what was reported (#1017). It only showed with
                // pathfinding on, because that is the only path that expands a waypoint into nodes.
                private _terminalStatements = [_waypoint,"statements",""] call ALiVE_fnc_hashGet;
                private _spawnedOnly = _terminalStatements isEqualType []
                    && {count _terminalStatements > 1}
                    && {(_terminalStatements select 1) == "_disableSimulation = true;"};
                [_waypointTemplate,"statements", if (_spawnedOnly) then {["true","_disableSimulation = true;"]} else {""}] call ALiVE_fnc_hashSet;

                // A route comes back as a point per grid node, so a long drive handed a group 50 or 100 waypoints
                // and more (WoodenPlankGames, 30 Oct). A point is dropped when the route still passes within 40 m
                // of it going straight from the last kept point to the next one, the straight run is no longer
                // than 400 m and it doesn't cross water, checked every 25 m. Boat routes keep every node: they
                // thread between coast and shallows.
                if (!_navalRoute && {count _path > 2}) then {
                    private _last = count _path - 1;
                    private _kept = [_path select 0];
                    private _anchor = 0;
                    for "_i" from 1 to (_last - 1) do {
                        private _a = _path select _anchor;
                        _a = [_a select 0, _a select 1, 0];
                        private _b = _path select (_i + 1);
                        _b = [_b select 0, _b select 1, 0];
                        private _ab = _b vectorDiff _a;
                        private _len2 = _ab vectorDotProduct _ab;
                        private _straight = _len2 <= 160000;
                        if (_straight) then {
                            for "_j" from (_anchor + 1) to _i do {
                                private _p = _path select _j;
                                _p = [_p select 0, _p select 1, 0];
                                private _t = if (_len2 > 0) then { ((((_p vectorDiff _a) vectorDotProduct _ab) / _len2) max 0) min 1 } else { 0 };
                                if ((_p distance (_a vectorAdd (_ab vectorMultiply _t))) > 40) exitWith { _straight = false };
                            };
                        };
                        if (_straight) then {
                            private _steps = ceil ((sqrt _len2) / 25);
                            for "_s" from 1 to (_steps - 1) do {
                                if (surfaceIsWater (_a vectorAdd (_ab vectorMultiply (_s / _steps)))) exitWith { _straight = false };
                            };
                        };
                        if (!_straight) then {
                            _kept pushBack (_path select _i);
                            _anchor = _i;
                        };
                    };
                    _kept pushBack (_path select _last);
                    _path = _kept;
                };

                // A group on foot crosses a bridge in single file at a walk, or the men on its flanks walk off
                // the sides of the deck (Rob_FZ1, 21 Nov). The route goes through both ends of a bridge it crosses
                // (the pathfinder's bridgeDetour), so the point at the near end of such a pair gets a waypoint
                // condition that, once the leader is within 60 m of it, notes the group's formation and speed and
                // sets FILE and LIMITED. A watcher sets them back once no man of it is on a bridge, or after 90 s if
                // it never got onto one (new orders, a fight), and always after 10 minutes, so the group is never
                // left in single file. A group led by a player is never touched.
                private _fileAt = [];
                if (!_navalRoute && {count _path > 1}) then {
                    // on foot: in no vehicle, neither commanding one nor riding in one
                    private _onFoot = ([_logic,"vehiclesInCommandOf",[]] call ALiVE_fnc_hashGet) isEqualTo [] && {([_logic,"vehiclesInCargoOf",[]] call ALiVE_fnc_hashGet) isEqualTo []};
                    if (_onFoot) then {
                        private _fnc_bridgeEnd = {
                            ((_this nearRoads 25) findIf {
                                private _info = getRoadInfo _x;
                                (_info select 8) && {((_info select 6) distance2D _this) < 15 || {((_info select 7) distance2D _this) < 15}}
                            }) >= 0
                        };
                        // a leg that runs over a deck without stopping at its ends (a straight route along the
                        // bridge) gets both ends put in, so the group lines up before it and spreads after it
                        private _fnc_deckAt = {
                            ((_this nearRoads 15) select {
                                private _info = getRoadInfo _x;
                                (_info select 8) && {
                                    private _s = _info select 6;
                                    private _vx = ((_info select 7) select 0) - (_s select 0);
                                    private _vy = ((_info select 7) select 1) - (_s select 1);
                                    private _len2 = _vx * _vx + _vy * _vy;
                                    private _t = if (_len2 == 0) then {0} else {
                                        0 max ((((_this select 0) - (_s select 0)) * _vx + ((_this select 1) - (_s select 1)) * _vy) / _len2) min 1
                                    };
                                    ([(_s select 0) + _t * _vx, (_s select 1) + _t * _vy] distance2D _this) < ((_info select 1) / 2 + 4)
                                }
                            })
                        };
                        private _deep = (missionNamespace getVariable ["ALiVE_pathfinding_seaLevel", 0]) - (missionNamespace getVariable ["ALiVE_pathfinding_waterMargin", 0]);
                        private _withEnds = [_path select 0];
                        for "_k" from 1 to (count _path - 1) do {
                            private _a = _path select (_k - 1);
                            private _b = _path select _k;
                            private _d = _a distance2D _b;
                            private _dir = _a getDir _b;
                            private _hit = [];
                            for "_m" from 10 to (_d - 10) step 10 do {
                                private _q = _a getPos [_m, _dir];
                                // only over water, where a bridge is worth checking for (cheap first)
                                if ((getTerrainHeightASL _q) < _deep) then { _hit = [_q select 0, _q select 1] call _fnc_deckAt };
                                if (_hit isNotEqualTo []) exitWith {};
                            };
                            if (_hit isNotEqualTo []) then {
                                // the ends of the bridge pieces round about, nearest the leg's start and its end
                                private _pts = [];
                                {
                                    private _info = getRoadInfo _x;
                                    if (_info select 8) then { { _pts pushBack [_x select 0, _x select 1, 0] } forEach [_info select 6, _info select 7] };
                                } forEach ((getPosATL (_hit select 0)) nearRoads 300);
                                if (count _pts > 1) then {
                                    private _near = ([_pts, [], { _x distance2D _a }, "ASCEND"] call BIS_fnc_sortBy) select 0;
                                    private _far = ([_pts, [], { _x distance2D _b }, "ASCEND"] call BIS_fnc_sortBy) select 0;
                                    if ((_near distance2D _far) > 10) then {
                                        if ((_near distance2D _a) > 15) then { _withEnds pushBack _near };
                                        if ((_far distance2D _b) > 15) then { _withEnds pushBack _far };
                                    };
                                };
                            };
                            _withEnds pushBack _b;
                        };
                        _path = _withEnds;
                        private _ends = _path apply { [_x select 0, _x select 1] call _fnc_bridgeEnd };
                        for "_i" from 0 to (count _path - 2) do {
                            if ((_ends select _i) && {_ends select (_i + 1)}) then { _fileAt pushBack _i };
                        };
                    };
                    if (_fileAt isNotEqualTo [] && {isNil "ALiVE_profile_bridgeFileWatch"}) then {
                        ALiVE_profile_bridgeFileWatch = {
                            params ["_g"];
                            private _t0 = time; private _seen = false;
                            waitUntil {
                                sleep 3;
                                private _s = if (isNull _g) then { nil } else { _g getVariable "ALiVE_bridgeFile" };
                                if (isNil "_s") exitWith { true };
                                private _onDeck = ((units _g) findIf { alive _x && {((_x nearRoads 20) findIf { (getRoadInfo _x) select 8 }) >= 0} }) >= 0;
                                if (_onDeck) then { _seen = true };
                                if ((!_onDeck && {_seen || {time - _t0 > 90}}) || {time - _t0 > 600}) exitWith {
                                    if (!isPlayer leader _g) then { _g setFormation (_s select 0); _g setSpeedMode (_s select 1) };
                                    _g setVariable ["ALiVE_bridgeFile", nil];
                                    true
                                };
                                false
                            };
                        };
                        publicVariable "ALiVE_profile_bridgeFileWatch";
                    };
                };

                if (count _path > 0) then {
                    private _onAct = [_waypointTemplate,"statements",""] call ALiVE_fnc_hashGet;
                    _onAct = if (_onAct isEqualType [] && {count _onAct > 1}) then { _onAct select 1 } else { "" };
                    private _n = -1;
                    _path = _path apply {
                        _n = _n + 1;
                        private _tempWP = +_waypointTemplate;
                        [_tempWP,"position", _x] call ALiVE_fnc_hashSet;
                        if (_n in _fileAt) then {
                            [_tempWP,"statements", [format [
                                "call { if (!isPlayer this && {(this distance2D %1) < 60} && {isNil {(group this) getVariable 'ALiVE_bridgeFile'}} && {!isNil 'ALiVE_profile_bridgeFileWatch'}) then { private _g = group this; _g setVariable ['ALiVE_bridgeFile', [formation _g, speedMode _g]]; _g setFormation 'FILE'; _g setSpeedMode 'LIMITED'; [_g] spawn ALiVE_profile_bridgeFileWatch }; true }",
                                [_x select 0, _x select 1]], _onAct]] call ALiVE_fnc_hashSet;
                        };

                        _tempWP
                    };
                    // #943 - naval routes end at the closest reachable water point, but
                    // OPCOM order waypoints sit at objective centres, which are on land.
                    // The virtual mover completes them by plain distance; a spawned boat's
                    // engine AI cannot, so it noses the shoreline forever. Keep the order
                    // waypoint (its completion statements must still fire) but move it
                    // onto the route's final water node.
                    if (_isShipProfile) then {
                        private _orderPosition = [_waypoint,"position"] call ALiVE_fnc_hashGet;
                        if !(surfaceIsWater _orderPosition) then {
                            private _lastNodePosition = [_path select (count _path - 1),"position"] call ALiVE_fnc_hashGet;
                            if (surfaceIsWater _lastNodePosition) then {
                                [_waypoint,"position",_lastNodePosition] call ALiVE_fnc_hashSet;
                            };
                        };
                    };
                    _path set [count _path - 1, _waypoint];
                } else {
                    _path set [0, _waypoint]
                };

                // if we are inserting into the front
                // need to reverse path so it's executed in the correct order
                if (_insertionMethod == "insertWaypointInternal") then { reverse _path };

                // ready to lay, from the next time round: the first run to get here puts them on the entry
                isNil { if !((_firstPending param [4, 0]) isEqualType []) then { _firstPending set [4, _path] } };
            };
        };
    };

    case "insertWaypointInternal": {
      private _isSPE = [_logic, "isSPE", false] call ALIVE_fnc_hashGet;
    	if (isNil "_isSPE") then { _isSPE = false; };
    	if (typeName _isSPE != "BOOL") then { _isSPE = false; };
      if !(_isSPE) then {
        private _waypoint = _args;

        private _waypoints = _logic select 2 select 16; //[_logic,"waypoints"] call ALIVE_fnc_hashGet;
        _waypoints = [_waypoints, [_waypoint], 0] call BIS_fnc_arrayInsert;
        [_logic,"waypoints",_waypoints] call ALIVE_fnc_hashSet;

        // On the live group it goes in where the group is now and becomes the one it heads for. It used to be
        // added at the end like any other, so on a group walking a looping patrol it landed after the CYCLE and
        // was never reached: each order to go and help a fight added a whole route there, and a group could
        // show 50 waypoints and more. A route is inserted from its last point back, each at the same place,
        // so it ends up in order with its first point current.
        private _active = _logic select 2 select 1; //[_logic,"active"] call ALIVE_fnc_hashGet
        if (_active) then {
            private _group = _logic select 2 select 13;
            if !(_group isEqualType grpNull && {!isNull _group}) then {
                private _units = _logic select 2 select 21;
                _group = if (_units isEqualType []) then { group ((_units select { alive _x }) param [0, objNull]) } else { grpNull };
            };
            if (isNull _group) exitWith {
                ["ALiVE profileEntity insertWaypointInternal: profile %1 is active but has no group to give the waypoint to", _logic select 2 select 4] call ALiVE_fnc_dump;
            };
            private _at = ((currentWaypoint _group) max 0) min (count waypoints _group);
            [_waypoint, _group, true, _at] call ALIVE_fnc_profileWaypointToWaypoint;
        };
      };
    };

    case "addWaypointInternal": {
      private _isSPE = [_logic, "isSPE", false] call ALIVE_fnc_hashGet;
    	if (isNil "_isSPE") then { _isSPE = false; };
      if (typeName _isSPE != "BOOL") then { _isSPE = false; };
      if !(_isSPE) then {
        private _waypoint = _args;

        private _waypoints = _logic select 2 select 16; //[_logic,"waypoints"] call ALIVE_fnc_hashGet;
        private _newRoute = _waypoints isEqualTo [];
        _waypoints pushback _waypoint;

        if (([_waypoint,"type"] call ALIVE_fnc_hashGet) == 'CYCLE') then {
            [_logic,"isCycling", true] call ALIVE_fnc_hashSet;
        };

        private _active = _logic select 2 select 1; //[_logic,"active"] call ALIVE_fnc_hashGet
        if (_active) then {
            // The first point of a new route, on a live group still driving an old loop: the loop goes first.
            // Added behind its CYCLE, the new route was never reached, and each patrol laid on top made the
            // list longer: motorised groups showed 40 and more waypoints, the loop repeated over and over (#1194).
            if (_newRoute) then {
                private _group = _logic select 2 select 13;
                if (_group isEqualType grpNull && {!isNull _group} && {(waypoints _group) findIf { waypointType _x == "CYCLE" } > -1}) then {
                    for "_i" from (count waypoints _group - 1) to 0 step -1 do { deleteWaypoint [_group, _i] };
                };
            };
            [_logic,"profileWaypointToWaypoint", _waypoint] call MAINCLASS;
        };
     };
    };

    case "clearWaypoints": {
        // Routes still being worked out by the pathfinder go too: left queued, each one landed after
        // the orders that replaced it, and a cell the insurgent commander re-tasked again and again
        // ended up with every old route stacked on its new one (groups with 200+ waypoints)
        private _pending = [_logic,"pendingWaypointPaths",[]] call ALiVE_fnc_hashGet;
        if (_pending isNotEqualTo []) then {
            {_x set [1,"cancelled"]} forEach _pending;
            [_logic,"pendingWaypointPaths",[]] call ALiVE_fnc_hashSet;
            if (!isNil "ALiVE_Pathfinder") then {
                [ALiVE_Pathfinder,"cancelProfilePaths",[_logic,"profileID"] call ALiVE_fnc_hashGet] call ALiVE_fnc_pathfinder;
            };
        };

        [_logic, [
            ["waypoints", []],
            ["waypointsCompleted", []]
        ]] call ALiVE_fnc_hashSetMany;

        private _active = _logic select 2 select 1; //[_logic,"active"] call ALIVE_fnc_hashGet
        if (_active) then {
            private _units = _logic select 2 select 21; //[_logic,"units"] call ALIVE_fnc_hashGet;

            // Guard: vehicle profiles have a different hash layout - index 21 is
            // hasSimulated (bool) not units (array). Skip waypoint deletion if
            // _units is not an array (i.e. this is a vehicle profile, not entity).
            // NOTE: use nested if rather than && to ensure count is never called
            // on a non-array - SQF does not short-circuit inline && expressions.
            if (_units isEqualType []) then {
                // The profile's own group. The first man's group was used, and once he was dead or gone that
                // was no group at all, so the old waypoints stayed and the next route was added behind them (#1194).
                private _group = _logic select 2 select 13;
                if !(_group isEqualType grpNull && {!isNull _group}) then {
                    _group = group ((_units select { alive _x }) param [0, objNull]);
                };
                if (!isNull _group) then {
                    for "_i" from (count waypoints _group - 1) to 0 step -1 do { deleteWaypoint [_group, _i] };
                };
            };
        };
        // Integrate: new orders end the LAMBS task that served the old ones; on a virtual profile the
        // stored order goes, so it does not come back on the next spawn
        ["reordered", [_logic]] call ALiVE_fnc_lambs;
    };

    case "setActiveCommand": {
        if (_args isEqualType []) then {

            [_logic,"clearActiveCommands"] call MAINCLASS;

            [_logic,"addActiveCommand", _args] call MAINCLASS;

            private _active = _logic select 2 select 1; //[_profile, "active"] call ALIVE_fnc_hashGet;
            if (_active) then {
                private _activeCommands = _logic select 2 select 26; //[_logic,"commands"] call ALIVE_fnc_hashGet;
                [ALIVE_commandRouter,"activate", [_logic, _activeCommands]] call ALIVE_fnc_commandRouter;
            };
        };
    };

    case "addActiveCommand": {
        if (_args isEqualType []) then {
            private _type = _logic select 2 select 5;

            if (!(isnil "_type") && {_type == "entity"}) then {

                private _activeCommands = _logic select 2 select 26; //[_logic,"commands"] call ALIVE_fnc_hashGet;
                _activeCommands pushback _args;
            };
        };
    };

    case "clearActiveCommands": {
        // A new order: any men its garrison held on their posts are let go first.
        [_logic, "releaseGarrisonHold"] call MAINCLASS;
        private _type = _logic select 2 select 5;

        if (!(isnil "_type") && {_type == "entity"}) then {
            private _activeCommands = _logic select 2 select 26; //[_logic,"vehicleAssignments"] call ALIVE_fnc_hashGet;

            if (_activeCommands isnotequalto []) then {
                [ALIVE_commandRouter,"deactivate", _logic] call ALIVE_fnc_commandRouter;
                [_logic,"activeCommands",[]] call ALIVE_fnc_hashSet;
            };
            // Integrate: new orders end the LAMBS task that served the old ones
            ["reordered", [_logic]] call ALiVE_fnc_lambs;
        };
    };

    case "addInactiveCommand": {
        private _type = _logic select 2 select 5;

        if (!(isnil "_type") && {_type == "entity"}) then {
            if (_args isEqualType []) then {
                private _inactiveCommands = _logic select 2 select 27; //[_logic,"commands"] call ALIVE_fnc_hashGet;
                _inactiveCommands pushback _args;
            };
        };
    };

    case "clearInactiveCommands": {
        private _type = _logic select 2 select 5;

        if (!(isnil "_type") && {_type == "entity"}) then {
            private _inactiveCommands = _logic select 2 select 27; //[_logic,"vehicleAssignments"] call ALIVE_fnc_hashGet;

            if (count _inactiveCommands > 0) then {
                [ALIVE_commandRouter, "deactivate", _logic] call ALIVE_fnc_commandRouter;
                [_logic,"inactiveCommands",[]] call ALIVE_fnc_hashSet;
            };
        };
    };

    case "mergePositions": {
        private _type = _logic select 2 select 5;
        private _profileID = _logic select 2 select 4;

        // A vehicle profile occasionally reached this group operation through
        // an OPCOM vehicle bucket. Slot 18 is `canFire` on vehicles, which was
        // the source of "Type Bool, expected Array". Route it to the matching
        // vehicle operation instead of treating the boolean as unit positions.
        if (_type == "vehicle") exitWith {
            // Log the offending profile once so the upstream seeding stays
            // traceable, without spamming the diag every simulator tick.
            private _logged = missionNamespace getVariable ["ALIVE_profileMergePositionsLoggedIDs", []];
            if !(_profileID in _logged) then {
                _logged pushBack _profileID;
                missionNamespace setVariable ["ALIVE_profileMergePositionsLoggedIDs", _logged];
                ["fnc_profileEntity mergePositions: vehicle profile %1 re-routed to profileVehicle (slot 18 is canFire, not positions)", _profileID] call ALiVE_fnc_dump;
            };
            [_logic,"mergePositions"] call ALiVE_fnc_profileVehicle;
        };

        private _position = _logic select 2 select 2; //[_logic,"position"] call ALIVE_fnc_hashGet;
        //private _unitCount = [_logic,"unitCount"] call MAINCLASS;
        private _positions = _logic select 2 select 18; //[_logic,"positions"] call ALIVE_fnc_hashGet;

        // Repair a malformed entity profile defensively. This keeps one bad
        // saved profile from producing the same error every simulator tick.
        if !(_positions isEqualType []) then {
            // Log the malformed profile once (see the re-route note above).
            private _logged = missionNamespace getVariable ["ALIVE_profileMergePositionsLoggedIDs", []];
            if !(_profileID in _logged) then {
                _logged pushBack _profileID;
                missionNamespace setVariable ["ALIVE_profileMergePositionsLoggedIDs", _logged];
                ["fnc_profileEntity mergePositions: entity profile %1 had a malformed positions field (%2), repaired to []", _profileID, _positions] call ALiVE_fnc_dump;
            };
            _positions = [];
            [_logic,"positions",_positions] call ALiVE_fnc_hashSet;
        };

        //["ENTITY %1 mergePosition: %2",_logic select 2 select 4,_position] call ALIVE_fnc_dump;

        for "_i" from 0 to (count _positions) - 1 do {
            _positions set [_i, _position];
        };
    };

    case "addUnit": {
        // Guard (Jman 2026-06-03): addUnit validated _args but not _logic. A malformed
        // or real-Object _logic - or one whose element-2 data array is an Object - threw
        // "select Type Object" at the unitClasses read below (was spamming ~5s). NOT the
        // hashSet aliasing (Zero divisor 0); a profile-lifecycle corruption (the
        // virtual->real transition is the prime suspect) exposed by default-on
        // pathfinding churn. Skip the offender, and log it ONCE so the producing caller
        // can be traced. Lazy && so `_logic select 2` is only read when _logic IS an array.
        private _profileOk = (_logic isEqualType []) && {(_logic select 2) isEqualType []};
        if (_args isEqualType [] && _profileOk) then {
            _args params [
                "_class",
                ["_position", [0,0,0], [[]]],
                ["_damage", 0, [0]],
                ["_rank", "PRIVATE", [""]]
            ];
            private _unitClasses = _logic select 2 select 11;   //[_logic,"unitClasses"] call ALIVE_fnc_hashGet;
            private _positions = _logic select 2 select 18;     //[_logic,"positions"] call ALIVE_fnc_hashGet;
            private _damages = _logic select 2 select 19;       //[_logic,"damages"] call ALIVE_fnc_hashGet;
            private _ranks = _logic select 2 select 20;         //[_logic,"ranks"] call ALIVE_fnc_hashGet;

            // Every rank read from a CfgGroups entry enters a profile here. A faction the ORBAT
            // Creator exported from late July 2026 gives it as the number of its CfgRanks class
            // ("2" for a sergeant); stored as the name it stands for, so the profile and anything
            // saved from it carry the real rank (#1062). General (7) can't be set on a unit, so
            // it becomes the highest that can.
            private _rankNo = ["0","1","2","3","4","5","6","7"] find _rank;
            if (_rankNo >= 0) then {
                _rank = ["PRIVATE","CORPORAL","SERGEANT","LIEUTENANT","CAPTAIN","MAJOR","COLONEL"] select (_rankNo min 6);
            };

            _unitClasses pushback _class;
            _positions pushback _position;
            _damages pushback _damage;
            _ranks pushback _rank;
            [_logic,"unitCount", count _unitClasses] call ALiVE_fnc_hashSet;
        } else {
            // DIAG-STRIP: only the malformed-profile case (args ok, _logic bad). Log the
            // offender's type + identity + element-2 type ONCE to point at the caller.
            if (_args isEqualType [] && {!_profileOk} && {isNil "ALiVE_DIAG_addUnitBadProfile"}) then {
                ALiVE_DIAG_addUnitBadProfile = true;
                ["DIAG-STRIP addUnit: malformed profile skipped (first hit) - logicType=%1 logic=%2 el2Type=%3 args=%4",
                    typeName _logic,
                    if (_logic isEqualType []) then { "array" } else { str _logic },
                    if (_logic isEqualType []) then { typeName (_logic select 2) } else { "n/a" },
                    _args
                ] call ALiVE_fnc_dump;
            };
        };
    };

    case "removeUnit": {
        if (_args isEqualType 0) then {
            private _unitIndex = _args;

            private _unitClasses = _logic select 2 select 11;   //[_logic,"unitClasses"] call ALIVE_fnc_hashGet;
            private _positions = _logic select 2 select 18;     //[_logic,"positions"] call ALIVE_fnc_hashGet;
            private _damages = _logic select 2 select 19;       //[_logic,"damages"] call ALIVE_fnc_hashGet;
            private _ranks = _logic select 2 select 20;         //[_logic,"ranks"] call ALIVE_fnc_hashGet;
            private _unitCount = _logic select 2 select 12;

            _unitClasses deleteAt _unitIndex;
            _positions deleteAt _unitIndex;
            _damages deleteAt _unitIndex;
            _ranks deleteAt _unitIndex;

            //[_logic,"unitClasses",_unitClasses] call ALIVE_fnc_hashSet;
            //[_logic,"positions",_positions] call ALIVE_fnc_hashSet;
            //[_logic,"damages",_damages] call ALIVE_fnc_hashSet;
            //[_logic,"ranks",_ranks] call ALIVE_fnc_hashSet;
            [_logic,"unitCount", count _unitClasses] call ALiVE_fnc_hashSet; // use count to ensure unitIndex is within range

            private  _active = _logic select 2 select 1; //[_logic,"active"] call ALIVE_fnc_hashGet
            if (_active) then {
                private _units = _logic select 2 select 21; //[_logic,"units"] call ALIVE_fnc_hashGet;
                _units deleteAt _unitIndex;
                //[_logic,"units",_units] call ALIVE_fnc_hashSet;

                // update unitIndex variables
                {_x setVariable ["profileIndex",_forEachIndex]} foreach _units;
            };

            _result = true;
            if (_unitClasses isEqualTo []) then {
                _result = false;
            };
        };
    };

    case "removeUnitByObject": {
        if (_args isEqualType objnull) then {
            private _units = _logic select 2 select 21; //[_logic,"units"] call ALIVE_fnc_hashGet;

            {
                if(_x == _args) then {
                    _result = [_logic, "removeUnit", _forEachIndex] call MAINCLASS;
                };
            } forEach _units;
        };
    };

    case "resize": {
        private ["_newGroup"];

        if (_args isEqualType 0) then {
            private _size = _args;

            private _unitClasses = _logic select 2 select 11;
            private _active = _logic select 2 select 1;     //[_logic,"active"] call ALIVE_fnc_hashGet
            private _units = _logic select 2 select 21;     //[_logic,"units"] call ALIVE_fnc_hashGet;
            private _side = _logic select 2 select 3;       //[_logic, "side"] call MAINCLASS;
            private _sideObject = [_side] call ALIVE_fnc_sideTextToObject;

            // Building claims belong to the active profile group only while it
            // remains a garrison. Resizing ejects surplus units into an
            // unprofiled group for transport, so release the old reservations
            // on the server before either group's membership changes.
            if (_active && {_size < count _unitClasses}) then {
                private _group = _logic select 2 select 13;
                if (!isNull _group) then {
                    [_group] call ALiVE_fnc_releaseGarrisonBuildings;
                };
            };

            if(_active) then {
                _newGroup = createGroup _sideObject;
                // the group's opt-outs from other AI mods go on before its first unit: A3 Command takes over any group it finds
                // without its flag and turns off attacking on its own, and spawning the units can give it that moment (NUC 20 Nov,
                // 7 of 42 groups); the guard runs again once the units are in, for their own flags
                ["guard", [_newGroup]] call ALiVE_fnc_modConflicts;
            };

            private _removeIndexes = [];

            {
                if((_forEachIndex + 1) > _size) then {

                    if(_active) then {
                        private _unit = _units select (_forEachIndex - 1);
                        [_unit] joinSilent _newGroup;
                    };

                    _removeIndexes pushback (_forEachIndex - 1);

                };
            } forEach _unitClasses;

            reverse _removeIndexes;

            {
                [_logic, "removeUnit", _x] call MAINCLASS;
            } forEach _removeIndexes;

            if (_active && {!isNull _newGroup}) then {
                ["guard", [_newGroup]] call ALiVE_fnc_modConflicts;
            };
        };
    };

    case "checkWaypointComplete": {
        private _active = _logic select 2 select 1;
        private _profileID = _logic select 2 select 4;

        private _waypointCompleted = false;

        if (_active) then {
            private _group = _logic select 2 select 13;
            private _leader = leader _group;
            private _currentPosition = position _leader;
            private _currentWaypoint = currentWaypoint _group;
            private _waypoints = waypoints _group;
            private _currentWaypoint = _waypoints select ((count _waypoints)-1);

            if !(isNil "_currentWaypoint") then {

                private _destination = waypointPosition _currentWaypoint;
                private _completionRadius = waypointCompletionRadius _currentWaypoint;

                _completionRadius = (_completionRadius * 2) + 20;

                private _distance = _currentPosition distance _destination;

                if(_distance < _completionRadius) then {
                    _waypointCompleted = true;
                };

            }else{
                _waypointCompleted = true;
            }

        } else {
            private _waypoints = [_logic,"waypoints"] call ALIVE_fnc_hashGet;

            if (count _waypoints == 0) then {
                _waypointCompleted = true;
            };
        };

        _result = _waypointCompleted;
    };

    case "setPosition": {
        if (_args isEqualType []) then {
            if (count _args == 2) then {
                _args pushBack 0;
            };

            if !(((_args select 0) + (_args select 1)) == 0) then {
                [_logic,"position", _args] call MAINCLASS;

                if (_logic select 2 select 1) then {
                    private _group = _logic select 2 select 13;
                    {
                        _x setPos _args;
                    } forEach (units _group);
                };
            };
        };
    };

    case "spawn": {
        private _profileData = _logic select 2;

        // A non-entity profile reaching entity-spawn is a mis-dispatch
        if ((_profileData select 5) != "entity") exitWith {
            ["ALiVE profileEntity spawn: non-entity profile dispatched (id %1, type %2) - aborting before the entity slot reads.", _profileData select 4, _profileData select 5] call ALiVE_fnc_dump;
        };

        private _active = _profileData select 1;

        // not already active and spawning has not yet been triggered
        if (!_active && {!([_logic,"locked",false] call ALIVE_fnc_hashGet)}) then {
            private _debug = _profileData select 0; //[_logic,"debug"] call ALIVE_fnc_hashGet;
            private _profileID = _profileData select 4; //[_profile,"profileID"] call ALIVE_fnc_hashGet;
            private _side = _profileData select 3; //[_logic, "side"] call MAINCLASS;
            private _unitClasses = _profileData select 11; //[_logic,"unitClasses"] call ALIVE_fnc_hashGet;
            private _position = _profileData select 2; //[_entityProfile,"position"] call ALIVE_fnc_hashGet;
            private _positions = _profileData select 18; //[_entityProfile,"positions"] call ALIVE_fnc_hashGet;
            private _damages = _profileData select 19; //[_logic,"damages"] call ALIVE_fnc_hashGet;
            private _ranks = _profileData select 20; //[_logic,"ranks"] call ALIVE_fnc_hashGet;
            private _waypoints = _profileData select 16; //[_entityProfile,"waypoints"] call ALIVE_fnc_hashGet;
            private _waypointsCompleted = _profileData select 17; //[_entityProfile,"waypointsCompleted"] call ALIVE_fnc_hashGet;
            private _vehicleAssignments = _profileData select 7; //[_logic,"vehicleAssignments"] call ALIVE_fnc_hashGet;
            private _activeCommands = _profileData select 26; //[_logic,"vehicleAssignments"] call ALIVE_fnc_hashGet;
            private _inactiveCommands = _profileData select 27; //[_logic,"vehicleAssignments"] call ALIVE_fnc_hashGet;
            private _vehiclesInCommandOf = _profileData select 8; //[_profile,"vehiclesInCommandOf",[]] call ALIVE_fnc_hashSet;
            private _vehiclesInCargoOf = _profileData select 9; //[_profile,"vehiclesInCargoOf",[]] call ALIVE_fnc_hashSet;
            ([_logic,["ignore_HC","isSPE","aiBehaviour"]] call ALiVE_fnc_hashGetMany) params [
                ["_ignore_HC",false],
                ["_isSPE",false],
                ["_aiBehaviour","AWARE"]
            ];
            private _formation = selectRandom ["COLUMN","STAG COLUMN","WEDGE","ECH LEFT","ECH RIGHT","VEE","LINE"];
            private _positionsCount = count _positions;
            private _damagesCount = count _damages;
            // The only names setRank takes (#1062)
            private _unitRanks = ["PRIVATE","CORPORAL","SERGEANT","LIEUTENANT","CAPTAIN","MAJOR","COLONEL"];
            private _unitCount = 0;
            private _units = [];
            private _paraDrop = false;
            private _spawnOnGround = false;

            if (isNil "_isSPE" || {typeName _isSPE != "BOOL"}) then {
                _isSPE = false;
            };

            // Indicate profile has been despawned and unlock for asynchronous waits
            [_logic, "locked",true] call ALIVE_fnc_HashSet;

            private _sideObject = [_side] call ALIVE_fnc_sideTextToObject;
            private _group = createGroup _sideObject;
            // the AI Distributor leaves the group on this machine until its men and vehicles are all made (#1354).
            // The mark comes off at the end; should the making break off before that, it runs out by itself: 2 minutes and
            // three times what Smooth Spawn takes for the men
            _group setVariable ["ALiVE_profileSpawning", time + 120 + 3 * (count _unitClasses) * ALiVE_smoothSpawn];
            // ACE's own headless transfer looks at its own mark only
            private _aceHold = _vehiclesInCommandOf isNotEqualTo [];
            if (_aceHold) then { _group setVariable ["acex_headless_blacklist", true] };
            // the group's opt-outs from other AI mods go on before its first unit: A3 Command takes over any group it finds
            // without its flag and turns off attacking on its own, and spawning the units can give it that moment (NUC 20 Nov,
            // 7 of 42 groups); the guard runs again once the units are in, for their own flags
            ["guard", [_group]] call ALiVE_fnc_modConflicts;
            // the callsign it had when it was profiled (#1166); a group ALiVE made itself has none and keeps the one
            // the game gives it
            private _groupID = [_logic, "groupID", ""] call ALIVE_fnc_hashGet;
            if (_groupID isEqualType "" && {_groupID != ""}) then { _group setGroupIdGlobal [_groupID] };

            // determine a suitable spawn position
            [_logic] call ALIVE_fnc_profileGetGoodSpawnPosition;

            _position = _logic select 2 select 2;

            // a group kept on a tower top or a high floor: the places on that floor its followers are put on
            private _onFloor = false;
            private _floorSpots = [];

            if (((count _vehiclesInCommandOf) == 0) && {(count _vehiclesInCargoOf) == 0}) then {

                // If entity is not in a vehicle but in air give it a parachute
                if ((_position select 2) > 300) then {
                    _paraDrop = true;
                } else {
                    // A group on foot stored above the ground with nothing under it is put on the ground. Its
                    // stored position can carry the height of the helicopter that brought it in (a group still
                    // spawned keeps the last one it had), and a load brings every man back at that one point, so
                    // the whole group fell to its death in a pile. A floor, roof or tower just under it (within
                    // 1.5 m) keeps the height; something further down, a tree crown under a helicopter, does not.
                    if ((_position select 2) > 2 && {!surfaceIsWater _position}) then {
                        private _from = ATLtoASL [_position select 0, _position select 1, (_position select 2) + 1];
                        private _to = ATLtoASL [_position select 0, _position select 1, ((_position select 2) - 1.5) max 0.2];
                        // what a man stands on is the walkable surface (ROADWAY), which some objects have where their
                        // GEOM doesn't reach; either one counts. A shipping container's roof is found by neither, so a
                        // group stored on one comes down beside it (a 3 m step, unhurt)
                        private _hits = lineIntersectsSurfaces [_from, _to, objNull, objNull, true, 1, "GEOM", "NONE"];
                        if (_hits isEqualTo []) then { _hits = lineIntersectsSurfaces [_from, _to, objNull, objNull, true, 1, "ROADWAY", "NONE"] };
                        if (_hits isEqualTo []) then {
                            _position set [2, 0];
                            [_logic, "mergePositions"] call ALIVE_fnc_profileEntity; // each man's own position too
                        } else {
                            // The height is kept, but a load brings every man back at the one point, and six men
                            // made in one spot on a tower top pushed each other over the rail (3 of 6 dead). The
                            // followers get places of their own on that floor: the building's own positions at
                            // that height first, then spots 1.5 m round the point with a floor under them and no
                            // wall in between. A man with none left goes on the leader's point, as before. Set
                            // there, they still walked off to their open-ground formation places and 2 of 6 fell,
                            // so they're held where they're put (the garrison hold) until the group is given an
                            // order or its leader moves off.
                            _onFloor = true;
                            private _pASL = ATLtoASL _position;
                            private _floor = (_hits select 0) select 3;
                            if (isNull _floor) then { _floor = (_hits select 0) select 2 };
                            if (!isNull _floor) then {
                                _floorSpots = ((_floor buildingPos -1) apply { AGLToASL _x }) select {
                                    abs ((_x select 2) - (_pASL select 2)) < 1.5 && {(_x distance2D _pASL) > 0.8}
                                };
                                _floorSpots = [_floorSpots, [], { _x distance2D _pASL }, "ASCEND"] call BIS_fnc_sortBy;
                            };
                            for "_dir" from 0 to 315 step 45 do {
                                private _s = _pASL vectorAdd [1.5 * sin _dir, 1.5 * cos _dir, 0];
                                // a floor at the leader's height (a rail's top higher up counted as one, and a man
                                // put on it fell), and nothing in the way at knee height, the rail included
                                if ((lineIntersectsSurfaces [_s vectorAdd [0, 0, 0.3], _s vectorAdd [0, 0, -0.5], objNull, objNull, true, 1, "ROADWAY", "NONE"]) isNotEqualTo []
                                    && {(lineIntersectsSurfaces [_pASL vectorAdd [0, 0, 0.5], _s vectorAdd [0, 0, 0.5], objNull, objNull, true, 1, "GEOM", "NONE"]) isEqualTo []}) then {
                                    _floorSpots pushBack _s;
                                };
                            };
                            _floorSpots = _floorSpots apply { ASLToATL _x };

                            // Roadblock guards brought back by a load all start at their leader's place, up on the tower, and get
                            // hurt on the way down to their posts (#1331). They start on the ground beside it instead, and those
                            // whose post is up there are sent or put back up by their garrison order (groupGarrison). A load keeps no place for each man
                            private _order = _activeCommands param [0, []];
                            if (!isNull _floor && {(_order param [0, ""]) == "ALIVE_fnc_garrison"} && {((_order param [2, []]) param [14, []]) isNotEqualTo []}
                                && {_positions isEqualTo []} && {count _unitClasses > 1}) then {
                                (boundingBoxReal _floor) params ["_lo", "_hi"];
                                private _out = ((((_hi select 0) - (_lo select 0)) max ((_hi select 1) - (_lo select 1))) / 2 + 2) min 15;
                                private _clear = (getPosATL _floor) findEmptyPosition [_out, _out + 10, "C_man_1"];
                                if (_clear isNotEqualTo [] && {!surfaceIsWater _clear}) then {
                                    _position set [0, _clear select 0];
                                    _position set [1, _clear select 1];
                                    _position set [2, 0];
                                    _onFloor = false;
                                    _floorSpots = [];
                                };
                            };
                        };
                    };
                    // The same for each man's own place, which is stored as he was when the group went virtual. The check
                    // above only reads the leader's, so one follower caught up in the air (in a helicopter, or falling)
                    // came back there by himself with the rest of his group on the ground (Spicy, 21 Dec)
                    _positions = _positions apply {
                        private _own = _x;
                        if ((_own param [2, 0]) > 2 && {!surfaceIsWater _own}) then {
                            private _from = ATLtoASL [_own select 0, _own select 1, (_own select 2) + 1];
                            private _to = ATLtoASL [_own select 0, _own select 1, ((_own select 2) - 1.5) max 0.2];
                            if (((lineIntersectsSurfaces [_from, _to, objNull, objNull, true, 1, "GEOM", "NONE"]) isEqualTo [])
                                && {(lineIntersectsSurfaces [_from, _to, objNull, objNull, true, 1, "ROADWAY", "NONE"]) isEqualTo []}) then {
                                // with the leader on a high floor he goes on that floor too, else on the ground below him
                                _own = if (_onFloor) then { _position } else { [_own select 0, _own select 1, 0] };
                            };
                        };
                        _own
                    };
                };
            } else {

                // If entity is in a vehicle spawn the unit on groundlevel to avoid falling to death with slowspawn, altering pos array directly
                if (surfaceIsWater _position) then {
                    _position set [2,(ATLtoASL _position) select 2];
                } else {
                    _position set [2,0];
                };

                _spawnOnGround = true;
            };

            {
                if !(isnil "_x") then {

                    // A drone's AI operator can't be made on its own (createUnit gives nothing). Its place is kept
                    // empty, and the crew the drone comes with when it spawns takes it (ALIVE_fnc_profileVehicle,
                    // "spawn"), so the group commands its drone.
                    if (getText (configFile >> "CfgVehicles" >> _x >> "simulation") == "UAVPilot") then {
                        _units pushback objNull;
                        _unitCount = _unitCount + 1;
                        continue;
                    };

                    private _unitPosition = _position;
                    if (_unitCount < _positionsCount && {!_spawnOnGround}) then {
                        _unitPosition = _positions select _unitCount;
                    };
                    if (count _unitPosition == 2) then {_unitPosition set [2,0]};

                    private _damage = 0;
                    if (_unitCount < _damagesCount) then {
                        _damage = _damages select _unitCount;
                    };

                    // Anything setRank won't take, which it answers with an "Unknown enum value"
                    // error and a private, spawns as a private without the error: a missing or
                    // empty slot, or a name it doesn't know. A number from an ORBAT Creator export
                    // ("2" for a sergeant) is converted when the profile is built (addUnit); one
                    // stored some other way is read as its rank here too (#1062). General, which
                    // setRank can't take, is the highest it can: a colonel.
                    private _rank = _ranks param [_unitCount, "PRIVATE"];
                    if !(_rank isEqualType "") then {_rank = "PRIVATE"};
                    _rank = toUpper _rank;
                    if !(_rank in _unitRanks) then {
                        private _rankNo = ["0","1","2","3","4","5","6","7","GENERAL"] find _rank;
                        _rank = if (_rankNo < 0) then {"PRIVATE"} else {_unitRanks select (_rankNo min 6)};
                    };

                    private _unit = _group createUnit [_x, _unitPosition, [], 0 , "CAN_COLLIDE"];
                    // A man made in a group of another side stays on his own class's side until he joins the group again,
                    // so an INDFOR group with an OPFOR-class crew (the Faction Compiler allows it) was shot at by its own
                    // faction. Joined here, in the same frame, before anyone can see him and before he leads, has a rank or a seat
                    if (side _unit != _sideObject) then { [_unit] joinSilent _group };
                    private _leader = false;
                    if (_forEachIndex == 0) then {
                        _leader = true;

                        // select a random formation, must be at least one unit in group for formation to stick
                        _group setFormation _formation;
                        _group selectLeader _unit;
                    } else {
                        if (_onFloor && {_unitPosition isEqualTo _position}) then {
                            // kept on a tower top or a high floor with no place of its own: one on that floor
                            _unitPosition = _floorSpots param [_forEachIndex - 1, _position];
                            _unit setPosATL _unitPosition;
                            _unit setVariable ["ALiVE_garrisonHeld", true, true];
                            _unit setVariable ["ALiVE_floorHeld", true]; // held by this spawn, not by a garrison order
                            doStop _unit;
                            _unit disableAI "PATH";
                        } else {
                            // sadly still needed, even though "FORM" is used above :(
                            // Guard against formationPosition returning [] when the group
                            // formation has not fully registered yet (race condition on spawn).
                            private _fPos = formationPosition _unit;
                            if (_fPos isnotequalto []) then {
                                _unit setpos _fPos;
                            };
                        };
                    };

                    _unit allowDamage false; // allow all units to spawn first so profile isn't corrupted

                    //Set name
                    //_unit setVehicleVarName format["%1_%2",_profileID, _unitCount];

                    // Set damages and rank on all units including leader and reset position
                    if (_leader || {_unitPosition isnotequalto _position}) then {
                        _unit setposATL _unitPosition;
                    };
                    _unit setDamage _damage;
                    _unit setRank _rank;

                    // set profile id on the unit
                    _unit setVariable ["ALiVE_ignore_HC", _ignore_HC];
                    _unit setVariable ["profileID", _profileID];
                    _unit setVariable ["profileIndex", _unitCount];

                    // killed event handler
                    _unit addMPEventHandler["MPKilled", ALIVE_fnc_profileKilledEventHandler];

                    _units pushback _unit;
                    _unitCount = _unitCount + 1;

                    if(_paraDrop) then {
                        //Creating parachute on original position
                        private _parachute = createvehicle ["Steerable_Parachute_F",_unitPosition,[],0,"none"];

                        //Resetting unit to original position
                        _unit setpos _unitPosition;
                        _unit moveindriver _parachute;

                        _parachute setdir direction _unit;
                        _parachute setvelocity [0,0,-1];

                        if (time - (missionnamespace getvariable ["bis_fnc_curatorobjectedited_paraSoundTime",0]) > 0) then {
                            private _soundFlyover = selectRandom ["BattlefieldJet1","BattlefieldJet2"];
                            [_parachute,_soundFlyover,"say3d"] remoteExec ["bis_fnc_sayMessage"];
                            missionnamespace setvariable ["bis_fnc_curatorobjectedited_paraSoundTime",time + 10]
                        };

                        [_unit,_parachute] spawn {
                            _unit = _this select 0;
                            _parachute = _this select 1;

                            waituntil {isnull _parachute || isnull _unit};
                            _unit setdir direction _unit;
                            deletevehicle _parachute;
                        };
                    };

                    sleep ALiVE_smoothSpawn;
                };
            } forEach _unitClasses;

            // Out of any object they were put inside (#1207): the men are made where they may collide, so a group placed on a
            // camp's H-barrier, razorwire or sandbags stood inside it. Cover in front of a man, a net or roof over him and a
            // building he is put in all leave him where he is (ALiVE_fnc_unitInObject, main XEH_preInit).
            if (!isNil "ALiVE_fnc_unitInObject") then { { [_x, true] call ALiVE_fnc_unitInObject } forEach _units };

            // the men held on a high floor follow their leader again once he moves off it (an order through the
            // profile lets them go sooner). An order given to the group itself (a Zeus or mission waypoint) lets
            // them go too: with his men held, the leader of a group given one stood on the floor and the group
            // never moved
            if (_onFloor) then {
                [_logic, _group, +_position, _units select { _x getVariable ["ALiVE_floorHeld", false] }] spawn {
                    params ["_profile", "_g", "_at", "_held"];
                    sleep 5;
                    // The hold lives on the machine that owns the man. Taken over by a headless client they could walk again,
                    // and went over the edge of the tower to their deaths: each is stopped again there, as a garrison's men are
                    {
                        if (alive _x && {!(_x getVariable ["ALiVE_garrisonLocalEH", false])}) then {
                            _x setVariable ["ALiVE_garrisonLocalEH", true];
                            private _owners = [[clientOwner], (entities "HeadlessClient_F") select { isPlayer _x } apply { owner _x }] select isServer;
                            [_x, ["Local", { params ["_u", "_isLocal"]; if (_isLocal && {_u getVariable ["ALiVE_garrisonHeld", false]}) then { doStop _u; _u disableAI "PATH" } }]] remoteExecCall ["addEventHandler", ([2] + _owners) arrayIntersect ([2] + _owners)];
                        };
                    } forEach _held;
                    private _wps = if (isNull _g) then { [] } else { [count (waypoints _g), currentWaypoint _g] };
                    waitUntil {
                        sleep 5;
                        isNull _g || {(_held findIf { alive _x && {group _x == _g} && {_x getVariable ["ALiVE_floorHeld", false]} }) < 0}
                            || {((getPosATL (leader _g)) distance2D _at) > 15}
                            || {[count (waypoints _g), currentWaypoint _g] isNotEqualTo _wps}
                    };
                    if (isNull _g) exitWith {};
                    if ((_held findIf { alive _x && {group _x == _g} && {_x getVariable ["ALiVE_floorHeld", false]} }) > -1) exitWith {
                        // a leader stopped with his men stays stopped through their doFollow: a move to where he
                        // stands ends it, and he takes the group on to its waypoint. On his own machine, as a headless
                        // client may have the group by now
                        private _l = leader _g;
                        private _fnc_unstop = { if (alive _this && {currentCommand _this == "STOP"}) then { _this doMove (getPosATL _this) } };
                        if (local _l) then { _l call _fnc_unstop } else { [_l, _fnc_unstop] remoteExecCall ["call", _l] };
                        [objNull, "releaseGarrisonHold", _held select { _x getVariable ["ALiVE_floorHeld", false] }] call ALIVE_fnc_profileEntity;
                    };

                    // An order has let them go since, and if it was a garrison's they are on its posts now. This used to let them all go
                    // as soon as the leader was on a post 15 m off, or the group's waypoints changed in any way, as they can
                    // when a headless client takes it. Only a new waypoint from outside ALiVE (Zeus, a mission script) lets
                    // them go here: the waypoints of the group's own profile, a patrol's for example, and a building search's
                    // regroup point don't count.
                    private _known = (waypoints _g) apply { waypointPosition _x };
                    private _ordered = false;
                    private _seatedBy = time + 60; // the garrison looks for its posts first, and until then nobody is held or walking to one
                    waitUntil {
                        sleep 5;
                        // the game keeps a first waypoint of its own where the leader stands, and it moves when another man leads
                        if (_known isNotEqualTo [] && {waypoints _g isNotEqualTo []}) then {
                            private _first = waypointPosition [_g, 0];
                            if ((_first distance2D leader _g) < 10) then { _known pushBack _first };
                        };
                        {
                            private _p = waypointPosition _x;
                            private _does = (waypointStatements _x) joinString " ";
                            if (_p isNotEqualTo [0,0,0] && {(_known findIf { (_x distance2D _p) < 1 }) < 0}
                                && {_does find "_disableSimulation" < 0} && {_does find "unitReady" < 0}
                                && {(((_profile select 2) param [16, []]) findIf { (([_x, "position", [0,0,0]] call ALIVE_fnc_hashGet) distance2D _p) < (([_x, "radius", 0] call ALIVE_fnc_hashGet) max 0) + 5 }) < 0}) exitWith { _ordered = true };
                        } forEach (waypoints _g);
                        isNull _g || {_ordered}
                            || {time > _seatedBy && {(_g getVariable ["ALiVE_garrisonWalks", 0]) <= 0} && {((units _g) findIf { alive _x && {_x getVariable ["ALiVE_garrisonHeld", false]} }) < 0}}
                    };
                    // through the profile, so that the leader and the men on a building patrol are freed as well
                    if (_ordered && {!isNull _g} && {(_profile select 2 select 13) isEqualTo _g}) then { [_profile, "releaseGarrisonHold"] call ALIVE_fnc_profileEntity };
                };
            };

            // Destroyed while its men were being made (the pause between each lets that happen): destroy
            // empties the profile, and carrying on wrote a few values back into it, leaving a 7-value stub
            // that later failed on its faction ("7 elements provided, 30 expected"). The men made so far go.
            if ((_logic select 1) find "profileID" < 0) exitWith {
                { deleteVehicle _x } forEach (_units select { !isNull _x });
                if (!isNull _group) then { _group call ALiVE_fnc_DeleteGroupRemote };
                ["ALiVE profileEntity spawn: profile %1 was destroyed while spawning, so its %2 men were removed", _profileID, count _units] call ALiVE_fnc_dump;
            };

            if (_isSPE) then {
                [_logic,"clearWaypoints"] call MAINCLASS;
                [_logic,_group] call ALIVE_fnc_waypointsToProfileWaypoints;

                if (_debug) then {
                    ["Profile [%1] Spawn - _isSPE: %2, _group: %3,_aiBehaviour: %4",_profileID, _isSPE, _group, _aiBehaviour] call ALIVE_fnc_dump;
                };

                _group setBehaviourStrong _aiBehaviour;

                for "_i" from (count waypoints _group - 1) to 0 step - 1 do {
                    deleteWaypoint [_group, _i];
                };
            };

            // set group profile as active and store references to units on the profile

            // A unit that couldn't be made (a class from a mod that isn't loaded, or every unit when the
            // side has run out of groups) is a null in _units from the start. Despawn must not take that
            // for a deletion and drop the unit, or the whole profile, for good.
            [_logic,"spawnIncomplete", (_units findIf {isNull _x}) > -1] call ALIVE_fnc_hashSet;
            [_logic,"leader", leader _group] call ALIVE_fnc_hashSet;
            // other AI mods' opt-outs, under the ALiVE (Required) module's Guard setting
            ["guard", [_group, "PROFILE"]] call ALiVE_fnc_modConflicts;
            [_logic,"group", _group] call ALIVE_fnc_hashSet;
            [_logic,"units", _units] call ALIVE_fnc_hashSet;
            [_logic,"active", true] call ALIVE_fnc_hashSet;

            // create vehicle assignments from profile vehicle assignments

            [_vehicleAssignments, _logic] call ALIVE_fnc_profileVehicleAssignmentsToVehicleAssignments;

            // back into the seats its men had at the save in vehicles that aren't the group's own. Once, and only while the
            // group is still beside the vehicle: one that has moved on since the load goes on without it.
            private _rideSeats = [_logic, "rideSeats", []] call ALIVE_fnc_hashGet;
            if (_rideSeats isNotEqualTo []) then {
                [_logic, "rideSeats", []] call ALIVE_fnc_hashSet;
                [+_units, _rideSeats] spawn {
                    params ["_men", "_rides"];
                    {
                        _x params ["_type", "_at", "_seats"];
                        if ((_men findIf { alive _x && {(_x distance2D _at) < 60} }) < 0) then { continue };
                        private _ride = objNull;
                        private _t = time;
                        // the vehicle may come a little later, and is held still until the ground under it has settled
                        waitUntil {
                            sleep 1;
                            _ride = ((_at nearObjects [_type, 15]) select { alive _x && {typeOf _x == _type} }) param [0, objNull];
                            (!isNull _ride && {simulationEnabled _ride}) || {time - _t > 45}
                        };
                        if (isNull _ride) then { continue };
                        {
                            _x params ["_index", "_role", "_cargo", "_turret"];
                            private _man = _men param [_index, objNull];
                            if (!isNull _man && {alive _man} && {isNull objectParent _man} && {(_man distance2D _ride) < 60}) then {
                                switch (true) do {
                                    case (_role == "driver"): { if (isNull driver _ride) then { [_man, _ride] remoteExecCall ["moveInDriver", _man] } };
                                    case (_turret isNotEqualTo []): { if (isNull (_ride turretUnit _turret)) then { [_man, [_ride, _turret]] remoteExecCall ["moveInTurret", _man] } };
                                    default { if ((_ride emptyPositions "cargo") > 0) then { [_man, [_ride, _cargo]] remoteExecCall ["moveInCargo", _man] } };
                                };
                            };
                        } forEach _seats;
                    } forEach _rides;
                };
            };
            
            // create waypoints from profile waypoints

            if !(_isSPE) then {
                _waypoints append _waypointsCompleted;
                private _repathNaval = false;
                private "_spawnPosition";
                if (count _waypoints > 0 && {([_waypoints select 0,"name",""] call ALiVE_fnc_hashGet) == "pathfound:naval"}) then {
                    _spawnPosition = getPosATL leader _group;
                    private _nextPosition = [_waypoints select 0,"position"] call ALiVE_fnc_hashGet;
                    private _settings = [missionNamespace getVariable ["ALiVE_pathfinding_seaLevel",0],
                        (missionNamespace getVariable ["ALiVE_pathfinding_navalDepth",1]) max 0.1,
                        (missionNamespace getVariable ["ALiVE_pathfinding_navalClearance",2.5]) max 0];
                    _repathNaval = !([_spawnPosition,_nextPosition,_settings] call ALiVE_fnc_pathfinderNavalSegment);
                };
                if (_repathNaval) then {
                    // A spawn-position correction may have moved the hull to another
                    // side of a bend. Hold until the first connection is rebuilt.
                    [_logic,"position",_spawnPosition] call MAINCLASS;
                    [{[_logic,"rebuildWaypointPaths",_waypoints] call MAINCLASS}, []] call CBA_fnc_directCall;
                } else {
                    [_waypoints, _group] call ALIVE_fnc_profileWaypointsToWaypoints;
                };
            };
	         
            // process commands

            if(count _inactiveCommands > 0) then {
                [ALIVE_commandRouter,"deactivate", _logic] call ALIVE_fnc_commandRouter;
            };
            if(count _activeCommands > 0) then {
                [ALIVE_commandRouter,"activate", [_logic, _activeCommands]] call ALIVE_fnc_commandRouter;
            };
            
            // store the profile id on the active profiles index

            [ALIVE_profileHandler,"setActive",[_profileID,_side,_logic]] call ALIVE_fnc_profileHandler;
            [ALIVE_profileHandler,"setEntityActive",_profileID] call ALIVE_fnc_profileHandler;

            // remove profiled attacks

            private _attackID = [_logic,"attackID"] call ALiVE_fnc_hashGet;
            if (!isnil "_attackID") then {
                private _attack = [MOD(profileCombatHandler),"getAttack", _attackID] call ALiVE_fnc_profileCombatHandler;
              if (!isnil "_attack") then {
                // if targets are active
                // reveal them to use so we can keep the party going
                private _targets = _attack get "targets";
                {
                    private _targetProfile = [MOD(profileHandler),"getProfile", _x] call ALiVE_fnc_profileHandler;
                    if (!isnil "_targetProfile" && { [_targetProfile,"active"] call ALiVE_fnc_hashGet }) then {
                        private _targetGroup = _targetProfile select 2 select 13;
                        {
                            _group reveal [_x, 3];
                        } foreach (units _targetGroup);

                        // also reveal us to them in case we weren't active when they spawned
                        {
                            _targetGroup reveal [_x, 3];
                        } foreach (units _group);
                    };
                } foreach _targets;

                [MOD(profileCombatHandler),"removeAttacks", [_attackID]] call ALiVE_fnc_profileCombatHandler;
              };
            };

            [_logic,"combat", false] call ALIVE_fnc_HashSet;

            // indicate profile has been spawned and unlock for asynchronous waits
            [_logic,"locked", false] call ALIVE_fnc_HashSet;

            // profile is fully spawned and cannot be corrupted -> allow damage again
            // but one in a land vehicle waits 5 s: the vehicle settles on the ground first, and the jolt killed crews at once
            private _riding = _units select { (vehicle _x) isKindOf "LandVehicle" };
            { _x allowDamage true } forEach (_units - _riding);
            if (_riding isNotEqualTo []) then {
                [{
                    { if (alive _x) then { [_x, true] remoteExecCall ["allowDamage", _x] } } forEach _this;
                }, _riding, 5] call CBA_fnc_waitAndExecute;
            };

            // Integrate: LAMBS Danger takes the group on, now its waypoints and commands are set
            if (_group getVariable ["ALiVE_lambs_run", false]) then { ["attach", [_group, _logic]] call ALiVE_fnc_lambs };

            // Military AI soldier behaviour: the group may be taken on by the machine that owns it.
            // The flag is public so a headless client the group moves to can take it on too.
            // A group LAMBS runs under Integrate is left to LAMBS.
            if (!isNil "ALiVE_fnc_AIBehaviour" && {!(_group getVariable ["ALiVE_lambs_run", false])} && {["setting", ["behaviourEnabled", false]] call ALiVE_fnc_AIBehaviour}) then {
                _group setVariable ["ALiVE_AIB_eligible", true, true];
                ["attach", [_group]] call ALiVE_fnc_AIBehaviour;
            };

            // all made and set up: from here on the group may move to a headless client
            _group setVariable ["ALiVE_profileSpawning", nil];
            if (_aceHold) then { _group setVariable ["acex_headless_blacklist", nil] };

            // --- onEachSpawn hook ---
            // Run mission-maker code on each spawned unit.
            // Inside the code block: _this = [unit, profileID, side, faction]
            // Executes in a spawned (scheduled) thread - sleep/waitUntil are safe.
            // With onEachSpawnOnce = true (the default) it runs on the group's first spawn only:
            // the profile's spawnCodeRun mark stops it again on a respawn or after a load.
            private _spawnCode = [_logic, "onEachSpawn", ""] call ALIVE_fnc_hashGet;
            // A Faction Compiler group's kit goes on at the front of this code. That part runs on every
            // spawn, whatever Once says: run once, a group that spawned again (an attack moving up to the
            // players, say) came out in its class's own kit. Only what follows it keeps to Once.
            private _kitCall = "call ALiVE_fnc_factionCompilerApplyLoadout;";
            private _kitAt = _spawnCode find _kitCall;
            if (_kitAt >= 0 && {(_spawnCode find "[_this select 0, ") == 0}) then {
                private _kitCode = compile (_spawnCode select [0, _kitAt + count _kitCall]);
                _spawnCode = trim (_spawnCode select [_kitAt + count _kitCall]);
                { [_x] spawn _kitCode } forEach _units;
            };
            if (_spawnCode != "") then {
                private _spawnCodeCompiled = compile _spawnCode;
                ([_logic,["onEachSpawnOnce","faction"]] call ALiVE_fnc_hashGetMany) params [
                    ["_spawnOnce",true],
                    ["_hookFaction",""]
                ];
                // Once means once for the group, so the mark goes on the profile. It was kept on
                // each soldier, and the soldiers are new every time the group spawns, so "once"
                // ran again on every spawn.
                if (!_spawnOnce || {!([_logic, "spawnCodeRun", false] call ALIVE_fnc_hashGet)}) then {
                    if (_spawnOnce) then { [_logic, "spawnCodeRun", true] call ALIVE_fnc_hashSet };
                    {
                        private _unit = _x;
                        _unit setVariable ["ALIVE_spawnCode_run", true, true];
                        [_unit, _profileID, _side, _hookFaction] spawn _spawnCodeCompiled;
                    } forEach _units;
                };
            };
            // --- end onEachSpawn hook ---

            // Outbreak: a man of another side's class made in the zombie group keeps his class's side (a CIV_F
            // zombie reads civilian, a BLU_F one WEST), so nobody shoots him. Joining the group again gives him
            // the group's side; measured, BLUFOR and AAF then fire on CIV_F and BLU_F zombies.
            // the faction by name, not by slot: a profile cut short while it spawned failed on the slot (2 elements
            // where 30 were expected). A task's own men (noZombie) are left out of all three Outbreak steps
            private _outbreakFaction = [[_logic, "faction", ""] call ALIVE_fnc_hashGet] param [0, "", [""]];
            if ([[_logic, "noZombie", false] call ALIVE_fnc_hashGet] param [0, false, [false]]) then { _outbreakFaction = "" };
            private _sideFaction = _outbreakFaction;
            if (_sideFaction isEqualType "" && {(toLower _sideFaction) in (missionNamespace getVariable ["ALiVE_zombieFactions", []])}) then {
                private _keepLeader = leader _group;
                private _misSided = _units select { !isNull _x && {side _x != side _group} };
                if (_misSided isNotEqualTo []) then {
                    _misSided joinSilent _group;
                    if (alive _keepLeader) then { _group selectLeader _keepLeader };
                };
            };

            // Outbreak: every unit of a zombie faction becomes a zombie as it spawns, on this machine, which owns
            // it. Clothes stay, so a CIV_F horde looks like townsfolk and a BLU_F horde like dead soldiers; the
            // call takes the weapons. Units that are zombies by class already are left to the mod. Without
            // WebKnight's mod nobody is converted and the zombie hunt still runs.
            private _convertFaction = _outbreakFaction;
            if (_convertFaction isEqualType "" && {(toLower _convertFaction) in (missionNamespace getVariable ["ALiVE_zombieFactions", []])} && {isClass (configFile >> "CfgPatches" >> "WBK_ZombieCreatures")} && {!isNil "WBK_LoadAIThroughEden"}) then {
                {
                    if (alive _x && {!(_x getVariable ["WBK_AI_isZombie", false])} && {(toLower (getText (configOf _x >> "faction"))) != "wbk_ai_zhambies"}) then {
                        // 4 is a Runner, 2 a Walker: mostly Runners, so the horde closes on people
                        [_x, [4, 2] selectRandomWeighted [0.7, 0.3]] call WBK_LoadAIThroughEden;
                    };
                } forEach _units;
            };

            // Outbreak: a zombie faction's group is tagged so the zombie hunt (ALiVE_fnc_zombieHunt) drives it
            // at civilians, on whichever machine owns it, and each zombie is marked so nothing mistakes a
            // zombie in civilian clothes for a civilian.
            private _spawnFaction = _outbreakFaction;
            if (_spawnFaction isEqualType "" && {(toLower _spawnFaction) in (missionNamespace getVariable ["ALiVE_zombieFactions", []])}) then {
                _group setVariable ["ALiVE_zombieHunt", true, true];
                { _x setVariable ["ALiVE_zombie", true, true] } forEach _units;
            };

            // WebKnight's zombies: a Walker or Crawler leading the group holds everyone to its shamble (about
            // 19 m in 45 s against 154 m with a Runner in front), so a faster zombie takes the lead and the
            // slow ones trail behind. The mod's own AI names each zombie's gait a moment after it is made.
            // Only zombie groups: WebKnight's own faction, or one listed as zombies.
            if (isClass (configFile >> "CfgPatches" >> "WBK_ZombieCreatures") && {_group getVariable ["ALiVE_zombieHunt", false] || {_spawnFaction isEqualType "" && {(toLower _spawnFaction) == "wbk_ai_zhambies"}}}) then {
                [_logic, _group] spawn {
                    params ["_logic", "_group"];
                    // The mod names each zombie's gait 0.1 to 5 s after it is made, so wait for the leader's
                    private _until = time + 8;
                    waitUntil { sleep 0.5; isNull _group || {((leader _group) getVariable ["WBK_AI_ZombieMoveSet", ""]) != ""} || {time > _until} };
                    if (isNull _group) exitWith {};
                    private _gait = { toLower (_this getVariable ["WBK_AI_ZombieMoveSet", ""]) };
                    private _slow = { private _g = _this call _gait; "wbk_walker" in _g || {"wbk_crawler" in _g} };
                    if !((leader _group) call _slow) exitWith {};
                    private _fast = (units _group) select { alive _x && {(_x call _gait) != ""} && {!(_x call _slow)} };
                    if (_fast isEqualTo []) exitWith {};
                    private _angry = _fast select { "angry" in (_x call _gait) };
                    private _new = ([_fast, _angry] select (_angry isNotEqualTo [])) select 0;
                    if (local _group) then { _group selectLeader _new } else { [_group, _new] remoteExecCall ["selectLeader", groupOwner _group] };
                    [_logic, "leader", _new] call ALIVE_fnc_hashSet;
                };
            };

            if(_debug) then {
                [_logic,"debug", true] call MAINCLASS;
            };

        };
    };

    case "despawn": {
        private _debug = _logic select 2 select 0;      //[_logic,"debug"] call ALIVE_fnc_hashGet;
        private _group = _logic select 2 select 13;     //[_logic,"group"] call ALIVE_fnc_hashGet;
        private _leader = _logic select 2 select 10;    //[_logic,"leader"] call ALIVE_fnc_hashGet;
        private _units = _logic select 2 select 21;     //[_logic,"units"] call ALIVE_fnc_hashGet;
        private _positions = _logic select 2 select 18; //[_logic,"positions"] call ALIVE_fnc_hashGet;
        private _damages = _logic select 2 select 19;   //[_logic,"damages"] call ALIVE_fnc_hashGet;
        private _ranks = _logic select 2 select 20;     //[_logic,"ranks"] call ALIVE_fnc_hashGet;
        private _active = _logic select 2 select 1;     //[_logic,"active"] call ALIVE_fnc_hashGet;
        private _profileID = _logic select 2 select 4;  //[_logic,"profileID"] call ALIVE_fnc_hashGet;
        private _side = _logic select 2 select 3;       //[_logic, "side"] call MAINCLASS;
        private _activeCommands = _logic select 2 select 26;    //[_logic,"vehicleAssignments"] call ALIVE_fnc_hashGet;
        private _inactiveCommands = _logic select 2 select 27;  //[_logic,"vehicleAssignments"] call ALIVE_fnc_hashGet;

        //Don't despawn player profiles
        if ([_logic, "isPlayer",false] call ALIVE_fnc_HashGet) exitwith {};

        // not already inactive
        if (_active) then {

            // A unit deleted outright (as Zeus deletes) is a null object here. A kill takes a unit off
            // the profile through handleDeath, but a deletion fires nothing, so the loop further down
            // would store it at [0,0,0] with no damage and the next spawn would bring it back. Take
            // deleted units off the way a kill does, last first so the indexes still to visit hold.
            // Not after a spawn that left nulls of its own (see spawnIncomplete in spawn).
            private _deleted = 0;
            if !([_logic, "spawnIncomplete", false] call ALIVE_fnc_hashGet) then {
                for "_i" from (count _units - 1) to 0 step -1 do {
                    if (isNull (_units select _i)) then {
                        [_logic, "removeUnit", _i] call MAINCLASS;
                        _deleted = _deleted + 1;
                    };
                };
            };
            // Nobody left. When the whole group was deleted, the profile goes the way it does when the
            // last unit dies (fnc_profileKilledEventHandler): its commands stop and it comes off the
            // register, while still active so the active lists drop it too. Not "destroy", which empties
            // the hash that a caller such as activateReserve goes on using. With no units there is nothing
            // to despawn in any case, and carrying on would save the profile at [0,0,0] and list it again.
            if (_units isEqualTo []) exitWith {
                if (_deleted > 0) then {
                    [ALIVE_commandRouter, "deactivate", _logic] call ALIVE_fnc_commandRouter;
                    // free any vehicle this crew was in, or its profile never despawns (the spawner
                    // only despawns a vehicle with nobody assigned to it)
                    [_logic, "clearVehicleAssignments"] call MAINCLASS;
                    [ALIVE_profileHandler, "unregisterProfile", _logic] call ALIVE_fnc_profileHandler;
                    _group call ALiVE_fnc_DeleteGroupRemote;
                    [_logic, "group", grpNull] call ALIVE_fnc_hashSet;
                    [_logic, "leader", objNull] call ALIVE_fnc_hashSet;
                };
            };
            // The stored leader is null when he was deleted (above), or killed and his body cleared away
            // since (a kill takes him off _units but leaves him here), and the position is read from him.
            if (isNull _leader) then {
                _leader = leader _group;
                if (isNull _leader || {!(_leader in _units)}) then { _leader = _units select 0 };
                [_logic, "leader", _leader] call ALIVE_fnc_hashSet;
            };

            private _despawnPrevented = false;
            private _linked = [_logic] call ALIVE_fnc_vehicleAssignmentsGetLinkedProfiles;
            //_linked call ALIVE_fnc_inspectHash;

            // check if any linked profiles have despawn prevented
            if (count (_linked select 1) > 1) then {
                {
                    private _spawnType = [_x,"spawnType",[]] call ALIVE_fnc_hashGet;
                    if (count _spawnType > 0) then {
                        if(_spawnType select 0 == "preventDespawn") then {
                            _despawnPrevented = true;
                        };
                    };
                    // Linked vehicle / profile may be lingered via the timestamp fields
                    // set by the GetOut EH (player occupant) or the server-side
                    // EntityKilled EH (post-death). Honour those here so infantry
                    // profiles linked to a preserved vehicle don't despawn underneath
                    // it and break the vehicle assignment.
                    if (!_despawnPrevented) then {
                        private _occLast = [_x, "playerOccupantLastSeen", 0] call ALIVE_fnc_hashGet;
                        if (_occLast > 0 && {_occLast <= diag_tickTime} && {(diag_tickTime - _occLast) < ALIVE_playerOccupantGrace}) then {
                            _despawnPrevented = true;
                        };
                    };
                    if (!_despawnPrevented) then {
                        private _linger = [_x, "postDeathLingerUntil", 0] call ALIVE_fnc_hashGet;
                        private _maxPlausible = ALIVE_postDeathGrace max ALIVE_midCombatExtension;
                        if (_linger > 0 && {diag_tickTime < _linger} && {(_linger - diag_tickTime) <= _maxPlausible}) then {
                            _despawnPrevented = true;
                        };
                    };
                } forEach (_linked select 2);
            // check if entity-profile itself has despawn prevented
            } else {
                private _spawnType = [_logic, "spawnType",[]] call ALIVE_fnc_HashGet;
                if (count _spawnType > 0) then {
                    if(_spawnType select 0 == "preventDespawn") then {
                        _despawnPrevented = true;
                    };
                };
            };

            // --- Despawn linger checks (see sys_profile module "Despawn Linger" params) ---
            // Entity profiles don't own a vehicle directly (that's fnc_profileVehicle's
            // job), so no live-crew scan here, only the post-death linger below.

            // Post-death linger: set by the EntityKilled EH in XEH_postInit for
            // profiles near a player-death position. If still in combat within the
            // linger window, keep linger >= now + ALIVE_midCombatExtension. Each
            // renewal is clamped (not additive), so the stamp never sits more than one
            // extension ahead, and it never goes past five extensions beyond the grace
            // from the death itself (postDeathStampedAt): a group held in COMBAT with
            // an enemy in range it isn't fighting would otherwise stay spawned for as
            // long as that lasts.
            // _maxPlausible guard rejects stale persisted stamps after a cross-
            // Arma-session reload (diag_tickTime resets on engine restart).
            // Checked even when a linked profile already holds this one, so a crew
            // still fighting from its vehicle gets the extension as well.
            private _linger = [_logic, "postDeathLingerUntil", 0] call ALIVE_fnc_hashGet;
            private _maxPlausible = ALIVE_postDeathGrace max ALIVE_midCombatExtension;
            if (_linger > 0 && {diag_tickTime < _linger} && {(_linger - diag_tickTime) <= _maxPlausible}) then {
                _despawnPrevented = true;
                // Still fighting: the leader is in COMBAT or STEALTH and a living enemy (a
                // soldier on foot, or a vehicle with a living crew) is within
                // ALIVE_postDeathRadius. The profile's "combat" flag can't tell: only the
                // virtual simulator sets it and spawning clears it. The behaviour alone
                // can't either, as some waypoints force COMBAT, so the enemy is what ends
                // the extension. fnc_profileVehicle's despawn uses the same test.
                private _leaderNow = leader _group;
                if (!alive _leaderNow) then {
                    // a leader who has just died stays leader until the next is promoted
                    private _i = (units _group) findIf {alive _x};
                    _leaderNow = if (_i < 0) then {objNull} else {(units _group) select _i};
                };
                private _inCombat = !isNull _leaderNow && {(behaviour _leaderNow) in ["COMBAT","STEALTH"]} && {
                    private _ownSide = side _group;
                    ((_leaderNow nearEntities [["CAManBase","LandVehicle","Air","Ship"], ALIVE_postDeathRadius]) findIf {
                        (_ownSide getFriend (side _x)) < 0.6 && {(_x isKindOf "CAManBase") || {((crew _x) findIf {alive _x}) > -1}}
                    }) > -1
                };
                if (_inCombat) then {
                    // No death time on record (an older stamp): no renewal.
                    private _stampedAt = [_logic, "postDeathStampedAt", -1] call ALIVE_fnc_hashGet;
                    private _newLinger = _linger;
                    if (_stampedAt >= 0 && {_stampedAt <= diag_tickTime}) then {
                        _newLinger = (diag_tickTime + ALIVE_midCombatExtension) min (_stampedAt + ALIVE_postDeathGrace + 5 * ALIVE_midCombatExtension);
                    };
                    if (_newLinger > _linger) then {
                        [_logic, "postDeathLingerUntil", _newLinger] call ALIVE_fnc_hashSet;
                    };
                };
            };

            if !(_despawnPrevented) then {
                [_logic,"active", false] call ALIVE_fnc_hashSet;
                [_logic,"combatScanPending", true] call ALIVE_fnc_hashSet;

                // Integrate: the LAMBS task ends and the commander's waypoints are noted
                ["detach", [_group, _logic]] call ALiVE_fnc_lambs;

                // A route still being pathfound when the group despawns, or one only partly laid, would be laid
                // onto the profile anyway: the pathfinder's callback runs later and drains into the waypoint
                // list whether or not the profile is still active. For a filler wander that means the
                // virtual profile laps the loop until its next spawn, which is the same fault the tag
                // in advancePendingWaypoints prevents, arriving by a different door.
                //
                // Only spawned-only routes are dropped. A commander's order still being computed or laid must
                // go on being laid, behind what the group already had. So the queue is set aside while the waypoints
                // are cleared, which would cancel it, and goes back on behind the recaptured ones. In one step, as a
                // point laid in the middle of this would be lost.
                isNil {
                    private _pending = [_logic,"pendingWaypointPaths",[]] call ALiVE_fnc_hashGet;
                    [_logic,"pendingWaypointPaths",[]] call ALiVE_fnc_hashSet;

                    // update profile waypoints before despawn
                    [_logic,"clearWaypoints"] call MAINCLASS;
                    [_logic,_group] call ALIVE_fnc_waypointsToProfileWaypoints;

                    private _kept = _pending select {
                        private _s = [_x select 3,"statements",""] call ALiVE_fnc_hashGet;
                        !(_s isEqualType [] && {count _s > 1} && {(_s select 1) == "_disableSimulation = true;"})
                    };
                    { if !(_x in _kept) then { _x set [1, "cancelled"] } } forEach _pending;
                    if (_kept isNotEqualTo []) then {
                        ([_logic,"pendingWaypointPaths",[]] call ALiVE_fnc_hashGet) append _kept;
                        // one that was only waiting for a dropped one can go now
                        [_logic,"advancePendingWaypoints"] spawn MAINCLASS;
                    };
                };

                [_logic] call ALIVE_fnc_vehicleAssignmentsToProfileVehicleAssignments;
                // Integrate: waypoints LAMBS made, and a vehicle it took, do not come back as the profile's
                if (_group getVariable ["ALiVE_lambs", []] isNotEqualTo []) then { ["scrub", [_logic]] call ALiVE_fnc_lambs };

                private _position = getPosATL _leader;

                // update the profiles position
                [_logic,"position", _position] call MAINCLASS;
                [_logic,"despawnPosition", _position] call ALIVE_fnc_hashSet;

                // delete units
                {
                    _positions set [_forEachIndex, getPosATL _x];
                    _damages set [_forEachIndex, damage _x];
                    _ranks set [_forEachIndex, rank _x];

                    deleteVehicle _x;
                } forEach _units;

                // delete group
                // FIX YOUR FUCKING CODES BIS. FINALLY. AFTER 239475987 gazillion years
                _group call ALiVE_fnc_DeleteGroupRemote;

                [_logic,"leader", objNull] call ALIVE_fnc_hashSet;
                // The "group" slot holds a Group, not an Object - the init reset
                // above uses grpNull. Writing objNull here handed consumers an
                // Object; hashGet does no type checking, so it survived all the
                // way to "_group addVehicle" in mil_ato and threw "Type Object,
                // expected Group" when a despawned crew profile was reused.
                [_logic,"group", grpNull] call ALIVE_fnc_hashSet;
                [_logic,"units", []] call ALIVE_fnc_hashSet;

                // process commands
                if(count _activeCommands > 0) then {
                    [ALIVE_commandRouter,"deactivate", _logic] call ALIVE_fnc_commandRouter;
                };
                if(count _inactiveCommands > 0) then {
                    [ALIVE_commandRouter,"activate", [_logic, _inactiveCommands]] call ALIVE_fnc_commandRouter;
                };

                // store the profile id on the in active profiles index
                [ALIVE_profileHandler,"setInActive",[_profileID,_side,_logic]] call ALIVE_fnc_profileHandler;
                [ALIVE_profileHandler,"setEntityInActive",_profileID] call ALIVE_fnc_profileHandler;

                // DEBUG -------------------------------------------------------------------------------------
                if(_debug) then {
                    //["Profile [%1] Despawn - pos: %2",_profileID,_position] call ALIVE_fnc_dump;
                    [_logic,"debug",true] call MAINCLASS;
                };
                // DEBUG -------------------------------------------------------------------------------------
            };
        };
    };

    case "handleDeath": {
        if (_args isEqualType objnull) then {
            _result = [_logic, "removeUnitByObject", _args] call MAINCLASS;

            if!(_result) then {
                [ALIVE_commandRouter, "deactivate", _logic] call ALIVE_fnc_commandRouter;
            };
        };
    };

    case "destroy": {
        private _debug = _logic select 2 select 0; //[_logic,"debug"] call ALIVE_fnc_hashGet;
        private _group = _logic select 2 select 13; //[_logic,"group"] call ALIVE_fnc_hashGet;
        private _units = _logic select 2 select 21; //[_logic,"units"] call ALIVE_fnc_hashGet;
        private _active = _logic select 2 select 1; //[_logic,"active"] call ALIVE_fnc_hashGet;
        private _profileID = _logic select 2 select 4; //[_logic,"profileID"] call ALIVE_fnc_hashGet;

        // DEBUG -------------------------------------------------------------------------------------
        if(_debug) then {
            ["Profile [%1] Destroying",_profileID] call ALIVE_fnc_dump;
        };
        // DEBUG -------------------------------------------------------------------------------------

        // clear waypoints
        [_logic,"clearWaypoints"] call MAINCLASS;

        // clear assignments
        [_logic,"clearVehicleAssignments"] call MAINCLASS;

        // deactivate command
        [ALIVE_commandRouter, "deactivate", _logic] call ALIVE_fnc_commandRouter;

        // not already inactive
        if(_active) then {

            // delete units
            {
                private _unit = _x;
                deleteVehicle _unit;
            } forEach _units;

            // delete group
            _group call ALiVE_fnc_DeleteGroupRemote;
        };

        // unregister
        [ALIVE_profileHandler, "unregisterProfile", _logic] call ALIVE_fnc_profileHandler;

        [_logic, "destroy"] call SUPERCLASS;
    };

    case "createDebugMarkers": {
        // Skip marker creation entirely when no map is open on this machine.
        // With a map open the engine re-renders every marker every frame; combined
        // with the marker churn from position/spawn/despawn debug triggers this
        // halves FPS (issue #838). On dedicated server visibleMap is always false,
        // which is desired for the dev-debug call path (toggled via the
        // profile's "debug" flag) — that testing happens SP / listen server.
        //
        // Force-render path (issue #606): the friendly-intel analyzer in
        // fnc_liveAnalysis runShowFriendliesAnalysis calls this from the
        // server-side analysis pump where visibleMap is always false. Without
        // a bypass the markers never get created and "Show friendly units on
        // map" silently does nothing on dedicated server. The friendly-intel
        // caller passes [true] (or any truthy first arg) to force the marker
        // creation; created markers are GLOBAL (createMarker, not Local) so
        // clients with their map open see them. The #838 optimization stays
        // intact for the default-args dev-debug call path.
        //
        // Must return [] (not the default _result=true) so callers like
        // fnc_liveAnalysis that concatenate (_markers + _marker) don't crash
        // with "+: Type Bool, expected Number,Array,...".
        // Using if-then-else (not exitWith) to avoid any ambiguity in how the
        // _result assignment propagates out of the exitWith block's scope.
        private _forceRender = false;
        if (typeName _args == "ARRAY" && {count _args > 0}) then {
            private _v = _args select 0;
            _forceRender = switch (typeName _v) do {
                case "BOOL":   { _v };
                case "SCALAR": { _v != 0 };
                default        { false };
            };
        };
        
        // A dedicated server never has a map open, so the admin menu's Activate Profiles Debug drew no group
        // markers there at all, only the vehicle ones, and a player hunting the last enemies of an objective saw
        // none of them (#1178). There the markers are made anyway: they are global, for the players' maps.
        _result = [];
        if (visibleMap || {_forceRender} || {isDedicated}) then {
            private _markers = [];
            {
                // a marker of this name still up (drawn by another caller) made createMarker fail and return "",
                // and that one was left on the map for good once debug went off (#1242)
                deleteMarker (_x get "id");
                private _m = createMarker [_x get "id", _x get "position"];
                _m setMarkerShape (_x get "shape");
                _m setMarkerSize (_x get "size");
                _m setMarkerType (_x get "type");
                _m setMarkerColor (_x get "color");
                _m setMarkerAlpha (_x get "alpha");
                _m setMarkerText (_x get "text");
                _markers pushback _m;
            } forEach ([_logic, "debugMarkerData"] call MAINCLASS);
            [_logic,"debugMarkers", _markers] call ALIVE_fnc_hashSet;
            _result = _markers;
        };
    };

    // The markers createDebugMarkers draws, as data, for a caller that shows them only to some
    // players (the friendly coverage in fnc_liveAnalysis). Creates nothing.
    case "debugMarkerData": {
        _result = [];

        private _position = [_logic,"position"] call ALIVE_fnc_hashGet;
        private _profileID = [_logic,"profileID"] call ALIVE_fnc_hashGet;
        private _profileSide = [_logic,"side"] call ALIVE_fnc_hashGet;
        private _profileActive = [_logic,"active"] call ALIVE_fnc_hashGet;
        private _profileWaypoints = [_logic,"waypoints"] call ALIVE_fnc_hashGet;

        private _debugColor = [_logic,"debugColor","ColorGreen"] call ALIVE_fnc_hashGet;
        private _typePrefix = "n";
        switch(_profileSide) do {
            case "EAST":{
                _debugColor = "ColorRed";
                _typePrefix = "o";
            };
            case "WEST":{
                _debugColor = "ColorBlue";
                _typePrefix = "b";
            };
            case "CIV":{
                _debugColor = "ColorYellow";
                _typePrefix = "n";
            };
            case "GUER":{
                _debugColor = "ColorGreen";
                _typePrefix = "n";
            };
        };

        private _debugIcon = format["%1_inf",_typePrefix];

        private _label = [_profileID, "_"] call CBA_fnc_split;
        private _debugAlpha = if (_profileActive) then { 1 } else { 0.3 };
        // the AI Commander order this group is on (#1154, Spicy on Discord): recon, capture, defend or reserve, read from
        // the objective its commander has it assigned to; nothing when it has none
        private _order = "";
        {
            private _objID = ([_x, "profileObjectiveAssignment", createHashMap] call ALiVE_fnc_HashGet) getOrDefault [_profileID, ""];
            if (_objID isNotEqualTo "") exitWith {
                private _obj = ([_x, "objectivesByID", createHashMap] call ALiVE_fnc_HashGet) getOrDefault [_objID, []];
                private _state = if (_obj isEqualType [] && {_obj isNotEqualTo []}) then { [_obj, "tacom_state", "none"] call ALiVE_fnc_HashGet } else { "none" };
                if (_state in ["recon", "capture", "defend", "reserve"]) then { _order = " " + _state };
            };
        } forEach (missionNamespace getVariable ["OPCOM_instances", []]);

        private _waypointCount = 0;
        {
            private _waypointPosition = [_x,"position"] call ALIVE_fnc_hashGet;
            _result pushback (createHashMapFromArray [
                ["id", format["SIM_MARKER_%1_%2",_profileID,_waypointCount]],
                ["position", _waypointPosition], ["shape", "ICON"], ["size", [.6, .6]],
                ["type", "waypoint"], ["color", _debugColor], ["alpha", 0.6],
                ["text", format["%1", _label select ((count _label) - 1), _waypointCount]]
            ]);
            _waypointCount = _waypointCount + 1;
        } forEach _profileWaypoints;

        if (count _position > 0) then {
            _result pushback (createHashMapFromArray [
                ["id", format[MTEMPLATE, format["%1_debug",_profileID]]],
                ["position", _position], ["shape", "ICON"], ["size", [.4, .4]],
                ["type", _debugIcon], ["color", _debugColor], ["alpha", _debugAlpha],
                ["text", format["e%1%2",_label select ((count _label) - 1), _order]]
            ]);
        };
    };

    case "deleteDebugMarkers": {
        private _debugMarkers = [_logic,"debugMarkers", []] call ALIVE_fnc_hashGet;
        {
            deleteMarker _x;
        } forEach _debugMarkers;
    };

    default {
        _result = [_logic, _operation, _args] call SUPERCLASS;
    };

};
PROFILE_SCOPE_END(OPERATION)

TRACE_1("profileEntity - output",_result);

_result;
