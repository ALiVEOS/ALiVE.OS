#include "script_component.hpp"
SCRIPT(AUTOSAVE_PNS);

/* ----------------------------------------------------------------------------
Function: ALiVE_fnc_AUTOSAVE_PNS

Description:
Saves mission state to PNS in given interval!
!! Health Warning: This function is writing to file (freeze for about 2 seconds). Will cause desync and lag in MP !!

Parameters:
Number - Interval to save in seconds, or "now" to save once straight away (server only, Local source)

Returns:
nothing (nil)

Examples:
(begin example)
    // Will save every 15 minutes
    900 call ALiVE_fnc_AUTOSAVE_PNS

    // Saves once now, leaving any timed autosave as it is (for example from a trigger before a restart)
    "now" call ALiVE_fnc_AUTOSAVE_PNS
(end)

Author:
Highhead
Jman
Peer Reviewed:

---------------------------------------------------------------------------- */

// "now" saves once, straight away, and leaves a timed autosave running as it was. It's for a
// mission's own scripts and triggers, to save before a planned restart for example. Asked for on
// Discord: there was no way to save from a script, and a number here starts or replaces the timer.
private _once = (!isNil "_this") && {_this isEqualTo "now"};
private _interval = if (isNil "_this" || {_once}) then {-1} else {_this};

if !(isServer && {!isNil "ALiVE_SYS_DATA_SOURCE"} && {ALiVE_SYS_DATA_SOURCE == "pns"}) exitWith {["SYS DATA PNS - Local machine is not the server or local save not available! Exiting..."] call ALiVE_fnc_dump};

if (!_once && {!isNil "ALiVE_SYS_DATA_PNS_AUTOSAVE"}) then {terminate ALiVE_SYS_DATA_PNS_AUTOSAVE};

private _handle = [_interval, _once] spawn {

    params ["_interval", "_once"];

    while {_interval > 0 || {_once}} do {

        if (!_once) then { sleep _interval };

        // While Auto Pause holds the modules with no players on, one save after the pause keeps the
        // campaign; every timed save after it wrote the same state again and froze the server for
        // nothing. So the timer skips until a player is back. A save asked for "now" always runs.
        private _pausedAt = missionNamespace getVariable ["ALiVE_PAUSEMODULES_PAUSEDAT", -1];
        if (
            !_once &&
            {_pausedAt >= 0} &&
            {(missionNamespace getVariable ["ALiVE_SYS_DATA_PNS_LASTSAVE", -1]) > _pausedAt}
        ) then {
            if !(missionNamespace getVariable ["ALiVE_SYS_DATA_PNS_PAUSESKIP", false]) then {
                ALiVE_SYS_DATA_PNS_PAUSESKIP = true;
                ["SYS DATA PNS Autosave - modules paused and saved since the pause, so the timed saves wait for a player"] call ALiVE_fnc_dump;
            };
            continue;
        };
        ALiVE_SYS_DATA_PNS_PAUSESKIP = false;

        // A timed save on a server already below 10 fps waits for it to recover, up to 2 minutes: the save's one
        // frame came on top of a slow one (0.8 fps with 26 players). A save asked for now never waits
        if (!_once && {diag_fps < 10}) then {
            ["SYS DATA PNS Autosave - the server is at %1 fps, so the save waits up to 2 minutes for 10", round diag_fps] call ALiVE_fnc_dump;
            private _holdUntil = time + 120;
            waitUntil { sleep 2; diag_fps >= 10 || {time > _holdUntil} };
        };

        // a save asked for now (a trigger, a script, a War Room order) only waits for the two notices below;
        // the timed one gives the five seconds' warning first, as players expect it
	    if (!_once) then { sleep 5 };
	    // tells the War Room mod a save is under way, until the end of this pass (ALiVE_fnc_storeFile "busyStart")
	    ["busyStart"] call ALiVE_fnc_storeFile;
	    TitleText ["ALiVE IS PREPARING TO SAVE...","PLAIN"];
	    sleep 1;
        ["IS SAVING..."] call ALiVE_fnc_dumpMPH;
        sleep 1;
	    TitleText ["ALiVE IS SAVING...","PLAIN"];
	    sleep 1;

	    // Export the profiles that aren't spawned a few at a time first, so the one-frame save below only
	    // has to export the ones spawned or changed since
	    private _prepStart = diag_tickTime;
	    private _prepared = 0;
	    // (only when this pass saves the profiles: the profile save skips itself within five minutes of the last one)
	    if ((missionNamespace getVariable ["ALIVE_saveProfilesPersistent", false]) && {!isNil "ALIVE_profileHandler"}
	        && {isNil "ALiVE_sysProfileLastSaveTime" || {time - ALiVE_sysProfileLastSaveTime > 300}}) then {
	        _prepared = [ALIVE_profileHandler, "prepareExportProfileData"] call ALIVE_fnc_profileHandler;
	    };
	    // Each player's record is brought up to date one player a frame, so the one-frame save below only writes
	    // them (with 26 players the updates were most of Server Player OPD). Only those whose restore is in, as
	    // the save itself does; the save skips anyone listed here and still updates one who joined since
	    ALiVE_sys_player_savePrepared = [];
	    if (!isNil "ALiVE_sys_player" && {ALiVE_sys_player getVariable ["enablePlayerPersistence", false]}) then {
	        {
	            private _puid = getPlayerUID _x;
	            if (_puid != "" && {ALiVE_sys_player getVariable [_puid + "_restored", false]}) then {
	                isNil { [ALiVE_sys_player, "setPlayer", [_x]] call ALIVE_fnc_player };
	                ALiVE_sys_player_savePrepared pushBack _puid;
	                sleep 0.01;
	            };
	        } forEach (allPlayers - entities "HeadlessClient_F");
	    };
	    private _prepTime = diag_tickTime - _prepStart;
	    // when the save was due; the held time below is taken inside its own frame. Measured from here, a busy
	    // scheduler's wait before that frame was counted as a 3.6 s "start" stage of a 7.5 s save (WR, 5 Dec)
	    private _dueAt = diag_tickTime;
	    private _saveStart = _dueAt;
	    private _saveEnd = -1;
	    private _writeDue = false;
	    ALiVE_diag_profileSaveSplit = nil;
	    // the time each part of the save took, for the AUTOSAVE event: a stage runs from its label to the next one
	    private _stages = [];
	    private _stageName = "start";
	    private _stageAt = _saveStart;
	    private _fnc_stage = {
	        private _ms = round ((diag_tickTime - _stageAt) * 1000);
	        if (_stageName != "" && {_ms >= 5}) then { _stages pushBack format ["%1 %2", _stageName, _ms] };
	        _stageName = _this; _stageAt = diag_tickTime;
	    };
	    {
			_saveStart = diag_tickTime; _stageAt = _saveStart;
			// Every module saved in this frame waits, and the file is written once at the end
			MOD(PNS_HOLD_FRAME) = diag_frameNo;
			MOD(PNS_HOLD_DIRTY) = false;

			// Save player state player in SP or hosted
			if (hasInterface) then {
			    private ["_name","_uid","_id"];

			    _id = player;
			    _name = name player;
			    _uid = getPlayerUID player;

			    if !(isNil "ALiVE_sys_player") then {
                    ["SYS DATA PNS Autosave - Save Player Data id: %1 name: %2 uid: %3",_id,_name,_uid] call ALiVE_fnc_dump;

                    "Player Data OPD" call _fnc_stage;
                    ["SYS DATA PNS Autosave - Player Data OPD"] call ALiVE_fnc_dump;

			         if (ALiVE_sys_player getvariable "saveLoadout") then {
			                private ["_gearHash","_unit"];

                            "Storing Player Gear" call _fnc_stage;
                            ["SYS DATA PNS Autosave - Storing Player Gear"] call ALiVE_fnc_dump;

			                _gearHash = [ALiVE_sys_player, "setGear", [player]] call ALIVE_fnc_player;
			                [ALiVE_sys_player, "updateGear", [player, _gearHash]] call ALiVE_fnc_player;
			        };
			        [_id, _name, _uid] call ALIVE_fnc_player_onPlayerDisconnected;
			    };

				if (["ALiVE_sys_profile"] call ALiVE_fnc_isModuleAvailable) then {

					"Player Profile Handler OPD" call _fnc_stage;
					["SYS DATA PNS Autosave - Player Profile Handler OPD"] call ALiVE_fnc_dump;
					[_id, _name, _uid] call ALIVE_fnc_profile_onPlayerDisconnected;
				};
	        };

            // Save mission state data

            _uid = "";
    		_id = "";

			if !(isNil "ALiVE_sys_data") then {
			    "Server Data OPD" call _fnc_stage;
			    ["SYS DATA PNS Autosave - Server Data OPD"] call ALiVE_fnc_dump;
			    [_id, "__SERVER__", _uid] call ALIVE_fnc_data_onPlayerDisconnected;
			};

			if !(isNil "ALiVE_sys_player") then {
			    "Server Player OPD" call _fnc_stage;
			    ["SYS DATA PNS Autosave - Server Player OPD"] call ALiVE_fnc_dump;
			    [_id, "__SERVER__", _uid] call ALIVE_fnc_player_onPlayerDisconnected;
			};

			private _lastProfileSave = missionNamespace getVariable ["ALiVE_sysProfileLastSaveTime", -1];
			if (["ALiVE_sys_profile"] call ALiVE_fnc_isModuleAvailable) then {
			    "Profiles" call _fnc_stage;
			    ["SYS DATA PNS Autosave - Server Save Profiles"] call ALiVE_fnc_dump;
			    [] call ALiVE_fnc_profilesSaveData;
			};
			// Whether the profiles were saved on this pass, or aren't kept at all. The profile save skips
			// itself within five minutes of the last one.
			private _profilesSaved = !(missionNamespace getVariable ["ALIVE_saveProfilesPersistent", false])
			    || {(missionNamespace getVariable ["ALiVE_sysProfileLastSaveTime", -1]) != _lastProfileSave};

			if (["ALiVE_mil_OPCOM"] call ALiVE_fnc_isModuleAvailable) then {
			    "OPCOM" call _fnc_stage;
			    ["SYS DATA PNS Autosave - Server Save OPCOM State"] call ALiVE_fnc_dump;
			    _results = [] call ALiVE_fnc_OPCOMSaveData;
			};

			// player and Zeus trenches of sides with no AI Commander (#1273)
			if (!isNil "ALiVE_mil_fieldworks" && {!isNull ALiVE_mil_fieldworks}) then {
			    private _fieldworksTrusted = true;
			    ["save"] call ALIVE_fnc_fieldworksOrder;
			};

			if (["ALiVE_mil_IED"] call ALiVE_fnc_isModuleAvailable) then {
				"IED" call _fnc_stage;
				["ALiVE SYS DATA PNS Autosave - Server Save IED State"] call ALIVE_fnc_dump;
				[] call ALiVE_fnc_IEDSaveData;
			};

			if (["ALiVE_mil_cqb"] call ALiVE_fnc_isModuleAvailable) then {
			    "CQB" call _fnc_stage;
			    ["SYS DATA PNS Autosave - Server Save CQB State"] call ALiVE_fnc_dump;
			    [] call ALiVE_fnc_CQBSaveData;
			};

			if (["ALiVE_sys_logistics"] call ALiVE_fnc_isModuleAvailable) then {
			    "Logistics" call _fnc_stage;
			    ["SYS DATA PNS Autosave - Server Save Logistics State"] call ALiVE_fnc_dump;
			    [] call ALiVE_fnc_logisticsSaveData;
			};

			if (["ALiVE_sys_marker"] call ALiVE_fnc_isModuleAvailable) then {
			    "Markers" call _fnc_stage;
			    ["SYS DATA PNS Autosave - Server Save Markers State"] call ALiVE_fnc_dump;
			    [] call ALiVE_fnc_markerSaveData;
			};

			if (["ALiVE_sys_spotrep"] call ALiVE_fnc_isModuleAvailable) then {
			    "SPOTREP" call _fnc_stage;
			    ["SYS DATA PNS Autosave - Server Save SPOTREP State"] call ALiVE_fnc_dump;
			    [] call ALiVE_fnc_spotrepSaveData;
			};

			if (["ALiVE_sys_sitrep"] call ALiVE_fnc_isModuleAvailable) then {
			    "SITREP" call _fnc_stage;
			    ["SYS DATA PNS Autosave - Server Save SITREP State"] call ALiVE_fnc_dump;
			    [] call ALiVE_fnc_sitrepSaveData;
			};

			if (["ALiVE_sys_patrolrep"] call ALiVE_fnc_isModuleAvailable) then {
			    "PATROLREP" call _fnc_stage;
			    ["SYS DATA PNS Autosave - Server Save PATROLREP State"] call ALiVE_fnc_dump;
			    [] call ALiVE_fnc_patrolrepSaveData;
			};

			if (["ALiVE_mil_logistics"] call ALiVE_fnc_isModuleAvailable) then {
			    "ML" call _fnc_stage;
			    ["SYS DATA PNS Autosave - Server Save ML State"] call ALiVE_fnc_dump;
			    [] call ALiVE_fnc_MLSaveData;
			};

			if (["ALiVE_SUP_FOB"] call ALiVE_fnc_isModuleAvailable) then {
			    "Player FOBs" call _fnc_stage;
			    ["SYS DATA PNS Autosave - Server Save Player FOBs"] call ALiVE_fnc_dump;
			    [] call ALiVE_fnc_fobSaveData;
			};

			if (["ALiVE_SYS_CRATERS"] call ALiVE_fnc_isModuleAvailable) then {
			    "Persistent Craters" call _fnc_stage;
			    ["SYS DATA PNS Autosave - Server Save Persistent Craters"] call ALiVE_fnc_dump;
			    [] call ALiVE_fnc_cratersSaveData;
			};

			if (["ALiVE_mil_c2istar"] call ALiVE_fnc_isModuleAvailable) then {
			    "Task" call _fnc_stage;
			    ["SYS DATA PNS Autosave - Server Save Task State"] call ALiVE_fnc_dump;
			    [] call ALiVE_fnc_taskHandlerSaveData;
			};

			// The air commander used to be saved only by Save and Exit, so a mission kept by the
			// autosave alone lost every change to its aircraft since the last one. Its save never
			// suspends, so it can run in this block. Only one set to Persistent is saved, and only on
			// a pass that saved the profiles too: the two are loaded together, and an air commander
			// saved after the profiles can bring back twice an aircraft it took over in between, once
			// from its own record and once from the profile the older profile save still holds.
			if (((entities "Module_F") findIf {typeOf _x == "ALiVE_mil_ato" && {[_x, "persistent"] call ALIVE_fnc_ATOKernel}}) > -1) then {
			    if (_profilesSaved) then {
			        "ATO" call _fnc_stage;
			        ["SYS DATA PNS Autosave - Server Save ATO State"] call ALiVE_fnc_dump;
			        // A refused save says why, as Save and Exit shows it on the admin's tablet.
			        {
			            if ((_x find "refused") > -1) then { [_x] call ALiVE_fnc_dump };
			        } forEach (([] call ALiVE_fnc_ATOSaveData) param [1, []]);
			    } else {
			        "ATO skipped" call _fnc_stage;
			        ["SYS DATA PNS Autosave - ATO State not saved on this pass: it's saved with the profiles, and the profile save waits five minutes between saves"] call ALiVE_fnc_dump;
			    };
			};

			MOD(PNS_HOLD_FRAME) = -1;
			_writeDue = MOD(PNS_HOLD_DIRTY);
			"" call _fnc_stage;
			_saveEnd = diag_tickTime;

		} call CBA_fnc_Directcall;
	    ALiVE_profileExportCache = nil;
	    ALiVE_sys_player_savePrepared = nil;
	    // how long the one-frame save held the server, for the RPT and the War Room's Diagnostics
	    if (_saveEnd < 0) then { _saveEnd = diag_tickTime };
	    private _heldFor = (round ((_saveEnd - _saveStart) * 100)) / 100;
	    // the wait for that frame, when there was one worth telling: the server ran its other scripts meanwhile
	    private _waitText = "";
	    if ((_saveStart - _dueAt) >= 0.5) then { _waitText = format ["; it began %1 s after it was due, as the server's scripts were busy", (round ((_saveStart - _dueAt) * 10)) / 10] };
	    // The files are written on a frame of their own: the write was the biggest part of the stall (about 2 s on a
	    // big mission) and came on top of every module's save. Everything it writes was put in place in the frame above.
	    private _writeText = "";
	    if (_writeDue) then {
	        sleep 0.01;
	        ALiVE_storeFile_writeSplit = nil;
	        isNil {
	            private _w = diag_tickTime;
	            ALiVE_storeFile_autoFlush = diag_frameNo;
	            ["flush"] call ALiVE_fnc_storeFile;
	            _writeText = format ["; file write %1 ms on its own frame (%2)", round ((diag_tickTime - _w) * 1000), missionNamespace getVariable ["ALiVE_storeFile_writeSplit", ""]];
	        };
	    };
	    if (isServer && {!isNil "ALiVE_fnc_diagEvent"}) then {
	        ["SYS_DATA", "AUTOSAVE", format ["Saved in %1 s, ms: %2%3%4%5%6", _heldFor, _stages joinString ", ", missionNamespace getVariable ["ALiVE_diag_profileSaveSplit", ""], if (_prepared isEqualType 0 && {_prepared > 0}) then { format ["; %1 profiles prepared over %2 s before it", _prepared, (round (_prepTime * 10)) / 10] } else {""}, _writeText, _waitText], [0,0]] call ALiVE_fnc_diagEvent;
	    };

	    sleep 0.2;
        // when the last save finished, for the pause check above (and for a server swap waiting on a save)
        ALiVE_SYS_DATA_PNS_LASTSAVE = serverTime;
        ["SAVING FINISHED!"] call ALiVE_fnc_dumpMPH;
        ["SYS DATA PNS Autosave - the save held the server for %1 s%2%3", _heldFor, _writeText, _waitText] call ALiVE_fnc_dump;
        ["busyEnd"] call ALiVE_fnc_storeFile;
	    sleep 2;
	    TitleText ["","PLAIN"];

        if (_once) exitWith {};
    };

    if (_once) exitWith {};

    ["SYS DATA PNS - AutoSave (local) process exiting... (%1)",ALiVE_SYS_DATA_PNS_AUTOSAVE] call ALiVE_fnc_dump;

	terminate ALiVE_SYS_DATA_PNS_AUTOSAVE; ALiVE_SYS_DATA_PNS_AUTOSAVE = nil;
};

if (!_once) then { ALiVE_SYS_DATA_PNS_AUTOSAVE = _handle };