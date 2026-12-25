#include "\x\alive\addons\mil_command\script_component.hpp"
SCRIPT(SeaPatrol);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_SeaPatrol

Description:
Ambient sea patrol movement command

Parameters:
Profile - profile
Args - array (SCALAR - radius, STRING - behaviour, ARRAY - objective pos, optional ARRAY - area markers)

With area markers (a placement module's TAOR), a boat patrol ranges over the water in and around them,
up to 3 km from where it starts, rather than circling its harbour.

While the boat is in the game, a stopped boat is helped on its way (see the end of the file).
["unstick", _boat] is that help for one boat, run where the boat is local. Internal use only.

Returns:

Examples:
(begin example)
[_profile, [1000, "SAFE", _objective]] call ALiVE_fnc_seaPatrol;
[_profile, [1000, "AWARE", _harbour, ["taor_1"]]] call ALiVE_fnc_seaPatrol;
(end)

See Also:

Author:
Tupolov
Jman
---------------------------------------------------------------------------- */
private ["_profile","_params","_startPos","_type","_speed","_formation","_behaviour","_vehiclesInCommandOf","_radius","_debug","_objective","_isDiverTeam","_debugColor","_profileSide"];

// Whether a boat's driver is held on purpose or busy with an enemy: told to stop or wait, speed set to 0, his movement
// switched off, steered by Zeus, or he knows of an enemy within 300 m whom he has seen in the last 60 seconds. Most of
// this is only known on the machine that runs the boat, so it is asked there as well.
private _fnc_isHeld = {
    params ["_boat", "_driver"];
    stopped _driver || {currentCommand _driver in ["STOP", "WAIT"]} || {getForcedSpeed _boat == 0}
        || {!(_driver checkAIFeature "PATH")} || {!(_driver checkAIFeature "MOVE")}
        || {!isNull (_driver getVariable ["bis_fnc_moduleRemoteControl_owner", objNull])}
        || {((leader group _driver) targets [true, 300, [], 60]) isNotEqualTo []}
};

// Help for one stopped boat: a short push towards open water, the driver sent a little way on, then his waypoint
// again. The boat rarely sails on until the game has made a new path, and repeating the order alone doesn't do that.
if ((_this param [0, ""]) isEqualTo "unstick") exitWith {
    params ["", ["_boat", objNull, [objNull]]];
    private _driver = driver _boat;
    if (!local _boat || {!alive _driver}) exitWith {};
    // told to the server, which counts the pushes
    private _held = [_boat, _driver] call _fnc_isHeld;
    if (_held isNotEqualTo (_boat getVariable ["ALiVE_seaPatrolHeld", false])) then {
        _boat setVariable ["ALiVE_seaPatrolHeld", _held, [2, clientOwner]];
    };
    if (_held) exitWith {};
    private _group = group _driver;
    private _current = currentWaypoint _group;
    if (_current >= count waypoints _group) exitWith {};
    private _to = waypointPosition [_group, _current];

    // Two hulls pushed into each other are flung away by the game's physics, so there is no room in any direction that
    // leads towards a boat or a wreck close by, and no turning beside one
    private _others = (nearestObjects [_boat, ["Ship"], 40]) - [_boat];
    private _beside = (_others findIf { (_x distance2D _boat) < 25 }) >= 0;

    // Metres of open water in a direction, up to 50: at least 1 m deep, and no object or other boat in the way
    private _seaLevel = missionNamespace getVariable ["ALiVE_pathfinding_seaLevel", 0];
    private _from = getPosASL _boat;
    _from set [2, _seaLevel + 1];
    private _fnc_room = {
        params ["_dir"];
        if ((_others findIf { abs ((((_from getDir _x) - _dir + 540) % 360) - 180) < 75 }) >= 0) exitWith {0};
        private _room = 50;
        for "_d" from 5 to 50 step 5 do {
            if ((getTerrainHeightASL (_from getPos [_d, _dir])) > _seaLevel - 1) exitWith { _room = _d - 5 };
        };
        private _end = _from getPos [50, _dir];
        _end set [2, _seaLevel + 1];
        private _hits = lineIntersectsSurfaces [_from, _end, _boat, objNull, true, 1, "GEOM", "NONE"];
        if (_hits isNotEqualTo []) then { _room = _room min (((_hits select 0) select 0) distance2D _from) };
        _room
    };
    // Towards the waypoint if there is room, or as near to that way as there is, turning the boat there first. A boat
    // pushed the way it points goes to and fro on the same few metres when it points at a bank.
    // With no room that way: ahead, else astern, else to a side; with no room anywhere it only gets its orders.
    private _rooms = [0, 180, 90, 270] apply { [getDir _boat + _x] call _fnc_room };
    if (_beside) then { _rooms set [2, 0]; _rooms set [3, 0] };
    private _best = _rooms findIf { _x >= 30 };
    if (_best < 0) then { _best = _rooms find (selectMax _rooms) };
    private _turns = [0, 0, 90, -90];
    private _distance = _boat distance2D _to;
    if (!_beside && {_distance > 5}) then {
        private _bearing = _boat getDir _to;
        private _need = 30 min (_distance max 10);
        private _ways = [0, 22.5, -22.5, 45, -45, 67.5, -67.5, 90, -90] apply { _bearing + _x };
        private _way = _ways findIf { private _dir = _x; ([-10, 0, 10] findIf { ([_dir + _x] call _fnc_room) < _need }) < 0 };
        if (_way >= 0) then {
            _best = 4;
            _rooms pushBack 50;
            _turns pushBack ((((_ways select _way) - getDir _boat + 540) % 360) - 180);
        };
    };

    private _goal = if (_best == 4) then { getDir _boat + (_turns select 4) } else { _boat getDir _to };
    _driver doMove (_boat getPos [40 min _distance, _goal]);
    if ((_rooms select _best) >= 10) then {
        private _turn = _turns select _best;
        private _steps = ceil ((abs _turn) / 7.5);
        for "_i" from 1 to _steps do {
            if (!local _boat || {!alive _driver}) exitWith {};
            _boat setDir (getDir _boat + _turn / _steps);
            sleep 0.1;
        };
        private _nearest = selectMin ((_others apply { (_x distance2D _boat) - 1 }) + [20]);
        private _push = [[0, 1, 0], [0, -1, 0]] select (_best == 1);
        for "_i" from 2 to 13 do {
            if (!local _boat || {!alive _driver}) exitWith {};
            // stop when another boat has come nearer
            if (((nearestObjects [_boat, ["Ship"], 20]) findIf { _x != _boat && {(_x distance2D _boat) < _nearest} }) >= 0) exitWith {};
            _boat setVelocityModelSpace (_push vectorMultiply (_i min 5));
            sleep 0.3;
        };
    };
    sleep 12;
    if (local _boat && {alive _driver} && {(currentWaypoint _group) < count waypoints _group}) then {
        _group setCurrentWaypoint [_group, currentWaypoint _group];
    };
};

_profile = _this select 0;
_params = _this select 1;

_debug = false;

if (isnil "_profile") exitWith {};

private _profileID = [_profile,"profileID"] call ALiVE_fnc_HashGet;
_startPos = [_profile,"position"] call ALiVE_fnc_HashGet;
_profileSide = [_profile,"side"] call ALIVE_fnc_hashGet;

if (_debug) then {
    ["SEA PATROL - Starting Sea Patrol for: %1 on water (%3) with params: %2",  _profileID, _params, surfaceIsWater _startPos] call ALiVE_fnc_dump;
};

//defaults
_type = "MOVE";
_speed = "LIMITED";
_formation = "COLUMN";

if (typename _params == "ARRAY") then {
    _radius = _params select 0;
    _behaviour = _params select 1;
    _objective = _params select 2;
} else {
    _radius = 1000;
    _behaviour = "AWARE";
    _objective = [_profile,"position"] call ALiVE_fnc_HashGet;
};


switch(_profileSide) do {
    case "EAST":{
        _debugColor = "ColorRed";
    };
    case "WEST":{
        _debugColor = "ColorBlue";
    };
    case "CIV":{
        _debugColor = "ColorYellow";
    };
    case "GUER":{
        _debugColor = "ColorGreen";
    };
    default {
        _debugColor = "ColorRed";
    };
};

// Validate hull clearance as well as water presence for boat patrols.
_vehiclesInCommandOf = [_profile,"vehiclesInCommandOf",[]] call ALIVE_fnc_HashGet;
_isDiverTeam = count _vehiclesInCommandOf == 0;
private _navalSettings = [missionNamespace getVariable ["ALiVE_pathfinding_seaLevel",0],
    (missionNamespace getVariable ["ALiVE_pathfinding_navalDepth",1]) max 0.1,
    (missionNamespace getVariable ["ALiVE_pathfinding_navalClearance",2.5]) max 0];
private _pointCache = createHashMap;
private _isWaterPosition = {
    if (_isDiverTeam) then {surfaceIsWater _this} else {
        [_this,_this,_navalSettings,[],_pointCache] call ALiVE_fnc_pathfinderNavalSegment
    }
};
// No patrol points outside the map: a boat that comes back into the game out there gets no route (#1337)
private _isOnMap = {
    (_this select 0) > 100 && {(_this select 1) > 100} && {(_this select 0) < worldSize - 100} && {(_this select 1) < worldSize - 100}
};
private _pathfindingEnabled = [ALiVE_profileSystem,"pathfinding",false] call ALiVE_fnc_hashGet;
private _plannedWaypoints = count ([_profile,"waypoints",[]] call ALiVE_fnc_hashGet)
    + count ([_profile,"pendingWaypointPaths",[]] call ALiVE_fnc_hashGet);

// A route starts from the profile's position, which can be 50 m from where the boat was put into the game. Where the
// boat really is counts, or the route starts on a bank or in the shallows and none is found (#1337).
private _patrolBoat = objNull;
if (!_isDiverTeam) then {
    private _group = [_profile, "group", grpNull] call ALiVE_fnc_hashGet;
    if (_group isEqualType grpNull && {!isNull _group}) then { _patrolBoat = vehicle leader _group };
    if (_patrolBoat isKindOf "Ship") then {
        _startPos = getPosWorld _patrolBoat;
        _startPos set [2, 0];
        [_profile, "position", +_startPos] call ALiVE_fnc_profileEntity;
    } else {
        _patrolBoat = objNull;
    };
};

// Ensure first start-WP is in water
if !(_startPos call _isWaterPosition) then {

    // Too shallow or too near the bank for a route: the boat is put into the nearest water at least 2 m deep, within
    // 100 m and unless a player would see it happen
    private _near = [];
    // a pier or bridge can be long, with its middle far away, so its parts are looked for from above
    private _fnc_openAbove = {
        private _spot = _this;
        ([[0, 0], [8, 0], [8, 45], [8, 90], [8, 135], [8, 180], [8, 225], [8, 270], [8, 315]] findIf {
            private _top = _spot getPos _x;
            private _bottom = +_top;
            _top set [2, (_navalSettings select 0) + 20];
            _bottom set [2, (_navalSettings select 0) - 1];
            (lineIntersectsSurfaces [_top, _bottom, _patrolBoat, objNull, true, 1, "GEOM", "NONE"]) isNotEqualTo []
        }) < 0
    };
    if (!isNull _patrolBoat && {local _patrolBoat} && {(allPlayers findIf { (_x distance _patrolBoat) < 300 }) < 0}) then {
        for "_r" from 5 to 100 step 5 do {
            for "_a" from 0 to 345 step 15 do {
                if (_near isEqualTo []) then {
                    private _p = _startPos getPos [_r, _a];
                    _p set [2, 0];
                    if ((getTerrainHeightASL _p) < (_navalSettings select 0) - 2 && {_p call _isWaterPosition}
                        && {(nearestObjects [_p, ["Ship"], 15]) - [_patrolBoat] isEqualTo []}
                        && {(nearestTerrainObjects [_p, ["ROCK", "ROCKS"], 12, false, true]) isEqualTo []}
                        && {(nearestTerrainObjects [_p, ["TREE", "SMALL TREE"], 8, false, true]) isEqualTo []}
                        && {_p call _fnc_openAbove}) then { _near = _p };
                };
            };
            if (_near isNotEqualTo []) exitWith {};
        };
    };
    if (_near isNotEqualTo []) then {
        _startPos = _near;
        [_profile, "position", +_startPos] call ALiVE_fnc_profileEntity;
        _patrolBoat setPosASL [_startPos select 0, _startPos select 1, _navalSettings select 0];
    } else {
        _startPos = [_startPos, 10, 50, 10, 2, 5 , 0, [], [_startPos,_startPos]] call BIS_fnc_findSafePos;
    };

    if (_debug) then {
        ["SEA PATROL - Start-WP of Sea Patrol has not been in water! Switched position to be in water: %1 on water (%3) with params: %2",  _profileID, _params, surfaceIsWater _startPos] call ALiVE_fnc_dump;
    };
};

// Safe-position search does not guarantee naval depth or hull clearance.
if !(_startPos call _isWaterPosition) exitWith {};

private _addPatrolWaypoint = {
    params ["_position","_waypointType","_completionRadius"];
    private _placementRadius = 15;
    private _name = "";
    if (!_isDiverTeam && {!_pathfindingEnabled}) then {
        // Direct legs need the same placement and arrival policy as routed legs.
        _placementRadius = 0;
        _completionRadius = (missionNamespace getVariable ["ALiVE_pathfinding_navalCompletionRadius",1.5]) max 0.5 min 5;
        _name = "pathfound:naval";
    };
    private _waypoint = [_position, _placementRadius, _waypointType, _speed, _completionRadius, [], _formation,
        "NO CHANGE", _behaviour, "", "", ["true","_disableSimulation = true;"], _name] call ALIVE_fnc_createProfileWaypoint;
    [_profile, "addWaypoint", _waypoint] call ALIVE_fnc_profileEntity;
    _plannedWaypoints = _plannedWaypoints + 1;
};

[_startPos, _type, 30] call _addPatrolWaypoint;

if (_debug) then {
    [str(random 1000), _startPos, "ICON",[1,1],"COLOR:","ColorGreen","TYPE:","mil_dot_noShadow","TEXT:",format ["Sea patrol %1: start",[_profile,"profileID"] call ALIVE_fnc_hashGet]] call CBA_fnc_createMarker;
};

// Adjust patrol radius based on vehicle availability
if (!_isDiverTeam) then {

     _radius = 1000;
     _isDiverTeam = false;
} else { // Diver Team - get them to visit the objective too.

    _radius = 500;
    _speed = "NORMAL";
    _isDiverTeam = true;

    // Add the objective location as one of the first waypoints
    [_objective, _type, 100] call _addPatrolWaypoint;

    if (_debug  && count ([_profile,"waypoints",[]] call ALiVE_fnc_HashGet) < 5) then {
        [str(random 1000), _objective, "ICON",[1,1],"COLOR:",_debugColor,"TYPE:","mil_dot_noShadow","TEXT:",format ["Sea patrol %1: waypoint %2",[_profile,"profileID"] call ALIVE_fnc_hashGet, count ([_profile,"waypoints",[]] call ALiVE_fnc_HashGet)]] call CBA_fnc_createMarker;
    };
};

// Count requested orders, since pathfinding applies their nodes asynchronously.
// Keep the last accepted destination across iterations and bound failed probes.
private _lastpos = if (_isDiverTeam) then {+_objective} else {+_startPos};
private _attempts = 0;

// Patrol the module's area (spooked on Discord, 12 Nov: patrols stayed by their harbour). A boat given the
// TAOR markers stops at up to three points on water inside them or within 1 km of one, each 500 m to 3 km
// from the last and within 3 km of the start, so the way home is no longer. Where none is found, or with
// no markers, the patrol keeps to its harbour as before.
private _areas = [];
if (_params isEqualType [] && {count _params > 3} && {(_params select 3) isEqualType []}) then {
    {
        if (_x isEqualType "" && {markerShape _x in ["RECTANGLE", "ELLIPSE"]}) then {
            private _size = markerSize _x;
            _areas pushBack [markerPos _x, (_size select 0) + 1000, (_size select 1) + 1000, markerDir _x, markerShape _x == "RECTANGLE"];
        };
    } forEach (_params select 3);
};
if (!_isDiverTeam && {_areas isNotEqualTo []}) then {
    private _stops = 0;
    private _tries = 0;
    while {_stops < 3 && {_tries < 40} && {_plannedWaypoints < 4}} do {
        _tries = _tries + 1;
        private _p = _startPos getPos [500 + random 2500, random 360];
        _p set [2, 0];
        private _leg = _p distance2D _lastpos;
        if (_leg >= 500 && {_leg <= 3000} && {(_areas findIf { _p inArea _x }) >= 0} && {_p call _isOnMap} && {_p call _isWaterPosition}
            && {_pathfindingEnabled || {[_lastpos, _p, _navalSettings, [], _pointCache] call ALiVE_fnc_pathfinderNavalSegment}}) then {
            [_p, _type, 100] call _addPatrolWaypoint;
            _lastpos = +_p;
            _stops = _stops + 1;
        };
    };
    if (_debug) then {
        ["SEA PATROL - %1 patrols its area: %2 stops in %3 tries", _profileID, _stops, _tries] call ALiVE_fnc_dump;
    };
};
while {_plannedWaypoints < 5 && {_attempts < 64}} do {
    private _gpos = [];
    private _last = false;
    _attempts = _attempts + 1;

    // Find a new position in the sea (doesn't have to be closest)
    _gpos = [_startPos, false] call ALiVE_fnc_getClosestSea;

    if !(_gpos call _isWaterPosition) then {

        if (_debug) then {
            ["SEA PATROL - ALERT NON WATER INITIAL POSITION Pos: %1 - On Water: %2",  _gpos, surfaceIsWater _gpos] call ALiVE_fnc_dump;
        };

        // Find a position that is definitely in water
        _gpos = [_gpos, 15, _radius, 20, 2, 10, 0, [], [_startPos,_startPos]] call bis_fnc_findSafePos;

        // Add 3rd element because BIS_fnc_findSafePos returns an array of 2 elements...
        _gpos set [2, 0];
    };

    // if its still not water, then go back to start position.
    if !(_gpos call _isWaterPosition) then {
        _gpos = +_startPos;
    };

    // The sea search often hands back the boat's own position, and a patrol made only of that never leaves it (#1337).
    // Try again, and after 20 tries look for water within the patrol's radius.
    if (!_isDiverTeam && {_plannedWaypoints < 4} && {_attempts < 64} && {(_gpos distance2D _startPos) < 100 || {!(_gpos call _isOnMap)}}) then {
        if (_attempts > 20) then {
            _gpos = _startPos getPos [150 + random (_radius - 150), random 360];
            _gpos set [2, 0];
        };
        if ((_gpos distance2D _startPos) < 100 || {!(_gpos call _isOnMap)} || {!(_gpos call _isWaterPosition)}) then { continue };
    };

    //Loop last Waypoint
    if (_plannedWaypoints == 4 || {_attempts == 64}) then {
        _gpos = +_startPos;
        _type = "CYCLE";
        _last = true;
    };

    if ((_gpos call _isWaterPosition) || (_isDiverTeam && _last)) then {

        // River bends need a routed connection, which the queued naval job finds.
        // Without pathfinding, accept only a directly navigable boat connection.
        if (_isDiverTeam || {_pathfindingEnabled} || {[_lastpos,_gpos,_navalSettings,[],_pointCache] call ALiVE_fnc_pathfinderNavalSegment}) then {

            [_gpos, _type, 100] call _addPatrolWaypoint;
            _lastpos = +_gpos;

            if (_debug  && count ([_profile,"waypoints",[]] call ALiVE_fnc_HashGet) < 5) then {
                [str(random 1000), _gpos, "ICON",[1,1],"COLOR:",_debugColor,"TYPE:","mil_dot_noShadow","TEXT:",format ["Sea patrol %1: waypoint %2",[_profile,"profileID"] call ALIVE_fnc_hashGet, count ([_profile,"waypoints",[]] call ALiVE_fnc_HashGet)]] call CBA_fnc_createMarker;
            };
        } else {
            if (_debug) then {
                ["AMB SEA PATROL [WP] - ALERT WAYPOINT MUST CROSS LAND LastPos: %1 - New Pos: %2",  _lastpos, _gpos] call ALiVE_fnc_dump;
            };
        };

    } else {
        // start pos was not in water?
        if (_debug) then {
            ["AMB SEA PATROL [WP] - ALERT NON WATER FINAL POSITION Pos: %1 - On Water: %2",  _gpos, surfaceIsWater _gpos] call ALiVE_fnc_dump;
        };
        _radius = _radius * 1.1;

    };
};

if (_debug) then {
    ["%1 - Placing Sea Patrol: %2 at %3. On water: %4 with %5 waypoints",_profileSide, _profileID, _startPos, surfaceIsWater _startPos, count ([_profile,"waypoints",[]] call ALiVE_fnc_HashGet)] call ALiVE_fnc_dump;
};

// In rivers a boat often stops between two waypoints and stays there for good, though its driver keeps his order
// (#1337). A boat that has lain still for 10 seconds is helped on. The command router ends this script when the boat
// leaves the game and starts it again when it comes back. It ends by itself when the boat is destroyed, its crew or its
// group is gone, or a newer patrol order for the same group has taken over.
if (isNull _patrolBoat || {!canSuspend}) exitWith {};
private _patrolGroup = group driver _patrolBoat;
if (isNull _patrolGroup) then { _patrolGroup = [_profile, "group", grpNull] call ALiVE_fnc_hashGet };
_patrolGroup setVariable ["ALiVE_seaPatrolWatch", _thisScript];
private _lastSeen = [];
private _still = 0;
private _helpedAt = [];
private _helps = 0;

// When the boat last fired or was hit by someone. The game keeps a group in COMBAT long after the last shot, so its
// behaviour doesn't tell whether it is still fighting.
if !(_patrolBoat getVariable ["ALiVE_seaPatrolFightWatch", false]) then {
    _patrolBoat setVariable ["ALiVE_seaPatrolFightWatch", true];
    _patrolBoat addEventHandler ["Fired", { (_this select 0) setVariable ["ALiVE_seaPatrolFight", time] }];
    // running aground or into something is a hit without anyone behind it, or by a boat alongside
    _patrolBoat addEventHandler ["Hit", {
        params ["_boat", "_source", "", "_instigator"];
        if ({ !isNull _x && {_x != _boat} && {!(_x in crew _boat)} && {!(_x isKindOf "Ship") || {(_x distance _boat) > 30}} } count [_source, _instigator] > 0) then {
            _boat setVariable ["ALiVE_seaPatrolFight", time];
        };
    }];
};
private _fnc_isFighting = { (time - (_patrolBoat getVariable ["ALiVE_seaPatrolFight", -1000])) < 60 };

// Every waypoint of a sea patrol carries this mark. One without it is somebody else's order: from the Command Tablet,
// Zeus or the mission.
private _patrolMark = "_disableSimulation = true;";
private _fnc_isPatrolWaypoint = {
    params ["_group", "_index"];
    ((waypointStatements [_group, _index]) param [1, ""]) isEqualTo _patrolMark
        // the game's own first waypoint, where the group was made, has no mark
        || {_index == 0 && {count waypoints _group > 1} && {((waypointStatements [_group, 1]) param [1, ""]) isEqualTo _patrolMark}}
};
// a point moved on the tablet keeps its mark, but the tablet notes that it has taken the group over
private _tabletBefore = ([_profile, "busyReason", ""] call ALiVE_fnc_hashGet) isEqualTo "tablet";
private _fnc_goTo = {
    params ["_index"];
    private _leader = leader _patrolGroup;
    if (local _leader) then {
        _patrolGroup setCurrentWaypoint [_patrolGroup, _index];
    } else {
        [_patrolGroup, [_patrolGroup, _index]] remoteExecCall ["setCurrentWaypoint", _leader];
    };
};

// Only a boat that is meant to be sailing: not in a fight, not stopped, held or steered by a player or Zeus
private _fnc_shouldSail = {
    private _driver = driver _patrolBoat;
    if (!alive _driver || {group _driver != _patrolGroup} || {isPlayer _driver}) exitWith {false};
    if (!canMove _patrolBoat || {fuel _patrolBoat <= 0} || {!simulationEnabled _patrolBoat} || {!isNull attachedTo _patrolBoat}
        || {!isNull ropeAttachedTo _patrolBoat} || {!isNull isVehicleCargo _patrolBoat}) exitWith {false};
    if (call _fnc_isFighting || {[_patrolBoat, _driver] call _fnc_isHeld}) exitWith {false};
    if (!_tabletBefore && {([_profile, "busyReason", ""] call ALiVE_fnc_hashGet) isEqualTo "tablet"}) exitWith {false};
    private _current = currentWaypoint _patrolGroup;
    if (_current >= count waypoints _patrolGroup) exitWith {false};
    private _waypoint = [_patrolGroup, _current];
    if !(_waypoint call _fnc_isPatrolWaypoint && {waypointType _waypoint in ["MOVE", "CYCLE"]} && {waypointTimeout _waypoint isEqualTo [0, 0, 0]}) exitWith {false};
    // a patrol that has nowhere to go stays where it is
    if (((waypoints _patrolGroup) findIf { ((waypointPosition _x) distance2D _patrolBoat) > 50 }) < 0) exitWith {false};
    // players aboard, or alongside
    (allPlayers findIf { (_x distance _patrolBoat) < 25 }) < 0
};

// The water the boat has really sailed on this patrol, a point every 60 m or so
private _sailed = [getPosWorld _patrolBoat];
private _shuttling = false;
private _lastWaypoint = 0;
private _fnc_noteSailed = {
    params ["_pos"];
    if ((_pos distance2D (_sailed select (count _sailed - 1))) > 60 && {_pos call _isWaterPosition}) then {
        _sailed pushBack _pos;
        if (count _sailed > 25) then { _sailed deleteAt 0 };
    };
    // on a way there and back the boat begins again with the first waypoint, not with the one nearest to the last
    private _current = currentWaypoint _patrolGroup;
    if (_shuttling && {_current > 1} && {_current < _lastWaypoint} && {[_patrolGroup, _current] call _fnc_isPatrolWaypoint}) then {
        [0] call _fnc_goTo;
        _current = 0;
    };
    _lastWaypoint = _current;
};

// The boat can't get past this place, and the waypoints after this one lie beyond it too. So it goes back over the
// water it has sailed, and from then on patrols there and back between that end and a point short of this place. If it
// has hardly left its start, it takes the patrol from its far end, when that leads the other way. Returns false if
// there is neither.
private _fnc_turnBack = {
    private _pos = getPosWorld _patrolBoat;
    private _current = currentWaypoint _patrolGroup;
    // somebody has added orders of their own: they aren't thrown away
    if (((waypoints _patrolGroup) findIf { (_x select 1) >= _current && {!(_x call _fnc_isPatrolWaypoint)} }) >= 0) exitWith {false};
    private _blocked = waypointPosition [_patrolGroup, _current];
    private _there = _sailed select { (_x distance2D _pos) > 50 };
    reverse _there;
    if (count _there < 2) then {
        _there = [];
        // only for a patrol that ends where it began, and only as far as its radius
        private _all = waypoints _patrolGroup;
        if (!_shuttling && {waypointType (_all select (count _all - 1)) == "CYCLE"}) then {
            private _length = 0;
            private _before = _sailed select 0;
            _there = [_before];
            for "_i" from (count _all - 1) to (_current + 1) step -1 do {
                private _point = waypointPosition (_all select _i);
                _length = _length + (_before distance2D _point);
                if (_length > _radius || {(_point distance2D _blocked) < 50}) exitWith {};
                _there pushBack _point;
                _before = _point;
            };
            private _away = _there findIf { (_x distance2D _pos) > 50 };
            if (_away < 0 || {(abs ((((_pos getDir (_there select _away)) - (_pos getDir _blocked) + 540) % 360) - 180)) < 90}) then { _there = [] };
        };
    };
    if (_there isEqualTo []) exitWith {false};

    // there and back again, without the same point twice in a row
    private _back = +_there;
    reverse _back;
    private _route = [];
    { if (_route isEqualTo [] || {((_route select (count _route - 1)) distance2D _x) > 5}) then { _route pushBack _x } } forEach (_there + _back);
    if (count _route < 2) exitWith {false};
    isNil {
        [_profile, "clearWaypoints"] call ALIVE_fnc_profileEntity;
        {
            private _waypoint = [+_x, 0, ["MOVE", "CYCLE"] select (_forEachIndex == count _route - 1), _speed, 10, [], _formation,
                "NO CHANGE", _behaviour, "", "", ["true","_disableSimulation = true;"], "pathfound:naval"] call ALIVE_fnc_createProfileWaypoint;
            [_profile, "addWaypointInternal", _waypoint] call ALIVE_fnc_profileEntity;
        } forEach _route;
        [0] call _fnc_goTo;
    };
    _shuttling = true;
    _lastWaypoint = 0;
    _sailed = [_pos];
    true
};

private _nextHelp = 0;
// where the boat was given up on; it is watched again once it has got well away from there by itself
private _quietAt = [];
// where it last was before it stopped getting on, and when: a boat rocking on a bank moves, but doesn't get on
private _around = [getPosWorld _patrolBoat, time];
// a boat can go under and still count as alive, so the crew has to be too
while { alive _patrolBoat && {(crew _patrolBoat) findIf { alive _x } >= 0} && {!isNull _patrolGroup} && {(_patrolGroup getVariable ["ALiVE_seaPatrolWatch", scriptNull]) isEqualTo _thisScript} } do {
    private _pos = getPosWorld _patrolBoat;
    [_pos] call _fnc_noteSailed;
    _still = if (_lastSeen isNotEqualTo [] && {(_pos distance2D _lastSeen) < 2}) then { _still + 5 } else { 0 };
    _lastSeen = _pos;
    if ((_pos distance2D (_around select 0)) > 20) then { _around = [_pos, time] };
    if (_quietAt isNotEqualTo [] && {(_pos distance2D _quietAt) > 150}) then { _quietAt = [] };
    if (_quietAt isEqualTo [] && {_still >= 10 || {time - (_around select 1) > 60}} && {time > _nextHelp} && {call _fnc_shouldSail}) then {
        if (_helpedAt isEqualTo [] || {(_pos distance2D _helpedAt) > 150}) then { _helpedAt = _pos; _helps = 0 };
        // no push was given while the boat was held, so it doesn't count as one
        if !(_patrolBoat getVariable ["ALiVE_seaPatrolHeld", false]) then { _helps = _helps + 1 };
        // helped here several times already: it turns back, or stays where it is, which looks better than going to and
        // fro. While the rest of its patrol is still being planned it waits for that.
        if (_helps > 3) then {
            _helpedAt = [];
            if (([_profile, "pendingWaypointPaths", []] call ALiVE_fnc_hashGet) isEqualTo []) then {
                if !(call _fnc_turnBack) then { _quietAt = _pos };
            };
        };
        if (_quietAt isEqualTo []) then { ["unstick", _patrolBoat] remoteExec ["ALiVE_fnc_seaPatrol", _patrolBoat] };
        _still = 0;
        _lastSeen = [];
        _around = [_pos, time];
        _nextHelp = time + 20;
    };
    sleep 5;
};
