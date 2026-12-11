#include "\x\alive\addons\sys_factioncompiler\script_component.hpp"
SCRIPT(factionCompilerApplyLoadout);

params [
    ["_unit", objNull, [objNull]],
    ["_factionId", "", [""]],
    ["_groupId", "", [""]]
];

if (isNull _unit || {_factionId isEqualTo ""} || {_groupId isEqualTo ""}) exitWith {false};

private _factionData = [_factionId] call ALIVE_fnc_factionCompilerGetFactionData;
if (isNil "_factionData") exitWith {false};

private _compiledGroups = [_factionData, "compiledGroups"] call ALIVE_fnc_hashGet;
private _groupData = [_compiledGroups, _groupId] call ALIVE_fnc_hashGet;
if (isNil "_groupData") exitWith {false};

private _units = [_groupData, "units", []] call ALIVE_fnc_hashGet;
private _unitIndex = _unit getVariable ["profileIndex", -1];
if (_unitIndex < 0 || {_unitIndex >= count _units}) exitWith {false};

// profileIndex is the man's place in the profile now, and a death closes the gap, so after one the
// survivors no longer line up with the compiled slots. Walk the profile's classes in order against the
// compiled ones to find which slot this man came from; if they will not line up, keep his index.
private _profile = [ALIVE_profileHandler, "getProfile", _unit getVariable ["profileID", ""]] call ALIVE_fnc_profileHandler;
if (!isNil "_profile" && {_profile isEqualType []}) then {
    private _now = [_profile, "unitClasses", []] call ALIVE_fnc_hashGet;
    if (count _now < count _units && {_unitIndex < count _now}) then {
        private _next = 0;
        private _slot = -1;
        for "_i" from 0 to _unitIndex do {
            private _class = _now select _i;
            private _at = -1;
            for "_j" from _next to (count _units - 1) do {
                if (_at < 0 && {([_units select _j, "class", ""] call ALIVE_fnc_hashGet) == _class}) then { _at = _j };
            };
            if (_at < 0) exitWith { _slot = -1 };
            _next = _at + 1;
            _slot = _at;
        };
        if (_slot >= 0) then { _unitIndex = _slot };
    };
};

private _unitData = _units select _unitIndex;
private _loadout = [_unitData, "loadout", []] call ALIVE_fnc_hashGet;
if (_loadout isEqualTo []) exitWith {false};

// A class with no uniform in its config dresses itself by script a moment after it is made (WebKnight's
// zombies take 0.1-5 s, at random). A template read before that holds no clothes, and putting that kit
// back would strip the unit to its underwear (and take a Shooter's gun), so the unit is left to dress
// first and keeps what it gets in any slot the template left empty.
if ((_loadout select 3) isEqualTo [] && {getText (configFile >> "CfgVehicles" >> typeOf _unit >> "uniformClass") isEqualTo ""}) exitWith {
    [_unit, _loadout] spawn {
        params ["_unit", "_loadout"];
        private _until = time + 6;
        waitUntil { sleep 0.25; isNull _unit || {uniform _unit != ""} || {time > _until} };
        if (isNull _unit || {!alive _unit}) exitWith {};
        private _own = getUnitLoadout _unit;
        private _kit = +_loadout;
        {
            private _slot = _kit select _x;
            if (_slot isEqualTo [] || {_slot isEqualTo ""}) then { _kit set [_x, _own select _x] };
        } forEach [0, 1, 2, 3, 4, 5, 6, 7, 8, 9];
        _unit setUnitLoadout _kit;
    };
    true
};

// A class that dresses itself at random as it spawns (#1251): 3CB Factions picks its clothes from the
// UK3CB_allowed* lists in its init (a moment later, in its own script, when the class has a backpack), Project
// OPFOR picks its uniform from rds_randomCloths, and vanilla classes their headgear from headgearList. The
// template is one of those rolls, so putting it on every unit made them all the same, and when the mod's script
// ran after the template's kit went on it changed the clothes again, items and all. For each clothing slot, the
// class's own pool of choices, or [] where it does not choose that slot.
private _cfg = configFile >> "CfgVehicles" >> typeOf _unit;
private _fnc_pool = {
    params ["_name", ["_pairs", false]];
    private _list = getArray (_cfg >> _name);
    if (_pairs) then { _list = _list select { _x isEqualType "" } };
    _list apply { if (_x isEqualType "") then { toLower _x } else { "" } }
};
// uniform, vest, backpack, headgear, facewear: the loadout's slots 3-7
private _pools = [
    (["UK3CB_alloweduniform"] call _fnc_pool) + (["rds_randomCloths", true] call _fnc_pool),
    ["UK3CB_allowedvest"] call _fnc_pool,
    ["UK3CB_allowedbackpack"] call _fnc_pool,
    (["UK3CB_allowedheadgear"] call _fnc_pool) + (["headgearList", true] call _fnc_pool),
    ["UK3CB_allowedfacewear"] call _fnc_pool
];
if ((_pools findIf { _x isNotEqualTo [] }) < 0) exitWith {
    _unit setUnitLoadout _loadout;
    true
};

[_unit, _loadout, _pools, [_factionData, "unitGear", "Auto"] call ALIVE_fnc_hashGet] spawn {
    params ["_unit", "_loadout", "_pools", "_mode"];
    // 3CB marks the unit once its own script has dressed it; anything else has dressed it in its init
    if !(isNil { _unit getVariable "uk3cb_factions_loadout_delayed" } && {isNil { _unit getVariable "uk3cb_factions_preloadout_uniform" }}) then {
        private _until = time + 5;
        waitUntil { sleep 0.1; isNull _unit || {_unit getVariable ["uk3cb_factions_loadout_completed", false]} || {time > _until} };
    };
    // the facewear goes on a frame later
    sleep 0.1;
    if (isNull _unit || {!alive _unit}) exitWith {};
    private _own = getUnitLoadout _unit;
    private _kit = +_loadout;
    if (_mode != "Template") then {
        // a slot the class rolls keeps the unit's own roll, unless the template's item there is not one the
        // class could have rolled (the mission maker chose it in Eden), or the unit rolled nothing in a slot
        // whose pool has no empty choice
        {
            private _pool = _pools select _forEachIndex;
            private _slot = _x;
            if (_pool isNotEqualTo []) then {
                private _t = _kit select _slot;
                private _tc = toLower (if (_t isEqualType []) then { _t param [0, ""] } else { _t });
                private _o = _own select _slot;
                private _oc = toLower (if (_o isEqualType []) then { _o param [0, ""] } else { _o });
                if ((_tc == "" || {_tc in _pool}) && {_oc != "" || {"" in _pool}}) then { _kit set [_slot, _o] };
            };
        } forEach [3, 4, 5, 6, 7];
    };
    _unit setUnitLoadout _kit;
    // never left without a uniform, nor without a vest the template had (unless the class can roll none)
    if (uniform _unit == "") then {
        private _u = (_loadout select 3) param [0, ""];
        if (_u == "") then { _u = (_own select 3) param [0, ""] };
        if (_u == "") then { _u = getText (configFile >> "CfgVehicles" >> typeOf _unit >> "uniformClass") };
        if (_u != "") then { _unit forceAddUniform _u };
    };
    if (vest _unit == "" && {!("" in (_pools select 1))}) then {
        private _v = (_loadout select 4) param [0, ""];
        if (_v != "") then { _unit addVest _v };
    };
};
true

