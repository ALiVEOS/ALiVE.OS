#include "\x\alive\addons\x_lib\script_component.hpp"
SCRIPT(ProfileNameSpaceSave);

/* ----------------------------------------------------------------------------
Function: ALiVE_fnc_ProfileNameSpaceSave

Description:
Saves a Hash with given Data to ProfileNameSpace

Parameters:
Array select 0: ID (f.e. "ALiVE_SYS_LOGISTICS")
Array select 1: data

Returns:
true 

Examples:
(begin example)
_result = ["ALiVE_SYS_LOGISTICS",_state] call ALiVE_fnc_ProfileNameSpaceSave
(end)

See Also:
ALiVE_fnc_ProfileNameSpaceLoad

Author:
Highhead
Jman
---------------------------------------------------------------------------- */

if !(isServer) exitwith {};

private _id = _this select 0;
private _data = _this select 1;
// a copy, as in fnc_bulkSaveData: a change made to it after this call is not part of what was saved (#1367)
if (!isNil "_data" && {_data isEqualTypeAny [[], createHashMap]}) then { _data = +_data };

// While a War Room backup is going in, a save from a script that can't wait is made once it is in: the backup would overwrite it.
if (!canSuspend && {(diag_tickTime - (missionNamespace getVariable ["ALiVE_storeFile_restoring", -1e6])) <= 600}) exitWith {
    [_id, if (isNil "_data") then { nil } else { _data }] spawn {
        waitUntil { (diag_tickTime - (missionNamespace getVariable ["ALiVE_storeFile_restoring", -1e6])) > 600 };
        _this call ALiVE_fnc_ProfileNameSpaceSave;
    };
    true
};

// Storage key includes `worldName` so copies of `mission.sqm` across
// map folders don't collide on the same profileNamespace entry. See
// 4990aaad for the parallel fix in sys_data + sys_player.
private _mission = format["ALiVE_%1_%2",missionName,worldName];
private _allMissions = profileNamespace getVariable [QMOD(SAVEDMISSIONS),[]];

// a War Room backup waiting to be restored goes in on the first read, which is too long a job for the one step below
// (or is going in already: then this waits for it, as the step below can't)
if (isNil "ALiVE_storeFile_restoreChecked" || {!isNil "ALiVE_storeFile_restoring"}) then { ["get", _mission] call ALiVE_fnc_storeFile };

// The mission's own values are read from its save every time. They were kept in ALIVE_PNS_STORE, which every module save
// fills with another store, so the next call here wrote that one over the values saved before (#1367).
// In one step, so two scripts saving at the same moment can't lose each other's value. Only the store's key and value
// lists are copied (+ [] doesn't copy what is in them): the one entry that changes is replaced whole.
isNil {
    private _was = ["get", _mission] call ALiVE_fnc_storeFile;
    private _store = if (isNil "_was") then { [] call ALiVE_fnc_HashCreate } else { [_was select 0, (_was select 1) + [], (_was select 2) + [], _was select 3] };
    [_store,_id,_data] call ALiVE_fnc_HashSet;
    ["set", _mission, _store] call ALiVE_fnc_storeFile;
};

if !(_mission in _allmissions) then {
    _allMissions set [count _allmissions,_mission];
    
    profileNamespace setVariable [QMOD(SAVEDMISSIONS), _allMissions];
    ALiVE_storeFile_dirtyShared = true;
};    

// Saved outside an autosave, the file is written straight away (storeFile "save"). Said in the RPT so a
// write can be traced to what made it: once a minute per ID at most, as in sys_data_pns fnc_writeData.
if ((missionNamespace getVariable ["ALIVE_PNS_HOLD_FRAME", -1]) != diag_frameNo) then {
    private _flushLog = missionNamespace getVariable ["ALIVE_PNS_FLUSH_LOG", createHashMap];
    (_flushLog getOrDefault [_id, [-1e9, 0]]) params ["_loggedAt", "_quiet"];
    if ((diag_tickTime - _loggedAt) >= 60) then {
        ["[ALiVE Data] %1 saved on its own, so the save file was written now%2", _id, ["", format [" (%1 more since the last line)", _quiet]] select (_quiet > 0)] call ALiVE_fnc_dump;
        _flushLog set [_id, [diag_tickTime, 0]];
    } else {
        _flushLog set [_id, [_loggedAt, _quiet + 1]];
    };
    missionNamespace setVariable ["ALIVE_PNS_FLUSH_LOG", _flushLog];
};

["save"] call ALiVE_fnc_storeFile;

true;