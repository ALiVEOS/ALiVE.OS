#include "\x\alive\addons\main\script_component.hpp"
SCRIPT(PauseModulesAuto);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_PauseModulesAuto

Description:
Adds connected EHs with checks for players on server to auto-pause the main modules

Parameters:
- none

Examples:
(begin example)
call ALiVE_fnc_pauseModulesAuto
(end)

See Also:
ALiVE_fnc_PauseModule

Author:
Highhead
Jman
---------------------------------------------------------------------------- */

if !(isServer) exitwith {};

["- Auto Pause Modules Initialising..."] call ALiVE_fnc_dump;


// Opens the task clock's pause window. Flag and PAUSEDAT are set before pauseModule, which can block for minutes.
MOD(PAUSEMODULES_PAUSE) = {
    if (!isNil QGVAR(PAUSEMODULES_PAUSED)) exitWith {};
    GVAR(PAUSEMODULES_PAUSED) = true;
    publicVariable QGVAR(PAUSEMODULES_PAUSED);
    // ends a staged start still running (Ease In After Idle) and its logistics hold
    MOD(PAUSEMODULES_EASEGEN) = (missionNamespace getVariable [QMOD(PAUSEMODULES_EASEGEN), 0]) + 1;
    MOD(PAUSEMODULES_EASEUNTIL) = -1;
    // keep an open window if a deferred close has not run yet (re-pause before anyone loaded in)
    if ((missionNamespace getVariable [QMOD(PAUSEMODULES_PAUSEDAT), -1]) < 0) then {
        MOD(PAUSEMODULES_PAUSEDAT) = serverTime;
        publicVariable QMOD(PAUSEMODULES_PAUSEDAT);
    };

    ["- Pausing Modules"] call ALiVE_fnc_dumpR;
    // for the War Room's Server Health, which marks the pause on its charts
    if (isServer && {!isNil "ALiVE_fnc_diagEvent"}) then {
        private _active = if (isNil "ALIVE_profileHandler") then { [] } else { [ALIVE_profileHandler, "getActiveEntities"] call ALIVE_fnc_profileHandler };
        ["SERVER", "AUTO_PAUSE", format ["%1 spawned groups", if (_active isEqualType []) then { count _active } else { 0 }], [0,0]] call ALiVE_fnc_diagEvent;
    };

    // The profile system pauses last. Paused at once, its spawning stops before the groups spawned around the last
    // player have been put away, and they stayed live AI all through the pause (68 to 81 groups overnight on an empty
    // server, 19 Nov). Left running with nobody on, it despawns them within a few rounds; it pauses once none are
    // left, or after 3 minutes at most. A player joining in that time calls the pause off (the flag is cleared).
    [] spawn {
        private _t0 = diag_tickTime;
        private _spawned = {
            if (isNil "ALIVE_profileHandler") exitWith { 0 };
            private _active = [ALIVE_profileHandler, "getActiveEntities"] call ALIVE_fnc_profileHandler;
            if (isNil "_active" || {!(_active isEqualType [])}) exitWith { 0 };
            count _active
        };
        private _atPause = call _spawned;
        waitUntil { sleep 5; isNil QGVAR(PAUSEMODULES_PAUSED) || {(call _spawned) == 0} || {diag_tickTime - _t0 > 180} };
        if (isNil QGVAR(PAUSEMODULES_PAUSED)) exitWith {};
        ["- Profiles paused last: %1 spawned groups when the other modules paused, %2 after %3 s", _atPause, call _spawned, round (diag_tickTime - _t0)] call ALiVE_fnc_dumpR;
        if (!isNil "ALIVE_profileHandler") then { [ALIVE_profileHandler, "census", ["before the no-player pause"]] call ALIVE_fnc_profileHandler };
        ["ALIVE_SYS_PROFILE"] call ALiVE_fnc_pauseModule;
    };

    [
        "ALIVE_MIL_OPCOM",
        "ALiVE_MIL_CQB",
        "ALiVE_SUP_FOB",
        "ALIVE_AMB_CIV_POPULATION",
        "ALiVE_MIL_ATO"
    ] call ALiVE_fnc_pauseModule;
};

// The modules a resume may start: not the air commander while it's held until Go is given (Hold Until Go), or it
// would plan sorties before the war starts. Go starts it. A ground commander held the same way ignores a resume itself.
MOD(PAUSEMODULES_NOTHELD) = {
    if (isNil "ALiVE_OPCOM_heldATO") then {_this} else {_this select {(toLower _x) != "alive_mil_ato"}}
};

// _waitForPlayer: true from PlayerConnected (fires in the lobby); a probe passes false.
MOD(PAUSEMODULES_RESUME) = {
    params [["_waitForPlayer", true]];
    if (isNil QGVAR(PAUSEMODULES_PAUSED)) exitWith {};
    GVAR(PAUSEMODULES_PAUSED) = nil;
    publicVariable QGVAR(PAUSEMODULES_PAUSED);

    ["- Starting Modules"] call ALiVE_fnc_dumpR;
    if (isServer && {!isNil "ALiVE_fnc_diagEvent"}) then {
        private _at = missionNamespace getVariable [QMOD(PAUSEMODULES_PAUSEDAT), -1];
        ["SERVER", "AUTO_RESUME", if (_at < 0) then { "" } else { format ["paused %1 s", round (serverTime - _at)] }, [0,0]] call ALiVE_fnc_diagEvent;
    };

    // Ease In After Idle (Required module, off by default): everything starting in the same minute as the first
    // player cost the server 29 s of game time in 26 minutes (19 Nov, stalls up to 2.5 s as groups, convoys and
    // aircraft were made). On, the modules start in stages over the delay, the profile system first so the player
    // has AI round them at once, and Military Logistics holds vehicle convoys and deliveries that fly until the delay is up.
    if (missionNamespace getVariable [QMOD(PAUSEMODULES_EASEIN), false]) then {
        private _delay = missionNamespace getVariable [QMOD(PAUSEMODULES_EASEDELAY), 180];
        MOD(PAUSEMODULES_EASEUNTIL) = time + _delay;
        private _gen = (missionNamespace getVariable [QMOD(PAUSEMODULES_EASEGEN), 0]) + 1;
        MOD(PAUSEMODULES_EASEGEN) = _gen;
        ["- Easing in after idle: the profile system now, the other modules over %1 s, logistics holds vehicle convoys and deliveries that fly until then", _delay] call ALiVE_fnc_dumpR;
        ["ALIVE_SYS_PROFILE"] call ALiVE_fnc_unPauseModule;
        [_gen, _delay] spawn {
            params ["_gen", "_delay"];
            private _t0 = diag_tickTime;
            {
                _x params ["_share", "_modules"];
                // each stage at its share of the delay from the resume, not from the stage before
                private _at = _t0 + _delay * _share;
                waitUntil { sleep 2; diag_tickTime >= _at || {(missionNamespace getVariable [QMOD(PAUSEMODULES_EASEGEN), 0]) != _gen} };
                // paused again, or a newer resume took over: stop here
                if ((missionNamespace getVariable [QMOD(PAUSEMODULES_EASEGEN), 0]) != _gen || {!isNil QGVAR(PAUSEMODULES_PAUSED)}) exitWith {};
                ["- Easing in after idle: starting %1", _modules] call ALiVE_fnc_dumpR;
                // in one frame, as the all-at-once start from the connect handler: scheduled, a busy scheduler stretched
                // one stage to 2-3 minutes on the rig and the next stages slipped behind it
                isNil { (_modules call MOD(PAUSEMODULES_NOTHELD)) call ALiVE_fnc_unPauseModule };
            } forEach [
                [1/3, ["ALiVE_MIL_CQB", "ALIVE_AMB_CIV_POPULATION"]],
                [2/3, ["ALIVE_MIL_OPCOM", "ALiVE_SUP_FOB"]],
                [1, ["ALiVE_MIL_ATO"]]
            ];
        };
    } else {
    [
        "ALIVE_SYS_PROFILE",
        "ALIVE_MIL_OPCOM",
        "ALiVE_MIL_CQB",
        "ALiVE_SUP_FOB",
        "ALIVE_AMB_CIV_POPULATION",
        "ALiVE_MIL_ATO"
    ] call MOD(PAUSEMODULES_NOTHELD) call ALiVE_fnc_unPauseModule;
    };

    // task clock stays stopped until a player is actually in the world (cap 900 s)
    [_waitForPlayer] spawn {
        params ["_waitForPlayer"];
        private _t0 = diag_tickTime;
        if (_waitForPlayer) then {
            waitUntil {
                sleep 2;
                ((allPlayers - entities "HeadlessClient_F") findIf {alive _x}) >= 0
                || {diag_tickTime - _t0 > 900}
                || {!isNil QGVAR(PAUSEMODULES_PAUSED)}
            };
        };
        if (!isNil QGVAR(PAUSEMODULES_PAUSED)) exitWith {}; // paused again: window stays open
        private _at = missionNamespace getVariable [QMOD(PAUSEMODULES_PAUSEDAT), -1];
        private _pausedFor = if (_at >= 0) then { serverTime - _at } else { 0 };
        MOD(PAUSEMODULES_PAUSEDTOTAL) = (missionNamespace getVariable [QMOD(PAUSEMODULES_PAUSEDTOTAL), 0]) + _pausedFor;
        MOD(PAUSEMODULES_PAUSEDAT) = -1;
        publicVariable QMOD(PAUSEMODULES_PAUSEDTOTAL);
        publicVariable QMOD(PAUSEMODULES_PAUSEDAT);
        ["- Task clock running again (paused %1 s)", round _pausedFor] call ALiVE_fnc_dumpR;
    };
};

// Players on the server, headless clients left out, so an HC joining never starts the modules again (Jman, 17 Nov,
// RSS7). A connected player counts while they have a live unit in the world and their connection is answering, and for
// 5 minutes after they connect or last did, so someone loading in, choosing a slot or waiting to respawn is not paused
// out from under. A player left sitting in the lobby, or a connection that hung instead of dropping (its unit still
// standing in the world), stopped counting after that: until then either one kept the modules running on an empty
// server (KH, 17 Dec). Each one is logged once when it stops counting. A connection is not answering when getUserInfo's
// network info reads no bandwidth, or a desync over PAUSEMODULES_DESYNC. On a hosted game the host (owner 2) is a
// player and has no network info to read; on a dedicated server owner 2 is the server.
MOD(PAUSEMODULES_DESYNC) = 20000;
MOD(PAUSEMODULES_SEEN) = createHashMap;
MOD(PAUSEMODULES_PLAYERS) = {
    private _seen = MOD(PAUSEMODULES_SEEN);
    private _now = diag_tickTime;
    private _ids = [];
    private _count = 0;
    {
        private _i = getUserInfo _x;
        if (count _i > 10 && {!(_i select 7)} && {!(isDedicated && {(_i select 1) == 2})}) then {
            private _id = _i select 0;
            _ids pushBack _id;
            // [first seen, last seen with a live unit, logged as no longer counted]
            private _rec = _seen getOrDefaultCall [_id, { [_now, _now, false] }, true];
            private _unit = _i select 10;
            (_i select 9) params [["_ping", 0], ["_bandwidth", 0], ["_desync", 0]];
            private _answering = (_i select 1) == 2 || {_bandwidth > 0 && {_desync < MOD(PAUSEMODULES_DESYNC)}};
            if (!isNull _unit && {alive _unit} && {_answering}) then { _rec set [1, _now]; _rec set [2, false] };
            if (_now - (_rec select 1) < 300) then {
                _count = _count + 1;
            } else {
                if !(_rec select 2) then {
                    _rec set [2, true];
                    ["- Auto pause: a connected player %1 for 5 min no longer counts (id %2, owner %3, state %4, ping/bandwidth/desync %5)", if (!isNull _unit && {alive _unit}) then { "whose connection has not answered" } else { "with no live unit" }, _id, _i select 1, _i select 6, _i select 9] call ALiVE_fnc_dumpR;
                };
            };
        };
    } forEach allUsers;
    { _seen deleteAt _x } forEach ((keys _seen) - _ids);
    _count
};

MOD(PAUSEMODULES_EH_DISCONNECTED) = addMissionEventHandler ["PlayerDisconnected", {
    [] spawn {
        sleep 30;
        if ((call MOD(PAUSEMODULES_PLAYERS)) == 0) then { call MOD(PAUSEMODULES_PAUSE) };
    };
}];

MOD(PAUSEMODULES_EH_CONNECTED) = addMissionEventHandler ["PlayerConnected", {
    params ["", ["_uid", ""], "", "", "", ["_idstr", ""]];
    private _info = getUserInfo _idstr;
    private _isHC = (count _info > 7 && {_info select 7}) || {(_uid select [0, 2]) isEqualTo "HC"};
    if (_isHC) exitWith {};
    MOD(PAUSEMODULES_SEEN) set [_idstr, [diag_tickTime, diag_tickTime, false]];
    [true] call MOD(PAUSEMODULES_RESUME);
}];

// An empty server always pauses. The disconnect handler checks once, 30 s after someone leaves; when that one check
// still counted a player, nothing checked again and the modules ran on with nobody on for two hours (KH, 17 Dec).
// This check runs every 60 s once the mission has been going two minutes, so it also pauses a server that started
// with nobody on it, and pauses when it has found no players twice in a row. While paused, a player who counts again
// (someone who sat in the lobby and then takes a slot, or whose connection answers again, with no new connect) starts
// the modules again.
[] spawn {
    waitUntil { sleep 5; time > 120 };
    private _empty = 0;
    private _everPlayer = false;
    while { true } do {
        private _players = call MOD(PAUSEMODULES_PLAYERS);
        if (_players > 0) then { _everPlayer = true };
        _empty = if (_players == 0) then { _empty + 1 } else { 0 };
        if (isNil QGVAR(PAUSEMODULES_PAUSED)) then {
            if (_empty >= 2) then {
                if (_everPlayer) then {
                    ["- No players on the server for the last two checks, so the modules pause"] call ALiVE_fnc_dumpR;
                } else {
                    ["- No players on the server since it started, so the modules pause"] call ALiVE_fnc_dumpR;
                };
                call MOD(PAUSEMODULES_PAUSE);
            };
        } else {
            if (_players > 0) then {
                ["- A player counts again while the modules are paused, so they start again"] call ALiVE_fnc_dumpR;
                _empty = 0;
                [true] call MOD(PAUSEMODULES_RESUME);
            };
        };
        sleep 60;
    };
};
