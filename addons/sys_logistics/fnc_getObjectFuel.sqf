#include "\x\alive\addons\sys_logistics\script_component.hpp"
SCRIPT(setObjectFuel);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_setObjectFuel
Description:

Gets fuel state of the given object.

Parameters:
_this: ARRAY of OBJECTs

Returns:
NUMBER - Fuel

See Also:
- <ALIVE_fnc_setObjectCargo>

Author:
Highhead
Jman

Peer Reviewed:
nil
---------------------------------------------------------------------------- */

private ["_object"];

_object = _this param [0, objNull, [objNull]];

if (isNull _object) exitwith {};

// A Combat Support plane or drone held on its stand has an empty tank: what it had is kept in NEO_casHeldFuel, so that is its fuel
private _held = _object getVariable ["NEO_casHeldFuel", -1];
if (_held isEqualType 0 && {_held >= 0}) exitWith { _held max (fuel _object) };

fuel _object;