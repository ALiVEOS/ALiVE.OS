/*
    NEO_fnc_transportStayDown
    #1410: keeps a transport helicopter down where it was sent to land. Now and then the game drops a landing half a second
    after the wheels touch: the helicopter climbs back to its flight height and hangs there with no order. If it climbs within
    10 s of touching down, it gets its landing order again: GET OUT the first time, then back over the place and a plain LAND,
    engine off, as medevac does (NEO_fnc_transportMedevac).
    Server-side, started by transport.fsm once the landing is ordered (task LAND). Ends with the next order.
    Params: [helicopter, number of the order (NEO_radioOrderRun), callsign]
    Author: Jman
*/
params ["_chopper", "_run", "_callsign"];
if (!isServer) exitWith {};
private _fnc_mine = { alive _chopper && {canMove _chopper} && {alive driver _chopper} && {(_chopper getVariable ["NEO_radioOrderRun", 0]) == _run} && {isNil { _chopper getVariable "NEO_radioTransportNewTask" }} };
// somebody else is flying it: a player, a unit a Zeus is steering, or a pilot whose seat is being given back
private _fnc_ownPilot = { private _at = driver _chopper; !isPlayer _at && {isNull (_at getVariable ["bis_fnc_moduleRemoteControl_owner", objNull])} && {!([_chopper] call NEO_fnc_pilotAway)} };
private _t = time;
waitUntil { sleep 0.1; !(call _fnc_mine) || {isTouchingGround _chopper} || {time - _t > 180} };
if (!(call _fnc_mine) || {!isTouchingGround _chopper}) exitWith {};
// over the sea bed or a deck the height above the terrain says nothing, so it is measured from where it stood
private _spot = getPosASL _chopper; private _damage = damage _chopper; private _until = time + 10; private _tries = 0; private _again = false;
while { call _fnc_mine && {time < _until} && {_tries < 4} } do {
    sleep 0.1;
    private _down = isTouchingGround _chopper;
    if (_down) then { _spot = getPosASL _chopper; _again = false };
    // hit since it landed: the pilot may leave
    if (damage _chopper > _damage + 0.02) exitWith {};
    // it climbs, or the last try didn't bring it down
    if (!_down && {_again || {((getPosASL _chopper) select 2) - (_spot select 2) > 3 && {((velocity _chopper) select 2) > 0.5}}} && {call _fnc_ownPilot}) then {
        _tries = _tries + 1;
        private _mode = ["LAND", "GET OUT"] select (_tries == 1);
        ["ALiVE Combat Support - %1 (%2) took off again by itself after landing; it's told to land again (time %3, %4)", _callsign, typeOf _chopper, _tries, _mode] call ALiVE_fnc_dump;
        if (_tries > 1) then {
            [_chopper, ASLToATL _spot] call ALiVE_fnc_doMoveRemote;
            _t = time;
            waitUntil { sleep 0.5; !(call _fnc_mine) || {time - _t > 3 && {(_chopper distance2D _spot) < 60}} || {time - _t > 40} };
        };
        if (call _fnc_mine && {call _fnc_ownPilot}) then { [_chopper, _mode] call ALiVE_fnc_landRemote };
        // down again; or, after 20 s, still up and not on its way down (close to the ground it slows down to land); or a minute gone
        _t = time;
        waitUntil { sleep 0.1; !(call _fnc_mine) || {time - _t > 1 && {isTouchingGround _chopper}} || {time - _t > 20 && {((velocity _chopper) select 2) > -0.5} && {((getPos _chopper) select 2) > 8}} || {time - _t > 60} };
        _again = !isTouchingGround _chopper;
        if (!_again && {call _fnc_mine}) then { ["ALiVE Combat Support - %1 is on the ground again, %2 m from where it stood", _callsign, round (_chopper distance2D _spot)] call ALiVE_fnc_dump };
        _until = time + 10;
    };
};
