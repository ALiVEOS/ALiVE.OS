#include "\x\alive\addons\x_lib\script_component.hpp"
SCRIPT(isTower);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_isTower
Description:
Whether a building is a tower, told by its class name: watch and guard towers,
cargo patrol towers, control towers, deer stands. A cargo HQ, a barracks or a
house isn't one.

Parameters:
Object - Building

Returns:
Bool

Examples:
(begin example)
_tower = [_building] call ALIVE_fnc_isTower;
(end)

See Also:
- <ALIVE_fnc_garrisonPlaces>

Author:
Jman
---------------------------------------------------------------------------- */

params [["_building", objNull, [objNull]]];

// strazni vez, hlaska and posed are the CUP and SOG names for a guard tower, a lookout and a hunting stand
private _class = toLower typeOf _building;
(["tower", "cargo_patrol", "guardpost", "watchpost", "deerstand", "strazni_vez", "hlaska", "land_posed"] findIf { _x in _class }) > -1
