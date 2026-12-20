#include "\x\alive\addons\sys_profile\script_component.hpp"
SCRIPT(profileSystemInit);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_profileSystemInit
Description:
Creates the server side object to store settings

Parameters:
_this select 0: OBJECT - Reference to module

Returns:
Nil

See Also:

Author:
ARjay
Jman
Peer Reviewed:
nil
---------------------------------------------------------------------------- */

private ["_logic","_uid","_moduleID"];

PARAMS_1(_logic);

// Confirm init function available
ASSERT_DEFINED("ALIVE_fnc_profileSystem","Main function missing");

_moduleID = [_logic, true] call ALIVE_fnc_dumpModuleInit;

// Ensure initialisation is only done once per machine
if !(isnil QMOD(SYS_PROFILE)) exitwith {[_logic, false, _moduleID] call ALIVE_fnc_dumpModuleInit};

if(isServer) then {

    //waituntil {sleep 1; ["PS WAITING"] call ALIVE_fnc_dump; time > 0};

    MOD(SYS_PROFILE) = _logic;

    private _debug = (_logic getVariable ["debug","false"]) == "true";
    private _debugVirtualisedProfiles = (_logic getVariable ["debugVirtualisedProfiles","false"]) == "true";
    private _persistent = (_logic getVariable ["persistent","false"]) == "true";
    private _syncMode = _logic getVariable ["syncronised","ADD"];
    private _syncedUnits = synchronizedObjects _logic;
    private _profileActivatorSettings = _logic getVariable ["profileActivatorSettings", []];
    private _hasProfileActivatorSettings = false;
    private _profileActivatorSettingsByName = createHashMap;
    private _profileActivatorSettingNames = [
        "proximity",
        "airCombat",
        "spawnRadius",
        "spawnTypeHeliRadius",
        "spawnTypeJetRadius",
        "spawnRadiusUAV",
        "airCombatPlaneVehicleRadius",
        "airCombatHelicopterVehicleRadius"
    ];

    if (_profileActivatorSettings isEqualType []) then {
        {
            if (
                _x isEqualType [] &&
                {count _x > 1} &&
                {(_x select 0) isEqualType ""} &&
                {(_x select 0) in _profileActivatorSettingNames}
            ) then {
                _profileActivatorSettingsByName set [_x select 0,_x select 1];
                _hasProfileActivatorSettings = true;
            };
        } forEach _profileActivatorSettings;
    };

    private _spawnRadius = parseNumber (_logic getVariable ["spawnRadius","1500"]);
    private _spawnTypeHeliRadius = parseNumber (_logic getVariable ["spawnTypeHeliRadius","1500"]);
    private _spawnTypeJetRadius = parseNumber (_logic getVariable ["spawnTypeJetRadius","0"]);
    private _spawnTypeUAVRadius = parseNumber (_logic getVariable ["spawnRadiusUAV", "-1"]);
    // Vehicle Spawn Distance (#422): blank or 0 keeps vehicles at the normal spawn distance.
    ALIVE_spawnRadiusVehicle = parseNumber (_logic getVariable ["spawnRadiusVehicle", "0"]);
    // Share Places between Players: off unless the mission turns it on
    ALiVE_fairShare = (_logic getVariable ["fairShare", "false"]) == "true";
    // Fast Helicopter Spawn Radius: a helicopter airborne above 150 km/h only spawns AI this close. 600 when blank or
    // not set (a mission made before it had a default gets it too: a 250 km/h pass over a Takistan town held frames of
    // up to 494 ms with it off, at most 77 ms at 600, 21 Nov); 0 is off.
    private _fastRaw = _logic getVariable ["spawnTypeHeliFastRadius", "600"];
    if (_fastRaw isEqualType "") then { _fastRaw = if ((_fastRaw splitString " ") isEqualTo []) then { 600 } else { parseNumber _fastRaw } };
    if !(_fastRaw isEqualType 0) then { _fastRaw = 600 };
    ALIVE_spawnRadiusHeliFast = _fastRaw max 0;
    private _proximitySpawning = true;
    private _airCombatSpawning = false;
    private _airCombatPlaneVehicleRadius = 2500;
    private _airCombatHelicopterVehicleRadius = 2000;
    private _asBool = {
        params ["_value", "_default"];
        switch (typeName _value) do {
            case "BOOL": { _value };
            case "SCALAR": { _value != 0 };
            case "STRING": {
                private _text = toLower _value;
                if (_text in ["true", "yes", "1", "on"]) then {
                    true
                } else {
                    if (_text in ["false", "no", "0", "off"]) then { false } else { _default };
                };
            };
            default { _default };
        };
    };
    private _asNumber = {
        params ["_value", "_default"];
        switch (typeName _value) do {
            case "SCALAR": { _value };
            case "STRING": { parseNumber _value };
            default { _default };
        };
    };

    if (_hasProfileActivatorSettings) then {
        _spawnRadius = 1500;
        _spawnTypeHeliRadius = 1500;
        _spawnTypeJetRadius = 0;
        _spawnTypeUAVRadius = -1;

        private _settingValue = _profileActivatorSettingsByName get "proximity";
        if (!isNil "_settingValue" && {_settingValue isEqualType false}) then {
            _proximitySpawning = _settingValue;
        };

        _settingValue = _profileActivatorSettingsByName get "airCombat";
        if (!isNil "_settingValue" && {_settingValue isEqualType false}) then {
            _airCombatSpawning = _settingValue;
        };

        _settingValue = _profileActivatorSettingsByName get "spawnRadius";
        if (!isNil "_settingValue" && {_settingValue isEqualType ""}) then {
            _spawnRadius = parseNumber _settingValue;
        };

        _settingValue = _profileActivatorSettingsByName get "spawnTypeHeliRadius";
        if (!isNil "_settingValue" && {_settingValue isEqualType ""}) then {
            _spawnTypeHeliRadius = parseNumber _settingValue;
        };

        _settingValue = _profileActivatorSettingsByName get "spawnTypeJetRadius";
        if (!isNil "_settingValue" && {_settingValue isEqualType ""}) then {
            _spawnTypeJetRadius = parseNumber _settingValue;
        };

        _settingValue = _profileActivatorSettingsByName get "spawnRadiusUAV";
        if (!isNil "_settingValue" && {_settingValue isEqualType ""}) then {
            _spawnTypeUAVRadius = parseNumber _settingValue;
        };

        _settingValue = _profileActivatorSettingsByName get "airCombatPlaneVehicleRadius";
        if (!isNil "_settingValue" && {_settingValue isEqualType ""}) then {
            _airCombatPlaneVehicleRadius = (parseNumber _settingValue) max 0;
        };

        _settingValue = _profileActivatorSettingsByName get "airCombatHelicopterVehicleRadius";
        if (!isNil "_settingValue" && {_settingValue isEqualType ""}) then {
            _airCombatHelicopterVehicleRadius = (parseNumber _settingValue) max 0;
        };
    } else {
        private _legacyAirCombatSpawning = _logic getVariable ["airCombatSpawning", "false"];
        _airCombatSpawning = switch (true) do {
            case (_legacyAirCombatSpawning isEqualType false): {_legacyAirCombatSpawning};
            case (_legacyAirCombatSpawning isEqualType ""): {toLower _legacyAirCombatSpawning == "true"};
            default {false};
        };
    };

    // Native Eden attributes take precedence over the former packed custom
    // control. The packed values above remain as a read-only compatibility
    // path for missions saved before this refactor.
    // Proximity spawning is mandatory. Retain its visible Eden setting as an
    // explicit indicator, but do not permit saved legacy values to disable it.
    _proximitySpawning = true;
    private _standardValue = _logic getVariable ["airCombatSpawning", nil];
    if (!isNil "_standardValue") then {
        _airCombatSpawning = [_standardValue, _airCombatSpawning] call _asBool;
    };
    _standardValue = _logic getVariable ["spawnRadius", nil];
    if (!isNil "_standardValue") then {
        _spawnRadius = [_standardValue, _spawnRadius] call _asNumber;
    };
    _standardValue = _logic getVariable ["spawnTypeHeliRadius", nil];
    if (!isNil "_standardValue") then {
        _spawnTypeHeliRadius = [_standardValue, _spawnTypeHeliRadius] call _asNumber;
    };
    _standardValue = _logic getVariable ["spawnTypeJetRadius", nil];
    if (!isNil "_standardValue") then {
        _spawnTypeJetRadius = [_standardValue, _spawnTypeJetRadius] call _asNumber;
    };
    _standardValue = _logic getVariable ["spawnRadiusUAV", nil];
    if (!isNil "_standardValue") then {
        _spawnTypeUAVRadius = [_standardValue, _spawnTypeUAVRadius] call _asNumber;
    };
    _standardValue = _logic getVariable ["airCombatPlaneVehicleRadius", nil];
    if (!isNil "_standardValue") then {
        _airCombatPlaneVehicleRadius = ([_standardValue, _airCombatPlaneVehicleRadius] call _asNumber) max 0;
    };
    _standardValue = _logic getVariable ["airCombatHelicopterVehicleRadius", nil];
    if (!isNil "_standardValue") then {
        _airCombatHelicopterVehicleRadius = ([_standardValue, _airCombatHelicopterVehicleRadius] call _asNumber) max 0;
    };

    // MACC aircraft wake the enemy's anti-air near them: on unless the mission turns it off
    private _airDefenceSpawning = [_logic getVariable ["airDefenceSpawning", true], true] call _asBool;
    private _airDefenceRadius = ([_logic getVariable ["airDefenceRadius", 4000], 4000] call _asNumber) max 0;

    private _activeLimiter = parseNumber (_logic getVariable ["activeLimiter","144"]);
    private _zeusSpawn = (_logic getvariable ["zeusSpawn", "true"]) == "true";
    private _speedModifier = (_logic getVariable ["speedModifier","1"]) call BIS_fnc_parseNumber;
    // Virtual Combat Speed can arrive empty. Its list's editor default named none of its
    // choices, so a module whose settings were never confirmed saved it that way, and so did
    // one placed by a preset. Empty reads as 0, and a combat rate of 0 multiplies every
    // virtual hit to nothing, so nobody away from the players was ever killed in a fight.
    // No choice on the list is 0 or less, so anything that does not read as more than 0, or
    // is missing, runs at Regular, the choice the list marks.
    private _virtualCombatSpeedRegular = 0.75;
    private _virtualCombatSpeedRaw = _logic getVariable ["virtualcombat_speedmodifier", _virtualCombatSpeedRegular];
    private _virtualCombatSpeedModifier = [_virtualCombatSpeedRaw, _virtualCombatSpeedRegular] call _asNumber;
    if (_virtualCombatSpeedModifier <= 0) then {
        ["ALiVE Profile System - Virtual Combat Speed reads %1, which is none of its speeds and would stop virtual fights doing any damage, so it runs at Regular (%2). Pick a speed on the Virtual AI module.",
            str _virtualCombatSpeedRaw, _virtualCombatSpeedRegular] call ALiVE_fnc_dumpR;
        _virtualCombatSpeedModifier = _virtualCombatSpeedRegular;
    };
    // Virtual Combat Range is free text too, and blank or a typo came out of parseNumber as 0,
    // a range at which no virtual fight ever starts. Read it the way Smooth Spawn is read below;
    // a 0 typed on purpose still turns virtual fights off, and says so.
    private _virtualCombatRangeRaw = _logic getVariable ["virtualcombat_rangemodifier", "255"];
    if (_virtualCombatRangeRaw isEqualType 0) then { _virtualCombatRangeRaw = str _virtualCombatRangeRaw };
    if !(_virtualCombatRangeRaw isEqualType "") then { _virtualCombatRangeRaw = "" };
    private _virtualCombatRangeText = (_virtualCombatRangeRaw splitString " ") joinString "";
    private _virtualCombatRangeModifier = parseNumber _virtualCombatRangeText;
    if (_virtualCombatRangeText isEqualTo "" ||
        {((_virtualCombatRangeText splitString "") - ["0","1","2","3","4","5","6","7","8","9","."]) isNotEqualTo []}
    ) then {
        ["ALiVE Profile System - Virtual Combat Range reads %1, which is not a number, so virtual fights use the default 255 m. Correct it on the Virtual AI module.",
            str _virtualCombatRangeRaw] call ALiVE_fnc_dumpR;
        _virtualCombatRangeModifier = 255;
    };
    if (_virtualCombatRangeModifier == 0) then {
        ["ALiVE Profile System - Virtual Combat Range is 0, so virtual AI groups never fight each other."] call ALiVE_fnc_dumpR;
    };
    // Outbreak game mode: which factions are zombies, and how hard one hits in virtual combat.
    // The Required module sets the mode; this module can start first, so wait for it rather
    // than read a missing value as Standard. Outside Outbreak both stay empty, and nothing
    // that reads them changes.
    ALiVE_zombieFactions = [];
    ALiVE_zombieMelee = 0.015;
    // No sleep in the check: on a hosted game's briefing screen mission time stands still, so a
    // sleep there doesn't return until the briefing ends, and everything that waits on this
    // module (placement, the AI Commanders) would start only then
    private _modeWait = time + 60;
    waitUntil { !isNil "ALiVE_GAMEMODE" || {time > _modeWait} };
    if (isNil "ALiVE_GAMEMODE") then {
        ["ALiVE Profile System - the Required module's Game Mode never arrived; zombie factions are not set up."] call ALiVE_fnc_dumpR;
    };
    if ((missionNamespace getVariable ["ALiVE_GAMEMODE", ""]) == "outbreak") then {
        private _zombieRaw = _logic getVariable ["zombieFactions", ""];
        if !(_zombieRaw isEqualType "") then { _zombieRaw = str _zombieRaw };
        ALiVE_zombieFactions = ((_zombieRaw splitString ",[]""' ") apply { toLower _x }) - [""];
        if (ALiVE_zombieFactions isEqualTo []) then {
            ["ALiVE Profile System - Outbreak: no zombie factions are listed on the Virtual AI module, so no group is treated as zombies."] call ALiVE_fnc_dumpR;
        } else {
            ["ALiVE Profile System - Outbreak zombie factions: %1", ALiVE_zombieFactions] call ALiVE_fnc_dump;
        };
        // Every listed faction becomes a compiled faction on the zombie side, so Military Placement
        // and the AI Commander can field CIV_F or BLU_F as zombies. Static data loads inside it.
        [ALiVE_zombieFactions] call ALiVE_fnc_zombieFactionCompile;
        // A number setting: plain digits and a point only, anything else falls back to the default.
        private _zombieNumber = {
            params ["_key", "_default", "_label"];
            private _raw = _logic getVariable [_key, str _default];
            private _value = [_raw, -1] call _asNumber;
            if (_raw isEqualType "") then {
                private _text = (_raw splitString " ") joinString "";
                if (_text isEqualTo "" || {((_text splitString "") - ["0","1","2","3","4","5","6","7","8","9","."]) isNotEqualTo []}) then { _value = -1 };
            };
            if (_value < 0) then {
                ["ALiVE Profile System - %1 reads %2, which is not a number, so it uses the default %3. Correct it on the Virtual AI module.", _label, str _raw, _default] call ALiVE_fnc_dumpR;
                _value = _default;
            };
            _value
        };
        ALiVE_zombieMelee = ["zombieMeleeDamage", 0.015, "Zombie melee damage"] call _zombieNumber;
        if (ALiVE_zombieMelee == 0) then {
            ["ALiVE Profile System - Zombie melee damage is 0, so zombies do no damage in virtual combat."] call ALiVE_fnc_dumpR;
        };
        ALiVE_zombieHuntRange = ["zombieHuntRange", 100, "Zombie hunt range"] call _zombieNumber;
        ALiVE_zombieBiteDamage = (["zombieBiteDamage", 0.3, "Zombie bite damage"] call _zombieNumber) min 1;
        if (ALiVE_zombieHuntRange == 0) then {
            ["ALiVE Profile System - Zombie hunt range is 0, so zombies leave civilians and their own side alone."] call ALiVE_fnc_dumpR;
        };
        private _infection = _logic getVariable ["zombieInfection", "true"];
        ALiVE_zombieInfection = (_infection isEqualType true && {_infection}) || {_infection isEqualType "" && {toLower _infection == "true"}};
        ALiVE_zombieInfectionCap = ["zombieInfectionCap", 40, "Zombie infection cap"] call _zombieNumber;
        // The zombie hunt runs on the server and on every headless client (a zombie group can be
        // handed to one), so they all need the list and the settings. Players' machines skip it.
        publicVariable "ALiVE_zombieFactions";
        publicVariable "ALiVE_zombieHuntRange";
        publicVariable "ALiVE_zombieBiteDamage";
        publicVariable "ALiVE_zombieInfection";
        // Every machine watches its own units' deaths, a player's included, so it starts everywhere
        if (ALiVE_zombieFactions isNotEqualTo [] && {ALiVE_zombieInfection}) then {
            ["start"] remoteExecCall ["ALiVE_fnc_zombieInfect", 0, "ALiVE_zombieInfect"];
        };
        if (ALiVE_zombieFactions isNotEqualTo [] && {ALiVE_zombieHuntRange > 0}) then {
            [] remoteExecCall ["ALiVE_fnc_zombieHunt", 0, "ALiVE_zombieHunt"];
        };
        // supply caches for players to find, when the mission asks for them
        private _caches = _logic getVariable ["outbreakCaches", "false"];
        if ((_caches isEqualType true && {_caches}) || {_caches isEqualType "" && {toLower _caches == "true"}}) then {
            ["init", _logic] call ALiVE_fnc_outbreakCaches;
        };
    };
    // The AI Commander waits on this in Outbreak before it reads a faction's side.
    ALiVE_zombieFactionsReady = true;
    private _pathfinding = (_logic getVariable ["pathfinding", "true"]) == "true";
    // Pass the configured grid setting through RAW (no parse here). It may be an
    // auto-size token ("auto"/"high"/"med"/"low"), a stringified pair "[x,y]" from
    // a saved mission, or a legacy [x,y] array - the resolver in fnc_pathfinder
    // ("create") handles all shapes and falls back to auto on anything invalid.
    // (The old code parseSimpleArray'd this unconditionally, which errored on the
    // new string tokens and on an empty/missing value.)
    private _pathfindingSize = _logic getVariable ["pathfindingSize", "auto"];
    // Debug-draw toggles (independent of the module Debug flag). Same string
    // "true"/"false" combo shape as pathfinding/seaTransport above. These MUST be
    // forwarded to the profile system or the create block can't read them back and
    // the grid/route overlay never activates from the Eden defaults.
    private _pathfindingDrawGrid  = (_logic getVariable ["pathfindingDrawGrid",  "false"]) == "true";
    private _pathfindingDrawPaths = (_logic getVariable ["pathfindingDrawPaths", "false"]) == "true";
    private _routeMemory = _logic getVariable ["routeMemory", "off"];
    private _rightOverturned = toLower format ["%1", _logic getVariable ["rightOverturned", "crew"]];
    if !(_rightOverturned in ["unseen", "crew"]) then { _rightOverturned = "off" };
    // Sea-transport mode: Auto / Always / Never. Legacy missions stored the old
    // Yes/No combo as "true"/"false" - map those to always/never.
    private _seaTransport = switch (toLower (_logic getVariable ["seaTransport", "auto"])) do {
        case "always": { "always" };
        case "never":  { "never" };
        case "true":   { "always" };
        case "false":  { "never" };
        default        { "auto" };
    };
    // #1027: Smooth Spawn is free text and parseNumber answers 0 for anything that is not
    // a number, so "0,3" with a comma, or "0.3s", silently became 0 and switched spawn
    // pacing off. A deliberate 0 is a fair thing to ask for and still works; a typo is not,
    // and used to read as one. Look at the text, since parseNumber cannot tell them apart.
    //
    // Every other free-text number on this module is read the same unvalidated way. Left
    // alone here because 0 is harmless for the rest, and because changing what 16 settings
    // do with a typo is a bigger decision than this issue.
    private _smoothSpawnRaw = _logic getVariable ["smoothSpawn", "0.3"];
    // Eden hands this over as text, but a mission that set the variable itself may have
    // left a number there, which the old parseNumber took without complaint.
    if (_smoothSpawnRaw isEqualType 0) then { _smoothSpawnRaw = str _smoothSpawnRaw };
    private _smoothSpawnText = (_smoothSpawnRaw splitString " ") joinString "";
    private _smoothSpawn = parseNumber _smoothSpawnText;
    if (_smoothSpawnText isEqualTo "" ||
        {((_smoothSpawnText splitString "") - ["0","1","2","3","4","5","6","7","8","9",".","-","+"]) isNotEqualTo []}
    ) then {
        ["ALiVE Profile System - Smooth Spawn reads %1, which is not a number, so spawn pacing stays at the default 0.3. Correct it on the Virtual AI module.",
            _smoothSpawnRaw] call ALiVE_fnc_dumpR;
        _smoothSpawn = 0.3;
    };
    // A negative parses fine but means nothing as a sleep. The selection gate carries its
    // own floor, so this only guards the per-man sleep.
    _smoothSpawn = _smoothSpawn max 0;
    private _vehicleSpawnSettleSeconds = (parseNumber format ["%1", _logic getVariable ["vehicleSpawnSettleSeconds", "15"]]) max 0;

    // Despawn Linger. These four were defined on the module and read by the despawn paths,
    // but nothing ever carried them from the module to the system, so the defaults below
    // were all anyone ever got however the module was set (#1019).
    private _playerOccupantGrace = parseNumber (_logic getVariable ["playerOccupantGrace", "300"]);
    private _postDeathGrace      = parseNumber (_logic getVariable ["postDeathGrace", "120"]);
    private _postDeathRadius     = parseNumber (_logic getVariable ["postDeathRadius", "500"]);
    private _midCombatExtension  = parseNumber (_logic getVariable ["midCombatExtension", "60"]);

    //Ensure Event Log is loaded
    if (isnil "ALIVE_eventLog") then {
        ALIVE_eventLog = [nil, "create"] call ALIVE_fnc_eventLog;
        [ALIVE_eventLog, "init"] call ALIVE_fnc_eventLog;
        [ALIVE_eventLog, "debug", false] call ALIVE_fnc_eventLog;
    };

    ALIVE_profileSystem = [nil, "create"] call ALIVE_fnc_profileSystem;
    [ALIVE_profileSystem, "init"] call ALIVE_fnc_profileSystem;
    [ALIVE_profileSystem, "debug", _debug] call ALIVE_fnc_profileSystem;
    [ALIVE_profileSystem, "persistent", _persistent] call ALIVE_fnc_profileSystem;
    [ALIVE_profileSystem, "syncMode", _syncMode] call ALIVE_fnc_profileSystem;
    [ALIVE_profileSystem, "syncedUnits", _syncedUnits] call ALIVE_fnc_profileSystem;
    [ALIVE_profileSystem, "spawnRadius", _spawnRadius] call ALIVE_fnc_profileSystem;
    [ALIVE_profileSystem, "spawnTypeJetRadius", _spawnTypeJetRadius] call ALIVE_fnc_profileSystem;
    [ALIVE_profileSystem, "spawnRadiusUAV", _spawnTypeUAVRadius] call ALIVE_fnc_profileSystem;
    [ALIVE_profileSystem, "spawnTypeHeliRadius", _spawnTypeHeliRadius] call ALIVE_fnc_profileSystem;
    [ALIVE_profileSystem, "proximitySpawning", _proximitySpawning] call ALIVE_fnc_profileSystem;
    if (_airCombatSpawning) then {
        [ALIVE_profileSystem, "createAirCombatActivator", [_airCombatPlaneVehicleRadius, _airCombatHelicopterVehicleRadius]] call ALIVE_fnc_profileSystem;
    };
    if (_airDefenceSpawning) then {
        [ALIVE_profileSystem, "createAirDefenceActivator", [_airDefenceRadius]] call ALIVE_fnc_profileSystem;
    };
    [ALIVE_profileSystem, "activeLimiter", _activeLimiter] call ALIVE_fnc_profileSystem;
    [ALIVE_profileSystem, "zeusSpawn", _zeusSpawn] call ALIVE_fnc_profileSystem;
    [ALIVE_profileSystem, "speedModifier", _speedModifier] call ALIVE_fnc_profileSystem;
    [ALIVE_profileSystem, "combatRate", _virtualCombatSpeedModifier] call ALIVE_fnc_profileSystem;
    [ALIVE_profileSystem, "combatRange", _virtualCombatRangeModifier] call ALIVE_fnc_profileSystem;
    [ALIVE_profileSystem, "pathfinding", _pathfinding] call ALIVE_fnc_profileSystem;
    [ALIVE_profileSystem, "pathfindingSize", _pathfindingSize] call ALIVE_fnc_profileSystem;
    [ALIVE_profileSystem, "pathfindingDrawGrid",  _pathfindingDrawGrid]  call ALIVE_fnc_profileSystem;
    [ALIVE_profileSystem, "pathfindingDrawPaths", _pathfindingDrawPaths] call ALIVE_fnc_profileSystem;
    [ALIVE_profileSystem, "routeMemory", _routeMemory] call ALIVE_fnc_profileSystem;
    [ALIVE_profileSystem, "rightOverturned", _rightOverturned] call ALIVE_fnc_profileSystem;
    [ALIVE_profileSystem, "seaTransport", _seaTransport] call ALIVE_fnc_profileSystem;
    [ALIVE_profileSystem, "smoothSpawn", _smoothSpawn] call ALIVE_fnc_profileSystem;
    [ALIVE_profileSystem, "vehicleSpawnSettleSeconds", _vehicleSpawnSettleSeconds] call ALIVE_fnc_profileSystem;
    [ALIVE_profileSystem, "playerOccupantGrace", _playerOccupantGrace] call ALIVE_fnc_profileSystem;
    [ALIVE_profileSystem, "postDeathGrace", _postDeathGrace] call ALIVE_fnc_profileSystem;
    [ALIVE_profileSystem, "postDeathRadius", _postDeathRadius] call ALIVE_fnc_profileSystem;
    [ALIVE_profileSystem, "midCombatExtension", _midCombatExtension] call ALIVE_fnc_profileSystem;

    _logic setVariable ["handler",ALIVE_profileSystem];
    [ALIVE_profileSystem,"handler",_logic] call ALiVE_fnc_HashSet;

    PublicVariable QMOD(SYS_PROFILE);

    // #863 - publish the admin/Zeus debug-map global from the Eden
    // attribute. Live console toggle still works:
    //   ALiVE_debugVirtualisedProfiles = true; publicVariable "ALiVE_debugVirtualisedProfiles";
    // The PFH registered in XEH_postInit reads this global each tick.
    ALiVE_debugVirtualisedProfiles = _debugVirtualisedProfiles;
    publicVariable "ALiVE_debugVirtualisedProfiles";

    [ALIVE_profileSystem,"start"] call ALIVE_fnc_profileSystem;

    // Kill Box Markers (#541): a map marker named KILLBOX keeps the AI around it spawned.
    if ([_logic getVariable ["killBoxMarkers", false], false] call _asBool) then {
        [_logic getVariable ["killBoxUsers", ""]] spawn ALiVE_fnc_profileKillBoxes;
    };

};

if (isDedicated || (isServer)) then {
    if (MOD(SYS_PROFILE) getvariable ["debug", "false"] == "true") then {
	    ALiVE_SYS_PROFILE_DEBUG_ON = true;
	} else {
	    ALiVE_SYS_PROFILE_DEBUG_ON = false;
	};
};

if(hasInterface) then {

    waituntil {!isnil QMOD(SYS_PROFILE)};

    player addEventHandler ["killed",
    {
        []spawn {
            _uid = getPlayerUID player;

            ["server","PS",[["KILLED",_uid,player],{call ALIVE_fnc_createProfilesFromPlayers}]] call ALiVE_fnc_BUS;
        };
    }];
    player addEventHandler ["respawn",
    {
        []spawn {
            // wait for player
            waitUntil {sleep 0.3; alive player};
            waitUntil {sleep 0.3; (getPlayerUID player) != ""};

            _uid = getPlayerUID player;

            ["server","PS",[["RESPAWN",_uid,player],{call ALIVE_fnc_createProfilesFromPlayers}]] call ALiVE_fnc_BUS;
        };
    }];
};

[_logic, false, _moduleID] call ALIVE_fnc_dumpModuleInit;
