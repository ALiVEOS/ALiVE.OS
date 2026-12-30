#include "\x\alive\addons\sys_statistics\script_component.hpp"
SCRIPT(statisticsInit);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_statisticsInit
Description:
Creates the server side object to store settings

Parameters:
_this select 0: OBJECT - Reference to module

Returns:
Nil

See Also:
- <ALIVE_fnc_statistics>

Author:
Tupolov
Jman

Peer Reviewed:
nil
---------------------------------------------------------------------------- */

private ["_logic"];

PARAMS_1(_logic);

// Confirm init function available
ASSERT_DEFINED("ALIVE_fnc_data","Main function missing");

If (isnil "ALiVE_SYS_DATA" || {ALiVE_SYS_DATA_DISABLED}) exitwith {["SYS STATS REQUIRES SYS DATA! Exiting..."] call ALiVE_fnc_dump};

LOG(MSG_INIT);

ADDON = false;

TRACE_2("SYS_STATS",isDedicated,GVAR(ENABLED));

// Make sure we don't init stats more than once on client/dedi
if (!isNil QGVAR(statsInitialized)) exitWith {["SYS STATS - Stats already initialised! Exiting..."] call ALiVE_fnc_dump};

if (isDedicated && GVAR(ENABLED)) then {

    // Setup data handler
    GVAR(datahandler) = [nil, "create"] call ALIVE_fnc_Data;
    [GVAR(datahandler),"storeType",false] call ALIVE_fnc_Data;

    // Grab Server IP and data group info
    if (missionNamespace getVariable ["ALiVE_sys_data_warRoom", false]) then {
        // The War Room on alivemod.com knows the server and its group from the key each record is
        // signed with, and the old plugin these came from is gone, so take the name from the game.
        GVAR(serverIP) = serverName;
        GVAR(serverName) = serverName;
        GVAR(groupTag) = "";
    } else {
        GVAR(serverIP) = [] call ALIVE_fnc_getServerIP;
        GVAR(serverName) = [] call ALIVE_fnc_getServerName;
        GVAR(groupTag) = [] call ALIVE_fnc_getGroupID;
    };
    publicVariable QGVAR(groupTag);

    // If the host IP web service is down, just use the serverName
    if (GVAR(serverIP) == "ERROR") then {
        GVAR(serverIP) = GVAR(serverName);
    };

    // Setup Module Data Listener
    // Server side handler to write data to DB. Takes [name, data] like a public variable handler, so the
    // mission-end handler below can call it straight away instead of waiting for a broadcast.
    GVAR(fnc_writeEvent) = {

        private ["_data", "_post", "_gameTime", "_realTime","_hours","_minutes","_currenttime","_async","_missionTime"];
        if (GVAR(ENABLED)) then {
            _data = _this select 1;
            _module = "events";

            // Check data passed is an array
            ASSERT_TRUE(typeName _data == "ARRAY", _data);

            // Get server/date/time/operation/map specific information to prefix to event data

            // Get local time and format please.
            _currenttime = date;

            // Work out time in 4 digits
            if ((_currenttime select 4) < 10) then {
                _minutes = "0" + str(_currenttime select 4);
            } else {
                _minutes = str(_currenttime select 4);
                };
            if ((_currenttime select 3) < 10) then {
                _hours = "0" + str(_currenttime select 3);
            } else {
                _hours = str(_currenttime select 3);
            };

            _gametime = format["%1%2", _hours, _minutes];
            _realtime = if (missionNamespace getVariable ["ALiVE_sys_data_warRoom", false]) then {
                // UTC, in the format the plugin gave: dd/mm/yyyy hh:mm:ss
                private _two = { if (_this < 10) then {"0" + str _this} else {str _this} };
                systemTimeUTC params ["_y", "_mo", "_d", "_h", "_mi", "_s"];
                format ["%1/%2/%3 %4:%5:%6", _d call _two, _mo call _two, _y, _h call _two, _mi call _two, _s call _two]
            } else {
                [] call ALIVE_fnc_getServerTime
            };
            _missionTime = round time;

            // _data should be an array of key/value
            _data = [["realTime",_realtime],["Server",GVAR(serverIP)],["Group",GVAR(groupTag)],["Operation",GVAR(operation)],["Map",worldName],["gameTime",_gametime]] + _data + [["missionTime",_missionTime]];

            // Write event data to DB
            if ((_data select 6) select 1 == "OperationFinish") then {
                _async = false;
            } else {
                _async = true;
            };

            // To the War Room on alivemod.com when the Data module found its link (@alive_wr). The old CouchDB
            // service is gone, so without the link the event isn't sent anywhere.
            if !(missionNamespace getVariable ["ALiVE_sys_data_warRoom", false]) exitWith {};
            _result = [GVAR(datahandler), "write", [_module, _data, _async], "WarRoom"] call ALIVE_fnc_Data;
            if (isNil "_result" || {_result isEqualTo "ERROR"}) then {
                ERROR("SYS STATISTICS FAILED TO WRITE TO DATABASE");
            };
            TRACE_2("UPDATE EVENTS",_data,_result);
            if (ALiVE_SYS_DATA_DEBUG_ON) then {
                ["STATS DATA RESULT: %1", _result] call ALiVE_fnc_dump;
            };
            _result;


        };
    };
    QGVAR(UPDATE_EVENTS) addPublicVariableEventHandler { _this call GVAR(fnc_writeEvent) };

    // One OperationFinish per mission. A dedicated server never shows up as a disconnecting player when its
    // mission ends or restarts, so the War Room listed those operations as never finished. MPEnded fires on
    // the server when it stops playing for any reason (mission end, #restart, #missions, shutdown); the old
    // "__SERVER__" disconnect call goes through here too, and whichever comes first sends it.
    GVAR(fnc_operationFinish) = {
        params [["_reason", ""]];
        if (!isNil QGVAR(operationFinished)) exitWith {};
        GVAR(operationFinished) = true;
        private _minutesPlayed = round ((diag_tickTime - GVAR(timeStarted)) / 60);
        ["Operation finished (%1) after %2 minutes", _reason, _minutesPlayed] call ALiVE_fnc_dump;
        [QGVAR(UPDATE_EVENTS), [["Event","OperationFinish"], ["timePlayed", _minutesPlayed]]] call GVAR(fnc_writeEvent);
    };
    addMissionEventHandler ["MPEnded", { ["mission ended"] call GVAR(fnc_operationFinish) }];

    // Set Operation name
    GVAR(operation) = getText (missionConfigFile >> "OnLoadName");

    if (GVAR(operation) == "") then {
        //GVAR(operation) = GVAR(MISSIONNAME_UI);
        //if (GVAR(operation) == "") then {
            GVAR(operation) = missionName;
        //};
    };

    ["Operation: %1",GVAR(operation)] call ALiVE_fnc_dump;

    // Register Operation with DB and setup OPD
    private ["_data"];
    _data = [["Event","OperationStart"]];

    GVAR(UPDATE_EVENTS) = _data;
    publicVariableServer QGVAR(UPDATE_EVENTS);

    // Set server start
    GVAR(timeStarted) = diag_tickTime;

    // Create player start time hash
    GVAR(PlayerStartTime) = []call ALIVE_fnc_hashCreate;

    // ["TimeStarted: %1", GVAR(timeStarted)] call ALiVE_fnc_dump;

    // Create shotsFired hash on both server
    GVAR(shotsFired) = [] call ALIVE_fnc_hashCreate;

    // A player who leaves without the Abort button (crash, time-out, kick) still gets a PlayerFinish record,
    // sent from the server's disconnect handler (main\XEH_postServerInit.sqf). By then their unit can be gone,
    // so keep what the server last saw of each player, refreshed every minute, and who has had their record.
    GVAR(playerSeen) = [] call ALIVE_fnc_hashCreate;
    GVAR(playerFinished) = [] call ALIVE_fnc_hashCreate;
    [] spawn {
        while {true} do {
            if (GVAR(ENABLED)) then {
                {
                    private _uid = getPlayerUID _x;
                    if (_uid != "") then {
                        [GVAR(playerSeen), _uid, [getText (configFile >> "cfgVehicles" >> typeOf _x >> "displayName"), side group _x, faction _x, typeOf _x,
                            score _x, rating _x, rank _x, [_x] call ALiVE_fnc_getPlayerGroup]] call ALIVE_fnc_hashSet;
                    };
                } forEach (allPlayers - entities "HeadlessClient_F");
            };
            sleep 60;
        };
    };

    // the War Room's live feed: logistics requests and their outcome, heard from the server's event log. A request
    // made by a player (PR_* delivery types) carries their Steam ID as "player"; the commanders' own carry ""
    [] spawn {
        waitUntil { sleep 5; !isNil "ALIVE_eventLog" };
        GVAR(logisticsListener) = [] call ALIVE_fnc_hashCreate;
        [GVAR(logisticsListener), "class", {
            params ["", "_op", ["_event", []]];
            if (_op != "handleEvent" || {!GVAR(ENABLED)}) exitWith {};
            private _type = [_event, "type", ""] call ALIVE_fnc_hashGet;
            private _data = [_event, "data", []] call ALIVE_fnc_hashGet;
            if !(_data isEqualType []) exitWith {};
            // a commander's delivery ends here: it gets no LOGCOM_RESPONSE, which only player requests do, so its
            // requests stayed open in the War Room (Old Peppers, 6 Dec). Sent as the player outcome is, with no player,
            // which the War Room already shows as the commander's reinforcements arriving
            if (_type == "LOGISTICS_COMPLETE") exitWith {
                _data params [["_pos", [0,0,0]], ["_faction", ""], ["_side", ""], ["_eventID", ""], ["_kind", ""]];
                if !(_pos isEqualType [] && {count _pos >= 2}) then { _pos = [0,0] };
                [["Event","LogisticsDelivered"], ["player",""], ["side",[str _side, _side] select (_side isEqualType "")], ["faction",_faction], ["type",_kind],
                    ["pos",[round (_pos select 0), round (_pos select 1)]], ["requestId",[str _eventID, _eventID] select (_eventID isEqualType "")]] call ALIVE_sys_statistics_fnc_feedEvent;
            };
            if (_type == "LOGCOM_REQUEST") exitWith {
                _data params [["_pos", [0,0,0]], ["_faction", ""], ["_side", ""], ["_makeup", []], ["_kind", ""], ["_player", ""]];
                if (_pos isEqualType objNull) then { _pos = getPosATL _pos };
                if !(_pos isEqualType [] && {count _pos >= 2}) then { _pos = [0,0] };
                // a faction made by a mod or the ORBAT Creator may have no CfgFactionClasses entry (VSU on Old Peppers, 6 Dec):
                // then the name ALiVE maps it to, else its class name, so the War Room never shows a blank faction
                private _facName = "";
                if (_faction isEqualType "" && {_faction != ""}) then {
                    _facName = getText (configFile >> "CfgFactionClasses" >> _faction >> "displayName");
                    if (_facName == "" && {!isNil "ALIVE_factionCustomMappings"} && {_faction in (ALIVE_factionCustomMappings select 1)}) then {
                        private _mapped = [[ALIVE_factionCustomMappings, _faction] call ALIVE_fnc_hashGet, "FactionName", ""] call ALIVE_fnc_hashGet;
                        if (_mapped isEqualType "" && {_mapped != ""}) then { _facName = getText (configFile >> "CfgFactionClasses" >> _mapped >> "displayName") };
                    };
                    if (_facName == "") then { _facName = _faction };
                };
                [["Event","LogisticsRequest"], ["side",[str _side, _side] select (_side isEqualType "")], ["faction",_faction], ["factionName",_facName], ["type",_kind],
                    ["pos",[round (_pos select 0), round (_pos select 1)]], ["player",[_player, ""] select !(_player isEqualType "")],
                    ["makeup",_makeup], ["from",[_event, "from", ""] call ALIVE_fnc_hashGet]] call ALIVE_sys_statistics_fnc_feedEvent;
            };
            // LOGCOM_RESPONSE: the event's message is the state; only the outcomes are sent
            private _state = [_event, "message", ""] call ALIVE_fnc_hashGet;
            _data params [["_requestID", ""], ["_player", ""]];
            private _name = switch (true) do {
                case (_state find "DENIED_" == 0): { "LogisticsDenied" };
                case (_state == "REQUEST_DELIVERED"): { "LogisticsDelivered" };
                case (_state == "REQUEST_LOST"): { "LogisticsLost" };
                // ordered helicopters that couldn't land and went back: nothing came, or the rest did (#1397)
                case (_state == "REQUEST_NOT_LANDED"): { ["LogisticsDelivered", "LogisticsLost"] select (_data param [6, true]) };
                default { "" };
            };
            if (_name == "") exitWith {};
            private _out = [["Event",_name], ["requestId",[str _requestID, _requestID] select (_requestID isEqualType "")], ["player",[_player, ""] select !(_player isEqualType "")]];
            if (_name == "LogisticsDenied") then { _out pushBack ["reason", _state select [7]] };
            _out call ALIVE_sys_statistics_fnc_feedEvent;
        }] call ALIVE_fnc_hashSet;
        [ALIVE_eventLog, "addListener", [GVAR(logisticsListener), ["LOGCOM_REQUEST", "LOGCOM_RESPONSE", "LOGISTICS_COMPLETE"]]] call ALIVE_fnc_eventLog;
    };

};

waitUntil {!isNil QGVAR(ENABLED)};

// A player's machine starts with statistics off (XEH_preInit) and learns the server's decision by
// publicVariable, which the Data module sends before it marks startupComplete. So wait for that
// first, up to two minutes, or a player in from the start never records anything.
if (!isServer && hasInterface) then {
    private _until = diag_tickTime + 120;
    waitUntil {(!isNil QMOD(sys_data) && {MOD(sys_data) getVariable ["startupComplete", false]}) || {diag_tickTime > _until}};
};

// Run only in MP on clients where player object-variable exists (and not on HC)
if (isMultiplayer && hasInterface && GVAR(ENABLED)) then {

    private ["_puid","_class","_PlayerSide","_PlayerFaction"];

    ["Initialising stats for %1", player] call ALiVE_fnc_dump;

    _waitTime = diag_tickTime + 100000;

    waitUntil {!isNull player || diag_tickTime > _waitTime};

    _puid = getplayeruid player;

    if (isNil "_puid" || _puid == "") exitWith {["Exiting stats due to nil PUID"] call ALiVE_fnc_dump;};

    // Set player shotsFired
    GVAR(playerShotsFired) = [[primaryweapon player, 0, primaryweapon player, getText (configFile >> "cfgWeapons" >> primaryweapon player >> "displayName")]];

    // Send the counts to the server once a minute while they change, so they still count if this machine
    // crashes or drops out; the Abort button sends the last ones as before
    [_puid] spawn {
        params ["_uid"];
        private _sent = +GVAR(playerShotsFired);
        while {true} do {
            sleep 60;
            if !(GVAR(playerShotsFired) isEqualTo _sent) then {
                _sent = +GVAR(playerShotsFired);
                [_uid, _sent] remoteExec ["ALiVE_fnc_updateShotsFired", 2];
            };
        };
    };

    // Player eventhandlers

    // Addresses race condition at module start on client
    if (isNil QGVAR(groupTag)) then {
        private _waitTime = diag_tickTime + 100000;

        waitUntil {!isNil QGVAR(groupTag) || diag_tickTime > _waitTime};

        if (isNil QGVAR(groupTag)) then {GVAR(groupTag) = "Unknown";};
    };

    ["Adding Stats EHs to player %1", player] call ALiVE_fnc_dump;
    // Set up player fired
    player addEventHandler ["Fired", {_this call GVAR(fnc_playerfiredEH);}];

    // Set up handleDamage
    //    player addEventHandler ["handleDamage", {_this call GVAR(fnc_handleDamageEH);}];

    // Set up hit handler
    player addEventHandler ["hit", {_this call GVAR(fnc_hitEH);}];

    // Set up handleHeal - now handled on connection and broadcast to all connected machines
    //player addEventHandler ["handleHeal", {_this call GVAR(fnc_handleHealEH);}];

    // the War Room's live feed: the player is back after a death (the handler moves to the new body with the others)
    player addEventHandler ["Respawn", {
        params ["_unit"];
        if (!GVAR(ENABLED)) exitWith {};
        // the same identity fields as PlayerStart, so the War Room matches the two the same way
        GVAR(UPDATE_EVENTS) = [["Event","PlayerRespawn"], ["RoleKind", _unit call GVAR(fnc_roleKind)], ["PlayerSide", side (group _unit)],
            ["PlayerFaction", faction _unit], ["PlayerName", name _unit], ["PlayerType", typeOf _unit],
            ["PlayerClass", getText (configFile >> "cfgVehicles" >> typeOf _unit >> "displayName")], ["PlayerRank", rank _unit],
            ["Player", getPlayerUID _unit], ["GeoPos", position _unit], ["playerGroup", [_unit] call ALiVE_fnc_getPlayerGroup]];
        publicVariableServer QGVAR(UPDATE_EVENTS);
    }];

    // Set up non eventhandler checks
    // Combat Dive check using CBA per frame check
    [MOD(fnc_checkIsDiving), 30, [GVAR(ENABLED)]] call CBA_fnc_addPerFrameHandler;

    // Get player information and send player start event
    _name = name player;
    _class = getText (configFile >> "cfgVehicles" >> (typeof player) >> "displayName");
    _PlayerSide = side (group player); // group side is more reliable
    _PlayerFaction = faction player;


    // Setup the event data for player starting
    _data = [ ["Event","PlayerStart"] , ["RoleKind", player call GVAR(fnc_roleKind)] , ["PlayerSide",_PlayerSide] , ["PlayerFaction",_PlayerFaction], ["PlayerName",_name] ,["PlayerType",typeof player] , ["PlayerClass",_class] , ["PlayerRank", rank player], ["Player",_puid], ["GeoPos",position player], ["playerGroup", [player] call ALiVE_fnc_getPlayerGroup] ];
    GVAR(UPDATE_EVENTS) = _data;
    publicVariableServer QGVAR(UPDATE_EVENTS);

    ["STATISTICS INITIALISED for %1", player] call ALiVE_fnc_dump;
};


// Check for ACE and add eventhandler for ACE Medical deaths
// Add to all clients/servers in case AI is running locally on those machines
If (isClass (configFile >> "cfgMods" >> "ace") && GVAR(ENABLED)) then {
    ["Adding ACE Stats EHs to player %1", player] call ALiVE_fnc_dump;
    ["medical_onSetDead",
        {
            // ["ACE MEDICAL ON SETDEAD CALLED: %1", _this] call ALiVE_fnc_dump;
            [_this select 0, nil] call alive_sys_statistics_fnc_unitKilledEH;
        }
    ] call CBA_fnc_addEventHandler;
};

/*
VIEW - purely visual
- initialise menu
- frequent check to modify menu and display status
*/

TRACE_4("Adding menu",isDedicated,isHC,GVAR(ENABLED),GVAR(DISABLED));

if(!isDedicated && !isHC && GVAR(ENABLED)) then {
        // Initialise interaction key if undefined
        if(isNil "SELF_INTERACTION_KEY") then {SELF_INTERACTION_KEY = [221,[false,false,false]];};

        // if ACE spectator enabled, seto to allow exit
        if(!isNil "ace_fnc_startSpectator") then {ace_sys_spectator_can_exit_spectator = true;};

        // Initialise default map click command if undefined
        ISNILS(DEFAULT_MAPCLICK,"");

        TRACE_3("Menu pre-req",SELF_INTERACTION_KEY,ace_fnc_startSpectator,DEFAULT_MAPCLICK);

        // initialise main menu
        [
                "player",
                [] call ALiVE_fnc_menuKeys,
                -9500,
                [
                        "call ALIVE_fnc_statisticsMenuDef",
                        ["main", "alive_flexiMenu_rscPopup"]
                ]
        ] call CBA_fnc_flexiMenu_Add;
};

GVAR(statsInitialized) = true;

ADDON = true;


