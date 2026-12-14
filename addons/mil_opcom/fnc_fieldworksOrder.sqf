#include "\x\alive\addons\mil_opcom\script_component.hpp"
SCRIPT(fieldworksOrder);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_fieldworksOrder

Description:
Fieldworks for the War Room (#1264): dig a trench or a dug position for a side, fill one in, list what is dug, and say
what each costs. Server only, and refused when it arrives by remoteExec: the War Room's server mod calls it on the
server, after its own check of who may give the order and for which side, so nothing a player sends reaches it.
"load" and "save" are ALiVE's own, for the trenches of a side with no AI Commander.
A dig goes through the same ground rules as an AI Commander's (roads, buildings, water, slope, a player near) and is
paid from the side's force pool at the commander's Force Pool Cost per Trench. It is kept with that side's AI
Commander, so a saved mission digs it again on load; a player's or Zeus's trench for a side with no AI Commander is
kept in a record of Fieldworks' own (ALiVE_fieldworksKeepers) and saved with the mission just the same. The cut and the pieces follow over a few seconds in a server
job: the trench is in "list" from the next call. Every call that digs or fills is written to the server log with its
"by"; players never see it.

A server owner can turn it off with ALiVE_fieldworksWarRoom = false (missionNamespace), cap the War Room's trenches
per side with ALiVE_fieldworksSideCap (default 20) and limit the types with ALiVE_fieldworksTypes.

Parameters:
"dig", side, [x,y], dir, length, by, type, source, cost, player id
    side "WEST" / "EAST" / "GUER" / "INDEPENDENT" or a side; [x,y] the centre; dir the way it faces (deg); length
    10-60 m, for a trench only (the others are a fixed size); type "trench" (default), "foxhole", "pit2", "mgpit",
    "mortarpit" or "tank"; source "warroom" (default), or "player" / "zeus" from ALIVE_fnc_fieldworksRequest, which
    passes the Fieldworks module's cost and the player's ID      -> [true, text, trench id]
"fill", trench id, by    any trench, a commander's included            -> [true, text]
"list", side (optional)  -> [true, [[id, side, [[x,y],[x,y]], dir, length, source, by, serverTime dug, type], ...]]
                            source "warroom", "player", "zeus", "commander" or "marker"
"cost", side, type (optional)
    no type              -> [true, cost, pool left, [[type, cost], ...]] (the types this mission allows)
    a type               -> [true, cost, pool left] or [false, "badtype", allowed types]
A refusal is [false, reason, detail]: refused, badargs, disabled, sidecap, nopool ([cost, pool]), veto (the reason),
gone, busy, badtype.

A trench id is text of letters, digits, "-" and "_", at most 40 characters.

Author:
Jman
---------------------------------------------------------------------------- */

params [["_op", "", [""]]];

// ALIVE_fnc_fieldworksRequest, the players' and Zeus's way in, arrives by remoteExec itself: it checks who is asking
// and marks its own call with a local variable, which nothing sent over the network can carry
if (!isServer || {isRemoteExecuted && {isNil "_fieldworksTrusted"}}) exitWith { [false, "refused", ""] };
if (isNil "ALiVE_fnc_OPCOMtrenches") exitWith { [false, "disabled", ""] };

// "WEST" / "EAST" / "GUER", or "" for anything else
private _fnc_side = {
    params ["_s"];
    if (_s isEqualType west) exitWith { ["", "WEST", "EAST", "GUER"] select (([west, east, resistance] find _s) + 1) };
    if !(_s isEqualType "") exitWith { "" };
    _s = toUpper _s;
    if (_s in ["INDEPENDENT", "RESISTANCE", "GUER"]) exitWith { "GUER" };
    if (_s in ["WEST", "EAST"]) exitWith { _s };
    ""
};
// the side's AI Commander that keeps its trenches: one that fights conventionally first
private _fnc_cmd = {
    params ["_st"];
    private _all = (missionNamespace getVariable ["OPCOM_INSTANCES", []]) select { ([_x, "side", ""] call ALiVE_fnc_HashGet) == _st };
    private _conv = _all select { ([_x, "controltype", ""] call ALiVE_fnc_HashGet) != "asymmetric" };
    (_conv + _all) param [0, []]
};
// where a player's or Zeus's trench is kept when the side has no AI Commander (#1273): a record per side with the parts
// of a commander the trench code reads. Kept apart from OPCOM_INSTANCES, so nothing takes it for a commander
private _fnc_keeper = {
    params ["_st"];
    if (isNil "ALiVE_fieldworksKeepers") then { ALiVE_fieldworksKeepers = [] };
    private _i = ALiVE_fieldworksKeepers findIf { ([_x, "side", ""] call ALiVE_fnc_HashGet) == _st };
    if (_i >= 0) exitWith { ALiVE_fieldworksKeepers select _i };
    private _k = [[["side", _st], ["factions", []], ["trenches", []], ["trenchesSaved", []]]] call ALiVE_fnc_hashCreate;
    ALiVE_fieldworksKeepers pushBack _k;
    _k
};
// mission saves are on: the same test the AI Commanders make
private _fnc_saves = { !isNil "ALIVE_sys_data" && {!isNil "ALIVE_sys_data_DISABLED"} && {!ALIVE_sys_data_DISABLED} };
private _fnc_store = {
    if (isNil QGVAR(DATAHANDLER)) then {
        GVAR(DATAHANDLER) = [nil, "create"] call ALIVE_fnc_Data;
        [GVAR(DATAHANDLER), "storeType", true] call ALIVE_fnc_Data;
    };
    GVAR(DATAHANDLER)
};
private _fnc_on = { missionNamespace getVariable ["ALiVE_fieldworksWarRoom", true] isEqualTo true };
private _fnc_types = {
    private _all = ["trench"] + (keys ([[], "workTypes"] call ALiVE_fnc_OPCOMtrenches));
    private _only = missionNamespace getVariable ["ALiVE_fieldworksTypes", []];
    if (_only isEqualType [] && {_only isNotEqualTo []}) then { _all = _all select { _x in _only } };
    _all
};
private _fnc_cost = { params ["_h"]; private _c = [_h, "trenchCost", 1] call ALiVE_fnc_HashGet; if (_c isEqualType "") then { _c = parseNumber _c }; if !(_c isEqualType 0) then { _c = 1 }; round (_c max 0) };
private _fnc_faction = {
    params ["_h"];
    private _f = ([_h, "factions", []] call ALiVE_fnc_HashGet) param [0, ""];
    if (_f isEqualType []) then { _f = _f param [0, ""] };
    _f
};
// the side's force pool, -1 when it has none
private _fnc_pool = {
    params ["_faction"];
    if (isNil "ALIVE_globalForcePool") exitWith { -1 };
    private _p = [ALIVE_globalForcePool, _faction, -1] call ALIVE_fnc_hashGet;
    if (_p isEqualType "") then { _p = parseNumber _p };
    if !(_p isEqualType 0) exitWith { -1 };
    _p
};
// a trench's id as the War Room takes it: letters, digits, "-" and "_", at most 40
private _fnc_id = {
    params ["_oid"];
    private _c = (toArray format ["%1", _oid]) apply { [95, _x] select ((_x >= 48 && _x <= 57) || {_x >= 65 && _x <= 90} || {_x >= 97 && _x <= 122} || {_x in [45, 95]}) };
    (toString _c) select [0, 40]
};
// every trench: [record, side, source, the list it is kept in]
private _fnc_all = {
    private _out = [];
    {
        private _h = _x;
        private _st = [_h, "side", ""] call ALiVE_fnc_HashGet;
        private _l = [_h, "trenches", []] call ALiVE_fnc_HashGet;
        { private _k = _x getOrDefault ["kind", ""]; _out pushBack [_x, _st, ["commander", _k] select (_k in ["warroom", "player", "zeus"]), _l] } forEach _l;
    } forEach ((missionNamespace getVariable ["OPCOM_INSTANCES", []]) + (missionNamespace getVariable ["ALiVE_fieldworksKeepers", []]));
    private _m = missionNamespace getVariable ["ALiVE_OPCOM_trenchMarked", []];
    { _out pushBack [_x, "", "marker", _m] } forEach _m;
    _out
};
private _busy = missionNamespace getVariable ["ALiVE_fieldworksBusy", createHashMap];
missionNamespace setVariable ["ALiVE_fieldworksBusy", _busy];

switch (_op) do {

    case "list": {
        private _want = [_this param [1, ""]] call _fnc_side;
        private _rows = [];
        {
            _x params ["_r", "_st", "_src"];
            if (_want == "" || {_st == _want}) then {
                private _e = _r getOrDefault ["ends", [[0,0,0], [0,0,0]]];
                _rows pushBack [[_r getOrDefault ["oid", ""]] call _fnc_id, _st,
                    [[(_e select 0) select 0, (_e select 0) select 1], [(_e select 1) select 0, (_e select 1) select 1]],
                    _r getOrDefault ["dir", 0], _r getOrDefault ["length", (_e select 0) distance2D (_e select 1)], _src,
                    _r getOrDefault ["by", ""], _r getOrDefault ["dugAt", 0], _r getOrDefault ["type", "trench"]];
            };
        } forEach (call _fnc_all);
        [true, _rows]
    };

    case "cost": {
        private _st = [_this param [1, ""]] call _fnc_side;
        if (_st == "") exitWith { [false, "badargs", "side"] };
        if !(call _fnc_on) exitWith { [false, "disabled", ""] };
        private _h = [_st] call _fnc_cmd;
        if (_h isEqualTo []) exitWith { [false, "disabled", ""] };
        private _cost = [_h] call _fnc_cost;
        private _pool = [[_h] call _fnc_faction] call _fnc_pool;
        private _types = call _fnc_types;
        private _type = _this param [2, ""];
        if (_type isEqualType "" && {_type != ""}) exitWith {
            if !(_type in _types) exitWith { [false, "badtype", _types] };
            [true, _cost, _pool]
        };
        [true, _cost, _pool, _types apply { [_x, _cost] }]
    };

    case "dig": {
        _this params ["", ["_sideIn", ""], ["_pos", [], [[]]], ["_dir", 0, [0]], ["_len", 40, [0]], ["_by", "", [""]], ["_type", "trench", [""]],
            ["_kind", "warroom", [""]], ["_costIn", -1, [0]], ["_uid", "", [""]]];
        if !(_kind in ["warroom", "player", "zeus"]) exitWith { [false, "badargs", "source"] };
        if (_kind != "warroom" && {isNil "_fieldworksTrusted"}) exitWith { [false, "refused", ""] };
        private _st = [_sideIn] call _fnc_side;
        if (_st == "" || {count _pos < 2} || {!((_pos select 0) isEqualType 0)} || {!((_pos select 1) isEqualType 0)}) exitWith { [false, "badargs", ""] };
        if ((_pos select 0) < 0 || {(_pos select 1) < 0} || {(_pos select 0) > worldSize} || {(_pos select 1) > worldSize}) exitWith { [false, "badargs", "place"] };
        // the War Room's own switch, types and cap; players and Zeus have the Fieldworks module's, checked before this
        if (_kind == "warroom" && {!(call _fnc_on)}) exitWith { [false, "disabled", ""] };
        private _h = [_st] call _fnc_cmd;
        if (_h isEqualTo [] && {_kind != "warroom"}) then {
            _h = [_st] call _fnc_keeper;
            // paid from the digging player's own faction's force pool, when it has one
            private _who = allPlayers select { _uid != "" && {getPlayerUID _x == _uid} };
            if (_kind == "player" && {_who isNotEqualTo []}) then { [_h, "factions", [faction (_who select 0)]] call ALiVE_fnc_HashSet };
        };
        if (_h isEqualTo []) exitWith { [false, "disabled", "nocommander"] };
        private _types = call _fnc_types;
        if (_kind == "warroom" && {!(_type in _types)}) exitWith { [false, "badtype", _types] };
        if (_kind != "warroom" && {_type != "trench"}) exitWith { [false, "badtype", ["trench"]] };
        private _mine = (call _fnc_all) select { (_x select 1) == _st && {(_x select 2) == "warroom"} };
        if (_kind == "warroom" && {count _mine >= (missionNamespace getVariable ["ALiVE_fieldworksSideCap", 20])}) exitWith { [false, "sidecap", count _mine] };
        private _c = [_pos select 0, _pos select 1, 0];
        private _spot = format ["%1_%2", round ((_c select 0) / 50), round ((_c select 1) / 50)];
        if (_spot in _busy) exitWith { [false, "busy", ""] };
        _dir = ((_dir mod 360) + 360) mod 360;
        _len = (_len max 10) min 60;
        // an id no trench has, kept or saved
        private _used = (call _fnc_all) apply { (_x select 0) getOrDefault ["oid", ""] };
        { { _used pushBack (_x param [7, ""]) } forEach ([_x, "trenchesSaved", []] call ALiVE_fnc_HashGet) } forEach (missionNamespace getVariable ["ALiVE_fieldworksKeepers", []]);
        private _n = (missionNamespace getVariable ["ALiVE_fieldworksNext", 0]) + 1;
        private _pre = ["wr", "pl", "zs"] select (["warroom", "player", "zeus"] find _kind);
        private _oid = format ["%1-%2-%3", _pre, toLower _st, _n];
        while { _oid in _used } do { _n = _n + 1; _oid = format ["%1-%2-%3", _pre, toLower _st, _n] };
        missionNamespace setVariable ["ALiVE_fieldworksNext", _n];
        private _plan = if (_type == "trench") then {
            private _p = [[_c, _dir, _len, _oid, false, false, [[], []], "", _kind != "warroom", [[], allPlayers select { _uid != "" && {getPlayerUID _x == _uid} }] select (_kind == "player")], "plan"] call ALiVE_fnc_OPCOMtrenches;
            private _v = _p getOrDefault ["veto", ""];
            // the War Room picks its spot off the map with no height to go on: when that spot won't take the trench it
            // tries up to 24 more within 50 m, nearest first, keeping the facing. A player close by or a map the
            // terrain grid rules out won't change 50 m away, so those stand
            if (_kind == "warroom" && {_v != ""} && {(_v find "player") < 0} && {(_v find "terrain cell") < 0}) then {
                private _tries = [];
                { private _o = _x; { _tries pushBack [_o, _x] } forEach [0, 15, -15, 30, -30, 45, -45] } forEach [0, 10, -10, 20, -20, 35, -35];
                _tries = _tries select { !(_x isEqualTo [0, 0]) && {((_x select 0) ^ 2 + (_x select 1) ^ 2) <= 2500} };
                _tries = [_tries, [], { (_x select 0) ^ 2 + (_x select 1) ^ 2 }, "ASCEND"] call BIS_fnc_sortBy;
                _tries resize ((count _tries) min 24);
                {
                    _x params ["_out", "_side"];
                    private _q = (_c getPos [_out, _dir]) getPos [_side, _dir + 90];
                    private _t = [[[_q select 0, _q select 1, 0], _dir, _len, _oid, false, false, [[], []], "", false, []], "plan"] call ALiVE_fnc_OPCOMtrenches;
                    if ((_t getOrDefault ["veto", ""]) == "") exitWith { _p = _t };
                } forEach _tries;
                if ((_p getOrDefault ["veto", ""]) != "") then { _p set ["veto", format ["no spot within 50 m will take it (at the picked spot: %1)", _v]] };
            };
            _p
        } else {
            private _p = [[_c, _dir, _type, _oid, false, false, false], "planWork"] call ALiVE_fnc_OPCOMtrenches;
            // the War Room picks its spot off the map with no height to go on: when that spot won't take the pit it
            // may move up to 50 m to ground that will, as the AI Commander's do. A player or Zeus digs where they chose
            if (_kind == "warroom" && {(_p getOrDefault ["veto", ""]) != ""}) then {
                _p = [[_c, _dir, _type, _oid, false, false, true], "planWork"] call ALiVE_fnc_OPCOMtrenches;
            };
            _p
        };
        private _veto = _plan getOrDefault ["veto", "nothing worked out"];
        if (_veto != "") exitWith { [false, "veto", _veto] };
        // where it is really dug: a dug position the War Room asked for can have moved off the picked spot
        private _at = if (_type == "trench") then { (((_plan get "ends") select 0) vectorAdd ((_plan get "ends") select 1)) vectorMultiply 0.5 } else { _plan getOrDefault ["centre", _c] };
        private _faction = [_h] call _fnc_faction;
        private _cost = if (_costIn >= 0) then { round _costIn } else { [_h] call _fnc_cost };
        private _pool = [_faction] call _fnc_pool;
        if !([[_faction, _cost], "spendPool"] call ALiVE_fnc_OPCOMtrenches) exitWith { [false, "nopool", [_cost, _pool]] };
        _plan set ["cutGrass", [_h, "trenchFloorGrass", true] call ALiVE_fnc_HashGet];
        _plan set ["belt", [_h, "trenchBelt", 1] call ALiVE_fnc_HashGet];
        // in the commander's list now, so "list" and a save have it; the cut and the pieces fill it in shortly
        private _rec = createHashMapFromArray [["oid", _oid], ["ends", _plan get "ends"], ["dir", _dir], ["length", _plan getOrDefault ["length", _len]],
            ["belt", _plan get "belt"], ["cutGrass", _plan get "cutGrass"], ["kind", _kind], ["type", _type], ["by", _by], ["dugAt", round serverTime], ["uid", _uid],
            ["orig", []], ["keys", []], ["pieces", []], ["hidden", []], ["joints", [[], []]]];
        private _tl = [_h, "trenches", []] call ALiVE_fnc_HashGet;
        _tl pushBack _rec;
        [_h, "trenches", _tl] call ALiVE_fnc_HashSet;
        _busy set [_spot, _oid];
        _busy set [_oid, true];
        [_plan, _rec, _spot, _oid, _busy] spawn {
            params ["_plan", "_rec", "_spot", "_oid", "_busy"];
            private _built = [[_plan], "build"] call ALiVE_fnc_OPCOMtrenches;
            if (_built isEqualType createHashMap) then {
                { if !(_x in ["kind", "type", "by", "dugAt", "uid", "length"]) then { _rec set [_x, _y] } } forEach _built;
            };
            _busy deleteAt _spot;
            _busy deleteAt _oid;
        };
        ["Fieldworks: %1 dug for %2 at %3, facing %4, by %5%8 (id %6, %7 from the force pool)", _type, _st, mapGridPosition _at, round _dir, _by, _oid, _cost, [[" (War Room)", ""] select ((_by find "War Room") == 0), format [" (player %1)", _uid], " (Zeus)"] select (["warroom", "player", "zeus"] find _kind)] call ALiVE_fnc_dump;
        [true, format ["%1 dug at grid %2", _type, mapGridPosition _at], _oid]
    };

    case "fill": {
        _this params ["", ["_id", "", [""]], ["_by", "", [""]]];
        if (_id == "") exitWith { [false, "badargs", ""] };
        private _hit = (call _fnc_all) select { ([(_x select 0) getOrDefault ["oid", ""]] call _fnc_id) == _id };
        if (_hit isEqualTo []) exitWith { [false, "gone", _id] };
        (_hit select 0) params ["_r", "_st", "_src", "_list"];
        if ((_r getOrDefault ["oid", ""]) in _busy) exitWith { [false, "busy", ""] };
        // out of the list in place (the commander's loop holds the same list), then the ground put back
        private _i = _list find _r;
        if (_i < 0) exitWith { [false, "gone", _id] };
        _list deleteAt _i;
        private _oid = _r getOrDefault ["oid", ""];
        _busy set [_oid, true];
        [_r, _oid, _busy] spawn {
            params ["_r", "_oid", "_busy"];
            [[_r], "restore"] call ALiVE_fnc_OPCOMtrenches;
            _busy deleteAt _oid;
        };
        private _e = _r getOrDefault ["ends", [[0,0,0], [0,0,0]]];
        private _at = mapGridPosition (((_e select 0) vectorAdd (_e select 1)) vectorMultiply 0.5);
        private _what = _r getOrDefault ["type", "trench"];
        ["Fieldworks: %1 %5 %2 at %3 filled in by %4", [_st, "marker"] select (_st == ""), _oid, _at, _by, _what] call ALiVE_fnc_dump;
        [true, format ["%1 at grid %2 filled in", _what, _at]]
    };

    // the trenches of sides with no AI Commander, written with the mission's other data (#1273): one record for all sides,
    // each row as a commander saves its own, with the side first. Written every save, so one filled in isn't brought back
    case "save": {
        if (isNil "_fieldworksTrusted") exitWith { [false, "refused", ""] };
        if !(call _fnc_saves) exitWith { [false, "disabled", "no mission saves"] };
        private _rows = [];
        {
            private _st = [_x, "side", ""] call ALiVE_fnc_HashGet;
            {
                private _e = _x getOrDefault ["ends", [[0,0,0], [0,0,0]]];
                _rows pushBack [_st, [_e select 0, _e select 1, _x getOrDefault ["dir", 0], _x getOrDefault ["length", (_e select 0) distance2D (_e select 1)],
                    _x getOrDefault ["belt", 1], _x getOrDefault ["cutGrass", true], _x getOrDefault ["kind", "player"], _x getOrDefault ["oid", ""], _x getOrDefault ["joints", [[], []]],
                    _x getOrDefault ["type", "trench"], _x getOrDefault ["by", ""], _x getOrDefault ["dugAt", 0], _x getOrDefault ["uid", ""]]];
            } forEach ([_x, "trenches", []] call ALiVE_fnc_HashGet);
            // loaded and not dug again yet
            { _rows pushBack [_st, _x] } forEach ([_x, "trenchesSaved", []] call ALiVE_fnc_HashGet);
        } forEach (missionNamespace getVariable ["ALiVE_fieldworksKeepers", []]);
        private _store = call _fnc_store;
        private _key = (["-FIELDWORKS"] call ALiVE_fnc_storeKeys) select 0;
        private _prev = [_store, "read", ["mil_opcom", [], _key]] call ALIVE_fnc_Data;
        // nothing to keep and nothing kept before
        private _perm = missionNamespace getVariable ["ALiVE_fieldworksPerm", []];
        if (_rows isEqualTo [] && {_perm isEqualTo []} && {!(_prev isEqualType [])}) exitWith { [true, 0] };
        private _data = [[["data", _rows], ["fwPerm", _perm]]] call CBA_fnc_hashCreate;
        if (_prev isEqualType []) then {
            private _rev = [_prev, "_rev"] call CBA_fnc_hashGet;
            if (!isNil "_rev") then { [_data, "_rev", _rev] call CBA_fnc_hashSet };
        };
        [_store, "write", ["mil_opcom", _data, false, _key]] call ALIVE_fnc_Data;
        ["Fieldworks: %1 trench(es) of sides with no AI Commander saved", count _rows] call ALiVE_fnc_dump;
        [true, count _rows]
    };

    // scheduled: digs a saved mission's trenches again, as a commander does its own
    case "load": {
        if (isNil "_fieldworksTrusted") exitWith { [false, "refused", ""] };
        if !(call _fnc_saves) exitWith { [false, "disabled", "no mission saves"] };
        private _store = call _fnc_store;
        private _res = [_store, "read", ["mil_opcom", [], (["-FIELDWORKS"] call ALiVE_fnc_storeKeys) select 0]] call ALIVE_fnc_Data;
        if !(_res isEqualType []) exitWith { [true, 0] };
        // Fieldworks Permissions as an admin left them, for a mission with no commander to keep them
        private _perm = [_res, "fwPerm"] call CBA_fnc_hashGet;
        if (isNil "ALiVE_fieldworksPerm" && {!isNil "_perm"} && {_perm isEqualTypeArray [[], []]}
            && {(_perm select 0) isEqualTypeArray ["", ""]} && {(_perm select 1) isEqualTypeArray ["", ""]}) then {
            ALiVE_fieldworksPerm = _perm;
            publicVariable "ALiVE_fieldworksPerm";
        };
        private _rows = [_res, "data"] call CBA_fnc_hashGet;
        if (isNil "_rows" || {!(_rows isEqualType [])}) exitWith { [true, 0] };
        // all in their records first, so a save that comes before they are dug keeps them
        { ([[_x select 0] call _fnc_keeper, "trenchesSaved", []] call ALiVE_fnc_HashGet) pushBack (_x select 1) } forEach _rows;
        {
            private _k = _x;
            private _left = [_k, "trenchesSaved", []] call ALiVE_fnc_HashGet;
            while { _left isNotEqualTo [] } do {
                (_left select 0) params [["_e0", [0,0,0]], ["_e1", [0,0,0]], ["_dir", 0], ["_len", 30], ["_sb", 1], ["_sg", true], ["_kind", "player"], ["_oid", ""], ["_joints", [[], []]], ["_type", "trench"], ["_by", ""], ["_at", 0], ["_uid", ""]];
                private _c = (_e0 vectorAdd _e1) vectorMultiply 0.5;
                private _plan = if (_type == "trench") then {
                    [[_c, _dir, _len, _oid, true, false, _joints, ""], "plan"] call ALiVE_fnc_OPCOMtrenches
                } else {
                    [[_c, _dir, _type, _oid, true, false, false], "planWork"] call ALiVE_fnc_OPCOMtrenches
                };
                private _veto = _plan getOrDefault ["veto", "nothing worked out"];
                // ground that can't take it now (another mod's terrain, a changed map): it still counts
                private _rec = createHashMapFromArray [["oid", _oid], ["ends", [_e0, _e1]], ["belt", _sb], ["cutGrass", _sg], ["orig", []], ["keys", []], ["pieces", []], ["hidden", []], ["joints", _joints]];
                if (_veto == "") then {
                    _plan set ["cutGrass", _sg];
                    _plan set ["belt", _sb];
                    private _built = [[_plan], "build"] call ALiVE_fnc_OPCOMtrenches;
                    if (_built isEqualType createHashMap) then { _rec = _built };
                };
                { _rec set _x } forEach [["kind", _kind], ["type", _type], ["by", _by], ["dugAt", _at], ["uid", _uid], ["length", _len], ["dir", _dir]];
                // both at once, so a save in between can't write it twice
                isNil { ([_k, "trenches", []] call ALiVE_fnc_HashGet) pushBack _rec; _left deleteAt 0 };
                ["Fieldworks: saved trench of %1 at %2 %3", [_k, "side", ""] call ALiVE_fnc_HashGet, mapGridPosition _c, ["not dug again: " + _veto, "dug again"] select (_veto == "")] call ALiVE_fnc_dump;
            };
        } forEach ALiVE_fieldworksKeepers;
        [true, count _rows]
    };

    default { [false, "badargs", _op] };
};
