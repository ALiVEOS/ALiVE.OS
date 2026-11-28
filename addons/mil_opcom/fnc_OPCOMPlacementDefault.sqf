#include "\x\alive\addons\mil_opcom\script_component.hpp"
SCRIPT(OPCOMPlacementDefault);
/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_OPCOMPlacementDefault

Description:
A placement area's readiness or reserve setting left blank or at Default (#1155): the
value the AI Commander it is synced to sets for its placement areas, else the module's
own built-in default. Read straight off the commander's attributes, which are set as
the mission starts, so this does not wait on the commander's init. With more than one
commander synced, the first that sets the value is used.

Parameters:
Object - the placement module (Military Placement, Civ Obj. or their Custom versions)
String - the setting, e.g. "readinessLevel"; the commander's is that name + "Default"
String - the built-in default, used when no synced commander sets it

Returns:
String - the value to use

Author:
Jman
---------------------------------------------------------------------------- */

params [["_placement", objNull, [objNull]], ["_what", "", [""]], ["_fallback", "", [""]]];

if (isNull _placement || {_what == ""}) exitWith { _fallback };

private _value = "";
{
    if (_value == "" && {typeOf _x == "ALiVE_mil_OPCOM"}) then {
        _value = format ["%1", _x getVariable [_what + "Default", ""]];
    };
} forEach (synchronizedObjects _placement);

if (_value == "") then { _fallback } else { _value }
