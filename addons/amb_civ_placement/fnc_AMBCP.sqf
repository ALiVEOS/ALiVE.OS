//#define DEBUG_MODE_FULL
#include "\x\alive\addons\amb_civ_placement\script_component.hpp"
SCRIPT(AMBCP);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_AMBCP
Description:
Civilian objectives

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
Jman
---------------------------------------------------------------------------- */

#define SUPERCLASS ALIVE_fnc_baseClass
// seconds of placement work each frame (#1137): small, so a frame is never held long
#define AMBCP_FRAME_BUDGET 0.007
// seconds the waiting script works on each of its own turns, as before #1137, so a quiet server is no slower
#define AMBCP_TURN_BUDGET 0.02
#define MAINCLASS ALIVE_fnc_AMBCP
#define MTEMPLATE "ALiVE_AMBCP_%1"
#define DEFAULT_SIZE "100"
#define DEFAULT_OBJECTIVES []
#define DEFAULT_TAOR []
#define DEFAULT_BLACKLIST []
#define DEFAULT_SIZE_FILTER "250"
#define DEFAULT_PRIORITY_FILTER "0"
#define DEFAULT_FACTION QUOTE(CIV_F)
#define DEFAULT_AMBIENT_VEHICLE_AMOUNT "0.2"
#define DEFAULT_AMBIENT_ANIMAL_AMOUNT "0"
#define DEFAULT_PLACEMENT_MULTIPLIER "0.5"
#define DEFAULT_MAX_CIVILIANS 0
#define DEFAULT_MAX_CIVILIANS_PER_TOWN 0
#define DEFAULT_INCLUDE_CUSTOM_OBJECTIVES false

private ["_result"];

TRACE_1("AMBCP - input",_this);

params [
    ["_logic", objNull, [objNull]],
    ["_operation", "", [""]],
    ["_args", objNull, [objNull,[],"",0,true,false]]
];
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

        if (_args isEqualType true) then {
            _logic setVariable ["debug", _args];
        } else {
            _args = _logic getVariable ["debug", false];
        };
        if (_args isEqualType "") then {
                if(_args == "true") then {_args = true;} else {_args = false;};
                _logic setVariable ["debug", _args];
        };
        ASSERT_TRUE(_args isEqualType true,str _args);

        _result = _args;

    };
    case "state": {

        // State save / restore list. Original hardcoded list only covered
        // four keys (targets / size / type / faction), so every other Eden
        // attribute silently reverted to its runtime default on persistence
        // restore. Expanded to include all ten module attributes alongside
        // the original three runtime-state keys; any legacy persisted state
        // files that only contain the four original keys still round-trip
        // correctly because the hashGet default returns nil for missing
        // entries and the case handlers treat nil as "keep current".
        private _simple_operations = [
            // Runtime state (original entries, retained)
            "targets", "size", "type",
            // Eden attributes (persistence gap fix)
            "debug",
            "taor",
            "blacklist",
            "sizeFilter",
            "priorityFilter",
            "includeCustomObjectives",
            "faction",
            "placementMultiplier",
            "maxCivilians",
            "maxCiviliansPerTown",
            "ambientVehicleAmount",
            "ambientVehicleFaction",
            "ambientAnimalAmount",
            "customAnimalClasses",
            "customPoultryClasses",
            "customPoultryClassesManual",
            "customHerdClasses",
            "customHerdClassesManual",
            "initialdamage"
        ];

        if !(_args isEqualType []) then {
            private _state = [] call CBA_fnc_hashCreate;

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

    // Civilian factions, and the factions the parked vehicles come from. Several can be ticked:
    // the setting is saved as '["CIV_F","C_IDAP"]', and older missions saved a single name.
    // Returns an ARRAY of factions this game has, or [CIV_F] when none of them are left.
    case "faction";
    case "ambientVehicleFaction": {
        if !(_args isEqualType objNull) then { _logic setVariable [_operation, _args] };
        private _raw = _logic getVariable [_operation, DEFAULT_FACTION];
        private _list = if (_raw isEqualType []) then { +_raw } else {
            (_raw call ALiVE_fnc_stringListToArray) apply { [_x, "'", ""] call CBA_fnc_replace }
        };
        private _known = [] call ALiVE_fnc_configGetFactions;
        _result = _list select { _x isEqualType "" && {_x in _known} };
        _result = _result arrayIntersect _result;
        if (_result isEqualTo []) then { _result = [DEFAULT_FACTION] };
        _logic setVariable [_operation, _result];
    };

    // Return TAOR marker
    case "taor": {

        if(_args isEqualType "") then {
            _args = [_args, " ", ""] call CBA_fnc_replace;
            _args = [_args, ","] call CBA_fnc_split;

            if(count _args > 0) then {
                _logic setVariable [_operation, _args];
            };
        };

        if (_args isEqualType []) then {
            _logic setVariable [_operation, _args];
        };

        _result = _logic getVariable [_operation, DEFAULT_TAOR];

    };

    // Return the Blacklist marker
    case "blacklist": {

        if(_args isEqualType "") then {
            _args = [_args, " ", ""] call CBA_fnc_replace;
            _args = [_args, ","] call CBA_fnc_split;
            if(count _args > 0) then {
                _logic setVariable [_operation, _args];
            };
        };

        if (_args isEqualType []) then {
            _logic setVariable [_operation, _args];
        };

        _result = _logic getVariable [_operation, DEFAULT_BLACKLIST];

    };

    // Return the Size filter
    case "sizeFilter": {
        _result = [_logic,_operation,_args,DEFAULT_SIZE_FILTER] call ALIVE_fnc_OOsimpleOperation;
    };

    // Return the Priority filter
    case "priorityFilter": {
        _result = [_logic,_operation,_args,DEFAULT_PRIORITY_FILTER] call ALIVE_fnc_OOsimpleOperation;
    };

    // Include hand-placed Custom Civ Objectives in the CivPop placement pool
    case "includeCustomObjectives": {
        if (_args isEqualType true) then {
            _logic setVariable ["includeCustomObjectives", _args];
        } else {
            _args = _logic getVariable ["includeCustomObjectives", DEFAULT_INCLUDE_CUSTOM_OBJECTIVES];
        };
        if (_args isEqualType "") then {
            _args = (_args == "true");
            _logic setVariable ["includeCustomObjectives", _args];
        };
        ASSERT_TRUE(_args isEqualType true,str _args);

        _result = _args;
    };

    // Return the Placement Multiplier
    case "placementMultiplier": {
        _result = [_logic,_operation,_args,DEFAULT_PLACEMENT_MULTIPLIER] call ALIVE_fnc_OOsimpleOperation;
    };

    // Return the civilian caps (0 = no cap)
    case "maxCivilians": {
        _result = [_logic,_operation,_args,DEFAULT_MAX_CIVILIANS] call ALIVE_fnc_OOsimpleOperation;
    };
    case "maxCiviliansPerTown": {
        _result = [_logic,_operation,_args,DEFAULT_MAX_CIVILIANS_PER_TOWN] call ALIVE_fnc_OOsimpleOperation;
    };

    // Return the Ambient Vehicle Amount
    case "ambientVehicleAmount": {
        _result = [_logic,_operation,_args,DEFAULT_AMBIENT_VEHICLE_AMOUNT] call ALIVE_fnc_OOsimpleOperation;
    };

    // Return the Ambient Animal Amount
    case "ambientAnimalAmount": {
        _result = [_logic,_operation,_args,DEFAULT_AMBIENT_ANIMAL_AMOUNT] call ALIVE_fnc_OOsimpleOperation;
    };

    // Ambient vehicle Initial Damage
    case "initialdamage": {
        if (_args isEqualType true) then {
            _logic setVariable ["initialdamage", _args];
        } else {
            _args = _logic getVariable ["initialdamage", false];
        };
        if (_args isEqualType "") then {
            if(_args == "true") then {_args = true;} else {_args = false;};
            _logic setVariable ["initialdamage", _args];
        };
        ASSERT_TRUE(_args isEqualType true,str _args);

        _result = _args;
    };

    // Return the objectives as an array of clusters
    case "objectives": {
        _result = [_logic,_operation,_args,DEFAULT_OBJECTIVES] call ALIVE_fnc_OOsimpleOperation;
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
            private _blacklistAreas = [_logic, "blacklist", _logic getVariable ["blacklist", DEFAULT_BLACKLIST]] call MAINCLASS;
            if (_taorAreas isEqualType []) then {{_x setMarkerAlpha 0} forEach _taorAreas};
            if (_blacklistAreas isEqualType []) then {{_x setMarkerAlpha 0} forEach _blacklistAreas};
        };

        if (isServer) then {

            // if server, initialise module game logic

            TRACE_1("Module init",_logic);

            // First placed module will be chosen as master
            if (isnil QUOTE(ADDON)) then {
                ADDON = _logic;

                PublicVariable QUOTE(ADDON);
            };

            _logic setVariable ["super", SUPERCLASS];
            _logic setVariable ["class", MAINCLASS];
            _logic setVariable ["moduleType", "ALIVE_AMBCP"];
            _logic setVariable ["startupComplete", false];
            TRACE_1("After module init",_logic);

            [_logic, "taor", _logic getVariable ["taor", DEFAULT_TAOR]] call MAINCLASS;
            [_logic, "blacklist", _logic getVariable ["blacklist", DEFAULT_BLACKLIST]] call MAINCLASS;

            if !([QMOD(sys_profile)] call ALiVE_fnc_isModuleAvailable) exitwith {
                ["Profile System module not placed! Exiting..."] call ALiVE_fnc_DumpR;
                _logic setVariable ["startupComplete", true];
            };

            if !([QMOD(amb_civ_population)] call ALiVE_fnc_isModuleAvailable) exitwith {
                ["Civilian Population System module not placed! Exiting..."] call ALiVE_fnc_DumpR;
                _logic setVariable ["startupComplete", true];
            };

            [_logic,"start"] call MAINCLASS;
        } else {

            waituntil {!isnil QUOTE(ADDON)};

            [_logic, "taor", _logic getVariable ["taor", DEFAULT_TAOR]] call MAINCLASS;
            [_logic, "blacklist", _logic getVariable ["blacklist", DEFAULT_BLACKLIST]] call MAINCLASS;
        };

    };

    case "start": {

        if (isServer) then {

            private _debug = [_logic, "debug"] call MAINCLASS;

            if(_debug) then {
                ["----------------------------------------------------------------------------------------"] call ALIVE_fnc_dump;
                ["AMBCP - Startup"] call ALiVE_fnc_dump;
            };

            // A setup that runs long says every two minutes which step it is on, so a server log shows
            // where it stops. #1108: on one server setup never finished after a #restart, with nothing logged.
            _logic setVariable ["startupStage", ["waiting for the Profile System", 0, 0]];
            // A setup over a minute also says where the time went, step by step, sampled every 5 s (#1108: 6.4 min on
            // one server, with every module starting at once, against 1.5 s on its own). The probe and admins can
            // move the minute with ALiVE_AMBCP_breakdownAfter.
            [_logic] spawn {
                params ["_logic"];
                private _t0 = diag_tickTime;
                private _next = 120;
                private _steps = [];
                private _fnc_sample = {
                    private _now = (_logic getVariable ["startupStage", ["starting", 0, 0]]) select 0;
                    if (_steps isEqualTo [] || {((_steps select (count _steps - 1)) select 0) != _now}) then { _steps pushBack [_now, diag_tickTime] };
                };
                waitUntil {
                    sleep 5;
                    call _fnc_sample;
                    if (diag_tickTime - _t0 > _next) then {
                        _next = _next + 120;
                        (_logic getVariable ["startupStage", ["starting", 0, 0]]) params ["_stage", "_at", "_of"];
                        ["ALiVE Ambient Civilian Placement - still setting up after %1 s: %2%3 (server fps %4, %5 scripts running)",
                            round (diag_tickTime - _t0), _stage, ["", format [", cluster %1 of %2", _at, _of]] select (_of > 0),
                            round diag_fps, count diag_activeSQFScripts] call ALiVE_fnc_dump;
                    };
                    isNull _logic || {_logic getVariable ["startupComplete", false]}
                };
                private _total = diag_tickTime - _t0;
                // ALiVE_AMBCP_breakdownAfter (seconds) moves the threshold, 0 for every setup
                if (_total > (missionNamespace getVariable ["ALiVE_AMBCP_breakdownAfter", 60]) && {!isNull _logic}) then {
                    private _parts = [];
                    {
                        _x params ["_name", "_at"];
                        private _end = if (_forEachIndex + 1 < count _steps) then { (_steps select (_forEachIndex + 1)) select 1 } else { diag_tickTime };
                        if (_end - _at >= 1) then { _parts pushBack format ["%1 %2 s", _name, round (_end - _at)] };
                    } forEach _steps;
                    ["ALiVE Ambient Civilian Placement - set up in %1 s (server fps %2, %3 scripts running); where the time went: %4",
                        round _total, round diag_fps, count diag_activeSQFScripts, _parts joinString ", "] call ALiVE_fnc_dump;
                };
            };

            waituntil {!(isnil "ALiVE_ProfileHandler") && {[ALiVE_ProfileSystem,"startupComplete",false] call ALIVE_fnc_hashGet}};
            _logic setVariable ["startupStage", ["waiting for the Civilian Population module", 0, 0]];
            waituntil {!(isnil "ALIVE_clusterHandler")};

            private _includeCustomObjectives = [_logic, "includeCustomObjectives"] call MAINCLASS;

            if (_includeCustomObjectives) then {
                private _customObjectiveModules = allMissionObjects "ALiVE_civ_placement_custom";

                if (count _customObjectiveModules > 0) then {
                    _logic setVariable ["startupStage", ["waiting for the Custom Civilian Objectives", 0, 0]];
                    private _customObjectiveWaitUntil = diag_tickTime + 60;
                    waitUntil {
                        (({
                            (count (_x getVariable ["objectives", []]) > 0) ||
                            {_x getVariable ["startupComplete", false]}
                        } count _customObjectiveModules) == count _customObjectiveModules) ||
                        {diag_tickTime > _customObjectiveWaitUntil}
                    };

                    if (_debug && {diag_tickTime > _customObjectiveWaitUntil}) then {
                        ["AMBCP - Timed out waiting for custom civilian objectives; using currently registered custom clusters"] call ALiVE_fnc_dump;
                    };
                };
            };

            _logic setVariable ["startupStage", ["loading the terrain's civilian index", 0, 0]];
            // Keep the load guard, index compilation and completion flag in one unscheduled call.
            [{
                if(isNil "ALIVE_clustersCiv" && isNil "ALIVE_loadedCivClusters") then {
                    private _worldName = toLower(worldName);
                    private _file = format["x\alive\addons\civ_placement\clusters\clusters.%1_civ.sqf", _worldName];
                    ALIVE_loadedCIVClusters = false;
                    call compile preprocessFileLineNumbers _file;
                    ALIVE_loadedCIVClusters = true;
                };
            }] call CBA_fnc_directCall;
            waituntil {!(isnil "ALIVE_loadedCIVClusters") && {ALIVE_loadedCIVClusters}};

            if (isnil "ALIVE_clustersCivSettlement" && {!_includeCustomObjectives}) exitwith {
                ["AMBCP - Exiting because of lack of civilian settlements..."] call ALiVE_fnc_dump;
                _logic setVariable ["startupComplete", true];
            };

            //Only spawn warning on version mismatch since map index changes were reduced
            //uncomment //_error = true; below for exit
            private _error = false;
            if!(isNil "ALIVE_clusterBuild") then {
                private _clusterVersion = ALIVE_clusterBuild select 2;
                private _clusterBuild = ALIVE_clusterBuild select 3;
                private _clusterType = ALIVE_clusterBuild select 4;
                private _version = productVersion select 2;
                private _build = productVersion select 3;

                if!(_clusterType == 'Stable') then {
                    private _message = "Warning ALiVE requires the STABLE game build";
                    [_message] call ALIVE_fnc_dump;
                    //_error = true;
                };

                // Only the game version is compared. A hotfix (2.22.154045 to 2.22.154089) changes the
                // build number alone, and the cluster data still fits, so it no longer warns (Jman).
                if !(_clusterVersion == _version) then {
                    private _message = format["Warning: This version of ALiVE is build for A3 version: %1.%2. The server is running version: %3.%4. Please contact your server administrator and update to the latest ALiVE release version.",_clusterVersion, _clusterBuild, _version, _build];
                    [_message] call ALIVE_fnc_dump;
                    //_error = true;
                };
            };

            if!(_error) then {
                _logic setVariable ["startupStage", ["choosing settlements inside the TAOR", 0, 0]];
                private _taor = [_logic, "taor"] call MAINCLASS;
                private _blacklist = [_logic, "blacklist"] call MAINCLASS;
                private _sizeFilter = parseNumber([_logic, "sizeFilter"] call MAINCLASS);
                private _priorityFilter = parseNumber([_logic, "priorityFilter"] call MAINCLASS);
                private _customClusterCount = 0;

                // drop any TAOR / blacklist markers that no longer exist
                // (mission save may have outlived a marker the author removed)
                // Names that match no marker are dropped; say which, so a typo shows up.
                private _taorMissing = _taor select { !(_x call ALIVE_fnc_markerExists) };
                private _blacklistMissing = _blacklist select { !(_x call ALIVE_fnc_markerExists) };
                _taor = _taor select { _x call ALIVE_fnc_markerExists };
                _blacklist = _blacklist select { _x call ALIVE_fnc_markerExists };
                if !(_taorMissing isEqualTo []) then {
                    ["AMBCP - TAOR marker(s) %1 not found, ignored%2", _taorMissing, ["", ". No TAOR marker is left, so this module places over the whole map"] select (_taor isEqualTo [])] call ALiVE_fnc_dump;
                };
                if !(_blacklistMissing isEqualTo []) then {
                    ["AMBCP - Blacklist marker(s) %1 not found, ignored", _blacklistMissing] call ALiVE_fnc_dump;
                };

                private _clusters = DEFAULT_OBJECTIVES;

                if !(isnil "ALIVE_clustersCivSettlement") then {
                     private _settlementClusters = ALIVE_clustersCivSettlement select 2;
                     _clusters append ([_settlementClusters,_sizeFilter,_priorityFilter] call ALIVE_fnc_copyClusters);
                };

                if (_includeCustomObjectives && {!(isnil "ALIVE_clustersCivCustom")}) then {
                    private _customClusters = ALIVE_clustersCivCustom select 2;
                    _customClusterCount = count _customClusters;
                    _clusters append ([_customClusters,0,_priorityFilter] call ALIVE_fnc_copyClusters);
                };

                if (count _clusters > 0) then {
                    if (_includeCustomObjectives) then {
                        {
                            private _clusterID = [_x, "clusterID", ""] call ALIVE_fnc_hashGet;
                            if (([_clusterID, "CUSTOM_CIV_"] call CBA_fnc_find) == 0) then {
                                private _center = [_x, "center", []] call ALIVE_fnc_hashGet;
                                private _size = [_x, "size", 200] call ALIVE_fnc_hashGet;
                                if (_size isEqualType "") then {_size = parseNumber _size};
                                if ((_center isEqualType []) && {_size isEqualType 0}) then {
                                    private _nodes = +([_x, "nodes", []] call ALIVE_fnc_hashGet);
                                    private _buildings = nearestObjects [_center, ["House", "Building"], _size];
                                    {
                                        _nodes pushBackUnique _x;
                                    } forEach _buildings;
                                    [_x, "nodes", _nodes] call ALIVE_fnc_hashSet;
                                };
                            };
                        } forEach _clusters;
                    };

                    _clusters = [_clusters, _taor] call ALIVE_fnc_clustersInsideMarker;
                    _clusters = [_clusters, _blacklist] call ALIVE_fnc_clustersOutsideMarker;
                    {
                         [_x, "debug", [_logic, "debug"] call MAINCLASS] call ALIVE_fnc_cluster;
                    } forEach _clusters;
                    [_logic, "objectives", _clusters] call MAINCLASS;
                };

                // DEBUG -------------------------------------------------------------------------------------
                if(_debug) then {
                    ["AMBCP - Startup completed"] call ALiVE_fnc_dump;
                    ["AMBCP - Count clusters %1",count _clusters] call ALiVE_fnc_dump;
                    if (_includeCustomObjectives) then {
                        ["AMBCP - Custom civilian objective clusters available: %1", _customClusterCount] call ALiVE_fnc_dump;
                    };
                };
                // DEBUG -------------------------------------------------------------------------------------

                // A size filter can leave a small map with no settlement at all: Stratis and Utes have none
                // of 250 m or more on their v3.1 indexes. Rather than place no civilians, step the filter
                // down to 160 m, then to any size, inside the same TAOR and blacklist, and say so. A mission
                // that already finds a settlement never reaches this.
                if ((([_logic, "objectives"] call MAINCLASS) isEqualTo []) && {_sizeFilter > 0} && {!isNil "ALIVE_clustersCivSettlement"}) then {
                    private _settlementClusters = ALIVE_clustersCivSettlement select 2;
                    {
                        private _relaxed = _x;
                        private _retry = [_settlementClusters, _relaxed, _priorityFilter] call ALIVE_fnc_copyClusters;
                        _retry = [_retry, _taor] call ALIVE_fnc_clustersInsideMarker;
                        _retry = [_retry, _blacklist] call ALIVE_fnc_clustersOutsideMarker;
                        if !(_retry isEqualTo []) exitWith {
                            {
                                [_x, "debug", [_logic, "debug"] call MAINCLASS] call ALIVE_fnc_cluster;
                            } forEach _retry;
                            [_logic, "objectives", _retry] call MAINCLASS;
                            ["AMBCP - No settlement of %1 m or more inside the TAOR, so civilians use the %2 settlements of %3 m or more instead", _sizeFilter, count _retry, _relaxed] call ALiVE_fnc_dump;
                        };
                    } forEach ([160, 0] select {_x < _sizeFilter});
                };

                _clusters = [_logic, "objectives"] call MAINCLASS;

                if(count _clusters > 0) then {
                    // start registration
                    [_logic, "registration"] call MAINCLASS;
                }else{
                    ["AMBCP - Warning no locations found for placement, you need to include civilian locations within the TAOR marker: %1", _taor] call ALiVE_fnc_dumpR;

                    // set module as started
                    _logic setVariable ["startupComplete", true];
                };

            }else{
                // errors
                _logic setVariable ["startupComplete", true];
            };
        };

    };

    // Registration
    case "registration": {

        if (isServer) then {

            private _debug = [_logic, "debug"] call MAINCLASS;

            // DEBUG -------------------------------------------------------------------------------------
            if(_debug) then {
                ["----------------------------------------------------------------------------------------"] call ALIVE_fnc_dump;
                ["AMBCP - Registration"] call ALiVE_fnc_dump;
            };
            // DEBUG -------------------------------------------------------------------------------------

            private _clusters = [_logic, "objectives"] call MAINCLASS;
            _logic setVariable ["startupStage", ["registering settlements", 0, 0]];

            if(count _clusters > 0) then {
                {
                    [ALIVE_clusterHandler, "registerCluster", _x] call ALIVE_fnc_clusterHandler;
                } forEach _clusters;
            };

            // DEBUG -------------------------------------------------------------------------------------
            if(_debug) then {
                [ALIVE_clusterHandler, "debug", true] call ALIVE_fnc_clusterHandler;
            };

            // DEBUG -------------------------------------------------------------------------------------
            if(_debug) then {
                ["AMBCP - Registration Completed"] call ALiVE_fnc_dump;
                ["----------------------------------------------------------------------------------------"] call ALIVE_fnc_dump;
            };
            // DEBUG -------------------------------------------------------------------------------------

            // start placement
            [_logic, "placement"] call MAINCLASS;

        };

    };

    // Placement
    case "placement": {

        if (isServer) then {

            private _debug = [_logic, "debug"] call MAINCLASS;
            private _includeCustomObjectives = [_logic, "includeCustomObjectives"] call MAINCLASS;

            // DEBUG -------------------------------------------------------------------------------------
            if(_debug) then {
                ["----------------------------------------------------------------------------------------"] call ALIVE_fnc_dump;
                ["AMBCP - Placement"] call ALiVE_fnc_dump;
            };
            // DEBUG -------------------------------------------------------------------------------------

            //waituntil {sleep 5; (!(isnil {([_logic, "objectives"] call MAINCLASS)}) && {count ([_logic, "objectives"] call MAINCLASS) > 0})};

            private _clusters = [_logic, "objectives"] call MAINCLASS;

            // Lists of factions. The first civilian faction sets the side and labels the parked vehicles;
            // each civilian takes the faction of the class it was picked from.
            private _factions = [_logic, "faction"] call MAINCLASS;
            private _faction = _factions select 0;
            private _placementMultiplier = parseNumber([_logic, "placementMultiplier"] call MAINCLASS);
            // Caps on how many civilians are placed, for the whole module and per town (NeisAEL on Discord,
            // 6 Nov). 0 means no cap. Eden saves an Edit as a number or a string, so either is read.
            private _fnc_readCap = {
                private _v = [_logic, _this] call MAINCLASS;
                if (_v isEqualType "") then { _v = parseNumber _v };
                if !(_v isEqualType 0) then { _v = 0 };
                floor (_v max 0)
            };
            private _maxCivilians = "maxCivilians" call _fnc_readCap;
            private _maxCiviliansPerTown = "maxCiviliansPerTown" call _fnc_readCap;
            private _ambientVehicleAmount = parseNumber([_logic, "ambientVehicleAmount"] call MAINCLASS);
            private _ambientVehicleFactions = [_logic, "ambientVehicleFaction"] call MAINCLASS;
            private _ambientAnimalAmount = parseNumber([_logic, "ambientAnimalAmount"] call MAINCLASS);
            private _factionConfig = _faction call ALiVE_fnc_configGetFactionClass;
            private _factionSideNumber = getNumber(_factionConfig >> "side");
            private _side = _factionSideNumber call ALIVE_fnc_sideNumberToText;
            private _sideObject = [_side] call ALIVE_fnc_sideTextToObject;

            private _initialdamage = [_logic, "initialdamage"] call MAINCLASS;

            // side-effect call: primes the civilian-population global posture
            _logic setVariable ["startupStage", ["loading static data", 0, 0]];
            [] call ALIVE_fnc_getGlobalPosture;

            // DEBUG -------------------------------------------------------------------------------------
            if(_debug) then {
                ["AMBCP [%1] SideNum: %2 Side: %3 Factions: %4 Vehicle factions: %5",_faction,_factionSideNumber,_side,_factions,_ambientVehicleFactions] call ALiVE_fnc_dump;
            };
            // DEBUG -------------------------------------------------------------------------------------

            // Load static data
            call ALiVE_fnc_staticDataHandler;
            private _civilianPopulationBuildingTypes = +ALIVE_civilianPopulationBuildingTypes;

            if (_includeCustomObjectives && {count _civilianPopulationBuildingTypes == 0}) then {
                _civilianPopulationBuildingTypes = [
                    "house",
                    "hut",
                    "slum",
                    "shop",
                    "store",
                    "garage",
                    "hospital",
                    "church",
                    "chapel",
                    "mosque",
                    "school",
                    "market",
                    "stall"
                ];

                if (_debug) then {
                    ["AMBCP - No civilian population building static data found; using generic custom-objective building fallback"] call ALiVE_fnc_dump;
                };
            };

            // This placement pass uses one fixed cluster order and building-type filter.
            // Resolve lazily so disabled passes do no extra work. Empty lists are cached too.
            // Consumers only iterate the lists; keep them local to avoid stale later placements.
            private _ambBuildingsByCluster = [];
            _ambBuildingsByCluster resize (count _clusters);
            private _ambResolveBuildings = {
                params ["_clusterIndex", "_clusterNodes"];
                private _cachedBuildings = _ambBuildingsByCluster select _clusterIndex;
                if (!isNil "_cachedBuildings") exitWith {
                    _cachedBuildings
                };
                private _isCustom = (([_clusters select _clusterIndex, "clusterID", ""] call ALIVE_fnc_hashGet) find "CUSTOM_CIV_") == 0;
                private _resolvedBuildings = [_clusterNodes, _civilianPopulationBuildingTypes, _isCustom] call ALIVE_fnc_AMBCPFindHomes;
                _ambBuildingsByCluster set [_clusterIndex, _resolvedBuildings];
                _resolvedBuildings
            };

            // #1108: with hundreds of scripts running at startup the scheduler gave the placement loops a sliver
            // of each frame, and one server took 10 min over 94 towns of parked cars and as long again for
            // civilians. A town's buildings were then worked through unscheduled, 20 ms at a time, but each block
            // still waited its turn behind every scheduled script: a saved game on Kunduz with ~136 running spent
            // 2292 s on 460 parked cars, a few seconds of actual work (#1137). The blocks now run from a per-frame
            // handler, a small budget each frame shared by all the modules (AMBCP_FRAME_BUDGET), so placement keeps pace with the server's
            // frames whatever the script count, and a frame is never held for long. Every town of a stage goes
            // through one job: a town's index comes first and puts that town's buildings in next, because a
            // scheduled loop over the towns still waited its turn twice a town. The variables the work reads
            // and changes go in with the job by name and are written back when it is done. The
            // waiting script also works a block of up to AMBCP_TURN_BUDGET whenever it gets a turn, as the old
            // loop did, so on a quiet server placement is as quick as before and on a busy one the handler
            // carries it; the two together never pass that budget in one frame.
            // The longest block and the lowest server fps are kept for the summary line.
            private _blockLongest = [0, ""];
            // the slowest single item, and what it was doing: a block that runs far over its budget is one item
            private _itemSlowest = [0, "", "", 0, 0, 0];
            private _fpsLowest = 1000;
            private _fnc_timeBoxed = {
                params ["_items", "_fnc", ["_vars", []]];
                if (_items isEqualTo []) exitWith {};
                // the named variables, as they stand now, travel with the job
                private _tbEnv = createHashMap;
                { private _v = call compile _x; if (!isNil "_v") then { _tbEnv set [_x, _v] } } forEach _vars;
                // one block: the variables made local again, items worked until the budget is spent, then written back.
                // The next item is counted before it is worked, so an error in one can never repeat it every frame.
                // The budget is one per frame for every Civilian Placement module together (ALiVE_ambcp_frameUse: frame,
                // seconds spent in it), so two modules never take twice the frame. The waiting script's block is given a larger budget.
                private _src = format ["params ['_tbJob', ['_tbBudget', %1]]; _tbJob params ['_tbItems', '_tbFnc', '', '_tbEnv']; ", AMBCP_FRAME_BUDGET];
                { _src = _src + format ["private %1 = _tbEnv get '%1'; ", _x] } forEach _vars;
                _src = _src + format ["private _tbI = _tbJob select 2; private _tbStart = diag_tickTime;
                    private _tbUse = missionNamespace getVariable ['ALiVE_ambcp_frameUse', [-1, 0]];
                    private _tbSpent = [0, _tbUse select 1] select ((_tbUse select 0) == diag_frameNo);
                    private _tbLeft = _tbBudget - _tbSpent;
                    while { _tbI < count _tbItems && {diag_tickTime - _tbStart < _tbLeft} } do { private _tbIt = _tbItems select _tbI; _tbI = _tbI + 1; _tbJob set [2, _tbI];
                        private _tbWhat = ''; private _tbT0 = diag_tickTime; _tbIt call _tbFnc; private _tbOne = diag_tickTime - _tbT0;
                        if (_tbOne > ((_tbJob select 10) select 0)) then {
                            if (_tbWhat isEqualTo '') then { _tbWhat = switch (typeName _tbIt) do { case 'SCALAR': { 'starting a town' }; case 'OBJECT': { typeOf _tbIt }; default { 'finding the buildings of a town' } } };
                            _tbJob set [10, [_tbOne, _tbWhat, (_tbJob select 9) getVariable ['startupStage', ['', 0]], diag_frameNo, time, diag_fps]];
                        };
                    }; "];
                { _src = _src + format ["if (!isNil '%1') then { _tbEnv set ['%1', %1] }; ", _x] } forEach _vars;
                _src = _src + "private _tbTook = diag_tickTime - _tbStart; ALiVE_ambcp_frameUse = [diag_frameNo, _tbSpent + _tbTook]; if (_tbTook > (_tbJob select 5)) then { _tbJob set [5, _tbTook]; _tbJob set [8, (_tbJob select 9) getVariable ['startupStage', ['', 0]]] };
                    if (time > 1) then { _tbJob set [6, (_tbJob select 6) min diag_fps] }; if (_tbI >= count _tbItems) then { _tbJob set [4, true] };";
                private _block = compile _src;
                // [items, fnc, next item, variables, done, longest block, lowest fps, block, stage of the longest block, logic,
                // slowest item: [seconds, what it was doing, stage, frame, mission time, server fps]]
                private _job = [_items, _fnc, 0, _tbEnv, false, 0, 1000, _block, ["", 0], _logic, [0, "", ["", 0], 0, 0, 0]];
                private _pfh = [{
                    params ["_job", "_handle"];
                    if (_job select 4) exitWith { [_handle] call CBA_fnc_removePerFrameHandler };
                    [_job] call (_job select 7);
                }, 0, _job] call CBA_fnc_addPerFrameHandler;
                // each turn this script gets, a block here too, as the scheduled loop did (and the whole job, should
                // the handler never run)
                waitUntil {
                    if !(_job select 4) then { isNil { [_job, AMBCP_TURN_BUDGET] call _block } };
                    _job select 4
                };
                [_pfh] call CBA_fnc_removePerFrameHandler;
                // the town's variables as the work left them
                { if (_x in _tbEnv) then { call compile format ["%1 = _tbEnv get '%1'", _x] } } forEach _vars;
                if ((_job select 5) > (_blockLongest select 0)) then { _blockLongest = [_job select 5, format ["%1, town %2", (_job select 8) select 0, (_job select 8) select 1]] };
                _fpsLowest = _fpsLowest min (_job select 6);
                // the frame, mission time and server fps go with it, to find what else the server logged in that frame
                (_job select 10) params ["_tbOne", "_tbWhat", "_tbStage", "_tbFrame", "_tbTime", "_tbFps"];
                if (_tbOne > (_itemSlowest select 0)) then { _itemSlowest = [_tbOne, _tbWhat, format ["%1, town %2", _tbStage select 0, _tbStage select 1], _tbFrame, _tbTime, _tbFps] };
            };

            // Place ambient vehicles

            private ["_vehicleClass"];

            private _countLandUnits = 0;

            if(_ambientVehicleAmount > 0) then {

                _logic setVariable ["startupStage", ["finding the vehicle factions' cars", 0, 0]];
                private _carClasses = [0,_ambientVehicleFactions,"Car"] call ALiVE_fnc_findVehicleType;
                private _landClasses = _carClasses - ALiVE_PLACEMENT_VEHICLEBLACKLIST;

                private _supportClasses = [];
                { _supportClasses append ([ALIVE_factionDefaultSupports,_x,[]] call ALIVE_fnc_hashGet) } forEach _ambientVehicleFactions;

                //["SUPPORT CLASSES: %1",_supportClasses] call ALIVE_fnc_dump;

                // if no supports found for the faction use side supplies
                if(count _supportClasses == 0) then {
                    _supportClasses = [ALIVE_sideDefaultSupports,_side] call ALIVE_fnc_hashGet;
                    ["Civilian Placement", _faction, "supports", _side] call ALiVE_fnc_reportVanillaFallback;
                };

                if(count _landClasses == 0) then {
                    _landClasses = _landClasses + _supportClasses;
                }else{
                    _landClasses = _landClasses - _supportClasses;
                };

                //["LAND CLASSES: %1",_landClasses] call ALIVE_fnc_dump;

                if(count _landClasses > 0) then {

                    private _parkingChance = 0.25 * _ambientVehicleAmount;
                    private _supportMax = 3 * _parkingChance;
                    private _supportCount = 0;
                    private _clusterID = "";
                    private _usedPositions = [];
                    private _townBuildings = [];

                        private _fnc_parkOne = {
                            // a town's index: its buildings go in next. A town not sorted into buildings yet puts
                            // in its nodes instead, each checked as it comes up, which fills the same list the later
                            // stages read; sorting a big town in one go held a frame for ~100 ms.
                            if (_this isEqualType 0) exitWith {
                                _logic setVariable ["startupStage", ["placing parked vehicles", _this + 1, count _clusters]];
                                private _cluster = _clusters select _this;
                                _clusterID = [_cluster, "clusterID"] call ALIVE_fnc_hashGet;
                                _supportCount = 0;
                                _usedPositions = [];
                                private _cached = _ambBuildingsByCluster select _this;
                                if (isNil "_cached") then {
                                    _townBuildings = [];
                                    _ambBuildingsByCluster set [_this, _townBuildings];
                                    // in a custom civilian objective, houses from other maps count as homes too (#1385)
                                    private _isCustom = (_clusterID find "CUSTOM_CIV_") == 0;
                                    _tbItems insert [_tbI, ([_cluster, "nodes"] call ALIVE_fnc_hashGet) apply { [_x, _isCustom] }];
                                } else {
                                    _tbItems insert [_tbI, _cached];
                                };
                            };
                            private _building = _this;
                            // a node still to be checked
                            if (_building isEqualType []) then {
                                private _isCustom = _building select 1;
                                _building = _building select 0;
                                if ([[_building], _civilianPopulationBuildingTypes, _isCustom] call ALIVE_fnc_AMBCPFindHomes isEqualTo []) then {
                                    _building = objNull;
                                } else {
                                    _townBuildings pushBack _building;
                                };
                            };
                            if(!isNull _building && {random 1 < _parkingChance}) then {

                                //["SUPPORT CLASSES: %1",_supportClasses] call ALIVE_fnc_dump;
                                //["LAND CLASSES: %1",_landClasses] call ALIVE_fnc_dump;

                                // A chance for each parked vehicle, at most one per town. The count starts
                                // at 0, under any cap, so the first vehicle of every town was a support one.
                                // declared here: the job runs outside this function, so the outer private does not reach it
                                private _vehicleClass = "";
                                private _supportPlacement = false;
                                if(_supportCount < 1 && {random 1 < _supportMax}) then {
                                    _supportPlacement = true;
                                    _vehicleClass = selectRandom _supportClasses;
                                }else{
                                    _vehicleClass = selectRandom _landClasses;
                                };
                                _tbWhat = format ["parking %1 by %2", _vehicleClass, typeOf _building];

                                //["SUPPORT PLACEMENT: %1",_supportPlacement] call ALIVE_fnc_dump;
                                //["VEHICLE CLASS: %1",_vehicleClass] call ALIVE_fnc_dump;

                                private _parkingPosition = [_vehicleClass,_building,[],false] call ALIVE_fnc_getParkingPosition;

                                if (!isnil "_parkingPosition" && {count _parkingPosition == 2} && {{(_parkingPosition select 0) distance (_x select 0) < 10} count _usedPositions == 0}) then {

                                    [_vehicleClass,_side,_faction,_parkingPosition select 0,_parkingPosition select 1,false,_faction,_clusterID,_parkingPosition select 0,_initialdamage] call ALIVE_fnc_createCivilianVehicle;

                                    _countLandUnits = _countLandUnits + 1;

                                    _usedPositions pushback _parkingPosition;

                                    if(_supportPlacement) then {
                                        _supportCount = _supportCount + 1;
                                    };
                                };
                            };
                        };
                    private _towns = [];
                    { _towns pushBack _forEachIndex } forEach _clusters;
                    [_towns, _fnc_parkOne, ["_parkingChance", "_supportCount", "_supportMax", "_supportClasses", "_landClasses",
                        "_side", "_faction", "_clusterID", "_initialdamage", "_countLandUnits", "_usedPositions",
                        "_logic", "_clusters", "_ambBuildingsByCluster", "_civilianPopulationBuildingTypes", "_townBuildings"]] call _fnc_timeBoxed;
                };
            };

            // Place ambient animals.
            //
            // Two species pools placed differently to match real-world
            // animal husbandry:
            //   - Poultry (Hen, Cock): in town - spawn near civilian
            //     buildings inside the cluster footprint. Backyard
            //     chickens are realistic in any built-up area.
            //   - Herd animals (Goat, Sheep): in fields - spawn
            //     OUTSIDE the cluster footprint, away from buildings,
            //     in open countryside near where farms would live.
            // Resolves #488. Default amount is NONE (opt-in).
            //
            // Density at each amount level (re-tuned 2026-05-18 per #891 --
            // previous calibration produced 100s of animals at LOW on
            // large-cluster terrains because group sizes were tier-blind):
            //   LOW    (0.2): poultry 1.6% per civ building, 1 bird / group
            //                 herd 0-1 / cluster, 1-2 / herd
            //   MEDIUM (0.6): poultry 4.8% per civ building, 1-2 birds / group
            //                 herd 1-2 / cluster, 2-3 / herd
            //   HIGH   (1.0): poultry 8% per civ building,   1-3 birds / group
            //                 herd 3-7 / cluster, 2-5 / herd
            // Each group is homogeneous (one species per group;
            // real-world flocks aren't mixed-species). Animals don't
            // register with the cluster handler or the agent system -
            // they're decorative ambient life.
            if (_ambientAnimalAmount > 0) then {
                // Resolve the poultry / herd pools. Priority cascade:
                //   1. Consolidated `customAnimalClasses` (preferred,
                //      written by the new ALiVE_AnimalChoiceMulti_Filtered
                //      picker). Structured-format string
                //          poultry:Class1,Class2;herd:Class3,Class4
                //      with one segment per category.
                //   2. Legacy per-category attrs union with their Manual
                //      back-compat partners (only consulted when the
                //      consolidated key is empty - i.e. mission saved
                //      before the consolidated picker was introduced).
                //   3. Vanilla fallback when both the listbox and the
                //      legacy attrs are empty.
                private _consolidatedRaw = _logic getVariable ["customAnimalClasses", ""];
                private _consolidatedBuckets = createHashMap;
                if (_consolidatedRaw isEqualType "" && {_consolidatedRaw != ""}) then {
                    {
                        private _segment = _x;
                        private _colonIdx = _segment find ":";
                        if (_colonIdx > 0) then {
                            private _segCat = toLower (_segment select [0, _colonIdx]);
                            private _classCsv = _segment select [_colonIdx + 1];
                            private _arr = _consolidatedBuckets getOrDefault [_segCat, []];
                            {
                                private _p = _x;
                                while {count _p > 0 && {(_p select [0,1]) == " "}} do { _p = _p select [1] };
                                while {count _p > 0 && {(_p select [count _p - 1, 1]) == " "}} do { _p = _p select [0, count _p - 1] };
                                if (_p != "") then { _arr pushBackUnique _p };
                            } forEach ([_classCsv, ","] call CBA_fnc_split);
                            _consolidatedBuckets set [_segCat, _arr];
                        };
                    } forEach ([_consolidatedRaw, ";"] call CBA_fnc_split);
                };

                private _fnc_resolvePool = {
                    params ["_category", "_logicVar", "_manualVar", "_vanillaFallback"];
                    private _pool = [];

                    // Path 1: consolidated picker output for this category
                    private _bucket = _consolidatedBuckets getOrDefault [toLower _category, []];
                    if (count _bucket > 0) then {
                        { _pool pushBackUnique _x } forEach _bucket;
                    } else {
                        // Path 2: legacy listbox + Manual union (back-compat)
                        private _multiRaw = _logic getVariable [_logicVar, ""];
                        private _manualRaw = _logic getVariable [_manualVar, ""];
                        if (_multiRaw isEqualType "" && {_multiRaw != ""}) then {
                            if ((_multiRaw select [0,1]) == "[") then {
                                private _parsed = parseSimpleArray _multiRaw;
                                if (typeName _parsed == "ARRAY") then {
                                    { if (typeName _x == "STRING" && {_x != ""}) then { _pool pushBackUnique _x } } forEach _parsed;
                                };
                            } else {
                                {
                                    private _p = _x;
                                    while {count _p > 0 && {(_p select [0, 1]) == " "}} do { _p = _p select [1] };
                                    while {count _p > 0 && {(_p select [count _p - 1, 1]) == " "}} do { _p = _p select [0, count _p - 1] };
                                    if (_p != "") then { _pool pushBackUnique _p };
                                } forEach ([_multiRaw, ","] call CBA_fnc_split);
                            };
                        };
                        if (_manualRaw isEqualType "" && {_manualRaw != ""}) then {
                            {
                                private _p = _x;
                                while {count _p > 0 && {(_p select [0, 1]) == " "}} do { _p = _p select [1] };
                                while {count _p > 0 && {(_p select [count _p - 1, 1]) == " "}} do { _p = _p select [0, count _p - 1] };
                                if (_p != "") then { _pool pushBackUnique _p };
                            } forEach ([_manualRaw, ","] call CBA_fnc_split);
                        };
                    };

                    // Path 3: vanilla fallback if everything resolved empty
                    if (count _pool == 0) then {
                        _pool = _vanillaFallback;
                    };

                    // Filter to classes actually present in CfgVehicles.
                    _pool select { isClass (configFile >> "CfgVehicles" >> _x) }
                };

                private _poultryPool = ["poultry", "customPoultryClasses", "customPoultryClassesManual", ["Hen_random_F", "Cock_random_F"]] call _fnc_resolvePool;
                private _herdPool    = ["herd",    "customHerdClasses",    "customHerdClassesManual",    ["Goat_random_F", "Sheep_random_F"]] call _fnc_resolvePool;

                private _countPoultry = 0;
                private _countHerd = 0;

                if (isNil "ALiVE_AMBCP_animalGroupsByCluster") then {
                    ALiVE_AMBCP_animalGroupsByCluster = [] call ALIVE_fnc_hashCreate;
                };
                private _fnc_registerAnimalGroup = {
                    params ["_clusterID", "_animalGroup"];

                    private _clusterGroups = [ALiVE_AMBCP_animalGroupsByCluster, _clusterID, []] call ALIVE_fnc_hashGet;
                    if (_clusterGroups isequalto []) then {
                        [ALiVE_AMBCP_animalGroupsByCluster, _clusterID, _clusterGroups] call ALIVE_fnc_hashSet;
                    };

                    _clusterGroups pushBack _animalGroup;
                };

                // ---- Poultry near civilian buildings ----
                // Tier-scaled both per-building spawn chance AND group size --
                // previous calibration scaled chance but left group size at a
                // flat 1-4 regardless of tier, so LOW could still produce
                // 100s of birds across many clusters (#891).
                //   LOW    (0.2): 1.6% per civ building, 1 bird / group
                //   MEDIUM (0.6): 4.8% per civ building, 1-2 birds / group
                //   HIGH   (1.0): 8% per civ building,   1-3 birds / group
                if (count _poultryPool > 0) then {
                    private _poultryChance = 0.08 * _ambientAnimalAmount;
                    {
                        _logic setVariable ["startupStage", ["placing poultry", _forEachIndex + 1, count _clusters]];
                        private _clusterID = [_x, "clusterID"] call ALIVE_fnc_hashGet;
                        private _nodes = [_x, "nodes"] call ALIVE_fnc_hashGet;
                        private _buildings = [_forEachIndex, _nodes] call _ambResolveBuildings;
                        {
                            if (random 1 < _poultryChance) then {
                                private _basePos = _x getRelPos [3 + random 8, random 360];
                                private _animalClass = selectRandom _poultryPool;
                                private _groupSize = 1 + floor (random (1 + _ambientAnimalAmount * 2));
                                [_clusterID, [_basePos, _animalClass, _groupSize, [], "poultry"]] call _fnc_registerAnimalGroup;
                                _countPoultry = _countPoultry + _groupSize;
                            };
                        } forEach _buildings;
                    } forEach _clusters;
                };

                // ---- Herd animals in fields outside the cluster ----
                // Spawn anywhere outside the cluster footprint (town,
                // military site, industrial area) - the geometric
                // "outside cluster_size" check is sufficient because
                // a cluster's `size` IS the radius the placer treats
                // as that location's built-up area. Fields, hill
                // sides, open country: all valid. The only per-
                // position filter is surfaceIsWater (don't spawn
                // sheep in the sea). No building-proximity filter -
                // a stray fence or shed in open country is fine.
                if (count _herdPool > 0) then {
                    private _herdsTried = 0;
                    private _herdsPlaced = 0;
                    {
                        _logic setVariable ["startupStage", ["placing herds", _forEachIndex + 1, count _clusters]];
                        private _clusterID = [_x, "clusterID"] call ALIVE_fnc_hashGet;
                        private _center = [_x, "center"] call ALIVE_fnc_hashGet;
                        private _clusterSize = [_x, "size"] call ALIVE_fnc_hashGet;
                        if (isNil "_clusterSize" || {_clusterSize isEqualType ""}) then { _clusterSize = 200 };

                        // Per-cluster herd count, fully scaled by amount so
                        // LOW is genuinely "few" (#891). Previous math
                        // forced 1 herd per cluster at any non-zero tier
                        // with a fixed 2-5 group size, which produced 100s
                        // of animals across many clusters even at LOW.
                        //   LOW    (0.2): 0..1 herds (20% chance per cluster)
                        //   MEDIUM (0.6): 1..2 herds (60% bonus chance)
                        //   HIGH   (1.0): 3..7 herds
                        private _herdBase = floor (_ambientAnimalAmount * 2);
                        private _herdChance = if (random 1 < _ambientAnimalAmount) then {1} else {0};
                        private _herdBonus = floor (random (_ambientAnimalAmount * _ambientAnimalAmount * 5));
                        private _herdCount = _herdBase + _herdChance + _herdBonus;

                        for "_h" from 1 to _herdCount do {
                            _herdsTried = _herdsTried + 1;

                            // Spawn radius: cluster_size + 50 to
                            // cluster_size + 350. Wider band than
                            // before so terrain that has a long
                            // approach (ridge / valley) gets at least
                            // some open ground in the sample range.
                            // 10 attempts to dodge water; first one
                            // usually wins on land terrains.
                            private _herdPos = [];
                            for "_a" from 1 to 10 do {
                                private _candidate = _center getPos [_clusterSize + 50 + random 300, random 360];
                                if !(surfaceIsWater _candidate) exitWith {
                                    _herdPos = _candidate;
                                };
                            };

                            if !(_herdPos isEqualTo []) then {
                                private _animalClass = selectRandom _herdPool;
                                // Group size tier-scaled per #891. Herds
                                // still read larger than poultry but LOW
                                // produces small flocks instead of full
                                // 2-5 ones at every tier.
                                //   LOW    (0.2): 1-2 / herd
                                //   MEDIUM (0.6): 2-3 / herd
                                //   HIGH   (1.0): 2-5 / herd
                                private _groupSize = 1 + floor (random (1 + _ambientAnimalAmount * 4));
                                [_clusterID, [_herdPos, _animalClass, _groupSize, [], "herd"]] call _fnc_registerAnimalGroup;
                                _countHerd = _countHerd + _groupSize;
                                _herdsPlaced = _herdsPlaced + 1;

                                // Debug map marker at each herd spawn so the
                                // mission-maker can find them via the Eden /
                                // mission map. Server-created markers are
                                // global. Markers stay around for the
                                // session - cheap visualisation aid that's
                                // only created when module debug is on.
                                if (_debug) then {
                                    private _markerName = format ["ALIVE_AMBCP_herd_%1_%2", floor diag_tickTime * 1000, _herdsPlaced];
                                    createMarker [_markerName, _herdPos];
                                    _markerName setMarkerType "mil_triangle_noShadow";
                                    _markerName setMarkerColor "ColorCIV";
                                    _markerName setMarkerText format ["Animals: %1 %2", _groupSize, _animalClass];
                                };
                            };
                        };
                    } forEach _clusters;

                    if (_debug) then {
                        ["AMBCP - Herds: tried %1 placed %2 across %3 clusters", _herdsTried, _herdsPlaced, count _clusters] call ALiVE_fnc_dump;
                    };
                };

                if (_debug) then {
                    ["AMBCP - Placed %1 ambient animals (poultry: %2, herds: %3, amount: %4)", _countPoultry + _countHerd, _countPoultry, _countHerd, _ambientAnimalAmount] call ALiVE_fnc_dump;
                };
            };

            // Place ambient civilians

            // Public (scope 2) classes only, for these civilian factions: their
            // scope 1 Man classes are internal ones, and spawning them threw
            // errors (issue #522, the BI population module's CIV_F side 7 units).
            // Kept as a defensive guard.
            private _minScope = 1;
            if (_factions findIf {_x in ["CIV_F","C_VIET","SPE_CIV"]} > -1) then {_minScope = 2};

            private _civClasses = [0,_factions,"Man",false,_minScope] call ALiVE_fnc_findVehicleType;

            private _countCivilianUnits = 0;

            //["CIV Classes: %1",_civClasses] call ALIVE_fnc_dump;

            _civClasses = _civClasses - ALIVE_PLACEMENT_UNITBLACKLIST;

            //["CIV Classes: %1",_civClasses] call ALIVE_fnc_dump;

            if(count _civClasses > 0) then {

                // Choose the buildings that get a civilian first, so the caps can be applied before anyone
                // is created: each building's roll as before, then a random pick down to the per-town cap,
                // then a random pick across all towns down to the module cap, so no town is favoured.
                private _spawnChance = 0.25 * _placementMultiplier;
                private _ambChosen = _clusters apply { [] };
                // A town's buildings are found a node at a time in the per-frame job, as the parked vehicles' are.
                // Found in one scheduled loop, a town per turn, this took 76 s of the 80 s start-up on Altis.
                // A town's index starts it (its nodes go in next, or its buildings straight away when the
                // parked vehicles already found them); the next index, or -1 at the end, makes its picks.
                private _townBuildings = [];
                private _chooseTown = -1;
                private _fnc_chooseOne = {
                    if (_this isEqualType 0) exitWith {
                        if (_chooseTown >= 0) then {
                            private _picked = _townBuildings select { random 1 < _spawnChance };
                            if (_maxCiviliansPerTown > 0 && {count _picked > _maxCiviliansPerTown}) then {
                                _picked = (_picked call BIS_fnc_arrayShuffle) select [0, _maxCiviliansPerTown];
                            };
                            _ambChosen set [_chooseTown, _picked];
                        };
                        _chooseTown = _this;
                        if (_this < 0) exitWith {};
                        _logic setVariable ["startupStage", ["choosing the civilians' buildings", _this + 1, count _clusters]];
                        private _cached = _ambBuildingsByCluster select _this;
                        if (isNil "_cached") then {
                            _townBuildings = [];
                            _ambBuildingsByCluster set [_this, _townBuildings];
                            private _isCustom = (([_clusters select _this, "clusterID", ""] call ALIVE_fnc_hashGet) find "CUSTOM_CIV_") == 0;
                            _tbItems insert [_tbI, ([_clusters select _this, "nodes"] call ALIVE_fnc_hashGet) apply { [_x, _isCustom] }];
                        } else {
                            _townBuildings = _cached;
                        };
                    };
                    // a node still to be checked
                    params ["_node", "_isCustom"];
                    if ([[_node], _civilianPopulationBuildingTypes, _isCustom] call ALIVE_fnc_AMBCPFindHomes isNotEqualTo []) then {
                        _townBuildings pushBack _node;
                    };
                };
                private _chooseItems = [];
                { _chooseItems pushBack _forEachIndex } forEach _clusters;
                _chooseItems pushBack -1;
                [_chooseItems, _fnc_chooseOne, ["_logic", "_clusters", "_ambBuildingsByCluster", "_civilianPopulationBuildingTypes",
                    "_townBuildings", "_chooseTown", "_ambChosen", "_spawnChance", "_maxCiviliansPerTown"]] call _fnc_timeBoxed;
                private _countChosen = 0;
                { _countChosen = _countChosen + count _x } forEach _ambChosen;
                if (_maxCivilians > 0 && {_countChosen > _maxCivilians}) then {
                    private _all = [];
                    { private _i = _forEachIndex; { _all pushBack [_i, _x] } forEach _x } forEach _ambChosen;
                    _all = (_all call BIS_fnc_arrayShuffle) select [0, _maxCivilians];
                    _ambChosen = _ambChosen apply { [] };
                    { (_ambChosen select (_x select 0)) pushBack (_x select 1) } forEach _all;
                };
                if (_maxCivilians > 0 || {_maxCiviliansPerTown > 0}) then {
                    ["AMBCP %1 - Civilian caps: module %2, per town %3; %4 buildings chosen before the caps", _factions, _maxCivilians, _maxCiviliansPerTown, _countChosen] call ALiVE_fnc_dump;
                };

                private _ambientCivilianRoles = [ALIVE_civilianPopulationSystem, "ambientCivilianRoles",[]] call ALiVE_fnc_HashGet;
                private _clusterAgents = [];
                private _clusterID = "";
                // the roles still free in this town: each one once per town (#1247)
                private _rolesLeft = [];

                    private _fnc_civOne = {
                        // a town's index: the town before is registered, then its chosen buildings go in next.
                        // -1 ends the list and registers the last town. A scheduled call per town waited its turn.
                        if (_this isEqualType 0) exitWith {
                            // Publish completed agents per cluster; IDs were allocated during creation.
                            if (_clusterAgents isNotEqualTo []) then {
                                [ALIVE_agentHandler, "registerAgents", _clusterAgents] call ALIVE_fnc_agentHandler;
                            };
                            _clusterAgents = [];
                            if (_this < 0) exitWith {};
                            _logic setVariable ["startupStage", ["placing civilians", _this + 1, count _clusters]];
                            _clusterID = [_clusters select _this, "clusterID"] call ALIVE_fnc_hashGet;
                            _rolesLeft = (+_ambientCivilianRoles) call BIS_fnc_arrayShuffle;
                            _tbItems insert [_tbI, _ambChosen select _this];
                        };

                        private _building = _this;

                        private _unitClass = selectRandom _civClasses;
                        _tbWhat = format ["placing %1 in %2", _unitClass, typeOf _building];
                        private _agentID = format["agent_%1",[ALIVE_agentHandler, "getNextInsertID"] call ALIVE_fnc_agentHandler];

                        private _buildingPositions = [getPosATL _building,15] call ALIVE_fnc_findIndoorHousePositions;
                        // No indoor position nearby: the building's centre is inside its walls on almost every
                        // building (2,626 of 2,639 on Malden), so the civilian stood in the middle of it. Use the
                        // building's own exit, or failing that a spot just outside its footprint.
                        private _buildingPosition = if (count _buildingPositions > 0) then {selectRandom _buildingPositions} else {
                            private _exit = _building buildingExit 0;
                            if !(_exit isEqualTo [0,0,0]) then { ASLToATL (AGLToASL _exit) } else {
                                (boundingBoxReal _building) params ["_bbMin", "_bbMax"];
                                private _out = (((_bbMax select 0) - (_bbMin select 0)) max ((_bbMax select 1) - (_bbMin select 1))) / 2 + 2;
                                private _spot = _building getPos [_out, getDir _building + 180];
                                _spot set [2, 0];
                                _spot
                            };
                        };

                        private _agent = [nil, "create"] call ALIVE_fnc_civilianAgent;
                        [_agent, "init"] call ALIVE_fnc_civilianAgent;
                        // These setters only store their string values; their return values are unused.
                        // Use stable per-key setters to avoid any hashSetMany payload parsing edge cases.
                        [_agent, "agentID", _agentID] call ALIVE_fnc_civilianAgent;
                        [_agent, "agentClass", _unitClass] call ALIVE_fnc_civilianAgent;
                        [_agent, "side", _side] call ALIVE_fnc_civilianAgent;
                        private _unitFaction = getText (configFile >> "CfgVehicles" >> _unitClass >> "faction");
                        if !(_unitFaction in _factions) then { _unitFaction = _faction };
                        [_agent, "faction", _unitFaction] call ALIVE_fnc_civilianAgent;
                        [_agent, "homeCluster", _clusterID] call ALIVE_fnc_civilianAgent;
                        // Preserve position normalization and the position setter's debug refresh.
                        [_agent, "position", _buildingPosition] call ALIVE_fnc_civilianAgent;
                        [_agent, "homePosition", _buildingPosition] call ALIVE_fnc_civilianAgent;
                        // The Civilian Population module's Hostility is where civilians start (A. Ares on Discord, 19 Oct:
                        // it used to be a floor under them all): the least-liked side's figure, from which they calm
                        // towards the resting 30 over time unless given cause. Low and Medium (0, 30) change nothing.
                        if (!isNil "ALIVE_civilianHostility") then {
                            private _start = 0;
                            { if (_x isEqualType 0) then { _start = _start max _x } } forEach (ALIVE_civilianHostility select 2);
                            if (_start > 30) then { [_agent, "posture", _start min 100] call ALIVE_fnc_hashSet };
                        };

                        // Add persistent name to civ. Defensive path:
                        // genericNames may be defined as either text (class
                        // name pointing to CfgWorlds >> GenericNames) or as
                        // an array (some third-party unit configs); handle
                        // both. Also guard against missing GenericNames
                        // sub-config or empty FirstNames / LastNames lists
                        // so non-conforming factions don't silently assign
                        // empty names.
                        private _genNamesProperty = configFile >> "CfgVehicles" >> _unitClass >> "genericNames";
                        private _genName = "";
                        if (isText _genNamesProperty) then {
                            _genName = getText _genNamesProperty;
                        };
                        if (isArray _genNamesProperty) then {
                            _genName = (getArray _genNamesProperty) param [0, ""];
                        };

                        private _firstName = "";
                        private _lastName = "";
                        private _genNamesCfg = configFile >> "CfgWorlds" >> "GenericNames" >> _genName;
                        if (isClass _genNamesCfg) then {
                            private _firstNamesCfg = _genNamesCfg >> "FirstNames";
                            private _lastNamesCfg = _genNamesCfg >> "LastNames";
                            if (count _firstNamesCfg > 0) then {
                                _firstName = getText (_firstNamesCfg select floor random count _firstNamesCfg);
                            };
                            if (count _lastNamesCfg > 0) then {
                                _lastName = getText (_lastNamesCfg select floor random count _lastNamesCfg);
                            };
                        };

                        [_agent, "firstName", _firstName] call ALIVE_fnc_civilianAgent;
                        [_agent, "lastName", _lastName] call ALIVE_fnc_civilianAgent;

                        // One of each role per town at most. Every civilian had an even chance of a random role, so a
                        // busy town of 20 had about ten mayors, elders and priests between them (#1247)
                        if (_rolesLeft isNotEqualTo [] && {random 1 > 0.5}) then {
                            [_agent, _rolesLeft deleteAt 0, true] call ALIVE_fnc_HashSet;
                        };

                        [_agent] call ALIVE_fnc_selectCivilianCommand;

                        _clusterAgents pushBack _agent;

                        _countCivilianUnits = _countCivilianUnits + 1;

                    };
                private _towns = [];
                { _towns pushBack _forEachIndex } forEach _clusters;
                _towns pushBack -1;
                [_towns, _fnc_civOne, ["_civClasses", "_side", "_factions", "_faction", "_clusterID",
                    "_ambientCivilianRoles", "_rolesLeft", "_clusterAgents", "_countCivilianUnits", "_logic", "_clusters", "_ambChosen"]] call _fnc_timeBoxed;
            };

            ["AMBCP %1 - Ambient land vehicles placed: %2",_ambientVehicleFactions,_countLandUnits] call ALiVE_fnc_dump;
            ["AMBCP %1 - Ambient civilian units placed: %2",_factions,_countCivilianUnits] call ALiVE_fnc_dump;
            ["AMBCP %1 - Placement worked in blocks of at most %2 ms (longest: %3); lowest server fps while placing %4%5",
                _factions, round ((_blockLongest select 0) * 1000), _blockLongest select 1, round _fpsLowest,
                ["", format ["; the slowest single step took %1 ms (%2, %3) in frame %4 at mission time %5, server fps %6", round ((_itemSlowest select 0) * 1000), _itemSlowest select 1, _itemSlowest select 2,
                    _itemSlowest select 3, (_itemSlowest select 4) toFixed 3, round (_itemSlowest select 5)]] select ((_itemSlowest select 0) > 0.05)] call ALiVE_fnc_dump;

            // DEBUG -------------------------------------------------------------------------------------
            if(_debug) then {
                ["AMBCP - Placement completed"] call ALiVE_fnc_dump;
                ["----------------------------------------------------------------------------------------"] call ALIVE_fnc_dump;
            };
            // DEBUG -------------------------------------------------------------------------------------

            _logic setVariable ["startupStage", ["caching vehicle types", 0, 0]];
            [_factions + _ambientVehicleFactions] call ALiVE_fnc_initFindVehicleTypeCache;

            // set module as started
            _logic setVariable ["startupComplete", true];

        };

    };

};

TRACE_1("AMBCP - output",_result);

_result;
