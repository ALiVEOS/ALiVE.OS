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

A mission that is not run again never loads its saves back, so its copies stay in the shared
file. One mission cannot see whether another's own file can be read, so by default those
copies are never removed. With the server setting ALiVE_storeClearOldCopies on (off by
default), a mission whose own saves all came back from its own file removes the copies other
missions last wrote more than 14 days ago (see "flush"). Only copies marked as also written
to their own mission's file go; copies from before the mark (build 3.2.0.2612221) stay.
The War Room can ask for one clearing with that setting off, limited to copies it has checked
have a backup (ALiVE_storeFile_clearOnly, see "flush").
With that setting off, the first write of a session says in the RPT, once, how many such copies
there are (the line contains "[ALiVE Data] [Old saves]"; ALiVE_storeOldCopiesNote off hides it),
unless this mission's own file could not be written or a save didn't come back from it.

Parameters:
String - what to do:
    "get" - the saved store under a name, from whichever file has the newer copy (nil if none)
    "set" - put a store under a name (written at the next "save")
    "save" - write the files now, or, during an autosave's one-frame save, once at its end
    "flush" - write the files now
    "delete" - remove a name from both files (written at the next "save")
    "wipeAll" - mark every mission's own file as wiped (Wipe ALL cannot reach other missions' files)
    "warRoomBackup" - send the War Room a copy of the whole save, if anything was saved since the last copy
             (set going by "flush" when the alive_wr mod is loaded on a dedicated server). With "final" as the
             name (a server save and exit), a copy still being written in the background is stopped and the
             whole save sent now, before the mission ends.
    "restore" - put back a save from a War Room backup file the server's operator dropped into the War Room
             mod's restore folder. Run once, by itself, before the first save is read or written.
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
// a shared copy of a name that is in its mission's own file too (#1193), so the shared file is not its only save
#define COPY(k) (k + "|copy")

private _useMission = (missionNamespace getVariable ["ALiVE_storeMissionFile", true]) isEqualTo true && {!is3DEN};

// a War Room backup file waiting in the restore folder goes in before anything reads or writes a save
if (isNil "ALiVE_storeFile_restoreChecked" && {_op in ["get", "set", "flush", "save"]}) then {
    ALiVE_storeFile_restoreChecked = true;
    // a backup takes seconds to read in a script that can wait, and others go on meanwhile: a value one of them saved was
    // then overwritten by the backup, or a store was loaded just before the backup went in
    ALiVE_storeFile_restoring = diag_tickTime;
    private _storeRestore = true;
    ["restore"] call ALiVE_fnc_storeFile;
    ALiVE_storeFile_restoring = nil;
};
// so reading and saving wait for it, where they can (not the restore's own saves, and ten minutes at most)
if (_op in ["get", "set"] && {canSuspend} && {isNil "_storeRestore"}) then {
    waitUntil { (diag_tickTime - (missionNamespace getVariable ["ALiVE_storeFile_restoring", -1e6])) > 600 };
};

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

// A store as text that reads back exactly with parseSimpleArray. It is str, except for numbers: str keeps six figures,
// so a position of 11619.867 came back as 11619.9, and a quarter of the numbers in a real campaign save changed. Any
// number str would change is written with as many decimals as it needs to read back the same (1% more text).
// The game holds no text over 10,000,000 letters: joining more gives an error and nothing, and a copy with that part
// missing would still have gone out. _textTooLong says it happened.
private _textTooLong = false;
private _fnc_exactText = {
    if (isNil "_this") exitWith { "any" };
    if (_this isEqualType []) exitWith {
        if (_textTooLong) exitWith { "any" };
        private _parts = _this apply { if (isNil "_x") then { "any" } else { _x call _fnc_exactText } };
        private _joined = _parts joinString ",";
        if (isNil "_joined" || {_joined == "" && {_parts isNotEqualTo []}}) exitWith { _textTooLong = true; "any" };
        "[" + _joined + "]"
    };
    if (_this isEqualTypeAny ["", true]) exitWith { str _this };
    // parseSimpleArray reads only numbers, text, true/false, arrays and any: a side goes as a marked text the restore
    // turns back into the side, and a group, object or the like (gone by the next mission anyway) as any. Written as
    // str they made the part unreadable: the player data of AshTray's backup holds groups and sides (9 Dec)
    if (_this isEqualType west) exitWith { str ("#ALIVE_SIDE#" + str _this) };
    if !(_this isEqualType 0) exitWith { "any" };
    private _s = str _this;
    // not a number, or too large for decimals: as str writes it
    if ((parseNumber _s) isEqualTo _this || {!(_this == _this)} || {abs _this >= 1e30}) exitWith { _s };
    private _k = 0;
    while { _s = _this toFixed _k; !((parseNumber _s) isEqualTo _this) && {_k < 20} } do { _k = _k + 1 };
    _s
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
            // Whether each save this session loaded came back from the mission's own file, for "flush" to clear out other
            // missions' old copies. A new name, saved nowhere yet, counts as fine. One that came from the shared file, or that
            // was saved before and came back from neither, stops the clearing for the session.
            if (_useMission && {!(_key in (missionNamespace getVariable ["ALiVE_storeFile_written", createHashMap]))}) then {
                private _names = profileNamespace getVariable [QMOD(SAVEDMISSIONS), []];
                private _isOwn = !isNil "_result" && {_from == "the mission's own save file"};
                if (_isOwn) then { ALiVE_storeFile_readOwn = true };
                if (!_isOwn && {!isNil "_result" || {!isNil {missionProfileNamespace getVariable STAMP(_key)}} || {_names isEqualType [] && {(_names findIf { _x isEqualType "" && {_x == _key} }) > -1}}}) then {
                    ALiVE_storeFile_notOwn = true;
                    // loaded from the shared file: that copy may be the only good one, so "set" doesn't mark it as spare
                    if (!isNil "_result") then {
                        private _fromShared = missionNamespace getVariable ["ALiVE_storeFile_fromShared", createHashMap];
                        _fromShared set [_key, true];
                        missionNamespace setVariable ["ALiVE_storeFile_fromShared", _fromShared];
                    };
                } else {
                    private _proven = missionNamespace getVariable ["ALiVE_storeFile_proven", createHashMap];
                    _proven set [toLower _key, true];
                    missionNamespace setVariable ["ALiVE_storeFile_proven", _proven];
                };
            };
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

    // A save put back by hand from a War Room backup (8 Dec). The operator downloads a backup from the War Room, copies the
    // file into the restore folder beside the War Room mod (@alive_wr\restore\) and restarts the mission. Here, before
    // any module reads its save, the file is read through the mod, checked and written into the save files, and the mod
    // marks it used so it goes in once. The mod reads nothing outside that folder. A file for another mission, or one
    // that does not read back whole, is left as it is and the RPT says why: nothing is written from it.
    // The file: "ALIVE-SAVE-BACKUP 1", "mission=<mission.map> saveId=<id> written=<time>", then for each name
    // "NAME <name>", "LENGTH <letters>", the store's text (letters, not lines: it can hold line breaks) and a line
    // break, and "END" last.
    case "restore": {
        private _nl = toString [10];
        // Letters, not bytes: forceUnicode does not hold from one command to the next here (a backup with Cyrillic in it
        // was cut 9 letters short on the rig), so each step that counts letters sets it and does that one thing
        private _fnc_len = { forceUnicode 1; count _this };
        private _fnc_cut = { params ["_s", "_a", "_n"]; forceUnicode 1; _s select [_a, _n] };
        private _fnc_find = { params ["_s", "_t", "_a"]; forceUnicode 1; _s find [_t, _a] };
        // A backup made before 9 Dec wrote a group, object or side as str ("<NULL-group>", "O Alpha 3-4", EAST), which
        // parseSimpleArray cannot read. Each value outside the quotes that is not a number, true, false or any is put as
        // any, and a side as the marked text the writer uses now
        private _fnc_readable = {
            private _c = toArray _this;
            private _out = [];
            private _seg = [];
            private _in = false;
            private _i = 0;
            private _n = count _c;
            private _flush = {
                if (_seg isEqualTo []) exitWith {};
                private _w = trim (toString _seg);
                if !(_w in ["true", "false", "any", ""] || {_w regexMatch "-?[0-9.]+([eE][-+]?[0-9]+)?"}) then {
                    private _s = ["WEST", "EAST", "GUER", "CIV", "LOGIC", "UNKNOWN", "ENEMY", "AMBIENT LIFE", "EMPTY"] find _w;
                    _w = if (_s > -1) then { str ("#ALIVE_SIDE#" + _w) } else { "any" };
                };
                _out append toArray _w;
                _seg = [];
            };
            while { _i < _n } do {
                private _ch = _c select _i;
                if (_in) then {
                    _out pushBack _ch;
                    if (_ch == 34) then {
                        if (_i + 1 < _n && {(_c select (_i + 1)) == 34}) then { _out pushBack 34; _i = _i + 1 } else { _in = false };
                    };
                } else {
                    switch (true) do {
                        case (_ch == 34): { call _flush; _in = true; _out pushBack _ch };
                        case (_ch in [91, 93, 44]): { call _flush; _out pushBack _ch };
                        default { _seg pushBack _ch };
                    };
                };
                _i = _i + 1;
            };
            call _flush;
            toString _out
        };
        // true if the text has a value outside the quotes that is not a number, true, false or any (a word inside a
        // quote can match too: the clean-up then changes nothing). Such text goes straight to the clean-up, as trying it
        // first put a format error in the RPT
        private _fnc_odd = {
            private _m = _this regexFind ["[\[,][A-Za-z<][^,\]""\[]*"];
            (_m findIf { !((((_x select 0) select 0) select [1]) in ["true", "false", "any"]) }) > -1
        };
        // the marked text of a side back into the side
        private _fnc_sides = {
            if (_this isEqualType "") exitWith {
                private _s = ["#ALIVE_SIDE#WEST", "#ALIVE_SIDE#EAST", "#ALIVE_SIDE#GUER", "#ALIVE_SIDE#CIV", "#ALIVE_SIDE#LOGIC", "#ALIVE_SIDE#UNKNOWN",
                    "#ALIVE_SIDE#ENEMY", "#ALIVE_SIDE#AMBIENT LIFE", "#ALIVE_SIDE#EMPTY"] find _this;
                if (_s < 0) then { _this } else { [west, east, resistance, civilian, sideLogic, sideUnknown, sideEnemy, sideAmbientLife, sideEmpty] select _s }
            };
            if (_this isEqualType []) exitWith { _this apply { if (isNil "_x") then { nil } else { _x call _fnc_sides } } };
            _this
        };
        // a part reads back only if writing what was read gives the same text: parseSimpleArray can report a format
        // error and still give back a one-item array of part of it (AshTray's player data, 9 Dec)
        private _fnc_readBack = {
            params ["_t"];
            private _one = parseSimpleArray ("[" + _t + "]");
            if (isNil "_one" || {!(_one isEqualType [])} || {count _one != 1} || {isNil {_one select 0}}) exitWith { nil };
            if !(((_one select 0) call _fnc_exactText) isEqualTo _t) exitWith { nil };
            _one select 0
        };
        private _list = "alive_wr" callExtension ["restoreList", []];
        // no War Room mod, or nothing to restore
        if ((_list param [2, 1]) != 0 || {!((_list param [0, ""]) select [0, 1] == "[")}) exitWith {};
        private _files = parseSimpleArray (_list select 0);
        if (_files isEqualTo []) exitWith {};
        private _mission = (format ["%1.%2", missionName, worldName]) select [0, 120];

        // A file opened and saved in an editor can come back with Windows line endings or a byte-order mark: every
        // LENGTH then lands in the wrong place, and the file read as broken rather than edited. The War Room writes
        // neither, so a mark at the start is dropped, and when the first line ends in CR LF (the whole file was
        // converted) every CR LF goes back to LF. [text, whether anything was changed]
        private _fnc_clean = {
            private _s = _this;
            private _changed = false;
            forceUnicode 1;
            if ((_s select [0, 1]) == toString [65279]) then { forceUnicode 1; _s = _s select [1]; _changed = true };
            forceUnicode 1;
            if ((_s select [0, 21]) == ("ALIVE-SAVE-BACKUP 1" + toString [13, 10])) then { _s = _s regexReplace ["\r\n", toString [10]]; _changed = true };
            [_s, _changed]
        };

        // the start of the file through the mod, 8,000 letters a call
        private _fnc_read = {
            params ["_file", ["_upTo", 1e9]];
            private _parts = [];
            private _at = 0;
            private _total = -1;
            private _err = "";
            while { _err == "" && {_total < 0 || {_at < (_total min _upTo)}} } do {
                // the position goes as text: a number of a million or more goes as "1.00569e+006", six figures, and the
                // mod read from a few letters too early, so a backup over a million letters came back with letters
                // repeated (AshTray's 07:30 backup, 9 Dec). A whole number up to 16,777,216 is exact as text.
                private _r = "alive_wr" callExtension ["restoreRead", [_file, _at toFixed 0, 8000]];
                private _p = if ((_r param [2, 1]) == 0 && {((_r param [0, ""]) select [0, 1]) == "["}) then { parseSimpleArray (_r select 0) } else { [] };
                if (count _p < 3 || {(_p select 1) <= 0}) then {
                    _err = format ["the War Room mod could not read it at letter %1 (%2)", _at, (_r param [0, ""]) select [0, 200]];
                } else {
                    _parts pushBack (_p select 0);
                    _at = _at + (_p select 1);
                    _total = _p select 2;
                };
            };
            [_err, _parts joinString ""]
        };

        {
            private _file = _x;
            // the first two lines say which mission's save it is
            ([_file, 400] call _fnc_read) params ["_err", "_head"];
            private _head0 = _head;
            (_head call _fnc_clean) params ["_head", "_edited"];
            private _lines = _head splitString _nl;
            private _for = "";
            if (count _lines >= 2 && {([_lines select 1, "mission=", 0] call _fnc_find) == 0}) then {
                private _l = _lines select 1;
                private _end = [_l, " saveId=", 0] call _fnc_find;
                _for = if (_end > 8) then { [_l, 8, _end - 8] call _fnc_cut } else { "" };
            };
            switch (true) do {
                case (_err != ""): {
                    ["[ALiVE Data] Restore: the backup file %1 was not used: %2", _file, _err] call ALiVE_fnc_dump;
                };
                case ((_lines param [0, ""]) != "ALIVE-SAVE-BACKUP 1" || {_for == ""}): {
                    ["[ALiVE Data] Restore: the backup file %1 was not used: it is not a War Room save backup (first line %2)", _file, str ((_lines param [0, ""]) select [0, 60])] call ALiVE_fnc_dump;
                };
                case (_for != _mission): {
                    ["[ALiVE Data] Restore: the backup file %1 was left as it is: it is for %2, and this mission is %3", _file, str _for, str _mission] call ALiVE_fnc_dump;
                };
                default {
                    // Read name by name: the whole file joined into one text failed over 10,000,000 letters, the most the game
                    // holds, so only one name's text has to fit. _buf holds what is read and not yet used
                    private _crlf = _edited && {("ALIVE-SAVE-BACKUP 1" + toString [13, 10]) in ([_head0, 0, 24] call _fnc_cut)};
                    private _err2 = "";
                    private _buf = "";
                    private _hold = "";
                    private _first = true;
                    private _eof = false;
                    private _total = -1;
                    // the place in the file as millions and the rest: one number is exact only up to 16,777,216
                    private _hi = 0;
                    private _lo = 0;
                    private _fnc_next = {
                        private _read = _hi * 1e6 + _lo;
                        if (_total >= 0 && {_total < 16777216} && {_read >= _total}) exitWith { _eof = true; "" };
                        private _place = if (_hi > 0) then { (str _hi) + (((1e6 + _lo) toFixed 0) select [1]) } else { _lo toFixed 0 };
                        private _r = "alive_wr" callExtension ["restoreRead", [_file, _place, 8000]];
                        private _p = if ((_r param [2, 1]) == 0 && {((_r param [0, ""]) select [0, 1]) == "["}) then { parseSimpleArray (_r select 0) } else { [] };
                        if (count _p < 3 || {(_p select 1) <= 0}) exitWith {
                            // (past 16,777,216 the total is rounded, so the end can be a few letters off)
                            if (_total >= 0 && {_read >= _total - 4}) then { _eof = true } else {
                                _err2 = format ["the War Room mod could not read it at letter %1 (%2)", _place, (_r param [0, ""]) select [0, 200]];
                            };
                            ""
                        };
                        _lo = _lo + (_p select 1);
                        while { _lo >= 1e6 } do { _lo = _lo - 1e6; _hi = _hi + 1 };
                        _total = _p select 2;
                        private _s = _p select 0;
                        if (_first) then { _first = false; if (([_s, 0, 1] call _fnc_cut) == toString [65279]) then { _s = [_s, 1, 1e6] call _fnc_cut } };
                        if (_crlf) then {
                            // a CR at the end of a piece can belong to an LF at the start of the next
                            _s = _hold + _s;
                            _hold = "";
                            private _n = _s call _fnc_len;
                            if (([_s, _n - 1, 1] call _fnc_cut) == toString [13]) then { _hold = toString [13]; _s = [_s, 0, _n - 1] call _fnc_cut };
                            _s = _s regexReplace ["\r\n", toString [10]];
                        };
                        _s
                    };
                    // reads on until _buf holds at least this many letters, or the file ends
                    private _fnc_fill = {
                        private _need = _this;
                        private _have = _buf call _fnc_len;
                        if (_have >= _need) exitWith {};
                        private _got = [_buf];
                        while { _have < _need && {!_eof} && {_err2 == ""} } do {
                            private _s = [] call _fnc_next;
                            _got pushBack _s;
                            _have = _have + (_s call _fnc_len);
                        };
                        _buf = _got joinString "";
                        if (isNil "_buf") then { _buf = ""; _err2 = "a part of it is longer than the game can hold in one text (10 million letters)" };
                    };
                    if (_edited) then {
                        ["[ALiVE Data] Restore: the backup file %1 was changed by an editor (Windows line endings or a byte-order mark), so it was read with those taken out. Next time copy the downloaded file into the restore folder without opening it", _file] call ALiVE_fnc_dump;
                    };
                    // each name and its store, read as data only (nothing in the file is run); one fault and nothing is written
                    private _stores = [];
                    private _cleaned = [];
                    private _why = _err2;
                    if (_why == "") then {
                        // the next line, or nil with no line break before the end (or within 100,000 letters: no line of a backup
                        // is that long)
                        private _line = {
                            private _e = -1;
                            while { _e = [_buf, _nl, 0] call _fnc_find; _e < 0 && {!_eof} && {_err2 == ""} && {(_buf call _fnc_len) < 100000} } do {
                                ((_buf call _fnc_len) + 1) call _fnc_fill;
                            };
                            if (_e < 0) exitWith { nil };
                            private _l = [_buf, 0, _e] call _fnc_cut;
                            _buf = [_buf, _e + 1, _buf call _fnc_len] call _fnc_cut;
                            _l
                        };
                        // past the two header lines
                        call _line;
                        call _line;
                        private _done = false;
                        while { !_done && {_why == ""} } do {
                            private _l = call _line;
                            switch (true) do {
                                case (isNil "_l"): { _why = if (_err2 != "") then { _err2 } else { "it ends without its END line" } };
                                case (_l == "END"): { _done = true };
                                case (([_l, "NAME ", 0] call _fnc_find) != 0): { _why = format ["a line reads %1 where a NAME was expected", str ([_l, 0, 60] call _fnc_cut)] };
                                default {
                                    private _name = [_l, 5, 1e6] call _fnc_cut;
                                    private _len = call _line;
                                    if (isNil "_len" || {([_len, "LENGTH ", 0] call _fnc_find) != 0}) exitWith { _why = format ["%1 has no LENGTH line", _name] };
                                    private _n = parseNumber ([_len, 7, 99] call _fnc_cut);
                                    if (_n > 9999990) exitWith { _why = format ["%1 is %2 letters long, and the game can't hold more than 10 million in one text", _name, _n toFixed 0] };
                                    _n call _fnc_fill;
                                    if (_err2 != "") exitWith { _why = _err2 };
                                    private _left = _buf call _fnc_len;
                                    if (_n <= 0 || {_n > _left}) exitWith { _why = format ["%1 is cut short (%2 letters said, %3 left)", _name, _n toFixed 0, _left toFixed 0] };
                                    private _text = [_buf, 0, _n] call _fnc_cut;
                                    _buf = [_buf, _n + 1, _left] call _fnc_cut;
                                    // the line break after the text, when it was not read yet
                                    if (_n == _left) then { 1 call _fnc_fill; _buf = [_buf, 1, _buf call _fnc_len] call _fnc_cut };
                                    // most names hold a store; a few hold plain text or a number, so the text is read as the
                                    // one item of an array, and anything that does not read back as exactly one item is a fault
                                    private _v = if (_text call _fnc_odd) then { nil } else { [_text] call _fnc_readBack };
                                    if (isNil "_v") then {
                                        private _clean = _text call _fnc_readable;
                                        // nothing to clean up means the odd word was inside quotes, a player called
                                        // "[ABC]Smith" say, and the text is read as it is: it was given up on, and the
                                        // whole backup with it
                                        _v = [_clean] call _fnc_readBack;
                                        if (!isNil "_v" && {!(_clean isEqualTo _text)}) then { _cleaned pushBack _name };
                                    };
                                    if (isNil "_v") exitWith { _why = format ["%1 does not read back", _name] };
                                    if (([_text, "#ALIVE_SIDE#", 0] call _fnc_find) > -1 || {_name in _cleaned}) then { _v = _v call _fnc_sides };
                                    _stores pushBack [_name, _v];
                                };
                            };
                        };
                        if (_why == "" && {_stores isEqualTo []}) then { _why = "it holds no saves" };
                    };
                    if (_why != "") exitWith {
                        ["[ALiVE Data] Restore: the backup file %1 for this mission was not used, and nothing was written from it: %2", _file, _why] call ALiVE_fnc_dump;
                    };
                    // names saved in this mission's own file but not in the backup are left as they are (most often a part that
                    // only started saving after the backup was taken); the RPT names them so the operator can see
                    private _inBackup = _stores apply { toLower (_x select 0) };
                    private _leftAlone = ((allVariables missionProfileNamespace) select { (count _x > 8) && {(_x select [count _x - 8]) == "|written"} })
                        apply { _x select [0, count _x - 8] } select { !(_x in _inBackup) };
                    if (_leftAlone isNotEqualTo []) then {
                        ["[ALiVE Data] Restore: %1 saved name(s) in this mission's own save file are not in the backup and were left as they are: %2", count _leftAlone, _leftAlone joinString ", "] call ALiVE_fnc_dump;
                    };
                    if (_cleaned isNotEqualTo []) then {
                        ["[ALiVE Data] Restore: %1 part(s) of the backup held groups, objects or sides written the old way, read as empty (a side as the side): %2", count _cleaned, _cleaned joinString ", "] call ALiVE_fnc_dump;
                    };
                    { ["set", _x select 0, _x select 1] call ALiVE_fnc_storeFile } forEach _stores;
                    // these are read from memory this session, not from the file, so nothing is cleared until the next one
                    ALiVE_storeFile_notOwn = true;
                    ["flush"] call ALiVE_fnc_storeFile;
                    private _used = "alive_wr" callExtension ["restoreUsed", [_file]];
                    ["[ALiVE Data] Restore: the save was put back from the War Room backup file %1 (%2): %3 name(s), %4 letters; %5. The file was %6",
                        _file, (_lines param [1, ""]) select [0, 200], count _stores, (_hi * 1e6 + _lo) toFixed 0, (_stores apply { _x select 0 }) joinString ", ",
                        if ((_used param [0, ""]) == "0") then { "marked used, so it is not put back again" } else { format ["NOT marked used (%1): take it out of the restore folder, or it goes in again at the next start", (_used param [0, ""]) select [0, 200]] }] call ALiVE_fnc_dump;
                };
            };
        } forEach _files;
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
            // Marked as a copy only when the mission's own file takes it too, and this session didn't have to load it from
            // the shared file: then the own file has not been shown to read back. If the write fails, "flush" takes the mark off
            private _spare = _useMission && {!(_key in (missionNamespace getVariable ["ALiVE_storeFile_fromShared", createHashMap]))};
            profileNamespace setVariable [COPY(_key), [nil, true] select _spare];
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
    // so the copy goes once it is done: a few seconds after an autosave, a minute and a half after any other write (five minutes at most while they go on),
    // and straight away at the end of a server save and exit (fnc_buttonAbort). Nothing here waits: the extension
    // queues each record on disk and delivers it in the background.
    case "warRoomBackup": {
        // The last copy, at a server save and exit: one still being written in the background would be cut off when
        // the mission ends, so it is stopped and this one sends the whole save.
        if (_key == "final" && {!isNil "ALiVE_storeFile_wrWaiter"} && {!scriptDone ALiVE_storeFile_wrWaiter} && {!isNil "ALiVE_storeFile_wrRunning"}) then {
            terminate ALiVE_storeFile_wrWaiter;
            ["busyEnd"] call ALiVE_fnc_storeFile;
            ALiVE_storeFile_wrRunning = nil;
            ALiVE_storeFile_wrDirty = true;
            ["[ALiVE Data] A War Room backup copy was still being written at the server save and exit, so the whole save is sent again now"] call ALiVE_fnc_dump;
        };
        if !(missionNamespace getVariable ["ALiVE_storeFile_wrDirty", false]) exitWith {};
        // Every name is copied here together, in one frame, and the text is written from these copies. It is written over
        // seconds on an idle server and minutes on a busy one (248 s was seen), and each name used to be read only
        // when its turn came: a save in between left the copy with the names before it from one save and the names after
        // from the next, offered by the War Room as one whole save. isNil runs its code in one go.
        private _stores = [];
        private _now = [];
        private _copyMs = diag_tickTime;
        private _written = missionNamespace getVariable ["ALiVE_storeFile_written", createHashMap];
        isNil {
            ALiVE_storeFile_wrDirty = false;
            ALiVE_storeFile_wrDue = nil;
            ALiVE_storeFile_wrSince = nil;
            _now = systemTimeUTC;
            {
                // From the file a load takes it from (see "get"), or as saved this session. The mission's own file used to win
                // whenever it held the name: after a session that could not write it, the newest save is in the shared file, and
                // until each part was saved again the copy went out with the older one.
                private _shared = profileNamespace getVariable _x;
                private _fromOwn = _useMission && {!isNil {missionProfileNamespace getVariable _x}}
                    && {(missionProfileNamespace getVariable [WIPED(_x), 0]) >= (profileNamespace getVariable [WIPE_COUNT, 0])}
                    && {
                        _x in _written || {
                            [missionProfileNamespace getVariable _x] call ALiVE_fnc_isHash && {
                                isNil "_shared" || {!([_shared] call ALiVE_fnc_isHash)}
                                || {!([profileNamespace getVariable [STAMP(_x), []], missionProfileNamespace getVariable [STAMP(_x), []]] call _fnc_later)}
                            }
                        }
                    };
                private _value = if (_fromOwn) then { missionProfileNamespace getVariable _x } else { profileNamespace getVariable _x };
                // (a plain text value needs no copy, and + would stop on it: only arrays are copied)
                if (!isNil "_value") then { _stores pushBack [_x, if (_value isEqualType []) then { +_value } else { _value }] };
            } forEach (keys (missionNamespace getVariable ["ALiVE_storeFile_wrAll", createHashMap]));
        };
        _copyMs = (diag_tickTime - _copyMs) * 1000;
        forceUnicode 1;
        // 150,000 characters of text a record: escaped for JSON it can double, and a character can take three bytes,
        // so a record stays under the War Room's 1 MB cap whatever the save holds
        private _chunk = 150000;
        private _t0 = diag_tickTime;
        private _esc = {
            // A backslash in the replacement is itself an escape (a replacement of \\ gives one backslash), so each
            // takes two: the copy went out with its quotes and backslashes bare, and the War Room turned every
            // record down as not JSON. Other control characters go as \u00XX, so the copy keeps every letter of the save.
            private _t = ((((_this regexReplace ["\\", "\\\\"]) regexReplace ['"', '\\"']) regexReplace ["\n", "\\n"]) regexReplace ["\r", "\\r"]) regexReplace ["\t", "\\t"];
            {
                private _c = toString [_x];
                if (_c in _t) then { _t = _t regexReplace [_c, "\\u00" + (["0", "1"] select (_x > 15)) + ("0123456789ABCDEF" select [_x % 16, 1])] };
            } forEach [1, 2, 3, 4, 5, 6, 7, 8, 11, 12, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31];
            _t
        };
        private _digits = {
            params ["_s"];
            (_s select [0, 6]) apply { [_x, 2] call CBA_fnc_formatNumber } joinString ""
        };
        ALiVE_storeFile_wrCount = (missionNamespace getVariable ["ALiVE_storeFile_wrCount", 0]) + 1;
        private _saveId = format ["%1-%2", [_now] call _digits, ALiVE_storeFile_wrCount];
        private _mission = (format ["%1.%2", missionName, worldName]) select [0, 120];
        // each name's text, split into chunks, then numbered 1 to the total across the save
        private _chunks = [];
        private _chars = 0;
        private _sizes = [];
        private _tooLongName = "";
        {
            _x params ["_name", "_value"];
            private _text = _value call _fnc_exactText;
            if (_textTooLong) exitWith { _tooLongName = _name };
            // a large save takes a while to write: the War Room mod keeps holding off meanwhile
            ["busyMore"] call ALiVE_fnc_storeFile;
            // forceUnicode holds only in the scope it is set in, so it is set again in each: without it count and
            // select work in bytes, and a cut could split a letter that takes two or three bytes
            forceUnicode 1;
            private _len = count _text;
            _chars = _chars + _len;
            _sizes pushBack [_len, _name];
            for "_p" from 0 to ((ceil (_len / _chunk) max 1) - 1) do { forceUnicode 1; _chunks pushBack [_name, _text select [_p * _chunk, _chunk]] };
        } forEach _stores;
        if (_tooLongName != "") exitWith {
            ["[ALiVE Data] The save is too big for a War Room backup copy: %1 alone is over 10 million characters, more than the game can hold in one text, so none was sent. The save on this server is not affected", _tooLongName] call ALiVE_fnc_dump;
        };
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
        // the engine cuts an RPT line at about 1,000 letters, so the largest names come first and the ids before them
        _sizes sort false;
        ["[ALiVE Data] Backup copy of the save sent to the War Room (save %1): %2 name(s), %3 of %4 part(s) queued, %5 characters, in %6 ms (the save itself copied in %10 ms)%7. Record ids: %9. Characters by name, largest first: %8", _saveId,
            count _sizes, _records, _parts, _chars toFixed 0,
            round ((diag_tickTime - _t0) * 1000), ["", format ["; the extension turned some down: %1", _failed]] select (_failed != ""),
            (_sizes apply { format ["%1 %2", _x select 1, (_x select 0) toFixed 0] }) joinString ", ",
            if (count _ids > 2) then { format ["%1 to %2", _ids select 0, _ids select (count _ids - 1)] } else { _ids joinString ", " }, _copyMs toFixed 1] call ALiVE_fnc_dump;
    };

    case "delete": {
        profileNamespace setVariable [COPY(_key), nil];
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
                        profileNamespace setVariable [COPY(_x), nil];
                        ALiVE_storeFile_dirtyShared = true;
                        ["[ALiVE Data] Saved data %1 has loaded back from the mission's own save file, so it is now kept there only", _x] call ALiVE_fnc_dump;
                    };
                } forEach _loaded;
                missionNamespace setVariable ["ALiVE_storeFile_loaded", createHashMap];
                // Once a session, with ALiVE_storeClearOldCopies on, the shared file lets go of the old copies other missions left
                // in it (#1193): a mission that is not run again, such as an older version of this one, never loads them
                // back, so they stay. Off by default, because this can only guess that the other mission's own file is
                // still there and can be read: where it is not (a server whose files do not come back, or a shared file moved to a
                // new server by itself) the copy is that campaign's only save. Even when on, nothing goes unless every
                // save this mission loaded came back from its own file, and then only copies marked as written to their
                // own file too, not written for 14 days, a store with all its parts or not at all.
                // The War Room asks for a clearing in another way, with the setting left alone: it checks that each old copy has a
                // backup, then sets ALiVE_storeFile_clearOnly to the ones it checked, [names, written times] as read from
                // ALiVE_storeFile_oldCopyNames and oldCopyTimes. That list is used once, at the first write where the rules
                // above are met, and only a copy on it, not written since, may go. No list, no clearing (unless the setting is on).
                private _hasOnly = !isNil "ALiVE_storeFile_clearOnly";
                if ((_hasOnly || {isNil "ALiVE_storeFile_pruned" && {(missionNamespace getVariable ["ALiVE_storeClearOldCopies", false]) isEqualTo true}})
                    && {missionNamespace getVariable ["ALiVE_storeFile_readOwn", false]} && {!(missionNamespace getVariable ["ALiVE_storeFile_notOwn", false])}) then {
                    private _world = toLower worldName;
                    private _mine = [toLower ([missionName, "%20", "-"] call CBA_fnc_replace), toLower missionName] apply { [_x + ":" + _world, _x + "_" + _world] };
                    // this mission's own names (the mission's name, then its map)
                    private _fnc_isMine = { private _low = toLower _this; (_mine findIf { (_low find (_x select 0)) > -1 || {(_low find (_x select 1)) > -1} }) > -1 };
                    private _told = missionNamespace getVariable ["ALiVE_storeFile_told", createHashMap];
                    private _written = missionNamespace getVariable ["ALiVE_storeFile_written", createHashMap];
                    private _names = profileNamespace getVariable [QMOD(SAVEDMISSIONS), []];
                    if !(_names isEqualType []) then { _names = [] };
                    // one small part read back says little: every save of this mission's has to have come back from its own
                    // file first, and until then this waits for a later write
                    private _proven = missionNamespace getVariable ["ALiVE_storeFile_proven", createHashMap];
                    private _waitsFor = _names findIf { _x isEqualType "" && {_x call _fnc_isMine} && {!((toLower _x) in _proven)} };
                    if (_waitsFor > -1) exitWith {
                        if (isNil "ALiVE_storeFile_toldWaits") then {
                            ALiVE_storeFile_toldWaits = true;
                            ["[ALiVE Data] Old copies of other missions' saves are not cleared yet: %1 has not loaded from this mission's own save file this session", _names select _waitsFor] call ALiVE_fnc_dump;
                        };
                    };
                    ALiVE_storeFile_pruned = true;
                    // a written time as a count of days, right to about a day
                    private _fnc_days = { ((_this select 0) - 2020) * 365.25 + 365 * dateToNumber [_this select 0, _this select 1, _this select 2, 0, 0] };
                    private _today = systemTimeUTC call _fnc_days;
                    private _approved = createHashMap;
                    if (_hasOnly) then {
                        private _only = ALiVE_storeFile_clearOnly;
                        ALiVE_storeFile_clearOnly = nil;
                        if (_only isEqualType [] && {count _only == 2} && {(_only select 0) isEqualType []} && {(_only select 1) isEqualType []} && {count (_only select 0) == count (_only select 1)}) then {
                            {
                                private _at = (_only select 1) select _forEachIndex;
                                if (!isNil "_x" && {!isNil "_at"} && {_x isEqualType ""}) then { _approved set [toLower _x, _at] };
                            } forEach (_only select 0);
                        } else {
                            ["[ALiVE Data] The War Room's list of old copies to clear can't be read, so none was cleared"] call ALiVE_fnc_dump;
                        };
                    };
                    private _gone = [];
                    {
                        private _n = _x;
                        if (_n isEqualType "" && {!(_n in _told)} && {!(_n in _written)}) then {
                            if !(_n call _fnc_isMine) then {
                                // with the parts of a store too big for one name (_1, _2 and on, ALiVE_fnc_storeKeysOwned)
                                private _parts = [];
                                private _name = _n;
                                while { !isNil {profileNamespace getVariable _name} } do {
                                    _parts pushBack _name;
                                    _name = format ["%1_%2", _n, count _parts];
                                };
                                private _keep = _parts findIf {
                                    private _when = profileNamespace getVariable [STAMP(_x), []];
                                    !((profileNamespace getVariable [COPY(_x), false]) isEqualTo true) || {!(_when isEqualType [])} || {count _when != 7} || {(_today - (_when call _fnc_days)) < 15}
                                };
                                private _newest = [];
                                { private _when = profileNamespace getVariable [STAMP(_x), []]; if ([_when, _newest] call _fnc_later) then { _newest = _when } } forEach _parts;
                                if (_parts isNotEqualTo [] && {_keep < 0} && {!_hasOnly || {(_approved getOrDefault [toLower _n, []]) isEqualTo _newest}}) then {
                                    {
                                        profileNamespace setVariable [_x, nil];
                                        profileNamespace setVariable [STAMP(_x), nil];
                                        profileNamespace setVariable [COPY(_x), nil];
                                    } forEach _parts;
                                    _gone pushBack _n;
                                };
                            };
                        };
                    } forEach _names;
                    if (_gone isNotEqualTo []) then {
                        ALiVE_storeFile_dirtyShared = true;
                        // counted again below
                        ALiVE_storeFile_oldCopies = nil;
                        ["[ALiVE Data] The shared profile file let go of %1 old copy(s) of other missions' saves, each last written over 14 days ago and to its own mission's save file too: %2", count _gone, _gone joinString ", "] call ALiVE_fnc_dump;
                    };
                };
            } else {
                // not written: everything put in it this session goes to the shared file instead
                missionProfileNamespace setVariable [VERIFIED, _verified];
                {
                    profileNamespace setVariable [_x, missionProfileNamespace getVariable _x];
                    profileNamespace setVariable [STAMP(_x), missionProfileNamespace getVariable STAMP(_x)];
                    // the shared file holds its only save now
                    profileNamespace setVariable [COPY(_x), nil];
                } forEach (keys (missionNamespace getVariable ["ALiVE_storeFile_written", createHashMap]));
                ALiVE_storeFile_dirtyShared = true;
                if (isNil "ALiVE_storeFile_toldFailed") then {
                    ALiVE_storeFile_toldFailed = true;
                    ["[ALiVE Data] The mission's own save file could not be written (isMissionProfileNamespaceLoaded %1), so saves go to the shared profile file", isMissionProfileNamespaceLoaded] call ALiVE_fnc_dump;
                };
            };
        };
        // Once a session, with the clearing of old copies off, how many there are (Jman, 22 Dec). Always in English and with
        // the same "[ALiVE Data] [Old saves]", so a server owner can search for it or filter it out. Not said where this
        // mission's own file could not be written or a save didn't come back from it: clearing is no advice for that server.
        // No size is given: measuring one would
        // mean writing whole stores out as text here. The War Room mod reads the count and names from the server, in release
        // builds too, so they are kept with the line hidden as well: ALiVE_storeFile_oldCopies is nil until this has
        // looked, with the setting on, and where saves don't use the mission's own file; else the count, after a War Room
        // clearing (ALiVE_storeFile_clearOnly, above) the count of what is left.
        // ALiVE_storeFile_oldCopyNames has the save names, all of them, and ALiVE_storeFile_oldCopyTimes when
        // each was written, in the same order (systemTimeUTC, the newest of its parts): the War Room checks each has a
        // backup at least that new before clearing.
        private _clearing = (missionNamespace getVariable ["ALiVE_storeClearOldCopies", false]) isEqualTo true;
        private _count = _useMission && {!_clearing};
        if (!_count) then { ALiVE_storeFile_oldCopies = nil; ALiVE_storeFile_oldCopyNames = nil; ALiVE_storeFile_oldCopyTimes = nil };
        if (_count && {isNil "ALiVE_storeFile_oldCopies"}) then {
            private _world = toLower worldName;
            private _mine = [toLower ([missionName, "%20", "-"] call CBA_fnc_replace), toLower missionName] apply { [_x + ":" + _world, _x + "_" + _world] };
            private _fnc_days = { ((_this select 0) - 2020) * 365.25 + 365 * dateToNumber [_this select 0, _this select 1, _this select 2, 0, 0] };
            private _today = systemTimeUTC call _fnc_days;
            private _names = profileNamespace getVariable [QMOD(SAVEDMISSIONS), []];
            if !(_names isEqualType []) then { _names = [] };
            // the same test as the clearing above: another mission's, and each of its parts (_1, _2 and on) marked and old
            private _times = [];
            // (a function of its own: exitWith straight inside select ends the whole select, not one name)
            private _fnc_isOld = {
                private _n = _this;
                if !(_n isEqualType "") exitWith { false };
                private _low = toLower _n;
                if ((_mine findIf { (_low find (_x select 0)) > -1 || {(_low find (_x select 1)) > -1} }) > -1) exitWith { false };
                private _name = _n;
                private _part = 0;
                private _all = true;
                private _newest = [];
                while { _all && {!isNil {profileNamespace getVariable _name}} } do {
                    private _when = profileNamespace getVariable [STAMP(_name), []];
                    _all = (profileNamespace getVariable [COPY(_name), false]) isEqualTo true && {_when isEqualType []} && {count _when == 7} && {(_today - (_when call _fnc_days)) >= 15};
                    if (_all && {[_when, _newest] call _fnc_later}) then { _newest = _when };
                    _part = _part + 1;
                    _name = format ["%1_%2", _n, _part];
                };
                if (_all && {_part > 0}) then { _times pushBack +_newest };
                _all && {_part > 0}
            };
            private _old = _names select { _x call _fnc_isOld };
            ALiVE_storeFile_oldCopyTimes = _times;
            ALiVE_storeFile_oldCopyNames = _old;
            ALiVE_storeFile_oldCopies = count _old;
            if (_old isNotEqualTo [] && {isNil "ALiVE_storeFile_toldOld"} && {(missionNamespace getVariable ["ALiVE_storeOldCopiesNote", true]) isEqualTo true}
                && {isNil "ALiVE_storeFile_toldFailed"} && {!(missionNamespace getVariable ["ALiVE_storeFile_notOwn", false])}) then {
                ALiVE_storeFile_toldOld = true;
                ["[ALiVE Data] [Old saves] The shared profile file holds %1 old copy(s) of other missions' saves, last written over 14 days ago. They make the file bigger and slower to write. To have them cleared, back up the saves folder and turn on ALiVE_storeClearOldCopies, but only if every mission's campaign loads from its own .vars file on this server. To hide this line, turn off ALiVE_storeOldCopiesNote. Both are in the server's addon settings, ALiVE > Server", count _old] call ALiVE_fnc_dump;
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
            // five minutes after the first save not yet copied at the latest: each small save starts the wait again, and a
            // player FOB saves once a minute, so on a busy server the copy could be put off until the next autosave
            if (isNil "ALiVE_storeFile_wrSince") then { ALiVE_storeFile_wrSince = diag_tickTime };
            ALiVE_storeFile_wrDue = (diag_tickTime + ([90, 5] select ((missionNamespace getVariable ["ALiVE_storeFile_autoFlush", -1]) == diag_frameNo))) min (ALiVE_storeFile_wrSince + 300);
            if (isNil "ALiVE_storeFile_wrWaiter" || {scriptDone ALiVE_storeFile_wrWaiter}) then {
                ALiVE_storeFile_wrWaiter = [] spawn {
                    // A save written while a copy was going out gets a copy of its own when that one ends. It was only
                    // marked as due, with nothing to look at the mark until the save after it, so after a crash the
                    // newest copy at the War Room could be one save old.
                    private _more = true;
                    while { _more } do {
                        waitUntil { sleep 1; isNil "ALiVE_storeFile_wrDue" || {diag_tickTime >= ALiVE_storeFile_wrDue} };
                        ["busyStart"] call ALiVE_fnc_storeFile;
                        // marks a copy under way, so a server save and exit knows to take it over ("final")
                        ALiVE_storeFile_wrRunning = true;
                        ["warRoomBackup"] call ALiVE_fnc_storeFile;
                        ALiVE_storeFile_wrRunning = nil;
                        ["busyEnd"] call ALiVE_fnc_storeFile;
                        // asked and given up in one go, so a save written just as this ends starts a new one
                        isNil {
                            _more = (missionNamespace getVariable ["ALiVE_storeFile_wrDirty", false]) && {!isNil "ALiVE_storeFile_wrDue"};
                            if (!_more) then { ALiVE_storeFile_wrWaiter = nil };
                        };
                    };
                };
            };
        };
        ["busyEnd"] call ALiVE_fnc_storeFile;
    };
};

if (isNil "_result") exitWith {};
_result
