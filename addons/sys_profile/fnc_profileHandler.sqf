#include "\x\alive\addons\sys_profile\script_component.hpp"
// what is in a vehicle's inventory: weapons, magazines, items, backpacks, what is in its backpacks, uniforms and vests (#1363), and what is on its loose weapons (#1364)
#define INVENTORY_CONTENTS(VEH) (if ((everyContainer VEH isEqualTo [] && {weaponsItemsCargo VEH isEqualTo []} && {magazinesAmmoCargo VEH isEqualTo []}) || {isNil "ALiVE_fnc_logistics"}) then { [] } else { [objNull, "contentsRead", VEH] call ALiVE_fnc_logistics })
#define INVENTORY_NOW(VEH) [getWeaponCargo VEH, getMagazineCargo VEH, getItemCargo VEH, getBackpackCargo VEH, INVENTORY_CONTENTS(VEH)]
SCRIPT(profileHandler);

/* ----------------------------------------------------------------------------
Function: MAINCLASS
Description:
The main profile handler / repository

Parameters:
Nil or Object - If Nil, return a new instance. If Object, reference an existing instance.
String - The selected function
Array - The selected parameters

Returns:
Any - The new instance or the result of the selected function and parameters

Attributes:
Boolean - debug - Debug enable, disable or refresh
Boolean - state - Store or restore state
Hash - registerProfile - Profile hash to register on the handler
Hash - unregisterProfile - Profile hash to unregister on the handler
String - getProfile - Profile object id to get profile by
None - getProfiles
String - getProfilesByType - String profile type to get filtered array of profiles by
String - getProfilesBySide - String profile side to get filtered array of profiles by
String - getProfilesByVehicleType - String profile vehicle type to get filtered array of profiles by

Examples:
(begin example)
// create a profile handler
_logic = [nil, "create"] call ALIVE_fnc_profileHandler;

// init profile handler
_result = [_logic, "init"] call ALIVE_fnc_profileHandler;

// register a profile
_result = [_logic, "registerProfile", _profile] call ALIVE_fnc_profileHandler;

// unregister a profile
_result = [_logic, "unregisterProfile", _profile] call ALIVE_fnc_profileHandler;

// get a profile by id
_result = [_logic, "getProfile", "agent_01"] call ALIVE_fnc_profileHandler;

// get hash of all profiles
_result = [_logic, "getProfiles"] call ALIVE_fnc_profileHandler;

// get profiles by type
_result = [_logic, "getProfilesByType", "entity"] call ALIVE_fnc_profileHandler;

// get profiles by side
_result = [_logic, "getProfilesBySide", "WEST"] call ALIVE_fnc_profileHandler;

// get profiles by vehicle type
_result = [_logic, "getProfilesByVehicleType", "Car"] call ALIVE_fnc_profileHandler;

// get profiles by company
_result = [_logic, "getProfilesByCompany", "company_01"] call ALIVE_fnc_profileHandler;

// get object state
_state = [_logic, "state"] call ALIVE_fnc_profileHandler;
(end)

See Also:

Author:
ARJay
Jman

Peer reviewed:
nil
---------------------------------------------------------------------------- */

#define SUPERCLASS ALIVE_fnc_baseClassHash
#define MAINCLASS ALIVE_fnc_profileHandler

#define MTEMPLATE "ALiVE_PROFILEHANDLER_%1"

private ["_result"];

TRACE_1("profileHandler - input",_this);

params [
    ["_logic", objNull, [objNull,[]]],
    ["_operation", "", [""]],
    ["_args", objNull, [objNull,[],"",0,true,false]]
];
//_result = true;

PROFILE_SCOPE(OPERATION,_operation)

switch(_operation) do {

    case "init": {
        /*
        MODEL - no visual just reference data
        - nodes
        - center
        - size
        */

        if (isServer) then {
            // if server, initialise module game logic
            [_logic,"super"] call ALIVE_fnc_hashRem;
            [_logic,"class"] call ALIVE_fnc_hashRem;
            TRACE_1("After module init",_logic);

            private _blankHash = [] call ALiVE_fnc_hashCreate;

            // set defaults
            [_logic,"debug", false] call ALIVE_fnc_hashSet;
            [_logic,"profiles", +_blankHash] call ALIVE_fnc_hashSet;
            [_logic,"profilesById", createHashMap] call ALIVE_fnc_hashSet;
            [_logic,"profilesByCompany", +_blankHash] call ALIVE_fnc_hashSet;
            [_logic,"profilesActive", []] call ALIVE_fnc_hashSet;
            [_logic,"profilesInActive", []] call ALIVE_fnc_hashSet;
            [_logic,"entitiesActive", []] call ALIVE_fnc_hashSet;
            [_logic,"entitiesInActive", []] call ALIVE_fnc_hashSet;
            [_logic,"profileCount", 0] call ALIVE_fnc_hashSet;
            [_logic,"profileEntityCount", 0] call ALIVE_fnc_hashSet;
            [_logic,"profileVehicleCount", 0] call ALIVE_fnc_hashSet;
            [_logic,"playerEntities", _blankHash] call ALIVE_fnc_hashSet;
            [_logic,"playerIndex", _blankHash] call ALIVE_fnc_hashSet;

            private _profilesBySide = [
                [
                    ["EAST", []],
                    ["WEST", []],
                    ["GUER", []],
                    ["CIV", []]
                ]
            ] call ALIVE_fnc_hashCreate;
            [_logic,"profilesBySide", _profilesBySide] call ALIVE_fnc_hashSet;

            private _profilesBySideFull = [
                [
                    ["EAST", +_blankHash],
                    ["WEST", +_blankHash],
                    ["GUER", +_blankHash],
                    ["CIV", +_blankHash]
                ]
            ] call ALIVE_fnc_hashCreate;
            [_logic,"profilesBySideFull", _profilesBySideFull] call ALIVE_fnc_hashSet;

            _profilesActiveBySide = +_profilesBySideFull;
            [_logic,"profilesActiveBySide", _profilesActiveBySide] call ALIVE_fnc_hashSet;

            _profilesInActiveBySide = +_profilesBySideFull;
            [_logic,"profilesInActiveBySide", _profilesInActiveBySide] call ALIVE_fnc_hashSet;

            [_logic,"profilesByFaction", +_blankHash] call ALIVE_fnc_hashSet;
            [_logic,"profilesByFactionByType", +_blankHash] call ALIVE_fnc_hashSet;
            [_logic,"profilesByFactionByVehicleType", +_blankHash] call ALIVE_fnc_hashSet;

            private _profilesByType = [
                [
                    ["entity", []],
                    ["vehicle", []]
                ]
            ] call ALIVE_fnc_hashCreate;
            [_logic,"profilesByType", _profilesByType] call ALIVE_fnc_hashSet;

            private _profilesByVehicleType = [
                [
                    ["Car", []],
                    ["Tank", []],
                    ["Armored", []],
                    ["Truck", []],
                    ["Ship", []],
                    ["Helicopter", []],
                    ["Plane", []],
                    ["StaticWeapon", []],
                    ["Vehicle", []]
                ]
            ] call ALIVE_fnc_hashCreate;
            [_logic,"profilesByVehicleType", _profilesByVehicleType] call ALIVE_fnc_hashSet;

            _profilesByVehicleTypeEAST = +_profilesByVehicleType;
            [_profilesByVehicleTypeEAST,"Vehicle", []] call ALIVE_fnc_hashSet;

            _profilesByVehicleTypeWEST = +_profilesByVehicleType;
            [_profilesByVehicleTypeWEST,"Vehicle", []] call ALIVE_fnc_hashSet;

            _profilesByVehicleTypeGUER = +_profilesByVehicleType;
            [_profilesByVehicleTypeGUER,"Vehicle", []] call ALIVE_fnc_hashSet;

            _profilesByVehicleTypeCIV = +_profilesByVehicleType;
            [_profilesByVehicleTypeCIV,"Vehicle", []] call ALIVE_fnc_hashSet;

            _profilesByTypeEAST = +_profilesByType;
            _profilesByTypeWEST = +_profilesByType;
            _profilesByTypeGUER = +_profilesByType;
            _profilesByTypeCIV = +_profilesByType;

            private _catagoriesEAST = [
                [
                    ["type", _profilesByTypeEAST],
                    ["vehicleType", _profilesByVehicleTypeEAST]
                ]
            ] call ALIVE_fnc_hashCreate;

            private _catagoriesWEST = [
                [
                    ["type", _profilesByTypeWEST],
                    ["vehicleType", _profilesByVehicleTypeWEST]
                ]
            ] call ALIVE_fnc_hashCreate;

            private _catagoriesGUER = [
                [
                    ["type", _profilesByTypeGUER],
                    ["vehicleType", _profilesByVehicleTypeGUER]
                ]
            ] call ALIVE_fnc_hashCreate;

            private _catagoriesCIV = [
                [
                    ["type", _profilesByTypeCIV],
                    ["vehicleType", _profilesByVehicleTypeCIV]
                ]
            ] call ALIVE_fnc_hashCreate;

            private _profilesCatagorised = [
                [
                    ["EAST", _catagoriesEAST],
                    ["WEST", _catagoriesWEST],
                    ["GUER", _catagoriesGUER],
                    ["CIV", _catagoriesCIV]
                ]
            ] call ALIVE_fnc_hashCreate;
            [_logic,"profilesCatagorised",_profilesCatagorised] call ALIVE_fnc_hashSet;
        };
    };

    case "destroy": {
        [_logic, "debug", false] call MAINCLASS;

        if (isServer) then {
            [_logic, "destroy"] call SUPERCLASS;
        };
    };

    case "debug": {
        if !(_args isEqualType true) then {
            _result = [_logic,"debug"] call ALIVE_fnc_hashGet;
        } else {
            [_logic,"debug", _args] call ALIVE_fnc_hashSet;

            private _profiles = [_logic,"profiles"] call ALIVE_fnc_hashGet;

            {
                switch([_x,"type"] call ALIVE_fnc_hashGet) do {
                    case "entity": {
                        [_x,"debug", false] call ALIVE_fnc_profileEntity;
                    };
                    case "vehicle": {
                        [_x,"debug", false] call ALIVE_fnc_profileVehicle;
                    };
                };
            } forEach (_profiles select 2);

            if (_args) then {
                {
                    switch([_x, "type"] call ALIVE_fnc_hashGet) do {
                        case "entity": {
                            [_x,"debug", true] call ALIVE_fnc_profileEntity;
                        };
                        case "vehicle": {
                            [_x,"debug", true] call ALIVE_fnc_profileVehicle;
                        };
                    };
                } forEach (_profiles select 2);
            };

            _result = _args;
        };
    };

    case "state": {
        // Asked with nothing (the default objNull) it hands back its state; handed a state hash it restores it.
        // The test was the wrong way round, so a state passed in was saved over and the restore never ran.
        if (!(_args isEqualType []) || {_args isEqualTo []}) then {
            // Save state

            private _state = [] call ALIVE_fnc_hashCreate;

            // loop the class hash and set vars on the state hash
            {
                if(!(_x in ["super", "class"])) then {
                    [_state,_x,[_logic,_x] call ALIVE_fnc_hashGet] call ALIVE_fnc_hashSet;
                };
            } forEach (_logic select 1);

            _result = _state;
        } else {
            ASSERT_TRUE(typeName _args == "ARRAY",str typeName _args);

            // Restore state

            // loop the passed hash and set vars on the class hash
            {
                // Do not restore the retired, write-only position index from legacy saves.
                if (_x != "profilePositions") then {
                    [_logic,_x,[_args,_x] call ALIVE_fnc_hashGet] call ALIVE_fnc_hashSet;
                };
            } forEach (_args select 1);

            // restore profile lookup map
            // separate due to native hash not ALiVE hash
            private _profiles = [_logic, "profiles"] call ALIVE_fnc_hashGet;
            private _profilesById = createHashMap;
            private _profileValues = _profiles select 2;

            {
                _profilesById set [_x, _profileValues select _forEachIndex];
            } forEach (_profiles select 1);

            [_logic,"profilesById", _profilesById] call ALIVE_fnc_hashSet;
        };
    };

    case "registerProfile": {
        if (_args isEqualType []) then {
            private _profile = _args;

            ([_logic, ["profiles","profilesByType","profilesCatagorised","profilesById"]] call ALiVE_fnc_hashGetMany) params ["_profiles","_profilesByType","_profilesCatagorised","_profilesById"];

            private _profileSide = _profile select 2 select 3;
            private _profileID = _profile select 2 select 4;
            private _profileType = _profile select 2 select 5;
            private _profilePosition = _profile select 2 select 2;

            // insert into spacial grid
            private _spacialGrid = [ALiVE_profileSystem,"spacialGridProfiles"] call ALiVE_fnc_hashGet;
            _spacialGrid call ["insert", [[_profilePosition,_profile]]];

            private _profilesCatagorisedSide = [_profilesCatagorised, _profileSide] call ALIVE_fnc_hashGet;

            if (isnil "_profilesCatagorisedSide") exitwith {["Error on detecting correct side #hash for profile %1",_profileID] call ALiVE_fnc_dump};

            // store on main profiles hash. An ID the native index doesn't hold is in neither this hash nor the side
            // hash below (unregisterProfile takes it out of all three together), so it is appended to the hash's keys
            // and values as one pair: ALIVE_fnc_hashSet would first scan every key for it, which made registering
            // the whole mission's profiles grow with the square of their number. An ID already held keeps the old path.
            private _isNewID = !(_profileID in _profilesById);
            if (_isNewID) then {
                (_profiles select 1) pushBack _profileID;
                (_profiles select 2) pushBack _profile;
            } else {
                [_profiles, _profileID, _profile] call ALIVE_fnc_hashSet;
            };

            // Maintain the native profile-ID index.
            _profilesById set [_profileID, _profile];

            // store reference to main profile on by type hash
            _profilesType = [_profilesByType, _profileType] call ALIVE_fnc_hashGet;
            _profilesType pushback _profileID;

            // store reference to main profile on by catagorised type hash
            private _profilesCatagorisedTypes = [_profilesCatagorisedSide,"type"] call ALIVE_fnc_hashGet;
            _profilesCatagorisedType = [_profilesCatagorisedTypes,_profileType] call ALIVE_fnc_hashGet;
            _profilesCatagorisedType pushback _profileID;


            if ([_logic,"debug"] call ALIVE_fnc_hashGet) then {
                switch (_profileType) do {
                    case "entity": {
                        [_profile,"debug", true] call ALIVE_fnc_profileEntity;
                    };
                    case "vehicle": {
                        [_profile,"debug", true] call ALIVE_fnc_profileVehicle;
                    };
                };
                ["Profile Handler - Register Profile [%1]",_profileID] call ALiVE_fnc_dump;
            };

            if (_profileType in ["entity","vehicle"]) then {
                // store reference to main profile on by side hash
                private _profilesBySide = [_logic,"profilesBySide"] call ALIVE_fnc_hashGet;
                private _profilesSide = [_profilesBySide, _profileSide] call ALIVE_fnc_hashGet;
                _profilesSide pushback _profileID;

                // store profile on side hash
                private _profilesBySideFull = [_logic,"profilesBySideFull"] call ALIVE_fnc_hashGet;
                private _profilesSideFull = [_profilesBySideFull, _profileSide] call ALIVE_fnc_hashGet;
                if (_isNewID) then {
                    (_profilesSideFull select 1) pushBack _profileID;
                    (_profilesSideFull select 2) pushBack _profile;
                } else {
                    [_profilesSideFull, _profileID, _profile] call ALIVE_fnc_hashSet;
                };

                // store reference to main profile on by faction hash

                ([_logic, ["profilesByFaction","profilesByFactionByType","profilesByFactionByVehicleType"]] call ALiVE_fnc_hashGetMany) params ["_profilesByFaction","_profilesByFactionByType","_profilesByFactionByVehicleType"];

                // filed under the faction class's own spelling, and the profile given it too, so a profile made or
                // loaded with faction "b_araf" is found by an AI Commander of B_ARAF and leaves the same list it joined
                private _profileFaction = ([_profile,"faction"] call ALIVE_fnc_hashGet) call ALIVE_fnc_profileFactionName;
                [_profile,"faction",_profileFaction] call ALIVE_fnc_hashSet;

                // checked and made in one go: two placement modules registering the first groups of a faction at the same
                // time could otherwise each make the faction's lists, or one find the faction listed before its lists by
                // type were made, and throw "Undefined variable _profilefactiontype" below
                private ["_profilesFaction","_profilesFactionType","_profilesFactionVehicleType"];
                isNil {
                    _profilesFaction = [_profilesByFaction, _profileFaction] call ALIVE_fnc_hashGet;

                    if (!isnil "_profilesFaction") then {
                        _profilesFactionType = [_profilesByFactionByType,_profileFaction] call ALIVE_fnc_hashGet;
                        _profilesFactionVehicleType = [_profilesByFactionByVehicleType,_profileFaction] call ALIVE_fnc_hashGet;
                    } else {
                        _profilesFaction = [];
                        [_profilesByFaction,_profileFaction, _profilesFaction] call ALIVE_fnc_hashSet;

                        _profilesFactionType = [
                            [
                                ["entity", []],
                                ["vehicle", []]
                            ]
                        ] call ALIVE_fnc_hashCreate;
                        [_profilesByFactionByType,_profileFaction, _profilesFactionType] call ALIVE_fnc_hashSet;

                        _profilesFactionVehicleType = [
                            [
                                ["Car", []],
                                ["Tank", []],
                                ["Armored", []],
                                ["Truck", []],
                                ["Ship", []],
                                ["Helicopter", []],
                                ["Plane", []],
                                ["StaticWeapon", []],
                                ["Vehicle", []]
                            ]
                        ] call ALIVE_fnc_hashCreate;
                        [_profilesByFactionByVehicleType,_profileFaction, _profilesFactionVehicleType] call ALIVE_fnc_hashSet;
                    };
                };

                _profilesFaction pushback _profileID;

                private _profileFactionType = [_profilesFactionType, _profileType] call ALIVE_fnc_hashGet;
                _profileFactionType pushback _profileID;

                if ([_profile,"active"] call ALIVE_fnc_hashGet) then {
                    ([_logic, ["profilesActive","profilesActiveBySide","entitiesActive"]] call ALiVE_fnc_hashGetMany) params ["_profilesActive","_profilesActiveBySide","_entityProfilesActive"];

                    _profilesActive pushback _profileID;

                    // store profile on side hash
                    private _profilesActiveSide = [_profilesActiveBySide, _profileSide] call ALIVE_fnc_hashGet;
                    [_profilesActiveSide, _profileID, _profile] call ALIVE_fnc_hashSet;

                    if (_profileType == "entity") then {
                        _entityProfilesActive pushback _profileID;
                    };
                } else {
                    ([_logic, ["profilesInActive","profilesInActiveBySide","entitiesInActive"]] call ALiVE_fnc_hashGetMany) params ["_profilesInActive","_profilesInActiveBySide","_entityProfilesInActive"];

                    _profilesInActive pushback _profileID;

                    // store profile on side hash
                    private _profilesInActiveSide = [_profilesInActiveBySide, _profileSide] call ALIVE_fnc_hashGet;
                    [_profilesInActiveSide, _profileID, _profile] call ALIVE_fnc_hashSet;

                    if (_profileType == "entity") then {
                        _entityProfilesInActive pushback _profileID;
                    };
                };

                if (_profileType != "vehicle") then {
                    // if player entity
                    if ([_profile,"isPlayer"] call ALIVE_fnc_hashGet) then {
                        private _playerEntities = [_logic,"playerEntities"] call ALIVE_fnc_hashGet;
                        [_playerEntities, _profileID, _profile] call ALIVE_fnc_hashSet;
                    };

                    // if company id is set
                    private _profileCompany = [_profile,"companyID"] call ALIVE_fnc_hashGet;
                    if (_profileCompany != "") then {
                        private _profilesByCompany = [_logic,"profilesByCompany"] call ALIVE_fnc_hashGet;
                        private _profleByCompanyArray = [_profilesByCompany, _profileCompany] call ALIVE_fnc_hashGet;

                        if (isnil "_profleByCompanyArray") then {
                            [_profilesByCompany, _profileCompany, [_profileID]] call ALIVE_fnc_hashSet;
                        } else {
                            _profleByCompanyArray pushback _profileID;
                        };
                    };
                } else {
                    private _profileVehicleType = [_profile,"objectType"] call ALIVE_fnc_hashGet;

                    // vehicle type
                    private _profilesByVehicleType = [_logic,"profilesByVehicleType"] call ALIVE_fnc_hashGet;
                    private _profilesVehicleType = [_profilesByVehicleType,_profileVehicleType] call ALIVE_fnc_hashGet;
                    _profilesVehicleType pushback _profileID;

                    private _profileFactionVehicleType = [_profilesFactionVehicleType,_profileVehicleType] call ALIVE_fnc_hashGet;
                    _profileFactionVehicleType pushback _profileID;

                    private _profilesCatagorisedVehicleTypes = [_profilesCatagorisedSide,"vehicleType"] call ALIVE_fnc_hashGet;
                    private _profilesCatagorisedVehicleType = [_profilesCatagorisedVehicleTypes, _profileVehicleType] call ALIVE_fnc_hashGet;
                    _profilesCatagorisedVehicleType pushback _profileID;
                };
            };
        };
    };

    case "unregisterProfile": {
        if (_args isEqualType "") then {_args = [_logic,"getProfile", _args] call MAINCLASS};
        // An id that is already gone gives nothing back, and _args then no longer exists: the
        // test below logged "Undefined variable" (an id removed twice, or one that never existed).
        if (isNil "_args") exitWith {};

        if (_args isEqualType []) then {
            private _profile = _args;

            private _profiles = [_logic,"profiles"] call ALIVE_fnc_hashGet;
            private _profilesByType = [_logic,"profilesByType"] call ALIVE_fnc_hashGet;
            private _profilesCatagorised = [_logic,"profilesCatagorised"] call ALIVE_fnc_hashGet;

            private _profileSide = [_profile,"side"] call ALIVE_fnc_hashGet;
            private _profileID = [_profile,"profileID"] call ALIVE_fnc_hashGet;
            private _profileType = [_profile,"type"] call ALIVE_fnc_hashGet;
            private _profilePosition = [_profile,"position"] call ALIVE_fnc_hashGet;

            // remove from spacial grid
            private _spacialGrid = [ALiVE_profileSystem,"spacialGridProfiles"] call ALiVE_fnc_hashGet;
            _spacialGrid call ["remove", [_profilePosition,_profile]];

            private _profilesCatagorisedSide = [_profilesCatagorised, _profileSide] call ALIVE_fnc_hashGet;
            // a profile on a side with no tables was never registered (registerProfile refuses it): there is
            // nothing more to take it out of. A headless client's player profile was one, and its disconnect
            // ran on into the side tables below with an error at each
            if (isNil "_profilesCatagorisedSide") exitWith {
                [_profiles, _profileID] call ALIVE_fnc_hashRem;
                ([_logic, "profilesById"] call ALIVE_fnc_hashGet) deleteAt _profileID;
            };
            private _profilesCatagorisedTypes = [_profilesCatagorisedSide, "type"] call ALIVE_fnc_hashGet;
            private _profilesCatagorisedVehicleTypes = [_profilesCatagorisedSide, "vehicleType"] call ALIVE_fnc_hashGet;

            // remove on main profiles hash
            [_profiles, _profileID] call ALIVE_fnc_hashRem;

            // Maintain the native profile-ID index.
            private _profilesById = [_logic, "profilesById"] call ALIVE_fnc_hashGet;
            _profilesById deleteAt _profileID;

            // remove reference to main profile on by type hash
            private _profilesType = [_profilesByType, _profileType] call ALIVE_fnc_hashGet;
            _profilesType deleteat (_profilesType find _profileID);

            // remove reference to main profile on by catagorised type hash
            private _profilesCatagorisedType = [_profilesCatagorisedTypes, _profileType] call ALIVE_fnc_hashGet;
            _profilesCatagorisedType deleteat (_profilesCatagorisedType find _profileID);

            // disable debugging on the profile
            if([_profile, "debug"] call ALIVE_fnc_hashGet) then {
                switch(_profileType) do {
                    case "entity": {
                        _result = [_profile,"debug", false] call ALIVE_fnc_profileEntity;
                    };
                    case "civ": {
                        _result = [_profile,"debug", false] call ALIVE_fnc_profileCiv;
                    };
                    case "vehicle": {
                        _result = [_profile,"debug", false] call ALIVE_fnc_profileVehicle;
                    };
                };
            };

            // DEBUG -------------------------------------------------------------------------------------
            if([_logic,"debug"] call ALIVE_fnc_hashGet) then {
                ["Profile Handler - Un-Register Profile [%1]",_profileID] call ALiVE_fnc_dump;
                //_profile call ALIVE_fnc_inspectHash;
            };
            // DEBUG -------------------------------------------------------------------------------------

            if (_profileType in ["entity","vehicle"]) then {
                private _profileFaction = ([_profile,"faction"] call ALIVE_fnc_hashGet) call ALIVE_fnc_profileFactionName;
                private _profilesBySide = [_logic,"profilesBySide"] call ALIVE_fnc_hashGet;

                // remove reference to main profile on by side hash
                private _profilesSide = [_profilesBySide, _profileSide] call ALIVE_fnc_hashGet;
                _profilesSide deleteat (_profilesSide find _profileID);

                // remove profile on full side hash
                private _profilesBySideFull = [_logic,"profilesBySideFull"] call ALIVE_fnc_hashGet;
                private _profilesSide = [_profilesBySideFull, _profileSide] call ALIVE_fnc_hashGet;
                [_profilesSide, _profileID] call ALIVE_fnc_hashRem;

                // remove reference to main profile on by faction hash
                private _profilesByFaction = [_logic,"profilesByFaction"] call ALIVE_fnc_hashGet;
                private _profilesFaction = [_profilesByFaction, _profileFaction] call ALIVE_fnc_hashGet;
                _profilesFaction deleteat (_profilesFaction find _profileID);

                private _profilesByFactionByType = [_logic,"profilesByFactionByType"] call ALIVE_fnc_hashGet;
                private _profilesFactionType = [_profilesByFactionByType, _profileFaction] call ALIVE_fnc_hashGet;
                private _profileFactionType = [_profilesFactionType, _profileType] call ALIVE_fnc_hashGet;
                _profileFactionType deleteat (_profileFactionType find _profileID);

                private _profilesByFactionByVehicleType = [_logic,"profilesByFactionByVehicleType"] call ALIVE_fnc_hashGet;
                private _profilesFactionVehicleType = [_profilesByFactionByVehicleType, _profileFaction] call ALIVE_fnc_hashGet;

                if ([_profile, "active"] call ALIVE_fnc_hashGet) then {
                    // Remove ProfileID if any units are left
                    private _vehicle = [_profile,"vehicle"] call ALIVE_fnc_hashGet;
                    if !(isnil "_vehicle") then {_vehicle setvariable ["ProfileID",nil]};

                    private _units = [_profile,"units",[]] call ALIVE_fnc_hashGet;
                    if (count _units > 0) then {
                        {_x setVariable ["ProfileID",nil];
                    } foreach (units group (_units select 0))};

                    private _profilesActive = [_logic,"profilesActive"] call ALIVE_fnc_hashGet;
                    _profilesActive deleteat (_profilesActive find _profileID);

                    private _profilesActiveBySide = [_logic,"profilesActiveBySide"] call ALIVE_fnc_hashGet;
                    private _profilesActiveSide = [_profilesActiveBySide, _profileSide] call ALIVE_fnc_hashGet;
                    [_profilesActiveSide, _profileID] call ALIVE_fnc_hashRem;

                    if (_profileType == "entity") then {
                        private _entityProfilesActive = [_logic,"entitiesActive"] call ALIVE_fnc_hashGet;
                        _entityProfilesActive deleteat (_entityProfilesActive find _profileID);
                    };
                } else {
                    private _profilesInActiveBySide = [_logic,"profilesInActiveBySide"] call ALIVE_fnc_hashGet;
                    private _profilesInActive = [_logic,"profilesInActive"] call ALIVE_fnc_hashGet;

                    _profilesInActive deleteat (_profilesInActive find _profileID);

                    private _profilesInActiveSide = [_profilesInActiveBySide, _profileSide] call ALIVE_fnc_hashGet;
                    [_profilesInActiveSide, _profileID] call ALIVE_fnc_hashRem;

                    if (_profileType == "entity") then {
                        private _entityProfilesInActive = [_logic,"entitiesInActive"] call ALIVE_fnc_hashGet;
                        _entityProfilesInActive deleteat (_entityProfilesInActive find _profileID);
                    };
                };

                if (_profileType != "vehicle") then {
                    if([_profile,"isPlayer"] call ALIVE_fnc_hashGet) then {
                        private _playerEntities = [_logic,"playerEntities"] call ALIVE_fnc_hashGet;
                        [_playerEntities, _profileID] call ALIVE_fnc_hashRem;
                    };

                    // if company id is set
                    private _profileCompany = [_profile,"companyID"] call ALIVE_fnc_hashGet;
                    if (_profileCompany != "") then {
                        private _profilesByCompany = [_logic,"profilesByCompany"] call ALIVE_fnc_hashGet;
                        private _profleByCompanyArray = [_profilesByCompany, _profileCompany] call ALIVE_fnc_hashGet;
                        _profleByCompanyArray deleteat (_profleByCompanyArray find _profileID);
                    };
                } else {
                    private _profileVehicleType = [_profile,"objectType"] call ALIVE_fnc_hashGet;

                    // vehicle type
                    private _profilesByVehicleType = [_logic,"profilesByVehicleType"] call ALIVE_fnc_hashGet;
                    private _profilesVehicleType = [_profilesByVehicleType, _profileVehicleType] call ALIVE_fnc_hashGet;
                    _profilesVehicleType deleteat (_profilesVehicleType find _profileID);

                    private _profilesFactionVehicleType = [_profilesByFactionByVehicleType, _profileFaction] call ALIVE_fnc_hashGet;
                    _profileFactionVehicleType = [_profilesFactionVehicleType, _profileVehicleType] call ALIVE_fnc_hashGet;
                    _profileFactionVehicleType deleteat (_profileFactionVehicleType find _profileID);

                    private _profilesCatagorisedVehicleType = [_profilesCatagorisedVehicleTypes, _profileVehicleType] call ALIVE_fnc_hashGet;
                    _profilesCatagorisedVehicleType deleteat (_profilesCatagorisedVehicleType find _profileID);
                };
            };
        };
    };

    case "setActive": {
        private _profileID = _args select 0;
        private _side = _args select 1;
        private _profile = _args select 2;

        private _profilesInActive = [_logic, "profilesInActive"] call ALIVE_fnc_hashGet;
        private _profilesActive = [_logic, "profilesActive"] call ALIVE_fnc_hashGet;

        private _inactiveIndex = _profilesInActive find _profileID;
        if (_inactiveIndex != -1) then {
            _profilesInActive deleteat _inactiveIndex;
        };

        _profilesActive pushback _profileID;
        // the War Room's count of spawns (ALiVE_fnc_diagnostics, development builds)
        if (missionNamespace getVariable ["ALiVE_diag_active", false]) then { ALiVE_diag_spawns = ALiVE_diag_spawns + 1 };

        private _profilesActiveBySide = [_logic, "profilesActiveBySide"] call ALIVE_fnc_hashGet;
        private _profilesInActiveBySide = [_logic, "profilesInActiveBySide"] call ALIVE_fnc_hashGet;

        private _profilesInActiveSide = [_profilesInActiveBySide, _side] call ALIVE_fnc_hashGet;

        [_profilesInActiveSide, _profileID] call ALIVE_fnc_hashRem;

        private _profilesActiveSide = [_profilesActiveBySide, _side] call ALIVE_fnc_hashGet;
        [_profilesActiveSide, _profileID, _profile] call ALIVE_fnc_hashSet;
    };

    case "setInActive": {
        private _profileID = _args select 0;
        private _side = _args select 1;
        private _profile = _args select 2;

        private _profilesInActive = [_logic,"profilesInActive"] call ALIVE_fnc_hashGet;
        private _profilesActive = [_logic,"profilesActive"] call ALIVE_fnc_hashGet;

        private _activeIndex = _profilesActive find _profileID;
        if(_activeIndex != -1) then {
            _profilesActive deleteat _activeIndex;
        };

        _profilesInActive pushback _profileID;
        if (missionNamespace getVariable ["ALiVE_diag_active", false]) then { ALiVE_diag_despawns = ALiVE_diag_despawns + 1 };

        private _profilesActiveBySide = [_logic,"profilesActiveBySide"] call ALIVE_fnc_hashGet;
        private _profilesInActiveBySide = [_logic,"profilesInActiveBySide"] call ALIVE_fnc_hashGet;

        private _profilesActiveSide = [_profilesActiveBySide, _side] call ALIVE_fnc_hashGet;

        [_profilesActiveSide, _profileID] call ALIVE_fnc_hashRem;

        private _profilesInActiveSide = [_profilesInActiveBySide, _side] call ALIVE_fnc_hashGet;
        [_profilesInActiveSide, _profileID, _profile] call ALIVE_fnc_hashSet;
    };

    // A registered profile changes side: it is moved between the by-side lists as well, so the side it is
    // filed under always matches its own (a civilian empty gun taken over by a crew, see profileVehicle's
    // "addVehicleAssignment").
    case "changeSide": {
        _args params ["_profile", "_newSide"];
        private _profileID = _profile select 2 select 4;
        private _oldSide = _profile select 2 select 3;
        if (_oldSide == _newSide || {!(_newSide in ["EAST", "WEST", "GUER", "CIV"])}) exitWith {};
        if !(_profileID in ([_logic, "profilesById"] call ALIVE_fnc_hashGet)) exitWith { [_profile, "side", _newSide] call ALIVE_fnc_hashSet };

        private _bySide = [_logic, "profilesBySide"] call ALIVE_fnc_hashGet;
        private _ids = [_bySide, _oldSide, []] call ALIVE_fnc_hashGet;
        private _i = _ids find _profileID;
        if (_i >= 0) then { _ids deleteAt _i };
        ([_bySide, _newSide] call ALIVE_fnc_hashGet) pushBack _profileID;

        {
            private _hash = [_logic, _x] call ALIVE_fnc_hashGet;
            private _old = [_hash, _oldSide] call ALIVE_fnc_hashGet;
            if (!isNil "_old" && {_profileID in (_old select 1)}) then {
                [_old, _profileID] call ALIVE_fnc_hashRem;
                [[_hash, _newSide] call ALIVE_fnc_hashGet, _profileID, _profile] call ALIVE_fnc_hashSet;
            };
        } forEach ["profilesBySideFull", "profilesActiveBySide", "profilesInActiveBySide"];

        [_profile, "side", _newSide] call ALIVE_fnc_hashSet;
    };

    case "getPlayerEntities": {
        _result = [_logic,"playerEntities"] call ALIVE_fnc_hashGet;
    };

    case "getPlayerIndex":{
        _result = [_logic,"playerIndex"] call ALIVE_fnc_hashGet;
    };

    case "getActive": {
        _result = [_logic,"profilesActive"] call ALIVE_fnc_hashGet;
    };

    case "getInActive": {
        _result = [_logic,"profilesInActive"] call ALIVE_fnc_hashGet;
    };

    case "getActiveBySide": {
        private _profilesActiveBySide = [_logic, "profilesActiveBySide"] call ALIVE_fnc_hashGet;
        _result = [_profilesActiveBySide, _args] call ALIVE_fnc_hashGet;
    };

    case "getInActiveBySide": {
        private _side = _args;

        private _profilesInActiveSide = [_logic, "profilesInActiveBySide"] call ALIVE_fnc_hashGet;
        _result = [_profilesInActiveSide, _side] call ALIVE_fnc_hashGet;
    };

    case "setEntityActive": {
        private _profileID = _args;

        private _entityProfilesActive = [_logic, "entitiesActive"] call ALIVE_fnc_hashGet;
        private _entityProfilesInActive = [_logic, "entitiesInActive"] call ALIVE_fnc_hashGet;

        private _inactiveIndex = _entityProfilesInActive find _profileID;
        if (_inactiveIndex != -1) then {
            _entityProfilesInActive deleteat _inactiveIndex;
        };

        _entityProfilesActive pushback _profileID;
    };

    case "setEntityInActive": {
        private _profileID = _args;

        private _entityProfilesActive = [_logic,"entitiesActive"] call ALIVE_fnc_hashGet;
        private _entityProfilesInActive = [_logic,"entitiesInActive"] call ALIVE_fnc_hashGet;

        private _activeIndex = _entityProfilesActive find _profileID;
        if (_activeIndex != -1) then {
            _entityProfilesActive deleteat _activeIndex;
        };

        _entityProfilesInActive pushback _profileID;
    };

    case "getActiveEntities": {
        _result = [_logic, "entitiesActive"] call ALIVE_fnc_hashGet;
    };

    case "getInActiveEntities": {
        _result = [_logic, "entitiesInActive"] call ALIVE_fnc_hashGet;
    };

    case "getInActiveEntitiesForMarking": {
        private _entities = [_logic, "entitiesInActive"] call ALIVE_fnc_hashGet;
        _result = [];

        {
            private _profile = [ALIVE_profileHandler,"getProfile", _x] call ALIVE_fnc_profileHandler;

            if !(isNil "_profile") then {
                private _position = _profile select 2 select 2;
                private _side = _profile select 2 select 3;

                _result pushback [_position,_side];
            };
        } forEach _entities;
    };

    case "getProfile": {
        if (_args isEqualType "") then {
            private _profilesById = [_logic,"profilesById"] call ALIVE_fnc_hashGet;
            _result = _profilesById get _args;
        };
    };

    case "getProfiles": {
        _result = [_logic, "profiles"] call ALIVE_fnc_hashGet;
    };

    case "getProfilesByType": {
        if (_args isEqualType "") then {
            private _profilesByType = [_logic, "profilesByType"] call ALIVE_fnc_hashGet;

            _result = [_profilesByType, _args] call ALIVE_fnc_hashGet;
        };

    };

    case "getProfilesBySide": {
        if (_args isEqualType "") then {
            private _profilesBySide = [_logic, "profilesBySide"] call ALIVE_fnc_hashGet;

            _result = [_profilesBySide, _args] call ALIVE_fnc_hashGet;
        };
    };

    case "getProfilesBySideFull": {
        if (_args isEqualType "") then {
            private _profilesBySideFull = [_logic, "profilesBySideFull"] call ALIVE_fnc_hashGet;

            _result = [_profilesBySideFull, _args] call ALIVE_fnc_hashGet;
        };
    };

    case "getProfilesByFaction": {
        if (_args isEqualType "") then {
            private _profilesByFaction = [_logic, "profilesByFaction"] call ALIVE_fnc_hashGet;

            _result = [_profilesByFaction, _args call ALIVE_fnc_profileFactionName, []] call ALIVE_fnc_hashGet;
        };
    };

    case "getProfilesByFactionByType": {
        private _faction = (_args select 0) call ALIVE_fnc_profileFactionName;
        private _type = _args select 1;

        private _profilesByFactionByType = [_logic, "profilesByFactionByType"] call ALIVE_fnc_hashGet;
        private _profilesFactionType = [_profilesByFactionByType, _faction] call ALIVE_fnc_hashGet;
        // A faction only appears here once one of its profiles has registered, so asking
        // about one that has raised nothing yet answers with nothing, and that removes the
        // variable rather than emptying it. The read below would then take this whole
        // getter down, and the caller's own checks for an empty answer never get to run.
        // Nothing is what the caller means by an empty list, which is what the sibling
        // getter just above already returns.
        if (isNil "_profilesFactionType") exitWith {_result = []};

        _result = [_profilesFactionType, _type] call ALIVE_fnc_hashGet;
    };

    case "getProfilesByFactionByVehicleType": {
        private _faction = (_args select 0) call ALIVE_fnc_profileFactionName;
        private _type = _args select 1;

        private _profilesByFactionByVehicleType = [_logic, "profilesByFactionByVehicleType"] call ALIVE_fnc_hashGet;
        private _profilesFactionType = [_profilesByFactionByVehicleType, _faction] call ALIVE_fnc_hashGet;
        // A faction only appears here once one of its profiles has registered, so asking
        // about one that has raised nothing yet answers with nothing, and that removes the
        // variable rather than emptying it. The read below would then take this whole
        // getter down, and the caller's own checks for an empty answer never get to run.
        // Nothing is what the caller means by an empty list, which is what the sibling
        // getter just above already returns.
        if (isNil "_profilesFactionType") exitWith {_result = []};

        _result = [_profilesFactionType, _type] call ALIVE_fnc_hashGet;
    };

    case "getFactionBreakdown": {
        private["_faction","_factionProfiles","_factionEntityProfiles","_factionVehicleProfiles","_factionVehicleCars","_factionVehicleTanks","_factionVehicleArmoured",
        "_factionVehicleTruck","_factionVehicleShips","_factionVehicleHelicopters","_factionVehiclePlane","_breakdown","_factionVehicleArmored"];

        if (typeName _args == "STRING") then {
            _faction = _args;

            _factionProfiles = [ALIVE_profileHandler, "getProfilesByFaction", _faction] call ALIVE_fnc_profileHandler;

            _factionEntityProfiles = [ALIVE_profileHandler, "getProfilesByFactionByType", [_faction,'entity']] call ALIVE_fnc_profileHandler;
            _factionVehicleProfiles = [ALIVE_profileHandler, "getProfilesByFactionByType", [_faction,'vehicle']] call ALIVE_fnc_profileHandler;

            _factionVehicleCars = [ALIVE_profileHandler, "getProfilesByFactionByVehicleType", [_faction,'Car']] call ALIVE_fnc_profileHandler;
            _factionVehicleTanks = [ALIVE_profileHandler, "getProfilesByFactionByVehicleType", [_faction,'Tank']] call ALIVE_fnc_profileHandler;
            _factionVehicleArmored = [ALIVE_profileHandler, "getProfilesByFactionByVehicleType", [_faction,'Armored']] call ALIVE_fnc_profileHandler;
            _factionVehicleTruck = [ALIVE_profileHandler, "getProfilesByFactionByVehicleType", [_faction,'Truck']] call ALIVE_fnc_profileHandler;
            _factionVehicleShips = [ALIVE_profileHandler, "getProfilesByFactionByVehicleType", [_faction,'Ship']] call ALIVE_fnc_profileHandler;
            _factionVehicleHelicopters = [ALIVE_profileHandler, "getProfilesByFactionByVehicleType", [_faction,'Helicopter']] call ALIVE_fnc_profileHandler;
            _factionVehiclePlane = [ALIVE_profileHandler, "getProfilesByFactionByVehicleType", [_faction,'Plane']] call ALIVE_fnc_profileHandler;

            _breakdown = [] call ALIVE_fnc_hashCreate;
            [_breakdown, "total", count _factionProfiles] call ALIVE_fnc_hashSet;
            [_breakdown, "entity", count _factionEntityProfiles] call ALIVE_fnc_hashSet;
            [_breakdown, "vehicle", count _factionVehicleProfiles] call ALIVE_fnc_hashSet;
            [_breakdown, "car", count _factionVehicleCars] call ALIVE_fnc_hashSet;
            [_breakdown, "tank", count _factionVehicleTanks] call ALIVE_fnc_hashSet;
            [_breakdown, "armor", count _factionVehicleArmored] call ALIVE_fnc_hashSet;
            [_breakdown, "truck", count _factionVehicleTruck] call ALIVE_fnc_hashSet;
            [_breakdown, "ship", count _factionVehicleShips] call ALIVE_fnc_hashSet;
            [_breakdown, "helicopters", count _factionVehicleHelicopters] call ALIVE_fnc_hashSet;
            [_breakdown, "plane", count _factionVehiclePlane] call ALIVE_fnc_hashSet;

            _result = _breakdown;
        };
    };

    case "getProfilesByVehicleType": {
        if (_args isEqualType "") then {
            private _profilesByVehicleType = [_logic, "profilesByVehicleType"] call ALIVE_fnc_hashGet;

            _result = [_profilesByVehicleType, _args] call ALIVE_fnc_hashGet;
        };
    };

    case "getProfilesByCompany": {
        if (_args isEqualType "") then {
            private _profilesByCompany = [_logic,"profilesByCompany"] call ALIVE_fnc_hashGet;

            _result = [_profilesByCompany, _args] call ALIVE_fnc_hashGet;
        };
    };

    case "getProfilesByCategory": {
        private _side = _args select 0;
        private _type = _args select 1;
        private _vehicleType = param [2, "none"];

        private _profilesCatagorised = [_logic,"profilesCatagorised"] call ALIVE_fnc_hashGet;

        if (_vehicleType == "none") then {
            // return the sides type
            _result = [[[_profilesCatagorised, _side] call ALIVE_fnc_hashGet,"type"] call ALIVE_fnc_hashGet, _type] call ALIVE_fnc_hashGet;
        }else{
            // return the sides vehicle type
            _result = [[[_profilesCatagorised, _side] call ALIVE_fnc_hashGet,"vehicleType"] call ALIVE_fnc_hashGet, _vehicleType] call ALIVE_fnc_hashGet;
        };
    };

    case "getNextInsertID": {
        private _profileCount = [_logic,"profileCount"] call ALIVE_fnc_hashGet;
        _result = _profileCount;

        _profileCount = _profileCount + 1;
        [_logic,"profileCount", _profileCount] call ALIVE_fnc_hashSet;
    };

    case "getNextInsertEntityID": {
        private _entityCount = [_logic,"profileEntityCount"] call ALIVE_fnc_hashGet;
        _result = format["entity_%1", _entityCount];

        _entityCount = _entityCount + 1;
        [_logic,"profileEntityCount", _entityCount] call ALIVE_fnc_hashSet;
    };

    case "getNextInsertVehicleID": {
        private _vehicleCount = [_logic,"profileVehicleCount"] call ALIVE_fnc_hashGet;
        _result = format["vehicle_%1", _vehicleCount];

        _vehicleCount = _vehicleCount + 1;
        [_logic,"profileVehicleCount", _vehicleCount] call ALIVE_fnc_hashSet;
    };

    case "getUnitCount": {
        private _unitCount = 0;

        {
            if((_x select 2 select 5) == "entity") then {
                _unitCount = _unitCount + ([_x,"unitCount"] call ALIVE_fnc_profileEntity);
            }
        } forEach (([_logic,"profiles"] call ALIVE_fnc_hashGet) select 2);

        _result = _unitCount;
    };

    case "getVehicleCount": {
        private _vehicles = [_logic,"getProfilesByType", "vehicle"] call MAINCLASS;
        _result = count _vehicles;
    };

    case "reset": {
        private _profiles = [_logic, "getProfiles"] call MAINCLASS;

        {
            private _profile = [_profiles, _x] call ALIVE_fnc_hashGet;
            if (isNil "_profile") then { continue }; // unregistered by the simulator while this loop was suspended

            //_profile call ALIVE_fnc_inspectHash;

            private _profileType = _profile select 2 select 5;
            private _isPlayer = false;

            if (_profileType == "entity") then {
                _isPlayer = _profile select 2 select 30;
            };

            if!(_isPlayer) then {
                if(_profileType == "entity") then {
                    [_profile, "destroy"] call ALIVE_fnc_profileEntity;
                }else{
                    [_profile, "destroy"] call ALIVE_fnc_profileVehicle;
                };
            };

        } forEach +(_profiles select 1); // a copy: each destroy takes its own key out of this list, and
                                         // walking the list itself left every second profile standing

        // the whole handler state, about 350 RPT lines a load: with debug on only
        if ([_logic, "debug", false] call ALIVE_fnc_hashGet) then {
            private _state = [_logic, "state"] call MAINCLASS;
            _state call ALIVE_fnc_inspectHash;
        };
    };

    case "saveProfileData": {

        private ["_message","_messages","_saveResult","_datahandler","_exportProfiles","_async","_missionName","_message"];

        _result = [false,[]];
        // tells the War Room mod a save is under way (ALiVE_fnc_storeFile "busyStart")
        ["busyStart"] call ALiVE_fnc_storeFile;

        private _splitAt = diag_tickTime;
        _exportProfiles = [_logic, "exportProfileData"] call MAINCLASS;
        private _exportMs = round ((diag_tickTime - _splitAt) * 1000);

        if(isNil"ALIVE_profileDatahandler") then {

            if(ALiVE_SYS_DATA_DEBUG_ON) then {
                ["SYS PROFILE - SAVE PROFILE, CREATE DATA HANDLER - NO!"] call ALiVE_fnc_dump;
            };

            ALIVE_profileDatahandler = [nil, "create"] call ALIVE_fnc_Data;
            [ALIVE_profileDatahandler,"storeType",true] call ALIVE_fnc_Data;
        };

        [_logic, "census", ["at the save", count (_exportProfiles select 1), _exportProfiles select 1]] call MAINCLASS;

        _message = format["ALiVE Profile System - Preparing to save %1 profiles..",count(_exportProfiles select 1)];
        _messages = _result select 1;
        _messages pushback _message;


        _async = false; // Wait for response from server
        _missionName = ([""] call ALiVE_fnc_storeKeys) select 0; // group, mission and map

        // The synced squads this save knows (ALIVE_fnc_profileSystem "editorSquads"), beside the forces and in the same
        // store. Put in without writing the file, as the save of the forces below writes it
        if (!isNil "ALiVE_editorSquads") then {
            isNil {
                private _was = ["get", _missionName] call ALiVE_fnc_storeFile;
                private _store = if (isNil "_was") then { [] call ALIVE_fnc_hashCreate } else { [_was select 0, (_was select 1) + [], (_was select 2) + [], _was select 3] };
                private _slot = [] call ALIVE_fnc_hashCreate;
                [_slot, "squads", +ALiVE_editorSquads] call ALIVE_fnc_hashSet;
                if (([_store, "sys_profile_editor", []] call ALIVE_fnc_hashGet) isNotEqualTo _slot) then {
                    [_store, "sys_profile_editor", _slot] call ALIVE_fnc_hashSet;
                    ["set", _missionName, _store] call ALiVE_fnc_storeFile;
                };
            };
        };

        _splitAt = diag_tickTime;
        _saveResult = [ALIVE_profileDatahandler, "bulkSave", ["sys_profile", _exportProfiles, _missionName, _async]] call ALIVE_fnc_Data;
        // read by the autosave's AUTOSAVE event: gathering the profiles against storing them
        private _reused = missionNamespace getVariable ["ALiVE_profileExportReused", []];
        ALiVE_profileExportReused = nil;
        ALiVE_diag_profileSaveSplit = format ["; %1 profiles: gather %2, store %3%4", count (_exportProfiles select 1), _exportMs, round ((diag_tickTime - _splitAt) * 1000),
            if (_reused isEqualTo []) then {""} else { format [" (%1 prepared before the save, %2 exported in it)", _reused select 0, _reused select 1] }];

        _result set [0,_saveResult];

        _message = format["ALiVE Profile System - Save Result: %1",_saveResult];
        _messages = _result select 1;
        _messages pushback _message;

        if(ALiVE_SYS_DATA_DEBUG_ON) then {
            ["SYS PROFILE - SAVE PROFILE DATA RESULT: %1",_saveResult] call ALiVE_fnc_dump;
        };
        ["busyEnd"] call ALiVE_fnc_storeFile;

    };

    case "loadProfileData": {

        private ["_datahandler","_importProfiles","_async","_missionName"];

        if(isNil"ALIVE_profileDatahandler") then {

            if(ALiVE_SYS_DATA_DEBUG_ON) then {
                ["LOAD PROFILE, CREATE DATA HANDLER"] call ALIVE_fnc_dump;
            };

            ALIVE_profileDatahandler = [nil, "create"] call ALIVE_fnc_Data;
            [ALIVE_profileDatahandler,"storeType",true] call ALIVE_fnc_Data;
        };

        _async = false; // Wait for response from server
        _missionName = ([""] call ALiVE_fnc_storeKeys) select 0; // group, mission and map

        if(ALiVE_SYS_DATA_DEBUG_ON) then {
            ["SYS PROFILE - LOAD PROFILE DATA NOW - MISSION NAME: %1! PLEASE WAIT...",_missionName] call ALiVE_fnc_dump;
        };

        private _readStart = diag_tickTime;
        _result = [ALIVE_profileDatahandler, "bulkLoad", ["sys_profile", _missionName, _async]] call ALIVE_fnc_Data;
        ALiVE_profileRestoreReadTime = diag_tickTime - _readStart;

        if(ALiVE_SYS_DATA_DEBUG_ON) then {
            ["SYS PROFILE - LOAD PROFILE DATA RESULT: %1",_result] call ALiVE_fnc_dump;
        };

    };

    case "exportProfileData": {
        private["_profiles","_exportProfiles","_profile","_profileID","_profileType","_isPlayer","_exportProfile","_isPlayer","_vehicleAssignments","_assignmentKeys",
        "_assignmentValues","_ranks","_side","_spawnType","_entitiesInCommandOf","_entitiesInCargoOf","_vehiclesInCommandOf","_vehiclesInCargoOf","_ranksMap",
        "_exportRanks","_classes","_exportClasses","_rankMap"];

        if(ALiVE_SYS_DATA_DEBUG_ON) then {
            ["SYS PROFILE - EXPORT PROFILE DATA..."] call ALiVE_fnc_dump;
        };

        _profiles = [_logic, "getProfiles"] call MAINCLASS;
        _exportProfiles = [] call ALIVE_fnc_hashCreate;

        // Given a list of profiles, only those are exported (prepareExportProfileData uses this).
        private _exportList = if (_args isEqualType []) then { _args } else { _profiles select 2 };

        // Profiles prepareExportProfileData exported shortly before, a few at a time, are reused when
        // nothing in them has changed since and they are still not spawned, so the save's one frame
        // only exports the rest. The prepared copies are used once.
        private _prepared = missionNamespace getVariable "ALiVE_profileExportCache";
        ALiVE_profileExportCache = nil;
        if (!(_args isEqualType []) && {!isNil "_prepared"}) exitWith {
            private _entries = [];
            private _redo = [];
            {
                private _one = _x;
                private _id = _x select 2 select 4;
                private _hit = if ([_x, "active", false] call ALIVE_fnc_hashGet) then { nil } else { _prepared get _id };
                if (!isNil "_hit" && {(_hit select 0) isEqualTo ([_logic, "exportSignature", _x] call MAINCLASS)}) then {
                    // where it is now, which way it faces, and when the simulator last moved it
                    private _entry = _hit select 1;
                    {
                        if (_x in (_entry select 1)) then { [_entry, _x, [_one, _x] call ALIVE_fnc_hashGet] call ALIVE_fnc_hashSet };
                    } forEach ["position", "direction", "timeLastSim"];
                    _entries pushBack [_id, _entry];
                } else {
                    _entries pushBack [_id];
                    _redo pushBack _x;
                };
            } forEach (_profiles select 2);
            private _fresh = [_logic, "exportProfileData", _redo] call MAINCLASS;
            {
                _x params ["_id", "_entry"];
                if (isNil "_entry") then { _entry = [_fresh, _id] call ALIVE_fnc_hashGet };
                // a player's profile has no entry, as before
                if (!isNil "_entry") then { [_exportProfiles, _id, _entry] call ALIVE_fnc_hashSet };
            } forEach _entries;
            missionNamespace setVariable ["ALiVE_profileExportReused", [count _entries - count _redo, count _redo]];
            _result = _exportProfiles;
        };

        _ranksMap = [] call ALIVE_fnc_hashCreate;
        [_ranksMap, "PRIVATE", 0] call ALIVE_fnc_hashSet;
        [_ranksMap, "CORPORAL", 1] call ALIVE_fnc_hashSet;
        [_ranksMap, "SERGEANT", 2] call ALIVE_fnc_hashSet;
        [_ranksMap, "LIEUTENANT", 3] call ALIVE_fnc_hashSet;
        [_ranksMap, "CAPTAIN", 4] call ALIVE_fnc_hashSet;
        [_ranksMap, "MAJOR", 5] call ALIVE_fnc_hashSet;
        [_ranksMap, "COLONEL", 6] call ALIVE_fnc_hashSet;

        // Where something spawned is at the moment of the save, as despawn reads it. The stored place only follows a group
        // while an Arma waypoint is running, so a squad led by doMove, High Command or another mod came back where it
        // was made. [] for something in the air (a helicopter, a parachutist), which keeps its stored place, for a plane,
        // which goes back to its parking place rather than the runway it was on, and for something gone.
        // isTouchingGround can read false for another machine's vehicle, so the height counts too.
        private _fnc_livePlace = {
            params ["_object"];
            private _ride = vehicle _object;
            if (isNull _object || {!alive _object} || {_ride isKindOf "Plane"} || {!isTouchingGround _ride && {((getPos _ride) select 2) > 5}}) exitWith {[]};
            private _at = getPosATL _ride;
            if ((_at select [0, 2]) isEqualTo [0, 0]) then {[]} else {_at}
        };

        private _fnc_exportOne = {
            _profile = _x;
            _profileID = _profile select 2 select 4;
            _profileType = _profile select 2 select 5;
            _isPlayer = false;

            if(_profileType == "entity") then {
                _isPlayer = _profile select 2 select 30;
            };

            // A group with no men left (an empty vehicle sentry was found in a save) is left out, as a
            // player's is: the load would bring back a group of nobody. The load already drops a vehicle's
            // link to a group the save doesn't hold.
            private _noMen = _profileType == "entity" && {count (_profile select 2 select 11) == 0};

            if (!_isPlayer && {!_noMen}) then {

                _vehicleAssignments = _profile select 2 select 7;
                _assignmentKeys = _vehicleAssignments select 1;
                _assignmentValues = _vehicleAssignments select 2;

                if(_profileType == "entity") then {

                    _exportProfile = [_profile, [], [
                        "debug",
                        "active",
                        "leader",
                        "group",
                        "cargo",
                        "busy",
                        "busyReason",
                        "companyID",
                        // "groupID" is saved: the callsign it is given back on load (#1166)
                        "waypoints",
                        "waypointsCompleted",
                        "units",
                        /*"hasSimulated",*/
                        "isCycling",
                        /*"activeCommands",*/
                        "inactiveCommands",
                        "debugMarkers",
                        "speedPerSecond",
                        /*"despawnPosition",*/
                        "vehicleAssignments",
                        "markers",
                        "damages",
                        "positions",
                        "isPlayer",
                        "pendingWaypointPaths",
                        "unitCount",
                        "ranks",
                        "side",
                        "isSPE",
                        "aiBehaviour",
                        // The objective a placed group belongs to, held as the whole objective
                        // with its building list. Saved, that is a full copy of the objective in
                        // every group placed on it, about 100,000 characters each, and the load
                        // never reads it back.
                        "homeCluster"
                    ]] call ALIVE_fnc_hashCopy;

                    [_exportProfile, "type", 1] call ALIVE_fnc_hashSet;

                    if (_profile select 2 select 1) then {
                        private _livePlace = [leader (_profile select 2 select 13)] call _fnc_livePlace;
                        if (_livePlace isNotEqualTo []) then {
                            { [_exportProfile, _x, +_livePlace] call ALIVE_fnc_hashSet } forEach ["position", "despawnPosition"];
                        };
                        // Men who got into a vehicle during play that isn't their group's own (an empty tank, a player's
                        // truck): which seat each has, or they come back on foot beside it. Their own vehicles are in the
                        // assignments. [[vehicle class, its place, [[man, role, cargo index, turret], ...]], ...]
                        private _rideSeats = [];
                        private _ownRides = (_profile select 2 select 7) select 1;
                        {
                            private _man = _x;
                            private _ride = if (_man isEqualType objNull) then { objectParent _man } else { objNull };
                            if (!isNull _ride && {alive _man} && {!((_ride getVariable ["profileID", ""]) in _ownRides)} && {([_man] call _fnc_livePlace) isNotEqualTo []}) then {
                                private _crewRow = (fullCrew _ride) select { (_x select 0) isEqualTo _man };
                                if (_crewRow isNotEqualTo []) then {
                                    private _at = getPosATL _ride;
                                    private _seat = [_forEachIndex, toLower (_crewRow select 0 select 1), _crewRow select 0 select 2, _crewRow select 0 select 3];
                                    private _known = _rideSeats findIf { (_x select 1) isEqualTo _at };
                                    if (_known < 0) then { _rideSeats pushBack [typeOf _ride, _at, [_seat]] } else { (_rideSeats select _known select 2) pushBack _seat };
                                };
                            };
                        } forEach (_profile select 2 select 21);
                        if (_rideSeats isNotEqualTo [] || {"rideSeats" in (_exportProfile select 1)}) then { [_exportProfile, "rideSeats", _rideSeats] call ALIVE_fnc_hashSet };
                    };

                    _ranks = _profile select 2 select 20;
                    _exportRanks = [];

                    {
                        if(!isNil "_x") then {
                            if(typeName _x == "STRING") then {
                                _rankMap = [_ranksMap, toUpper(_x),"PRIVATE"] call ALIVE_fnc_hashGet;

                                if(typeName _rankMap == "SCALAR") then {
                                    _exportRanks pushback _rankMap;
                                }else{
                                    _exportRanks pushback 0;
                                };
                            }else{
                                 _exportRanks pushback 0;
                             };
                        }else{
                            _exportRanks pushback 0;
                        };
                    } forEach _ranks;

                    // Privates at the end of the list are left out to keep the save small: the load fills the
                    // list back up to one rank a man, with private for each one missing.
                    while {_exportRanks isNotEqualTo [] && {(_exportRanks select -1) isEqualTo 0}} do { _exportRanks deleteAt (count _exportRanks - 1) };
                    [_exportProfile, "ranks", _exportRanks] call ALIVE_fnc_hashSet;

                    _classes = _profile select 2 select 11;
                    _exportClasses = [];
                    private _exportDamages = [];
                    private _profileDamages = _profile select 2 select 19;
                    private _profileUnits = _profile select 2 select 21;
                    private _profileActive = _profile select 2 select 1;

                    {
                        if!(isNil "_x") then {
                            if(typeName _x == "STRING") then {
                                _exportClasses pushback _x;
                                // profile unit damages are updated on despawn
                                // this assures we persist current values for spawned units
                                private _damage = _profileDamages param [_forEachIndex, 0];
                                if (_profileActive) then {
                                    private _unit = _profileUnits param [_forEachIndex, objNull];
                                    if (!isNull _unit) then { _damage = damage _unit };
                                };
                                _exportDamages pushBack _damage;
                            };
                        };
                    } forEach _classes;

                    [_exportProfile, "unitClasses", _exportClasses] call ALIVE_fnc_hashSet;
                    // the men at the end of the list who are unhurt are left out, as the load reads a missing one as unhurt
                    while {_exportDamages isNotEqualTo [] && {(_exportDamages select -1) isEqualTo 0}} do { _exportDamages deleteAt (count _exportDamages - 1) };
                    [_exportProfile, "damages", _exportDamages] call ALIVE_fnc_hashSet;

                    _side = _profile select 2 select 3;

                    [_exportProfile, "side", [_side] call ALIVE_fnc_sideTextToNumber] call ALIVE_fnc_hashSet;

                    _vehiclesInCommandOf = [_exportProfile, "vehiclesInCommandOf"] call ALIVE_fnc_hashGet;
                    if(count _vehiclesInCommandOf == 0) then {
                        [_exportProfile, "vehiclesInCommandOf"] call ALIVE_fnc_hashRem;
                    };

                    _vehiclesInCargoOf = [_exportProfile, "vehiclesInCargoOf"] call ALIVE_fnc_hashGet;
                    if(count _vehiclesInCargoOf == 0) then {
                        [_exportProfile, "vehiclesInCargoOf"] call ALIVE_fnc_hashRem;
                    };
                    
                    _isSPE = [_profile, "isSPE", false] call ALIVE_fnc_hashGet;
                    [_exportProfile, "isSPE", _isSPE] call ALIVE_fnc_hashSet;

                    _aiBehaviour = [_profile, "aiBehaviour", "AWARE"] call ALIVE_fnc_hashGet;
                    [_exportProfile, "aiBehaviour", _aiBehaviour] call ALIVE_fnc_hashSet;

                    // The route, so a reloaded group carries on with it rather than standing still (#756).
                    // Each waypoint is saved without what cannot outlive the session: a statement names the
                    // commander's state machine by a handle that means nothing after a restart, and its quotes
                    // break a Cloud save. The wander ambient movement lays is left out, as despawn leaves it.
                    // A Cloud save keeps one value type per key name and the profile's own "type" is a number,
                    // so the waypoint type travels as "waypointType". isCycling is worked out again on load.
                    private _exportWaypoint = {
                        params ["_waypoint"];
                        private _statements = [_waypoint, "statements", ""] call ALIVE_fnc_hashGet;
                        if (_statements isEqualType [] && {count _statements > 1} && {(_statements select 1) isEqualTo "_disableSimulation = true;"}) exitWith {[]};
                        if ((([_waypoint, "position", [0,0,0]] call ALIVE_fnc_hashGet) select [0,2]) isEqualTo [0,0]) exitWith {[]};
                        private _copy = [_waypoint] call ALIVE_fnc_hashCopy;
                        private _waypointType = [_copy, "type", "MOVE"] call ALIVE_fnc_hashGet;
                        [_copy, "type"] call ALIVE_fnc_hashRem;
                        [_copy, "waypointType", _waypointType] call ALIVE_fnc_hashSet;
                        { [_copy, _x, ""] call ALIVE_fnc_hashSet } forEach ["statements", "description", "attachVehicle"];
                        // A setting still at its default is left out, as the load puts each default back: the
                        // route was about a tenth of a large mission's save, most of it these same defaults.
                        {
                            _x params ["_wpKey", "_wpDefault"];
                            if (([_copy, _wpKey] call ALIVE_fnc_hashGet) isEqualTo _wpDefault) then { [_copy, _wpKey] call ALIVE_fnc_hashRem };
                        } forEach [["waypointType", "MOVE"], ["speed", "UNCHANGED"], ["formation", "NO CHANGE"], ["combatMode", "NO CHANGE"],
                            ["behaviour", "UNCHANGED"], ["description", ""], ["attachVehicle", ""], ["statements", ""], ["name", ""],
                            ["radius", 0], ["completionRadius", -1], ["timeout", []]];
                        _copy
                    };

                    private _exportWaypoints = [];
                    private _exportWaypointsCompleted = [];
                    private _exportGroup = _profile select 2 select 13;
                    if ((_profile select 2 select 1) && {!isNull _exportGroup}) then {
                        // A spawned group's stored route is the one it spawned with, so read how far it has got,
                        // in the order despawn uses. Its completed waypoints are among the real ones already.
                        private _groupWaypoints = waypoints _exportGroup;
                        private _current = (currentWaypoint _exportGroup) min (count _groupWaypoints);
                        private _route = _groupWaypoints select [_current];
                        if ((_groupWaypoints findIf {waypointType _x == "CYCLE"}) >= 0) then {
                            _route append (_groupWaypoints select [1, (_current - 1) max 0]);
                        };
                        {
                            private _exported = [[_x] call ALIVE_fnc_waypointToProfileWaypoint] call _exportWaypoint;
                            if (count _exported > 0) then { _exportWaypoints pushBack _exported };
                        } forEach _route;
                    } else {
                        {
                            private _exported = [_x] call _exportWaypoint;
                            if (count _exported > 0) then { _exportWaypoints pushBack _exported };
                        } forEach (_profile select 2 select 16);
                        {
                            private _exported = [_x] call _exportWaypoint;
                            if (count _exported > 0) then { _exportWaypointsCompleted pushBack _exported };
                        } forEach (_profile select 2 select 17);
                    };
                    [_exportProfile, "waypoints", _exportWaypoints] call ALIVE_fnc_hashSet;
                    [_exportProfile, "waypointsCompleted", _exportWaypointsCompleted] call ALIVE_fnc_hashSet;

                    // store waypoints that have not been given a defined route by pathfinding
                    // when loaded, fresh requests to pathfinding will be registered
                    private _exportPendingOrders = [];
                    {
                        private _method = _x select 1;
                        if (_method in ["addWaypoint", "insertWaypoint"]) then {
                            private _exported = [_x select 3] call _exportWaypoint;
                            if (count _exported > 0) then { _exportPendingOrders pushBack [_method, _exported] };
                        };
                    } forEach ([_profile, "pendingWaypointPaths", []] call ALIVE_fnc_hashGet);
                    if (count _exportPendingOrders > 0) then {
                        [_exportProfile, "pendingWaypointOrders", _exportPendingOrders] call ALIVE_fnc_hashSet;
                    };

                }else{

                    _exportProfile = [_profile, [], [
                        "debug",
                        "active",
                        "vehicle",
                        /*"hasSimulated",*/
                        "debugMarkers",
                        "speedPerSecond",
                        /*"despawnPosition",*/
                        "vehicleAssignments",
                        "ammo",
                        "canMove",
                        "canFire",
                        "needReload",
                        "fuel",
                        "damage",
                        "side",
                        "isSPE",
                        "aiBehaviour"
                    ]] call ALIVE_fnc_hashCopy;

                    [_exportProfile, "type", 2] call ALIVE_fnc_hashSet;

                    _side = _profile select 2 select 3;
                    [_exportProfile, "side", [_side] call ALIVE_fnc_sideTextToNumber] call ALIVE_fnc_hashSet;

                    _entitiesInCommandOf = [_exportProfile, "entitiesInCommandOf"] call ALIVE_fnc_hashGet;
                    if(count _entitiesInCommandOf == 0) then {
                        [_exportProfile, "entitiesInCommandOf"] call ALIVE_fnc_hashRem;
                    };

                    _entitiesInCargoOf = [_exportProfile, "entitiesInCargoOf"] call ALIVE_fnc_hashGet;
                    if(count _entitiesInCargoOf == 0) then {
                        [_exportProfile, "entitiesInCargoOf"] call ALIVE_fnc_hashRem;
                    };

                    // Fuel, damage and ammo are kept across a save, so a vehicle doesn't come back
                    // full, whole and re-armed after a reload. A spawned vehicle is read live, as the
                    // profile only catches up when it despawns. Each is written only when it differs
                    // from a fresh vehicle, so the save only grows by the vehicles that have been in
                    // action: fuel and damage to two places, and ammo only once a magazine is down.
                    private _liveVehicle = _profile select 2 select 10;
                    private _isLive = !isNull _liveVehicle && {alive _liveVehicle};
                    private _saveFuel = if (_isLive) then { fuel _liveVehicle } else { _profile select 2 select 13 };
                    private _saveDamage = if (_isLive) then { _liveVehicle call ALIVE_fnc_vehicleGetDamage } else { _profile select 2 select 16 };
                    private _saveAmmo = if (_isLive) then { _liveVehicle call ALIVE_fnc_vehicleGetAmmo } else { _profile select 2 select 14 };
                    if (_saveFuel isEqualType 0 && {_saveFuel < 0.995}) then {
                        [_exportProfile, "fuel", (round (_saveFuel * 100)) / 100] call ALIVE_fnc_hashSet;
                    };
                    _saveDamage = (_saveDamage select { (_x param [1, 0]) isEqualType 0 && {(_x select 1) >= 0.005} }) apply { [_x select 0, (round ((_x select 1) * 100)) / 100] };
                    if (count _saveDamage > 0) then {
                        [_exportProfile, "damage", _saveDamage] call ALIVE_fnc_hashSet;
                    };
                    if (_saveAmmo findIf { (_x select 1) < (_x select 2) } > -1) then {
                        [_exportProfile, "ammo", _saveAmmo] call ALIVE_fnc_hashSet;
                    };
                    private _livePlace = if (_isLive) then { [_liveVehicle] call _fnc_livePlace } else { [] };
                    if (_livePlace isNotEqualTo []) then {
                        { [_exportProfile, _x, +_livePlace] call ALIVE_fnc_hashSet } forEach ["position", "despawnPosition"];
                        [_exportProfile, "direction", getDir _liveVehicle] call ALIVE_fnc_hashSet;
                    };
                    // the spot an empty vehicle stands on (#1350), read live in the same way, with the position it goes back to
                    if (_isLive && {[_profile, "stoodAt", []] call ALIVE_fnc_hashGet isNotEqualTo []}) then {
                        private _saveSpot = [_profile, "keepSpot", _liveVehicle] call ALIVE_fnc_profileVehicle;
                        [_exportProfile, "stoodAt", _saveSpot] call ALIVE_fnc_hashSet;
                        if (_saveSpot isNotEqualTo []) then {
                            { [_exportProfile, _x, +(_saveSpot select 0)] call ALIVE_fnc_hashSet } forEach ["position", "despawnPosition"];
                            [_exportProfile, "direction", getDir _liveVehicle] call ALIVE_fnc_hashSet;
                        };
                    };
                    if ("stoodAt" in (_exportProfile select 1) && {[_exportProfile, "stoodAt"] call ALIVE_fnc_hashGet isEqualTo []}) then { [_exportProfile, "stoodAt"] call ALIVE_fnc_hashRem };
                    // its ACE cargo (#1186), read live in the same way; left out when it is ACE's own start cargo
                    // Not read while ACE is still adding its own items to a vehicle just spawned (profileVehicle, "spawn")
                    private _settled = _isLive && {!(_liveVehicle getVariable ["ALiVE_profileInventoryPending", false])};
                    private _saveAceCargo = if (_settled && {!isNil "ALiVE_fnc_logistics"}) then { [objNull, "aceCargoRead", _liveVehicle] call ALiVE_fnc_logistics } else { [_profile, "aceCargo", ""] call ALIVE_fnc_hashGet };
                    if (_saveAceCargo isEqualType []) then {
                        [_exportProfile, "aceCargo", _saveAceCargo] call ALIVE_fnc_hashSet;
                    } else {
                        if ("aceCargo" in (_exportProfile select 1)) then { [_exportProfile, "aceCargo"] call ALIVE_fnc_hashRem };
                    };
                    // its inventory (#1202), read live in the same way; only once players have changed it
                    private _saveInventory = [_profile, "inventory", ""] call ALIVE_fnc_hashGet;
                    // and what is in its backpacks, uniforms and vests (#1363)
                    private _saveContents = [_profile, "inventoryContents", ""] call ALIVE_fnc_hashGet;
                    if (_settled) then {
                        private _now = INVENTORY_NOW(_liveVehicle);
                        if (_saveInventory isEqualType [] || {(_liveVehicle getVariable ["ALiVE_profileInventoryPrint", hashValue _now]) != hashValue _now}) then { _saveInventory = _now select [0, 4]; _saveContents = _now select 4 };
                    };
                    if (_saveInventory isEqualType []) then {
                        [_exportProfile, "inventory", _saveInventory] call ALIVE_fnc_hashSet;
                    } else {
                        if ("inventory" in (_exportProfile select 1)) then { [_exportProfile, "inventory"] call ALIVE_fnc_hashRem };
                    };
                    if (_saveContents isEqualType [] && {_saveContents isNotEqualTo []}) then {
                        [_exportProfile, "inventoryContents", _saveContents] call ALIVE_fnc_hashSet;
                    } else {
                        if ("inventoryContents" in (_exportProfile select 1)) then { [_exportProfile, "inventoryContents"] call ALIVE_fnc_hashRem };
                    };

                };

                if([_exportProfile, "_rev"] call ALIVE_fnc_hashGet == "") then {
                    [_exportProfile, "_rev"] call ALIVE_fnc_hashRem;
                };

                if([_exportProfile, "_id"] call ALIVE_fnc_hashGet == "") then {
                    [_exportProfile, "_id"] call ALIVE_fnc_hashRem;
                };

                _spawnType = [_exportProfile, "spawnType"] call ALIVE_fnc_hashGet;
                if(count _spawnType == 0) then {
                    [_exportProfile, "spawnType"] call ALIVE_fnc_hashRem;
                };

                if(count _assignmentKeys > 0) then {
                    [_exportProfile, "vehicleAssignmentKeys", _assignmentKeys] call ALIVE_fnc_hashSet;
                };

                if(count _assignmentValues > 0) then {
                    [_exportProfile, "vehicleAssignmentValues", _assignmentValues] call ALIVE_fnc_hashSet;
                };
                
                _isSPE = [_profile, "isSPE", false] call ALIVE_fnc_hashGet;
                [_exportProfile, "isSPE", _isSPE] call ALIVE_fnc_hashSet;

                _aiBehaviour = [_profile, "aiBehaviour", "AWARE"] call ALIVE_fnc_hashGet;
                [_exportProfile, "aiBehaviour", _aiBehaviour] call ALIVE_fnc_hashSet;

                // A pinned post (roadblock and Garrison Obj. guards, a composition's garrison, static
                // AA) is saved as one, so it's pinned again after a reload instead of being handed to
                // the commander. Written only for one that is, to keep saves small.
                if (!isNil "ALIVE_profileStationary" && {[ALIVE_profileStationary, _profileID, false] call ALIVE_fnc_hashGet}) then {
                    [_exportProfile, "stationary", true] call ALIVE_fnc_hashSet;
                    // and what pinned it, for the War Room to show
                    private _pinnedBy = if (isNil "ALIVE_profileStationaryBy") then { "" } else { [ALIVE_profileStationaryBy, _profileID, ""] call ALIVE_fnc_hashGet };
                    if (_pinnedBy isEqualType "" && {_pinnedBy != ""}) then { [_exportProfile, "stationaryBy", _pinnedBy] call ALIVE_fnc_hashSet };
                };
                // which module placed a parked vehicle (mp, cmp or roadblock), kept so the label survives a reload
                private _placedBy = if (isNil "ALIVE_profilePlacedBy") then { "" } else { [ALIVE_profilePlacedBy, _profileID, ""] call ALIVE_fnc_hashGet };
                if (_placedBy isEqualType "" && {_placedBy != ""}) then { [_exportProfile, "placedBy", _placedBy] call ALIVE_fnc_hashSet };

                [_exportProfiles, _profileID, _exportProfile] call ALIVE_fnc_hashSet;

                if(ALiVE_SYS_DATA_DEBUG_ON) then {
                    ["SYS PROFILE - EXPORT READY PROFILE:"] call ALiVE_fnc_dump;
                    _exportProfile call ALIVE_fnc_inspectHash;
                };

            };

        };
        // #1202: scheduled, as a save and exit runs it, this loop ran in the few milliseconds the engine gives scheduled code
        // each frame: 47 s for about 2,000 profiles at 13 fps, against 1.3 s in one step. It now runs 150 profiles at a time,
        // each lot in one step (about 0.1 s) and a frame apart,
        // and a profile unregistered between two lots is left out. One RPT line gives the time and the number of lots
        if (canSuspend) then {
            private _t0 = diag_tickTime;
            private _lots = 0;
            // a copy of the list: a profile removed from the list itself between two lots moved the rest up by one, and
            // the first of the next lot, alive and well, was left out of the save (#1360). One destroyed since is empty
            _exportList = [] + _exportList;
            for "_i" from 0 to (count _exportList - 1) step 150 do {
                private _part = _exportList select [_i, 150];
                isNil { { if ((_x select 2) isNotEqualTo [] && {!isNil {[_profiles, _x select 2 select 4] call ALIVE_fnc_hashGet}}) then { call _fnc_exportOne } } forEach _part };
                _lots = _lots + 1;
            };
            ["ALiVE Profile System: %1 profiles gathered for the save in %2 ms, %3 step(s) of up to 150", count _exportList, round ((diag_tickTime - _t0) * 1000), _lots] call ALiVE_fnc_dump;
        } else {
            { call _fnc_exportOne } forEach _exportList;
        };

        _result = _exportProfiles;

    };

    case "exportSignature": {
        // What a profile holds, as text, for prepareExportProfileData to tell whether it changed. Left out:
        // the objective a placed group belongs to (large, and the save leaves it out too), and where the
        // profile is, which way it faces and when the simulator last moved it, which change on every
        // step of a virtual group's move and are written into the prepared copy at the save instead.
        private _keys = _args select 1;
        private _values = _args select 2;
        private _skip = (["position", "direction", "timeLastSim", "homeCluster"] apply { _keys find _x }) select { _x >= 0 };
        _skip sort true;
        private _text = "";
        private _from = 0;
        { _text = _text + str (_values select [_from, _x - _from]); _from = _x + 1 } forEach _skip;
        _text = _text + str (_values select [_from]);
        _result = [_text, !isNil "ALIVE_profileStationary" && {[ALIVE_profileStationary, _values select 4, false] call ALIVE_fnc_hashGet}, if (isNil "ALIVE_profileStationaryBy") then { "" } else { [ALIVE_profileStationaryBy, _values select 4, ""] call ALIVE_fnc_hashGet }, if (isNil "ALIVE_profilePlacedBy") then { "" } else { [ALIVE_profilePlacedBy, _values select 4, ""] call ALIVE_fnc_hashGet }];
    };

    case "prepareExportProfileData": {
        // Run scheduled just before a save: exports the profiles that aren't spawned, ten at a time,
        // each ten in one go, and keeps them with a signature of what they held, for
        // exportProfileData to reuse the ones that haven't changed by the time the save runs.
        private _cache = createHashMap;
        private _all = ([_logic, "getProfiles"] call MAINCLASS) select 2;
        private _list = _all select [0, count _all];
        for "_i" from 0 to (count _list - 1) step 10 do {
            // a profile destroyed since the list was taken (a group killed while this runs) is emptied, and is
            // left out: it gave 5 "0 elements provided" errors here and in the export (RSS7, 18 Nov)
            private _chunk = (_list select [_i, 10]) select { (_x select 2) isNotEqualTo [] && {!([_x, "active", false] call ALIVE_fnc_hashGet)} };
            if (count _chunk > 0) then {
                isNil {
                    private _signatures = _chunk apply { [_logic, "exportSignature", _x] call MAINCLASS };
                    private _part = [_logic, "exportProfileData", _chunk] call MAINCLASS;
                    {
                        private _entry = [_part, _x select 2 select 4] call ALIVE_fnc_hashGet;
                        if (!isNil "_entry") then { _cache set [_x select 2 select 4, [_signatures select _forEachIndex, _entry]] };
                    } forEach _chunk;
                };
            };
            if (canSuspend) then { sleep 0.02 };
            // a long save keeps the War Room mod waiting (ALiVE_fnc_storeFile "busyMore")
            ["busyMore"] call ALiVE_fnc_storeFile;
        };
        ALiVE_profileExportCache = _cache;
        _result = count _cache;
    };

    case "importProfileData": {
        private["_profiles","_profile","_profileType","_vehicleAssignmentKeys","_vehicleAssignmentValues","_key","_value","_assignments","_assignment","_rebuiltHash",
        "_position","_entities","_vehicles","_total","_index","_damages","_damage","_ranks","_importRanks","_side","_ranksMap","_unitClasses","_side","_profileEntity","_profileVehicle","_boat"];

        if(typeName _args == "ARRAY") then {

            if(ALiVE_SYS_DATA_DEBUG_ON) then {
                ["SYS PROFILE - IMPORT PROFILE DATA..."] call ALiVE_fnc_dump;
            };

            _ranksMap = [] call ALIVE_fnc_hashCreate;
            [_ranksMap, 0, "PRIVATE"] call ALIVE_fnc_hashSet;
            [_ranksMap, 1, "CORPORAL"] call ALIVE_fnc_hashSet;
            [_ranksMap, 2, "SERGEANT"] call ALIVE_fnc_hashSet;
            [_ranksMap, 3, "LIEUTENANT"] call ALIVE_fnc_hashSet;
            [_ranksMap, 4, "CAPTAIN"] call ALIVE_fnc_hashSet;
            [_ranksMap, 5, "MAJOR"] call ALIVE_fnc_hashSet;
            [_ranksMap, 6, "COLONEL"] call ALIVE_fnc_hashSet;

            _profiles = _args;

            _entities = [];
            _vehicles = [];
            private _importedEntities = [];
            private _importedOrders = [];
            _total = [_logic,"profileCount",0] call ALIVE_fnc_hashGet;

            // Rebuilt unscheduled, a block at a time. A restored save is hundreds of profiles, rebuilt while
            // every placement module starts, so scheduled it queued behind them all and the Profile System
            // took over a minute longer to start (#1108). A block of 40 costs one frame of under 100 ms.
            private _importStarted = diag_tickTime;
            private _importList = _profiles select 2;
            private _importBlock = missionNamespace getVariable ["ALiVE_profileImportBlock", 40];
            for "_importStart" from 0 to (count _importList - 1) step _importBlock do {
            isNil {
            {
                _profile = _x;
                _profileType = [_profile,"type"] call ALIVE_fnc_hashGet;

                if("vehicleAssignmentKeys" in (_profile select 1)) then {
                    _vehicleAssignmentKeys = [_profile,"vehicleAssignmentKeys"] call ALIVE_fnc_hashGet;
                    _vehicleAssignmentValues = [_profile,"vehicleAssignmentValues"] call ALIVE_fnc_hashGet;

                    _rebuiltHash = [] call ALIVE_fnc_hashCreate;

                    {
                        _key = _x;
                        _value = _vehicleAssignmentValues select _forEachIndex;
                        _assignments = _value select 2;

                        if(count _assignments < 6) then {
                            _assignments pushBack [];
                            _value set [2,_assignments];
                        };

                        [_rebuiltHash, _key, _value] call ALIVE_fnc_hashSet;
                    } forEach _vehicleAssignmentKeys;

                };

                //_profile call ALIVE_fnc_inspectHash;

                _total = _total + 1;

                if(_profileType == 1) then {

                    _profileEntity = [nil, "create"] call ALIVE_fnc_profileEntity;
                    [_profileEntity, "init"] call ALIVE_fnc_profileEntity;
                    [_profileEntity, "profileID", [_profile,"profileID"] call ALIVE_fnc_hashGet] call ALIVE_fnc_profileEntity;
                    [_profileEntity, "unitClasses", [_profile,"unitClasses"] call ALIVE_fnc_hashGet] call ALIVE_fnc_profileEntity;
                    [_profileEntity, "position", [_profile,"position"] call ALIVE_fnc_hashGet] call ALIVE_fnc_profileEntity;
                    [_profileEntity, "faction", [_profile,"faction"] call ALIVE_fnc_hashGet] call ALIVE_fnc_profileEntity;
                    [_profileEntity, "onEachSpawn", [_profile,"onEachSpawn", ""] call ALIVE_fnc_hashGet] call ALIVE_fnc_profileEntity;
                    // Cloud returns strings when a Boolean's dictionary entry is missing.
                    // Normalize the once flag and execution marker before spawn reads them.
                    {
                        _x params ["_key", "_default"];
                        private _flag = [_profile, _key, _default] call ALIVE_fnc_hashGet;
                        if (_flag isEqualType "") then { _flag = (toLower _flag) == "true" };
                        [_profileEntity, _key, if (_flag isEqualType true) then {_flag} else {_default}] call ALIVE_fnc_hashSet;
                    } forEach [["onEachSpawnOnce", true], ["spawnCodeRun", false]];

                    // Only the ones the save holds. A local save leaves out the empty _rev and _id, and setting a key
                    // to nothing removes it, so the profile lost both slots and every value after them sat 2 places
                    // early, where the code reads them by position (#1063).
                    {
                        if (_x in (_profile select 1)) then {
                            [_profileEntity, _x, [_profile, _x] call ALIVE_fnc_hashGet] call ALIVE_fnc_hashSet;
                        };
                    } forEach ["_rev", "_id", "hasSimulated", "despawnPosition", "isSPE", "aiBehaviour", "waypoints", "waypointsCompleted", "pathfindingProcedure", "groupID"];

                    // A group the War Room moved, stopped or locked stays held from its commander after a load.
                    // "busy" is not saved, as most holds are rebuilt by the code that made them, so the War Room's
                    // own flags put it back. A Cloud save can return them as strings.
                    {
                        if (_x in (_profile select 1)) then {
                            private _flag = [_profile, _x, false] call ALIVE_fnc_hashGet;
                            if (_flag isEqualType "") then { _flag = (toLower _flag) == "true" };
                            if !(_flag isEqualType true) then { _flag = false };
                            [_profileEntity, _x, _flag] call ALIVE_fnc_hashSet;
                            if (_flag) then { [_profileEntity, "busy", true] call ALIVE_fnc_hashSet; [_profileEntity, "busyReason", "war room"] call ALIVE_fnc_hashSet };
                        };
                    } forEach ["warRoomOrdered", "warRoomLocked"];

                    // and its War Room order list, its step and stance (ALIVE_fnc_SCOMGroupOrderRun), which
                    // start again once loaded. A Cloud save can return numbers as strings.
                    if ([_profileEntity, "warRoomOrdered", false] call ALIVE_fnc_hashGet) then {
                        private _num = { if (_this isEqualType "") then { parseNumber _this } else { _this } };
                        private _queue = [_profile, "warRoomQueue", []] call ALIVE_fnc_hashGet;
                        _queue = if (_queue isEqualType []) then {
                            (_queue select { _x isEqualType [] && {count _x >= 3} && {(_x select 0) in ["move", "attack", "static", "patrol"]} }) apply {
                                _x params ["_op", "_qx", "_qy", ["_extra", ""]];
                                [_op, _qx call _num, _qy call _num, if (_op == "patrol") then { _extra call _num } else { _extra }]
                            }
                        } else { [] };
                        private _stance = [_profile, "warRoomStance", ["", "", ""]] call ALIVE_fnc_hashGet;
                        if !(_stance isEqualType [] && {count _stance == 3}) then { _stance = ["", "", ""] };
                        private _loop = [_profile, "warRoomLoop", false] call ALIVE_fnc_hashGet;
                        if (_loop isEqualType "") then { _loop = (toLower _loop) == "true" };
                        [_profileEntity, "warRoomQueue", _queue select [0, 8]] call ALIVE_fnc_hashSet;
                        [_profileEntity, "warRoomQueueIdx", ([_profile, "warRoomQueueIdx", 0] call ALIVE_fnc_hashGet) call _num] call ALIVE_fnc_hashSet;
                        [_profileEntity, "warRoomLoop", _loop isEqualTo true] call ALIVE_fnc_hashSet;
                        [_profileEntity, "warRoomStance", _stance] call ALIVE_fnc_hashSet;
                        if (_queue isNotEqualTo [] && {!isNil "ALIVE_fnc_SCOMGroupOrderRun"}) then {
                            ["register", [_profileEntity, "profileID"] call ALIVE_fnc_hashGet] call ALIVE_fnc_SCOMGroupOrderRun;
                        };
                    };

                    // The route, saved since #756. A Cloud save comes back through JSON, where each value takes
                    // the type the data dictionary holds for its key name, so a number can come back as a string.
                    // Put back what the waypoint code reads; a Local save already has the right types. The type
                    // was saved as "waypointType" and goes back under "type".
                    private _pendingOrders = [];
                    if ("pendingWaypointOrders" in (_profile select 1)) then {
                        _pendingOrders = [_profile, "pendingWaypointOrders", []] call ALIVE_fnc_hashGet;
                    } else {
                        // Older saves copied the runtime queue: [ready, method, path, waypoint].
                        // Only the method and destination remain meaningful after a restart.
                        private _legacyPending = [_profile, "pendingWaypointPaths", []] call ALIVE_fnc_hashGet;
                        if (_legacyPending isEqualType []) then {
                            _pendingOrders = (_legacyPending select { _x isEqualType [] && { count _x >= 4 } }) apply { [_x select 1, _x select 3] };
                        };
                    };
                    private _importPendingOrders = [];
                    if (_pendingOrders isEqualType []) then {
                        {
                            if (_x isEqualType [] && {count _x == 2}
                                && {(_x select 0) in ["addWaypoint", "insertWaypoint"]}
                                && {[_x select 1] call ALIVE_fnc_isHash}) then {
                                private _orderWaypoint = [_x select 1] call ALIVE_fnc_hashCopy;
                                private _statements = [_orderWaypoint, "statements", ""] call ALIVE_fnc_hashGet;
                                private _spawnedOnly = _statements isEqualType [] && {count _statements > 1}
                                    && {(_statements select 1) isEqualTo "_disableSimulation = true;"};
                                if (!_spawnedOnly) then {
                                    {[_orderWaypoint, _x, ""] call ALIVE_fnc_hashSet} forEach ["statements", "description", "attachVehicle"];
                                    _importPendingOrders pushBack [_x select 0, _orderWaypoint];
                                };
                            };
                        } forEach _pendingOrders;
                    };
                    _importedOrders pushBack [_profileEntity, _importPendingOrders];
                    private _importRoute = ([_profileEntity, "waypoints", []] call ALIVE_fnc_hashGet) + ([_profileEntity, "waypointsCompleted", []] call ALIVE_fnc_hashGet);
                    private _waypointsToRestore = _importRoute + (_importPendingOrders apply {_x select 1});
                    {
                        private _importWaypoint = _x;
                        if ("waypointType" in (_importWaypoint select 1)) then {
                            [_importWaypoint, "type", [_importWaypoint, "waypointType"] call ALIVE_fnc_hashGet] call ALIVE_fnc_hashSet;
                            [_importWaypoint, "waypointType"] call ALIVE_fnc_hashRem;
                        };
                        {
                            private _value = [_importWaypoint, _x] call ALIVE_fnc_hashGet;
                            if (!isNil "_value" && {_value isEqualType ""}) then { [_importWaypoint, _x, parseNumber _value] call ALIVE_fnc_hashSet };
                        } forEach ["radius", "completionRadius"];
                        {
                            private _value = [_importWaypoint, _x, []] call ALIVE_fnc_hashGet;
                            if (_value isEqualType [] && {(_value findIf {_x isEqualType ""}) >= 0}) then {
                                [_importWaypoint, _x, _value apply { if (_x isEqualType "") then { parseNumber _x } else { _x } }] call ALIVE_fnc_hashSet;
                            };
                        } forEach ["position", "timeout"];
                        {
                            _x params ["_wpKey", "_wpDefault"];
                            private _value = [_importWaypoint, _wpKey] call ALIVE_fnc_hashGet;
                            if (isNil "_value" || {!(_value isEqualType "")}) then { [_importWaypoint, _wpKey, _wpDefault] call ALIVE_fnc_hashSet };
                        } forEach [["type", "MOVE"], ["speed", "UNCHANGED"], ["formation", "NO CHANGE"], ["combatMode", "NO CHANGE"],
                            ["behaviour", "UNCHANGED"], ["description", ""], ["attachVehicle", ""], ["statements", ""], ["name", ""]];
                        // left out of the save at their defaults
                        {
                            _x params ["_wpKey", "_wpDefault"];
                            if (isNil {[_importWaypoint, _wpKey] call ALIVE_fnc_hashGet}) then { [_importWaypoint, _wpKey, _wpDefault] call ALIVE_fnc_hashSet };
                        } forEach [["radius", 0], ["completionRadius", -1], ["timeout", []]];
                    } forEach _waypointsToRestore;

                    // isCycling is never cleared once set, so it is not saved; a route that loops holds a CYCLE.
                    [_profileEntity, "isCycling", (_importRoute findIf {([_x, "type", ""] call ALIVE_fnc_hashGet) == "CYCLE"}) >= 0] call ALIVE_fnc_hashSet;

                    // A pinned post comes back pinned, and held back from the commander as it was.
                    // Only the pin brings busy back: other busy flags belong to jobs a reload ends.
                    private _importStationary = [_profile, "stationary", false] call ALIVE_fnc_hashGet;
                    if (_importStationary isEqualType "") then { _importStationary = (toLower _importStationary) == "true" };
                    if (_importStationary isEqualTo true) then {
                        if (isNil "ALIVE_profileStationary") then { ALIVE_profileStationary = [] call ALIVE_fnc_hashCreate; };
                        [ALIVE_profileStationary, [_profileEntity, "profileID"] call ALIVE_fnc_hashGet, true] call ALIVE_fnc_hashSet;
                        private _importPinnedBy = [_profile, "stationaryBy", ""] call ALIVE_fnc_hashGet;
                        if (_importPinnedBy isEqualType "" && {_importPinnedBy != ""}) then {
                            if (isNil "ALIVE_profileStationaryBy") then { ALIVE_profileStationaryBy = [] call ALIVE_fnc_hashCreate; };
                            [ALIVE_profileStationaryBy, [_profileEntity, "profileID"] call ALIVE_fnc_hashGet, _importPinnedBy] call ALIVE_fnc_hashSet;
                        };
                        [_profileEntity, "busy", true] call ALIVE_fnc_hashSet;
                        // like busy, the reason isn't saved: a post brought back pinned is held as a post
                        [_profileEntity, "busyReason", "post"] call ALIVE_fnc_hashSet;
                    };

                    [_profileEntity, "objectType", [_profile,"objectType"] call ALIVE_fnc_hashGet] call ALIVE_fnc_profileEntity;

                    /*
                    [_profileEntity, "objectType", [_profile,"objectType"] call ALIVE_fnc_hashGet] call ALIVE_fnc_profileEntity;
                    [_profileEntity, "unitCount", [_profile,"unitCount"] call ALIVE_fnc_hashGet] call ALIVE_fnc_hashSet;
                    [_profileEntity, "positions", [_profile,"positions"] call ALIVE_fnc_hashGet] call ALIVE_fnc_profileEntity;
                    [_profileEntity, "damages", [_profile,"damages"] call ALIVE_fnc_hashGet] call ALIVE_fnc_profileEntity;
                    */

                    if("vehicleAssignmentKeys" in (_profile select 1)) then {
                        [_profileEntity, "vehicleAssignments", _rebuiltHash] call ALIVE_fnc_hashSet;
                    };

                    if("vehiclesInCommandOf" in (_profile select 1)) then {
                        [_profileEntity, "vehiclesInCommandOf", [_profile,"vehiclesInCommandOf"] call ALIVE_fnc_hashGet] call ALIVE_fnc_hashSet;
                    };

                    if("vehiclesInCargoOf" in (_profile select 1)) then {
                        [_profileEntity, "vehiclesInCargoOf", [_profile,"vehiclesInCargoOf"] call ALIVE_fnc_hashGet] call ALIVE_fnc_hashSet;
                    };

                    if("spawnType" in (_profile select 1)) then {
                        [_profileEntity, "spawnType", [_profile,"spawnType"] call ALIVE_fnc_hashGet] call ALIVE_fnc_hashSet;
                    };

                    _ranks = [_profile,"ranks"] call ALIVE_fnc_hashGet;
                    _importRanks = [];

                    {
                        _importRanks pushback ([_ranksMap, _x] call ALIVE_fnc_hashGet);
                    } forEach _ranks;
                    // privates at the end were left out of the save: one rank a man again
                    private _menCount = count (([_profile, "unitClasses", []] call ALIVE_fnc_hashGet) select { !isNil "_x" });
                    while {count _importRanks < _menCount} do { _importRanks pushBack "PRIVATE" };

                    [_profileEntity, "ranks", _importRanks] call ALIVE_fnc_hashSet;

                    _side = [_profile,"side"] call ALIVE_fnc_hashGet;
                    if(typeName _side == "SCALAR") then {
                        _side = [_side] call ALIVE_fnc_sideNumberToText;
                    };
                    [_profileEntity, "side", _side] call ALIVE_fnc_profileEntity;

                    _unitClasses = [_profile,"unitClasses"] call ALIVE_fnc_hashGet;
                    private _savedDamages = [_profile, "damages", []] call ALIVE_fnc_hashGet;
                    if !(_savedDamages isEqualType []) then { _savedDamages = [] };
                    _damages = [];
                    {
                        if !(isnil "_x") then {
                            // Old saves omitted damage. Missing entries remain healthy; Cloud
                            // values can be strings when their dictionary entry is unavailable.
                            _damage = _savedDamages param [_forEachIndex, 0];
                            if (_damage isEqualType "") then { _damage = parseNumber _damage };
                            if !(_damage isEqualType 0) then { _damage = 0 };
                            _damages pushback _damage;
                        };
                    } forEach _unitClasses;

                    [_profileEntity, "damages", _damages] call ALIVE_fnc_profileEntity;

                    if("activeCommands" in (_profile select 1)) then {
                        [_profileEntity, "activeCommands", [_profile,"activeCommands"] call ALIVE_fnc_hashGet] call ALIVE_fnc_hashSet;
                        // A sea patrol is held from its commander from the moment it is placed, and has no pin to bring that
                        // back. Without it the commander took the boats after a load and their patrol orders went (#1337).
                        private _orders = [_profileEntity, "activeCommands", []] call ALIVE_fnc_hashGet;
                        if (_orders isEqualType [] && {(_orders findIf { _x isEqualType [] && {(_x param [0, ""]) isEqualType ""} && {(toLower (_x param [0, ""])) == "alive_fnc_seapatrol"} }) >= 0}) then {
                            [_profileEntity, "busy", true] call ALIVE_fnc_hashSet;
                        };
                    };

                    if("boat" in (_profile select 1)) then {
                        [_profileEntity, "boat", [_profile,"boat"] call ALIVE_fnc_hashGet] call ALIVE_fnc_hashSet;
                    };

                    // artillery despawn-hold marker - restored so the AI
                    // artillery module can heal holds frozen by a save made
                    // while a fire mission was in flight
                    if("ALiVE_artyHold" in (_profile select 1)) then {
                        [_profileEntity, "ALiVE_artyHold", [_profile,"ALiVE_artyHold"] call ALIVE_fnc_hashGet] call ALIVE_fnc_hashSet;
                    };

                    // the seats its men had in vehicles that aren't the group's own, taken again when it spawns there
                    if ("rideSeats" in (_profile select 1)) then {
                        private _rideSeats = [_profile, "rideSeats"] call ALIVE_fnc_hashGet;
                        if (_rideSeats isEqualType [] && {_rideSeats isNotEqualTo []}) then {
                            // numbers can come back from a database as text
                            private _fnc_number = { if (_this isEqualType "") then { parseNumber _this } else { _this } };
                            _rideSeats = _rideSeats apply {
                                _x params ["_type", "_at", "_men"];
                                [_type, _at apply { _x call _fnc_number }, _men apply {
                                    _x params ["_index", "_role", "_cargo", "_turret"];
                                    [_index call _fnc_number, _role, _cargo call _fnc_number, _turret apply { _x call _fnc_number }]
                                }]
                            };
                            [_profileEntity, "rideSeats", _rideSeats] call ALIVE_fnc_hashSet;
                        };
                    };

                    // the post a Garrison Obj. group holds, so it garrisons from the module after a
                    // reload as well, rather than from wherever its leader stood when it was saved
                    if("garrisonAnchor" in (_profile select 1)) then {
                        [_profileEntity, "garrisonAnchor", [_profile,"garrisonAnchor"] call ALIVE_fnc_hashGet] call ALIVE_fnc_hashSet;
                    };

                    if(ALiVE_SYS_DATA_DEBUG_ON) then {
                        ["SYS PROFILE - RECREATED PROFILE ENTITY:"] call ALiVE_fnc_dump;
                        _profileEntity call ALIVE_fnc_inspectHash;
                    };

                    [ALIVE_profileHandler, "registerProfile", _profileEntity] call ALIVE_fnc_profileHandler;
                    _importedEntities pushBack _profileEntity;

                    //Collect the index-number of the entity id: the number after its last "_". Sorting the parts
                    //and taking the lowest, as before, read "FOO_1st-entity_50" as 1, not 50
                    _index = [[_profileEntity,"profileID","entity_0"] call ALIVE_fnc_hashGet, "_"] call CBA_fnc_split;
                    if (count _index > 0) then {
                        _index = parseNumber (_index select (count _index - 1)); // will fallback to 0 if a wrong input is given

                        _entities pushback _index;
                    };
                } else {

                    _profileVehicle = [nil, "create"] call ALIVE_fnc_profileVehicle;
                    [_profileVehicle, "init"] call ALIVE_fnc_profileVehicle;
                    [_profileVehicle, "profileID", [_profile,"profileID"] call ALIVE_fnc_hashGet] call ALIVE_fnc_profileVehicle;
                    [_profileVehicle, "objectType", [_profile,"objectType"] call ALIVE_fnc_hashGet] call ALIVE_fnc_profileVehicle;
                    [_profileVehicle, "vehicleClass", [_profile,"vehicleClass"] call ALIVE_fnc_hashGet] call ALIVE_fnc_profileVehicle;
                    [_profileVehicle, "position", [_profile,"position"] call ALIVE_fnc_hashGet] call ALIVE_fnc_profileVehicle;
                    [_profileVehicle, "direction", [_profile,"direction"] call ALIVE_fnc_hashGet] call ALIVE_fnc_profileVehicle;
                    [_profileVehicle, "faction", [_profile,"faction"] call ALIVE_fnc_hashGet] call ALIVE_fnc_profileVehicle;
                    [_profileVehicle, "engineOn", [_profile,"engineOn"] call ALIVE_fnc_hashGet] call ALIVE_fnc_profileVehicle;

                    // only the ones the save holds (see the entity branch above)
                    {
                        if (_x in (_profile select 1)) then {
                            [_profileVehicle, _x, [_profile, _x] call ALIVE_fnc_hashGet] call ALIVE_fnc_hashSet;
                        };
                    } forEach ["_rev", "_id", "hasSimulated", "despawnPosition", "isSPE", "aiBehaviour"];

                    // A pinned vehicle comes back pinned, and an empty reserve vehicle keeps its lock:
                    // the lock was saved but never read back, so it came back unlocked.
                    private _importStationary = [_profile, "stationary", false] call ALIVE_fnc_hashGet;
                    if (_importStationary isEqualType "") then { _importStationary = (toLower _importStationary) == "true" };
                    if (_importStationary isEqualTo true) then {
                        if (isNil "ALIVE_profileStationary") then { ALIVE_profileStationary = [] call ALIVE_fnc_hashCreate; };
                        [ALIVE_profileStationary, [_profileVehicle, "profileID"] call ALIVE_fnc_hashGet, true] call ALIVE_fnc_hashSet;
                        private _importPinnedBy = [_profile, "stationaryBy", ""] call ALIVE_fnc_hashGet;
                        if (_importPinnedBy isEqualType "" && {_importPinnedBy != ""}) then {
                            if (isNil "ALIVE_profileStationaryBy") then { ALIVE_profileStationaryBy = [] call ALIVE_fnc_hashCreate; };
                            [ALIVE_profileStationaryBy, [_profileVehicle, "profileID"] call ALIVE_fnc_hashGet, _importPinnedBy] call ALIVE_fnc_hashSet;
                        };
                        [_profileVehicle, "busy", true] call ALIVE_fnc_hashSet;
                    };
                    private _importPlacedBy = [_profile, "placedBy", ""] call ALIVE_fnc_hashGet;
                    if (_importPlacedBy isEqualType "" && {_importPlacedBy != ""}) then {
                        if (isNil "ALIVE_profilePlacedBy") then { ALIVE_profilePlacedBy = [] call ALIVE_fnc_hashCreate; };
                        [ALIVE_profilePlacedBy, [_profileVehicle, "profileID"] call ALIVE_fnc_hashGet, _importPlacedBy] call ALIVE_fnc_hashSet;
                    };
                    private _importLocked = [_profile, "ALiVE_reserveLocked", false] call ALIVE_fnc_hashGet;
                    if (_importLocked isEqualType "") then { _importLocked = (toLower _importLocked) == "true" };
                    if (_importLocked isEqualTo true) then {
                        [_profileVehicle, "ALiVE_reserveLocked", true] call ALIVE_fnc_hashSet;
                    };
                    // A static weapon placed in the editor or built at a FOB comes back made where it was put:
                    // the mark was saved but never read back, so after a reload the gun was moved again.
                    private _importExact = [_profile, "exactPosition", false] call ALIVE_fnc_hashGet;
                    if (_importExact isEqualType "") then { _importExact = (toLower _importExact) == "true" };
                    if (_importExact isEqualTo true) then {
                        [_profileVehicle, "exactPosition", true] call ALIVE_fnc_hashSet;
                    };

                    // Fuel, damage and ammo as saved, applied when the vehicle next spawns. The export
                    // leaves out whatever matches a fresh vehicle, and so does a save written before
                    // these were kept, so a missing one leaves the profile's fresh default.
                    if ("fuel" in (_profile select 1)) then {
                        private _importFuel = [_profile, "fuel"] call ALIVE_fnc_hashGet;
                        if (_importFuel isEqualType "") then { _importFuel = parseNumber _importFuel };
                        [_profileVehicle, "fuel", _importFuel] call ALIVE_fnc_profileVehicle;
                    };
                    {
                        if (_x in (_profile select 1)) then {
                            private _importValue = [_profile, _x] call ALIVE_fnc_hashGet;
                            if (_importValue isEqualType []) then {
                                [_profileVehicle, _x, _importValue] call ALIVE_fnc_profileVehicle;
                            };
                        };
                    } forEach ["damage", "ammo", "cargo", "slingload", "slung"];
                    // the spot it stood on (#1350), where it comes back
                    if ("stoodAt" in (_profile select 1)) then {
                        private _importSpot = [_profile, "stoodAt"] call ALIVE_fnc_hashGet;
                        if (_importSpot isEqualType [] && {count _importSpot == 4}) then { [_profileVehicle, "stoodAt", _importSpot] call ALIVE_fnc_hashSet };
                    };
                    // its inventory (#1202), put back into it when it spawns
                    if ("inventory" in (_profile select 1)) then {
                        private _importInventory = [_profile, "inventory"] call ALIVE_fnc_hashGet;
                        if (_importInventory isEqualType [] && {count _importInventory == 4}) then { [_profileVehicle, "inventory", _importInventory] call ALIVE_fnc_hashSet };
                    };
                    // and what is in its backpacks, uniforms and vests (#1363)
                    if ("inventoryContents" in (_profile select 1)) then {
                        private _importContents = [_profile, "inventoryContents"] call ALIVE_fnc_hashGet;
                        if (_importContents isEqualType []) then { [_profileVehicle, "inventoryContents", _importContents] call ALIVE_fnc_hashSet };
                    };
                    // its ACE cargo (#1186), put back into it when it spawns
                    if ("aceCargo" in (_profile select 1)) then {
                        private _importAceCargo = [_profile, "aceCargo"] call ALIVE_fnc_hashGet;
                        if (_importAceCargo isEqualType []) then { [_profileVehicle, "aceCargo", _importAceCargo] call ALIVE_fnc_hashSet };
                    };

                    if("vehicleAssignmentKeys" in (_profile select 1)) then {
                        [_profileVehicle, "vehicleAssignments", _rebuiltHash] call ALIVE_fnc_hashSet;
                    };

                    if("entitiesInCommandOf" in (_profile select 1)) then {
                        [_profileVehicle, "entitiesInCommandOf", [_profile,"entitiesInCommandOf"] call ALIVE_fnc_hashGet] call ALIVE_fnc_hashSet;
                    };

                    if("entitiesInCargoOf" in (_profile select 1)) then {
                        [_profileVehicle, "entitiesInCargoOf", [_profile,"entitiesInCargoOf"] call ALIVE_fnc_hashGet] call ALIVE_fnc_hashSet;
                    };

                    if("spawnType" in (_profile select 1)) then {
                        [_profileVehicle, "spawnType", [_profile,"spawnType"] call ALIVE_fnc_hashGet] call ALIVE_fnc_profileVehicle;
                    };

                    // the Garbage Collector's crew-lost mark (ALiVE_fnc_GCAbandoned)
                    if("ALiVE_crewLost" in (_profile select 1)) then {
                        [_profileVehicle, "ALiVE_crewLost", ([_profile,"ALiVE_crewLost"] call ALIVE_fnc_hashGet) in [true, "true"]] call ALIVE_fnc_hashSet;
                    };

                    // artillery despawn-hold marker (see the entity branch)
                    if("ALiVE_artyHold" in (_profile select 1)) then {
                        [_profileVehicle, "ALiVE_artyHold", [_profile,"ALiVE_artyHold"] call ALIVE_fnc_hashGet] call ALIVE_fnc_hashSet;
                    };

                    // What is actually fitted to an aircraft's pylons, as opposed to whatever its
                    // class carries by default. It was already being saved, but this rebuild names
                    // every key it wants and this one was not on the list, so it was lost on every
                    // load. An aircraft armed in the editor then came back reading as its bare
                    // class, which decides what the air commander believes it can be sent to do:
                    // a rocket-armed variant of an otherwise unarmed airframe read as unarmed.
                    // Guarded like its neighbours because a save written before this has no such
                    // key, and a two-argument hashGet answers a missing key with nothing, which
                    // would delete the variable rather than leave it empty.
                    if("pylonLoadout" in (_profile select 1)) then {
                        [_profileVehicle, "pylonLoadout", [_profile,"pylonLoadout"] call ALIVE_fnc_hashGet] call ALIVE_fnc_hashSet;
                    };

                    _side = [_profile,"side"] call ALIVE_fnc_hashGet;
                    if(typeName _side == "SCALAR") then {
                        _side = [_side] call ALIVE_fnc_sideNumberToText;
                    };
                    [_profileVehicle, "side", _side] call ALIVE_fnc_profileVehicle;

                    if(ALiVE_SYS_DATA_DEBUG_ON) then {
                        ["SYS PROFILE - RECREATED PROFILE VEHICLE:"] call ALiVE_fnc_dump;
                        _profileVehicle call ALIVE_fnc_inspectHash;
                    };


                    [ALIVE_profileHandler, "registerProfile", _profileVehicle] call ALIVE_fnc_profileHandler;

                    //Collect the index-number of the vehicle id: the number after its last "_". Sorting the parts
                    //and taking the lowest, as before, read "FOO_1st-vehicle_50" as 1, not 50
                    _index = [[_profileVehicle,"profileID","vehicle_0"] call ALIVE_fnc_hashGet, "_"] call CBA_fnc_split;
                    if (count _index > 0) then {
                        _index = parseNumber (_index select (count _index - 1)); // will fallback to 0 if a wrong input is given

                        _vehicles pushback _index;
                    };
                };

            } forEach (_importList select [_importStart, _importBlock]);
            };
            };

            // A partial load can omit a crew, vehicle or sling partner. Remove stale
            // links before speed calculation and pending movement requests use them.
            private _loadedByID = [_logic, "profilesById"] call ALIVE_fnc_hashGet;
            {
                private _loadedProfile = _x;
                private _profileAssignments = [_loadedProfile, "vehicleAssignments"] call ALIVE_fnc_hashGet;
                {
                    if (isNil {_loadedByID get _x}) then {
                        [_profileAssignments, _x] call ALIVE_fnc_hashRem;
                    };
                } forEach +(_profileAssignments select 1);
                private _isEntity = (_loadedProfile select 2 select 5) == "entity";
                private _referenceKeys = if (_isEntity) then {
                    ["vehiclesInCommandOf", "vehiclesInCargoOf"]
                } else {
                    ["entitiesInCommandOf", "entitiesInCargoOf"]
                };
                {
                    private _references = [_loadedProfile, _x, []] call ALIVE_fnc_hashGet;
                    [_loadedProfile, _x, _references select {!isNil {_loadedByID get _x}}] call ALIVE_fnc_hashSet;
                } forEach _referenceKeys;
                if (!_isEntity) then {
                    {
                        private _link = [_loadedProfile, _x, []] call ALIVE_fnc_hashGet;
                        private _target = _link param [0, ""];
                        if (_target isEqualType [] && {count _target > 0}
                            && {isNil {_loadedByID get (_target select 0)}}) then {
                            [_loadedProfile, _x, []] call ALIVE_fnc_hashSet;
                        };
                    } forEach ["slingload", "slung"];
                };
            } forEach (([_logic, "getProfiles"] call MAINCLASS) select 2);

            // A squad saved as the crew of an enemy's fixed gun it had taken over never moved again (KH, 18 Dec): it's taken
            // off the gun here. Pinned groups and gun crews held for artillery stay on theirs.
            {
                private _entity = _x;
                private _entityID = _entity select 2 select 4;
                if (!([_entity, "ALiVE_artyHold", false] call ALIVE_fnc_hashGet isEqualTo true)
                    && {isNil "ALIVE_profileStationary" || {!([ALIVE_profileStationary, _entityID, false] call ALIVE_fnc_hashGet)}}) then {
                    {
                        private _gun = _loadedByID get _x;
                        if (!isNil "_gun" && {_gun isEqualType []} && {(_gun select 2 select 5) == "vehicle"}
                            && {(_gun select 2 select 11) isKindOf "StaticWeapon"} && {(_gun select 2 select 3) != (_entity select 2 select 3)}) then {
                            [_entity, _gun] call ALIVE_fnc_removeProfileVehicleAssignment;
                            // that does nothing when only the squad's own record names the gun, so its side is cleared here too
                            [_entity select 2 select 7, _x, nil] call ALIVE_fnc_hashSet;
                            private _gunID = _x;
                            {
                                private _ids = [_entity, _x, []] call ALIVE_fnc_hashGet;
                                [_entity, _x, _ids - [_gunID]] call ALIVE_fnc_hashSet;
                            } forEach ["vehiclesInCommandOf", "vehiclesInCargoOf"];
                            ["ALiVE Profile System - %1 taken off %2 (%3), a gun of the other side it was saved in", _entityID, _x, _gun select 2 select 11] call ALiVE_fnc_dump;
                        };
                    } forEach +(([_entity, "vehicleAssignments", ["",[],[],nil]] call ALIVE_fnc_hashGet) select 1);
                };
            } forEach _importedEntities;

            // update entity profile speeds once all vehicle profiles are created
            {
                private _assignments = [_x,"vehicleAssignments"] call ALIVE_fnc_hashGet;
                private _speed = [_assignments, _x] call ALIVE_fnc_profileVehicleAssignmentsGetSpeedPerSecond;
                [_x,"speedPerSecond", _speed] call ALIVE_fnc_hashSet;
            } forEach _importedEntities;

            // Referenced vehicles must exist before choosing the pathfinding procedure.
            // Queue each batch unscheduled so callbacks cannot drain it between orders.
            {
                [{
                    params ["_entity", "_orders"];
                    if (!isNil "ALIVE_Pathfinder") then {
                        [ALIVE_Pathfinder, "cancelProfilePaths", [_entity, "profileID"] call ALIVE_fnc_hashGet] call ALIVE_fnc_pathfinder;
                    };
                    {
                        [_entity, _x select 0, _x select 1] call ALIVE_fnc_profileEntity;
                    } forEach _orders;
                }, _x] call CBA_fnc_directCall;
            } forEach _importedOrders;

            //Sort collected index-numbers to get the highest one
            _vehicles sort false;
            _entities sort false;

            //Validating: the next number to hand out is one past the highest loaded
            _entities = if (count _entities > 0 && {typeName (_entities select 0) == "SCALAR"}) then {(_entities select 0) + 1} else {0};
            _vehicles = if (count _vehicles > 0 && {typeName (_vehicles select 0) == "SCALAR"}) then {(_vehicles select 0) + 1} else {0};

            //Set the profile counters past the highest index-number, so objects created later on get unique IDs.
            //A counter holds the NEXT number it hands out: set to the highest loaded, it gave that number out
            //again and the new profile took the loaded one's place. Never lowered, so no number is handed out
            //twice in one session.
            [_logic,"profileVehicleCount", _vehicles max ([_logic,"profileVehicleCount",0] call ALIVE_fnc_hashGet)] call ALIVE_fnc_hashSet;
            [_logic,"profileEntityCount", _entities max ([_logic,"profileEntityCount",0] call ALIVE_fnc_hashGet)] call ALIVE_fnc_hashSet;
            [_logic,"profileCount", _total] call ALIVE_fnc_hashSet;
            // Says where a restore's time goes: reading the save, or rebuilding the profiles from it (#1108).
            ["ALiVE Profile System - rebuilt %1 saved profiles in %2 s (reading the save took %3 s)", count _importList, (round ((diag_tickTime - _importStarted) * 10)) / 10,
                (round ((missionNamespace getVariable ["ALiVE_profileRestoreReadTime", 0]) * 10)) / 10] call ALiVE_fnc_dump;
            ALiVE_profileRestoreReadTime = nil;
            [_logic, "census", ["after the load"]] call MAINCLASS;
        };
    };

    case "census": {
        // A count of the registered profiles at a point in the session (after the load, before the no-player pause,
        // at each save), and which ones have gone since the last count, with their kind and faction, at most 20 a
        // time. For a server whose saved profile count fell at every restart with nobody on (KH, 8 Dec). Reads only.
        private _label = _args param [0, ""];
        private _written = _args param [1, -1];
        private _writtenIDs = _args param [2, []];
        private _profiles = [_logic, "getProfiles"] call MAINCLASS;
        if (isNil "_profiles") exitWith {};
        private _now = createHashMap;
        {
            private _p = (_profiles select 2) select _forEachIndex;
            _now set [_x, [[_p, "type", "?"] call ALIVE_fnc_hashGet, [_p, "faction", "?"] call ALIVE_fnc_hashGet, [_p, "vehicleClass", ""] call ALIVE_fnc_hashGet]];
        } forEach (_profiles select 1);
        private _last = missionNamespace getVariable ["ALiVE_profileCensus", createHashMap];
        private _gone = (keys _last) select { !(_x in _now) };
        ["ALiVE Profile System - census %1: %2 profiles registered%3; %4 gone since the last count (%5)", _label, count _now,
            ["", format [", %1 written", _written]] select (_written >= 0), count _gone, missionNamespace getVariable ["ALiVE_profileCensusLabel", "none before"]] call ALiVE_fnc_dump;
        {
            if (_forEachIndex >= 20) exitWith { ["ALiVE Profile System - census: %1 more gone, not listed", count _gone - 20] call ALiVE_fnc_dump };
            (_last get _x) params ["_type", "_faction", "_class"];
            ["ALiVE Profile System - census: gone %1 (%2, %3%4)", _x, _type, _faction, ["", ", " + _class] select (_class != "")] call ALiVE_fnc_dump;
        } forEach _gone;
        // registered but left out of the save: lost at the next restart unless that is meant (a player's own group)
        if (_writtenIDs isNotEqualTo []) then {
            private _left = (keys _now) select { !(_x in _writtenIDs) };
            {
                if (_forEachIndex >= 20) exitWith { ["ALiVE Profile System - census: %1 more not written, not listed", count _left - 20] call ALiVE_fnc_dump };
                (_now get _x) params ["_type", "_faction", "_class"];
                ["ALiVE Profile System - census: not written %1 (%2, %3%4)", _x, _type, _faction, ["", ", " + _class] select (_class != "")] call ALiVE_fnc_dump;
            } forEach _left;
        };
        ALiVE_profileCensus = _now;
        ALiVE_profileCensusLabel = _label;
        _result = count _now;
    };

    default {
        _result = [_logic, _operation, _args] call SUPERCLASS;
    };

};

PROFILE_SCOPE_END(OPERATION)
TRACE_1("profileHandler - output",_result);

if !(isnil "_result") then {_result} else {nil};
