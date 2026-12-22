/* ----------------------------------------------------------------------------
Function: ALIVE_sys_stat_fnc_unitKilledEH
Description:
Handles a unit killed event for all vehicles, aircraft etc. Is defined using XEH in the config of the sys_stat module. Sends the information to the ALIVE website as a "kill" record, and posts the chat kill feed when the Data module has it switched on

Parameters:
Object - the unit that was killed
Object- the unit that was the killer

Returns:
Nothing

Attributes:
None

Parameters:
_this select 0: OBJECT - unit killed
_this select 1: OBJECT - unit killer


Examples:
(begin example)
class Extended_Killed_Eventhandlers
{
    class LANDVEHICLE
    {
        class alive_sys_stat
        {
            killed = "_this call alive_sys_stat_fnc_unitKilledEH";
        };
    };
};
(end)

See Also:
- <ALIVE_sys_stat_fnc_firedEH>
- <ALIVE_sys_stat_fnc_incomingMissileEH>
- <ALIVE_sys_stat_fnc_handleDamageEH>

Author:
Tupolov
Jman
---------------------------------------------------------------------------- */
// MAIN
#define DEBUG_MODE_FULL

// Given ACE issue, may want to change this mechanism so that we just record last damage to the unit killed.

#include "script_component.hpp"

// The chat kill feed needs nothing but chat, so it runs whether or not statistics are on.
// Statistics only ever go to the War Room and are switched off whenever it can't be reached,
// so a feed that waited for them never ran. Statistics are sent only once they've started,
// as the player group lookup below throws before the statistics start-up has run.
private _killFeed = if (isNil QMOD(sys_data)) then {"None"} else {MOD(sys_data) getvariable ["killFeed","None"]};
private _stats = GVAR(ENABLED) && {!isNil QGVAR(groupTag)};

if (_stats || {_killFeed != "None"}) then {
    private ["_sideKilled","_sideKiller","_killedtype","_killerweapon","_killertype","_distance","_datetime","_factionKiller","_factionKilled","_data","_killedPos","_killerPos","_server","_realtime","_killer","_killed","_killedVehicleClass","_killerVehicleClass","_aceKilled"];

    // Set Data
    _killed = _this select 0;
    _killer = _this select 1;
    // The unit that actually fired, when the game names one. A player gunning under an AI commander is the
    // instigator while the killer reads as the vehicle's AI commander, so the gunner got no Kill Shot.
    private _instigator = _this param [2, objNull];
    if (!isNull _instigator && {_instigator != _killed} && {isPlayer _instigator}) then { _killer = _instigator };

    // ["KILLED: %1",_this] call ALiVE_fnc_dump;

    _aceKilled = false;

    if (isNull _killer || _killed == _killer) then {
        // Check for ACE last damage else return killed.
        _killer = _killed getVariable ["ace_medical_lastDamageSource", _killed];

        if (_killer != _killed) then {
            _aceKilled = true;
            // ["ACE KILLED: %1 - %2", _killer, _this] call ALiVE_fnc_dump;
        };
    };

    // A vehicle with no killer that was hit in the last 60 s was brought down by whoever hit it (a missile
    // that sent a helicopter into the ground), not wrecked by itself. No recent hit: a real crash, left as one.
    if (_killer == _killed && {!(_killed isKindOf "Man")}) then {
        (_killed getVariable [QGVAR(lastHitBy), []]) params [["_hitBy", objNull], ["_hitTime", -1]];
        if (!isNull _hitBy && {time - _hitTime <= 60}) then { _killer = _hitBy };
    };

    // Struck by an ALiVE FPV drone in the last 5 minutes and killed by nobody, by himself or by his own vehicle
    // (the wreck the drone left burning or blowing up): the drone killed him. Recorded "Run over (GAZ-233114)",
    // friendly fire, before
    (_killed getVariable ["ALiVE_IED_fpvHit", []]) params [["_fpvDrone", objNull], ["_fpvTime", -1]];
    if (!isNull _fpvDrone && {serverTime - _fpvTime <= 300}
        && {isNull _killer || {_killer == _killed} || {_killer == objectParent _killed} || {_killer == vehicle _killed} || {!(_killer isKindOf "Man") && {(_killer getVariable ["ALiVE_IED_fpvHit", []]) isNotEqualTo []}}}) then {
        _killer = _fpvDrone;
        _aceKilled = false;
    };

    // A drone's AI crew (what lets a drone fly; its player only borrows it) is no soldier, and a drone wrecked by
    // its own side, a kamikaze drone's strike or its own crash, is spent, not lost. The game names the player
    // flying it as the killer of both, so a player's kamikaze drone read as him killing his own side (AshTray,
    // 24 Nov). Neither is recorded or announced; a drone the enemy brings down still is
    private _uavSpent = if (_killed isKindOf "Man") then {
        _killed isKindOf "UAV_AI_base_F" || {!isPlayer _killed && {unitIsUAV (objectParent _killed)}}
    } else {
        unitIsUAV _killed && {_killer == _killed || {(side group _killer) == (_killed getVariable ["ALiVE_strikeDroneSide", [east, west, independent, civilian] param [getNumber (configOf _killed >> "side"), civilian]])}}
    };
    if (_uavSpent) exitWith {};

    // if killed is a player or a vehicle then record, if killer is player or player in a vehicle
    if ( (_killed == player) || !(_killed iskindof "Man") || (isPlayer _killer) ) then {

        private _message = "";

        //["Unit Killed: vehicle: %1, killed: %2, killer: %3, killerunit: %4 (%5)", typeof vehicle _killed, typeof _killed, typeof _killer, _killer, isPlayer _killer] call ALiVE_fnc_dump;

        _sideKilled = side (group _killed); // group side is more reliable
        _sideKiller = side (group _killer);

        _factionKiller = getText (((faction _killer) call ALiVE_fnc_configGetFactionClass) >> "displayName");
        _factionKilled = getText (((faction _killed) call ALiVE_fnc_configGetFactionClass) >> "displayName");

        _killedtype = getText (configFile >> "cfgVehicles" >> (typeof _killed) >> "displayName");
        _killertype = getText (configFile >> "cfgVehicles" >> (typeof _killer) >> "displayName");
        _killerCfg = typeOf _killer;
        _killedCfg = typeOf _killed;

        switch (true) do {
            case (_killed isKindof "LandVehicle"): {_killedVehicleClass = "Vehicle";};
            case (_killed isKindof "Air"): {_killedVehicleClass = "Aircraft";};
            case (_killed isKindof "Ship"): {_killedVehicleClass = "Ship";};
            case (_killed isKindof "Man"): {_killedVehicleClass = "Infantry";};
            default {_killedVehicleClass = "Other";};
        };

        switch (true) do {
            case (_killer isKindof "LandVehicle")  : {    _killerVehicleClass = "Vehicle";};
            case (_killer isKindof "Air") : {    _killerVehicleClass = "Aircraft";};
            case (_killer isKindof "Ship") : {    _killerVehicleClass = "Ship";};
            case (_killer isKindof "Man") : {    _killerVehicleClass = "Infantry";};
            default {_killerVehicleClass = "Other";};
        };

        _killerweapon = getText (configFile >> "cfgWeapons" >> (currentweapon _killer) >> "displayName");
        _killerweaponType = currentweapon _killer;

        // A man on foot holding no weapon (an ACE player who has put his away, or a kill credited
        // after he did) is given the last weapon he fired, rather than UNKNOWN
        if (_killerweaponType == "" && {_killer isKindOf "Man"} && {vehicle _killer == _killer}) then {
            (_killer getVariable [QGVAR(lastWeapon), []]) params [["_lastType", ""], ["_lastName", ""]];
            if (_lastType != "") then {
                _killerweaponType = _lastType;
                _killerweapon = _lastName;
            };
        };

        // A man on foot whose own grenade or charge went off near the dead within the last 5 s killed with that
        // (2D: the blast is kept above sea level, the dead above the ground),
        // not with the rifle he holds now (the blast is kept on him by the fired handler)
        if (_killer isKindOf "Man" && {vehicle _killer == _killer}) then {
            (_killer getVariable [QGVAR(lastBlast), []]) params [["_bType", ""], ["_bName", ""], ["_bTime", -1], ["_bPos", [0,0,0]]];
            if (_bType != "" && {(serverTime - _bTime) < 5} && {(_killed distance2D _bPos) < 50}) then {
                _killerweaponType = _bType;
                _killerweapon = _bName;
            };
        };

        // A car's only "weapon" is its horn, so a kill by a vehicle with no gun (a driver running someone
        // down, or a kill the game credits to the driver) read "Horn (GAZ-233011)". Those are recorded as
        // "Run over (vehicle)" instead, and still count as kills.
        private _isHorn = { _this != "" && {_this isKindOf ["CarHorn", configFile >> "CfgWeapons"] || {"horn" in toLower _this}} };
        private _runOver = {
            _killerweapon = format ["Run over (%1)", getText (configFile >> "cfgVehicles" >> (typeOf _this) >> "displayName")];
            _killerweaponType = typeOf _this;
        };
        // A vehicle the game names as its own killer (it crashed, or was wrecked with nobody to blame) has no
        // killer: it was read as a gunless vehicle and recorded "Run over (CH-47F)" for a helicopter that crashed
        private _selfWrecked = !(_killed isKindOf "Man") && {_killer == _killed};
        if (_selfWrecked) then { _killerweapon = ""; _killerweaponType = "" };
        // no killer at all (ACE kept a null last damage source): no vehicle to name, so not a run-over
        if (!isNull _killer && {!_selfWrecked} && {!(_killer isKindof "Man")}) then {
                _killerweapon = _killerweapon + format[" (%1)", getText (configFile >> "cfgVehicles" >> (typeof (vehicle _killer)) >> "displayName")];
                if ((currentWeapon _killer) isEqualTo "" || {(currentWeapon _killer) call _isHorn}) then { (vehicle _killer) call _runOver };
        };
        // a man firing from a vehicle used the vehicle's weapon, not the one he carries
        if ((_killer isKindof "Man") && {vehicle _killer != _killer}) then {
            private _veh = vehicle _killer;
            // His seat from the crew list (a unit moved in by script has no assigned role): the driver uses the
            // vehicle's own weapon, a turret its gun, and a passenger, or one firing from a seat (FFV), his own.
            private _seat = (fullCrew _veh) select { (_x select 0) == _killer } param [0, []];
            private _isDriver = (_seat param [1, ""]) == "driver";
            private _turret = if (_seat param [4, false]) then { [] } else { _seat param [3, []] };
            private _w = switch (true) do {
                case _isDriver: { currentWeapon _veh };
                case (_turret isNotEqualTo []): { _veh currentWeaponTurret _turret };
                default { "" };
            };
            // the driver of a vehicle with no gun, or anyone whose weapon is its horn
            if ((_w call _isHorn) || {_w == "" && {_isDriver}}) exitWith { _veh call _runOver };
            if (_w != "") then {
                _killerweapon = getText (configFile >> "cfgWeapons" >> _w >> "displayName") + format [" (%1)", getText (configFile >> "cfgVehicles" >> (typeOf _veh) >> "displayName")];
                _killerweaponType = _w;
            };
        };

        // An ALiVE FPV drone's strike: the blast is credited to the drone and its pilot, which carry no weapon,
        // so it read "Run over (Crocus AP)". Recorded as the drone's warhead instead
        if (!isNull _killer && {(vehicle _killer) getVariable ["ALiVE_IED_fpvStrike", false]}) then {
            // (a commander's one-way strike drones are credited the same way, #1328)
            _killerweapon = format [["FPV drone strike (%1)", "Strike drone (%1)"] select (!isNil { (vehicle _killer) getVariable "ALiVE_strikeDroneSide" }), getText (configFile >> "cfgVehicles" >> (typeOf (vehicle _killer)) >> "displayName")];
            _killerweaponType = typeOf (vehicle _killer);
        };
        // A dropper drone's grenade is credited the same way. Checked after the strike: a dropper back home is marked
        // as a strike too while it is kept for a late death, and it never dives on its target
        private _droneGrenade = !isNull _killer && {(vehicle _killer) getVariable ["ALiVE_IED_fpvDropper", false]};
        if (_droneGrenade) then {
            _killerweapon = format ["Drone grenade (%1)", getText (configFile >> "cfgVehicles" >> (typeOf (vehicle _killer)) >> "displayName")];
            _killerweaponType = typeOf (vehicle _killer);
        };

        // the kinds the War Room draws: what did it, what the killer was in (or "man"), and what died
        private _weaponKind = switch (true) do {
            case _droneGrenade: {"grenade"};
            case ((vehicle _killer) getVariable ["ALiVE_IED_fpvStrike", false]): {"explosive"};
            case _selfWrecked: {"none"};
            case ((_killerweapon find "Run over (") == 0): {"runover"};
            default {_killerweaponType call GVAR(fnc_weaponKind)};
        };
        private _killerKind = (vehicle _killer) call GVAR(fnc_vehicleKind);
        private _killedKind = _killed call GVAR(fnc_vehicleKind);

        // Whether a man was shot in the head (the War Room's death panel shows it). Read from his head as he
        // dies, and only for a firearm, since a blast hurts the head as well: the game's head hit points, or
        // with ACE medical, which keeps its own, the head being his worst-hurt part.
        private _headshot = false;
        if (_killed isKindOf "Man" && {_weaponKind in ["rifle", "sniper", "pistol", "smg", "shotgun", "mg"]}) then {
            private _parts = _killed getVariable ["ace_medical_bodyPartDamage", []];
            _headshot = if (_parts isNotEqualTo []) then {
                (_parts select 0) > 0 && {(_parts select 0) >= selectMax _parts}
            } else {
                (getAllHitPointsDamage _killed) params [["_names", []], "", ["_damage", []]];
                private _head = 0;
                { if ((toLower _x) in ["hithead", "hitface", "hitneck"]) then { _head = _head max (_damage param [_forEachIndex, 0]) } } forEach _names;
                _head >= 0.9
            };
        };

        if (_killerweapon == "") then {
            _killerweapon = "UNKNOWN";
            _killerweaponType = "UNKNOWN";
        };

        // The distance is the shot's, not where the two are when the victim dies. Measured at the moment of death
        // it gave rifle kills of 8 and 11 km (the victim bled out with the killer back at base), 153 km (a wreck
        // thrown 153 km up) and a killer at [0,0]. So: from where the killer stood to where the victim was at the
        // killer's last hit on it, noted within the last 5 minutes. With no such note (the game doesn't always
        // give a Hit for the shot that kills), where the two are now, if the killer is alive and not at the map's
        // corner. Either way a distance past what the weapon can do is not sent: 0, as for no killer at all
        _distance = 0;
        if (!isNull _killer && {_killer != _killed}) then {
            (_killed getVariable [QGVAR(lastHitBy), []]) params [["_hitBy", objNull], ["_hitTime", -1], ["_fromASL", []], ["_atASL", []]];
            if (_fromASL isNotEqualTo [] && {!isNull _hitBy} && {_hitBy == _killer || {vehicle _hitBy == vehicle _killer}} && {time - _hitTime <= 300}) then {
                if ((_fromASL distance2D [0,0]) > 1) then { _distance = ceil (_fromASL distance _atASL) };
            } else {
                if (alive _killer && {((getPosASL _killer) distance2D [0,0]) > 1}) then { _distance = ceil (_killed distance _killer) };
            };
            private _reach = [["pistol", 300], ["smg", 500], ["shotgun", 300], ["grenade", 200], ["rifle", 1500], ["mg", 2500], ["sniper", 3500], ["runover", 50],
                ["launcher", 6000], ["cannon", 10000]] select { (_x select 0) == _weaponKind };
            if (_distance > ((_reach param [0, ["", 40000]]) select 1)) then { _distance = 0 };
        };
        // the messages leave the distance out when there's none to give
        private _fromText = if (_distance > 0) then { format [" from %1m", _distance] } else { "" };

        _killerPos = mapgridposition _killer;
        _killerGeoPos = position _killer;

        _killedPos = mapgridposition _killed;
        _killedGeoPos = position _killed;

        // Log data
        _data = [ ["Event","Kill"] , ["KilledSide",_sideKilled] , ["Killedfaction",_factionKilled] , ["KilledType", _killedType] , ["KilledClass",_killedVehicleClass] , ["KilledPos",_killedPos] , ["KilledGeoPos",_killedGeoPos] ,  ["KillerSide",_sideKiller] , ["Killerfaction",_factionKiller] , ["KillerType",_killerType] , ["KillerClass",_killerVehicleClass] , ["KillerPos",_killerPos] , ["KillerGeoPos",_killerGeoPos] , ["Weapon",_killerweapon] , ["WeaponType",_killerweaponType] , ["WeaponKind",_weaponKind] , ["KillerKind",_killerKind] , ["KilledKind",_killedKind] , ["Distance",_distance] , ["Killed",_killed] , ["Killer",_killer], ["KillerConfig",_killerCfg], ["KilledConfig",_killedCfg], ["headshot",_headshot]  ];

        if (player == _killed) exitWith { // Player was killed

            if (_killer == _killed) then { // Suicide?
                _data = _data + [["suicide",true]];

                _message = format ["Damn! %1 accidentally killed themselves with a %2!", name _killer, _killerweapon];
            };

            if (_message == "") then {
                _message = format ["Man Down! %1 was killed by a %2 with a %3%4.", name _killed, _killertype, _killerweapon, _fromText];
            };

            if (_killFeed != "None") then {
                _radioBroadcast = [_killed,_message,_killFeed,_sideKilled,false,false,false,false,"PAPA_BEAR",false,false,true];
                [str(_sideKilled),_radioBroadcast] call ALIVE_fnc_radioBroadcastToSide;
            };

            // A player killed by a player: the handler runs only where the dead player is local,
            // so the killer's Kill Shot is posted from here or it is never posted at all.
            if (isPlayer _killer && {_killer != _killed} && {_killFeed != "None"}) then {
                private _shot = format ["Kill Shot! A %1 was killed by %2 with a %3%4.", _killedtype, name _killer, _killerweapon, _fromText];
                [str(_sideKiller),[_killer,_shot,_killFeed,_sideKiller,false,false,false,false,"PAPA_BEAR",false,false,true]] call ALIVE_fnc_radioBroadcastToSide;
            };

            if (_stats) then {
                // The vehicle he died in, read now: the War Room took it from where he was when the kill was
                // shown, so a player who had respawned into a tank read as killed in that tank. Empty on foot.
                private _inVeh = objectParent _killed;
                _data = _data + [ ["Death","true"] , ["Player",getplayeruid _killed], ["PlayerName",name _killed], ["playerGroup", [_killed] call ALiVE_fnc_getPlayerGroup], ["KilledVehicle", if (isNull _inVeh) then {""} else {typeOf _inVeh}] ];
                // Send data to server to be written to DB
                GVAR(UPDATE_EVENTS) = _data;
                publicVariableServer QGVAR(UPDATE_EVENTS);
            };
        };

        if (!(_killed iskindof "Man") && (_killedPos != "000000") && (_killedPos != "000999") && (_killedPos != "999000") && (_killedPos != "999999")  ) then { // vehicle was killed

            private _byPlayer = isPlayer _killer || isPlayer (gunner _killer) || isPlayer (driver _killer);
            // a player wrecking the vehicle they're in isn't announced as having destroyed it "from 0m"
            if (_killer == _killed || {vehicle _killer == _killed}) then { _byPlayer = false };

            if (_byPlayer && {_killFeed != "None"}) then {
                _message = format ["Vehicle destroyed! %1 was destroyed by %2 with a %3%4!", _killedtype, name _killer, _killerweapon, _fromText];
                _radioBroadcast = [_killer,_message,_killFeed,_sideKiller,false,false,false,false,"PAPA_BEAR",false,false,true];
                [str(_sideKiller),_radioBroadcast] call ALIVE_fnc_radioBroadcastToSide;
            };

            if (_stats) then {
                if (_byPlayer) then {
                    _data = _data + [["Player",getplayeruid _killer] , ["PlayerName",name _killer], ["playerGroup", [_killer] call ALiVE_fnc_getPlayerGroup] ];
                };
                // Send data to server to be written to DB
                GVAR(UPDATE_EVENTS) = _data;
                publicVariableServer QGVAR(UPDATE_EVENTS);
            };
        };

        if (isPlayer _killer && (_killer != _killed) && (_killed iskindof "Man")) then { // Player was killer

            if (_killFeed != "None") then {
                _message = format ["Kill Shot! A %1 was killed by %2 with a %3%4.", _killedtype, name _killer, _killerweapon, _fromText];
                _radioBroadcast = [_killer,_message,_killFeed,_sideKiller,false,false,false,false,"PAPA_BEAR",false,false,true];
                [str(_sideKiller),_radioBroadcast] call ALIVE_fnc_radioBroadcastToSide;
            };

            if (_stats) then {
                // Check to see if player is in a vehicle and firing the weapon
                _data = _data + [ ["Player",getplayeruid _killer] , ["PlayerName",name _killer], ["playerGroup", [_killer] call ALiVE_fnc_getPlayerGroup] ];
                // Send data to server to be written to DB
                GVAR(UPDATE_EVENTS) = _data;
                publicVariableServer QGVAR(UPDATE_EVENTS);
            };

        };

    };
};
// ====================================================================================