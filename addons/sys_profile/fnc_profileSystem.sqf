#include "\x\alive\addons\sys_profile\script_component.hpp"
SCRIPT(profileSystem);

/* ----------------------------------------------------------------------------
Function: MAINCLASS
Description:
Main class for profile system initialisation

Parameters:
Nil or Object - If Nil, return a new instance. If Object, reference an existing instance.
String - The selected function
Array - The selected parameters

Returns:
Any - The new instance or the result of the selected function and parameters

Attributes:
Boolean - debug - Debug enable, disable or refresh

Examples:
(begin example)
// create the
_logic = [nil, "init"] call ALIVE_fnc_profileSystem;
(end)

See Also:

Author:
ARJay
Jman

Peer reviewed:
nil
---------------------------------------------------------------------------- */

#define SUPERCLASS ALIVE_fnc_baseClassHash
#define MAINCLASS ALIVE_fnc_profileSystem

private ["_result"];

TRACE_1("profileSystem - input",_this);

params [
    ["_logic", objNull, [objNull,[]]],
    ["_operation", "", [""]],
    ["_args", objNull, [objNull,[],"",0,true,false]]
];
_result = true;

#define MTEMPLATE "ALiVE_PROFILESYSTEM_%1"

switch(_operation) do {
    case "init": {
        if (isServer) then {
            [_logic, [
                ["super", SUPERCLASS],
                ["class", MAINCLASS],
                ["moduleType", "ALIVE_profileHandler"],
                ["startupComplete", false],

                ["debug", false],
                ["persistent", false],
                ["plotSectors", false],
                ["syncMode", "ADD"],
                ["syncedUnits", []],
                ["spawnRadius", 1000],
                ["spawnTypeJetRadius", 1000],
                ["spawnTypeHeliRadius", 1000],
                ["spawnRadiusUAV", 1000],
                ["proximitySpawning", true],

                // Despawn linger defaults. See "start" case for the global publishing
                ["playerOccupantGrace", 300],
                ["postDeathGrace", 120],
                ["postDeathRadius", 500],
                ["midCombatExtension", 60],
                ["activeLimiter", 30],
                ["zeusSpawn", true],
                ["spawnCycleTime", 1],
                ["despawnCycleTime", 1],
                ["speedModifier", 1],

                ["paused", false],
                ["profilesToSim", []],
                ["profileAttacksToSim", []],
                ["simulatingAttacks", false]
            ]] call ALiVE_fnc_hashSetMany;

            private _profileActivationCoordinator = [nil,"create"] call ALiVE_fnc_profileActivationCoordinator;

            private _playerProximityActivator = [nil,"create", [_logic]] call ALiVE_fnc_profileActivatorPlayerProximity;
            [_profileActivationCoordinator,"registerActivator", _playerProximityActivator] call ALiVE_fnc_profileActivationCoordinator;

            [_logic,"profileActivationCoordinator", _profileActivationCoordinator] call ALiVE_fnc_hashSet;

            // load static data
            call ALiVE_fnc_staticDataHandler;

            // create spacial grid
            private _worldSize = [ALiVE_mapBounds,worldname, worldsize] call ALiVE_fnc_hashGet;
            private _spacialGridProfiles = [nil,"create", [[-3000,-3000], _worldSize + 6000, 1000]] call ALiVE_fnc_profileSpacialGrid;
            [_logic,"spacialGridProfiles", _spacialGridProfiles] call ALiVE_fnc_hashSet;
        };
    };

    case "start": {

        private ["_profileSimulatorFSM","_sectors","_file"];

        if (!isServer) exitwith {};

        ([_logic, [
            "debug","persistent","plotSectors","syncMode","syncedUnits","spawnRadius",
            "spawnTypeJetRadius","spawnTypeHeliRadius","spawnRadiusUAV","activeLimiter",
            "spawnCycleTime","despawnCycleTime","combatRate","combatRange","smoothSpawn","pathfinding",
            "playerOccupantGrace","postDeathGrace","postDeathRadius","midCombatExtension"
        ]] call ALiVE_fnc_hashGetMany) params [
            ["_debug", false],
            ["_persistent", false],
            ["_plotSectors", false],
            ["_syncMode", "ADD"],
            ["_syncedUnits", []],
            "_spawnRadius",
            "_spawnTypeJetRadius",
            "_spawnTypeHeliRadius",
            "_spawnTypeUAVRadius",
            "_activeLimiter",
            "_spawnCycleTime",
            "_despawnCycleTime",
            "_combatRate",
            "_combatRange",
            "_smoothSpawn",
            "_pathfinding",

            "_playerOccupantGrace",
            "_postDeathGrace",
            "_postDeathRadius",
            "_midCombatExtension"
        ];

        ALiVE_smoothSpawn = _smoothSpawn;

        // Publish linger-config as globals so the despawn hot path and the
        // server-side player-killed EH can read them without going through
        // the module hash every tick.
        ALIVE_playerOccupantGrace = _playerOccupantGrace;
        ALIVE_postDeathGrace      = _postDeathGrace;
        ALIVE_postDeathRadius     = _postDeathRadius;
        ALIVE_midCombatExtension  = _midCombatExtension;

        ALIVE_loadProfilesPersistent = _persistent;
        ALIVE_saveProfilesPersistent = _persistent;

        if (_debug) then {
            ["----------------------------------------------------------------------------------------"] call ALIVE_fnc_dump;
            ["ProfileSystem - Startup"] call ALiVE_fnc_dump;
        };

        call ALiVE_fnc_staticDataHandler;

        ALIVE_profileSystemDataLoaded = true;

        if (_pathfinding) then {
            [{
                alive_pathfinder = [nil,"create"] call ALiVE_fnc_pathfinder;
            },[]] call CBA_fnc_directCall;

            // Apply the Eden debug-draw toggles once the pathfinder exists.
            // Both default No; drawn routes are coloured per the requesting
            // profile's side. The admin menu can flip the toggles live.
            private _drawGrid  = [_logic,"pathfindingDrawGrid"]  call ALIVE_fnc_profileSystem;
            private _drawPaths = [_logic,"pathfindingDrawPaths"] call ALIVE_fnc_profileSystem;
            if (_drawPaths) then { [alive_pathfinder,"setDrawPaths", true] call ALiVE_fnc_pathfinder; };
            if (_drawGrid)  then { [alive_pathfinder,"setDrawGrid", true] call ALiVE_fnc_pathfinder; };
            [nil, "init", [_logic,"routeMemory"] call ALIVE_fnc_profileSystem] call ALiVE_fnc_pathfinderRouteMemory;
        };

        // create the profile handler
        ALIVE_profileHandler = [nil,"create"] call ALIVE_fnc_profileHandler;
        [ALIVE_profileHandler,"init"] call ALIVE_fnc_profileHandler;

        // create profile combat handler
        ALIVE_profileCombatHandler = [nil,"create"] call ALIVE_fnc_profileCombatHandler;
        [ALIVE_profileCombatHandler,"init"] call ALIVE_fnc_profileCombatHandler;
        [ALIVE_profileCombatHandler,"debug", _debug] call ALIVE_fnc_profileCombatHandler;
        [ALIVE_profileCombatHandler,"combatRate", _combatRate] call ALIVE_fnc_profileCombatHandler;
        [ALIVE_profileCombatHandler,"combatRange", _combatRange] call ALIVE_fnc_profileCombatHandler;

        // create sector grid
        ALIVE_sectorGrid = [nil,"create"] call ALIVE_fnc_sectorGrid;
        [ALIVE_sectorGrid,"init"] call ALIVE_fnc_sectorGrid;
        [ALIVE_sectorGrid,"createGrid"] call ALIVE_fnc_sectorGrid;

        // create sector plotter
        ALIVE_sectorPlotter = [nil,"create"] call ALIVE_fnc_plotSectors;
        [ALIVE_sectorPlotter,"init"] call ALIVE_fnc_plotSectors;

        // import static map analysis to the grid
        [ALIVE_sectorGrid] call ALIVE_fnc_gridImportStaticMapAnalysis;

        // create live analysis
        ALIVE_liveAnalysis = [nil,"create"] call ALIVE_fnc_liveAnalysis;
        [ALIVE_liveAnalysis,"init"] call ALIVE_fnc_liveAnalysis;
        [ALIVE_liveAnalysis,"debug", false] call ALIVE_fnc_liveAnalysis;

        // create battlefield analysis
        ALIVE_battlefieldAnalysis = [nil,"create"] call ALIVE_fnc_battlefieldAnalysis;
        [ALIVE_battlefieldAnalysis,"init"] call ALIVE_fnc_battlefieldAnalysis;
        [ALIVE_battlefieldAnalysis,"debug", false] call ALIVE_fnc_battlefieldAnalysis;

        // create profiles for all players that dont have profiles
        ["INIT"] call ALIVE_fnc_createProfilesFromPlayers;

        // Synced squads added to the mission after the save was made: kept back here, as loading the save clears every
        // force made before it, and taken over once it has loaded
        private _addedLater = if (_persistent && {_syncMode == "ADD"}) then { [_logic, "editorSquads", _syncedUnits] call MAINCLASS } else { [] };

        // create profiles for all map units that dont have profiles
        [_syncMode, _syncedUnits - _addedLater, false] call ALIVE_fnc_createProfilesFromUnits;

        // turn on debug again to see the state of the profile handler, and set debug on all a profiles
        [ALIVE_profileHandler,"debug", _debug] call ALIVE_fnc_profileHandler;

        // create array block stepper
        ALIVE_arrayBlockHandler = [nil,"create"] call ALIVE_fnc_arrayBlockHandler;
        [ALIVE_arrayBlockHandler,"init"] call ALIVE_fnc_arrayBlockHandler;

        // create command router
        ALIVE_commandRouter = [nil,"create"] call ALIVE_fnc_commandRouter;
        [ALIVE_commandRouter,"init"] call ALIVE_fnc_commandRouter;
        [ALIVE_commandRouter,"debug", false] call ALIVE_fnc_commandRouter;

        if (_debug) then {
            ["ProfileSystem - Startup completed"] call ALiVE_fnc_dump;
            ["Sector grid created"] call ALiVE_fnc_dump;
            ["Profile handler created"] call ALiVE_fnc_dump;
            ["Map units converted to profiles"] call ALiVE_fnc_dump;
            ["Simulation controller created"] call ALiVE_fnc_dump;
            ["Spawn controller created"] call ALiVE_fnc_dump;
            ["Active Limit: %1", _activeLimiter] call ALiVE_fnc_dump;
            ["Spawn Radius: %1", _spawnRadius] call ALiVE_fnc_dump;
            ["Spawn in Jet Radius: %1",_spawnTypeJetRadius] call ALiVE_fnc_dump;
            ["Spawn in Heli Radius: %1",_spawnTypeHeliRadius] call ALiVE_fnc_dump;
            ["Spawn in UAV Radius: %1",_spawnTypeUAVRadius] call ALiVE_fnc_dump;
            ["Spawn Cycle Time: %1", _spawnCycleTime] call ALiVE_fnc_dump;
            ["Persistent: %1",_persistent] call ALiVE_fnc_dump;
            ["----------------------------------------------------------------------------------------"] call ALIVE_fnc_dump;
        };

        // start the profile simulator
        private _profileSimPerFrameID = [ALiVE_fnc_profileSimulator, 0, []] call CBA_fnc_addPerFrameHandler;

        // Start the profile activation pipeline.
        ALiVE_SpawnSources = [];
        private _profileActivationCoordinator = [_logic,"profileActivationCoordinator"] call ALiVE_fnc_hashGet;
        private _profileActivationPerFrameID = [ALiVE_fnc_profileActivationTick,0,[_profileActivationCoordinator]] call CBA_fnc_addPerFrameHandler;

        [_logic,"profileSimulatorPerFrameID", _profileSimPerFrameID] call ALiVE_fnc_hashSet;
        [_logic,"profileActivationPerFrameID",_profileActivationPerFrameID] call ALiVE_fnc_hashSet;

        // if persistent load data
        if (ALIVE_loadProfilesPersistent) then {
            call ALIVE_fnc_profilesLoadData;
            if (_addedLater isNotEqualTo []) then {
                [_syncMode, _addedLater, false] call ALIVE_fnc_createProfilesFromUnits;
                ["Virtual AI System - %1 squad(s) and %2 empty vehicle(s) synced to the module after the save was made were added to the saved forces",
                    ALiVE_editorSquadsAdded select 0, ALiVE_editorSquadsAdded select 1] call ALiVE_fnc_dump;
            };
        } else {
            // An AI Commander set to Persistent keeps its objectives in the save, but without this module's own setting its
            // men aren't saved: after a load they all start again from the beginning. Said in the RPT and to the host or an admin
            if (((entities "ALiVE_mil_opcom") findIf { (_x getVariable ["persistent", "false"]) isEqualTo "true" }) > -1) then {
                ["Virtual AI System - Persistent is No here but Yes on a Military AI Commander: its objectives are saved, the forces are not"] call ALiVE_fnc_dump;
                ALiVE_forcesNotSaved = "STR_ALIVE_FORCES_NOT_SAVED";
                publicVariable "ALiVE_forcesNotSaved";
            };
        };

        // global server flag
        ALIVE_profileSystemInit = true;

        // set modules as started
        [_logic,"startupComplete" ,true] call ALIVE_fnc_hashSet;

        [ALIVE_liveAnalysis,"registerAnalysisJob", [90, 0, "gridProfileEntity", "gridProfileEntity", [_plotSectors]]] call ALIVE_fnc_liveAnalysis;
        [ALIVE_liveAnalysis,"registerAnalysisJob", [15, 0, "activeSectors", "activeSectors", [_plotSectors]]] call ALIVE_fnc_liveAnalysis;

        [ALIVE_liveAnalysis,"start"] call ALIVE_fnc_liveAnalysis;

        // Names the module behind any AI of a faction no ALiVE module is set to (#1105).
        [] call ALiVE_fnc_profileWatchStrayFactions;

    };

    case "destroy": {
        [_logic, "debug", false] call MAINCLASS;
        if (isServer) then {

            private _profileSimulatorPerFrameID = [_logic,"profileSimulatorPerFrameID"] call ALiVE_fnc_hashGet;
            private _profileActivationPerFrameID = [_logic,"profileActivationPerFrameID"] call ALiVE_fnc_hashGet;
            private _profileActivationCoordinator = [_logic,"profileActivationCoordinator"] call ALiVE_fnc_hashGet;

            _profileSimulatorPerFrameID call CBA_fnc_removePerFrameHandler;
            _profileActivationPerFrameID call CBA_fnc_removePerFrameHandler;
            [_profileActivationCoordinator,"destroy"] call ALiVE_fnc_profileActivationCoordinator;

            [ALIVE_commandRouter, "pause", true] call ALIVE_fnc_commandRouter;
            [ALIVE_liveAnalysis, "pause", true] call ALIVE_fnc_liveAnalysis;

            [ALIVE_commandRouter,"destroy"] call ALiVE_fnc_CommandRouter;
            [ALIVE_arrayBlockHandler,"destroy"] call ALIVE_fnc_arrayBlockHandler;
            [ALIVE_battlefieldAnalysis,"destroy"] call ALIVE_fnc_battlefieldAnalysis;
            [ALIVE_liveAnalysis,"destroy"] call ALIVE_fnc_liveAnalysis;
            [ALIVE_sectorPlotter,"destroy"] call ALIVE_fnc_plotSectors;
            [ALIVE_sectorGrid,"destroy"] call ALIVE_fnc_sectorGrid;
            [ALIVE_profileHandler,"destroy"] call ALIVE_fnc_profileHandler;
            [ALIVE_profileCombatHandler,"destroy"] call ALIVE_fnc_profileCombatHandler;

            ALIVE_profileSystemInit = nil; PublicVariable "ALIVE_profileSystemInit";

            _module = [_logic,"handler",objNull] call ALiVE_fnc_HashGet;
            _module setVariable ["handler",nil];

            MOD(SYS_PROFILE) = nil; PublicVariable QMOD(SYS_PROFILE);

            [_logic, "destroy"] call SUPERCLASS;
        };
    };

    case "pause": {
        // Asking with no value reports the current state rather than changing it.
        //
        // This used to read and write the "debug" key, copied from the debug handler just
        // below. Pausing therefore switched the module's debug output on, which happens every
        // time a server empties and auto-pauses. The paused state is stored below, so there is
        // nothing to write here.
        //
        // Read with a default, because a hashGet with no default returns nil for a key that
        // has never been set, and the check underneath would then fail on the first call.
        if(typeName _args != "BOOL") then {
                _args = [_logic,"paused",false] call ALIVE_fnc_hashGet;
        };
        ASSERT_TRUE(typeName _args == "BOOL",str _args);

        ["Pausing state of %1 instance set to %2!",QMOD(ADDON),_args] call ALiVE_fnc_dumpR;

        if(_args) then {

            [_logic,"paused", true] call ALiVE_fnc_hashSet;

            [ALIVE_commandRouter, "pause", true] call ALIVE_fnc_commandRouter;
            [ALIVE_liveAnalysis, "pause", true] call ALIVE_fnc_liveAnalysis;

        }else{

            [_logic,"paused", false] call ALiVE_fnc_hashSet;

            [ALIVE_commandRouter, "pause", false] call ALIVE_fnc_commandRouter;
            [ALIVE_liveAnalysis, "pause", false] call ALIVE_fnc_liveAnalysis;

        };

        _result = _args;
    };

    case "debug": {
            if(typeName _args != "BOOL") then {
                    _args = [_logic,"debug"] call ALIVE_fnc_hashGet;
            } else {
                    [_logic,"debug",_args] call ALIVE_fnc_hashSet;
            };
            ASSERT_TRUE(typeName _args == "BOOL",str _args);

            _result = _args;
    };
    case "persistent": {
            if(typeName _args != "BOOL") then {
                    _args = [_logic,"persistent"] call ALIVE_fnc_hashGet;
            } else {
                    [_logic,"persistent",_args] call ALIVE_fnc_hashSet;
            };
            ASSERT_TRUE(typeName _args == "BOOL",str _args);

            _result = _args;
    };
    case "pathfinding": {
            if(typeName _args != "BOOL") then {
                    _args = [_logic,"pathfinding"] call ALIVE_fnc_hashGet;
            } else {
                    [_logic,"pathfinding",_args] call ALIVE_fnc_hashSet;
            };
            ASSERT_TRUE(typeName _args == "BOOL",str _args);

            _result = _args;
    };
    case "pathfindingSize": {
            // Accept either an explicit [sectorSize, subSectorSize] ARRAY (legacy
            // SQM / init.sqf override) or an auto-size STRING token
            // ("auto"/"high"/"med"/"low") resolved from worldSize at grid create.
            if(typeName _args == "ARRAY" || typeName _args == "STRING") then {
                   [_logic,"pathfindingSize",_args] call ALIVE_fnc_hashSet;
            };
            _result = [_logic,"pathfindingSize"] call ALIVE_fnc_hashGet;
    };
    case "pathfindingDrawGrid": {
            if(typeName _args == "BOOL") then {
                   [_logic,"pathfindingDrawGrid",_args] call ALIVE_fnc_hashSet;
            };
            _result = [_logic,"pathfindingDrawGrid",false] call ALIVE_fnc_hashGet;
    };
    case "routeMemory": {
            // Route memory (#1086): "off" / "low" / "high" (STRING).
            if(typeName _args == "STRING") then {
                   [_logic,"routeMemory",_args] call ALIVE_fnc_hashSet;
            };
            _result = [_logic,"routeMemory","off"] call ALIVE_fnc_hashGet;
    };
    case "pathfindingDrawPaths": {
            if(typeName _args == "BOOL") then {
                   [_logic,"pathfindingDrawPaths",_args] call ALIVE_fnc_hashSet;
            };
            _result = [_logic,"pathfindingDrawPaths",false] call ALIVE_fnc_hashGet;
    };
    case "seaTransport": {
            // Sea-transport mode: "auto" / "always" / "never" (STRING). Legacy
            // "true"/"false" are normalised to always/never in profileSystemInit
            // before reaching here.
            if(typeName _args == "STRING") then {
                    [_logic,"seaTransport",_args] call ALIVE_fnc_hashSet;
            };
            _result = [_logic,"seaTransport","auto"] call ALIVE_fnc_hashGet;
    };
    case "plotSectors": {
            if(typeName _args != "BOOL") then {
                    _args = [_logic,"plotSectors"] call ALIVE_fnc_hashGet;
            } else {
                    [_logic,"plotSectors",_args] call ALIVE_fnc_hashSet;
            };
            ASSERT_TRUE(typeName _args == "BOOL",str _args);

            _result = _args;
    };
    case "spawnRadius": {
            if(typeName _args == "SCALAR") then {
                    [_logic,"spawnRadius",_args] call ALIVE_fnc_hashSet;
                    ALIVE_spawnRadius = _args;
            };
            _result = [_logic,"spawnRadius"] call ALIVE_fnc_hashGet;
    };
    case "spawnTypeJet": {
            if(typeName _args != "BOOL") then {
                    _args = [_logic,"spawnTypeJet"] call ALIVE_fnc_hashGet;
            } else {
                    [_logic,"spawnTypeJet",_args] call ALIVE_fnc_hashSet;
            };
            ASSERT_TRUE(typeName _args == "BOOL",str _args);

            _result = _args;
    };
    case "spawnTypeJetRadius": {
            if(typeName _args == "SCALAR") then {
                    [_logic,"spawnTypeJetRadius",_args] call ALIVE_fnc_hashSet;
                    ALIVE_spawnRadiusJet = _args;
            };
            _result = [_logic,"spawnTypeJetRadius"] call ALIVE_fnc_hashGet;
    };
    case "spawnTypeHeli": {
            if(typeName _args != "BOOL") then {
                    _args = [_logic,"spawnTypeHeli"] call ALIVE_fnc_hashGet;
            } else {
                    [_logic,"spawnTypeHeli",_args] call ALIVE_fnc_hashSet;
            };
            ASSERT_TRUE(typeName _args == "BOOL",str _args);

            _result = _args;
    };
    case "spawnTypeHeliRadius": {
            if(typeName _args == "SCALAR") then {
                    [_logic,"spawnTypeHeliRadius",_args] call ALIVE_fnc_hashSet;
                    ALIVE_spawnRadiusHeli = _args;
            };
            _result = [_logic,"spawnTypeHeliRadius"] call ALIVE_fnc_hashGet;
    };
    case "spawnRadiusUAV": {
            if(typeName _args == "SCALAR") then {
                    [_logic,"spawnRadiusUAV",_args] call ALIVE_fnc_hashSet;
                    ALIVE_spawnRadiusUAV = _args;
            };
            _result = [_logic,"spawnRadiusUAV"] call ALIVE_fnc_hashGet;
    };
    case "proximitySpawning": {
        if (
            _args isEqualType false &&
            {_args != ([_logic,"proximitySpawning",true] call ALiVE_fnc_hashGet)}
        ) then {
            private _profileActivationCoordinator = [_logic,"profileActivationCoordinator"] call ALiVE_fnc_hashGet;

            if (_args) then {
                private _playerProximityActivator = [nil,"create",[_logic]] call ALiVE_fnc_profileActivatorPlayerProximity;
                [_profileActivationCoordinator,"registerActivator",_playerProximityActivator] call ALiVE_fnc_profileActivationCoordinator;
            } else {
                [_profileActivationCoordinator,"unregisterActivator","playerProximity"] call ALiVE_fnc_profileActivationCoordinator;
            };

            [_logic,"proximitySpawning", _args] call ALiVE_fnc_hashSet;
        };

        _result = [_logic,"proximitySpawning", true] call ALiVE_fnc_hashGet;
    };
    case "createAirDefenceActivator": {
        private _profileActivationCoordinator = [_logic,"profileActivationCoordinator"] call ALiVE_fnc_hashGet;
        private _airDefenceActivator = [nil,"create",_args] call ALiVE_fnc_profileActivatorAirDefence;
        // read by the air commander's watch (mil_ato): a virtual AA site is only a target for its jets when this spawns it
        ALiVE_airDefenceRadius = _args param [0, 0];
        _result = [_profileActivationCoordinator,"registerActivator", _airDefenceActivator] call ALiVE_fnc_profileActivationCoordinator;
    };
    case "createAirCombatActivator": {
        private _profileActivationCoordinator = [_logic,"profileActivationCoordinator"] call ALiVE_fnc_hashGet;
        private _airCombatActivator = [nil,"create",_args] call ALiVE_fnc_profileActivatorAirCombat;
        _result = [_profileActivationCoordinator,"registerActivator", _airCombatActivator] call ALiVE_fnc_profileActivationCoordinator;
    };
    case "playerOccupantGrace": {
            if(typeName _args == "SCALAR") then {
                    [_logic,"playerOccupantGrace",_args] call ALIVE_fnc_hashSet;
                    ALIVE_playerOccupantGrace = _args;
            };
            _result = [_logic,"playerOccupantGrace"] call ALIVE_fnc_hashGet;
    };
    case "postDeathGrace": {
            if(typeName _args == "SCALAR") then {
                    [_logic,"postDeathGrace",_args] call ALIVE_fnc_hashSet;
                    ALIVE_postDeathGrace = _args;
            };
            _result = [_logic,"postDeathGrace"] call ALIVE_fnc_hashGet;
    };
    case "postDeathRadius": {
            if(typeName _args == "SCALAR") then {
                    [_logic,"postDeathRadius",_args] call ALIVE_fnc_hashSet;
                    ALIVE_postDeathRadius = _args;
            };
            _result = [_logic,"postDeathRadius"] call ALIVE_fnc_hashGet;
    };
    case "midCombatExtension": {
            if(typeName _args == "SCALAR") then {
                    [_logic,"midCombatExtension",_args] call ALIVE_fnc_hashSet;
                    ALIVE_midCombatExtension = _args;
            };
            _result = [_logic,"midCombatExtension"] call ALIVE_fnc_hashGet;
    };
    case "activeLimiter": {
            if(typeName _args == "SCALAR") then {
                    [_logic,"activeLimiter",_args] call ALIVE_fnc_hashSet;
            };
            _result = [_logic,"activeLimiter"] call ALIVE_fnc_hashGet;
    };
    case "zeusSpawn": {
            if(typeName _args == "BOOL") then {
                    [_logic,"zeusSpawn",_args] call ALIVE_fnc_hashSet;
            };
            _result = [_logic,"zeusSpawn"] call ALIVE_fnc_hashGet;
    };
    case "syncMode": {
            if(typeName _args == "STRING") then {
                    [_logic,"syncMode",_args] call ALIVE_fnc_hashSet;
            };
            _result = [_logic,"syncMode"] call ALIVE_fnc_hashGet;
    };
    // Given the objects synced to the module at the start, returns those of a squad (or empty vehicle) the save doesn't
    // know yet. The save keeps a list of the synced squads it has seen: [faction and classes, place] each. One that is on
    // it and not among the saved forces was lost in the campaign, and stays lost. A squad that was moved, or had its men
    // changed where it stands, is still the same one. A save made before there was a list has none: all count as known.
    case "editorSquads": {
        _result = [];
        private _now = []; // [faction and classes, place, its synced objects]
        private _groups = [];
        {
            private _group = group _x;
            if (isNull _group) then {
                if (_x isKindOf "AllVehicles") then { _groups pushBack grpNull; _now pushBack [typeOf _x, (getPosATL _x) select [0, 2], [_x]] };
            } else {
                if (side _group != sideLogic) then {
                    private _at = _groups find _group;
                    if (_at > -1) then {
                        ((_now select _at) select 2) pushBack _x;
                    } else {
                        private _classes = (units _group) apply { typeOf _x };
                        _classes sort true;
                        _groups pushBack _group;
                        _now pushBack [([faction leader _group] + _classes) joinString ",", (getPosATL leader _group) select [0, 2], [_x]];
                    };
                };
            };
        } forEach _args;

        private _known = [];
        private _hasList = false;
        if (!isNil "ALIVE_sys_data" && {!ALIVE_sys_data_DISABLED}) then {
            private _store = ["get", ([""] call ALiVE_fnc_storeKeys) select 0] call ALiVE_fnc_storeFile;
            // without saved forces the mission starts afresh, and so does the list
            if (!isNil "_store" && {[_store] call ALIVE_fnc_isHash} && {"sys_profile" in (_store select 1)}) then {
                private _slot = [_store, "sys_profile_editor", []] call ALIVE_fnc_hashGet;
                if ([_slot] call ALIVE_fnc_isHash) then {
                    _hasList = true;
                    _known = +([_slot, "squads", []] call ALIVE_fnc_hashGet);
                };
            };
        };

        private _new = [];
        if (_hasList) then {
            private _left = +_known;
            _new = _now;
            {
                private _same = _x;
                _new = _new select {
                    private _squad = _x;
                    private _i = _left findIf { [_squad, _x] call _same };
                    if (_i > -1) then { _left deleteAt _i };
                    _i < 0
                };
            } forEach [
                { params ["_a", "_b"]; (_a select 0) == (_b select 0) && {((_a select 1) distance2D (_b select 1)) < 5} },
                { params ["_a", "_b"]; (_a select 0) == (_b select 0) },
                { params ["_a", "_b"]; ((_a select 1) distance2D (_b select 1)) < 5 }
            ];
            { _result append (_x select 2) } forEach _new;
        } else {
            _new = _now;
        };
        // written with the forces (ALIVE_fnc_profileHandler "saveProfileData"), so the two always belong together
        ALiVE_editorSquads = _known + (_new apply { [_x select 0, (_x select 1) apply { round _x }] });
        ALiVE_editorSquadsListed = _hasList;
        private _empty = { isNull group ((_x select 2) select 0) } count _new;
        ALiVE_editorSquadsAdded = [count _new - _empty, _empty];
    };
    case "syncedUnits": {
            if(typeName _args == "ARRAY") then {
                    [_logic,"syncedUnits",_args] call ALIVE_fnc_hashSet;
            };
            _result = [_logic,"syncedUnits"] call ALIVE_fnc_hashGet;
    };
    case "speedModifier": {
            if(typeName _args == "SCALAR") then {
                    [_logic,"speedModifier",_args] call ALIVE_fnc_hashSet;
            };
            _result = [_logic,"speedModifier"] call ALIVE_fnc_hashGet;
    };
    case "combatRate": {
        if (typename _args == "SCALAR") then {
            if (!isnil "ALIVE_profileCombatHandler") then {
                [ALIVE_profileCombatHandler,_operation, _args] call ALIVE_fnc_profileCombatHandler;
            };

            [_logic,_operation, _args] call ALiVE_fnc_hashSet;
        } else {
            _result = [_logic,_operation] call ALiVE_fnc_hashGet;
        };
    };
    case "combatRange": {
        if (typename _args == "SCALAR") then {
            if (!isnil "ALIVE_profileCombatHandler") then {
                [ALIVE_profileCombatHandler,_operation, _args] call ALIVE_fnc_profileCombatHandler;
            };
            [_logic,_operation, _args] call ALiVE_fnc_hashSet;
        } else {
            _result = [_logic,_operation] call ALiVE_fnc_hashGet;
        };
    };
    case "smoothSpawn": {
            if(typeName _args == "SCALAR") then {
                    [_logic,"smoothSpawn",_args] call ALIVE_fnc_hashSet;
            };
            _result = [_logic,"smoothSpawn"] call ALIVE_fnc_hashGet;
    };
    case "rightOverturned": {
            // Right Overturned Vehicles (#1287): "off" / "unseen" / "crew" (STRING).
            if(typeName _args == "STRING") then {
                [_logic,"rightOverturned",_args] call ALIVE_fnc_hashSet;
            };
            _result = [_logic,"rightOverturned","crew"] call ALIVE_fnc_hashGet;
    };
    case "vehicleSpawnSettleSeconds": {
            if(typeName _args == "SCALAR") then {
                [_logic,"vehicleSpawnSettleSeconds",_args] call ALIVE_fnc_hashSet;
            };
            _result = [_logic,"vehicleSpawnSettleSeconds"] call ALIVE_fnc_hashGet;
    };

    case "state": {
        private _keysToIgnore = [
            "super",
            "class",
            "profileActivationCoordinator",
            "profileActivationPerFrameID"
        ];

        if (typeName _args != "ARRAY") then {

            // Save state

            private _state = [] call ALIVE_fnc_hashCreate;

            {
                [_state,_x,[_logic,_x] call ALIVE_fnc_hashGet] call ALIVE_fnc_hashSet;
            } forEach (_logic select 1) - _keysToIgnore;

            _result = _state;

        } else {
            ASSERT_TRUE(typeName _args == "ARRAY",str typeName _args);

            // Restore state

            {
                [_logic,_x,[_args,_x] call ALIVE_fnc_hashGet] call ALIVE_fnc_hashSet;
            } forEach (_args select 1) - _keysToIgnore;
        };
    };

    default {
        _result = [_logic, _operation, _args] call SUPERCLASS;
    };

};

TRACE_1("profileSystem - output",_result);

_result;
