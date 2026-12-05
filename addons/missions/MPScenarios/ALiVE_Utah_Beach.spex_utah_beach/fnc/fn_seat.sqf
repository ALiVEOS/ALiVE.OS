/*
    Author: Jman
    Date: 04/12/2026

    Description:
        Seats a player in a landing craft as a passenger, never at the helm: the coxswain drives (initServer.sqf).
        Tries a cargo seat first, then any empty gunner or turret seat. Used by each slot's init line and by
        utah_fnc_boardBoat.

    Parameter(s):
        0: OBJECT - the unit to seat
        1: OBJECT - the landing craft

    Returns:
        true if the unit is aboard that craft [BOOL]
*/

params [["_unit", objNull, [objNull]], ["_boat", objNull, [objNull]]];

if (!local _unit || {!alive _unit} || {!alive _boat}) exitWith {false};
if (vehicle _unit == _boat) exitWith {true};

if ((_boat emptyPositions "cargo") > 0) then { _unit moveInCargo _boat };
if (vehicle _unit == _unit) then {
    {
        _x params ["_who", "_role", "", "_path"];
        if (isNull _who && {_role in ["gunner", "turret"]}) exitWith { _unit moveInTurret [_boat, _path] };
    } forEach (fullCrew [_boat, "", true]);
};

vehicle _unit == _boat
