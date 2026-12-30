/*
    NEO_fnc_pilotSeatWatch
    #1409: gives the pilot's seat of a Combat Support helicopter or CAS aircraft back to its own pilot when somebody else's
    AI has taken it. The order scripts (transport.fsm, cas.fsm) take anyone living in that seat for the pilot, and write the
    aircraft off the moment it is empty: a recruit who took the seat and got out again cost the players the helicopter.
    Server-side, started by those scripts, one per aircraft.
    Params: [aircraft, its group, callsign]
    Author: Jman
*/
params ["_veh", "_grp", "_callsign"];
if (!isServer || {isNull _veh} || {unitIsUAV _veh}) exitWith {};
private _own = units _grp;
private _pilot = driver _veh;
private _failed = 0;
// read by NEO_fnc_pilotAway
private _fnc_note = { _veh setVariable ["NEO_pilotSeat", [_pilot, _own, _grp, _failed > 0]] };
call _fnc_note;
while { alive _veh && {(_veh getVariable ["NEO_radioTrasportUnitStatus", ""]) != "KILLED"} && {(_veh getVariable ["NEO_radioCasUnitStatus", ""]) != "KILLED"} } do {
    sleep 0.5;
    private _now = driver _veh;
    if (_now == _pilot) then { if (_failed > 0) then { _failed = 0; call _fnc_note } };
    if (_now != _pilot) then {
        // one of its own crew at the controls is its pilot from now on
        if (alive _now && {_now in _own || {group _now == _grp}}) exitWith { _pilot = _now; _failed = 0; call _fnc_note };
        private _other = [_veh, _own, _grp] call NEO_fnc_driverStranger;
        if (isNull _other || {!alive _pilot} || {isPlayer _pilot} || {lifeState _pilot == "INCAPACITATED"} || {(_pilot distance _veh) > 60}) exitWith {};
        private _name = name _other;
        _veh setVariable ["NEO_pilotHold", true];
        private _done = [_veh, _pilot] call NEO_fnc_driverSeatBack;
        // said once when it doesn't work, then tried again every 10 s
        if (_done || {_failed == 0}) then {
            ["ALiVE Combat Support - %1 (%2): %3, who isn't one of its crew, was in the pilot's seat; %4 is back in it: %5", _callsign, typeOf _veh, _name, name _pilot, ["no", "yes"] select _done] call ALiVE_fnc_dump;
        };
        if (_done) then {
            // the pilot may have lost the order with the seat, so the last one is given again, never on the ground: the helicopter
            // could take off from its stand or a pick-up with no order. A CAS plane is told to land by other means, so not to one
            private _t = time;
            waitUntil { sleep 0.1; owner _veh == owner _pilot || {time - _t > 3} };
            if (alive _veh && {driver _veh == _pilot} && {!isTouchingGround _veh} && {((getPosATL _veh) select 2) > 3 || {vectorMagnitude velocity _veh > 3}}
                && {!(_veh isKindOf "Plane") || {isNil { _veh getVariable "NEO_radioCasUnitStatus" }}}) then {
                (_veh getVariable ["ALiVE_CS_flightOrder", []]) params [["_kind", ""], "_to"];
                if (_kind == "MOVE") then { [_veh, _to] call ALiVE_fnc_doMoveRemote };
                if (_kind == "LAND") then { [_veh, _to] call ALiVE_fnc_landRemote };
            };
            sleep 1;
        };
        _failed = [_failed + 1, 0] select _done;
        call _fnc_note;
        _veh setVariable ["NEO_pilotHold", false];
        if (!_done) then { sleep 10 };
    };
};
