#include "\x\alive\addons\sys_profile\script_component.hpp"
SCRIPT(createProfilesFromGroupConfig);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_createProfilesFromGroupConfig

Description:
Create profiles based on definitions found in CfgGroups

Parameters:
String - Group class name from CfgGroups
Array - position
Scalar - direction
(optional, in order) Boolean spawn good position, String faction, Boolean busy, Boolean SPE,
String AI behaviour, String on-each-spawn code, Boolean on-each-spawn once,
Boolean crew only: the group's vehicles are left out and each one's crew joins the group on foot

Returns:
Array of created profiles

Examples:
(begin example)
// create profiles from group config
_result = ["OIA_InfWepTeam",getPosATL player] call ALIVE_fnc_createProfilesFromGroupConfig;
(end)

See Also:

Author:
ARJay
Jman
---------------------------------------------------------------------------- */

private [
    "_groupName","_groupSide","_groupFaction","_groupUnits",
    "_groupVehicles","_class","_rank","_vehicle","_vehicleType"
];

params [
    "_groupClass",
    "_position",
    ["_direction", 0],
    ["_spawnGoodPosition", true],
    ["_prefix", ""],
    ["_busy", false],
    ["_isSPE", false],
    ["_aiBehaviour", "STEALTH"],
    ["_onEachSpawn", ""],
    ["_onEachSpawnOnce", true],
    ["_crewOnly", false]
];

private _groupProfiles = [];

// Phase 3c.2: capture the originally-selected faction BEFORE the redirect
// overwrites _prefix below. If the mapping is "Inferred" (Phase 3c.1
// runtime inference, not hand-curated CustomFactions.hpp), we'll
// substitute the redirect target's vanilla units with role-equivalent
// units from the original mod faction at the unit-extraction loop below.
// Curated mappings deliberately use the redirect target's specific
// groups/units and don't get substitution applied.
private _originalFaction = _prefix;
private _isInferredRedirect = false;
private _compiledFaction = "";

// Check to see if faction has a mapping
if(!isNil "ALIVE_factionCustomMappings") then {
    if(_prefix in (ALIVE_factionCustomMappings select 1)) then {
        private _customMappings = [ALIVE_factionCustomMappings, _prefix] call ALIVE_fnc_hashGet;
        // ALiVE hashes are array-backed (CBA_fnc_hash*), NOT native SQF
        // HashMaps - getOrDefault doesn't apply. Use the 3-arg form of
        // ALiVE_fnc_hashGet which returns the default when the key is
        // absent (curated mappings never set "Inferred").
        if ([_customMappings, "CompiledFaction", false] call ALIVE_fnc_hashGet) then {
            _compiledFaction = [_customMappings, "FactionName", _prefix] call ALIVE_fnc_hashGet;
        };
        if ([_customMappings, "Inferred", false] call ALIVE_fnc_hashGet) then {
            _isInferredRedirect = true;
        };
        _prefix = [_customMappings, "GroupFactionName"] call ALIVE_fnc_hashGet;
    };
};

// ["Group faction: %1",_prefix] call ALIVE_fnc_dump;

// Groups built by the faction compiler are handed back here. The test that returns them has to
// stand on its own at the foot of the function, not inside the block above: leaving a block early
// ends that block and nothing else, so written the other way round the answer was set aside and
// the search below ran anyway. It then looked for a compiled group by name among the ordinary
// ones, where it was never going to be, and came back with nothing at all. A faction built this
// way placed not one unit, and said nothing about it. The same rule is written out in full at the
// head of ALiVE_fnc_inferFactionMapping.
//
// The groups themselves were being built correctly the whole time. They are registered as they
// are made, so this only stops the list of them being thrown away.
private _compiledProfiles = [];

if !(_compiledFaction isEqualTo "") then {
    _compiledProfiles = [_groupClass, _position, _direction, _spawnGoodPosition, _compiledFaction, _busy, _isSPE, _aiBehaviour, _onEachSpawn, _onEachSpawnOnce, _crewOnly] call ALIVE_fnc_factionCompilerCreateProfilesFromGroup;
};

if (count _compiledProfiles > 0) exitWith {_compiledProfiles};

private _config = [_prefix, _groupClass] call ALIVE_fnc_configGetGroup;

// Never leave a group that resolved to nothing unsaid. A name matching neither a compiled group
// nor an ordinary one places nobody, and until now the only sign of it was an objective that came
// up empty. Two full server logs were sent for this fault without either of them carrying a line
// about it.
//
// To the log only. This runs once per group per objective, so on a faulty faction it is hundreds
// of lines, and the louder channel puts each one on the startup screen in front of players and
// keeps only the last five, which would push out the faults that screen exists to show. Placement
// already raises its own once-per-faction warning there when nothing usable was found at all.
//
// Both names are given because they are often different and each answers a different question.
// The one chosen on the module is how anyone finds the module to correct; the one searched is
// where it was actually looked for, which is what explains the miss when a faction redirects to
// another faction's groups.
if (count _config == 0) then {
    ["Warning, no group matching '%1' found. Faction chosen: %2, groups searched under: %3. Nothing will be placed for it.",
        _groupClass, _originalFaction, _prefix] call ALiVE_fnc_dump;
};

// ["Group Config: %1 %2",_config,_groupClass] call ALIVE_fnc_dump;

if(count _config > 0) then {

    private ["_entityID","_side","_profileEntity","_classes","_positions","_damages","_ranks","_unit","_customMappings"];

    //["CFG: %1",_config] call ALIVE_fnc_dump;

    _groupName = getText(_config >> "name");
    _groupSide = getNumber(_config >> "side");
    _groupFaction = getText(_config >> "faction");

    if(_groupSide == 0) then {
        _groupSide = _groupFaction call ALiVE_fnc_factionSide;
        _groupSide = [_groupSide] call ALIVE_fnc_sideObjectToNumber;
    };

    /*
    ["CFG Name: %1",_groupName] call ALIVE_fnc_dump;
    ["CFG Side: %1",_groupSide] call ALIVE_fnc_dump;
    ["CFG Faction: %1",_groupFaction] call ALIVE_fnc_dump;
    */

    if(!isNil "ALIVE_factionCustomMappings") then {
        if(_groupFaction in (ALIVE_factionCustomMappings select 1)) then {
            _customMappings = [ALIVE_factionCustomMappings, _groupFaction] call ALIVE_fnc_hashGet;
            _side = [_customMappings, "Side"] call ALIVE_fnc_hashGet;
            _groupFaction = [_customMappings, "FactionName"] call ALIVE_fnc_hashGet;
        }else{
            _side = _groupSide call ALIVE_fnc_sideNumberToText;
        };
    }else{
        _side = _groupSide call ALIVE_fnc_sideNumberToText;
    };

    _groupUnits = [];
    _groupVehicles = [];

    /*
    ["CFG Name: %1",_groupName] call ALIVE_fnc_dump;
    ["CFG Side: %1",_side] call ALIVE_fnc_dump;
    ["CFG Faction: %1",_groupFaction] call ALIVE_fnc_dump;
    */

    if(_side == "INDEP") then {
        _side = "GUER";
    };

    // The mission's own unit blacklist (ALiVE_PLACEMENT_CUSTOM_UNITBLACKLIST in init.sqf) keeps those soldiers out
    // of every group, and the rest of the group still comes. Only the mission's own entries: the built-in part of
    // ALiVE_PLACEMENT_UNITBLACKLIST is for the ambient population and lists gun and drone crews among others.
    // Vehicle crews still come, except the crews of a crew-only group, who come on foot as soldiers.
    private _unitBlacklist = ((missionNamespace getVariable ["ALiVE_PLACEMENT_CUSTOM_UNITBLACKLIST", []]) select { _x isEqualType "" }) apply { toLower _x };
    private _listed = [];

    // loop through the config for the group
    for "_i" from 0 to count _config -1 do {
        _class = (_config select _i);
        if(isClass _class) then {
            _rank = getText(_class >> "rank");
            _vehicle = getText(_class >> "vehicle");
            _vehicleType = _vehicle call ALIVE_fnc_configGetVehicleClass;

            //["CGROUP Name: %1 VehicleType: %2 vehicle: %3",_groupName,_vehicleType,_vehicle] call ALIVE_fnc_dump;

            // seperate vehicles and units in the group
            //if((_vehicleType == "Car")||(_vehicleType == "Truck")||(_vehicleType == "Tank")||(_vehicleType == "Armored")||(_vehicleType == "Ship")||(_vehicleType == "Air")||(_vehicleType == "LIB_Medium_Tanks")||(_vehicleType == "LIB_Heavy_Tanks")) then {
            if!(_vehicle isKindOf "Man") then {
                // Phase 3c.2b: substitute vanilla vehicles/statics with
                // same-kindOf entries from the mod faction (inferred-
                // redirect spawns only). Covers vehicles AND static
                // weapons inside CfgGroups groups (e.g. a Mortar Team's
                // mortar). Vehicle's native crew is re-derived later
                // from its own config, so the 3c.2a separate crew sub
                // becomes redundant for substituted vehicles - left in
                // as belt-and-braces for the case where substitution
                // didn't happen (no same-kindOf in target faction).
                if (_isInferredRedirect) then {
                    _vehicle = [_vehicle, _originalFaction] call ALiVE_fnc_substituteFactionVehicle;
                };
                _groupVehicles pushback [_vehicle,_rank];
            } else {
                // Phase 3c.2a: if this spawn came through an inferred
                // (not curated) faction redirect, substitute the vanilla
                // A3 unit with a role-equivalent unit from the mod
                // faction the mission-maker originally selected.
                if (_isInferredRedirect) then {
                    _vehicle = [_vehicle, _originalFaction] call ALiVE_fnc_substituteFactionUnit;
                };
                if ((toLower _vehicle) in _unitBlacklist) then {
                    _listed pushback [_vehicle,_rank];
                } else {
                    _groupUnits pushback [_vehicle,_rank];
                };
            };
        };
    };

    //["CGROUP Vehicles: %1 Units: %2",_groupVehicles,_groupUnits] call ALIVE_fnc_dump;

    // Crew only: each vehicle's crew comes on foot and the vehicle itself is left out. A reserve
    // whose parked vehicle was destroyed wakes this way when its module says Spawn as infantry.
    // The crew is counted the way the vehicle loop below counts it.
    if (_crewOnly) then {
        {
            _x params ["_crewVehicle", "_crewRank"];
            // A drone's crew is its AI operator, not soldiers to put on foot.
            if (getNumber (configFile >> "CfgVehicles" >> _crewVehicle >> "isUav") == 1) then { continue };
            private _crewClass = _crewVehicle call ALIVE_fnc_configGetVehicleCrew;
            if (_isInferredRedirect) then {
                _crewClass = [_crewClass, _originalFaction] call ALiVE_fnc_substituteFactionUnit;
            };
            private _crewPositions = [_crewVehicle] call ALIVE_fnc_configGetVehicleEmptyPositions;
            private _crewCount = 0;
            for "_i" from 0 to count _crewPositions - 3 do {
                _crewCount = _crewCount + (_crewPositions select _i);
            };
            if (_crewCount < 2 && {[_crewVehicle] call ALIVE_fnc_isArtillery}) then { _crewCount = 2 };
            private _onFoot = [_groupUnits, _listed] select ((toLower _crewClass) in _unitBlacklist);
            for "_i" from 1 to _crewCount do { _onFoot pushBack [_crewClass, _crewRank] };
        } forEach _groupVehicles;
        _groupVehicles = [];
    };

    // A group made only of listed soldiers comes as it is: an empty one would leave its objective, task or wave a
    // group short. Listing the group itself (ALiVE_PLACEMENT_CUSTOM_GROUPBLACKLIST) has another one chosen instead.
    if (_listed isNotEqualTo [] && {_groupUnits isEqualTo []} && {_groupVehicles isEqualTo []}) then {
        ["Group '%1' (%2) is made only of soldiers on the mission's unit blacklist, so it comes as it is. Put the group on ALiVE_PLACEMENT_CUSTOM_GROUPBLACKLIST to have another group chosen instead.",
            _groupClass, _groupFaction] call ALiVE_fnc_dump;
        _groupUnits = _listed;
    };


    // get counts of current profiles

    _entityID = [ALIVE_profileHandler, "getNextInsertEntityID"] call ALIVE_fnc_profileHandler;


    // create the group entity profile

    _profileEntity = [nil, "create"] call ALIVE_fnc_profileEntity;
    [_profileEntity, "init"] call ALIVE_fnc_profileEntity;
    [_profileEntity, "profileID", format["%1-%2",_prefix,_entityID]] call ALIVE_fnc_profileEntity;
    [_profileEntity, "position", _position] call ALIVE_fnc_profileEntity;
    [_profileEntity, "side", _side] call ALIVE_fnc_profileEntity;
    [_profileEntity, "faction", _groupFaction] call ALIVE_fnc_profileEntity;
    // The plain group name: a category>name draw (#79) is for finding the config only.
    [_profileEntity, "objectType", if (_groupClass isEqualType "") then { _groupClass select [(_groupClass find ">") + 1] } else { _groupClass }] call ALIVE_fnc_profileEntity;
    [_profileEntity, "busy", _busy] call ALIVE_fnc_profileEntity;
    [_profileEntity, "isSPE", _isSPE] call ALIVE_fnc_profileEntity;
    [_profileEntity, "aiBehaviour", _aiBehaviour] call ALIVE_fnc_profileEntity;
    [_profileEntity, "onEachSpawn", _onEachSpawn] call ALIVE_fnc_profileEntity;
    [_profileEntity, "onEachSpawnOnce", _onEachSpawnOnce] call ALIVE_fnc_profileEntity;
    
    if!(_spawnGoodPosition) then {
        [_profileEntity, "despawnPosition", _position] call ALIVE_fnc_profileEntity;
    };

    // In one go, from the group going on the profile list to its last soldier and seat. Beside a player it could be
    // spawned in between, with nobody in it yet, and stay empty
    isNil {
    _groupProfiles pushback _profileEntity;
    [ALIVE_profileHandler, "registerProfile", _profileEntity] call ALIVE_fnc_profileHandler;


    // if there are vehicles for this group

    private ["_vehicleID","_vehicleClass","_vehicleRank","_crew","_profileVehicle","_vehiclePositions","_countCrewPositions","_vehiclePosition","_vehicleKind"];
    // the group's vehicle profiles, for the cargo pass below
    private _vehicleProfiles = [];

    {
        // create the profile for the vehicle

        _vehicle = _x;
        _vehicleID = [ALIVE_profileHandler, "getNextInsertVehicleID"] call ALIVE_fnc_profileHandler;
        _vehicleClass = _vehicle select 0;
        _vehicleRank = _vehicle select 1;

        _vehicleKind = _vehicleClass call ALIVE_fnc_vehicleGetKindOf;

        _vehiclePosition = _position getPos [(20 * ((_forEachIndex)+1)), random(360)];

        if (_position select 2 > 50) then {
            _vehiclePosition set [2, _position select 2]; // Make sure that you honour the original height if above 50
        };

        // off a runway or taxiway: a group's vehicles stand 20 to 80 m around it, so on CUP Takistan a tank platoon placed
        // beside Loy Manara's runway had all four tanks on the runway strip (6 Dec)
        if ((_position select 2) <= 50 && {!isNil "ALiVE_airsideFields"} && {!isNil "ALiVE_fnc_airsideClear"}) then { _vehiclePosition = [_vehiclePosition, [1, 2]] call ALiVE_fnc_airsideClear };

        // ["V: %1 %2 %3 %4",_vehicle,_vehicleClass, _position select 2, _vehiclePosition select 2] call ALIVE_fnc_dump;

        _profileVehicle = [nil, "create"] call ALIVE_fnc_profileVehicle;
        [_profileVehicle, "init"] call ALIVE_fnc_profileVehicle;
        [_profileVehicle, "profileID", format["%1-%2",_prefix,_vehicleID]] call ALIVE_fnc_profileVehicle;
        [_profileVehicle, "vehicleClass", _vehicleClass] call ALIVE_fnc_profileVehicle;
        [_profileVehicle, "position", _vehiclePosition] call ALIVE_fnc_profileVehicle;
        [_profileVehicle, "direction", 0] call ALIVE_fnc_profileVehicle;
        [_profileVehicle, "side", _side] call ALIVE_fnc_profileVehicle;
        [_profileVehicle, "faction", _groupFaction] call ALIVE_fnc_profileVehicle;
        [_profileVehicle, "damage", []] call ALIVE_fnc_profileVehicle;
        [_profileVehicle, "fuel", 1] call ALIVE_fnc_profileVehicle;
        [_profileVehicle, "busy", _busy] call ALIVE_fnc_profileVehicle;

/*
        if(_vehicleKind == "Plane" || _vehicleKind == "Helicopter") then {
            [_profileVehicle, "spawnType", ["preventDespawn"]] call ALIVE_fnc_profileVehicle;
        };*/

        if!(_spawnGoodPosition) then {
            [_profileVehicle, "despawnPosition", _vehiclePosition] call ALIVE_fnc_profileVehicle;
        };

        _groupProfiles pushback _profileVehicle;
        _vehicleProfiles pushBack _profileVehicle;
        [ALIVE_profileHandler, "registerProfile", _profileVehicle] call ALIVE_fnc_profileHandler;

        // create crew members for the vehicle

        _crew = _vehicleClass call ALIVE_fnc_configGetVehicleCrew;

        // Phase 3c.2a: even when the vehicle itself stays vanilla A3
        // (3c.2b will handle vehicle substitution), the crew MEN inside
        // it are units and should be substituted so the mod faction's
        // crewmen appear. inferUnitRole will bucket the vanilla crew
        // unit as "Crewman" (Pilot_F kindOf / "crew" pattern) and pull
        // a Crewman from the mod faction's pool.
        if (_isInferredRedirect) then {
            _crew = [_crew, _originalFaction] call ALiVE_fnc_substituteFactionUnit;
        };

        _vehiclePositions = [_vehicleClass] call ALIVE_fnc_configGetVehicleEmptyPositions;
        _countCrewPositions = 0;

        //["VP: %1 %2",_vehiclePositions, count _vehiclePositions] call ALIVE_fnc_dump;
        //_vehiclePositions call ALIVE_fnc_inspectArray;

        // count all non cargo positions
        for "_i" from 0 to count _vehiclePositions -3 do {
            _countCrewPositions = _countCrewPositions + (_vehiclePositions select _i);
        };

        // #887 - self-propelled artillery reports only its hull driver here: the
        // gun sits in an inherited MainTurret that the crew-position count skips
        // (it mimics BIS_fnc_crewCount), so the gun would spawn without a gunner
        // and read as uncrewed. Floor artillery at driver + gunner so the piece
        // is always manned. Never lowers a count, so non-artillery is untouched.
        if (_countCrewPositions < 2 && {[_vehicleClass] call ALIVE_fnc_isArtillery}) then {
            _countCrewPositions = 2;
        };

        // for all crew positions add units to the entity group, seat by seat when the vehicle asks for it
        // (#1205): the vehicle assignment below hands them the seats in this order. A faction substituted
        // for another keeps its one crewman.
        private _bySeat = if (_isInferredRedirect) then { [] } else { [_vehicleClass, _countCrewPositions] call ALIVE_fnc_configGetVehicleCrew };
        for "_i" from 0 to _countCrewPositions -1 do {
            [_profileEntity, "addUnit", [_bySeat param [_i, _crew],_position,0,_vehicleRank]] call ALIVE_fnc_profileEntity;
        };

        [_profileEntity,_profileVehicle] call ALIVE_fnc_createProfileVehicleAssignment;

    } forEach _groupVehicles;

    // create the group units

    {
        _unit = _x;
        _class = _unit select 0;
        _rank = _unit select 1;
        [_profileEntity, "addUnit", [_class,_position,0,_rank]] call ALIVE_fnc_profileEntity;
    } forEach _groupUnits;

    // the rest of the group rides in each vehicle's free seats in turn (every turn used to
    // offer only the last vehicle's, so the others went empty)
    {
        // the seats they can fire from too: a 13-man group in a Tempest had a man left over
        [_profileEntity,_x,true,true] call ALIVE_fnc_createProfileVehicleAssignment;
    } forEach _vehicleProfiles;
    };

};

_groupProfiles
