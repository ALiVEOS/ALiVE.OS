#include "\x\alive\addons\main\script_component.hpp"
SCRIPT(isHeldObjective);

/* ----------------------------------------------------------------------------
Function: ALiVE_fnc_isHeldObjective

Description:
An objective is held when a friendly or allied group is in range and fewer
than three hostile groups are present. Both spawned and virtual groups are
tracked by the profile grid. A section assignment alone cannot establish
control, and a garrison can remain on site after its assignment ends.

Parameters:
    0: HASH   - OPCOM objective with a center position.
    1: STRING - Friendly side text ("WEST", "EAST" or "GUER").
    2: NUMBER - Presence radius in metres, default 300.
    3: BOOL   - Also require TACOM reserve status, default true.
                COP passes false to include occupied non-reserve objectives.

Returns:
    BOOL - True when the objective meets the presence and reserve checks.

Examples:
(begin example)
private _reserve = [_obj, "WEST"] call ALiVE_fnc_isHeldObjective;
private _held = [_obj, "WEST", 300, false] call ALiVE_fnc_isHeldObjective;
(end)

Author:
ARJay, Jman
---------------------------------------------------------------------------- */

params [
    ["_obj", objNull, [objNull, []]],
    ["_side", "", [""]],
    ["_radius", 300, [0]],
    ["_requireReserve", true, [true]]
];

if !([_obj] call ALIVE_fnc_isHash) exitWith {
    ["ALiVE_fnc_isHeldObjective - not an objective hash: %1", _obj] call ALiVE_fnc_dump;
    false
};

_side = toUpper _side;
if !(_side in ["WEST", "EAST", "GUER"]) exitWith {
    ["ALiVE_fnc_isHeldObjective - %1 is not a side this can answer for", _side] call ALiVE_fnc_dump;
    false
};

if (_requireReserve && {([_obj, "tacom_state", ""] call ALiVE_fnc_hashGet) != "reserve"}) exitWith { false };

private _center = [_obj, "center", []] call ALiVE_fnc_hashGet;
if !(_center isEqualTypeParams [0,0,0] || {_center isEqualTypeParams [0,0]}) exitWith { false };

// The grid tracks the same group through spawn and despawn. Each nonempty
// entity profile counts once, regardless of group size.
private _near = [_center, _radius, ["all", "entity"], true] call ALiVE_fnc_getNearProfiles;
if (_near isEqualTo []) exitWith { false };

([_side] call ALiVE_fnc_getSideAllegiances) params ["_enemies", "_allies"];
private _friendly = false;
private _hostileGroups = 0;
{
    if (([_x, "unitCount", 0] call ALiVE_fnc_hashGet) <= 0) then { continue };
    private _groupSide = [_x, "side", ""] call ALiVE_fnc_hashGet;
    if (_groupSide == _side || {_groupSide in _allies}) then { _friendly = true };
    if (_groupSide in _enemies) then { _hostileGroups = _hostileGroups + 1 };
    if (_hostileGroups >= 3) exitWith {};
} forEach _near;

_friendly && {_hostileGroups < 3}
