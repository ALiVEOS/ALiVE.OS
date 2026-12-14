#include "\x\alive\addons\amb_civ_population\script_component.hpp"
SCRIPT(civilianPopulationSystemInit);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_civilianPopulationSystemInit
Description:
Creates the server side object to store settings

Parameters:
_this select 0: OBJECT - Reference to module

Returns:
Nil

See Also:

Author:
ARjay, Jman (advanced civs)
Peer Reviewed:
nil
---------------------------------------------------------------------------- */

params ["_logic"];

// Confirm init function available
ASSERT_DEFINED("ALIVE_fnc_civilianPopulationSystem","Main function missing");

private _moduleID = [_logic, true] call ALIVE_fnc_dumpModuleInit;

if(isServer) then {

    MOD(amb_civ_population) = _logic;

    // On Each Spawn: the mission's own code, run for every civilian as it spawns (see civilianAgent).
    private _onEachSpawn = _logic getVariable ["onEachSpawn", ""];
    if (_onEachSpawn isEqualType "" && {_onEachSpawn != ""}) then { ALiVE_CivPop_onEachSpawn = compile _onEachSpawn };

    // Destroying people's homes turns them against you (#425). A lived-in building destroyed
    // by a side raises the local civilians' hostility to that side by 5, half what killing one
    // of them does. updateSectorHostility only touches civilian settlements, so a barracks or a
    // hut in the hills changes nothing.
    if (isNil QGVAR(homeKilledEH)) then {
        GVAR(homeKilledEH) = addMissionEventHandler ["EntityKilled", {
            params ["_building", "_killer", "_instigator"];
            if !(_building isKindOf "House") exitWith {};
            if (count (_building buildingPos -1) < 2) exitWith {};
            private _who = if (isNull _instigator) then {_killer} else {_instigator};
            if (isNull _who) exitWith {};
            private _side = side group _who;
            if !(_side in [west, east, resistance]) exitWith {};
            if (isNil "ALIVE_sectorGrid") exitWith {};

            // An airstrike can flatten a village in one frame, and looking the town up once
            // per house stalled the game (DrDetroit on Discord, 6 Nov). The houses are added
            // up per grid sector and side, and each total is applied once, a second later.
            private _cell = [ALIVE_sectorGrid, "positionToGridIndex", getPosATL _building] call ALiVE_fnc_sectorGrid;
            private _key = str [_cell, _side];
            if (isNil QGVAR(homeKilledQueue)) then {
                GVAR(homeKilledQueue) = createHashMap;
                [{
                    private _queue = GVAR(homeKilledQueue);
                    GVAR(homeKilledQueue) = nil;
                    { _y params ["_pos", "_sideText", "_value"]; [_pos, [_sideText], _value] call ALiVE_fnc_updateSectorHostility } forEach _queue;
                }, [], 1] call CBA_fnc_waitAndExecute;
            };
            private _entry = GVAR(homeKilledQueue) getOrDefault [_key, [getPosATL _building, str _side, 0]];
            _entry set [2, (_entry select 2) + 5];
            GVAR(homeKilledQueue) set [_key, _entry];
        }];
    };

    private _debug = (_logic getVariable ["debug","false"]) == "true";
    private _spawnRadius = parseNumber (_logic getVariable ["spawnRadius","1500"]);
    private _spawnTypeHeliRadius = parseNumber (_logic getVariable ["spawnTypeHeliRadius","1500"]);
    private _spawnTypeJetRadius = parseNumber (_logic getVariable ["spawnTypeJetRadius","0"]);
    // spawnRadiusUAV: -1 sentinel resolves to spawnRadius + 800, matching the
    // sys_profile semantic. 0 means disabled (no civ spawning around connected
    // UAVs). Positive numbers used verbatim.
    private _spawnRadiusUAV = parseNumber (_logic getVariable ["spawnRadiusUAV","-1"]);
    if (_spawnRadiusUAV == -1) then { _spawnRadiusUAV = _spawnRadius + 800; };
    private _activeLimiter = parseNumber (_logic getVariable ["activeLimiter","30"]);
    private _hostilityWest = parseNumber (_logic getVariable ["hostilityWest","0"]);
    private _hostilityEast = parseNumber (_logic getVariable ["hostilityEast","0"]);
    private _hostilityIndep = parseNumber (_logic getVariable ["hostilityIndep","0"]);
    // Hostility Floor: the lowest hostility a player's side ever sees on a civilian. None by default, so the Hostility
    // setting above is where each town starts and players can win civilians over (A. Ares on Discord, 19 Oct; it used
    // to floor every civilian too). Missions saved before this setting read the default, so they get no floor either.
    private _hostilityFloorWest = parseNumber (_logic getVariable ["hostilityFloorWest","0"]);
    private _hostilityFloorEast = parseNumber (_logic getVariable ["hostilityFloorEast","0"]);
    private _hostilityFloorIndep = parseNumber (_logic getVariable ["hostilityFloorIndep","0"]);
    private _ambientCivilianRoles = call compile (_logic getVariable ["ambientCivilianRoles","[]"]);
    private _ambientCrowdSpawn = parseNumber (_logic getVariable ["ambientCrowdSpawn","0"]);
    private _ambientCrowdDensity = parseNumber (_logic getVariable ["ambientCrowdDensity","4"]);
    private _ambientCrowdLimit = parseNumber (_logic getVariable ["ambientCrowdLimit","50"]);
    // A list of civilian factions: several can be ticked, saved as '["CIV_F","C_IDAP"]', and
    // older missions saved a single name. An empty list still has the crowd pick a faction
    // per building.
    private _ambientCrowdFaction = _logic getVariable ["ambientCrowdFaction","CIV_F"];
    if !(_ambientCrowdFaction isEqualType []) then {
        _ambientCrowdFaction = (_ambientCrowdFaction call ALiVE_fnc_stringListToArray) apply { [_x, "'", ""] call CBA_fnc_replace };
    };
    _ambientCrowdFaction = _ambientCrowdFaction select { _x isEqualType "" && {_x != ""} && {_x != "NONE"} };

    // Custom water / ration item classnames. Resolution priority:
    //   1. Consolidated `customHumanitarianItems` (preferred, written
    //      by the ALiVE_ItemChoiceMulti_Filtered picker). Structured
    //      string "water:Class1,Class2;ration:Class3,Class4" with one
    //      segment per category.
    //   2. Legacy per-category attrs (customWaterItems / customHumRatItems)
    //      union with their Manual back-compat partners. Only consulted
    //      when the consolidated key is empty - i.e. mission saved
    //      before the consolidated picker was introduced.
    //
    // Backward-compat parsing on the legacy path accepts SQF array
    // literal, comma-separated string, or bare classname. A pre-existing
    // variable-name mismatch on the ration field (read customRationItems
    // instead of customHumRatItems, so the attribute never reached
    // the runtime) was fixed alongside the legacy reader.
    private _consolidatedRaw = _logic getVariable ["customHumanitarianItems", ""];
    private _consolidatedBuckets = createHashMap;
    if (_consolidatedRaw isEqualType "" && {_consolidatedRaw != ""}) then {
        {
            private _segment = _x;
            private _colonIdx = _segment find ":";
            if (_colonIdx > 0) then {
                private _segCat = toLower (_segment select [0, _colonIdx]);
                private _classCsv = _segment select [_colonIdx + 1];
                private _arr = _consolidatedBuckets getOrDefault [_segCat, []];
                {
                    private _p = _x;
                    while {count _p > 0 && {(_p select [0,1]) == " "}} do { _p = _p select [1] };
                    while {count _p > 0 && {(_p select [count _p - 1, 1]) == " "}} do { _p = _p select [0, count _p - 1] };
                    if (_p != "") then { _arr pushBackUnique _p };
                } forEach ([_classCsv, ","] call CBA_fnc_split);
                _consolidatedBuckets set [_segCat, _arr];
            };
        } forEach ([_consolidatedRaw, ";"] call CBA_fnc_split);
    };

    private _mergeItems = {
        params ["_category", "_primaryKey", "_manualKey"];
        // Path 1: consolidated picker output for this category
        private _consolidatedBucket = _consolidatedBuckets getOrDefault [toLower _category, []];
        if (count _consolidatedBucket > 0) exitWith { +_consolidatedBucket };

        // Path 2: legacy listbox + Manual union (back-compat)
        private _raw    = _logic getVariable [_primaryKey, []];
        private _manual = _logic getVariable [_manualKey, ""];
        private _arr = if (typeName _raw == "ARRAY") then {
            +_raw
        } else {
            if (_raw == "") then { [] } else {
                private _trimmed = [_raw, " ", ""] call CBA_fnc_replace;
                if (count _trimmed > 0 && {(_trimmed select [0, 1]) == "["}) then {
                    private _parsed = parseSimpleArray _trimmed;
                    if (typeName _parsed == "ARRAY") then { _parsed } else { [] }
                } else {
                    [_trimmed, ","] call CBA_fnc_split
                }
            }
        };
        private _manualArr = if (_manual == "") then { [] } else {
            [[_manual, " ", ""] call CBA_fnc_replace, ","] call CBA_fnc_split
        };
        private _merged = [];
        {
            if (typeName _x == "STRING" && {_x != ""} && {!(_x in _merged)}) then {
                _merged pushBack _x;
            };
        } forEach (_arr + _manualArr);
        _merged
    };
    // A class copied from the editor's object list, such as Item_ACE_Can, is the holder an item
    // lies in on the ground, not the item a player carries, so it never matched anything in a
    // player's kit (AshTray, 10 Oct 2026). It is swapped for the items it holds.
    private _fnc_carried = {
        private _out = [];
        {
            private _c = configFile >> "CfgVehicles" >> _x;
            private _held = [];
            if (isClass _c && {!isClass (configFile >> "CfgWeapons" >> _x)} && {!isClass (configFile >> "CfgMagazines" >> _x)}) then {
                { _held pushBackUnique getText (_x >> "name") } forEach ("true" configClasses (_c >> "TransportItems"));
                { _held pushBackUnique getText (_x >> "magazine") } forEach ("true" configClasses (_c >> "TransportMagazines"));
                { _held pushBackUnique getText (_x >> "weapon") } forEach ("true" configClasses (_c >> "TransportWeapons"));
                _held = _held select { _x != "" };
            };
            if (count _held > 0) then {
                { _out pushBackUnique _x } forEach _held;
            } else {
                _out pushBackUnique _x;
            };
        } forEach _this;
        _out select { _x != "" }
    };
    private _customWaterItems  = (["water",  "customWaterItems",  "customWaterItemsManual"]  call _mergeItems) call _fnc_carried;
    private _customRationItems = (["ration", "customHumRatItems", "customHumRatItemsManual"] call _mergeItems) call _fnc_carried;

    // Publish the disable-ambient-sounds toggle as a mission-namespace global
    // so the per-building sound functions (fnc_addAmbientRoomMusic,
    // fnc_addCustomBuildingSound) can early-exit without the crowd activator
    // FSM needing to know about the setting. Issue #857.
    private _disableAmbientSounds = (_logic getVariable ["disableAmbientSounds", "false"]) isEqualTo "true";
    missionNamespace setVariable ["ALiVE_CivPop_AmbientSoundsDisabled", _disableAmbientSounds, true];

    // Disable Civilian Cries (#1284): no frightened cries near gunfire and no crying when hurt or hiding.
    // Public, as the gunfire handler runs on whichever machine the civilian is on
    private _disableCries = (toLower format ["%1", _logic getVariable ["disableCivCries", "false"]]) isEqualTo "true";
    missionNamespace setVariable ["ALiVE_CivPop_CriesDisabled", _disableCries, true];
    if (_disableCries) then { ["ALiVE Civilian Population - civilian cries are off"] call ALIVE_fnc_dump };

    // Ambient Sound Volume (#638): how loud the town sounds are, 1 as before, up to 5. At 1 they
    // play exactly as they always have; louder ones go through playSound3D, played on each machine
    // alone (its local flag) since every client already runs its own copy of each sound.
    private _ambientVolume = _logic getVariable ["ambientSoundVolume", "1"];
    if (_ambientVolume isEqualType "") then { _ambientVolume = parseNumber _ambientVolume };
    if !(_ambientVolume isEqualType 0) then { _ambientVolume = 1 };
    if (_ambientVolume <= 0) then { _ambientVolume = 1 };
    missionNamespace setVariable ["ALiVE_CivPop_AmbientVolume", (_ambientVolume max 0.1) min 5, true];
    missionNamespace setVariable ["ALiVE_CivPop_fnc_sayAmbient", {
        params ["_source", "_track"];
        private _volume = missionNamespace getVariable ["ALiVE_CivPop_AmbientVolume", 1];
        private _cfg = missionConfigFile >> "CfgSounds" >> _track;
        private _inMission = isClass _cfg;
        if !(_inMission) then { _cfg = configFile >> "CfgSounds" >> _track };
        private _sound = getArray (_cfg >> "sound");
        if (_volume == 1 || {_sound isEqualTo []}) exitWith { _source say3D _track };
        private _path = _sound select 0;
        if ((_path select [0, 1]) == "\") then { _path = _path select [1] };
        if (_inMission) then { _path = getMissionPath _path };
        // The track's own level from its config, as say3D would use it, times the setting.
        private _base = _sound param [1, 1];
        if (_base isEqualType "") then {
            // "db+10" or "db-5": decibels after the "db"
            _base = 10 ^ ((parseNumber (_base select [2])) / 20);
        };
        private _range = _sound param [3, 100];
        if !(_range isEqualType 0) then { _range = 100 };
        playSound3D [_path, _source, false, getPosASL _source, (_base * _volume) min 5, 1, _range, 0, true];
    }, true];

    // ----------------------------------------------------------------
    //  Advanced Civilians - read module args and set globals
    //
    //  Note: advciv_section_header is a display-only dummy argument used
    //  as a visual divider in the Eden module UI. It is intentionally not
    //  read or published here.
    // ----------------------------------------------------------------
    private _advciv_enabled          = (_logic getVariable ["advciv_enabled",          "true"]) isEqualTo "true";
    private _advciv_debug            = (_logic getVariable ["advciv_debug",            "false"]) isEqualTo "true";
    private _advciv_tickRate         = parseNumber (_logic getVariable ["advciv_tickRate",         "3"]);
    private _advciv_batchSize        = parseNumber (_logic getVariable ["advciv_batchSize",        "0"]);

    private _advciv_unsuppressedRange = parseNumber (_logic getVariable ["advciv_unsuppressedRange", "250"]);
    private _advciv_suppressedRange   = parseNumber (_logic getVariable ["advciv_suppressedRange",   "50"]);
    private _advciv_explosionRange    = parseNumber (_logic getVariable ["advciv_explosionRange",    "500"]);

    private _advciv_reactionRadius   = parseNumber (_logic getVariable ["advciv_reactionRadius",   "150"]);
    private _advciv_fleeRadius       = parseNumber (_logic getVariable ["advciv_fleeRadius",       "120"]);
    private _advciv_homeRadius       = parseNumber (_logic getVariable ["advciv_homeRadius",       "150"]);
    private _advciv_curiosityRange   = parseNumber (_logic getVariable ["advciv_curiosityRange",   "200"]);
    private _advciv_panicChance      = parseNumber (_logic getVariable ["advciv_panicChance",      "0.7"]);
    private _advciv_alertChance      = parseNumber (_logic getVariable ["advciv_alertChance",      "0.5"]);
    private _advciv_cascadeRadius    = parseNumber (_logic getVariable ["advciv_cascadeRadius",    "20"]);
    private _advciv_cascadeChance    = parseNumber (_logic getVariable ["advciv_cascadeChance",    "0.25"]);
    private _advciv_shotMemoryTime   = parseNumber (_logic getVariable ["advciv_shotMemoryTime",   "30"]);
    private _advciv_handsUpChance    = parseNumber (_logic getVariable ["advciv_handsUpChance",    "0.30"]);
    private _advciv_dropChance       = parseNumber (_logic getVariable ["advciv_dropChance",       "0.25"]);
    private _advciv_freezeChance     = parseNumber (_logic getVariable ["advciv_freezeChance",     "0.15"]);
    private _advciv_screamChance     = parseNumber (_logic getVariable ["advciv_screamChance",     "0.15"]);
    // crawlChance is the implicit fallback in fnc_advciv_react: whatever probability remains
    // after the four explicit chances is assigned to CRAWL. It is not configurable at runtime.
    private _advciv_hideTimeMin      = parseNumber (_logic getVariable ["advciv_hideTimeMin",      "60"]);
    private _advciv_hideTimeMax      = parseNumber (_logic getVariable ["advciv_hideTimeMax",      "180"]);
    private _advciv_preferBuildings  = (_logic getVariable ["advciv_preferBuildings",  "true"])  isEqualTo "true";
    private _advciv_nightSleepAnim   = (_logic getVariable ["advciv_nightSleepAnim",   "true"])  isEqualTo "true";
    private _advciv_voiceEnabled     = (_logic getVariable ["advciv_voiceEnabled",     "false"]) isEqualTo "true";
    private _advciv_voiceChance      = parseNumber (_logic getVariable ["advciv_voiceChance",      "0.6"]);
    private _advciv_orderMenuRange   = parseNumber (_logic getVariable ["advciv_orderMenuRange",   "4"]);
    private _civIntelGatherChance    = parseNumber (_logic getVariable ["civIntelGatherChance",    "30"]);
    private _civHostilityIndicator   = _logic getVariable ["civHostilityIndicator", "OFF"];
    private _civWeaponAimRange       = parseNumber (_logic getVariable ["civWeaponAimRange",       "15"]);
    private _civWeaponAimHoldTime    = parseNumber (_logic getVariable ["civWeaponAimHoldTime",    "2"]);
    private _civWeaponAimHoldTimeDyn = (_logic getVariable ["civWeaponAimHoldTimeDynamic", "false"]) isEqualTo "true";
    private _civVehicleStopOnAim     = (_logic getVariable ["civVehicleStopOnAim",     "true"]) isEqualTo "true";
    private _civHostilityDecayRate   = parseNumber (_logic getVariable ["civHostilityDecayRate",   "1"]);
    // Aid crates (ALiVE_fnc_aidCrate). The switch may come as a string or a bool.
    private _aidCrateEnabledRaw      = _logic getVariable ["aidCrateEnabled", "true"];
    private _aidCrateEnabled         = (_aidCrateEnabledRaw isEqualTo "true") || {_aidCrateEnabledRaw isEqualTo true};
    private _aidCrateCooldown        = (parseNumber format ["%1", _logic getVariable ["aidCrateCooldown", "1800"]]) max 0;
    private _aidCrateMaxEffect       = (parseNumber format ["%1", _logic getVariable ["aidCrateMaxEffect", "35"]]) max 0;
    // Town tasks (ALiVE_fnc_civTask), off unless the mission turns them on. They are asked for in the talk dialog,
    // so they need Civilian Interaction too.
    private _civTasksEnabledRaw      = _logic getVariable ["civTasksEnabled", "false"];
    private _civTasksEnabled         = ((_civTasksEnabledRaw isEqualTo "true") || {_civTasksEnabledRaw isEqualTo true})
                                       && {(format ["%1", _logic getVariable ["enableInteraction", "false"]]) == "true"};
    private _civTasksChance          = ((parseNumber format ["%1", _logic getVariable ["civTasksChance", "50"]]) max 0) min 100;
    private _civTasksCooldown        = (parseNumber format ["%1", _logic getVariable ["civTasksCooldown", "1800"]]) max 0;
    // Who hears a town task's radio lines and gets its Briefing entry: the whole side, the asking player's group, or
    // the side's players within a range of the town.
    private _civTasksAudience        = format ["%1", _logic getVariable ["civTasksAudience", "side"]];
    if !(_civTasksAudience in ["side", "group", "near"]) then { _civTasksAudience = "side" };
    private _civTasksAudienceRange   = (parseNumber format ["%1", _logic getVariable ["civTasksAudienceRange", "1000"]]) max 100;

    private _advciv_vehicleEscape       = (_logic getVariable ["advciv_vehicleEscape",       "true"])  isEqualTo "true";
    private _advciv_vehicleEscapeChance = parseNumber (_logic getVariable ["advciv_vehicleEscapeChance", "0.3"]);
    // Ambient civilian-vehicle "static driver" chance (#901). When an
    // ambient parked car spawns it can borrow a nearby civilian as a
    // sitting driver. 0.15 default is intentionally low — old hardcoded
    // 0.45 produced too many static-but-manned cars that confused players.
    private _ambVehCivDriverChance = parseNumber (_logic getVariable ["ambVehCivDriverChance", "0.15"]);
    private _advciv_noStealMilitary     = (_logic getVariable ["advciv_noStealMilitary",     "true"])  isEqualTo "true";
    private _advciv_noStealUsed         = (_logic getVariable ["advciv_noStealUsed",         "true"])  isEqualTo "true";
    private _advciv_noStealLoaded       = (_logic getVariable ["advciv_noStealLoaded",       "true"])  isEqualTo "true";
    private _advciv_loadedThreshold     = parseNumber (_logic getVariable ["advciv_loadedThreshold",     "4"]);

    private _advciv_missionCriticalCheck = (_logic getVariable ["advciv_missionCriticalCheck", "true"])  isEqualTo "true";

    // Civilian interaction UI mode (AUTO / DIALOG / CLASSIC / ACE).
    // AUTO picks ACE when ace_interact_menu is loaded, else DIALOG at
    // the addAction registration sites. CLASSIC preserves the legacy
    // scroll-wheel sprawl (advciv_orderMenu + addCivilianActions).
    // ACE is a reserved mode for the forthcoming sys_acemenu civilian
    // branch; today it falls through to DIALOG until that branch lands.
    private _civilianInteractionUI = _logic getVariable ["civilianInteractionUI", "AUTO"];

    // Publish all Advanced Civilian globals
    ALiVE_advciv_enabled          = _advciv_enabled;          publicVariable "ALiVE_advciv_enabled";
    ALiVE_advciv_debug            = _advciv_debug;            publicVariable "ALiVE_advciv_debug";
    ALiVE_advciv_tickRate         = _advciv_tickRate;         publicVariable "ALiVE_advciv_tickRate";
    ALiVE_advciv_batchSize        = _advciv_batchSize;        publicVariable "ALiVE_advciv_batchSize";

    ALiVE_advciv_unsuppressedRange = _advciv_unsuppressedRange; publicVariable "ALiVE_advciv_unsuppressedRange";
    ALiVE_advciv_suppressedRange   = _advciv_suppressedRange;   publicVariable "ALiVE_advciv_suppressedRange";
    ALiVE_advciv_explosionRange    = _advciv_explosionRange;    publicVariable "ALiVE_advciv_explosionRange";

    ALiVE_advciv_reactionRadius   = _advciv_reactionRadius;   publicVariable "ALiVE_advciv_reactionRadius";
    ALiVE_advciv_fleeRadius       = _advciv_fleeRadius;       publicVariable "ALiVE_advciv_fleeRadius";
    ALiVE_advciv_homeRadius       = _advciv_homeRadius;       publicVariable "ALiVE_advciv_homeRadius";
    ALiVE_advciv_curiosityRange   = _advciv_curiosityRange;   publicVariable "ALiVE_advciv_curiosityRange";
    ALiVE_advciv_panicChance      = _advciv_panicChance;      publicVariable "ALiVE_advciv_panicChance";
    ALiVE_advciv_alertChance      = _advciv_alertChance;      publicVariable "ALiVE_advciv_alertChance";
    ALiVE_advciv_cascadeRadius    = _advciv_cascadeRadius;    publicVariable "ALiVE_advciv_cascadeRadius";
    ALiVE_advciv_cascadeChance    = _advciv_cascadeChance;    publicVariable "ALiVE_advciv_cascadeChance";
    ALiVE_advciv_shotMemoryTime   = _advciv_shotMemoryTime;   publicVariable "ALiVE_advciv_shotMemoryTime";
    ALiVE_advciv_handsUpChance    = _advciv_handsUpChance;    publicVariable "ALiVE_advciv_handsUpChance";
    ALiVE_advciv_dropChance       = _advciv_dropChance;       publicVariable "ALiVE_advciv_dropChance";
    ALiVE_advciv_freezeChance     = _advciv_freezeChance;     publicVariable "ALiVE_advciv_freezeChance";
    ALiVE_advciv_screamChance     = _advciv_screamChance;     publicVariable "ALiVE_advciv_screamChance";
    ALiVE_advciv_hideTimeMin      = _advciv_hideTimeMin;      publicVariable "ALiVE_advciv_hideTimeMin";
    ALiVE_advciv_hideTimeMax      = _advciv_hideTimeMax;      publicVariable "ALiVE_advciv_hideTimeMax";
    ALiVE_advciv_preferBuildings  = _advciv_preferBuildings;  publicVariable "ALiVE_advciv_preferBuildings";
    ALiVE_advciv_nightSleepAnim   = _advciv_nightSleepAnim;   publicVariable "ALiVE_advciv_nightSleepAnim";
    ALiVE_advciv_voiceEnabled     = _advciv_voiceEnabled;     publicVariable "ALiVE_advciv_voiceEnabled";
    ALiVE_advciv_voiceChance      = _advciv_voiceChance;      publicVariable "ALiVE_advciv_voiceChance";
    ALiVE_advciv_orderMenuRange   = _advciv_orderMenuRange;   publicVariable "ALiVE_advciv_orderMenuRange";

    ALiVE_amb_civ_population_UIMode = _civilianInteractionUI; publicVariable "ALiVE_amb_civ_population_UIMode";
    ALiVE_amb_civ_population_IntelGatherChance = _civIntelGatherChance; publicVariable "ALiVE_amb_civ_population_IntelGatherChance";
    ALiVE_amb_civ_population_HostilityIndicator = _civHostilityIndicator; publicVariable "ALiVE_amb_civ_population_HostilityIndicator";
    ALiVE_amb_civ_population_WeaponAimRange = _civWeaponAimRange; publicVariable "ALiVE_amb_civ_population_WeaponAimRange";
    ALiVE_amb_civ_population_WeaponAimHoldTime = _civWeaponAimHoldTime; publicVariable "ALiVE_amb_civ_population_WeaponAimHoldTime";
    ALiVE_amb_civ_population_WeaponAimHoldTimeDynamic = _civWeaponAimHoldTimeDyn; publicVariable "ALiVE_amb_civ_population_WeaponAimHoldTimeDynamic";
    ALiVE_amb_civ_population_VehicleStopOnAim = _civVehicleStopOnAim; publicVariable "ALiVE_amb_civ_population_VehicleStopOnAim";
    ALiVE_amb_civ_population_HostilityDecayRate = _civHostilityDecayRate; publicVariable "ALiVE_amb_civ_population_HostilityDecayRate";
    ALiVE_amb_civ_population_AidCrateEnabled = _aidCrateEnabled; publicVariable "ALiVE_amb_civ_population_AidCrateEnabled";
    ALiVE_amb_civ_population_AidCrateCooldown = _aidCrateCooldown; publicVariable "ALiVE_amb_civ_population_AidCrateCooldown";
    ALiVE_amb_civ_population_AidCrateMaxEffect = _aidCrateMaxEffect; publicVariable "ALiVE_amb_civ_population_AidCrateMaxEffect";
    ALiVE_amb_civ_population_CivTasksEnabled = _civTasksEnabled; publicVariable "ALiVE_amb_civ_population_CivTasksEnabled";
    ALiVE_amb_civ_population_CivTasksChance = _civTasksChance; publicVariable "ALiVE_amb_civ_population_CivTasksChance";
    ALiVE_amb_civ_population_CivTasksCooldown = _civTasksCooldown; publicVariable "ALiVE_amb_civ_population_CivTasksCooldown";
    ALiVE_amb_civ_population_CivTasksAudience = _civTasksAudience;
    ALiVE_amb_civ_population_CivTasksAudienceRange = _civTasksAudienceRange;

    ALiVE_advciv_vehicleEscape       = _advciv_vehicleEscape;       publicVariable "ALiVE_advciv_vehicleEscape";
    ALiVE_advciv_vehicleEscapeChance = _advciv_vehicleEscapeChance; publicVariable "ALiVE_advciv_vehicleEscapeChance";
    ALiVE_amb_civ_population_ambVehCivDriverChance = _ambVehCivDriverChance; publicVariable "ALiVE_amb_civ_population_ambVehCivDriverChance";
    ALiVE_advciv_noStealMilitary     = _advciv_noStealMilitary;     publicVariable "ALiVE_advciv_noStealMilitary";
    ALiVE_advciv_noStealUsed         = _advciv_noStealUsed;         publicVariable "ALiVE_advciv_noStealUsed";
    ALiVE_advciv_noStealLoaded       = _advciv_noStealLoaded;       publicVariable "ALiVE_advciv_noStealLoaded";
    ALiVE_advciv_loadedThreshold     = _advciv_loadedThreshold;     publicVariable "ALiVE_advciv_loadedThreshold";

    ALiVE_advciv_missionCriticalCheck = _advciv_missionCriticalCheck; publicVariable "ALiVE_advciv_missionCriticalCheck";

    ALiVE_advciv_activeUnits = [];

    // ----------------------------------------------------------------
    //  Utility functions - defined globally and broadcast to all clients
    // ----------------------------------------------------------------
    ALiVE_fnc_advciv_isMissionCritical = {
        params [["_unit", objNull]];
        if (isNull _unit) exitWith { false };
        if (_unit getVariable ["ALiVE_advciv_blacklist", false]) exitWith { true };
        // A town elder, mayor, muezzin, priest or politician keeps to its role (#1038), whatever
        // Mission Critical Check says. The agent spawn checks these flags before it hands a unit
        // over, but the start-up sweep, the new-unit handler, the catch-all loops and the order
        // menu all come through here. The flags are broadcast when true, so clients see them.
        if ((["townElder", "major", "muezzin", "priest", "politician"] findIf { (_unit getVariable [_x, false]) isEqualTo true }) > -1) exitWith { true };
        // A captive soldier reads as civilian (side of a captive unit is civilian) while his group keeps
        // its side: a downed pilot waiting for rescue, a hostage, a prisoner. Without this the brain took
        // him over and left him frozen in its talking animation once he was freed and joined the players.
        if (captive _unit && {side group _unit != civilian}) exitWith { true };
        if (!ALiVE_advciv_missionCriticalCheck) exitWith { false };

        private _grp = group _unit;
        // Only block civs in mixed groups (civ + military together)
        private _mixedGroup = { side _x != civilian } count (units _grp);
        if (_mixedGroup > 0) exitWith { true };
        if (count (synchronizedObjects _unit) > 0) exitWith { true };

        // Smart curator detection: only block explicitly marked units
        private _curated = false;
        if (_unit getVariable ["ALiVE_curator_placed", false]) then { _curated = true; };
        if (_curated) exitWith { true };

        false
    };
    publicVariable "ALiVE_fnc_advciv_isMissionCritical";

    // #1058: a civilian somebody else has taken hold of. Read against ACE 3 source
    // rather than assumed, because the first version of this comment had it wrong.
    //
    // ACE holds a handcuffed unit with a setCaptive status effect, an animation, and an
    // AnimChanged handler that puts the animation back whenever something changes it
    // (captives/functions/fnc_setHandcuffed.sqf). It does NOT disable pathing. So the
    // brain and ACE end up fighting over the same unit: the CALM and ALERT entries clear
    // the animation and ambientLife gives the civilian somewhere to walk, ACE reapplies,
    // and the civilian ends up moving around while ACE still has it flagged as cuffed.
    //
    // Names are ACE's own spelling. ACE_isUnconscious is a literal legacy name, defined
    // as VAR_UNCON in medical_engine/script_macros_medical.hpp; the captives pair are
    // generated from "#define COMPONENT captives" so they are lowercase. Read through
    // getVariable with a default, so this costs nothing with no ACE loaded. lifeState is
    // the engine's own view and also covers BIS revive.
    ALiVE_fnc_advciv_isRestrained = {
        params [["_unit", objNull]];
        if (isNull _unit) exitWith { false };
        if (lifeState _unit isEqualTo "INCAPACITATED") exitWith { true };
        if (_unit getVariable ["ACE_isUnconscious", false]) exitWith { true };
        if (_unit getVariable ["ace_captives_isHandcuffed", false]) exitWith { true };
        if (_unit getVariable ["ace_captives_isSurrendering", false]) exitWith { true };
        // CQB Interactions' own surrender and arrest, which use no ACE state when ACE isn't loaded
        if (_unit getVariable ["CBQ_Interactions_JustSurrender", false] || {_unit getVariable ["CQB_IsArrested", false]}) exitWith { true };
        false
    };
    publicVariable "ALiVE_fnc_advciv_isRestrained";

    ALiVE_fnc_advciv_isValidCiv = {
        params [["_unit", objNull]];
        if (isNull _unit) exitWith { false };
        if (!alive _unit) exitWith { false };
        if (isPlayer _unit) exitWith { false };
        if (side _unit != civilian) exitWith { false };
        if ([_unit] call ALiVE_fnc_advciv_isMissionCritical) exitWith { false };
        true
    };
    publicVariable "ALiVE_fnc_advciv_isValidCiv";

    // ----------------------------------------------------------------
    //  Voice line arrays
    // ----------------------------------------------------------------
    // only sounds whose files ship: the shouted lines' files were never committed (see fnc_advciv_init.sqf)
    ALiVE_advciv_voiceLines_panic  = [];
    publicVariable "ALiVE_advciv_voiceLines_panic";

    // and none at all with Disable Civilian Cries on (#1284)
    ALiVE_advciv_voiceLines_hit    = [["ALiVE_advciv_crying"], []] select _disableCries;
    publicVariable "ALiVE_advciv_voiceLines_hit";

    ALiVE_advciv_voiceLines_hiding = [["ALiVE_advciv_crying"], []] select _disableCries;
    publicVariable "ALiVE_advciv_voiceLines_hiding";

    ["ALiVE Advanced Civilians - Module parameters loaded. Enabled: %1", _advciv_enabled] call ALIVE_fnc_dump;

    // loaded, not just started: the handler sets the flag false while it loads, and the item lists
    // below come from that load (read too soon, they were undefined and the civilian menu never opened)
    waitUntil {missionNamespace getVariable ["ALiVE_STATIC_DATA_LOADED", false]};

    // Players' machines read the insurgent factions after waiting for waterItems below, so share them first.
    // A mission saved in Eden between April and December 2026 holds an expression for insurgentFaction that kept
    // it on the server (Eden saves the expression into mission.sqm, so fixing the module's config only helps
    // missions saved again), and players read it as empty.
    _logic setVariable ["insurgentFaction", _logic getVariable ["insurgentFaction", []], true];
    _logic setVariable ["insurgentFactionManual", _logic getVariable ["insurgentFactionManual", ""], true];

    _logic setVariable ["waterItems", ALiVE_CivPop_Interaction_WaterItems + _customWaterItems, true];
    _logic setVariable ["rationItems", ALiVE_CivPop_Interaction_RationItems + _customRationItems, true];

//Check if a SYS Profile Module is available
    private _errorMessage = "No Virtual AI system module was found! Please use this module in your mission! %1 %2";
    private _error1 = "";
    private _error2 = ""; //defaults

    if !([QMOD(sys_profile)] call ALiVE_fnc_isModuleAvailable) exitwith {
        [_errorMessage,_error1,_error2] call ALIVE_fnc_dumpMPH;
    };

    if !([QMOD(amb_civ_population)] call ALiVE_fnc_isModuleAvailable) then {
        ["WARNING: Civilian Placement module not placed!"] call ALiVE_fnc_DumpR;
    };

    ALIVE_civilianHostility = [] call ALIVE_fnc_hashCreate;
    [ALIVE_civilianHostility, "WEST", _hostilityWest] call ALIVE_fnc_hashSet;
    [ALIVE_civilianHostility, "EAST", _hostilityEast] call ALIVE_fnc_hashSet;
    [ALIVE_civilianHostility, "GUER", _hostilityIndep] call ALIVE_fnc_hashSet;
    // where each town starts (the clusters copy it) and the insurgency's baseline; sent to players as before
    publicVariable "ALIVE_civilianHostility";
    ALIVE_civilianHostilityFloor = [] call ALIVE_fnc_hashCreate;
    [ALIVE_civilianHostilityFloor, "WEST", _hostilityFloorWest] call ALIVE_fnc_hashSet;
    [ALIVE_civilianHostilityFloor, "EAST", _hostilityFloorEast] call ALIVE_fnc_hashSet;
    [ALIVE_civilianHostilityFloor, "GUER", _hostilityFloorIndep] call ALIVE_fnc_hashSet;
    // Players' machines floor the dialog's hostility indicator, the ACE menu tiers, the
    // approach gesture, the reaction to a raised weapon, Gather Intel and the vehicle
    // stop at their side's figure here, so they need a copy; on a dedicated server they
    // otherwise read 0 whatever the mission sets. A player who joins later gets it as well.
    publicVariable "ALIVE_civilianHostilityFloor";

    ALIVE_civilianPopulationSystem = [nil, "create"] call ALIVE_fnc_civilianPopulationSystem;
    [ALIVE_civilianPopulationSystem, "init"] call ALIVE_fnc_civilianPopulationSystem;
    [ALIVE_civilianPopulationSystem, "debug", _debug] call ALIVE_fnc_civilianPopulationSystem;
    [ALIVE_civilianPopulationSystem, "spawnRadius", _spawnRadius] call ALIVE_fnc_civilianPopulationSystem;
    [ALIVE_civilianPopulationSystem, "spawnTypeJetRadius", _spawnTypeJetRadius] call ALIVE_fnc_civilianPopulationSystem;
    [ALIVE_civilianPopulationSystem, "spawnTypeHeliRadius", _spawnTypeHeliRadius] call ALIVE_fnc_civilianPopulationSystem;
    [ALIVE_civilianPopulationSystem, "spawnRadiusUAV", _spawnRadiusUAV] call ALIVE_fnc_civilianPopulationSystem;
    [ALIVE_civilianPopulationSystem, "activeLimiter", _activeLimiter] call ALIVE_fnc_civilianPopulationSystem;
    [ALIVE_civilianPopulationSystem, "ambientCivilianRoles", _ambientCivilianRoles] call ALIVE_fnc_civilianPopulationSystem;
    [ALIVE_civilianPopulationSystem, "ambientCrowdSpawn", _ambientCrowdSpawn] call ALIVE_fnc_civilianPopulationSystem;
    [ALIVE_civilianPopulationSystem, "ambientCrowdDensity", _ambientCrowdDensity] call ALIVE_fnc_civilianPopulationSystem;
    [ALIVE_civilianPopulationSystem, "ambientCrowdLimit", _ambientCrowdLimit] call ALIVE_fnc_civilianPopulationSystem;
    [ALIVE_civilianPopulationSystem, "ambientCrowdFaction", _ambientCrowdFaction] call ALIVE_fnc_civilianPopulationSystem;

    if (count _ambientCivilianRoles == 0) then {GVAR(ROLES_DISABLED) = true} else {GVAR(ROLES_DISABLED) = false};
    PublicVariable QGVAR(ROLES_DISABLED);
    // The role list, so a player can ask where to find the town's senior one (its first entry).
    GVAR(ROLES) = _ambientCivilianRoles;
    publicVariable QGVAR(ROLES);

    _logic setVariable ["handler",ALIVE_civilianPopulationSystem];

    PublicVariable QMOD(amb_civ_population);

    [ALIVE_civilianPopulationSystem,"start"] call ALIVE_fnc_civilianPopulationSystem;

    // Town tasks read the Humanitarian Items (a task asking for them is left out) and the roles, both set above.
    if (_civTasksEnabled) then { ["init"] call ALiVE_fnc_civTask };

    // Broadcast the module logic so JIP / late-join clients can rebuild the civilian
    // interaction handler -- it's only built during the one-shot module-init pass on
    // machines present at mission start. The client fallback in XEH_postInit reads this. (#937)
    ALiVE_CivInteract_Logic = _logic;
    publicVariable "ALiVE_CivInteract_Logic";

};

[_logic] call ALiVE_fnc_civInteractInit;

[_logic, false, _moduleID] call ALIVE_fnc_dumpModuleInit;
