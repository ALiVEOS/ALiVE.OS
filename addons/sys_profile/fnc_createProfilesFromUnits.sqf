#include "\x\alive\addons\sys_profile\script_component.hpp"
SCRIPT(createProfilesFromUnits);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_createProfilesFromUnits

Description:
Create profiles for all units on the map that don't have profiles

Parameters:

Returns:

Examples:
(begin example)
// get profiles from all map placed units
[] call ALIVE_fnc_createProfilesFromUnits;
(end)

See Also:

Author:
Highhead
Jman
---------------------------------------------------------------------------- */

private ["_entityCount","_vehicleCount","_createModeGroups","_createModeVehicles",
"_group","_leader","_units","_ignore","_inVehicle","_unitClasses","_positions","_ranks","_damages","_unitBlacklisted","_initCommand",
"_vehicle","_entityID","_profileEntity","_profileWaypoint","_vehicleID","_profileVehicle","_profileVehicleAssignments",
"_assignments","_vehicleAssignments","_vehicleClass","_vehicleKind","_position","_waypoints","_unitBlackist","_vehicleBlacklist","_object"];

if (isnil "_this") then {_this = []};

params [
    ["_createMode", "NONE", [""]],
    ["_createModeObjects", [], [[]]],
    ["_debug", false, [true]],
    ["_groups", allGroups, [[]]],
    ["_vehicles", vehicles, [[]]]
];

_entityCount = 0;
_vehicleCount = 0;

_createModeGroups = [];
_createModeVehicles = [];

_unitBlackist = ["O_UAV_AI","B_UAV_AI"];
_vehicleBlacklist = ["O_UAV_02_F","O_UAV_02_CAS_F","O_UAV_01_F","O_UGV_01_F","O_UGV_01_rcws_F","B_UAV_01_F","B_UAV_02_F","B_UAV_02_CAS_F","B_UGV_01_F","B_UGV_01_rcws_F"];

//["Create Mode: %1",_createMode] call ALIVE_fnc_dump;
//["Create Objects: %1",_createModeObjects] call ALIVE_fnc_dump;

// use the passed create mode objects array of to
// compile lists of vehicles and groups to use
{
    _object = _x;
    if!(isNull group _object) then {
        if!(side _object == sideLogic) then {
            _group  = group _object;

            if!(_group in _createModeGroups) then {
                _createModeGroups pushback _group;
            };

            if(_createMode == "IGNORE") then {
                _group setVariable ["ALIVE_profileIgnore", true];
            };

            {
                _vehicle = vehicle _x;
                if(!(_vehicle == _x)) then {
                    if!(_vehicle in _createModeVehicles) then {

                        if(_createMode == "IGNORE") then {
                            _vehicle setVariable ["ALIVE_profileIgnore", true];
                        };

                        _createModeVehicles pushback _vehicle;
                    };
                };
            } forEach units _group;
        }
    }else{
        if!(side _object == sideLogic) then {
            _createModeVehicles pushback _object;

            if(_createMode == "IGNORE") then {
                _object setVariable ["ALIVE_profileIgnore", true];
            };
        };
    };
} forEach _createModeObjects;

if(_createMode == "ADD") then {
    _groups = _createModeGroups;
    _vehicles = _createModeVehicles;
};

if(_createMode == "IGNORE") then {
    _groups = _groups - _createModeGroups;
    _vehicles = _vehicles - _createModeVehicles;
};

// A vehicle synced to a Combat Support module's CAS, Transport, Ground or Artillery module is that
// asset (sup_combatsupport takes it over), not a force for the AI Commanders. Combat Support starts
// after this pass, so it is marked here or it would already be a profile by the time Combat Support
// looks for it. Only the vehicle Combat Support will use, picked the same way (the first synced one
// of the module's kind), and only when the module is synced to a Combat Support module; any other
// synced vehicle is left to the profiles as before.
{
    _x params ["_moduleClass", "_what"];
    {
        if ((synchronizedObjects _x) findIf { _x isKindOf "ALiVE_sup_combatsupport" } > -1) then {
            private _found = ((synchronizedObjects _x) apply { vehicle _x }) select {
                alive _x && {switch (_what) do {
                    case "air": { _x isKindOf "Air" };
                    case "ground": { _x isKindOf "LandVehicle" && {!(_x isKindOf "StaticWeapon")} };
                    default { _x isKindOf "LandVehicle" };
                }}
            };
            if (_found isNotEqualTo []) then {
                private _asset = _found select 0;
                _asset setVariable ["ALIVE_profileIgnore", true];
                if (!isNull group _asset) then { (group _asset) setVariable ["ALIVE_profileIgnore", true] };
            };
        };
    } forEach (allMissionObjects _moduleClass);
} forEach [["ALiVE_sup_cas", "air"], ["ALiVE_SUP_TRANSPORT", "air"], ["ALiVE_SUP_GROUND", "ground"], ["ALiVE_sup_artillery", "gun"]];

// A man or vehicle synced to a Recruitment module with Offer Synced Units and Vehicles on is one of
// its offers (sup_group_manager notes it as placed and removes it), not a force. The two modules start
// side by side, so whichever gets there first, this pass must not take it: profiled, it would be gone
// before the Recruitment module could note it. A man's group is marked, so a group mate who isn't
// synced stays live AI.
{
    private _rawT = _x getVariable ["syncedTemplates", "false"];
    private _offers = if (_rawT isEqualType "") then { toLower _rawT == "true" } else { _rawT isEqualTo true };
    if (_offers) then {
        {
            if (_x isKindOf "CAManBase") then {
                if (!isNull group _x) then { (group _x) setVariable ["ALIVE_profileIgnore", true] };
                // a vehicle he sits in stays too, or it is profiled from under him and his group mates
                if (vehicle _x != _x) then { (vehicle _x) setVariable ["ALIVE_profileIgnore", true] };
            } else {
                if (_x isKindOf "LandVehicle" || {_x isKindOf "Air"} || {_x isKindOf "Ship"}) then {
                    _x setVariable ["ALIVE_profileIgnore", true];
                    // and its crew's group: placed crewed (Eden's default), the group pass would otherwise
                    // profile the vehicle with them and delete it
                    { if (!isPlayer _x && {!isNull group _x}) then { (group _x) setVariable ["ALIVE_profileIgnore", true] } } forEach (crew _x);
                };
            };
        } forEach (synchronizedObjects _x);
    };
} forEach (allMissionObjects "ALiVE_sup_recruit");

// High Command teams (Helios on Discord, 8 Nov): the High Command module links each group synced to one of its
// Subordinate modules to the commander at start (hcSetGroup). Taken as a profile, the team gets a new group object
// every time it spawns, so the commander loses it, and an AI Commander of its faction can give it orders. Left as
// live AI, with the vehicle each member sits in; a player save keeps them (sys_player).
{
    {
        if !(_x isKindOf "Logic") then {
            if (!isNull group _x) then { (group _x) setVariable ["ALIVE_profileIgnore", true] };
            if (vehicle _x != _x) then { (vehicle _x) setVariable ["ALIVE_profileIgnore", true] };
        };
    } forEach (synchronizedObjects _x);
} forEach (allMissionObjects "HighCommandSubordinate");
{
    if (!isNull hcLeader _x) then {
        _x setVariable ["ALIVE_profileIgnore", true];
        { if (vehicle _x != _x) then { (vehicle _x) setVariable ["ALIVE_profileIgnore", true] } } forEach (units _x);
    };
} forEach _groups;

// The ship an AI Commander starts from (Start From Ship): left real. Taken as a profile, an empty warship placed in the
// editor is deleted while no player is near, and the commander, which looks for its ship later, found none and started
// on land (TheLogatron on Discord, 6 Dec, an HMS Hood 94 m from the module). Only the one ship the commander will take,
// found by the commander's own test, and only when the commander can start from it (Invasion or Occupation, with a
// Military Logistics module); every other ship and vehicle is profiled as before.
if (!isNil "ALiVE_fnc_OPCOM" && {(allMissionObjects "ALiVE_mil_logistics") isNotEqualTo []}) then {
    {
        if ((toLower format ["%1", _x getVariable ["shipStart", "false"]]) in ["true", "1"]
            && {(_x getVariable ["controltype", "invasion"]) in ["invasion", "occupation", "frontline"]}) then {
            private _ship = [nil, "findStartShip", getPosATL _x] call ALiVE_fnc_OPCOM;
            if (!isNull _ship) then {
                _ship setVariable ["ALIVE_profileIgnore", true];
                { if (!isPlayer _x && {!isNull group _x}) then { (group _x) setVariable ["ALIVE_profileIgnore", true] } } forEach (crew _ship);
                ["ALIVE_fnc_createProfilesFromUnits - the %1 at %2 is left real: the AI Commander at %3 starts from it", typeOf _ship, mapGridPosition _ship, mapGridPosition _x] call ALiVE_fnc_dump;
            };
        };
    } forEach (allMissionObjects "ALiVE_mil_OPCOM");
};

// Anything already marked to be left alone is left alone, whichever mode this is.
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

// ALIVE_profileIgnore is honoured by every virtualisation pass that runs DURING a
// mission, and it was the one thing this pass ignored: it only ever subtracted
// what was synced to the module, so a group a mission marked for itself got
// taken anyway. The marker works everywhere except at the one moment a mission
// maker would reach for it.
//
// A mission's init.sqf has run by the time this does. The static analysis loader
// called a few lines earlier in profileSystem distinguishes a "mission" data
// source precisely because init.sqf can have populated the variable before it,
// so anything set there is visible here.
//
// With the Light AI Fire Support mod loaded, the groups it will use are marked first (ALiVE_fnc_LAFSCompat).
if (!isNil "ALiVE_fnc_LAFSCompat") then { ["premark"] call ALiVE_fnc_LAFSCompat };
// So does a mark on the vehicle alone, and a player riding along: taken with its crew, the vehicle was deleted
// from under the player.
private _markedGroups = _groups select {
    !isNull _x && {_x getVariable ["ALIVE_profileIgnore", false]
        || {(units _x) findIf {!isNull objectParent _x && {(vehicle _x) getVariable ["ALIVE_profileIgnore", false] || {((crew vehicle _x) findIf {isPlayer _x}) > -1}}} > -1}}
};
if (count _markedGroups > 0) then {
    _groups = _groups - _markedGroups;
    ["ALIVE_fnc_createProfilesFromUnits - %1 group(s) carry ALIVE_profileIgnore, or ride in a vehicle that does or with a player, and have been left as live AI", count _markedGroups] call ALiVE_fnc_dump;
};

private _markedVehicles = _vehicles select {
    !isNull _x && {_x getVariable ["ALIVE_profileIgnore", false]}
};
if (count _markedVehicles > 0) then {
    _vehicles = _vehicles - _markedVehicles;
    ["ALIVE_fnc_createProfilesFromUnits - %1 vehicle(s) carry ALIVE_profileIgnore and have been left as live AI", count _markedVehicles] call ALiVE_fnc_dump;
};

// A group holding a playable unit belongs to the players. The leader tests below leave a group alone once a
// player leads it, but not while an AI keeps the slot warm (Enable AI) or a player sits under an AI leader.
// Taken then, the slot is saved with the rest as an ordinary AI group, so on every load it comes back at the
// start with a copy of the player's character in it while he joins on his own (#822, synced squads in
// particular). Leave such groups live, and the vehicles they crew with them: left in the list, those would
// be taken as empty vehicles and deleted from under the group.
private _playable = playableUnits + switchableUnits + allPlayers;
private _playerGroups = _groups select {
    !isNull _x && {!isPlayer leader _x} && {(units _x) findIf {_x in _playable} > -1}
};
if (count _playerGroups > 0) then {
    private _playerGroupVehicles = _vehicles select {
        !isNull _x && {(crew _x) findIf {group _x in _playerGroups} > -1}
    };
    _groups = _groups - _playerGroups;
    _vehicles = _vehicles - _playerGroupVehicles;
    ["ALIVE_fnc_createProfilesFromUnits - %1 group(s) hold a playable unit and have been left as live AI, with %2 vehicle(s) they crew", count _playerGroups, count _playerGroupVehicles] call ALiVE_fnc_dump;
};

// A group a player leads is left alone by those leader tests, but a vehicle its AI sat in without the player
// went on to the empty-vehicle pass at the end, which takes over and deletes any vehicle with no player
// aboard: the squad lost its truck at mission start and stood where it had been. Keep such vehicles with the
// squad. One with a player aboard still goes through that pass as before.
private _squadVehicles = _vehicles select {
    !isNull _x && {(crew _x) findIf {isPlayer _x} == -1} && {(crew _x) findIf {isPlayer leader group _x} > -1}
};
if (count _squadVehicles > 0) then {
    _vehicles = _vehicles - _squadVehicles;
    ["ALIVE_fnc_createProfilesFromUnits - %1 vehicle(s) carrying a player's squad have been left live with it", count _squadVehicles] call ALiVE_fnc_dump;
};

//["Create Mode Groups: %1",_groups] call ALIVE_fnc_dump;
//["Create Mode Vehicles: %1",_vehicles] call ALIVE_fnc_dump;

// DEBUG -------------------------------------------------------------------------------------
if(_debug) then {
    ["----------------------------------------------------------------------------------------"] call ALIVE_fnc_dump;
    ["Create profiles from map groups"] call ALiVE_fnc_dump;
    [true] call ALIVE_fnc_timer;
};
// DEBUG -------------------------------------------------------------------------------------

{
    _group = _x;
    _leader = leader _group;
    _units = units _group;

    if((_leader getVariable ["profileID",""] == "") && !(isPlayer _leader) && !(isNull _leader) && !(str(side group _leader) == "LOGIC")) then {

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

        if (!(vehicle _leader == _leader)) then {
            _vehicle = (vehicle _leader);

            if(_vehicle getVariable ["ALIVE_CombatSupport",false]) then {
                _unitBlacklisted = true;
            };
        };

        if(!_unitBlacklisted) then {

            _entityID = [ALIVE_profileHandler, "getNextInsertEntityID"] call ALIVE_fnc_profileHandler;

            _position = getPosATL _leader;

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

            [ALIVE_profileHandler, "registerProfile", _profileEntity] call ALIVE_fnc_profileHandler;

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

                        [ALIVE_profileHandler, "registerProfile", _profileVehicle] call ALIVE_fnc_profileHandler;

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

private ["_deleteEntityCount","_deleteVehicleCount"];

_deleteEntityCount = 0;
_deleteVehicleCount = 0;

{
    _group = _x;
    _leader = leader _group;
    _units = units _group;
    _unitClasses = [];

    _unitBlacklisted = false;
    {
        if((typeOf _x) in _unitBlackist) then {
            _unitBlacklisted = true;
        };

        if (!(vehicle _x == _x)) then {
            _vehicle = (vehicle _x);

            if(_vehicle getVariable ["ALIVE_CombatSupport",false]) then {
                _unitBlacklisted = true;
            };
        };

    } foreach (_units);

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
    ["Deleting existing groups Complete - groups deleted: [%1] vehicles deleted: [%2]",_deleteEntityCount,_deleteVehicleCount] call ALiVE_fnc_dump;
    [] call ALIVE_fnc_timer;
    [true] call ALIVE_fnc_timer;
    ["Create profiles from map empty vehicles"] call ALiVE_fnc_dump;
};
// DEBUG -------------------------------------------------------------------------------------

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

    // a seat, bed or cargo pod made as a static weapon has no turret, so no gun: it is scenery, not a vehicle to profile
    if(!(_vehicleClass in _vehicleBlacklist) && !(_vehicle getVariable ["ALIVE_CombatSupport",false]) && {!(_vehicle isKindOf "StaticWeapon") || {(allTurrets [_vehicle, false]) isNotEqualTo []}})then {

        if((_vehicle getVariable ["profileID",""]) == "" && _vehicleKind !="Vehicle" && {!(_vehicle call _isManned)}) then {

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

            [ALIVE_profileHandler, "registerProfile", _profileVehicle] call ALIVE_fnc_profileHandler;

            _vehicleCount = _vehicleCount + 1;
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
    ["Create profiles from map empty vehicles Complete"] call ALiVE_fnc_dump;
    [] call ALIVE_fnc_timer;
};
// DEBUG -------------------------------------------------------------------------------------

if !(isnil "_profileEntity") then {
    _profileEntity;
} else {
    if !(isnil "_profileVehicle") then {
        _profileVehicle;
    };
};