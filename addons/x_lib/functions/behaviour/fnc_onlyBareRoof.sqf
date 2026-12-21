#include "\x\alive\addons\x_lib\script_component.hpp"
SCRIPT(onlyBareRoof);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_onlyBareRoof
Description:
Whether every place a building has is on a bare roof, as on a storage tank or a
lighting tower, so there's nowhere in it for a guard. Quick for a whole map of
houses: a model with any other place answers without looking at the building.

Parameters:
Object - Building

Returns:
Bool - True if all its places are on a bare roof. False if it has none at all.

Examples:
(begin example)
_houses = _houses select { !([_x] call ALIVE_fnc_onlyBareRoof) };
(end)

See Also:
- <ALIVE_fnc_bareRoofPositions>

Author:
Jman
---------------------------------------------------------------------------- */

params [["_building", objNull, [objNull]]];

if (isNull _building || {_building isKindOf "CBA_buildingPos"}) exitWith { false };

([_building] call ALIVE_fnc_bareRoofModel) params ["", "_open", "_checked"];
if (_open isEqualTo [] || {count _open < _checked}) exitWith { false };

private _all = _building buildingPos -1;
count ([_building] call ALIVE_fnc_bareRoofPositions) == count _all && {
    // a CBA building position the mission put in it is a place for a guard
    count ([_building] call CBA_fnc_buildingPositions) <= count _all
}
