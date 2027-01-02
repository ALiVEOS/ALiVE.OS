// NEO_fnc_casRearmService
// ------------------------------------------------------------------
// Rearm-by-landing cycle for a Combat Support aircraft, spawned by the
// cas.fsm RTB state (__2) the same way the attack states spawn
// NEO_fnc_casScriptedAttack. Runs alongside the FSM's own landing flow
// and covers the two things the FSM cannot do on its own:
//
//   1. LANDING WATCHDOG - the FSM waits for "on the ground within 20m of
//      the spawn position", which a landAt taxi rarely satisfies. If the
//      aircraft has not parked within the timeout, it is teleported onto
//      the airfield's taxi-in parking point (mil_ato's parking recipe:
//      damage-proofed move, engine off, settle) and flagged parked so the
//      FSM's at_base gate releases.
//
//   2. SERVICE WAIT - when the aircraft flew home because it was low on
//      ammo/fuel/damaged (ALIVE_resupply_needsService, set by the attack
//      loop's RTB hand-off), hold it parked while the resupply watchdog
//      dispatches a ground truck. If the truck cycle never completes,
//      FORCE-RECOVER: fully rearm/refuel/repair, teleport the aircraft
//      back into the air over the field and queue a loiter at its base so
//      it re-enters normal tasking. The asset is never left wedged.
//
// A player-ordered RTB (no service flag) only gets the landing watchdog.
// A plane-type drone is held down and put on its stand the same way. While a player is at its controls it
// is left alone, and its landing starts afresh once they let go. Other drones are left to the FSM.
//
// Params: [_veh, _grp, _callsign, _airport, _base, _audio, _standDir]
// Returns: nothing
//
// Author: Jman
// ------------------------------------------------------------------

params ["_veh", "_grp", "_callsign", "_airport", "_base", "_audio", ["_standDir", -1]];

if (isNull _veh || {!alive _veh}) exitWith {};
if (unitIsUAV _veh && {!(_veh isKindOf "Plane")}) exitWith {};
if (_veh getVariable ["NEO_casRearmCycleActive", false]) exitWith {};
_veh setVariable ["NEO_casRearmCycleActive", true];
_veh setVariable ["ALIVE_cas_parked", false];

private _needsService = _veh getVariable ["ALIVE_resupply_needsService", false];
private _isHeli = _veh isKindOf "Helicopter";

if (!isNil "ALiVE_sup_combatsupport_debug" && {ALiVE_sup_combatsupport_debug}) then { ["CAS-REARM: cycle start %1 needsService=%2 heli=%3 airport=%4", _callsign, _needsService, _isHeli, _airport] call ALiVE_fnc_dump; };

// a NEW player task (anything but the RTB itself) hands control back to the FSM
private _fnc_retasked = {
    private _ct = _veh getVariable ["NEO_radioCurrentTask", []];
    !(_ct isEqualTo []) && {(_ct param [0, ""]) != "RTB"}
};

// a drone a player is flying from a UAV terminal is left to that player
private _fnc_droneFlown = { unitIsUAV _veh && {!isNull ((UAVControl _veh) param [0, objNull])} };
// once they let go of it in the air, it is sent home again: true when the order was given. Its AI may still be the player's
// machine's, so it is first taken back by the server, and asked again on the next pass
private _fnc_droneHome = {
    private _sent = false;
    isNil {
        if (call _fnc_droneFlown || {isTouchingGround _veh}) exitWith {};
        if (!local _veh) exitWith { if (isServer) then { (group _veh) setGroupOwner 2 } };
        // not while it is still low: one just off the runway did not take the landing order and circled
        if (((getPos _veh) select 2) < 50) exitWith {};
        if (_airport < 0) then {
            [_veh, _base] call ALiVE_fnc_doMoveRemote;
        } else {
            // a move still pending outranks landAt
            doStop (driver _veh);
            _veh land "NONE";
            _veh landAt _airport;
        };
        _sent = true;
    };
    if (_sent && {!isNil "ALiVE_sup_combatsupport_debug"} && {ALiVE_sup_combatsupport_debug}) then { ["CAS-REARM: %1 sent home again, %2 m up", _callsign, round ((getPos _veh) select 2)] call ALiVE_fnc_dump };
    _sent
};
// Five minutes to come down. A slow drone called back from far away gets longer, at 50 m/s
private _fnc_limit = {
    if (unitIsUAV _veh && {_airport >= 0} && {count _base >= 2}) exitWith { 300 max (180 + (_veh distance2D _base) / 50) };
    300
};

// Still up when that time is over: a plane isn't moved to its stand out of the air with a player aboard, and for five more
// minutes not with one close to it or to the stand, as the gunships aren't. Nearly out of fuel it waits for none of this
private _fnc_hold = {
    if (_isHeli || {unitIsUAV _veh} || {fuel _veh < 0.05}) exitWith { false };
    private _players = (allPlayers - entities "HeadlessClient_F") select { alive _x };
    private _aboard = (_players findIf { _x in crew _veh }) > -1;
    // down, but still rolling out fast
    if (((getPos _veh) select 2) < 5) exitWith { (abs speed _veh) > 60 && {_aboard || {time - _t0 < _limit + 360}} };
    if (_aboard) exitWith { true };
    private _stand = if (_base isEqualType [] && {count _base >= 2}) then { [_base select 0, _base select 1, 0] } else { getPosATL _veh };
    time - _t0 < _limit + 300 && {(_players findIf { (_x distance2D _stand) < 400 || {(_x distance _veh) < 1500} }) > -1}
};

// ---- Phase 1: landing watchdog --------------------------------------------
private _t0 = time;
private _parked = false;
private _heldDown = false;

// A gunship with tested side guns does not land, its AI flies it into the ground. It circles its base at its orbit height and is put on its stand
// from there (NEO_fnc_casGunshipPlace): never while a player is flying it, never with anything standing where it would go,
// not with a player aboard, and for the first five minutes not where a player would see it. With its stand still blocked
// after those five minutes it takes level open ground close by. Nearly out of fuel it waits for none of this.
private _orbit = [_veh] call NEO_fnc_casGunshipHome;
if (_orbit isNotEqualTo [] && {_base isEqualType []} && {count _base >= 2} && {!(_base isEqualTo [0,0,0])}) then {
    _orbit params ["_height", "_radius"];
    private _stand = [_base select 0, _base select 1, 0];
    private _circling = false;
    private _owner = -1;
    private _reach = [_veh] call NEO_fnc_casStandReach;
    private _tries = 0;
    private _said = false;
    while {alive _veh && {!_parked} && {!(call _fnc_retasked)}} do {
        private _down = isTouchingGround _veh;
        private _flown = [_veh] call NEO_fnc_casFlownByPlayer;
        if (_down && {(vectorMagnitude velocity _veh) < 1} && {(_veh distance2D _stand) < 20}) exitWith { _parked = true };

        if (!_down && {!_circling}) then {
            _circling = true;
            for "_i" from (count waypoints _grp - 1) to 0 step -1 do { deleteWaypoint [_grp, _i] };
            private _wp = _grp addWaypoint [_stand, 0];
            _wp setWaypointType "LOITER";
            _wp setWaypointLoiterType "CIRCLE_L";
            _wp setWaypointLoiterRadius _radius;
            _grp setCurrentWaypoint _wp;
            (driver _veh) doFollow (driver _veh);
        };
        // its height is an order to the machine it is local to, given again when that changes: handed to a player's machine,
        // it went down from 850 to 100 m and circled there
        if (_circling && {!_flown} && {(owner _veh) != _owner}) then {
            _owner = owner _veh;
            if (local _veh) then { _veh flyInHeight _height } else { [_veh, _height] remoteExec ["flyInHeight", _veh] };
        };

        if (!_flown && {(_veh distance2D _stand) < (_radius + 500)}) then {
            private _players = allPlayers - entities "HeadlessClient_F";
            private _aboard = (crew _veh) findIf { _x in _players } > -1;
            private _seen = (_players findIf { alive _x && {(_x distance2D _stand) < 400 || {(_x distance _veh) < 1500}} }) > -1;
            private _low = fuel _veh < 0.1;
            private _late = time - _t0 > 300;
            if (_low || {!_aboard && {!_seen || {_late}}}) then {
                private _spot = [];
                if ([_veh, _stand] call NEO_fnc_casStandFree) then {
                    _spot = _stand;
                } else {
                    if (!_said) then {
                        _said = true;
                        ["COMBAT SUPPORT - %1 (%2) is back, but its stand at %3 is not clear: it waits up to five minutes, then goes down close by. In the way: %4", _callsign, typeOf _veh, mapGridPosition _stand,
                            (((nearestObjects [_stand, ["Air", "LandVehicle", "Ship", "StaticWeapon", "Wreck_base", "Wreck_base_F", "CAManBase"], _reach, true]) - [_veh]) apply { typeOf _x })] call ALiVE_fnc_dump;
                    };
                    if (_low || {_late}) then {
                        for "_d" from 50 to 400 step 25 do {
                            for "_a" from 0 to 330 step 30 do {
                                private _p = _stand getPos [_d, _a];
                                if (_spot isEqualTo [] && {!surfaceIsWater _p} && {(_p isFlatEmpty [-1, -1, 0.1, _reach min 50, 0, false]) isNotEqualTo []}
                                    && {(nearestTerrainObjects [_p, ["TREE", "SMALL TREE", "HOUSE", "BUILDING", "HANGAR", "WALL", "FENCE", "ROCK", "ROCKS", "POWER LINES"], _reach, false, true]) isEqualTo []}
                                    && {(nearestObjects [_p, ["Building", "Wall"], _reach, true]) isEqualTo []}
                                    && {[_veh, _p] call NEO_fnc_casStandFree}) then { _spot = [_p select 0, _p select 1, 0] };
                            };
                        };
                    };
                };
                if (_spot isNotEqualTo []) then {
                    // not out of a steep turn, if it levels off within 20 s: banked over 50 degrees it sometimes had to be put down twice
                    private _level = time + 20;
                    waitUntil { sleep 0.2; !alive _veh || {((vectorUp _veh) select 2) > 0.87} || {time > _level} || {[_veh] call NEO_fnc_casOrderedAway} };
                    // a new order came in while it levelled off: it is left in the air and flies that
                    if ([_veh] call NEO_fnc_casOrderedAway) then { sleep 1; continue };
                    private _id = time;
                    [_veh, _spot, _id, [-1, _standDir] select (_spot isEqualTo _stand)] remoteExecCall ["NEO_fnc_casGunshipPlace", 0];
                    private _by = time + 70;
                    private _answer = [];
                    waitUntil {
                        sleep 0.5;
                        _answer = _veh getVariable ["ALiVE_gunshipPlaced", []];
                        (_answer param [0, -1]) isEqualTo _id || {!alive _veh} || {time > _by}
                    };
                    _parked = alive _veh && {(_answer param [0, -1]) isEqualTo _id} && {_answer param [1, false]};
                    // never still after three goes: left where it is, held like any parked plane
                    _tries = _tries + 1;
                    // its next take-off needs help (NEO_fnc_casTakeoffWatch)
                    if (isTouchingGround _veh && {!([_veh] call NEO_fnc_casFlownByPlayer)}) then { _veh setVariable ["NEO_casPutDownAt", time] };
                    // ordered away while it was held on the ground: its take-off is watched like any other. An order its FSM has not
                    // taken up yet is left to the FSM, which starts the watch itself: started here it would watch the way home
                    if (isTouchingGround _veh && {call _fnc_retasked}) then { [_veh, _callsign] spawn NEO_fnc_casTakeoffWatch };
                    if (!_parked && {_tries >= 3} && {alive _veh} && {isTouchingGround _veh} && {!([_veh] call NEO_fnc_casFlownByPlayer)}) then { _parked = true };
                    if (_parked && {!isNil "ALiVE_sup_combatsupport_debug"} && {ALiVE_sup_combatsupport_debug}) then { ["CAS-GUNSHIP: %1 put down at %2, %3 m from its stand (player aboard %4, player close %5, fuel %6)", _callsign, _spot, round (_spot distance2D _stand), _aboard, _seen, fuel _veh] call ALiVE_fnc_dump; };
                };
            };
        };
        if (!_parked) then { sleep 2 };
    };
};

// a drone to be sent home again: after a player had it, or when its AI is not the server's and the FSM's landing order did not reach it
private _flown = unitIsUAV _veh && {!local _veh};
private _limit = call _fnc_limit;
private _released = false;   // a player let go of it on the ground
private _homeAt = -1;        // when it was last sent home from here
private _again = true;
while {_again} do {
    _again = false;
    _heldDown = false;
    while {alive _veh && {!_parked} && {!(call _fnc_retasked)} && {time - _t0 < _limit || {call _fnc_hold}}} do {
        if (call _fnc_droneFlown) then { _flown = true; _released = true; _homeAt = -1; _heldDown = false; _t0 = time; _limit = call _fnc_limit; sleep 1; continue };
        if (_released && {((getPos _veh) select 2) > 10}) then { _released = false };
        // sent home, but still high up two minutes later: asked again. A plane on a good approach is lower than that
        if (_homeAt >= 0 && {time - _homeAt > 120} && {((getPos _veh) select 2) > 250}) then { _flown = true };
        if (_flown && {call _fnc_droneHome}) then { _flown = false; _homeAt = time };
        // a drone that stopped by itself is held down first, below
        if (((getPos _veh) select 2) < 1 && {(abs speed _veh) < 2} && {!unitIsUAV _veh || {_heldDown}}) then {
            _parked = true;
        } else {
            // A plane down on the runway is held there. Its group still had a move order to its stand and the AI flew
            // there rather than taxi, so a jet that had just landed went straight back up and circled. Once its rollout
            // is under 60 km/h its own spot becomes the order, the pilot stops and the engine goes off, so it rolls to a
            // halt and is then moved off the runway below; the next task restarts it.
            if (!_isHeli && {!_heldDown} && {((getPos _veh) select 2) < 1} && {isTouchingGround _veh}
                && {(abs speed _veh) < ([60, 120] select _released)} && {!(call _fnc_retasked)}) then {
                // in one go, so that no player can take a drone over between the check and the orders
                isNil {
                    if (call _fnc_droneFlown) exitWith {};
                    // these orders only work where its AI is: taken back first, and held on the next pass
                    if (unitIsUAV _veh && {!local _veh}) exitWith { if (isServer) then { (group _veh) setGroupOwner 2 } };
                    _heldDown = true;
                    _flown = false;
                    // one a player let go of on the ground goes to its stand at once: its AI took off with it again
                    if (_released) then { _parked = true };
                    [group _veh, 0] setWaypointPosition [getPosATL _veh, 0];
                    doStop (driver _veh);
                    _veh engineOn false;
                };
            };
            sleep (if (_released) then { 0.5 } else { [5, 2] select _heldDown });
        };
    };

    if (alive _veh && {!_parked || {_heldDown}} && {!(call _fnc_retasked)} && {!(call _fnc_droneFlown)}) then {
        // stuck landing, or held where it rolled to a stop - teleport onto its stand
        private _park = getPosATL _veh;
        // Its own stand, the base the FSM's at-base check measures against. The last point of the field's ilsTaxiIn is
        // where that route leads out to the runway for take-off, not parking: on Stratis it is 21 m from the touchdown point.
        if (_base isEqualType [] && {count _base >= 2} && {!(_base isEqualTo [0,0,0])}) then {
            _park = [_base select 0, _base select 1, 0];
        } else {
            if (_airport isEqualType 0 && {_airport >= 0} && {_airport < 100}) then {
                private _taxi = [];
                if (_airport == 0) then {
                    _taxi = getArray (configFile >> "CfgWorlds" >> worldName >> "ilsTaxiIn");
                } else {
                    private _sec = configProperties [configFile >> "CfgWorlds" >> worldName >> "SecondaryAirports", "isClass _x", true];
                    if (_airport - 1 < count _sec) then {
                        _taxi = getArray ((_sec select (_airport - 1)) >> "ilsTaxiIn");
                    };
                };
                if (count _taxi >= 2) then {
                    _park = [_taxi select (count _taxi - 2), _taxi select (count _taxi - 1), 0];
                };
            };
        };
        // don't drop onto another parked airframe
        private _try = 0;
        while {_try < 6 && {count ((_park nearEntities [["Air"], 15]) select {_x != _veh}) > 0}} do {
            _park = _park getPos [30, random 360];
            _park set [2, 0];
            _try = _try + 1;
        };
        private _moved = false;
        isNil {
            // taken over, or given a new task, while the spot was looked for
            if (unitIsUAV _veh && {call _fnc_droneFlown || {call _fnc_retasked}}) exitWith {};
            // nothing holds a parked drone, so its old order must not take it up again
            if (unitIsUAV _veh) then { [group _veh, 0] setWaypointPosition [_park, 0]; doStop (driver _veh) };
            _veh allowDamage false;
            _veh engineOn false;
            _veh setVelocity [0, 0, 0];
            _veh setPosATL [_park select 0, _park select 1, 0];
            _veh setVectorUp [0, 0, 1];
            _veh setVelocity [0, 0, 0];
            _moved = true;
        };
        if (!_moved) exitWith {};
        private _taken = false;
        if (unitIsUAV _veh) then {
            // Moved out of the air or off the take-off roll, its AI keeps starting the engine and rolls off. Stopped twice, and
            // then held with an empty tank, as the jets are: the next task gives the fuel back (NEO_fnc_casFuelBack, cas.fsm
            // state "_"), and so does NEO_fnc_casHoldDrone as soon as a player takes the drone.
            private _stops = 0;
            for "_i" from 1 to 8 do {
                sleep 1;
                if (call _fnc_droneFlown) exitWith { _taken = true };
                isNil {
                    if (!alive _veh || {call _fnc_droneFlown} || {call _fnc_retasked} || {!isEngineOn _veh}) exitWith {};
                    _stops = _stops + 1;
                    if (_stops > 2 && {local _veh} && {(_veh getVariable ["NEO_casHeldFuel", -1]) < 0}) then {
                        [_veh] call NEO_fnc_casHoldDrone;
                    };
                    doStop (driver _veh);
                    _veh engineOn false;
                    _veh setVelocity [0, 0, 0];
                    _veh setPosATL [_park select 0, _park select 1, 0];
                };
            };
            // a player who took it over has it on their machine
            if (!local _veh) then { [_veh, true] remoteExec ["allowDamage", _veh] };
        } else {
            sleep 5;
        };
        _veh allowDamage true;
        _parked = !_taken;   // taken over in the meantime: it all starts again below
        if (!isNil "ALiVE_sup_combatsupport_debug" && {ALiVE_sup_combatsupport_debug}) then { ["CAS-REARM: %1 stuck landing - teleported to parking at %2", _callsign, _park] call ALiVE_fnc_dump; };
    };

    // Parked, unless a player took the drone over in the meantime: then all of this starts again
    isNil {
        if (_parked && {alive _veh} && {!(call _fnc_droneFlown)}) then {
            _veh setVariable ["ALIVE_cas_parked", true];   // releases the FSM's at_base gate
        } else {
            _again = unitIsUAV _veh && {alive _veh} && {!(call _fnc_retasked)};
        };
    };
    if (_again) then { _parked = false; _released = false; _homeAt = -1; _flown = true; _t0 = time; _limit = call _fnc_limit };
};

// ---- Phase 2: hold for the resupply truck ---------------------------------
if (_parked && _needsService && {alive _veh} && {!(call _fnc_retasked)}) then {
    // the resupply watchdog reads ALIVE_resupply_needsService and dispatches a
    // truck once the aircraft is parked; service restores ammo 1 / fuel 1 / damage 0.
    // "Serviced" means the SERVICE COMPLETED (lastDispatch is stamped at completion,
    // incl. the max-retries force-service), or every resource genuinely reads healthy -
    // fuel and damage alone are NOT enough: a winchester RTB parks with plenty of fuel
    // and no damage but empty pylons, and must keep waiting for the truck.
    private _t1 = time;
    private _svcStart = serverTime;
    private _fnc_serviced = {
        if ((_veh getVariable ["ALIVE_resupply_lastDispatch", 0]) > _svcStart) exitWith { true };
        if ((_veh getVariable ["NEO_casHeldFuel", fuel _veh]) < 0.45 || {damage _veh > 0.1}) exitWith { false };
        // no ordnance type below 25% of capacity (mirrors the resupply watchdog's check)
        private _low = false;
        {
            private _current = _x select 1;
            private _max = _x select 2;
            if (_max > 0 && {(_current / _max) < 0.25}) exitWith { _low = true };
        } forEach (_veh call ALiVE_fnc_vehicleGetAmmo);
        !_low
    };
    while {alive _veh && {!(call _fnc_serviced)} && {!(call _fnc_retasked)} && {time - _t1 < 900}} do {
        sleep 10;
        if (call _fnc_droneFlown) then { _t1 = time };
    };

    if (alive _veh && {!(call _fnc_retasked)}) then {
        if (call _fnc_serviced) then {
            _veh setVariable ["ALIVE_resupply_needsService", false, true];
            [[_veh, ["STR_ALIVE_CS_MSG_40", _callsign], "side"], "NEO_fnc_messageBroadcast", true, false] spawn BIS_fnc_MP;
            if (!isNil "ALiVE_sup_combatsupport_debug" && {ALiVE_sup_combatsupport_debug}) then { ["CAS-REARM: %1 serviced by ground crew (fuel=%2 damage=%3)", _callsign, fuel _veh, damage _veh] call ALiVE_fnc_dump; };
        } else {
            // service cycle wedged (truck lost / pool empty / pathing) - force-recover:
            // full restore, teleport airborne over the field, resume via a loiter at base
            if (!isNil "ALiVE_sup_combatsupport_debug" && {ALiVE_sup_combatsupport_debug}) then { ["CAS-REARM: %1 service cycle timed out - force recovery (fuel=%2 damage=%3)", _callsign, fuel _veh, damage _veh] call ALiVE_fnc_dump; };
            private _sent = false;
            isNil {
                if (call _fnc_droneFlown) exitWith {};   // not from under a player
                _veh setVariable ["ALIVE_resupply_needsService", false, true];
                _veh setVariable ["NEO_casHeldFuel", nil, true];
                _veh allowCrewInImmobile false;
                _veh setVehicleAmmo 1;
                _veh setFuel 1;
                _veh setDamage 0;
                private _dir = if (_veh distance2D _base < 50) then { random 360 } else { _veh getDir _base };
                private _spd = if (_isHeli) then { 40 } else { 120 };
                _veh allowDamage false;
                _veh engineOn true;
                _veh setPosATL [(getPosATL _veh) select 0, (getPosATL _veh) select 1, 300];
                _veh setVectorDirAndUp [[sin _dir, cos _dir, 0], [0, 0, 1]];
                _veh setVelocity [(sin _dir) * _spd, (cos _dir) * _spd, 0];
                _sent = true;
            };
            if (!_sent) exitWith {};
            sleep 3;
            _veh allowDamage true;
            // fire at will, the tablet's default: an empty value here made the FSM's setCombatMode throw
            _veh setVariable ["NEO_radioCasNewTask", ["LOITER", _base, 500, 150, "", "RED", objNull], true];
            [[_veh, ["STR_ALIVE_CS_MSG_41", _callsign], "side"], "NEO_fnc_messageBroadcast", true, false] spawn BIS_fnc_MP;
        };
    };
};

_veh setVariable ["NEO_casRearmCycleActive", false];
