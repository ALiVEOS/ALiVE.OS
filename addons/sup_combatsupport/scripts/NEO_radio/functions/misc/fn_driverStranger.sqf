/*
    NEO_fnc_driverStranger
    #1408: the AI in the driver's or pilot's seat of a Combat Support vehicle when they belong to neither its crew nor its
    group: a player's recruit, say, who was a passenger and changed seats (the seat's lock doesn't stop that).
    A player keeps the seat, and so does a unit a Zeus is steering.
    Params: [vehicle, crew it started with, its group]
    Returns: the one in the seat, or objNull
    Author: Jman
*/
params ["_veh", "_own", "_grp"];
private _at = driver _veh;
if (!alive _at || {isPlayer _at} || {_at in _own} || {group _at == _grp} || {!isNull (_at getVariable ["bis_fnc_moduleRemoteControl_owner", objNull])}) exitWith { objNull };
_at
