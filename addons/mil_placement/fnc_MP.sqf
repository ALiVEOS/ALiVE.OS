//#define DEBUG_MPDE_FULL
#include "\x\alive\addons\mil_placement\script_component.hpp"
SCRIPT(MP);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_MP
Description:
Military objectives

Parameters:
Nil or Object - If Nil, return a new instance. If Object, reference an existing instance.
String - The selected function
Array - The selected parameters

Returns:
Any - The new instance or the result of the selected function and parameters

Attributes:
Nil - init - Intiate instance
Nil - destroy - Destroy instance
Boolean - debug - Debug enabled
Array - state - Save and restore module state
Array - faction - Faction associated with module

Examples:
[_logic, "faction", "BLU_F"] call ALiVE_fnc_MP;

See Also:
- <ALIVE_fnc_MPInit>

Author:
Wolffy
ARJay
Jman
---------------------------------------------------------------------------- */

#define SUPERCLASS ALIVE_fnc_baseClass
#define MAINCLASS ALIVE_fnc_MP
#define MTEMPLATE "ALiVE_MP_%1"
#define DEFAULT_SIZE "200"
#define DEFAULT_TYPE QUOTE(RANDOM)
#define DEFAULT_FACTION QUOTE(BLU_F)
#define DEFAULT_TAOR []
#define DEFAULT_BLACKLIST []
#define DEFAULT_WITH_PLACEMENT true
#define DEFAULT_OBJECTIVES []
#define DEFAULT_OBJECTIVES_HQ []
#define DEFAULT_OBJECTIVES_LAND []
#define DEFAULT_OBJECTIVES_AIR []
#define DEFAULT_OBJECTIVES_HELI []
#define DEFAULT_OBJECTIVES_VEHICLE []
#define DEFAULT_SIZE_FILTER "0"
#define DEFAULT_PRIORITY_FILTER "0"
#define DEFAULT_AMBIENT_VEHICLE_AMOUNT "0"
#define DEFAULT_AMBIENT_GUARD_AMOUNT "0.2"
#define DEFAULT_AMBIENT_GUARD_RADIUS "200"
#define DEFAULT_AMBIENT_GUARD_PATROL_PERCENT "50"
#define DEFAULT_HQ_BUILDING objNull
#define DEFAULT_HQ_CLUSTER []
#define DEFAULT_NO_TEXT ""
#define DEFAULT_READINESS_LEVEL "1"
#define DEFAULT_ACTIVE_PATROL_PERCENT "0.75"
#define DEFAULT_RESERVE_ACTIVATION_THRESHOLD "0.5"
#define DEFAULT_RESERVE_ACTIVATION_COOLDOWN "30"
#define DEFAULT_RESERVE_ENGAGEMENT_MULTIPLIER "3"
#define DEFAULT_RESERVE_LOCK_CLEARED_BUILDINGS "1"
#define DEFAULT_RESERVE_EMPTY_VEHICLE_LOCKED "1"
#define DEFAULT_RESERVE_ORPHAN_CREW_BEHAVIOUR "SpawnAsInfantry"
#define DEFAULT_RANDOMCAMPS "0"
#define DEFAULT_CAMP_SOURCE "all"

private ["_logic","_operation","_args","_result"];

TRACE_1("MP - input",_this);

_logic = _this param [0, objNull, [objNull]];
_operation = _this param [1, "", [""]];
_args = _this param [2, objNull, [objNull,[],"",0,true,false]];
_result = true;

switch(_operation) do {
    default {
        _result = [_logic, _operation, _args] call SUPERCLASS;
    };
    case "destroy": {
        [_logic, "debug", false] call MAINCLASS;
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
    case "state": {
        private["_state","_data","_nodes","_simple_operations"];
        _simple_operations = ["targets", "size","type","faction"];

        if(typeName _args != "ARRAY") then {
            _state = [] call CBA_fnc_hashCreate;
            // Save state
            {
                [_state, _x, _logic getVariable _x] call ALIVE_fnc_hashSet;
            } forEach _simple_operations;

            if ([_logic, "debug"] call MAINCLASS) then {
                diag_log PFORMAT_2(QUOTE(MAINCLASS), _operation,_state);
            };
            _result = _state;
        } else {
            ASSERT_TRUE([_args] call ALIVE_fnc_isHash,str _args);

            // Restore state
            {
                [_logic, _x, [_args, _x] call ALIVE_fnc_hashGet] call MAINCLASS;
            } forEach _simple_operations;
        };
    };
    // Determine size of enemy force - valid values are: BN, CY and PL
    case "size": {
        _result = [_logic,_operation,_args,DEFAULT_SIZE] call ALIVE_fnc_OOsimpleOperation;
    };
    // Determine type of enemy force - valid values are: "Random","Armored","Mechanized","Motorized","Infantry","Air","Specops"
    case "type": {
        // #1028: "Specops" was offered in the dropdown and has its own case in the force
        // composition switch, but it was missing from this list, so OOsimpleOperation
        // swapped it for the default and it arrived as Random with nothing said. "Air" is
        // offered in the dropdown now as well. Both are explicit choices only: the Random
        // pool below is left as it was, so picking Random behaves exactly as before.
        _result = [_logic,_operation,_args,DEFAULT_TYPE,["Random","Armored","Mechanized","Motorized","Infantry","Air","Specops"]] call ALIVE_fnc_OOsimpleOperation;
        if(_result == "Random") then {
            // Randomly pick an type
            _result = (selectRandom ["Armored","Mechanized","Motorized","Infantry"]);
            _logic setVariable ["type", _result];
        };
    };
    case "customInfantryCount": {
        _result = [_logic,_operation,_args,DEFAULT_NO_TEXT] call ALIVE_fnc_OOsimpleOperation;
    };
    case "customMotorisedCount": {
        _result = [_logic,_operation,_args,DEFAULT_NO_TEXT] call ALIVE_fnc_OOsimpleOperation;
    };
    case "customMechanisedCount": {
        _result = [_logic,_operation,_args,DEFAULT_NO_TEXT] call ALIVE_fnc_OOsimpleOperation;
    };
    case "customArmourCount": {
        _result = [_logic,_operation,_args,DEFAULT_NO_TEXT] call ALIVE_fnc_OOsimpleOperation;
    };
    case "customSpecOpsCount": {
        _result = [_logic,_operation,_args,DEFAULT_NO_TEXT] call ALIVE_fnc_OOsimpleOperation;
    };
    case "aaCount": {
        _result = [_logic,_operation,_args,DEFAULT_NO_TEXT] call ALIVE_fnc_OOsimpleOperation;
    };
    case "placeSeaPatrols": {
        // the chance a harbour in the module's area gets a sea patrol, 0 to 1, from the editor's text or number
        if (isNil "_args" || {_args isEqualType objNull}) then { _args = _logic getVariable ["placeSeaPatrols", 0] };
        if (_args isEqualType "") then { _args = parseNumber _args };
        if !(_args isEqualType 0) then { _args = 0 };
        _result = (_args max 0) min 1;
    };
    case "aaBehaviour": {
        _result = [_logic,_operation,_args,"static"] call ALIVE_fnc_OOsimpleOperation;
    };
    case "aaClasses": {
        _result = [_logic,_operation,_args,DEFAULT_NO_TEXT] call ALIVE_fnc_OOsimpleOperation;
    };
    // Determine force faction
    case "faction": {
        // What the module was given, before a faction that isn't loaded is swapped for the default.
        private _asked = if (_args isEqualType "") then {_args} else {_logic getVariable ["faction", ""]};
        _result = [_logic,_operation,_args,DEFAULT_FACTION,[] call ALiVE_fnc_configGetFactions] call ALIVE_fnc_OOsimpleOperation;

        if !(_args isEqualType "") then {
            private _compiledFaction = [_logic] call ALiVE_fnc_factionCompilerResolveForModule;
            if !(_compiledFaction isEqualTo "") then {
                _result = _compiledFaction;
            };
        };

        // A faction that isn't loaded (a mod taken out, say) becomes the default without a word.
        // The swap stores the default in its place, so this only fires once.
        if (_asked isEqualType "" && {_asked != ""} && {_asked != DEFAULT_FACTION} && {_result == DEFAULT_FACTION}) then {
            ["%1 - Force Faction %2 is not loaded, so this module places %3 instead", "MP", _asked, DEFAULT_FACTION] call ALiVE_fnc_dump;
        };
    };
    // Return the Ambient Vehicle Amount
    case "ambientVehicleAmount": {
        _result = [_logic,_operation,_args,DEFAULT_AMBIENT_VEHICLE_AMOUNT] call ALIVE_fnc_OOsimpleOperation;
    };
    case "guardProbability": {
        _result = [_logic,_operation,_args,DEFAULT_AMBIENT_GUARD_AMOUNT] call ALIVE_fnc_OOsimpleOperation;
    };
    case "guardRadius": {
        _result = [_logic,_operation,_args,DEFAULT_AMBIENT_GUARD_RADIUS] call ALIVE_fnc_OOsimpleOperation;
    };
    case "vehiclePatrolRadius": {
        _result = [_logic,_operation,_args,""] call ALIVE_fnc_OOsimpleOperation;
    };
    case "patrolInsideTAOR": {
        _result = [_logic,_operation,_args,"true"] call ALIVE_fnc_OOsimpleOperation;
    };
    case "guardPatrolPercentage": {
        _result = [_logic,_operation,_args,DEFAULT_AMBIENT_GUARD_PATROL_PERCENT] call ALIVE_fnc_OOsimpleOperation;
    };
    case "garrisonPatrolBehaviour": {
        _result = [_logic,_operation,_args,"SAFE"] call ALIVE_fnc_OOsimpleOperation;
    };
    case "preferredGarrisonPositions": {
        _result = [_logic,_operation,_args,""] call ALIVE_fnc_OOsimpleOperation;
    };
    // Fieldworks: a preset, and four settings that each override one part of it when filled in
    case "fieldworkUse": {
        _result = [_logic,_operation,_args,"IGNORE"] call ALIVE_fnc_OOsimpleOperation;
    };
    case "fieldworkGarrison": {
        _result = [_logic,_operation,_args,"PRESET"] call ALIVE_fnc_OOsimpleOperation;
    };
    case "fieldworkPriority": {
        _result = [_logic,_operation,_args,""] call ALIVE_fnc_OOsimpleOperation;
    };
    case "fieldworkPriorityMax": {
        _result = [_logic,_operation,_args,""] call ALIVE_fnc_OOsimpleOperation;
    };
    case "fieldworkObjectives": {
        _result = [_logic,_operation,_args,""] call ALIVE_fnc_OOsimpleOperation;
    };
    case "garrisonPatrolSpeed": {
        _result = [_logic,_operation,_args,"LIMITED"] call ALIVE_fnc_OOsimpleOperation;
    };
    case "garrisonCompositions": {
        _result = [_logic,_operation,_args,"true"] call ALIVE_fnc_OOsimpleOperation;
    };
    case "onEachSpawn": {
        _result = [_logic, _operation, _args, ""] call ALIVE_fnc_OOsimpleOperation;
    };
    case "onEachSpawnOnce": {
        // The editor stores a yes or no here as text. The shared settings helper replaces
        // any value whose type differs from the default it is handed, and writes that
        // default back onto the module, so handing it a plain yes or no threw the setting
        // away and stamped the default over it permanently. Keep it as text on the way
        // through for that reason, and settle it on the way out so callers need not care.
        if (_args isEqualType true) then { _args = ["false", "true"] select _args };

        private _value = [_logic, _operation, _args, "true"] call ALIVE_fnc_OOsimpleOperation;

        if (_value isEqualType true) then {
            _result = _value;
        } else {
            _result = (toLower (_value + "")) in ["true", "yes", "1"];
        };
    };

    

    case "createHQ": {
            if (typeName _args == "BOOL") then {
                _logic setVariable ["createHQ", _args];
            } else {
                _args = _logic getVariable ["createHQ", true];
            };
            if (typeName _args == "STRING") then {
                if(_args == "true") then {_args = true;} else {_args = false;};
                _logic setVariable ["createHQ", _args];
            };
            ASSERT_TRUE(typeName _args == "BOOL",str _args);

            _result = _args;
    };
    case "createFieldHQ": {
            if (typeName _args == "BOOL") then {
                _logic setVariable ["createFieldHQ", _args];
            } else {
                _args = _logic getVariable ["createFieldHQ", true];
            };
            if (typeName _args == "STRING") then {
                if(_args == "true") then {_args = true;} else {_args = false;};
                _logic setVariable ["createFieldHQ", _args];
            };
            ASSERT_TRUE(typeName _args == "BOOL",str _args);

            _result = _args;
    };
    // "MCS Jammer At HQ": an MCS jammer beside the HQ when the MCS containers mod is loaded
    case "mcsJammer": {
        if (typeName _args == "BOOL") then {
            _logic setVariable ["mcsJammer", _args];
        } else {
            _args = _logic getVariable ["mcsJammer", false];
        };
        if (typeName _args == "STRING") then {
            _args = _args == "true";
            _logic setVariable ["mcsJammer", _args];
        };
        if (typeName _args != "BOOL") then { _args = false };
        _result = _args;
    };
    case "placeHelis": {
        if (typeName _args == "BOOL") then {
            _logic setVariable ["placeHelis", _args];
        } else {
            _args = _logic getVariable ["placeHelis", true];
        };
        if (typeName _args == "STRING") then {
            if(_args == "true") then {_args = true;} else {_args = false;};
            _logic setVariable ["placeHelis", _args];
        };
        ASSERT_TRUE(typeName _args == "BOOL",str _args);

        _result = _args;
    };
    case "placePlanes": {
        if (typeName _args == "BOOL") then {
            _logic setVariable ["placePlanes", _args];
        } else {
            // Missions saved before this toggle existed have no placePlanes value.
            // Fall back to the helicopter setting so those missions keep whatever air
            // behaviour they had: a base that had all air on keeps its planes, and one
            // that turned air off does not suddenly grow a hangar full of them.
            _args = _logic getVariable ["placePlanes", ([_logic, "placeHelis"] call MAINCLASS)];
        };
        if (typeName _args == "STRING") then {
            if(_args == "true") then {_args = true;} else {_args = false;};
            _logic setVariable ["placePlanes", _args];
        };
        ASSERT_TRUE(typeName _args == "BOOL",str _args);

        _result = _args;
    };
    case "placeArtillery": {
        // #1155: Place artillery is Default/Yes/No (placeArtilleryMode). Yes or No on the area wins; Default keeps an
        // older mission's Yes (the hidden placeArtillery), else takes the AI Commander Artillery module's default, else No
        if (typeName _args == "BOOL") then {
            _logic setVariable ["placeArtillery", _args];
            _logic setVariable ["placeArtilleryMode", ["false", "true"] select _args];
        } else {
            private _mode = toLower format ["%1", _logic getVariable ["placeArtilleryMode", ""]];
            _args = switch (true) do {
                case (_mode == "true"): { true };
                case (_mode == "false"): { false };
                default {
                    private _old = _logic getVariable ["placeArtillery", false];
                    if (_old isEqualType "") then { _old = (toLower _old) == "true" };
                    if (_old isEqualType true && {_old}) then { true } else {
                        (toLower ([_logic, "placeArtillery"] call ALIVE_fnc_MilArtilleryPlacementDefault)) == "true"
                    };
                };
            };
        };
        ASSERT_TRUE(typeName _args == "BOOL",str _args);

        _result = _args;
    };
    case "artilleryFaction": {
        _result = [_logic,_operation,_args,DEFAULT_NO_TEXT] call ALIVE_fnc_OOsimpleOperation;
    };
    // Default (""): the AI Commander Artillery module's default for placement areas, else 4 (#1155)
    case "artillerySectionSize": {
        _result = [_logic,_operation,_args,""] call ALIVE_fnc_OOsimpleOperation;
        if ((format ["%1", _result]) == "") then {
            _result = [_logic, "artillerySectionSize"] call ALIVE_fnc_MilArtilleryPlacementDefault;
            if (_result == "") then { _result = "4" };
        };
    };
    // Artillery type: ANY, MORTAR, TOWED or SP
    case "artilleryType": {
        _result = [_logic,_operation,_args,""] call ALIVE_fnc_OOsimpleOperation;
        if ((format ["%1", _result]) == "") then {
            _result = [_logic, "artilleryType"] call ALIVE_fnc_MilArtilleryPlacementDefault;
            if (_result == "") then { _result = "ANY" };
        };
    };
    case "placeSupplies": {
        if (typeName _args == "BOOL") then {
            _logic setVariable ["placeSupplies", _args];
        } else {
            _args = _logic getVariable ["placeSupplies", true];
        };
        if (typeName _args == "STRING") then {
            if(_args == "true") then {_args = true;} else {_args = false;};
            _logic setVariable ["placeSupplies", _args];
        };
        ASSERT_TRUE(typeName _args == "BOOL",str _args);

        _result = _args;
    };

    // #875 - objective scenery objects: AA-style triplet.
    case "objectiveObjects": {
        if (typeName _args == "STRING") then {
            _logic setVariable ["objectiveObjects", _args];
        } else {
            _args = _logic getVariable ["objectiveObjects", ""];
        };
        if (typeName _args != "STRING") then { _args = ""; };
        _result = _args;
    };
    case "objectiveObjectsCount": {
        if (typeName _args == "STRING") then {
            _logic setVariable ["objectiveObjectsCount", _args];
        } else {
            _args = _logic getVariable ["objectiveObjectsCount", "0"];
        };
        if (typeName _args != "STRING") then { _args = "0"; };
        _result = _args;
    };
    case "objectiveObjectsChance": {
        if (typeName _args == "STRING") then {
            _logic setVariable ["objectiveObjectsChance", _args];
        } else {
            _args = _logic getVariable ["objectiveObjectsChance", "100"];
        };
        if (typeName _args != "STRING") then { _args = "100"; };
        _result = _args;
    };
    case "objectiveObjectsBehaviour": {
        if (typeName _args == "STRING") then {
            _logic setVariable ["objectiveObjectsBehaviour", _args];
        } else {
            _args = _logic getVariable ["objectiveObjectsBehaviour", "dispersed"];
        };
        if (typeName _args != "STRING" || {_args == ""}) then { _args = "dispersed"; };
        _result = _args;
    };

    // Return TAOR marker
    case "taor": {
        if(typeName _args == "STRING") then {
            _args = [_args, " ", ""] call CBA_fnc_replace;
            _args = [_args, ","] call CBA_fnc_split;
            if(count _args > 0) then {
                _logic setVariable [_operation, _args];
            };
        };
        if(typeName _args == "ARRAY") then {
            _logic setVariable [_operation, _args];
        };
        _result = _logic getVariable [_operation, DEFAULT_TAOR];
    };
    // Return the Blacklist marker
    case "blacklist": {
        if(typeName _args == "STRING") then {
            _args = [_args, " ", ""] call CBA_fnc_replace;
            _args = [_args, ","] call CBA_fnc_split;
            if(count _args > 0) then {
                _logic setVariable [_operation, _args];
            };
        };
        if(typeName _args == "ARRAY") then {
            _logic setVariable [_operation, _args];
        };
        _result = _logic getVariable [_operation, DEFAULT_BLACKLIST];
    };
    // Return the Size filter
    case "sizeFilter": {
        _result = [_logic,_operation,_args,DEFAULT_SIZE_FILTER] call ALIVE_fnc_OOsimpleOperation;
    };
    // Return what the Size filter measures: "AREA" (the objective's radius) or "BUILDINGS" (#1267)
    case "sizeFilterBy": {
        _result = [_logic,_operation,_args,"AREA"] call ALIVE_fnc_OOsimpleOperation;
    };
    // Return the Priority filter
    case "priorityFilter": {
        _result = [_logic,_operation,_args,DEFAULT_PRIORITY_FILTER] call ALIVE_fnc_OOsimpleOperation;
    };
    // Return the Readiness Level
    // Readiness and reserves (#1155): a setting left blank or at Default takes the value the synced AI Commander
    // sets for placement areas (ALIVE_fnc_OPCOMPlacementDefault), else the built-in default as before
    case "readinessLevel": {
        _result = [_logic,_operation,_args,""] call ALIVE_fnc_OOsimpleOperation; if ((format ["%1", _result]) == "") then { _result = if (isNil "ALIVE_fnc_OPCOMPlacementDefault") then { DEFAULT_READINESS_LEVEL } else { [_logic, "readinessLevel", DEFAULT_READINESS_LEVEL] call ALIVE_fnc_OPCOMPlacementDefault } };
        // typed as a percentage since 19 Oct 2026; 1 or less is a fraction, as the old dropdown stored it
        private _v = parseNumber format ["%1", _result]; if (_v > 1) then { _result = str (_v / 100) };
    };
    // Return the Active Patrol Percent (fraction of active units that patrol vs garrison)
    case "activePatrolPercent": {
        _result = [_logic,_operation,_args,""] call ALIVE_fnc_OOsimpleOperation; if ((format ["%1", _result]) == "") then { _result = if (isNil "ALIVE_fnc_OPCOMPlacementDefault") then { DEFAULT_ACTIVE_PATROL_PERCENT } else { [_logic, "activePatrolPercent", DEFAULT_ACTIVE_PATROL_PERCENT] call ALIVE_fnc_OPCOMPlacementDefault } };
        // typed as a percentage since 19 Oct 2026; 1 or less is a fraction, as the old dropdown stored it
        private _v = parseNumber format ["%1", _result]; if (_v > 1) then { _result = str (_v / 100) };
    };
    // Return the Reserve Activation Threshold (active-force fraction at which reserves wake)
    case "reserveActivationThreshold": {
        _result = [_logic,_operation,_args,""] call ALIVE_fnc_OOsimpleOperation; if ((format ["%1", _result]) == "") then { _result = if (isNil "ALIVE_fnc_OPCOMPlacementDefault") then { DEFAULT_RESERVE_ACTIVATION_THRESHOLD } else { [_logic, "reserveActivationThreshold", DEFAULT_RESERVE_ACTIVATION_THRESHOLD] call ALIVE_fnc_OPCOMPlacementDefault } };
        // typed as a percentage since 19 Oct 2026; 1 or less is a fraction, as the old dropdown stored it
        private _v = parseNumber format ["%1", _result]; if (_v > 1) then { _result = str (_v / 100) };
    };
    // Return the Reserve Activation Cooldown (seconds between reserve wake-ups)
    case "reserveActivationCooldown": {
        _result = [_logic,_operation,_args,""] call ALIVE_fnc_OOsimpleOperation; if ((format ["%1", _result]) == "") then { _result = if (isNil "ALIVE_fnc_OPCOMPlacementDefault") then { DEFAULT_RESERVE_ACTIVATION_COOLDOWN } else { [_logic, "reserveActivationCooldown", DEFAULT_RESERVE_ACTIVATION_COOLDOWN] call ALIVE_fnc_OPCOMPlacementDefault } };
    };
    // Return the Reserve Engagement Multiplier (cluster_size * multiplier
    // = engagement radius for player-presence gate)
    case "reserveEngagementMultiplier": {
        _result = [_logic,_operation,_args,""] call ALIVE_fnc_OOsimpleOperation; if ((format ["%1", _result]) == "") then { _result = if (isNil "ALIVE_fnc_OPCOMPlacementDefault") then { DEFAULT_RESERVE_ENGAGEMENT_MULTIPLIER } else { [_logic, "reserveEngagementMultiplier", DEFAULT_RESERVE_ENGAGEMENT_MULTIPLIER] call ALIVE_fnc_OPCOMPlacementDefault } };
    };
    // Return whether buildings within the proximity gate are permanently
    // disqualified once the spawn picker has touched them ("1"/"0")
    case "reserveLockClearedBuildings": {
        _result = [_logic,_operation,_args,""] call ALIVE_fnc_OOsimpleOperation; if ((format ["%1", _result]) == "") then { _result = if (isNil "ALIVE_fnc_OPCOMPlacementDefault") then { DEFAULT_RESERVE_LOCK_CLEARED_BUILDINGS } else { [_logic, "reserveLockClearedBuildings", DEFAULT_RESERVE_LOCK_CLEARED_BUILDINGS] call ALIVE_fnc_OPCOMPlacementDefault } };
    };
    // Return whether empty reserve vehicles are locked until activation ("1"/"0")
    case "reserveEmptyVehicleLocked": {
        _result = [_logic,_operation,_args,""] call ALIVE_fnc_OOsimpleOperation; if ((format ["%1", _result]) == "") then { _result = if (isNil "ALIVE_fnc_OPCOMPlacementDefault") then { DEFAULT_RESERVE_EMPTY_VEHICLE_LOCKED } else { [_logic, "reserveEmptyVehicleLocked", DEFAULT_RESERVE_EMPTY_VEHICLE_LOCKED] call ALIVE_fnc_OPCOMPlacementDefault } };
    };
    // Return how to handle reserve crews whose linked vehicle was destroyed
    // ("SpawnAsInfantry" / "Drop")
    case "reserveOrphanCrewBehaviour": {
        _result = [_logic,_operation,_args,""] call ALIVE_fnc_OOsimpleOperation; if ((format ["%1", _result]) == "") then { _result = if (isNil "ALIVE_fnc_OPCOMPlacementDefault") then { DEFAULT_RESERVE_ORPHAN_CREW_BEHAVIOUR } else { [_logic, "reserveOrphanCrewBehaviour", DEFAULT_RESERVE_ORPHAN_CREW_BEHAVIOUR] call ALIVE_fnc_OPCOMPlacementDefault } };
    };
    // Groups at Camps and Fieldworks (#1175): the most groups one random camp or fieldwork objective holds, its
    // garrison included. Blank, the default, places them as at any other objective
    case "smallObjectiveGroups": {
        _result = [_logic,_operation,_args,""] call ALIVE_fnc_OOsimpleOperation;
    };
    // Groups by Objective Size (#1218): true shares the groups out by objective size; false, the default, evenly
    case "groupsByObjectiveSize": {
        _result = [_logic,_operation,_args,true] call ALIVE_fnc_OOsimpleOperation;
    };
    // Camp Distance from Objectives (#1194), metres. Blank, the default, keeps the random camps spacing from military objectives
    case "campObjectiveDistance": {
        _result = [_logic,_operation,_args,""] call ALIVE_fnc_OOsimpleOperation;
    };
    // Return the random camps. Eden stores a number since the setting became a typed number
    // (#1083), and text in missions saved before it; both are settled on the text the default is,
    // or the accessor swaps a number for "0" and no camps are placed.
    case "randomCamps": {
        if (_args isEqualTo objNull) then { _args = _logic getVariable ["randomCamps", DEFAULT_RANDOMCAMPS] };
        if (_args isEqualType 0) then { _args = str _args };
        _result = [_logic,_operation,_args,DEFAULT_RANDOMCAMPS] call ALIVE_fnc_OOsimpleOperation;
    };

    // Where Random Camps come from: "all" (the mission's and ALiVE's) or "mission" (the mission's own only)
    case "campSource": {
        _result = [_logic,_operation,_args,DEFAULT_CAMP_SOURCE] call ALIVE_fnc_OOsimpleOperation;
    };

    // Return placement setting
    case "withPlacement": {
        if (isnil "_args" || {isnull _args}) then {
            _args = _logic getvariable ["withPlacement",DEFAULT_WITH_PLACEMENT];
        };

        if (isnil "_args") exitwith {_result = DEFAULT_WITH_PLACEMENT};

        // "units" is Placement Only (#1026): units are placed, but no AI Commander synced to this
        // module is given its objectives. The value turns into true below, so it is marked apart.
        if (_args isEqualTo "units") then {_logic setVariable ["ALiVE_placementOnly", true, true]};
        if (_args isEqualType "") then {_args = (_args in ["true", "units"])};
        if (_args isEqualTo true) then {_args = _args};

        _result = [_logic,_operation,_args,DEFAULT_WITH_PLACEMENT] call ALIVE_fnc_OOsimpleOperation;
    };

    // Return the objectives as an array of clusters
    case "objectives": {
        _result = [_logic,_operation,_args,DEFAULT_OBJECTIVES] call ALIVE_fnc_OOsimpleOperation;
    };
    // Return the land objectives as an array of clusters
    case "objectivesLand": {
        _result = [_logic,_operation,_args,DEFAULT_OBJECTIVES] call ALIVE_fnc_OOsimpleOperation;
    };
    // Return the HQ objectives as an array of clusters
    case "objectivesHQ": {
        _result = [_logic,_operation,_args,DEFAULT_OBJECTIVES_HQ] call ALIVE_fnc_OOsimpleOperation;
    };
    // Return the AIR objectives as an array of clusters
    case "objectivesAir": {
        _result = [_logic,_operation,_args,DEFAULT_OBJECTIVES_AIR] call ALIVE_fnc_OOsimpleOperation;
    };
    // Return the Heli objectives as an array of clusters
    case "objectivesHeli": {
        _result = [_logic,_operation,_args,DEFAULT_OBJECTIVES_HELI] call ALIVE_fnc_OOsimpleOperation;
    };
    // Return the Vehicle objectives as an array of clusters
    case "objectivesVehicle": {
        _result = [_logic,_operation,_args,DEFAULT_OBJECTIVES_VEHICLE] call ALIVE_fnc_OOsimpleOperation;
    };
    // Return the HQ Building
    case "HQBuilding": {
        _result = [_logic,_operation,_args,DEFAULT_HQ_BUILDING] call ALIVE_fnc_OOsimpleOperation;
    };
    // Return the Field HQ Building
    case "FieldHQBuilding": {
        _result = [_logic,_operation,_args,DEFAULT_HQ_BUILDING] call ALIVE_fnc_OOsimpleOperation;
    };
    // Return the HQ Cluster
    case "HQCluster": {
        _result = [_logic,_operation,_args,DEFAULT_HQ_CLUSTER] call ALIVE_fnc_OOsimpleOperation;
    };
    // Main process
    case "init": {

        // Put the module's own areas out of sight on every machine that has a screen.
        //
        // This used to sit in the branch below that only runs when the machine is NOT the
        // server, which is fine on a dedicated server but wrong everywhere else: in single
        // player, and on a listen server the host is playing on, the player's machine IS the
        // server, so that branch never ran and the areas stayed painted across the map for
        // the whole mission.
        //
        // Both settings are read through the module rather than straight off it. Straight off it
        // they are still the comma separated text the mission maker typed, and it is the read
        // that turns them into the list of marker names wanted here. Reading a second time
        // returns the same list, so the branches below are unaffected.
        if (hasInterface) then {
            private _taorAreas      = [_logic, "taor",      _logic getVariable ["taor",      DEFAULT_TAOR]] call MAINCLASS;
            private _blacklistAreas = [_logic, "blacklist", _logic getVariable ["blacklist", DEFAULT_TAOR]] call MAINCLASS;
            if (_taorAreas isEqualType []) then {{_x setMarkerAlpha 0} forEach _taorAreas};
            if (_blacklistAreas isEqualType []) then {{_x setMarkerAlpha 0} forEach _blacklistAreas};
        };

        if (isServer) then {
            // if server, initialise module game logic
            _logic setVariable ["super", SUPERCLASS];
            _logic setVariable ["class", MAINCLASS];
            _logic setVariable ["moduleType", "ALIVE_MP"];
            _logic setVariable ["startupComplete", false];
            TRACE_1("After module init",_logic);

            [_logic, "taor", _logic getVariable ["taor", DEFAULT_TAOR]] call MAINCLASS;
            [_logic, "blacklist", _logic getVariable ["blacklist", DEFAULT_TAOR]] call MAINCLASS;

            if !(["ALiVE_sys_profile"] call ALiVE_fnc_isModuleAvailable) exitwith {
                ["Profile System module not placed! Exiting..."] call ALiVE_fnc_DumpR;
                _logic setVariable ["startupComplete", true];
            };

            private _mpStartupScopeName = format ["ALiVE MP startup: %1 / %2", _logic, [_logic, "faction"] call MAINCLASS];
            PROFILE_SCOPE(MPSTARTUP, _mpStartupScopeName)
            PROFILE_SCOPE(MPPROFILEWAIT, "ALiVE MP startup: wait for profile system")
            waituntil {!(isnil "ALiVE_ProfileHandler") && {[ALiVE_ProfileSystem,"startupComplete",false] call ALIVE_fnc_hashGet}};
            PROFILE_SCOPE_END(MPPROFILEWAIT)

            // CBA_fnc_directCall executes unscheduled. Immediate mode builds and publishes
            // every airfield before returning, without waiting for frame handlers.
            PROFILE_SCOPE(MPAIRSIDEREADY, "ALiVE MP startup: prepare airside cache")
            if (!(missionNamespace getVariable ["ALiVE_airsideCacheReady", false])
                && {!isNil "ALiVE_fnc_buildAirsideCache"}) then {
                [{
                    if (!(missionNamespace getVariable ["ALiVE_airsideCacheReady", false])
                        && {isNil "ALiVE_airsideCacheBuilding"}) then {
                        [true] call ALiVE_fnc_buildAirsideCache;
                    };
                }, []] call CBA_fnc_directCall;
            };
            PROFILE_SCOPE_END(MPAIRSIDEREADY)

            PROFILE_SCOPE(MPSTATICOVERRIDES, "ALiVE MP startup: custom static data")
            // Apply per-faction custom-class overrides to the static-data
            // registries. Each attribute is a canonical string in the
            // FACTION1=class1,class2;FACTION2=class3 form (see
            // fnc_resolveFactionStaticChoice for the parser). Mode toggles
            // between full replace (default; matches the legacy init.sqf
            // hashSet override pattern) and append (extend stock factions
            // with mod classes without dropping existing entries).
            private _customMode = _logic getVariable ["customStaticDataMode", "REPLACE"];
            private _customSupports = _logic getVariable ["customSupports", ""];
            private _customSupplies = _logic getVariable ["customSupplies", ""];
            private _touchedSupports = [_customSupports, ALIVE_factionDefaultSupports, _customMode] call ALIVE_fnc_resolveFactionStaticChoice;
            private _touchedSupplies = [_customSupplies, ALIVE_factionDefaultSupplies, _customMode] call ALIVE_fnc_resolveFactionStaticChoice;
            private _mpDebug = _logic getVariable ["debug", false];
            if (_mpDebug isEqualType "" && {_mpDebug == "true"}) then { _mpDebug = true };
            if (_mpDebug isEqualTo true) then {
                ["MP - Custom static data: mode=%1 supportsTouched=%2 suppliesTouched=%3",
                    _customMode, _touchedSupports, _touchedSupplies] call ALiVE_fnc_dump;
            };
            PROFILE_SCOPE_END(MPSTATICOVERRIDES)


            waituntil {!(isnil "ALIVE_profileSystemInit")};
            [_logic,"start"] call MAINCLASS;

            PROFILE_SCOPE_END(MPSTARTUP)

        } else {
            [_logic, "taor", _logic getVariable ["taor", DEFAULT_TAOR]] call MAINCLASS;
            [_logic, "blacklist", _logic getVariable ["blacklist", DEFAULT_TAOR]] call MAINCLASS;
        };
    };

    case "start": {
        if (isServer) then {

            private ["_placement","_worldName","_file","_clusters","_cluster","_taor","_taorClusters","_blacklist",
            "_sizeFilter","_priorityFilter","_blacklistClusters","_center","_error"];

            private _debug = [_logic, "debug"] call MAINCLASS;
            private _faction = [_logic, "faction"] call MAINCLASS;
            private _onEachSpawn = [_logic, "onEachSpawn"] call MAINCLASS;
            private _onEachSpawnOnce = [_logic, "onEachSpawnOnce"] call MAINCLASS;

            if (_debug) then {
                ["----------------------------------------------------------------------------------------"] call ALIVE_fnc_dump;
                ["MP - Startup"] call ALiVE_fnc_dump;
            };

            [_logic,"loadMilClusters"] call MAINCLASS;

            PROFILE_SCOPE(MPINDEXWAIT, "ALiVE MP startup: wait for cluster index and profile system")
            //waituntil {!(isnil "ALIVE_profileSystemInit")};
            PROFILE_SCOPE_END(MPINDEXWAIT)

            // instantiate static vehicle position data
            [{
                [] call ALIVE_fnc_groupGenerateConfigData;
            }] call CBA_fnc_directCall;

            //Only spawn warning on version mismatch since map index changes were reduced
            //uncomment //_error = true; below for exit
            _error = false;
            if !(isNil "ALIVE_clusterBuild") then {
                private ["_clusterVersion","_clusterBuild","_clusterType","_version","_build","_message"];

                _clusterVersion = ALIVE_clusterBuild select 2;
                _clusterBuild = ALIVE_clusterBuild select 3;
                _clusterType = ALIVE_clusterBuild select 4;
                _version = productVersion select 2;
                _build = productVersion select 3;

                if !(_clusterType == 'Stable') then {
                    _message = "Warning ALiVE requires the STABLE game build";
                    [_message] call ALIVE_fnc_dump;
                    //_error = true;
                };

                // Only the game version is compared. A hotfix (2.22.154045 to 2.22.154089) changes the
                // build number alone, and the cluster data still fits, so it no longer warns (Jman).
                if !(_clusterVersion == _version) then {
                    _message = format["Warning: This version of ALiVE is build for A3 version: %1.%2. The server is running version: %3.%4. Please contact your server administrator and update to the latest ALiVE release version.",_clusterVersion, _clusterBuild, _version, _build];
                    [_message] call ALIVE_fnc_dump;
                    //_error = true;
                };
            };

            if !(_error) then {
                PROFILE_SCOPE(MPCLUSTERS, "ALiVE MP startup: gather and filter clusters")
                _placement = [_logic,"withPlacement"] call MAINCLASS;
                _taor = [_logic,"taor"] call MAINCLASS;
                _blacklist = [_logic,"blacklist"] call MAINCLASS;
                _sizeFilter = parseNumber ([_logic,"sizeFilter"] call MAINCLASS);
                // Objective size by Buildings (#1267): the same choices count buildings. Military objectives are 100-199 m
                // across on most maps, so radius sorts them hardly at all, while the building count runs from 1 to 60:
                // small, medium and large become 3, 6 and 10 buildings (on Altis, Takistan, Tanoa, Malden and Chernarus
                // about a third, a sixth and a twelfth of the objectives have that many)
                private _sizeByBuildings = (toUpper format ["%1", [_logic,"sizeFilterBy"] call MAINCLASS]) == "BUILDINGS";
                if (_sizeByBuildings && {_sizeFilter != 0}) then {
                    private _bld = switch (abs _sizeFilter) do { case 100: {3}; case 200: {6}; case 300: {10}; default {round ((abs _sizeFilter) / 30) max 1} };
                    _sizeFilter = _bld * ([1, -1] select (_sizeFilter < 0));
                };
                _priorityFilter = parseNumber ([_logic,"priorityFilter"] call MAINCLASS);
                _randomCampsMil = (parseNumber format ["%1", [_logic,"randomCamps"] call MAINCLASS]) max 0;

                // A name that matches no marker is dropped, and with every TAOR name wrong the
                // module places over the whole map, so say which names went.
                private _taorMissing = _taor select { !([_x] call ALIVE_fnc_markerExists) };
                private _blacklistMissing = _blacklist select { !([_x] call ALIVE_fnc_markerExists) };
                _taor = _taor select { [_x] call ALIVE_fnc_markerExists };
                _blacklist = _blacklist select { [_x] call ALIVE_fnc_markerExists };
                if !(_taorMissing isEqualTo []) then {
                    ["MP - TAOR marker(s) %1 not found, ignored%2", _taorMissing, ["", ". No TAOR marker is left, so this module places over the whole map"] select (_taor isEqualTo [])] call ALiVE_fnc_dump;
                };
                if !(_blacklistMissing isEqualTo []) then {
                    ["MP - Blacklist marker(s) %1 not found, ignored", _blacklistMissing] call ALiVE_fnc_dump;
                };

                private ["_HQClusters","_landClusters","_airClusters","_heliClusters","_vehicleClusters"];

                _clusters = ALIVE_clustersMil select 2;

                _HQClusters = DEFAULT_OBJECTIVES_HQ;
                _airClusters = DEFAULT_OBJECTIVES_AIR;
                _heliClusters = DEFAULT_OBJECTIVES_HELI;
                _landClusters = DEFAULT_OBJECTIVES_LAND;

                if (_randomCampsMil > 0) then {
                    private _campGapTyped = format ["%1", [_logic, "campObjectiveDistance"] call MAINCLASS];
                    private _campObjectiveGap = if (_campGapTyped == "") then { -1 } else { (parseNumber _campGapTyped) max 0 };
                    [_logic,"loadMilLandClusters", [_randomCampsMil, _clusters, _campObjectiveGap]] call MAINCLASS;

                    PROFILE_SCOPE(MPCAMPFILTER, "ALiVE MP startup: filter and copy camp clusters")

                    _landClusters = ALIVE_clustersMilLand select 2;
                    PROFILE_SCOPE(MPCAMPTAOR, "ALiVE MP startup: camp TAOR filtering")
                    _landClusters = [_landClusters, _taor] call ALIVE_fnc_clustersInsideMarker;
                    PROFILE_SCOPE_END(MPCAMPTAOR)
                    PROFILE_SCOPE(MPCAMPBLACKLIST, "ALiVE MP startup: camp blacklist filtering")
                    _landClusters = [_landClusters, _blacklist] call ALIVE_fnc_clustersOutsideMarker;
                    PROFILE_SCOPE_END(MPCAMPBLACKLIST)

                    // Take our own copy, as every other cluster list here already does.
                    //
                    // The camp list is worked out once and handed to every placement module on
                    // the mission, and this was the only one of the five not copied first. The
                    // marker filters above hand back the same cluster objects either way, so on
                    // a two-faction mission both modules were writing camp positions, seat
                    // counts and reserve pools onto one shared set. Whichever ran second wiped
                    // the first one's reserves and pointed the camps at itself, so one side's
                    // garrisons were drawn from the other side's pool.
                    //
                    // The filter arguments are deliberately ones that cannot exclude anything.
                    // Camps are not subject to the size and priority settings that apply to
                    // military objectives, so passing those would quietly change which camps
                    // are eligible. A size filter of 0 is the only value that can exclude
                    // nothing, because copyClusters reads a negative one as an upper bound
                    // rather than a lower one. Priority is documented as any integer, so its
                    // floor is set far below any real value rather than at zero, which would
                    // drop a cluster somebody had deliberately given a negative one.
                    PROFILE_SCOPE(MPCAMPCOPY, "ALiVE MP startup: camp cluster copying")
                    _landClusters = [_landClusters, 0, -999999] call ALIVE_fnc_copyClusters;
                    // marked for the Groups at Camps and Fieldworks cap (#1175)
                    { [_x, "smallObjective", true] call ALIVE_fnc_hashSet } forEach _landClusters;
                    PROFILE_SCOPE_END(MPCAMPCOPY)
                    PROFILE_SCOPE_END(MPCAMPFILTER)
                };

                // Fieldworks: trenches, bunkers and the like the terrain's index lists (an ALiVE 3 index, v3.1 on).
                // The preset gives four values, and each setting under it overrides one when filled in. Each preset
                // includes the one before it. Ignore with nothing overridden changes nothing here or in any garrison.
                private _fwUse = toUpper ([_logic, "fieldworkUse"] call MAINCLASS);
                (switch (_fwUse) do {
                    case "GARRISON": {[true, 0, 0, 0]};
                    case "STRENGTHEN": {[true, 5, 40, 0]};
                    case "OWN": {[true, 5, 40, 25]};
                    default {[false, 0, 0, 0]};
                }) params ["_fwGarrison", "_fwEach", "_fwMax", "_fwShare"];
                private _fwNumber = {
                    params ["_value", "_preset"];
                    if (_value isEqualType 0) exitWith {_value};
                    if (_value isEqualType "" && {_value != ""}) exitWith {parseNumber _value};
                    _preset
                };
                private _fwSetting = [_logic, "fieldworkGarrison"] call MAINCLASS;
                if (_fwSetting isEqualTo "1" || {_fwSetting isEqualTo "0"}) then { _fwGarrison = _fwSetting isEqualTo "1" };
                _fwEach = ([[_logic, "fieldworkPriority"] call MAINCLASS, _fwEach] call _fwNumber) max 0;
                // an HQ ranks 50, and a raised depot must never outrank it
                _fwMax = (([[_logic, "fieldworkPriorityMax"] call MAINCLASS, _fwMax] call _fwNumber) max 0) min 49;
                _fwShare = (([[_logic, "fieldworkObjectives"] call MAINCLASS, _fwShare] call _fwNumber) max 0) min 100;
                private _fwModels = missionNamespace getVariable ["ALIVE_militaryFieldworkBuildingTypes", []];
                if ((_fwGarrison || {_fwEach > 0} || {_fwShare > 0}) && {_fwModels isEqualTo []}) then {
                    ["MP %1 - Fieldworks set to %2, but the %3 index lists none (only an ALiVE 3 index, v3.1 or later, does): carrying on without them", _faction, _fwUse, worldName] call ALiVE_fnc_dump;
                    _fwGarrison = false;
                    _fwEach = 0;
                    _fwShare = 0;
                };
                // read by every garrison this module orders, reserves included
                _logic setVariable ["ALiVE_fieldworkGarrison", _fwGarrison];

                private _fwRaise = _fwEach > 0 && {_fwMax > 0};

                PROFILE_SCOPE(MPMILFILTER, "ALiVE MP startup: filter military and special clusters")
                // With Strengthen on, priorities are raised before the priority filter, below, so a fortified
                // position can pass a filter its base rank would fail
                _clusters = [_clusters,_sizeFilter,[_priorityFilter, -999999] select _fwRaise, _sizeByBuildings] call ALIVE_fnc_copyClusters;
                _clusters = [_clusters, _taor] call ALIVE_fnc_clustersInsideMarker;
                _clusters = [_clusters, _blacklist] call ALIVE_fnc_clustersOutsideMarker;

                // Random Camps go on every flat, empty spot the spacing allows, so a big terrain that is mostly open
                // ground gets hundreds: Chernobyl is 30 km with 16 objectives and drew over 900 camps on High. Allow
                // twice the military objectives this module places on (at least 25), and never more than 50 on Low,
                // 100 on Medium or 200 on High. Altis keeps about the 200 it already had on High. Above the cap an
                // even share is kept, picked at random, so the camps still spread across the area.
                if (_randomCampsMil > 0) then {
                    private _campCap = ((2 * count _clusters) max 25) min ([200, 100, 50] select (if (_randomCampsMil >= 2500) then {2} else {[0, 1] select (_randomCampsMil >= 1500)}));
                    if (count _landClusters > _campCap) then {
                        ["ALiVE MP [%1] - Random Camps: %2 sites found, %3 kept (twice the %4 military objectives, at least 25)", _faction, count _landClusters, _campCap, count _clusters] call ALiVE_fnc_dump;
                        _landClusters = _landClusters call BIS_fnc_arrayShuffle;
                        _landClusters resize _campCap;
                    };
                };

                if (_fwRaise) then {
                    if (isNil "ALiVE_fieldworkModels") then { ALiVE_fieldworkModels = createHashMapFromArray (_fwModels apply {[toLower _x, true]}) };
                    // The index's fieldwork groups hold every fieldwork in a group of three or more, so counting those
                    // points is one engine call per objective. A clusters file without them falls back to a search.
                    // Loaded nodes are the buildings themselves; a node not yet resolved is still [id, position].
                    private _fwPoints = [];
                    if !(isNil "ALIVE_clustersMilFieldwork") then {
                        { { _fwPoints pushBack (if (_x isEqualType objNull) then {getPosATL _x} else {_x select 1}) } forEach ([_x, "nodes", []] call ALIVE_fnc_hashGet) } forEach (ALIVE_clustersMilFieldwork select 2);
                    };
                    private _raised = 0;
                    {
                        private _cluster = _x;
                        // plain military objectives only: an airfield, a helipad or an HQ keeps the rank it has
                        if (([_cluster, "priority", 0] call ALIVE_fnc_hashGet) isEqualTo 0) then {
                            private _centre = [_cluster, "center"] call ALIVE_fnc_hashGet;
                            private _reach = ([_cluster, "size", 0] call ALIVE_fnc_hashGet) max 50;
                            private _found = if (_fwPoints isEqualTo []) then {
                                {
                                    ((toLower ((getModelInfo _x) select 1)) in ALiVE_fieldworkModels) && {!((_x buildingPos 0) isEqualTo [0,0,0])}
                                } count (nearestObjects [_centre, ["House","Building"], _reach])
                            } else {
                                count (_fwPoints inAreaArray [_centre, _reach, _reach, 0, false])
                            };
                            if (_found > 0) then {
                                [_cluster, "priority", (_found * _fwEach) min _fwMax] call ALIVE_fnc_hashSet;
                                _raised = _raised + 1;
                            };
                        };
                    } forEach _clusters;
                    private _before = count _clusters;
                    _clusters = _clusters select { ([_x, "priority", 0] call ALIVE_fnc_hashGet) >= _priorityFilter };
                    ["MP %1 - Fieldworks raised the priority of %2 of %3 military objectives; %4 pass the priority filter of %5", _faction, _raised, _before, count _clusters, _priorityFilter] call ALiVE_fnc_dump;
                };

                if (_fwShare > 0) then {
                    if (isNil "ALIVE_clustersMilFieldwork") then {
                        ["MP %1 - Fieldworks set to %2, but the %3 clusters file has no fieldwork groups (an index made before v3.1): no fieldwork objectives", _faction, _fwUse, worldName] call ALiVE_fnc_dump;
                    } else {
                        private _fwClusters = ALIVE_clustersMilFieldwork select 2;
                        _fwClusters = [_fwClusters, _sizeFilter, -999999, _sizeByBuildings] call ALIVE_fnc_copyClusters;
                        // A group ranks as Strengthen would rank it: the priority per fieldwork, up to the limit, then the
                        // same priority filter as every other objective
                        if (_fwRaise) then { { [_x, "priority", ((count ([_x, "nodes", []] call ALIVE_fnc_hashGet)) * _fwEach) min _fwMax] call ALIVE_fnc_hashSet } forEach _fwClusters };
                        _fwClusters = _fwClusters select { ([_x, "priority", 0] call ALIVE_fnc_hashGet) >= _priorityFilter };
                        _fwClusters = [_fwClusters, _taor] call ALIVE_fnc_clustersInsideMarker;
                        _fwClusters = [_fwClusters, _blacklist] call ALIVE_fnc_clustersOutsideMarker;
                        // none where an objective already stands
                        _fwClusters = _fwClusters select {
                            private _centre = [_x, "center"] call ALIVE_fnc_hashGet;
                            (_clusters findIf { (_centre distance2D ([_x, "center"] call ALIVE_fnc_hashGet)) < ([_x, "size", 0] call ALIVE_fnc_hashGet) }) == -1
                        };
                        // Largest groups first, and no more than the share allows: every objective takes an equal part
                        // of the module's forces, so each one added thins the garrisons everywhere else
                        _fwClusters = [_fwClusters, [], { count ([_x, "nodes", []] call ALIVE_fnc_hashGet) }, "DESCEND"] call BIS_fnc_sortBy;
                        private _fwRoom = (ceil ((count _clusters) * _fwShare / 100)) max 1;
                        if (count _fwClusters > _fwRoom) then { _fwClusters resize _fwRoom };
                        ["MP %1 - Fieldworks added %2 objectives, up to %3 percent of %4", _faction, count _fwClusters, _fwShare, count _clusters] call ALiVE_fnc_dump;
                        { [_x, "smallObjective", true] call ALIVE_fnc_hashSet } forEach _fwClusters;   // the camp cap (#1175)
                        _clusters = _clusters + _fwClusters;
                    };
                };

                {
                    [_x,"debug", [_logic, "debug"] call MAINCLASS] call ALIVE_fnc_cluster;
                } forEach (_clusters + _landClusters);

                // store the clusters on the logic
                [_logic,"objectives", _clusters + _landclusters] call MAINCLASS;


                //Move on to special objectives
                if !(isnil "ALIVE_clustersMilHQ") then {
                    _HQClusters = ALIVE_clustersMilHQ select 2;
                    _HQClusters = [_HQClusters,_sizeFilter,_priorityFilter, _sizeByBuildings] call ALIVE_fnc_copyClusters;
                    _HQClusters = [_HQClusters, _taor] call ALIVE_fnc_clustersInsideMarker;
                    _HQClusters = [_HQClusters, _blacklist] call ALIVE_fnc_clustersOutsideMarker;
                };

                if !(isnil "ALIVE_clustersMilAir") then {
                    _airClusters = ALIVE_clustersMilAir select 2;
                    _airClusters = [_airClusters,_sizeFilter,_priorityFilter, _sizeByBuildings] call ALIVE_fnc_copyClusters;
                    _airClusters = [_airClusters, _taor] call ALIVE_fnc_clustersInsideMarker;
                    _airClusters = [_airClusters, _blacklist] call ALIVE_fnc_clustersOutsideMarker;
                };

                if !(isnil "ALIVE_clustersMilHeli") then {
                    _heliClusters = ALIVE_clustersMilHeli select 2;
                    _heliClusters = [_heliClusters,_sizeFilter,_priorityFilter, _sizeByBuildings] call ALIVE_fnc_copyClusters;
                    _heliClusters = [_heliClusters, _taor] call ALIVE_fnc_clustersInsideMarker;
                    _heliClusters = [_heliClusters, _blacklist] call ALIVE_fnc_clustersOutsideMarker;
                };

                [_logic, "objectivesLand", _landClusters] call MAINCLASS;
                PROFILE_SCOPE_END(MPMILFILTER)
                PROFILE_SCOPE_END(MPCLUSTERS)
                [_logic,"objectivesHQ", _HQClusters] call MAINCLASS;
                [_logic,"objectivesAir", _airClusters] call MAINCLASS;
                [_logic,"objectivesHeli", _heliClusters] call MAINCLASS;

                if(_debug) then {
                    ["MP %1 - Startup completed", _faction] call ALiVE_fnc_dump;
                    ["MP %2 - Count clusters %1",count _clusters, _faction] call ALiVE_fnc_dump;
                    ["MP %2 - Count HQ clusters %1",count _HQClusters, _faction] call ALiVE_fnc_dump;
                    ["MP %2 - Count land clusters %1",count _landClusters, _faction] call ALiVE_fnc_dump;
                    ["MP %2 - Count air clusters %1",count _airClusters, _faction] call ALiVE_fnc_dump;
                    ["MP %2 - Count heli clusters %1",count _heliClusters, _faction] call ALiVE_fnc_dump;
                };

                if (_placement) then {
                    // Random camps count: a TAOR with no military locations but camp sites still places its forces at the
                    // camps. Placement was skipped here while the camp sites stayed on as the commander's objectives, so
                    // they showed on the map with nothing built and no one there (Spicy, #1184)
                    if (count _clusters > 0 || {count _landClusters > 0}) then {
                        PROFILE_SCOPE(MPPLACEMENTTOTAL, "ALiVE MP startup: complete placement operation")
                        [_logic,"placement"] call MAINCLASS;
                        PROFILE_SCOPE_END(MPPLACEMENTTOTAL)
                    } else{
                        ["MP [%1] - Warning: no military locations found inside the TAOR marker %2. Move or enlarge the marker. If the map has no military locations there, use the Military Placement (Cust. Obj.) module instead",_faction, _taor] call ALiVE_fnc_dumpR;

                        // set module as started
                        _logic setVariable ["startupComplete", true];
                    };
                } else {

                    if (_debug) then { ["MP - Objectives Only"] call ALiVE_fnc_dump };

                    // set module as started
                    _logic setVariable ["startupComplete", true];

                };
            } else {
                // errors
                _logic setVariable ["startupComplete", true];
            };
        };
    };

    case "loadMilClusters": {
        [{
            if (isNil "ALIVE_clustersMil" && isNil "ALIVE_loadedMilClusters") then {
                _worldName = toLower worldName;
                _file = format ["x\alive\addons\mil_placement\clusters\clusters.%1_mil.sqf", _worldName];

                ALIVE_loadedMilClusters = false;
                PROFILE_SCOPE(MPINDEXCOMPILE, "ALiVE MP startup: compile terrain cluster index")
                // A terrain with no ALiVE index has no file here. Reading it anyway left the objective lists
                // undefined, and placement then failed on an undefined variable and blamed the TAOR marker.
                // Start from empty lists instead and say why there is nothing to place on.
                if (fileExists _file) then {
                    call compile preprocessFileLineNumbers _file;
                } else {
                    { missionNamespace setVariable [_x, [] call ALIVE_fnc_hashCreate] } forEach ["ALIVE_clustersMil", "ALIVE_clustersMilHQ", "ALIVE_clustersMilAir", "ALIVE_clustersMilHeli"];
                    ["ALiVE MP - %1 has no ALiVE index, so Military Placement has no military objectives to place on. The Map Indexer module can make one.", worldName] call ALiVE_fnc_dump;
                };
                PROFILE_SCOPE_END(MPINDEXCOMPILE)
                // objectives made only of invisible helipads, away from any other military building, are left out
                [] call ALIVE_fnc_clustersDropStrayHelipads;
                ALIVE_loadedMilClusters = true;
            };
        }] call CBA_fnc_directCall;
    };

    case "loadMilLandClusters": {
        [{
            if (isnil "ALIVE_clustersMilLand") then {
                ALIVE_clustersMilLand = "loading";
                PROFILE_SCOPE(MPCAMPGENERATE, "ALiVE MP startup: generate camp clusters")

                _args params ["_randomCampsMil","_clusters",["_campObjectiveGap",-1]];

                private _campSpacingCenters = _clusters apply { [_x,"center", [0,0,0]] call ALiVE_fnc_HashGet };
                // Camp Distance from Objectives (#1194): with it set, camps keep that far from military objectives,
                // and from civilian ones (the civilian objectives when loaded, else the towns), while the random
                // camps spacing is kept between the camps themselves. The first module to make the camps sets it.
                private _campObjectiveCenters = [];
                if (_campObjectiveGap >= 0) then {
                    _campObjectiveCenters = +_campSpacingCenters;
                    _campSpacingCenters = [];
                    if (!isNil "ALIVE_clustersCiv" && {ALIVE_clustersCiv isEqualType []} && {count ALIVE_clustersCiv > 2}) then {
                        { _campObjectiveCenters pushBack ([_x,"center", [0,0,0]] call ALiVE_fnc_HashGet) } forEach ((ALIVE_clustersCiv select 2) select { _x isEqualType [] });
                    } else {
                        { _campObjectiveCenters pushBack (locationPosition _x) } forEach (nearestLocations [[worldSize / 2, worldSize / 2], ["NameVillage","NameCity","NameCityCapital"], worldSize]);
                    };
                    ["ALiVE MP - Random Camps keep %1 m from %2 objectives and %3 m apart", _campObjectiveGap, count _campObjectiveCenters, _randomCampsMil] call ALiVE_fnc_dump;
                };
                private _fnc_nearObjective = { params ["_p"]; _campObjectiveGap > 0 && {(_campObjectiveCenters findIf { (_x distance2D _p) < _campObjectiveGap }) > -1} };

                private _campClusters = [];
                private _sectors = [ALIVE_sectorGrid,"sectors"] call ALIVE_fnc_sectorGrid;

                // A world can be bigger than the terrain on it: Kunduz River fills 10 of its 20 km and the
                // rest is flat ground with nothing on it, level along a row or a column where the edge was
                // stretched out. Camps only go in a sector that holds roads, indexed objectives or real
                // ground, or in one beside it. A sector with no land height samples (open sea, or an old
                // index) keeps its own spots but vouches for nothing, and an index with no ground at all
                // keeps every sector, as before.
                private _fnc_anyIn = {
                    params ["_h"];
                    _h isEqualType [] && {count _h > 2} && {((_h select 2) findIf {_x isEqualType [] && {count _x > 0}}) > -1}
                };
                // 1 ground, 0 level, -1 no land samples
                private _fnc_groundState = {
                    params ["_data"];
                    if ([[_data, "roads", []] call ALIVE_fnc_hashGet] call _fnc_anyIn) exitWith {1};
                    if ([[_data, "clustersMil", []] call ALIVE_fnc_hashGet] call _fnc_anyIn) exitWith {1};
                    if ([[_data, "clustersCiv", []] call ALIVE_fnc_hashGet] call _fnc_anyIn) exitWith {1};
                    private _samples = [_data, "elevationSamplesLand", []] call ALIVE_fnc_hashGet;
                    if !(_samples isEqualType [] && {count _samples > 0}) exitWith {-1};
                    private _rows = createHashMap;
                    private _cols = createHashMap;
                    {
                        private _xy = _x select 0;
                        private _h = _x select 1;
                        private _r = _rows getOrDefault [_xy select 1, [_h, _h], true];
                        _r set [0, (_r select 0) min _h];
                        _r set [1, (_r select 1) max _h];
                        private _c = _cols getOrDefault [_xy select 0, [_h, _h], true];
                        _c set [0, (_c select 0) min _h];
                        _c set [1, (_c select 1) max _h];
                    } forEach _samples;
                    [0, 1] select (((values _rows) findIf {((_x select 1) - (_x select 0)) >= 0.05} > -1)
                        && {((values _cols) findIf {((_x select 1) - (_x select 0)) >= 0.05} > -1)})
                };
                private _ground = createHashMap;
                private _unknown = createHashMap;
                {
                    private _state = [[_x, "data", ["",[],[],nil]] call ALIVE_fnc_hashGet] call _fnc_groundState;
                    private _id = [_x, "id", ""] call ALIVE_fnc_hashGet;
                    if (_state == 1) then { _ground set [_id, true] };
                    if (_state == -1) then { _unknown set [_id, true] };
                } forEach _sectors;
                private _useGround = count _ground > 0;
                private _fnc_nearGround = {
                    params ["_id"];
                    (_id splitString "_") params [["_row", ""], ["_col", ""]];
                    private _r0 = parseNumber _row;
                    private _c0 = parseNumber _col;
                    private _near = false;
                    for "_dr" from -1 to 1 do {
                        for "_dc" from -1 to 1 do {
                            if ((format ["%1_%2", _r0 + _dr, _c0 + _dc]) in _ground) then { _near = true };
                        };
                    };
                    _near
                };
                private _offSectors = 0;
                private _offSpots = 0;

                {
                    private _sector = _x;

                    private _sectorData = [_sector,"data", ["",[],[],nil]] call ALIVE_fnc_hashGet;
                    private _flatEmpty = [_sectorData,"flatEmpty", []] call ALIVE_fnc_hashGet;
                    if (_useGround && {count _flatEmpty > 0}) then {
                        private _id = [_sector, "id", ""] call ALIVE_fnc_hashGet;
                        if (!(_id in _unknown) && {!([_id] call _fnc_nearGround)}) then {
                            _offSectors = _offSectors + 1;
                            _offSpots = _offSpots + count _flatEmpty;
                            _flatEmpty = [];
                        };
                    };

                    // Iterate every flat-empty position in this sector
                    // rather than using only the first. Each candidate
                    // is accepted as a Random Camp cluster centre only
                    // when no existing cluster (mil cluster OR a camp
                    // already added this run) sits within _randomCampsMil
                    // metres. Lets a populated sector contribute several
                    // camps; small/sparse sectors still cap at 0-1.
                    {
                        private _candidatePos = _x;

                        private _tooClose = ((_campSpacingCenters findIf {_x distance2D _candidatePos < _randomCampsMil}) > -1) || {[_candidatePos] call _fnc_nearObjective};
                        private _campCenter = [];
                        if (!_tooClose) then {
                            PROFILE_SCOPE(MPCAMPFLATAREA, "ALiVE MP camp generation: findFlatArea")
                            _campCenter = [_candidatePos, 500] call ALiVE_fnc_findFlatArea;
                            PROFILE_SCOPE_END(MPCAMPFLATAREA)
                            // Beyond the map edge is flat and empty to every search, so the flat-area search
                            // can carry a site off the map, and the camp's guards are scattered up to 100 m
                            // round this centre: on Rosche 21 of 249 sites started off the map and their
                            // groups were placed outside it. Keep the centre 150 m inside the edge, falling
                            // back to the flat spot the index found, and drop the site if that is no better.
                            private _fnc_inside = { params ["_p"]; private _m = 150; ((_p select 0) > _m) && {(_p select 0) < worldSize - _m} && {(_p select 1) > _m} && {(_p select 1) < worldSize - _m} };
                            if !([_campCenter] call _fnc_inside) then { _campCenter = _candidatePos };
                            _tooClose = !([_campCenter] call _fnc_inside);
                            // The flat-area search can move the site up to 500 m, so the spacing is
                            // checked again where it ended up: two sites 476 m apart passed (#1190).
                            if (!_tooClose) then {
                                _tooClose = ((_campSpacingCenters findIf {_x distance2D _campCenter < _randomCampsMil}) > -1) || {[_campCenter] call _fnc_nearObjective};
                            };
                        };
                        if (!_tooClose) then {
                            private _campId = format["c_%1_%2", floor (_campCenter select 0), floor (_campCenter select 1)];

                            private _campCluster = [nil, "create"] call ALIVE_fnc_cluster;
                            PROFILE_SCOPE(MPCAMPSTATICNODES, "ALiVE MP camp generation: nearest static objects")
                            private _campNodes = nearestObjects [_campCenter, ["static"], 50];
                            PROFILE_SCOPE_END(MPCAMPSTATICNODES)
                            [_campCluster, [
                                ["nodes", _campNodes],
                                ["clusterID", _campId],
                                ["center", _campCenter],
                                ["size", 100],
                                ["type", "MIL"],
                                ["priority", 100]
                            ]] call ALiVE_fnc_hashSetMany;

                            _campClusters pushback [_campId, _campCluster];
                            _campSpacingCenters pushBack _campCenter;
                        };
                    } foreach _flatEmpty;
                } foreach _sectors;

                if (_offSectors > 0) then {
                    ["ALiVE MP - Random Camps left out %1 sectors (%2 spots) with no roads, objectives or ground: the world there is bigger than the terrain", _offSectors, _offSpots] call ALiVE_fnc_dump;
                };

                ALIVE_clustersMilLand = [_campClusters] call ALiVE_fnc_HashCreate;
                PROFILE_SCOPE_END(MPCAMPGENERATE)
            };
        }] call CBA_fnc_directCall;
    };

    // Placement
    case "placement": {
        if (isServer) then {
            PROFILE_SCOPE(MPPLACEMENTSETUP, "ALiVE MP startup: placement settings and static data")
            private ["_debug","_clusters","_cluster","_HQClusters","_airClusters","_heliClusters","_vehicleClusters",
            "_countHQClusters","_countAirClusters","_countHeliClusters","_size","_type","_faction","_ambientVehicleAmount",
            "_placeHelis","_placePlanes","_placeArtillery","_placeSupplies","_factionConfig","_factionSideNumber","_side","_countProfiles","_vehicleClass",
            "_position","_direction","_unitBlackist","_vehicleBlacklist","_groupBlacklist","_heliClasses","_nodes",
            "_airClasses","_node","_buildings","_customInfantryCount","_customMotorisedCount","_customMechanisedCount",
            "_customArmourCount","_customSpecOpsCount","_countVehicleClusters","_createHQ","_createFieldHQ","_file",
            "_aaCount","_aaBehaviour","_aaClasses"];

            // The HQ and Field HQ garrisons below are placed from this case, which is a
            // different scope from the guard garrisons, so the setting is resolved again
            // here. These two run first and claim an objective best building, so leaving
            // them out meant the setting could never reach the HQ at all.
            private _preferredGarrisonPositions = [_logic,"preferredGarrisonPositions"] call MAINCLASS;
            if (isNil "_preferredGarrisonPositions" || {!(_preferredGarrisonPositions isEqualType "")}) then { _preferredGarrisonPositions = "" };

            // Where a Random Camp or the Field HQ may go: inside the TAOR when there is one, and
            // outside every blacklist marker. Only the cluster a search starts from was checked,
            // and the search for clear ground goes up to 800 m from it.
            private _placeTaor = ([_logic, "taor"] call MAINCLASS) select { [_x] call ALIVE_fnc_markerExists };
            private _placeBlacklist = ([_logic, "blacklist"] call MAINCLASS) select { [_x] call ALIVE_fnc_markerExists };
            private _fnc_inPlacementArea = {
                params ["_p"];
                (_placeTaor isEqualTo [] || {(_placeTaor findIf { _p inArea _x }) > -1}) && {(_placeBlacklist findIf { _p inArea _x }) < 0}
            };

            // What the HQ posts below pass for building patrol. Bounded to at least one so a
            // mission that changed nothing is unaffected: the setting defaults to fifty, and fifty
            // bounded to one is the single man these thirty metre posts have always had. Set it to
            // None and they hold the post instead, with nobody wandering, which is what the setting
            // says and what these guards were placed to do (#1017).
            private _hqGuardPatrolPercentage = (parseNumber ([_logic,"guardPatrolPercentage"] call MAINCLASS)) min 1;


            _debug = [_logic,"debug"] call MAINCLASS;

            if (_debug) then {
                ["----------------------------------------------------------------------------------------"] call ALIVE_fnc_dump;
                ["MP - Placement"] call ALiVE_fnc_dump;
            };

            _clusters = [_logic,"objectives"] call MAINCLASS;
            _LandClusters = [_logic,"objectivesLand"] call MAINCLASS;
            _HQClusters = [_logic,"objectivesHQ"] call MAINCLASS;
            _airClusters = [_logic,"objectivesAir"] call MAINCLASS;
            _heliClusters = [_logic,"objectivesHeli"] call MAINCLASS;
            _vehicleClusters = [_logic,"objectivesVehicle"] call MAINCLASS;


            _customInfantryCount = [_logic,"customInfantryCount"] call MAINCLASS;
            _customMotorisedCount = [_logic,"customMotorisedCount"] call MAINCLASS;
            _customMechanisedCount = [_logic,"customMechanisedCount"] call MAINCLASS;
            _customArmourCount = [_logic,"customArmourCount"] call MAINCLASS;
            _customSpecOpsCount = [_logic,"customSpecOpsCount"] call MAINCLASS;

            // A count box holding something that isn't a number counts as 0: say so, rather than place
            // nothing without a word.
            {
                _x params ["_box", "_text"];
                if (_text isEqualType "" && {((toArray _text) findIf {!(_x in [32, 45, 46] || {_x >= 48 && {_x <= 57}})}) > -1}) then {
                    ["MP - the %1 count box holds ""%2"", which isn't a number, so it counts as 0", _box, _text] call ALiVE_fnc_dump;
                };
            } forEach [["infantry", [_logic, "customInfantryCount"] call MAINCLASS], ["motorised", [_logic, "customMotorisedCount"] call MAINCLASS], ["mechanised", [_logic, "customMechanisedCount"] call MAINCLASS], ["armour", [_logic, "customArmourCount"] call MAINCLASS], ["spec ops", [_logic, "customSpecOpsCount"] call MAINCLASS]];
            _customInfantryCount = if (_customInfantryCount == "") then { 666 } else { parseNumber _customInfantryCount };
            _customMotorisedCount = if (_customMotorisedCount == "") then { 666 } else { parseNumber _customMotorisedCount };
            _customMechanisedCount = if (_customMechanisedCount == "") then { 666 } else { parseNumber _customMechanisedCount };
            _customArmourCount = if (_customArmourCount == "") then { 666 } else { parseNumber _customArmourCount };
            _customSpecOpsCount = if (_customSpecOpsCount == "") then { 666 } else { parseNumber _customSpecOpsCount };

            // AA placement attrs. aaCount Edit defaults to "0" - no AA
            // spawned unless explicitly raised. aaBehaviour Combo defaults
            // to "static" (OPCOM no-reposition tag). aaClasses CSV from the
            // AA picker, falls back to ALIVE_factionDefaultAA hash at spawn
            // time when empty.
            _aaCount = [_logic, "aaCount"] call MAINCLASS;
            if(_aaCount == "") then {
                _aaCount = 0;
            } else {
                _aaCount = parseNumber _aaCount;
            };
            _aaBehaviour = [_logic, "aaBehaviour"] call MAINCLASS;
            if(_aaBehaviour == "") then { _aaBehaviour = "static" };
            _aaClasses = [_logic, "aaClasses"] call MAINCLASS;

            _countHQClusters = count _HQClusters;
            _countAirClusters = count _airClusters;
            _countHeliClusters = count _heliClusters;
            _countVehicleClusters = count _vehicleClusters;

            _size = parseNumber([_logic, "size"] call MAINCLASS);
            _type = [_logic, "type"] call MAINCLASS;
            _faction = [_logic, "faction"] call MAINCLASS;
            _ambientVehicleAmount = parseNumber([_logic, "ambientVehicleAmount"] call MAINCLASS);
            _createHQ = [_logic, "createHQ"] call MAINCLASS;
            _createFieldHQ = [_logic, "createFieldHQ"] call MAINCLASS;

            _placeHelis = [_logic, "placeHelis"] call MAINCLASS;
            _placePlanes = [_logic, "placePlanes"] call MAINCLASS;
            _placeArtillery = [_logic, "placeArtillery"] call MAINCLASS;
            _placeSupplies = [_logic, "placeSupplies"] call MAINCLASS;
            private _garrisonCompositions = ([_logic, "garrisonCompositions"] call MAINCLASS) in [true, "true"];

            // #1028: the air groups further down are only placed when Place helicopters or
            // Place aircraft is on. With both off, Air weighting loses its main share and
            // nothing takes its place, so say so rather than let the force come out smaller
            // with no explanation. civ_placement and civ_placement_custom place their air
            // share regardless, so they need no such check.
            if (_type == "Air" && {!(_placeHelis || _placePlanes)}) then {
                ["MP [%1] - Warning Force Weighting is Air but Place helicopters and Place aircraft are both off, so its air groups will not be placed and nothing takes their place. Switch one of them on to get the air share.",
                    _faction] call ALiVE_fnc_dumpR;
            };

            _factionConfig = _faction call ALiVE_fnc_configGetFactionClass;
            _factionSideNumber = getNumber(_factionConfig >> "side");
            // Outbreak: a faction listed as zombies is placed on the zombie side, CIV_F included
            private _zombieSideNumber = ["EAST", "WEST", "GUER"] find (toUpper (missionNamespace getVariable ["ALiVE_ZOMBIESIDE", "EAST"]));
            private _zombieFactions = if ((missionNamespace getVariable ["ALiVE_GAMEMODE", ""]) == "outbreak") then { missionNamespace getVariable ["ALiVE_zombieFactions", []] } else { [] };
            if ((toLower _faction) in _zombieFactions) then { _factionSideNumber = _zombieSideNumber max 0 };
            if (_factionSideNumber == 3 && {(missionNamespace getVariable ["ALiVE_GAMEMODE", ""]) == "outbreak"}) then {
                ["MP [%1] - Warning %1 is a civilian faction and is not listed as zombies on the Virtual AI module, so civilians would hold military objectives. List it under the zombie factions there, or pick a military faction.", _faction] call ALiVE_fnc_dumpR;
            };
            _side = _factionSideNumber call ALIVE_fnc_sideNumberToText;
            _countProfiles = 0;

            // #887 - optional donor faction for artillery: models batteries
            // attached from a sister branch (e.g. RHS Tank Troops guns
            // supporting Motor Rifles, whose own faction fields no
            // self-propelled artillery). The donor must fight for the same side
            private _artilleryFaction = trim ([_logic, "artilleryFaction"] call MAINCLASS);
            if (_artilleryFaction != "") then {
                private _donorConfig = _artilleryFaction call ALiVE_fnc_configGetFactionClass;
                if (!isClass _donorConfig) then {
                    ["MP [%1] - Artillery faction %2 not found in CfgFactionClasses - artillery reverts to the force faction",_faction,_artilleryFaction] call ALiVE_fnc_dump;
                    _artilleryFaction = "";
                } else {
                    private _donorSideNumber = getNumber (_donorConfig >> "side");
                    if ((toLower _artilleryFaction) in _zombieFactions) then { _donorSideNumber = _zombieSideNumber max 0 };
                    if (_donorSideNumber != _factionSideNumber) then {
                        ["MP [%1] - Artillery faction %2 does not fight for side %3 - artillery reverts to the force faction",_faction,_artilleryFaction,_side] call ALiVE_fnc_dump;
                        _artilleryFaction = "";
                    };
                };
            };
            // Artillery type (A. Ares on Discord, 26 Oct): ANY keeps today's path; MORTAR, TOWED and SP pick
            // groups and vehicles of that kind
            private _artilleryType = toUpper (trim ([_logic, "artilleryType"] call MAINCLASS));
            if !(_artilleryType in ["ANY","MORTAR","TOWED","SP"]) then { _artilleryType = "ANY" };


            if (_debug) then {
                ["MP [%1] - Size: %2 Type: %3 SideNum: %4 Side: %5 Faction: %6",_faction,_size,_type,_factionSideNumber,_side,_faction] call ALiVE_fnc_dump;
                ["MP [%1] - Ambient Vehicles: %2 Create HQ: %3 Create Field HQ: %4 Place Helis: %5 Place Supplies: %6 Place Planes: %7",_faction,_ambientVehicleAmount,_createHQ,_createFieldHQ,_placeHelis,_placeSupplies,_placePlanes] call ALiVE_fnc_dump;
            };


            // Load static data
            call ALiVE_fnc_staticDataHandler;
            PROFILE_SCOPE_END(MPPLACEMENTSETUP)

            PROFILE_SCOPE(MPHQ, "ALiVE MP startup: HQ and objective objects")
            // Create HQs

            private ["_modulePosition","_sortedData","_closestHQCluster","_hqBuilding"];

            if (_createHQ) then {

                _modulePosition = position _logic;

                if(_countHQClusters > 0) then {

                    if(_countHQClusters > 1) then {
                        _sortedData = [_HQClusters,[],{_modulePosition distance ([_x, "center"] call ALIVE_fnc_hashGet)},"ASCEND"] call ALiVE_fnc_SortBy;
                        _closestHQCluster = _sortedData select 0;
                    }else{
                        _closestHQCluster = _HQClusters select 0;
                    };

                    _nodes = [_closestHQCluster, "nodes"] call ALIVE_fnc_hashGet;

                    _buildings = [_nodes, ALIVE_militaryHQBuildingTypes] call ALIVE_fnc_findBuildingsInClusterNodes;

                    _buildings = [_buildings,[_modulePosition],{_Input0 distance _x},"ASCENDING",{[_x] call ALIVE_fnc_isHouseEnterable}] call ALiVE_fnc_SortBy;

                    if(count _buildings > 0) then {
                        _hqBuilding = _buildings select 0;


                        if(_debug) then {
                            [position _hqBuilding, 4, format ["%1 - HQ Building (%2)", _side, _faction], "ColorBlue", "placement.mp"] call ALIVE_fnc_placeDebugMarker;
                            ["MP [%1] - HQ Building placed at %2 - building %3", _faction, position _hqBuilding, typeOf _hqBuilding] call ALiVE_fnc_dump;
                        };


                        {
                            _nodes = [_x, "nodes"] call ALIVE_fnc_hashGet;

                            if(_hqBuilding in _nodes) then {
                                [_x, "priority",1000] call ALIVE_fnc_hashSet;
                                [_logic, "HQCluster", _x] call MAINCLASS;
                            };
                        } forEach _clusters;

                        if !(ALIVE_loadProfilesPersistent) then {
	                        _group = ["Infantry",_faction] call ALIVE_fnc_configGetRandomGroup;
	                        // the HQ guard starts off a runway or taxiway, as the objective groups below do
	                        private _guardStart = position _hqBuilding;
	                        if (!isNil "ALiVE_airsideFields" && {!isNil "ALiVE_fnc_airsideClear"}) then { _guardStart = [_guardStart, [1, 2]] call ALiVE_fnc_airsideClear };
	                        _profiles = [_group, _guardStart, random 360, true, _faction, false, false, "STEALTH", _onEachSpawn, _onEachSpawnOnce] call ALIVE_fnc_createProfilesFromGroupConfig;

	                        {
	                            if (([_x,"type"] call ALiVE_fnc_HashGet) == "entity") then {
	                               // No objective centre. These guards were placed to man the objective HQ composition,
	                               // and the 30 m below reaches it from where they stand. Handing them an objective
	                               // centre would widen the search to the whole objective and draw them off the thing
	                               // they are here for, so this slot stays [0,0,0] deliberately (#1016).
	                               [_x, "setActiveCommand", ["ALIVE_fnc_garrison","spawn",[30,"false",[0,0,0],"",1, _hqGuardPatrolPercentage, "SAFE", "LIMITED", _preferredGarrisonPositions, true]]] call ALIVE_fnc_profileEntity;
	                            };
	                        } foreach _profiles;
                         };

                        [_logic, "HQBuilding", _hqBuilding] call MAINCLASS;
                        if ([_logic, "mcsJammer"] call MAINCLASS) then { ["hqJammer", [getPosATL _hqBuilding, _side, "MP"]] call ALiVE_fnc_MCSCompat };

                        ["MP - HQ building selected: %1",[_logic, "HQBuilding"] call MAINCLASS] call ALiVE_fnc_dump;
                    } else {
                        ["MP - Warning no HQ locations found"] call ALiVE_fnc_dump;
                    }
                } else {
                    ["MP - Warning no HQ locations found"] call ALiVE_fnc_dump;
                };
            };

            if (_createFieldHQ) then {

                _modulePosition = position _logic;

                if(_countHQClusters > 0) then {
                    private ["_compType","_HQ","_compResult","_safePos","_safeDir"];
                    if (_countHQClusters > 1) then {
                        _sortedData = [_HQClusters,[],{_modulePosition distance ([_x, "center"] call ALIVE_fnc_hashGet)},"ASCEND"] call ALiVE_fnc_SortBy;
                        _closestHQCluster = _sortedData select 0;
                    } else {
                        _closestHQCluster = _HQClusters select 0;
                    };

                    _pos = [_closestHQCluster,"center"] call ALiVE_fnc_HashGet;
                    // The HQ objective's own size, kept to this block. Written to the module's _size it replaced the
                    // force size, so a 1200-man force was counted as the 150 m objective it sits on and placed a
                    // handful of vehicle groups (#1119)
                    private _size = [_closestHQCluster,"size",300] call ALiVE_fnc_HashGet;

                    // Pick the composition FIRST so we can size the validator's
                    // envelope to the actual footprint. When persistence already
                    // restored compositions (COMPOSITIONS_LOADED set), _HQ stays
                    // unassigned and the validator uses a default 50m envelope.
                    if (isNil QMOD(COMPOSITIONS_LOADED)) then {
                        _compType = "Military";
                        If (_faction call ALiVE_fnc_factionSide == RESISTANCE) then {
                            _compType = "Guerrilla";
                        };
                        _HQ = (selectRandom ([_compType, ["FieldHQ"], ["Medium"], _faction] call ALiVE_fnc_getCompositions));

                        if (isNil "_HQ") then {
                            _HQ = (selectRandom ([_compType, ["HQ","FieldHQ"], ["Medium","Small"], _faction] call ALiVE_fnc_getCompositions));
                        };
                    };

                    // Validate spawn position. fieldhq mode (alias of field) rejects
                    // runways, taxiways, helipads, all roads, buildings / walls /
                    // fences inside the envelope, water, steep slopes, and soft
                    // surfaces. Envelope sized to the actual composition diameter
                    // when known. Tier loop expands outward from cluster size to
                    // a neighbour-aware ceiling for obstacle-dense locales (e.g.
                    // firing ranges) where the cluster centre + 200m around it
                    // is fully blocked. Cap is half-distance to nearest sibling
                    // ALiVE placement-class module (floor _size, ceiling 800).
                    private _envelope = if (!isNil "_HQ") then { [_HQ] call ALiVE_fnc_getCompositionRadius } else { 50 };
                    // Start cap at ceiling 800 and shrink for close neighbours;
                    // floor _size preserves the original cluster-sized search
                    // when sibling modules are close enough to force clamping.
                    private _hqCap = [_logic, _pos, 800, _size, 800] call ALIVE_fnc_neighbourAwareSearchCap;
                    private _hqTiers = [_size];
                    if (_hqCap > _size) then {
                        if (_hqCap >= _size + 200) then {
                            _hqTiers pushBack (_size + 200);
                            if (_hqCap > _size + 200) then { _hqTiers pushBack _hqCap };
                        } else {
                            _hqTiers pushBack _hqCap;
                        };
                    };
                    _compResult = [];
                    {
                        if (count _compResult > 0) exitWith {};
                        // A spot outside the TAOR or inside a blacklist marker is tried again, up to
                        // three times; a tier with no clear spot at all moves straight on.
                        for "_try" from 1 to 3 do {
                            private _found = [_pos, _x, _envelope, "fieldhq"] call ALiVE_fnc_findCompositionSpawnPosition;
                            if (count _found == 0) exitWith {};
                            if ([_found select 0] call _fnc_inPlacementArea) exitWith { _compResult = _found };
                        };
                    } forEach _hqTiers;

                    if (count _compResult > 0) then {
                        _compResult params ["_safePos", "_safeDir"];
                        // Override validator's random direction with road-aligned
                        // heading when a road exists within 1000m. Preserves prior
                        // behaviour: Field HQ entrance points toward nearest road.
                        _nearRoads = _safePos nearRoads 1000;
                        if (count _nearRoads > 0) then { _safeDir = direction (_nearRoads select 0) };

                        if (!isNil "_HQ") then {
                            [_HQ, _safePos, _safeDir, _faction] call ALiVE_fnc_spawnComposition;
                            // where the Field HQ went, for a Logistics Hub module with Build Hubs = At Field HQ (#1091)
                            _logic setVariable ["ALiVE_fieldHQ", [_safePos, _envelope, _faction]];
                        };

                        [_logic, "FieldHQBuilding", nearestObject [_safePos, "building"]] call MAINCLASS;
                        if ([_logic, "mcsJammer"] call MAINCLASS) then { ["hqJammer", [_safePos, _side, "MP"]] call ALiVE_fnc_MCSCompat };

                        if !(ALIVE_loadProfilesPersistent) then {
                            _group = ["Infantry",_faction] call ALIVE_fnc_configGetRandomGroup;
                            // the HQ guard starts off a runway or taxiway, as the objective groups below do
                            private _guardStart = _safePos;
                            if (!isNil "ALiVE_airsideFields" && {!isNil "ALiVE_fnc_airsideClear"}) then { _guardStart = [_guardStart, [1, 2]] call ALiVE_fnc_airsideClear };
                            _profiles = [_group, _guardStart, random 360, true, _faction, false, false, "STEALTH", _onEachSpawn, _onEachSpawnOnce] call ALIVE_fnc_createProfilesFromGroupConfig;

                            {
                                if (([_x,"type"] call ALiVE_fnc_HashGet) == "entity") then {
                                    // No objective centre. These guards were placed to man the field HQ composition,
                                    // and the 30 m below reaches it from where they stand. Handing them an objective
                                    // centre would widen the search to the whole objective and draw them off the thing
                                    // they are here for, so this slot stays [0,0,0] deliberately (#1016).
                                    [_x, "setActiveCommand", ["ALIVE_fnc_garrison","spawn",[30,"false",[0,0,0],"",1, _hqGuardPatrolPercentage, "SAFE", "LIMITED", _preferredGarrisonPositions, true]]] call ALIVE_fnc_profileEntity;
                                    if (_garrisonCompositions) then {
                                        // Field HQ garrison holds its post like
                                        // other composition garrisons
                                        private _pid = [_x,"profileID",""] call ALiVE_fnc_HashGet;
                                        if (_pid != "") then {
                                            if (isNil "ALIVE_profileStationary") then { ALIVE_profileStationary = [] call ALIVE_fnc_hashCreate; };
                                            [ALIVE_profileStationary, _pid, true] call ALIVE_fnc_hashSet; if (isNil "ALIVE_profileStationaryBy") then { ALIVE_profileStationaryBy = [] call ALIVE_fnc_hashCreate }; [ALIVE_profileStationaryBy, _pid, "mp"] call ALIVE_fnc_hashSet;
                                        };
                                    };
                                };
                            } foreach _profiles;
                        };

                        if (_debug) then {
                            [_safePos, 4, format ["%1 - Field HQ (%2)", _side, _faction], "ColorBlue", "placement.mp"] call ALIVE_fnc_placeDebugMarker;
                            if !(isNil "_HQ") then {
                              ["MP [%1] - Field HQ created at %2 - composition %3 - building %4 (cluster center was %5, %6m offset)",
                                _faction, _safePos, configName _HQ, [_logic, "FieldHQBuilding"] call MAINCLASS, _pos, round (_safePos distance _pos)] call ALiVE_fnc_dump;
                            };
                        };
                    } else {
                        ["MP [%1] - Warning: Field HQ validator found no clear spawn position within %2m of cluster %3 (tried %4 tiers: %5) - skipped",
                            _faction, _hqTiers select (count _hqTiers - 1), _pos, count _hqTiers, _hqTiers] call ALiVE_fnc_dump;
                    };
                } else {
                    ["MP - Warning no Field HQ locations found"] call ALiVE_fnc_dump;
                };
            };

            // #875 - objective scenery objects (AA-style triplet). 250m
            // default radius for the TAOR-spanning module - keeps scenery
            // in the Field HQ area without bleeding into satellite Random
            // Camps.
            private _objCountStr_MP = [_logic, "objectiveObjectsCount"] call MAINCLASS;
            private _objCount_MP = if (typeName _objCountStr_MP == "STRING" && {_objCountStr_MP != ""}) then { parseNumber _objCountStr_MP } else { 0 };
            private _objBehaviour_MP = [_logic, "objectiveObjectsBehaviour"] call MAINCLASS;
            private _objChanceStr_MP = [_logic, "objectiveObjectsChance"] call MAINCLASS;
            private _objChance_MP = if (typeName _objChanceStr_MP == "STRING" && {_objChanceStr_MP != ""}) then { (parseNumber _objChanceStr_MP) max 0 min 100 } else { 100 };
            private _countObjectiveObjects_MP = [_logic, position _logic, 250, _objCount_MP, _objBehaviour_MP, _debug, _objChance_MP] call ALiVE_fnc_spawnObjectiveObjects;
            if (_debug) then {
                ["MP [%1] - Objective objects placed: %2 of %3 (behaviour=%4)",
                    _faction, _countObjectiveObjects_MP, _objCount_MP, _objBehaviour_MP] call ALiVE_fnc_dump;
            };
            PROFILE_SCOPE_END(MPHQ)

            PROFILE_SCOPE(MPCAMPS, "ALiVE MP startup: random camps")
            // This pass owns the snapshot; other placements and later passes refresh it.
            private _mpCampNeighbours = [];
            private _mpCampNeighboursReady = false;
            if (count _landClusters > 0) then {
                private _campIndex = 0;
                // Where this pass has built its camps. The search for clear ground can move a camp
                // up to 800 m from its site, so two sites the spacing kept apart could still end
                // up with their camps side by side (#1190).
                private _campsBuilt = [];
                private _campSpacing = (parseNumber format ["%1", [_logic,"randomCamps"] call MAINCLASS]) max 0;
                // A site made only to hold a Random Camp (id c_<x>_<y>, unlike an ordinary cluster's c_<n>) that gets no camp is left out of the
                // objectives below, so the commander and the force placement don't send men to empty ground.
                private _campsSkipped = [];
                {
                    private ["_compType","_composition","_pos","_compResult","_safePos","_safeDir"];
                    _pos = [_x,"center"] call ALiVE_fnc_HashGet;

                    if (isNil QMOD(COMPOSITIONS_LOADED)) then {
                        PROFILE_SCOPE(MPCAMPSELECT, "ALiVE MP startup: camp composition selection")
                        // Get a composition
                        _compType = "Military";
                        If (_faction call ALiVE_fnc_factionSide == RESISTANCE) then {
                            _compType = "Guerrilla";
                        };

                        // The small camps join in when there are fewer than three medium ones to choose from, as there
                        // were none at all before. A set can be that thin for a faction: on Cam Lao Nam with the SOG
                        // pack, O_VC and O_PAVN have one medium camp, a prison camp, so every Random Camp was one.
                        // Random Camps From = Mission only leaves ALiVE's camps out. A mission with no camps of its own for
                        // this faction gets ALiVE's after all, said once in the RPT, so the camp's troops still have a camp.
                        private _campSource = [_logic, "campSource"] call MAINCLASS;
                        if !(_campSource isEqualTo "mission") then { _campSource = "all" };
                        private _fnc_campPool = {
                            private _pool = [_compType, ["Camps","Outposts"], ["Medium"], _faction, false, [], _this] call ALiVE_fnc_getCompositions;
                            if (count _pool < 3) then {
                                _pool = _pool + ([_compType, ["Camps","Outposts"], ["Small"], _faction, false, [], _this] call ALiVE_fnc_getCompositions);
                            };
                            _pool
                        };
                        private _campPool = _campSource call _fnc_campPool;
                        if (_campPool isEqualTo [] && {_campSource == "mission"}) then {
                            private _warned = missionNamespace getVariable ["ALiVE_mp_missionCampsWarned", []];
                            if !(_faction in _warned) then {
                                _warned pushBack _faction;
                                missionNamespace setVariable ["ALiVE_mp_missionCampsWarned", _warned];
                                ["ALiVE MP - Random Camps From is Mission only, but the mission has no %1 camps or outposts for %2 (description.ext CfgGroups >> Empty >> %1 or %1_<terrain set>, class names with Camp or Outpost in them), so ALiVE's camps are used", _compType, _faction] call ALiVE_fnc_dump;
                            };
                            _campPool = "all" call _fnc_campPool;
                        };
                        _composition = selectRandom _campPool;

                        PROFILE_SCOPE_END(MPCAMPSELECT)
                        if(!isNil "_composition" && {count _composition > 0}) then {
                            // Discover once, only when a camp actually needs validation.
                            // Keep object references so distance checks use current positions.
                            if (!_mpCampNeighboursReady) then {
                                PROFILE_SCOPE(MPCAMPNEIGHBORSCAN, "ALiVE MP startup: camp neighbor module discovery")
                                {
                                    _mpCampNeighbours append (allMissionObjects _x);
                                } forEach [
                                    "ALiVE_mil_placement",
                                    "ALiVE_mil_placement_custom",
                                    "ALiVE_mil_placement_spe", "ALiVE_mil_placement_garrison",
                                    "ALiVE_civ_placement",
                                    "ALiVE_civ_placement_custom",
                                    "ALiVE_mil_ato"
                                ];

                                _mpCampNeighboursReady = true;
                                PROFILE_SCOPE_END(MPCAMPNEIGHBORSCAN)
                            };
                            PROFILE_SCOPE(MPCAMPVALIDATE, "ALiVE MP startup: camp position validation")
                            // Validate spawn position. Field mode rejects runways,
                            // taxiways, helipads, all roads, buildings / walls /
                            // fences inside the envelope, water, steep slopes, and
                            // soft surfaces. Stage 1 tries the cluster centre first,
                            // stage 2 falls back to a 200-sample random toss within
                            // the search radius. Envelope sized to the actual
                            // composition diameter so big camps get correspondingly
                            // bigger clearance requirements (and the per-mode slope
                            // / road / helipad exclusions scale with it).
                            PROFILE_SCOPE(MPCAMPRADIUS, "ALiVE MP startup: camp composition radius")
                            private _envelope = [_composition] call ALiVE_fnc_getCompositionRadius;
                            PROFILE_SCOPE_END(MPCAMPRADIUS)
                            // Tier loop expands outward from 500m to a neighbour-
                            // aware ceiling for obstacle-dense locales. Cap is
                            // half-distance to nearest sibling ALiVE placement
                            // module (floor 500, ceiling 800). Two CMP/MP modules
                            // less than 1000m apart clamp back to today's 500m.
                            // Start cap at ceiling 800 and shrink for close
                            // neighbours; floor 500 preserves the original
                            // single-shot 500m search when sibling modules
                            // are close enough to force clamping.
                            PROFILE_SCOPE(MPCAMPNEIGHBORS, "ALiVE MP startup: camp neighbor search cap")
                            private _campCap = [_logic, _pos, 800, 500, 800, _mpCampNeighbours] call ALIVE_fnc_neighbourAwareSearchCap;
                            PROFILE_SCOPE_END(MPCAMPNEIGHBORS)
                            private _campTiers = [500];
                            if (_campCap > 500) then { _campTiers pushBack _campCap };
                            _compResult = [];
                            {
                                if (count _compResult > 0) exitWith {};
                                PROFILE_SCOPE(MPCAMPVALIDATORCALL, "ALiVE MP startup: complete camp validator call")
                                // A spot outside the TAOR or inside a blacklist marker is tried again,
                                // up to three times; a tier with no clear spot at all moves straight on.
                                for "_try" from 1 to 3 do {
                                    // Run in one go rather than a few milliseconds a frame: a 500 m search costs
                                    // about 0.03 s of work, but spread across frames while everything else starts
                                    // it took 2 to 8 s, which is where a Random Camp's three seconds went.
                                    private _found = [{ _this call ALiVE_fnc_findCompositionSpawnPosition }, [_pos, _x, _envelope, "field", -1, false, 1.0, [], true]] call CBA_fnc_directCall;
                                    if (count _found == 0) exitWith {};
                                    if ([_found select 0] call _fnc_inPlacementArea && {(_campsBuilt findIf {_x distance2D (_found select 0) < _campSpacing}) < 0}) exitWith { _compResult = _found };
                                };
                                PROFILE_SCOPE_END(MPCAMPVALIDATORCALL)
                            } forEach _campTiers;
                            PROFILE_SCOPE_END(MPCAMPVALIDATE)

                            if (count _compResult > 0) then {
                                _compResult params ["_safePos", "_safeDir"];
                                PROFILE_SCOPE(MPCAMPSPAWN, "ALiVE MP startup: spawn camp composition")
                                [_composition, _safePos, _safeDir, _faction] call ALIVE_fnc_spawnComposition;
                                PROFILE_SCOPE_END(MPCAMPSPAWN)
                                _campIndex = _campIndex + 1;

                                // stash the camp position and a garrison-seat
                                // estimate on the cluster so the guard pass can
                                // divert groups INTO the camp instead of
                                // scattering them around the cluster centre.
                                // Ring geometry mirrors x_lib fnc_groupGarrison -
                                // keep the two in sync
                                PROFILE_SCOPE(MPCAMPSEATS, "ALiVE MP startup: camp object searches and seats")
                                private _campCluster = _x;
                                private _campEnvelope = _envelope max 30;
                                private _campSeats = 0;
                                {
                                    _campSeats = _campSeats + ([_x] call ALIVE_fnc_garrisonSeatCount);
                                } forEach ([nearestObjects [_safePos, ALIVE_garrisonPositions select 1, _campEnvelope]] call ALIVE_fnc_garrisonAllowedBuildings);
                                {
                                    _campSeats = _campSeats + ([_x] call ALIVE_fnc_vehicleCountEmptyPositions);
                                } forEach (nearestObjects [_safePos, ["StaticWeapon"], _campEnvelope]);
                                // the camp's own mortars are dug in like any other (#1194)
                                [_safePos, _campEnvelope] call ALiVE_fnc_mortarPitsNear;
                                [_campCluster, "campSafePos", _safePos] call ALiVE_fnc_hashSet;
                                // The objective follows the camp. It stayed on the site the search started
                                // from, up to 800 m away, so the commander sent its men and the map showed
                                // the camp where nothing was built (#1190). The spot was already checked to
                                // be inside the TAOR and outside every blacklist. The commander reads the
                                // objectives only once this module has finished, so its copy has the move.
                                [_campCluster, "center", _safePos] call ALiVE_fnc_hashSet;
                                _campsBuilt pushBack _safePos;
                                [_campCluster, "campEnvelope", _campEnvelope] call ALiVE_fnc_hashSet;
                                [_campCluster, "campSeats", _campSeats] call ALiVE_fnc_hashSet;
                                PROFILE_SCOPE_END(MPCAMPSEATS)
                                if (_debug) then {
                                    ["MP [%1] - Random Camp #%2 garrison anchor %3 (envelope %4m, est. seats %5)", _faction, _campIndex, mapGridPosition _safePos, _campEnvelope, _campSeats] call ALiVE_fnc_dump;
                                };

                                // DEBUG -----------------------------------------------------------
                                if (_debug) then {
                                    // Anchor dot at actual spawn + labeled
                                    // marker at a 60m radial offset away
                                    // from the cluster centre, with per-
                                    // camp angular jitter. Mirrors the AA
                                    // marker design - prevents the labels
                                    // of multiple Random Camps in one
                                    // cluster from stacking at the W
                                    // compass slot the placement.mp
                                    // emitter would otherwise route them
                                    // to. Camps are 50-300m apart in a
                                    // typical TAOR; the radial offset
                                    // pushes labels outward, the jitter
                                    // fans co-radial labels apart.
                                    private _campLabel = format ["%1 - Random Camp #%2 (%3)", _side, _campIndex, configName _composition];
                                    private _dx = (_safePos select 0) - (_pos select 0);
                                    private _dy = (_safePos select 1) - (_pos select 1);
                                    private _norm = sqrt (_dx * _dx + _dy * _dy);
                                    if (_norm < 1) then { _dx = 1; _dy = 0; _norm = 1 };
                                    _dx = _dx / _norm; _dy = _dy / _norm;
                                    private _jitterAngles = [0, 30, -30, 60, -60, 90, -90];
                                    private _jit = _jitterAngles select ((_campIndex - 1) mod (count _jitterAngles));
                                    private _cosJ = cos _jit; private _sinJ = sin _jit;
                                    private _rdx = _cosJ * _dx - _sinJ * _dy;
                                    private _rdy = _sinJ * _dx + _cosJ * _dy;
                                    private _labelPos = [(_safePos select 0) + _rdx * 60, (_safePos select 1) + _rdy * 60, _safePos param [2, 0]];
                                    [_safePos, 1, "", "ColorBlue"] call ALIVE_fnc_placeDebugMarker;
                                    [_labelPos, 4, _campLabel, "ColorBlue"] call ALIVE_fnc_placeDebugMarker;
                                    ["MP [%1] - Random Camp #%2 spawned at %3 - composition %4 (cluster center was %5, %6m offset)",
                                        _faction, _campIndex, _safePos, configName _composition, _pos, round (_safePos distance _pos)] call ALiVE_fnc_dump;
                                };
                                // DEBUG -----------------------------------------------------------
                            } else {
                                ["MP [%1] - Random Camp at cluster %2 SKIPPED: validator found no clear spawn position within %3m (tried %4 tiers: %5; runway / built-up area / water / off-map / another camp within the spacing)",
                                    _faction, _pos, _campTiers select (count _campTiers - 1), count _campTiers, _campTiers] call ALiVE_fnc_dump;
                                private _skipId = [_x, "clusterID", ""] call ALiVE_fnc_HashGet;
                                if (_skipId find "c_" == 0 && {count (_skipId splitString "_") == 3}) then { _campsSkipped pushBack _x };
                            };
                        };
                    };

                    PROFILE_SCOPE(MPCAMPNODES, "ALiVE MP startup: camp node search")
                    [_x,"nodes",nearestObjects [[_x,"center",_pos] call ALiVE_fnc_HashGet,["static"],50]] call ALIVE_fnc_hashSet;
                    PROFILE_SCOPE_END(MPCAMPNODES)

                } foreach _landClusters;

                if (_campsSkipped isNotEqualTo []) then {
                    _clusters = _clusters - _campsSkipped;
                    _landClusters = _landClusters - _campsSkipped;
                    [_logic, "objectives", _clusters] call MAINCLASS;
                    [_logic, "objectivesLand", _landClusters] call MAINCLASS;
                    ["MP [%1] - %2 Random Camp site(s) got no camp and were left out of the objectives", _faction, count _campsSkipped] call ALiVE_fnc_dump;
                };
            };
            PROFILE_SCOPE_END(MPCAMPS)

            PROFILE_SCOPE(MPSUPPLIES, "ALiVE MP startup: supplies")
            // Spawn supplies in objectives

            private ["_countSupplies","_supplyClasses","_box"];
            _countSupplies = 0;

            // Not when the profiles came from a save: the crates are profiles too and come back with
            // them, and this runs before the "profiles are persistent" exit below, so every load added
            // a fresh set beside the saved ones (6 more crates per reload on Stratis, measured 8 Oct).
            if(_placeSupplies && {!ALIVE_loadProfilesPersistent}) then {

                // attempt to get supplies by faction
                private _staticFaction = [_faction] call ALiVE_fnc_factionCompilerGetConfigFaction;
                _supplyClasses = [ALIVE_factionDefaultSupplies,_staticFaction,[]] call ALIVE_fnc_hashGet;

                //["SUPPLY CLASSES: %1",_supplyClasses] call ALIVE_fnc_dump;

                // if no supplies found for the faction use side supplies
                if(count _supplyClasses == 0) then {
                    _supplyClasses = [ALIVE_sideDefaultSupplies,_side] call ALIVE_fnc_hashGet;
                    ["Military Placement", _staticFaction, "supplies", _side] call ALiVE_fnc_reportVanillaFallback;
                };

                _supplyClasses = _supplyClasses - ALiVE_PLACEMENT_VEHICLEBLACKLIST;

                if(count _supplyClasses > 0) then {
                    {
                        _nodes = [_x, "nodes"] call ALIVE_fnc_hashGet;

                        _buildings = [_nodes, ALIVE_militarySupplyBuildingTypes] call ALIVE_fnc_findBuildingsInClusterNodes;

                        //["BUILDINGS: %1",_buildings] call ALIVE_fnc_dump;

                        //[_x, "debug", true] call ALIVE_fnc_cluster;
                        {
                            // Ground-level filter on buildingPos slots.
                            // BIS_fnc_buildingPositions returns ALL building
                            // slots (AGL Z) including upper floors / rooftops.
                            // Without filtering, selectRandom can land
                            // supply crates on watchtower tops / inside
                            // elevated guard structures (visually wrong -
                            // crate-on-tower / crate-on-roof). Filter to
                            // Z < 1.5m AGL keeps ground entries / doorway
                            // slots, drops elevated positions. Fall back to
                            // building center (also ground level) when no
                            // ground-level building slot exists.
                            private _allBuildingPositions = [_x] call BIS_fnc_buildingPositions;
                            private _buildingPositions = _allBuildingPositions select {
                                (_x select 2) < 1.5
                            };

                            if (count _buildingPositions > 0) then {
                                _position = (selectRandom _buildingPositions);
                            } else {
                                _position = position _x;
                            };

                            _direction = direction _x;
                            _vehicleClass = (selectRandom _supplyClasses);

                            if(random 1 > 0.6) then {

                                // Spawn via createProfileVehicle so the
                                // crate enters ALiVE's profile system
                                // (virtualises when no players nearby,
                                // persists across save/load). Falls back to
                                // direct createVehicle if profile creation
                                // returns nil. createCrew=false.
                                private _supplyProfile = [_vehicleClass, _side, _faction, _position, _direction, false, _faction] call ALIVE_fnc_createProfileVehicle;
                                // Remember which module placed it: a label only, it does not pin the vehicle.
                                if (!isNil "_supplyProfile" && {_supplyProfile isEqualType []}) then { if (isNil "ALIVE_profilePlacedBy") then { ALIVE_profilePlacedBy = [] call ALIVE_fnc_hashCreate }; [ALIVE_profilePlacedBy, [_supplyProfile, "profileID"] call ALIVE_fnc_hashGet, "mp"] call ALIVE_fnc_hashSet };
                                // Force upright via profile-spawn path: slot
                                // 10 is objNull until the profile activates.
                                // Pass classname + position so the class
                                // init EH fires on eventual spawn.
                                [objNull, _direction, _vehicleClass, _position] call ALIVE_fnc_registerForceUpright;
                                _countSupplies = _countSupplies + 1;
                            };
                        } forEach _buildings;
                    } forEach _clusters;
                };
            };
            PROFILE_SCOPE_END(MPSUPPLIES)

            // DEBUG -------------------------------------------------------------------------------------
            if(_debug) then {
                ["MP [%1] - Supplies placed: %2",_faction,_countSupplies] call ALiVE_fnc_dump;
            };
            // DEBUG -------------------------------------------------------------------------------------


            if(ALIVE_loadProfilesPersistent) exitWith {

                // DEBUG -------------------------------------------------------------------------------------
                if(_debug) then { ["MP - Profiles are persistent, no creation of profiles"] call ALiVE_fnc_dump; };
                // DEBUG -------------------------------------------------------------------------------------

                ["restore", _logic, MAINCLASS] call ALIVE_fnc_reservePersist;   // the reserves not yet woken (F388)

                // set module as started
                _logic setVariable ["startupComplete", true];

            };

            PROFILE_SCOPE(MPHELICOPTERS, "ALiVE MP startup: helicopters")
            // Spawn helicopters on pads
            private ["_countCrewedHelis","_countUncrewedHelis"];
            _countCrewedHelis = 0;
            _countUncrewedHelis = 0;

            if(_placeHelis) then {

                _heliClasses = [0,_faction,"Helicopter"] call ALiVE_fnc_findVehicleType;
                _heliClasses = _heliClasses - ALiVE_PLACEMENT_VEHICLEBLACKLIST;


                if(count _heliClasses > 0) then {

                    {
                        private _nodes = [_x, "nodes",[]] call ALIVE_fnc_hashGet;

                        //[_x, "debug", true] call ALIVE_fnc_cluster;
                        {
                            // Validator finds a clear helipad (or hangar /
                            // apron / field if no helipad fits) within 200 m
                            // of the cluster node. The session registry
                            // replaces the per-cluster 20 m proximity check;
                            // the obstacle-table sweep covers map-maker-
                            // placed HeliH markers in cluttered camps that
                            // were the explode-on-spawn source. Returns []
                            // if every candidate failed - skip this node.
                            _vehicleClass = (selectRandom _heliClasses);
                            // Widened from 200 to 400. When this search finds nowhere to park, the whole block
                            // below is skipped and the helicopter is never created at all, so a node that cannot
                            // be satisfied quietly costs the mission an aircraft with nothing said about it.
                            //
                            // Measured on Cam Lao Nam: at 200 it failed 13 to 18 times a run against 35 to 39
                            // helicopters actually placed, so a quarter to a third of them were going missing. The
                            // air commander asks the same question at 400 and has not failed once across a whole
                            // evening of runs. Widening was also measured for cost and is close to free: doubling
                            // the radius moved the search by about a tenth, because the time goes on checking each
                            // candidate rather than on covering ground.
                            //
                            // Made in one go, unscheduled: scheduled, a search got about 3 ms of each frame, and a
                            // city with little open ground kept the start waiting (200 s on Algolis, 52 searches of
                            // about a second each that found nothing).
                            private _airResult = [];
                            isNil { _airResult = [_vehicleClass, position _x, 400, "auto"] call ALiVE_fnc_findAirSpawnPosition };
                            if (count _airResult >= 2) then {
                                _position = _airResult select 0;
                                _direction = _airResult select 1;

                                // Parked empty. The air commander (mil_ato) takes over parked aircraft of its faction, crewed
                                // or not, deletes any crew they came with and puts its own aboard only when it sends one out,
                                // so a crew made here did nothing for it; on a helicopter it won't take (unarmed, another
                                // faction, outside its airspace) the pilots sat on the pad for good.
                                if ((!isNil "ALiVE_mil_placement_debug" && {ALiVE_mil_placement_debug})
                                    && {!isNil "ALiVE_vehicleSpawn_debug" && {ALiVE_vehicleSpawn_debug}}) then {
                                    ["[ALiVE VehSpawn DEBUG] HELI-PLACEMENT module=mil_placement faction=%1 class=%2 pos=%3 parked empty",
                                        _faction, _vehicleClass, _position] call ALiVE_fnc_dump;
                                };
                                private _placedProfile = [_vehicleClass,_side,_faction,_position,_direction,false,_faction] call ALIVE_fnc_createProfileVehicle;
                                // Remember which module placed it: a label only, it does not pin the vehicle.
                                if (!isNil "_placedProfile" && {_placedProfile isEqualType []}) then { if (isNil "ALIVE_profilePlacedBy") then { ALIVE_profilePlacedBy = [] call ALIVE_fnc_hashCreate }; [ALIVE_profilePlacedBy, [_placedProfile, "profileID"] call ALIVE_fnc_hashGet, "mp"] call ALIVE_fnc_hashSet };
                                _countProfiles = _countProfiles + 1;
                                _countUncrewedHelis = _countUncrewedHelis + 1;
                            };
                        } forEach _nodes;
                    } forEach _heliClusters;
                };
            };

            // TODO if placehelis is true, but no helis placed - create heliports
            PROFILE_SCOPE_END(MPHELICOPTERS)

            if(_debug) then {
                ["MP [%1] - Heli units placed: crewed:%2 uncrewed:%3",_faction,_countCrewedHelis,_countUncrewedHelis] call ALiVE_fnc_dump;
            };


            PROFILE_SCOPE(MPAIRCRAFT, "ALiVE MP startup: aircraft")
            // Spawn air units in hangars

            private ["_countCrewedAir","_countUncrewedAir"];
            _countCrewedAir = 0;
            _countUncrewedAir = 0;

            if (_placePlanes) then {

                _airClasses = [0,_faction,"Plane"] call ALiVE_fnc_findVehicleType;
                _airClasses = _airClasses - ALiVE_PLACEMENT_VEHICLEBLACKLIST;

                // Split the faction's aircraft into those that can fly a mission and those that
                // cannot, so the airfield does not fill up with transports.
                //
                // Picking at random from the whole list meant a faction with several cargo
                // variants could put four Hercules on the field and no ground attack aircraft at
                // all. That was always untidy; it became a real problem once the air commander
                // started refusing airframes that resolve to no role, because a bad draw leaves
                // it with nothing to fly.
                //
                // Same capability model the air commander uses, so the two agree about what
                // counts as useful. An empty loadout reads the class defaults, which is the right
                // question here: nothing has been spawned yet to inspect.
                private _combatClasses = _airClasses select {
                    count ([_x, []] call ALiVE_fnc_getAircraftRoles) > 0
                };
                private _placedClasses = [];



                // Hangar placement is for FIXED-WING aircraft only. The
                // pre-existing fallback `_airClasses = _airClasses +
                // _heliClasses` produced helis sitting inside hangars when
                // a faction had no plane classes - undesirable visually
                // (helis are meant for the helipad path at line 970) and
                // a frequent source of clipping. If the faction has no
                // planes, leave the hangar empty.


                if(count _airClasses > 0) then {

                    {
                        _nodes = [_x, "nodes"] call ALIVE_fnc_hashGet;

                        _buildings = [_nodes, ALIVE_airBuildingTypes] call ALIVE_fnc_findBuildingsInClusterNodes;

                        // Runtime hangar-lookup fallback. The static
                        // data file for some terrains (cup_chernarus_a3
                        // captured 2026-05-20) indexes only the control
                        // tower at each airfield -- so the cluster's
                        // node list resolves to control towers and the
                        // substring filter happily passes them through
                        // ALIVE_airBuildingTypes. The hangar loop then
                        // tries to spawn planes AT the control tower
                        // position; findAirSpawnPosition either
                        // rejects or finds a non-hangar spot on the
                        // tarmac.
                        //
                        // If the node-filter didn't produce any
                        // building whose model contains "hangar",
                        // search the cluster's surroundings (500 m)
                        // for actual hangar buildings and use those
                        // for the spawn loop instead. Covers terrains
                        // with incomplete static data without
                        // requiring re-indexing.
                        private _hasHangarMatch = (_buildings findIf {
                            private _model = toLower(getText(configFile >> "CfgVehicles" >> (typeOf _x) >> "model"));
                            [_model, "hangar"] call CBA_fnc_find != -1
                        }) >= 0;
                        if (!_hasHangarMatch) then {
                            private _clusterCenter = [_x, "center", []] call ALIVE_fnc_hashGet;
                            if (count _clusterCenter >= 2) then {
                                private _nearby = nearestObjects [_clusterCenter, ["House"], 500];
                                private _nearbyHangars = _nearby select {
                                    private _model = toLower(getText(configFile >> "CfgVehicles" >> (typeOf _x) >> "model"));
                                    [_model, "hangar"] call CBA_fnc_find != -1
                                };
                                if (count _nearbyHangars > 0) then {
                                    _buildings = _nearbyHangars;
                                };
                            };
                        };


                        //[_x, "debug", true] call ALIVE_fnc_cluster;
                        {
                            private _rollKeep = random 1;
                            if(_rollKeep > 0.3) then {
                                // Favour aircraft that can actually be tasked, but leave room for the
                                // occasional transport so a base still looks like it does more than fight.
                                private _pool = if (count _combatClasses > 0 && {random 1 > 0.2}) then { _combatClasses } else { _airClasses };
                                // Prefer something not already chosen, so six hangars do not end up
                                // holding six of the same airframe. Once every type has had a turn this
                                // relaxes on its own and repeats are allowed again.
                                //
                                // Recorded when picked rather than when placed, deliberately: a class
                                // that will not fit the hangars fails every time, and remembering the
                                // attempt lets the others have a go instead of retrying it per hangar.
                                private _fresh = _pool select {!(_x in _placedClasses)};
                                if (count _fresh > 0) then { _pool = _fresh };
                                _vehicleClass = (selectRandom _pool);
                                _placedClasses pushBackUnique _vehicleClass;

                                // Validator handles bbox fit, door
                                // verification, auto-orient, apron
                                // fallback, runway/taxiway exclusion,
                                // and the session registry. The legacy
                                // hand-rolled hangar / taxiway / safe-
                                // pos branches collapse into one call.
                                // The ALIVE_problematicHangarBuildings
                                // override list is preserved as the
                                // raycast-uncertain fallback inside
                                // the validator. Returns [] when no
                                // safe spot exists - skip this building.
                                // In one go, as for the helicopters above
                                private _airResult = [];
                                isNil { _airResult = [_vehicleClass, position _x, 100, "auto"] call ALiVE_fnc_findAirSpawnPosition };
                                if (count _airResult >= 2) then {
                                    _position = _airResult select 0;
                                    _direction = _airResult select 1;

                                    if ((!isNil "ALiVE_mil_placement_debug" && {ALiVE_mil_placement_debug})
                                        && {!isNil "ALiVE_vehicleSpawn_debug" && {ALiVE_vehicleSpawn_debug}}) then {
                                        ["[ALiVE VehSpawn DEBUG] HELI-PLACEMENT module=mil_placement source=hangar faction=%1 class=%2 pos=%3 result=UNCREWED",
                                            _faction, _vehicleClass, _position] call ALiVE_fnc_dump;
                                    };

                                    private _placedProfile = [_vehicleClass,_side,_faction,_position,_direction,false,_faction] call ALIVE_fnc_createProfileVehicle;
                                    // Remember which module placed it: a label only, it does not pin the vehicle.
                                    if (!isNil "_placedProfile" && {_placedProfile isEqualType []}) then { if (isNil "ALIVE_profilePlacedBy") then { ALIVE_profilePlacedBy = [] call ALIVE_fnc_hashCreate }; [ALIVE_profilePlacedBy, [_placedProfile, "profileID"] call ALIVE_fnc_hashGet, "mp"] call ALIVE_fnc_hashSet };
                                    _countProfiles = _countProfiles + 1;
                                    _countUncrewedAir = _countUncrewedAir + 1;
                                };
                            } else {
                            };

                        } forEach _buildings;
                    } forEach _airClusters;
                };
            };
            PROFILE_SCOPE_END(MPAIRCRAFT)


            if(_debug) then {
                ["MP [%1] - Air units placed: crewed:%2 uncrewed:%3",_faction,_countCrewedAir,_countUncrewedAir] call ALiVE_fnc_dump;
            };


            PROFILE_SCOPE(MPANTIAIR, "ALiVE MP startup: anti-air")
            // AA placement, shared with Civilian Placement: fnc_MPplaceAA.sqf
            _countProfiles = _countProfiles + ([_logic, _clusters, _faction, _side, _aaCount, _aaBehaviour, _aaClasses, _debug,
                [_logic, "onEachSpawn"] call MAINCLASS, [_logic, "onEachSpawnOnce"] call MAINCLASS] call ALiVE_fnc_MPplaceAA);

            // Sea patrols, as Civilian Placement places them: at each harbour inside the module's area, by the
            // Sea Patrols chance, a naval group of the faction (or the Sea Patrol Faction on the same side, as
            // most factions have no boats) on the nearest water, patrolling the water in and around the TAOR.
            private _seaChance = [_logic, "placeSeaPatrols"] call MAINCLASS;
            // The harbours are in the terrain's civilian index. Without a civilian module or Military Logistics nobody had
            // read it, and the module placed no sea patrols and didn't say why. Read here in one unscheduled call, as they do.
            if (_seaChance > 0) then {
                [{
                    private _civIndex = format ["x\alive\addons\civ_placement\clusters\clusters.%1_civ.sqf", toLower worldName];
                    // no index for this terrain: left to Civilian Placement, which then starts from empty lists and says so
                    if (isNil "ALIVE_clustersCiv" && isNil "ALIVE_loadedCivClusters" && {fileExists _civIndex}) then {
                        ALIVE_loadedCIVClusters = false;
                        call compile preprocessFileLineNumbers _civIndex;
                        ALIVE_loadedCIVClusters = true;
                    };
                }] call CBA_fnc_directCall;
            };
            if (_seaChance > 0 && {!isNil "ALIVE_clustersCivMarine"}) then {
                private _seaTaor = ([_logic, "taor"] call MAINCLASS) select { [_x] call ALIVE_fnc_markerExists };
                private _seaBlacklist = ([_logic, "blacklist"] call MAINCLASS) select { [_x] call ALIVE_fnc_markerExists };
                private _harbours = [ALIVE_clustersCivMarine select 2, 0, 0] call ALIVE_fnc_copyClusters;
                _harbours = [_harbours, _seaTaor] call ALIVE_fnc_clustersInsideMarker;
                _harbours = [_harbours, _seaBlacklist] call ALIVE_fnc_clustersOutsideMarker;
                private _seaFaction = _faction;
                private _borrowed = [_logic getVariable ["seaPatrolFaction", ""]] call CBA_fnc_trim;
                if (_borrowed != "") then {
                    if (isClass (configFile >> "CfgFactionClasses" >> _borrowed)
                        && {(_borrowed call ALiVE_fnc_factionSide) == (_faction call ALiVE_fnc_factionSide)}
                        && {(["Naval", _borrowed] call ALIVE_fnc_configGetRandomGroup) != "FALSE"}) then {
                        _seaFaction = _borrowed;
                    } else {
                        ["MP [%1] - Sea Patrol Faction '%2' isn't a faction on the same side with boats, so the module's own faction is used", _faction, _borrowed] call ALiVE_fnc_dump;
                    };
                };
                private _seaHook = [_logic, "onEachSpawn"] call MAINCLASS;
                private _seaHookOnce = [_logic, "onEachSpawnOnce"] call MAINCLASS;
                private _seaPlaced = 0;
                {
                    private _seaGroup = ["Naval", _seaFaction] call ALIVE_fnc_configGetRandomGroup;
                    if (_seaGroup == "FALSE") exitWith {
                        ["MP [%1] - no Naval group for faction %2, so no sea patrols", _faction, _seaFaction] call ALiVE_fnc_dump;
                    };
                    private _harbour = [_x, "center"] call ALIVE_fnc_hashGet;
                    private _at = [_harbour, true] call ALiVE_fnc_getClosestSea;
                    if (surfaceIsWater _at && {random 1 < _seaChance}) then {
                        private _patrol = [_seaGroup, _at, random 360, true, _seaFaction, true, false, "STEALTH", _seaHook, _seaHookOnce] call ALIVE_fnc_createProfilesFromGroupConfig;
                        {
                            if (([_x, "type"] call ALiVE_fnc_HashGet) == "entity") then {
                                [_x, "setActiveCommand", ["ALiVE_fnc_SeaPatrol", "spawn", [1000, "AWARE", _harbour, _seaTaor]]] call ALIVE_fnc_profileEntity;
                                _seaPlaced = _seaPlaced + 1;
                            };
                        } forEach _patrol;
                    };
                } forEach _harbours;
                if (_debug) then {
                    ["MP [%1] - sea patrols placed: %2 at %3 harbour(s) in the area", _faction, _seaPlaced, count _harbours] call ALiVE_fnc_dump;
                };
            };
            PROFILE_SCOPE_END(MPANTIAIR)

            // (fallback artillery block moved below the force-assembly loop -
            // it consumes the shortfall counted there)
            // Started here so the figures below are this run of this module, not whatever
            // another placement module left behind. The search count is shared with them,
            // since the searching itself is shared, so read it as work done rather than as
            // this module alone.


            private _fnc_placeFallbackArtillery = {
                PROFILE_SCOPE(MPARTILLERY, "ALiVE MP startup: fallback artillery")
            if (_artilleryFallback > 0 && {!isNil "_clusters"} && {count _clusters > 0}) then {
                // _artySourceFaction and _artyClasses are worked out with the group pull below (Artillery type):
                // rockets held back on small terrains, self-propelled first for Any, only the chosen kind otherwise
                if (_artyPickNote != "") then { ["MP [%1] - Place Artillery: %2 (%3), composing from what it has",_faction,_artyPickNote,_artySourceFaction] call ALiVE_fnc_dump };
                if (count _artyClasses == 0) then {
                    ["MP [%1] - Place Artillery: %2 has no artillery groups AND no artillery vehicles - nothing to place",_faction,_artySourceFaction] call ALiVE_fnc_dump;
                } else {
                    private _usedArtyPositions = [];
                    // #876 - guns per vehicle-composed battery (Eden attribute, default 4).
                    // A larger section simply places proportionally more guns and crews.
                    private _sectionSize = parseNumber ([_logic,"artillerySectionSize"] call MAINCLASS);
                    if (_sectionSize < 1) then { _sectionSize = 4; };
                    for "_b" from 1 to _artilleryFallback do {
                        private _artyClass = selectRandom _artyClasses;
                        private _cluster = _clusters select ((_b - 1) mod (count _clusters));
                        private _cPos = [_cluster, "center"] call ALIVE_fnc_hashGet;
                        if (isNil "_cPos" || {typeName _cPos != "ARRAY"}) then { _cPos = [0,0,0] };

                        private _gunsPlaced = 0;
                        for "_g" from 1 to _sectionSize do {
                            private _safePos = [];
                            private _safeDir = 0;

                            // One wide search across the whole area, rather than thirty six narrow ones
                            // creeping outwards ring by ring. Same ground, a fraction of the work, and the
                            // guns end up spread across it instead of sitting on rings. See the helper for
                            // what the old way was costing.
                            // The search covers the objective, however big: at a flat 200 m a large one's guns all
                            // stood near its centre.
                            private _res = [_cPos, 200 max ([_cluster, "size", 200] call ALIVE_fnc_hashGet), 10, _usedArtyPositions, 25, _debug] call ALiVE_fnc_findBatterySpawnPosition;

                            if (count _res >= 2) then {
                                _safePos = _res select 0;
                                _safeDir = _res select 1;
                            };

                            if (count _safePos > 0) then {
                                _usedArtyPositions pushBack _safePos;
                                private _crewedProfiles = [_artyClass, _side, _artySourceFaction, "PRIVATE", _safePos, _safeDir, false, _artySourceFaction] call ALIVE_fnc_createProfilesCrewedVehicle;
                                // The On unit spawn scripts go on the crew, as they do for the module's other groups.
                                [_crewedProfiles select 0, "onEachSpawn", _onEachSpawn] call ALIVE_fnc_profileEntity;
                                [_crewedProfiles select 0, "onEachSpawnOnce", _onEachSpawnOnce] call ALIVE_fnc_profileEntity;
                                _countProfiles = _countProfiles + 2;
                                _gunsPlaced = _gunsPlaced + 1;
                            };
                        };

                        if (_gunsPlaced > 0) then {
                            if (_debug) then {
                                ["MP [%1] - Artillery battery composed from vehicles: %2 x %3 at grid %4", _faction, _gunsPlaced, _artyClass, mapGridPosition _cPos] call ALiVE_fnc_dump;
                            };
                        } else {
                            if (_debug) then {
                                ["MP [%1] - Artillery battery %2: no clear position near grid %3, skipped", _faction, _b, mapGridPosition _cPos] call ALiVE_fnc_dump;
                            };
                        };
                    };
                };
            };
                PROFILE_SCOPE_END(MPARTILLERY)
            };


            PROFILE_SCOPE(MPAMBIENTVEHICLES, "ALiVE MP startup: ambient land vehicles")
            // Spawn ambient vehicles

            private ["_countLandUnits","_carClasses","_armorClasses","_landClasses","_supportCount","_supportMax","_supportClasses","_types",
            "_countBuildings","_parkingChance","_usedPositions","_building","_parkingPosition","_positionOK","_supportPlacement"];

            _countLandUnits = 0;

            if(_ambientVehicleAmount > 0) then {

                _carClasses = [0,_faction,"Car"] call ALiVE_fnc_findVehicleType;
                _armorClasses = [0,_faction,"Tank"] call ALiVE_fnc_findVehicleType;
                _landClasses = _carClasses + _armorClasses;
                _landClasses = _landClasses - ALiVE_PLACEMENT_VEHICLEBLACKLIST;

                private _staticFaction = [_faction] call ALiVE_fnc_factionCompilerGetConfigFaction;
                _supportClasses = [ALIVE_factionDefaultSupports,_staticFaction,[]] call ALIVE_fnc_hashGet;

                //["SUPPORT CLASSES: %1",_supportClasses] call ALIVE_fnc_dump;

                // if no supports found for the faction use side supplies
                if(count _supportClasses == 0) then {
                    _supportClasses = [ALIVE_sideDefaultSupports,_side] call ALIVE_fnc_hashGet;
                    ["Military Placement", _staticFaction, "supports", _side] call ALiVE_fnc_reportVanillaFallback;
                };

                if(count _landClasses == 0) then {
                    _landClasses = _landClasses + _supportClasses;
                }else{
                    _landClasses = _landClasses - _supportClasses;
                };

                //["LAND CLASSES: %1",_landClasses] call ALIVE_fnc_dump;

                if(count _landClasses > 0) then {

                    {

                        _supportCount = 0;
                        _supportMax = 0;

                        _nodes = [_x, "nodes"] call ALIVE_fnc_hashGet;

                        _buildings = [_nodes, ALIVE_militaryParkingBuildingTypes] call ALIVE_fnc_findBuildingsInClusterNodes;

                        //["BUILDINGS: %1",_buildings] call ALIVE_fnc_dump;

                        _countBuildings = count _buildings;
                        _parkingChance = 0.1 * _ambientVehicleAmount;

                        //["COUNT BUILDINGS: %1",_countBuildings] call ALIVE_fnc_dump;
                        //["CHANCE: %1",_parkingChance] call ALIVE_fnc_dump;

                        if(_countBuildings > 50) then {
                            _supportMax = 5;
                            _parkingChance = 0.1 * _ambientVehicleAmount;
                        };

                        if(_countBuildings > 40 && _countBuildings < 50) then {
                            _supportMax = 5;
                            _parkingChance = 0.2 * _ambientVehicleAmount;
                        };

                        if(_countBuildings > 30 && _countBuildings < 41) then {
                            _supportMax = 5;
                            _parkingChance = 0.3 * _ambientVehicleAmount;
                        };

                        if(_countBuildings > 20 && _countBuildings < 31) then {
                            _supportMax = 3;
                            _parkingChance = 0.4 * _ambientVehicleAmount;
                        };

                        if(_countBuildings > 10 && _countBuildings < 21) then {
                            _supportMax = 2;
                            _parkingChance = 0.6 * _ambientVehicleAmount;
                        };

                        if(_countBuildings > 0 && _countBuildings < 11) then {
                            _supportMax = 1;
                            _parkingChance = 0.7 * _ambientVehicleAmount;
                        };

                        //["SUPPORT MAX: %1",_supportMax] call ALIVE_fnc_dump;
                        //["CHANCE: %1",_parkingChance] call ALIVE_fnc_dump;

                        _usedPositions = [];

                        {
                            if(random 1 < _parkingChance) then {

                                _building = _x;

                                _supportPlacement = false;
                                if(_supportCount <= _supportMax) then {
                                    _supportPlacement = true;
                                    _vehicleClass = (selectRandom _supportClasses);
                                }else{
                                    _vehicleClass = (selectRandom _landClasses);
                                };

                                //["SUPPORT PLACEMENT: %1",_supportPlacement] call ALIVE_fnc_dump;
                                //["VEHICLE CLASS: %1",_vehicleClass] call ALIVE_fnc_dump;

                                _parkingPosition = [_vehicleClass,_building,[]] call ALIVE_fnc_getParkingPosition;

                                if (count _parkingPosition == 2) then {

                                    private _positionOK = true;

                                    {
                                        _position = _x select 0;
                                        if((_parkingPosition select 0) distance _position < 10) then {
                                            _positionOK = false;
                                        };
                                    } forEach _usedPositions;

                                    //["POS OK: %1",_positionOK] call ALIVE_fnc_dump;

                                    if(_positionOK) then {
                                        // The trailing `,[],true` previously here passed `true`
                                        // as the 9th positional arg, which maps to `_isSPE` per
                                        // ALiVE_fnc_createProfileVehicle's params block. That
                                        // flagged every ambient mil vehicle as SPE and skipped
                                        // the unified spawn-position validator at activation
                                        // time (fnc_profileVehicle.sqf:549 gates the validator
                                        // call behind `if !(_isSPE)`). On non-SPE maps that
                                        // meant ambient mil vehicles materialised at the raw
                                        // parking position with no bbox-aware footprint check
                                        // and no settle window - causing spawn-clip explosions
                                        // at military bases. Drop the trailing args so _cargo
                                        // and _isSPE fall back to their defaults ([] and false)
                                        // and the validator engages on activation. Same fix
                                        // applied to mil_placement_custom/fnc_CMP.sqf:939.
                                        private _placedProfile = [_vehicleClass,_side,_faction,_parkingPosition select 0,_parkingPosition select 1,false,_faction] call ALIVE_fnc_createProfileVehicle;
                                        // Remember which module placed it: a label only, it does not pin the vehicle.
                                        if (!isNil "_placedProfile" && {_placedProfile isEqualType []}) then { if (isNil "ALIVE_profilePlacedBy") then { ALIVE_profilePlacedBy = [] call ALIVE_fnc_hashCreate }; [ALIVE_profilePlacedBy, [_placedProfile, "profileID"] call ALIVE_fnc_hashGet, "mp"] call ALIVE_fnc_hashSet };

                                        _countLandUnits = _countLandUnits + 1;

                                        _usedPositions pushback _parkingPosition;

                                        if(_supportPlacement) then {
                                            _supportCount = _supportCount + 1;
                                        };
                                    };
                                };
                            };

                        } forEach _buildings;

                    } forEach _clusters;
                };
            };
            PROFILE_SCOPE_END(MPAMBIENTVEHICLES)


            // DEBUG -------------------------------------------------------------------------------------
            if(_debug) then {
                ["MP [%1] - Ambient land units placed: %2",_faction,_countLandUnits] call ALiVE_fnc_dump;
            };
            // DEBUG -------------------------------------------------------------------------------------


            PROFILE_SCOPE(MPMAINFORCE, "ALiVE MP startup: garrisons guards and reserves")
            // Spawn the main force

            private ["_countArmored","_countMechanized","_countMotorized","_countInfantry",
            "_countAir","_countSpecOps","_groups","_motorizedGroups","_infantryGroups","_group","_groupPerCluster","_totalCount","_center","_size","_position",
            "_groupCount","_clusterCount"];

            // DEBUG -------------------------------------------------------------------------------------
            if(_debug) then {
                ["MP [%1] - Size: %2",_faction,_size] call ALiVE_fnc_dump;
            };
            // DEBUG -------------------------------------------------------------------------------------

            _countArmored = 0;
            _countMechanized = 0;
            _countMotorized = 0;
            _countInfantry = 0;
            _countAir = 0;
            _countSpecOps = 0;



            // DEBUG -------------------------------------------------------------------------------------
            if(_debug) then {
                ["MP [%1] - TYPE: %2", _faction, _type] call ALiVE_fnc_dump;
            };
            // DEBUG -------------------------------------------------------------------------------------
            // Force Composition
            switch(_type) do {
                case "Armored": {
                    _countArmored = round((_size / 20) * 0.5);
                    _countMechanized = floor((_size / 12) * random(0.2));
                    _countMotorized = floor((_size / 12) * random(0.2));
                    _countInfantry = round((_size / 10) * 0.5);
                    _countAir = floor((_size / 30) * random(0.1));
                    _countSpecOps = round((_size / 25) * 0.5);
                };
                case "Mechanized": {
                    _countMechanized = round((_size / 12) * 0.5);
                    _countArmored = floor((_size / 20) * random(0.2));
                    _countMotorized = floor((_size / 12) * random(0.2));
                    _countInfantry = round((_size / 10) * 0.5);
                    _countAir = floor((_size / 30) * random(0.1));
                    _countSpecOps = round((_size / 25) * 0.5);
                };
                case "Motorized": {
                    _countMotorized = round((_size / 12) * 0.5);
                    _countMechanized = floor((_size / 12) * random(0.2));
                    _countArmored = floor((_size / 20) * random(0.2));
                    _countInfantry = round((_size / 10) * 0.5);
                    _countAir = floor((_size / 30) * random(0.1));
                    _countSpecOps = round((_size / 25) * 0.5);
                };
                case "Infantry": {
                    _countInfantry = round((_size / 10) * 0.8);
                    _countMotorized = floor((_size / 12) * random(0.2));
                    _countMechanized = floor((_size / 12) * random(0.2));
                    _countArmored = floor((_size / 20) * random(0.2));
                    _countAir = floor((_size / 30) * random(0.1));
                    _countSpecOps = round((_size / 25) * 0.5);
                };
                case "Air": {
                    _countAir = round((_size / 30) * 0.5);
                    _countInfantry = round((_size / 10) * 0.5);
                    _countMotorized = floor((_size / 12) * random(0.2));
                    _countMechanized = floor((_size / 12) * random(0.2));
                    _countArmored = floor((_size / 20) * random(0.2));
                    _countSpecOps = round((_size / 25) * 0.5);
                };
                case "Specops": {
                    // Aircraft at the small random share the other ground weightings give them; this
                    // was the Air weighting's share, copied from the Air weighting's case.
                    _countAir = floor((_size / 30) * random(0.1));
                    _countInfantry = round((_size / 10) * 0.5);
                    _countMotorized = floor((_size / 12) * random(0.2));
                    _countMechanized = floor((_size / 12) * random(0.2));
                    _countArmored = floor((_size / 20) * random(0.2));
                    _countSpecOps = round((_size / 10) * 0.5);
                };
            };

            if!(_customInfantryCount == 666) then {
                _countInfantry = _customInfantryCount; 
            };

            if!(_customMotorisedCount == 666) then {
                _countMotorized = _customMotorisedCount;
            };

            if!(_customMechanisedCount == 666) then {
                _countMechanized = _customMechanisedCount;
            };

            if!(_customArmourCount == 666) then {
                _countArmored = _customArmourCount;
            };

            if!(_customSpecOpsCount == 666) then {
                _countSpecOps = _customSpecOpsCount;
            };

            // #887 groundwork - opt-in artillery sections ride the normal group
            // pipeline; OPCOM already buckets them as an artillery force class
            private _countArtillery = 0;
            if (_placeArtillery) then {
                _countArtillery = (floor (_size / 100)) max 1;
            };



          
            private _guardProbabilityCount = [_countInfantry,[_logic, "guardProbability"] call MAINCLASS] call ALIVE_fnc_infantryGuardProbabilityCount;
            // an exact count typed beside the dropdown wins, capped like the dropdown by the infantry there is (19 Oct 2026)
            private _guardCountTyped = format ["%1", _logic getVariable ["guardCount", ""]];
            if (_guardCountTyped != "") then { _guardProbabilityCount = ((round parseNumber _guardCountTyped) min (_countInfantry - 1)) max 0 };

            if(_debug) then {
	            ["MP [%1] - Garrison _guardProbabilityCount: %2", _faction, _guardProbabilityCount] call ALIVE_fnc_dump;
            };
            
            if (_guardProbabilityCount > 0) then {
              _countInfantry = _countInfantry - _guardProbabilityCount;
            };

            if (_debug) then {
                ["MP [%1] - Main force creation ",_faction] call ALiVE_fnc_dump;
                ["Count Armor: %1",_countArmored] call ALIVE_fnc_dump;
                ["Count Artillery: %1",_countArtillery] call ALIVE_fnc_dump;
                ["Count Mech: %1",_countMechanized] call ALIVE_fnc_dump;
                ["Count Motor: %1",_countMotorized] call ALIVE_fnc_dump;
                ["Count Air: %1",_countAir] call ALIVE_fnc_dump;
                ["Count Infantry: %1",_countInfantry] call ALIVE_fnc_dump;
                ["Count Garrison Infantry: %1",_guardProbabilityCount] call ALIVE_fnc_dump;
                ["Count Spec Ops: %1",_countSpecOps] call ALIVE_fnc_dump;
            };


            // Assign groups
            _groups = [];

            for "_i" from 0 to _countArmored -1 do {
                _group = ["Armored",_faction] call ALIVE_fnc_configGetRandomGroup;
                if!(_group == "FALSE") then {
                    _groups pushback _group;
                };
            };

            for "_i" from 0 to _countMechanized -1 do {
                _group = ["Mechanized",_faction] call ALIVE_fnc_configGetRandomGroup;
                if!(_group == "FALSE") then {
                    _groups pushback _group;
                }
            };

            private _artilleryWarned = false;
            private _artilleryGroupNames = [];
            private _artyZoneUsed = [];
            private _artilleryFallback = 0;
            // rocket artillery (4-5km minimum range) has nothing to shoot at
            // on small terrains - defer rocket groups there and compose howitzer
            // batteries from the faction's vehicles instead
            private _smallMapForRockets = worldSize < 10240;
            // the vehicles a battery may use, and groups of the chosen kind: up to two dozen draws, keeping those whose guns are
            // of that kind. The draw is random, so it is a sample; a miss only means the battery is built from vehicles
            private _artySourceFaction = if (_artilleryFaction != "") then {_artilleryFaction} else {_faction};
            (if (_countArtillery > 0) then { [_artySourceFaction call ALIVE_fnc_configGetFactionArtilleryVehicles, _artilleryType, _smallMapForRockets] call ALIVE_fnc_selectArtilleryClasses } else { [[], ""] }) params ["_artyClasses","_artyPickNote"];
            private _typedGroups = [];
            if (_artilleryType != "ANY" && {_artilleryFaction == ""} && {_countArtillery > 0}) then {
                for "_i" from 1 to 24 do {
                    private _g = ["Artillery",_faction] call ALIVE_fnc_configGetRandomGroup;
                    // an empty draw means the faction has none, and every further draw would warn again
                    if (_g == "FALSE") exitWith {};
                    if (_g != "FALSE" && {!(_g in _typedGroups)} && {([_faction, _g] call ALIVE_fnc_groupArtilleryType) == _artilleryType}) then { _typedGroups pushBack _g };
                };
            };
            // nothing of that kind anywhere: say so once and run exactly as Any
            if (_countArtillery > 0 && {_artilleryType != "ANY"} && {_artyPickNote != ""} && {count _typedGroups == 0}) then {
                ["MP [%1] - Place Artillery: %2 has no %3 artillery groups or vehicles, placing what it has",_faction,_artySourceFaction,_artilleryType] call ALiVE_fnc_dump;
                _artilleryType = "ANY";
                _artyPickNote = "";
            };
            if (_countArtillery > 0 && _debug) then {
                ["MP [%1] - Place Artillery: type %2, candidates from %3: %4, typed groups: %5",_faction,_artilleryType,_artySourceFaction,_artyClasses,_typedGroups] call ALiVE_fnc_dump;
            };

            if (_artilleryFaction != "") then {
                // attached batteries come from the donor faction - the group
                // pipeline is single-faction, so every battery is composed
                // directly from the donor's artillery vehicles below
                _artilleryFallback = _countArtillery;
                if (_countArtillery > 0 && _debug) then {
                    ["MP [%1] - Place Artillery: composing %2 batteries from donor faction %3",_faction,_countArtillery,_artilleryFaction] call ALiVE_fnc_dump;
                };
            } else {
            for "_i" from 0 to _countArtillery -1 do {
                _group = if (_artilleryType != "ANY") then { if (count _typedGroups > 0) then { selectRandom _typedGroups } else { "FALSE" } } else { ["Artillery",_faction] call ALIVE_fnc_configGetRandomGroup };
                if!(_group == "FALSE") then {
                    if (_smallMapForRockets && {[_faction, _group] call ALIVE_fnc_groupIsRocketArtillery}) then {
                        _artilleryFallback = _artilleryFallback + 1;
                        if (!_artilleryWarned) then {
                            _artilleryWarned = true;
                            ["MP [%1] - Place Artillery: %2 is rocket artillery, out-ranged by this terrain (worldSize %3) - composing a howitzer battery instead",_faction,_group,worldSize] call ALiVE_fnc_dump;
                        };
                    } else {
                        _groups pushback _group;
                        _artilleryGroupNames pushback _group;
                    };
                } else {
                    // no artillery group - compose this battery directly from
                    // the faction's artillery vehicles later in init (some
                    // factions have the vehicles but define no groups)
                    _artilleryFallback = _artilleryFallback + 1;
                    if (!_artilleryWarned) then {
                        _artilleryWarned = true;
                        ["MP [%1] - Place Artillery: the faction has no %2Artillery groups - composing batteries from its artillery vehicles instead",_faction,if (_artilleryType == "ANY") then {""} else {_artilleryType + " "}] call ALiVE_fnc_dump;
                    };
                };
            };
            };

            // place any batteries the group pull could not provide (block is
            // defined earlier in init where the AA machinery lives; calling it
            // here means the shortfall above is populated)
            call _fnc_placeFallbackArtillery;

            if(_countMotorized > 0) then {

                _motorizedGroups = [];

                for "_i" from 0 to _countMotorized -1 do {
                    _group = ["Motorized",_faction] call ALIVE_fnc_configGetRandomGroup;
                    if!(_group == "FALSE") then {
                        _motorizedGroups pushback _group;
                    };
                };

                if(count _motorizedGroups == 0) then {
                    for "_i" from 0 to _countMotorized -1 do {
                        _group = ["Motorized_MTP",_faction] call ALIVE_fnc_configGetRandomGroup;
                        if!(_group == "FALSE") then {
                            _motorizedGroups pushback _group;
                        };
                    };
                };

                _groups = _groups + _motorizedGroups;
            };

            _infantryGroups = [];
            for "_i" from 0 to _countInfantry -1 do {
                _group = ["Infantry",_faction] call ALIVE_fnc_configGetRandomGroup;
                if!(_group == "FALSE") then {
                    _infantryGroups pushback _group;
                }
            };

            for "_i" from 0 to _countSpecOps -1 do {
                _group = ["SpecOps",_faction] call ALIVE_fnc_configGetRandomGroup;
                if!(_group == "FALSE") then {
                    _infantryGroups pushback _group;
                };
            };

            // Capture the infantry index range BEFORE the air block extends
            // _groups further. The reserve-pool logic below classes the
            // groups ahead of it as vehicle groups and the ones inside it as
            // infantry; Readiness holds back some of each, and air groups
            // after it always activate at mission start. Indices reflect
            // ACTUAL placements: configGetRandomGroup may return "FALSE" for
            // missing categories, so post-blacklist counts can be less than
            // the requested counts.
            private _groupsBeforeInfantry = +_groups;
            private _infantryGroupStart = count _groups;
            _groups = _groups + _infantryGroups;
            private _infantryGroupEnd = count _groups;

            if (_placeHelis || _placePlanes) then {
                for "_i" from 0 to _countAir -1 do {
                    _group = ["Air",_faction] call ALIVE_fnc_configGetRandomGroup;
                    if!(_group == "FALSE") then {
                        _groups pushback _group;
                    };
                };
            };

            _groups = _groups - ALiVE_PLACEMENT_GROUPBLACKLIST;
            _infantryGroups = _infantryGroups - ALiVE_PLACEMENT_GROUPBLACKLIST;
            // Blacklist subtraction can shift indices. Recompute the
            // infantry boundary by re-finding the start position. The
            // first infantry group's config name is the marker.
            if (count _infantryGroups > 0) then {
                _infantryGroupStart = _groups find (_infantryGroups select 0);
                if (_infantryGroupStart < 0) then { _infantryGroupStart = 0 };
                _infantryGroupEnd = _infantryGroupStart + (count _infantryGroups);
            } else {
                // No infantry: the groups ahead of where it would have started are still the
                // vehicle groups, so Readiness applies to them. A boundary of 0 classed none
                // of them as a vehicle, and every one was placed active.
                _infantryGroupStart = count (_groupsBeforeInfantry - ALiVE_PLACEMENT_GROUPBLACKLIST);
                _infantryGroupEnd = _infantryGroupStart;
            };

            // DEBUG -------------------------------------------------------------------------------------
            if(_debug) then {
                ["MP [%1] - Groups ",_groups] call ALiVE_fnc_dump;
            };
            // DEBUG -------------------------------------------------------------------------------------


            // Position and create groups
            _groupCount = count _groups;
            _clusterCount = count _clusters;
            _groupPerCluster = floor(_groupCount / _clusterCount);
            // Groups that don't divide evenly go one each to the first objectives. Left out, they
            // were never placed.
            private _groupsLeftOver = _groupCount - (_groupPerCluster * _clusterCount);
            _totalCount = 0;

            // Groups at camps and fieldworks (Spicy, #1175): a random camp or a fieldwork objective took the same share of
            // the force and the same garrison as a town or a base, so a small camp could hold four groups or more. Typed,
            // the setting caps every group placed at one, its garrison included; the groups it holds back go to the module's
            // other objectives. Blank (the default, and every older mission) leaves the shares as they were.
            private _smallCap = -1;
            private _smallTyped = format ["%1", [_logic, "smallObjectiveGroups"] call MAINCLASS];
            if (_smallTyped != "") then { _smallCap = (round parseNumber _smallTyped) max 0 };
            private _shareOf = [];
            for "_i" from 0 to _clusterCount - 1 do { _shareOf pushBack (_groupPerCluster + ([0, 1] select (_i < _groupsLeftOver))) };
            // Groups by Objective Size (#1218): shared out by each objective's size instead of evenly, so a town takes more
            // groups than a hamlet. Every objective that would hold one evenly still does. On by default; No shares evenly.
            // Size alone gave a lone building with a wide footprint as many groups as a packed town of the same radius
            // (Spicy, Kujari: 176 m and 150 m), so the weight is size times the square root of the building count: a town
            // of 25 buildings weighs five times a lone building of the same size, without one city taking every group
            private _bySize = (format ["%1", [_logic, "groupsByObjectiveSize"] call MAINCLASS]) == "true";
            if (_bySize && {_clusterCount > 1}) then {
                private _total = 0; { _total = _total + _x } forEach _shareOf;
                private _builds = _clusters apply { (count ([_x, "nodes", []] call ALiVE_fnc_hashGet)) max 1 };
                private _sizes = _clusters apply { ([_x, "size", 100] call ALiVE_fnc_hashGet) max 50 };
                { _sizes set [_forEachIndex, _x * sqrt (_builds select _forEachIndex)] } forEach _sizes;
                private _sum = 0; { _sum = _sum + _x } forEach _sizes;
                private _floor = [0, 1] select (_total >= _clusterCount);
                private _exact = _sizes apply { (_total - _floor * _clusterCount) * _x / _sum };
                _shareOf = _exact apply { _floor + floor _x };
                // what rounding down left over goes to the objectives that lost most to it
                private _left = _total; { _left = _left - _x } forEach _shareOf;
                private _order = []; { _order pushBack [_x - floor _x, _forEachIndex] } forEach _exact;
                _order sort false;
                for "_k" from 0 to _left - 1 do { private _j = (_order select _k) select 1; _shareOf set [_j, (_shareOf select _j) + 1] };
                // Fewer groups than objectives: as many objectives hold one as with the even share, the largest of
                // them, so none holds two while one that would have had a group is left empty
                if (_total < _clusterCount) then {
                    private _bySz = []; { _bySz pushBack [_x, _forEachIndex] } forEach _sizes;
                    _bySz sort false;
                    _shareOf = _sizes apply {0};
                    for "_k" from 0 to _total - 1 do { _shareOf set [(_bySz select _k) select 1, 1] };
                };
                // size m/buildings:groups for each objective, 40 to a line, as the RPT cuts a line at about 1000 characters
                private _each = []; { _each pushBack format ["%1/%2:%3", round ([_x, "size", 100] call ALiVE_fnc_hashGet), _builds select _forEachIndex, _shareOf select _forEachIndex] } forEach _clusters;
                for "_k" from 0 to _clusterCount - 1 step 40 do {
                    ["MP %1 - Groups by objective size (m/buildings:groups), objectives %2-%3 of %4: %5", _faction, _k + 1, (_k + 40) min _clusterCount, _clusterCount,
                        (_each select [_k, 40]) joinString " "] call ALiVE_fnc_dump;
                };
            };
            if (_smallCap >= 0) then {
                private _small = _clusters apply { [_x, "smallObjective", false] call ALiVE_fnc_hashGet };
                private _others = [];
                private _spare = 0;
                {
                    if (_x) then {
                        private _room = (_smallCap - (_guardProbabilityCount min _smallCap)) max 0;
                        if ((_shareOf select _forEachIndex) > _room) then { _spare = _spare + (_shareOf select _forEachIndex) - _room; _shareOf set [_forEachIndex, _room] };
                    } else { _others pushBack _forEachIndex };
                } forEach _small;
                private _held = _spare;
                if (_others isNotEqualTo []) then {
                    // to the objectives holding the fewest first, so the spare evens out
                    while { _spare > 0 } do {
                        private _least = _others select 0;
                        { if ((_shareOf select _x) < (_shareOf select _least)) then { _least = _x } } forEach _others;
                        _shareOf set [_least, (_shareOf select _least) + 1];
                        _spare = _spare - 1;
                    };
                };
                ["MP %1 - Groups at camps and fieldworks capped at %2: %3 of %4 objectives are camps or fieldworks, %5 groups held back from them%6", _faction, _smallCap, {_x} count _small, _clusterCount, _held,
                    if (_spare > 0) then { format [", %1 not placed as no other objective can take them", _spare] } else { ", placed at the other objectives" }] call ALiVE_fnc_dump;
            };

            // Each objective takes the next run of the list, and the list is vehicles, then infantry, then air, so the first
            // objectives got every vehicle group and the rest infantry only (A. Ares on Discord, 27 Oct). Dealt instead as
            // cards round a table: objective 1 takes groups 1, N+1, 2N+1..., objective 2 takes 2, N+2..., the same number
            // each as before. A group's kind goes with it, as the kind used to be read from where it sat in the list
            private _groupKinds = [];
            for "_i" from 0 to _groupCount - 1 do {
                _groupKinds pushBack (if (_i < _infantryGroupStart) then { "vehicle" } else { ["air", "infantry"] select (_i < _infantryGroupEnd) });
            };
            if (_clusterCount > 1 && {_groupCount > _clusterCount}) then {
                private _dealt = [];
                if (_smallCap < 0 && {!_bySize}) then {
                    for "_c" from 0 to _clusterCount - 1 do {
                        for "_i" from _c to _groupCount - 1 step _clusterCount do { _dealt pushBack _i };
                    };
                } else {
                    // the same round of the table, passing over an objective once it holds its share (#1175)
                    private _hands = _shareOf apply { [] };
                    private _c = -1;
                    for "_i" from 0 to _groupCount - 1 do {
                        private _turns = 0;
                        _c = (_c + 1) mod _clusterCount;
                        while { _turns < _clusterCount && {count (_hands select _c) >= (_shareOf select _c)} } do { _c = (_c + 1) mod _clusterCount; _turns = _turns + 1 };
                        if (_turns < _clusterCount) then { (_hands select _c) pushBack _i };
                    };
                    { _dealt append _x } forEach _hands;
                    // groups no objective can take (every one a full camp) go last, past the shares, and are not placed
                    for "_i" from 0 to _groupCount - 1 do { if !(_i in _dealt) then { _dealt pushBack _i } };
                };
                _groups = _dealt apply { _groups select _x };
                _groupKinds = _dealt apply { _groupKinds select _x };
            };

            if(_groupCount > 0) then {
                // Reserve-pool placement model (v2). `Readiness` controls
                // what fraction of the configured force - both infantry
                // AND vehicle groups - activates at mission start. The
                // remainder stays in per-cluster reserve pools and wakes
                // when active losses cross the activation threshold (see
                // fnc_activateReserve).
                //
                // Reserve modes:
                //   Infantry reserve: group config held in pool; on
                //     activation, the group is spawned at a candidate
                //     building.
                //   Vehicle reserve: vehicle profile is created EMPTY
                //     at the parking position via createProfilesUnCrewedVehicle
                //     (so the world looks fully kitted out from start);
                //     the crew config is held in the pool. On activation,
                //     crew is added to the existing empty entity profile
                //     and a despawn / spawn cycle materialises the men
                //     inside the parked vehicle.
                //
                // Air groups always activate at mission start regardless
                // of Readiness - the air placement path uses the air
                // spawn validator and isn't covered by this reserve model.
                //
                // `activePatrolPercent` splits the ACTIVE force between
                // patrolling (ambientMovement) and garrisoning buildings
                // (garrison command).
                private _readinessLevel = parseNumber([_logic, "readinessLevel"] call MAINCLASS);
                private _activePatrolPercent = parseNumber([_logic, "activePatrolPercent"] call MAINCLASS);
                private _vehicleEmptyLocked = (parseNumber([_logic, "reserveEmptyVehicleLocked"] call MAINCLASS)) > 0;
                // Vehicle / infantry boundary. Groups [0, _infantryGroupStart)
                // are vehicles (armoured / mechanised / motorised);
                // [_infantryGroupStart, _infantryGroupEnd) are infantry +
                // specops; [_infantryGroupEnd, _) are air.
                private _vehicleGroupCount = _infantryGroupStart;
                private _vehicleActiveCount = round (_vehicleGroupCount * _readinessLevel);
                private _infantryGroupCount = _infantryGroupEnd - _infantryGroupStart;
                private _infantryActiveCount = round (_infantryGroupCount * _readinessLevel);
                // Total active = all groups minus reserves (vehicle + infantry).
                // Air groups are always active.
                private _activeCount = _groupCount
                    - (_vehicleGroupCount - _vehicleActiveCount)
                    - (_infantryGroupCount - _infantryActiveCount);
                // Garrison budget applies to INFANTRY only - vehicle groups
                // always go to ambientMovement (the garrison command is a
                // building-occupation pattern that doesn't translate to
                // crewed trucks). Compute against infantry active count so
                // _activePatrolPercent scales the infantry-in-buildings vs
                // infantry-on-patrol split, leaving vehicles to always
                // patrol roads regardless of the percentage.
                private _garrisonCount = round (_infantryActiveCount * (1 - _activePatrolPercent));
                // Per-iteration trackers. _totalCount is the global index
                // into _groups; these are decision counters for the
                // garrison-split + reserve-cutoff thresholds.
                private _activePlacedCount = 0;
                private _infantryActivePlacedCount = 0;
                private _vehicleActivePlacedCount = 0;
                // Readiness is shared out as the groups are handed out, not used up first: each group is active while
                // the actives so far of its kind are short of Readiness times the groups of that kind seen so far.
                // With 0.5 that alternates active and reserve across the objectives. Used up first, the first
                // objectives got every active group and the rest only reserves, which stay empty until a player
                // comes near and so gave the AI Commander nothing to fight with there (F037). The total is unchanged.
                private _vehicleSeen = 0;
                private _infantrySeen = 0;

                // Helper: extract the first LandVehicle classname from a
                // CfgGroups class. Used to identify which vehicle to park
                // empty when a vehicle group goes into reserve. Returns
                // "" if the group has no LandVehicle entry - that group
                // then falls through to active placement.
                //
                // Filter rationale: only true LandVehicles (Car / Truck /
                // Tank / APC / wheeled-AA-mount) are reservable. Static
                // weapons (mortars, ground-mounted AA, radars like the
                // P-37 "Bar Lock") and StaticWeapon-derived classes are
                // EXCLUDED - empty parked radars look wrong and aren't
                // what mission-makers want from a "vehicle reserve"
                // mechanic. They always activate at mission start
                // through the existing flow.
                private _fnc_getGroupVehicleClass = {
                    params ["_groupClass", "_groupFaction"];
                    private _config = [_groupFaction, _groupClass] call ALIVE_fnc_configGetGroup;
                    if (count _config == 0) exitWith { "" };
                    private _result = "";
                    for "_i" from 0 to (count _config - 1) do {
                        if (_result != "") exitWith {};
                        private _entry = _config select _i;
                        if (isClass _entry) then {
                            private _vehicle = getText (_entry >> "vehicle");
                            if (_vehicle isKindOf "LandVehicle") then {
                                _result = _vehicle;
                            };
                        };
                    };
                    _result
                };

                // Helper: does a CfgGroups class hold a static weapon or an artillery piece anywhere in it?
                // A woken vehicle reserve only brings back the first vehicle it parked, so a group like that
                // is kept active instead: parked, its guns would never appear.
                private _fnc_groupHasGun = {
                    params ["_groupClass", "_groupFaction"];
                    private _config = [_groupFaction, _groupClass] call ALIVE_fnc_configGetGroup;
                    if (count _config == 0) exitWith { false };
                    ((("true" configClasses _config) findIf {
                        private _veh = getText (_x >> "vehicle");
                        _veh isKindOf "StaticWeapon" || {_veh isKindOf "LandVehicle" && {[_veh] call ALIVE_fnc_isArtillery}}
                    }) > -1)
                };

                // Groups with a gun are always placed active and take no share of Readiness (see
                // _gunForcedActive below), so the vehicle share is worked out over the other vehicle groups.
                _vehicleActiveCount = round ((_vehicleGroupCount - ({[_x, _faction] call _fnc_groupHasGun} count (_groups select [0, _vehicleGroupCount]))) * _readinessLevel);

                // Helper: cluster-aware parking-position lookup. The
                // unified validator's default 100 m radius is correct
                // for amb_civ_population (parking-spot semantics) but
                // tight against mil_placement clusters that can be
                // 150-500 m+ wide. With a tight radius, vehicles in
                // forested clusters fall through to random terrain
                // and AI drivers get stuck navigating trees.
                //
                // Cascade:
                //   1. Validator at cluster-aware radius (size + 100,
                //      min 200) seeded from a random pick inside the
                //      cluster, pref="road" - Stage 1 centre + Stage 2
                //      road graph. Roadside hit is the desired outcome.
                //   2. Same radius, pref="auto" - lets Stage 3 field
                //      heuristic find a flat clearing on heavily
                //      forested maps where no road is in reach.
                //   3. isFlatEmpty on the seed - if it's a stable
                //      flat patch, use it.
                //   4. Wide-radius retry - validator with cluster_size
                //      * 3 radius from cluster centre, pref="auto".
                //      Catches cases like Stratis's Air Station Mike-
                //      26 where the cluster sits in an airport zone
                //      and the access roads are hundreds of metres
                //      from where stages 1-3 sampled. The validator's
                //      bounded chain walk handles the wider radius
                //      without runaway cost.
                //   5. Truly last resort - 50 m offset from cluster
                //      centre. Mirrors the legacy fallback so we
                //      never block placement of a group; AI may still
                //      get stuck but mission init succeeds.
                //
                // Returns [pos, dir]. Always succeeds (last resort).
                private _fnc_findVehicleParkingPos = {
                    params ["_vehicleClass", "_clusterCenter", "_clusterSize"];
                    if (_vehicleClass == "") exitWith {
                        [_clusterCenter getPos [(random (_clusterSize / 2)) + 30, random 360], random 360]
                    };

                    // Gradient acceptance check applied to validator
                    // results before we accept them. The validator's
                    // Stage 1 (centre) only checks obstacles, NOT
                    // gradient - a sloped forest clearing passes the
                    // footprint check but parks the vehicle at a
                    // physics-unfriendly angle (rolls / sinks). A
                    // 0.4 m max-delta over 5 m radius is roughly
                    // ~5 deg - generous enough that legitimate gentle
                    // slopes pass, strict enough to reject hillsides.
                    private _fnc_isFlatEnough = {
                        params ["_pos"];
                        private _flat = _pos isFlatEmpty [-1, -1, 0.4, 5, 0, false, objNull];
                        count _flat >= 2
                    };

                    private _searchRadius = (_clusterSize + 100) max 200;
                    private _seedPos = _clusterCenter getPos [(random (_clusterSize / 2)) + 30, random 360];
                    private _seedDir = random 360;

                    // Stage A: validator pref="road". Validator's Stage
                    // 1 (centre check) only checks obstacles, not
                    // gradient - a sloped forest clearing can pass.
                    // Gradient-check the result; if the seed-pos
                    // accept is on a slope, fall through to the
                    // road/field stages which prefer flat ground.
                    private _result = [_vehicleClass, _seedPos, _searchRadius, "road", _seedDir] call ALiVE_fnc_findVehicleSpawnPosition;
                    if (count _result >= 2 && {[_result select 0] call _fnc_isFlatEnough}) exitWith { _result };

                    // Stage B: validator pref="auto" - Stage 3 field
                    // heuristic. Stage 3 already gradient-checks; but
                    // if Stage 1 accepted first (sloped seed) we'd
                    // skip Stage 3 internally, so re-check here too.
                    _result = [_vehicleClass, _seedPos, _searchRadius, "auto", _seedDir] call ALiVE_fnc_findVehicleSpawnPosition;
                    if (count _result >= 2 && {[_result select 0] call _fnc_isFlatEnough}) exitWith { _result };

                    // Stage C: flat seed. Only accept if the seed
                    // itself is gradient-clear (catches the case where
                    // the seed happened to land on grass clear of
                    // trees AND on flat ground).
                    if ([_seedPos] call _fnc_isFlatEnough) exitWith { [_seedPos, _seedDir] };

                    // Stage D: wide-radius retry from cluster centre.
                    // _maxDistance gates Stage 2's nearRoads seed and
                    // Stage 3's getPos sample radius - tripling
                    // cluster_size pulls in road segments and
                    // clearings well beyond the immediate pre-pick
                    // area. Useful when the cluster sits in airport-
                    // like terrain where stages A-C all fail.
                    _result = [_vehicleClass, _clusterCenter, _clusterSize * 3, "auto", _seedDir] call ALiVE_fnc_findVehicleSpawnPosition;
                    if (count _result >= 2 && {[_result select 0] call _fnc_isFlatEnough}) exitWith { _result };

                    // Stage E: truly last resort. 50 m offset from
                    // cluster centre. Mirrors the legacy fallback so
                    // we never block placement; AI may still get
                    // stuck but mission init succeeds.
                    [_clusterCenter getPos [50, random 360], _seedDir]
                };

                {
                    private ["_guardGroup","_guards","_center","_size","_profiles"];

                    // Capture the cluster ref - inner profile foreaches
                    // shadow the outer _x with their own _x (the profile),
                    // so we need the cluster reference under a stable name
                    // for tagging profiles back to it.
                    private _cluster = _x;
                    // a camp or fieldwork under the cap holds no more garrison groups than it allows (#1175)
                    private _guardProbabilityCount = if (_smallCap >= 0 && {[_cluster, "smallObjective", false] call ALiVE_fnc_hashGet}) then { _guardProbabilityCount min _smallCap } else { _guardProbabilityCount };

                    _center = [_x, "center"] call ALIVE_fnc_hashGet;
                    _size = [_x, "size"] call ALIVE_fnc_hashGet;

                    // Per-cluster reserve metadata. Initialised here even
                    // if reservePool ends up empty for this cluster -
                    // makes the PFH safe to iterate every cluster
                    // unconditionally.
                    //   reservePool         - [[_group,_faction,_onSpawn,_onSpawnOnce], ...]
                    //                         pending group configs awaiting activation
                    //   reserveActiveAtSpawn- count of active entity profiles created
                    //                         at mission start (for threshold check)
                    //   activeProfileIDs    - [profileID, ...] still-alive profile IDs
                    //                         tracked by the activation PFH; profiles
                    //                         get removed from the pool when killed,
                    //                         not when virtualised
                    //   lastReserveWake     - serverTime of last successful reserve
                    //                         activation (cooldown gate)
                    //   reserveModule       - back-ref to the placement module logic
                    //                         so the PFH can read live attribute values
                    //   reserveModuleClass  - MAINCLASS function ref (e.g. ALIVE_fnc_MP)
                    //                         so the shared activateReserve in addons/main
                    //                         can dispatch attribute reads to this module
                    [_x, "reservePool", []] call ALiVE_fnc_hashSet;
                    [_x, "reserveActiveAtSpawn", 0] call ALiVE_fnc_hashSet;
                    [_x, "activeProfileIDs", []] call ALiVE_fnc_hashSet;
                    [_x, "lastReserveWake", -999] call ALiVE_fnc_hashSet;
                    [_x, "reserveModule", _logic] call ALiVE_fnc_hashSet;
                    [_x, "reserveModuleClass", MAINCLASS] call ALiVE_fnc_hashSet;
                    

                    if(_debug) then {
                      ["MP [%1] - Garrison _guardProbabilityCount: %2", _faction, _guardProbabilityCount] call ALiVE_fnc_dump;           
                    };
            
                    private _guardRadius = parseNumber([_logic, "guardRadius"] call MAINCLASS);
                    // How far vehicle patrols drive, and the area every patrol keeps to (WoodenPlankGames, 30 Oct).
                    // Handed to each patrol command, and to reserves through the module.
                    private _patrolAreas = [[], []];
                    if (([_logic, "patrolInsideTAOR"] call MAINCLASS) isEqualTo "true") then {
                        _patrolAreas = [([_logic, "taor"] call MAINCLASS) select { [_x] call ALIVE_fnc_markerExists }, ([_logic, "blacklist"] call MAINCLASS) select { [_x] call ALIVE_fnc_markerExists }];
                    };
                    _logic setVariable ["ALiVE_patrolLimits", [parseNumber ([_logic, "vehiclePatrolRadius"] call MAINCLASS), _patrolAreas]];
                    private _guardPatrolPercentage = parseNumber([_logic, "guardPatrolPercentage"] call MAINCLASS);
                    private _garrisonPatrolBehaviour = toUpper ([_logic, "garrisonPatrolBehaviour"] call MAINCLASS);
                    // Preferred garrison buildings, still in the canonical Class=idx,idx;... string the
                    // attribute holds. Read once here beside the other garrison settings and threaded to
                    // each garrison command below; the seating code parses it. Empty means no override,
                    // which is what a mission that never touches the setting gets.
                    private _preferredGarrisonPositions = [_logic, "preferredGarrisonPositions"] call MAINCLASS;
                    if (isNil "_preferredGarrisonPositions" || {!(_preferredGarrisonPositions isEqualType "")}) then { _preferredGarrisonPositions = "" };
                    private _garrisonPatrolSpeed = toUpper ([_logic, "garrisonPatrolSpeed"] call MAINCLASS);
                		// Capped to match the search, which fnc_garrison holds at 700 m however
                		// large the objective. Military clusters barely reach that today, but a
                		// group scattered further than its garrison can sweep would sit outside
                		// its own search disc, and the two figures should not drift apart (#1016).
                		private _guardDistance = _size min 700;

                    // divert a share of the guard groups INTO the camp
                    // composition when this cluster spawned one - camps
                    // otherwise stand empty while their guards scatter
                    // around the cluster centre
                    private _campPos = [_cluster, "campSafePos", []] call ALiVE_fnc_hashGet;
                    private _campEnvelope = [_cluster, "campEnvelope", 50] call ALiVE_fnc_hashGet;
                    private _campSeats = [_cluster, "campSeats", 0] call ALiVE_fnc_hashGet;
                    private _compGuardCount = 0;
                    if (_garrisonCompositions && {_campPos isEqualType []} && {count _campPos > 0} && {_guardProbabilityCount > 0}) then {
                        // cap at guardCount - 1 so at least one garrison group
                        // always holds the objective itself - never send the
                        // whole guard force to a satellite camp. A lone single
                        // guard stays put and the camp goes unmanned
                        _compGuardCount = ((1 max (ceil (_campSeats / 8))) min (_guardProbabilityCount - 1)) max 0;
                        if (_debug) then {
                            ["MP [%1] - Diverting %2 of %3 guard groups to camp at %4", _faction, _compGuardCount, _guardProbabilityCount, mapGridPosition _campPos] call ALiVE_fnc_dump;
                        };
                    };

                    if(count _infantryGroups > 0 && _guardProbabilityCount > 0) then {
                     for "_i" from 0 to _guardProbabilityCount -1 do {

                        _guardGroup = (selectRandom _infantryGroups);
                        // camp-diverted iterations anchor at the composition
                        // with a tight jitter and command radius; the rest
                        // scatter across the cluster.
                        //
                        // The garrison searches the objective it was sent to
                        // hold, from that objective's centre and sized to it,
                        // rather than a guard radius around wherever it landed
                        // within it. A cluster's size is the distance from its
                        // centre to its farthest building, and the scatter just
                        // below uses that same figure, so a group could be put
                        // beyond reach of every building the objective has and
                        // on the largest ones some were. The guard radius is
                        // still passed and stays the floor of the search, and
                        // seats are still handed out nearest the group (#1016).
                        private _guardAnchor = _center;
                        private _guardJitter = _guardDistance;
                        private _thisRadius = _guardRadius;
                        private _thisSearchCentre = _center;
                        private _thisObjectiveSize = _size;
                        private _pinStationary = false;
                        if (_i < _compGuardCount) then {
                            _guardAnchor = _campPos;
                            _guardJitter = _campEnvelope * 0.5;
                            _thisRadius = _campEnvelope max 50;
                            // The camp is the objective for this leg: its
                            // structures are what the diverted guards man.
                            _thisSearchCentre = _campPos;
                            _thisObjectiveSize = _campEnvelope;
                            _pinStationary = true;
                        };
                        // Water-aware random pick around the anchor.
                        // CBA_fnc_RandPos doesn't check surface, so coastal
                        // clusters drop infantry profiles in water - they
                        // become ghosts (player never close enough to spawn).
                        // Up to 10 retries; fall back to the anchor.
                        private _guardPos = _guardAnchor;
                        for "_try" from 1 to 10 do {
                            private _candidate = [_guardAnchor, _guardJitter] call CBA_fnc_RandPos;
                            if (!surfaceIsWater _candidate) exitWith { _guardPos = _candidate };
                        };
                        _guards = [_guardGroup, _guardPos, random(360), true, _faction, false, false, "STEALTH", _onEachSpawn, _onEachSpawnOnce] call ALIVE_fnc_createProfilesFromGroupConfig;

                        // DEBUG -------------------------------------------------------------------------------------
                        if(_debug) then {
                          ["MP [%1] - Placing Garrison Guards - %2 at %3, %4 m from the objective centre (guard radius %5, objective size %6)", _faction, _guardGroup, mapGridPosition _guardPos, round (_guardPos distance2D _thisSearchCentre), round _thisRadius, round _thisObjectiveSize] call ALiVE_fnc_dump;
                        };
                        // DEBUG -------------------------------------------------------------------------------------

                        // Garrison & Patrols instead of the static garrison.
                        {
                            if (([_x,"type"] call ALiVE_fnc_HashGet) == "entity") then {
                              [_x, "setActiveCommand", ["ALIVE_fnc_garrison","spawn",[_thisRadius,"true",_thisSearchCentre,"",_guardProbabilityCount, _guardPatrolPercentage, _garrisonPatrolBehaviour, _garrisonPatrolSpeed, _preferredGarrisonPositions, true, _thisObjectiveSize, true, _logic getVariable ["ALiVE_fieldworkGarrison", false], _pinStationary]]] call ALIVE_fnc_profileEntity;
                              if (_pinStationary) then {
                                  // composition garrisons hold their posts - the
                                  // same pin roadblock guards use, honoured at
                                  // OPCOM's three re-task gates
                                  private _pid = [_x,"profileID",""] call ALiVE_fnc_HashGet;
                                  if (_pid != "") then {
                                      if (isNil "ALIVE_profileStationary") then { ALIVE_profileStationary = [] call ALIVE_fnc_hashCreate; };
                                      [ALIVE_profileStationary, _pid, true] call ALIVE_fnc_hashSet; if (isNil "ALIVE_profileStationaryBy") then { ALIVE_profileStationaryBy = [] call ALIVE_fnc_hashCreate }; [ALIVE_profileStationaryBy, _pid, "mp"] call ALIVE_fnc_hashSet;
                                  };
                              };
                            };
                        } forEach _guards;
                        _countProfiles = _countProfiles + count _guards;
                     };
                    };

                    // Add profiles (a camp or fieldwork already at its cap takes none, #1175)
                    if(_totalCount < _groupCount && {(_shareOf select _forEachIndex) > 0}) then {

                        // If there are several profiles per cluster place several profiles
                        if(_groupPerCluster > 0 || {(_shareOf select _forEachIndex) > 1}) then {

                            private _groupsHere = _shareOf select _forEachIndex;
                            for "_i" from 0 to _groupsHere -1 do {
                                private ["_command","_radius","_position","_garrisonPos"];

                                _group = _groups select _totalCount;

                                private _isVehicle = (_groupKinds select _totalCount) == "vehicle";
                                private _isInfantry = (_groupKinds select _totalCount) == "infantry";
                                private _isAir = (_groupKinds select _totalCount) == "air";
                                // Try to extract vehicle class only when this
                                // group is past the vehicle-active quota. If
                                // extraction succeeds we route to vehicle
                                // reserve; otherwise the group falls through
                                // to active placement.
                                private _vehicleReserveClass = "";
                                // A group with a static weapon or an artillery piece anywhere in it is always placed active:
                                // parked empty, a gun is one nobody fires, and a woken reserve only brings back its first
                                // vehicle. It takes no share of Readiness and stays out of the reserve threshold's count
                                // below. Active groups still use the helper to find their parking.
                                private _gunForcedActive = _isVehicle && {[_group, _faction] call _fnc_groupHasGun};
                                if (_isVehicle && {!_gunForcedActive} && {_vehicleActivePlacedCount >= round ((_vehicleSeen + 1) * _readinessLevel)}) then {
                                    _vehicleReserveClass = [_group, _faction] call _fnc_getGroupVehicleClass;
                                };
                                private _isVehicleReserve = _vehicleReserveClass != "";
                                private _isInfantryReserve = _isInfantry && {_infantryActivePlacedCount >= round ((_infantrySeen + 1) * _readinessLevel)};
                                private _isReserve = _isVehicleReserve || _isInfantryReserve;
                                if (_isVehicle && {!_gunForcedActive}) then { _vehicleSeen = _vehicleSeen + 1 };
                                if (_isInfantry) then { _infantrySeen = _infantrySeen + 1 };

                                if (_isReserve) then {
                                    private _reservePool = [_x, "reservePool"] call ALiVE_fnc_hashGet;
                                    if (_isVehicleReserve) then {
                                        // VEHICLE RESERVE - create empty vehicle
                                        // profile + matching empty entity profile
                                        // at a parking position near the cluster.
                                        // Crew config (the original group class)
                                        // gets held in the pool and added to the
                                        // entity at activation time.
                                        // Cluster-aware parking lookup via the
                                        // helper above - road > field > flat >
                                        // random fallback chain.
                                        private _parking = [_vehicleReserveClass, _center, _size] call _fnc_findVehicleParkingPos;
                                        private _vehiclePos = _parking select 0;
                                        private _vehicleDir = _parking select 1;
                                        if (surfaceIsWater _vehiclePos) then {
                                            // The same 20 tries an active group's start spot in the water gets: ten within 100 m of the
                                            // objective's centre, then ten out to its edge (700 m at most). Each dry one must be clear where
                                            // it stands or beside a road near it, and flat. Only when all 20 fail does it still take a point
                                            // 50 m from the centre, unchecked, which on a pier or islet can be the sea too.
                                            for "_try" from 1 to 20 do {
                                                private _candidate = _center getPos [([_size min 100, _size min 700] select (_try > 10)) * sqrt (random 1), random 360];
                                                if !(surfaceIsWater _candidate) then {
                                                    private _fit = [_vehicleReserveClass, _candidate, 30, "road", _vehicleDir] call ALiVE_fnc_findVehicleSpawnPosition;
                                                    if (count _fit >= 2 && {count ((_fit select 0) isFlatEmpty [-1, -1, 0.4, 5, 0, false, objNull]) >= 2}) then {
                                                        _vehiclePos = _fit select 0; _vehicleDir = _fit select 1;
                                                    };
                                                };
                                                if !(surfaceIsWater _vehiclePos) exitWith {};
                                            };
                                            if (surfaceIsWater _vehiclePos) then {
                                                _vehiclePos = _center getPos [50, random 360];
                                            };
                                        };
                                        private _emptyProfiles = [_vehicleReserveClass, _side, _faction, _vehiclePos, _vehicleDir, false, _faction] call ALIVE_fnc_createProfilesUnCrewedVehicle;
                                        private _profileEntity = _emptyProfiles select 0;
                                        private _profileVehicle = _emptyProfiles select 1;
                                        // Patch entity metadata to match what
                                        // createProfilesFromGroupConfig would
                                        // have set, so OPCOM / mil_intel /
                                        // damage-output classify correctly
                                        // once activation flips busy off.
                                        [_profileEntity, "objectType", _group select [(_group find ">") + 1]] call ALIVE_fnc_profileEntity;
                                        [_profileEntity, "aiBehaviour", "STEALTH"] call ALIVE_fnc_profileEntity;
                                        [_profileEntity, "onEachSpawn", _onEachSpawn] call ALIVE_fnc_profileEntity;
                                        [_profileEntity, "onEachSpawnOnce", _onEachSpawnOnce] call ALIVE_fnc_profileEntity;
                                        // OPCOM exclusion - cleared on activation.
                                        [_profileEntity, "busy", true] call ALIVE_fnc_profileEntity;
                                        [_profileVehicle, "busy", true] call ALIVE_fnc_profileVehicle;
                                        // Cluster home + lock-preference flag
                                        // (read at activation to decide whether
                                        // to lock the materialised vehicle).
                                        [_profileEntity, "homeCluster", _cluster] call ALiVE_fnc_HashSet;
                                        [_profileVehicle, "ALiVE_reserveLocked", _vehicleEmptyLocked] call ALiVE_fnc_HashSet;
                                        // Pool entry shape: type discriminator
                                        // at index 0 lets activation dispatch
                                        // on group identity. Store profile IDs
                                        // (strings) not profile array references
                                        // - the entity has homeCluster=_cluster
                                        // and the cluster has reservePool, so
                                        // pushing the array reference would
                                        // form a cycle (Recursive array error).
                                        private _vehicleProfileID = [_profileVehicle, "profileID"] call ALiVE_fnc_hashGet;
                                        private _entityProfileID = [_profileEntity, "profileID"] call ALiVE_fnc_hashGet;
                                        _reservePool pushBack ["VEHICLE", _group, _vehicleProfileID, _entityProfileID, _faction, _onEachSpawn, _onEachSpawnOnce];
                                        _countProfiles = _countProfiles + 2;
                                    } else {
                                        // INFANTRY RESERVE - hold the group config
                                        // for activation. No profile created yet.
                                        _reservePool pushBack ["INFANTRY", _group, _faction, _onEachSpawn, _onEachSpawnOnce];
                                    };
                                    [_x, "reservePool", _reservePool] call ALiVE_fnc_hashSet;
                                    _totalCount = _totalCount + 1;
                                } else {
                                    // Vehicle groups always patrol (ambientMovement
                                    // takes them onto the road network); only
                                    // infantry groups participate in the garrison
                                    // budget. _garrisonCount is sized against
                                    // infantry active count so the patrol
                                    // percentage is the infantry-on-patrol fraction.
                                    if (_isVehicle) then {
                                        _command = "ALIVE_fnc_ambientMovement";
                                        _radius = [_guardRadius,"SAFE",[0,0,0],_logic getVariable ["ALiVE_patrolLimits", []]];
                                    } else {
                                        if (_infantryActivePlacedCount < _garrisonCount) then {
                                            _command = "ALIVE_fnc_garrison";
                                            _garrisonPos = [_center, 50] call CBA_fnc_RandPos;
                                            _radius = [_guardRadius,"true",_center,"",_guardProbabilityCount, _guardPatrolPercentage, _garrisonPatrolBehaviour, _garrisonPatrolSpeed, _preferredGarrisonPositions, true, _size, true, _logic getVariable ["ALiVE_fieldworkGarrison", false]];
                                        } else {
                                            _command = "ALIVE_fnc_ambientMovement";
                                            _radius = [_guardRadius,"SAFE",[0,0,0],_logic getVariable ["ALiVE_patrolLimits", []]];

                                            // DEBUG -------------------------------------------------------------------------------------
                                            if(_debug) then {
                                                ["MP %2 - No more empty buildings (MP-01), lets patrol! calling ALIVE_fnc_ambientMovement, _guardRadius: %1", _guardRadius, _faction] call ALiVE_fnc_dump;
                                            };
                                            // DEBUG -------------------------------------------------------------------------------------
                                        };
                                    };

                                    if (isnil "_garrisonPos") then {
                                        // Within the objective: from halfway out to its edge. Up to 500 m past half its size put a
                                        // 200 m objective's patrols 600 m away.
                                        _position = (_center getPos [((_size / 2) + (random (_size / 2))), (random 360)]);
                                    } else {
                                        _position = [_garrisonPos, 50] call CBA_fnc_RandPos;
                                    };
                                    // For vehicle groups, route to a road-
                                    // validated parking spot via the cluster-
                                    // aware helper. Infantry keeps the random-
                                    // in-cluster pos (forest is fine for foot
                                    // troops; AI navigation handles trees).
                                    private _activeDir = random 360;
                                    private _activeVehClass = "";
                                    if (_isVehicle) then {
                                        _activeVehClass = [_group, _faction] call _fnc_getGroupVehicleClass;
                                        if (_activeVehClass != "") then {
                                            private _parking = [_activeVehClass, _center, _size] call _fnc_findVehicleParkingPos;
                                            _position = _parking select 0;
                                            _activeDir = _parking select 1;
                                        };
                                    };

                                    // An ALiVE_artillery marker near the objective takes its artillery groups too (fnc_findBatterySpawnPosition)
                                    private _inArtyZone = false;
                                    if (_group in _artilleryGroupNames) then {
                                        private _zoneSpot = [_center, 200 max _size, 10, _artyZoneUsed, 25, false, "field", true] call ALiVE_fnc_findBatterySpawnPosition;
                                        if (count _zoneSpot >= 2) then { _position = _zoneSpot select 0; _activeDir = _zoneSpot select 1; _artyZoneUsed pushBack _position; _inArtyZone = true };
                                    };
                                    // A start spot in the water gets 20 more tries: ten within 100 m of the objective's centre, where
                                    // a garrison starts, then ten out to 700 m, as far as a garrison looks for its buildings. A
                                    // vehicle's try gets the first check its parking spot gets: clear where it stands or beside a
                                    // road near it, and flat. Left in the water, the group was skipped, its turn went to the
                                    // next group and the last one in the list was never placed; that now only happens when all 20
                                    // tries fail.
                                    if (surfaceIsWater _position) then {
                                        for "_try" from 1 to 20 do {
                                            private _candidate = _center getPos [([_size min 100, _size min 700] select (_try > 10)) * sqrt (random 1), random 360];
                                            if !(surfaceIsWater _candidate) then {
                                                if (_activeVehClass == "") then {
                                                    _position = _candidate;
                                                } else {
                                                    private _fit = [_activeVehClass, _candidate, 30, "road", _activeDir] call ALiVE_fnc_findVehicleSpawnPosition;
                                                    if (count _fit >= 2 && {count ((_fit select 0) isFlatEmpty [-1, -1, 0.4, 5, 0, false, objNull]) >= 2}) then {
                                                        _position = _fit select 0; _activeDir = _fit select 1;
                                                    };
                                                };
                                            };
                                            if !(surfaceIsWater _position) exitWith {};
                                        };
                                    };

                                    // off a runway or taxiway: a group started on one sits in the way of every aircraft using it. On CUP Takistan a
                                    // tank and two infantry groups started 21-30 m from Loy Manara's runway centreline (6 Dec)
                                    if (!_inArtyZone && {!isNil "ALiVE_airsideFields"} && {!isNil "ALiVE_fnc_airsideClear"}) then { _position = [_position, [1, 2]] call ALiVE_fnc_airsideClear };
                                    if!(surfaceIsWater _position) then {
                                        _profiles = [_group, _position, _activeDir, true, _faction, false, false, "STEALTH", _onEachSpawn, _onEachSpawnOnce] call ALIVE_fnc_createProfilesFromGroupConfig;
                                        // and each of its guns its own clear spot inside the marker, rather than the group's 20 m spread around it
                                        if (_inArtyZone) then {
                                            private _onAnchor = true;
                                            {
                                                if (([_x, "type", ""] call ALIVE_fnc_hashGet) == "vehicle") then {
                                                    // the first gun takes the group's own spot, already clear and inside the marker
                                                    private _gunSpot = if (_onAnchor) then { [_position, _activeDir] } else { [_position, 200, 10, _artyZoneUsed, 25, false, "field", true] call ALiVE_fnc_findBatterySpawnPosition };
                                                    _onAnchor = false;
                                                    if (count _gunSpot >= 2) then {
                                                        _artyZoneUsed pushBackUnique (_gunSpot select 0);
                                                        [_x, "position", _gunSpot select 0] call ALIVE_fnc_profileVehicle;
                                                        [_x, "direction", _gunSpot select 1] call ALIVE_fnc_profileVehicle;
                                                        if (count ([_x, "despawnPosition", []] call ALIVE_fnc_hashGet) > 0) then { [_x, "despawnPosition", _gunSpot select 0] call ALIVE_fnc_profileVehicle };
                                                    } else {
                                                        ["MP - Artillery: no clear spot left inside the ALiVE_artillery marker near %1 for a %2, so it stays beside its battery", mapGridPosition _position, [_x, "vehicleClass", ""] call ALIVE_fnc_hashGet] call ALiVE_fnc_dump;
                                                    };
                                                };
                                            } forEach _profiles;
                                        };

                                        // any mortar is dug in: sandbags on three sides, open at the back for its crew (#1194)
                                        [_profiles] call ALiVE_fnc_mortarPitsForProfiles;
                                        if (_debug && {_group in _artilleryGroupNames}) then {
                                            ["MP [%1] - Artillery section %2 placed at grid %3 %4", _faction, _group, mapGridPosition _position, _position] call ALiVE_fnc_dump;
                                        };

                                        if (_isVehicle
                                            && {!isNil "ALiVE_mil_placement_debug" && {ALiVE_mil_placement_debug}}
                                            && {!isNil "ALiVE_vehicleSpawn_debug" && {ALiVE_vehicleSpawn_debug}}) then {
                                        };

                                        // Garrison & Patrols instead of the static garrison.
                                        {
                                            if (([_x,"type"] call ALiVE_fnc_HashGet) == "entity") then {
                                                // an artillery group holds its spot, as a battery built from vehicles does: given the patrol
                                                // every vehicle group gets, its guns drove round the objective between fire missions (#1207)
                                                if (!(_group in _artilleryGroupNames) && {(_profiles findIf { ([_x, "type", ""] call ALiVE_fnc_HashGet) == "vehicle" && {[[_x, "vehicleClass", ""] call ALiVE_fnc_HashGet] call ALIVE_fnc_isArtillery} }) < 0}) then { [_x, "setActiveCommand", [_command,"spawn",_radius]] call ALIVE_fnc_profileEntity };
                                                // Tag profile with home cluster + register in
                                                // cluster's active list so the activation PFH
                                                // can detect attrition. Profile-killed events
                                                // remove the profile from ALiVE_profileHandler
                                                // so the alive-count check picks it up.
                                                [_x, "homeCluster", _cluster] call ALiVE_fnc_HashSet;
                                                private _profileID = [_x, "profileID"] call ALiVE_fnc_HashGet;
                                                if (!_gunForcedActive && {!_isAir}) then {
                                                    private _activeIDs = [_cluster, "activeProfileIDs"] call ALiVE_fnc_HashGet;
                                                    _activeIDs pushBack _profileID;
                                                    [_cluster, "activeProfileIDs", _activeIDs] call ALiVE_fnc_HashSet;
                                                };
                                            };
                                            // Tag every vehicle profile with the lock
                                            // flag too, so the spawn-time gate in
                                            // profileVehicle locks any empty m_11
                                            // vehicle (active + reserve). Crew AI
                                            // mounts with moveInDriver/moveInGunner
                                            // which bypasses lock 2; players can't
                                            // hop in commandeer-style.
                                            if (([_x,"type"] call ALiVE_fnc_HashGet) == "vehicle") then {
                                                [_x, "ALiVE_reserveLocked", _vehicleEmptyLocked] call ALiVE_fnc_HashSet;
                                            };
                                        } foreach _profiles;

                                        _countProfiles = _countProfiles + count _profiles;
                                        _totalCount = _totalCount + 1;
                                        _activePlacedCount = _activePlacedCount + 1;
                                        if (_isInfantry) then { _infantryActivePlacedCount = _infantryActivePlacedCount + 1 };
                                        if (_isVehicle && {!_gunForcedActive}) then { _vehicleActivePlacedCount = _vehicleActivePlacedCount + 1 };

                                        // Track active count per cluster for
                                        // the reserve activation threshold.
                                        // Not for a group with a gun (see _gunForcedActive), nor an air group: it sits parked
                                        // where it was placed, so counted here it kept the objective's reserve asleep.
                                        if (!_gunForcedActive && {!_isAir}) then {
                                            private _spawned = [_x, "reserveActiveAtSpawn"] call ALiVE_fnc_hashGet;
                                            [_x, "reserveActiveAtSpawn", _spawned + 1] call ALiVE_fnc_hashSet;
                                        };
                                    };
                                };
                            };

                        // If there is only one to be placed, then place only one
                        } else {
                            private ["_command","_radius","_position","_garrisonPos"];

                            _group = _groups select _totalCount;

                            private _isVehicle = (_groupKinds select _totalCount) == "vehicle";
                            private _isInfantry = (_groupKinds select _totalCount) == "infantry";
                            private _isAir = (_groupKinds select _totalCount) == "air";
                            private _vehicleReserveClass = "";
                            // A group with a static weapon or an artillery piece anywhere in it is always placed active:
                            // parked empty, a gun is one nobody fires, and a woken reserve only brings back its first
                            // vehicle. It takes no share of Readiness and stays out of the reserve threshold's count
                            // below. Active groups still use the helper to find their parking.
                            private _gunForcedActive = _isVehicle && {[_group, _faction] call _fnc_groupHasGun};
                            if (_isVehicle && {!_gunForcedActive} && {_vehicleActivePlacedCount >= round ((_vehicleSeen + 1) * _readinessLevel)}) then {
                                _vehicleReserveClass = [_group, _faction] call _fnc_getGroupVehicleClass;
                            };
                            private _isVehicleReserve = _vehicleReserveClass != "";
                            private _isInfantryReserve = _isInfantry && {_infantryActivePlacedCount >= round ((_infantrySeen + 1) * _readinessLevel)};
                            private _isReserve = _isVehicleReserve || _isInfantryReserve;
                            if (_isVehicle && {!_gunForcedActive}) then { _vehicleSeen = _vehicleSeen + 1 };
                            if (_isInfantry) then { _infantrySeen = _infantrySeen + 1 };

                            if (_isReserve) then {
                                private _reservePool = [_x, "reservePool"] call ALiVE_fnc_hashGet;
                                if (_isVehicleReserve) then {
                                    // Cluster-aware parking lookup - matches
                                    // the multi-group branch above.
                                    private _parking = [_vehicleReserveClass, _center, _size] call _fnc_findVehicleParkingPos;
                                    private _vehiclePos = _parking select 0;
                                    private _vehicleDir = _parking select 1;
                                    if (surfaceIsWater _vehiclePos) then {
                                        // The same 20 tries an active group's start spot in the water gets: ten within 100 m of the
                                        // objective's centre, then ten out to its edge (700 m at most). Each dry one must be clear where
                                        // it stands or beside a road near it, and flat. Only when all 20 fail does it still take a point
                                        // 50 m from the centre, unchecked, which on a pier or islet can be the sea too.
                                        for "_try" from 1 to 20 do {
                                            private _candidate = _center getPos [([_size min 100, _size min 700] select (_try > 10)) * sqrt (random 1), random 360];
                                            if !(surfaceIsWater _candidate) then {
                                                private _fit = [_vehicleReserveClass, _candidate, 30, "road", _vehicleDir] call ALiVE_fnc_findVehicleSpawnPosition;
                                                if (count _fit >= 2 && {count ((_fit select 0) isFlatEmpty [-1, -1, 0.4, 5, 0, false, objNull]) >= 2}) then {
                                                    _vehiclePos = _fit select 0; _vehicleDir = _fit select 1;
                                                };
                                            };
                                            if !(surfaceIsWater _vehiclePos) exitWith {};
                                        };
                                        if (surfaceIsWater _vehiclePos) then {
                                            _vehiclePos = _center getPos [50, random 360];
                                        };
                                    };
                                    private _emptyProfiles = [_vehicleReserveClass, _side, _faction, _vehiclePos, _vehicleDir, false, _faction] call ALIVE_fnc_createProfilesUnCrewedVehicle;
                                    private _profileEntity = _emptyProfiles select 0;
                                    private _profileVehicle = _emptyProfiles select 1;
                                    [_profileEntity, "objectType", _group select [(_group find ">") + 1]] call ALIVE_fnc_profileEntity;
                                    [_profileEntity, "aiBehaviour", "STEALTH"] call ALIVE_fnc_profileEntity;
                                    [_profileEntity, "onEachSpawn", _onEachSpawn] call ALIVE_fnc_profileEntity;
                                    [_profileEntity, "onEachSpawnOnce", _onEachSpawnOnce] call ALIVE_fnc_profileEntity;
                                    [_profileEntity, "busy", true] call ALIVE_fnc_profileEntity;
                                    [_profileVehicle, "busy", true] call ALIVE_fnc_profileVehicle;
                                    [_profileEntity, "homeCluster", _cluster] call ALiVE_fnc_HashSet;
                                    [_profileVehicle, "ALiVE_reserveLocked", _vehicleEmptyLocked] call ALiVE_fnc_HashSet;
                                    // Profile IDs (strings), not refs - see
                                    // multi-group branch above for the
                                    // recursive-array cycle rationale.
                                    private _vehicleProfileID = [_profileVehicle, "profileID"] call ALiVE_fnc_hashGet;
                                    private _entityProfileID = [_profileEntity, "profileID"] call ALiVE_fnc_hashGet;
                                    _reservePool pushBack ["VEHICLE", _group, _vehicleProfileID, _entityProfileID, _faction, _onEachSpawn, _onEachSpawnOnce];
                                    _countProfiles = _countProfiles + 2;
                                } else {
                                    _reservePool pushBack ["INFANTRY", _group, _faction, _onEachSpawn, _onEachSpawnOnce];
                                };
                                [_x, "reservePool", _reservePool] call ALiVE_fnc_hashSet;
                                _totalCount = _totalCount + 1;
                            } else {
                                // Vehicle groups always patrol; only infantry
                                // groups use the garrison fork (matches the
                                // multi-group branch above).
                                if (_isVehicle) then {
                                    _command = "ALIVE_fnc_ambientMovement";
                                    _radius = [_guardRadius,"SAFE",[0,0,0],_logic getVariable ["ALiVE_patrolLimits", []]];
                                } else {
                                    if (_infantryActivePlacedCount < _garrisonCount) then {
                                        _command = "ALIVE_fnc_garrison";
                                        _garrisonPos = [_center, 50] call CBA_fnc_RandPos;
                                        _radius = [_guardRadius,"true",_center,"",_guardProbabilityCount, _guardPatrolPercentage, _garrisonPatrolBehaviour, _garrisonPatrolSpeed, _preferredGarrisonPositions, true, _size, true, _logic getVariable ["ALiVE_fieldworkGarrison", false]];
                                    } else {
                                        _command = "ALIVE_fnc_ambientMovement";
                                        _radius = [_guardRadius,"SAFE",[0,0,0],_logic getVariable ["ALiVE_patrolLimits", []]];

                                        // DEBUG -------------------------------------------------------------------------------------
                                        if(_debug) then {
                                            ["MP %2 - No more empty buildings (MP-02), lets patrol! calling ALIVE_fnc_ambientMovement, _guardRadius: %1", _guardRadius, _faction] call ALiVE_fnc_dump;
                                        };
                                        // DEBUG -------------------------------------------------------------------------------------
                                    };
                                };

                                if (isnil "_garrisonPos") then {
                                    // Within the objective: from halfway out to its edge. Up to 500 m past half its size put a
                                    // 200 m objective's patrols 600 m away.
                                    _position = (_center getPos [((_size / 2) + (random (_size / 2))), (random 360)]);
                                } else {
                                    _position = [_garrisonPos, 50] call CBA_fnc_RandPos;
                                };
                                // Vehicle group - route to a road-validated
                                // parking spot. Matches the multi-group branch.
                                private _activeDir = random 360;
                                private _activeVehClass = "";
                                if (_isVehicle) then {
                                    _activeVehClass = [_group, _faction] call _fnc_getGroupVehicleClass;
                                    if (_activeVehClass != "") then {
                                        private _parking = [_activeVehClass, _center, _size] call _fnc_findVehicleParkingPos;
                                        _position = _parking select 0;
                                        _activeDir = _parking select 1;
                                    };
                                };

                                // An ALiVE_artillery marker near the objective takes its artillery groups too (fnc_findBatterySpawnPosition)
                                private _inArtyZone = false;
                                if (_group in _artilleryGroupNames) then {
                                    private _zoneSpot = [_center, 200 max _size, 10, _artyZoneUsed, 25, false, "field", true] call ALiVE_fnc_findBatterySpawnPosition;
                                    if (count _zoneSpot >= 2) then { _position = _zoneSpot select 0; _activeDir = _zoneSpot select 1; _artyZoneUsed pushBack _position; _inArtyZone = true };
                                };
                                // A start spot in the water gets 20 more tries: ten within 100 m of the objective's centre, where
                                // a garrison starts, then ten out to 700 m, as far as a garrison looks for its buildings. A
                                // vehicle's try gets the first check its parking spot gets: clear where it stands or beside a
                                // road near it, and flat. Left in the water, the group was skipped, its turn went to the
                                // next group and the last one in the list was never placed; that now only happens when all 20
                                // tries fail.
                                if (surfaceIsWater _position) then {
                                    for "_try" from 1 to 20 do {
                                        private _candidate = _center getPos [([_size min 100, _size min 700] select (_try > 10)) * sqrt (random 1), random 360];
                                        if !(surfaceIsWater _candidate) then {
                                            if (_activeVehClass == "") then {
                                                _position = _candidate;
                                            } else {
                                                private _fit = [_activeVehClass, _candidate, 30, "road", _activeDir] call ALiVE_fnc_findVehicleSpawnPosition;
                                                if (count _fit >= 2 && {count ((_fit select 0) isFlatEmpty [-1, -1, 0.4, 5, 0, false, objNull]) >= 2}) then {
                                                    _position = _fit select 0; _activeDir = _fit select 1;
                                                };
                                            };
                                        };
                                        if !(surfaceIsWater _position) exitWith {};
                                    };
                                };

                                // off a runway or taxiway: a group started on one sits in the way of every aircraft using it. On CUP Takistan a
                                // tank and two infantry groups started 21-30 m from Loy Manara's runway centreline (6 Dec)
                                if (!_inArtyZone && {!isNil "ALiVE_airsideFields"} && {!isNil "ALiVE_fnc_airsideClear"}) then { _position = [_position, [1, 2]] call ALiVE_fnc_airsideClear };
                                if!(surfaceIsWater _position) then {
                                    _profiles = [_group, _position, _activeDir, true, _faction, false, false, "STEALTH", _onEachSpawn, _onEachSpawnOnce] call ALIVE_fnc_createProfilesFromGroupConfig;
                                    // and each of its guns its own clear spot inside the marker, rather than the group's 20 m spread around it
                                    if (_inArtyZone) then {
                                        private _onAnchor = true;
                                        {
                                            if (([_x, "type", ""] call ALIVE_fnc_hashGet) == "vehicle") then {
                                                // the first gun takes the group's own spot, already clear and inside the marker
                                                private _gunSpot = if (_onAnchor) then { [_position, _activeDir] } else { [_position, 200, 10, _artyZoneUsed, 25, false, "field", true] call ALiVE_fnc_findBatterySpawnPosition };
                                                _onAnchor = false;
                                                if (count _gunSpot >= 2) then {
                                                    _artyZoneUsed pushBackUnique (_gunSpot select 0);
                                                    [_x, "position", _gunSpot select 0] call ALIVE_fnc_profileVehicle;
                                                    [_x, "direction", _gunSpot select 1] call ALIVE_fnc_profileVehicle;
                                                    if (count ([_x, "despawnPosition", []] call ALIVE_fnc_hashGet) > 0) then { [_x, "despawnPosition", _gunSpot select 0] call ALIVE_fnc_profileVehicle };
                                                } else {
                                                    ["MP - Artillery: no clear spot left inside the ALiVE_artillery marker near %1 for a %2, so it stays beside its battery", mapGridPosition _position, [_x, "vehicleClass", ""] call ALIVE_fnc_hashGet] call ALiVE_fnc_dump;
                                                };
                                            };
                                        } forEach _profiles;
                                    };

                                    // any mortar is dug in: sandbags on three sides, open at the back for its crew (#1194)
                                    [_profiles] call ALiVE_fnc_mortarPitsForProfiles;
                                    if (_debug && {_group in _artilleryGroupNames}) then {
                                        ["MP [%1] - Artillery section %2 placed at grid %3 %4", _faction, _group, mapGridPosition _position, _position] call ALiVE_fnc_dump;
                                    };

                                    if (_isVehicle
                                        && {!isNil "ALiVE_mil_placement_debug" && {ALiVE_mil_placement_debug}}
                                        && {!isNil "ALiVE_vehicleSpawn_debug" && {ALiVE_vehicleSpawn_debug}}) then {
                                    };

                                    // Garrison & Patrols instead of the static garrison.
                                    {
                                        if (([_x,"type"] call ALiVE_fnc_HashGet) == "entity") then {
                                            // an artillery group holds its spot (#1207), as above
                                            if (!(_group in _artilleryGroupNames) && {(_profiles findIf { ([_x, "type", ""] call ALiVE_fnc_HashGet) == "vehicle" && {[[_x, "vehicleClass", ""] call ALiVE_fnc_HashGet] call ALIVE_fnc_isArtillery} }) < 0}) then { [_x, "setActiveCommand", [_command,"spawn",_radius]] call ALIVE_fnc_profileEntity };
                                            // Tag + register on cluster (matches the
                                            // multi-group branch above).
                                            [_x, "homeCluster", _cluster] call ALiVE_fnc_HashSet;
                                            private _profileID = [_x, "profileID"] call ALiVE_fnc_HashGet;
                                            if (!_gunForcedActive && {!_isAir}) then {
                                                private _activeIDs = [_cluster, "activeProfileIDs"] call ALiVE_fnc_HashGet;
                                                _activeIDs pushBack _profileID;
                                                [_cluster, "activeProfileIDs", _activeIDs] call ALiVE_fnc_HashSet;
                                            };
                                        };
                                        // Tag vehicle profiles with the lock flag
                                        // (matches the multi-group branch above).
                                        if (([_x,"type"] call ALiVE_fnc_HashGet) == "vehicle") then {
                                            [_x, "ALiVE_reserveLocked", _vehicleEmptyLocked] call ALiVE_fnc_HashSet;
                                        };
                                    } foreach _profiles;

                                    _countProfiles = _countProfiles + count _profiles;
                                    _totalCount = _totalCount + 1;
                                    _activePlacedCount = _activePlacedCount + 1;
                                    if (_isInfantry) then { _infantryActivePlacedCount = _infantryActivePlacedCount + 1 };
                                    if (_isVehicle && {!_gunForcedActive}) then { _vehicleActivePlacedCount = _vehicleActivePlacedCount + 1 };

                                    // Track active count per cluster for
                                    // the reserve activation threshold.
                                    // Not for a group with a gun (see _gunForcedActive), nor an air group: it sits parked
                                    // where it was placed, so counted here it kept the objective's reserve asleep.
                                    if (!_gunForcedActive && {!_isAir}) then {
                                        private _spawned = [_x, "reserveActiveAtSpawn"] call ALiVE_fnc_hashGet;
                                        [_x, "reserveActiveAtSpawn", _spawned + 1] call ALiVE_fnc_hashSet;
                                    };
                                };
                            };
                        };
                    };
                } forEach _clusters;

                if (_debug) then {
                    ["MP [%1] - Placed %2 of %3 groups over %4 objectives: %5 active, %6 held in reserve", _faction, _totalCount, _groupCount, _clusterCount, _activePlacedCount, _totalCount - _activePlacedCount] call ALiVE_fnc_dump;
                };

                // Start the reserve-activation watcher. Iterates every
                // cluster every 5 s; each call to fnc_activateReserve
                // checks its own threshold + cooldown + player-presence
                // gates and decides whether to wake one reserve. PFH
                // self-terminates if the module logic becomes null
                // (e.g. mission load context teardown).
                private _totalReserves = 0;
                private _clustersWithReserves = 0;
                private _totalVehicleReserves = 0;
                private _totalInfantryReserves = 0;
                {
                    private _pool = [_x, "reservePool", []] call ALiVE_fnc_hashGet;
                    private _poolCount = count _pool;
                    if (_poolCount > 0) then {
                        _totalReserves = _totalReserves + _poolCount;
                        _clustersWithReserves = _clustersWithReserves + 1;
                        // Count by type for diagnostic visibility.
                        {
                            private _entryType = if (count _x > 0 && {(_x select 0) isEqualType ""}) then {
                                _x select 0
                            } else { "INFANTRY" };
                            if (_entryType == "VEHICLE") then {
                                _totalVehicleReserves = _totalVehicleReserves + 1;
                            } else {
                                _totalInfantryReserves = _totalInfantryReserves + 1;
                            };
                        } forEach _pool;
                    };
                } forEach _clusters;
                private _hasReserves = _totalReserves > 0;

                if ((!isNil "ALiVE_mil_placement_debug" && {ALiVE_mil_placement_debug})
                    && {!isNil "ALiVE_vehicleSpawn_debug" && {ALiVE_vehicleSpawn_debug}}) then {
                    ["[ALiVE Reserve DEBUG] PLACEMENT-SUMMARY faction=%1 totalClusters=%2 clustersWithReserves=%3 totalReserves=%4 (vehicle=%5 infantry=%6) readinessLevel=%7 activePatrolPercent=%8 infantryRange=[%9..%10) totalGroups=%11 PFH=%12",
                        _faction, count _clusters, _clustersWithReserves, _totalReserves,
                        _totalVehicleReserves, _totalInfantryReserves,
                        _readinessLevel, _activePatrolPercent,
                        _infantryGroupStart, _infantryGroupEnd, _groupCount,
                        if (_hasReserves) then {"started"} else {"skipped"}] call ALiVE_fnc_dump;
                };

                if (_hasReserves) then {
                    [_clusters, _logic] call ALIVE_fnc_reserveWatch;
                };

            } else {
                // Differentiate "specialised faction with categories outside
                // mil_placement's lookup" from "actually faulty faction".
                // sys_factioncompiler synthesises specialised factions like
                // BLUFOR_AIR / OPFOR_AIR / IND_AIR that hold Air groups only;
                // they're working as designed but the four-category sweep
                // above (Motorized_MTP / Infantry / SpecOps / Air-when-
                // placeHelis) returns empty when _placeHelis is false on the
                // calling placement instance. Log informationally rather
                // than warn-with-may-be-faulty so the RPT signal stays
                // meaningful for genuinely-faulty factions.
                private _hasAir = !((["Air", _faction] call ALIVE_fnc_configGetRandomGroup) isEqualTo "FALSE");
                if (_hasAir) then {
                    ["MP - faction (%1) has Air groups only; skipping placement (placeHelis disabled or no Air slots requested for this placement instance).", _faction] call ALiVE_fnc_dump;
                } else {
                    ["MP - Warning no usable groups found to use, the faction (%1) may be faulty.", _faction] call ALiVE_fnc_dumpR;
                };
            };
            PROFILE_SCOPE_END(MPMAINFORCE)

            ["MP %2 - Total profiles created: %1",_countProfiles, _faction] call ALiVE_fnc_dump;

            if(_debug) then {
                //["MP - Total profiles created: %1",_countProfiles] call ALiVE_fnc_dump;
                ["MP - Placement completed"] call ALiVE_fnc_dump;
                ["----------------------------------------------------------------------------------------"] call ALIVE_fnc_dump;
            };

            PROFILE_SCOPE(MPVEHICLECACHE, "ALiVE MP startup: vehicle type cache")
            [_faction] call ALiVE_fnc_initFindVehicleTypeCache;
            PROFILE_SCOPE_END(MPVEHICLECACHE)

            // set module as started
            _logic setVariable ["startupComplete", true];

        };
    };
};

TRACE_1("MP - output",_result);
_result;
