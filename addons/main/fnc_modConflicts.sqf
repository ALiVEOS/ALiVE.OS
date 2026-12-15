#include "\x\alive\addons\main\script_component.hpp"
SCRIPT(modConflicts);

/* ----------------------------------------------------------------------------
Function: ALiVE_fnc_modConflicts

Description:
Mods known to interfere with ALiVE (CfgALiVEModConflicts): found at mission start, reported, and, under
Guard, kept off the groups and units ALiVE makes through each mod's own opt-out variables.

Parameters:
String - operation
Array - arguments

Operations:
"init"  [module]  - every machine: read the setting, find the mods, log them, notify, get ready to guard
"detect"          - the CfgALiVEModConflicts classes loaded on this machine
"unlisted"        - other loaded mods that change soldiers' AI in config: [[mod name, what it changes], ...]
"guard" [group, role] - the opt-outs on a group ALiVE made and every unit in it; role "PROFILE" (a profiled
                  group, from sys_profile) leaves out the mod Integrate hands the group to
"unit"  [unit]    - the opt-outs on one unit ALiVE made (for units added to a guarded group later)
"vehicle" [vehicle] - the opt-outs on one vehicle ALiVE made or crews (a profile's vehicle as it spawns, and
                  the vehicle of each soldier already aboard when "guard" runs)

The setting, on the ALiVE (Required) module, is ALiVE_MODCONFLICTS: "GUARD" (the default), "INTEGRATE", "WARN"
or "OFF". Integrate is Guard, except that profiled groups are handed to LAMBS Danger (ALiVE_fnc_lambs).

Examples:
(begin example)
["guard", [_group]] call ALiVE_fnc_modConflicts;
(end)

Author:
Jman
Goldwep
---------------------------------------------------------------------------- */

params [["_operation", ""], ["_args", []]];
private _result = nil;

switch (_operation) do {

    case "detect": {
        _result = [];
        {
            private _cfg = _x;
            private _patches = getArray (_cfg >> "patches");
            private _missionVar = getText (_cfg >> "missionVar");
            if ((_patches findIf { isClass (configFile >> "CfgPatches" >> _x) }) >= 0
                || {_missionVar != "" && {!isNil {missionNamespace getVariable _missionVar}}}) then {
                _result pushBack configName _cfg;
            };
        } forEach ("true" configClasses (configFile >> "CfgALiVEModConflicts"));
    };

    // Mods not in CfgALiVEModConflicts that still change how soldiers fight: a danger or formation FSM other
    // than the game's on every soldier, or a CBA Suppressed or FiredNear event on every soldier. Official
    // content (the game and its DLC), the listed mods and the common big mods are left out by name. Fired and
    // Hit events are not counted: sound, ballistics and medical mods use them too
    case "unlisted": {
        _result = [];
        private _official = (getLoadedModsInfo select { _x select 3 }) apply { toLower (_x select 1) };
        private _skipPrefixes = ["a3_", "bis_", "alive", "cba_", "ace_", "rhs", "cup_", "uk3cb_", "tfar", "task_force", "acre", "zen_", "curator"];
        private _skipDirs = [];
        {
            {
                _skipPrefixes pushBackUnique toLower ((_x splitString "_") select 0);
                private _cfg = configFile >> "CfgPatches" >> _x;
                if (isClass _cfg) then { _skipDirs pushBackUnique toLower configSourceMod _cfg };
            } forEach getArray (_x >> "patches");
        } forEach ("true" configClasses (configFile >> "CfgALiVEModConflicts"));
        private _fnc_known = {
            private _n = toLower _this;
            (_skipPrefixes findIf { (_n select [0, count _x]) == _x }) >= 0
        };
        // the mod an addon comes from, by the name it gives itself; "" for official content and skipped mods
        private _fnc_mod = {
            if (_this call _fnc_known) exitWith { "" };
            private _patch = configFile >> "CfgPatches" >> _this;
            private _dir = if (isClass _patch) then { configSourceMod _patch } else { "" };
            if (toLower _dir in _official || {toLower _dir in _skipDirs}) exitWith { "" };
            private _name = if (_dir == "") then { "" } else { (modParams [_dir, ["name"]]) param [0, ""] };
            [_name, [_dir, _this] select (_dir == "")] select (_name == "")
        };
        private _found = createHashMap;
        private _man = configFile >> "CfgVehicles" >> "CAManBase";
        {
            _x params ["_entry", "_vanilla"];
            private _value = getText (_man >> _entry);
            if (_value != _vanilla) then {
                private _addons = configSourceAddonList _man;
                reverse _addons;
                private _mod = "";
                { _mod = _x call _fnc_mod; if (_mod != "") exitWith {} } forEach _addons;
                if (_mod != "") then { (_found getOrDefaultCall [_mod, { [] }, true]) pushBackUnique format ["%1 %2", ["its own formation behaviour", "its own danger behaviour"] select (_entry == "fsmDanger"), _value] };
            };
        } forEach [["fsmDanger", "-"], ["fsmFormation", "Formation"]];
        {
            _x params ["_class", "_what"];
            {
                private _addon = if (isClass _x) then { (configSourceAddonList _x) param [count (configSourceAddonList _x) - 1, configName _x] } else { configName _x };
                private _mod = if (configName _x call _fnc_known) then { "" } else { _addon call _fnc_mod };
                if (_mod != "") then { (_found getOrDefaultCall [_mod, { [] }, true]) pushBackUnique _what };
            } forEach configProperties [configFile >> _class >> "CAManBase", "true", true];
        } forEach [["Extended_Suppressed_EventHandlers", "a reaction to being suppressed"], ["Extended_FiredNear_EventHandlers", "a reaction to shots nearby"]];
        _result = (keys _found) apply { [_x, (_found get _x) joinString ", "] };
    };

    case "init": {
        _args params [["_module", objNull]];
        private _mode = toUpper (_module getVariable [QMOD(MODCONFLICTS), "GUARD"]);
        if !(_mode in ["GUARD", "INTEGRATE", "WARN", "OFF"]) then { _mode = "GUARD" };
        MOD(MODCONFLICTS_MODE) = _mode;

        private _cfgRoot = configFile >> "CfgALiVEModConflicts";
        private _where = if (isServer) then { "server" } else { if (hasInterface) then { "this client" } else { "this headless client" } };
        private _fnc_log = {
            {
                private _cfg = _cfgRoot >> _x;
                private _handling = getText (_cfg >> "handling");
                ["ALiVE mod conflicts: %1 is loaded on %2: %3. %4", getText (_cfg >> "name"), _where, getText (_cfg >> "effect"),
                    switch (true) do {
                        case (_mode == "OFF"): { "The ALiVE (Required) module's mod setting is Off, so nothing is done about it." };
                        case (_mode == "WARN"): { "The setting is Warn, so ALiVE's AI is left to it." };
                        case (_mode == "INTEGRATE" && {getNumber (_cfg >> "integrates") == 1} && {missionNamespace getVariable [QMOD(lambs_on), false]}): { "Integrate: " + getText (_cfg >> "integrateHandling") + "." };
                        case (_handling == ""): { "The mod gives no way to leave ALiVE's AI out, so this is a warning only." };
                        default { "Guard: " + _handling + "." };
                    }] call ALiVE_fnc_dump;
            } forEach _this;
        };
        // what Guard sets: from this machine's mods and the server's, since a group can move to a headless client
        private _fnc_guardLists = {
            params ["_mods"];
            private _lists = [[], [], []];
            // Integrate guards like Guard; the integrated mod's variables are also kept apart, so a profiled group
            // can be left to it
            private _integrate = [[], [], []];
            if (_mode in ["GUARD", "INTEGRATE"]) then {
                {
                    (_lists select 0) append getArray (_cfgRoot >> _x >> "groupVars");
                    (_lists select 1) append getArray (_cfgRoot >> _x >> "unitVars");
                    (_lists select 2) append getArray (_cfgRoot >> _x >> "unitVarsWithBehaviour");
                    if (_mode == "INTEGRATE" && {getNumber (_cfgRoot >> _x >> "integrates") == 1}) then {
                        (_integrate select 0) append getArray (_cfgRoot >> _x >> "groupVars");
                        (_integrate select 1) append getArray (_cfgRoot >> _x >> "unitVars");
                        (_integrate select 2) append getArray (_cfgRoot >> _x >> "unitVarsWithBehaviour");
                    };
                } forEach _mods;
            };
            MOD(MODCONFLICTS_GUARD) = _lists;
            MOD(MODCONFLICTS_INTEGRATE) = _integrate;
            // kept apart from the three lists above, so code reading those (fnc_lambs, the LAMBS test) is unchanged
            private _vehicleVars = [];
            if (_mode in ["GUARD", "INTEGRATE"]) then {
                { _vehicleVars append getArray (_cfgRoot >> _x >> "vehicleVars") } forEach _mods;
            };
            MOD(MODCONFLICTS_VEHICLE) = _vehicleVars;
        };

        // The server is ready to guard before the first group is made
        private _found = ["detect"] call ALiVE_fnc_modConflicts;
        if (isServer) then {
            [_found] call _fnc_guardLists;
            MOD(MODCONFLICTS_SERVER) = _found;
            publicVariable QMOD(MODCONFLICTS_SERVER);
        };
        // a mission-script VCOM sets its variable from the mission's own init, so look again once that has run
        sleep 10;
        private _late = (["detect"] call ALiVE_fnc_modConflicts) - _found;
        _found append _late;
        if (isServer) then {
            if (_late isNotEqualTo []) then {
                [_found] call _fnc_guardLists;
                MOD(MODCONFLICTS_SERVER) = _found;
                publicVariable QMOD(MODCONFLICTS_SERVER);
            };
        } else {
            private _t = diag_tickTime;
            waitUntil { sleep 1; !isNil QMOD(MODCONFLICTS_SERVER) || {diag_tickTime - _t > 120} };
        };
        _found call _fnc_log;
        private _serverFound = missionNamespace getVariable [QMOD(MODCONFLICTS_SERVER), []];

        // AI mods not on the list: named in the log and to admins, never guarded (ALiVE knows no opt-out for them)
        private _unlisted = if (_mode == "OFF") then { [] } else { ["unlisted"] call ALiVE_fnc_modConflicts };
        {
            ["ALiVE mod conflicts: %1 is not on ALiVE's list but changes how soldiers fight (%2). If AI misbehaves, test without it.", _x select 0, _x select 1] call ALiVE_fnc_dump;
        } forEach _unlisted;
        if (isServer) then {
            MOD(MODCONFLICTS_UNLISTED) = _unlisted;
            publicVariable QMOD(MODCONFLICTS_UNLISTED);
        };
        private _names = (_found apply { getText (_cfgRoot >> _x >> "name") }) + (_unlisted apply { _x select 0 });
        ["ALiVE mod conflicts: setting %1; AI mods found: %2", _mode, if (_names isEqualTo []) then { "none" } else { _names joinString ", " }] call ALiVE_fnc_dump;
        if (!isServer) then { [_found + (_serverFound - _found)] call _fnc_guardLists };

        // Notifications. Admins (and a single-player or hosted game) hear about the server's mods once; a player
        // whose own machine loads a listed mod the server doesn't hears about that one, as it acts on AI local to him.
        if (hasInterface && {_mode != "OFF"}) then {
            private _fnc_line = {
                private _cfg = _cfgRoot >> _this;
                format ["<br/>%1: %2.", getText (_cfg >> "name"), getText (_cfg >> "effect")]
            };
            waitUntil { sleep 1; !isNull player };
            sleep 20;
            private _isAdmin = isServer || {serverCommandAvailable "#kick"};
            private _serverUnlisted = missionNamespace getVariable [QMOD(MODCONFLICTS_UNLISTED), []];
            if (_isAdmin && {_serverFound isNotEqualTo [] || {_serverUnlisted isNotEqualTo []}}) then {
                private _text = "Mods on the server that change ALiVE's AI:" + ((_serverFound apply { _x call _fnc_line }) joinString "")
                    + ((_serverUnlisted apply { format ["<br/>%1: not on ALiVE's list, but it changes how soldiers fight (%2). If AI misbehaves, test without it.", _x select 0, _x select 1] }) joinString "")
                    + (switch (_mode) do {
                        case "GUARD": { "<br/>The mission's mod setting is Guard: ALiVE keeps its own AI out of them where the mod allows it." };
                        case "INTEGRATE": {
                            // only said when LAMBS is really running ALiVE's groups (set by ALiVE_fnc_lambs on the server)
                            if (missionNamespace getVariable [QMOD(lambs_on), false]) then {
                                "<br/>The mission's mod setting is Integrate: LAMBS Danger fights ALiVE's ground groups under ALiVE's orders; ALiVE keeps its AI out of the others where the mod allows it."
                            } else {
                                "<br/>The mission's mod setting is Integrate, but LAMBS Danger is not running on the server, so it works as Guard: ALiVE keeps its own AI out of them where the mod allows it."
                            }
                        };
                        default { "<br/>The mission's mod setting is Warn: ALiVE's AI is left to them." };
                    });
                ["ALiVE", _text] call ALIVE_fnc_sendHint;
            };
            // every other player on a dedicated server: one short line, so it reaches bug reports
            if (!_isAdmin && {isMultiplayer} && {_serverFound isNotEqualTo [] || {_serverUnlisted isNotEqualTo []}}) then {
                private _all = (_serverFound apply { getText (_cfgRoot >> _x >> "name") }) + (_serverUnlisted apply { _x select 0 });
                ["ALiVE", format ["This server runs mods that change ALiVE's AI (%1). Mention them in any bug report.", _all joinString ", "]] call ALIVE_fnc_sendHint;
            };
            private _ownOnly = _found - _serverFound;
            if (!isServer && {_ownOnly isNotEqualTo []}) then {
                private _text = "Your game loads mods the server doesn't, which can change the AI your machine runs:" + ((_ownOnly apply { _x call _fnc_line }) joinString "")
                    + "<br/>Unload them for this mission to play it as it was made.";
                ["ALiVE", _text] call ALIVE_fnc_sendHint;
            };
        };
    };

    case "guard": {
        _args params [["_group", grpNull], ["_role", ""]];
        if (isNull _group || {!((missionNamespace getVariable [QMOD(MODCONFLICTS_MODE), "GUARD"]) in ["GUARD", "INTEGRATE"])}) exitWith {};
        private _guard = missionNamespace getVariable [QMOD(MODCONFLICTS_GUARD), [[], [], []]];
        private _vehicleVars = missionNamespace getVariable [QMOD(MODCONFLICTS_VEHICLE), []];
        if (_guard isEqualTo [[], [], []] && {_vehicleVars isEqualTo []}) exitWith {};
        // a group a player leads is his, not ALiVE's
        if (isPlayer leader _group) exitWith {};
        // Integrate: a profiled group is left to the integrated mod, which ALiVE_fnc_lambs sets up once the group is built
        private _skip = [];
        if (_role == "PROFILE" && {["active"] call ALiVE_fnc_lambs}) then {
            _skip = (missionNamespace getVariable [QMOD(MODCONFLICTS_INTEGRATE), [[], [], []]]) select 0;
            _group setVariable [QMOD(lambs_run), true, true];
        };
        { if !(_x in _skip) then { _group setVariable [_x, true, true] } } forEach (_guard select 0);
        { ["unit", [_x]] call ALiVE_fnc_modConflicts } forEach units _group;
        // the vehicles its soldiers are already in: combat support, roadblocks and CQB crew a vehicle, then guard
        // the crew's group
        if (_vehicleVars isNotEqualTo []) then {
            private _vehicles = ((units _group) apply { vehicle _x }) select { !(_x isKindOf "CAManBase") };
            { ["vehicle", [_x]] call ALiVE_fnc_modConflicts } forEach (_vehicles arrayIntersect _vehicles);
        };
        // VCOM starts its squad script every 10 s on each group not on its active list, and the script sets the
        // group to YELLOW before it reads Vcm_Disable and stops. That undid every hold-fire (BLUE) ALiVE gives, on
        // artillery batteries and transport crews alike. A group on the list is never started, so it goes on it.
        // One extra entry: a script already running for the group takes one entry off as it stops.
        if ("Vcm_Disable" in (_guard select 0) && {!isNil "VcmAI_ActiveList"} && {!(_group getVariable ["ALiVE_vcomListed", false])}) then {
            _group setVariable ["ALiVE_vcomListed", true];
            VcmAI_ActiveList pushBack _group;
        };
    };

    case "unit": {
        _args params [["_unit", objNull]];
        if (isNull _unit || {isPlayer _unit} || {!((missionNamespace getVariable [QMOD(MODCONFLICTS_MODE), "GUARD"]) in ["GUARD", "INTEGRATE"])}) exitWith {};
        private _guard = missionNamespace getVariable [QMOD(MODCONFLICTS_GUARD), [[], [], []]];
        // a soldier of a group left to the integrated mod is left to it too
        private _skip = [[], [], []];
        if ((group _unit) getVariable [QMOD(lambs_run), false]) then {
            _skip = missionNamespace getVariable [QMOD(MODCONFLICTS_INTEGRATE), [[], [], []]];
        };
        { if !(_x in (_skip select 1)) then { _unit setVariable [_x, true, true] } } forEach (_guard select 1);
        if ((_guard select 2) isNotEqualTo [] && {!isNil "ALiVE_fnc_AIBehaviour"} && {["setting", ["behaviourEnabled", false]] call ALiVE_fnc_AIBehaviour}) then {
            { if !(_x in (_skip select 2)) then { _unit setVariable [_x, true, true] } } forEach (_guard select 2);
        };
    };

    case "vehicle": {
        _args params [["_vehicle", objNull]];
        if (isNull _vehicle || {!((missionNamespace getVariable [QMOD(MODCONFLICTS_MODE), "GUARD"]) in ["GUARD", "INTEGRATE"])}) exitWith {};
        // a vehicle with a player aboard is his, not ALiVE's
        if ((crew _vehicle) findIf { isPlayer _x } >= 0) exitWith {};
        { _vehicle setVariable [_x, true, true] } forEach (missionNamespace getVariable [QMOD(MODCONFLICTS_VEHICLE), []]);
    };
};

if (isNil "_result") then { nil } else { _result };
