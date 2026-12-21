#include "\x\alive\addons\x_lib\script_component.hpp"
SCRIPT(isBareRoof);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_isBareRoof
Description:
Whether a place to stand is on a bare roof: up off the ground, open to the sky,
and nothing at knee or chest height within 1.5 m on any side. A tower's top with
a parapet, sandbags or a gun isn't one, and nor is a deck over water.

Parameters:
Array - Position (ASL) at the feet
Object - Man standing there, ignored by the test (optional)
Object - Building: only its own roof, floor and walls count, whatever the height
    above the ground (optional)

Returns:
Bool

Examples:
(begin example)
_bare = [getPosASL _unit, _unit] call ALIVE_fnc_isBareRoof;
(end)

See Also:
- <ALIVE_fnc_bareRoofPositions>

Author:
Jman
---------------------------------------------------------------------------- */

params [["_feet", [0,0,0], [[]], 3], ["_ignore", objNull, [objNull]], ["_only", objNull, [objNull]]];

private _model = !isNull _only;
if (!_model && {surfaceIsWater _feet || {((ASLToATL _feet) select 2) <= 1.5}}) exitWith { false };

// What a line meets first, other than a man: someone already standing there is no roof, floor or wall
private _fnc_first = {
    params ["_from", "_to", "_lod", "_lod2"];
    private _hits = (lineIntersectsSurfaces [_from, _to, _ignore, objNull, true, 4, _lod, _lod2]) select {
        if (_model) then { (_x select 2) isEqualTo _only || {(_x select 3) isEqualTo _only} } else { !((_x select 2) isKindOf "CAManBase") }
    };
    _hits param [0, []]
};

private _eye = _feet vectorAdd [0, 0, 1.7];
if (([_eye, _eye vectorAdd [0, 0, 6], "VIEW", "FIRE"] call _fnc_first) isNotEqualTo []) exitWith { false };

// Many models store the place half a metre off the floor, which looked under or over a tower's rail
private _floor = [_feet vectorAdd [0, 0, 0.8], _feet vectorAdd [0, 0, -1.5], "ROADWAY", "GEOM"] call _fnc_first;
if (_floor isNotEqualTo []) then { _feet = _floor select 0 };

// A tower's parapet stops at least some of these (a Cargo Patrol's top stopped 4 of 8). Each line goes right
// through him, 1.5 m to both sides, close enough together that it doesn't matter how the building is turned.
([0, 45, 90, 135, 22.5, 67.5, 112.5, 157.5] findIf {
    private _reach = [1.5 * sin _x, 1.5 * cos _x, 0];
    ([0.5, 0.9] findIf {
        private _middle = _feet vectorAdd [0, 0, _x];
        ([_middle vectorDiff _reach, _middle vectorAdd _reach, "VIEW", "FIRE"] call _fnc_first) isNotEqualTo []
    }) > -1
}) < 0
