#include "\x\alive\addons\fnc_strategic\script_component.hpp"
SCRIPT(findBuildingsInClusterNodes);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_findBuildingsInClusterNodes

Description:
Search a clusters nodes for a set of building names

Parameters:
Array - A list of building names

Returns:
Array - List of buildings

Examples:
(begin example)
// search cluster nodes for buildings types
_center = [_nodes, _types] call ALIVE_fnc_findBuildingsInClusterNodes;
(end)

See Also:

Author:
ARJay
Jman
---------------------------------------------------------------------------- */

params [
    ["_nodes", [], [[]]],
    ["_types", [], [[]]]
];

// The engine's own string search, stopping at the first type that matches, and each model looked up
// once a call. CBA_fnc_find for every type of every node made this the slowest part of Civilian
// Placement's start-up with Ambient Vehicles on: it is called a node at a time for every town. The
// result is the same: the nodes whose model path contains one of the types, in the order given.
private _byModel = createHashMap;
private _buildings = [];

{
    private _model = toLower getText (configFile >> "CfgVehicles" >> typeOf _x >> "model");
    // Some mods leave ".p3d" off in their config (OPTRE does for most of its buildings), the lists always have it
    if (_model != "" && {(_model select [((count _model) - 4) max 0]) != ".p3d"}) then { _model = _model + ".p3d" };
    private _isBuilding = _byModel getOrDefault [_model, -1];
    if (_isBuilding isEqualTo -1) then {
        _isBuilding = (_types findIf { _x isEqualType "" && {_model find _x > -1} }) > -1;
        _byModel set [_model, _isBuilding];
    };
    if (_isBuilding) then {
        _buildings pushBack _x;
    };
} forEach _nodes;

_buildings
