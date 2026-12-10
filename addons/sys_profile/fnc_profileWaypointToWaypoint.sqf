#include "\x\alive\addons\sys_profile\script_component.hpp"
SCRIPT(profileWaypointToWaypoint);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_profileWaypointToWaypoint

Description:
Takes a profile waypoint and creates a real waypoint

Parameters:
Hash - profile waypoint
Group - The group
Bool - make it the group's current waypoint (default false)
Number - where to put it in the group's waypoints, -1 for the end (default -1)

Returns:
A waypoint

Examples:
(begin example)
_result = [_profileWaypoint, _group] call ALIVE_fnc_profileWaypointToWaypoint;
(end)

See Also:


Author:
ARJay
Jman
---------------------------------------------------------------------------- */

params ["_profileWaypoint","_group",["_setCurrent", false],["_index", -1]];

if (isnil "_profileWaypoint" || {!(_profileWaypoint isequaltype [])}) exitwith {
    ["- ALiVE_fnc_ProfileWaypointToWaypoint retrieved wrong input: %1!",_this] call ALiVE_fnc_dump;
};

([_profileWaypoint,["position","radius","type","speed","completionRadius","timeout","formation","combatMode","behaviour","description","attachVehicle","statements","name"]] call ALiVE_fnc_hashGetMany) params [
    "_position",
    "_radius",
    "_type",
    "_speed",
    "_completionRadius",
    "_timeout",
    "_formation",
    "_combatMode",
    "_behaviour",
    "_description",
    "_attachVehicle",
    "_waypointStatements",
    "_waypointName"
];

// If the leader is in a land vehicle, snap waypoints to nearest road within 200m - do not do this if pathfinding enabled
// A waypoint with no position of its own, or one at the map's 0,0 corner, sent spawned groups driving
// to the bottom-left corner of the map, seen in Zeus as lines from a town to 0,0 (#1215). It is left out,
// and logged with what it was so where it came from can be found.
if (!(_position isEqualType []) || {count _position < 2} || {!((_position select 0) isEqualType 0)} || {!((_position select 1) isEqualType 0)} || {([_position select 0, _position select 1] distance2D [0,0]) < 50}) exitWith {
    ["ALiVE waypoint at the map corner left out for group %1 (%2 at %3): type %4, name '%5', position %6, description '%7'",
        _group, groupId _group, mapGridPosition leader _group, _type, _waypointName, _position, _description] call ALiVE_fnc_dump;
};

private _assignedVehicle = assignedVehicle leader _group;
if (!isNull _assignedVehicle && {_assignedVehicle isKindOf "LandVehicle"}) then {
    if !([MOD(profileSystem),"pathfinding"] call ALiVE_fnc_hashGet) then {
        private _road = [_position, 200] call BIS_fnc_nearestRoad;
        if !(isNull _road) then {
            _position = (getPos _road) select [0, 2];
        };
    };
    _radius = 0;
};

// Negative radius uses ASL and prevents the engine from moving a validated
// naval point onto a bank. Zero radius still permits placement adjustment.
private _navalRoute = _waypointName == "pathfound:naval";
if (_navalRoute) then {
    _position = +_position;
    _position set [2, missionNamespace getVariable ["ALiVE_pathfinding_seaLevel",0]];
    _radius = -1;
} else {
    _position set [2,0];
};

// an index puts it there instead of at the end: a waypoint inserted ahead of a live group's route
private _waypoint = if (_index >= 0) then { _group addWaypoint [_position, _radius, _index] } else { _group addWaypoint [_position, _radius] };
_waypoint setWaypointDescription _description;
_waypoint setWaypointType _type;
_waypoint setWaypointFormation _formation;
_waypoint setWaypointBehaviour _behaviour;
_waypoint setWaypointCombatMode _combatMode;
_waypoint setWaypointSpeed _speed;
_waypoint setWaypointName _waypointName;

if (_completionRadius >= 0) then {
    _waypoint setWaypointCompletionRadius _completionRadius;
};

if ((count _timeout) == 3) then {
    _waypoint setWaypointTimeout _timeout;
};

if !(_attachVehicle == "") then {
    _waypoint waypointAttachVehicle _attachVehicle;
};

if (_waypointStatements isEqualType []) then {
    _waypoint setWaypointStatements _waypointStatements;
};

if (_setCurrent) then {
    _group setCurrentWaypoint _waypoint;
};

//["p wp to wp"] call ALIVE_fnc_dump;
//_profileWaypoint call ALIVE_fnc_inspectHash;

_waypoint
