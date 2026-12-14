#include "\x\alive\addons\sys_viewdistance\script_component.hpp"
SCRIPT(vdist);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_vdist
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
Boolean - enabled - Enabled or disable module

Parameters:
none

The popup menu will change to show status as functions are enabled and disabled.

Examples:
(begin example)
// Create instance by placing editor module and specifiying name myModule
(end)

See Also:
- <ALIVE_fnc_vdistInit>
- <ALIVE_fnc_vdistMenuDef>

Author:
Gunny
Jman
---------------------------------------------------------------------------- */

#define SUPERCLASS nil

private ["_logic","_operation","_args","_result"];

PARAMS_1(_logic);
DEFAULT_PARAM(1,_operation,"");
DEFAULT_PARAM(2,_args,[]);

TRACE_3(QUOTE(ADDON),_logic, _operation, _args);

switch(_operation) do {
        case "create": {
                if (isServer) then {
                    // Ensure only one module is used
                    if !(isNil QUOTE(ADDON)) then {
                        _logic = ADDON;
                        ERROR_WITH_TITLE(str _logic, localize "STR_ALIVE_VDIST_ERROR1");
                    } else {
                        _logic = (createGroup sideLogic) createUnit [QUOTE(ADDON), [0,0], [], 0, "NONE"];
                        ADDON = _logic;
                    };

                    //Push to clients
                    PublicVariable QUOTE(ADDON);
                };

                TRACE_1("Waiting for object to be ready",true);
                waituntil {!isnil QUOTE(ADDON)};

                TRACE_1("Creating class on all localities",true);

                // initialise module game logic on all localities
                ADDON setVariable ["super", QUOTE(SUPERCLASS)];
                ADDON setVariable ["class", QUOTE(MAINCLASS)];

                _result = ADDON;
        };
        case "init": {
                /*
                MODEL - no visual just reference data
                - server side object only
                                - enabled/disabled
                */

                //Create or assign existing Logic
                if (isNil QUOTE(ADDON)) then {
                    // not needed when created via playeroptions
                    _logic = [_logic,"create"] call ALiVE_fnc_vDist;
                };

                //Only one init per instance is allowed
                if !(isnil {_logic getVariable "initGlobal"}) exitwith {["SYS VIEWDISTANCE - Only one init process per instance allowed! Exiting..."] call ALiVE_fnc_dump};

                //Start init
                _logic setVariable ["initGlobal", false];

                // and wait for game logic to initialise
                // TODO merge into lazy evaluation
                waitUntil {!isNil QUOTE(ADDON)};

                /*
                VIEW - purely visual
                - initialise menu
                - frequent check to modify menu and display status (ALIVE_fnc_vdistmenuDef)
                */

                if(!isDedicated && !isHC) then {
                    private ["_mingettg","_minsettg","_maxsettg","_maxgettg","_tgvalue","_settg","_maxsetvd","_maxgetvd"];
                    // The fallbacks are the editor's defaults (1 and 5), for a module made by script; they
                    // were the text "2", which pinned the grid to tier 2.
                    _mingettg = ADDON getvariable["minTG", "1"]; // get the minimum terrain grid set in themodule
                    _minsettg = parseNumber format ["%1", _mingettg]; // convert the minimum variable to a number
                    if (_minsettg == 0) then {_minsettg = 1;}; //if the minimum terrain grid has not been set i.e blank, then set it to 1
                    _maxgettg = (ADDON getVariable ["maxTG", "5"]); // get the maximum terrain grid set in the module
                    _maxsettg = parseNumber format ["%1", _maxgettg]; // convert the maximum variable to a number
                    if (_maxsettg == 0) then {_maxsettg = 5;}; //if the maximum terrain grid has not been set i.e blank, then set it to  5
                    // Tiers are whole numbers 1 to 5, and a minimum above the maximum is taken the other way round:
                    // as typed it applied no grid at all and ran the slider backwards, and equal
                    // values outside 1 to 5 had no grid to set.
                    _minsettg = ((round _minsettg) max 1) min 5;
                    _maxsettg = ((round _maxsettg) max 1) min 5;
                    if (_minsettg > _maxsettg) then { private _swap = _minsettg; _minsettg = _maxsettg; _maxsettg = _swap; };

                    _tgvalue = _maxsettg - _minsettg;
                    tgvalue = _tgvalue;
                    if(_tgvalue == 0) then {
                        switch (_maxsettg) do {
                             case 1 : {_settg = 50};
                             case 2 : {_settg = 25};
                             case 3 : {_settg = 12.5};
                             case 4 : {_settg = 6.25};
                             case 5 : {_settg = 3.125};
                        };
                        setTerrainGrid _settg;
                        // The dialog places its slider at this tier, even while it shows Disabled.
                        terrainGrid = _maxsettg;
                    };

                    if(_tgvalue > 0) then {
                        // One absolute table, indexed by the tier number itself.
                        //
                        // This was ten hand-written rows, one per minimum/maximum pair, each building a
                        // table that STARTED at the configured minimum. But the slider is given the
                        // absolute range (fnc_vdist_init.sqf:29 sliderSetRange [_minsettg,_maxsettg]), its
                        // label prints the absolute tier, and the read is TGARRAY select (terrainGrid - 1).
                        // So everything except the table was already absolute, and a minimum above 1 made
                        // the two disagree: at minimum 4 the read is select 3 on a two-entry table and
                        // throws, and at minimum 2 in multiplayer it quietly returns 12.5 where the label
                        // says tier 2, which is 25.
                        //
                        // The clamp below reproduces all ten of those rows exactly, checked pair by pair.
                        // It also fixes something they got wrong: only four of the ten actually applied the
                        // grid they had chosen, so the other six set the variable and left the terrain
                        // alone until the player happened to move the slider.
                        TGARRAY = [50, 25, 12.5, 6.25, 3.125];
                        private _startTier = if (isMultiplayer) then { 2 } else { 3 };
                        terrainGrid = (_startTier max _minsettg) min _maxsettg;
                        setTerrainGrid (TGARRAY select (terrainGrid - 1));
                    };

                    // the player's own starting terrain detail (Addon Options > ALiVE > Game), a tier from 1 (grid 50)
                    // to 5 (grid 3.125) kept inside the module's minimum and maximum; 0 leaves the mission's start
                    private _prefTG = missionNamespace getVariable ["ALiVE_prefTerrainGrid", 0];
                    // What the player last chose in the View Settings window is kept in their profile and comes back
                    // on the next join, in this mission or any other (#1292), inside this module's limits like the
                    // values above. It takes the place of the Addon Options starting value, unless the server or the
                    // mission has fixed that option
                    private _fnc_fixed = {
                        if (isNil "CBA_settings_fnc_priority") exitWith { false };
                        private _server = [_this, "server"] call CBA_settings_fnc_priority;
                        private _mission = [_this, "mission"] call CBA_settings_fnc_priority;
                        if (_server isEqualType false) then { _server = parseNumber _server };
                        if (_mission isEqualType false) then { _mission = parseNumber _mission };
                        _server >= 2 || {_mission >= 1}
                    };
                    private _saved = profileNamespace getVariable ["ALiVE_vdist_saved", []];
                    if !(_saved isEqualType []) then { _saved = [] };
                    _saved params [["_savedVD", 0, [0]], ["_savedOVD", 0, [0]], ["_savedTG", 0, [0]]];
                    if ("ALiVE_prefViewDistance" call _fnc_fixed) then { _savedVD = 0 };
                    if ("ALiVE_prefObjectViewDistance" call _fnc_fixed) then { _savedOVD = 0 };
                    if ("ALiVE_prefTerrainGrid" call _fnc_fixed) then { _savedTG = 0 };
                    if (_savedTG > 0) then { _prefTG = round _savedTG };
                    if (_prefTG > 0) then {
                        terrainGrid = (_prefTG max _minsettg) min _maxsettg;
                        setTerrainGrid ([50, 25, 12.5, 6.25, 3.125] select (terrainGrid - 1));
                    };

                    _maxgetvd = (ADDON getVariable ["maxVD", "20000"]); // get the maximum view distance se in the module (editor default 20000; it was the text "2", 2 m)
                    _maxsetvd = parseNumber format ["%1", _maxgetvd]; // convert the maximum variable to a number

                    if (_maxsetvd == 0) then {_maxsetvd = 15000;}; //if the maximum view distance has not been set i.e blank, then set it to 15000
                    if(viewdistance >  _maxsetvd) then {
                        setViewDistance _maxsetvd;
                    };
                    // the player's own starting view distance (Addon Options > ALiVE > Game, #1083), kept
                    // inside the module's minimum and maximum; 0 leaves the game's own setting
                    private _prefVD = missionNamespace getVariable ["ALiVE_prefViewDistance", 0];
                    if (_savedVD > 0) then { _prefVD = _savedVD };
                    if (_prefVD > 0) then {
                        private _minsetvd = parseNumber format ["%1", ADDON getVariable ["minVD", "500"]];
                        if (_minsetvd == 0) then { _minsetvd = 500 };
                        _minsetvd = _minsetvd min _maxsetvd;
                        setViewDistance ((_prefVD max _minsetvd) min _maxsetvd);
                    };
                    // the object view distance (buildings, trees, vehicles) kept under the module's Max Object
                    // View Distance and the view distance, then the player's own starting value (Addon Options >
                    // ALiVE > Game) inside the same limits; 0 leaves the game's own setting
                    private _maxsetovd = parseNumber format ["%1", ADDON getVariable ["maxOVD", "20000"]];
                    if (_maxsetovd <= 0) then { _maxsetovd = _maxsetvd };
                    private _ovdCap = _maxsetovd min viewDistance;
                    // the value set here is kept in hand: read straight back, the game still gives the old one
                    private _ovdNow = getObjectViewDistance select 0;
                    if (_ovdNow > _ovdCap) then { setObjectViewDistance _ovdCap; _ovdNow = _ovdCap };
                    private _prefOVD = missionNamespace getVariable ["ALiVE_prefObjectViewDistance", 0];
                    if (_savedOVD > 0) then { _prefOVD = _savedOVD };
                    // no value of the player's own: the mission maker's Start Object View Distance (A. Ares on
                    // Discord, 9 Nov), inside the same limits
                    if (_prefOVD <= 0) then { _prefOVD = parseNumber format ["%1", ADDON getVariable ["startOVD", "0"]] };
                    if (_prefOVD > 0) then {
                        private _minsetovd = parseNumber format ["%1", ADDON getVariable ["minVD", "500"]];
                        if (_minsetovd == 0) then { _minsetovd = 500 };
                        _ovdNow = (_prefOVD max (_minsetovd min _ovdCap)) min _ovdCap;
                        setObjectViewDistance _ovdNow;
                    };
                    // A respawn puts the view distance back to the player's own video setting (A. Ares on Discord,
                    // 5 Nov; the object view distance and terrain detail are kept). The choice made here or in the
                    // View Settings window (fn_vdist_setViewDistance, fn_vdist_setObjectVD) is put back after each one
                    ALiVE_vdistChoice = [viewDistance, _ovdNow];
                    if (_savedVD > 0 || {_savedOVD > 0} || {_savedTG > 0}) then {
                        ["ALiVE View Distance - the player's saved view settings %1 (view, object, terrain tier; 0 = none) applied inside the module's limits: view %2, object %3, terrain grid %4",
                            [_savedVD, _savedOVD, _savedTG], viewDistance, _ovdNow, getTerrainGrid] call ALiVE_fnc_dump;
                    };
                    [] spawn {
                        waitUntil { sleep 1; !isNull player };
                        if (!isNil "ALiVE_vdistRespawnEH") exitWith {};
                        ALiVE_vdistRespawnEH = player addEventHandler ["Respawn", {
                            [] spawn {
                                // the reset can land a moment after the respawn itself, so it is checked a few times
                                {
                                    uiSleep _x;
                                    ALiVE_vdistChoice params ["_vd", "_ovd"];
                                    if (abs (viewDistance - _vd) > 1) then { setViewDistance _vd };
                                    if (abs ((getObjectViewDistance select 0) - (_ovd min _vd)) > 1) then { setObjectViewDistance (_ovd min _vd) };
                                } forEach [0.5, 1.5, 3];
                            };
                        }];
                    };
                    // ACE's View Distance Limiter is on by default, and on every vehicle change it sets the view
                    // distance for on foot, land or air. Left at 0 ("video settings") it put back the player's own
                    // setting, so a choice made here was lost getting in or out of a vehicle (A. Ares, #1115).
                    // Where ACE's value for that kind of vehicle is 0 the choice is put back after it, under ACE's
                    // limit; a value set in ACE still wins.
                    if (isNil "ALiVE_vdistVehicleEH" && {isClass (configFile >> "CfgPatches" >> "ace_viewdistance")}) then {
                        ALiVE_vdistVehicleEH = true;
                        private _fnc_afterAce = {
                            [{
                                if !(missionNamespace getVariable ["ace_viewdistance_enabled", false]) exitWith {};
                                if (isNil "ALiVE_vdistChoice" || {isNull ACE_player}) exitWith {};
                                private _veh = vehicle ACE_player;
                                private _uav = (missionNamespace getVariable ["ACE_controlledUAV", [objNull]]) param [0, objNull];
                                if (!isNull _uav) then { _veh = _uav };
                                private _setting = switch (true) do {
                                    case (_veh isKindOf "LandVehicle" || {_veh isKindOf "Ship_F"}): { "ace_viewdistance_viewDistanceLandVehicle" };
                                    case (_veh isKindOf "Air"): { "ace_viewdistance_viewDistanceAirVehicle" };
                                    default { "ace_viewdistance_viewDistanceOnFoot" };
                                };
                                if ((missionNamespace getVariable [_setting, 0]) != 0) exitWith {};
                                ALiVE_vdistChoice params ["_vd", "_ovd"];
                                _vd = _vd min (missionNamespace getVariable ["ace_viewdistance_limitViewDistance", _vd]);
                                setViewDistance _vd;
                                // ACE's object view distance: Off keeps the choice made here, a share of the view distance
                                // is worked out again from the new one, and FoV Based is left to ACE
                                private _coefIdx = missionNamespace getVariable ["ace_viewdistance_objectViewDistanceCoeff", 0];
                                switch (true) do {
                                    case (_coefIdx == 0): { setObjectViewDistance (_ovd min _vd) };
                                    case (_coefIdx < 6 && {!isNil "ace_viewdistance_fnc_returnObjectCoeff"}): {
                                        setObjectViewDistance (([_coefIdx] call ace_viewdistance_fnc_returnObjectCoeff) * viewDistance);
                                    };
                                    default {};
                                };
                            }, [], 0.1] call CBA_fnc_waitAndExecute;
                        };
                        ["vehicle", _fnc_afterAce] call CBA_fnc_addPlayerEventHandler;
                        ["ACE_controlledUAV", _fnc_afterAce] call CBA_fnc_addEventHandler;
                    };
/*
                        // Initialise interaction key if undefined
                        if(isNil "SELF_INTERACTION_KEY") then {SELF_INTERACTION_KEY = [221,[false,false,false]];};
                        // if ACE spectator enabled, seto to allow exit
                        if(!isNil "ace_fnc_startSpectator") then {ace_sys_spectator_can_exit_spectator = true;};
                        // initialise main menu
                        [
                                "player",
                                [] call ALiVE_fnc_menuKeys,
                                -9500,
                                [
                                        "call ALIVE_fnc_vdistMenuDef",
                                        "main"
                                ]
                        ] call CBA_fnc_flexiMenu_Add; */
                };

                //End init
                _logic setVariable ["initGlobal", true];

                _logic setVariable ["bis_fnc_initModules_activate",true];

                _result = ADDON;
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

                if(!isDedicated && !isHC) then {
                        // remove main menu
                        [
                                "player",
                                [] call ALiVE_fnc_menuKeys,
                                -9500,
                                [
                                        "call ALIVE_fnc_vdistMenuDef",
                                        ["main", "alive_flexiMenu_rscPopup"]
                                ]
                        ] call CBA_fnc_flexiMenu_Remove;
                };
        };
        default {
                private["_err"];
                _err = format["%1 does not support %2 operation", _logic, _operation];
                ERROR_WITH_TITLE(str _logic,_err);
        };
};

TRACE_1("ALiVE SYS VIEWDISTANCE - output",_result);

if !(isnil "_result") then {
    _result;
};
