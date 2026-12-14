#include "\x\alive\addons\mil_opcom\script_component.hpp"
SCRIPT(fieldworksRequest);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_fieldworksRequest

Description:
The only way a player's machine asks the server to dig or fill in a trench (#1264), with the ALiVE Fieldworks
module placed. It finds who is asking from the connection (remoteExecutedOwner), never from the request: the side
is always the caller's own, the length and the price are the module's, and every rule is checked here, on the
server. With no Fieldworks module in the mission it refuses everything.

A dig is two requests: "start", when the player has picked the spot, and "finish" once Dig Time has passed. The
server keeps when and where it started and digs only when the time has really passed and the player is still
there. The dig itself goes through ALIVE_fnc_fieldworksOrder, so it follows the same ground rules, the same force
pool and the same save as the War Room's.

Zeus digs and fills from its own modules (ALIVE_fnc_fieldworksZeus): the server checks the caller has Zeus.

Call it unscheduled:
    [_op, _args] remoteExecCall ["ALIVE_fnc_fieldworksRequest", 2];
A mission that limits remoteExec through CfgRemoteExec must allow ALIVE_fnc_fieldworksRequest, and
ALIVE_fnc_fieldworksActions on clients.

Parameters:
String - "start" [[x,y], dir], "finish" [], "cancel" [], "fill" [trench id], "zeusDig" [[x,y], dir, length, side],
         "zeusFill" [[x,y]]
Array - its arguments

Returns:
Nothing. The answer goes back to the player as a message, and "start" also starts their Dig Time bar
(ALIVE_fnc_fieldworksActions "timer").

Author:
Jman
---------------------------------------------------------------------------- */

if (!isServer) exitWith {};
if !(_this isEqualType [] && {count _this == 2} && {(_this select 0) isEqualType ""} && {(_this select 1) isEqualType []}) exitWith {};
params ["_op", "_args"];
if !(_op in ["start", "finish", "cancel", "fill", "zeusDig", "zeusFill", "permissions", "permReset"]) exitWith {
    ["ALiVE Fieldworks - refused a request for %1 from machine %2: not something a player can ask for", _op, remoteExecutedOwner] call ALiVE_fnc_dump;
};

// Who is asking. On a hosted server the host's own requests come from machine 0; on a dedicated server nothing
// legitimate does, so those are dropped
private _owner = remoteExecutedOwner;
private _caller = objNull;
if (_owner == 0 || {_owner == clientOwner}) then {
    if (hasInterface) then { _caller = player };
} else {
    private _i = allPlayers findIf { owner _x == _owner && {isPlayer _x} && {getPlayerUID _x != ""} };
    if (_i > -1) then { _caller = allPlayers select _i };
};
if (isNull _caller) exitWith {
    ["ALiVE Fieldworks - refused a request (%1) from machine %2: not a player", _op, _owner] call ALiVE_fnc_dump;
};
private _logic = missionNamespace getVariable ["ALiVE_mil_fieldworks", objNull];
private _say = {
    params ["_key", ["_fmt", []]];
    private _text = format ([localize _key] + _fmt);
    ["ALiVE Fieldworks - %1 (%2), %3: %4", name _caller, getPlayerUID _caller, _op, _text] call ALiVE_fnc_dump;
    [localize "STR_ALIVE_FIELDWORKS", _text, true] remoteExecCall ["ALIVE_fnc_sendHint", _caller];
};
if (isNull _logic) exitWith { ["STR_ALIVE_FIELDWORKS_REFUSED_OFF"] call _say };

// no faster than one request a second
private _uid = getPlayerUID _caller;
if (isNil "ALiVE_fieldworksSeen") then { ALiVE_fieldworksSeen = createHashMap };
if (time - (ALiVE_fieldworksSeen getOrDefault [_uid, -10]) < 1) exitWith {};
ALiVE_fieldworksSeen set [_uid, time];

private _num = { params ["_name", "_def", "_lo", "_hi"]; private _v = _logic getVariable [_name, _def]; if (_v isEqualType "") then { _v = if (_v == "") then { _def } else { parseNumber _v } }; if !(_v isEqualType 0) then { _v = _def }; (_v max _lo) min _hi };
private _side = ["", "WEST", "EAST", "GUER"] select (([west, east, resistance] find (side group _caller)) + 1);
private _isAdmin = ["isAdmin", [_caller]] call ALiVE_fnc_siteWho;
private _isZeus = !isNull (getAssignedCuratorLogic _caller);

// Who Can Dig / Who Can Fill: any ticked row (side, leader, an access item, the names list), and then the lowest rank, the
// condition and the items, all of which must pass. Admins always can
private _may = {
    params ["_pre"];
    if (_isAdmin) exitWith { true };
    // Who Can and its names list as an admin set them in game (the Permissions window), or else the module's
    private _who = _logic getVariable [_pre + "_who", "SIDE"];
    private _list = _logic getVariable [_pre + "_list", ""];
    private _set = (missionNamespace getVariable ["ALiVE_fieldworksPerm", []]) param [[0, 1] select (_pre == "fw_fill"), []];
    if (_set isEqualTypeArray ["", ""]) then { _who = _set select 0; _list = _set select 1 };
    private _rules = ["filter", [_who, ["SIDE", "LEADER", "ITEM", "LIST"]]] call ALiVE_fnc_siteWho;
    if !(["mayWho", [_caller, _rules, _list, ""]] call ALiVE_fnc_siteWho) exitWith { false };
    private _rank = ["PRIVATE", "CORPORAL", "SERGEANT", "LIEUTENANT", "CAPTAIN", "MAJOR", "COLONEL"] find toUpper (_logic getVariable [_pre + "_rank", "PRIVATE"]);
    if (rankId _caller < (_rank max 0)) exitWith { false };
    // the mission maker's condition, with the player as _this
    private _cond = _logic getVariable [_pre + "_cond", ""];
    private _condOk = true;
    if (_cond isEqualType "" && {_cond != ""} && {_cond != "true"}) then { _condOk = (_caller call compile _cond) isEqualTo true };
    if (!_condOk) exitWith { false };
    private _items = ((_logic getVariable [_pre + "_items", ""]) splitString " ,;""'[]") select { _x != "" };
    if (_items isEqualTo []) exitWith { true };
    private _has = (itemsWithMagazines _caller) + (assignedItems _caller) + (weapons _caller);
    (_items findIf { _x in _has }) >= 0
};
// every player or Zeus trench, with its record and side
private _dug = {
    private _out = [];
    {
        private _st = [_x, "side", ""] call ALiVE_fnc_HashGet;
        { if ((_x getOrDefault ["kind", ""]) in ["player", "zeus"]) then { _out pushBack [_x, _st] } } forEach ([_x, "trenches", []] call ALiVE_fnc_HashGet);
    } forEach ((missionNamespace getVariable ["OPCOM_INSTANCES", []]) + (missionNamespace getVariable ["ALiVE_fieldworksKeepers", []]));
    _out
};
// every trench a fill could reach: [record, side, kind]
private _all = {
    private _out = [];
    {
        private _st = [_x, "side", ""] call ALiVE_fnc_HashGet;
        { _out pushBack [_x, _st, _x getOrDefault ["kind", ""]] } forEach ([_x, "trenches", []] call ALiVE_fnc_HashGet);
    } forEach ((missionNamespace getVariable ["OPCOM_INSTANCES", []]) + (missionNamespace getVariable ["ALiVE_fieldworksKeepers", []]));
    { _out pushBack [_x, "", "marker"] } forEach (missionNamespace getVariable ["ALiVE_OPCOM_trenchMarked", []]);
    _out
};
private _mid = { private _e = _this getOrDefault ["ends", [[0,0,0], [0,0,0]]]; ((_e select 0) vectorAdd (_e select 1)) vectorMultiply 0.5 };
private _cleanId = { params ["_s"]; (toString ((toArray format ["%1", _s]) apply { [95, _x] select ((_x >= 48 && _x <= 57) || {_x >= 65 && _x <= 90} || {_x >= 97 && _x <= 122} || {_x in [45, 95]}) })) select [0, 40] };
if (isNil "ALiVE_fieldworksPending") then { ALiVE_fieldworksPending = createHashMap };
if (isNil "ALiVE_fieldworksLast") then { ALiVE_fieldworksLast = createHashMap };

switch (_op) do {

    // An admin's Who Can Dig and Who Can Fill In, with their names lists, from the Permissions window: they hold for every
    // player and are saved with the commanders' trenches, until an admin picks Use module settings ("permReset")
    case "permissions": {
        if (!_isAdmin) exitWith { ["STR_ALIVE_FIELDWORKS_REFUSED_ADMIN"] call _say };
        _args params [["_digWho", "", [""]], ["_digList", "", [""]], ["_fillWho", "", [""]], ["_fillList", "", [""]]];
        private _clean = { params ["_who", "_list"]; [["filter", [_who, ["SIDE", "LEADER", "ITEM", "LIST"]]] call ALiVE_fnc_siteWho, ["cleanNames", [_list]] call ALiVE_fnc_siteWho] };
        ALiVE_fieldworksPerm = [[_digWho, _digList] call _clean, [_fillWho, _fillList] call _clean];
        publicVariable "ALiVE_fieldworksPerm";
        ["ALiVE Fieldworks - %1 set who can dig to %2 and who can fill in to %3", name _caller, ALiVE_fieldworksPerm select 0, ALiVE_fieldworksPerm select 1] call ALiVE_fnc_dump;
        ["STR_ALIVE_FIELDWORKS_PERMISSIONS_SET"] call _say;
    };

    case "permReset": {
        if (!_isAdmin) exitWith { ["STR_ALIVE_FIELDWORKS_REFUSED_ADMIN"] call _say };
        ALiVE_fieldworksPerm = [];
        publicVariable "ALiVE_fieldworksPerm";
        ["STR_ALIVE_FIELDWORKS_PERMISSIONS_RESET"] call _say;
    };

    case "start": {
        _args params [["_pos", [], [[]]], ["_dir", 0, [0]]];
        if (count _pos < 2 || {!((_pos select 0) isEqualType 0)} || {!((_pos select 1) isEqualType 0)}) exitWith {};
        if (!alive _caller || {vehicle _caller != _caller}) exitWith { ["STR_ALIVE_FIELDWORKS_REFUSED_FOOT"] call _say };
        if (_side == "") exitWith { ["STR_ALIVE_FIELDWORKS_REFUSED_NOTALLOWED"] call _say };
        // the outline stands 5 m ahead of the player: a spot much further off wasn't picked there
        if ((_caller distance2D _pos) > 12) exitWith { ["STR_ALIVE_FIELDWORKS_REFUSED_FAR"] call _say };
        if !(["fw_dig"] call _may) exitWith { ["STR_ALIVE_FIELDWORKS_REFUSED_NOTALLOWED"] call _say };
        private _mine = (call _dug) select { ((_x select 0) getOrDefault ["uid", ""]) == _uid };
        private _perPlayer = ["fw_per_player", 3, 0, 100] call _num;
        if (!_isAdmin && {count _mine >= _perPlayer}) exitWith { ["STR_ALIVE_FIELDWORKS_REFUSED_PLAYERCAP", [_perPlayer]] call _say };
        private _perSide = ["fw_per_side", 20, 0, 500] call _num;
        if (({ (_x select 1) == _side } count (call _dug)) >= _perSide) exitWith { ["STR_ALIVE_FIELDWORKS_REFUSED_SIDECAP", [_perSide]] call _say };
        private _wait = (["fw_cooldown", 300, 0, 86400] call _num) - (time - (ALiVE_fieldworksLast getOrDefault [_uid, -1e9]));
        if (!_isAdmin && {_wait > 0}) exitWith { ["STR_ALIVE_FIELDWORKS_REFUSED_COOLDOWN", [ceil _wait]] call _say };
        // the ground, before the player spends Dig Time on it
        private _len = ["fw_length", 30, 10, 60] call _num;
        private _plan = [[[_pos select 0, _pos select 1, 0], _dir, _len, "fw-check", false, false, [[], []], "", true, [_caller]], "plan"] call ALiVE_fnc_OPCOMtrenches;
        private _veto = _plan getOrDefault ["veto", ""];
        if (_veto != "") exitWith { ["STR_ALIVE_FIELDWORKS_REFUSED_GROUND", [_veto]] call _say };
        private _time = ["fw_dig_time", 60, 0, 3600] call _num;
        ALiVE_fieldworksPending set [_uid, [[_pos select 0, _pos select 1], ((_dir mod 360) + 360) mod 360, _len, time, _time, getPosATL _caller]];
        ["timer", [_time]] remoteExecCall ["ALIVE_fnc_fieldworksActions", _caller];
    };

    case "cancel": {
        ALiVE_fieldworksPending deleteAt _uid;
    };

    case "finish": {
        private _p = ALiVE_fieldworksPending getOrDefault [_uid, []];
        if (_p isEqualTo []) exitWith {};
        _p params ["_pos", "_dir", "_len", "_t0", "_time", "_at"];
        // only once the time has really passed, and from where the player started
        if (time - _t0 < _time - 1) exitWith {};
        ALiVE_fieldworksPending deleteAt _uid;
        if (time - _t0 > _time + 120 || {!alive _caller} || {(_caller distance2D _at) > 3}) exitWith { ["STR_ALIVE_FIELDWORKS_STOPPED"] call _say };
        // the counts again: another trench may have been dug meanwhile
        if (!_isAdmin && {({ ((_x select 0) getOrDefault ["uid", ""]) == _uid } count (call _dug)) >= (["fw_per_player", 3, 0, 100] call _num)}) exitWith { ["STR_ALIVE_FIELDWORKS_REFUSED_PLAYERCAP", [["fw_per_player", 3, 0, 100] call _num]] call _say };
        if (({ (_x select 1) == _side } count (call _dug)) >= (["fw_per_side", 20, 0, 500] call _num)) exitWith { ["STR_ALIVE_FIELDWORKS_REFUSED_SIDECAP", [["fw_per_side", 20, 0, 500] call _num]] call _say };
        // this name is how ALIVE_fnc_fieldworksOrder tells this call from one sent over the network
        private _fieldworksTrusted = true;
        private _r = ["dig", _side, _pos, _dir, _len, name _caller, "trench", "player", ["fw_cost", 1, 0, 1000] call _num, _uid] call ALIVE_fnc_fieldworksOrder;
        _r params ["_ok", "_why", ["_detail", ""]];
        if (_ok) exitWith {
            ALiVE_fieldworksLast set [_uid, time];
            ["STR_ALIVE_FIELDWORKS_DUG", [mapGridPosition _pos]] call _say;
        };
        switch (_why) do {
            case "nopool": { ["STR_ALIVE_FIELDWORKS_REFUSED_POOL", [_detail param [0, 1], _detail param [1, 0]]] call _say };
            case "veto": { ["STR_ALIVE_FIELDWORKS_REFUSED_GROUND", [_detail]] call _say };
            case "busy": { ["STR_ALIVE_FIELDWORKS_REFUSED_BUSY"] call _say };
            case "disabled": { ["STR_ALIVE_FIELDWORKS_REFUSED_NOCOMMANDER"] call _say };
            default { ["STR_ALIVE_FIELDWORKS_REFUSED_NOTALLOWED"] call _say };
        };
    };

    case "fill": {
        _args params [["_id", "", [""]]];
        if (!alive _caller) exitWith {};
        private _hit = (call _all) select { ([(_x select 0) getOrDefault ["oid", ""]] call _cleanId) isEqualTo ([_id] call _cleanId) };
        if (_hit isEqualTo []) exitWith { ["STR_ALIVE_FIELDWORKS_REFUSED_GONE"] call _say };
        (_hit select 0) params ["_r", "_st", "_kind"];
        if ((_caller distance2D (_r call _mid)) > 30) exitWith { ["STR_ALIVE_FIELDWORKS_REFUSED_FAR"] call _say };
        if (!_isAdmin && {!_isZeus}) then {
            private _scope = toUpper (_logic getVariable ["fw_fill_scope", "OWN"]);
            private _ok = (["fw_fill"] call _may) && {switch (_scope) do {
                case "ANY": { true };
                case "SIDE": { _st == _side && {_kind in ["player", "zeus"]} };
                default { (_r getOrDefault ["uid", ""]) == _uid };
            }};
            if (!_ok) then { _id = "" };
        };
        if (_id == "") exitWith { ["STR_ALIVE_FIELDWORKS_REFUSED_NOTALLOWED"] call _say };
        private _fieldworksTrusted = true;
        private _res = ["fill", [_r getOrDefault ["oid", ""]] call _cleanId, format ["%1 (%2)", name _caller, _uid]] call ALIVE_fnc_fieldworksOrder;
        if (_res select 0) then { ["STR_ALIVE_FIELDWORKS_FILLED", [mapGridPosition (_r call _mid)]] call _say } else { [["STR_ALIVE_FIELDWORKS_REFUSED_BUSY", "STR_ALIVE_FIELDWORKS_REFUSED_GONE"] select ((_res param [1, ""]) == "gone")] call _say };
    };

    case "zeusDig": {
        if (!_isZeus) exitWith { ["ALiVE Fieldworks - refused a Zeus dig from %1 (%2): not a Zeus", name _caller, _uid] call ALiVE_fnc_dump };
        _args params [["_pos", [], [[]]], ["_dir", 0, [0]], ["_len", 30, [0]], ["_sideIn", "", ["", west]]];
        if (count _pos < 2) exitWith {};
        private _fieldworksTrusted = true;
        private _r = ["dig", [_side, _sideIn] select (_sideIn isNotEqualTo ""), [_pos select 0, _pos select 1], _dir, (_len max 10) min 60, name _caller, "trench", "zeus", 0, _uid] call ALIVE_fnc_fieldworksOrder;
        _r params ["_ok", "_why", ["_detail", ""]];
        if (_ok) exitWith { ["STR_ALIVE_FIELDWORKS_DUG", [mapGridPosition _pos]] call _say };
        switch (_why) do {
            case "veto": { ["STR_ALIVE_FIELDWORKS_REFUSED_GROUND", [_detail]] call _say };
            case "disabled": { ["STR_ALIVE_FIELDWORKS_REFUSED_NOCOMMANDER"] call _say };
            default { ["STR_ALIVE_FIELDWORKS_REFUSED_BUSY"] call _say };
        };
    };

    case "zeusFill": {
        if (!_isZeus) exitWith { ["ALiVE Fieldworks - refused a Zeus fill from %1 (%2): not a Zeus", name _caller, _uid] call ALiVE_fnc_dump };
        _args params [["_pos", [], [[]]]];
        if (count _pos < 2) exitWith {};
        private _near = (call _all) select { ((_x select 0) call _mid) distance2D [_pos select 0, _pos select 1, 0] <= 30 };
        if (_near isEqualTo []) exitWith { ["STR_ALIVE_FIELDWORKS_REFUSED_GONE"] call _say };
        _near = [_near, [], { ((_x select 0) call _mid) distance2D [_pos select 0, _pos select 1, 0] }, "ASCEND"] call BIS_fnc_sortBy;
        private _r = (_near select 0) select 0;
        private _fieldworksTrusted = true;
        private _res = ["fill", [_r getOrDefault ["oid", ""]] call _cleanId, format ["%1 (Zeus)", name _caller]] call ALIVE_fnc_fieldworksOrder;
        if (_res select 0) then { ["STR_ALIVE_FIELDWORKS_FILLED", [mapGridPosition (_r call _mid)]] call _say } else { [["STR_ALIVE_FIELDWORKS_REFUSED_BUSY", "STR_ALIVE_FIELDWORKS_REFUSED_GONE"] select ((_res param [1, ""]) == "gone")] call _say };
    };
};
