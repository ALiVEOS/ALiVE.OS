#include "\x\alive\addons\x_lib\script_component.hpp"
SCRIPT(garrisonSeatCount);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_garrisonSeatCount
Description:
How many men a garrison can put in or round a building. A prop with no positions
of its own (a tent, a camo net) takes men on a ring round it, except a tower,
which takes one.

Parameters:
Object - Building
Array - Indices the mission's own list names for this class (optional)

Returns:
Number

Examples:
(begin example)
_seats = [_building] call ALIVE_fnc_garrisonSeatCount;
(end)

See Also:
- <ALIVE_fnc_garrisonPlaces>

Author:
Jman
---------------------------------------------------------------------------- */

params [["_building", objNull, [objNull]], ["_named", [], [[]]]];

if (((_building buildingPos -1) findIf { _x isNotEqualTo [0,0,0] }) > -1) exitWith { count ([_building, _named] call ALIVE_fnc_garrisonPlaces) };
if ([_building] call ALIVE_fnc_isTower) exitWith { 1 };

// the same ring as ALIVE_fnc_groupGarrison puts them on
(boundingBoxReal _building) params ["_lo", "_hi"];
private _ringRadius = 0.5 * (((_hi select 0) - (_lo select 0)) max ((_hi select 1) - (_lo select 1))) + 1;
2 max (floor ((2 * pi * _ringRadius) / 4)) min 6
