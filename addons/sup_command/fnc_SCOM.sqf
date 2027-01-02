//#define DEBUG_MODE_FULL
#include "\x\alive\addons\sup_command\script_component.hpp"
SCRIPT(SCOM);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_SCOM
Description:
command and control

Parameters:
Nil or Object - If Nil, return a new instance. If Object, reference an existing instance.
String - The selected function
Array - The selected parameters

Returns:
Any - The new instance or the result of the selected function and parameters

Attributes:
Nil - init - Intiate instance
Nil - destroy - Destroy instance

Examples:
[_logic, "debug", true] call ALiVE_fnc_SCOM;

See Also:
- <ALIVE_fnc_SCOMInit>

Author:
SpyderBlack / ARJay
Jman

Peer Reviewed:
---------------------------------------------------------------------------- */

#define SUPERCLASS ALIVE_fnc_baseClass
#define MAINCLASS ALIVE_fnc_SCOM
#define MTEMPLATE "ALiVE_SCOM_%1"
#define DEFAULT_DEBUG false
#define DEFAULT_STATE "INIT"
#define DEFAULT_SIDE "WEST"
#define DEFAULT_FACTION "BLU_F"
#define DEFAULT_MARKER []
#define DEFAULT_SELECTED_INDEX 0
#define DEFAULT_SELECTED_VALUE ""
#define DEFAULT_SCALAR 0
#define DEFAULT_COMMAND_STATE [] call ALIVE_fnc_hashCreate
#define DEFAULT_SCOM_LIMIT "SIDE"

// Display components
#define SCOMTablet_CTRL_MainDisplay 12001

// sub menu generic
#define SCOMTablet_CTRL_SubMenuBack 12006
#define SCOMTablet_CTRL_SubMenuAbort 12010
#define SCOMTablet_CTRL_Title 12007

// command interface elements
#define SCOMTablet_CTRL_BL1 12014
#define SCOMTablet_CTRL_BL2 12015
#define SCOMTablet_CTRL_BL3 12016
#define SCOMTablet_CTRL_BR1 12017
#define SCOMTablet_CTRL_BR2 12018
#define SCOMTablet_CTRL_BR3 12019
#define SCOMTablet_CTRL_MapRight 12021
#define SCOMTablet_CTRL_MainMap 12022
#define SCOMTablet_CTRL_IntelTypeTitle 12023
#define SCOMTablet_CTRL_IntelTypeList 12024
#define SCOMTablet_CTRL_IntelStatus 12025
#define SCOMTablet_CTRL_EditMap 12026
#define SCOMTablet_CTRL_EditList 12027
#define SCOMTablet_CTRL_WaypointList 12028
#define SCOMTablet_CTRL_WaypointTypeList 12029
#define SCOMTablet_CTRL_WaypointSpeedList 12030
#define SCOMTablet_CTRL_WaypointFormationList 12031
#define SCOMTablet_CTRL_WaypointBehavourList 12032
#define SCOMTablet_CTRL_IntelRenderTarget 12033

// Control Macros
#define SCOM_getControl(disp,ctrl) ((findDisplay ##disp) displayCtrl ##ctrl)
#define SCOM_getSelData(ctrl) (lbData[##ctrl,(lbCurSel ##ctrl)])


private ["_result"];

TRACE_1("SCOM - input",_this);

params [
    ["_logic", objNull, [objNull]],
    ["_operation", "", [""]],
    ["_args", objNull, [objNull,[],"",0,true,false]]
];
_result = true;

switch (_operation) do {

    default {

        _result = _this call SUPERCLASS;

    };

    case "destroy": {

        if (isServer) then {
            // if server
            _logic setVariable ["super", nil];
            _logic setVariable ["class", nil];

            [_logic, "destroy"] call SUPERCLASS;
        };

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

        _result = _args;

    };

    case "opsLimit": {

        _result = [_logic,_operation,_args,DEFAULT_SCOM_LIMIT,["SIDE","FACTION","ALL"]] call ALIVE_fnc_OOsimpleOperation;

    };

    case "scomOpsAllowSpectate": {

        if (typeName _args == "BOOL") then {
            _logic setVariable ["scomOpsAllowSpectate", _args];
        } else {
            _args = _logic getVariable ["scomOpsAllowSpectate", false];
        };
        if (typeName _args == "STRING") then {
                if(_args == "true") then {_args = true;} else {_args = false;};
                _logic setVariable ["scomOpsAllowSpectate", _args];
        };
        ASSERT_TRUE(typeName _args == "BOOL",str _args);

        _result = _args;

    };

    case "scomOpsAllowInstantJoin": {

        if (typeName _args == "BOOL") then {
            _logic setVariable ["scomOpsAllowInstantJoin", _args];
        } else {
            _args = _logic getVariable ["scomOpsAllowInstantJoin", false];
        };
        if (typeName _args == "STRING") then {
                if(_args == "true") then {_args = true;} else {_args = false;};
                _logic setVariable ["scomOpsAllowInstantJoin", _args];
        };
        ASSERT_TRUE(typeName _args == "BOOL",str _args);

        _result = _args;

    };

    case "scomOpsAllowImageIntelligence": {

        if (typeName _args == "BOOL") then {
            _logic setVariable ["scomOpsAllowImageIntelligence", _args];
        } else {
            _args = _logic getVariable ["scomOpsAllowImageIntelligence", false];
        };
        if (typeName _args == "STRING") then {
                if(_args == "true") then {_args = true;} else {_args = false;};
                _logic setVariable ["scomOpsAllowImageIntelligence", _args];
        };
        ASSERT_TRUE(typeName _args == "BOOL",str _args);

        _result = _args;

    };

    case "scomOpsAllowPlayerObjectives": {

        if (typeName _args == "BOOL") then {
            _logic setVariable ["scomOpsAllowPlayerObjectives", _args];
        } else {
            _args = _logic getVariable ["scomOpsAllowPlayerObjectives", true];
        };
        if (typeName _args == "STRING") then {
                if(_args == "true") then {_args = true;} else {_args = false;};
                _logic setVariable ["scomOpsAllowPlayerObjectives", _args];
        };
        ASSERT_TRUE(typeName _args == "BOOL",str _args);

        _result = _args;

    };

    case "scomOpsObjectiveCooldown": {

        if (typeName _args == "SCALAR") then {
            _logic setVariable ["scomOpsObjectiveCooldown", _args];
        } else {
            _args = _logic getVariable ["scomOpsObjectiveCooldown", 300];
        };
        if (typeName _args == "STRING") then {
                _args = parseNumber _args;
                _logic setVariable ["scomOpsObjectiveCooldown", _args];
        };
        ASSERT_TRUE(typeName _args == "SCALAR",str _args);

        _result = _args;

    };

    case "scomOpsMaxPlayerObjectives": {

        if (typeName _args == "SCALAR") then {
            _logic setVariable ["scomOpsMaxPlayerObjectives", _args];
        } else {
            _args = _logic getVariable ["scomOpsMaxPlayerObjectives", 3];
        };
        if (typeName _args == "STRING") then {
                _args = parseNumber _args;
                _logic setVariable ["scomOpsMaxPlayerObjectives", _args];
        };
        ASSERT_TRUE(typeName _args == "SCALAR",str _args);

        _result = _args;

    };

    case "intelLimit": {

        _result = [_logic,_operation,_args,DEFAULT_SCOM_LIMIT,["SIDE","FACTION","ALL"]] call ALIVE_fnc_OOsimpleOperation;

    };

    case "state": {

        _result = [_logic,_operation,_args,DEFAULT_STATE] call ALIVE_fnc_OOsimpleOperation;

    };

    case "side": {

        _result = [_logic,_operation,_args,DEFAULT_SIDE] call ALIVE_fnc_OOsimpleOperation;

    };

    case "faction": {

        _result = [_logic,_operation,_args,DEFAULT_FACTION] call ALIVE_fnc_OOsimpleOperation;

    };

    case "commandState": {

        _result = [_logic,_operation,_args,DEFAULT_COMMAND_STATE] call ALIVE_fnc_OOsimpleOperation;

    };

    case "marker": {

        _result = [_logic,_operation,_args,DEFAULT_MARKER] call ALIVE_fnc_OOsimpleOperation;

    };

    case "objMarkers": {

        // objectives-layer markers get their own slot - "marker" is a single
        // list shared by the intel and ops views and its cleanup loops never
        // reset it, so sharing it would clobber the group markers

        _result = [_logic,_operation,_args,DEFAULT_MARKER] call ALIVE_fnc_OOsimpleOperation;

    };

    case "logMarkers": {

        // the Intel Log's markers, a slot of their own like objMarkers

        _result = [_logic,_operation,_args,DEFAULT_MARKER] call ALIVE_fnc_OOsimpleOperation;

    };

    case "cmdMarkers": {

        // the Commander's Picture markers, a slot of their own like logMarkers

        _result = [_logic,_operation,_args,DEFAULT_MARKER] call ALIVE_fnc_OOsimpleOperation;

    };

    case "clearCmdMarkers": {

        {
            deleteMarkerLocal _x;
        } foreach ([_logic,"cmdMarkers"] call MAINCLASS);

        [_logic,"cmdMarkers",[]] call MAINCLASS;

    };

    case "clearLogMarkers": {

        {
            deleteMarkerLocal _x;
        } foreach ([_logic,"logMarkers"] call MAINCLASS);

        [_logic,"logMarkers",[]] call MAINCLASS;

    };

    case "cmdObjLeave": {

        // leaving the Commander page's Objectives view: the Operations page gets its own commander and view back, a late
        // reply is dropped (it needs the objectives view), and the markers and map click go

        private _commandState = [_logic,"commandState"] call MAINCLASS;
        if !([_commandState,"cmdObjOn",false] call ALIVE_fnc_hashGet) exitwith {};
        ([_commandState,"cmdObjKeep",[DEFAULT_SELECTED_VALUE,"GROUPS"]] call ALIVE_fnc_hashGet) params ["_keepOpcom","_keepMode"];
        [_commandState,"cmdObjOn",false] call ALIVE_fnc_hashSet;
        [_commandState,"opsOPCOMSelectedValue",_keepOpcom] call ALIVE_fnc_hashSet;
        [_commandState,"opsViewMode",[_keepMode,"GROUPS"] select (_keepMode == "OBJECTIVES")] call ALIVE_fnc_hashSet;
        [_commandState,"opsObjectivesSelectedID",""] call ALIVE_fnc_hashSet;
        [_commandState,"opsObjectiveDesignatePos",[]] call ALIVE_fnc_hashSet;
        [_logic,"commandState",_commandState] call MAINCLASS;
        [_logic,"clearObjMarkers"] call MAINCLASS;
        if (!isNull (findDisplay SCOMTablet_CTRL_MainDisplay)) then {
            private _editMap = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditMap);
            _editMap ctrlSetEventHandler ["MouseButtonDown", ""];
            _editMap ctrlSetEventHandler ["MouseButtonDblClick", ""];
        };

    };

    case "clearObjMarkers": {

        {
            deleteMarkerLocal _x;
        } foreach ([_logic,"objMarkers"] call MAINCLASS);

        [_logic,"objMarkers",[]] call MAINCLASS;

    };

    case "init": {

        //Only one init per instance is allowed
        if !(isnil {_logic getVariable "initGlobal"}) exitwith {["SUP Command - Only one init process per instance allowed! Exiting..."] call ALiVE_fnc_dump};

        //Start init
        _logic setVariable ["initGlobal", false];

        private["_debug"];

        _logic setVariable ["super", SUPERCLASS];
        _logic setVariable ["class", MAINCLASS];
        _logic setVariable ["moduleType", "ALIVE_SCOM"];
        _logic setVariable ["startupComplete", false];

        _debug = [_logic, "debug"] call MAINCLASS;

        ALIVE_SUP_COMMAND = _logic;

        if (isServer) then {

            // create the command handler
            ALIVE_commandHandler = [nil,"create"] call ALIVE_fnc_commandHandler;
            [ALIVE_commandHandler, "init"] call ALIVE_fnc_commandHandler;
            [ALIVE_commandHandler, "debug", _debug] call ALIVE_fnc_commandHandler;

            // player-objectives config + per-player cooldown registry
            [ALIVE_commandHandler, "playerObjectivesEnabled", [_logic,"scomOpsAllowPlayerObjectives"] call MAINCLASS] call ALiVE_fnc_hashSet;
            [ALIVE_commandHandler, "playerObjectiveCooldown", [_logic,"scomOpsObjectiveCooldown"] call MAINCLASS] call ALiVE_fnc_hashSet;
            [ALIVE_commandHandler, "maxPlayerObjectives", [_logic,"scomOpsMaxPlayerObjectives"] call MAINCLASS] call ALiVE_fnc_hashSet;
            [ALIVE_commandHandler, "playerObjectiveCooldowns", [] call ALIVE_fnc_hashCreate] call ALiVE_fnc_hashSet;
            // objectives can also be set from the map, with a marker whose text starts with "obj"
            if ([ALIVE_commandHandler, "playerObjectivesEnabled", false] call ALiVE_fnc_hashGet) then {
                [ALIVE_commandHandler, "opsWatchMarkers"] call ALIVE_fnc_commandHandler;
            };

            // the Commander seat (C2ISTAR's Commander Seat setting): who holds each side's, and the disconnect watch
            [ALIVE_commandHandler, "cmdSeatWatch"] call ALIVE_fnc_commandHandler;

            // mirror the tab limits onto the server handler so caller-side authorization
            // reads the authoritative Eden value, never a client-supplied one
            [ALIVE_commandHandler, "opsLimit", [_logic,"opsLimit"] call MAINCLASS] call ALiVE_fnc_hashSet;
            [ALIVE_commandHandler, "intelLimit", [_logic,"intelLimit"] call MAINCLASS] call ALiVE_fnc_hashSet;

            // mirror the feature toggles too so the server enforces them, not just the UI
            [ALIVE_commandHandler, "scomOpsAllowInstantJoin", [_logic,"scomOpsAllowInstantJoin"] call MAINCLASS] call ALiVE_fnc_hashSet;
            [ALIVE_commandHandler, "scomOpsAllowSpectate", [_logic,"scomOpsAllowSpectate"] call MAINCLASS] call ALiVE_fnc_hashSet;
            [ALIVE_commandHandler, "scomOpsAllowImageIntelligence", [_logic,"scomOpsAllowImageIntelligence"] call MAINCLASS] call ALiVE_fnc_hashSet;

        };

        if (hasInterface) then {

            _logic setVariable ["startupComplete", true];

            // set the player side

            private ["_playerSide","_sideNumber","_sideText","_playerFaction"];

            waitUntil {
                sleep 1;
                ((str side group player) != "UNKNOWN")
            };

            _playerSide = side group player;
            _sideNumber = [_playerSide] call ALIVE_fnc_sideObjectToNumber;
            _sideText = [_sideNumber] call ALIVE_fnc_sideNumberToText;

            if(_sideText == "CIV") then {
                _playerFaction = faction player;
                _playerSide = _playerFaction call ALiVE_fnc_factionSide;
                _sideNumber = [_playerSide] call ALIVE_fnc_sideObjectToNumber;
                _sideText = [_sideNumber] call ALIVE_fnc_sideNumberToText;
            };

            [_logic,"side",_sideText] call MAINCLASS;


            // set the player faction

            _playerFaction = faction player;

            [_logic,"faction",_playerFaction] call MAINCLASS;

            // set the command state

            private ["_commandState"];

            _commandState = [_logic,"commandState"] call MAINCLASS;

            [_commandState,"commandInterface",DEFAULT_SELECTED_VALUE] call ALIVE_fnc_hashSet;

            // intel state

            private _enableImageIntelligence = [_logic,"scomOpsAllowImageIntelligence"] call MAINCLASS;

            private _intelTypeOptions = ["Commander Objectives","Unit Marking"];
            private _intelTypeValues = ["Objectives","Marking"];

            if (_enableImageIntelligence) then {
                _intelTypeOptions pushback "Imagery";
                _intelTypeValues pushback "IMINT";
            };

            [_commandState,"intelTypeOptions",_intelTypeOptions] call ALIVE_fnc_hashSet;
            [_commandState,"intelTypeValues",_intelTypeValues] call ALIVE_fnc_hashSet;
            [_commandState,"intelTypeSelectedIndex",DEFAULT_SELECTED_INDEX] call ALIVE_fnc_hashSet;
            [_commandState,"intelTypeSelectedValue",DEFAULT_SELECTED_VALUE] call ALIVE_fnc_hashSet;

            //[_commandState,"intelListOptions",[]] call ALIVE_fnc_hashSet;
            [_commandState,"intelListValues",[]] call ALIVE_fnc_hashSet;

            [_commandState,"intelSelectedIMINTSource",objNull] call ALIVE_fnc_hashSet;
            [_commandState,"intelIMINTCamera",objNull] call ALIVE_fnc_hashSet;
            [_commandState,"intelIMINTZoomLevel", 0.1] call ALIVE_fnc_hashSet;

            [_commandState,"intelOPCOMOptions",[]] call ALIVE_fnc_hashSet;
            [_commandState,"intelOPCOMValues",[]] call ALIVE_fnc_hashSet;
            [_commandState,"intelOPCOMSelectedIndex",DEFAULT_SELECTED_INDEX] call ALIVE_fnc_hashSet;
            [_commandState,"intelOPCOMSelectedValue",DEFAULT_SELECTED_VALUE] call ALIVE_fnc_hashSet;

            // ops state

            [_commandState,"opsGroupInstantJoin",false] call ALIVE_fnc_hashSet;
            [_commandState,"opsGroupInstantJoinContinuation",false] call ALIVE_fnc_hashSet;
            [_commandState,"opsGroupInstantJoinPlayerID",getPlayerUID player] call ALIVE_fnc_hashSet;
            [_commandState,"opsGroupInstantJoinProfileID",""] call ALIVE_fnc_hashSet;
            [_commandState,"opsGroupInstantJoinPlayerPosition",position player] call ALIVE_fnc_hashSet;
            [_commandState,"opsGroupInstantJoinOriginalPlayer",player] call ALIVE_fnc_hashSet;
            [_commandState,"opsGroupInstantJoinOriginalGroup",group player] call ALIVE_fnc_hashSet;
            [_commandState,"opsGroupInstantJoinOriginalGroupSide",side group player] call ALIVE_fnc_hashSet;
            [_commandState,"opsGroupInstantJoinOriginalWasLeader",(leader group player) isEqualTo player] call ALIVE_fnc_hashSet;
            [_commandState,"opsGroupInstantJoinCandidates",[]] call ALIVE_fnc_hashSet;
            [_commandState,"opsGroupInstantJoinSelectedIndex",DEFAULT_SELECTED_INDEX] call ALIVE_fnc_hashSet;

            [_commandState,"opsGroupSpectate",false] call ALIVE_fnc_hashSet;
            [_commandState,"opsGroupSpectatePlayerPosition",position player] call ALIVE_fnc_hashSet;

            [_commandState,"opsOPCOMOptions",[]] call ALIVE_fnc_hashSet;
            [_commandState,"opsOPCOMValues",[]] call ALIVE_fnc_hashSet;
            [_commandState,"opsOPCOMSelectedIndex",DEFAULT_SELECTED_INDEX] call ALIVE_fnc_hashSet;
            [_commandState,"opsOPCOMSelectedValue",DEFAULT_SELECTED_VALUE] call ALIVE_fnc_hashSet;

            [_commandState,"opsGroups",[]] call ALIVE_fnc_hashSet;

            [_commandState,"opsGroupsOptions",[]] call ALIVE_fnc_hashSet;
            [_commandState,"opsGroupsValues",[]] call ALIVE_fnc_hashSet;
            [_commandState,"opsGroupsSelectedIndex",DEFAULT_SELECTED_INDEX] call ALIVE_fnc_hashSet;
            [_commandState,"opsGroupsSelectedValue",DEFAULT_SELECTED_VALUE] call ALIVE_fnc_hashSet;
            [_commandState,"opsGroupsReturnProfileID",""] call ALIVE_fnc_hashSet;

            [_commandState,"opsGroupSelectedProfile",[]] call ALIVE_fnc_hashSet;
            [_commandState,"opsGroupWaypoints",[]] call ALIVE_fnc_hashSet;
            [_commandState,"opsGroupPlannedWaypoints",[]] call ALIVE_fnc_hashSet;
            [_commandState,"opsGroupWaypointsPlanned",false] call ALIVE_fnc_hashSet;

            [_commandState,"opsGroupWaypointsSelectedOptions",[]] call ALIVE_fnc_hashSet;
            [_commandState,"opsGroupWaypointsSelectedValues",[]] call ALIVE_fnc_hashSet;
            [_commandState,"opsGroupWaypointsSelectedIndex",DEFAULT_SELECTED_INDEX] call ALIVE_fnc_hashSet;
            [_commandState,"opsGroupWaypointsSelectedValue",DEFAULT_SELECTED_VALUE] call ALIVE_fnc_hashSet;

            [_commandState,"opsViewMode","GROUPS"] call ALIVE_fnc_hashSet;
            [_commandState,"opsObjectivesData",[]] call ALIVE_fnc_hashSet;
            [_commandState,"opsObjectivesMeta",[]] call ALIVE_fnc_hashSet;
            [_commandState,"opsObjectivesSelectedID",""] call ALIVE_fnc_hashSet;
            [_commandState,"opsObjectiveDesignatePos",[]] call ALIVE_fnc_hashSet;

            [_commandState,"opsWPProfiledTypeOptions",["Move","Cycle"]] call ALIVE_fnc_hashSet;
            [_commandState,"opsWPProfiledTypeValues",["MOVE","CYCLE"]] call ALIVE_fnc_hashSet;
            [_commandState,"opsWPNonProfiledTypeOptions",["Move","Attack / Search & Destroy","Cycle","Load","Land - Engines Off","Land - Engines On","Transport Unload"]] call ALIVE_fnc_hashSet;
            [_commandState,"opsWPNonProfiledTypeValues",["MOVE","SAD","CYCLE","LOAD","LAND OFF","LAND HOVER","TR UNLOAD"]] call ALIVE_fnc_hashSet;
            [_commandState,"opsWPTypeOptions",[]] call ALIVE_fnc_hashSet;
            [_commandState,"opsWPTypeValues",[]] call ALIVE_fnc_hashSet;
            [_commandState,"opsWPTypeSelectedIndex",DEFAULT_SELECTED_INDEX] call ALIVE_fnc_hashSet;
            [_commandState,"opsWPTypeSelectedValue",DEFAULT_SELECTED_VALUE] call ALIVE_fnc_hashSet;

            [_commandState,"opsWPSpeedOptions",["Unchanged","Limited","Normal","Full"]] call ALIVE_fnc_hashSet;
            [_commandState,"opsWPSpeedValues",["UNCHANGED","LIMITED","NORMAL","FULL"]] call ALIVE_fnc_hashSet;
            [_commandState,"opsWPSpeedSelectedIndex",DEFAULT_SELECTED_INDEX] call ALIVE_fnc_hashSet;
            [_commandState,"opsWPSpeedSelectedValue",DEFAULT_SELECTED_VALUE] call ALIVE_fnc_hashSet;

            [_commandState,"opsWPFormationOptions",["File","Column","Staggered Column","Wedge","Echelon Left","Echelon Right","Vee","Line","Diamond"]] call ALIVE_fnc_hashSet;
            [_commandState,"opsWPFormationValues",["FILE","COLUMN","STAG COLUMN","WEDGE","ECH LEFT","ECH RIGHT","VEE","LINE","DIAMOND"]] call ALIVE_fnc_hashSet;
            [_commandState,"opsWPFormationSelectedIndex",DEFAULT_SELECTED_INDEX] call ALIVE_fnc_hashSet;
            [_commandState,"opsWPFormationSelectedValue",DEFAULT_SELECTED_VALUE] call ALIVE_fnc_hashSet;

            [_commandState,"opsWPBehaviourOptions",["Careless","Safe","Aware","Combat","Stealth"]] call ALIVE_fnc_hashSet;
            [_commandState,"opsWPBehaviourValues",["CARELESS","SAFE","AWARE","COMBAT","STEALTH"]] call ALIVE_fnc_hashSet;
            [_commandState,"opsWPBehaviourSelectedIndex",DEFAULT_SELECTED_INDEX] call ALIVE_fnc_hashSet;
            [_commandState,"opsWPBehaviourSelectedValue",DEFAULT_SELECTED_VALUE] call ALIVE_fnc_hashSet;

            [_logic,"commandState",_commandState] call MAINCLASS;

            if (isNil {missionNamespace getVariable "ALiVE_SCOMJoinDeathPending"}) then {
                missionNamespace setVariable ["ALiVE_SCOMJoinDeathPending",false];
            };
            if (isNil {missionNamespace getVariable "ALiVE_SCOMJoinRespawnRequested"}) then {
                missionNamespace setVariable ["ALiVE_SCOMJoinRespawnRequested",false];
            };
            [_logic,"installOpsJoinPlayerHandlers",[]] call MAINCLASS;

            // Use mission event handlers so the continuation survives the
            // engine replacing the local player object during multiplayer
            // respawn. No UI or player code is installed on a headless server.
            if ((missionNamespace getVariable ["ALiVE_SCOMJoinKilledEH",-1]) < 0) then {
                private _killedEH = addMissionEventHandler ["EntityKilled",{
                    params ["_killed"];
                    if (hasInterface && {!isNil "ALIVE_SUP_COMMAND"}) then {
                        private _commandState = [ALIVE_SUP_COMMAND,"commandState"] call ALIVE_fnc_SCOM;
                        private _joinedPlayer = [_commandState,"opsGroupInstantJoinOriginalPlayer",objNull] call ALiVE_fnc_hashGet;
                        if (_killed isEqualTo _joinedPlayer) then {
                            [ALIVE_SUP_COMMAND,"handleOpsJoinKilled",[_killed]] call ALIVE_fnc_SCOM;
                        };
                    };
                }];
                missionNamespace setVariable ["ALiVE_SCOMJoinKilledEH",_killedEH];
            };

            if ((missionNamespace getVariable ["ALiVE_SCOMJoinRespawnEH",-1]) < 0) then {
                private _respawnEH = addMissionEventHandler ["EntityRespawned",{
                    params ["_newUnit","_corpse"];
                    if (hasInterface && {missionNamespace getVariable ["ALiVE_SCOMJoinDeathPending",false]} && {!isNil "ALIVE_SUP_COMMAND"}) then {
                        private _commandState = [ALIVE_SUP_COMMAND,"commandState"] call ALIVE_fnc_SCOM;
                        private _joinedPlayer = [_commandState,"opsGroupInstantJoinOriginalPlayer",objNull] call ALiVE_fnc_hashGet;
                        if (_corpse isEqualTo _joinedPlayer) then {
                            [_newUnit,_corpse] spawn {
                                params ["_newUnit","_corpse"];
                                private _deadline = diag_tickTime + 15;
                                waitUntil {
                                    sleep 0.05;
                                    (_newUnit isEqualTo player && {local _newUnit}) || {diag_tickTime >= _deadline}
                                };
                                if (_newUnit isEqualTo player && {local _newUnit} && {!isNil "ALIVE_SUP_COMMAND"}) then {
                                    [ALIVE_SUP_COMMAND,"installOpsJoinPlayerHandlers",[]] call ALIVE_fnc_SCOM;
                                    [ALIVE_SUP_COMMAND,"handleOpsJoinRespawn",[_newUnit,_corpse]] spawn ALIVE_fnc_SCOM;
                                };
                            };
                        };
                    };
                }];
                missionNamespace setVariable ["ALiVE_SCOMJoinRespawnEH",_respawnEH];
            };

            // DEBUG -------------------------------------------------------------------------------------

            private ["_opsLimit","_intelLimit"];

            _opsLimit = [_logic,"opsLimit"] call MAINCLASS;
            _intelLimit = [_logic,"intelLimit"] call MAINCLASS;

            if(_debug) then {
                ["----------------------------------------------------------------------------------------"] call ALIVE_fnc_dump;
                ["Command State"] call ALiVE_fnc_dump;
                ["Command Side: %1, Faction: %2, OPS Limit: %3 Intel Limit: %4",_sideText,_playerFaction,_opsLimit,_intelLimit] call ALiVE_fnc_dump;
                _commandState call ALIVE_fnc_inspectHash;
            };

            // DEBUG -------------------------------------------------------------------------------------


        };

        [_logic, "start"] call MAINCLASS;

    };

    case "start": {

        // set module as startup complete
        _logic setVariable ["startupComplete", true];

    };

    case "handleEvent": {

        // event handler for response from server command handler

        if (_args isEqualType []) then {

            _args params ["_type","_data"];

            private _debug = [_logic, "debug"] call MAINCLASS;
            if (_debug) then {
                ["----------------------------------------------------------------------------------------"] call ALiVE_fnc_dump;
                ["SCOM - %1 Event received", _type] call ALiVE_fnc_dump;
                _data call ALiVE_fnc_inspectArray;
            };

            switch (_type) do {

                case "OPCOM_SIDES_AVAILABLE": {

                    [_logic,"enableIntelOPCOMSelect", _data] call MAINCLASS;

                };

                case "OPCOM_OBJECTIVES": {

                    [_logic,"enableIntelOPCOMObjectives", _data] call MAINCLASS;

                };

                case "UNIT_MARKING": {

                    [_logic,"enableIntelUnitMarking", _data] call MAINCLASS;

                };

                case "IMINT_SOURCES_AVAILABLE": {

                    [_logic,"enableIntelIMINT", _data] call MAINCLASS;

                };

                case "OPS_SIDES_AVAILABLE": {

                    [_logic,"enableOpsOPCOMSelect", _data] call MAINCLASS;

                };

                case "OPS_GROUPS": {

                    [_logic,"enableOpsHighCommand", _data] call MAINCLASS;

                };

                case "OPS_PROFILE": {

                    [_logic,"enableOpsProfile", _data] call MAINCLASS;

                };

                case "OPS_RESET": {

                    [_logic,"enableOpsInterface", _data] call MAINCLASS;

                };

                case "OPS_PROFILE_WAYPOINTS": {

                    [_logic,"enableGroupWaypointEdit", _data] call MAINCLASS;

                };

                case "OPS_PROFILE_WAYPOINTS_CLEARED": {

                    [_logic,"enableGroupWaypointEdit", _data] call MAINCLASS;

                };

                case "OPS_PROFILE_WAYPOINTS_UPDATED": {

                    // Applying is a completed action. Return to the group list
                    // instead of leaving the player trapped in the editor.
                    private _commandState = [_logic,"commandState"] call MAINCLASS;
                    private _selectedProfile = [_commandState,"opsGroupsSelectedValue",[]] call ALiVE_fnc_hashGet;
                    private _groups = [_commandState,"opsGroups",[]] call ALiVE_fnc_hashGet;

                    if (count _selectedProfile >= 2) then {
                        private _profileID = _selectedProfile select 0;
                        [_commandState,"opsGroupsReturnProfileID",_profileID] call ALiVE_fnc_hashSet;
                        {
                            private _category = _x;
                            private _categoryIndex = _forEachIndex;
                            private _groupIndex = _category findIf {count _x >= 2 && {(_x select 0) == _profileID}};
                            if (_groupIndex >= 0) exitWith {
                                private _groupData = _category select _groupIndex;
                                if (count _groupData > 2) then {_groupData set [2,true]} else {_groupData pushBack true};
                                _category set [_groupIndex,_groupData];
                                _groups set [_categoryIndex,_category];
                            };
                        } forEach _groups;
                        [_commandState,"opsGroups",_groups] call ALiVE_fnc_hashSet;
                        [_logic,"commandState",_commandState] call MAINCLASS;
                    };

                    ["OPS_CANCEL_EDIT_WAYPOINTS",[]] call ALIVE_fnc_SCOMTabletOnAction;

                };

                case "OPS_GROUP_JOIN_READY": {

                    [_logic,"renderOpsJoinSelection", _data] call MAINCLASS;

                };

                case "OPS_JOIN_HANDOFF": {

                    [_logic,"applyOpsJoinHandoff", _data] spawn MAINCLASS;

                };

                case "OPS_JOIN_HANDOFF_RESULT": {

                    missionNamespace setVariable ["ALiVE_SCOMJoinHandoffResult",_data];

                };

                case "OPS_APPLY_GROUP_LEADERSHIP": {

                    [_logic,"applyOpsGroupLeadership",_data] call MAINCLASS;

                };

                case "OPS_APPLY_TAKEOVER_WAYPOINTS": {

                    [_logic,"applyOpsTakeoverWaypoints",_data] call MAINCLASS;

                };

                case "OPS_RECREATE_TAKEOVER_UNIT": {

                    [_logic,"applyOpsRecreateTakeoverUnit",_data] call MAINCLASS;

                };

                case "OPS_JOIN_RESTORE": {

                    [_logic,"applyOpsJoinRestore", _data] spawn MAINCLASS;

                };

                case "OPS_JOIN_RESTORE_RESULT": {

                    missionNamespace setVariable ["ALiVE_SCOMJoinRestoreResult",_data];

                };

                case "OPS_JOIN_RESPAWN_READY": {

                    [_logic,"resumeOpsJoinAfterRespawn",_data] spawn MAINCLASS;

                };

                case "OPS_GROUP_SPECTATE_READY": {

                    [_logic,"enableOpsSpectateGroup", _data] spawn MAINCLASS;

                };

                case "OPS_GROUP_LOCK_UPDATED": {

                    [_logic,"opsGroupLockUpdated", _data] call MAINCLASS;

                };

                case "OPS_OBJECTIVES": {

                    [_logic,"enableOpsObjectives", _data] call MAINCLASS;

                };

                case "INTEL_LOG": {

                    [_logic,"enableIntelLog", _data] call MAINCLASS;

                };

                case "INTEL_PICTURE": {

                    [_logic,"enableCommanderPicture", _data] call MAINCLASS;

                };

                case "INTEL_AIR_MINE": {

                    [_logic,"enableAirMine", _data] call MAINCLASS;

                };

                case "INTEL_SETTINGS": {

                    [_logic,"enableCommanderSettings", _data] call MAINCLASS;

                };

                case "CMD_SEAT": {

                    [_logic,"enableCommanderSeat", _data] call MAINCLASS;

                };

                case "INTEL_ORDER_ACK": {

                    [_logic,"cmdOrderAck", _data] call MAINCLASS;

                };

                default {

                    [_logic,_type, _data] call MAINCLASS;

                };

            };
        };

    };

    case "tabletOnLoad": {

        // on load of the tablet
        // restore state

        if (hasInterface) then {

            [_logic] spawn {

                private ["_logic","_state"];

                _logic = _this select 0;

                disableSerialization;

                // C2ISTAR's Show Front Lines set to Commander's Tablet Only (#1270): the front is drawn on this
                // tablet's two maps and nowhere else. The maps are made anew each time the tablet opens
                if (!isNil "ALiVE_c2istar_fnc_frontMapDraw" && {(missionNamespace getVariable ["ALiVE_c2istar_frontShow", ""]) == "tablet"}) then {
                    {
                        private _frontMap = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,_x);
                        if (!isNull _frontMap && {!(_frontMap getVariable ["ALiVE_frontDrawOn", false])}) then {
                            _frontMap setVariable ["ALiVE_frontDrawOn", true];
                            _frontMap ctrlAddEventHandler ["Draw", ALiVE_c2istar_fnc_frontMapDraw];
                        };
                    } forEach [SCOMTablet_CTRL_MainMap, SCOMTablet_CTRL_EditMap];
                };

                //[_logic,"disableAll"] call MAINCLASS; what is this?

                //sleep 0.5; Seems to work fine/better without sleeping

                _state = [_logic,"state"] call MAINCLASS;

                switch(_state) do {

                    case "INIT":{

                        // the interface is opened
                        // for the first time

                        private ["_commandState","_interfaceType"];

                        // get the current interface type

                        _commandState = [_logic,"commandState"] call MAINCLASS;

                        _interfaceType = [_commandState,"commandInterface"] call ALIVE_fnc_hashGet;
                        // hashGet returns nil for missing keys — guard before switch to avoid
                        // "Undefined variable" error on first tablet open before interface type is set
                        if (isNil "_interfaceType") then { _interfaceType = ""; };

                        switch(_interfaceType) do {

                            case "INTEL":{
                                [_logic,"enableIntelInterface"] call MAINCLASS;
                                // opened from the C2ISTAR menu's Commander's Picture entry: straight to that page
                                if ([_commandState,"intelOpenCommander",false] call ALIVE_fnc_hashGet) then {
                                    [_commandState,"intelOpenCommander",false] call ALIVE_fnc_hashSet;
                                    ["INTEL_VIEW_COMMANDER",[]] call ALIVE_fnc_SCOMTabletOnAction;
                                };
                            };
                            case "OPS":{
                                [_logic,"enableOpsInterface"] call MAINCLASS;
                            };
                        };

                    };

                };

                // Hide GPS
                showGPS false;

            };

        };

    };
    case "tabletOnUnLoad": {

        // The machine has an interface? Must be a MP client, SP client or a client that acts as host!
        if (hasInterface) then {

            // closed in the Commander page's Objectives view: the Operations page's own commander comes back
            [_logic,"cmdObjLeave"] call MAINCLASS;

            private ["_commandState","_IMINTcam","_markers","_groupWaypoints","_plannedWaypoints"];

            _commandState = [_logic,"commandState"] call MAINCLASS;

            // Closing the tablet while the Instant Join chooser is preparing or
            // open must never leave the original player hidden at the profile.
            private _opsViewMode = [_commandState,"opsViewMode","GROUPS"] call ALiVE_fnc_hashGet;
            if (_opsViewMode in ["JOIN_UNIT_WAIT","JOIN_UNIT_SELECT"]) then {
                private _originalPlayer = [_commandState,"opsGroupInstantJoinOriginalPlayer",player] call ALiVE_fnc_hashGet;
                private _initialPosition = [_commandState,"opsGroupInstantJoinPlayerPosition",[]] call ALiVE_fnc_hashGet;
                private _playerID = [_commandState,"opsGroupInstantJoinPlayerID",getPlayerUID player] call ALiVE_fnc_hashGet;
                private _isContinuation = [_commandState,"opsGroupInstantJoinContinuation",false] call ALiVE_fnc_hashGet;

                if (!isNull _originalPlayer) then {
                    if (!_isContinuation && {_initialPosition isEqualType []} && {count _initialPosition >= 2}) then {
                        _originalPlayer setPos _initialPosition;
                    };
                    [_originalPlayer,false] call ALIVE_fnc_adminGhost;
                    if (!_isContinuation) then {_originalPlayer allowDamage true};
                };

                [_commandState,"opsGroupInstantJoin",false] call ALiVE_fnc_hashSet;
                [_commandState,"opsGroupInstantJoinContinuation",false] call ALiVE_fnc_hashSet;
                [_commandState,"opsGroupInstantJoinCandidates",[]] call ALiVE_fnc_hashSet;
                if (_isContinuation) then {
                    ["OPS_CANCEL_JOIN_ACTIVE",[_playerID]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer",2];
                } else {
                    ["OPS_CANCEL_JOIN_PREP",[_playerID,_initialPosition]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer",2];
                };
            };

            // reset IMINT

            [_commandState,"intelListValues",[]] call ALiVE_fnc_hashSet;

            _IMINTcam = [_commandState,"intelIMINTCamera"] call ALIVE_fnc_hashGet;
            _IMINTcam cameraEffect ["Terminate", "BACK"];
            camDestroy _IMINTcam;

            // Show GPS
            showGPS true;

            // Clear markers
            _markers = [_logic,"marker"] call MAINCLASS;

            {
                deleteMarkerLocal _x;
            } foreach _markers;

            [_logic,"clearObjMarkers"] call MAINCLASS;
            [_logic,"clearLogMarkers"] call MAINCLASS;
            [_logic,"clearCmdMarkers"] call MAINCLASS;
            [_logic,"cmdListWidth",false] call MAINCLASS;
            [_commandState,"intelViewMode",""] call ALIVE_fnc_hashSet;

            [_commandState,"opsGroupWaypoints", []] call ALIVE_fnc_hashSet;
            [_commandState,"opsGroupPlannedWaypoints", []] call ALIVE_fnc_hashSet;
            [_commandState,"opsViewMode","GROUPS"] call ALIVE_fnc_hashSet;
            [_commandState,"opsObjectivesSelectedID",""] call ALIVE_fnc_hashSet;
            [_commandState,"opsObjectiveDesignatePos",[]] call ALIVE_fnc_hashSet;

        };

    };
    case "tabletOnAction": {

        // The machine has an interface? Must be a MP client, SP client or a client that acts as host!
        if (hasInterface) then {

            if (isnil "_args") exitwith {};

            private ["_action","_debug"];

            _action = _args select 0;
            _args = _args select 1;
            _debug = [_logic, "debug"] call MAINCLASS;

            switch(_action) do {

                case "OPEN_INTEL": {

                    private ["_commandState"];

                    // open the intel interface, set the interface type on the local module state

                    _commandState = [_logic,"commandState"] call MAINCLASS;

                    [_commandState,"commandInterface","INTEL"] call ALIVE_fnc_hashSet;

                    [_logic,"commandState",_commandState] call MAINCLASS;

                    ["SCOMTablet"] call ALiVE_fnc_tabletOpen;

                };

                case "OPEN_COMMANDER": {

                    // the C2ISTAR menu's Commander's Picture entry: the Intel tablet, opened on that page

                    private _commandState = [_logic,"commandState"] call MAINCLASS;
                    [_commandState,"commandInterface","INTEL"] call ALIVE_fnc_hashSet;
                    [_commandState,"intelOpenCommander",true] call ALIVE_fnc_hashSet;
                    [_logic,"commandState",_commandState] call MAINCLASS;

                    ["SCOMTablet"] call ALiVE_fnc_tabletOpen;

                };

                case "OPEN_OPS": {

                    // open the ops interface, set the interface type on the local module state

                    _commandState = [_logic,"commandState"] call MAINCLASS;

                    [_commandState,"commandInterface","OPS"] call ALIVE_fnc_hashSet;

                    [_logic,"commandState",_commandState] call MAINCLASS;

                    ["SCOMTablet"] call ALiVE_fnc_tabletOpen;

                };

                // INTEL ------------------------------------------------------------------------------------------------------------------------------

                case "INTEL_TYPE_LIST_SELECT": {

                    // on click of the intel analysis type list

                    private _commandState = [_logic,"commandState"] call MAINCLASS;

                    (_args select 0) params ["_selectedList","_selectedIndex"];

                    if (_selectedIndex >= 0) then {

                        // the Intel Log and Commander buttons belong to the first page only
                        (SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR3)) ctrlShow false;
                        (SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR2)) ctrlShow false;
                        [_logic,"cmdButtonHome"] call MAINCLASS;

                        // store selected item

                        private _listOptions = [_commandState,"intelTypeOptions"] call ALIVE_fnc_hashGet;
                        private _listValues = [_commandState,"intelTypeValues"] call ALIVE_fnc_hashGet;

                        private _selectedOption = _listOptions select _selectedIndex;
                        private _selectedValue = _listValues select _selectedIndex;

                        [_commandState,"intelTypeSelectedIndex", _selectedIndex] call ALIVE_fnc_hashSet;
                        [_commandState,"intelTypeSelectedValue", _selectedValue] call ALIVE_fnc_hashSet;

                        // show waiting until response comes back

                        [_logic, "enableIntelWaiting", true] call MAINCLASS;

                        // send event to get more data from command handler

                        private _playerID = getPlayerUID player;

                        private _intelLimit = [_logic,"intelLimit"] call MAINCLASS;
                        private _side = [_logic,"side"] call MAINCLASS;
                        private _faction = [_logic,"faction"] call MAINCLASS;

                        ["INTEL_TYPE_SELECT", [_playerID,_selectedValue,_intelLimit,_side,_faction]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer", 2];

                    };

                };

                case "INTEL_IMINT_SOURCE_SELECT": {

                    private ["_commandState","_selectedList","_selectedIndex","_intelTypeTitle","_listValues","_source","_map","_back"];

                    // IMINT source selected from list

                    _commandState = [_logic,"commandState"] call MAINCLASS;

                    _selectedList = _args select 0 select 0;
                    _selectedIndex = _args select 0 select 1;

                    if(_selectedIndex >= 0) then {

                        // enable map click for pip focus location

                        _intelTypeTitle = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_IntelTypeTitle);
                        _intelTypeTitle ctrlShow true;

                        _intelTypeTitle ctrlSetText localize "STR_ALIVE_SCOM_UI_CLICK_FOCUS";

                        _listValues = [_commandState,"intelListValues"] call ALIVE_fnc_hashGet;
                        _source = _listValues select _selectedIndex;
                        [_commandState,"intelSelectedIMINTSource", _source] call ALIVE_fnc_hashSet;

                        _map = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_MainMap);
                        _map ctrlShow true;

                        ctrlMapAnimClear _map;
                        _map ctrlMapAnimAdd [0.5, ctrlMapScale _map, (getPos _source)];
                        ctrlMapAnimCommit _map;

                        _map ctrlSetEventHandler ["MouseButtonDown", "['INTEL_IMINT_FOCUS_SELECT',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];
                        uinamespace setVariable ["SCOMMainMapClick", "['INTEL_IMINT_FOCUS_SELECT',[_this]] call ALIVE_fnc_SCOMTabletOnAction"]; // #698 remember the main-map click so the terrain toggle restores it after the swap

                        _back = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_SubMenuBack);
                        _back ctrlShow true;

                        _back ctrlSetText localize "STR_ALIVE_SCOM_UI_BACK";

                        _back ctrlSetEventHandler ["MouseButtonClick", "['INTEL_RESET',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

                    };

                };

                case "INTEL_IMINT_CANCEL_IMAGE_VIEWING": {

                    // reset to IMINT source selection

                    private _commandState = [_logic,"commandState"] call MAINCLASS;

                    // destroy camera

                    private _IMINTcam = [_commandState,"intelIMINTCamera"] call ALIVE_fnc_hashGet;
                    _IMINTcam cameraEffect ["Terminate", "BACK"];
                    camDestroy _IMINTcam;

                    // enable / disable controls

                    private _map = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_MainMap);
                    _map ctrlShow true;
                    _map ctrlSetEventHandler ["MouseButtonDown", ""];
                    uinamespace setVariable ["SCOMMainMapClick", ""]; // #698 remember the disabled main-map click so the terrain toggle keeps it after the swap

                    private _renderTarget = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_IntelRenderTarget);
                    _renderTarget ctrlShow false;

                    // show waiting until response comes back

                    [_logic, "enableIntelWaiting", true] call MAINCLASS;

                    // open IMINT source selection screen

                    private _playerID = getPlayerUID player;

                    private _intelLimit = [_logic,"intelLimit"] call MAINCLASS;
                    private _side = [_logic,"side"] call MAINCLASS;
                    private _faction = [_logic,"faction"] call MAINCLASS;

                    ["INTEL_TYPE_SELECT", [_playerID,"IMINT",_intelLimit,_side,_faction]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer", 2];

                    private _back = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_SubMenuBack);
                    _back ctrlShow true;
                    _back ctrlSetEventHandler ["MouseButtonClick", "['INTEL_RESET',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

                };

                case "INTEL_IMINT_FOCUS_SELECT": {

                    private ["_commandState","_position","_listValues","_source"];

                    // IMINT image focus location selected

                    (_args select 0) params ["_map","_button","_posX","_posY"];

                    if (_button == 0) then {
                        _commandState = [_logic,"commandState"] call MAINCLASS;

                        _position = _map ctrlMapScreenToWorld [_posX, _posY];
                        _map ctrlShow false;

                        _listValues = [_commandState,"intelListValues"] call ALIVE_fnc_hashGet;
                        _source = [_commandState,"intelSelectedIMINTSource"] call ALIVE_fnc_hashGet;

                        [_logic,"intelRenderSourceToTarget", [_source,_position]] call MAINCLASS;
                    };

                };

                case "INTEL_IMINT_DISPLAY_CAMERA_OPTION_CATEGORIES": {

                    private ["_intelTypeTitle","_intelTypeList","_index","_back"];

                    _intelTypeTitle = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_IntelTypeTitle);
                    _intelTypeTitle ctrlShow true;

                    _intelTypeTitle ctrlSetText localize "STR_ALIVE_SCOM_UI_CAMERA_CATEGORY";

                    _intelTypeList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_IntelTypeList);
                    _intelTypeList ctrlShow true;

                    lbClear _intelTypeList;
                    _intelTypeList lbSetCurSel -1;

                    // add camera effect options to list

                    _index = _intelTypeList lbAdd localize "STR_ALIVE_SCOM_UI_ZOOM";
                    _intelTypeList lbSetData [_index,"zoom"];

                    _index = _intelTypeList lbAdd localize "STR_ALIVE_SCOM_UI_EFFECTS";
                    _intelTypeList lbSetData [_index,"effects"];

                    _intelTypeList ctrlSetEventHandler ["LBSelChanged", "['INTEL_IMINT_CAMERA_OPTION_CATEGORY_SELECT',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

                    _back = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_SubMenuBack);
                    _back ctrlShow true;

                    _back ctrlSetText localize "STR_ALIVE_SCOM_UI_BACK";

                    _back ctrlSetEventHandler ["MouseButtonClick", "['INTEL_IMINT_CANCEL_IMAGE_VIEWING',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

                };

                case "INTEL_IMINT_CAMERA_OPTION_CATEGORY_SELECT": {

                    private ["_category","_intelTypeTitle","_intelTypeList"];

                    (_args select 0) params ["_control","_index","_intelTypeList","_back"];

                    _category = _control lbData _index;

                    _intelTypeTitle = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_IntelTypeTitle);
                    _intelTypeTitle ctrlShow true;

                    _intelTypeList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_IntelTypeList);
                    _intelTypeList ctrlShow true;

                    switch (_category) do {

                        case "zoom": {

                            _intelTypeTitle ctrlSetText localize "STR_ALIVE_SCOM_UI_ZOOM_OPTION";

                            lbClear _intelTypeList;
                            _intelTypeList lbSetCurSel -1;

                            _index = _intelTypeList lbAdd localize "STR_ALIVE_SCOM_UI_ZOOM_IN";
                            _intelTypeList lbSetData [_index,"zoom_in"];

                            _index = _intelTypeList lbAdd localize "STR_ALIVE_SCOM_UI_ZOOM_OUT";
                            _intelTypeList lbSetData [_index,"zoom_out"];

                            _intelTypeList ctrlSetEventHandler ["LBSelChanged", "['INTEL_IMINT_CAMERA_ZOOM_SELECT',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

                        };

                        case "effects": {

                            _intelTypeTitle ctrlSetText localize "STR_ALIVE_SCOM_UI_CAMERA_EFFECT";

                            lbClear _intelTypeList;
                            _intelTypeList lbSetCurSel -1;

                            _index = _intelTypeList lbAdd localize "STR_ALIVE_SCOM_UI_NORMAL";
                            _intelTypeList lbSetData [_index,"normal"];

                            _index = _intelTypeList lbAdd localize "STR_ALIVE_SCOM_UI_NIGHT_VISION";
                            _intelTypeList lbSetData [_index,"nvg"];

                            _index = _intelTypeList lbAdd localize "STR_ALIVE_SCOM_UI_THERMAL";
                            _intelTypeList lbSetData [_index,"thermal"];

                            _intelTypeList ctrlSetEventHandler ["LBSelChanged", "['INTEL_IMINT_CAMERA_EFFECT_SELECT',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

                        };

                    };

                    _back = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_SubMenuBack);
                    _back ctrlShow true;
                    _back ctrlSetText localize "STR_ALIVE_SCOM_UI_BACK";
                    _back ctrlSetEventHandler ["MouseButtonClick", "['INTEL_IMINT_DISPLAY_CAMERA_OPTION_CATEGORIES',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

                };

                case "INTEL_IMINT_CAMERA_ZOOM_SELECT": {

                    private ["_commandState","_zoomType","_cam","_currentZoom"];

                    (_args select 0) params ["_control","_index"];

                    _commandState = [_logic,"commandState"] call MAINCLASS;

                    _zoomType = _control lbData _index;
                    _cam = [_commandState,"intelIMINTCamera"] call ALIVE_fnc_hashGet;
                    _currentZoom = [_commandState,"intelIMINTZoomLevel"] call ALIVE_fnc_hashGet;

                    switch (_zoomType) do {

                        case "zoom_in": {

                            _cam camSetFov (_currentZoom - 0.1);
                            _currentZoom = _currentZoom - 0.1;

                        };

                        case "zoom_out": {

                            if (_currentZoom < 1) then {
                                _cam camSetFov (_currentZoom + 0.1);
                                _currentZoom = _currentZoom + 0.1;
                            };

                        };

                    };

                    _cam camCommit 0;

                    [_commandState,"intelIMINTZoomLevel", _currentZoom] call ALIVE_fnc_hashSet;

                };

                case "INTEL_IMINT_CAMERA_EFFECT_SELECT": {

                    private ["_effect"];

                    (_args select 0) params ["_control","_index"];

                    _effect = _control lbData _index;

                    switch (_effect) do {

                        case "normal": {

                            "ALiVE_C2ISTAR_IMINT_CAM" setPiPEffect [0];

                        };
                        case "nvg": {

                            "ALiVE_C2ISTAR_IMINT_CAM" setPiPEffect [1];

                        };
                        case "thermal": {

                            "ALiVE_C2ISTAR_IMINT_CAM" setPiPEffect [2];

                        };

                    };

                };

                case "INTEL_OPCOM_LIST_SELECT": {

                    // on click of the intel opcom side list

                    private _commandState = [_logic,"commandState"] call MAINCLASS;

                    ( _args select 0) params ["_selectedList","_selectedIndex"];

                    if (_selectedIndex >= 0) then {

                        // store the selected item in the state

                        private _listOptions = [_commandState,"intelOPCOMOptions"] call ALIVE_fnc_hashGet;
                        private _listValues = [_commandState,"intelOPCOMValues"] call ALIVE_fnc_hashGet;

                        private _selectedOption = _listOptions select _selectedIndex;
                        private _selectedValue = _listValues select _selectedIndex;

                        [_commandState,"intelOPCOMSelectedIndex", _selectedIndex] call ALIVE_fnc_hashSet;
                        [_commandState,"intelOPCOMSelectedValue", _selectedValue] call ALIVE_fnc_hashSet;

                        [_logic,"commandState",_commandState] call MAINCLASS;

                        // show waiting until response comes back

                        [_logic, "enableIntelWaiting", true] call MAINCLASS;

                        // send the event to get further data from the command handler

                        private _faction = [_logic,"faction"] call MAINCLASS;
                        private _playerID = getPlayerUID player;

                        ["INTEL_OPCOM_SELECT", [_playerID,_selectedValue]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer", 2];

                    };
                };

                case "INTEL_RESET": {

                    [_logic,"enableIntelInterface"] call MAINCLASS;

                };

                case "INTEL_VIEW_LOG": {

                    // Tablet Intel Log: ask the server for this side's log; the list and its map replace the type list

                    private _commandState = [_logic,"commandState"] call MAINCLASS;
                    [_commandState,"intelViewMode","LOG"] call ALIVE_fnc_hashSet;
                    [_logic,"commandState",_commandState] call MAINCLASS;

                    {
                        (SCOM_getControl(SCOMTablet_CTRL_MainDisplay,_x)) ctrlShow false;
                    } foreach [SCOMTablet_CTRL_MainMap,SCOMTablet_CTRL_IntelTypeTitle,SCOMTablet_CTRL_IntelTypeList,SCOMTablet_CTRL_BL1,SCOMTablet_CTRL_BL2,SCOMTablet_CTRL_BL3,SCOMTablet_CTRL_BR1,SCOMTablet_CTRL_BR3];

                    // the Commander's Picture layout: the status line (an entry's detail when one is picked) under the list
                    // and map, where Refresh does not cover it
                    [_logic,"cmdListWidth","COMMANDER"] call MAINCLASS;

                    private _editList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditList);
                    lbClear _editList;
                    _editList ctrlShow true;
                    _editList ctrlSetEventHandler ["LBSelChanged", "['INTEL_LOG_LIST_SELECT',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

                    private _editMap = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditMap);
                    _editMap ctrlShow true;
                    _editMap ctrlSetEventHandler ["MouseButtonDown", ""];
                    _editMap ctrlSetEventHandler ["MouseButtonDblClick", ""];

                    private _back = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_SubMenuBack);
                    _back ctrlShow true;
                    _back ctrlSetText localize "STR_ALIVE_SCOM_UI_BACK";
                    _back ctrlSetEventHandler ["MouseButtonClick", "['INTEL_RESET',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

                    private _title = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_Title);
                    _title ctrlSetText localize "STR_ALIVE_SCOM_UI_INTEL_LOG";

                    [_logic,"setOpsStatus", "Waiting..."] call MAINCLASS;

                    ["INTEL_GET_LOG", [getPlayerUID player]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer", 2];

                };

                case "INTEL_VIEW_COMMANDER": {

                    // Commander's Picture: the three tabs on the left buttons, the list and its map in the middle

                    // coming back from the Objectives view (its Back), or opening the tablet again after it: the Commander tab
                    [_logic,"cmdObjLeave"] call MAINCLASS;
                    private _cs = [_logic,"commandState"] call MAINCLASS;
                    if (([_cs,"cmdTab","COMMANDER"] call ALIVE_fnc_hashGet) == "OBJECTIVES") then {
                        [_cs,"cmdTab","COMMANDER"] call ALIVE_fnc_hashSet;
                        [_logic,"commandState",_cs] call MAINCLASS;
                    };

                    private _commandState = [_logic,"commandState"] call MAINCLASS;
                    [_commandState,"intelViewMode","COMMANDER"] call ALIVE_fnc_hashSet;
                    [_logic,"commandState",_commandState] call MAINCLASS;

                    {
                        (SCOM_getControl(SCOMTablet_CTRL_MainDisplay,_x)) ctrlShow false;
                    } foreach [SCOMTablet_CTRL_MainMap,SCOMTablet_CTRL_IntelTypeTitle,SCOMTablet_CTRL_IntelTypeList,SCOMTablet_CTRL_BR1,SCOMTablet_CTRL_BR3];

                    {
                        _x params ["_idc","_label","_tab","_tip"];
                        private _b = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,_idc);
                        _b ctrlShow true;
                        _b ctrlSetText _label;
                        _b ctrlSetTooltip _tip;
                        _b ctrlSetEventHandler ["MouseButtonClick", format ["['INTEL_CMD_TAB',['%1']] call ALIVE_fnc_SCOMTabletOnAction", _tab]];
                    } foreach [
                        [SCOMTablet_CTRL_BL1, localize "STR_ALIVE_SCOM_CMD_TAB_COMMANDER", "COMMANDER", localize "STR_ALIVE_SCOM_CMD_TAB_COMMANDER_COMMENT"],
                        [SCOMTablet_CTRL_BL2, localize "STR_ALIVE_SCOM_CMD_TAB_RADIO", "RADIO", localize "STR_ALIVE_SCOM_CMD_TAB_RADIO_COMMENT"],
                        [SCOMTablet_CTRL_BL3, localize "STR_ALIVE_SCOM_CMD_TAB_AIR", "AIR", localize "STR_ALIVE_SCOM_CMD_TAB_AIR_COMMENT"]
                    ];

                    private _back = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_SubMenuBack);
                    _back ctrlShow true;
                    _back ctrlSetText localize "STR_ALIVE_SCOM_UI_BACK";
                    _back ctrlSetEventHandler ["MouseButtonClick", "['INTEL_RESET',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

                    private _editMap = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditMap);
                    _editMap ctrlSetEventHandler ["MouseButtonDown", ""];
                    _editMap ctrlSetEventHandler ["MouseButtonDblClick", ""];

                    ["INTEL_CMD_TAB", [[_commandState,"cmdTab","COMMANDER"] call ALIVE_fnc_hashGet]] call ALIVE_fnc_SCOMTabletOnAction;

                    // the picture keeps itself up to date every 30 seconds while the tablet is open (one loop per machine)
                    if (isNil "ALiVE_SCOM_cmdPoll" || {scriptDone ALiVE_SCOM_cmdPoll}) then {
                        ALiVE_SCOM_cmdPoll = [] spawn {
                            while { sleep 30; !isNull (findDisplay SCOMTablet_CTRL_MainDisplay) } do {
                                ["INTEL_CMD_POLL",[]] call ALIVE_fnc_SCOMTabletOnAction;
                            };
                        };
                    };

                };

                case "INTEL_CMD_POLL": {

                    // the 30 second refresh: only while the Commander tab is the one showing

                    private _commandState = [_logic,"commandState"] call MAINCLASS;
                    if (([_commandState,"intelViewMode",""] call ALIVE_fnc_hashGet) != "COMMANDER") exitWith {};
                    private _tab = [_commandState,"cmdTab","COMMANDER"] call ALIVE_fnc_hashGet;
                    if (_tab == "SETTINGS") exitWith { ["INTEL_GET_SETTINGS", [getPlayerUID player]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer", 2] };
                    if (_tab == "AIR") exitWith { ["INTEL_AIR_MINE", [getPlayerUID player]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer", 2] };
                    if (_tab == "SEAT") exitWith { ["CMD_SEAT_STATUS", [getPlayerUID player]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer", 2] };
                    if (_tab != "COMMANDER") exitWith {};
                    ["INTEL_GET_PICTURE", [getPlayerUID player]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer", 2];

                };

                case "INTEL_CMD_TAB": {

                    // one of the three tabs: Commander asks the server; Radio and Air read what this machine has heard

                    private _tab = _args param [0, "COMMANDER"];
                    if (_tab != "OBJECTIVES") then { [_logic,"cmdObjLeave"] call MAINCLASS };
                    private _commandState = [_logic,"commandState"] call MAINCLASS;
                    if (([_commandState,"intelViewMode",""] call ALIVE_fnc_hashGet) != "COMMANDER") exitWith {};
                    [_commandState,"cmdTab",_tab] call ALIVE_fnc_hashSet;
                    [_logic,"commandState",_commandState] call MAINCLASS;

                    [_logic,"clearCmdMarkers"] call MAINCLASS;
                    [_logic,"cmdOrderButtons",[]] call MAINCLASS;
                    [_commandState,"cmdShown",""] call ALIVE_fnc_hashSet;

                    {
                        _x params ["_idc","_t"];
                        (SCOM_getControl(SCOMTablet_CTRL_MainDisplay,_idc)) ctrlEnable (_t != _tab);
                    } foreach [[SCOMTablet_CTRL_BL1,"COMMANDER"],[SCOMTablet_CTRL_BL2,"RADIO"],[SCOMTablet_CTRL_BL3,"AIR"]];

                    private _editList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditList);
                    lbClear _editList;
                    _editList ctrlShow true;
                    private _editMap = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditMap);
                    private _detail = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_IntelTypeTitle);
                    private _title = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_Title);

                    [_logic,"cmdButtonHome"] call MAINCLASS;
                    private _buttonR2 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR2);
                    _buttonR2 ctrlShow true;
                    _buttonR2 ctrlEnable true;
                    _buttonR2 ctrlSetText localize "STR_ALIVE_SCOM_UI_REFRESH";
                    _buttonR2 ctrlSetTooltip "";
                    _buttonR2 ctrlSetEventHandler ["MouseButtonClick", format ["['INTEL_CMD_TAB',['%1']] call ALIVE_fnc_SCOMTabletOnAction", _tab]];

                    if (_tab == "COMMANDER") then {
                        [_logic,"cmdListWidth","COMMANDER"] call MAINCLASS;
                        _editMap ctrlShow true;
                        _detail ctrlShow true;
                        _detail ctrlSetText "";
                        _title ctrlSetText localize "STR_ALIVE_SCOM_CMD_TITLE";
                        _editList ctrlSetEventHandler ["LBSelChanged", "['INTEL_CMD_LIST_SELECT',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];
                        [_logic,"cmdText",[SCOMTablet_CTRL_IntelStatus, localize "STR_ALIVE_SCOM_CMD_WAITING"]] call MAINCLASS;
                        ["INTEL_GET_PICTURE", [getPlayerUID player]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer", 2];
                    } else {
                        // the commander's objectives: the Operations page's objectives view for the side's commander (the
                        // same list, map and buttons, and the same checks on the server); the top Back returns here
                        if (_tab == "OBJECTIVES") exitWith {
                            _editMap ctrlShow true;
                            _detail ctrlShow false;
                            [_logic,"cmdListWidth","COMMANDER"] call MAINCLASS;
                            private _opc = [_commandState,"cmdObjOpcom",[]] call ALIVE_fnc_hashGet;
                            if (count _opc < 3) exitWith { [_logic,"cmdText",[SCOMTablet_CTRL_IntelStatus, localize "STR_ALIVE_SCOM_CMD_OBJ_NONE"]] call MAINCLASS };
                            // the Operations page keeps its own commander and view, put back on leaving
                            if !([_commandState,"cmdObjOn",false] call ALIVE_fnc_hashGet) then {
                                [_commandState,"cmdObjOn",true] call ALIVE_fnc_hashSet;
                                [_commandState,"cmdObjKeep",[[_commandState,"opsOPCOMSelectedValue",DEFAULT_SELECTED_VALUE] call ALIVE_fnc_hashGet, [_commandState,"opsViewMode","GROUPS"] call ALIVE_fnc_hashGet]] call ALIVE_fnc_hashSet;
                            };
                            [_commandState,"opsOPCOMSelectedValue",_opc] call ALIVE_fnc_hashSet;
                            [_logic,"commandState",_commandState] call MAINCLASS;
                            private _back = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_SubMenuBack);
                            _back ctrlSetEventHandler ["MouseButtonClick", "['INTEL_VIEW_COMMANDER',[]] call ALIVE_fnc_SCOMTabletOnAction"];
                            ["OPS_VIEW_OBJECTIVES",[]] call ALIVE_fnc_SCOMTabletOnAction;
                        };
                        // the Commander seat: who holds command of the side, and taking, handing over or standing down
                        if (_tab == "SEAT") exitWith {
                            _editMap ctrlShow false;
                            _detail ctrlShow false;
                            [_logic,"cmdListWidth","WIDE"] call MAINCLASS;
                            _title ctrlSetText localize "STR_ALIVE_SCOM_SEAT_TITLE";
                            _editList ctrlSetEventHandler ["LBSelChanged", "['INTEL_SEAT_SELECT',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];
                            [_logic,"cmdText",[SCOMTablet_CTRL_IntelStatus, localize "STR_ALIVE_SCOM_CMD_WAITING"]] call MAINCLASS;
                            ["CMD_SEAT_STATUS", [getPlayerUID player]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer", 2];
                        };
                        // the commander's settings: pause, stance, Intel Wait and how sure it must be
                        if (_tab == "SETTINGS") exitWith {
                            _editMap ctrlShow false;
                            _detail ctrlShow false;
                            [_logic,"cmdListWidth","WIDE"] call MAINCLASS;
                            _title ctrlSetText localize "STR_ALIVE_SCOM_SET_TITLE";
                            _editList ctrlSetEventHandler ["LBSelChanged", "['INTEL_SET_SELECT',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];
                            [_logic,"cmdText",[SCOMTablet_CTRL_IntelStatus, localize "STR_ALIVE_SCOM_CMD_WAITING"]] call MAINCLASS;
                            ["INTEL_GET_SETTINGS", [getPlayerUID player]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer", 2];
                        };
                        _editMap ctrlShow false;
                        _detail ctrlShow false;
                        _editList ctrlSetEventHandler ["LBSelChanged", ""];
                        [_logic,"cmdListWidth","WIDE"] call MAINCLASS;
                        private _lines = if (_tab == "RADIO") then {
                            missionNamespace getVariable ["ALiVE_radioLog_lines", []]
                        } else {
                            missionNamespace getVariable ["ALiVE_c2istar_airLines", []]
                        };
                        _title ctrlSetText ([localize "STR_ALIVE_SCOM_CMD_AIR_TITLE", localize "STR_ALIVE_SCOM_CMD_RADIO_TITLE"] select (_tab == "RADIO"));
                        {
                            // the diary keeps structured text: tags out, escapes back
                            private _plain = ((((_x regexReplace ["<[^>]*>", ""]) regexReplace ["&lt;", "<"]) regexReplace ["&gt;", ">"]) regexReplace ["&amp;", "&"]);
                            [_logic,"lbAddWrapped",[_editList, _plain, _plain, _forEachIndex, [1,1,1,1]]] call MAINCLASS;
                        } foreach _lines;
                        [_logic,"cmdText",[SCOMTablet_CTRL_IntelStatus, if (_lines isEqualTo []) then {
                            [localize "STR_ALIVE_SCOM_CMD_AIR_EMPTY", localize "STR_ALIVE_SCOM_CMD_RADIO_EMPTY"] select (_tab == "RADIO")
                        } else { format [[localize "STR_ALIVE_SCOM_CMD_LINES", localize "STR_ALIVE_SCOM_CMD_LINE"] select (count _lines == 1), count _lines] }]] call MAINCLASS;
                        // the Air tab also lists the player's own requests, from the server, with Cancel on an open one
                        if (_tab == "AIR") then {
                            [_commandState,"cmdAirRows",[]] call ALIVE_fnc_hashSet;
                            _editList ctrlSetEventHandler ["LBSelChanged", "['INTEL_AIR_SELECT',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];
                            ["INTEL_AIR_MINE", [getPlayerUID player]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer", 2];
                        };
                    };

                };

                case "INTEL_CMD_LIST_SELECT": {

                    // a row picked: the map goes to the objective and its detail shows below

                    (_args select 0) params ["_selectedList","_selectedIndex"];

                    private _commandState = [_logic,"commandState"] call MAINCLASS;
                    private _rows = [_commandState,"cmdRows",[]] call ALIVE_fnc_hashGet;
                    // a long row is wrapped over several list rows, each holding its entry's place in _rows
                    if (_selectedIndex >= 0) then { _selectedIndex = _selectedList lbValue _selectedIndex };

                    if (_selectedIndex >= 0 && {_selectedIndex < count _rows}) then {
                        private _row = _rows select _selectedIndex;
                        private _same = ([_commandState,"cmdShown",""] call ALIVE_fnc_hashGet) == (_row select 0);
                        [_commandState,"cmdSelected",_row select 0] call ALIVE_fnc_hashSet;
                        [_commandState,"cmdShown",_row select 0] call ALIVE_fnc_hashSet;
                        private _map = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditMap);
                        if (!_same && {count (_row select 3) > 1}) then {
                            ctrlMapAnimClear _map;
                            _map ctrlMapAnimAdd [0.5, 0.08, _row select 3];
                            ctrlMapAnimCommit _map;
                        };
                        [_logic,"cmdText",[SCOMTablet_CTRL_IntelTypeTitle, _row select 21]] call MAINCLASS;
                        // the answer to an order on this objective stays up through the list being rebuilt (for 20 seconds)
                        ([_commandState,"cmdAck",["","",-1]] call ALIVE_fnc_hashGet) params ["_ack","_ackOid","_ackAt"];
                        if (_ackOid != (_row select 0) || {diag_tickTime - _ackAt > 20}) then { _ack = "" };
                        [_logic,"cmdText",[SCOMTablet_CTRL_IntelStatus, [_row select 22, _ack] select (_ack != "")]] call MAINCLASS;
                        [_logic,"cmdOrderButtons",_row] call MAINCLASS;
                    };

                };

                case "INTEL_CMD_ORDER": {

                    // Go now, Look again or Strike on the picked objective; the server checks it is allowed and answers

                    private _kind = _args param [0, ""];
                    private _commandState = [_logic,"commandState"] call MAINCLASS;
                    private _sel = [_commandState,"cmdSelected",""] call ALIVE_fnc_hashGet;
                    if (_sel == "" || {!(_kind in ["GO","LOOK","STRIKE"])}) exitWith {};
                    {
                        (SCOM_getControl(SCOMTablet_CTRL_MainDisplay,_x)) ctrlEnable false;
                    } foreach [SCOMTablet_CTRL_BR1,SCOMTablet_CTRL_BR2,SCOMTablet_CTRL_BR3];
                    [_logic,"cmdText",[SCOMTablet_CTRL_IntelStatus, localize "STR_ALIVE_SCOM_CMD_ORDER_SENT"]] call MAINCLASS;
                    ["INTEL_ORDER", [getPlayerUID player, _kind, _sel]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer", 2];

                };

                case "INTEL_SEAT_SELECT": {

                    // a Commander seat row picked: a player's row lets the commander hand command to them, a deputy
                    // row name or remove that player as a deputy

                    (_args select 0) params ["_selectedList","_selectedIndex"];
                    private _commandState = [_logic,"commandState"] call MAINCLASS;
                    private _rows = [_commandState,"cmdSeatRows",[]] call ALIVE_fnc_hashGet;
                    private _pick = "";
                    private _kind = "";
                    if (_selectedIndex >= 0 && {_selectedIndex < count _rows}) then {
                        private _key = (_rows select _selectedIndex) select 0;
                        if ((_key find "PLAYER|") == 0) then { _pick = _key select [7]; _kind = "PLAYER" };
                        if ((_key find "DEPUTY|") == 0) then { _pick = _key select [7]; _kind = "DEPUTY" };
                    };
                    [_commandState,"cmdSeatPick",_pick] call ALIVE_fnc_hashSet;
                    [_commandState,"cmdSeatPickKind",_kind] call ALIVE_fnc_hashSet;
                    [_logic,"commandState",_commandState] call MAINCLASS;
                    [_logic,"cmdSeatButtons"] call MAINCLASS;

                };

                case "INTEL_SEAT_ACTION": {

                    // take, stand down, relieve, hand over, accept, decline, or name or remove a deputy; the server
                    // checks and answers

                    private _kind = _args param [0, ""];
                    private _commandState = [_logic,"commandState"] call MAINCLASS;
                    private _uid = getPlayerUID player;
                    private _ev = switch (_kind) do {
                        case "TAKE": { ["CMD_SEAT_TAKE", [_uid]] };
                        case "RELEASE": { ["CMD_SEAT_RELEASE", [_uid]] };
                        case "RELIEVE": { ["CMD_SEAT_RELEASE", [_uid, ([_commandState,"cmdSeatInfo",[]] call ALIVE_fnc_hashGet) param [1, ""]]] };
                        case "OFFER": { ["CMD_SEAT_OFFER", [_uid, [_commandState,"cmdSeatPick",""] call ALIVE_fnc_hashGet]] };
                        case "ACCEPT": { ["CMD_SEAT_ANSWER", [_uid, true]] };
                        case "DECLINE": { ["CMD_SEAT_ANSWER", [_uid, false]] };
                        case "DEPUTY_ADD": { ["CMD_SEAT_DEPUTY", [_uid, [_commandState,"cmdSeatPick",""] call ALIVE_fnc_hashGet, "ADD"]] };
                        case "DEPUTY_DROP": { ["CMD_SEAT_DEPUTY", [_uid, [_commandState,"cmdSeatPick",""] call ALIVE_fnc_hashGet, "DROP"]] };
                        default { [] };
                    };
                    if (_ev isEqualTo []) exitWith {};
                    {
                        (SCOM_getControl(SCOMTablet_CTRL_MainDisplay,_x)) ctrlEnable false;
                    } foreach [SCOMTablet_CTRL_BR1,SCOMTablet_CTRL_BR3];
                    [_logic,"cmdText",[SCOMTablet_CTRL_IntelStatus, localize "STR_ALIVE_SCOM_CMD_ORDER_SENT"]] call MAINCLASS;
                    _ev remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer", 2];

                };

                case "INTEL_SET_SELECT": {

                    // a settings row picked: its buttons show

                    (_args select 0) params ["_selectedList","_selectedIndex"];
                    private _commandState = [_logic,"commandState"] call MAINCLASS;
                    private _rows = [_commandState,"cmdSetRows",[]] call ALIVE_fnc_hashGet;
                    if (_selectedIndex >= 0 && {_selectedIndex < count _rows}) then {
                        private _row = _rows select _selectedIndex;
                        [_commandState,"cmdSetSel",_row select 0] call ALIVE_fnc_hashSet;
                        [_logic,"cmdSetButtons",_row] call MAINCLASS;
                    };

                };

                case "INTEL_CMD_CONTROL": {

                    // a change to the picked commander's settings; the server checks it is allowed and answers

                    _args params [["_kind",""], ["_value",0]];
                    private _commandState = [_logic,"commandState"] call MAINCLASS;
                    private _rows = [_commandState,"cmdSetRows",[]] call ALIVE_fnc_hashGet;
                    private _sel = [_commandState,"cmdSetSel",""] call ALIVE_fnc_hashGet;
                    private _i = _rows findIf { (_x select 0) == _sel };
                    if (_i < 0) exitWith {};
                    {
                        (SCOM_getControl(SCOMTablet_CTRL_MainDisplay,_x)) ctrlEnable false;
                    } foreach [SCOMTablet_CTRL_BR1,SCOMTablet_CTRL_BR3];
                    [_logic,"cmdText",[SCOMTablet_CTRL_IntelStatus, localize "STR_ALIVE_SCOM_CMD_ORDER_SENT"]] call MAINCLASS;
                    ["INTEL_CONTROL", [getPlayerUID player, (_rows select _i) select 2, _kind, _value]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer", 2];

                };

                case "INTEL_AIR_SELECT": {

                    // one of the player's own air requests picked: Cancel while it is still open

                    (_args select 0) params ["_selectedList","_selectedIndex"];
                    // a long entry takes several rows: every one of them carries the entry's number
                    if (_selectedIndex >= 0) then { _selectedIndex = _selectedList lbValue _selectedIndex };
                    private _commandState = [_logic,"commandState"] call MAINCLASS;
                    private _rows = [_commandState,"cmdAirRows",[]] call ALIVE_fnc_hashGet;
                    private _b1 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR1);
                    _b1 ctrlShow false;
                    _b1 ctrlEnable true;
                    if (_selectedIndex < 0 || {_selectedIndex >= count _rows}) exitWith {};
                    private _row = _rows select _selectedIndex;
                    [_commandState,"cmdAirSel",_row select 0] call ALIVE_fnc_hashSet;
                    if !((_row select 2) in ["complete","denied"]) then {
                        _b1 ctrlSetText localize "STR_ALIVE_SCOM_AIR_CANCEL";
                        _b1 ctrlSetTooltip format [localize "STR_ALIVE_SCOM_AIR_CANCEL_COMMENT", _row select 1, _row select 3];
                        _b1 ctrlSetEventHandler ["MouseButtonClick", "['INTEL_AIR_CANCEL',[]] call ALIVE_fnc_SCOMTabletOnAction"];
                        _b1 ctrlShow true;
                    };

                };

                case "INTEL_AIR_CANCEL": {

                    private _commandState = [_logic,"commandState"] call MAINCLASS;
                    private _sel = [_commandState,"cmdAirSel",""] call ALIVE_fnc_hashGet;
                    if (_sel == "") exitWith {};
                    (SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR1)) ctrlEnable false;
                    [_logic,"cmdText",[SCOMTablet_CTRL_IntelStatus, localize "STR_ALIVE_SCOM_CMD_ORDER_SENT"]] call MAINCLASS;
                    ["INTEL_AIR_CANCEL", [getPlayerUID player, _sel]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer", 2];

                };

                case "INTEL_CMD_WARGO": {

                    // Start the war (Hold Until Go): the server checks the caller may give it and answers

                    (SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR1)) ctrlEnable false;
                    [_logic,"cmdText",[SCOMTablet_CTRL_IntelStatus, localize "STR_ALIVE_SCOM_CMD_ORDER_SENT"]] call MAINCLASS;
                    ["INTEL_WAR_GO", [getPlayerUID player]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer", 2];

                };

                case "INTEL_LOG_LIST_SELECT": {

                    // a row picked: the map goes to it and its detail shows below

                    (_args select 0) params ["_selectedList","_selectedIndex"];
                    // a long entry takes several rows: every one of them carries the entry's number
                    if (_selectedIndex >= 0) then { _selectedIndex = _selectedList lbValue _selectedIndex };

                    private _commandState = [_logic,"commandState"] call MAINCLASS;
                    private _rows = [_commandState,"intelLogRows",[]] call ALIVE_fnc_hashGet;

                    if (_selectedIndex >= 0 && {_selectedIndex < count _rows}) then {
                        (_rows select _selectedIndex) params ["_dtg","_grid","_kind","_pos","_title","_detail","_times"];
                        private _map = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditMap);
                        ctrlMapAnimClear _map;
                        _map ctrlMapAnimAdd [0.5, ctrlMapScale _map, _pos];
                        ctrlMapAnimCommit _map;
                        [_logic,"setOpsStatus", if (_times > 1) then { format ["%1 (reported %2 times)", _detail, _times] } else { _detail }] call MAINCLASS;
                    };

                };


                // OPS ------------------------------------------------------------------------------------------------------------------------------


                case "OPS_OPCOM_LIST_SELECT": {

                    // on click of the ops opcom side list

                    private _commandState = [_logic,"commandState"] call MAINCLASS;

                    (_args select 0) params ["_selectedList","_selectedIndex"];

                    if (_selectedIndex >= 0) then {

                        // store the selected item in the state

                        private _listOptions = [_commandState,"opsOPCOMOptions"] call ALIVE_fnc_hashGet;
                        private _listValues = [_commandState,"opsOPCOMValues"] call ALIVE_fnc_hashGet;

                        private _selectedOption = _listOptions select _selectedIndex;
                        private _selectedValue = _listValues select _selectedIndex;

                        [_commandState,"opsOPCOMSelectedIndex", _selectedIndex] call ALIVE_fnc_hashSet;
                        [_commandState,"opsOPCOMSelectedValue", _selectedValue] call ALIVE_fnc_hashSet;

                        [_logic,"commandState",_commandState] call MAINCLASS;

                        // show waiting until response comes back

                        [_logic,"enableOpsWaiting", true] call MAINCLASS;

                        // send the event to get further data from the command handler

                        private _faction = [_logic,"faction"] call MAINCLASS;
                        private _playerID = getPlayerUID player;

                        ["OPS_OPCOM_SELECT", [_playerID,_selectedValue]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer", 2];

                    };
                };

                case "OPS_GROUP_LIST_SELECT": {

                    private ["_commandState","_selectedList","_selectedIndex","_listOptions","_listValues","_selectedOption","_selectedValue","_map"];

                    // on click of the ops group list

                    _commandState = [_logic,"commandState"] call MAINCLASS;

                    _selectedList = _args select 0 select 0;
                    _selectedIndex = _args select 0 select 1;

                    _listOptions = [_commandState,"opsGroupsOptions"] call ALIVE_fnc_hashGet;
                    _listValues = [_commandState,"opsGroupsValues"] call ALIVE_fnc_hashGet;

                    if(_selectedIndex >= 0 && {_selectedIndex < count _listValues}) then {

                        // Section headers use an empty value and are not groups.
                        _selectedOption = _listOptions select _selectedIndex;
                        _selectedValue = _listValues select _selectedIndex;

                        if (_selectedValue isEqualTo []) then {
                            [_commandState,"opsGroupsSelectedIndex",DEFAULT_SELECTED_INDEX] call ALIVE_fnc_hashSet;
                            [_commandState,"opsGroupsSelectedValue",DEFAULT_SELECTED_VALUE] call ALIVE_fnc_hashSet;
                            [_logic,"commandState",_commandState] call MAINCLASS;

                            {
                                private _control = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,_x);
                                _control ctrlShow false;
                            } forEach [SCOMTablet_CTRL_BL1,SCOMTablet_CTRL_BL2,SCOMTablet_CTRL_BL3,SCOMTablet_CTRL_BR1,SCOMTablet_CTRL_BR2];
                        } else {
                            [_commandState,"opsGroupsSelectedIndex",_selectedIndex] call ALIVE_fnc_hashSet;
                            [_commandState,"opsGroupsSelectedValue",_selectedValue] call ALIVE_fnc_hashSet;

                            [_logic,"commandState",_commandState] call MAINCLASS;

                            // move the map to the selected profile

                            _map = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditMap);

                            ctrlMapAnimClear _map;
                            _map ctrlMapAnimAdd [0.5, ctrlMapScale _map, _selectedValue select 1];
                            ctrlMapAnimCommit _map;

                            [_logic,"enableGroupSelected"] call MAINCLASS;
                        };

                    };
                };

                case "OP_EDIT_MAP_CLICK";
                case "OP_EDIT_MAP_DOUBLE_CLICK": {

                    // on right map click

                    private ["_button","_posX","_posY","_commandState","_map","_cursorPosition","_listOptions","_listValues","_position",
                    "_selectedIndex","_selectedOption","_selectedValue","_editList","_dist"];

                    _button = _args select 0 select 1;
                    _posX = _args select 0 select 2;
                    _posY = _args select 0 select 3;

                    if(_button == 0) then {

                        _commandState = [_logic,"commandState"] call MAINCLASS;

                        _map = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditMap);

                        // move the map

                        _cursorPosition = _map ctrlMapScreenToWorld [_posX, _posY];

                        ctrlMapAnimClear _map;
                        _map ctrlMapAnimAdd [0.5, ctrlMapScale _map, _cursorPosition];
                        ctrlMapAnimCommit _map;

                        // find a profile near where the map was clicked

                        _editList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditList);

                        _listOptions = [_commandState,"opsGroupsOptions"] call ALIVE_fnc_hashGet;
                        _listValues = [_commandState,"opsGroupsValues"] call ALIVE_fnc_hashGet;

                        _selectedIndex = -1;
                        _dist = ((ctrlMapScale _map) * worldSize) / 100;

                        {
                            if (count _x >= 2) then {
                                _position = _x select 1;
                                if(_cursorPosition distance2D _position < _dist) exitWith {
                                    _selectedIndex = _forEachIndex;
                                };
                            };
                        } foreach _listValues;

                        // if profile found set the list to the selected profile

                        if(_selectedIndex >= 0) then {

                            _editList lbSetCurSel _selectedIndex;

                            _selectedOption = _listOptions select _selectedIndex;
                            _selectedValue = _listValues select _selectedIndex;

                            [_commandState,"opsGroupsSelectedIndex",_selectedIndex] call ALIVE_fnc_hashSet;
                            [_commandState,"opsGroupsSelectedValue",_selectedValue] call ALIVE_fnc_hashSet;

                            [_logic,"commandState",_commandState] call MAINCLASS;

                            if (_action == "OP_EDIT_MAP_DOUBLE_CLICK") then {
                                ["OPS_EDIT_WAYPOINTS",[]] call ALIVE_fnc_SCOMTabletOnAction;
                            };

                        };

                    };

                };

                case "OPS_JOIN_GROUP": {

                    private _commandState = [_logic,"commandState"] call MAINCLASS;
                    private _selectedProfile = [_commandState,"opsGroupsSelectedValue",[]] call ALIVE_fnc_hashGet;
                    if (count _selectedProfile < 2) exitWith {};

                    [_commandState,"opsGroupInstantJoin",true] call ALIVE_fnc_hashSet;
                    [_commandState,"opsGroupInstantJoinContinuation",false] call ALIVE_fnc_hashSet;
                    [_commandState,"opsGroupInstantJoinPlayerID",getPlayerUID player] call ALIVE_fnc_hashSet;
                    [_commandState,"opsGroupInstantJoinPlayerPosition",position player] call ALIVE_fnc_hashSet;
                    [_commandState,"opsGroupInstantJoinOriginalPlayer",player] call ALIVE_fnc_hashSet;
                    [_commandState,"opsGroupInstantJoinOriginalGroup",group player] call ALIVE_fnc_hashSet;
                    [_commandState,"opsGroupInstantJoinOriginalGroupSide",side group player] call ALIVE_fnc_hashSet;
                    [_commandState,"opsGroupInstantJoinOriginalWasLeader",(leader group player) isEqualTo player] call ALIVE_fnc_hashSet;
                    [_commandState,"opsGroupInstantJoinCandidates",[]] call ALIVE_fnc_hashSet;
                    [_commandState,"opsGroupInstantJoinSelectedIndex",DEFAULT_SELECTED_INDEX] call ALIVE_fnc_hashSet;
                    [_commandState,"opsViewMode","JOIN_UNIT_WAIT"] call ALIVE_fnc_hashSet;

                    [_logic,"commandState",_commandState] call MAINCLASS;

                    private _profileID = _selectedProfile select 0;
                    [_commandState,"opsGroupInstantJoinProfileID",_profileID] call ALIVE_fnc_hashSet;
                    [_logic,"commandState",_commandState] call MAINCLASS;

                    private _editMap = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditMap);
                    _editMap ctrlSetEventHandler ["MouseButtonDblClick", ""];

                    private _playerID = getPlayerUID player;

                    // Keep the tablet open while the server activates the profile
                    // and returns every unit that can be controlled.
                    player allowDamage false;
                    [_logic,"setOpsStatus","Preparing group units..."] call MAINCLASS;

                    {
                        private _control = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,_x);
                        _control ctrlShow false;
                    } forEach [SCOMTablet_CTRL_BL1,SCOMTablet_CTRL_BL2,SCOMTablet_CTRL_BL3,SCOMTablet_CTRL_BR1,SCOMTablet_CTRL_BR2,SCOMTablet_CTRL_BR3];

                    private _title = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_Title);
                    _title ctrlSetText localize "STR_ALIVE_SCOM_UI_PREPARING_JOIN";

                    private _back = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_SubMenuBack);
                    _back ctrlShow true;
                    _back ctrlSetText localize "STR_ALIVE_SCOM_UI_BACK_GROUPS";
                    _back ctrlSetEventHandler ["MouseButtonClick","['OPS_CANCEL_JOIN_SELECTION',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

                    private _abort = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_SubMenuAbort);
                    _abort ctrlSetText localize "STR_ALIVE_SCOM_UI_CANCEL";
                    _abort buttonSetAction "['OPS_CANCEL_JOIN_SELECTION',[]] call ALIVE_fnc_SCOMTabletOnAction";

                    ["OPS_JOIN_GROUP", [_playerID,_profileID]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer", 2];

                };

                case "OPS_JOIN_UNIT_LIST_SELECT": {

                    private _commandState = [_logic,"commandState"] call MAINCLASS;
                    private _selectedIndex = _args select 0 select 1;
                    private _candidates = [_commandState,"opsGroupInstantJoinCandidates",[]] call ALiVE_fnc_hashGet;

                    if (_selectedIndex >= 0 && {_selectedIndex < count _candidates}) then {
                        [_commandState,"opsGroupInstantJoinSelectedIndex",_selectedIndex] call ALIVE_fnc_hashSet;
                        [_logic,"commandState",_commandState] call MAINCLASS;

                        private _buttonL1 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BL1);
                        _buttonL1 ctrlShow true;
                        _buttonL1 ctrlSetText localize "STR_ALIVE_SCOM_UI_TAKE_CONTROL";
                        _buttonL1 ctrlSetEventHandler ["MouseButtonClick","['OPS_JOIN_SELECTED_UNIT',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

                        private _unit = _candidates select _selectedIndex;
                        private _map = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditMap);
                        ctrlMapAnimClear _map;
                        _map ctrlMapAnimAdd [0.3,0.1,position _unit];
                        ctrlMapAnimCommit _map;
                    };

                };

                case "OPS_JOIN_SELECTED_UNIT": {

                    private _commandState = [_logic,"commandState"] call MAINCLASS;
                    private _candidates = [_commandState,"opsGroupInstantJoinCandidates",[]] call ALiVE_fnc_hashGet;
                    private _selectedIndex = [_commandState,"opsGroupInstantJoinSelectedIndex",DEFAULT_SELECTED_INDEX] call ALiVE_fnc_hashGet;
                    if (_selectedIndex < 0 && {_args isEqualType []} && {count _args > 0} && {(_args select 0) isEqualType []} && {count (_args select 0) > 1}) then {
                        _selectedIndex = _args select 0 select 1;
                    };

                    if (_selectedIndex >= 0 && {_selectedIndex < count _candidates}) then {
                        private _unit = _candidates select _selectedIndex;
                        if (!isNull _unit && {alive _unit} && {!isPlayer _unit}) then {
                            [_commandState,"opsGroupInstantJoinContinuation",false] call ALiVE_fnc_hashSet;
                            [_commandState,"opsViewMode","JOIN_ACTIVE"] call ALIVE_fnc_hashSet;
                            [_logic,"commandState",_commandState] call MAINCLASS;

                            private _line1 = "<t size='1.5' color='#68a7b7' align='center'>Taking control...</t><br/><br/>";
                            ["openSplash",0.25] call ALIVE_fnc_displayMenu;
                            ["setSplashText",_line1] call ALIVE_fnc_displayMenu;
                            closeDialog 0;

                            [_logic,"enableOpsJoinGroup",[getPlayerUID player,[_unit]]] spawn MAINCLASS;
                        };
                    };

                };

                case "OPS_CANCEL_JOIN_SELECTION": {

                    private _commandState = [_logic,"commandState"] call MAINCLASS;
                    private _originalPlayer = [_commandState,"opsGroupInstantJoinOriginalPlayer",player] call ALiVE_fnc_hashGet;
                    private _initialPosition = [_commandState,"opsGroupInstantJoinPlayerPosition",[]] call ALiVE_fnc_hashGet;
                    private _playerID = [_commandState,"opsGroupInstantJoinPlayerID",getPlayerUID player] call ALiVE_fnc_hashGet;
                    private _isContinuation = [_commandState,"opsGroupInstantJoinContinuation",false] call ALiVE_fnc_hashGet;

                    [_commandState,"opsGroupInstantJoin",false] call ALIVE_fnc_hashSet;
                    [_commandState,"opsGroupInstantJoinContinuation",false] call ALIVE_fnc_hashSet;
                    [_commandState,"opsGroupInstantJoinCandidates",[]] call ALIVE_fnc_hashSet;
                    [_commandState,"opsGroupInstantJoinSelectedIndex",DEFAULT_SELECTED_INDEX] call ALIVE_fnc_hashSet;
                    [_commandState,"opsViewMode","GROUPS"] call ALIVE_fnc_hashSet;
                    [_logic,"commandState",_commandState] call MAINCLASS;

                    if (!isNull _originalPlayer) then {
                        if (!_isContinuation && {_initialPosition isEqualType []} && {count _initialPosition >= 2}) then {
                            _originalPlayer setPos _initialPosition;
                        };
                        [_originalPlayer,false] call ALIVE_fnc_adminGhost;
                        if (!_isContinuation) then {_originalPlayer allowDamage true};
                    };

                    if (_isContinuation) then {
                        ["OPS_CANCEL_JOIN_ACTIVE",[_playerID]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer",2];
                    } else {
                        ["OPS_CANCEL_JOIN_PREP",[_playerID,_initialPosition]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer",2];
                    };

                    private _abort = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_SubMenuAbort);
                    _abort ctrlSetText localize "STR_ALIVE_SCOM_UI_CLOSE";
                    _abort buttonSetAction "closeDialog 0";

                    private _groups = [_commandState,"opsGroups",[]] call ALiVE_fnc_hashGet;
                    private _selectedOpcom = [_commandState,"opsOPCOMSelectedValue",[]] call ALiVE_fnc_hashGet;
                    if (count _selectedOpcom >= 3) then {
                        ["OPS_GROUPS",[getPlayerUID _originalPlayer,_selectedOpcom select 2,_groups]] call ALIVE_fnc_SCOMTabletEventToClient;
                    };

                };

                case "OPS_CANCEL_JOIN_GROUP": {

                    private ["_commandState","_initialPosition","_line1","_playerID","_requestID","_event","_faction","_buttonL1"];

                    _commandState = [_logic,"commandState"] call MAINCLASS;

                    [_commandState,"opsGroupInstantJoin",false] call ALIVE_fnc_hashSet;

                    [_logic,"commandState",_commandState] call MAINCLASS;

                    // The active join loop restores the original player body.
                    closeDialog 0;

                };

                case "OPS_SPECTATE_GROUP": {

                    // a group has been selected for instant join

                    private _commandState = [_logic,"commandState"] call MAINCLASS;

                    private _selectedProfile = [_commandState,"opsGroupsSelectedValue"] call ALIVE_fnc_hashGet;

                    [_commandState,"opsGroupSpectate",true] call ALIVE_fnc_hashSet;
                    [_commandState,"opsGroupSpectatePlayerPosition",position player] call ALIVE_fnc_hashSet;

                    [_logic,"commandState",_commandState] call MAINCLASS;

                    private _profileID = _selectedProfile select 0;

                    private _faction = [_logic,"faction"] call MAINCLASS;

                    private _playerID = getPlayerUID player;

                    // display text to player

                    private _line1 = "<t size='1.5' color='#68a7b7' align='center'>Please Wait...</t><br/><br/>";
                    ["openSplash",0.25] call ALIVE_fnc_displayMenu;
                    ["setSplashText",_line1] call ALIVE_fnc_displayMenu;

                    // send the event to get further data from the command handler

                    ["OPS_SPECTATE_GROUP", [_playerID,_profileID]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer", 2];

                    // close the tablet

                    closeDialog 0;

                };

                case "OPS_LOCK_GROUP": {

                    _args params ["_mouseButtonClickArgs","_lock"];

                    private _commandState = [_logic,"commandState"] call MAINCLASS;

                    private _selectedProfileData = [_commandState,"opsGroupsSelectedValue"] call ALiVE_fnc_hashGet;
                    private _selectedProfileID = _selectedProfileData select 0;

                    private _playerID = getPlayerUID player;

                    ["OPS_LOCK_GROUP", [_playerID,_selectedProfileID,_lock]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer", 2];

                };

                case "OPS_MORE_OPTIONS": {

                    _args params ["_mouseButtonClickArgs"];

                    // left buttons

                    private _buttonL1 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BL1);
                    _buttonL1 ctrlSetEventHandler ["MouseButtonClick", "['OPS_GROUP_VIEW_UNITS',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];
                    _buttonL1 ctrlSetText localize "STR_ALIVE_SCOM_UI_VIEW_UNITS";

                    private _buttonL2 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BL2);
                    _buttonL2 ctrlShow false;
                    _buttonL2 ctrlSetText "";

                    private _buttonL3 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BL3);
                    _buttonL3 ctrlShow false;
                    _buttonL3 ctrlSetText "";

                    // right buttons

                    private _buttonR1 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR1);
                    _buttonR1 ctrlShow false;
                    _buttonR1 ctrlSetText "";

                    private _buttonR2 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR2);
                    _buttonR2 ctrlShow false;
                    _buttonR2 ctrlSetText "";

                    private _backButton = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_SubMenuBack);
                    _backButton ctrlShow true;
                    _backButton ctrlSetEventHandler ["MouseButtonClick", "['OPS_ACTIONS_PAGE_ONE',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

                };

                case "OPS_ACTIONS_PAGE_ONE": {

                    private _commandState = [_logic,"commandState"] call MAINCLASS;

                    private _playerID = getPlayerUID player;
                    private _selectedProfileData = [_commandState,"opsGroupSelectedProfile"] call ALiVE_fnc_hashGet;

                    ["OPS_PROFILE", [_playerID,_selectedProfileData]] call ALiVE_fnc_SCOMTabletEventToClient;

                };

                case "OPS_GROUP_VIEW_UNITS": {



                };

                case "OPS_CANCEL_SPECTATE_GROUP": {

                    private ["_commandState","_initialPosition","_line1","_playerID","_requestID","_event","_faction","_buttonL1"];

                    // close the tablet

                    closeDialog 0;

                    _commandState = [_logic,"commandState"] call MAINCLASS;

                    [_commandState,"opsGroupSpectate",false] call ALIVE_fnc_hashSet;

                    [_logic,"commandState",_commandState] call MAINCLASS;

                };

                case "OPS_EDIT_WAYPOINTS": {

                    // a group has been selected for waypoint editing

                    private _commandState = [_logic,"commandState"] call MAINCLASS;

                    private _selectedProfile = [_commandState,"opsGroupsSelectedValue",[]] call ALIVE_fnc_hashGet;
                    if (count _selectedProfile < 2) exitWith {};

                    [_commandState,"opsViewMode","WAYPOINTS"] call ALIVE_fnc_hashSet;
                    [_logic,"commandState",_commandState] call MAINCLASS;

                    private _profileID = _selectedProfile select 0;

                    {
                        private _button = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,_x);
                        _button ctrlShow false;
                    } foreach [SCOMTablet_CTRL_BL1,SCOMTablet_CTRL_BL2,SCOMTablet_CTRL_BL3,SCOMTablet_CTRL_BR1,SCOMTablet_CTRL_BR2,SCOMTablet_CTRL_BR3];

                    private _title = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_Title);
                    _title ctrlSetText localize "STR_ALIVE_SCOM_UI_ORDERS_TITLE";

                    private _editMap = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditMap);
                    _editMap ctrlSetEventHandler ["MouseButtonDblClick",""];

                    private _back = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_SubMenuBack);
                    _back ctrlShow true;
                    _back ctrlSetText localize "STR_ALIVE_SCOM_UI_BACK_GROUPS";
                    _back ctrlSetEventHandler ["MouseButtonClick", "['OPS_CANCEL_EDIT_WAYPOINTS',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

                    // show waiting until response comes back

                    [_logic,"enableOpsWaiting", true] call MAINCLASS;

                    // send the event to get further data from the command handler

                    private _playerID = getPlayerUID player;

                    ["OPS_GET_PROFILE_WAYPOINTS", [_playerID,_profileID]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer", 2];

                };

                case "OPS_CANCEL_EDIT_WAYPOINTS": {

                    _commandState = [_logic,"commandState"] call MAINCLASS;
                    [_commandState,"opsViewMode","GROUPS"] call ALIVE_fnc_hashSet;
                    _groups = [_commandState,"opsGroups", []] call ALiVE_fnc_hashGet;
                    private _selectedOpcom = [_commandState,"opsOPCOMSelectedValue"] call ALiVE_fnc_hashGet;
                    _side = _selectedOpcom select 2;

                    // enable/disable interface controls

                    _waypointList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_WaypointList);
                    _waypointList ctrlShow false;

                    _waypointTypeList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_WaypointTypeList);
                    _waypointTypeList ctrlShow false;

                    _waypointSpeedList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_WaypointSpeedList);
                    _waypointSpeedList ctrlShow false;

                    _waypointFormationList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_WaypointFormationList);
                    _waypointFormationList ctrlShow false;

                    _waypointBehaviourList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_WaypointBehavourList);
                    _waypointBehaviourList ctrlShow false;

                    _buttonR1 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR1);
                    _buttonR1 ctrlShow false;

                    _back = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_SubMenuBack);
                    _back ctrlShow true;
                    _back ctrlSetEventHandler ["MouseButtonClick", "['OPS_RESET',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

                    // reset selected profile data

                    [_commandState,"opsGroupSelectedProfile", []] call ALIVE_fnc_hashSet;
                    [_commandState,"opsGroupWaypoints", []] call ALIVE_fnc_hashSet;
                    [_commandState,"opsGroupPlannedWaypoints", []] call ALIVE_fnc_hashSet;
                    [_commandState,"opsGroupWaypointsPlanned", false] call ALIVE_fnc_hashSet;
                    [_commandState,"opsGroupWaypointsSelectedOptions", []] call ALIVE_fnc_hashSet;
                    [_commandState,"opsGroupWaypointsSelectedValues", []] call ALIVE_fnc_hashSet;
                    [_commandState,"opsGroupWaypointsSelectedIndex", DEFAULT_SELECTED_INDEX] call ALIVE_fnc_hashSet;
                    [_commandState,"opsGroupWaypointsSelectedValue", DEFAULT_SELECTED_VALUE] call ALIVE_fnc_hashSet;

                    [_commandState,"opsGroupsSelectedIndex", DEFAULT_SELECTED_INDEX] call ALIVE_fnc_hashSet;
                    [_commandState,"opsGroupsSelectedValue", DEFAULT_SELECTED_VALUE] call ALIVE_fnc_hashSet;

                    // Back means abandon the local edit session. Clear the list and
                    // restore the shared left button before the Groups view reuses it.
                    lbClear _waypointList;
                    private _buttonL1 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BL1);
                    private _buttonL1DefaultPosition = _buttonL1 getVariable ["SCOM_defaultPosition",[]];
                    if (count _buttonL1DefaultPosition == 4) then {
                        _buttonL1 ctrlSetPosition _buttonL1DefaultPosition;
                        _buttonL1 ctrlCommit 0;
                    };
                    _buttonL1 ctrlSetTooltip "";
                    _buttonL1 ctrlShow false;

                    // delete profile markers, they are created again once list is reshown

                    _markers = [_logic,"marker"] call MAINCLASS;
                    {
                        deleteMarkerLocal _x;
                    } foreach _markers;

                    _playerID = getPlayerUID player;
                    ["OPS_GROUPS", [_playerID,_side,_groups]] call ALIVE_fnc_SCOMTabletEventToClient;

                };

                case "OP_EDIT_WAYPOINT_MAP_CLICK": {

                    // on click of edit map draw planned waypoint

                    private ["_commandState","_button","_posX","_posY","_map","_position","_groupWaypoints","_plannedWaypoints",
                    "_selectedProfile","_markerPos","_m","_waypointOptions","_waypoints","_newWaypointOption","_newWaypointValue",
                    "_waypointList"];

                    _button = _args select 0 select 1;
                    _posX = _args select 0 select 2;
                    _posY = _args select 0 select 3;

                    if(_button == 0) then {

                        _commandState = [_logic,"commandState"] call MAINCLASS;

                        _map = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditMap);

                        _position = _map ctrlMapScreenToWorld [_posX, _posY];

                        ctrlMapAnimClear _map;
                        _map ctrlMapAnimAdd [0.5, ctrlMapScale _map, _position];
                        ctrlMapAnimCommit _map;

                        _plannedWaypoints = [_commandState,"opsGroupPlannedWaypoints"] call ALIVE_fnc_hashGet;
                        _selectedProfile = [_commandState,"opsGroupSelectedProfile"] call ALIVE_fnc_hashGet;

                        // store position

                        _plannedWaypoints pushback _position;

                        // add to the waypoints array

                        _waypointOptions = [_commandState,"opsGroupWaypointsSelectedOptions"] call ALIVE_fnc_hashGet;
                        _waypoints = [_commandState,"opsGroupWaypointsSelectedValues"] call ALIVE_fnc_hashGet;

                        _newWaypointOption = format["Order %1: %2",count(_waypoints) + 1,"Move"];
                        _newWaypointValue = [_position, 100] call ALIVE_fnc_createProfileWaypoint;

                        //_newWaypointValue call ALIVE_fnc_inspectHash;

                        _waypointOptions pushBack _newWaypointOption;
                        _waypoints pushBack (_newWaypointValue select 2);

                        _waypointList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_WaypointList);

                        _waypointList lbAdd _newWaypointOption;

                        // store updates in state

                        [_commandState,"opsGroupWaypointsSelectedOptions",_waypointOptions] call ALIVE_fnc_hashSet;
                        [_commandState,"opsGroupWaypointsSelectedValues",_waypoints] call ALIVE_fnc_hashSet;
                        [_commandState,"opsGroupPlannedWaypoints",_plannedWaypoints] call ALIVE_fnc_hashSet;
                        [_commandState,"opsGroupWaypointsPlanned",true] call ALIVE_fnc_hashSet;

                        private _newWaypointIndex = count(_waypoints) - 1;
                        [_commandState,"opsGroupWaypointsSelectedIndex",_newWaypointIndex] call ALIVE_fnc_hashSet;
                        [_commandState,"opsGroupWaypointsSelectedValue",_newWaypointValue select 2] call ALIVE_fnc_hashSet;

                        [_logic,"commandState",_commandState] call MAINCLASS;

                        _waypointList lbSetCurSel _newWaypointIndex;
                        [_logic,"enableWaypointSelected"] call MAINCLASS;

                        private["_backButton","_buttonR2","_buttonR3"];

                        _backButton = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_SubMenuBack);
                        _backButton ctrlShow true;

                        _buttonR2 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR2);
                        _buttonR2 ctrlShow true;
                        _buttonR2 ctrlSetText localize "STR_ALIVE_SCOM_UI_DISCARD_ORDERS";
                        _buttonR2 ctrlSetEventHandler ["MouseButtonClick", "['OPS_CANCEL_WAYPOINTS',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

                        _buttonR3 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR3);
                        _buttonR3 ctrlShow true;
                        _buttonR3 ctrlSetText localize "STR_ALIVE_SCOM_UI_APPLY_ORDERS";
                        _buttonR3 ctrlSetEventHandler ["MouseButtonClick", "['OPS_APPLY_WAYPOINTS',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

                    };

                };

                case "OP_MAP_CLICK_NULL": {

                    // map click on reset
                    // do nothing

                };

                case "OPS_VIEW_OBJECTIVES": {

                    // switch the ops view to the selected commander's
                    // objectives - request a fresh snapshot from the server

                    private _commandState = [_logic,"commandState"] call MAINCLASS;

                    [_commandState,"opsViewMode","OBJECTIVES"] call ALIVE_fnc_hashSet;
                    [_commandState,"opsObjectivesSelectedID",""] call ALIVE_fnc_hashSet;
                    [_commandState,"opsObjectiveDesignatePos",[]] call ALIVE_fnc_hashSet;

                    [_logic,"commandState",_commandState] call MAINCLASS;

                    // disarm the group view's map click for the round-trip

                    private _editMap = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditMap);
                    _editMap ctrlSetEventHandler ["MouseButtonDown", "['OP_MAP_CLICK_NULL',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];
                    _editMap ctrlSetEventHandler ["MouseButtonDblClick",""];

                    private _editList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditList);
                    lbClear _editList;

                    [_logic,"enableOpsWaiting", true] call MAINCLASS;

                    private _selOpcom = [_commandState,"opsOPCOMSelectedValue"] call ALIVE_fnc_hashGet;
                    private _playerID = getPlayerUID player;

                    ["OPS_GET_OBJECTIVES", [_playerID,_selOpcom]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer", 2];

                };

                case "OPS_VIEW_GROUPS": {

                    // back to the group command view

                    private _commandState = [_logic,"commandState"] call MAINCLASS;

                    [_commandState,"opsViewMode","GROUPS"] call ALIVE_fnc_hashSet;
                    [_commandState,"opsObjectivesSelectedID",""] call ALIVE_fnc_hashSet;
                    [_commandState,"opsObjectiveDesignatePos",[]] call ALIVE_fnc_hashSet;

                    [_logic,"commandState",_commandState] call MAINCLASS;

                    [_logic,"clearObjMarkers"] call MAINCLASS;

                    {
                        private _button = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,_x);
                        _button ctrlShow false;
                    } foreach [SCOMTablet_CTRL_BL1,SCOMTablet_CTRL_BL2,SCOMTablet_CTRL_BL3,SCOMTablet_CTRL_BR1,SCOMTablet_CTRL_BR2,SCOMTablet_CTRL_BR3];

                    private _editMap = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditMap);
                    _editMap ctrlSetEventHandler ["MouseButtonDown", "['OP_MAP_CLICK_NULL',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

                    private _editList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditList);
                    lbClear _editList;

                    [_logic,"enableOpsWaiting", true] call MAINCLASS;

                    // re-enter the group flow through the existing server path

                    private _selOpcom = [_commandState,"opsOPCOMSelectedValue"] call ALIVE_fnc_hashGet;
                    private _playerID = getPlayerUID player;

                    ["OPS_OPCOM_SELECT", [_playerID,_selOpcom]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer", 2];

                };

                case "OPS_OBJECTIVE_LIST_SELECT": {

                    private _commandState = [_logic,"commandState"] call MAINCLASS;

                    private _selectedIndex = _args select 0 select 1;
                    private _objectiveData = [_commandState,"opsObjectivesData"] call ALIVE_fnc_hashGet;

                    if (_selectedIndex >= 0 && {_selectedIndex < count _objectiveData}) then {

                        private _objective = _objectiveData select _selectedIndex;

                        [_commandState,"opsObjectivesSelectedID",_objective select 0] call ALIVE_fnc_hashSet;
                        [_logic,"commandState",_commandState] call MAINCLASS;

                        private _map = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditMap);

                        ctrlMapAnimClear _map;
                        _map ctrlMapAnimAdd [0.5, ctrlMapScale _map, _objective select 1];
                        ctrlMapAnimCommit _map;

                        [_logic,"enableOpsObjectiveActions"] call MAINCLASS;

                    };

                };

                case "OPS_OBJECTIVE_DESIGNATE": {

                    // arm the map for placement

                    private _editMap = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditMap);
                    _editMap ctrlSetEventHandler ["MouseButtonDown", "['OP_OBJECTIVE_MAP_CLICK',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

                    [_logic,"setOpsStatus", "Click map to place objective"] call MAINCLASS;

                    // take the place or hold it, once a spot is clicked
                    private _buttonR1 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR1);
                    _buttonR1 ctrlSetText localize "STR_ALIVE_SCOM_UI_TAKE_POSITION";
                    _buttonR1 ctrlEnable false;
                    _buttonR1 ctrlSetEventHandler ["MouseButtonClick", "['OPS_OBJECTIVE_CONFIRM',[_this,'take']] call ALIVE_fnc_SCOMTabletOnAction"];

                    private _buttonR2 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR2);
                    _buttonR2 ctrlSetText localize "STR_ALIVE_SCOM_UI_HOLD_POSITION";
                    _buttonR2 ctrlEnable false;
                    _buttonR2 ctrlShow true;
                    _buttonR2 ctrlSetEventHandler ["MouseButtonClick", "['OPS_OBJECTIVE_CONFIRM',[_this,'hold']] call ALIVE_fnc_SCOMTabletOnAction"];

                    // or send one group there (#1089): recon, search and destroy or an ambush, as the obj recon, obj sad
                    // and obj ambush map markers do. Set again on each click, as picking an objective in the list
                    // meanwhile gives these buttons that objective's actions.
                    {
                        _x params ["_ctrl", "_label", "_intent"];
                        private _button = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,_ctrl);
                        _button ctrlSetText localize _label;
                        _button ctrlShow true;
                        _button ctrlEnable false;
                        _button ctrlSetEventHandler ["MouseButtonClick", format ["['OPS_OBJECTIVE_CONFIRM',[_this,'%1']] call ALIVE_fnc_SCOMTabletOnAction", _intent]];
                    } forEach [
                        [SCOMTablet_CTRL_BL1, "STR_ALIVE_SCOM_UI_RECON_POSITION", "recon"],
                        [SCOMTablet_CTRL_BL2, "STR_ALIVE_SCOM_UI_SAD_POSITION", "sad"],
                        [SCOMTablet_CTRL_BL3, "STR_ALIVE_SCOM_UI_AMBUSH_POSITION", "ambush"]
                    ];

                    private _buttonR3 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR3);
                    _buttonR3 ctrlSetText localize "STR_ALIVE_SCOM_UI_CANCEL_DESIGNATION";
                    _buttonR3 ctrlEnable true;
                    _buttonR3 ctrlShow true;
                    _buttonR3 ctrlSetEventHandler ["MouseButtonClick", "['OPS_OBJECTIVE_DESIGNATE_CANCEL',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

                };

                case "OP_OBJECTIVE_MAP_CLICK": {

                    private _button = _args select 0 select 1;
                    private _posX = _args select 0 select 2;
                    private _posY = _args select 0 select 3;

                    if (_button == 0) then {

                        private _commandState = [_logic,"commandState"] call MAINCLASS;

                        private _map = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditMap);
                        private _position = _map ctrlMapScreenToWorld [_posX, _posY];

                        [_commandState,"opsObjectiveDesignatePos",_position] call ALIVE_fnc_hashSet;
                        [_logic,"commandState",_commandState] call MAINCLASS;

                        // re-clicking moves the placement marker

                        deleteMarkerLocal "ALiVE_SCOM_OBJ_DESIGNATE";

                        private _m = createMarkerLocal ["ALiVE_SCOM_OBJ_DESIGNATE", _position];
                        _m setMarkerShapeLocal "ICON";
                        // ALiVE's objective pin when the player has its pins on, Arma's otherwise (ALiVE_fnc_mapPins)
                        ["pin", [_m, "mil_objective_noShadow", "objective", "ColorOrange"]] call ALiVE_fnc_mapPins;
                        _m setMarkerTextLocal "New Objective";

                        private _objMarkers = [_logic,"objMarkers"] call MAINCLASS;
                        if !(_m in _objMarkers) then {
                            _objMarkers pushback _m;
                            [_logic,"objMarkers",_objMarkers] call MAINCLASS;
                        };

                        [_logic,"setOpsStatus", "Confirm to designate objective"] call MAINCLASS;

                        private _buttonR1 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR1);
                        _buttonR1 ctrlEnable true;
                        private _buttonR2 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR2);
                        _buttonR2 ctrlEnable true;

                        // or send one group there (#1089): recon, search and destroy or an ambush, as the obj recon, obj sad
                        // and obj ambush map markers do. Set again on each click, as picking an objective in the list
                        // meanwhile gives these buttons that objective's actions.
                        {
                            _x params ["_ctrl", "_label", "_intent"];
                            private _button = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,_ctrl);
                            _button ctrlSetText localize _label;
                            _button ctrlShow true;
                            _button ctrlEnable true;
                            _button ctrlSetEventHandler ["MouseButtonClick", format ["['OPS_OBJECTIVE_CONFIRM',[_this,'%1']] call ALIVE_fnc_SCOMTabletOnAction", _intent]];
                        } forEach [
                            [SCOMTablet_CTRL_BL1, "STR_ALIVE_SCOM_UI_RECON_POSITION", "recon"],
                            [SCOMTablet_CTRL_BL2, "STR_ALIVE_SCOM_UI_SAD_POSITION", "sad"],
                            [SCOMTablet_CTRL_BL3, "STR_ALIVE_SCOM_UI_AMBUSH_POSITION", "ambush"]
                        ];

                    };

                };

                case "OPS_OBJECTIVE_CONFIRM": {

                    private _commandState = [_logic,"commandState"] call MAINCLASS;

                    private _position = [_commandState,"opsObjectiveDesignatePos"] call ALIVE_fnc_hashGet;

                    if (_position isEqualTo []) exitwith {};

                    [_commandState,"opsObjectiveDesignatePos",[]] call ALIVE_fnc_hashSet;
                    [_logic,"commandState",_commandState] call MAINCLASS;

                    private _editMap = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditMap);
                    _editMap ctrlSetEventHandler ["MouseButtonDown", "['OP_MAP_CLICK_NULL',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

                    [_logic,"enableOpsWaiting", true] call MAINCLASS;

                    private _selOpcom = [_commandState,"opsOPCOMSelectedValue"] call ALIVE_fnc_hashGet;
                    private _playerID = getPlayerUID player;

                    // the button pressed: take or hold, or send a group for recon, search and destroy or an ambush
                    private _intent = (_args param [1, ""]);
                    if !(_intent in ["take", "hold", "recon", "sad", "ambush"]) then { _intent = "" };
                    ["OPS_ADD_OBJECTIVE", [_playerID,_selOpcom,_position,_intent]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer", 2];

                };

                case "OPS_OBJECTIVE_DESIGNATE_CANCEL": {

                    private _commandState = [_logic,"commandState"] call MAINCLASS;

                    [_commandState,"opsObjectiveDesignatePos",[]] call ALIVE_fnc_hashSet;
                    [_logic,"commandState",_commandState] call MAINCLASS;

                    private _editMap = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditMap);
                    _editMap ctrlSetEventHandler ["MouseButtonDown", "['OP_MAP_CLICK_NULL',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

                    // re-render from the cached snapshot

                    [_logic,"renderOpsObjectives"] call MAINCLASS;

                };

                case "OPS_OBJECTIVE_CANCEL": {

                    private _commandState = [_logic,"commandState"] call MAINCLASS;

                    private _selectedID = [_commandState,"opsObjectivesSelectedID"] call ALIVE_fnc_hashGet;

                    if (_selectedID == "") exitwith {};

                    [_logic,"enableOpsWaiting", true] call MAINCLASS;

                    private _selOpcom = [_commandState,"opsOPCOMSelectedValue"] call ALIVE_fnc_hashGet;
                    private _playerID = getPlayerUID player;

                    ["OPS_CANCEL_OBJECTIVE", [_playerID,_selOpcom,_selectedID]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer", 2];

                };

                case "OPS_OBJECTIVE_MOVE_UP";
                case "OPS_OBJECTIVE_MOVE_DOWN": {

                    private _commandState = [_logic,"commandState"] call MAINCLASS;

                    private _selectedID = [_commandState,"opsObjectivesSelectedID"] call ALIVE_fnc_hashGet;

                    if (_selectedID == "") exitwith {};

                    private _direction = if (_action == "OPS_OBJECTIVE_MOVE_UP") then {-1} else {1};

                    private _selOpcom = [_commandState,"opsOPCOMSelectedValue"] call ALIVE_fnc_hashGet;
                    private _playerID = getPlayerUID player;

                    ["OPS_MOVE_OBJECTIVE", [_playerID,_selOpcom,_selectedID,_direction]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer", 2];

                };

                case "OPS_WAYPOINT_LIST_SELECT": {

                    private ["_commandState","_selectedList","_selectedIndex","_listOptions","_listValues","_selectedOption","_selectedValue","_map"];

                    // on click of the ops group list

                    _commandState = [_logic,"commandState"] call MAINCLASS;

                    _selectedList = _args select 0 select 0;
                    _selectedIndex = _args select 0 select 1;

                    if(_selectedIndex >= 0) then {

                        // store the selected item in the state

                        _listOptions = [_commandState,"opsGroupWaypointsSelectedOptions"] call ALIVE_fnc_hashGet;
                        _listValues = [_commandState,"opsGroupWaypointsSelectedValues"] call ALIVE_fnc_hashGet;
                        _selectedOption = _listOptions select _selectedIndex;
                        _selectedValue = _listValues select _selectedIndex;

                        [_commandState,"opsGroupWaypointsSelectedIndex",_selectedIndex] call ALIVE_fnc_hashSet;
                        [_commandState,"opsGroupWaypointsSelectedValue",_selectedValue] call ALIVE_fnc_hashSet;

                        [_logic,"commandState",_commandState] call MAINCLASS;

                        // move the map to the selected profile

                        _map = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditMap);

                        ctrlMapAnimClear _map;
                        _map ctrlMapAnimAdd [0.5, ctrlMapScale _map, _selectedValue select 0];
                        ctrlMapAnimCommit _map;

                        [_logic, "enableWaypointSelected"] call MAINCLASS;

                    };
                };

                case "OPS_DELETE_WAYPOINT": {

                    private _commandState = [_logic,"commandState"] call MAINCLASS;
                    private _selectedIndex = [_commandState,"opsGroupWaypointsSelectedIndex",-1] call ALIVE_fnc_hashGet;
                    private _waypoints = [_commandState,"opsGroupWaypointsSelectedValues",[]] call ALIVE_fnc_hashGet;

                    if (_selectedIndex >= 0 && {_selectedIndex < count _waypoints}) then {

                        _waypoints deleteAt _selectedIndex;

                        private _typeOptions = [_commandState,"opsWPTypeOptions",[]] call ALIVE_fnc_hashGet;
                        private _typeValues = [_commandState,"opsWPTypeValues",[]] call ALIVE_fnc_hashGet;
                        private _waypointOptions = [];

                        {
                            private _typeValue = _x select 2;
                            private _typeIndex = _typeValues find _typeValue;
                            private _typeLabel = if (_typeIndex >= 0) then {
                                _typeOptions select _typeIndex
                            } else {
                                _typeValue
                            };

                            _waypointOptions pushBack format["Order %1: %2",_forEachIndex + 1,_typeLabel];
                        } forEach _waypoints;

                        // The editable arrays are authoritative until Apply. Rebuild the
                        // drawn chain so removing an active or planned order immediately
                        // removes the matching segment.
                        private _groupWaypoints = _waypoints apply {_x select 0};

                        [_commandState,"opsGroupWaypointsSelectedOptions",_waypointOptions] call ALIVE_fnc_hashSet;
                        [_commandState,"opsGroupWaypointsSelectedValues",_waypoints] call ALIVE_fnc_hashSet;
                        [_commandState,"opsGroupWaypoints",_groupWaypoints] call ALIVE_fnc_hashSet;
                        [_commandState,"opsGroupPlannedWaypoints",[]] call ALIVE_fnc_hashSet;
                        [_commandState,"opsGroupWaypointsPlanned",true] call ALIVE_fnc_hashSet;

                        private _waypointList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_WaypointList);
                        lbClear _waypointList;
                        {
                            _waypointList lbAdd _x;
                        } forEach _waypointOptions;

                        if (count _waypoints > 0) then {
                            private _newIndex = _selectedIndex min (count _waypoints - 1);
                            [_commandState,"opsGroupWaypointsSelectedIndex",_newIndex] call ALIVE_fnc_hashSet;
                            [_commandState,"opsGroupWaypointsSelectedValue",_waypoints select _newIndex] call ALIVE_fnc_hashSet;
                            [_logic,"commandState",_commandState] call MAINCLASS;

                            _waypointList lbSetCurSel _newIndex;
                            [_logic,"enableWaypointSelected"] call MAINCLASS;
                        } else {
                            [_commandState,"opsGroupWaypointsSelectedIndex",-1] call ALIVE_fnc_hashSet;
                            [_commandState,"opsGroupWaypointsSelectedValue",[]] call ALIVE_fnc_hashSet;
                            [_logic,"commandState",_commandState] call MAINCLASS;

                            {
                                private _control = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,_x);
                                _control ctrlShow false;
                            } forEach [SCOMTablet_CTRL_BL1,SCOMTablet_CTRL_WaypointTypeList,SCOMTablet_CTRL_WaypointSpeedList,SCOMTablet_CTRL_WaypointFormationList,SCOMTablet_CTRL_WaypointBehavourList];
                        };

                        private _backButton = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_SubMenuBack);
                        _backButton ctrlShow true;

                        private _buttonR2 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR2);
                        _buttonR2 ctrlShow true;
                        _buttonR2 ctrlSetText localize "STR_ALIVE_SCOM_UI_DISCARD_ORDERS";
                        _buttonR2 ctrlSetEventHandler ["MouseButtonClick", "['OPS_CANCEL_WAYPOINTS',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

                        private _buttonR3 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR3);
                        _buttonR3 ctrlShow true;
                        _buttonR3 ctrlSetText localize "STR_ALIVE_SCOM_UI_APPLY_ORDERS";
                        _buttonR3 ctrlSetEventHandler ["MouseButtonClick", "['OPS_APPLY_WAYPOINTS',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

                    };

                };

                case "OPS_WP_TYPE_LIST_SELECT": {

                    private ["_commandState","_selectedList","_selectedIndex","_listOptions","_listValues","_selectedOption","_selectedValue",
                    "_waypointSelectedIndex","_waypoints","_waypointSelected","_buttonR2","_buttonR3","_backButton"];

                    // on click of the ops group list

                    _commandState = [_logic,"commandState"] call MAINCLASS;

                    _selectedList = _args select 0 select 0;
                    _selectedIndex = _args select 0 select 1;

                    if(_selectedIndex >= 0) then {

                        // store the selected item in the state

                        _listOptions = [_commandState,"opsWPTypeOptions"] call ALIVE_fnc_hashGet;
                        _listValues = [_commandState,"opsWPTypeValues"] call ALIVE_fnc_hashGet;
                        _selectedOption = _listOptions select _selectedIndex;
                        _selectedValue = _listValues select _selectedIndex;

                        [_commandState,"opsWPTypeSelectedIndex",_selectedIndex] call ALIVE_fnc_hashSet;
                        [_commandState,"opsWPTypeSelectedValue",_selectedValue] call ALIVE_fnc_hashSet;

                        _waypointSelectedIndex = [_commandState,"opsGroupWaypointsSelectedIndex"] call ALIVE_fnc_hashGet;
                        _waypoints = [_commandState,"opsGroupWaypointsSelectedValues"] call ALIVE_fnc_hashGet;
                        _waypointSelected = _waypoints select _waypointSelectedIndex;

                        _waypointSelected set [2,_selectedValue];
                        _waypoints set [_waypointSelectedIndex,_waypointSelected];
                        [_commandState,"opsGroupWaypointsSelectedValues",_waypoints] call ALIVE_fnc_hashSet;

                        private _waypointOptions = [_commandState,"opsGroupWaypointsSelectedOptions"] call ALIVE_fnc_hashGet;
                        private _updatedOption = format["Order %1: %2",_waypointSelectedIndex + 1,_selectedOption];
                        _waypointOptions set [_waypointSelectedIndex,_updatedOption];
                        [_commandState,"opsGroupWaypointsSelectedOptions",_waypointOptions] call ALIVE_fnc_hashSet;

                        private _waypointList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_WaypointList);
                        _waypointList lbSetText [_waypointSelectedIndex,_updatedOption];

                        [_logic,"commandState",_commandState] call MAINCLASS;

                        _backButton = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_SubMenuBack);
                        _backButton ctrlShow true;

                        _buttonR2 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR2);
                        _buttonR2 ctrlShow true;
                        _buttonR2 ctrlSetText localize "STR_ALIVE_SCOM_UI_DISCARD_ORDERS";
                        _buttonR2 ctrlSetEventHandler ["MouseButtonClick", "['OPS_CANCEL_WAYPOINTS',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

                        _buttonR3 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR3);
                        _buttonR3 ctrlShow true;
                        _buttonR3 ctrlSetText localize "STR_ALIVE_SCOM_UI_APPLY_ORDERS";
                        _buttonR3 ctrlSetEventHandler ["MouseButtonClick", "['OPS_APPLY_WAYPOINTS',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

                    };
                };

                case "OPS_WP_SPEED_LIST_SELECT": {

                    private ["_commandState","_selectedList","_selectedIndex","_listOptions","_listValues","_selectedOption","_selectedValue",
                    "_waypointSelectedIndex","_waypoints","_waypointSelected","_buttonR2","_buttonR3","_backButton"];

                    // on click of the ops group list

                    _commandState = [_logic,"commandState"] call MAINCLASS;

                    _selectedList = _args select 0 select 0;
                    _selectedIndex = _args select 0 select 1;

                    if(_selectedIndex >= 0) then {

                        // store the selected item in the state

                        _listOptions = [_commandState,"opsWPSpeedOptions"] call ALIVE_fnc_hashGet;
                        _listValues = [_commandState,"opsWPSpeedValues"] call ALIVE_fnc_hashGet;
                        _selectedOption = _listOptions select _selectedIndex;
                        _selectedValue = _listValues select _selectedIndex;

                        [_commandState,"opsWPSpeedSelectedIndex",_selectedIndex] call ALIVE_fnc_hashSet;
                        [_commandState,"opsWPSpeedSelectedValue",_selectedValue] call ALIVE_fnc_hashSet;

                        _waypointSelectedIndex = [_commandState,"opsGroupWaypointsSelectedIndex"] call ALIVE_fnc_hashGet;
                        _waypoints = [_commandState,"opsGroupWaypointsSelectedValues"] call ALIVE_fnc_hashGet;
                        _waypointSelected = _waypoints select _waypointSelectedIndex;

                        _waypointSelected set [3,_selectedValue];
                        _waypoints set [_waypointSelectedIndex,_waypointSelected];
                        [_commandState,"opsGroupWaypointsSelectedValues",_waypoints] call ALIVE_fnc_hashSet;

                        [_logic,"commandState",_commandState] call MAINCLASS;

                        _backButton = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_SubMenuBack);
                        _backButton ctrlShow true;

                        _buttonR2 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR2);
                        _buttonR2 ctrlShow true;
                        _buttonR2 ctrlSetText localize "STR_ALIVE_SCOM_UI_DISCARD_ORDERS";
                        _buttonR2 ctrlSetEventHandler ["MouseButtonClick", "['OPS_CANCEL_WAYPOINTS',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

                        _buttonR3 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR3);
                        _buttonR3 ctrlShow true;
                        _buttonR3 ctrlSetText localize "STR_ALIVE_SCOM_UI_APPLY_ORDERS";
                        _buttonR3 ctrlSetEventHandler ["MouseButtonClick", "['OPS_APPLY_WAYPOINTS',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

                    };
                };

                case "OPS_WP_FORMATION_LIST_SELECT": {

                    private ["_commandState","_selectedList","_selectedIndex","_listOptions","_listValues","_selectedOption","_selectedValue",
                    "_waypointSelectedIndex","_waypoints","_waypointSelected","_buttonR2","_buttonR3","_backButton"];

                    // on click of the ops group list

                    _commandState = [_logic,"commandState"] call MAINCLASS;

                    _selectedList = _args select 0 select 0;
                    _selectedIndex = _args select 0 select 1;

                    if(_selectedIndex >= 0) then {

                        // store the selected item in the state

                        _listOptions = [_commandState,"opsWPFormationOptions"] call ALIVE_fnc_hashGet;
                        _listValues = [_commandState,"opsWPFormationValues"] call ALIVE_fnc_hashGet;
                        _selectedOption = _listOptions select _selectedIndex;
                        _selectedValue = _listValues select _selectedIndex;

                        [_commandState,"opsWPFormationSelectedIndex",_selectedIndex] call ALIVE_fnc_hashSet;
                        [_commandState,"opsWPFormationSelectedValue",_selectedValue] call ALIVE_fnc_hashSet;

                        _waypointSelectedIndex = [_commandState,"opsGroupWaypointsSelectedIndex"] call ALIVE_fnc_hashGet;
                        _waypoints = [_commandState,"opsGroupWaypointsSelectedValues"] call ALIVE_fnc_hashGet;
                        _waypointSelected = _waypoints select _waypointSelectedIndex;

                        _waypointSelected set [6,_selectedValue];
                        _waypoints set [_waypointSelectedIndex,_waypointSelected];
                        [_commandState,"opsGroupWaypointsSelectedValues",_waypoints] call ALIVE_fnc_hashSet;

                        [_logic,"commandState",_commandState] call MAINCLASS;

                        _backButton = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_SubMenuBack);
                        _backButton ctrlShow true;

                        _buttonR2 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR2);
                        _buttonR2 ctrlShow true;
                        _buttonR2 ctrlSetText localize "STR_ALIVE_SCOM_UI_DISCARD_ORDERS";
                        _buttonR2 ctrlSetEventHandler ["MouseButtonClick", "['OPS_CANCEL_WAYPOINTS',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

                        _buttonR3 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR3);
                        _buttonR3 ctrlShow true;
                        _buttonR3 ctrlSetText localize "STR_ALIVE_SCOM_UI_APPLY_ORDERS";
                        _buttonR3 ctrlSetEventHandler ["MouseButtonClick", "['OPS_APPLY_WAYPOINTS',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

                    };
                };

                case "OPS_WP_BEHAVIOUR_LIST_SELECT": {

                    private ["_commandState","_selectedList","_selectedIndex","_listOptions","_listValues","_selectedOption","_selectedValue",
                    "_waypointSelectedIndex","_waypoints","_waypointSelected","_buttonR2","_buttonR3","_backButton"];

                    // on click of the ops group list

                    _commandState = [_logic,"commandState"] call MAINCLASS;

                    _selectedList = _args select 0 select 0;
                    _selectedIndex = _args select 0 select 1;

                    if(_selectedIndex >= 0) then {

                        // store the selected item in the state

                        _listOptions = [_commandState,"opsWPBehaviourOptions"] call ALIVE_fnc_hashGet;
                        _listValues = [_commandState,"opsWPBehaviourValues"] call ALIVE_fnc_hashGet;
                        _selectedOption = _listOptions select _selectedIndex;
                        _selectedValue = _listValues select _selectedIndex;

                        [_commandState,"opsWPBehaviourSelectedIndex",_selectedIndex] call ALIVE_fnc_hashSet;
                        [_commandState,"opsWPBehaviourSelectedValue",_selectedValue] call ALIVE_fnc_hashSet;

                        _waypointSelectedIndex = [_commandState,"opsGroupWaypointsSelectedIndex"] call ALIVE_fnc_hashGet;
                        _waypoints = [_commandState,"opsGroupWaypointsSelectedValues"] call ALIVE_fnc_hashGet;
                        _waypointSelected = _waypoints select _waypointSelectedIndex;

                        _waypointSelected set [8,_selectedValue];
                        _waypoints set [_waypointSelectedIndex,_waypointSelected];
                        [_commandState,"opsGroupWaypointsSelectedValues",_waypoints] call ALIVE_fnc_hashSet;

                        [_logic,"commandState",_commandState] call MAINCLASS;

                        _backButton = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_SubMenuBack);
                        _backButton ctrlShow true;

                        _buttonR2 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR2);
                        _buttonR2 ctrlShow true;
                        _buttonR2 ctrlSetText localize "STR_ALIVE_SCOM_UI_DISCARD_ORDERS";
                        _buttonR2 ctrlSetEventHandler ["MouseButtonClick", "['OPS_CANCEL_WAYPOINTS',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

                        _buttonR3 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR3);
                        _buttonR3 ctrlShow true;
                        _buttonR3 ctrlSetText localize "STR_ALIVE_SCOM_UI_APPLY_ORDERS";
                        _buttonR3 ctrlSetEventHandler ["MouseButtonClick", "['OPS_APPLY_WAYPOINTS',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

                    };
                };

                case "OPS_CLEAR_WAYPOINTS": {

                    // a group has been selected for waypoint editing

                    private _commandState = [_logic,"commandState"] call MAINCLASS;

                    private _selectedProfile = [_commandState,"opsGroupsSelectedValue"] call ALIVE_fnc_hashGet;
                    private _profileID = _selectedProfile select 0;

                    // clear planned waypoints

                    [_commandState,"opsGroupPlannedWaypoints", []] call ALiVE_fnc_hashSet;

                    // show waiting until response comes back

                    [_logic,"enableOpsWaiting", true] call MAINCLASS;

                    // send the event to get further data from the command handler

                    private _playerID = getPlayerUID player;

                    ["OPS_CLEAR_PROFILE_WAYPOINTS", [_playerID,_profileID]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer", 2];

                };

                case "OPS_CANCEL_WAYPOINTS": {

                    private _commandState = [_logic,"commandState"] call MAINCLASS;

                    // store updates in state

                    [_commandState,"opsGroupPlannedWaypoints",[]] call ALIVE_fnc_hashSet;

                    // show waiting until response comes back

                    [_logic,"enableOpsWaiting", true] call MAINCLASS;

                    // send the event to get further data from the command handler\

                    private _selectedProfile = [_commandState,"opsGroupsSelectedValue"] call ALIVE_fnc_hashGet;
                    private _profileID = _selectedProfile select 0;

                    private _playerID = getPlayerUID player;

                    ["OPS_GET_PROFILE_WAYPOINTS", [_playerID,_profileID]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer", 2];

                };

                case "OPS_APPLY_WAYPOINTS": {

                    // a group has been selected for waypoint editing

                    private _commandState = [_logic,"commandState"] call MAINCLASS;

                    private _selectedProfile = [_commandState,"opsGroupsSelectedValue"] call ALIVE_fnc_hashGet;
                    private _waypoints = [_commandState,"opsGroupWaypointsSelectedValues"] call ALIVE_fnc_hashGet;

                    private _profileID = _selectedProfile select 0;

                    // reset planned waypoints

                    [_commandState,"opsGroupPlannedWaypoints", []] call ALiVE_fnc_hashSet;

                    // hide editing buttons

                    private _backButton = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_SubMenuBack);
                    _backButton ctrlShow true;

                    private _buttonR2 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR2);
                    _buttonR2 ctrlShow false;

                    private _buttonR3 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR3);
                    _buttonR3 ctrlShow false;

                    private _buttonR1 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR1);
                    _buttonR1 ctrlShow false;

                    private _buttonL1 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BL1);
                    _buttonL1 ctrlShow false;

                    // show waiting until response comes back

                    [_logic,"enableOpsWaiting", true] call MAINCLASS;

                    // send the event to get further data from the command handler

                    private _playerID = getPlayerUID player;

                    ["OPS_APPLY_PROFILE_WAYPOINTS", [_playerID,_profileID,_waypoints]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer", 2];

                };

                case "OPS_RESET": {

                    [_logic,"enableOpsInterface"] call MAINCLASS;

                };


            };

            // DEBUG -------------------------------------------------------------------------------------
            if(_debug) then {
                private ["_commandState"];
                _commandState = [_logic,"commandState"] call MAINCLASS;
                ["SCOM Action: %1",_action] call ALIVE_fnc_dump;
                _commandState call ALIVE_fnc_inspectHash;
            };
            // DEBUG -------------------------------------------------------------------------------------

        };
    };

    // INTEL ------------------------------------------------------------------------------------------------------------------------------

    case "enableIntelWaiting": {

        // show waiting text and disable selection lists for ops

        if (typename _args == "BOOL") then {

            if (_args) then {

                [_logic,"setOpsStatus", "Waiting..."] call MAINCLASS;

                private _intelTypeList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_IntelTypeList);
                _intelTypeList ctrlShow false;

            } else {

                [_logic,"setOpsStatus", ""] call MAINCLASS;

            };

        };

    };

    case "enableIntelInterface": {

        private ["_title","_backButton","_abortButton","_mainMap","_mainList","_intelTypeTitle","_intelTypeList","_editList",
        "_editMap","_rightMap","_buttonL1","_buttonL2","_buttonL3","_buttonR1","_buttonR2","_buttonR3","_markers","_waypointList",
        "_waypointTypeList","_waypointSpeedList","_waypointFormationList"];

        // prepare the interface elements for the intel interface

        _title = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_Title);
        _title ctrlShow true;

        _title ctrlSetText localize "STR_ALIVE_SCOM_UI_INTEL";

        _abortButton = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_SubMenuAbort);
        _abortButton ctrlShow true;

        _mainMap = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_MainMap);
        _mainMap ctrlShow true;

        _intelTypeTitle = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_IntelTypeTitle);
        _intelTypeTitle ctrlShow true;

        _intelTypeList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_IntelTypeList);
        _intelTypeList ctrlShow true;

        _editMap = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditMap);
        _editMap ctrlShow false;

        _backButton = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_SubMenuBack);
        // the first page: Back goes back to the C2ISTAR menu, for another tablet (#1089)
        _backButton ctrlShow true;
        _backButton ctrlSetText localize "STR_ALIVE_SCOM_UI_BACK";
        _backButton ctrlSetEventHandler ["MouseButtonClick", "if (isNil 'ALiVE_c2istar_fnc_backToMenu') then { closeDialog 0 } else { [] call ALiVE_c2istar_fnc_backToMenu }"];

        _editList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditList);
        _editList ctrlShow false;

        _waypointList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_WaypointList);
        _waypointList ctrlShow false;

        _waypointTypeList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_WaypointTypeList);
        _waypointTypeList ctrlShow false;

        _waypointSpeedList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_WaypointSpeedList);
        _waypointSpeedList ctrlShow false;

        _waypointFormationList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_WaypointFormationList);
        _waypointFormationList ctrlShow false;

        _waypointBehaviourList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_WaypointBehavourList);
        _waypointBehaviourList ctrlShow false;

        _rightMap = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_MapRight);
        _rightMap ctrlShow false;

        _buttonL1 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BL1);
        private _buttonL1DefaultPosition = _buttonL1 getVariable ["SCOM_defaultPosition",[]];
        if (_buttonL1DefaultPosition isEqualTo []) then {
            _buttonL1 setVariable ["SCOM_defaultPosition",ctrlPosition _buttonL1];
        } else {
            _buttonL1 ctrlSetPosition _buttonL1DefaultPosition;
            _buttonL1 ctrlCommit 0;
        };
        _buttonL1 ctrlSetTooltip "";
        _buttonL1 ctrlShow false;

        _buttonL2 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BL2);
        _buttonL2 ctrlShow false;

        _buttonL3 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BL3);
        _buttonL3 ctrlShow false;

        _buttonR1 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR1);
        _buttonR1 ctrlShow false;

        _buttonR2 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR2);
        _buttonR2 ctrlShow false;

        _buttonR3 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR3);
        _buttonR3 ctrlShow false;

        // clear markers

        _markers = [_logic,"marker"] call MAINCLASS;

        {
            deleteMarkerLocal _x;
        } foreach _markers;

        // Tablet Intel Log (Eric on Discord, 25 Oct): its button on the first page, with C2ISTAR's setting on
        [_logic,"clearLogMarkers"] call MAINCLASS;
        private _commandStateLog = [_logic,"commandState"] call MAINCLASS;
        [_commandStateLog,"intelViewMode",""] call ALIVE_fnc_hashSet;
        if (missionNamespace getVariable ["ALiVE_c2istar_intelLogEnabled", false]) then {
            _buttonR3 ctrlShow true;
            _buttonR3 ctrlEnable true;
            _buttonR3 ctrlSetText localize "STR_ALIVE_SCOM_UI_INTEL_LOG";
            _buttonR3 ctrlSetEventHandler ["MouseButtonClick", "['INTEL_VIEW_LOG',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];
        };

        // Commander's Picture: what the side's AI Commander has found out, with C2ISTAR's setting not Off
        [_logic,"clearCmdMarkers"] call MAINCLASS;
        [_logic,"cmdListWidth",false] call MAINCLASS;
        { (SCOM_getControl(SCOMTablet_CTRL_MainDisplay,_x)) ctrlEnable true } foreach [SCOMTablet_CTRL_BL1,SCOMTablet_CTRL_BL2,SCOMTablet_CTRL_BL3];
        _buttonR2 ctrlSetTooltip "";
        if ((missionNamespace getVariable ["ALiVE_c2istar_commanderPicture", "READ"]) != "OFF") then {
            // BR2's own place sits under the main map on this page: the Commander button takes BR3's row, or the row
            // below it when the Intel Log button is there
            private _r3 = ctrlPosition _buttonR3;
            private _r2Home = _buttonR2 getVariable ["SCOM_defaultPosition",[]];
            if (_r2Home isEqualTo []) then { _buttonR2 setVariable ["SCOM_defaultPosition",ctrlPosition _buttonR2] };
            private _logOn = missionNamespace getVariable ["ALiVE_c2istar_intelLogEnabled", false];
            _buttonR2 ctrlSetPosition [_r3 select 0, (_r3 select 1) + ([0, 1.18 * (_r3 select 3)] select _logOn), _r3 select 2, _r3 select 3];
            _buttonR2 ctrlCommit 0;
            _buttonR2 ctrlShow true;
            _buttonR2 ctrlEnable true;
            _buttonR2 ctrlSetText localize "STR_ALIVE_SCOM_CMD_TAB_COMMANDER";
            _buttonR2 ctrlSetTooltip localize "STR_ALIVE_SCOM_CMD_BUTTON_COMMENT";
            _buttonR2 ctrlSetEventHandler ["MouseButtonClick", "['INTEL_VIEW_COMMANDER',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];
        };

        // call reset

        [_logic,"resetIntel"] call MAINCLASS;

    };

    case "resetIntel": {

        private ["_commandState","_intelTypeTitle","_intelTypeList","_intelTypeListOptions"];

        // display the intel type selection list to begin with

        _commandState = [_logic,"commandState"] call MAINCLASS;

        // hide the loading status text

        [_logic,"setOpsStatus", ""] call MAINCLASS;

        _intelTypeTitle = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_IntelTypeTitle);
        _intelTypeTitle ctrlShow true;

        _intelTypeTitle ctrlSetText localize "STR_ALIVE_SCOM_UI_INTEL_TYPE";

        _intelTypeList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_IntelTypeList);

        _intelTypeListOptions = [_commandState,"intelTypeOptions"] call ALIVE_fnc_hashGet;

        lbClear _intelTypeList;
        _intelTypeList lbSetCurSel -1;

        {
            _intelTypeList lbAdd (format ["%1", _x]);
        } forEach _intelTypeListOptions;

        // set the event handler for the list selection event

        _intelTypeList ctrlSetEventHandler ["LBSelChanged", "['INTEL_TYPE_LIST_SELECT',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

    };

    case "enableIntelOPCOMSelect": {

        private["_back","_commandState","_opcomData","_intelTypeTitle","_intelTypeList","_intelTypeListOptions"];

        // once the user has selected the OPCOM state analysis
        // display the available OPCOM sides

        // display the reset button so the user can restart

        _back = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_SubMenuBack);
        _back ctrlShow true;

        _back ctrlSetText localize "STR_ALIVE_SCOM_UI_BACK";

        _back ctrlSetEventHandler ["MouseButtonClick", "['INTEL_RESET',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

        if(typeName _args == "ARRAY") then {

            _commandState = [_logic,"commandState"] call MAINCLASS;

            // hide the loading status text

            [_logic,"setOpsStatus", ""] call MAINCLASS;

            _opcomData = _args select 1;

            if(count(_opcomData) > 0) then {

                // display the opcom type selection list

                _opcomOptions = [];

                {
                    _opcomOptions pushBack (_x select 1);
                } foreach _opcomData;

                [_commandState,"intelOPCOMOptions",_opcomOptions] call ALIVE_fnc_hashSet;
                [_commandState,"intelOPCOMValues",_opcomData] call ALIVE_fnc_hashSet;

                [_logic,"commandState",_commandState] call MAINCLASS;

                _intelTypeTitle = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_IntelTypeTitle);
                _intelTypeTitle ctrlShow true;

                _intelTypeTitle ctrlSetText localize "STR_ALIVE_SCOM_UI_SELECT_COMMANDER_DISPLAY";

                _intelTypeList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_IntelTypeList);
                _intelTypeList ctrlShow true;

                lbClear _intelTypeList;
                _intelTypeList lbSetCurSel -1;

                {
                    _intelTypeList lbAdd format["%1", _x];
                } forEach _opcomOptions;

                // set the event handler for the list selection event

                _intelTypeList ctrlSetEventHandler ["LBSelChanged", "['INTEL_OPCOM_LIST_SELECT',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

            } else {

                [_logic,"setOpsStatus", "No OPCOM instances found"] call MAINCLASS;

                [_logic,"setOpsStatus", ""] call MAINCLASS;

            };

        };

    };

    case "enableIntelUnitMarking": {

        private["_back","_commandState","_profileBySide","_profileCount","_markers","_m","_intelTypeTitle","_intelLimit","_side","_faction","_leaderSide","_leaderFaction","_display"];

        // perform unit marking display

        // display the reset button so the user can restart

        _back = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_SubMenuBack);
        _back ctrlShow true;

        _back ctrlSetText localize "STR_ALIVE_SCOM_UI_BACK";

        _back ctrlSetEventHandler ["MouseButtonClick", "['INTEL_RESET',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

        if (_args isEqualType []) then {

            // hide the selection list title

            _intelTypeTitle = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_IntelTypeTitle);
            _intelTypeTitle ctrlShow false;

            // hide the loading status text

            [_logic,"setOpsStatus", ""] call MAINCLASS;

            _commandState = [_logic,"commandState"] call MAINCLASS;

            _intelLimit = [_logic,"intelLimit"] call MAINCLASS;
            _side = [_logic,"side"] call MAINCLASS;
            _faction = [_logic,"faction"] call MAINCLASS;

            _profileBySide = _args select 1;
            _knownEnemiesBySide = _args select 2;
            _profileCount = 0;
            _markers = [];

            // display the markers for inactive profiles

            {
                private ["_typePrefix","_color"];
                private _sideGroupsByType = _x;

                switch (_forEachIndex) do {
                    case 0: {
                        _typePrefix = "o";
                        _color = "ColorOPFOR";
                    };
                    case 1: {
                        _typePrefix = "b";
                        _color = "ColorBLUFOR";
                    };
                    case 2: {
                         _color = "ColorIndependent";
                         _typePrefix = "n";
                    };
                };

                {
                    // The order the server builds them in (fnc_commandHandler.sqf, unit marking), where
                    // artillery and AA come before air and sea. Read the other way round, artillery showed
                    // as aircraft, AA as unknown and naval units as mechanised.
                    _x params ["_infantry","_motorised","_mechanized","_armor","_artillery","_AAA","_air","_sea"];

                    // create markers for each profile type

                    {
                        _x params ["_position","_attackID"];
                        _profileMarker = format["%1_inf",_typePrefix];

                        _m = createMarkerLocal [format[MTEMPLATE,_profileCount], _position];
                        _m setMarkerShapeLocal "ICON";
                        _m setMarkerSizeLocal [0.6,0.6];
                        _m setMarkerTypeLocal _profileMarker;
                        _m setMarkerColorLocal _color;

                        // the map layer draws it as its side's NATO frame when ALiVE's pins are on, grouped with others close by (ALiVE_fnc_mapPins)
                        ["adopt", [_m, markerText _m, 45, "auto", {}, [], "auto"]] call ALiVE_fnc_mapPins;
                        _markers pushback _m;
                        _profileCount = _profileCount + 1;

                        if (_attackID != "") then {
                            _m = createMarkerLocal [format[MTEMPLATE,_attackID], [_position select 0,(_position select 1) + 15]];
                            _m setMarkerShapeLocal "ICON";
                            _m setMarkerSizeLocal [0.6,0.6];
                            ["pin", [_m, "mil_warning_noShadow", "threat", _color, ["w", "e", "i"] select (["b", "o", "n"] find _typePrefix)]] call ALiVE_fnc_mapPins;
                            _m setMarkerTextLocal "Combat";
                            _markers pushback _m;
                        };

                        false
                    } count _infantry;

                    {
                        _x params ["_position","_attackID"];
                        _profileMarker = format["%1_motor_inf",_typePrefix];

                        _m = createMarkerLocal [format[MTEMPLATE, _profileCount], _position];
                        _m setMarkerShapeLocal "ICON";
                        _m setMarkerSizeLocal [0.6,0.6];
                        _m setMarkerTypeLocal _profileMarker;
                        _m setMarkerColorLocal _color;

                        // the map layer draws it as its side's NATO frame when ALiVE's pins are on, grouped with others close by (ALiVE_fnc_mapPins)
                        ["adopt", [_m, markerText _m, 45, "auto", {}, [], "auto"]] call ALiVE_fnc_mapPins;
                        _markers pushback _m;
                        _profileCount = _profileCount + 1;

                        if (_attackID != "") then {
                            _m = createMarkerLocal [format[MTEMPLATE,_attackID], [_position select 0,(_position select 1) + 15]];
                            _m setMarkerShapeLocal "ICON";
                            _m setMarkerSizeLocal [0.6,0.6];
                            ["pin", [_m, "mil_warning_noShadow", "threat", _color, ["w", "e", "i"] select (["b", "o", "n"] find _typePrefix)]] call ALiVE_fnc_mapPins;
                            _m setMarkerTextLocal "Combat";
                            _markers pushback _m;
                        };

                        false
                    } count _motorised;

                    {
                        _x params ["_position","_attackID"];
                        _profileMarker = format["%1_mech_inf",_typePrefix];

                        _m = createMarkerLocal [format[MTEMPLATE, _profileCount], _position];
                        _m setMarkerShapeLocal "ICON";
                        _m setMarkerSizeLocal [0.6,0.6];
                        _m setMarkerTypeLocal _profileMarker;
                        _m setMarkerColorLocal _color;

                        // the map layer draws it as its side's NATO frame when ALiVE's pins are on, grouped with others close by (ALiVE_fnc_mapPins)
                        ["adopt", [_m, markerText _m, 45, "auto", {}, [], "auto"]] call ALiVE_fnc_mapPins;
                        _markers pushback _m;
                        _profileCount = _profileCount + 1;

                        if (_attackID != "") then {
                            _m = createMarkerLocal [format[MTEMPLATE,_attackID], [_position select 0,(_position select 1) + 15]];
                            _m setMarkerShapeLocal "ICON";
                            _m setMarkerSizeLocal [0.6,0.6];
                            ["pin", [_m, "mil_warning_noShadow", "threat", _color, ["w", "e", "i"] select (["b", "o", "n"] find _typePrefix)]] call ALiVE_fnc_mapPins;
                            _m setMarkerTextLocal "Combat";
                            _markers pushback _m;
                        };

                        false
                    } count _mechanized;

                    {
                        _x params ["_position","_attackID"];
                        _profileMarker = format["%1_armor",_typePrefix];

                        _m = createMarkerLocal [format[MTEMPLATE, _profileCount], _position];
                        _m setMarkerShapeLocal "ICON";
                        _m setMarkerSizeLocal [0.6,0.6];
                        _m setMarkerTypeLocal _profileMarker;
                        _m setMarkerColorLocal _color;

                        // the map layer draws it as its side's NATO frame when ALiVE's pins are on, grouped with others close by (ALiVE_fnc_mapPins)
                        ["adopt", [_m, markerText _m, 45, "auto", {}, [], "auto"]] call ALiVE_fnc_mapPins;
                        _markers pushback _m;
                        _profileCount = _profileCount + 1;

                        if (_attackID != "") then {
                            _m = createMarkerLocal [format[MTEMPLATE,_attackID], [_position select 0,(_position select 1) + 15]];
                            _m setMarkerShapeLocal "ICON";
                            _m setMarkerSizeLocal [0.6,0.6];
                            ["pin", [_m, "mil_warning_noShadow", "threat", _color, ["w", "e", "i"] select (["b", "o", "n"] find _typePrefix)]] call ALiVE_fnc_mapPins;
                            _m setMarkerTextLocal "Combat";
                            _markers pushback _m;
                        };

                        false
                    } count _armor;

                    {
                        _x params ["_position","_attackID"];
                        _profileMarker = format["%1_air",_typePrefix];

                        _m = createMarkerLocal [format[MTEMPLATE, _profileCount], _position];
                        _m setMarkerShapeLocal "ICON";
                        _m setMarkerSizeLocal [0.6,0.6];
                        _m setMarkerTypeLocal _profileMarker;
                        _m setMarkerColorLocal _color;

                        // the map layer draws it as its side's NATO frame when ALiVE's pins are on, grouped with others close by (ALiVE_fnc_mapPins)
                        ["adopt", [_m, markerText _m, 45, "auto", {}, [], "auto"]] call ALiVE_fnc_mapPins;
                        _markers pushback _m;
                        _profileCount = _profileCount + 1;

                        if (_attackID != "") then {
                            _m = createMarkerLocal [format[MTEMPLATE,_attackID], [_position select 0,(_position select 1) + 15]];
                            _m setMarkerShapeLocal "ICON";
                            _m setMarkerSizeLocal [0.6,0.6];
                            ["pin", [_m, "mil_warning_noShadow", "threat", _color, ["w", "e", "i"] select (["b", "o", "n"] find _typePrefix)]] call ALiVE_fnc_mapPins;
                            _m setMarkerTextLocal "Combat";
                            _markers pushback _m;
                        };

                        false
                    } count _air;

                    {
                        _x params ["_position","_attackID"];
                        _profileMarker = format["%1_naval",_typePrefix];

                        _m = createMarkerLocal [format[MTEMPLATE, _profileCount], _position];
                        _m setMarkerShapeLocal "ICON";
                        _m setMarkerSizeLocal [0.6,0.6];
                        _m setMarkerTypeLocal _profileMarker;
                        _m setMarkerColorLocal _color;

                        // the map layer draws it as its side's NATO frame when ALiVE's pins are on, grouped with others close by (ALiVE_fnc_mapPins)
                        ["adopt", [_m, markerText _m, 45, "auto", {}, [], "auto"]] call ALiVE_fnc_mapPins;
                        _markers pushback _m;
                        _profileCount = _profileCount + 1;

                        if (_attackID != "") then {
                            _m = createMarkerLocal [format[MTEMPLATE,_attackID], [_position select 0,(_position select 1) + 15]];
                            _m setMarkerShapeLocal "ICON";
                            _m setMarkerSizeLocal [0.6,0.6];
                            ["pin", [_m, "mil_warning_noShadow", "threat", _color, ["w", "e", "i"] select (["b", "o", "n"] find _typePrefix)]] call ALiVE_fnc_mapPins;
                            _m setMarkerTextLocal "Combat";
                            _markers pushback _m;
                        };

                        false
                    } count _sea;

                    {
                        _x params ["_position","_attackID"];
                        _profileMarker = format["%1_art",_typePrefix];

                        _m = createMarkerLocal [format[MTEMPLATE, _profileCount], _position];
                        _m setMarkerShapeLocal "ICON";
                        _m setMarkerSizeLocal [0.5,0.5];
                        _m setMarkerTypeLocal _profileMarker;
                        _m setMarkerColorLocal _color;

                        // the map layer draws it as its side's NATO frame when ALiVE's pins are on, grouped with others close by (ALiVE_fnc_mapPins)
                        ["adopt", [_m, markerText _m, 45, "auto", {}, [], "auto"]] call ALiVE_fnc_mapPins;
                        _markers pushback _m;
                        _profileCount = _profileCount + 1;

                        if (_attackID != "") then {
                            _m = createMarkerLocal [format[MTEMPLATE,_attackID], [_position select 0,(_position select 1) + 15]];
                            _m setMarkerShapeLocal "ICON";
                            _m setMarkerSizeLocal [0.75,0.75];
                            ["pin", [_m, "mil_warning_noShadow", "threat", _color, ["w", "e", "i"] select (["b", "o", "n"] find _typePrefix)]] call ALiVE_fnc_mapPins;
                            _m setMarkerTextLocal "Combat";
                            _markers pushback _m;
                        };

                        false
                    } count _artillery;

                    {
                        _x params ["_position","_attackID"];
                        _profileMarker = format["%1_antiair",_typePrefix];

                        _m = createMarkerLocal [format[MTEMPLATE, _profileCount], _position];
                        _m setMarkerShapeLocal "ICON";
                        _m setMarkerSizeLocal [0.5,0.5];
                        _m setMarkerTypeLocal _profileMarker;
                        _m setMarkerColorLocal _color;

                        // the map layer draws it as its side's NATO frame when ALiVE's pins are on, grouped with others close by (ALiVE_fnc_mapPins)
                        ["adopt", [_m, markerText _m, 45, "auto", {}, [], "auto"]] call ALiVE_fnc_mapPins;
                        _markers pushback _m;
                        _profileCount = _profileCount + 1;

                        if (_attackID != "") then {
                            _m = createMarkerLocal [format[MTEMPLATE,_attackID], [_position select 0,(_position select 1) + 15]];
                            _m setMarkerShapeLocal "ICON";
                            _m setMarkerSizeLocal [0.75,0.75];
                            ["pin", [_m, "mil_warning_noShadow", "threat", _color, ["w", "e", "i"] select (["b", "o", "n"] find _typePrefix)]] call ALiVE_fnc_mapPins;
                            _m setMarkerTextLocal "Combat";
                            _markers pushback _m;
                        };

                        false
                    } count _AAA;
                    false
                } count _sideGroupsByType;
            } foreach _profileBySide;

            {
                private ["_color","_type"];
                private _sideProfiles = _x;

                switch (_forEachIndex) do {
                    case 0: {
                        _color = "ColorOPFOR";
                        _type = "o_unknown";
                    };
                    case 1: {
                        _color = "ColorBLUFOR";
                        _type = "b_unknown";
                    };
                    case 2: {
                         _color = "ColorIndependent";
                         _type = "n_unknown";
                    };
                };

                {
                    private _position = _x;

                    _m = createMarkerLocal [format[MTEMPLATE, _profileCount], _position];
                    _m setMarkerTypeLocal _type;
                    _m setMarkerShapeLocal "ICON";
                    _m setMarkerSizeLocal [.5, .5];
                    _m setMarkerColorLocal _color;

                    // the map layer draws it as its side's NATO frame when ALiVE's pins are on, grouped with others close by (ALiVE_fnc_mapPins)
                    ["adopt", [_m, markerText _m, 45, "auto", {}, [], "auto"]] call ALiVE_fnc_mapPins;
                    _markers pushback _m;
                    _profileCount = _profileCount + 1;

                    false
                } count _sideProfiles;
            } foreach _knownEnemiesBySide;

            // store the marker state for clearing later

            [_logic,"marker",_markers] call MAINCLASS;

            // add color key

            _intelTypeList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_IntelTypeList);
            lbclear _intelTypeList;
            _intelTypeList ctrlShow true;

            _intelTypeList ctrlRemoveAllEventHandlers "LBSelChanged";

            _intelTypeList lbadd "Red - Opfor";
            _intelTypeList lbadd "Blue - Blufor";
            _intelTypeList lbadd "Green - Independent";

        };

    };

    case "enableIntelIMINT": {

        private["_commandState","_back","_sources","_intelTypeTitle","_intelTypeList","_listValues"];

        // displays list of IMINT sources

        _commandState = [_logic,"commandState"] call MAINCLASS;

        [_logic,"setOpsStatus", ""] call MAINCLASS;

        if (_args isEqualType []) then {

            _listValues = [];
            _sources = _args select 1;


            _intelTypeTitle = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_IntelTypeTitle);
            _intelTypeTitle ctrlShow true;

            _intelTypeTitle ctrlSetText localize "STR_ALIVE_SCOM_UI_SELECT_IMINT";

            _intelTypeList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_IntelTypeList);
            _intelTypeList ctrlShow true;

            lbClear _intelTypeList;
            _intelTypeList lbSetCurSel -1;

            if (count _sources > 0) then {
                {
                    _x params ["_obj","_name"];

                    if (isnil "_name") then {
                        _intelTypeList lbAdd (name _obj);
                    } else {
                        _intelTypeList lbAdd _name;
                    };

                    _listValues pushback _obj;
                } foreach _sources;

            } else {
                _intelTypeTitle ctrlSetText localize "STR_ALIVE_SCOM_UI_NO_IMINT";
            };

            [_commandState,"intelListValues", _listValues] call ALIVE_fnc_hashSet;
            _intelTypeList ctrlSetEventHandler ["LBSelChanged", "['INTEL_IMINT_SOURCE_SELECT',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];
        };

        // display the reset button so the user can restart

        _back = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_SubMenuBack);
        _back ctrlShow true;

        _back ctrlSetText localize "STR_ALIVE_SCOM_UI_BACK";

        _back ctrlSetEventHandler ["MouseButtonClick", "['INTEL_RESET',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

    };

    case "enableIntelOPCOMObjectives": {

        // preform OPCOM objective display

        if (_args isEqualType []) then {

            private _commandState = [_logic,"commandState"] call MAINCLASS;

            private _opcomData = _args select 1;

            if (count _opcomData > 0) then {

                // hide the selection list title

                private _intelTypeTitle = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_IntelTypeTitle);
                _intelTypeTitle ctrlShow false;

                // hide the loading status text

                [_logic,"setOpsStatus", ""] call MAINCLASS;

                private _opcomSide = ([_commandState,"intelOPCOMSelectedValue"] call ALIVE_fnc_hashGet) select 2;

                private _color = "ColorYellow";
                private _profileMarker = "b_unknown";

                private _markers = [];

                // set the side color
                switch(_opcomSide) do {
                    case "EAST":{
                        _color = "ColorOPFOR";
                        _profileMarker = "o_unknown";
                    };
                    case "WEST":{
                        _color = "ColorBLUFOR";
                        _profileMarker = "b_unknown";
                    };
                    case "CIV":{
                        _color = "ColorYellow";
                        _profileMarker = "b_unknown";
                    };
                    case "GUER":{
                        _color = "ColorIndependent";
                        _profileMarker = "n_unknown";
                    };
                    default {
                        _color = "ColorYellow";
                    };
                };

                {
                    private _size = _x select 0;
                    private _center = _x select 1;
                    private _tacom_state = _x select 2;
                    private _opcom_state = _x select 3;
                    private _sections = _x select 4;

                    private _opcomColor = "ColorWhite";

                    //-- Orders
                    switch (_opcom_state) do {
                        case "unassigned": {
                            _opcomColor = "ColorWhite"
                        };
                        case "idle": {
                            _opcomColor = "ColorYellow"
                        };
                        case "reserve";
                        case "reserving": {
                            _opcomColor = "ColorGreen"
                        };
                        case "defend";
                        case "defending": {
                            _opcomColor = "ColorBlue"
                        };
                        // "attack" is every objective the enemy holds, waiting its turn; only "attacking" ones
                        // are being attacked, as many as Simultaneous Objectives allows. Both were red before
                        // (and "attacking" white), so most of the map read as under attack
                        case "attack": {
                            _opcomColor = "ColorOrange"
                        };
                        case "attacking": {
                            _opcomColor = "ColorRed"
                        };
                        default {
                            _opcomColor = "ColorWhite"
                        };
                    };

                    private _alpha = 1;

                    // create the objective area marker
                    private _m = createMarkerLocal [format[MTEMPLATE, _forEachIndex], _center];
                    _m setMarkerShapeLocal "Ellipse";
                    _m setMarkerBrushLocal "FDiagonal";
                    _m setMarkerSizeLocal [_size, _size];
                    _m setMarkerColorLocal _opcomColor;
                    _m setMarkerAlphaLocal _alpha;

                    _markers pushback _m;

                    private _icon = "EMPTY";
                    private _text = "";

                    private _objectiveID = _forEachIndex;

                    // create the profile marker
                    {
                        private _position = _x select 0;
                        private _dir = _x select 1;

                        // create section marker
                        private _m = createMarkerLocal [format[MTEMPLATE, format["%1%2_profile", _objectiveID, _forEachIndex]], _position];
                        _m setMarkerShapeLocal "ICON";
                        _m setMarkerSizeLocal [0.5,0.5];
                        _m setMarkerTypeLocal _profileMarker;
                        _m setMarkerColorLocal _color;
                        _m setMarkerAlphaLocal _alpha;
                        // what the group is doing, e.g. "Attacking Agia Marina" (#1234); a friendly commander's groups only
                        _m setMarkerTextLocal (_x param [2, ""]);

                        // the map layer draws it as its side's NATO frame when ALiVE's pins are on, grouped with others close by (ALiVE_fnc_mapPins)
                        ["adopt", [_m, markerText _m, 45, "auto", {}, [], "auto"]] call ALiVE_fnc_mapPins;
                        _markers pushback _m;

                        if (!isnil "_tacom_state") then {
                            switch(_tacom_state) do {
                                case "recon":{

                                    // create direction marker
                                    private _m = createMarkerLocal [format[MTEMPLATE, format["%1%2_dir", _objectiveID, _forEachIndex]], _position getpos [100, _dir]];
                                    _m setMarkerShapeLocal "ICON";
                                    _m setMarkerSizeLocal [0.5,0.5];
                                    _m setMarkerTypeLocal "mil_arrow_noShadow";
                                    _m setMarkerColorLocal _color;
                                    _m setMarkerAlphaLocal _alpha;
                                    _m setMarkerDirLocal _dir;

                                    _markers pushback _m;

                                };
                                case "capture":{

                                    // create direction marker
                                    private _m = createMarkerLocal [format[MTEMPLATE, format["%1%2_dir", _objectiveID, _forEachIndex]], _position getpos [100, _dir]];
                                    _m setMarkerShapeLocal "ICON";
                                    _m setMarkerSizeLocal [0.5,0.5];
                                    _m setMarkerTypeLocal "mil_arrow2_noShadow";
                                    _m setMarkerColorLocal _color;
                                    _m setMarkerAlphaLocal _alpha;
                                    _m setMarkerDirLocal _dir;

                                    _markers pushback _m;

                                };
                            };
                        };

                    } forEach _sections;

                    if (!isnil "_tacom_state") then {
                        switch(_tacom_state) do {
                            case "reserve":{
                                _icon = "mil_marker_noShadow";
                                _text = " occupied";
                            };
                            case "defend":{
                                _icon = "mil_marker_noShadow";
                                _text = " occupied";
                            };
                            case "recon":{
                                _icon = "EMPTY";
                                _text = " sighting";
                            };
                            case "capture":{
                                _icon = "mil_warning_noShadow";
                                _text = " captured";
                            };
                        };
                    };

                    // create type marker

                    private _m = createMarkerLocal [format[MTEMPLATE, format["%1_type", _objectiveID]], _center];
                    _m setMarkerShapeLocal "ICON";
                    _m setMarkerSizeLocal [0.5, 0.5];
                    _m setMarkerTypeLocal _icon;
                    _m setMarkerColorLocal _color;
                    _m setMarkerAlphaLocal _alpha;
                    _m setMarkerTextLocal _text;

                    _markers pushback _m;

                } forEach _opcomData;

                // store the marker state for clearing later

                [_logic,"marker", _markers] call MAINCLASS;

                // add color key

                private _intelTypeList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_IntelTypeList);
                lbclear _intelTypeList;
                _intelTypeList ctrlshow true;

                _intelTypeList ctrlRemoveAllEventHandlers "LBSelChanged";

                _intelTypeList lbadd "White - Unassigned";
                _intelTypeList lbadd "Yellow - Idle";
                _intelTypeList lbadd "Green - Reserve";
                _intelTypeList lbadd "Orange - Enemy held";
                _intelTypeList lbadd "Red - Being attacked";
                _intelTypeList lbadd "Blue - Defend";

            } else {

                [_logic,"setOpsStatus", "No OPCOM instances found"] call MAINCLASS;

                [_logic,"setOpsStatus", ""] call MAINCLASS;

            };
        };
    };


    // OPS ------------------------------------------------------------------------------------------------------------------------------


    case "enableOpsWaiting": {

        // show waiting text and disable selection lists for ops

        if (_args isEqualType true) then {

            if (_args) then {

                [_logic,"setOpsStatus", "Waiting..."] call MAINCLASS;

            } else {

                [_logic,"setOpsStatus", ""] call MAINCLASS;

            };

        };

    };

    case "setOpsStatus": {

        private _statusText = _args;

        _status = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_IntelStatus);
        _status ctrlShow true;
        _status ctrlSetText _statusText;

    };

    case "enableOpsInterface": {

        private ["_commandState","_isInstantJoinMode","_isSpectateMode","_title","_backButton","_abortButton","_mainList","_editMap","_mainMap","_leftMap",
        "_intelTypeTitle","_intelTypeList","_buttonL1","_buttonL2","_buttonL3","_buttonR1","_buttonR2","_buttonR3",
        "_editList","_editMap","_waypointList","_waypointTypeList","_waypointSpeedList","_waypointFormationList","_waypointBehaviourList"];

        // prepare the interface elements for the ops interface

        _title = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_Title);
        _title ctrlShow true;

        _title ctrlSetText localize "STR_ALIVE_SCOM_UI_OPERATIONS";

        _abortButton = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_SubMenuAbort);
        _abortButton ctrlShow true;

        // check instant join mode

        _commandState = [_logic,"commandState"] call MAINCLASS;

        _isInstantJoinMode = [_commandState,"opsGroupInstantJoin"] call ALIVE_fnc_hashGet;
        _isSpectateMode = [_commandState,"opsGroupSpectate"] call ALIVE_fnc_hashGet;

        if(_isInstantJoinMode || _isSpectateMode) then {

            _editList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditList);
            _editList ctrlShow false;

            _editMap = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditMap);
            _editMap ctrlShow false;

            _back = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_SubMenuBack);
            _back ctrlShow true;

            if(_isInstantJoinMode) then {

                _back ctrlSetText localize "STR_ALIVE_SCOM_UI_CANCEL_JOIN";

                _back ctrlSetEventHandler ["MouseButtonClick", "['OPS_CANCEL_JOIN_GROUP',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

            };

            if(_isSpectateMode) then {

                _back ctrlSetText localize "STR_ALIVE_SCOM_UI_CANCEL_SPECTATE";

                _back ctrlSetEventHandler ["MouseButtonClick", "['OPS_CANCEL_SPECTATE_GROUP',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

            };

        }else{

            _editList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditList);
            _editList ctrlShow true;

            _editMap = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditMap);
            _editMap ctrlShow true;

            _backButton = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_SubMenuBack);
            // the first page: Back goes back to the C2ISTAR menu, for another tablet (#1089)
            _backButton ctrlShow true;
            _backButton ctrlSetText localize "STR_ALIVE_SCOM_UI_BACK";
            _backButton ctrlSetEventHandler ["MouseButtonClick", "if (isNil 'ALiVE_c2istar_fnc_backToMenu') then { closeDialog 0 } else { [] call ALiVE_c2istar_fnc_backToMenu }"];

            _editMap ctrlSetEventHandler ["MouseButtonDown", "['OP_MAP_CLICK_NULL',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

        };

        _rightMap = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_MapRight);
        _rightMap ctrlShow false;

        _waypointList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_WaypointList);
        _waypointList ctrlShow false;

        _waypointTypeList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_WaypointTypeList);
        _waypointTypeList ctrlShow false;

        _waypointSpeedList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_WaypointSpeedList);
        _waypointSpeedList ctrlShow false;

        _waypointFormationList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_WaypointFormationList);
        _waypointFormationList ctrlShow false;

        _waypointBehaviourList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_WaypointBehavourList);
        _waypointBehaviourList ctrlShow false;

        _mainMap = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_MainMap);
        _mainMap ctrlShow false;

        _intelTypeTitle = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_IntelTypeTitle);
        _intelTypeTitle ctrlShow false;

        _intelTypeList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_IntelTypeList);
        _intelTypeList ctrlShow false;

        _buttonL1 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BL1);
        private _buttonL1DefaultPosition = _buttonL1 getVariable ["SCOM_defaultPosition",[]];
        if (_buttonL1DefaultPosition isEqualTo []) then {
            _buttonL1 setVariable ["SCOM_defaultPosition",ctrlPosition _buttonL1];
        } else {
            _buttonL1 ctrlSetPosition _buttonL1DefaultPosition;
            _buttonL1 ctrlCommit 0;
        };
        _buttonL1 ctrlSetTooltip "";
        _buttonL1 ctrlShow false;

        _buttonL2 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BL2);
        _buttonL2 ctrlShow false;

        _buttonL3 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BL3);
        _buttonL3 ctrlShow false;

        _buttonR1 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR1);
        _buttonR1 ctrlShow false;

        _buttonR2 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR2);
        _buttonR2 ctrlShow false;

        _buttonR3 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR3);
        _buttonR3 ctrlShow false;

        // clear markers

        _markers = [_logic,"marker"] call MAINCLASS;

        {
            deleteMarkerLocal _x;
        } foreach _markers;

        [_logic,"clearObjMarkers"] call MAINCLASS;

        // call reset

        if!(_isInstantJoinMode || _isSpectateMode) then {

            [_logic,"resetOps"] call MAINCLASS;

        };

        // add map draw eh - remove any previous one first, this runs on every
        // tablet open and ctrlAddEventHandler stacks otherwise

        private _drawEH = _editMap getVariable ["SCOM_opsDrawEH", -1];
        if (_drawEH != -1) then {
            _editMap ctrlRemoveEventHandler ["Draw", _drawEH];
        };

        // ALiVE's map layer (the group symbols, ALiVE_fnc_mapPins) is drawn from this same handler: its own
        // handler on this map never ran (Jman 29 Oct, the Groups page showed no symbols), so it comes off
        // and the variable tells the layer this map is already drawn
        private _layerEH = _editMap getVariable ["ALiVE_mapPins_eh", -1];
        if (_layerEH isEqualType 0 && {_layerEH >= 0}) then { _editMap ctrlRemoveEventHandler ["Draw", _layerEH] };
        _editMap setVariable ["ALiVE_mapPins_eh", -2];

        _drawEH = _editMap ctrlAddEventHandler ["Draw",{
            [ALiVE_SUP_COMMAND,"opsDrawWaypoints", _this] call ALiVE_fnc_SCOM;
            // pins last, so the group symbols and names sit on top of the waypoint lines
            _this call ALiVE_fnc_mapPinsDraw;
        }];

        _editMap setVariable ["SCOM_opsDrawEH", _drawEH];
    };

    case "resetOps": {

        // display the ops opcom side selection list to begin with

        private _commandState = [_logic,"commandState"] call MAINCLASS;

        // reset the waypoint data

        [_commandState,"opsGroupSelectedProfile",[]] call ALIVE_fnc_hashSet;
        [_commandState,"opsGroupWaypoints",[]] call ALIVE_fnc_hashSet;
        [_commandState,"opsGroupPlannedWaypoints",[]] call ALIVE_fnc_hashSet;
        [_commandState,"opsGroupWaypointsPlanned",false] call ALIVE_fnc_hashSet;

        // reset the objectives view

        [_commandState,"opsViewMode","GROUPS"] call ALIVE_fnc_hashSet;
        [_commandState,"opsObjectivesData",[]] call ALIVE_fnc_hashSet;
        [_commandState,"opsObjectivesMeta",[]] call ALIVE_fnc_hashSet;
        [_commandState,"opsObjectivesSelectedID",""] call ALIVE_fnc_hashSet;
        [_commandState,"opsObjectiveDesignatePos",[]] call ALIVE_fnc_hashSet;


        //[_logic,"commandState",_commandState] call MAINCLASS;

        // clear the group list

        private _editList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditList);
        lbClear _editList;
        _editList lbSetCurSel 0;

        // show waiting until response comes back

        [_logic,"enableOpsWaiting", true] call MAINCLASS;

        // send the event to get further data from the command handler

        private _opsLimit = [_logic,"opsLimit"] call MAINCLASS;
        private _side = [_logic,"side"] call MAINCLASS;
        private _faction = [_logic,"faction"] call MAINCLASS;

        private _playerID = getPlayerUID player;

        ["OPS_DATA_PREPARE", [_playerID,_opsLimit,_side,_faction]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer", 2];

    };

    case "enableOpsOPCOMSelect": {

        private["_back","_commandState","_opcomData","_opsTypeTitle","_opsTypeList","_opcomOptions","_sideDisplay"];

        // once the list of opcom instances has been loaded
        // display the available OPCOM sides

        private _title = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_Title);
        _title ctrlSetText localize "STR_ALIVE_SCOM_UI_SELECT_COMMANDER_TITLE";


        _back = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_SubMenuBack);
        // the first page: Back goes back to the C2ISTAR menu, for another tablet (#1089)
        _back ctrlShow true;
        _back ctrlSetText localize "STR_ALIVE_SCOM_UI_BACK";
        _back ctrlSetEventHandler ["MouseButtonClick", "if (isNil 'ALiVE_c2istar_fnc_backToMenu') then { closeDialog 0 } else { [] call ALiVE_c2istar_fnc_backToMenu }"];

        if(typeName _args == "ARRAY") then {

            _commandState = [_logic,"commandState"] call MAINCLASS;

            _opcomData = _args select 1;

            if (count _opcomData > 0) then {

                // hide the loading status text

                [_logic,"setOpsStatus", ""] call MAINCLASS;

                // display the opcom type selection list

                _opcomOptions = [];

                {
                    _opcomOptions pushBack (_x select 1);
                } foreach _opcomData;

                [_commandState,"opsOPCOMOptions",_opcomOptions] call ALIVE_fnc_hashSet;
                [_commandState,"opsOPCOMValues",_opcomData] call ALIVE_fnc_hashSet;

                [_logic,"commandState",_commandState] call MAINCLASS;

                _opsTypeTitle = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_IntelTypeTitle);
                _opsTypeTitle ctrlShow true;

                _opsTypeTitle ctrlSetText localize "STR_ALIVE_SCOM_UI_SELECT_COMMANDER_USE";

                _opsTypeList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_IntelTypeList);
                _opsTypeList ctrlShow true;

                lbClear _opsTypeList;
                _opsTypeList lbSetCurSel -1;

                {
                    _opsTypeList lbAdd format["%1", _x];
                } forEach _opcomOptions;

                // set the event handler for the list selection event

                _opsTypeList ctrlSetEventHandler ["LBSelChanged", "['OPS_OPCOM_LIST_SELECT',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

                // Most missions expose one commander. Skip a redundant choice
                // while preserving the list for missions that expose several.
                if (count(_opcomOptions) == 1) then {
                    _opsTypeList lbSetCurSel 0;
                };

            } else {

                [_logic,"setOpsStatus", "No OPCOM instances found"] call MAINCLASS;

            };

        };

    };

    case "enableOpsHighCommand": {

        private ["_commandState","_selectedSide","_groupData","_editList","_options","_values",
        "_opsTypeTitle","_opsTypeList","_rightMap","_mainMap","_profileID","_position","_label","_typePrefix"];

        // populate group list and map markers

        if(_args isEqualType []) then {

            _commandState = [_logic,"commandState"] call MAINCLASS;

            _selectedSide = _args select 1;
            _groupData = _args select 2;

            private _title = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_Title);
            _title ctrlSetText localize "STR_ALIVE_SCOM_UI_GROUPS_TITLE";

            private _back = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_SubMenuBack);
            _back ctrlShow true;
            // Back, like every other page (Jman 19 Oct): to the commander list when there are several to pick from,
            // and straight to the C2ISTAR menu when there is one, because that list picks a lone commander by
            // itself and would only bring the player back here
            _back ctrlSetText localize "STR_ALIVE_SCOM_UI_BACK";
            if (count ([_commandState,"opsOPCOMOptions",[]] call ALIVE_fnc_hashGet) > 1) then {
                _back ctrlSetEventHandler ["MouseButtonClick", "['OPS_RESET',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];
            } else {
                _back ctrlSetEventHandler ["MouseButtonClick", "if (isNil 'ALiVE_c2istar_fnc_backToMenu') then { closeDialog 0 } else { [] call ALiVE_c2istar_fnc_backToMenu }"];
            };

            if(count(_groupData) > 0) then {

                // clear the ops type selection list and title

                _opsTypeTitle = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_IntelTypeTitle);
                _opsTypeTitle ctrlShow false;

                _opsTypeTitle ctrlSetText "";

                _opsTypeList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_IntelTypeList);
                _opsTypeList ctrlShow false;

                lbClear _opsTypeList;
                _opsTypeList lbSetCurSel -1;

                // store profiles to state

                [_commandState,"opsGroups", _groupData] call ALIVE_fnc_hashSet;

                // set list items by category type

                _groupData params ["_infantry","_motorised","_mechanized","_armor","_air","_sea","_artillery","_AAA"];

                _editList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditList);
                _editList ctrlShow true;

                lbClear _editList;
                _editList lbSetCurSel -1;

                _options = [];
                _values = [];

                _color = "ColorYellow";
                _typePrefix = "n";
                _alpha = 0.7;

                // the last list's markers go first: this view is drawn again when a group is locked or
                // unlocked and when Instant Join is cancelled, and markers dropped from the list without
                // being deleted stayed on the map after the tablet closed
                private _oldMarkers = [_logic,"marker"] call MAINCLASS;
                if (!isNil "_oldMarkers" && {_oldMarkers isEqualType []}) then { { deleteMarkerLocal _x } forEach _oldMarkers };
                _markers = [];

                // set the side color
                switch(_selectedSide) do {
                    case "EAST":{
                        _color = "ColorOPFOR";
                        _typePrefix = "o";
                    };
                    case "WEST":{
                        _color = "ColorBLUFOR";
                        _typePrefix = "b";
                    };
                    case "CIV":{
                        _color = "ColorYellow";
                        _typePrefix = "n";
                    };
                    case "GUER":{
                        _color = "ColorIndependent";
                        _typePrefix = "n";
                    };
                    default {
                        _color = "ColorYellow";
                    };
                };

                private _categories = [
                    [_infantry,"Infantry","%1_inf"],
                    [_motorised,"Motorised","%1_motor_inf"],
                    [_mechanized,"Mechanized","%1_mech_inf"],
                    [_armor,"Armor","%1_armor"],
                    [_air,"Air","%1_air"],
                    [_sea,"Naval","%1_naval"],
                    [_artillery,"Artillery","%1_art"],
                    [_AAA,"Anti-Air","%1_antiair"]
                ];

                private _unlockedCount = 0;
                private _lockedCount = 0;
                {
                    {
                        private _locked = if (count _x > 2) then {_x select 2} else {false};
                        if (_locked) then {_lockedCount = _lockedCount + 1} else {_unlockedCount = _unlockedCount + 1};
                    } forEach (_x select 0);
                } forEach _categories;

                // Render unlocked commander groups first and locked player-owned
                // groups in their own persistent battlegroup section, listed
                // first so the player's assigned formations are immediately visible.
                {
                    _x params ["_sectionLocked","_sectionTitle","_sectionCount"];

                    if (_sectionCount > 0) then {
                        private _headerIndex = _editList lbAdd _sectionTitle;
                        _editList lbSetColor [_headerIndex, if (_sectionLocked) then {[1,0.65,0.15,1]} else {[0.75,0.85,0.75,1]}];
                        _options pushBack _sectionTitle;
                        _values pushBack [];

                        {
                            _x params ["_categoryGroups","_categoryLabel","_markerTemplate"];

                            {
                                private _locked = if (count _x > 2) then {_x select 2} else {false};

                                if (_locked == _sectionLocked) then {
                                    _profileID = _x select 0;
                                    _position = _x select 1;
                                    _label = _profileID splitString "_";
                                    _label = _label select ((count _label) - 1);

                                    _option = format ["  %1 Group %2",_categoryLabel,_label];
                                    _options pushBack _option;
                                    _values pushBack _x;
                                    _editList lbAdd _option;

                                    _profileMarker = format[_markerTemplate,_typePrefix];
                                    deleteMarkerLocal format[MTEMPLATE,_profileID];
                                    _m = createMarkerLocal [format[MTEMPLATE,_profileID],_position];
                                    _m setMarkerShapeLocal "ICON";
                                    _m setMarkerSizeLocal [0.5,0.5];
                                    _m setMarkerTypeLocal _profileMarker;
                                    _m setMarkerColorLocal (if (_sectionLocked) then {"ColorOrange"} else {_color});
                                    // a group without a known position stays in the list but gets no pin in the map corner
                                    _m setMarkerAlphaLocal (if ((_position select [0,2]) isEqualTo [0,0]) then {0} else {_alpha});
                                    _m setMarkerTextLocal format["%1%2",if (_sectionLocked) then {"P"} else {"e"},_label];
                                    // the map layer draws it as its side's NATO frame when ALiVE's pins are on, grouped with others close by (ALiVE_fnc_mapPins)
                                    if ((_position select [0,2]) isNotEqualTo [0,0]) then {
                                        ["adopt", [_m, markerText _m, 45, "auto", {}, [], "auto"]] call ALiVE_fnc_mapPins;
                                    };
                                    _markers pushback _m;
                                };
                            } forEach _categoryGroups;
                        } forEach _categories;
                    };
                } forEach [
                    [true,"PLAYER BATTLEGROUP (LOCKED)",_lockedCount],
                    [false,"AI COMMANDER GROUPS",_unlockedCount]
                ];


                // store the marker state for clearing later

                [_logic,"marker",_markers] call MAINCLASS;

                // store the current values and options to state

                [_commandState,"opsGroupsOptions",_options] call ALIVE_fnc_hashSet;
                [_commandState,"opsGroupsValues",_values] call ALIVE_fnc_hashSet;

                // set the event handler for the list selection event

                _editList ctrlSetEventHandler ["LBSelChanged", "['OPS_GROUP_LIST_SELECT',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];
                _editList ctrlSetEventHandler ["LBDblClick", "['OPS_EDIT_WAYPOINTS',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];
                _editList ctrlSetTooltip localize "STR_ALIVE_SCOM_UI_GROUP_LIST_TIP";

                private _returnProfileID = [_commandState,"opsGroupsReturnProfileID",""] call ALiVE_fnc_hashGet;
                private _returnGroupIndex = if (_returnProfileID != "") then {
                    _values findIf {count _x >= 2 && {(_x select 0) == _returnProfileID}}
                } else {
                    -1
                };
                private _groupIndexToSelect = if (_returnGroupIndex >= 0) then {
                    _returnGroupIndex
                } else {
                    _values findIf {count _x >= 2}
                };

                [_commandState,"opsGroupsReturnProfileID",""] call ALiVE_fnc_hashSet;
                [_logic,"commandState",_commandState] call MAINCLASS;

                if (_groupIndexToSelect >= 0) then {_editList lbSetCurSel _groupIndexToSelect};

                // set the event handler for the map selection event

                _editMap = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditMap);

                _editMap ctrlSetEventHandler ["MouseButtonDown", "['OP_EDIT_MAP_CLICK',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];
                _editMap ctrlSetEventHandler ["MouseButtonDblClick", "['OP_EDIT_MAP_DOUBLE_CLICK',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

                // hide the loading status text

                [_logic,"setOpsStatus", ""] call MAINCLASS;

            } else {

                [_logic,"setOpsStatus", "No OPCOM instances found"] call MAINCLASS;

            };

            // objectives entry point - offered whether or not this commander
            // has free groups, gated by the mission-maker toggle

            if ([_logic,"scomOpsAllowPlayerObjectives"] call MAINCLASS) then {
                private _buttonR3 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR3);
                _buttonR3 ctrlShow true;
                _buttonR3 ctrlSetText localize "STR_ALIVE_SCOM_UI_VIEW_OBJECTIVES";
                _buttonR3 ctrlSetEventHandler ["MouseButtonClick", "['OPS_VIEW_OBJECTIVES',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];
            };

        };

    };

    case "cmdButtonHome": {

        // BR2 back where the dialog puts it, after the first Intel page moved it for the Commander button

        private _b = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR2);
        private _home = _b getVariable ["SCOM_defaultPosition",[]];
        if (_home isNotEqualTo []) then { _b ctrlSetPosition _home; _b ctrlCommit 0 };

    };

    case "cmdListWidth": {

        // the Commander's Picture layout. "COMMANDER": list and map a little shorter, the detail and status lines under
        // them across the full width (their own places sit behind the tab and Refresh buttons). "WIDE" (Radio, Air): the
        // list takes the map's width as well. false: every control back where the dialog puts it

        private _d = findDisplay SCOMTablet_CTRL_MainDisplay;
        if (isNull _d) exitWith {};
        private _ctrls = [SCOMTablet_CTRL_EditList, SCOMTablet_CTRL_EditMap, SCOMTablet_CTRL_IntelTypeTitle, SCOMTablet_CTRL_IntelStatus] apply {
            private _c = _d displayCtrl _x;
            private _home = _c getVariable ["SCOM_defaultPosition",[]];
            if (_home isEqualTo []) then { _home = ctrlPosition _c; _c setVariable ["SCOM_defaultPosition",_home] };
            [_c, _home]
        };
        _ctrls params ["_list","_map","_detail","_status"];
        if (_args isEqualTo false) then {
            { (_x select 0) ctrlSetPosition (_x select 1); (_x select 0) ctrlCommit 0 } forEach _ctrls;
        } else {
            (_list select 1) params ["_lx","_ly","_lw","_lh"];
            (_map select 1) params ["_mx","_my","_mw","_mh"];
            private _lineH = (_detail select 1) select 3;
            private _short = _lh - 3.4 * _lineH;
            private _fullW = (_mx + _mw) - _lx;
            if (_args == "WIDE") then {
                (_list select 0) ctrlSetPosition [_lx, _ly, _fullW, _short];
            } else {
                (_list select 0) ctrlSetPosition [_lx, _ly, _lw, _short];
                (_map select 0) ctrlSetPosition [_mx, _my, _mw, _short];
            };
            (_detail select 0) ctrlSetPosition [_lx, _ly + _short + 0.2 * _lineH, _fullW, _lineH];
            (_status select 0) ctrlSetPosition [_lx, _ly + _short + 1.3 * _lineH, _fullW, 2 * _lineH];
            { (_x select 0) ctrlCommit 0 } forEach _ctrls;
        };

    };

    case "lbAddWrapped": {

        // one entry in a tablet list, over as many rows as it needs: list rows never wrap, so a long line (the Commander's
        // radio log, the Air lines, the Intel Log) was cut off at the list's edge. Continuation rows are indented; every
        // row carries the entry's number as its value and the whole line as its tooltip, so a click on any row is the
        // same entry. The width is measured on the list as it is now, so it follows the interface size.
        // Returns the entry's first row.

        _args params ["_list", ["_text", ""], ["_tip", ""], ["_value", -1], ["_colour", []]];
        private _avail = ((ctrlPosition _list) select 2) - 0.03;
        private _h = ctrlFontHeight _list;
        private _indent = "    ";
        private _rows = [];
        private _line = "";
        {
            private _try = if (_line == "") then { [_x, _indent + _x] select (count _rows > 0) } else { _line + " " + _x };
            if (_line != "" && {(_try getTextWidth ["PuristaMedium", _h]) > _avail}) then {
                _rows pushBack _line;
                _line = _indent + _x;
            } else {
                _line = _try;
            };
        } forEach (_text splitString " ");
        _rows pushBack _line;
        _result = -1;
        {
            private _i = _list lbAdd _x;
            if (_result < 0) then { _result = _i };
            _list lbSetValue [_i, _value];
            if (_tip != "") then { _list lbSetTooltip [_i, _tip] };
            if (_colour isNotEqualTo []) then { _list lbSetSelectColor [_i, _colour] };
        } forEach _rows;

    };

    case "cmdText": {

        // the Commander's Picture detail (12023) or status (12025) line in white: the dialog's grey is hard to read there

        _args params ["_idc", ["_text", ""]];
        private _esc = ((_text regexReplace ["&", "&amp;"]) regexReplace ["<", "&lt;"]) regexReplace [">", "&gt;"];
        private _c = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,_idc);
        _c ctrlShow true;
        _c ctrlSetStructuredText parseText format ["<t color='#FFFFFF'>%1</t>", _esc];

    };

    case "cmdOrderButtons": {

        // Go now (BR1) and Look again (BR3) for a picked Commander row: only with the C2ISTAR setting at Read and orders,
        // only while the commander is still finding out there, and Look again only twice. Strike (BR2, in Refresh's place
        // while it shows) while it is finding out or going in and vehicles have been seen there. [] hides them

        private _row = _args;
        private _commandState = [_logic,"commandState"] call MAINCLASS;
        private _orders = ([_commandState,"cmdMode","READ"] call ALIVE_fnc_hashGet) == "ORDERS";
        private _looking = _row isNotEqualTo [] && {(_row select 5) == "looking"};
        private _go = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR1);
        private _look = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR3);
        // with no objective picked, BR1 is Start the war while the commanders hold until Go, for whoever may give it
        private _cmdTabOn = _row isEqualTo [] && {([_commandState,"cmdMode","READ"] call ALIVE_fnc_hashGet) != "OFF"}
            && {([_commandState,"cmdTab","COMMANDER"] call ALIVE_fnc_hashGet) == "COMMANDER"};
        private _warGo = _cmdTabOn && {missionNamespace getVariable ["ALiVE_OPCOM_held", false]} && {!isMultiplayer || {isServer} || {(call BIS_fnc_admin) > 0}};
        // and, with the Commander seat on, the Command page
        private _seatGo = _cmdTabOn && {!_warGo} && {(missionNamespace getVariable ["ALiVE_c2istar_commanderSeat", "OFF"]) == "SIDE"};
        _go ctrlShow ((_orders && _looking) || _warGo || _seatGo);
        _go ctrlEnable true;
        _look ctrlShow ((_orders && _looking && {(_row param [23, 0]) < 2}) || _cmdTabOn);
        _look ctrlEnable true;
        private _strike = _orders && {_row isNotEqualTo []} && {(_row select 5) in ["looking","going in"]} && {(_row select 15) > 0};
        private _b2 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR2);
        _b2 ctrlEnable true;
        if (_strike) then {
            _b2 ctrlSetText localize "STR_ALIVE_SCOM_CMD_STRIKE";
            _b2 ctrlSetTooltip format [localize "STR_ALIVE_SCOM_CMD_STRIKE_COMMENT", _row select 1];
            _b2 ctrlSetEventHandler ["MouseButtonClick", "['INTEL_CMD_ORDER',['STRIKE']] call ALIVE_fnc_SCOMTabletOnAction"];
        } else {
            _b2 ctrlSetText localize "STR_ALIVE_SCOM_UI_REFRESH";
            _b2 ctrlSetTooltip "";
            _b2 ctrlSetEventHandler ["MouseButtonClick", format ["['INTEL_CMD_TAB',['%1']] call ALIVE_fnc_SCOMTabletOnAction", [_commandState,"cmdTab","COMMANDER"] call ALIVE_fnc_hashGet]];
            // with nothing picked it opens the commander's objectives instead (the picture refreshes itself every 30 s)
            if (_cmdTabOn && {count ([_commandState,"cmdObjOpcom",[]] call ALIVE_fnc_hashGet) >= 3}) then {
                _b2 ctrlSetText localize "STR_ALIVE_SCOM_CMD_OBJECTIVES";
                _b2 ctrlSetTooltip localize "STR_ALIVE_SCOM_CMD_OBJECTIVES_COMMENT";
                _b2 ctrlSetEventHandler ["MouseButtonClick", "['INTEL_CMD_TAB',['OBJECTIVES']] call ALIVE_fnc_SCOMTabletOnAction"];
            };
        };
        if (_orders && _looking) then {
            _go ctrlSetText localize "STR_ALIVE_SCOM_CMD_GO";
            _go ctrlSetTooltip format [localize "STR_ALIVE_SCOM_CMD_GO_COMMENT", _row select 1];
            _go ctrlSetEventHandler ["MouseButtonClick", "['INTEL_CMD_ORDER',['GO']] call ALIVE_fnc_SCOMTabletOnAction"];
            _look ctrlSetText localize "STR_ALIVE_SCOM_CMD_LOOK";
            _look ctrlSetTooltip format [localize "STR_ALIVE_SCOM_CMD_LOOK_COMMENT", _row select 1, _row param [23, 0]];
            _look ctrlSetEventHandler ["MouseButtonClick", "['INTEL_CMD_ORDER',['LOOK']] call ALIVE_fnc_SCOMTabletOnAction"];
        } else {
            _go ctrlSetTooltip "";
            _look ctrlSetTooltip "";
        };
        // with no objective picked, BR3 opens the commander's settings
        if (_cmdTabOn) then {
            _look ctrlSetText localize "STR_ALIVE_SCOM_SET_BUTTON";
            _look ctrlSetTooltip localize "STR_ALIVE_SCOM_SET_BUTTON_COMMENT";
            _look ctrlSetEventHandler ["MouseButtonClick", "['INTEL_CMD_TAB',['SETTINGS']] call ALIVE_fnc_SCOMTabletOnAction"];
        };
        if (_seatGo) then {
            _go ctrlSetText localize "STR_ALIVE_SCOM_SEAT_BUTTON";
            _go ctrlSetTooltip localize "STR_ALIVE_SCOM_SEAT_BUTTON_COMMENT";
            _go ctrlSetEventHandler ["MouseButtonClick", "['INTEL_CMD_TAB',['SEAT']] call ALIVE_fnc_SCOMTabletOnAction"];
        };
        if (_warGo) then {
            _go ctrlSetText localize "STR_ALIVE_SCOM_CMD_WARGO";
            _go ctrlSetTooltip localize "STR_ALIVE_SCOM_CMD_WARGO_COMMENT";
            _go ctrlSetEventHandler ["MouseButtonClick", "['INTEL_CMD_WARGO',[]] call ALIVE_fnc_SCOMTabletOnAction"];
        };

    };

    case "cmdOrderAck": {

        // the server's answer to Go now or Look again: shown in the status line, then the picture is asked for again

        _args params ["_uid", ["_text",""]];
        private _commandState = [_logic,"commandState"] call MAINCLASS;
        if (([_commandState,"intelViewMode",""] call ALIVE_fnc_hashGet) != "COMMANDER") exitwith {};
        if (([_commandState,"cmdTab","COMMANDER"] call ALIVE_fnc_hashGet) == "AIR") exitwith {
            [_commandState,"cmdAirAck",[_text, diag_tickTime]] call ALIVE_fnc_hashSet;
            [_logic,"commandState",_commandState] call MAINCLASS;
            [_logic,"cmdText",[SCOMTablet_CTRL_IntelStatus, _text]] call MAINCLASS;
            ["INTEL_AIR_MINE", [getPlayerUID player]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer", 2];
        };
        if (([_commandState,"cmdTab","COMMANDER"] call ALIVE_fnc_hashGet) == "SEAT") exitwith {
            [_commandState,"cmdSeatAck",[_text, diag_tickTime]] call ALIVE_fnc_hashSet;
            [_logic,"commandState",_commandState] call MAINCLASS;
            [_logic,"cmdText",[SCOMTablet_CTRL_IntelStatus, _text]] call MAINCLASS;
            ["CMD_SEAT_STATUS", [getPlayerUID player]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer", 2];
        };
        if (([_commandState,"cmdTab","COMMANDER"] call ALIVE_fnc_hashGet) == "SETTINGS") exitwith {
            [_commandState,"cmdSetAck",[_text, diag_tickTime]] call ALIVE_fnc_hashSet;
            [_logic,"commandState",_commandState] call MAINCLASS;
            [_logic,"cmdText",[SCOMTablet_CTRL_IntelStatus, _text]] call MAINCLASS;
            ["INTEL_GET_SETTINGS", [getPlayerUID player]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer", 2];
        };
        if (([_commandState,"cmdTab","COMMANDER"] call ALIVE_fnc_hashGet) != "COMMANDER") exitwith {};
        [_commandState,"cmdAck",[_text, [_commandState,"cmdSelected",""] call ALIVE_fnc_hashGet, diag_tickTime]] call ALIVE_fnc_hashSet;
        [_logic,"commandState",_commandState] call MAINCLASS;
        [_logic,"cmdText",[SCOMTablet_CTRL_IntelStatus, _text]] call MAINCLASS;
        ["INTEL_GET_PICTURE", [getPlayerUID player]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer", 2];

    };

    case "enableCommanderSeat": {

        // the Commander seat page: [uid, [seat on, side text, holder's name or "", you hold it, you may take it, you may
        // give orders, why not, offered to you by, deputies on, the deputies, you are a deputy]]. Rows say who holds
        // command and whether you can give orders; the holder also gets a row per player of the side to hand command
        // to and, with Deputies on, one to name or remove them as a deputy

        if (_args isEqualType []) then {

            private _commandState = [_logic,"commandState"] call MAINCLASS;
            if (([_commandState,"intelViewMode",""] call ALIVE_fnc_hashGet) != "COMMANDER") exitwith {};
            if (([_commandState,"cmdTab","COMMANDER"] call ALIVE_fnc_hashGet) != "SEAT") exitwith {};

            _args params ["_uid", ["_seat",[]]];
            _seat params [["_on",false], ["_side",""], ["_holder",""], ["_mine",false], ["_mayTake",false], ["_mayOrder",false], ["_why",""], ["_offeredBy",""], ["_depOn",false], ["_deps",[]], ["_isDep",false]];
            // the holder gets [uid, name] pairs, everyone else the names
            private _depIDs = if (_mine) then { _deps apply { _x param [0, ""] } } else { [] };
            [_commandState,"cmdSeatInfo",[_on,_side,_holder,_mine,_mayTake,_offeredBy,_depOn,_depIDs]] call ALIVE_fnc_hashSet;

            // rows: [key, text]
            private _rows = [];
            _rows pushBack ["HOLDER", switch (true) do {
                case (!_on): { localize "STR_ALIVE_SCOM_SEAT_OFF" };
                case (_mine): { localize "STR_ALIVE_SCOM_SEAT_YOURS" };
                case (_holder == ""): { localize "STR_ALIVE_SCOM_SEAT_EMPTY" };
                default { format [localize "STR_ALIVE_SCOM_SEAT_HELD", _holder] };
            }];
            if (_on) then {
                _rows pushBack ["ORDERS", if (_mayOrder) then { localize "STR_ALIVE_SCOM_SEAT_MAY_ORDER" } else { _why }];
                if (!_mine && {!_mayTake} && {_offeredBy == ""}) then { _rows pushBack ["TAKE", localize "STR_ALIVE_SCOM_SEAT_MAY_NOT_TAKE"] };
            };
            if (_offeredBy != "") then { _rows pushBack ["OFFER", format [localize "STR_ALIVE_SCOM_SEAT_OFFERED", _offeredBy]] };
            if (_isDep) then { _rows pushBack ["DEPUTYME", localize "STR_ALIVE_SCOM_SEAT_YOU_DEPUTY"] };
            if (_depOn && {!_mine} && {_deps isNotEqualTo []}) then {
                _rows pushBack ["DEPUTIES", format [localize "STR_ALIVE_SCOM_SEAT_DEPUTIES", _deps joinString ", "]];
            };
            if (_mine) then {
                private _others = allPlayers select { isPlayer _x && {_x != player} && {side group _x == side group player} };
                {
                    _rows pushBack ["PLAYER|" + getPlayerUID _x, format [localize "STR_ALIVE_SCOM_SEAT_HAND_ROW", name _x]];
                } forEach _others;
                if (_depOn) then {
                    {
                        private _id = getPlayerUID _x;
                        _rows pushBack ["DEPUTY|" + _id, format [localize (["STR_ALIVE_SCOM_SEAT_DEPUTY_ROW_ADD", "STR_ALIVE_SCOM_SEAT_DEPUTY_ROW_DROP"] select (_id in _depIDs)), name _x]];
                    } forEach _others;
                    // a deputy who is away keeps the place, and can still be removed
                    {
                        _x params [["_id",""], ["_name",""]];
                        if ((_others findIf { getPlayerUID _x == _id }) < 0) then {
                            _rows pushBack ["DEPUTY|" + _id, format [localize "STR_ALIVE_SCOM_SEAT_DEPUTY_ROW_DROP", _name]];
                        };
                    } forEach _deps;
                };
            };

            private _editList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditList);
            lbClear _editList;
            {
                private _i = _editList lbAdd (_x select 1);
                _editList lbSetTooltip [_i, _x select 1];
                _editList lbSetSelectColor [_i, [1,1,1,1]];
            } forEach _rows;
            [_commandState,"cmdSeatRows",_rows] call ALIVE_fnc_hashSet;
            [_commandState,"cmdSeatPick",""] call ALIVE_fnc_hashSet;
            [_commandState,"cmdSeatPickKind",""] call ALIVE_fnc_hashSet;
            [_logic,"commandState",_commandState] call MAINCLASS;

            [_logic,"cmdSeatButtons"] call MAINCLASS;

            ([_commandState,"cmdSeatAck",["",-1]] call ALIVE_fnc_hashGet) params ["_ack","_ackAt"];
            [_logic,"cmdText",[SCOMTablet_CTRL_IntelStatus, switch (true) do {
                case (_ack != "" && {diag_tickTime - _ackAt < 20}): { _ack };
                case (_offeredBy != ""): { localize "STR_ALIVE_SCOM_SEAT_ANSWER_HINT" };
                case (_mine): { localize "STR_ALIVE_SCOM_SEAT_HAND_HINT" };
                default { "" };
            }]] call MAINCLASS;

        };

    };

    case "cmdSeatButtons": {

        // the Commander seat page's buttons. BR1: Accept an offer, Stand down, Take command, or (an admin) Relieve the
        // commander. BR3: Decline an offer, Hand over once a player is picked, or Name deputy / Remove deputy once a
        // deputy row is picked

        private _commandState = [_logic,"commandState"] call MAINCLASS;
        ([_commandState,"cmdSeatInfo",[]] call ALIVE_fnc_hashGet) params [["_on",false], ["_side",""], ["_holder",""], ["_mine",false], ["_mayTake",false], ["_offeredBy",""], ["_depOn",false], ["_depIDs",[]]];
        private _pick = [_commandState,"cmdSeatPick",""] call ALIVE_fnc_hashGet;
        private _pickKind = [_commandState,"cmdSeatPickKind",""] call ALIVE_fnc_hashGet;
        private _admin = !isMultiplayer || {isServer} || {(call BIS_fnc_admin) > 0};
        private _b1 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR1);
        private _b3 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR3);
        private _one = switch (true) do {
            case (!_on): { [] };
            case (_offeredBy != ""): { ["STR_ALIVE_SCOM_SEAT_ACCEPT", "ACCEPT"] };
            case (_mine): { ["STR_ALIVE_SCOM_SEAT_STAND_DOWN", "RELEASE"] };
            case (_mayTake && {_holder == "" || _admin}): { ["STR_ALIVE_SCOM_SEAT_TAKE", "TAKE"] };
            case (_admin && {_holder != ""}): { ["STR_ALIVE_SCOM_SEAT_RELIEVE", "RELIEVE"] };
            default { [] };
        };
        private _three = switch (true) do {
            case (!_on): { [] };
            case (_offeredBy != ""): { ["STR_ALIVE_SCOM_SEAT_DECLINE", "DECLINE"] };
            case (_mine && {_pick != ""} && {_pickKind == "DEPUTY"}): {
                [["STR_ALIVE_SCOM_SEAT_DEPUTY_ADD", "DEPUTY_ADD"], ["STR_ALIVE_SCOM_SEAT_DEPUTY_DROP", "DEPUTY_DROP"]] select (_pick in _depIDs)
            };
            case (_mine && {_pick != ""}): { ["STR_ALIVE_SCOM_SEAT_HAND_OVER", "OFFER"] };
            default { [] };
        };
        {
            _x params ["_b", "_what"];
            _b ctrlEnable true;
            if (_what isEqualTo []) then { _b ctrlShow false } else {
                _b ctrlShow true;
                _b ctrlSetText localize (_what select 0);
                _b ctrlSetTooltip localize ((_what select 0) + "_COMMENT");
                _b ctrlSetEventHandler ["MouseButtonClick", format ["['INTEL_SEAT_ACTION',['%1']] call ALIVE_fnc_SCOMTabletOnAction", _what select 1]];
            };
        } forEach [[_b1, _one], [_b3, _three]];

    };

    case "enableCommanderSettings": {

        // the commander's settings reply: [uid, stance changes allowed, [[commander ID, faction, stance, paused,
        // holding until Go, changing stance, finds out first, Intel Wait minutes, sure enough percent, may change,
        // seconds to next wave, may change stance, why read-only], ...]]

        if (_args isEqualType []) then {

            private _commandState = [_logic,"commandState"] call MAINCLASS;
            if (([_commandState,"intelViewMode",""] call ALIVE_fnc_hashGet) != "COMMANDER") exitwith {};
            if (([_commandState,"cmdTab","COMMANDER"] call ALIVE_fnc_hashGet) != "SETTINGS") exitwith {};

            _args params ["_uid", ["_stanceOK",false], ["_cmds",[]]];
            private _names = createHashMapFromArray [["invasion",localize "STR_ALIVE_SCOM_SET_INVASION"],["occupation",localize "STR_ALIVE_SCOM_SET_OCCUPATION"],
                ["asymmetric",localize "STR_ALIVE_SCOM_SET_ASYMMETRIC"],["dugin",localize "STR_ALIVE_SCOM_SET_DUGIN"],
                ["assault",localize "STR_ALIVE_SCOM_SET_ASSAULT"],["frontline",localize "STR_ALIVE_SCOM_SET_FRONTLINE"]];

            // rows: [key, kind, commander ID, label, [stance, paused, held, changing, may change, stance changes allowed,
            // may change stance, why read-only, value]]
            private _rows = [];
            private _any = false;
            private _whyAll = "";
            {
                _x params ["_id","_faction","_stance","_paused","_held","_changing","_intel","_waitMin","_surePct","_may",["_waveLeft",-1],["_mayStance",false],["_why",""],["_neverStarted",false]];
                // the server takes no orders for a commander that never started, so none are offered
                if (_neverStarted) then { _may = false; _mayStance = false; _why = "NOTSTARTED" };
                _mayStance = _may || _mayStance;
                _any = _any || _mayStance;
                if (_whyAll in ["", "NOTSTARTED"]) then { _whyAll = _why };
                private _fname = getText (configFile >> "CfgFactionClasses" >> _faction >> "displayName");
                if (_fname == "") then { _fname = _faction };
                private _info = [_stance, _paused, _held, _changing, _may, _stanceOK, _mayStance, _why];
                private _state = localize (switch (true) do {
                    case (_neverStarted): { "STR_ALIVE_SCOM_SET_NOTSTARTED" };
                    case (_changing): { "STR_ALIVE_SCOM_SET_CHANGING" };
                    case (_held): { "STR_ALIVE_SCOM_SET_HELD" };
                    case (_paused): { "STR_ALIVE_SCOM_SET_PAUSED" };
                    default { "STR_ALIVE_SCOM_SET_RUNNING" };
                });
                _rows pushBack [_id + "|STATE", "STATE", _id, format [localize "STR_ALIVE_SCOM_SET_STATE_ROW", _fname, _state], _info + [0]];
                {
                    _rows pushBack [_id + "|" + _x, "STANCE", _id,
                        format [localize (["STR_ALIVE_SCOM_SET_STANCE_ROW", "STR_ALIVE_SCOM_SET_STANCE_NOW"] select (_x == _stance)), _names getOrDefault [_x, _x]], _info + [_x]];
                } forEach ["invasion","occupation","asymmetric","dugin","assault","frontline"];
                if (_stance == "assault" && {_waveLeft >= 0}) then {
                    _rows pushBack [_id + "|WAVE", "WAVE", _id, format [localize "STR_ALIVE_SCOM_SET_WAVE_ROW", ceil (_waveLeft / 60)], _info + [true]];
                };
                if (_intel) then {
                    _rows pushBack [_id + "|WAIT", "WAIT", _id, format [localize "STR_ALIVE_SCOM_SET_WAIT_ROW", _waitMin], _info + [_waitMin]];
                    _rows pushBack [_id + "|SURE", "SURE", _id, format [localize "STR_ALIVE_SCOM_SET_SURE_ROW", _surePct, "%"], _info + [_surePct]];
                };
            } forEach _cmds;

            private _editList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditList);
            lbClear _editList;
            {
                private _i = _editList lbAdd (_x select 3);
                _editList lbSetSelectColor [_i, [1,1,1,1]];
            } forEach _rows;
            [_commandState,"cmdSetRows",_rows] call ALIVE_fnc_hashSet;
            [_logic,"commandState",_commandState] call MAINCLASS;

            ([_commandState,"cmdSetAck",["",-1]] call ALIVE_fnc_hashGet) params ["_ack","_ackAt"];
            private _status = switch (true) do {
                case (_rows isEqualTo []): { localize "STR_ALIVE_SCOM_SET_NONE" };
                case (_ack != "" && {diag_tickTime - _ackAt < 20}): { _ack };
                // the read-only note names the C2ISTAR setting that stops the change
                case (!_any): { localize (switch (_whyAll) do {
                    case "PICTURE": { "STR_ALIVE_SCOM_SET_READONLY_PICTURE" };
                    case "OPS": { "STR_ALIVE_SCOM_SET_READONLY_OPS" };
                    case "CONTROLS": { "STR_ALIVE_SCOM_SET_READONLY_CONTROLS" };
                    case "NOTSTARTED": { "STR_ALIVE_SCOM_SET_NOTSTARTED_NOTE" };
                    case "SEAT": { "STR_ALIVE_SCOM_SET_READONLY_SEAT" };
                    default { "STR_ALIVE_SCOM_SET_READONLY" };
                }) };
                default { localize "STR_ALIVE_SCOM_SET_PICK" };
            };
            [_logic,"cmdText",[SCOMTablet_CTRL_IntelStatus, _status]] call MAINCLASS;

            // the picked row stays picked across a refresh
            private _sel = [_commandState,"cmdSetSel",""] call ALIVE_fnc_hashGet;
            private _idx = _rows findIf { (_x select 0) == _sel };
            [_logic,"cmdSetButtons",[]] call MAINCLASS;
            if (_idx >= 0) then { _editList lbSetCurSel _idx };

        };

    };

    case "enableAirMine": {

        // the player's own air requests: [uid, [[request ID, type, state, grid, asked at], ...]]. The Air tab is rebuilt
        // with them first and the radio's air lines after

        if (_args isEqualType []) then {

            private _commandState = [_logic,"commandState"] call MAINCLASS;
            if (([_commandState,"intelViewMode",""] call ALIVE_fnc_hashGet) != "COMMANDER") exitwith {};
            if (([_commandState,"cmdTab","COMMANDER"] call ALIVE_fnc_hashGet) != "AIR") exitwith {};
            _args params ["_uid", ["_mine",[]]];

            private _states = createHashMapFromArray [["planning",localize "STR_ALIVE_SCOM_AIR_PLANNING"],["queued",localize "STR_ALIVE_SCOM_AIR_QUEUED"],
                ["complete",localize "STR_ALIVE_SCOM_AIR_OVER"],["denied",localize "STR_ALIVE_SCOM_AIR_REFUSED"],
                ["assigned",localize "STR_ALIVE_SCOM_AIR_ASSIGNED"],["returning",localize "STR_ALIVE_SCOM_AIR_RETURNING"]];
            private _editList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditList);
            lbClear _editList;
            // rows the list holds, in order: [request ID or "", type, state, grid]
            // a long entry takes several rows (lbAddWrapped): each row's value is its entry in _rows, _first its first row
            private _rows = [];
            private _first = [];
            if (_mine isNotEqualTo []) then {
                _first pushBack ([_logic,"lbAddWrapped",[_editList, localize "STR_ALIVE_SCOM_AIR_MINE", "", count _rows]] call MAINCLASS);
                _rows pushBack ["", "", "complete", ""];
                {
                    _x params ["_id","_type","_state","_grid","_at"];
                    private _text = format [localize "STR_ALIVE_SCOM_AIR_ROW", _type, _grid, _states getOrDefault [_state, localize "STR_ALIVE_SCOM_AIR_FLYING"]];
                    _first pushBack ([_logic,"lbAddWrapped",[_editList, _text, _text, count _rows, [1,1,1,1]]] call MAINCLASS);
                    _rows pushBack [_id, _type, _state, _grid];
                } forEach _mine;
            };
            {
                private _plain = ((((_x regexReplace ["<[^>]*>", ""]) regexReplace ["&lt;", "<"]) regexReplace ["&gt;", ">"]) regexReplace ["&amp;", "&"]);
                _first pushBack ([_logic,"lbAddWrapped",[_editList, _plain, _plain, count _rows, [1,1,1,1]]] call MAINCLASS);
                _rows pushBack ["", "", "complete", ""];
            } foreach (missionNamespace getVariable ["ALiVE_c2istar_airLines", []]);
            [_commandState,"cmdAirRows",_rows] call ALIVE_fnc_hashSet;
            [_logic,"commandState",_commandState] call MAINCLASS;

            ([_commandState,"cmdAirAck",["",-1]] call ALIVE_fnc_hashGet) params ["_ack","_ackAt"];
            if (_ack != "" && {diag_tickTime - _ackAt < 20}) then { [_logic,"cmdText",[SCOMTablet_CTRL_IntelStatus, _ack]] call MAINCLASS };
            (SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR1)) ctrlShow false;
            private _sel = [_commandState,"cmdAirSel",""] call ALIVE_fnc_hashGet;
            private _idx = if (_sel == "") then { -1 } else { _rows findIf { (_x select 0) == _sel } };
            if (_idx >= 0) then { _editList lbSetCurSel (_first select _idx) };

        };

    };

    case "cmdSetButtons": {

        // the settings list's buttons for a picked row ([] hides them): Pause or Resume, Set stance, or up and down for
        // Intel Wait and Sure enough. Only for a player the server says may change them

        private _row = _args;
        private _b1 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR1);
        private _b3 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR3);
        _b1 ctrlShow false;
        _b3 ctrlShow false;
        _b1 ctrlEnable true;
        _b3 ctrlEnable true;
        if (_row isEqualTo []) exitWith {};
        _row params ["_key","_kind","_id","_label","_info"];
        _info params ["_stance","_paused","_held","_changing","_may","_stanceOK","_mayStance","_why","_value"];
        private _set = { params ["_b","_text","_tip","_kind","_value"];
            _b ctrlSetText _text; _b ctrlSetTooltip _tip; _b ctrlShow true;
            _b ctrlSetEventHandler ["MouseButtonClick", format ["['INTEL_CMD_CONTROL',[%1,%2]] call ALIVE_fnc_SCOMTabletOnAction", str _kind, str _value]] };
        private _note = "";
        switch (true) do {
            // a stance row may still change on the C2ISTAR menu's rule when the rest are read-only; the note names
            // the C2ISTAR setting that stops the change
            case (!_may && {!(_kind == "STANCE" && {_mayStance})}): { _note = localize (switch (_why) do {
                case "PICTURE": { "STR_ALIVE_SCOM_SET_READONLY_PICTURE" };
                case "OPS": { "STR_ALIVE_SCOM_SET_READONLY_OPS" };
                case "CONTROLS": { "STR_ALIVE_SCOM_SET_READONLY_CONTROLS" };
                case "NOTSTARTED": { "STR_ALIVE_SCOM_SET_NOTSTARTED_NOTE" };
                default { "STR_ALIVE_SCOM_SET_READONLY" };
            }) };
            case (_changing): { _note = localize "STR_ALIVE_SCOM_SET_CHANGING_NOTE" };
            case (_kind == "STATE"): {
                if (_held) then { _note = localize "STR_ALIVE_SCOM_SET_HELD_NOTE" } else {
                    if (_paused) then {
                        [_b1, localize "STR_ALIVE_SCOM_SET_RESUME", localize "STR_ALIVE_SCOM_SET_RESUME_COMMENT", "PAUSE", false] call _set;
                    } else {
                        [_b1, localize "STR_ALIVE_SCOM_SET_PAUSE", localize "STR_ALIVE_SCOM_SET_PAUSE_COMMENT", "PAUSE", true] call _set;
                    };
                };
            };
            case (_kind == "STANCE"): {
                switch (true) do {
                    case (!_stanceOK): { _note = localize "STR_ALIVE_SCOM_SET_NO_STANCE" };
                    case (_value == _stance): {};
                    default { [_b1, localize "STR_ALIVE_SCOM_SET_STANCE", format [localize "STR_ALIVE_SCOM_SET_STANCE_COMMENT", localize ("STR_ALIVE_SCOM_SET_" + toUpper _value)], "STANCE", _value] call _set };
                };
            };
            case (_kind == "WAIT"): {
                [_b1, localize "STR_ALIVE_SCOM_SET_WAIT_UP", localize "STR_ALIVE_SCOM_SET_WAIT_COMMENT", "WAIT", 5] call _set;
                [_b3, localize "STR_ALIVE_SCOM_SET_WAIT_DOWN", localize "STR_ALIVE_SCOM_SET_WAIT_COMMENT", "WAIT", -5] call _set;
            };
            case (_kind == "WAVE"): {
                [_b1, localize "STR_ALIVE_SCOM_SET_WAVE_NOW", localize "STR_ALIVE_SCOM_SET_WAVE_COMMENT", "WAVE", true] call _set;
            };
            case (_kind == "SURE"): {
                [_b1, localize "STR_ALIVE_SCOM_SET_SURE_UP", localize "STR_ALIVE_SCOM_SET_SURE_COMMENT", "SURE", 10] call _set;
                [_b3, localize "STR_ALIVE_SCOM_SET_SURE_DOWN", localize "STR_ALIVE_SCOM_SET_SURE_COMMENT", "SURE", -10] call _set;
            };
        };
        if (_note != "") then { [_logic,"cmdText",[SCOMTablet_CTRL_IntelStatus, _note]] call MAINCLASS };

    };

    case "enableCommanderPicture": {

        // Commander's Picture reply: [uid, mode, [[faction, stance, Intel Wait minutes, positions shared, rows], ...]]

        if (_args isEqualType []) then {

            private _commandState = [_logic,"commandState"] call MAINCLASS;

            // a reply that arrives after the player has left the page or the tab is dropped
            if (([_commandState,"intelViewMode",""] call ALIVE_fnc_hashGet) != "COMMANDER") exitwith {};
            if (([_commandState,"cmdTab","COMMANDER"] call ALIVE_fnc_hashGet) != "COMMANDER") exitwith {};

            _args params ["_uid", ["_mode","READ"], ["_cmds",[]], ["_notes",[]], ["_cmdrs",[]]];

            // the commander the Objectives button opens ([id, name, side]; none from an older server)
            [_commandState,"cmdObjOpcom",(_cmdrs param [0, []])] call ALIVE_fnc_hashSet;
            [_logic,"commandState",_commandState] call MAINCLASS;

            [_logic,"clearCmdMarkers"] call MAINCLASS;

            private _editList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditList);
            lbClear _editList;

            private _fmtAge = { private _m = round (_this / 60); if (_m < 1) then { localize "STR_ALIVE_SCOM_CMD_JUST_NOW" } else { format [localize "STR_ALIVE_SCOM_CMD_MIN_AGO", _m] } };
            private _air = createHashMapFromArray [["open",localize "STR_ALIVE_SCOM_CMD_AIR_ASKED"],["accepted",localize "STR_ALIVE_SCOM_CMD_AIR_ACCEPTED"],["watching",localize "STR_ALIVE_SCOM_CMD_AIR_WATCHING"],["done",localize "STR_ALIVE_SCOM_CMD_AIR_DONE"],["denied",localize "STR_ALIVE_SCOM_CMD_AIR_DENIED"],["unanswered",localize "STR_ALIVE_SCOM_CMD_AIR_UNANSWERED"],["closed",localize "STR_ALIVE_SCOM_CMD_AIR_CLOSED"]];

            private _rows = [];
            // a long row takes several list rows (lbAddWrapped): each list row's value is its entry in _rows, _first its first list row
            private _first = [];
            private _markers = [];
            private _anyPos = false;
            private _header = "";
            {
                _x params ["_faction","_stance","_waitMin","_withPos","_objRows"];
                _anyPos = _anyPos || _withPos;
                if (_header == "") then { _header = format [localize "STR_ALIVE_SCOM_CMD_HEADER", _stance, _waitMin] };
                {
                    _x params ["_oid","_place","_grid","_center","_r","_state","_since","_conf","_sure","_airS","_groundS","_playersS","_taskTitle",
                        "_contacts","_nContacts","_nVeh","_why","_danger","_looks","_found",["_lookCount",0]];
                    private _stateText = switch (_state) do {
                        case "looking": { format [[localize "STR_ALIVE_SCOM_CMD_SURE", localize "STR_ALIVE_SCOM_CMD_SURE_ENOUGH"] select _sure, round (_conf * 100), "%"] };
                        case "going in": { localize "STR_ALIVE_SCOM_CMD_GOING_IN" };
                        case "taken": { localize "STR_ALIVE_SCOM_CMD_TAKEN" };
                        default { localize "STR_ALIVE_SCOM_CMD_LET_GO" };
                    };
                    private _label = format ["%1%2  %3", ["", _faction + " "] select (count _cmds > 1), _place, _stateText];
                    private _sources = format [localize "STR_ALIVE_SCOM_CMD_SOURCES",
                        _air getOrDefault [_airS, _airS],
                        [localize "STR_ALIVE_SCOM_CMD_REPORTED", localize "STR_ALIVE_SCOM_CMD_ON_THE_WAY"] select (_groundS == "open"),
                        switch (true) do {
                            case (_playersS == "open"): { if (_taskTitle != "") then { format [localize "STR_ALIVE_SCOM_CMD_TASK_OUT_NAMED", _taskTitle] } else { localize "STR_ALIVE_SCOM_CMD_TASK_OUT" } };
                            case (_taskTitle != "" || {_playersS == "closed" && {_state != "looking"}}): { localize "STR_ALIVE_SCOM_CMD_REPORTED" };
                            default { localize "STR_ALIVE_SCOM_CMD_NONE" };
                        }];
                    private _seen = if (_nContacts == 0) then { localize "STR_ALIVE_SCOM_CMD_NOBODY_SEEN" } else {
                        format [localize "STR_ALIVE_SCOM_CMD_SEEN", _nContacts, _nVeh, ((_contacts select 0) select 3) call _fmtAge]
                    };
                    private _status = switch (_state) do {
                        case "looking": { format [localize "STR_ALIVE_SCOM_CMD_FINDING_OUT", round (_since / 60), _seen] };
                        case "going in": { format [localize "STR_ALIVE_SCOM_CMD_WENT_IN", _why, _seen] };
                        case "taken": { if (_found != "") then { _found } else { format [localize "STR_ALIVE_SCOM_CMD_TAKEN_SEEN", _seen] } };
                        default { format [localize "STR_ALIVE_SCOM_CMD_LET_GO_SEEN", _seen] };
                    };
                    if (_danger >= 0 && {_state != "taken"}) then { _status = _status + format [" " + localize "STR_ALIVE_SCOM_CMD_DANGER", _danger] };
                    private _i = [_logic,"lbAddWrapped",[_editList, _label, _sources + " " + _status, count _rows, [1,1,1,1]]] call MAINCLASS;
                    _first pushBack _i;
                    private _colour = switch (true) do {
                        case (_state == "taken"): { [0.55,0.8,0.45,1] };
                        case (_state == "going in"): { [0.5,0.7,1,1] };
                        case (_sure): { [0.55,0.8,0.45,1] };
                        case (_conf >= 0.3): { [1,0.75,0.3,1] };
                        default { [0.7,0.7,0.7,1] };
                    };
                    for "_k" from _i to ((lbSize _editList) - 1) do { _editList lbSetColor [_k, _colour] };
                    _rows pushBack ([_oid, _place, _grid, _center] + [_r, _state, _since, _conf, _sure, _airS, _groundS, _playersS, _taskTitle, _contacts, _nContacts, _nVeh, _why, _danger, _looks, _found, _faction, _sources, _status, _lookCount]);

                    // the objective and, when the commander shares positions, what was seen and where anyone looked
                    private _n = count _markers;
                    private _m = createMarkerLocal [format ["ALiVE_SCOM_cmd_%1", _n], _center];
                    _m setMarkerShapeLocal "ELLIPSE";
                    _m setMarkerBrushLocal "Border";
                    _m setMarkerSizeLocal [_r, _r];
                    // the ring and the objective's icon and label share one colour; none of them black, which is hard to
                    // read on the map
                    private _col = switch (true) do {
                        case (_state == "taken"): { "ColorGreen" };
                        case (_state == "going in"): { "ColorBlue" };
                        case (_sure): { "ColorGreen" };
                        case (_conf >= 0.3): { "ColorOrange" };
                        default { "ColorWhite" };
                    };
                    _m setMarkerColorLocal _col;
                    _markers pushBack _m;
                    private _t = createMarkerLocal [format ["ALiVE_SCOM_cmd_%1", _n + 1], _center];
                    _t setMarkerShapeLocal "ICON";
                    _t setMarkerTypeLocal "mil_objective";
                    _t setMarkerColorLocal _col;
                    _t setMarkerSizeLocal [0.6, 0.6];
                    _t setMarkerTextLocal format ["%1 %2", _place, _stateText];
                    _markers pushBack _t;
                    {
                        if (count _x > 1) then {
                            private _l = createMarkerLocal [format ["ALiVE_SCOM_cmd_%1", count _markers], _x];
                            _l setMarkerShapeLocal "ICON";
                            _l setMarkerTypeLocal "mil_dot";
                            _l setMarkerColorLocal "ColorGrey";
                            _l setMarkerSizeLocal [0.3, 0.3];
                            _markers pushBack _l;
                        };
                    } forEach _looks;
                    {
                        _x params ["_kind","_cg","_cp","_age","_src"];
                        if (count _cp > 1) then {
                            private _c = createMarkerLocal [format ["ALiVE_SCOM_cmd_%1", count _markers], _cp];
                            _c setMarkerShapeLocal "ICON";
                            _c setMarkerTypeLocal (["mil_dot", "mil_triangle"] select (_kind == "vehicle"));
                            _c setMarkerColorLocal (switch (_kind) do { case "vehicle": { "ColorRed" }; case "lost": { "ColorGrey" }; default { "ColorOrange" } });
                            _c setMarkerSizeLocal [0.5, 0.5];
                            _c setMarkerTextLocal (_age call _fmtAge);
                            _markers pushBack _c;
                        };
                    } forEach _contacts;
                } forEach _objRows;
            } forEach _cmds;

            [_commandState,"cmdRows",_rows] call ALIVE_fnc_hashSet;
            [_commandState,"cmdMode",_mode] call ALIVE_fnc_hashSet;
            [_logic,"commandState",_commandState] call MAINCLASS;
            [_logic,"cmdMarkers",_markers] call MAINCLASS;
            [_logic,"cmdOrderButtons",[]] call MAINCLASS;

            private _title = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_Title);
            if (_header != "" && {!_anyPos}) then { _header = _header + localize "STR_ALIVE_SCOM_CMD_NO_POSITIONS_HEADER" };
            _title ctrlSetText (if (_header == "") then { localize "STR_ALIVE_SCOM_CMD_TITLE" } else { _header });

            private _status = switch (true) do {
                case (_mode == "OFF"): { localize "STR_ALIVE_SCOM_CMD_OFF" };
                case (missionNamespace getVariable ["ALiVE_OPCOM_held", false]): {
                    localize (["STR_ALIVE_SCOM_CMD_HELD", "STR_ALIVE_SCOM_CMD_HELD_CANGO"] select (!isMultiplayer || {isServer} || {(call BIS_fnc_admin) > 0}))
                };
                case (_cmds isEqualTo []): { localize "STR_ALIVE_SCOM_CMD_NO_CYCLE" };
                case (_rows isEqualTo []): { localize "STR_ALIVE_SCOM_CMD_NO_ROWS" };
                case (!_anyPos): { format [localize "STR_ALIVE_SCOM_CMD_ROWS_NO_POSITIONS", count _rows] };
                case (_mode == "ORDERS"): { format [localize "STR_ALIVE_SCOM_CMD_ROWS_ORDERS", count _rows] };
                default { format [localize "STR_ALIVE_SCOM_CMD_ROWS", count _rows] };
            };
            // what is holding the side's commanders back: the pause after a capture and the preparations before an
            // assault, with the time left on each
            if (_mode != "OFF") then {
                private _many = count _notes > 1;
                // with no commander finding out first, "nothing to show" would read against what follows
                if (_cmds isEqualTo [] && {!(missionNamespace getVariable ["ALiVE_OPCOM_held", false])}
                    && {(_notes findIf { (_x param [1, 0]) > 0 || {(_x param [4, ""]) != ""} || {(_x param [7, []]) isNotEqualTo []} }) >= 0}) then { _status = "" };
                {
                    _x params [["_nFaction",""], ["_occLeft",0], ["_occPlace",""], ["_prepLeft",0], ["_prepPlace",""], ["_prepTasks",0], ["_rate",[]], ["_assault",[]]];
                    private _fName = getText (configFile >> "CfgFactionClasses" >> _nFaction >> "displayName");
                    private _who = ["", ([_fName, _nFaction] select (_fName == "")) + ": "] select _many;
                    if (_occLeft > 0) then {
                        _status = _status + " " + _who + format [localize "STR_ALIVE_SCOM_CMD_OCC_HOLD", [_occPlace, localize "STR_ALIVE_SCOM_CMD_OCC_SOMEWHERE"] select (_occPlace == ""), ceil (_occLeft / 60)];
                    };
                    if (_prepPlace != "") then {
                        _status = _status + " " + _who + format [localize "STR_ALIVE_SCOM_CMD_PREP", _prepPlace, _prepTasks, ceil (_prepLeft / 60)];
                    };
                    // Assault: the target its waves are on, and when the next goes
                    if (_assault isEqualType [] && {count _assault >= 3}) then {
                        _assault params ["_aPlace", "_aNo", "_aLeft"];
                        _status = _status + " " + _who + format [localize "STR_ALIVE_SCOM_CMD_ASSAULT", _aNo, _aPlace, ceil (_aLeft / 60)];
                    };
                    // the force pool its Military Logistics module has left, and what held objectives are paying into it
                    if (_rate isEqualType [] && {count _rate >= 4}) then {
                        _rate params ["_pool", "_each", "_mins", "_paused"];
                        _status = _status + " " + _who + (switch (true) do {
                            case (_pool < 0): { localize "STR_ALIVE_SCOM_CMD_FP_INFINITE" };
                            case (_paused): { format [localize "STR_ALIVE_SCOM_CMD_FP_PAUSED", round _pool] };
                            case (_each > 0): { format [localize "STR_ALIVE_SCOM_CMD_FP_INCOME", round _pool, round _each, _mins] };
                            default { format [localize "STR_ALIVE_SCOM_CMD_FP", round _pool] };
                        });
                    };
                } forEach _notes;
                _status = _status trim [" ", 0];
            };
            [_logic,"cmdText",[SCOMTablet_CTRL_IntelStatus, _status]] call MAINCLASS;

            // keep the picked objective picked across a refresh
            if (_rows isNotEqualTo []) then {
                private _sel = [_commandState,"cmdSelected",""] call ALIVE_fnc_hashGet;
                private _idx = (_rows findIf { (_x select 0) == _sel }) max 0;
                _editList lbSetCurSel (_first param [_idx, 0]);
            };

        };

    };

    case "enableIntelLog": {

        // Tablet Intel Log: the server's rows, newest first: [dtg, grid, kind, position, title, detail, times reported]

        if (_args isEqualType []) then {

            private _commandState = [_logic,"commandState"] call MAINCLASS;

            // a reply that arrives after the player has left the log is dropped
            if (([_commandState,"intelViewMode",""] call ALIVE_fnc_hashGet) != "LOG") exitwith {};

            private _rows = _args param [1, []];
            [_commandState,"intelLogRows",_rows] call ALIVE_fnc_hashSet;
            [_logic,"commandState",_commandState] call MAINCLASS;

            [_logic,"clearLogMarkers"] call MAINCLASS;

            private _editList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditList);
            lbClear _editList;

            private _markers = [];
            {
                _x params ["_dtg","_grid","_kind","_pos","_title","_detail","_times"];

                [_logic,"lbAddWrapped",[_editList, format ["%1  %2  %3", _dtg, _grid, _title], _detail, _forEachIndex]] call MAINCLASS;

                private _m = createMarkerLocal [format ["ALiVE_SCOM_log_%1", _forEachIndex], _pos];
                _m setMarkerShapeLocal "ICON";
                _m setMarkerTypeLocal (switch (_kind) do {
                    case "installation": {"n_installation"};
                    case "ambush": {"hd_ambush"};
                    case "ied";
                    case "triggerman": {"mil_triangle"};
                    case "spotrep": {"mil_warning"};
                    case "manhunt": {"mil_objective"};
                    case "hvt";
                    case "prisoner";
                    case "informant": {"hd_unknown"};
                    default {"mil_dot"};
                });
                _m setMarkerColorLocal (if (_kind in ["prisoner","informant","spotrep"]) then {"ColorBlack"} else {"ColorRed"});
                _m setMarkerSizeLocal [0.6,0.6];
                _m setMarkerTextLocal _grid;
                _markers pushBack _m;
            } forEach _rows;

            [_logic,"logMarkers",_markers] call MAINCLASS;

            [_logic,"cmdButtonHome"] call MAINCLASS;
            private _buttonR2 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR2);
            _buttonR2 ctrlShow true;
            _buttonR2 ctrlEnable true;
            _buttonR2 ctrlSetText localize "STR_ALIVE_SCOM_UI_REFRESH";
            _buttonR2 ctrlSetTooltip "";
            _buttonR2 ctrlSetEventHandler ["MouseButtonClick", "['INTEL_VIEW_LOG',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

            [_logic,"setOpsStatus", if (_rows isEqualTo []) then { localize "STR_ALIVE_SCOM_UI_INTEL_LOG_EMPTY" } else { format [localize "STR_ALIVE_SCOM_UI_INTEL_LOG_COUNT", count _rows] }] call MAINCLASS;

        };

    };

    case "enableOpsObjectives": {

        // server snapshot of the selected commander's objectives has arrived

        if (_args isEqualType []) then {

            private _commandState = [_logic,"commandState"] call MAINCLASS;

            // drop stale replies if the player already switched back to groups

            if (([_commandState,"opsViewMode",""] call ALIVE_fnc_hashGet) != "OBJECTIVES") exitwith {};

            (_args select 1) params ["_selOpcom","_objectiveData","_meta"];

            [_commandState,"opsObjectivesData",_objectiveData] call ALIVE_fnc_hashSet;
            [_commandState,"opsObjectivesMeta",_meta] call ALIVE_fnc_hashSet;

            [_logic,"commandState",_commandState] call MAINCLASS;

            [_logic,"renderOpsObjectives"] call MAINCLASS;

        };

    };

    case "renderOpsObjectives": {

        // draw the objectives list + map overlay from the cached snapshot.
        // list order = array order = the commander's priority queue

        private _commandState = [_logic,"commandState"] call MAINCLASS;

        private _title = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_Title);
        _title ctrlSetText localize "STR_ALIVE_SCOM_UI_OBJECTIVES_TITLE";

        private _objectiveData = [_commandState,"opsObjectivesData"] call ALIVE_fnc_hashGet;
        private _meta = [_commandState,"opsObjectivesMeta"] call ALIVE_fnc_hashGet;
        private _selectedID = [_commandState,"opsObjectivesSelectedID"] call ALIVE_fnc_hashGet;

        if (_meta isEqualTo []) then {_meta = [false,0,false,""]};
        _meta params ["_playerObjectivesEnabled","_cooldownRemaining","_maxReached","_statusText",["_seatWhy",""]];

        // markers

        [_logic,"clearObjMarkers"] call MAINCLASS;

        private _objMarkers = [];

        {
            _x params ["_objectiveID","_center","_size","_opcom_state","_objectiveType","_playerCreated",["_issuedBy","player"]];

            private _opcomColor = switch (_opcom_state) do {
                case "unassigned": {"ColorWhite"};
                case "idle": {"ColorYellow"};
                case "reserve";
                case "reserving": {"ColorGreen"};
                case "defend";
                case "defending": {"ColorBlue"};
                case "attack": {"ColorOrange"};
                case "attacking": {"ColorRed"};
                default {"ColorWhite"};
            };

            private _m = createMarkerLocal [format["ALiVE_SCOM_OBJ_%1",_forEachIndex], _center];
            _m setMarkerShapeLocal "Ellipse";
            _m setMarkerBrushLocal (if (_playerCreated) then {"Cross"} else {"FDiagonal"});
            _m setMarkerSizeLocal [_size, _size];
            _m setMarkerColorLocal _opcomColor;
            _m setMarkerAlphaLocal 1;

            _objMarkers pushback _m;

            private _icon = createMarkerLocal [format["ALiVE_SCOM_OBJ_%1_icon",_forEachIndex], _center];
            _icon setMarkerShapeLocal "ICON";
            ["pin", [_icon, "mil_objective_noShadow", "objective", if (_playerCreated) then {"ColorOrange"} else {_opcomColor}]] call ALiVE_fnc_mapPins;
            _icon setMarkerSizeLocal [0.7,0.7];
            _icon setMarkerTextLocal (format["%1%2", _forEachIndex + 1, if (_playerCreated) then {switch (_issuedBy) do { case "zeus": {" Z"}; case "warroom": {" W"}; default {" P"} }} else {""}]);

            _objMarkers pushback _icon;

        } foreach _objectiveData;

        [_logic,"objMarkers",_objMarkers] call MAINCLASS;

        // list

        private _editList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditList);
        lbClear _editList;

        {
            _x params ["_objectiveID","_center","_size","_opcom_state","_objectiveType","_playerCreated",["_issuedBy","player"]];

            _editList lbAdd format["%1. %2 [%3]%4", _forEachIndex + 1, _objectiveType, toUpper _opcom_state, if (_playerCreated) then {switch (_issuedBy) do { case "zeus": {" *ZEUS*"}; case "warroom": {" *WAR ROOM*"}; default {" *PLAYER*"} }} else {""}];
        } foreach _objectiveData;

        _editList ctrlSetEventHandler ["LBSelChanged", "['OPS_OBJECTIVE_LIST_SELECT',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

        // neutral map click while not designating

        private _editMap = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditMap);
        _editMap ctrlSetEventHandler ["MouseButtonDown", "['OP_MAP_CLICK_NULL',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];
        _editMap ctrlSetEventHandler ["MouseButtonDblClick",""];

        // buttons

        private _buttonR1 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR1);
        _buttonR1 ctrlShow true;
        _buttonR1 ctrlSetText localize "STR_ALIVE_SCOM_UI_DESIGNATE";
        _buttonR1 ctrlSetEventHandler ["MouseButtonClick", "['OPS_OBJECTIVE_DESIGNATE',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];
        // and the Commander seat lets this player give the commander objectives
        _buttonR1 ctrlEnable (_playerObjectivesEnabled && {!_maxReached} && {_cooldownRemaining <= 0} && {_seatWhy == ""});

        private _buttonR2 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR2);
        _buttonR2 ctrlShow true;
        _buttonR2 ctrlEnable true;
        _buttonR2 ctrlSetText localize "STR_ALIVE_SCOM_UI_REFRESH";
        _buttonR2 ctrlSetEventHandler ["MouseButtonClick", "['OPS_VIEW_OBJECTIVES',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

        private _buttonR3 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR3);
        _buttonR3 ctrlShow true;
        _buttonR3 ctrlSetText localize "STR_ALIVE_SCOM_UI_VIEW_GROUPS";
        _buttonR3 ctrlSetEventHandler ["MouseButtonClick", "['OPS_VIEW_GROUPS',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];
        // opened from the Commander page: no groups to go to there, its Back is the top one
        if ([_commandState,"cmdObjOn",false] call ALIVE_fnc_hashGet) then { _buttonR3 ctrlShow false };

        {
            private _button = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,_x);
            _button ctrlShow false;
        } foreach [SCOMTablet_CTRL_BL1,SCOMTablet_CTRL_BL2,SCOMTablet_CTRL_BL3];

        // status - explicit server message wins, otherwise show why
        // designation is unavailable

        if (_statusText == "") then {
            if (_seatWhy != "") then { _statusText = _seatWhy };
        };
        if (_statusText == "") then {
            if (_cooldownRemaining > 0) then {
                _statusText = format["Objective cooldown: %1s", ceil _cooldownRemaining];
            } else {
                if (_maxReached) then {_statusText = "Maximum player objectives reached"};
            };
        };

        [_logic,"setOpsStatus", _statusText] call MAINCLASS;

        // restore selection by ID - the array may have shifted since

        if (_selectedID != "") then {
            private _selectedIndex = _objectiveData findIf { (_x select 0) == _selectedID };

            if (_selectedIndex != -1) then {
                _editList lbSetCurSel _selectedIndex;
            } else {
                [_commandState,"opsObjectivesSelectedID",""] call ALIVE_fnc_hashSet;
                [_logic,"commandState",_commandState] call MAINCLASS;
            };
        };

    };

    case "enableOpsObjectiveActions": {

        // context buttons for the selected objective

        private _commandState = [_logic,"commandState"] call MAINCLASS;

        private _objectiveData = [_commandState,"opsObjectivesData"] call ALIVE_fnc_hashGet;
        private _selectedID = [_commandState,"opsObjectivesSelectedID"] call ALIVE_fnc_hashGet;

        private _selectedIndex = _objectiveData findIf { (_x select 0) == _selectedID };

        if (_selectedIndex == -1) exitwith {
            {
                private _button = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,_x);
                _button ctrlShow false;
            } foreach [SCOMTablet_CTRL_BL1,SCOMTablet_CTRL_BL2,SCOMTablet_CTRL_BL3];
        };

        // only a player's own can be cancelled here: Zeus's and the War Room's are cancelled where they were set
        private _playerCreated = ((_objectiveData select _selectedIndex) select 5)
            && {((_objectiveData select _selectedIndex) param [6, "player"]) == "player"};

        private _buttonL1 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BL1);
        _buttonL1 ctrlShow true;
        _buttonL1 ctrlSetText localize "STR_ALIVE_SCOM_UI_PRIORITY_UP";
        _buttonL1 ctrlSetEventHandler ["MouseButtonClick", "['OPS_OBJECTIVE_MOVE_UP',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];
        _buttonL1 ctrlEnable (_selectedIndex > 0);

        private _buttonL2 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BL2);
        _buttonL2 ctrlShow true;
        _buttonL2 ctrlSetText localize "STR_ALIVE_SCOM_UI_PRIORITY_DOWN";
        _buttonL2 ctrlSetEventHandler ["MouseButtonClick", "['OPS_OBJECTIVE_MOVE_DOWN',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];
        _buttonL2 ctrlEnable (_selectedIndex < (count _objectiveData - 1));

        private _buttonL3 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BL3);

        if (_playerCreated) then {
            _buttonL3 ctrlShow true;
            _buttonL3 ctrlSetText localize "STR_ALIVE_SCOM_UI_CANCEL_OBJECTIVE";
            _buttonL3 ctrlSetEventHandler ["MouseButtonClick", "['OPS_OBJECTIVE_CANCEL',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];
        } else {
            _buttonL3 ctrlShow false;
        };

    };

    case "enableGroupSelected": {

        // a group has been selected

        private _commandState = [_logic,"commandState"] call MAINCLASS;

        private _selectedProfile = [_commandState,"opsGroupsSelectedValue"] call ALIVE_fnc_hashGet;
        private _profileID = _selectedProfile select 0;

        // show waiting until response comes back

        [_logic,"enableOpsWaiting", true] call MAINCLASS;

        // send the event to get further data from the command handler

        private _playerID = getPlayerUID player;

        ["OPS_GET_PROFILE", [_playerID,_profileID]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer", 2];

    };

    case "enableOpsProfile": {

        // once the profile data has returned from the command handler
        // display the profiles waypoints

        if (_args isEqualType []) then {

            private _commandState = [_logic,"commandState"] call MAINCLASS;

            // A double-click can open the order editor while the single-click
            // profile request is still in flight. Do not let that stale reply
            // replace the editor with the group-action buttons.
            if (([_commandState,"opsViewMode","GROUPS"] call ALIVE_fnc_hashGet) != "GROUPS") exitwith {};

            private _profileData = _args select 1;

            if !(_profileData isEqualTo []) then {

                // hide the loading status text

                [_logic,"setOpsStatus", ""] call MAINCLASS;

                _profileData params ["_profileActive","_profileSide","_profilePos","_profileGroup","_profileWaypoints","_profileBusy"];

                // plot the waypoints on the map

                [_commandState,"opsGroupSelectedProfile", _profileData] call ALIVE_fnc_hashSet;
                [_commandState,"opsGroupWaypoints", _profileWaypoints] call ALIVE_fnc_hashSet;

                [_logic,"enableOpsProfileActionsPageOne"] call MAINCLASS;

            } else {

                [_logic,"setOpsStatus", "No group found"] call MAINCLASS;

            };

        };

    };

    case "enableOpsProfileActionsPageOne": {

        private _commandState = [_logic,"commandState"] call MAINCLASS;

        private _selectedProfileData = [_commandState,"opsGroupSelectedProfile"] call ALIVE_fnc_hashGet;
        _selectedProfileData params ["_profileActive","_profileSide","_profilePos","_profileGroup","_profileWaypoints","_profileBusy"];

        // enable interface elements for interacting with profile

        private _buttonL1 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BL1);
        _buttonL1 ctrlShow true;
        _buttonL1 ctrlSetText localize "STR_ALIVE_SCOM_UI_ISSUE_ORDERS";
        _buttonL1 ctrlSetEventHandler ["MouseButtonClick", "['OPS_EDIT_WAYPOINTS',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

        private _allowSpectate = [_logic,"scomOpsAllowSpectate"] call MAINCLASS;
        private _allowJoin = [_logic,"scomOpsAllowInstantJoin"] call MAINCLASS;

        if (_allowJoin) then {

            private _buttonR1 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR1);
            _buttonR1 ctrlShow true;
            _buttonR1 ctrlSetText localize "STR_ALIVE_SCOM_UI_INSTANT_JOIN";
            _buttonR1 ctrlSetEventHandler ["MouseButtonClick", "['OPS_JOIN_GROUP',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

        };

        if (_allowSpectate) then {

            private _buttonR2 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR2);
            _buttonR2 ctrlShow true;
            _buttonR2 ctrlSetText localize "STR_ALIVE_SCOM_UI_SPECTATE";
            _buttonR2 ctrlSetEventHandler ["MouseButtonClick", "['OPS_SPECTATE_GROUP',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

        };

        private _buttonL2 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BL2);
        _buttonL2 ctrlShow true;

        if (_profileBusy) then {

            _buttonL2 ctrlSetText localize "STR_ALIVE_SCOM_UI_UNLOCK_GROUP";
            _buttonL2 ctrlSetEventHandler ["MouseButtonClick", "['OPS_LOCK_GROUP',[_this,false]] call ALIVE_fnc_SCOMTabletOnAction"];

        } else {

            _buttonL2 ctrlSetText localize "STR_ALIVE_SCOM_UI_LOCK_GROUP";
            _buttonL2 ctrlSetEventHandler ["MouseButtonClick", "['OPS_LOCK_GROUP',[_this,true]] call ALIVE_fnc_SCOMTabletOnAction"];

        };

        private _buttonL3 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BL3);
        _buttonL3 ctrlShow false;

    };

    case "enableGroupWaypointEdit": {

        private["_buttonR3","_commandState","_profile","_waypoints","_groupWaypoints","_position",
        "_markerPos","_rightMap","_editMap","_profilePosition","_waypointsOptions","_waypointsValues","_option","_waypointList",
        "_profileActive","_opsWPTypeOptions","_opsWPTypeValues","_selectedProfile","_profileID","_label","_marker"];

        // once the profile data has returned from the command handler
        // display the profiles waypoints

        if(typeName _args == "ARRAY") then {

            _commandState = [_logic,"commandState"] call MAINCLASS;

            // Ignore a delayed waypoint response after the player has already
            // returned to the group or objective view.
            if (([_commandState,"opsViewMode","GROUPS"] call ALIVE_fnc_hashGet) != "WAYPOINTS") exitwith {};

            private _title = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_Title);
            _title ctrlSetText localize "STR_ALIVE_SCOM_UI_ORDERS_TITLE";

            // hide the loading status text

            [_logic,"setOpsStatus", ""] call MAINCLASS;

            _profile = _args select 1;

            /*
            _profileData pushBack (_profile select 2 select 1); // active
            _profileData pushBack (_profile select 2 select 3); // side
            _profileData pushBack (_profile select 2 select 2); // position
            _profileData pushBack (_profile select 2 select 13); // group
            _profileData pushBack (_profile select 2 select 16); // waypoints
            */

            if(count(_profile) > 0) then {

                _editList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditList);
                _editList ctrlShow false;

                _waypointList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_WaypointList);
                _waypointList ctrlShow true;

                lbClear _waypointList;
                _waypointList lbSetCurSel -1;

                _rightMap = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_MapRight);
                _rightMap ctrlShow false;

                _editMap = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditMap);
                _editMap ctrlShow true;

                _editMap ctrlSetEventHandler ["MouseButtonDown", "['OP_EDIT_WAYPOINT_MAP_CLICK',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

                _profilePosition = _profile select 2;

                ctrlMapAnimClear _editMap;
                _editMap ctrlMapAnimAdd [0.5, ctrlMapScale _editMap, _profilePosition];
                ctrlMapAnimCommit _editMap;

                // plot the waypoints on the map

                _waypoints = _profile select 4;

                _groupWaypoints = [];

                _waypointsOptions = [];
                _waypointsValues = [];

                {
                    private _orderTypeValue = _x select 2;
                    private _orderTypeLabel = switch (_orderTypeValue) do {
                        case "MOVE": {"Move"};
                        case "SAD": {"Attack / Search & Destroy"};
                        case "TR UNLOAD": {"Transport Unload"};
                        default {_orderTypeValue};
                    };
                    _option = format["Order %1: %2",_forEachIndex + 1,_orderTypeLabel];

                    _waypointsOptions pushBack _option;
                    _waypointsValues pushBack _x;

                    _waypointList lbAdd _option;

                    _position = _x select 0;

                    _groupWaypoints pushback _position;

                } forEach _waypoints;


                // set the event handler for the list selection event

                _waypointList ctrlSetEventHandler ["LBSelChanged", "['OPS_WAYPOINT_LIST_SELECT',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

                // store the current values and options to state

                _profileActive = _profile select 0;

                if(_profileActive) then {

                    _opsWPTypeOptions = [_commandState,"opsWPNonProfiledTypeOptions"] call ALIVE_fnc_hashGet;
                    _opsWPTypeValues = [_commandState,"opsWPNonProfiledTypeValues"] call ALIVE_fnc_hashGet;

                }else{

                    _opsWPTypeOptions = [_commandState,"opsWPProfiledTypeOptions"] call ALIVE_fnc_hashGet;
                    _opsWPTypeValues = [_commandState,"opsWPProfiledTypeValues"] call ALIVE_fnc_hashGet;

                };

                [_commandState,"opsWPTypeOptions",_opsWPTypeOptions] call ALIVE_fnc_hashSet;
                [_commandState,"opsWPTypeValues",_opsWPTypeValues] call ALIVE_fnc_hashSet;

                [_commandState,"opsGroupWaypointsSelectedOptions",_waypointsOptions] call ALIVE_fnc_hashSet;
                [_commandState,"opsGroupWaypointsSelectedValues",_waypointsValues] call ALIVE_fnc_hashSet;

                [_commandState,"opsGroupSelectedProfile",_profile] call ALIVE_fnc_hashSet;
                [_commandState,"opsGroupWaypoints",_groupWaypoints] call ALIVE_fnc_hashSet;

                private _lastWaypointIndex = count(_waypointsValues) - 1;
                if (_lastWaypointIndex >= 0) then {
                    [_commandState,"opsGroupWaypointsSelectedIndex",_lastWaypointIndex] call ALIVE_fnc_hashSet;
                    [_commandState,"opsGroupWaypointsSelectedValue",_waypointsValues select _lastWaypointIndex] call ALIVE_fnc_hashSet;
                };

                [_logic,"commandState",_commandState] call MAINCLASS;

/*
                // move profile marker to refreshed position
                _selectedIndex = [_commandState,"opsGroupsSelectedIndex"] call ALIVE_fnc_hashGet;
                _selectedProfile = [_commandState,"opsGroupsSelectedValue"] call ALIVE_fnc_hashGet;
                _profileID = _selectedProfile select 0;
                _opsGroupsValues = [_commandState,"opsGroupsValues"] call ALIVE_fnc_hashGet;
                _opsGroupsValues set [_selectedIndex,[_profileID,_profilePosition]];
                _label = _profileID splitString "_";
                _label = _label select ((count _label) - 1);

                _marker = format [MTEMPLATE,_label];
                _marker setMarkerPos _profilePosition;
*/

                //[_logic,"commandState",_commandState] call MAINCLASS;


                // enable interface elements for interacting with profile

                private["_buttonR1","_buttonL1","_buttonL2","_buttonR2","_buttonR3","_waypointTypeList","_waypointSpeedList","_waypointFormationList","_waypointBehaviourList"];

                _buttonR1 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR1);
                _buttonR1 ctrlShow true;
                _buttonR1 ctrlSetText localize "STR_ALIVE_SCOM_UI_CLEAR_ORDERS";
                _buttonR1 ctrlSetEventHandler ["MouseButtonClick", "['OPS_CLEAR_WAYPOINTS',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

                _backButton = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_SubMenuBack);
                _backButton ctrlShow true;
                _backButton ctrlSetText localize "STR_ALIVE_SCOM_UI_BACK_GROUPS";
                _backButton ctrlSetEventHandler ["MouseButtonClick", "['OPS_CANCEL_EDIT_WAYPOINTS',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

                // disable interface elements for interacting with profile

                _buttonL1 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BL1);
                _buttonL1 ctrlShow false;

                _buttonL2 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BL2);
                _buttonL2 ctrlShow false;

                _buttonR2 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR2);
                _buttonR2 ctrlShow false;

                _buttonR3 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR3);
                _buttonR3 ctrlShow false;

                _waypointTypeList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_WaypointTypeList);
                _waypointTypeList ctrlShow false;

                lbClear _waypointTypeList;
                _waypointTypeList lbSetCurSel -1;
                _waypointTypeList ctrlSetEventHandler ["LBSelChanged", ""];

                _waypointSpeedList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_WaypointSpeedList);
                _waypointSpeedList ctrlShow false;

                lbClear _waypointSpeedList;
                _waypointSpeedList lbSetCurSel -1;
                _waypointSpeedList ctrlSetEventHandler ["LBSelChanged", ""];

                _waypointFormationList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_WaypointFormationList);
                _waypointFormationList ctrlShow false;

                lbClear _waypointFormationList;
                _waypointFormationList lbSetCurSel -1;
                _waypointFormationList ctrlSetEventHandler ["LBSelChanged", ""];

                _waypointBehaviourList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_WaypointBehavourList);
                _waypointBehaviourList ctrlShow false;

                lbClear _waypointBehaviourList;
                _waypointBehaviourList lbSetCurSel -1;
                _waypointBehaviourList ctrlSetEventHandler ["LBSelChanged", ""];

                // Put the most recent order straight into the editor. New map
                // clicks do the same, so changing Move to Attack takes one click.
                if (_lastWaypointIndex >= 0) then {
                    _waypointList lbSetCurSel _lastWaypointIndex;
                    [_logic,"enableWaypointSelected"] call MAINCLASS;
                };


            } else {

                [_logic,"setOpsStatus", "No group found"] call MAINCLASS;

            };

        };

    };

    case "opsGroupLockUpdated": {

        private _eventData = _args select 1;

        _eventData params ["_profileID","_lock"];

        private _commandState = [_logic,"commandState"] call MAINCLASS;
        private _groups = [_commandState,"opsGroups",[]] call ALiVE_fnc_hashGet;

        {
            private _category = _x;
            private _categoryIndex = _forEachIndex;
            private _groupIndex = _category findIf {count _x >= 2 && {(_x select 0) == _profileID}};
            if (_groupIndex >= 0) exitWith {
                private _groupData = _category select _groupIndex;
                if (count _groupData > 2) then {
                    _groupData set [2,_lock];
                } else {
                    _groupData pushBack _lock;
                };
                _category set [_groupIndex,_groupData];
                _groups set [_categoryIndex,_category];
            };
        } forEach _groups;

        [_commandState,"opsGroups",_groups] call ALiVE_fnc_hashSet;
        [_commandState,"opsGroupsSelectedIndex",DEFAULT_SELECTED_INDEX] call ALiVE_fnc_hashSet;
        [_commandState,"opsGroupsSelectedValue",DEFAULT_SELECTED_VALUE] call ALiVE_fnc_hashSet;
        [_logic,"commandState",_commandState] call MAINCLASS;

        // Re-render immediately so the group visibly moves between the AI
        // Commander and Player Battlegroup sections.
        private _playerID = getPlayerUID player;
        private _selectedOpcom = [_commandState,"opsOPCOMSelectedValue"] call ALiVE_fnc_hashGet;
        private _side = _selectedOpcom select 2;
        ["OPS_GROUPS",[_playerID,_side,_groups]] call ALiVE_fnc_SCOMTabletEventToClient;

    };

    case "opsDrawWaypoints": {

        private ["_map","_commandState","_selectedProfile","_profilePos","_waypoint","_waypointPos",
        "_waypoints","_plannedWaypoints"];

        disableSerialization;

        _map = _args select 0;

        // Get selected profile

        _commandState = [_logic,"commandState"] call MAINCLASS;
        _selectedProfile = [_commandState,"opsGroupsSelectedValue"] call ALIVE_fnc_hashGet;

        if (count _selectedProfile > 0) then {
            _map = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditMap);
            _profilePos = _selectedProfile select 1;

            // a line a few pixels wide over a dark edge, so the route reads over roads and contours
            // (Jman, 29 Oct: the 1 px lines were hard to see). Built from 1 px lines side by side,
            // offset across the line on screen, so it stays the same width at every zoom
            private _thick = {
                params ["_a", "_b", "_col", ["_w", 3]];
                private _sa = _map ctrlMapWorldToScreen _a;
                private _sb = _map ctrlMapWorldToScreen _b;
                private _dx = ((_sb select 0) - (_sa select 0)) / pixelW;
                private _dy = ((_sb select 1) - (_sa select 1)) / pixelH;
                private _len = sqrt (_dx * _dx + _dy * _dy);
                if (_len < 0.5) exitWith {};
                // one pixel across the line, in screen units
                private _nx = (-_dy / _len) * pixelW;
                private _ny = (_dx / _len) * pixelH;
                {
                    _x params ["_width", "_colour"];
                    for "_i" from 0 to (_width - 1) do {
                        private _o = _i - (_width - 1) / 2;
                        _map drawLine [
                            _map ctrlMapScreenToWorld [(_sa select 0) + _nx * _o, (_sa select 1) + _ny * _o],
                            _map ctrlMapScreenToWorld [(_sb select 0) + _nx * _o, (_sb select 1) + _ny * _o],
                            _colour
                        ];
                    };
                } forEach [[_w + 2, [0, 0, 0, 0.6]], [_w, _col]];
            };

            // Draw active waypoints in blue

            _waypoints = [_commandState,"opsGroupWaypoints", []] call ALiVE_fnc_hashGet;

            private _colorBlue = [0.25,0.5,1,1];

            {
                if (_forEachIndex > 0) then {
                    // Draw line from waypoint to waypoint
                    [
                        _waypoints select (_forEachIndex - 1),
                        _x,
                        _colorBlue
                    ] call _thick;
                } else {
                    // Draw line from profile to waypoint
                    [
                        _profilePos,
                        _x,
                        _colorBlue
                    ] call _thick;
                };
            } foreach _waypoints;

            // Draw planned waypoints in green

            _plannedWaypoints = [_commandState,"opsGroupPlannedWaypoints", []] call ALiVE_fnc_hashGet;

            private _colorGreen = [0.502,1,0.635,1];

            {
                if (_forEachIndex > 0) then {
                    // Draw line from planned waypoint to planned waypoint
                    [
                        _plannedWaypoints select (_forEachIndex - 1),
                        _x,
                        _colorGreen
                    ] call _thick;
                } else {
                    if (count _waypoints > 0) then {
                        // Draw line from last waypoint to planned waypoint
                        [
                            _waypoints select (count _waypoints - 1),
                            _x,
                            _colorGreen
                        ] call _thick;
                    } else {
                        [
                            _profilePos,
                            _x,
                            _colorGreen
                        ] call _thick;
                    };
                };
            } foreach _plannedWaypoints;

            // Overlay the incoming segment for the selected order so the map
            // selection is as obvious as the highlighted row in the list.
            private _selectedOrderIndex = [_commandState,"opsGroupWaypointsSelectedIndex",DEFAULT_SELECTED_INDEX] call ALiVE_fnc_hashGet;
            private _editableOrders = [_commandState,"opsGroupWaypointsSelectedValues",[]] call ALiVE_fnc_hashGet;
            if (_selectedOrderIndex >= 0 && {_selectedOrderIndex < count _editableOrders}) then {
                private _selectedStart = if (_selectedOrderIndex > 0) then {
                    (_editableOrders select (_selectedOrderIndex - 1)) select 0
                } else {
                    _profilePos
                };
                private _selectedEnd = (_editableOrders select _selectedOrderIndex) select 0;
                [_selectedStart, _selectedEnd, [1,0.65,0.15,1], 4] call _thick;
            };

            // an icon on every order, one for each kind of order and numbered as in the list; the selected one in
            // the same orange. The pictures are the game's own map markers
            {
                private _orderPos = _x param [0, []];
                if (_orderPos isEqualType [] && {count _orderPos > 1}) then {
                    private _iconColor = if (_forEachIndex == _selectedOrderIndex) then { [1,0.65,0.15,1] } else { _colorGreen };
                    private _markerClass = switch (_x param [2, "MOVE"]) do {
                        case "SAD": {"mil_destroy"};
                        case "CYCLE": {"mil_circle"};
                        case "LOAD": {"mil_pickup"};
                        case "TR UNLOAD": {"mil_end"};
                        case "LAND OFF";
                        case "LAND HOVER": {"mil_triangle"};
                        default {"waypoint"};
                    };
                    private _icon = getText (configFile >> "CfgMarkers" >> _markerClass >> "icon");
                    if (_icon isEqualTo "") then { _icon = "\a3\ui_f\data\map\mapcontrol\waypoint_ca.paa" };
                    _map drawIcon [_icon, _iconColor, _orderPos, 20, 20, 0, str (_forEachIndex + 1), 1, 0.05, "PuristaMedium", "right"];
                };
            } forEach _editableOrders;
        };

    };

    case "enableWaypointSelected": {

        private ["_commandState","_selectedWaypoint","_profileID","_playerID","_requestID","_event","_faction","_opsWPTypeOptions","_opsWPSpeedOptions",
        "_opsWPFormationOptions","_opsWPBehaviourOptions","_waypointTypeList","_waypointSpeedList","_waypointFormationList","_waypointBehaviourList",
        "_selectedWaypointType","_selectedWaypointSpeed","_selectedWaypointFormation","_selectedWaypointBehaviour","_opsWPTypeValues",
        "_opsWPSpeedValues","_opsWPFormationValues","_opsWPBehaviourValues","_selectedWaypointTypeIndex","_selectedWaypointSpeedIndex",
        "_selectedWaypointFormationIndex","_selectedWaypointBehaviourIndex"];

        // a waypoint has been selected

        _commandState = [_logic,"commandState"] call MAINCLASS;

        _selectedWaypoint = [_commandState,"opsGroupWaypointsSelectedValue"] call ALIVE_fnc_hashGet;

        _selectedWaypointType = _selectedWaypoint select 2;
        _selectedWaypointSpeed = _selectedWaypoint select 3;
        _selectedWaypointFormation = _selectedWaypoint select 6;
        _selectedWaypointBehaviour = _selectedWaypoint select 8;

        _selectedWaypointTypeIndex = 0;
        _selectedWaypointSpeedIndex = 0;
        _selectedWaypointFormationIndex = 0;
        _selectedWaypointBehaviourIndex = 0;

        _opsWPTypeOptions = [_commandState,"opsWPTypeOptions"] call ALIVE_fnc_hashGet;
        _opsWPTypeValues = [_commandState,"opsWPTypeValues"] call ALIVE_fnc_hashGet;
        _opsWPSpeedOptions = [_commandState,"opsWPSpeedOptions"] call ALIVE_fnc_hashGet;
        _opsWPSpeedValues = [_commandState,"opsWPSpeedValues"] call ALIVE_fnc_hashGet;
        _opsWPFormationOptions = [_commandState,"opsWPFormationOptions"] call ALIVE_fnc_hashGet;
        _opsWPFormationValues = [_commandState,"opsWPFormationValues"] call ALIVE_fnc_hashGet;
        _opsWPBehaviourOptions = [_commandState,"opsWPBehaviourOptions"] call ALIVE_fnc_hashGet;
        _opsWPBehaviourValues = [_commandState,"opsWPBehaviourValues"] call ALIVE_fnc_hashGet;

        _waypointTypeList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_WaypointTypeList);
        _waypointTypeList ctrlShow true;

        lbClear _waypointTypeList;

        {
            if(_selectedWaypointType == _x) then {
                _selectedWaypointTypeIndex = _forEachIndex;
            };
            _waypointTypeList lbAdd format["Order: %1", _opsWPTypeOptions select _forEachIndex];
        } forEach _opsWPTypeValues;

        _waypointTypeList lbSetCurSel _selectedWaypointTypeIndex;

        // set the event handler for the list selection event

        _waypointTypeList ctrlSetEventHandler ["LBSelChanged", "['OPS_WP_TYPE_LIST_SELECT',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];


        _waypointSpeedList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_WaypointSpeedList);
        _waypointSpeedList ctrlShow true;

        lbClear _waypointSpeedList;

        {
            if(_selectedWaypointSpeed == _x) then {
                _selectedWaypointSpeedIndex = _forEachIndex;
            };
            _waypointSpeedList lbAdd format["Speed: %1", _opsWPSpeedOptions select _forEachIndex];
        } forEach _opsWPSpeedValues;

        _waypointSpeedList lbSetCurSel _selectedWaypointSpeedIndex;

        // set the event handler for the list selection event

        _waypointSpeedList ctrlSetEventHandler ["LBSelChanged", "['OPS_WP_SPEED_LIST_SELECT',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];


        _waypointFormationList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_WaypointFormationList);
        _waypointFormationList ctrlShow true;

        lbClear _waypointFormationList;

        {
            if(_selectedWaypointFormation == _x) then {
                _selectedWaypointFormationIndex = _forEachIndex;
            };
            _waypointFormationList lbAdd format["Formation: %1", _opsWPFormationOptions select _forEachIndex];
        } forEach _opsWPFormationValues;

        _waypointFormationList lbSetCurSel _selectedWaypointFormationIndex;

        // set the event handler for the list selection event

        _waypointFormationList ctrlSetEventHandler ["LBSelChanged", "['OPS_WP_FORMATION_LIST_SELECT',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];


        _waypointBehaviourList = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_WaypointBehavourList);
        _waypointBehaviourList ctrlShow true;

        lbClear _waypointBehaviourList;

        {
            if(_selectedWaypointBehaviour == _x) then {
                _selectedWaypointBehaviourIndex = _forEachIndex;
            };
            _waypointBehaviourList lbAdd format["Behaviour: %1", _opsWPBehaviourOptions select _forEachIndex];
        } forEach _opsWPBehaviourValues;

        _waypointBehaviourList lbSetCurSel _selectedWaypointBehaviourIndex;

        // set the event handler for the list selection event

        _waypointBehaviourList ctrlSetEventHandler ["LBSelChanged", "['OPS_WP_BEHAVIOUR_LIST_SELECT',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

        private _buttonL1 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BL1);
        if ((_buttonL1 getVariable ["SCOM_defaultPosition",[]]) isEqualTo []) then {
            _buttonL1 setVariable ["SCOM_defaultPosition",ctrlPosition _buttonL1];
        };

        // The Behavior list occupies the normal BL1 slot. Reuse BL1 as a compact
        // delete button in the otherwise empty column before the right-side actions.
        private _buttonR1 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR1);
        private _buttonR3 = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_BR3);
        private _behaviourPosition = ctrlPosition _waypointBehaviourList;
        private _buttonR1Position = ctrlPosition _buttonR1;
        private _buttonR3Position = ctrlPosition _buttonR3;
        private _deleteLeft = (_behaviourPosition select 0) + (_behaviourPosition select 2);
        private _deleteAvailableWidth = (_buttonR1Position select 0) - _deleteLeft;
        private _deleteAvailableHeight = ((_buttonR3Position select 1) + (_buttonR3Position select 3)) - (_buttonR1Position select 1);
        private _deleteHorizontalGap = _deleteAvailableWidth * 0.12;
        private _deleteVerticalGap = (_buttonR1Position select 3) * 0.18;
        private _deleteX = _deleteLeft + _deleteHorizontalGap;
        private _deleteY = (_buttonR1Position select 1) + _deleteVerticalGap;
        private _deleteWidth = (_deleteAvailableWidth - (2 * _deleteHorizontalGap)) max 0.001;
        private _deleteHeight = (_deleteAvailableHeight - (2 * _deleteVerticalGap)) max 0.001;
        _buttonL1 ctrlSetPosition [_deleteX,_deleteY,_deleteWidth,_deleteHeight];
        _buttonL1 ctrlCommit 0;
        _buttonL1 ctrlShow true;
        _buttonL1 ctrlSetText localize "STR_ALIVE_SCOM_UI_DELETE";
        _buttonL1 ctrlSetTooltip localize "STR_ALIVE_SCOM_UI_DELETE_ORDER_TIP";
        _buttonL1 ctrlSetEventHandler ["MouseButtonClick", "['OPS_DELETE_WAYPOINT',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

        private _backButton = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_SubMenuBack);
        _backButton ctrlShow true;
        _backButton ctrlSetText localize "STR_ALIVE_SCOM_UI_BACK_GROUPS";
        _backButton ctrlSetEventHandler ["MouseButtonClick", "['OPS_CANCEL_EDIT_WAYPOINTS',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

    };

    case "renderOpsJoinSelection": {

        private _commandState = [_logic,"commandState"] call MAINCLASS;
        if !([_commandState,"opsGroupInstantJoin",false] call ALiVE_fnc_hashGet) exitWith {};
        if (([_commandState,"opsViewMode","GROUPS"] call ALiVE_fnc_hashGet) != "JOIN_UNIT_WAIT") exitWith {};

        private _candidates = [];
        if (_args isEqualType [] && {count _args > 1} && {(_args select 1) isEqualType []}) then {
            _candidates = (_args select 1) select {!isNull _x && {alive _x} && {!isPlayer _x}};
        };

        if (_candidates isEqualTo []) exitWith {
            private _originalPlayer = [_commandState,"opsGroupInstantJoinOriginalPlayer",player] call ALiVE_fnc_hashGet;
            private _initialPosition = [_commandState,"opsGroupInstantJoinPlayerPosition",[]] call ALiVE_fnc_hashGet;
            private _playerID = [_commandState,"opsGroupInstantJoinPlayerID",getPlayerUID player] call ALiVE_fnc_hashGet;
            private _isContinuation = [_commandState,"opsGroupInstantJoinContinuation",false] call ALiVE_fnc_hashGet;
                if (!isNull _originalPlayer) then {
                    if (!_isContinuation && {_initialPosition isEqualType []} && {count _initialPosition >= 2}) then {_originalPlayer setPos _initialPosition};
                    [_originalPlayer,false] call ALIVE_fnc_adminGhost;
                    _originalPlayer allowDamage true;
            };

            if (_isContinuation) then {
                ["OPS_CANCEL_JOIN_ACTIVE",[_playerID]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer",2];
            } else {
                ["OPS_CANCEL_JOIN_PREP",[_playerID,_initialPosition]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer",2];
            };

            [_commandState,"opsGroupInstantJoin",false] call ALIVE_fnc_hashSet;
            [_commandState,"opsGroupInstantJoinContinuation",false] call ALIVE_fnc_hashSet;
            [_commandState,"opsViewMode","GROUPS"] call ALIVE_fnc_hashSet;
            [_logic,"commandState",_commandState] call MAINCLASS;

            private _abort = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_SubMenuAbort);
            _abort ctrlSetText localize "STR_ALIVE_SCOM_UI_CLOSE";
            _abort buttonSetAction "closeDialog 0";

            private _groups = [_commandState,"opsGroups",[]] call ALiVE_fnc_hashGet;
            private _selectedOpcom = [_commandState,"opsOPCOMSelectedValue",[]] call ALiVE_fnc_hashGet;
            if (count _selectedOpcom >= 3) then {
                ["OPS_GROUPS",[getPlayerUID _originalPlayer,_selectedOpcom select 2,_groups]] call ALIVE_fnc_SCOMTabletEventToClient;
                [_logic,"setOpsStatus","No available units in this group"] call MAINCLASS;
            };
        };

        [_commandState,"opsGroupInstantJoinCandidates",_candidates] call ALIVE_fnc_hashSet;
        [_commandState,"opsGroupInstantJoinSelectedIndex",DEFAULT_SELECTED_INDEX] call ALIVE_fnc_hashSet;
        [_commandState,"opsViewMode","JOIN_UNIT_SELECT"] call ALIVE_fnc_hashSet;
        [_logic,"commandState",_commandState] call MAINCLASS;

        [_logic,"setOpsStatus","Select a unit or double-click to take control"] call MAINCLASS;

        private _title = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_Title);
        _title ctrlSetText localize "STR_ALIVE_SCOM_UI_JOIN_UNIT_TITLE";

        private _list = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditList);
        _list ctrlShow true;
        lbClear _list;

        {
            private _candidateUnit = _x;
            private _unitClass = typeOf _candidateUnit;
            private _unitName = getText (configFile >> "CfgVehicles" >> _unitClass >> "displayName");
            if (_unitName == "") then {_unitName = _unitClass};

            private _positionText = "On foot";
            private _assignedVehicle = vehicle _candidateUnit;
            if (_assignedVehicle != _candidateUnit) then {
                private _vehicleClass = typeOf _assignedVehicle;
                private _vehicleName = getText (configFile >> "CfgVehicles" >> _vehicleClass >> "displayName");
                if (_vehicleName == "") then {_vehicleName = _vehicleClass};

                private _seatText = "Crew";
                private _crewEntries = (fullCrew [_assignedVehicle,"",true]) select {(_x select 0) isEqualTo _candidateUnit};
                if !(_crewEntries isEqualTo []) then {
                    private _crewEntry = _crewEntries select 0;
                    private _crewRole = toLower (_crewEntry select 1);
                    _seatText = switch (_crewRole) do {
                        case "driver": {"Driver"};
                        case "commander": {"Commander"};
                        case "gunner": {"Gunner"};
                        case "cargo": {format ["Passenger %1",(_crewEntry select 2) + 1]};
                        case "turret": {"Turret"};
                        default {"Crew"};
                    };
                };
                _positionText = format ["%1 in %2",_seatText,_vehicleName];
            };

            private _isGroupLeader = (leader group _candidateUnit) isEqualTo _candidateUnit;
            private _label = format ["%1%2 (%3) - %4",if (_isGroupLeader) then {"[LEADER] "} else {""},_unitName,_unitClass,_positionText];
            private _index = _list lbAdd _label;
            _list lbSetTooltip [_index,_label];
            if (_isGroupLeader) then {_list lbSetColor [_index,[1,0.65,0.15,1]]};
        } forEach _candidates;

        _list lbSetCurSel -1;
        _list ctrlSetEventHandler ["LBSelChanged","['OPS_JOIN_UNIT_LIST_SELECT',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];
        _list ctrlSetEventHandler ["LBDblClick","['OPS_JOIN_SELECTED_UNIT',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

        private _map = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_EditMap);
        _map ctrlShow true;
        _map ctrlSetEventHandler ["MouseButtonDown",""];
        _map ctrlSetEventHandler ["MouseButtonDblClick",""];
        ctrlMapAnimClear _map;
        _map ctrlMapAnimAdd [0.3,0.1,position (_candidates select 0)];
        ctrlMapAnimCommit _map;

        {
            private _control = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,_x);
            _control ctrlShow false;
        } forEach [SCOMTablet_CTRL_BL1,SCOMTablet_CTRL_BL2,SCOMTablet_CTRL_BL3,SCOMTablet_CTRL_BR1,SCOMTablet_CTRL_BR2,SCOMTablet_CTRL_BR3];

        private _back = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_SubMenuBack);
        _back ctrlShow true;
        _back ctrlSetText localize "STR_ALIVE_SCOM_UI_BACK_GROUPS";
        _back ctrlSetEventHandler ["MouseButtonClick","['OPS_CANCEL_JOIN_SELECTION',[_this]] call ALIVE_fnc_SCOMTabletOnAction"];

        private _abort = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_SubMenuAbort);
        _abort ctrlSetText localize "STR_ALIVE_SCOM_UI_CANCEL";
        _abort buttonSetAction "['OPS_CANCEL_JOIN_SELECTION',[]] call ALIVE_fnc_SCOMTabletOnAction";

    };

    case "enableOpsJoinGroup": {

        private _commandState = [_logic,"commandState"] call MAINCLASS;
        private _unit = objNull;
        if (_args isEqualType [] && {count _args > 1} && {(_args select 1) isEqualType []} && {count (_args select 1) > 0}) then {
            _unit = _args select 1 select 0;
        };

        private _originalPlayer = [_commandState,"opsGroupInstantJoinOriginalPlayer",player] call ALiVE_fnc_hashGet;
        private _playerID = [_commandState,"opsGroupInstantJoinPlayerID",getPlayerUID player] call ALiVE_fnc_hashGet;
        private _handoffSucceeded = false;
        private _deathContinuation = false;

        private _readyDeadline = diag_tickTime + 15;
        waitUntil {
            sleep 0.1;
            (!isNull _unit && {alive _unit} && {!isNull group _unit} && {simulationEnabled _unit}) || {diag_tickTime >= _readyDeadline}
        };

        if (!isNull _unit && {alive _unit} && {!isNull _originalPlayer}) then {
            private _group = group _unit;
            private _faction = faction _unit;
            private _nearestTown = [position _unit] call ALIVE_fnc_taskGetNearestLocationName;
            private _factionName = getText((_faction call ALiVE_fnc_configGetFactionClass) >> "displayName");
            private _title = "<t size='1.5' color='#68a7b7' shadow='1'>Joining Group</t><br/>";
            private _text = format["%1<t>%2 group %3 near %4</t>",_title,_factionName,_group,_nearestTown];

            ["openSideTopSmall"] call ALIVE_fnc_displayMenu;
            ["setSideTopSmallText",_text] call ALIVE_fnc_displayMenu;

            // Use the real player object for the target role. This is the same
            // body-replacement model as WS_PlayerTakeover: the server joins the
            // player to the AI group and the client applies the reserved role.
            missionNamespace setVariable ["ALiVE_SCOMJoinHandoffResult",[false,"PENDING"]];
            ["OPS_TAKEOVER_UNIT",[_playerID,_unit]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer",2];

            private _controlDeadline = diag_tickTime + 30;
            waitUntil {
                sleep 0.1;
                private _result = missionNamespace getVariable ["ALiVE_SCOMJoinHandoffResult",[false,"PENDING"]];
                (_result param [1,"PENDING"] != "PENDING") || {diag_tickTime >= _controlDeadline}
            };

            private _handoffResult = missionNamespace getVariable ["ALiVE_SCOMJoinHandoffResult",[false,"PENDING"]];
            if (_handoffResult param [0,false]) then {
                _handoffSucceeded = true;
                sleep 0.25;
                ["closeSplash"] call ALIVE_fnc_displayMenu;

                waitUntil {
                    sleep 0.25;
                    !(alive _originalPlayer) || {isNull _originalPlayer} || {!([_commandState,"opsGroupInstantJoin",false] call ALIVE_fnc_hashGet)} || {missionNamespace getVariable ["ALiVE_SCOMJoinDeathPending",false]}
                };

                private _instantJoinState = [_commandState,"opsGroupInstantJoin",false] call ALIVE_fnc_hashGet;
                if (_instantJoinState && {isNull _originalPlayer || {!alive _originalPlayer} || {missionNamespace getVariable ["ALiVE_SCOMJoinDeathPending",false]}}) then {
                    [_logic,"handleOpsJoinKilled",[_originalPlayer]] call MAINCLASS;
                    _deathContinuation = true;
                } else {
                    private _line1 = "<t size='1.5' color='#68a7b7' align='center'>Returning to your body...</t><br/><br/>";

                    ["openSplash",0.25] call ALIVE_fnc_displayMenu;
                    ["setSplashText",_line1] call ALIVE_fnc_displayMenu;

                    missionNamespace setVariable ["ALiVE_SCOMJoinRestoreResult",[false,"PENDING"]];
                    ["OPS_CANCEL_JOIN_ACTIVE",[_playerID]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer",2];
                    private _restoreDeadline = diag_tickTime + 30;
                    waitUntil {
                        sleep 0.1;
                        private _result = missionNamespace getVariable ["ALiVE_SCOMJoinRestoreResult",[false,"PENDING"]];
                        (_result param [1,"PENDING"] != "PENDING") || {diag_tickTime >= _restoreDeadline}
                    };
                    ["closeSplash"] call ALIVE_fnc_displayMenu;
                };
            };
        };

        // The respawn event handler owns the next phase. Keep the takeover
        // profile pinned and preserve the chooser state until a new body exists.
        if (_deathContinuation) exitWith {};

        // Roll back a partially completed transaction as well as a clean reject.
        if (!_handoffSucceeded) then {
            if (!isNull _originalPlayer) then {
                missionNamespace setVariable ["ALiVE_SCOMJoinRestoreResult",[false,"PENDING"]];
                ["OPS_CANCEL_JOIN_ACTIVE",[_playerID]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer",2];
                private _restoreDeadline = diag_tickTime + 20;
                waitUntil {
                    sleep 0.1;
                    private _result = missionNamespace getVariable ["ALiVE_SCOMJoinRestoreResult",[false,"PENDING"]];
                    (_result param [1,"PENDING"] != "PENDING") || {diag_tickTime >= _restoreDeadline}
                };
            };

            private _failureText = "<t size='1.5' color='#d68b7c' align='center'>Unable to join this unit.</t><br/><br/>";
            ["setSplashText",_failureText] call ALIVE_fnc_displayMenu;
            sleep 2;
            ["closeSplash"] call ALIVE_fnc_displayMenu;
        };

        [_commandState,"opsGroupInstantJoin",false] call ALIVE_fnc_hashSet;
        [_commandState,"opsGroupInstantJoinContinuation",false] call ALIVE_fnc_hashSet;
        [_commandState,"opsGroupInstantJoinCandidates",[]] call ALIVE_fnc_hashSet;
        [_commandState,"opsGroupInstantJoinSelectedIndex",DEFAULT_SELECTED_INDEX] call ALIVE_fnc_hashSet;
        [_commandState,"opsViewMode","GROUPS"] call ALIVE_fnc_hashSet;
        [_logic,"commandState",_commandState] call MAINCLASS;

    };

    case "installOpsJoinPlayerHandlers": {

        if (!hasInterface || {isNull player}) exitWith {};
        private _registeredPlayer = missionNamespace getVariable ["ALiVE_SCOMJoinEHPlayer",objNull];
        if (_registeredPlayer isEqualTo player) exitWith {};

        if (!isNull _registeredPlayer) then {
            private _oldKilledEH = missionNamespace getVariable ["ALiVE_SCOMJoinPlayerKilledEH",-1];
            private _oldRespawnEH = missionNamespace getVariable ["ALiVE_SCOMJoinPlayerRespawnEH",-1];
            if (_oldKilledEH >= 0) then {_registeredPlayer removeEventHandler ["Killed",_oldKilledEH]};
            if (_oldRespawnEH >= 0) then {_registeredPlayer removeEventHandler ["Respawn",_oldRespawnEH]};
        };

        private _killedEH = player addEventHandler ["Killed",{
            params ["_unit"];
            if (_unit isEqualTo player && {!isNil "ALIVE_SUP_COMMAND"}) then {
                [ALIVE_SUP_COMMAND,"handleOpsJoinKilled",[_unit]] call ALIVE_fnc_SCOM;
            };
        }];
        private _respawnEH = player addEventHandler ["Respawn",{
            params ["_newUnit","_corpse"];
            [_newUnit,_corpse] spawn {
                params ["_newUnit","_corpse"];
                private _deadline = diag_tickTime + 15;
                waitUntil {
                    sleep 0.05;
                    (_newUnit isEqualTo player && {local _newUnit}) || {diag_tickTime >= _deadline}
                };
                if (_newUnit isEqualTo player && {local _newUnit} && {!isNil "ALIVE_SUP_COMMAND"}) then {
                    [ALIVE_SUP_COMMAND,"installOpsJoinPlayerHandlers",[]] call ALIVE_fnc_SCOM;
                    [ALIVE_SUP_COMMAND,"handleOpsJoinRespawn",[_newUnit,_corpse]] spawn ALIVE_fnc_SCOM;
                };
            };
        }];

        missionNamespace setVariable ["ALiVE_SCOMJoinEHPlayer",player];
        missionNamespace setVariable ["ALiVE_SCOMJoinPlayerKilledEH",_killedEH];
        missionNamespace setVariable ["ALiVE_SCOMJoinPlayerRespawnEH",_respawnEH];

    };

    case "handleOpsJoinKilled": {

        if (!hasInterface) exitWith {};
        private _commandState = [_logic,"commandState"] call MAINCLASS;
        if !([_commandState,"opsGroupInstantJoin",false] call ALiVE_fnc_hashGet) exitWith {};
        if (([_commandState,"opsViewMode","GROUPS"] call ALiVE_fnc_hashGet) != "JOIN_ACTIVE") exitWith {};
        if (missionNamespace getVariable ["ALiVE_SCOMJoinDeathPending",false]) exitWith {};

        private _killed = if (_args isEqualType [] && {count _args > 0}) then {_args select 0} else {player};
        private _joinedPlayer = [_commandState,"opsGroupInstantJoinOriginalPlayer",objNull] call ALiVE_fnc_hashGet;
        if (isNull _killed || {!(_killed isEqualTo _joinedPlayer)}) exitWith {};
        private _playerID = [_commandState,"opsGroupInstantJoinPlayerID",getPlayerUID player] call ALiVE_fnc_hashGet;

        // This only affects the next respawn. BASE/INSTANT modes bypass the
        // mission delay; GROUP/SIDE modes still complete through their normal
        // engine path and are caught by EntityRespawned below.
        setPlayerRespawnTime 0;
        missionNamespace setVariable ["ALiVE_SCOMJoinDeathPending",true];
        missionNamespace setVariable ["ALiVE_SCOMJoinRespawnRequested",false];
        [_commandState,"opsGroupInstantJoinContinuation",true] call ALiVE_fnc_hashSet;
        [_commandState,"opsViewMode","JOIN_DEAD"] call ALiVE_fnc_hashSet;
        [_logic,"commandState",_commandState] call MAINCLASS;

        private _line1 = "<t size='1.5' color='#68a7b7' align='center'>You have been killed...</t><br/><br/><t align='center'>Preparing another unit from this group.</t>";
        ["openSplash",0.25] call ALIVE_fnc_displayMenu;
        ["setSplashText",_line1] call ALIVE_fnc_displayMenu;
        ["OPS_JOIN_PLAYER_KILLED",[_playerID,_killed]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer",2];

    };

    case "handleOpsJoinRespawn": {

        if (!hasInterface || {!(missionNamespace getVariable ["ALiVE_SCOMJoinDeathPending",false])}) exitWith {};
        if (missionNamespace getVariable ["ALiVE_SCOMJoinRespawnRequested",false]) exitWith {};
        _args params ["_newPlayer","_corpse"];
        if (isNull _newPlayer) exitWith {};

        private _deadline = diag_tickTime + 15;
        waitUntil {
            sleep 0.05;
            (_newPlayer isEqualTo player && {local _newPlayer} && {getPlayerUID _newPlayer != ""}) || {diag_tickTime >= _deadline}
        };
        if !(_newPlayer isEqualTo player && {local _newPlayer}) exitWith {};

        missionNamespace setVariable ["ALiVE_SCOMJoinRespawnRequested",true];
        _newPlayer allowDamage false;
        _newPlayer hideObject true;
        sleep 0.2;
        private _commandState = [_logic,"commandState"] call MAINCLASS;
        private _playerID = [_commandState,"opsGroupInstantJoinPlayerID",getPlayerUID _newPlayer] call ALiVE_fnc_hashGet;
        ["OPS_JOIN_PLAYER_RESPAWNED",[_playerID,_newPlayer,_corpse]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer",2];

    };

    case "resumeOpsJoinAfterRespawn": {

        if (!hasInterface || {!(_args isEqualType [])} || {count _args < 4}) exitWith {};
        _args params ["_playerID","_profileID","_newPlayer","_candidates"];
        if (isNull _newPlayer) exitWith {};
        private _playerDeadline = diag_tickTime + 20;
        waitUntil {
            sleep 0.05;
            (_newPlayer isEqualTo player && {local _newPlayer} && {getPlayerUID player == _playerID}) || {diag_tickTime >= _playerDeadline}
        };
        if (!(_newPlayer isEqualTo player) || {!local _newPlayer} || {getPlayerUID player != _playerID}) exitWith {};

        private _commandState = [_logic,"commandState"] call MAINCLASS;
        [_commandState,"opsGroupInstantJoin",true] call ALiVE_fnc_hashSet;
        [_commandState,"opsGroupInstantJoinContinuation",true] call ALiVE_fnc_hashSet;
        [_commandState,"opsGroupInstantJoinPlayerID",_playerID] call ALiVE_fnc_hashSet;
        [_commandState,"opsGroupInstantJoinProfileID",_profileID] call ALiVE_fnc_hashSet;
        [_commandState,"opsGroupInstantJoinPlayerPosition",position _newPlayer] call ALiVE_fnc_hashSet;
        [_commandState,"opsGroupInstantJoinOriginalPlayer",_newPlayer] call ALiVE_fnc_hashSet;
        [_commandState,"opsGroupInstantJoinOriginalGroup",group _newPlayer] call ALiVE_fnc_hashSet;
        [_commandState,"opsGroupInstantJoinOriginalGroupSide",side group _newPlayer] call ALiVE_fnc_hashSet;
        [_commandState,"opsGroupInstantJoinOriginalWasLeader",(leader group _newPlayer) isEqualTo _newPlayer] call ALiVE_fnc_hashSet;
        [_commandState,"opsGroupInstantJoinCandidates",[]] call ALiVE_fnc_hashSet;
        [_commandState,"opsGroupInstantJoinSelectedIndex",DEFAULT_SELECTED_INDEX] call ALiVE_fnc_hashSet;
        [_commandState,"opsViewMode","JOIN_UNIT_WAIT"] call ALiVE_fnc_hashSet;
        [_commandState,"commandInterface","OPS"] call ALiVE_fnc_hashSet;
        [_logic,"commandState",_commandState] call MAINCLASS;

        _newPlayer allowDamage false;
        private _displayDeadline = diag_tickTime + 12;
        waitUntil {
            if (isNull (findDisplay SCOMTablet_CTRL_MainDisplay)) then {
                ["OPEN_OPS",[]] call ALIVE_fnc_SCOMTabletOnAction;
            };
            sleep 0.25;
            !isNull (findDisplay SCOMTablet_CTRL_MainDisplay) || {diag_tickTime >= _displayDeadline}
        };

        if (isNull (findDisplay SCOMTablet_CTRL_MainDisplay)) exitWith {
            missionNamespace setVariable ["ALiVE_SCOMJoinDeathPending",false];
            missionNamespace setVariable ["ALiVE_SCOMJoinRespawnRequested",false];
            [_commandState,"opsGroupInstantJoin",false] call ALiVE_fnc_hashSet;
            [_commandState,"opsGroupInstantJoinContinuation",false] call ALiVE_fnc_hashSet;
            [_commandState,"opsViewMode","GROUPS"] call ALiVE_fnc_hashSet;
            [_logic,"commandState",_commandState] call MAINCLASS;
            ["OPS_CANCEL_JOIN_ACTIVE",[_playerID]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer",2];
            ["closeSplash"] call ALIVE_fnc_displayMenu;
        };

        sleep 0.1;
        missionNamespace setVariable ["ALiVE_SCOMJoinDeathPending",false];
        missionNamespace setVariable ["ALiVE_SCOMJoinRespawnRequested",false];
        [_logic,"renderOpsJoinSelection",[_playerID,_candidates]] call MAINCLASS;
        ["closeSplash"] call ALIVE_fnc_displayMenu;

    };

    case "applyOpsGroupLeadership": {

        if (_args isEqualType [] && {count _args >= 2}) then {
            _args params ["_targetGroup","_leader",["_forceFollow",false]];
            if (!isNull _targetGroup && {!isNull _leader} && {local _targetGroup} && {_leader in units _targetGroup}) then {
                _targetGroup selectLeader _leader;
                if (_forceFollow) then {
                    {
                        if (!(_x isEqualTo _leader) && {alive _x} && {!isPlayer _x}) then {
                            doStop _x;
                            _x doFollow _leader;
                        };
                    } forEach units _targetGroup;
                };
            };
        };

    };

    case "applyOpsTakeoverWaypoints": {

        if (_args isEqualType [] && {count _args >= 2}) then {
            _args params ["_targetGroup","_mode",["_snapshot",[]]];
            if (!isNull _targetGroup && {local _targetGroup}) then {
                private _waypointCount = count waypoints _targetGroup;
                if (_waypointCount > 0) then {
                    for "_i" from (_waypointCount - 1) to 0 step -1 do {
                        deleteWaypoint [_targetGroup,_i];
                    };
                };
                if (_mode == "RESTORE" && {!(_snapshot isEqualTo [])}) then {
                    [_snapshot,_targetGroup] call ALiVE_fnc_profileWaypointsToWaypoints;
                };
            };
        };

    };

    case "applyOpsRecreateTakeoverUnit": {

        _args params ["_resultKey","_targetGroup","_snapshot","_profileID","_profileIndex","_wasLeader"];
        private _publish = {
            params ["_value"];
            if (isServer) then {
                missionNamespace setVariable [_resultKey,_value];
            } else {
                missionNamespace setVariable [_resultKey,_value,2];
            };
        };

        if (_resultKey == "" || {isNull _targetGroup} || {!local _targetGroup} || {!(_snapshot isEqualType [])} || {count _snapshot < 11}) exitWith {
            [[false,"RECREATE_GROUP_NOT_LOCAL",objNull]] call _publish;
        };

        _snapshot params [
            "_class","_position","_direction","_identity","_loadout","_savedDamage",
            "_vehicle","_vehicleRole","_savedSkill","_savedUnitPos","_ignoreHC"
        ];
        if (_class == "" || {!isClass (configFile >> "CfgVehicles" >> _class)} || {!(_class isKindOf "CAManBase")} || {count _position < 2}) exitWith {
            [[false,"RECREATE_CLASS_OR_POSITION_INVALID",objNull]] call _publish;
        };

        private _spawnPos = +_position;
        private _candidatePos = _position findEmptyPosition [1,20,_class];
        if (count _candidatePos >= 2) then {_spawnPos = _candidatePos};
        private _replacement = _targetGroup createUnit [_class,_spawnPos,[],0,"NONE"];
        if (isNull _replacement) exitWith {
            [[false,"RECREATE_CREATEUNIT_FAILED",objNull]] call _publish;
        };

        _replacement allowDamage false;
        _identity params [
            ["_rank","PRIVATE",[""]],["_name","",[""]],["_face","",[""]],
            ["_speaker","",[""]],["_pitch",1,[0]]
        ];
        if (_face != "") then {_replacement setFace _face};
        if (_speaker != "") then {_replacement setSpeaker _speaker};
        _replacement setPitch _pitch;
        if (_name != "") then {_replacement setName _name};
        _replacement setRank _rank;
        if (count _loadout > 0) then {_replacement setUnitLoadout _loadout};
        _replacement setSkill _savedSkill;
        _replacement setUnitPos _savedUnitPos;
        _replacement setDir _direction;
        _replacement setPosATL _position;
        _replacement setDamage (_savedDamage min 0.95);
        _replacement setVariable ["profileID",_profileID,true];
        _replacement setVariable ["profileIndex",_profileIndex,true];
        _replacement setVariable ["ALiVE_ignore_HC",_ignoreHC,true];
        _replacement setVariable ["ALiVE_SCOMTakeoverUID",nil,true];
        _replacement addMPEventHandler ["MPKilled",ALIVE_fnc_profileKilledEventHandler];

        if (!isNull _vehicle && {alive _vehicle} && {count _vehicleRole > 0}) then {
            switch (toLower (_vehicleRole param [0,"",[""]])) do {
                case "driver": {_replacement assignAsDriver _vehicle; _replacement moveInDriver _vehicle};
                case "gunner": {_replacement assignAsGunner _vehicle; _replacement moveInGunner _vehicle};
                case "commander": {_replacement assignAsCommander _vehicle; _replacement moveInCommander _vehicle};
                case "turret": {
                    private _turretPath = _vehicleRole param [2,[],[[]]];
                    _replacement assignAsTurret [_vehicle,_turretPath];
                    _replacement moveInTurret [_vehicle,_turretPath];
                };
                case "cargo": {
                    private _cargoIndex = _vehicleRole param [1,-1,[0]];
                    if (_cargoIndex >= 0) then {
                        _replacement assignAsCargoIndex [_vehicle,_cargoIndex];
                        _replacement moveInCargo [_vehicle,_cargoIndex];
                    } else {
                        _replacement assignAsCargo _vehicle;
                        _replacement moveInCargo _vehicle;
                    };
                };
            };
            [_replacement] orderGetIn true;
        };

        if (_wasLeader) then {
            _targetGroup selectLeader _replacement;
            {
                if (!(_x isEqualTo _replacement) && {alive _x} && {!isPlayer _x}) then {
                    doStop _x;
                    _x doFollow _replacement;
                };
            } forEach units _targetGroup;
        } else {
            _replacement doFollow leader _targetGroup;
        };
        _replacement allowDamage true;

        private _success = alive _replacement && {group _replacement isEqualTo _targetGroup} && {(!_wasLeader) || {leader _targetGroup isEqualTo _replacement}};
        [[_success,if (_success) then {""} else {"RECREATE_STATE_NOT_APPLIED"},_replacement]] call _publish;

    };

    case "applyOpsJoinHandoff": {

        _args params ["_playerID","_handoffPlayer","_selectedUnit","_targetGroup","_targetState"];
        if (!hasInterface || {isNull _handoffPlayer} || {!(_handoffPlayer isEqualTo player)} || {getPlayerUID player != _playerID}) exitWith {};

        _targetState params ["_position","_direction","_identity","_loadout","_damage","_vehicle","_vehicleRole"];
        private _deadline = diag_tickTime + 10;
        waitUntil {
            sleep 0.1;
            (group player isEqualTo _targetGroup) || {diag_tickTime >= _deadline}
        };

        private _success = group player isEqualTo _targetGroup;
        private _failureReason = if (_success) then {""} else {"GROUP_JOIN_FAILED"};
        if (_success) then {
            player allowDamage false;
            moveOut player;
            unassignVehicle player;

            private _unlockTakeoverVehicle = {
                params ["_vehicle"];
                if (isNull _vehicle) exitWith {};
                _vehicle setVehicleLock "UNLOCKED";
                if (local _vehicle) then {
                    _vehicle lockDriver false;
                    _vehicle lockCargo false;
                    {_vehicle lockTurret [_x,false]} forEach (allTurrets [_vehicle,true]);
                };
            };

            private _crewRowMatchesRole = {
                params ["_crewRow","_expectedRole"];
                private _expectedKind = toLower (_expectedRole param [0,"",[""]]);
                private _actualKind = toLower (_crewRow param [1,"",[""]]);

                switch (_expectedKind) do {
                    case "driver": {_actualKind == "driver"};
                    case "gunner": {_actualKind == "gunner"};
                    case "commander": {_actualKind == "commander"};
                    case "turret": {
                        private _expectedTurretPath = _expectedRole param [2,[],[[]]];
                        private _actualTurretPath = _crewRow param [3,[],[[]]];
                        _actualTurretPath isEqualTo _expectedTurretPath
                    };
                    case "cargo": {
                        private _expectedCargoIndex = _expectedRole param [1,-1,[0]];
                        private _actualCargoIndex = _crewRow param [2,-1,[0]];
                        _expectedCargoIndex >= 0 && {_actualKind == "cargo"} && {_actualCargoIndex == _expectedCargoIndex}
                    };
                    default {false};
                };
            };

            private _unitOccupiesExactRole = {
                params ["_unit","_expectedVehicle","_expectedRole"];
                if (isNull _unit || {isNull _expectedVehicle} || {!(vehicle _unit isEqualTo _expectedVehicle)}) exitWith {false};

                private _crewRows = fullCrew [_expectedVehicle,"",false];
                (_crewRows findIf {
                    (_x param [0,objNull,[objNull]]) isEqualTo _unit && {
                        [_x,_expectedRole] call _crewRowMatchesRole
                    }
                }) >= 0
            };

            if (count _identity >= 5) then {
                _identity params ["_rank","_name","_face","_speaker","_pitch"];
                if (_face != "") then {player setFace _face};
                if (_speaker != "") then {player setSpeaker _speaker};
                player setPitch _pitch;
                if (_name != "") then {player setName _name};
                player setRank _rank;
            };
            if (count _loadout > 0) then {player setUnitLoadout _loadout};
            player setDir _direction;

            if (!isNull _vehicle && {alive _vehicle} && {count _vehicleRole > 0}) then {
                [_vehicle] call _unlockTakeoverVehicle;
                private _oldOccupantVacated = !([_selectedUnit,_vehicle,_vehicleRole] call _unitOccupiesExactRole);
                if (!_oldOccupantVacated) then {
                    diag_log format [
                        "[TAKEOVER] SEAT_VACATE_WAIT selectedOwner=%1 vehicleOwner=%2 role=%3",
                        owner _selectedUnit,
                        owner _vehicle,
                        _vehicleRole
                    ];

                    private _vacateDeadline = diag_tickTime + 3;
                    waitUntil {
                        _oldOccupantVacated = !([_selectedUnit,_vehicle,_vehicleRole] call _unitOccupiesExactRole);
                        private _done = _oldOccupantVacated || {diag_tickTime >= _vacateDeadline};
                        if (!_done) then {sleep 0.05};
                        _done
                    };
                };

                private _moveIssued = false;
                if (_oldOccupantVacated) then {
                    private _roleKind = toLower (_vehicleRole param [0,"",[""]]);
                    switch (_roleKind) do {
                        case "driver": {
                            player assignAsDriver _vehicle;
                            player moveInDriver _vehicle;
                            _moveIssued = true;
                        };
                        case "gunner": {
                            player assignAsGunner _vehicle;
                            player moveInGunner _vehicle;
                            _moveIssued = true;
                        };
                        case "commander": {
                            player assignAsCommander _vehicle;
                            player moveInCommander _vehicle;
                            _moveIssued = true;
                        };
                        case "turret": {
                            private _turretPath = _vehicleRole param [2,[],[[]]];
                            player assignAsTurret [_vehicle,_turretPath];
                            player moveInTurret [_vehicle,_turretPath];
                            _moveIssued = true;
                        };
                        case "cargo": {
                            private _cargoIndex = _vehicleRole param [1,-1,[0]];
                            if (_cargoIndex >= 0) then {
                                player assignAsCargoIndex [_vehicle,_cargoIndex];
                                player moveInCargo [_vehicle,_cargoIndex];
                                _moveIssued = true;
                            };
                        };
                    };
                };

                private _seatApplied = _moveIssued && {[player,_vehicle,_vehicleRole] call _unitOccupiesExactRole};
                if (_moveIssued && {!_seatApplied}) then {
                    diag_log format [
                        "[TAKEOVER] SEAT_APPLY_WAIT playerOwner=%1 vehicleOwner=%2 role=%3",
                        owner player,
                        owner _vehicle,
                        _vehicleRole
                    ];

                    private _seatDeadline = diag_tickTime + 3;
                    waitUntil {
                        _seatApplied = [player,_vehicle,_vehicleRole] call _unitOccupiesExactRole;
                        private _done = _seatApplied || {diag_tickTime >= _seatDeadline};
                        if (!_done) then {sleep 0.05};
                        _done
                    };
                };

                _success = _seatApplied;
                if (_seatApplied) then {
                    [_vehicle] call _unlockTakeoverVehicle;
                } else {
                    _failureReason = "SEAT_MOVE_FAILED";
                };
            } else {
                player setPosATL _position;
                _success = (player distance2D _position) < 15;
                if (!_success) then {_failureReason = "POSITION_APPLY_FAILED"};
            };

            if (_success) then {player setDamage (_damage min 0.95)};
            player allowDamage true;
        };

        ["OPS_JOIN_HANDOFF_COMPLETE",[_playerID,_selectedUnit,_success,_failureReason]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer",2];

    };

    case "applyOpsJoinRestore": {

        _args params ["_playerID","_handoffPlayer","_originalGroup","_originalState"];
        if (!hasInterface || {isNull _handoffPlayer} || {!(_handoffPlayer isEqualTo player)} || {getPlayerUID player != _playerID}) exitWith {};

        _originalState params ["_position","_direction","_identity","_loadout","_damage","_vehicle","_vehicleRole"];
        private _deadline = diag_tickTime + 10;
        waitUntil {
            sleep 0.1;
            (group player isEqualTo _originalGroup) || {diag_tickTime >= _deadline}
        };

        private _success = group player isEqualTo _originalGroup;
        moveOut player;
        unassignVehicle player;
        player allowDamage false;

        if (count _identity >= 5) then {
            _identity params ["_rank","_name","_face","_speaker","_pitch"];
            if (_face != "") then {player setFace _face};
            if (_speaker != "") then {player setSpeaker _speaker};
            player setPitch _pitch;
            if (_name != "") then {player setName _name};
            player setRank _rank;
        };
        if (count _loadout > 0) then {player setUnitLoadout _loadout};
        player setDir _direction;

        private _placedInVehicle = false;
        if (!isNull _vehicle && {alive _vehicle} && {count _vehicleRole > 0}) then {
            private _roleKind = toLower (_vehicleRole param [0,"",[""]]);
            switch (_roleKind) do {
                case "driver": {player assignAsDriver _vehicle; player moveInDriver _vehicle};
                case "gunner": {player assignAsGunner _vehicle; player moveInGunner _vehicle};
                case "commander": {player assignAsCommander _vehicle; player moveInCommander _vehicle};
                case "turret": {
                    private _turretPath = _vehicleRole param [2,[],[[]]];
                    player assignAsTurret [_vehicle,_turretPath];
                    player moveInTurret [_vehicle,_turretPath];
                };
                case "cargo": {
                    private _cargoIndex = _vehicleRole param [1,-1,[0]];
                    if (_cargoIndex >= 0) then {
                        player assignAsCargoIndex [_vehicle,_cargoIndex];
                        player moveInCargo [_vehicle,_cargoIndex];
                    } else {
                        player assignAsCargo _vehicle;
                        player moveInCargo _vehicle;
                    };
                };
            };
            _placedInVehicle = vehicle player isEqualTo _vehicle;
        };
        if (!_placedInVehicle) then {player setPosATL _position};

        player setDamage (_damage min 0.95);
        player allowDamage true;
        [player,false] call ALIVE_fnc_adminGhost;
        ["OPS_JOIN_RESTORE_COMPLETE",[_playerID,_success]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToServer",2];

    };

    case "enableOpsSpectateGroup": {

        private["_commandState","_unit","_faction","_nearestTown","_factionName","_title","_text","_line1","_group",
        "_initialPosition","_spectateState","_target","_timer","_position"];

        _commandState = [_logic,"commandState"] call MAINCLASS;

        // once the data has returned from the command handler
        // enable remote controlled join of the group

        if (_args isEqualType []) then {

            _unit = _args select 1 select 0;

            if (!isnil "_unit") then {

                _group = group _unit;
                _duration = 90;

                player allowDamage false;

                _position = (position _unit) getpos [50, random 360];

                _target = "Land_HelipadEmpty_F" createVehicle _position;
                _target setVariable ["ALiVE_padOwner", "sup_command", true];

                [_logic, "createDynamicCamera", [_duration,player,_unit,_target]] call MAINCLASS;

                ["closeSplash"] call ALIVE_fnc_displayMenu;

                _faction = faction _unit;
                _nearestTown = [position _unit] call ALIVE_fnc_taskGetNearestLocationName;
                _factionName = getText((_faction call ALiVE_fnc_configGetFactionClass) >> "displayName");

                _title = "<t size='1.5' color='#68a7b7' shadow='1'>Group</t><br/>";
                _text = format["%1<t>%2 group %3 near %4</t>",_title,_factionName,_group,_nearestTown];

                ["openSideTopSmall"] call ALIVE_fnc_displayMenu;
                ["setSideTopSmallText",_text] call ALIVE_fnc_displayMenu;

                _timer = 0;

                waitUntil{
                    sleep 1;
                    _timer = _timer + 1;
                    if (player distance _unit > 100) then {
                        _newPosition = (getpos _unit) getpos [10, random 360];
                        player setPos _newPosition;
                    };

                    (_timer == _duration) || {!(alive player)} || {!(alive _unit)} || {!([_commandState,"opsGroupSpectate"] call ALIVE_fnc_hashGet)}
                };

                if (alive player) then {

                    _initialPosition = [_commandState,"opsGroupSpectatePlayerPosition"] call ALIVE_fnc_hashGet;
                    _spectateState = [_commandState,"opsGroupSpectate"] call ALIVE_fnc_hashGet;

                    if(_spectateState) then {
                        _line1 = "<t size='1.5' color='#68a7b7' align='center'>Reverting...</t><br/><br/>";
                    }else{
                        _line1 = "<t size='1.5' color='#68a7b7' align='center'>Reverting...</t><br/><br/>";
                    };

                    ["openSplash",0.25] call ALIVE_fnc_displayMenu;
                    ["setSplashText",_line1] call ALIVE_fnc_displayMenu;

                    player setPos _initialPosition;

                    ["closeSplash"] call ALIVE_fnc_displayMenu;

                    ["closeSideTopSmall"] call ALIVE_fnc_displayMenu;

                };

                [player,false] call ALIVE_fnc_adminGhost;
                player allowDamage true;

                [_logic, "deleteDynamicCamera"] call MAINCLASS;

                deleteVehicle _target;

                [_commandState,"opsGroupSpectate",false] call ALIVE_fnc_hashSet;

            };

        };

    };

    case "createDynamicCamera": {

        private ["_source","_target1","_target2","_duration","_sourceIsPlayer","_targetIsPlayer","_targetIsMan","_targetInVehicle","_cameraAngles",
        "_initialAngle","_diceRoll","_cameraShots","_shot","_target2","_randomPosition"];

        _duration = _args select 0;
        _source = _args select 1;
        _target1 = _args select 2;
        _target2 = if(count _this > 3) then {_this select 3} else {nil};

        _sourceIsPlayer = false;
        if(isPlayer _source) then {
            _sourceIsPlayer = true;
        };

        _targetIsMan = false;
        _targetInVehicle = false;
        if(_target1 isKindOf "Man" && alive _target1) then {
            _targetIsMan = true;
            if(vehicle _target1 != _target1) then {
                _targetInVehicle = true;
                _target1 = vehicle _target1;
            };
        };

        //_cameraAngles = ["DEFAULT","LOW","EYE","HIGH","BIRDS_EYE","UAV","SATELITE"];
        _cameraAngles = ["EYE","HIGH","BIRDS_EYE","UAV"];
        _initialAngle = selectRandom _cameraAngles;

        /*
        ["CINEMATIC DURATION: %1",_duration] call ALIVE_fnc_dump;
        ["SOURCE IS PLAYER: %1",_sourceIsPlayer] call ALIVE_fnc_dump;
        ["TARGET IS MAN: %1",_targetIsMan] call ALIVE_fnc_dump;
        ["TARGET IS IN VEHICLE: %1",_targetInVehicle] call ALIVE_fnc_dump;
        */

        ALIVE_cameraType = "CAMERA";

        if(_targetIsMan && !(_targetInVehicle)) then {
            _diceRoll = random 1;
            if(_diceRoll > 0.4) then {
                ALIVE_cameraType = "SWITCH";
            };
        };

        //["CAMERA TYPE IS: %1",ALIVE_cameraType] call ALIVE_fnc_dump;

        //_cameraShots = ["FLY_IN","PAN","ZOOM"];

        _cameraShots = ["FLY_IN"];

        if(_targetIsMan || _targetInVehicle) then {
            _cameraShots append ["CHASE","CHASE_SIDE","CHASE_ANGLE"];
        };

        _shot = selectRandom _cameraShots;

        /*
        ["CAMERA SHOT IS: %1",_shot] call ALIVE_fnc_dump;
        ["CAMERA ANGLE IS: %1",_initialAngle] call ALIVE_fnc_dump;
        */

        if(ALIVE_cameraType == "CAMERA") then {

            if!(_shot == "PAN") then {
                ALIVE_tourCamera = [_source,false,_initialAngle] call ALIVE_fnc_addCamera;
                [ALIVE_tourCamera,true] call ALIVE_fnc_startCinematic;
            };

            switch(_shot) do {
                case "FLY_IN":{
                    [ALIVE_tourCamera,_target1,_duration] spawn ALIVE_fnc_flyInShot;
                };
                case "ZOOM":{
                    [ALIVE_tourCamera,_target1,_duration] spawn ALIVE_fnc_zoomShot;
                };
                case "PAN":{

                    if(isNil "_target2") then {
                        _randomPosition = (position _source) getpos [random 50, random 360];
                        _target2 = "Land_HelipadEmpty_F" createVehicle _randomPosition;
                        _target2 setVariable ["ALiVE_padOwner", "sup_command", true];
                    };

                    ALIVE_tourCamera = [_source,false,_initialAngle] call ALIVE_fnc_addCamera;
                    [ALIVE_tourCamera,true] call ALIVE_fnc_startCinematic;
                    [ALIVE_tourCamera,_target2,_target1,_duration] spawn ALIVE_fnc_panShot;
                };
                case "STATIC":{
                    [ALIVE_tourCamera,_target1,_duration] spawn ALIVE_fnc_staticShot;
                };
                case "CHASE":{
                    [ALIVE_tourCamera,_target1,_duration] spawn ALIVE_fnc_chaseShot;
                };
                case "CHASE_SIDE":{
                    [ALIVE_tourCamera,_target1,_duration] spawn ALIVE_fnc_chaseSideShot;
                };
                case "CHASE_WHEEL":{
                    [ALIVE_tourCamera,_target1,_duration] spawn ALIVE_fnc_chaseWheelShot;
                };
                case "CHASE_ANGLE":{
                    [ALIVE_tourCamera,_target1,_duration] spawn ALIVE_fnc_chaseAngleShot;
                };
            };

        }else{

            [_target1,"FIRST_PERSON"] call ALIVE_fnc_switchCamera;

        };

    };

    case "deleteDynamicCamera": {

        if(ALIVE_cameraType == "CAMERA") then {

            [ALIVE_tourCamera,true] call ALIVE_fnc_stopCinematic;
            [ALIVE_tourCamera] call ALIVE_fnc_removeCamera;

        }else{

            [true] call ALIVE_fnc_revertCamera;

        };

        //player hideObjectGlobal false;

    };

    case "intelRenderSourceToTarget": {

        private ["_commandState","_renderTarget","_cam","_boundingBoxReal","_height"];

        // if pip is disabled, notify player

        if !(isPiPEnabled) then {
            [localize "STR_ALIVE_SCOM", "PiP is disabled in your video settings. PiP must be enabled for ALiVE IMINT to function."] call ALIVE_fnc_sendHint;
        };

        _commandState = [_logic,"commandState"] call MAINCLASS;

        // render pip picture starting from source object to ground position

        _args params ["_source","_target"];

        if (typename _target == "ARRAY") then {
            _target = [_target select 0,_target select 1,0];
        } else {
            _target = getPosATL _target;
        };

        _renderTarget = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_IntelRenderTarget);
        _renderTarget ctrlShow true;

        // create and orient cam

        _cam = "camera" camCreate [0,0,0];
        _cam camSetFov 0.1;
        _cam camSetTarget _target;
        _cam cameraEffect ["Internal", "Back", "ALiVE_C2ISTAR_IMINT_CAM"];

        _boundingBoxReal = boundingBoxReal _source;
        _height = abs (((_boundingBoxReal select 1) select 2) - ((_boundingBoxReal select 0) select 2));

        _cam attachTo [_source, [0,0,- (_height * 0.75)]];
        _cam camCommit 0;

        [_commandState,"intelIMINTCamera", _cam] call ALIVE_fnc_hashSet;
        [_commandState,"intelIMINTZoomLevel", 0.1] call ALIVE_fnc_hashSet;

        // render cam image to tablet

        // the camera renders at the view's real shape on screen, so the picture is not stretched
        // whichever tablet frame, monitor shape or interface size is in use
        (ctrlPosition _renderTarget) params ["", "", "_rtW", "_rtH"];
        private _rtAspect = (_rtW / _rtH) * ((getResolution select 4) * safezoneH / safezoneW);
        _renderTarget ctrlSetText format ["#(argb,512,512,1)r2t(ALiVE_C2ISTAR_IMINT_CAM,%1)", _rtAspect];

        // clear ui controls

        _map = SCOM_getControl(SCOMTablet_CTRL_MainDisplay,SCOMTablet_CTRL_MainMap);
        _map ctrlShow false;

        ["INTEL_IMINT_DISPLAY_CAMERA_OPTION_CATEGORIES",[]] call ALIVE_fnc_SCOMTabletOnAction;

    };

};

TRACE_1("SCOM - output",_result);
_result;
