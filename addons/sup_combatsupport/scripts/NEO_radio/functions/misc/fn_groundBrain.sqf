/*
    NEO_fnc_groundBrain
    #690: the order loop of a Combat Support ground transport (truck, armoured car, APC),
    the ground twin of transport.fsm. Server-side, one per vehicle.

    Orders arrive from the tablet as NEO_radioGroundNewTask = [task, posA, amount, player, posB, round known enemy]:
      PICKUP  drive to A, wait there for players to board (status CARGO) until the next order
      MOVE    drive to A, wait for orders
      PATROL  drive between A and B along the roads until the next order
      RTB     drive back to base
    A new order replaces the one under way: each order gets a run number, and the script
    driving the old one stops when the number moves on. A vehicle that can't move (shot
    tyres, a wrecked engine) waits as IMMOBILE for repair instead of being written off; it is
    only lost when it is destroyed, or its crew is dead, gone, or has been out of it for 15 minutes.

    Params: [vehicle, group, callsign, base position, direction, class, respawn seconds, code, audio]
    Author: Jman
*/

params ["_veh", "_grp", "_callsign", "_base", "_dir", "_type", "_respawn", "_code", ["_audio", false], ["_settings", []]];
if (!isServer || {isNull _veh}) exitWith {};

_veh setVariable ["ALIVE_CombatSupport_Base", +_base, true];
_veh setVariable ["NEO_radioGroundUnitStatus", "NONE", true];
_veh setVariable ["NEO_radioGroundRun", 0, true];
// [unused, speed, roe] in the same slots the air transport keeps, so the tablet's combo code carries over
_veh setVariable ["NEO_radioGroundUnitProperties", [1, 1, 1], true];
_veh lockDriver true;
_veh allowCrewInImmobile true;
_veh setUnloadInCombat [false, false];
_grp setBehaviour "CARELESS";
_grp setCombatMode "BLUE";
{ _x disableAI "FSM" } forEach (units _grp);

[_veh] spawn NEO_fnc_transportGunnerDefend;
if (_veh getVariable ["NEO_groundMineCheck", true]) then { [_veh] spawn NEO_fnc_groundMineCheck };

_veh setVariable ["NEO_groundCallsign", _callsign, true];
// a radio line from the crew, put together on each player's machine; needs _veh in scope
private _fnc_say = {
    params ["_key", ["_args", []]];
    [[_veh, [_key, _veh getVariable ["NEO_groundCallsign", ""]] + _args, "side"], "NEO_fnc_messageBroadcast", true, false] spawn BIS_fnc_MP;
};
private _fnc_crewAboard = { (units _grp) select { alive _x && {vehicle _x == _veh} } };
// A crew that has all bailed out of a damaged hull and stays by it is not lost yet (#1278): the transport was written
// off the moment the last man got out, its driver's seat still locked, so once the vehicle was repaired only the gunner
// could get back in and it never took another order. It is held for 15 minutes while any of its crew is alive within
// 150 m; repaired in that time, the crew is put back aboard below. After that, or with the crew dead or gone, it is lost
private _fnc_crewNear = { (units _grp) select { alive _x && {vehicle _x != _veh} && {!isPlayer _x} && {lifeState _x != "INCAPACITATED"} && {(_x distance _veh) < 150} } };
private _outSince = -1;     // when the last of the crew got out; -1 with anyone aboard
private _bailed = false;    // the whole crew got out and hasn't been put back yet
private _bailedAt = 0;
private _remounts = 0;      // put back at most 3 times: a crew that keeps leaving a hull it won't stay in is left be
private _fnc_held = {
    if ((call _fnc_crewAboard) isNotEqualTo []) exitWith { _outSince = -1; true };
    if (_outSince < 0) then {
        _outSince = time; _bailed = true; _bailedAt = time;
        ["ALiVE Combat Support - ground transport %1: its crew is all out of it at %2 (can move %3); held for 15 minutes while they stay near", _callsign, mapGridPosition _veh, canMove _veh] call ALiVE_fnc_dump;
    };
    (time - _outSince) < 900 && {(call _fnc_crewNear) isNotEqualTo []}
};

// Somebody else's AI in the driver's seat (#1408): a player's recruit changes from a passenger seat to it right through the
// lock and sits its driver in the back. They counted as the driver, so the orders went to them, and once they were out the
// vehicle stood there without one
private _own = units _grp;
private _first = driver _veh;   // the driver it started with: gets the seat back before anyone else of the crew
private _strangerWas = false;   // the crew being out is somebody else's doing: put back at once, and not counted
// A vehicle belongs to the machine its driver is on, and keeps to it when they get out. The lock and the seats only
// answer there, so each of these goes to where the vehicle or the man is
private _fnc_lock = {
    params ["_on"];
    private _t = time;
    waitUntil { [_veh, _on] remoteExecCall ["lockDriver", _veh]; sleep 0.25; (lockedDriver _veh) isEqualTo _on || {time - _t > 3} };
};
private _fnc_out = {
    params ["_man"];
    private _t = time;
    waitUntil { [_man] remoteExecCall ["moveOut", _man]; sleep 0.5; isNull objectParent _man || {time - _t > 3} };
};

private _run = 0;
while { alive _veh && {call _fnc_held} } do {
    sleep 1;

    // an empty driver's seat (a player took it and got out again, say) stayed empty, and so did one with the driver
    // dead in it: the seat is locked, which keeps the crew out too, so every order went nowhere (AshTray on Discord,
    // 6 Nov). The driver is put back, or the next of the crew takes the seat
    // (a crew that bailed out gets half a minute first, and isn't sent back into a hull it has left 3 times)
    private _was = [_veh, _own, _grp] call NEO_fnc_driverStranger;
    private _stranger = !isNull _was;
    if (_stranger) then { _strangerWas = true } else { if (!_bailed && {alive driver _veh}) then { _strangerWas = false } };
    // in the back or beside it, its driver changes seats with them: nobody has to stop or get out for that
    if (_stranger && {alive _first} && {!isPlayer _first} && {lifeState _first != "INCAPACITATED"} && {(_first distance _veh) < 60}) then {
        private _name = name _was;
        if ([_veh, _first] call NEO_fnc_driverSeatBack) then {
            _stranger = false;
            ["ALiVE Combat Support - ground transport %1: %2, who isn't one of its crew, was in the driver's seat; %3 is back in it", _callsign, _name, name _first] call ALiVE_fnc_dump;
        };
    };
    if ((!alive driver _veh || _stranger) && {canMove _veh} && {time >= (_veh getVariable ["NEO_groundReseatAt", 0])}
        && {!_bailed || {_strangerWas} || {time - _bailedAt >= 30 && {_remounts < 3}}}) then {
        _veh setVariable ["NEO_groundReseatAt", time + 10];
        private _crew = (units _grp) select { alive _x && {!isPlayer _x} && {lifeState _x != "INCAPACITATED"} };
        private _i = _crew findIf { vehicle _x != _veh && {(_x distance _veh) < 60} };
        private _drv = if (_i >= 0) then { _crew select _i } else { (_crew select { vehicle _x == _veh }) param [0, objNull] };
        if (_first in _crew && {(_first distance _veh) < 60}) then { _drv = _first };
        if (!isNull _drv) then {
            _was = driver _veh;
            // nobody is put out of a moving vehicle
            if (_stranger && {abs speed _veh > 3}) then {
                private _t = time;
                waitUntil { [_was] remoteExecCall ["doStop", _was]; sleep 1; abs speed _veh <= 3 || {time - _t > 10} };
            };
            // the lock holds against the move too, so it is lifted for the moment it takes
            [false] call _fnc_lock;
            // whoever is in the seat is taken out of it first, a dead driver too
            if (!isNull _was) then { [_was] call _fnc_out };
            if (vehicle _drv == _veh) then { [_drv] call _fnc_out };
            private _t = time;
            waitUntil {
                [_drv, _veh] remoteExecCall ["assignAsDriver", _drv];
                [_drv, _veh] remoteExecCall ["moveInDriver", _drv];
                sleep 1; driver _veh == _drv || {time - _t > 4}
            };
            [true] call _fnc_lock;
            // a stranger rides along if there is a seat, and stays beside the vehicle if there is none
            private _seat = "";
            if (_stranger && {alive _was}) then {
                [_was] remoteExecCall ["unassignVehicle", _was];
                _seat = ", who was in it, stays outside: no free seat";
                if ((_veh emptyPositions "cargo") > 0) then {
                    [_was, _veh] remoteExecCall ["assignAsCargo", _was];
                    [_was, _veh] remoteExecCall ["moveInCargo", _was];
                    _seat = ", who was in it, rides as a passenger";
                };
                _seat = format [" (%1%2)", name _was, _seat];
            };
            ["ALiVE Combat Support - ground transport %1: driver's seat was %4, %2 put back in it: %3%5", _callsign, name _drv,
                ["failed", "done"] select (driver _veh == _drv), ["empty", "taken"] select _stranger, _seat] call ALiVE_fnc_dump;
        };
    };
    // the rest of a crew that bailed out follows the driver back in, once the hull can move again
    if (_bailed && {canMove _veh} && {alive driver _veh} && {isNull ([_veh, _own, _grp] call NEO_fnc_driverStranger)} && {!(_veh getVariable ["NEO_groundDisarming", false])}) then {
        private _back = call _fnc_crewNear;
        { _x moveInAny _veh } forEach _back;
        _bailed = false;
        if (!_strangerWas) then { _remounts = _remounts + 1 };
        _strangerWas = false;
        ["ALiVE Combat Support - ground transport %1: able to move with its crew out of it, driver back in and %2 more put aboard (time %3 of 3)", _callsign, count _back, _remounts] call ALiVE_fnc_dump;
    };

    // can't move (wrecked wheels or engine, or an empty tank): hold for repair or fuel. A road
    // patrol carries on afterwards; any other order has stopped and waits for the next one
    if (!canMove _veh || {fuel _veh < 0.02}) then {
        private _was = _veh getVariable ["NEO_radioGroundUnitStatus", "NONE"];
        _veh setVariable ["NEO_radioGroundUnitStatus", "IMMOBILE", true];
        ["STR_ALIVE_CS_MSG_GR_IMMOBILE"] call _fnc_say;
        waitUntil { sleep 2; (canMove _veh && {fuel _veh >= 0.02}) || {!alive _veh} || {!(call _fnc_held)} };
        if (alive _veh && {canMove _veh}) then {
            _veh setVariable ["NEO_radioGroundUnitStatus", ["NONE", _was] select (_was in ["NONE", "CARGO", "PATROL"]), true];
            ["STR_ALIVE_CS_MSG_GR_MOBILE"] call _fnc_say;
        };
    };

    // an order given while the crew works on a device waits until they're done with it
    private _new = _veh getVariable ["NEO_radioGroundNewTask", []];
    if (_new isNotEqualTo [] && {!(_veh getVariable ["NEO_groundDisarming", false])}) then {
        _veh setVariable ["NEO_radioGroundNewTask", nil, true];
        // a supply truck is on its way to service it: it stays put until that is done
        if (_veh getVariable ["ALIVE_resupply_inProgress", false]) exitWith { ["STR_ALIVE_CS_MSG_GR_RESUPPLYING"] call _fnc_say };
        _run = _run + 1;
        _veh setVariable ["NEO_radioGroundRun", _run, true];
        _veh setVariable ["NEO_radioCurrentTask", _new, true];
        // the Route box choice rides in the order; an order without one (an escort let go) takes the module setting
        _new params ["_task", ["_posA", []], ["_amount", 0], ["_caller", objNull], ["_posB", []], ["_avoid", _veh getVariable ["NEO_transportRoute", NEO_radioLogic getVariable ["combatsupport_groundavoid", false]]]];
        _task = toUpper _task;
        [_veh] call NEO_fnc_groundStop;
        switch (_task) do {
            case "MOVE";
            case "PICKUP": {
                _veh setVariable ["NEO_radioGroundUnitStatus", "MISSION", true];
                [_veh, _task, _posA, _run, _fnc_say, _avoid] spawn {
                    params ["_veh", "_task", "_posA", "_run", "_fnc_say", "_avoid"];
                    // by road, then off it for the last stretch to the point itself, up to 150 m
                    private _arrived = [_veh, _posA, _run, true, 150, _avoid] call NEO_fnc_groundDrive;
                    if (!_arrived || {(_veh getVariable ["NEO_radioGroundRun", -1]) != _run}) exitWith {};
                    if (_task == "PICKUP") then {
                        _veh setVariable ["NEO_radioGroundUnitStatus", "CARGO", true];
                        ["STR_ALIVE_CS_MSG_GR_WAITING", [mapGridPosition _veh]] call _fnc_say;
                    } else {
                        _veh setVariable ["NEO_radioGroundUnitStatus", "NONE", true];
                        ["STR_ALIVE_CS_MSG_GR_ARRIVED", [mapGridPosition _veh]] call _fnc_say;
                    };
                };
            };
            case "RTB": {
                _veh setVariable ["NEO_radioGroundUnitStatus", "RTB", true];
                [_veh, _run, _fnc_say, _avoid] spawn {
                    params ["_veh", "_run", "_fnc_say", "_avoid"];
                    // home is where it was placed, not the nearest road
                    private _arrived = [_veh, _veh getVariable ["ALIVE_CombatSupport_Base", getPosATL _veh], _run, false, 0, _avoid] call NEO_fnc_groundDrive;
                    if (!_arrived || {(_veh getVariable ["NEO_radioGroundRun", -1]) != _run}) exitWith {};
                    _veh setVariable ["NEO_radioGroundUnitStatus", "NONE", true];
                    ["STR_ALIVE_CS_MSG_GR_HOME"] call _fnc_say;
                };
            };
            case "PATROL": {
                _veh setVariable ["NEO_radioGroundUnitStatus", "PATROL", true];
                ["STR_ALIVE_CS_MSG_GR_PATROL_START", [mapGridPosition _posA, mapGridPosition _posB]] call _fnc_say;
                [_veh, _posA, _posB, _run, _avoid] spawn NEO_fnc_groundRoadPatrol;
            };
            default {
                _veh setVariable ["NEO_radioGroundUnitStatus", "NONE", true];
                ["ALiVE Combat Support - ground transport %1: unknown order %2", _callsign, _task] call ALiVE_fnc_dump;
            };
        };
    };
};

// lost: destroyed, or no living crew left aboard. Said in the RPT every time, with where the crew were: a
// transport taken off the list waits out its respawn time with nothing else to show why (#1140)
["ALiVE Combat Support - ground transport %1 (%2) is lost at %3: %4; its crew %5. %6", _callsign, _type, mapGridPosition _veh,
    ["it has no living crew of its own aboard", "it is destroyed"] select (!alive _veh),
    (units _grp) apply { [typeOf _x, alive _x, ["out of it", "aboard"] select (vehicle _x == _veh), round (_x distance _veh)] },
    if (_veh getVariable ["NEO_groundRemoved", false]) then { "It was removed by the mission" } else {
        // the last one of its callsign doesn't come back: said so, not "until it respawns"
        ["It is taken off the list until it respawns", "It is taken off the list; no respawns are left for it"] select ((["GROUND", _callsign, "GROUND_RESPAWN_LIMIT"] call NEO_fnc_respawnLeft) == 0)
    }] call ALiVE_fnc_dump;
_veh setVariable ["NEO_radioGroundRun", -1, true];
_veh setVariable ["NEO_radioGroundUnitStatus", "KILLED", true];
if !(_veh getVariable ["NEO_groundRemoved", false]) then {
    [_veh, _grp, _callsign, _base, _dir, _type, _respawn, _code, _audio, _settings] spawn ALIVE_fnc_RespawnGroundAsset;
};
