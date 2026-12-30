/*
    NEO_fnc_transportLandingSpot
    Where a transport helicopter sets down for LAND and LAND (ENG OFF). A landing pad placed within 50 m of the point comes
    first, then clear, level ground, nearest first.
    Two helicopters sent to about the same point used to get the very same spot, because each one's own invisible pad counted
    as a landing pad for the others. One of the two then often didn't land at all, or climbed away again after touching down.
    So a spot another transport is using is left out, and level ground is looked for at least 80 m from it.
    Params: [helicopter, point it was sent to]
    Returns: position to land at, or [] when there is no pad and no clear, level ground within 500 m
    Author: Jman
*/
params ["_chopper", "_pos"];
private _types = ["Land_HelipadSquare_F", "Land_HelipadRescue_F", "Land_HelipadCivil_F", "Land_HelipadCircle_F", "Land_HelipadEmpty_F", "HeliH", "HeliHCivil", "HeliHRescue"];

// spots of other transports: on their way there, or standing there
private _taken = ((_pos nearObjects ["Land_HelipadEmpty_F", 800]) select {
    private _of = _x getVariable ["NEO_padOf", objNull];
    alive _of && {_of != _chopper} && {
        (_of distance2D _x) < 150
        || {((_of getVariable ["NEO_radioCurrentTask", []]) param [0, ""]) in ["LAND", "LAND (ENG OFF)", "PICKUP", "MEDEVAC", "RTB"]}
    }
}) apply { getPosATL _x };
private _fnc_free = { params ["_at", "_dist"]; (_taken findIf { (_x distance2D _at) < _dist }) < 0 };

// pads placed in the mission, and this helicopter's own
private _fnc_pads = {
    params ["_radius"];
    (nearestObjects [_pos, _types, _radius]) select {
        private _of = _x getVariable "NEO_padOf";
        (isNil "_of" || {_of isEqualTo _chopper}) && {[getPosATL _x, 20] call _fnc_free}
    }
};
private _pads = [50] call _fnc_pads;
if (_pads isNotEqualTo []) exitWith { getPosATL (_pads select 0) };

// Clear, level ground within 500 m, nearest first (125, 250, then 500 m): 14 degrees or less, 15 m from buildings, 10 m from
// trees and rocks; failing that, level ground away from buildings. Closer than 80 m to another transport only when nothing else is left.
private _spot = [];
{
    _x params ["_trees", "_dist"];
    {
        private _radius = _x;
        for "_i" from 1 to ([5, 1] select (_taken isEqualTo [])) do {
            private _at = [_pos, _radius, 12, 0.25, 15, 400, _trees] call ALiVE_fnc_findFlatArea;
            if (_at isEqualTo _pos) exitWith {};
            if ([_at, _dist] call _fnc_free) exitWith { _spot = _at };
        };
        if (_spot isNotEqualTo []) exitWith {};
    } forEach [125, 250, 500];
    if (_spot isNotEqualTo []) exitWith {};
} forEach ([[[10, 80], [0, 80], [10, 30], [0, 30]], [[10, 0], [0, 0]]] select (_taken isEqualTo []));
if (_spot isNotEqualTo []) exitWith { _spot };

_pads = [100] call _fnc_pads;
if (_pads isEqualTo []) then { [] } else { getPosATL (_pads select 0) }
