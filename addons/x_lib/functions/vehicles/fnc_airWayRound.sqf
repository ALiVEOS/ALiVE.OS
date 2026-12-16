#include "\x\alive\addons\x_lib\script_component.hpp"
SCRIPT(airWayRound);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_airWayRound

Description:
    Does a flight from one point to another pass through the reach of enemy air
    defence known to be there (ALIVE_fnc_airThreatAt), and if so, is there a way
    round it by one waypoint beside the circle?

    Only the nearest circle in the way is gone round, by its shorter side that is
    clear of every other known site, and only within twice the straight line. A
    circle over either end is left out: the target can't be avoided, and a
    helicopter isn't sent to a covered one anyway. The waypoint is pushed out from
    the site in 250 m steps until both legs clear its circle with room to spare,
    since an aircraft lets a waypoint go a little short of it and cuts the corner.

    Used by the ATO when it plans a sortie (a helicopter with no way round is not
    sent) and when it flies one (the waypoint of each leg).

Parameters:
    0: SIDE or STRING - the side whose aircraft would fly
    1: ARRAY - from
    2: ARRAY - to

Returns:
    ARRAY - [] when no known air defence is in the way, otherwise
    [waypoint, why, site position, reach, class, way round length, straight length]
    where waypoint is [] when there is no way round and why says which:
    "both sides are blocked", or that the way round is too long

Examples:
    (begin example)
    _r = [west, getPos _heli, _target] call ALIVE_fnc_airWayRound;
    if (_r isNotEqualTo [] && {(_r select 0) isEqualTo []}) then { // no way round };
    (end)

See Also:
    ALIVE_fnc_airThreatAt

Author:
    Jman
---------------------------------------------------------------------------- */

#define MARGIN 500
#define STRETCH 2
#define REACHED 800

params [["_side", sideUnknown, [sideUnknown, ""]], ["_from", [], [[]]], ["_to", [], [[]]]];

if (count _from < 2 || {count _to < 2} || {isNil "ALiVE_fnc_airThreatAt"}) exitWith { [] };

private _segDist = {
    params ["_c", "_a", "_b"];
    private _ab = [(_b select 0) - (_a select 0), (_b select 1) - (_a select 1)];
    private _len2 = ((_ab select 0) ^ 2) + ((_ab select 1) ^ 2);
    private _t = if (_len2 > 0) then { (((((_c select 0) - (_a select 0)) * (_ab select 0)) + (((_c select 1) - (_a select 1)) * (_ab select 1))) / _len2) max 0 min 1 } else { 0 };
    _c distance2D [(_a select 0) + (_ab select 0) * _t, (_a select 1) + (_ab select 1) * _t, 0]
};

private _threats = ([_side, [], 0, true] call ALiVE_fnc_airThreatAt) select {
    (_from distance2D (_x select 0)) >= ((_x select 1) + MARGIN) && {(_to distance2D (_x select 0)) >= ((_x select 1) + MARGIN)}
};
if (_threats isEqualTo []) exitWith { [] };

private _block = _threats select { ([_x select 0, _from, _to] call _segDist) < ((_x select 1) + MARGIN) };
if (_block isEqualTo []) exitWith { [] };

_block = [_block, [], { _from distance2D (_x select 0) }, "ASCEND"] call BIS_fnc_sortBy;
(_block select 0) params ["_c", "_reach", "_class"];
private _straight = _from distance2D _to;
private _dir = _from getDir _to;
private _best = []; private _bestLen = 1e9; private _long = 0;
private _wide = _reach + MARGIN;
{
    // push the waypoint out from the site until both legs clear its circle, or the way round grows too long
    private _off = _x;
    private _h = _wide * 1.05; private _p = []; private _len = 0;
    while {
        _p = _c getPos [_h, _dir + _off];
        _p = [_p select 0, _p select 1, 0];
        _len = (_from distance2D _p) + (_p distance2D _to);
        _len <= STRETCH * _straight
        // the aircraft lets the waypoint go up to REACHED short of it and cuts the corner, so
        // both legs keep half that much more room (the corner it cuts is shallow)
        && {([_c, _from, _p] call _segDist) < (_wide + REACHED / 2) || {([_c, _p, _to] call _segDist) < (_wide + REACHED / 2)}}
    } do { _h = _h + 250 };
    if (_len > STRETCH * _straight) then { _long = _long + 1 } else {
        // and that side must not run into any other site
        private _clear = (_threats findIf {
            ([_x select 0, _from, _p] call _segDist) < ((_x select 1) + MARGIN)
            || {([_x select 0, _p, _to] call _segDist) < ((_x select 1) + MARGIN)}
        }) < 0;
        if (_clear && {_len < _bestLen}) then { _best = _p; _bestLen = _len };
    };
} forEach [90, -90];

private _why = switch (_long) do {
    case 2: { format ["the way round is over %1 m against %2 m straight", round (STRETCH * _straight), round _straight] };
    case 1: { format ["one way round is blocked and the other is over %1 m against %2 m straight", round (STRETCH * _straight), round _straight] };
    default { "both sides are blocked" };
};

[_best, _why, _c, _reach, _class, _bestLen, _straight]
