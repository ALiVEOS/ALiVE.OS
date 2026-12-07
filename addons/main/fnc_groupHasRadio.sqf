#include "\x\alive\addons\main\script_component.hpp"
SCRIPT(groupHasRadio);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_groupHasRadio

Description:
Whether a group can use a radio: one of its men is alive, conscious and carries one (#1189). Read by the AI
Commander's Calls Need A Radio setting. A spawned group is judged by its men as they are now; one not spawned by
each man's class as it comes (linked items, items and backpack), which ALiVE keeps virtual groups at.

What counts as a radio is read from config, so modded radios work:
- ANY: an item in the radio slot (ItemRadio, the S.O.G. and Spearhead radios, TFAR handhelds), an ACRE radio, the
  Radios, ACE3 and TFAR radio categories the access items use, or a long-range radio below
- LR (long-range only): a TFAR long-range backpack, ACE's radio backpack, an ACRE or ACE PRC-117F or PRC-77, a
  backpack whose class name has "radio" or "prc" in it (the S.O.G. and Spearhead radio packs), or a man whose class
  is a radioman (class name with "radioman" or "_rto" in it)
- either way, any class name in the custom list (partial names match)
- either way, a vehicle one of its men crews that has a radio fitted: TFAR's long-range radio (tf_hasLRradio),
  ACRE's racks (AcreRacks), or a class name in the custom list. Virtual groups go by their vehicle profiles

Parameters:
0: ARRAY, GROUP or OBJECT - an entity profile, a group, or a unit (its group)
1: STRING - "ANY" or "LR" (default "ANY")
2: STRING - custom radio class names, comma separated (default "")

Returns:
BOOL - true when the group has a working radio

Examples:
(begin example)
_ok = [_profile, "LR", ""] call ALIVE_fnc_groupHasRadio;
(end)

Author:
Jman
---------------------------------------------------------------------------- */

params [["_subject", grpNull], ["_mode", "ANY", [""]], ["_custom", "", [""]]];

_mode = toUpper _mode;
private _lr = _mode == "LR";
private _customTokens = ((_custom call ALiVE_fnc_stringListToArray) apply { toLower _x }) select { _x != "" };

if (isNil "ALiVE_radioClassCache") then { ALiVE_radioClassCache = createHashMap };

// a list of item and backpack class names (lower case) and the man's class: does it hold a radio of this kind?
private _fnc_kit = {
    params ["_pool", "_backpack", "_manClass"];
    if (_customTokens isNotEqualTo [] && {(_customTokens findIf { private _t = _x; (_pool findIf { (_x find _t) > -1 }) > -1 || {(_backpack find _t) > -1} || {(_manClass find _t) > -1} }) > -1}) exitWith { true };
    // long-range: a radio backpack, a manpack radio carried as an item, or a radioman
    private _isLR = (_backpack != "" && {
            getNumber (configFile >> "CfgVehicles" >> _backpack >> "tf_hasLRradio") == 1
            || {_backpack isKindOf ["ACE_RadioBackpack", configFile >> "CfgVehicles"]}
            || {(_backpack find "radio") > -1}
            || {(_backpack find "prc") > -1}
        })
        || {(_pool findIf { (_x find "prc117") > -1 || {(_x find "prc77") > -1} || {(_x find "rt1523g") > -1} || {(_x find "anarc210") > -1} }) > -1}
        || {(_manClass find "radioman") > -1}
        || {(_manClass find "_rto") > -1};
    if (_isLR || {_lr}) exitWith { _isLR };
    // any radio: the radio slot, ACRE's radios, or a class the access items list as a radio
    if (isNil "ALiVE_radioAccessTokens") then {
        ALiVE_radioAccessTokens = [];
        {
            if (isClass (configFile >> "CfgALiVEC2ISTARAccessItems" >> _x)) then {
                { ALiVE_radioAccessTokens pushBackUnique toLower _x } forEach getArray (configFile >> "CfgALiVEC2ISTARAccessItems" >> _x >> "classnames");
            };
        } forEach ["Radios", "ACE3_Radios", "TFAR_Radios"];
    };
    (_pool findIf {
        private _c = configFile >> "CfgWeapons" >> _x;
        getText (_c >> "simulation") == "ItemRadio"
        || {_x isKindOf ["ACRE_BaseRadio", configFile >> "CfgWeapons"]}
        || {_x in ALiVE_radioAccessTokens}
    }) > -1
};

// a man as his class comes: cached, as the same classes come up again and again
private _fnc_classHas = {
    params ["_class"];
    private _key = format ["%1|%2|%3", _mode, _custom, _class];
    private _hit = ALiVE_radioClassCache get _key;
    if (!isNil "_hit") exitWith { _hit };
    private _cfg = configFile >> "CfgVehicles" >> _class;
    private _pool = (getArray (_cfg >> "linkedItems")) + (getArray (_cfg >> "items")) + (getArray (_cfg >> "respawnLinkedItems"));
    _pool = _pool apply { toLower _x };
    _hit = [_pool, toLower getText (_cfg >> "backpack"), toLower _class] call _fnc_kit;
    ALiVE_radioClassCache set [_key, _hit];
    _hit
};

// a man as he is now: alive, awake, and carrying one
private _fnc_unitHas = {
    params ["_u"];
    if (!alive _u || {lifeState _u == "INCAPACITATED"} || {_u getVariable ["ACE_isUnconscious", false]}) exitWith { false };
    private _pool = ((assignedItems _u) + (items _u)) apply { toLower _x };
    [_pool, toLower backpack _u, toLower typeOf _u] call _fnc_kit
};

// a vehicle with a radio fitted: TFAR's long-range radio, ACRE's racks, or a class in the custom list. Counts for
// "Any radio" and "Long-range radio only" alike
private _fnc_vehHas = {
    params ["_class"];
    private _key = format ["veh|%1|%2", _custom, _class];
    private _hit = ALiVE_radioClassCache get _key;
    if (!isNil "_hit") exitWith { _hit };
    private _cfg = configFile >> "CfgVehicles" >> _class;
    private _lc = toLower _class;
    _hit = getNumber (_cfg >> "tf_hasLRradio") == 1
        || {isClass (_cfg >> "AcreRacks") && {count ("true" configClasses (_cfg >> "AcreRacks")) > 0}}
        || {(_customTokens findIf { (_lc find _x) > -1 }) > -1};
    ALiVE_radioClassCache set [_key, _hit];
    _hit
};

private _group = grpNull;
private _classes = [];
private _vehClasses = [];
switch (true) do {
    case (_subject isEqualType grpNull): { _group = _subject };
    case (_subject isEqualType objNull): { _group = group _subject };
    case (_subject isEqualType []): {
        if ([_subject, "active", false] call ALiVE_fnc_hashGet) then { _group = [_subject, "group", grpNull] call ALiVE_fnc_hashGet };
        if (isNull _group) then {
            _classes = [_subject, "unitClasses", []] call ALiVE_fnc_hashGet;
            {
                private _vp = [ALIVE_profileHandler, "getProfile", _x] call ALIVE_fnc_profileHandler;
                if (!isNil "_vp") then { _vehClasses pushBackUnique ([_vp, "vehicleClass", ""] call ALiVE_fnc_hashGet) };
            } forEach ([_subject, "vehiclesInCommandOf", []] call ALiVE_fnc_hashGet);
        };
    };
};

if (!isNull _group) exitWith {
    ((units _group) findIf {
        [_x] call _fnc_unitHas
        || {alive _x && {vehicle _x != _x} && {(assignedVehicleRole _x) param [0, ""] != "cargo"} && {[typeOf vehicle _x] call _fnc_vehHas}}
    }) > -1
};
(_classes findIf { _x isEqualType "" && {[_x] call _fnc_classHas} }) > -1
|| {(_vehClasses findIf { _x isEqualType "" && {_x != ""} && {[_x] call _fnc_vehHas} }) > -1}
