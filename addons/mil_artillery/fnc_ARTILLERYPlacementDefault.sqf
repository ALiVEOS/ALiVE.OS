#include "\x\alive\addons\mil_artillery\script_component.hpp"
SCRIPT(ARTILLERYPlacementDefault);
/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_MilArtilleryPlacementDefault

Description:
A placement area's artillery setting left at Default (#1155): the value the AI
Commander Artillery module serving that area sets for placement areas. The module
is found the way it claims sides: one synced to an AI Commander that the placement
module is synced to, else one synced to no AI Commander (which serves every side).
Read straight off the module's attributes, which are set as the mission starts, so
this does not wait on the module's own init.

Parameters:
Object - the placement module (Military Placement or Civ Obj.)
String - which default: "placeArtillery", "artillerySectionSize" or "artilleryType"

Returns:
String - the module's value, or "" when no module serves the area or it leaves it at Default

Author:
Jman
---------------------------------------------------------------------------- */

params [["_placement", objNull, [objNull]], ["_what", "", [""]]];

if (isNull _placement || {_what == ""}) exitWith { "" };

private _arts = allMissionObjects "ALiVE_mil_artillery";
if (_arts isEqualTo []) exitWith { "" };

private _opcoms = (synchronizedObjects _placement) select { typeOf _x == "ALiVE_mil_OPCOM" };
private _i = _arts findIf { private _a = _x; (_opcoms findIf { _x in (synchronizedObjects _a) }) > -1 };
if (_i < 0) then { _i = _arts findIf { ((synchronizedObjects _x) findIf { typeOf _x == "ALiVE_mil_OPCOM" }) < 0 } };
if (_i < 0) exitWith { "" };

format ["%1", (_arts select _i) getVariable [_what + "Default", ""]]
