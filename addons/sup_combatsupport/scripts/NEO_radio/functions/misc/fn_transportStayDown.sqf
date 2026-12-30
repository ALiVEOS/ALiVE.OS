/*
    NEO_fnc_transportStayDown
    #1410: keeps a transport helicopter where it was sent to land, for as long as it has that order (task LAND).
    It lands with a plain LAND and waits with its engine off, like LAND (ENG OFF). In tests a helicopter waiting with its engine
    running often took off again while men got out and others got in, whatever landing order it had; with the engine off none did.
    The next order starts the engine again (ALiVE_fnc_doMoveRemote).
    Should it climb all the same, it's told to land again, and from the second try on it flies back over the place first.
    Server-side, started by transport.fsm once the landing is ordered. Ends with the next order, a player or a Zeus at the
    controls, a hit, or a pilot or helicopter that is lost.
    Params: [helicopter, number of the order (NEO_radioOrderRun), callsign]
    Author: Jman
*/
params ["_chopper", "_run", "_callsign"];
if (!isServer) exitWith {};
private _fnc_mine = { alive _chopper && {canMove _chopper} && {alive driver _chopper} && {(_chopper getVariable ["NEO_radioOrderRun", 0]) == _run} && {isNil { _chopper getVariable "NEO_radioTransportNewTask" }} };
// somebody else is flying it: a player, or a unit a Zeus is steering
private _fnc_taken = { private _at = driver _chopper; isPlayer _at || {!isNull (_at getVariable ["bis_fnc_moduleRemoteControl_owner", objNull])} };
waitUntil { sleep 0.2; !(call _fnc_mine) || {isTouchingGround _chopper} };
if !(call _fnc_mine) exitWith {};
// over the sea bed or a deck the height above the terrain says nothing, so it is measured from where it stood
private _spot = getPosASL _chopper; private _damage = damage _chopper; private _tries = 0;
while { call _fnc_mine && {!(call _fnc_taken)} && {damage _chopper <= _damage + 0.02} && {_tries < 4} } do {
    sleep 0.2;
    // while its pilot is being given the seat back (#1409), it's left alone
    if !([_chopper] call NEO_fnc_pilotAway) then {
        if (isTouchingGround _chopper) then {
            _spot = getPosASL _chopper; _tries = 0;
        } else {
            // it climbs, or the last try didn't bring it down
            if (_tries > 0 || {((getPosASL _chopper) select 2) - (_spot select 2) > 3 && {((velocity _chopper) select 2) > 0.5}}) then {
                _tries = _tries + 1;
                ["ALiVE Combat Support - %1 (%2) took off again by itself after landing; it's told to land again (time %3)", _callsign, typeOf _chopper, _tries] call ALiVE_fnc_dump;
                private _t = time;
                if (_tries > 1) then {
                    [_chopper, ASLToATL _spot] call ALiVE_fnc_doMoveRemote;
                    waitUntil { sleep 0.5; !(call _fnc_mine) || {time - _t > 3 && {(_chopper distance2D _spot) < 60}} || {time - _t > 40} };
                };
                if (call _fnc_mine && {!(call _fnc_taken)} && {!([_chopper] call NEO_fnc_pilotAway)}) then { [_chopper, "LAND"] call ALiVE_fnc_landRemote };
                // down again; or, after 20 s, still up and not on its way down (close to the ground it slows down to land); or a minute gone
                _t = time;
                waitUntil { sleep 0.2; !(call _fnc_mine) || {time - _t > 1 && {isTouchingGround _chopper}} || {time - _t > 20 && {((velocity _chopper) select 2) > -0.5} && {((getPos _chopper) select 2) > 8}} || {time - _t > 60} };
                if (isTouchingGround _chopper && {call _fnc_mine}) then { ["ALiVE Combat Support - %1 is on the ground again, %2 m from where it stood", _callsign, round (_chopper distance2D _spot)] call ALiVE_fnc_dump };
            };
        };
    };
};
