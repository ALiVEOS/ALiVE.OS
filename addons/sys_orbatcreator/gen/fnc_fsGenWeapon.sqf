#include "\x\alive\addons\sys_orbatcreator\script_component.hpp"
SCRIPT(fsGenWeapon);

/* ----------------------------------------------------------------------------
Function: ALiVE_fnc_fsGenWeapon

Description:
The weapon class a soldier's class names in weapons[], so that Eden, Zeus and
Edit Loadout show his weapon with its attachments (#1384). weapons[] can only
name a class, and the game reads attachments from the class's LinkedItems.

    - no attachments, or exactly the ones the weapon has built in: the weapon
      itself, as before;
    - the mod has a class of this weapon with exactly these attachments (RHS's
      rhs_weap_pkp_1p78): that one;
    - else a class of the faction's own, <TAG>_w_<weapon>_<hash>. The name comes
      from the weapon and its attachments, never from a number, so a class saved
      in a mission never comes to mean another weapon after the next export;
    - an attachment that is not loaded, or fits no free slot of the weapon: the
      weapon itself, and what stood in the way.

Parameters:
    _tag    - STRING - the faction's tag
    _weapon - ARRAY - a weapon of a getUnitLoadout array
              [class, muzzle, pointer, optic, magazine, magazine, bipod]
    _ready  - HASHMAP - (optional) the mods' own classes, filled on first use;
              give the same one for a whole export

Returns:
    ARRAY - [class to name, own row, problem]
        own row - [] or [class, weapon, base weapon, [muzzle, pointer, optic, bipod], [[slot class, slot, item], ...]]
        problem - "" or the attachment that has no place

Examples:
    (begin example)
    [["NTO", ["arifle_MX_F", "", "", "optic_Aco", [], [], ""]] call ALiVE_fnc_fsGenWeapon;
    (end)

See Also:
    ALiVE_fnc_fsGenPlan, ALiVE_fnc_fsRealWeapons

Author:
    Jman
---------------------------------------------------------------------------- */

params [["_tag", "", [""]], ["_weapon", [], [[]]], ["_ready", createHashMap, [createHashMap]]];

private _class = _weapon param [0, "", [""]];
private _items = [1, 2, 3, 6] apply { _weapon param [_x, "", [""]] };
private _worn = (_items select { !(_x isEqualTo "") }) apply { toLower _x };
_worn sort true;
private _cfg = configFile >> "CfgWeapons" >> _class;
if (_worn isEqualTo [] || {!isClass _cfg}) exitWith { [_class, [], ""] };

// what a weapon class has built in, as a sorted list
private _builtIn = {
    private _l = ((configProperties [_this >> "LinkedItems", "isClass _x", true]) apply { toLower getText (_x >> "item") }) select { !(_x isEqualTo "") };
    _l sort true;
    _l
};
if ((_cfg call _builtIn) isEqualTo _worn) exitWith { [_class, [], ""] };

private _absent = _items select { !(_x isEqualTo "") && {!isClass (configFile >> "CfgWeapons" >> _x)} };
if (count _absent > 0) exitWith { [_class, [], _absent select 0] };

// a slot of its own for every attachment; the slots of the weapon's parents count too
private _slots = configProperties [_cfg >> "WeaponSlotsInfo", "isClass _x", true];
private _fits = {
    params ["_slot", "_item"];
    private _c = _slot >> "compatibleItems";
    if (isArray _c) exitWith { (((getArray _c) select { _x isEqualType "" }) findIf { _x == _item }) >= 0 };
    getNumber (_c >> _item) > 0
};
private _used = [];
private _rows = [];
private _problem = "";
{
    private _item = _x;
    if (_problem isEqualTo "" && {!(_item isEqualTo "")}) then {
        private _at = _slots findIf { !((configName _x) in _used) && {[_x, _item] call _fits} };
        if (_at < 0) then { _problem = _item } else {
            private _slot = configName (_slots select _at);
            _used pushBack _slot;
            _rows pushBack [["LinkedItemsMuzzle", "LinkedItemsAcc", "LinkedItemsOptic", "LinkedItemsUnder"] select _forEachIndex, _slot, _item];
        };
    };
} forEach _items;
if !(_problem isEqualTo "") exitWith { [_class, [], _problem] };

// a class the weapon's own mod made of this very weapon, from the same addon, so the export needs nothing more
if (count _ready == 0) then {
    _ready set ["", []];
    {
        if ((getText (_x >> "ALiVE_FS_weapon")) isEqualTo "") then {
            private _parent = toLower configName inheritsFrom _x;
            private _list = _ready getOrDefault [_parent, []];
            _list pushBack _x;
            _ready set [_parent, _list];
        };
    } forEach ("isClass (_x >> 'LinkedItems') && {getNumber (_x >> 'scope') > 0}" configClasses (configFile >> "CfgWeapons"));
};
private _base = [_class] call BIS_fnc_baseWeapon;
private _addon = (configSourceAddonList _cfg) param [0, ""];
private _own = (_ready getOrDefault [toLower _class, []]) select {
    (_x call _builtIn) isEqualTo _worn && {((configSourceAddonList _x) param [0, "-"]) isEqualTo _addon} && {([configName _x] call BIS_fnc_baseWeapon) == _base}
};
if (count _own > 0) exitWith { [configName (_own select 0), [], ""] };

// 6 hex of the weapon and its attachments, two 12-bit sums so every step is a whole number a float holds exactly
private _a = 7;
private _b = 11;
{ _a = ((_a * 31) + _x) mod 4093; _b = ((_b * 131) + _x) mod 4091 } forEach (toArray toLower (([_class] + _items) joinString "|"));
private _hash = "";
{ _hash = _hash + ("0123456789abcdef" select [floor (_x / 256), 1]) + ("0123456789abcdef" select [floor ((_x mod 256) / 16), 1]) + ("0123456789abcdef" select [_x mod 16, 1]) } forEach [_a, _b];
private _name = format ["%1_w_%2_%3", _tag, (configName _cfg) select [0, 40], _hash];
[_name, [_name, _class, _base, _items, _rows], ""]
