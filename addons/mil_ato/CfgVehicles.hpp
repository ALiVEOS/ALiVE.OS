class CfgSFX
{
    class AirRaidSiren
    {
        Alarm_BLUFOR[] = {"A3\Sounds_F\sfx\alarm_blufor",1,1,800,1,0,0,0};
        empty[] = {"", 0, 0, 0, 0, 0, 0, 0};
        name = "Air Raid Siren";
        sounds[] = {"Alarm_BLUFOR"};
    };
};
class CfgVehicles
{
    class Logic;
    class Module_F : Logic
    {
        class AttributesBase
        {
            class Edit;
            class Combo;
            class ModuleDescription;
        };
    };
    class ModuleAliveBase : Module_F
    {
        class AttributesBase : AttributesBase
        {
            class ALiVE_ModuleSubTitle;
        };
        class ModuleDescription;
    };
    class ADDON : ModuleAliveBase
    {
        scope = 2;
        displayName = "$STR_ALIVE_ATO";
        function = "ALIVE_fnc_ATOInit";
        author = MODULE_AUTHOR;
        functionPriority = 190;
        isGlobal = 1;
        icon = "x\alive\addons\mil_ato\icon_mil_ATO.paa";
        picture = "x\alive\addons\mil_ato\icon_mil_ATO.paa";
        class Attributes : AttributesBase
        {
                // ---- General --------------------------------------------------------
                class HDR_GENERAL : ALiVE_ModuleSubTitle { property = "ALiVE_mil_ato_HDR_GENERAL"; displayName = "$STR_ALIVE_HDR_GENERAL"; };
                class debug : Combo
                {
                        property = "ALiVE_mil_ato_debug";
                        displayName = "$STR_ALIVE_ATO_DEBUG";
                        tooltip = "$STR_ALIVE_ATO_DEBUG_COMMENT";
                        defaultValue = """false""";
                        class Values
                        {
                            class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; };
                            class No { name = "$STR_ALIVE_OPT_NO"; value = false; default = 1; };
                        };
                };
                class persistent : Combo
                {
                        property = "ALiVE_mil_ato_persistent";
                        displayName = "$STR_ALIVE_ATO_PERSISTENT";
                        tooltip = "$STR_ALIVE_ATO_PERSISTENT_COMMENT";
                        defaultValue = """false""";
                        class Values
                        {
                            class No { name = "$STR_ALIVE_OPT_NO"; value = false; default = 1; };
                            class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; };
                        };
                };
                // Shared ALiVE_FactionChoice dropdown - see addons/main/CfgVehicles.hpp.
                class faction
                {
                        property     = "ALiVE_mil_ato_faction";
                        displayName  = "$STR_ALIVE_ATO_FACTION";
                        tooltip      = "$STR_ALIVE_ATO_FACTION_COMMENT";
                        control      = "ALiVE_FactionChoice_Military";
                        typeName     = "STRING";
                        expression   = "_this setVariable ['faction', _value];";
                        defaultValue = """OPF_F""";
                };
                // ---- Air Operations ------------------------------------------------
                class HDR_OPS : ALiVE_ModuleSubTitle { property = "ALiVE_mil_ato_HDR_OPS"; displayName = "$STR_ALIVE_HDR_AIR_OPERATIONS"; };
                // Multi-select picker rather than a free-text array. The old Edit
                // asked the mission maker to hand-type ['CAP','DCA',...]; a typo
                // silently disabled a mission type with no feedback, and the bare
                // acronyms explained nothing. Stored as CSV of the same tokens.
                //
                // OCA is included: it is fully implemented and the AI commander
                // raises it against enemy airfields, but it was missing from the
                // old default, so Editor-placed modules dropped those requests
                // without a word. AS is absent - it has no implementation at all.
                class types
                {
                        property     = "ALiVE_mil_ato_types";
                        displayName  = "$STR_ALIVE_ATO_TYPES";
                        tooltip      = "$STR_ALIVE_ATO_TYPES_COMMENT";
                        control      = "ALiVE_ATOTypeChoiceMulti";
                        typeName     = "STRING";
                        expression   = "_this setVariable ['types', _value];";
                        defaultValue = """CAP,DCA,SEAD,CAS,Strike,Recce,OCA""";
                };
                class airspace : Edit
                {
                        property = "ALiVE_mil_ato_airspace";
                        displayName = "$STR_ALIVE_ATO_AIRSPACE";
                        tooltip = "$STR_ALIVE_ATO_AIRSPACE_COMMENT";
                        defaultValue = """""";
                };
                class airspaceBlacklist : Edit
                {
                        property = "ALiVE_mil_ato_airspaceBlacklist";
                        displayName = "$STR_ALIVE_ATO_AIRSPACE_BLACKLIST";
                        tooltip = "$STR_ALIVE_ATO_AIRSPACE_BLACKLIST_COMMENT";
                        defaultValue = """""";
                };
                class extraHelipads : Edit
                {
                        property = "ALiVE_mil_ato_extraHelipads";
                        displayName = "$STR_ALIVE_ATO_EXTRA_HELIPADS";
                        tooltip = "$STR_ALIVE_ATO_EXTRA_HELIPADS_COMMENT";
                        defaultValue = """""";
                };
                // Tempo controls. All blank by default and blank means "as before",
                // so an untouched mission is byte-identical in behaviour.
                class sortieDuration : Edit
                {
                        property = "ALiVE_mil_ato_sortieDuration";
                        displayName = "$STR_ALIVE_ATO_SORTIE_DURATION";
                        tooltip = "$STR_ALIVE_ATO_SORTIE_DURATION_COMMENT";
                        defaultValue = """""";
                };
                class minAssetsForOffensive : Edit
                {
                        property = "ALiVE_mil_ato_minAssetsForOffensive";
                        displayName = "$STR_ALIVE_ATO_MIN_ASSETS";
                        tooltip = "$STR_ALIVE_ATO_MIN_ASSETS_COMMENT";
                        defaultValue = """""";
                };
                class maxConcurrentSorties : Edit
                {
                        property = "ALiVE_mil_ato_maxConcurrentSorties";
                        displayName = "$STR_ALIVE_ATO_MAX_CONCURRENT_SORTIES";
                        tooltip = "$STR_ALIVE_ATO_MAX_CONCURRENT_SORTIES_COMMENT";
                        defaultValue = """""";
                };
                // Civilians near a building struck with no laser on it (#1335). Friendly troops always hold such a
                // strike back, at 150 m.
                class strikesWaitForCivilians : Combo
                {
                        property = "ALiVE_mil_ato_strikesWaitForCivilians";
                        displayName = "$STR_ALIVE_ATO_STRIKES_WAIT_CIVILIANS";
                        tooltip = "$STR_ALIVE_ATO_STRIKES_WAIT_CIVILIANS_COMMENT";
                        defaultValue = """true""";
                        class Values
                        {
                            class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; default = 1; };
                            class No { name = "$STR_ALIVE_OPT_NO"; value = false; };
                        };
                };
                class strikeCivilianDistance : Edit
                {
                        property = "ALiVE_mil_ato_strikeCivilianDistance";
                        displayName = "$STR_ALIVE_ATO_STRIKE_CIVILIAN_DISTANCE";
                        tooltip = "$STR_ALIVE_ATO_STRIKE_CIVILIAN_DISTANCE_COMMENT";
                        defaultValue = """150""";
                };

                class HDR_BASE : ALiVE_ModuleSubTitle { property = "ALiVE_mil_ato_HDR_BASE"; displayName = "$STR_ALIVE_HDR_AIR_BASE"; };
                class createHQ : Combo
                {
                        property = "ALiVE_mil_ato_createHQ";
                        displayName = "$STR_ALIVE_ATO_CREATE_HQ";
                        tooltip = "$STR_ALIVE_ATO_CREATE_HQ_COMMENT";
                        defaultValue = """true""";
                        class Values
                        {
                            class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; default = 1; };
                            class No { name = "$STR_ALIVE_OPT_NO"; value = false; };
                        };
                };
                class placeAir : Combo
                {
                        property = "ALiVE_mil_ato_placeAir";
                        displayName = "$STR_ALIVE_ATO_PLACE_AIR";
                        tooltip = "$STR_ALIVE_ATO_PLACE_AIR_COMMENT";
                        defaultValue = """false""";
                        class Values
                        {
                            class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; };
                            class No { name = "$STR_ALIVE_OPT_NO"; value = false; default = 1; };
                        };
                };
                // Defaults to Yes. Ground forces are reinforced through the Logistics
                // Commander as a matter of course, so air was the only arm that could
                // only ever shrink - every loss permanent, and a commander with nothing
                // left refuses every request for the rest of the mission. A default that
                // steers long campaigns toward that dead end is the wrong one.
                class Resupply : Combo
                {
                        property = "ALiVE_mil_ato_Resupply";
                        displayName = "$STR_ALIVE_ATO_RESUPPLY";
                        tooltip = "$STR_ALIVE_ATO_RESUPPLY_COMMENT";
                        defaultValue = """true""";
                        class Values
                        {
                            class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; default = 1; };
                            class No { name = "$STR_ALIVE_OPT_NO"; value = false; };
                        };
                };
                // Defaults to Yes, as it always was. No services a landed aircraft
                // where it stands at once, with no truck driving out to it.
                class showSupportTrucks : Combo
                {
                        property = "ALiVE_mil_ato_showSupportTrucks";
                        displayName = "$STR_ALIVE_ATO_SHOW_SUPPORT_TRUCKS";
                        tooltip = "$STR_ALIVE_ATO_SHOW_SUPPORT_TRUCKS_COMMENT";
                        defaultValue = """true""";
                        class Values
                        {
                            class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; default = 1; };
                            class No { name = "$STR_ALIVE_OPT_NO"; value = false; };
                        };
                };

                class HDR_AIRCRAFT : ALiVE_ModuleSubTitle { property = "ALiVE_mil_ato_HDR_AIRCRAFT"; displayName = "$STR_ALIVE_HDR_AIRCRAFT_AND_DRONES"; };
                // Which aircraft this commander may place (#953): the faction's own list often holds
                // aircraft a mission maker doesn't want, or misses ones they do.
                class aircraftWhitelist : Edit
                {
                        property     = "ALiVE_mil_ato_aircraftWhitelist";
                        displayName  = "$STR_ALIVE_ATO_AIRCRAFT_WHITELIST";
                        tooltip      = "$STR_ALIVE_ATO_AIRCRAFT_WHITELIST_COMMENT";
                        typeName     = "STRING";
                        expression   = "_this setVariable ['aircraftWhitelist', _value];";
                        defaultValue = """""";
                };
                class aircraftBlacklist : Edit
                {
                        property     = "ALiVE_mil_ato_aircraftBlacklist";
                        displayName  = "$STR_ALIVE_ATO_AIRCRAFT_BLACKLIST";
                        tooltip      = "$STR_ALIVE_ATO_AIRCRAFT_BLACKLIST_COMMENT";
                        typeName     = "STRING";
                        expression   = "_this setVariable ['aircraftBlacklist', _value];";
                        defaultValue = """""";
                };
                // Override for factions that catalogue no drones of their own, which is
                // common regardless of what the mod itself ships. Same shape as the
                // artillery module's custom type field.
                class droneTypes
                {
                        property     = "ALiVE_mil_ato_droneTypes";
                        displayName  = "$STR_ALIVE_ATO_DRONE_TYPES";
                        tooltip      = "$STR_ALIVE_ATO_DRONE_TYPES_COMMENT";
                        control      = "ALiVE_DroneChoiceMulti";
                        typeName     = "STRING";
                        expression   = "_this setVariable ['droneTypes', _value];";
                        defaultValue = """""";
                };
                // Separate from Place Air Assets on purpose: a drone needs no aircrew,
                // so an air component can consist of drones alone, and that should not
                // depend on whether crewed aircraft were wanted too.
                class placeDrones : Combo
                {
                        property = "ALiVE_mil_ato_placeDrones";
                        displayName = "$STR_ALIVE_ATO_PLACE_DRONES";
                        tooltip = "$STR_ALIVE_ATO_PLACE_DRONES_COMMENT";
                        defaultValue = """false""";
                        class Values
                        {
                            class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; };
                            class No { name = "$STR_ALIVE_OPT_NO"; value = false; default = 1; };
                        };
                };
                // Defaults to Yes - the module has flown drones for years and carries
                // dedicated handling for their lack of a crew. The setting exists so a
                // mission maker can say no, which was not previously possible.
                class useUAVs : Combo
                {
                        property = "ALiVE_mil_ato_useUAVs";
                        displayName = "$STR_ALIVE_ATO_USE_UAVS";
                        tooltip = "$STR_ALIVE_ATO_USE_UAVS_COMMENT";
                        defaultValue = """true""";
                        class Values
                        {
                            class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; default = 1; };
                            class No { name = "$STR_ALIVE_OPT_NO"; value = false; };
                        };
                };
                // ---- Player interaction ------------------------------------------------
                class HDR_PLAYERS : ALiVE_ModuleSubTitle { property = "ALiVE_mil_ato_HDR_PLAYERS"; displayName = "$STR_ALIVE_HDR_PLAYER_INTERACTION"; };
                class generateTasks : Combo
                {
                        property = "ALiVE_mil_ato_generateTasks";
                        displayName = "$STR_ALIVE_ATO_GENERATE_TASKS";
                        tooltip = "$STR_ALIVE_ATO_GENERATE_TASKS_COMMENT";
                        defaultValue = """false""";
                        class Values
                        {
                            class No { name = "$STR_ALIVE_OPT_NO"; value = false; default = 1; };
                            class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; };
                        };
                };
                class generateSEADTasks : Combo
                {
                        property = "ALiVE_mil_ato_generateSEADTasks";
                        displayName = "$STR_ALIVE_ATO_GENERATE_SEADTASKS";
                        tooltip = "$STR_ALIVE_ATO_GENERATE_SEADTASKS_COMMENT";
                        defaultValue = """false""";
                        class Values
                        {
                            class No { name = "$STR_ALIVE_OPT_NO"; value = false; default = 1; };
                            class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; };
                        };
                };
                // Whether this commander's own SEAD jets leave alone a site players have a task for (A. Ares on Discord, 23 Oct)
                class holdSitesForPlayers : Combo
                {
                        property = "ALiVE_mil_ato_holdSitesForPlayers";
                        displayName = "$STR_ALIVE_ATO_HOLD_SITES";
                        tooltip = "$STR_ALIVE_ATO_HOLD_SITES_COMMENT";
                        defaultValue = """true""";
                        class Values
                        {
                            class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; default = 1; };
                            class No { name = "$STR_ALIVE_OPT_NO"; value = false; };
                        };
                };
                class broadcastOnRadio : Combo
                {
                        property = "ALiVE_mil_ato_broadcastOnRadio";
                        displayName = "$STR_ALIVE_ATO_BROADCASTONRADIO";
                        tooltip = "$STR_ALIVE_ATO_BROADCASTONRADIO_COMMENT";
                        defaultValue = """true""";
                        class Values
                        {
                            class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; default = 1; };
                            class No { name = "$STR_ALIVE_OPT_NO"; value = false; };
                        };
                };
                // Defaults to Yes, as it always was. No locks this commander's aircraft
                // to players only: AI crews are not affected.
                class playersCanUseAircraft : Combo
                {
                        property = "ALiVE_mil_ato_playersCanUseAircraft";
                        displayName = "$STR_ALIVE_ATO_PLAYERS_CAN_USE";
                        tooltip = "$STR_ALIVE_ATO_PLAYERS_CAN_USE_COMMENT";
                        defaultValue = """true""";
                        class Values
                        {
                            class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; default = 1; };
                            class No { name = "$STR_ALIVE_OPT_NO"; value = false; };
                        };
                };
                // Blank by default, and blank keeps the profile system's own figure.
                // #1093 (Javen99 for Will501, 21 Oct): the AI Commander's own CAS requests are turned
                // down while a friendly player is this close to the target, so stealth play and a
                // player's own JTAC aren't interrupted. Player requests always go through. Off keeps
                // the old behaviour.
                class casPlayerClear : Combo
                {
                        property = "ALiVE_mil_ato_casPlayerClear";
                        displayName = "$STR_ALIVE_ATO_CAS_PLAYER_CLEAR";
                        tooltip = "$STR_ALIVE_ATO_CAS_PLAYER_CLEAR_COMMENT";
                        defaultValue = """0""";
                        class Values
                        {
                            class off { name = "$STR_ALIVE_ATO_CAS_PLAYER_CLEAR_OFF"; value = 0; default = 1; };
                            class m500 { name = "500 m"; value = 500; };
                            class m1000 { name = "1 km"; value = 1000; };
                            class m2000 { name = "2 km"; value = 2000; };
                            class m5000 { name = "5 km"; value = 5000; };
                        };
                };
                class returnToATOAfter : Edit
                {
                        property = "ALiVE_mil_ato_returnToATOAfter";
                        displayName = "$STR_ALIVE_ATO_RETURN_AFTER";
                        tooltip = "$STR_ALIVE_ATO_RETURN_AFTER_COMMENT";
                        defaultValue = """""";
                        typeName = "STRING";
                };
                // ---- Objective Objects (#875) ---------------------------------------
                class HDR_OBJECTIVES : ALiVE_ModuleSubTitle { property = "ALiVE_mil_ato_HDR_OBJECTIVES"; displayName = "$STR_ALIVE_OBJECTIVE_HDR"; };
                // Airfield radar arrays are a strong thematic fit for ATO.
                // AA-style triplet: count Edit + behaviour Combo + picker.
                class objectiveObjectsCount : Edit
                {
                        property     = "ALiVE_mil_ato_objectiveObjectsCount";
                        displayName  = "$STR_ALIVE_OBJECTIVE_OBJECTS_COUNT";
                        tooltip      = "$STR_ALIVE_OBJECTIVE_OBJECTS_COUNT_COMMENT";
                        defaultValue = """0""";
                };
                class objectiveObjectsChance : Edit
                {
                        property     = "ALiVE_mil_ato_objectiveObjectsChance";
                        displayName  = "$STR_ALIVE_OBJECTIVE_OBJECTS_CHANCE";
                        tooltip      = "$STR_ALIVE_OBJECTIVE_OBJECTS_CHANCE_COMMENT";
                        defaultValue = """100""";
                };
                class objectiveObjectsBehaviour : Combo
                {
                        property     = "ALiVE_mil_ato_objectiveObjectsBehaviour";
                        displayName  = "$STR_ALIVE_OBJECTIVE_OBJECTS_BEHAVIOUR";
                        tooltip      = "$STR_ALIVE_OBJECTIVE_OBJECTS_BEHAVIOUR_COMMENT";
                        defaultValue = """dispersed""";
                        class Values
                        {
                            class CLUSTERED { name = "$STR_ALIVE_OBJECTIVE_OBJECTS_BEHAVIOUR_CLUSTERED"; value = "clustered"; };
                            class DISPERSED { name = "$STR_ALIVE_OBJECTIVE_OBJECTS_BEHAVIOUR_DISPERSED"; value = "dispersed"; default = 1; };
                            class PERIMETER { name = "$STR_ALIVE_OBJECTIVE_OBJECTS_BEHAVIOUR_PERIMETER"; value = "perimeter"; };
                        };
                };
                class objectiveObjects
                {
                        property     = "ALiVE_mil_ato_objectiveObjects";
                        displayName  = "$STR_ALIVE_OBJECTIVE_OBJECTS";
                        tooltip      = "$STR_ALIVE_OBJECTIVE_OBJECTS_COMMENT";
                        control      = "ALiVE_ObjectiveObjectChoice";
                        typeName     = "STRING";
                        expression   = "_this setVariable ['objectiveObjects', _value];";
                        defaultValue = """""";
                };
                // ---- Advanced airfield overrides -----------------------------------
                // Rarely needed. ALiVE already detects real runways and taxiways by itself
                // (see ALiVE_fnc_getAirfieldGeometry); these exist only for terrains where
                // that detection falls short. They feed composition and parking exclusion -
                // they do NOT decide where aircraft take off and land.
                class HDR_RUNWAY : ALiVE_ModuleSubTitle { property = "ALiVE_mil_ato_HDR_RUNWAY"; displayName = "$STR_ALIVE_HDR_ADVANCED_AIRFIELD_OVERRIDES"; };
                class ingressMarker : Edit
                {
                        property = "ALiVE_mil_ato_ingressMarker";
                        displayName = "$STR_ALIVE_ATO_INGRESSMARKER";
                        tooltip = "$STR_ALIVE_ATO_INGRESSMARKER_COMMENT";
                        defaultValue = """""";
                };
                // fly from the Ingress Marker even when an airfield is found (ren, 1 Nov)
                class ingressAlways : Combo
                {
                        property = "ALiVE_mil_ato_ingressAlways";
                        displayName = "$STR_ALIVE_ATO_INGRESSALWAYS";
                        tooltip = "$STR_ALIVE_ATO_INGRESSALWAYS_COMMENT";
                        defaultValue = """false""";
                        class Values
                        {
                            class No { name = "$STR_ALIVE_OPT_NO"; value = false; default = 1; };
                            class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; };
                        };
                };
                // move the marker fleet onto the airfield once the side takes it (#961)
                class ingressMoveToField : Combo
                {
                        property = "ALiVE_mil_ato_ingressMoveToField";
                        displayName = "$STR_ALIVE_ATO_INGRESSMOVETOFIELD";
                        tooltip = "$STR_ALIVE_ATO_INGRESSMOVETOFIELD_COMMENT";
                        defaultValue = """false""";
                        class Values
                        {
                            class No { name = "$STR_ALIVE_OPT_NO"; value = false; default = 1; };
                            class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; };
                        };
                };
                class virtualSlots : Edit
                {
                        property = "ALiVE_mil_ato_virtualSlots";
                        displayName = "$STR_ALIVE_ATO_VIRTUALSLOTS";
                        tooltip = "$STR_ALIVE_ATO_VIRTUALSLOTS_COMMENT";
                        defaultValue = """6""";
                };
                // named slots: a class list per Ingress Aircraft slot, ";" between slots, "," between classes
                class virtualSlotTypes : Edit
                {
                        property = "ALiVE_mil_ato_virtualSlotTypes";
                        displayName = "$STR_ALIVE_ATO_VIRTUALSLOTTYPES";
                        tooltip = "$STR_ALIVE_ATO_VIRTUALSLOTTYPES_COMMENT";
                        defaultValue = """""";
                };
                class runwaystartpos : Edit
                {
                        property = "ALiVE_mil_ato_runwaystartpos";
                        displayName = "$STR_ALIVE_ATO_RUNWAYSTARTPOS";
                        tooltip = "$STR_ALIVE_ATO_RUNWAYSTARTPOS_COMMENT";
                        defaultValue = """""";
                };
                class runwayendpos : Edit
                {
                        property = "ALiVE_mil_ato_runwayendpos";
                        displayName = "$STR_ALIVE_ATO_RUNWAYENDPOS";
                        tooltip = "$STR_ALIVE_ATO_RUNWAYENDPOS_COMMENT";
                        defaultValue = """""";
                };
                class runwaywidth : Edit
                {
                        property = "ALiVE_mil_ato_runwaywidth";
                        displayName = "$STR_ALIVE_ATO_RUNWAYWIDTH";
                        tooltip = "$STR_ALIVE_ATO_RUNWAYWIDTH_COMMENT";
                        defaultValue = """""";
                };
                class ModuleDescription : ModuleDescription {};
        };
        class ModuleDescription
        {
            description[] = {"$STR_ALIVE_ATO_COMMENT","","$STR_ALIVE_ATO_USAGE"};
            sync[] = {"ALiVE_mil_OPCOM","ALiVE_sys_factioncompiler"};
            class ALiVE_mil_OPCOM
            {
                description[] = {"$STR_ALIVE_OPCOM_COMMENT","","$STR_ALIVE_OPCOM_USAGE"};
                position = 1; direction = 0; optional = 1; duplicate = 1;
            };
            class ALiVE_sys_factioncompiler
            {
                description[] = {"Custom Faction Compiler module."};
                position = 0; direction = 0; optional = 1; duplicate = 0;
            };
        };
    };
    class StaticMGWeapon;
    class AAA_System_01_base_F : StaticMGWeapon { class textureSources { class Sand { factions[] = {"BLU_F","OPF_F"}; }; }; };
    class B_AAA_System_01_F : AAA_System_01_base_F { class EventHandlers; };
    class O_AAA_System_01_F : B_AAA_System_01_F
    {
        class EventHandlers: EventHandlers { init = "if (local (_this select 0)) then {[(_this select 0), """", false, false] call bis_fnc_initVehicle;};"; };
        crew = "O_UAV_AI"; faction = "OPF_F"; side = 0; typicalCargo[] = {"O_UAV_AI"}; textureList[] = {"Sand",1};
    };
    class SAM_System_01_base_F : StaticMGWeapon { class textureSources { class Sand { factions[] = {"BLU_F","OPF_F"}; }; }; };
    class SAM_System_02_base_F : StaticMGWeapon { class textureSources { class Sand { factions[] = {"BLU_F","OPF_F"}; }; }; };
    class B_SAM_System_01_F : SAM_System_01_base_F { class EventHandlers; };
    class O_SAM_System_01_F : B_SAM_System_01_F
    {
        class EventHandlers: EventHandlers { init = "if (local (_this select 0)) then {[(_this select 0), """", false, false] call bis_fnc_initVehicle;};"; };
        crew = "O_UAV_AI"; faction = "OPF_F"; side = 0; typicalCargo[] = {"O_UAV_AI"}; textureList[] = {"Sand",1};
    };
    class B_SAM_System_02_F : SAM_System_02_base_F { class EventHandlers; };
    class O_SAM_System_02_F : B_SAM_System_02_F
    {
        class EventHandlers: EventHandlers { init = "if (local (_this select 0)) then {[(_this select 0), """", false, false] call bis_fnc_initVehicle;};"; };
        crew = "O_UAV_AI"; faction = "OPF_F"; side = 0; typicalCargo[] = {"O_UAV_AI"}; textureList[] = {"Sand",1};
    };
    class Sound;
    class Sound_AirRaidSiren : Sound { author = "ALiVE Team"; displayName = "$STR_ALIVE_NAME_AIR_RAID_SIREN"; scope = 2; sound = "AirRaidSiren"; };
};
