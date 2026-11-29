#include "\x\alive\addons\x_lib\script_component.hpp"
SCRIPT(garrisonBuildingBlacklist);
/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_garrisonBuildingBlacklist

Description:
The building classes no garrison may seat men in, for the whole mission, folded to
lower case.

Two sources are merged. Every placement module carries a Garrison Building Blacklist
setting, and the mission may also set ALIVE_Building_Blacklist from its init.sqf, which
is how this was done before there was a setting and which fnc_isHouseEnterable has
always read. Both keep working, and a class named in either is refused everywhere
rather than only in the house sweep it used to reach.

The answer cannot change after mission start, so it is worked out once and kept. Every
garrison would otherwise sweep the entity list again.

Classnames are case insensitive everywhere else in Arma, and "in" on an array of strings
is not, so everything is folded on the way in and every caller folds the name it tests.

Parameters:
    None.

Returns:
    ARRAY - lower-cased classnames. Always holds the loaded mods' latrines, showers and
    field toilets (found by model, below); otherwise empty when nothing anywhere excluded
    a class.

Examples:
(begin example)
private _blacklist = call ALIVE_fnc_garrisonBuildingBlacklist;
if !(_blacklist isEqualTo []) then {
    _buildings = _buildings select { !((toLower typeOf _x) in _blacklist) };
};
(end)

See Also:
- <ALIVE_fnc_resolvePreferredGarrisonPositions>

Author:
Jman
---------------------------------------------------------------------------- */

if !(isNil "ALiVE_garrisonBuildingBlacklistCache") exitWith { ALiVE_garrisonBuildingBlacklistCache };

// One caller works the list out. Garrisons and CQB start together at mission start, and each used to run the
// model scan below (about a third of a second) before the first had stored its answer. The flag is taken in one
// unbroken step; a scheduled caller that finds it taken waits for the answer, and an unscheduled one, which
// can't wait, works it out itself as before.
private _mine = false;
isNil { if (isNil "ALiVE_garrisonBuildingBlacklistBusy") then { ALiVE_garrisonBuildingBlacklistBusy = true; _mine = true } };
if (!_mine && {canSuspend}) then {
    // never stuck: if the first caller died before storing its answer, this one works it out after 10 s
    private _until = diag_tickTime + 10;
    waitUntil { !isNil "ALiVE_garrisonBuildingBlacklistCache" || {diag_tickTime > _until} };
};
if !(isNil "ALiVE_garrisonBuildingBlacklistCache") exitWith { ALiVE_garrisonBuildingBlacklistCache };

private _classes = [];

private _fnc_add = {
    params ["_raw"];
    if (!(_raw isEqualType "") || {_raw isEqualTo ""}) exitWith {};

    // The setting is a multi-line Eden field, so a line break is as likely a separator
    // as the documented semicolon, and pasted text can carry tabs and carriage returns.
    // A comma is accepted too, because the class picker renders a comma separated list
    // and pasting it unchanged is the obvious thing to try.
    private _text = (_raw splitString toString [9]) joinString " ";
    _text = (_text splitString toString [13,10]) joinString ";";
    _text = (_text splitString ",") joinString ";";

    {
        private _entry = _x;
        // Square brackets and quotes so a copied SQF array pastes unchanged.
        { _entry = (_entry splitString _x) joinString ""; } forEach ["[", "]", """", "'"];
        while {count _entry > 0 && {(_entry select [0, 1]) == " "}} do { _entry = _entry select [1] };
        while {count _entry > 0 && {(_entry select [count _entry - 1, 1]) == " "}} do { _entry = _entry select [0, count _entry - 1] };
        if (_entry != "") then { _classes pushBackUnique (toLower _entry) };
    } forEach ([_text, ";"] call CBA_fnc_split);
};

// Eden writes each module's setting onto the module logic at mission load, so the
// modules are read directly rather than made to announce themselves. That also picks
// up any module that gains the attribute later without this needing to know about it.
{
    [_x getVariable ["garrisonBuildingBlacklist", ""]] call _fnc_add;
} forEach (entities "Module_F");

// The older init.sqf variable. It was only ever consulted by the house test, so a
// mission already using it now gets the curated props and the listed tier as well.
private _legacy = missionNamespace getVariable ["ALIVE_Building_Blacklist", []];
if (_legacy isEqualType []) then {
    { [_x] call _fnc_add; } forEach _legacy;
};

// Reported once, because a class that exists nowhere in the mission's mods excludes
// nothing and reads to the author as a setting that did not work.
if !(_classes isEqualTo []) then {
    private _unknown = _classes select { !(isClass (configFile >> "CfgVehicles" >> _x)) };
    ["ALiVE garrisonBuildingBlacklist - %1 class(es) excluded from every garrison: %2", count _classes, _classes] call ALiVE_fnc_dump;
    if !(_unknown isEqualTo []) then {
        ["ALiVE garrisonBuildingBlacklist - %1 of them do not exist in CfgVehicles and will exclude nothing: %2", count _unknown, _unknown] call ALiVE_fnc_dump;
    };
};

// Latrines, showers and field toilets are never a garrison post, whatever the mission lists: SOG's and
// Unsung's latrines and showers are indexed as military buildings, so men were seated in them. Found by
// model, once, so it covers whichever of these mods is loaded and the classes each gives them; a mod
// that isn't loaded adds nothing.
private _noPostModels = ["vn_latrine_01", "vn_latrine_01_ruin", "vn_shower_01", "uns_latrine", "uns_showers",
    "deconshower_01_f", "csj_latrinecan", "fieldtoilet_f", "toiletbox_f"];
private _builtIn = [];
{
    private _model = toLower getText (_x >> "model");
    private _base = (_model splitString "\/") param [count (_model splitString "\/") - 1, ""];
    if ((_base select [count _base - 4]) == ".p3d") then { _base = _base select [0, count _base - 4] };
    if (_base in _noPostModels) then { _builtIn pushBackUnique (toLower configName _x) };
} forEach ("private _m = toLower getText (_x >> 'model'); (_m find 'latrine' > -1) || {_m find 'shower' > -1} || {_m find 'toilet' > -1}" configClasses (configFile >> "CfgVehicles"));
if !(_builtIn isEqualTo []) then {
    ["ALiVE garrisonBuildingBlacklist - latrines and showers never take a garrison: %1", _builtIn] call ALiVE_fnc_dump;
    { _classes pushBackUnique _x } forEach _builtIn;
};

ALiVE_garrisonBuildingBlacklistCache = _classes;
_classes
