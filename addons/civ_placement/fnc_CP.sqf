//#define DEBUG_MODE_FULL
#include "\x\alive\addons\civ_placement\script_component.hpp"
SCRIPT(CP);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_CP
Description:
Civitary objectives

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

See Also:
- <ALIVE_fnc_CPInit>

Author:
Wolffy
ARJay
Javen
Jman
---------------------------------------------------------------------------- */

#define SUPERCLASS ALIVE_fnc_baseClass
#define MAINCLASS ALIVE_fnc_CP
#define MTEMPLATE "ALiVE_CP_%1"
#define DEFAULT_SIZE "200"
#define DEFAULT_WITH_PLACEMENT true
#define DEFAULT_OBJECTIVES []
#define DEFAULT_OBJECTIVES_MARINE []
#define DEFAULT_TAOR []
#define DEFAULT_BLACKLIST []
#define DEFAULT_SIZE_FILTER "250"
#define DEFAULT_PRIORITY_FILTER "0"
#define DEFAULT_TYPE QUOTE(RANDOM)
#define DEFAULT_WITH_PLACEMENT true
#define DEFAULT_FACTION QUOTE(BLU_F)
#define DEFAULT_CLUSTER_TYPE QUOTE(All)
#define DEFAULT_NO_TEXT ""
#define DEFAULT_READINESS_LEVEL "1"
#define DEFAULT_RB "0"
#define DEFAULT_SEAPATROL_CHANCE 0
#define DEFAULT_AMBIENT_GUARD_AMOUNT "0.2"
#define DEFAULT_AMBIENT_GUARD_RADIUS "200"
#define DEFAULT_AMBIENT_GUARD_PATROL_PERCENT "50"
// Reserve-pool defaults - mirror mil_placement (canonical source).
#define DEFAULT_ACTIVE_PATROL_PERCENT "0.75"
#define DEFAULT_RESERVE_ACTIVATION_THRESHOLD "0.5"
#define DEFAULT_RESERVE_ACTIVATION_COOLDOWN "30"
#define DEFAULT_RESERVE_ENGAGEMENT_MULTIPLIER "3"
#define DEFAULT_RESERVE_LOCK_CLEARED_BUILDINGS "1"
#define DEFAULT_RESERVE_EMPTY_VEHICLE_LOCKED "1"
#define DEFAULT_RESERVE_ORPHAN_CREW_BEHAVIOUR "SpawnAsInfantry"

private ["_logic","_operation","_args","_result"];

TRACE_1("CP - input",_this);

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
        _simple_operations = ["targets", "size","type","faction","asymmetricInstallationCountOverrides"];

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
        // swapped it for the default and it arrived as Random with nothing said. Only the
        // explicit choice is added. The Random pool below is left as it was, so picking
        // Random behaves exactly as before.
        _result = [_logic,_operation,_args,DEFAULT_TYPE,["Random","Armored","Mechanized","Motorized","Infantry","Air","Specops"]] call ALIVE_fnc_OOsimpleOperation;
        if(_result == "Random") then {
            // Randomly pick an type
            _result = (selectRandom ["Armored","Mechanized","Motorized","Infantry","Air"]);
            _logic setVariable ["type", _result];
        };
    };
    case "placeSeaPatrols": {
        if (typeName _args == "SCALAR") then {
            _logic setVariable ["placeSeaPatrols", _args];
        } else {
            _args = _logic getVariable ["placeSeaPatrols", DEFAULT_SEAPATROL_CHANCE];
        };
        if (typeName _args == "STRING") then {
            _args = parseNumber _args;
            _logic setVariable ["placeSeaPatrols", _args];
        };
        ASSERT_TRUE(typeName _args == "SCALAR",str _args);

        _result = _args;
    };
    case "guardProbability": {
        _result = [_logic,_operation,_args,DEFAULT_AMBIENT_GUARD_AMOUNT] call ALIVE_fnc_OOsimpleOperation;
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
    case "asymmetricInstallationCountOverrides": {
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
            ["%1 - Force Faction %2 is not loaded, so this module places %3 instead", "CP", _asked, DEFAULT_FACTION] call ALiVE_fnc_dump;
        };
    };
    case "guardRadius": {
        _result = [_logic,_operation,_args,DEFAULT_AMBIENT_GUARD_RADIUS] call ALIVE_fnc_OOsimpleOperation;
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
    case "garrisonPatrolSpeed": {
        _result = [_logic,_operation,_args,"LIMITED"] call ALIVE_fnc_OOsimpleOperation;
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
    // Determine type of clusters to use
    case "clusterType": {
        _result = [_logic,_operation,_args,DEFAULT_CLUSTER_TYPE,["All","HQ","Power","Comms","Fuel","Marine","Construction","Settlement"]] call ALIVE_fnc_OOsimpleOperation;
    };
    // Return the Size filter
    case "sizeFilter": {
        _result = [_logic,_operation,_args,DEFAULT_SIZE_FILTER] call ALIVE_fnc_OOsimpleOperation;
    };
    // Return the Priority filter
    case "priorityFilter": {
        _result = [_logic,_operation,_args,DEFAULT_PRIORITY_FILTER] call ALIVE_fnc_OOsimpleOperation;
    };
    // Return the Readiness Level
    // Readiness and reserves (#1155): a setting left blank or at Default takes the value the synced AI Commander
    // sets for placement areas (ALIVE_fnc_OPCOMPlacementDefault), else the built-in default as before
    // Groups by Objective Size (#1218): true shares the groups out by objective size; false, the default, evenly
    case "groupsByObjectiveSize": {
        _result = [_logic,_operation,_args,true] call ALIVE_fnc_OOsimpleOperation;
    };
    case "readinessLevel": {
        _result = [_logic,_operation,_args,""] call ALIVE_fnc_OOsimpleOperation; if ((format ["%1", _result]) == "") then { _result = if (isNil "ALIVE_fnc_OPCOMPlacementDefault") then { DEFAULT_READINESS_LEVEL } else { [_logic, "readinessLevel", DEFAULT_READINESS_LEVEL] call ALIVE_fnc_OPCOMPlacementDefault } };
        // typed as a percentage since 19 Oct 2026; 1 or less is a fraction, as the old dropdown stored it
        private _v = parseNumber format ["%1", _result]; if (_v > 1) then { _result = str (_v / 100) };
    };
    case "activePatrolPercent": {
        _result = [_logic,_operation,_args,""] call ALIVE_fnc_OOsimpleOperation; if ((format ["%1", _result]) == "") then { _result = if (isNil "ALIVE_fnc_OPCOMPlacementDefault") then { DEFAULT_ACTIVE_PATROL_PERCENT } else { [_logic, "activePatrolPercent", DEFAULT_ACTIVE_PATROL_PERCENT] call ALIVE_fnc_OPCOMPlacementDefault } };
        // typed as a percentage since 19 Oct 2026; 1 or less is a fraction, as the old dropdown stored it
        private _v = parseNumber format ["%1", _result]; if (_v > 1) then { _result = str (_v / 100) };
    };
    case "reserveActivationThreshold": {
        _result = [_logic,_operation,_args,""] call ALIVE_fnc_OOsimpleOperation; if ((format ["%1", _result]) == "") then { _result = if (isNil "ALIVE_fnc_OPCOMPlacementDefault") then { DEFAULT_RESERVE_ACTIVATION_THRESHOLD } else { [_logic, "reserveActivationThreshold", DEFAULT_RESERVE_ACTIVATION_THRESHOLD] call ALIVE_fnc_OPCOMPlacementDefault } };
        // typed as a percentage since 19 Oct 2026; 1 or less is a fraction, as the old dropdown stored it
        private _v = parseNumber format ["%1", _result]; if (_v > 1) then { _result = str (_v / 100) };
    };
    case "reserveActivationCooldown": {
        _result = [_logic,_operation,_args,""] call ALIVE_fnc_OOsimpleOperation; if ((format ["%1", _result]) == "") then { _result = if (isNil "ALIVE_fnc_OPCOMPlacementDefault") then { DEFAULT_RESERVE_ACTIVATION_COOLDOWN } else { [_logic, "reserveActivationCooldown", DEFAULT_RESERVE_ACTIVATION_COOLDOWN] call ALIVE_fnc_OPCOMPlacementDefault } };
    };
    case "reserveEngagementMultiplier": {
        _result = [_logic,_operation,_args,""] call ALIVE_fnc_OOsimpleOperation; if ((format ["%1", _result]) == "") then { _result = if (isNil "ALIVE_fnc_OPCOMPlacementDefault") then { DEFAULT_RESERVE_ENGAGEMENT_MULTIPLIER } else { [_logic, "reserveEngagementMultiplier", DEFAULT_RESERVE_ENGAGEMENT_MULTIPLIER] call ALIVE_fnc_OPCOMPlacementDefault } };
    };
    case "reserveLockClearedBuildings": {
        _result = [_logic,_operation,_args,""] call ALIVE_fnc_OOsimpleOperation; if ((format ["%1", _result]) == "") then { _result = if (isNil "ALIVE_fnc_OPCOMPlacementDefault") then { DEFAULT_RESERVE_LOCK_CLEARED_BUILDINGS } else { [_logic, "reserveLockClearedBuildings", DEFAULT_RESERVE_LOCK_CLEARED_BUILDINGS] call ALIVE_fnc_OPCOMPlacementDefault } };
    };
    case "reserveEmptyVehicleLocked": {
        _result = [_logic,_operation,_args,""] call ALIVE_fnc_OOsimpleOperation; if ((format ["%1", _result]) == "") then { _result = if (isNil "ALIVE_fnc_OPCOMPlacementDefault") then { DEFAULT_RESERVE_EMPTY_VEHICLE_LOCKED } else { [_logic, "reserveEmptyVehicleLocked", DEFAULT_RESERVE_EMPTY_VEHICLE_LOCKED] call ALIVE_fnc_OPCOMPlacementDefault } };
    };
    case "reserveOrphanCrewBehaviour": {
        _result = [_logic,_operation,_args,""] call ALIVE_fnc_OOsimpleOperation; if ((format ["%1", _result]) == "") then { _result = if (isNil "ALIVE_fnc_OPCOMPlacementDefault") then { DEFAULT_RESERVE_ORPHAN_CREW_BEHAVIOUR } else { [_logic, "reserveOrphanCrewBehaviour", DEFAULT_RESERVE_ORPHAN_CREW_BEHAVIOUR] call ALIVE_fnc_OPCOMPlacementDefault } };
    };
    // #875 - objective scenery objects: AA-style triplet.
    case "objectiveObjects": {
        _result = [_logic, _operation, _args, ""] call ALIVE_fnc_OOsimpleOperation;
    };
    case "objectiveObjectsCount": {
        _result = [_logic, _operation, _args, "0"] call ALIVE_fnc_OOsimpleOperation;
    };
    case "objectiveObjectsChance": {
        _result = [_logic, _operation, _args, "100"] call ALIVE_fnc_OOsimpleOperation;
    };
    case "objectiveObjectsBehaviour": {
        _result = [_logic, _operation, _args, "dispersed"] call ALIVE_fnc_OOsimpleOperation;
    };

    // #949 - opt-in AI artillery batteries at civilian objectives (ported from mil_placement #887)
    case "aaCount": {
        _result = [_logic,_operation,_args,DEFAULT_NO_TEXT] call ALIVE_fnc_OOsimpleOperation;
    };
    case "aaBehaviour": {
        _result = [_logic,_operation,_args,"static"] call ALIVE_fnc_OOsimpleOperation;
    };
    case "aaClasses": {
        _result = [_logic,_operation,_args,DEFAULT_NO_TEXT] call ALIVE_fnc_OOsimpleOperation;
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
        if (_args isEqualType true) then {_args = _args};

        _result = [_logic,_operation,_args,DEFAULT_WITH_PLACEMENT] call ALIVE_fnc_OOsimpleOperation;
    };

    // Return the objectives as an array of clusters
    case "objectives": {
        _result = [_logic,_operation,_args,DEFAULT_OBJECTIVES] call ALIVE_fnc_OOsimpleOperation;
    };
    // Return the HQ objectives as an array of clusters
    case "objectivesHQ": {
        _result = [_logic,_operation,_args,DEFAULT_OBJECTIVES_HQ] call ALIVE_fnc_OOsimpleOperation;
    };
    // Return the Power objectives as an array of clusters
    case "objectivesPower": {
        _result = [_logic,_operation,_args,DEFAULT_OBJECTIVES_POWER] call ALIVE_fnc_OOsimpleOperation;
    };
    // Return the Comms objectives as an array of clusters
    case "objectivesComms": {
        _result = [_logic,_operation,_args,DEFAULT_OBJECTIVES_COMMS] call ALIVE_fnc_OOsimpleOperation;
    };
    // Return the MARINE objectives as an array of clusters
    case "objectivesMarine": {
        _result = [_logic,_operation,_args,DEFAULT_OBJECTIVES_MARINE] call ALIVE_fnc_OOsimpleOperation;
    };
    // Return the RAIL objectives as an array of clusters
    case "objectivesRail": {
        _result = [_logic,_operation,_args,DEFAULT_OBJECTIVES_RAIL] call ALIVE_fnc_OOsimpleOperation;
    };
    // Return the FUEL objectives as an array of clusters
    case "objectivesFuel": {
        _result = [_logic,_operation,_args,DEFAULT_OBJECTIVES_FUEL] call ALIVE_fnc_OOsimpleOperation;
    };
    // Return the CONSTRUCTION objectives as an array of clusters
    case "objectivesConstruction": {
        _result = [_logic,_operation,_args,DEFAULT_OBJECTIVES_CONSTRUCTION] call ALIVE_fnc_OOsimpleOperation;
    };
    // Return the SETTLEMENT objectives as an array of clusters
    case "objectivesSettlement": {
        _result = [_logic,_operation,_args,DEFAULT_OBJECTIVES_SETTLEMENT] call ALIVE_fnc_OOsimpleOperation;
    };
    case "roadBlocks": {
        _result = [_logic,_operation,_args,DEFAULT_RB] call ALIVE_fnc_OOsimpleOperation;
    };
    case "roadblockCompositions": {
        _result = [_logic,_operation,_args,""] call ALIVE_fnc_OOsimpleOperation;
    };
    // how many groups hold each roadblock, and how many patrol round it (#1184)
    case "roadblockGuardGroups": {
        _result = [_logic,_operation,_args,"1"] call ALIVE_fnc_OOsimpleOperation;
    };
    case "roadblockPatrolGroups": {
        _result = [_logic,_operation,_args,"0"] call ALIVE_fnc_OOsimpleOperation;
    };
    // static weapons set up beside each roadblock, for its guards to man (#1194)
    case "roadblockStaticWeapons": {
        _result = [_logic,_operation,_args,"0"] call ALIVE_fnc_OOsimpleOperation;
    };
    // with the faction short of static weapons, use its side's standard HMG (#1194); off unless set
    case "roadblockStaticFallback": {
        _result = [_logic,_operation,_args,"false"] call ALIVE_fnc_OOsimpleOperation;
    };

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
            _logic setVariable ["moduleType", "ALIVE_CP"];
            _logic setVariable ["startupComplete", false];
            TRACE_1("After module init",_logic);

            [_logic, "taor", _logic getVariable ["taor", DEFAULT_TAOR]] call MAINCLASS;
            [_logic, "blacklist", _logic getVariable ["blacklist", DEFAULT_TAOR]] call MAINCLASS;

            // The name this module's queued roadblocks are filed under, the same every session while the module
            // keeps its variable name or its place: the name the mission maker gave it, else its class and spot to
            // the metre. Only a module that places roadblocks takes one. Two of a kind on one spot can't be told
            // apart across a save, so the second files its roadblocks under no name: it builds them itself unless
            // a named module with an objective there files them first, or drops them where it has its own roadblock
            // already. The log says to name them.
            private _roadblockOwner = "";
            if ((parseNumber ([_logic, "roadBlocks"] call MAINCLASS)) > 0 && {[_logic, "withPlacement"] call MAINCLASS}) then {
                _roadblockOwner = vehicleVarName _logic;
                if (_roadblockOwner isEqualTo "") then {
                    private _ownerPos = getPosATL _logic;
                    _roadblockOwner = format ["%1@%2_%3", typeOf _logic, round (_ownerPos select 0), round (_ownerPos select 1)];
                };
                private _shared = false;
                isNil {
                    if (isNil "ALiVE_roadblockOwners") then { ALiVE_roadblockOwners = [] };
                    _shared = _roadblockOwner in ALiVE_roadblockOwners;
                    if (!_shared) then { ALiVE_roadblockOwners pushBack _roadblockOwner };
                };
                if (_shared) then {
                    ["CP - WARNING: another module of this kind stands on the same spot (%1), so their queued roadblocks can't be told apart after a save. Give each a variable name.", getPosATL _logic] call ALiVE_fnc_dumpR;
                    _roadblockOwner = "";
                };
            };
            _logic setVariable ["ALiVE_roadblockOwner", _roadblockOwner];

            if !(["ALiVE_sys_profile"] call ALiVE_fnc_isModuleAvailable) exitwith {
                ["Profile System module not placed! Exiting..."] call ALiVE_fnc_DumpR;
                _logic setVariable ["startupComplete", true];
            };

            waituntil {!(isnil "ALiVE_ProfileHandler") && {[ALiVE_ProfileSystem,"startupComplete",false] call ALIVE_fnc_hashGet}};

            waituntil {!(isnil "ALIVE_profileSystemInit")};
            [_logic,"start"] call MAINCLASS;
        } else {
            [_logic, "taor", _logic getVariable ["taor", DEFAULT_TAOR]] call MAINCLASS;
            [_logic, "blacklist", _logic getVariable ["blacklist", DEFAULT_TAOR]] call MAINCLASS;
        };
    };

    case "start": {
        if (!isServer) exitwith {};

        private [
            "_clusterType","_placement","_worldName","_file","_clusters","_cluster","_taor","_taorClusters","_blacklist",
            "_sizeFilter","_priorityFilter","_placeSeaPatrols","_blacklistClusters","_center","_error"
        ];

        private _debug = [_logic,"debug"] call MAINCLASS;
        private _faction = [_logic,"faction"] call MAINCLASS;
        private _onEachSpawn = [_logic,"onEachSpawn"] call MAINCLASS;
        private _onEachSpawnOnce = [_logic,"onEachSpawnOnce"] call MAINCLASS;

        if (_debug) then {
            ["----------------------------------------------------------------------------------------"] call ALIVE_fnc_dump;
            ["CP - Startup"] call ALiVE_fnc_dump;
        };


        [_logic,"loadCivClusters"] call MAINCLASS;


        // instantiate static vehicle position data
        [{
            [] call ALIVE_fnc_groupGenerateConfigData;
        }] call CBA_fnc_directCall;

        //Only spawn warning on version mismatch since map index changes were reduced
        //uncomment //_error = true; below for exit
        _error = false;
        if!(isNil "ALIVE_clusterBuild") then {
            private ["_clusterVersion","_clusterBuild","_clusterType","_version","_build","_message"];

            _clusterVersion = ALIVE_clusterBuild select 2;
            _clusterBuild = ALIVE_clusterBuild select 3;
            _clusterType = ALIVE_clusterBuild select 4;
            _version = productVersion select 2;
            _build = productVersion select 3;

            if!(_clusterType == 'Stable') then {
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
            _clusterType = [_logic, "clusterType"] call MAINCLASS;
            _placement = [_logic, "withPlacement"] call MAINCLASS;
            _taor = [_logic, "taor"] call MAINCLASS;
            _blacklist = [_logic, "blacklist"] call MAINCLASS;
            _sizeFilter = parseNumber([_logic, "sizeFilter"] call MAINCLASS);
            _priorityFilter = parseNumber([_logic, "priorityFilter"] call MAINCLASS);
            _placeSeaPatrols = [_logic, "placeSeaPatrols"] call MAINCLASS;


            // check markers for existance
            private ["_marker","_counter"];

            // A name that matches no marker is dropped, and with every TAOR name wrong the
            // module places over the whole map, so say which names went.
            private _taorMissing = _taor select { !(_x call ALIVE_fnc_markerExists) };
            private _blacklistMissing = _blacklist select { !(_x call ALIVE_fnc_markerExists) };

            if(count _taor > 0) then {
                _counter = 0;
                {
                    _marker =_x;
                    if!(_marker call ALIVE_fnc_markerExists) then {
                        _taor = _taor - [_taor select _counter];
                    }else{
                        _counter = _counter + 1;
                    };
                } forEach _taor;
            };

            if(count _blacklist > 0) then {
                _counter = 0;
                {
                    _marker =_x;
                    if!(_marker call ALIVE_fnc_markerExists) then {
                        _blacklist = _blacklist - [_blacklist select _counter];
                    }else{
                        _counter = _counter + 1;
                    };
                } forEach _blacklist;
            };

            if !(_taorMissing isEqualTo []) then {
                ["CP - TAOR marker(s) %1 not found, ignored%2", _taorMissing, ["", ". No TAOR marker is left, so this module places over the whole map"] select (_taor isEqualTo [])] call ALiVE_fnc_dump;
            };
            if !(_blacklistMissing isEqualTo []) then {
                ["CP - Blacklist marker(s) %1 not found, ignored", _blacklistMissing] call ALiVE_fnc_dump;
            };

            private ["_clusters"];

            _clusters = DEFAULT_OBJECTIVES;

            // The towns are copied and filtered in one go, unscheduled: run scheduled, this pure array work
            // shares a few ms a frame with every other script and took 13 s on Takistan.
            isNil {
                switch(_clusterType) do {
                    case "All": {
                        _clusters = ALIVE_clustersCiv select 2;
                        _clusters = [_clusters,_sizeFilter,_priorityFilter] call ALIVE_fnc_copyClusters;
                        _clusters = [_clusters, _taor] call ALIVE_fnc_clustersInsideMarker;
                        _clusters = [_clusters, _blacklist] call ALIVE_fnc_clustersOutsideMarker;
                        {
                            [_x, "debug", [_logic, "debug"] call MAINCLASS] call ALIVE_fnc_cluster;
                        } forEach _clusters;
                        [_logic, "objectives", _clusters] call MAINCLASS;
                    };
                    case "HQ": {
                        if !(isnil "ALIVE_clustersCivHQ") then {
                            if(_sizeFilter == 160) then {
                                _sizeFilter = 0;
                            };
                            _clusters = ALIVE_clustersCivHQ select 2;
                            _clusters = [_clusters,_sizeFilter,_priorityFilter] call ALIVE_fnc_copyClusters;
                            _clusters = [_clusters, _taor] call ALIVE_fnc_clustersInsideMarker;
                            _clusters = [_clusters, _blacklist] call ALIVE_fnc_clustersOutsideMarker;
                            {
                                [_x, "debug", [_logic, "debug"] call MAINCLASS] call ALIVE_fnc_cluster;
                            } forEach _clusters;
                            [_logic, "objectives", _clusters] call MAINCLASS;
                        };
                    };
                    case "Power": {
                        if !(isnil "ALIVE_clustersCivPower") then {
                            if(_sizeFilter == 160) then {
                                _sizeFilter = 0;
                            };
                            _clusters = ALIVE_clustersCivPower select 2;
                            _clusters = [_clusters,_sizeFilter,_priorityFilter] call ALIVE_fnc_copyClusters;
                            _clusters = [_clusters, _taor] call ALIVE_fnc_clustersInsideMarker;
                            _clusters = [_clusters, _blacklist] call ALIVE_fnc_clustersOutsideMarker;
                            {
                                [_x, "debug", [_logic, "debug"] call MAINCLASS] call ALIVE_fnc_cluster;
                            } forEach _clusters;
                            [_logic, "objectives", _clusters] call MAINCLASS;
                        };
                    };
                    case "Comms": {
                        if !(isnil "ALIVE_clustersCivComms") then {
                            if(_sizeFilter == 160) then {
                                _sizeFilter = 0;
                            };
                            _clusters = ALIVE_clustersCivComms select 2;
                            _clusters = [_clusters,_sizeFilter,_priorityFilter] call ALIVE_fnc_copyClusters;
                            _clusters = [_clusters, _taor] call ALIVE_fnc_clustersInsideMarker;
                            _clusters = [_clusters, _blacklist] call ALIVE_fnc_clustersOutsideMarker;
                            {
                                [_x, "debug", [_logic, "debug"] call MAINCLASS] call ALIVE_fnc_cluster;
                            } forEach _clusters;
                            [_logic, "objectives", _clusters] call MAINCLASS;
                        };
                    };
                    case "Marine": {

                        if(_sizeFilter == 160) then {
                            _sizeFilter = 0;
                        };
                        if !(isnil "ALIVE_clustersCivMarine") then {
                            _clusters = ALIVE_clustersCivMarine select 2;
                            _clusters = [_clusters,_sizeFilter,_priorityFilter] call ALIVE_fnc_copyClusters;
                            _clusters = [_clusters, _taor] call ALIVE_fnc_clustersInsideMarker;
                            _clusters = [_clusters, _blacklist] call ALIVE_fnc_clustersOutsideMarker;
                            {
                                [_x, "debug", [_logic, "debug"] call MAINCLASS] call ALIVE_fnc_cluster;
                            } forEach _clusters;
                            [_logic, "objectives", _clusters] call MAINCLASS;
                        };
                    };
                    case "Rail": {
                        if(_sizeFilter == 160) then {
                            _sizeFilter = 0;
                        };
                        if !(isnil "ALIVE_clustersCivRail") then {
                            _clusters = ALIVE_clustersCivRail select 2;
                            _clusters = [_clusters,_sizeFilter,_priorityFilter] call ALIVE_fnc_copyClusters;
                            _clusters = [_clusters, _taor] call ALIVE_fnc_clustersInsideMarker;
                            _clusters = [_clusters, _blacklist] call ALIVE_fnc_clustersOutsideMarker;
                            {
                                [_x, "debug", [_logic, "debug"] call MAINCLASS] call ALIVE_fnc_cluster;
                            } forEach _clusters;
                            [_logic, "objectives", _clusters] call MAINCLASS;
                        };
                    };
                    case "Fuel": {
                        if(_sizeFilter == 160) then {
                            _sizeFilter = 0;
                        };
                        if !(isnil "ALIVE_clustersCivFuel") then {
                            _clusters = ALIVE_clustersCivFuel select 2;
                            _clusters = [_clusters,_sizeFilter,_priorityFilter] call ALIVE_fnc_copyClusters;
                            _clusters = [_clusters, _taor] call ALIVE_fnc_clustersInsideMarker;
                            _clusters = [_clusters, _blacklist] call ALIVE_fnc_clustersOutsideMarker;
                            {
                                [_x, "debug", [_logic, "debug"] call MAINCLASS] call ALIVE_fnc_cluster;
                            } forEach _clusters;
                            [_logic, "objectives", _clusters] call MAINCLASS;
                        };
                    };
                    case "Construction": {
                        if(_sizeFilter == 160) then {
                            _sizeFilter = 0;
                        };
                        if !(isnil "ALIVE_clustersCivConstruction") then {
                            _clusters = ALIVE_clustersCivConstruction select 2;
                            _clusters = [_clusters,_sizeFilter,_priorityFilter] call ALIVE_fnc_copyClusters;
                            _clusters = [_clusters, _taor] call ALIVE_fnc_clustersInsideMarker;
                            _clusters = [_clusters, _blacklist] call ALIVE_fnc_clustersOutsideMarker;
                            {
                                [_x, "debug", [_logic, "debug"] call MAINCLASS] call ALIVE_fnc_cluster;
                            } forEach _clusters;
                            [_logic, "objectives", _clusters] call MAINCLASS;
                        };
                    };
                    case "Settlement": {
                        if !(isnil "ALIVE_clustersCivSettlement") then {
                                _clusters = ALIVE_clustersCivSettlement select 2;
                                _clusters = [_clusters,_sizeFilter,_priorityFilter] call ALIVE_fnc_copyClusters;
                                _clusters = [_clusters, _taor] call ALIVE_fnc_clustersInsideMarker;
                                _clusters = [_clusters, _blacklist] call ALIVE_fnc_clustersOutsideMarker;
                                {
                                    [_x, "debug", [_logic, "debug"] call MAINCLASS] call ALIVE_fnc_cluster;
                                } forEach _clusters;
                                [_logic, "objectives", _clusters] call MAINCLASS;
                            };
                    };
                };
            };

            // If sea patrols are to be placed, store the marine objectives.
            if (_placeSeaPatrols > 0) then {

                if !(isnil "ALIVE_clustersCivMarine") then {
                    private _marineClusters = ALIVE_clustersCivMarine select 2;

                    _marineClusters = [_marineClusters,0,_priorityFilter] call ALIVE_fnc_copyClusters;
                    _marineClusters = [_marineClusters, _taor] call ALIVE_fnc_clustersInsideMarker;
                    _marineClusters = [_marineClusters, _blacklist] call ALIVE_fnc_clustersOutsideMarker;

                    [_logic, "objectivesMarine", _marineClusters] call MAINCLASS;
                };
            };


            // DEBUG -------------------------------------------------------------------------------------
            if(_debug) then {
                ["CP %1 - Startup completed", _faction] call ALiVE_fnc_dump;
                ["CP %2 - Filtered Civ clusters %1",count _clusters, _faction] call ALiVE_fnc_dump;
                ["CP %2 - All Civilian clusters %1", count (ALIVE_clustersCiv select 2), _faction] call ALiVE_fnc_dump;
                ["CP %2 - Settlement clusters %1", count (ALIVE_clustersCivSettlement select 2), _faction] call ALiVE_fnc_dump;
                ["CP %2 - HQ clusters %1",count (ALIVE_clustersCivHQ select 2), _faction] call ALiVE_fnc_dump;
                ["CP %2 - Marine clusters %1",count (ALIVE_clustersCivMarine select 2), _faction] call ALiVE_fnc_dump;
                ["CP %2 - Rail clusters %1",count (ALIVE_clustersCivRail select 2), _faction] call ALiVE_fnc_dump;
                ["CP %2 - Fuel clusters %1",count (ALIVE_clustersCivFuel select 2), _faction] call ALiVE_fnc_dump;
                ["CP %2 - Power clusters %1",count (ALIVE_clustersCivPower select 2), _faction] call ALiVE_fnc_dump;
                ["CP %2 - Comms clusters %1",count (ALIVE_clustersCivComms select 2), _faction] call ALiVE_fnc_dump;
                ["CP %2 - Construction clusters %1",count (ALIVE_clustersCivConstruction select 2), _faction] call ALiVE_fnc_dump;

            };
            // DEBUG -------------------------------------------------------------------------------------

            // Sea Patrol Tasks (#426): every ten minutes, each side with players is given a task to
            // intercept the nearest hostile patrol boat within 3 km of one of them, one task open per
            // side at a time. One loop serves every Civilian Placement module; it starts below once a
            // module with the setting has placed a boat.
            if (isNil "ALiVE_CP_fnc_seaPatrolTasks") then {
                ALiVE_CP_fnc_seaPatrolTasks = {
                    private _open = createHashMap;   // side -> task ID raised last
                    while {true} do {
                        sleep (missionNamespace getVariable ["ALiVE_CP_seaPatrolTaskInterval", 600]);
                        if (!isNil "ALIVE_eventLog" && {!isNil "ALIVE_profileHandler"}) then {
                            ALiVE_CP_seaPatrolBoats = ALiVE_CP_seaPatrolBoats select { !isNil {[ALIVE_profileHandler, "getProfile", _x] call ALIVE_fnc_profileHandler} };
                            // the tasks still running: a cancelled or failed one stays in the task list itself
                            private _tasks = if (isNil "ALIVE_taskHandler") then {[]} else {([ALIVE_taskHandler, "activeTasks", ["", [], [], nil]] call ALIVE_fnc_hashGet) select 1};
                            {
                                private _sideText = _x;
                                private _sideObj = [_sideText] call ALiVE_fnc_sideTextToObject;
                                private _last = _open getOrDefault [_sideText, ""];
                                private _hp = [_sideText] call ALiVE_fnc_getPlayersDataSource;
                                if ((_last == "" || {!(_last in _tasks)}) && {count (_hp select 1) > 0}) then {
                                    private _players = (_hp select 1) apply { [_x] call ALIVE_fnc_getPlayerByUID } select { !isNull _x };
                                    private _best = ""; private _bestD = 3000; private _bestPos = []; private _bestFaction = "";
                                    {
                                        private _prof = [ALIVE_profileHandler, "getProfile", _x] call ALIVE_fnc_profileHandler;
                                        private _bSide = [[_prof, "side", ""] call ALIVE_fnc_hashGet] call ALiVE_fnc_sideTextToObject;
                                        if ((_sideObj getFriend _bSide) < 0.6) then {
                                            private _pos = [_prof, "position", [0,0,0]] call ALIVE_fnc_hashGet;
                                            private _d = selectMin (_players apply { _x distance2D _pos });
                                            if (_d < _bestD) then { _bestD = _d; _best = _x; _bestPos = _pos; _bestFaction = [_prof, "faction", ""] call ALIVE_fnc_hashGet };
                                        };
                                    } forEach ALiVE_CP_seaPatrolBoats;
                                    if (_best != "" && {_bestFaction != ""}) then {
                                        private _taskID = format ["seapatrol_%1_%2", _sideText, round time];
                                        private _taskData = [_taskID, "CP", _sideText, faction (_players select 0), "DestroyVehicles", "NULL",
                                            _bestPos getPos [random 300, random 360], [_hp select 1, _hp select 0], _bestFaction, "Y", "Side", [_best]];
                                        private _event = ["TASK_GENERATE", _taskData, "CP"] call ALIVE_fnc_event;
                                        [ALIVE_eventLog, "addEvent", _event] call ALIVE_fnc_eventLog;
                                        _open set [_sideText, _taskID];
                                        ["CP - sea patrol intercept task for %1 against %2, %3 m from the nearest player", _sideText, _best, round _bestD] call ALiVE_fnc_dump;
                                    };
                                };
                            } forEach ["WEST", "EAST", "GUER"];
                };
            };
                };
            };


            if(_placement) then {

                if!(ALIVE_loadProfilesPersistent) then {

                    // Sea patrols only need marine objectives, so a TAOR over a harbour with no
                    // settlement big enough to count still gets them.
                    if (count _clusters > 0 || {_placeSeaPatrols > 0 && {count ([_logic, "objectivesMarine"] call MAINCLASS) > 0}}) then {
                        // start placement
                        [_logic, "placement"] call MAINCLASS;
                    }else{
                        ["CP [%1] - Warning no locations found for placement, you need to inclcude civilian locations within the TAOR marker: %2",_faction, _taor] call ALiVE_fnc_dumpR;

                        // set module as started
                        _logic setVariable ["startupComplete", true];
                    };

                }else{

                    // Sea Patrol Tasks on a loaded mission: the boats come back as profiles but the list
                    // the tasks pick from was only filled while placing, so it is rebuilt from the restored
                    // boats of this module's factions once the profiles are in.
                    if ((_logic getVariable ["seaPatrolTasks", "false"]) in [true, "true"] && {([_logic, "placeSeaPatrols"] call MAINCLASS) > 0}) then {
                        private _seaFactions = [_faction, [_logic getVariable ["seaPatrolFaction", ""]] call CBA_fnc_trim] select { _x != "" };
                        [_seaFactions] spawn {
                            params ["_seaFactions"];
                            waitUntil { sleep 2; !isNil "ALIVE_profileSystemInit" };
                            private _ships = [ALIVE_profileHandler, "getProfilesByVehicleType", "Ship"] call ALIVE_fnc_profileHandler;
                            if (isNil "_ships") then { _ships = [] };
                            private _boats = _ships select {
                                private _p = [ALIVE_profileHandler, "getProfile", _x] call ALIVE_fnc_profileHandler;
                                !isNil "_p" && {([_p, "faction", ""] call ALIVE_fnc_hashGet) in _seaFactions}
                            };
                            if (isNil "ALiVE_CP_seaPatrolBoats") then { ALiVE_CP_seaPatrolBoats = [] };
                            { ALiVE_CP_seaPatrolBoats pushBackUnique _x } forEach _boats;
                            if (count ALiVE_CP_seaPatrolBoats > 0 && {isNil "ALiVE_CP_seaPatrolTaskLoop"}) then {
                                ALiVE_CP_seaPatrolTaskLoop = [] spawn ALiVE_CP_fnc_seaPatrolTasks;
                            };
                            ["CP - sea patrol tasks after a load: %1 boats of %2", count _boats, _seaFactions] call ALiVE_fnc_dump;
                        };
                    };

                    // Persistent load: "placement" is skipped (profiles were restored elsewhere), so the
                    // roadblock queue is the saved ALIVE_CIV_PLACEMENT_ROADBLOCK_LOCATIONS, this module's
                    // GVAR(ROADBLOCK_LOCATIONS) by another spelling, restored by the Data module. The thread
                    // below builds this module's entries from it, and files under this module the unfiled entries
                    // at its objectives that an older save brings, and those of a module since renamed or moved
                    // (#494).
                    if (isNil QGVAR(ROADBLOCK_LOCATIONS)) then {
                        GVAR(ROADBLOCK_LOCATIONS) = [];
                    };

                    // DEBUG -------------------------------------------------------------------------------------
                    if(_debug) then { ["CP - Profiles are persistent, no creation of profiles"] call ALiVE_fnc_dump; };
                    // DEBUG -------------------------------------------------------------------------------------

                    ["restore", _logic, MAINCLASS] call ALIVE_fnc_reservePersist;   // the reserves not yet woken (F388)

                    // set module as started
                    _logic setVariable ["startupComplete", true];

                };

                // Start Roadblock spawn checker
                if (parsenumber([_logic, "roadBlocks"] call MAINCLASS) > 0) then {
                    [_logic] spawn {

                        private ["_logic","_roadBlocks","_debug","_maxRoadblockSpawnAttempts","_lastRoadblockDebug"];

                        _logic = _this select 0;

                        _roadBlocks = parsenumber([_logic, "roadBlocks"] call MAINCLASS);
                        _debug = [_logic, "debug"] call MAINCLASS;
                        // Read once outside the spawn loop. The picker
                        // value is a static SQM string (multi-class CSV
                        // with optional [F:..] filter prefix that
                        // createRoadblock strips). Threaded into each
                        // createRoadblock call so the validator's
                        // multi-class fitment search can sample the
                        // ticked pool per spawn instead of relying on
                        // the legacy ALiVE_compositions_roadblocks
                        // global / category fallback.
                        // The checkpoint guards take the module's own Garrison Building Patrol, bounded to at
                        // least one so nothing changes for a mission that left the setting alone. Read here
                        // beside the composition pool because the module's own copy is declared further down,
                        // in a different block (#1017).
                        private _roadblockGuardPatrol = (parseNumber ([_logic,"guardPatrolPercentage"] call MAINCLASS)) min 1;
                        private _roadblockComps = [_logic, "roadblockCompositions"] call MAINCLASS;
                        private _roadblockGuardGroups = parseNumber ([_logic, "roadblockGuardGroups"] call MAINCLASS);
                        private _roadblockPatrolGroups = parseNumber ([_logic, "roadblockPatrolGroups"] call MAINCLASS);
                        private _roadblockStaticWeapons = parseNumber ([_logic, "roadblockStaticWeapons"] call MAINCLASS);
                        private _roadblockStaticFallback = (format ["%1", [_logic, "roadblockStaticFallback"] call MAINCLASS]) == "true";
                        // The checkpoint is the module's: its guards take the module's faction and
                        // its On unit spawn code, not whoever happens to dominate the road.
                        private _roadblockFaction = [_logic, "faction"] call MAINCLASS;
                        private _roadblockOnSpawn = [_logic, "onEachSpawn"] call MAINCLASS;
                        private _roadblockOnSpawnOnce = [_logic, "onEachSpawnOnce"] call MAINCLASS;
                        _maxRoadblockSpawnAttempts = 10;
                        _lastRoadblockDebug = -30;

                        // One queue serves every module that places roadblocks. Each entry, [centre, size, attempts,
                        // owner], is filed under the module that queued it, and this thread builds its own and the
                        // unfiled ones at its own objectives (from a save made before entries were filed, or queued by
                        // a second module on the same spot, which files none). Every change to the queue is made in one
                        // unscheduled step, so another module's thread can't come between reading an entry and
                        // changing it. An entry being built stays on the queue, so a save taken meanwhile still holds
                        // it, and is listed in ALiVE_roadblocksBuilding so no other thread builds it too.
                        // The Data module restores a saved queue, so wait for it, or for it saying it's off (two
                        // minutes at most, in case it never says).
                        if (!isNil "ALIVE_sys_data") then {
                            private _dataWaitFrom = time;
                            waitUntil { sleep 1; (ALIVE_sys_data getVariable ["startupComplete", false]) || {missionNamespace getVariable ["ALiVE_sys_data_DISABLED", false]} || {time - _dataWaitFrom > 120} };
                        };
                        private _myOwner = _logic getVariable ["ALiVE_roadblockOwner", ""];
                        // every module that could file roadblocks has taken its name (30 s at most)
                        private _placers = (allMissionObjects "ALiVE_civ_placement") + (allMissionObjects "ALiVE_civ_placement_custom");
                        private _ownerWaitFrom = time;
                        waitUntil { sleep 1; (_placers findIf {isNil {_x getVariable "ALiVE_roadblockOwner"}}) < 0 || {time - _ownerWaitFrom > 30} };
                        private _fnc_orphan = {
                            private _owner = _this param [3, ""];
                            _owner isNotEqualTo "" && {!(_owner in (missionNamespace getVariable ["ALiVE_roadblockOwners", []]))}
                        };
                        private _fnc_building = { ((missionNamespace getVariable ["ALiVE_roadblocksBuilding", []]) findIf { _x isEqualTo _this }) >= 0 };
                        // An entry at one of this module's own objectives with nobody's name on it, or the name of a
                        // module since moved or renamed, is filed under this one, one per objective, so another module
                        // can't build it with its own faction. Where this module has its own entry already, those are
                        // dropped instead. Any other entry filed under a module that isn't here stays queued, unbuilt,
                        // until a module of that name comes back.
                        private _objectives = ([_logic, "objectives"] call MAINCLASS) apply { [[_x, "center"] call ALIVE_fnc_hashGet, [_x, "size"] call ALIVE_fnc_hashGet] };
                        isNil {
                            if (isNil QGVAR(ROADBLOCK_LOCATIONS)) then { GVAR(ROADBLOCK_LOCATIONS) = [] };
                            if (isNil "ALiVE_roadblocksBuilding") then { ALiVE_roadblocksBuilding = [] };
                            // an older build marked finished entries -1 until the end of its pass, and a save could catch one
                            GVAR(ROADBLOCK_LOCATIONS) = GVAR(ROADBLOCK_LOCATIONS) select { _x isEqualType [] && {count _x > 1} };
                            if (_myOwner isNotEqualTo "" && {(GVAR(ROADBLOCK_LOCATIONS) findIf { ((_x param [3, ""]) isEqualTo "" || {_x call _fnc_orphan}) && {!(_x call _fnc_building)} }) >= 0}) then {
                                {
                                    _x params ["_objCentre", "_objSize"];
                                    private _unfiled = { ((_x param [3, ""]) isEqualTo "" || {_x call _fnc_orphan}) && {((_x select 0) distance2D _objCentre) < 1} && {!(_x call _fnc_building)} };
                                    if ((GVAR(ROADBLOCK_LOCATIONS) findIf { (_x param [3, ""]) isEqualTo _myOwner && {((_x select 0) distance2D _objCentre) < 1} }) >= 0) then {
                                        GVAR(ROADBLOCK_LOCATIONS) = GVAR(ROADBLOCK_LOCATIONS) select { !(call _unfiled) };
                                    } else {
                                        private _i = GVAR(ROADBLOCK_LOCATIONS) findIf { (call _unfiled) && {abs ((_x select 1) - _objSize) < 1} };
                                        if (_i >= 0) then {
                                            private _e = GVAR(ROADBLOCK_LOCATIONS) select _i;
                                            GVAR(ROADBLOCK_LOCATIONS) set [_i, [_e select 0, _e select 1, _e param [2, 0], _myOwner]];
                                        };
                                    };
                                } forEach _objectives;
                            };
                        };

                        if (_debug) then { ["TOTAL VAR(ROADBLOCK_LOCATIONS): %1, count: %2", GVAR(ROADBLOCK_LOCATIONS), count GVAR(ROADBLOCK_LOCATIONS)] call ALiVE_fnc_dump };

                        while {true} do {
                            private _mine = GVAR(ROADBLOCK_LOCATIONS) select { _x isEqualType [] && {count _x > 1} && {((_x param [3, ""]) isEqualTo _myOwner && {_myOwner isNotEqualTo ""}) || {(_x param [3, ""]) isEqualTo "" && {private _c = _x select 0; (_objectives findIf { ((_x select 0) distance2D _c) < 1 }) >= 0}}} && {!(_x call _fnc_building)} };
                            if (_mine isEqualTo []) exitWith {};

                            private _timer = time;
                            private _spawnChecks = 0;

                            {
                                private _entry = _x;
                                _entry params ["_position", "_size"];

                                if (([_position, ALIVE_spawnRadius, ALIVE_spawnRadiusJet, ALIVE_spawnRadiusHeli, 0, true] call ALiVE_fnc_anyPlayersInRangeIncludeAir)
                                    || {([_position, ALIVE_spawnRadiusJet] call ALiVE_fnc_anyAutonomousInRange) > 0}) then {

                                    // taken in one step: listed as being built, so only this thread builds it
                                    private _taken = false;
                                    isNil {
                                        if ((GVAR(ROADBLOCK_LOCATIONS) findIf { _x isEqualTo _entry }) >= 0 && {!(_entry call _fnc_building)}) then {
                                            ALiVE_roadblocksBuilding pushBack _entry;
                                            _taken = true;
                                        };
                                    };

                                    if (_taken) then {
                                        _spawnChecks = _spawnChecks + 1;
                                        private _thisroadblockResult = [_position, _size + 150, ceil(_roadBlocks / 30), _debug, _roadblockComps, _roadblockGuardPatrol, _roadblockFaction, _roadblockOnSpawn, _roadblockOnSpawnOnce, true, _roadblockGuardGroups, _roadblockPatrolGroups, _roadblockStaticWeapons, _roadblockStaticFallback] call ALiVE_fnc_createRoadblock;
                                        if (_debug) then { ["_thisroadblockResult: %1, count: %2", _thisroadblockResult, count _thisroadblockResult] call ALiVE_fnc_dump };

                                        // off the queue once built or given up on, else back for another try
                                        private _attempts = (_entry param [2, 0]) + 1;
                                        isNil {
                                            private _b = ALiVE_roadblocksBuilding findIf { _x isEqualTo _entry };
                                            if (_b >= 0) then { ALiVE_roadblocksBuilding deleteAt _b };
                                            private _i = GVAR(ROADBLOCK_LOCATIONS) findIf { _x isEqualTo _entry };
                                            if (_i >= 0) then {
                                                if (count _thisroadblockResult > 0 || {_attempts >= _maxRoadblockSpawnAttempts}) then {
                                                    GVAR(ROADBLOCK_LOCATIONS) deleteAt _i;
                                                } else {
                                                    GVAR(ROADBLOCK_LOCATIONS) set [_i, [_position, _size, _attempts, _entry param [3, ""]]];
                                                };
                                            };
                                        };
                                        // one roadblock at a time, a Smooth Spawn interval per man of a typical roadblock apart, as
                                        // the Virtual AI System spaces its groups: a convoy reaching a ring of checkpoints built them all at once
                                        if (count _thisroadblockResult > 0) then { sleep ((((missionNamespace getVariable ["ALiVE_smoothSpawn", 0.3]) max 0.05) * 5) min 5) };
                                        if (_debug && {count _thisroadblockResult == 0} && {_attempts >= _maxRoadblockSpawnAttempts}) then {
                                            ["Roadblock at %1 failed to spawn after %2 attempts; removing from queue", _position, _attempts] call ALiVE_fnc_dump;
                                        };
                                        if (_debug) then { ["VAR(ROADBLOCK_LOCATIONS): %1, count: %2", GVAR(ROADBLOCK_LOCATIONS), count GVAR(ROADBLOCK_LOCATIONS)] call ALiVE_fnc_dump };
                                    };
                                };
                            } forEach _mine;

                            if (_debug && {(_spawnChecks > 0) || {time - _lastRoadblockDebug > 30}}) then {
                                ["Roadblock iteration time: %1 secs for %2 entries...", time - _timer, count GVAR(ROADBLOCK_LOCATIONS)] call ALiVE_fnc_dump;
                                _lastRoadblockDebug = time;
                            };

                            sleep 1;
                        };
                    };
                };

            }else{

                // DEBUG -------------------------------------------------------------------------------------
                if(_debug) then { ["CP - Objectives Only"] call ALiVE_fnc_dump; };
                // DEBUG -------------------------------------------------------------------------------------

                // set module as started
                _logic setVariable ["startupComplete", true];

            };
        }else{
            // errors
            _logic setVariable ["startupComplete", true];
        };
    };

    case "loadCivClusters": {
        [{
            if (isNil "ALIVE_clustersCiv" && isNil "ALIVE_loadedCivClusters") then {
                private _worldName = toLower worldName;
                private _file = format ["x\alive\addons\civ_placement\clusters\clusters.%1_civ.sqf", _worldName];

                // A terrain with no ALiVE index has no file here: start from empty lists and say so, rather than
                // fail later on an undefined variable and blame the TAOR marker
                if (fileExists _file) then {
                    call compile preprocessFileLineNumbers _file;
                } else {
                    { missionNamespace setVariable [_x, [] call ALIVE_fnc_hashCreate] } forEach ["ALIVE_clustersCiv", "ALIVE_clustersCivHQ", "ALIVE_clustersCivPower", "ALIVE_clustersCivComms", "ALIVE_clustersCivMarine", "ALIVE_clustersCivRail", "ALIVE_clustersCivFuel", "ALIVE_clustersCivConstruction", "ALIVE_clustersCivSettlement"];
                    ["ALiVE CP - %1 has no ALiVE index, so Civilian Placement has no civilian objectives to place on. The Map Indexer module can make one.", worldName] call ALiVE_fnc_dump;
                };
                ALIVE_loadedCIVClusters = true;
            };
        }] call CBA_fnc_directCall;
    };

    // Placement
    case "placement": {
        if (isServer) then {

            private ["_debug","_clusters","_cluster","_size","_roadBlocks","_type",
            "_faction","_ambientVehicleAmount","_placeHelis","_factionConfig","_factionSideNumber","_side","_countProfiles","_vehicleClass",
            "_position","_direction","_unitBlackist","_vehicleBlacklist","_groupBlacklist","_heliClasses","_nodes","_airClasses","_node",
            "_customInfantryCount","_customMotorisedCount","_customMechanisedCount","_customArmourCount","_customSpecOpsCount","_file"];


            _debug = [_logic, "debug"] call MAINCLASS;

            // DEBUG -------------------------------------------------------------------------------------
            if(_debug) then {
                ["----------------------------------------------------------------------------------------"] call ALIVE_fnc_dump;
                ["CP - Placement"] call ALiVE_fnc_dump;
            };
            // DEBUG -------------------------------------------------------------------------------------

            _clusters = [_logic, "objectives"] call MAINCLASS;

            private _guardProbability = parseNumber([_logic, "guardProbability"] call MAINCLASS);

            // A count box holding something that isn't a number counts as 0: say so, rather than place
            // nothing without a word.
            {
                _x params ["_box", "_text"];
                if (_text isEqualType "" && {((toArray _text) findIf {!(_x in [32, 45, 46] || {_x >= 48 && {_x <= 57}})}) > -1}) then {
                    ["CP - the %1 count box holds ""%2"", which isn't a number, so it counts as 0", _box, _text] call ALiVE_fnc_dump;
                };
            } forEach [["infantry", [_logic, "customInfantryCount"] call MAINCLASS], ["motorised", [_logic, "customMotorisedCount"] call MAINCLASS], ["mechanised", [_logic, "customMechanisedCount"] call MAINCLASS], ["armour", [_logic, "customArmourCount"] call MAINCLASS], ["spec ops", [_logic, "customSpecOpsCount"] call MAINCLASS]];
            _customInfantryCount = [_logic, "customInfantryCount"] call MAINCLASS;

            if(_customInfantryCount == "") then {
                _customInfantryCount = 666;
            }else{
                _customInfantryCount = parseNumber _customInfantryCount;
            };

            _customMotorisedCount = [_logic, "customMotorisedCount"] call MAINCLASS;

            if(_customMotorisedCount == "") then {
                _customMotorisedCount = 666;
            }else{
                _customMotorisedCount = parseNumber _customMotorisedCount;
            };

            _customMechanisedCount = [_logic, "customMechanisedCount"] call MAINCLASS;

            if(_customMechanisedCount == "") then {
                _customMechanisedCount = 666;
            }else{
                _customMechanisedCount = parseNumber _customMechanisedCount;
            };

            _customArmourCount = [_logic, "customArmourCount"] call MAINCLASS;

            if(_customArmourCount == "") then {
                _customArmourCount = 666;
            }else{
                _customArmourCount = parseNumber _customArmourCount;
            };

            _customSpecOpsCount = [_logic, "customSpecOpsCount"] call MAINCLASS;

            if(_customSpecOpsCount == "") then {
                _customSpecOpsCount = 666;
            }else{
                _customSpecOpsCount = parseNumber _customSpecOpsCount;
            };

            _type = [_logic, "type"] call MAINCLASS;
            _faction = [_logic, "faction"] call MAINCLASS;
            _size = parseNumber([_logic, "size"] call MAINCLASS);
            _roadBlocks = parsenumber([_logic, "roadBlocks"] call MAINCLASS);

            _factionConfig = _faction call ALiVE_fnc_configGetFactionClass;
            _factionSideNumber = getNumber(_factionConfig >> "side");
            // Outbreak: a faction listed as zombies is placed on the zombie side, CIV_F included
            private _zombieSideNumber = ["EAST", "WEST", "GUER"] find (toUpper (missionNamespace getVariable ["ALiVE_ZOMBIESIDE", "EAST"]));
            private _zombieFactions = if ((missionNamespace getVariable ["ALiVE_GAMEMODE", ""]) == "outbreak") then { missionNamespace getVariable ["ALiVE_zombieFactions", []] } else { [] };
            if ((toLower _faction) in _zombieFactions) then { _factionSideNumber = _zombieSideNumber max 0 };
            if (_factionSideNumber == 3 && {(missionNamespace getVariable ["ALiVE_GAMEMODE", ""]) == "outbreak"}) then {
                ["CP [%1] - Warning %1 is a civilian faction and is not listed as zombies on the Virtual AI module, so civilians would hold the towns as a military force. List it under the zombie factions there, or pick a military faction.", _faction] call ALiVE_fnc_dumpR;
            };
            _side = _factionSideNumber call ALIVE_fnc_sideNumberToText;
            _countProfiles = 0;

            // #949 - opt-in artillery at civilian objectives (ported from mil_placement #887).
            private _placeArtillery = [_logic, "placeArtillery"] call MAINCLASS;
            // Optional donor faction: batteries can come from a sister branch on
            // the same side (e.g. RHS guns supporting a faction whose own OOB
            // fields none). Empty = use the force faction.
            private _artilleryFaction = trim ([_logic, "artilleryFaction"] call MAINCLASS);
            if (_artilleryFaction != "") then {
                private _donorConfig = _artilleryFaction call ALiVE_fnc_configGetFactionClass;
                if (!isClass _donorConfig) then {
                    ["CP [%1] - Artillery faction %2 not found in CfgFactionClasses - artillery reverts to the force faction",_faction,_artilleryFaction] call ALiVE_fnc_dump;
                    _artilleryFaction = "";
                } else {
                    private _donorSideNumber = getNumber (_donorConfig >> "side");
                    if ((toLower _artilleryFaction) in _zombieFactions) then { _donorSideNumber = _zombieSideNumber max 0 };
                    if (_donorSideNumber != _factionSideNumber) then {
                        ["CP [%1] - Artillery faction %2 does not fight for side %3 - artillery reverts to the force faction",_faction,_artilleryFaction,_side] call ALiVE_fnc_dump;
                        _artilleryFaction = "";
                    };
                };
            };
            // Artillery type (A. Ares on Discord, 26 Oct): ANY keeps today's path; MORTAR, TOWED and SP pick
            // groups and vehicles of that kind
            private _artilleryType = toUpper (trim ([_logic, "artilleryType"] call MAINCLASS));
            if !(_artilleryType in ["ANY","MORTAR","TOWED","SP"]) then { _artilleryType = "ANY" };


            // DEBUG -------------------------------------------------------------------------------------
            if(_debug) then {
                ["CP [%1] - Size: %2 Type: %3 SideNum: %4 Side: %5 Faction: %6",_faction,_size,_type,_factionSideNumber,_side,_faction] call ALiVE_fnc_dump;
            };
            // DEBUG -------------------------------------------------------------------------------------


            // Load static data
            call ALiVE_fnc_staticDataHandler;

            // Spawn the main force

            private [
                "_countArmored","_countMechanized","_countMotorized","_countInfantry",
                "_countAir","_countSpecOps","_groups","_motorizedGroups","_infantryGroups","_group","_groupPerCluster","_totalCount","_center","_size","_position",
                "_groupCount","_clusterCount","_countSeaPatrols","_readiness","_placeSeaPatrols"
            ];

            // DEBUG -------------------------------------------------------------------------------------
            if(_debug) then {
                ["CP [%1] - Size: %2",_faction,_size] call ALiVE_fnc_dump;
            };
            // DEBUG -------------------------------------------------------------------------------------

            _countArmored = 0;
            _countMechanized = 0;
            _countMotorized = 0;
            _countInfantry = 0;
            _countAir = 0;
            _countSpecOps = 0;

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


            private _guardProbabilityCount = [_countInfantry,[_logic, "guardProbability"] call MAINCLASS] call ALIVE_fnc_infantryGuardProbabilityCount;
            // an exact count typed beside the dropdown wins, capped like the dropdown by the infantry there is (19 Oct 2026)
            private _guardCountTyped = format ["%1", _logic getVariable ["guardCount", ""]];
            if (_guardCountTyped != "") then { _guardProbabilityCount = ((round parseNumber _guardCountTyped) min (_countInfantry - 1)) max 0 };
            // DEBUG -------------------------------------------------------------------------------------
            if(_debug) then {
	            ["CP [%1] - Garrison _guardProbabilityCount: %2", _faction, _guardProbabilityCount] call ALIVE_fnc_dump;
            };
            // DEBUG -------------------------------------------------------------------------------------
            
            if (_guardProbabilityCount > 0) then {
              _countInfantry = _countInfantry - _guardProbabilityCount;
            };


            // DEBUG -------------------------------------------------------------------------------------
            if(_debug) then {
                ["CP [%1] - Main force creation ",_faction] call ALiVE_fnc_dump;
                ["Count Armor: %1",_countArmored] call ALIVE_fnc_dump;
                ["Count Mech: %1",_countMechanized] call ALIVE_fnc_dump;
                ["Count Motor: %1",_countMotorized] call ALIVE_fnc_dump;
                ["Count Air: %1",_countAir] call ALIVE_fnc_dump;
                ["Count Infantry: %1",_countInfantry] call ALIVE_fnc_dump;
                ["Count Garrison Infantry: %1",_guardProbabilityCount] call ALIVE_fnc_dump;
                ["Count Spec Ops: %1",_countSpecOps] call ALIVE_fnc_dump;
            };
            // DEBUG -------------------------------------------------------------------------------------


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

            // ---- AI Artillery (#949, ported from mil_placement #887) ------------
            // Opt-in batteries ride the normal group pipeline so OPCOM buckets
            // them as an artillery force class. Batteries the faction's CfgGroups
            // cannot supply (no Artillery group, or rocket artillery out-ranged by
            // a small terrain) are vehicle-composed gun-by-gun by the fallback
            // lambda. Pushed BEFORE the _infantryGroupStart snapshot below so the
            // SP-gun's LandVehicle class flows through the vehicle/reserve path.
            private _countArtillery = 0;
            if (_placeArtillery) then {
                _countArtillery = (floor (_size / 100)) max 1;
            };
            // #949 - observable count for the self-test (matches MP's Count Artillery line)
            if (_placeArtillery && _debug) then {
                ["CP [%1] - Count Artillery: %2 (size %3)",_faction,_countArtillery,_size] call ALiVE_fnc_dump;
            };

            private _artilleryWarned = false;
            private _artilleryFallback = 0;
            private _artilleryGroupNames = [];
            // rocket artillery (4-5km min range) has nothing to shoot at on small
            // terrains - defer rockets there and vehicle-compose howitzers instead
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
                ["CP [%1] - Place Artillery: %2 has no %3 artillery groups or vehicles, placing what it has",_faction,_artySourceFaction,_artilleryType] call ALiVE_fnc_dump;
                _artilleryType = "ANY";
                _artyPickNote = "";
            };
            if (_countArtillery > 0 && _debug) then {
                ["CP [%1] - Place Artillery: type %2, candidates from %3: %4, typed groups: %5",_faction,_artilleryType,_artySourceFaction,_artyClasses,_typedGroups] call ALiVE_fnc_dump;
            };


            // Fallback: vehicle-compose the batteries the group pull could not
            // supply. Placed immediately via createProfilesCrewedVehicle (not via
            // _groups), so these standalone crewed profiles sit outside the index-
            // based classification. Anchored on cluster centres.
            private _fnc_placeFallbackArtillery = {
                if (_artilleryFallback > 0 && {!isNil "_clusters"} && {count _clusters > 0}) then {
                    // _artySourceFaction and _artyClasses are worked out above (Artillery type)
                    if (_artyPickNote != "") then { ["CP [%1] - Place Artillery: %2 (%3), composing from what it has",_faction,_artyPickNote,_artySourceFaction] call ALiVE_fnc_dump };
                    if (count _artyClasses == 0) then {
                        ["CP [%1] - Place Artillery: %2 has no artillery groups AND no artillery vehicles - nothing to place",_faction,_artySourceFaction] call ALiVE_fnc_dump;
                    } else {
                        private _usedArtyPositions = [];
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
                                    [_artyClass, _side, _artySourceFaction, "PRIVATE", _safePos, _safeDir, false, _artySourceFaction] call ALIVE_fnc_createProfilesCrewedVehicle;
                                    _countProfiles = _countProfiles + 2;
                                    _gunsPlaced = _gunsPlaced + 1;
                                };
                            };

                            if (_gunsPlaced > 0) then {
                                if (_debug) then {
                                    ["CP [%1] - Artillery battery composed from vehicles: %2 x %3 at grid %4", _faction, _gunsPlaced, _artyClass, mapGridPosition _cPos] call ALiVE_fnc_dump;
                                };
                            } else {
                                if (_debug) then {
                                    ["CP [%1] - Artillery battery %2: no clear position near grid %3, skipped", _faction, _b, mapGridPosition _cPos] call ALiVE_fnc_dump;
                                };
                            };
                        };
                    };
                };
            };

            if (_artilleryFaction != "") then {
                // attached batteries come from the donor faction - the group
                // pipeline is single-faction, so every battery is vehicle-composed
                _artilleryFallback = _countArtillery;
                if (_countArtillery > 0 && _debug) then {
                    ["CP [%1] - Place Artillery: composing %2 batteries from donor faction %3",_faction,_countArtillery,_artilleryFaction] call ALiVE_fnc_dump;
                };
            } else {
                for "_i" from 0 to _countArtillery -1 do {
                    _group = if (_artilleryType != "ANY") then { if (count _typedGroups > 0) then { selectRandom _typedGroups } else { "FALSE" } } else { ["Artillery",_faction] call ALIVE_fnc_configGetRandomGroup };
                    if!(_group == "FALSE") then {
                        if (_smallMapForRockets && {[_faction, _group] call ALIVE_fnc_groupIsRocketArtillery}) then {
                            _artilleryFallback = _artilleryFallback + 1;
                            if (!_artilleryWarned) then {
                                _artilleryWarned = true;
                                ["CP [%1] - Place Artillery: %2 is rocket artillery, out-ranged by this terrain (worldSize %3) - composing a howitzer battery instead",_faction,_group,worldSize] call ALiVE_fnc_dump;
                            };
                        } else {
                            _groups pushback _group;
                            _artilleryGroupNames pushBack _group;
                        };
                    } else {
                        _artilleryFallback = _artilleryFallback + 1;
                        if (!_artilleryWarned) then {
                            _artilleryWarned = true;
                            ["CP [%1] - Place Artillery: the faction has no %2Artillery groups - composing batteries from its artillery vehicles instead",_faction,if (_artilleryType == "ANY") then {""} else {_artilleryType + " "}] call ALiVE_fnc_dump;
                        };
                    };
                };
            };

            // place any batteries the group pull could not provide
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

            // Track infantry boundary in _groups so the reserve-pool
            // dispatcher can tell vehicle groups (armor + mech + motor,
            // pushed first) apart from infantry-equivalent groups
            // (Infantry only - Air and SpecOps come after and stay
            // always-active outside the reserve model).
            private _groupsBeforeInfantry = +_groups;
            private _infantryGroupStart = count _groups;

            _infantryGroups = [];
            for "_i" from 0 to _countInfantry -1 do {
                _group = ["Infantry",_faction] call ALIVE_fnc_configGetRandomGroup;
                if!(_group == "FALSE") then {
                    _infantryGroups pushback _group;
                }
            };

            _groups = _groups + _infantryGroups;
            private _infantryGroupEnd = count _groups;

            private _airGroups = [];
            for "_i" from 0 to _countAir -1 do {
                _group = ["Air",_faction] call ALIVE_fnc_configGetRandomGroup;
                if!(_group == "FALSE") then {
                    _airGroups pushback _group;
                };
            };
            _groups = _groups + _airGroups;

            for "_i" from 0 to _countSpecOps -1 do {
                _group = ["SpecOps",_faction] call ALIVE_fnc_configGetRandomGroup;
                if!(_group == "FALSE") then {
                    _groups pushback _group;
                };
            };

            _groups = _groups - ALiVE_PLACEMENT_GROUPBLACKLIST;
            _infantryGroups = _infantryGroups - ALiVE_PLACEMENT_GROUPBLACKLIST;
            // Blacklist removal can shift indexes - recompute the boundary.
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
            // Air groups come straight after the infantry. They sit parked with no orders, so the
            // reserve threshold leaves them out of an objective's active force.
            private _airGroupEnd = _infantryGroupEnd + count (_airGroups - ALiVE_PLACEMENT_GROUPBLACKLIST);

            // DEBUG -------------------------------------------------------------------------------------
            if(_debug) then {
                ["CP [%1] - Groups ",_groups] call ALiVE_fnc_dump;
            };
            // DEBUG -------------------------------------------------------------------------------------


            // Position and create groups
            _groupCount = count _groups;
            _clusterCount = count _clusters;
            // With no land objectives (only sea patrols to place) no group has anywhere to go.
            _groupPerCluster = if (_clusterCount > 0) then { floor(_groupCount / _clusterCount) } else { 0 };
            // Groups that don't divide evenly go one each to the first objectives. Left out, they
            // were never placed, and they're the end of the list: spec ops, then air.
            private _groupsLeftOver = if (_clusterCount > 0) then { _groupCount - (_groupPerCluster * _clusterCount) } else { 0 };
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
                    ["CP %1 - Groups by objective size (m/buildings:groups), objectives %2-%3 of %4: %5", _faction, _k + 1, (_k + 40) min _clusterCount, _clusterCount,
                        (_each select [_k, 40]) joinString " "] call ALiVE_fnc_dump;
                };
            };
            // Each objective takes the next run of the list, and the list is vehicles, then infantry, then the rest, so the
            // first objectives got every vehicle group and the rest infantry only (A. Ares on Discord, 27 Oct). Dealt instead as
            // cards round a table: objective 1 takes groups 1, N+1, 2N+1..., objective 2 takes 2, N+2..., the same number
            // each as before. A group's kind goes with it, as the kind used to be read from where it sat in the list
            private _groupKinds = [];
            for "_i" from 0 to _groupCount - 1 do {
                _groupKinds pushBack (switch (true) do {
                    case (_i < _infantryGroupStart): { "vehicle" };
                    case (_i < _infantryGroupEnd): { "infantry" };
                    case (_i < _airGroupEnd): { "air" };
                    default { "other" };
                });
            };
            if (_clusterCount > 1 && {_groupCount > _clusterCount}) then {
                private _dealt = [];
                if (!_bySize) then {
                    for "_c" from 0 to _clusterCount - 1 do {
                        for "_i" from _c to _groupCount - 1 step _clusterCount do { _dealt pushBack _i };
                    };
                } else {
                    // the same round of the table, passing over an objective once it holds its share (#1218)
                    private _hands = _shareOf apply { [] };
                    private _c = -1;
                    for "_i" from 0 to _groupCount - 1 do {
                        private _turns = 0;
                        _c = (_c + 1) mod _clusterCount;
                        while { _turns < _clusterCount && {count (_hands select _c) >= (_shareOf select _c)} } do { _c = (_c + 1) mod _clusterCount; _turns = _turns + 1 };
                        if (_turns < _clusterCount) then { (_hands select _c) pushBack _i };
                    };
                    { _dealt append _x } forEach _hands;
                };
                _groups = _dealt apply { _groups select _x };
                _groupKinds = _dealt apply { _groupKinds select _x };
            };
            _totalCount = 0;

            // Reserve-pool placement model. Mirrors mil_placement semantics:
            // Readiness = fraction of force ACTIVE at start; the rest stay in
            // per-cluster reserve pools. The legacy `_readiness = (1 - x) * n`
            // garrison-vs-patrol slider is replaced by `_garrisonCount` from
            // the new `activePatrolPercent` attribute.
            //
            // Semantic change for existing CP missions: Readiness no longer
            // controls the garrison fraction; that's now `activePatrolPercent`.
            // Readiness controls active vs reserve.
            _readiness = parseNumber([_logic, "readinessLevel"] call MAINCLASS);
            private _activePatrolPercent = parseNumber([_logic, "activePatrolPercent"] call MAINCLASS);
            private _vehicleEmptyLocked = (parseNumber([_logic, "reserveEmptyVehicleLocked"] call MAINCLASS)) > 0;

            private _vehicleGroupCount = _infantryGroupStart;
            private _vehicleActiveCount = round (_vehicleGroupCount * _readiness);
            private _infantryGroupCount = _infantryGroupEnd - _infantryGroupStart;
            private _infantryActiveCount = round (_infantryGroupCount * _readiness);
            private _garrisonCount = round (_infantryActiveCount * (1 - _activePatrolPercent));
            private _activePlacedCount = 0;
            private _infantryActivePlacedCount = 0;
            private _vehicleActivePlacedCount = 0;
            // Readiness is shared out as the groups are handed out, not used up first: each group is active while
            // the actives so far of its kind are short of Readiness times the groups of that kind seen so far.
            // Used up first, the first objectives got every active group and the rest only reserves, which stay
            // empty until a player comes near. The total is unchanged. Military Placement does the same.
            private _vehicleSeen = 0;
            private _infantrySeen = 0;

            // Helper: extract first LandVehicle classname from a CfgGroups class.
            private _fnc_getGroupVehicleClass = {
                params ["_groupClass", "_groupFaction"];
                private _config = [_groupFaction, _groupClass] call ALIVE_fnc_configGetGroup;
                if (count _config == 0) exitWith { "" };
                private _result = "";
                for "_i" from 0 to (count _config - 1) do {
                    if (_result != "") exitWith {};
                    private _entry = _config select _i;
                    if (isClass _entry) then {
                        private _veh = getText (_entry >> "vehicle");
                        if (_veh isKindOf "LandVehicle") then { _result = _veh };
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
            _vehicleActiveCount = round ((_vehicleGroupCount - ({[_x, _faction] call _fnc_groupHasGun} count (_groups select [0, _vehicleGroupCount]))) * _readiness);

            // Helper: cluster-aware parking-position lookup.
            private _fnc_findVehicleParkingPos = {
                params ["_vehicleClass", "_clusterCenter", "_clusterSize"];
                if (_vehicleClass == "") exitWith {
                    [_clusterCenter getPos [(random (_clusterSize / 2)) + 30, random 360], random 360]
                };
                private _fnc_isFlatEnough = {
                    params ["_pos"];
                    private _flat = _pos isFlatEmpty [-1, -1, 0.4, 5, 0, false, objNull];
                    count _flat >= 2
                };
                private _searchRadius = (_clusterSize + 100) max 200;
                private _seedPos = _clusterCenter getPos [(random (_clusterSize / 2)) + 30, random 360];
                private _seedDir = random 360;
                private _result = [_vehicleClass, _seedPos, _searchRadius, "road", _seedDir] call ALiVE_fnc_findVehicleSpawnPosition;
                if (count _result >= 2 && {[_result select 0] call _fnc_isFlatEnough}) exitWith { _result };
                _result = [_vehicleClass, _seedPos, _searchRadius, "auto", _seedDir] call ALiVE_fnc_findVehicleSpawnPosition;
                if (count _result >= 2 && {[_result select 0] call _fnc_isFlatEnough}) exitWith { _result };
                if ([_seedPos] call _fnc_isFlatEnough) exitWith { [_seedPos, _seedDir] };
                _result = [_vehicleClass, _clusterCenter, _clusterSize * 3, "auto", _seedDir] call ALiVE_fnc_findVehicleSpawnPosition;
                if (count _result >= 2 && {[_result select 0] call _fnc_isFlatEnough}) exitWith { _result };
                [_clusterCenter getPos [50, random 360], _seedDir]
            };

            // Resolve faction side once for vehicle profile creation.
            private _factionConfigCP = _faction call ALiVE_fnc_configGetFactionClass;
            private _factionSideNumberCP = getNumber(_factionConfigCP >> "side");
            if ((missionNamespace getVariable ["ALiVE_GAMEMODE", ""]) == "outbreak" && {(toLower _faction) in (missionNamespace getVariable ["ALiVE_zombieFactions", []])}) then {
                _factionSideNumberCP = (["EAST", "WEST", "GUER"] find (toUpper (missionNamespace getVariable ["ALiVE_ZOMBIESIDE", "EAST"]))) max 0;
            };
            private _sideCP = _factionSideNumberCP call ALIVE_fnc_sideNumberToText;

            if (isNil QGVAR(ROADBLOCK_LOCATIONS)) then {
                GVAR(ROADBLOCK_LOCATIONS) = [];
            };

            // Anti-air, placed as Military Placement places it (ALiVE_fnc_MPplaceAA)
            private _aaCountCP = [_logic, "aaCount"] call MAINCLASS;
            _aaCountCP = if (_aaCountCP isEqualType 0) then { _aaCountCP } else { parseNumber format ["%1", _aaCountCP] };
            if (_aaCountCP > 0) then {
                private _aaBehaviourCP = [_logic, "aaBehaviour"] call MAINCLASS;
                if (_aaBehaviourCP == "") then { _aaBehaviourCP = "static" };
                _countProfiles = _countProfiles + ([_logic, _clusters, _faction, _sideCP, _aaCountCP, _aaBehaviourCP, [_logic, "aaClasses"] call MAINCLASS, _debug,
                    [_logic, "onEachSpawn"] call MAINCLASS, [_logic, "onEachSpawnOnce"] call MAINCLASS] call ALiVE_fnc_MPplaceAA);
            };

            _countSeaPatrols = 0;

            // Place Sea Patrols (if available) near Marine Objectives
            _placeSeaPatrols = [_logic, "placeSeaPatrols"] call MAINCLASS;
            if (_placeSeaPatrols > 0) then {

                // Check to see if there are any marine objectives
                private _marineClusters = [_logic, "objectivesMarine"] call MAINCLASS;

                if(_debug) then {
                    ["CP [%1] - Placing Sea Patrols at %2 marine clusters",_faction, count _marineClusters] call ALiVE_fnc_dump;
                };

                // Sea Patrol Faction (#957): most factions have no boats, so the patrols can come
                // from another faction on the same side, CSAT's for an FIA objective say.
                private _seaFaction = _faction;
                private _borrowed = [_logic getVariable ["seaPatrolFaction", ""]] call CBA_fnc_trim;
                if (_borrowed != "") then {
                    switch (true) do {
                        case !(isClass (configFile >> "CfgFactionClasses" >> _borrowed)): {
                            ["CP [%1] - Sea Patrol Faction '%2' is not a faction in this game, so the objective's own faction is used", _faction, _borrowed] call ALiVE_fnc_dump;
                        };
                        case ((_borrowed call ALiVE_fnc_factionSide) != (_faction call ALiVE_fnc_factionSide)): {
                            ["CP [%1] - Sea Patrol Faction '%2' is on another side, so the objective's own faction is used", _faction, _borrowed] call ALiVE_fnc_dump;
                        };
                        case ((["Naval", _borrowed] call ALIVE_fnc_configGetRandomGroup) == "FALSE"): {
                            ["CP [%1] - Sea Patrol Faction '%2' has no Naval group, so the objective's own faction is used", _faction, _borrowed] call ALiVE_fnc_dump;
                        };
                        default { _seaFaction = _borrowed };
                    };
                };

                { // For each marine cluster

                    // Get naval group
                    private _seaPatrolGroup = ["Naval", _seaFaction] call ALIVE_fnc_configGetRandomGroup;

                    // Check to see if a naval group is available
                    if (_seaPatrolGroup != "FALSE") then {

                        // Find nearest sea sector
                        _center = [_x, "center"] call ALIVE_fnc_hashGet;
                        private _pos = [_center, true] call ALiVE_fnc_getClosestSea;

                        // Ensure position is in the water
                        if (surfaceIsWater _pos) then {

                            //chance of sea patrol
                            if ((random 1) < _placeSeaPatrols) then {
                                // Create a sea patrol profile (mark it busy)
                                private _seaPatrol = [_seaPatrolGroup, _pos, random(360), true, _seaFaction, true, false, "STEALTH", _onEachSpawn, _onEachSpawnOnce] call ALIVE_fnc_createProfilesFromGroupConfig;

                                // Set Waypoints for patrol
                                {
                                    if (([_x,"type"] call ALiVE_fnc_HashGet) == "entity") then {
                                        // round the module's TAOR, not only this harbour
                                        [_x, "setActiveCommand", ["ALiVE_fnc_SeaPatrol","spawn",[1000,"AWARE",_center,([_logic, "taor"] call MAINCLASS) select { [_x] call ALIVE_fnc_markerExists }]]] call ALIVE_fnc_profileEntity;
                                        _countSeaPatrols = _countSeaPatrols + 1;
                                    } else {
                                        // Sea Patrol Tasks (#426): the boat is noted for the intercept tasks.
                                        if ((_logic getVariable ["seaPatrolTasks", "false"]) in [true, "true"]) then {
                                            if (isNil "ALiVE_CP_seaPatrolBoats") then { ALiVE_CP_seaPatrolBoats = [] };
                                            ALiVE_CP_seaPatrolBoats pushBack ([_x,"profileID",""] call ALiVE_fnc_HashGet);
                                        };
                                    };
                                } foreach _seaPatrol;
                            };
                        } else {

                            // Didn't find a position in the sea
                            if(_debug) then {
                                ["CP [%1] - Pos: %2 - Didn't find sea sector for naval patrol",_faction,_pos] call ALiVE_fnc_dump;
                            };
                        };
                    } else {

                        // Didn't find a naval group
                        if(_debug) then {
                            ["CP [%1] - Size: %2 - Didn't find group for naval patrol",_faction,_size] call ALiVE_fnc_dump;
                        };
                    };
                } forEach _marineClusters;

                if(true) then {
                    ["CP [%1] - Created %2 Sea Patrols",_faction, _countSeaPatrols] call ALiVE_fnc_dump;
                };
                if (!isNil "ALiVE_CP_seaPatrolBoats" && {isNil "ALiVE_CP_seaPatrolTaskLoop"}) then {
                    ALiVE_CP_seaPatrolTaskLoop = [] spawn ALiVE_CP_fnc_seaPatrolTasks;
                };


            };

            {
                private ["_guardGroup","_guards","_center","_size"];

                _center = [_x, "center"] call ALIVE_fnc_hashGet;
                _size = [_x, "size"] call ALIVE_fnc_hashGet;
                
                
                // DEBUG -------------------------------------------------------------------------------------
                if(_debug) then {
                  ["CP [%1] - Garrison _guardProbabilityCount: %2", _faction, _guardProbabilityCount] call ALIVE_fnc_dump;           
                };
                // DEBUG -------------------------------------------------------------------------------------
                    
                private _guardRadius = parseNumber([_logic, "guardRadius"] call MAINCLASS);
                private _guardPatrolPercentage = parseNumber([_logic, "guardPatrolPercentage"] call MAINCLASS);
                private _garrisonPatrolBehaviour = toUpper ([_logic, "garrisonPatrolBehaviour"] call MAINCLASS);
                // Preferred garrison buildings, still in the canonical Class=idx,idx;... string the
                // attribute holds. Read once here beside the other garrison settings and threaded to
                // each garrison command below; the seating code parses it. Empty means no override,
                // which is what a mission that never touches the setting gets.
                private _preferredGarrisonPositions = [_logic, "preferredGarrisonPositions"] call MAINCLASS;
                if (isNil "_preferredGarrisonPositions" || {!(_preferredGarrisonPositions isEqualType "")}) then { _preferredGarrisonPositions = "" };
                private _garrisonPatrolSpeed = toUpper ([_logic, "garrisonPatrolSpeed"] call MAINCLASS);
                // Capped to match the search. fnc_garrison caps a garrison's search at 700 m
                // however large the objective, and some civilian clusters run past 1400, so
                // scattering by the raw size would put a group outside the very disc its
                // garrison sweeps and leave it further from every candidate than the sweep
                // can reach (#1016).
                private _guardDistance = _size min 700;

                // Capture cluster ref - inner profile foreaches shadow _x.
                private _cluster = _x;

                // Per-cluster reserve metadata. Mirrors mil_placement.
                [_x, "reservePool", []] call ALiVE_fnc_hashSet;
                [_x, "reserveActiveAtSpawn", 0] call ALiVE_fnc_hashSet;
                [_x, "activeProfileIDs", []] call ALiVE_fnc_hashSet;
                [_x, "lastReserveWake", -999] call ALiVE_fnc_hashSet;
                [_x, "reserveModule", _logic] call ALiVE_fnc_hashSet;
                [_x, "reserveModuleClass", MAINCLASS] call ALiVE_fnc_hashSet;

                // A town's guards are made in one go, unscheduled: scheduled, each group waited for its few ms
                // a frame and the guards took 25 s of the start-up on Takistan. A few tens of ms a town.
                isNil {
                    if(count _infantryGroups > 0 && _guardProbabilityCount > 0) then {
                     for "_i" from 0 to _guardProbabilityCount -1 do {

                        _guardGroup = (selectRandom _infantryGroups);
                        // Water-aware random pick - up to 10 retries before
                        // falling back to _center. Prevents coastal civ
                        // clusters from dropping infantry profiles in water.
                        private _guardPos = _center;
                        for "_try" from 1 to 10 do {
                            private _candidate = [_center, _guardDistance] call CBA_fnc_RandPos;
                            if (!surfaceIsWater _candidate) exitWith { _guardPos = _candidate };
                        };
                        _guards = [_guardGroup, _guardPos, random(360), true, _faction, false, false, "STEALTH", _onEachSpawn, _onEachSpawnOnce] call ALIVE_fnc_createProfilesFromGroupConfig;

                        // DEBUG -------------------------------------------------------------------------------------
                        if(_debug) then {
                          ["CP [%1] - Placing Garrison Guards - %2 at %3, %4 m from the objective centre (guard radius %5, objective size %6)", _faction, _guardGroup, mapGridPosition _guardPos, round (_guardPos distance2D _center), round _guardRadius, round _size] call ALiVE_fnc_dump;
                        };
                        // DEBUG -------------------------------------------------------------------------------------

                        // Garrison & Patrols instead of the static garrison.
                        {
                            if (([_x,"type"] call ALiVE_fnc_HashGet) == "entity") then {
                              // The garrison searches the objective it was sent to hold, from that objective's
                              // centre and sized to it, rather than a guard radius around wherever it was
                              // scattered to within it. A cluster's size is the distance from its centre to its
                              // farthest building, so a group scattered by that and told to look only a guard
                              // radius around its own spot could stand beyond reach of every building the
                              // objective has. The guard radius is still passed and remains the floor (#1016).
                              [_x, "setActiveCommand", ["ALIVE_fnc_garrison","spawn",[_guardRadius,"true",_center,"",_guardProbabilityCount, _guardPatrolPercentage, _garrisonPatrolBehaviour, _garrisonPatrolSpeed, _preferredGarrisonPositions, true, _size]]] call ALIVE_fnc_profileEntity;
                            };
                        } forEach _guards;
                        _countProfiles = _countProfiles + count _guards;
                     };
                    };
                };


                if(_totalCount < _groupCount) then {

                    private _fnc_placeGroupCP = {
                        params ["_group", "_isVehicle", "_isInfantry", ["_isAir", false]];
                        private ["_profiles","_command","_radius","_position","_garrisonPos"];

                        // Reserve dispatch
                        private _vehicleReserveClass = "";
                        // A group with a static weapon or an artillery piece anywhere in it is always placed active:
                        // parked empty, a gun is one nobody fires, and a woken reserve only brings back its first
                        // vehicle. It takes no share of Readiness and stays out of the reserve threshold's count
                        // below. Active groups still use the helper to find their parking.
                        private _gunForcedActive = _isVehicle && {[_group, _faction] call _fnc_groupHasGun};
                        if (_isVehicle && {!_gunForcedActive} && {_vehicleActivePlacedCount >= round ((_vehicleSeen + 1) * _readiness)}) then {
                            _vehicleReserveClass = [_group, _faction] call _fnc_getGroupVehicleClass;
                        };
                        private _isVehicleReserve = _vehicleReserveClass != "";
                        private _isInfantryReserve = _isInfantry && {_infantryActivePlacedCount >= round ((_infantrySeen + 1) * _readiness)};
                        private _isReserve = _isVehicleReserve || _isInfantryReserve;
                        if (_isVehicle && {!_gunForcedActive}) then { _vehicleSeen = _vehicleSeen + 1 };
                        if (_isInfantry) then { _infantrySeen = _infantrySeen + 1 };

                        if (_isReserve) then {
                            private _reservePool = [_cluster, "reservePool"] call ALiVE_fnc_hashGet;
                            if (_isVehicleReserve) then {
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
                                if ((!isNil "ALiVE_civ_placement_debug" && {ALiVE_civ_placement_debug})
                                    && {!isNil "ALiVE_vehicleSpawn_debug" && {ALiVE_vehicleSpawn_debug}}) then {
                                };

                                private _emptyProfiles = [_vehicleReserveClass, _sideCP, _faction, _vehiclePos, _vehicleDir, false, _faction] call ALIVE_fnc_createProfilesUnCrewedVehicle;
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
                                private _vehicleProfileID = [_profileVehicle, "profileID"] call ALiVE_fnc_hashGet;
                                private _entityProfileID = [_profileEntity, "profileID"] call ALiVE_fnc_hashGet;
                                _reservePool pushBack ["VEHICLE", _group, _vehicleProfileID, _entityProfileID, _faction, _onEachSpawn, _onEachSpawnOnce];
                                _countProfiles = _countProfiles + 2;
                            } else {
                                _reservePool pushBack ["INFANTRY", _group, _faction, _onEachSpawn, _onEachSpawnOnce];
                            };
                            [_cluster, "reservePool", _reservePool] call ALiVE_fnc_hashSet;
                            _totalCount = _totalCount + 1;
                        } else {
                            // Active placement. Vehicles always patrol (ambientMovement);
                            // only infantry participates in the garrison budget.
                            private _activeDir = random 360;
                            private _activeVehClass = "";
                            if (_isVehicle) then {
                                _command = "ALIVE_fnc_ambientMovement";
                                _radius = [_guardRadius,"SAFE",[0,0,0]];
                                _activeVehClass = [_group, _faction] call _fnc_getGroupVehicleClass;
                                if (_activeVehClass != "") then {
                                    private _parking = [_activeVehClass, _center, _size] call _fnc_findVehicleParkingPos;
                                    _position = _parking select 0;
                                    _activeDir = _parking select 1;
                                };
                            } else {
                                if (_isInfantry && {_infantryActivePlacedCount < _garrisonCount}) then {
                                    _command = "ALIVE_fnc_garrison";
                                    _garrisonPos = [_center, 50] call CBA_fnc_RandPos;
                                    _radius = [_guardRadius,"true",_center,"",_guardProbabilityCount, _guardPatrolPercentage, _garrisonPatrolBehaviour, _garrisonPatrolSpeed, _preferredGarrisonPositions, true, _size];
                                } else {
                                    _command = "ALIVE_fnc_ambientMovement";
                                    _radius = [_guardRadius,"SAFE",[0,0,0]];
                                };
                            };

                            if (isnil "_position") then {
                                if (isnil "_garrisonPos") then {
                                    // Within the objective: from halfway out to its edge. Up to 500 m past half its size put a
                                    // 200 m objective's patrols 600 m away.
                                    _position = (_center getPos [((_size / 2) + (random (_size / 2))), (random 360)]);
                                } else {
                                    _position = [_garrisonPos, 50] call CBA_fnc_RandPos;
                                };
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

                            if !(surfaceIsWater _position) then {
                                _profiles = [_group, _position, _activeDir, true, _faction, false, false, "STEALTH", _onEachSpawn, _onEachSpawnOnce] call ALIVE_fnc_createProfilesFromGroupConfig;

                                if (_isVehicle
                                    && {!isNil "ALiVE_civ_placement_debug" && {ALiVE_civ_placement_debug}}
                                    && {!isNil "ALiVE_vehicleSpawn_debug" && {ALiVE_vehicleSpawn_debug}}) then {
                                };

                                {
                                    if (([_x,"type"] call ALiVE_fnc_HashGet) == "entity") then {
                                        // an artillery group holds its spot, as a battery built from vehicles does: given the patrol
                                        // every vehicle group gets, its guns drove round the camp between fire missions (#1207)
                                        if (!(_group in _artilleryGroupNames) && {(_profiles findIf { ([_x, "type", ""] call ALiVE_fnc_HashGet) == "vehicle" && {[[_x, "vehicleClass", ""] call ALiVE_fnc_HashGet] call ALIVE_fnc_isArtillery} }) < 0}) then { [_x, "setActiveCommand", [_command,"spawn",_radius]] call ALIVE_fnc_profileEntity };
                                        [_x, "homeCluster", _cluster] call ALiVE_fnc_HashSet;
                                        private _profileID = [_x, "profileID"] call ALiVE_fnc_HashGet;
                                        if (!_gunForcedActive && {!_isAir}) then {
                                            private _activeIDs = [_cluster, "activeProfileIDs"] call ALiVE_fnc_HashGet;
                                            _activeIDs pushBack _profileID;
                                            [_cluster, "activeProfileIDs", _activeIDs] call ALiVE_fnc_HashSet;
                                        };
                                    };
                                    if (([_x,"type"] call ALiVE_fnc_HashGet) == "vehicle") then {
                                        [_x, "ALiVE_reserveLocked", _vehicleEmptyLocked] call ALiVE_fnc_HashSet;
                                    };
                                } foreach _profiles;

                                _countProfiles = _countProfiles + count _profiles;
                                _totalCount = _totalCount + 1;
                                _activePlacedCount = _activePlacedCount + 1;
                                if (_isInfantry) then { _infantryActivePlacedCount = _infantryActivePlacedCount + 1 };
                                if (_isVehicle && {!_gunForcedActive}) then { _vehicleActivePlacedCount = _vehicleActivePlacedCount + 1 };

                                // Not for a group with a gun (see _gunForcedActive), nor an air group: it sits parked
                                // where it was placed, so counted here it kept the objective's reserve asleep.
                                if (!_gunForcedActive && {!_isAir}) then {
                                    private _spawned = [_cluster, "reserveActiveAtSpawn"] call ALiVE_fnc_hashGet;
                                    [_cluster, "reserveActiveAtSpawn", _spawned + 1] call ALiVE_fnc_hashSet;
                                };
                            };
                        };
                    };

                    if(_groupPerCluster > 0 || {_bySize}) then {
                        private _groupsHere = (_shareOf select _forEachIndex) min (_groupCount - _totalCount);
                        for "_i" from 0 to _groupsHere -1 do {
                            _group = _groups select _totalCount;
                            private _isVehicle = (_groupKinds select _totalCount) == "vehicle";
                            private _isInfantry = (_groupKinds select _totalCount) == "infantry";
                            private _isAir = (_groupKinds select _totalCount) == "air";
                            [_group, _isVehicle, _isInfantry, _isAir] call _fnc_placeGroupCP;
                        };
                    } else {
                        _group = _groups select _totalCount;
                        private _isVehicle = (_groupKinds select _totalCount) == "vehicle";
                        private _isInfantry = (_groupKinds select _totalCount) == "infantry";
                        private _isAir = (_groupKinds select _totalCount) == "air";
                        [_group, _isVehicle, _isInfantry, _isAir] call _fnc_placeGroupCP;
                    };
                };

                if (!isnil "ALIVE_fnc_createRoadblock" && {random 100 < _roadBlocks} ) then {

                    // [centre, size, attempts, the module that places it], and not when the restored queue holds
                    // the cluster already (compositions saved but profiles not): this module's own entry, or an
                    // unfiled one from an older save, which the roadblock thread then files under it
                    private _rb = [_center, _size, 0, _logic getVariable ["ALiVE_roadblockOwner", ""]];
                    isNil {
                        if ((GVAR(ROADBLOCK_LOCATIONS) findIf { _x isEqualType [] && {count _x > 1} && {((_x select 0) distance2D _center) < 1} && {(_x param [3, ""]) in [_rb select 3, ""]} }) < 0) then {
                            GVAR(ROADBLOCK_LOCATIONS) pushback _rb;
                        };
                    };

                    // Debug-mode preview marker. ROADBLOCK_LOCATIONS holds the
                    // CLUSTER centre - the actual roadblock spawns at a road
                    // point inside the cluster when a player triggers it. Drop
                    // a brown mil_box at the cluster centre at queue time so
                    // mission-makers can see WHERE roadblocks are planned
                    // before walking the map. The actual spawned roadblock
                    // gets its own brown mil_dot marker at the snapped road
                    // position via fnc_createRoadblock.
                    if (_debug) then {
                        // Deterministic marker name lets fnc_createRoadblock
                        // find + delete the queue marker once the actual
                        // roadblock spawns (so the user sees one marker per
                        // roadblock - the spawn marker - not two).
                        private _qName = format ["ALiVE_RB_Q_%1_%2", floor (_center select 0), floor (_center select 1)];
                        [_center, 2, format ["RoadBlock Q (%1m)", _size], "ColorBrown", "placement.cp.roadblock_q", _qName] call ALIVE_fnc_placeDebugMarker;
                    };

                };

            } forEach _clusters;

            if (_debug) then {
                ["CP [%1] - Placed %2 of %3 groups over %4 objectives: %5 active, %6 held in reserve", _faction, _totalCount, _groupCount, _clusterCount, _activePlacedCount, _totalCount - _activePlacedCount] call ALiVE_fnc_dump;
            };

            // Activation watcher PFH (5 s tick) shared with the other
            // placement modules through addons/main/fnc_activateReserve.sqf.
            private _totalReserves = 0;
            { _totalReserves = _totalReserves + count ([_x, "reservePool", []] call ALiVE_fnc_hashGet) } forEach _clusters;
            if (_totalReserves > 0) then {
                [_clusters, _logic] call ALIVE_fnc_reserveWatch;
            };

            ["CP %2 - Total profiles created: %1",_countProfiles, _faction] call ALiVE_fnc_dump;

            // DEBUG -------------------------------------------------------------------------------------
            if(_debug) then {
                ["CP - Placement completed"] call ALiVE_fnc_dump;
                ["----------------------------------------------------------------------------------------"] call ALIVE_fnc_dump;
            };
            // DEBUG -------------------------------------------------------------------------------------

            // #875 - objective scenery objects (AA-style triplet).
            private _debugCP = [_logic, "debug"] call MAINCLASS;
            private _objCountStr_CP = [_logic, "objectiveObjectsCount"] call MAINCLASS;
            private _objCount_CP = if (typeName _objCountStr_CP == "STRING" && {_objCountStr_CP != ""}) then { parseNumber _objCountStr_CP } else { 0 };
            private _objBehaviour_CP = [_logic, "objectiveObjectsBehaviour"] call MAINCLASS;
            private _objChanceStr_CP = [_logic, "objectiveObjectsChance"] call MAINCLASS;
            private _objChance_CP = if (typeName _objChanceStr_CP == "STRING" && {_objChanceStr_CP != ""}) then { (parseNumber _objChanceStr_CP) max 0 min 100 } else { 100 };
            private _countObjectiveObjects_CP = [_logic, position _logic, 250, _objCount_CP, _objBehaviour_CP, _debugCP, _objChance_CP] call ALiVE_fnc_spawnObjectiveObjects;
            if (_debugCP) then {
                ["CP - Objective objects placed: %1 of %2 (behaviour=%3)",
                    _countObjectiveObjects_CP, _objCount_CP, _objBehaviour_CP] call ALiVE_fnc_dump;
            };

            [_faction] call ALiVE_fnc_initFindVehicleTypeCache;

            // Closing mark. If these stages fall well short of the module own reported INIT COMPLETE
            // TIME then the rest of the cost sits somewhere this instrumentation does not reach.

            // set module as started
            _logic setVariable ["startupComplete", true];

        };
    };
};

TRACE_1("CP - output",_result);
_result;
