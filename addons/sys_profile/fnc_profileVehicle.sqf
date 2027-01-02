#include "\x\alive\addons\sys_profile\script_component.hpp"
// what is in a vehicle's inventory: weapons, magazines, items, backpacks, what is in its backpacks, uniforms and vests (#1363), and what is on its loose weapons (#1364)
#define INVENTORY_CONTENTS(VEH) (if ((everyContainer VEH isEqualTo [] && {weaponsItemsCargo VEH isEqualTo []} && {magazinesAmmoCargo VEH isEqualTo []}) || {isNil "ALiVE_fnc_logistics"}) then { [] } else { [objNull, "contentsRead", VEH] call ALiVE_fnc_logistics })
#define INVENTORY_NOW(VEH) [getWeaponCargo VEH, getMagazineCargo VEH, getItemCargo VEH, getBackpackCargo VEH, INVENTORY_CONTENTS(VEH)]
SCRIPT(profileVehicle);

/* ----------------------------------------------------------------------------
Function: MAINCLASS
Description:
Vehicle profile class

Parameters:
Nil or Object - If Nil, return a new instance. If Object, reference an existing instance.
String - The selected function
Array - The selected parameters

Returns:
Any - The new instance or the result of the selected function and parameters

Attributes:
Boolean - debug - Debug enable, disable or refresh
Boolean - state - Store or restore state
String - objectID - Set the profile object id
Array - vehicleClass - Set the profile class name
String - side - Set the profile side
Array - position - Set the profile position
Scalar - direction - Set the profile direction
Array - damage - Set the profile damage, format is array returned from ALIVE_fnc_vehicleGetDamage
Scalar - fuel - Set the profile fuel
Array - ammo - Set the profile ammo, format is array returned from ALIVE_fnc_vehicleGetAmmo
Boolean - active - Flag for if the agents are spawned
Object - vehicle - Reference to the spawned vehicle
None - spawn - Spawn the vehicle from the profile data
None - despawn - De-Spawn the vehicle from the profile data

Examples:
(begin example)
// create a profile
_logic = [nil, "create"] call ALIVE_fnc_profileVehicle;

// init the profile
_result = [_logic, "init"] call ALIVE_fnc_profileVehicle;

// set the profile profile id
_result = [_logic, "profileID", "agent_01"] call ALIVE_fnc_profileVehicle;

// set the vehicle class of the profile
_result = [_logic, "vehicleClass", "B_MRAP_01_hmg_F"] call ALIVE_fnc_profileVehicle;

// set the unit position of the profile
_result = [_logic, "position", getPos player] call ALIVE_fnc_profileVehicle;

// set the unit direction of the profile
_result = [_logic, "direction", 180] call ALIVE_fnc_profileVehicle;

// set the unit damage of the profile
_result = [_logic, "damage", _damage] call ALIVE_fnc_profileVehicle;

// set the profile side
_result = [_logic, "side", "WEST"] call ALIVE_fnc_profileVehicle;

// set the unit fuel of the profile
_result = [_logic, "fuel", 1] call ALIVE_fnc_profileVehicle;

// set the unit ammo of the profile
_result = [_logic, "ammo", _ammo] call ALIVE_fnc_profileVehicle;

// set the profile is active
_result = [_logic, "active", true] call ALIVE_fnc_profileVehicle;

// set the profile vehicle object reference
_result = [_logic, "vehicle", _unit] call ALIVE_fnc_profileVehicle;

// spawn a vehicle from the profile
_result = [_logic, "spawn"] call ALIVE_fnc_profileVehicle;

// despawn a vehicle from the profile
_result = [_logic, "despawn"] call ALIVE_fnc_profileVehicle;
(end)

See Also:

Author:
ARJay
Jman

Peer reviewed:
nil
---------------------------------------------------------------------------- */

#define SUPERCLASS ALIVE_fnc_profile
#define MAINCLASS ALIVE_fnc_profileVehicle

#define MTEMPLATE "ALiVE_PROFILEVEHICLE_%1"

private ["_result","_deleteMarkers","_createMarkers"];

TRACE_1("profileVehicle - input",_this);

params [
    ["_logic", objNull, [objNull,[]]],
    ["_operation", "", [""]],
    ["_args", objNull, [objNull,[],"",0,true,false]]
];
_result = true;

PROFILE_SCOPE(OPERATION, _operation)

switch (_operation) do {

    case "create": {

        _result = [] call ALiVE_fnc_hashCreate;

    };

    case "init": {
        if (isServer) then {
            [_logic,"init"] call SUPERCLASS;

            [_logic, [
                ["type", "vehicle"],                    // select 2 select 5
                ["entitiesInCommandOf", []],            // select 2 select 8
                ["entitiesInCargoOf", []],              // select 2 select 9
                ["vehicle", objNull],                   // select 2 select 10
                ["vehicleClass", ""],                   // select 2 select 11
                ["direction", ""],                      // select 2 select 12
                ["fuel", 1],                            // select 2 select 13
                ["ammo", []],                           // select 2 select 14
                ["engineOn", false],                    // select 2 select 15
                ["damage", []],                         // select 2 select 16
                ["canMove", true],                      // select 2 select 17
                ["canFire", true],                      // select 2 select 18
                ["needReload", 0],                      // select 2 select 19
                ["despawnPosition", [0,0]],             // select 2 select 20
                ["hasSimulated", false],                // select 2 select 21
                ["spawnType", []],                      // select 2 select 22
                ["faction", ""],                        // select 2 select 23
                ["_rev", ""],                           // select 2 select 24
                ["_id", ""],                            // select 2 select 25
                ["busy", false],                        // select 2 select 26
                ["cargo", []],                          // select 2 select 27
                ["slingload", []],                      // select 2 select 28
                ["slung", []],                          // select 2 select 29
                ["isSPE", false],                       // select 2 select 30
                ["aiBehaviour", "AWARE"]                // select 2 select 31
            ]] call ALiVE_fnc_hashSetMany;
        };
    };

    case "debug": {
        // Only the profile handler turns a profile's debug on. A refresh already under way when debug was turned off
        // (a move, a spawn) asked for its markers again just after, and they stayed on the map for good (#1242)
        if (_args isEqualType true && {_args} && {!isNil "ALIVE_profileHandler"} && {!([ALIVE_profileHandler, "debug", false] call ALIVE_fnc_hashGet)}) then { _args = false };
        if (_args isEqualType true) then {
            [_logic,"debug", _args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"debug"] call ALIVE_fnc_hashGet;
        };

        [_logic,"deleteMarkers"] call MAINCLASS;

        if (_args) then {
            [_logic,"createMarkers"] call MAINCLASS;
        };

        _result = _args;
    };

    case "active": {
        if (_args isEqualType true) then {
            [_logic,"active", _args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"active"] call ALIVE_fnc_hashGet;
        };
    };

    case "profileID": {
        if (_args isEqualType "") then {
            [_logic,"profileID", _args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"profileID"] call ALIVE_fnc_hashGet;
        };
    };

    case "side": {
        if (_args isEqualType "") then {
            [_logic,"side", _args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"side"] call ALIVE_fnc_hashGet;
        };
    };

    case "faction": {
        if (_args isEqualType "") then {
            // as the faction class spells it, whatever case the group or unit wrote it in
            [_logic,"faction", _args call ALIVE_fnc_profileFactionName] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"faction"] call ALIVE_fnc_hashGet;
        };
    };

    case "objectType": {
        if (_args isEqualType "") then {
            [_logic,"objectType", _args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"objectType"] call ALIVE_fnc_hashGet;
        };
    };

    case "vehicleClass": {
        if (_args isEqualType "") then {
            [_logic,"vehicleClass", _args] call ALIVE_fnc_hashSet;
            [_logic,"objectType", _args call ALIVE_fnc_vehicleGetKindOf] call ALIVE_fnc_hashSet;
        } else {
            _result = _logic select 2 select 11; //[_logic,"vehicleClass"] call ALIVE_fnc_hashGet;
        };
    };

    case "position": {
        if (_args isEqualType []) then {

            if (count _args == 2) then  {
                _args pushback 0;
            };

            if !(((_args select 0) + (_args select 1)) == 0) then {
                private _spacialGrid = [ALiVE_profileSystem,"spacialGridProfiles"] call ALiVE_fnc_hashGet;

                private _currPos = _logic select 2 select 2;
                [_logic,"position", _args] call ALIVE_fnc_hashSet;
                _spacialGrid call ["move", [_currPos, _args, _logic]];

                if ([_logic,"debug"] call ALIVE_fnc_hashGet) then {
                    [_logic,"debug", true] call MAINCLASS;
                };
            };
        } else {
            _result = [_logic,"position"] call ALIVE_fnc_hashGet;
        };
    };

    case "despawnPosition": {
        if (_args isEqualType []) then {
            [_logic,"despawnPosition", _args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"despawnPosition"] call ALIVE_fnc_hashGet;
        };
    };

    case "direction": {
        if (_args isEqualType 0) then {
            [_logic,"direction", _args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"direction"] call ALIVE_fnc_hashGet;
        };
    };
    
    case "damage": {
        if (_args isEqualType []) then {
            [_logic,"damage", _args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"damage"] call ALIVE_fnc_hashGet;
        };
    };

    case "fuel": {
        if (_args isEqualType 0) then {
            [_logic,"fuel", _args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"fuel"] call ALIVE_fnc_hashGet;
        };
    };

    case "ammo": {
        if (_args isEqualType []) then {
            [_logic,"ammo", _args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"ammo"] call ALIVE_fnc_hashGet;
        };
    };

    case "engineOn": {
        if (_args isEqualType true) then {
            [_logic,"engineOn", _args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"engineOn"] call ALIVE_fnc_hashGet;
        };
    };

    case "canFire": {
        if (_args isEqualType true) then {
            [_logic,"canFire", _args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"canFire"] call ALIVE_fnc_hashGet;
        };
    };

    case "canMove": {
        if (_args isEqualType true) then {
            [_logic,"canMove", _args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"canMove"] call ALIVE_fnc_hashGet;
        };
    };

    case "needReload": {
        if (_args isEqualType 0) then {
            [_logic,"needReload", _args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"needReload"] call ALIVE_fnc_hashGet;
        };
    };

    case "vehicle": {
        if (_args isEqualType objnull) then {
            [_logic,"vehicle", _args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"vehicle"] call ALIVE_fnc_hashGet;
        };
    };

    case "spawnType": {
        if (_args isEqualType []) then {
            [_logic,"spawnType", _args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"spawnType"] call ALIVE_fnc_hashGet;
        };
    };

    case "busy": {
        if (_args isEqualType true) then {
            [_logic,"busy", _args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"busy"] call ALIVE_fnc_hashGet;
        };
    };

    case "cargo": {
        if (_args isEqualType []) then {
            [_logic,"cargo", _args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"cargo"] call ALIVE_fnc_hashGet;
        };
    };

    case "slingload": {
        if (_args isEqualType []) then {
            [_logic,"slingload", _args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"slingload"] call ALIVE_fnc_hashGet;
        };
    };

    case "slung": {
        if (_args isEqualType []) then {
            [_logic,"slung",_args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"slung"] call ALIVE_fnc_hashGet;
        };
    };
    
    case "isSPE": {
        if (_args isEqualType true) then {
            [_logic,"isSPE",_args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"isSPE"] call ALIVE_fnc_hashGet;
        };
    };
    
    
    case "aiBehaviour": {
        if (_args isEqualType "") then {
            [_logic,"aiBehaviour", _args] call ALIVE_fnc_hashSet;
        } else {
            _result = [_logic,"aiBehaviour"] call ALIVE_fnc_hashGet;
        };
    };  
    

    case "addVehicleAssignment": {
        if (_args isEqualType []) then {
            private _assignment = _args;

            _assignment params ["_vehicleID","_entityID","_assignmentData"];

            private _assignments = _logic select 2 select 7; //[_logic,"vehicleAssignments"] call ALIVE_fnc_hashGet;
            [_assignments, _entityID, _assignment] call ALIVE_fnc_hashSet;

            // take assignments and determine if this entity is in command of any of them
            private _entitiesInCommandOf = [_assignments,_logic] call ALIVE_fnc_profileVehicleAssignmentsGetInCommand;
            [_logic,"entitiesInCommandOf", _entitiesInCommandOf] call ALIVE_fnc_hashSet;

            // take assignments and determine if this entity is in cargo of any of them
            private _entitiesInCargoOf = [_assignments,_logic] call ALIVE_fnc_profileVehicleAssignmentsGetInCargo;
            [_logic,"entitiesInCargoOf", _entitiesInCargoOf] call ALIVE_fnc_hashSet;

            // A vehicle profiled while it stood empty reads civilian, as the game gives an empty vehicle no
            // side. When a group takes one of its crew seats (driver, gunner, commander or a turret), the
            // vehicle is that group's side from then on: an OPCOM HVT guard manning an empty Kornet left the
            // gun civilian on the map while its gunner was OPFOR (Old Peppers, 11 Dec). Riders in cargo
            // don't change it. A civilian vehicle (its own faction civilian, as a parked car insurgents drive
            // off in) stays civilian: only a military one profiled while empty takes its crew's side.
            if ((_logic select 2 select 3) == "CIV" && {((_assignmentData select [0, 4]) findIf { _x isNotEqualTo [] }) >= 0} && {
                private _vehFaction = configFile >> "CfgFactionClasses" >> ([_logic, "faction", ""] call ALIVE_fnc_hashGet);
                (if (isClass _vehFaction) then { getNumber (_vehFaction >> "side") } else { getNumber (configFile >> "CfgVehicles" >> (_logic select 2 select 11) >> "side") }) != 3
            }) then {
                private _entity = [ALIVE_profileHandler, "getProfile", _entityID] call ALIVE_fnc_profileHandler;
                if (!isNil "_entity") then {
                    private _crewSide = [_entity, "side", ""] call ALIVE_fnc_hashGet;
                    if (_crewSide in ["WEST", "EAST", "GUER"]) then {
                        [ALIVE_profileHandler, "changeSide", [_logic, _crewSide]] call ALIVE_fnc_profileHandler;
                    };
                };
            };
        };
    };

    // Notes the inventory of a real vehicle about to become virtual (its object in _args) in its profile, in the form kept
    // since #1202. It was never read then, so a vehicle filled or emptied in the editor had its class's own inventory
    // once it had been virtual (#1350). What a class comes with is not kept, or a save would grow with every vehicle
    case "keepInventory": {
        if !(_args isEqualType objNull && {!isNull _args}) exitWith {};
        // a virtual arsenal set in the editor empties the real inventory: that is not an emptied vehicle
        if (flatten (_args getVariable ["bis_addVirtualWeaponCargo_cargo", []]) isNotEqualTo []) exitWith {};
        private _inventory = [getWeaponCargo _args, getMagazineCargo _args, getItemCargo _args, getBackpackCargo _args];
        // what is in it, less what the class comes with: nothing may be left over either way
        private _left = createHashMap;
        private _fnc_count = {
            params ["_class", "_n", "_isWeapon"];
            private _key = toLower (if (_isWeapon) then { [_class] call BIS_fnc_baseWeapon } else { _class });
            _left set [_key, (_left getOrDefault [_key, 0]) + _n];
        };
        {
            _x params ["_types", "_counts"];
            private _isWeapon = _forEachIndex == 0;
            { [_x, _counts select _forEachIndex, _isWeapon] call _fnc_count } forEach _types;
        } forEach _inventory;
        {
            _x params ["_list", "_entry"];
            private _isWeapon = _forEachIndex == 0;
            { [getText (_x >> _entry), -(getNumber (_x >> "count")), _isWeapon] call _fnc_count } forEach (configProperties [configOf _args >> _list, "isClass _x", true]);
        } forEach [["TransportWeapons", "weapon"], ["TransportMagazines", "magazine"], ["TransportItems", "name"], ["TransportBackpacks", "backpack"]];
        // ACE puts a rope in every car, tank and boat that can carry ACE cargo, at the start only after this reading. It is
        // noted all the same: a kept inventory without one loses ACE's rope at each spawn (#1324). It counts as no change;
        // a rope missing later on was taken out
        if ((missionNamespace getVariable ["ace_towing_addRopeToVehicleInventory", false]) isEqualTo true && {(["Car", "Tank", "Ship"] findIf { _args isKindOf _x }) > -1} && {getNumber (configOf _args >> "ace_cargo_hasCargo") != 0}) then {
            private _rope = ["ACE_rope6", "ACE_rope12"] select ((["Tank", "Wheeled_APC_F", "Truck_F"] findIf { _args isKindOf _x }) > -1);
            (_inventory select 2) params ["_types", "_counts"];
            if (isNil "ace_towing_addRopeToVehicleInventory_initialized") then {
                private _i = _types find _rope;
                if (_i < 0) then { _types pushBack _rope; _counts pushBack 1 } else { _counts set [_i, (_counts select _i) + 1] };
            } else {
                [_rope, -1, false] call _fnc_count;
            };
        };
        // or something in a backpack, uniform or vest that its class doesn't come with (#1363)
        private _contents = INVENTORY_CONTENTS(_args);
        if (_contents isNotEqualTo [] || {((values _left) findIf { _x != 0 }) > -1}) then {
            [_logic, "inventory", _inventory] call ALIVE_fnc_hashSet;
            if (_contents isNotEqualTo []) then { [_logic, "inventoryContents", _contents] call ALIVE_fnc_hashSet };
        };
    };

    // Where an empty car, tank or aircraft really stands: [its ATL position, its world position, vectorDir, vectorUp], kept as
    // the profile's "stoodAt" so that it comes back exactly there (#1350). [] when it isn't simply parked: someone alive
    // is in it, it moves, hangs or is carried, lies on its side, is in the water, or has nothing under it
    case "readSpot": {
        _result = [];
        if !(_args isEqualType objNull && {alive _args}) exitWith {};
        if !((_args isKindOf "LandVehicle" && {!(_args isKindOf "StaticWeapon")}) || {_args isKindOf "Air"}) exitWith {};
        if ((crew _args) findIf { alive _x } > -1) exitWith {};
        if (vectorMagnitude (velocity _args) > 0.5 || {((vectorUp _args) select 2) < 0.5}) exitWith {};
        if (!isNull attachedTo _args || {!isNull isVehicleCargo _args} || {!isNull ropeAttachedTo _args}) exitWith {};
        private _at = getPosATL _args;
        if (surfaceIsWater _at && {((getPosASL _args) select 2) < 0.5}) exitWith {};
        if !([_logic, "spotHeld", [_at, _args]] call MAINCLASS) exitWith {};
        _result = [_at, getPosWorld _args, vectorDir _args, vectorUp _args];
    };

    // The spot to keep for the vehicle as it stands now: its old one while it's still there, or it would creep down a slope
    // a little at each spawn, and a new one once it was really moved or turned. [] when it isn't parked any more
    case "keepSpot": {
        _result = [_logic, "readSpot", _args] call MAINCLASS;
        private _old = [_logic, "stoodAt", []] call ALIVE_fnc_hashGet;
        if (_result isEqualTo [] || {!(_old isEqualType [] && {count _old == 4})}) exitWith {};
        private _moved = (_result select 1) vectorDiff (_old select 1);
        if (vectorMagnitude _moved < 1 && {abs (_moved select 2) < 0.5} && {((_result select 2) vectorCos (_old select 2)) > 0.996} && {((_result select 3) vectorCos (_old select 3)) > 0.996}) then { _result = +_old };
    };

    // is there ground, a floor or a deck right under this ATL position? [position, object to ignore]
    case "spotHeld": {
        _args params ["_at", ["_ignore", objNull]];
        private _asl = ATLToASL _at;
        _result = (lineIntersectsSurfaces [_asl vectorAdd [0, 0, 1], _asl vectorAdd [0, 0, -1], _ignore, objNull, true, 1, "GEOM", "ROADWAY"]) isNotEqualTo [];
    };

    // Can the vehicle stand on its kept spot again? Not when its floor has gone, or when a vehicle, a wreck, a crate, a
    // person or a wall is there by now. The walls it already stood between don't count: only what reaches well into it
    case "spotFree": {
        _args params ["_spot", "_class", "_id"];
        _spot params ["_at", "_world", "_dir", "_up"];
        _result = false;
        if !([_logic, "spotHeld", [_at]] call MAINCLASS) exitWith {};
        ([_class] call ALiVE_fnc_getVehicleBoundingBox) params ["_long", "_wide", ["_high", 2]];
        // another aircraft about to be made here; one back on its own old spot (the fifth value) stood beside this one before
        if (_class isKindOf "Air" && {!isNil "ALiVE_airSpawnRegistry"} && {
            (ALiVE_airSpawnRegistry findIf { !(_x param [4, false]) && {(_x select 2) + 60 > diag_tickTime && {(_x param [3, ""]) isNotEqualTo _id} && {(_at distance2D (_x select 0)) < (_long max _wide)}} }) > -1
        }) exitWith {};
        // of an aircraft only the body counts: people and crates may well stand under its rotor or wings, but no vehicle
        // under a plane's wings, not even one that stood there before: which of the two is made first isn't known
        private _span = [_wide min (_long * 0.3), _wide] select (_class isKindOf "Plane");
        if (_class isKindOf "Air") then { _wide = _wide min (_long * 0.3) };
        private _side = _dir vectorCrossProduct _up;
        if ((nearestObjects [ASLToAGL _world, ["AllVehicles", "ThingX"], (vectorMagnitude [_long, _wide max _span, 0]) / 2 + 2]) findIf {
            private _off = (getPosWorld _x) vectorDiff _world;
            abs (_off vectorDotProduct _dir) < _long / 2 && {abs (_off vectorDotProduct _side) < ([_wide, _wide max _span] select (_x isKindOf "AllVehicles" && {!(_x isKindOf "CAManBase")})) / 2} && {abs (_off vectorDotProduct _up) < _high / 2 + 0.5}
                && {!(_x isKindOf "Animal")} && {!(_x isKindOf "WeaponHolder")} && {!(_x isKindOf "WeaponHolderSimulated")}
                && {alive _x || {!(_x isKindOf "CAManBase")}}
        } > -1) exitWith {};
        // lines through its body at two heights, both ways, as a line that starts inside an object doesn't see it
        private _blocked = false;
        {
            private _height = _up vectorMultiply (_x * _high);
            private _corner = [[1, 1], [1, -1], [-1, -1], [-1, 1]] apply {
                _world vectorAdd _height vectorAdd (_dir vectorMultiply ((_x select 0) * _long * 0.35)) vectorAdd (_side vectorMultiply ((_x select 1) * _wide * 0.35))
            };
            _blocked = [[0, 2], [2, 0], [1, 3], [3, 1], [0, 3], [3, 0], [1, 2], [2, 1], [0, 1], [1, 0], [2, 3], [3, 2]] findIf {
                (lineIntersectsSurfaces [_corner select (_x select 0), _corner select (_x select 1), objNull, objNull, true, 5, "GEOM", "NONE"]) findIf {
                    !isNull (_x select 2) || {!isNull (_x select 3)}
                } > -1
            } > -1;
            if (_blocked) exitWith {};
        } forEach [0, -0.2];
        _result = !_blocked;
    };

    case "clearVehicleAssignments": {
        // remove this vehicle from referenced entities
        private _entitiesInCommandOf = [_logic,"entitiesInCommandOf"] call ALIVE_fnc_hashGet;
        private _entitiesInCargoOf = [_logic,"entitiesInCargoOf"] call ALIVE_fnc_hashGet;

        private _profilesById = [ALiVE_profileHandler,"profilesById"] call ALiVE_fnc_hashGet;
        {
            {
                private _entityProfile = _profilesById get _x;

                if (!isnil "_entityProfile") then {
                    [_entityProfile,_logic] call ALIVE_fnc_removeProfileVehicleAssignment;
                };
            } foreach _x;
        } foreach [+_entitiesInCommandOf, +_entitiesInCargoOf]; // copies: the helper shrinks both as it goes

        // reset data
        [_logic,"vehicleAssignments", [] call ALIVE_fnc_hashCreate] call ALIVE_fnc_hashSet;
        [_logic,"entitiesInCommandOf", []] call ALIVE_fnc_hashSet;
        [_logic,"entitiesInCargoOf", []] call ALIVE_fnc_hashSet;
    };

    case "mergePositions": {
        private _profileID = _logic select 2 select 4;      //[_logic,"profileID"] call ALIVE_fnc_hashGet;
        private _position = _logic select 2 select 2;       //[_logic,"position"] call ALIVE_fnc_hashGet;
        private _assignments = _logic select 2 select 7;    //[_logic,"vehicleAssignments"] call ALIVE_fnc_hashGet;

        //["VEHICLE %1 mergePosition: %2",_logic select 2 select 4,_position] call ALIVE_fnc_dump;

        if ((_assignments select 1) isnotequalto []) then {
            [_assignments,_position] call ALIVE_fnc_profileVehicleAssignmentsSetAllPositions;
        };
    };

    case "spawn": {
        private [
            "_debug","_side","_vehicleClass","_vehicleType","_position","_side","_direction","_damage",
            "_fuel","_ammo","_engineOn","_profileID","_active","_vehicleAssignments","_cargo","_cargoItems",
            "_special","_vehicle","_eventID","_speed","_velocity","_paraDrop","_parachute","_soundFlyover",
            "_locked","_slingload","_slinging"
        ];

        _debug = _logic select 2 select 0;              //[_logic,"debug"] call ALIVE_fnc_hashGet;
        _vehicleClass = _logic select 2 select 11;      //[_logic,"vehicleClass"] call ALIVE_fnc_hashGet;
        _vehicleType = _logic select 2 select 6;        //[_logic,"objectType"] call ALIVE_fnc_hashGet;
        _position = _logic select 2 select 2;           //[_logic,"position"] call ALIVE_fnc_hashGet;
        _side = _logic select 2 select 3;               //[_logic,"side"] call ALIVE_fnc_hashGet;
        _direction = _logic select 2 select 12;         //[_logic,"direction"] call ALIVE_fnc_hashGet;
        _damage = _logic select 2 select 16;            //[_logic,"damage"] call ALIVE_fnc_hashGet;
        _fuel = _logic select 2 select 13;              //[_logic,"fuel"] call ALIVE_fnc_hashGet;
        _ammo = _logic select 2 select 14;              //[_logic,"ammo"] call ALIVE_fnc_hashGet;
        _engineOn = _logic select 2 select 15;          //[_logic,"engineOn"] call ALIVE_fnc_hashGet;
        _profileID = _logic select 2 select 4;          //[_logic,"profileID"] call ALIVE_fnc_hashGet;
        _active = _logic select 2 select 1;             //[_logic,"active"] call ALIVE_fnc_hashGet;
        _vehicleAssignments = _logic select 2 select 7; //[_logic,"vehicleAssignments"] call ALIVE_fnc_hashGet;
        _cargo = _logic select 2 select 27;             //[_logic,"cargo"] call ALIVE_fnc_hashGet;

        _slingload = _logic select 2 select 28;     // [_logic, "slingload", []] call ALIVE_fnc_HashGet;
        _slung = _logic select 2 select 29;         // [_logic, "slung", []] call ALIVE_fnc_HashGet;
        _isSPE = _logic select 2 select 30;         // [_logic, "isSPE", false] call ALIVE_fnc_HashGet;
        _aiBehaviour = _logic select 2 select 31;   // [_logic, "aiBehaviour", false] call ALIVE_fnc_HashGet;
        
        _paraDrop = false;

        _locked = [_logic,"locked", false] call ALIVE_fnc_HashGet;

        // not already active and spawning has not yet been triggered
        if (!_active && {!_locked}) then {

            //Indicate spawn has been triggered and lock profile during spawn in case it is an asynchronous call
            [_logic,"locked", true] call ALIVE_fnc_HashSet;

            // determine a suitable spawn position
            [_logic] call ALIVE_fnc_profileGetGoodSpawnPosition;
            _position = +(_logic select 2 select 2); //[_entityProfile,"position"] call ALIVE_fnc_hashGet;
            _special = "NONE";
            // a car or tank made on a ship's deck (Start From Ship: the vehicle waits on a helipad for its lift)
            private _onDeck = false;

            if (tolower _vehicleType == "ship") then {
                // Profiles store ATL, but createVehicle expects AGL for boats
                if (count _position == 2) then { _position pushBack 0; };
                if (surfaceIsWater _position && {(_position select 2) != 0}) then {
                    _position = ASLToAGL (ATLToASL _position);
                };
            };

            //["SPAWN VEHICLE [%1] pos: %2",_profileID,_position] call ALIVE_fnc_dump;

            // An empty vehicle that really stood somewhere comes back exactly there (#1350), when nothing has moved its profile
            // since and the spot is still free. One with a crew, and one ALiVE placed itself, get a spot looked for below
            private _stoodAt = [_logic, "stoodAt", []] call ALIVE_fnc_hashGet;
            if !(_stoodAt isEqualType [] && {count _stoodAt == 4}) then { _stoodAt = [] };
            if (_stoodAt isNotEqualTo [] && {(_vehicleAssignments select 1) isNotEqualTo []}) then {
                // an AI crew has it now: from here on it is parked as any other
                [_logic, "stoodAt", []] call ALIVE_fnc_hashSet;
                _stoodAt = [];
            };
            if (_stoodAt isNotEqualTo [] && {_isSPE || {_slung isNotEqualTo []} || {(_position distance2D (_stoodAt select 0)) > 1} || {!([_logic, "spotFree", [_stoodAt, _vehicleClass, _profileID]] call MAINCLASS)}}) then { _stoodAt = [] };

            // spawn the unit
            if (_stoodAt isNotEqualTo []) then {
                _position = +(_stoodAt select 0);
                _special = "CAN_COLLIDE";
                // no other aircraft is to be given this spot meanwhile
                if (_vehicleClass isKindOf "Air") then {
                    if (isNil "ALiVE_airSpawnRegistry") then { ALiVE_airSpawnRegistry = [] };
                    ALiVE_airSpawnRegistry pushBack [_position, _vehicleClass, diag_tickTime, _profileID, true];
                };
            } else {
            if (_vehicleType == "Helicopter" || {_vehicleType == "Plane"}) then {
                if(_engineOn) then {
                    _special = "FLY";

                    // Place them high enough so they don't crash
                    if ((_position select 2) < 50) then {_position set [2,300]};

                    // Airborne-ingress deconfliction. This engine-on "FLY" branch is the one air-spawn
                    // path that did NOT consult the shared occupancy registry: the engine-off branch below
                    // (and ATO's launch + safeReposition) all route through ALiVE_fnc_findAirSpawnPosition,
                    // which reserves the chosen spot in ALiVE_airSpawnRegistry for 60s so near-simultaneous
                    // spawns never land on the same point. A LOGCOM air delivery / reinforcement spawns
                    // engine-on and hits THIS branch, so two concurrent deliveries (or a delivery descending
                    // onto a just-registered parking slot) were placed on top of each other and detonated on
                    // contact. Keep this branch's own altitude (a real airborne ingress, not a parked
                    // airframe) but honour the same registry: reject the ingress point when it is within
                    // separation of a live registry entry OR a live air object BOTH in 2D AND within ~50m
                    // vertically (so a ground-parked airframe far below never blocks it, and the ATO
                    // flying-start launch at its own altitude is not spuriously nudged), spiral outward to a
                    // clear spot at the SAME altitude, then reserve it. A solo delivery is clear at once and
                    // unchanged, so the working plane fly-in adoption path is untouched.
                    if (!_isSPE) then {
                        if (isNil "ALiVE_airSpawnRegistry") then { ALiVE_airSpawnRegistry = []; };
                        private _nowFly = diag_tickTime;
                        ALiVE_airSpawnRegistry = ALiVE_airSpawnRegistry select { (_x select 2) + 60 > _nowFly };
                        private _flyBbox = [_vehicleClass] call ALiVE_fnc_getVehicleBoundingBox;
                        private _flySep = (((_flyBbox select 0) max (_flyBbox select 1)) + 6) max 30;
                        private _origFlyPos = +_position;
                        private _fnc_flyClear = {
                            params ["_p"];
                            private _pz = _p select 2;
                            if (ALiVE_airSpawnRegistry findIf { (_p distance2D (_x select 0)) < _flySep && {abs (_pz - ((_x select 0) select 2)) < 50} } >= 0) exitWith { false };
                            (nearestObjects [_p, ["Air"], _flySep] findIf { (alive _x) && {abs (_pz - ((getPosATL _x) select 2)) < 50} }) < 0
                        };
                        if !([_position] call _fnc_flyClear) then {
                            private _flyAlt = _position select 2;
                            private _flyFound = false;
                            for "_ring" from 1 to 6 do {
                                if (_flyFound) exitWith {};
                                private _ringDist = _flySep * _ring;
                                for "_ang" from 0 to 330 step 30 do {
                                    private _cand = _position getPos [_ringDist, _ang];
                                    _cand set [2, _flyAlt];
                                    if ([_cand] call _fnc_flyClear) exitWith {
                                        _position = _cand;
                                        _flyFound = true;
                                    };
                                };
                            };
                        };
                        ALiVE_airSpawnRegistry pushBack [_position, _vehicleClass, _nowFly];
                        if (_debug) then {
                            ["AIR-DECONFLICT [%1]: ingress=%2 -> final=%3 nudged=%4 (registry=%5 nearAir=%6 sep=%7m)", _vehicleClass, _origFlyPos, _position, !(_position isEqualTo _origFlyPos), count ALiVE_airSpawnRegistry, count (nearestObjects [_position, ["Air"], _flySep]), round _flySep] call ALIVE_fnc_dump;
                        };
                    };

                    if (_debug) then {
                        ["SPAWN VEHICLE IN AIR [%1] pos: %2",_profileID,_position] call ALIVE_fnc_dump;
                    };

                }else{
                    _special = "CAN_COLLIDE";

                    // Check to see if placed on carrier/ship
                    if !([_position] call ALiVE_fnc_nearShip) then {
                        // Run the unified air spawn validator (#850).
                        // Profile coords may be stale - world state can
                        // shift between virtualise and de-virtualise
                        // (other vehicles, IED clutter, mod-added
                        // objects). When the validator finds a clear
                        // spot in range, use it; otherwise fall back
                        // to the profile position with the existing
                        // vehicleSpawnSettleSeconds safety window.
                        // A profile kept on its exact spot (isSPE: a Player FOB's helicopter on its pad or
                        // plane on its taxiway) still looks for a clear spot when a vehicle or wreck now
                        // stands where it was, rather than being made inside it.
                        private _spotTaken = _isSPE && {
                            private _bbT = [_vehicleClass] call ALiVE_fnc_getVehicleBoundingBox;
                            ((nearestObjects [_position, ["AllVehicles"], ((_bbT select 0) max (_bbT select 1)) * 0.55]) findIf { !(_x isKindOf "CAManBase") }) > -1
                        };
                        if (!_isSPE || {_spotTaken}) then {
                            // Pass this profile's id as the registry owner token so its OWN prior
                            // reservation does not evict it on respawn (objNull ownVeh - the vehicle is
                            // not created yet on this spawn path).
                            //
                            // Also hand over this profile's OWN crew as non-obstacles. A crewed profile
                            // spawns its crew FIRST, standing on the exact spot the vehicle is validated
                            // against, so the aircraft's own pilots rejected its own helipad and it
                            // cascaded onto open ground (leaving the pad empty). They are moved into the
                            // hull moments later, so they never really occupy it. A SIBLING's crew is not
                            // in this list and still blocks, so deconfliction is unaffected.
                            private _ownCrew = [];
                            {
                                private _entProfile = [ALIVE_profileHandler, "getProfile", (_x select 1)] call ALIVE_fnc_profileHandler;
                                if (!isNil "_entProfile" && {_entProfile isEqualType []} && {(_entProfile select 2 select 5) == "entity"}) then {
                                    private _grp = [_entProfile,"group"] call ALiVE_fnc_hashGet;
                                    if (!isNil "_grp" && {_grp isEqualType grpNull} && {!isNull _grp}) then {
                                        _ownCrew append (units _grp);
                                    };
                                };
                            } forEach (([_logic,"vehicleAssignments"] call ALiVE_fnc_hashGet) param [2, []]);
                            private _airResult = [_vehicleClass, _position, 200, "auto", objNull, _profileID, _ownCrew] call ALiVE_fnc_findAirSpawnPosition;
                            if (count _airResult >= 2) then {
                                _position = _airResult select 0;
                                _direction = _airResult select 1;
                            };
                        };
                        _position set [2,0.5];
                    } else {
                       // _special = "NONE";
                        if (_debug) then {
                            ["SPAWN VEHICLE ON SHIP [%1] pos: %2",_profileID,_position] call ALIVE_fnc_dump;
                        };
                    };
                };
            } else {

                if ((_position select 2) > 300) then {
                    _paraDrop = true;

                }else{

                    if (tolower _vehicleType == "ship") then {
                        // #943 - boats need NAVIGABLE water, not just a wet surface.
                        // The old blind findSafePos re-roll accepted ankle-deep surf
                        // (waterMode 2 has no depth requirement - the keel grounds
                        // and the hull never moves again) and its malformed
                        // one-element default parameter teleported the boat to the
                        // map centre when the search failed. Keep the profile
                        // position when it is already deep enough; otherwise search
                        // outward for water with ~2 m of depth and, failing that,
                        // keep the unmoved profile position.
                        private _fnc_isNavigable = {
                            params ["_p"];
                            (surfaceIsWater _p) && {(getTerrainHeightASL _p) < -2}
                        };
                        if !([_position] call _fnc_isNavigable) then {
                            private _candidate = [_position, 0, 50, 10, 2, 5, 0, [], [_position,_position]] call BIS_fnc_findSafePos;
                            if ([_candidate] call _fnc_isNavigable) then {
                                _position = _candidate;
                            } else {
                                private _deepWater = [];
                                for "_r" from 50 to 300 step 50 do {
                                    for "_a" from 0 to 330 step 30 do {
                                        private _sample = _position getPos [_r, _a];
                                        if ([_sample] call _fnc_isNavigable) exitWith { _deepWater = _sample; };
                                    };
                                    if (count _deepWater > 0) exitWith {};
                                };
                                if (count _deepWater > 0) then { _position = _deepWater; };
                            };
                        };
                    } else {
                        // Switch to the unified spawn-position validator
                        // (#850 fix). Returns [_pos, _dir] with side-of-road
                        // lateral offset, bbox-aware footprint clearance,
                        // and full obstacle-table rejection. Falls back to
                        // the original profile position when no safe spot
                        // is found in the search radius - the existing
                        // 5 s allowDamage window catches the residual
                        // bad-spawn cases.
                        // A static weapon over water near a ship stands on its deck (an MK41 launcher on a USS
                        // Liberty). The validator rejects any spot over water and would move it ashore to the
                        // nearest road or field, so it keeps its stored position and direction, as an aircraft
                        // on a carrier does; the height is the owning module's to restore (mil_artillery puts
                        // a launcher back on its deck). A car or tank there is put on the deck below once made
                        private _onShip = (surfaceIsWater _position) && {[_position] call ALiVE_fnc_nearShip};
                        _onDeck = _onShip && {tolower _vehicleType != "staticweapon"};
                        if (_onShip && {_debug}) then {
                            ["SPAWN STATIC WEAPON ON SHIP [%1] pos: %2",_profileID,_position] call ALIVE_fnc_dump;
                        };
                        // a profile marked exactPosition (a static weapon a player built at a FOB) is made
                        // where it was put, not moved by the validator
                        if (!_isSPE && {!_onShip} && {!([_logic,"exactPosition",false] call ALIVE_fnc_hashGet)}) then {
                            // Pass the profile's stored direction so Stage 1
                            // (centre accept) preserves the original parking
                            // orientation instead of rotating the vehicle to
                            // a random heading. Stages 2 / 3 still override
                            // with their own direction (road-aligned / random).
                            private _spawnResult = [_vehicleClass, _position, 100, "auto", _direction] call ALiVE_fnc_findVehicleSpawnPosition;
                            if (count _spawnResult >= 2) then {
                                _position = _spawnResult select 0;
                                _direction = _spawnResult select 1;
                            };
                            // else: keep the original position + later
                            // direction logic; allowDamage window covers it.
                        };

                        // Direction fallback / refinement. Only run when
                        // the unified validator didn't already supply a
                        // direction (SPE branch above, or empty result).
                        if (!_onShip && {_direction == 0 || _isSPE}) then {
                            _roads = _position nearRoads 25;
                            if (count _roads > 0) then {
                                _roadsConnected = roadsConnectedTo (_roads select 0);
                                if (!isnil "_roadsConnected" && {count _roadsConnected > 1}) then {
                                    _roads = _roadsConnected;
                                    _direction = (_roads select 0) getDir (_roads select 1);
                                } else {
                                    if (count _roads > 1) then {
                                        _direction = (_roads select 0) getDir (_roads select 1);
                                    };
                                };
                            };
                        };
                       // Update the direction of static weapons!
                        if (_vehicleType == "StaticWeapon" || _isSPE) then {
                       	  _direction = _logic select 2 select 12;
                        };
                    };
                    
                    //_position set [2,0.5];
                    _special = "CAN_COLLIDE";
                };
            };
            };

            // A static gun made on a low bank, like Khe Sanh's paddy dykes, is wrecked or rolls off it and lands
            // on its side, even with damage switched off (26 of 36 destroyed on dykes, most of the rest tilted).
            // One on the ground over something low (under 3 m: a bank, a wall) is made on the nearest clear,
            // flat ground within 6 m instead, clear for a metre each side so it doesn't clip the bank's edge.
            // A gun on a roof or a deck is left where it is.
            // [position, object to ignore, only if on a bump] returns that spot, or [] to leave it
            private _fnc_gunSpot = {};
            private _isLowGun = (_vehicleClass isKindOf "StaticWeapon") && {(_position param [2, 0]) < 0.5};
            if (_isLowGun) then {
                _fnc_gunSpot = {
                    params ["_from", "_ignore", "_onlyOnBump"];
                    // height of whatever is straight below, 0 when it is the terrain itself
                    private _fnc_under = {
                        private _h = lineIntersectsSurfaces [AGLToASL (_this vectorAdd [0, 0, 6]), AGLToASL (_this vectorAdd [0, 0, -1]), _ignore, objNull, true, 1, "GEOM", "NONE"];
                        if (_h isEqualTo []) exitWith { 0 };
                        if (isNull ((_h select 0) select 2) && {isNull ((_h select 0) select 3)}) exitWith { 0 };
                        ((ASLToAGL ((_h select 0) select 0)) select 2)
                    };
                    _from = [_from select 0, _from select 1, 0];
                    private _bump = _from call _fnc_under;
                    if (_onlyOnBump && {_bump < 0.15 || {_bump > 3}}) exitWith { [] };
                    private _spot = [];
                    {
                        private _r = _x;
                        {
                            private _p = if (_r == 0) then { _from } else { _from getPos [_r, _x] };
                            if (!surfaceIsWater _p && {((surfaceNormal _p) select 2) > 0.97} && {(_p call _fnc_under) == 0} && {[0, 90, 180, 270] findIf { ((_p getPos [1, _x]) call _fnc_under) != 0 } < 0}) exitWith { _spot = _p };
                        } forEach ([[0], [0, 45, 90, 135, 180, 225, 270, 315]] select (_r > 0));
                        if (_spot isNotEqualTo []) exitWith {};
                    } forEach [0, 2, 3, 4, 6];
                    _spot
                };
                // a gun built at a FOB (exactPosition) is made where the player put it; only the watch below,
                // for one that tips over, may still move it
                private _spot = [[_position, objNull, true] call _fnc_gunSpot, []] select ([_logic,"exactPosition",false] call ALIVE_fnc_hashGet);
                if (_spot isNotEqualTo []) then { _position = _spot };
            };

            // #1145: a BM-21 made beside a rock or a tree had its wheels and body wrecked as it appeared, with
            // damage switched off (overall damage stayed 0, so the settle check below missed it); it could not
            // move, the crew got out, and the gun stood empty. Until it settles, a part damaged anyway is put
            // straight back as it was made (or as the profile's own damage restored it below). Made and guarded
            // in one step, so a pause in this script can't leave it unprotected. Taken off at the settle check.
            private _exactSpot = _stoodAt isEqualTo [] && {[_logic, "exactPosition", false] call ALIVE_fnc_hashGet} && {_vehicleClass isKindOf "LandVehicle"} && {_special == "CAN_COLLIDE"} && {!surfaceIsWater _position};
            isNil {
                _vehicle = createVehicle [_vehicleClass, _position, [], 0, _special];
                // on its old spot as it stood, before anything can move: turned a moment later, it could catch a barn's wall
                if (_stoodAt isNotEqualTo []) then {
                    _vehicle setVectorDirAndUp [_stoodAt select 2, _stoodAt select 3];
                    _vehicle setPosWorld (_stoodAt select 1);
                };
                // one kept on its exact spot (exactPosition: a mortar, a gun at a FOB, a tank in a dug position) is turned and
                // set down in the same step, not made facing north and turned a moment later
                if (_exactSpot) then {
                    private _spot = [_position select 0, _position select 1, _position param [2, 0]];
                    _vehicle setDir _direction;
                    // on a floor or a roof it stands level
                    _vehicle setVectorUp ([surfaceNormal _position, [0, 0, 1]] select ((_spot select 2) > 0.5));
                    _vehicle setPosATL _spot;
                    // on a slope the game sets a tilted one down some way off the place it's given: make up for that
                    private _off = _spot vectorDiff (getPosATL _vehicle);
                    _off set [2, 0];
                    if (vectorMagnitude _off < 2) then { _vehicle setPosATL (_spot vectorAdd _off) };
                    // kept for "despawn", so what's left of it can't add up
                    _vehicle setVariable ["ALiVE_exactSpot", [_spot, _direction]];
                };
                // marked as this profile's from the start (#1210): Player Logistics saves any vehicle with no profile id,
                // and filling the cargo below gave it a look before the id was set further down, so it saved every
                // profile-spawned vehicle with cargo and made it again on load
                _vehicle setVariable ["profileID", _profileID];
                // under Guard, the opt-outs of mods that drive or crew ground vehicles (#1255, #1256), set before
                // the mod's own init sees the vehicle
                ["vehicle", [_vehicle]] call ALiVE_fnc_modConflicts;
                _vehicle allowDamage false;
                _vehicle setVariable ["ALiVE_spawnHits", (getAllHitPointsDamage _vehicle) param [2, []]];
                _vehicle setVariable ["ALiVE_spawnGuardEH", _vehicle addEventHandler ["Dammaged", {
                    params ["_v", "", "", "_index"];
                    if (_index < 0 || {_v getVariable ["ALiVE_spawnHitsOff", false]}) exitWith {};
                    private _was = (_v getVariable ["ALiVE_spawnHits", []]) param [_index, 0];
                    if ((_v getHitIndex _index) > _was) then {
                        private _off = !isDamageAllowed _v;
                        if (_off) then { _v allowDamage true };
                        _v setHitIndex [_index, _was];
                        if (_off) then { _v allowDamage false };
                    };
                }]];
            };

            // createVehicle puts a car at sea on the sea bed, under the ship: stand it on the deck straight
            // below, found by looking down from above the ship. A group's vehicles are spread around its
            // position, so one can come out past the deck's edge: then the deck is looked for closer to the ship
            if (_onDeck) then {
                private _fnc_deck = {
                    private _h = lineIntersectsSurfaces [[_this select 0, _this select 1, 60], [_this select 0, _this select 1, -1], _vehicle, objNull, true, 1, "GEOM", "NONE"];
                    _h select { !isNull (_x select 2) || {!isNull (_x select 3)} }
                };
                private _hits = _position call _fnc_deck;
                if (_hits isEqualTo []) then {
                    private _ships = nearestObjects [[_position select 0, _position select 1, 0], ["StaticShip"], 300];
                    if (_ships isNotEqualTo []) then {
                        private _toShip = _position getDir (_ships select 0);
                        for "_step" from 5 to 100 step 5 do {
                            _hits = (_position getPos [_step, _toShip]) call _fnc_deck;
                            // the edge is found: 10 m further in, so the vehicle is not left hanging over it
                            if (_hits isNotEqualTo []) exitWith {
                                private _in = (_position getPos [_step + 10, _toShip]) call _fnc_deck;
                                if (_in isNotEqualTo []) then { _hits = _in };
                            };
                        };
                    };
                };
                if (_hits isNotEqualTo []) then {
                    _vehicle setVelocity [0, 0, 0];
                    _vehicle setPosASL (((_hits select 0) select 0) vectorAdd [0, 0, 0.3]);
                };
                if (_debug) then {
                    ["SPAWN VEHICLE ON SHIP DECK [%1] %2 at %3 ASL", _profileID, _vehicleClass, getPosASL _vehicle] call ALIVE_fnc_dump;
                };
            };

            // #1024 - retain the bottom-resting hull fallback for legacy profiles.
            // Boat creation uses AGL, so zero-height water-search results already
            // spawn at the surface. Only lift a hull resting on the bed; preserve
            // submarines between the bed and surface and boats above the water.
            if (tolower _vehicleType == "ship") then {
                private _createdASL = getPosASL _vehicle;
                private _bed = getTerrainHeightASL _createdASL;
                if (surfaceIsWater _createdASL
                    && {(_createdASL select 2) < -0.5}
                    && {((_createdASL select 2) - _bed) < 0.5}) then {
                    _vehicle setPosASL [_createdASL select 0, _createdASL select 1, 0];
                    if (_debug) then {
                        ["Profile [%1] ship lifted off the bottom: was %2 ASL over bed %3, now at the waterline",
                            _profileID, _createdASL select 2, _bed] call ALIVE_fnc_dump;
                    };
                };
            };
            if (_stoodAt isEqualTo [] && {!_exactSpot}) then { _vehicle setDir _direction };
            // For its first 15 seconds a low gun that tips over anyway is stood level again, facing the same way,
            // on clear ground near where it lies (or where it lies, when there is none)
            if (_isLowGun) then {
                [_vehicle, _direction, _fnc_gunSpot] spawn {
                    params ["_gun", "_dir", "_fnc_gunSpot"];
                    {
                        sleep _x;
                        if (isNull _gun || {!alive _gun}) exitWith {};
                        if (((vectorUp _gun) select 2) < 0.94 && {local _gun}) then {
                            private _spot = [getPosATL _gun, _gun, false] call _fnc_gunSpot;
                            _gun setVelocity [0, 0, 0];
                            if (_spot isNotEqualTo []) then { _gun setPosATL _spot };
                            _gun setVectorUp [0, 0, 1];
                            _gun setDir _dir;
                        };
                    } forEach [1, 2, 3, 4, 5];
                };
            };
            _vehicle setFuel _fuel;
            _vehicle engineOn _engineOn;

            // #460 - a self-operating UAV airframe must come up with its own AI operator.
            // createVehicle never seats UAV crew, so a delivered/adopted drone spawns
            // pilotless; the virtual simulator then commands it engine-on toward its fly-in
            // waypoint and it materialises airborne at the air floor with nobody to fly it,
            // lost within seconds (RPT: a delivered B_T_UAV_03 crashed ~18s after spawn,
            // the engine self-attributing the loss as "by B_T_UAV_03 (side UNKNOWN)").
            // createVehicleCrew only fills EMPTY seats -> a no-op for a manned airframe that
            // already has one. isKindOf "UAV" alone misses drones whose base does not inherit
            // UAV (e.g. the Darter), so pair it with the isUav config check -- the idiom ATO
            // already uses for its own createVehicleCrew self-create path.
            if (_vehicleClass isKindOf "UAV" || {getNumber (configFile >> "CfgVehicles" >> _vehicleClass >> "isUav") == 1}) then {
                createVehicleCrew _vehicle;
            };

            // #460 / #441 - restore a pylon loadout a module captured before
            // virtualisation (e.g. ATO adopting an editor-placed aircraft).
            // createVehicle only ever gives the config default, so reapply the
            // stored magazines to keep a custom Arsenal loadout across the
            // despawn / spawn cycle. A no-op for profiles that never stored one.
            private _pylonLoadout = [_logic, "pylonLoadout", []] call ALIVE_fnc_HashGet;
            if (count _pylonLoadout > 0) then {
                { _vehicle setPylonLoadOut [_forEachIndex + 1, _x] } forEach _pylonLoadout;
                if (_debug) then {
                    ["Profile [%1] restored pylon loadout: %2", _profileID, _pylonLoadout] call ALIVE_fnc_dump;
                };
            };

            // mil_placement vehicles (active + reserve) are tagged with
            // `ALiVE_reserveLocked` at placement when the cluster's
            // `reserveEmptyVehicleLocked` attribute is on. Honour the
            // flag here only when the vehicle is empty - locking a
            // crewed vehicle would block the crew AI from driving it
            // (lock 2 only allows AI from the vehicle's own group,
            // which empty-reserve crew aren't in by the time they
            // moveIn). The activation flow unlocks the vehicle
            // explicitly before crew arrives, and this re-lock gate
            // catches future virtualisation cycles where the vehicle
            // re-spawns empty (crew profile killed, vehicle preserved).
            private _reserveLockFlag = [_logic, "ALiVE_reserveLocked", false] call ALiVE_fnc_HashGet;
            // The crew aren't in yet: they're put in further down, from the profile's crew
            // assignments. Counting only who's aboard read every vehicle as empty, so crewed ones
            // were locked too, and a player could never take one after killing its crew.
            private _crewCount = (count crew _vehicle) + (count (_vehicleAssignments select 1));
            if (_reserveLockFlag && _crewCount == 0) then {
                _vehicle lock 2;
            };
            if ((!isNil "ALiVE_sys_profile_debug" && {ALiVE_sys_profile_debug})
                && {!isNil "ALiVE_vehicleSpawn_debug" && {ALiVE_vehicleSpawn_debug}}) then {
                ["[ALiVE VehSpawn DEBUG] LOCK-CHECK class=%1 pos=%2 reserveLockFlag=%3 crewCount=%4 action=%5 lockedNow=%6 nearestLocation=%7",
                    _vehicleClass, getPosATL _vehicle, _reserveLockFlag,
                    _crewCount,
                    if (_reserveLockFlag && _crewCount == 0) then {"applied lock 2"} else {"no change"},
                    locked _vehicle,
                    text (nearestLocation [getPos _vehicle, ""])] call ALiVE_fnc_dump;
            };

            // #850 diagnostic. When both ALiVE_sys_profile_debug and
            // ALiVE_vehicleSpawn_debug are on, tag the vehicle with its
            // spawn time and attach Killed/HandleDamage handlers + a
            // periodic state monitor. The monitor exists because
            // earlier testing showed vehicles dying INSIDE the allowDamage
            // false window without the HandleDamage EH firing - meaning
            // something is bypassing both allowDamage and the damage event
            // chain (engine-level destruction from terrain clip / out-of-
            // bounds is the leading hypothesis). The 1 s tick logs damage /
            // alive / position so the exact transition can be pinpointed.
            if ((!isNil "ALiVE_sys_profile_debug" && {ALiVE_sys_profile_debug})
                && {!isNil "ALiVE_vehicleSpawn_debug" && {ALiVE_vehicleSpawn_debug}}) then {
                _vehicle setVariable ["ALiVE_spawnTime", time];
                _vehicle setVariable ["ALiVE_spawnPos", _position];
                _vehicle addEventHandler ["Killed", {
                    params ["_unit"];
                    private _spawnTime = _unit getVariable ["ALiVE_spawnTime", -1];
                    private _spawnPos = _unit getVariable ["ALiVE_spawnPos", [0,0,0]];
                    ["[ALiVE VehSpawn DEBUG] KILLED class=%1 spawnPos=%2 deathPos=%3 elapsed=%4s",
                        typeOf _unit, _spawnPos, getPosATL _unit, (if (_spawnTime >= 0) then {time - _spawnTime} else {-1})] call ALiVE_fnc_dump;
                }];
                _vehicle addEventHandler ["HandleDamage", {
                    params ["_unit", "", "_damage"];
                    private _spawnTime = _unit getVariable ["ALiVE_spawnTime", -1];
                    if (_damage > 0.05 && {(time - _spawnTime) < 60}) then {
                        if !(_unit getVariable ["ALiVE_firstDamageLogged", false]) then {
                            _unit setVariable ["ALiVE_firstDamageLogged", true];
                            ["[ALiVE VehSpawn DEBUG] DAMAGED class=%1 spawnPos=%2 currentPos=%3 damage=%4 elapsed=%5s",
                                typeOf _unit, _unit getVariable ["ALiVE_spawnPos", [0,0,0]],
                                getPosATL _unit, _damage, time - _spawnTime] call ALiVE_fnc_dump;
                        };
                    };
                    _damage
                }];

                // Periodic state monitor - 1 s tick for first 30 s. Catches
                // the exact frame when alive flips false / damage spikes,
                // even when allowDamage=false should have prevented it.
                _vehicle setVariable ["ALiVE_monitorTick", 0];
                [{
                    params ["_args", "_handle"];
                    _args params ["_v"];
                    if (isNull _v) exitWith { [_handle] call CBA_fnc_removePerFrameHandler };
                    private _spawnTime = _v getVariable ["ALiVE_spawnTime", time];
                    private _tick = _v getVariable ["ALiVE_monitorTick", 0];
                    private _elapsed = time - _spawnTime;
                    ["[ALiVE VehSpawn DEBUG] MONITOR class=%1 tick=%2 elapsed=%3s alive=%4 damage=%5 pos=%6 vel=%7",
                        typeOf _v, _tick, _elapsed, alive _v, damage _v,
                        getPosATL _v, vectorMagnitude (velocity _v)] call ALiVE_fnc_dump;
                    _v setVariable ["ALiVE_monitorTick", _tick + 1];
                    if (_elapsed > 30 || {!alive _v}) then {
                        [_handle] call CBA_fnc_removePerFrameHandler;
                    };
                }, 1, [_vehicle]] call CBA_fnc_addPerFrameHandler;
            };

            // FLY ignores height on vehicle creation, reset position
            if (_special isEqualTo "FLY")  then {
                _vehicle setPosATL _position;

                // give airplane a push. changing direction, position
                // reset its velocity
                if (_vehicleType isEqualTo "Plane") then {
                    _speed = 200;
                    _vehicle setVelocity [
                        (sin _direction) * _speed,
                        (cos _direction) * _speed,
                        0.1
                    ];
                };
            };

            if(count _cargo > 0) then {
                _cargoItems = [];
                _cargoItems = _cargoItems + _cargo;
                [ALiVE_SYS_LOGISTICS,"fillContainer",[_vehicle,_cargoItems]] call ALiVE_fnc_Logistics;
            };

            // the ACE cargo it had when it last despawned or was saved (#1186)
            private _aceCargo = [_logic, "aceCargo", ""] call ALIVE_fnc_hashGet;
            if (_aceCargo isEqualType [] && {!isNil "ALiVE_fnc_logistics"}) then {
                [objNull, "aceCargoWrite", [_vehicle, _aceCargo]] call ALiVE_fnc_logistics;
            };

            // The weapons, magazines, items and backpacks in its inventory when it last despawned or was saved
            // (#1202). A profiled vehicle got its class's inventory back every time it spawned, so what players
            // had put in it or taken out was lost when they left the area and at every restart. With none
            // saved it keeps what it comes with, and that is noted so only a changed inventory is kept.
            private _inventory = [_logic, "inventory", ""] call ALIVE_fnc_hashGet;
            // In one go (isNil): a frame passing in the middle let ACE's rope (below) in between, and it was missed
            private _inventoryThen = [];
            isNil {
            if (_inventory isEqualType [] && {count _inventory == 4}) then {
                clearWeaponCargoGlobal _vehicle; clearMagazineCargoGlobal _vehicle; clearItemCargoGlobal _vehicle; clearBackpackCargoGlobal _vehicle;
                {
                    private _add = _x;
                    (_inventory select _forEachIndex) params [["_types", []], ["_counts", []]];
                    { if (_x isEqualType "" && {(_counts param [_forEachIndex, 0]) isEqualType 0}) then { [_vehicle, _x, _counts select _forEachIndex] call _add } } forEach _types;
                } forEach [
                    { params ["_v", "_t", "_n"]; _v addWeaponCargoGlobal [_t, _n] },
                    { params ["_v", "_t", "_n"]; _v addMagazineCargoGlobal [_t, _n] },
                    { params ["_v", "_t", "_n"]; _v addItemCargoGlobal [_t, _n] },
                    { params ["_v", "_t", "_n"]; _v addBackpackCargoGlobal [_t, _n] }
                ];
                // and what was in the backpacks, uniforms and vests (#1363); an older save doesn't have it
                private _contents = [_logic, "inventoryContents", ""] call ALIVE_fnc_hashGet;
                if (_contents isEqualType [] && {!isNil "ALiVE_fnc_logistics"}) then { [objNull, "contentsWrite", [_vehicle, _contents]] call ALiVE_fnc_logistics };
            };
            _inventoryThen = INVENTORY_NOW(_vehicle);
            // ACE still has its rope and spare to add: until it has, a save or a despawn leaves the profile's own
            // inventory and ACE cargo as they are ("despawn" below, and the profile handler's save)
            if (!isNil "ace_towing_fnc_addRopeToVehicle" || {!isNil "ace_cargo_fnc_loadItem"}) then { _vehicle setVariable ["ALiVE_profileInventoryPending", true] };
            };
            _vehicle setVariable ["ALiVE_profileInventoryPrint", hashValue _inventoryThen];
            // With ACE's Add Rope To Vehicle Inventory on, ACE puts a rope in a car, tank or boat the frame after it is
            // made, so after the lines above (#1324). That counted as a change by players and was kept, and the next
            // spawn put the kept rope back and ACE added another: one more each time it spawned and at every restart.
            // Looked at once ACE is done: a vehicle given back a kept inventory loses the new rope, any other has the
            // rope noted as what it comes with. Anything else put in or taken out meanwhile still counts as a change
            if (_vehicle getVariable ["ALiVE_profileInventoryPending", false]) then {
                [{ SLX_XEH_MACHINE select 8 }, {
                    [{
                        params ["_vehicle", "_then", "_kept"];
                        if (isNull _vehicle) exitWith {};
                        // ACE Repair's spare can come a frame after the rope
                        [{ _this setVariable ["ALiVE_profileInventoryPending", nil] }, _vehicle] call CBA_fnc_execNextFrame;
                        private _now = INVENTORY_NOW(_vehicle);
                        (_now select 2) params ["_types", "_counts"];
                        (_then select 2) params ["_typesThen", "_countsThen"];
                        // the items without the rope ACE added
                        private _typesLess = [];
                        private _countsLess = [];
                        private _added = false;
                        {
                            private _n = _counts select _forEachIndex;
                            if (!_added && {(toLower _x) in ["ace_rope6", "ace_rope12"]}) then {
                                private _i = _typesThen find _x;
                                if (_n > (if (_i > -1) then { _countsThen select _i } else { 0 })) then { _added = true; _n = _n - 1 };
                            };
                            if (_n > 0) then { _typesLess pushBack _x; _countsLess pushBack _n };
                        } forEach _types;
                        if (!_added) exitWith {};
                        if (_kept) then {
                            clearItemCargoGlobal _vehicle;
                            { _vehicle addItemCargoGlobal [_x, _countsLess select _forEachIndex] } forEach _typesLess;
                            // the uniforms and vests are new ones now: filled again (#1363)
                            if (!isNil "ALiVE_fnc_logistics") then { [objNull, "contentsWrite", [_vehicle, _now select 4]] call ALiVE_fnc_logistics };
                        } else {
                            if ([_now select 0, _now select 1, [_typesLess, _countsLess], _now select 3, _now select 4] isEqualTo _then) then {
                                _vehicle setVariable ["ALiVE_profileInventoryPrint", hashValue _now];
                            };
                        };
                    }, _this] call CBA_fnc_execNextFrame;
                }, [_vehicle, _inventoryThen, _inventory isEqualType [] && {count _inventory == 4}]] call CBA_fnc_waitUntilAndExecute;
            };

            // Profile is being slung by another profile
            If (_debug) then {
                ["VEHICLE %3 slingload: %1 slung: %2", _slingload, _slung, _profileID] call ALiVE_fnc_dump;
            };

            if(count _slingload > 0) then {

                private ["_slingloadClass","_slingloadVehicle"];

                If (_debug) then {
                    ["SPAWNING SLINGLOAD VEHICLE %1 should be carrying %2", _profileID, _slingload] call ALiVE_fnc_dump;
                };

                _slinging = false;
                _slingLoadClass = _slingload select 0;

                if (typeName _slingLoadClass == "STRING") then {

                    _slingloadVehicle = createvehicle [_slingLoadClass, position _vehicle ,[],100,"none"];
                    _cargoItems = [];
                    _cargoItems = _cargoItems + (_slingload select 1);
                    if (count _cargoItems > 0) then {
                        [ALiVE_SYS_LOGISTICS,"fillContainer",[_slingloadVehicle,_cargoItems]] call ALiVE_fnc_Logistics;
                    };
                    _slinging = _vehicle setSlingLoad _slingloadVehicle;

                } else {

                    // Another profile is being slingloaded
                    if (typeName _slingLoadClass == "ARRAY") then {
                        // Profile is being slung by another profile
                        If (_debug) then {
                            ["HELI WILL TRY TO SLINGLOAD %1", _slingloadClass select 0] call ALiVE_fnc_dump;
                        };

                        private _slingloadProfile = [ALIVE_profileHandler, "getProfile", _slingloadClass select 0] call ALIVE_fnc_profileHandler;

                        if (!isNil "_slingloadProfile") then {
                            private _slActive = _slingLoadProfile select 2 select 1;

                            if (typeName _slActive == "BOOL" && _slActive) then {
                                // Attach the slingload to the vehicle
                                _slinging = _vehicle setSlingLoad (_slingloadProfile select 2 select 10); // if profile is active, then slingload vehicle

                                if (!_slinging) then {
                                    If (_debug) then {
                                        ["%1 FAILED ATTACH %2", _profileID, (_slingloadProfile select 2 select 10)] call ALiVE_fnc_dump;
                                    };
                                    [_logic, "slingloading", false] call ALIVE_fnc_hashSet;
                                    [_logic, "slingload", []] call ALIVE_fnc_profileVehicle;
                                    [_slingloadProfile,"slung",[]] call ALIVE_fnc_profileVehicle;
                                };
                            };
                            if (typeName _slActive == "BOOL" && !_slActive) then {
                                [_slingloadProfile,"spawn"] spawn ALIVE_fnc_profileVehicle;
                            };
                        } else {
                            If (_debug) then {
                                ["%1 FAILED ATTACH AS TARGET DESTROYED?", _profileID] call ALiVE_fnc_dump;
                            };
                            [_logic, "slingloading", false] call ALIVE_fnc_hashSet;
                            [_logic, "slingload", []] call ALIVE_fnc_profileVehicle;
                        };

                    };
                };

                If (_debug) then {
                    ["SLINGLOAD VEHICLE %1 is slinging %2 : ", _profileID, _slinging, getSlingLoad _vehicle] call ALiVE_fnc_dump;
                };

                if (_slinging) then {
                    [_logic, "slingloading", true] call ALIVE_fnc_hashSet;
                } else {
                    [_logic, "slingloading", false] call ALIVE_fnc_hashSet;
                };
            };

            if(count _slung > 0) then {
                private ["_slingloadClass","_slungActive"];

                if (_debug) then {
                    ["SPAWNING SLINGLOADED VEHICLE %1 - to be slung by %2", _profileID, _slung] call ALiVE_fnc_dump;
                };

                _slungActive = false;
                _slingLoadClass = _slung select 0;

                if (typeName _slingLoadClass == "ARRAY") then {

                 _slingloadClass = [ALIVE_profileHandler, "getProfile", _slingloadClass select 0] call ALIVE_fnc_profileHandler;

                 if (isNil "_slingloadClass") then {
                   if (_debug) then {
                   	["_slingloadClass trap!"] call ALiVE_fnc_dump;
                   };	 
                 } else {
                    private "_slActive";
                    _slActive = _slingLoadClass select 2 select 1;
                    _slingloading = [_slingLoadClass,"slinging",false] call ALIVE_fnc_hashGet;

                    if (typeName _slActive == "BOOL" && _slActive && !_slingloading) then {
                        if (_debug) then {
                            ["ATTEMPTING TO ATTACH VEHICLE %1 (%3) to %2", _profileID, _slingloadClass select 2 select 4, _vehicle] call ALiVE_fnc_dump;
                        };
                        _slungActive = (_slingloadClass select 2 select 10) setSlingLoad _vehicle; // if profile is active, then slingload vehicle

                         if (!_slungActive) then {
                            If (_debug) then {
                                ["FAILED ATTACH %1", getSlingLoad (_slingloadClass select 2 select 10)] call ALiVE_fnc_dump;
                            };
                             // Something went wrong, remove slingloading info from profiles
                            [_slingloadClass, "slingloading", false] call ALIVE_fnc_hashSet;
                            [_slingloadClass, "slingload", []] call ALIVE_fnc_profileVehicle;
                            [_logic,"slung",[]] call ALIVE_fnc_profileVehicle;
                        };
                    };
                    If (_debug) then {
                        ["SLINGLOADED VEHICLE %1 is being slung %2 : %3", _profileID, _slungActive, getSlingLoad (_slingloadClass select 2 select 10)] call ALiVE_fnc_dump;
                    };                
                 };
                };

             if !(isNil "_slingloadClass") then {
                if (_slungActive) then {
                    [_slingloadClass, "slingloading", true] call ALIVE_fnc_hashSet;
                    [_logic,"spawnType",["preventDespawn"]] call ALIVE_fnc_profileVehicle;
                } else {
                    [_slingloadClass, "slingloading", false] call ALIVE_fnc_hashSet;
                };
             };
            };

            if(_paraDrop) then {
                _parachute = createvehicle ["B_Parachute_02_F",position _vehicle ,[],0,"none"];
                _vehicle attachto [_parachute,[0,0,(abs ((boundingbox _vehicle select 0) select 2))]];

                _parachute setpos position _vehicle;
                _parachute setdir direction _vehicle;
                _parachute setvelocity [0,0,-1];

                if (time - (missionnamespace getvariable ["bis_fnc_curatorobjectedited_paraSoundTime",0]) > 0) then {
                    _soundFlyover = selectRandom ["BattlefieldJet1","BattlefieldJet2"];
                    [_parachute,_soundFlyover,"say3d"] remoteExec ["bis_fnc_sayMessage"];
                    missionnamespace setvariable ["bis_fnc_curatorobjectedited_paraSoundTime",time + 10]
                };

                // Damage comes back vehicleSpawnSettleSeconds (15 s by default) after a vehicle is made, the
                // settle check further down, and one on a parachute is still over 150 m up then, so it used to
                // land with damage on. One that came down on a wall, a rock, a shed or a roof could be wrecked as
                // the parachute let go, or be left on top of it: 2 wrecked and 6 left on top of something in 80
                // drops over a coastal town and an air base. Now the vehicle and anyone riding in it are kept from
                // damage for the last 30 m and the landing. One left on top of something or tipped over on dry
                // land, with no player in it and not being driven, goes to clear ground within 50 m that the
                // vehicle spawn check finds, or stays where it is if there's none; one in the water is left alone.
                // Damage comes back 8 s after it's down, on whichever machine owns it then (a player who got in
                // has taken it over), and ALiVE_paraSettled is set on it for anything waiting to see where it ended up.
                [_vehicle,_parachute] spawn {
                    _vehicle = _this select 0;
                    _parachute = _this select 1;

                    waituntil { sleep 0.25; isnull _parachute || {isnull _vehicle} || {((getPos _vehicle) select 2) < 30} };
                    private _protected = [_vehicle] + crew _vehicle;
                    { [_x, false] remoteExecCall ["allowDamage", _x]; } forEach _protected;
                    // a parachute that never lets go (caught on something) is taken off after a minute
                    private _low = time;
                    waituntil { sleep 0.25; isnull _parachute || {isnull _vehicle} || {time - _low > 60} };
                    _vehicle setdir direction _vehicle;
                    deletevehicle _parachute;
                    sleep 3;
                    private _atl = getPosATL _vehicle;
                    if (alive _vehicle && {!surfaceIsWater _atl} && {speed _vehicle < 2} && {((crew _vehicle) findIf {isPlayer _x}) < 0}
                        && {(_atl select 2) > 1.5 || {((vectorUp _vehicle) select 2) < 0.7}}) then {
                        private _clear = [typeOf _vehicle, _atl, 50, "auto", getDir _vehicle] call ALiVE_fnc_findVehicleSpawnPosition;
                        if (_clear isNotEqualTo []) then {
                            _clear params ["_pos", "_dir"];
                            _vehicle setVelocity [0, 0, 0];
                            _vehicle setDir _dir;
                            _vehicle setPosATL [_pos select 0, _pos select 1, 0];
                            _vehicle setVectorUp (surfaceNormal _pos);
                        };
                    };
                    sleep 5;
                    { if (alive _x) then { [_x, true] remoteExecCall ["allowDamage", _x]; }; } forEach _protected;
                    if (!isNull _vehicle) then { _vehicle setVariable ["ALiVE_paraSettled", true]; };
                };
            };

            // The vehicle is still protected from damage while it spawns, and the engine ignores a part's damage
            // set while that's on, so a damaged vehicle came back whole every time it spawned. Lift the protection
            // for the restore only.
            if(count _damage > 0) then {
                private _protected = !isDamageAllowed _vehicle;
                if (_protected) then { _vehicle allowDamage true };
                _vehicle setVariable ["ALiVE_spawnHitsOff", true];
                [_vehicle, _damage] call ALIVE_fnc_vehicleSetDamage;
                _vehicle setVariable ["ALiVE_spawnHits", (getAllHitPointsDamage _vehicle) param [2, []]];
                _vehicle setVariable ["ALiVE_spawnHitsOff", nil];
                if (_protected) then { _vehicle allowDamage false };
            };

            if(count _ammo > 0) then {
                [_vehicle, _ammo] call ALIVE_fnc_vehicleSetAmmo;
            };

            // set profile id on the unit
            _vehicle setVariable ["profileID", _profileID];
            // and the side of the group it belongs to, which outlasts the profile: an empty vehicle reads civilian,
            // and its profile goes once a player gets in (Logistics Hub Trade In reads it)
            if (_side in ["WEST", "EAST", "GUER"]) then {
                _vehicle setVariable ["ALiVE_lastCrewSide", _side, true];
                // the side it first belonged to, set once (the War Room sets it the same way)
                if (isNil {_vehicle getVariable "ALiVE_originalSide"}) then { _vehicle setVariable ["ALiVE_originalSide", _side, true] };
            };

            // killed event handler
            _eventID = _vehicle addMPEventHandler["MPKilled", ALIVE_fnc_profileKilledEventHandler];

            // an aircraft remembers the last hit someone else gave it: one hit on its take-off run and then
            // crashed is credited by Arma to the ground or its own pilot, and the killed handler then names
            // whoever hit it instead (fnc_profileKilledEventHandler)
            if (_vehicle isKindOf "Air") then {
                _vehicle addMPEventHandler ["MPHit", {
                if (!isServer) exitWith {};
                params ["_v", "_src", "_dmg", ["_inst", objNull]];
                private _by = [_src, _inst] select (!isNull _inst);
                // only a hostile side's hit counts (a friendly bump on the taxiway is not a kill); the hull's own side from its
                // config, as an empty one reads civilian
                private _vs = [east, west, resistance, civilian] param [getNumber (configOf _v >> "side"), civilian];
                if (_dmg < 0.01 || {isNull _by} || {_by == _v} || {vehicle _by == _v} || {_by in crew _v} || {(_vs getFriend (side group _by)) >= 0.6}) exitWith {};
                _v setVariable ["ALiVE_lastHitBy", [_src, _inst, time, str (side group _by), getText (configOf (vehicle _by) >> "displayName"), isPlayer _by || {(crew vehicle _by) findIf { isPlayer _x } >= 0}]];
            }];
            };

            // getin event handler
            _vehicle addEventHandler ["getIn", ALIVE_fnc_profileGetInEventHandler];

            // a land vehicle lost in water (sunk, or stuck in it unable to move) is let go, or its crew keep
            // swimming back to it (#1179): one shared watch on this machine checks every spawned land vehicle every
            // 10 s, see "isLost" and "handleLost". A vehicle leaves the watch when it dies, despawns or is let go.
            if (_vehicle isKindOf "LandVehicle" && {!(_vehicle isKindOf "StaticWeapon")}) then {
                if (isNil "ALiVE_lostWatch") then { ALiVE_lostWatch = [] };
                ALiVE_lostWatch pushBack [_logic, _vehicle];
                if (isNil "ALiVE_lostWatchLoop" || {scriptDone ALiVE_lostWatchLoop}) then {
                    ALiVE_lostWatchLoop = [] spawn {
                        // it runs for the rest of the mission: an empty pass costs nothing
                        while { true } do {
                            sleep 10;
                            private _list = ALiVE_lostWatch select [0];   // a shallow copy: the entries stay the live profiles
                            private _n = count _list;
                            private _keep = [];
                            private _righting = [ALIVE_profileSystem, "rightOverturned"] call ALIVE_fnc_profileSystem;
                            {
                                _x params ["_profile", "_vehicle"];
                                // a profile destroyed since it joined has an empty list of values, so they are read with param
                                if (alive _vehicle && {(_profile select 2) param [1, false]} && {((_profile select 2) param [10, objNull]) isEqualTo _vehicle}) then {
                                    if ([_profile, "isLost", true] call MAINCLASS) then {
                                        [_profile, "handleLost"] call MAINCLASS;
                                    } else {
                                        if (_righting != "off") then { [_profile, "checkOverturned", _righting] call MAINCLASS };
                                        _keep pushBack _x;
                                    };
                                };
                            } forEach _list;
                            // vehicles spawned while this pass ran are kept too
                            ALiVE_lostWatch = _keep + (ALiVE_lostWatch select [_n]);
                        };
                    };
                };
            };

            // getOut event handler: stamp the profile with the tickTime of the
            // last time a player was aboard. Combined with the despawn-path
            // crew scan, this gives us a configurable grace period
            // (ALIVE_playerOccupantGrace) during which the vehicle cannot be
            // despawned even after the player walks away. Prevents AI-owned
            // profiled vehicles vanishing under players who borrowed them.
            _vehicle addEventHandler ["GetOut", {
                params ["_veh", "", "_unit"];
                if (!isPlayer _unit) exitWith {};
                private _profileID = _veh getVariable ["profileID", ""];
                if (_profileID == "") exitWith {};
                private _prof = [ALIVE_profileHandler, "getProfile", _profileID] call ALIVE_fnc_profileHandler;
                if (isNil "_prof") exitWith {};
                [_prof, "playerOccupantLastSeen", diag_tickTime] call ALIVE_fnc_hashSet;
            }];

            // set profile as active and store a reference to the unit on the profile
            [_logic,"vehicle",_vehicle] call ALIVE_fnc_hashSet;
            [_logic,"active",true] call ALIVE_fnc_hashSet;

            // A drone's crew, made with it above, takes the places its group keeps empty for its AI operators,
            // which can't be made on their own (ALIVE_fnc_profileEntity, "spawn"): driver, gunner and commander
            // first, as the group's seats are listed. The group then commands its drone.
            if (unitIsUAV _vehicle && {(_vehicleAssignments select 1) isNotEqualTo []}) then {
                private _pool = [];
                { if (!isNull _x) then { _pool pushBackUnique _x } } forEach ([driver _vehicle, gunner _vehicle, commander _vehicle] + crew _vehicle);
                _pool = _pool select { (_x getVariable ["profileID", ""]) == "" };
                {
                    _x params ["", ["_entityID", ""], ["_indexes", []]];
                    private _entity = [ALIVE_profileHandler, "getProfile", _entityID] call ALIVE_fnc_profileHandler;
                    if (!isNil "_entity" && {[_entity, "active", false] call ALIVE_fnc_hashGet}) then {
                        private _eUnits = [_entity, "units", []] call ALIVE_fnc_hashGet;
                        private _eGroup = [_entity, "group", grpNull] call ALIVE_fnc_hashGet;
                        {
                            {
                                if (_x < count _eUnits && {isNull (_eUnits select _x)} && {_pool isNotEqualTo []} && {!isNull _eGroup}) then {
                                    private _u = _pool deleteAt 0;
                                    [_u] joinSilent _eGroup;
                                    _u setVariable ["profileID", _entityID];
                                    _u setVariable ["profileIndex", _x];
                                    _u addMPEventHandler ["MPKilled", ALIVE_fnc_profileKilledEventHandler];
                                    _eUnits set [_x, _u];
                                };
                            } forEach _x;
                        } forEach _indexes;
                        if (isNull ([_entity, "leader", objNull] call ALIVE_fnc_hashGet)) then { [_entity, "leader", leader _eGroup] call ALIVE_fnc_hashSet };
                        [_entity, "spawnIncomplete", (_eUnits findIf { isNull _x }) > -1] call ALIVE_fnc_hashSet;
                    };
                } forEach (_vehicleAssignments select 2);
            };

            // create vehicle assignments from profile vehicle assignments
            [_vehicleAssignments, _logic] call ALIVE_fnc_profileVehicleAssignmentsToVehicleAssignments;

            // store the profile id on the active profiles index
            [ALIVE_profileHandler,"setActive",[_profileID,_side,_logic]] call ALIVE_fnc_profileHandler;

            // Kick off timer to enable damage. Settle window is tunable
            // via the sys_profile module attribute vehicleSpawnSettleSeconds
            // (default 15 s). Longer windows cover edge cases where the
            // unified spawn validator returned [] and the vehicle is
            // sitting on a residual bad position; the engine has more
            // time to resolve the impact before damage re-engages.
            //
            // At the end of the window, instead of unconditionally
            // re-enabling damage, check vehicle state. The validator
            // can't catch every obstacle (some fence classes lack GEOM
            // LOD; some are kindOf NonStrategic which we can't blanket
            // reject without huge collateral). When that happens the
            // engine launches the vehicle to escape the clip - it ends
            // up in a new bad spot, sits with allowDamage=false during
            // settle, and the 15 s flip-back cashes in pent-up engine
            // damage as a single 100+ point hit. Detect the symptom
            // (vehicle accumulated damage > 0.1, OR drifted far from
            // its spawn position, OR ended up below terrain) and freeze
            // the vehicle as a static decoration via
            // enableSimulationGlobal false rather than letting it die.
            private _settleSeconds = [ALIVE_profileSystem, "vehicleSpawnSettleSeconds"] call ALIVE_fnc_profileSystem;
            if (isNil "_settleSeconds" || {_settleSeconds <= 0}) then { _settleSeconds = 15 };
            _vehicle setVariable ["ALiVE_settleSpawnPos", _position];
            // the AI Distributor leaves the crew and passengers on the server until this has run: the damage guard and
            // allowDamage false only hold on the machine that owns the vehicle (#1178)
            _vehicle setVariable ["ALiVE_settleUntil", time + _settleSeconds + 5];
            [{
                params ["_v"];
                if (isNull _v) exitWith {};
                if (!alive _v) exitWith {}; // already dead, nothing to do
                _v removeEventHandler ["Dammaged", _v getVariable ["ALiVE_spawnGuardEH", -1]];
                private _spawnPos = _v getVariable ["ALiVE_settleSpawnPos", getPosATL _v];
                private _drift = (_v distance2D _spawnPos);
                private _belowTerrain = (getPosATL _v select 2) < -0.5;
                private _speed = vectorMagnitude (velocity _v);
                // Freeze criterion: vehicle is GENUINELY broken if it took
                // damage or ended up below terrain. Drift is NOT a problem -
                // the engine often nudges vehicles 5-100 m out of a clip and
                // they end up at a perfectly stable healthy spot. Earlier
                // criterion (drift > 5) lost legitimate vehicles per mission
                // start; speed > 1 dropped 2026-05-01 because active patrol /
                // convoy profiles are legitimately moving when the settle
                // window expires - flagging them as "still in clip" left
                // C2ISTAR Destroy Vehicles tasks (#870) targeting frozen
                // wrecks that couldn't be destroyed. Damage + below-terrain
                // alone catch real failure modes; an engine-launched-into-
                // a-wall vehicle accumulates damage during the launch and
                // gets caught by the damage check.
                private _stillBroken = (damage _v) > 0.1 || _belowTerrain;
                if (_stillBroken) then {
                    // Spawn-clip resolution failed - freeze instead of
                    // letting damage re-engage on a wreck-in-waiting.
                    _v enableSimulationGlobal false;
                    // its old spot did this to it: next time one is looked for
                    private _brokenProfile = [ALIVE_profileHandler, "getProfile", _v getVariable ["profileID", ""]] call ALIVE_fnc_profileHandler;
                    if (!isNil "_brokenProfile" && {"stoodAt" in (_brokenProfile select 1)}) then { [_brokenProfile, "stoodAt", []] call ALIVE_fnc_hashSet };
                    if ((!isNil "ALiVE_sys_profile_debug" && {ALiVE_sys_profile_debug})
                        && {!isNil "ALiVE_vehicleSpawn_debug" && {ALiVE_vehicleSpawn_debug}}) then {
                        ["[ALiVE VehSpawn DEBUG] FROZEN class=%1 pos=%2 spawnPos=%3 damage=%4 drift=%5 speed=%6 belowTerrain=%7 (post-settle clip detected, scheduling despawn)",
                            typeOf _v, getPosATL _v, _spawnPos, damage _v, _drift, _speed, _belowTerrain] call ALiVE_fnc_dump;
                    };
                    // Frozen vehicles are visually-only; no physics, no
                    // gameplay value. Delete after 5 min so the world
                    // doesn't accumulate static debris each time the
                    // safety net fires. The profile entry stays intact -
                    // if the player approaches the same area again later,
                    // the profile re-spawns and the validator gets another
                    // attempt (potentially at a better position once
                    // adjacent vehicles / clutter have shifted).
                    [{
                        params ["_v2"];
                        if (!isNull _v2) then {
                            if ((!isNil "ALiVE_sys_profile_debug" && {ALiVE_sys_profile_debug})
                                && {!isNil "ALiVE_vehicleSpawn_debug" && {ALiVE_vehicleSpawn_debug}}) then {
                                ["[ALiVE VehSpawn DEBUG] DESPAWN-FROZEN class=%1 pos=%2 (5 min cleanup)",
                                    typeOf _v2, getPosATL _v2] call ALiVE_fnc_dump;
                            };
                            deleteVehicle _v2;
                        };
                    }, [_v], 300] call CBA_fnc_waitAndExecute;
                } else {
                    _v allowDamage true;
                };
            }, [_vehicle], _settleSeconds] call CBA_fnc_waitAndExecute;

            // DEBUG -------------------------------------------------------------------------------------
            if(_debug) then {
            	if (_isSPE) then {
            		["Profile [%1] Spawn - group: %6, _isSPE: %2, _aiBehaviour: %3, _vehicleClass: %4, _vehicleType: %5",_profileID, _isSPE, _aiBehaviour, _vehicleClass, _vehicleType, group _vehicle] call ALIVE_fnc_dump;
            	};
                //["Profile [%1] Spawn - class: %2 type: %3 pos: %4",_profileID,_vehicleClass,_vehicleType,_position] call ALIVE_fnc_dump;
                [_logic,"debug",true] call MAINCLASS;
            };
            // DEBUG -------------------------------------------------------------------------------------
        };
    };

    case "despawn": {
        private _vehicleDespawnType = [_logic,"spawnType",[]] call ALiVE_fnc_hashGet;
        private _despawnPrevented = if (count _vehicleDespawnType > 0 && {_vehicleDespawnType select 0 == "preventDespawn"}) then {true} else {false};

        // if not already inactive
        private _active = _logic select 2 select 1;
        if(_active) then {

            // if any linked profiles have despawn prevented override _despawnPrevented variable
            private _linked = [_logic] call ALIVE_fnc_vehicleAssignmentsGetLinkedProfiles;
            if (count (_linked select 1) > 1) then {
                {
                    private _spawnType = [_x,"spawnType"] call ALIVE_fnc_hashGet;

                    if (count _spawnType > 0) then {
                        if (_spawnType select 0 == "preventDespawn") then {
                            _despawnPrevented = true;
                        };
                    }
                } forEach (_linked select 2);
            };

            // --- Despawn linger checks (see sys_profile module "Despawn Linger" params) ---

            // (1) Live player-aboard check: never despawn a vehicle with a player in crew.
            //     GetOut stamps playerOccupantLastSeen so the grace period below can fire
            //     after they leave, but while they are aboard the timestamp is irrelevant.
            if (!_despawnPrevented) then {
                private _liveVeh = _logic select 2 select 10;
                if (!isNull _liveVeh) then {
                    {
                        if (isPlayer _x) exitWith { _despawnPrevented = true; };
                    } forEach (crew _liveVeh);
                };
            };

            // (2) Player-occupant grace: kept spawned for N seconds after the last
            //     player left, even if no player is currently aboard. The
            //     _occLast <= diag_tickTime guard rejects stale stamps from a
            //     cross-Arma-session persistence reload (diag_tickTime resets on
            //     engine restart, so a persisted future value must be discarded).
            if (!_despawnPrevented) then {
                private _occLast = [_logic, "playerOccupantLastSeen", 0] call ALIVE_fnc_hashGet;
                if (_occLast > 0 && {_occLast <= diag_tickTime} && {(diag_tickTime - _occLast) < ALIVE_playerOccupantGrace}) then {
                    _despawnPrevented = true;
                };
            };

            // (3) Post-death linger: set by the EntityKilled EH in XEH_postInit for
            //     profiles near a player-death position. While still in combat inside
            //     the linger window, keep linger >= now + midCombatExtension. Each
            //     renewal is clamped (not additive), so the stamp never sits more than
            //     one extension ahead, and it never goes past five extensions beyond the
            //     grace from the death itself (postDeathStampedAt).
            if (!_despawnPrevented) then {
                private _linger = [_logic, "postDeathLingerUntil", 0] call ALIVE_fnc_hashGet;
                private _maxPlausible = ALIVE_postDeathGrace max ALIVE_midCombatExtension;
                // Reject stale persisted stamps: on cross-session reload diag_tickTime
                // resets, so a _linger more than one grace-worth into the future must
                // be from a previous Arma session -- treat as expired.
                if (_linger > 0 && {diag_tickTime < _linger} && {(_linger - diag_tickTime) <= _maxPlausible}) then {
                    _despawnPrevented = true;
                    // Still fighting, by the same test as fnc_profileEntity's despawn, taken
                    // on the vehicle's commander. A vehicle with a recorded crew assignment is
                    // only despawned through that crew's entity despawn, which holds and
                    // extends it, so this decides for a vehicle with none: a crew with no
                    // profile, or a group that got in while spawned.
                    private _liveVeh = _logic select 2 select 10;
                    private _cmdr = if (isNull _liveVeh) then {objNull} else {effectiveCommander _liveVeh};
                    if (!alive _cmdr && {!isNull _liveVeh}) then {
                        private _i = (crew _liveVeh) findIf {alive _x};
                        _cmdr = if (_i < 0) then {objNull} else {(crew _liveVeh) select _i};
                    };
                    private _inCombat = !isNull _cmdr && {(behaviour _cmdr) in ["COMBAT","STEALTH"]} && {
                        private _ownSide = side group _cmdr;
                        ((_cmdr nearEntities [["CAManBase","LandVehicle","Air","Ship"], ALIVE_postDeathRadius]) findIf {
                            (_ownSide getFriend (side _x)) < 0.6 && {(_x isKindOf "CAManBase") || {((crew _x) findIf {alive _x}) > -1}}
                        }) > -1
                    };
                    if (_inCombat) then {
                        // No death time on record (an older stamp): no renewal.
                        private _stampedAt = [_logic, "postDeathStampedAt", -1] call ALIVE_fnc_hashGet;
                        private _newLinger = _linger;
                        if (_stampedAt >= 0 && {_stampedAt <= diag_tickTime}) then {
                            _newLinger = (diag_tickTime + ALIVE_midCombatExtension) min (_stampedAt + ALIVE_postDeathGrace + 5 * ALIVE_midCombatExtension);
                        };
                        if (_newLinger > _linger) then {
                            [_logic, "postDeathLingerUntil", _newLinger] call ALIVE_fnc_hashSet;
                        };
                    };
                };
            };

            if (!_despawnPrevented) then {

                // Only one despawn at a time (#1324): a second one that started before this line ran in the first carried
                // on after the first had deleted the vehicle, read the deleted vehicle and kept that: no inventory, no
                // ACE cargo, no damage and an empty tank. The first to get here does it, the other stops
                private _mine = false;
                isNil {
                    if (_logic select 2 select 1) then {
                        [_logic,"active",false] call ALIVE_fnc_hashSet;
                        _mine = true;
                    };
                };
                if (!_mine) exitWith {};

                [_logic] call ALIVE_fnc_vehicleAssignmentsToProfileVehicleAssignments;

                // update profile before despawn
                //[_logic,"position", getposATL _vehicle] call ALIVE_fnc_hashSet;
                private _vehicle = _logic select 2 select 10;

                // a vehicle something else already deleted has nothing to read: the profile keeps what it has
                private _gone = isNull _vehicle;
                // is ACE still adding its own items to it (see "spawn")?
                private _pending = !_gone && {_vehicle getVariable ["ALiVE_profileInventoryPending", false]};
                if (_gone) then {
                    [_logic, "vehicle", objNull] call ALIVE_fnc_hashSet;
                } else {
                    [_logic,"position", getposATL _vehicle] call MAINCLASS;
                    [_logic, [
                        ["despawnPosition", getposATL _vehicle],
                        ["direction", getDir _vehicle],
                        ["damage", _vehicle call ALIVE_fnc_vehicleGetDamage],
                        ["fuel", fuel _vehicle],
                        ["ammo", _vehicle call ALIVE_fnc_vehicleGetAmmo],
                        ["engineOn", isEngineOn _vehicle],
                        ["canFire", canFire _vehicle],
                        ["canMove", canMove _vehicle],
                        ["needReload", needReload _vehicle],
                        ["vehicle", objNull]
                    ]] call ALIVE_fnc_hashSetMany;
                    // one made on its exact spot and still there keeps that spot: it settles a few centimetres off each time,
                    // and after many times away and back a gun stood metres from its place. One that was really moved keeps the new place
                    (_vehicle getVariable ["ALiVE_exactSpot", []]) params [["_spot", []], ["_spotDir", 0]];
                    if (_spot isNotEqualTo [] && {_vehicle distance2D _spot < 0.75} && {abs (((getDir _vehicle - _spotDir + 540) mod 360) - 180) < 10}) then {
                        [_logic, "position", +_spot] call MAINCLASS;
                        [_logic, "despawnPosition", +_spot] call ALIVE_fnc_hashSet;
                        [_logic, "direction", _spotDir] call ALIVE_fnc_hashSet;
                    };
                    // one that had a spot of its own keeps it, or the one it was moved to, and its profile waits there (#1350)
                    if ([_logic, "stoodAt", []] call ALIVE_fnc_hashGet isNotEqualTo []) then {
                        private _keptSpot = [_logic, "keepSpot", _vehicle] call MAINCLASS;
                        [_logic, "stoodAt", _keptSpot] call ALIVE_fnc_hashSet;
                        if (_keptSpot isNotEqualTo []) then {
                            [_logic, "position", +(_keptSpot select 0)] call MAINCLASS;
                            [_logic, "despawnPosition", +(_keptSpot select 0)] call ALIVE_fnc_hashSet;
                        };
                    };

                    // its inventory, when players changed it or one was kept before (#1202): it comes back when it next spawns
                    if (!_pending) then {
                        private _inventoryNow = INVENTORY_NOW(_vehicle);
                        if ("inventory" in (_logic select 1) || {(_vehicle getVariable ["ALiVE_profileInventoryPrint", hashValue _inventoryNow]) != hashValue _inventoryNow}) then {
                            [_logic, "inventory", _inventoryNow select [0, 4]] call ALIVE_fnc_hashSet;
                            [_logic, "inventoryContents", _inventoryNow select 4] call ALIVE_fnc_hashSet;
                        };
                    };
                };

                private _cargo = _logic select 2 select 27;
                if (!_gone && {count _cargo > 0}) then {
                    [ALiVE_SYS_LOGISTICS,"clearContainer", _vehicle] call ALiVE_fnc_Logistics;
                };

                private _slingload = [_logic, "slingload", []] call ALIVE_fnc_HashGet;
                if (count _slingload > 0) then {
                    private ["_slingloadVehicle"];
                    _slingloadVehicle = getSlingLoad _vehicle;

                    if (count (_slingload select 1) > 0) then {
                        [ALiVE_SYS_LOGISTICS,"clearContainer", _slingloadVehicle] call ALiVE_fnc_Logistics;
                    };

                    _vehicle setSlingLoad objNull;
                    if (typeName (_slingLoad select 0) == "STRING") then {
                        deleteVehicle _slingloadVehicle;
                    };
                };

                // its ACE cargo stays with the profile (#1186), and the objects ACE keeps hidden under the vehicle
                // go with it ("" for ACE's own start cargo)
                if (!_gone && {!isNil "ace_cargo_fnc_loadItem"} && {!isNil "ALiVE_fnc_logistics"}) then {
                    if (!_pending) then { [_logic, "aceCargo", [objNull, "aceCargoRead", _vehicle] call ALiVE_fnc_logistics] call ALIVE_fnc_hashSet };
                    { if (_x isEqualType objNull && {!isNull _x}) then { deleteVehicle _x } } forEach (_vehicle getVariable ["ace_cargo_loaded", []]);
                };

                // delete
                deleteVehicle _vehicle;

                // store the profile id on the in active profiles index
                private _side = _logic select 2 select 3;
                private _profileID = _logic select 2 select 4;
                [ALIVE_profileHandler,"setInActive",[_profileID,_side,_logic]] call ALIVE_fnc_profileHandler;

                // Indicate profile has been despawned and unlock for asynchronous waits
                [_logic, "locked",false] call ALIVE_fnc_HashSet;

                // DEBUG -------------------------------------------------------------------------------------
                private _debug = _logic select 2 select 0;
                if(_debug) then {
                    //["Profile [%1] Despawn - pos: %2",_profileID,_position] call ALIVE_fnc_dump;
                    [_logic,"debug",true] call MAINCLASS;
                };
                // DEBUG -------------------------------------------------------------------------------------

            };
        };
    };

    case "isLost": {

        // a spawned land vehicle in water that can't move, or sunk (more than 1.5 m under the surface, not an
        // amphibious one) and still there 10 s later. _args true: the 10 s watch in "spawn", which counts the
        // sunk checks; anything else only reads them (the spawn-time check before a crew is put back in)

        private _vehicle = _logic select 2 select 10;   //[_logic,"vehicle"] call ALIVE_fnc_hashGet;
        _result = false;
        if (_vehicle isEqualType objNull && {alive _vehicle} && {_vehicle isKindOf "LandVehicle"} && {surfaceIsWater (getPosASL _vehicle)}) then {
            private _sunk = getNumber (configOf _vehicle >> "canFloat") == 0 && {((getPosASLW _vehicle) select 2) < -1.5} && {abs (speed _vehicle) < 1};
            private _checks = _vehicle getVariable ["ALiVE_sunkChecks", 0];
            if (_args isEqualTo true) then {
                _checks = [0, _checks + 1] select _sunk;
                _vehicle setVariable ["ALiVE_sunkChecks", _checks];
            };
            _result = !canMove _vehicle || {_checks >= 2};
        };

    };

    case "handleLost": {

        // the crew leave the vehicle for good and carry on on foot: the assignments go (ALIVE_fnc_vehicleDismount
        // unassigns them and orders them out) and the vehicle's profile with them, so it is never spawned again with
        // a crew put back in. The hull stays where it is, as a wreck would.

        private _vehicle = _logic select 2 select 10;   //[_logic,"vehicle"] call ALIVE_fnc_hashGet;
        private _profileID = _logic select 2 select 4;  //[_logic,"profileID"] call ALIVE_fnc_hashGet;
        ["ALiVE Profiles: vehicle %1 (%2) is lost in water at %3, its crew go on foot", _profileID, typeOf _vehicle, mapGridPosition _vehicle] call ALIVE_fnc_dump;

        private _groups = [];
        { if !(isNull group _x) then { _groups pushBackUnique (group _x) } } forEach (crew _vehicle);
        [_logic] call ALIVE_fnc_removeProfileVehicleAssignments;
        { [_x, _vehicle] remoteExecCall ["leaveVehicle", leader _x] } forEach _groups;

        _vehicle setVariable ["profileID", ""];
        [ALIVE_profileHandler,"unregisterProfile", _logic] call ALIVE_fnc_profileHandler;

    };

    case "checkOverturned": {

        // Right Overturned Vehicles (#1287), called by the 10 s watch in "spawn" with the module's choice. The game has
        // the men of an overturned vehicle climb out within 10 s and walk on to their next waypoint for good. _args:
        // "unseen" stands it up at once when no player could see it happen; "crew" does that too, and where a player
        // could see it the men come back to the vehicle and right it after 40 s, or 90 s for armour. The men who were
        // aboard then get back into the seats they had. Not while they are fighting, and at most 3 times in a row.

        private _vehicle = _logic select 2 select 10;   //[_logic,"vehicle"] call ALIVE_fnc_hashGet;
        if (_vehicle getVariable ["ALiVE_righting", false]) exitWith {};

        if (((vectorUp _vehicle) vectorDotProduct (surfaceNormal (getPosATL _vehicle))) > 0.35) exitWith {
            // on its wheels: remember who is aboard and where, as they are out of it by the time it is seen to be over
            private _aboard = (fullCrew [_vehicle, "", false]) select { alive (_x select 0) && {!isPlayer (_x select 0)} };
            _vehicle setVariable ["ALiVE_seatsUpright", _aboard apply { [_x select 0, _x select 1, _x select 2, _x select 3] }];
            if (!isNil { _vehicle getVariable "ALiVE_overturnedAt" }) then { _vehicle setVariable ["ALiVE_overturnedAt", nil] };
            // driven off again: the count of tries starts over
            if (abs (speed _vehicle) > 10) then { _vehicle setVariable ["ALiVE_rightTries", nil] };
        };

        private _seats = (_vehicle getVariable ["ALiVE_seatsUpright", []]) select { alive (_x select 0) && {!isPlayer leader (_x select 0)} };
        if (_seats isEqualTo [] || {abs (speed _vehicle) > 3} || {!isNull attachedTo _vehicle} || {!isNull ropeAttachedTo _vehicle}
            || {(_vehicle getVariable ["ALiVE_rightTries", 0]) >= 3} || {((crew _vehicle) findIf { isPlayer _x }) >= 0}) exitWith {};

        // gone into water
        if (surfaceIsWater (getPosATL _vehicle) && {((getPosASL _vehicle) select 2) < 1}) exitWith {};

        private _men = _seats apply { _x select 0 };
        private _since = _vehicle getVariable ["ALiVE_overturnedAt", -1];
        // the first time it is found over, the men are still climbing out
        if (_since < 0) exitWith { _vehicle setVariable ["ALiVE_overturnedAt", time] };
        // fighting comes first, and the wait starts again after it
        if ((_men findIf { (behaviour _x) == "COMBAT" }) >= 0) exitWith { _vehicle setVariable ["ALiVE_overturnedAt", time] };

        // who could see it: players, and the drones they are flying, with a clear line to it inside 1200 m, or
        // within 150 m whatever is in the way. Nobody within 12 m in any case, as it comes down where it stands
        private _players = allPlayers - entities "HeadlessClient_F";
        private _viewers = _players + ((_players apply { getConnectedUAV _x }) select { !isNull _x });
        private _near = _viewers apply { _x distance _vehicle };
        if ((_near findIf { _x < 12 }) >= 0) exitWith {};
        private _top = (getPosASL _vehicle) vectorAdd [0, 0, 1.5];
        private _seen = (_viewers findIf {
            private _d = _x distance _vehicle;
            _d < 150 || {_d < 1200 && {([_vehicle, "VIEW", vehicle _x] checkVisibility [eyePos _x, _top]) > 0.05}}
        }) >= 0;

        private _closest = selectMin (_men apply { _x distance _vehicle });
        if (!_seen) exitWith {
            // a crew that has walked a long way off is not called back
            if (_closest < 300) then { [_logic, "rightVehicle", [_seats, 0]] call MAINCLASS };
        };
        // a drone has nobody who could come round and push
        if (_args != "crew" || {unitIsUAV _vehicle}) exitWith {};

        private _wait = [40, 90] select (_vehicle isKindOf "Tank" || {_vehicle isKindOf "Wheeled_APC_F"});
        if (time - _since >= _wait && {_closest < 20}) exitWith { [_logic, "rightVehicle", [_seats, 3]] call MAINCLASS };
        if (_closest < 300) then {
            // round the vehicle, clear of where it comes down; those already there stay there
            {
                private _spot = _vehicle getPos [9, 360 / count _men * _forEachIndex];
                if ((_x distance2D _spot) > 6) then { [_x, _spot] remoteExecCall ["doMove", _x] } else { _x remoteExecCall ["doStop", _x] };
            } forEach (_men select { isNull objectParent _x });
        };

    };

    case "rightVehicle": {

        // stands an overturned vehicle up and sends the men back to their seats. _args: [seats as "checkOverturned"
        // keeps them, seconds to take over rolling it upright (0: at once)]

        _args params ["_seats", "_seconds"];
        private _vehicle = _logic select 2 select 10;   //[_logic,"vehicle"] call ALIVE_fnc_hashGet;
        private _tries = (_vehicle getVariable ["ALiVE_rightTries", 0]) + 1;
        _vehicle setVariable ["ALiVE_rightTries", _tries];
        _vehicle setVariable ["ALiVE_righting", true];

        // what it lies on: the ground, or the deck of a bridge
        private _from = getPosWorld _vehicle;
        private _hit = lineIntersectsSurfaces [_from vectorAdd [0, 0, 1], _from vectorAdd [0, 0, -12], _vehicle, objNull, true, 1];
        private _ground = [_from select 0, _from select 1, getTerrainHeightASL _from];
        private _normal = surfaceNormal _ground;
        if (_hit isNotEqualTo []) then { _ground = (_hit select 0) select 0; _normal = (_hit select 0) select 1 };
        if ((_normal select 2) < 0.5) then { _normal = [0, 0, 1] };

        // with nobody to see it, clear ground close by, as whatever tipped it over may still be in its way
        private _dir = getDir _vehicle;
        if (_seconds == 0) then {
            private _clear = [typeOf _vehicle, ASLToATL _ground, 25, "field", _dir] call ALiVE_fnc_findVehicleSpawnPosition;
            if (_clear isNotEqualTo [] && {(_ground select 2) - (getTerrainHeightASL _ground) < 1}) then {
                _clear params ["_pos"];
                if !(surfaceIsWater _pos) then {
                    _ground = [_pos select 0, _pos select 1, getTerrainHeightASL _pos]; _normal = surfaceNormal _pos;
                };
            };
        };

        [[], "rollUpright", [_vehicle, _ground, _normal, _dir, _seconds]] remoteExecCall ["ALIVE_fnc_profileVehicle", _vehicle];

        [_logic, _vehicle, _seats, _seconds, _tries] spawn {
            params ["_logic", "_vehicle", "_seats", "_seconds", "_tries"];
            sleep (_seconds + 4);
            if (!alive _vehicle) exitWith {};
            private _up = ((vectorUp _vehicle) select 2) > 0.5;
            private _groups = [];
            { _groups pushBackUnique group (_x select 0) } forEach (_seats select { alive (_x select 0) });
            private _fnc_tell = {
                params ["_what"];
                {
                    private _group = _x;
                    [[], "backToSeats", [_vehicle, _seats select { group (_x select 0) == _group }, _what]] remoteExecCall ["ALIVE_fnc_profileVehicle", groupOwner _group];
                } forEach (_groups select { !isNull _x });
            };
            // back in if it stands and can drive; otherwise the men carry on on foot
            private _board = _up && {canMove _vehicle} && {(_logic select 2) param [1, false]};   // the profile may be gone by now
            if (_board) then {
                // passengers can still be climbing out as it is righted, so they are told again until all are in
                for "_i" from 1 to 6 do {
                    ["in"] call _fnc_tell;
                    sleep 8;
                    if (!alive _vehicle || {(_seats findIf { alive (_x select 0) && {objectParent (_x select 0) != _vehicle} }) < 0}) exitWith {};
                };
                // with nobody to see it, one who is stuck on his way is put in his seat
                if (_seconds == 0 && {alive _vehicle}) then { ["put"] call _fnc_tell };
            };
            ["on"] call _fnc_tell;
            if (_up) then { _vehicle setVariable ["ALiVE_overturnedAt", nil] };
            _vehicle setVariable ["ALiVE_righting", nil];
            if ([ALIVE_profileSystem, "debug"] call ALIVE_fnc_profileSystem) then {
                ["ALiVE Profiles: overturned vehicle %1 (%2) at %3 %4, try %5", (_logic select 2) param [4, ""], typeOf _vehicle, mapGridPosition _vehicle,
                    ["is still over or can't drive, its crew go on foot", "was righted and its crew are getting back in"] select _board, _tries] call ALIVE_fnc_dump;
            };
        };

    };

    case "rollUpright": {

        // run where the vehicle is local: rolls it about its length onto its wheels over _seconds, then sets it down.
        // It is turned before it is placed: turned afterwards it swings down through the ground and falls off the map

        _args params ["_vehicle", "_ground", "_normal", "_dir", "_seconds"];
        if (!alive _vehicle || {!local _vehicle}) exitWith {};
        private _protect = isDamageAllowed _vehicle;
        _vehicle allowDamage false;

        private _fwd = [sin _dir, cos _dir, 0];
        _fwd = vectorNormalized (_fwd vectorDiff (_normal vectorMultiply (_fwd vectorDotProduct _normal)));
        private _side = _fwd vectorCrossProduct _normal;
        private _up = vectorUp _vehicle;
        private _roll = (_up vectorDotProduct _side) atan2 (_up vectorDotProduct _normal);
        private _start = getPosWorld _vehicle;

        // where its middle is when it stands there
        private _was = [vectorDir _vehicle, _up];
        _vehicle setVectorDirAndUp [_fwd, _normal];
        _vehicle setPosASL (_ground vectorAdd (_normal vectorMultiply 0.2));
        private _end = getPosWorld _vehicle;

        if (_seconds > 0) then {
            _vehicle setVectorDirAndUp _was;
            _vehicle setPosWorld _start;
            [{
                params ["_a", "_handle"];
                _a params ["_vehicle", "_fwd", "_normal", "_side", "_roll", "_start", "_end", "_t0", "_seconds"];
                if (!alive _vehicle || {!local _vehicle}) exitWith { [_handle] call CBA_fnc_removePerFrameHandler };
                private _done = ((time - _t0) / _seconds) min 1;
                private _ang = _roll * (1 - _done);
                _vehicle setVectorDirAndUp [_fwd, (_normal vectorMultiply cos _ang) vectorAdd (_side vectorMultiply sin _ang)];
                _vehicle setPosWorld ((_start vectorMultiply (1 - _done)) vectorAdd (_end vectorMultiply _done));
                _vehicle setVelocity [0, 0, 0];
                if (_done >= 1) then { [_handle] call CBA_fnc_removePerFrameHandler };
            }, 0, [_vehicle, _fwd, _normal, _side, _roll, _start, _end, time, _seconds]] call CBA_fnc_addPerFrameHandler;
        };
        _vehicle setVelocity [0, 0, 0];

        if (_protect) then {
            [_vehicle, _seconds] spawn { params ["_vehicle", "_seconds"]; sleep (_seconds + 5); _vehicle allowDamage true };
        };

    };

    case "backToSeats": {

        // run where the group is local. _what: "in", its men go back to the seats they had; "put", those still
        // out but within 50 m are put in them; "on", the group carries on with its route, in the vehicle or on foot

        _args params ["_vehicle", "_seats", "_what"];
        private _own = (_seats apply { _x select 0 }) select { alive _x && {local _x} && {!isPlayer _x} };
        if (_own isEqualTo []) exitWith {};
        private _group = group (_own select 0);

        if (_what == "in") exitWith {
            {
                _x params ["_man", "_role", "_cargoIndex", "_turret"];
                if (_man in _own && {isNull objectParent _man} && {assignedVehicle _man != _vehicle || {currentCommand _man != "GET IN"}}) then {
                    _man doFollow leader _man;
                    // passengers too: men of a group the vehicle isn't assigned to don't obey the order to get in
                    if !(_vehicle in assignedVehicles _group) then { _group addVehicle _vehicle };
                    switch (toLower _role) do {
                        case "driver": { _man assignAsDriver _vehicle };
                        case "cargo": { _man assignAsCargoIndex [_vehicle, _cargoIndex] };
                        default { _man assignAsTurret [_vehicle, _turret] };
                    };
                    [_man] orderGetIn true;
                };
            } forEach _seats;
        };

        if (_what == "put") exitWith {
            {
                _x params ["_man", "_role", "_cargoIndex", "_turret"];
                if (_man in _own && {isNull objectParent _man} && {_man distance _vehicle < 50}) then {
                    switch (toLower _role) do {
                        case "driver": { _man assignAsDriver _vehicle; _man moveInDriver _vehicle };
                        case "cargo": { _man assignAsCargoIndex [_vehicle, _cargoIndex]; _man moveInCargo [_vehicle, _cargoIndex] };
                        default { _man assignAsTurret [_vehicle, _turret]; _man moveInTurret [_vehicle, _turret] };
                    };
                };
            } forEach _seats;
        };

        { _x doFollow leader _x } forEach _own;
        // a crew that got out on its way and is back in has its old destination still, and sits there with it. Sent a
        // little way ahead first, it works out its route again
        private _leader = leader _group;
        private _next = currentWaypoint _group;
        if (_leader in _own && {_next < count waypoints _group} && {isNull objectParent _leader || {group effectiveCommander _vehicle == _group}}) then {
            _leader doMove (_vehicle getPos [25, getDir _vehicle]);
            [_group, _leader, _next] spawn {
                params ["_group", "_leader", "_next"];
                sleep 2;
                // a new route in the meantime has its own orders
                if (isNull _group || {!alive _leader} || {currentWaypoint _group != _next} || {_next >= count waypoints _group}) exitWith {};
                _leader doMove (waypointPosition [_group, _next]);
                _group setCurrentWaypoint [_group, _next];
            };
        };

    };

    case "handleDeath": {
        [_logic,"damage", []] call ALIVE_fnc_hashSet;

        // remove all assignments for this vehicle
        [_logic] call ALIVE_fnc_removeProfileVehicleAssignments;
    };

    case "destroy": {
        private _debug = _logic select 2 select 0;      //[_logic,"debug"] call ALIVE_fnc_hashGet;
        private _active = _logic select 2 select 1;     //[_logic,"active"] call ALIVE_fnc_hashGet;
        private _vehicle = _logic select 2 select 10;   //[_logic,"vehicle"] call ALIVE_fnc_hashGet;
        private _profileID = _logic select 2 select 4;  //[_logic,"profileID"] call ALIVE_fnc_hashGet;

        // DEBUG -------------------------------------------------------------------------------------
        if(_debug) then {
            ["Profile [%1] Destroying",_profileID] call ALIVE_fnc_dump;
        };
        // DEBUG -------------------------------------------------------------------------------------

        // clear assignments
        [_logic,"clearVehicleAssignments"] call MAINCLASS;

        // not already inactive
        if (_active) then {

            // delete
            deleteVehicle _vehicle;
        };

        [ALIVE_profileHandler,"unregisterProfile", _logic] call ALIVE_fnc_profileHandler;

        [_logic, "destroy"] call SUPERCLASS;
    };

    case "createMarkers": {
        private _debugColor = [_logic,"debugColor","ColorGreen"] call ALIVE_fnc_hashGet;
        private _typePrefix = "n";
        switch([_logic,"side"] call ALIVE_fnc_hashGet) do {
            case "EAST":{
                _debugColor = "ColorRed";
                _typePrefix = "o";
            };
            case "WEST":{
                _debugColor = "ColorBlue";
                _typePrefix = "b";
            };
            case "CIV":{
                _debugColor = "ColorYellow";
                _typePrefix = "n";
            };
            case "GUER":{
                _debugColor = "ColorGreen";
                _typePrefix = "n";
            };
        };

        private _debugIcon = switch([_logic,"objectType"] call ALIVE_fnc_hashGet) do {
            case "Car":{
                format ["%1_recon",_typePrefix];
            };
            case "Tank":{
                format ["%1_armor",_typePrefix];
            };
            case "Armored":{
                format ["%1_armor",_typePrefix];
            };
            case "Truck":{
                format ["%1_recon",_typePrefix];
            };
            case "Ship":{
                format ["%1_unknown",_typePrefix];
            };
            case "Helicopter":{
                format ["%1_air",_typePrefix];
            };
            case "Plane":{
                format ["%1_plane",_typePrefix];
            };
            case "StaticWeapon":{
                format ["%1_mortar",_typePrefix];
            };
            default {
                "hd_dot_noShadow"
            };
        };

        private _debugAlpha = if ([_logic,"active"] call ALIVE_fnc_hashGet) then { 1 } else { 0.3 };
        private _markers = [];

        private _position = [_logic,"position"] call ALIVE_fnc_hashGet;
        if (count _position > 0) then {
            private _profileID = [_logic,"profileID"] call ALIVE_fnc_hashGet;

            deleteMarker format [MTEMPLATE, _profileID]; // one still up made createMarker fail, and it stayed for good (#1242)
            private _m = createMarker [format[MTEMPLATE, _profileID], _position];
            _m setMarkerShape "ICON";
            _m setMarkerSize [0.6, 0.6];
            _m setMarkerType _debugIcon;
            _m setMarkerColor _debugColor;
            _m setMarkerAlpha _debugAlpha;

            _markers pushback _m;
        };

        [_logic,"debugMarkers",_markers] call ALIVE_fnc_hashSet;
    };

    case "deleteMarkers": {
        {
                deleteMarker _x;
        } forEach ([_logic,"debugMarkers", []] call ALIVE_fnc_hashGet);
    };

    default {
        _result = [_logic, _operation, _args] call SUPERCLASS;
    };

};

PROFILE_SCOPE_END(OPERATION)
TRACE_1("profileVehicle - output", _result);

_result
