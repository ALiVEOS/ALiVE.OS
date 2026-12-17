//#define DEBUG_MODE_FULL
#include "\x\alive\addons\mil_c2istar\script_component.hpp"
SCRIPT(C2ISTAR);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_C2ISTAR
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
[_logic, "debug", true] call ALiVE_fnc_PR;

See Also:
- <ALIVE_fnc_C2ISTARInit>

Author:
ARJay
Jman

Peer Reviewed:
---------------------------------------------------------------------------- */

#define SUPERCLASS ALIVE_fnc_baseClass
#define MAINCLASS ALIVE_fnc_C2ISTAR
#define MTEMPLATE "ALiVE_C2_%1"
#define DEFAULT_DEBUG false
#define DEFAULT_C2_ITEM "LaserDesignators"
#define DEFAULT_C2_ITEM_CUSTOM ""
#define DEFAULT_STATE "INIT"
#define DEFAULT_SIDE "WEST"
#define DEFAULT_FACTION "BLU_F"
#define DEFAULT_SELECTED_INDEX 0
#define DEFAULT_SELECTED_VALUE ""
#define DEFAULT_SCALAR 0
#define DEFAULT_TASKING_STATE [] call ALIVE_fnc_hashCreate
#define DEFAULT_TASKING_MARKER []
#define DEFAULT_TASKING_DESTINATION []
#define DEFAULT_TASKING_SOURCE "PLAYER"
#define DEFAULT_TASK_EDITING_DISABLED false
#define DEFAULT_TASK_REVISION ""
#define DEFAULT_TASK_ID ""
#define DEFAULT_FACTION ""
#define DEFAULT_AUTO_TASK_TYPE "None"

#define DEFAULT_GM_LIMIT "SIDE"

#define DEFAULT_SCOM_LIMIT "SIDE"

#define DEFAULT_DISPLAY_INTEL false
#define DEFAULT_MAP_INTEL_VISIBILITY "SIDE"
#define DEFAULT_MAP_INTEL_REVEAL_INSTALLATIONS false
#define DEFAULT_INTEL_CHANCE "1"
#define DEFAULT_FRIENDLY_INTEL false
#define DEFAULT_FRIENDLY_INTEL_RADIUS 2000
#define DEFAULT_DISPLAY_PLAYER_SECTORS false
#define DEFAULT_DISPLAY_MIL_SECTORS false
#define DEFAULT_TRACEFILL "None"
#define DEFAULT_ENABLE_COP false
#define DEFAULT_COP_ANCHOR_DISTANCE 1000
#define DEFAULT_COP_UPDATE_INTERVAL 60
// Default sector-update interval, in MINUTES (case "runEvery" multiplies by 60 to seconds)
#define DEFAULT_RUN_EVERY 2
#define DEFAULT_TASK_MIN_DISTANCE 0
#define DEFAULT_TASK_MAX_DISTANCE 0
// How many requests back a kind of order stays ruled out for when a player asks for a
// different one. Two gives something else at least twice before the same kind can return.
#define DEFAULT_ORDER_REPEAT_BLOCK 2
#define DEFAULT_VIP_PANIC_TIMEOUT 180
// Task types the OP lead can Alt+click an end point for on the tablet map (#274; the hand-over tasks
// from NeisAEL and A. Ares on Discord, 23 Oct)
#define RETURN_POINT_TYPES ["Rescue","InformantExfiltration","VIPEscort","AidDelivery","SupplyConvoy"]
// Seconds a downed pilot waits for rescue before the task, the pilot and his
// strobe are cleared away. Never less than five minutes.
#define DEFAULT_CSAR_TIMEOUT 1800
#define MIN_CSAR_TIMEOUT 300
#define DEFAULT_TASK_AO_RADIUS 0
#define DEFAULT_FILTER_ENEMY_FACTIONS true
#define DEFAULT_CIVIC_STATE_ENABLED false
#define DEFAULT_CIVIC_MULTIPLIER 1
#define DEFAULT_CIVIC_DUPLICATE_TASK_PENALTY 0.15
#define DEFAULT_CIVIC_ENABLED_TASK_FAMILIES "AidDelivery,SupplyConvoy,MeetLocalLeader,VIPEscort,SecureCommunityEvent,RepairCriticalService,MedicalOutreach,CheckpointPartnership,InformantExfiltration,MarketReopening"
#define DEFAULT_CIVIC_TASK_WEIGHTS "AidDelivery=1,SupplyConvoy=1,MeetLocalLeader=1,VIPEscort=1,SecureCommunityEvent=1,RepairCriticalService=1,MedicalOutreach=1,CheckpointPartnership=1,InformantExfiltration=1,MarketReopening=1"
#define DEFAULT_CIVIC_DEBUG_INTEL false

// Display components
#define C2Tablet_CTRL_MainDisplay 70001

// sub menu generic
#define C2Tablet_CTRL_SubMenuBack 70006
#define C2Tablet_CTRL_SubMenuAbort 70010
#define C2Tablet_CTRL_Title 70007

// tasking
#define C2Tablet_CTRL_TaskPlayerList 70011
#define C2Tablet_CTRL_TaskSelectedPlayerTitle 70012
#define C2Tablet_CTRL_TaskSelectedPlayerList 70013
#define C2Tablet_CTRL_TaskSelectGroupButton 70014
#define C2Tablet_CTRL_TaskSelectedPlayerListDeleteButton 70015
#define C2Tablet_CTRL_TaskSelectedPlayersAddTaskButton 70016
#define C2Tablet_CTRL_TaskSelectedPlayersClearButton 70029
#define C2Tablet_CTRL_TaskAddTitleEditTitle 70018
#define C2Tablet_CTRL_TaskAddTitleEdit 70019
#define C2Tablet_CTRL_TaskAddDescriptionEditTitle 70020
#define C2Tablet_CTRL_TaskAddDescriptionEdit 70021
#define C2Tablet_CTRL_TaskAddStateEditTitle 70030
#define C2Tablet_CTRL_TaskAddStateEdit 70031
#define C2Tablet_CTRL_TaskAddMap 70022
#define C2Tablet_CTRL_TaskAddCreateButton 70023
#define C2Tablet_CTRL_TaskCurrentList 70025
#define C2Tablet_CTRL_TaskCurrentListEditButton 70026
#define C2Tablet_CTRL_TaskCurrentListDeleteButton 70027
#define C2Tablet_CTRL_TaskCurrentListDeclineButton 70057
#define C2Tablet_CTRL_TaskEditUpdateButton 70028
#define C2Tablet_CTRL_TaskEditManagePlayersButton 70032
#define C2Tablet_CTRL_TaskAddApplyTitle 70033
#define C2Tablet_CTRL_TaskAddApplyEdit 70034
#define C2Tablet_CTRL_TaskAddCurrentTitle 70035
#define C2Tablet_CTRL_TaskAddCurrentEdit 70036
#define C2Tablet_CTRL_TaskAddStatusText 70037
#define C2Tablet_CTRL_TaskGenerateButton 70038
#define C2Tablet_CTRL_TaskAddParentTitle 70039
#define C2Tablet_CTRL_TaskAddParentEdit 70040
#define C2Tablet_CTRL_TaskGenerateTypeTitle 70041
#define C2Tablet_CTRL_TaskGenerateTypeEdit 70042
#define C2Tablet_CTRL_TaskGenerateCreateButton 70043
#define C2Tablet_CTRL_TaskGenerateLocationTitle 70044
#define C2Tablet_CTRL_TaskGenerateLocationEdit 70045
#define C2Tablet_CTRL_TaskGenerateFactionTitle 70046
#define C2Tablet_CTRL_TaskGenerateFactionEdit 70047
#define C2Tablet_CTRL_TaskAutoGenerateButton 70048
#define C2Tablet_CTRL_TaskAutoGenerateFactionTitle 70049
#define C2Tablet_CTRL_TaskAutoGenerateFactionEdit 70050
#define C2Tablet_CTRL_TaskAutoGenerateCreateButton 70051
#define C2Tablet_CTRL_TaskAutoGenerateStrategicCreateButton 70056
#define C2Tablet_CTRL_TaskGenerateApplyTitle 70052
#define C2Tablet_CTRL_TaskGenerateApplyEdit 70053
#define C2Tablet_CTRL_TaskGenerateCurrentTitle 70054
#define C2Tablet_CTRL_TaskGenerateCurrentEdit 70055


// Control Macros
#define C2_getControl(disp,ctrl) ((findDisplay ##disp) displayCtrl ##ctrl)
#define C2_getSelData(ctrl) (lbData[##ctrl,(lbCurSel ##ctrl)])


private ["_result"];

TRACE_1("C2ISTAR - input",_this);

params [
    ["_logic", objNull, [objNull]],
    ["_operation", "", [""]],
    ["_args", objNull, [objNull,[],"",0,true,false]]
];
_result = true;

switch(_operation) do {
    // Empty-operation short-circuit: ALiVE_fnc_C2ISTARInit probes
    // for a compilation error by calling `[] call ALiVE_fnc_C2ISTAR`
    // and treating nil as "compilation failed". Without this case,
    // the call falls through to SUPERCLASS (ALiVE_fnc_baseClass)
    // whose default branch logs `class 'ALiVE_fnc_C2ISTAR' does
    // not support operation '' - <NULL-object>` — cosmetic RPT
    // noise. The probe still works either way (this case returns
    // true, matching the prior _result default), but skipping the
    // delegation keeps the RPT clean. Same probe pattern in
    // mil_opcom's OPCOMInit doesn't trip the error because its
    // SUPERCLASS baseClassHash defensively rewrites empty-args
    // input to a "create" call.
    case "": { _result = true };
    default {
        _result = [_logic, _operation, _args] call SUPERCLASS;
    };
    case "destroy": {
        if (isServer) then {
            // Stop COP server/asym loops cleanly when the module is destroyed
            // so spawned `while` threads exit on their next cycle rather than
            // polling a deleted logic indefinitely.
            if (!isNil "ALIVE_fnc_COPInit") then {
                ["stop"] call ALIVE_fnc_COPInit;
            };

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
    case "persistent": {
        if (typeName _args == "BOOL") then {
            _logic setVariable ["persistent", _args];
        } else {
            _args = _logic getVariable ["persistent", false];
        };
        if (typeName _args == "STRING") then {
                if(_args == "true") then {_args = true;} else {_args = false;};
                _logic setVariable ["persistent", _args];
        };
        ASSERT_TRUE(typeName _args == "BOOL",str _args);

        _result = _args;
    };
    case "c2_item": {
        _result = [_logic,_operation,_args,DEFAULT_C2_ITEM] call ALIVE_fnc_OOsimpleOperation;
    };
    case "c2_item_custom": {
        // Free-text CSV of additional item classnames that grant C2ISTAR
        // access. Appended to the expanded category-derived classnames at
        // access-check time in fnc_C2MenuDef.sqf. Empty string = no custom
        // items (default behaviour, only category items apply).
        _result = [_logic,_operation,_args,DEFAULT_C2_ITEM_CUSTOM] call ALIVE_fnc_OOsimpleOperation;
    };
    // One switch for every automatic player task, whichever part of ALiVE raises it.
    // Each module keeps its own switch for silencing just that source; this silences
    // the lot without having to find them all. Tasks a player asks for are untouched.
    case "autoPlayerTasks": {
        // The editor stores a Yes or No as text, and the shared setter throws away
        // anything whose type does not match the default it is handed, puts the default
        // in its place, and writes that back onto the module. Handing it a plain yes or
        // no where the editor had stored text therefore discarded a No and stamped a Yes
        // over it, so the setting could never take. The auto task settings next door
        // avoid this by keeping everything as text on the way through.
        //
        // So: text in, text stored, and settled to a plain yes or no on the way out, so
        // nothing else has to know any of this.
        if (_args isEqualType true) then { _args = ["false", "true"] select _args };

        private _value = [_logic, _operation, _args, "true"] call ALIVE_fnc_OOsimpleOperation;

        if (_value isEqualType true) then {
            _result = _value;
        } else {
            _result = (toLower (_value + "")) in ["true", "yes", "1"];
        };
    };
    case "autoGenerateBlufor": {

        if (typeName _args == "BOOL") then {
            if (_args) then {
                _args = "Constant";
            } else {
                _args = "None";
            };
        };
        if (typeName _args == "STRING" && {_args == "true"}) then {_args = "Constant";};
        if (typeName _args == "STRING" && {_args == "false"}) then {_args = "None";};

        _result = [_logic,_operation,_args,DEFAULT_AUTO_TASK_TYPE] call ALIVE_fnc_OOsimpleOperation;

        if (typeName _result == "BOOL") then {
            if (_result) then {
                _result = "Constant";
                _logic setVariable [_operation,_result];
            } else {
                _result = "None";
                _logic setVariable [_operation,_result];
            };
        };

        if (typeName _result == "STRING") then {
            if (_result == "true") then {
                _result = "Constant";
                _logic setVariable [_operation,_result];
            };
            if (_result == "false") then {
                _result = "None";
                _logic setVariable [_operation,_result];
            };
        };

    };
    case "autoGenerateBluforFaction": {
        _result = [_logic,_operation,_args,DEFAULT_FACTION] call ALIVE_fnc_OOsimpleOperation;
    };
    case "autoGenerateBluforEnemyFaction": {
        _result = [_logic,_operation,_args,DEFAULT_FACTION] call ALIVE_fnc_OOsimpleOperation;
    };
    case "autoGenerateIndfor": {
        if (typeName _args == "BOOL") then {
            if (_args) then {
                _args = "Constant";
            } else {
                _args = "None";
            };
        };
        if (typeName _args == "STRING" && {_args == "true"}) then {_args = "Constant";};
        if (typeName _args == "STRING" && {_args == "false"}) then {_args = "None";};

        _result = [_logic,_operation,_args,DEFAULT_AUTO_TASK_TYPE] call ALIVE_fnc_OOsimpleOperation;

        if (typeName _result == "BOOL") then {
            if (_result) then {
                _result = "Constant";
                _logic setVariable [_operation,_result];
            } else {
                _result = "None";
                _logic setVariable [_operation,_result];
            };
        };

        if (typeName _result == "STRING") then {
            if (_result == "true") then {
                _result = "Constant";
                _logic setVariable [_operation,_result];
            };
            if (_result == "false") then {
                _result = "None";
                _logic setVariable [_operation,_result];
            };
        };
    };
    case "autoGenerateIndforFaction": {
        _result = [_logic,_operation,_args,DEFAULT_FACTION] call ALIVE_fnc_OOsimpleOperation;
    };
    case "autoGenerateIndforEnemyFaction": {
        _result = [_logic,_operation,_args,DEFAULT_FACTION] call ALIVE_fnc_OOsimpleOperation;
    };
    case "autoGenerateOpfor": {
        if (typeName _args == "BOOL") then {
            if (_args) then {
                _args = "Constant";
            } else {
                _args = "None";
            };
        };
        if (typeName _args == "STRING" && {_args == "true"}) then {_args = "Constant";};
        if (typeName _args == "STRING" && {_args == "false"}) then {_args = "None";};

        _result = [_logic,_operation,_args,DEFAULT_AUTO_TASK_TYPE] call ALIVE_fnc_OOsimpleOperation;

        if (typeName _result == "BOOL") then {
            if (_result) then {
                _result = "Constant";
                _logic setVariable [_operation,_result];
            } else {
                _result = "None";
                _logic setVariable [_operation,_result];
            };
        };

        if (typeName _result == "STRING") then {
            if (_result == "true") then {
                _result = "Constant";
                _logic setVariable [_operation,_result];
            };
            if (_result == "false") then {
                _result = "None";
                _logic setVariable [_operation,_result];
            };
        };
    };
    case "autoGenerateOpforFaction": {
        _result = [_logic,_operation,_args,DEFAULT_FACTION] call ALIVE_fnc_OOsimpleOperation;
    };
    case "autoGenerateOpforEnemyFaction": {
        _result = [_logic,_operation,_args,DEFAULT_FACTION] call ALIVE_fnc_OOsimpleOperation;
    };
    // [side text, a side's Enemy setting]: AUTO (or nothing) is the factions of the mission's AI
    // Commanders hostile to that side, comma-separated like a picked list; with no such commander,
    // the enemy these slots always defaulted to. A picked list keeps the factions some AI Commander
    // fields; when it names none of them and the side has hostile commanders, it becomes theirs,
    // so a slot left on vanilla CSAT no longer sends CSAT waves into a mission with no CSAT in it
    // (NeisAEL on Discord, 30 Oct). A mission with no AI Commander keeps its pick. Server side,
    // read when a task is made, so commanders that start late still count
    case "resolveEnemyFaction": {
        _args params [["_sideText", "WEST", [""]], ["_value", "", [""]]];
        _result = _value;
        private _sideOf = { switch (toUpper _this) do { case "EAST": { east }; case "WEST": { west }; case "GUER": { resistance }; default { sideUnknown } } };
        private _own = _sideText call _sideOf;
        private _found = [];
        private _fielded = [];
        {
            private _opSide = ([_x, "side", ""] call ALiVE_fnc_HashGet) call _sideOf;
            private _hostile = _opSide != sideUnknown && {_opSide != _own} && {(_own getFriend _opSide) < 0.6};
            {
                if (_x isEqualType "" && {_x != ""}) then {
                    _fielded pushBackUnique (toLower _x);
                    if (_hostile) then { _found pushBackUnique _x };
                };
            } forEach ([_x, "factions", []] call ALiVE_fnc_HashGet);
        } forEach ((missionNamespace getVariable ["OPCOM_instances", []]) select { _x isEqualType [] });
        if !((toUpper trim _value) in ["", "AUTO"]) exitWith {
            if (_found isEqualTo []) exitWith {};
            private _picked = (_value splitString ", ") select { _x != "" };
            private _kept = _picked select { (toLower _x) in _fielded };
            if (_kept isEqualTo []) then {
                _result = _found joinString ",";
                if (isNil QGVAR(enemySwapSaid)) then { GVAR(enemySwapSaid) = [] };
                if !((_sideText + _value) in GVAR(enemySwapSaid)) then {
                    GVAR(enemySwapSaid) pushBack (_sideText + _value);
                    ["C2ISTAR: the %1 task enemy %2 is in no AI Commander, so tasks use the hostile commanders' factions %3", _sideText, _value, _result] call ALiVE_fnc_DumpR;
                };
            } else {
                _result = _kept joinString ",";
            };
        };
        _result = if (_found isEqualTo []) then { ["OPF_F", "BLU_F"] select (_own == east) } else { _found joinString "," };
        if (_found isEqualTo []) then { ["C2ISTAR task enemies", _result, "no hostile AI Commander is running"] call ALiVE_fnc_reportDefaultFaction };
    };
    case "gmLimit": {
        _result = [_logic,_operation,_args,DEFAULT_GM_LIMIT,["SIDE","FACTION"]] call ALIVE_fnc_OOsimpleOperation;
    };
    case "scomOpsLimit": {
        _result = [_logic,_operation,_args,DEFAULT_SCOM_LIMIT,["SIDE","FACTION","ALL"]] call ALIVE_fnc_OOsimpleOperation;
    };
    case "scomOpsAllowSpectate": {
        if (typeName _args == "BOOL") then {
            _logic setVariable ["scomOpsAllowSpectate", _args];
        } else {
            _args = _logic getVariable ["scomOpsAllowSpectate", true];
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
            _args = _logic getVariable ["scomOpsAllowInstantJoin", true];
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
            _args = _logic getVariable ["scomOpsAllowImageIntelligence", true];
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
    case "scomIntelLimit": {
        _result = [_logic,_operation,_args,DEFAULT_SCOM_LIMIT,["SIDE","FACTION","ALL"]] call ALIVE_fnc_OOsimpleOperation;
    };
    case "opcomIntelSides": {
        if (_args isequaltype []) then {
            _logic setVariable ["opcomIntelSides", _args];
        } else {
            _result = _logic getVariable ["opcomIntelSides", []];
        };
    };
    case "displayIntel": {
        if (typeName _args == "BOOL") then {
            _logic setVariable ["displayIntel", _args];
        } else {
            _args = _logic getVariable ["displayIntel", false];
        };
        if (typeName _args == "STRING") then {
                if(_args == "true") then {_args = true;} else {_args = false;};
                _logic setVariable ["displayIntel", _args];
        };
        ASSERT_TRUE(typeName _args == "BOOL",str _args);

        _result = _args;
    };
    case "mapIntelVisibility": {
        if (_args isEqualType "") then {
            _args = toUpper _args;
        };
        _result = [_logic,_operation,_args,DEFAULT_MAP_INTEL_VISIBILITY,["SIDE","FACTION","FRIENDLY","ALL"]] call ALIVE_fnc_OOsimpleOperation;
    };
    case "mapIntelRevealInstallations": {
        if (typeName _args == "BOOL") then {
            _logic setVariable ["mapIntelRevealInstallations", _args];
        } else {
            _args = _logic getVariable ["mapIntelRevealInstallations", DEFAULT_MAP_INTEL_REVEAL_INSTALLATIONS];
        };
        if (typeName _args == "STRING") then {
            if(_args == "true") then {_args = true;} else {_args = false;};
            _logic setVariable ["mapIntelRevealInstallations", _args];
        };
        ASSERT_TRUE(typeName _args == "BOOL",str _args);

        _result = _args;
    };
    case "displayDiarySpotrep": {
        if (typeName _args == "BOOL") then {
            _logic setVariable ["displayDiarySpotrep", _args];
        } else {
            _args = _logic getVariable ["displayDiarySpotrep", false];
        };
        if (typeName _args == "STRING") then {
                if(_args == "true") then {_args = true;} else {_args = false;};
                _logic setVariable ["displayDiarySpotrep", _args];
        };
        ASSERT_TRUE(typeName _args == "BOOL",str _args);

        _result = _args;
    };
    case "intelChance": {
        _result = [_logic,_operation,_args,DEFAULT_INTEL_CHANCE] call ALIVE_fnc_OOsimpleOperation;
    };
    case "friendlyIntel": {
        if (typeName _args == "BOOL") then {
            _logic setVariable ["friendlyIntel", _args];
        } else {
            _args = _logic getVariable ["friendlyIntel", false];
        };
        if (typeName _args == "STRING") then {
                if(_args == "true") then {_args = true;} else {_args = false;};
                _logic setVariable ["friendlyIntel", _args];
        };
        ASSERT_TRUE(typeName _args == "BOOL",str _args);

        _result = _args;
    };
    case "friendlyIntelRadius": {
        if (typeName _args == "SCALAR") then {
            // The radius given, not the default: every number used to be stored as 2000.
            _logic setVariable ["friendlyIntelRadius", _args];
        } else {
            _args = _logic getVariable ["friendlyIntelRadius", DEFAULT_FRIENDLY_INTEL_RADIUS];
        };
        if (typeName _args == "STRING") then {
            _logic setVariable ["friendlyIntelRadius", parseNumber _args];
        };

        _result = _args;
    };
    case "displayPlayerSectors": {
        if (typeName _args == "BOOL") then {
            _logic setVariable ["displayPlayerSectors", _args];
        } else {
            _args = _logic getVariable ["displayPlayerSectors", false];
        };
        if (typeName _args == "STRING") then {
                if(_args == "true") then {_args = true;} else {_args = false;};
                _logic setVariable ["displayPlayerSectors", _args];
        };
        ASSERT_TRUE(typeName _args == "BOOL",str _args);

        _result = _args;
    };
    case "displayMilitarySectors": {
        if (typeName _args == "BOOL") then {
            _logic setVariable ["displayMilitarySectors", _args];
        } else {
            _args = _logic getVariable ["displayMilitarySectors", false];
        };
        if (typeName _args == "STRING") then {
                if(_args == "true") then {_args = true;} else {_args = false;};
                _logic setVariable ["displayMilitarySectors", _args];
        };
        ASSERT_TRUE(typeName _args == "BOOL",str _args);

        _result = _args;
    };
    case "displayTraceGrid": {
        _result = [_logic,_operation,_args,DEFAULT_TRACEFILL] call ALIVE_fnc_OOsimpleOperation;
    };
    case "commanderIntelMode": {
        if (typeName _args == "STRING" && {_args != ""}) then {
            _logic setVariable ["commanderIntelMode", _args];
        } else {
            _args = _logic getVariable ["commanderIntelMode", "Off"];
        };

        // Migration shim: if legacy enableLiveCommanderIntel is set on this logic AND
        // commanderIntelMode is at default "Off" (or never set), let legacy drive.
        // KNOWN MIGRATION SURPRISE: explicitly picking "Off" while legacy=true in init.sqf
        // makes legacy win (looks like default). Remove the legacy attr to use explicit Off.
        private _legacyRaw = _logic getVariable ["enableLiveCommanderIntel", "__NOT_SET__"];
        if !(_legacyRaw isEqualTo "__NOT_SET__") then {
            private _modeRaw = _logic getVariable ["commanderIntelMode", "__NOT_SET__"];
            if (_modeRaw isEqualTo "__NOT_SET__" || {_modeRaw == "Off"}) then {
                private _legacyBool = _legacyRaw;
                if (typeName _legacyBool == "STRING") then {
                    _legacyBool = (_legacyBool == "true");
                };
                _args = if (_legacyBool) then { "Advanced" } else { "Off" };
                ["info", "init", "commanderIntelMode at default — legacy enableLiveCommanderIntel=%1 → %2", [_legacyBool, _args]] call ALiVE_fnc_COPLog;
            };
        };

        private _validModes = ["Off","Basic","Partial","Full","Advanced"];
        ASSERT_TRUE(_args in _validModes, str _args);
        _result = _args;
    };
    case "copDisplaySides": {
        // CSV string of side keys (WEST/EAST/GUER/CIV) selecting which sides'
        // COP data feeds get rendered. Empty = default (player's own side
        // only). Read-or-store pattern matches case "opcomIntelSides".
        if (typeName _args == "STRING") then {
            _logic setVariable ["copDisplaySides", _args];
        } else {
            _args = _logic getVariable ["copDisplaySides", ""];
        };
        _result = _args;
    };
    case "copCommandViewEnabled": {
        // Mission-maker opt-in BOOL: when true, the c2istar tablet + ACE
        // menus surface a "Command View" toggle that lets a player bypass
        // the COP anchor-distance filter and see the full side-wide intel
        // pool. Eligibility additionally requires the player to hold a
        // c2_item; the menu entry is hidden otherwise. Default false —
        // the toggle is hidden, standard per-player anchor radius applies.
        if (typeName _args == "BOOL") then {
            _logic setVariable ["copCommandViewEnabled", _args];
        } else {
            _args = _logic getVariable ["copCommandViewEnabled", false];
        };
        if (typeName _args == "STRING") then {
            _args = (_args == "true");
            _logic setVariable ["copCommandViewEnabled", _args];
        };
        if (typeName _args != "BOOL") then { _args = false };
        _result = _args;
    };
    case "opcomStanceControlEnabled": {
        // Mission-maker opt-in BOOL: when true, the c2istar tablet menu
        // surfaces an "OPCOM Stance" submenu letting a player holding a
        // c2_item switch their side's OPCOM between invasion / occupation /
        // asymmetric at runtime. Default false - the submenu is hidden.
        if (typeName _args == "BOOL") then {
            _logic setVariable ["opcomStanceControlEnabled", _args];
        } else {
            _args = _logic getVariable ["opcomStanceControlEnabled", false];
        };
        if (typeName _args == "STRING") then {
            _args = (_args == "true");
            _logic setVariable ["opcomStanceControlEnabled", _args];
        };
        if (typeName _args != "BOOL") then { _args = false };
        _result = _args;
    };
    case "copShowBft": {
        // Friendly BFT layer in COP: "auto" (the Commander Intel Mode tier decides), "on" or
        // "off", resolved with the other layer overrides before COPApplyTier. It was a Yes / No
        // toggle, so a saved true or false (bool or text) reads as on or off, as it behaved.
        if (_args isEqualType "" && {_args != ""}) then {
            _logic setVariable ["copShowBft", _args];
        } else {
            if (_args isEqualType true) then {
                _logic setVariable ["copShowBft", _args];
            };
            _args = _logic getVariable ["copShowBft", "auto"];
        };
        if (_args isEqualType true) then { _args = ["off", "on"] select _args };
        if ((toLower _args) == "true") then { _args = "on" };
        if ((toLower _args) == "false") then { _args = "off" };
        _result = _args;
    };
    // Per-layer visibility overrides — string passthrough of "auto"/"on"/"off".
    // Resolved to the runtime layer flags in the COP-on apply block (before
    // COPApplyTier so the tier's isNil guard preserves an explicit On/Off).
    case "copLayerEnemies":    { if (_args isEqualType "" && {_args != ""}) then { _logic setVariable ["copLayerEnemies", _args]; }    else { _args = _logic getVariable ["copLayerEnemies", "auto"]; };    _result = _args; };
    case "copLayerAxisArrows": { if (_args isEqualType "" && {_args != ""}) then { _logic setVariable ["copLayerAxisArrows", _args]; } else { _args = _logic getVariable ["copLayerAxisArrows", "auto"]; }; _result = _args; };
    case "copLayerSentiment":  { if (_args isEqualType "" && {_args != ""}) then { _logic setVariable ["copLayerSentiment", _args]; }  else { _args = _logic getVariable ["copLayerSentiment", "auto"]; };  _result = _args; };
    case "copLayerActivity":   { if (_args isEqualType "" && {_args != ""}) then { _logic setVariable ["copLayerActivity", _args]; }   else { _args = _logic getVariable ["copLayerActivity", "auto"]; };   _result = _args; };
    // Show/hide the mil_intelligence G2 friendly OPCOM order markers so COP can
    // be the single source of objective intent. String "true"/"false".
    case "copShowFriendlyOrders": { if (_args isEqualType "" && {_args != ""}) then { _logic setVariable ["copShowFriendlyOrders", _args]; } else { _args = _logic getVariable ["copShowFriendlyOrders", "false"]; }; _result = _args; };
    case "copShowBlockingLines":  { if (_args isEqualType "" && {_args != ""}) then { _logic setVariable ["copShowBlockingLines", _args]; }  else { _args = _logic getVariable ["copShowBlockingLines", "true"]; };   _result = _args; };
    case "commanderIntelAsymmetric": {
        if (typeName _args == "BOOL") then {
            _logic setVariable ["commanderIntelAsymmetric", _args];
        } else {
            _args = _logic getVariable ["commanderIntelAsymmetric", false];
        };
        if (typeName _args == "STRING") then {
            if (_args == "true") then {_args = true;} else {_args = false;};
            _logic setVariable ["commanderIntelAsymmetric", _args];
        };
        ASSERT_TRUE(typeName _args == "BOOL", str _args);

        _result = _args;
    };
    // DEPRECATED — used by shim only
    case "enableLiveCommanderIntel": {
        if (typeName _args == "BOOL") then {
            _logic setVariable ["enableLiveCommanderIntel", _args];
        } else {
            _args = _logic getVariable ["enableLiveCommanderIntel", DEFAULT_ENABLE_COP];
        };
        if (typeName _args == "STRING") then {
                if(_args == "true") then {_args = true;} else {_args = false;};
                _logic setVariable ["enableLiveCommanderIntel", _args];
        };
        ASSERT_TRUE(typeName _args == "BOOL",str _args);

        _result = _args;
    };
    case "copUpdateInterval": {
        // Loop A (enemies + BFT) refresh interval in seconds. Loop B (objectives)
        // runs at 2x this value. Combo presets: Fast=15, Standard=30,
        // Balanced=60 (default), Economy=120. Eden Combo controls write their
        // value="N" as a STRING, so the stored value on the logic is a STRING
        // — getter path must parseNumber it before the SCALAR-bounds check
        // or the bounds check sees STRING and reverts to default. Floor /
        // ceiling are defensive against direct SQM edits or legacy values
        // outside the preset range.
        if (typeName _args == "STRING" && {_args != ""}) then {
            // Setter (caller passed a string, e.g. from Eden expression).
            _args = parseNumber _args;
            _logic setVariable ["copUpdateInterval", _args];
        } else {
            if (typeName _args == "SCALAR") then {
                // Setter (caller passed a number).
                _logic setVariable ["copUpdateInterval", _args];
            } else {
                // Getter — read stored value off the logic.
                _args = _logic getVariable ["copUpdateInterval", DEFAULT_COP_UPDATE_INTERVAL];
                // Stored value from a Combo write is STRING — coerce to SCALAR
                // so the bounds check below treats it as a valid number.
                if (typeName _args == "STRING") then {
                    _args = parseNumber _args;
                };
            };
        };
        // Floor 10 s, ceiling 600 s — anything outside this range either
        // wastes CPU (below) or defeats the live-intel purpose (above).
        if (typeName _args != "SCALAR" || {_args < 10}) then { _args = DEFAULT_COP_UPDATE_INTERVAL };
        if (_args > 600) then { _args = 600 };
        _result = _args;
    };
    case "copAnchorDistance": {
        // Edit attribute (typeName=NUMBER) normally lands here as SCALAR, but
        // legacy missions saved with the previous Combo attribute may still
        // have a STRING value on the logic. The dual-path coercion below
        // accepts either and caches the SCALAR back so subsequent reads skip
        // the conversion. Read-else-from-logic preserves the stored value on
        // pure read calls (when _args is nil/"").
        if (typeName _args == "SCALAR") then {
            _logic setVariable ["copAnchorDistance", _args];
        } else {
            _args = _logic getVariable ["copAnchorDistance", DEFAULT_COP_ANCHOR_DISTANCE];
        };
        if (typeName _args == "STRING") then {
            _args = parseNumber _args;
            _logic setVariable ["copAnchorDistance", _args];
        };
        // Floor: anything below 100 m or non-numeric falls back to default.
        if (typeName _args != "SCALAR" || {_args < 100}) then { _args = DEFAULT_COP_ANCHOR_DISTANCE };
        _result = _args;
    };
    case "copShowAttack": {
        if (_args isEqualType "" && {_args != ""}) then { _logic setVariable ["copShowAttack", _args]; } else { _args = _logic getVariable ["copShowAttack", "true"]; };
        _result = _args;
    };
    case "copShowDefend": {
        if (_args isEqualType "" && {_args != ""}) then { _logic setVariable ["copShowDefend", _args]; } else { _args = _logic getVariable ["copShowDefend", "true"]; };
        _result = _args;
    };
    case "copShowRecon": {
        if (_args isEqualType "" && {_args != ""}) then { _logic setVariable ["copShowRecon", _args]; } else { _args = _logic getVariable ["copShowRecon", "true"]; };
        _result = _args;
    };
    case "copShowReserve": {
        if (_args isEqualType "" && {_args != ""}) then { _logic setVariable ["copShowReserve", _args]; } else { _args = _logic getVariable ["copShowReserve", "false"]; };
        _result = _args;
    };
    case "copShowHeld": {
        // String passthrough ("true"/"false"). Coerced to bool + broadcast
        // as ALIVE_COP_OBJ_SHOW_HELD in the COP-on apply block below.
        if (_args isEqualType "" && {_args != ""}) then {
            _logic setVariable ["copShowHeld", _args];
        } else {
            _args = _logic getVariable ["copShowHeld", "true"];
        };
        _result = _args;
    };
    case "copAttackColour":  { if (_args isEqualType "" && {_args != ""}) then { _logic setVariable ["copAttackColour", _args]; }  else { _args = _logic getVariable ["copAttackColour", "ColorRed"]; };     _result = _args; };
    case "copAttackIcon":    { if (_args isEqualType "" && {_args != ""}) then { _logic setVariable ["copAttackIcon", _args]; }    else { _args = _logic getVariable ["copAttackIcon", "none"]; };          _result = _args; };
    case "copDefendColour":  { if (_args isEqualType "" && {_args != ""}) then { _logic setVariable ["copDefendColour", _args]; }  else { _args = _logic getVariable ["copDefendColour", "ColorBrown"]; };   _result = _args; };
    case "copDefendIcon":    { if (_args isEqualType "" && {_args != ""}) then { _logic setVariable ["copDefendIcon", _args]; }    else { _args = _logic getVariable ["copDefendIcon", "none"]; };          _result = _args; };
    case "copReconColour":   { if (_args isEqualType "" && {_args != ""}) then { _logic setVariable ["copReconColour", _args]; }   else { _args = _logic getVariable ["copReconColour", "ColorYellow"]; };   _result = _args; };
    case "copReconIcon":     { if (_args isEqualType "" && {_args != ""}) then { _logic setVariable ["copReconIcon", _args]; }     else { _args = _logic getVariable ["copReconIcon", "none"]; };           _result = _args; };
    case "copReserveColour": { if (_args isEqualType "" && {_args != ""}) then { _logic setVariable ["copReserveColour", _args]; } else { _args = _logic getVariable ["copReserveColour", "ColorGrey"]; }; _result = _args; };
    case "copReserveIcon":   { if (_args isEqualType "" && {_args != ""}) then { _logic setVariable ["copReserveIcon", _args]; }   else { _args = _logic getVariable ["copReserveIcon", "none"]; };         _result = _args; };
    // Held colour per holding side — string passthrough of a CfgMarkerColors
    // class name, mapped to RGBA at module init (see the COP-on apply block).
    case "copHeldColourWest": { if (_args isEqualType "" && {_args != ""}) then { _logic setVariable ["copHeldColourWest", _args]; } else { _args = _logic getVariable ["copHeldColourWest", "ColorWEST"]; }; _result = _args; };
    case "copHeldColourEast": { if (_args isEqualType "" && {_args != ""}) then { _logic setVariable ["copHeldColourEast", _args]; } else { _args = _logic getVariable ["copHeldColourEast", "ColorEAST"]; }; _result = _args; };
    case "copHeldColourGuer": { if (_args isEqualType "" && {_args != ""}) then { _logic setVariable ["copHeldColourGuer", _args]; } else { _args = _logic getVariable ["copHeldColourGuer", "ColorGUER"]; }; _result = _args; };
    case "copHeldIcon": {
        // String passthrough — an icon key resolved to a .paa path at init.
        if (_args isEqualType "" && {_args != ""}) then {
            _logic setVariable ["copHeldIcon", _args];
        } else {
            _args = _logic getVariable ["copHeldIcon", "dot"];
        };
        _result = _args;
    };
    case "runEvery": {
        if(typeName _args == "STRING") then {
            _args = parseNumber(_args);
        };
        if(typeName _args == "SCALAR") then {
            // store the raw value (minutes); the getter below converts to seconds
            _logic setVariable ["runEvery", _args];
        };
        _result = _logic getVariable ["runEvery", DEFAULT_RUN_EVERY];
        // value is in minutes (per the "Sector Update Time (mins)" label); always convert
        // to seconds. Previously this only converted when < 10, so any interval of 10+
        // minutes was wrongly used as seconds.
        _result = floor(_result * 60);
    };
    case "orderRepeatBlock": {
        if (typeName _args == "STRING") then {
            _args = parseNumber _args;
        };
        if (typeName _args == "SCALAR") then {
            _args = (_args max 0);
            _logic setVariable ["orderRepeatBlock", _args];
        };

        _result = _logic getVariable ["orderRepeatBlock", DEFAULT_ORDER_REPEAT_BLOCK];
        // The editor may hand a number back as text, same as the settings around it.
        if (typeName _result == "STRING") then { _result = parseNumber _result; };
    };
    case "taskMinDistance": {
        if (typeName _args == "STRING") then {
            _args = parseNumber _args;
        };
        if (typeName _args == "SCALAR") then {
            _args = (_args max 0);
            _logic setVariable ["taskMinDistance", _args];
        };

        _result = _logic getVariable ["taskMinDistance", DEFAULT_TASK_MIN_DISTANCE];
        // Module attribute system may store value as string — coerce to scalar
        if (typeName _result == "STRING") then { _result = parseNumber _result; };
    };
    // Maximum Task Distance (TheLogatron on Discord, 23 Oct): generated tasks no further than this from the player
    case "taskMaxDistance": {
        if (typeName _args == "STRING") then {
            _args = parseNumber _args;
        };
        if (typeName _args == "SCALAR") then {
            _args = (_args max 0);
            _logic setVariable ["taskMaxDistance", _args];
        };

        _result = _logic getVariable ["taskMaxDistance", DEFAULT_TASK_MAX_DISTANCE];
        if (typeName _result == "STRING") then { _result = parseNumber _result; };
    };
    case "vipPanicTimeout": {
        if (typeName _args == "STRING") then {
            _args = parseNumber _args;
        };
        if (typeName _args == "SCALAR") then {
            _args = (_args max 30);
            _logic setVariable ["vipPanicTimeout", _args];
        };

        _result = _logic getVariable ["vipPanicTimeout", DEFAULT_VIP_PANIC_TIMEOUT];
        // Module attribute system may store value as string — coerce to scalar
        if (typeName _result == "STRING") then { _result = parseNumber _result; };
    };
    case "csarTimeout": {
        if (typeName _args == "STRING") then {
            _args = parseNumber _args;
        };
        if (typeName _args == "SCALAR") then {
            _args = (_args max MIN_CSAR_TIMEOUT);
            _logic setVariable ["csarTimeout", _args];
        };

        // A module saved before this attribute existed has no value at all.
        _result = _logic getVariable ["csarTimeout", DEFAULT_CSAR_TIMEOUT];
        if (typeName _result == "STRING") then { _result = parseNumber _result; };
        if !(_result isEqualType 0) then { _result = DEFAULT_CSAR_TIMEOUT; };
    };
    case "taskAoRadius": {
        if (typeName _args == "STRING") then {
            _args = parseNumber _args;
        };
        if (typeName _args == "SCALAR") then {
            _args = (_args max 0);
            _logic setVariable ["taskAoRadius", _args];
        };

        _result = _logic getVariable ["taskAoRadius", DEFAULT_TASK_AO_RADIUS];
        if (typeName _result == "STRING") then { _result = parseNumber _result; };
    };
    case "filterEnemyFactions": {
        if (typeName _args == "BOOL") then {
            _logic setVariable ["filterEnemyFactions", _args];
        } else {
            _args = _logic getVariable ["filterEnemyFactions", DEFAULT_FILTER_ENEMY_FACTIONS];
        };
        if (typeName _args == "STRING") then {
            if (_args == "true") then {_args = true;} else {_args = false;};
            _logic setVariable ["filterEnemyFactions", _args];
        };
        ASSERT_TRUE(typeName _args == "BOOL", str _args);

        _result = _args;
    };
    case "civicStateEnabled": {
        if (typeName _args == "BOOL") then {
            _logic setVariable ["civicStateEnabled", _args];
        } else {
            _args = _logic getVariable ["civicStateEnabled", DEFAULT_CIVIC_STATE_ENABLED];
        };
        if (typeName _args == "STRING") then {
            if (_args == "true") then {_args = true;} else {_args = false;};
            _logic setVariable ["civicStateEnabled", _args];
        };
        ASSERT_TRUE(typeName _args == "BOOL", str _args);

        _result = _args;
    };
    case "civicTrustSuccessMultiplier": {
        if (typeName _args == "STRING") then {
            _args = parseNumber _args;
        };
        if (typeName _args == "SCALAR") then {
            _args = (_args max 0);
            _logic setVariable ["civicTrustSuccessMultiplier", _args];
        };
        _result = _logic getVariable ["civicTrustSuccessMultiplier", DEFAULT_CIVIC_MULTIPLIER];
        // Module attribute system may store value as string — coerce to scalar
        if (typeName _result == "STRING") then { _result = parseNumber _result; };
    };
    case "civicTrustFailureMultiplier": {
        if (typeName _args == "STRING") then {
            _args = parseNumber _args;
        };
        if (typeName _args == "SCALAR") then {
            _args = (_args max 0);
            _logic setVariable ["civicTrustFailureMultiplier", _args];
        };
        _result = _logic getVariable ["civicTrustFailureMultiplier", DEFAULT_CIVIC_MULTIPLIER];
        // Module attribute system may store value as string — coerce to scalar
        if (typeName _result == "STRING") then { _result = parseNumber _result; };
    };
    case "civicSecuritySuccessMultiplier": {
        if (typeName _args == "STRING") then {
            _args = parseNumber _args;
        };
        if (typeName _args == "SCALAR") then {
            _args = (_args max 0);
            _logic setVariable ["civicSecuritySuccessMultiplier", _args];
        };
        _result = _logic getVariable ["civicSecuritySuccessMultiplier", DEFAULT_CIVIC_MULTIPLIER];
        // Module attribute system may store value as string — coerce to scalar
        if (typeName _result == "STRING") then { _result = parseNumber _result; };
    };
    case "civicSecurityFailureMultiplier": {
        if (typeName _args == "STRING") then {
            _args = parseNumber _args;
        };
        if (typeName _args == "SCALAR") then {
            _args = (_args max 0);
            _logic setVariable ["civicSecurityFailureMultiplier", _args];
        };
        _result = _logic getVariable ["civicSecurityFailureMultiplier", DEFAULT_CIVIC_MULTIPLIER];
        // Module attribute system may store value as string — coerce to scalar
        if (typeName _result == "STRING") then { _result = parseNumber _result; };
    };
    case "civicServicesSuccessMultiplier": {
        if (typeName _args == "STRING") then {
            _args = parseNumber _args;
        };
        if (typeName _args == "SCALAR") then {
            _args = (_args max 0);
            _logic setVariable ["civicServicesSuccessMultiplier", _args];
        };
        _result = _logic getVariable ["civicServicesSuccessMultiplier", DEFAULT_CIVIC_MULTIPLIER];
        // Module attribute system may store value as string — coerce to scalar
        if (typeName _result == "STRING") then { _result = parseNumber _result; };
    };
    case "civicServicesFailureMultiplier": {
        if (typeName _args == "STRING") then {
            _args = parseNumber _args;
        };
        if (typeName _args == "SCALAR") then {
            _args = (_args max 0);
            _logic setVariable ["civicServicesFailureMultiplier", _args];
        };
        _result = _logic getVariable ["civicServicesFailureMultiplier", DEFAULT_CIVIC_MULTIPLIER];
        // Module attribute system may store value as string — coerce to scalar
        if (typeName _result == "STRING") then { _result = parseNumber _result; };
    };
    case "civicCooldownMultiplier": {
        if (typeName _args == "STRING") then {
            _args = parseNumber _args;
        };
        if (typeName _args == "SCALAR") then {
            _args = (_args max 0.1);
            _logic setVariable ["civicCooldownMultiplier", _args];
        };
        _result = _logic getVariable ["civicCooldownMultiplier", DEFAULT_CIVIC_MULTIPLIER];
        // Module attribute system may store value as string — coerce to scalar
        if (typeName _result == "STRING") then { _result = parseNumber _result; };
    };
    case "civicDuplicateTaskPenalty": {
        if (typeName _args == "STRING") then {
            _args = parseNumber _args;
        };
        if (typeName _args == "SCALAR") then {
            // 0 to 1, as the tooltip says: over 1, each repeated failure cost more than the last.
            _args = (_args max 0) min 1;
            _logic setVariable ["civicDuplicateTaskPenalty", _args];
        };
        _result = _logic getVariable ["civicDuplicateTaskPenalty", DEFAULT_CIVIC_DUPLICATE_TASK_PENALTY];
        // Module attribute system may store value as string — coerce to scalar
        if (typeName _result == "STRING") then { _result = parseNumber _result; };
    };
    case "civicEnabledTaskFamilies": {
        _result = [_logic,_operation,_args,DEFAULT_CIVIC_ENABLED_TASK_FAMILIES] call ALIVE_fnc_OOsimpleOperation;
    };
    case "civicTaskWeights": {
        _result = [_logic,_operation,_args,DEFAULT_CIVIC_TASK_WEIGHTS] call ALIVE_fnc_OOsimpleOperation;
    };
    case "civicDebugIntel": {
        if (typeName _args == "BOOL") then {
            _logic setVariable ["civicDebugIntel", _args];
        } else {
            _args = _logic getVariable ["civicDebugIntel", DEFAULT_CIVIC_DEBUG_INTEL];
        };
        if (typeName _args == "STRING") then {
            if (_args == "true") then {_args = true;} else {_args = false;};
            _logic setVariable ["civicDebugIntel", _args];
        };
        ASSERT_TRUE(typeName _args == "BOOL", str _args);

        _result = _args;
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
    case "taskingState": {
        _result = [_logic,_operation,_args,DEFAULT_TASKING_STATE] call ALIVE_fnc_OOsimpleOperation;
    };
    case "taskMarker": {
        _result = [_logic,_operation,_args,DEFAULT_TASKING_MARKER] call ALIVE_fnc_OOsimpleOperation;
    };
    case "taskDestination": {
        _result = [_logic,_operation,_args,DEFAULT_TASKING_DESTINATION] call ALIVE_fnc_OOsimpleOperation;
    };
    case "taskSource": {
        _result = [_logic,_operation,_args,DEFAULT_TASKING_SOURCE] call ALIVE_fnc_OOsimpleOperation;
    };
    case "taskEditingDisabled": {
        _result = [_logic,_operation,_args,DEFAULT_TASK_EDITING_DISABLED] call ALIVE_fnc_OOsimpleOperation;
    };
    case "taskRevision": {
        _result = [_logic,_operation,_args,DEFAULT_TASK_REVISION] call ALIVE_fnc_OOsimpleOperation;
    };
    case "taskID": {
        _result = [_logic,_operation,_args,DEFAULT_TASK_ID] call ALIVE_fnc_OOsimpleOperation;
    };

    case "init": {

        //Only one init per instance is allowed
        if !(isnil {_logic getVariable "initGlobal"}) exitwith {["MIL C2ISTAR - Only one init process per instance allowed! Exiting..."] call ALiVE_fnc_dump};

        //Start init
        _logic setVariable ["initGlobal", false];

        private["_debug"];

        _logic setVariable ["super", SUPERCLASS];
        _logic setVariable ["class", MAINCLASS];
        _logic setVariable ["moduleType", "ALIVE_C2ISTAR"];
        _logic setVariable ["startupComplete", false];

        _debug = [_logic, "debug"] call MAINCLASS;

        // Mirror the module Debug attribute into the module-wide debug flag the
        // debug traces gate on (COP render loop, task utils). That
        // flag had no setter — it was console-only — so enabling Debug in Eden
        // never surfaced those traces. Set per machine (init runs everywhere), so
        // the server-side COP loop honours it too.
        ALiVE_mil_c2istar_debug = _debug;

        // Distribute the consolidated auto-task faction picker into the six
        // per-slot vars the auto-task generator reads (autoGenerateBluforFaction
        // / ...EnemyFaction / OPF / IND). The Eden SAVE handler can't persist
        // these directly: each hidden per-slot attribute has its own expression
        // that re-applies the attribute DEFAULT at mission start, clobbering the
        // SAVE's setVariable — so the auto-task path would otherwise always read
        // the defaults (BLUFOR enemy = OPF_F), ignoring the picker. Split here,
        // after init (so it runs after those expressions), with the consolidated
        // value as the source of truth. Split by walking the separators rather
        // than with splitString, which drops empty pieces: one blank slot then
        // left five tokens, failed the six-token guard and threw away every
        // pick. A blank slot now stays blank and keeps that slot's default.
        private _autoGenFactions = _logic getVariable ["autoGenerateFactions", ""];
        if (_autoGenFactions isEqualType "" && {_autoGenFactions != ""}) then {
            private _slots = [];
            private _rest = _autoGenFactions;
            private _at = _rest find "|";
            while {_at >= 0} do {
                _slots pushBack (_rest select [0, _at]);
                _rest = _rest select [_at + 1];
                _at = _rest find "|";
            };
            _slots pushBack _rest;
            private _slotVars = ["autoGenerateBluforFaction","autoGenerateBluforEnemyFaction","autoGenerateOpforFaction","autoGenerateOpforEnemyFaction","autoGenerateIndforFaction","autoGenerateIndforEnemyFaction"];
            // A seventh piece marks a picker that offers The mission's enemy (AUTO). Before it, opening
            // the module and pressing OK saved the old defaults as they stood, so six pieces that are
            // exactly those defaults were never chosen: their Enemy slots follow the AI Commanders
            if (count _slots == 7) then { _slots resize 6 } else {
                if (_slots isEqualTo ["BLU_F","OPF_F","OPF_F","BLU_F","IND_F","OPF_F"]) then {
                    { _slots set [_x, "AUTO"] } forEach [1, 3, 5];
                };
            };
            if (count _slots == count _slotVars) then {
                {
                    private _tok = _slots select _forEachIndex;
                    if (_tok != "") then { _logic setVariable [_x, _tok]; };
                } forEach _slotVars;
                if (_debug) then {
                    ["C2ISTAR auto-task factions resolved from picker: %1", _slots] call ALiVE_fnc_dump;
                };
            };
        };

        // Singleton: ALIVE_MIL_C2ISTAR is read by fnc_taskRequest /
        // fnc_taskHandler / fnc_playerOrders / sys_spotrep and OPCOM's
        // spotrep block. Multiple C2ISTAR modules in one mission overwrite
        // each other through this global, so the last-initialised module
        // silently wins. Warn the mission-maker via RPT so the symptom
        // (only one C2ISTAR's settings taking effect) is diagnosable
        // without source diving.
        if (!isNil "ALIVE_MIL_C2ISTAR" && {!isNull ALIVE_MIL_C2ISTAR} && {ALIVE_MIL_C2ISTAR != _logic}) then {
            ["ALiVE_fnc_C2ISTAR WARNING: multiple ALiVE_mil_c2istar modules detected. The singleton global ALIVE_MIL_C2ISTAR is being overwritten - only the last-initialised module's configuration will be active. Place a single C2ISTAR module per mission."] call ALiVE_fnc_DumpR;
        };
        ALIVE_MIL_C2ISTAR = _logic;

        // Enemy aircraft losses (#968): when an aircraft goes down, every player on a side hostile
        // to it gets a line on the Air Picture page of the map diary and a notification. Called by
        // the profile system (spawned and virtual losses) and the air commander (its own aircraft,
        // which have no profile). One report per aircraft.
        private _reportAir = _logic getVariable ["reportEnemyAirLoss", true];
        if (_reportAir isEqualType "") then { _reportAir = (toLower _reportAir) != "false" };
        if (isServer && {_reportAir isEqualTo true}) then {
            ALiVE_c2istar_airLossSeen = createHashMap;
            ALiVE_c2istar_fnc_reportAirLoss = {
                params [["_class", "", [""]], ["_pos", [0,0,0], [[]]], ["_side", sideUnknown, [sideUnknown]], ["_key", "", [""]]];
                if (_class isEqualTo "" || {!(_class isKindOf "Air")} || {_class isKindOf "ParachuteBase"}) exitWith {};
                if (_key isEqualTo "") then { _key = format ["%1_%2", _class, _pos apply { round (_x / 50) }] };
                if (_key in ALiVE_c2istar_airLossSeen) exitWith {};
                ALiVE_c2istar_airLossSeen set [_key, true];
                if (_side isEqualTo sideUnknown) then { _side = [getNumber (configFile >> "CfgVehicles" >> _class >> "side")] call BIS_fnc_sideType };

                // A general class, not the model: what a spotter would call it.
                private _kind = switch (true) do {
                    case (getNumber (configFile >> "CfgVehicles" >> _class >> "isUav") == 1): { "drone" };
                    case (_class isKindOf "Helicopter"): { "helicopter" };
                    default {
                        private _roles = [_class] call ALiVE_fnc_getAircraftRoles;
                        switch (true) do {
                            case ("Fighter" in _roles): { "fighter" };
                            case ("Attack" in _roles || {"CAS" in _roles}): { "attack aircraft" };
                            default { "transport aircraft" };
                        };
                    };
                };
                private _near = [_pos] call ALIVE_fnc_taskGetNearestLocationName;
                private _time = [daytime, "HH:MM"] call BIS_fnc_timeToString;
                private _text = format ["Enemy %1 down near %2", _kind, _near];

                // Told to the sides hostile to it, by a broadcast each player filters for itself, so a
                // mission's remote-execution whitelist can't stop it.
                private _sides = [west, east, resistance] select { (_x getFriend _side) < 0.6 && {!(_x isEqualTo _side)} };
                ALiVE_c2istar_airLoss = [_sides, _time, _text];
                publicVariable "ALiVE_c2istar_airLoss";
                if (hasInterface) then { ALiVE_c2istar_airLoss call ALiVE_c2istar_fnc_showAirLoss };
                ["C2ISTAR air picture: %1 (%2) at %3, told %4", _text, _class, mapGridPosition _pos, _sides] call ALiVE_fnc_dump;
            };
        };

        // Enemy air attacks (#968): a man or ground vehicle killed by an enemy aircraft tells his own
        // side's players they're under air attack there, on the same Air Picture page. Once per 2 km
        // square every 5 minutes, so a strafing run is one line, not twenty. Kills only: a hit that
        // doesn't kill isn't reported.
        private _reportCAS = _logic getVariable ["reportEnemyAirAttack", true];
        if (_reportCAS isEqualType "") then { _reportCAS = (toLower _reportCAS) != "false" };
        if (isServer && {_reportCAS isEqualTo true}) then {
            ALiVE_c2istar_airAttackSeen = createHashMap;
            addMissionEventHandler ["EntityKilled", {
                params ["_unit", "_killer", "_instigator"];
                private _shooter = if (!isNull _instigator) then { vehicle _instigator } else { vehicle _killer };
                if (isNull _shooter || {!(_shooter isKindOf "Air")} || {_shooter isKindOf "ParachuteBase"}) exitWith {};
                if !(_unit isKindOf "CAManBase" || {_unit isKindOf "LandVehicle"} || {_unit isKindOf "StaticWeapon"}) exitWith {};
                private _victimSide = if (_unit isKindOf "CAManBase") then { side group _unit } else { [getNumber (configOf _unit >> "side")] call BIS_fnc_sideType };
                // A man just killed can already read as civilian; his class says whose he was.
                if !(_victimSide in [west, east, resistance]) then { _victimSide = [getNumber (configOf _unit >> "side")] call BIS_fnc_sideType };
                private _attackerSide = side group (if (!isNull _instigator) then { _instigator } else { _killer });
                if !(_victimSide in [west, east, resistance]) exitWith {};
                if ((_victimSide getFriend _attackerSide) >= 0.6) exitWith {};
                private _pos = getPosATL _unit;
                private _key = format ["%1_%2_%3", _victimSide, floor ((_pos select 0) / 2000), floor ((_pos select 1) / 2000)];
                if (time < (ALiVE_c2istar_airAttackSeen getOrDefault [_key, -1])) exitWith {};
                ALiVE_c2istar_airAttackSeen set [_key, time + 300];
                private _what = switch (true) do {
                    case (getNumber (configOf _shooter >> "isUav") == 1): { "an enemy drone" };
                    case (_shooter isKindOf "Helicopter"): { "an enemy helicopter" };
                    default { "enemy aircraft" };
                };
                private _text = format ["Friendly forces under attack from %1 near %2", _what, [_pos] call ALIVE_fnc_taskGetNearestLocationName];
                ALiVE_c2istar_airLoss = [[_victimSide], [daytime, "HH:MM"] call BIS_fnc_timeToString, _text];
                publicVariable "ALiVE_c2istar_airLoss";
                if (hasInterface) then { ALiVE_c2istar_airLoss call ALiVE_c2istar_fnc_showAirLoss };
                ["C2ISTAR air picture: %1 (%2 by %3) at %4", _text, typeOf _unit, typeOf _shooter, mapGridPosition _pos] call ALiVE_fnc_dump;
            }];
        };

        // Air situation (#968): each side with players is told when the air over the battle changes
        // hands, on the same Air Picture page. Every 30 s it counts the side's own armed aircraft in
        // the air and the enemy ones it knows about; a new state is said once it has held for a
        // minute, and an empty sky only after a minute and a half, so a single pass doesn't flap it.
        // Only what's spawned and seen counts, so it's honest about what the side can know. A side is
        // only told when an air commander (Military Air Tasking Order) serves a side hostile to it:
        // with no enemy air commander there is no air war to report.
        private _reportSky = _logic getVariable ["reportAirSituation", true];
        if (_reportSky isEqualType "") then { _reportSky = (toLower _reportSky) != "false" };
        if (isServer && {_reportSky isEqualTo true}) then {
            [_logic] spawn {
                params ["_logic"];
                private _fighterClass = createHashMap;   // class -> built for air-to-air (asked once per class)
                private _committed = createHashMap;   // side -> state said last
                private _candidate = createHashMap;   // side -> [state, checks it has held]
                private _words = createHashMapFromArray [
                    ["ours", "we hold air superiority"], ["theirs", "the enemy holds air superiority"],
                    ["contested", "the air is contested"], ["quiet", "the sky is clear of armed aircraft we know of"]
                ];
                // the sides the mission's air commanders fly for, from each one's faction
                private _atoSides = [];
                {
                    private _f = _x getVariable ["faction", "OPF_F"];
                    if (!isNil "ALiVE_fnc_factionCompilerResolveForModule") then {
                        private _r = [_x] call ALiVE_fnc_factionCompilerResolveForModule;
                        if (!isNil "_r" && {_r isEqualType ""} && {_r != ""}) then { _f = _r };
                    };
                    if (_f isEqualType "" && {_f != ""}) then { _atoSides pushBackUnique (_f call ALiVE_fnc_factionSide) };
                } forEach (allMissionObjects "ALiVE_mil_ato");
                ["C2ISTAR air picture: air commanders fly for %1", _atoSides] call ALiVE_fnc_dump;
                while {true} do {
                    sleep 30;
                    // Read each time, so a mission can switch it while running.
                    private _needsATO = _logic getVariable ["airSituationNeedsATO", true];
                    if (_needsATO isEqualType "") then { _needsATO = (toLower _needsATO) != "false" };
                    private _fightersOnly = ((toLower str (_logic getVariable ["airSituationAircraft", "all"])) find "fighters") >= 0;
                    private _air = vehicles select {
                        _x isKindOf "Air" && {!(_x isKindOf "ParachuteBase")} && {alive _x} && {((getPosATL _x) select 2) > 20}
                        && {count crew _x > 0} && {[_x] call ALIVE_fnc_isArmed}
                        && {!_fightersOnly || {_fighterClass getOrDefaultCall [typeOf _x, { _x isKindOf "Plane" && {"Fighter" in ([typeOf _x] call ALiVE_fnc_getAircraftRoles)} }, true]}}
                    };
                    {
                        private _side = _x;
                        if ((allPlayers findIf { side group _x isEqualTo _side }) >= 0
                            && {!_needsATO || {(_atoSides findIf { (_side getFriend _x) < 0.6 }) >= 0}}) then {
                            private _own = { side group (effectiveCommander _x) isEqualTo _side } count _air;
                            private _enemy = { private _s = side group (effectiveCommander _x); (_side getFriend _s) < 0.6 && {(_side knowsAbout _x) > 1} } count _air;
                            private _state = switch (true) do {
                                case (_own > 0 && {_enemy > 0}): { "contested" };
                                case (_own > 0): { "ours" };
                                case (_enemy > 0): { "theirs" };
                                default { "quiet" };
                            };
                            private _c = _candidate getOrDefault [_side, ["", 0]];
                            _c = if ((_c select 0) == _state) then { [_state, (_c select 1) + 1] } else { [_state, 1] };
                            _candidate set [_side, _c];
                            private _needed = [2, 3] select (_state == "quiet");
                            private _said = _committed getOrDefault [_side, "quiet"];
                            if ((_c select 1) >= _needed && {_state != _said}) then {
                                _committed set [_side, _state];
                                private _text = format ["Air situation: %1", _words get _state];
                                ALiVE_c2istar_airLoss = [[_side], [daytime, "HH:MM"] call BIS_fnc_timeToString, _text];
                                publicVariable "ALiVE_c2istar_airLoss";
                                if (hasInterface) then { ALiVE_c2istar_airLoss call ALiVE_c2istar_fnc_showAirLoss };
                                ["C2ISTAR air picture: %1 for %2 (%3 ours up, %4 enemy seen)", _text, _side, _own, _enemy] call ALiVE_fnc_dump;
                            };
                        };
                    } forEach [west, east, resistance];
                };
            };
        };

        if (hasInterface) then {
            ALiVE_c2istar_fnc_showAirLoss = {
                params ["_sides", "_time", "_text"];
                if !((side group player) in _sides) exitWith {};
                if !(player diarySubjectExists "ALiVE_AirPicture") then { player createDiarySubject ["ALiVE_AirPicture", "Air Picture"] };
                // one entry with every report, newest first, as on the Radio Log page: an entry per report filled the
                // diary's narrow list and cut each one short. The last 50 are kept
                if (isNil "ALiVE_c2istar_airLines") then { ALiVE_c2istar_airLines = [] };
                ALiVE_c2istar_airLines = ([format ["<font color='#B4B4B4'>%1</font> %2.", _time, _text]] + ALiVE_c2istar_airLines) select [0, 50];
                private _body = ALiVE_c2istar_airLines joinString "<br/>";
                private _rec = missionNamespace getVariable ["ALiVE_c2istar_airRecord", diaryRecordNull];
                if (isNull _rec || {!(missionNamespace getVariable ["ALiVE_c2istar_airOwner", objNull] isEqualTo player)}) then {
                    ALiVE_c2istar_airRecord = player createDiaryRecord ["ALiVE_AirPicture", ["Air Picture", _body]];
                    ALiVE_c2istar_airOwner = player;
                } else {
                    player setDiaryRecordText [["ALiVE_AirPicture", _rec], ["Air Picture", _body]];
                };
                [localize "STR_ALIVE_C2ISTAR", format ["Air Picture\n%1", _text], true] call ALIVE_fnc_sendHint;
            };
            "ALiVE_c2istar_airLoss" addPublicVariableEventHandler { (_this select 1) call ALiVE_c2istar_fnc_showAirLoss };
        };

        // The server sends one sequence per coherent change. Draw immediately after reconstruction.
        // In "side" mode a player sees
        // the lines of their own and friendly sides, "all" every side's, "off" none. A logged-in admin sees every
        // side's unless it is off. "tablet" (#1270): nothing on the main map or any other map; the whole front is
        // drawn on the Commander's tablet maps only (sup_command attaches the handler below), with the "side" rule
        ALiVE_c2istar_frontShow = toLower format ["%1", _logic getVariable ["frontLineShow", "side"]];
        // how the front looks, set by the mission maker (Jman 11 Dec), read once on the server and sent to every
        // player and War Room as ALiVE_frontStyle: [line width in screen pixels, line minimum width in metres, line
        // opacity, own ground opacity (0 = no shading), enemy ground "Hatched"/"Filled"/"None", enemy ground opacity,
        // show the previous line, previous line opacity, show attack arrows, arrow opacity, territory cell in metres,
        // groups bend the front, group force (a squad of 10 against an objective), update interval in seconds, smallest
        // pocket in cells, smallest force to bend the front in men, cluster radius in metres, group reach in metres,
        // armour weight in men per tank].
        // The drawn width is the larger of the pixels on screen and the metres at the map's zoom
        if (isServer) then {
            private _num = {
                params ["_key", "_def", "_lo", "_hi"];
                private _v = _logic getVariable [_key, _def];
                if (_v isEqualType "") then { _v = if (_v == "") then { _def } else { parseNumber _v } };
                if !(_v isEqualType 0) then { _v = _def };
                (_v max _lo) min _hi
            };
            private _bool = {
                params ["_key"];
                private _v = _logic getVariable [_key, true];
                if (_v isEqualType "") then { _v = (toLower _v) != "false" };
                _v isEqualTo true
            };
            private _enemy = switch (toLower format ["%1", _logic getVariable ["frontEnemyStyle", "hatched"]]) do { case "filled": {"Filled"}; case "none": {"None"}; default {"Hatched"} };
            ALiVE_frontStyle = [
                ["frontLineWidth", 4, 1, 20] call _num, ["frontLineMinWidth", 30, 0, 500] call _num, ["frontLineAlpha", 0.5, 0, 1] call _num,
                ["frontOwnAlpha", 0.3, 0, 1] call _num, _enemy, ["frontEnemyAlpha", 0.5, 0, 1] call _num,
                ["frontPrevShow"] call _bool, ["frontPrevAlpha", 0.35, 0, 1] call _num,
                ["frontArrowsShow"] call _bool, ["frontArrowsAlpha", 0.6, 0, 1] call _num,
                ["frontCellSize", 200, 100, 1000] call _num,
                ["frontGroupsBend"] call _bool, ["frontGroupForce", 0.25, 0, 1] call _num,
                ["frontInterval", 60, 15, 600] call _num, round (["frontMinPocket", 4, 0, 100] call _num),
                round (["frontMinMen", 20, 4, 200] call _num),
                ["frontClusterRadius", 300, 50, 1000] call _num, ["frontGroupReach", 1000, 200, 3000] call _num, ["frontArmourWeight", 8, 0, 20] call _num,
                ["single", "twosided"] select ((toLower format ["%1", _logic getVariable ["frontLineStyle", "single"]]) == "twosided")
            ];
            publicVariable "ALiVE_frontStyle";
            // the sector display draws ALiVE's sector grid over the same ground as the front shading (11 Dec)
            if (!(ALiVE_c2istar_frontShow in ["off", "tablet"]) && {(toLower format ["%1", _logic getVariable ["displayMilitarySectors", false]]) == "true"}) then {
                diag_log "ALiVE C2ISTAR: the front line map and Military Map Sectors are both on and both draw over the same ground, so the map is hard to read. Set Military Map Sectors to off to use the front line map.";
            };
            // the map draws only Frontline commanders' lines: say so when none is, a couple of minutes in (AS 12 Dec)
            if (ALiVE_c2istar_frontShow != "off") then {
                [] spawn {
                    sleep 120;
                    if (((missionNamespace getVariable ["OPCOM_INSTANCES", []]) findIf { ([_x, "controltype", ""] call ALiVE_fnc_HashGet) == "frontline" }) < 0) then {
                        diag_log "ALiVE C2ISTAR: the front line map is on but no AI Commander is set to Frontline, so it has nothing to draw. Set an AI Commander's Commander Type to Frontline, or the front line map to off";
                    };
                };
            };
            if (!(ALiVE_c2istar_frontShow in ["off", "tablet"]) && {(format ["%1", _logic getVariable ["displayTraceGrid", "None"]]) != "None"}) then {
                diag_log "ALiVE C2ISTAR: the front line map and the T.R.A.C.E. System are both on and both shade the same ground, so the map is hard to read. Set the T.R.A.C.E. System to None to use the front line map.";
            };
        };
        if (hasInterface && {ALiVE_c2istar_frontShow != "off"}) then {
            ALiVE_c2istar_fnc_decodeFront = {
                // Called only by the scheduled worker. The queue head stays in place until fully decoded.
                params ["_baseSequence", "_targetSequence", "_sourceRevision", "_payload"];
                private _previous = ALiVE_c2istar_frontPublication;
                private _replaceRange = {
                    params ["_before", "_patch"];
                    if (_patch isEqualTo []) exitWith { _before };
                    _patch params ["_start", "_removeCount", "_insert"];
                    // A complete replacement already is the immutable target vector.
                    if (_start == 0 && {_removeCount == count _before}) exitWith { _insert };
                    private _tail = _start + _removeCount;
                    private _reconstructed = [];
                    {
                        _x params ["_source", "_first", "_end"];
                        for "_offset" from _first to (_end - 1) step 192 do {
                            _reconstructed append (_source select [_offset, 192 min (_end - _offset)]);
                            call _checkpoint;
                        };
                    } forEach [[_before, 0, _start], [_insert, 0, count _insert], [_before, _tail, count _before]];
                    _reconstructed
                };
                private _next = if (_baseSequence == 0) then {
                    [_targetSequence, _sourceRevision, _payload select 0, _payload select 1]
                } else {
                    _payload params ["_timestamp", "_cellSize", "_runs", "_attacks", "_edgePatch", "_rows"];
                    private _territory = _previous select 2;
                    private _oldEdges = _territory select 4;
                    private _edges = _oldEdges;
                    if (_edgePatch isNotEqualTo []) then {
                        _edges = [];
                        {
                            _x params ["_side", "_patch"];
                            private _index = _oldEdges findIf { (_x select 0) == _side };
                            private _coordinates = if (_index < 0) then { [] } else { _oldEdges select _index select 1 };
                            _edges pushBack [_side, [_coordinates, _patch] call _replaceRange];
                        } forEach (_edgePatch select 0);
                    };
                    [_targetSequence, _sourceRevision, [
                        _timestamp, _cellSize, [_territory select 2, _runs] call _replaceRange,
                        [_territory select 3, _attacks] call _replaceRange, _edges
                    ], [_previous select 3, _rows] call _replaceRange]
                };
                isNil {
                    if (_workEpoch == ALiVE_c2istar_frontEpoch) then {
                        ALiVE_c2istar_frontPublication = _next;
                        ALiVE_c2istar_frontInbox deleteAt 0;
                        ALiVE_c2istar_frontRequested = true;
                    };
                    true
                };
            };

            ALiVE_c2istar_fnc_prepareFrontBand = {
                params ["_w", "_draw", "_nextGrid", "_frontStyle"];
                private _band = [_w, _draw, []];
                private _twoSided = (_frontStyle param [19, "single"]) == "twosided";
                _nextGrid params ["_gCell", "_gW", "_gOwn"];
                private _gSides = if (_twoSided) then { private _v = values _gOwn; _v arrayIntersect _v } else { [] };
                private _fnc_ownAt = {
                    params ["_px", "_py"];
                    if (_gCell <= 0) exitWith { "" };
                    _gOwn getOrDefault [(floor (_py / _gCell - 0.5)) * _gW + floor (_px / _gCell - 0.5), ""]
                };
                {
                    if (_forEachIndex mod 2 == 1) then { call _checkpoint };
                    _x params ["_pts", "_rgba", ["_sdL", ""], ["_acrL", []]];
                    if (count _acrL != count _pts) then { _acrL = [] };
                    // points that bend the line by less than a quarter of the band's width are left out: the band
                    // looks the same with about half the pieces (AS 11 Dec: the band was 45% of the triangles)
                    if (count _pts > 2) then {
                        // a closed loop (a pocket) keeps its roundness: there the tolerance is also at most half a
                        // percent of the loop's length (AS 11 Dec: small pockets came out with 5 or 6 corners)
                        private _tol = _w * 0.5;
                        if ((_pts select 0) isEqualTo (_pts select (count _pts - 1))) then {
                            private _per = 0; for "_i" from 0 to (count _pts - 2) do { if (_i mod 16 == 15) then { call _checkpoint }; _per = _per + ((_pts select _i) distance2D (_pts select (_i + 1))) };
                            _tol = _tol min (_per * 0.005);
                        };
                        private _kept = [_pts select 0]; private _keptA = [_acrL param [0, ""]];
                        for "_i" from 1 to (count _pts - 2) do {
                            if (_i mod 4 == 0) then { call _checkpoint };
                            private _a = _kept select (count _kept - 1); private _p = _pts select _i; private _b = _pts select (_i + 1);
                            private _dx = (_b select 0) - (_a select 0); private _dy = (_b select 1) - (_a select 1);
                            private _l = sqrt (_dx * _dx + _dy * _dy);
                            private _off = if (_l < 0.001) then { 0 } else { abs (_dx * ((_a select 1) - (_p select 1)) - ((_a select 0) - (_p select 0)) * _dy) / _l };
                            if (_off > _tol) then { _kept pushBack _p; _keptA pushBack (_acrL param [_i, ""]) };
                        };
                        _kept pushBack (_pts select (count _pts - 1)); _keptA pushBack (_acrL param [count _pts - 1, ""]);
                        _pts = _kept;
                        if (_acrL isNotEqualTo []) then { _acrL = _keptA };
                    };
                    private _c = count _pts;
                    if (_c >= 2) then {
                        private _lft = []; private _rgt = [];
                        for "_i" from 0 to (_c - 1) do {
                            if (_i mod 4 == 0) then { call _checkpoint };
                            private _p = _pts select _i;
                            private _a = _pts select ((_i - 1) max 0); private _b = _pts select ((_i + 1) min (_c - 1));
                            private _dx = (_b select 0) - (_a select 0); private _dy = (_b select 1) - (_a select 1);
                            private _len = sqrt (_dx * _dx + _dy * _dy) max 0.001;
                            private _nx = -_dy / _len * _w; private _ny = _dx / _len * _w;
                            _lft pushBack [(_p select 0) + _nx, (_p select 1) + _ny, 0];
                            _rgt pushBack [(_p select 0) - _nx, (_p select 1) - _ny, 0];
                        };
                        // two-sided (Spyder, 11 Dec): the band split down the middle, the half on the line's own ground
                        // in its colour and the half across in the colour of the side holding the ground there. Which
                        // way is its own ground is found by looking a cell and a bit to each side of the line
                        private _own = 1; private _across = [];
                        if (_twoSided && {_acrL isNotEqualTo []}) then {
                            // from the server: own ground on the left, the side across at each point
                            { _across pushBack [_x, _sdL]; if (_forEachIndex mod 16 == 15) then { call _checkpoint } } forEach _acrL;
                        };
                        if (_twoSided && {_across isEqualTo []} && {_gCell > 0}) then {
                            private _votes = 0;
                            for "_i" from 0 to (_c - 1) do {
                                if (_i mod 4 == 0) then { call _checkpoint };
                                private _p = _pts select _i;
                                private _ux = ((_lft select _i select 0) - (_p select 0)) / _w; private _uy = ((_lft select _i select 1) - (_p select 1)) / _w;
                                // a cell and a bit out first; where that square is cut by the front or the coast (no
                                // whole square there), two and three cells out (Camp Tempest on Stratis, 11 Dec)
                                private _sa = ""; private _sb = "";
                                {
                                    private _d = _gCell * _x;
                                    if (_sa == "") then { _sa = [(_p select 0) + _ux * _d, (_p select 1) + _uy * _d] call _fnc_ownAt };
                                    if (_sb == "") then { _sb = [(_p select 0) - _ux * _d, (_p select 1) - _uy * _d] call _fnc_ownAt };
                                } forEach [1.2, 2.2, 3.2];
                                if (_sa == _sdL) then { _votes = _votes + 1 };
                                if (_sb == _sdL) then { _votes = _votes - 1 };
                                _across pushBack [_sb, _sa];
                            };
                            if (_votes < 0) then { _own = -1 };
                        };
                        private _mid = [];
                    { _mid pushBack [_x select 0, _x select 1, 0]; if (_forEachIndex mod 16 == 15) then { call _checkpoint } } forEach _pts;
                        // in pieces of 32 stretches, each with its bounds, so a frame draws only the pieces in view
                        for "_i0" from 0 to (_c - 2) step 32 do {
                            private _i1 = (_i0 + 31) min (_c - 2);
                            private _bb = [1e9, 1e9, -1e9, -1e9];
                            for "_i" from _i0 to (_i1 + 1) do {
                                if (_i mod 4 == 0) then { call _checkpoint };
                                { _bb = [(_bb select 0) min (_x select 0), (_bb select 1) min (_x select 1), (_bb select 2) max (_x select 0), (_bb select 3) max (_x select 1)] } forEach [_lft select _i, _rgt select _i];
                            };
                            if (_twoSided && {_across isNotEqualTo []}) then {
                                // own half, then the half across in the colour most of this piece has across from it
                                private _ownE = [_rgt, _lft] select (_own > 0); private _accE = [_lft, _rgt] select (_own > 0);
                                private _cnt = createHashMap;
                                for "_i" from _i0 to (_i1 + 1) do {
                                    if (_i mod 4 == 0) then { call _checkpoint };
                                    private _s = (_across select _i) select ([1, 0] select (_own > 0));
                                    if (_s != "" && {_s != _sdL}) then { _cnt set [_s, (_cnt getOrDefault [_s, 0]) + 1] };
                                };
                                private _bs = ""; private _bn = 0; { if (_y > _bn) then { _bn = _y; _bs = _x } } forEach _cnt;
                                // none found (a pocket on the coast has no whole square across from it, Camp Tempest on
                                // Stratis, 11 Dec): the other side, when the map holds only one other side
                                if (_bs == "") then {
                                    private _oth = _gSides - [_sdL, ""];
                                    if (count _oth == 1) then { _bs = _oth select 0 };
                                };
                                // each half in its side's colour darkened by 30%, at the Line Opacity setting, so a
                                // red half shows against hatched enemy ground and the map still shows through
                                // (AS 11 Dec: overlays stay half see-through, the contrast comes from the colour)
                                private _fnc_dark = { params ["_c"]; [(_c select 0) * 0.7, (_c select 1) * 0.7, (_c select 2) * 0.7, _rgba select 3] };
                                private _rgbA = [_rgba] call _fnc_dark;
                                private _rgbB = +_rgbA;
                                if (_bs != "") then {
                                    _rgbB = [[switch (_bs) do { case "WEST": {west}; case "EAST": {east}; case "GUER": {resistance}; default {civilian} }, false] call BIS_fnc_sideColor] call _fnc_dark;
                                };
                                {
                                    _x params ["_edge", "_col"];
                                    private _tri = [];
                                    for "_i" from _i0 to _i1 do {
                                        if (_i mod 4 == 0) then { call _checkpoint };
                                        _tri append [_mid select _i, _edge select _i, _mid select (_i + 1), _edge select _i, _edge select (_i + 1), _mid select (_i + 1)];
                                    };
                                    (_band select 2) pushBack [[_tri, _col, "#(rgb,1,1,1)color(1,1,1,1)"], _bb];
                                } forEach [[_ownE, _rgbA], [_accE, _rgbB]];
                            } else {
                                private _tri = [];
                                for "_i" from _i0 to _i1 do {
                                    if (_i mod 4 == 0) then { call _checkpoint };
                                    _tri append [_lft select _i, _rgt select _i, _lft select (_i + 1), _rgt select _i, _rgt select (_i + 1), _lft select (_i + 1)];
                                };
                                (_band select 2) pushBack [[_tri, _rgba, "#(rgb,1,1,1)color(1,1,1,1)"], _bb];
                            };
                        };
                    };
                } forEach _draw;
                _band
            };

            // A control may pan across a tile edge without changing its zoom. Keep a
            // conservative set of nearby inputs. Always recheck them against the real view.
            // The original batch bounds and common intersection stay unchanged.
            ALiVE_c2istar_fnc_nearFront = {
                params ["_viewport", "_fill", "_sections", "_bands", "_attacks"];
                _viewport params ["_left", "_bottom", "_right", "_top"];
                private _width = _right - _left;
                private _height = _top - _bottom;
                private _margin = 0.12 * (_width max _height);
                private _west = _left - _margin;
                private _east = _right + _margin;
                private _south = _bottom - _margin;
                private _north = _top + _margin;
                private _nearSections = _sections select {
                    (_x select 2) >= _west && {(_x select 0) <= _east} && {(_x select 3) >= _south} && {(_x select 1) <= _north}
                };
                private _intersects = {
                    private _bounds = _x select 1;
                    (_bounds select 2) >= _west && {(_bounds select 0) <= _east} && {(_bounds select 3) >= _south} && {(_bounds select 1) <= _north}
                };
                private _nearFill = _fill select _intersects;
                private _layers = [_bands, _attacks] apply {
                    private _groups = [];
                    {
                        if (call _intersects) then {
                            private _pieces = (_x select 2) select _intersects;
                            if (_pieces isNotEqualTo []) then {
                                _groups pushBack [_x select 0, _x select 1, _pieces, _x select 3];
                            };
                        };
                    } forEach _x;
                    _groups
                };
                [_west, _south, _east, _north, _nearFill, _nearSections, _layers select 0, _layers select 1]
            };

            // Use the same clip tests for scheduled preparation and an immediate pan.
            ALiVE_c2istar_fnc_frontSelection = {
                params ["_viewport", "_fill", "_sections", "_previousLines", "_draw", "_bands", "_attacks", "_scheduled"];
                _viewport params ["_vx0", "_vy0", "_vx1", "_vy1"];
                private _nTri = 0;
                private _nTile = 0;
                private _visibleFill = [];
                private _visibleTriangles = [];
                {
                    if (_scheduled && {_forEachIndex mod 4 == 3}) then { call _checkpoint }; _x params ["_d", "_bb"];
                    if ((_bb select 2) >= _vx0 && {(_bb select 0) <= _vx1} && {(_bb select 3) >= _vy0} && {(_bb select 1) <= _vy1}) then {
                        _visibleFill pushBack _d; _nTri = _nTri + count (_d select 0) / 3; _nTile = _nTile + 1;
                    };
                } forEach _fill;
                // A complete world view can submit the existing, flat dash list directly.
                // Otherwise cull full straight sections with the original padding.
                private _padding = ((_vx1 - _vx0) max (_vy1 - _vy0)) * 0.02;
                private _visibleHistory = [];
                if (_vx0 <= 0 && {_vy0 <= 0} && {_vx1 >= worldSize} && {_vy1 >= worldSize}) then {
                    _visibleHistory = [_previousLines];
                } else {
                    if (_scheduled) then {
                        {
                            if (_forEachIndex mod 4 == 3) then { call _checkpoint }; _x params ["_left", "_bottom", "_right", "_top", "_dashes"];
                            if (_right >= _vx0 - _padding && {_left <= _vx1 + _padding} && {_top >= _vy0 - _padding} && {_bottom <= _vy1 + _padding}) then {
                                _visibleHistory pushBack _dashes;
                            };
                        } forEach _sections;
                    } else {
                        private _west = _vx0 - _padding;
                        private _south = _vy0 - _padding;
                        private _east = _vx1 + _padding;
                        private _north = _vy1 + _padding;
                        _visibleHistory = (_sections select {
                            (_x select 2) >= _west && {(_x select 0) <= _east} && {(_x select 3) >= _south} && {(_x select 1) <= _north}
                        }) apply { _x select 4 };
                    };
                };
                if (_draw isNotEqualTo []) then {
                    // Fully visible batches use one submission. A clipped batch keeps the
                    // original visibility test and ordering for each of its constituent pieces.
                    {
                        private _countBand = _forEachIndex == 0;
                        {
                            if (_scheduled && {_forEachIndex mod 4 == 3}) then { call _checkpoint }; _x params ["_command", "_bounds", "_pieces", "_common"];
                            _bounds params ["_left", "_bottom", "_right", "_top"];
                            if (_right >= _vx0 && {_left <= _vx1} && {_top >= _vy0} && {_bottom <= _vy1}) then {
                                // A nearby subset may contain one piece of a larger batch.
                                if ((_common select 0) <= _vx1 && {(_common select 2) >= _vx0} && {(_common select 1) <= _vy1} && {(_common select 3) >= _vy0}) then {
                                    _visibleTriangles pushBack _command;
                                    if (_countBand) then { _nTri = _nTri + count (_command select 0) / 3 };
                                } else {
                                    if (_scheduled) then {
                                        {
                                            if (_forEachIndex mod 4 == 3) then { call _checkpoint }; _x params ["_piece", "_box"];
                                            if ((_box select 2) >= _vx0 && {(_box select 0) <= _vx1} && {(_box select 3) >= _vy0} && {(_box select 1) <= _vy1}) then {
                                                _visibleTriangles pushBack _piece;
                                                if (_countBand) then { _nTri = _nTri + count (_piece select 0) / 3 };
                                            };
                                        } forEach _pieces;
                                    } else {
                                        private _visible = _pieces select {
                                            private _box = _x select 1;
                                            (_box select 2) >= _vx0 && {(_box select 0) <= _vx1} && {(_box select 3) >= _vy0} && {(_box select 1) <= _vy1}
                                        };
                                        _visibleTriangles append (_visible apply {
                                            private _piece = _x select 0;
                                            if (_countBand) then { _nTri = _nTri + count (_piece select 0) / 3 };
                                            _piece
                                        });
                                    };
                                };
                            };
                        } forEach _x;
                    } forEach [_bands, _attacks];
                };
                [_viewport, _visibleFill, _visibleHistory, _visibleTriangles, _nTri, _nTile]
            };

            // The normal sender flattens rows in ascending order. For out-of-order
            // legacy runs, merge small sorted blocks with bounded checkpoints.
            ALiVE_c2istar_fnc_frontOrder = {
                params ["_keys"];
                private _blocks = [];
                for "_start" from 0 to (count _keys - 1) step 128 do {
                    private _block = _keys select [_start, 128 min (count _keys - _start)];
                    _block sort true;
                    _blocks pushBack _block;
                    call _checkpoint;
                };
                while {count _blocks > 1} do {
                    private _mergedBlocks = [];
                    for "_pair" from 0 to (count _blocks - 1) step 2 do {
                        private _left = _blocks select _pair;
                        private _right = _blocks param [_pair + 1, []];
                        private _leftIndex = 0;
                        private _rightIndex = 0;
                        private _merged = [];
                        while {_leftIndex < count _left || {_rightIndex < count _right}} do {
                            if (_rightIndex >= count _right || {_leftIndex < count _left && {(_left select _leftIndex) <= (_right select _rightIndex)}}) then {
                                _merged pushBack (_left select _leftIndex);
                                _leftIndex = _leftIndex + 1;
                            } else {
                                _merged pushBack (_right select _rightIndex);
                                _rightIndex = _rightIndex + 1;
                            };
                            if (count _merged mod 16 == 0) then { call _checkpoint };
                        };
                        _mergedBlocks pushBack _merged;
                    };
                    _blocks = _mergedBlocks;
                };
                _blocks param [0, []]
            };

            // Merge only adjacent draws with identical material. Keep each original command
            // for exact per-piece culling when the viewport cuts through a batch.
            ALiVE_c2istar_fnc_frontBatches = {
                params ["_pieces"];
                private _batches = [];
                private _vertices = [];
                private _bounds = [];
                private _children = [];
                private _commonBounds = [];
                private _material = [];
                {
                    _x params ["_command", "_box"];
                    _command params ["_points", "_colour", "_texture"];
                    if (_children isEqualTo [] || {count _vertices + count _points > 192} || {_material isNotEqualTo [_colour, _texture]}) then {
                        _vertices = [];
                        _children = [];
                        _bounds = +_box;
                        _commonBounds = +_box;
                        _material = [_colour, _texture];
                        _batches pushBack [[_vertices, _colour, _texture], _bounds, _children, _commonBounds];
                    } else {
                        _commonBounds set [0, (_commonBounds select 0) max (_box select 0)];
                        _commonBounds set [1, (_commonBounds select 1) max (_box select 1)];
                        _commonBounds set [2, (_commonBounds select 2) min (_box select 2)];
                        _commonBounds set [3, (_commonBounds select 3) min (_box select 3)];
                        _bounds set [0, (_bounds select 0) min (_box select 0)];
                        _bounds set [1, (_bounds select 1) min (_box select 1)];
                        _bounds set [2, (_bounds select 2) max (_box select 2)];
                        _bounds set [3, (_bounds select 3) max (_box select 3)];
                    };
                    _vertices append _points;
                    _children pushBack _x;
                    if (_forEachIndex mod 4 == 3) then { call _checkpoint };
                } forEach _pieces;
                _batches
            };

            ALiVE_c2istar_fnc_buildFront = {
                private _playerSide = side group player;
                private _tabletOnly = ALiVE_c2istar_frontShow == "tablet";
                private _showAllSides = ALiVE_c2istar_frontShow == "all" || {(call BIS_fnc_admin) > 0};
                private _frontStyle = +(missionNamespace getVariable ["ALiVE_frontStyle", []]);
                // Broadcasts, reopening the map and polling all consume the same complete publication.
                // Retain the newest sequence across late deliveries. Older servers still send the two arrays.
                private _incoming = if (isServer || {isNil "ALiVE_frontMapProtocol"}) then {
                    missionNamespace getVariable ["ALiVE_frontMapPublished", []]
                } else { [] };
                private _accepted = missionNamespace getVariable ["ALiVE_c2istar_frontPublication", []];
                if (count _incoming == 4 && {(_incoming select 0) > (_accepted param [0, 0])}) then {
                    _accepted = _incoming;
                    ALiVE_c2istar_frontPublication = _accepted;
                };
                private _frontLines = if (_accepted isEqualTo []) then { if (isNil "ALiVE_frontMapProtocol") then { missionNamespace getVariable ["ALiVE_frontLines", []] } else { [] } } else { _accepted select 3 };
                private _territory = if (_accepted isEqualTo []) then { if (isNil "ALiVE_frontMapProtocol") then { missionNamespace getVariable ["ALiVE_frontTerritory", []] } else { [] } } else { _accepted select 2 };
                _territory params [["_time", 0], ["_cell", 0], ["_runs", []], ["_attacks", []], ["_edgeTris", []]];
                private _frontSides = [west, east, resistance, civilian];
                private _friendlySides = _frontSides select { _x == _playerSide || {[_playerSide, _x] call BIS_fnc_sideIsFriendly} };
                private _sideColors = _frontSides apply { [_x, false] call BIS_fnc_sideColor };
                private _groundColors = ["ColorWEST", "ColorEAST", "ColorGUER", "ColorBlack"] apply {
                    getArray (configFile >> "CfgMarkerColors" >> _x >> "color")
                };

                // Only a complete value match can skip the render checks. The cache holds resolved colors,
                // so any config expressions still need evaluating, even when their text hasn't changed.
                private _previousInputs = missionNamespace getVariable ["ALiVE_c2istar_frontCompletedInputs", []];
                if (_groundColors isNotEqualTo (_previousInputs param [0, []])) then {
                    _groundColors = _groundColors apply {
                        _x apply { if (_x isEqualType "") then { call compile _x } else { _x } }
                    };
                };
                private _viewInputs = [_playerSide, _showAllSides, _frontStyle, _friendlySides, _sideColors, _tabletOnly];
                private _sequence = _accepted param [0, 0];
                private _currentBand = missionNamespace getVariable ["ALiVE_c2istar_frontBand", [-1, [], []]];
                private _requestedWidth = missionNamespace getVariable ["ALiVE_c2istar_frontWidth", ((_frontStyle param [1, 30]) / 2) max 0.01];
                private _zoomChanged = _requestedWidth != (_currentBand select 0);
                private _widthReady = !_zoomChanged || {
                    (missionNamespace getVariable ["ALiVE_c2istar_frontZoomViews", []]) findIf { ((_x select 0) select 0) == _requestedWidth } >= 0
                };
                if (_widthReady && {[_groundColors, _viewInputs, _frontLines, _cell, _runs, _attacks, _edgeTris] isEqualTo _previousInputs}) exitWith {
                    isNil { if (_workEpoch == ALiVE_c2istar_frontEpoch) then { ALiVE_c2istar_frontDisplayed = _sequence }; true };
                };
                call _checkpoint;

                // Project line fields from a private copy. In-place edits must stay detectable on the next poll.
                private _savedLines = _previousInputs param [2, []];
                if (_frontLines isNotEqualTo _savedLines) then { _savedLines = if (_accepted isEqualTo []) then { +_frontLines } else { _frontLines } };
                _frontStyle params [["_wPx", 4], ["_wM", 30], ["_lineA", 0.5], ["_ownA", 0.3], ["_enemyStyle", "Hatched"], ["_enemyA", 0.5], ["_prevShow", true], ["_prevA", 0.35], ["_arrowShow", true], ["_arrowA", 0.6]];
                private _shadingInputs = [_cell, _runs, _edgeTris, _playerSide, _friendlySides, _ownA, _enemyStyle, _enemyA, _groundColors, _sideColors];
                private _shadingChanged = _shadingInputs isNotEqualTo (missionNamespace getVariable ["ALiVE_c2istar_frontShadingInputs", []]);

                // Objective IDs and timestamps are metadata. Keep the ordered lines, history and opposing-side cues.
                private _lineRows = [];
                {
                    _lineRows pushBack [_x select 0, _x select 1, _x select 2, _x param [5, []], _x param [6, []]];
                    if (_forEachIndex mod 8 == 7) then { call _checkpoint };
                } forEach _savedLines;
                private _lineInputs = [_lineRows, _showAllSides, _lineA, _prevShow, _prevA, _frontStyle param [19, "single"]];
                private _arrowInputs = [_attacks, _showAllSides, _arrowShow, _arrowA];
                // Layer dependencies are separate. Neither a contour movement nor a tile colour changes a line.
                private _overlayView = [_friendlySides, +_sideColors];
                _lineInputs append [_overlayView, _tabletOnly];
                _arrowInputs append [_overlayView, _cell > 0];
                private _previousShading = missionNamespace getVariable ["ALiVE_c2istar_frontShadingInputs", []];
                private _gridChanged = isNil "ALiVE_c2istar_frontRectangles" || {_cell != (_previousShading param [0, -1]) || {_runs isNotEqualTo (_previousShading param [1, []])}};
                // The Draw handler also samples ownership for two-sided bands. Refresh the outer
                // array identity on grid changes while retaining unaffected commander geometry.
                private _refreshBand = _gridChanged && {(_lineInputs select 5) == "twosided"};
                private _linesChanged = _refreshBand || {_lineInputs isNotEqualTo (missionNamespace getVariable ["ALiVE_c2istar_frontLineInputs", []])};
                private _arrowsChanged = _arrowInputs isNotEqualTo (missionNamespace getVariable ["ALiVE_c2istar_frontArrowInputs", []]);
                call _checkpoint;
                private _nextDraw = missionNamespace getVariable ["ALiVE_c2istar_frontDraw", []];
                private _nextGrid = missionNamespace getVariable ["ALiVE_c2istar_frontGrid", [0, 0, createHashMap]];
                private _nextMarkers = [];
                private _nextPreviousLines = [];
                private _nextCommanders = createHashMap;
                private _nextFill = [];
                private _nextTiles = createHashMap;
                private _nextArrows = [];
                private _rects = missionNamespace getVariable ["ALiVE_c2istar_frontRectangles", []];
                private _mergeCells = createHashMap;
                private _cellKeys = [];
                private _ordered = true;
                private _removeMarkers = [];
                private _createMarkers = [];
                private _nextHistory = [];
                private _retainedMarkers = createHashMap;
                private _updatedPaths = [];
                private _updatedAnchors = [];
                private _updatedColours = [];
                if (_linesChanged) then {
                    private _oldCommanders = missionNamespace getVariable ["ALiVE_c2istar_frontCommanders", createHashMap];

                    private _activeIDs = _frontLines apply { _x select 0 };
                    {
                        if !(_x in _activeIDs) then {
                            _removeMarkers append ((_oldCommanders get _x) select 1);
                        };
                    } forEach (keys _oldCommanders);
                    _nextDraw = [];
                    private _lineStyle = _lineInputs select [1];
                    {
                        _x params ["_id", "_sideText", "_lines"];
                        private _commanderInputs = [_lineRows select _forEachIndex, _lineStyle];
                        private _entry = _oldCommanders getOrDefault [_id, []];
                        if ((_entry param [0, []]) isNotEqualTo _commanderInputs) then {
                            _removeMarkers append (_entry param [1, []]);
                            private _previousNames = _entry param [1, []];
                            private _previousRow = (_entry param [0, []]) param [0, []];
                            _entry = [_commanderInputs, [], [], [], []];
                            // per line, the side across from it at each point (the server turns each line so its own ground is
                            // on its left)
                            private _acrs = _x param [6, []];
                            private _side = switch (_sideText) do { case "WEST": {west}; case "EAST": {east}; case "GUER": {resistance}; default {civilian} };
                            if (_showAllSides || {_side in _friendlySides}) then {
                                private _colour = switch (_sideText) do { case "WEST": {"ColorWEST"}; case "EAST": {"ColorEAST"}; case "GUER": {"ColorGUER"}; default {"ColorBlack"} };
                                {
                                    if (count _x >= 2) then {
                                    // Native markers appear on every map. The tablet draws the band itself.
                                    if (!_tabletOnly) then {
                                        private _name = format ["ALiVE_front_%1_%2", _id, _forEachIndex];
                                        private _previousLine = (_previousRow param [2, []]) param [_forEachIndex, []];
                                        private _existingMarker = _name in _previousNames && {markerShape _name == "POLYLINE"};
                                        if (_existingMarker) then {
                                            _retainedMarkers set [_name, true];
                                            if ((_previousRow select 1) != _sideText) then { _updatedColours pushBack [_name, _colour] };
                                            if ((_previousLine param [0, []]) isNotEqualTo (_x select 0)) then { _updatedAnchors pushBack [_name, _x select 0] };
                                        };
                                        if (!_existingMarker || {_previousLine isNotEqualTo _x}) then {
                                            private _flat = [];
                                            {
                                                _flat append [_x select 0, _x select 1];
                                                if (_forEachIndex mod 16 == 15) then { call _checkpoint };
                                            } forEach _x;
                                            if (_existingMarker) then {
                                                _updatedPaths pushBack [_name, _flat];
                                            } else {
                                                _createMarkers pushBack [_name, _x select 0, _flat, _colour];
                                            };
                                        };
                                        (_entry select 1) pushBack _name;
                                    };
                                    call _checkpoint;
                                        // the thick band drawn over it on the main map (below), half see-through so the map,
                                        // objectives and markers show under it (Jman 11 Dec)
                                        private _rgba = +(_sideColors select (_frontSides find _side));
                                        _rgba set [3, _lineA];
                                        // the runs [first point, side] spread back out to one side per point
                                        private _rA = _acrs param [_forEachIndex, []]; private _pA = [];
                                        if (_rA isNotEqualTo []) then {
                                            private _cx = count _x;
                                            { _x params ["_s0", "_sd0"]; private _s1 = (_rA param [_forEachIndex + 1, [_cx]]) select 0; for "_q" from _s0 to (_s1 - 1) do { _pA pushBack _sd0; if (_q mod 16 == 15) then { call _checkpoint } } } forEach _rA;
                                        };
                                        (_entry select 2) pushBack [_x, _rgba, _sideText, _pA];
                                    };
                                } forEach _lines;
                                // the line before the last change, pale grey and dashed (60 m dashes, 40 m gaps)
                                {
                                    for "_i" from 0 to (count _x - 2) do {
                                        private _p0 = _x select _i; private _p1 = _x select (_i + 1);
                                        private _len = _p0 distance2D _p1;
                                        private _dx = ((_p1 select 0) - (_p0 select 0)) / (_len max 0.01); private _dy = ((_p1 select 1) - (_p0 select 1)) / (_len max 0.01);
                                    private _dashes = [];
                                    (_entry select 4) pushBack [
                                        (_p0 select 0) min (_p1 select 0), (_p0 select 1) min (_p1 select 1),
                                        (_p0 select 0) max (_p1 select 0), (_p0 select 1) max (_p1 select 1), _dashes
                                    ];
                                        for "_t" from 0 to _len step 100 do {
                                            private _e = (_t + 60) min _len;
                                            private _dash = [[(_p0 select 0) + _dx * _t, (_p0 select 1) + _dy * _t], [(_p0 select 0) + _dx * _e, (_p0 select 1) + _dy * _e], [0.6, 0.6, 0.6, _prevA]];
                                        _dashes pushBack _dash;
                                        (_entry select 3) pushBack _dash;
                                        if (_t mod 400 == 300) then { call _checkpoint };
                                        };
                                    if (_i mod 4 == 3) then { call _checkpoint };
                                    };
                                } forEach ([[], _x param [5, []]] select _prevShow);
                            };
                        };
                        _nextCommanders set [_id, _entry];
                        _nextMarkers append (_entry select 1);
                        _nextDraw append (_entry select 2);
                        _nextPreviousLines append (_entry select 3);
                        _nextHistory append (_entry select 4);
                        call _checkpoint;
                    } forEach _frontLines;
                    private _obsolete = [];
                    {
                        if !(_x in _retainedMarkers) then { _obsolete pushBack _x };
                        if (_forEachIndex mod 16 == 15) then { call _checkpoint };
                    } forEach _removeMarkers;
                    _removeMarkers = _obsolete;

                };
                // Line and attack updates leave the existing grid and shaded tiles in place.

                if (_gridChanged) then {
                    // whose each whole square is, for the two-sided line to find the side across from a line
                    private _gW = 0;
                    {
                        _gW = _gW max ((_x select 2) + 2);
                        if (_forEachIndex mod 16 == 15) then { call _checkpoint };
                    } forEach _runs;
                    private _gOwn = createHashMap;
                    {
                        _x params ["_row", "_firstColumn", "_lastColumn", "_owner"];
                        if (_cellKeys isNotEqualTo [] && {_row * _gW + _firstColumn < (_cellKeys select (count _cellKeys - 1))}) then { _ordered = false };
                        for "_column" from _firstColumn to _lastColumn do {
                            private _key = _row * _gW + _column;
                            _gOwn set [_key, _owner];
                            _mergeCells set [_key, _owner];
                            _cellKeys pushBack _key;
                            if (_column mod 16 == 15) then { call _checkpoint };
                        };
                        if (_forEachIndex mod 4 == 3) then { call _checkpoint };
                    } forEach _runs;
                    _nextGrid = [_cell, _gW, _gOwn];
                };
                if (_shadingChanged && {_cell > 0}) then {
                    // all the shading drawn the same way, as triangles on the map each frame (Jman 11 Dec: markers beside
                    // drawn triangles came out in two shades): whole squares two triangles each, the squares the front
                    // cuts through shaded up to the line. The player's own and friendly ground filled, the enemy's
                    // hatched (or filled) in its colour
                    private _style = createHashMap;
                    private _fnc_style = {
                        params ["_sd"];
                        if (_sd in _style) exitWith { _style get _sd };
                        private _rs = switch (_sd) do { case "WEST": {west}; case "EAST": {east}; case "GUER": {resistance}; default {civilian} };
                        private _ownG = _rs in _friendlySides;
                        private _r = [];
                        if !((_ownG && {_ownA <= 0}) || {!_ownG && {_enemyStyle == "None" || {_enemyA <= 0}}}) then {
                            private _sideIndex = _frontSides find _rs;
                            private _rgba = +(_groundColors select _sideIndex);
                            if (count _rgba < 4) then { _rgba = +(_sideColors select _sideIndex) };
                            _rgba set [3, [_enemyA, _ownA] select _ownG];
                            private _brush = ["FDiagonal", "Solid"] select (_ownG || {_enemyStyle == "Filled"});
                            private _tex = getText (configFile >> "CfgMarkerBrushes" >> _brush >> "texture");
                            if (_brush == "Solid" || {_tex == ""}) then { _tex = "#(rgb,1,1,1)color(1,1,1,1)" };
                            _r = [[], _rgba, _tex];
                        };
                        _style set [_sd, _r];
                        _r
                    };
                    // the whole squares covered by as few rectangles as it takes: from each square not yet covered, as
                    // far along the row as the side goes, then down while every square below is that side's and free
                    // (AS 11 Dec: stacking only runs with the same columns left about 2,400 rectangles on Altis)
                    // A changed run can alter the greedy merge arbitrarily far down the next rows.
                    // Recompute that partition globally only for a grid change. Edges can move alone.

                    if (_gridChanged || {isNil "ALiVE_c2istar_frontRectangles"}) then {
                        private _W = _nextGrid select 1;
                        private _g = _mergeCells;
                        call _checkpoint;
                        _rects = [];
                        private _ks = if (_ordered) then { _cellKeys } else { [_cellKeys] call ALiVE_c2istar_fnc_frontOrder };
                        call _checkpoint;
                        {
                            if (_forEachIndex mod 16 == 15) then { call _checkpoint };
                            private _k0 = _x;
                            private _sd = _g getOrDefault [_k0, ""];
                            if (_sd != "") then {
                                private _j = floor (_k0 / _W); private _a = _k0 mod _W;
                                private _b = _a;
                                while { (_g getOrDefault [_j * _W + _b + 1, ""]) == _sd } do { _b = _b + 1; if (_b mod 16 == 15) then { call _checkpoint } };
                                private _j1 = _j;
                                while {
                                    private _row = (_j1 + 1) * _W; private _ok = true;
                                    for "_i" from _a to _b do { if (_i mod 16 == 15) then { call _checkpoint }; if ((_g getOrDefault [_row + _i, ""]) != _sd) exitWith { _ok = false } };
                                    _ok
                                } do { _j1 = _j1 + 1; if (_j1 mod 4 == 3) then { call _checkpoint } };
                                for "_jj" from _j to _j1 do { for "_i" from _a to _b do { _g deleteAt (_jj * _W + _i); if (_i mod 16 == 15) then { call _checkpoint } }; if (_jj mod 4 == 3) then { call _checkpoint } };
                                _rects pushBack [_j, _j1, _a, _b, _sd];
                            };
                        } forEach _ks;

                    };
                    {
                        if (_forEachIndex mod 4 == 3) then { call _checkpoint };
                        _x params ["_j", "_j1", "_a", "_b", "_sd"];
                        private _st = [_sd] call _fnc_style;
                        if (_st isNotEqualTo []) then {
                            // the squares lie between cell centres, half a cell on from the cells
                            private _x0 = (_a + 0.5) * _cell; private _x1 = (_b + 1.5) * _cell; private _y0 = (_j + 0.5) * _cell; private _y1 = (_j1 + 1.5) * _cell;
                            (_st select 0) append [_x0, _y0, _x1, _y0, _x1, _y1, _x0, _y0, _x1, _y1, _x0, _y1];
                        };
                    } forEach _rects;
                    {
                        _x params ["_sd", "_flat"];
                        private _st = [_sd] call _fnc_style;
                        if (_st isNotEqualTo []) then {
                            for "_offset" from 0 to (count _flat - 1) step 192 do {
                                (_st select 0) append (_flat select [_offset, 192 min (count _flat - _offset)]);
                                call _checkpoint;
                            };
                        };
                    } forEach _edgeTris;
                    // each side's triangles split into tiles of an eighth of the map, each with its bounds, so a frame
                    // draws only the tiles in view (AS 11 Dec: 3.7 ms a frame on Altis)
                    // Partition the complete ordered triangle stream by the original first vertex.
                    // Match on every coordinate, including vertices across a tile boundary.
                    private _tile = worldSize / 8;
                    private _previousTiles = missionNamespace getVariable ["ALiVE_c2istar_frontTiles", createHashMap];

                    {
                        if (_y isNotEqualTo [] && {(_y select 0) isNotEqualTo []}) then {
                            _y params ["_pts", "_rgba", "_tex"];
                            private _tiles = createHashMap;
                            private _sideKey = _x;
                            for "_offset" from 0 to (count _pts - 6) step 6 do {
                                private _tileKey = (floor ((_pts select _offset) / _tile)) * 100 + floor ((_pts select (_offset + 1)) / _tile);
                                private _coordinates = _tiles getOrDefault [_tileKey, [], true];
                                _coordinates append (_pts select [_offset, 6]);
                                if (_offset mod 48 == 42) then { call _checkpoint };
                            };
                            {
                                private _coordinates = _y;
                                private _key = format ["%1:%2", _sideKey, _x];
                                private _cached = _previousTiles getOrDefault [_key, []];
                                if ((_cached param [0, []]) isNotEqualTo _coordinates) then {
                                    private _tileVertices = [];
                                    private _minEast = _coordinates select 0;
                                    private _maxEast = _minEast;
                                    private _minNorth = _coordinates select 1;
                                    private _maxNorth = _minNorth;
                                    for "_index" from 0 to (count _coordinates - 2) step 2 do {
                                        private _east = _coordinates select _index;
                                        private _north = _coordinates select (_index + 1);
                                        _tileVertices pushBack [_east, _north, 0];
                                        _minEast = _minEast min _east;
                                        _maxEast = _maxEast max _east;
                                        _minNorth = _minNorth min _north;
                                        _maxNorth = _maxNorth max _north;
                                        if (_index mod 16 == 14) then { call _checkpoint };
                                    };
                                    private _tileBounds = [_minEast, _minNorth, _maxEast, _maxNorth];
                                    _cached = [_coordinates, _tileVertices, _tileBounds];
                                };
                                _nextTiles set [_key, _cached];
                                _nextFill pushBack [[_cached select 1, _rgba, _tex], _cached select 2];
                                call _checkpoint;
                            } forEach _tiles;
                        };
                    } forEach _style;

                };

                // Arrows can start or end without any change to terrain or lines.

                if (_arrowsChanged && {_cell > 0}) then {
                    {
                        if (_forEachIndex mod 4 == 3) then { call _checkpoint };
                        _x params ["_sd", "_from", "_to"];
                        private _side = switch (_sd) do { case "WEST": {west}; case "EAST": {east}; case "GUER": {resistance}; default {civilian} };
                        if (_arrowShow && {_showAllSides || {_side in _friendlySides}}) then {
                            private _rgba = +(_sideColors select (_frontSides find _side));
                            _rgba set [3, _arrowA];
                            _nextArrows pushBack [_from, _to, _rgba];
                        };
                    } forEach _attacks;
                };
                // Copy completed inputs so later in-place edits cannot change the comparison snapshot.
                call _checkpoint;
                private _nextBand = _currentBand;
                if (_linesChanged || {_zoomChanged}) then {
                    _nextBand = [_requestedWidth, _nextDraw, _nextGrid, _frontStyle] call ALiVE_c2istar_fnc_prepareFrontBand;
                };
                // The completed band width determines the arrow shape. A zoom can change
                // the width even when no new network snapshot has arrived.
                private _bandBatches = [];
                if (_linesChanged || {_zoomChanged}) then {
                    _bandBatches = [_nextBand select 2] call ALiVE_c2istar_fnc_frontBatches;
                };
                private _arrowBatches = [];
                if (_arrowsChanged || {_zoomChanged}) then {
                    private _arrows = if (_arrowsChanged) then { _nextArrows } else { ALiVE_c2istar_frontArrows };
                    private _halfWidth = _nextBand select 0;
                    private _arrowPieces = [];
                    {
                        _x params ["_from", "_tip", "_colour"];
                        private _length = _from distance2D _tip;
                        if (_length > 1) then {
                            private _directionX = ((_tip select 0) - (_from select 0)) / _length;
                            private _directionY = ((_tip select 1) - (_from select 1)) / _length;
                            private _headLength = (_length * 0.3) min (_halfWidth * 8);
                            private _baseX = (_tip select 0) - _directionX * _headLength;
                            private _baseY = (_tip select 1) - _directionY * _headLength;
                            private _shaftRadius = _halfWidth * 0.8;
                            private _headRadius = _halfWidth * 2.4;
                            private _startLeft = [(_from select 0) - _directionY * _shaftRadius, (_from select 1) + _directionX * _shaftRadius, 0];
                            private _baseRight = [_baseX + _directionY * _shaftRadius, _baseY - _directionX * _shaftRadius, 0];
                            private _points = [
                                _startLeft, [(_from select 0) + _directionY * _shaftRadius, (_from select 1) - _directionX * _shaftRadius, 0], _baseRight,
                                _startLeft, _baseRight, [_baseX - _directionY * _shaftRadius, _baseY + _directionX * _shaftRadius, 0],
                                [_baseX - _directionY * _headRadius, _baseY + _directionX * _headRadius, 0],
                                [_baseX + _directionY * _headRadius, _baseY - _directionX * _headRadius, 0], [_tip select 0, _tip select 1, 0]
                            ];
                            private _bounds = [
                                ((_from select 0) min (_tip select 0)) - _headRadius, ((_from select 1) min (_tip select 1)) - _headRadius,
                                ((_from select 0) max (_tip select 0)) + _headRadius, ((_from select 1) max (_tip select 1)) + _headRadius
                            ];
                            _arrowPieces pushBack [[_points, _colour, "#(rgb,1,1,1)color(1,1,1,1)"], _bounds];
                        };
                        if (_forEachIndex mod 2 == 1) then { call _checkpoint };
                    } forEach _arrows;
                    _arrowBatches = [_arrowPieces] call ALiVE_c2istar_fnc_frontBatches;
                };
                // Prepare the complete world view on the same schedule. It is safe to use
                // only if every individual tile and strip intersects the world rectangle.
                private _worldView = [];
                private _preparedViewport = [];
                if (_shadingChanged || {_linesChanged} || {_zoomChanged} || {_arrowsChanged}) then {
                    private _fill = if (_shadingChanged) then { _nextFill } else { ALiVE_c2istar_frontFill };
                    private _bands = if (_linesChanged || {_zoomChanged}) then { _bandBatches } else { ALiVE_c2istar_frontBandBatches };
                    private _attacks = if (_arrowsChanged || {_zoomChanged}) then { _arrowBatches } else { ALiVE_c2istar_frontArrowBatches };
                    private _history = if (_linesChanged) then { _nextPreviousLines } else { ALiVE_c2istar_frontPrev };
                    private _allVisible = true;
                    private _allFill = [];
                    private _allTriangles = [];
                    private _triangleCount = 0;
                    {
                        private _layer = _forEachIndex;
                        {
                            private _bounds = if (_layer == 0) then { _x select 1 } else { _x select 3 };
                            if ((_bounds select 0) > worldSize || {(_bounds select 1) > worldSize} || {(_bounds select 2) < 0} || {(_bounds select 3) < 0}) exitWith { _allVisible = false };
                            private _command = _x select 0;
                            if (_layer == 0) then { _allFill pushBack _command } else { _allTriangles pushBack _command };
                            if (_layer < 2) then { _triangleCount = _triangleCount + count (_command select 0) / 3 };
                            if (_forEachIndex mod 4 == 3) then { call _checkpoint };
                        } forEach _x;
                        if (!_allVisible) exitWith {};
                    } forEach [_fill, _bands, _attacks];
                    private _view = missionNamespace getVariable ["ALiVE_c2istar_frontLastView", []];
                    if (_view isNotEqualTo []) then {
                        _view params ["_left", "_bottom", "_right", "_top"];
                        if !(_allVisible && {_left <= 0} && {_bottom <= 0} && {_right >= worldSize} && {_top >= worldSize}) then {
                            private _sections = if (_linesChanged) then { _nextHistory } else { ALiVE_c2istar_frontHistory };
                            _preparedViewport = [_view, _fill, _sections, _history, _nextDraw, _bands, _attacks, true] call ALiVE_c2istar_fnc_frontSelection;
                        };
                    };
                    if (_allVisible) then { _worldView = [[], _allFill, [_history], _allTriangles, _triangleCount, count _allFill] };
                };
                // Prepare new names invisibly across frames. The previous published markers
                // stay visible. An existing name cannot be reused for a hidden replacement.
                private _replaceMarkers = [];
                {
                    _x params ["_name", "_position", "_polyline", "_colour"];
                    isNil {
                        if (markerShape _name == "") then {
                            private _m = createMarkerLocal [_name, _position];
                            _m setMarkerShapeLocal "POLYLINE";
                            _m setMarkerPolylineLocal _polyline;
                            _m setMarkerColorLocal _colour;
                            _m setMarkerAlphaLocal 0;
                            _stagedMarkers pushBack _m;
                        } else {
                            _replaceMarkers pushBack _x;
                        };
                        true
                    };
                    call _checkpoint;
                } forEach _createMarkers;
                // Snapshot arrays are immutable. Legacy publishers may edit the same arrays in place.
                private _savedShading = if (_accepted isEqualTo []) then { +_shadingInputs } else { _shadingInputs };
                private _savedArrows = if (_accepted isEqualTo []) then { +_arrowInputs } else { _arrowInputs };
                private _savedInputs = [+_groundColors, +_viewInputs, _savedLines, _cell, _savedShading select 1, _savedArrows select 0, _savedShading select 2];
                // Keep the indivisible native marker swap off the preparation
                // and next decode turns. Full snapshot invalidation still applies.
                if (_linesChanged && {count _nextMarkers + count _removeMarkers > 0}) then {
                    private _buildingFront = false;
                    _chunks = _maxChunksPerFrame;
                    call _checkpoint;
                    _chunks = _maxChunksPerFrame;
                } else {
                    call _checkpoint;
                };
                // Switch all visible layers in one turn. Existing names that changed need an atomic replacement.
                isNil {
                    if (_workEpoch != ALiVE_c2istar_frontEpoch) exitWith { false };
                    if (_playerSide != side group player || {_tabletOnly isNotEqualTo (ALiVE_c2istar_frontShow == "tablet")} || {_showAllSides isNotEqualTo (ALiVE_c2istar_frontShow == "all" || {(call BIS_fnc_admin) > 0})} || {_frontStyle isNotEqualTo (missionNamespace getVariable ["ALiVE_frontStyle", []])}) exitWith {
                        ALiVE_c2istar_frontRequested = true;
                        false
                    };
                    if (_linesChanged) then {
                        { deleteMarkerLocal _x } forEach _removeMarkers;
                        {
                            _x params ["_name", "_position", "_polyline", "_colour"];
                            private _m = createMarkerLocal [_name, _position];
                            _m setMarkerShapeLocal "POLYLINE";
                            _m setMarkerPolylineLocal _polyline;
                            _m setMarkerColorLocal _colour;
                        } forEach _replaceMarkers;
                        // Apply positions first. Moving a marker may translate its previous polyline.
                        { (_x select 0) setMarkerPosLocal (_x select 1) } forEach _updatedAnchors;
                        { (_x select 0) setMarkerColorLocal (_x select 1) } forEach _updatedColours;
                        { (_x select 0) setMarkerPolylineLocal (_x select 1) } forEach _updatedPaths;
                        { _x setMarkerAlphaLocal 1 } forEach _stagedMarkers;
                        _stagedMarkers = [];
                        ALiVE_c2istar_frontHistory = _nextHistory;
                        ALiVE_c2istar_frontMarkers = _nextMarkers;
                        ALiVE_c2istar_frontDraw = _nextDraw;
                        ALiVE_c2istar_frontPrev = _nextPreviousLines;
                        ALiVE_c2istar_frontCommanders = _nextCommanders;
                        ALiVE_c2istar_frontLineInputs = _lineInputs;
                    };
                    if (_shadingChanged) then {
                        ALiVE_c2istar_frontGrid = _nextGrid;
                        ALiVE_c2istar_frontFill = _nextFill;
                        ALiVE_c2istar_frontTiles = _nextTiles;
                        ALiVE_c2istar_frontRectangles = _rects;
                        ALiVE_c2istar_frontShadingInputs = _savedShading;
                    };
                    if (_arrowsChanged) then {
                        ALiVE_c2istar_frontArrows = _nextArrows;
                        ALiVE_c2istar_frontArrowInputs = _savedArrows;
                    };
                    // Keep at most two prior widths of this exact geometry. A scene change
                    // invalidates the per-control selections, including style-only changes.
                    if (_shadingChanged || {_linesChanged} || {_arrowsChanged}) then {
                        ALiVE_c2istar_frontViewGeneration = (missionNamespace getVariable ["ALiVE_c2istar_frontViewGeneration", 0]) + 1;
                        ALiVE_c2istar_frontZoomViews = [];
                    } else {
                        if (_zoomChanged) then {
                            private _views = missionNamespace getVariable ["ALiVE_c2istar_frontZoomViews", []];
                            _views pushBack [ALiVE_c2istar_frontBand, ALiVE_c2istar_frontBandBatches, ALiVE_c2istar_frontArrowBatches, ALiVE_c2istar_frontWorldView, ALiVE_c2istar_frontViewport];
                            if (count _views > 2) then { _views deleteAt 0 };
                            ALiVE_c2istar_frontZoomViews = _views;
                        };
                    };
                    ALiVE_c2istar_frontBand = _nextBand;
                    if (_linesChanged || {_zoomChanged}) then { ALiVE_c2istar_frontBandBatches = _bandBatches };
                    if (_arrowsChanged || {_zoomChanged}) then { ALiVE_c2istar_frontArrowBatches = _arrowBatches };
                    if (_linesChanged || {_zoomChanged} || {_shadingChanged} || {_arrowsChanged}) then { ALiVE_c2istar_frontViewport = _preparedViewport; ALiVE_c2istar_frontWorldView = _worldView };
                    ALiVE_c2istar_frontCompletedInputs = _savedInputs;
                    ALiVE_c2istar_frontDisplayed = _sequence;
                    true
                };
                if (_linesChanged || {_shadingChanged} || {_arrowsChanged}) then {
                    diag_log format ["ALiVE C2ISTAR front map: revision %1, %2 line markers, %3 lines, %4 attack arrows, %5 shading tiles", _sequence, count ALiVE_c2istar_frontMarkers, count ALiVE_c2istar_frontDraw, count ALiVE_c2istar_frontArrows, count ALiVE_c2istar_frontFill];
                };
            };

            // One scheduled worker shares the same soft budget across decoding, geometry and band work.
            // Check after a bounded chunk, so even a slow client advances on each scheduler turn.
            ALiVE_c2istar_frontInbox = [];
            ALiVE_c2istar_frontPublication = [];
            ALiVE_c2istar_frontTail = 0;
            ALiVE_c2istar_frontEpoch = 0;
            ALiVE_c2istar_frontDisplayed = 0;
            ALiVE_c2istar_frontRequested = false;
            ALiVE_c2istar_frontRunning = false;
            ALiVE_c2istar_fnc_drawFront = {
                isNil {
                    ALiVE_c2istar_frontRequested = true;
                    if (!ALiVE_c2istar_frontRunning) then {
                        ALiVE_c2istar_frontRunning = true;
                        [] spawn {
                            private _budgetSeconds = 0.0005;
                            private _sliceFrame = diag_frameNo;
                            private _sliceStart = diag_tickTime;
                            private _maxChunksPerFrame = 5;
                            private _chunks = 0;
                            private _workEpoch = 0;
                            // Prioritize protocol progress while keeping one coherent render job.
                            private _buildingFront = false;
                            private _remainingHiddenRestarts = 3;
                            private _rollingBack = false;
                            private _checkpoint = {
                                if (_sliceFrame != diag_frameNo) then {
                                    _sliceFrame = diag_frameNo;
                                    _sliceStart = diag_tickTime;
                                    _chunks = 0;
                                };
                                _chunks = _chunks + 1;
                                if (_chunks >= _maxChunksPerFrame || {diag_tickTime - _sliceStart >= _budgetSeconds}) then {
                                    waitUntil {diag_frameNo != _sliceFrame};
                                    _sliceFrame = diag_frameNo;
                                    _sliceStart = diag_tickTime;
                                    _chunks = 0;
                                    if (_buildingFront && {ALiVE_c2istar_frontInbox isNotEqualTo []} && {_workEpoch == ALiVE_c2istar_frontEpoch}) then {
                                        // Finish the first scene and any staged markers. Coalesce up to one
                                        // four-packet inbox while hidden, then let a complete scene through.
                                        if (_remainingHiddenRestarts > 0 && {ALiVE_c2istar_frontDisplayed > 0} && {_stagedMarkers isEqualTo []} && {!visibleMap} && {isNull findDisplay 12001}) then {
                                            _remainingHiddenRestarts = _remainingHiddenRestarts - 1;
                                            breakOut "frontWork";
                                        };
                                        // Share this worker's checkpoint budget. Dynamic scope masks the
                                        // render flag inside the decoder, preventing recursive consumption.
                                        private _buildingFront = false;
                                        (ALiVE_c2istar_frontInbox select 0) call ALiVE_c2istar_fnc_decodeFront;
                                        call _checkpoint;
                                    };
                                };
                                if (!_rollingBack && {_workEpoch != ALiVE_c2istar_frontEpoch}) then { breakOut "frontWork" };
                            };
                            private _active = true;
                            while {_active} do {
                                private _packet = [];
                                isNil {
                                    _workEpoch = ALiVE_c2istar_frontEpoch;
                                    if (ALiVE_c2istar_frontInbox isNotEqualTo []) then {
                                        _packet = ALiVE_c2istar_frontInbox select 0;
                                    } else {
                                        _active = ALiVE_c2istar_frontRequested;
                                        ALiVE_c2istar_frontRequested = false;
                                        if (!_active) then { ALiVE_c2istar_frontRunning = false };
                                    };
                                    true
                                };
                                if (_active) then {
                                    private _stagedMarkers = [];
                                    call {
                                        scopeName "frontWork";
                                        if (_packet isNotEqualTo []) then {
                                            _packet call ALiVE_c2istar_fnc_decodeFront;
                                        } else {
                                            private _buildingFront = true;
                                            call ALiVE_c2istar_fnc_buildFront;
                                            _remainingHiddenRestarts = 3;
                                        };
                                        call _checkpoint;
                                    };
                                    // A superseding snapshot or view change may abandon hidden markers.
                                    if (_stagedMarkers isNotEqualTo []) then {
                                        _rollingBack = true;
                                        {
                                            deleteMarkerLocal _x;
                                            call _checkpoint;
                                        } forEach _stagedMarkers;
                                        _rollingBack = false;
                                    };
                                };
                            };
                        };
                    };
                    true
                };
            };
            // Once the server announces support, also verify our sequence on the existing
            // poll. This recovers a missed initial snapshot or final update without requiring
            // another publication. An aligned probe gets no reply and never delays drawing.
            ALiVE_c2istar_fnc_checkFront = {
                if (isServer || {isNull player} || {diag_tickTime < (missionNamespace getVariable ["ALiVE_frontMapNextProbe", -1])}) exitWith {};
                ALiVE_frontMapNextProbe = diag_tickTime + 5;
                private _accepted = missionNamespace getVariable ["ALiVE_c2istar_frontPublication", []];
                [_accepted param [0, 0]] remoteExecCall ["ALiVE_fnc_frontMapSync", 2];
            };
            "ALiVE_frontMapProtocol" addPublicVariableEventHandler { call ALiVE_c2istar_fnc_checkFront };
            if ((missionNamespace getVariable ["ALiVE_frontMapProtocol", 0]) == 1) then { call ALiVE_c2istar_fnc_checkFront };
            "ALiVE_frontMapPublished" addPublicVariableEventHandler { call ALiVE_c2istar_fnc_drawFront };
            "ALiVE_frontLines" addPublicVariableEventHandler { if (isNil "ALiVE_frontMapPublished" && {isNil "ALiVE_frontMapProtocol"}) then { call ALiVE_c2istar_fnc_drawFront } };
            "ALiVE_frontTerritory" addPublicVariableEventHandler { if (isNil "ALiVE_frontMapPublished" && {isNil "ALiVE_frontMapProtocol"}) then { call ALiVE_c2istar_fnc_drawFront } };
            "ALiVE_frontStyle" addPublicVariableEventHandler { call ALiVE_c2istar_fnc_drawFront };
            addMissionEventHandler ["Map", {
                if (_this select 0) then { call ALiVE_c2istar_fnc_drawFront } else { ALiVE_c2istar_frontLastView = [] };
            }];
            // The current publication can predate event registration for a joining player.
            if (!isNull player && {!isNil "ALiVE_frontMapPublished"}) then { isNil { call ALiVE_c2istar_fnc_drawFront } };
            // a polyline marker is a hairline at every zoom, as thin as the grid (11 Dec), so the main map also draws each
            // stretch as a solid band at least 4 pixels and 30 m wide, readable zoomed in or out
            // the handler is kept as a function (#1270) so the Commander's tablet can put it on its own maps; its lines
            // are as they were, indent included
            ALiVE_c2istar_fnc_frontMapDraw = {
                    params ["_map"];
                    private _ft0 = diag_tickTime;
                    // the part of the world in view
                    private _cp = ctrlPosition _map;
                    private _tl = _map ctrlMapScreenToWorld [_cp select 0, _cp select 1];
                    private _br = _map ctrlMapScreenToWorld [(_cp select 0) + (_cp select 2), (_cp select 1) + (_cp select 3)];
                    private _vx0 = (_tl select 0) min (_br select 0); private _vx1 = (_tl select 0) max (_br select 0);
                    private _vy0 = (_tl select 1) min (_br select 1); private _vy1 = (_tl select 1) max (_br select 1);
                private _nTri = 0; private _nTile = 0;
                private _draw = missionNamespace getVariable ["ALiVE_c2istar_frontDraw", []];
                private _band = missionNamespace getVariable ["ALiVE_c2istar_frontBand", [-1, [], []]];
                private _bands = missionNamespace getVariable ["ALiVE_c2istar_frontBandBatches", []];
                private _attacks = missionNamespace getVariable ["ALiVE_c2istar_frontArrowBatches", []];
                private _allWorld = missionNamespace getVariable ["ALiVE_c2istar_frontWorldView", []];
                private _prepared = missionNamespace getVariable ["ALiVE_c2istar_frontViewport", []];
                private _generation = missionNamespace getVariable ["ALiVE_c2istar_frontViewGeneration", 0];
                if (_draw isNotEqualTo []) then {
                    (missionNamespace getVariable ["ALiVE_frontStyle", []]) params [["_wPx", 4], ["_wM", 30]];
                    private _px = (_map ctrlMapScreenToWorld [0.5, 0.5]) distance2D (_map ctrlMapScreenToWorld [0.5 + _wPx * safeZoneW / ((getResolution select 0) max 1), 0.5]);
                    private _w = (_px max _wM) / 2;
                    // The tablet has two map controls. Reuse a complete band for this
                    // control and generation while preparing a new width in the worker.
                    private _tabletMap = ALiVE_c2istar_frontShow == "tablet";
                    private _controlBand = if (_tabletMap) then { _map getVariable ["ALiVE_c2istar_frontBandView", []] } else { [] };
                    private _previousView = if ((_controlBand param [0, -1]) == _generation) then { _controlBand select 1 } else { [] };
                    private _previousWidth = if (_previousView isEqualTo []) then { -1 } else { (_previousView select 0) select 0 };
                    if (_w != (_band select 0)) then {
                        private _view = _previousView;
                        if (_previousWidth != _w) then {
                            private _alternate = (missionNamespace getVariable ["ALiVE_c2istar_frontZoomViews", []]) select { ((_x select 0) select 0) == _w };
                            if (_alternate isNotEqualTo []) then {
                                _view = _alternate select 0;
                            } else {
                                if (!ALiVE_c2istar_frontRunning || {_w != (missionNamespace getVariable ["ALiVE_c2istar_frontWidth", -1])}) then {
                                    ALiVE_c2istar_frontWidth = _w;
                                    call ALiVE_c2istar_fnc_drawFront;
                                };
                            };
                        };
                        if (_view isNotEqualTo []) then {
                            _band = _view select 0;
                            _bands = _view select 1;
                            _attacks = _view select 2;
                            _allWorld = _view select 3;
                            _prepared = _view select 4;
                        };
                    };
                    if (_tabletMap && {_w == (_band select 0)} && {_previousWidth != _w}) then {
                        _map setVariable ["ALiVE_c2istar_frontBandView", [_generation, [_band, _bands, _attacks, _allWorld, _prepared]]];
                    };
                    // A return to a cached zoom also sets the width for the next publication.
                    // Do not cancel another control's outstanding request while it is building.
                    if (!ALiVE_c2istar_frontRunning) then { ALiVE_c2istar_frontWidth = _w };
                };
                private _viewport = [_vx0, _vy0, _vx1, _vy1];
                ALiVE_c2istar_frontLastView = _viewport;
                private _selection = _allWorld;
                if (_allWorld isEqualTo [] || {_vx0 > 0} || {_vy0 > 0} || {_vx1 < worldSize} || {_vy1 < worldSize}) then {
                    private _cache = _map getVariable ["ALiVE_c2istar_frontView", []];
                    private _sameView = (_cache param [0, -1]) == _generation && {(_cache select 1) == (_band select 0)};
                    _selection = if (_sameView) then { _cache select 2 } else { _prepared };
                    if ((_selection param [0, []]) isNotEqualTo _viewport) then {
                        private _fill = missionNamespace getVariable ["ALiVE_c2istar_frontFill", []];
                        private _sections = missionNamespace getVariable ["ALiVE_c2istar_frontHistory", []];
                        private _near = if (_sameView) then { _cache select 3 } else { [] };
                        private _extent = (_vx1 - _vx0) max (_vy1 - _vy0);
                        private _padding = _extent * 0.02;
                        if (_near isEqualTo [] || {_vx0 - _padding < (_near select 0)} || {_vy0 - _padding < (_near select 1)} || {_vx1 + _padding > (_near select 2)} || {_vy1 + _padding > (_near select 3)}) then {
                            // In a broad view a second pass buys little. Test the full lists directly.
                            _near = if (_extent < worldSize * 0.55) then {
                                [_viewport, _fill, _sections, _bands, _attacks] call ALiVE_c2istar_fnc_nearFront
                            } else { [] };
                        };
                        if (_near isNotEqualTo []) then {
                            _fill = _near select 4;
                            _sections = _near select 5;
                            _bands = _near select 6;
                            _attacks = _near select 7;
                        };
                        _selection = [_viewport, _fill, _sections, missionNamespace getVariable ["ALiVE_c2istar_frontPrev", []], _draw, _bands, _attacks, false] call ALiVE_c2istar_fnc_frontSelection;
                        _map setVariable ["ALiVE_c2istar_frontView", [_generation, _band select 0, _selection, _near]];
                    };
                };
                // Map drawing is immediate mode. Replay all visible commands on every frame.
                { _map drawTriangle _x } forEach (_selection select 1);
                { { _map drawLine _x } forEach _x } forEach (_selection select 2);
                if (_draw isEqualTo []) exitWith {};
                { _map drawTriangle _x } forEach (_selection select 3);
                _nTri = _selection select 4;
                _nTile = _selection select 5;
                    // what the front costs to draw, logged once a minute while the map is open
                    (missionNamespace getVariable ["ALiVE_c2istar_frontCost", [0, 0, diag_tickTime, 0, 0]]) params ["_ms", "_fr", "_since", "_sTri", "_sTile"];
                    _ms = _ms + (diag_tickTime - _ft0) * 1000; _fr = _fr + 1; _sTri = _sTri + _nTri; _sTile = _sTile + _nTile;
                    if (diag_tickTime - _since > 60) then {
                        private _segs = 0; { _segs = _segs + count (_x select 0 select 0) / 6 } forEach (_band select 2);
                        diag_log format ["ALiVE C2ISTAR front map: drawing took %1 ms a frame over %2 frames, %3 triangles a frame (%4 of %5 shading tiles in view), %6 line segments", (round (_ms / _fr * 100)) / 100, _fr, round (_sTri / _fr), round (_sTile / _fr), count (missionNamespace getVariable ["ALiVE_c2istar_frontFill", []]), _segs];
                        _ms = 0; _fr = 0; _since = diag_tickTime; _sTri = 0; _sTile = 0;
                    };
                    ALiVE_c2istar_frontCost = [_ms, _fr, _since, _sTri, _sTile];
            };
            if (ALiVE_c2istar_frontShow != "tablet") then {
                [] spawn {
                    waitUntil { sleep 1; !isNull ((findDisplay 12) displayCtrl 51) };
                    ((findDisplay 12) displayCtrl 51) ctrlAddEventHandler ["Draw", ALiVE_c2istar_fnc_frontMapDraw];
                };
            };
            // a player who joins late, respawns on another side or logs in as admin gets the lines redrawn, and so does
            // the host of a hosted game, whose own broadcast doesn't fire the handler above
            [] spawn {
                waitUntil { sleep 1; !isNull player };
                while {true} do {
                    // Compare and update the same completed inputs as the broadcast handlers, without suspension.
                    if ((missionNamespace getVariable ["ALiVE_frontMapProtocol", 0]) == 1) then { call ALiVE_c2istar_fnc_checkFront };
                    isNil { call ALiVE_c2istar_fnc_drawFront };
                    sleep 10;
                };
            };
        };

        // Ask a friendly soldier about the friendly units around him (#562). Walk up to an AI
        // soldier of your side who isn't in your group and ask: every other friendly group within
        // a kilometre of him is marked on your own map for two minutes. Each soldier can be asked
        // once a minute. Only units that are spawned are known to him, as they would be on the radio.
        private _askFriendlies = _logic getVariable ["askFriendlies", true];
        if (_askFriendlies isEqualType "") then { _askFriendlies = (toLower _askFriendlies) != "false" };
        if (hasInterface && {_askFriendlies isEqualTo true}) then {
            ALiVE_c2istar_fnc_canAskFriendly = {
                params ["_target", "_caller"];
                !isNull _target && {_target isKindOf "CAManBase"} && {alive _target} && {!isPlayer _target}
                && {vehicle _target isEqualTo _target} && {(_caller distance _target) < 4}
                && {(side group _target) isEqualTo (side group _caller)} && {!(group _target isEqualTo group _caller)}
                && {lifeState _target != "INCAPACITATED"} && {!(_target getVariable ["ALiVE_c2istar_askedRecently", false])}
            };
            ALiVE_c2istar_fnc_askFriendly = {
                params ["_target", "_caller"];
                _target setVariable ["ALiVE_c2istar_askedRecently", true];
                [_target] spawn { sleep 60; (_this select 0) setVariable ["ALiVE_c2istar_askedRecently", nil] };
                private _side = side group _caller;
                private _prefix = switch (_side) do { case west: {"b_"}; case east: {"o_"}; case resistance: {"n_"}; default {"n_"} };
                private _groups = allGroups select {
                    (side _x) isEqualTo _side && {!(_x isEqualTo group _caller)} && {alive leader _x} && {(leader _x distance2D _target) < 1000}
                };
                { deleteMarkerLocal _x } forEach (missionNamespace getVariable ["ALiVE_c2istar_askMarkers", []]);
                private _markers = [];
                {
                    private _veh = vehicle leader _x;
                    private _kind = switch (true) do {
                        case (_veh isKindOf "Air"): { "air" };
                        // A tracked APC is a kind of Tank in Arma 3, and some tanks carry a few men,
                        // so the editor's own category decides, and troop space only when it has none.
                        case (_veh isKindOf "Wheeled_APC_F" || {getText (configOf _veh >> "editorSubcategory") == "EdSubcat_APCs"}): { "mech_inf" };
                        case (_veh isKindOf "Tank" && {getText (configOf _veh >> "editorSubcategory") != "EdSubcat_Tanks"} && {getNumber (configOf _veh >> "transportSoldier") >= 6}): { "mech_inf" };
                        case (_veh isKindOf "Tank"): { "armor" };
                        case (_veh isKindOf "LandVehicle" && {!(_veh isKindOf "StaticWeapon")}): { "motor_inf" };
                        case (_veh isKindOf "Ship"): { "naval" };
                        default { "inf" };
                    };
                    private _m = createMarkerLocal [format ["ALiVE_c2istar_ask_%1_%2", round time, _forEachIndex], getPosATL leader _x];
                    _m setMarkerTypeLocal (_prefix + _kind);
                    _m setMarkerTextLocal format ["%1 (%2)", groupId _x, { alive _x } count units _x];
                    // ALiVE's unit pin in the side's colour, grouped with others nearby (ALiVE_fnc_mapPins)
                    ["adopt", [_m, markerText _m, 55, "auto", {}, [], "auto"]] call ALiVE_fnc_mapPins;
                    _markers pushBack _m;
                } forEach _groups;
                missionNamespace setVariable ["ALiVE_c2istar_askMarkers", _markers];
                [_markers] spawn {
                    sleep 120;
                    private _now = missionNamespace getVariable ["ALiVE_c2istar_askMarkers", []];
                    { deleteMarkerLocal _x } forEach (_this select 0);
                    if (_now isEqualTo (_this select 0)) then { missionNamespace setVariable ["ALiVE_c2istar_askMarkers", []] };
                };
                private _say = [
                    "%1: no other friendly units around here that I know of.",
                    "%1: one friendly group within a kilometre of here. It's on your map for the next two minutes.",
                    "%1: %2 friendly groups within a kilometre of here. They're on your map for the next two minutes."
                ] select ((count _groups) min 2);
                // the soldier window shows the answer itself
                if (isNull findDisplay 9260) then { [localize "STR_ALIVE_C2ISTAR", format [_say, name _target, count _groups]] call ALIVE_fnc_sendHint };
                count _groups
            };
        };

        // A player task still open after this many minutes gets a friendly AI group sent to it (#692).
        // Read live by the task manager, so a mission can change it while running; 0 is off.
        private _takeover = _logic getVariable ["aiTaskTakeover", 0];
        if (_takeover isEqualType "") then { _takeover = parseNumber _takeover };
        if (isServer) then { missionNamespace setVariable ["ALiVE_c2istar_aiTaskTakeover", _takeover] };

        // Enemy soldiers can surrender and be questioned (#840). Once a group has lost half its
        // men, each survivor on foot with a player of a hostile side within 200 m rolls the AI
        // Surrender Chance once. One who gives up drops his weapons, puts his hands up and leaves
        // his group (so the AI commander no longer counts him); with ACE he is an ACE captive and
        // can be cuffed and escorted. Questioned, once each, a prisoner may mark the enemy groups
        // within 2 km on that player's map and reveal his side's installations near him.
        private _surrenderChance = _logic getVariable ["aiSurrenderChance", 0];
        if (_surrenderChance isEqualType "") then { _surrenderChance = parseNumber _surrenderChance };
        _surrenderChance = (_surrenderChance max 0) min 100;
        // Read live from the global, so a mission can change it while running; the handler and
        // the actions cost nothing while it is 0.
        if (isServer) then { missionNamespace setVariable ["ALiVE_c2istar_surrenderChance", _surrenderChance, true] };
        // Questioning at a prison (Will501 on Discord, 18 Oct). A prisoner questioned at a prison, a map marker placed in
        // the editor whose name or text has "prison" as its first word (inside it for an area marker, within 50 m of
        // any other), always talks, about the ground round where he was taken rather than where he stands, gives up
        // more, and can be questioned there once more if he was questioned in the field first. Players can't draw one:
        // a marker dropped where he stands would make every prisoner a prison's. In the field he may lie: Field
        // Questioning Lies, 0 by default as before.
        private _lieChance = _logic getVariable ["fieldLieChance", 0];
        if (_lieChance isEqualType "") then { _lieChance = parseNumber _lieChance };
        if (isServer) then { missionNamespace setVariable ["ALiVE_c2istar_fieldLieChance", (_lieChance max 0) min 100, true] };
        // Questioning Reveals Hostages and HVTs (Will501 on Discord, 23 Oct): the chance a prison answer's task is a
        // hostage rescue or an HVT at the place named, rather than a destroy task. Informant Extraction and Informant
        // Hunt Time: the kinds of Extract Informant (fnc_taskInformantExfiltration)
        private _variety = _logic getVariable ["intelTaskVariety", 20];
        if (_variety isEqualType "") then { _variety = parseNumber _variety };
        private _huntTime = _logic getVariable ["informantHuntTime", 900];
        if (_huntTime isEqualType "") then { _huntTime = parseNumber _huntTime };
        if (isServer) then {
            missionNamespace setVariable ["ALiVE_c2istar_intelTaskVariety", (_variety max 0) min 100];
            missionNamespace setVariable ["ALiVE_c2istar_informantExtractKind", toLower (_logic getVariable ["informantExtractKind", "classic"])];
            missionNamespace setVariable ["ALiVE_c2istar_informantHuntTime", (_huntTime max 120)];
        };
        // Tasks Only Against Known Enemy and Open Asset Tasks Cap (A. Ares on Discord, 23 Oct): read by
        // ALIVE_fnc_taskKnownEnemy and ALIVE_fnc_taskSelectAutoGeneratedType, both server side
        private _knownOnly = _logic getVariable ["tasksKnownOnly", "false"];
        private _assetCap = _logic getVariable ["assetTaskCap", 0];
        if (_assetCap isEqualType "") then { _assetCap = parseNumber _assetCap };
        // HVT Manhunt Chance (%), read by ALIVE_fnc_taskAssassination; 0 is off
        private _manhunt = _logic getVariable ["hvtManhuntChance", 0];
        if (_manhunt isEqualType "") then { _manhunt = parseNumber _manhunt };
        if (isServer) then {
            missionNamespace setVariable ["ALiVE_c2istar_hvtManhuntChance", (_manhunt max 0) min 100];
            // Recon Task OPs, read by ALIVE_fnc_taskReconObjective: 2, or 4 all round the objective
            missionNamespace setVariable ["ALiVE_c2istar_reconOPs", [2, 4] select ((_logic getVariable ["reconOPs", "2"]) in ["4", 4])];
            // Recon OP Hold Time: seconds at each OP, a minute to ten (10 asked for on Discord, 29 Oct)
            private _hold = _logic getVariable ["reconHold", "60"];
            if (_hold isEqualType "") then { _hold = parseNumber _hold };
            missionNamespace setVariable ["ALiVE_c2istar_reconHold", (_hold max 60) min 600];
            // Recon Ends With A SITREP, read by ALIVE_fnc_taskReconObjective
            missionNamespace setVariable ["ALiVE_c2istar_reconSitrep", (toLower format ["%1", _logic getVariable ["reconSitrep", "false"]]) in ["true", "1"]];
            // Task Reward Multiplier (AshTray on Discord, 5 Nov), read by ALIVE_fnc_taskCreateReward: 0 to 5
            private _rewardMult = _logic getVariable ["taskRewardMultiplier", 1];
            if (_rewardMult isEqualType "") then { _rewardMult = if (_rewardMult == "") then { 1 } else { parseNumber _rewardMult } };
            missionNamespace setVariable ["ALiVE_c2istar_taskRewardMult", (_rewardMult max 0) min 5];
            missionNamespace setVariable ["ALiVE_c2istar_tasksKnownOnly", _knownOnly in ["true", true]];
            // Assault Waits For The Commander (#1248), read by generateTask in ALIVE_fnc_taskHandler
            missionNamespace setVariable ["ALiVE_c2istar_assaultWaitsForCommander", (toLower format ["%1", _logic getVariable ["assaultWaitsForCommander", "false"]]) in ["true", "1"]];
            missionNamespace setVariable ["ALiVE_c2istar_assetTaskCap", floor (_assetCap max 0)];
            // Tablet Intel Log (Eric on Discord, 25 Oct): read by ALIVE_fnc_intelLog and by the tablet on each machine
            missionNamespace setVariable ["ALiVE_c2istar_intelLogEnabled", (_logic getVariable ["scomIntelLog", "false"]) in ["true", true], true];
            // Commander's Picture on the tablet: OFF, READ or ORDERS, read by the tablet and the command handler
            private _cp = toUpper format ["%1", _logic getVariable ["commanderPicture", "READ"]];
            missionNamespace setVariable ["ALiVE_c2istar_commanderPicture", ["READ", _cp] select (_cp in ["OFF","READ","ORDERS"]), true];
            // Keep Player Objectives Across Saves: read by each commander when it saves and loads its objectives
            missionNamespace setVariable ["ALiVE_c2istar_keepObjectives", (_logic getVariable ["scomOpsKeepObjectives", "false"]) in ["true", true]];
            // who may pause the commander or change its settings from the page
            private _cc = toUpper format ["%1", _logic getVariable ["commanderControls", "ADMIN"]];
            missionNamespace setVariable ["ALiVE_c2istar_commanderControls", ["ADMIN", _cc] select (_cc in ["ADMIN","OPS"]), true];
            // the Commander seat: OFF, or SIDE (one player per side directs its commanders). Its rules stay on the server
            private _seat = toUpper format ["%1", _logic getVariable ["commanderSeat", "OFF"]];
            missionNamespace setVariable ["ALiVE_c2istar_commanderSeat", ["OFF", _seat] select (_seat in ["OFF","SIDE"]), true];
            missionNamespace setVariable ["ALiVE_c2istar_commanderSeatWho", ["filter", [format ["%1", _logic getVariable ["commanderSeatWho", "LEADER,ITEM"]], ["SIDE","LEADER","ITEM","LIST"]]] call ALiVE_fnc_siteWho];
            missionNamespace setVariable ["ALiVE_c2istar_commanderSeatList", ["cleanNames", [format ["%1", _logic getVariable ["commanderSeatList", ""]]]] call ALiVE_fnc_siteWho];
            private _empty = toUpper format ["%1", _logic getVariable ["commanderSeatEmpty", "ANYONE"]];
            missionNamespace setVariable ["ALiVE_c2istar_commanderSeatEmpty", ["ANYONE", _empty] select (_empty in ["ANYONE","NOBODY"])];
            // minutes a commander may be gone before the seat is free again
            private _release = _logic getVariable ["commanderSeatRelease", "3"];
            if (_release isEqualType "") then { _release = parseNumber _release };
            if !(_release isEqualType 0 && {finite _release}) then { _release = 3 };
            missionNamespace setVariable ["ALiVE_c2istar_commanderSeatRelease", ((_release max 0.5) min 60) * 60];
            // Deputies: the seat holder may name up to two players who give orders beside them
            missionNamespace setVariable ["ALiVE_c2istar_commanderSeatDeputies", (_logic getVariable ["commanderSeatDeputies", "false"]) in ["true", true]];
        };
        ALiVE_c2istar_fnc_atPrison = {
            params ["_pos"];
            allMapMarkers findIf {
                private _m = _x;
                ((_m find "_USER_DEFINED") != 0)
                && {(((toLower _m) splitString " _-") param [0, ""]) == "prison" || {(((toLower markerText _m) splitString " _-") param [0, ""]) == "prison"}}
                && {if (markerShape _m in ["RECTANGLE", "ELLIPSE"]) then { _pos inArea _m } else { (_pos distance2D markerPos _m) < 50 }}
            } > -1
            // a players' FOB serves as one too (Eric on Discord, 30 Oct: take a prisoner back to base to question him)
            || {((missionNamespace getVariable ["ALiVE_FOB_registryMirror", []]) findIf { (_x select 4) == "active" && {(_pos distance2D (_x select 3)) < 100} }) > -1}
        };
        // An enemy the players hold themselves: cuffed or surrendered under ACE, or tied up. He can be
        // questioned like one who gave himself up (Eric on Discord, 30 Oct: shot unconscious, cuffed, patched up)
        ALiVE_c2istar_fnc_isHeld = {
            params ["_u", "_by"];
            (_u getVariable ["ace_captives_isHandcuffed", false] || {_u getVariable ["ace_captives_isSurrendering", false]}
                || {_u getVariable ["ALiVE_restrained", false]}
                // CQB Interactions' surrender and arrest (no ACE state without ACE)
                || {_u getVariable ["CBQ_Interactions_JustSurrender", false]} || {_u getVariable ["CQB_IsArrested", false]})
            && {((side group _by) getFriend (_u getVariable ["ALiVE_prisonerSide", side group _u])) < 0.6}
        };
        ALiVE_c2istar_fnc_canBeQuestioned = {
            params ["_prisoner", ["_atPrison", false]];
            !(_prisoner getVariable ["ALiVE_questioned", false])
            || {_atPrison && {(_prisoner getVariable ["ALiVE_questionedAt", ""]) == "field"}}
        };
        if (isServer) then {
            ALiVE_c2istar_fnc_surrender = {
                // _taken: already in the players' hands (cuffed or tied), so no hands-up of his own
                params ["_u", ["_taken", false]];
                if (!alive _u || {_u getVariable ["ALiVE_surrendered", false]}) exitWith {};
                _u setVariable ["ALiVE_surrendered", true, true];
                // his own side, kept: told to follow a player he joins that player's group
                _u setVariable ["ALiVE_prisonerSide", side group _u, true];
                // where he was taken: what he knows is about that ground, wherever he is questioned
                _u setVariable ["ALiVE_capturePos", getPosATL _u, true];
                // Off his profile first, the way the CSAR task and a takeover do, or the profile
                // deletes him from the players' hands when it despawns and brings him back armed.
                private _pid = _u getVariable ["profileID", ""];
                if (_pid isEqualType "" && {_pid != ""} && {!isNil "ALIVE_profileHandler"}) then {
                    private _prof = [ALIVE_profileHandler, "getProfile", _pid] call ALIVE_fnc_profileHandler;
                    if (!isNil "_prof") then {
                        // The last of them gone: the profile is finished, as the kill handler does it.
                        if !([_prof, "handleDeath", _u] call ALIVE_fnc_profileEntity) then {
                            [_prof, "clearVehicleAssignments"] call ALIVE_fnc_profileEntity;
                            [ALIVE_profileHandler, "unregisterProfile", _prof] call ALIVE_fnc_profileHandler;
                        };
                    };
                };
                private _g = createGroup [side group _u, true];
                _g setVariable ["ALIVE_profileIgnore", true, true];
                [_u] joinSilent _g;
                if (!_taken) then {
                    if (isClass (configFile >> "CfgPatches" >> "ace_captives")) then {
                        ["ace_captives_setSurrendered", [_u, true], _u] call CBA_fnc_targetEvent;
                    } else {
                        [_u, true] remoteExecCall ["setCaptive", _u];
                        [_u, ["Surrender", _u]] remoteExecCall ["action", _u];
                    };
                };
                [_u, { removeAllWeapons _this; _this disableAI "PATH"; _this disableAI "AUTOTARGET"; _this disableAI "TARGET" }] remoteExecCall ["call", _u];
                ["C2ISTAR: %1 (%2) surrendered at %3", name _u, side _g, mapGridPosition _u] call ALiVE_fnc_dump;
                // Gone once nobody is about, unless players have taken him with them: walking in a player's
                // group, or at a prison. Untied, nobody within 1 km; tied up or cuffed and left behind, nobody
                // within the Virtual AI System's spawn radius (A. Ares on Discord, 19 Oct: a tied prisoner left
                // where he was taken stayed for the whole mission). Checked until he's gone, so one left tied up
                // and released later is still removed.
                [_u] spawn {
                    params ["_u"];
                    waitUntil {
                        sleep 30;
                        !alive _u || {
                            // one on his way to base by Call for pickup, or delivered there, is removed by that instead
                            !isPlayer leader group _u && {!(_u getVariable ["ALiVE_prisonerCollecting", false])} && {!(_u getVariable ["ALiVE_prisonerDelivered", false])} && {
                                if (_u getVariable ["ace_captives_isHandcuffed", false] || {_u getVariable ["ALiVE_restrained", false]}) then {
                                    private _r = if (isNil "ALIVE_spawnRadius" || {!(ALIVE_spawnRadius isEqualType 0)}) then { 1500 } else { ALIVE_spawnRadius };
                                    !([getPosATL _u] call ALiVE_c2istar_fnc_atPrison) && {([getPosATL _u, _r max 1000] call ALiVE_fnc_anyPlayersInRange) == 0}
                                } else {
                                    ([getPosATL _u, 1000] call ALiVE_fnc_anyPlayersInRange) == 0
                                }
                            }
                        }
                    };
                    if (alive _u) then { deleteVehicle _u };
                };
            };
            addMissionEventHandler ["EntityKilled", {
                params ["_victim"];
                if ((missionNamespace getVariable ["ALiVE_c2istar_surrenderChance", 0]) <= 0) exitWith {};
                if (!(_victim isKindOf "CAManBase") || {isPlayer _victim}) exitWith {};
                private _g = group _victim;
                if (isNull _g || {_g getVariable ["ALiVE_surrenderRolled", false]}) exitWith {};
                private _alive = (units _g) select { alive _x && {!(_x isEqualTo _victim)} };
                if (_alive isEqualTo [] || {(_alive findIf { isPlayer _x }) >= 0}) exitWith {};
                private _size = _g getVariable ["ALiVE_surrenderSize", -1];
                if (_size < 0) then { _size = (count _alive) + 1; _g setVariable ["ALiVE_surrenderSize", _size] };
                if ((count _alive) > (_size / 2)) exitWith {};
                _g setVariable ["ALiVE_surrenderRolled", true];
                private _side = side _g;
                private _chance = missionNamespace getVariable ["ALiVE_c2istar_surrenderChance", 0];
                {
                    private _u = _x;
                    // one CQB Interactions has already made surrender or arrested is taken by the CQB watch below
                    if (vehicle _u isEqualTo _u && {!(_u getVariable ["CBQ_Interactions_JustSurrender", false])} && {!(_u getVariable ["CQB_IsArrested", false])} && {random 100 < _chance}
                        && {(allPlayers findIf { alive _x && {(_side getFriend side group _x) < 0.6} && {(_x distance _u) < 200} }) >= 0}) then {
                        [_u] call ALiVE_c2istar_fnc_surrender;
                    };
                } forEach _alive;
            }];
            // CQB Interactions (Workshop 3335065609): a soldier it has made surrender or arrested is taken by ALiVE
            // as a prisoner already in hand. That takes him off his profile, which would otherwise delete him when
            // the area despawns and bring him back armed, and lets him be questioned. The mod broadcasts both
            // flags. One walking in a player's group is left until he's out of it again.
            if (isClass (configFile >> "CfgPatches" >> "CQB_Interactions") && {isNil "ALiVE_c2istar_cqbWatch"}) then {
                ["C2ISTAR: CQB Interactions is loaded, so the soldiers it takes are held as prisoners here"] call ALiVE_fnc_dump;
                ALiVE_c2istar_cqbWatch = [] spawn {
                    while { true } do {
                        sleep 5;
                        {
                            if (alive _x && {!isPlayer _x} && {side group _x != civilian} && {!(_x getVariable ["ALiVE_surrendered", false])}
                                && {_x getVariable ["CBQ_Interactions_JustSurrender", false] || {_x getVariable ["CQB_IsArrested", false]}}
                                && {!isPlayer leader group _x}) then {
                                [_x, true] call ALiVE_c2istar_fnc_surrender;
                            };
                        } forEach allUnits;
                    };
                };
            };
            // Asked by a player's machine: answer with what the prisoner knows.
            // A task from what someone gave up (a prisoner at a prison, an informant at his debrief), for the asking side:
            // destroy an insurgent installation he named (his own Recruitment HQ first, for a recruiter), else the
            // nearest group he named; at Questioning Reveals Hostages and HVTs' chance a hostage rescue or an HVT
            // assassination at that place instead (Will501 on Discord, 23 Oct). One per side every 20 minutes, none
            // while the module's unasked player tasks are off. Returns [type, "hostage" | "hvt" | ""], or [] when none
            ALiVE_c2istar_fnc_raiseIntelTask = {
                params ["_from", "_reach", "_sideText", "_found", "_askSide", "_askFaction", "_enemyFaction", "_name", ["_ownHQ", objNull]];
                if !(missionNamespace getVariable ["ALiVE_c2istar_autoPlayerTasks", true]) exitWith {[]};
                if (isNil "ALIVE_eventLog" || {isNil "ALIVE_taskHandler"}) exitWith {[]};
                // every task this can raise needs the enemy's faction: none, and the side's 20-minute gap isn't spent
                if !(_enemyFaction isEqualType "" && {_enemyFaction != ""}) exitWith {[]};
                private _cooldownVar = format ["ALiVE_c2istar_intelTaskAt_%1", _askSide];
                if (time < (missionNamespace getVariable [_cooldownVar, -1e9]) + 1200) exitWith {[]};
                private _type = "";
                private _where = [];
                if (!isNull _ownHQ && {alive _ownHQ}) then { _type = "InsurgencyDestroyAssets"; _where = getPosATL _ownHQ };
                {
                    private _opcom = _x;
                    if (_where isEqualTo [] && {([_opcom, "side", ""] call ALiVE_fnc_HashGet) == _sideText}
                        && {([_opcom, "controltype", ""] call ALiVE_fnc_HashGet) == "asymmetric"}) then {
                        {
                            private _obj = _x;
                            private _c = [_obj, "center", [0,0,0]] call ALiVE_fnc_HashGet;
                            if (_where isEqualTo [] && {(_c distance2D _from) < _reach}
                                && {(["HQ", "depot", "factory"] findIf {
                                    alive ([_opcom, "convertObject", [_obj, _x, []] call ALiVE_fnc_HashGet] call ALiVE_fnc_OPCOM)
                                }) > -1}) then { _type = "InsurgencyDestroyAssets"; _where = _c };
                        } forEach ([_opcom, "objectives", []] call ALiVE_fnc_HashGet);
                    };
                } forEach (missionNamespace getVariable ["OPCOM_instances", []]);
                if (_where isEqualTo [] && {_found isNotEqualTo []}) then { _type = "DestroyInfantry"; _where = _found select 0 };
                if (_where isEqualTo []) exitWith {[]};
                // a hostage or an HVT where he said, at the module's chance; not instead of a recruiter's own HQ
                private _told = "";
                if (isNull _ownHQ && {random 100 < (missionNamespace getVariable ["ALiVE_c2istar_intelTaskVariety", 20])}) then {
                    _type = selectRandom ["Rescue", "Assassination"];
                    _told = ["hvt", "hostage"] select (_type == "Rescue");
                };
                private _players = [_askSide] call ALiVE_fnc_getPlayersDataSource;
                if ((_players select 1) isEqualTo []) exitWith {[]};
                missionNamespace setVariable [_cooldownVar, time];
                private _taskData = [format ["intel_%1_%2", _askSide, round time], "C2ISTAR", _askSide, _askFaction, _type, "Map", +_where,
                    [_players select 1, _players select 0], _enemyFaction, "Y", "Side"];
                [ALIVE_eventLog, "addEvent", ["TASK_GENERATE", _taskData, "C2ISTAR"] call ALIVE_fnc_event] call ALIVE_fnc_eventLog;
                ["C2ISTAR: %1's answer raised a %2 task for %3 at %4", _name, _type, _askSide, mapGridPosition _where] call ALiVE_fnc_dump;
                [_type, _told]
            };
            // Extract Informant, cold kind (fnc_taskInformantExfiltration): handed over, he is debriefed as a prisoner
            // at a prison is. The enemy round his town (3 km, six groups, those holding their ground first) go on the
            // task players' maps with the usual answer popup, their installations are revealed, and a task can follow
            ALiVE_c2istar_fnc_debriefInformant = {
                params ["_from", "_askSide", "_askFaction", "_enemyFaction", "_name", ["_playerUIDs", []]];
                private _eSide = if (_enemyFaction isEqualType "" && {_enemyFaction != ""}) then { _enemyFaction call ALiVE_fnc_factionSide } else { east };
                private _sideText = str _eSide;
                private _profiles = ([_from, 3000, [_sideText, "entity"]] call ALIVE_fnc_getNearProfiles) call BIS_fnc_arrayShuffle;
                private _moving = { count ([_this, "waypoints", []] call ALIVE_fnc_hashGet) > 0 };
                _profiles = (_profiles select { !(_x call _moving) }) + (_profiles select { _x call _moving });
                _profiles = _profiles select [0, 6];
                private _found = _profiles apply { +([_x, "position", [0, 0, 0]] call ALIVE_fnc_hashGet) };
                // what he tells becomes known to the side's AI Commander (ALIVE_fnc_taskKnownEnemy "report")
                ["report", _askSide, _found] call ALIVE_fnc_taskKnownEnemy;
                [_from, 3000, _eSide, _askSide, format ["informant %1", _name], _askFaction] call ALIVE_fnc_OPCOMToggleInstallations;
                private _raised = [_from, 3000, _sideText, _found, _askSide, _askFaction, _enemyFaction, _name] call ALiVE_c2istar_fnc_raiseIntelTask;
                private _told = if (_raised isEqualTo []) then { "" } else { _raised select 1 };
                // where the groups are now; the marks don't follow them (no tracking here), so none is called "on the move"
                ALiVE_c2istar_questionAnswer = [_name, _found, _eSide, "talked", _found apply { [] }, format ["%1_%2", round time, floor random 100000], _told];
                {
                    private _p = [_x] call ALIVE_fnc_getPlayerByUID;
                    if (!isNull _p) then {
                        if (local _p) then { ALiVE_c2istar_questionAnswer call ALiVE_c2istar_fnc_showAnswer } else { (owner _p) publicVariableClient "ALiVE_c2istar_questionAnswer" };
                    };
                } forEach _playerUIDs;
                ["C2ISTAR: informant %1 debriefed: %2 enemy positions, task %3", _name, count _found, if (_raised isEqualTo []) then {"none"} else {_raised select 0}] call ALiVE_fnc_dump;
                // Tablet Intel Log: where he was debriefed and how much he gave
                ["add", [_askSide, _askFaction, "informant", _from, format ["Informant %1 debriefed", _name],
                    format ["Marked %1 enemy positions within 3 km", count _found], "informant"]] call ALIVE_fnc_intelLog;
            };
            ALiVE_c2istar_fnc_interrogate = {
                params ["_prisoner", "_caller"];
                if (!alive _prisoner) exitWith {};
                // one the players took themselves becomes a prisoner now: off his profile, so he isn't brought back armed
                if (!(_prisoner getVariable ["ALiVE_surrendered", false]) && {[_prisoner, _caller] call ALiVE_c2istar_fnc_isHeld}) then {
                    [_prisoner, true] call ALiVE_c2istar_fnc_surrender;
                };
                // one fetched back to base by Call for pickup is questioned as at a prison, wherever base is
                private _atPrison = ([getPosATL _prisoner] call ALiVE_c2istar_fnc_atPrison) || {_prisoner getVariable ["ALiVE_prisonerDelivered", false]};
                private _pSide = _prisoner getVariable ["ALiVE_prisonerSide", side group _prisoner];
                private _sideText = str _pSide;
                private _found = [];
                // at a prison he is asked about the ground where he was taken; in the field, where he stands
                private _from = if (_atPrison) then { _prisoner getVariable ["ALiVE_capturePos", getPosATL _prisoner] } else { getPosATL _prisoner };
                // for each place in _found: where that group is heading ([] when it holds its ground), and its profile
                // (Will501 on Discord, 20 Oct: a mark on a group that had moved on was empty when players got there)
                private _dests = [];
                private _ids = [];
                // how it went, for the answer: "refused", "talked", or "asked" (already questioned, the second of two
                // players asking at once, or the prison not seen alike here and on the asker's machine)
                private _outcome = "refused";
                // "hostage" or "hvt" when the task his answer raised is a rescue or an assassination
                private _told = "";
                if !([_prisoner, _atPrison] call ALiVE_c2istar_fnc_canBeQuestioned) then {
                    _outcome = "asked";
                } else {
                    _prisoner setVariable ["ALiVE_questioned", true, true];
                    _prisoner setVariable ["ALiVE_questionedAt", ["field", "prison"] select _atPrison, true];
                    // an insurgent recruiter who gave himself up always talks, and knows the ground further out; so
                    // does any prisoner questioned at a prison, and he gives up more. In the field a prisoner who lies
                    // always talks; the rest talk seven times in ten, as before.
                    private _recruiter = _prisoner getVariable ["ALiVE_INS_recruiterCaptured", false];
                    private _reach = [2000, 3000] select (_recruiter || _atPrison);
                    private _lie = !_atPrison && {!_recruiter} && {random 100 < (missionNamespace getVariable ["ALiVE_c2istar_fieldLieChance", 0])};
                    if (_lie || {_recruiter} || {_atPrison} || {random 100 >= 30}) then {
                        _outcome = "talked";
                        private _profiles = ([_from, _reach, [_sideText, "entity"]] call ALIVE_fnc_getNearProfiles) call BIS_fnc_arrayShuffle;
                        // groups holding their ground first: he knows where they are, and they'll still be there. Measured
                        // on Altis, over half the groups moved more than 300 m in the ten minutes a mark stays
                        private _moving = { count ([_this, "waypoints", []] call ALIVE_fnc_hashGet) > 0 };
                        _profiles = (_profiles select { !(_x call _moving) }) + (_profiles select { _x call _moving });
                        _profiles = _profiles select [0, [4, 6] select _atPrison];
                        _found = _profiles apply { +([_x, "position", [0, 0, 0]] call ALIVE_fnc_hashGet) };
                        _dests = _profiles apply {
                            private _w = [_x, "waypoints", []] call ALIVE_fnc_hashGet;
                            if (_w isEqualTo []) then { [] } else { +([_w select 0, "position", []] call ALIVE_fnc_hashGet) }
                        };
                        _ids = _profiles apply { [_x, "profileID", ""] call ALIVE_fnc_hashGet };
                        if (_lie) then {
                            // a lie: as many places, none of them right, 800 m to 2 km off (on land when one of eight
                            // tries finds some, on the map); and no installations
                            _found = _found apply {
                                private _p = _x;
                                private _fake = _p;
                                for "_i" from 1 to 8 do {
                                    _fake = _p getPos [800 + random 1200, random 360];
                                    _fake = [((_fake select 0) max 0) min worldSize, ((_fake select 1) max 0) min worldSize, 0];
                                    if (!surfaceIsWater _fake) exitWith {};
                                };
                                _fake
                            };
                            _dests = _found apply { [] };
                            _ids = [];
                            ["C2ISTAR: %1 lied under questioning", name _prisoner] call ALiVE_fnc_dump;
                        } else {
                            [_from, _reach, _pSide, if (isNull _caller) then {""} else {str side group _caller}, format ["prisoner %1", name _prisoner], if (isNull _caller) then {""} else {faction _caller}] call ALIVE_fnc_OPCOMToggleInstallations;
                            // what he gives up becomes known to the asker's AI Commander (ALIVE_fnc_taskKnownEnemy "report");
                            // a lie above doesn't
                            if (!isNull _caller) then { ["report", str side group _caller, _found] call ALIVE_fnc_taskKnownEnemy };
                            // a captured recruiter names his own Recruitment HQ exactly, however far away it is, while it
                            // still stands (A. Ares on Discord, 19 Oct): it's revealed, marked first, and is what a prison
                            // answer's task goes after
                            private _ownHQ = _prisoner getVariable ["ALiVE_INS_recruiterHQ", objNull];
                            if (_recruiter && {!isNull _ownHQ} && {alive _ownHQ}) then {
                                [getPosATL _ownHQ, 50, _pSide, if (isNull _caller) then {""} else {str side group _caller}, format ["prisoner %1", name _prisoner], if (isNull _caller) then {""} else {faction _caller}] call ALIVE_fnc_OPCOMToggleInstallations;
                                _found = [getPosATL _ownHQ] + _found;
                                _dests = [[]] + _dests;
                                _ids = [""] + _ids;
                            };
                            // What he gives up at a prison becomes a task for the asker's side (Will501 on Discord, 18 Oct):
                            // one per prisoner, raised by ALiVE_c2istar_fnc_raiseIntelTask (which also holds the side's
                            // 20-minute gap and the module's player-tasks switch)
                            if (_atPrison && {!(_prisoner getVariable ["ALiVE_questionTaskRaised", false])} && {!isNull _caller}) then {
                                private _raised = [_from, _reach, _sideText, _found, str side group _caller, faction _caller, faction _prisoner, name _prisoner,
                                    [objNull, _prisoner getVariable ["ALiVE_INS_recruiterHQ", objNull]] select _recruiter] call ALiVE_c2istar_fnc_raiseIntelTask;
                                if (_raised isNotEqualTo []) then {
                                    _prisoner setVariable ["ALiVE_questionTaskRaised", true];
                                    _told = _raised select 1;
                                };
                            };
                        };
                    };
                };
                // Tablet Intel Log: where he was questioned and what came of it; a lie is logged as an answer like any other
                if (!isNull _caller) then {
                    ["add", [str side group _caller, faction _caller, "prisoner", _from,
                        format ["Prisoner %1 questioned (%2)", name _prisoner, ["in the field", "at a prison"] select _atPrison],
                        switch (_outcome) do {
                            case "talked": { format ["Talked: marked %1 enemy positions", count _found] };
                            case "asked": { "Already questioned" };
                            default { "Refused to talk" };
                        }, "prisoner"]] call ALIVE_fnc_intelLog;
                };
                private _key = format ["%1_%2", round time, floor random 100000];
                ALiVE_c2istar_questionAnswer = [name _prisoner, _found, _pSide, _outcome, _dests, _key, _told];
                private _remote = isPlayer _caller && {!(local _caller)};
                if (_remote) then { (owner _caller) publicVariableClient "ALiVE_c2istar_questionAnswer" } else { ALiVE_c2istar_questionAnswer call ALiVE_c2istar_fnc_showAnswer };
                // a group on the move: its mark goes with it, and the place it's heading with its next waypoint, every
                // 10 s for the ten minutes the marks stay. A group that's gone keeps its last place
                if (_ids isNotEqualTo [] && {_dests findIf { _x isNotEqualTo [] } > -1}) then {
                    [_key, _ids, _dests, _caller, _remote] spawn {
                        params ["_key", "_ids", "_dests", "_caller", "_remote"];
                        private _end = time + 600;
                        while { time < _end && {!isNull _caller} } do {
                            sleep 10;
                            private _rows = [];
                            {
                                if ((_dests select _forEachIndex) isNotEqualTo []) then {
                                    private _p = [ALIVE_profileHandler, "getProfile", _x] call ALIVE_fnc_profileHandler;
                                    if (!isNil "_p" && {_p isEqualType []}) then {
                                        private _w = [_p, "waypoints", []] call ALIVE_fnc_hashGet;
                                        _rows pushBack [_forEachIndex, +([_p, "position", [0, 0, 0]] call ALIVE_fnc_hashGet),
                                            if (_w isEqualTo []) then { [] } else { +([_w select 0, "position", []] call ALIVE_fnc_hashGet) }];
                                    };
                                };
                            } forEach _ids;
                            if (_rows isNotEqualTo []) then {
                                ALiVE_c2istar_intelTrack = [_key, _rows];
                                if (_remote) then { (owner _caller) publicVariableClient "ALiVE_c2istar_intelTrack" } else { ALiVE_c2istar_intelTrack call ALiVE_c2istar_fnc_trackIntel };
                            };
                        };
                    };
                };
            };
            // Asked and answered by broadcast, so a mission's remote-execution whitelist can't stop it.
            "ALiVE_c2istar_questionAsk" addPublicVariableEventHandler { (_this select 1) call ALiVE_c2istar_fnc_interrogate };
            // A Recon task's team moves one of its observation posts to a spot of its own (Will501 on Discord, 29 Oct):
            // the OP nearer the click moves there, if the spot is on land, 250 to 900 m from the objective with a clear
            // line of sight to it, and at least 60 degrees round from the other OP (45 from each of the others when the
            // task has four). An OP already watched from for its full minute stays where it is. The time spent at a moved
            // OP starts again.
            ALiVE_c2istar_fnc_reconMoveOP = {
                params [["_player", objNull], ["_pos", []]];
                if (isNull _player || {count _pos < 2} || {isNil "ALiVE_TaskHandler"}) exitWith {};
                private _fnc_tell = { [localize "STR_ALIVE_C2ISTAR", _this] remoteExec ["ALIVE_fnc_sendHint", owner _player] };
                private _uid = getPlayerUID _player;
                private _managed = [ALiVE_TaskHandler, "managedTaskParams"] call ALIVE_fnc_hashGet;
                private _params = nil;
                {
                    private _p = [_managed, _x] call ALIVE_fnc_hashGet;
                    if (isNil "_params" && {!isNil "_p"} && {!isNil {[_p, "ops"] call ALIVE_fnc_hashGet}} && {!isNil {[_p, "opDwell"] call ALIVE_fnc_hashGet}}) then {
                        private _parent = [ALiVE_TaskHandler, "getTask", _x] call ALiVE_fnc_TaskHandler;
                        if (!isNil "_parent" && {_uid in ((_parent select 7) select 0)} && {!((_parent select 8) in ["Succeeded", "Failed", "Canceled"])}) then { _params = _p };
                    };
                } forEach (_managed select 1);
                if (isNil "_params") exitWith { "You have no Recon task with observation posts to move." call _fnc_tell };
                private _target = [_params, "target"] call ALIVE_fnc_hashGet;
                private _ops = [_params, "ops"] call ALIVE_fnc_hashGet;
                private _dwell = [_params, "opDwell"] call ALIVE_fnc_hashGet;
                _pos = [_pos select 0, _pos select 1, 0];
                // two OPs, or four with Recon Task OPs at 4: the nearest one not yet watched from for its full time moves
                private _open = [];
                { if ((_dwell param [_forEachIndex, 0]) < (missionNamespace getVariable ["ALiVE_c2istar_reconHold", 60])) then { _open pushBack _forEachIndex } } forEach _ops;
                if (_open isEqualTo []) exitWith { "Every observation post has been watched from already." call _fnc_tell };
                private _byDist = _open apply { [_pos distance2D (_ops select _x), _x] };
                _byDist sort true;
                private _i = (_byDist select 0) select 1;
                private _d = _pos distance2D _target;
                if (surfaceIsWater _pos) exitWith { "An observation post has to be on land." call _fnc_tell };
                if (_d < 250 || {_d > 900}) exitWith { format ["An observation post has to be 250 to 900 m from the objective; that spot is %1 m.", round _d] call _fnc_tell };
                private _eye = AGLToASL [_pos select 0, _pos select 1, 1.8];
                private _tEye = AGLToASL [_target select 0, _target select 1, 0];
                _tEye set [2, (_tEye select 2) + 2];
                if (terrainIntersectASL [_eye, _tEye]) exitWith { "The ground blocks the view of the objective from there; pick a spot that can see it." call _fnc_tell };
                // 60 degrees from the other OP, or 45 from each of the others when there are four
                private _sep = [60, 45] select (count _ops > 2);
                private _tooClose = (_ops findIf {
                    private _diff = abs ((_target getDir _pos) - (_target getDir _x)) % 360;
                    _x isNotEqualTo (_ops select _i) && {(_diff min (360 - _diff)) < _sep}
                }) >= 0;
                if (_tooClose) exitWith { "That's too close round to another observation post; they need to watch from different sides." call _fnc_tell };
                _ops set [_i, _pos];
                _dwell set [_i, 0];
                [_params, "ops", _ops] call ALIVE_fnc_hashSet;
                [_params, "opDwell", _dwell] call ALIVE_fnc_hashSet;
                private _row = [ALiVE_TaskHandler, "getTask", ([_params, "taskIDs"] call ALIVE_fnc_hashGet) select (2 + _i)] call ALiVE_fnc_TaskHandler;
                if (!isNil "_row") then {
                    _row set [3, _pos];
                    [ALiVE_TaskHandler, "TASK_UPDATE", _row] call ALiVE_fnc_TaskHandler;
                };
                format ["Observation post %1 moved to grid %2.", _i + 1, mapGridPosition _pos] call _fnc_tell;
                ["C2ISTAR: %1 moved recon OP %2 to %3", name _player, _i + 1, mapGridPosition _pos] call ALiVE_fnc_dump;
            };
            "ALiVE_c2istar_reconMoveOP" addPublicVariableEventHandler { (_this select 1) call ALiVE_c2istar_fnc_reconMoveOP };
            // A player asks HQ for a SITREP by radio (Fitz on Discord, 9 Nov): with a radio or at a command point, once
            // every 5 minutes, he hears back after 20 to 40 seconds how many enemy groups are within 2 km of him, by
            // compass direction and rough distance. For missions where the map shows little or nothing.
            ALiVE_c2istar_fnc_sitrepRequest = {
                params [["_player", objNull]];
                if (isNull _player || {!alive _player}) exitWith {};
                private _fnc_tell = { [localize "STR_ALIVE_C2ISTAR", _this] remoteExec ["ALIVE_fnc_sendHint", owner _player] };
                if !(["Radios,ACE3_Radios,TFAR_Radios", "", [], _player] call ALIVE_fnc_playerHasAccessItems) exitWith {
                    "You need a radio, or a command point, to reach HQ." call _fnc_tell;
                };
                if (isNil "ALiVE_c2istar_sitrepAt") then { ALiVE_c2istar_sitrepAt = createHashMap };
                private _uid = getPlayerUID _player;
                private _wait = (ALiVE_c2istar_sitrepAt getOrDefault [_uid, -1e6]) + 300 - time;
                if (_wait > 0) exitWith { format ["HQ is busy. Ask again in %1 minutes.", ceil (_wait / 60)] call _fnc_tell };
                ALiVE_c2istar_sitrepAt set [_uid, time];
                "HQ copies. Stand by for SITREP." call _fnc_tell;
                [_player, _fnc_tell] spawn {
                    params ["_player", "_fnc_tell"];
                    sleep (20 + random 20);
                    if (isNull _player || {!alive _player}) exitWith {};
                    private _pos = getPosATL _player;
                    private _mySide = side group _player;
                    private _enemy = [east, west, resistance] select { (_mySide getFriend _x) < 0.6 };
                    private _counts = createHashMap;
                    {
                        private _sideText = [[_x] call ALIVE_fnc_sideObjectToNumber] call ALIVE_fnc_sideNumberToText;
                        {
                            private _p = [_x, "position", []] call ALIVE_fnc_hashGet;
                            if (count _p > 1) then {
                                if (!isNil "ALiVE_c2istar_fnc_reportedPos") then { _p = [[_x, "profileID", ""] call ALIVE_fnc_hashGet, _p] call ALiVE_c2istar_fnc_reportedPos };
                                private _dir = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"] select (round ((_pos getDir _p) / 45) mod 8);
                                private _band = "under 500 m";
                                if ((_pos distance2D _p) >= 1000) then { _band = "1 to 2 km" } else { if ((_pos distance2D _p) >= 500) then { _band = "500 m to 1 km" } else { _band = "under 500 m" } };
                                private _key = _band + " " + _dir;
                                _counts set [_key, (_counts getOrDefault [_key, 0]) + 1];
                            };
                        } forEach ([_pos, 2000, [_sideText, "entity"]] call ALIVE_fnc_getNearProfiles);
                    } forEach _enemy;
                    private _lines = (keys _counts) apply { format ["%1 group%2 %3", _counts get _x, ["s", ""] select ((_counts get _x) == 1), _x] };
                    _lines sort true;
                    private _text = if (_lines isEqualTo []) then {
                        format ["SITREP for grid %1: no enemy reported within 2 km.", mapGridPosition _pos]
                    } else {
                        format ["SITREP for grid %1, enemy reported within 2 km:
%2", mapGridPosition _pos, _lines joinString "
"]
                    };
                    _text call _fnc_tell;
                    ["C2ISTAR: SITREP for %1 at %2: %3 reports", name _player, mapGridPosition _pos, count _lines] call ALiVE_fnc_dump;
                };
            };
            "ALiVE_c2istar_sitrepAsk" addPublicVariableEventHandler { [_this select 1] call ALiVE_c2istar_fnc_sitrepRequest };
        };
        if (hasInterface) then {
            // A tablet's Back on its first page (#1089): closes it and opens the C2ISTAR menu again, at its list of
            // tablets, rather than leaving the player to close it and find the menu key. The menu is CBA's popup,
            // opened with the parameters it was added with; it waits for the tablet to have gone first.
            ALiVE_c2istar_fnc_backToMenu = {
                closeDialog 0;
                [] spawn {
                    private _t = diag_tickTime;
                    waitUntil { !dialog || {diag_tickTime - _t > 2} };
                    uiSleep 0.05;
                    ["player", [] call ALiVE_fnc_menuKeys, -9500, ["call ALiVE_fnc_C2MenuDef", ["C2ISTAR", "alive_flexiMenu_rscPopup"]]] call CBA_fnc_flexiMenu_openMenuByDef;
                };
            };
            ALiVE_c2istar_fnc_showAnswer = {
                params ["_name", "_positions", "_side", ["_outcome", "refused"], ["_dests", []], ["_key", ""], ["_told", ""]];
                if (_key == "") then { _key = str round time };
                private _prefix = switch (_side) do { case west: {"b_"}; case east: {"o_"}; case resistance: {"n_"}; default {"o_"} };
                private _fnc_tell = { if (isNull findDisplay 9260) then { [localize "STR_ALIVE_C2ISTAR", _this] call ALIVE_fnc_sendHint } else { ((findDisplay 9260) displayCtrl 92602) ctrlSetStructuredText text _this } };
                private _toldLine = switch (_told) do {
                    case "hostage": { " He also told you where they hold a hostage: the rescue is on your tablet." };
                    case "hvt": { " He also told you where one of their commanders is: the task is on your tablet." };
                    default { "" };
                };
                if (_positions isEqualTo []) exitWith {
                    ((format [switch (_outcome) do {
                        case "asked": { "%1 has already told you what they know." };
                        case "talked": { "%1 talked, but knows of no enemy near there." };
                        default { "%1 won't tell you anything." };
                    }, _name]) + _toldLine) call _fnc_tell
                };
                private _movingCount = 0;
                {
                    private _dest = _dests param [_forEachIndex, []];
                    private _m = createMarkerLocal [format ["ALiVE_c2istar_pow_%1_%2", _key, _forEachIndex], _x];
                    _m setMarkerTypeLocal (_prefix + "unknown");
                    _m setMarkerTextLocal format [["%1 says: enemy here", "%1 says: enemy moving"] select (_dest isNotEqualTo []), _name];
                    ["adopt", [_m, markerText _m, 55, "auto", {}, [], "auto"]] call ALiVE_fnc_mapPins;
                    private _gone = [_m];
                    if (_dest isNotEqualTo []) then {
                        _movingCount = _movingCount + 1;
                        private _d = createMarkerLocal [format ["ALiVE_c2istar_pow_%1_%2_to", _key, _forEachIndex], _dest];
                        // ALiVE's route-end pin when the player has its pins on, Arma's mil_end otherwise
                        private _dType = ["pinType", ["mil_end", "routeend"]] call ALiVE_fnc_mapPins;
                        private _sideCol = ["ColorWEST", "ColorEAST", "ColorGUER"] param [[west, east, resistance] find _side, "ColorEAST"];
                        _d setMarkerTypeLocal _dType;
                        _d setMarkerColorLocal ([_sideCol, "Default"] select (_dType != "mil_end"));
                        _d setMarkerAlphaLocal 0.6;
                        _d setMarkerTextLocal format ["%1 says: heading here", _name];
                        ["adopt", [_d, markerText _d, 50, _sideCol, {}, [], "auto"]] call ALiVE_fnc_mapPins;
                        _gone pushBack _d;
                    };
                    [_gone] spawn { sleep 600; { deleteMarkerLocal _x } forEach (_this select 0) };
                } forEach _positions;
                (format ["%1 talked: %2 enemy positions he knows of are on your map for ten minutes%3.%4", _name, count _positions,
                    ["", format ["; %1 of them on the move, and their marks follow them", _movingCount]] select (_movingCount > 0),
                    _toldLine]) call _fnc_tell;
            };
            "ALiVE_c2istar_questionAnswer" addPublicVariableEventHandler { (_this select 1) call ALiVE_c2istar_fnc_showAnswer };
            // where the groups on the move are now: their marks follow them, until the marks are gone
            ALiVE_c2istar_fnc_trackIntel = {
                params ["_key", "_rows"];
                {
                    _x params ["_i", "_pos", "_dest"];
                    private _m = format ["ALiVE_c2istar_pow_%1_%2", _key, _i];
                    if (getMarkerType _m != "") then {
                        _m setMarkerPosLocal _pos;
                        private _d = _m + "_to";
                        if (getMarkerType _d != "" && {_dest isNotEqualTo []}) then { _d setMarkerPosLocal _dest };
                    };
                } forEach _rows;
            };
            "ALiVE_c2istar_intelTrack" addPublicVariableEventHandler { (_this select 1) call ALiVE_c2istar_fnc_trackIntel };
            ALiVE_c2istar_fnc_askQuestion = {
                params ["_target", "_caller"];
                ALiVE_c2istar_questionAsk = [_target, _caller];
                if (isServer) then { ALiVE_c2istar_questionAsk call ALiVE_c2istar_fnc_interrogate } else { publicVariableServer "ALiVE_c2istar_questionAsk" };
            };
            ALiVE_c2istar_fnc_canQuestion = {
                params ["_target", "_caller"];
                !isNull _target && {alive _target} && {_target getVariable ["ALiVE_surrendered", false] || {[_target, _caller] call ALiVE_c2istar_fnc_isHeld}}
                && {[_target, [getPosATL _target] call ALiVE_c2istar_fnc_atPrison] call ALiVE_c2istar_fnc_canBeQuestioned} && {(_caller distance _target) < 3}
            };
        };

        // One "Talk to soldier" opens the soldier interaction window, on a prisoner or on a
        // friendly soldier (ALiVE_fnc_C2ISTARSoldierInteract), from the scroll wheel, ACE or
        // both, as Talk to Soldier Interaction says. Auto is ACE when it's loaded, else the
        // scroll wheel; ACE without ACE loaded falls back to the scroll wheel.
        if (isNil "ALiVE_c2istar_soldierInteractInit") then {
            ALiVE_c2istar_soldierInteractInit = true;
            ["init"] call ALiVE_fnc_C2ISTARSoldierInteract;
            if (hasInterface) then {
                private _ui = toUpper str (_logic getVariable ["talkInterface", "AUTO"]);
                // the player's own choice in Addon Options > ALiVE > Game wins over the module's (#1083); ACE
                // without ACE loaded still falls back to the scroll wheel below
                private _prefUI = missionNamespace getVariable ["ALiVE_prefInterface", "MODULE"];
                if (_prefUI != "MODULE") then { _ui = _prefUI };
                [_ui] spawn {
                    params ["_ui"];
                    private _hasAce = isClass (configFile >> "CfgPatches" >> "ace_interact_menu");
                    private _useAce = _hasAce && {(_ui find "SCROLL") < 0};
                    private _useScroll = !_hasAce || {(_ui find "SCROLL") >= 0} || {(_ui find "BOTH") >= 0};
                    waitUntil { sleep 1; !isNull player };
                    if (_useScroll) then {
                        ALiVE_c2istar_talkAdd = {
                            _this addAction [(localize "STR_ALIVE_C2ISTAR_SI_TALK") call ALiVE_fnc_actionTitle, { ["open", [cursorObject]] call ALiVE_fnc_C2ISTARSoldierInteract }, nil, 1.4, false, true, "",
                                "['canTalk', [cursorObject, _this]] call ALiVE_fnc_C2ISTARSoldierInteract", 4];
                        };
                        player call ALiVE_c2istar_talkAdd;
                        player addEventHandler ["Respawn", { params ["_unit"]; _unit call ALiVE_c2istar_talkAdd }];
                    };
                    if (_useAce) then {
                        waitUntil { sleep 1; !isNil "ace_interact_menu" && {!isNull ace_player} };
                        private _action = ["ALiVE_TalkSoldier", localize "STR_ALIVE_C2ISTAR_SI_TALK", "", { ["open", [_target]] call ALiVE_fnc_C2ISTARSoldierInteract },
                            { ["canTalk", [_target, _player]] call ALiVE_fnc_C2ISTARSoldierInteract }] call ace_interact_menu_fnc_createAction;
                        ["CAManBase", 0, ["ACE_MainActions"], _action, true] call ace_interact_menu_fnc_addActionToClass;
                    };
                };
            };
        };

// Read once into a global so the task handler and the menu can both see it without
// reaching for the module every time. The server broadcasts it so a change made from
// the menu reaches everyone.
ALiVE_c2istar_autoPlayerTasks = [_logic, "autoPlayerTasks"] call MAINCLASS;
if (isServer) then { publicVariable "ALiVE_c2istar_autoPlayerTasks" };

// Same again for how long a kind of order is passed over. Read where a request is handled,
// which runs on the server, but broadcast so it reads the same everywhere.
ALiVE_c2istar_orderRepeatBlock = [_logic, "orderRepeatBlock"] call MAINCLASS;
if (isServer) then { publicVariable "ALiVE_c2istar_orderRepeatBlock" };

// The Access Item attributes are put on the module by the Eden expression, which runs
// on the server and does not broadcast. The tablet and ACE gates read them off the
// module on the machine they run on, so on a dedicated server a client never receives
// them and falls back to the LaserDesignators default, quietly ignoring whatever the
// mission asked for. The host is the server, so the host alone gets the real value,
// which reads in game as "only the host has the tablet". Broadcast them, the way
// Combat Support already does for its own pair. (#958, which was only fixed there)
if (isServer) then {
    _logic setVariable ["c2_item", _logic getVariable ["c2_item", DEFAULT_C2_ITEM], true];
    _logic setVariable ["c2_item_custom", _logic getVariable ["c2_item_custom", DEFAULT_C2_ITEM_CUSTOM], true];
    // rank, slot and condition access, read on each player's machine (ALIVE_fnc_playerHasAccessRole)
    { _logic setVariable [_x, _logic getVariable [_x, ""], true] } forEach ["ALiVE_accessRank", "ALiVE_accessSlots", "ALiVE_accessCondition"];

    // Command Point Classes: every object of these classes is a command post within the radius, read by
    // ALiVE_fnc_playerHasAccessItems on each player's machine, so broadcast once here.
    private _pointClasses = _logic getVariable ["accessPointClasses", ""];
    ALiVE_accessPointClasses = if (_pointClasses isEqualType "") then {
        (_pointClasses call ALiVE_fnc_stringListToArray) select {
            private _known = _x != "" && {isClass (configFile >> "CfgVehicles" >> _x)};
            if (!_known && {_x != ""}) then { ["ALiVE C2ISTAR: Command Point Classes has %1, which isn't a vehicle or object class, so it's left out", _x] call ALiVE_fnc_dump };
            _known
        }
    } else { [] };
    // capped at 200 m: the menus ask every frame they're open, and that's a search of this radius per class
    private _pointRadius = _logic getVariable ["accessPointRadius", 10];
    if (_pointRadius isEqualType "") then { _pointRadius = parseNumber _pointRadius };
    ALiVE_accessPointRadius = if (_pointRadius isEqualType 0 && {_pointRadius > 0}) then { _pointRadius min 200 } else { 10 };
    publicVariable "ALiVE_accessPointClasses";
    publicVariable "ALiVE_accessPointRadius";
};

        private _taskMinDistance = [_logic, "taskMinDistance"] call MAINCLASS;
        private _taskMaxDistance = [_logic, "taskMaxDistance"] call MAINCLASS;
        private _vipPanicTimeout = [_logic, "vipPanicTimeout"] call MAINCLASS;
        private _csarTimeout = [_logic, "csarTimeout"] call MAINCLASS;
        private _filterEnemyFactions = [_logic, "filterEnemyFactions"] call MAINCLASS;
        private _civicStateEnabled = [_logic, "civicStateEnabled"] call MAINCLASS;
        private _civicTrustSuccessMultiplier = [_logic, "civicTrustSuccessMultiplier"] call MAINCLASS;
        private _civicTrustFailureMultiplier = [_logic, "civicTrustFailureMultiplier"] call MAINCLASS;
        private _civicSecuritySuccessMultiplier = [_logic, "civicSecuritySuccessMultiplier"] call MAINCLASS;
        private _civicSecurityFailureMultiplier = [_logic, "civicSecurityFailureMultiplier"] call MAINCLASS;
        private _civicServicesSuccessMultiplier = [_logic, "civicServicesSuccessMultiplier"] call MAINCLASS;
        private _civicServicesFailureMultiplier = [_logic, "civicServicesFailureMultiplier"] call MAINCLASS;
        private _civicCooldownMultiplier = [_logic, "civicCooldownMultiplier"] call MAINCLASS;
        private _civicDuplicateTaskPenalty = [_logic, "civicDuplicateTaskPenalty"] call MAINCLASS;
        private _civicEnabledTaskFamiliesRaw = [_logic, "civicEnabledTaskFamilies"] call MAINCLASS;
        private _civicTaskWeightsRaw = [_logic, "civicTaskWeights"] call MAINCLASS;
        private _civicDebugIntel = [_logic, "civicDebugIntel"] call MAINCLASS;
        private _normalizeTaskFamilyList = {
            params [["_raw", "", [""]]];
            private _result = [];
            {
                private _entry = toUpper _x;
                if !(_entry isEqualTo "") then {
                    _result pushBackUnique _entry;
                };
            } forEach (_raw splitString ",; ");
            _result
        };
        private _parseTaskWeights = {
            params [["_raw", "", [""]]];
            private _weights = [] call ALIVE_fnc_hashCreate;
            {
                if !(_x isEqualTo "") then {
                    private _parts = _x splitString "=";
                    if (count _parts > 0) then {
                        private _taskName = toUpper (_parts select 0);
                        private _taskWeight = 1;
                        if (count _parts > 1) then {
                            _taskWeight = parseNumber (_parts select 1);
                        };
                        [_weights, _taskName, _taskWeight max 0] call ALIVE_fnc_hashSet;
                    };
                };
            } forEach (_raw splitString ",;");
            _weights
        };
        private _civicEnabledTaskFamilies = [_civicEnabledTaskFamiliesRaw] call _normalizeTaskFamilyList;
        private _civicTaskWeights = [_civicTaskWeightsRaw] call _parseTaskWeights;
        private _allCivicTasks = ["AidDelivery", "SupplyConvoy", "MeetLocalLeader", "VIPEscort", "SecureCommunityEvent", "RepairCriticalService", "MedicalOutreach", "CheckpointPartnership", "InformantExfiltration", "MarketReopening"];

        // NONE, saved when every family is unticked, means none. Empty still means every family,
        // as it always has, so a mission saved before the picker keeps them all.
        if (_civicEnabledTaskFamilies isEqualTo ["NONE"]) then {
            _civicEnabledTaskFamilies = [];
        } else {
            if (_civicEnabledTaskFamilies isEqualTo []) then {
                _civicEnabledTaskFamilies = _allCivicTasks apply {toUpper _x};
            };
        };
        {
            if !((toUpper _x) in (_civicTaskWeights select 1)) then {
                [_civicTaskWeights, toUpper _x, 1] call ALIVE_fnc_hashSet;
            };
        } forEach _allCivicTasks;

        missionNamespace setVariable ["ALIVE_taskMinDistance", (_taskMinDistance max 0), true];
        // a maximum not above the minimum would leave nothing in range: ignored, and said so
        if (_taskMaxDistance > 0 && {_taskMinDistance > 0} && {_taskMaxDistance <= _taskMinDistance}) then {
            ["C2ISTAR - Maximum Task Distance %1 is not above Minimum Task Distance %2, so it is ignored", _taskMaxDistance, _taskMinDistance] call ALiVE_fnc_dump;
            _taskMaxDistance = 0;
        };
        missionNamespace setVariable ["ALIVE_taskMaxDistance", (_taskMaxDistance max 0), true];

        // Task Blacklist (#729): marker names, comma separated. Generated tasks don't pick a target
        // inside any of them. A name with no marker is reported once and left out.
        private _taskBlacklist = _logic getVariable ["taskBlacklist", ""];
        if (_taskBlacklist isEqualType "") then { _taskBlacklist = (_taskBlacklist splitString ", ") select { _x != "" } };
        if !(_taskBlacklist isEqualType []) then { _taskBlacklist = [] };
        private _missing = _taskBlacklist select { markerShape _x == "" };
        if (_missing isNotEqualTo []) then { ["ALiVE C2ISTAR: Task Blacklist marker(s) not found, ignored: %1", _missing] call ALiVE_fnc_dump };
        missionNamespace setVariable ["ALIVE_taskBlacklistMarkers", _taskBlacklist - _missing, true];
        missionNamespace setVariable ["ALIVE_taskVipPanicTimeout", (_vipPanicTimeout max 30), true];
        missionNamespace setVariable ["ALIVE_taskCsarTimeout", (_csarTimeout max MIN_CSAR_TIMEOUT), true];
        // CSAR Starts At The Crash Site (A. Ares on Discord): the rescue opens with a search of the wreck
        private _csarCrashFirst = _logic getVariable ["csarCrashFirst", "false"];
        if (_csarCrashFirst isEqualType "") then { _csarCrashFirst = (toLower _csarCrashFirst) == "true" };
        missionNamespace setVariable ["ALIVE_taskCsarCrashFirst", _csarCrashFirst isEqualTo true, true];
        // Capture Enemy Pilots (AshTray on Discord): an enemy pilot nobody on his side can rescue is a capture task.
        // "race" (A. Ares on Discord): with players on both sides, the rescue and the capture are offered together.
        private _csarCaptureEnemy = toLower format ["%1", _logic getVariable ["csarCaptureEnemy", "false"]];
        missionNamespace setVariable ["ALIVE_taskCsarCaptureEnemy", _csarCaptureEnemy in ["true", "race"], true];
        missionNamespace setVariable ["ALIVE_taskCsarCaptureRace", _csarCaptureEnemy == "race", true];
        missionNamespace setVariable ["ALIVE_c2istar_filterEnemyFactions", _filterEnemyFactions, true];
        missionNamespace setVariable ["ALIVE_civicStateEnabled", _civicStateEnabled, true];
        missionNamespace setVariable ["ALIVE_civicTrustSuccessMultiplier", (_civicTrustSuccessMultiplier max 0), true];
        missionNamespace setVariable ["ALIVE_civicTrustFailureMultiplier", (_civicTrustFailureMultiplier max 0), true];
        missionNamespace setVariable ["ALIVE_civicSecuritySuccessMultiplier", (_civicSecuritySuccessMultiplier max 0), true];
        missionNamespace setVariable ["ALIVE_civicSecurityFailureMultiplier", (_civicSecurityFailureMultiplier max 0), true];
        missionNamespace setVariable ["ALIVE_civicServicesSuccessMultiplier", (_civicServicesSuccessMultiplier max 0), true];
        missionNamespace setVariable ["ALIVE_civicServicesFailureMultiplier", (_civicServicesFailureMultiplier max 0), true];
        missionNamespace setVariable ["ALIVE_civicCooldownMultiplier", (_civicCooldownMultiplier max 0.1), true];
        // Civic Hold Time (#1082): seconds to hold the area once a Hearts and Minds task's action is done; 0 is off
        private _civicHold = _logic getVariable ["civicHoldDuration", 120];
        if (_civicHold isEqualType "") then { _civicHold = parseNumber _civicHold };
        missionNamespace setVariable ["ALIVE_civicHoldDuration", (_civicHold max 0), true];
        // Aid Airlift Chance: the share of Aid Delivery tasks flown in as a sling-loaded crate
        private _airliftChance = _logic getVariable ["aidAirliftChance", 0];
        if (_airliftChance isEqualType "") then { _airliftChance = parseNumber _airliftChance };
        missionNamespace setVariable ["ALIVE_aidAirliftChance", (_airliftChance max 0) min 100, true];
        // Delivery Destination: where hand-over tasks end, a settlement as before, the nearest Player FOB or the
        // nearest friendly base (NeisAEL and A. Ares on Discord, 23 Oct)
        private _deliveryDestination = _logic getVariable ["deliveryDestination", "settlement"];
        if !(_deliveryDestination in ["settlement", "fob", "base"]) then { _deliveryDestination = "settlement" };
        missionNamespace setVariable ["ALIVE_taskDeliveryDestination", _deliveryDestination, true];
        missionNamespace setVariable ["ALIVE_civicDuplicateTaskPenalty", ((_civicDuplicateTaskPenalty max 0) min 1), true];
        missionNamespace setVariable ["ALIVE_civicDebugIntel", _civicDebugIntel, true];
        missionNamespace setVariable ["ALIVE_civicEnabledTaskFamilies", _civicEnabledTaskFamilies];
        missionNamespace setVariable ["ALIVE_civicTaskWeights", _civicTaskWeights];

        // Call SITREP and PATROLREP
        [] spawn ALIVE_fnc_sitrepInit;
        [] spawn ALIVE_fnc_patrolrepInit;
        
        private _opcomIntelSides = ([_logic,"opcomIntelSides"] call MAINCLASS) call ALiVE_fnc_stringListToArray;
        [_logic,"opcomIntelSides", _opcomIntelSides apply { toupper _x }] call MAINCLASS;

        private["_gmLimit","_gm"];

        _gmLimit = [_logic, "gmLimit"] call MAINCLASS;

        _gm = [nil, "create"] call ALIVE_fnc_GM;
        [_gm, "limit", _gmLimit] call ALIVE_fnc_GM;
        [_gm, "debug", _debug] call ALIVE_fnc_GM;
        [_gm, "init",[]] call ALIVE_fnc_GM;

        private["_scomOpsLimit","_scomIntelLimit","_scomOpsAllowSpectate","_scomOpsAllowJoin","_scomOpsAllowImageIntelligence","_scomOpsAllowPlayerObjectives","_scomOpsObjectiveCooldown","_scomOpsMaxPlayerObjectives","_scom"];

        _scomOpsLimit = [_logic, "scomOpsLimit"] call MAINCLASS;
        _scomIntelLimit = [_logic, "scomIntelLimit"] call MAINCLASS;
        _scomOpsAllowSpectate = [_logic, "scomOpsAllowSpectate"] call MAINCLASS;
        _scomOpsAllowJoin = [_logic, "scomOpsAllowInstantJoin"] call MAINCLASS;
        _scomOpsAllowImageIntelligence = [_logic, "scomOpsAllowImageIntelligence"] call MAINCLASS;
        _scomOpsAllowPlayerObjectives = [_logic, "scomOpsAllowPlayerObjectives"] call MAINCLASS;
        _scomOpsObjectiveCooldown = [_logic, "scomOpsObjectiveCooldown"] call MAINCLASS;
        _scomOpsMaxPlayerObjectives = [_logic, "scomOpsMaxPlayerObjectives"] call MAINCLASS;

        _scom = [nil, "create"] call ALIVE_fnc_SCOM;
        [_scom, "opsLimit", _scomOpsLimit] call ALIVE_fnc_SCOM;
        [_scom, "intelLimit", _scomIntelLimit] call ALIVE_fnc_SCOM;
        [_scom, "scomOpsAllowSpectate", _scomOpsAllowSpectate] call ALIVE_fnc_SCOM;
        [_scom, "scomOpsAllowInstantJoin", _scomOpsAllowJoin] call ALIVE_fnc_SCOM;
        [_scom, "scomOpsAllowImageIntelligence", _scomOpsAllowImageIntelligence] call ALIVE_fnc_SCOM;
        [_scom, "scomOpsAllowPlayerObjectives", _scomOpsAllowPlayerObjectives] call ALIVE_fnc_SCOM;
        [_scom, "scomOpsObjectiveCooldown", _scomOpsObjectiveCooldown] call ALIVE_fnc_SCOM;
        [_scom, "scomOpsMaxPlayerObjectives", _scomOpsMaxPlayerObjectives] call ALIVE_fnc_SCOM;
        [_scom, "debug", _debug] call ALIVE_fnc_SCOM;
        [_scom, "init",[]] call ALIVE_fnc_SCOM;

        if (isServer) then {

            private["_persistent"];

            _persistent = [_logic,"persistent"] call MAINCLASS;

            // Apply the custom-tasks override to ALIVE_autoGeneratedTasks
            // before the task handler starts using it. The attribute is a
            // canonical Task1,Task2,Task3 string parsed by
            // fnc_resolveTaskTypeChoice. Mode toggles between full replace
            // (default; matches the legacy init.sqf assignment override
            // pattern) and append (extend defaults with mod task types
            // without dropping the stock list).
            private _customTasksMode  = _logic getVariable ["customStaticDataMode", "REPLACE"];
            private _customTasksValue = _logic getVariable ["customAutoGeneratedTasks", ""];
            // APPEND extends the stock default task list. C2ISTAR inits at a higher
            // functionPriority than the placement modules that trigger the static-data
            // load, so in a scene with no earlier (>150-priority) module the default isn't
            // loaded yet and APPEND would union against an empty registry, dropping the
            // stock list. Load static data now (synchronous; once-per-mission guarded, so
            // later module loads no-op) so the default is present before we append. The
            // REPLACE and empty-value cases don't need it.
            if ((toUpper _customTasksMode) == "APPEND" && {_customTasksValue != ""} && {isNil "ALIVE_autoGeneratedTasks"}) then {
                call ALIVE_fnc_staticDataHandler;
            };
            private _touchedTasks = [_customTasksValue, "ALIVE_autoGeneratedTasks", _customTasksMode] call ALIVE_fnc_resolveTaskTypeChoice;
            // Tablet Task List (NeisAEL on Discord, 23 Oct): with Only the picked task types, the tablet's generate
            // list offers just the picked types. Published, as the tablet runs on the players' machines; empty means
            // every type
            private _tabletOnly = if ((toLower (_logic getVariable ["tabletTaskList", "all"])) == "picked" && {_customTasksValue != ""}) then {
                +(missionNamespace getVariable ["ALIVE_autoGeneratedTasks", []])
            } else { [] };
            missionNamespace setVariable ["ALIVE_c2istar_tabletTaskTypes", _tabletOnly, true];
            // Players Can Decline Tasks (#1233), for the tablet on the players' machines
            missionNamespace setVariable ["ALiVE_c2istar_taskDecline", (toLower str (_logic getVariable ["taskDecline", "true"])) != "false", true];
            if (_debug) then {
                ["C2ISTAR - Custom auto-generated tasks: mode=%1 entries=%2", _customTasksMode, _touchedTasks] call ALiVE_fnc_dump;
            };

            // create the task handler
            ALIVE_taskHandler = [] call ALiVE_fnc_HashCreate;
            [ALIVE_taskHandler, "init"] call ALIVE_fnc_taskHandler;
            [ALIVE_taskHandler, "debug", _debug] call ALIVE_fnc_taskHandler;

            if(_persistent) then {
                [ALIVE_taskHandler, "loadTaskData", _persistent] call ALIVE_fnc_taskHandler;
            };

            [_logic] spawn {

                private["_logic","_autoGenerateBLUFOR","_autoGenerateBLUFORFaction","_autoGenerateBLUFOREnemyFaction",
                "_autoGenerateOPFOR","_autoGenerateOPFORFaction","_autoGenerateOPFOREnemyFaction",
                "_autoGenerateINDFOR","_autoGenerateINDFORFaction","_autoGenerateINDFOREnemyFaction"];

                _logic = _this select 0;

                _autoGenerateBLUFOR = [_logic, "autoGenerateBlufor"] call MAINCLASS;
                _autoGenerateBLUFORFaction = [_logic, "autoGenerateBluforFaction"] call MAINCLASS;
                _autoGenerateBLUFOREnemyFaction = [_logic, "autoGenerateBluforEnemyFaction"] call MAINCLASS;

                _autoGenerateOPFOR = [_logic, "autoGenerateOpfor"] call MAINCLASS;
                _autoGenerateOPFORFaction = [_logic, "autoGenerateOpforFaction"] call MAINCLASS;
                _autoGenerateOPFOREnemyFaction = [_logic, "autoGenerateOpforEnemyFaction"] call MAINCLASS;

                _autoGenerateINDFOR = [_logic, "autoGenerateIndfor"] call MAINCLASS;
                _autoGenerateINDFORFaction = [_logic, "autoGenerateIndforFaction"] call MAINCLASS;
                _autoGenerateINDFOREnemyFaction = [_logic, "autoGenerateIndforEnemyFaction"] call MAINCLASS;

                sleep 120;

                // Read each side's mode again: one switched on the C2ISTAR tablet in the last two
                // minutes keeps what it was switched to, rather than being put back on Constant.
                private _sideNow = ["getSideSettings", ["WEST"]] call ALiVE_fnc_playerOrders;
                _autoGenerateBLUFOR = _sideNow param [0, _autoGenerateBLUFOR];
                _autoGenerateBLUFOREnemyFaction = _sideNow param [1, _autoGenerateBLUFOREnemyFaction];
                _sideNow = ["getSideSettings", ["EAST"]] call ALiVE_fnc_playerOrders;
                _autoGenerateOPFOR = _sideNow param [0, _autoGenerateOPFOR];
                _autoGenerateOPFOREnemyFaction = _sideNow param [1, _autoGenerateOPFOREnemyFaction];
                _sideNow = ["getSideSettings", ["GUER"]] call ALiVE_fnc_playerOrders;
                _autoGenerateINDFOR = _sideNow param [0, _autoGenerateINDFOR];
                _autoGenerateINDFOREnemyFaction = _sideNow param [1, _autoGenerateINDFOREnemyFaction];

                // NeisAEL (30 Oct): a side's tasks bring their own enemy. One picked in Auto Task Factions
                // that no AI Commander here uses spawns units nobody else in the mission has (vanilla CSAT
                // in a mission without any), so say so to the mission maker: RPT and a hint to admins
                private _allOpcomFactions = [];
                {
                    { if (_x isEqualType "") then { _allOpcomFactions pushBackUnique toLower _x } } forEach ([_x, "factions", []] call ALiVE_fnc_HashGet);
                } forEach ((missionNamespace getVariable ["OPCOM_instances", []]) select { _x isEqualType [] });
                if (_allOpcomFactions isNotEqualTo []) then {
                    private _odd = [];
                    {
                        _x params ["_mode", "_enemy", "_slot"];
                        if (_mode != "None" && {_enemy isEqualType ""} && {!((toUpper trim _enemy) in ["", "AUTO"])}) then {
                            private _notHere = ((_enemy splitString ", ") select { _x != "" && {!((toLower _x) in _allOpcomFactions)} });
                            if (_notHere isNotEqualTo []) then {
                                _odd pushBack format ["%1 tasks bring %2, which no AI Commander here uses", _slot, _notHere joinString ", "];
                                ["ALiVE C2ISTAR WARNING: Auto Task Factions' %1 Enemy is %2, but no AI Commander in this mission uses %3, so %1 tasks spawn units nobody else in the mission has. Set it to The mission's enemy to follow the AI Commanders.", _slot, _enemy, _notHere joinString ", "] call ALiVE_fnc_DumpR;
                            };
                        };
                    } forEach [
                        [_autoGenerateBLUFOR, _autoGenerateBLUFOREnemyFaction, "BLU"],
                        [_autoGenerateOPFOR, _autoGenerateOPFOREnemyFaction, "OPF"],
                        [_autoGenerateINDFOR, _autoGenerateINDFOREnemyFaction, "IND"]
                    ];
                    if (_odd isNotEqualTo []) then {
                        missionNamespace setVariable ["ALiVE_c2istar_enemyFactionWarning", _odd, true];
                        // admins now and admins who join later: the hint is shown where the admin is
                        [[], {
                            if (!hasInterface) exitWith {};
                            [] spawn {
                                waitUntil { sleep 5; !isNull player };
                                if !(call ALIVE_fnc_isServerAdmin) exitWith {};
                                hint parseText format ["<t size='1.1'>ALiVE C2ISTAR</t><br/><t align='left' size='0.9'>%1.<br/>To fix it, pick The mission's enemy in C2ISTAR's Auto Task Factions.</t>",
                                    (missionNamespace getVariable ["ALiVE_c2istar_enemyFactionWarning", []]) joinString ".<br/>"];
                            };
                        }] remoteExec ["call", 0, "ALiVE_c2istar_enemyFactionWarning"];
                    };
                };

                // Tasks wait for ALiVE to finish starting up (#1168, arismagicgr): players are still behind the
                // startup screen until then. C2ISTAR isn't on the list the startup waits for, so this can't hold it up
                private _startWait = diag_tickTime + 600;
                waitUntil { sleep 1; !isNil "ALiVE_REQUIRE_INITIALISED" || {diag_tickTime > _startWait} };
                ["C2ISTAR - automatic player tasks start, ALiVE started up %1", !isNil "ALiVE_REQUIRE_INITIALISED"] call ALiVE_fnc_dump;

                if(_autoGenerateBLUFOR == "Constant") then {

                    private _taskData = [];
                    _taskData set [0,"BLUFOR_TASK1"];
                    _taskData set [1,"1"];
                    _taskData set [2,"WEST"];
                    _taskData set [3,_autoGenerateBLUFORFaction];
                    _taskData set [4,_autoGenerateBLUFOREnemyFaction];
                    _taskData set [5,"Constant"];

                    [ALIVE_taskHandler, "autoGenerateTasks", _taskData] call ALIVE_fnc_taskHandler;
                };

                if(_autoGenerateOPFOR == "Constant") then {

                    _taskData = [];
                    _taskData set [0,"OPFOR_TASK1"];
                    _taskData set [1,"1"];
                    _taskData set [2,"EAST"];
                    _taskData set [3,_autoGenerateOPFORFaction];
                    _taskData set [4,_autoGenerateOPFOREnemyFaction];
                    _taskData set [5,"Constant"];

                    [ALIVE_taskHandler, "autoGenerateTasks", _taskData] call ALIVE_fnc_taskHandler;
                };

                if(_autoGenerateINDFOR == "Constant") then {

                    _taskData = [];
                    _taskData set [0,"INDFOR_TASK1"];
                    _taskData set [1,"1"];
                    _taskData set [2,"GUER"];
                    _taskData set [3,_autoGenerateINDFORFaction];
                    _taskData set [4,_autoGenerateINDFOREnemyFaction];
                    _taskData set [5,"Constant"];

                    [ALIVE_taskHandler, "autoGenerateTasks", _taskData] call ALIVE_fnc_taskHandler;
                };
            };

            private["_displayIntel","_mapIntelVisibility","_mapIntelRevealInstallations","_intelChance","_friendlyIntel","_friendlyIntelRadius","_displayMilitarySectors","_displayPlayerSectors","_runEvery","_intel"];

            _displayIntel = [_logic, "displayIntel"] call MAINCLASS;
            _mapIntelVisibility = [_logic, "mapIntelVisibility"] call MAINCLASS;
            _mapIntelRevealInstallations = [_logic, "mapIntelRevealInstallations"] call MAINCLASS;
            _intelChance = [_logic, "intelChance"] call MAINCLASS;
            _friendlyIntel = [_logic, "friendlyIntel"] call MAINCLASS;
            _friendlyIntelRadius = [_logic, "friendlyIntelRadius"] call MAINCLASS;
            _displayMilitarySectors = [_logic, "displayMilitarySectors"] call MAINCLASS;
            _displayPlayerSectors = [_logic, "displayPlayerSectors"] call MAINCLASS;
            _runEvery = [_logic, "runEvery"] call MAINCLASS;

            if(typeName _friendlyIntelRadius == "STRING") then {
                _friendlyIntelRadius = parseNumber _friendlyIntelRadius;
            };

            missionNamespace setVariable ["ALIVE_militaryIntelVisibility", _mapIntelVisibility, true];
            missionNamespace setVariable ["ALIVE_militaryIntelRevealInstallations", _mapIntelRevealInstallations, true];
            // Map intel and the COP for radio carriers only (Fitz on Discord, 9 Nov: 1960-90s play, intel too perfect)
            private _needsRadio = _logic getVariable ["mapIntelNeedsRadio", "false"];
            if (_needsRadio isEqualType "") then { _needsRadio = (toLower _needsRadio) == "true" };
            missionNamespace setVariable ["ALIVE_militaryIntelNeedsRadio", _needsRadio isEqualTo true, true];
            // How far off a reported enemy position can be, in metres; 0 is exact. The COP, map intel and the
            // SITREP reply all ask ALiVE_c2istar_fnc_reportedPos. A group keeps the same error for 10 minutes,
            // so its marker doesn't jump about between updates, then gets a fresh one.
            private _posError = _logic getVariable ["intelPositionError", "0"];
            if (_posError isEqualType "") then { _posError = parseNumber _posError };
            if !(_posError isEqualType 0) then { _posError = 0 };
            missionNamespace setVariable ["ALIVE_militaryIntelPositionError", _posError max 0, true];
            if (isNil "ALiVE_c2istar_fnc_reportedPos") then {
                ALiVE_c2istar_posErrors = createHashMap;
                ALiVE_c2istar_fnc_reportedPos = {
                    params ["_id", "_pos"];
                    private _err = missionNamespace getVariable ["ALIVE_militaryIntelPositionError", 0];
                    if (_err <= 0 || {!(_pos isEqualType [])} || {count _pos < 2}) exitWith { _pos };
                    private _e = ALiVE_c2istar_posErrors getOrDefault [_id, []];
                    if (_e isEqualTo [] || {time > (_e select 2)}) then {
                        // sqrt spreads the points evenly over the circle instead of bunching them in the middle
                        _e = [_err * sqrt (random 1), random 360, time + 600];
                        ALiVE_c2istar_posErrors set [_id, _e];
                    };
                    _pos getPos [_e select 0, _e select 1]
                };
            };

            if(_displayIntel || _displayPlayerSectors || _displayMilitarySectors || _friendlyIntel) then {

                _intel = [nil, "create"] call ALIVE_fnc_militaryIntel;
                [_intel, "displayIntel",_displayIntel] call ALIVE_fnc_militaryIntel;
                [_intel, "mapIntelVisibility",_mapIntelVisibility] call ALIVE_fnc_militaryIntel;
                [_intel, "mapIntelRevealInstallations",_mapIntelRevealInstallations] call ALIVE_fnc_militaryIntel;
                [_intel, "intelChance",_intelChance] call ALIVE_fnc_militaryIntel;
                [_intel, "friendlyIntel",_friendlyIntel] call ALIVE_fnc_militaryIntel;
                [_intel, "friendlyIntelRadius",_friendlyIntelRadius] call ALIVE_fnc_militaryIntel;
                [_intel, "displayMilitarySectors",_displayMilitarySectors] call ALIVE_fnc_militaryIntel;
                [_intel, "displayPlayerSectors",_displayPlayerSectors] call ALIVE_fnc_militaryIntel;
                [_intel, "runEvery",_runEvery] call ALIVE_fnc_militaryIntel;
                [_intel, "init"] call ALIVE_fnc_militaryIntel;

            };

            // T.R.A.C.E. System
            private ["_grid","_markerType","_displayTraceGrid"];

            _displayTraceGrid = [_logic, "displayTraceGrid"] call MAINCLASS;

            if !(_displayTraceGrid == "None") then {

                _grid = _logic getvariable "grid";

                if (isnil "_grid") then {
                    _grid = [getposATL _logic, 30000, _displayTraceGrid] call ALiVE_fnc_createTraceGrid;
                    _logic setvariable ["grid",_grid];

                    [_grid,_displayTraceGrid] spawn {

                        waituntil {
                            sleep 30;
                            [_this select 0,_this select 1] call ALiVE_fnc_updateTraceGrid;

                            isnil {MOD(MIL_C2ISTAR) getvariable "grid"};
                         };
                     };
                };
            } else {
                _grid = _logic getvariable ["grid",[]];

                {deleteMarker _x} foreach _grid;

                _logic setvariable ["grid",nil];
            };

            // COP — Common Operational Picture (commander intel overlay)
            // Tiered mode replaces the legacy enableLiveCommanderIntel bool.
            // commanderIntelMode ∈ Off / Basic / Partial / Full / Advanced; the
            // shim inside MAINCLASS auto-promotes a legacy enableLiveCommanderIntel=true
            // setting to "Advanced" when the new attr is at its default "Off".
            private _mode = [_logic, "commanderIntelMode"] call MAINCLASS;

            // Friendly OPCOM order markers (mil_intelligence G2): the attack /
            // defend objective ellipse + state label + order arrow. COP can hide
            // them so it's the single source of objective intent. Set regardless
            // of COP mode and broadcast JIP-persistent — the markers are built
            // server-side in fnc_G2.sqf, which reads this flag. Independent of
            // the Map Intel display settings, which still drive the intel.
            private _showFriendlyOrders = [_logic, "copShowFriendlyOrders"] call MAINCLASS;
            missionNamespace setVariable ["ALIVE_COP_SHOW_FRIENDLY_ORDERS", (_showFriendlyOrders == "true"), true];

            // TACOM recon/capture blocking lines — own toggle (default Yes), as
            // COP doesn't draw these FLOT rectangles / advance arrows. Same
            // server-set + JIP-broadcast as above; fnc_G2.sqf reads this flag.
            private _showBlockingLines = [_logic, "copShowBlockingLines"] call MAINCLASS;
            missionNamespace setVariable ["ALIVE_COP_SHOW_BLOCKING_LINES", (_showBlockingLines == "true"), true];

            // OPCOM stance mission-maker gate - read by the c2istar tablet
            // menu to show/hide the "OPCOM Stance" submenu. Set regardless
            // of COP mode (the feature is unrelated to COP) and broadcast
            // JIP-persistent so late joiners see the gate immediately.
            private _stanceEnabled = [_logic, "opcomStanceControlEnabled"] call MAINCLASS;
            missionNamespace setVariable ["ALIVE_OPCOM_StanceControlEnabled", _stanceEnabled, true];

            if (_mode != "Off") then {
                // Apply the configurable Loop A interval BEFORE COPInit
                // dispatches. COPConfig uses isNil guards, so writing the
                // globals here overrides its defaults. Loop B (objectives,
                // cheaper) runs at 2x Loop A.
                private _updateInterval = [_logic, "copUpdateInterval"] call MAINCLASS;
                ALIVE_COP_INTERVAL_FAST = _updateInterval;
                ALIVE_COP_INTERVAL_SLOW = _updateInterval * 2;

                // Per-layer visibility overrides. Set BEFORE COPApplyTier so the
                // tier's `if (isNil ...)` guards (and COPConfig's) preserve an
                // explicit On/Off; "auto" leaves the flag unset so the COP Mode
                // preset/tier decides. The resolved values are broadcast to
                // clients after COPConfig has run (below) — the tier only runs
                // server-side, and some of these flags are read in the client
                // Draw EH (axis arrows are pure client-render).
                private _applyLayerOverride = {
                    params ["_attr", "_globalName"];
                    switch (toLower ([_logic, _attr] call MAINCLASS)) do {
                        case "on":  { missionNamespace setVariable [_globalName, true] };
                        case "off": { missionNamespace setVariable [_globalName, false] };
                        // "auto" — leave unset; tier/config resolves it.
                    };
                };
                // Friendly BFT too: on Auto the tier decides, shown at Full and Advanced, hidden at
                // Basic and Partial. It used to be written here outright, so the tier never could.
                ["copShowBft",         "ALIVE_COP_LAYER_BFT"]          call _applyLayerOverride;
                ["copLayerEnemies",    "ALIVE_COP_LAYER_ENEMIES"]      call _applyLayerOverride;
                ["copLayerAxisArrows", "ALIVE_COP_OBJ_AXIS_ARROWS"]    call _applyLayerOverride;
                ["copLayerSentiment",  "ALIVE_COP_ASYM_SHOW_HOSTILITY"] call _applyLayerOverride;
                ["copLayerActivity",   "ALIVE_COP_ASYM_SHOW_ACTIVITY"]  call _applyLayerOverride;

                [_mode] call ALiVE_fnc_COPApplyTier;

                private _anchorDist = [_logic, "copAnchorDistance"] call MAINCLASS;
                // JIP-persistent: a late joiner reads the current anchor
                // distance immediately, so the very first Draw EH frame
                // uses the configured radius rather than the 1000 m fallback.
                missionNamespace setVariable ["ALIVE_COP_ANCHOR_DISTANCE", _anchorDist, true];

                // Held-objective marker overlay. Master toggle + styling.
                // Colour is read straight from CfgMarkerColors so it matches
                // Eden's marker palette exactly; icon key resolves to a vanilla
                // map-marker texture. All broadcast JIP-persistent so late
                // joiners render correctly.
                private _showAttack  = [_logic, "copShowAttack"]  call MAINCLASS;
                private _showDefend  = [_logic, "copShowDefend"]  call MAINCLASS;
                private _showRecon   = [_logic, "copShowRecon"]   call MAINCLASS;
                private _showReserve = [_logic, "copShowReserve"] call MAINCLASS;
                private _showHeld    = [_logic, "copShowHeld"]    call MAINCLASS;
                missionNamespace setVariable ["ALIVE_COP_OBJ_SHOW_ATTACK",  (_showAttack  == "true"), true];
                missionNamespace setVariable ["ALIVE_COP_OBJ_SHOW_DEFEND",  (_showDefend  == "true"), true];
                missionNamespace setVariable ["ALIVE_COP_OBJ_SHOW_RECON",   (_showRecon   == "true"), true];
                missionNamespace setVariable ["ALIVE_COP_OBJ_SHOW_RESERVE", (_showReserve == "true"), true];
                missionNamespace setVariable ["ALIVE_COP_OBJ_SHOW_HELD",    (_showHeld    == "true"), true];

                // Marker-palette RGBA keyed by CfgMarkerColors class name. Hardcoded
                // because the config colour data isn't a plain numeric array (the
                // runtime read returned empty for the side colours). Values match
                // Arma's standard marker palette shown in the Eden picker.
                private _palette = createHashMapFromArray [
                    ["ColorBlack",   [0,0,0,1]],
                    ["ColorGrey",    [0.45,0.45,0.45,1]],
                    ["ColorRed",     [0.64,0.11,0.11,1]],
                    ["ColorBrown",   [0.4,0.2,0,1]],
                    ["ColorOrange",  [0.95,0.43,0,1]],
                    ["ColorYellow",  [0.95,0.95,0,1]],
                    ["ColorKhaki",   [0.59,0.56,0.4,1]],
                    ["ColorGreen",   [0,0.55,0,1]],
                    ["ColorBlue",    [0,0,1,1]],
                    ["ColorPink",    [1,0.37,0.78,1]],
                    ["ColorWhite",   [1,1,1,1]],
                    ["ColorWEST",    [0,0.3,0.6,1]],
                    ["ColorEAST",    [0.5,0,0,1]],
                    ["ColorGUER",    [0,0.5,0,1]],
                    ["ColorCIV",     [0.4,0,0.5,1]],
                    ["ColorUNKNOWN", [0.7,0.6,0,1]]
                ];
                // Icon key -> map-marker texture path. "none" = no centre icon.
                private _resolveIcon = {
                    switch (toLower _this) do {
                        case "dot":       { "\A3\ui_f\data\map\markers\military\dot_ca.paa" };
                        case "flag":      { "\A3\ui_f\data\map\markers\military\flag_ca.paa" };
                        case "box":       { "\A3\ui_f\data\map\markers\military\box_ca.paa" };
                        // the game has no military\install_ca.paa, so this drew nothing: NATO's installation symbol
                        case "install":   { "\A3\ui_f\data\map\markers\nato\n_installation.paa" };
                        case "warning":   { "\A3\ui_f\data\map\markers\military\warning_ca.paa" };
                        case "objective": { "\A3\ui_f\data\map\markers\military\objective_ca.paa" };
                        case "none":      { "" };
                        default           { "\A3\ui_f\data\map\markers\military\objective_ca.paa" };
                    };
                };

                // Marker colour: palette RGB stamped at 0.8 alpha (translucent),
                // so every objective marker (rings AND the held icon) keeps the
                // original see-through look. Copy before mutating so the shared
                // palette array isn't altered.
                private _markerColour = {
                    private _rgba = +(_palette getOrDefault [_this, [0.5,0.5,0.5,1]]);
                    _rgba set [3, 0.8];
                    _rgba
                };

                // Attack / Defend / Recon / Reserve: ring colour + optional centre icon.
                missionNamespace setVariable ["ALIVE_COP_COLOR_OBJ_ATTACK",  (([_logic,"copAttackColour"]  call MAINCLASS) call _markerColour), true];
                missionNamespace setVariable ["ALIVE_COP_TEX_OBJ_ATTACK",    (([_logic,"copAttackIcon"]  call MAINCLASS) call _resolveIcon), true];
                missionNamespace setVariable ["ALIVE_COP_COLOR_OBJ_DEFEND",  (([_logic,"copDefendColour"]  call MAINCLASS) call _markerColour), true];
                missionNamespace setVariable ["ALIVE_COP_TEX_OBJ_DEFEND",    (([_logic,"copDefendIcon"]  call MAINCLASS) call _resolveIcon), true];
                missionNamespace setVariable ["ALIVE_COP_COLOR_OBJ_RECON",   (([_logic,"copReconColour"]   call MAINCLASS) call _markerColour), true];
                missionNamespace setVariable ["ALIVE_COP_TEX_OBJ_RECON",     (([_logic,"copReconIcon"]   call MAINCLASS) call _resolveIcon), true];
                missionNamespace setVariable ["ALIVE_COP_COLOR_OBJ_RESERVE", (([_logic,"copReserveColour"] call MAINCLASS) call _markerColour), true];
                missionNamespace setVariable ["ALIVE_COP_TEX_OBJ_RESERVE",   (([_logic,"copReserveIcon"] call MAINCLASS) call _resolveIcon), true];

                // Held: colour per holding side (Blufor / Opfor / Independent,
                // so friendly vs enemy vs neutral held objectives read apart),
                // plus a single shared icon (always an icon, so "none" never
                // applies). The render picks the colour by the side that holds
                // each objective.
                missionNamespace setVariable ["ALIVE_COP_COLOR_OBJ_HELD_WEST", (([_logic,"copHeldColourWest"] call MAINCLASS) call _markerColour), true];
                missionNamespace setVariable ["ALIVE_COP_COLOR_OBJ_HELD_EAST", (([_logic,"copHeldColourEast"] call MAINCLASS) call _markerColour), true];
                missionNamespace setVariable ["ALIVE_COP_COLOR_OBJ_HELD_GUER", (([_logic,"copHeldColourGuer"] call MAINCLASS) call _markerColour), true];
                missionNamespace setVariable ["ALIVE_COP_TEX_HELD", (([_logic,"copHeldIcon"] call MAINCLASS) call _resolveIcon), true];

                // Mission-maker side filter — which sides' data feeds the
                // player's COP renderer combines. Empty = client falls back
                // to player's own side only (default). Published JIP-
                // persistent so late joiners get the filter without waiting
                // for a server re-publish.
                private _displaySidesCsv = [_logic, "copDisplaySides"] call MAINCLASS;
                missionNamespace setVariable ["ALIVE_COP_DISPLAY_SIDES_CSV", _displaySidesCsv, true];

                // COP-active flag — read by mil_intelligence/fnc_G2.sqf's
                // onCreateMAP "spotrep" case to suppress the legacy NATO
                // chevron + movement-arrow SQM markers when COP is rendering
                // the same intel via its Draw EH (avoids visual duplication
                // on every contact). The TACOM Recon / Capture blocking-line
                // markers stay live — Jman's design intent is to keep those
                // FLOT-style rectangles + advance arrows even when COP is on.
                missionNamespace setVariable ["ALIVE_COP_ACTIVE", true, true];

                // Command View mission-maker gate — read by the c2istar
                // menus to show/hide the per-player toggle entry, and by
                // the COP renderer to permit the anchor-distance bypass.
                // Default false means the toggle never surfaces; missions
                // that want a Game Master role flip this Yes and players
                // holding their c2_item can then toggle CV on via the
                // tablet / ACE menu. JIP-persistent so late joiners see
                // the gate immediately.
                private _cvEnabled = [_logic, "copCommandViewEnabled"] call MAINCLASS;
                missionNamespace setVariable ["ALIVE_COP_CommandViewEnabled", _cvEnabled, true];

                ["startServer"] call ALIVE_fnc_COPInit;

                // Broadcast the resolved per-layer flags so clients honour them.
                // startServer's first dispatch runs COPConfig synchronously, so
                // by here every flag is resolved (explicit On/Off, tier, or
                // COPConfig default). The tier itself runs server-only and these
                // flags are read in the client Draw EH (axis arrows especially),
                // so without this broadcast clients would fall back to COPConfig
                // defaults. JIP-persistent so late joiners inherit the visibility.
                // The five FEAT flags are what tell Partial, Full and Advanced
                // apart; left out, every player but the host saw the Advanced
                // trails, rings, MIXED and movement arrows from Partial up.
                {
                    missionNamespace setVariable [_x, missionNamespace getVariable [_x, true], true];
                } forEach [
                    "ALIVE_COP_LAYER_ENEMIES",
                    "ALIVE_COP_OBJ_AXIS_ARROWS",
                    "ALIVE_COP_ASYM_SHOW_HOSTILITY",
                    "ALIVE_COP_ASYM_SHOW_ACTIVITY",
                    "ALIVE_COP_FEAT_MOVEMENT",
                    "ALIVE_COP_FEAT_TRAIL",
                    "ALIVE_COP_FEAT_THREAT",
                    "ALIVE_COP_FEAT_CONFIDENCE",
                    "ALIVE_COP_FEAT_COMPOSITION"
                ];

                private _asym = [_logic, "commanderIntelAsymmetric"] call MAINCLASS;
                if (_asym) then {
                    ["startAsym"] call ALIVE_fnc_COPInit;
                };
            } else {
                // Mode=Off — make sure the suppression flag isn't lingering
                // from a previous COP-on session of this mission. mil_intelligence
                // checks this flag at marker-creation time, so a stale `true`
                // would silently suppress legacy spotrep markers while COP no
                // longer runs. Same defensive clear for the Command View
                // mission-maker gate so the menu doesn't surface a toggle
                // for a feature whose render path isn't running.
                missionNamespace setVariable ["ALIVE_COP_ACTIVE", false, true];
                missionNamespace setVariable ["ALIVE_COP_CommandViewEnabled", false, true];
            };

            if (_debug) then {
                ["---------------------------- C2ISTAR %1 - Initial Settings ---------------------------------", _logic] call ALiVE_fnc_dump;
                private _settings = allVariables _logic;
                // CBA's event handler variables hold whole functions, which filled the log with other mods' source
                _settings = (_settings - ["super","class"]) select {(_x find "cba_xeh_") != 0};
                {
                    private _value = _logic getVariable [_x, "any"];
                    if (_value isEqualType {}) then { _value = "<code>" };
                    ["C2ISTAR %1 %2 : %3", _logic, _x, _value] call ALiVE_fnc_dump;
                } foreach _settings;
                ["---------------------------------------------------------------------------------------------------", _logic] call ALiVE_fnc_dump;
            };

            private _findVehicleTypeFactions = [];
            {
                _x params ["_modeProperty", "_factionProperty", "_enemyFactionProperty"];
                if (([_logic, _modeProperty] call MAINCLASS) != "None") then {
                    _findVehicleTypeFactions pushBackUnique ([_logic, _factionProperty] call MAINCLASS);
                    // an Enemy setting may be several factions, or AUTO (the AI Commanders' own, cached by their placements)
                    { if ((toUpper _x) != "AUTO") then { _findVehicleTypeFactions pushBackUnique _x } } forEach ((([_logic, _enemyFactionProperty] call MAINCLASS) splitString ", ") select { _x != "" });
                };
            } forEach [
                ["autoGenerateBlufor", "autoGenerateBluforFaction", "autoGenerateBluforEnemyFaction"],
                ["autoGenerateOpfor", "autoGenerateOpforFaction", "autoGenerateOpforEnemyFaction"],
                ["autoGenerateIndfor", "autoGenerateIndforFaction", "autoGenerateIndforEnemyFaction"]
            ];
            [_findVehicleTypeFactions] call ALiVE_fnc_initFindVehicleTypeCache;
        };


        if (hasInterface) then {

            _logic setVariable ["startupComplete", true];

            private ["_file"];

			// create the client task handler
            if (isnil "ALIVE_taskHandlerClient") then {
            	ALIVE_taskHandlerClient = [] call ALiVE_fnc_HashCreate;
            	[ALIVE_taskHandlerClient, "init"] call ALIVE_fnc_taskHandlerClient;
            };

            // load static data
            call ALiVE_fnc_staticDataHandler;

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

            // COP — start the client-side Draw EH attachment if enabled.
            // Reads the Eden attribute here (not from the server publicVariable)
            // because each client must resolve its own side independently.
            private _mode_client = [_logic, "commanderIntelMode"] call MAINCLASS;
            if (_mode_client != "Off") then {
                ["startClient", _sideText] call ALIVE_fnc_COPInit;
            };


            // set the player faction

            _playerFaction = faction player;

            [_logic,"faction",_playerFaction] call MAINCLASS;


            // set the tasking state

             private ["_generateOptions","_generateValues","_task"];

            _generateOptions = [];
            _generateValues = [];

            // Hide the insurgency task types from the manual generate list when no
            // asymmetric OPCOM is running an insurgency on this map. Those tasks
            // resolve their targets against an asymmetric commander's installations
            // (fnc_taskGetInsurgencyLocation filters controltype == "asymmetric");
            // with none present they fail with "No targets found". controltype is
            // broadcast public on the OPCOM module at mission init, so it reads
            // correctly here even though this tablet UI runs client-side.
            // A rescue cannot be asked for: it only exists once a pilot has
            // ejected and landed, and C2ISTAR raises it itself when one does.
            private _hiddenTaskTypes = ["CSAR"];
            private _hasAsymmetricOpcom = false;
            {
                private _ct = _x getVariable ["controltype", ""];
                if (_ct isEqualType "" && {(toLower _ct) == "asymmetric"}) exitWith { _hasAsymmetricOpcom = true; };
            } forEach (allMissionObjects "ALiVE_mil_OPCOM");
            if (!_hasAsymmetricOpcom) then { _hiddenTaskTypes append ["InsurgencyPatrol", "InsurgencyDestroyAssets"]; };

            if (!isnil "ALIVE_generatedTasks" && {count ALIVE_generatedTasks > 2}) then {
	            {
	                _task = [ALIVE_generatedTasks,_x] call ALIVE_fnc_hashGet;
	                _generateOptions pushback (_task select 0);
	                _generateValues pushback _x;
	            } forEach (ALIVE_generatedTasks select 1);
            };

            // Tablet Task List: only the task types picked in the module, when the mission asks for that
            private _tabletOnly = missionNamespace getVariable ["ALIVE_c2istar_tabletTaskTypes", []];
            if (_tabletOnly isNotEqualTo []) then {
                private _keptOptions = [];
                private _keptValues = [];
                {
                    if (_x in _tabletOnly) then {
                        _keptOptions pushBack (_generateOptions select _forEachIndex);
                        _keptValues pushBack _x;
                    };
                } forEach _generateValues;
                _generateOptions = _keptOptions;
                _generateValues = _keptValues;
            };

            if (count _hiddenTaskTypes > 0) then {
                private _keptOptions = [];
                private _keptValues = [];
                {
                    if !(_x in _hiddenTaskTypes) then {
                        _keptOptions pushBack (_generateOptions select _forEachIndex);
                        _keptValues pushBack _x;
                    };
                } forEach _generateValues;
                _generateOptions = _keptOptions;
                _generateValues = _keptValues;
            };

            private ["_taskingState","_playerListOptions","_playerListValues","_factionsDataSource"];

            _taskingState = [_logic,"taskingState"] call MAINCLASS;

            [_taskingState,"playerListOptions",[]] call ALIVE_fnc_hashSet;
            [_taskingState,"playerListValues",[]] call ALIVE_fnc_hashSet;
            [_taskingState,"playerListSelectedIndex",DEFAULT_SELECTED_INDEX] call ALIVE_fnc_hashSet;
            [_taskingState,"playerListSelectedValue",DEFAULT_SELECTED_VALUE] call ALIVE_fnc_hashSet;

            [_taskingState,"selectedPlayerListOptions",[]] call ALIVE_fnc_hashSet;
            [_taskingState,"selectedPlayerListValues",[]] call ALIVE_fnc_hashSet;
            [_taskingState,"selectedPlayerListSelectedIndex",DEFAULT_SELECTED_INDEX] call ALIVE_fnc_hashSet;
            [_taskingState,"selectedPlayerListSelectedValue",DEFAULT_SELECTED_VALUE] call ALIVE_fnc_hashSet;

            [_taskingState,"currentTaskListOptions",[]] call ALIVE_fnc_hashSet;
            [_taskingState,"currentTaskListValues",[]] call ALIVE_fnc_hashSet;
            [_taskingState,"currentTaskListSelectedIndex",DEFAULT_SELECTED_INDEX] call ALIVE_fnc_hashSet;
            [_taskingState,"currentTaskListSelectedValue",DEFAULT_SELECTED_VALUE] call ALIVE_fnc_hashSet;

            [_taskingState,"currentTaskParentOptions",["None"]] call ALIVE_fnc_hashSet;
            [_taskingState,"currentTaskParentValues",["None"]] call ALIVE_fnc_hashSet;
            [_taskingState,"currentTaskParentSelectedIndex",DEFAULT_SELECTED_INDEX] call ALIVE_fnc_hashSet;
            [_taskingState,"currentTaskParentSelectedValue",DEFAULT_SELECTED_VALUE] call ALIVE_fnc_hashSet;

            [_taskingState,"currentTaskStateOptions",["Created","Assigned","Succeeded","Failed","Canceled"]] call ALIVE_fnc_hashSet;
            [_taskingState,"currentTaskStateValues",["Created","Assigned","Succeeded","Failed","Canceled"]] call ALIVE_fnc_hashSet;
            [_taskingState,"currentTaskStateSelectedIndex",DEFAULT_SELECTED_INDEX] call ALIVE_fnc_hashSet;
            [_taskingState,"currentTaskStateSelectedValue",DEFAULT_SELECTED_VALUE] call ALIVE_fnc_hashSet;

            [_taskingState,"currentTaskApplyOptions",["Apply only to the assigned individuals","Apply to all current and JIP members of assigned groups","Apply to all players on my side"]] call ALIVE_fnc_hashSet;
            [_taskingState,"currentTaskApplyValues",["Individual","Group","Side"]] call ALIVE_fnc_hashSet;
            [_taskingState,"currentTaskApplySelectedIndex",DEFAULT_SELECTED_INDEX] call ALIVE_fnc_hashSet;
            [_taskingState,"currentTaskApplySelectedValue",DEFAULT_SELECTED_VALUE] call ALIVE_fnc_hashSet;

            [_taskingState,"currentTaskCurrentOptions",["Yes","No"]] call ALIVE_fnc_hashSet;
            [_taskingState,"currentTaskCurrentValues",["Y","N"]] call ALIVE_fnc_hashSet;
            [_taskingState,"currentTaskCurrentSelectedIndex",DEFAULT_SELECTED_INDEX] call ALIVE_fnc_hashSet;
            [_taskingState,"currentTaskCurrentSelectedValue",DEFAULT_SELECTED_VALUE] call ALIVE_fnc_hashSet;

            [_taskingState,"currentTaskPlayerListOptions",[]] call ALIVE_fnc_hashSet;
            [_taskingState,"currentTaskPlayerListValues",[]] call ALIVE_fnc_hashSet;
            [_taskingState,"currentTaskPlayerListSelectedIndex",DEFAULT_SELECTED_INDEX] call ALIVE_fnc_hashSet;
            [_taskingState,"currentTaskPlayerListSelectedValue",DEFAULT_SELECTED_VALUE] call ALIVE_fnc_hashSet;

            [_taskingState,"currentTaskSelectedPlayerListOptions",[]] call ALIVE_fnc_hashSet;
            [_taskingState,"currentTaskSelectedPlayerListValues",[]] call ALIVE_fnc_hashSet;
            [_taskingState,"currentTaskSelectedPlayerListSelectedIndex",DEFAULT_SELECTED_INDEX] call ALIVE_fnc_hashSet;
            [_taskingState,"currentTaskSelectedPlayerListSelectedValue",DEFAULT_SELECTED_VALUE] call ALIVE_fnc_hashSet;

            [_taskingState,"generateTypeOptions",_generateOptions] call ALIVE_fnc_hashSet;
            [_taskingState,"generateTypeValues",_generateValues] call ALIVE_fnc_hashSet;
            [_taskingState,"generateTypeListSelectedIndex",DEFAULT_SELECTED_INDEX] call ALIVE_fnc_hashSet;
            [_taskingState,"generateTypeListSelectedValue",DEFAULT_SELECTED_VALUE] call ALIVE_fnc_hashSet;

            [_taskingState,"generateLocationOptions",["From Map Selection","Short Distance","Medium Distance","Long Distance"]] call ALIVE_fnc_hashSet;
            [_taskingState,"generateLocationValues",["Map","Short","Medium","Long"]] call ALIVE_fnc_hashSet;
            [_taskingState,"generateLocationListSelectedIndex",DEFAULT_SELECTED_INDEX] call ALIVE_fnc_hashSet;
            [_taskingState,"generateLocationListSelectedValue",DEFAULT_SELECTED_VALUE] call ALIVE_fnc_hashSet;

            // Build faction list — filtered to ALiVE mission factions when module param is set
            _factionsDataSource = [] call ALiVE_fnc_getFactionsDataSource;
            private _filterEnemyFactions = missionNamespace getVariable ["ALIVE_c2istar_filterEnemyFactions", true];
            if (_filterEnemyFactions && {!isNil "ALiVE_fnc_getAliveMissionFactionsDataSource"}) then {
                private _missionFactionsDataSource = [] call ALiVE_fnc_getAliveMissionFactionsDataSource;
                // If OPCOM has not yet registered any factions, keep the full list fallback.
                if (
                    _missionFactionsDataSource isEqualType [] &&
                    {count _missionFactionsDataSource >= 2} &&
                    {!((_missionFactionsDataSource select 0) isEqualTo [])}
                ) then {
                    _factionsDataSource = _missionFactionsDataSource;
                } else {
                    ["C2ISTAR - filterEnemyFactions: no OPCOM factions found yet, falling back to full faction list"] call ALiVE_fnc_dump;
                };
            } else {
                if (_filterEnemyFactions) then {
                    ["C2ISTAR - filterEnemyFactions: mission faction datasource unavailable, falling back to full faction list"] call ALiVE_fnc_dump;
                };
            };
            [_taskingState,"generateFactionOptions",_factionsDataSource select 0] call ALIVE_fnc_hashSet;
            [_taskingState,"generateFactionValues",_factionsDataSource select 1] call ALIVE_fnc_hashSet;
            [_taskingState,"generateFactionListSelectedIndex",DEFAULT_SELECTED_INDEX] call ALIVE_fnc_hashSet;
            [_taskingState,"generateFactionListSelectedValue",DEFAULT_SELECTED_VALUE] call ALIVE_fnc_hashSet;

            private _autoGenerate = [_logic, "autoGenerateBlufor"] call MAINCLASS;
            private _autoGenerateEnemyFaction = [_logic, "autoGenerateBluforEnemyFaction"] call MAINCLASS;

            switch (side group player) do {
                case EAST: {
                    _autoGenerate = [_logic, "autoGenerateOpfor"] call MAINCLASS;
                    _autoGenerateEnemyFaction = [_logic, "autoGenerateOpforEnemyFaction"] call MAINCLASS;
                };
                case resistance: {
                    _autoGenerate = [_logic, "autoGenerateIndfor"] call MAINCLASS;
                    _autoGenerateEnemyFaction = [_logic, "autoGenerateIndforEnemyFaction"] call MAINCLASS;
                };
            };

            [_taskingState,"autoGenerateTasks",_autoGenerate] call ALIVE_fnc_hashSet;
            [_taskingState,"autoGenerateTasksFactionValue",_autoGenerateEnemyFaction] call ALIVE_fnc_hashSet;

            [_logic,"taskingState",_taskingState] call MAINCLASS;

            // Initialise interaction key if undefined
            TRACE_2("Menu pre-req",SELF_INTERACTION_KEY,ALIVE_fnc_logisticsMenuDef);

            // Initialise main menu
            [
                    "player",
                    [] call ALiVE_fnc_menuKeys,
                    -9500,
                    [
                            "call ALIVE_fnc_C2MenuDef",
                            ["main", "alive_flexiMenu_rscPopup"]
                    ]
            ] call CBA_fnc_flexiMenu_Add;
        };

        [_logic, "start"] call MAINCLASS;
    };

    case "start": {

        // set module as startup complete
        _logic setVariable ["startupComplete", true];

        if(isServer) then {

            // start listening for events
            [_logic,"listen"] call MAINCLASS;

        };

        // Generate Briefing (#248): a briefing in each player's map diary, written from what the
        // mission's modules actually hold once the AI Commanders are up. The server writes one per
        // side and broadcasts it; each player reads their own side's.
        private _brief = _logic getVariable ["generateBriefing", false];
        if (_brief isEqualType "") then { _brief = (toLower _brief) == "true" };
        if (_brief isEqualTo true) then {
            if (isServer) then { [_logic, "buildBriefing"] spawn MAINCLASS };
            if (hasInterface) then {
                [] spawn {
                    waitUntil { sleep 1; !isNil "ALiVE_c2istar_briefing" && {!isNull player} };
                    private _side = str side group player;
                    if (_side in ["GUER", "INDEPENDENT"]) then { _side = "GUER" };
                    private _entry = ALiVE_c2istar_briefing select { (_x select 0) == _side };
                    private _records = if (_entry isEqualTo []) then { [] } else { (_entry select 0) select 1 };
                    if (_records isEqualTo []) then { ["C2ISTAR: no generated briefing for a player on side %1", _side] call ALiVE_fnc_dump };
                    // Written last first: the diary lists the newest record at the top.
                    { player createDiaryRecord ["Diary", [_x select 0, _x select 1]] } forEach (+_records call { reverse _this; _this });
                };
            };
        };
    };

    case "buildBriefing": {
        // Waits for the AI Commanders, then writes Situation, Friendly forces, Enemy forces, Mission
        // and Support for each side as [title, text] pairs into ALiVE_c2istar_briefing.
        private _modules = allMissionObjects "ALiVE_mil_OPCOM";
        private _t0 = diag_tickTime;
        waitUntil { sleep 2; ((_modules findIf { !(_x getVariable ["startupComplete", false]) }) < 0) || {diag_tickTime - _t0 > 300} };
        sleep 5;

        private _fnc_sideText = { private _s = toUpper _this; if (_s in ["RESISTANCE", "INDEPENDENT", "GUER"]) then { "GUER" } else { _s } };
        private _fnc_facName = { private _n = getText (configFile >> "CfgFactionClasses" >> _this >> "displayName"); if (_n == "") then { _this } else { _n } };
        private _fnc_groups = {
            private _n = 0;
            { private _ids = [ALIVE_profileHandler, "getProfilesByFactionByType", [_x, "entity"]] call ALIVE_fnc_profileHandler; if (_ids isEqualType []) then { _n = _n + count _ids } } forEach _this;
            _n
        };
        private _fnc_strength = {
            switch (true) do {
                case (_this == 0): { "no groups yet" };
                case (_this < 10): { "a handful of groups" };
                case (_this < 30): { format ["about %1 groups", 5 * round (_this / 5)] };
                default { format ["about %1 groups, a large force", 10 * round (_this / 10)] };
            };
        };

        // What each commander is, by side.
        private _commanders = [];
        {
            private _h = _x getVariable ["handler", []];
            if ([_h] call ALIVE_fnc_isHash) then {
                private _side = ([_h, "side", ""] call ALIVE_fnc_hashGet) call _fnc_sideText;
                private _factions = [_h, "factions", []] call ALIVE_fnc_hashGet;
                private _type = toLower ([_h, "controltype", "invasion"] call ALIVE_fnc_hashGet);
                private _objectives = count ([_h, "objectives", []] call ALIVE_fnc_hashGet);
                _commanders pushBack [_side, _factions, _type, _objectives];
            };
        } forEach _modules;

        // Weather and time, in words.
        private _fnc_band = { params ["_v", "_words"]; _words select (floor ((_v * (count _words)) min ((count _words) - 1))) };
        private _sky = [overcast, ["clear skies", "some cloud", "overcast", "heavy cloud"]] call _fnc_band;
        private _fogWords = [fog, ["no fog", "light fog", "fog", "thick fog"]] call _fnc_band;
        private _rainWords = if (rain > 0.1) then { [rain, ["light rain", "rain", "heavy rain"]] call _fnc_band } else { "no rain" };
        private _place = getText (configFile >> "CfgWorlds" >> worldName >> "description");
        if (_place == "") then { _place = worldName };
        date params ["_y", "_mo", "_d", "_h", "_mi"];
        private _situation = format ["At the start of the operation.<br/>Area of operations: %1.<br/>Local time: %2:%3 on %4/%5/%6.<br/>Weather: %7, %8, %9.",
            _place, [_h, 2] call CBA_fnc_formatNumber, [_mi, 2] call CBA_fnc_formatNumber, _d, _mo, _y, _sky, _fogWords, _rainWords];

        // Support is told per side. The air commander and AI logistics serve the AI Commanders
        // they're synced to; Combat Support serves the side of the vehicles synced to it.
        private _fnc_servesSide = {
            params ["_class", "_sideObj"];
            ((entities _class) findIf {
                ((synchronizedObjects _x) findIf {
                    (typeOf _x) == "ALiVE_mil_OPCOM" && {
                        private _h = _x getVariable ["handler", []];
                        [_h] call ALIVE_fnc_isHash && {[[([_h, "side", ""] call ALIVE_fnc_hashGet) call _fnc_sideText] call ALIVE_fnc_sideTextToObject, _sideObj] call BIS_fnc_sideIsFriendly}
                    }
                }) >= 0
            }) >= 0
        };
        // Combat Support keeps a list per side of what it can send; read those once it has built them.
        if (count (entities "ALiVE_sup_combatsupport") > 0) then {
            private _t1 = diag_tickTime;
            waitUntil { sleep 2; !isNil "NEO_radioLogic" || {diag_tickTime - _t1 > 120} };
            sleep 5;
        };
        private _fnc_csKinds = {
            params ["_sideObj"];
            if (isNil "NEO_radioLogic") exitWith { [] };
            private _kinds = [];
            {
                _x params ["_var", "_word"];
                if (count (NEO_radioLogic getVariable [format [_var, _sideObj], []]) > 0) then { _kinds pushBack _word };
            } forEach [["NEO_radioTrasportArray_%1", "transport"], ["NEO_radioGroundArray_%1", "ground transport"], ["NEO_radioCasArray_%1", "close air support"], ["NEO_radioArtyArray_%1", "artillery"]];
            _kinds
        };

        private _briefing = createHashMap;
        {
            private _side = _x;
            private _sideObj = [_side] call ALIVE_fnc_sideTextToObject;
            private _friendly = _commanders select { ([[_x select 0] call ALIVE_fnc_sideTextToObject, _sideObj] call BIS_fnc_sideIsFriendly) };
            private _enemy = _commanders select { ([[_x select 0] call ALIVE_fnc_sideTextToObject, _sideObj] call BIS_fnc_sideIsEnemy) };

            private _fnc_describe = {
                params ["_list", "_ours"];
                if (_list isEqualTo []) exitWith { [if (_ours) then { "No AI Commander is fighting alongside you." } else { "No enemy AI Commander has been identified." }] };
                _list apply {
                    _x params ["", "_factions", "_type", "_objectives"];
                    private _what = switch (_type) do {
                        case "occupation": { "holding the ground it has" };
                        case "dugin": { "dug in where it stands" };
                        case "assault": { "attacking one objective at a time, in waves" };
                        case "frontline": { "pushing a front line forward" };
                        case "asymmetric": { "running an insurgency" };
                        default { "on the offensive" };
                    };
                    format ["%1: %2, %3 across %4 objectives.", (_factions apply { _x call _fnc_facName }) joinString ", ", (_factions call _fnc_groups) call _fnc_strength, _what, _objectives]
                }
            };

            private _mission = if (_friendly isEqualTo []) then {
                "Operate independently. There is no AI Commander on your side, so the fight is yours to direct."
            } else {
                private _types = _friendly apply { _x select 2 };
                switch (true) do {
                    case ("asymmetric" in _types): { "Support the insurgency: hit the occupying forces where they are weak, recruit, and stay out of sight." };
                    case ("invasion" in _types): { "Support your AI Commander's offensive: take enemy-held objectives and hold them. Your task list and the command tablet say where you're needed." };
                    case ("frontline" in _types): { "Support your AI Commander's front line: it takes the objectives just beyond the line and holds what it has behind it. The map shows where the front is. Your task list and the command tablet say where you're needed." };
                    case ("assault" in _types): { "Support your AI Commander's assault: it attacks one objective at a time, in waves, until it falls. Your task list and the command tablet say where you're needed." };
                    default { "Hold what your AI Commander holds and push back any enemy attack. Your task list and the command tablet say where you're needed." };
                };
            };

            private _support = [];
            private _cs = [_sideObj] call _fnc_csKinds;
            if (_cs isNotEqualTo []) then { _support pushBack format ["Combat Support: %1, called from the support menu.", _cs joinString ", "] };
            if (count (entities "ALiVE_sup_player_resupply") > 0) then { _support pushBack "Player Logistics is in this mission: supplies, vehicles and reinforcements may be requested from the command tablet." };
            if (["ALiVE_mil_ato", _sideObj] call _fnc_servesSide) then { _support pushBack "An Air Component Commander flies its own sorties and takes air requests from the tablet." };
            if (["ALiVE_mil_logistics", _sideObj] call _fnc_servesSide) then { _support pushBack "Your AI Commander is resupplied by its own logistics, so its losses are replaced over time." };
            if (_support isEqualTo []) then { _support pushBack "No ALiVE support has been set up for your side." };

            _briefing set [_side, [
                ["Situation", _situation],
                ["Friendly forces", ([_friendly, true] call _fnc_describe) joinString "<br/>"],
                ["Enemy forces", ([_enemy, false] call _fnc_describe) joinString "<br/>"],
                ["Mission", _mission],
                ["Support", _support joinString "<br/>"]
            ]];
        } forEach ["WEST", "EAST", "GUER"];

        ALiVE_c2istar_briefing = _briefing toArray false;
        publicVariable "ALiVE_c2istar_briefing";
        ["C2ISTAR: briefing written for %1 AI Commander(s)", count _commanders] call ALiVE_fnc_dump;
    };

    case "listen": {
        private["_listenerID"];

        _listenerID = [ALIVE_eventLog, "addListener",[_logic, ["TASKS_UPDATED"]]] call ALIVE_fnc_eventLog;
        _logic setVariable ["listenerID", _listenerID];
    };

    case "handleEvent": {

        private["_event","_eventData"];

        if(typeName _args == "ARRAY") then {

            _event = _args;

            // a response event from task handler has been received.
            // if the we are a dedicated server,
            // dispatch the event to the player who requested it
            if((isServer && isMultiplayer) || isDedicated) then {

                private ["_eventData","_playerID","_player"];

                _eventData = [_event, "data"] call ALIVE_fnc_hashGet;

                _playerID = _eventData select 0;

                _player = [_playerID] call ALIVE_fnc_getPlayerByUID;

                if !(isNull _player) then {
                    _event remoteExec ["ALIVE_fnc_C2TabletEventToClient", _player];
                };

            }else{

                // the player is the server

                [_logic, "handleServerResponse", _event] call MAINCLASS;

            };

        };
    };

    case "handleServerResponse": {

        // event handler for response from server
        // events

        private["_event","_eventData","_type"];

        if(typeName _args == "ARRAY") then {

            _event = _args;
            _type = [_event, "type"] call ALIVE_fnc_hashGet;
            _eventData = [_event, "data"] call ALIVE_fnc_hashGet;

            switch(_type) do {
                case "TASKS_UPDATED": {

                    private["_taskState"];

                    _taskState = _eventData select 1;

                    [_logic,"updateCurrentTaskList",_taskState] call MAINCLASS;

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

                [_logic,"disableAll"] call MAINCLASS;

                sleep 0.5;

                _state = [_logic,"state"] call MAINCLASS;

                switch(_state) do {

                    case "INIT":{

                        // the interface is opened
                        // for the first time

                        [_logic,"enableTasking"] call MAINCLASS;

                        [_logic,"loadInitialData"] call MAINCLASS;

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

            private ["_markers"];

            // Show GPS
            showGPS true;

            _markers = [_logic,"taskMarker"] call MAINCLASS;

            if(count _markers > 0) then {
                deleteMarkerLocal (_markers select 0);
            };

            ALiVE_C2ISTAR_taskReturnPoint = nil;
            deleteMarkerLocal format["%1%2",MTEMPLATE,"return"];

        };

    };
    case "tabletOnAction": {

        // The machine has an interface? Must be a MP client, SP client or a client that acts as host!
        if (hasInterface) then {

            if (isnil "_args") exitwith {};

            private ["_action"];

            _action = _args select 0;
            _args = _args select 1;

            switch(_action) do {

                case "OPEN": {

                    ["C2Tablet"] call ALiVE_fnc_tabletOpen;

                };

                case "TASK_ADD_BUTTON_CLICK": {

                    [_logic,"disableTasking"] call MAINCLASS;
                    [_logic,"enableAddTask"] call MAINCLASS;

                };

                case "TASK_ADD_BACK_BUTTON_CLICK": {

                    [_logic,"disableAddTask"] call MAINCLASS;
                    [_logic,"enableTasking"] call MAINCLASS;
                };

                case "TASK_ADD_STATE_LIST_SELECT": {

                    private ["_taskingState","_stateList","_selectedIndex","_listOptions","_listValues","_selectedOption","_selectedValue"];

                    _taskingState = [_logic,"taskingState"] call MAINCLASS;

                    _stateList = _args select 0 select 0;
                    _selectedIndex = _args select 0 select 1;
                    _listOptions = [_taskingState,"currentTaskStateOptions"] call ALIVE_fnc_hashGet;
                    _listValues = [_taskingState,"currentTaskStateValues"] call ALIVE_fnc_hashGet;
                    _selectedOption = _listOptions select _selectedIndex;
                    _selectedValue = _listValues select _selectedIndex;

                    [_taskingState,"currentTaskStateSelectedIndex",_selectedIndex] call ALIVE_fnc_hashSet;
                    [_taskingState,"currentTaskStateSelectedValue",_selectedValue] call ALIVE_fnc_hashSet;

                    [_logic,"taskingState",_taskingState] call MAINCLASS;

                    //_taskingState call ALIVE_fnc_inspectHash;
                };

                case "TASK_ADD_APPLY_LIST_SELECT": {

                    private ["_taskingState","_stateList","_selectedIndex","_listOptions","_listValues","_selectedOption","_selectedValue"];

                    _taskingState = [_logic,"taskingState"] call MAINCLASS;

                    _stateList = _args select 0 select 0;
                    _selectedIndex = _args select 0 select 1;
                    _listOptions = [_taskingState,"currentTaskApplyOptions"] call ALIVE_fnc_hashGet;
                    _listValues = [_taskingState,"currentTaskApplyValues"] call ALIVE_fnc_hashGet;
                    _selectedOption = _listOptions select _selectedIndex;
                    _selectedValue = _listValues select _selectedIndex;

                    [_taskingState,"currentTaskApplySelectedIndex",_selectedIndex] call ALIVE_fnc_hashSet;
                    [_taskingState,"currentTaskApplySelectedValue",_selectedValue] call ALIVE_fnc_hashSet;

                    [_logic,"taskingState",_taskingState] call MAINCLASS;

                    //_taskingState call ALIVE_fnc_inspectHash;
                };

                case "TASK_ADD_CURRENT_LIST_SELECT": {

                    private ["_taskingState","_currentList","_selectedIndex","_listOptions","_listValues","_selectedOption","_selectedValue"];

                    _taskingState = [_logic,"taskingState"] call MAINCLASS;

                    _currentList = _args select 0 select 0;
                    _selectedIndex = _args select 0 select 1;
                    _listOptions = [_taskingState,"currentTaskCurrentOptions"] call ALIVE_fnc_hashGet;
                    _listValues = [_taskingState,"currentTaskCurrentValues"] call ALIVE_fnc_hashGet;
                    _selectedOption = _listOptions select _selectedIndex;
                    _selectedValue = _listValues select _selectedIndex;

                    [_taskingState,"currentTaskCurrentSelectedIndex",_selectedIndex] call ALIVE_fnc_hashSet;
                    [_taskingState,"currentTaskCurrentSelectedValue",_selectedValue] call ALIVE_fnc_hashSet;

                    [_logic,"taskingState",_taskingState] call MAINCLASS;

                    //_taskingState call ALIVE_fnc_inspectHash;
                };

                case "TASK_ADD_PARENT_LIST_SELECT": {

                    private ["_taskingState","_currentList","_selectedIndex","_listOptions","_listValues","_selectedOption","_selectedValue"];

                    _taskingState = [_logic,"taskingState"] call MAINCLASS;

                    _currentList = _args select 0 select 0;
                    _selectedIndex = _args select 0 select 1;
                    _listOptions = [_taskingState,"currentTaskParentOptions"] call ALIVE_fnc_hashGet;
                    _listValues = [_taskingState,"currentTaskParentValues"] call ALIVE_fnc_hashGet;
                    _selectedOption = _listOptions select _selectedIndex;
                    _selectedValue = _listValues select _selectedIndex;

                    [_taskingState,"currentTaskParentSelectedIndex",_selectedIndex] call ALIVE_fnc_hashSet;
                    [_taskingState,"currentTaskParentSelectedValue",_selectedValue] call ALIVE_fnc_hashSet;

                    [_logic,"taskingState",_taskingState] call MAINCLASS;

                    //_taskingState call ALIVE_fnc_inspectHash;
                };

                case "TASK_ADD_CREATE_BUTTON_CLICK": {

                    private ["_taskingState","_titleEdit","_descriptionEdit","_title","_description","_marker","_destination",
                    "_side","_faction","_selectedPlayers","_selectedPlayersValues","_selectedPlayersOptions","_event","_requestID",
                    "_playerID","_state","_apply","_current","_parent","_statusText","_errors","_errorMessage","_source","_editingDisabled",
                    "_rev","_id","_newSelectedPlayerValues","_newSelectedPlayerOptions"];

                    _taskingState = [_logic,"taskingState"] call MAINCLASS;

                    _titleEdit = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddTitleEdit);
                    _descriptionEdit = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddDescriptionEdit);

                    _title = ctrlText _titleEdit;
                    _description = ctrlText _descriptionEdit;

                    _side = [_logic,"side"] call MAINCLASS;
                    _faction = [_logic,"faction"] call MAINCLASS;
                    _marker = [_logic,"taskMarker"] call MAINCLASS;
                    _destination = [_logic,"taskDestination"] call MAINCLASS;
                    _source = "PLAYER";
                    _editingDisabled = false;

                    _state = [_taskingState,"currentTaskStateSelectedValue"] call ALIVE_fnc_hashGet;
                    _apply = [_taskingState,"currentTaskApplySelectedValue"] call ALIVE_fnc_hashGet;
                    _current = [_taskingState,"currentTaskCurrentSelectedValue"] call ALIVE_fnc_hashGet;
                    _parent = [_taskingState,"currentTaskParentSelectedValue"] call ALIVE_fnc_hashGet;

                    _rev = "";
                    _id = "";

                    _playerID = getPlayerUID player;
                    _requestID = format["%1_%2",_faction,floor(time)];

                    _selectedPlayers = [];
                    _selectedPlayersValues = [_taskingState,"selectedPlayerListValues"] call ALIVE_fnc_hashGet;
                    _selectedPlayersOptions = [_taskingState,"selectedPlayerListOptions"] call ALIVE_fnc_hashGet;

                    _newSelectedPlayerValues = [];
                    _newSelectedPlayerOptions = [];

                    _newSelectedPlayerValues = _newSelectedPlayerValues + _selectedPlayersValues;
                    _newSelectedPlayerOptions = _newSelectedPlayerOptions + _selectedPlayersOptions;

                    _selectedPlayers set [0, _newSelectedPlayerValues];
                    _selectedPlayers set [1, _newSelectedPlayerOptions];

                    _statusText = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddStatusText);

                    _errors = false;

                    if(count _newSelectedPlayerOptions == 0) then {
                        _errors = true;
                        _errorMessage = "You need to select some players";
                    };

                    if(count _destination == 0) then {
                        _errors = true;
                        _errorMessage = "You need to select a destination";
                    };

                    if(_state == "") then {
                        _errors = true;
                        _errorMessage = "You need to select a task state";
                    };

                    if(_apply == "") then {
                        _errors = true;
                        _errorMessage = "You need to select task application";
                    };

                    if(_current == "") then {
                        _errors = true;
                        _errorMessage = "You need to select if task is current";
                    };

                    if(_parent == "") then {
                        _errors = true;
                        _errorMessage = "You need to select if task has a parent";
                    };

                    if(_errors) then {

                        _statusText ctrlSetText _errorMessage;
                        _statusText ctrlSetTextColor [0.729,0.216,0.235,1];

                    }else{

                        _event = ['TASK_CREATE', [_requestID,_playerID,_side,_destination,_faction,_title,_description,_selectedPlayers,_state,_apply,_current,_parent,_source,_editingDisabled,_rev,_id], "C2ISTAR"] call ALIVE_fnc_event;

                        if (isServer) then {
                            [ALIVE_eventLog, "addEvent",_event] call ALIVE_fnc_eventLog;
                        } else {
                            [_event] remoteExec ["ALIVE_fnc_addEventToServer", 2];
                            //["server","ALIVE_ADD_EVENT",[[_event],"ALIVE_fnc_addEventToServer"]] call ALiVE_fnc_BUS;
                        };

                        [_logic,"disableAddTask"] call MAINCLASS;
                        [_logic,"enableTasking"] call MAINCLASS;

                    };
                };

                case "TASK_ADD_MAP_CLICK": {

                    private ["_button","_posX","_posY","_map","_position","_markers","_marker","_markerLabel","_selectedDeliveryValue"];

                    _button = _args select 0 select 1;
                    _posX = _args select 0 select 2;
                    _posY = _args select 0 select 3;

                    if(_button == 0) then {

                        _markers = [_logic,"taskMarker"] call MAINCLASS;

                        if(count _markers > 0) then {
                            deleteMarkerLocal (_markers select 0);
                        };

                        _map = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddMap);

                        _position = _map ctrlMapScreenToWorld [_posX, _posY];

                        ctrlMapAnimClear _map;
                        _map ctrlMapAnimAdd [0.5, ctrlMapScale _map, _position];
                        ctrlMapAnimCommit _map;

                        _marker = createMarkerLocal [format["%1%2",MTEMPLATE,"marker"],_position];
                        _marker setMarkerAlphaLocal 1;
                        _marker setMarkerTextLocal "Destination";
                        // ALiVE's destination pin when the player has its pins on, named by the map label layer
                        _marker setMarkerTypeLocal (["pinType", ["hd_Objective_noShadow", "destination"]] call ALiVE_fnc_mapPins);
                        ["adopt", [_marker, markerText _marker, 65, "ColorBlack", {}, [], "auto"]] call ALiVE_fnc_mapPins;

                        [_logic,"taskMarker",[_marker]] call MAINCLASS;
                        [_logic,"taskDestination",_position] call MAINCLASS;
                    };

                };

                case "TASK_ADD_MAP_CLICK_NULL": {

                };

                case "TASK_ADD_MANAGE_PLAYERS_BUTTON_CLICK": {

                    [_logic,"disableAddTask"] call MAINCLASS;
                    [_logic,"enableAddTaskManagePlayers"] call MAINCLASS;

                };

                case "TASK_ADD_MANAGE_PLAYERS_BACK_BUTTON_CLICK": {

                    [_logic,"disableAddTaskManagePlayers"] call MAINCLASS;
                    [_logic,"enableAddTask"] call MAINCLASS;

                };

                case "TASK_PLAYER_LIST_SELECT": {

                    private ["_taskingState","_playerList","_selectedIndex","_listOptions","_listValues","_selectedOption","_selectedValue","_selectedPlayersAddTaskButton","_selectedPlayersClearButton"];

                    _taskingState = [_logic,"taskingState"] call MAINCLASS;

                    _playerList = _args select 0 select 0;
                    _selectedIndex = _args select 0 select 1;
                    _listOptions = [_taskingState,"playerListOptions"] call ALIVE_fnc_hashGet;
                    _listValues = [_taskingState,"playerListValues"] call ALIVE_fnc_hashGet;
                    _selectedOption = _listOptions select _selectedIndex;
                    _selectedValue = _listValues select _selectedIndex;

                    [_taskingState,"playerListSelectedIndex",_selectedIndex] call ALIVE_fnc_hashSet;
                    [_taskingState,"playerListSelectedValue",_selectedValue] call ALIVE_fnc_hashSet;

                    [_logic,"taskingState",_taskingState] call MAINCLASS;

                    //_taskingState call ALIVE_fnc_inspectHash;

                    _selectedPlayersClearButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectedPlayersClearButton);
                    _selectedPlayersClearButton ctrlShow true;

                    _selectedPlayersClearButton ctrlSetEventHandler ["MouseButtonClick", "['TASK_SELECTED_PLAYER_LIST_CLEAR_BUTTON_CLICK',[_this]] call ALIVE_fnc_C2TabletOnAction"];

                    private ["_selectedPlayerListOptions","_selectedPlayerListValues","_selectedPlayerList"];

                    _selectedPlayerListOptions = [_taskingState,"selectedPlayerListOptions"] call ALIVE_fnc_hashGet;
                    _selectedPlayerListValues = [_taskingState,"selectedPlayerListValues"] call ALIVE_fnc_hashGet;

                    if!(_selectedOption in _selectedPlayerListOptions) then {

                        _selectedPlayerListOptions pushback _selectedOption;
                        _selectedPlayerListValues pushback _selectedValue;

                        [_taskingState,"selectedPlayerListOptions",_selectedPlayerListOptions] call ALIVE_fnc_hashSet;
                        [_taskingState,"selectedPlayerListValues",_selectedPlayerListValues] call ALIVE_fnc_hashSet;

                        _selectedPlayerList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectedPlayerList);

                        _selectedPlayerList lbAdd format["%1", _selectedOption];

                        private ["_selectGroupButton"];

                        _selectGroupButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectGroupButton);
                        _selectGroupButton ctrlShow true;

                        _selectGroupButton ctrlSetEventHandler ["MouseButtonClick", "['TASK_SELECT_GROUP_BUTTON_CLICK',[_this]] call ALIVE_fnc_C2TabletOnAction"];

                        [_logic,"taskingState",_taskingState] call MAINCLASS;
                    };

                };

                case "TASK_SELECT_GROUP_BUTTON_CLICK": {

                    private ["_taskingState","_selectedIndex","_listValues","_selectedPlayerUID","_playersInGroup"];

                    _taskingState = [_logic,"taskingState"] call MAINCLASS;

                    _selectedIndex = [_taskingState,"playerListSelectedIndex"] call ALIVE_fnc_hashGet;
                    _listValues = [_taskingState,"playerListValues"] call ALIVE_fnc_hashGet;

                    _selectedPlayerUID = _listValues select _selectedIndex;

                    _playersInGroup = [_selectedPlayerUID] call ALiVE_fnc_getPlayersInGroupDataSource;

                    if(count (_playersInGroup select 0) > 0) then {

                        private ["_selectedPlayerListOptions","_selectedPlayerListValues","_selectedPlayerList","_currentGroupPlayers","_currentGroupPlayerOptions","_currentGroupPlayerValues"];

                        _selectedPlayerListOptions = [_taskingState,"selectedPlayerListOptions"] call ALIVE_fnc_hashGet;
                        _selectedPlayerListValues = [_taskingState,"selectedPlayerListValues"] call ALIVE_fnc_hashGet;

                        _selectedPlayerList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectedPlayerList);

                        _currentGroupPlayerOptions = _playersInGroup select 0;
                        _currentGroupPlayerValues = _playersInGroup select 1;

                        {
                            if!(_x in _selectedPlayerListOptions) then {
                                _selectedPlayerListOptions pushback _x;
                                _selectedPlayerList lbAdd format["%1", _x];
                            };
                        } forEach _currentGroupPlayerOptions;

                        {
                            if!(_x in _selectedPlayerListValues) then {
                                _selectedPlayerListValues pushback _x;
                            };
                        } forEach _currentGroupPlayerValues;

                        [_taskingState,"selectedPlayerListOptions",_selectedPlayerListOptions] call ALIVE_fnc_hashSet;
                        [_taskingState,"selectedPlayerListValues",_selectedPlayerListValues] call ALIVE_fnc_hashSet;
                    };

                };

                case "TASK_SELECTED_PLAYER_LIST_SELECT": {

                    private ["_taskingState","_selectedPlayerList","_selectedIndex","_listOptions","_listValues","_selectedOption","_selectedValue"];

                    _taskingState = [_logic,"taskingState"] call MAINCLASS;

                    _selectedPlayerList = _args select 0 select 0;
                    _selectedIndex = _args select 0 select 1;
                    _listOptions = [_taskingState,"selectedPlayerListOptions"] call ALIVE_fnc_hashGet;
                    _listValues = [_taskingState,"selectedPlayerListValues"] call ALIVE_fnc_hashGet;
                    _selectedOption = _listOptions select _selectedIndex;
                    _selectedValue = _listValues select _selectedIndex;

                    [_taskingState,"selectedPlayerListSelectedIndex",_selectedIndex] call ALIVE_fnc_hashSet;
                    [_taskingState,"selectedPlayerListSelectedValue",_selectedValue] call ALIVE_fnc_hashSet;

                    [_logic,"taskingState",_taskingState] call MAINCLASS;

                    //_taskingState call ALIVE_fnc_inspectHash;

                    private ["_selectedPlayerListDeleteButton","_selectedPlayersClearButton"];

                    _selectedPlayerListDeleteButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectedPlayerListDeleteButton);
                    _selectedPlayerListDeleteButton ctrlShow true;

                    _selectedPlayerListDeleteButton ctrlSetEventHandler ["MouseButtonClick", "['TASK_SELECTED_PLAYER_LIST_DELETE_BUTTON_CLICK',[_this]] call ALIVE_fnc_C2TabletOnAction"];

                };

                case "TASK_SELECTED_PLAYER_LIST_DELETE_BUTTON_CLICK": {

                    private ["_taskingState","_deleteButton","_selectedPlayerList","_selectedIndex","_listOptions","_listValues","_delete","_selectedPlayersAddTaskButton","_selectedPlayersClearButton"];

                     _taskingState = [_logic,"taskingState"] call MAINCLASS;

                    _deleteButton = _args select 0 select 0;
                    _selectedPlayerList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectedPlayerList);
                    _selectedIndex = lbCurSel _selectedPlayerList;
                    _listOptions = [_taskingState,"selectedPlayerListOptions"] call ALIVE_fnc_hashGet;
                    _listValues = [_taskingState,"selectedPlayerListValues"] call ALIVE_fnc_hashGet;

                    _listOptions set [_selectedIndex,"del"];
                    _listValues set [_selectedIndex,"del"];

                    _delete = ["del"];

                    _listOptions = _listOptions - _delete;
                    _listValues = _listValues - _delete;

                    [_taskingState,"selectedPlayerListOptions",_listOptions] call ALIVE_fnc_hashSet;
                    [_taskingState,"selectedPlayerListValues",_listValues] call ALIVE_fnc_hashSet;

                    [_logic,"taskingState",_taskingState] call MAINCLASS;

                    _selectedPlayerList lbDelete _selectedIndex;

                    _deleteButton ctrlShow false;

                    if(count _listOptions == 0) then {

                        _selectedPlayersAddTaskButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectedPlayersAddTaskButton);
                        _selectedPlayersAddTaskButton ctrlShow false;

                        _selectedPlayersClearButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectedPlayersClearButton);
                        _selectedPlayersClearButton ctrlShow false;

                    };

                };

                case "TASK_SELECTED_PLAYER_LIST_CLEAR_BUTTON_CLICK": {

                    private ["_taskingState","_selectedPlayerList","_selectedPlayersAddTaskButton","_selectedPlayersClearButton"];

                    _taskingState = [_logic,"taskingState"] call MAINCLASS;

                    _selectedPlayerList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectedPlayerList);

                    [_taskingState,"selectedPlayerListOptions",[]] call ALIVE_fnc_hashSet;
                    [_taskingState,"selectedPlayerListValues",[]] call ALIVE_fnc_hashSet;

                    [_logic,"taskingState",_taskingState] call MAINCLASS;

                    lbClear _selectedPlayerList;

                    _selectedPlayersAddTaskButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectedPlayersAddTaskButton);
                    _selectedPlayersAddTaskButton ctrlShow false;

                    _selectedPlayersClearButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectedPlayersClearButton);
                    _selectedPlayersClearButton ctrlShow false;
                };

                case "TASK_CURRENT_TASK_LIST_SELECT": {

                    private ["_taskingState","_currentTaskList","_selectedIndex","_listOptions","_listValues","_selectedOption","_selectedValue"];

                    _taskingState = [_logic,"taskingState"] call MAINCLASS;

                    _currentTaskList = _args select 0 select 0;
                    _selectedIndex = _args select 0 select 1;
                    _listOptions = [_taskingState,"currentTaskListOptions"] call ALIVE_fnc_hashGet;
                    _listValues = [_taskingState,"currentTaskListValues"] call ALIVE_fnc_hashGet;
                    _selectedOption = _listOptions select _selectedIndex;
                    _selectedValue = _listValues select _selectedIndex;

                    [_taskingState,"currentTaskListSelectedIndex",_selectedIndex] call ALIVE_fnc_hashSet;
                    [_taskingState,"currentTaskListSelectedValue",_selectedValue] call ALIVE_fnc_hashSet;

                    [_logic,"taskingState",_taskingState] call MAINCLASS;

                    //_taskingState call ALIVE_fnc_inspectHash;

                    private ["_taskCurrentEditButton","_taskCurrentDeleteButton"];

                    _taskCurrentEditButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskCurrentListEditButton);
                    _taskCurrentEditButton ctrlShow true;
                    _taskCurrentEditButton ctrlSetEventHandler ["MouseButtonClick", "['TASK_CURRENT_EDIT_BUTTON_CLICK',[_this]] call ALIVE_fnc_C2TabletOnAction"];

                    // Only allow parent tasks to be deleted
                    _taskCurrentDeleteButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskCurrentListDeleteButton);
                    _taskCurrentDeleteButton ctrlShow false;

                    private _currentTask = [_taskingState,"currentTaskListSelectedValue"] call ALIVE_fnc_hashGet;
                    private _isParentTask = _currentTask select 11 == "None";

                    if (_isParentTask) then {
                        _taskCurrentDeleteButton ctrlShow true;
                        _taskCurrentDeleteButton ctrlSetEventHandler ["MouseButtonClick", "['TASK_CURRENT_DELETE_BUTTON_CLICK',[_this]] call ALIVE_fnc_C2TabletOnAction"];
                    };

                    // Decline Task (#1233): a task this player is on, unless the mission turned it off
                    private _taskCurrentDeclineButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskCurrentListDeclineButton);
                    _taskCurrentDeclineButton ctrlShow false;
                    private _onIt = ((_currentTask param [7, [[]]]) param [0, []]) isEqualType [] && {(getPlayerUID player) in ((_currentTask param [7, [[]]]) param [0, []])};
                    if (_isParentTask && {_onIt} && {missionNamespace getVariable ["ALiVE_c2istar_taskDecline", true]}) then {
                        _taskCurrentDeclineButton ctrlShow true;
                        _taskCurrentDeclineButton ctrlSetEventHandler ["MouseButtonClick", "['TASK_CURRENT_DECLINE_BUTTON_CLICK',[_this]] call ALIVE_fnc_C2TabletOnAction"];
                    };

                };

                case "TASK_CURRENT_EDIT_BUTTON_CLICK": {

                    [_logic,"disableTasking"] call MAINCLASS;
                    [_logic,"enableEditTask"] call MAINCLASS;

                };

                case "TASK_CURRENT_DELETE_BUTTON_CLICK": {

                    private ["_taskingState","_currentTask","_taskID","_side","_playerID","_event"];

                    _taskingState = [_logic,"taskingState"] call MAINCLASS;

                    _currentTask = [_taskingState,"currentTaskListSelectedValue"] call ALIVE_fnc_hashGet;

                    _side = [_logic,"side"] call MAINCLASS;
                    _playerID = getPlayerUID player;
                    _taskID = _currentTask select 0;

                    _event = ['TASK_DELETE', [_taskID,_playerID,_side], "C2ISTAR"] call ALIVE_fnc_event;

                    if(isServer) then {
                        [ALIVE_eventLog, "addEvent",_event] call ALIVE_fnc_eventLog;
                    }else{
                        [_event] remoteExec ["ALIVE_fnc_addEventToServer", 2];
                        //["server","ALIVE_ADD_EVENT",[[_event],"ALIVE_fnc_addEventToServer"]] call ALiVE_fnc_BUS;
                    };

                    private ["_taskCurrentEditButton","_taskCurrentDeleteButton"];

                    _taskCurrentEditButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskCurrentListEditButton);
                    _taskCurrentEditButton ctrlShow false;

                    _taskCurrentDeleteButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskCurrentListDeleteButton);
                    _taskCurrentDeleteButton ctrlShow false;

                };

                // the player takes themself off the selected task; the server cancels it when nobody is left on it (#1233)
                case "TASK_CURRENT_DECLINE_BUTTON_CLICK": {
                    private _taskingState = [_logic,"taskingState"] call MAINCLASS;
                    private _currentTask = [_taskingState,"currentTaskListSelectedValue"] call ALIVE_fnc_hashGet;
                    private _event = ['TASK_DECLINE', [_currentTask select 0, getPlayerUID player, [_logic,"side"] call MAINCLASS], "C2ISTAR"] call ALIVE_fnc_event;
                    if (isServer) then {
                        [ALIVE_eventLog, "addEvent",_event] call ALIVE_fnc_eventLog;
                    } else {
                        [_event] remoteExec ["ALIVE_fnc_addEventToServer", 2];
                    };
                    { (C2_getControl(C2Tablet_CTRL_MainDisplay,_x)) ctrlShow false } forEach [C2Tablet_CTRL_TaskCurrentListEditButton, C2Tablet_CTRL_TaskCurrentListDeleteButton, C2Tablet_CTRL_TaskCurrentListDeclineButton];
                };

                case "TASK_EDIT_BACK_BUTTON_CLICK": {
                    [_logic,"disableEditTask"] call MAINCLASS;
                    [_logic,"enableTasking"] call MAINCLASS;
                };

                case "TASK_EDIT_BUTTON_CLICK": {

                    private ["_taskingState","_currentTask","_titleEdit","_descriptionEdit","_title","_description",
                    "_side","_faction","_marker","_destination","_selectedPlayers","_event","_taskID","_playerID","_state",
                    "_selectedPlayerListOptions","_selectedPlayerListValues","_apply","_current","_parent","_newSelectedPlayerListOptions",
                    "_newSelectedPlayerListValues","_statusText","_errors","_errorMessage","_source","_rev","_id","_editingDisabled"];

                    _taskingState = [_logic,"taskingState"] call MAINCLASS;

                    _currentTask = [_taskingState,"currentTaskListSelectedValue"] call ALIVE_fnc_hashGet;

                    _titleEdit = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddTitleEdit);
                    _descriptionEdit = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddDescriptionEdit);

                    _title = ctrlText _titleEdit;
                    _description = ctrlText _descriptionEdit;

                    _side = [_logic,"side"] call MAINCLASS;
                    _faction = [_logic,"faction"] call MAINCLASS;
                    _marker = [_logic,"taskMarker"] call MAINCLASS;
                    _destination = [_logic,"taskDestination"] call MAINCLASS;
                    _source = [_logic,"taskSource"] call MAINCLASS;
                    _editingDisabled = [_logic,"taskEditingDisabled"] call MAINCLASS;
                    _rev = [_logic,"taskRevision"] call MAINCLASS;
                    _id = [_logic,"taskID"] call MAINCLASS;

                    _state = [_taskingState,"currentTaskStateSelectedValue"] call ALIVE_fnc_hashGet;
                    _apply = [_taskingState,"currentTaskApplySelectedValue"] call ALIVE_fnc_hashGet;
                    _current = [_taskingState,"currentTaskCurrentSelectedValue"] call ALIVE_fnc_hashGet;
                    _parent = [_taskingState,"currentTaskParentSelectedValue"] call ALIVE_fnc_hashGet;

                    _playerID = getPlayerUID player;
                    _taskID = _currentTask select 0;

                    _selectedPlayersValues = [_taskingState,"currentTaskSelectedPlayerListOptions"] call ALIVE_fnc_hashGet;
                    _selectedPlayersOptions = [_taskingState,"currentTaskSelectedPlayerListValues"] call ALIVE_fnc_hashGet;

                    /*
                    _selectedPlayerListOptions = _currentTask select 7 select 1;
                    _selectedPlayerListValues = _currentTask select 7 select 0;
                    */

                    _newSelectedPlayerListOptions = [];
                    _newSelectedPlayerListOptions = _newSelectedPlayerListOptions + _selectedPlayersValues;

                    _newSelectedPlayerListValues = [];
                    _newSelectedPlayerListValues = _newSelectedPlayerListValues + _selectedPlayersOptions;

                    _selectedPlayers = [];
                    _selectedPlayers set [0, _newSelectedPlayerListValues];
                    _selectedPlayers set [1, _newSelectedPlayerListOptions];

                    _statusText = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddStatusText);

                    _errors = false;
                    _errorMessage = "";

                    if(count _newSelectedPlayerListOptions == 0) then {
                        _errors = true;
                        _errorMessage = "You need to select some players";
                    };

                    if(count _destination == 0) then {
                        _errors = true;
                        _errorMessage = "You need to select a destination";
                    };

                    if(_state == "") then {
                        _errors = true;
                        _errorMessage = "You need to select a task state";
                    };

                    if(_apply == "") then {
                        _errors = true;
                        _errorMessage = "You need to select task application";
                    };

                    if(_current == "") then {
                        _errors = true;
                        _errorMessage = "You need to select if task is current";
                    };

                    if(_parent == "") then {
                        _errors = true;
                        _errorMessage = "You need to select if task has a parent";
                    };

                    if(_errors) then {

                        _statusText ctrlSetText _errorMessage;
                        _statusText ctrlSetTextColor [0.729,0.216,0.235,1];

                    }else{

                        _event = ['TASK_UPDATE', [_taskID,_playerID,_side,_destination,_faction,_title,_description,_selectedPlayers,_state,_apply,_current,_parent,_source,_editingDisabled,_rev,_id], "C2ISTAR"] call ALIVE_fnc_event;

                        if(isServer) then {
                            [ALIVE_eventLog, "addEvent",_event] call ALIVE_fnc_eventLog;
                        }else{
                            [_event] remoteExec ["ALIVE_fnc_addEventToServer", 2];
                            //["server","ALIVE_ADD_EVENT",[[_event],"ALIVE_fnc_addEventToServer"]] call ALiVE_fnc_BUS;
                        };

                        [_logic,"disableEditTask"] call MAINCLASS;
                        [_logic,"enableTasking"] call MAINCLASS;

                    };
                };

                case "TASK_EDIT_MANAGE_PLAYERS_BUTTON_CLICK": {

                    [_logic,"disableEditTask"] call MAINCLASS;
                    [_logic,"enableEditTaskManagePlayers"] call MAINCLASS;

                };

                case "TASK_EDIT_MANAGE_PLAYERS_BACK_BUTTON_CLICK": {

                    [_logic,"disableEditTaskManagePlayers"] call MAINCLASS;
                    [_logic,"enableEditTask"] call MAINCLASS;

                };

                case "TASK_EDIT_MANAGE_PLAYER_LIST_SELECT": {

                    private ["_taskingState","_playerList","_selectedIndex","_listOptions","_listValues","_selectedOption","_selectedValue","_selectedPlayersAddTaskButton","_selectedPlayersClearButton"];

                    _taskingState = [_logic,"taskingState"] call MAINCLASS;

                    _playerList = _args select 0 select 0;
                    _selectedIndex = _args select 0 select 1;
                    _listOptions = [_taskingState,"currentTaskPlayerListOptions"] call ALIVE_fnc_hashGet;
                    _listValues = [_taskingState,"currentTaskPlayerListValues"] call ALIVE_fnc_hashGet;
                    _selectedOption = _listOptions select _selectedIndex;
                    _selectedValue = _listValues select _selectedIndex;

                    [_taskingState,"currentTaskPlayerListSelectedIndex",_selectedIndex] call ALIVE_fnc_hashSet;
                    [_taskingState,"currentTaskPlayerListSelectedValue",_selectedValue] call ALIVE_fnc_hashSet;

                    [_logic,"taskingState",_taskingState] call MAINCLASS;

                    //_taskingState call ALIVE_fnc_inspectHash;

                    private ["_selectedPlayerListOptions","_selectedPlayerListValues","_selectedPlayerList"];

                    _selectedPlayerListOptions = [_taskingState,"currentTaskSelectedPlayerListOptions"] call ALIVE_fnc_hashGet;
                    _selectedPlayerListValues = [_taskingState,"currentTaskSelectedPlayerListValues"] call ALIVE_fnc_hashGet;

                    if!(_selectedOption in _selectedPlayerListOptions) then {

                        _selectedPlayerListOptions pushback _selectedOption;
                        _selectedPlayerListValues pushback _selectedValue;

                        [_taskingState,"currentTaskSelectedPlayerListOptions",_selectedPlayerListOptions] call ALIVE_fnc_hashSet;
                        [_taskingState,"currentTaskSelectedPlayerListValues",_selectedPlayerListValues] call ALIVE_fnc_hashSet;

                        _selectedPlayerList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectedPlayerList);

                        _selectedPlayerList lbAdd format["%1", _selectedOption];

                        private ["_selectGroupButton"];

                        _selectGroupButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectGroupButton);
                        _selectGroupButton ctrlShow true;

                        _selectGroupButton ctrlSetEventHandler ["MouseButtonClick", "['TASK_EDIT_MANAGER_SELECT_GROUP_BUTTON_CLICK',[_this]] call ALIVE_fnc_C2TabletOnAction"];
                    };
                };

                case "TASK_EDIT_MANAGER_SELECT_GROUP_BUTTON_CLICK": {

                    private ["_taskingState","_selectedIndex","_listValues","_selectedPlayerUID","_playersInGroup"];

                    _taskingState = [_logic,"taskingState"] call MAINCLASS;

                    _selectedIndex = [_taskingState,"currentTaskPlayerListSelectedIndex"] call ALIVE_fnc_hashGet;
                    _listValues = [_taskingState,"currentTaskPlayerListValues"] call ALIVE_fnc_hashGet;

                    _selectedPlayerUID = _listValues select _selectedIndex;

                    _playersInGroup = [_selectedPlayerUID] call ALiVE_fnc_getPlayersInGroupDataSource;

                    if(count (_playersInGroup select 0) > 0) then {

                        private ["_selectedPlayerListOptions","_selectedPlayerListValues","_selectedPlayerList","_currentGroupPlayers","_currentGroupPlayerOptions","_currentGroupPlayerValues"];

                        _selectedPlayerListOptions = [_taskingState,"currentTaskSelectedPlayerListOptions"] call ALIVE_fnc_hashGet;
                        _selectedPlayerListValues = [_taskingState,"currentTaskSelectedPlayerListValues"] call ALIVE_fnc_hashGet;

                        _selectedPlayerList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectedPlayerList);

                        _currentGroupPlayerOptions = _playersInGroup select 0;
                        _currentGroupPlayerValues = _playersInGroup select 1;

                        {
                            if!(_x in _selectedPlayerListOptions) then {
                                _selectedPlayerListOptions pushback _x;
                                _selectedPlayerList lbAdd format["%1", _x];
                            };
                        } forEach _currentGroupPlayerOptions;

                        {
                            if!(_x in _selectedPlayerListValues) then {
                                _selectedPlayerListValues pushback _x;
                            };
                        } forEach _currentGroupPlayerValues;

                        [_taskingState,"currentTaskSelectedPlayerListOptions",_selectedPlayerListOptions] call ALIVE_fnc_hashSet;
                        [_taskingState,"currentTaskSelectedPlayerListValues",_selectedPlayerListValues] call ALIVE_fnc_hashSet;
                    };

                };

                case "TASK_EDIT_MANAGE_SELECTED_PLAYER_LIST_SELECT": {

                    private ["_taskingState","_selectedPlayerList","_selectedIndex","_listOptions","_listValues","_selectedOption","_selectedValue"];

                    _taskingState = [_logic,"taskingState"] call MAINCLASS;

                    _selectedPlayerList = _args select 0 select 0;
                    _selectedIndex = _args select 0 select 1;
                    _listOptions = [_taskingState,"currentTaskSelectedPlayerListOptions"] call ALIVE_fnc_hashGet;
                    _listValues = [_taskingState,"currentTaskSelectedPlayerListValues"] call ALIVE_fnc_hashGet;
                    _selectedOption = _listOptions select _selectedIndex;
                    _selectedValue = _listValues select _selectedIndex;

                    [_taskingState,"currentTaskSelectedPlayerListSelectedIndex",_selectedIndex] call ALIVE_fnc_hashSet;
                    [_taskingState,"currentTaskSelectedPlayerListSelectedValue",_selectedValue] call ALIVE_fnc_hashSet;

                    [_logic,"taskingState",_taskingState] call MAINCLASS;

                    //_taskingState call ALIVE_fnc_inspectHash;

                    private ["_selectedPlayerListDeleteButton","_selectedPlayersClearButton"];

                    _selectedPlayerListDeleteButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectedPlayerListDeleteButton);
                    _selectedPlayerListDeleteButton ctrlShow true;

                    _selectedPlayerListDeleteButton ctrlSetEventHandler ["MouseButtonClick", "['TASK_EDIT_MANAGE_PLAYERS_SELECTED_PLAYER_LIST_DELETE_BUTTON_CLICK',[_this]] call ALIVE_fnc_C2TabletOnAction"];
                };

                case "TASK_EDIT_MANAGE_PLAYERS_SELECTED_PLAYER_LIST_DELETE_BUTTON_CLICK": {

                    private ["_taskingState","_currentTask","_currentTaskPlayers","_currentTaskPlayersOptions","_currentTaskPlayersValues","_deleteButton",
                    "_selectedPlayerList","_selectedIndex","_listOptions","_listValues","_delete","_selectedPlayersAddTaskButton","_selectedPlayersClearButton"];

                    _taskingState = [_logic,"taskingState"] call MAINCLASS;

                    _currentTask = [_taskingState,"currentTaskListSelectedValue"] call ALIVE_fnc_hashGet;
                    _currentTaskPlayers = _currentTask select 7;
                    _currentTaskPlayersOptions = _currentTaskPlayers select 1;
                    _currentTaskPlayersValues = _currentTaskPlayers select 0;

                    _deleteButton = _args select 0 select 0;
                    _selectedPlayerList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectedPlayerList);
                    _selectedIndex = lbCurSel _selectedPlayerList;
                    _listOptions = [_taskingState,"currentTaskSelectedPlayerListOptions"] call ALIVE_fnc_hashGet;
                    _listValues = [_taskingState,"currentTaskSelectedPlayerListValues"] call ALIVE_fnc_hashGet;

                    _listOptions set [_selectedIndex,"del"];
                    _listValues set [_selectedIndex,"del"];

                    _delete = ["del"];

                    _listOptions = _listOptions - _delete;
                    _listValues = _listValues - _delete;

                    [_taskingState,"currentTaskSelectedPlayerListOptions",_listOptions] call ALIVE_fnc_hashSet;
                    [_taskingState,"currentTaskSelectedPlayerListValues",_listValues] call ALIVE_fnc_hashSet;

                    _currentTaskPlayersValues = _currentTaskPlayersValues - _delete;
                    _currentTaskPlayersOptions = _currentTaskPlayersOptions - _delete;

                    _currentTaskPlayers set [0,_currentTaskPlayersValues];
                    _currentTaskPlayers set [1,_currentTaskPlayersOptions];

                    _currentTask set [7,_currentTaskPlayers];

                    [_taskingState,"currentTaskListSelectedValue",_currentTask] call ALIVE_fnc_hashSet;

                    [_logic,"taskingState",_taskingState] call MAINCLASS;

                    _selectedPlayerList lbDelete _selectedIndex;

                    _deleteButton ctrlShow false;
                };

                case "TASK_GENERATE_BUTTON_CLICK": {

                    [_logic,"disableTasking"] call MAINCLASS;
                    [_logic,"enableGenerateTask"] call MAINCLASS;

                };

                case "TASK_GENERATE_BACK_BUTTON_CLICK": {

                    ALiVE_C2ISTAR_taskReturnPoint = nil;
                    deleteMarkerLocal format["%1%2",MTEMPLATE,"return"];

                    [_logic,"disableGenerateTask"] call MAINCLASS;
                    [_logic,"enableTasking"] call MAINCLASS;
                };

                case "TASK_GENERATE_TYPE_LIST_SELECT": {

                    private ["_taskingState","_selectedList","_selectedIndex","_listOptions","_listValues","_selectedOption","_selectedValue"];

                    _taskingState = [_logic,"taskingState"] call MAINCLASS;

                    _selectedList = _args select 0 select 0;
                    _selectedIndex = _args select 0 select 1;
                    _listOptions = [_taskingState,"generateTypeOptions"] call ALIVE_fnc_hashGet;
                    _listValues = [_taskingState,"generateTypeValues"] call ALIVE_fnc_hashGet;
                    _selectedOption = _listOptions select _selectedIndex;
                    _selectedValue = _listValues select _selectedIndex;

                    [_taskingState,"generateTypeListSelectedIndex",_selectedIndex] call ALIVE_fnc_hashSet;
                    [_taskingState,"generateTypeListSelectedValue",_selectedValue] call ALIVE_fnc_hashSet;

                    [_logic,"taskingState",_taskingState] call MAINCLASS;

                    [_logic,"generateTaskReturnHint"] call MAINCLASS;

                    //_taskingState call ALIVE_fnc_inspectHash;

                };

                case "TASK_GENERATE_LOCATION_LIST_SELECT": {

                    private ["_taskingState","_selectedList","_selectedIndex","_listOptions","_listValues","_selectedOption","_selectedValue"];

                    _taskingState = [_logic,"taskingState"] call MAINCLASS;

                    _selectedList = _args select 0 select 0;
                    _selectedIndex = _args select 0 select 1;
                    _listOptions = [_taskingState,"generateLocationOptions"] call ALIVE_fnc_hashGet;
                    _listValues = [_taskingState,"generateLocationValues"] call ALIVE_fnc_hashGet;
                    _selectedOption = _listOptions select _selectedIndex;
                    _selectedValue = _listValues select _selectedIndex;

                    [_taskingState,"generateLocationListSelectedIndex",_selectedIndex] call ALIVE_fnc_hashSet;
                    [_taskingState,"generateLocationListSelectedValue",_selectedValue] call ALIVE_fnc_hashSet;

                    [_logic,"taskingState",_taskingState] call MAINCLASS;

                    //_taskingState call ALIVE_fnc_inspectHash;

                };

                case "TASK_GENERATE_FACTION_LIST_SELECT": {

                    private ["_taskingState","_selectedList","_selectedIndex","_listOptions","_listValues","_selectedOption","_selectedValue"];

                    _taskingState = [_logic,"taskingState"] call MAINCLASS;

                    _selectedList = _args select 0 select 0;
                    _selectedIndex = _args select 0 select 1;
                    _listOptions = [_taskingState,"generateFactionOptions"] call ALIVE_fnc_hashGet;
                    _listValues = [_taskingState,"generateFactionValues"] call ALIVE_fnc_hashGet;
                    _selectedOption = _listOptions select _selectedIndex;
                    _selectedValue = _listValues select _selectedIndex;

                    [_taskingState,"generateFactionListSelectedIndex",_selectedIndex] call ALIVE_fnc_hashSet;
                    [_taskingState,"generateFactionListSelectedValue",_selectedValue] call ALIVE_fnc_hashSet;

                    [_logic,"taskingState",_taskingState] call MAINCLASS;

                    // _taskingState call ALIVE_fnc_inspectHash;
                };

                case "TASK_GENERATE_MAP_CLICK": {

                    private ["_button","_posX","_posY","_map","_position","_markers","_marker","_markerLabel","_selectedDeliveryValue"];

                    _button = _args select 0 select 1;
                    _posX = _args select 0 select 2;
                    _posY = _args select 0 select 3;
                    private _alt = (_args select 0) param [6, false];

                    if(_button == 0 && {!_alt}) then {

                        _markers = [_logic,"taskMarker"] call MAINCLASS;

                        if(count _markers > 0) then {
                            deleteMarkerLocal (_markers select 0);
                        };

                        _map = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddMap);

                        _position = _map ctrlMapScreenToWorld [_posX, _posY];

                        ctrlMapAnimClear _map;
                        _map ctrlMapAnimAdd [0.5, ctrlMapScale _map, _position];
                        ctrlMapAnimCommit _map;

                        _marker = createMarkerLocal [format["%1%2",MTEMPLATE,"marker"],_position];
                        _marker setMarkerAlphaLocal 1;
                        _marker setMarkerTextLocal "Area of Operation";
                        // ALiVE's destination pin when the player has its pins on, named by the map label layer
                        _marker setMarkerTypeLocal (["pinType", ["hd_Objective_noShadow", "destination"]] call ALiVE_fnc_mapPins);
                        ["adopt", [_marker, markerText _marker, 65, "ColorBlack", {}, [], "auto"]] call ALiVE_fnc_mapPins;

                        [_logic,"taskMarker",[_marker]] call MAINCLASS;
                        [_logic,"taskDestination",_position] call MAINCLASS;

                    };

                    // Alt+click picks where a rescued hostage is brought back (#274); a right button
                    // would fire on every right-drag pan. Left unset, the Rescue task uses the
                    // side's AI Commander HQ as before. It also sets where an informant or a VIP is
                    // taken, or where an aid run or a supply convoy sets off (NeisAEL and A. Ares on
                    // Discord, 23 Oct).
                    if(_button == 0 && {_alt}) then {

                        private _statusText = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddStatusText);
                        private _taskingState = [_logic,"taskingState"] call MAINCLASS;
                        if !(([_taskingState,"generateTypeListSelectedValue",""] call ALIVE_fnc_hashGet) in RETURN_POINT_TYPES) exitWith {
                            _statusText ctrlSetText localize "STR_ALIVE_C2ISTAR_UI_RETURN_ONLY_RESCUE";
                            _statusText ctrlSetTextColor [0.729,0.216,0.235,1];
                        };

                        _map = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddMap);
                        _position = _map ctrlMapScreenToWorld [_posX, _posY];

                        deleteMarkerLocal format["%1%2",MTEMPLATE,"return"];
                        _marker = createMarkerLocal [format["%1%2",MTEMPLATE,"return"],_position];
                        _marker setMarkerAlphaLocal 1;
                        // ALiVE's pickup pin when the player has its pins on, Arma's white pickup otherwise
                        private _rType = ["pinType", ["hd_pickup_noShadow", "pickup"]] call ALiVE_fnc_mapPins;
                        _marker setMarkerTypeLocal _rType;
                        _marker setMarkerColorLocal (["ColorWhite", "Default"] select (_rType != "hd_pickup_noShadow"));
                        ["adopt", [_marker, "", 65, "ColorBlack", {}, [], "auto"]] call ALiVE_fnc_mapPins;

                        ALiVE_C2ISTAR_taskReturnPoint = _position;

                        // labels the marker for the task type and says the point is set
                        [_logic,"generateTaskReturnHint"] call MAINCLASS;

                    };

                };

                case "TASK_GENERATE_MANAGE_PLAYERS_BUTTON_CLICK": {

                    [_logic,"disableGenerateTask"] call MAINCLASS;
                    [_logic,"enableGenerateTaskManagePlayers"] call MAINCLASS;

                };

                case "TASK_GENERATE_MANAGE_PLAYERS_BACK_BUTTON_CLICK": {

                    [_logic,"disableGenerateTaskManagePlayers"] call MAINCLASS;
                    [_logic,"enableGenerateTask"] call MAINCLASS;

                };

                case "TASK_GENERATE_CREATE_BUTTON_CLICK": {

                    private ["_taskingState","_side","_faction","_marker","_destination","_type","_location","_enemyFaction","_current","_apply","_selectedPlayers",
                    "_event","_taskID","_playerID","_requestID","_selectedPlayerListOptions","_selectedPlayerListValues",
                    "_newSelectedPlayerListOptions","_newSelectedPlayerListValues","_statusText","_errors","_errorMessage","_newSelectedPlayerValues","_newSelectedPlayerOptions"];

                    _taskingState = [_logic,"taskingState"] call MAINCLASS;

                    _side = [_logic,"side"] call MAINCLASS;
                    _faction = [_logic,"faction"] call MAINCLASS;
                    _marker = [_logic,"taskMarker"] call MAINCLASS;
                    _destination = [_logic,"taskDestination"] call MAINCLASS;

                    _type = [_taskingState,"generateTypeListSelectedValue"] call ALIVE_fnc_hashGet;
                    _location = [_taskingState,"generateLocationListSelectedValue"] call ALIVE_fnc_hashGet;
                    _enemyFaction = [_taskingState,"generateFactionListSelectedValue"] call ALIVE_fnc_hashGet;
                    _apply = [_taskingState,"currentTaskApplySelectedValue"] call ALIVE_fnc_hashGet;
                    _current = [_taskingState,"currentTaskCurrentSelectedValue"] call ALIVE_fnc_hashGet;

                    _playerID = getPlayerUID player;
                    _requestID = format["%1_%2",_faction,floor(time)];

                    _selectedPlayers = [];
                    _selectedPlayersValues = [_taskingState,"selectedPlayerListValues"] call ALIVE_fnc_hashGet;
                    _selectedPlayersOptions = [_taskingState,"selectedPlayerListOptions"] call ALIVE_fnc_hashGet;

                    _newSelectedPlayerValues = [];
                    _newSelectedPlayerOptions = [];

                    _newSelectedPlayerValues = _newSelectedPlayerValues + _selectedPlayersValues;
                    _newSelectedPlayerOptions = _newSelectedPlayerOptions + _selectedPlayersOptions;

                    _selectedPlayers set [0, _newSelectedPlayerValues];
                    _selectedPlayers set [1, _newSelectedPlayerOptions];

                    _statusText = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddStatusText);

                    _errors = false;

                    if(count _newSelectedPlayerOptions == 0) then {
                        _errors = true;
                        _errorMessage = "You need to select some players";
                    };

                    if(_type == "") then {
                        _errors = true;
                        _errorMessage = "You need to select a task type";
                    };

                    if(_location == "") then {
                        _errors = true;
                        _errorMessage = "You need to select a location";
                    };

                    if(_enemyFaction == "") then {
                        _errors = true;
                        _errorMessage = "You need to select a faction";
                    };

                    if(_apply == "") then {
                        _errors = true;
                        _errorMessage = "You need to select task application";
                    };

                    if(_current == "") then {
                        _errors = true;
                        _errorMessage = "You need to select if task is current";
                    };

                    if(_errors) then {

                        _statusText ctrlSetText _errorMessage;
                        _statusText ctrlSetTextColor [0.729,0.216,0.235,1];

                    }else{

                        private _eventData = [_requestID,_playerID,_side,_faction,_type,_location,_destination,_selectedPlayers,_enemyFaction,_current,_apply];

                        // A return point picked on the map rides at 13; 11 and 12 belong to the
                        // commander's targets and claim key, so they go empty (#274).
                        // Only the RETURN_POINT_TYPES get it: Destroy Vehicles, DCA and SEAD read 11 as their targets.
                        if (!isNil "ALiVE_C2ISTAR_taskReturnPoint") then {
                            if (_type in RETURN_POINT_TYPES) then {
                                _eventData append [[], [], ALiVE_C2ISTAR_taskReturnPoint];
                            };
                            ALiVE_C2ISTAR_taskReturnPoint = nil;
                            deleteMarkerLocal format["%1%2",MTEMPLATE,"return"];
                        };

                        // sent as a player's own request, so it still goes through with Automatic Player Tasks off
                        _event = ['TASK_GENERATE', _eventData, "C2ISTAR_PLAYER"] call ALIVE_fnc_event;

                        if(isServer) then {
                            [ALIVE_eventLog, "addEvent",_event] call ALIVE_fnc_eventLog;
                        }else{
                            [_event] remoteExec ["ALIVE_fnc_addEventToServer", 2];
                            //["server","ALIVE_ADD_EVENT",[[_event],"ALIVE_fnc_addEventToServer"]] call ALiVE_fnc_BUS;
                        };

                        [_logic,"disableGenerateTask"] call MAINCLASS;
                        [_logic,"enableTasking"] call MAINCLASS;

                    };

                };

                case "TASK_AUTO_GENERATE_BUTTON_CLICK": {

                    [_logic,"disableTasking"] call MAINCLASS;
                    [_logic,"enableAutoGenerateTasks"] call MAINCLASS;

                };

                case "TASK_AUTO_GENERATE_BACK_BUTTON_CLICK": {

                    [_logic,"disableAutoGenerateTasks"] call MAINCLASS;
                    [_logic,"enableTasking"] call MAINCLASS;
                };

                case "TASK_AUTO_GENERATE_FACTION_LIST_SELECT": {

                    private ["_taskingState","_selectedList","_selectedIndex","_listOptions","_listValues","_selectedOption","_selectedValue"];

                    _taskingState = [_logic,"taskingState"] call MAINCLASS;

                    _selectedList = _args select 0 select 0;
                    _selectedIndex = _args select 0 select 1;
                    _listOptions = [_taskingState,"generateFactionOptions"] call ALIVE_fnc_hashGet;
                    _listValues = [_taskingState,"generateFactionValues"] call ALIVE_fnc_hashGet;
                    _selectedOption = _listOptions select _selectedIndex;
                    _selectedValue = _listValues select _selectedIndex;

                    [_taskingState,"generateFactionListSelectedIndex",_selectedIndex] call ALIVE_fnc_hashSet;
                    [_taskingState,"generateFactionListSelectedValue",_selectedValue] call ALIVE_fnc_hashSet;

                    [_logic,"taskingState",_taskingState] call MAINCLASS;

                    // _taskingState call ALIVE_fnc_inspectHash;
                };

                case "TASK_AUTO_GENERATE_CREATE_BUTTON_CLICK": {

                    private ["_taskingState","_side","_faction","_enemyFaction","_autoGenerate",
                    "_event","_taskID","_playerID","_requestID","_statusText","_errors","_errorMessage"];

                    _taskingState = [_logic,"taskingState"] call MAINCLASS;

                    _autoGenerate = [_taskingState,"autoGenerateTasks"] call ALIVE_fnc_hashGet;

                    ["CLICK: %1 - %2", _this, _autoGenerate] call ALIVE_fnc_dump;

                    if(_autoGenerate == "Constant" || _autoGenerate == "Strategic") then {
                        [_taskingState,"autoGenerateTasks","None"] call ALIVE_fnc_hashSet;
                    };

                    if(_autoGenerate == "None") then {
                        private _ctrl = _args select 0 select 0;
                        if (ctrlIDC _ctrl == C2Tablet_CTRL_TaskAutoGenerateStrategicCreateButton) then {
                            [_taskingState,"autoGenerateTasks","Strategic"] call ALIVE_fnc_hashSet;
                        } else {
                            [_taskingState,"autoGenerateTasks","Constant"] call ALIVE_fnc_hashSet;
                        };
                    };

                    ["CLICK: %1 - %2", _this, _autoGenerate] call ALIVE_fnc_dump;

                    _autoGenerate = [_taskingState,"autoGenerateTasks"] call ALIVE_fnc_hashGet;

                    _side = [_logic,"side"] call MAINCLASS;
                    _faction = [_logic,"faction"] call MAINCLASS;

                    _enemyFaction = [_taskingState,"generateFactionListSelectedValue"] call ALIVE_fnc_hashGet;

                    _playerID = getPlayerUID player;
                    _requestID = format["%1_%2",_faction,floor(time)];

                    _statusText = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddStatusText);

                    _errors = false;

                    if(_enemyFaction == "") then {
                        _errors = true;
                        _errorMessage = "You need to select a faction";
                    };

                    if(_errors) then {

                        _statusText ctrlSetText _errorMessage;
                        _statusText ctrlSetTextColor [0.729,0.216,0.235,1];

                    }else{

                        _event = ['TASKS_AUTO_GENERATE', [_requestID,_playerID,_side,_faction,_enemyFaction,_autoGenerate], "C2ISTAR"] call ALIVE_fnc_event;

                        [_taskingState,"autoGenerateTasksFactionValue",_enemyFaction] call ALIVE_fnc_hashSet;

                        if(isServer) then {
                            [ALIVE_eventLog, "addEvent",_event] call ALIVE_fnc_eventLog;
                        }else{
                            [_event] remoteExec ["ALIVE_fnc_addEventToServer", 2];
                            //["server","ALIVE_ADD_EVENT",[[_event],"ALIVE_fnc_addEventToServer"]] call ALiVE_fnc_BUS;
                        };

                        [_logic,"disableAutoGenerateTasks"] call MAINCLASS;
                        [_logic,"enableTasking"] call MAINCLASS;

                        // With Automatic Player Tasks off the choice is kept and starts once they're
                        // on again. Said here, or the button looks as if it did nothing.
                        if (_autoGenerate != "None" && {!(missionNamespace getVariable ["ALiVE_c2istar_autoPlayerTasks", true])}) then {
                            [localize "STR_ALIVE_C2ISTAR", "Automatic player tasks are switched off for this mission, so none will arrive until they're turned back on, on the C2ISTAR module or from the commander menu. Your choice is kept until then."] call ALIVE_fnc_sendHint;
                        };

                    };

                };

            };

        };
    };

    case "loadInitialData": {

        private ["_side","_playerID","_event"];

        _side = [_logic,"side"] call MAINCLASS;
        _playerID = getPlayerUID player;

        ["C2 LOAD INIT DATA FOR SIDE: %1 PLAYER: %2",_side,_playerID] call ALIVE_fnc_dump;

        _event = ['TASKS_UPDATE', ["",_playerID,_side], "C2ISTAR"] call ALIVE_fnc_event;

        if(isServer) then {
            [ALIVE_eventLog, "addEvent",_event] call ALIVE_fnc_eventLog;
        }else{
            //["server","ALIVE_ADD_EVENT",[[_event],"ALIVE_fnc_addEventToServer"]] call ALiVE_fnc_BUS;
            [_event] remoteExec ["ALIVE_fnc_addEventToServer", 2];
        };
    };

    case "updateCurrentTaskList": {

        private["_taskState","_autoGenerateState","_taskingState","_task","_newTask","_newPlayers","_newPlayerIDs","_newPlayerNames","_players",
        "_playerIDs","_playerNames","_title","_listOptions","_listValues","_parentListOptions","_parentListValues","_taskCurrentList",
        "_parent","_current","_currentText"];

        disableSerialization;

        _taskState = _args select 0;
        _autoGenerateState = _args select 1;

        _taskingState = [_logic,"taskingState"] call MAINCLASS;

        [_taskingState,"autoGenerateTasks",_autoGenerateState select 0] call ALIVE_fnc_hashSet;
        [_taskingState,"autoGenerateTasksFactionValue",_autoGenerateState select 1] call ALIVE_fnc_hashSet;

        _listOptions = [];
        _listValues = [];
        _parentListOptions = ["None"];
        _parentListValues = ["None"];

        {
            /*
            _taskID = _task select 0;
            _requestPlayerID = _task select 1;
            _side = _task select 2;
            _position = _task select 3;
            _faction = _task select 4;
            _title = _task select 5;
            _description = _task select 6;
            _players = _task select 7;
            _state = _task select 8;
            _applyType = _task select 9;
            _current = _task select 10;
            _parent = _task select 11;
            _source = _task select 12;
            _allowMapEditing = _task select 13;
            */

            _task = _x;
            _newTask = [];

            _newTask set [0,_task select 0];
            _newTask set [1,_task select 1];
            _newTask set [2,_task select 2];
            _newTask set [3,_task select 3];
            _newTask set [4,_task select 4];
            _newTask set [5,_task select 5];
            _newTask set [6,_task select 6];

            _newPlayers = [];
            _newPlayerIDs = [];
            _newPlayerNames = [];

            _players = _task select 7;
            _playerIDs = _players select 0;
            _playerNames = _players select 1;

            {
                _newPlayerIDs pushback _x;
            } forEach _playerIDs;

            {
                _newPlayerNames pushback _x;
            } forEach _playerNames;

            _newPlayers set [0,_newPlayerIDs];
            _newPlayers set [1,_newPlayerNames];

            _newTask set [7,_newPlayers];
            _newTask set [8,_task select 8];
            _newTask set [9,_task select 9];
            _newTask set [10,_task select 10];
            _newTask set [11,_task select 11];
            _newTask set [12,_task select 12];
            _newTask set [13,_task select 13];

            if(count _task > 14) then {
                _newTask set [14,_task select 14];
                _newTask set [15,_task select 15];
            };

            _parent = _newTask select 11;
            _current = _newTask select 10;

            if(_current == "Y") then {
                _currentText = "- Active";
            }else{
                _currentText = "";
            };

            if(_parent == "NONE") then {
                _title = format["%1 - %2 %3",_newTask select 5,_newTask select 8,_currentText];
            }else{
                _title = format["-- %1 - %2 %3",_newTask select 5,_newTask select 8,_currentText];
            };

            _listOptions pushback _title;
            _listValues pushback _newTask;

            _parentListOptions pushback _title;
            _parentListValues pushback (_newTask select 0);

        } foreach _taskState;

        [_taskingState,"currentTaskListOptions",_listOptions] call ALIVE_fnc_hashSet;
        [_taskingState,"currentTaskListValues",_listValues] call ALIVE_fnc_hashSet;

        [_taskingState,"currentTaskParentOptions",_parentListOptions] call ALIVE_fnc_hashSet;
        [_taskingState,"currentTaskParentValues",_parentListValues] call ALIVE_fnc_hashSet;

        _taskCurrentList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskCurrentList);

        lbClear _taskCurrentList;

        {
            _taskCurrentList lbAdd format["%1", _x];
        } forEach _listOptions;

        _taskCurrentList ctrlSetEventHandler ["LBSelChanged", "['TASK_CURRENT_TASK_LIST_SELECT',[_this]] call ALIVE_fnc_C2TabletOnAction"];
    };

    case "disableAll": {

        [_logic,"disableTasking"] call MAINCLASS;
        [_logic,"disableAddTask"] call MAINCLASS;
        [_logic,"disableEditTask"] call MAINCLASS;
        [_logic,"disableAddTaskManagePlayers"] call MAINCLASS;
        [_logic,"disableEditTaskManagePlayers"] call MAINCLASS;
        [_logic,"disableGenerateTask"] call MAINCLASS;
        [_logic,"disableGenerateTaskManagePlayers"] call MAINCLASS;
        [_logic,"disableAutoGenerateTasks"] call MAINCLASS;
    };

    case "enableTasking": {

        private ["_taskingState","_autoGenerate","_title","_backButton","_abortButton","_addTaskButton","_generateTaskButton","_autoGenerateTaskButton"];

        _taskingState = [_logic,"taskingState"] call MAINCLASS;

        _autoGenerate = [_taskingState,"autoGenerateTasks"] call ALIVE_fnc_hashGet;

        //_taskingState call ALIVE_fnc_inspectHash;

        _title = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_Title);
        _title ctrlShow true;

        _title ctrlSetText localize "STR_ALIVE_C2ISTAR_UI_CURRENT_TASKS";

        _backButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_SubMenuBack);
        // the first page: Back goes back to the C2ISTAR menu, for another tablet (#1089)
        _backButton ctrlShow true;
        _backButton ctrlSetText localize "STR_ALIVE_C2ISTAR_UI_BACK";
        _backButton ctrlSetEventHandler ["MouseButtonClick", "if (isNil 'ALiVE_c2istar_fnc_backToMenu') then { closeDialog 0 } else { [] call ALiVE_c2istar_fnc_backToMenu }"];

        _abortButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_SubMenuAbort);
        _abortButton ctrlShow true;

        _addTaskButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectedPlayersAddTaskButton);
        _addTaskButton ctrlShow true;

        _addTaskButton ctrlSetEventHandler ["MouseButtonClick", "['TASK_ADD_BUTTON_CLICK',[_this]] call ALIVE_fnc_C2TabletOnAction"];

        _generateTaskButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskGenerateButton);
        _generateTaskButton ctrlShow true;

        _generateTaskButton ctrlSetEventHandler ["MouseButtonClick", "['TASK_GENERATE_BUTTON_CLICK',[_this]] call ALIVE_fnc_C2TabletOnAction"];

        _autoGenerateTaskButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAutoGenerateButton);
        _autoGenerateTaskButton ctrlShow true;

        if(_autoGenerate == "Constant" || _autoGenerate == "Strategic") then {
            _autoGenerateTaskButton ctrlSetText localize "STR_ALIVE_C2ISTAR_UI_AUTO_DISABLE";
        } else {
            _autoGenerateTaskButton ctrlSetText localize "STR_ALIVE_C2ISTAR_UI_AUTO_ENABLE";
        };

        _autoGenerateTaskButton ctrlSetEventHandler ["MouseButtonClick", "['TASK_AUTO_GENERATE_BUTTON_CLICK',[_this]] call ALIVE_fnc_C2TabletOnAction"];

        private ["_taskCurrentList","_currentTaskListOptions"];

        _taskCurrentList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskCurrentList);
        _taskCurrentList ctrlShow true;

        private ["_taskCurrentEditButton","_taskCurrentDeleteButton"];

        _taskCurrentEditButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskCurrentListEditButton);
        _taskCurrentEditButton ctrlShow false;

        _taskCurrentDeleteButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskCurrentListDeleteButton);
        _taskCurrentDeleteButton ctrlShow false;
        (C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskCurrentListDeclineButton)) ctrlShow false;
    };

    case "disableTasking": {

        private ["_title","_backButton","_abortButton","_playerList","_addTaskButton","_generateTaskButton","_autoGenerateTaskButton"];

        _title = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_Title);
        _title ctrlShow false;

        _backButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_SubMenuBack);
        _backButton ctrlShow false;

        _abortButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_SubMenuAbort);
        _abortButton ctrlShow false;

        _addTaskButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectedPlayersAddTaskButton);
        _addTaskButton ctrlShow false;

        _generateTaskButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskGenerateButton);
        _generateTaskButton ctrlShow false;

        _autoGenerateTaskButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAutoGenerateButton);
        _autoGenerateTaskButton ctrlShow false;

        private ["_taskCurrentList"];

        _taskCurrentList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskCurrentList);
        _taskCurrentList ctrlShow false;

        private ["_taskCurrentEditButton","_taskCurrentDeleteButton"];

        _taskCurrentEditButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskCurrentListEditButton);
        _taskCurrentEditButton ctrlShow false;

        _taskCurrentDeleteButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskCurrentListDeleteButton);
        _taskCurrentDeleteButton ctrlShow false;
        (C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskCurrentListDeclineButton)) ctrlShow false;
    };

    case "enableAutoGenerateTasks": {

        private ["_taskingState","_autoGenerate","_autoGenerateFaction"];

        _taskingState = [_logic,"taskingState"] call MAINCLASS;

        _autoGenerate = [_taskingState,"autoGenerateTasks"] call ALIVE_fnc_hashGet;
        _autoGenerateFaction = [_taskingState,"autoGenerateTasksFactionValue"] call ALIVE_fnc_hashGet;

        //_taskingState call ALIVE_fnc_inspectHash;

        private ["_title","_backButton","_abortButton"];

        _title = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_Title);
        _title ctrlShow true;

        _title ctrlSetText localize "STR_ALIVE_C2ISTAR_UI_AUTO_SETUP";

        _backButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_SubMenuBack);
        _backButton ctrlShow true;
        _backButton ctrlSetEventHandler ["MouseButtonClick", "['TASK_AUTO_GENERATE_BACK_BUTTON_CLICK',[_this]] call ALIVE_fnc_C2TabletOnAction"];

        _abortButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_SubMenuAbort);
        _abortButton ctrlShow true;

        private ["_factionTitle","_factionList","_factionIndex","_factionListOptions","_factionListValues"];

        _factionTitle = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAutoGenerateFactionTitle);
        _factionTitle ctrlShow true;

        _factionList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAutoGenerateFactionEdit);
        _factionList ctrlShow true;

        _factionListOptions = [_taskingState,"generateFactionOptions"] call ALIVE_fnc_hashGet;
        _factionListValues = [_taskingState,"generateFactionValues"] call ALIVE_fnc_hashGet;

        lbClear _factionList;

        {
            _factionList lbAdd format["%1", _x];
        } forEach _factionListOptions;

        _factionIndex = _factionListValues find _autoGenerateFaction;
        _factionList lbSetCurSel _factionIndex;

        [_taskingState,"generateFactionSelectedIndex",_factionIndex] call ALIVE_fnc_hashSet;
        [_taskingState,"generateFactionSelectedValue",_autoGenerateFaction] call ALIVE_fnc_hashSet;

        _factionList ctrlSetEventHandler ["LBSelChanged", "['TASK_AUTO_GENERATE_FACTION_LIST_SELECT',[_this]] call ALIVE_fnc_C2TabletOnAction"];

        private ["_statusText"];

        _statusText = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddStatusText);
        _statusText ctrlShow true;

        _statusText ctrlSetText "";

        if (_autoGenerate == "Constant" || _autoGenerate == "None") then {
            // enable the disable constant tasks button
            private _createButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAutoGenerateCreateButton);

            if(_autoGenerate == "Constant") then {
                _createButton ctrlSetText localize "STR_ALIVE_C2ISTAR_UI_TACTICAL_DISABLE";
                _statusText ctrlSetText localize "STR_ALIVE_C2ISTAR_UI_AUTO_ON";
                _statusText ctrlSetTextColor [0.384,0.439,0.341,1];

            }else{
                _createButton ctrlSetText localize "STR_ALIVE_C2ISTAR_UI_TACTICAL_ENABLE";
                _statusText ctrlSetText localize "STR_ALIVE_C2ISTAR_UI_AUTO_OFF";
                _statusText ctrlSetTextColor [0.729,0.216,0.235,1];
            };
            _createButton ctrlShow true;
            _createButton ctrlSetEventHandler ["MouseButtonClick", "['TASK_AUTO_GENERATE_CREATE_BUTTON_CLICK',[_this]] call ALIVE_fnc_C2TabletOnAction"];
        };


        if (_autoGenerate == "Strategic" || _autoGenerate == "None") then {
            // enable the disable constant tasks button
            private _createButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAutoGenerateStrategicCreateButton);

            if(_autoGenerate == "Strategic") then {
                _createButton ctrlSetText localize "STR_ALIVE_C2ISTAR_UI_STRATEGIC_DISABLE";
                _statusText ctrlSetText localize "STR_ALIVE_C2ISTAR_UI_AUTO_ON";
                _statusText ctrlSetTextColor [0.384,0.439,0.341,1];

            }else{
                _createButton ctrlSetText localize "STR_ALIVE_C2ISTAR_UI_STRATEGIC_ENABLE";
                _statusText ctrlSetText localize "STR_ALIVE_C2ISTAR_UI_AUTO_OFF";
                _statusText ctrlSetTextColor [0.729,0.216,0.235,1];
            };
            _createButton ctrlShow true;
            _createButton ctrlSetEventHandler ["MouseButtonClick", "['TASK_AUTO_GENERATE_CREATE_BUTTON_CLICK',[_this]] call ALIVE_fnc_C2TabletOnAction"];
        };

    };

    case "disableAutoGenerateTasks": {

        private ["_taskingState"];

        _taskingState = [_logic,"taskingState"] call MAINCLASS;

        //_taskingState call ALIVE_fnc_inspectHash;

        private ["_title","_backButton","_abortButton"];

        _title = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_Title);
        _title ctrlShow false;

        _backButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_SubMenuBack);
        _backButton ctrlShow false;

        _abortButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_SubMenuAbort);
        _abortButton ctrlShow false;

        private ["_factionTitle","_factionList"];

        _factionTitle = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAutoGenerateFactionTitle);
        _factionTitle ctrlShow false;

        _factionList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAutoGenerateFactionEdit);
        _factionList ctrlShow false;

        private ["_createButton"];

        _createButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAutoGenerateCreateButton);
        _createButton ctrlShow false;

        _createButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAutoGenerateStrategicCreateButton);
        _createButton ctrlShow false;

        private ["_statusText"];

        _statusText = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddStatusText);
        _statusText ctrlShow false;
    };

    case "enableGenerateTask": {

        private ["_taskingState"];

        _taskingState = [_logic,"taskingState"] call MAINCLASS;

        //_taskingState call ALIVE_fnc_inspectHash;

        private ["_title","_backButton","_abortButton"];

        _title = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_Title);
        _title ctrlShow true;

        _title ctrlSetText localize "STR_ALIVE_C2ISTAR_UI_GENERATE_TASK";

        _backButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_SubMenuBack);
        _backButton ctrlShow true;
        _backButton ctrlSetEventHandler ["MouseButtonClick", "['TASK_GENERATE_BACK_BUTTON_CLICK',[_this]] call ALIVE_fnc_C2TabletOnAction"];

        _abortButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_SubMenuAbort);
        _abortButton ctrlShow true;

        private ["_typeTitle","_typeList","_typeListOptions"];

        _typeTitle = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskGenerateTypeTitle);
        _typeTitle ctrlShow true;

        _typeList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskGenerateTypeEdit);
        _typeList ctrlShow true;

        _typeListOptions = [_taskingState,"generateTypeOptions"] call ALIVE_fnc_hashGet;

        lbClear _typeList;

        {
            _typeList lbAdd format["%1", _x];
        } forEach _typeListOptions;

        _typeList ctrlSetEventHandler ["LBSelChanged", "['TASK_GENERATE_TYPE_LIST_SELECT',[_this]] call ALIVE_fnc_C2TabletOnAction"];

        private ["_locationTitle","_locationList","_locationListOptions"];

        _locationTitle = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskGenerateLocationTitle);
        _locationTitle ctrlShow true;

        _locationList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskGenerateLocationEdit);
        _locationList ctrlShow true;

        _locationListOptions = [_taskingState,"generateLocationOptions"] call ALIVE_fnc_hashGet;

        lbClear _locationList;

        {
            _locationList lbAdd format["%1", _x];
        } forEach _locationListOptions;

        _locationList ctrlSetEventHandler ["LBSelChanged", "['TASK_GENERATE_LOCATION_LIST_SELECT',[_this]] call ALIVE_fnc_C2TabletOnAction"];

        private ["_factionTitle","_factionList","_factionListOptions"];

        _factionTitle = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskGenerateFactionTitle);
        _factionTitle ctrlShow true;

        _factionList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskGenerateFactionEdit);
        _factionList ctrlShow true;

        _factionListOptions = [_taskingState,"generateFactionOptions"] call ALIVE_fnc_hashGet;

        lbClear _factionList;

        {
            _factionList lbAdd format["%1", _x];
        } forEach _factionListOptions;

        _factionList ctrlSetEventHandler ["LBSelChanged", "['TASK_GENERATE_FACTION_LIST_SELECT',[_this]] call ALIVE_fnc_C2TabletOnAction"];

        private ["_applyTitle","_applyList","_applyListOptions"];

        _applyTitle = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskGenerateApplyTitle);
        _applyTitle ctrlShow true;

        _applyList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskGenerateApplyEdit);
        _applyList ctrlShow true;

        _applyListOptions = [_taskingState,"currentTaskApplyOptions"] call ALIVE_fnc_hashGet;

        lbClear _applyList;

        {
            _applyList lbAdd format["%1", _x];
        } forEach _applyListOptions;

        _applyList ctrlSetEventHandler ["LBSelChanged", "['TASK_ADD_APPLY_LIST_SELECT',[_this]] call ALIVE_fnc_C2TabletOnAction"];

        private ["_currentTitle","_currentList","_currentIndex","_currentListOptions"];

        _currentTitle = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskGenerateCurrentTitle);
        _currentTitle ctrlShow true;

        _currentList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskGenerateCurrentEdit);
        _currentList ctrlShow true;

        _currentListOptions = [_taskingState,"currentTaskCurrentOptions"] call ALIVE_fnc_hashGet;

        lbClear _currentList;

        {
            _currentList lbAdd format["%1", _x];
        } forEach _currentListOptions;

        _currentList ctrlSetEventHandler ["LBSelChanged", "['TASK_ADD_CURRENT_LIST_SELECT',[_this]] call ALIVE_fnc_C2TabletOnAction"];

        private ["_map"];

        _map = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddMap);
        _map ctrlShow true;
        _map ctrlSetEventHandler ["MouseButtonDown", "['TASK_GENERATE_MAP_CLICK',[_this]] call ALIVE_fnc_C2TabletOnAction"];
        uinamespace setVariable ["C2Tablet_taskingMapClickHandler", "['TASK_GENERATE_MAP_CLICK',[_this]] call ALIVE_fnc_C2TabletOnAction"]; // #698 remember the live click handler so the terrain toggle restores it after the swap

        private ["_createButton"];

        _createButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskGenerateCreateButton);
        _createButton ctrlShow true;
        _createButton ctrlSetEventHandler ["MouseButtonClick", "['TASK_GENERATE_CREATE_BUTTON_CLICK',[_this]] call ALIVE_fnc_C2TabletOnAction"];

        private ["_managePlayersButton"];

        _managePlayersButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskEditManagePlayersButton);
        _managePlayersButton ctrlShow true;
        _managePlayersButton ctrlSetEventHandler ["MouseButtonClick", "['TASK_GENERATE_MANAGE_PLAYERS_BUTTON_CLICK',[_this]] call ALIVE_fnc_C2TabletOnAction"];

        private ["_statusText"];

        _statusText = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddStatusText);
        _statusText ctrlShow true;

        _statusText ctrlSetText "";
        [_logic,"generateTaskReturnHint"] call MAINCLASS;
    };

    case "generateTaskReturnHint": {

        // With Rescue or a hand-over task picked, the status line says how to set where it ends
        // (#274); with another type it clears its own hint and leaves anything else.
        private _statusText = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddStatusText);
        private _taskingState = [_logic,"taskingState"] call MAINCLASS;
        private _hints = [localize "STR_ALIVE_C2ISTAR_UI_RETURN_HINT", localize "STR_ALIVE_C2ISTAR_UI_RETURN_SET"];
        private _type = [_taskingState,"generateTypeListSelectedValue",""] call ALIVE_fnc_hashGet;

        // The map point's label follows the task type, set here for an Alt+click and for a change of type:
        // for an aid run or a supply convoy the point is where it sets off
        private _returnMarker = format["%1%2",MTEMPLATE,"return"];
        if (markerType _returnMarker != "") then {
            private _rText = ["Return point", "Pickup point"] select (_type in ["AidDelivery","SupplyConvoy"]);
            _returnMarker setMarkerTextLocal _rText;
            // the map label layer writes the name when it draws this pin (ALiVE_fnc_mapPins)
            ["text", [_returnMarker, _rText]] call ALiVE_fnc_mapPins;
        };

        if (_type in RETURN_POINT_TYPES) then {
            _statusText ctrlSetText (_hints select (!isNil "ALiVE_C2ISTAR_taskReturnPoint"));
            _statusText ctrlSetTextColor [1,1,1,1];
        } else {
            if (ctrlText _statusText in _hints) then { _statusText ctrlSetText "" };
        };
    };

    case "disableGenerateTask": {

        private ["_taskingState"];

        _taskingState = [_logic,"taskingState"] call MAINCLASS;

        //_taskingState call ALIVE_fnc_inspectHash;

        private ["_title","_backButton","_abortButton"];

        _title = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_Title);
        _title ctrlShow false;

        _backButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_SubMenuBack);
        _backButton ctrlShow false;

        _abortButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_SubMenuAbort);
        _abortButton ctrlShow false;

        private ["_typeTitle","_typeList"];

        _typeTitle = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskGenerateTypeTitle);
        _typeTitle ctrlShow false;

        _typeList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskGenerateTypeEdit);
        _typeList ctrlShow false;

        private ["_locationTitle","_locationList"];

        _locationTitle = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskGenerateLocationTitle);
        _locationTitle ctrlShow false;

        _locationList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskGenerateLocationEdit);
        _locationList ctrlShow false;

        private ["_factionTitle","_factionList"];

        _factionTitle = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskGenerateFactionTitle);
        _factionTitle ctrlShow false;

        _factionList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskGenerateFactionEdit);
        _factionList ctrlShow false;

        private ["_applyTitle","_applyList"];

        _applyTitle = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskGenerateApplyTitle);
        _applyTitle ctrlShow false;

        _applyList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskGenerateApplyEdit);
        _applyList ctrlShow false;

        private ["_currentTitle","_currentList"];

        _currentTitle = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskGenerateCurrentTitle);
        _currentTitle ctrlShow false;

        _currentList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskGenerateCurrentEdit);
        _currentList ctrlShow false;

        private ["_createButton"];

        _createButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskGenerateCreateButton);
        _createButton ctrlShow false;

        private ["_managePlayersButton"];

        _managePlayersButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskEditManagePlayersButton);
        _managePlayersButton ctrlShow false;

        private ["_statusText"];

        _statusText = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddStatusText);
        _statusText ctrlShow false;

        private ["_map"];

        _map = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddMap);
        _map ctrlShow false;
    };

    case "enableGenerateTaskManagePlayers": {

        private ["_taskingState","_side"];

        _taskingState = [_logic,"taskingState"] call MAINCLASS;
        _side = [_logic,"side"] call MAINCLASS;

        //_taskingState call ALIVE_fnc_inspectHash;

        private ["_title","_backButton","_abortButton"];

        _title = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_Title);
        _title ctrlShow true;

        _title ctrlSetText localize "STR_ALIVE_C2ISTAR_UI_ASSIGN_TITLE";

        _backButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_SubMenuBack);
        _backButton ctrlShow true;
        _backButton ctrlSetEventHandler ["MouseButtonClick", "['TASK_GENERATE_MANAGE_PLAYERS_BACK_BUTTON_CLICK',[_this]] call ALIVE_fnc_C2TabletOnAction"];

        _abortButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_SubMenuAbort);
        _abortButton ctrlShow true;

        private ["_playerList","_playerListOptions","_playerDataSource"];

        _playerList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskPlayerList);
        _playerList ctrlShow true;

        _playerDataSource = [_side] call ALiVE_fnc_getPlayersDataSource;
        [_taskingState,"playerListOptions",_playerDataSource select 0] call ALIVE_fnc_hashSet;
        [_taskingState,"playerListValues",_playerDataSource select 1] call ALIVE_fnc_hashSet;

        [_logic,"taskingState",_taskingState] call MAINCLASS;

        _playerListOptions = [_taskingState,"playerListOptions"] call ALIVE_fnc_hashGet;

        lbClear _playerList;

        {
            _playerList lbAdd format["%1", _x];
        } forEach _playerListOptions;

        _playerList ctrlSetEventHandler ["LBSelChanged", "['TASK_PLAYER_LIST_SELECT',[_this]] call ALIVE_fnc_C2TabletOnAction"];

        private ["_selectedPlayerTitle","_selectedPlayerList","_selectedPlayerListOptions"];

        _selectedPlayerTitle = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectedPlayerTitle);
        _selectedPlayerTitle ctrlShow true;

        _selectedPlayerList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectedPlayerList);
        _selectedPlayerList ctrlShow true;

        _selectedPlayerListOptions = [_taskingState,"selectedPlayerListOptions"] call ALIVE_fnc_hashGet;

        lbClear _selectedPlayerList;

        {
            _selectedPlayerList lbAdd format["%1", _x];
        } forEach _selectedPlayerListOptions;

        _selectedPlayerList ctrlSetEventHandler ["LBSelChanged", "['TASK_SELECTED_PLAYER_LIST_SELECT',[_this]] call ALIVE_fnc_C2TabletOnAction"];

        private ["_selectedPlayersAddTaskButton","_selectedPlayersClearButton"];

        if(count _selectedPlayerListOptions > 0) then {

            _selectedPlayersClearButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectedPlayersClearButton);
            _selectedPlayersClearButton ctrlShow true;

            _selectedPlayersClearButton ctrlSetEventHandler ["MouseButtonClick", "['TASK_SELECTED_PLAYER_LIST_CLEAR_BUTTON_CLICK',[_this]] call ALIVE_fnc_C2TabletOnAction"];

        };
    };

    case "disableGenerateTaskManagePlayers": {

        private ["_title","_backButton","_abortButton"];

        _title = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_Title);
        _title ctrlShow false;

        _backButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_SubMenuBack);
        _backButton ctrlShow false;

        _abortButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_SubMenuAbort);
        _abortButton ctrlShow false;

        private ["_playerList"];

        _playerList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskPlayerList);
        _playerList ctrlShow false;

        private ["_selectedPlayerTitle","_selectedPlayerList"];

        _selectedPlayerTitle = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectedPlayerTitle);
        _selectedPlayerTitle ctrlShow false;

        _selectedPlayerList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectedPlayerList);
        _selectedPlayerList ctrlShow false;

        private ["_selectGroupButton","_selectedPlayerListDeleteButton","_selectedPlayersAddTaskButton","_selectedPlayersClearButton"];

        _selectGroupButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectGroupButton);
        _selectGroupButton ctrlShow false;

        _selectedPlayerListDeleteButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectedPlayerListDeleteButton);
        _selectedPlayerListDeleteButton ctrlShow false;

        _selectedPlayersAddTaskButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectedPlayersAddTaskButton);
        _selectedPlayersAddTaskButton ctrlShow false;

        _selectedPlayersClearButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectedPlayersClearButton);
        _selectedPlayersClearButton ctrlShow false;
    };

    case "enableAddTask": {

        private ["_taskingState"];

        _taskingState = [_logic,"taskingState"] call MAINCLASS;

        //_taskingState call ALIVE_fnc_inspectHash;

        private ["_title","_backButton","_abortButton"];

        _title = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_Title);
        _title ctrlShow true;

        _title ctrlSetText localize "STR_ALIVE_C2ISTAR_UI_ADD_TASK";

        _backButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_SubMenuBack);
        _backButton ctrlShow true;
        _backButton ctrlSetEventHandler ["MouseButtonClick", "['TASK_ADD_BACK_BUTTON_CLICK',[_this]] call ALIVE_fnc_C2TabletOnAction"];

        _abortButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_SubMenuAbort);
        _abortButton ctrlShow true;

        private ["_editTitle","_titleEdit","_editDescription","_descriptionEdit","_map","_createButton","_stateTitle",
        "_stateList","_stateListOptions","_managePlayersButton","_applyTitle","_applyList","_applyListOptions","_statusText"];

        _editTitle = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddTitleEditTitle);
        _editTitle ctrlShow true;

        _titleEdit = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddTitleEdit);
        _titleEdit ctrlShow true;

        _editDescription = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddDescriptionEditTitle);
        _editDescription ctrlShow true;

        _descriptionEdit = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddDescriptionEdit);
        _descriptionEdit ctrlShow true;

        _stateTitle = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddStateEditTitle);
        _stateTitle ctrlShow true;

        _stateList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddStateEdit);
        _stateList ctrlShow true;

        _stateListOptions = [_taskingState,"currentTaskStateOptions"] call ALIVE_fnc_hashGet;

        lbClear _stateList;

        {
            _stateList lbAdd format["%1", _x];
        } forEach _stateListOptions;

        _stateList ctrlSetEventHandler ["LBSelChanged", "['TASK_ADD_STATE_LIST_SELECT',[_this]] call ALIVE_fnc_C2TabletOnAction"];

        _applyTitle = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddApplyTitle);
        _applyTitle ctrlShow true;

        _applyList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddApplyEdit);
        _applyList ctrlShow true;

        _applyListOptions = [_taskingState,"currentTaskApplyOptions"] call ALIVE_fnc_hashGet;

        lbClear _applyList;

        {
            _applyList lbAdd format["%1", _x];
        } forEach _applyListOptions;

        _applyList ctrlSetEventHandler ["LBSelChanged", "['TASK_ADD_APPLY_LIST_SELECT',[_this]] call ALIVE_fnc_C2TabletOnAction"];

        private ["_currentTitle","_currentList","_currentIndex","_currentListOptions"];

        _currentTitle = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddCurrentTitle);
        _currentTitle ctrlShow true;

        _currentList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddCurrentEdit);
        _currentList ctrlShow true;

        _currentListOptions = [_taskingState,"currentTaskCurrentOptions"] call ALIVE_fnc_hashGet;

        lbClear _currentList;

        {
            _currentList lbAdd format["%1", _x];
        } forEach _currentListOptions;

        _currentList ctrlSetEventHandler ["LBSelChanged", "['TASK_ADD_CURRENT_LIST_SELECT',[_this]] call ALIVE_fnc_C2TabletOnAction"];

        private ["_parentTitle","_parentList","_parentListOptions"];

        _parentTitle = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddParentTitle);
        _parentTitle ctrlShow true;

        _parentList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddParentEdit);
        _parentList ctrlShow true;

        _parentListOptions = [_taskingState,"currentTaskParentOptions"] call ALIVE_fnc_hashGet;

        lbClear _parentList;

        {
            _parentList lbAdd format["%1", _x];
        } forEach _parentListOptions;

        _parentList ctrlSetEventHandler ["LBSelChanged", "['TASK_ADD_PARENT_LIST_SELECT',[_this]] call ALIVE_fnc_C2TabletOnAction"];

        _map = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddMap);
        _map ctrlShow true;
        _map ctrlSetEventHandler ["MouseButtonDown", "['TASK_ADD_MAP_CLICK',[_this]] call ALIVE_fnc_C2TabletOnAction"];
        uinamespace setVariable ["C2Tablet_taskingMapClickHandler", "['TASK_ADD_MAP_CLICK',[_this]] call ALIVE_fnc_C2TabletOnAction"]; // #698 remember the live click handler so the terrain toggle restores it after the swap

        _statusText = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddStatusText);
        _statusText ctrlShow true;

        _statusText ctrlSetText "";

        _managePlayersButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskEditManagePlayersButton);
        _managePlayersButton ctrlShow true;
        _managePlayersButton ctrlSetEventHandler ["MouseButtonClick", "['TASK_ADD_MANAGE_PLAYERS_BUTTON_CLICK',[_this]] call ALIVE_fnc_C2TabletOnAction"];

        _createButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddCreateButton);
        _createButton ctrlShow true;
        _createButton ctrlSetEventHandler ["MouseButtonClick", "['TASK_ADD_CREATE_BUTTON_CLICK',[_this]] call ALIVE_fnc_C2TabletOnAction"];
    };

    case "disableAddTask": {

        private ["_taskingState"];

        _taskingState = [_logic,"taskingState"] call MAINCLASS;

        //_taskingState call ALIVE_fnc_inspectHash;

        private ["_title","_backButton","_abortButton"];

        _title = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_Title);
        _title ctrlShow false;

        _backButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_SubMenuBack);
        _backButton ctrlShow false;

        _abortButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_SubMenuAbort);
        _abortButton ctrlShow false;

        private ["_editTitle","_titleEdit","_editDescription","_descriptionEdit","_map","_createButton","_stateTitle",
        "_stateList","_managePlayersButton","_applyTitle","_applyList","_currentTitle","_currentList","_statusText","_parentTitle","_parentList"];

        _editTitle = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddTitleEditTitle);
        _editTitle ctrlShow false;

        _titleEdit = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddTitleEdit);
        _titleEdit ctrlShow false;

        _editDescription = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddDescriptionEditTitle);
        _editDescription ctrlShow false;

        _descriptionEdit = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddDescriptionEdit);
        _descriptionEdit ctrlShow false;

        _stateTitle = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddStateEditTitle);
        _stateTitle ctrlShow false;

        _stateList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddStateEdit);
        _stateList ctrlShow false;

        _applyTitle = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddApplyTitle);
        _applyTitle ctrlShow false;

        _applyList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddApplyEdit);
        _applyList ctrlShow false;

        _currentTitle = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddCurrentTitle);
        _currentTitle ctrlShow false;

        _currentList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddCurrentEdit);
        _currentList ctrlShow false;

        _parentTitle = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddParentTitle);
        _parentTitle ctrlShow false;

        _parentList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddParentEdit);
        _parentList ctrlShow false;

        _map = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddMap);
        _map ctrlShow false;

        _statusText = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddStatusText);
        _statusText ctrlShow false;

        _managePlayersButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskEditManagePlayersButton);
        _managePlayersButton ctrlShow false;

        _createButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddCreateButton);
        _createButton ctrlShow false;
    };

    case "enableAddTaskManagePlayers": {

        private ["_taskingState","_side"];

        _taskingState = [_logic,"taskingState"] call MAINCLASS;
        _side = [_logic,"side"] call MAINCLASS;

        //_taskingState call ALIVE_fnc_inspectHash;

        private ["_title","_backButton","_abortButton"];

        _title = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_Title);
        _title ctrlShow true;

        _title ctrlSetText localize "STR_ALIVE_C2ISTAR_UI_ASSIGN_TITLE";

        _backButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_SubMenuBack);
        _backButton ctrlShow true;
        _backButton ctrlSetEventHandler ["MouseButtonClick", "['TASK_ADD_MANAGE_PLAYERS_BACK_BUTTON_CLICK',[_this]] call ALIVE_fnc_C2TabletOnAction"];

        _abortButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_SubMenuAbort);
        _abortButton ctrlShow true;

        private ["_playerList","_playerListOptions","_playerDataSource"];

        _playerList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskPlayerList);
        _playerList ctrlShow true;

        _playerDataSource = [_side] call ALiVE_fnc_getPlayersDataSource;
        [_taskingState,"playerListOptions",_playerDataSource select 0] call ALIVE_fnc_hashSet;
        [_taskingState,"playerListValues",_playerDataSource select 1] call ALIVE_fnc_hashSet;

        [_logic,"taskingState",_taskingState] call MAINCLASS;

        _playerListOptions = [_taskingState,"playerListOptions"] call ALIVE_fnc_hashGet;

        lbClear _playerList;

        {
            _playerList lbAdd format["%1", _x];
        } forEach _playerListOptions;

        _playerList ctrlSetEventHandler ["LBSelChanged", "['TASK_PLAYER_LIST_SELECT',[_this]] call ALIVE_fnc_C2TabletOnAction"];

        private ["_selectedPlayerTitle","_selectedPlayerList","_selectedPlayerListOptions"];

        _selectedPlayerTitle = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectedPlayerTitle);
        _selectedPlayerTitle ctrlShow true;

        _selectedPlayerList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectedPlayerList);
        _selectedPlayerList ctrlShow true;

        _selectedPlayerListOptions = [_taskingState,"selectedPlayerListOptions"] call ALIVE_fnc_hashGet;

        lbClear _selectedPlayerList;

        {
            _selectedPlayerList lbAdd format["%1", _x];
        } forEach _selectedPlayerListOptions;

        _selectedPlayerList ctrlSetEventHandler ["LBSelChanged", "['TASK_SELECTED_PLAYER_LIST_SELECT',[_this]] call ALIVE_fnc_C2TabletOnAction"];

        private ["_selectedPlayersAddTaskButton","_selectedPlayersClearButton"];

        if(count _selectedPlayerListOptions > 0) then {

            _selectedPlayersClearButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectedPlayersClearButton);
            _selectedPlayersClearButton ctrlShow true;

            _selectedPlayersClearButton ctrlSetEventHandler ["MouseButtonClick", "['TASK_SELECTED_PLAYER_LIST_CLEAR_BUTTON_CLICK',[_this]] call ALIVE_fnc_C2TabletOnAction"];

        };
    };

    case "disableAddTaskManagePlayers": {

        private ["_title","_backButton","_abortButton"];

        _title = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_Title);
        _title ctrlShow false;

        _backButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_SubMenuBack);
        _backButton ctrlShow false;

        _abortButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_SubMenuAbort);
        _abortButton ctrlShow false;

        private ["_playerList"];

        _playerList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskPlayerList);
        _playerList ctrlShow false;

        private ["_selectedPlayerTitle","_selectedPlayerList"];

        _selectedPlayerTitle = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectedPlayerTitle);
        _selectedPlayerTitle ctrlShow false;

        _selectedPlayerList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectedPlayerList);
        _selectedPlayerList ctrlShow false;

        private ["_selectGroupButton","_selectedPlayerListDeleteButton","_selectedPlayersAddTaskButton","_selectedPlayersClearButton"];

        _selectGroupButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectGroupButton);
        _selectGroupButton ctrlShow false;

        _selectedPlayerListDeleteButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectedPlayerListDeleteButton);
        _selectedPlayerListDeleteButton ctrlShow false;

        _selectedPlayersAddTaskButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectedPlayersAddTaskButton);
        _selectedPlayersAddTaskButton ctrlShow false;

        _selectedPlayersClearButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectedPlayersClearButton);
        _selectedPlayersClearButton ctrlShow false;
    };

    case "enableEditTask": {

        private ["_taskingState","_currentTask","_selectedPlayerListOptions","_selectedPlayerListValues"];

        _taskingState = [_logic,"taskingState"] call MAINCLASS;
        _currentTask = [_taskingState,"currentTaskListSelectedValue"] call ALIVE_fnc_hashGet;

        [_logic,"taskSource",_currentTask select 12] call MAINCLASS;
        [_logic,"taskEditingDisabled",_currentTask select 13] call MAINCLASS;

        if (count _currentTask > 14) then {
            [_logic,"taskRevision",_currentTask select 14] call MAINCLASS;
            [_logic,"taskID",_currentTask select 15] call MAINCLASS;
        };

        _selectedPlayerListOptions = _currentTask select 7 select 1;
        _selectedPlayerListValues = _currentTask select 7 select 0;

        [_taskingState,"currentTaskSelectedPlayerListOptions",_selectedPlayerListOptions] call ALIVE_fnc_hashSet;
        [_taskingState,"currentTaskSelectedPlayerListValues",_selectedPlayerListValues] call ALIVE_fnc_hashSet;

        //_currentTask call ALIVE_fnc_inspectArray;
        //_taskingState call ALIVE_fnc_inspectHash;

        private ["_title","_backButton","_abortButton"];

        _title = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_Title);
        _title ctrlShow true;

        _title ctrlSetText localize "STR_ALIVE_C2ISTAR_UI_EDIT_TASK";

        _backButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_SubMenuBack);
        _backButton ctrlShow true;
        _backButton ctrlSetEventHandler ["MouseButtonClick", "['TASK_EDIT_BACK_BUTTON_CLICK',[_this]] call ALIVE_fnc_C2TabletOnAction"];

        _abortButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_SubMenuAbort);
        _abortButton ctrlShow true;

        private ["_editTitle","_titleEdit","_editDescription","_descriptionEdit","_taskEditingDisabled","_map","_createButton","_editButton"];

        _editTitle = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddTitleEditTitle);
        _editTitle ctrlShow true;

        _titleEdit = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddTitleEdit);
        _titleEdit ctrlShow true;

        _titleEdit ctrlSetText (_currentTask select 5);

        _editDescription = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddDescriptionEditTitle);
        _editDescription ctrlShow true;

        _descriptionEdit = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddDescriptionEdit);
        _descriptionEdit ctrlShow true;

        _descriptionEdit ctrlSetText (_currentTask select 6);

        private ["_stateTitle","_stateList","_stateListOptions","_stateListValues","_stateIndex"];

        _stateTitle = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddStateEditTitle);
        _stateTitle ctrlShow true;

        _stateList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddStateEdit);
        _stateList ctrlShow true;

        _stateListOptions = [_taskingState,"currentTaskStateOptions"] call ALIVE_fnc_hashGet;
        _stateListValues = [_taskingState,"currentTaskStateValues"] call ALIVE_fnc_hashGet;

        lbClear _stateList;

        {
            _stateList lbAdd format["%1", _x];
        } forEach _stateListOptions;

        _stateIndex = _stateListOptions find (_currentTask select 8);
        _stateList lbSetCurSel _stateIndex;

        [_taskingState,"currentTaskStateSelectedIndex",_stateIndex] call ALIVE_fnc_hashSet;
        [_taskingState,"currentTaskStateSelectedValue",_stateListValues select _stateIndex] call ALIVE_fnc_hashSet;

        _stateList ctrlSetEventHandler ["LBSelChanged", "['TASK_ADD_STATE_LIST_SELECT',[_this]] call ALIVE_fnc_C2TabletOnAction"];

        private ["_applyTitle","_applyList","_applyIndex","_applyListOptions","_applyListValues"];

        _applyTitle = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddApplyTitle);
        _applyTitle ctrlShow true;

        _applyList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddApplyEdit);
        _applyList ctrlShow true;

        _applyListOptions = [_taskingState,"currentTaskApplyOptions"] call ALIVE_fnc_hashGet;
        _applyListValues = [_taskingState,"currentTaskApplyValues"] call ALIVE_fnc_hashGet;

        lbClear _applyList;

        {
            _applyList lbAdd format["%1", _x];
        } forEach _applyListOptions;

        _applyIndex = _applyListValues find (_currentTask select 9);
        _applyList lbSetCurSel _applyIndex;

        [_taskingState,"currentTaskApplySelectedIndex",_applyIndex] call ALIVE_fnc_hashSet;
        [_taskingState,"currentTaskApplySelectedValue",_applyListValues select _applyIndex] call ALIVE_fnc_hashSet;

        _applyList ctrlSetEventHandler ["LBSelChanged", "['TASK_ADD_APPLY_LIST_SELECT',[_this]] call ALIVE_fnc_C2TabletOnAction"];

        private ["_currentTitle","_currentList","_currentIndex","_currentListOptions","_currentListValues","_statusText"];

        _currentTitle = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddCurrentTitle);
        _currentTitle ctrlShow true;

        _currentList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddCurrentEdit);
        _currentList ctrlShow true;

        _currentListOptions = [_taskingState,"currentTaskCurrentOptions"] call ALIVE_fnc_hashGet;
        _currentListValues = [_taskingState,"currentTaskCurrentValues"] call ALIVE_fnc_hashGet;

        lbClear _currentList;

        {
            _currentList lbAdd format["%1", _x];
        } forEach _currentListOptions;

        _currentIndex = _currentListValues find (_currentTask select 10);
        _currentList lbSetCurSel _currentIndex;

        [_taskingState,"currentTaskCurrentSelectedIndex",_currentIndex] call ALIVE_fnc_hashSet;
        [_taskingState,"currentTaskCurrentSelectedValue",_currentListValues select _currentIndex] call ALIVE_fnc_hashSet;

        _currentList ctrlSetEventHandler ["LBSelChanged", "['TASK_ADD_CURRENT_LIST_SELECT',[_this]] call ALIVE_fnc_C2TabletOnAction"];

        private ["_parentTitle","_parentList","_parentListOptions","_parentListValues","_parentIndex","_managePlayersButton"];

        _parentTitle = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddParentTitle);
        _parentTitle ctrlShow true;

        _parentList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddParentEdit);
        _parentList ctrlShow true;

        _parentListOptions = [_taskingState,"currentTaskParentOptions"] call ALIVE_fnc_hashGet;
        _parentListValues = [_taskingState,"currentTaskParentValues"] call ALIVE_fnc_hashGet;

        lbClear _parentList;

        {
            _parentList lbAdd format["%1", _x];
        } forEach _parentListOptions;

        _parentIndex = _parentListValues find (_currentTask select 11);
        _parentList lbSetCurSel _parentIndex;

        [_taskingState,"currentTaskParentSelectedIndex",_parentIndex] call ALIVE_fnc_hashSet;
        [_taskingState,"currentTaskParentSelectedValue",_parentListValues select _parentIndex] call ALIVE_fnc_hashSet;

        _parentList ctrlSetEventHandler ["LBSelChanged", "['TASK_ADD_PARENT_LIST_SELECT',[_this]] call ALIVE_fnc_C2TabletOnAction"];

        _taskEditingDisabled = [_logic,"taskEditingDisabled"] call MAINCLASS;

        _map = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddMap);
        _map ctrlShow true;

        if!(_taskEditingDisabled) then {
            _map ctrlSetEventHandler ["MouseButtonDown", "['TASK_ADD_MAP_CLICK',[_this]] call ALIVE_fnc_C2TabletOnAction"];
            uinamespace setVariable ["C2Tablet_taskingMapClickHandler", "['TASK_ADD_MAP_CLICK',[_this]] call ALIVE_fnc_C2TabletOnAction"]; // #698 remember the live click handler so the terrain toggle restores it after the swap
        }else{
            _map ctrlSetEventHandler ["MouseButtonDown", "['TASK_ADD_MAP_CLICK_NULL',[_this]] call ALIVE_fnc_C2TabletOnAction"];
            uinamespace setVariable ["C2Tablet_taskingMapClickHandler", "['TASK_ADD_MAP_CLICK_NULL',[_this]] call ALIVE_fnc_C2TabletOnAction"]; // #698 remember the disabled click handler so the terrain toggle keeps it after the swap
        };

        _statusText = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddStatusText);
        _statusText ctrlShow true;

        _statusText ctrlSetText "";

        _managePlayersButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskEditManagePlayersButton);
        _managePlayersButton ctrlShow true;
        _managePlayersButton ctrlSetEventHandler ["MouseButtonClick", "['TASK_EDIT_MANAGE_PLAYERS_BUTTON_CLICK',[_this]] call ALIVE_fnc_C2TabletOnAction"];

        _editButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskEditUpdateButton);
        _editButton ctrlShow true;
        _editButton ctrlSetEventHandler ["MouseButtonClick", "['TASK_EDIT_BUTTON_CLICK',[_this]] call ALIVE_fnc_C2TabletOnAction"];

        [_logic,"taskingState",_taskingState] call MAINCLASS;

        private ["_posX","_posY","_markers","_position","_marker"];

        _position = _currentTask select 3;

        if(count _position > 0) then {

            _markers = [_logic,"taskMarker"] call MAINCLASS;

            if(count _markers > 0) then {
                deleteMarkerLocal (_markers select 0);
            };

            ctrlMapAnimClear _map;
            _map ctrlMapAnimAdd [0.5, ctrlMapScale _map, _position];
            ctrlMapAnimCommit _map;

            _marker = createMarkerLocal [format["%1%2",MTEMPLATE,"marker"],_position];
            _marker setMarkerAlphaLocal 1;
            _marker setMarkerTextLocal "Destination";
            // ALiVE's destination pin when the player has its pins on, named by the map label layer
            _marker setMarkerTypeLocal (["pinType", ["hd_Objective_noShadow", "destination"]] call ALiVE_fnc_mapPins);
            ["adopt", [_marker, markerText _marker, 65, "ColorBlack", {}, [], "auto"]] call ALiVE_fnc_mapPins;

            [_logic,"taskMarker",[_marker]] call MAINCLASS;
            [_logic,"taskDestination",_position] call MAINCLASS;

        };
    };

    case "disableEditTask": {

        private ["_taskingState"];

        _taskingState = [_logic,"taskingState"] call MAINCLASS;

        //_taskingState call ALIVE_fnc_inspectHash;

        private ["_title","_backButton","_abortButton"];

        _title = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_Title);
        _title ctrlShow false;

        _backButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_SubMenuBack);
        _backButton ctrlShow false;

        _abortButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_SubMenuAbort);
        _abortButton ctrlShow false;

        private ["_editTitle","_titleEdit","_editDescription","_descriptionEdit","_map","_editButton","_stateTitle",
        "_stateList","_managePlayersButton","_applyTitle","_applyList","_currentTitle","_currentList","_statusText","_parentTitle","_parentList"];

        _editTitle = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddTitleEditTitle);
        _editTitle ctrlShow false;

        _titleEdit = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddTitleEdit);
        _titleEdit ctrlShow false;

        _editDescription = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddDescriptionEditTitle);
        _editDescription ctrlShow false;

        _descriptionEdit = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddDescriptionEdit);
        _descriptionEdit ctrlShow false;

        _stateTitle = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddStateEditTitle);
        _stateTitle ctrlShow false;

        _stateList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddStateEdit);
        _stateList ctrlShow false;

        _applyTitle = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddApplyTitle);
        _applyTitle ctrlShow false;

        _applyList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddApplyEdit);
        _applyList ctrlShow false;

        _currentTitle = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddCurrentTitle);
        _currentTitle ctrlShow false;

        _currentList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddCurrentEdit);
        _currentList ctrlShow false;

        _parentTitle = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddParentTitle);
        _parentTitle ctrlShow false;

        _parentList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddParentEdit);
        _parentList ctrlShow false;

        _map = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddMap);
        _map ctrlShow false;

        _statusText = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskAddStatusText);
        _statusText ctrlShow false;

        _managePlayersButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskEditManagePlayersButton);
        _managePlayersButton ctrlShow false;

        _editButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskEditUpdateButton);
        _editButton ctrlShow false;
    };

    case "enableEditTaskManagePlayers": {

        private ["_taskingState","_side","_currentTask"];

        _taskingState = [_logic,"taskingState"] call MAINCLASS;
        _side = [_logic,"side"] call MAINCLASS;

        _currentTask = [_taskingState,"currentTaskListSelectedValue"] call ALIVE_fnc_hashGet;

        //_taskingState call ALIVE_fnc_inspectHash;

        private ["_title","_backButton","_abortButton"];

        _title = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_Title);
        _title ctrlShow true;

        _title ctrlSetText localize "STR_ALIVE_C2ISTAR_UI_UPDATE_ASSIGNED";

        _backButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_SubMenuBack);
        _backButton ctrlShow true;
        _backButton ctrlSetEventHandler ["MouseButtonClick", "['TASK_EDIT_MANAGE_PLAYERS_BACK_BUTTON_CLICK',[_this]] call ALIVE_fnc_C2TabletOnAction"];

        _abortButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_SubMenuAbort);
        _abortButton ctrlShow true;

        private ["_playerList","_playerListOptions","_playerDataSource"];

        _playerList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskPlayerList);
        _playerList ctrlShow true;

        _playerDataSource = [_side] call ALiVE_fnc_getPlayersDataSource;
        [_taskingState,"currentTaskPlayerListOptions",_playerDataSource select 0] call ALIVE_fnc_hashSet;
        [_taskingState,"currentTaskPlayerListValues",_playerDataSource select 1] call ALIVE_fnc_hashSet;

        [_logic,"taskingState",_taskingState] call MAINCLASS;

        _playerListOptions = [_taskingState,"currentTaskPlayerListOptions"] call ALIVE_fnc_hashGet;

        lbClear _playerList;

        {
            _playerList lbAdd format["%1", _x];
        } forEach _playerListOptions;

        _playerList ctrlSetEventHandler ["LBSelChanged", "['TASK_EDIT_MANAGE_PLAYER_LIST_SELECT',[_this]] call ALIVE_fnc_C2TabletOnAction"];

        private ["_selectedPlayerTitle","_selectedPlayerList","_selectedPlayerListOptions","_selectedPlayerListValues"];

        _selectedPlayerTitle = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectedPlayerTitle);
        _selectedPlayerTitle ctrlShow true;

        _selectedPlayerList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectedPlayerList);
        _selectedPlayerList ctrlShow true;

        _selectedPlayerListOptions = _currentTask select 7 select 1;
        _selectedPlayerListValues = _currentTask select 7 select 0;

        [_taskingState,"currentTaskSelectedPlayerListOptions",_selectedPlayerListOptions] call ALIVE_fnc_hashSet;
        [_taskingState,"currentTaskSelectedPlayerListValues",_selectedPlayerListValues] call ALIVE_fnc_hashSet;

        lbClear _selectedPlayerList;

        {
            _selectedPlayerList lbAdd format["%1", _x];
        } forEach _selectedPlayerListOptions;

        _selectedPlayerList ctrlSetEventHandler ["LBSelChanged", "['TASK_EDIT_MANAGE_SELECTED_PLAYER_LIST_SELECT',[_this]] call ALIVE_fnc_C2TabletOnAction"];

        [_taskingState,"selectedPlayerListOptions",[]] call ALIVE_fnc_hashSet;
        [_taskingState,"selectedPlayerListValues",[]] call ALIVE_fnc_hashSet;
        [_taskingState,"selectedPlayerListSelectedIndex",DEFAULT_SELECTED_INDEX] call ALIVE_fnc_hashSet;
        [_taskingState,"selectedPlayerListSelectedValue",DEFAULT_SELECTED_VALUE] call ALIVE_fnc_hashSet;
    };

    case "disableEditTaskManagePlayers": {

        private ["_title","_backButton","_abortButton","_playerList"];

        _title = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_Title);
        _title ctrlShow false;

        _backButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_SubMenuBack);
        _backButton ctrlShow false;

        _abortButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_SubMenuAbort);
        _abortButton ctrlShow false;

        _playerList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskPlayerList);
        _playerList ctrlShow false;

        private ["_selectedPlayerTitle","_selectedPlayerList"];

        _selectedPlayerTitle = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectedPlayerTitle);
        _selectedPlayerTitle ctrlShow false;

        _selectedPlayerList = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectedPlayerList);
        _selectedPlayerList ctrlShow false;

        private ["_selectGroupButton","_selectedPlayerListDeleteButton","_selectedPlayersAddTaskButton","_selectedPlayersClearButton"];

        _selectGroupButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectGroupButton);
        _selectGroupButton ctrlShow false;

        _selectedPlayerListDeleteButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectedPlayerListDeleteButton);
        _selectedPlayerListDeleteButton ctrlShow false;

        _selectedPlayersAddTaskButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectedPlayersAddTaskButton);
        _selectedPlayersAddTaskButton ctrlShow false;

        _selectedPlayersClearButton = C2_getControl(C2Tablet_CTRL_MainDisplay,C2Tablet_CTRL_TaskSelectedPlayersClearButton);
        _selectedPlayersClearButton ctrlShow false;
    };
};

TRACE_1("C2 - output",_result);
_result;
