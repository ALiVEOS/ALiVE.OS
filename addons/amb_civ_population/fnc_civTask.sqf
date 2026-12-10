#include "\x\alive\addons\amb_civ_population\script_component.hpp"
SCRIPT(civTask);

/* ----------------------------------------------------------------------------
Function: ALiVE_fnc_civTask

Description:
Town tasks: a civilian asks the players' side to bring something to the town, and the town elder (or anyone in town,
when no elder can be reached) takes it in.

The dialog's Town task button asks for one when the town has none for the player's side, and reports it done when it
has one. One open task per town and side; the server holds them all, for this session only. Each task is told in a
radio line from HQ and an entry on the map's Briefing page, to the players the Town Tasks setting picks: the whole side
(whose Radio Log page also keeps the line for players who join or respawn later), the asking player's group, or the
side's players near the town. The tasks themselves are in CfgALiVECivilianTasks (addon, or the mission's own).

Three kinds of task:
deliver - bring the items, the town is pleased
repair - a town with a standing well asks for toolkits to mend it; a damaged well is mended at the hand-in
build - a town with no standing well asks for toolkits to dig one; the hand-in places a well in a clear spot in town
        (away from roads, buildings, water and military objectives), one per town. With ACE, a well the side has built
        in town with Fortify does instead: the mission's Fortify list needs a well class for that.
        A well built with another building system counts the same way once the mission tells ALiVE about it (#1246,
        Spicy2002), from the system's init handler or wherever it places the object, on any machine:
            ["built", [_well, side player]] call ALiVE_fnc_civTask;
        The object must be one of the wells the task list knows (the classes and model names in CfgALiVECivilianTasks).
        Sent from a player's machine, the well counts for that player's own side.

A mission that limits remoteExec with CfgRemoteExec must allow ALiVE_fnc_civTask, and ALIVE_fnc_radioBroadcast as
it already must.

Parameters:
String - The operation
Array - Its arguments

Returns:
init - [] -> on the server: reads the task list and starts the timer, when the feature is on
types - [] -> on the server: the usable tasks, a hashMap of class -> [title, offer, items, count, reward, timeLimit,
         weight, factions]
town - [civilian] -> the civilian's town (cluster ID), or ""
state - [cluster ID, side text] -> the open task's class, or [] when there is none or the feature is off
wells - [centre, radius] -> on the server: [standing wells, wells that are down] in that circle, placed or on the map
buildSpot - [centre, radius, class] -> on the server: [position, direction, envelope] for a new well in town, or []
talk - [player, civilian] -> from the dialog: the server offers a task or takes it in, and answers the player
create - [cluster ID, side text, civilian, class, player] -> on the server: the class offered, or a STR_ key saying why
         not (civilian, class and player optional; the player is who asked, for the Town Tasks audience)
handin - [cluster ID, side text, civilian, player] -> on the server: "done", "notask", "elder", "nobox" or "gone"
tick - [] -> on the server: lapses tasks past their time
audience - [side text, town centre, [asking player, their group], units] -> on the server: who hears a task's lines, by
         the Town Tasks setting, from the units given (all players when left out)
fortify - [unit, side, object] -> on the server, from ACE Fortify: a well built with it is marked with the side's name
built - [object, side] -> anywhere: a well the side has built with any building system, marked as Fortify's are and
         kept in the server's list of built wells (side as a side or as text, "WEST"); true when it counted
diary - [town, line] -> on the player's machine: the line goes on the Briefing page
notify - [key, format arguments, civilian, state] -> on the player's machine: the side panel, and the open dialog's
         button follows

Examples:
(begin example)
["talk", [player, _civ]] remoteExecCall ["ALiVE_fnc_civTask", 2];
_class = ["state", [_clusterID, "WEST"]] call ALiVE_fnc_civTask;
(end)

See Also:
ALiVE_fnc_aidCrate, ALiVE_fnc_civInteract

Author:
Jman
---------------------------------------------------------------------------- */

params [
    ["_operation", "", [""]],
    ["_arguments", []]
];

// How close to the civilian the box must be, and the player.
#define CIVTASK_BOX_RANGE 15
#define CIVTASK_PLAYER_RANGE 10
// A civilian this hostile or more doesn't offer one.
#define CIVTASK_OFFER_MAX_HOSTILITY 60
// How often the server looks for tasks past their time.
#define CIVTASK_TICK 60
// A built well keeps this far from the nearest road, and this much clear ground around its own size.
#define CIVTASK_BUILD_ROAD_GAP 15
#define CIVTASK_BUILD_MARGIN 10
// A server-only op: refused when a client sent it. "talk" is sent by a client and calls the others itself, and a call
// inside a remote executed one still reads as remote executed, so it marks its own calls.
#define CIVTASK_REFUSE_REMOTE (!isServer || {isRemoteExecuted && {remoteExecutedOwner != 2} && {isNil "_civTaskFromTalk"}})

private ["_result"];

// A string from the table: a $STR_ key, or plain text.
private _fnc_text = {
    params ["_s"];
    // a bare STR_ key too: the server's answers (come back later, thanks, no box) are sent as STR_ keys, and were
    // shown to the player as the key itself (#1191)
    if ((_s find "$") == 0) exitWith { localize (_s select [1]) };
    if ((_s find "STR_") == 0) exitWith { localize _s };
    _s
};

// A task's radio line and Briefing entry, to the players the Town Tasks setting picks. The whole side hears it as
// before, kept on the side's Radio Log; a group or the players near the town hear it alone, so it stays off the
// side's log. The server log names who it went to.
private _fnc_tell = {
    params ["_sideText", "_line", "_town", "_centre", ["_asker", []]];
    private _mode = missionNamespace getVariable ["ALiVE_amb_civ_population_CivTasksAudience", "side"];
    // the players; a test script may name stand-in units instead
    private _to = ["audience", [_sideText, _centre, _asker, missionNamespace getVariable [QGVAR(civTaskAudiencePool), allPlayers]]] call ALiVE_fnc_civTask;
    private _sideObj = [_sideText] call ALIVE_fnc_sideTextToObject;
    if (_mode == "side") then {
        [_sideText, [objNull, _line, "side", _sideObj, false, false, false, true, "HQ"]] call ALIVE_fnc_radioBroadcastToSide;
    } else {
        private _msg = [objNull, _line, "side", _sideObj, false, false, false, true, "HQ", false, false, false, ""];
        { if (local _x) then { _msg call ALIVE_fnc_radioBroadcast } else { _msg remoteExec ["ALIVE_fnc_radioBroadcast", _x] } } forEach _to;
    };
    { ["diary", [_town, _line]] remoteExecCall ["ALiVE_fnc_civTask", _x] } forEach _to;
    ["ALiVE Civilian Population - town task line for %1 in %2 (%3): %4 unit(s) %5", _sideText, _town, _mode, count _to, _to apply { [str _x, owner _x] }] call ALiVE_fnc_dump;
};

switch (_operation) do {

    case "init": {
        if (CIVTASK_REFUSE_REMOTE) exitWith {};
        if !(missionNamespace getVariable ["ALiVE_amb_civ_population_CivTasksEnabled", false]) exitWith {};
        if (!isNil QGVAR(civTaskOpen)) exitWith {};
        GVAR(civTaskOpen) = createHashMap;       // "cluster|SIDE" -> [class, deadline, centre, town name]
        GVAR(civTaskCooldown) = createHashMap;   // "cluster|SIDE" -> serverTime it ends
        GVAR(civTaskRolls) = createHashMap;      // "agent|SIDE" -> [offers, serverTime it ends]
        private _types = ["types"] call ALiVE_fnc_civTask;
        ["ALiVE Civilian Population - town tasks on: %1 task(s) %2", count _types, keys _types] call ALiVE_fnc_dump;
        // ACE Fortify tells every machine when something is built; a well built with it can stand for a Build a well task
        if (isClass (configFile >> "CfgPatches" >> "acex_fortify")) then {
            ["acex_fortify_objectPlaced", {
                if (!isServer) exitWith {};
                // the event may arrive by remote execution from the builder's machine; this call is the server's own
                private _civTaskFromTalk = true;
                ["fortify", _this] call ALiVE_fnc_civTask;
            }] call CBA_fnc_addEventHandler;
        };
        [] spawn {
            while {true} do {
                sleep CIVTASK_TICK;
                ["tick"] call ALiVE_fnc_civTask;
            };
        };
    };

    case "types": {
        if (CIVTASK_REFUSE_REMOTE) exitWith {};
        // Read once: a list with nothing usable in it is kept too, so the log says why only once.
        if (!isNil QGVAR(civTaskTypes)) exitWith { _result = GVAR(civTaskTypes) };
        _result = createHashMap;

        private _aid = ["items"] call ALiVE_fnc_aidCrate;
        private _seen = [];
        // What counts as a well: classes and model names from every repair and build entry
        private _matchClasses = [];
        private _matchModels = [];
        {
            {
                private _class = configName _x;
                if !((toLower _class) in _seen) then {
                    _seen pushBack (toLower _class);
                    private _patch = getText (_x >> "cfgPatchesName");
                    private _items = ((getArray (_x >> "items")) select { _x isEqualType "" }) apply { toLower _x };
                    private _count = getNumber (_x >> "count");
                    private _kind = toLower getText (_x >> "kind");
                    if !(_kind in ["deliver", "repair", "build"]) then { _kind = "deliver" };
                    // A build entry places the first class in build[] whose addon is loaded
                    private _buildClass = "";
                    if (_kind == "build") then {
                        {
                            _x params [["_c", "", [""]], ["_cp", "", [""]]];
                            if (_c != "" && {isClass (configFile >> "CfgVehicles" >> _c)} && {_cp == "" || {isClass (configFile >> "CfgPatches" >> _cp)}}) exitWith { _buildClass = _c };
                        } forEach ((getArray (_x >> "build")) select { _x isEqualType [] });
                    };
                    call {
                        if (_patch != "" && {!isClass (configFile >> "CfgPatches" >> _patch)}) exitWith {};
                        if (_kind == "build" && {_buildClass == ""}) exitWith {
                            ["ALiVE Civilian Population - town task %1 left out: none of the classes in its build list is loaded", _class] call ALiVE_fnc_dump;
                        };
                        if (_items isEqualTo [] || {_count < 1}) exitWith {
                            ["ALiVE Civilian Population - town task %1 left out: no items or no count", _class] call ALiVE_fnc_dump;
                        };
                        if ((_items findIf { _x in _aid }) > -1) exitWith {
                            ["ALiVE Civilian Population - town task %1 left out: it asks for Humanitarian Items, which Hand Over Crate takes", _class] call ALiVE_fnc_dump;
                        };
                        _result set [_class, [
                            getText (_x >> "title"),
                            getText (_x >> "offer"),
                            _items,
                            _count,
                            (getNumber (_x >> "reward")) max 0,
                            (getNumber (_x >> "timeLimit")) max 0,
                            (getNumber (_x >> "weight")) max 0,
                            (getArray (_x >> "factions")) apply { toLower _x },
                            _kind,
                            _buildClass
                        ]];
                        if (_kind != "deliver") then {
                            { _matchClasses pushBackUnique (toLower _x) } forEach (((getArray (_x >> "targets")) select { _x isEqualType "" }) + ([[], [_buildClass]] select (_buildClass != "")));
                            { _matchModels pushBackUnique (toLower _x) } forEach ((getArray (_x >> "models")) select { _x isEqualType "" && {_x != ""} });
                        };
                    };
                };
            } forEach ("true" configClasses _x);
        } forEach [missionConfigFile >> "CfgALiVECivilianTasks", configFile >> "CfgALiVECivilianTasks"];
        missionNamespace setVariable [QGVAR(civTaskTypes), _result];
        missionNamespace setVariable [QGVAR(civTaskWellMatch), [_matchClasses, _matchModels]];
    };

    case "buildSpot": {
        // A clear spot for a new well, inside the town, well off the roads and outside every military objective
        if (CIVTASK_REFUSE_REMOTE) exitWith {};
        _arguments params [["_centre", [0,0,0], [[]]], ["_radius", 150, [0]], ["_buildClass", "", [""]]];
        _result = [];
        if (_buildClass == "") exitWith {};
        private _objectives = [];
        {
            { _objectives pushBack [[_x, "center", [0,0,0]] call ALIVE_fnc_hashGet, [_x, "size", 150] call ALIVE_fnc_hashGet] } forEach ([_x, "objectives", []] call ALIVE_fnc_hashGet);
        } forEach (missionNamespace getVariable ["OPCOM_instances", []]);
        {
            private _clusters = missionNamespace getVariable [_x, []];
            if (_clusters isEqualType [] && {count _clusters > 2}) then {
                { _objectives pushBack [[_x, "center", [0,0,0]] call ALIVE_fnc_hashGet, [_x, "size", 150] call ALIVE_fnc_hashGet] } forEach (_clusters select 2);
            };
        } forEach ["ALIVE_clustersMil", "ALIVE_clustersMilHQ", "ALIVE_clustersMilAir", "ALIVE_clustersMilHeli"];
        private _blacklist = [];
        {
            private _b = _x getVariable ["blacklist", []];
            if (_b isEqualType "") then { _b = (_b splitString ", ") };
            _blacklist append (_b select { _x isEqualType "" && {_x in allMapMarkers} });
        } forEach ((allMissionObjects "Logic") select { (toLower typeOf _x) find "civ_placement" > -1 });
        private _envelope = ((sizeOf _buildClass) max 4) + CIVTASK_BUILD_MARGIN;
        private _skipCentre = false;
        for "_try" from 1 to 6 do {
            private _found = [_centre, _radius, _envelope, "field", -1, false, nil, nil, nil, _skipCentre] call ALiVE_fnc_findCompositionSpawnPosition;
            _skipCentre = true;
            if (_found isNotEqualTo []) then {
                private _p = _found select 0;
                if ((_p distance2D _centre) <= _radius
                    && {(_p nearRoads CIVTASK_BUILD_ROAD_GAP) isEqualTo []}
                    && {(_objectives findIf { (_p distance2D (_x select 0)) < (_x select 1) }) < 0}
                    && {(_blacklist findIf { _p inArea _x }) < 0}) exitWith { _result = [_p, _found param [1, random 360], _envelope] };
            };
        };
    };

    case "wells": {
        // Wells by class (placed ones) or by model name (the map's own, which often have no class). Down = destroyed.
        if (CIVTASK_REFUSE_REMOTE) exitWith {};
        _arguments params [["_centre", [0,0,0], [[]]], ["_radius", 0, [0]]];
        _result = [[], []];
        ["types"] call ALiVE_fnc_civTask;
        (missionNamespace getVariable [QGVAR(civTaskWellMatch), [[], []]]) params ["_classes", "_models"];
        if (_classes isEqualTo [] && {_models isEqualTo []}) exitWith {};
        private _isWell = {
            ((toLower typeOf _this) in _classes) || {
                private _m = toLower ((getModelInfo _this) select 1);
                _m != "" && {(_models findIf { (_m find _x) > -1 }) > -1}
            }
        };
        private _found = [];
        { if (_x call _isWell) then { _found pushBackUnique _x } } forEach (nearestObjects [_centre, ["Static"], _radius, true]);
        { if (_x call _isWell) then { _found pushBackUnique _x } } forEach (nearestTerrainObjects [_centre, [], _radius, false, true]);
        // and the wells players have built (built), which a building system may have made as a simple object
        { _x params ["_w"]; if (!isNull _w && {(_w distance2D _centre) <= _radius}) then { _found pushBackUnique _w } } forEach (missionNamespace getVariable [QGVAR(civTaskBuiltWells), []]);
        { (_result select ([1, 0] select (alive _x && {!isObjectHidden _x}))) pushBack _x } forEach _found;
    };

    case "town": {
        _arguments params [["_civ", objNull, [objNull]]];
        _result = "";
        if (isNull _civ) exitWith {};
        // As the dialog's role contact finds it: the civilian's record, its own mark, then the nearest agent.
        private _civID = _civ getVariable ["agentID", ""];
        if (_civID != "" && {!isNil "ALIVE_agentHandler"}) then {
            private _profile = [ALIVE_agentHandler, "getAgent", _civID] call ALIVE_fnc_agentHandler;
            if !(isNil "_profile") then { _result = (_profile select 2) select 9 };
        };
        if (_result == "") then { _result = _civ getVariable ["ALiVE_clusterID", ""] };
        if (_result == "") then {
            private _nearestAgent = [position _civ] call ALiVE_fnc_getNearestActiveAgent;
            if (count _nearestAgent > 0) then { _result = [_nearestAgent, "homeCluster", ""] call ALiVE_fnc_hashGet };
        };
    };

    case "state": {
        _arguments params [["_clusterID", "", [""]], ["_sideText", "", [""]]];
        _result = [];
        if (isNil QGVAR(civTaskOpen)) exitWith {};
        private _open = GVAR(civTaskOpen) getOrDefault [format ["%1|%2", _clusterID, _sideText], []];
        if (_open isNotEqualTo []) then { _result = _open select 0 };
    };

    case "talk": {
        if (!isServer) exitWith { ["talk", _arguments] remoteExecCall ["ALiVE_fnc_civTask", 2] };
        _arguments params [["_player", objNull, [objNull]], ["_civ", objNull, [objNull]]];
        if (isNull _player || {isNull _civ}) exitWith {};
        private _civTaskFromTalk = true;
        // Only the player who asked, by the civilian: what a client sends is checked here, not taken on trust.
        if (isRemoteExecuted && {remoteExecutedOwner != 2} && {owner _player != remoteExecutedOwner}) exitWith {};
        if ((_player distance _civ) > CIVTASK_PLAYER_RANGE) exitWith {};

        private _reply = {
            params ["_key", ["_args", []], ["_state", []]];
            ["notify", [_key, _args, _civ, _state]] remoteExecCall ["ALiVE_fnc_civTask", _player];
        };
        if (isNil QGVAR(civTaskOpen)) exitWith { ["STR_ALIVE_CIV_TASK_NONE"] call _reply };

        private _sideText = str side group _player;
        private _clusterID = ["town", [_civ]] call ALiVE_fnc_civTask;
        if (_clusterID == "") exitWith { ["STR_ALIVE_CIV_TASK_NOTOWN"] call _reply };

        if ((["state", [_clusterID, _sideText]] call ALiVE_fnc_civTask) isEqualTo []) then {
            private _class = ["create", [_clusterID, _sideText, _civ, "", _player]] call ALiVE_fnc_civTask;
            if (_class isEqualType "" && {(_class find "STR_") == 0}) exitWith { [_class] call _reply };
            private _entry = (["types"] call ALiVE_fnc_civTask) get _class;
            private _open = GVAR(civTaskOpen) get (format ["%1|%2", _clusterID, _sideText]);
            [_entry select 1, [_entry select 3, _open select 3], _class] call _reply;
        } else {
            private _r = ["handin", [_clusterID, _sideText, _civ, _player]] call ALiVE_fnc_civTask;
            _r params ["_key", ["_args", []]];
            private _state = ["state", [_clusterID, _sideText]] call ALiVE_fnc_civTask;
            [_key, _args, _state] call _reply;
        };
    };

    case "create": {
        // An offer. From "talk" it is gated on the civilian; a server script may name the town, the side and the class.
        // Returns the class, or a STR_ key saying why not.
        if (CIVTASK_REFUSE_REMOTE) exitWith {};
        _arguments params [["_clusterID", "", [""]], ["_sideText", "", [""]], ["_civ", objNull, [objNull]], ["_class", "", [""]], ["_player", objNull, [objNull]]];
        _result = "STR_ALIVE_CIV_TASK_NONE";
        if (isNil QGVAR(civTaskOpen) || {_clusterID == ""}) exitWith {};
        if !(_sideText in ["EAST", "WEST", "GUER"]) exitWith {};
        private _key = format ["%1|%2", _clusterID, _sideText];
        if (_key in GVAR(civTaskOpen)) exitWith {};
        if ((GVAR(civTaskCooldown) getOrDefault [_key, 0]) > serverTime) exitWith { _result = "STR_ALIVE_CIV_TASK_LATER" };

        if (!isNull _civ) then {
            // The civilian's own mood decides, not the town's: the feature still works where a mission keeps towns hostile.
            private _hostility = _civ getVariable ["ALiVE_CivPop_Hostility", 30];
            if (_hostility >= CIVTASK_OFFER_MAX_HOSTILITY) exitWith { _result = "STR_ALIVE_CIV_TASK_NOTALK" };
            // Asked again, the same person gives the same answer until the town's cooldown has passed.
            private _rollKey = format ["%1|%2", [_civ getVariable ["agentID", ""], netId _civ] select ((_civ getVariable ["agentID", ""]) == ""), _sideText];
            private _roll = GVAR(civTaskRolls) getOrDefault [_rollKey, []];
            if (_roll isEqualTo [] || {(_roll select 1) < serverTime}) then {
                private _chance = missionNamespace getVariable ["ALiVE_amb_civ_population_CivTasksChance", 50];
                private _cooldown = missionNamespace getVariable ["ALiVE_amb_civ_population_CivTasksCooldown", 1800];
                _roll = [(random 100) < _chance, serverTime + (_cooldown max 60)];
                GVAR(civTaskRolls) set [_rollKey, _roll];
            };
            if !(_roll select 0) exitWith { _result = "STR_ALIVE_CIV_TASK_NONE" };
            _result = "";
        } else {
            _result = "";
        };
        if (_result != "") exitWith {};

        if (isNil "ALIVE_clusterHandler") exitWith { _result = "STR_ALIVE_CIV_TASK_NOTOWN" };
        private _cluster = [ALIVE_clusterHandler, "getCluster", _clusterID] call ALIVE_fnc_clusterHandler;
        if (isNil "_cluster") exitWith { _result = "STR_ALIVE_CIV_TASK_NOTOWN" };
        private _centre = [_cluster, "center", [0,0,0]] call ALIVE_fnc_hashGet;

        // Repair needs a standing well in town and Build a town without one. A town another side's task has
        // already given a well can't be offered a second.
        private _types = ["types"] call ALiVE_fnc_civTask;
        private _wells = [[], []];
        if ((values _types) findIf { (_x select 8) != "deliver" } > -1) then {
            _wells = ["wells", [_centre, ([_cluster, "size", 150] call ALIVE_fnc_hashGet) max 100]] call ALiVE_fnc_civTask;
        };
        private _fits = {
            private _kind = (_types get _this) select 8;
            switch (_kind) do {
                case "repair": { (_wells select 0) isNotEqualTo [] };
                case "build": { (_wells select 0) isEqualTo [] };
                default { true };
            }
        };
        // A build is offered only where the well can go: the spot is found now and kept with the task, so nobody
        // brings the toolkits for a well with nowhere to stand.
        // Each town's spot is looked for once a mission and remembered, the spot or none, so a town either offers the
        // build or doesn't: the search is random, and a steep town used to find a spot on one offer and none on the
        // next. A remembered spot that something now stands on, or a road runs by, is looked for again
        private _spot = [];
        private _spotFor = {
            private _spots = missionNamespace getVariable [QGVAR(civTaskSpots), createHashMap];
            private _k = format ["%1|%2", _clusterID, _this];
            private _s = _spots getOrDefault [_k, 0];
            if (_s isEqualType [] && {_s isNotEqualTo []}) then {
                _s params ["_sp", "", "_env"];
                if ((((nearestObjects [_sp, ["Static", "LandVehicle", "Air", "Ship", "ReammoBox_F"], _env / 2, true]) select { !(_x isKindOf "Man") }) isNotEqualTo [])
                    || {(_sp nearRoads CIVTASK_BUILD_ROAD_GAP) isNotEqualTo []}) then { _s = 0 };
            };
            if (_s isEqualTo 0) then {
                // up to 3 searches before a town is remembered as having no spot: on a steep town one search fails more
                // often than not, and a single miss would rule the build out there for the whole mission
                _s = [];
                for "_try" from 1 to 3 do {
                    if (_s isEqualTo []) then {
                        private _f = ["buildSpot", [_centre, ([_cluster, "size", 150] call ALIVE_fnc_hashGet) max 100, (_types get _this) select 9]] call ALiVE_fnc_civTask;
                        if (!isNil "_f") then { _s = _f };
                    };
                };
                _spots set [_k, _s];
                missionNamespace setVariable [QGVAR(civTaskSpots), _spots];
            };
            _s
        };
        if (_class == "") then {
            private _faction = if (isNull _civ) then {""} else {toLower faction _civ};
            private _pick = [];
            private _weights = [];
            {
                private _factions = _y select 7;
                if ((_y select 6) > 0 && {_factions isEqualTo [] || {_faction in _factions}} && {_x call _fits}) then { _pick pushBack _x; _weights pushBack (_y select 6) };
            } forEach _types;
            while {_class == "" && {_pick isNotEqualTo []}} do {
                private _c = _pick selectRandomWeighted _weights;
                if (((_types get _c) select 8) == "build") then { _spot = _c call _spotFor };
                if (((_types get _c) select 8) != "build" || {_spot isNotEqualTo []}) then {
                    _class = _c;
                } else {
                    private _i = _pick find _c;
                    _pick deleteAt _i;
                    _weights deleteAt _i;
                };
            };
        } else {
            if ((_class in _types) && {((_types get _class) select 8) == "build"} && {_class call _fits}) then { _spot = _class call _spotFor };
        };
        if (_class == "" || {!(_class in _types)} || {!(_class call _fits)}) exitWith { _result = "STR_ALIVE_CIV_TASK_NONE" };
        if (((_types get _class) select 8) == "build" && {_spot isEqualTo []}) exitWith { _result = "STR_ALIVE_CIV_TASK_NONE" };
        private _town = if (!isNil "ALIVE_fnc_taskGetNearestLocationName") then {
            [_centre] call ALIVE_fnc_taskGetNearestLocationName
        } else {
            private _locs = nearestLocations [_centre, ["NameCityCapital", "NameCity", "NameVillage", "NameLocal"], 1000];
            if (_locs isEqualTo []) then {mapGridPosition _centre} else {text (_locs select 0)}
        };

        private _entry = _types get _class;
        private _limit = _entry select 5;
        // The well to mend: the most damaged standing one
        private _target = objNull;
        if ((_entry select 8) == "repair") then {
            private _byDamage = (_wells select 0) apply { [damage _x, _x] };
            _byDamage sort false;
            _target = (_byDamage select 0) select 1;
        };
        // Who asked, and their group, for the Town Tasks audience
        private _asker = [_player, group _player];
        GVAR(civTaskOpen) set [_key, [_class, [0, serverTime + _limit] select (_limit > 0), _centre, _town, _target, _spot, _asker]];

        // Who to tell, by role only: no person's name is kept.
        private _wanted = if (missionNamespace getVariable [QGVAR(ROLES_DISABLED), true]) then {""} else {(missionNamespace getVariable [QGVAR(ROLES), []]) param [0, ""]};
        private _who = localize (["STR_ALIVE_CIV_TASK_WHO_ANYONE", format ["STR_ALIVE_CIV_TASK_WHO_%1", toUpper _wanted]] select (_wanted in ["townelder", "major"]));
        private _line = format [localize (["STR_ALIVE_CIV_TASK_RADIO_OFFER", format ["STR_ALIVE_CIV_TASK_RADIO_OFFER_%1", toUpper (_entry select 8)]] select ((_entry select 8) != "deliver")), _town, mapGridPosition _centre, [_entry select 0] call _fnc_text, _entry select 3, _who];
        [_sideText, _line, _town, _centre, _asker] call _fnc_tell;
        _result = _class;
    };

    case "handin": {
        if (CIVTASK_REFUSE_REMOTE) exitWith {};
        _arguments params [["_clusterID", "", [""]], ["_sideText", "", [""]], ["_civ", objNull, [objNull]], ["_player", objNull, [objNull]]];
        _result = ["STR_ALIVE_CIV_TASK_NOTASK"];
        if (isNil QGVAR(civTaskOpen)) exitWith {};
        private _key = format ["%1|%2", _clusterID, _sideText];
        private _open = GVAR(civTaskOpen) getOrDefault [_key, []];
        if (_open isEqualTo []) exitWith {};
        _open params ["_class", "_deadline", "_centre", "_town", ["_target", objNull]];
        private _entry = (["types"] call ALiVE_fnc_civTask) getOrDefault [_class, []];
        if (_entry isEqualTo [] || {isNull _civ}) exitWith {};
        _entry params ["_title", "_offer", "_items", "_count", "_reward", "_limit", "_weight", "_factions", "_kind", "_buildClass"];

        // The town elder (or mayor, as the module's first role) takes it when one can be reached: active, alive, unarmed
        // and not detained. Without one, anyone of the town does.
        private _wanted = if (missionNamespace getVariable [QGVAR(ROLES_DISABLED), true]) then {""} else {(missionNamespace getVariable [QGVAR(ROLES), []]) param [0, ""]};
        if (_wanted in ["townelder", "major"] && {!isNil "ALIVE_agentHandler"}) then {
            private _townAgents = [[ALIVE_agentHandler, "agentsByCluster"] call ALIVE_fnc_hashGet, _clusterID] call ALIVE_fnc_hashGet;
            if (isNil "_townAgents") exitWith {};
            private _reachable = (_townAgents select 2) findIf {
                private _unit = (_x select 2) select 5;
                (((_x select 2) select 4) == "agent") && {([_x, _wanted, false] call ALIVE_fnc_hashGet) isEqualTo true}
                && {(_x select 2) select 1} && {!isNull _unit} && {alive _unit}
                && {primaryWeapon _unit == ""} && {handgunWeapon _unit == ""} && {!(_unit getVariable ["detained", false])}
            };
            if (_reachable > -1 && {!(_civ getVariable [_wanted, false])}) then {
                _result = [format ["STR_ALIVE_CIV_TASK_TELL_%1", toUpper _wanted]];
            };
        };
        if ((_result select 0) != "STR_ALIVE_CIV_TASK_NOTASK") exitWith {};

        // A box by the civilian with enough of the items in it. A box Hand Over Crate is working on is left alone.
        private _box = objNull;
        private _fnc_count = {
            params ["_c"];
            private _n = 0;
            {
                _x params ["_classes", "_counts"];
                { if ((toLower _x) in _items) then { _n = _n + (_counts select _forEachIndex) } } forEach _classes;
            } forEach [getItemCargo _c, getMagazineCargo _c];
            _n
        };
        {
            if (!(_x getVariable [QGVAR(aidCrateUsed), false]) && {([_x] call _fnc_count) >= _count}) exitWith { _box = _x };
        } forEach (nearestObjects [_civ, ["ReammoBox_F"], CIVTASK_BOX_RANGE]);
        if (isNull _box) exitWith { _result = ["STR_ALIVE_CIV_TASK_NOBOX", [_count, _title]] };

        // Two players at once: the first takes it.
        if !(_key in GVAR(civTaskOpen)) exitWith {};
        GVAR(civTaskOpen) deleteAt _key;
        _box setVariable [QGVAR(aidCrateUsed), true, true];

        // Exactly as many as asked go; the rest stays in the box.
        private _left = _count;
        private _cargo = getItemCargo _box;
        private _mags = magazinesAmmoCargo _box;
        clearItemCargoGlobal _box;
        clearMagazineCargoGlobal _box;
        {
            private _n = (_cargo select 1) select _forEachIndex;
            if ((toLower _x) in _items && {_left > 0}) then { private _take = _n min _left; _left = _left - _take; _n = _n - _take };
            if (_n > 0) then { _box addItemCargoGlobal [_x, _n] };
        } forEach (_cargo select 0);
        {
            if ((toLower (_x select 0)) in _items && {_left > 0}) then { _left = _left - 1 } else { _box addMagazineAmmoCargo [_x select 0, 1, _x select 1] };
        } forEach _mags;
        _box setVariable [QGVAR(aidCrateUsed), false, true];

        private _cluster = [ALIVE_clusterHandler, "getCluster", _clusterID] call ALIVE_fnc_clusterHandler;
        private _doneLine = "STR_ALIVE_CIV_TASK_RADIO_DONE";
        private _thanks = "STR_ALIVE_CIV_TASK_THANKS";

        // A repair mends the well, if it is damaged. One that was knocked down meanwhile is a job for a build task.
        if (_kind == "repair") then {
            _doneLine = "STR_ALIVE_CIV_TASK_RADIO_DONE_REPAIR";
            if (!isNull _target && {alive _target} && {damage _target > 0}) then { _target setDamage 0 };
        };

        // A build places the well on the spot kept with the task, once per town. If something has been put there since,
        // a road is near or the town has a well by now, the items are still taken, at half the pay.
        if (_kind == "build") then {
            private _radius = if (isNil "_cluster") then {150} else {([_cluster, "size", 150] call ALIVE_fnc_hashGet) max 100};
            // A well this side has built in town with ACE Fortify is the one they asked for: nothing more is placed
            // (or reported built through "built", #1246: kept with its side in the server's list, as a simple object holds no variables)
            private _byHook = ((missionNamespace getVariable [QGVAR(civTaskBuiltWells), []]) select { (_x select 1) == _sideText }) apply { _x select 0 };
            private _own = ((["wells", [_centre, _radius]] call ALiVE_fnc_civTask) select 0) select { (_x getVariable ["ALiVE_civTaskFortify", ""]) == _sideText || {_x in _byHook} };
            // The spot was found when the task was offered: it must still be clear, and the town still without a well
            private _spot = [_open param [5, []], []] select (_own isNotEqualTo []);
            if (_spot isNotEqualTo []) then {
                _spot params ["_sp", "_sd", "_env"];
                private _blocked = (((nearestObjects [_sp, ["Static", "LandVehicle", "Air", "Ship", "ReammoBox_F"], _env / 2, true]) select { !(_x isKindOf "Man") }) isNotEqualTo [])
                    || {(_sp nearRoads CIVTASK_BUILD_ROAD_GAP) isNotEqualTo []}
                    || {(((["wells", [_centre, _radius]] call ALiVE_fnc_civTask) select 0) isNotEqualTo [])};
                if (_blocked) then { _spot = [] };
            };
            if (_own isNotEqualTo []) exitWith {
                (_own select 0) setVariable ["ALiVE_civTaskBuilt", true, true];
                _doneLine = "STR_ALIVE_CIV_TASK_RADIO_DONE_BUILD";
                _thanks = "STR_ALIVE_CIV_TASK_THANKS_BUILD";
            };
            if (_spot isEqualTo []) then {
                _reward = ceil (_reward / 2);
                _doneLine = "STR_ALIVE_CIV_TASK_RADIO_DONE_NOSPOT";
                _thanks = "STR_ALIVE_CIV_TASK_THANKS_NOSPOT";
            } else {
                _spot params ["_p", "_dir"];
                private _well = createVehicle [_buildClass, _p, [], 0, "CAN_COLLIDE"];
                _well setDir _dir;
                _well setPosATL [_p select 0, _p select 1, 0];
                _well setVectorUp (surfaceNormal _p);
                _well allowDamage false;
                _well setVariable ["ALiVE_civTaskBuilt", true, true];
                // With Player Logistics saving objects, the well stays after a restart
                if (!isNil "ALiVE_SYS_LOGISTICS") then { [ALiVE_SYS_LOGISTICS, "keep", [_well]] call ALiVE_fnc_logistics };
                _doneLine = "STR_ALIVE_CIV_TASK_RADIO_DONE_BUILD";
                _thanks = "STR_ALIVE_CIV_TASK_THANKS_BUILD";
            };
        };

        // That town only, for that side only: a task is a favour to one town.
        if !(isNil "_cluster") then {
            private _hostility = [_cluster, "hostility"] call ALIVE_fnc_hashGet;
            if !(isNil "_hostility") then {
                [_hostility, _sideText, (([_hostility, _sideText, 0] call ALIVE_fnc_hashGet) - _reward) max 0] call ALIVE_fnc_hashSet;
                [_cluster, "hostility", _hostility] call ALIVE_fnc_hashSet;
            };
        };

        // Everyone living in the town calms down a little, as for an aid crate.
        private _drop = ceil (_reward / 5);
        if (!isNil "ALIVE_agentHandler") then {
            private _townAgents = [[ALIVE_agentHandler, "agentsByCluster"] call ALIVE_fnc_hashGet, _clusterID] call ALIVE_fnc_hashGet;
            if !(isNil "_townAgents") then {
                {
                    if (((_x select 2) select 4) == "agent") then {
                        private _new = (((_x select 2) select 12) - _drop) max 0;
                        [_x, "posture", _new] call ALIVE_fnc_hashSet;
                        private _unit = (_x select 2) select 5;
                        if (!isNull _unit && {alive _unit}) then { _unit setVariable ["ALiVE_CivPop_Hostility", _new, true] };
                    };
                } forEach (_townAgents select 2);
            };
        };

        // With C2ISTAR loaded the town's Hearts and Minds support follows, as for an aid crate.
        if (!isNil "_cluster" && {!isNil "ALIVE_fnc_taskUpdateCivilianSupportState"} && {!isNil "ALIVE_fnc_taskGetCivilianSupportState"}) then {
            private _state = [_cluster, _sideText] call ALIVE_fnc_taskGetCivilianSupportState;
            if !(_state isEqualTo []) then {
                private _taskCooldown = [_state, "cooldownUntil", 0] call ALIVE_fnc_hashGet;
                [_cluster, _sideText, "AidDelivery", _reward, 0, "success"] call ALIVE_fnc_taskUpdateCivilianSupportState;
                [_state, "cooldownUntil", _taskCooldown] call ALIVE_fnc_hashSet;
            };
        };

        private _cooldown = missionNamespace getVariable ["ALiVE_amb_civ_population_CivTasksCooldown", 1800];
        GVAR(civTaskCooldown) set [_key, serverTime + (_cooldown max 0)];
        [_sideText, format [localize _doneLine, _town], _town, _centre, _open param [6, []]] call _fnc_tell;
        if (!isNil "ALIVE_civilianPopulationSystem" && {[ALIVE_civilianPopulationSystem, "debug", false] call ALiVE_fnc_hashGet}) then {
            ["ALiVE Civilian Population - town task %1 done in %2 (%3) for %4: hostility -%5, agents calmed by %6", _class, _town, _clusterID, _sideText, _reward, _drop] call ALiVE_fnc_dump;
        };
        _result = [_thanks, [_town]];
    };

    case "tick": {
        if (CIVTASK_REFUSE_REMOTE || {isNil QGVAR(civTaskOpen)}) exitWith {};
        private _lapsed = [];
        { if ((_y select 1) > 0 && {(_y select 1) < serverTime}) then { _lapsed pushBack _x } } forEach GVAR(civTaskOpen);
        {
            private _open = GVAR(civTaskOpen) deleteAt _x;
            private _sideText = (_x splitString "|") select 1;
            [_sideText, format [localize "STR_ALIVE_CIV_TASK_RADIO_LAPSED", _open select 3], _open select 3, _open select 2, _open param [6, []]] call _fnc_tell;
        } forEach _lapsed;
        // Rolls past their time are forgotten.
        { if ((_y select 1) < serverTime) then { GVAR(civTaskRolls) deleteAt _x } } forEach +GVAR(civTaskRolls);
    };

    case "audience": {
        if (CIVTASK_REFUSE_REMOTE) exitWith {};
        _arguments params [["_sideText", "", [""]], ["_centre", [0,0,0], [[]]], ["_asker", [], [[]]], ["_units", allPlayers, [[]]]];
        _asker params [["_unit", objNull, [objNull]], ["_group", grpNull, [grpNull]]];
        private _sideObj = [_sideText] call ALIVE_fnc_sideTextToObject;
        private _pool = _units select { side group _x == _sideObj };
        _result = switch (missionNamespace getVariable ["ALiVE_amb_civ_population_CivTasksAudience", "side"]) do {
            case "group": {
                // The asker's group now; after they died or left the game, the group they asked from. None left: the side.
                private _g = [_group, group _unit] select (!isNull _unit && {alive _unit});
                private _l = _pool select { group _x == _g };
                [_l, _pool] select (isNull _g || {_l isEqualTo []})
            };
            case "near": {
                private _range = missionNamespace getVariable ["ALiVE_amb_civ_population_CivTasksAudienceRange", 1000];
                _pool select { (_x distance2D _centre) <= _range }
            };
            default { _pool };
        };
    };

    case "fortify": {
        if (CIVTASK_REFUSE_REMOTE) exitWith {};
        _arguments params [["_unit", objNull], ["_side", sideUnknown], ["_object", objNull]];
        if (isNull _object || {!(_side isEqualType west)}) exitWith {};
        ["types"] call ALiVE_fnc_civTask;
        (missionNamespace getVariable [QGVAR(civTaskWellMatch), [[], []]]) params ["_classes", "_models"];
        private _m = toLower ((getModelInfo _object) select 1);
        if (((toLower typeOf _object) in _classes) || {_m != "" && {(_models findIf { (_m find _x) > -1 }) > -1}}) then {
            ["built", [_object, _side]] call ALiVE_fnc_civTask;
        };
    };

    // A well built with any building system (#1246): the mission calls this where its system places the object. On a
    // player's machine it goes on to the server, and there it counts for that player's side, whatever side was sent.
    // Kept in the server's list so "wells" finds it even as a simple object, and marked with the side's name, so the
    // side's Build a well task in that town is done with it at the hand-in.
    case "built": {
        if (!isServer) exitWith { ["built", _arguments] remoteExecCall ["ALiVE_fnc_civTask", 2] };
        _arguments params [["_object", objNull, [objNull]], ["_side", sideUnknown, [west, ""]]];
        _result = false;
        if (isNull _object) exitWith {};
        if (isRemoteExecuted && {remoteExecutedOwner != 2} && {isNil "_civTaskFromTalk"}) then {
            private _i = allPlayers findIf { owner _x == remoteExecutedOwner };
            _side = if (_i < 0) then { sideUnknown } else { side group (allPlayers select _i) };
        };
        if (_side isEqualType "") then { _side = [_side] call ALIVE_fnc_sideTextToObject };
        if !(_side in [west, east, independent]) exitWith {};
        ["types"] call ALiVE_fnc_civTask;
        (missionNamespace getVariable [QGVAR(civTaskWellMatch), [[], []]]) params ["_classes", "_models"];
        private _m = toLower ((getModelInfo _object) select 1);
        if !(((toLower typeOf _object) in _classes) || {_m != "" && {(_models findIf { (_m find _x) > -1 }) > -1}}) exitWith {
            ["ALiVE Civilian Population - town tasks: %1 (%2) reported built by %3 is not a well the task list knows, so it doesn't count", typeOf _object, _m, _side] call ALiVE_fnc_dump;
        };
        _object setVariable ["ALiVE_civTaskFortify", str _side, true];
        // [object, side text]; the latest report for an object stands
        private _list = (missionNamespace getVariable [QGVAR(civTaskBuiltWells), []]) select { !isNull (_x select 0) && {!((_x select 0) isEqualTo _object)} };
        _list pushBack [_object, str _side];
        missionNamespace setVariable [QGVAR(civTaskBuiltWells), _list];
        ["ALiVE Civilian Population - town tasks: %1 built a well (%2) at %3", _side, typeOf _object, mapGridPosition _object] call ALiVE_fnc_dump;
        _result = true;
    };

    case "diary": {
        // Sent by the server only
        if (isRemoteExecuted && {remoteExecutedOwner != 2}) exitWith {};
        _arguments params [["_town", "", [""]], ["_line", "", [""]]];
        if (!hasInterface || {isNull player} || {_line == ""}) exitWith {};
        player createDiaryRecord ["Diary", [format [localize "STR_ALIVE_CIV_TASK_DIARY_TITLE", _town], _line]];
    };

    case "notify": {
        _arguments params [["_key", "", [""]], ["_args", [], [[]]], ["_civ", objNull, [objNull]], ["_state", [], ["", []]]];
        if (!hasInterface || {_key == ""}) exitWith {};
        private _title = format ["<t size='1.5' color='#68a7b7' shadow='1'>%1</t><br/>", localize "STR_ALIVE_CIV_TASK_PANEL_TITLE"];
        // A $STR_ key among the arguments (a task's title) is read in this player's own language.
        _args = _args apply { if (_x isEqualType "" && {(_x find "$") == 0}) then { [_x] call _fnc_text } else { _x } };
        private _text = format ["%1<t>%2</t>", _title, format ([[_key] call _fnc_text] + _args)];
        ["openSideSmall", 0.3] call ALIVE_fnc_displayMenu;
        ["setSideSmallText", _text] spawn ALIVE_fnc_displayMenu;

        // Only the dialog open on this civilian follows: a late answer never lands in another civilian's window.
        if (!isNull findDisplay 923 && {!isNil "ALiVE_civInteractHandler"} && {([ALiVE_civInteractHandler, "Civ", objNull] call ALiVE_fnc_hashGet) isEqualTo _civ}) then {
            [ALiVE_civInteractHandler, "TownTask", _state] call ALiVE_fnc_hashSet;
            [ALiVE_civInteractHandler, "refreshHostilityIndicator"] call ALiVE_fnc_civInteract;
        };
    };
};

if (!isNil "_result") then {_result} else {nil};
