#include "\x\alive\addons\sys_profile\script_component.hpp"
SCRIPT(createProfilesFromUnitsRuntime);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_createProfilesFromUnitsRuntime

Description:
Create profiles for all units on the map that don't have profiles

Parameters:

Returns:
Array - [
    ARRAY of created group profiles,
    ARRAY of created vehicle profiles
]

Examples:
(begin example)
// get profiles from all map placed units
[] call ALIVE_fnc_createProfilesFromUnitsRuntime;
(end)

See Also:

Author:
Highhead
Jman
---------------------------------------------------------------------------- */

private ["_entityCount","_vehicleCount",
"_group","_leader","_units","_ignore","_inVehicle","_unitClasses","_positions","_ranks","_damages",
"_vehicle","_entityID","_profileEntity","_profileWaypoint","_vehicleID","_profileVehicle","_profileVehicleAssignments",
"_assignments","_vehicleAssignments","_vehicleClass","_vehicleKind","_position","_waypoints","_unitBlackist",
"_vehicleBlacklist","_unitBlacklisted","_initCommand","_deleteEntityCount","_deleteVehicleCount",
"_createdGroupProfiles","_createdVehicleProfiles"];

if (isnil "_this") then {_this = []};

params [
    ["_debug", false, [true]],
    ["_groups", allGroups, [[]]],
    ["_vehicles", vehicles, [[]]]
];

_entityCount = 0;
_vehicleCount = 0;
_createdGroupProfiles = [];
_createdVehicleProfiles = [];

_unitBlackist = ["O_UAV_AI","B_UAV_AI"];
_vehicleBlacklist = ["O_UAV_02_F","O_UAV_02_CAS_F","O_UAV_01_F","O_UGV_01_F","O_UGV_01_rcws_F","B_UAV_01_F","B_UAV_02_F","B_UAV_02_CAS_F","B_UGV_01_F","B_UGV_01_rcws_F"];

// Add-on drones made for players to place and fly (the list is with the strike drones): left real, with their crew
private _playerDrones = (missionNamespace getVariable ["ALiVE_strikeDroneRefused", []]) select {isClass (configFile >> "CfgVehicles" >> _x)};
if (_playerDrones isNotEqualTo []) then {
    private _look = +_vehicles;
    { { if (vehicle _x != _x) then { _look pushBackUnique (vehicle _x) } } forEach (units _x) } forEach _groups;
    {
        private _drone = _x;
        if ((_playerDrones findIf {_drone isKindOf _x}) >= 0) then {
            _drone setVariable ["ALIVE_profileIgnore", true];
            // its crew's group, and whatever else that group rides in, or that would be taken from under them
            {
                private _g = group _x;
                if (!isNull _g && {((units _g) findIf {isPlayer _x}) < 0}) then {
                    _g setVariable ["ALIVE_profileIgnore", true];
                    { if (vehicle _x != _x) then { (vehicle _x) setVariable ["ALIVE_profileIgnore", true] } } forEach (units _g);
                };
            } forEach (crew _drone);
        };
    } forEach _look;
};

// DEBUG -------------------------------------------------------------------------------------
if(_debug) then {
    ["----------------------------------------------------------------------------------------"] call ALIVE_fnc_dump;
    ["Create profiles from map groups runtime"] call ALiVE_fnc_dump;
    [true] call ALIVE_fnc_timer;
};
// DEBUG -------------------------------------------------------------------------------------

{
    _group = _x;
    _leader = leader _group;
    _units = units _group;

    //["CPR profileID: %1 isPlayer: %2 isIgnored: %3", _leader getVariable ["profileID",""], !(isPlayer _leader), _group getVariable ["ALIVE_profileIgnore", false]] call ALIVE_fnc_dump;

    if(
        (_leader getVariable ["profileID",""] == "")
        && (_leader getVariable ["agentID",""] == "")
        && !(isPlayer _leader)
        && !(isNull _leader)
        && !(str(side group _leader) == "LOGIC")
        && !(_group getVariable ["ALIVE_Convoy",false])
        && !(_group getVariable ["ALIVE_profileIgnore", false])
        ) then {

        _unitClasses = [];
        _positions = [];
        _ranks = [];
        _damages = [];

        _unitBlacklisted = false;
        {
            if((typeOf _x) in _unitBlackist) then {
                _unitBlacklisted = true;
            };
            _unitClasses pushback (typeOf _x);
            _positions pushback (getPosATL _x);
            _ranks pushback (rank _x);
            _damages pushback (getDammage _x);
        } foreach (_units);

        // The marks the clean-up further down looks at, on every vehicle the group rides in: looked at there only, the
        // group and its vehicle stayed in the world and were profiled as well, a second copy of both. And a player
        // riding along: the vehicle was deleted from under the player.
        if ((_units findIf {
            !isNull objectParent _x && {
                private _in = vehicle _x;
                _in getVariable ["ALIVE_CombatSupport", false]
                || {_in getVariable ["ALIVE_profileIgnore", false]}
                || {((crew _in) findIf {isPlayer _x}) > -1}
            }
        }) > -1) then {
            _unitBlacklisted = true;
        };

        if(!_unitBlacklisted) then {

            _entityID = [ALIVE_profileHandler, "getNextInsertEntityID"] call ALIVE_fnc_profileHandler;
            _position = getPosATL _leader;

            _leader setVariable ["runtimeProfiled",true];

            _profileEntity = [nil, "create"] call ALIVE_fnc_profileEntity;
            [_profileEntity, "init"] call ALIVE_fnc_profileEntity;
            [_profileEntity, "profileID", _entityID] call ALIVE_fnc_profileEntity;
            [_profileEntity, "unitClasses", _unitClasses] call ALIVE_fnc_profileEntity;
            [_profileEntity, "position", _position] call ALIVE_fnc_profileEntity;
            [_profileEntity, "despawnPosition", _position] call ALIVE_fnc_profileEntity;
            [_profileEntity, "positions", _positions] call ALIVE_fnc_profileEntity;
            [_profileEntity, "damages", _damages] call ALIVE_fnc_profileEntity;
            [_profileEntity, "ranks", _ranks] call ALIVE_fnc_profileEntity;
            [_profileEntity, "side", str(side group _leader)] call ALIVE_fnc_profileEntity;
            [_profileEntity, "faction", faction _leader] call ALIVE_fnc_profileEntity;
            [_profileEntity, "isPlayer", false] call ALIVE_fnc_profileEntity;
            [_profileEntity, "isSPE", false] call ALIVE_fnc_profileEntity;
            [_profileEntity, "aiBehaviour", "SAFE"] call ALIVE_fnc_profileEntity;
            // the group's callsign, given back each time it spawns (#1166): an Eden group's "Alpha 2-1" or "Hammer"
            // was lost once ALiVE had profiled it
            [_profileEntity, "groupID", groupId _group] call ALIVE_fnc_hashSet;
            
            _initCommand = _leader getVariable ["addCommand",[]];
            if(count _initCommand > 0) then {
                [_profileEntity, "addActiveCommand", _initCommand] call ALIVE_fnc_profileEntity;
            };

            //["CPR profiling group..."] call ALIVE_fnc_dump;
            //_profileEntity call ALIVE_fnc_inspectHash;

            [ALIVE_profileHandler, "registerProfile", _profileEntity] call ALIVE_fnc_profileHandler;
            _createdGroupProfiles pushBack _profileEntity;

            {
                if (!(vehicle _x == _x)) then {

                    _vehicle = (vehicle _x);

                    if((_vehicle getVariable ["profileID",""]) == "") then {

                        _vehicleID = [ALIVE_profileHandler, "getNextInsertVehicleID"] call ALIVE_fnc_profileHandler;
                        _vehicleClass = typeOf _vehicle;
                        _vehicleKind = _vehicleClass call ALIVE_fnc_vehicleGetKindOf;

                        //["V: %1 K: %2 S: %3 F: %4",_vehicleClass,_vehicleKind,side _vehicle,faction _vehicle] call ALIVE_fnc_dump;

                        _position = getPosATL _vehicle;

                        // The ID its profile gets below. The next crewman in this vehicle looks the
                        // profile up by this, and this pass's own count (as this line used) differs
                        // from the handler's once vehicle IDs were handed out before it ran.
                        _vehicle setVariable ["profileID",_vehicleID];
                        _vehicle setVariable ["runtimeProfiled",true];

                        _profileVehicle = [nil, "create"] call ALIVE_fnc_profileVehicle;
                        [_profileVehicle, "init"] call ALIVE_fnc_profileVehicle;
                        [_profileVehicle, "profileID", _vehicleID] call ALIVE_fnc_profileVehicle;
                        [_profileVehicle, "vehicleClass", _vehicleClass] call ALIVE_fnc_profileVehicle;
                        [_profileVehicle, "position", _position] call ALIVE_fnc_profileVehicle;
                        [_profileVehicle, "despawnPosition", _position] call ALIVE_fnc_profileVehicle;
                        // a static weapon placed in the editor is made exactly where it was placed, as one built at a FOB,
                        // not moved off a gun pit's floor or a bunker roof to flat ground nearby when it spawns
                        if (_vehicle isKindOf "StaticWeapon") then { [_profileVehicle, "exactPosition", true] call ALIVE_fnc_hashSet; };
                        [_profileVehicle, "direction", getDir _vehicle] call ALIVE_fnc_profileVehicle;
                        [_profileVehicle, "damage", _vehicle call ALIVE_fnc_vehicleGetDamage] call ALIVE_fnc_profileVehicle;
                        [_profileVehicle, "fuel", fuel _vehicle] call ALIVE_fnc_profileVehicle;
                        [_profileVehicle, "ammo", _vehicle call ALIVE_fnc_vehicleGetAmmo] call ALIVE_fnc_profileVehicle;
                        [_profileVehicle, "keepInventory", _vehicle] call ALIVE_fnc_profileVehicle; // #1350
                        // #460 / #441 - snapshot the pylon loadout while the airframe is
                        // still live, so a custom Arsenal loadout survives virtualisation
                        // (sys_profile reapplies it on each spawn). Air only; the store is
                        // skipped for airframes with no pylons (empty getPylonMagazines).
                        if (_vehicle isKindOf "Air") then {
                            private _pylonMagazines = getPylonMagazines _vehicle;
                            if (!isNil "ALiVE_sys_profile_debug" && {ALiVE_sys_profile_debug}) then {
                                ["ALiVE sys_profile - pylon snapshot for %1: %2", _vehicleClass, _pylonMagazines] call ALIVE_fnc_dump;
                            };
                            if (count _pylonMagazines > 0) then {
                                [_profileVehicle, "pylonLoadout", _pylonMagazines] call ALIVE_fnc_hashSet;
                            };
                        };
                        [_profileVehicle, "engineOn", isEngineOn _vehicle] call ALIVE_fnc_profileVehicle;
                        [_profileVehicle, "canFire", canFire _vehicle] call ALIVE_fnc_profileVehicle;
                        [_profileVehicle, "canMove", canMove _vehicle] call ALIVE_fnc_profileVehicle;
                        [_profileVehicle, "needReload", needReload _vehicle] call ALIVE_fnc_profileVehicle;
                        [_profileVehicle, "side", str(side _vehicle)] call ALIVE_fnc_profileVehicle;
                        [_profileVehicle, "faction", faction _vehicle] call ALIVE_fnc_profileVehicle;

                        if(_vehicleKind == "Plane" || _vehicleKind == "Helicopter") then {
                            // [_profileVehicle, "spawnType", ["preventDespawn"]] call ALIVE_fnc_profileVehicle;
                        };

                        //["CPR profiling group vehicle..."] call ALIVE_fnc_dump;
                        //_profileVehicle call ALIVE_fnc_inspectHash;

                        [ALIVE_profileHandler, "registerProfile", _profileVehicle] call ALIVE_fnc_profileHandler;
                        _createdVehicleProfiles pushBack _profileVehicle;

                        _vehicleCount = _vehicleCount + 1;
                    }else{
                        _vehicleID = _vehicle getVariable "profileID";
                        _profileVehicle = [ALIVE_profileHandler, "getProfile", _vehicleID] call ALIVE_fnc_profileHandler;
                    };

                    _profileVehicleAssignments = [_profileVehicle, "vehicleAssignments"] call ALIVE_fnc_hashGet;

                    if!(_entityID in (_profileVehicleAssignments select 1)) then {
                        _assignments = [_vehicle,_group] call ALIVE_fnc_vehicleAssignmentToProfileVehicleAssignment;

                        _vehicleAssignments = [_vehicleID,_entityID,_assignments];

                        [_profileEntity, "addVehicleAssignment", _vehicleAssignments] call ALIVE_fnc_profileEntity;
                        [_profileVehicle, "addVehicleAssignment", _vehicleAssignments] call ALIVE_fnc_profileVehicle;
                    };
                };
            } foreach (_units);

            // Waypoints are added AFTER the vehicle-assignment loop so the profile's
            // vehiclesInCommandOf slot is populated when addWaypoint resolves the
            // pathfinding procedure. A boat then correctly resolves to "Naval" instead
            // of the "Man" land default, so it gets a usable virtual water route and
            // moves while still virtual (not only once de-virtualized). (#943)
            _waypoints = waypoints _group;

            if(currentWaypoint _group < count _waypoints) then {
                for "_i" from (currentWaypoint _group) to (count _waypoints)-1 do
                {
                    _profileWaypoint = [(_waypoints select _i)] call ALIVE_fnc_waypointToProfileWaypoint;
                    [_profileEntity, "addWaypoint", _profileWaypoint] call ALIVE_fnc_profileEntity;
                };
            };

            _entityCount = _entityCount + 1;

        };

    } else {
        _profileEntity = [ALIVE_profileHandler, "getProfile",_leader getVariable "profileID"] call ALIVE_fnc_profileHandler;
    };
} forEach _groups;

// DEBUG -------------------------------------------------------------------------------------
if(_debug) then {
    ["----------------------------------------------------------------------------------------"] call ALIVE_fnc_dump;
    ["Create profiles from map groups Complete - entity profiles created: [%1] vehicle profiles created: [%2]",_entityCount,_vehicleCount] call ALiVE_fnc_dump;
    [] call ALIVE_fnc_timer;
    [true] call ALIVE_fnc_timer;
    ["Deleting existing groups"] call ALiVE_fnc_dump;
};
// DEBUG -------------------------------------------------------------------------------------


_deleteEntityCount = 0;
_deleteVehicleCount = 0;

{
    _group = _x;
    _leader = leader _group;
    _units = units _group;
    _unitClasses = [];

    _unitBlacklisted = false;

    if!(_leader getVariable ["runtimeProfiled",false]) then {
        _unitBlacklisted = true;
    };

    {
        if((typeOf _x) in _unitBlackist) then {
            _unitBlacklisted = true;
        };

        if (!(vehicle _x == _x)) then {
            _vehicle = (vehicle _x);

            if(_vehicle getVariable ["ALIVE_CombatSupport",false]) then {
                _unitBlacklisted = true;
            };

            if(_vehicle getVariable ["ALIVE_profileIgnore",false]) then {
                _unitBlacklisted = true;
            };

            if!(_vehicle getVariable ["runtimeProfiled",false]) then {
                _unitBlacklisted = true;
            };

            //["CPR vehicle: %1 isIgnored: %2 runtimeProfiled: %3", _group, _vehicle getVariable ["ALIVE_profileIgnore",false], _vehicle getVariable ["runtimeProfiled",false]] call ALIVE_fnc_dump;

        };

    } foreach (_units);

    //["CPR group: %1 isRuntimeProfiled: %2", _group, _leader getVariable ["runtimeProfiled",false]] call ALIVE_fnc_dump;

    //["CPR checking deletion status: %1 isBlacklisted: %2",_group, _unitBlacklisted] call ALIVE_fnc_dump;

    if(!_unitBlacklisted) then {

        if!(isPlayer _leader) then {

            {
                _inVehicle = !(vehicle _x == _x);

                if(_inVehicle) then {
                    _vehicle = (vehicle _x);
                    deleteVehicle _vehicle;
                    _deleteVehicleCount = _deleteVehicleCount + 1;
                };
                deleteVehicle _x;
            } forEach (_units);

            _group call ALiVE_fnc_DeleteGroupRemote;

            _deleteEntityCount = _deleteEntityCount + 1;
        };
    };
} forEach _groups;


// DEBUG -------------------------------------------------------------------------------------
if(_debug) then {
    ["----------------------------------------------------------------------------------------"] call ALIVE_fnc_dump;
    ["Deleting existing groups Complete - units deleted: [%1] vehicles deleted: [%2]",_deleteEntityCount,_deleteVehicleCount] call ALiVE_fnc_dump;
    [] call ALIVE_fnc_timer;
    [true] call ALIVE_fnc_timer;
    ["Create profiles from map empty vehicles"] call ALiVE_fnc_dump;
};
// DEBUG -------------------------------------------------------------------------------------

_vehicleCount = 0;

// Left as it is: a vehicle with living people aboard who weren't profiled with it above (a player, a player's squad,
// a group left live). This pass is for empty ones, and it deletes what it profiles.
private _playerVehicles = [];
private _isManned = {
    private _aboard = (crew _this) select {alive _x && {!((typeOf _x) in _unitBlackist)}};
    if ((_aboard findIf {isPlayer _x}) > -1) then { _playerVehicles pushBackUnique _this };
    _aboard isNotEqualTo []
};

{
    _vehicle = _x;
    _vehicleClass = typeOf _vehicle;
    _vehicleKind = _vehicleClass call ALIVE_fnc_vehicleGetKindOf;

    //["CPR empty vehicle class: %1 kind: %2 isIgnored: %4 isBlacklisted: %3 ", _vehicleClass, _vehicleKind, _vehicleClass in _vehicleBlacklist, _vehicle getVariable ["ALIVE_profileIgnore",false]] call ALIVE_fnc_dump;

    if (
        !(_vehicleClass in _vehicleBlacklist)
        && !(_vehicle getVariable ["ALIVE_CombatSupport",false])
        && !(_vehicle getVariable ["ALIVE_profileIgnore",false])
        && !(_vehicle getVariable ["ALIVE_Convoy",false])
        // a seat, bed or cargo pod made as a static weapon has no turret, so no gun: it is scenery, not a vehicle to profile
        && {!(_vehicle isKindOf "StaticWeapon") || {(allTurrets [_vehicle, false]) isNotEqualTo []}}
        ) then {
        if((_vehicle getVariable ["profileID",""]) == "" && (_vehicle getVariable ["agentID",""]) == "" && _vehicleKind !="Vehicle" && {!(_vehicle call _isManned)}) then {

            _position = getPosATL _vehicle;

            _vehicleID = [ALIVE_profileHandler, "getNextInsertVehicleID"] call ALIVE_fnc_profileHandler;

            _profileVehicle = [nil, "create"] call ALIVE_fnc_profileVehicle;
            [_profileVehicle, "init"] call ALIVE_fnc_profileVehicle;
            [_profileVehicle, "profileID", _vehicleID] call ALIVE_fnc_profileVehicle;
            [_profileVehicle, "vehicleClass", _vehicleClass] call ALIVE_fnc_profileVehicle;
            [_profileVehicle, "position", _position] call ALIVE_fnc_profileVehicle;
            [_profileVehicle, "despawnPosition", _position] call ALIVE_fnc_profileVehicle;
            // a static weapon placed in the editor is made exactly where it was placed, as one built at a FOB,
            // not moved off a gun pit's floor or a bunker roof to flat ground nearby when it spawns
            if (_vehicle isKindOf "StaticWeapon") then { [_profileVehicle, "exactPosition", true] call ALIVE_fnc_hashSet; };
            [_profileVehicle, "direction", getDir _vehicle] call ALIVE_fnc_profileVehicle;
            [_profileVehicle, "damage", _vehicle call ALIVE_fnc_vehicleGetDamage] call ALIVE_fnc_profileVehicle;
            [_profileVehicle, "fuel", fuel _vehicle] call ALIVE_fnc_profileVehicle;
            [_profileVehicle, "ammo", _vehicle call ALIVE_fnc_vehicleGetAmmo] call ALIVE_fnc_profileVehicle;
            [_profileVehicle, "keepInventory", _vehicle] call ALIVE_fnc_profileVehicle; // #1350
            [_profileVehicle, "stoodAt", [_profileVehicle, "readSpot", _vehicle] call ALIVE_fnc_profileVehicle] call ALIVE_fnc_hashSet; // #1350
            // #460 / #441 - snapshot the pylon loadout while the airframe is still
            // live, so a custom Arsenal loadout survives virtualisation (sys_profile
            // reapplies it on each spawn). Air only; skipped when there are no pylons.
            if (_vehicle isKindOf "Air") then {
                private _pylonMagazines = getPylonMagazines _vehicle;
                if (!isNil "ALiVE_sys_profile_debug" && {ALiVE_sys_profile_debug}) then {
                    ["ALiVE sys_profile - pylon snapshot for %1: %2", _vehicleClass, _pylonMagazines] call ALIVE_fnc_dump;
                };
                if (count _pylonMagazines > 0) then {
                    [_profileVehicle, "pylonLoadout", _pylonMagazines] call ALIVE_fnc_hashSet;
                };
            };
            [_profileVehicle, "engineOn", isEngineOn _vehicle] call ALIVE_fnc_profileVehicle;
            [_profileVehicle, "canFire", canFire _vehicle] call ALIVE_fnc_profileVehicle;
            [_profileVehicle, "canMove", canMove _vehicle] call ALIVE_fnc_profileVehicle;
            [_profileVehicle, "needReload", needReload _vehicle] call ALIVE_fnc_profileVehicle;
            [_profileVehicle, "side", str(side _vehicle)] call ALIVE_fnc_profileVehicle;
            [_profileVehicle, "faction", faction _vehicle] call ALIVE_fnc_profileVehicle;

            if(_vehicleKind == "Plane" || _vehicleKind == "Helicopter") then {
                // [_profileVehicle, "spawnType", ["preventDespawn"]] call ALIVE_fnc_profileVehicle;
            };

            deleteVehicle _vehicle;

            //["CPR profiling empty vehicle..."] call ALIVE_fnc_dump;
            //_profileVehicle call ALIVE_fnc_inspectHash;

            [ALIVE_profileHandler, "registerProfile", _profileVehicle] call ALIVE_fnc_profileHandler;
            _createdVehicleProfiles pushBack _profileVehicle;

            _vehicleCount = _vehicleCount + 1;
        } else {
            _profileVehicle = [ALIVE_profileHandler, "getProfile",_vehicle getVariable "profileID"] call ALIVE_fnc_profileHandler;
        };
    };
} forEach _vehicles;

// A vehicle a player sits in is the players': Player Logistics keeps it from here, as when a player gets into one of
// ALiVE's (fnc_profileGetInEventHandler). Given a profile as well, it was there twice.
if (_playerVehicles isNotEqualTo [] && {isServer}) then {
    _playerVehicles spawn {
        waitUntil { sleep 1; (missionNamespace getVariable ["ALiVE_sys_logistics_LOADED", false]) isEqualTo true || {time > 600} };
        if (!isNil "ALiVE_SYS_LOGISTICS") then { [ALiVE_SYS_LOGISTICS, "keep", _this select { alive _x }] call ALiVE_fnc_logistics };
    };
};


// DEBUG -------------------------------------------------------------------------------------
if(_debug) then {
    ["----------------------------------------------------------------------------------------"] call ALIVE_fnc_dump;
    ["Create profiles from map empty vehicles Complete - vehicles profiled: [%1]",_vehicleCount] call ALiVE_fnc_dump;
    [] call ALIVE_fnc_timer;
};
// DEBUG -------------------------------------------------------------------------------------


[
    _createdGroupProfiles,
    _createdVehicleProfiles
]
