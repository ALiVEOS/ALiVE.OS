// NEO_fnc_transportMedevac
// ------------------------------------------------------------------
// The MEDEVAC transport task (#694). The helicopter lands at the point marked on the
// tablet and waits; players load their wounded with Load Wounded and send it off with
// Clear To Leave. It flies to its base, where everyone aboard who isn't its own crew is
// healed (ACE's full heal when ACE medical is loaded), waits a minute, flies them back to
// the landing zone, lets them out, and then goes home as on any RTB order.
//
// Started by transport.fsm's MEDEVAC link, which then waits in the Pickup holding state:
// any new tablet order still takes over, and this script notices (the status leaves
// MEDEVAC) and stops.
//
// Params: [_chopper, _callsign, _pos, _base, _player, _audio, _run]
//
// Author: Jman
// ------------------------------------------------------------------
params ["_chopper", "_callsign", "_pos", "_base", "_player", ["_audio", false], ["_run", 0]];

if (!isServer) exitWith {};

// A radio call as a stringtable key and its details, put together on each player's machine in
// that player's language; the callsign is always the first detail.
private _say = {
    params ["_key", ["_args", []]];
    [[_chopper, [_key, _callsign] + _args, "side"], "NEO_fnc_messageBroadcast", true, false] spawn BIS_fnc_MP;
};
// Still this run's to fly: a second MEDEVAC order keeps the status at MEDEVAC, so the run
// number the FSM gives each order is what tells an old run it has been replaced.
private _mine = { alive _chopper && {alive driver _chopper} && {(_chopper getVariable ["NEO_radioTrasportUnitStatus", ""]) == "MEDEVAC"} && {(_chopper getVariable ["NEO_radioMedevacRun", 0]) == _run} };
private _cleanup = {
    if ((_chopper getVariable ["NEO_radioMedevacRun", 0]) == _run) then {
        _chopper setVariable ["NEO_radioMedevacState", nil, true];
        _chopper setVariable ["NEO_radioMedevacClear", nil, true];
    };
    { deleteVehicle _x } forEach _pads;
};
private _pads = [];
// Stopped without a new order (a landing that never happened): home, rather than hang in the medevac.
private _bail = {
    if (call _mine) then {
        // Nobody left sitting in it: on the ground they get out here; in the air the radio says so.
        if ((call _passengers) isNotEqualTo []) then {
            if (isTouchingGround _chopper) then {
                { [_x] remoteExecCall ["unassignVehicle", _x]; [_x] remoteExecCall ["moveOut", _x] } forEach (call _passengers);
            } else {
                ["STR_ALIVE_CS_MEDEVAC_01", [count (call _passengers)]] call _say;
            };
        };
        ["STR_ALIVE_CS_MEDEVAC_02"] call _say;
        _chopper setVariable ["NEO_radioTransportNewTask", ["RTB", _base, 0, _player], true];
    };
    call _cleanup;
};
// The men in its cargo seats, by seat: counting "not the pilot's group" once caught the door
// gunners too (they had a group of their own then, #530) and put them out at the landing zone.
private _passengers = { (fullCrew [_chopper, "cargo"]) apply { _x select 0 } };

// Fly to a point and set down, the way the FSM's own landings do: a pad to aim at, then
// land once the move is done, waiting for the skids rather than for "ready" (which counts
// within 100 m for aircraft).
private _fnc_setDown = {
    params ["_at", "_mode", ["_avoid", true]];
    // Clear, level ground within 150 m: the empty-position search alone put it down on slopes and in
    // trees. A pad near the point, such as one at base, is landed on as before.
    private _spot = [];
    if ((_at nearObjects ["HeliH", 50]) isEqualTo []) then {
        private _flat = [_at, 150, 12, 0.25, 15, 400, 10] call ALiVE_fnc_findFlatArea;
        if (_flat isEqualTo _at) then { _flat = [_at, 150, 12, 0.25, 15, 400] call ALiVE_fnc_findFlatArea };
        if (_flat isNotEqualTo _at) then { _spot = _flat } else {
            if (isNil "NEO_medevacLzFallbackLogged") then {
                NEO_medevacLzFallbackLogged = true;
                ["ALiVE Combat Support - no clear, level ground within 150 m of %1 for the medevac helicopter, so it lands where it can", _at] call ALiVE_fnc_dump;
            };
        };
    };
    if (_spot isEqualTo []) then { _spot = _at findEmptyPosition [0, 150, typeOf _chopper] };
    if (_spot isEqualTo []) then { _spot = +_at };
    _spot set [2, 0];
    ["ALiVE Combat Support - the medevac helicopter lands at %1, %2 m from %3, on a %4 degree slope", _spot, round (_spot distance2D _at), _at, round (acos (((surfaceNormal _spot) select 2) min 1))] call ALiVE_fnc_dump;
    private _pad = createVehicle ["Land_HelipadEmpty_F", _spot, [], 0, "CAN_COLLIDE"];
    // other transports keep away from it (NEO_fnc_transportLandingSpot)
    _pad setVariable ["NEO_padOf", _chopper];
    _pads pushBack _pad;
    // With Route set to avoid known enemy, the hops between the landing zone and base go round
    // it too, through the same turns the first leg flies (the order carries no Route of its own,
    // so the helicopter's last choice is used). Turns are let go the way NEO_fnc_transportAvoidFly
    // does: 400 m short, or when the pilot isn't closing on one 30 s after setting off for it.
    if (_avoid) then {
        private _legs = [_chopper, ["MEDEVAC", _spot, 0, _player], _spot, _base] call NEO_fnc_transportAvoidLegs;
        if (_legs isEqualTo []) exitWith {};
        _chopper flyInHeight 100;
        {
            if !(call _mine) exitWith {};
            private _leg = _x;
            [_chopper, _leg] call ALiVE_fnc_doMoveRemote;
            private _d0 = _chopper distance2D _leg;
            private _t0 = time;
            private _until = time + 120 + _d0 / 15;
            waitUntil {
                sleep 0.5;
                !(call _mine) || {(_chopper distance2D _leg) < 400} || {time > _until}
                || {time - _t0 > 90 && {(_d0 - (_chopper distance2D _leg)) < 100}}
            };
        } forEach _legs;
    };
    if !(call _mine) exitWith { false };
    _chopper flyInHeight 60;
    [_chopper, _spot] call ALiVE_fnc_doMoveRemote;
    private _t = time;
    waitUntil { sleep 2; !(call _mine) || {(_chopper distance2D _spot) < 150} || {time - _t > 600} };
    if !(call _mine) exitWith { false };
    // A land order isn't always taken: once a pilot hovered at 58 m over the zone for three
    // minutes. So up to three tries a minute apart, back over the pad each time, the later
    // ones with a plain LAND.
    private _down = false;
    {
        if !(call _mine) exitWith {};
        if (_forEachIndex > 0) then {
            [_chopper, _spot] call ALiVE_fnc_doMoveRemote;
            private _t2 = time;
            waitUntil { sleep 2; !(call _mine) || {(_chopper distance2D _spot) < 60} || {time - _t2 > 90} };
        };
        [_chopper, _x] call ALiVE_fnc_landRemote;
        _t = time;
        waitUntil { sleep 1; !(call _mine) || {isTouchingGround _chopper && {speed _chopper < 3}} || {time - _t > 60} };
        if (isTouchingGround _chopper) exitWith { _down = true };
    } forEach [_mode, "LAND", "LAND"];
    (call _mine) && {_down}
};

// Everyone in its cargo seats. ACE's own full heal where ACE
// medical is loaded, run where each patient is local; otherwise the game's damage.
private _fnc_heal = {
    private _ace = isClass (configFile >> "CfgPatches" >> "ace_medical_treatment");
    {
        if (_ace) then {
            [_x] remoteExecCall ["ace_medical_treatment_fnc_fullHealLocal", _x];
        } else {
            [_x, 0] remoteExecCall ["setDamage", _x];
            [_x, false] remoteExecCall ["setUnconscious", _x];
        };
    } forEach (call _passengers);
};

// 1. the landing zone
if (_audio && {!isNull _player}) then {
    leader _chopper kbTell [_player, "ALIVE_SUPP_protocol", "Transport_Acknowledged", "GROUP"];
};
["STR_ALIVE_CS_MEDEVAC_03"] call _say;
// A plain LAND, engine off: landed with GET IN the pilot lifted off by himself as soon as men
// boarded, before anyone had cleared him. The move to base starts the engine again.
// (transport.fsm has already flown this leg round known enemy before starting this script)
if !([_pos, "LAND", false] call _fnc_setDown) exitWith { call _bail };
private _lz = getPosATL _chopper;
_chopper setVariable ["NEO_radioMedevacState", "LZ", true];
_chopper setVariable ["NEO_radioMedevacClear", false, true];
["STR_ALIVE_CS_MEDEVAC_04"] call _say;

private _t = time;
waitUntil { sleep 1; !(call _mine) || {_chopper getVariable ["NEO_radioMedevacClear", false]} || {time - _t > 900} };
if !(call _mine) exitWith { call _cleanup };
_chopper setVariable ["NEO_radioMedevacState", "AWAY", true];
if ((call _passengers) isEqualTo []) exitWith {
    ["STR_ALIVE_CS_MEDEVAC_05"] call _say;
    call _cleanup;
    _chopper setVariable ["NEO_radioTransportNewTask", ["RTB", _base, 0, _player], true];
};

// 2. base, and treatment
["STR_ALIVE_CS_MEDEVAC_06", [count (call _passengers)]] call _say;
if !([_base, "LAND"] call _fnc_setDown) exitWith { call _bail };
call _fnc_heal;
["STR_ALIVE_CS_MEDEVAC_07"] call _say;
_t = time;
waitUntil { sleep 2; !(call _mine) || {time - _t > 60} };
if !(call _mine) exitWith { call _cleanup };
call _fnc_heal;

// 3. back to the landing zone, everyone out
["STR_ALIVE_CS_MEDEVAC_08"] call _say;
if !([_lz, "GET OUT"] call _fnc_setDown) exitWith { call _bail };
{
    [_x] remoteExecCall ["unassignVehicle", _x];
    [_x] remoteExecCall ["moveOut", _x];
} forEach (call _passengers);
_t = time;
waitUntil { sleep 1; ((call _passengers) isEqualTo []) || {time - _t > 30} };
["STR_ALIVE_CS_MEDEVAC_09"] call _say;
call _cleanup;
// home as on any RTB order, so the helicopter is serviced and offered again the usual way
_chopper setVariable ["NEO_radioTransportNewTask", ["RTB", _base, 0, _player], true];
