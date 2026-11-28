#include "\x\alive\addons\main\script_component.hpp"
SCRIPT(edenMoveSettings);
/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_edenMoveSettings

Description:
3DEN editor-time move of settings from one module to another (#1155). A setting
that moved keeps a hidden attribute on its old module, so a value saved in an
older mission is still read, and the new module's copy defaults to "not set
here". When a mission is opened, this copies each old non-default value onto the
synced new module, and puts the old one back to its default, so the mission maker
sees the value where the setting lives now.

It only moves a value when it can do so without changing what the mission does:
every old module synced to the new one must agree, and the new one must not have
been set already. Otherwise nothing is touched, and the runtime fallback keeps
the old value working. Saving the mission is left to the mission maker.

Fired from main/XEH_preInit.sqf, which runs again on each mission load in the
editor; once a value is moved there is nothing left to move.

Parameters: none

Returns: number of modules a value was moved onto

Author:
Jman
---------------------------------------------------------------------------- */

if (!is3DEN || {is3DENPreview}) exitWith { 0 };
// The preInit poll and the load handler (added again each time preInit runs) can all fire for one load: once is enough
if (diag_tickTime - (uiNamespace getVariable ["ALiVE_edenMoveSettingsAt", -100]) < 5) exitWith { 0 };
uiNamespace setVariable ["ALiVE_edenMoveSettingsAt", diag_tickTime];

// [old module, new module, [[old property, old default, new property, new "not set" value], ...], what it is]
private _moves = [
    ["ALiVE_mil_OPCOM", "ALiVE_mil_logistics", [
        ["ALiVE_mil_opcom_reinforcements", "0.75", "ALiVE_mil_logistics_reinforceThreshold", ""],
        ["ALiVE_mil_opcom_reinforcementsTyped", "", "ALiVE_mil_logistics_reinforceThresholdTyped", ""],
        ["ALiVE_mil_opcom_reinforceMatchEnemy", "false", "ALiVE_mil_logistics_reinforceMatchEnemy", ""]
    ], "the reinforcement request settings"],
    // the same module both ends: Place Artillery became a Default/Yes/No choice, and an old Yes is shown there
    ["ALiVE_mil_placement", "ALiVE_mil_placement", [
        ["ALiVE_mil_placement_placeArtillery", "false", "ALiVE_mil_placement_placeArtilleryMode", ""]
    ], "Place artillery"],
    ["ALiVE_civ_placement", "ALiVE_civ_placement", [
        ["ALiVE_civ_placement_placeArtillery", "false", "ALiVE_civ_placement_placeArtilleryMode", ""]
    ], "Place artillery"]
];

private _systems = (all3DENEntities) select 3;
private _moved = [];
private _left = [];
private _plan = [];   // [new module, [new property, value], [old modules], [[old property, default]], what, new module type]

// the modules a Sync line joins to this one, read from its own end; a line can be listed on either end, so the
// caller reads both ends. Each entry is [type, entity]; anything else is skipped
private _fnc_synced = {
    params ["_ent", "_type"];
    ((get3DENConnections _ent) select { _x isEqualType [] && {count _x >= 2} && {(_x select 0) == "Sync"} && {(_x select 1) isEqualType objNull} && {typeOf (_x select 1) == _type} }) apply { _x select 1 }
};

{
    _x params ["_srcType", "_dstType", "_props", "_what"];
    // new module id -> [new module, [old modules synced to it]], from both ends of each Sync line
    private _byDst = createHashMap;
    private _fnc_join = {
        params ["_dst", "_src"];
        private _k = get3DENEntityID _dst;
        private _e = _byDst getOrDefault [_k, [_dst, []]];
        (_e select 1) pushBackUnique _src;
        _byDst set [_k, _e];
    };
    {
        private _src = _x;
        if (_srcType == _dstType) then { [_src, _src] call _fnc_join } else { { [_x, _src] call _fnc_join } forEach ([_src, _dstType] call _fnc_synced) };
    } forEach (_systems select { typeOf _x == _srcType });
    if (_srcType != _dstType) then {
        {
            private _dst = _x;
            { [_dst, _x] call _fnc_join } forEach ([_dst, _srcType] call _fnc_synced);
        } forEach (_systems select { typeOf _x == _dstType });
    };

    {
        _y params ["_dst", "_srcs"];
        private _proposals = _srcs apply { private _src = _x; _props apply { format ["%1", (_src get3DENAttribute (_x select 0)) param [0, _x select 1]] } };
        private _changed = false;
        { private _p = _x; { if ((_p select _forEachIndex) != (_x select 1)) then { _changed = true } } forEach _props } forEach _proposals;
        if (_changed) then {
            private _first = _proposals select 0;
            private _agree = (_proposals findIf { _x isNotEqualTo _first }) < 0;
            private _dstUnset = (_props findIf { format ["%1", (_dst get3DENAttribute (_x select 2)) param [0, _x select 3]] != (_x select 3) }) < 0;
            if (_agree && {_dstUnset}) then {
                // an old value left at its default becomes the new module's "not set here"
                private _dstVals = [];
                { _dstVals pushBack [_x select 2, [_first select _forEachIndex, _x select 3] select ((_first select _forEachIndex) == (_x select 1))] } forEach _props;
                _plan pushBack [_dst, _dstVals, _srcs, _props apply { [_x select 0, _x select 1] }, _what, _dstType];
            } else {
                _left pushBack format ["%1 (%2)", _what, ["the commanders synced to one module are set differently", "the module they move to is already set"] select _agree];
            };
        };
    } forEach _byDst;
} forEach _moves;

// an undo step only when something is moved
if (_plan isNotEqualTo []) then {
    collect3DENHistory {
        {
            _x params ["_dst", "_dstVals", "_srcs", "_srcDefaults", "_what", "_dstType"];
            { _dst set3DENAttribute _x } forEach _dstVals;
            { private _src = _x; { _src set3DENAttribute _x } forEach _srcDefaults } forEach _srcs;
            private _dstName = getText (configFile >> "CfgVehicles" >> _dstType >> "displayName");
            _moved pushBack (if (_dstType == typeOf (_srcs select 0)) then { format ["%1 on %2 now shows the older setting", _what, _dstName] } else { format ["%1 moved to %2", _what, _dstName] });
        } forEach _plan;
    };
};

if (_moved isNotEqualTo []) then {
    diag_log format ["ALiVE: settings moved to the module they belong to now: %1", _moved];
    [format ["ALiVE: %1. Save the mission to keep the change.", (_moved arrayIntersect _moved) joinString "; "], 0, 12] call BIS_fnc_3DENNotification;
};
if (_left isNotEqualTo []) then {
    _left = _left arrayIntersect _left;
    diag_log format ["ALiVE: settings left where they were, and still used from there: %1", _left];
    [format ["ALiVE: %1 not moved, so they are still read from the old module: %2. Set them on the new module to replace them.", (_left apply { (_x splitString "(") select 0 }) joinString ", ", _left joinString "; "], 1, 15] call BIS_fnc_3DENNotification;
};
count _moved
