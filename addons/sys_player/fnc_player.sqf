#include "\x\alive\addons\sys_player\script_component.hpp"
SCRIPT(player);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_player
Description:
Creates the server side object to store settings

Parameters:
Nil or Object - If Nil, return a new instance. If Object, reference an existing instance.
String - The selected function
Array - The selected parameters

Returns:
Any - The new instance or the result of the selected function and parameters

Attributes that can change:
Boolean - debug - Debug enabled
Boolean - allowReset - Enabled or disable reset function
Boolean - diffClass - Enabled or disable rejoin as different class function
Boolean - storeToDB - Enabled or disable auto save to external database
Boolean - allowManualSave - Enable or disable manual save
Boolean - allowSelfClear - Let players clear their own saved state from their ALiVE menu (default off)
integer - autoSaveTime - Interval between database saves
string - key - a unique id to represent the mission on this specific server

The popup menu will change to show status as functions are enabled and disabled.

Examples:
(begin example)
// Create instance by placing editor module and specifiying name myModule
(end)

See Also:
- <ALIVE_fnc_playerInit>
- <ALIVE_fnc_playerMenuDef>

Author:
Tupolov
Jman
Goldwep

Peer reviewed:
nil
---------------------------------------------------------------------------- */

#define SUPERCLASS ALIVE_fnc_baseClass
#define MAINCLASS ALIVE_fnc_Player

#define DEFAULT_INTERVAL 300

#define DEFAULT_RESET true
#define DEFAULT_DIFFCLASS false
#define DEFAULT_MANUALSAVE true
#define DEFAULT_SELFCLEAR false
#define DEFAULT_storeToDB false
#define DEFAULT_autoSaveTime 0

private ["_result", "_operation", "_args", "_logic", "_ops"];

_logic = _this param [0, objNull, [objNull,[]]];
_operation = _this param [1, "", [""]];
_args = _this param [2, objNull, [objNull,[],"",0,true,false]];

TRACE_3(QUOTE(ADDON),_logic, _operation, _args);


_result = true;

switch(_operation) do {
        case "create": {
                if (isServer) then {

                    // Ensure only one module is used
                    if !(isNil QUOTE(ADDON)) then {
                        _logic = ADDON;
                        ERROR_WITH_TITLE(str _logic, localize "STR_ALIVE_player_ERROR1");
                    } else {
                        _logic = (createGroup sideLogic) createUnit [QUOTE(ADDON), [0,0], [], 0, "NONE"];
                        ADDON = _logic;
                    };

                    //Push to clients
                    PublicVariable QUOTE(ADDON);
                };

                TRACE_1("Waiting for object to be ready",true);

                waituntil {!isnil QUOTE(ADDON)};

                TRACE_1("Creating class on all localities",true);

                // initialise module game logic on all localities
                ADDON setVariable ["super", QUOTE(SUPERCLASS)];
                ADDON setVariable ["class", QUOTE(MAINCLASS)];


                _result = ADDON;
        };
        case "init": {

            //Only one init per instance is allowed
            if !(isnil {_logic getVariable "initGlobal"}) exitwith {["SYS PLAYER - Only one init process per instance allowed! Exiting..."] call ALiVE_fnc_dump};

            //Start init
            _logic setVariable ["initGlobal", false];

            /*
            MODEL - no visual just reference data
            - module object stores parameters
            - Establish data handler on server
            - Establish data model on server and client
            */

            MOD(sys_player) = _logic;

            // Set Module Parameters as booleans. Each falls back to its editor default, so a module made by script that leaves
            // one out starts as the editor's would rather than failing to compile a missing value (F232).
            MOD(sys_player) setVariable ["enablePlayerPersistence", call compile (_logic getvariable ["enablePlayerPersistence", "true"])];
            MOD(sys_player) setVariable ["allowReset", call compile (_logic getvariable ["allowReset", "true"])];
            MOD(sys_player) setVariable ["allowDiffClass", call compile (_logic getvariable ["allowDiffClass", "false"])];
            MOD(sys_player) setVariable ["allowManualSave", call compile (_logic getvariable ["allowManualSave", "true"])];
            MOD(sys_player) setVariable ["allowSelfClear", call compile (_logic getvariable ["allowSelfClear", "false"])];
            MOD(sys_player) setVariable ["storeToDB", call compile (_logic getvariable ["storeToDB", "false"])];
            MOD(sys_player) setVariable ["autoSaveTime", call compile (_logic getvariable ["autoSaveTime", "0"])];

            MOD(sys_player) setVariable ["saveLoadout", call compile (_logic getvariable ["saveLoadout", "true"])];
            MOD(sys_player) setVariable ["saveAmmo", call compile (_logic getvariable ["saveAmmo", "true"])];
            MOD(sys_player) setVariable ["saveHealth", call compile (_logic getvariable ["saveHealth", "true"])];
            MOD(sys_player) setVariable ["savePosition", call compile (_logic getvariable ["savePosition", "true"])];
            MOD(sys_player) setVariable ["saveScores", call compile (_logic getvariable ["saveScores", "true"])];
            // Persist By: "player" (each player's own state, the default) or "slot" (the state of the slot played);
            // read through ALiVE_fnc_playerKey
            MOD(sys_player) setVariable ["persistBy", toLower (_logic getvariable ["persistBy", "player"])];

            MOD(sys_player) setVariable ["saved", false];

            MOD(sys_player) setVariable ["super", QUOTE(SUPERCLASS)];
            MOD(sys_player) setVariable ["class", QUOTE(MAINCLASS)];

            if !(_logic getVariable ["enablePlayerPersistence",true]) exitWith {
                _logic setVariable ["bis_fnc_initModules_activate",true];

                MOD(sys_player) setVariable ["init", true, true];
                MOD(sys_player) setVariable ["startupComplete", true, true];

                ["SYS PLAYER - Feature turned off! Exiting..."] call ALiVE_fnc_dump;
            };

            // DEFINE PLAYER DATA
            #include "playerData.hpp"

            // Create Player and Gear Store in memory on client and server
            GVAR(player_data) = [] call ALIVE_fnc_hashCreate;
            GVAR(gear_data) = [] call ALIVE_fnc_hashCreate;

             TRACE_4("SYS_PLAYER1", typename (MOD(sys_player) getvariable "allowReset"), MOD(sys_player) getvariable "allowDiffClass",MOD(sys_player) getvariable "allowManualSave",MOD(sys_player) getvariable "storeToDB" );


             if (isServer) then {

                    // Push to clients
                    publicVariable QMOD(sys_player);

                    TRACE_4("SYS_PLAYER2", typename (MOD(sys_player) getvariable "allowReset"), MOD(sys_player) getvariable "allowDiffClass",MOD(sys_player) getvariable "allowManualSave",MOD(sys_player) getvariable "storeToDB" );

                    //Wait for data to init?
                   // WaitUntil{sleep 0.3; !isNil "ALIVE_sys_data"};
                   TRACE_3("SYS_PLAYER LOGIC", MOD(sys_player), ALIVE_sys_data, ALIVE_sys_data_DISABLED);

                    // Check to see if data module has been placed
                    if (!isNil "ALIVE_sys_data") then {
                        // Grab the mission name
                        private ["_missionName"];

                        if (ALIVE_sys_data_DISABLED) exitWith {};


                        // Setup data handler
                        GVAR(datahandler) = [nil, "create"] call ALIVE_fnc_Data;
                        [GVAR(datahandler),"storeType",true] call ALIVE_fnc_Data;

                        _missionName = [missionName, "%20", "-"] call CBA_fnc_replace;

                        // Player saves sit with the mission date under this mission's
                        // _DATA name on this map (ALiVE_fnc_storeKeys).
                        MOD(sys_player) setVariable ["key", (["_DATA"] call ALiVE_fnc_storeKeys) select 0];

                        private ["_res"];
                        // Check that a dictionary is available before loading any player data

                        if (ALIVE_sys_data_dictionaryLoaded) then {
                            // Load Player Data for Mission
                            ["DATA: Loading player data for %1", _missionName] call ALIVE_fnc_dump;
                            _res = [MOD(sys_player), "loadPlayers", [false]] call ALIVE_fnc_player;
                        } else {
                            _res = "DICTIONARY NOT AVAILABLE";
                        };

                        // Check load players returned a hash
                        if ([_res] call ALIVE_fnc_isHash) then {
                            GVAR(player_data) = _res;

                            // every saved player, line by line, only when the saved data's debug is on
                            if (missionNamespace getVariable ["ALiVE_SYS_DATA_DEBUG_ON", false]) then { GVAR(player_data) call ALiVE_fnc_inspectHash };
                        };

	                    // if SP or player that hosts a session execute connected EH manually
	                    if (hasInterface) then {
	                        ["sys_player", name player, getplayerUID player, owner player] call ALIVE_fnc_player_onPlayerConnected;
	                    };

	                    // A player who is already on the server when the mission starts raises no connect event, and
	                    // the restore only ever started from that event: when the server started a mission again after
	                    // a save, with its players still connected, every one of them began at their editor spot. So
	                    // for the first few minutes hand each player in the mission to the connect handler as well. It
	                    // takes a player on once per connection, so one the event does reach isn't restored twice.
	                    [] spawn {
	                        private _until = diag_tickTime + 180;
	                        while {diag_tickTime < _until} do {
	                            {
	                                private _uid = getPlayerUID _x;
	                                if (_uid != "" && {!(_x isKindOf "HeadlessClient_F")} && {!(MOD(sys_player) getVariable [_uid + "_connectHandled", false])}) then {
	                                    ["sys_player", name _x, _uid, owner _x] call ALIVE_fnc_player_onPlayerConnected;
	                                };
	                            } forEach (allPlayers - [player]);
	                            sleep 5;
	                        };
	                    };

                        // Set true that player data has been loaded
                        MOD(sys_player) setVariable ["loaded", true, true];

                        TRACE_1("LOADED PLAYER DATA", _res);

                        TRACE_3("SYS_PLAYER DATA", MOD(sys_player), GVAR(player_data),GVAR(datahandler));
                    };

                    MOD(sys_player) setVariable ["init", true, true];
                    MOD(sys_player) setVariable ["startupComplete", true, true];

            } else {
                    if (hasInterface && (!isNil "ALIVE_sys_data" && {!ALIVE_sys_data_DISABLED})) then {
                        // any client side logic for model
                        TRACE_2("Adding player event handlers",isServer,isHC);

                         // Setup Put/Take EH
                         // This is required to ensure that the vest and uniform items are synched between client and server
                         // sends gear data to the server whenever there is a put/take event
                        if (_logic getvariable "saveLoadout") then {
                            player addEventHandler ["Put", {
                                private ["_gearHash","_unit"];
                                TRACE_1("SYS_PLAYER PUT EVENT",_this);
                                // Get player gear
                                _gearHash = [MOD(sys_player), "setGear", [player]] call ALIVE_fnc_player;
                                _unit = _this select 0;
                                [[MOD(sys_player), "updateGear", [_unit, _gearHash]], "ALiVE_fnc_player", false, false] call BIS_fnc_MP;

                            }];
                            player addEventHandler ["Take", {
                                private ["_gearHash","_unit"];
                                TRACE_1("SYS_PLAYER TAKE EVENT",_this);
                                _unit = _this select 0;
                                // Get player gear
                                _gearHash = [MOD(sys_player), "setGear", [player]] call ALIVE_fnc_player;
                                [[MOD(sys_player), "updateGear", [_unit, _gearHash]], "ALiVE_fnc_player", false, false] call BIS_fnc_MP;

                            }];
                        };
                    };
            };


            /*
            VIEW - purely visual
            - initialise menu
            - frequent check to modify menu and display status (ALIVE_fnc_playermenuDef)
            */

            TRACE_2("Adding menu",isDedicated,isHC);

            if(hasInterface) then {
                    // Initialise interaction key if undefined
                    if(isNil "SELF_INTERACTION_KEY") then {SELF_INTERACTION_KEY = [221,[false,false,false]];};

                    // if ACE spectator enabled, seto to allow exit
                    if(!isNil "ace_fnc_startSpectator") then {ace_sys_spectator_can_exit_spectator = true;};

                    TRACE_3("Menu pre-req",SELF_INTERACTION_KEY,ace_fnc_startSpectator,DEFAULT_MAPCLICK);

                    // initialise main menu
                    [
                            "player",
                            [] call ALiVE_fnc_menuKeys,
                            -9500,
                            [
                                    "call ALIVE_fnc_playerMenuDef",
                                    ["main", "alive_flexiMenu_rscPopup"]
                            ]
                    ] call CBA_fnc_flexiMenu_Add;
            };

            /*
            CONTROLLER  - coordination
            - frequent check if player is server admin (ALIVE_fnc_playermenuDef)
            - Tell the server that the player is connected
            - Spawn process to regularly save player data to an in memory store
            - Spawn process to regularly save to DB based on auto save time
            - setup event handler to load data on server start (OPC)
            - setup event handler to save data on server exit (OPD)
            - setup event handler to get player data on player connected (OPC)
            - setup event handler to set player data on player disconnected (OPD)
            - setup any event handlers needed on clientside
            */

            TRACE_2("Setting player guid on logic",isDedicated,isHC);
            // For players waituntil the player is valid then let server know.
            if(hasInterface) then {
                [] spawn {
                    private ["_puid"];
                    TRACE_1("SYS_PLAYER GETTING READY",player);

                    waitUntil { !(isNull player) };
                    sleep 0.2;

                    waitUntil {!isNil QMOD(sys_player)};
                    sleep 0.2;

                    _puid = getplayerUID player;
                    TRACE_1("SYS_PLAYER GUID SET", _puid);

                    MOD(sys_player) setVariable [_puid, true, true];

                    // Traits live on the player's own machine only, so they're shared for the server to save:
                    // at the start and whenever they change, checked every 10 s (NeisAEL, 30 Oct).
                    // The camouflage value is the player's own, not the one lowered by grass or bushes
                    [] spawn {
                        private _last = [];
                        while {true} do {
                            if (!isNull player) then {
                                private _now = (getAllUnitTraits player) apply { private _n = _x select 0; [_n, if (toLower _n == "camouflagecoef" && {!isNil "ALiVE_fnc_AIConcealment"}) then { ["original", [player]] call ALiVE_fnc_AIConcealment } else { player getUnitTrait _n }, (_x select 1) isEqualTo "custom"] };
                                if (_now isNotEqualTo _last || {isNil {player getVariable QGVAR(traits)}}) then {
                                    _last = _now;
                                    player setVariable [QGVAR(traits), _now, true];
                                };
                            };
                            sleep 10;
                        };
                    };

                    // Save initial start state on client if reset is allowed
                    sleep 20;
                    if (MOD(sys_player) getVariable ["allowReset", DEFAULT_RESET]) then {
                        // Save data on the client
                        private ["_playerHash","_gearHash"];

                        // Save gear on the client and server
                        _gearHash = [MOD(sys_player), "setGear", [player]] call MAINCLASS;
                        [[MOD(sys_player), "updateGear", [player, _gearHash]], "ALiVE_fnc_player", false, false] call BIS_fnc_MP;

                        //[0, {[ALIVE_sys_player,"updateGear", _this] call ALIVE_fnc_player}, [player, _gearHash] ] call CBA_fnc_globalExecute;
                        //["server",QMOD(sys_player),[[player, _gearHash],{[MOD(sys_player),"updateGear", _this] call ALIVE_fnc_player;}]] call ALIVE_fnc_BUS;

                        _playerHash = [MOD(sys_player), [player]] call ALIVE_fnc_setPlayer;
                        // Store playerhash on client
                        player setVariable [QGVAR(player_data), _playerHash];
                        GVAR(resetAvailable) = true;
                    };
                };
            } else {
                TRACE_2("NO SYS_PLAYER or ISDEDICATED/HC", isDedicated, isNil QMOD(sys_player));
            };

            // Set up any checks - autoStorePlayer
            if (isServer) then {

                // Called every 10 s: it counts its calls to time the saves to server memory
                // (every DEFAULT_INTERVAL) and the database writes (every Auto Save Interval).
                [ALiVE_fnc_autoStorePlayer, 10, [DEFAULT_INTERVAL, 10]] call CBA_fnc_addPerFrameHandler;

                // Inferno #885: capture player state the moment they drop. This
                // is the only save path in sys_player driven by an actual engine
                // disconnect. ALIVE_fnc_player_onPlayerDisconnected is not wired
                // to one despite the name - main's PlayerDisconnected EH
                // (main\XEH_postServerInit.sqf) runs ALiVE_fnc_onPlayerDisconnected,
                // which only decrements the player count. The sys_player function
                // is called by the Abort button (main\fnc_buttonAbort.sqf) and by
                // the sys_data_pns autosave, both with the unit still in play.
                // So an alt-F4 or a timeout saved nothing at all: those players
                // rejoined on the last autoStorePlayer pass, up to
                // DEFAULT_INTERVAL stale. HandleDisconnect fires on the real
                // drop and still receives the live unit object, which closes that
                // window without a separate uid->unit map.
                if (isNil QGVAR(disconnectEH)) then {
                    GVAR(disconnectEH) = addMissionEventHandler ["HandleDisconnect", {
                        params ["_unit","_id","_uid","_name"];

                        // "checkPlayer" sets the kicked flag on the unit so the
                        // wrong-class kick does not overwrite a good save, but the
                        // only place that ever cleared it again was the Abort path
                        // in ALIVE_fnc_player_onPlayerDisconnected. A kicked slot
                        // therefore stayed flagged, and every later player in it
                        // silently lost their disconnect save. Honour it once here,
                        // then clear it so the flag does not outlive the kick.
                        private _kicked = !isNull _unit && {_unit getVariable [QGVAR(kicked), false]};
                        if (_kicked) then {
                            _unit setVariable [QGVAR(kicked), false, true];
                        };

                        // Only once their restore is in: somebody who drops before it lands still
                        // holds the fresh spawn, and saving that would replace the record they own.
                        private _save = _uid != ""
                            && {!isNull _unit}
                            && {MOD(sys_player) getVariable ["enablePlayerPersistence", false]}
                            && {!_kicked}
                            && {MOD(sys_player) getVariable [_uid + "_restored", false]};

                        // #885 comment (UnRealxInferno): never persist a dead,
                        // downed or unconscious state - see PLAYER_STATE_UNSAVEABLE.
                        // Bailing here keeps the disconnect-specific log; the
                        // "setPlayer" case below repeats the check so the periodic
                        // autoStorePlayer pass cannot store it either.
                        if (_save && {PLAYER_STATE_UNSAVEABLE(_unit)}) then {
                            _save = false;
                            ["SYS_PLAYER - DISCONNECT SAVE SKIPPED, %1 IS NOT ALIVE", _name] call ALiVE_fnc_dump;
                            // and leaving must not be the way out of it: the last good save is marked so the
                            // rejoin puts them back down or dead rather than up and well
                            [MOD(sys_player), "leftWhileDown", [_unit, _uid, _name]] call ALIVE_fnc_player;
                        };

                        if (_save) then {
                            [MOD(sys_player), "setPlayer", [_unit, _uid]] call ALIVE_fnc_player;
                            ["SYS_PLAYER - SAVED STATE ON DISCONNECT FOR %1", _name] call ALiVE_fnc_dump;
                        };

                        // Somebody who has gone is no longer loaded, and this is the only place that can
                        // say so now. The flag is raised when a player's data finishes loading and the
                        // connect side waits on it before going looking for their unit, but the only
                        // place that ever lowered it again is the Abort path this handler exists because
                        // nothing reaches. Left standing, the next connection reads a flag raised by the
                        // session before, walks straight through the wait, and races the lookup that
                        // wait is there to protect. Cleared whether or not the save above happened,
                        // because either way they have left.
                        if (_uid != "") then {
                            MOD(sys_player) setVariable [_uid, false, true];
                            // whatever of their squad still waits for them is in the save now; the wait itself ends (#1352)
                            private _turn = "ALiVE_squadWaiting_" + _uid + "_turn";
                            missionNamespace setVariable [_turn, 1 + (missionNamespace getVariable [_turn, 0])];
                            ["left", [_uid]] call ALiVE_fnc_recruitSquad;
                            // gone before their restore was in: their squad is brought back at the next join
                            if !(MOD(sys_player) getVariable [_uid + "_restored", false]) then { MOD(sys_player) setVariable [_uid + "_squadRestored", nil] };
                            // and they are no longer restored, so timed saves leave them alone
                            // until their next connection has been restored again
                            MOD(sys_player) setVariable [_uid + "_restored", nil];
                            // and their next connection is restored afresh (the connect handler takes a player
                            // on once per connection)
                            MOD(sys_player) setVariable [_uid + "_connectHandled", nil];
                        };

                        // Never claim the body - let the engine handle it as before
                        false
                    }];
                };

            };

            // Eventhandlers for other stuff here

            // Setup player eventhandler to handle get player calls
            if(hasInterface) then {
                ["getPlayer", {[MOD(sys_player),(_this select 1)] call ALIVE_fnc_getPlayer;} ] call CBA_fnc_addLocalEventHandler;
            };

            //TRACE_4("SYS_PLAYER", _logic getvariable "allowReset", _logic getvariable "allowDiffClass",_logic getvariable "allowManualSave",_logic getvariable "storeToDB" );
            TRACE_4("SYS_PLAYER4", typename (MOD(sys_player) getvariable "allowReset"), MOD(sys_player) getvariable "allowDiffClass",MOD(sys_player) getvariable "allowManualSave",MOD(sys_player) getvariable "storeToDB" );

            _logic setVariable ["bis_fnc_initModules_activate",true];


            TRACE_1("After module init",_logic);
            //"Player Persistence - Initialisation Completed" call ALiVE_fnc_logger;
        };

        case "allowReset": {
                _result = [_logic,_operation,_args,DEFAULT_RESET] call ALIVE_fnc_OOsimpleOperation;
        };
        case "allowDiffClass": {
                _result = [_logic,_operation,_args,DEFAULT_DIFFCLASS] call ALIVE_fnc_OOsimpleOperation;
        };
        case "allowManualSave": {
                _result = [_logic,_operation,_args,DEFAULT_MANUALSAVE] call ALIVE_fnc_OOsimpleOperation;
        };
        case "allowSelfClear": {
                _result = [_logic,_operation,_args,DEFAULT_SELFCLEAR] call ALIVE_fnc_OOsimpleOperation;
        };
        case "storeToDB": {
                _result = [_logic,_operation,_args,DEFAULT_storeToDB] call ALIVE_fnc_OOsimpleOperation;
        };
        case "autoSaveTime": {
                _result = [_logic,_operation,_args,DEFAULT_autoSaveTime] call ALIVE_fnc_OOsimpleOperation;
        };
        case "debug": {
                if (typeName _args == "BOOL") then {
                    _logic setVariable ["debug", _args];
                } else {
                    _args = _logic getVariable ["debug", false];
                };
                if (typeName _args == "STRING") then {
                        if(_args == "true") then {_args = true;} else {_args = false;};
                        _logic setVariable ["debug", _args];
                };
                ASSERT_TRUE(typeName _args == "BOOL",str _args);
                // _logic call ?

                if(_args) then {
                    // _logic call ?
                };
                _result = _args;
        };
        case "loadPlayers": {
                    // Load all players from external DB into player store
                    if (_logic getVariable ["storeToDB",DEFAULT_storeToDB]) then {
                        _result = [GVAR(datahandler), "bulkLoad", ["sys_player", _logic getvariable "key", _args select 0]] call ALIVE_fnc_Data;
                        TRACE_1("Loading player data", _result);
                    };
        };
        case "savePlayers": {
                    // Save all players to external DB
                    private ["_ondisconnect","_check"];
                    _ondisconnect = _args select 0;
                    _check = _logic getVariable ["storeToDB", false];
                    TRACE_1("STORE TO DB",_check);
                    if (_check) then {
                        TRACE_1("",GVAR(player_data));
                        _result = [GVAR(datahandler), "bulkSave", ["sys_player", GVAR(player_data), _logic getvariable "key", _ondisconnect]] call ALIVE_fnc_Data;
                    };
        };
        case "getGear": {
                    // Get loadout data from gear store on client and apply to player object on client
                    private ["_gearHash","_unit"];
                    _unit  = _args select 0;

                    // Check that the hash is found
                     if ([GVAR(gear_data), ([_unit] call ALiVE_fnc_playerKey)] call CBA_fnc_hashHasKey) then {

                            // Grab player data from memory store
                            _gearHash = [GVAR(gear_data), [_unit] call ALiVE_fnc_playerKey] call ALIVE_fnc_hashGet;
                            TRACE_1("GET GEAR", _gearHash);

                            // Execute getGear on local client
                            [_unit, _gearHash] call ALiVE_fnc_getGear;

                            _result = true;
                    } else {
                        TRACE_1("SYS_PLAYER GEAR DATA DOES NOT EXIST",_unit);
                        _result = false;
                    };
        };
        case "setGear": {
                        // Set player data to player store
                        private ["_gearHash","_unit"];
                        _unit  = _args select 0;
                        _gearHash = [_logic, _args] call ALIVE_fnc_setGear;
                        if (isNil QGVAR(gear_data)) then {
                            GVAR(gear_data) = [] call ALIVE_fnc_hashCreate;
                        };
                        [GVAR(gear_data), [_unit] call ALiVE_fnc_playerKey] call ALIVE_fnc_hashRem;
                        [GVAR(gear_data), [_unit] call ALiVE_fnc_playerKey, _gearHash] call ALIVE_fnc_hashSet;
                        _result = _gearHash;
        };
        case "updateGear": {
                    // Needed so that changes on client are reflected on server gear store
                     private ["_gearHash","_unit","_tmpHash","_updateGear"];
                    _unit  = _args select 0;
                    _gearHash = _args select 1;
                    // Update GVAR player data
                    if (isNil QGVAR(gear_data)) then {
                        GVAR(gear_data) = [] call ALIVE_fnc_hashCreate;
                    };
                    [GVAR(gear_data), [_unit] call ALiVE_fnc_playerKey] call ALIVE_fnc_hashRem;
                    [GVAR(gear_data), [_unit] call ALiVE_fnc_playerKey, _gearHash] call ALIVE_fnc_hashSet;
                    // A restore sends its gear with a third element set. The player counts as
                    // restored for timed saves once that gear is in, marked in the same message,
                    // so a timed save can never pair the restore with the gear from before it.
                    if (_args param [2, false, [false]]) then {
                        _logic setVariable [(getPlayerUID _unit) + "_restored", true];
                    };
                    _result = _gearHash;
        };
        case "pushGear": {
                    // Runs where the player is local, for a timed save: send the server the gear
                    // they carry now, which it otherwise only hears about on a container visit.
                    private _unit = _args select 0;
                    if (local _unit && {_logic getVariable ["saveLoadout", true]}) then {
                        private _gearHash = [_logic, "setGear", [_unit]] call MAINCLASS;
                        [[_logic, "updateGear", [_unit, _gearHash]], "ALiVE_fnc_player", false, false] call BIS_fnc_MP;
                    };
                    _result = true;
        };
        case "getPlayer": {
                   // Get player data from player store and apply to player object on client
                    private ["_playerHash","_unit"];
                    _unit  = _args select 0;
                    _owner = _args select 1;
                    // the body this player joined in, so the squad save never keeps it as one of their AI (fnc_setPlayer)
                    if (!isNull _unit && {getPlayerUID _unit != ""}) then { _unit setVariable ["ALiVE_sys_player_ownerUID", getPlayerUID _unit, true] };

                    // Puts a saved group back as it was (fnc_setPlayer "squad" and "hcTeams"): members who were dead
                    // or gone when the player saved are taken out, the rest get their kit, place, health and seat
                    // back, and members who joined during play are made again. Kit, facing and seats are set where
                    // each one is local. Returns [put back, taken out, made again].
                    private _restoreGroup = {
                        params ["_sqGrp", "_squad", ["_ownUID", ""], ["_addOnly", false], ["_isHC", false]];
                        private _bySlot = createHashMap;
                        // Another player's recruits aren't this player's squad (#1352): the ones standing in the group are
                        // left alone, and none is made again while that player's recruits are on the map. This
                        // player's own can be on the map too, in a group they led before.
                        private _recruitsOut = [];
                        {
                            private _by = _x getVariable ["ALiVE_recruitedBy", ""];
                            if (!_isHC && {_by != ""} && {!isPlayer _x} && {alive _x} && {_by != _ownUID || {(_addOnly || {group _x != _sqGrp}) && {(group _x) getVariable ["ALiVE_hcTeam", ""] == ""}}}) then { _recruitsOut pushBackUnique _by };
                        } forEach allUnits;
                        { _bySlot set [_x select 0, _x] } forEach _squad;
                        private _put = {
                            params ["_ai", "_e"];
                            _e params ["", "", "_loadout", "_pos", "_dir", "_dmg", "_vehID", "_role", ["_rec", []], ["_insignia", ""]];
                            // a recruit gets his marks back, so the Recruitment menu and his Dismiss action know him (#1240)
                            if (_rec isEqualType [] && {count _rec >= 2}) then {
                                _rec params [["_by", ""], ["_cost", 0], ["_rcode", ""], ["_rskill", -1], ["_kills", 0], ["_rkit", []]];
                                // the kit he was recruited with, for Rearm Recruits (#1226)
                                if (_rkit isEqualType [] && {_rkit isNotEqualTo []}) then { _ai setVariable ["ALiVE_recruitLoadout", _rkit, true] };
                                _ai setVariable ["ALiVE_recruited", true, true];
                                _ai setVariable ["ALiVE_recruitedBy", _by, true];
                                _ai setVariable ["ALiVE_recruitCost", _cost, true];
                                _ai setVariable ["ALiVE_recruitCode", _rcode, true];
                                _ai setVariable ["ALiVE_recruitKills", _kills, true];
                                if (_rskill isEqualType 0 && {_rskill >= 0}) then {
                                    _ai setVariable ["ALiVE_recruitSkill", _rskill, true];
                                    [_ai, _rskill] remoteExecCall ["setSkill", _ai];
                                };
                            };
                            if (_loadout isEqualType [] && {_loadout isNotEqualTo []}) then { [_ai, _loadout] remoteExecCall ["setUnitLoadout", _ai] };
                            // the shoulder patch goes with the uniform, which the loadout replaced; sent after it, to the same machine (#1228)
                            if (_insignia isEqualType "" && {_insignia != ""}) then { [_ai, _insignia] remoteExecCall ["BIS_fnc_setUnitInsignia", _ai] };
                            _ai setDamage _dmg;
                            private _veh = objNull;
                            if (_vehID isNotEqualTo "NONE") then {
                                private _i = vehicles findIf { (_x getVariable ["vehicleID", vehicleVarName _x]) == _vehID };
                                if (_i >= 0) then { _veh = vehicles select _i };
                            };
                            if (isNull _veh) then {
                                _ai setPosATL _pos;
                                [_ai, _dir] remoteExecCall ["setDir", _ai];
                            } else {
                                _role params [["_r", "cargo"], ["_idx", -1], ["_path", []]];
                                // A squadmate can change hands as the player connects (seen with AI slots on: the
                                // server's at first, the player's a moment later), and a move sent during that is
                                // lost. Sent again to whoever has him, every 2 s, until he sits in it.
                                [_ai, _veh, _r, _idx, _path] spawn {
                                    params ["_ai", "_veh", "_r", "_idx", "_path"];
                                    for "_try" from 1 to 5 do {
                                        if (isNull _ai || {!alive _ai} || {isNull _veh} || {vehicle _ai == _veh}) exitWith {};
                                        // the group has to own the vehicle, or AI of a player's group get straight back out. Sent
                                        // to its leader's machine: sent to the group itself, the order never arrived (#1304)
                                        [group _ai, _veh] remoteExecCall ["addVehicle", leader group _ai];
                                        switch (_r) do {
                                            case "driver": {
                                                [_ai, _veh] remoteExecCall ["assignAsDriver", _ai];
                                                [_ai, _veh] remoteExecCall ["moveInDriver", _ai];
                                            };
                                            case "cargo": {
                                                if (_idx >= 0) then {
                                                    [_ai, [_veh, _idx]] remoteExecCall ["assignAsCargoIndex", _ai];
                                                    [_ai, [_veh, _idx]] remoteExecCall ["moveInCargo", _ai];
                                                } else {
                                                    [_ai, _veh] remoteExecCall ["assignAsCargo", _ai];
                                                    [_ai, _veh] remoteExecCall ["moveInCargo", _ai];
                                                };
                                            };
                                            default {
                                                [_ai, [_veh, _path]] remoteExecCall ["assignAsTurret", _ai];
                                                [_ai, [_veh, _path]] remoteExecCall ["moveInTurret", _ai];
                                            };
                                        };
                                        sleep 2;
                                    };
                                    if (isNull _ai || {!alive _ai}) exitWith {};
                                    if (vehicle _ai != _veh) exitWith {
                                        _ai setPos (_veh getPos [4, (getDir _veh) + 180]);
                                        ["SYS_PLAYER - %1 could not be put back in %2 (%3), left beside it", _ai, _veh, _r] call ALiVE_fnc_dump;
                                    };
                                    // and told to stay in it
                                    [[_ai], true] remoteExecCall ["allowGetIn", _ai];
                                    [[_ai], true] remoteExecCall ["orderGetIn", _ai];
                                };
                            };
                        };
                        private _found = [];
                        private _gone = 0;
                        private _back = 0;
                        private _made = 0;
                        {
                            private _slot = _x getVariable ["ALiVE_squadSlot", -1];
                            // a slot a player now holds is taken: made again it would stand beside them as a copy
                            if (isPlayer _x && {_slot >= 0} && {!_addOnly}) then { _found pushBack _slot };
                            if (!isPlayer _x && {_slot >= 0} && {_isHC || {(_x getVariable ["ALiVE_recruitedBy", ""]) in ["", _ownUID]}}) then {
                                private _e = _bySlot getOrDefault [_slot, []];
                                // squad mates who waited only come on top: nobody in the group is changed or taken out
                                if (_addOnly) exitWith {};
                                if (_e isEqualTo []) then {
                                    // never one in a playable slot: that slot would be gone for whoever joins later
                                    if !(_x in playableUnits) then {
                                        deleteVehicle _x;
                                        _gone = _gone + 1;
                                    };
                                } else {
                                    _found pushBack _slot;
                                    // a mission changed since the save keeps the unit it now has
                                    if (typeOf _x == (_e select 1)) then { [_x, _e] call _put; _back = _back + 1 };
                                };
                            };
                        } forEach (units _sqGrp);
                        {
                            private _cls = _x select 1;
                            private _by = (_x param [8, []]) param [0, ""];
                            if (!((_x select 0) in _found) && {isClass (configFile >> "CfgVehicles" >> _cls)} && {!(_by in _recruitsOut)}) then {
                                private _slot = _x select 0;
                                if (_addOnly) then {
                                    // one who never left the map comes over, unless a player's group has him now
                                    private _there = allUnits select { alive _x && {!isPlayer _x} && {(_x getVariable ["ALiVE_squadOf", ""]) == _ownUID} && {(_x getVariable ["ALiVE_squadSlot", -1]) == _slot} && {typeOf _x == _cls} };
                                    if (_there isNotEqualTo []) exitWith {
                                        if ((units (group (_there select 0))) findIf { isPlayer _x } < 0) then { [_there select 0] joinSilent _sqGrp };
                                        _slot = -1;
                                    };
                                    // numbers of their own, past every one in the group
                                    _slot = 100;
                                    { _slot = _slot max (1 + (_x getVariable ["ALiVE_squadSlot", -1])) } forEach (units _sqGrp);
                                };
                                if (_slot < 0) exitWith {};
                                private _ai = _sqGrp createUnit [_cls, _x select 3, [], [0, 6] select _addOnly, ["CAN_COLLIDE", "NONE"] select _addOnly];
                                if (!isNull _ai) then {
                                    _ai setVariable ["ALiVE_squadSlot", _slot, true];
                                    [_ai, _x] call _put;
                                    _made = _made + 1;
                                };
                            };
                        } forEach _squad;
                        [_back, _gone, _made]
                    };

                    // Persisting by slot, a slot with no save of its own yet takes the joining player's own save
                    // (from persisting by player) instead, so a campaign switched from player to slot doesn't
                    // start everyone from scratch. Once per player save: it is marked with the slot it went to,
                    // and setPlayer writes a fresh record without the mark if persisting by player is ever
                    // turned back on. Persisting by player and side (#1144), it goes only to the side it was made
                    // on, by its saved class: carried to the other side, a BLUFOR join would get the OPFOR kit and
                    // position back, the very thing the setting is for.
                    private _key = [_unit] call ALiVE_fnc_playerKey;
                    private _uid = getPlayerUID _unit;
                    if (_uid != "") then { MOD(sys_player) setVariable [_uid + "_key", _key] };
                    if (
                        _key != _uid
                        && {_uid != ""}
                        && {!([GVAR(player_data), _key] call CBA_fnc_hashHasKey)}
                        && {[GVAR(player_data), _uid] call CBA_fnc_hashHasKey}
                    ) then {
                        private _own = [GVAR(player_data), _uid] call ALIVE_fnc_hashGet;
                        private _bySide = (MOD(sys_player) getVariable ["persistBy", "player"]) == "side";
                        private _sideOk = !_bySide || {
                            private _cls = [_own, "class", ""] call ALIVE_fnc_hashGet;
                            _cls isEqualType "" && {isClass (configFile >> "CfgVehicles" >> _cls)}
                                && {getNumber (configFile >> "CfgVehicles" >> _cls >> "side") == getNumber (configFile >> "CfgVehicles" >> typeOf _unit >> "side")}
                        };
                        if (_sideOk && {([_own, "carriedToSlot", ""] call ALIVE_fnc_hashGet) isEqualTo ""}) then {
                            // a copy, without the database's document id and revision, which belong to the player's
                            // own document (the slot's is a new one), and without his old class, which by slot is
                            // the slot's: left in, a different one stops his AI squad being brought to him below.
                            // By player and side the class stays, and is checked as it is by player.
                            private _copy = [_own] call ALIVE_fnc_hashCopy;
                            { [_copy, _x] call ALIVE_fnc_hashRem } forEach (["_id", "_rev", "class"] - ([[], ["class"]] select _bySide));
                            [_own, "carriedToSlot", _key] call ALIVE_fnc_hashSet;
                            [GVAR(player_data), _key, _copy] call ALIVE_fnc_hashSet;
                            ["SYS_PLAYER - %1 has no save yet, so %2's own save from persisting by player is carried over to it (once)", _key, name _unit] call ALiVE_fnc_dump;
                        };
                    };

                    // A pass from the admin menu (#1181): the next player back in a class other than their saved one
                    // keeps their save, as Allow Different Class would let them, and the pass is then spent. It lapses
                    // unused after the time the admin gave it. The save takes the class they came back as, before
                    // anything reads it, so every check below and the client's (checkPlayer) sees a match. A mark sent
                    // to the client separately could arrive after the restore and turn them away anyway.
                    if (isMultiplayer && {serverTime < (_logic getVariable ["diffClassPassUntil", -1])} && {[GVAR(player_data), _key] call CBA_fnc_hashHasKey}) then {
                        private _rec = [GVAR(player_data), _key] call ALIVE_fnc_hashGet;
                        private _savedClass = [_rec, "class", typeOf _unit] call ALIVE_fnc_hashGet;
                        if (_savedClass isEqualType "" && {_savedClass != typeOf _unit} && {!(_logic getVariable ["allowDiffClass", false])}) then {
                            _logic setVariable ["diffClassPassUntil", -1, true];
                            [_rec, "class", typeOf _unit] call ALIVE_fnc_hashSet;
                            ["SYS_PLAYER - %1 rejoined as %2 (saved as %3) on the admin's one-time pass, which is now used", name _unit, typeOf _unit, _savedClass] call ALiVE_fnc_dump;
                        };
                    };

                    // The AI of the player's group are numbered by their place in it the first time they are seen, so a
                    // save can name each one and a load find it again: the same mission lines them up the same way
                    // every time.
                    { if (!isPlayer _x && {(_x getVariable ["ALiVE_squadSlot", -1]) < 0}) then { _x setVariable ["ALiVE_squadSlot", _forEachIndex, true] } } forEach (units group _unit);

                    // High Command teams (Helios on Discord, 8 Nov). Once the High Command module has linked them to
                    // this player, each team is named after its callsign and its men numbered like the squad above,
                    // the first time they are seen, and kept in a list for the save (fnc_setPlayer "hcTeams"), so a
                    // team wiped out later is still saved as gone. Then, once a session, each saved team is put back
                    // as the squad is below. sys_profile leaves the teams as live groups, so the module links the
                    // same ones on every load.
                    if (_logic getVariable ["savePosition", true]) then {
                        [_logic, _unit, _key, _restoreGroup] spawn {
                            params ["_logic", "_unit", "_key", "_restoreGroup"];
                            private _t = time;
                            waitUntil { sleep 2; isNull _unit || {((hcAllGroups _unit) - [group _unit]) isNotEqualTo []} || {time - _t > 120} };
                            if (isNull _unit || {((hcAllGroups _unit) - [group _unit]) isEqualTo []}) exitWith {};
                            private _seenKey = _key + "_hcSeen";
                            private _seen = _logic getVariable [_seenKey, []];
                            {
                                private _grp = _x;
                                if ((_grp getVariable ["ALiVE_hcTeam", ""]) == "") then {
                                    _grp setVariable ["ALiVE_hcTeam", groupId _grp, true];
                                    { if (!isPlayer _x && {(_x getVariable ["ALiVE_squadSlot", -1]) < 0}) then { _x setVariable ["ALiVE_squadSlot", _forEachIndex, true] } } forEach (units _grp);
                                };
                                if ((_seen findIf { (_x select 1) isEqualTo _grp }) < 0) then { _seen pushBack [_grp getVariable "ALiVE_hcTeam", _grp] };
                            } forEach ((hcAllGroups _unit) - [group _unit]);
                            _logic setVariable [_seenKey, _seen];

                            if !([GVAR(player_data), _key] call CBA_fnc_hashHasKey) exitWith {};
                            private _playerHash = [GVAR(player_data), _key] call ALIVE_fnc_hashGet;
                            private _teams = [_playerHash, "hcTeams", "NONE"] call ALIVE_fnc_hashGet;
                            private _once = _key + "_hcRestored";
                            if (
                                !(_teams isEqualType [])
                                || {_logic getVariable [_once, false]}
                                || {!(typeOf _unit == ([_playerHash, "class", typeOf _unit] call ALIVE_fnc_hashGet) || {!isMultiplayer} || {_logic getVariable ["allowDiffClass", false]})}
                            ) exitWith {};
                            _logic setVariable [_once, true];
                            {
                                _x params ["_team", "_members"];
                                private _i = _seen findIf { (_x select 0) == _team };
                                if (_i < 0 || {isNull ((_seen select _i) select 1)}) then {
                                    ["SYS_PLAYER - %1's High Command team %2 was saved but is not under their command now, left as it is", name _unit, _team] call ALiVE_fnc_dump;
                                } else {
                                    private _r = [(_seen select _i) select 1, _members, "", false, true] call _restoreGroup;
                                    ["SYS_PLAYER - %1's High Command team %2 restored: %3 put back, %4 who were dead or gone at the save taken out, %5 made again", name _unit, _team, _r select 0, _r select 1, _r select 2] call ALiVE_fnc_dump;
                                };
                            } forEach _teams;
                        };
                    };

                    // No recruits wait for this player yet; a list from an earlier connection may still be held
                    ["hold", [_uid, []]] call ALiVE_fnc_recruitSquad;
                    // a group of their own they led before (ALiVE_fnc_recruitSquad "leadOwn"), empty now
                    if (_uid != "") then { { if ((_x getVariable ["ALiVE_recruitOwnGroup", ""]) == _uid && {units _x isEqualTo []}) then { deleteGroup _x } } forEach allGroups };
                    private _waitKey = "ALiVE_squadWaiting_" + _uid;
                    private _waitTurn = 1 + (missionNamespace getVariable [_waitKey + "_turn", 0]);
                    missionNamespace setVariable [_waitKey + "_turn", _waitTurn];
                    missionNamespace setVariable [_waitKey, []];
                    missionNamespace setVariable ["ALiVE_squadWaitingN", 0, owner _unit];

                    // Check that the hash is found
                     if ([GVAR(player_data), _key] call CBA_fnc_hashHasKey) then {

                            // Grab player data from memory store
                            _playerHash = [GVAR(player_data), _key] call ALIVE_fnc_hashGet;
                            TRACE_1("GET PLAYER", _playerHash);

                            // The saved recruits are held here until the player's machine says they are back, so a
                            // save made before that keeps them (#1352)
                            ["hold", [_uid, [_playerHash, "recruits", []] call ALIVE_fnc_hashGet]] call ALiVE_fnc_recruitSquad;

                            // Execute getplayer on local client using CBA_fnc_remoteLocalEvent
                            [ "getPlayer", [_unit, [_unit, _playerHash]] ] call CBA_fnc_whereLocalEvent;

                            // A player who led their group when they saved leads it again. While they were away an AI
                            // of the group took over, and the player came back under it. Done here, not in the client's
                            // restore (playerData.hpp "leader"), because selectLeader only works where the group is
                            // local, which is often not the player's machine; the server knows its owner.
                            private _wasLeader = ([_playerHash, "leader", false] call ALIVE_fnc_hashGet) isEqualTo true;
                            private _grp = group _unit;
                            // whether the group is theirs to have back: they lead it, or they did and no player does now
                            private _leads = !(["kept", [_unit]] call ALiVE_fnc_recruitSquad) && {leader _grp == _unit || {_wasLeader && {!isPlayer leader _grp}}};
                            // Only from an AI: a player who leads the group now keeps it. A save made in one group's
                            // leader slot otherwise made the player leader of any group they joined after, over the
                            // players leading it, and a mission that ends the game for a non-leader in a lead role
                            // then turned them away on every rejoin (AshTrayBY, #1181)
                            if (_wasLeader && {leader _grp != _unit} && {alive _unit} && {isPlayer leader _grp}) then {
                                ["SYS_PLAYER - %1 led their group when they saved; %2, a player, leads the group they are in now and keeps it", name _unit, name leader _grp] call ALiVE_fnc_dump;
                            };
                            if (_wasLeader && {leader _grp != _unit} && {alive _unit} && {!isPlayer leader _grp}) then {
                                private _was = name leader _grp;
                                if (local _grp) then {
                                    _grp selectLeader _unit;
                                } else {
                                    [_grp, _unit] remoteExecCall ["selectLeader", groupOwner _grp];
                                };
                                ["SYS_PLAYER - %1 led their group when they saved and leads it again (it was %2)", name _unit, _was] call ALiVE_fnc_dump;
                            };

                            // Only the player goes back to where they saved. Their AI squadmates start from the
                            // editor on every load and walk out to them, and one of the player's own class looks
                            // like a copy of them: the "clone" of #822. So when the player leads their group,
                            // its living AI on foot are brought to where the player is put back. Not when:
                            // - the player saved inside a vehicle, as the restore then seats them in it wherever
                            //   it now stands;
                            // - the client is about to turn the player away for rejoining as a different class
                            //   (checkPlayer), which would leave the squad stranded at the old spot;
                            // - an AI is already within 100 m of it, so a reconnect mid-mission leaves a squad in
                            //   cover where it is.
                            // Each one gets a clear spot on dry land near the saved position, or stays where it is
                            // if none turns up: from a position, getPos [distance, heading] gives the seabed's
                            // depth over water. setPos works on them wherever they are local.
                            private _savedPos = [_playerHash, "position", []] call ALIVE_fnc_hashGet;
                            if (
                                _logic getVariable ["savePosition", true]
                                && {([_playerHash, "squad", "NONE"] call ALIVE_fnc_hashGet) isEqualTo "NONE"}
                                && {count _savedPos > 1}
                                && {_leads}
                                && {([_playerHash, "vehicle", "NONE"] call ALIVE_fnc_hashGet) == "NONE"}
                                && {typeOf _unit == ([_playerHash, "class", typeOf _unit] call ALIVE_fnc_hashGet) || {!isMultiplayer} || {_logic getVariable ["allowDiffClass", false]}}
                            ) then {
                                private _moved = 0;
                                {
                                    if (!isPlayer _x && {alive _x} && {vehicle _x == _x} && {_x distance2D _savedPos > 100}) then {
                                        private _unitClass = typeOf _x;
                                        private _spot = [];
                                        for "_i" from 1 to 4 do {
                                            if (_spot isEqualTo []) then {
                                                private _try = (_savedPos getPos [3 + random 4, random 360]) findEmptyPosition [0, 10, _unitClass];
                                                if (_try isNotEqualTo [] && {!surfaceIsWater _try}) then {_spot = _try};
                                            };
                                        };
                                        if (_spot isNotEqualTo []) then {
                                            _x setPos _spot;
                                            _moved = _moved + 1;
                                        };
                                    };
                                } forEach (units group _unit - [_unit]);
                                if (_moved > 0) then {
                                    ["SYS_PLAYER - %1 AI of %2's squad brought to where they were restored", _moved, name _unit] call ALiVE_fnc_dump;
                                };
                            };

                            // Never into a group another player leads: its AI were taken for this player's squad, and those
                            // not in the save were deleted, that player's recruits included (#1352).
                            // The AI squad saved with a player who led their group (fnc_setPlayer): members who were dead
                            // or gone when the player saved are taken out, the rest get their kit, place, health and seat
                            // back, and members who joined during play are made again. Kit, facing and seats are set where
                            // each one is local.
                            private _squad = [_playerHash, "squad", "NONE"] call ALIVE_fnc_hashGet;
                            // once a session: a player who drops and comes back finds the squad as the server kept it
                            private _sqOnce = (getPlayerUID _unit) + "_squadRestored";
                            if (
                                _squad isEqualType []
                                && {_logic getVariable ["savePosition", true]}
                                && {!(MOD(sys_player) getVariable [_sqOnce, false])}
                                && {_leads}
                                && {typeOf _unit == ([_playerHash, "class", typeOf _unit] call ALIVE_fnc_hashGet) || {!isMultiplayer} || {_logic getVariable ["allowDiffClass", false]}}
                            ) then {
                                MOD(sys_player) setVariable [_sqOnce, true];
                                private _r = [group _unit, _squad, _uid] call _restoreGroup;
                                ["SYS_PLAYER - %1's AI squad restored: %2 put back, %3 who were dead or gone at the save taken out, %4 made again", name _unit, _r select 0, _r select 1, _r select 2] call ALiVE_fnc_dump;
                            };

                            // Back in a group another player leads (#1352): the squad mates of the save wait until this player
                            // leads a group, and every save keeps them (fnc_setPlayer). Their own recruits wait on the
                            // player's machine, from the save's own list of them; a save made by an older version as they
                            // left has that list empty and the recruits only among the squad. Editor-placed mates who
                            // stand in the group again after a restart, or whose slot a player has now, are there already.
                            private _waiting = [_playerHash, "squadWaiting", []] call ALIVE_fnc_hashGet;
                            _waiting = if (_waiting isEqualType []) then { +_waiting } else { [] };
                            private _ownList = [_playerHash, "recruits", []] call ALIVE_fnc_hashGet;
                            private _listed = _ownList isEqualType [] && {_ownList isNotEqualTo []};
                            if (_uid != "" && {!_leads} && {_squad isEqualType []} && {_logic getVariable ["savePosition", true]} && {!(MOD(sys_player) getVariable [_sqOnce, false])}) then {
                                MOD(sys_player) setVariable [_sqOnce, true];
                                private _here = (units _grp) select { alive _x && {(_x getVariable ["ALiVE_recruitedBy", ""]) == ""} };
                                _waiting append ((+_squad) select {
                                    private _e = _x;
                                    private _by = (_e param [8, []]) param [0, ""];
                                    // (no exitWith in here: it would end the select)
                                    if (_by == "") then {
                                        (_here findIf { (_x getVariable ["ALiVE_squadSlot", -1]) == (_e select 0) && {typeOf _x == (_e select 1)} }) < 0
                                    } else {
                                        if (_by == _uid) then { !_listed } else {
                                            // another player's: theirs come back with them when their own save has them
                                            private _byKey = MOD(sys_player) getVariable [_by + "_key", _by];
                                            private _theirs = if ([GVAR(player_data), _byKey] call CBA_fnc_hashHasKey) then { [[GVAR(player_data), _byKey] call ALIVE_fnc_hashGet, "recruits", []] call ALIVE_fnc_hashGet } else { [] };
                                            !(_theirs isEqualType []) || {_theirs isEqualTo []}
                                        }
                                    }
                                });
                            };
                            if (_uid != "" && {_waiting isNotEqualTo []}) then {
                                missionNamespace setVariable [_waitKey, _waiting];
                                missionNamespace setVariable ["ALiVE_squadWaitingN", count _waiting, owner _unit];
                                // tells the player, when no recruits of the save's list do (ALiVE_fnc_recruitSquad)
                                if (!_listed) then { ["restore", [_unit, []]] remoteExec ["ALiVE_fnc_recruitSquad", _unit] };
                                [_unit, _uid, _waitKey, _waitTurn, _waiting, _restoreGroup] spawn {
                                    params ["_unit", "_uid", "_waitKey", "_waitTurn", "_waiting", "_restoreGroup"];
                                    private _now = objNull;
                                    private _mine = { (missionNamespace getVariable [_waitKey + "_turn", 0]) == _waitTurn };
                                    waitUntil {
                                        sleep 2;
                                        // the body they have now: they can die and come back while they wait
                                        _now = (allPlayers select { getPlayerUID _x == _uid }) param [0, _unit];
                                        !(call _mine) || {alive _now && {getPlayerUID _now == _uid} && {vehicle _now == _now} && {["leads", [_now, true]] call ALiVE_fnc_recruitSquad}}
                                    };
                                    // they left and came back since: that connection looks after them
                                    if !(call _mine) exitWith {};
                                    { _x set [3, getPosATL _now]; _x set [6, "NONE"]; _x set [7, []] } forEach _waiting;
                                    private _r = [group _now, _waiting, _uid, true] call _restoreGroup;
                                    missionNamespace setVariable [_waitKey, []];
                                    missionNamespace setVariable ["ALiVE_squadWaitingN", 0, owner _now];
                                    ["SYS_PLAYER - %1 leads a group now: %2 waiting squad mates, %3 made again", name _now, count _waiting, _r select 2] call ALiVE_fnc_dump;
                                };
                                ["SYS_PLAYER - %1 is back in a group %2 leads: %3 squad mates of the save wait until %1 leads a group", name _unit, name leader _grp, count _waiting] call ALiVE_fnc_dump;
                            };

                            _result = true;
                    } else {
                        if ([_logic,"debug"] call MAINCLASS) then {
                            ["SYS_PLAYER PLAYER DATA DOES NOT EXIST for connecting unit: %1",_unit] call ALiVE_fnc_dump;
                        };
                        _result = false;
                    };
        };
        case "getPlayerSaveTime": {
                    private ["_playerHash","_puid"];
                    // Get the time of the last player save for a specific player
                    _puid = _args select 0;
                    _playerHash = [GVAR(player_data), _puid] call ALIVE_fnc_hashGet;
                    // Somebody who drops before their slot resolves, or before their first save, has no
                    // entry here, and asking for one that is not there removes the variable rather than
                    // returning an empty one. The read below then takes the disconnect handler down with
                    // it, and the flag that says this player has finished leaving is never cleared, so
                    // their next connect walks straight through the gate that waits on it. Zero is the
                    // honest answer to when they last saved: never.
                    if (isNil "_playerHash") exitWith {_result = 0};
                    _result =  [_playerHash, "lastSaveTime"] call ALIVE_fnc_hashGet;
        };
        case "setPlayer": {
                        // Set player data to player store
                        private ["_playerHash","_unit","_puid"];
                        _unit  = _args select 0;
                        // The HandleDisconnect save passes the UID explicitly:
                        // getPlayerUID is already empty on a dropping unit, and an
                        // empty key would file the record under "" and lose it on
                        // rejoin. Every other caller omits it and keeps the old
                        // getPlayerUID behaviour.
                        _puid = _args param [1, getPlayerUID _unit, [""]];
                        if (_puid == "") then {
                            TRACE_1("SYS_PLAYER NO UID FOR PLAYER SAVE",_unit);
                            _result = false;
                        } else { if (_puid in (MOD(sys_player) getVariable ["clearedUIDs", []])) then {
                            // their saved state was cleared (ALiVE_fnc_ProfileNameSpaceClearParts "player:<UID>"): nothing
                            // of theirs is saved again until their next connection, which starts them afresh
                            // (ALIVE_fnc_player_onPlayerConnected lifts the hold)
                            if !(MOD(sys_player) getVariable [_puid + "_clearedSaid", false]) then {
                                MOD(sys_player) setVariable [_puid + "_clearedSaid", true];
                                ["SYS_PLAYER - %1 (%2) IS NOT SAVED: THEIR SAVED STATE WAS CLEARED, UNTIL THEY NEXT JOIN", name _unit, _puid] call ALiVE_fnc_dump;
                            };
                            _result = false;
                        } else {
                            // Inferno #885: this is the single choke point for the
                            // server player store - autoStorePlayer, the Abort
                            // button path, the sys_playeroptions manual save and
                            // the HandleDisconnect save all land
                            // here. Guarding it (rather than any one caller) is
                            // what makes "leave the last good save standing" hold:
                            // the periodic autostore would otherwise write a dead
                            // player's state mid-window and restore it on rejoin.
                            // A player sent off for joining in the wrong role keeps the record they own.
                            if (PLAYER_STATE_UNSAVEABLE(_unit) || {_unit getVariable [QGVAR(kicked), false]}) then {
                                // Plain log, not TRACE - a release build compiles the
                                // trace out, so there was no way to tell the guard
                                // fired. autoStorePlayer walks the playable units
                                // every DEFAULT_INTERVAL, so this repeats once per
                                // interval while someone is down: keep it
                                // informational and name the player, the state and
                                // the fact the earlier save still stands, so a
                                // repeat reads as the same player still down.
                                ["SYS_PLAYER - SAVE SKIPPED FOR %1 (%2), UNIT IS %3 - LAST GOOD SAVE KEPT", name _unit, _puid, [toUpper (lifeState _unit), "SENT OFF FOR THE WRONG ROLE"] select (_unit getVariable [QGVAR(kicked), false])] call ALiVE_fnc_dump;
                                // The last good save is marked the same way as for a player who leaves while down, so a
                                // server restart or the mission's end while they are still down doesn't bring them back
                                // up and well. Their next good save is a fresh record without the mark.
                                if !(_unit getVariable [QGVAR(kicked), false]) then {
                                    [MOD(sys_player), "leftWhileDown", [_unit, _puid, name _unit, true]] call ALIVE_fnc_player;
                                };
                                _result = false;
                            } else {
                                _playerHash = [_logic, [_unit, _puid]] call ALIVE_fnc_setPlayer;
                                // kept under the slot when persisting by slot, else under the player
                                private _key = [_unit, _puid] call ALiVE_fnc_playerKey;
                                // a player's own save that was carried over to a slot keeps saying so when an unnamed slot
                                // (saved by player) rewrites it, so it is carried only once
                                if ((MOD(sys_player) getVariable ["persistBy", "player"]) == "slot" && {[GVAR(player_data), _key] call CBA_fnc_hashHasKey}) then {
                                    private _carried = [[GVAR(player_data), _key] call ALIVE_fnc_hashGet, "carriedToSlot", ""] call ALIVE_fnc_hashGet;
                                    if (_carried isNotEqualTo "") then { [_playerHash, "carriedToSlot", _carried] call ALIVE_fnc_hashSet };
                                };
                                [GVAR(player_data), _key] call ALIVE_fnc_hashRem;
                                [GVAR(player_data), _key, _playerHash] call ALIVE_fnc_hashSet;
                                _result = _playerHash;
                            };
                        }; };
        };
        case "leftWhileDown": {
                // A player who left while dead or down kept their last good save (#885: a dead or downed state is
                // never stored), so rejoining brought them back up and well where that save was: leaving was a
                // way out of being down. The save is now marked, and the restore (ALIVE_fnc_getPlayer) acts on it:
                // - down with ACE (which saves and restores its own unconscious state): the save takes where they
                //   lay and ACE's medical state, so they come back unconscious there, out of any vehicle;
                // - dead, or down without ACE: they come back dead and respawn as the mission allows.
                // Never alive from a dead state either way. A later good save writes a fresh record without the mark.
                // quiet: the timed save marking a player still here, every interval while they are down
                _args params ["_unit", "_uid", ["_name", ""], ["_quiet", false]];
                _result = "";
                if (isNull _unit || {_uid == ""}) exitWith {};
                private _key = [_unit, _uid] call ALiVE_fnc_playerKey;
                private _rec = [GVAR(player_data), _key] call ALIVE_fnc_hashGet;
                if (isNil "_rec") exitWith {};
                private _aceDown = alive _unit
                    && {!isNil "ace_medical_fnc_serializeState"}
                    && {_unit getVariable ["ACE_isUnconscious", false]};
                if (_aceDown) then {
                    private _at = if (vehicle _unit == _unit) then { getPosATL _unit } else {
                        // out of the vehicle, beside where it stands
                        private _p = (getPosATL vehicle _unit) getPos [5, random 360];
                        [_p select 0, _p select 1, 0]
                    };
                    [_rec, "position", _at] call ALIVE_fnc_hashSet;
                    [_rec, "dir", getDir _unit] call ALIVE_fnc_hashSet;
                    [_rec, "vehicle", "NONE"] call ALIVE_fnc_hashSet;
                    [_rec, "seat", "NONE"] call ALIVE_fnc_hashSet;
                    [_rec, "damage", damage _unit] call ALIVE_fnc_hashSet;
                    [_rec, "aceMedical", [_unit] call ace_medical_fnc_serializeState] call ALIVE_fnc_hashSet;
                };
                _result = ["dead", "down"] select _aceDown;
                [_rec, "leftDown", _result] call ALIVE_fnc_hashSet;
                if (_quiet) exitWith {};
                ["SYS_PLAYER - %1 LEFT WHILE %2: THE REJOIN PUTS THEM BACK %3", _name, ["DEAD OR DOWN", "DOWN (ACE)"] select _aceDown, ["DEAD, TO RESPAWN", "DOWN WHERE THEY LAY"] select _aceDown] call ALiVE_fnc_dump;
        };
        case "rejoinDeath": {
                // A player put back dead on rejoin (ALIVE_fnc_getPlayer, left while dead or down): killed here on the
                // server, the only place the game takes the killer from setDamage, with the player as killer and
                // instigator, so the debrief and the Killed handlers credit no one else (#1192)
                // Only a player, and only from their own machine: what a client sends is checked here, not taken on
                // trust, so no client can have the server kill someone else
                _args params [["_unit", objNull, [objNull]]];
                if (!isServer || {isNull _unit} || {!isPlayer _unit} || {!alive _unit}) exitWith {};
                if (isRemoteExecuted && {remoteExecutedOwner != 2} && {owner _unit != remoteExecutedOwner}) exitWith {};
                _unit setDamage [1, true, _unit, _unit];
        };
        case "checkPlayer": {
                   // Check to see if the player joining has the same class as the one stored in memory
                private ["_unit","_type","_trigger"];
                _unit = _args select 0;
                _type = _args select 1;
                // Only on a server: turning the player away there sends them back to the slot list, but in
                // single player the player is the whole mission, so the trigger below ended it with Mission
                // Passed on every load of a save made as another unit (after a team switch, say). There the
                // save goes onto the unit being played, as Allow Different Class does.
                if (typeOf _unit != _type && _unit == player && isMultiplayer && !(MOD(sys_player) getVariable ["allowDiffClass",false])) then {
                    cutText [format["You cannot rejoin this server with a different class (expected %1)", getText (configFile>>"cfgVehicles">>_type>>"displayName")] , "PLAIN DOWN"];
                    _unit setVariable [QGVAR(kicked), true, true];
                    _trigger = createtrigger ["emptydetector", [0,0]];
                    _trigger settriggertype "end6";
                    _trigger settriggerstatements ["true","",""];
                };
        };
        case "manualSavePlayer": {
            private ["_playerHash","_unit","_gearHash"];
            _unit  = _args select 0;

            //Update gear
            _gearHash = [MOD(sys_player), "setGear", [_unit]] call MAINCLASS;
            [[MOD(sys_player), "updateGear", [_unit, _gearHash]], "ALiVE_fnc_player", false, false] call BIS_fnc_MP;
            //[0, {[ALIVE_sys_player,"updateGear", _this] call ALIVE_fnc_player}, [_unit, _gearHash] ] call CBA_fnc_globalExecute;
            //["server",QMOD(sys_player),[[player, _gearHash],{[MOD(sys_player),"updateGear", [_this select 0, _this select 1]] call ALIVE_fnc_player;}]] call ALIVE_fnc_BUS;

            // Process a request from a player to save on server
            [[MOD(sys_player), "setPlayer", _args], "ALiVE_fnc_player", false, false] call BIS_fnc_MP;
            //[0, {[ALIVE_sys_player, "setPlayer", _this] call ALIVE_fnc_player}, _args] call CBA_fnc_globalExecute;
            //["server",QMOD(sys_player),[[MOD(sys_player), "setPlayer", _args],{call ALiVE_fnc_player}]] call ALIVE_fnc_BUS;

            // Save data on the client too?
            _playerHash = [_logic, _args] call ALIVE_fnc_setPlayer;

             TRACE_2("MANUAL PLAYER SAVE", _unit, _playerHash);

            // Store playerhash on client
            player setVariable [QGVAR(player_data), _playerHash];
            GVAR(resetAvailable) = true;

            _result = _playerHash;
        };
        case "resetPlayer": {
            // Return the player state to the previous start state
            private ["_playerHash","_unit","_gearHash"];
            _unit  = _args select 0;

            // Check that the hash is found
             if ([_unit getVariable [QGVAR(player_data),[]]] call ALIVE_fnc_isHash) then {

                    // Grab player data from local player object
                    _playerHash = _unit getVariable QGVAR(player_data);
                    TRACE_2("RESET PLAYER", _unit, _playerHash);

                    // Execute getplayer on local client
                    [_logic, [_unit,  _playerHash]] call ALIVE_fnc_getPlayer;

                    _result = true;
            } else {
                TRACE_1("SYS_PLAYER PLAYER DATA DOES NOT EXIST",_unit);
                _result = false;
            };

        };
        case "destroy": {

                [_logic, "debug", false] call MAINCLASS;

                if (isServer) then {
                        // if server

                                _logic setVariable ["super", nil];
                                _logic setVariable ["class", nil];
                                _logic setVariable ["init", nil];
                                // and publicVariable to clients
                                MOD(sys_player) = _logic;
                                publicVariable QMOD(sys_player);
                                [_logic, "destroy"] call SUPERCLASS;
                };



                if(hasInterface) then {
                        // remove main menu
                        [
                                "player",
                                [SELF_INTERACTION_KEY],
                                [] call ALiVE_fnc_menuKeys,
                                -9500,
                                [
                                        "call playerMenuDef",
                                        ["main", "alive_flexiMenu_rscPopup"]
                                ]
                        ] call CBA_fnc_flexiMenu_Remove;
                };
        };
        default {
            _result = [_logic, _operation, _args] call SUPERCLASS;
        };
};
TRACE_1("SYS PLAYER - output",_result);
_result;
