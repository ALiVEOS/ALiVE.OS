#include "\x\alive\addons\x_lib\script_component.hpp"
SCRIPT(initFindVehicleTypeCache);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_initFindVehicleTypeCache

Description:
Adds one or more factions to the index used by ALIVE_fnc_findVehicleType.
Factions already present are skipped. Only matching CfgVehicles classes and
mission-group overrides are retained.

Parameters:
String or Array - faction class name(s)

Returns:
Boolean - true

Author:
SpyderBlack723
Jman
---------------------------------------------------------------------------- */

params [
    ["_factions", [], ["", []]]
];

if (_factions isEqualType "") then {
    _factions = [_factions];
};

if (isNil "ALiVE_findVehicleTypeFactionIndex") then { ALiVE_findVehicleTypeFactionIndex = createHashMap };
if (isNil "ALiVE_findVehicleTypeClassMetadata") then { ALiVE_findVehicleTypeClassMetadata = createHashMap };
if (isNil "ALiVE_findVehicleTypeCache") then { ALiVE_findVehicleTypeCache = createHashMap };
if (isNil "ALiVE_findVehicleTypeMissionFactionUnitsCache") then { ALiVE_findVehicleTypeMissionFactionUnitsCache = createHashMap };
if (isNil "ALiVE_findVehicleTypeArmedCache") then { ALiVE_findVehicleTypeArmedCache = createHashMap };
if (isNil "ALiVE_findVehicleTypeCachedFactions") then { ALiVE_findVehicleTypeCachedFactions = createHashMap };

private _normalizedFactions = [];
{
    if (_x isEqualType "") then {
        private _faction = trim _x;
        if (_faction != "" && {_faction != "NONE"}) then {
            _normalizedFactions pushBackUnique _faction;
        };
    } else {
        if (_x isEqualType []) then {
            {
                if (_x isEqualType "") then {
                    private _faction = trim _x;
                    if (_faction != "" && {_faction != "NONE"}) then {
                        _normalizedFactions pushBackUnique _faction;
                    };
                };
            } forEach _x;
        };
    };
} forEach _factions;

private _missingFactions = _normalizedFactions select {!(_x in ALiVE_findVehicleTypeCachedFactions)};
if (_missingFactions isEqualTo []) exitWith {true};

{
    ALiVE_findVehicleTypeFactionIndex set [_x, []];
} forEach _missingFactions;

private _cfgVehicles = configFile >> "CfgVehicles";
private _nonConfigs = ["StaticWeapon","CruiseMissile1","CruiseMissile2","Chukar_EP1","Chukar","Chukar_AllwaysEnemy_EP1"];
private _nonSims = ["parachute","house"];
// one-way strike drones from add-ons (the commanders' Strike Drones find theirs themselves), and those made for players to
// place and fly: neither is an ordinary aircraft. Read here when a list is wanted before the static data is in, as what is
// left out of the index is settled when a faction is added to it
if (isNil "ALiVE_findVehicleTypeLeftOut") then {
    // in one go, and whatever the static data has already made is left as it was
    isNil {
        private _early = isNil "ALiVE_strikeDroneRefused";
        private _types = missionNamespace getVariable "ALiVE_strikeDroneTypes";
        if (_early) then { call compile preprocessFileLineNumbers "\x\alive\addons\main\static\StrikeDrones.hpp" };
        ALiVE_findVehicleTypeLeftOut = (ALiVE_strikeDroneRefused + keys ALiVE_strikeDroneTypes) select {isClass (_cfgVehicles >> _x)};
        if (_early) then { ALiVE_strikeDroneRefused = nil; ALiVE_strikeDroneTypes = if (isNil "_types") then { nil } else { _types } };
        // Hatchet's H-60s from 0.8.0 fly on HeliSim, which an AI crew can't use: they never leave the ground. Older
        // versions have no HeliSim class and stay in (#1361)
        if (isClass (_cfgVehicles >> "hct_H60_base" >> "BMKHS_HeliSim")) then { ALiVE_findVehicleTypeLeftOut pushBack "hct_H60_base" };
    };
};
_nonConfigs append ALiVE_findVehicleTypeLeftOut;

private _cacheClass = {
    params ["_class", "_faction"];

    if !(_class in ALiVE_findVehicleTypeClassMetadata) then {
        private _entry = configFile >> "CfgVehicles" >> _class;
        if (!isClass _entry) exitWith {false};
        if (getText (_entry >> "simulation") in _nonSims) exitWith {false};
        if ((_nonConfigs findIf {_class isKindOf _x}) != -1) exitWith {false};

        ALiVE_findVehicleTypeClassMetadata set [_class, [
            getNumber (_entry >> "scope"),
            getNumber (_entry >> "TransportSoldier")
        ]];
    };

    private _classes = ALiVE_findVehicleTypeFactionIndex get _faction;
    _classes pushBackUnique _class;
    ALiVE_findVehicleTypeFactionIndex set [_faction, _classes];
    true
};

// One walk of CfgVehicles lists every class under its faction, kept for the mission. Each module asks for
// its own factions, so walking the whole config once per new faction set cost several full walks at setup.
// Run unscheduled so the walk finishes in one go instead of being spread over many scheduler slices.
if (isNil "ALiVE_findVehicleTypeConfigFactionClasses") then {
    isNil {
        if (isNil "ALiVE_findVehicleTypeConfigFactionClasses") then {
            private _byFaction = createHashMap;
            for "_i" from 1 to (count _cfgVehicles - 1) do {
                private _entry = _cfgVehicles select _i;

                if (isClass _entry) then {
                    private _faction = getText (_entry >> "faction");
                    if (_faction != "") then {
                        private _list = _byFaction get _faction;
                        if (isNil "_list") then {
                            _list = [];
                            _byFaction set [_faction, _list];
                        };
                        _list pushBack (configName _entry);
                    };
                };
            };
            ALiVE_findVehicleTypeConfigFactionClasses = _byFaction;
        };
    };
};

{
    private _faction = _x;
    {
        [_x, _faction] call _cacheClass;
    } forEach (ALiVE_findVehicleTypeConfigFactionClasses getOrDefault [_faction, []]);
} forEach _missingFactions;

{
    private _faction = _x;
    private _missionUnits = [];

    if (isClass (missionConfigFile >> "CfgFactionClasses" >> _faction)) then {
        _missionUnits = _faction call ALiVE_fnc_configGetFactionUnitsByGroups;
        {
            [_x, _faction] call _cacheClass;
        } forEach _missionUnits;
    };

    ALiVE_findVehicleTypeMissionFactionUnitsCache set [_faction, _missionUnits];
    ALiVE_findVehicleTypeCachedFactions set [_faction, true];
} forEach _missingFactions;

true
