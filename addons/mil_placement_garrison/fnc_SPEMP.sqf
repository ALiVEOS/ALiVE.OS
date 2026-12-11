//#define DEBUG_MPDE_FULL
#include "\x\alive\addons\mil_placement_garrison\script_component.hpp"
SCRIPT(SPEMP);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_SPEMP
Description:
SPE Military objectives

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
[_logic, "faction", "OPF_F"] call ALiVE_fnc_SPEMP;

See Also:
- <ALIVE_fnc_SPEMPInit>

Author:
ARJay
Jman
---------------------------------------------------------------------------- */

#define SUPERCLASS                      ALIVE_fnc_baseClass
#define MAINCLASS                       ALIVE_fnc_SPEMP
#define MTEMPLATE                       "ALiVE_SPEMP_%1"
#define DEFAULT_FACTION                 QUOTE(SPE_US_ARMY)
#define DEFAULT_SIZE                    "50"
#define DEFAULT_PRIORITY                "50"
#define DEFAULT_OBJECTIVES              []
#define DEFAULT_BEHAVIOUR_TYPE          QUOTE(AWARE)

TRACE_1("SPEMP - input",_this);

params [
    ["_logic", objNull, [objNull]],
    ["_operation", "", [""]],
    ["_args", objNull, [objNull,[],"",0,true,false]]
];

private _result = true;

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

    case "speInfantryClass": {
        // empty, as the editor leaves it: "0" was looked up as a group class
        _result = [_logic,_operation,_args,""] call ALIVE_fnc_OOsimpleOperation;
    };
    
    case "speInfantryBehaviour": {
        _result = [_logic,_operation,_args,DEFAULT_BEHAVIOUR_TYPE,["AWARE","COMBAT","STEALTH","SAFE","CARELESS"]] call ALIVE_fnc_OOsimpleOperation;
    };
        
    case "speVehicleClass": {
        // empty, as the editor leaves it: "0" was looked up as a vehicle class
        _result = [_logic,_operation,_args,""] call ALIVE_fnc_OOsimpleOperation;
    };
    
    case "speVehicleEmpty": {
        if (typeName _args == "BOOL") then {
            _logic setVariable ["speVehicleEmpty", _args];
        } else {
            _args = _logic getVariable ["speVehicleEmpty", false];
        };

        if (typeName _args == "STRING") then {
            if (_args == "true") then {
                _args = true;
            }
            else {
                _args = false;
            };

            _logic setVariable ["speVehicleEmpty", _args];
        };

        ASSERT_TRUE(typeName _args == "BOOL",str _args);

        _result = _args;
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
        // What the module was given, before a faction that isn't loaded is swapped for the default.
        private _asked = if (_args isEqualType "") then {_args} else {_logic getVariable ["faction", ""]};
        private _loadedFactions = [] call ALiVE_fnc_configGetFactions;
        _result = [_logic,_operation,_args,DEFAULT_FACTION,_loadedFactions] call ALIVE_fnc_OOsimpleOperation;

        if !(_args isEqualType "") then {
            private _compiledFaction = [_logic] call ALiVE_fnc_factionCompilerResolveForModule;
            if !(_compiledFaction isEqualTo "") then {
                _result = _compiledFaction;
            };
        };

        // A faction that isn't loaded (a mod taken out, say) becomes the default without a word,
        // and the default here is Spearhead 1944's, which may not be loaded either. Said once
        // per module.
        if (_result == DEFAULT_FACTION && {!(_logic getVariable ["ALiVE_SPEMP_factionWarned", false])}) then {
            private _askedOther = _asked isEqualType "" && {_asked != ""} && {_asked != DEFAULT_FACTION};
            if !(DEFAULT_FACTION in _loadedFactions) then {
                _logic setVariable ["ALiVE_SPEMP_factionWarned", true];
                if (_askedOther) then {
                    ["SPEMP - Force Faction %1 is not loaded, and nor is %2, the Spearhead 1944 faction it falls back to", _asked, DEFAULT_FACTION] call ALiVE_fnc_dump;
                } else {
                    ["SPEMP - Force Faction %1 comes with Spearhead 1944, which is not loaded", DEFAULT_FACTION] call ALiVE_fnc_dump;
                };
            } else {
                if (_askedOther) then {
                    _logic setVariable ["ALiVE_SPEMP_factionWarned", true];
                    ["%1 - Force Faction %2 is not loaded, so this module uses %3 instead", "SPEMP", _asked, DEFAULT_FACTION] call ALiVE_fnc_dump;
                };
            };
        };
    };

    case "size": {
        _result = [_logic,_operation,_args,DEFAULT_SIZE] call ALIVE_fnc_OOsimpleOperation;
    };

    case "priority": {
        _result = [_logic,_operation,_args,DEFAULT_PRIORITY] call ALIVE_fnc_OOsimpleOperation;
    };

    case "objectives": {
        _result = [_logic,_operation,_args,DEFAULT_OBJECTIVES] call ALIVE_fnc_OOsimpleOperation;
    };

    case "allowPlayerTasking": {
        if (typeName _args == "BOOL") then {
            _logic setVariable ["allowPlayerTasking", _args];
        } else {
            _args = _logic getVariable ["allowPlayerTasking", true];
        };

        if (typeName _args == "STRING") then {
            if (_args == "true") then {
                _args = true;
            }
            else {
                _args = false;
            };

            _logic setVariable ["allowPlayerTasking", _args];
        };

        ASSERT_TRUE(typeName _args == "BOOL",str _args);

        _result = _args;
    };

    // Main process
    case "init": {

        if (isServer) then {
            // if server, initialise module game logic
            _logic setVariable ["super", SUPERCLASS];
            _logic setVariable ["class", MAINCLASS];
            _logic setVariable ["moduleType", "ALIVE_SPEMP"];
            _logic setVariable ["startupComplete", false];

            TRACE_1("After module init",_logic);

            if !(["ALiVE_sys_profile"] call ALiVE_fnc_isModuleAvailable) exitwith {
                ["Profile System module not placed! Exiting..."] call ALiVE_fnc_DumpR;
                _logic setVariable ["startupComplete", true];
            };

            waituntil {!(isnil "ALiVE_ProfileHandler") && {[ALiVE_ProfileSystem,"startupComplete",false] call ALIVE_fnc_hashGet}};

            [_logic,"start"] call MAINCLASS;
        };

    };

    case "start": {

        if (isServer) then {

            private _debug = [_logic, "debug"] call MAINCLASS;

            // DEBUG -------------------------------------------------------------------------------------
            if(_debug) then {
                ["----------------------------------------------------------------------------------------"] call ALIVE_fnc_dump;
                ["SPEMP - Startup"] call ALiVE_fnc_dump;
                [true] call ALIVE_fnc_timer;
            };
            // DEBUG -------------------------------------------------------------------------------------

            if (isNil "ALIVE_clustersMilCustom") then {
                ALIVE_clustersMilCustom = [] call ALIVE_fnc_hashCreate;
            };

            // instantiate static vehicle position data
            if(isNil "ALIVE_groupConfig") then {
                [] call ALIVE_fnc_groupGenerateConfigData;
            };

            // all SPEMP modules execute at the same time
            // ALIVE_groupConfig is created, but not 100% filled
            // before the rest of the modules start creating their profiles

            waitUntil {!isnil "ALiVE_GROUP_CONFIG_DATA_GENERATED"};

            [_logic, "placement"] call MAINCLASS;
        };

    };

    // Placement
    case "placement": {

        if (isServer) then {

            private _debug = [_logic, "debug"] call MAINCLASS;

            // DEBUG -------------------------------------------------------------------------------------
            if(_debug) then {
                ["----------------------------------------------------------------------------------------"] call ALIVE_fnc_dump;
                ["SPEMP - Placement"] call ALiVE_fnc_dump;
                [true] call ALIVE_fnc_timer;
            };
            // DEBUG -------------------------------------------------------------------------------------

            private _onEachSpawn = [_logic, "onEachSpawn"] call MAINCLASS;
            private _onEachSpawnOnce = [_logic, "onEachSpawnOnce"] call MAINCLASS;

            // A class typed with quotes or spaces round it ("LOP_BH_RifleSquad", Spicy2002 on Discord) matched nothing and
            // the module placed no one: the quotes and spaces are taken off both ends before the name is looked up
            private _fnc_cleanClass = {
                private _a = toArray (format ["%1", _this]);
                private _strip = [32, 9, 34, 39];
                while {_a isNotEqualTo [] && {(_a select 0) in _strip}} do { _a deleteAt 0 };
                while {_a isNotEqualTo [] && {(_a select (count _a - 1)) in _strip}} do { _a deleteAt (count _a - 1) };
                toString _a
            };
            private _infantryClass = ([_logic, "speInfantryClass"] call MAINCLASS) call _fnc_cleanClass;
            private _aiBehaviour = [_logic, "speInfantryBehaviour"] call MAINCLASS;
            private _vehicleClass = ([_logic, "speVehicleClass"] call MAINCLASS) call _fnc_cleanClass;
            // a vehicle class the game doesn't have is said once in the RPT, debug or not, and nothing is spawned for it
            if (_vehicleClass != "" && {!isClass (configFile >> "CfgVehicles" >> _vehicleClass)}) then {
                ["Military Garrison at %1: there is no vehicle class called %2, so no vehicle was placed", mapGridPosition _logic, _vehicleClass] call ALiVE_fnc_dump;
                _vehicleClass = "";
            };
            private _faction = [_logic, "faction"] call MAINCLASS;
            private _size = [_logic, "size"] call MAINCLASS;

            if(typeName _size == "STRING") then {
                _size = parseNumber _size;
            };

            private _priority = [_logic, "priority"] call MAINCLASS;

            if(typeName _priority == "STRING") then {
                _priority = parseNumber _priority;
            };

            private _factionConfig = _faction call ALiVE_fnc_configGetFactionClass;
            private _factionSideNumber = _faction call ALiVE_fnc_placementSideNumber;
            private _side = _factionSideNumber call ALIVE_fnc_sideNumberToText;
						private _sideObject = [_side] call ALIVE_fnc_sideTextToObject;
            private _countProfiles = 0;
            private _position = position _logic;
            // position is measured from the surface underneath, so a module placed on a roof
            // reports zero and the height is lost before anything is created. Everything
            // downstream then puts the unit on the terrain, inside the building. Take the
            // height above terrain instead, which is what the profile system stores.
            _position set [2, (getPosATL _logic) select 2];
            private _direction =  getDir _logic;
            private _allowPlayerTasking = [_logic, "allowPlayerTasking"] call MAINCLASS;
            private _speVehicleEmpty = [_logic, "speVehicleEmpty"] call MAINCLASS; 

            // Load static data
            call ALiVE_fnc_staticDataHandler;

            // DEBUG -------------------------------------------------------------------------------------
            if(_debug) then {
                ["SPEMP - Size: %1 Priority: %2",_size,_priority] call ALiVE_fnc_dump;
                ["SPEMP - SideNum: %1 Side: %2 Faction: %3",_factionSideNumber,_side,_faction] call ALiVE_fnc_dump;
                ["SPEMP Allow player tasking: %1", _allowPlayerTasking] call ALiVE_fnc_dump;
            };
            // DEBUG -------------------------------------------------------------------------------------

            if (_allowPlayerTasking) then {
	            // assign the objective to OPCOMS
	            private _objectiveName = format["CUSTOM_%1",floor((_position select 0) + (_position select 1))];
	            // Modules whose coordinates add up to the same whole number share that key. They're told
	            // apart by where they stand, west to east and then south to north, so each gets the same
	            // key every session whatever order they start in: the first keeps the key as it always
	            // was and the next gets _2, and so on. The counter below still catches anything left over.
	            private _keyModules = (allMissionObjects "ALiVE_mil_placement_custom") + (allMissionObjects "ALiVE_mil_placement_spe") + (allMissionObjects "ALiVE_mil_placement_garrison"); _keyModules = _keyModules arrayIntersect _keyModules;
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
	                if ([ALIVE_clustersMilCustom, _objectiveName] call CBA_fnc_hashHasKey) then {
	                    private _baseName = _objectiveName;
	                    private _suffix = 2;
	                    while {[ALIVE_clustersMilCustom, format ["%1_%2", _baseName, _suffix]] call CBA_fnc_hashHasKey} do { _suffix = _suffix + 1 };
	                    _objectiveName = format ["%1_%2", _baseName, _suffix];
	                };
	                [ALIVE_clustersMilCustom, _objectiveName, _cluster] call ALIVE_fnc_hashSet;
	            };
	            [_cluster,"nodes", (nearestObjects [_position,["static"],_size])] call ALIVE_fnc_hashSet;
	            [_cluster,"clusterID", _objectiveName] call ALIVE_fnc_hashSet;
	            [_cluster,"center", _position] call ALIVE_fnc_hashSet;
	            [_cluster,"size", _size] call ALIVE_fnc_hashSet;
	            [_cluster,"type", "MIL"] call ALIVE_fnc_hashSet;
	            [_cluster,"priority", _priority] call ALIVE_fnc_hashSet;
	            [_cluster,"allowPlayerTasking", _allowPlayerTasking] call ALIVE_fnc_hashSet;
	            [_cluster,"debug", _debug] call ALIVE_fnc_cluster;
	            [_logic, "objectives", [_cluster]] call MAINCLASS;
	            [ALIVE_clustersMilCustom, _objectiveName, _cluster] call ALIVE_fnc_hashSet;
	            
            // DEBUG -------------------------------------------------------------------------------------
            if(_debug) then {
                ["SPEMP Added objective %1 to player tasking!", _objectiveName] call ALiVE_fnc_dump;
            };
            // DEBUG -------------------------------------------------------------------------------------  
            };

            if(ALIVE_loadProfilesPersistent) exitWith {

                // DEBUG -------------------------------------------------------------------------------------
                if(_debug) then { ["SPEMP - Profiles are persistent, no creation of profiles"] call ALiVE_fnc_dump; };
                // DEBUG -------------------------------------------------------------------------------------

                // set module as started
                _logic setVariable ["startupComplete", true];

            };



				  // Spawn vehicle START
           if (_vehicleClass != "") then {
           	
	            // DEBUG -------------------------------------------------------------------------------------
	            if(_debug) then {
	            	  ["SPEMP [%1] - Force creation ",_faction] call ALiVE_fnc_dump;
                  ["SPEMP Vehicle Class: %1", _vehicleClass] call ALiVE_fnc_dump;
	            	  ["SPEMP - Module Position: %1, Module Direction: %2", _position, _direction] call ALiVE_fnc_dump;
	            };
	            // DEBUG -------------------------------------------------------------------------------------
	            if (!_speVehicleEmpty) then {
 								private _countCrewed = 0;
 								// _position set [2, _direction];
	     					// Busy, like the garrison infantry below, so the AI Commander leaves the
	     					// vehicle guarding its objective instead of taking it for an attack.
	     					_profiledCrewed = [_vehicleClass, _side, _faction, "CAPTAIN", _position, _direction, true, _faction, false, true, [], [], true] call ALIVE_fnc_createProfilesCrewedVehicle;

	     					// The On unit spawn scripts are read for this module but were only ever
	     					// passed on the infantry path, so setting a Vehicle Classname threw them
	     					// away without a word. Both creators answer [entity, vehicle] and only an
	     					// entity profile carries them, so they go on the crew. (#1040)
	     					if (!isNil "_profiledCrewed" && {_profiledCrewed isEqualType []} && {count _profiledCrewed > 0}) then {
	     					    [_profiledCrewed select 0, "onEachSpawn", _onEachSpawn] call ALIVE_fnc_profileEntity;
	     					    [_profiledCrewed select 0, "onEachSpawnOnce", _onEachSpawnOnce] call ALIVE_fnc_profileEntity;
	     					    // Pinned as well, as Military Placement's composition garrisons are: the AI
	     					    // Commander checks the pin, not busy, when it sends the nearest forces at an enemy.
	     					    private _pid = [_profiledCrewed select 0, "profileID", ""] call ALiVE_fnc_HashGet;
	     					    if (_pid != "") then {
	     					        if (isNil "ALIVE_profileStationary") then { ALIVE_profileStationary = [] call ALIVE_fnc_hashCreate; };
	     					        [ALIVE_profileStationary, _pid, true] call ALIVE_fnc_hashSet; if (isNil "ALIVE_profileStationaryBy") then { ALIVE_profileStationaryBy = [] call ALIVE_fnc_hashCreate }; [ALIVE_profileStationaryBy, _pid, "garrison"] call ALIVE_fnc_hashSet;
	     					    };
	     					};
	              _countCrewed = _countCrewed +1; 
                _countProfiles = _countCrewed;
                       
					     // DEBUG -------------------------------------------------------------------------------------
					     if(_debug) then {
					       ["SPEMP - Vehicle %1 created with crew at position: %2",  _vehicleClass, _position] call ALiVE_fnc_dump;
					       ["SPEMP - Total Crewed Profiles Created: %1", _countCrewed] call ALiVE_fnc_dump;
					     };
					     // DEBUG -------------------------------------------------------------------------------------
					    } else {
 								private _countUnCrewed = 0;
 								// _position set [2, _direction];
	     					// Busy, as the crewed one above.
	     					_profiledUnCrewed = [_vehicleClass, _side, _faction, _position, _direction, true, _faction, false, true, [], [], true] call ALIVE_fnc_createProfilesUnCrewedVehicle;

	     					// The On unit spawn scripts are read for this module but were only ever
	     					// passed on the infantry path, so setting a Vehicle Classname threw them
	     					// away without a word. Both creators answer [entity, vehicle] and only an
	     					// entity profile carries them, so they go on the crew. (#1040)
	     					if (!isNil "_profiledUnCrewed" && {_profiledUnCrewed isEqualType []} && {count _profiledUnCrewed > 0}) then {
	     					    [_profiledUnCrewed select 0, "onEachSpawn", _onEachSpawn] call ALIVE_fnc_profileEntity;
	     					    [_profiledUnCrewed select 0, "onEachSpawnOnce", _onEachSpawnOnce] call ALIVE_fnc_profileEntity;
	     					    // Pinned as well, as Military Placement's composition garrisons are: the AI
	     					    // Commander checks the pin, not busy, when it sends the nearest forces at an enemy.
	     					    private _pid = [_profiledUnCrewed select 0, "profileID", ""] call ALiVE_fnc_HashGet;
	     					    if (_pid != "") then {
	     					        if (isNil "ALIVE_profileStationary") then { ALIVE_profileStationary = [] call ALIVE_fnc_hashCreate; };
	     					        [ALIVE_profileStationary, _pid, true] call ALIVE_fnc_hashSet; if (isNil "ALIVE_profileStationaryBy") then { ALIVE_profileStationaryBy = [] call ALIVE_fnc_hashCreate }; [ALIVE_profileStationaryBy, _pid, "garrison"] call ALIVE_fnc_hashSet;
	     					    };
	     					};
	              _countUnCrewed = _countUnCrewed +1; 
                _countProfiles = _countUnCrewed;
                       
					     // DEBUG -------------------------------------------------------------------------------------
					     if(_debug) then {
					       ["SPEMP - Vehicle %1 created without crew at position: %2",  _vehicleClass, _position] call ALiVE_fnc_dump;
					       ["SPEMP - Total Uncrewed Profiles Created: %1", _countUnCrewed] call ALiVE_fnc_dump;
					     };
					     // DEBUG -------------------------------------------------------------------------------------
					    };
	         };
					// Spawn vehicle END
								

          // Spawn the Infantry
					if (_vehicleClass == "") then {
            // DEBUG -------------------------------------------------------------------------------------
            if(_debug) then {
                ["SPEMP [%1] - Force creation ", _faction] call ALiVE_fnc_dump;
                ["SPEMP Infantry Class: %1", _infantryClass] call ALiVE_fnc_dump;
                ["SPEMP Infantry Class typeName: %1", typeName _infantryClass] call ALiVE_fnc_dump;
            };
            // DEBUG -------------------------------------------------------------------------------------


            // Assign groups
            private _groups = [];
            private _infantryGroups = [];

  					 if (_infantryClass != "") then {
  					 	
  					    private _group = [_faction, _infantryClass] call ALIVE_fnc_configGetGroup;
		            // DEBUG -------------------------------------------------------------------------------------
		            if(_debug) then {
		                ["SPEMP Got Defined Infantry Group: %1", _group] call ALiVE_fnc_dump;
		                // A class that matched nothing comes back as an empty array rather than a
		                // config entry, and asking an array for its config name throws. The guard
		                // below already knows that; this line did not, so a group name that could
		                // not be found took the whole module down before it reported itself
		                // finished, which left the startup screen with nothing to wait for.
		                if (count _group > 0) then {
		                    ["SPEMP Group Name: %1", configName _group] call ALiVE_fnc_dump;
		                };
		            };
		            // A name this lookup cannot place is not necessarily a wrong one. It builds its
		            // key from the faction exactly as the module has it, and a number of factions
		            // file their groups in the config under a different name than the faction they
		            // belong to, so a good name comes back empty for those. Handing it on rather
		            // than dropping it here lets the spawn below decide, because that does resolve
		            // the faction properly. Whether the name was really wrong is judged by what
		            // comes back from it, further down.
		            // DEBUG ------------------------------------------------------------------------------------- 	
	             if(count _group > 0) then {
	                _infantryGroups pushback configName _group;
	             } else {
	                _infantryGroups pushback _infantryClass;
	             };
  					 } else {
  					    private _group = ["Infantry",_faction] call ALIVE_fnc_configGetRandomGroup;
		            // DEBUG -------------------------------------------------------------------------------------
		            if(_debug) then {
		                ["SPEMP Got Random Infantry Group: %1",_group] call ALiVE_fnc_dump;

		            };
		            // DEBUG ------------------------------------------------------------------------------------- 	
	             if!(_group == "FALSE") then {
	                _infantryGroups pushback _group;
	             };
  					 };
  					
            _groups append _infantryGroups;

            _infantryGroups = _infantryGroups - ALiVE_PLACEMENT_GROUPBLACKLIST;
            _groups = _groups - ALiVE_PLACEMENT_GROUPBLACKLIST;

            // DEBUG -------------------------------------------------------------------------------------
            if(_debug) then {
                ["SPEMP [%1] - Groups ",_groups] call ALiVE_fnc_dump;
            };
            // DEBUG -------------------------------------------------------------------------------------


            // Position and create groups
            private _groupCount = count _groups;
            private _totalCount = 0;

            if(_groupCount > 0) then {
            	
                for "_i" from 0 to (_groupCount - 1) do {

                    private ["_command","_radius"];

                    // infantry
                    if (_i == 0 && {count _infantryGroups > 0}) then {

	                    private _group = _groups select _i;
	                    private _guards = [_group, _position, _direction, true, _faction, false, true, _aiBehaviour, _onEachSpawn, _onEachSpawnOnce] call ALIVE_fnc_createProfilesFromGroupConfig;
	                    // a group name that gave no one is said once in the RPT, debug or not
	                    if (_infantryClass != "" && {_guards isEqualTo []}) then {
	                        ["Military Garrison at %1: no group called %2 was found for faction %3, so no infantry was placed", mapGridPosition _logic, _infantryClass, _faction] call ALiVE_fnc_dump;
	                    };

	                   // Spawn static virtual group and get them to defend
	                    {
	                        if (([_x,"type"] call ALiVE_fnc_HashGet) == "entity") then {
	                            [_x, "setActiveCommand", ["ALIVE_fnc_garrison","spawn",[10,"false",_size,"SPE"]]] call ALIVE_fnc_profileEntity;
	                            // The post it holds, so every later spawn garrisons from the module rather than from
	                            // wherever its leader stood when it last despawned.
	                            [_x, "garrisonAnchor", +_position] call ALIVE_fnc_hashSet;
	                            [_x,"busy",true] call ALIVE_fnc_hashSet;
	                            // Pinned too, as the crewed vehicle is: the AI Commander checks the pin,
	                            // not busy, when it sends the nearest forces at an enemy, and busy isn't
	                            // saved, so after a persistent load its orders could take these men.
	                            private _pid = [_x, "profileID", ""] call ALiVE_fnc_HashGet;
	                            if (_pid != "") then {
	                                if (isNil "ALIVE_profileStationary") then { ALIVE_profileStationary = [] call ALIVE_fnc_hashCreate; };
	                                [ALIVE_profileStationary, _pid, true] call ALIVE_fnc_hashSet; if (isNil "ALIVE_profileStationaryBy") then { ALIVE_profileStationaryBy = [] call ALIVE_fnc_hashCreate }; [ALIVE_profileStationaryBy, _pid, "garrison"] call ALIVE_fnc_hashSet;
	                            };
	                        };
	                    } forEach _guards;
	                    
                        _countProfiles = _countProfiles + count _guards;
                        _totalCount = _totalCount + 1; 
                    };
                };
            };
          };
          
            // DEBUG -------------------------------------------------------------------------------------
            if(_debug) then {
                ["SPEMP - Total Profiles Created: %1",_countProfiles] call ALiVE_fnc_dump;
                ["SPEMP - Placement Completed"] call ALiVE_fnc_dump;
                [] call ALIVE_fnc_timer;
                ["----------------------------------------------------------------------------------------"] call ALIVE_fnc_dump;
            };
            // DEBUG -------------------------------------------------------------------------------------

            // set module as started
            _logic setVariable ["startupComplete", true];

        };

    };

};

TRACE_1("SPEMP - output",_result);

_result;
