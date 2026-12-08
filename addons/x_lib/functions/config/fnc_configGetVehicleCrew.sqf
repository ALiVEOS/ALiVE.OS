#include "\x\alive\addons\x_lib\script_component.hpp"
SCRIPT(configGetVehicleCrew);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_configGetVehicleCrew

Description:
Get vehicle type of the vehicle class

Parameters:
String - vehicle class name
or Array - [vehicle class name, number of crew] for the crew seat by seat

Returns:
String vehicle crew type
or Array - a crew class for each crew position, in the order the crew is seated: driver, gunner,
commander, then the other turrets. A vehicle whose class has ALiVE_crewBySeat = 1 (the ORBAT
Creator's Crew Seat by Seat) gets each turret's own gunnerType; every other position, and every
other vehicle, gets the crew class (#1205)

Examples:
(begin example)
// get vehicle type 
_result = "B_Heli_Light_01_armed_F" call ALIVE_fnc_configGetVehicleCrew;
// a class for each of 3 crew positions
_result = ["B_MBT_01_cannon_F", 3] call ALIVE_fnc_configGetVehicleCrew;
(end)

See Also:

Author:
ARJay
Jman
---------------------------------------------------------------------------- */

private ["_type","_result"];

_type = _this;

// seat by seat (#1205): [class, count] -> a crew class per position
if (_type isEqualType []) exitWith {
    _type params [["_class", "", [""]], ["_count", 0, [0]]];
    if (isNil "ALiVE_configVehicleCrewBySeatCache") then { ALiVE_configVehicleCrewBySeatCache = createHashMap };
    private _key = str [_class, _count];
    if (_key in ALiVE_configVehicleCrewBySeatCache) exitWith { +(ALiVE_configVehicleCrewBySeatCache get _key) };

    private _crew = _class call ALIVE_fnc_configGetVehicleCrew;
    private _list = [];
    for "_i" from 1 to _count do { _list pushBack _crew };
    private _cfg = configFile >> "CfgVehicles" >> _class;
    if (getNumber (_cfg >> "ALiVE_crewBySeat") == 1) then {
        // a turret's gunnerType counts only when this class sets one of its own: a turret left at "As the base
        // vehicle" inherits the base vehicle's gunner, which belongs to another faction, so it gets the crew
        private _parent = inheritsFrom _cfg;
        private _byNames = {
            params ["_root", "_names"];
            private _c = _root;
            { _c = _c >> "Turrets" >> _x } forEach _names;
            _c
        };
        private _seatClass = {
            params ["_names"];
            private _own = getText (([_cfg, _names] call _byNames) >> "gunnerType");
            private _base = if (isNull _parent) then { "" } else { getText (([_parent, _names] call _byNames) >> "gunnerType") };
            if (_own != "" && {_own != _base} && {isClass (configFile >> "CfgVehicles" >> _own)}) then { _own } else { _crew }
        };
        // every turret that takes an AI, by name path, as configGetVehicleEmptyPositions counts them
        private _turrets = [];
        private _walk = {
            params ["_root", "_names"];
            {
                if (getNumber (_x >> "dontCreateAi") != 1) then {
                    private _n = _names + [configName _x];
                    _turrets pushBack [_n, _x];
                    if (isClass (_x >> "Turrets")) then { [_x, _n] call _walk };
                };
            } forEach (configProperties [_root >> "Turrets", "isClass _x", true]);
        };
        [_cfg, []] call _walk;
        private _first = {
            params ["_flag"];
            private _i = _turrets findIf { getNumber ((_x select 1) >> _flag) == 1 && {getNumber ((_x select 1) >> "showAsCargo") == 0} };
            if (_i < 0) then { _crew } else { [(_turrets select _i) select 0] call _seatClass }
        };
        // the seats as the crew is handed them: driver, gunner, commander, then the other turrets, which
        // vehicleMoveIn fills from the last turret path back
        ([_class] call ALIVE_fnc_configGetVehicleEmptyPositions) params [["_drivers", 0], ["_gunners", 0], ["_commanders", 0], ["_others", 0]];
        private _seats = [];
        for "_i" from 1 to _drivers do { _seats pushBack _crew };
        for "_i" from 1 to _gunners do { _seats pushBack (["primaryGunner"] call _first) };
        for "_i" from 1 to _commanders do { _seats pushBack (["primaryObserver"] call _first) };
        private _paths = [_class, true, true, true] call ALIVE_fnc_configGetVehicleTurretPositions;
        if (count _paths == _others) then {
            for "_k" from 1 to _others do {
                // a turret path counts the turret classes in turn; back to a name path through the config
                private _path = _paths select (count _paths - _k);
                private _c = _cfg;
                private _names = [];
                { _c = (_c >> "turrets") select _x; _names pushBack configName _c } forEach _path;
                _seats pushBack ([_names] call _seatClass);
            };
        } else {
            // the two counts disagree, so which man goes where can't be told: those seats keep the crew
            for "_k" from 1 to _others do { _seats pushBack _crew };
        };
        { if (_forEachIndex < _count) then { _list set [_forEachIndex, _x] } } forEach _seats;
        ["ALiVE crew seat by seat: %1 gets %2", _class, _list] call ALiVE_fnc_dump;
    };
    ALiVE_configVehicleCrewBySeatCache set [_key, +_list];
    _list
};

if (isNil "ALiVE_configVehicleCrewCache") then {
    ALiVE_configVehicleCrewCache = createHashMap;
};

if (_type in ALiVE_configVehicleCrewCache) exitWith {
    ALiVE_configVehicleCrewCache get _type
};

_result = getText(configFile >> "CfgVehicles" >> _type >> "crew");

ALiVE_configVehicleCrewCache set [_type, _result];

_result;
