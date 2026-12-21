#include "\x\alive\addons\x_lib\script_component.hpp"
SCRIPT(bareRoofPositions);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_bareRoofPositions
Description:
Which of a building's own positions are on a bare roof. The model's answer
(ALIVE_fnc_bareRoofModel), with the places it calls open looked at once more where
this building stands: not near the ground or over water, and nothing put beside
them such as sandbags or a gun.

Parameters:
Object - Building
Number - Seconds to spend on a model not worked out yet, or -1 to finish it now
    (default -1). A raised place not checked yet counts as bare roof.

Returns:
Array - Indices into (_building buildingPos -1)

Examples:
(begin example)
_bare = [_building] call ALIVE_fnc_bareRoofPositions;
(end)

See Also:
- <ALIVE_fnc_isBareRoof>

Author:
Jman
---------------------------------------------------------------------------- */

params [["_building", objNull, [objNull]], ["_limit", -1, [0]]];

// a CBA building position was put there by the mission or by ALiVE, so it's always kept
if (_building isKindOf "CBA_buildingPos") exitWith { [] };

([_building, _limit] call ALIVE_fnc_bareRoofModel) params ["_done", "_open", "_checked"];
if (_done && {_open isEqualTo []}) exitWith { [] };

private _all = _building buildingPos -1;
private _bare = _open select { _x < count _all && {[AGLToASL (_all select _x)] call ALIVE_fnc_isBareRoof} };
if (!_done) then {
    for "_i" from _checked to (count _all - 1) do {
        private _p = AGLToASL (_all select _i);
        if (!surfaceIsWater _p && {((ASLToATL _p) select 2) > 1.5}) then { _bare pushBackUnique _i };
    };
};
_bare
