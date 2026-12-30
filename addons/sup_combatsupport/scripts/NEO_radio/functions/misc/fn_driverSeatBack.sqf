/*
    NEO_fnc_driverSeatBack
    #1408: the vehicle's own driver or pilot changes seats with whoever is in the driver's seat. The seat is never empty on
    the way, so it works in flight and with the seat locked, and the other one ends up in the seat the driver leaves.
    A driver standing outside gets a passenger seat first, if one is free.
    Scheduled callers only. Orders go to the machine each of them is on.
    Params: [vehicle, driver to get the seat]
    Returns: true when they have it
    Author: Jman
*/
params ["_veh", "_drv"];
private _was = driver _veh;
if (vehicle _drv != _veh) then {
    if (!isNull objectParent _drv || {(_veh emptyPositions "cargo") < 1}) exitWith {};
    [_drv, _veh] remoteExecCall ["moveInCargo", _drv];
    private _t = time;
    waitUntil { sleep 0.2; vehicle _drv == _veh || {time - _t > 2} };
};
if (vehicle _drv != _veh) exitWith { driver _veh == _drv };
private _tries = 0;
while { _tries < 4 && {alive _drv} && {vehicle _drv == _veh} && {driver _veh != _drv} && {!isPlayer driver _veh} } do {
    _tries = _tries + 1;
    [_drv, ["moveToDriver", _veh]] remoteExecCall ["action", _drv];
    private _t = time;
    waitUntil { sleep 0.1; driver _veh == _drv || {time - _t > 1} };
};
if (driver _veh != _drv) exitWith { false };
[_drv, _veh] remoteExecCall ["assignAsDriver", _drv];
if (alive _was && {vehicle _was == _veh}) then { [_was, _veh] remoteExecCall ["assignAsCargo", _was] };
true
