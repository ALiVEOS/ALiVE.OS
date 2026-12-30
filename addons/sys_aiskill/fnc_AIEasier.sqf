#include "\x\alive\addons\sys_aiskill\script_component.hpp"
SCRIPT(AIEasier);

/* ----------------------------------------------------------------------------
Function: ALiVE_fnc_AIEasier

Description:
The "Easier Enemies" settings of the AI Skill module: bullets that spread more, soldiers who take
less damage before they go down (ACE), and medical supplies players can take off them (ACE). They
go to factions in one of the module's skill levels, by default only those hostile to players.

A soldier gets them once, from the machine that runs him: when he is made, when the server sends
the settings or the hostile sides change, and when he moves to another machine. There is no loop
over the soldiers. What is set here stays on that machine and is taken off when he leaves it.
Nothing here changes what soldiers do: no skill, order or AI feature is touched.

Parameters:
String - The operation
Array - Its arguments

Operations:
start - (server) work out what each faction gets from the module's settings and send it out
sides - (server) look at the players' sides, send a refresh when the hostile sides have changed
refresh - go over the soldiers this machine runs once
wanted - [unit] what he should have: [scatter, toughness, supplies, vehicle guns and rockets too], or [] for nothing
scatters - [ammo class] whether Scatter Vehicle Guns and Rockets changes such a shot, remembered for each class:
           0 never, 1 yes, 2 yes unless it is fired steeply (artillery and mortar shells)
apply - [unit] give him that, or take it off
remove - [unit] take off what this machine put on him
supplies - [unit] put the medical supplies in his gear, once in his life

Returns:
wanted - Array, scatters - Number, the others nothing

Author:
Jman
---------------------------------------------------------------------------- */

params [["_operation", "", [""]], ["_args", [], [[]]]];

private _module = missionNamespace getVariable [QUOTE(ADDON), objNull];
private _result = nil;

switch (_operation) do {

    case "start": {
        if (!isServer || {isNull _module}) exitWith {};
        // only "enemies" needs the look at the players' sides; it is started again below
        if (!isNil "ALiVE_easier_pfh") then { [ALiVE_easier_pfh] call CBA_fnc_removePerFrameHandler; ALiVE_easier_pfh = nil };
        // a mission saved before these settings existed has no value for them: it gets the defaults
        private _setting = {
            params ["_name", "_default"];
            private _v = _module getVariable [_name, _default];
            if !(_v isEqualType "") then { _v = str _v };
            if (_v == "") then { _v = _default };
            toLower _v
        };
        private _scatter = ["easierScatter", "level"] call _setting;
        private _tough = ["easierToughness", "level"] call _setting;
        private _supplies = (["easierSupplies", "true"] call _setting) in ["true", "1"];
        private _vehicles = (["easierVehicles", "false"] call _setting) in ["true", "1"];
        private _who = ["easierApplyTo", "enemies"] call _setting;
        private _everyone = _who == "all";

        private _names = [];
        private _values = [];
        {
            _x params ["_key", "_levelScatter", "_levelTough"];
            private _value = [
                if (_scatter == "level") then { _levelScatter } else { (parseNumber _scatter) max 0 },
                if (_tough == "level") then { _levelTough } else { parseNumber _tough },
                _supplies,
                _vehicles
            ];
            {
                // a faction ticked on two levels keeps the later one, as it does for the skills
                private _at = _names find _x;
                if (_at < 0) then { _names pushBack _x; _values pushBack _value } else { _values set [_at, _value] };
            } forEach (if (_who == "nobody") then { [] } else { _module getVariable [_key, []] });
        } forEach [
            ["skillFactionsRecruit", 0.04, 0.7],
            ["skillFactionsRegular", 0.04, 0.7],
            ["skillFactionsVeteran", 0.02, 0.7],
            ["skillFactionsExpert", 0, -1],
            ["customSkillFactions", 0, -1]
        ];
        // a faction that ends up with nothing needs no entry
        private _gets = [[], []];
        {
            _x params ["_scatterOf", "_toughOf", "_suppliesOf"];
            if (_scatterOf > 0 || {_toughOf > 0} || {_suppliesOf}) then {
                (_gets select 0) pushBack (_names select _forEachIndex);
                (_gets select 1) pushBack _x;
            };
        } forEach _values;
        _gets params ["_names", "_values"];

        private _before = (missionNamespace getVariable ["ALiVE_easier_factions", [[]]]) select 0;
        ALiVE_easier_factions = [_names, _values, _everyone];
        publicVariable "ALiVE_easier_factions";
        // nothing to give: whoever had something from an earlier start loses it
        if (_names isEqualTo []) exitWith { if (_before isNotEqualTo []) then { ["ALiVE_easier_refresh", []] call CBA_fnc_globalEvent } };

        ["ALiVE AI Skill: Enemy Aim and Toughness is on for %1 (%2). Each faction's bullet scatter, toughness (-1: unchanged), medical supplies, and whether vehicle guns and rockets scatter too: %3",
            _names, ["enemies of the players", "all factions in a skill level"] select _everyone, _values] call ALiVE_fnc_dump;

        if (_everyone) then {
            ["ALiVE_easier_refresh", []] call CBA_fnc_globalEvent;
        } else {
            ALiVE_easier_pfh = [{ ["sides"] call ALiVE_fnc_AIEasier }, 10] call CBA_fnc_addPerFrameHandler;
            ["sides"] call ALiVE_fnc_AIEasier;
            // started again with other settings: the hostile sides may be the same, the values may not
            ["ALiVE_easier_refresh", []] call CBA_fnc_globalEvent;
        };
    };

    case "sides": {
        if (!isServer) exitWith {};
        private _players = [];
        { if !(_x isKindOf "HeadlessClient_F") then { _players pushBackUnique (side group _x) } } forEach allPlayers;
        // a player who is dead, watching or Zeus only may have no side in the fight and is left out
        _players = _players arrayIntersect [east, west, independent, civilian];
        // with nobody left to look at, the last answer stands
        if (_players isEqualTo []) exitWith {};
        private _hostile = [east, west, independent] select { private _side = _x; _players findIf { _x in [east, west, independent] && {(_side getFriend _x) < 0.6 || {(_x getFriend _side) < 0.6}} } > -1 };
        if (_hostile isEqualTo (missionNamespace getVariable ["ALiVE_easier_hostile", []])) exitWith {};
        ALiVE_easier_hostile = _hostile;
        publicVariable "ALiVE_easier_hostile";
        ["ALiVE_easier_refresh", []] call CBA_fnc_globalEvent;
    };

    case "refresh": {
        { if (local _x) then { ["apply", [_x]] call ALiVE_fnc_AIEasier } } forEach allUnits;
    };

    case "wanted": {
        _args params [["_unit", objNull, [objNull]]];
        _result = [];
        private _all = missionNamespace getVariable ["ALiVE_easier_factions", [[], [], false]];
        _all params ["_names", "_values", "_everyone"];
        if (_names isEqualTo [] || {isNull _unit} || {!local _unit} || {!alive _unit}) exitWith {};
        private _at = _names find (faction _unit);
        if (_at < 0) exitWith {};
        private _side = side group _unit;
        if (_side == civilian || {isPlayer _unit} || {isPlayer leader _unit}) exitWith {};
        // a Zeus is in control of him
        if (!isNull (_unit getVariable ["bis_fnc_moduleRemoteControl_owner", objNull])) exitWith {};
        if (!_everyone && {!(_side in (missionNamespace getVariable ["ALiVE_easier_hostile", []]))}) exitWith {};
        _result = _values select _at;
    };

    case "apply": {
        _args params [["_unit", objNull, [objNull]]];
        private _want = ["wanted", [_unit]] call ALiVE_fnc_AIEasier;
        if (_want isEqualTo []) exitWith { ["remove", [_unit]] call ALiVE_fnc_AIEasier };
        _want params ["_scatter", "_tough", "_supplies", ["_vehicles", false]];

        // [scatter, event handler, the damage limit set here, vehicle guns and rockets too]; on this machine only
        private _has = _unit getVariable ["ALiVE_easier", []];
        if (_has isEqualTo []) then {
            _has = [0, -1, -1, false];
            _unit setVariable ["ALiVE_easier", _has];
        };
        _has set [0, _scatter];
        _has set [3, _vehicles];
        if (_scatter > 0 && {(_has select 1) < 0}) then {
            // kept short and written out here, as it runs for every round he fires. Bullets from his own weapon or a
            // gun on a tripod; with Scatter Vehicle Guns and Rockets also vehicle guns, shells and unguided rockets
            _has set [1, _unit addEventHandler ["FiredMan", {
                private _shot = _this select 6;
                private _unit = _this select 0;
                private _vehicle = _this select 7;
                if !(_shot isKindOf "BulletBase" && {isNull _vehicle || {_vehicle isKindOf "StaticWeapon"}}) exitWith {
                    private _has = _unit getVariable ["ALiVE_easier", []];
                    if !(_has param [3, false]) exitWith {};
                    if (isNull _shot || {!local _unit} || {isPlayer leader _unit}) exitWith {};
                    private _ammo = _this select 4;
                    private _kind = (missionNamespace getVariable ["ALiVE_easier_ammo", createHashMap]) getOrDefaultCall [_ammo, { ["scatters", [_ammo]] call ALiVE_fnc_AIEasier }];
                    if (_kind == 0) exitWith {};
                    private _speed = velocity _shot;
                    // a gun with an artillery computer scatters when it fires straight at something. More than 15 degrees up (0.26)
                    // is a fire mission or a mortar, left alone: over that range it would be hundreds of metres
                    if ((_speed select 2) > 0.26 * vectorMagnitude _speed && {_kind == 2 || {!(_shot isKindOf "BulletBase") && {!isNull _vehicle} && {getNumber (configOf _vehicle >> "artilleryScanner") > 0}}}) exitWith {};
                    private _part = 2 * (_has select 0);
                    private _aside = [_part * (random 1 - 0.5), _part * (random 1 - 0.5), _part * (random 1 - 0.5)];
                    // a rocket is slow as it leaves and its motor pushes it the way it points, so it is turned as well
                    if (_shot isKindOf "RocketBase") then { _shot setVectorDirAndUp [vectorNormalized ((vectorDir _shot) vectorAdd _aside), vectorUp _shot] };
                    _shot setVelocity (_speed vectorAdd (_aside vectorMultiply vectorMagnitude _speed));
                };
                if (_shot isKindOf "BulletBase") then {
                    if (local _unit && {!isPlayer leader _unit}) then {
                        private _speed = velocity _shot;
                        private _off = 2 * ((_unit getVariable ["ALiVE_easier", [0]]) select 0) * vectorMagnitude _speed;
                        _shot setVelocity (_speed vectorAdd [_off * (random 1 - 0.5), _off * (random 1 - 0.5), _off * (random 1 - 0.5)]);
                    };
                };
            }]];
        };

        // one set here for other settings makes room for the new one
        if ((_has select 2) > 0 && {(_has select 2) != _tough}) then {
            if ((_unit getVariable ["ace_medical_damageThreshold", -1]) isEqualTo (_has select 2)) then { _unit setVariable ["ace_medical_damageThreshold", nil] };
            _has set [2, -1];
        };

        // ACE reads the limit on the machine that runs him. One the mission has given him stays, and so does a lower one for all AI
        if (_tough > 0 && {isNil {_unit getVariable "ace_medical_damageThreshold"}} && {isClass (configFile >> "CfgPatches" >> "ace_medical_damage")} && {_tough < (missionNamespace getVariable ["ace_medical_AIDamageThreshold", 1])}) then {
            _unit setVariable ["ace_medical_damageThreshold", _tough];
            _has set [2, _tough];
        };

        // a few seconds later, when his faction or his mod has dressed him
        if (_supplies && {!(_unit getVariable ["ALiVE_easier_supplied", false])} && {isClass (configFile >> "CfgPatches" >> "ace_medical_treatment")}) then {
            [{ ["supplies", [_this]] call ALiVE_fnc_AIEasier }, _unit, 5] call CBA_fnc_waitAndExecute;
        };
    };

    case "scatters": {
        _args params [["_ammo", "", [""]]];
        private _cfg = configFile >> "CfgAmmo" >> _ammo;
        private _has = { getNumber (_cfg >> _this) > 0 };
        private _sim = toLower getText (_cfg >> "simulation");
        private _can = (["BulletBase", "ShellBase", "RocketBase"] findIf { _ammo isKindOf [_x, configFile >> "CfgAmmo"] }) > -1
            // smoke launchers and flares are bullets to the game
            && {_sim in ["shotbullet", "shotshell", "shotrocket", "shotmissile", "shotsubmunitions", "shotspread"]}
            // some guided missiles are made from the unguided rockets: anything that steers, by the game or by ACE. Bullets and
            // shells can't steer, and most of them have a lock value as well: it says what the AI may fire them at
            && {_sim in ["shotbullet", "shotshell"] || {!("maneuvrability" call _has && {["irLock", "airLock", "laserLock", "nvLock", "manualControl", "weaponLockSystem"] findIf { _x call _has } > -1})}}
            && {getNumber (_cfg >> "ace_missileguidance" >> "enabled") != 1};
        _result = [0, [1, 2] select ("artilleryLock" call _has)] select _can;
        if (isNil "ALiVE_easier_ammo") then { ALiVE_easier_ammo = createHashMap };
        ALiVE_easier_ammo set [_ammo, _result];
    };

    case "remove": {
        _args params [["_unit", objNull, [objNull]]];
        private _has = _unit getVariable ["ALiVE_easier", []];
        if (_has isEqualTo []) exitWith {};
        _has params ["", "_eh", "_limit"];
        if (_eh >= 0) then { _unit removeEventHandler ["FiredMan", _eh] };
        // only the limit set here: the mission may have given him another one since
        if (_limit > 0 && {(_unit getVariable ["ace_medical_damageThreshold", -1]) isEqualTo _limit}) then { _unit setVariable ["ace_medical_damageThreshold", nil] };
        _unit setVariable ["ALiVE_easier", nil];
    };

    case "supplies": {
        _args params [["_unit", objNull, [objNull]]];
        // looked at again: in between he may have died, moved to another machine or joined a player
        if (_unit getVariable ["ALiVE_easier_supplied", false]) exitWith {};
        private _want = ["wanted", [_unit]] call ALiVE_fnc_AIEasier;
        if !(_want param [2, false]) exitWith {};
        // known on every machine, so he isn't filled a second time after a move
        _unit setVariable ["ALiVE_easier_supplied", true, true];
        private _medic = _unit getUnitTrait "Medic";
        private _items = [["ACE_fieldDressing", 3], ["ACE_elasticBandage", 2], ["ACE_tourniquet", 1], ["ACE_morphine", 1], ["ACE_epinephrine", 1], ["ACE_splint", 1]];
        if (_medic) then { _items = (_items apply { [_x select 0, 3 * (_x select 1)] }) + [["ACE_salineIV_500", 3]] };
        {
            _x params ["_item", "_number"];
            // only what fits, so nothing he carries is lost
            if (isClass (configFile >> "CfgWeapons" >> _item)) then {
                for "_i" from 1 to _number do { if (_unit canAdd _item) then { _unit addItem _item } };
            };
        } forEach _items;
    };
};

if (isNil "_result") exitWith {};
_result
