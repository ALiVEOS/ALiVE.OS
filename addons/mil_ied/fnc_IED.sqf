#include "\x\alive\addons\mil_ied\script_component.hpp"
SCRIPT(ied);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_IED
Description:
Creates the server side object to store settings

Parameters:
Nil or Object - If Nil, return a new instance. If Object, reference an existing instance.
String - The selected function
Array - The selected parameters

Returns:
Any - The new instance or the result of the selected function and parameters

Attributes:
Boolean - debug - Debug enabled

INT - IED_Threat -
        values[]= {0,50,100,200,350};
        texts[]= {"None","Low","Med","High","Extreme"};
        default = 50;
INT - Starting_IED_Threat -
        values[]= {0,50,100,200,350};
        texts[]= {"None","Low","Med","High","Extreme"};
        default = 0;
INT - Bomber_Threat -
        values[]= {0,10,20,30,50};
        texts[]= {"None","Low","Med","High","Extreme"};
        default = 10;
INT - Locs_IED -
        values[]= {0,1,2};
        texts[]= {"Random","Enemy Occupied Only","Unoccupied"};
        default = 0;
INT - Ambient_VB-IEDs -
        values[]= {0,5,10,15,30};
        texts[]= {"None","Low","Med","High","Extreme"};
        default = 5;


Examples:
(begin example)
// Create instance by placing editor module and specifiying name myModule
(end)

See Also:
- <ALIVE_fnc_IEDInit>
- <ALIVE_fnc_IEDMenuDef>

Author:
Tupolov, modificationss by Trapw0w
Jman

Peer reviewed:
nil

// Arma 2 Classes
DEFAULT_ROADIEDS ["Land_IED_v1_PMC","Land_IED_v2_PMC","Land_IED_v3_PMC","Land_IED_v4_PMC"];
DEFAULT_URBANIEDS ["Land_IED_v1_PMC","Land_IED_v2_PMC","Land_IED_v3_PMC","Land_IED_v4_PMC","Land_IED_v1_PMC","Land_IED_v2_PMC","Land_IED_v3_PMC","Land_IED_v4_PMC","Land_Misc_Rubble_EP1","Land_Misc_Garb_Heap_EP1","Garbage_container","Misc_TyreHeapEP1","Misc_TyreHeap","Garbage_can","Land_bags_EP1"];
DEFAULT_CLUTTER ["Land_Misc_Rubble_EP1","Land_Misc_Garb_Heap_EP1","Garbage_container","Misc_TyreHeapEP1","Misc_TyreHeap","Garbage_can","Land_bags_EP1"]

---------------------------------------------------------------------------- */

#define SUPERCLASS ALIVE_fnc_baseClass
#define MAINCLASS ALIVE_fnc_ied
// Threat DEFAULT_ fallbacks are used when the Eden module attribute is not
// explicitly set on the logic (legacy SQMs, upgraded missions, edge cases
// where the attribute-to-logic sync didn't land). These MUST match the
// CfgVehicles `defaultValue` for each attribute or users see surprise
// spawns despite picking "None" in the module UI - see issue #824:
// "empty ambient vehicles whenever I place down an IED Threat module,
//  even with VBIED threat = None".
//
// UI default is "None" (value 0) for all three; VB_IED_Threat and
// Bomber_Threat previously defaulted to 5 and 15 here, producing ~5% of
// towns with surprise VBIED cars and ~15% with suicide bombers on legacy
// missions that never had the attribute synced.
//
// IED_Threat kept at 60 intentionally - if an unconfigured mil_ied module
// produces NO IEDs at all, the module is functionally off and the user
// likely doesn't know why. Non-zero fallback here is "do something useful
// even if unconfigured"; non-zero on Bomber/VBIED is "silently add scary
// things the user didn't ask for". Different trade-off.
#define DEFAULT_BOMBER_THREAT 0
#define DEFAULT_IED_THREAT 60
#define DEFAULT_VB_IED_THREAT 0
#define DEFAULT_VB_IED_SIDE "CIV"
#define DEFAULT_LOCS_IED 0
#define DEFAULT_STARTING_IED_THREAT 0
#define DEFAULT_TAOR []
#define DEFAULT_BLACKLIST []
#define DEFAULT_ROADIEDS ["ALIVE_IEDUrbanSmall_Remote_Ammo","ALIVE_IEDLandSmall_Remote_Ammo","ALIVE_IEDUrbanBig_Remote_Ammo","ALIVE_IEDLandBig_Remote_Ammo"]
#define DEFAULT_URBANIEDS ["ALIVE_IEDUrbanSmall_Remote_Ammo","ALIVE_IEDUrbanBig_Remote_Ammo","Land_JunkPile_F","Land_GarbageContainer_closed_F","Land_GarbageBags_F","Land_Tyres_F","Land_GarbagePallet_F","Land_Basket_F","Land_Sack_F","Land_Sacks_goods_F","Land_Sacks_heap_F","Land_BarrelTrash_F"]
#define DEFAULT_CLUTTER ["Land_JunkPile_F","Land_GarbageContainer_closed_F","Land_GarbageBags_F","Land_Tyres_F","Land_GarbagePallet_F","Land_Basket_F","Land_Sack_F","Land_Sacks_goods_F","Land_Sacks_heap_F","Land_BarrelTrash_F"]

private ["_logic","_operation","_args","_result"];

TRACE_1("IED - input",_this);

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
        case "create": {
                if (isServer) then {
                    // Ensure only one module is used
                    if !(isNil QUOTE(ADDON)) then {
                        _logic = ADDON;
                        ERROR_WITH_TITLE(str _logic, localize "STR_ALIVE_IED_ERROR1");
                    } else {
                        _logic = (createGroup sideLogic) createUnit [QUOTE(ADDON), [0,0], [], 0, "NONE"];
                        ADDON = _logic;
                    };

                    //Push to clients
                    PublicVariable QUOTE(ADDON);
                };

                TRACE_1("Waiting for object to be ready",true);

                waituntil {!isnil QUOTE(ADDON)};

                _logic = ADDON;

                TRACE_1("Creating class on all localities",true);

                // initialise module game logic on all localities
                _logic setVariable ["super", SUPERCLASS];
                _logic setVariable ["class", MAINCLASS];

                _args = _logic;
        };
        case "init": {
                /*
                MODEL - no visual just reference data
                - server side object only
                - ied threat
                - vb-ied threat
                - bomber threat
                - ied locations
                */

                // Ensure only one module is used
                if (isServer && !(isNil QUOTE(ADDON))) exitWith {
                        ERROR_WITH_TITLE(str _logic, localize "STR_ALIVE_ied_ERROR1");
                };

                if (isServer) then {
                    // and publicVariable to clients
                    private ["_debug","_mapInfo","_center","_radius","_taor","_blacklist","_errorMessage","_error1","_error2"];

                    _errorMessage = "Please include the Requires ALiVE module! %1 %2";
                    _error1 = ""; _error2 = ""; //defaults
                    if(
                        !(["ALiVE_require"] call ALiVE_fnc_isModuleavailable)
                       ) exitwith {
                        [_errorMessage,_error1,_error2] call ALIVE_fnc_dumpR;
                    };

                    ADDON = _logic;

                    // Create store initially on server
                    GVAR(STORE) = [] call ALIVE_fnc_hashCreate;
                    GVAR(Loaded) = false;

                    // if server, initialise module game logic
                    ADDON setVariable ["super", SUPERCLASS];
                    ADDON setVariable ["class", MAINCLASS];
                    ADDON setVariable ["init", true, true];

                    [ADDON, "debug", _logic getVariable ["debug", false]] call MAINCLASS;
                    [ADDON, "taor", _logic getVariable ["taor", DEFAULT_TAOR]] call MAINCLASS;
                    [ADDON, "blacklist", _logic getVariable ["blacklist", DEFAULT_BLACKLIST]] call MAINCLASS;
                    [ADDON, "roadIEDClasses", _logic getVariable ["roadIEDClasses", DEFAULT_ROADIEDS]] call MAINCLASS;
                    [ADDON, "urbanIEDClasses", _logic getVariable ["urbanIEDClasses", DEFAULT_URBANIEDS]] call MAINCLASS;
                    [ADDON, "clutterClasses", _logic getVariable ["clutterClasses", DEFAULT_CLUTTER]] call MAINCLASS;
                    // Legacy migration: earlier versions used a binary `thirdParty` Yes/No,
                    // then a numeric `integrationMode` (0/1/2). The new `integrationChoice`
                    // is a STRING ("_auto", "_force_alive", or a registry className).
                    // Missions saved with either legacy shape get mapped in-place so the
                    // mission-maker doesn't need to re-visit the Eden attribute.
                    private _legacyTp      = _logic getVariable ["thirdParty", nil];
                    private _legacyIMode   = _logic getVariable ["integrationMode", nil];
                    private _iChoiceCurrent = _logic getVariable ["integrationChoice", nil];
                    if (isNil "_iChoiceCurrent") then {
                        private _migrated = nil;
                        if (!isNil "_legacyIMode") then {
                            // 0 = Auto, 1 = ForceDefer (Yes), 2 = ForceALiVE (No)
                            _migrated = switch (_legacyIMode) do {
                                case 2: { "_force_alive" };
                                case 1: { "_auto" };   // old ForceDefer -> Auto (any detected mine wins)
                                default { "_auto" };
                            };
                        } else {
                            if (!isNil "_legacyTp") then {
                                private _on = (_legacyTp isEqualTo true) ||
                                              (_legacyTp isEqualTo 1) ||
                                              (_legacyTp isEqualTo "1") ||
                                              (_legacyTp isEqualTo "true");
                                _migrated = if (_on) then { "_auto" } else { "_force_alive" };
                            };
                        };
                        if (!isNil "_migrated") then {
                            _logic setVariable ["integrationChoice", _migrated];
                            // A mission has one legacy setting or the other, and an unset one can't
                            // go into the log line as it is.
                            ["ALIVE-%1 MIL_IED: legacy integration setting migrated to integrationChoice='%2' (from thirdParty=%3, integrationMode=%4)",
                                time, _migrated, if (isNil "_legacyTp") then {"none"} else {_legacyTp}, if (isNil "_legacyIMode") then {"none"} else {_legacyIMode}] call ALiVE_fnc_dump;
                        };
                    };
                    [ADDON, "integrationChoice", _logic getVariable ["integrationChoice", "_auto"]] call MAINCLASS;
                    [ADDON, "aiTriggerable", _logic getVariable ["AI_Triggerable", false]] call MAINCLASS;

                    // Who counts with AI Units Trigger IEDs on: a player, or AI on a player's side or a
                    // side friendly to it. Civilians and the players' enemies (the town's own garrison)
                    // walked into the IEDs and used them up, and the bomber with them. Takes a man or
                    // a crewed vehicle, as a trigger's list holds.
                    ALiVE_fnc_iedAICounts = {
                        private _crew = (crew _this) select {alive _x};
                        if (_crew isEqualTo []) then { _crew = [_this] };
                        if ((_crew findIf {isPlayer _x}) > -1) exitWith { true };
                        private _side = side group (_crew select 0);
                        if (_side == civilian) exitWith { false };
                        // The players' sides, worked out at most every 2 s (the trigger asks
                        // twice a second for every unit in its area). Only West, East and
                        // Independent count: a headless client, virtual Zeus or spectator is a logic.
                        if (time - (missionNamespace getVariable ["ALiVE_IED_playerSidesAt", -10]) > 2) then {
                            private _sides = [];
                            { private _s = side group _x; if (_s in [west, east, independent]) then { _sides pushBackUnique _s } } forEach allPlayers;
                            ALiVE_IED_playerSides = _sides;
                            ALiVE_IED_playerSidesAt = time;
                        };
                        (ALiVE_IED_playerSides findIf {(_x getFriend _side) >= 0.6}) > -1
                    };

                    // A player a suicide bomber leaves alone: one on the insurgents' side or a side friendly
                    // to it (A. Ares on Discord, 28 Oct, playing as the insurgents). The insurgents are the
                    // sides of the asymmetric AI Commanders, worked out at most every 10 s; with none, every
                    // player is a target, as before. Takes a man or a crewed vehicle.
                    ALiVE_fnc_iedBomberSpares = {
                        if (time - (missionNamespace getVariable ["ALiVE_IED_insSidesAt", -20]) > 10) then {
                            private _sides = [];
                            {
                                if (_x isEqualType [] && {([_x, "controltype", ""] call ALiVE_fnc_hashGet) == "asymmetric"}) then {
                                    private _s = [_x, "side", ""] call ALiVE_fnc_hashGet;
                                    if (_s isEqualType "") then { _s = [_s] call ALIVE_fnc_sideTextToObject };
                                    if (_s isEqualType west) then { _sides pushBackUnique _s };
                                };
                            } forEach (missionNamespace getVariable ["OPCOM_instances", []]);
                            ALiVE_IED_insSides = _sides;
                            ALiVE_IED_insSidesAt = time;
                        };
                        if (ALiVE_IED_insSides isEqualTo []) exitWith { false };
                        private _crew = (crew _this) select {alive _x};
                        if (_crew isEqualTo []) then { _crew = [_this] };
                        private _side = side group (_crew select 0);
                        (ALiVE_IED_insSides findIf {(_x getFriend _side) >= 0.6}) > -1
                    };

                    // Normalize numeric/bool Combo attributes through their case handlers.
                    // Eden can store the raw defaultValue string ("0"/"1"/"0.02") when the
                    // user never touched an attribute; each case handler coerces to the
                    // declared type so downstream reads get a clean SCALAR/BOOL.
                    [ADDON, "Persistence",                       _logic getVariable ["Persistence", false]] call MAINCLASS;
                    [ADDON, "IED_Threat",                        _logic getVariable ["IED_Threat", 0]] call MAINCLASS;
                    [ADDON, "IED_Starting_Threat",               _logic getVariable ["IED_Starting_Threat", 0]] call MAINCLASS;
                    [ADDON, "IED_Detection",                     _logic getVariable ["IED_Detection", 1]] call MAINCLASS;
                    [ADDON, "Bomber_Threat",                     _logic getVariable ["Bomber_Threat", 0]] call MAINCLASS;
                    [ADDON, "Drone_Threat",                      _logic getVariable ["Drone_Threat", 0]] call MAINCLASS;
                    [ADDON, "VB_IED_Threat",                     _logic getVariable ["VB_IED_Threat", 0]] call MAINCLASS;
                    [ADDON, "Locs_IED",                          _logic getVariable ["Locs_IED", 0]] call MAINCLASS;
                    // Car bomb tells, each Yes (1) or No (0); read by ALiVE_fnc_vbiedTells and createDrivenVBIED
                    {
                        _x params ["_name", "_default"];
                        private _v = _logic getVariable [_name, _default];
                        if (_v isEqualType "") then { _v = parseNumber _v };
                        if (_v isEqualType true) then { _v = [0, 1] select _v };
                        if !(_v isEqualType 0) then { _v = _default };
                        ADDON setVariable [_name, _v];
                    } forEach [["VB_Tell_Load", 1], ["VB_Tell_Low", 0], ["VB_Tell_Beep", 1], ["VB_Tell_Detector", 1], ["VB_Tell_Driver", 1]];
                    [ADDON, "IED_Engineer_Challenge",            _logic getVariable ["IED_Engineer_Challenge", 1]] call MAINCLASS;
                    // Ambush Squad (#1282): 0 it comes in after the blast (default), 1 it waits near the IED; read by armIED
                    private _ambushWait = _logic getVariable ["IED_Ambush_Waiting", 0];
                    if (_ambushWait isEqualType "") then { _ambushWait = parseNumber _ambushWait };
                    ADDON setVariable ["IED_Ambush_Waiting", _ambushWait];
                    // Trigger Man Chance (#578), percent; read by armIED.
                    private _dickerChance = _logic getVariable ["IED_Dicker_Chance", 0];
                    if (_dickerChance isEqualType "") then { _dickerChance = parseNumber _dickerChance };
                    ADDON setVariable ["IED_Dicker_Chance", _dickerChance];
                    // Trigger Man Classes (#1194): the classes a trigger man is made from, as ["a","b"] or a,b; classes the
                    // game doesn't have are dropped. Empty: he is dressed as a civilian already about (armIED).
                    private _dickerType = _logic getVariable ["IED_Dicker_Type", ""];
                    if !(_dickerType isEqualType "") then { _dickerType = "" };
                    private _dickerTypes = ((_dickerType splitString "[]"",' ") select { isClass (configFile >> "CfgVehicles" >> _x) && {getNumber (configFile >> "CfgVehicles" >> _x >> "isMan") == 1} });
                    ADDON setVariable ["IED_Dicker_Types", _dickerTypes];
                    // Jammer Radius (m, 0 = off) and Jammer Vehicles (class names); read by armIED for trigger man IEDs
                    private _jamRadius = _logic getVariable ["IED_Jammer_Radius", 150];
                    if (_jamRadius isEqualType "") then { _jamRadius = if (_jamRadius isEqualTo "") then { 150 } else { parseNumber _jamRadius } };
                    if (!(_jamRadius isEqualType 0) || {_jamRadius < 0}) then { _jamRadius = 150 };
                    ADDON setVariable ["IED_Jammer_Radius", _jamRadius];
                    private _jamClasses = _logic getVariable ["IED_Jammer_Vehicles", ""];
                    if (_jamClasses isEqualType "") then { _jamClasses = (([_jamClasses, " ", ""] call CBA_fnc_replace) splitString ",") apply { toLower _x } };
                    if !(_jamClasses isEqualType []) then { _jamClasses = [] };
                    ADDON setVariable ["IED_Jammer_Vehicles", _jamClasses];
                    // Carried Jammers (backpack, weapon or item classes) and Carried Jammer Radius (m, 0 = off); read by iedJammerNear
                    private _jamCarried = _logic getVariable ["IED_Jammer_Carried", ""];
                    if (_jamCarried isEqualType "") then { _jamCarried = (([_jamCarried, " ", ""] call CBA_fnc_replace) splitString ",") apply { toLower _x } };
                    if !(_jamCarried isEqualType []) then { _jamCarried = [] };
                    ADDON setVariable ["IED_Jammer_Carried", createHashMapFromArray (_jamCarried apply { [_x, true] })];
                    private _jamCarriedRadius = _logic getVariable ["IED_Jammer_Carried_Radius", 50];
                    if (_jamCarriedRadius isEqualType "") then { _jamCarriedRadius = if (_jamCarriedRadius isEqualTo "") then { 50 } else { parseNumber _jamCarriedRadius } };
                    if (!(_jamCarriedRadius isEqualType 0) || {_jamCarriedRadius < 0}) then { _jamCarriedRadius = 50 };
                    ADDON setVariable ["IED_Jammer_Carried_Radius", _jamCarriedRadius];
                    // Re-arm Cleared Areas, in-game hours (0 = never); read by createIED.
                    private _rearmCleared = _logic getVariable ["IED_Rearm_Cleared", 0];
                    if (_rearmCleared isEqualType "") then { _rearmCleared = parseNumber _rearmCleared };
                    if (!(_rearmCleared isEqualType 0) || {_rearmCleared < 0}) then { _rearmCleared = 0 };
                    ADDON setVariable ["IED_Rearm_Cleared", _rearmCleared];
                    // Bomber Wait (minutes) and its Random Spread (percent), Bomber Wait Shared Within and Car Bomb Start Distance (metres);
                    // read by bomberDispatch and createDrivenVBIED. Blank or below zero keeps the default.
                    {
                        _x params ["_name", "_default"];
                        private _v = _logic getVariable [_name, _default];
                        if (_v isEqualType "") then { _v = if ((trim _v) == "") then { _default } else { parseNumber _v } };
                        if (!(_v isEqualType 0) || {_v < 0}) then { _v = _default };
                        ADDON setVariable [_name, _v];
                    } forEach [["Bomber_Dispatch_Wait", 10], ["Bomber_Dispatch_Spread", 50], ["Bomber_Dispatch_Share", 150], ["VB_Min_Distance", 300],
                        ["Drone_Max", 2], ["Drone_Wait", 10], ["Drone_Range", 2000], ["Drone_Battery", 10], ["Drone_Roam", 0], ["Drone_Dropper", 0]];
                    // FPV drone Warhead (SMALL, MEDIUM or LARGE), Jammers Stop Drones, Chance To Explode When Downed and Drone Class;
                    // read by bomberDispatch and createFPVDrone
                    private _charge = _logic getVariable ["Drone_Charge", "MEDIUM"];
                    if !(_charge isEqualType "") then { _charge = "MEDIUM" };
                    ADDON setVariable ["Drone_Charge", ["MEDIUM", toUpper _charge] select ((toUpper _charge) in ["SMALL", "LARGE"])];
                    {
                        _x params ["_name", "_default"];
                        private _v = _logic getVariable [_name, _default];
                        if (_v isEqualTo "") then { _v = _default };
                        if (_v isEqualType "") then { _v = (toLower _v) in ["1", "true"] };
                        if (_v isEqualType 0) then { _v = _v > 0 };
                        if !(_v isEqualType true) then { _v = _default };
                        ADDON setVariable [_name, _v];
                    } forEach [["Drone_Jammed", true], ["Drone_Abandoned", false], ["Drone_Boats", false], ["Drone_Operators", false]];
                    // Drone Targets: players only (PLAYERS, default) or players and hostile AI (ALL); read by bomberDispatch and createFPVDrone
                    private _dTargets = _logic getVariable ["Drone_Targets", "PLAYERS"];
                    ADDON setVariable ["Drone_Targets", ["PLAYERS", "ALL"] select (_dTargets isEqualType "" && {(toUpper _dTargets) == "ALL"})];
                    // Drone Evasion: OFF, NORMAL, ABOVE (Normal, and vehicles with guns attacked from above) or MIXED (default, also
                    // for a mission saved without it: each drone is one or the other, #1297); read by createFPVDrone (#1293)
                    private _dEvade = _logic getVariable ["Drone_Evasion", "MIXED"];
                    if !(_dEvade isEqualType "") then { _dEvade = "MIXED" };
                    ADDON setVariable ["Drone_Evasion", ["MIXED", toUpper _dEvade] select ((toUpper _dEvade) in ["OFF", "NORMAL", "ABOVE"])];
                    // Drone Detectability: NORMAL (default) or VERYLOW; read by createFPVDrone (#1293)
                    private _dDetect = _logic getVariable ["Drone_Detect", "NORMAL"];
                    ADDON setVariable ["Drone_Detect", ["NORMAL", "VERYLOW"] select (_dDetect isEqualType "" && {(toUpper _dDetect) == "VERYLOW"})];
                    // Chance To Explode When Downed, 0 to 100 (default 50); the old Yes and No read as 100 and 0
                    private _downed = _logic getVariable ["Drone_ShotDown", 50];
                    if (_downed isEqualType "") then {
                        _downed = switch (toLower (trim _downed)) do { case "true": { 100 }; case "false": { 0 }; case "": { 50 }; default { parseNumber _downed } };
                    };
                    if (_downed isEqualType true) then { _downed = [0, 100] select _downed };
                    if !(_downed isEqualType 0) then { _downed = 50 };
                    ADDON setVariable ["Drone_ShotDown", (_downed max 0) min 100];
                    private _droneClass = _logic getVariable ["Drone_Class", ""];
                    ADDON setVariable ["Drone_Class", [_droneClass, ""] select !(_droneClass isEqualType "")];
                    if ((ADDON getVariable "Drone_Class") isEqualType "") then { ADDON setVariable ["Drone_Class", trim (ADDON getVariable "Drone_Class")] };
                    // Dropper Drone Class (#1152): empty leaves droppers on Drone Class
                    private _dropperClass = _logic getVariable ["Drone_DropperClass", ""];
                    ADDON setVariable ["Drone_DropperClass", if (_dropperClass isEqualType "") then { trim _dropperClass } else { "" }];
                    // Drones Launched By: every AI Commander's side (ALL, default) or only the insurgent ones; read by bomberDispatch
                    private _launchers = _logic getVariable ["Drone_Launchers", "ALL"];
                    ADDON setVariable ["Drone_Launchers", ["ALL", "INSURGENT"] select (_launchers isEqualType "" && {(toUpper _launchers) == "INSURGENT"})];
                    // FPV Drones When LAFS Is Loaded: Off (default) leaves drones to the Light AI Fire Support mod, Both keeps ALiVE's too
                    private _lafsMode = _logic getVariable ["Drone_LAFS", "OFF"];
                    private _lafsOff = !(_lafsMode isEqualType "" && {(toUpper _lafsMode) == "BOTH"}) && {!isNil "ALiVE_fnc_LAFSCompat"} && {["loaded"] call ALiVE_fnc_LAFSCompat};
                    ADDON setVariable ["Drone_LAFSOff", _lafsOff];
                    if (_lafsOff) then { ["ALIVE IED: the Light AI Fire Support mod is loaded, so ALiVE launches no FPV drones (FPV Drones When LAFS Is Loaded: Off)"] call ALiVE_fnc_dump };
                    [ADDON, "IED_Engineer_Trip_Base",            _logic getVariable ["IED_Engineer_Trip_Base", 0.02]] call MAINCLASS;
                    [ADDON, "IED_Engineer_Trip_ThresholdMin",    _logic getVariable ["IED_Engineer_Trip_ThresholdMin", 0.7]] call MAINCLASS;
                    [ADDON, "IED_Engineer_Trip_ThresholdMax",    _logic getVariable ["IED_Engineer_Trip_ThresholdMax", 1.3]] call MAINCLASS;
                    [ADDON, "IED_Engineer_Decay_Rate",           _logic getVariable ["IED_Engineer_Decay_Rate", 0.01]] call MAINCLASS;
                    [ADDON, "IED_Engineer_Disarm_BaseTime",      _logic getVariable ["IED_Engineer_Disarm_BaseTime", 60]] call MAINCLASS;
                    [ADDON, "IED_Engineer_Disarm_NewDeviceBase", _logic getVariable ["IED_Engineer_Disarm_NewDeviceBase", 0.75]] call MAINCLASS;
                    [ADDON, "roadIEDClasses_autoDetect",         _logic getVariable ["roadIEDClasses_autoDetect", 0]] call MAINCLASS;
                    [ADDON, "urbanIEDClasses_autoDetect",        _logic getVariable ["urbanIEDClasses_autoDetect", 0]] call MAINCLASS;
                    [ADDON, "clutterClasses_autoDetect",         _logic getVariable ["clutterClasses_autoDetect", 0]] call MAINCLASS;

                    publicVariable QUOTE(ADDON);

                    // Auto-detect 3rd-party IED integrations from Cfg3rdPartyIEDs.
                    private _integrations = call ALIVE_fnc_detectIEDIntegrations;
                    ADDON setVariable ["detectedIEDIntegrations", _integrations, true];

                    // Resolve the effective integration mode. integrationChoice is a STRING:
                    //   "_auto"         - pick based on detection (default)
                    //   "_force_alive"  - full ALiVE pipeline, ignore detection
                    //   <className>     - the registry className of a specific integration
                    //                     (e.g. "ACE_Explosives"). If the named integration
                    //                     is currently detected, use its declared mode;
                    //                     otherwise fall back to Auto + warn.
                    //
                    // Auto rule: if any NON-vanilla detected integration declares mode="mine",
                    // use "mine" globally; otherwise use "alive". The vanilla baseline entry
                    // is informational and does not by itself force a mode choice.
                    private _fnAutoResolve = {
                        private _anyMine = (_integrations findIf {
                            (_x get "className") != "ALiVE_Vanilla_A3" &&
                            (_x get "mode") == "mine"
                        }) >= 0;
                        if (_anyMine) then { "mine" } else { "alive" }
                    };
                    private _iChoice = ADDON getVariable ["integrationChoice", "_auto"];
                    private _resolved = switch (true) do {
                        case (_iChoice == "_force_alive"): { "alive" };
                        case (_iChoice == "_auto"):        { call _fnAutoResolve };
                        default {
                            private _match = _integrations findIf { (_x get "className") == _iChoice };
                            if (_match >= 0) then {
                                (_integrations select _match) get "mode"
                            } else {
                                ["ALIVE-%1 MIL_IED WARNING: integrationChoice='%2' is not a currently loaded integration; falling back to Auto", time, _iChoice] call ALiVE_fnc_dump;
                                call _fnAutoResolve
                            };
                        };
                    };
                    ADDON setVariable ["resolvedIntegrationMode", _resolved, true];

                    // ----- Phase 3c: resolved IED class pools with autoDetect + edit detect -
                    // Per-category resolution matrix:
                    //
                    //   autoDetect | edited | source pool
                    //   -----------+--------+--------------------------------------------
                    //   No         | any    | base (current attribute value)
                    //   Yes        | no     | candidate integration's classes (or base if empty)
                    //   Yes        | yes    | base UNION candidate integration's classes
                    //   Auto       | no     | Phase 3b: integration if iChoice/resolved picks it,
                    //              |        | else base
                    //   Auto       | yes    | base (respect user override)
                    //
                    // "edited" = current attribute value differs from compile-time DEFAULT_*.
                    // "candidate integration" = the integration we'd source classes from
                    // regardless of iChoice (for autoDetect=Yes): if iChoice picks a specific
                    // integration use that; otherwise pick the first non-vanilla integration
                    // eligible for auto-pick (mine-mode by default, plus any alive-mode
                    // entry that explicitly sets `autoPickEligible = 1` -- see
                    // Cfg3rdPartyIEDs.hpp ACE_Explosives for the canonical use of that flag).
                    // User's _additional field is ALWAYS appended, de-duplicated.
                    private _candidateIntegration = nil;
                    private _matchIdx = if (_iChoice == "_auto" || _iChoice == "_force_alive") then {
                        _integrations findIf {
                            (_x get "className") != "ALiVE_Vanilla_A3" &&
                            (
                                (_x get "mode") == "mine" ||
                                ((_x getOrDefault ["autoPickEligible", 0]) == 1)
                            )
                        }
                    } else {
                        _integrations findIf { (_x get "className") == _iChoice };
                    };
                    if (_matchIdx >= 0) then {
                        _candidateIntegration = _integrations select _matchIdx;
                    };

                    // _autoModeFollowsIntegration: under autoDetect=Auto, does iChoice imply
                    // we should swap in the integration? Mirrors the Phase 3b rule. On Auto an
                    // integration that opts in (ACE Explosives' autoPickEligible) is taken too:
                    // it keeps the ALiVE pipeline, so the resolved mode stays "alive", and that
                    // alone used to leave Auto with nothing to swap in.
                    private _autoModeFollowsIntegration = !(_iChoice == "_force_alive") &&
                                                          !(_iChoice == "_auto" && _resolved == "alive" && isNil "_candidateIntegration");

                    // The road and urban Additional Classes, kept apart for createIED: in the modes
                    // that leave arming to a mod or the engine, ALiVE arms these itself.
                    private _additionalIED = [];
                    private _fnResolveClasses = {
                        params ["_category", "_defaultArr"];
                        private _base       = [ADDON, _category] call MAINCLASS;
                        private _autoDetect = ADDON getVariable [_category + "_autoDetect", 0];
                        private _edited     = !(_base isEqualTo _defaultArr);
                        private _iClasses   = if (!isNil "_candidateIntegration") then {
                            _candidateIntegration get _category
                        } else { [] };
                        private _hasIClasses = (count _iClasses > 0);

                        private _pool = switch (_autoDetect) do {
                            case 2: { +_base };                      // No - never integration
                            case 1: {                                // Yes - always merge if any
                                if (_hasIClasses) then {
                                    if (_edited) then {
                                        // user override - union with integration
                                        private _p = +_base;
                                        { if (!(_x in _p)) then { _p pushBack _x; }; } forEach _iClasses;
                                        _p
                                    } else {
                                        // base is default - replace with integration (Option A)
                                        +_iClasses
                                    };
                                } else { +_base };
                            };
                            default {                                // Auto (0)
                                if (_edited) then {
                                    +_base                            // respect user edits
                                } else {
                                    if (_autoModeFollowsIntegration && _hasIClasses) then {
                                        +_iClasses                    // Phase 3b behaviour
                                    } else {
                                        +_base
                                    };
                                };
                            };
                        };

                        // Stack user's _additional, deduped.
                        private _addStr = _logic getVariable [_category + "_additional", ""];
                        if (typeName _addStr == "STRING" && {_addStr != ""}) then {
                            private _addArr = [_addStr, " ", ""] call CBA_fnc_replace;
                            _addArr = [_addArr, ","] call CBA_fnc_split;
                            {
                                if (_x != "" && {!(_x in _pool)}) then { _pool pushBack _x; };
                                if (_x != "" && {_category != "clutterClasses"}) then { _additionalIED pushBackUnique _x; };
                            } forEach _addArr;
                        };
                        _pool
                    };

                    ADDON setVariable ["resolvedRoadIEDClasses",  ["roadIEDClasses",  DEFAULT_ROADIEDS]  call _fnResolveClasses, true];
                    ADDON setVariable ["resolvedUrbanIEDClasses", ["urbanIEDClasses", DEFAULT_URBANIEDS] call _fnResolveClasses, true];
                    ADDON setVariable ["resolvedClutterClasses",  ["clutterClasses",  DEFAULT_CLUTTER]  call _fnResolveClasses, true];
                    ADDON setVariable ["resolvedAdditionalIEDClasses", _additionalIED, true];

                    // Vertical placement offset (Z). When an integration is the active
                    // authority (specific choice, or Auto picked it), use its declared
                    // placementZ. Otherwise fall back to ALiVE's classic burial (-0.1).
                    // chargeOffsetZ travels alongside placementZ - it controls where the
                    // attached ALIVE_DemoCharge_Remote_Ammo sits relative to the IED.
                    private _activeForZ = !isNil "_candidateIntegration" &&
                                          {_autoModeFollowsIntegration || _iChoice == "_force_alive"} &&
                                          {_iChoice != "_force_alive"};
                    private _resolvedPlacementZ = if (_activeForZ) then {
                        _candidateIntegration get "placementZ"
                    } else {
                        -0.1
                    };
                    private _resolvedChargeOffsetZ = if (_activeForZ) then {
                        _candidateIntegration get "chargeOffsetZ"
                    } else {
                        0
                    };
                    private _resolvedStompRadius = if (_activeForZ) then {
                        _candidateIntegration get "stompRadius"
                    } else {
                        0
                    };
                    ADDON setVariable ["resolvedPlacementZ", _resolvedPlacementZ, true];
                    ADDON setVariable ["resolvedChargeOffsetZ", _resolvedChargeOffsetZ, true];
                    ADDON setVariable ["resolvedStompRadius", _resolvedStompRadius, true];

                    if (ADDON getVariable ["debug", false]) then {
                        ["ALIVE-%1 MIL_IED Phase 3c: candidate=%2, road=%3 (autoDetect=%4) urban=%5 (autoDetect=%6) clutter=%7 (autoDetect=%8)",
                            time,
                            if (isNil "_candidateIntegration") then { "(none)" } else { _candidateIntegration get "displayName" },
                            count (ADDON getVariable "resolvedRoadIEDClasses"),  ADDON getVariable ["roadIEDClasses_autoDetect", 0],
                            count (ADDON getVariable "resolvedUrbanIEDClasses"), ADDON getVariable ["urbanIEDClasses_autoDetect", 0],
                            count (ADDON getVariable "resolvedClutterClasses"),  ADDON getVariable ["clutterClasses_autoDetect", 0]] call ALiVE_fnc_dump;
                    };

                    if (count _integrations == 0) then {
                        ["ALIVE-%1 MIL_IED: no 3rd-party IED integrations detected; resolved mode=%2 (choice='%3')",
                            time, _resolved, _iChoice] call ALiVE_fnc_dump;
                    } else {
                        private _summary = _integrations apply {
                            format ["%1 (mode=%2)", _x get "displayName", _x get "mode"]
                        };
                        ["ALIVE-%1 MIL_IED: %2 integration(s) detected: %3 - resolved mode=%4 (choice='%5')",
                            time, count _integrations, _summary joinString ", ", _resolved, _iChoice] call ALiVE_fnc_dump;
                    };

                    _debug = [_logic, "debug"] call MAINCLASS;
                    {_x setMarkerAlpha 0} foreach (_logic getVariable ["taor", DEFAULT_TAOR]);
                    {_x setMarkerAlpha 0} foreach (_logic getVariable ["blacklist", DEFAULT_BLACKLIST]);

                    // Reset states with provided data;
                    if (_logic getvariable ["Persistence",false]) then {
                        if (isServer && {[QMOD(SYS_DATA)] call ALiVE_fnc_isModuleAvailable}) then {
                            waituntil {!isnil QMOD(SYS_DATA) && {MOD(SYS_DATA) getvariable ["startupComplete",false]}};
                        };

                        _state = [_logic, "load"] call MAINCLASS;
                        if !(typeName _state == "BOOL") then {
                            GVAR(STORE) = _state;
                            GVAR(Loaded) = true;
                            [_logic, "restoreTriggers", [GVAR(STORE), "triggers"] call ALiVE_fnc_hashGet] call MAINCLASS;
                            // IEDs a Zeus placed (ALiVE Zeus modules, ZEUS_n) have no town trigger to bring them
                            // back, so they're rebuilt here from what was saved. Jman
                            private _iedTowns = [GVAR(STORE), "IEDs", [] call ALiVE_fnc_hashCreate] call ALiVE_fnc_hashGet;
                            if (_iedTowns isEqualType [] && {count _iedTowns > 2}) then {
                                {
                                    private _townIEDs = (_iedTowns select 2) param [_forEachIndex, []];
                                    if (_x isEqualType "" && {(_x find "ZEUS_") == 0} && {_townIEDs isEqualType []} && {count _townIEDs > 2} && {count (_townIEDs select 1) > 0}) then {
                                        private _first = [(_townIEDs select 2) select 0, "IEDpos", [0,0,0]] call ALiVE_fnc_hashGet;
                                        [_first, 20, _x] call ALIVE_fnc_createIED;
                                    };
                                } forEach +(_iedTowns select 1);
                            };
                            // DEBUG -------------------------------------------------------------------------------------
                            if(_debug) then { ["IED - IEDs have been loaded from Database"] call ALiVE_fnc_dump; };
                            // DEBUG -------------------------------------------------------------------------------------
                        } else {
                            ["ALiVE IED - No data loaded.. restoring defaults"] call ALiVE_fnc_dump;
                            [GVAR(STORE), "IEDs", [] call ALiVE_fnc_hashCreate] call ALiVE_fnc_hashSet;
                            [GVAR(STORE), "triggers", [] call ALiVE_fnc_hashCreate] call ALiVE_fnc_hashSet;
                        };

                    } else {
                        [GVAR(STORE), "IEDs", [] call ALiVE_fnc_hashCreate] call ALiVE_fnc_hashSet;
                        [GVAR(STORE), "triggers", [] call ALiVE_fnc_hashCreate] call ALiVE_fnc_hashSet;
                    };

                    // the whole store, every trigger and IED, line by line: over a thousand lines in seconds on a
                    // large map at every start (RSS7 Takistan, 21 Nov), so only with Debug on
                    if (_debug) then { GVAR(STORE) call ALIVE_fnc_inspectHash };

                    //Push to clients
                    PublicVariable QGVAR(STORE);

                    [_logic,"start"] call MAINCLASS;

                } else {
                    [_logic, "taor", _logic getVariable ["taor", DEFAULT_TAOR]] call MAINCLASS;
                    [_logic, "blacklist", _logic getVariable ["blacklist", DEFAULT_BLACKLIST]] call MAINCLASS;
                    {_x setMarkerAlpha 0} foreach (_logic getVariable ["taor", DEFAULT_TAOR]);
                    {_x setMarkerAlpha 0} foreach (_logic getVariable ["blacklist", DEFAULT_BLACKLIST]);
                };

              TRACE_2("After module init",ADDON,ADDON getVariable "init");

                // and wait for game logic to initialise
                // TODO merge into lazy evaluation
                waitUntil {!isNil QUOTE(ADDON)};
                waitUntil {ADDON getVariable ["init", false]};

                /*
                VIEW - purely visual
                - initialise menu
                - frequent check to modify menu and display status (ALIVE_fnc_IEDmenuDef)
                */

                /*
                CONTROLLER  - coordination
                - frequent check if player is server admin (ALIVE_fnc_IEDmenuDef)
                */
                _result = ADDON;
        };
        case "filterLocations": {
            // IED/Bomber Locations. Enemy-Occupied (1) keeps the towns where the enemy's AI Commanders have forces at
            // their objectives, their own or contested: the commanders synced to this module or, with none synced,
            // every commander hostile to a side the players can take. While those have forces at no objective yet
            // (an insurgency recruits its forces later) every town is kept, as Random. Unoccupied (2) keeps the towns
            // where no commander sees forces of either side and no soldiers stand within the town's size (300 m at
            // least). Read once, from each commander's own record and the profiles, when every commander has
            // started. With no commander in the mission, every town is kept, as Random.
            _args params ["_locations", "_locsMode", ["_commanders", []]];
            private _all = allMissionObjects "ALiVE_mil_OPCOM";
            if (_all isEqualTo []) exitWith {
                ["ALiVE MIL IED - IED/Bomber Locations needs an AI Commander in the mission; placing as Random"] call ALiVE_fnc_dump;
                _result = _locations;
            };
            private _t0 = diag_tickTime;
            waitUntil {
                sleep 5;
                ((_all findIf { !isNull _x && {!(_x getVariable ["startupComplete", false])} }) == -1) || {(diag_tickTime - _t0) > 900}
            };
            private _late = { !isNull _x && {!(_x getVariable ["startupComplete", false])} } count _all;
            if (_late > 0) then {
                ["ALiVE MIL IED - IED/Bomber Locations: %1 AI Commander(s) still starting after 15 minutes; going by the others", _late] call ALiVE_fnc_dump;
            };
            private _whose = "the AI Commander(s) synced to this module";
            if (_locsMode == 1 && {_commanders isEqualTo []}) then {
                // Nothing synced: the enemy is every commander hostile to a side the players can take
                private _players = [west, east, independent] select { (playableSlotsNumber _x) > 0 };
                { _players pushBackUnique (side group _x) } forEach allPlayers;
                _players = _players select { _x in [west, east, independent] };
                if (_players isEqualTo []) then {
                    _commanders = _all;
                    _whose = "every AI Commander (no player side found)";
                } else {
                    _commanders = _all select {
                        private _h = _x getVariable ["handler", []];
                        private _s = if ([_h] call ALIVE_fnc_isHash) then { [[_h, "side", ""] call ALiVE_fnc_hashGet] call ALIVE_fnc_sideTextToObject } else { civilian };
                        (_s in [west, east, independent]) && {(_players findIf { (_s getFriend _x) < 0.6 }) > -1}
                    };
                    _whose = format ["the AI Commanders hostile to %1", _players];
                };
            };
            // [centre, size] of every objective where those commanders have forces, their own or contested; for
            // Unoccupied, also where only their enemy has. A commander counts the forces within 500 m of an objective,
            // so a bigger objective is matched at 500 m.
            private _columns = [[0, 2], [0, 1, 2]] select (_locsMode == 2);
            private _held = [];
            {
                private _h = _x getVariable ["handler", []];
                if ([_h] call ALIVE_fnc_isHash) then {
                    private _occ = [_h, "clusteroccupation", []] call ALiVE_fnc_hashGet;
                    private _ids = [];
                    { _ids append ((_occ param [_x, []]) apply { _x param [0, ""] }) } forEach _columns;
                    {
                        if (([_x, "objectiveID", ""] call ALiVE_fnc_hashGet) in _ids) then {
                            _held pushBack [[_x, "center", [0,0,0]] call ALiVE_fnc_hashGet, ([_x, "size", 0] call ALiVE_fnc_hashGet) min 500];
                        };
                    } forEach ([_h, "objectives", []] call ALiVE_fnc_hashGet);
                };
            } forEach ([_all, _commanders] select (_locsMode == 1));
            if (_locsMode == 1 && {_held isEqualTo []}) exitWith {
                ([["ALiVE MIL IED - IED/Bomber Locations Enemy-Occupied: %1 have forces at no objective yet; placing as Random", _whose],
                    ["ALiVE MIL IED - IED/Bomber Locations Enemy-Occupied: no AI Commander is hostile to the players; placing as Random"]]
                    select (_commanders isEqualTo [])) call ALiVE_fnc_dump;
                _result = _locations;
            };
            // For Unoccupied, soldiers of any side standing in or near a town count too, though no commander has an
            // objective there: a patrol or a group placed away from the objectives. Players don't: a town they're in
            // is set up once they've left it, as it always was.
            private _forcesNear = {
                params ["_pos", "_radius"];
                if (isNil "ALiVE_profileSystem") exitWith { false };
                ([_pos, _radius, [["EAST", "WEST", "GUER"], "entity", "none", { !([_x, "isPlayer", false] call ALiVE_fnc_hashGet) }]]
                    call ALIVE_fnc_getNearProfiles) isNotEqualTo []
            };
            _result = _locations select {
                private _pos = _x select 0;
                private _size = _x select 1;
                private _isHeld = (_held findIf { (_pos distance2D (_x select 0)) <= ((_size max (_x select 1)) max 300) }) > -1;
                if (_locsMode == 2 && {!_isHeld}) then { _isHeld = [_pos, _size max 300] call _forcesNear };
                [!_isHeld, _isHeld] select (_locsMode == 1)
            };
            ["ALiVE MIL IED - IED/Bomber Locations %1: %2 of %3 towns kept, going by %4 (%5 objectives with forces)",
                ["", "Enemy-Occupied", "Unoccupied"] select _locsMode, count _result, count _locations,
                ["every AI Commander and the soldiers near each town", _whose] select (_locsMode == 1), count _held] call ALiVE_fnc_dump;
        };
        case "start": {
            if (isServer) then {

                private ["_debug","_locations","_placement","_worldName","_file","_clusters","_cluster","_taor","_taorClusters","_blacklist",
                "_sizeFilter","_priorityFilter","_blacklistClusters","_center","_faction","_error"];

                _debug = [_logic, "debug"] call MAINCLASS;

                if(_debug) then {
                    ["----------------------------------------------------------------------------------------"] call ALIVE_fnc_dump;
                    ["IED - Startup"] call ALiVE_fnc_dump;
                    [true] call ALIVE_fnc_timer;
                };

                _taor = [_logic, "taor"] call MAINCLASS;
                _blacklist = [_logic, "blacklist"] call MAINCLASS;
                _side = _logic getvariable ["VB_IED_Side", DEFAULT_VB_IED_SIDE];

                // A save taken while IED/Bomber Locations was still waiting on the AI Commanders holds no IEDs at all:
                // place them afresh rather than restore nothing
                if (GVAR(Loaded) && {([_logic, "Locs_IED"] call MAINCLASS) in [1, 2]}
                    && {((([GVAR(STORE), "triggers", [] call ALiVE_fnc_hashCreate] call ALiVE_fnc_hashGet) select 1) - ["_id", "_rev"]) isEqualTo []}) then {
                    GVAR(Loaded) = false;
                };

                if !(GVAR(Loaded)) then {
                    // Initialise Locations
                    //
                    // Discover population centres via building-presence clustering
                    // rather than engine `nearestLocations`. The legacy path filtered
                    // on `NameCityCapital`/`NameCity`/`NameVillage`/`Strategic`, which
                    // missed any town the terrain author didn't tag with those
                    // standard classes (e.g. Niakala registers ~3 villages despite
                    // ~25 visible town names — community report 2026-05-13).
                    //
                    // Clustering uses civilian settlement building types — the same
                    // primitive mil_placement and civ_placement use for their own
                    // area discovery, so behaviour stays consistent with what users
                    // see for those modules.
                    //
                    // Each entry in `_locations` is a tuple [pos, size, label]
                    // rather than an engine LOCATION handle. The downstream
                    // setupTriggers loop and persistence path consume the tuple
                    // shape directly. Best-effort label resolves from a nearby
                    // engine Name* entry if one exists within 200m, else falls
                    // back to a grid-coord synthetic name.
                    //
                    // Working the settlements out is no longer done here. It
                    // moved into its own function so the answer can come from
                    // whichever source is cheapest, and so the terrain's own
                    // pre-built clusters get used when they exist. See that
                    // function for the order the sources are tried in and why.
                    private _mapInfo = [] call ALIVE_fnc_getMapInfo;
                    _center = _mapInfo select 0;
                    private _radius = _mapInfo select 2;

                    // Where the towns come from now lives in its own function,
                    // which tries the cheapest source first. This module used to
                    // work the settlements out from scratch every time a mission
                    // started, which on a dense terrain was eighty five seconds
                    // of a two minute wait, and it was the only module doing so:
                    // the same answer already ships with the terrain and every
                    // other module just reads it.
                    _locations = [_center, _radius, _debug] call ALIVE_fnc_IEDLocationSource;

                    // TAOR / blacklist filtering. The legacy `validateLocations`
                    // helper is built for engine LOCATION / OBJECT inputs; the
                    // tuple shape is simpler to filter inline via `inArea` on the
                    // tuple's position element.
                    if (count _blacklist > 0) then {
                        _locations = _locations select {
                            private _pos = _x select 0;
                            ({ [_pos, _x] call ALiVE_fnc_inArea } count _blacklist) == 0
                        };
                    };
                    if (count _taor > 0) then {
                        _locations = _locations select {
                            private _pos = _x select 0;
                            ({ [_pos, _x] call ALiVE_fnc_inArea } count _taor) > 0
                        };
                    };

                    // IED/Bomber Locations: Random places as below, at once. Enemy-Occupied and Unoccupied need
                    // the AI Commanders to have started, so those place from a thread of their own (starting
                    // threat when a commander is synced, regular otherwise) and this start isn't held for them.
                    private _locsMode = [_logic, "Locs_IED"] call MAINCLASS;
                    if (_locsMode isEqualType 0 && {_locsMode in [1, 2]} && {_locations isNotEqualTo []}) then {
                        private _syncedOpcom = (synchronizedObjects _logic) select { !isNull _x && {(typeOf _x) == "ALiVE_mil_OPCOM"} };
                        [_logic, +_locations, ["regular", "starting"] select (_syncedOpcom isNotEqualTo []), _locsMode, _syncedOpcom, _side] spawn {
                            // setupTriggers reads _side from here when there is no Civilian Placement to take a faction from
                            params ["_logic", "_locations", "_mode", "_locsMode", "_commanders", "_side"];
                            _locations = [_logic, "filterLocations", [_locations, _locsMode, _commanders]] call MAINCLASS;
                            [_logic, "setupTriggers", [_locations, _mode]] call MAINCLASS;
                            if ([_logic, "debug"] call MAINCLASS) then {
                                // The start's own debug pass ran before anything was placed here
                                [_logic, "deleteMarkers"] call MAINCLASS;
                                [_logic, "createMarkers"] call MAINCLASS;
                                ["ALIVE IED - Count IED Triggers %1", count ([GVAR(STORE), "triggers", [] call ALiVE_fnc_hashCreate] call ALiVE_fnc_hashGet select 1)] call ALIVE_fnc_dump;
                            };
                        };
                        _locations = [];
                    };

                    private _hasOpcom = false;
                    {
                        if (typeOf _x == "ALiVE_mil_OPCOM") then {
                            _hasOpcom = true;
                            [_logic, "setupTriggers", [_locations, "starting"]] call MAINCLASS;
                            _locations = [];
                        };
                    } forEach (synchronizedObjects _logic);
                    // Starting IED Threat only works with an AI Commander synced. Synced to anything else, or to
                    // nothing, it is ignored and the normal IED Threat is used, so say so in the RPT, debug or not
                    if (!_hasOpcom && {([_logic, "IED_Starting_Threat"] call MAINCLASS) != 0}) then {
                        ["ALiVE MIL IED - Starting IED Threat is set but no AI Commander is synced to this module, so it is ignored and the normal IED Threat is used. Synced to: %1",
                            (synchronizedObjects _logic) apply { typeOf _x }] call ALiVE_fnc_dump;
                    };
                } else {
                    // with or without an AI Commander synced: both place bombers and car bombs now
                    if (true) then {
                        // Setup SBIEDs & VBIEDs as they're not yet persisted. Once these are persisted this code can be removed along with the locations hash
                        _locations = [];
                        _locs = {
                            if (_key == "_id" || _key == "_rev") exitWith {};
                            // New-format save: read tuple directly from LocationPos
                            // + LocationLabel keys. Old-format save (pre-cluster-
                            // restructure): legacy LocationObj key held just the
                            // position array; synthesise size/label so the loaded
                            // tuple shape matches the new pipeline.
                            private _locPos = [_value, "LocationPos", []] call ALiVE_fnc_hashGet;
                            private _locLabel = [_value, "LocationLabel", ""] call ALiVE_fnc_hashGet;
                            if (count _locPos == 0) then {
                                // Back-compat: fall back to legacy LocationObj
                                private _legacyPos = [_value, "LocationObj", []] call ALiVE_fnc_hashGet;
                                if (count _legacyPos >= 2) then {
                                    _locPos = (+_legacyPos);
                                    if (count _locPos == 2) then { _locPos pushBack 0 };
                                    _locPos pushBack 250;  // default size
                                    _locLabel = format ["Area_%1", mapGridPosition _legacyPos];
                                };
                            };
                            if (count _locPos >= 4) then {
                                private _pos = [_locPos select 0, _locPos select 1, _locPos select 2];
                                private _size = _locPos select 3;
                                // The location's own dice roll, kept since the save format added
                                // it; an older save has none and gets 0, as it always did.
                                private _locFate = [_value, "LocationFate", 0] call ALiVE_fnc_hashGet;
                                // A save from before each threat had its own roll has one roll for all three
                                _locations pushBack [_pos, _size, _locLabel, _locFate,
                                    [_value, "LocationFateBomber", _locFate] call ALiVE_fnc_hashGet,
                                    [_value, "LocationFateVB", _locFate] call ALiVE_fnc_hashGet];
                            };
                        };

                        [[GVAR(STORE), "locations", [] call ALiVE_fnc_hashCreate] call ALiVE_fnc_hashGet, _locs] call CBA_fnc_hashEachPair;
                        ["ALiVE MIL IED - Setting up new SBIED & VBIED Locations"] call ALiVE_fnc_dump;
                        // A save with no towns in it but bombers or car bombs wanted: one made before they were placed
                        // with an AI Commander synced (631f6c90) saved none. Its towns are found again as at a first
                        // start and get their bombers and car bombs, and are saved with the rest; its IEDs are left as
                        // the save had them. Random locations only, as the other two need the commanders to have started.
                        if (_locations isEqualTo []
                            && {((_logic getVariable ["Bomber_Threat", 0]) > 0) || {(_logic getVariable ["VB_IED_Threat", 0]) > 0}}
                            && {([_logic, "Locs_IED"] call MAINCLASS) isEqualTo 0}) then {
                            private _mapInfo = [] call ALIVE_fnc_getMapInfo;
                            private _fresh = [_mapInfo select 0, _mapInfo select 2, _debug] call ALIVE_fnc_IEDLocationSource;
                            if (count _blacklist > 0) then {
                                _fresh = _fresh select { private _pos = _x select 0; ({ [_pos, _x] call ALiVE_fnc_inArea } count _blacklist) == 0 };
                            };
                            if (count _taor > 0) then {
                                _fresh = _fresh select { private _pos = _x select 0; ({ [_pos, _x] call ALiVE_fnc_inArea } count _taor) > 0 };
                            };
                            ["ALiVE MIL IED - the save has no bomber or car bomb towns: placing them on %1 town(s) as at a first start", count _fresh] call ALiVE_fnc_dump;
                            // as a first start does, so each town rolls its own chances and is saved
                            GVAR(Loaded) = false;
                            [_logic, "setupTriggers", [_fresh, "regular", true]] call MAINCLASS;
                            GVAR(Loaded) = true;
                        } else {
                            [_logic, "setupTriggers", [_locations, "regular", true]] call MAINCLASS;
                        };
                    };
                    // Data has already been loaded & triggers restored, ensure we don't loop a second time
                    _locations = [];
                };

                [_logic, "setupTriggers", [_locations, "regular"]] call MAINCLASS;

                // DEBUG -------------------------------------------------------------------------------------
                if ([_logic, "debug"] call MAINCLASS) then {
                    // Draw the markers here, once, now that every trigger has been stored.
                    //
                    // They used to appear by accident: rebuilding them was a side effect of READING the
                    // debug setting, and the setting is read once per trigger while they are being
                    // saved, so the set was torn down and redrawn once per IED until placement ended.
                    // That is what made them flicker, and it cost the module almost its entire startup.
                    // Now that a read leaves them alone, nothing else would ever draw them: the only
                    // other call that does runs at module init, before a single trigger exists, so it
                    // has nothing to draw.
                    [_logic, "createMarkers"] call MAINCLASS;

                    ["ALIVE IED - Startup completed"] call ALIVE_fnc_dump;
                    ["ALIVE IED - Count IED Triggers %1", count ([GVAR(STORE), "triggers", [] call ALiVE_fnc_hashCreate] call ALiVE_fnc_hashGet select 1)] call ALIVE_fnc_dump;
                    [] call ALIVE_fnc_timer;
                };
                // DEBUG -------------------------------------------------------------------------------------

                // set module as started
                _logic setVariable ["startupComplete", true];

                // insurgents who have spotted players send a bomber or an FPV drone at them
                if (([_logic, "Bomber_Dispatch"] call MAINCLASS && {(_logic getVariable ["Bomber_Threat", 0]) > 0}) || {(_logic getVariable ["Drone_Threat", 0]) > 0} || {(ADDON getVariable ["Drone_Roam", 0]) > 0}) then {
                    [_logic, "bomberDispatch"] spawn MAINCLASS;
                };
            };
        };
        case "setupTriggers": {
            private ["_iedThreat", "_startupIED", "_triggerType", "_locations", "_noIED", "_debug"];
            
            // Fetch debug state at start of this case so it is defined even if called standalone
            _debug = [_logic, "debug"] call MAINCLASS;
            
            _locations = _args select 0;
            _triggerType = _args select 1;
            if (count _args > 2) then {
                _noIED = _args select 2;
            } else {
                _noIED = false;
            };

            // Build trigger presence condition based on AI_Triggerable setting.
            // Player-only (default): fires only when at least one player is on foot/vehicle nearby.
            // AI-triggerable: fires when ANY physically spawned alive unit is nearby.
            // Note: ALiVE profiled (virtual) units have no physical presence and cannot
            // enter trigger areas. This setting only affects real spawned units.
            private _aiTriggerable = [_logic, "aiTriggerable"] call MAINCLASS;

            // _trgCondPresence is the inner count check embedded in trigger condition strings.
            // For vehicles: crew members are in thislist; vehicle _x gets the hull;
            // getposATL (vehicle _x) gives hull Z above terrain — checked against 25m.
            private _trgCondPresence =
                if (_aiTriggerable) then {
                    // Players, and AI on a player's side or one friendly to it, at low altitude.
                    // The server alone looks: the trigger runs on every machine, and the helper
                    // it asks is the server's.
                    "(isServer && {thislist findIf {alive _x && {((getposATL (vehicle _x)) select 2 < 25)} && {_x call ALiVE_fnc_iedAICounts}} > -1})"
                } else {
                    // Players only: accept either the person object OR their
                    // current vehicle in thisList. When a player boards a
                    // vehicle, the engine stops listing them as a separate
                    // crew entity in the EmptyDetector's thisList - only
                    // the vehicle remains. Checking the person object alone
                    // flips the condition false on boarding, fires the
                    // deactivation handler, and removes the IEDs. Reported
                    // by HepatitisC.TnB on Discord 2026-05-26: "IEDs
                    // disappear when I get in and out of a vehicle". RPT
                    // confirmed the 11s gap between vehicle entry and the
                    // trigger's removeIED dispatch.
                    // NOTE: no curator/Zeus filter here. There is no reliable
                    // server-side way to tell a Game Master flying the Zeus
                    // camera apart from one playing on the ground -
                    // getAssignedCuratorLogic is non-null for ANY Zeus-assigned
                    // player (body or camera), and curatorCamera is client-local
                    // so it reads null on the server. Filtering on it here
                    // suppressed IED spawning for every GM-hosted mission
                    // (Jman 2026-05-30). The bomber-chases-the-camera fix lives
                    // where it belongs - the victim selection in fnc_createBomber
                    // - so a curator hovering over an area can at worst arm a
                    // trigger with no real target nearby, which is harmless.
                    "({((_x in thisList) || ((vehicle _x) in thisList)) && ((getposATL (vehicle _x)) select 2 < 25)} count ([] call BIS_fnc_listPlayers) > 0)"
                };


            switch (_triggerType) do {
                case "starting": {
                    _startupIED = true;
                    _iedThreat = _logic getvariable ["IED_Starting_Threat", DEFAULT_STARTING_IED_THREAT];
                };
                case "regular": {
                    _startupIED = false;
                    _iedThreat = _logic getvariable ["IED_Threat", DEFAULT_IED_THREAT];
                };
            };

            // Set up Bombers and IED triggers at each location (except any player starting location,
            // which is set up once nobody is in it: see the end of this case)
            private _skipped = [];
            //
            // Each `_x` is a [pos, size, label] tuple produced by the cluster
            // discovery in case "start" (or rebuilt from persistence in the
            // GVAR(Loaded) branch). Legacy engine LOCATION handles are no
            // longer used here — see the rationale comment in case "start".
            {
                private ["_fate","_fateBomber","_fateVB","_pos","_size","_label","_trg"];

                _pos   = _x select 0;
                _size  = _x select 1;
                _label = _x select 2;

                if (_debug) then {
                    ["town is %1 at %2. %3m in size", _label, _pos, _size] call ALiVE_fnc_dump;
                };

                // Place triggers if not within distance of players
                if ({(getpos _x distance _pos) < _size} count ([] call BIS_fnc_listPlayers) == 0 || GVAR(Loaded)) then {
                    private ["_sidelist","_sideNum","_factions","_factionClasses"];

                    // If ALiVE Ambient civilians are available get the faction from there
                    if (["ALiVE_amb_civ_placement"] call ALiVE_fnc_isModuleAvailable) then {

                        waituntil {!isnil QMOD(amb_civ_placement)};

                        // its civilian factions, a list since several can be ticked
                        _factions = [ALiVE_amb_civ_placement, "faction"] call ALiVE_fnc_AMBCP;
                    } else {
                        // Else get faction from side
                        _factions = [];
                        _sidelist = ["EAST","WEST","IND","CIV"];
                        _blacklist = ["Virtual_F","Interactive_F"];
                        _sideNum = _sidelist find _side;
                        _factionClasses = (configfile >> "CfgFactionClasses");
                        for "_i" from 1 to (count _factionClasses - 1) do {
                            private "_element";
                            _element = _factionClasses select _i;
                            if (isclass _element) then {
                                if (getnumber(_element >> "side") == _sideNum && (_blacklist find (configName _element)) == -1) then {
                                    _factions pushback configName _element;
                                };
                            };
                        };
                    };

                    _faction = (selectRandom _factions);
                    ADDON setVariable ["bomberFaction", _faction];

                    //Roll the dice - use 0-100 range so threat values are true percentages.
                    // On a reload the location's saved roll is used again, so it gets back the
                    // bomber and VB-IED it had. Forcing 0 here gave every saved location both.
                    // Each threat has its own roll, so a town with a bomber is no likelier than any other to
                    // have an IED or a car bomb as well. A save from before has one roll, used for all three.
                    if (GVAR(Loaded)) then {
                        private _toNumber = { if (_this isEqualType "") then { parseNumber _this } else { [0, _this] select (_this isEqualType 0) } };
                        _fate = (_x param [3, 0]) call _toNumber;
                        _fateBomber = (_x param [4, _fate]) call _toNumber;
                        _fateVB = (_x param [5, _fate]) call _toNumber;
                    } else {
                        _fate = random 100;
                        _fateBomber = random 100;
                        _fateVB = random 100;
                    };

                    // Per-location persistence record shared by Bombers / VBIEDs /
                    // IEDs. Replaces legacy `LocationObj` (engine LOCATION via
                    // convertLocations getPos) with a [x,y,z,size] numeric array
                    // (convertString-safe) plus a separate label string key.
                    private _storeLocationFn = {
                        if (GVAR(Loaded)) exitWith {};
                        private ["_locs", "_data", "_locPos"];
                        _locs = [GVAR(STORE), "locations", [] call ALiVE_fnc_hashCreate] call ALiVE_fnc_hashGet;
                        _data = [] call ALiVE_fnc_hashCreate;
                        // a town found from a 2D position has no height, and "_pos select 2" on it
                        // saved a gap that broke every later load (DrDetroit on Discord, 6 Nov)
                        _locPos = [_pos select 0, _pos select 1, _pos param [2, 0], _size];
                        [_data, "LocationPos",   _locPos] call ALiVE_fnc_hashSet;
                        [_data, "LocationLabel", _label]  call ALiVE_fnc_hashSet;
                        [_data, "LocationFate",  _fate]   call ALiVE_fnc_hashSet;
                        [_data, "LocationFateBomber", _fateBomber] call ALiVE_fnc_hashSet;
                        [_data, "LocationFateVB", _fateVB] call ALiVE_fnc_hashSet;
                        [_locs, _label, _data] call ALiVE_fnc_hashSet;
                        [GVAR(STORE), "locations", _locs] call ALiVE_fnc_hashSet;
                    };

                    // Bombers. Placed with an AI Commander synced too: the starting threat only changes how many
                    // IEDs a town gets, and skipping bombers there left Bomber Threat doing nothing in an insurgency.
                    if (_fateBomber < _logic getvariable ["Bomber_Threat", DEFAULT_BOMBER_THREAT]) then {

                        // Place Suicide Bomber trigger

                        _trg = createTrigger["EmptyDetector", _pos];

                        _trg setTriggerArea[(_size+250),(_size+250),0,false];

                        _trg setTriggerActivation["ANY","PRESENT",false];
                        // only someone the bomber would go after sets it off, so an insurgent player walking through
                        // doesn't use up the town's bomber
                        _trg setTriggerStatements[format["this && {%1} && {thislist findIf {!(_x call ALiVE_fnc_iedBomberSpares)} > -1}", _trgCondPresence], format ["null = [[getpos thisTrigger,%1,'%2'],thisList,false,""%3""] call ALIVE_fnc_createBomber", _size, _faction, _label], ""];

                        if (_debug) then {
                            ["ALIVE-%1 Suicide Bomber Trigger: created at %2 (%3)", time, _label, mapgridposition _pos] call ALiVE_fnc_dump;
                        };

                        call _storeLocationFn;
                    };

                    // VBIEDs
                    if (_fateVB < _logic getvariable ["VB_IED_Threat", DEFAULT_VB_IED_THREAT]) then {

                        // Place VBIED
                        _trg = createTrigger["EmptyDetector", _pos];

                        _trg setTriggerArea[(_size+250),(_size+250),0,false];

                        _trg setTriggerActivation["ANY","PRESENT",false];
                        _trg setTriggerStatements[format["this && {%1}", _trgCondPresence], format ["null = [getpos thisTrigger,%1,""%2""] call ALIVE_fnc_placeVBIED",_size, _label], ""];

                        if (_debug) then {
                            ["ALIVE-%1 VBIED Trigger: created at %2 (%3)", time, _label, mapgridposition _pos] call ALiVE_fnc_dump;
                        };

                        call _storeLocationFn;
                    };

                    // IEDS
                    if (_fate < _iedThreat && !(_noIED)) then {
                        // Place IED trigger
                        _trg = createTrigger["EmptyDetector", _pos];

                        _trg setTriggerArea[(_size+250), (_size+250),0,false];

                        if (_startupIED) then {
                            // IMPROVED: Reduced spawn formula - divisor changed from 50 to 150 for 67% reduction
                            // This makes LOW spawn significantly fewer IEDs
                            _num = round ((_size / 150) * ( _iedThreat / 100));
                            // Ensure minimum of 1 IED if threat > 0
                            if (_num < 1 && _iedThreat > 0) then {_num = 1;};
                            _trg setTriggerActivation["ANY","PRESENT",true]; // true = repeated
                            _trg setTriggerStatements[format["this && {%1}", _trgCondPresence], format ["null = [getpos thisTrigger,%1,""%2"",%3] call ALIVE_fnc_createIED",_size, _label, _num], format ["null = [getpos thisTrigger,""%1""] call ALIVE_fnc_removeIED",_label]];
                            [_logic, "storeTrigger", [_size,_label,_pos, false,"IED",_num]] call MAINCLASS;
                        } else {
                            _trg setTriggerActivation["ANY","PRESENT",true]; // true = repeated
                            _trg setTriggerStatements[format["this && {%1}", _trgCondPresence], format ["null = [getpos thisTrigger,%1,""%2""] call ALIVE_fnc_createIED",_size, _label], format ["null = [getpos thisTrigger,""%1""] call ALIVE_fnc_removeIED", _label]];
                            [_logic, "storeTrigger", [_size,_label,_pos, false, "IED"]] call MAINCLASS;
                        };

                        if (_debug) then {
                            ["ALIVE-%1 IED Trigger: created at %2 (%3)", time, _label, mapgridposition _pos] call ALiVE_fnc_dump;
                        };
                    };

                } else {
                    _skipped pushBack _x;
                };
            } foreach _locations;

            // A settlement with a player in it at the start is passed over, so nothing is planted
            // under their feet, but it never got its triggers afterwards. From ten minutes in it's
            // looked at again each minute and set up once nobody is in it.
            // The side goes with it: the set-up reads the car bomb side from the start-up that
            // called it, which a thread of its own doesn't have.
            if (count _skipped > 0) then {
                [_logic, _skipped, _triggerType, _noIED, _logic getVariable ["VB_IED_Side", DEFAULT_VB_IED_SIDE]] spawn {
                    params ["_logic", "_skipped", "_triggerType", "_noIED", "_side"];
                    sleep 600;
                    while {count _skipped > 0} do {
                        private _clear = _skipped select {
                            private _loc = _x;
                            ({(getpos _x distance (_loc select 0)) < (_loc select 1)} count ([] call BIS_fnc_listPlayers)) == 0
                        };
                        if (count _clear > 0) then {
                            _skipped = _skipped - _clear;
                            [_logic, "setupTriggers", [_clear, _triggerType, _noIED]] call MAINCLASS;
                        };
                        sleep 60;
                    };
                };
            };
        };
        // Return TAOR marker
        case "removeIED": {
                if(typeName _args == "OBJECT") then {
                    private ["_IED","_ID","_town","_hash"];
                    _IED = _args;
                    // disarmed, shot or going off: the clutter lying on it goes first, so it can't soak up the blast (#1286)
                    deleteVehicle (_IED getVariable ["ALiVE_IED_cover", objNull]);
                    _ID = _IED getvariable ["ID", nil];
                    if (isNil "_ID") exitWith {_result = false;};
                    _town = _IED getvariable "town";
                    _hash = [GVAR(STORE), "IEDs"] call ALiVE_fnc_hashGet;
                    _hash = [_hash, _town] call ALIVE_fnc_hashGet;
                    _result = [_hash, _ID] call ALiVE_fnc_hashRem;
                    if ([ADDON, "debug"] call MAINCLASS) then {
                            ["Removed IED %1 at %2", _IED, _town ] call ALIVE_fnc_dump;
                    };
                };
        };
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
        case "roadIEDClasses": {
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
                _result = _logic getVariable [_operation, DEFAULT_ROADIEDS];
        };
        case "urbanIEDClasses": {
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
                _result = _logic getVariable [_operation, DEFAULT_URBANIEDS];
        };
        case "clutterClasses": {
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
                _result = _logic getVariable [_operation, DEFAULT_CLUTTER];
        };
        case "debug": {
            // Asking whether debug is on must not rebuild the map.
            //
            // Everything below used to run on every call, including the calls that only want to
            // READ the flag. Those are written as [_logic, "debug"] call MAINCLASS and read like a
            // harmless getter, but each one deleted every marker this module had drawn and drew
            // them all again. storeTrigger asks once per IED area as it saves it, and removeIED
            // asks again on the way out, so the whole set was torn down and rebuilt once per IED
            // while they were being placed. That is the flickering circles, and the work grows
            // with the number already placed.
            // A read arrives as the objNull placeholder this function defaults _args to, so that,
            // and not isNil, is what tells a read from a set. isNil is never true here.
            private _wasSet = !(_args isEqualType objNull);

            if (typeName _args == "BOOL") then {
                _logic setVariable ["debug", _args, true];
            } else {
                _args = _logic getVariable ["debug", false];
            };
            // Eden Combo attributes can land on the logic as STRING "1"/"0" or
            // SCALAR 1/0 (not always BOOL). The pre-existing STRING branch only
            // recognised "true"/"false", so a user-selected "Yes" arrived here
            // as STRING "1" and was silently coerced to BOOL false -
            // createMarkers never ran at init and debug markers didn't appear
            // until the admin menu passed BOOL true explicitly.
            if (typeName _args == "STRING") then {
                    _args = (_args in ["1","true"]);
                    _logic setVariable ["debug", _args, true];
            };
            if (typeName _args == "SCALAR") then {
                    _args = _args > 0;
                    _logic setVariable ["debug", _args, true];
            };
            ASSERT_TRUE(typeName _args == "BOOL",str _args);

            // Only when a value was actually handed in. A read leaves the markers alone.
            if (_wasSet) then {
                [_logic,"deleteMarkers"] call MAINCLASS;

                if (_args) then {
                    // Mark each IED, Bomber, VB-IED?
                    [_logic,"createMarkers"] call MAINCLASS;
                };
            };
            _result = _args;
        };
        case "locations": {
            _result = [_logic,_operation,_args,[]] call ALIVE_fnc_OOsimpleOperation;
        };
        case "integrationChoice": {
            // Custom Eden attribute backed by a STRING token - "_auto",
            // "_force_alive", or a registry className. Coerce non-string
            // inputs (e.g. defaultValue can round-trip as something else)
            // back to a safe default.
            if (typeName _args == "STRING") then {
                _logic setVariable ["integrationChoice", _args];
            } else {
                _args = _logic getVariable ["integrationChoice", "_auto"];
                if (typeName _args != "STRING" || _args == "") then {
                    _args = "_auto";
                    _logic setVariable ["integrationChoice", _args];
                };
            };
            ASSERT_TRUE(typeName _args == "STRING", str _args);
            _result = _args;
        };
        case "Bomber_Dispatch": {
            // Yes or No from the editor, as text, a number or true/false; Yes when never set. A read passes no
            // value, which arrives as objNull
            if (isNil "_args" || {_args isEqualType objNull}) then { _args = _logic getVariable ["Bomber_Dispatch", true] };
            if (_args isEqualType 0) then { _args = _args > 0 };
            if (_args isEqualType "") then { _args = !((toLower _args) in ["0", "false"]) };
            if !(_args isEqualType true) then { _args = true };
            _result = _args;
        };
        case "bomberDispatch": {
            // An insurgent group that has spotted a player sends one suicide bomber at him: every 30 s, a
            // player on the ground with an insurgent group 150 to 800 m away that knows about him has an even
            // chance of drawing one, at most one at a time each and then not for Bomber Wait minutes (and nor do
            // the players within Bomber Wait Shared Within of him); with car bombs on (a
            // VB-IED threat above None) half come as a car bomb driven at him. Insurgents are
            // the sides of the asymmetric AI Commanders. The bomber comes from that group's position,
            // dressed as a civilian like the town bombers, and goes after the player the same way.
            // With FPV Drone Threat above None, a player who drew no bomber has that chance (in percent) of an FPV
            // drone instead, from a group 300 m to Drone Launch Range away (ALiVE_fnc_createFPVDrone): one at a time
            // each, Most Drones At Once in all, then none for Drone Wait minutes for him and the players around him,
            // and none from that group either. After either weapon the other waits 3 minutes. Both share one scan.
            // Drones come from the groups of every AI Commander's side (Drones Launched By, or only the insurgent
            // ones), and only at a player whose side that group's side is hostile to; bombers stay insurgent only.
            // With Roaming Drones above None, a player who drew neither has that chance of a roaming drone: launched
            // from an objective a hostile side holds, 400 m to 2 km from every player, which searches until it sees a
            // player (ALiVE_fnc_createFPVDrone). It shares Most Drones At Once, Drone Wait and the other drone rules.
            if (!isServer) exitWith {};
            private _debug = [_logic, "debug"] call MAINCLASS;
            private _warned = false;
            // when the "every player is a Zeus" debug line may be written again
            private _zeusSaid = -1;
            if (_debug && {(_logic getVariable ["Drone_Threat", 0]) > 0} && {(ADDON getVariable ["Drone_Range", 2000]) <= 300}) then {
                ["ALIVE-%1 FPV drone: Drone Launch Range is 300 m or less, so no drones are launched", time] call ALiVE_fnc_dump;
            };
            if (isNil "ALiVE_IED_drones") then { ALiVE_IED_drones = [] };
            while { !isNull _logic } do {
                sleep 30;
                private _droneAll = (ADDON getVariable ["Drone_Launchers", "ALL"]) == "ALL";
                // Drones Need A UAV Operator (#1188): a group launches only with a UAV operator in it; with debug on, each
                // group passed over for want of one is logged once
                private _opOnly = ADDON getVariable ["Drone_Operators", false];
                private _opOk = {
                    if (!_opOnly || {["operator", [_this]] call ALiVE_fnc_createFPVDrone}) exitWith { true };
                    if (_debug && {!(_this getVariable ["ALiVE_IED_noOpSaid", false])}) then {
                        _this setVariable ["ALiVE_IED_noOpSaid", true];
                        ["ALIVE-%1 FPV drone: a %2 group near %3 has no UAV operator, so it launches no drones (Drones Need A UAV Operator)", time, side _this, mapGridPosition leader _this] call ALiVE_fnc_dump;
                    };
                    false
                };
                // insurgents (asymmetric AI Commanders) send bombers; drones come from them, or from every AI Commander
                private _insSides = [];
                private _droneSides = [];
                {
                    private _sideText = [_x, "side", ""] call ALiVE_fnc_hashGet;
                    if (_sideText isEqualType "") then { _sideText = [_sideText] call ALIVE_fnc_sideTextToObject };
                    if (_sideText isEqualType west) then {
                        private _ins = ([_x, "controltype", ""] call ALiVE_fnc_hashGet) == "asymmetric";
                        if (_ins) then { _insSides pushBackUnique _sideText };
                        if (_ins || _droneAll) then { _droneSides pushBackUnique _sideText };
                    };
                } forEach (missionNamespace getVariable ["OPCOM_instances", []]);
                private _bombOn = ([_logic, "Bomber_Dispatch"] call MAINCLASS) && {(_logic getVariable ["Bomber_Threat", 0]) > 0};
                private _droneChance = _logic getVariable ["Drone_Threat", 0];
                private _range = ADDON getVariable ["Drone_Range", 2000];
                private _droneOn = _droneChance > 0 && {_range > 300};
                private _roamChance = ADDON getVariable ["Drone_Roam", 0];
                // the Light AI Fire Support mod has the drones (FPV Drones When LAFS Is Loaded: Off)
                if (ADDON getVariable ["Drone_LAFSOff", false]) then { _droneChance = 0; _roamChance = 0; _droneOn = false };
                private _roamOn = _roamChance > 0 && {_droneSides isNotEqualTo []};
                if (_debug && {_droneOn} && {!_warned} && {_droneSides isEqualTo []}) then {
                    _warned = true;
                    [["ALIVE-%1 FPV drone: no AI Commander, so no drones are launched", "ALIVE-%1 FPV drone: no AI Commander is set to Insurgency, so no drones are launched"] select !_droneAll, time] call ALiVE_fnc_dump;
                };
                _bombOn = _bombOn && {_insSides isNotEqualTo []};
                _droneOn = _droneOn && {_droneSides isNotEqualTo []};
                // Drones Also Hit Boats (Medium and Large only): a player in a boat is no longer passed over
                private _boatsOn = (ADDON getVariable ["Drone_Boats", false]) && {(ADDON getVariable ["Drone_Charge", "MEDIUM"]) != "SMALL"};
                if (_bombOn || _droneOn || _roamOn) then {
                    private _players = allPlayers - entities "HeadlessClient_F";
                    // players a drone may go after (Zeus only when testing alone): on foot or in a land vehicle (or a
                    // boat with Drones Also Hit Boats), on the ground
                    private _soloZeus = missionNamespace getVariable ["ALiVE_zeusSoloTest", false];
                    private _eligible = _players select {
                        alive _x && {_soloZeus || {isNull (getAssignedCuratorLogic _x)}}
                        && {!((vehicle _x) isKindOf "Air")} && {_boatsOn || {!((vehicle _x) isKindOf "Ship")}}
                        && {(["height", [vehicle _x]] call ALiVE_fnc_createFPVDrone) < 25}
                    };
                    private _allZeus = !_soloZeus && {_players isNotEqualTo []} && {(_players findIf { isNull (getAssignedCuratorLogic _x) }) < 0};
                    {
                        private _player = _x;
                        private _veh = vehicle _player;
                        private _curator = !isNull (getAssignedCuratorLogic _player);
                        // the AI Commander sides hostile to him: a group of one of these may launch a drone at him
                        private _pSide = side group _player;
                        private _hostile = _droneSides select { (_x getFriend _pSide) < 0.6 };
                        if (alive _player
                            && {(["height", [_veh]] call ALiVE_fnc_createFPVDrone) < 25}) then {
                            private _bomberFree = _bombOn && {!_curator}
                                && {!(_player call ALiVE_fnc_iedBomberSpares)}
                                && {time > (_player getVariable ["ALiVE_IED_dispatchNext", 0])}
                                && {!alive (_player getVariable ["ALiVE_IED_dispatchBomber", objNull])};
                            // a drone goes after a player on foot or in a land vehicle, never Zeus (unless testing alone)
                            private _droneOk = (!_curator || {missionNamespace getVariable ["ALiVE_zeusSoloTest", false]})
                                && {!(["held", [_player]] call ALiVE_fnc_createFPVDrone)}
                                && {!(_veh isKindOf "Air")} && {_boatsOn || {!(_veh isKindOf "Ship")}}
                                && {_hostile isNotEqualTo []}
                                && {time > (_player getVariable ["ALiVE_IED_droneNext", 0])}
                                && {isNull (_player getVariable ["ALiVE_IED_droneOn", objNull])}
                                && {(count ALiVE_IED_drones) < (ADDON getVariable ["Drone_Max", 2])};
                            private _droneFree = _droneOn && {_droneOk};
                            private _roamFree = _roamOn && {_droneOk};
                            if (_bomberFree || _droneFree || _roamFree) then {
                                // one scan for both: groups that have spotted him, 150 m out to the larger of 800 m
                                // (bomber) and Drone Launch Range, of the insurgent sides and the sides hostile to him
                                private _scanSides = [];
                                if (_bomberFree) then { _scanSides append _insSides };
                                if (_droneFree) then { _scanSides append _hostile };
                                private _seen = if (_scanSides isEqualTo []) then { [] } else {
                                    [_veh, 150, [800, 800 max _range] select _droneFree, _scanSides arrayIntersect _scanSides] call ALiVE_fnc_iedSpotters
                                };
                                private _launched = false;
                                if (_bomberFree) then {
                                    private _spotters = (_seen select { (_x select 1) < 800 && {(side (_x select 0)) in _insSides} }) apply { _x select 0 };
                                    if (_spotters isNotEqualTo [] && {random 1 < 0.5}) then {
                                        private _from = getPos leader (selectRandom _spotters);
                                        private _faction = ADDON getVariable ["bomberFaction", "CIV_F"];
                                        // with car bombs on, half of them come in a car driven at him; otherwise on foot,
                                        // after the spotted player himself, not a squadmate
                                        private _bomber = objNull;
                                        if ((_logic getVariable ["VB_IED_Threat", 0]) > 0 && {random 1 < 0.5}) then {
                                            _bomber = [_from, _player, _faction] call ALIVE_fnc_createDrivenVBIED;
                                        };
                                        if (isNull _bomber) then {
                                            _bomber = [[_from, 60, _faction], [_player], true] call ALIVE_fnc_createBomber;
                                        };
                                        // the wait starts only once one is on his way
                                        if (!isNil "_bomber" && {_bomber isEqualType objNull} && {alive _bomber}) then {
                                            _launched = true;
                                            _player setVariable ["ALiVE_IED_dispatchBomber", _bomber];
                                            // Bomber Wait, shared with the players around him (Bomber Wait Shared
                                            // Within), so a group draws one bomber rather than one each; no drone for 3 minutes
                                            // Bomber Wait Random Spread (#1285): each wait is picked afresh, up to that many
                                            // percent shorter or longer; 0 is the wait as it is set
                                            private _spread = ((ADDON getVariable ["Bomber_Dispatch_Spread", 50]) min 100) / 100;
                                            private _wait = 60 * (ADDON getVariable ["Bomber_Dispatch_Wait", 10]) * (1 - _spread + random (2 * _spread));
                                            private _until = time + _wait;
                                            private _share = ADDON getVariable ["Bomber_Dispatch_Share", 150];
                                            {
                                                if (_x == _player || {(_x distance _veh) < _share}) then {
                                                    _x setVariable ["ALiVE_IED_dispatchNext", _until max (_x getVariable ["ALiVE_IED_dispatchNext", 0])];
                                                    _x setVariable ["ALiVE_IED_droneNext", (time + 180) max (_x getVariable ["ALiVE_IED_droneNext", 0])];
                                                };
                                            } forEach _players;
                                            if (_debug) then {
                                                ["ALIVE-%1 Suicide Bomber: insurgents near %2 who spotted %3 sent a bomber, none after this one for %4 s", time, mapGridPosition _from, name _player, round _wait] call ALiVE_fnc_dump;
                                            };
                                        };
                                    };
                                };
                                if (!_launched && _droneFree) then {
                                    private _groups = (_seen select {
                                        (_x select 1) > 300 && {(_x select 1) < _range} && {(side (_x select 0)) in _hostile} && {time > ((_x select 0) getVariable ["ALiVE_IED_droneGroupNext", 0])}
                                    }) apply { _x select 0 };
                                    _groups = _groups select { _x call _opOk };
                                    if (_groups isEqualTo [] || {(random 100) >= _droneChance}) exitWith {};
                                    // never at a player under a roof
                                    if (["roofed", [_veh]] call ALiVE_fnc_createFPVDrone) exitWith {
                                        if (_debug) then { ["ALIVE-%1 FPV drone: %2 is under a roof, no drone launched", time, name _player] call ALiVE_fnc_dump };
                                    };
                                    private _grp = selectRandom _groups;
                                    // Drone Targets Players and AI: half the time the group sends it at hostile AI it knows
                                    // about instead, 300 m to Drone Launch Range from its leader: a man on foot, or (Medium and
                                    // Large) a vehicle with AI alive in it and no player; on the ground, not under a roof
                                    private _tgt = _player;
                                    if ((ADDON getVariable ["Drone_Targets", "PLAYERS"]) == "ALL" && {random 1 < 0.5}) then {
                                        private _lead = leader _grp;
                                        private _vehOk = (ADDON getVariable ["Drone_Charge", "MEDIUM"]) != "SMALL";
                                        // what it takes for an enemy can be its own side's: a captured vehicle stays one in its
                                        // eyes, so who is in it now decides (#1300)
                                        private _gSide = side _grp;
                                        private _ai = (_lead targets [true, _range]) select {
                                            alive _x && {(_x distance _lead) > 300}
                                            && {(_gSide getFriend (["side", [_x]] call ALiVE_fnc_createFPVDrone)) < 0.6}
                                            && {!(["held", [_x]] call ALiVE_fnc_createFPVDrone)}
                                            && {(["height", [_x]] call ALiVE_fnc_createFPVDrone) < 25}
                                            && {isNull (_x getVariable ["ALiVE_IED_droneOn", objNull])}
                                            && {if (_x isKindOf "Man") then { !isPlayer _x && {(vehicle _x) isEqualTo _x} } else {
                                                _vehOk && {_x isKindOf "LandVehicle" || {_boatsOn && {_x isKindOf "Ship"}}} && {((crew _x) findIf { alive _x }) >= 0} && {((crew _x) findIf { isPlayer _x }) < 0}
                                            }}
                                        };
                                        _ai = _ai select { !(["roofed", [_x]] call ALiVE_fnc_createFPVDrone) };
                                        if (_ai isNotEqualTo []) then { _tgt = selectRandom _ai };
                                    };
                                    private _uav = [_tgt, _grp] call ALiVE_fnc_createFPVDrone;
                                    if (!isNull _uav) then {
                                        _launched = true;
                                        // Drone Wait for him, the players around him and the group; no bomber for 3 minutes
                                        private _until = time + 60 * (ADDON getVariable ["Drone_Wait", 10]);
                                        private _share = ADDON getVariable ["Bomber_Dispatch_Share", 150];
                                        _grp setVariable ["ALiVE_IED_droneGroupNext", _until];
                                        {
                                            if (_x == _player || {(_x distance _veh) < _share}) then {
                                                _x setVariable ["ALiVE_IED_droneNext", _until max (_x getVariable ["ALiVE_IED_droneNext", 0])];
                                                _x setVariable ["ALiVE_IED_dispatchNext", (time + 180) max (_x getVariable ["ALiVE_IED_dispatchNext", 0])];
                                            };
                                        } forEach _players;
                                        if (_debug) then {
                                            ["ALIVE-%1 FPV drone: a %5 group near %2 that spotted %3 from %4 m launched a drone at %6", time, mapGridPosition leader _grp, name _player, round ((leader _grp) distance _veh), side _grp,
                                                [format ["AI %1 (%2)", typeOf _tgt, side group _tgt], "him"] select (_tgt isEqualTo _player)] call ALiVE_fnc_dump;
                                        };
                                    };
                                };
                                // a roaming drone: from an objective a side hostile to him holds (its forces are there and
                                // fewer than three enemies are near, or an insurgent factory, HQ or depot stands there), under
                                // 2 km from him and at least 400 m from every player
                                if (!_launched && _roamFree && {(random 100) < _roamChance}) then {
                                    private _sites = [];
                                    {
                                        private _opcom = _x;
                                        private _sideText = [_opcom, "side", ""] call ALiVE_fnc_hashGet;
                                        private _oSide = if (_sideText isEqualType "") then { [_sideText] call ALIVE_fnc_sideTextToObject } else { _sideText };
                                        if (_oSide isEqualType west && {_oSide in _hostile}) then {
                                            private _key = if (_sideText isEqualType "") then { toUpper _sideText } else { str _sideText };
                                            private _asym = ([_opcom, "controltype", ""] call ALiVE_fnc_hashGet) == "asymmetric";
                                            {
                                                private _o = _x;
                                                private _c = [_o, "center", [0, 0, 0]] call ALiVE_fnc_hashGet;
                                                if ((_c distance2D [0, 0, 0]) > 100 && {(_c distance2D _veh) < 2000} && {(_players findIf { (_x distance2D _c) < 400 }) < 0}) then {
                                                    private _held = (([_o, "section", []] call ALiVE_fnc_hashGet) isNotEqualTo []) && {[_o, _key, 300, false] call ALiVE_fnc_isHeldObjective};
                                                    if (!_held && {_asym}) then {
                                                        _held = (["factory", "HQ", "depot"] findIf { alive ([[], "convertObject", [_o, _x, []] call ALiVE_fnc_hashGet] call ALiVE_fnc_OPCOM) }) >= 0;
                                                    };
                                                    if (_held) then { _sites pushBack [_c, _oSide] };
                                                };
                                            } forEach ([_opcom, "objectives", []] call ALiVE_fnc_hashGet);
                                        };
                                    } forEach (missionNamespace getVariable ["OPCOM_instances", []]);
                                    if (_sites isEqualTo []) exitWith {
                                        if (_debug) then { ["ALIVE-%1 FPV drone: no objective held by a side hostile to %2 within 2 km, no roaming drone launched", time, name _player] call ALiVE_fnc_dump };
                                    };
                                    (selectRandom _sites) params ["_site", "_rSide"];
                                    private _uav = [objNull, grpNull, _site, _rSide] call ALiVE_fnc_createFPVDrone;
                                    if (!isNull _uav) then {
                                        _launched = true;
                                        // Drone Wait for him and the players around him, so one scan does not stack roaming drones on them
                                        private _until = time + 60 * (ADDON getVariable ["Drone_Wait", 10]);
                                        private _share = ADDON getVariable ["Bomber_Dispatch_Share", 150];
                                        {
                                            if (_x == _player || {(_x distance _veh) < _share}) then {
                                                _x setVariable ["ALiVE_IED_droneNext", _until max (_x getVariable ["ALiVE_IED_droneNext", 0])];
                                            };
                                        } forEach _players;
                                    };
                                };
                            };
                        };
                    } forEach _players;
                    private _toAI = (ADDON getVariable ["Drone_Targets", "PLAYERS"]) == "ALL";
                    if (_debug && {_droneOn} && {_allZeus} && {time > _zeusSaid}) then {
                        _zeusSaid = time + 300;
                        if (_toAI) then {
                            ["ALIVE-%1 FPV drone: only Zeus players, so drones go after AI", time] call ALiVE_fnc_dump;
                        } else {
                            ["ALIVE-%1 FPV drone: no drones are launched, every player is a Zeus (drones only go after players on foot or in land vehicles%2)", time, [""," or boats"] select _boatsOn] call ALiVE_fnc_dump;
                        };
                    };
                    // Drone Targets Players and AI with no player a drone may go after (all Zeus, or none on foot or in
                    // a land vehicle): a group of a launching side sends one at hostile AI it knows about, 300 m to
                    // Drone Launch Range from its leader and within 1200 m of a player, so it is seen (a Zeus's camera
                    // counts as a player for that, as well as his body)
                    if (_droneOn && {_toAI} && {_eligible isEqualTo []} && {_players isNotEqualTo []}
                        && {(count ALiVE_IED_drones) < (ADDON getVariable ["Drone_Max", 2])} && {(random 100) < _droneChance}) then {
                        private _eyes = ["eyes", [_players]] call ALiVE_fnc_createFPVDrone;
                        private _vehOk = (ADDON getVariable ["Drone_Charge", "MEDIUM"]) != "SMALL";
                        private _groups = allGroups select {
                            (side _x) in _droneSides && {alive leader _x} && {!isPlayer leader _x}
                            // a drone's own crew (a Zeus-placed one, or one of these already flying) launches nothing
                            && {!unitIsUAV leader _x} && {!((vehicle leader _x) isKindOf "Air")}
                            && {time > (_x getVariable ["ALiVE_IED_droneGroupNext", 0])}
                            && {private _l = leader _x; (_eyes findIf { (_x distance _l) < (_range + 1200) }) >= 0}
                            && {_x call _opOk}
                        };
                        private _pick = [];
                        {
                            private _grp = _x;
                            private _lead = leader _grp;
                            private _gSide = side _grp;
                            private _ai = (_lead targets [true, _range]) select {
                                private _t = _x;
                                alive _t && {(_t distance _lead) > 300}
                                // never its own side in a captured vehicle, which it may still take for an enemy (#1300)
                                && {(_gSide getFriend (["side", [_t]] call ALiVE_fnc_createFPVDrone)) < 0.6}
                                && {!(["held", [_t]] call ALiVE_fnc_createFPVDrone)}
                                && {(_eyes findIf { (_x distance _t) < 1200 }) >= 0}
                                && {(["height", [_t]] call ALiVE_fnc_createFPVDrone) < 25}
                                && {isNull (_t getVariable ["ALiVE_IED_droneOn", objNull])}
                                && {if (_t isKindOf "Man") then { !isPlayer _t && {(vehicle _t) isEqualTo _t} } else {
                                    _vehOk && {_t isKindOf "LandVehicle" || {_boatsOn && {_t isKindOf "Ship"}}} && {!(_t isKindOf "StaticWeapon")}
                                    && {((crew _t) findIf { alive _x }) >= 0} && {((crew _t) findIf { isPlayer _x }) < 0}
                                }}
                            };
                            _ai = _ai select { !(["roofed", [_x]] call ALiVE_fnc_createFPVDrone) };
                            if (_ai isNotEqualTo []) exitWith { _pick = [_grp, selectRandom _ai] };
                        } forEach ((_groups call BIS_fnc_arrayShuffle) select [0, 6]);
                        if (_pick isNotEqualTo []) then {
                            _pick params ["_grp", "_tgt"];
                            private _uav = [_tgt, _grp] call ALiVE_fnc_createFPVDrone;
                            if (!isNull _uav) then {
                                _grp setVariable ["ALiVE_IED_droneGroupNext", time + 60 * (ADDON getVariable ["Drone_Wait", 10])];
                                if (_debug) then {
                                    ["ALIVE-%1 FPV drone: no player to go after, so a %2 group near %3 launched a drone at AI %4 (%5) %6 m away", time, side _grp, mapGridPosition leader _grp,
                                        typeOf _tgt, side group _tgt, round ((leader _grp) distance _tgt)] call ALiVE_fnc_dump;
                                };
                            };
                        };
                    };
                    // Medium and Large charges: AI-crewed land vehicles (and boats, with Drones Also Hit Boats) of a side hostile to a launching side, within 1200 m
                    // of a player (a drone further than 1500 m from every player is called back), spotted the same way
                    // as a player, each with its own Drone Wait. Players in vehicles are the player's own turn above
                    if (_droneOn && {(ADDON getVariable ["Drone_Charge", "MEDIUM"]) != "SMALL"}) then {
                        {
                            private _v = _x;
                            if (alive _v && {_v isKindOf "LandVehicle" || {_boatsOn && {_v isKindOf "Ship"}}} && {!(_v isKindOf "StaticWeapon")}
                                && {((crew _v) findIf { alive _x }) > -1} && {((crew _v) findIf { isPlayer _x }) < 0}
                                && {!(["held", [_v]] call ALiVE_fnc_createFPVDrone)}
                                && {time > (_v getVariable ["ALiVE_IED_droneNext", 0])}
                                && {isNull (_v getVariable ["ALiVE_IED_droneOn", objNull])}
                                && {(count ALiVE_IED_drones) < (ADDON getVariable ["Drone_Max", 2])}
                                && {(_players findIf { (_x distance _v) < 1200 }) > -1}) then {
                                private _vSide = ["side", [_v]] call ALiVE_fnc_createFPVDrone;
                                private _hostileV = _droneSides select { (_x getFriend _vSide) < 0.6 };
                                if (_hostileV isEqualTo [] || {(random 100) >= _droneChance}) exitWith {};
                                private _groups = (([_v, 150, _range, _hostileV] call ALiVE_fnc_iedSpotters) select {
                                    (_x select 1) > 300 && {(_x select 1) < _range} && {time > ((_x select 0) getVariable ["ALiVE_IED_droneGroupNext", 0])}
                                }) apply { _x select 0 };
                                _groups = _groups select { _x call _opOk };
                                if (_groups isEqualTo []) exitWith {};
                                if (["roofed", [_v]] call ALiVE_fnc_createFPVDrone) exitWith {};
                                private _grp = selectRandom _groups;
                                private _uav = [_v, _grp] call ALiVE_fnc_createFPVDrone;
                                if (!isNull _uav) then {
                                    private _until = time + 60 * (ADDON getVariable ["Drone_Wait", 10]);
                                    _grp setVariable ["ALiVE_IED_droneGroupNext", _until];
                                    _v setVariable ["ALiVE_IED_droneNext", _until];
                                    if (_debug) then {
                                        ["ALIVE-%1 FPV drone: a %2 group near %3 that spotted a %4 (%5 crew) from %6 m launched a drone", time, side _grp, mapGridPosition leader _grp, typeOf _v, _vSide, round ((leader _grp) distance _v)] call ALiVE_fnc_dump;
                                    };
                                };
                            };
                        } forEach vehicles;
                    };
                };
            };
        };
        case "aiTriggerable": {
            // The editor hands the choice over as 0 or 1, and the shared setter keeps only a true or
            // false, swapping anything else for false, so Yes never took. A number or text is read here.
            if (_args isEqualType 0) then { _args = _args > 0 };
            if (_args isEqualType "") then { _args = (toLower _args) in ["1", "true"] };
            _result = [_logic,_operation,_args,false] call ALIVE_fnc_OOsimpleOperation;
        };
        case "Persistence": {
            if (typeName _args == "BOOL") then {
                _logic setVariable ["Persistence", _args];
            } else {
                _args = _logic getVariable ["Persistence", false];
            };
            if (typeName _args == "STRING") then {
                _args = (_args in ["1","true"]);
                _logic setVariable ["Persistence", _args];
            };
            if (typeName _args == "SCALAR") then {
                _args = _args > 0;
                _logic setVariable ["Persistence", _args];
            };
            ASSERT_TRUE(typeName _args == "BOOL",str _args);
            _result = _args;
        };
        case "IED_Threat": {
            if (typeName _args == "SCALAR") then {
                _logic setVariable ["IED_Threat", _args];
            } else {
                _args = _logic getVariable ["IED_Threat", 0];
            };
            if (typeName _args == "STRING") then {
                _args = parseNumber _args;
                _logic setVariable ["IED_Threat", _args];
            };
            ASSERT_TRUE(typeName _args == "SCALAR",str _args);
            _result = _args;
        };
        case "IED_Starting_Threat": {
            if (typeName _args == "SCALAR") then {
                _logic setVariable ["IED_Starting_Threat", _args];
            } else {
                _args = _logic getVariable ["IED_Starting_Threat", 0];
            };
            if (typeName _args == "STRING") then {
                _args = parseNumber _args;
                _logic setVariable ["IED_Starting_Threat", _args];
            };
            ASSERT_TRUE(typeName _args == "SCALAR",str _args);
            _result = _args;
        };
        case "IED_Detection": {
            if (typeName _args == "SCALAR") then {
                _logic setVariable ["IED_Detection", _args];
            } else {
                _args = _logic getVariable ["IED_Detection", 1];
            };
            if (typeName _args == "STRING") then {
                _args = parseNumber _args;
                _logic setVariable ["IED_Detection", _args];
            };
            ASSERT_TRUE(typeName _args == "SCALAR",str _args);
            _result = _args;
        };
        case "Bomber_Threat": {
            if (typeName _args == "SCALAR") then {
                _logic setVariable ["Bomber_Threat", _args];
            } else {
                _args = _logic getVariable ["Bomber_Threat", 0];
            };
            if (typeName _args == "STRING") then {
                _args = parseNumber _args;
                _logic setVariable ["Bomber_Threat", _args];
            };
            ASSERT_TRUE(typeName _args == "SCALAR",str _args);
            _result = _args;
        };
        case "Drone_Threat": {
            if (typeName _args == "SCALAR") then {
                _logic setVariable ["Drone_Threat", _args];
            } else {
                _args = _logic getVariable ["Drone_Threat", 0];
            };
            if (typeName _args == "STRING") then {
                _args = parseNumber _args;
                _logic setVariable ["Drone_Threat", _args];
            };
            ASSERT_TRUE(typeName _args == "SCALAR",str _args);
            _result = _args;
        };
        case "VB_IED_Threat": {
            if (typeName _args == "SCALAR") then {
                _logic setVariable ["VB_IED_Threat", _args];
            } else {
                _args = _logic getVariable ["VB_IED_Threat", 0];
            };
            if (typeName _args == "STRING") then {
                _args = parseNumber _args;
                _logic setVariable ["VB_IED_Threat", _args];
            };
            ASSERT_TRUE(typeName _args == "SCALAR",str _args);
            _result = _args;
        };
        case "Locs_IED": {
            if (typeName _args == "SCALAR") then {
                _logic setVariable ["Locs_IED", _args];
            } else {
                _args = _logic getVariable ["Locs_IED", 0];
            };
            if (typeName _args == "STRING") then {
                _args = parseNumber _args;
                _logic setVariable ["Locs_IED", _args];
            };
            ASSERT_TRUE(typeName _args == "SCALAR",str _args);
            _result = _args;
        };
        case "IED_Engineer_Challenge": {
            if (typeName _args == "SCALAR") then {
                _logic setVariable ["IED_Engineer_Challenge", _args];
            } else {
                _args = _logic getVariable ["IED_Engineer_Challenge", 1];
            };
            if (typeName _args == "STRING") then {
                _args = parseNumber _args;
                _logic setVariable ["IED_Engineer_Challenge", _args];
            };
            ASSERT_TRUE(typeName _args == "SCALAR",str _args);
            _result = _args;
        };
        case "IED_Engineer_Trip_Base": {
            if (typeName _args == "SCALAR") then {
                _logic setVariable ["IED_Engineer_Trip_Base", _args];
            } else {
                _args = _logic getVariable ["IED_Engineer_Trip_Base", 0.02];
            };
            if (typeName _args == "STRING") then {
                _args = parseNumber _args;
                _logic setVariable ["IED_Engineer_Trip_Base", _args];
            };
            ASSERT_TRUE(typeName _args == "SCALAR",str _args);
            _result = _args;
        };
        case "IED_Engineer_Trip_ThresholdMin": {
            if (typeName _args == "SCALAR") then {
                _logic setVariable ["IED_Engineer_Trip_ThresholdMin", _args];
            } else {
                _args = _logic getVariable ["IED_Engineer_Trip_ThresholdMin", 0.7];
            };
            if (typeName _args == "STRING") then {
                _args = parseNumber _args;
                _logic setVariable ["IED_Engineer_Trip_ThresholdMin", _args];
            };
            ASSERT_TRUE(typeName _args == "SCALAR",str _args);
            _result = _args;
        };
        case "IED_Engineer_Trip_ThresholdMax": {
            if (typeName _args == "SCALAR") then {
                _logic setVariable ["IED_Engineer_Trip_ThresholdMax", _args];
            } else {
                _args = _logic getVariable ["IED_Engineer_Trip_ThresholdMax", 1.3];
            };
            if (typeName _args == "STRING") then {
                _args = parseNumber _args;
                _logic setVariable ["IED_Engineer_Trip_ThresholdMax", _args];
            };
            ASSERT_TRUE(typeName _args == "SCALAR",str _args);
            _result = _args;
        };
        case "IED_Engineer_Decay_Rate": {
            if (typeName _args == "SCALAR") then {
                _logic setVariable ["IED_Engineer_Decay_Rate", _args];
            } else {
                _args = _logic getVariable ["IED_Engineer_Decay_Rate", 0.01];
            };
            if (typeName _args == "STRING") then {
                _args = parseNumber _args;
                _logic setVariable ["IED_Engineer_Decay_Rate", _args];
            };
            ASSERT_TRUE(typeName _args == "SCALAR",str _args);
            _result = _args;
        };
        case "IED_Engineer_Disarm_BaseTime": {
            if (typeName _args == "SCALAR") then {
                _logic setVariable ["IED_Engineer_Disarm_BaseTime", _args];
            } else {
                _args = _logic getVariable ["IED_Engineer_Disarm_BaseTime", 60];
            };
            if (typeName _args == "STRING") then {
                _args = parseNumber _args;
                _logic setVariable ["IED_Engineer_Disarm_BaseTime", _args];
            };
            ASSERT_TRUE(typeName _args == "SCALAR",str _args);
            _result = _args;
        };
        case "IED_Engineer_Disarm_NewDeviceBase": {
            if (typeName _args == "SCALAR") then {
                _logic setVariable ["IED_Engineer_Disarm_NewDeviceBase", _args];
            } else {
                _args = _logic getVariable ["IED_Engineer_Disarm_NewDeviceBase", 0.75];
            };
            if (typeName _args == "STRING") then {
                _args = parseNumber _args;
                _logic setVariable ["IED_Engineer_Disarm_NewDeviceBase", _args];
            };
            ASSERT_TRUE(typeName _args == "SCALAR",str _args);
            _result = _args;
        };
        case "roadIEDClasses_autoDetect": {
            if (typeName _args == "SCALAR") then {
                _logic setVariable ["roadIEDClasses_autoDetect", _args];
            } else {
                _args = _logic getVariable ["roadIEDClasses_autoDetect", 0];
            };
            if (typeName _args == "STRING") then {
                _args = parseNumber _args;
                _logic setVariable ["roadIEDClasses_autoDetect", _args];
            };
            ASSERT_TRUE(typeName _args == "SCALAR",str _args);
            _result = _args;
        };
        case "urbanIEDClasses_autoDetect": {
            if (typeName _args == "SCALAR") then {
                _logic setVariable ["urbanIEDClasses_autoDetect", _args];
            } else {
                _args = _logic getVariable ["urbanIEDClasses_autoDetect", 0];
            };
            if (typeName _args == "STRING") then {
                _args = parseNumber _args;
                _logic setVariable ["urbanIEDClasses_autoDetect", _args];
            };
            ASSERT_TRUE(typeName _args == "SCALAR",str _args);
            _result = _args;
        };
        case "clutterClasses_autoDetect": {
            if (typeName _args == "SCALAR") then {
                _logic setVariable ["clutterClasses_autoDetect", _args];
            } else {
                _args = _logic getVariable ["clutterClasses_autoDetect", 0];
            };
            if (typeName _args == "STRING") then {
                _args = parseNumber _args;
                _logic setVariable ["clutterClasses_autoDetect", _args];
            };
            ASSERT_TRUE(typeName _args == "SCALAR",str _args);
            _result = _args;
        };
        case "createMarkers": {

            // Create Markers for locations with IED, Suicide or VB-IED
            private ["_markers"];
            _markers = [];

            _generateMarkers = {
                private ["_pos","_label","_size","_t","_m","_ieds", "_isObj"];
                if (_key == "_id" || _key == "_rev") exitWith {};

                _isObj = [_logic, "convertString", [_value, "TrgObj"] call ALiVE_fnc_hashGet] call MAINCLASS;
                _pos = [_value, "TrgPos"] call ALiVE_fnc_hashGet;
                // `_label` reads explicit TrgLabel (added by storeTrigger).
                // Legacy saves get `_key` as fallback — same string the old
                // path used when the nearestLocations lookup returned no hit.
                _label = [_value, "TrgLabel", _key] call ALiVE_fnc_hashGet;

                if (_isObj) then {
                    _size = [_value, "TrgSize"] call ALiVE_fnc_hashGet;

                    // Mark Locations
                    _t = format["loc_t%1", random 1000];
                    _m = [_t, _pos, "Ellipse", [_size+250,_size+250], "TEXT:", _key, "COLOR:", "ColorYellow", "BRUSH:", "Border", "GLOBAL"] call CBA_fnc_createMarker;
                    _markers pushback _m;

                    // Mark IEDs
                    _ieds = [[GVAR(STORE), "IEDs", [] call ALiVE_fnc_hashCreate] call ALiVE_fnc_hashGet, _key, [] call ALiVE_fnc_hashCreate] call ALiVE_fnc_hashGet;

                } else {
                    _size = [_value, "TrgSize"] call ALiVE_fnc_hashGet;
                    if (_size < 250) then {_size = 250;};

                    // Mark Locations
                    _t = format["loc_t%1", random 1000];
                    _m = [_t, _pos, "Ellipse", [_size+250,_size+250], "TEXT:", _label, "COLOR:", "ColorRed", "BRUSH:", "Border", "GLOBAL"] call CBA_fnc_createMarker;
                    _markers pushback _m;

                    // Mark IEDs
                    _ieds = [[GVAR(STORE), "IEDs", [] call ALiVE_fnc_hashCreate] call ALiVE_fnc_hashGet, _label, [] call ALiVE_fnc_hashCreate] call ALiVE_fnc_hashGet;

                };

                {
                    private ["_t","_m","_text","_iedm","_pos","_type"];

                    //Mark IED position
                    _IED = [_ieds, _x, [] call ALiVE_fnc_hashCreate] call ALiVE_fnc_hashGet;

                    _t = format["ied_r%1", floor (random 1000)];
                    _pos = [_IED, "IEDpos", [0,0,0]] call ALiVE_fnc_hashGet;
                    _type = [_IED, "IEDtype", "IED"] call ALiVE_fnc_hashGet;
                    _iedm = [_t, _pos, "Icon", [0.5,0.5], "TEXT:", _type, "TYPE:", "mil_dot_noShadow", "COLOR:", "ColorRed", "GLOBAL"] call CBA_fnc_createMarker;

                    _markers pushback _iedm;

                } foreach (_ieds select 1);

            };

            [[GVAR(STORE), "triggers", [] call ALiVE_fnc_hashCreate] call ALiVE_fnc_hashGet, _generateMarkers] call CBA_fnc_hashEachPair;

            _logic setVariable ["debugMarkers",_markers];

        };
        case "deleteMarkers": {

            // Delete Location markers
            // Delete IED/VB-IED markers
            {
                [_x] call CBA_fnc_deleteEntity;
            } forEach (_logic getVariable ["debugMarkers", []]);

        };
        case "destroy": {
                if (isServer) then {
                        // if server
                        _logic setVariable ["super", nil];
                        _logic setVariable ["class", nil];
                        _logic setVariable ["init", nil];
                        // and publicVariable to clients
                        ADDON = _logic;
                        publicVariable QUOTE(ADDON);
                };

                if(hasInterface) then {
                };
        };

        case "storeTrigger": {
            private ["_num", "_data"];
            // `_twn` here is the location label (was engine-location text;
            // now the cluster tuple's label string). Persisted explicitly as
            // TrgLabel so the restore + debug-marker paths can read it back
            // without re-running `nearestLocations` on the stored position,
            // which fails on terrains with sparse Name* configs (Niakala).
            _args params ["_size", "_twn", "_pos", "_isObj","_type"];

            if (count _args > 5) then {
                _num = _args select 5;
            } else {
                _num = 0;
            };

            _data = [] call ALiVE_fnc_hashCreate;
            [_data, "TrgSize", _size] call ALiVE_fnc_hashSet;
            [_data, "TrgPos", _pos] call ALiVE_fnc_hashSet;
            [_data, "TrgNum", _num] call ALiVE_fnc_hashSet;
            [_data, "TrgType", _type] call ALiVE_fnc_hashSet;
            [_data, "TrgObj", _isObj] call ALiVE_fnc_hashSet;
            [_data, "TrgLabel", _twn] call ALiVE_fnc_hashSet;

            [[GVAR(STORE), "triggers"] call ALiVE_fnc_hashGet, format["%1-%2",_twn,_type], _data] call ALiVE_fnc_hashSet;

            if ([_logic, "debug"] call MAINCLASS) then {
                    ["ALIVE IED - Saving trigger for %1",str(_twn)] call ALiVE_fnc_dump;
            };
        };

        case "restoreTriggers": {
            _restoreTriggers = {
                private ["_data", "_label", "_size", "_num", "_trg"];
                if (_key == "_id" || _key == "_rev") exitWith {};

                // Get data. `_label` reads the explicit TrgLabel key stored
                // by storeTrigger. Falls back to `_key` (the hash key, of
                // shape "<label>-<type>") for legacy saves that pre-date
                // TrgLabel — same fallback the previous nearestLocations
                // path used when no engine location was found near _pos.
                _type = [_value, "TrgType"] call ALiVE_fnc_hashGet;
                _pos = [_value, "TrgPos"] call ALiVE_fnc_hashGet;
                _label = [_value, "TrgLabel", _key] call ALiVE_fnc_hashGet;
                _size = [_value, "TrgSize"] call ALiVE_fnc_hashGet;
                _num = [_value, "TrgNum"] call ALiVE_fnc_hashGet;

                // Build trigger
                _trg = createTrigger["EmptyDetector",_pos];
                _trg setTriggerArea[(_size+250), (_size+250),0,false];
                _trg setTriggerActivation["ANY","PRESENT",true]; // true = repeated

                // Respect AI_Triggerable setting when rebuilding persisted triggers
                private _restoredCond = if ([_logic, "aiTriggerable"] call MAINCLASS) then {
                    "(isServer && {thislist findIf {alive _x && {((getposATL (vehicle _x)) select 2 < 25)} && {_x call ALiVE_fnc_iedAICounts}} > -1})"
                } else {
                    // Accept person OR vehicle in thisList - see the
                    // matching comment in case "start" (search for
                    // HepatitisC.TnB) for the vehicle-board issue.
                    // No curator/Zeus filter here - see the matching note in
                    // case "start": there's no reliable server-side test for
                    // "in the Zeus camera vs on the ground", so filtering it
                    // suppressed IED spawning for GM-hosted missions. The
                    // bomber-chase fix is in fnc_createBomber victim selection
                    // (Jman 2026-05-30).
                    "({((_x in thisList) || ((vehicle _x) in thisList)) && ((getposATL (vehicle _x)) select 2 < 25)} count ([] call BIS_fnc_listPlayers) > 0)"
                };

                if (_num > 0) then {
                    _trg setTriggerStatements[format["this && {%1}", _restoredCond], format ["null = [getpos thisTrigger,%1,""%2"", %3] call ALIVE_fnc_createIED",_size, _label, _num], format ["null = [getpos thisTrigger,""%1""] call ALIVE_fnc_removeIED",_label]];
                } else {
                    _trg setTriggerStatements[format["this && {%1}", _restoredCond], format ["null = [getpos thisTrigger,%1,""%2""] call ALIVE_fnc_createIED",_size, _label], format ["null = [getpos thisTrigger,""%1""] call ALIVE_fnc_removeIED",_label]];
                };

                if (_logic getVariable["debug",false]) then {
                    ["ALIVE IED - Restoring %1 trigger in %2",_type,str(_label)] call ALiVE_fnc_dump;
                };

            };

            [_args, _restoreTriggers] call CBA_fnc_hashEachPair;
        };

        case "state": {
            TRACE_1("ALiVE IED state called",_logic);

            // A town whose bomber is dead, or whose car bombs have all gone off or been disarmed, is saved with a
            // roll no threat setting reaches, so the load doesn't give it new ones. Ones still out there come back.
            private _townBombs = _logic getVariable ["townBombs", []];
            if (isServer && {_townBombs isNotEqualTo []} && {!isNil QGVAR(STORE)}) then {
                private _locs = [GVAR(STORE), "locations", [] call ALiVE_fnc_hashCreate] call ALiVE_fnc_hashGet;
                {
                    _x params ["_town", "_roll", "_bombs"];
                    if ((_bombs findIf { !isNull _x && {!(_x isKindOf "CAManBase") || {alive _x}} }) < 0 && {_town in (_locs select 1)}) then {
                        [[_locs, _town] call ALiVE_fnc_hashGet, _roll, 1000] call ALiVE_fnc_hashSet;
                    };
                } forEach _townBombs;
            };

            if ((isnil "_args") || {!isServer}) exitwith {
                _result = GVAR(STORE)
            };

            // State is being set - restore IEDs
            _result = GVAR(STORE);
        };
        case "load": {
            // Get IEDs from DB
            _result = call ALiVE_fnc_IEDLoadData;
        };

        case "convertLocations": {
            // DEPRECATED. mil_ied's location source switched from engine
            // `nearestLocations` to building-cluster discovery, so the
            // ARRAY<->LOCATION conversion this case provided is no longer
            // needed by the internal call sites. Kept for back-compat in
            // case external code (other addons / mission scripts) still
            // calls `[_logic, "convertLocations", ...] call ALIVE_fnc_ied`.
            // See case "start" for the new pipeline.
            private ["_data"];

            _data = _args select 0;

            switch (typeName _data) do {
                case "ARRAY": {
                    _result = (nearestLocations [_data, ["NameCityCapital","NameCity","NameVillage","Strategic"],5]) select 0;
                };
                case "LOCATION": {
                    _result = getPos _data;
                };
            };
            _result;
        };

        case "convertString": {
            private["_data"];
            _data = _args;
            _type = typeName _data;

            switch (_type) do {
                case "ARRAY": {
                    _converted = [];
                    {
                        // an older save can hold a gap where a town's height was
                        if (isNil "_x") then { _converted pushBack 0; continue };
                        if (typeName _x != "SCALAR") then {
                            _converted pushBack (parseNumber _x);
                        } else {
                            _converted pushBack _x;
                        };
                    } forEach _data;
                    _result = _converted;
                };
                case "SCALAR": {
                    _result = _data;
                };
                case "STRING": {
                    switch (_data) do {
                        case "true": {
                            _result = true;
                        };
                        case "false": {
                            _result = false;
                        };
                        case default {
                            _result = parseNumber _data;
                        };
                    };
                };
                case "BOOL": {
                    _result = _data;
                };
            };
        };

        case "convertData": {
            // CouchDB returns SCALAR values encased in "", making them strings. This converts the STRINGS back to SCALAR.
            private["_data", "_locations", "_triggers", "_ieds"];
            _data = _args;

            _locations = [_data, "locations", [] call ALiVE_fnc_hashCreate] call ALiVE_fnc_hashGet;
            _triggers = [_data, "triggers", [] call ALiVE_fnc_hashCreate] call ALiVE_fnc_hashGet;
            _ieds = [_data, "IEDs", [] call ALiVE_fnc_hashCreate] call ALiVE_fnc_hashGet;

            _convertLocations = {
                // Convert CouchDB stringified numerics back to SCALAR for the
                // location-position keys. New format: `LocationPos` holds a
                // 4-element [x, y, z, size] numeric array; `LocationLabel`
                // holds a string and needs no conversion. Legacy format:
                // `LocationObj` held a 3-element position array — convert
                // that too so old persisted saves still load (the GVAR(Loaded)
                // branch in case "start" applies a synthesised size + label
                // when only the legacy key is present).
                private ["_loc"];
                if (_key == "_id" || _key == "_rev") exitWith {};

                private _newPos = [_value, "LocationPos", []] call ALiVE_fnc_hashGet;
                if (count _newPos > 0) then {
                    _loc = [_logic, "convertString", _newPos] call MAINCLASS;
                    [_value, "LocationPos", _loc] call ALiVE_fnc_hashSet;
                };

                private _legacyPos = [_value, "LocationObj", []] call ALiVE_fnc_hashGet;
                if (count _legacyPos > 0) then {
                    _loc = [_logic, "convertString", _legacyPos] call MAINCLASS;
                    [_value, "LocationObj", _loc] call ALiVE_fnc_hashSet;
                };

                // The location's saved dice rolls are numbers, and come back as text too.
                {
                    private _savedFate = [_value, _x, 0] call ALiVE_fnc_hashGet;
                    if (_savedFate isEqualType "") then {
                        [_value, _x, parseNumber _savedFate] call ALiVE_fnc_hashSet;
                    };
                } forEach ["LocationFate", "LocationFateBomber", "LocationFateVB"];
            };

            _convertTriggers = {
                private ["_keys"];
                if (_key == "_id" || _key == "_rev") exitWith {};

                _keys = ["TrgPos", "TrgSize", "TrgNum"];
                {
                    private ["_converted"];
                    _converted = [_logic, "convertString", [_value, _x] call ALiVE_fnc_hashGet] call MAINCLASS;
                    [_value, _x, _converted] call ALiVE_fnc_hashSet;
                } forEach _keys;
            };

            _convertIEDs = {
                private ["_keys"];
                if (_key == "_id" || _key == "_rev") exitWith {};
                
                _script = {
                    _keys = ["IEDpos", "IEDDud"];
                    {
                        private ["_return"];
                        _return = [_logic, "convertString", [_value, _x] call ALiVE_fnc_hashGet] call MAINCLASS;
                        [_value, _x, _return] call ALiVE_fnc_hashSet;

                    } forEach _keys;
                };

                // Each IED location has a sub-hash per IED
                [_value, _script] call CBA_fnc_hashEachPair;
            };

            [_locations, _convertLocations] call CBA_fnc_hashEachPair;
            [_triggers, _convertTriggers] call CBA_fnc_hashEachPair;
            [_ieds, _convertIEDs] call CBA_fnc_hashEachPair;
        };
};
TRACE_1("IED - output",_result);
_result;
