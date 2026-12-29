#include "\x\alive\addons\mil_placement_custom\script_component.hpp"
SCRIPT(CMPFindBuildings);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_CMPFindBuildings

Description:
Finds the buildings of a custom military objective that serve one use: HQ, supplies or parked vehicles.
A building counts when its model is on the terrain's own list for that use. A building the mission maker placed
also counts when its model is known for that use from another map (data\militaryBuildings.sqf, #1388).
The map's own buildings are always judged by the terrain's list alone, and names are never guessed at.

Parameters:
Array - The buildings to look through
Array - The terrain's list for this use
String - The use: "HQ", "supply" or "parking"
Boolean - Take the placed buildings found: where objectives overlap, only the first to ask gets each of them for this use.
    Buildings on the terrain's list are never taken (default false)

Returns:
Array - The buildings, in the order given

Examples:
(begin example)
_buildings = [_nodes, ALIVE_militarySupplyBuildingTypes, "supply", true] call ALIVE_fnc_CMPFindBuildings;
(end)

See Also:
- <ALIVE_fnc_findBuildingsInClusterNodes>

Author:
Jman
---------------------------------------------------------------------------- */

params [
    ["_nodes", [], [[]]],
    ["_types", [], [[]]],
    ["_use", "", [""]],
    ["_take", false, [false]]
];

private _listed = [_nodes, _types] call ALIVE_fnc_findBuildingsInClusterNodes;

// use -> the models known for it
if (isNil "ALIVE_militaryBuildingModels") then {
    private _models = createHashMap;
    private _lists = call compile preprocessFileLineNumbers "\x\alive\addons\mil_placement_custom\data\militaryBuildings.sqf";
    {
        private _set = createHashMap;
        { _set set [_x, true] } forEach (_lists select _forEachIndex);
        _models set [_x, _set];
    } forEach ["HQ", "supply", "parking"];
    ALIVE_militaryBuildingModels = _models;
};
private _known = ALIVE_militaryBuildingModels getOrDefault [_use, createHashMap];

private _mark = format ["ALiVE_CMP_used%1", _use];

private _found = [];
// in one step, so that two objectives starting together can't both take a building
isNil {
_found = _nodes select {
    _x in _listed || {
        // 1 and 2 are the terrain's own objects
        !(getObjectType _x in [0, 1, 2]) && {alive _x} && {
            private _model = toLower ((getModelInfo _x) param [1, ""]);
            if (_model select [0, 1] == "\") then { _model = _model select [1] };
            _model in _known && {!_take || {isNil {_x getVariable _mark}}} && {
                if (_take) then { _x setVariable [_mark, true] };
                true
            }
        }
    }
};
};

_found
