#include "\x\alive\addons\sys_logistics\script_component.hpp"
// cargo, fuel and damage in one value: a save takes an object whose value has changed since it was last saved (#1202)
// what is in its backpacks, uniforms and vests (#1363), and on its loose weapons (#1364)
#define OBJ_CONTENTS(OBJ) (if (everyContainer OBJ isEqualTo [] && {weaponsItemsCargo OBJ isEqualTo []} && {magazinesAmmoCargo OBJ isEqualTo []}) then { [] } else { [objNull, "contentsRead", OBJ] call ALiVE_fnc_logistics })
#define OBJ_PRINT(OBJ) (hashValue [getItemCargo OBJ, getMagazineCargo OBJ, getWeaponCargo OBJ, getBackpackCargo OBJ, OBJ_CONTENTS(OBJ), round (fuel OBJ * 100), round (damage OBJ * 100)])
// the marks Combat Support sets on what its modules list: an Eden vehicle doesn't answer with its sync itself (#1343).
// Never give it _x: findIf has its own
#define CS_SYNCED(OBJ) ((["ALiVE_CS_syncedFor", "ALiVE_CS_placedFor_CAS", "ALiVE_CS_placedFor_TRANS", "ALiVE_CS_placedFor_ARTY", "ALiVE_CS_syncedGroup"] findIf { !isNil {OBJ getVariable _x} }) > -1)
SCRIPT(logistics);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_logistics
Description:
Creates the server side object to store settings

Parameters:
Nil or Object - If Nil, return a new instance. If Object, reference an existing instance!
String - The selected function
Array,String,Number,Boolean - The selected parameters

Returns:
Array, String, Number, Any - The expected return value

Examples:
(begin example)
// Create instance by placing editor module
[_logic,"init"] call ALiVE_fnc_logistics;
(end)

See Also:
- <ALIVE_fnc_logisticsInit>

Author:
Highhead
Jman

Peer reviewed:
nil
---------------------------------------------------------------------------- */

#define SUPERCLASS ALIVE_fnc_baseClass
#define MAINCLASS ALIVE_fnc_logistics
#define DEFAULT_BLACKLIST []

private ["_result", "_operation", "_args", "_logic"];

PARAMS_1(_logic);
DEFAULT_PARAM(1,_operation,"");
DEFAULT_PARAM(2,_args,nil);

//Listener for special purposes
if (!isnil QMOD(SYS_LOGISTICS) && {MOD(SYS_LOGISTICS) getvariable [QGVAR(LISTENER),false]}) then {
    _blackOps = ["id"];

    if !(_operation in _blackOps) then {
        _check = "nothing"; if !(isnil "_args") then {_check = _args};

        ["op: %1 | args: %2",_operation,_check] call ALiVE_fnc_DumpR;
    };
};

TRACE_3("SYS_LOGISTICS",_logic, _operation, _args);

switch (_operation) do {

        case "create": {
            if (isServer) then {

                // Ensure only one module is used
                if !(isNil QMOD(SYS_LOGISTICS)) then {
                    _logic = MOD(SYS_LOGISTICS);
                    ERROR_WITH_TITLE(str _logic, localize "STR_ALIVE_LOGISTICS_ERROR1");
                } else {
                    _logic = (createGroup sideLogic) createUnit ["ALiVE_SYS_LOGISTICS", [0,0], [], 0, "NONE"];
                    MOD(SYS_LOGISTICS) = _logic;
                };

                //Push to clients
                PublicVariable QMOD(SYS_LOGISTICS);
            };

            TRACE_1("Waiting for object to be ready",true);

            waituntil {!isnil QMOD(SYS_LOGISTICS)};

            TRACE_1("Creating class on all localities",true);

            // initialise module game logic on all localities
            MOD(SYS_LOGISTICS) setVariable ["super", QUOTE(SUPERCLASS)];
            MOD(SYS_LOGISTICS) setVariable ["class", QUOTE(MAINCLASS)];

            _result = MOD(SYS_LOGISTICS);
        };

        case "init": {

            private ["_exit"];

            //Only one init per instance is allowed
            if !(isnil {_logic getVariable "initGlobal"}) exitwith {["SYS LOGISTICS - Only one init process per instance allowed! Exiting..."] call ALiVE_fnc_dump};

            //Start init
            _logic setVariable ["initGlobal", false];

            //["%1 - Initialisation started...",_logic] call ALiVE_fnc_Dump;

            /*
            MODEL - no visual just reference data
            - module object datastorage parameters
            - Establish data handler on server
            - Establish data model on server and client
            */

            TRACE_1("Getting Module Parameters",true);

            // Wait for disable log module to set module parameters before moving on
            if (["AliVE_SYS_LOGISTICSDISABLE"] call ALiVE_fnc_isModuleAvailable) then {waituntil {!isnil {_logic getvariable "DEBUG"}}};

            // Exit if disabled
            if (_logic getvariable ["DISABLELOG",false]) exitwith {
                if (!isNil QGVAR(STARTPOSEH)) then { removeMissionEventHandler ["EntityCreated", GVAR(STARTPOSEH)]; GVAR(STARTPOSEH) = nil };
                ["SYS LOGISTICS DISABLED! Exiting..."] call ALiVE_fnc_dump;
            };

            TRACE_1("Creating data store",true);

            // Create logistics data storage in memory on all localities
            GVAR(STORE) = [] call ALIVE_fnc_hashCreate;

            // load static data
            call ALiVE_fnc_staticDataHandler;

            // Get all containers
            private "_containers";
            _aliveContainers = [];
            {
                private "_containers";
                _containers = _x;
                TRACE_1(">>>>",_containers);
                {
                    private "_container";
                    _container = _x;
                    TRACE_1(">>>>",_container);
                    if !(_container in _aliveContainers) then {
                        _aliveContainers pushback _x;
                    };
                } foreach _containers;
            } foreach (ALIVE_factionDefaultContainers select 2);

            // Define logistics properties on all localities (containers: select 0 / objects: select 1 / exclude: select 2)
            GVAR(CARRYABLE) = [["Man"],["Reammobox_F","Static","StaticWeapon","ThingX","NonStrategic"] + (_logic getvariable ["WHITELIST",[]]),["House"] + (_logic getvariable ["BLACKLIST",[]])];
            GVAR(TOWABLE) = [["Truck_F"],["Car","Ship"],[] + (_logic getvariable ["BLACKLIST",[]])];
            GVAR(STOWABLE) = [
                ["Car","Truck_F","Helicopter","Ship"] + _aliveContainers,
                (GVAR(CARRYABLE) select 1),
                [] + (_logic getvariable ["BLACKLIST",[]])
            ];
            GVAR(LIFTABLE) = [["Helicopter"],["Car","Ship","Truck_F"],[] + (_logic getvariable ["BLACKLIST",[]])];

            //Define actions on all localities (just in case)
            GVAR(ACTIONS) = {
                private ["_logic"];

                _logic = MOD(SYS_LOGISTICS);

                if !(_logic getvariable ["DISABLECARRY",false]) then {[_logic,"addAction",[player,"carryObject"]] call ALiVE_fnc_logistics};
                if !(_logic getvariable ["DISABLECARRY",false]) then {[_logic,"addAction",[player,"dropObject"]] call ALiVE_fnc_logistics};
                if !(_logic getvariable ["DISABLECARRY",false]) then {[_logic,"addAction",[player,"placeObject"]] call ALiVE_fnc_logistics};
                if !(_logic getvariable ["DISABLECARRY",false]) then {[_logic,"addAction",[player,"takeObject"]] call ALiVE_fnc_logistics};
                if !(_logic getvariable ["DISABLELOAD",false]) then {[_logic,"addAction",[player,"stowObjects"]] call ALiVE_fnc_logistics};
                // Load out cargo stays with Disable Load/Unload on (#1158): players can't stow anything then, so what a
                // crate or vehicle holds was put there by ALiVE, such as a supply drop from the tablet, and was stuck in it
                [_logic,"addAction",[player,"unloadObjects"]] call ALiVE_fnc_logistics;
                if !(_logic getvariable ["DISABLETOW",false]) then {[_logic,"addAction",[player,"towObject"]] call ALiVE_fnc_logistics};
                if !(_logic getvariable ["DISABLETOW",false]) then {[_logic,"addAction",[player,"untowObject"]] call ALiVE_fnc_logistics};
                if !(_logic getvariable ["DISABLELIFT",false]) then {[_logic,"addAction",[player,"liftObject"]] call ALiVE_fnc_logistics};
                if !(_logic getvariable ["DISABLELIFT",false]) then {[_logic,"addAction",[player,"releaseObject"]] call ALiVE_fnc_logistics};

                player setvariable [QGVAR(ACTIONS),true];

                // Ctrl, Shift or both with the mouse wheel move what the player carries (#1143): once per machine
                if (isNil QGVAR(WHEELEH) && {!(_logic getvariable ["DISABLECARRY",false])}) then {
                    GVAR(WHEELEH) = true;
                    [] spawn {
                        waitUntil { sleep 1; !isNull (findDisplay 46) };
                        GVAR(MODKEYS) = [false, false, false];
                        private _keys = {
                            params ["_display", "_key", "", "", "", "_down"];
                            private _i = [[29, 157], [42, 54], [56, 184]] findIf { _key in _x };
                            if (_i > -1) then { GVAR(MODKEYS) set [_i, _down] };
                            false
                        };
                        (findDisplay 46) displayAddEventHandler ["KeyDown", format ["(_this + [true]) call %1", _keys]];
                        (findDisplay 46) displayAddEventHandler ["KeyUp", format ["(_this + [false]) call %1", _keys]];
                        (findDisplay 46) displayAddEventHandler ["MouseZChanged", {
                            params ["", "_scroll"];
                            if ((player getVariable [QGVAR(CARGO), []]) isEqualTo [] || {!(GVAR(MODKEYS) param [0, false]) && {!(GVAR(MODKEYS) param [1, false])} && {!(GVAR(MODKEYS) param [2, false])}}) exitWith { false };
                            private _step = [-1, 1] select (_scroll > 0);
                            // Alt alone is left out: it is free look
                            GVAR(MODKEYS) params ["_ctrl", "_shift"];
                            if (!_ctrl && {!_shift}) exitWith { false };
                            private _delta = switch (true) do {
                                case (_ctrl && {_shift}): { [0, 0, 0.2 * _step] };
                                case (_ctrl): { [0.1 * _step, 0, 0] };
                                default { [0, 15 * _step, 0] };
                            };
                            [MOD(SYS_LOGISTICS), "adjustCarry", _delta] call ALiVE_fnc_logistics;
                            true
                        }];
                    };
                };
                true;
            };

            // Define module basics on server
            if (isServer) then {

                // Reset states with provided data;
                // Until the saved objects are back, a save would read every one not yet put back as deleted and
                // take it out of the save (the "deleted objects" pass in "state"): a save in that window lost a
                // server's vehicles and crates (AshTray, 9 Dec). logisticsSaveData keeps the last save until then.
                GVAR(LOADED) = false;
                private _loadT0 = diag_tickTime;
                private _loadT1 = _loadT0;
                private _loadT2 = _loadT0;
                if !(_logic getvariable ["DISABLEPERSISTENCE",false]) then {
                    if (isServer && {[QMOD(SYS_DATA)] call ALiVE_fnc_isModuleAvailable}) then {

                        waituntil {!isnil QMOD(SYS_DATA) && {MOD(SYS_DATA) getvariable ["startupComplete",false]}};
                    };
                    _loadT1 = diag_tickTime;

					_state = call ALiVE_fnc_logisticsLoadData;
                    _loadT2 = diag_tickTime;

                    if !(typeName _state == "BOOL") then {
                        GVAR(STORE) = _state;
                    };
                };

                // the whole saved store, a line per value: thousands of lines on a long campaign, so only with debug on
                private _storeDebug = MOD(SYS_LOGISTICS) getVariable ["DEBUG", false];
                if (_storeDebug isEqualType "") then { _storeDebug = (toLower _storeDebug) == "true" };
                if (_storeDebug isEqualTo true || {missionNamespace getVariable ["ALiVE_SYS_DATA_DEBUG_ON", false]}) then { GVAR(STORE) call ALIVE_fnc_inspectHash };

                // On a busy server this can finish minutes into the mission (#1195), with players already moving,
                // crewing and trading in what it puts back. Objects made meanwhile keep the key of where they were
                // made (XEH_postInit), and one already driven off stays where it is, so neither gets a second copy.
                // Run in one frame it would be safe from that too, but 400 objects took 2.2 s of one frame.
                [_logic,"state",GVAR(STORE)] call ALiVE_fnc_logistics;
                GVAR(LOADED) = true;
                if (!isNil QGVAR(STARTPOSEH)) then { removeMissionEventHandler ["EntityCreated", GVAR(STARTPOSEH)]; GVAR(STARTPOSEH) = nil };
                ["SYS LOGISTICS - saved objects put back %1 s into the mission: %2 s waiting for the data system, %3 s reading the save, %4 s putting them back",
                    round time, round (_loadT1 - _loadT0), round (_loadT2 - _loadT1), round (diag_tickTime - _loadT2)] call ALiVE_fnc_dump;
                // each step on its own, so a slow load's RPT names the slow one (AshTray, 9 Dec: 71 s, and with the mission
                // already running it went on for many minutes)
                private _lt = missionNamespace getVariable [QGVAR(LOADTIMES), [0, 0]];
                private _st = missionNamespace getVariable [QGVAR(STATETIMES), [0, 0, 0, 0, 0, 0, 0, 0]];
                private _s1 = { (round (_this * 10)) / 10 };
                ["SYS LOGISTICS - load times: reading the save %1 s, converting it %2 s, matching %3 s, making and setting objects %4 s, placing them on vehicles %5 s, ACE cargo queued %6 s; %7 saved records, %8 mission objects; the per-object steps in %9 slices, the longest %10 ms",
                    (_lt select 0) call _s1, (_lt select 1) call _s1, (_st select 0) call _s1, (_st select 1) call _s1, (_st select 2) call _s1, (_st select 3) call _s1, _st select 4, _st select 5, _st select 6, round ((_st select 7) * 1000)] call ALiVE_fnc_dump;

                // what was placed on a vehicle goes with it when it is destroyed (#1143)
                addMissionEventHandler ["EntityKilled", {
                    params ["_vehicle"];
                    private _placed = (_vehicle getVariable [QGVAR(CARGO_PLACED), []]) select { !isNull _x };
                    if (_placed isEqualTo []) exitWith {};
                    _vehicle setVariable [QGVAR(CARGO_PLACED), [], true];
                    { [MOD(SYS_LOGISTICS), "removeObject", [_x]] call ALiVE_fnc_logistics; deleteVehicle _x } forEach _placed;
                }];

                _logic setVariable ["init", true, true];
            };

            /*
            CONTROLLER  - coordination
            - check if an object is currently moved (= nearObjects attached to player)
            */

            // Wait until server init is finished
            waituntil {_logic getvariable ["init",false]};

            TRACE_1("Spawning Server processes",isServer);

            if (isServer) then {
                // Set eventhandlers for logistics objects
                //[_logic,"setEH",[_logic,"allObjects"] call ALiVE_fnc_logistics] call ALiVE_fnc_logistics;

                [_logic,"setEH",QGVAR(BUILDINGCHANGED)] call ALiVE_fnc_logistics;
            };

            TRACE_1("Spawning clientside processes",hasInterface);

            if (hasInterface) then {
                // Set eventhandlers for player

                [_logic,"setEH",[player]] call ALiVE_fnc_logistics;
            };

            /*
            VIEW - purely visual
            - initialise menu
            - frequent check to modify menu and display status (ALIVE_fnc_logisticsmenuDef)
            */

            TRACE_1("Adding menu on clients",hasInterface);

            // The machine has an interface? Must be a MP client, SP client or a client that acts as host!
            if (hasInterface) then {

                // Initialise interaction key if undefined
                if (isNil "SELF_INTERACTION_KEY") then {SELF_INTERACTION_KEY = [221,[false,false,false]];};

                TRACE_2("Menu pre-req",SELF_INTERACTION_KEY,ALIVE_fnc_logisticsMenuDef);

                // Check to see if player options is available, if not give the user this menu otherwise player options menu will have it
                if !([QMOD(sys_playeroptions)] call ALiVE_fnc_isModuleAvailable) then {
                    // Initialise main menu
                    [
                            "player",
                            [] call ALiVE_fnc_menuKeys,
                            -9500,
                            [
                                    "call ALIVE_fnc_logisticsMenuDef",
                                    ["main", "alive_flexiMenu_rscPopup"]
                            ]
                    ] call CBA_fnc_flexiMenu_Add;
                };

                // The scroll actions (carry, load, tow, lift) from the start as Player Actions at Start
                // says, and back after every respawn for a player who had them
                [_logic] spawn {
                    params ["_logic"];
                    waitUntil { sleep 1; !isNull player && {alive player} };
                    private _mode = toUpper (_logic getVariable ["ACTIONSATSTART", "NOACE"]);
                    // ACE has its own carry, drag and cargo
                    private _ace = isClass (configFile >> "CfgPatches" >> "ace_cargo") || {isClass (configFile >> "CfgPatches" >> "ace_dragging")};
                    if ((_mode == "ON" || {_mode == "NOACE" && {!_ace}}) && {isNil {player getVariable QGVAR(ACTIONS)}}) then { call GVAR(ACTIONS) };
                    player addEventHandler ["Respawn", {
                        params ["_new", "_old"];
                        if ((_old getVariable [QGVAR(HADACTIONS), false]) && {isNil {_new getVariable QGVAR(ACTIONS)}}) then { call GVAR(ACTIONS) };
                    }];
                };
            };

            TRACE_1("After module init",_logic);

            // Indicate Init is finished on server
            if (isServer) then {
                _logic setVariable ["startupComplete", true, true];
            };

            //["%1 - Initialisation Completed...",MOD(SYS_LOGISTICS)] call ALiVE_fnc_Dump;
            _logic setVariable ["bis_fnc_initModules_activate",true];
            _result = MOD(SYS_LOGISTICS);
        };

        case "updateObject": {
            if (isnil "_args") exitwith {};

            if !(isServer) exitwith {
                [[_logic, _operation, _args],"ALIVE_fnc_logistics", false, false] call BIS_fnc_MP;
            };

            // a vehicle destroyed in the first second of a mission fires its Killed event before the store is made,
            // and the lookup below then failed with a script error; there is nothing saved for it yet to update
            if (isNil QGVAR(STORE)) exitWith {};

            // called while the load puts a vehicle's cargo back in (set in fnc_setObjectState, so only seen from there)
            // "dropObject", "towObject" and "liftObject" check it themselves, as they save through a script of its own
            if (!isNil "_ALiVE_logisticsRestoring") exitWith {};

            private ["_objects"];

            switch (typeName _args) do {
                case ("ARRAY") : {_objects = _args};
                case ("OBJECT") : {_objects = [_args]};
                default {_objects = []};
            };

            //Each gets its own key before anything is written: a carrier's record lists what it holds by key
            if (count _objects > 1) then {
                {
                    if (!isNil "_x" && {!isNull _x} && {typeOf _x != ""} && {!(_x getVariable [QGVAR(DISABLE),false])} && {isNil {_x getVariable "profileID"}}
                        && {[_logic, "gate", _x] call ALiVE_fnc_logistics}) then { [_logic,"claimKey",_x] call ALiVE_fnc_logistics };
                } forEach _objects;
            };

            {
                private ["_args","_id","_cont"];

                //Ensure object is existing and not profiled. A map object with no class (some terrain
                //buildings, reported here when destroyed) is left out: a load can't make one from an
                //empty class, so its record only failed on every start and was never cleared.
                //Only what passes the save gate is kept (#1210, see "gate"); one that no longer passes loses
                //the record it had, or each load made it again beside the copy its owner makes
                if (!(isnil "_x") && {!(isNull _x)} && {typeOf _x != ""} && {!([_logic, "gate", _x] call ALiVE_fnc_logistics)}) then {
                    private _had = _x getVariable [QGVAR(ID), ""];
                    if (_had isEqualType "" && {_had != ""} && {_had in (GVAR(STORE) select 1)} && {!([_logic, "keyTaken", _x] call ALiVE_fnc_logistics)}) then { [_logic, "removeObject", _had] call ALiVE_fnc_logistics };
                };
                if (!(isnil "_x") && {!(isNull _x)} && {typeOf _x != ""} && {!(_x getVariable [QGVAR(DISABLE),false])} && {isnil {_x getVariable "profileID"}}
                    && {[_logic, "gate", _x] call ALiVE_fnc_logistics}) then {
                    _id = [_logic,"claimKey",_x] call ALiVE_fnc_logistics;
                    _args = [GVAR(STORE),_id] call ALiVE_fnc_HashGet;

                    //Create objecthash and add to store if not existing yet
                    if (isnil "_args") then {
                        _args = [] call ALIVE_fnc_hashCreate;
                        [GVAR(STORE),_id,_args] call ALiVE_fnc_HashSet;
                    };

                    //Set static data
                    [_args,QGVAR(ID),_id] call ALiVE_fnc_HashSet;
                    [_args,QGVAR(TYPE),typeof _x] call ALiVE_fnc_HashSet;
                    [_args,QGVAR(POSITION),getposATL _x] call ALiVE_fnc_HashSet;
                    [_args,QGVAR(VECDIRANDUP),[vectorDir _x,vectorUp _x]] call ALiVE_fnc_HashSet;
                    [_args,QGVAR(CARGO),[_x] call ALiVE_fnc_getObjectCargo] call ALiVE_fnc_HashSet;
                    [_args,QGVAR(FUEL),[_x] call ALiVE_fnc_getObjectFuel] call ALiVE_fnc_HashSet;
                    [_args,QGVAR(DAMAGE),[_x] call ALiVE_fnc_getObjectDamage] call ALiVE_fnc_HashSet;
                    [_args,QGVAR(POINTDAMAGE),[_x] call ALiVE_fnc_getObjectPointDamage] call ALiVE_fnc_HashSet;

                    // ACE's own cargo (#869): a fuel truck's litres and an ammo truck's supply points.
                    // ACE only sets these once some has been used, and an object it never touched is
                    // full, so only a value it has set is saved; without ACE there are none.
                    private _aceObject = _x;
                    {
                        _x params ["_aceVar", "_key"];
                        private _aceValue = _aceObject getVariable [_aceVar, -1];
                        if (_aceValue isEqualType 0 && {_aceValue >= 0}) then {
                            [_args, _key, _aceValue] call ALiVE_fnc_HashSet;
                        } else {
                            [_args, _key] call ALiVE_fnc_HashRem;
                        };
                    } forEach [["ace_refuel_currentFuelCargo", QGVAR(ACEFUEL)], ["ace_rearm_currentSupply", QGVAR(ACEAMMO)]];

                    //A vehicle bought at a Recruitment point keeps its buyer and price, so after a load it
                    //still counts towards the buyer's allowance and can still be dismissed for a refund
                    private _boughtBy = _x getVariable ["ALiVE_recruitedVehicleBy", ""];
                    if (_boughtBy isEqualType "" && {_boughtBy != ""}) then {
                        //a letter in front so a database save can't read the all-digit Steam ID as a number
                        [_args,QGVAR(RECRUITEDBY),"U" + _boughtBy] call ALiVE_fnc_HashSet;
                        [_args,QGVAR(RECRUITCOST),_x getVariable ["ALiVE_recruitCost",0]] call ALiVE_fnc_HashSet;
                    } else {
                        [_args,QGVAR(RECRUITEDBY)] call ALiVE_fnc_HashRem;
                        [_args,QGVAR(RECRUITCOST)] call ALiVE_fnc_HashRem;
                    };

                    //Paint and fitted parts as set in the Garage, Eden or Zeus (#1104): a load gave the car back
                    //as its class comes, so a repainted one lost its paint and its extras
                    if (_x isKindOf "LandVehicle" || {_x isKindOf "Air"} || {_x isKindOf "Ship"}) then {
                        private _custom = [_x] call BIS_fnc_getVehicleCustomization;
                        if (_custom isEqualType [] && {count _custom == 2} && {(_custom select 0) isNotEqualTo [] || {(_custom select 1) isNotEqualTo []}}) then {
                            [_args,QGVAR(CUSTOM),_custom] call ALiVE_fnc_HashSet;
                        } else {
                            [_args,QGVAR(CUSTOM)] call ALiVE_fnc_HashRem;
                        };
                    };

                    //Ordered by players (#1306): protected from vehicles after a load too
                    if ((_x getVariable [QGVAR(ORDERED),false]) isEqualTo true) then {
                        [_args,QGVAR(ORDERED),true] call ALiVE_fnc_HashSet;
                    } else {
                        [_args,QGVAR(ORDERED)] call ALiVE_fnc_HashRem;
                    };

                    //A Combat Support transport players took (#1202): it stays theirs after a load
                    if ((_x getVariable ["ALiVE_CS_takenByPlayers", false]) isEqualTo true) then {
                        [_args,QGVAR(TAKEN),true] call ALiVE_fnc_HashSet;
                    } else {
                        [_args,QGVAR(TAKEN)] call ALiVE_fnc_HashRem;
                    };

                    //Combat Support's own, placed in Eden and synced to it: lost, it comes back as the mission has it (#1343)
                    if (CS_SYNCED(_aceObject) && {!((_x getVariable ["ALiVE_CS_takenByPlayers", false]) isEqualTo true)}) then {
                        [_args,QGVAR(CSASSET),true] call ALiVE_fnc_HashSet;
                    } else {
                        [_args,QGVAR(CSASSET)] call ALiVE_fnc_HashRem;
                    };

                    //The sides a vehicle has had (#1202): the side it first belonged to, its last AI crew's and its last crew's
                    //(War Room). A load gave a vehicle players took from the AI back with none, so it read as civilian
                    private _sides = [_x getVariable ["ALiVE_originalSide", ""], _x getVariable ["ALiVE_lastCrewSide", ""], _x getVariable ["ALiVE_WR_lastSide", ""]];
                    if ((_sides findIf {_x isEqualType "" && {_x != ""}}) > -1) then {
                        [_args,QGVAR(SIDES),_sides] call ALiVE_fnc_HashSet;
                    } else {
                        [_args,QGVAR(SIDES)] call ALiVE_fnc_HashRem;
                    };

                    //A destroyed gate, wall or light of the map keeps its number on the map, so a load finds the same one
                    //however far from its place the wreck came to lie. A letter in front, as for the buyer above
                    private _mapNo = if (damage _x >= 1 && {!(_x isKindOf "AllVehicles")} && {!((_x getVariable [QGVAR(START),false]) isEqualTo true)}
                        && {!((_x getVariable [QGVAR(MADE),false]) isEqualTo true)}) then { parseNumber (getObjectID _x) } else { 0 };
                    if (_mapNo > 0) then {
                        [_args,QGVAR(MAPOBJECT),"M" + (getObjectID _x)] call ALiVE_fnc_HashSet;
                    } else {
                        [_args,QGVAR(MAPOBJECT)] call ALiVE_fnc_HashRem;
                    };

                    //Only stored when opted in, so default saves are unchanged
                    if ((_x getVariable [QGVAR(NOREMAP),false]) isEqualTo true) then {
                        [_args,QGVAR(NOREMAP),true] call ALiVE_fnc_HashSet;
                    } else {
                        [_args,QGVAR(NOREMAP)] call ALiVE_fnc_HashRem;
                    };

                    //Kept for players (#1210): a player made, moved, loaded or used it, or it was delivered to them.
                    //Saved, so it is still theirs after a restart
                    if ((_x getVariable [QGVAR(KEEP),false]) isEqualTo true) then {
                        [_args,QGVAR(KEEP),true] call ALiVE_fnc_HashSet;
                    } else {
                        [_args,QGVAR(KEEP)] call ALiVE_fnc_HashRem;
                    };

                    //Placed in Eden (there at mission start), so a load knows not to make it again if
                    //the mission maker has since moved or deleted it. Taken from the mark postInit gives
                    //what stood there at the start (#1210): the load's own mark also takes in anything
                    //made before a slow load, such as a vehicle bought in the first minute, whose record
                    //a later load then dropped as a moved Eden object
                    if ((_x getVariable [QGVAR(START),false]) isEqualTo true) then {
                        [_args,QGVAR(EDITOR),true] call ALiVE_fnc_HashSet;
                    } else {
                        [_args,QGVAR(EDITOR)] call ALiVE_fnc_HashRem;
                    };

                    //Set dynamic data (to fight errors on loading back existing data from DB)
                    if (!isnil {_x getvariable QGVAR(CONTAINER)} && {!isnull (_x getvariable QGVAR(CONTAINER))}) then {
                        [_args,QGVAR(CONTAINER),(_x getvariable QGVAR(CONTAINER)) getvariable QGVAR(ID)] call ALiVE_fnc_HashSet;
                    } else {
                        [_args,QGVAR(CONTAINER)] call ALiVE_fnc_HashRem;
                    };

                    //Placed on a vehicle (#1143): where on it and which way round, so a load puts it back there
                    private _placedOn = _x getVariable [QGVAR(PLACED), []];
                    if (_placedOn isEqualType [] && {count _placedOn == 2} && {!isNull (attachedTo _x)}) then {
                        [_args,QGVAR(PLACED),_placedOn] call ALiVE_fnc_HashSet;
                    } else {
                        [_args,QGVAR(PLACED)] call ALiVE_fnc_HashRem;
                    };

                    //what was saved, for the next save to compare (#1202)
                    _x setVariable [QGVAR(PRINT), OBJ_PRINT(_x)];

                    //_args call ALiVE_fnc_InspectHash;
                };
            } foreach _objects;

            _result = _args;
        };

        case "gate": {
            // The save gate (#1210): whether Player Logistics keeps this object over a restart. In this order:
            // 1. Another module makes it again at each start (Combat Support, Player FOB kits and crates, Air
            //    Operations aircraft, Logistics Hub crates): never, whatever players did with it, or each load
            //    made the saved one again beside the owner's (Kellys Heroes, 9 Dec: 18 M109s at a battery of 6).
            //    Kept only if it is an Eden vehicle synced to Combat Support (#1196) or players took it (#1202).
            // 2. There at the start (Eden, or made before postInit): yes. The load finds it by its key.
            // 3. Made by the load from a saved record, taken by players, bought at a Recruitment point, or kept
            //    for players (made, moved, loaded, used or delivered, see "keep"): yes.
            // Anything else, a script's object no player has used, is not saved: the script makes it again.
            _result = false;
            private _o = _args;
            if (isNil "_o" || {!(_o isEqualType objNull)} || {isNull _o}) exitWith {};
            private _start = (_o getVariable [QGVAR(START), false]) isEqualTo true;
            private _tookIt = (_o getVariable ["ALiVE_CS_takenByPlayers", false]) isEqualTo true;
            private _owned = (_o getVariable ["ALIVE_CombatSupport", false]) isEqualTo true
                || {(["ALiVE_FOB_kit", "ALiVE_FOB_crate", "ALiVE_FOB_fieldHQ", "ALiVE_FOB_loose", "ALiVE_mil_ato_tail"] findIf { !isNil {_o getVariable _x} }) > -1}
                // a Logistics Hub's own crate, which the hub makes again; a hub a Zeus set on an object already there (1) is not
                || {(_o getVariable ["ALiVE_hub_zeus", 0]) in [2, 3]};
            // the start mark alone can't tell: on a dedicated server postInit can run after a module has made its
            // objects (Combat Support's guns at 11 s, 9 Dec), so an Eden vehicle is told by its sync to the module.
            // The sync is held by the module alone: an empty Eden vehicle and its crew answer with nothing (#1343), so
            // the marks Combat Support sets on what its modules list are read too. A replacement it makes has none
            if (_owned) exitWith {
                _result = _tookIt || {_start && {
                    (synchronizedObjects _o) isNotEqualTo []
                    || {CS_SYNCED(_o)}
                }};
            };
            private _bought = _o getVariable ["ALiVE_recruitedVehicleBy", ""];
            _result = _start || {_tookIt}
                || {(_o getVariable [QGVAR(MADE), false]) isEqualTo true}
                || {(_o getVariable [QGVAR(KEEP), false]) isEqualTo true}
                || {_bought isEqualType "" && {_bought != ""}};
        };

        case "keep": {
            // Kept for players (#1210): a player made, moved, loaded or used it, or it was delivered to them. Marked
            // here on the server, where the store is, and saved at once: a mark set on the player's machine could
            // reach the server after the save. What it holds or carries, and what holds it, are kept with it.
            if (isnil "_args") exitwith {};
            if !(isServer) exitwith {
                [[_logic, _operation, _args],"ALIVE_fnc_logistics", false, false] call BIS_fnc_MP;
            };
            if (isNil QGVAR(STORE)) exitWith {};
            private _list = [];
            {
                private _o = _x;
                if (!isNil "_o" && {_o isEqualType objNull} && {!isNull _o} && {!(_o isKindOf "CAManBase")}) then {
                    _list pushBackUnique _o;
                    {
                        if (_x isEqualType objNull && {!isNull _x}) then { _list pushBackUnique _x };
                    } forEach ((_o getVariable [QGVAR(CARGO), []]) + (_o getVariable [QGVAR(CARGO_TOW), []]) + (_o getVariable [QGVAR(CARGO_LIFT), []]) + (_o getVariable [QGVAR(CARGO_PLACED), []]));
                    private _in = _o getVariable [QGVAR(CONTAINER), objNull];
                    if (_in isEqualType objNull && {!isNull _in}) then { _list pushBackUnique _in };
                };
            } forEach (if (_args isEqualType []) then { _args } else { [_args] });
            { _x setVariable [QGVAR(KEEP), true] } forEach _list;
            if (_list isNotEqualTo []) then { [_logic, "updateObject", _list] call ALiVE_fnc_logistics };
            _result = _list;
        };

        case "ownedClean": {
            // A module that makes its objects again at each start (#1210) calls this with each one it makes: a copy
            // the logistics load made of it from an older save, near where it makes it, is removed. Not if players took,
            // bought, used or loaded it, crew it or anything is on it.
            if (isNil "_args" || {!isServer} || {!(_args isEqualType objNull)} || {isNull _args}) exitWith {};
            [_logic, _args] spawn {
                params ["_logic", "_o"];
                private _t0 = time;
                waitUntil { sleep 1; isNull _o || {(missionNamespace getVariable [QGVAR(LOADED), false]) isEqualTo true} || {time - _t0 > 600} };
                if (isNull _o || {!((missionNamespace getVariable [QGVAR(LOADED), false]) isEqualTo true)}) exitWith {};
                // at its spot, or keyed on a spot near where the owner makes it: the record's key holds where the copy
                // was first saved, so a vehicle driven off before that save is found too
                private _cls = typeOf _o;
                private _copies = (allMissionObjects _cls) select {
                    private _key = _x getVariable [QGVAR(ID), ""];
                    private _at = if (_key isEqualType "" && {(_key find (_cls + "_")) == 0}) then { (_key select [count _cls + 1]) splitString "_" } else { [] };
                    _x != _o
                    && {typeOf _x == _cls}
                    && {(_x distance2D _o) < 3 || {count _at >= 2 && {(_o distance2D [parseNumber (_at select 0), parseNumber (_at select 1)]) < 30}}}
                    && {(_x getVariable [QGVAR(MADE), false]) isEqualTo true}
                    && {!((_x getVariable [QGVAR(START), false]) isEqualTo true)}
                    && {!((_x getVariable [QGVAR(KEEP), false]) isEqualTo true)}
                    && {!((_x getVariable ["ALiVE_CS_takenByPlayers", false]) isEqualTo true)}
                    && {(_x getVariable ["ALiVE_recruitedVehicleBy", ""]) isEqualTo ""}
                    && {(crew _x) isEqualTo []}
                    && {(attachedObjects _x) isEqualTo []}
                    && {(_x getVariable ["ace_cargo_loaded", []]) isEqualTo []}
                    && {((_x getVariable [QGVAR(CARGO), []]) select { _x isEqualType objNull && {!isNull _x} }) isEqualTo []}
                };
                {
                    ["SYS LOGISTICS - removed a %1 at %2 that an older save had kept: %3 makes it there again at each start", typeOf _x, mapGridPosition _x, typeOf _o] call ALiVE_fnc_dump;
                    [_logic, "removeObject", [_x]] call ALiVE_fnc_logistics;
                    deleteVehicle _x;
                } forEach _copies;
            };
        };

        case "removeObject": {
            if (isnil "_args") exitwith {};

            if !(isServer) exitwith {
                [[_logic, _operation, _args],"ALIVE_fnc_logistics", false, false] call BIS_fnc_MP;
            };

            private ["_object","_id"];

            _object = _args param [0, objNull, [objNull,""]];

            switch (typeName _object) do {
                case ("OBJECT") : {_id = _object getvariable QGVAR(ID)};
                case ("STRING") : {[GVAR(STORE),_object] call ALiVE_fnc_HashRem};
            };

            if (isnil "_id") exitwith {_result = _object};

            _object setvariable [QGVAR(CONTAINER),nil,true];
            _object setvariable [QGVAR(CARGO),nil,true];

            [GVAR(STORE),_id] call ALiVE_fnc_HashRem;
            _object setvariable [QGVAR(ID),nil,true];

            //GVAR(STORE) call ALiVE_fnc_InspectHash;

            _result = GVAR(STORE) select 1;
        };

        case "keyTaken": {
            // whether the key this object has is in use by another one (see "claimKey")
            private _key = _args getVariable [QGVAR(ID), ""];
            private _owner = (missionNamespace getVariable [QGVAR(KEYOWNERS), createHashMap]) getOrDefault [_key, objNull];
            _result = !isNull _owner && {_owner isNotEqualTo _args} && {(_owner getVariable [QGVAR(ID), ""]) isEqualTo _key};
        };

        case "ownKey": {
            // this object has the key it came with: noted at the load, so nothing made later in that square takes it
            private _key = [_logic, "id", _args] call ALiVE_fnc_logistics;
            if (isNil QGVAR(KEYOWNERS)) then { GVAR(KEYOWNERS) = createHashMap };
            if !([_logic, "keyTaken", _args] call ALiVE_fnc_logistics) then { GVAR(KEYOWNERS) set [_key, _args] };
        };

        case "claimKey": {
            // The object's key, made its own. A key is the class and the metre square the object was made in, so two crates of
            // a class delivered to the same pad, or stacked, had one key and one saved record between them, and only the last
            // one saved came back. The second now gets a number after its key. Not one there before the load (Eden, or a
            // script at the start): it has to get the same key every time. Server only, where the store is, and every
            // record is written through here
            _result = [_logic, "id", _args] call ALiVE_fnc_logistics;
            if (isNil QGVAR(KEYOWNERS)) then { GVAR(KEYOWNERS) = createHashMap };
            if (!((_args getVariable [QGVAR(START), false]) isEqualTo true) && {!((_args getVariable [QGVAR(EDITOR), false]) isEqualTo true)} && {[_logic, "keyTaken", _args] call ALiVE_fnc_logistics}) then {
                private _n = 2;
                while { private _try = format ["%1_n%2", _result, _n]; _try in (GVAR(STORE) select 1) || {!isNull (GVAR(KEYOWNERS) getOrDefault [_try, objNull])} } do { _n = _n + 1 };
                _result = format ["%1_n%2", _result, _n];
                _args setVariable [QGVAR(ID), _result, true];
            };
            GVAR(KEYOWNERS) set [_result, _args];
        };

        case "id" : {
            if (isnil "_args") exitwith {};

            private ["_object","_id"];

            _object = _args param [0, objNull, [objNull,""]];
            _id = _object getvariable QGVAR(ID);

            if (isnil "_id") then {
                //An object placed in Eden is keyed on where Eden put it, taken before anything moved it
                //(XEH_postInit): a vehicle set down above the ground settled somewhere new on each load,
                //so its key changed, its saved entry was dropped as moved in Eden, and the load after
                //that deleted it
                private _pos = _object getVariable [QGVAR(STARTPOS), getposATL _object];
                //x and y are kept apart: run together, a crate at x 1904 y 5700 and one of the same class
                //at x 190 y 45700 shared a key, and one overwrote the other in the save. Saves made before
                //this keep the old keys, which the load still finds ("state" below)
                _id = format["%1_%2_%3",typeof _object, floor(_pos select 0),floor(_pos select 1)];

                //Objects opting out of remapping get a height component, so same type objects
                //stacked in one grid cell do not share a store key and overwrite each other.
                //Half metre buckets offset by a quarter, so ground level sits in the middle of
                //a bucket rather than on its edge and small z jitter cannot re-key the object
                if ((_object getVariable [QGVAR(NOREMAP),false]) isEqualTo true) then {
                    _id = format["%1_%2",_id,floor((_pos select 2) * 2 + 0.5)];
                };

                _object setvariable [QGVAR(ID),_id,true];
            };

            _result = _id;
        };

        case "carryObject": {
            if (isnil "_args") exitwith {};

            private ["_object","_container","_objectID","_containerID"];

            _object = _args param [0, objNull, [objNull]];
            _container = _args param [1, objNull, [objNull]];

            _objectID = [_logic,"id",_object] call ALiVE_fnc_logistics;
            _containerID = [_logic,"id",_container] call ALiVE_fnc_logistics;

            if !([_object,_container] call ALiVE_fnc_canCarry) exitwith {};

            _object setvariable [QGVAR(CONTAINER),_container,true];
            _container setvariable [QGVAR(CARGO),(_container getvariable [QGVAR(CARGO),[]]) + [_object],true];

            // carried at the player's own height, turn and reach, which Ctrl, Shift and both with the mouse wheel change (#1143)
            if (hasInterface && {_container isEqualTo player}) then {
                _container setVariable [QGVAR(CARRYADJ), [0, 0, 0]];
                [_logic, "adjustCarry", [0, 0, 0]] call ALiVE_fnc_logistics;
                hintSilent "Ctrl + mouse wheel: raise or lower\nShift + mouse wheel: turn\nCtrl + Shift + mouse wheel: nearer or further\nLook at a vehicle to place it there";
            } else {
                _object attachTo [_container, [
                    0,
                    1 - (boundingBox _container select 0 select 1) - (boundingBox _object select 0 select 1),
                    (boundingBox _container select 0 select 2) - (boundingBox _object select 0 select 2) + 0.4
                ]];
            };

            [[_logic,"updateObject",[_container,_object]],"ALIVE_fnc_logistics", false, false] call BIS_fnc_MP;

            _result =_container;
        };

        // the carried object's place in front of the player, moved by [height, turn in degrees, reach] (#1143)
        case "adjustCarry": {
            private _carrier = player;
            private _object = (_carrier getVariable [QGVAR(CARGO), []]) param [0, objNull];
            if (isNull _object || {!(isNull (attachedTo _object)) && {!((attachedTo _object) isEqualTo _carrier)}}) exitWith { _result = false };

            (_carrier getVariable [QGVAR(CARRYADJ), [0, 0, 0]]) params ["_height", "_turn", "_reach"];
            private _delta = if (isNil "_args") then { [0, 0, 0] } else { _args };
            _height = ((_height + (_delta param [0, 0])) max -0.6) min 2;
            _turn = (_turn + (_delta param [1, 0])) mod 360;
            _reach = ((_reach + (_delta param [2, 0])) max 0) min 2;
            _carrier setVariable [QGVAR(CARRYADJ), [_height, _turn, _reach]];

            _object attachTo [_carrier, [
                0,
                1 - (boundingBox _carrier select 0 select 1) - (boundingBox _object select 0 select 1) + _reach,
                (boundingBox _carrier select 0 select 2) - (boundingBox _object select 0 select 2) + 0.4 + _height
            ]];
            [_logic, "turnObject", [_object, [[sin _turn, cos _turn, 0], [0, 0, 1]]]] call ALiVE_fnc_logistics;

            _result = true;
        };

        // Put the carried object on the vehicle it is held over (#1143). It lands on the first surface of that
        // vehicle below it and is fixed there, so it travels with it. Not held over the vehicle, it stays carried.
        case "placeObject": {
            if (isnil "_args") exitwith {};

            private _object = _args param [0, objNull, [objNull]];
            private _vehicle = _args param [1, objNull, [objNull]];
            private _carrier = player;
            if (isNull _object || {isNull _vehicle} || {!alive _vehicle} || {!(_object in (_carrier getVariable [QGVAR(CARGO), []]))}) exitWith { _result = false };

            // the vehicle's surface under the object: cast from just above its top down through it
            private _bb = boundingBoxReal _object;
            private _centre = getPosWorld _object;
            private _from = _centre vectorAdd [0, 0, ((_bb select 1) select 2) + 0.3];
            private _hits = lineIntersectsSurfaces [_from, _from vectorAdd [0, 0, -8], _object, _carrier, true, 1, "GEOM", "NONE"];
            private _hit = _hits param [0, []];
            if (_hit isEqualTo [] || {!((_hit select 2) isEqualTo _vehicle) && {!((_hit select 3) isEqualTo _vehicle)}}) exitWith {
                if (hasInterface) then { hintSilent "Hold it over the vehicle to place it there" };
                _result = false;
            };

            [_logic, "dropObject", [_object, _carrier, false]] call ALiVE_fnc_logistics;

            // upright on the vehicle, turned as it was carried
            private _up = vectorUp _vehicle;
            private _dir = vectorDir _object;
            _dir = vectorNormalized (_dir vectorDiff (_up vectorMultiply (_dir vectorDotProduct _up)));
            private _at = [_centre select 0, _centre select 1, ((_hit select 0) select 2) - ((_bb select 0) select 2) + 0.02];
            _object setPosWorld _at;

            // fixed where it stands: the offset is checked against where it ended up and corrected once
            private _offset = _vehicle worldToModel (ASLToAGL _at);
            private _dirInVehicle = _vehicle vectorWorldToModel _dir;
            _object attachTo [_vehicle, _offset];
            [_logic, "turnObject", [_object, [_dirInVehicle, [0, 0, 1]]]] call ALiVE_fnc_logistics;
            private _miss = _at vectorDiff (getPosWorld _object);
            if (vectorMagnitude _miss > 0.01) then {
                _offset = _offset vectorAdd (_vehicle vectorWorldToModel _miss);
                _object attachTo [_vehicle, _offset];
                [_logic, "turnObject", [_object, [_dirInVehicle, [0, 0, 1]]]] call ALiVE_fnc_logistics;
            };

            _object setVariable [QGVAR(CONTAINER), _vehicle, true];
            _object setVariable [QGVAR(PLACED), [_offset, _dirInVehicle], true];
            _vehicle setVariable [QGVAR(CARGO_PLACED), ((_vehicle getVariable [QGVAR(CARGO_PLACED), []]) - [objNull]) + [_object], true];

            [[_logic,"updateObject",[_vehicle,_object]],"ALIVE_fnc_logistics", false, false] call BIS_fnc_MP;
            [_logic, "watchPlaced", [_vehicle]] call ALiVE_fnc_logistics;

            _result = _vehicle;
        };

        // Turns an object where it is local, which is the only place setVectorDirAndUp takes effect: a crate the
        // server owns is turned there when a player carries or places it (#1143). Attached, the turn is relative.
        case "turnObject": {
            if (isnil "_args") exitwith {};
            _args params [["_object", objNull, [objNull]], ["_vectors", [], [[]]]];
            if (isNull _object || {count _vectors != 2}) exitWith {};
            if (local _object) then {
                _object setVectorDirAndUp _vectors;
            } else {
                [[_logic, _operation, _args],"ALIVE_fnc_logistics", _object, false] call BIS_fnc_MP;
            };
        };

        // Puts a just dropped object down where it is local: still, upright, at the spot dropObject chose, and kept from
        // touching its carrier for 3 s. Half a second on, if it has been thrown from the spot, it goes back.
        case "settleObject": {
            if (isnil "_args") exitwith {};
            _args params [["_object", objNull, [objNull]], ["_container", objNull, [objNull]], ["_at", [], [[]]], ["_up", [0, 0, 1], [[]]]];
            // placed on a vehicle, stowed or picked up again since: leave it
            private _moved = { !isNull (attachedTo _object) || {isObjectHidden _object} || {!isNil {_object getVariable QGVAR(CONTAINER)}} };
            if (isNull _object || {count _at != 3} || _moved) exitWith {};
            if !(local _object) exitWith {
                [[_logic, _operation, _args],"ALIVE_fnc_logistics", _object, false] call BIS_fnc_MP;
            };
            if !(isNull _container) then { _object disableCollisionWith _container };
            _object setVelocity [0, 0, 0];
            _object setPosATL _at;
            _object setVectorUp _up;
            _object setVelocity [0, 0, 0];
            [_object, _container, _at, _up, _moved] spawn {
                params ["_object", "_container", "_at", "_up", "_moved"];
                sleep 0.5;
                if (!isNull _object && {local _object} && {!(call _moved)} && {(_object distance2D _at) > 1 || {(vectorMagnitude velocity _object) > 3}}) then {
                    _object setVelocity [0, 0, 0];
                    _object setPosATL _at;
                    _object setVectorUp _up;
                    _object setVelocity [0, 0, 0];
                };
                sleep 2.5;
                if (!isNull _object && {!isNull _container}) then {
                    if (local _object) then { _object enableCollisionWith _container };
                    if (local _container) then { _container enableCollisionWith _object };
                };
            };
        };

        // A vehicle with something placed on it, deleted rather than destroyed (taken out of the world by the
        // Virtual AI System, a clean-up or Zeus), leaves what it carried standing where it was, on the ground (#1143)
        case "watchPlaced": {
            if (isnil "_args") exitwith {};
            if !(isServer) exitwith {
                [[_logic, _operation, _args],"ALIVE_fnc_logistics", false, false] call BIS_fnc_MP;
            };

            private _vehicle = _args param [0, objNull, [objNull]];
            if (isNull _vehicle || {!isNil {_vehicle getVariable QGVAR(EH_PLACEDDELETED)}}) exitWith {};

            _vehicle setVariable [QGVAR(EH_PLACEDDELETED), _vehicle addEventHandler ["Deleted", {
                params ["_vehicle"];
                {
                    if (!isNull _x) then {
                        detach _x;
                        _x setVariable [QGVAR(PLACED), nil, true];
                        _x setVariable [QGVAR(CONTAINER), nil, true];
                        private _at = getPosATL _x;
                        _at set [2, 0];
                        _x setPosATL _at;
                        _x setVectorUp surfaceNormal _at;
                        if (!isnil QMOD(SYS_LOGISTICS)) then { [MOD(SYS_LOGISTICS), "updateObject", [_x]] call ALiVE_fnc_logistics };
                    };
                } forEach (_vehicle getVariable [QGVAR(CARGO_PLACED), []]);
            }]];
        };

        // A placed object back off its vehicle and into the player's hands (#1143)
        case "takeObject": {
            if (isnil "_args") exitwith {};

            private _object = _args param [0, objNull, [objNull]];
            private _carrier = _args param [1, objNull, [objNull]];
            private _vehicle = _object getVariable [QGVAR(CONTAINER), objNull];
            if (isNull _object || {(_object getVariable [QGVAR(PLACED), []]) isEqualTo []}) exitWith { _result = false };
            // not off a vehicle on the move, into the player's hands
            if (!isNull _vehicle && {abs (speed _vehicle) > 5}) exitWith {
                if (hasInterface) then { hintSilent "Wait until the vehicle stops" };
                _result = false;
            };

            detach _object;
            _object setVariable [QGVAR(PLACED), nil, true];
            _object setVariable [QGVAR(CONTAINER), nil, true];
            if (!isNull _vehicle) then {
                _vehicle setVariable [QGVAR(CARGO_PLACED), (_vehicle getVariable [QGVAR(CARGO_PLACED), []]) - [_object, objNull], true];
            };

            _result = [_logic, "carryObject", [_object, _carrier]] call ALiVE_fnc_logistics;
            if (isNil "_result") then {
                // can't be carried after all (another load in hand): set it down beside the vehicle
                private _down = _carrier getPos [1.5, getDir _carrier];
                _down set [2, 0];
                _object setPosATL _down;
                [[_logic,"updateObject",[_vehicle,_object]],"ALIVE_fnc_logistics", false, false] call BIS_fnc_MP;
                _result = objNull;
            };
        };

        case "dropObject": {
            if (isnil "_args") exitwith {};

            private ["_object","_container","_objectID","_containerID"];

            _object = _args param [0, objNull, [objNull]];
            _container = _args param [1, objNull, [objNull]];
            // false from placeObject and stowObject, which move the object on themselves: detach only
            private _onGround = _args param [2, true, [true]];

            _objectID = [_logic,"id",_object] call ALiVE_fnc_logistics;
            _containerID = [_logic,"id",_container] call ALiVE_fnc_logistics;

            _object setvariable [QGVAR(CONTAINER),nil,true];
            _container setvariable [QGVAR(CARGO),(_container getvariable [QGVAR(CARGO),[]]) - [_object],true];

            // Detach and put it down on the ground, clear of the carrier and of anything solid (Jman, 27 Nov: a carried
            // Mk6 put down inside something was thrown into the air with the player). A carried object passes through
            // walls, crates and rocks, so where it was held can be inside one, and the physics then throws it out hard.
            // It goes where it was held if that spot is clear and not too steep, otherwise to the nearest clear, flatter
            // spot in front of the carrier, and stands still and upright there.
            // The engine can hand a carried object to the carrier's machine part way through the carry (a server Mk6
            // became the player's), and a drop around that change once threw the player 168 m: the two don't touch
            // for a moment either side of the drop.
            private _heldAt = getPosATL _object;
            if (!_onGround) exitWith {
                // as before: detached and set where it is, so the engine places it afresh
                detach _object;
                _object setpos getpos _object;
                _object setposATL [getposATL _object select 0, getposATL _object select 1, if !(isNull _container) then {getposATL _container select 2} else {getposATL _object select 2}];
                if (isNil "_ALiVE_logisticsRestoring") then { [[_logic,"updateObject",[_container,_object]],"ALIVE_fnc_logistics", false, false] call BIS_fnc_MP };
                _result = _object;
            };
            if (!isNull _container && {local _container}) then {
                _container disableCollisionWith _object;
                [_container, _object] spawn { params ["_c", "_o"]; sleep 3; if (!isNull _c && {!isNull _o} && {local _c}) then { _c enableCollisionWith _o } };
            };
            detach _object;
            private _r = ((boundingBoxReal _object) select 2) max 0.5;
            private _carrierAt = if (isNull _container) then { _heldAt } else { getPosATL _container };
            private _clear = {
                params ["_p"];
                !(surfaceIsWater _p)
                && {(surfaceNormal _p select 2) > 0.94}
                && {isNull _container || {(_p distance2D _container) > (_r + 0.6)}}
                && {(nearestObjects [_p, ["AllVehicles", "Static", "ThingX", "Building"], _r + 8]) findIf {
                    !(_x isEqualTo _object) && {!(_x isEqualTo _container)} && {!(_x isKindOf "Man")} && {!(_x in attachedObjects _container)}
                    && {(_x distance2D _p) < (_r + ((((boundingBoxReal _x) select 2) * 0.7) max 0.3))}
                } == -1}
            };
            private _at = [_heldAt select 0, _heldAt select 1, 0];
            if !([_at] call _clear) then {
                private _dir = if (isNull _container) then { getDir _object } else { getDir _container };
                private _found = [];
                {
                    private _dist = _x;
                    {
                        private _p = _carrierAt getPos [_dist, _dir + _x];
                        _p set [2, 0];
                        if ([_p] call _clear) exitWith { _found = _p };
                    } forEach [0, 30, -30, 60, -60, 90, -90, 135, -135, 180];
                    if (_found isNotEqualTo []) exitWith {};
                } forEach [_r + 1, _r + 2, _r + 3.5, _r + 5, _r + 7];
                // nowhere clear: where it was held, as before
                if (_found isNotEqualTo []) then { _at = _found };
            };
            private _up = [[0, 0, 1], surfaceNormal _at] select ((surfaceNormal _at select 2) > 0.94);
            _object setPosATL _at;
            _object setVectorUp _up;
            // and again where it is simulated, which can be another machine
            [_logic, "settleObject", [_object, _container, _at, _up]] call ALiVE_fnc_logistics;

            [[_logic,"updateObject",[_container,_object]],"ALIVE_fnc_logistics", false, false] call BIS_fnc_MP;

            _result = _object;
        };

        case "stowObject": {
            if (isnil "_args") exitwith {};

            //Do it globally so all clients are updated correctly all the time
            if !(isServer) exitwith {
                [[_logic, _operation, _args],"ALIVE_fnc_logistics", false, false] call BIS_fnc_MP;
            };

            private ["_object","_container","_objectID","_containerID"];

            _object = _args param [0, objNull, [objNull]];
            _container = _args param [1, objNull, [objNull]];

            _objectID = [_logic,"id",_object] call ALiVE_fnc_logistics;
            _containerID = [_logic,"id",_container] call ALiVE_fnc_logistics;

            if !([_object,_container] call ALiVE_fnc_canStow) exitwith {};

            [_logic,"dropObject",[_object,player,false]] call ALiVE_fnc_logistics;

            _object setvariable [QGVAR(CONTAINER),_container,true];
            _container setvariable [QGVAR(CARGO),(_container getvariable [QGVAR(CARGO),[]]) + [_object],true];

            if (isMultiplayer && isServer) then {_object hideObjectGlobal true; _object enableSimulationGlobal false} else {_object hideObjectGlobal true; _object enableSimulation false};

            [_logic,"updateObject",[_container,_object]] call ALIVE_fnc_logistics;

            _result = _container;
        };

        case "stowObjects": {
            if (isnil "_args") exitwith {};

            private ["_object","_container","_objectID","_containerID"];

            _object = _args param [0, objNull, [objNull]];
            _container = _args param [1, objNull, [objNull]];

            _objectID = [_logic,"id",_object] call ALiVE_fnc_logistics;
            _containerID = [_logic,"id",_container] call ALiVE_fnc_logistics;

            {[_logic,"stowObject",[_x,_container]] call ALiVE_fnc_logistics} foreach (nearestObjects [_container, GVAR(STOWABLE) select 1, 15]);

            _result = _container;
        };

        case "unloadObject": {
            if (isnil "_args") exitwith {};

            //Do it globally so all clients are updated correctly all the time
            if !(isServer) exitwith {
                [[_logic, _operation, _args],"ALIVE_fnc_logistics", false, false] call BIS_fnc_MP;
            };

            private ["_object","_container","_objectID","_containerID"];

            _object = _args param [0, objNull, [objNull]];
            _container = _args param [1, objNull, [objNull]];

            _objectID = [_logic,"id",_object] call ALiVE_fnc_logistics;
            _containerID = [_logic,"id",_container] call ALiVE_fnc_logistics;

            if ([_object,_container] call ALiVE_fnc_canStow) exitwith {};

            _object setvariable [QGVAR(CONTAINER),nil,true];
            _container setvariable [QGVAR(CARGO),(_container getvariable [QGVAR(CARGO),[]]) - [_object],true];

            if (isMultiplayer && isServer) then {_object hideObjectGlobal false; _object enableSimulationGlobal true} else {_object hideObjectGlobal false; _object enableSimulation true};

            _object setpos (
            [
                getpos _container, // center position
                (sizeOf typeOf _container) + (sizeOf typeOf _object), // minimum distance
                (sizeOf typeOf _container) + (sizeOf typeOf _object * 4), // maximum distance
                sizeOf typeOf _object, // minimum to nearest object
                0, // water mode
                1, // gradient
                0, // shore mode
                [], // blacklist
                [
                    _container getpos [(sizeOf typeOf _container) + (sizeOf typeOf _object * 4), random(360)], // default position on land
                    _container getpos [(sizeOf typeOf _container) + (sizeOf typeOf _object * 4), random(360)] // default position on water
                ]
            ] call BIS_fnc_findSafePos);

            [_logic,"updateObject",[_container,_object]] call ALIVE_fnc_logistics;

            _result = _container;
        };

        case "unloadObjects": {
            if (isnil "_args") exitwith {};

            private ["_object","_container","_objectID","_containerID"];

            _object = _args param [0, objNull, [objNull]];
            _container = _args param [1, objNull, [objNull]];

            // if (isNull _container) then {_container = _object};

            _objectID = [_logic,"id",_object] call ALiVE_fnc_logistics;
            _containerID = [_logic,"id",_container] call ALiVE_fnc_logistics;

            {[_logic,"unloadObject",[_x,_container]] call ALiVE_fnc_logistics} foreach (_container getvariable [QGVAR(CARGO),[]]);

            _result = _container;
        };

        case "towObject": {
            if (isnil "_args") exitwith {};

            private ["_object","_container","_objectID","_containerID"];

            _object = _args param [0, objNull, [objNull]];
            _container = _args param [1, objNull, [objNull]];

            _objectID = [_logic,"id",_object] call ALiVE_fnc_logistics;
            _containerID = [_logic,"id",_container] call ALiVE_fnc_logistics;

            if !([_object,_container] call ALiVE_fnc_canTow) exitwith {};

            _object attachTo [_container, [
                0,
                (boundingBox _container select 0 select 1) + (boundingBox _container select 0 select 1) + 2,
                (boundingBox _container select 0 select 2) - (boundingBox _container select 0 select 2) + 0.4
            ]];

            _object setvariable [QGVAR(CONTAINER),_container,true];
            _container setvariable [QGVAR(CARGO_TOW),(_container getvariable [QGVAR(CARGO_TOW),[]]) + [_object],true];

            if (isNil "_ALiVE_logisticsRestoring") then { [[_logic,"updateObject",[_container,_object]],"ALIVE_fnc_logistics", false, false] call BIS_fnc_MP };

            _result = _container;
        };

        case "untowObject": {
            if (isnil "_args") exitwith {};

            private ["_object","_container","_objectID","_containerID"];

            _object = _args param [0, objNull, [objNull]];
            _container = _args param [1, objNull, [objNull]];

            _objectID = [_logic,"id",_object] call ALiVE_fnc_logistics;
            _containerID = [_logic,"id",_container] call ALiVE_fnc_logistics;

            if ([_object,_container] call ALiVE_fnc_canTow) exitwith {};

            _object setvariable [QGVAR(CONTAINER),nil,true];
            _container setvariable [QGVAR(CARGO_TOW),(_container getvariable [QGVAR(CARGO_TOW),[]]) - [_object],true];

            detach _object;
            _object setposATL [getposATL _object select 0, getposATL _object select 1,0];

            [[_logic,"updateObject",[_container,_object]],"ALIVE_fnc_logistics", false, false] call BIS_fnc_MP;

            _result = _container;
        };

        case "liftObject": {
            if (isnil "_args") exitwith {};

            private ["_object","_container","_objectID","_containerID"];

            _object = _args param [0, objNull, [objNull]];
            _container = _args param [1, objNull, [objNull]];

            _objectID = [_logic,"id",_object] call ALiVE_fnc_logistics;
            _containerID = [_logic,"id",_container] call ALiVE_fnc_logistics;

            if !([_object,_container] call ALiVE_fnc_canLift) exitwith {};

            _object attachTo [
                _container,
                [0,0,(boundingBox _container select 0 select 2) - (boundingBox _object select 0 select 2) - (getPos _container select 2) + 0.5]
            ];

            _object setvariable [QGVAR(CONTAINER),_container,true];
            _container setvariable [QGVAR(CARGO_LIFT),(_container getvariable [QGVAR(CARGO_LIFT),[]]) + [_object],true];

            if (isNil "_ALiVE_logisticsRestoring") then { [[_logic,"updateObject",[_container,_object]],"ALIVE_fnc_logistics", false, false] call BIS_fnc_MP };

            _result = _container;
        };

        case "releaseObject": {
            if (isnil "_args") exitwith {};

            private ["_object","_container","_objectID","_containerID"];

            _object = _args param [0, objNull, [objNull]];
            _container = _args param [1, objNull, [objNull]];

            _objectID = [_logic,"id",_object] call ALiVE_fnc_logistics;
            _containerID = [_logic,"id",_container] call ALiVE_fnc_logistics;

            if ([_object,_container] call ALiVE_fnc_canLift) exitwith {};

            _object setvariable [QGVAR(CONTAINER),nil,true];
            _container setvariable [QGVAR(CARGO_LIFT),(_container getvariable [QGVAR(CARGO_LIFT),[]]) - [_object],true];

            detach _object;
            _object setposATL [getposATL _object select 0, getposATL _object select 1,0];

            [[_logic,"updateObject",[_container,_object]],"ALIVE_fnc_logistics", false, false] call BIS_fnc_MP;

            _result = _container;
        };

        case "fillContainer": {
            if (isnil "_args") exitwith {};

            //Do it globally so all clients are updated correctly all the time
            if !(isServer) exitwith {
                [[_logic, _operation, _args],"ALIVE_fnc_logistics", false, false] call BIS_fnc_MP;
            };

            private ["_container","_containerID","_list"];

            _container = _args param [0, objNull, [objNull]];
            _list = _args param [1, [], [[]]];

            if (count _list == 0) exitwith {};

            _containerID = [_logic,"id",_container] call ALiVE_fnc_logistics;

            {
                private ["_object","_objectID"];

                _object = _x createVehicle ([getposATL _container,50] call CBA_fnc_RandPos);
                _objectID = [_logic,"id",_object] call ALiVE_fnc_logistics;

                _object setvariable [QGVAR(CONTAINER),_container,true];
                _container setvariable [QGVAR(CARGO),(_container getvariable [QGVAR(CARGO),[]]) + [_object],true];

                if (isMultiplayer && isServer) then {_object hideObjectGlobal true; _object enableSimulationGlobal false} else {_object hideObjectGlobal true; _object enableSimulation false};

                _list set [_foreachIndex,_object];
            } foreach _list;

            //ordered by players: a vehicle driving into or over one of these crates doesn't destroy it (#1306)
            {
                _x setVariable [QGVAR(ORDERED), true];
                [_x] call ALiVE_fnc_protectCrate;
            } forEach ([_container] + _list);

            //a delivery for players (Player Resupply, Military Logistics): kept, the crates and what carries them (#1210)
            [_logic,"keep",[_container] + _list] call ALIVE_fnc_logistics;

            _result = _list;
        };

        case "clearContainer": {
            if (isnil "_args") exitwith {};

            //Do it globally so all clients are updated correctly all the time
            if !(isServer) exitwith {
                [[_logic, _operation, _args],"ALIVE_fnc_logistics", false, false] call BIS_fnc_MP;
            };

            private ["_container","_containerID"];

            _container = [_args] param [0, objNull, [objNull]];
            _containerID = [_logic,"id",_container] call ALiVE_fnc_logistics;

            _list = _container getvariable [QGVAR(CARGO),[]];

            if (count _list == 0) exitwith {};

            {[_logic,"removeObject",_x] call ALIVE_fnc_logistics; deleteVehicle _x} foreach _list;

            _container setvariable [QGVAR(CARGO),[],true];

            [_logic,"updateObject",[_container]] call ALIVE_fnc_logistics;

            _result = _list;
        };

        case "addAction": {
            private ["_object","_operation","_id","_condition","_text","_input","_container","_die"];

            _object = _args param [0, objNull, [objNull,[]]];
            _operation = _args param [1, "", [""]];

            switch (typename _object) do {
                case ("ARRAY") : {_object = _object select 0};
                default {};
            };

            switch (_operation) do {
                case ("carryObject") : {
                    _text = "Carry object";
                    _input = {(nearestObjects [_this select 1, ALiVE_SYS_LOGISTICS_CARRYABLE select 1, 5]) select 0};
                    _container = {_this select 1};
                    _condition = "private _nearestObject = (nearestObjects [_target, ALiVE_SYS_LOGISTICS_CARRYABLE select 1, 10]) select 0; alive _target && {_nearestObject distance _target < 5} && {isnil {_nearestObject getvariable 'ALiVE_SYS_LOGISTICS_CONTAINER'}} && {[_nearestObject,_target] call ALiVE_fnc_canCarry}";
                };
                case ("dropObject") : {
                    _text = "Drop object";
                    _input = {
                        private _player = _this select 1;
                        private _objs = attachedObjects _player;
                        private _result = objNull;

                        //See comment below regarding "Drop-object"-action. Needed if all attached objs should be droppable
                        /*
                        {
                            if (!isNull _x) exitWith {
                                _result = _x;
                            };
                        } forEach _objs;
                        */

                        if (isNull _result) then {
                            _result = (_player getVariable ["ALiVE_SYS_LOGISTICS_CARGO",[]]) select 0;
                        };

                        _result;
                    };
                    _container = {_this select 1};
                    //Enable to show "Drop object"-action as soon as any object is attached! If anything goes wrong player is able to detach all objects.
                    //_condition = "alive _target && {vehicle _target == _originalTarget} && {{!isnull _x} count (attachedObjects _target) > 0 || {count (_target getvariable ['ALiVE_SYS_LOGISTICS_CARGO',[]]) > 0}}";
                    
                    //Show "Drop object"-action only if player is carrying something.
                    _condition = "alive _target && {vehicle _target == _originalTarget} && {count (_target getvariable ['ALiVE_SYS_LOGISTICS_CARGO',[]]) > 0}";
                };
                case ("unloadObjects") : {
                    _text = "Load out cargo";
                    _input = {cursortarget};
                    _container = {((nearestObjects [_this select 1, ALiVE_SYS_LOGISTICS_STOWABLE select 0, 8]) select 0)};
                    _condition = "alive _target && {cursortarget distance _target < 5} && {count (cursortarget getvariable ['ALiVE_SYS_LOGISTICS_CARGO',[]]) > 0}";
                };
                case ("stowObjects") : {
                    _text  = "Stow in cargo";
                    _input = {objNull};
                    _container = {cursortarget};
                    _condition = "alive _target && {cursortarget distance _target < 5} && {[((nearestObjects [cursortarget, ALiVE_SYS_LOGISTICS_STOWABLE select 1, 8]) select 0),cursortarget] call ALiVE_fnc_canStow}";
                };
                case ("towObject") : {
                    _text  = "Tow object";
                    _input = {cursortarget};
                    _container = {((nearestObjects [_this select 1, ALiVE_SYS_LOGISTICS_TOWABLE select 0, 15]) select 0)};
                    _condition = "alive _target && {cursortarget distance player < 5} && {[cursortarget,(nearestObjects [cursortarget, ALiVE_SYS_LOGISTICS_TOWABLE select 0, 15]) select 0] call ALiVE_fnc_canTow}";
                };
                case ("untowObject") : {
                    _text  = "Untow object";
                    _input = {cursortarget};
                    _container = {attachedTo cursortarget};
                    _condition = "alive _target && {cursortarget distance _target < 5} && {{_x == cursortarget} count ((attachedTo cursortarget) getvariable ['ALiVE_SYS_LOGISTICS_CARGO_TOW',[]]) > 0}";
                };
                case ("liftObject") : {
                    _text  = "Lift object";
                    _input = {((nearestObjects [vehicle (_this select 1), ALiVE_SYS_LOGISTICS_LIFTABLE select 1, 15]) select 0)};
                    _container = {vehicle (_this select 1)};
                    _condition = "alive _target && {(getposATL (vehicle _target) select 2) > 10} && {(getposATL (vehicle _target) select 2) < 20} && {[(nearestObjects [vehicle (_target), ALiVE_SYS_LOGISTICS_LIFTABLE select 1, 20]) select 0, vehicle _target] call ALiVE_fnc_canLift}";
                };
                case ("placeObject") : {
                    _text  = "Place on vehicle";
                    _input = {((_this select 1) getvariable ['ALiVE_SYS_LOGISTICS_CARGO',[]]) select 0};
                    _container = {cursorObject};
                    _condition = "alive _target && {vehicle _target == _target} && {count (_target getvariable ['ALiVE_SYS_LOGISTICS_CARGO',[]]) > 0} && {private _v = cursorObject; !isNull _v && {alive _v} && {_v distance _target < 6} && {(['LandVehicle','Ship','Air'] findIf {_v isKindOf _x}) > -1} && {!(_v in (_target getvariable ['ALiVE_SYS_LOGISTICS_CARGO',[]]))}}";
                };
                case ("takeObject") : {
                    _text  = "Take off vehicle";
                    _input = {cursorObject};
                    _container = {_this select 1};
                    _condition = "alive _target && {vehicle _target == _target} && {count (_target getvariable ['ALiVE_SYS_LOGISTICS_CARGO',[]]) == 0} && {cursorObject distance _target < 5} && {(cursorObject getvariable ['ALiVE_SYS_LOGISTICS_PLACED',[]]) isNotEqualTo []} && {abs (speed (attachedTo cursorObject)) <= 5}";
                };
                case ("releaseObject") : {
                    _text  = "Release object";
                    // what it lifted, not a crate placed on it (#1143)
                    _input = {((vehicle (_this select 1)) getvariable ['ALiVE_SYS_LOGISTICS_CARGO_LIFT',[]]) select 0};
                    _container = {vehicle (_this select 1)};
                    _condition = "alive _target && {(getposATL (vehicle _target) select 2) > 10} && {(getposATL (vehicle _target) select 2) < 20} && {count ((vehicle _target) getvariable ['ALiVE_SYS_LOGISTICS_CARGO_LIFT',[]]) > 0}";
                };
                default {_die = true};
            };

            if !(isnil "_die") exitwith {_result = -1};

            _id = _object addAction [
                (_text) call ALiVE_fnc_actionTitle,
                {
                    private _used = [_this call (_this select 3 select 1), _this call (_this select 3 select 2)];
                    [MOD(SYS_LOGISTICS), (_this select 3 select 0), _used] call ALiVE_fnc_logistics;
                    //a player used it: kept for players (#1210), with what it was stowed in or took on
                    [MOD(SYS_LOGISTICS), "keep", _used select { _x isEqualType objNull && {!isNull _x} }] call ALiVE_fnc_logistics;
                },
                [_operation,_input,_container],
                1,
                false,
                true,
                "",
                _condition
            ];

            _object setvariable [format["ALiVE_SYS_LOGISTICS_%1",_operation],_id];

            _result = _id;
        };

        case "removeAction": {
            if (isnil "_args") exitwith {};

            private ["_object","_operation","_id"];

            _object = _args param [0, objNull, [objNull,[]]];
            _operation = _args param [1, "", [""]];

            _id = _object getvariable [format["ALiVE_SYS_LOGISTICS_%1",_operation],-1];
            _object setvariable [format["ALiVE_SYS_LOGISTICS_%1",_operation],nil];
            _object removeAction _id;

            _result = _id;
        };

        case "addActions": {
            if !(hasInterface) exitwith {};

            _result = call GVAR(ACTIONS);
        };

        // Copy of removeActions with BIS_fnc_MP call removed
        // Aim to avoid recurring call
        case "removeActionsTerm": {
            if (hasInterface) then {
                _args = _this param [2, player, [objNull]];

                [_logic,"removeAction",[_args,"carryObject"]] call ALiVE_fnc_logistics;
                [_logic,"removeAction",[_args,"dropObject"]] call ALiVE_fnc_logistics;
                [_logic,"removeAction",[_args,"placeObject"]] call ALiVE_fnc_logistics;
                [_logic,"removeAction",[_args,"takeObject"]] call ALiVE_fnc_logistics;
                [_logic,"removeAction",[_args,"stowObjects"]] call ALiVE_fnc_logistics;
                [_logic,"removeAction",[_args,"unloadObjects"]] call ALiVE_fnc_logistics;
                [_logic,"removeAction",[_args,"towObject"]] call ALiVE_fnc_logistics;
                [_logic,"removeAction",[_args,"untowObject"]] call ALiVE_fnc_logistics;
                [_logic,"removeAction",[_args,"liftObject"]] call ALiVE_fnc_logistics;
                [_logic,"removeAction",[_args,"releaseObject"]] call ALiVE_fnc_logistics;

                _args setvariable [QGVAR(ACTIONS),nil];
            };
            _result = false;
        };

        case "removeActions": {

            _args = _this param [2, player, [objNull]];

            if !(hasInterface) exitwith {
                [[_logic, "removeActionsTerm", _args],"ALIVE_fnc_logistics", owner _args, false] call BIS_fnc_MP;
            };

            [_logic,"removeAction",[_args,"carryObject"]] call ALiVE_fnc_logistics;
            [_logic,"removeAction",[_args,"dropObject"]] call ALiVE_fnc_logistics;
            [_logic,"removeAction",[_args,"placeObject"]] call ALiVE_fnc_logistics;
            [_logic,"removeAction",[_args,"takeObject"]] call ALiVE_fnc_logistics;
            [_logic,"removeAction",[_args,"stowObjects"]] call ALiVE_fnc_logistics;
            [_logic,"removeAction",[_args,"unloadObjects"]] call ALiVE_fnc_logistics;
            [_logic,"removeAction",[_args,"towObject"]] call ALiVE_fnc_logistics;
            [_logic,"removeAction",[_args,"untowObject"]] call ALiVE_fnc_logistics;
            [_logic,"removeAction",[_args,"liftObject"]] call ALiVE_fnc_logistics;
            [_logic,"removeAction",[_args,"releaseObject"]] call ALiVE_fnc_logistics;

            _args setvariable [QGVAR(ACTIONS),nil];

            _result = false;
        };

        case "setEH" : {
            if (isnil "_args") exitwith {};

            private ["_objects"];

            switch (typeName _args) do {
                case ("OBJECT") : {_objects = [_args]};
                case ("ARRAY") : {_objects = _args};
                case ("STRING") : {_objects = []};
                default {_objects = _args};
            };

            if (typeName _args == "STRING") exitWith {
                switch _args do {
                    case (QGVAR(BUILDINGCHANGED)) : {

                        _result = addMissionEventHandler ["BuildingChanged",
                        {
                            params ["_from", "_to", "_isRuins"];

                            if (damage _from >= 1) then {
                                [ALiVE_SYS_LOGISTICS,"keep",[_from]] call ALIVE_fnc_logistics;
                            };

                            if (!isnil QMOD(SYS_LOGISTICS) && {MOD(SYS_LOGISTICS) getvariable [QGVAR(LISTENER),false]}) then {
                                ["SYS LOGISTICS EH BUILDINGCHANGED firing"] call ALiVE_fnc_dumpR;
                            };
                        }];
                    };
                };

                _result;
            };

            {
                private ["_object"];

                _object = _x;

                //All Localities
                _object setvariable [QGVAR(EH_KILLED), _object getvariable [QGVAR(EH_KILLED), _object addEventHandler ["Killed", {

                        _object = _this select 0;

                        if (isPlayer _object) then {
                            if (vehicle _object == _object) then {
	                            //Drop object if player is carrying while beeing killed
	                            {[MOD(SYS_LOGISTICS),"dropObject",[_x,_object]] call ALIVE_fnc_logistics} foreach (_object getvariable [QGVAR(CARGO),[]]);
                            } else {
                                //Update vehicle if player is in a vehicle
		                        [MOD(SYS_LOGISTICS),"keep",[vehicle _object]] call ALIVE_fnc_logistics;
                            };

                            //Deactivate actions, remembering they were on so the respawned player gets them back
                            _object setVariable [QGVAR(HADACTIONS), !isNil {_object getVariable QGVAR(ACTIONS)}];
                            [MOD(SYS_LOGISTICS),"removeActions",_object] call ALIVE_fnc_logistics;
                        };

                        //Update object to persist the destroyed state
                        [MOD(SYS_LOGISTICS),"updateObject",[_object]] call ALIVE_fnc_logistics;

                        if (!isnil QMOD(SYS_LOGISTICS) && {MOD(SYS_LOGISTICS) getvariable [QGVAR(LISTENER),false]}) then {
                            ["SYS LOGISTICS EH Killed firing"] call ALiVE_fnc_dumpR;
                        };
                }]]];

                //Clientside only section
                if (hasInterface) then {
                    //apply these EHs on players
                    _object setvariable [QGVAR(EH_INVENTORYCLOSED),_object getvariable [QGVAR(EH_INVENTORYCLOSED),

                        _object addEventHandler ["InventoryClosed", {
                            if !((_this select 1) isKindOf "Man") then {[ALiVE_SYS_LOGISTICS,"keep",[_this select 1]] call ALIVE_fnc_logistics};
                            if (!isnil QMOD(SYS_LOGISTICS) && {MOD(SYS_LOGISTICS) getvariable [QGVAR(LISTENER),false]}) then {["SYS LOGISTICS EH InventoryClosed firing"] call ALiVE_fnc_dumpR};
                        }]
                    ]];
                };

                //Serverside only section
                if (isServer) then {
                    //A crate players ordered can't be destroyed by a vehicle (#1306): one collected at a Logistics Hub is told by
                    //its key, which the save keeps, one delivered by the mark set in "fillContainer"
                    if ((_object getVariable [QGVAR(ORDERED), false]) isEqualTo true || {(_object getVariable [QGVAR(ID), ""]) find "_collect_" > -1}) then {
                        [_object] call ALiVE_fnc_protectCrate;
                    };

                    //ACE removes a trench by deleting it, with no event to say so, so a stored
                    //trench takes itself out of the store as it goes or a reload brings it back.
                    //Set once: setEH runs again on an object every time the store is applied.
                    if ((["ACE_envelope_small","ACE_envelope_big"] findIf {_object isKindOf _x}) > -1 && {isNil {_object getVariable QGVAR(EH_DELETED)}}) then {
                        _object setVariable [QGVAR(EH_DELETED), _object addEventHandler ["Deleted", {
                            if (!isnil QMOD(SYS_LOGISTICS)) then {[MOD(SYS_LOGISTICS),"removeObject",[_this select 0]] call ALIVE_fnc_logistics};
                        }]];
                    };

                    //apply these EHs on vehicles
                    if ({_object isKindOf _x} count ["LandVehicle","Air","Ship"] > 0) then {

                        _object setvariable [QGVAR(EH_GETOUT), _object getvariable [QGVAR(EH_GETOUT), _object addEventHandler ["GetOut",
                            {
                                if (isPlayer (_this select 2) && {!((_this select 1) == "cargo")}) then {
                                    private _blacklist = if !(isNil QMOD(SYS_LOGISTICS)) then {MOD(SYS_LOGISTICS) getVariable ["blacklist", DEFAULT_BLACKLIST]} else {[]};
                                    if !(typeof (_this select 0) in _blacklist) then {
                                        [ALiVE_SYS_LOGISTICS,"keep",[_this select 0]] call ALIVE_fnc_logistics;
                                        if (!isnil QMOD(SYS_LOGISTICS) && {MOD(SYS_LOGISTICS) getvariable [QGVAR(LISTENER),false]}) then {
                                            ["SYS LOGISTICS EH Getout firing"] call ALiVE_fnc_dumpR
                                        };
                                    };
                                };
                            }
                        ]]];
                    };
                };
            } foreach _objects;

            _result = _objects;
        };

        case "allObjects" : {
            // isNull on the array of arguments threw, so asking with a position never worked.
            if (isnil "_args" || {!(_args isEqualType [])}) then {_args = []};

            private ["_position","_radius","_list","_objects"];

            _position = _args param [0, getArray(configFile >> "CfgWorlds" >> worldName >> "centerPosition")];
            // a terrain with no centerPosition in its config gave [] here, and every distance test below
            // failed: 11 "0 elements provided, 3 expected" errors at each start (an older Ivanivokova, 19 Nov)
            if !(_position isEqualType [] && {count _position >= 2}) then { _position = [worldSize / 2, worldSize / 2, 0] };
            _radius = _args param [1, 30000];
            // "Ship" too: without it an Eden boat got no key at start, only when a player left it,
            // keyed by where it was left. Nothing claimed that key on the next load, so the boat
            // stayed at its start spot and a second one was made where it had been left.
            _list = _args param [2, ["Reammobox_F","Static","ThingX","LandVehicle","Air","Ship"]];

            _objects = [];
            {
                private ["_object"];

                _object = _x;
                if ((_x distance _position <= _radius) && {({_object iskindOf _x} count _list) > 0}) then {
                    _objects pushback _object;
                };
            } foreach (allMissionObjects "");

            _result = _objects;
        };

        case "destroy": {
            [[_logic, "destroyGlobal"],"ALIVE_fnc_logistics",true, false] call BIS_fnc_MP;
        };

        case "destroyGlobal": {

            MOD(SYS_LOGISTICS) = _logic;

            //Remove Actions on clients
            if (hasInterface) then {
                    {[_logic,"removeAction",[player,_x]] call ALiVE_fnc_logistics} foreach ["carryObject","dropObject","stowObjects","unloadObjects","towObject","untowObject","liftObject","releaseObject"];

                    // remove main menu
                    [
                            "player",
                            [] call ALiVE_fnc_menuKeys,
                            -9500,
                            [
                                    "call ALIVE_fnc_logisticsMenuDef",
                                    ["main", "alive_flexiMenu_rscPopup"]
                            ]
                    ] call CBA_fnc_flexiMenu_Remove;
            };

            //delay
            sleep 1;

            //Delete class
            if (isServer) then {

                    _logic setVariable ["super", nil];
                    _logic setVariable ["class", nil];
                    _logic setVariable ["init", nil];

                    [_logic,"destroy"] call SUPERCLASS;
            };
        };

        case "state" : {
            private _stateT0 = diag_tickTime;
            //read by a save: a Combat Support ground vehicle is driven by its AI crew, and a vehicle's spot is
            //only taken when a player gets out of a crew seat, so every save kept its old one and a load put it
            //back there (AshTray on Discord, 4 Nov). Take the spot of each one already in the store now.
            //Aircraft are left as they are, so none is saved in the air.
            //Every other object was the same: only taken when a player used one of ALiVE's own actions or got
            //out, so a Zeus move, ACE carry, drag or cargo, or a crate pushed into a hangar loaded back where it
            //had been before (kawi on Discord, 17 Nov). So every object already in the store is taken as it is
            //now, apart from an aircraft in the air and anything hidden or fixed to something else (stowed,
            //carried or in a vehicle's cargo). A crate in a vehicle's ACE cargo is saved beside that vehicle,
            //so it isn't lost at the spot it was loaded from. Dropped items a player has picked up since
            //leave the store, or the load put them back.
            if (isnil "_args" && {isServer} && {!isnil QGVAR(STORE)}) then {
                private _ids = GVAR(STORE) select 1;
                private _live = createHashMap;
                private _fresh = [];
                private _inAceCargo = [];
                private _kinds = ["ReammoBox", "ReammoBox_F", "WeaponHolder", "ThingX", "LandVehicle", "Air", "Ship", "StaticWeapon"];
                //A vehicle's ACE cargo is saved with the vehicle (#1186): body bags, crates and ACE's own spare
                //wheels go back into it at the load, not on the ground beside it. A vehicle in the store keeps the
                //list in its record (aceCargoRead); one ALiVE's profiles own keeps it in its profile, which the
                //profile save reads from the live vehicle. What is in either kind's cargo is not saved on its own,
                //so a crate that had a record of its own loses it (the pass for deleted objects below takes it)
                private _taken = [];
                private _gated = [];
                if (!isNil "ace_cargo_fnc_loadItem") then {
                    {
                        private _carrier = _x;
                        private _cid = _carrier getVariable [QGVAR(ID), ""];
                        private _stored = _cid isEqualType "" && {_cid in _ids};
                        // a vehicle from the start that nobody has driven, with something loaded into it, goes in the store
                        // too (#1324): left out, what it held was set down behind it at the load and ACE gave it a new spare
                        if (!_stored && {isNil {_carrier getVariable "profileID"}} && {alive _carrier} && {!(_carrier isKindOf "Air" && {((getPosATL _carrier) select 2) > 2})}
                            && {((_carrier getVariable ["ace_cargo_loaded", []]) findIf { _x isEqualType objNull && {!isNull _x} }) > -1}
                            && {[_logic, "gate", _carrier] call ALiVE_fnc_logistics}) then {
                            [_logic, "updateObject", [_carrier]] call ALiVE_fnc_logistics;
                            _cid = _carrier getVariable [QGVAR(ID), ""];
                            _stored = _cid isEqualType "" && {_cid in _ids};
                        };
                        if (_stored || {!isNil {_carrier getVariable "profileID"}}) then {
                            { if (_x isEqualType objNull && {!isNull _x}) then { _taken pushBack _x } } forEach (_carrier getVariable ["ace_cargo_loaded", []]);
                            private _rec = if (_stored) then { [GVAR(STORE), _cid] call ALiVE_fnc_HashGet } else { nil };
                            if (!isNil "_rec") then {
                                private _list = [_logic, "aceCargoRead", _carrier] call ALiVE_fnc_logistics;
                                if (_list isEqualType []) then {
                                    [_rec, QGVAR(ACECARGO), _list] call ALiVE_fnc_HashSet;
                                } else {
                                    if (QGVAR(ACECARGO) in (_rec select 1)) then { [_rec, QGVAR(ACECARGO)] call ALiVE_fnc_HashRem };
                                };
                            };
                        };
                    } forEach (entities [["LandVehicle", "Air", "Ship"], [], false, false]);
                };
                private _standing = [];
                {
                    if (_x in _taken) then {
                        // one placed in Eden and not saved before comes back with the mission, and again in the vehicle that
                        // holds it (#1324): it gets a record here, which the pass for deleted objects below marks as gone
                        // Not while another one with the same key still stands there, such as the second of two stacked wheels:
                        // the two share one record, so the load then deleted both
                        if ((_x getVariable [QGVAR(START), false]) isEqualTo true && {!((_x getVariable [QGVAR(ID), ""]) in _ids)}) then {
                            if (_standing isEqualType []) then {
                                _standing = createHashMap;
                                { if (alive _x && {!(_x in _taken)} && {(_x getVariable [QGVAR(START), false]) isEqualTo true}) then { _standing set [[_logic, "id", _x] call ALiVE_fnc_logistics, true] } } forEach (entities [_kinds, [], false, false]);
                            };
                            if !(([_logic, "id", _x] call ALiVE_fnc_logistics) in _standing) then { [_logic, "updateObject", [_x]] call ALiVE_fnc_logistics };
                        };
                        continue
                    };
                    //one the save gate leaves out (#1210): a record it got before goes, not marked destroyed as an Eden
                    //one's would be, or the next load deleted the copy its owner makes
                    if !([_logic, "gate", _x] call ALiVE_fnc_logistics) then {
                        private _gid = _x getVariable [QGVAR(ID), ""];
                        if (_gid isEqualType "" && {_gid != ""} && {_gid in _ids} && {!([_logic, "keyTaken", _x] call ALiVE_fnc_logistics)}) then { _gated pushBack [_gid, typeOf _x] };
                        continue
                    };
                    private _id = _x getVariable [QGVAR(ID), ""];
                    if (_id != "" && {_id in _ids}) then {
                        _live set [_id, true];
                        private _carrier = attachedTo _x;
                        switch (true) do {
                            case (!alive _x && {_x isKindOf "AllVehicles"}): {};
                            case (_x isKindOf "Air" && {((getPosATL _x) select 2) > 2}): {};
                            // a crate strapped onto a vehicle with Cargo Straps is saved beside it in the same way (#1143)
                            // and so is one placed on a vehicle with ALiVE's own action, which a load then puts back on it
                            case (!isNull _carrier && {(_x in (_carrier getVariable ["ace_cargo_loaded", []])) || {(_x getVariable ["cgs_carrier", objNull]) isEqualTo _carrier} || {_x in (_carrier getVariable [QGVAR(CARGO_PLACED), []])}}): { _inAceCargo pushBack [_x, _carrier] };
                            case (isObjectHidden _x || {!isNull _carrier}): {};
                            default {
                                // only what has moved or changed: taking every object's cargo and damage again would lengthen
                                // each save. A crate filled or emptied where it stands kept its old cargo in the save (#1202)
                                private _entity = _x;
                                private _rec = [GVAR(STORE), _id] call ALiVE_fnc_HashGet;
                                private _was = if (isNil "_rec") then { [] } else { [_rec, QGVAR(POSITION), []] call ALiVE_fnc_HashGet };
                                if (!(_was isEqualType []) || {count _was < 3} || {(_was distance (getPosATL _x)) > 0.5} || {(_x getVariable [QGVAR(PRINT), ""]) != OBJ_PRINT(_x)}
                                    // or it is Combat Support's and its record, from an older save, doesn't say so (#1343)
                                    || {CS_SYNCED(_entity) && {!((_x getVariable ["ALiVE_CS_takenByPlayers", false]) isEqualTo true)}
                                        && {!((str ([_rec, QGVAR(CSASSET), false] call ALiVE_fnc_HashGet)) in ["true", """true"""])}}
                                    // or the record is another object's, and this one has none
                                    || {!((_x getVariable [QGVAR(EDITOR), false]) isEqualTo true) && {[_logic, "keyTaken", _x] call ALiVE_fnc_logistics}}) then { _fresh pushBack _x };
                            };
                        };
                    } else {
                        // Not saved yet: an object there from the start that has changed since, such as a crate filled by a
                        // script or a vehicle's fuel used, with nobody using ALiVE's actions on it, was never saved and loaded
                        // back as the mission has it (#1202). Its start value is taken when the mission starts.
                        if (alive _x && {!isObjectHidden _x} && {isNull attachedTo _x} && {!(_x isKindOf "Air" && {((getPosATL _x) select 2) > 2})}) then {
                            private _start = _x getVariable [QGVAR(PRINT), ""];
                            private _bought = _x getVariable ["ALiVE_recruitedVehicleBy", ""];
                            // or kept for players while the load ran (#1210): the load replaced the store, record and all
                            if ((_start != "" && {_start != OBJ_PRINT(_x)})
                                || {((_x getVariable [QGVAR(KEEP), false]) isEqualTo true || {(_x getVariable ["ALiVE_CS_takenByPlayers", false]) isEqualTo true} || {_bought isEqualType "" && {_bought != ""}}) && {[_logic, "gate", _x] call ALiVE_fnc_logistics}}) then { _fresh pushBack _x };
                        };
                    };
                } forEach (entities [_kinds, [], false, false]);
                if (_fresh isNotEqualTo []) then { [_logic, "updateObject", _fresh] call ALiVE_fnc_logistics };
                if (_gated isNotEqualTo []) then {
                    { [_logic, "removeObject", _x select 0] call ALiVE_fnc_logistics } forEach _gated;
                    ["SYS LOGISTICS - %1 objects another module makes again at each start, or made by a script and not used by players, taken out of the save: %2", count _gated, (_gated apply { _x select 1 }) joinString ", "] call ALiVE_fnc_dump;
                };
                // one saved for the first time above is in the store now, and not to be taken for a deleted one below
                { _live set [_x getVariable [QGVAR(ID), ""], true] } forEach _fresh;
                {
                    _x params ["_obj", "_carrier"];
                    [_logic, "updateObject", [_obj]] call ALiVE_fnc_logistics;
                    // it can have been given a key of its own just now: not to be taken for a deleted one below
                    _live set [_obj getVariable [QGVAR(ID), ""], true];
                    private _rec = [GVAR(STORE), _obj getVariable [QGVAR(ID), ""]] call ALiVE_fnc_HashGet;
                    if (!isNil "_rec") then {
                        private _at = _carrier getPos [(((boundingBoxReal _carrier) select 1) select 1) + 3, getDir _carrier + 180];
                        // the next one from the same vehicle beside it, not in the same spot
                        private _nth = { (_x select 1) isEqualTo _carrier } count (_inAceCargo select [0, _forEachIndex]);
                        if (_nth > 0) then { _at = _at getPos [1.5 * _nth, getDir _carrier + 90] };
                        _at set [2, 0];
                        [_rec, QGVAR(POSITION), _at] call ALiVE_fnc_HashSet;
                        [_rec, QGVAR(VECDIRANDUP), [vectorDir _carrier, [0, 0, 1]]] call ALiVE_fnc_HashSet;
                    };
                } forEach _inAceCargo;
                //What is in the store but gone from the mission was deleted (by Zeus, a script, or a dropped item
                //picked up), and the load brought it back (kawi on Discord, 18 Nov). Its record goes. One placed in
                //Eden comes back with the mission itself, so its record stays, marked destroyed as if it had been
                //blown up, and the load takes the mission's copy away again. Stowed, carried, slung or in ACE
                //cargo, an object still exists and is counted above; a wreck keeps the record its Killed event wrote.
                private _gone = 0;
                {
                    private _storeID = _x;
                    if !(_storeID in _live) then {
                        private _rec = [GVAR(STORE), _storeID] call ALiVE_fnc_HashGet;
                        private _type = if (isNil "_rec") then { "" } else { [_rec, QGVAR(TYPE), ""] call ALiVE_fnc_HashGet };
                        private _damage = if (isNil "_rec") then { 0 } else { [_rec, QGVAR(DAMAGE), 0] call ALiVE_fnc_HashGet };
                        if (_type isEqualType "" && {_type != ""} && {(_kinds findIf { _type isKindOf _x }) > -1} && {!(_damage isEqualTo 1)}) then {
                            private _fromEden = [_rec, QGVAR(EDITOR), false] call ALiVE_fnc_HashGet;
                            if (_fromEden isEqualType "") then { _fromEden = (toLower _fromEden) in ["true", "1"] };
                            if (_fromEden isEqualType 0) then { _fromEden = _fromEden != 0 };
                            if (_fromEden isEqualTo true) then {
                                [_rec, QGVAR(DAMAGE), 1] call ALiVE_fnc_HashSet;
                            } else {
                                [_logic, "removeObject", _storeID] call ALiVE_fnc_logistics;
                            };
                            _gone = _gone + 1;
                        };
                    };
                } forEach +_ids;
                if (_gone > 0) then { ["SYS LOGISTICS - %1 deleted objects taken out of the save", _gone] call ALiVE_fnc_dump };
            };
            if ((isnil "_args") || {!isServer}) exitwith {_result = GVAR(STORE)};

            private ["_startObjects"];

            //Get all logistics objects
            TRACE_1("ALiVE SYS LOGISTICS Finding SYS_LOGISTICS objects!",_logic);

            // in one go, as the slices below: scheduled, a busy server gave this scan of every mission object a few ms a frame
            isNil { _startObjects = [_logic,"allObjects"] call ALiVE_fnc_logistics };

            //Set ID on all startobjects
            TRACE_1("ALiVE SYS LOGISTICS Setting IDs and EHs on existing objects!",_logic);

            // in slices, as the matching below
            private _sliceCount = 0;
            private _sliceMax = 0;
            private _sliceAt = 0;
            while { _sliceAt < count _startObjects } do { isNil {
            private _sliceT0 = diag_tickTime;
            private _stop = false;
            {
                if (_stop) then { continue };
                if (_forEachIndex > 0 && {diag_tickTime - _sliceT0 > 0.02}) then { _stop = true; continue };
                _sliceAt = _sliceAt + 1;
                //its Eden spot, if postInit didn't get to it first: the key is made from it
                if (isNil {_x getVariable QGVAR(STARTPOS)}) then { _x setVariable [QGVAR(STARTPOS), getPosATL _x] };
                //and what it holds, for the save to tell whether it has changed since (#1202)
                if (isNil {_x getVariable QGVAR(PRINT)}) then { _x setVariable [QGVAR(PRINT), OBJ_PRINT(_x)] };
                [_logic,"ownKey",_x] call ALiVE_fnc_logistics;
                [_logic,"setEH",[_x]] call ALiVE_fnc_logistics;
                //there when the mission started: saved with a mark, so a later Eden move doesn't double it
                _x setVariable [QGVAR(EDITOR),true];
                //where Eden put it, before the load below moves it to its saved spot: a Combat Support
                //vehicle synced in Eden keeps this as its base (AshTray on Discord, 4 Nov)
                if (_x isKindOf "AllVehicles" && {isNil {_x getVariable QGVAR(PLACED)}}) then {
                    _x setVariable [QGVAR(PLACED), [getPosATL _x, getDir _x]];
                };
            } foreach (_startObjects select [_sliceAt, 200]);
            _sliceCount = _sliceCount + 1;
            _sliceMax = _sliceMax max (diag_tickTime - _sliceT0);
            } };

            //Check if provided data is valid
            if (count (_args select 1) == 0) exitwith {};

            private ["_collection"];

            //Reset store with provided data
            GVAR(STORE) set [1,_args select 1];
            GVAR(STORE) set [2,_args select 2];

            //defaults
            _createdObjects = [];
            _existing = [];
            _blacklist = ["Man"];
            private _savedCount = count (GVAR(STORE) select 1);
            private _movedKeys = 0;
            private _rekeyed = createHashMap;

            //Saves from before 19 Nov can hold one crate twice: again under an older key, in a record whose own ID names
            //the other one. That spare goes before anything is matched, or each of the two could give a crate
            isNil {
                {
                    private _rec = [GVAR(STORE),_x] call ALiVE_fnc_HashGet;
                    private _recId = if (isNil "_rec" || {!(_rec isEqualType [])}) then { _x } else { [_rec,QGVAR(ID),_x] call ALiVE_fnc_HashGet };
                    if (_recId isEqualType "" && {_recId != _x}) then {
                        private _other = [GVAR(STORE),_recId] call ALiVE_fnc_HashGet;
                        if (!isNil "_other" && {_other isEqualType []}) then {
                            private _at = [_rec,QGVAR(POSITION),[]] call ALiVE_fnc_HashGet;
                            private _otherAt = [_other,QGVAR(POSITION),[]] call ALiVE_fnc_HashGet;
                            if (_at isEqualTypeArray [0,0,0] && {_otherAt isEqualTypeArray [0,0,0]} && {(_at distance2D _otherAt) < 1}) then {
                                [GVAR(STORE),_x] call ALiVE_fnc_HashRem;
                                _rekeyed set [_x, _recId];
                            };
                        };
                    };
                } forEach +(GVAR(STORE) select 1);
            };

            //A vehicle or crate that fell through the ground was saved down there, hundreds of metres or more below it, and
            //every load put it back to fall again. It comes back on the ground above, upright and facing as it was. 50 m is
            //deeper than anything stands: crates in a map's underground bunkers stay where they were saved
            isNil {
                {
                    private _rec = [GVAR(STORE),_x] call ALiVE_fnc_HashGet;
                    if (isNil "_rec" || {!(_rec isEqualType [])}) then { continue };
                    private _at = [_rec,QGVAR(POSITION),[]] call ALiVE_fnc_HashGet;
                    if !(_at isEqualTypeArray [0,0,0] && {(_at select 2) < -50}) then { continue };
                    private _kind = [_rec,QGVAR(TYPE),""] call ALiVE_fnc_HashGet;
                    if (!(_kind isEqualType "") || {!(_kind isKindOf "AllVehicles" || {_kind isKindOf "ThingX"})} || {_kind isKindOf "Man"}) then { continue };
                    //a wreck is taken away or dropped further down, and what is stowed, towed or lifted goes with its carrier
                    private _down = [_rec,QGVAR(DAMAGE),0] call ALiVE_fnc_HashGet;
                    private _in = [_rec,QGVAR(CONTAINER),""] call ALiVE_fnc_HashGet;
                    if (_down isEqualTo 1 || {!(_in isEqualTo "")}) then { continue };
                    private _ground = getTerrainHeightASL _at;
                    private _top = if (_ground < 0 && {_kind isKindOf "Ship"}) then { -_ground } else { 0.1 };
                    private _facing = [0,1,0];
                    private _dirUp = [_rec,QGVAR(VECDIRANDUP),[]] call ALiVE_fnc_HashGet;
                    if (_dirUp isEqualType [] && {(_dirUp param [0,[]]) isEqualTypeArray [0,0,0]}) then {
                        private _flat = [(_dirUp select 0) select 0, (_dirUp select 0) select 1, 0];
                        if (vectorMagnitude _flat > 0.01) then { _facing = vectorNormalized _flat };
                    };
                    private _up = if (_ground < 0) then { [0,0,1] } else { surfaceNormal _at };
                    [_rec,QGVAR(POSITION),[_at select 0, _at select 1, _top]] call ALiVE_fnc_HashSet;
                    [_rec,QGVAR(VECDIRANDUP),[_facing,_up]] call ALiVE_fnc_HashSet;
                    ["SYS LOGISTICS - %1 was saved %2 m under the ground at %3: it is put back on the ground there", _kind, round -(_at select 2), mapGridPosition _at] call ALiVE_fnc_dump;
                } forEach (GVAR(STORE) select 1);
            };

            //if objectID is existing in store then reapply object state (_pos,_vecDirUp,_damage,_fuel)
            // In slices, each run in one go (isNil): up to 200 objects, ended early once it has taken 20 ms (at least one
            // object each). Left to the scheduler, the load got about 3 ms a frame shared with every other script: with
            // players already on, a load of a few seconds ran for many minutes and the vehicles and crates weren't back
            // for the whole session (AshTray, 9 Dec, #1209). Now it needs a few turns however busy the scheduler is
            _sliceAt = 0;
            while { _sliceAt < count _startObjects } do { isNil {
            private _sliceT0 = diag_tickTime;
            private _stop = false;
            {
                if (_stop) then { continue };
                if (_forEachIndex > 0 && {diag_tickTime - _sliceT0 > 0.02}) then { _stop = true; continue };
                _sliceAt = _sliceAt + 1;
                private ["_id","_args"];

                _id = [MOD(SYS_LOGISTICS),"id",_x] call ALiVE_fnc_logistics;

                //An object flagged out of Player Logistics keeps the state the mission gave it. What
                //was saved for it before it was flagged is dropped, under the older flat key too, so
                //it isn't put back onto it here or by the pass below, or saved again.
                if ((_x getVariable [QGVAR(DISABLE),false]) isEqualTo true) then {
                    private _posFlat = getposATL _x;
                    [GVAR(STORE),_id] call ALiVE_fnc_HashRem;
                    [GVAR(STORE),format["%1_%2%3", typeof _x, floor(_posFlat select 0), floor(_posFlat select 1)]] call ALiVE_fnc_HashRem;
                    continue
                };

                //IDs are derived from class and position, so two objects can land on the same
                //store key. The first one to match claims the entry - a later object keeps the
                //position it was placed at instead of being stacked onto the one stored position.
                //
                //Only objects the mission maker flagged play by that rule. Everything else keeps the
                //behaviour it has always had, because losing the claim also skips the state pass
                //further down, and that pass is what applies a stored destroyed state. Applied to
                //every object, a pair that happened to share a key would leave one of them standing
                //on a load that recorded it as wrecked.
                private _objNoRemap = (_x getVariable [QGVAR(NOREMAP),false]) isEqualTo true;
                if (!_objNoRemap || {!(_id in _existing)}) then {
                    _args = [GVAR(STORE),_id] call ALiVE_fnc_HashGet;

                    //Saved before x and y had a separator in the key: find the entry under its old key
                    //and move it to the new one, so the object gets its state back (and an Eden object
                    //isn't taken as moved in Eden and dropped). The height part, if any, stays as it was
                    if (isnil "_args") then {
                        private _posOld = getposATL _x;
                        private _oldId = format["%1_%2%3", typeof _x, floor(_posOld select 0), floor(_posOld select 1)];
                        if ((_x getVariable [QGVAR(NOREMAP),false]) isEqualTo true) then {
                            _oldId = format["%1_%2",_oldId,floor((_posOld select 2) * 2 + 0.5)];
                        };
                        private _oldArgs = [GVAR(STORE),_oldId] call ALiVE_fnc_HashGet;
                        if (!(isnil "_oldArgs") && {!(_oldId in _existing)}) then {
                            [GVAR(STORE),_id,_oldArgs] call ALiVE_fnc_HashSet;
                            [GVAR(STORE),_oldId] call ALiVE_fnc_HashRem;
                            _args = _oldArgs;
                            _movedKeys = _movedKeys + 1;
                        };
                    };

                    //An Eden object saved under a key from where it had settled (saves made before Eden objects
                    //were keyed on their Eden spot): the nearest unclaimed record of its class whose key sits
                    //within 10 m of its Eden spot is its own, and moves to its key. The key says where it was
                    //when it was first keyed, so this works however far it was driven later. Keys that belong
                    //to its neighbours of the same class are left for them
                    if (isnil "_args" && {!isNil {_x getVariable QGVAR(STARTPOS)}}) then {
                        private _obj = _x;
                        private _start = _obj getVariable QGVAR(STARTPOS);
                        private _prefix = (typeOf _obj) + "_";
                        // the keys of its neighbours of the same class, worked out only once a record of its class is
                        // found: done for every Eden object it went through all of them each time, and on a mission
                        // with a few thousand that took over a minute; scheduled, with the mission already running,
                        // the load never finished (AshTray, 9 Dec)
                        private _taken = nil;
                        private _best = "";
                        private _bestDist = 10;
                        {
                            //only a record saved for an Eden object: one a player made beside it is its own (#1202)
                            private _recEden = if ((_x find _prefix) == 0) then { [[GVAR(STORE),_x] call ALiVE_fnc_HashGet, QGVAR(EDITOR), false] call ALiVE_fnc_HashGet } else { false };
                            if (_recEden isEqualType "") then { _recEden = (toLower _recEden) in ["true", "1"] };
                            if (_recEden isEqualType 0) then { _recEden = _recEden != 0 };
                            if ((_x find _prefix) == 0 && {_recEden isEqualTo true} && {!(_x in _existing)} && {_x != _id} && {
                                if (isNil "_taken") then { _taken = (_startObjects select {_x != _obj && {typeOf _x == typeOf _obj} && {(_x distance2D _obj) < 30}}) apply {[MOD(SYS_LOGISTICS),"id",_x] call ALiVE_fnc_logistics} };
                                !(_x in _taken)
                            }) then {
                                private _parts = (_x select [count _prefix]) splitString "_";
                                private _at = [];
                                if (count _parts >= 2) then {
                                    _at = [parseNumber (_parts select 0), parseNumber (_parts select 1)];
                                } else {
                                    //a key with x and y run together can't be read back: use where it was saved
                                    private _rec = [GVAR(STORE),_x] call ALiVE_fnc_HashGet;
                                    if (!isNil "_rec") then { _at = [_rec,QGVAR(POSITION),[]] call ALiVE_fnc_HashGet };
                                };
                                if (_at isEqualType [] && {count _at >= 2} && {(_at distance2D _start) < _bestDist}) then {
                                    _best = _x;
                                    _bestDist = _at distance2D _start;
                                };
                            };
                        } forEach +(GVAR(STORE) select 1);
                        if (_best != "") then {
                            _args = [GVAR(STORE),_best] call ALiVE_fnc_HashGet;
                            [GVAR(STORE),_id,_args] call ALiVE_fnc_HashSet;
                            [GVAR(STORE),_best] call ALiVE_fnc_HashRem;
                            _movedKeys = _movedKeys + 1;
                        };
                    };

                    //Flagged objects saved before the height component existed sit
                    //under the flat TYPE_XY key - retry that and migrate the ID
                    if (isnil "_args" && {(_x getVariable [QGVAR(NOREMAP),false]) isEqualTo true}) then {
                        private _posFlat = getposATL _x;
                        private _flatId = format["%1_%2%3", typeof _x, floor(_posFlat select 0), floor(_posFlat select 1)];
                        private _flatArgs = [GVAR(STORE),_flatId] call ALiVE_fnc_HashGet;
                        if (!(isnil "_flatArgs") && {!(_flatId in _existing)}) then {
                            _id = _flatId;
                            _x setVariable [QGVAR(ID),_id,true];
                            _args = _flatArgs;
                        };
                    };

                    if !(isnil "_args") then {
                        private ["_pos","_vDirUp","_container","_cargo"];

                        TRACE_1("ALiVE SYS LOGISTICS Resetting state of editor placed object!",_x);

                        //apply values, unless it was already moved this session before the load got to it, such as
                        //a vehicle a player's group drove off (#1195): where it is now wins, as in the reset pass below
                        //Decided here, before the move below: once moved to its saved spot, an object players moved more
                        //than 50 m last session read as moved this session too, and the reset pass skipped its cargo,
                        //fuel and damage (#1202)
                        //One lost last session isn't moved to where its wreck lay: the reset pass takes it away, or leaves it as
                        //the mission has it if it is Combat Support's (#1343)
                        private _lost = ([_args,QGVAR(DAMAGE),0] call ALiVE_fnc_HashGet) isEqualTo 1;
                        if ((_x distance2D (_x getVariable [QGVAR(STARTPOS), getPosATL _x])) <= 50) then {
                            if (_lost) exitWith {};
                            if (isDamageAllowed _x && {!(_x isKindOf "Man")}) then { _x allowDamage false; _x setVariable [QGVAR(LOADHELD), true] };
                            _x setposATL ([_args,QGVAR(POSITION)] call ALiVE_fnc_HashGet);
                            _x setVectorDirAndUp ([_args,QGVAR(VECDIRANDUP)] call ALiVE_fnc_HashGet);
                        } else {
                            _x setVariable [QGVAR(INPLAY), true];
                        };

                        //remove in next step, and mark the entry as claimed
                        _existing pushback _id;
                    };
                } else {
                    //Entry already claimed by an earlier object - flag this one so
                    //the state-reset pass below leaves it where it was placed too
                    _x setVariable [QGVAR(SKIPSTATE),true];
                };
            } foreach (_startObjects select [_sliceAt, 200]);
            _sliceCount = _sliceCount + 1;
            _sliceMax = _sliceMax max (diag_tickTime - _sliceT0);
            } };
            ["SYS LOGISTICS - load: %1 saved entries, %2 matched to mission objects, %3 of them found under an older key", _savedCount, count _existing, _movedKeys] call ALiVE_fnc_dump;
            private _stateT1 = diag_tickTime;

            //creating and remapping non existing vehicles, in slices as the matching above
            private _toMake = (GVAR(STORE) select 1) - _existing;
            private _mapWrecks = [];
            _sliceAt = 0;
            while { _sliceAt < count _toMake } do { isNil {
            private _sliceT0 = diag_tickTime;
            private _stop = false;
            {
                if (_stop) then { continue };
                if (_forEachIndex > 0 && {diag_tickTime - _sliceT0 > 0.02}) then { _stop = true; continue };
                _sliceAt = _sliceAt + 1;
                private ["_args","_object"];

                _args = [GVAR(STORE),_x] call ALiVE_fnc_HashGet;
                _type = [_args,QGVAR(TYPE)] call ALiVE_fnc_hashGet;

                //Saves made before classless map objects were left out hold records with no class.
                //Nothing can be made from them, so they are dropped from the store instead.
                if (isNil "_type" || {!(_type isEqualType "")} || {_type == ""}) then {
                    if ((!isnil QMOD(SYS_LOGISTICS) && {MOD(SYS_LOGISTICS) getvariable ["DEBUG",false]}) || {missionNamespace getVariable ["ALiVE_SYS_DATA_DEBUG_ON", false]}) then {["SYS LOGISTICS - dropped saved object %1: it has no class",_x] call ALiVE_fnc_dump;};
                    [_logic,"removeObject",_x] call ALiVE_fnc_logistics;
                    continue
                };

                //A vehicle or crate destroyed in an earlier session is dropped from the store here. It used to be
                //made again only to be deleted below, and its record stayed in the save, so every load repeated it.
                //An editor-placed object keeps its record: that is what removes it again at the next load.
                private _savedDamage = [_args,QGVAR(DAMAGE),0] call ALiVE_fnc_HashGet;

                //The map's own gate, wall or light, by its number on the map (see "updateObject"): the wreck can have come to
                //lie over 1 m away, and then a second one was made below and the map's stood whole again
                private _mapObject = objNull;
                private _mapNo = [_args,QGVAR(MAPOBJECT),""] call ALiVE_fnc_HashGet;
                if (!isNil "_mapNo" && {_mapNo isEqualType ""} && {_mapNo != ""} && {_savedDamage isEqualTo 1}) then {
                    private _at = +([_args,QGVAR(POSITION)] call ALiVE_fnc_hashGet); _at resize 2;
                    private _same = nearestObjects [_at,[_type],50];
                    private _i = _same findIf { ("M" + (getObjectID _x)) == _mapNo && {typeOf _x == _type} && {!((_x getVariable [QGVAR(DISABLE),false]) isEqualTo true)} };
                    //only one that is part of the map: what a script makes has a number too, another one at each start
                    if (_i > -1 && {(_same select _i) in (nearestTerrainObjects [_same select _i, [], 5, false, true])}) then { _mapObject = _same select _i };
                };
                //It is destroyed again with the buildings below and keeps the key it was saved under
                if (!isNull _mapObject) then {
                    _mapObject setVariable [QGVAR(ID),_x,true];
                    [_logic,"ownKey",_mapObject] call ALiVE_fnc_logistics;
                    _mapWrecks pushBack _mapObject;
                    continue
                };
                if (_savedDamage isEqualType 0 && {_savedDamage == 1} && {!(_type isKindOf "House")}) then {
                    if ((!isnil QMOD(SYS_LOGISTICS) && {MOD(SYS_LOGISTICS) getvariable ["DEBUG",false]}) || {missionNamespace getVariable ["ALiVE_SYS_DATA_DEBUG_ON", false]}) then {["SYS LOGISTICS - dropped saved object %1 (%2): it was destroyed in a previous session",_x,_type] call ALiVE_fnc_dump;};
                    [_logic,"removeObject",_x] call ALiVE_fnc_logistics;
                    continue
                };

                if (({_type iskindOf _x} count _blacklist) == 0) then {

                    //Get 2D position without altering original data
                    private _position = +([_args,QGVAR(POSITION)] call ALiVE_fnc_hashGet); _position resize 2;

                    //Objects flagged to skip remapping are always recreated (stacked/adjacent fortifications)
                    private _noRemap = [_args,QGVAR(NOREMAP),false] call ALiVE_fnc_hashGet;

                    //DB backends round-trip BOOLs as quoted strings and sometimes as numbers.
                    //Anything still not a BOOL here would throw at the check below and take the
                    //rest of the store down with it, so narrow it before it gets used
                    if (isnil "_noRemap") then {_noRemap = false};
                    if (_noRemap isEqualType "") then {_noRemap = (toLower _noRemap) in ["true","1"]};
                    if (_noRemap isEqualType 0) then {_noRemap = _noRemap != 0};
                    if !(_noRemap isEqualType false) then {_noRemap = false};

                    private _exists = [];

                    if !(_noRemap) then {
                        //Filter existing objects of same type in a 1m² radius
                        //One with a saved record of its own is not this one: the upper of two stacked crates was taken for
                        //the lower one and lost. But saves from before 19 Nov can hold one crate twice, the second time in
                        //a record whose own ID is not the key it's under: that one still counts as there already
                        private _near = nearestObjects [_position,[_type],20];
                        private _leftover = !(([_args,QGVAR(ID),_x] call ALiVE_fnc_hashGet) isEqualTo _x);
                        //and a key with a number (see "claimKey") says another crate there had the plain one: never the same
                        private _last = (_x splitString "_") param [(count (_x splitString "_")) - 1, ""];
                        private _numbered = (_last select [0,1]) == "n" && {(_last select [1]) isEqualTo str (parseNumber (_last select [1]))};
                        if (_numbered && {!_leftover}) then { _near = [] };
                        {
                            if (_position distance2D _x < 1 && {
                                _leftover || {!((_x getVariable [QGVAR(MADE),false]) isEqualTo true || {(_x getVariable [QGVAR(ID),""]) in _existing})}
                            }) then {
                                _exists pushback _x;
                            };
                        } foreach _near;
                    };

                    //An object placed in Eden that no Eden object claimed was moved or deleted in Eden
                    //since the save (its key is where Eden put it). The mission's own copy is already
                    //there, so making the saved one again would give two; the edit wins instead.
                    private _fromEden = [_args,QGVAR(EDITOR),false] call ALiVE_fnc_hashGet;
                    if (isnil "_fromEden") then {_fromEden = false};
                    if (_fromEden isEqualType "") then {_fromEden = (toLower _fromEden) in ["true","1"]};
                    if (_fromEden isEqualType 0) then {_fromEden = _fromEden != 0};
                    if !(_fromEden isEqualType false) then {_fromEden = false};

                    if (count _exists == 0 && {_fromEden}) then {
                        if ((!isnil QMOD(SYS_LOGISTICS) && {MOD(SYS_LOGISTICS) getvariable ["DEBUG",false]}) || {missionNamespace getVariable ["ALiVE_SYS_DATA_DEBUG_ON", false]}) then {["SYS LOGISTICS - dropped saved %1 (%2): its Eden object was moved or deleted since the save",_type,_x] call ALiVE_fnc_dump;};
                        [_logic,"removeObject",_x] call ALiVE_fnc_logistics;
                        continue
                    };

                    if (count _exists == 0) then {
                        TRACE_1("ALiVE SYS LOGISTICS Creating non existing object from store!",_x);

                        _object = _type createVehicle ([_args,QGVAR(POSITION)] call ALiVE_fnc_hashGet);
                        //no damage while the load puts things back (#1306): let go below
                        _object allowDamage false;
                        _object setVariable [QGVAR(LOADHELD), true];
                        _object setvariable [QGVAR(ID),_x,true];
                        [_logic,"ownKey",_object] call ALiVE_fnc_logistics;
                        //made from a saved record, so the save gate keeps it (#1210)
                        _object setVariable [QGVAR(MADE),true];
                        if (_noRemap) then {_object setVariable [QGVAR(NOREMAP),true,true]};
                        _object setposATL ([_args,QGVAR(POSITION)] call ALiVE_fnc_HashGet);
                        _object setVectorDirAndUp ([_args,QGVAR(VECDIRANDUP)] call ALiVE_fnc_HashGet);

                        if ((!isnil QMOD(SYS_LOGISTICS) && {MOD(SYS_LOGISTICS) getvariable ["DEBUG",false]}) || {missionNamespace getVariable ["ALiVE_SYS_DATA_DEBUG_ON", false]}) then {["SYS LOGISTICS - recreated non existing object %1 of type %2",_object,_type] call ALiVE_fnc_dump;};

                    } else {
                        TRACE_1("ALiVE SYS LOGISTICS Remapping existing map object!",_x);

                        _object = _exists select 0;

                        //An object flagged out of Player Logistics keeps the state the mission gave it, as in the matching above
                        if ((_object getVariable [QGVAR(DISABLE),false]) isEqualTo true) then {
                            [_logic,"removeObject",_x] call ALiVE_fnc_logistics;
                            continue
                        };

                        private _ownId = [MOD(SYS_LOGISTICS),"id",_object] call ALiVE_fnc_logistics;
                        [_args,QGVAR(ID),_ownId] call ALiVE_fnc_HashSet;
                        //The record goes under this object's own key, where the pass below looks it up: under the old one
                        //it was not found, so a crate saved under the map corner's key (3.2 builds of 7 to 18 Dec, see
                        //fnc_spawnComposition) came back without its contents
                        if !(_ownId in (GVAR(STORE) select 1)) then {
                            [GVAR(STORE),_ownId,_args] call ALiVE_fnc_HashSet;
                            [GVAR(STORE),_x] call ALiVE_fnc_HashRem;
                            _rekeyed set [_x, _ownId];
                        };
                        [_args,QGVAR(POSITION),getposATL _object] call ALiVE_fnc_hashSet;

                        if ((!isnil QMOD(SYS_LOGISTICS) && {MOD(SYS_LOGISTICS) getvariable ["DEBUG",false]}) || {missionNamespace getVariable ["ALiVE_SYS_DATA_DEBUG_ON", false]}) then {["SYS LOGISTICS - remapped existing object %1 of type %2",_object,_type] call ALiVE_fnc_dump;};
                    };

                    //one already in the list of the mission's own objects is handled once, or its ACE cargo went in twice
                    if !(_object in _startObjects) then { _createdObjects pushback _object };
                } else {
                    TRACE_1("ALiVE SYS LOGISTICS Removing blacklisted object from store!",_x);

                    [_logic,"removeObject",_x] call ALiVE_fnc_logistics;
                };
             } foreach (_toMake select [_sliceAt, 200]);
             _sliceCount = _sliceCount + 1;
             _sliceMax = _sliceMax max (diag_tickTime - _sliceT0);
             } };

             //What is stowed, towed, lifted or placed names the other object by its key: follow the keys changed above
             if (count _rekeyed > 0) then { isNil {
                 {
                     private _rec = [GVAR(STORE),_x] call ALiVE_fnc_HashGet;
                     if (!isNil "_rec" && {_rec isEqualType []}) then {
                         private _in = [_rec,QGVAR(CONTAINER),""] call ALiVE_fnc_HashGet;
                         if (_in isEqualType "" && {_in in _rekeyed}) then { [_rec,QGVAR(CONTAINER),_rekeyed get _in] call ALiVE_fnc_HashSet };
                         private _holds = [_rec,QGVAR(CARGO),[]] call ALiVE_fnc_HashGet;
                         if (_holds isEqualType []) then {
                             {
                                 private _ids = _x;
                                 if (_ids isEqualType []) then {
                                     { if (_x isEqualType "" && {_x in _rekeyed}) then { _ids set [_forEachIndex, _rekeyed get _x] } } forEach _ids;
                                 };
                             } forEach (_holds select [0, 3]);
                         };
                     };
                 } forEach (GVAR(STORE) select 1);
             } };

             private _buildings = +_mapWrecks;

             //what a Vehicle Respawn module (the game's own) looks after, for the pass below. The sync is held by the module alone
             private _respawning = [];
             { { _respawning pushBackUnique (vehicle _x) } forEach (synchronizedObjects _x) } forEach (allMissionObjects "ModuleRespawnVehicle_F");

             //reset object state or delete if destroyed, in slices as the matching above
             private _passObjects = _startObjects + _createdObjects;
             _sliceAt = 0;
             while { _sliceAt < count _passObjects } do { isNil {
             private _sliceT0 = diag_tickTime;
             private _stop = false;
             {
                if (_stop) then { continue };
                if (_forEachIndex > 0 && {diag_tickTime - _sliceT0 > 0.02}) then { _stop = true; continue };
                _sliceAt = _sliceAt + 1;
                //one deleted while the load ran, such as a vehicle traded in, has no key to look up
                if (isNull _x || {isNil {_x getVariable QGVAR(ID)}}) then { continue };
                _args = [GVAR(STORE),_x getvariable QGVAR(ID)] call ALiVE_fnc_HashGet;

                //Objects that lost the claim on a shared entry keep their placed
                //state - applying the one entry to both would stack them again
                if (_x getVariable [QGVAR(SKIPSTATE),false]) then {
                    _x setVariable [QGVAR(SKIPSTATE),nil];
                    _args = nil;
                };

                //Already moved this session before the load got to it, such as a vehicle a player's group
                //drove off (#1195): it is in play, so what it is now wins. Its saved spot would pull it back
                //across the map with its crew still in it
                if (!isnil "_args" && {_x getVariable [QGVAR(INPLAY), false]}) then {
                    _args = nil;
                };
                _x setVariable [QGVAR(INPLAY), nil];

                //A vehicle synced to a Combat Support module and lost last session is left as the mission has it:
                //Combat Support owns that asset and brings it back itself. Deleted here, the module found nothing
                //synced to it and used its default vehicle instead, a BLUFOR HEMTT at an OPFOR base (#1196)
                if (!isnil "_args" && {([_args,QGVAR(DAMAGE),0] call ALiVE_fnc_HashGet) isEqualTo 1}) then {
                    private _veh = _x;
                    //read from the module's side too: a link made by script can be held by the module alone
                    private _csTypes = ["alive_sup_cas","alive_sup_transport","alive_sup_ground","alive_sup_artillery"];
                    private _csSynced = [];
                    { { _csSynced append (synchronizedObjects _x) } forEach (allMissionObjects _x) } forEach _csTypes;
                    //or its record says it was one: synced to the main module, or another gun of a synced gun's group (#1343)
                    private _asset = [_args,QGVAR(CSASSET),false] call ALiVE_fnc_HashGet;
                    if (_asset isEqualType "") then { _asset = (toLower _asset) in ["true", "1"] };
                    if (_asset isEqualType 0) then { _asset = _asset != 0 };
                    if (_asset isEqualTo true || {(([_veh] + crew _veh) findIf {
                        _x in _csSynced || {((synchronizedObjects _x) findIf { (toLower typeOf _x) in _csTypes }) > -1}
                    }) > -1}) then { _args = nil };

                    //So is one on a Vehicle Respawn module (or set to respawn by script, which leaves the mark read here).
                    //The module only acts when a vehicle is destroyed in play: deleted here instead, it never came back,
                    //and its record deleted it again at every start. The record goes, so it is saved afresh from now on
                    if (!isNil "_args" && {_veh in _respawning || {!isNil {_veh getVariable "BIS_fnc_moduleRespawnVehicle_data"}}}) then {
                        ["SYS LOGISTICS - %1 at %2 was lost in an earlier session and is back: a Vehicle Respawn module looks after it", typeOf _veh, mapGridPosition _veh] call ALiVE_fnc_dump;
                        [_logic,"removeObject",_veh getVariable QGVAR(ID)] call ALiVE_fnc_logistics;
                        _args = nil;
                    };
                };

                if !(isnil "_args") then {

                	private _damage = [_args,QGVAR(DAMAGE),0] call ALiVE_fnc_HashGet;

                	if !(_damage == 1) then {

                    	TRACE_1("ALiVE SYS LOGISTICS Resetting state for object!",_x);
                    	[_x,_args] call ALiVE_fnc_setObjectState;

                   	} else {

                        if (_x isKindOf "House") then {
                            TRACE_1("ALiVE SYS LOGISTICS Destroying building which has been destroyed in a previous session!",_x);

                            if ((!isnil QMOD(SYS_LOGISTICS) && {MOD(SYS_LOGISTICS) getvariable ["DEBUG",false]}) || {missionNamespace getVariable ["ALiVE_SYS_DATA_DEBUG_ON", false]}) then {["SYS LOGISTICS - Destroying building %1 which has been destroyed in a previous session!",_x] call ALiVE_fnc_dump;};

                            // Do not setdamage or delete directly here but destroy the buildings when mission has started
                            _buildings pushback _x;
                        } else {
                   		    TRACE_1("ALiVE SYS LOGISTICS Deleting object which has been destroyed in a previous session!",_x);

                            if ((!isnil QMOD(SYS_LOGISTICS) && {MOD(SYS_LOGISTICS) getvariable ["DEBUG",false]}) || {missionNamespace getVariable ["ALiVE_SYS_DATA_DEBUG_ON", false]}) then {["SYS LOGISTICS - Deleting object %1 which has been destroyed in a previous session!",_x] call ALiVE_fnc_dump;};

                   		    deleteVehicle _x;
                        };
                   	};
                };
             } foreach (_passObjects select [_sliceAt, 200]);
             _sliceCount = _sliceCount + 1;
             _sliceMax = _sliceMax max (diag_tickTime - _sliceT0);
             } };

            //Put each object placed on a vehicle back on it (#1143). Saved beside it, it stays there if that
            //vehicle didn't come back.
            private _stateT2 = diag_tickTime;
            isNil { [_logic, "restorePlaced", _startObjects + _createdObjects] call ALiVE_fnc_logistics };
            private _stateT3 = diag_tickTime;

            //Put each vehicle's saved ACE cargo back into it (#1186). A save without the list leaves ACE's start cargo.
            //In one go: each vehicle's goes in later, on its own, so this only queues it
            isNil {
            {
                private _rec = if (isNull _x) then { nil } else { [GVAR(STORE), _x getVariable [QGVAR(ID), ""]] call ALiVE_fnc_HashGet };
                if (!isNil "_rec" && {alive _x}) then {
                    private _list = [_rec, QGVAR(ACECARGO), ""] call ALiVE_fnc_HashGet;
                    if (_list isEqualType []) then { [_logic, "aceCargoWrite", [_x, _list]] call ALiVE_fnc_logistics };
                };
            } forEach (_startObjects + _createdObjects);
            };
            // for the load's times line: matching, making and setting the objects, placing them on vehicles, the ACE
            // cargo (only queued here: each vehicle's goes in on its own), and how many records and mission objects
            GVAR(STATETIMES) = [_stateT1 - _stateT0, _stateT2 - _stateT1, _stateT3 - _stateT2, diag_tickTime - _stateT3, _savedCount, count _startObjects, _sliceCount, _sliceMax];

            //What the load made or moved into place took no damage until now (#1306), and is let go 30 s on, once it
            //has all been put back and has settled. Each was set down at its saved spot one at a time, so a crate
            //saved against a wall, a vehicle or another crate was knocked by it. That damage was saved, the next
            //load added to it, and after enough restarts the crate was destroyed: it still looked whole, but had no
            //Inventory action and lost its cargo. One the mission made undamageable itself stays that way
            (_startObjects + _createdObjects) spawn {
                sleep 30;
                {
                    if (!isNull _x && {_x getVariable [QGVAR(LOADHELD), false]}) then {
                        _x setVariable [QGVAR(LOADHELD), nil];
                        //whichever machine has it now, as a player may have picked it up
                        [_x, true] remoteExecCall ["allowDamage", _x];
                    };
                    //A crate the load stowed stayed solid where it was stowed from, hidden as it was: one set down there was
                    //pushed away. Shown and hidden again in one go it isn't, as when it is stowed in play. One unloaded since
                    //has no container any more and is left alone
                    private _stowed = _x;
                    isNil {
                        if (!isNull _stowed && {isObjectHidden _stowed} && {!isNull (_stowed getVariable [QGVAR(CONTAINER), objNull])}) then {
                            _stowed hideObjectGlobal false;
                            _stowed hideObjectGlobal true;
                        };
                    };
                } forEach _this;
            };

            // Delay building destruction to start of mission or clients and dedicated server will be out of sync
            _buildings spawn {
                waituntil {time > 0};
                {_x setDamage [1,false]} foreach _this;
            };

            _result = GVAR(STORE);
        };

        // What is inside the backpacks, uniforms and vests lying in a vehicle or crate (#1363): the game's cargo lists only
        // name the containers, so a load or a respawn gave them back empty. One entry for each kind that doesn't hold just what
        // its class comes with: [class, how many, [weapons, magazines, items, backpacks, what is in its own containers]].
        // Weapons keep their attachments and magazines their rounds. Needs no module, so the profiles call it too.
        // Loose weapons with other attachments than their class comes with, or with a magazine in them, and part-used loose
        // magazines have an entry of their own, with "" for the class: ["", 1, [weapons, magazines]], either of them empty when
        // all are plain, or full.
        // "contentsRead" takes the object and returns the list; "contentsWrite" takes [object, list], once its cargo is in
        case "contentsRead";
        case "contentsWrite": {
            _result = [];
            (if (_operation == "contentsRead") then { [_args] } else { _args }) params [["_object", objNull, [objNull]], ["_saved", [], [[]]]];
            if (isNull _object) exitWith {};
            if (isNil QGVAR(CONTAINER_OWN)) then { GVAR(CONTAINER_OWN) = createHashMap };

            // [[what, how many], ...], always in the same order, so that two lists can be compared
            private _fnc_grouped = {
                private _byText = createHashMap;
                {
                    _x params ["_what", "_n"];
                    if (_n > 0) then {
                        private _key = toLower str _what;
                        private _had = _byText getOrDefault [_key, [_what, 0]];
                        _byText set [_key, [_what, (_had select 1) + _n]];
                    };
                } forEach _this;
                private _keys = keys _byText;
                _keys sort true;
                _keys apply { _byText get _x }
            };
            private _fnc_pairs = {
                params ["_types", "_counts"];
                private _pairs = [];
                { _pairs pushBack [_x, _counts select _forEachIndex] } forEach _types;
                _pairs call _fnc_grouped
            };
            private _fnc_holds = {
                params ["_box"];
                // most are empty, and quick to tell
                if (weaponsItemsCargo _box isEqualTo [] && {magazinesAmmoCargo _box isEqualTo []} && {getItemCargo _box isEqualTo [[], []]} && {getBackpackCargo _box isEqualTo [[], []]}) exitWith { [[], [], [], [], []] };
                [
                    (weaponsItemsCargo _box apply { [_x select [0, 7], 1] }) call _fnc_grouped,
                    (magazinesAmmoCargo _box apply { [_x select [0, 2], 1] }) call _fnc_grouped,
                    (getItemCargo _box) call _fnc_pairs,
                    (getBackpackCargo _box) call _fnc_pairs,
                    [_box] call _fnc_read
                ]
            };
            // what a new one of this class holds: some backpacks come filled, uniforms and vests never do
            private _fnc_own = {
                params ["_class"];
                private _own = GVAR(CONTAINER_OWN) get (toLower _class);
                if (isNil "_own") then {
                    private _cfg = configFile >> "CfgVehicles" >> _class;
                    private _fnc_list = {
                        params ["_list", "_entry"];
                        (configProperties [_cfg >> _list, "isClass _x", true]) apply { [getText (_x >> _entry), getNumber (_x >> "count")] }
                    };
                    _own = [
                        ((["TransportWeapons", "weapon"] call _fnc_list) apply { [[_x select 0, "", "", "", [], [], ""], _x select 1] }) call _fnc_grouped,
                        ((["TransportMagazines", "magazine"] call _fnc_list) apply { [[_x select 0, getNumber (configFile >> "CfgMagazines" >> (_x select 0) >> "count")], _x select 1] }) call _fnc_grouped,
                        (["TransportItems", "name"] call _fnc_list) call _fnc_grouped,
                        (["TransportBackpacks", "backpack"] call _fnc_list) call _fnc_grouped,
                        []
                    ];
                    GVAR(CONTAINER_OWN) set [toLower _class, _own];
                };
                _own
            };
            private _fnc_read = {
                params ["_from"];
                private _found = [];
                {
                    _x params ["_class", "_box"];
                    private _holds = [_box] call _fnc_holds;
                    private _own = [_class] call _fnc_own;
                    if (_holds isNotEqualTo _own && {(toLower str _holds) != (toLower str _own)}) then { _found pushBack [[_class, _holds], 1] };
                } forEach (everyContainer _from);
                (_found call _fnc_grouped) apply { [(_x select 0) select 0, _x select 1, (_x select 0) select 1] }
            };
            // is a loose weapon more or less than what its class comes with: other attachments, or a magazine in it
            private _fnc_changed = {
                params ["_class", "", "", "", ["_loaded", []], ["_loaded2", []]];
                if (_loaded isNotEqualTo [] || {_loaded2 isNotEqualTo []}) exitWith { true };
                private _has = ((_this select [1, 3]) + [_this param [6, ""]]) select { _x != "" } apply { toLower _x };
                private _comes = (configProperties [configFile >> "CfgWeapons" >> _class >> "LinkedItems", "isClass _x", true]) apply { toLower getText (_x >> "item") } select { _x != "" };
                _has sort true; _comes sort true;
                _has isNotEqualTo _comes
            };
            // the object's own loose weapons and magazines, each list empty when none is changed
            private _fnc_loose = {
                private _weapons = weaponsItemsCargo _object;
                private _magazines = magazinesAmmoCargo _object;
                // Most vehicles hold what others of their class hold, and a save looks at every one: each content is
                // worked out once, and found again by its hash
                if (isNil QGVAR(LOOSE_KNOWN) || {count GVAR(LOOSE_KNOWN) > 1000}) then { GVAR(LOOSE_KNOWN) = createHashMap };
                private _hash = hashValue [_weapons, _magazines];
                private _known = GVAR(LOOSE_KNOWN) get _hash;
                if (!isNil "_known") exitWith { +_known };
                _weapons = _weapons apply { _x select [0, 7] };
                _magazines = _magazines apply { _x select [0, 2] };
                // each kind once: a crate can hold hundreds of the same
                if ((keys (_weapons createHashMapFromArray [])) findIf { _x call _fnc_changed } < 0) then { _weapons = [] };
                if ((keys (_magazines createHashMapFromArray [])) findIf { (_x select 1) != getNumber (configFile >> "CfgMagazines" >> (_x select 0) >> "count") } < 0) then { _magazines = [] };
                _known = [(_weapons apply { [_x, 1] }) call _fnc_grouped, (_magazines apply { [_x, 1] }) call _fnc_grouped];
                GVAR(LOOSE_KNOWN) set [_hash, _known];
                +_known
            };
            if (_operation == "contentsRead") exitWith {
                _result = [_object] call _fnc_read;
                private _loose = call _fnc_loose;
                if (_loose isNotEqualTo [[], []]) then { _result pushBack ["", 1, _loose] };
            };

            // an ACRE radio goes in as its base class, as one lying loose does (fnc_setObjectCargo.sqf)
            private _acre = isClass (configFile >> "CfgPatches" >> "acre_main");
            private _fnc_write = {
                params ["_into", "_list"];
                private _left = createHashMap;
                {
                    if (_x isEqualType [] && {count _x == 3}) then {
                        _x params ["_class", "_n", "_holds"];
                        private _ofClass = _left getOrDefault [toLower _class, [], true];
                        for "_i" from 1 to _n do { _ofClass pushBack _holds };
                    };
                } forEach _list;
                // every container, also those the list doesn't name: they hold what their class comes with
                {
                    _x params ["_class", "_box"];
                    private _ofClass = _left getOrDefault [toLower _class, []];
                    private _holds = if (_ofClass isEqualTo []) then { [_class] call _fnc_own } else { _ofClass deleteAt 0 };
                    if ((toLower str _holds) != (toLower str ([_box] call _fnc_holds))) then {
                        clearWeaponCargoGlobal _box; clearMagazineCargoGlobal _box; clearItemCargoGlobal _box; clearBackpackCargoGlobal _box;
                        _holds params [["_weapons", []], ["_magazines", []], ["_items", []], ["_backpacks", []], ["_inside", []]];
                        { _box addWeaponWithAttachmentsCargoGlobal _x } forEach _weapons;
                        { _x params ["_magazine", "_n"]; _box addMagazineAmmoCargo [_magazine select 0, _n, _magazine select 1] } forEach _magazines;
                        {
                            _x params ["_item", "_n"];
                            if (_acre && {_item call acre_api_fnc_isRadio} && {!(_item call acre_api_fnc_isBaseRadio)}) then { _item = _item call acre_api_fnc_getBaseRadio };
                            _box addItemCargoGlobal [_item, _n];
                        } forEach _items;
                        { _box addBackpackCargoGlobal _x } forEach _backpacks;
                        [_box, _inside] call _fnc_write;
                    };
                } forEach (everyContainer _into);
            };
            [_object, _saved] call _fnc_write;

            // the loose weapons and magazines: put in by class above, so only where that isn't what was saved. A save from
            // before this has no entry for them, and they stay as they are
            private _own = _saved select { _x isEqualType [] && {count _x == 3} && {(_x select 0) isEqualTo ""} };
            if (_own isEqualTo []) exitWith {};
            private _want = (_own select 0) select 2;
            _want params [["_weapons", []], ["_magazines", []]];
            private _is = call _fnc_loose;
            if ((toLower str _weapons) != (toLower str (_is select 0))) then {
                private _plain = getWeaponCargo _object;
                clearWeaponCargoGlobal _object;
                if (_weapons isEqualTo []) then {
                    { _object addWeaponCargoGlobal [_x, (_plain select 1) select _forEachIndex] } forEach (_plain select 0);
                } else {
                    { _object addWeaponWithAttachmentsCargoGlobal _x } forEach _weapons;
                };
            };
            if ((toLower str _magazines) != (toLower str (_is select 1))) then {
                private _full = getMagazineCargo _object;
                clearMagazineCargoGlobal _object;
                if (_magazines isEqualTo []) then {
                    { _object addMagazineCargoGlobal [_x, (_full select 1) select _forEachIndex] } forEach (_full select 0);
                } else {
                    { _x params ["_magazine", "_n"]; _object addMagazineAmmoCargo [_magazine select 0, _n, _magazine select 1] } forEach _magazines;
                };
            };
        };

        // A vehicle's ACE cargo, to save with it (#1186): each virtual item (ACE's spare wheel and the like) as
        // ["v", class], each loaded object as ["o", class, its own cargo]. "" when ACE isn't loaded, or when the cargo
        // is only what ACE gives the vehicle at the start, so a save only grows by the vehicles a player has loaded
        // or emptied. Needs no module, so the profiles call it too
        case "aceCargoRead": {
            _result = "";
            private _veh = if (isNil "_args") then { objNull } else { _args };
            if (isNil "ace_cargo_fnc_loadItem" || {!(_veh isEqualType objNull)} || {isNull _veh}) exitWith {};
            // a saved list still waiting to go back in (aceCargoWrite) is what this vehicle holds: a save or a despawn
            // in that wait would otherwise keep only what the vehicle was given by itself
            private _pending = _veh getVariable "ALiVE_aceCargoPending";
            if (!isNil "_pending") exitWith { _result = +_pending };
            private _loaded = _veh getVariable ["ace_cargo_loaded", []];
            // ACE hasn't set this one up yet: its start cargo isn't there to compare
            if (_loaded isEqualTo [] && {!(_veh getVariable ["ace_cargo_initVehicle", false])}) exitWith {};
            private _list = [];
            {
                if (_x isEqualType "") then { _list pushBack ["v", _x] } else {
                    if (_x isEqualType objNull && {!isNull _x}) then { _list pushBack ["o", typeOf _x, [_x] call ALiVE_fnc_getObjectCargo] };
                };
            } forEach _loaded;
            private _start = [objNull, "aceCargoStart", _veh] call ALiVE_fnc_logistics;
            private _virtual = (_list select { (_x select 0) == "v" }) apply { toLower (_x select 1) };
            _start sort true;
            _virtual sort true;
            if ((_list findIf { (_x select 0) == "o" }) > -1 || {!(_virtual isEqualTo _start)}) then { _result = _list };
        };

        // The virtual items ACE gives a vehicle by itself (#1186), lower case: its config start cargo, and the spare wheel
        // or track ACE Repair puts in every car and tank when Add Spare Parts is on, counted the way it counts them
        case "aceCargoStart": {
            private _veh = if (isNil "_args") then { objNull } else { _args };
            private _start = [];
            if (_veh isEqualType objNull && {!isNull _veh}) then {
                { for "_i" from 1 to (getNumber (_x >> "amount")) do { _start pushBack toLower getText (_x >> "type") } } forEach ("true" configClasses (configOf _veh >> "ace_cargo" >> "cargo"));
                if (missionNamespace getVariable ["ace_repair_addSpareParts", false]) then {
                    {
                        _x params ["_kind", "_cls", "_var", "_cfg"];
                        private _n = _veh getVariable _var;
                        if (isNil "_n") then { _n = [configOf _veh >> _cfg, "NUMBER", parseNumber (_veh isKindOf _kind)] call CBA_fnc_getConfigEntry };
                        for "_i" from 1 to _n do { _start pushBack _cls };
                    } forEach [["Tank", "ace_track", "ace_repair_editorLoadedTracks", "ace_repair_spareTracks"], ["Car", "ace_wheel", "ace_repair_editorLoadedWheels", "ace_repair_spareWheels"]];
                };
            };
            _result = _start;
        };

        // Puts a saved ACE cargo list (aceCargoRead) back into a vehicle (#1186). What the vehicle is given by itself (ACE's
        // start cargo, ACE Repair's spare, a mod's own script) is left in: once that has stopped changing, only what the
        // saved list has beyond it is loaded, and what it has that the list doesn't is taken out, so nothing is added twice.
        // Each object is made again with its own cargo and loaded; whatever doesn't fit is left on the ground behind the
        // vehicle, with a log line. Server only
        case "aceCargoWrite": {
            if (isNil "_args" || {!isServer} || {isNil "ace_cargo_fnc_loadItem"}) exitWith {};
            _args params [["_veh", objNull, [objNull]], ["_list", [], [[]]]];
            if (isNull _veh) exitWith {};
            // each vehicle waits in its own script, so a load of many is not held up by it
            _veh setVariable ["ALiVE_aceCargoPending", +_list];
            [_veh, _list] spawn {
                params ["_veh", "_list"];
                private _t0 = time;
                private _until = _t0 + 15;
                waitUntil { sleep 0.5; isNull _veh || {_veh getVariable ["ace_cargo_initVehicle", false]} || {time > _until} };
                // A vehicle's own mod can load more ACE cargo by script, some of it later (3CB repair trucks: wheels
                // and tracks, the HX60's 10 s in), and none of that is in its config. Wait until what the vehicle was
                // given has stopped changing (at least 15 s in, unchanged for 4 s, 45 s at most) and compare the
                // saved list with what it holds then: loading the saved list over it put every spare in twice, and
                // what didn't fit was left on the ground at each load (KH, 9 Dec).
                private _seen = _veh getVariable ["ace_cargo_loaded", []];
                private _same = time;
                waitUntil {
                    sleep 0.5;
                    private _now = _veh getVariable ["ace_cargo_loaded", []];
                    if !(_now isEqualTo _seen) then { _seen = +_now; _same = time };
                    isNull _veh || {time > _t0 + 45} || {time > _t0 + 15 && {time - _same >= 4}}
                };
                if (!alive _veh) exitWith {};
                // the saved virtual items, less what the vehicle already holds; _short is what it holds that the saved
                // list doesn't have, because a player took it out
                private _short = ((_veh getVariable ["ace_cargo_loaded", []]) select { _x isEqualType "" }) apply { toLower _x };
                private _extra = [];
                {
                    _x params [["_kind", ""], ["_class", ""]];
                    private _i = if (_kind == "v" && {_class isEqualType ""}) then { _short find (toLower _class) } else { -1 };
                    if (_i > -1) then { _short deleteAt _i } else { _extra pushBack _x };
                } forEach _list;
                // the changes and the loads in one go, so nothing else changes the cargo list between them
                private _left = [];
                isNil {
                    // what a player took out comes out again
                    {
                        private _cls = _x;
                        private _loaded = _veh getVariable ["ace_cargo_loaded", []];
                        private _i = _loaded findIf { _x isEqualType "" && {toLower _x == _cls} };
                        if (_i > -1) then {
                            private _size = ((_loaded select _i) call ace_cargo_fnc_getSizeItem) max 0;
                            _loaded deleteAt _i;
                            _veh setVariable ["ace_cargo_loaded", _loaded, true];
                            _veh setVariable ["ace_cargo_space", (_veh call ace_cargo_fnc_getCargoSpaceLeft) + _size, true];
                        };
                    } forEach _short;
                    {
                        _x params [["_kind", ""], ["_class", ""], ["_inv", []]];
                        if (_class isEqualType "" && {isClass (configFile >> "CfgVehicles" >> _class)}) then {
                            private _in = if (_kind == "v") then { [_class, _veh, true] call ace_cargo_fnc_loadItem } else { false };
                            if (!_in) then {
                                private _spot = _veh getPos [(((boundingBoxReal _veh) select 1) select 1) + 3 + random 3, getDir _veh + 180 - 30 + random 60];
                                private _obj = createVehicle [_class, _spot, [], 0, "NONE"];
                                if (_inv isEqualType [] && {_inv isNotEqualTo []} && {!isNil QMOD(SYS_LOGISTICS)}) then { [_obj, _inv] call ALiVE_fnc_setObjectCargo };
                                if (_kind == "v" || {!([_obj, _veh, true] call ace_cargo_fnc_loadItem)}) then { _left pushBack _class };
                            };
                        };
                    } forEach _extra;
                };
                _veh setVariable ["ALiVE_aceCargoPending", nil];
                if (_left isNotEqualTo []) then {
                    ["SYS LOGISTICS - %1 at %2 had no room for all its saved ACE cargo; left on the ground behind it: %3", typeOf _veh, mapGridPosition _veh, _left] call ALiVE_fnc_dump;
                };
            };
        };

        // Puts each of these objects whose record says it was placed on a vehicle back on that vehicle, if the
        // vehicle is among them and alive (#1143). Run by a load once everything is made.
        case "restorePlaced": {
            if (isnil "_args" || {!isServer}) exitwith {};
            private _byID = createHashMap;
            { if (!isNull _x) then { private _oid = _x getVariable [QGVAR(ID), ""]; if (_oid isEqualType "" && {_oid != ""}) then { _byID set [_oid, _x] } } } forEach _args;
            {
                private _obj = _x;
                private _rec = if (isNull _obj) then { nil } else { [GVAR(STORE), _obj getVariable [QGVAR(ID), ""]] call ALiVE_fnc_HashGet };
                if (!isNil "_rec") then {
                    private _placedOn = [_rec, QGVAR(PLACED), []] call ALiVE_fnc_HashGet;
                    private _vehicle = _byID getOrDefault [[_rec, QGVAR(CONTAINER), ""] call ALiVE_fnc_HashGet, objNull];
                    if (_placedOn isEqualType [] && {count _placedOn == 2} && {!isNull _vehicle} && {alive _vehicle}) then {
                        _placedOn params ["_offset", "_dirInVehicle"];
                        _obj attachTo [_vehicle, _offset];
                        _obj setVectorDirAndUp [_dirInVehicle, [0, 0, 1]];
                        _obj setVariable [QGVAR(CONTAINER), _vehicle, true];
                        _obj setVariable [QGVAR(PLACED), [_offset, _dirInVehicle], true];
                        _vehicle setVariable [QGVAR(CARGO_PLACED), ((_vehicle getVariable [QGVAR(CARGO_PLACED), []]) - [objNull, _obj]) + [_obj], true];
                        [_logic, "watchPlaced", [_vehicle]] call ALiVE_fnc_logistics;
                    };
                };
            } forEach _args;
            _result = true;
        };

        case "convertData": {
            if (isnil "_args") exitwith {};

            private ["_data","_convertedData","_selection_1","_selection_2"];

            _data = _args;

            if !(typeName _data == "ARRAY" && {count _data > 2} && {count (_data select 2) > 0}) exitwith {_result = _data};

            _dataSet = [
                [QGVAR(ID),"ASL_ID"],
                [QGVAR(TYPE),"ASL_TY"],
                [QGVAR(POSITION),"ASL_PO"],
                [QGVAR(VECDIRANDUP),"ASL_VD"],
                [QGVAR(CARGO),"ASL_CA"],
                [QGVAR(FUEL),"ASL_FU"],
                [QGVAR(DAMAGE),"ASL_DA"],
                [QGVAR(POINTDAMAGE),"ASL_HP"],
                [QGVAR(CONTAINER),"ASL_CO"],
                [QGVAR(NOREMAP),"ASL_NR"],
                // placed in Eden, so a load drops it rather than doubling it after an Eden move
                [QGVAR(EDITOR),"ASL_ED"],
                // kept for players (#1210), so the save gate still keeps it after a restart
                [QGVAR(KEEP),"ASL_KP"],
                // ordered by players (#1306), so vehicles still can't destroy the crate after a restart
                [QGVAR(ORDERED),"ASL_OR"],
                // ACE fuel and ammo cargo (#869); a key left off this list is dropped from the save
                [QGVAR(ACEFUEL),"ASL_AF"],
                [QGVAR(ACEAMMO),"ASL_AA"],
                // who bought a Recruitment vehicle, and for how much
                [QGVAR(RECRUITEDBY),"ASL_RB"],
                [QGVAR(RECRUITCOST),"ASL_RC"],
                // a Combat Support transport players took (#1202)
                [QGVAR(TAKEN),"ASL_TK"],
                // a vehicle placed in Eden and synced to Combat Support (#1343)
                [QGVAR(CSASSET),"ASL_CS"],
                // the sides it has had: first, last AI crew, last crew (#1202)
                [QGVAR(SIDES),"ASL_SD"],
                // paint and fitted parts from the Garage (#1104)
                [QGVAR(CUSTOM),"ASL_CU"],
                // a vehicle's ACE cargo (#1186)
                [QGVAR(ACECARGO),"ASL_AK"],
                // a destroyed map object's number on the map
                [QGVAR(MAPOBJECT),"ASL_MO"],
                ["_rev","_rev"]
            ];

            _convertedData = [] call ALIVE_fnc_hashCreate;

            if (isnil {[(_data select 2 select 0),"ASL_ID"] call ALiVE_fnc_HashGet}) then {
                _selection_1 = {_x select 1};
                _selection_2 = {_x select 0};
            } else {
                _selection_1 = {_x select 0};
                _selection_2 = {_x select 1};
            };

            {
                private ["_convertedObject","_args"];

                _convertedObject = [] call ALIVE_fnc_hashCreate;
                _args = [_data,_x] call ALiVE_fnc_HashGet;

                {[_convertedObject,call _selection_1,[_args,call _selection_2] call ALiVE_fnc_HashGet] call ALiVE_fnc_HashSet} foreach _dataSet;
                [_convertedData,_x,_convertedObject] call ALiVE_fnc_HashSet;
            } foreach (_data select 1);

            if(ALiVE_SYS_DATA_DEBUG_ON) then {
                _convertedData call ALiVE_fnc_InspectHash;
            };

            _result = _convertedData;
        };

        case "blacklist": {
            if !(isnil "_args") then {
                if(typeName _args == "STRING") then {
                    if !(_args == "") then {
                        _args = [_args, " ", ""] call CBA_fnc_replace;
                        _args = [_args, "[", ""] call CBA_fnc_replace;
                        _args = [_args, "]", ""] call CBA_fnc_replace;
                        _args = [_args, "'", ""] call CBA_fnc_replace;
                        _args = [_args, """", ""] call CBA_fnc_replace;
                        _args = [_args, ","] call CBA_fnc_split;

                        if(count _args > 0) then {
                            _logic setVariable [_operation, _args];
                        };
                    } else {
                        _logic setVariable [_operation, DEFAULT_BLACKLIST];
                    };
                } else {
                    if(typeName _args == "ARRAY") then {
                        _logic setVariable [_operation, _args];
                    };
                };
            } else {
                _logic setVariable [_operation, DEFAULT_BLACKLIST];
            };

            _result = _logic getVariable [_operation, DEFAULT_BLACKLIST];
        };

        default {
            _result = [_logic, _operation, _args] call SUPERCLASS;
        };
};

TRACE_1("ALiVE SYS LOGISTICS - output",_result);

if !(isnil "_result") then {
    _result;
};