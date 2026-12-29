#include "\x\alive\addons\amb_civ_placement\script_component.hpp"
SCRIPT(AMBCPFindHomes);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_AMBCPFindHomes

Description:
Finds the civilian homes among a town's buildings. In a normal town only the terrain's own list of homes counts.
In a custom civilian objective, houses the mission maker placed from another map or mod count as homes too (#1385).

A placed house counts when its model is a known home (data\civilianHouses.sqf) and it has a position inside. A model
that file doesn't know can still count by its file name, with at least two positions inside.
The map's own buildings are always judged by the terrain's list alone.

Parameters:
Array - The buildings to look through
Array - The terrain's list of civilian homes
Boolean - The buildings belong to a custom civilian objective

Returns:
Array - The homes, in the order given

Examples:
(begin example)
_homes = [_nodes, ALIVE_civilianPopulationBuildingTypes, true] call ALIVE_fnc_AMBCPFindHomes;
(end)

See Also:
- <ALIVE_fnc_findBuildingsInClusterNodes>

Author:
Jman
---------------------------------------------------------------------------- */

params [
    ["_nodes", [], [[]]],
    ["_types", [], [[]]],
    ["_custom", false, [false]]
];

private _homes = [_nodes, _types] call ALIVE_fnc_findBuildingsInClusterNodes;
if (!_custom) exitWith { _homes };

// model file -> true for a known home, false for a known building that only sounds like one
if (isNil "ALIVE_civilianHouseModels") then {
    private _models = createHashMap;
    (call compile preprocessFileLineNumbers "\x\alive\addons\amb_civ_placement\data\civilianHouses.sqf") params [["_known", []], ["_other", []]];
    { _models set [_x, true] } forEach _known;
    { _models set [_x, false] } forEach _other;
    ALIVE_civilianHouseModels = _models;
};

private _fnc_soundsLikeHome = {
    params ["_model"];
    private _path = _model select [0, (count _model) - 4];
    private _parts = _path splitString "\";
    private _file = _parts param [((count _parts) - 1) max 0, ""];
    // the words of a path: everything that isn't a letter parts them
    private _fnc_words = {
        (toString ((toArray _this) apply { if (_x >= 97 && {_x <= 122}) then { _x } else { 32 } })) splitString " "
    };
    private _words = _file call _fnc_words;
    private _yes = (["house", "slum", "shop", "villa", "cottage", "apartment", "hotel", "church", "chapel", "mosque", "school", "market", "residential", "casa"] findIf { _file find _x > -1 }) > -1
        || {(_words findIf { _x in ["dom", "domek", "haus", "hus"] }) > -1}
        || {(_words findIf { private _word = _x; (["hut", "cabin", "cabins", "store", "home", "huts", "stores", "homes"] findIf { (count _word) >= (count _x) && {(_word select [(count _word) - (count _x)]) == _x} }) > -1 }) > -1};
    _yes
        && {(["ruin", "wreck", "damag", "destroy", "wall", "garage", "warehouse", "storehouse", "lighthouse", "guardhouse", "greenhouse", "powerhouse", "pumphouse", "doghouse", "outhouse", "workshop", "barrack", "bunker", "tower", "shed", "stair", "roof", "billboard", "ammo", "shoothouse", "killhouse"]
            findIf { _file find _x > -1 }) < 0}
        // whole words, so that "family" or "mill" is not taken for "mil"
        && {((_path call _fnc_words) findIf { _x in ["mil", "military", "army", "cargo", "dam"] }) < 0}
};

_nodes select {
    _x in _homes || {
        // 1 and 2 are the terrain's own objects
        !(getObjectType _x in [0, 1, 2]) && {alive _x} && {
            private _model = toLower ((getModelInfo _x) param [1, ""]);
            if (_model select [0, 1] == "\") then { _model = _model select [1] };
            private _inside = count (_x buildingPos -1);
            private _known = ALIVE_civilianHouseModels get _model;
            if (isNil "_known") then {
                _inside >= 2 && {_model select [((count _model) - 4) max 0] == ".p3d"} && {[_model] call _fnc_soundsLikeHome}
            } else {
                _known && {_inside >= 1}
            }
        }
    }
}
