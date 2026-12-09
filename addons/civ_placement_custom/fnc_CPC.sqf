//#define DEBUG_MODE_FULL
#include "\x\alive\addons\civ_placement_custom\script_component.hpp"
SCRIPT(CPC);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_CPC
Description:
Custom civilian objectives that mirror civ_placement behaviour on a hand-placed
objective instead of indexed civilian clusters.

Author:
Javen
Jman
---------------------------------------------------------------------------- */

#define SUPERCLASS ALIVE_fnc_baseClass
#define MAINCLASS ALIVE_fnc_CPC
#define DEFAULT_FORCE_SIZE "100"
#define DEFAULT_OBJECTIVE_SIZE "200"
#define DEFAULT_WITH_PLACEMENT true
#define DEFAULT_OBJECTIVES []
#define DEFAULT_OBJECTIVES_MARINE []
#define DEFAULT_TYPE "Random"
#define DEFAULT_FACTION QUOTE(BLU_F)
#define DEFAULT_NO_TEXT ""
#define DEFAULT_READINESS_LEVEL "1"
#define DEFAULT_RB "0"
#define DEFAULT_SEAPATROL_CHANCE 0
#define DEFAULT_PRIORITY "50"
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

TRACE_1("CPC - input",_this);

params [
    ["_logic", objNull, [objNull]],
    ["_operation", "", [""]],
    ["_args", objNull, [objNull,[],"",0,true,false]]
];

private _result = true;

switch (_operation) do {
    default {
        _result = [_logic, _operation, _args] call SUPERCLASS;
    };
    case "destroy": {
        [_logic, "debug", false] call MAINCLASS;

        if (isServer) then {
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
            _args = (_args == "true");
            _logic setVariable ["debug", _args];
        };

        ASSERT_TRUE(typeName _args == "BOOL", str _args);
        _result = _args;
    };
    case "state": {
        private _simpleOperations = ["targets", "objectiveSize", "size", "type", "faction", "factions", "priority", "asymmetricInstallationCountOverrides"];

        if (typeName _args != "ARRAY") then {
            private _state = [] call CBA_fnc_hashCreate;
            {
                [_state, _x, _logic getVariable _x] call ALIVE_fnc_hashSet;
            } forEach _simpleOperations;

            if ([_logic, "debug"] call MAINCLASS) then {
                diag_log PFORMAT_2(QUOTE(MAINCLASS), _operation, _state);
            };

            _result = _state;
        } else {
            ASSERT_TRUE([_args] call ALIVE_fnc_isHash, str _args);

            {
                [_logic, _x, [_args, _x] call ALIVE_fnc_hashGet] call MAINCLASS;
            } forEach _simpleOperations;
        };
    };
    case "objectiveSize": {
        _result = [_logic, _operation, _args, DEFAULT_OBJECTIVE_SIZE] call ALIVE_fnc_OOsimpleOperation;
    };
    case "priority": {
        _result = [_logic, _operation, _args, DEFAULT_PRIORITY] call ALIVE_fnc_OOsimpleOperation;
    };
    case "size": {
        _result = [_logic, _operation, _args, DEFAULT_FORCE_SIZE] call ALIVE_fnc_OOsimpleOperation;
    };
    case "type": {
        _result = [_logic, _operation, _args, DEFAULT_TYPE, ["Random","Armored","Mechanized","Motorized","Infantry","Air","Specops"]] call ALIVE_fnc_OOsimpleOperation;

        if (_result == "Random") then {
            _result = selectRandom ["Armored","Mechanized","Motorized","Infantry","Air"];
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

        ASSERT_TRUE(typeName _args == "SCALAR", str _args);
        _result = _args;
    };
    case "customInfantryCount": {
        _result = [_logic, _operation, _args, DEFAULT_NO_TEXT] call ALIVE_fnc_OOsimpleOperation;
    };
    case "customMotorisedCount": {
        _result = [_logic, _operation, _args, DEFAULT_NO_TEXT] call ALIVE_fnc_OOsimpleOperation;
    };
    case "customMechanisedCount": {
        _result = [_logic, _operation, _args, DEFAULT_NO_TEXT] call ALIVE_fnc_OOsimpleOperation;
    };
    case "customArmourCount": {
        _result = [_logic, _operation, _args, DEFAULT_NO_TEXT] call ALIVE_fnc_OOsimpleOperation;
    };
    // #949 - count-based AI artillery at civilian objectives (ported from mil_placement_custom #887)
    case "customArtilleryCount": {
        _result = [_logic,_operation,_args,DEFAULT_NO_TEXT] call ALIVE_fnc_OOsimpleOperation;
    };
    case "customArtilleryFaction": {
        _result = [_logic,_operation,_args,""] call ALIVE_fnc_OOsimpleOperation;
    };
    case "customArtillerySectionSize": {
        _result = [_logic,_operation,_args,"4"] call ALIVE_fnc_OOsimpleOperation;
    };
    // Artillery type: ANY, MORTAR, TOWED or SP
    case "customArtilleryType": {
        _result = [_logic,_operation,_args,"ANY"] call ALIVE_fnc_OOsimpleOperation;
    };
    case "customSpecOpsCount": {
        _result = [_logic, _operation, _args, DEFAULT_NO_TEXT] call ALIVE_fnc_OOsimpleOperation;
    };
    case "asymmetricInstallationCountOverrides": {
        _result = [_logic, _operation, _args, DEFAULT_NO_TEXT] call ALIVE_fnc_OOsimpleOperation;
    };
    case "factions": {
        _result = [_logic, _operation, _args, "[]"] call ALIVE_fnc_OOsimpleOperation;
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

    case "faction": {
        _result = [_logic, _operation, _args, DEFAULT_FACTION, [""] + ([] call ALiVE_fnc_configGetFactions)] call ALIVE_fnc_OOsimpleOperation;

        if !(_args isEqualType "") then {
            private _compiledFaction = [_logic] call ALiVE_fnc_factionCompilerResolveForModule;
            if !(_compiledFaction isEqualTo "") then {
                _result = _compiledFaction;
            };
        };
    };
    case "guardProbability": {
        _result = [_logic, _operation, _args, DEFAULT_AMBIENT_GUARD_AMOUNT] call ALIVE_fnc_OOsimpleOperation;
    };
    case "guardRadius": {
        _result = [_logic, _operation, _args, DEFAULT_AMBIENT_GUARD_RADIUS] call ALIVE_fnc_OOsimpleOperation;
    };
    case "guardPatrolPercentage": {
        _result = [_logic, _operation, _args, DEFAULT_AMBIENT_GUARD_PATROL_PERCENT] call ALIVE_fnc_OOsimpleOperation;
    };
    case "garrisonPatrolBehaviour": {
        _result = [_logic, _operation, _args, "SAFE"] call ALIVE_fnc_OOsimpleOperation;
    };
    case "preferredGarrisonPositions": {
        _result = [_logic,_operation,_args,""] call ALIVE_fnc_OOsimpleOperation;
    };
    case "garrisonPatrolSpeed": {
        _result = [_logic, _operation, _args, "LIMITED"] call ALIVE_fnc_OOsimpleOperation;
    };
    // Readiness and reserves (#1155): a setting left blank or at Default takes the value the synced AI Commander
    // sets for placement areas (ALIVE_fnc_OPCOMPlacementDefault), else the built-in default as before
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
    case "withPlacement": {
        if (isNil "_args" || {isNull _args}) then {
            _args = _logic getVariable ["withPlacement", DEFAULT_WITH_PLACEMENT];
        };

        if (isNil "_args") exitWith {_result = DEFAULT_WITH_PLACEMENT};
        // "units" is Placement Only (#1026): units are placed, but no AI Commander synced to this
        // module is given its objectives. The value turns into true below, so it is marked apart.
        if (_args isEqualTo "units") then {_logic setVariable ["ALiVE_placementOnly", true, true]};
        if (_args isEqualType "") then {_args = (_args in ["true", "units"])};

        _result = [_logic, _operation, _args, DEFAULT_WITH_PLACEMENT] call ALIVE_fnc_OOsimpleOperation;
    };
    case "objectives": {
        _result = [_logic, _operation, _args, DEFAULT_OBJECTIVES] call ALIVE_fnc_OOsimpleOperation;
    };
    case "objectivesMarine": {
        _result = [_logic, _operation, _args, DEFAULT_OBJECTIVES_MARINE] call ALIVE_fnc_OOsimpleOperation;
    };
    case "roadblocks": {
        _result = [_logic, "roadBlocks", _args] call MAINCLASS;
    };
    case "roadBlocks": {
        _result = [_logic, _operation, _args, DEFAULT_RB] call ALIVE_fnc_OOsimpleOperation;
    };
    case "roadblockCompositions": {
        _result = [_logic, _operation, _args, ""] call ALIVE_fnc_OOsimpleOperation;
    };
    // how many groups hold each roadblock, and how many patrol round it (#1184)
    case "roadblockGuardGroups": {
        _result = [_logic, _operation, _args, "1"] call ALIVE_fnc_OOsimpleOperation;
    };
    case "roadblockPatrolGroups": {
        _result = [_logic, _operation, _args, "0"] call ALIVE_fnc_OOsimpleOperation;
    };
    // static weapons set up beside each roadblock, for its guards to man (#1194)
    case "roadblockStaticWeapons": {
        _result = [_logic, _operation, _args, "0"] call ALIVE_fnc_OOsimpleOperation;
    };
    // with the faction short of static weapons, use its side's standard HMG (#1194); off unless set
    case "roadblockStaticFallback": {
        _result = [_logic, _operation, _args, "false"] call ALIVE_fnc_OOsimpleOperation;
    };
    case "init": {
        if (isServer) then {
            _logic setVariable ["super", SUPERCLASS];
            _logic setVariable ["class", MAINCLASS];
            _logic setVariable ["moduleType", "ALIVE_CPC"];
            _logic setVariable ["startupComplete", false];

            TRACE_1("After module init", _logic);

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
                    ["CPC - WARNING: another module of this kind stands on the same spot (%1), so their queued roadblocks can't be told apart after a save. Give each a variable name.", getPosATL _logic] call ALiVE_fnc_dumpR;
                    _roadblockOwner = "";
                };
            };
            _logic setVariable ["ALiVE_roadblockOwner", _roadblockOwner];

            if !( ["ALiVE_sys_profile"] call ALiVE_fnc_isModuleAvailable ) exitWith {
                ["Profile System module not placed! Exiting..."] call ALiVE_fnc_DumpR;
                _logic setVariable ["startupComplete", true];
            };

            waitUntil {!(isNil "ALiVE_ProfileHandler") && {[ALiVE_ProfileSystem, "startupComplete", false] call ALIVE_fnc_hashGet}};
            [_logic, "start"] call MAINCLASS;
        };
    };
    case "start": {
        if (isServer) then {
            private _debug = [_logic, "debug"] call MAINCLASS;
            private _withPlacement = [_logic, "withPlacement"] call MAINCLASS;
            private _objectiveSize = parseNumber ([_logic, "objectiveSize"] call MAINCLASS);
            private _priority = parseNumber ([_logic, "priority"] call MAINCLASS);
            private _placeSeaPatrols = [_logic, "placeSeaPatrols"] call MAINCLASS;
            private _position = position _logic;
            private _objectiveName = format["CUSTOM_CIV_%1", floor((_position select 0) + (_position select 1))];

            if (_debug) then {
                ["----------------------------------------------------------------------------------------"] call ALIVE_fnc_dump;
                ["CPC - Startup"] call ALiVE_fnc_dump;
                [true] call ALIVE_fnc_timer;
            };

            if (isNil "ALIVE_clustersCivCustom") then {
                ALIVE_clustersCivCustom = [] call ALIVE_fnc_hashCreate;
            };

            if (isNil "ALIVE_groupConfig") then {
                [] call ALIVE_fnc_groupGenerateConfigData;
            };

            waitUntil {!isNil "ALiVE_GROUP_CONFIG_DATA_GENERATED"};

            // Modules whose coordinates add up to the same whole number share that key. They're told
            // apart by where they stand, west to east and then south to north, so each gets the same
            // key every session whatever order they start in: the first keeps the key as it always
            // was and the next gets _2, and so on. The counter below still catches anything left over.
            private _keyModules = (allMissionObjects "ALiVE_civ_placement_custom");
            private _keySum = floor ((_position select 0) + (_position select 1));
            private _sameKey = [];
            {
                private _p = position _x;
                if (floor ((_p select 0) + (_p select 1)) == _keySum) then { _sameKey pushBack [_p select 0, _p select 1, _forEachIndex] };
            } forEach _keyModules;
            _sameKey sort true;
            private _keyRank = _sameKey findIf { (_keyModules select (_x select 2)) == _logic };
            if (_keyRank > 0) then { _objectiveName = format ["%1_%2", _objectiveName, _keyRank + 1] };
            private _cluster = [nil, "create"] call ALIVE_fnc_cluster;
            // A key still taken, two modules on the very same spot say, gets the next free number, so
            // the second never overwrites the first. Picked and claimed in one step, so two modules
            // starting together can't both take it.
            isNil {
                if ([ALIVE_clustersCivCustom, _objectiveName] call CBA_fnc_hashHasKey) then {
                    private _baseName = _objectiveName;
                    private _suffix = 2;
                    while {[ALIVE_clustersCivCustom, format ["%1_%2", _baseName, _suffix]] call CBA_fnc_hashHasKey} do { _suffix = _suffix + 1 };
                    _objectiveName = format ["%1_%2", _baseName, _suffix];
                };
                [ALIVE_clustersCivCustom, _objectiveName, _cluster] call ALIVE_fnc_hashSet;
            };
            [_cluster, "nodes", (nearestObjects [_position, ["static"], _objectiveSize])] call ALIVE_fnc_hashSet;
            [_cluster, "clusterID", _objectiveName] call ALIVE_fnc_hashSet;
            [_cluster, "center", _position] call ALIVE_fnc_hashSet;
            [_cluster, "size", _objectiveSize] call ALIVE_fnc_hashSet;
            [_cluster, "type", "CIV"] call ALIVE_fnc_hashSet;
            [_cluster, "priority", _priority] call ALIVE_fnc_hashSet;
            // ColorRed marks user-placed custom civilian objectives
            // distinct from the auto-gen civ palette (HQ=Black,
            // Power=Yellow, Comms=White, Marine=Blue, Rail=Khaki,
            // Fuel=Orange, Construction=Pink, Settlement=Green). The
            // shared cluster-marker renderer in fnc_strategic/fnc_cluster.sqf
            // reads this colour, maps it to the "Custom" sub-type label
            // and prepends it so the map shows "Custom: <id>|CIV|<pri>|<size>".
            [_cluster, "debugColor", "ColorRed"] call ALIVE_fnc_hashSet;
            [_cluster, "debug", _debug] call ALIVE_fnc_cluster;

            [_logic, "objectives", [_cluster]] call MAINCLASS;
            [_logic, "objectivesMarine", if (_placeSeaPatrols > 0) then {[_cluster]} else {[]}] call MAINCLASS;
            [ALIVE_clustersCivCustom, _objectiveName, _cluster] call ALIVE_fnc_hashSet;

            if (_debug) then {
                ["CPC created custom civilian objective %1", _objectiveName] call ALiVE_fnc_dump;
                // Outline circle showing the configured Objective Size
                // radius. Mirrors the mil_ied debug-marker pattern -
                // Ellipse shape with Border brush so the area is
                // visible without obscuring map detail. ColorRed
                // matches the cluster's debugColor for visual
                // continuity with the cluster's anchor marker.
                private _circleName = format ["alive_cpc_objsize_%1", _objectiveName];
                [_circleName, _position, "Ellipse", [_objectiveSize, _objectiveSize], "TEXT:", format ["Objective Size (%1m)", _objectiveSize], "COLOR:", "ColorRed", "BRUSH:", "Border", "GLOBAL"] call CBA_fnc_createMarker;
            };

            if (_withPlacement) then {
                // One roadblock queue serves every module that places them, this one included: after a load
                // it's the saved one, restored by the Data module.
                if (isNil "ALIVE_CIV_PLACEMENT_ROADBLOCK_LOCATIONS") then {
                    ALIVE_CIV_PLACEMENT_ROADBLOCK_LOCATIONS = [];
                };

                private _roadBlocks = parseNumber([_logic, "roadBlocks"] call MAINCLASS);

                if !(ALIVE_loadProfilesPersistent) then {
                    [_logic, "placement"] call MAINCLASS;
                } else {
                    // Nothing is placed on a load, but the roadblock thread still needs the factions that man them.
                    if (_roadBlocks > 0) then { [_logic, "resolveFactions"] call MAINCLASS; };

                    if (_debug) then { ["CPC - Profiles are persistent, no creation of profiles"] call ALiVE_fnc_dump; };
                    ["restore", _logic, MAINCLASS] call ALIVE_fnc_reservePersist;   // the reserves not yet woken (F388)
                    _logic setVariable ["startupComplete", true];
                };

                if (_roadBlocks > 0) then {
                    [_logic] spawn {
                        params ["_logic"];

                        private _roadBlocks = parseNumber([_logic, "roadBlocks"] call MAINCLASS);
                        private _debug = [_logic, "debug"] call MAINCLASS;
                        // Picker pool threaded into each createRoadblock call -
                        // see civ_placement/fnc_CP.sqf for the pattern.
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
                        // The checkpoint is the module's: its guards take the module's On unit spawn
                        // code, and one of its factions once start-up has worked them out.
                        private _roadblockOnSpawn = [_logic, "onEachSpawn"] call MAINCLASS;
                        private _roadblockOnSpawnOnce = [_logic, "onEachSpawnOnce"] call MAINCLASS;
                        private _maxRoadblockSpawnAttempts = 10;
                        private _lastRoadblockDebug = -30;

                        // One queue serves every module that places roadblocks, as in civ_placement/fnc_CP.sqf. Each
                        // entry, [centre, size, attempts, owner], is filed under the module that queued it, and this
                        // thread builds its own and the unfiled ones at its own objectives (from a save made before
                        // entries were filed, or queued by a second module on the same spot, which files none). Every
                        // change to the queue is made in one unscheduled step, so another module's thread can't come
                        // between reading an entry and changing it. An entry being built stays on the queue, so a save
                        // taken meanwhile still holds it, and is listed in ALiVE_roadblocksBuilding so no other thread
                        // builds it too.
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
                            if (isNil "ALIVE_CIV_PLACEMENT_ROADBLOCK_LOCATIONS") then { ALIVE_CIV_PLACEMENT_ROADBLOCK_LOCATIONS = [] };
                            if (isNil "ALiVE_roadblocksBuilding") then { ALiVE_roadblocksBuilding = [] };
                            // an older build marked finished entries -1 until the end of its pass, and a save could catch one
                            ALIVE_CIV_PLACEMENT_ROADBLOCK_LOCATIONS = ALIVE_CIV_PLACEMENT_ROADBLOCK_LOCATIONS select { _x isEqualType [] && {count _x > 1} };
                            if (_myOwner isNotEqualTo "" && {(ALIVE_CIV_PLACEMENT_ROADBLOCK_LOCATIONS findIf { ((_x param [3, ""]) isEqualTo "" || {_x call _fnc_orphan}) && {!(_x call _fnc_building)} }) >= 0}) then {
                                {
                                    _x params ["_objCentre", "_objSize"];
                                    private _unfiled = { ((_x param [3, ""]) isEqualTo "" || {_x call _fnc_orphan}) && {((_x select 0) distance2D _objCentre) < 1} && {!(_x call _fnc_building)} };
                                    if ((ALIVE_CIV_PLACEMENT_ROADBLOCK_LOCATIONS findIf { (_x param [3, ""]) isEqualTo _myOwner && {((_x select 0) distance2D _objCentre) < 1} }) >= 0) then {
                                        ALIVE_CIV_PLACEMENT_ROADBLOCK_LOCATIONS = ALIVE_CIV_PLACEMENT_ROADBLOCK_LOCATIONS select { !(call _unfiled) };
                                    } else {
                                        private _i = ALIVE_CIV_PLACEMENT_ROADBLOCK_LOCATIONS findIf { (call _unfiled) && {abs ((_x select 1) - _objSize) < 1} };
                                        if (_i >= 0) then {
                                            private _e = ALIVE_CIV_PLACEMENT_ROADBLOCK_LOCATIONS select _i;
                                            ALIVE_CIV_PLACEMENT_ROADBLOCK_LOCATIONS set [_i, [_e select 0, _e select 1, _e param [2, 0], _myOwner]];
                                        };
                                    };
                                } forEach _objectives;
                            };
                        };

                        while {true} do {
                            private _mine = ALIVE_CIV_PLACEMENT_ROADBLOCK_LOCATIONS select { _x isEqualType [] && {count _x > 1} && {((_x param [3, ""]) isEqualTo _myOwner && {_myOwner isNotEqualTo ""}) || {(_x param [3, ""]) isEqualTo "" && {private _c = _x select 0; (_objectives findIf { ((_x select 0) distance2D _c) < 1 }) >= 0}}} && {!(_x call _fnc_building)} };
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
                                        if ((ALIVE_CIV_PLACEMENT_ROADBLOCK_LOCATIONS findIf { _x isEqualTo _entry }) >= 0 && {!(_entry call _fnc_building)}) then {
                                            ALiVE_roadblocksBuilding pushBack _entry;
                                            _taken = true;
                                        };
                                    };

                                    if (_taken) then {
                                        _spawnChecks = _spawnChecks + 1;
                                        private _roadblockFactions = _logic getVariable ["ALiVE_CPC_resolvedFactions", []];
                                        private _roadblockFaction = if (count _roadblockFactions > 0) then {selectRandom _roadblockFactions} else {""};
                                        private _roadblockResult = [_position, _size + 150, ceil(_roadBlocks / 30), _debug, _roadblockComps, _roadblockGuardPatrol, _roadblockFaction, _roadblockOnSpawn, _roadblockOnSpawnOnce, true, _roadblockGuardGroups, _roadblockPatrolGroups, _roadblockStaticWeapons, _roadblockStaticFallback] call ALiVE_fnc_createRoadblock;

                                        // off the queue once built or given up on, else back for another try
                                        private _attempts = (_entry param [2, 0]) + 1;
                                        isNil {
                                            private _b = ALiVE_roadblocksBuilding findIf { _x isEqualTo _entry };
                                            if (_b >= 0) then { ALiVE_roadblocksBuilding deleteAt _b };
                                            private _i = ALIVE_CIV_PLACEMENT_ROADBLOCK_LOCATIONS findIf { _x isEqualTo _entry };
                                            if (_i >= 0) then {
                                                if (count _roadblockResult > 0 || {_attempts >= _maxRoadblockSpawnAttempts}) then {
                                                    ALIVE_CIV_PLACEMENT_ROADBLOCK_LOCATIONS deleteAt _i;
                                                } else {
                                                    ALIVE_CIV_PLACEMENT_ROADBLOCK_LOCATIONS set [_i, [_position, _size, _attempts, _entry param [3, ""]]];
                                                };
                                            };
                                        };
                                        // one roadblock at a time, a Smooth Spawn interval per man of a typical roadblock apart, as
                                        // the Virtual AI System spaces its groups: a convoy reaching a ring of checkpoints built them all at once
                                        if (count _roadblockResult > 0) then { sleep ((((missionNamespace getVariable ["ALiVE_smoothSpawn", 0.3]) max 0.05) * 5) min 5) };
                                        if (_debug && {count _roadblockResult == 0} && {_attempts >= _maxRoadblockSpawnAttempts}) then {
                                            ["Roadblock at %1 failed to spawn after %2 attempts; removing from queue", _position, _attempts] call ALiVE_fnc_dump;
                                        };
                                    };
                                };
                            } forEach _mine;

                            if (_debug && {(_spawnChecks > 0) || {time - _lastRoadblockDebug > 30}}) then {
                                ["Roadblock iteration time: %1 secs for %2 entries...", time - _timer, count ALIVE_CIV_PLACEMENT_ROADBLOCK_LOCATIONS] call ALiVE_fnc_dump;
                                _lastRoadblockDebug = time;
                            };

                            sleep 1;
                        };
                    };
                };
            } else {
                if (_debug) then { ["CPC - Objectives Only"] call ALiVE_fnc_dump; };
                _logic setVariable ["startupComplete", true];
            };
        };
    };
    case "resolveFactions": {
        // The factions this module places: a synced Faction Compiler's, else Force Factions, else a legacy field
        // holding something other than the old default, else the synced commanders' (allies only), else the legacy
        // field, else the default. Placement works them out, and so does a persistent load, which places nothing,
        // for the roadblock thread.
        private _fnc_parseFactions = {
            params ["_value"];
            private _parsed = [];
            if (_value isEqualType []) then {
                {
                    if (_x isEqualType "" && {_x != ""} && {_x != "NONE"} && {!(_x in _parsed)}) then {
                        _parsed pushBack _x;
                    };
                } forEach _value;
                _parsed
            } else {
                if !(_value isEqualType "") exitWith { [] };
                if (_value == "") exitWith { [] };
                private _s = _value;
                _s = [_s, " ", ""] call CBA_fnc_replace;
                _s = [_s, "[", ""] call CBA_fnc_replace;
                _s = [_s, "]", ""] call CBA_fnc_replace;
                _s = [_s, """", ""] call CBA_fnc_replace;
                {
                    if (_x != "" && {_x != "NONE"} && {!(_x in _parsed)}) then {
                        _parsed pushBack _x;
                    };
                } forEach ([_s, ","] call CBA_fnc_split);
                _parsed
            };
        };

        private _fnc_getOpcomFactions = {
            params ["_opcom"];
            private _opcomFactions = [_opcom getVariable ["factions", ""]] call _fnc_parseFactions;
            {
                if !(_x in _opcomFactions) then { _opcomFactions pushBack _x };
            } forEach ([_opcom getVariable ["factionsManual", ""]] call _fnc_parseFactions);

            if (count _opcomFactions == 0) then {
                {
                    private _legacyFaction = _opcom getVariable [_x, ""];
                    if (_legacyFaction != "" && {_legacyFaction != "NONE"} && {!(_legacyFaction in _opcomFactions)}) then {
                        _opcomFactions pushBack _legacyFaction;
                    };
                } forEach ["faction1", "faction2", "faction3", "faction4"];
            };
            if (count _opcomFactions == 0) then { _opcomFactions pushBack DEFAULT_FACTION };

            _opcomFactions
        };

        private _factions = [_logic getVariable ["factions", ""]] call _fnc_parseFactions;
        // A Custom Faction Compiler synced to this module places its compiled faction, ahead of
        // Force Factions, as the faction getter does for the other placement modules. This
        // module never called that getter, so a synced compiler did nothing here.
        private _compiledFaction = [_logic] call ALiVE_fnc_factionCompilerResolveForModule;
        if (_compiledFaction != "") then {
            _factions = [_compiledFaction];
            ["%1 - a synced Custom Faction Compiler sets this module's force to %2", "CPC", _compiledFaction] call ALiVE_fnc_dump;
        };
        // Read the raw hidden legacy value so only a non-default legacy
        // faction blocks OPCOM inheritance.
        private _legacyFactions = [_logic getVariable ["faction", ""]] call _fnc_parseFactions;
        // Old SQMs often carry the former BLU_F default in the now-hidden
        // field; don't let that stale default block commander inheritance.
        private _legacyIsDefault = (count _legacyFactions == 1) && {(_legacyFactions select 0) == DEFAULT_FACTION};

        if ((count _factions == 0) && {count _legacyFactions > 0} && {!_legacyIsDefault}) then {
            _factions = +_legacyFactions;
        };

        if (count _factions == 0) then {
            {
                if ((typeOf _x) isEqualTo "ALiVE_mil_OPCOM") then {
                    {
                        if !(_x in _factions) then { _factions pushBack _x };
                    } forEach ([_x] call _fnc_getOpcomFactions);
                };
            } forEach (synchronizedObjects _logic);
            // Each group is placed on its own faction's side, so commanders of two enemy sides
            // synced to one module put both sides' groups on one objective. A faction is kept
            // only if its side and every kept faction's side are friends both ways, first one
            // first, so allied commanders still give a joint force; the others are left out,
            // and the log says which. (Friendship isn't transitive: a side friendly to two
            // enemies mustn't bring both in.)
            if (count _factions > 1) then {
                private _kept = [_factions select 0];
                {
                    private _side = _x call ALiVE_fnc_factionSide;
                    private _clash = _kept findIf {
                        private _keptSide = _x call ALiVE_fnc_factionSide;
                        (_keptSide getFriend _side) < 0.6 || {(_side getFriend _keptSide) < 0.6}
                    };
                    if (_clash < 0) then { _kept pushBack _x };
                } forEach (_factions select [1, count _factions - 1]);
                private _hostile = _factions - _kept;
                if (count _hostile > 0) then {
                    _factions = _kept;
                    ["%1 - Force Factions is empty and the synced commanders include enemies of each other: placing %2, leaving out %3", "CPC", _kept, _hostile] call ALiVE_fnc_dump;
                };
            };
        };

        if ((count _factions == 0) && {count _legacyFactions > 0}) then {
            _factions = +_legacyFactions;
        };

        if (count _factions == 0) then { _factions = [DEFAULT_FACTION] };

        _logic setVariable ["ALiVE_CPC_resolvedFactions", _factions];
        _result = _factions;
    };
    case "placement": {
        if (isServer) then {
            private _debug = [_logic, "debug"] call MAINCLASS;

            if (_debug) then {
                ["----------------------------------------------------------------------------------------"] call ALIVE_fnc_dump;
                ["CPC - Placement"] call ALiVE_fnc_dump;
                [true] call ALIVE_fnc_timer;
            };

            private _onEachSpawn = [_logic, "onEachSpawn"] call MAINCLASS;
            private _onEachSpawnOnce = [_logic, "onEachSpawnOnce"] call MAINCLASS;

            private _clusters = [_logic, "objectives"] call MAINCLASS;
            private _guardProbability = parseNumber ([_logic, "guardProbability"] call MAINCLASS);

            // A count box holding something that isn't a number counts as 0: say so, rather than place
            // nothing without a word.
            {
                _x params ["_box", "_text"];
                if (_text isEqualType "" && {((toArray _text) findIf {!(_x in [32, 45, 46] || {_x >= 48 && {_x <= 57}})}) > -1}) then {
                    ["CPC - the %1 count box holds ""%2"", which isn't a number, so it counts as 0", _box, _text] call ALiVE_fnc_dump;
                };
            } forEach [["infantry", [_logic, "customInfantryCount"] call MAINCLASS], ["motorised", [_logic, "customMotorisedCount"] call MAINCLASS], ["mechanised", [_logic, "customMechanisedCount"] call MAINCLASS], ["armour", [_logic, "customArmourCount"] call MAINCLASS], ["spec ops", [_logic, "customSpecOpsCount"] call MAINCLASS], ["artillery", [_logic, "customArtilleryCount"] call MAINCLASS]];
            private _customInfantryCount = [_logic, "customInfantryCount"] call MAINCLASS;
            if (_customInfantryCount == "") then {_customInfantryCount = 666} else {_customInfantryCount = parseNumber _customInfantryCount;};

            private _customMotorisedCount = [_logic, "customMotorisedCount"] call MAINCLASS;
            if (_customMotorisedCount == "") then {_customMotorisedCount = 666} else {_customMotorisedCount = parseNumber _customMotorisedCount;};

            private _customMechanisedCount = [_logic, "customMechanisedCount"] call MAINCLASS;
            if (_customMechanisedCount == "") then {_customMechanisedCount = 666} else {_customMechanisedCount = parseNumber _customMechanisedCount;};

            private _customArmourCount = [_logic, "customArmourCount"] call MAINCLASS;
            if (_customArmourCount == "") then {_customArmourCount = 666} else {_customArmourCount = parseNumber _customArmourCount;};

            private _customSpecOpsCount = [_logic, "customSpecOpsCount"] call MAINCLASS;
            if (_customSpecOpsCount == "") then {_customSpecOpsCount = 666} else {_customSpecOpsCount = parseNumber _customSpecOpsCount;};

            // #949 - count-based artillery at civilian objectives (ported from mil_placement_custom #887)
            private _countArtillery = [_logic, "customArtilleryCount"] call MAINCLASS;
            _countArtillery = parseNumber _countArtillery;

            private _type = [_logic, "type"] call MAINCLASS;
            private _factions = [_logic, "resolveFactions"] call MAINCLASS;

            private _faction = _factions select 0;
            private _size = parseNumber ([_logic, "size"] call MAINCLASS);
            private _roadBlocks = parseNumber ([_logic, "roadBlocks"] call MAINCLASS);

            private _factionConfig = _faction call ALiVE_fnc_configGetFactionClass;
            private _factionSideNumber = _faction call ALiVE_fnc_placementSideNumber;
            private _side = _factionSideNumber call ALIVE_fnc_sideNumberToText;
            private _countProfiles = 0;

            if (_debug) then {
                ["CPC [%1] - Force Size: %2 Type: %3 SideNum: %4 Side: %5 Factions: %6", _faction, _size, _type, _factionSideNumber, _side, _factions] call ALiVE_fnc_dump;
            };

            call ALiVE_fnc_staticDataHandler;

            private _countArmored = 0;
            private _countMechanized = 0;
            private _countMotorized = 0;
            private _countInfantry = 0;
            private _countAir = 0;
            private _countSpecOps = 0;

            switch (_type) do {
                case "Armored": {
                    _countArmored = round((_size / 20) * 0.5);
                    _countMechanized = floor((_size / 12) * random 0.2);
                    _countMotorized = floor((_size / 12) * random 0.2);
                    _countInfantry = round((_size / 10) * 0.5);
                    _countAir = floor((_size / 30) * random 0.1);
                    _countSpecOps = round((_size / 25) * 0.5);
                };
                case "Mechanized": {
                    _countMechanized = round((_size / 12) * 0.5);
                    _countArmored = floor((_size / 20) * random 0.2);
                    _countMotorized = floor((_size / 12) * random 0.2);
                    _countInfantry = round((_size / 10) * 0.5);
                    _countAir = floor((_size / 30) * random 0.1);
                    _countSpecOps = round((_size / 25) * 0.5);
                };
                case "Motorized": {
                    _countMotorized = round((_size / 12) * 0.5);
                    _countMechanized = floor((_size / 12) * random 0.2);
                    _countArmored = floor((_size / 20) * random 0.2);
                    _countInfantry = round((_size / 10) * 0.5);
                    _countAir = floor((_size / 30) * random 0.1);
                    _countSpecOps = round((_size / 25) * 0.5);
                };
                case "Infantry": {
                    _countInfantry = round((_size / 10) * 0.8);
                    _countMotorized = floor((_size / 12) * random 0.2);
                    _countMechanized = floor((_size / 12) * random 0.2);
                    _countArmored = floor((_size / 20) * random 0.2);
                    _countAir = floor((_size / 30) * random 0.1);
                    _countSpecOps = round((_size / 25) * 0.5);
                };
                case "Air": {
                    _countAir = round((_size / 30) * 0.5);
                    _countInfantry = round((_size / 10) * 0.5);
                    _countMotorized = floor((_size / 12) * random 0.2);
                    _countMechanized = floor((_size / 12) * random 0.2);
                    _countArmored = floor((_size / 20) * random 0.2);
                    _countSpecOps = round((_size / 25) * 0.5);
                };
                case "Specops": {
                    // Aircraft at the small random share the other ground weightings give them; this
                    // was the Air weighting's share, copied from the Air weighting's case.
                    _countAir = floor((_size / 30) * random(0.1));
                    _countInfantry = round((_size / 10) * 0.5);
                    _countMotorized = floor((_size / 12) * random 0.2);
                    _countMechanized = floor((_size / 12) * random 0.2);
                    _countArmored = floor((_size / 20) * random 0.2);
                    _countSpecOps = round((_size / 10) * 0.5);
                };
            };

            if !(_customInfantryCount == 666) then {_countInfantry = _customInfantryCount;};
            if !(_customMotorisedCount == 666) then {_countMotorized = _customMotorisedCount;};
            if !(_customMechanisedCount == 666) then {_countMechanized = _customMechanisedCount;};
            if !(_customArmourCount == 666) then {_countArmored = _customArmourCount;};
            if !(_customSpecOpsCount == 666) then {_countSpecOps = _customSpecOpsCount;};

            private _guardProbabilityCount = [_countInfantry, [_logic, "guardProbability"] call MAINCLASS] call ALIVE_fnc_infantryGuardProbabilityCount;
            // an exact count typed beside the dropdown wins, capped like the dropdown by the infantry there is (19 Oct 2026)
            private _guardCountTyped = format ["%1", _logic getVariable ["guardCount", ""]];
            if (_guardCountTyped != "") then { _guardProbabilityCount = ((round parseNumber _guardCountTyped) min (_countInfantry - 1)) max 0 };
            if (_guardProbabilityCount > 0) then {
                _countInfantry = _countInfantry - _guardProbabilityCount;
            };

            if (_debug) then {
                ["CPC [%1] - Main force creation", _faction] call ALiVE_fnc_dump;
                ["Count Armor: %1", _countArmored] call ALIVE_fnc_dump;
                ["Count Mech: %1", _countMechanized] call ALIVE_fnc_dump;
                ["Count Motor: %1", _countMotorized] call ALIVE_fnc_dump;
                ["Count Air: %1", _countAir] call ALIVE_fnc_dump;
                ["Count Infantry: %1", _countInfantry] call ALIVE_fnc_dump;
                ["Count Garrison Infantry: %1", _guardProbabilityCount] call ALIVE_fnc_dump;
                ["Count Spec Ops: %1", _countSpecOps] call ALIVE_fnc_dump;
            };

            private _fnc_pickGroupForCategory = {
                params ["_category", "_slotIndex"];
                private _entry = ["FALSE", ""];
                private _factionCount = count _factions;
                if (_factionCount == 0) exitWith { _entry };
                private _start = _slotIndex mod _factionCount;
                for "_attempt" from 0 to (_factionCount - 1) do {
                    private _candidateFaction = _factions select ((_start + _attempt) mod _factionCount);
                    private _candidateGroup = [_category, _candidateFaction] call ALIVE_fnc_configGetRandomGroup;
                    if !(_candidateGroup == "FALSE") exitWith {
                        _entry = [_candidateGroup, _candidateFaction];
                    };
                };
                _entry
            };

            private _groups = [];
            for "_i" from 0 to _countArmored - 1 do {
                private _entry = ["Armored", _i] call _fnc_pickGroupForCategory;
                if !((_entry select 0) == "FALSE") then {_groups pushBack _entry;};
            };
            for "_i" from 0 to _countMechanized - 1 do {
                private _entry = ["Mechanized", _i] call _fnc_pickGroupForCategory;
                if !((_entry select 0) == "FALSE") then {_groups pushBack _entry;};
            };

            if (_countMotorized > 0) then {
                private _motorizedGroups = [];
                for "_i" from 0 to _countMotorized - 1 do {
                    private _entry = ["Motorized", _i] call _fnc_pickGroupForCategory;
                    if ((_entry select 0) == "FALSE") then {
                        _entry = ["Motorized_MTP", _i] call _fnc_pickGroupForCategory;
                    };
                    if !((_entry select 0) == "FALSE") then {_motorizedGroups pushBack _entry;};
                };
                _groups append _motorizedGroups;
            };

            // ---- AI Artillery (#949, ported from mil_placement_custom #887) ------
            // Multi-faction, count-based batteries. Group-pull entries [group,
            // faction] are pushed into _groups BEFORE the _infantryGroupStart
            // snapshot below so SP-gun LandVehicle classes classify as vehicles
            // (CPC uses index-based classification like CP, NOT CMP's per-array
            // model). Vehicle-composed fallback batteries anchor on cluster
            // centres (CPC is cluster-based, unlike CMP's single module position).
            private _artilleryWarned = false;
            private _artilleryFallback = 0;
            private _artilleryDonor = trim ([_logic, "customArtilleryFaction"] call MAINCLASS);
            if (_artilleryDonor != "") then {
                private _donorConfig = _artilleryDonor call ALiVE_fnc_configGetFactionClass;
                if (!isClass _donorConfig) then {
                    ["CPC - Artillery faction %1 not found in CfgFactionClasses - artillery reverts to the composition factions",_artilleryDonor] call ALiVE_fnc_dump;
                    _artilleryDonor = "";
                } else {
                    if ((_artilleryDonor call ALiVE_fnc_placementSideNumber) != _factionSideNumber) then {
                        ["CPC - Artillery faction %1 does not fight for side %2 - artillery reverts to the composition factions",_artilleryDonor,_side] call ALiVE_fnc_dump;
                        _artilleryDonor = "";
                    };
                };
            };
            private _artyPullFactions = if (_artilleryDonor != "") then {[_artilleryDonor]} else {_factions};
            private _smallMapForRockets = worldSize < 10240;
            // Artillery type (A. Ares on Discord, 26 Oct): ANY keeps today's path; MORTAR, TOWED and SP pick groups and
            // vehicles of that kind. Groups: up to two dozen draws per pull faction, keeping [group, faction] pairs whose guns
            // are of that kind (a sample, not the whole list; a miss means the battery is built from vehicles)
            private _artilleryType = toUpper (trim ([_logic, "customArtilleryType"] call MAINCLASS));
            if !(_artilleryType in ["ANY","MORTAR","TOWED","SP"]) then { _artilleryType = "ANY" };
            private _typedGroups = [];
            if (_artilleryType != "ANY" && {_countArtillery > 0}) then {
                {
                    private _f = _x;
                    for "_i" from 1 to 24 do {
                        private _g = ["Artillery",_f] call ALIVE_fnc_configGetRandomGroup;
                        // an empty draw means the faction has none, and every further draw would warn again
                        if (_g == "FALSE") exitWith {};
                        if (_g != "FALSE" && {(_typedGroups findIf { (_x select 0) == _g && {(_x select 1) == _f} }) < 0}
                            && {([_f, _g] call ALIVE_fnc_groupArtilleryType) == _artilleryType}) then { _typedGroups pushBack [_g,_f] };
                    };
                } forEach _artyPullFactions;
                private _anyVehicle = (_artyPullFactions findIf { (([_x call ALIVE_fnc_configGetFactionArtilleryVehicles, _artilleryType, _smallMapForRockets] call ALIVE_fnc_selectArtilleryClasses) select 1) == "" }) > -1;
                if (count _typedGroups == 0 && {!_anyVehicle}) then {
                    ["CPC [%1] - Place Artillery: no faction has %2 artillery groups or vehicles, placing what it has",_artyPullFactions,_artilleryType] call ALiVE_fnc_dump;
                    _artilleryType = "ANY";
                };
            };
            // #949 - observable count for the self-test
            if (_countArtillery > 0 && _debug) then {
                ["CPC [%1] - Count Artillery: %2",_artyPullFactions,_countArtillery] call ALiVE_fnc_dump;
            };

            for "_i" from 0 to _countArtillery -1 do {
                private _entry = ["FALSE",""];
                if (_artilleryType != "ANY") then {
                    if (count _typedGroups > 0) then { _entry = selectRandom _typedGroups };
                } else {
                    if (_artilleryDonor != "") then {
                        private _donorGroup = ["Artillery",_artilleryDonor] call ALIVE_fnc_configGetRandomGroup;
                        if (_donorGroup != "FALSE") then { _entry = [_donorGroup,_artilleryDonor] };
                    } else {
                        _entry = ["Artillery",_i] call _fnc_pickGroupForCategory;
                    };
                };
                if!((_entry select 0) == "FALSE") then {
                    if (_smallMapForRockets && {[_entry select 1, _entry select 0] call ALIVE_fnc_groupIsRocketArtillery}) then {
                        _artilleryFallback = _artilleryFallback + 1;
                        if (!_artilleryWarned) then {
                            _artilleryWarned = true;
                            ["CPC - %1 is rocket artillery, out-ranged by this terrain (worldSize %2) - composing a howitzer battery instead",_entry select 0,worldSize] call ALiVE_fnc_dump;
                        };
                    } else {
                        _groups pushback _entry;
                    };
                } else {
                    _artilleryFallback = _artilleryFallback + 1;
                    if (!_artilleryWarned) then {
                        _artilleryWarned = true;
                        ["CPC [%1] - no faction has %2Artillery groups - composing batteries from their artillery vehicles instead",_artyPullFactions,if (_artilleryType == "ANY") then {""} else {_artilleryType + " "}] call ALiVE_fnc_dump;
                    };
                };
            };

            // Fallback: a faction has artillery VEHICLES but no artillery GROUPS.
            // Compose each battery gun-by-gun. Self-propelled guns take priority;
            // the first faction fielding them wins. Anchored on cluster centres.
            if (_artilleryFallback > 0 && {!isNil "_clusters"} && {count _clusters > 0}) then {
                // the raw cached list; selectArtilleryClasses applies the type, the small-map rocket rule and,
                // for Any, self-propelled first
                private _fnc_factionGuns = { _this call ALIVE_fnc_configGetFactionArtilleryVehicles };
                private _artyClasses = [];
                private _artyFaction = "";
                private _artyPickNote = "";
                // the first faction with the chosen kind (for Any, with self-propelled guns); then anyone with anything
                {
                    ([_x call _fnc_factionGuns, _artilleryType, _smallMapForRockets] call ALIVE_fnc_selectArtilleryClasses) params ["_picked","_note"];
                    if (count _picked > 0 && {_note == ""} && {_artilleryType != "ANY" || {(_picked findIf { !(_x isKindOf "StaticWeapon") }) > -1}}) exitWith { _artyClasses = _picked; _artyFaction = _x; };
                } forEach _artyPullFactions;
                if (count _artyClasses == 0) then {
                    {
                        ([_x call _fnc_factionGuns, _artilleryType, _smallMapForRockets] call ALIVE_fnc_selectArtilleryClasses) params ["_picked","_note"];
                        if (count _picked > 0) exitWith { _artyClasses = _picked; _artyFaction = _x; _artyPickNote = _note; };
                    } forEach _artyPullFactions;
                };
                if (_artyPickNote != "") then { ["CPC [%1] - Place Artillery: %2 (%3), composing from what it has",_artyPullFactions,_artyPickNote,_artyFaction] call ALiVE_fnc_dump };
                if (_countArtillery > 0 && _debug) then { ["CPC [%1] - Place Artillery: type %2, candidates from %3: %4",_artyPullFactions,_artilleryType,_artyFaction,_artyClasses] call ALiVE_fnc_dump };
                if (count _artyClasses == 0) then {
                    ["CPC [%1] - no faction has artillery groups OR artillery vehicles - nothing to place",_artyPullFactions] call ALiVE_fnc_dump;
                } else {
                    private _artySideNum = (_artyFaction call ALiVE_fnc_placementSideNumber);
                    private _artySide = _artySideNum call ALIVE_fnc_sideNumberToText;
                    private _usedArtyPositions = [];
                    private _sectionSize = parseNumber ([_logic,"customArtillerySectionSize"] call MAINCLASS);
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
                                [_artyClass, _artySide, _artyFaction, "PRIVATE", _safePos, _safeDir, false, _artyFaction] call ALIVE_fnc_createProfilesCrewedVehicle;
                                _countProfiles = _countProfiles + 2;
                                _gunsPlaced = _gunsPlaced + 1;
                            };
                        };
                        if (_gunsPlaced > 0 && _debug) then {
                            ["CPC - Artillery battery composed from vehicles: %1 x %2 at grid %3", _gunsPlaced, _artyClass, mapGridPosition _cPos] call ALiVE_fnc_dump;
                        };
                    };
                };
            };

            // Track infantry boundary for the reserve-pool dispatcher.
            private _groupsBeforeInfantry = +_groups;
            private _infantryGroupStart = count _groups;

            private _infantryGroups = [];
            for "_i" from 0 to _countInfantry - 1 do {
                private _entry = ["Infantry", _i] call _fnc_pickGroupForCategory;
                if !((_entry select 0) == "FALSE") then {_infantryGroups pushBack _entry;};
            };
            _groups append _infantryGroups;
            private _infantryGroupEnd = count _groups;

            private _airGroups = [];
            for "_i" from 0 to _countAir - 1 do {
                private _entry = ["Air", _i] call _fnc_pickGroupForCategory;
                if !((_entry select 0) == "FALSE") then {_airGroups pushBack _entry;};
            };
            _groups append _airGroups;
            for "_i" from 0 to _countSpecOps - 1 do {
                private _entry = ["SpecOps", _i] call _fnc_pickGroupForCategory;
                if !((_entry select 0) == "FALSE") then {_groups pushBack _entry;};
            };

            _groups = _groups select {!((_x select 0) in ALiVE_PLACEMENT_GROUPBLACKLIST)};
            _infantryGroups = _infantryGroups select {!((_x select 0) in ALiVE_PLACEMENT_GROUPBLACKLIST)};
            // Recompute boundary post-blacklist.
            if (count _infantryGroups > 0) then {
                _infantryGroupStart = _groups find (_infantryGroups select 0);
                if (_infantryGroupStart < 0) then { _infantryGroupStart = 0 };
                _infantryGroupEnd = _infantryGroupStart + (count _infantryGroups);
            } else {
                // No infantry: the groups ahead of where it would have started are still the
                // vehicle groups, so Readiness applies to them. A boundary of 0 classed none
                // of them as a vehicle, and every one was placed active.
                _infantryGroupStart = count (_groupsBeforeInfantry select {!((_x select 0) in ALiVE_PLACEMENT_GROUPBLACKLIST)});
                _infantryGroupEnd = _infantryGroupStart;
            };
            // Air groups come straight after the infantry. They sit parked with no orders, so the
            // reserve threshold leaves them out of the objective's active force.
            private _airGroupEnd = _infantryGroupEnd + count (_airGroups select {!((_x select 0) in ALiVE_PLACEMENT_GROUPBLACKLIST)});

            if (_debug) then {
                ["CPC [%1] - Groups %2", _faction, _groups] call ALiVE_fnc_dump;
            };

            private _groupCount = count _groups;
            private _clusterCount = count _clusters;
            private _groupPerCluster = if (_clusterCount > 0) then {floor(_groupCount / _clusterCount)} else {0};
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
                for "_c" from 0 to _clusterCount - 1 do {
                    for "_i" from _c to _groupCount - 1 step _clusterCount do { _dealt pushBack _i };
                };
                _groups = _dealt apply { _groups select _x };
                _groupKinds = _dealt apply { _groupKinds select _x };
            };
            private _totalCount = 0;

            // Reserve-pool placement model. Mirrors mil_placement.
            private _readiness = parseNumber ([_logic, "readinessLevel"] call MAINCLASS);
            private _activePatrolPercent = parseNumber ([_logic, "activePatrolPercent"] call MAINCLASS);
            private _vehicleEmptyLocked = (parseNumber ([_logic, "reserveEmptyVehicleLocked"] call MAINCLASS)) > 0;

            private _vehicleGroupCount = _infantryGroupStart;
            private _vehicleActiveCount = round (_vehicleGroupCount * _readiness);
            private _infantryGroupCount = _infantryGroupEnd - _infantryGroupStart;
            private _infantryActiveCount = round (_infantryGroupCount * _readiness);
            private _garrisonCount = round (_infantryActiveCount * (1 - _activePatrolPercent));
            private _activePlacedCount = 0;
            private _infantryActivePlacedCount = 0;
            private _vehicleActivePlacedCount = 0;

            // Helpers (extract vehicle class + cluster-aware parking lookup).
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
            _vehicleActiveCount = round ((_vehicleGroupCount - ({[_x select 0, _x select 1] call _fnc_groupHasGun} count (_groups select [0, _vehicleGroupCount]))) * _readiness);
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

            if (isNil "ALIVE_CIV_PLACEMENT_ROADBLOCK_LOCATIONS") then {
                ALIVE_CIV_PLACEMENT_ROADBLOCK_LOCATIONS = [];
            };

            private _countSeaPatrols = 0;
            private _placeSeaPatrols = [_logic, "placeSeaPatrols"] call MAINCLASS;
            if (_placeSeaPatrols > 0) then {
                private _marineClusters = [_logic, "objectivesMarine"] call MAINCLASS;

                // Sea Patrol Faction (#957): most factions have no boats, so the patrols can come
                // from another faction on the same side as these.
                private _borrowed = [_logic getVariable ["seaPatrolFaction", ""]] call CBA_fnc_trim;
                if (_borrowed != "") then {
                    switch (true) do {
                        case !(isClass (configFile >> "CfgFactionClasses" >> _borrowed)): {
                            ["CPC [%1] - Sea Patrol Faction '%2' is not a faction in this game, so these factions' own boats are used", _factions joinString ", ", _borrowed] call ALiVE_fnc_dump;
                            _borrowed = "";
                        };
                        case (_factions isNotEqualTo [] && {(_borrowed call ALiVE_fnc_factionSide) != ((_factions select 0) call ALiVE_fnc_factionSide)}): {
                            ["CPC [%1] - Sea Patrol Faction '%2' is on another side, so these factions' own boats are used", _factions joinString ", ", _borrowed] call ALiVE_fnc_dump;
                            _borrowed = "";
                        };
                        case ((["Naval", _borrowed] call ALIVE_fnc_configGetRandomGroup) == "FALSE"): {
                            ["CPC [%1] - Sea Patrol Faction '%2' has no Naval group, so these factions' own boats are used", _factions joinString ", ", _borrowed] call ALiVE_fnc_dump;
                            _borrowed = "";
                        };
                    };
                };
                {
                    private _seaEntry = if (_borrowed != "") then {
                        [["Naval", _borrowed] call ALIVE_fnc_configGetRandomGroup, _borrowed]
                    } else {
                        ["Naval", _forEachIndex] call _fnc_pickGroupForCategory
                    };
                    _seaEntry params ["_seaPatrolGroup", "_seaPatrolFaction"];
                    // Both ways a patrol that was asked for can't be placed are said every time,
                    // not only with Debug on.
                    if (_seaPatrolGroup == "FALSE") then {
                        ["CPC [%1] - Sea Patrols is on, but none of these factions has a Naval group, so no sea patrol is placed", _factions joinString ", "] call ALiVE_fnc_dump;
                    };
                    if !(_seaPatrolGroup == "FALSE") then {
                        private _center = [_x, "center"] call ALIVE_fnc_hashGet;
                        private _pos = [_center, true] call ALiVE_fnc_getClosestSea;
                        if !(surfaceIsWater _pos) then {
                            ["CPC [%1] - Sea Patrols is on, but there is no sea near the objective at %2, so no sea patrol is placed", _factions joinString ", ", _center] call ALiVE_fnc_dump;
                        };
                        if (surfaceIsWater _pos) then {
                            if ((random 1) < _placeSeaPatrols) then {
                                private _seaPatrol = [_seaPatrolGroup, _pos, random 360, true, _seaPatrolFaction, true, false, "STEALTH", _onEachSpawn, _onEachSpawnOnce] call ALIVE_fnc_createProfilesFromGroupConfig;
                                {
                                    if (([_x, "type"] call ALiVE_fnc_HashGet) == "entity") then {
                                        [_x, "setActiveCommand", ["ALIVE_fnc_SeaPatrol", "spawn", [1000, "AWARE", _center]]] call ALIVE_fnc_profileEntity;
                                        _countSeaPatrols = _countSeaPatrols + 1;
                                    };
                                } forEach _seaPatrol;
                            };
                        };
                    };
                } forEach _marineClusters;

                if (_debug) then {
                    ["CPC [%1] - Created %2 Sea Patrols", _factions, _countSeaPatrols] call ALiVE_fnc_dump;
                };
            };

            {
                private _center = [_x, "center"] call ALIVE_fnc_hashGet;
                private _clusterSize = [_x, "size"] call ALIVE_fnc_hashGet;
                private _guardRadius = parseNumber ([_logic, "guardRadius"] call MAINCLASS);
                private _guardPatrolPercentage = parseNumber ([_logic, "guardPatrolPercentage"] call MAINCLASS);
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
                private _guardDistance = _clusterSize min 700;
                private _cluster = _x;

                // Per-cluster reserve metadata. Mirrors mil_placement.
                [_x, "reservePool", []] call ALiVE_fnc_hashSet;
                [_x, "reserveActiveAtSpawn", 0] call ALiVE_fnc_hashSet;
                [_x, "activeProfileIDs", []] call ALiVE_fnc_hashSet;
                [_x, "lastReserveWake", -999] call ALiVE_fnc_hashSet;
                [_x, "reserveModule", _logic] call ALiVE_fnc_hashSet;
                [_x, "reserveModuleClass", MAINCLASS] call ALiVE_fnc_hashSet;

                if (count _infantryGroups > 0 && {_guardProbabilityCount > 0}) then {
                    for "_i" from 0 to _guardProbabilityCount - 1 do {
                        private _guardEntry = selectRandom _infantryGroups;
                        _guardEntry params ["_guardGroup", "_guardFaction"];
                        // Water-aware random pick - up to 10 retries before
                        // falling back to _center.
                        private _guardPos = _center;
                        for "_try" from 1 to 10 do {
                            private _candidate = [_center, _guardDistance] call CBA_fnc_RandPos;
                            if (!surfaceIsWater _candidate) exitWith { _guardPos = _candidate };
                        };
                        private _guards = [_guardGroup, _guardPos, random 360, true, _guardFaction, false, false, "STEALTH", _onEachSpawn, _onEachSpawnOnce] call ALIVE_fnc_createProfilesFromGroupConfig;
                        {
                            if (([_x, "type"] call ALiVE_fnc_HashGet) == "entity") then {
                                                                // The garrison searches the objective it was sent to hold, from that objective's
                                // centre and sized to it, rather than a guard radius around wherever it was
                                // scattered to within it. A cluster's size is the distance from its centre to its
                                // farthest building, so a group scattered by that and told to look only a guard
                                // radius around its own spot could stand beyond reach of every building the
                                // objective has. The guard radius is still passed and remains the floor (#1016).
                                [_x, "setActiveCommand", ["ALIVE_fnc_garrison", "spawn", [_guardRadius, "true", _center, "", _guardProbabilityCount, _guardPatrolPercentage, _garrisonPatrolBehaviour, _garrisonPatrolSpeed, _preferredGarrisonPositions, true, _clusterSize]]] call ALIVE_fnc_profileEntity;
                            };
                        } forEach _guards;
                        _countProfiles = _countProfiles + count _guards;
                    };
                };

                private _fnc_placeGroupCPC = {
                    params ["_groupEntry", "_isVehicle", "_isInfantry", ["_isAir", false]];
                    _groupEntry params ["_group", "_groupFaction"];
                    private _command = "";
                    private _radius = [];
                    private _position = [];
                    private _garrisonPos = nil;

                    private _vehicleReserveClass = "";
                    // A group with a static weapon or an artillery piece anywhere in it is always placed active:
                    // parked empty, a gun is one nobody fires, and a woken reserve only brings back its first
                    // vehicle. It takes no share of Readiness and stays out of the reserve threshold's count
                    // below. Active groups still use the helper to find their parking.
                    private _gunForcedActive = _isVehicle && {[_group, _groupFaction] call _fnc_groupHasGun};
                    if (_isVehicle && {!_gunForcedActive} && {_vehicleActivePlacedCount >= _vehicleActiveCount}) then {
                        _vehicleReserveClass = [_group, _groupFaction] call _fnc_getGroupVehicleClass;
                    };
                    private _isVehicleReserve = _vehicleReserveClass != "";
                    private _isInfantryReserve = _isInfantry && {_infantryActivePlacedCount >= _infantryActiveCount};
                    private _isReserve = _isVehicleReserve || _isInfantryReserve;

                    if (_isReserve) then {
                        private _reservePool = [_cluster, "reservePool"] call ALiVE_fnc_hashGet;
                        if (_isVehicleReserve) then {
                            private _t0 = diag_tickTime;
                            private _parking = [_vehicleReserveClass, _center, _clusterSize] call _fnc_findVehicleParkingPos;
                            private _vehiclePos = _parking select 0;
                            private _vehicleDir = _parking select 1;
                            if (surfaceIsWater _vehiclePos) then {
                                // The same 20 tries an active group's start spot in the water gets: ten within 100 m of the
                                // objective's centre, then ten out to its edge (700 m at most). Each dry one must be clear where
                                // it stands or beside a road near it, and flat. Only when all 20 fail does it still take a point
                                // 50 m from the centre, unchecked, which on a pier or islet can be the sea too.
                                for "_try" from 1 to 20 do {
                                    private _candidate = _center getPos [([_clusterSize min 100, _clusterSize min 700] select (_try > 10)) * sqrt (random 1), random 360];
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
                            if ((!isNil "ALiVE_civ_placement_custom_debug" && {ALiVE_civ_placement_custom_debug})
                                && {!isNil "ALiVE_vehicleSpawn_debug" && {ALiVE_vehicleSpawn_debug}}) then {
                                ["[ALiVE Reserve DEBUG] CPC-VEHICLE-RESERVE faction=%1 totalCount=%2 group=%3 class=%4 pos=%5 elapsed=%6ms", _groupFaction, _totalCount, _group, _vehicleReserveClass, _vehiclePos, round ((diag_tickTime - _t0) * 1000)] call ALiVE_fnc_dump;
                            };

                            private _groupFactionConfig = _groupFaction call ALiVE_fnc_configGetFactionClass;
                            private _groupFactionSideNumber = _groupFaction call ALiVE_fnc_placementSideNumber;
                            private _groupSide = _groupFactionSideNumber call ALIVE_fnc_sideNumberToText;
                            private _emptyProfiles = [_vehicleReserveClass, _groupSide, _groupFaction, _vehiclePos, _vehicleDir, false, _groupFaction] call ALIVE_fnc_createProfilesUnCrewedVehicle;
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
                            _reservePool pushBack ["VEHICLE", _group, _vehicleProfileID, _entityProfileID, _groupFaction, _onEachSpawn, _onEachSpawnOnce];
                            _countProfiles = _countProfiles + 2;
                        } else {
                            _reservePool pushBack ["INFANTRY", _group, _groupFaction, _onEachSpawn, _onEachSpawnOnce];
                        };
                        [_cluster, "reservePool", _reservePool] call ALiVE_fnc_hashSet;
                        _totalCount = _totalCount + 1;
                    } else {
                        private _activeDir = random 360;
                        private _activeT0 = diag_tickTime;
                        private _activeVehClass = "";
                        if (_isVehicle) then {
                            _command = "ALIVE_fnc_ambientMovement";
                            _radius = [_guardRadius, "SAFE", [0,0,0]];
                            _activeVehClass = [_group, _groupFaction] call _fnc_getGroupVehicleClass;
                            if (_activeVehClass != "") then {
                                private _parking = [_activeVehClass, _center, _clusterSize] call _fnc_findVehicleParkingPos;
                                _position = _parking select 0;
                                _activeDir = _parking select 1;
                            };
                        } else {
                            if (_isInfantry && {_infantryActivePlacedCount < _garrisonCount}) then {
                                _command = "ALIVE_fnc_garrison";
                                _garrisonPos = [_center, 50] call CBA_fnc_RandPos;
                                _radius = [_guardRadius, "true", _center, "", _guardProbabilityCount, _guardPatrolPercentage, _garrisonPatrolBehaviour, _garrisonPatrolSpeed, _preferredGarrisonPositions, true, _clusterSize];
                            } else {
                                _command = "ALIVE_fnc_ambientMovement";
                                _radius = [_guardRadius, "SAFE", [0,0,0]];
                            };
                        };

                        if (count _position == 0) then {
                            if (isNil "_garrisonPos") then {
                                // Within the objective: from halfway out to its edge. Up to 500 m past half its size put a
                                // 200 m objective's patrols 600 m away.
                                _position = _center getPos [((_clusterSize / 2) + (random (_clusterSize / 2))), random 360];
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
                                private _candidate = _center getPos [([_clusterSize min 100, _clusterSize min 700] select (_try > 10)) * sqrt (random 1), random 360];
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
                            private _profiles = [_group, _position, _activeDir, true, _groupFaction, false, false, "STEALTH", _onEachSpawn, _onEachSpawnOnce] call ALIVE_fnc_createProfilesFromGroupConfig;

                            if (_isVehicle
                                && {!isNil "ALiVE_civ_placement_custom_debug" && {ALiVE_civ_placement_custom_debug}}
                                && {!isNil "ALiVE_vehicleSpawn_debug" && {ALiVE_vehicleSpawn_debug}}) then {
                                ["[ALiVE Reserve DEBUG] CPC-VEHICLE-ACTIVE faction=%1 totalCount=%2 group=%3 class=%4 pos=%5 elapsed=%6ms", _groupFaction, _totalCount, _group, _activeVehClass, _position, round ((diag_tickTime - _activeT0) * 1000)] call ALiVE_fnc_dump;
                            };

                            // an artillery group holds its spot for fire missions instead of patrolling (#1207)
                            private _isArtyGroup = (_profiles findIf { ([_x, "type"] call ALiVE_fnc_HashGet) == "vehicle" && {[[_x, "vehicleClass", ""] call ALiVE_fnc_HashGet] call ALIVE_fnc_isArtillery} }) > -1;
                            {
                                if (([_x, "type"] call ALiVE_fnc_HashGet) == "entity") then {
                                    if (!_isArtyGroup) then { [_x, "setActiveCommand", [_command, "spawn", _radius]] call ALIVE_fnc_profileEntity };
                                    [_x, "homeCluster", _cluster] call ALiVE_fnc_HashSet;
                                    private _profileID = [_x, "profileID"] call ALiVE_fnc_HashGet;
                                    if (!_gunForcedActive && {!_isAir}) then {
                                        private _activeIDs = [_cluster, "activeProfileIDs"] call ALiVE_fnc_HashGet;
                                        _activeIDs pushBack _profileID;
                                        [_cluster, "activeProfileIDs", _activeIDs] call ALiVE_fnc_HashSet;
                                    };
                                };
                                if (([_x, "type"] call ALiVE_fnc_HashGet) == "vehicle") then {
                                    [_x, "ALiVE_reserveLocked", _vehicleEmptyLocked] call ALiVE_fnc_HashSet;
                                };
                            } forEach _profiles;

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

                if (_totalCount < _groupCount) then {
                    if (_groupPerCluster > 0) then {
                        for "_i" from 0 to _groupPerCluster - 1 do {
                            private _group = _groups select _totalCount;
                            private _isVehicle = (_groupKinds select _totalCount) == "vehicle";
                            private _isInfantry = (_groupKinds select _totalCount) == "infantry";
                            private _isAir = (_groupKinds select _totalCount) == "air";
                            [_group, _isVehicle, _isInfantry, _isAir] call _fnc_placeGroupCPC;
                        };
                    } else {
                        private _group = _groups select _totalCount;
                        private _isVehicle = (_groupKinds select _totalCount) == "vehicle";
                        private _isInfantry = (_groupKinds select _totalCount) == "infantry";
                        private _isAir = (_groupKinds select _totalCount) == "air";
                        [_group, _isVehicle, _isInfantry, _isAir] call _fnc_placeGroupCPC;
                    };
                };

                if (!isNil "ALIVE_fnc_createRoadblock" && {random 100 < _roadBlocks}) then {
                    // [centre, size, attempts, the module that places it], and not when the restored queue holds
                    // the cluster already (compositions saved but profiles not): this module's own entry, or an
                    // unfiled one from an older save, which the roadblock thread then files under it
                    private _roadblockLocation = [_center, _clusterSize, 0, _logic getVariable ["ALiVE_roadblockOwner", ""]];
                    isNil {
                        if (isNil "ALIVE_CIV_PLACEMENT_ROADBLOCK_LOCATIONS") then {
                            ALIVE_CIV_PLACEMENT_ROADBLOCK_LOCATIONS = [];
                        };
                        if ((ALIVE_CIV_PLACEMENT_ROADBLOCK_LOCATIONS findIf { _x isEqualType [] && {count _x > 1} && {((_x select 0) distance2D _center) < 1} && {(_x param [3, ""]) in [_roadblockLocation select 3, ""]} }) < 0) then {
                            ALIVE_CIV_PLACEMENT_ROADBLOCK_LOCATIONS pushBack _roadblockLocation;
                        };
                    };

                    // Debug-mode preview marker - see comment in
                    // civ_placement/fnc_CP.sqf where the same pattern lands.
                    // Cluster-centre brown mil_box at queue time; the actual
                    // spawned roadblock gets its own brown mil_dot at the
                    // snapped road position via fnc_createRoadblock.
                    if (_debug) then {
                        // Deterministic marker name - see CP's matching call.
                        private _qName = format ["ALiVE_RB_Q_%1_%2", floor (_center select 0), floor (_center select 1)];
                        [_center, 2, format ["RoadBlock Q (%1m)", _clusterSize], "ColorBrown", "placement.cp.roadblock_q", _qName] call ALIVE_fnc_placeDebugMarker;
                    };
                };
            } forEach _clusters;

            // Activation watcher PFH (5 s tick).
            private _totalReserves = 0;
            { _totalReserves = _totalReserves + count ([_x, "reservePool", []] call ALiVE_fnc_hashGet) } forEach _clusters;
            if (_totalReserves > 0) then {
                [_clusters, _logic] call ALIVE_fnc_reserveWatch;
            };

            if (_debug) then {
                ["CPC %2 - Total profiles created: %1", _countProfiles, _factions] call ALiVE_fnc_dump;
                ["CPC - Placement completed"] call ALiVE_fnc_dump;
                [] call ALIVE_fnc_timer;
                ["----------------------------------------------------------------------------------------"] call ALIVE_fnc_dump;
            };

            // #875 - objective scenery objects (AA-style triplet).
            private _objSizeRadius_CPC = if (!isNil "_objectiveSize" && {_objectiveSize > 0}) then { _objectiveSize } else { 150 };
            private _objCountStr_CPC = [_logic, "objectiveObjectsCount"] call MAINCLASS;
            private _objCount_CPC = if (typeName _objCountStr_CPC == "STRING" && {_objCountStr_CPC != ""}) then { parseNumber _objCountStr_CPC } else { 0 };
            private _objBehaviour_CPC = [_logic, "objectiveObjectsBehaviour"] call MAINCLASS;
            private _objChanceStr_CPC = [_logic, "objectiveObjectsChance"] call MAINCLASS;
            private _objChance_CPC = if (typeName _objChanceStr_CPC == "STRING" && {_objChanceStr_CPC != ""}) then { (parseNumber _objChanceStr_CPC) max 0 min 100 } else { 100 };
            private _countObjectiveObjects_CPC = [_logic, _position, _objSizeRadius_CPC, _objCount_CPC, _objBehaviour_CPC, _debug, _objChance_CPC, _faction] call ALiVE_fnc_spawnObjectiveObjects;
            if (_debug) then {
                ["CPC - Objective objects placed: %1 of %2 (radius=%3 behaviour=%4)",
                    _countObjectiveObjects_CPC, _objCount_CPC, _objSizeRadius_CPC, _objBehaviour_CPC] call ALiVE_fnc_dump;
            };

            [_factions] call ALiVE_fnc_initFindVehicleTypeCache;

            _logic setVariable ["startupComplete", true];
        };
    };
};

TRACE_1("CPC - output", _result);
_result;
