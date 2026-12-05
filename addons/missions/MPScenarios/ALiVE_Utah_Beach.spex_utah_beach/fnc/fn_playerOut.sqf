/*
    Author: Jman
    Date: 04/12/2026

    Description:
        When a craft's ramp drops, takes a player seated in its hold out of the seat with the AI (AS, UTST6): stood on
        the hold floor just behind the ramp, facing the bow, the same spot the server gives the AI (UTAH_fnc_toDeck),
        then the landing hint. The server sends it to the machine where the unit is local, so the move sticks. A NUC
        test runs it on a stand-in AI (UTAH_standIn), which has no hint.

    Parameter(s):
        0: OBJECT - the unit
        1: OBJECT - the landing craft

    Returns:
        nothing
*/

params [["_unit", objNull, [objNull]], ["_boat", objNull, [objNull]]];

if (!canSuspend) exitWith { _this spawn utah_fnc_playerOut };
if (isNull _unit || {!local _unit}) exitWith {};

private _how = "not aboard";
if (alive _unit && {vehicle _unit == _boat} && {_unit != driver _boat}) then {
    moveOut _unit;
    private _t = time + 2;
    waitUntil { sleep 0.05; vehicle _unit == _unit || {time > _t} };
    _how = "still seated";
    if (vehicle _unit == _unit) then {
        _how = "out, ramp not down";
        if ((_boat doorPhase "ramp_rotate") > 0.9) then {
            _how = "out, no hold floor found";
            private _y = (((boundingBoxReal _boat) select 1) select 1) - 3;
            private _side = 0.9 - random 1.8;
            private _hit = (lineIntersectsSurfaces [_boat modelToWorldWorld [_side, _y, 3], _boat modelToWorldWorld [_side, _y, -3], _unit, objNull, true, 4, "GEOM", "FIRE"])
                select { (_x select 2) isEqualTo _boat };
            if (_hit isNotEqualTo []) then {
                _unit setPosASL (((_hit select 0) select 0) vectorAdd [0, 0, 0.05]);
                _how = "on the hold floor";
            };
            _unit setDir (getDir _boat);
        };
    };
};
[format ["| Utah Beach - %1 put out of %2 at the ramp: %3", name _unit, vehicleVarName _boat, _how]] remoteExecCall ["ALiVE_fnc_dump", 2];
if (hasInterface && {_unit == player} && {!isNil "UTAH_fnc_landedHint"}) then { [] call UTAH_fnc_landedHint };
