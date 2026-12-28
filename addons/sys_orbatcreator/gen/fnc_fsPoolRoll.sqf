#include "\x\alive\addons\sys_orbatcreator\script_component.hpp"
SCRIPT(fsPoolRoll);

/* ----------------------------------------------------------------------------
Function: ALiVE_fnc_fsPoolRoll

Description:
A loadout with one weighted random pick from each gear pool put in its slot:
the studio's Roll and the exported runtime do the same (rt\fn_applyLoadout.sqf
holds a copy of this code, as the faction mod ships without ALiVE; keep the two
alike. The copy also remembers the picks, for a man who changes machine).

    - weapons (slots 0 primary, 1 handgun, 2 launcher): the picked loadout entry
      replaces the old one, and every spare magazine of the old weapon (in the
      uniform, vest or backpack) becomes the same number of the new weapon's
      magazine. A man with no old weapon gets two spare magazines;
    - uniform, vest, backpack (3 to 5): the container changes, what is in it stays;
    - headgear, facewear (6, 7): the class;
    - "Nothing" (an empty entry: [] for a weapon, "" for the rest): the slot is
      left empty. The spare magazines of a handgun or launcher go too, except those
      a weapon he still has can use, and so does all that is in a vest or backpack.
      The primary weapon and the uniform are never left empty.

Parameters:
    _loadout - ARRAY - a getUnitLoadout array
    _pools   - ARRAY - [slot, items, weights] for each pool

Returns:
    ARRAY - the new loadout

Examples:
    (begin example)
    _body setUnitLoadout ([getUnitLoadout _body, [[6, ["H_HelmetB", "H_Cap_red"], [3, 1]]]] call ALiVE_fnc_fsPoolRoll);
    (end)

See Also:
    ALiVE_fnc_fsDataPool, ALiVE_fnc_fsStudioPools

Author:
    Jman
---------------------------------------------------------------------------- */

params [["_loadout", [], [[]]], ["_pools", [], [[]]]];

if (count _loadout != 10) exitWith { _loadout };
private _out = +_loadout;
// clothing first, then the rifle, handgun and launcher, so the order the pools were ticked in makes no difference:
// spare magazines never go into a vest that is about to be taken away
private _ordered = [];
{ private _s = _x; _ordered append (_pools select { (_x param [0, -1]) isEqualTo _s }) } forEach [3, 4, 5, 0, 1, 2, 6, 7];
{
    _x params [["_slot", -1], ["_items", []], ["_weights", []]];
    if (count _items > 0 && {count _items == count _weights}) then {
        private _pick = _items selectRandomWeighted _weights;
        private _at = [0, 2, 1, 3, 4, 5, 6, 7] param [_slot, -1];
        switch (true) do {
            case (_slot in [0, 1, 2] && {_pick isEqualType []} && {count _pick > 0}): {
                private _old = _out select _at;
                _out set [_at, +_pick];
                private _oldMags = if (_old isEqualType [] && {count _old > 0}) then { ([_old select 0] call BIS_fnc_compatibleMagazines) apply { toLower _x } } else { [] };
                private _newMags = ([_pick select 0] call BIS_fnc_compatibleMagazines) apply { toLower _x };
                private _mag = (_pick param [4, []]) param [0, ""];
                if (_mag isEqualTo "") then { _mag = ([_pick select 0] call BIS_fnc_compatibleMagazines) param [0, ""] };
                if !(_mag isEqualTo "") then {
                    private _ammo = getNumber (configFile >> "CfgMagazines" >> _mag >> "count");
                    private _swapped = 0;
                    {
                        private _box = _out select _x;
                        if (_box isEqualType [] && {count _box > 1}) then {
                            {
                                private _what = _x select 0;
                                if (_what isEqualType "" && {(toLower _what) in _oldMags} && {!((toLower _what) in _newMags)}) then {
                                    (_box select 1) set [_forEachIndex, [_mag, _x param [1, 1], _ammo]];
                                    _swapped = _swapped + 1;
                                };
                            } forEach (_box select 1);
                        };
                    } forEach [3, 4, 5];
                    if (_swapped == 0 && {_oldMags isEqualTo []}) then {
                        private _box = [4, 3, 5] findIf { private _b = _out select _x; _b isEqualType [] && {count _b > 1} };
                        if (_box >= 0) then { ((_out select ([4, 3, 5] select _box)) select 1) pushBack [_mag, 2, _ammo] };
                    };
                };
            };
            // "Nothing": the slot is left empty, and the spare magazines of the weapon go too, unless a weapon he keeps takes them
            case (_slot in [1, 2] && {_pick isEqualTo []}): {
                private _old = _out select _at;
                _out set [_at, []];
                if (_old isEqualType [] && {count _old > 0}) then {
                    private _gone = ([_old select 0] call BIS_fnc_compatibleMagazines) apply { toLower _x };
                    {
                        if (_x isEqualType [] && {count _x > 0}) then { _gone = _gone - (([_x select 0] call BIS_fnc_compatibleMagazines) apply { toLower _x }) };
                    } forEach (_out select [0, 3]);
                    {
                        private _box = _out select _x;
                        if (_box isEqualType [] && {count _box > 1}) then {
                            _box set [1, (_box select 1) select { !((_x select 0) isEqualType "") || {!((toLower (_x select 0)) in _gone)} }];
                        };
                    } forEach [3, 4, 5];
                };
            };
            // "Nothing" for a vest or backpack: what was in it goes too
            case (_slot in [4, 5] && {_pick isEqualTo ""}): { _out set [_at, []] };
            case (_slot in [3, 4, 5] && {_pick isEqualType ""} && {!(_pick isEqualTo "")}): {
                private _old = _out select _at;
                _out set [_at, [_pick, if (_old isEqualType [] && {count _old > 1}) then { +(_old select 1) } else { [] }]];
            };
            case (_slot in [6, 7] && {_pick isEqualType ""}): { _out set [_at, _pick] };
            default {};
        };
    };
} forEach _ordered;
_out
