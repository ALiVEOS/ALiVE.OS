#include "\x\alive\addons\x_lib\script_component.hpp"
SCRIPT(dumpModuleInit);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_dumpModuleInit

Description:
Dumps logo to RPT

Parameters:
Mixed

Returns:

Examples:
(begin example)
// dump variable
[_logic] call ALIVE_fnc_dumpModuleInit;
(end)

See Also:

Author:
ARJay
Jman
---------------------------------------------------------------------------- */

private ["_logic","_start","_moduleID","_message"];

_logic = _this select 0;
_start = if(count _this > 1) then {_this select 1} else {false};
_moduleID = if(count _this > 2) then {_this select 2} else {""};

if(isNil "ALIVE_firstModuleInit") then {

    ALiVE_SYS_DATA_DEBUG_ON = false;
    ALiVE_SYS_PROFILE_DEBUG_ON = false;
    
    ALIVE_firstModuleInit = true;
    ALIVE_moduleCount = 0;
    // Cleared alongside the module counter so a mission restarted without closing the
    // game starts fresh lists rather than inheriting the last run's.
    //
    // Only on the machine that fills them. Everything that writes a name into these is server
    // side, and everywhere else they hold what the server sent, so clearing them on a client
    // threw that away with nothing left to put it back.
    if (isServer) then {
        ALiVE_initRunning = [];
        ALiVE_initActivity = [];
        ALiVE_initWarnings = [];
    };
    [] call ALIVE_fnc_dumpLogo;
    ["Global INIT"] call ALiVE_fnc_dump;
    [true,"Global Init Timer Started","INIT"] call ALIVE_fnc_timer;

    // every module's areas hidden now, before any module has started (main XEH_preInit.sqf)
    if (!isNil "ALiVE_moduleAreaSweep") then { [] call ALiVE_moduleAreaSweep };
};

// Tell every machine which module is working, so the startup screen can say what is
// happening instead of showing nothing. This is the one place every module passes
// through, at its start and again at its finish, so a single hook here covers all of
// them and no module needs to know the screen exists.
//
// The name shown is the module's own name from the editor, so it reads as something a
// player recognises rather than a class name. Only the server tracks this, because the
// wait everyone sits through is the server's work.
if (isServer) then {
    private _name = getText (configFile >> "CfgVehicles" >> typeOf _logic >> "displayName");
    if ((_name find "$") == 0) then { _name = localize (_name select [1]) };
    if (_name == "") then { _name = typeOf _logic };

    if (isNil "ALiVE_initRunning") then { ALiVE_initRunning = [] };

    // Several modules of the same kind can be placed, and they finish at different
    // times, so each one is counted separately. Otherwise the first to finish would
    // take the name off the screen while its twin was still working. The screen shows
    // each name once regardless of how many are behind it.
    // Kept as the module type alongside its readable name. Whoever shows this decides
    // which modules are worth naming, and needs the type to tell them apart; keeping both
    // means this end does not have to know or care what that decision is.
    private _type = typeOf _logic;

    if (_start) then {
        ALiVE_initRunning pushBack [_type, _name];
    } else {
        private _at = ALiVE_initRunning findIf {(_x select 0) == _type};
        if (_at >= 0) then { ALiVE_initRunning deleteAt _at };
    };

    publicVariable "ALiVE_initRunning";

    // A running commentary of modules starting and finishing, for the startup screen to show
    // underneath the rest. Module init is the right thing to report there because it is what
    // the wait is actually made of.
    //
    // This was first taken from the general log channel instead, which was wrong: that
    // channel carries anything a module cares to say, so with OPCOM debug switched on the
    // screen filled with target reservations that say nothing about loading, and buried what
    // did. Here, nothing can appear that is not a module starting or finishing.
    if (isNil "ALiVE_initActivity") then { ALiVE_initActivity = [] };

    ALiVE_initActivity pushBack (
        if (_start) then { format ["%1 starting", _name] } else { format ["%1 finished", _name] }
    );
    while {count ALiVE_initActivity > 3} do { ALiVE_initActivity deleteAt 0 };

    publicVariable "ALiVE_initActivity";
};

// The first module of each type logs its INIT and INIT COMPLETE TIME lines. Further ones of the same type (a
// mission with 28 placement modules gave 56 lines) are timed quietly, and once none of that type is still
// starting, one line gives how many there were and the slowest. Tools that look for the first
// "] Module ALiVE_" line still find it.
if (isNil "ALIVE_moduleInitSeen") then { ALIVE_moduleInitSeen = createHashMap };
private _typeM = typeOf _logic;
if(_start) then {
    // the number is taken and moved on in one unbroken step: two modules starting side by side both
    // took the same one (both AI Commanders logged as m_73), and the second's timer replaced the first's
    private _repeat = false;
    isNil {
        _moduleID = format["m_%1", ALIVE_moduleCount]; ALIVE_moduleCount = ALIVE_moduleCount + 1;
        // [started, finished, slowest, ids of the quiet ones]
        private _seen = ALIVE_moduleInitSeen getOrDefault [_typeM, []];
        if (_seen isEqualTo []) then { ALIVE_moduleInitSeen set [_typeM, [0, 0, 0, []]] } else {
            _repeat = true;
            _seen set [0, (_seen select 0) + 1];
            (_seen select 3) pushBack _moduleID;
        };
    };
    if (_repeat) then {
        if (isNil "ALIVE_timers") then { ALIVE_timers = [] call ALIVE_fnc_hashCreate };
        [ALIVE_timers, _moduleID, diag_tickTime] call ALIVE_fnc_hashSet;
    } else {
        _message = format["[%3|%1] Module %2 INIT",(getNumber(configfile >> "CfgVehicles" >>  typeOf _logic >> "functionPriority")), typeof _logic, _moduleID];
        [true, _message, _moduleID] call ALIVE_fnc_timer;
    };
}else{
    private _seen = ALIVE_moduleInitSeen getOrDefault [_typeM, []];
    if (_seen isNotEqualTo [] && {_moduleID in (_seen select 3)}) then {
        private _took = diag_tickTime - ([ALIVE_timers, _moduleID, diag_tickTime] call ALIVE_fnc_hashGet);
        private _done = [];
        isNil {
            _seen set [1, (_seen select 1) + 1];
            _seen set [2, (_seen select 2) max _took];
            if ((_seen select 1) >= (_seen select 0)) then {
                _done = [_seen select 1, _seen select 2];
                _seen set [0, 0]; _seen set [1, 0]; _seen set [2, 0];
            };
        };
        if (_done isNotEqualTo []) then {
            ["Module %1 INIT COMPLETE for %2 more, the slowest in %3", _typeM, _done select 0, (_done select 1) toFixed 3] call ALiVE_fnc_dump;
        };
    } else {
        _message = format["[%3|%1] Module %2 INIT COMPLETE TIME: ",(getNumber(configfile >> "CfgVehicles" >>  typeOf _logic >> "functionPriority")), typeof _logic, _moduleID];
        [false, _message, _moduleID] call ALIVE_fnc_timer;
    };
};

// For the War Room's INIT_DONE event: each module type's count and its slowest and total seconds, so a slow start
// names the module that held it up without the server's RPT (Late Night Ops took 336 to 1091 s to start, 4-5 Dec,
// and the War Room could only say "ALiVE ready"). Server only; the three slowest are kept as one short line, which the
// War Room stores whole (up to 1000 characters) and shows in its diagnostics list; its chart keeps its own "ALiVE ready"
if (isServer) then {
    if (isNil "ALiVE_initTook") then { ALiVE_initTook = createHashMap; ALiVE_initStarts = createHashMap };
    if (_start) then { ALiVE_initStarts set [_moduleID, diag_tickTime] } else {
        private _t0 = ALiVE_initStarts getOrDefault [_moduleID, -1];
        if (_t0 >= 0) then {
            ALiVE_initStarts deleteAt _moduleID;
            private _took = diag_tickTime - _t0;
            private _label = getText (configFile >> "CfgVehicles" >> _typeM >> "displayName");
            if ((_label find "$") == 0) then { _label = localize (_label select [1]) };
            if (_label == "") then { _label = _typeM };
            (ALiVE_initTook getOrDefault [_typeM, [_label, 0, 0, 0]]) params ["", "_n", "_max", "_sum"];
            ALiVE_initTook set [_typeM, [_label, _n + 1, _max max _took, _sum + _took]];
            private _rows = (values ALiVE_initTook) apply { [_x select 2, _x] };
            _rows sort false;
            // at most about 120 characters with "ALiVE ready; slowest: " in front: a long name is cut, and a module that
            // would run past that is left off
            private _line = "";
            {
                (_x select 1) params ["_l", "_c", "_m"];
                private _item = format ["%1%2 %3 s", _l select [0, 40], ["", format [" x%1", _c]] select (_c > 1), round _m];
                private _next = if (_line == "") then { _item } else { _line + ", " + _item };
                if (count _next > 98) exitWith {};
                _line = _next;
            } forEach (_rows select [0, 3]);
            ALiVE_initSlowest = _line;
        };
    };
};

_moduleID
