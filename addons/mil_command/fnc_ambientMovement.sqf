#include "\x\alive\addons\mil_command\script_component.hpp"
SCRIPT(ambientMovement);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_ambientMovement

Description:
Ambient movement command for active profiles

Parameters:
Profile - profile
Args - radius, or [radius, behaviour, unused, limits]. Limits, from a Military Placement module, is
       [vehicle patrol radius (0 for the usual one), [[markers to stay inside], [markers to stay out of]]]

Returns:

Examples:
(begin example)
[_profile, "setActiveCommand", ["ALIVE_fnc_ambientMovement","spawn",200]] call ALIVE_fnc_profileEntity;
(end)

See Also:

Author:
Highhead
Jman
---------------------------------------------------------------------------- */

params ["_profile","_params"];

if (isnil "_profile") exitWith {
    ["ALIVE_fnc_ambientMovement retrieved a an empty nil-profile from %1!",_fnc_scriptNameParent] call ALiVE_fnc_Dump;
};

// Get profile data 
if (isnil "_profile") exitWith {};
private _pos = [_profile,"position"] call ALiVE_fnc_HashGet;
private _waypoints = [_profile,"waypoints",[]] call ALiVE_fnc_HashGet;
private _vehiclesInCommandOf = [_profile,"vehiclesInCommandOf",[]] call ALIVE_fnc_HashGet;
private _profileID = [_profile,"profileID"] call ALiVE_fnc_HashGet;
private _group = [_profile,"group"] call ALiVE_fnc_HashGet;

// Handle inputs types
private ["_radius","_behaviour"];
private _limits = [];

switch (typename _params) do {
    case "ARRAY" : {
        _radius = _params select 0;
        _behaviour = _params select 1;
        _limits = _params param [3, [], [[]]];
    };
    default {
        _radius = _params;
        _behaviour = "SAFE";
    };
};

// defaults
private _debug = false;
private _roads = false;
private _parkedAir = false;
private _useLocations = false;
private _locations = [];
private _vehicleObjectType = "none";

if (_debug) then {
 ["ALIVE_fnc_ambientMovement - _radius: %1", _radius] call ALiVE_fnc_Dump;
};

// change radius and primary waypoints if not an infantry group
if (count _vehiclesInCommandOf > 0) then {
    {
        private _vehicleProfile = [ALIVE_profileHandler, "getProfile", _x] call ALIVE_fnc_profileHandler;

        if !(isnil "_vehicleProfile") then {
            _vehicleObjectType = _vehicleProfile select 2 select 6; //[_profile,"objectType"] call ALIVE_fnc_hashGet;

            switch (_vehicleObjectType) do {
                // A truck moves as a car does: it read as one until trucks were told apart.
                case ("Car");
                case ("Truck") : {
                    _radius = 800;
                    _useLocations = true;
                    _roads = true;
                };
                case ("Tank") : {
                    _radius = 1000;
                    _useLocations = true;
                    _roads = true;
                };
                case ("Helicopter") : {
                    if (_pos select 2 < 5) then {
                        _parkedAir = true;
                    } else {
                        _radius = 1500;
                    };
                };
                case ("Plane") : {
                    if (_pos select 2 < 5) then {
                        _parkedAir = true;
                    } else {
                        _radius = 2000;
                    };
                };
                case ("Ship") : {
                    _radius = 800;
                };
            };
        };
    } forEach _vehiclesInCommandOf;
};

// A Military Placement module can set how far its vehicle patrols drive, and keep every patrol point
// inside its TAOR and out of its blacklist (WoodenPlankGames, 30 Oct)
_limits params [["_vehicleRadius", 0, [0]], ["_areas", [], [[]]]];
_areas params [["_inside", [], [[]]], ["_outside", [], [[]]]];
if (_vehicleRadius > 0 && {!_parkedAir} && {_vehicleObjectType in ["Car", "Truck", "Tank", "Ship", "Helicopter", "Plane"]}) then {
    _radius = _vehicleRadius;
};
private _inAreas = {
    params ["_p"];
    (_inside isEqualTo [] || {(_inside findIf { _p inArea _x }) > -1}) && {(_outside findIf { _p inArea _x }) == -1}
};

if (_debug) then {
    ["ALIVE_fnc_ambientMovement prepared data for %1: _group: %7, _radius %2 | _useLocations %3 | _parkedAir %4 | _roads %5 | _vehicleObjectType %6",
        _profileID,
        _radius,
        _useLocations,
        _parkedAir,
        _roads,
        _vehicleObjectType,
        _group
    ] call ALiVE_fnc_Dump;
};

//if static, and not already waiting on the pathfinder for a route (with pathfinding on, the legs
//only appear in the waypoints once their routes come back)
if (count _waypoints == 0 && {!_parkedAir} && {([_profile,"pendingWaypointPaths",[]] call ALiVE_fnc_HashGet) isEqualTo []}) then {
    
    //get locations in case
    if (_useLocations) then {
        _locations = (nearestLocations [_pos, ["NameCity","NameVillage","NameLocal"], _radius]) select { [locationPosition _x] call _inAreas };
    };

    //defaults
    private _startPos = _pos;
    private _speed = "LIMITED";
    private _formation = "COLUMN";
    private _routePositions = [];
    private _minimumWaypointSeparation = (10 min ((_radius max 0) * 0.1)) max 3;

    // Generate distinct patrol nodes before adding the CYCLE return. A bounded
    // retry avoids duplicate/near-duplicate nodes from random, road, shoreline,
    // or location snapping without risking an unbounded scheduler loop.
    for "_i" from 0 to 3 do {
        private _accepted = false;
        private _candidate = [];
        private _attempt = 0;
        // a point turned down only because a leg crosses a river or lake, kept in case no other point is found
        private _overRiver = [];

        while {_attempt < 20 && {!_accepted}} do {
            _attempt = _attempt + 1;

            if (count _locations > 0) then {
                private _location = selectRandom _locations;
                _locations deleteAt (_locations find _location);
                _candidate = position _location;

                if (_debug) then {
                    ["ALIVE_fnc_ambientMovement selected the location %1 at %2 as waypoint-index %3 for profileID %4!",_location,_candidate,_i,_profileID] call ALiVE_fnc_Dump;
                };
            } else {
                _candidate = [_startPos,_radius] call CBA_fnc_RandPos;

                if (_vehicleObjectType == "Ship") then {
                    // #943 - boats keep their ambient waypoints ON water. The land
                    // relocation below hands a spawned boat shoreline waypoints its
                    // engine AI can never reach, halting it against the beach.
                    if !(surfaceIsWater _candidate) then {
                        _candidate = [_candidate] call ALiVE_fnc_getClosestSea;
                    };
                    if !(surfaceIsWater _candidate) then {_candidate = _startPos};
                } else {
                    if (surfaceIsWater _candidate) then {
                        _candidate = [_candidate] call ALiVE_fnc_getClosestLand;
                    };
                };

                if (_debug) then {
                    ["ALIVE_fnc_ambientMovement didn't find have locations available on waypoint-index %2 for profileID %3! Selecting random position %1!",_candidate,_i,_profileID] call ALiVE_fnc_Dump;
                };
            };

            if (_roads) then {
                private _roadsArray = _candidate nearRoads 200;

                if (count _roadsArray > 0) then {
                    _candidate = getPosATL (selectRandom _roadsArray);

                    if (_debug) then {
                        ["ALIVE_fnc_ambientMovement selected a road at %1 as waypoint-index %2 for profileID %3!",_candidate,_i,_profileID] call ALiVE_fnc_Dump;
                    };
                } else {
                    // Keep motorized, mechanized, and armored groups on a road or
                    // reject this candidate and retry from another random position.
                    _candidate = _startPos;

                    if (_debug) then {
                        ["ALIVE_fnc_ambientMovement has no roads on waypoint-index %2 for profileID %3! Rejecting candidate at startposition %1!",_candidate,_i,_profileID] call ALiVE_fnc_Dump;
                    };
                };
            };

            // A virtual group moves in a straight line, so a patrol point across a bay sent tanks and foot groups
            // over the open sea (Jman 4 Nov, Pyrgos bay). Neither the leg to the point nor the leg from it back to
            // the start may cross the sea; boats and aircraft are left alone
            private _wetLeg = {
                // a group already out on the water still needs a way back to land
                if (_vehicleObjectType in ["Ship", "Helicopter", "Plane"] || {surfaceIsWater _startPos}) exitWith {false};
                private _from = if (_routePositions isEqualTo []) then {_startPos} else {_routePositions select (count _routePositions - 1)};
                if (([_from, _candidate] call ALiVE_fnc_crossesSea) || {[_candidate, _startPos] call ALiVE_fnc_crossesSea}) exitWith {true};
                _riverLeg = true;
                // With pathfinding on, a leg over a river or lake also stays on its own bank (#1252, Kujari). A point
                // on the far bank was sent through the pathfinder, which went the long way round to a crossing: one
                // 750 m leg came back as 113 points and took the group some 15 km round, so a patrol held 70 waypoints
                // or more, and the leg from it no longer went straight, so the whole patrol lost its direct legs
                (!isNil "ALiVE_profileSystem") && {[ALiVE_profileSystem,"pathfinding",false] call ALiVE_fnc_hashGet}
                    && {([[_from, _candidate], [_candidate, _startPos]] findIf {
                        _x params ["_a", "_b"];
                        _a = [_a select 0, _a select 1, 0];
                        _b = [_b select 0, _b select 1, 0];
                        private _steps = ceil ((_a distance2D _b) / 40) max 2;
                        private _wet = false;
                        for "_s" from 1 to (_steps - 1) do {
                            if (surfaceIsWater (_a vectorAdd ((_b vectorDiff _a) vectorMultiply (_s / _steps)))) exitWith {_wet = true};
                        };
                        _wet
                    }) >= 0}
            };
            private _riverLeg = false;
            if (count _candidate >= 2 && {[_candidate] call _inAreas}) then {
                private _tooClose = (_candidate distance2D _startPos) < _minimumWaypointSeparation;
                if (!_tooClose) then {
                    _tooClose = (_routePositions findIf {(_candidate distance2D _x) < _minimumWaypointSeparation}) >= 0;
                };
                if (!_tooClose) then {
                    if !(call _wetLeg) then {
                        _accepted = true;
                        _routePositions pushBack _candidate;
                    } else {
                        if (_riverLeg && {_overRiver isEqualTo []}) then {_overRiver = _candidate};
                    };
                };
            };
        };
        // A patrol on a river bend or a small island, with every point found across the water, still patrols:
        // it takes the first of those points, as before, rather than having no patrol at all
        if (!_accepted && {_overRiver isNotEqualTo []}) then {_routePositions pushBack _overRiver};
    };

    if !(_routePositions isEqualTo []) then {
        _routePositions pushBack _startPos;
        private _routeCount = count _routePositions;

        // A group on foot walks a short wander straight, point to point. Sent through the
        // pathfinder, each leg came back as a waypoint per grid node, so 5 points became up
        // to 22 waypoints criss-crossing the ground. A leg that crosses water, checked every
        // 40 m, still goes to the pathfinder. A car, truck or tank patrol does the same: its
        // points are already on roads and its driver finds the road between them, where the
        // grid nodes had it zig-zag over a small area (#1194).
        private _direct = (([_profile,"type",""] call ALiVE_fnc_HashGet) == "entity")
            && {(_vehiclesInCommandOf isEqualTo [] && {_radius <= 500}) || {_vehicleObjectType in ["Car","Truck","Tank"] && {_radius <= 1000}}}
            && {!isNil "ALiVE_profileSystem"} && {[ALiVE_profileSystem,"pathfinding",false] call ALiVE_fnc_hashGet};
        if (_direct) then {
            {
                private _from = _routePositions select (if (_forEachIndex == 0) then {_routeCount - 1} else {_forEachIndex - 1});
                _from = [_from select 0, _from select 1, 0];
                private _to = [_x select 0, _x select 1, 0];
                private _steps = ceil ((_from distance2D _to) / 40) max 2;
                for "_s" from 1 to (_steps - 1) do {
                    if (surfaceIsWater (_from vectorAdd ((_to vectorDiff _from) vectorMultiply (_s / _steps)))) exitWith {_direct = false};
                };
                if (!_direct) exitWith {};
            } forEach _routePositions;
        };

        // A short wander, such as the ten metres a roadblock guard is given round their post, pauses at each
        // point. Without it the points a few metres apart were reached in seconds and the group was handed a
        // new waypoint every eight seconds or so, which players saw as a guard group that never settled.
        private _pause = if (_radius <= 50) then {[30,60,90]} else {[]};
        {
            private _previousIndex = if (_forEachIndex == 0) then {_routeCount - 1} else {_forEachIndex - 1};
            private _nextIndex = if (_forEachIndex == (_routeCount - 1)) then {0} else {_forEachIndex + 1};
            private _shortestLeg = ((_x distance2D (_routePositions select _previousIndex)) min (_x distance2D (_routePositions select _nextIndex)));
            // Adjacent radii total at most 90% of their leg, leaving a gap that
            // prevents a CYCLE route from completing two waypoints at once.
            private _completionRadius = 50 min (_shortestLeg * 0.45);
            private _type = if (_forEachIndex == (_routeCount - 1)) then {"CYCLE"} else {"MOVE"};
            private _profileWaypoint = [_x,20,_type,_speed,_completionRadius,_pause,_formation,"NO CHANGE",_behaviour] call ALIVE_fnc_createProfileWaypoint;
            [_profileWaypoint,"statements",["true","_disableSimulation = true;"]] call ALIVE_fnc_hashSet;
            if (_direct) then {
                // A ready job is placed as it stands, without asking the pathfinder for a route.
                [{
                    params ["_profile","_profileWaypoint"];
                    [_profile,"releaseGarrisonHold"] call ALIVE_fnc_profileEntity;
                    [_profile,"addPendingWaypoint",["addWaypoint",_profileWaypoint,true]] call ALIVE_fnc_profileEntity;
                }, [_profile,_profileWaypoint]] call CBA_fnc_directCall;
            } else {
                [_profile,"addWaypoint",_profileWaypoint] call ALIVE_fnc_profileEntity;
            };
        } forEach _routePositions;
    };
};

// A car, truck or tank patrol whose vehicles the game's own driving stopped short of a patrol point stood there for
// good: the lead's planner went on "planning" at a standstill, or the lead drove on and the vehicles behind it never
// moved again, and ALiVE gave them nothing more (#1252, Kujari). This script runs while the group is spawned and is
// ended when it despawns. Every 30 s it looks at the vehicles; after 90 s with the lead still short of its waypoint
// the group is sent on to the next one, and a vehicle left behind is told to drive to the lead and then follow it.
// Orders only, nothing is moved. A group in combat, one whose behaviour has changed from its patrol's, one that knows
// of an enemy within a kilometre, or one with men on foot has stopped for a reason and is left alone.
if (_vehicleObjectType in ["Car", "Truck", "Tank"]) then {
    private _still = createHashMap;
    private _catchingUp = [];
    while {true} do {
        sleep 30;
        private _g = _profile select 2 select 13;
        if (!(_g isEqualType grpNull) || {isNull _g} || {(units _g) findIf { alive _x } < 0}) exitWith {};
        private _leader = leader _g;
        private _lv = vehicle _leader;
        private _vehicles = [];
        { if (alive _x && {vehicle _x != _x}) then { _vehicles pushBackUnique vehicle _x } } forEach units _g;
        if (
            _lv == _leader
            || {(units _g) findIf { alive _x && {vehicle _x == _x} } >= 0}
            || {behaviour _leader == "COMBAT"}
            || {behaviour _leader != _behaviour}
            || {!isNull (_leader findNearestEnemy _leader) && {((_leader findNearestEnemy _leader) distance2D _leader) < 1000}}
        ) then {
            _still = createHashMap;
            _catchingUp = [];
        } else {
            {
                private _k = netId _x;
                private _was = _still getOrDefault [_k, [getPosATL _x, 0]];
                _still set [_k, [getPosATL _x, if (((_was select 0) distance2D _x) < 10) then { (_was select 1) + 30 } else { 0 }]];
            } forEach _vehicles;

            private _wps = waypoints _g;
            private _cw = currentWaypoint _g;
            if (_cw < count _wps && {((_still getOrDefault [netId _lv, [[], 0]]) select 1) >= 90}
                && {(_lv distance2D (waypointPosition [_g, _cw])) > ((waypointCompletionRadius [_g, _cw]) max 30)}) then {
                private _next = (_cw + 1) % (count _wps);
                // waypoint 0 is where the group was put down, not a patrol point
                if (_next == 0 && {count _wps > 1}) then { _next = 1 };
                [_g, [_g, _next]] remoteExecCall ["setCurrentWaypoint", _leader];
                _still set [netId _lv, [getPosATL _lv, 0]];
                ["ALiVE ambient patrol %1 (%2): its lead vehicle stood still for 90 s, %3 m short of waypoint %4, so it was sent on to waypoint %5",
                    _profileID, groupId _g, round (_lv distance2D (waypointPosition [_g, _cw])), _cw, _next] call ALiVE_fnc_dump;
            };

            {
                private _d = driver _x;
                if (_x != _lv && {!isNull _d} && {alive _d}) then {
                    private _gap = _x distance2D _lv;
                    if (_x in _catchingUp) then {
                        // close enough to drive in the column again
                        if (_gap < 150) then {
                            [_d, _leader] remoteExecCall ["doFollow", _d];
                            _catchingUp deleteAt (_catchingUp find _x);
                        } else {
                            if (((_still getOrDefault [netId _x, [[], 0]]) select 1) >= 90) then {
                                [_d, getPosATL _lv] remoteExecCall ["doMove", _d];
                                _still set [netId _x, [getPosATL _x, 0]];
                            };
                        };
                    } else {
                        if (_gap > 150 && {((_still getOrDefault [netId _x, [[], 0]]) select 1) >= 90}) then {
                            [_d, getPosATL _lv] remoteExecCall ["doMove", _d];
                            _catchingUp pushBack _x;
                            _still set [netId _x, [getPosATL _x, 0]];
                            ["ALiVE ambient patrol %1 (%2): a %3 stood still for 90 s, %4 m behind its lead, so it was told to drive to the lead",
                                _profileID, groupId _g, typeOf _x, round _gap] call ALiVE_fnc_dump;
                        };
                    };
                };
            } forEach _vehicles;
        };
    };
};
