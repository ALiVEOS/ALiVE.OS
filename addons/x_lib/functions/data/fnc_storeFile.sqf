#include "\x\alive\addons\x_lib\script_component.hpp"
SCRIPT(storeFile);

/* ----------------------------------------------------------------------------
Function: ALiVE_fnc_storeFile

Description:
Where a mission's Local saves are kept: the mission's own save file (missionProfileNamespace,
<mission>.vars beside the profile) or, as before, the profile file every mission shares.
Saving the shared file rewrites every mission's saves in it, so a mission writing only its own
file pauses the server for less on each autosave.

The mission's own file is used when the server setting ALiVE_storeMissionFile is on (the default).
A save that cannot be written there (in Eden, or when the game turns it down) goes to the
shared file instead, as before. Until a later session has loaded a save back from the mission's
own file, every save is written to the shared file too, so a save is never lost to a first
write that failed; once loaded back and saved again, the shared copy is removed. Each copy
carries the time it was written, and a load takes the newer one. Server only.

Parameters:
String - what to do:
    "get" - the saved store under a name, from whichever file has the newer copy (nil if none)
    "set" - put a store under a name (written at the next "save")
    "save" - write the files now, or, during an autosave's one-frame save, once at its end
    "flush" - write the files now
    "delete" - remove a name from both files (written at the next "save")
    "wipeAll" - mark every mission's own file as wiped (Wipe ALL cannot reach other missions' files)
    "warRoomBackup" - send the War Room a copy of the whole save, if anything was saved since the last copy
             (set going by "flush" when the alive_wr mod is loaded on a dedicated server)
    "hold" - stop later "set"s for a name until the mission restarts, so a save that was just cleared
             is not written straight back by the next autosave, a player leaving or the mission ending.
             With slot names, only those slots are left out of what is written; with none, nothing is.
String - the name (for get, set, delete, hold)
Any - the store (for set), or an array of slot names (for hold, optional)

Returns:
The store for "get", nothing otherwise

Examples:
(begin example)
private _store = ["get", _missionKey] call ALiVE_fnc_storeFile;
["set", _missionKey, _store] call ALiVE_fnc_storeFile;
["save"] call ALiVE_fnc_storeFile;
(end)

See Also:
ALiVE_fnc_storeKeys, ALiVE_fnc_ProfileNameSpaceWipe

Author:
Jman
---------------------------------------------------------------------------- */

params [["_op", "", [""]], ["_key", "", [""]], "_value"];

if (!isServer) exitWith {};

#define STAMP(k) (k + "|written")
#define WIPED(k) (k + "|wipes")
#define WIPE_COUNT "ALiVE_storeWipes"
#define VERIFIED "ALiVE_storeLoadedBack"
#define WORKS "ALiVE_storeOwnFileWorks"

private _useMission = (missionNamespace getVariable ["ALiVE_storeMissionFile", true]) isEqualTo true && {!is3DEN};

// true when stamp _a (systemTimeUTC) is later than _b; no stamp is the oldest
private _fnc_later = {
    params ["_a", "_b"];
    if !(_a isEqualType [] && {count _a == 7}) exitWith { false };
    if !(_b isEqualType [] && {count _b == 7}) exitWith { true };
    private _later = false;
    for "_i" from 0 to 6 do {
        if ((_a select _i) != (_b select _i)) exitWith { _later = (_a select _i) > (_b select _i) };
    };
    _later
};

// a stamp as text for the RPT: 2026-12-07 07:50:46 UTC, or "none"
private _fnc_stampText = {
    params ["_s"];
    if !(_s isEqualType [] && {count _s >= 6}) exitWith { "none" };
    format ["%1-%2-%3 %4:%5:%6 UTC", _s select 0, [_s select 1, 2] call CBA_fnc_formatNumber, [_s select 2, 2] call CBA_fnc_formatNumber,
        [_s select 3, 2] call CBA_fnc_formatNumber, [_s select 4, 2] call CBA_fnc_formatNumber, [_s select 5, 2] call CBA_fnc_formatNumber]
};

private _result = nil;

switch (_op) do {

    case "get": {
        private _shared = profileNamespace getVariable _key;
        if (!isNil "_shared" && {!([_shared] call ALiVE_fnc_isHash)}) then { _shared = nil };
        private _own = nil;
        private _why = "";
        if (_useMission) then {
            // Once a session, what the mission's own save file came back with: each saved name and when it was
            // written. A save that is written but not read back (#1193) shows here as names missing, or older than
            // the last save in the previous session's RPT.
            if (isNil "ALiVE_storeFile_toldFile") then {
                ALiVE_storeFile_toldFile = true;
                private _stamps = (allVariables missionProfileNamespace) select { (count _x > 8) && {(_x select [count _x - 8]) == "|written"} };
                ALiVE_storeFile_fileHasSaves = (count _stamps > 0) || {missionProfileNamespace getVariable [WORKS, false]};
                ["[ALiVE Data] The mission's own save file (loaded %1, now %6) holds %2 saved name(s)%3; Wipe ALL count %4, known to work here %5",
                    isMissionProfileNamespaceLoaded, count _stamps,
                    (_stamps apply { format [" %1 written %2", _x select [0, count _x - 8], [missionProfileNamespace getVariable [_x, []]] call _fnc_stampText] }) joinString ";",
                    profileNamespace getVariable [WIPE_COUNT, 0], missionProfileNamespace getVariable [WORKS, false], [systemTimeUTC] call _fnc_stampText] call ALiVE_fnc_dump;
            };
            _own = missionProfileNamespace getVariable _key;
            // why the own file gives nothing, said below when the file holds other saves
            _why = switch (true) do {
                case (isNil "_own"): {
                    format ["not in the mission's own save file (its written time there %1, wipe mark %2)",
                        [missionProfileNamespace getVariable [STAMP(_key), []]] call _fnc_stampText, missionProfileNamespace getVariable [WIPED(_key), "none"]]
                };
                case !([_own] call ALiVE_fnc_isHash): { format ["in the mission's own save file but not a store (%1)", typeName _own] };
                case ((missionProfileNamespace getVariable [WIPED(_key), 0]) < (profileNamespace getVariable [WIPE_COUNT, 0])): {
                    format ["in the mission's own save file but from before a Wipe ALL (wipe mark %1, count now %2)",
                        missionProfileNamespace getVariable [WIPED(_key), 0], profileNamespace getVariable [WIPE_COUNT, 0]]
                };
                default { "" };
            };
            // a Wipe ALL since it was written wiped it too
            if (!isNil "_own" && {!([_own] call ALiVE_fnc_isHash) || {(missionProfileNamespace getVariable [WIPED(_key), 0]) < (profileNamespace getVariable [WIPE_COUNT, 0])}}) then { _own = nil };
        };

        private _from = "nothing saved yet";
        if (!isNil "_own" && {isNil "_shared" || {!([profileNamespace getVariable [STAMP(_key), []], missionProfileNamespace getVariable [STAMP(_key), []]] call _fnc_later)}}) then {
            _result = _own;
            _from = "the mission's own save file";
            // Proven readable: the shared copy goes at the next save that writes this file. Only a copy
            // read back in a later session counts, not one this session wrote itself.
            if !(_key in (missionNamespace getVariable ["ALiVE_storeFile_written", createHashMap])) then {
                private _loaded = missionNamespace getVariable ["ALiVE_storeFile_loaded", createHashMap];
                _loaded set [_key, true];
                missionNamespace setVariable ["ALiVE_storeFile_loaded", _loaded];
            };
        } else {
            if (!isNil "_shared") then {
                _result = _shared;
                _from = if (_useMission) then { "the shared profile file (kept there too until it has loaded back from the mission's own save file)" } else { "the shared profile file" };
            };
        };

        // a part loaded and not saved again this session is still part of the War Room's copy
        if (!isNil "_result" && {missionNamespace getVariable ["ALiVE_sys_data_warRoom", false]}) then {
            private _all = missionNamespace getVariable ["ALiVE_storeFile_wrAll", createHashMap];
            _all set [_key, true];
            missionNamespace setVariable ["ALiVE_storeFile_wrAll", _all];
        };

        private _told = missionNamespace getVariable ["ALiVE_storeFile_told", createHashMap];
        if !(_key in _told) then {
            _told set [_key, true];
            missionNamespace setVariable ["ALiVE_storeFile_told", _told];
            // A first start has nothing saved for every part (17 lines on a small mission): only the first is logged.
            // When the own file holds other saves, each part it lacks is said, with why (#1193).
            if (isNil "_result") then {
                if ((missionNamespace getVariable ["ALiVE_storeFile_fileHasSaves", false]) && {_why != ""}) then {
                    ["[ALiVE Data] Saved data %1 loaded from nothing: %2, and none in the shared profile file", _key, _why] call ALiVE_fnc_dump;
                } else {
                    if (isNil "ALiVE_storeFile_toldEmpty") then {
                        ALiVE_storeFile_toldEmpty = true;
                        ["[ALiVE Data] Saved data %1 loaded from %2 (other parts with nothing saved yet are not listed)", _key, _from] call ALiVE_fnc_dump;
                    };
                };
            } else {
                ["[ALiVE Data] Saved data %1 loaded from %2", _key, _from] call ALiVE_fnc_dump;
            };
        };
    };

    case "hold": {
        private _held = missionNamespace getVariable ["ALiVE_storeFile_held", createHashMap];
        private _slots = if (isNil "_value" || {!(_value isEqualType [])}) then { [] } else { _value };
        private _was = _held getOrDefault [_key, nil];
        // the whole name held stays held; otherwise the slots add up
        if (isNil "_was" || {_slots isEqualTo []}) then {
            _held set [_key, +_slots];
        } else {
            if (_was isNotEqualTo []) then { _held set [_key, _was + (_slots - _was)] };
        };
        missionNamespace setVariable ["ALiVE_storeFile_held", _held];
    };

    case "set": {
        // held since a clear (see "hold"): nothing, or the store without the held slots
        private _held = (missionNamespace getVariable ["ALiVE_storeFile_held", createHashMap]) getOrDefault [_key, nil];
        if (!isNil "_held") then {
            if (_held isEqualTo []) then { _value = nil } else {
                if ([_value] call ALiVE_fnc_isHash) then {
                    _value = +_value;
                    { [_value, _x] call ALiVE_fnc_hashRem } forEach _held;
                };
            };
        };
        if (isNil "_value") exitWith {};
        private _stamp = systemTimeUTC;
        private _sharedToo = true;
        if (_useMission) then {
            missionProfileNamespace setVariable [_key, _value];
            missionProfileNamespace setVariable [STAMP(_key), _stamp];
            missionProfileNamespace setVariable [WIPED(_key), profileNamespace getVariable [WIPE_COUNT, 0]];
            ALiVE_storeFile_dirtyOwn = true;
            private _written = missionNamespace getVariable ["ALiVE_storeFile_written", createHashMap];
            _written set [_key, true];
            missionNamespace setVariable ["ALiVE_storeFile_written", _written];
            // A name keeps its copy in the shared file until that name itself has loaded back from this mission's
            // own file (#1193). One small part loading back used to count for the whole file, so the large parts
            // saved after it went to the mission's own file alone; on a server where they never came back from it,
            // the campaign started fresh with nothing in the shared file either.
            _sharedToo = !(_key in (missionProfileNamespace getVariable [VERIFIED, []]));
        };
        if (_sharedToo) then {
            profileNamespace setVariable [_key, _value];
            profileNamespace setVariable [STAMP(_key), _stamp];
            ALiVE_storeFile_dirtyShared = true;
        };
        // a copy goes to the War Room once the save is written (see "warRoomBackup")
        if (missionNamespace getVariable ["ALiVE_sys_data_warRoom", false]) then {
            private _all = missionNamespace getVariable ["ALiVE_storeFile_wrAll", createHashMap];
            _all set [_key, true];
            missionNamespace setVariable ["ALiVE_storeFile_wrAll", _all];
            ALiVE_storeFile_wrDirty = true;
        };
    };

    // A backup copy of the whole save at the War Room, with the alive_wr mod on a dedicated server (8 Dec). The save
    // files here are still what a mission loads; the War Room keeps the newest three saves of each mission. Each copy
    // is complete: every name this session saved or loaded, split into records the War Room takes (150,000 characters
    // each, 200 at most), numbered across the whole save under an id of its own. A save is written a module at a time,
    // so the copy goes once it is done: a few seconds after an autosave, a minute and a half after any other write,
    // and straight away at the end of a server save and exit (fnc_buttonAbort). Nothing here waits: the extension
    // queues each record on disk and delivers it in the background.
    case "warRoomBackup": {
        if !(missionNamespace getVariable ["ALiVE_storeFile_wrDirty", false]) exitWith {};
        ALiVE_storeFile_wrDirty = false;
        ALiVE_storeFile_wrDue = nil;
        forceUnicode 1;
        // 150,000 characters of text a record: escaped for JSON it can double, and a character can take three bytes,
        // so a record stays under the War Room's 1 MB cap whatever the save holds
        private _chunk = 150000;
        private _t0 = diag_tickTime;
        private _esc = {
            // A backslash in the replacement is itself an escape (a replacement of \\ gives one backslash), so each
            // takes two: the copy went out with its quotes and backslashes bare, and the War Room turned every
            // record down as not JSON. Other control characters JSON can't hold are left out.
            (((((_this regexReplace ["\\", "\\\\"]) regexReplace ['"', '\\"']) regexReplace ["\n", "\\n"]) regexReplace ["\r", "\\r"]) regexReplace ["\t", "\\t"]) regexReplace ["[\x00-\x08\x0B\x0C\x0E-\x1F]", ""]
        };
        private _digits = {
            params ["_s"];
            (_s select [0, 6]) apply { [_x, 2] call CBA_fnc_formatNumber } joinString ""
        };
        private _now = systemTimeUTC;
        ALiVE_storeFile_wrCount = (missionNamespace getVariable ["ALiVE_storeFile_wrCount", 0]) + 1;
        private _saveId = format ["%1-%2", [_now] call _digits, ALiVE_storeFile_wrCount];
        private _mission = (format ["%1.%2", missionName, worldName]) select [0, 120];
        // each name's text, split into chunks, then numbered 1 to the total across the save
        private _chunks = [];
        private _chars = 0;
        private _sizes = [];
        {
            private _name = _x;
            private _value = if (_useMission && {!isNil {missionProfileNamespace getVariable _name}}) then { missionProfileNamespace getVariable _name } else { profileNamespace getVariable _name };
            if (!isNil "_value") then {
                private _text = str _value;
                // forceUnicode holds only in the scope it is set in, so it is set again in each: without it count and
                // select work in bytes, and a cut could split a letter that takes two or three bytes
                forceUnicode 1;
                private _len = count _text;
                _chars = _chars + _len;
                _sizes pushBack format ["%1 %2", _name, _len toFixed 0];
                for "_p" from 0 to ((ceil (_len / _chunk) max 1) - 1) do { forceUnicode 1; _chunks pushBack [_name, _text select [_p * _chunk, _chunk]] };
            };
        } forEach (keys (missionNamespace getVariable ["ALiVE_storeFile_wrAll", createHashMap]));
        if (_chunks isEqualTo []) exitWith {};
        private _parts = count _chunks;
        if (_parts > 200) exitWith {
            ["[ALiVE Data] The save is too big for a War Room backup copy: %1 characters in %2 parts (200 at most), so none was sent", _chars toFixed 0, _parts] call ALiVE_fnc_dump;
        };
        private _written = [_now] call _digits;
        private _records = 0;
        private _failed = "";
        private _ids = [];
        // The extension only queues each record; the War Room's answer comes back later. One it turns down is said
        // here, as nothing else would show it: "bad" is a record it could not read, "refused" a save too big to keep.
        if (isNil "ALiVE_storeFile_wrAnswers") then {
            ALiVE_storeFile_wrAnswers = addMissionEventHandler ["ExtensionCallback", {
                params ["_name", "_function", "_data"];
                if (_name == "alive_wr" && {_function == "send"} && {_data isEqualType ""} && {("""save"":""bad""" in _data) || {"""save"":""refused""" in _data}}) then {
                    ["[ALiVE Data] The War Room turned down part of the save's backup copy: %1", _data select [0, 300]] call ALiVE_fnc_dump;
                };
            }];
        };
        {
            _x params ["_name", "_text"];
            // joined, not formatted, so nothing can cut a long part short
            private _json = '{"mission":"' + (_mission call _esc) + '","name":"' + (_name call _esc) + '","written":' + _written + ',"saveId":"' + _saveId
                + '","part":' + str (_forEachIndex + 1) + ',"parts":' + str _parts + ',"text":"' + (_text call _esc) + '"}';
            private _reply = "alive_wr" callExtension ["send", ["saves", _json]];
            if ((_reply param [1, -1]) isEqualTo 0) then { _records = _records + 1; _ids pushBack (_reply param [0, ""]) } else { _failed = str _reply };
        } forEach _chunks;
        ["[ALiVE Data] Backup copy of the save sent to the War Room (save %1): %2 name(s), %3 of %4 part(s) queued, %5 characters, in %6 ms%7. Characters by name: %8. Record ids: %9", _saveId,
            count _sizes, _records, _parts, _chars toFixed 0,
            round ((diag_tickTime - _t0) * 1000), ["", format ["; the extension turned some down: %1", _failed]] select (_failed != ""), _sizes joinString ", ",
            if (count _ids > 2) then { format ["%1 to %2", _ids select 0, _ids select (count _ids - 1)] } else { _ids joinString ", " }] call ALiVE_fnc_dump;
    };

    case "delete": {
        { _x setVariable [_key, nil]; _x setVariable [STAMP(_key), nil] } forEach ([profileNamespace] + (if (_useMission) then {[missionProfileNamespace]} else {[]}));
        ALiVE_storeFile_dirtyShared = true;
        if (_useMission) then {
            missionProfileNamespace setVariable [WIPED(_key), nil];
            private _verified = missionProfileNamespace getVariable [VERIFIED, []];
            if (_key in _verified) then { missionProfileNamespace setVariable [VERIFIED, _verified - [_key]] };
            ALiVE_storeFile_dirtyOwn = true;
        };
    };

    case "wipeAll": {
        profileNamespace setVariable [WIPE_COUNT, (profileNamespace getVariable [WIPE_COUNT, 0]) + 1];
        ALiVE_storeFile_dirtyShared = true;
        if (_useMission) then {
            // whether the file works here is kept: cleared saves are still saved to it alone
            { missionProfileNamespace setVariable [_x, nil] } forEach ((allVariables missionProfileNamespace) select { "alive" in toLower _x && {_x != toLower WORKS} });
            ALiVE_storeFile_dirtyOwn = true;
        };
    };

    case "save": {
        // an autosave writes the files once, after its last module (fnc_autosave.sqf)
        if ((missionNamespace getVariable ["ALIVE_PNS_HOLD_FRAME", -1]) == diag_frameNo) then {
            ALIVE_PNS_HOLD_DIRTY = true;
        } else {
            // the flush below is storeFile's own call: pass on who asked for the save
            ALiVE_storeFile_by = _fnc_scriptNameParent;
            ["flush"] call ALiVE_fnc_storeFile;
        };
    };

    // ALiVE_saveBusyUntil tells the War Room mod a save is under way (8 Dec): it holds off its own heavy work until
    // diag_tickTime passes it. A deadline, not true/false, so a save that stops on a script error frees it in three
    // minutes by itself. Saves can overlap (a profile save inside an autosave), so a count says how many are running
    // and the deadline is cleared when the last one ends. "busyMore" moves it out again during a long save.
    case "busyStart": {
        if (diag_tickTime >= (missionNamespace getVariable ["ALiVE_saveBusyUntil", 0])) then { ALiVE_saveBusyCount = 0 };
        ALiVE_saveBusyCount = (missionNamespace getVariable ["ALiVE_saveBusyCount", 0]) + 1;
        ALiVE_saveBusyUntil = (missionNamespace getVariable ["ALiVE_saveBusyUntil", 0]) max (diag_tickTime + 180);
    };
    case "busyMore": {
        if ((missionNamespace getVariable ["ALiVE_saveBusyCount", 0]) > 0) then {
            ALiVE_saveBusyUntil = (missionNamespace getVariable ["ALiVE_saveBusyUntil", 0]) max (diag_tickTime + 180);
        };
    };
    case "busyEnd": {
        ALiVE_saveBusyCount = ((missionNamespace getVariable ["ALiVE_saveBusyCount", 0]) - 1) max 0;
        if (ALiVE_saveBusyCount == 0) then { ALiVE_saveBusyUntil = 0 };
    };

    case "flush": {
        ["busyStart"] call ALiVE_fnc_storeFile;
        private _askedBy = missionNamespace getVariable ["ALiVE_storeFile_by", ""];
        ALiVE_storeFile_by = nil;
        if (missionNamespace getVariable ["ALiVE_storeFile_dirtyOwn", false]) then {
            ALiVE_storeFile_dirtyOwn = false;
            private _verified = missionProfileNamespace getVariable [VERIFIED, []];
            // names loaded back from this file this session, written to it again now: their shared copy can go
            private _loaded = (keys (missionNamespace getVariable ["ALiVE_storeFile_loaded", createHashMap])) select {
                !(_x in _verified) && {!isNil {missionProfileNamespace getVariable _x}}
            };
            if (_loaded isNotEqualTo []) then {
                missionProfileNamespace setVariable [VERIFIED, _verified + _loaded];
                missionProfileNamespace setVariable [WORKS, true];
            };

            private _w = diag_tickTime;
            private _ok = saveMissionProfileNamespace;
            ALiVE_storeFile_writeSplit = format ["own file %1 ms", round ((diag_tickTime - _w) * 1000)];
            // Every write of the mission's own save file outside an autosave is said, with what asked for it, once a
            // minute per caller at most: the callers' own lines are rate limited and some paths have none.
            if ((missionNamespace getVariable ["ALiVE_storeFile_autoFlush", -1]) != diag_frameNo) then {
                private _by = if (_askedBy != "" || {isNil "_fnc_scriptNameParent"}) then { _askedBy } else { _fnc_scriptNameParent };
                private _flushLog = missionNamespace getVariable ["ALiVE_storeFile_flushBy", createHashMap];
                (_flushLog getOrDefault [_by, [-1e9, 0]]) params ["_loggedAt", "_quiet"];
                if ((diag_tickTime - _loggedAt) >= 60) then {
                    ["[ALiVE Data] The mission's save file was written outside an autosave, asked for by %1%2 (at %3, written %4)", [_by, "an unnamed script"] select (_by == ""), ["", format [" (%1 more since the last line)", _quiet]] select (_quiet > 0), [systemTimeUTC] call _fnc_stampText, _ok] call ALiVE_fnc_dump;
                    _flushLog set [_by, [diag_tickTime, 0]];
                } else {
                    _flushLog set [_by, [_loggedAt, _quiet + 1]];
                };
                missionNamespace setVariable ["ALiVE_storeFile_flushBy", _flushLog];
            };
            if (_ok) then {
                {
                    if (!isNil {profileNamespace getVariable _x}) then {
                        profileNamespace setVariable [_x, nil];
                        profileNamespace setVariable [STAMP(_x), nil];
                        ALiVE_storeFile_dirtyShared = true;
                        ["[ALiVE Data] Saved data %1 has loaded back from the mission's own save file, so it is now kept there only", _x] call ALiVE_fnc_dump;
                    };
                } forEach _loaded;
                missionNamespace setVariable ["ALiVE_storeFile_loaded", createHashMap];
            } else {
                // not written: everything put in it this session goes to the shared file instead
                missionProfileNamespace setVariable [VERIFIED, _verified];
                {
                    profileNamespace setVariable [_x, missionProfileNamespace getVariable _x];
                    profileNamespace setVariable [STAMP(_x), missionProfileNamespace getVariable STAMP(_x)];
                } forEach (keys (missionNamespace getVariable ["ALiVE_storeFile_written", createHashMap]));
                ALiVE_storeFile_dirtyShared = true;
                if (isNil "ALiVE_storeFile_toldFailed") then {
                    ALiVE_storeFile_toldFailed = true;
                    ["[ALiVE Data] The mission's own save file could not be written (isMissionProfileNamespaceLoaded %1), so saves go to the shared profile file", isMissionProfileNamespaceLoaded] call ALiVE_fnc_dump;
                };
            };
        };
        if (missionNamespace getVariable ["ALiVE_storeFile_dirtyShared", false]) then {
            ALiVE_storeFile_dirtyShared = false;
            private _w = diag_tickTime;
            saveProfileNamespace;
            // how long each file took, for the autosave's AUTOSAVE event
            private _prev = missionNamespace getVariable ["ALiVE_storeFile_writeSplit", ""];
            ALiVE_storeFile_writeSplit = (if (_prev == "") then { "" } else { _prev + ", " }) + format ["shared profile file %1 ms", round ((diag_tickTime - _w) * 1000)];
        };
        // the War Room's copy, once the save is done (see "warRoomBackup")
        if (missionNamespace getVariable ["ALiVE_storeFile_wrDirty", false]) then {
            ALiVE_storeFile_wrDue = diag_tickTime + ([90, 5] select ((missionNamespace getVariable ["ALiVE_storeFile_autoFlush", -1]) == diag_frameNo));
            if (isNil "ALiVE_storeFile_wrWaiter" || {scriptDone ALiVE_storeFile_wrWaiter}) then {
                ALiVE_storeFile_wrWaiter = [] spawn {
                    waitUntil { sleep 1; isNil "ALiVE_storeFile_wrDue" || {diag_tickTime >= ALiVE_storeFile_wrDue} };
                    ["busyStart"] call ALiVE_fnc_storeFile;
                    ["warRoomBackup"] call ALiVE_fnc_storeFile;
                    ["busyEnd"] call ALiVE_fnc_storeFile;
                };
            };
        };
        ["busyEnd"] call ALiVE_fnc_storeFile;
    };
};

if (isNil "_result") exitWith {};
_result
