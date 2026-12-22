class CfgVehicles {
    class Logic;
    class Module_F : Logic
    {
        class AttributesBase { class Edit; class Combo; class ModuleDescription; };
    };
    class ModuleAliveBase : Module_F
    {
        class AttributesBase : AttributesBase { class ALiVE_ModuleSubTitle; class ALiVE_EditMultilineSQF; };
        class ModuleDescription;
    };
    class ADDON : ModuleAliveBase
    {
        scope = 2;
        displayName = "$STR_ALIVE_CIV_POP";
        function = "ALIVE_fnc_civilianPopulationSystemInit";
        author = MODULE_AUTHOR;
        functionPriority = 70;
        isGlobal = 2;
        icon = "x\alive\addons\amb_civ_population\icon_civ_pop.paa";
        picture = "x\alive\addons\amb_civ_population\icon_civ_pop.paa";
        class Attributes : AttributesBase
        {
            // ---- General -----------------------------------------------------
            class HDR_GENERAL : ALiVE_ModuleSubTitle { property = "ALiVE_amb_civ_population_HDR_GENERAL"; displayName = "$STR_ALIVE_HDR_GENERAL"; };
            class debug : Combo { property = "ALiVE_amb_civ_population_debug"; displayName = "$STR_ALIVE_CIV_POP_DEBUG"; tooltip = "$STR_ALIVE_CIV_POP_DEBUG_COMMENT"; defaultValue = """false"""; class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=true;}; class No{name="$STR_ALIVE_OPT_NO";value=false;default=1;}; }; };
            class spawnRadius : Edit { property = "ALiVE_amb_civ_population_spawnRadius"; displayName = "$STR_ALIVE_CIV_POP_SPAWN_RADIUS"; tooltip = "$STR_ALIVE_CIV_POP_SPAWN_RADIUS_COMMENT"; defaultValue = """1500"""; };
            class spawnTypeHeliRadius : Edit { property = "ALiVE_amb_civ_population_spawnTypeHeliRadius"; displayName = "$STR_ALIVE_CIV_POP_SPAWN_HELI_RADIUS"; tooltip = "$STR_ALIVE_CIV_POP_SPAWN_HELI_RADIUS_COMMENT"; defaultValue = """1500"""; };
            class spawnTypeJetRadius : Edit { property = "ALiVE_amb_civ_population_spawnTypeJetRadius"; displayName = "$STR_ALIVE_CIV_POP_SPAWN_JET_RADIUS"; tooltip = "$STR_ALIVE_CIV_POP_SPAWN_JET_RADIUS_COMMENT"; defaultValue = """0"""; };
            class spawnRadiusUAV : Edit { property = "ALiVE_amb_civ_population_spawnRadiusUAV"; displayName = "$STR_ALIVE_CIV_POP_SPAWN_UAV_RADIUS"; tooltip = "$STR_ALIVE_CIV_POP_SPAWN_UAV_RADIUS_COMMENT"; defaultValue = """-1"""; };
            class activeLimiter : Edit { property = "ALiVE_amb_civ_population_activeLimiter"; displayName = "$STR_ALIVE_CIV_POP_ACTIVE_LIMITER"; tooltip = "$STR_ALIVE_CIV_POP_ACTIVE_LIMITER_COMMENT"; defaultValue = """30"""; };

            // ---- Hostility ---------------------------------------------------
            class HDR_HOSTILITY : ALiVE_ModuleSubTitle { property = "ALiVE_amb_civ_population_HDR_HOSTILITY"; displayName = "$STR_ALIVE_HDR_CIVILIAN_HOSTILITY"; };
            class hostilityWest : Combo { property = "ALiVE_amb_civ_population_hostilityWest"; displayName = "$STR_ALIVE_CIV_POP_HOSTILITY_WEST"; tooltip = "$STR_ALIVE_CIV_POP_HOSTILITY_WEST_COMMENT"; defaultValue = """0"""; class Values { class LOW{name="$STR_ALIVE_CIV_POP_HOSTILITY_WEST_LOW";value="0";default=1;}; class MEDIUM{name="$STR_ALIVE_CIV_POP_HOSTILITY_WEST_MEDIUM";value="30";}; class HIGH{name="$STR_ALIVE_CIV_POP_HOSTILITY_WEST_HIGH";value="60";}; class EXTREME{name="$STR_ALIVE_CIV_POP_HOSTILITY_WEST_EXTREME";value="130";}; }; };
            class hostilityEast : Combo { property = "ALiVE_amb_civ_population_hostilityEast"; displayName = "$STR_ALIVE_CIV_POP_HOSTILITY_EAST"; tooltip = "$STR_ALIVE_CIV_POP_HOSTILITY_EAST_COMMENT"; defaultValue = """0"""; class Values { class LOW{name="$STR_ALIVE_CIV_POP_HOSTILITY_EAST_LOW";value="0";default=1;}; class MEDIUM{name="$STR_ALIVE_CIV_POP_HOSTILITY_EAST_MEDIUM";value="30";}; class HIGH{name="$STR_ALIVE_CIV_POP_HOSTILITY_EAST_HIGH";value="60";}; class EXTREME{name="$STR_ALIVE_CIV_POP_HOSTILITY_EAST_EXTREME";value="130";}; }; };
            class hostilityIndep : Combo { property = "ALiVE_amb_civ_population_hostilityIndep"; displayName = "$STR_ALIVE_CIV_POP_HOSTILITY_INDEP"; tooltip = "$STR_ALIVE_CIV_POP_HOSTILITY_INDEP_COMMENT"; defaultValue = """0"""; class Values { class LOW{name="$STR_ALIVE_CIV_POP_HOSTILITY_INDEP_LOW";value="0";default=1;}; class MEDIUM{name="$STR_ALIVE_CIV_POP_HOSTILITY_INDEP_MEDIUM";value="30";}; class HIGH{name="$STR_ALIVE_CIV_POP_HOSTILITY_INDEP_HIGH";value="60";}; class EXTREME{name="$STR_ALIVE_CIV_POP_HOSTILITY_INDEP_EXTREME";value="130";}; }; };
            class hostilityFloorWest : Combo { property = "ALiVE_amb_civ_population_hostilityFloorWest"; displayName = "$STR_ALIVE_CIV_POP_HOSTILITY_FLOOR_WEST"; tooltip = "$STR_ALIVE_CIV_POP_HOSTILITY_FLOOR_COMMENT"; defaultValue = """0"""; class Values { class NONE{name="$STR_ALIVE_CIV_POP_HOSTILITY_FLOOR_NONE";value="0";default=1;}; class MEDIUM{name="$STR_ALIVE_CIV_POP_HOSTILITY_WEST_MEDIUM";value="30";}; class HIGH{name="$STR_ALIVE_CIV_POP_HOSTILITY_WEST_HIGH";value="60";}; class EXTREME{name="$STR_ALIVE_CIV_POP_HOSTILITY_WEST_EXTREME";value="130";}; }; };
            class hostilityFloorEast : Combo { property = "ALiVE_amb_civ_population_hostilityFloorEast"; displayName = "$STR_ALIVE_CIV_POP_HOSTILITY_FLOOR_EAST"; tooltip = "$STR_ALIVE_CIV_POP_HOSTILITY_FLOOR_COMMENT"; defaultValue = """0"""; class Values { class NONE{name="$STR_ALIVE_CIV_POP_HOSTILITY_FLOOR_NONE";value="0";default=1;}; class MEDIUM{name="$STR_ALIVE_CIV_POP_HOSTILITY_EAST_MEDIUM";value="30";}; class HIGH{name="$STR_ALIVE_CIV_POP_HOSTILITY_EAST_HIGH";value="60";}; class EXTREME{name="$STR_ALIVE_CIV_POP_HOSTILITY_EAST_EXTREME";value="130";}; }; };
            class hostilityFloorIndep : Combo { property = "ALiVE_amb_civ_population_hostilityFloorIndep"; displayName = "$STR_ALIVE_CIV_POP_HOSTILITY_FLOOR_INDEP"; tooltip = "$STR_ALIVE_CIV_POP_HOSTILITY_FLOOR_COMMENT"; defaultValue = """0"""; class Values { class NONE{name="$STR_ALIVE_CIV_POP_HOSTILITY_FLOOR_NONE";value="0";default=1;}; class MEDIUM{name="$STR_ALIVE_CIV_POP_HOSTILITY_INDEP_MEDIUM";value="30";}; class HIGH{name="$STR_ALIVE_CIV_POP_HOSTILITY_INDEP_HIGH";value="60";}; class EXTREME{name="$STR_ALIVE_CIV_POP_HOSTILITY_INDEP_EXTREME";value="130";}; }; };
            class civHostilityDecayRate : Edit
            {
                property     = "ALiVE_amb_civ_population_civHostilityDecayRate";
                displayName  = "$STR_ALIVE_CIV_POP_HOSTILITY_DECAY_RATE";
                tooltip      = "$STR_ALIVE_CIV_POP_HOSTILITY_DECAY_RATE_COMMENT";
                defaultValue = """1""";
            };

            // ---- Interaction: Enable Interaction first, the rows it switches under it ----
            class HDR_INTERACT : ALiVE_ModuleSubTitle { property = "ALiVE_amb_civ_population_HDR_INTERACT"; displayName = "$STR_ALIVE_HDR_INTERACTION"; };
            class enableInteraction : Combo { property = "ALiVE_amb_civ_population_enableInteraction"; displayName = "$STR_ALIVE_CIV_POP_ENABLE_INTERACTION"; tooltip = "$STR_ALIVE_CIV_POP_ENABLE_INTERACTION_COMMENT"; defaultValue = """false"""; class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=true;}; class No{name="$STR_ALIVE_OPT_NO";value=false;default=1;}; }; };
            class civilianInteractionUI : Combo
            {
                property     = "ALiVE_amb_civ_population_civilianInteractionUI";
                displayName  = "$STR_ALIVE_CIV_POP_UI_MODE";
                tooltip      = "$STR_ALIVE_CIV_POP_UI_MODE_COMMENT";
                defaultValue = """AUTO""";
                class Values
                {
                    class AUTO    { name = "$STR_ALIVE_CIV_POP_UI_MODE_AUTO";    value = "AUTO"; default = 1; };
                    class DIALOG  { name = "$STR_ALIVE_CIV_POP_UI_MODE_DIALOG";  value = "DIALOG"; };
                    class CLASSIC { name = "$STR_ALIVE_CIV_POP_UI_MODE_CLASSIC"; value = "CLASSIC"; };
                    class ACE     { name = "$STR_ALIVE_CIV_POP_UI_MODE_ACE";     value = "ACE"; };
                };
                ALiVE_showWhenAny[] = {{"enableInteraction", "is", "true"}, {"advciv_enabled", "is", "true"}};
            };
            // Property key intentionally retained as `advciv_orderMenuRange` for
            // SQM backward compatibility; attribute scope is broader than advciv
            // (governs the addAction range for every civilian-interaction entry
            // - Interact / Talk to Civilian / advciv quick commands - not just
            // the advciv order menu), hence the relocated section + renamed
            // label. Runtime global stays ALiVE_advciv_orderMenuRange.
            class advciv_orderMenuRange : Edit {
                property = "ALiVE_amb_civ_population_advciv_orderMenuRange";
                displayName = "$STR_ALIVE_CIV_POP_INTERACTION_RANGE";
                tooltip = "$STR_ALIVE_CIV_POP_INTERACTION_RANGE_COMMENT";
                defaultValue = """4""";
                ALiVE_showWhenAny[] = {{"enableInteraction", "is", "true"}, {"advciv_enabled", "is", "true"}};
            };
            class limitInteraction : Edit { property = "ALiVE_amb_civ_population_limitInteraction"; displayName = "$STR_ALIVE_CIV_POP_LIMIT_INTERACTION"; tooltip = "$STR_ALIVE_CIV_POP_LIMIT_INTERACTION_COMMENT"; defaultValue = """"""; ALiVE_showWhen[] = {{"enableInteraction", "is", "true"}}; };
            class civIntelGatherChance : Edit {
                property = "ALiVE_amb_civ_population_civIntelGatherChance";
                displayName = "$STR_ALIVE_CIV_POP_INTEL_GATHER_CHANCE";
                tooltip = "$STR_ALIVE_CIV_POP_INTEL_GATHER_CHANCE_COMMENT";
                defaultValue = """30""";
                ALiVE_showWhen[] = {{"enableInteraction", "is", "true"}};
            };
            class civHostilityIndicator : Combo
            {
                property     = "ALiVE_amb_civ_population_civHostilityIndicator";
                displayName  = "$STR_ALIVE_CIV_POP_HOSTILITY_INDICATOR";
                tooltip      = "$STR_ALIVE_CIV_POP_HOSTILITY_INDICATOR_COMMENT";
                defaultValue = """OFF""";
                class Values
                {
                    class OFF         { name = "$STR_ALIVE_CIV_POP_HOSTILITY_INDICATOR_OFF";         value = "OFF"; default = 1; };
                    class DESCRIPTIVE { name = "$STR_ALIVE_CIV_POP_HOSTILITY_INDICATOR_DESCRIPTIVE"; value = "DESCRIPTIVE"; };
                    class NUMERIC     { name = "$STR_ALIVE_CIV_POP_HOSTILITY_INDICATOR_NUMERIC";     value = "NUMERIC"; };
                };
                ALiVE_showWhen[] = {{"enableInteraction", "is", "true"}};
            };
            class insurgentFaction
            {
                property     = "ALiVE_amb_civ_population_insurgentFaction";
                displayName  = "$STR_ALIVE_CIV_POP_INSURGENT_FACTION";
                tooltip      = "$STR_ALIVE_CIV_POP_INSURGENT_FACTION_COMMENT";
                // Per-consumer variant of FactionChoiceMulti_Military.
                // Visible Title "Insurgent Faction(s):" plus tooltip
                // $STR_ALIVE_CIV_POP_INSURGENT_FACTION_COMMENT set by
                // the LOAD handler on idc 101.
                control      = "ALiVE_FactionChoiceMulti_Military_InsurgentFactions";
                typeName     = "STRING";
                expression   = "_this setVariable ['insurgentFaction', _value, true];";
                defaultValue = """[]""";
                ALiVE_showWhen[] = {{"enableInteraction", "is", "true"}};
            };
            class insurgentFactionManual : Edit { property = "ALiVE_amb_civ_population_insurgentFactionManual"; displayName = "$STR_ALIVE_CIV_POP_FACTIONS_MANUAL"; tooltip = "$STR_ALIVE_CIV_POP_FACTIONS_MANUAL_COMMENT"; defaultValue = """"""; typeName = "STRING"; ALiVE_showWhen[] = {{"enableInteraction", "is", "true"}}; };

            // ---- Crowds ------------------------------------------------------
            class HDR_CROWD : ALiVE_ModuleSubTitle { property = "ALiVE_amb_civ_population_HDR_CROWD"; displayName = "$STR_ALIVE_HDR_CROWDS"; };
            class ambientCrowdSpawn : Edit { property = "ALiVE_amb_civ_population_ambientCrowdSpawn"; displayName = "$STR_ALIVE_CIV_POP_CROWD_SPAWN_RADIUS"; tooltip = "$STR_ALIVE_CIV_POP_CROWD_SPAWN_RADIUS_COMMENT"; defaultValue = """0"""; };
            class ambientCrowdDensity : Edit { property = "ALiVE_amb_civ_population_ambientCrowdDensity"; displayName = "$STR_ALIVE_CIV_POP_CROWD_DENSITY"; tooltip = "$STR_ALIVE_CIV_POP_CROWD_DENSITY_COMMENT"; defaultValue = """4"""; ALiVE_showWhen[] = {{"ambientCrowdSpawn", ">", 0}}; };
            class ambientCrowdLimit : Edit { property = "ALiVE_amb_civ_population_ambientCrowdLimit"; displayName = "$STR_ALIVE_CIV_POP_CROWD_ACTIVE_LIMITER"; tooltip = "$STR_ALIVE_CIV_POP_CROWD_ACTIVE_LIMITER_COMMENT"; defaultValue = """50"""; ALiVE_showWhen[] = {{"ambientCrowdSpawn", ">", 0}}; };
            class ambientCrowdFaction
            {
                property     = "ALiVE_amb_civ_population_ambientCrowdFaction";
                displayName  = "$STR_ALIVE_CIV_POP_CROWD_FACTION";
                tooltip      = "$STR_ALIVE_CIV_POP_CROWD_FACTION_COMMENT";
                // Variant control class so Eden persists / restores
                // this selection under setVariable key
                // 'ambientCrowdFaction' rather than 'faction'. No
                // sibling 'faction' attribute on this module today,
                // but the variant guards against future cross-
                // contamination and aligns with the canonical
                // pattern used by amb_civ_placement.ambientVehicleFaction.
                // Per-attribute attributeLoad / attributeSave
                // overrides on the `class X { control = "Y"; }` shape
                // are silently ignored by Eden.
                // Several factions can be ticked; saved as '["CIV_F","C_IDAP"]'
                control      = "ALiVE_FactionChoiceMulti_Civilian_AmbientCrowdFaction";
                typeName     = "STRING";
                expression   = "_this setVariable ['ambientCrowdFaction', _value];";
                defaultValue = "'[""CIV_F""]'";
            };

            // ---- Roles and sounds --------------------------------------------
            class HDR_AMBIENCE : ALiVE_ModuleSubTitle { property = "ALiVE_amb_civ_population_HDR_AMBIENCE"; displayName = "$STR_ALIVE_HDR_ROLES_SOUNDS_AND_PARKED_CARS"; };
            class ambientCivilianRoles : Combo
            {
                    property = "ALiVE_amb_civ_population_ambientCivilianRoles";
                    displayName = "$STR_ALIVE_CIV_POP_CIVILIAN_ROLES";
                    tooltip = "$STR_ALIVE_CIV_POP_CIVILIAN_ROLES_COMMENT";
                    defaultValue = """[]""";
                    class Values
                    {
                        class NONE { name = "$STR_ALIVE_CIV_POP_CIVILIAN_ROLES_NONE"; value = []; default = 1; };
                        class WESTERN { name = "$STR_ALIVE_CIV_POP_CIVILIAN_ROLES_WEST"; value = ["major","priest","politician"]; };
                        class EASTERN { name = "$STR_ALIVE_CIV_POP_CIVILIAN_ROLES_EAST"; value = ["townelder","muezzin","politician"]; };
                    };
            };
            class disableAmbientSounds : Combo { property = "ALiVE_amb_civ_population_disableAmbientSounds"; displayName = "$STR_ALIVE_CIV_POP_DISABLE_AMBIENT_SOUNDS"; tooltip = "$STR_ALIVE_CIV_POP_DISABLE_AMBIENT_SOUNDS_COMMENT"; defaultValue = """false"""; class Values { class No { name = "$STR_ALIVE_OPT_NO"; value = false; default = 1; }; class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; }; }; };
            class ambientSoundVolume : Combo { property = "ALiVE_amb_civ_population_ambientSoundVolume"; displayName = "$STR_ALIVE_CIV_POP_AMBIENT_VOLUME"; tooltip = "$STR_ALIVE_CIV_POP_AMBIENT_VOLUME_COMMENT"; defaultValue = """1"""; class Values { class V1 { name = "$STR_ALIVE_OPT_NORMAL"; value = "1"; default = 1; }; class V15 { name = "1.5x"; value = "1.5"; }; class V2 { name = "2x"; value = "2"; }; class V3 { name = "3x"; value = "3"; }; class V4 { name = "4x"; value = "4"; }; class V5 { name = "5x"; value = "5"; }; }; ALiVE_showWhen[] = {{"disableAmbientSounds", "is", "false"}}; };
            class disableCivCries : Combo { property = "ALiVE_amb_civ_population_disableCivCries"; displayName = "$STR_ALIVE_CIV_POP_DISABLE_CRIES"; tooltip = "$STR_ALIVE_CIV_POP_DISABLE_CRIES_COMMENT"; defaultValue = """false"""; class Values { class No { name = "$STR_ALIVE_OPT_NO"; value = false; default = 1; }; class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; }; }; };
            class ambVehCivDriverChance : Edit { property = "ALiVE_amb_civ_population_ambVehCivDriverChance"; displayName = "$STR_ALIVE_CIV_POP_AMB_VEH_DRIVER_CHANCE"; tooltip = "$STR_ALIVE_CIV_POP_AMB_VEH_DRIVER_CHANCE_COMMENT"; defaultValue = """0.15"""; };

            // ---- Humanitarian aid: aid crates first, then the interaction aid, then the items both use ----
            class HDR_HUMANITARIAN : ALiVE_ModuleSubTitle { property = "ALiVE_amb_civ_population_HDR_HUMANITARIAN"; displayName = "$STR_ALIVE_HDR_HUMANITARIAN_AID"; };
            // Aid crates: a box of food and water handed to a town, no C2ISTAR task needed.
            class aidCrateEnabled : Combo { property = "ALiVE_amb_civ_population_aidCrateEnabled"; displayName = "$STR_ALIVE_CIV_POP_AIDCRATE_ENABLED"; tooltip = "$STR_ALIVE_CIV_POP_AIDCRATE_ENABLED_COMMENT"; defaultValue = """true"""; class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=true;default=1;}; class No{name="$STR_ALIVE_OPT_NO";value=false;}; }; };
            class aidCrateCooldown : Edit { property = "ALiVE_amb_civ_population_aidCrateCooldown"; displayName = "$STR_ALIVE_CIV_POP_AIDCRATE_COOLDOWN_LABEL"; tooltip = "$STR_ALIVE_CIV_POP_AIDCRATE_COOLDOWN_COMMENT"; defaultValue = """1800"""; ALiVE_showWhen[] = {{"aidCrateEnabled", "is", "true"}}; };
            class aidCrateMaxEffect : Edit { property = "ALiVE_amb_civ_population_aidCrateMaxEffect"; displayName = "$STR_ALIVE_CIV_POP_AIDCRATE_MAXEFFECT"; tooltip = "$STR_ALIVE_CIV_POP_AIDCRATE_MAXEFFECT_COMMENT"; defaultValue = """35"""; ALiVE_showWhen[] = {{"aidCrateEnabled", "is", "true"}}; };
            class humanitarianHostilityChance : Edit
            {
                    property = "ALiVE_amb_civ_population_humanitarianHostilityChance";
                    displayName = "$STR_ALIVE_CIV_POP_HOSTILITY_CHANCE";
                    tooltip = "$STR_ALIVE_CIV_POP_HOSTILITY_CHANCE_COMMENT";
                    defaultValue = """20""";
                    typeName = "NUMBER";
                ALiVE_showWhen[] = {{"enableInteraction", "is", "true"}};
            };
            class maxAllowAid : Edit { property = "ALiVE_amb_civ_population_maxAllowAid"; displayName = "$STR_ALIVE_CIV_POP_MAX_ALLOWED_AID"; tooltip = "$STR_ALIVE_CIV_POP_MAX_ALLOWED_AID_COMMENT"; defaultValue = """3"""; ALiVE_showWhen[] = {{"enableInteraction", "is", "true"}}; };
            // Consolidated Humanitarian Items picker (replaces the
            // previous four-attribute layout: per-category listbox +
            // per-category Manual edit + spacer). Stored in structured
            // format "water:Class1,Class2;ration:Class3,Class4" via
            // the ALiVE_ItemChoiceMulti_Filtered control. Runtime
            // resolver in fnc_civilianPopulationSystemInit.sqf prefers
            // this attribute; legacy per-category attrs below remain
            // defined as hidden back-compat aliases so missions saved
            // before consolidation still resolve via their existing
            // logic vars when the consolidated key is empty.
            class customHumanitarianItems
            {
                property     = "ALiVE_amb_civ_population_customHumanitarianItems";
                displayName  = "$STR_ALIVE_CIV_POP_HUMANITARIAN_ITEMS";
                tooltip      = "$STR_ALIVE_CIV_POP_HUMANITARIAN_ITEMS_COMMENT";
                control      = "ALiVE_ItemChoiceMulti_Filtered";
                typeName     = "STRING";
                expression   = "_this setVariable ['customHumanitarianItems', _value];";
                defaultValue = """""";
                ALiVE_showWhenAny[] = {{"enableInteraction", "is", "true"}, {"aidCrateEnabled", "is", "true"}};
            };
            // Hidden legacy aliases - SQM-stored values from missions
            // saved before the consolidated picker existed are still
            // pushed onto the logic at scenario init via these
            // expressions, and the runtime resolver falls back to
            // them when customHumanitarianItems is empty.
            class customWaterItems        { property = "ALiVE_amb_civ_population_customWaterItems";        control = "ALiVE_HiddenAttribute"; defaultValue = """[]"""; expression = "_this setVariable ['customWaterItems', _value];";        typeName = "STRING"; displayName = ""; };
            class customWaterItemsManual  { property = "ALiVE_amb_civ_population_customWaterItemsManual";  control = "ALiVE_HiddenAttribute"; defaultValue = """""";   expression = "_this setVariable ['customWaterItemsManual', _value];";  typeName = "STRING"; displayName = ""; };
            class customHumRatItems       { property = "ALiVE_amb_civ_population_customHumRatItems";       control = "ALiVE_HiddenAttribute"; defaultValue = """[]"""; expression = "_this setVariable ['customHumRatItems', _value];";       typeName = "STRING"; displayName = ""; };
            class customHumRatItemsManual { property = "ALiVE_amb_civ_population_customHumRatItemsManual"; control = "ALiVE_HiddenAttribute"; defaultValue = """""";   expression = "_this setVariable ['customHumRatItemsManual', _value];"; typeName = "STRING"; displayName = ""; };

            // ---- Town tasks (ALiVE_fnc_civTask): a civilian asks for something, the town elder takes it in ----
            class HDR_CIVTASKS : ALiVE_ModuleSubTitle { property = "ALiVE_amb_civ_population_HDR_CIVTASKS"; displayName = "$STR_ALIVE_HDR_TOWN_TASKS"; ALiVE_showWhen[] = {{"enableInteraction", "is", "true"}}; };
            class civTasksEnabled : Combo { property = "ALiVE_amb_civ_population_civTasksEnabled"; displayName = "$STR_ALIVE_CIV_TASK_ENABLED"; tooltip = "$STR_ALIVE_CIV_TASK_ENABLED_COMMENT"; defaultValue = """false"""; class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=true;}; class No{name="$STR_ALIVE_OPT_NO";value=false;default=1;}; }; ALiVE_showWhen[] = {{"enableInteraction", "is", "true"}}; };
            class civTasksChance : Edit { property = "ALiVE_amb_civ_population_civTasksChance"; displayName = "$STR_ALIVE_CIV_TASK_CHANCE"; tooltip = "$STR_ALIVE_CIV_TASK_CHANCE_COMMENT"; defaultValue = """50"""; ALiVE_showWhen[] = {{"civTasksEnabled", "is", "true"}}; };
            class civTasksCooldown : Edit { property = "ALiVE_amb_civ_population_civTasksCooldown"; displayName = "$STR_ALIVE_CIV_TASK_COOLDOWN"; tooltip = "$STR_ALIVE_CIV_TASK_COOLDOWN_COMMENT"; defaultValue = """1800"""; ALiVE_showWhen[] = {{"civTasksEnabled", "is", "true"}}; };
            class civTasksAudience : Combo { property = "ALiVE_amb_civ_population_civTasksAudience"; displayName = "$STR_ALIVE_CIV_TASK_AUDIENCE"; tooltip = "$STR_ALIVE_CIV_TASK_AUDIENCE_COMMENT"; defaultValue = """side"""; class Values { class Side{name="$STR_ALIVE_CIV_TASK_AUDIENCE_SIDE";value="side";default=1;}; class Group{name="$STR_ALIVE_CIV_TASK_AUDIENCE_GROUP";value="group";}; class Near{name="$STR_ALIVE_CIV_TASK_AUDIENCE_NEAR";value="near";}; }; ALiVE_showWhen[] = {{"civTasksEnabled", "is", "true"}}; };
            class civTasksAudienceRange : Edit { property = "ALiVE_amb_civ_population_civTasksAudienceRange"; displayName = "$STR_ALIVE_CIV_TASK_AUDIENCE_RANGE"; tooltip = "$STR_ALIVE_CIV_TASK_AUDIENCE_RANGE_COMMENT"; defaultValue = """1000"""; ALiVE_showWhen[] = {{"civTasksAudience", "is", "near"}}; };

            // ---- Advanced Civilians - General: the switch for every ADVANCED CIVILIANS section ----
            class HDR_ADVCIV : ALiVE_ModuleSubTitle { property = "ALiVE_amb_civ_population_HDR_ADVCIV"; displayName = "$STR_ALIVE_HDR_ADVANCED_CIVILIANS_GENERAL"; };
            class advciv_enabled : Combo { property = "ALiVE_amb_civ_population_advciv_enabled"; displayName = "$STR_ALIVE_ADVCIV_ENABLED"; tooltip = "$STR_ALIVE_ADVCIV_ENABLED_COMMENT"; defaultValue = """true"""; class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=true;default=1;}; class No{name="$STR_ALIVE_OPT_NO";value=false;}; }; };
            class advciv_debug : Combo { property = "ALiVE_amb_civ_population_advciv_debug"; displayName = "$STR_ALIVE_ADVCIV_DEBUG"; tooltip = "$STR_ALIVE_ADVCIV_DEBUG_COMMENT"; defaultValue = """false"""; class Values { class No{name="$STR_ALIVE_OPT_NO";value=false;default=1;}; class Yes{name="$STR_ALIVE_OPT_YES";value=true;}; }; ALiVE_showWhen[] = {{"advciv_enabled", "is", "true"}}; };
            class advciv_tickRate : Edit { property = "ALiVE_amb_civ_population_advciv_tickRate"; displayName = "$STR_ALIVE_ADVCIV_TICK_RATE"; tooltip = "$STR_ALIVE_ADVCIV_TICK_RATE_COMMENT"; defaultValue = """3"""; ALiVE_showWhen[] = {{"advciv_enabled", "is", "true"}}; };
            class advciv_batchSize : Edit { property = "ALiVE_amb_civ_population_advciv_batchSize"; displayName = "$STR_ALIVE_ADVCIV_BATCH_SIZE"; tooltip = "$STR_ALIVE_ADVCIV_BATCH_SIZE_COMMENT"; defaultValue = """0"""; ALiVE_showWhen[] = {{"advciv_enabled", "is", "true"}}; };

            // ---- Advanced Civilians - Weapon aim -----------------------------
            class HDR_WEAPON_AIM : ALiVE_ModuleSubTitle { property = "ALiVE_amb_civ_population_HDR_WEAPON_AIM"; displayName = "$STR_ALIVE_HDR_ADVANCED_CIVILIANS_WEAPON_AIM"; ALiVE_showWhen[] = {{"advciv_enabled", "is", "true"}}; };
            class civWeaponAimRange : Edit
            {
                property     = "ALiVE_amb_civ_population_civWeaponAimRange";
                displayName  = "$STR_ALIVE_CIV_POP_WEAPON_AIM_RANGE";
                tooltip      = "$STR_ALIVE_CIV_POP_WEAPON_AIM_RANGE_COMMENT";
                defaultValue = """15""";
            };
            class civWeaponAimHoldTime : Edit
            {
                property     = "ALiVE_amb_civ_population_civWeaponAimHoldTime";
                displayName  = "$STR_ALIVE_CIV_POP_WEAPON_AIM_HOLD_TIME";
                tooltip      = "$STR_ALIVE_CIV_POP_WEAPON_AIM_HOLD_TIME_COMMENT";
                defaultValue = """2""";
                ALiVE_showWhen[] = {{"civWeaponAimRange", ">", 0}};
            };
            class civWeaponAimHoldTimeDynamic : Combo
            {
                property     = "ALiVE_amb_civ_population_civWeaponAimHoldTimeDynamic";
                displayName  = "$STR_ALIVE_CIV_POP_WEAPON_AIM_HOLD_TIME_DYNAMIC";
                tooltip      = "$STR_ALIVE_CIV_POP_WEAPON_AIM_HOLD_TIME_DYNAMIC_COMMENT";
                defaultValue = """false""";
                class Values
                {
                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; };
                    class No  { name = "$STR_ALIVE_OPT_NO";  value = false; default = 1; };
                };
                ALiVE_showWhen[] = {{"civWeaponAimRange", ">", 0}};
            };
            class civVehicleStopOnAim : Combo
            {
                property     = "ALiVE_amb_civ_population_civVehicleStopOnAim";
                displayName  = "$STR_ALIVE_CIV_POP_VEHICLE_STOP_ON_AIM";
                tooltip      = "$STR_ALIVE_CIV_POP_VEHICLE_STOP_ON_AIM_COMMENT";
                defaultValue = """true""";
                class Values
                {
                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; default = 1; };
                    class No  { name = "$STR_ALIVE_OPT_NO";  value = false; };
                };
            };

            // ---- Advanced Civilians - Trigger ranges -------------------------
            class HDR_ADVCIV_TRIGGERS : ALiVE_ModuleSubTitle { property = "ALiVE_amb_civ_population_HDR_ADVCIV_TRIGGERS"; displayName = "$STR_ALIVE_HDR_ADVANCED_CIVILIANS_TRIGGER_RANGES"; ALiVE_showWhen[] = {{"advciv_enabled", "is", "true"}}; };
            class advciv_unsuppressedRange : Edit { property = "ALiVE_amb_civ_population_advciv_unsuppressedRange"; displayName = "$STR_ALIVE_ADVCIV_UNSUPPRESSED_RANGE"; tooltip = "$STR_ALIVE_ADVCIV_UNSUPPRESSED_RANGE_COMMENT"; defaultValue = """250"""; };
            class advciv_suppressedRange : Edit { property = "ALiVE_amb_civ_population_advciv_suppressedRange"; displayName = "$STR_ALIVE_ADVCIV_SUPPRESSED_RANGE"; tooltip = "$STR_ALIVE_ADVCIV_SUPPRESSED_RANGE_COMMENT"; defaultValue = """50"""; };
            class advciv_explosionRange : Edit { property = "ALiVE_amb_civ_population_advciv_explosionRange"; displayName = "$STR_ALIVE_ADVCIV_EXPLOSION_RANGE"; tooltip = "$STR_ALIVE_ADVCIV_EXPLOSION_RANGE_COMMENT"; defaultValue = """500"""; };

            // ---- Advanced Civilians - Behaviour ------------------------------
            class HDR_ADVCIV_BEHAV : ALiVE_ModuleSubTitle { property = "ALiVE_amb_civ_population_HDR_ADVCIV_BEHAV"; displayName = "$STR_ALIVE_HDR_ADVANCED_CIVILIANS_PANIC"; ALiVE_showWhen[] = {{"advciv_enabled", "is", "true"}}; };
            class advciv_reactionRadius : Edit { property = "ALiVE_amb_civ_population_advciv_reactionRadius"; displayName = "$STR_ALIVE_ADVCIV_REACTION_RADIUS"; tooltip = "$STR_ALIVE_ADVCIV_REACTION_RADIUS_COMMENT"; defaultValue = """150"""; };
            class advciv_curiosityRange : Edit { property = "ALiVE_amb_civ_population_advciv_curiosityRange"; displayName = "$STR_ALIVE_ADVCIV_CURIOSITY_RANGE"; tooltip = "$STR_ALIVE_ADVCIV_CURIOSITY_RANGE_COMMENT"; defaultValue = """200"""; };
            class advciv_panicChance : Edit { property = "ALiVE_amb_civ_population_advciv_panicChance"; displayName = "$STR_ALIVE_ADVCIV_PANIC_CHANCE"; tooltip = "$STR_ALIVE_ADVCIV_PANIC_CHANCE_COMMENT"; defaultValue = """0.7"""; };
            class advciv_alertChance : Edit { property = "ALiVE_amb_civ_population_advciv_alertChance"; displayName = "$STR_ALIVE_ADVCIV_ALERT_CHANCE"; tooltip = "$STR_ALIVE_ADVCIV_ALERT_CHANCE_COMMENT"; defaultValue = """0.5"""; };
            class advciv_cascadeRadius : Edit { property = "ALiVE_amb_civ_population_advciv_cascadeRadius"; displayName = "$STR_ALIVE_ADVCIV_CASCADE_RADIUS"; tooltip = "$STR_ALIVE_ADVCIV_CASCADE_RADIUS_COMMENT"; defaultValue = """20"""; };
            class advciv_cascadeChance : Edit { property = "ALiVE_amb_civ_population_advciv_cascadeChance"; displayName = "$STR_ALIVE_ADVCIV_CASCADE_CHANCE"; tooltip = "$STR_ALIVE_ADVCIV_CASCADE_CHANCE_COMMENT"; defaultValue = """0.25"""; ALiVE_showWhen[] = {{"advciv_cascadeRadius", ">", 0}}; };
            class advciv_shotMemoryTime : Edit { property = "ALiVE_amb_civ_population_advciv_shotMemoryTime"; displayName = "$STR_ALIVE_ADVCIV_SHOT_MEMORY_TIME"; tooltip = "$STR_ALIVE_ADVCIV_SHOT_MEMORY_TIME_COMMENT"; defaultValue = """30"""; };

            // ---- Advanced Civilians - Hit and voice --------------------------
            class HDR_ADVCIV_HIT : ALiVE_ModuleSubTitle { property = "ALiVE_amb_civ_population_HDR_ADVCIV_HIT"; displayName = "$STR_ALIVE_HDR_ADVANCED_CIVILIANS_HIT_AND_VOICE"; ALiVE_showWhen[] = {{"advciv_enabled", "is", "true"}}; };
            class advciv_handsUpChance : Edit { property = "ALiVE_amb_civ_population_advciv_handsUpChance"; displayName = "$STR_ALIVE_ADVCIV_HANDSUP_CHANCE"; tooltip = "$STR_ALIVE_ADVCIV_HANDSUP_CHANCE_COMMENT"; defaultValue = """0.30"""; };
            class advciv_dropChance : Edit { property = "ALiVE_amb_civ_population_advciv_dropChance"; displayName = "$STR_ALIVE_ADVCIV_DROP_CHANCE"; tooltip = "$STR_ALIVE_ADVCIV_DROP_CHANCE_COMMENT"; defaultValue = """0.25"""; };
            class advciv_freezeChance : Edit { property = "ALiVE_amb_civ_population_advciv_freezeChance"; displayName = "$STR_ALIVE_ADVCIV_FREEZE_CHANCE"; tooltip = "$STR_ALIVE_ADVCIV_FREEZE_CHANCE_COMMENT"; defaultValue = """0.15"""; };
            class advciv_screamChance : Edit { property = "ALiVE_amb_civ_population_advciv_screamChance"; displayName = "$STR_ALIVE_ADVCIV_SCREAM_CHANCE"; tooltip = "$STR_ALIVE_ADVCIV_SCREAM_CHANCE_COMMENT"; defaultValue = """0.15"""; };
            class advciv_voiceEnabled : Combo { property = "ALiVE_amb_civ_population_advciv_voiceEnabled"; displayName = "$STR_ALIVE_ADVCIV_VOICE_ENABLED"; tooltip = "$STR_ALIVE_ADVCIV_VOICE_ENABLED_COMMENT"; defaultValue = """false"""; class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=true;}; class No{name="$STR_ALIVE_OPT_NO";value=false;default=1;}; }; };
            class advciv_voiceChance : Edit { property = "ALiVE_amb_civ_population_advciv_voiceChance"; displayName = "$STR_ALIVE_ADVCIV_VOICE_CHANCE"; tooltip = "$STR_ALIVE_ADVCIV_VOICE_CHANCE_COMMENT"; defaultValue = """0.6"""; ALiVE_showWhen[] = {{"advciv_voiceEnabled", "is", "true"}}; };

            // ---- Advanced Civilians - Shelter and home -----------------------
            class HDR_ADVCIV_SHELTER : ALiVE_ModuleSubTitle { property = "ALiVE_amb_civ_population_HDR_ADVCIV_SHELTER"; displayName = "$STR_ALIVE_HDR_ADVANCED_CIVILIANS_SHELTER_AND_HOME"; ALiVE_showWhen[] = {{"advciv_enabled", "is", "true"}}; };
            class advciv_fleeRadius : Edit { property = "ALiVE_amb_civ_population_advciv_fleeRadius"; displayName = "$STR_ALIVE_ADVCIV_FLEE_RADIUS"; tooltip = "$STR_ALIVE_ADVCIV_FLEE_RADIUS_COMMENT"; defaultValue = """120"""; };
            class advciv_hideTimeMin : Edit { property = "ALiVE_amb_civ_population_advciv_hideTimeMin"; displayName = "$STR_ALIVE_ADVCIV_HIDE_TIME_MIN"; tooltip = "$STR_ALIVE_ADVCIV_HIDE_TIME_MIN_COMMENT"; defaultValue = """60"""; };
            class advciv_hideTimeMax : Edit { property = "ALiVE_amb_civ_population_advciv_hideTimeMax"; displayName = "$STR_ALIVE_ADVCIV_HIDE_TIME_MAX"; tooltip = "$STR_ALIVE_ADVCIV_HIDE_TIME_MAX_COMMENT"; defaultValue = """180"""; };
            class advciv_preferBuildings : Combo { property = "ALiVE_amb_civ_population_advciv_preferBuildings"; displayName = "$STR_ALIVE_ADVCIV_PREFER_BUILDINGS"; tooltip = "$STR_ALIVE_ADVCIV_PREFER_BUILDINGS_COMMENT"; defaultValue = """true"""; class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=true;default=1;}; class No{name="$STR_ALIVE_OPT_NO";value=false;}; }; };
            class advciv_homeRadius : Edit { property = "ALiVE_amb_civ_population_advciv_homeRadius"; displayName = "$STR_ALIVE_ADVCIV_HOME_RADIUS"; tooltip = "$STR_ALIVE_ADVCIV_HOME_RADIUS_COMMENT"; defaultValue = """150"""; };
            class advciv_nightSleepAnim : Combo { property = "ALiVE_amb_civ_population_advciv_nightSleepAnim"; displayName = "$STR_ALIVE_ADVCIV_NIGHT_SLEEP_ANIM"; tooltip = "$STR_ALIVE_ADVCIV_NIGHT_SLEEP_ANIM_COMMENT"; defaultValue = """true"""; class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=true;default=1;}; class No{name="$STR_ALIVE_OPT_NO";value=false;}; }; };

            // ---- Advanced Civilians - Vehicle --------------------------------
            class HDR_ADVCIV_VEHICLE : ALiVE_ModuleSubTitle { property = "ALiVE_amb_civ_population_HDR_ADVCIV_VEHICLE"; displayName = "$STR_ALIVE_HDR_ADVANCED_CIVILIANS_VEHICLE"; ALiVE_showWhen[] = {{"advciv_enabled", "is", "true"}}; };
            class advciv_vehicleEscape : Combo { property = "ALiVE_amb_civ_population_advciv_vehicleEscape"; displayName = "$STR_ALIVE_ADVCIV_VEHICLE_ESCAPE"; tooltip = "$STR_ALIVE_ADVCIV_VEHICLE_ESCAPE_COMMENT"; defaultValue = """true"""; class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=true;default=1;}; class No{name="$STR_ALIVE_OPT_NO";value=false;}; }; };
            class advciv_vehicleEscapeChance : Edit { property = "ALiVE_amb_civ_population_advciv_vehicleEscapeChance"; displayName = "$STR_ALIVE_ADVCIV_VEHICLE_ESCAPE_CHANCE"; tooltip = "$STR_ALIVE_ADVCIV_VEHICLE_ESCAPE_CHANCE_COMMENT"; defaultValue = """0.3"""; ALiVE_showWhen[] = {{"advciv_vehicleEscape", "is", "true"}}; };
            class advciv_noStealMilitary : Combo { property = "ALiVE_amb_civ_population_advciv_noStealMilitary"; displayName = "$STR_ALIVE_ADVCIV_NO_STEAL_MILITARY"; tooltip = "$STR_ALIVE_ADVCIV_NO_STEAL_MILITARY_COMMENT"; defaultValue = """true"""; class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=true;default=1;}; class No{name="$STR_ALIVE_OPT_NO";value=false;}; }; };
            class advciv_noStealUsed : Combo { property = "ALiVE_amb_civ_population_advciv_noStealUsed"; displayName = "$STR_ALIVE_ADVCIV_NO_STEAL_USED"; tooltip = "$STR_ALIVE_ADVCIV_NO_STEAL_USED_COMMENT"; defaultValue = """true"""; class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=true;default=1;}; class No{name="$STR_ALIVE_OPT_NO";value=false;}; }; };
            class advciv_noStealLoaded : Combo { property = "ALiVE_amb_civ_population_advciv_noStealLoaded"; displayName = "$STR_ALIVE_ADVCIV_NO_STEAL_LOADED"; tooltip = "$STR_ALIVE_ADVCIV_NO_STEAL_LOADED_COMMENT"; defaultValue = """true"""; class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=true;default=1;}; class No{name="$STR_ALIVE_OPT_NO";value=false;}; }; };
            class advciv_loadedThreshold : Edit { property = "ALiVE_amb_civ_population_advciv_loadedThreshold"; displayName = "$STR_ALIVE_ADVCIV_LOADED_THRESHOLD"; tooltip = "$STR_ALIVE_ADVCIV_LOADED_THRESHOLD_COMMENT"; defaultValue = """4"""; ALiVE_showWhen[] = {{"advciv_noStealLoaded", "is", "true"}}; };

            // ---- Advanced Civilians - Compatibility --------------------------
            class HDR_ADVCIV_COMPAT : ALiVE_ModuleSubTitle { property = "ALiVE_amb_civ_population_HDR_ADVCIV_COMPAT"; displayName = "$STR_ALIVE_HDR_ADVANCED_CIVILIANS_COMPATIBILITY"; ALiVE_showWhen[] = {{"advciv_enabled", "is", "true"}}; };
            class advciv_missionCriticalCheck : Combo { property = "ALiVE_amb_civ_population_advciv_missionCriticalCheck"; displayName = "$STR_ALIVE_ADVCIV_MISSION_CRITICAL"; tooltip = "$STR_ALIVE_ADVCIV_MISSION_CRITICAL_COMMENT"; defaultValue = """true"""; class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=true;default=1;}; class No{name="$STR_ALIVE_OPT_NO";value=false;}; }; };

            // ---- On spawn hook -----------------------------------------------
            class HDR_HOOK : ALiVE_ModuleSubTitle { property = "ALiVE_amb_civ_population_HDR_HOOK"; displayName = "$STR_ALIVE_HDR_ON_SPAWN_HOOK"; };
            // On Each Spawn (Discord wish list, 10 Oct): code run on the server for every civilian spawned.
            class onEachSpawn : ALiVE_EditMultilineSQF { property = "ALiVE_amb_civ_population_onEachSpawn"; displayName = "$STR_ALIVE_CIV_POP_ON_EACH_SPAWN"; tooltip = "$STR_ALIVE_CIV_POP_ON_EACH_SPAWN_COMMENT"; defaultValue = """"""; };
            class ModuleDescription : ModuleDescription {};
        };
    };

    class Item_Base_F;
    class ALiVE_Waterbottle_Item: Item_Base_F
    {
        scope = 2; scopeCurator = 2;
        displayName = "$STR_ALIVE_NAME_ALIVE_WATER_BOTTLE_FULL";
        author = "ALiVE Mod"; vehicleClass = "Items";
        class TransportItems { class ALiVE_Waterbottle { name = "ALiVE_Waterbottle"; count = 1; }; };
    };
    class ALiVE_Humrat_Item: Item_Base_F
    {
        scope = 2; scopeCurator = 2;
        displayName = "$STR_ALIVE_NAME_ALIVE_RICE_PACK";
        author = "ALiVE Mod"; vehicleClass = "Items";
        class TransportItems { class ALiVE_Humrat { name = "ALiVE_Humrat"; count = 1; }; };
    };
    class NATO_Box_Base;
    class ALiVE_Humanitarian_Crates: NATO_Box_Base
    {
        scope = 2; accuracy = 1;
        displayName = "$STR_ALIVE_NAME_ALIVE_HUMANITARIAN_CRATE";
        transportMaxItems = 2000; maximumload = 2000;
        model = "\A3\weapons_F\AmmoBoxes\WpnsBox_large_F";
        editorPreview = "\A3\EditorPreviews_F\Data\CfgVehicles\Box_NATO_WpsSpecial_F.jpg";
        class TransportItems {
            MACRO_ADDITEM(ALiVE_Waterbottle,100);
            MACRO_ADDITEM(ALiVE_Humrat,100);
        };
    };
};
