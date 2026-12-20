#include "\x\alive\addons\sys_zeus\script_component.hpp"
SCRIPT(zeusServer);

/* ----------------------------------------------------------------------------
Function: ALiVE_fnc_zeusServer

Description:
Server: what each ALiVE Zeus module does. Reached only through ALiVE_fnc_zeusRequest, which
has checked the Zeus. Each module checks the ALiVE module it needs is in the mission and tells
the Zeus when it isn't, and replies with what it did.

Parameters:
String - the module
Array - its arguments
Object - the Zeus player

Returns:
nothing

Author:
Jman
---------------------------------------------------------------------------- */

// Only ALiVE_fnc_zeusRequest may call this, and it sets _ALiVE_zeusCaller first. No CfgRemoteExec
// ships, so a client could otherwise call it straight, or bounce it off the server with a
// remoteExec of remoteExec; checking where the call came from would let the bounce through
if (isNil "_ALiVE_zeusCaller") exitWith {};
if (!isServer) exitWith {};

params [
    ["_action", "", [""]],
    ["_args", [], [[]]],
    ["_caller", objNull, [objNull]]
];

if (isNull _caller) exitWith {};

private _reply = {
    params ["_key", ["_fmt", []]];
    [_key, _fmt] remoteExecCall ["ALiVE_fnc_zeusFeedback", _caller];
};

// The nearest living player within range who isn't a Zeus, or objNull. A Zeus is only a target with
// Solo Test on, so one Zeus can try the modules alone (NeisAEL, 29 Oct): the IED module's own bomber
// leaves out anyone with Zeus and deletes itself with no one left
private _nearestVictim = {
    params ["_at", "_range"];
    private _near = allPlayers select {
        alive _x && {((missionNamespace getVariable ["ALiVE_zeusSoloTest", false]) || {isNull (getAssignedCuratorLogic _x)})} && {(vehicle _x) distance2D _at < _range}
    };
    if (_near isEqualTo []) exitWith { objNull };
    ([_near, [], { (vehicle _x) distance2D _at }, "ASCEND"] call BIS_fnc_sortBy) select 0
};

private _profilesReady = {
    (missionNamespace getVariable ["ALIVE_profileSystemInit", false]) && {!isNil "ALIVE_profileHandler"}
};

// "WEST", "EAST" or "GUER" (or "CIV") from a side or the name of one
private _sideText = {
    private _s = if (_this isEqualType west) then { str _this } else { toUpper _this };
    if (_s in ["RESISTANCE", "INDEPENDENT"]) then { "GUER" } else { _s }
};

private _sideName = {
    localize (switch (_this) do { case "WEST": {"STR_ALIVE_ZEUS_SIDE_WEST"}; case "EAST": {"STR_ALIVE_ZEUS_SIDE_EAST"}; case "CIV": {"STR_ALIVE_ZEUS_SIDE_CIV"}; default {"STR_ALIVE_ZEUS_SIDE_GUER"} })
};

// The side of the nearest player who isn't a Zeus or a civilian, or "" with none: who a plain
// module works for when it can't ask
private _playerSideNear = {
    params ["_at"];
    private _near = allPlayers select { alive _x && {((missionNamespace getVariable ["ALiVE_zeusSoloTest", false]) || {isNull (getAssignedCuratorLogic _x)})} && {side group _x != civilian} };
    if (_near isEqualTo []) exitWith { "" };
    (side group (([_near, [], { (vehicle _x) distance2D _at }, "ASCEND"] call BIS_fnc_sortBy) select 0)) call _sideText
};

// The name of the town nearest the spot, or its grid with none named near
private _townName = {
    params ["_at"];
    private _name = if (!isNil "ALIVE_fnc_taskGetNearestLocationName") then { [_at] call ALIVE_fnc_taskGetNearestLocationName } else { "" };
    if (isNil "_name" || {!(_name isEqualType "")} || {_name == ""}) then {
        private _locs = (nearestLocations [_at, ["NameCityCapital", "NameCity", "NameVillage", "NameLocal"], 2000]) select { text _x != "" };
        _name = if (_locs isEqualTo []) then { mapGridPosition _at } else { text (_locs select 0) };
    };
    _name
};

switch (_action) do {

    // Saves once now, as the "now" autosave does; only with the Data module on local persistence
    case "save": {
        if (isNil "ALiVE_SYS_DATA_SOURCE" || {ALiVE_SYS_DATA_SOURCE != "pns"}) exitWith {
            ["STR_ALIVE_ZEUS_NEED_PNS"] call _reply;
        };
        "now" call ALiVE_fnc_AUTOSAVE_PNS;
        ["STR_ALIVE_ZEUS_SAVE_DONE"] call _reply;
    };

    // Profile debug markers on or off, for everyone, as the admin action does
    // A Zeus testing alone becomes a target for the modules, until it's placed again
    case "soloTest": {
        private _on = !(missionNamespace getVariable ["ALiVE_zeusSoloTest", false]);
        missionNamespace setVariable ["ALiVE_zeusSoloTest", _on, true];
        [["STR_ALIVE_ZEUS_SOLOTEST_OFF", "STR_ALIVE_ZEUS_SOLOTEST_ON"] select _on] call _reply;
    };

    case "debug": {
        if (isNil "ALIVE_profileHandler") exitWith {
            ["STR_ALIVE_ZEUS_NEED_PROFILES"] call _reply;
        };
        ["profiles"] call ALIVE_fnc_debugHandler;
        private _on = [ALIVE_profileHandler, "debug"] call ALIVE_fnc_profileHandler;
        [["STR_ALIVE_ZEUS_DEBUG_OFF", "STR_ALIVE_ZEUS_DEBUG_ON"] select _on] call _reply;
    };

    // The enemy within 150 m of the spot become known to the side's AI Commanders for 30 minutes,
    // as a player's spot report does. An empty side tells every side with an AI Commander
    case "spotReport": {
        _args params [["_position", [], [[]]], ["_side", "", [""]]];
        if (count _position < 2) exitWith {};
        if !(call _profilesReady) exitWith {
            ["STR_ALIVE_ZEUS_NEED_PROFILES"] call _reply;
        };
        private _sides = [];
        {
            private _s = [_x, "side", ""] call ALiVE_fnc_HashGet;
            if (_s in ["RESISTANCE", "INDEPENDENT"]) then { _s = "GUER" };
            if (_s != "" && {!(_s in _sides)} && {_side == "" || {_s == _side}}) then { _sides pushBack _s };
        } forEach (missionNamespace getVariable ["OPCOM_instances", []]);
        if (_sides isEqualTo []) exitWith {
            ["STR_ALIVE_ZEUS_NEED_COMMANDER"] call _reply;
        };
        { ["report", _x, [_position]] call ALIVE_fnc_taskKnownEnemy } forEach _sides;
        private _names = _sides apply { localize (switch (_x) do { case "WEST": {"STR_ALIVE_ZEUS_SIDE_WEST"}; case "EAST": {"STR_ALIVE_ZEUS_SIDE_EAST"}; default {"STR_ALIVE_ZEUS_SIDE_GUER"} }) };
        ["STR_ALIVE_ZEUS_SPOTREPORT_DONE", [_names joinString ", ", mapGridPosition _position]] call _reply;
    };

    // The group becomes ALiVE profiles, so it spawns and despawns with the rest, and an AI
    // Commander with its faction takes it on. Its men are made again, so Zeus has to pick them
    // up anew
    case "handGroup": {
        _args params [["_group", grpNull, [grpNull]]];
        if (isNull _group || {(units _group) findIf {alive _x} == -1}) exitWith {
            ["STR_ALIVE_ZEUS_NEED_UNIT"] call _reply;
        };
        if ((units _group) findIf {isPlayer _x} > -1) exitWith {
            ["STR_ALIVE_ZEUS_HANDGROUP_PLAYERS"] call _reply;
        };
        // what the profiler leaves alone: civilians, ALiVE's own civilians, crowds and support crews
        if (side _group == civilian || {((leader _group) getVariable ["agentID", ""]) != ""} || {_group getVariable ["ALIVE_profileIgnore", false]}) exitWith {
            ["STR_ALIVE_ZEUS_HANDGROUP_CANT"] call _reply;
        };
        // Riding in a vehicle another group crews: profiling deletes the vehicle, and that crew
        // with it
        if ((units _group) findIf { vehicle _x != _x && {(crew vehicle _x) findIf {group _x != _group} > -1} } > -1) exitWith {
            ["STR_ALIVE_ZEUS_HANDGROUP_SHARED"] call _reply;
        };
        if ((leader _group) getVariable ["profileID", ""] != "") exitWith {
            ["STR_ALIVE_ZEUS_HANDGROUP_ALREADY"] call _reply;
        };
        if !(call _profilesReady) exitWith {
            ["STR_ALIVE_ZEUS_NEED_PROFILES"] call _reply;
        };
        private _faction = faction (leader _group);
        private _created = ([false, [_group], []] call ALIVE_fnc_createProfilesFromUnitsRuntime) select 0;
        if (_created isEqualTo []) exitWith {
            ["STR_ALIVE_ZEUS_HANDGROUP_FAILED"] call _reply;
        };
        private _hasCommander = (missionNamespace getVariable ["OPCOM_instances", []]) findIf {
            (toLower _faction) in (([_x, "factions", []] call ALiVE_fnc_HashGet) apply { toLower _x })
        } > -1;
        [["STR_ALIVE_ZEUS_HANDGROUP_NOCOMMANDER", "STR_ALIVE_ZEUS_HANDGROUP_DONE"] select _hasCommander, [_faction]] call _reply;
    };

    // An ALiVE suicide bomber, with the IED module's vest, goes for the nearest player within
    // 300 m who isn't a Zeus. With no one there it would be made and deleted, so it isn't made
    case "bomber": {
        _args params [["_position", [], [[]]], ["_faction", "", [""]], ["_radius", 50, [0]]];
        if (count _position < 2) exitWith {};
        if (isNil "ALiVE_mil_IED") exitWith {
            ["STR_ALIVE_ZEUS_NEED_IED"] call _reply;
        };
        if (_faction == "") then { _faction = ALiVE_mil_IED getVariable ["bomberFaction", "CIV_F"] };
        if !(isClass (configFile >> "CfgFactionClasses" >> _faction)) exitWith {
            ["STR_ALIVE_ZEUS_BAD_FACTION", [_faction]] call _reply;
        };
        _radius = (_radius max 20) min 200;
        private _victim = [_position, 300] call _nearestVictim;
        if (isNull _victim) exitWith {
            ["STR_ALIVE_ZEUS_BOMBER_NOVICTIM"] call _reply;
        };
        [[_position, _radius, _faction], [_victim], true] call ALIVE_fnc_createBomber;
        ["STR_ALIVE_ZEUS_BOMBER_DONE", [name _victim]] call _reply;
    };

    // The man the module was placed on becomes the bomber, vest and all, and goes for the nearest
    // player within 300 m who isn't a Zeus. A man the Zeus placed belongs to the Zeus's machine,
    // and the vest goes on only where he is local, so the server takes his group first
    case "convertBomber": {
        _args params [["_unit", objNull, [objNull]]];
        if (isNull _unit || {!alive _unit} || {!(_unit isKindOf "CAManBase")} || {isPlayer _unit} || {vehicle _unit != _unit}) exitWith {
            ["STR_ALIVE_ZEUS_NEED_PERSON"] call _reply;
        };
        // not a player's squadmate, a soldier ALiVE holds as a profile or one of its civilians
        if ((units group _unit) findIf {isPlayer _x} > -1 || {(_unit getVariable ["profileID", ""]) != ""} || {(_unit getVariable ["agentID", ""]) != ""}) exitWith {
            ["STR_ALIVE_ZEUS_BOMBER_NOT_HIM"] call _reply;
        };
        if (isNil "ALiVE_mil_IED") exitWith {
            ["STR_ALIVE_ZEUS_NEED_IED"] call _reply;
        };
        private _victim = [getPosATL _unit, 300] call _nearestVictim;
        if (isNull _victim) exitWith {
            ["STR_ALIVE_ZEUS_BOMBER_NOVICTIM"] call _reply;
        };
        [_unit, _victim, _caller] spawn {
            params ["_unit", "_victim", "_caller"];
            if (!local _unit) then {
                (group _unit) setGroupOwner 2;
                private _until = time + 5;
                waitUntil { sleep 0.1; local _unit || {time > _until} };
            };
            if (!local _unit || {!alive _unit}) exitWith {
                ["STR_ALIVE_ZEUS_CONVERT_FAILED"] remoteExecCall ["ALiVE_fnc_zeusFeedback", _caller];
            };
            [_unit, [_victim], true] call ALIVE_fnc_createBomber;
            ["STR_ALIVE_ZEUS_CONVERT_DONE", [name _victim]] remoteExecCall ["ALiVE_fnc_zeusFeedback", _caller];
        };
    };

    // Placed on a car: it's rigged to go off when it's hit hard or blown up, whatever its side.
    // On the ground: a car bomb starts from a clear road within 300 m of the spot and drives at
    // the nearest player within 1.5 km who isn't a Zeus, the IED module's driven car bomb
    case "carBomb": {
        _args params [["_position", [], [[]]], ["_car", objNull, [objNull]], ["_faction", "", [""]]];
        if (count _position < 2) exitWith {};
        if (isNil "ALiVE_mil_IED") exitWith {
            ["STR_ALIVE_ZEUS_NEED_IED"] call _reply;
        };
        if (!isNull _car) exitWith {
            if (!alive _car || {!(_car isKindOf "LandVehicle")} || {(crew _car) findIf {isPlayer _x} > -1}) exitWith {
                ["STR_ALIVE_ZEUS_CARBOMB_BADCAR"] call _reply;
            };
            // The IED module marks a rigged car with this (QUOTE(ADDON(VBIED)) in mil_ied)
            if (_car getVariable ["ALiVE_mil_ied(VBIED)", false]) exitWith {
                ["STR_ALIVE_ZEUS_CARBOMB_ALREADY"] call _reply;
            };
            [_car, 100, true] call ALiVE_fnc_createVBIED;
            ["STR_ALIVE_ZEUS_CARBOMB_RIGGED"] call _reply;
        };
        if (_faction == "") then { _faction = ALiVE_mil_IED getVariable ["bomberFaction", "CIV_F"] };
        if !(isClass (configFile >> "CfgFactionClasses" >> _faction)) exitWith {
            ["STR_ALIVE_ZEUS_BAD_FACTION", [_faction]] call _reply;
        };
        private _victim = [_position, 1500] call _nearestVictim;
        if (isNull _victim) exitWith {
            ["STR_ALIVE_ZEUS_CARBOMB_NOVICTIM"] call _reply;
        };
        private _driver = [_position, _victim, _faction] call ALIVE_fnc_createDrivenVBIED;
        if (isNull _driver) exitWith {
            ["STR_ALIVE_ZEUS_CARBOMB_FAILED", [_faction]] call _reply;
        };
        ["STR_ALIVE_ZEUS_BOMBER_DONE", [name _victim]] call _reply;
    };

    // One IED exactly on the spot, or several spread over the radius where the IED module would
    // put them (roads, buildings), each armed as the module arms its own. Kept under a name of
    // their own in the module's store, so a disarm or removal finds them like any other
    case "ied": {
        _args params [["_position", [], [[]]], ["_count", 1, [0]], ["_radius", 0, [0]]];
        if (count _position < 2) exitWith {};
        if (isNil "ALiVE_mil_IED" || {isNil "ALiVE_mil_ied_STORE"}) exitWith {
            ["STR_ALIVE_ZEUS_NEED_IED"] call _reply;
        };
        _count = (round _count max 1) min 10;
        // A name not already in the store: a persistent mission loads the earlier ones back
        // into it, and createIED rebuilds whatever a name already holds instead of placing anew
        private _stored = [ALiVE_mil_ied_STORE, "IEDs"] call ALiVE_fnc_hashGet;
        private _town = "";
        while {_town == "" || {_town in (_stored select 1)}} do {
            ALiVE_zeus_iedPlaced = (missionNamespace getVariable ["ALiVE_zeus_iedPlaced", 0]) + 1;
            _town = format ["ZEUS_%1", ALiVE_zeus_iedPlaced];
        };
        if (_count == 1) then {
            [_position, 20, _town, 1, [_position]] call ALIVE_fnc_createIED;
        } else {
            [_position, (_radius max 20) min 500, _town, _count] call ALIVE_fnc_createIED;
        };
        private _made = count (([[ALiVE_mil_ied_STORE, "IEDs"] call ALiVE_fnc_hashGet, _town, [] call ALiVE_fnc_hashCreate] call ALiVE_fnc_hashGet) select 1);
        if (_made == 0) exitWith {
            ["STR_ALIVE_ZEUS_IED_NONE"] call _reply;
        };
        ["STR_ALIVE_ZEUS_IED_DONE", [_made]] call _reply;
    };

    // A squad of the nearest hostile force comes in on the players within 300 m who aren't a
    // Zeus, as after an IED blast. It needs a hostile ALiVE group within 3 km to draw from
    case "iedAmbush": {
        _args params [["_position", [], [[]]]];
        if (count _position < 2) exitWith {};
        if (isNil "ALiVE_mil_IED") exitWith {
            ["STR_ALIVE_ZEUS_NEED_IED"] call _reply;
        };
        if !(call _profilesReady) exitWith {
            ["STR_ALIVE_ZEUS_NEED_PROFILES"] call _reply;
        };
        private _targets = allPlayers select {
            alive _x && {((missionNamespace getVariable ["ALiVE_zeusSoloTest", false]) || {isNull (getAssignedCuratorLogic _x)})} && {(vehicle _x) distance2D _position < 300}
        };
        if (_targets isEqualTo []) exitWith {
            ["STR_ALIVE_ZEUS_AMBUSH_NOTARGET"] call _reply;
        };
        [_position, _targets] call ALiVE_fnc_IEDAmbush;
        ["STR_ALIVE_ZEUS_AMBUSH_DONE"] call _reply;
    };

    // An ALiVE group of the chosen faction, made as a profile on the spot: it spawns and despawns
    // with the rest, and an AI Commander with its faction can give it orders
    case "spawnGroup": {
        _args params [["_position", [], [[]]], ["_faction", "", [""]], ["_group", "", [""]]];
        if (count _position < 2) exitWith {};
        if (_group == "") exitWith { ["STR_ALIVE_ZEUS_SPAWNGROUP_FAILED", [""]] call _reply };
        if !(call _profilesReady) exitWith {
            ["STR_ALIVE_ZEUS_NEED_PROFILES"] call _reply;
        };
        // An unknown faction or group makes nothing and says so below
        private _created = [_group, _position, 0, false, _faction, false, false, "AWARE"] call ALIVE_fnc_createProfilesFromGroupConfig;
        if (_created isEqualTo []) exitWith {
            ["STR_ALIVE_ZEUS_SPAWNGROUP_FAILED", [_group]] call _reply;
        };
        private _hasCommander = (missionNamespace getVariable ["OPCOM_instances", []]) findIf {
            (toLower _faction) in (([_x, "factions", []] call ALiVE_fnc_HashGet) apply { toLower _x })
        } > -1;
        [["STR_ALIVE_ZEUS_SPAWNGROUP_NOCOMMANDER", "STR_ALIVE_ZEUS_SPAWNGROUP_DONE"] select _hasCommander, [_faction]] call _reply;
    };

    // Despawn: the group goes back to being virtual, and comes back when a player or the Zeus
    // camera is near enough. Delete: the group and its profile are gone from the mission
    case "removeGroup": {
        _args params [["_unit", objNull, [objNull]], ["_how", "despawn", [""]]];
        if (isNull _unit) exitWith {
            ["STR_ALIVE_ZEUS_NEED_UNIT"] call _reply;
        };
        if !(call _profilesReady) exitWith {
            ["STR_ALIVE_ZEUS_NEED_PROFILES"] call _reply;
        };
        private _id = (leader group _unit) getVariable ["profileID", ""];
        if (_id == "") then { _id = _unit getVariable ["profileID", ""] };
        private _profile = if (_id == "") then { nil } else { [ALIVE_profileHandler, "getProfile", _id] call ALIVE_fnc_profileHandler };
        if (isNil "_profile" || {([_profile, "type", ""] call ALIVE_fnc_hashGet) != "entity"} || {(units group _unit) findIf {isPlayer _x} > -1}) exitWith {
            ["STR_ALIVE_ZEUS_NOT_PROFILE"] call _reply;
        };
        // Delete takes the group's own vehicles too, unless another group rides in them
        if (_how == "delete") exitWith {
            private _linked = ([_profile] call ALIVE_fnc_vehicleAssignmentsGetLinkedProfiles) select 2;
            private _vehicles = _linked select { ([_x, "type", ""] call ALIVE_fnc_hashGet) == "vehicle" };
            private _others = _linked select { ([_x, "type", ""] call ALIVE_fnc_hashGet) == "entity" && {([_x, "profileID", ""] call ALIVE_fnc_hashGet) != _id} };
            [_profile, "destroy"] call ALIVE_fnc_profileEntity;
            if (_others isEqualTo []) then {
                { [_x, "destroy"] call ALIVE_fnc_profileVehicle } forEach _vehicles;
            };
            ["STR_ALIVE_ZEUS_REMOVE_DELETED"] call _reply;
        };
        [_profile, "despawn"] call ALIVE_fnc_profileEntity;
        ["STR_ALIVE_ZEUS_REMOVE_DESPAWNED"] call _reply;
    };

    // The side's AI Commanders take the spot as an objective, first in line, as when a player marks
    // one with Command: "take" sends them to attack it, "hold" to keep it. An insurgent commander
    // works from its towns, so it isn't given one
    case "objective": {
        _args params [["_position", [], [[]]], ["_side", "", [""]], ["_intent", "take", [""]]];
        if (count _position < 2) exitWith {};
        _intent = toLower _intent;
        if !(_intent in ["take", "hold", "recon", "sad", "ambush"]) then { _intent = "take" };
        if (_side == "") then { _side = [_position] call _playerSideNear };
        if (_side == "") exitWith {
            ["STR_ALIVE_ZEUS_NEED_SIDE"] call _reply;
        };
        private _all = (missionNamespace getVariable ["OPCOM_instances", []]) select {
            (([_x, "side", ""] call ALiVE_fnc_HashGet) call _sideText) == _side
        };
        if (_all isEqualTo []) exitWith {
            ["STR_ALIVE_ZEUS_NEED_COMMANDER"] call _reply;
        };
        private _opcoms = _all select { ([_x, "controltype", ""] call ALiVE_fnc_HashGet) != "asymmetric" };
        if (_opcoms isEqualTo []) exitWith {
            ["STR_ALIVE_ZEUS_OBJECTIVE_ASYM"] call _reply;
        };
        // recon, search and destroy or an ambush: one group sent by the first of the side's commanders that has one
        // free, with the tablet's own checks but no cooldown (a handler of Zeus's own keeps its times)
        if (_intent in ["recon", "sad", "ambush"]) exitWith {
            // zeusRequest has checked this Zeus, so the command handler takes the call (its creation included)
            private _ALiVE_scomTabletCaller = _caller;
            if (isNil "ALiVE_zeus_cmdHandler") then {
                ALiVE_zeus_cmdHandler = [nil, "create"] call ALIVE_fnc_commandHandler;
                // no "init": it waits for the profile system, and this runs unscheduled (as the picture order's handler)
                [ALiVE_zeus_cmdHandler, "playerObjectiveCooldown", 0] call ALiVE_fnc_hashSet;
                [ALiVE_zeus_cmdHandler, "playerObjectiveCooldowns", [] call ALIVE_fnc_hashCreate] call ALiVE_fnc_hashSet;
            };
            private _r = [false, "nocommander", "No commander to take it"];
            {
                _r = [ALiVE_zeus_cmdHandler, "opsAddObjectiveFor", [_x, _position, _intent, "ZEUS_" + _side, "zeus"]] call ALiVE_fnc_commandHandler;
                if (_r select 0) exitWith {};
            } forEach _opcoms;
            ["ALiVE Zeus - %1 asked %2 for %3 at %4: %5", name _caller, _side, _intent, mapGridPosition _position, _r select 2] call ALiVE_fnc_dump;
            if !(_r select 0) exitWith { ["STR_ALIVE_ZEUS_ORDER_REFUSED", [_side call _sideName, _r select 2]] call _reply };
            if (!isNil "ALIVE_commandHandler") then {
                [ALIVE_commandHandler, "cmdSideNotify", [_side, format ["Zeus: %1 at grid %2.", ["recon", "search and destroy", "ambush"] select (["recon", "sad", "ambush"] find _intent), mapGridPosition _position], _position]] call ALiVE_fnc_commandHandler;
            };
            ["STR_ALIVE_ZEUS_ORDER_DONE", [_side call _sideName, _r select 2]] call _reply;
        };
        ALiVE_zeus_objectiveCount = (missionNamespace getVariable ["ALiVE_zeus_objectiveCount", 0]) + 1;
        private _sides = [];
        {
            private _opcomID = [_x, "opcomID", ""] call ALiVE_fnc_HashGet;
            // The time keeps the id apart from one set earlier in a long session; serverTime starts again with the
            // server, so an id an objective kept across a save already has is skipped
            private _id = format ["%1_zeus_obj_%2_%3", _opcomID, round serverTime, ALiVE_zeus_objectiveCount];
            private _byID = [_x, "objectivesByID", createHashMap] call ALiVE_fnc_HashGet;
            while {_id in _byID} do {
                ALiVE_zeus_objectiveCount = ALiVE_zeus_objectiveCount + 1;
                _id = format ["%1_zeus_obj_%2_%3", _opcomID, round serverTime, ALiVE_zeus_objectiveCount];
            };
            private _objective = [_x, "addObjective", [_id, _position, 100, "custom", 100, ["unassigned", "attack"] select (_intent == "take"), "none", _opcomID, true, true]] call ALiVE_fnc_OPCOM;
            if (!isNil "_objective") then {
                [_objective, "playerIntent", _intent] call ALiVE_fnc_hashSet;
                // Zeus's own: outside the players' cap, and only Zeus cancels it
                [_objective, "issuedBy", "zeus"] call ALiVE_fnc_hashSet;
                private _s = ([_x, "side", ""] call ALiVE_fnc_HashGet) call _sideText;
                if !(_s in _sides) then { _sides pushBack _s };
            };
        } forEach _opcoms;
        if (_sides isEqualTo []) exitWith {
            ["STR_ALIVE_ZEUS_OBJECTIVE_FAILED"] call _reply;
        };
        if (!isNil "ALIVE_commandHandler") then {
            // zeusRequest has checked this Zeus, so the command handler takes the call
            private _ALiVE_scomTabletCaller = _caller;
            { [ALIVE_commandHandler, "cmdSideNotify", [_x, format ["Zeus: %1 at grid %2.", _intent, mapGridPosition _position], _position]] call ALiVE_fnc_commandHandler } forEach _sides;
        };
        [["STR_ALIVE_ZEUS_OBJECTIVE_HOLD", "STR_ALIVE_ZEUS_OBJECTIVE_TAKE"] select (_intent == "take"), [(_sides apply { _x call _sideName }) joinString ", ", mapGridPosition _position]] call _reply;
    };

    // The insurgents' installations near the spot (recruitment HQs, depots, factories, roadblocks,
    // ambushes) are drawn on the map, as when a civilian gives them away, and go in the Intel Log of
    // the side chosen
    case "reveal": {
        _args params [["_position", [], [[]]], ["_radius", 1000, [0]], ["_side", "", [""]]];
        if (count _position < 2) exitWith {};
        _radius = (_radius max 100) min 5000;
        private _insurgents = (missionNamespace getVariable ["OPCOM_instances", []]) select { ([_x, "controltype", ""] call ALiVE_fnc_HashGet) == "asymmetric" };
        if (_insurgents isEqualTo []) exitWith {
            ["STR_ALIVE_ZEUS_REVEAL_NOINSURGENTS"] call _reply;
        };
        private _found = 0;
        {
            {
                private _objective = _x;
                private _center = [_objective, "center", [0,0,0]] call ALiVE_fnc_HashGet;
                if (_center distance2D _position < _radius && {["factory", "HQ", "ambush", "depot", "sabotage", "ied", "suicide", "roadblocks"] findIf {
                    private _v = [_objective, _x, []] call ALiVE_fnc_HashGet;
                    (_v isEqualType [] && {count _v > 0}) || {_v isEqualType objNull && {!isNull _v}}
                } > -1}) then { _found = _found + 1 };
            } forEach ([_x, "objectives", []] call ALiVE_fnc_HashGet);
        } forEach _insurgents;
        if (_found == 0) exitWith {
            ["STR_ALIVE_ZEUS_REVEAL_NONE", [_radius]] call _reply;
        };
        // Once for each insurgent side, so only insurgent commanders' towns are drawn
        private _insurgentSides = [];
        {
            private _s = ([_x, "side", ""] call ALiVE_fnc_HashGet) call _sideText;
            if !(_s in _insurgentSides) then { _insurgentSides pushBack _s };
        } forEach _insurgents;
        { [_position, _radius, [_x] call ALiVE_fnc_sideTextToObject, _side, "Zeus", ""] call ALIVE_fnc_OPCOMToggleInstallations } forEach _insurgentSides;
        ["STR_ALIVE_ZEUS_REVEAL_DONE", [_found, _radius]] call _reply;
    };

    // The insurgents' recruitment HQs, IED factories and weapons depots near the spot are disabled, as
    // when a player dismantles one (ALiVE_fnc_INS_disableBuildingInstallations): each comes off its
    // town's list, so it stays gone after a save and load. The Zeus is not named as the one who did it.
    // A building is only marked with its installations once they are set up round a player, so one
    // with nobody near is marked here first from its town's list, as that set-up marks it
    case "disableInstallations": {
        _args params [["_position", [], [[]]], ["_radius", 100, [0]]];
        if (count _position < 2) exitWith {};
        _radius = (_radius max 25) min 1000;
        private _insurgents = (missionNamespace getVariable ["OPCOM_instances", []]) select { ([_x, "controltype", ""] call ALiVE_fnc_HashGet) == "asymmetric" };
        if (_insurgents isEqualTo []) exitWith {
            ["STR_ALIVE_ZEUS_REVEAL_NOINSURGENTS"] call _reply;
        };
        if (isNil "ALiVE_fnc_INS_registerInstallationOnBuilding") then { call ALiVE_fnc_INS_helpers };
        private _buildings = [];
        {
            private _handler = _x;
            {
                private _objective = _x;
                private _objectiveID = [_objective, "objectiveID", ""] call ALiVE_fnc_HashGet;
                {
                    _x params ["_key", "_var", "_disabledVar"];
                    private _stored = [_objective, _key, []] call ALiVE_fnc_HashGet;
                    if ((_stored isEqualType [] && {_stored isNotEqualTo []}) || {_stored isEqualType objNull && {!isNull _stored}}) then {
                        private _building = [_handler, "convertObject", _stored] call ALiVE_fnc_OPCOM;
                        if (!isNull _building && {alive _building} && {_building distance2D _position < _radius}) then {
                            [_building, _var, _objectiveID, _disabledVar] call ALiVE_fnc_INS_registerInstallationOnBuilding;
                            _buildings pushBackUnique _building;
                        };
                    };
                } forEach [
                    ["factory", "ALiVE_mil_OPCOM_factory", "ALiVE_MIL_OPCOM_FACTORY_DISABLED"],
                    ["HQ", "ALiVE_mil_OPCOM_HQ", "ALiVE_MIL_OPCOM_HQ_DISABLED"],
                    ["depot", "ALiVE_mil_OPCOM_depot", "ALiVE_MIL_OPCOM_DEPOT_DISABLED"]
                ];
            } forEach ([_handler, "objectives", []] call ALiVE_fnc_HashGet);
        } forEach _insurgents;
        private _done = 0;
        {
            if (([_x] call ALiVE_fnc_INS_getBuildingInstallations) isNotEqualTo []) then {
                [_x, objNull] call ALiVE_fnc_INS_disableBuildingInstallations;
                _done = _done + 1;
            };
        } forEach _buildings;
        if (_done == 0) exitWith {
            ["STR_ALIVE_ZEUS_DISABLE_NONE", [_radius]] call _reply;
        };
        ["ALiVE Zeus - %1 disabled %2 insurgent installation building(s) within %3 m of %4", name _caller, _done, _radius, mapGridPosition _position] call ALiVE_fnc_dump;
        ["STR_ALIVE_ZEUS_DISABLE_DONE", [_done, _radius]] call _reply;
    };

    // A task for every player of the side, with its marker on the spot, as a player makes one on the
    // tablet. A plain module gives it to the side of the player nearest the spot
    case "createTask": {
        _args params [["_position", [], [[]]], ["_side", "", [""]], ["_title", "", [""]], ["_description", "", [""]]];
        if (count _position < 2) exitWith {};
        if (isNil "ALIVE_taskHandler") exitWith {
            ["STR_ALIVE_ZEUS_NEED_C2ISTAR"] call _reply;
        };
        if (_side == "") then { _side = [_position] call _playerSideNear };
        private _players = allPlayers select { ((missionNamespace getVariable ["ALiVE_zeusSoloTest", false]) || {isNull (getAssignedCuratorLogic _x)}) && {((side group _x) call _sideText) == _side} };
        if (_side == "" || {_players isEqualTo []}) exitWith {
            ["STR_ALIVE_ZEUS_TASK_NOPLAYERS"] call _reply;
        };
        if (_title == "") then { _title = "Zeus" };
        // Given to these players by name: "Side" would hand it only to groups taking automatic orders
        // A new name each time: a player's task list ignores a name it has seen deleted
        private _id = "";
        while { _id == "" || {!isNil {[ALIVE_taskHandler, "getTask", _id] call ALIVE_fnc_taskHandler}} } do {
            ALiVE_zeus_taskCount = (missionNamespace getVariable ["ALiVE_zeus_taskCount", 0]) + 1;
            _id = format ["ZEUS_TASK_%1", ALiVE_zeus_taskCount];
        };
        private _task = [_id, getPlayerUID _caller, _side, _position, faction (_players select 0), _title, _description,
            [_players apply { getPlayerUID _x }, _players apply { name _x }], "Assigned", "Individual", "Y", "None", "PLAYER", false, "", ""];
        [ALIVE_taskHandler, "TASK_CREATE", _task] call ALIVE_fnc_taskHandler;
        ["STR_ALIVE_ZEUS_TASK_DONE", [_title, _side call _sideName]] call _reply;
    };

    // Placed on a player: the task they're on. Placed on the ground: the open task nearest the spot,
    // within 500 m. It ends as the Zeus chose, and one the task generator made is cleared away so the
    // generator moves on, as when its players finish it
    case "closeTask": {
        _args params [["_position", [], [[]]], ["_unit", objNull, [objNull]], ["_state", "Succeeded", [""]]];
        private _outcome = (["Succeeded", "Failed", "Canceled"] findIf { _x == _state }) max 0;
        _state = ["Succeeded", "Failed", "Canceled"] select _outcome;
        if (isNil "ALIVE_taskHandler") exitWith {
            ["STR_ALIVE_ZEUS_NEED_C2ISTAR"] call _reply;
        };
        private _isOpen = { _x isEqualType [] && {count _x > 12} && {!((_x select 8) in ["Succeeded", "Failed", "Canceled"])} };
        private _task = [];
        if (!isNull _unit && {isPlayer _unit}) then {
            private _mine = [ALIVE_taskHandler, "getTasksByPlayer", getPlayerUID _unit] call ALIVE_fnc_taskHandler;
            if (isNil "_mine" || {!(_mine isEqualType [])}) then { _mine = [] };
            _mine = _mine select _isOpen;
            private _i = _mine findIf { (_x select 10) == "Y" };
            if (_i > -1) then { _task = _mine select _i } else { if (count _mine > 0) then { _task = _mine select 0 } };
        } else {
            if (count _position < 2) exitWith {};
            private _all = (([ALIVE_taskHandler, "tasks", ["", [], [], nil]] call ALiVE_fnc_hashGet) select 2) select _isOpen;
            _all = _all select { (_x select 3) isEqualType [] && {count (_x select 3) > 1} && {((_x select 3) distance2D _position) < 500} };
            if (_all isNotEqualTo []) then {
                _task = ([_all, [], { (_x select 3) distance2D _position }, "ASCEND"] call BIS_fnc_sortBy) select 0;
            };
        };
        if (_task isEqualTo []) exitWith {
            ["STR_ALIVE_ZEUS_TASK_NONE"] call _reply;
        };
        private _managed = (_task select 12) != "PLAYER";
        // A generated task's steps hang off its first one, and the generator only lets go of that
        if (_managed) then {
            private _steps = 0;
            while { (_task select 11) != "None" && {_steps < 10} } do {
                private _parent = [ALIVE_taskHandler, "getTask", _task select 11] call ALIVE_fnc_taskHandler;
                if (isNil "_parent" || {!(_parent isEqualType [])}) exitWith {};
                _task = _parent;
                _steps = _steps + 1;
            };
        };
        private _id = _task select 0;
        _task set [8, _state];
        _task set [10, "N"];
        [ALIVE_taskHandler, "TASK_UPDATE", _task] call ALIVE_fnc_taskHandler;
        if (_managed) then {
            private _finished = missionNamespace getVariable ["ALiVE_c2istar_finishedTasks", createHashMap];
            _finished set [_id, _state];
            ALiVE_c2istar_finishedTasks = _finished;
            [ALIVE_taskHandler, "TASK_DELETE", [_id, _task select 1, _task select 2]] call ALIVE_fnc_taskHandler;
        };
        [["STR_ALIVE_ZEUS_TASK_SUCCEEDED", "STR_ALIVE_ZEUS_TASK_FAILED", "STR_ALIVE_ZEUS_TASK_CANCELED"] select _outcome, [_task select 5]] call _reply;
    };

    // The side's air commander flies a sortie on the spot, as when a player asks on the tablet: the
    // side hears the answer on the radio, and with no aircraft free it's turned down there
    case "airStrike": {
        _args params [["_position", [], [[]]], ["_side", "", [""]], ["_type", "CAS", [""]]];
        if (count _position < 2) exitWith {};
        _type = ["CAS", "Strike", "SEAD", "Recce"] select ((["CAS", "Strike", "SEAD", "Recce"] findIf { _x == _type }) max 0);
        private _commanders = (entities "Module_F") select {
            typeOf _x == "ALiVE_mil_ato" && {[_x getVariable ["ALiVE_mil_ato_kernel", []]] call ALIVE_fnc_isHash}
        };
        if (_commanders isEqualTo [] || {isNil "ALIVE_eventLog"}) exitWith {
            ["STR_ALIVE_ZEUS_NEED_ATO"] call _reply;
        };
        if (_side == "") then { _side = [_position] call _playerSideNear };
        if (_side == "") exitWith {
            ["STR_ALIVE_ZEUS_NEED_SIDE"] call _reply;
        };
        private _ofSide = _commanders select { (([_x, "side"] call ALIVE_fnc_ATOKernel) call _sideText) == _side };
        if (_ofSide isEqualTo []) exitWith {
            ["STR_ALIVE_ZEUS_AIRSTRIKE_NOSIDE", [_side call _sideName]] call _reply;
        };
        private _i = _ofSide findIf { private _types = [_x, "types"] call ALIVE_fnc_ATOKernel; _types isEqualType [] && {_type in _types} };
        if (_i < 0) exitWith {
            ["STR_ALIVE_ZEUS_AIRSTRIKE_NOTYPE", [_type]] call _reply;
        };
        private _m = _ofSide select _i;
        private _mSide = [_m, "side"] call ALIVE_fnc_ATOKernel;
        private _faction = ([_m, "factions"] call ALIVE_fnc_ATOKernel) param [0, [_m, "faction"] call ALIVE_fnc_ATOKernel];
        private _uid = getPlayerUID _caller;
        // As a player's request: always read out on the radio, and not held back by friendly players
        // near the target
        ALiVE_ATO_playerReqSeq = (missionNamespace getVariable ["ALiVE_ATO_playerReqSeq", 0]) + 1;
        private _requestId = format ["PLAYER_%1_%2_%3_%4", _type, _uid, round time, ALiVE_ATO_playerReqSeq];
        private _event = ["ATO_REQUEST", [_type, [_mSide] call ALiVE_fnc_sideTextToObject, _faction, [_position select 0, _position select 1, 0], [], _requestId, _uid], "PLAYER"] call ALIVE_fnc_event;
        [ALIVE_eventLog, "addEvent", _event] call ALIVE_fnc_eventLog;
        ["STR_ALIVE_ZEUS_AIRSTRIKE_DONE", [_type, _mSide call _sideName, mapGridPosition _position]] call _reply;
    };

    // The side's logistics sends reinforcements to the spot out of its force pool, as when the AI
    // Commander asks: by road, or with Zeus Enhanced dropped by air or flown in by helicopter. Kinds
    // the logistics module has switched off aren't sent
    case "resupply": {
        _args params [["_position", [], [[]]], ["_side", "", [""]], ["_makeup", [2,0,0,0,0,0], [[]]], ["_delivery", "STANDARD", [""]]];
        if (count _position < 2) exitWith {};
        _delivery = ["STANDARD", "AIRDROP", "HELI_INSERT"] select ((["STANDARD", "AIRDROP", "HELI_INSERT"] findIf { _x == _delivery }) max 0);
        // The logistics module sends at most 5 groups of each kind
        _makeup = (_makeup select [0, 6]) apply { if (_x isEqualType 0) then { ((round _x) max 0) min 5 } else { 0 } };
        while { count _makeup < 6 } do { _makeup pushBack 0 };
        private _total = 0;
        { _total = _total + _x } forEach _makeup;
        if (_total == 0) exitWith {
            ["STR_ALIVE_ZEUS_RESUPPLY_NOTHING"] call _reply;
        };
        private _logistics = (entities "Module_F") select {
            typeOf _x == "ALiVE_mil_logistics" && {_x getVariable ["initialAnalysisComplete", false]}
        };
        if (_logistics isEqualTo [] || {isNil "ALIVE_eventLog"} || {isNil "ALIVE_globalForcePool"}) exitWith {
            ["STR_ALIVE_ZEUS_NEED_LOGISTICS"] call _reply;
        };
        // One AI Commander picked in the dialog ("CMD:" and its factions): only its own logistics
        // and factions, so a second commander on the same side is never drawn from instead
        private _cmdFactions = [];
        if ((_side select [0, 4]) == "CMD:") then {
            _cmdFactions = ((_side select [4]) splitString ",") apply { toLower _x };
            _side = "";
        };
        if (_side == "" && {_cmdFactions isEqualTo []}) then { _side = [_position] call _playerSideNear };
        if (_side == "" && {_cmdFactions isEqualTo []}) exitWith {
            ["STR_ALIVE_ZEUS_NEED_SIDE"] call _reply;
        };
        private _ofSide = if (_cmdFactions isEqualTo []) then {
            _logistics select { (([_x, "side"] call ALIVE_fnc_ML) call _sideText) == _side }
        } else {
            _logistics select {
                (([_x, "factions"] call ALIVE_fnc_ML) findIf { (((_x param [1, []]) apply { toLower _x }) arrayIntersect _cmdFactions) isNotEqualTo [] }) > -1
            }
        };
        if (_ofSide isEqualTo []) exitWith {
            ["STR_ALIVE_ZEUS_RESUPPLY_NOSIDE", [[_side call _sideName, _cmdFactions joinString ", "] select (_cmdFactions isNotEqualTo [])]] call _reply;
        };
        // The first faction these serve with force pool left (of the chosen commander's, when one was)
        private _faction = "";
        private _mSide = "";
        {
            private _m = _x;
            {
                private _pair = _x;
                {
                    if (_faction == "" && {_cmdFactions isEqualTo [] || {(toLower _x) in _cmdFactions}} && {([ALIVE_globalForcePool, _x, 0] call ALIVE_fnc_hashGet) > 0}) then {
                        _faction = _x;
                        _mSide = [_m, "side"] call ALIVE_fnc_ML;
                    };
                } forEach (_pair param [1, []]);
            } forEach ([_m, "factions"] call ALIVE_fnc_ML);
        } forEach _ofSide;
        if (_faction == "") exitWith {
            ["STR_ALIVE_ZEUS_RESUPPLY_NOPOOL"] call _reply;
        };
        private _event = ["LOGCOM_REQUEST", [_position, _faction, _mSide, _makeup, _delivery], "OPCOM"] call ALIVE_fnc_event;
        [ALIVE_eventLog, "addEvent", _event] call ALIVE_fnc_eventLog;
        private _factionName = getText (configFile >> "CfgFactionClasses" >> _faction >> "displayName");
        if (_factionName == "") then { _factionName = _faction };
        ["STR_ALIVE_ZEUS_RESUPPLY_DONE", [_total, _factionName, mapGridPosition _position]] call _reply;
    };

    // How the towns near the spot feel about a side, set outright (-100 to 100). High: their crowds
    // protest and throw things at that side, and an insurgent commander there recruits and strikes
    // harder. Low: the reverse. The crowd already in town reads it again. The people who live there
    // keep one mood for everyone, so they take it only when it's set for all sides
    case "townMood": {
        _args params [["_position", [], [[]]], ["_side", "", [""]], ["_value", 70, [0]], ["_radius", 1000, [0]]];
        if (count _position < 2) exitWith {};
        if (isNil "ALIVE_clusterHandler" || {isNil "ALIVE_clustersCivSettlement"}) exitWith {
            ["STR_ALIVE_ZEUS_NEED_CIVPOP"] call _reply;
        };
        _value = ((round _value) max -100) min 100;
        _radius = (_radius max 200) min 3000;
        if (_side == "") then { _side = [_position] call _playerSideNear };
        if (_side == "") exitWith {
            ["STR_ALIVE_ZEUS_NEED_SIDE"] call _reply;
        };
        private _sides = if (_side == "ALL") then { ["WEST", "EAST", "GUER"] } else { [_side] };
        if !(_sides isEqualTo (_sides arrayIntersect ["WEST", "EAST", "GUER"])) exitWith {
            ["STR_ALIVE_ZEUS_NEED_SIDE"] call _reply;
        };
        private _towns = [];
        {
            private _cluster = [ALIVE_clusterHandler, "getCluster", _x] call ALIVE_fnc_clusterHandler;
            if (!isNil "_cluster" && {(([_cluster, "center", [0,0,0]] call ALIVE_fnc_hashGet) distance2D _position) < _radius}) then {
                _towns pushBack [_x, _cluster];
            };
        } forEach (ALIVE_clustersCivSettlement select 1);
        if (_towns isEqualTo []) exitWith {
            ["STR_ALIVE_ZEUS_MOOD_NOTOWN", [_radius]] call _reply;
        };
        // A civilian's own mood is the town's, never below the resting 30, as the crowd sets it
        private _personal = (_value max 30) min 100;
        private _residents = _side == "ALL";
        {
            _x params ["_clusterID", "_cluster"];
            private _hostility = [_cluster, "hostility"] call ALIVE_fnc_hashGet;
            if (!isNil "_hostility") then {
                { [_hostility, _x, _value] call ALIVE_fnc_hashSet } forEach _sides;
            };
            if (_residents && {!isNil "ALIVE_agentHandler"}) then {
                private _townAgents = [[ALIVE_agentHandler, "agentsByCluster"] call ALIVE_fnc_hashGet, _clusterID] call ALIVE_fnc_hashGet;
                if !(isNil "_townAgents") then {
                    {
                        if (((_x select 2) select 4) == "agent") then {
                            [_x, "posture", _personal] call ALIVE_fnc_hashSet;
                            private _unit = (_x select 2) select 5;
                            if (!isNull _unit && {alive _unit}) then {
                                _unit setVariable ["ALiVE_CivPop_Hostility", _personal, true];
                            };
                        };
                    } forEach (_townAgents select 2);
                };
            };
        } forEach _towns;
        // The crowd keeps the mood it read when it came; cleared, it reads the town again for the
        // side of the player nearest it
        {
            private _man = agent _x;
            if (!isNull _man && {_man isKindOf "CAManBase"} && {isNil {_man getVariable "agentID"}} && {(_man distance2D _position) < _radius + 300}) then {
                _man setVariable ["ALiVE_CivPop_Hostility", nil, true];
            };
        } forEach agents;
        private _town = [_position] call _townName;
        [["STR_ALIVE_ZEUS_MOOD_DONE", "STR_ALIVE_ZEUS_MOOD_DONE_ALL"] select _residents, [count _towns, _town, _value, (_sides apply { _x call _sideName }) joinString ", "]] call _reply;
    };

    // A civilian near the spot, or the one it's placed on, walks up to the nearest player and gives
    // away what he knows: the insurgents' installations within 2 km go on the map, and the enemy
    // groups nearest him become known to that player's AI Commander
    case "tipOff": {
        _args params [["_position", [], [[]]], ["_civ", objNull, [objNull]]];
        if (count _position < 2) exitWith {};
        private _isCiv = { params ["_u"]; alive _u && {_u isKindOf "CAManBase"} && {!isPlayer _u} && {side _u == civilian || {side group _u == civilian}} && {vehicle _u == _u} };
        if (isNull _civ || {!(_civ call _isCiv)}) then {
            private _near = (_position nearEntities ["CAManBase", 300]) select { _x call _isCiv };
            _civ = if (_near isEqualTo []) then { objNull } else { ([_near, [], { _x distance2D _position }, "ASCEND"] call BIS_fnc_sortBy) select 0 };
        };
        if (isNull _civ) exitWith {
            ["STR_ALIVE_ZEUS_TIPOFF_NOCIV"] call _reply;
        };
        private _players = allPlayers select { alive _x && {((missionNamespace getVariable ["ALiVE_zeusSoloTest", false]) || {isNull (getAssignedCuratorLogic _x)})} && {side group _x != civilian} && {(vehicle _x) distance2D _civ < 300} };
        if (_players isEqualTo []) exitWith {
            ["STR_ALIVE_ZEUS_TIPOFF_NOPLAYER"] call _reply;
        };
        private _player = ([_players, [], { (vehicle _x) distance2D _civ }, "ASCEND"] call BIS_fnc_sortBy) select 0;
        if (_civ getVariable ["ALiVE_zeus_tipping", false]) exitWith {
            ["STR_ALIVE_ZEUS_TIPOFF_BUSY"] call _reply;
        };
        _civ setVariable ["ALiVE_zeus_tipping", true];
        ["STR_ALIVE_ZEUS_TIPOFF_SENT", [name _player]] call _reply;
        [_civ, _player, _caller, _sideText] spawn {
            params ["_civ", "_player", "_caller", "_sideText"];
            // Advanced Civilians leaves him be while he does it
            private _wasBlacklisted = _civ getVariable ["ALiVE_advciv_blacklist", false];
            _civ setVariable ["ALiVE_advciv_blacklist", true, true];
            // Out of whatever he was doing, and at a brisk walk
            [_civ, ""] call ALiVE_fnc_switchMove;
            [_civ, false] remoteExecCall ["forceWalk", _civ];
            // Time to walk there at a civilian's pace, and near enough beside a big vehicle
            private _until = time + 30 + ((_civ distance2D (vehicle _player)) / 1.2);
            private _reach = { 5 + ((sizeOf (typeOf (vehicle _player))) / 2) };
            private _nextMove = 0;
            waitUntil {
                if (time > _nextMove && {alive _civ} && {alive _player}) then {
                    [_civ, getPosATL (vehicle _player)] call ALiVE_fnc_doMoveRemote;
                    _nextMove = time + 10;
                };
                sleep 1;
                !alive _civ || {!alive _player} || {_civ distance2D (vehicle _player) < call _reach} || {time > _until}
            };
            _civ setVariable ["ALiVE_zeus_tipping", false];
            if (!_wasBlacklisted) then { _civ setVariable ["ALiVE_advciv_blacklist", false, true] };
            if !(alive _civ && {alive _player} && {_civ distance2D (vehicle _player) < call _reach}) exitWith {
                ["STR_ALIVE_ZEUS_TIPOFF_FAILED"] remoteExecCall ["ALiVE_fnc_zeusFeedback", _caller];
            };
            [_civ, getPosATL _player] remoteExecCall ["lookAt", _civ];
            private _side = (side group _player) call _sideText;
            private _sideObj = side group _player;
            // The insurgents' towns with installations within 2 km of him
            private _insurgentSides = [];
            private _towns = 0;
            {
                private _s = ([_x, "side", ""] call ALiVE_fnc_HashGet) call _sideText;
                if (([_x, "controltype", ""] call ALiVE_fnc_HashGet) == "asymmetric" && {_s != _side}) then {
                    private _here = {
                        private _objective = _x;
                        ((([_objective, "center", [0,0,0]] call ALiVE_fnc_HashGet) distance2D _civ) < 2000) && {["factory", "HQ", "ambush", "depot", "sabotage", "ied", "suicide", "roadblocks"] findIf {
                            private _v = [_objective, _x, []] call ALiVE_fnc_HashGet;
                            (_v isEqualType [] && {count _v > 0}) || {_v isEqualType objNull && {!isNull _v}}
                        } > -1}
                    } count ([_x, "objectives", []] call ALiVE_fnc_HashGet);
                    if (_here > 0 && {!(_s in _insurgentSides)}) then { _insurgentSides pushBack _s };
                    _towns = _towns + _here;
                };
            } forEach (missionNamespace getVariable ["OPCOM_instances", []]);
            { [getPosATL _civ, 2000, [_x] call ALiVE_fnc_sideTextToObject, _side, "a civilian", faction _player] call ALIVE_fnc_OPCOMToggleInstallations } forEach _insurgentSides;
            // The enemy groups nearest him
            private _seen = [];
            if (!isNil "ALIVE_profileHandler") then {
                {
                    if ([_sideObj, [_x] call ALiVE_fnc_sideTextToObject] call BIS_fnc_sideIsEnemy) then {
                        { _seen pushBack ([_x, "position", [0,0,0]] call ALIVE_fnc_hashGet) } forEach ([getPosATL _civ, 2000, [_x, "entity"]] call ALIVE_fnc_getNearProfiles);
                    };
                } forEach (["WEST", "EAST", "GUER"] - [_side]);
                _seen = [_seen, [], { _x distance2D _civ }, "ASCEND"] call BIS_fnc_sortBy;
                _seen = _seen select [0, 3];
            };
            if (_towns == 0 && {_seen isEqualTo []}) exitWith {
                ["STR_ALIVE_ZEUS_TIPOFF_TOLD_NOTHING"] remoteExecCall ["ALiVE_fnc_zeusFeedback", _player];
                ["STR_ALIVE_ZEUS_TIPOFF_NOTHING", [name _player]] remoteExecCall ["ALiVE_fnc_zeusFeedback", _caller];
            };
            if (_towns > 0) then {
                ["STR_ALIVE_ZEUS_TIPOFF_TOLD_INSTALLATIONS"] remoteExecCall ["ALiVE_fnc_zeusFeedback", _player];
            };
            if (_seen isNotEqualTo []) then {
                // His side's AI Commander learns of them; and the player hears where, whether or not
                // his side has one
                ["report", _side, _seen] call ALIVE_fnc_taskKnownEnemy;
                ["STR_ALIVE_ZEUS_TIPOFF_TOLD_ENEMY", [(_seen apply { mapGridPosition _x }) joinString ", "]] remoteExecCall ["ALiVE_fnc_zeusFeedback", _player];
            };
            ["STR_ALIVE_ZEUS_TIPOFF_DONE", [name _player, _towns, count _seen]] remoteExecCall ["ALiVE_fnc_zeusFeedback", _caller];
        };
    };

    // An angry crowd gathers on the spot for a while: they shout and wave their fists, and throw
    // stones, cans and bottles at soldiers who come near. With Zeus Enhanced some can turn violent
    // and pull a gun. Afterwards they go home and are cleared away out of sight
    case "angryCrowd": {
        _args params [["_position", [], [[]]], ["_count", 8, [0]], ["_minutes", 10, [0]], ["_violent", false, [false]]];
        if (count _position < 2) exitWith {};
        if (isNil "ALiVE_CivPop_Crowd_Weapons") exitWith {
            ["STR_ALIVE_ZEUS_NEED_CIVPOP"] call _reply;
        };
        _count = ((round _count) max 3) min 20;
        _minutes = ((round _minutes) max 1) min 30;
        private _classes = if (!isNil "ALiVE_fnc_taskGetCivilianClasses") then { [] call ALiVE_fnc_taskGetCivilianClasses } else { [] };
        if (_classes isEqualTo []) then { _classes = ["C_man_1", "C_man_polo_1_F", "C_man_polo_2_F", "C_man_polo_4_F", "C_man_shorts_1_F"] };
        private _group = createGroup [civilian, true];
        _group setVariable ["ALIVE_profileIgnore", true, true];
        private _crowd = [];
        for "_i" from 1 to _count do {
            private _spot = [_position, 3 + random 12, random 360] call BIS_fnc_relPos;
            private _man = _group createUnit [selectRandom _classes, _spot, [], 0, "NONE"];
            _man setVariable ["ALiVE_advciv_blacklist", true, true];
            _man setVariable ["ALiVE_CivPop_Hostility", 100, true];
            _man setDir (_man getDir _position);
            _crowd pushBack _man;
        };
        _group setBehaviour "AWARE";
        { _x addCuratorEditableObjects [_crowd, false] } forEach allCurators;
        ["STR_ALIVE_ZEUS_CROWD_DONE", [count _crowd, _minutes]] call _reply;
        [_crowd, _position, _minutes, _violent] spawn {
            params ["_crowd", "_position", "_minutes", "_violent"];
            private _end = time + _minutes * 60;
            private _turned = [];
            private _fled = [];
            private _nextNoise = 0;
            while { time < _end && {_crowd findIf {alive _x} > -1} } do {
                private _alive = _crowd select { alive _x && {!(_x in _turned)} && {!(_x in _fled)} };
                // Everyone left has run: the riot is over
                if (_alive isEqualTo []) exitWith {};
                // The more of them lie dead, the likelier the rest break and run
                private _fear = ({ !alive _x } count _crowd) / (count _crowd);
                if (time > _nextNoise && {_alive isNotEqualTo []}) then {
                    [selectRandom _alive, (selectRandom ALiVE_CivPop_Crowd_Noises) select 0] remoteExec ["say3D"];
                    _nextNoise = time + 30;
                };
                {
                    private _man = _x;
                    private _targets = (allPlayers - entities "HeadlessClient_F") select { alive _x && {((missionNamespace getVariable ["ALiVE_zeusSoloTest", false]) || {isNull (getAssignedCuratorLogic _x)})} && {side group _x != civilian} && {(vehicle _x) distance2D _man < 40} };
                    if (_targets isEqualTo []) then {
                        if (_man distance2D _position > 20) then {
                            [_man, _position] call ALiVE_fnc_doMoveRemote;
                        } else {
                            if (random 1 < 0.5 && {!((animationState _man) in ALiVE_CivPop_Crowd_Anims_Protest)}) then {
                                [_man, selectRandom ALiVE_CivPop_Crowd_Anims_Protest] call ALiVE_fnc_switchMove;
                            };
                        };
                    } else {
                        private _target = selectRandom _targets;
                        if (_fear > 0 && {random 1 < _fear * 1.5}) then {
                            // He runs from the soldiers, 60 to 120 m away from them, and does not come back
                            private _spot = _man getPos [60 + random 60, ((vehicle _target) getDir _man) - 30 + random 60];
                            [_man, ""] call ALiVE_fnc_switchMove;
                            [_man, _spot] call ALiVE_fnc_doMoveRemote;
                            _fled pushBack _man;
                        } else {
                            if (_violent && {random 1 < 0.1} && {count _turned < ceil (count _crowd / 4)}) then {
                                // One in four at most pulls a gun and fights for the other side
                                private _weapons = [ALIVE_civilianWeapons, "CIV", [["hgun_Pistol_heavy_01_F", "11Rnd_45ACP_Mag"]]] call ALIVE_fnc_hashGet;
                                if (_weapons isEqualTo []) then { _weapons = [["hgun_Pistol_heavy_01_F", "11Rnd_45ACP_Mag"]] };
                                (selectRandom _weapons) params ["_weapon", "_ammo"];
                                [_man, ""] call ALiVE_fnc_switchMove;
                                _man addMagazine _ammo;
                                _man addMagazine _ammo;
                                _man addWeapon _weapon;
                                [_man, _target] call ALIVE_fnc_addToEnemyGroup;
                                (group _man) setVariable ["ALIVE_profileIgnore", true, true];
                                _man setCombatMode "RED";
                                _man setBehaviour "AWARE";
                                _man doTarget _target;
                                _turned pushBack _man;
                            } else {
                                if (random 1 < 0.4) then {
                                    private _throw = selectRandom ALiVE_CivPop_Crowd_Weapons;
                                    doStop _man;
                                    [_man, ""] call ALiVE_fnc_switchMove;
                                    _man setDir (_man getDir (vehicle _target));
                                    _man addWeapon "ALiVE_Throw";
                                    _man addMagazine [_throw select 0, 1];
                                    _man selectWeapon "ALiVE_Throw";
                                    _man forceWeaponFire [_throw select 1, _throw select 1];
                                } else {
                                    // He shouts and waves at the soldiers rather than standing about in the group's formation
                                    if !((animationState _man) in ALiVE_CivPop_Crowd_Anims_Protest) then {
                                        _man setDir (_man getDir (vehicle _target));
                                        [_man, selectRandom ALiVE_CivPop_Crowd_Anims_Protest] call ALiVE_fnc_switchMove;
                                    };
                                };
                            };
                        };
                    };
                } forEach _alive;
                sleep (4 + random 3);
            };
            // They go home, and each is cleared away once no player is near enough to see it
            private _home = [_position, 300, random 360] call BIS_fnc_relPos;
            { if (alive _x && {!(_x in _turned)}) then { [_x, ""] call ALiVE_fnc_switchMove; [_x, _home] call ALiVE_fnc_doMoveRemote } } forEach _crowd;
            // The ones who turned go too, once no player is near; and after half an hour anyone still
            // about is cleared if no player is within 100 m
            private _left = +_crowd;
            private _giveUp = time + 1800;
            waitUntil {
                sleep 10;
                private _range = [300, 100] select (time > _giveUp);
                {
                    private _man = _x;
                    if (isNull _man || {(allPlayers - entities "HeadlessClient_F") findIf { (vehicle _x) distance2D _man < _range } == -1}) then {
                        if (!isNull _man && {_man in _turned}) then {
                            private _g = group _man;
                            deleteVehicle _man;
                            if (!isNull _g && {(units _g) isEqualTo []}) then { deleteGroup _g };
                            _man = objNull;
                        };
                        if (!isNull _man) then { deleteVehicle _man };
                        _left set [_forEachIndex, objNull];
                    };
                } forEach _left;
                _left = _left select { !isNull _x };
                _left isEqualTo []
            };
        };
    };

    // A Logistics Hub (Jman, 29 Oct): the object the module is dropped on, or a cargo container
    // put down here. It takes its rules from a Hub module of the side chosen, as a hub synced in
    // Eden does, so the mission needs one for that side.
    case "createHub": {
        _args params [["_position", [], [[]]], ["_on", objNull, [objNull]], ["_side", "", [""]], ["_name", "", [""]]];
        if (count _position < 2) exitWith {};
        if (isNil "ALiVE_hub_modules" || {ALiVE_hub_modules isEqualTo []}) exitWith { ["STR_ALIVE_ZEUS_NEED_HUB"] call _reply };
        if (_side == "") then { _side = [_position] call _playerSideNear };
        if !(_side in ["WEST", "EAST", "GUER"]) exitWith { ["STR_ALIVE_ZEUS_NEED_SIDE"] call _reply };
        private _i = ALiVE_hub_modules findIf { !isNull _x && {((["settings", [_x]] call ALIVE_fnc_hub) select 0) == _side} };
        if (_i < 0) exitWith { ["STR_ALIVE_ZEUS_NEED_HUB_SIDE", [_side call _sideName]] call _reply };
        private _module = ALiVE_hub_modules select _i;
        if (!isNull _on && {(_on isKindOf "AllVehicles") || {isSimpleObject _on}}) exitWith { ["STR_ALIVE_ZEUS_HUB_NOT_OBJECT"] call _reply };
        if (!isNull _on && {(_on call BIS_fnc_netId) in ALiVE_hub_registry}) exitWith { ["STR_ALIVE_ZEUS_HUB_ALREADY"] call _reply };
        [_position, _on, _module, _side, _caller, _side call _sideName, ["cleanName", [_name]] call ALIVE_fnc_hub] spawn {
            params ["_position", "_on", "_module", "_side", "_caller", "_sideShown", "_name"];
            // code spawned from the Zeus's request still counts as sent from that machine, but the request's name
            // doesn't reach it: named again here, so the hub code knows ALiVE_fnc_zeusRequest checked this Zeus
            private _ALiVE_zeusCaller = _caller;
            private _hub = _on;
            if (isNull _hub) then {
                _hub = createVehicle ["Land_Cargo20_military_green_F", _position, [], 0, "NONE"];
                _hub setVectorUp (surfaceNormal (getPosATL _hub));
                // a moment for players' machines to learn of it before its hold actions are sent
                sleep 1;
            };
            // the hub takes its name as it is tagged, and the Zeus who placed it is its owner
            if (_name != "") then { _hub setVariable ["ALiVE_hub_name", _name] };
            if (!isNull _caller) then { _hub setVariable ["ALiVE_hub_owner", getPlayerUID _caller] };
            // a Zeus's hub, kept over a restart when the mission saves: 1 on an object, 2 the container put down
            _hub setVariable ["ALiVE_hub_zeus", [2, 1] select (_hub isEqualTo _on)];
            ["tag", [_hub, _module]] call ALIVE_fnc_hub;
            publicVariable "ALiVE_hub_list";
            ["nodeAdd", [_hub]] call ALIVE_fnc_hub;
            ["permSave"] call ALIVE_fnc_hub;
            ["STR_ALIVE_ZEUS_HUB_DONE", [_sideShown, mapGridPosition _hub]] remoteExecCall ["ALiVE_fnc_zeusFeedback", _caller];
            ["ALiVE Zeus - %1 made %2 at %3 a %4 Logistics Hub", name _caller, typeOf _hub, mapGridPosition _hub, _side] call ALiVE_fnc_dump;
        };
    };

    // The hub nearest the spot, within 30 m, or the one the module is dropped on, is a hub no more
    // and its object goes. It isn't rebuilt later, as a destroyed one would be.
    case "removeHub": {
        _args params [["_position", [], [[]]], ["_on", objNull, [objNull]]];
        if (count _position < 2) exitWith {};
        if (isNil "ALiVE_hub_registry") exitWith { ["STR_ALIVE_ZEUS_NEED_HUB"] call _reply };
        private _hub = objNull;
        if (!isNull _on && {(_on call BIS_fnc_netId) in ALiVE_hub_registry}) then { _hub = _on } else {
            private _near = (missionNamespace getVariable ["ALiVE_hub_list", []]) select { !isNull _x && {(_x distance2D _position) < 30} };
            if (_near isNotEqualTo []) then { _hub = ([_near, [], { _x distance2D _position }, "ASCEND"] call BIS_fnc_sortBy) select 0 };
        };
        if (isNull _hub) exitWith { ["STR_ALIVE_ZEUS_NO_HUB", [30]] call _reply };
        private _netId = _hub call BIS_fnc_netId;
        ["nodeRemove", [_netId]] call ALIVE_fnc_hub;
        remoteExec ["", "ALiVE_hub_enemy_" + _netId];
        remoteExec ["", "ALiVE_hub_own_" + _netId];
        remoteExec ["", "ALiVE_hub_manage_" + _netId];
        private _wasZeus = ((ALiVE_hub_registry getOrDefault [_netId, []]) param [11, 0]) > 0;
        ALiVE_hub_registry deleteAt _netId;
        // a hub that was down no longer comes back
        ["cancel", ["hub:" + _netId]] call ALiVE_fnc_siteClock;
        ALiVE_hub_list = ALiVE_hub_list select { !isNull _x && {_x != _hub} };
        publicVariable "ALiVE_hub_list";
        // a Zeus's hub no longer comes back after a restart
        if (_wasZeus) then { ["permSave"] call ALIVE_fnc_hub };
        private _grid = mapGridPosition _hub;
        ["ALiVE Zeus - %1 removed the Logistics Hub %2 at %3", name _caller, typeOf _hub, _grid] call ALiVE_fnc_dump;
        deleteVehicle _hub;
        ["STR_ALIVE_ZEUS_HUB_REMOVED", [_grid]] call _reply;
    };

    // A Player FOB here for the side chosen, of the type chosen: no kit and no cost (Jman, 29 Oct)
    case "createFob": {
        _args params [["_position", [], [[]]], ["_side", "", [""]], ["_type", "", [""]]];
        if (count _position < 2) exitWith {};
        if (isNil "ALiVE_sup_fob" || {!(ALiVE_sup_fob getVariable ["startupComplete", false])}) exitWith { ["STR_ALIVE_ZEUS_NEED_FOB"] call _reply };
        if (_side == "") then { _side = [_position] call _playerSideNear };
        if !(_side in ["WEST", "EAST", "GUER"]) exitWith { ["STR_ALIVE_ZEUS_NEED_SIDE"] call _reply };
        // fnc_fobOps takes a remote-executed call only with this set
        private _ALiVE_fobCaller = _caller;
        private _r = ["zeusDeploy", [_side, _position, 0, _type]] call ALiVE_fnc_fobOps;
        _r params [["_id", ""], ["_key", ""], ["_fmt", []]];
        if (_id == "") exitWith { [_key, _fmt] call _reply };
        private _entry = [ALiVE_FOB_registry, _id] call ALIVE_fnc_hashGet;
        ["STR_ALIVE_ZEUS_FOB_DONE", [[_entry, "name", _id] call ALIVE_fnc_hashGet, _side call _sideName]] call _reply;
    };

    // The FOB nearest the spot, within 100 m, is taken down with everything built at it
    case "removeFob": {
        _args params [["_position", [], [[]]]];
        if (count _position < 2) exitWith {};
        if (isNil "ALiVE_FOB_registry") exitWith { ["STR_ALIVE_ZEUS_NEED_FOB"] call _reply };
        private _best = "";
        private _bestD = 100;
        {
            private _d = ([[ALiVE_FOB_registry, _x] call ALIVE_fnc_hashGet, "pos", [0,0,0]] call ALIVE_fnc_hashGet) distance2D _position;
            if (_d < _bestD) then { _best = _x; _bestD = _d };
        } forEach (ALiVE_FOB_registry select 1);
        if (_best == "") exitWith { ["STR_ALIVE_ZEUS_NO_FOB", [100]] call _reply };
        private _name = [[ALiVE_FOB_registry, _best] call ALIVE_fnc_hashGet, "name", _best] call ALIVE_fnc_hashGet;
        private _ALiVE_fobCaller = _caller;
        ["cleanup", [_best]] call ALiVE_fnc_fobOps;
        ["ALiVE Zeus - %1 removed %2 (%3)", name _caller, _best, _name] call ALiVE_fnc_dump;
        ["STR_ALIVE_ZEUS_FOB_REMOVED", [_name]] call _reply;
    };

    // A rally point anyone on the side chosen can travel to: the object the module is dropped on,
    // or a backpack put down here, as a squad leader's is
    case "createRally": {
        _args params [["_position", [], [[]]], ["_on", objNull, [objNull]], ["_side", "", [""]], ["_name", "", [""]]];
        if (count _position < 2) exitWith {};
        if (isNil "ALiVE_rallyLogic") exitWith { ["STR_ALIVE_ZEUS_NEED_RALLY"] call _reply };
        if (_side == "") then { _side = [_position] call _playerSideNear };
        if !(_side in ["WEST", "EAST", "GUER", "ANY"]) exitWith { ["STR_ALIVE_ZEUS_NEED_SIDE"] call _reply };
        private _obj = _on;
        // "zeus" for the backpack put down here, which Remove Rally Point takes away again; "zeusObj"
        // for an object it was dropped on, which stays
        private _kind = "zeusObj";
        if (isNull _obj || {_obj isKindOf "CAManBase"}) then {
            _obj = createSimpleObject ["B_Carryall_oli", AGLToASL _position];
            _obj setVectorUp (surfaceNormal _position);
            _kind = "zeus";
        };
        ["add", [_obj, _name, _side, _kind, grpNull]] call ALiVE_fnc_rallyPoint;
        private _row = (missionNamespace getVariable ["ALiVE_rallyPoints", []]) select { (_x select 0) isEqualTo _obj };
        private _shown = if (_row isEqualTo []) then { mapGridPosition _obj } else { (_row select 0) select 1 };
        ["ALiVE Zeus - %1 made the rally point %2 for %3 at %4", name _caller, _shown, _side, mapGridPosition _obj] call ALiVE_fnc_dump;
        ["STR_ALIVE_ZEUS_RALLY_DONE", [_shown, [_side call _sideName, localize "STR_ALIVE_ZEUS_SIDE_ALL"] select (_side == "ANY")]] call _reply;
    };

    // The rally point nearest the spot, within 50 m, or the one the module is dropped on. The backpack
    // a squad leader or a Zeus put down goes; any other object stays, no longer a
    // rally point.
    case "removeRally": {
        _args params [["_position", [], [[]]], ["_on", objNull, [objNull]]];
        if (count _position < 2) exitWith {};
        if (isNil "ALiVE_rallyLogic") exitWith { ["STR_ALIVE_ZEUS_NEED_RALLY"] call _reply };
        private _rows = (missionNamespace getVariable ["ALiVE_rallyPoints", []]) select { !isNull (_x select 0) };
        private _i = if (isNull _on) then { -1 } else { _rows findIf { (_x select 0) isEqualTo _on } };
        if (_i < 0) then {
            private _near = _rows select { ((_x select 0) distance2D _position) < 50 };
            if (_near isNotEqualTo []) then { _i = _rows find (([_near, [], { (_x select 0) distance2D _position }, "ASCEND"] call BIS_fnc_sortBy) select 0) };
        };
        if (_i < 0) exitWith { ["STR_ALIVE_ZEUS_NO_RALLY", [50]] call _reply };
        (_rows select _i) params ["_obj", "_name", "", "_kind", ["_owner", grpNull]];
        ["remove", [_obj]] call ALiVE_fnc_rallyPoint;
        if (_kind == "leader" && {!isNull _owner}) then { _owner setVariable ["ALiVE_rallyDeployed", objNull, true] };
        if (_kind in ["zeus", "leader"]) then { deleteVehicle _obj };
        ["ALiVE Zeus - %1 removed the rally point %2", name _caller, _name] call ALiVE_fnc_dump;
        ["STR_ALIVE_ZEUS_RALLY_REMOVED", [_name]] call _reply;
    };

    // A Zeus objective of this mission's AI Commanders cancelled: the nearest one Zeus set within 300 m. Objectives
    // set by players or the War Room are cancelled where they were set
    case "cancelObjective": {
        _args params [["_position", [], [[]]]];
        if (count _position < 2) exitWith {};
        private _best = [];
        private _bestD = 300;
        {
            private _opcom = _x;
            {
                if ([_x, "playerCreated", false] call ALiVE_fnc_HashGet
                    && {([_x, "issuedBy", "player"] call ALiVE_fnc_HashGet) == "zeus"}
                    && {!([_x, "deleted", false] call ALiVE_fnc_HashGet)}) then {
                    private _d = ([_x, "center", [0, 0, 0]] call ALiVE_fnc_HashGet) distance2D _position;
                    if (_d < _bestD) then { _bestD = _d; _best = [_opcom, _x] };
                };
            } forEach ([_opcom, "objectives", []] call ALiVE_fnc_HashGet);
        } forEach (missionNamespace getVariable ["OPCOM_instances", []]);
        if (_best isEqualTo []) exitWith { ["STR_ALIVE_ZEUS_CANCEL_NONE", [300]] call _reply };
        _best params ["_opcom", "_objective"];
        private _id = [_objective, "objectiveID", ""] call ALiVE_fnc_HashGet;
        private _center = [_objective, "center", [0, 0, 0]] call ALiVE_fnc_HashGet;
        [_opcom, "removeObjective", _id] call ALiVE_fnc_OPCOM;
        private _s = ([_opcom, "side", ""] call ALiVE_fnc_HashGet) call _sideText;
        ["ALiVE Zeus - %1 cancelled the %2 objective %3 at %4", name _caller, _s, _id, mapGridPosition _center] call ALiVE_fnc_dump;
        if (!isNil "ALIVE_commandHandler") then {
            // zeusRequest has checked this Zeus, so the command handler takes the call
            private _ALiVE_scomTabletCaller = _caller;
            [ALIVE_commandHandler, "cmdSideNotify", [_s, format ["Zeus: objective at grid %1 cancelled.", mapGridPosition _center], _center]] call ALiVE_fnc_commandHandler;
        };
        ["STR_ALIVE_ZEUS_CANCEL_DONE", [_s call _sideName, mapGridPosition _center]] call _reply;
    };

    // The Commander seat (C2ISTAR's Commander Seat setting): dropped on a player, that player takes command of
    // their side; anywhere else, the seat of the side chosen (or the nearest player's) is freed
    case "commanderSeat": {
        _args params [["_position", [], [[]]], ["_on", objNull, [objNull]], ["_side", "", [""]]];
        if (count _position < 2) exitWith {};
        if (isNil "ALIVE_commandHandler" || {(missionNamespace getVariable ["ALiVE_c2istar_commanderSeat", "OFF"]) != "SIDE"}) exitWith {
            ["STR_ALIVE_ZEUS_NEED_SEAT"] call _reply;
        };
        // zeusRequest has checked this Zeus, so the command handler takes the call
        private _ALiVE_scomTabletCaller = _caller;
        private _h = ALIVE_commandHandler;
        private _unit = if (!isNull _on && {isPlayer _on}) then { _on } else { objNull };
        if (!isNull _unit) exitWith {
            private _s = [_h, "opsPlayerSideText", _unit] call ALiVE_fnc_commandHandler;
            if !(_s in ["WEST", "EAST", "GUER"]) exitWith { ["STR_ALIVE_ZEUS_NEED_SIDE"] call _reply };
            [_h, "cmdSeatSet", [_s, _unit, format ["Zeus has given command to %1.", name _unit]]] call ALiVE_fnc_commandHandler;
            ["ALiVE Zeus - %1 gave %2's command to %3", name _caller, _s, name _unit] call ALiVE_fnc_dump;
            ["STR_ALIVE_ZEUS_SEAT_GIVEN", [name _unit, _s call _sideName]] call _reply;
        };
        if (_side == "") then { _side = [_position] call _playerSideNear };
        if (_side == "") exitWith { ["STR_ALIVE_ZEUS_NEED_SIDE"] call _reply };
        private _holder = [_h, "cmdSeatHolder", _side] call ALiVE_fnc_commandHandler;
        if (_holder isEqualTo []) exitWith { ["STR_ALIVE_ZEUS_SEAT_EMPTY", [_side call _sideName]] call _reply };
        [_h, "cmdSeatSet", [_side, objNull, format ["Zeus has relieved %1 of command.", _holder select 1]]] call ALiVE_fnc_commandHandler;
        ["ALiVE Zeus - %1 freed %2's command seat (was %3)", name _caller, _side, _holder select 1] call ALiVE_fnc_dump;
        ["STR_ALIVE_ZEUS_SEAT_FREED", [_side call _sideName, _holder select 1]] call _reply;
    };

    // The side's AI Commanders paused or resumed, given a stance, or the war started (Go): the War Room's commander
    // controls, with the same checks. "toggle" pauses a running commander and resumes a paused one
    case "commanderControl": {
        _args params [["_position", [], [[]]], ["_side", "", [""]], ["_op", "toggle", [""]]];
        if (count _position < 2) exitWith {};
        if (_side == "") then { _side = [_position] call _playerSideNear };
        if (_side == "" && {_op != "go"}) exitWith { ["STR_ALIVE_ZEUS_NEED_SIDE"] call _reply };
        if (_side == "") then { _side = "WEST" };
        private _opcoms = (missionNamespace getVariable ["OPCOM_instances", []]) select { (([_x, "side", ""] call ALiVE_fnc_HashGet) call _sideText) == _side };
        if (_op == "toggle") then {
            _op = ["pause", "resume"] select ((_opcoms findIf { [_x, "pause", false] call ALiVE_fnc_HashGet }) >= 0);
        };
        private _call = switch (_op) do {
            case "pause": { [_side, "pause", true] };
            case "resume": { [_side, "pause", false] };
            case "go": { [_side, "go", nil] };
            default { [_side, "stance", _op] };
        };
        _call pushBack format ["Zeus (%1)", name _caller];
        // ALIVE_fnc_SCOMCmdrControlOrder refuses a call that came by remoteExec, as this one did, unless it is named as
        // one zeusRequest has checked. A spawned script doesn't see that name, so it is named again here
        [_call, _caller, _sideName, _op] spawn {
            params ["_call", "_caller", "_sideName", "_op"];
            private _ALiVE_zeusCaller = _caller;
            private _r = _call call ALIVE_fnc_SCOMCmdrControlOrder;
            if (_r select 0) then {
                ["STR_ALIVE_ZEUS_CONTROL_DONE", [(_call select 0) call _sideName, _r select 1]] remoteExecCall ["ALiVE_fnc_zeusFeedback", _caller];
            } else {
                ["STR_ALIVE_ZEUS_CONTROL_REFUSED", [(_call select 0) call _sideName, _op, _r select 1]] remoteExecCall ["ALiVE_fnc_zeusFeedback", _caller];
            };
        };
    };
};
