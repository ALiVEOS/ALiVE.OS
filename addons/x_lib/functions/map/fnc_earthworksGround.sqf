#include "\x\alive\addons\x_lib\script_component.hpp"
SCRIPT(earthworksGround);

/* ----------------------------------------------------------------------------
Function: ALiVE_fnc_earthworksGround

Description:
Keeps ALiVE's trenches, dug positions and craters and the trenches of the
Earthworks mod (Workshop 3866052380) from undoing each other (#1406).

Earthworks reads a grid point's height once and remembers it. Each dig sends
whole blocks of points, those beside its trench at the height it remembers, so
it filled in an ALiVE trench or crater dug there since. ALiVE's own fill-in
likewise put the old height back on points an Earthworks trench had taken.

Without the mod, or with a version of it that keeps its records another way,
nothing is held and every height goes out as it came in. Server only, as both
mods move the ground there.

Parameters:
String - the operation:
    "holds" [i, j] - true when an Earthworks trench has lowered this grid point
            or one next to it (the ground tiles it lays reach that far)
    "send"  [[x, y, height], ...] - to be asked right before the ground moves:
            returns the same points, those Earthworks holds at the height they
            have now, and tells Earthworks the new height of the ground
Array - its arguments

Returns:
As above

Examples:
(begin example)
setTerrainHeight [["send", _points] call ALiVE_fnc_earthworksGround, false];
(end)

Author:
Jman
---------------------------------------------------------------------------- */

params [["_operation", "", [""]], ["_args", [], [[]]]];

// earthworks_verts: [i, j] -> [height of the ground, piece -> what it wants]; earthworks_base: [i, j] -> height
private _verts = missionNamespace getVariable ["earthworks_verts", 0];
private _base = missionNamespace getVariable ["earthworks_base", 0];
private _loaded = isServer && {_verts isEqualType createHashMap} && {_base isEqualType createHashMap};
private _held = {
    private _v = _verts getOrDefault [_this, []];
    _v isEqualType [] && {(_v param [0, ""]) isEqualType 0} && {(_v param [1, 0]) isEqualType createHashMap} && {count (_v select 1) > 0}
};

switch (_operation) do {

    case "holds": {
        if (!_loaded || {count _verts == 0}) exitWith { false };
        _args params ["_i", "_j"];
        private _found = false;
        for "_di" from -1 to 1 do {
            for "_dj" from -1 to 1 do {
                if ([_i + _di, _j + _dj] call _held) exitWith { _found = true };
            };
            if (_found) exitWith {};
        };
        _found
    };

    case "send": {
        if (!_loaded || {count _verts == 0 && {count _base == 0}}) exitWith { _args };
        private _cell = getTerrainInfo select 2;
        private _tiles = createHashMap;
        private _moved = [];
        private _out = _args apply {
            _x params ["_px", "_py", "_z"];
            private _k = [round (_px / _cell), round (_py / _cell)];
            private _now = getTerrainHeightASL [_px, _py];
            private _mine = _k call _held;
            // a point sent only because it's in the block keeps its height, and one Earthworks knows already isn't told again
            if (abs (_z - _now) > 0.001 && {!_mine || {abs (_z - ((_verts get _k) select 0)) > 0.001}}) then {
                if (_k in _base) then { _base set [_k, _z] };
                if (_mine) then { (_verts get _k) set [0, _z]; _moved pushBack _k };
                _k params ["_i", "_j"];
                {
                    // the ground tiles Earthworks lays over a square with a corner of its own follow the new height
                    _x params ["_ti", "_tj"];
                    if ([[_ti, _tj], [_ti + 1, _tj], [_ti, _tj + 1], [_ti + 1, _tj + 1]] findIf { _x call _held } >= 0) then { _tiles set [_x, true] };
                } forEach [[_i, _j], [_i - 1, _j], [_i, _j - 1], [_i - 1, _j - 1]];
            };
            [_px, _py, [_z, _now] select _mine]
        };
        if (count _tiles > 0 && {!isNil "earthworks_fnc_updateCover"}) then { [keys _tiles, _moved] call earthworks_fnc_updateCover };
        _out
    };

    default { false };
};
