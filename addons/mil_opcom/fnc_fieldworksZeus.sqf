#include "\x\alive\addons\mil_opcom\script_component.hpp"
SCRIPT(fieldworksZeus);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_fieldworksZeus

Description:
Zeus's Dig Trench and Fill In Trench modules (#1264), with an ALiVE Fieldworks module in the mission.
- Dig Trench: a trench where the module is placed, facing the way it is placed. With Zeus Enhanced loaded a
  window asks for its length and side first; without it the trench takes the Fieldworks module's length and
  the Zeus player's side. Zeus digs for free.
- Fill In Trench: fills in the trench nearest the module, within 30 m: any trench, a commander's included.
Runs on the Zeus player's machine, where the module was placed, and asks the server
(ALIVE_fnc_fieldworksRequest), which checks the caller has Zeus. The module is deleted at once.

Parameters:
_this select 0: OBJECT - the module
_this select 2: BOOL - activated

Returns:
Nothing

Author:
Jman
---------------------------------------------------------------------------- */

params [["_logic", objNull, [objNull]], "", ["_activated", true]];
if (isNull _logic || {!local _logic} || {!_activated} || {!hasInterface}) exitWith {};

private _op = getText (configOf _logic >> "ALiVE_fieldworksOp");
private _pos = getPosATL _logic;
private _dir = getDir _logic;
deleteVehicle _logic;

if (_op == "fill") exitWith {
    ["zeusFill", [[_pos select 0, _pos select 1]]] remoteExecCall ["ALIVE_fnc_fieldworksRequest", 2];
};
if (_op != "dig") exitWith {};

private _len = (missionNamespace getVariable ["ALiVE_mil_fieldworks", objNull]) getVariable ["fw_length", 30];
if (_len isEqualType "") then { _len = parseNumber _len };
if !(_len isEqualType 0) then { _len = 30 };
_len = (_len max 10) min 60;

if (isNil "zen_dialog_fnc_create") exitWith {
    ["zeusDig", [[_pos select 0, _pos select 1], _dir, _len, ""]] remoteExecCall ["ALIVE_fnc_fieldworksRequest", 2];
};
private _sides = [west, east, resistance];
[localize "STR_ALIVE_FIELDWORKS_ZEUS_DIG", [
    ["SLIDER", localize "STR_ALIVE_FIELDWORKS_ZEUS_LENGTH", [10, 60, _len, 0]],
    ["COMBO", localize "STR_ALIVE_FIELDWORKS_ZEUS_SIDE", [_sides, ["BLUFOR", "OPFOR", "Independent"], (_sides find (side group player)) max 0]]
], {
    params ["_values", "_where"];
    _values params ["_len", "_side"];
    ["zeusDig", [_where select 0, _where select 1, round _len, _side]] remoteExecCall ["ALIVE_fnc_fieldworksRequest", 2];
}, {}, [[_pos select 0, _pos select 1], _dir]] call zen_dialog_fnc_create;
