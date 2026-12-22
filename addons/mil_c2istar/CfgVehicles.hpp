class CfgVehicles {
        class Logic;
        class Module_F : Logic
        {
            class AttributesBase
            {
                class Edit; // Default edit box (i.e., text input field)
                class Combo; // Default combo box (i.e., drop-down menu)
                class ModuleDescription; // Module description
            };
        };
        class ModuleAliveBase: Module_F
        {
            class AttributesBase : AttributesBase
            {
                class ALiVE_ModuleSubTitle;
            };
            class ModuleDescription;
        };
        class ADDON: ModuleAliveBase
        {
                scope = 2;
                displayName = "$STR_ALIVE_C2ISTAR";
                function = "ALIVE_fnc_C2ISTARInit";
                author = MODULE_AUTHOR;
                functionPriority = 150;
                isGlobal = 1;
                icon = "x\alive\addons\mil_c2istar\icon_mil_C2.paa";
                picture = "x\alive\addons\mil_c2istar\icon_mil_C2.paa";
                class Attributes : AttributesBase
                {
                    // ---- Module parameters -------------------------------------------
                    class HDR_MODULE : ALiVE_ModuleSubTitle { property = "ALiVE_mil_c2istar_HDR_MODULE"; displayName = "$STR_ALIVE_HDR_MODULE_PARAMETERS"; };
                    class debug : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_debug";
                            displayName = "$STR_ALIVE_C2ISTAR_DEBUG";
                            tooltip = "$STR_ALIVE_C2ISTAR_DEBUG_COMMENT";
                            defaultValue = """false""";
                            class Values
                            {
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                    class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                            };
                    };
                    class c2_item
                    {
                            property     = "ALiVE_MIL_C2ISTAR_c2_item";
                            displayName  = "$STR_ALIVE_C2ISTAR_ALLOW";
                            tooltip      = "$STR_ALIVE_C2ISTAR_ALLOW_COMMENT";
                            control      = "ALiVE_C2ISTARAccessItemsChoice";
                            typeName     = "STRING";
                            expression   = "_this setVariable ['c2_item', _value];";
                            defaultValue = """LaserDesignators""";
                    };
                    class c2_item_custom : Edit
                    {
                            property     = "ALiVE_MIL_C2ISTAR_c2_item_custom";
                            displayName  = "$STR_ALIVE_C2ISTAR_CUSTOM_ITEMS";
                            tooltip      = "$STR_ALIVE_C2ISTAR_CUSTOM_ITEMS_COMMENT";
                            typeName     = "STRING";
                            expression   = "_this setVariable ['c2_item_custom', _value];";
                            defaultValue = """""";
                    };
                    // Who may use it by rank, slot or a condition of the mission's own (Jman 27 Nov 2026, AshTray and A. Ares on Discord).
                    // Read by ALIVE_fnc_playerHasAccessRole; empty or Any keeps everyone in, as before.
                    class access_rank : Combo
                    {
                        property = "ALiVE_MIL_C2ISTAR_access_rank";
                        displayName = "$STR_ALIVE_ACCESS_RANK";
                        tooltip = "$STR_ALIVE_ACCESS_RANK_COMMENT";
                        typeName = "STRING";
                        expression = "_this setVariable ['ALiVE_accessRank', _value];";
                        defaultValue = """ANY""";
                        class Values
                        {
                            class any { name = "$STR_ALIVE_ACCESS_RANK_ANY"; value = "ANY"; default = 1; };
                            class leader { name = "$STR_ALIVE_ACCESS_RANK_LEADER"; value = "LEADER"; };
                            class corporal { name = "$STR_ALIVE_OPT_CORPORAL"; value = "CORPORAL"; };
                            class sergeant { name = "$STR_ALIVE_OPT_SERGEANT"; value = "SERGEANT"; };
                            class lieutenant { name = "$STR_ALIVE_OPT_LIEUTENANT"; value = "LIEUTENANT"; };
                            class captain { name = "$STR_ALIVE_OPT_CAPTAIN"; value = "CAPTAIN"; };
                            class major { name = "$STR_ALIVE_OPT_MAJOR"; value = "MAJOR"; };
                            class colonel { name = "$STR_ALIVE_OPT_COLONEL"; value = "COLONEL"; };
                        };
                    };
                    class access_slots : Edit
                    {
                        property = "ALiVE_MIL_C2ISTAR_access_slots";
                        displayName = "$STR_ALIVE_ACCESS_SLOTS";
                        tooltip = "$STR_ALIVE_ACCESS_SLOTS_COMMENT";
                        typeName = "STRING";
                        expression = "_this setVariable ['ALiVE_accessSlots', _value];";
                        defaultValue = """""";
                    };
                    class access_condition : Edit
                    {
                        property = "ALiVE_MIL_C2ISTAR_access_condition";
                        displayName = "$STR_ALIVE_ACCESS_COND";
                        tooltip = "$STR_ALIVE_ACCESS_COND_COMMENT";
                        control = "EditCodeMulti3";
                        typeName = "STRING";
                        expression = "_this setVariable ['ALiVE_accessCondition', _value];";
                        defaultValue = """""";
                    };
                    class accessPointClasses : Edit
                    {
                            property     = "ALiVE_MIL_C2ISTAR_accessPointClasses";
                            displayName  = "$STR_ALIVE_C2ISTAR_ACCESSPOINT_CLASSES";
                            tooltip      = "$STR_ALIVE_C2ISTAR_ACCESSPOINT_CLASSES_COMMENT";
                            typeName     = "STRING";
                            expression   = "_this setVariable ['accessPointClasses', _value];";
                            defaultValue = """""";
                    };
                    class accessPointRadius : Edit
                    {
                            property     = "ALiVE_MIL_C2ISTAR_accessPointRadius";
                            displayName  = "$STR_ALIVE_C2ISTAR_ACCESSPOINT_RADIUS";
                            tooltip      = "$STR_ALIVE_C2ISTAR_ACCESSPOINT_RADIUS_COMMENT";
                            typeName     = "NUMBER";
                            expression   = "_this setVariable ['accessPointRadius', _value];";
                            defaultValue = "10";
                            ALiVE_showWhen[] = {{"accessPointClasses", "filled"}};
                    };

                    // ---- Faction filters ---------------------------------------------
                    class HDR_FACTION_FILTERS : ALiVE_ModuleSubTitle { property = "ALiVE_mil_c2istar_HDR_FACTION_FILTERS"; displayName = "$STR_ALIVE_HDR_FACTION_FILTERS"; };
                    class filterEnemyFactions : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_filterEnemyFactions";
                            displayName = "$STR_ALIVE_C2ISTAR_FILTER_ENEMY_FACTIONS";
                            tooltip = "$STR_ALIVE_C2ISTAR_FILTER_ENEMY_FACTIONS_COMMENT";
                            defaultValue = """true""";
                            class Values
                            {
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                    class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                            };
                    };

                    // ---- Tasks per side: Automatic Player Tasks is the switch for the whole task block ----
                    class SPACER_AUTOTASK_DEFAULTS : ALiVE_ModuleSubTitle { property = "ALiVE_mil_c2istar_SPACER_AUTOTASK_DEFAULTS"; displayName = "$STR_ALIVE_HDR_TASKS_PER_SIDE"; };
                    class autoPlayerTasks : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_autoPlayerTasks";
                            displayName = "$STR_ALIVE_C2ISTAR_AUTO_PLAYER_TASKS";
                            tooltip = "$STR_ALIVE_C2ISTAR_AUTO_PLAYER_TASKS_COMMENT";
                            defaultValue = """true""";
                            class Values
                            {
                                    class No  { name = "$STR_ALIVE_OPT_NO";  value = false; };
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; default = 1; };
                            };
                    };
                    class autoGenerateBlufor : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_autoGenerateBlufor";
                            displayName = "$STR_ALIVE_C2ISTAR_AUTOGEN_BLUFOR";
                            tooltip = "$STR_ALIVE_C2ISTAR_AUTOGEN_BLUFOR_COMMENT";
                            defaultValue = """None""";
                            class Values
                            {
                                    class None      { name = "$STR_ALIVE_OPT_NONE";      value = "None"; };
                                    class Strategic { name = "$STR_ALIVE_OPT_STRATEGIC"; value = "Strategic"; };
                                    class Constant  { name = "$STR_ALIVE_OPT_CONSTANT";  value = "Constant"; };
                            };
                            ALiVE_showWhen[] = {{"autoPlayerTasks", "is", "true"}};
                            ALiVE_showStyle = "dim";
                    };
                    class autoGenerateOpfor : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_autoGenerateOpfor";
                            displayName = "$STR_ALIVE_C2ISTAR_AUTOGEN_OPFOR";
                            tooltip = "$STR_ALIVE_C2ISTAR_AUTOGEN_OPFOR_COMMENT";
                            defaultValue = """None""";
                            class Values
                            {
                                    class None      { name = "$STR_ALIVE_OPT_NONE";      value = "None"; };
                                    class Strategic { name = "$STR_ALIVE_OPT_STRATEGIC"; value = "Strategic"; };
                                    class Constant  { name = "$STR_ALIVE_OPT_CONSTANT";  value = "Constant"; };
                            };
                            ALiVE_showWhen[] = {{"autoPlayerTasks", "is", "true"}};
                            ALiVE_showStyle = "dim";
                    };
                    class autoGenerateIndfor : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_autoGenerateIndfor";
                            displayName = "$STR_ALIVE_C2ISTAR_AUTOGEN_INDFOR";
                            tooltip = "$STR_ALIVE_C2ISTAR_AUTOGEN_INDFOR_COMMENT";
                            defaultValue = """None""";
                            class Values
                            {
                                    class None      { name = "$STR_ALIVE_OPT_NONE";      value = "None"; };
                                    class Strategic { name = "$STR_ALIVE_OPT_STRATEGIC"; value = "Strategic"; };
                                    class Constant  { name = "$STR_ALIVE_OPT_CONSTANT";  value = "Constant"; };
                            };
                            ALiVE_showWhen[] = {{"autoPlayerTasks", "is", "true"}};
                            ALiVE_showStyle = "dim";
                    };
                    class autoGenerateFactions
                    {
                            property     = "ALiVE_MIL_C2ISTAR_autoGenerateFactions";
                            displayName  = "$STR_ALIVE_C2ISTAR_AUTOGEN_FACTIONS";
                            tooltip      = "$STR_ALIVE_C2ISTAR_AUTOGEN_FACTIONS_COMMENT";
                            control      = "ALiVE_FactionSlotChoice";
                            typeName     = "STRING";
                            expression   = "_this setVariable ['autoGenerateFactions', _value];";
                            defaultValue = """""";
                            ALiVE_showWhenAny[] = {{"autoGenerateBlufor", "not", "none"}, {"autoGenerateOpfor", "not", "none"}, {"autoGenerateIndfor", "not", "none"}};
                            ALiVE_showStyle = "dim";
                    };
                    // Legacy per-slot attributes preserved as hidden so the
                    // runtime path in fnc_C2ISTAR.sqf (which reads each by
                    // name) keeps working unchanged. The consolidated picker
                    // above writes to each of these via the SAVE handler.
                    class autoGenerateBluforFaction
                    {
                            property = "ALiVE_MIL_C2ISTAR_autoGenerateBluforFaction";
                            displayName = "";
                            control = "ALiVE_HiddenAttribute";
                            typeName = "STRING";
                            expression = "_this setVariable ['autoGenerateBluforFaction', _value];";
                            defaultValue = """BLU_F""";
                    };
                    class autoGenerateBluforEnemyFaction
                    {
                            property = "ALiVE_MIL_C2ISTAR_autoGenerateBluforEnemyFaction";
                            displayName = "";
                            control = "ALiVE_HiddenAttribute";
                            typeName = "STRING";
                            expression = "_this setVariable ['autoGenerateBluforEnemyFaction', _value];";
                            defaultValue = """AUTO""";
                    };
                    class autoGenerateOpforFaction
                    {
                            property = "ALiVE_MIL_C2ISTAR_autoGenerateOpforFaction";
                            displayName = "";
                            control = "ALiVE_HiddenAttribute";
                            typeName = "STRING";
                            expression = "_this setVariable ['autoGenerateOpforFaction', _value];";
                            defaultValue = """OPF_F""";
                    };
                    class autoGenerateOpforEnemyFaction
                    {
                            property = "ALiVE_MIL_C2ISTAR_autoGenerateOpforEnemyFaction";
                            displayName = "";
                            control = "ALiVE_HiddenAttribute";
                            typeName = "STRING";
                            expression = "_this setVariable ['autoGenerateOpforEnemyFaction', _value];";
                            defaultValue = """AUTO""";
                    };
                    class autoGenerateIndforFaction
                    {
                            property = "ALiVE_MIL_C2ISTAR_autoGenerateIndforFaction";
                            displayName = "";
                            control = "ALiVE_HiddenAttribute";
                            typeName = "STRING";
                            expression = "_this setVariable ['autoGenerateIndforFaction', _value];";
                            defaultValue = """IND_F""";
                    };
                    class autoGenerateIndforEnemyFaction
                    {
                            property = "ALiVE_MIL_C2ISTAR_autoGenerateIndforEnemyFaction";
                            displayName = "";
                            control = "ALiVE_HiddenAttribute";
                            typeName = "STRING";
                            expression = "_this setVariable ['autoGenerateIndforEnemyFaction', _value];";
                            defaultValue = """AUTO""";
                    };

                    // ---- Auto-generated tasks ----------------------------------------
                    class HDR_AUTO_TASKS : ALiVE_ModuleSubTitle { property = "ALiVE_mil_c2istar_HDR_AUTO_TASKS"; displayName = "$STR_ALIVE_HDR_AUTO_GENERATED_TASKS"; };
                    class persistent : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_persistent";
                            displayName = "$STR_ALIVE_C2ISTAR_PERSISTENT";
                            tooltip = "$STR_ALIVE_C2ISTAR_PERSISTENT_COMMENT";
                            defaultValue = """false""";
                            class Values
                            {
                                    class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                            };
                    };
                    class orderRepeatBlock : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_orderRepeatBlock";
                            displayName = "$STR_ALIVE_C2ISTAR_ORDER_REPEAT_BLOCK";
                            tooltip = "$STR_ALIVE_C2ISTAR_ORDER_REPEAT_BLOCK_COMMENT";
                            defaultValue = """2""";
                            typeName = "NUMBER";
                    };
                    // Tasks against enemy assets only on what the side knows (A. Ares on Discord, 23 Oct)
                    class tasksKnownOnly : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_tasksKnownOnly";
                            displayName = "$STR_ALIVE_C2ISTAR_TASKS_KNOWN_ONLY";
                            tooltip = "$STR_ALIVE_C2ISTAR_TASKS_KNOWN_ONLY_COMMENT";
                            defaultValue = """false""";
                            class Values
                            {
                                    class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                            };
                    };
                    // The automatic Military Objective Assault waits for the side's AI Commander (#1248)
                    class assaultWaitsForCommander : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_assaultWaitsForCommander";
                            displayName = "$STR_ALIVE_C2ISTAR_ASSAULT_WAITS";
                            tooltip = "$STR_ALIVE_C2ISTAR_ASSAULT_WAITS_COMMENT";
                            defaultValue = """false""";
                            class Values
                            {
                                    class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                            };
                    };
                    class assetTaskCap : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_assetTaskCap";
                            displayName = "$STR_ALIVE_C2ISTAR_ASSET_TASK_CAP";
                            tooltip = "$STR_ALIVE_C2ISTAR_ASSET_TASK_CAP_COMMENT";
                            defaultValue = """0""";
                            typeName = "NUMBER";
                    };
                    // A share of HVT tasks is a step-by-step manhunt (Eric and A. Ares on Discord, 24 Oct)
                    class hvtManhuntChance : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_hvtManhuntChance";
                            displayName = "$STR_ALIVE_C2ISTAR_HVT_MANHUNT";
                            tooltip = "$STR_ALIVE_C2ISTAR_HVT_MANHUNT_COMMENT";
                            defaultValue = """0""";
                            typeName = "NUMBER";
                    };
                    // How many observation posts a Recon task gives (Ando on Discord, 30 Oct)
                    class reconOPs : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_reconOPs";
                            displayName = "$STR_ALIVE_C2ISTAR_RECON_OPS";
                            tooltip = "$STR_ALIVE_C2ISTAR_RECON_OPS_COMMENT";
                            defaultValue = """2""";
                            class Values
                            {
                                    class Two  { name = "$STR_ALIVE_C2ISTAR_RECON_OPS_2"; value = "2"; };
                                    class Four { name = "$STR_ALIVE_C2ISTAR_RECON_OPS_4"; value = "4"; };
                            };
                    };
                    // How long each Recon OP is held (milfmadness, 29 Oct)
                    class reconHold : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_reconHold";
                            displayName = "$STR_ALIVE_C2ISTAR_RECON_HOLD";
                            tooltip = "$STR_ALIVE_C2ISTAR_RECON_HOLD_COMMENT";
                            defaultValue = """60""";
                            class Values
                            {
                                    class One   { name = "$STR_ALIVE_OPT_1_MINUTE"; value = "60"; };
                                    class Two   { name = "$STR_ALIVE_OPT_2_MINUTES"; value = "120"; };
                                    class Three { name = "$STR_ALIVE_OPT_3_MINUTES"; value = "180"; };
                                    class Five  { name = "$STR_ALIVE_OPT_5_MINUTES"; value = "300"; };
                                    class Ten   { name = "$STR_ALIVE_OPT_10_MINUTES"; value = "600"; };
                            };
                    };
                    // A Recon task ends with the team's SITREP (milfmadness and spooked, 29 Oct)
                    class reconSitrep : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_reconSitrep";
                            displayName = "$STR_ALIVE_C2ISTAR_RECON_SITREP";
                            tooltip = "$STR_ALIVE_C2ISTAR_RECON_SITREP_COMMENT";
                            defaultValue = """false""";
                            class Values
                            {
                                    class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                            };
                    };
                    // Scales the force pool points a finished task gives (AshTray on Discord, 5 Nov)
                    class taskRewardMultiplier : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_taskRewardMultiplier";
                            displayName = "$STR_ALIVE_C2ISTAR_TASK_REWARD_MULT";
                            tooltip = "$STR_ALIVE_C2ISTAR_TASK_REWARD_MULT_COMMENT";
                            defaultValue = """1""";
                            typeName = "NUMBER";
                    };

                    // ---- Task area ---------------------------------------------------
                    class HDR_TASK_AREA : ALiVE_ModuleSubTitle { property = "ALiVE_mil_c2istar_HDR_TASK_AREA"; displayName = "$STR_ALIVE_HDR_TASK_AREA"; };
                    class taskMinDistance : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_taskMinDistance";
                            displayName = "$STR_ALIVE_C2ISTAR_TASK_MIN_DISTANCE";
                            tooltip = "$STR_ALIVE_C2ISTAR_TASK_MIN_DISTANCE_COMMENT";
                            defaultValue = """0""";
                            typeName = "NUMBER";
                    };
                    // Generated tasks no further than this from the player (TheLogatron on Discord, 23 Oct)
                    class taskMaxDistance : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_taskMaxDistance";
                            displayName = "$STR_ALIVE_C2ISTAR_TASK_MAX_DISTANCE";
                            tooltip = "$STR_ALIVE_C2ISTAR_TASK_MAX_DISTANCE_COMMENT";
                            defaultValue = """0""";
                            typeName = "NUMBER";
                    };
                    // Where hand-over tasks end (NeisAEL and A. Ares on Discord, 23 Oct)
                    class deliveryDestination : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_deliveryDestination";
                            displayName = "$STR_ALIVE_C2ISTAR_DELIVERY_DESTINATION";
                            tooltip = "$STR_ALIVE_C2ISTAR_DELIVERY_DESTINATION_COMMENT";
                            defaultValue = """settlement""";
                            class Values
                            {
                                    class Settlement { name = "$STR_ALIVE_OPT_NEAREST_SETTLEMENT"; value = "settlement"; };
                                    class FOB        { name = "$STR_ALIVE_OPT_NEAREST_PLAYER_FOB"; value = "fob"; };
                                    class Base       { name = "$STR_ALIVE_OPT_NEAREST_FRIENDLY_BASE"; value = "base"; };
                            };
                    };
                    class taskBlacklist : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_taskBlacklist";
                            displayName = "$STR_ALIVE_C2ISTAR_TASK_BLACKLIST";
                            tooltip = "$STR_ALIVE_C2ISTAR_TASK_BLACKLIST_COMMENT";
                            defaultValue = """""";
                    };
                    class taskAoRadius : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_taskAoRadius";
                            displayName = "$STR_ALIVE_C2ISTAR_TASK_AO_RADIUS";
                            tooltip = "$STR_ALIVE_C2ISTAR_TASK_AO_RADIUS_COMMENT";
                            defaultValue = """0""";
                            typeName = "NUMBER";
                    };

                    // ---- Task timers -------------------------------------------------
                    class HDR_TASK_TIMERS : ALiVE_ModuleSubTitle { property = "ALiVE_mil_c2istar_HDR_TASK_TIMERS"; displayName = "$STR_ALIVE_HDR_TASK_TIMERS"; };
                    class aiTaskTakeover : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_aiTaskTakeover";
                            displayName = "$STR_ALIVE_C2ISTAR_AI_TASK_TAKEOVER";
                            tooltip = "$STR_ALIVE_C2ISTAR_AI_TASK_TAKEOVER_COMMENT";
                            defaultValue = """0""";
                            typeName = "NUMBER";
                    };
                    class vipPanicTimeout : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_vipPanicTimeout";
                            displayName = "$STR_ALIVE_C2ISTAR_VIP_PANIC_TIMEOUT";
                            tooltip = "$STR_ALIVE_C2ISTAR_VIP_PANIC_TIMEOUT_COMMENT";
                            defaultValue = """180""";
                            typeName = "NUMBER";
                    };
                    class csarTimeout : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_csarTimeout";
                            displayName = "$STR_ALIVE_C2ISTAR_CSAR_TIMEOUT";
                            tooltip = "$STR_ALIVE_C2ISTAR_CSAR_TIMEOUT_COMMENT";
                            defaultValue = """1800""";
                            typeName = "NUMBER";
                    };
                    class csarCrashFirst : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_csarCrashFirst";
                            displayName = "$STR_ALIVE_C2ISTAR_CSAR_CRASH_FIRST";
                            tooltip = "$STR_ALIVE_C2ISTAR_CSAR_CRASH_FIRST_COMMENT";
                            defaultValue = """false""";
                            class Values
                            {
                                    class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; default = 1; };
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                            };
                    };
                    class csarCaptureEnemy : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_csarCaptureEnemy";
                            displayName = "$STR_ALIVE_C2ISTAR_CSAR_CAPTURE_ENEMY";
                            tooltip = "$STR_ALIVE_C2ISTAR_CSAR_CAPTURE_ENEMY_COMMENT";
                            defaultValue = """false""";
                            class Values
                            {
                                    class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; default = 1; };
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                    // both sides race for the pilot (A. Ares on Discord)
                                    class Race { name = "$STR_ALIVE_OPT_YES_BOTH_SIDES_RACE"; value = "race"; };
                            };
                    };

                    // ---- Task types --------------------------------------------------
                    class HDR_TASK_TYPES : ALiVE_ModuleSubTitle { property = "ALiVE_mil_c2istar_HDR_TASK_TYPES"; displayName = "$STR_ALIVE_HDR_TASK_TYPES"; };
                    class customAutoGeneratedTasks
                    {
                            property     = "ALiVE_MIL_C2ISTAR_customAutoGeneratedTasks";
                            displayName  = "$STR_ALIVE_C2_CUSTOM_AUTOGEN_TASKS";
                            tooltip      = "$STR_ALIVE_C2_CUSTOM_AUTOGEN_TASKS_COMMENT";
                            control      = "ALiVE_TaskTypeChoice_AutoGenerated";
                            typeName     = "STRING";
                            expression   = "_this setVariable ['customAutoGeneratedTasks', _value];";
                            defaultValue = """""";
                    };
                    class customStaticDataMode : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_customStaticDataMode";
                            displayName = "$STR_ALIVE_C2_CUSTOM_MODE";
                            tooltip = "$STR_ALIVE_C2_CUSTOM_MODE_COMMENT";
                            defaultValue = """REPLACE""";
                            class Values
                            {
                                    class Replace { name = "$STR_ALIVE_OPT_REPLACE"; value = "REPLACE"; default = 1; };
                                    class Append  { name = "$STR_ALIVE_OPT_APPEND";  value = "APPEND";  };
                            };
                    };
                    class tabletTaskList : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_tabletTaskList";
                            displayName = "$STR_ALIVE_C2_TABLET_TASKLIST";
                            tooltip = "$STR_ALIVE_C2_TABLET_TASKLIST_COMMENT";
                            defaultValue = """all""";
                            class Values
                            {
                                    class All    { name = "$STR_ALIVE_OPT_EVERY_TASK_TYPE"; value = "all"; };
                                    class Picked { name = "$STR_ALIVE_OPT_ONLY_THE_PICKED_TASK_TYPES"; value = "picked"; };
                            };
                    };
                    // a player takes themself off a task from the tablet; the last one off cancels it (arismagicgr, #1233)
                    class taskDecline : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_taskDecline";
                            displayName = "$STR_ALIVE_C2_TASKDECLINE";
                            tooltip = "$STR_ALIVE_C2_TASKDECLINE_COMMENT";
                            defaultValue = """true""";
                            class Values
                            {
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                    class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                            };
                    };

                    // ---- Civic state: the switch first, its multipliers under it -----
                    class HDR_CIVIC_STATE : ALiVE_ModuleSubTitle { property = "ALiVE_mil_c2istar_HDR_CIVIC_STATE"; displayName = "$STR_ALIVE_HDR_CIVIC_STATE_HEARTS_MINDS"; };
                    // civicStateEnabled sits at the top of CIVIC STATE, below Override Auto-Generated Tasks
                    // and above civicEnabledTaskFamilies; the listbox load handlers read its saved
                    // value (get3DENAttribute), not this row, so the order doesn't matter to them.
                    // When OFF: the 4 civic-only H&M families (MedicalOutreach,
                    // CheckpointPartnership, InformantExfiltration, MarketReopening)
                    // are filtered OUT of both multi-selects. Detailed civic
                    // settings (multipliers, cooldown, weights, enabled-families
                    // listbox) remain grouped under the Civic State header below.
                    class civicStateEnabled : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_civicStateEnabled";
                            displayName = "$STR_ALIVE_C2ISTAR_CIVIC_ENABLED";
                            tooltip = "$STR_ALIVE_C2ISTAR_CIVIC_ENABLED_COMMENT";
                            defaultValue = """false""";
                            class Values
                            {
                                    class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                            };
                    };
                    class civicTrustSuccessMultiplier : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_civicTrustSuccessMultiplier";
                            displayName = "$STR_ALIVE_C2ISTAR_CIVIC_TRUST_SUCCESS";
                            tooltip = "$STR_ALIVE_C2ISTAR_CIVIC_TRUST_SUCCESS_COMMENT";
                            defaultValue = """1""";
                            typeName = "NUMBER";
                            ALiVE_showWhen[] = {{"civicStateEnabled", "is", "true"}};
                    };
                    class civicTrustFailureMultiplier : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_civicTrustFailureMultiplier";
                            displayName = "$STR_ALIVE_C2ISTAR_CIVIC_TRUST_FAILURE";
                            tooltip = "$STR_ALIVE_C2ISTAR_CIVIC_TRUST_FAILURE_COMMENT";
                            defaultValue = """1""";
                            typeName = "NUMBER";
                            ALiVE_showWhen[] = {{"civicStateEnabled", "is", "true"}};
                    };
                    class civicSecuritySuccessMultiplier : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_civicSecuritySuccessMultiplier";
                            displayName = "$STR_ALIVE_C2ISTAR_CIVIC_SECURITY_SUCCESS";
                            tooltip = "$STR_ALIVE_C2ISTAR_CIVIC_SECURITY_SUCCESS_COMMENT";
                            defaultValue = """1""";
                            typeName = "NUMBER";
                            ALiVE_showWhen[] = {{"civicStateEnabled", "is", "true"}};
                    };
                    class civicSecurityFailureMultiplier : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_civicSecurityFailureMultiplier";
                            displayName = "$STR_ALIVE_C2ISTAR_CIVIC_SECURITY_FAILURE";
                            tooltip = "$STR_ALIVE_C2ISTAR_CIVIC_SECURITY_FAILURE_COMMENT";
                            defaultValue = """1""";
                            typeName = "NUMBER";
                            ALiVE_showWhen[] = {{"civicStateEnabled", "is", "true"}};
                    };
                    class civicServicesSuccessMultiplier : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_civicServicesSuccessMultiplier";
                            displayName = "$STR_ALIVE_C2ISTAR_CIVIC_SERVICES_SUCCESS";
                            tooltip = "$STR_ALIVE_C2ISTAR_CIVIC_SERVICES_SUCCESS_COMMENT";
                            defaultValue = """1""";
                            typeName = "NUMBER";
                            ALiVE_showWhen[] = {{"civicStateEnabled", "is", "true"}};
                    };
                    class civicServicesFailureMultiplier : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_civicServicesFailureMultiplier";
                            displayName = "$STR_ALIVE_C2ISTAR_CIVIC_SERVICES_FAILURE";
                            tooltip = "$STR_ALIVE_C2ISTAR_CIVIC_SERVICES_FAILURE_COMMENT";
                            defaultValue = """1""";
                            typeName = "NUMBER";
                            ALiVE_showWhen[] = {{"civicStateEnabled", "is", "true"}};
                    };

                    // ---- Civic tasks -------------------------------------------------
                    class SPACER_CIVIC_MISC : ALiVE_ModuleSubTitle { property = "ALiVE_mil_c2istar_SPACER_CIVIC_MISC"; displayName = "$STR_ALIVE_HDR_CIVIC_TASKS"; };
                    class civicCooldownMultiplier : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_civicCooldownMultiplier";
                            displayName = "$STR_ALIVE_C2ISTAR_CIVIC_COOLDOWN";
                            tooltip = "$STR_ALIVE_C2ISTAR_CIVIC_COOLDOWN_COMMENT";
                            defaultValue = """1""";
                            typeName = "NUMBER";
                    };
                    class aidAirliftChance : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_aidAirliftChance";
                            displayName = "$STR_ALIVE_C2ISTAR_AID_AIRLIFT";
                            tooltip = "$STR_ALIVE_C2ISTAR_AID_AIRLIFT_COMMENT";
                            defaultValue = """0""";
                            typeName = "NUMBER";
                    };
                    class civicHoldDuration : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_civicHoldDuration";
                            displayName = "$STR_ALIVE_C2ISTAR_CIVIC_HOLD";
                            tooltip = "$STR_ALIVE_C2ISTAR_CIVIC_HOLD_COMMENT";
                            defaultValue = """120""";
                            typeName = "NUMBER";
                    };
                    class civicDuplicateTaskPenalty : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_civicDuplicateTaskPenalty";
                            displayName = "$STR_ALIVE_C2ISTAR_CIVIC_DUP_PENALTY";
                            tooltip = "$STR_ALIVE_C2ISTAR_CIVIC_DUP_PENALTY_COMMENT";
                            defaultValue = """0.15""";
                            typeName = "NUMBER";
                    };
                    class civicEnabledTaskFamilies
                    {
                            property     = "ALiVE_MIL_C2ISTAR_civicEnabledTaskFamilies";
                            displayName  = "$STR_ALIVE_C2ISTAR_CIVIC_FAMILIES";
                            tooltip      = "$STR_ALIVE_C2ISTAR_CIVIC_FAMILIES_COMMENT";
                            control      = "ALiVE_TaskTypeChoice_Civic";
                            typeName     = "STRING";
                            expression   = "_this setVariable ['civicEnabledTaskFamilies', _value];";
                            defaultValue = """AidDelivery,SupplyConvoy,MeetLocalLeader,VIPEscort,SecureCommunityEvent,RepairCriticalService,MedicalOutreach,CheckpointPartnership,InformantExfiltration,MarketReopening""";
                    };
                    class civicTaskWeights : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_civicTaskWeights";
                            displayName = "$STR_ALIVE_C2ISTAR_CIVIC_WEIGHTS";
                            tooltip = "$STR_ALIVE_C2ISTAR_CIVIC_WEIGHTS_COMMENT";
                            defaultValue = """AidDelivery=1,SupplyConvoy=1,MeetLocalLeader=1,VIPEscort=1,SecureCommunityEvent=1,RepairCriticalService=1,MedicalOutreach=1,CheckpointPartnership=1,InformantExfiltration=1,MarketReopening=1""";
                    };
                    class civicDebugIntel : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_civicDebugIntel";
                            displayName = "$STR_ALIVE_C2ISTAR_CIVIC_DEBUG_INTEL";
                            tooltip = "$STR_ALIVE_C2ISTAR_CIVIC_DEBUG_INTEL_COMMENT";
                            defaultValue = """false""";
                            class Values
                            {
                                    class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                            };
                            ALiVE_showWhen[] = {{"civicStateEnabled", "is", "true"}};
                            ALiVE_showStyle = "dim";
                    };

                    // ---- Commander control: what players may change about the commander ----
                    class HDR_PLAYER_ROLE_SCOPING : ALiVE_ModuleSubTitle { property = "ALiVE_mil_c2istar_HDR_PLAYER_ROLE_SCOPING"; displayName = "$STR_ALIVE_HDR_COMMANDER_CONTROL"; };
                    class opcomStanceControlEnabled : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_opcomStanceControlEnabled";
                            displayName = "$STR_ALIVE_C2ISTAR_OPCOM_STANCE_ENABLED";
                            tooltip = "$STR_ALIVE_C2ISTAR_OPCOM_STANCE_ENABLED_COMMENT";
                            defaultValue = """false""";
                            class Values
                            {
                                    class No  { name = "$STR_ALIVE_C2ISTAR_OPCOM_STANCE_ENABLED_NO";  value = "false"; default = 1; };
                                    class Yes { name = "$STR_ALIVE_C2ISTAR_OPCOM_STANCE_ENABLED_YES"; value = "true"; };
                            };
                    };
                    // Eric on Discord, 25 Oct: the intel a side was given, in one list on the tablet
                    class commanderPicture : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_commanderPicture";
                            displayName = "$STR_ALIVE_C2ISTAR_COMMANDER_PICTURE";
                            tooltip = "$STR_ALIVE_C2ISTAR_COMMANDER_PICTURE_COMMENT";
                            defaultValue = """READ""";
                            class Values
                            {
                                    class Off    { name = "$STR_ALIVE_OPT_OFF";             value = "OFF"; };
                                    class Read   { name = "$STR_ALIVE_OPT_READ_ONLY";       value = "READ"; };
                                    class Orders { name = "$STR_ALIVE_OPT_READ_AND_ORDERS"; value = "ORDERS"; };
                            };
                    };
                    class commanderControls : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_commanderControls";
                            displayName = "$STR_ALIVE_C2ISTAR_COMMANDER_CONTROLS";
                            tooltip = "$STR_ALIVE_C2ISTAR_COMMANDER_CONTROLS_COMMENT";
                            defaultValue = """ADMIN""";
                            class Values
                            {
                                    class Admin { name = "$STR_ALIVE_OPT_ADMINS_ONLY";                     value = "ADMIN"; };
                                    class Ops   { name = "$STR_ALIVE_OPT_ANYONE_ALLOWED_TO_GIVE_ORDERS"; value = "OPS"; };
                            };
                            ALiVE_showWhen[] = {{"commanderPicture", "is", "orders"}};
                    };

                    // ---- Commander seat: one player per side directs the AI Commander ----
                    class HDR_COMMANDER_SEAT : ALiVE_ModuleSubTitle { property = "ALiVE_mil_c2istar_HDR_COMMANDER_SEAT"; displayName = "$STR_ALIVE_HDR_COMMANDER_SEAT"; };
                    class commanderSeat : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_commanderSeat";
                            displayName = "$STR_ALIVE_C2ISTAR_SEAT";
                            tooltip = "$STR_ALIVE_C2ISTAR_SEAT_COMMENT";
                            defaultValue = """OFF""";
                            class Values
                            {
                                    class Off  { name = "$STR_ALIVE_C2ISTAR_SEAT_OFF";  value = "OFF"; default = 1; };
                                    class Side { name = "$STR_ALIVE_C2ISTAR_SEAT_SIDE"; value = "SIDE"; };
                            };
                    };
                    class commanderSeatWho { property = "ALiVE_MIL_C2ISTAR_commanderSeatWho"; displayName = "$STR_ALIVE_C2ISTAR_SEAT_WHO"; tooltip = "$STR_ALIVE_C2ISTAR_SEAT_WHO_COMMENT"; control = "ALiVE_C2ISTARSeatWhoChoice"; typeName = "STRING"; defaultValue = """LEADER,ITEM"""; ALiVE_showWhen[] = {{"commanderSeat", "is", "side"}}; };
                    class commanderSeatList : Edit { property = "ALiVE_MIL_C2ISTAR_commanderSeatList"; displayName = "$STR_ALIVE_C2ISTAR_SEAT_LIST"; tooltip = "$STR_ALIVE_C2ISTAR_SEAT_LIST_COMMENT"; typeName = "STRING"; defaultValue = """"""; ALiVE_showWhen[] = {{"commanderSeat", "is", "side"}, {"commanderSeatWho", "has", "LIST"}}; };
                    class commanderSeatEmpty : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_commanderSeatEmpty";
                            displayName = "$STR_ALIVE_C2ISTAR_SEAT_EMPTY";
                            tooltip = "$STR_ALIVE_C2ISTAR_SEAT_EMPTY_COMMENT";
                            defaultValue = """ANYONE""";
                            class Values
                            {
                                    class Anyone { name = "$STR_ALIVE_C2ISTAR_SEAT_EMPTY_ANYONE"; value = "ANYONE"; default = 1; };
                                    class Nobody { name = "$STR_ALIVE_C2ISTAR_SEAT_EMPTY_NOBODY"; value = "NOBODY"; };
                            };
                            ALiVE_showWhen[] = {{"commanderSeat", "is", "side"}};
                    };
                    class commanderSeatRelease : Edit { property = "ALiVE_MIL_C2ISTAR_commanderSeatRelease"; displayName = "$STR_ALIVE_C2ISTAR_SEAT_RELEASE"; tooltip = "$STR_ALIVE_C2ISTAR_SEAT_RELEASE_COMMENT"; typeName = "STRING"; defaultValue = """3"""; ALiVE_showWhen[] = {{"commanderSeat", "is", "side"}}; };
                    // Deputies: up to two players the seat holder names to give orders beside them (never saved)
                    class commanderSeatDeputies : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_commanderSeatDeputies";
                            displayName = "$STR_ALIVE_C2ISTAR_SEAT_DEPUTIES";
                            tooltip = "$STR_ALIVE_C2ISTAR_SEAT_DEPUTIES_COMMENT";
                            defaultValue = """false""";
                            class Values
                            {
                                    class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                            };
                            ALiVE_showWhen[] = {{"commanderSeat", "is", "side"}};
                    };

                    // ---- Operations tablet -------------------------------------------
                    class SPACER_ROLE_OPS : ALiVE_ModuleSubTitle { property = "ALiVE_mil_c2istar_SPACER_ROLE_OPS"; displayName = "$STR_ALIVE_HDR_OPERATIONS_TABLET"; };
                    class gmLimit : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_gmLimit";
                            displayName = "$STR_ALIVE_C2ISTAR_GM_LIMIT";
                            tooltip = "$STR_ALIVE_C2ISTAR_GM_LIMIT_COMMENT";
                            defaultValue = """SIDE""";
                            class Values
                            {
                                    class SIDE    { name = "$STR_ALIVE_C2ISTAR_GM_LIMIT_SIDE";    value = "SIDE"; };
                                    class FACTION { name = "$STR_ALIVE_C2ISTAR_GM_LIMIT_FACTION"; value = "FACTION"; };
                            };
                    };
                    class scomOpsLimit : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_scomOpsLimit";
                            displayName = "$STR_ALIVE_C2ISTAR_SCOM_OPS_LIMIT";
                            tooltip = "$STR_ALIVE_C2ISTAR_SCOM_OPS_LIMIT_COMMENT";
                            defaultValue = """SIDE""";
                            class Values
                            {
                                    class SIDE    { name = "$STR_ALIVE_C2ISTAR_SCOM_OPS_LIMIT_SIDE";    value = "SIDE"; };
                                    class FACTION { name = "$STR_ALIVE_C2ISTAR_SCOM_OPS_LIMIT_FACTION"; value = "FACTION"; };
                                    class ALL     { name = "$STR_ALIVE_C2ISTAR_SCOM_OPS_LIMIT_ALL";     value = "ALL"; };
                            };
                    };
                    class scomOpsAllowSpectate : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_scomOpsAllowSpectate";
                            displayName = "$STR_ALIVE_C2ISTAR_SCOM_OPS_ALLOW_SPECTATE";
                            tooltip = "$STR_ALIVE_C2ISTAR_SCOM_OPS_ALLOW_SPECTATE_COMMENT";
                            defaultValue = """true""";
                            class Values
                            {
                                    class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                            };
                    };
                    class scomOpsAllowInstantJoin : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_scomOpsAllowInstantJoin";
                            displayName = "$STR_ALIVE_C2ISTAR_SCOM_OPS_ALLOW_JOIN";
                            tooltip = "$STR_ALIVE_C2ISTAR_SCOM_OPS_ALLOW_JOIN_COMMENT";
                            defaultValue = """true""";
                            class Values
                            {
                                    class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                            };
                    };
                    class scomOpsAllowImageIntelligence : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_scomOpsAllowImageIntelligence";
                            displayName = "$STR_ALIVE_C2ISTAR_SCOM_OPS_ALLOW_IMAGE_INTELLIGENCE";
                            tooltip = "$STR_ALIVE_C2ISTAR_SCOM_OPS_IMAGE_INTELLIGENCE_COMMENT";
                            defaultValue = """true""";
                            class Values
                            {
                                    class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                            };
                    };

                    // ---- Player objectives -------------------------------------------
                    class HDR_PLAYER_OBJ : ALiVE_ModuleSubTitle { property = "ALiVE_mil_c2istar_HDR_PLAYER_OBJ"; displayName = "$STR_ALIVE_HDR_PLAYER_OBJECTIVES"; };
                    class scomOpsAllowPlayerObjectives : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_scomOpsAllowPlayerObjectives";
                            displayName = "$STR_ALIVE_C2ISTAR_SCOM_OPS_ALLOW_PLAYER_OBJECTIVES";
                            tooltip = "$STR_ALIVE_C2ISTAR_SCOM_OPS_ALLOW_PLAYER_OBJECTIVES_COMMENT";
                            defaultValue = """true""";
                            class Values
                            {
                                    class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                            };
                    };
                    class scomOpsObjectiveCooldown : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_scomOpsObjectiveCooldown";
                            displayName = "$STR_ALIVE_C2ISTAR_SCOM_OPS_OBJECTIVE_COOLDOWN";
                            tooltip = "$STR_ALIVE_C2ISTAR_SCOM_OPS_OBJECTIVE_COOLDOWN_COMMENT";
                            defaultValue = """300""";
                            typeName = "NUMBER";
                            ALiVE_showWhen[] = {{"scomOpsAllowPlayerObjectives", "is", "true"}};
                    };
                    class scomOpsMaxPlayerObjectives : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_scomOpsMaxPlayerObjectives";
                            displayName = "$STR_ALIVE_C2ISTAR_SCOM_OPS_MAX_PLAYER_OBJECTIVES";
                            tooltip = "$STR_ALIVE_C2ISTAR_SCOM_OPS_MAX_PLAYER_OBJECTIVES_COMMENT";
                            defaultValue = """3""";
                            typeName = "NUMBER";
                            ALiVE_showWhen[] = {{"scomOpsAllowPlayerObjectives", "is", "true"}};
                    };
                    // Zeus and War Room objectives are kept too, so this shows whether or not players may set them
                    class scomOpsKeepObjectives : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_scomOpsKeepObjectives";
                            displayName = "$STR_ALIVE_C2ISTAR_SCOM_OPS_KEEP_OBJECTIVES";
                            tooltip = "$STR_ALIVE_C2ISTAR_SCOM_OPS_KEEP_OBJECTIVES_COMMENT";
                            defaultValue = """false""";
                            class Values
                            {
                                    class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                            };
                    };

                    // ---- Intel tablet ------------------------------------------------
                    class SPACER_ROLE_INTEL : ALiVE_ModuleSubTitle { property = "ALiVE_mil_c2istar_SPACER_ROLE_INTEL"; displayName = "$STR_ALIVE_HDR_INTEL_TABLET"; };
                    class scomIntelLimit : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_scomIntelLimit";
                            displayName = "$STR_ALIVE_C2ISTAR_SCOM_INTEL_LIMIT";
                            tooltip = "$STR_ALIVE_C2ISTAR_SCOM_INTEL_LIMIT_COMMENT";
                            defaultValue = """SIDE""";
                            class Values
                            {
                                    class SIDE    { name = "$STR_ALIVE_C2ISTAR_SCOM_INTEL_LIMIT_SIDE";    value = "SIDE"; };
                                    class FACTION { name = "$STR_ALIVE_C2ISTAR_SCOM_INTEL_LIMIT_FACTION"; value = "FACTION"; };
                                    class ALL     { name = "$STR_ALIVE_C2ISTAR_SCOM_INTEL_LIMIT_ALL";     value = "ALL"; };
                            };
                    };
                    class scomIntelLog : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_scomIntelLog";
                            displayName = "$STR_ALIVE_C2ISTAR_SCOM_INTEL_LOG";
                            tooltip = "$STR_ALIVE_C2ISTAR_SCOM_INTEL_LOG_COMMENT";
                            defaultValue = """false""";
                            class Values
                            {
                                    class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                            };
                    };

                    // ---- Map intel and spotreps --------------------------------------
                    // Persistent SQM markers + diary entries created by `ALIVE_fnc_militaryIntel`
                    // and the G2 spotrep pump. Coexists with COP (further down) — when COP is
                    // enabled, the basic NATO chevron spotrep markers are auto-suppressed to
                    // avoid duplicating COP's per-frame enemy rendering, but the TACOM Recon /
                    // Capture blocking-line markers (FLOT rectangles + advance arrows) still
                    // render alongside COP. Set Display Map Intel = No to disable this layer
                    // entirely.
                    class HDR_MAP_INTEL : ALiVE_ModuleSubTitle { property = "ALiVE_mil_c2istar_HDR_MAP_INTEL"; displayName = "$STR_ALIVE_HDR_MAP_INTEL_SPOTREPS"; };
                    class displayIntel : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_displayIntel";
                            displayName = "$STR_ALIVE_C2ISTAR_DISPLAY_INTEL";
                            tooltip = "$STR_ALIVE_C2ISTAR_DISPLAY_INTEL_COMMENT";
                            defaultValue = """false""";
                            class Values
                            {
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                    class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                            };
                    };
                    class opcomIntelSides
                    {
                            property     = "ALiVE_MIL_C2ISTAR_opcomIntelSides";
                            displayName  = "$STR_ALIVE_C2ISTAR_OPCOM_INTEL_SIDES";
                            tooltip      = "$STR_ALIVE_C2ISTAR_OPCOM_INTEL_SIDES_COMMENT";
                            control      = "ALiVE_SideChoiceMulti";
                            typeName     = "STRING";
                            expression   = "_this setVariable ['opcomIntelSides', _value];";
                            defaultValue = """""";
                            ALiVE_showWhen[] = {{"displayIntel", "is", "true"}};
                    };
                    // Hide the friendly OPCOM / TACOM order markers — the attack /
                    // defend objective ellipse + state label, the recon / capture
                    // blocking lines, and the order arrows drawn by the
                    // mil_intelligence G2 pipeline — so the COP overlay can be the
                    // single source of objective intent. Independent of the Map
                    // Intel display settings, which still drive whether the intel
                    // is generated at all. Off by default.
                    class copShowFriendlyOrders : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_copShowFriendlyOrders";
                            displayName = "$STR_ALIVE_C2ISTAR_COP_FRIENDLY_ORDERS";
                            tooltip = "$STR_ALIVE_C2ISTAR_COP_FRIENDLY_ORDERS_COMMENT";
                            defaultValue = """false""";
                            typeName = "STRING";
                            expression = "_this setVariable ['copShowFriendlyOrders', _value];";
                            class Values
                            {
                                    class Yes { name = "$STR_ALIVE_C2ISTAR_COP_SHOW_BFT_YES"; value = "true"; };
                                    class No  { name = "$STR_ALIVE_C2ISTAR_COP_SHOW_BFT_NO";  value = "false"; default = 1; };
                            };
                            ALiVE_showWhen[] = {{"displayIntel", "is", "true"}};
                    };
                    // TACOM recon / capture blocking lines (FLOT rectangles +
                    // advance arrows). Separate from the order-markers toggle
                    // above because COP doesn't draw these, so they're useful
                    // even with COP on. Default Yes.
                    class copShowBlockingLines : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_copShowBlockingLines";
                            displayName = "$STR_ALIVE_C2ISTAR_COP_BLOCKING_LINES";
                            tooltip = "$STR_ALIVE_C2ISTAR_COP_BLOCKING_LINES_COMMENT";
                            defaultValue = """true""";
                            typeName = "STRING";
                            expression = "_this setVariable ['copShowBlockingLines', _value];";
                            class Values
                            {
                                    class Yes { name = "$STR_ALIVE_C2ISTAR_COP_SHOW_BFT_YES"; value = "true"; default = 1; };
                                    class No  { name = "$STR_ALIVE_C2ISTAR_COP_SHOW_BFT_NO";  value = "false"; };
                            };
                            ALiVE_showWhen[] = {{"displayIntel", "is", "true"}};
                    };
                    class mapIntelVisibility : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_mapIntelVisibility";
                            displayName = "$STR_ALIVE_C2ISTAR_MAP_INTEL_VISIBILITY";
                            tooltip = "$STR_ALIVE_C2ISTAR_MAP_INTEL_VISIBILITY_COMMENT";
                            defaultValue = """SIDE""";
                            class Values
                            {
                                    class SIDE     { name = "$STR_ALIVE_C2ISTAR_MAP_INTEL_VISIBILITY_SIDE";     value = "SIDE"; };
                                    class FACTION  { name = "$STR_ALIVE_C2ISTAR_MAP_INTEL_VISIBILITY_FACTION";  value = "FACTION"; };
                                    class FRIENDLY { name = "$STR_ALIVE_C2ISTAR_MAP_INTEL_VISIBILITY_FRIENDLY"; value = "FRIENDLY"; };
                                    class ALL      { name = "$STR_ALIVE_C2ISTAR_MAP_INTEL_VISIBILITY_ALL";      value = "ALL"; };
                            };
                            ALiVE_showWhen[] = {{"displayIntel", "is", "true"}};
                    };
                    class mapIntelNeedsRadio : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_mapIntelNeedsRadio";
                            displayName = "$STR_ALIVE_C2ISTAR_MAP_INTEL_NEEDS_RADIO";
                            tooltip = "$STR_ALIVE_C2ISTAR_MAP_INTEL_NEEDS_RADIO_COMMENT";
                            defaultValue = """false""";
                            class Values
                            {
                                    class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; default = 1; };
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                            };
                    };
                    class intelPositionError : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_intelPositionError";
                            displayName = "$STR_ALIVE_C2ISTAR_INTEL_POSITION_ERROR";
                            tooltip = "$STR_ALIVE_C2ISTAR_INTEL_POSITION_ERROR_COMMENT";
                            defaultValue = """0""";
                            class Values
                            {
                                    class Exact  { name = "$STR_ALIVE_OPT_EXACT";           value = "0"; default = 1; };
                                    class Small  { name = "$STR_ALIVE_OPT_WITHIN_100_M";    value = "100"; };
                                    class Large  { name = "$STR_ALIVE_OPT_WITHIN_300_M";    value = "300"; };
                            };
                    };
                    class mapIntelRevealInstallations : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_mapIntelRevealInstallations";
                            displayName = "$STR_ALIVE_C2ISTAR_MAP_INTEL_REVEAL_INSTALLATIONS";
                            tooltip = "$STR_ALIVE_C2ISTAR_MAP_INTEL_REVEAL_INSTALLATIONS_COMMENT";
                            defaultValue = """false""";
                            class Values
                            {
                                    class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                            };
                            ALiVE_showWhen[] = {{"displayIntel", "is", "true"}};
                    };
                    class intelChance : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_intelChance";
                            displayName = "$STR_ALIVE_C2ISTAR_INTEL_CHANCE";
                            tooltip = "$STR_ALIVE_C2ISTAR_INTEL_CHANCE_COMMENT";
                            defaultValue = """1""";
                            class Values
                            {
                                    class OFF       { name = "$STR_ALIVE_C2ISTAR_INTEL_CHANCE_OFF";       value = "0"; };
                                    class LOW       { name = "$STR_ALIVE_C2ISTAR_INTEL_CHANCE_LOW";       value = "0.1"; };
                                    class MEDIUM    { name = "$STR_ALIVE_C2ISTAR_INTEL_CHANCE_MEDIUM";    value = "0.2"; };
                                    class HIGH      { name = "$STR_ALIVE_C2ISTAR_INTEL_CHANCE_HIGH";      value = "0.4"; };
                                    class VERY_HIGH { name = "$STR_ALIVE_C2ISTAR_INTEL_CHANCE_VERY_HIGH"; value = "0.8"; };
                                    class TOTAL     { name = "$STR_ALIVE_C2ISTAR_INTEL_CHANCE_TOTAL";     value = "1"; };
                            };
                            ALiVE_showWhen[] = {{"displayIntel", "is", "true"}};
                    };
                    class displayDiarySpotrep : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_displayDiarySpotrep";
                            displayName = "$STR_ALIVE_C2ISTAR_SPOTREP_DIARY_ENTRIES";
                            tooltip = "$STR_ALIVE_C2ISTAR_SPOTREP_DIARY_ENTRIES_COMMENT";
                            defaultValue = """false""";
                            class Values
                            {
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                    class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                            };
                    };
                    class generateBriefing
                    {
                            property = "ALiVE_MIL_C2ISTAR_generateBriefing";
                            displayName = "$STR_ALIVE_C2ISTAR_GENERATE_BRIEFING";
                            tooltip = "$STR_ALIVE_C2ISTAR_GENERATE_BRIEFING_COMMENT";
                            control = "Checkbox";
                            typeName = "BOOL";
                            expression = "_this setVariable ['generateBriefing', _value, true];";
                            defaultValue = "false";
                    };

                    // ---- Air reports -------------------------------------------------
                    class HDR_AIR_REPORTS : ALiVE_ModuleSubTitle { property = "ALiVE_mil_c2istar_HDR_AIR_REPORTS"; displayName = "$STR_ALIVE_HDR_AIR_REPORTS"; };
                    class reportEnemyAirLoss
                    {
                            property = "ALiVE_MIL_C2ISTAR_reportEnemyAirLoss";
                            displayName = "$STR_ALIVE_C2ISTAR_REPORT_AIR_LOSS";
                            tooltip = "$STR_ALIVE_C2ISTAR_REPORT_AIR_LOSS_COMMENT";
                            control = "Checkbox";
                            typeName = "BOOL";
                            expression = "_this setVariable ['reportEnemyAirLoss', _value, true];";
                            defaultValue = "true";
                    };
                    class reportEnemyAirAttack
                    {
                            property = "ALiVE_MIL_C2ISTAR_reportEnemyAirAttack";
                            displayName = "$STR_ALIVE_C2ISTAR_REPORT_AIR_ATTACK";
                            tooltip = "$STR_ALIVE_C2ISTAR_REPORT_AIR_ATTACK_COMMENT";
                            control = "Checkbox";
                            typeName = "BOOL";
                            expression = "_this setVariable ['reportEnemyAirAttack', _value, true];";
                            defaultValue = "true";
                    };
                    class reportAirSituation
                    {
                            property = "ALiVE_MIL_C2ISTAR_reportAirSituation";
                            displayName = "$STR_ALIVE_C2ISTAR_REPORT_AIR_SITUATION";
                            tooltip = "$STR_ALIVE_C2ISTAR_REPORT_AIR_SITUATION_COMMENT";
                            control = "Checkbox";
                            typeName = "BOOL";
                            expression = "_this setVariable ['reportAirSituation', _value, true];";
                            defaultValue = "true";
                    };
                    class airSituationNeedsATO
                    {
                            property = "ALiVE_MIL_C2ISTAR_airSituationNeedsATO";
                            displayName = "$STR_ALIVE_C2ISTAR_AIR_SITUATION_NEEDS_ATO";
                            tooltip = "$STR_ALIVE_C2ISTAR_AIR_SITUATION_NEEDS_ATO_COMMENT";
                            control = "Checkbox";
                            typeName = "BOOL";
                            expression = "_this setVariable ['airSituationNeedsATO', _value, true];";
                            defaultValue = "true";
                            ALiVE_showWhen[] = {{"reportAirSituation", "is", "true"}};
                    };
                    class airSituationAircraft : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_airSituationAircraft";
                            displayName = "$STR_ALIVE_C2ISTAR_AIR_SITUATION_AIRCRAFT";
                            tooltip = "$STR_ALIVE_C2ISTAR_AIR_SITUATION_AIRCRAFT_COMMENT";
                            defaultValue = """all""";
                            class Values
                            {
                                    class All      { name = "$STR_ALIVE_C2ISTAR_AIR_SITUATION_ALL";      value = "all"; };
                                    class Fighters { name = "$STR_ALIVE_C2ISTAR_AIR_SITUATION_FIGHTERS"; value = "fighters"; };
                            };
                            ALiVE_showWhen[] = {{"reportAirSituation", "is", "true"}};
                    };

                    // ---- Front line (Frontline commanders, Jman 11 Dec) ---------------
                    class HDR_FRONTLINE : ALiVE_ModuleSubTitle { property = "ALiVE_mil_c2istar_HDR_FRONTLINE"; displayName = "$STR_ALIVE_HDR_FRONT_LINE_MAP"; };
                    class frontLineShow : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_frontLineShow";
                            displayName = "$STR_ALIVE_C2ISTAR_FRONT_SHOW";
                            tooltip = "$STR_ALIVE_C2ISTAR_FRONT_SHOW_COMMENT";
                            defaultValue = """side""";
                            class Values
                            {
                                    class Side { name = "$STR_ALIVE_C2ISTAR_FRONT_SHOW_SIDE"; value = "side"; };
                                    class All  { name = "$STR_ALIVE_C2ISTAR_FRONT_SHOW_ALL";  value = "all"; };
                                    class Tablet { name = "$STR_ALIVE_C2ISTAR_FRONT_SHOW_TABLET"; value = "tablet"; };
                                    class Off  { name = "$STR_ALIVE_C2ISTAR_FRONT_SHOW_OFF";  value = "off"; };
                            };
                    };
                    // how the front looks (Jman 11 Dec: the mission maker sets it); defaults are mockup B
                    class frontLineWidth : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_frontLineWidth";
                            displayName = "$STR_ALIVE_C2ISTAR_FRONT_WIDTH";
                            tooltip = "$STR_ALIVE_C2ISTAR_FRONT_WIDTH_COMMENT";
                            defaultValue = """4""";
                            typeName = "NUMBER";
                            ALiVE_showWhen[] = {{"frontLineShow", "not", "off"}};
                    };
                    class frontLineMinWidth : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_frontLineMinWidth";
                            displayName = "$STR_ALIVE_C2ISTAR_FRONT_MIN_WIDTH";
                            tooltip = "$STR_ALIVE_C2ISTAR_FRONT_MIN_WIDTH_COMMENT";
                            defaultValue = """30""";
                            typeName = "NUMBER";
                            ALiVE_showWhen[] = {{"frontLineShow", "not", "off"}};
                    };
                    class frontLineAlpha : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_frontLineAlpha";
                            displayName = "$STR_ALIVE_C2ISTAR_FRONT_ALPHA";
                            tooltip = "$STR_ALIVE_C2ISTAR_FRONT_ALPHA_COMMENT";
                            defaultValue = """0.5""";
                            typeName = "NUMBER";
                            ALiVE_showWhen[] = {{"frontLineShow", "not", "off"}};
                    };
                    class frontLineStyle : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_frontLineStyle";
                            displayName = "$STR_ALIVE_C2ISTAR_FRONT_LINE_STYLE";
                            tooltip = "$STR_ALIVE_C2ISTAR_FRONT_LINE_STYLE_COMMENT";
                            defaultValue = """single""";
                            class Values
                            {
                                    class Single   { name = "$STR_ALIVE_C2ISTAR_FRONT_LINE_SINGLE";   value = "single"; };
                                    class TwoSided { name = "$STR_ALIVE_C2ISTAR_FRONT_LINE_TWOSIDED"; value = "twosided"; };
                            };
                            ALiVE_showWhen[] = {{"frontLineShow", "not", "off"}};
                    };
                    class frontOwnAlpha : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_frontOwnAlpha";
                            displayName = "$STR_ALIVE_C2ISTAR_FRONT_OWN_ALPHA";
                            tooltip = "$STR_ALIVE_C2ISTAR_FRONT_OWN_ALPHA_COMMENT";
                            defaultValue = """0.3""";
                            typeName = "NUMBER";
                            ALiVE_showWhen[] = {{"frontLineShow", "not", "off"}};
                    };
                    class frontEnemyStyle : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_frontEnemyStyle";
                            displayName = "$STR_ALIVE_C2ISTAR_FRONT_ENEMY_STYLE";
                            tooltip = "$STR_ALIVE_C2ISTAR_FRONT_ENEMY_STYLE_COMMENT";
                            defaultValue = """hatched""";
                            class Values
                            {
                                    class Hatched { name = "$STR_ALIVE_C2ISTAR_FRONT_ENEMY_HATCHED"; value = "hatched"; };
                                    class Filled  { name = "$STR_ALIVE_C2ISTAR_FRONT_ENEMY_FILLED";  value = "filled"; };
                                    class None    { name = "$STR_ALIVE_C2ISTAR_FRONT_ENEMY_NONE";    value = "none"; };
                            };
                            ALiVE_showWhen[] = {{"frontLineShow", "not", "off"}};
                    };
                    class frontEnemyAlpha : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_frontEnemyAlpha";
                            displayName = "$STR_ALIVE_C2ISTAR_FRONT_ENEMY_ALPHA";
                            tooltip = "$STR_ALIVE_C2ISTAR_FRONT_ENEMY_ALPHA_COMMENT";
                            defaultValue = """0.5""";
                            typeName = "NUMBER";
                            ALiVE_showWhen[] = {{"frontLineShow", "not", "off"}};
                    };
                    class frontPrevShow
                    {
                            property = "ALiVE_MIL_C2ISTAR_frontPrevShow";
                            displayName = "$STR_ALIVE_C2ISTAR_FRONT_PREV_SHOW";
                            tooltip = "$STR_ALIVE_C2ISTAR_FRONT_PREV_SHOW_COMMENT";
                            control = "Checkbox";
                            typeName = "BOOL";
                            expression = "_this setVariable ['frontPrevShow', _value, true];";
                            defaultValue = "true";
                            ALiVE_showWhen[] = {{"frontLineShow", "not", "off"}};
                    };
                    class frontPrevAlpha : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_frontPrevAlpha";
                            displayName = "$STR_ALIVE_C2ISTAR_FRONT_PREV_ALPHA";
                            tooltip = "$STR_ALIVE_C2ISTAR_FRONT_PREV_ALPHA_COMMENT";
                            defaultValue = """0.35""";
                            typeName = "NUMBER";
                            ALiVE_showWhen[] = {{"frontLineShow", "not", "off"}};
                    };
                    class frontArrowsShow
                    {
                            property = "ALiVE_MIL_C2ISTAR_frontArrowsShow";
                            displayName = "$STR_ALIVE_C2ISTAR_FRONT_ARROWS_SHOW";
                            tooltip = "$STR_ALIVE_C2ISTAR_FRONT_ARROWS_SHOW_COMMENT";
                            control = "Checkbox";
                            typeName = "BOOL";
                            expression = "_this setVariable ['frontArrowsShow', _value, true];";
                            defaultValue = "true";
                            ALiVE_showWhen[] = {{"frontLineShow", "not", "off"}};
                    };
                    class frontArrowsAlpha : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_frontArrowsAlpha";
                            displayName = "$STR_ALIVE_C2ISTAR_FRONT_ARROWS_ALPHA";
                            tooltip = "$STR_ALIVE_C2ISTAR_FRONT_ARROWS_ALPHA_COMMENT";
                            defaultValue = """0.6""";
                            typeName = "NUMBER";
                            ALiVE_showWhen[] = {{"frontLineShow", "not", "off"}};
                    };
                    class frontCellSize : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_frontCellSize";
                            displayName = "$STR_ALIVE_C2ISTAR_FRONT_CELL";
                            tooltip = "$STR_ALIVE_C2ISTAR_FRONT_CELL_COMMENT";
                            defaultValue = """200""";
                            typeName = "NUMBER";
                            ALiVE_showWhen[] = {{"frontLineShow", "not", "off"}};
                    };
                    class frontGroupsBend
                    {
                            property = "ALiVE_MIL_C2ISTAR_frontGroupsBend";
                            displayName = "$STR_ALIVE_C2ISTAR_FRONT_GROUPS_BEND";
                            tooltip = "$STR_ALIVE_C2ISTAR_FRONT_GROUPS_BEND_COMMENT";
                            control = "Checkbox";
                            typeName = "BOOL";
                            expression = "_this setVariable ['frontGroupsBend', _value, true];";
                            defaultValue = "true";
                            ALiVE_showWhen[] = {{"frontLineShow", "not", "off"}};
                    };
                    class frontMinMen : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_frontMinMen";
                            displayName = "$STR_ALIVE_C2ISTAR_FRONT_MIN_MEN";
                            tooltip = "$STR_ALIVE_C2ISTAR_FRONT_MIN_MEN_COMMENT";
                            defaultValue = """20""";
                            typeName = "NUMBER";
                            ALiVE_showWhen[] = {{"frontLineShow", "not", "off"}};
                    };
                    class frontClusterRadius : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_frontClusterRadius";
                            displayName = "$STR_ALIVE_C2ISTAR_FRONT_CLUSTER";
                            tooltip = "$STR_ALIVE_C2ISTAR_FRONT_CLUSTER_COMMENT";
                            defaultValue = """300""";
                            typeName = "NUMBER";
                            ALiVE_showWhen[] = {{"frontLineShow", "not", "off"}};
                    };
                    class frontGroupReach : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_frontGroupReach";
                            displayName = "$STR_ALIVE_C2ISTAR_FRONT_REACH";
                            tooltip = "$STR_ALIVE_C2ISTAR_FRONT_REACH_COMMENT";
                            defaultValue = """1000""";
                            typeName = "NUMBER";
                            ALiVE_showWhen[] = {{"frontLineShow", "not", "off"}};
                    };
                    class frontArmourWeight : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_frontArmourWeight";
                            displayName = "$STR_ALIVE_C2ISTAR_FRONT_ARMOUR";
                            tooltip = "$STR_ALIVE_C2ISTAR_FRONT_ARMOUR_COMMENT";
                            defaultValue = """8""";
                            typeName = "NUMBER";
                            ALiVE_showWhen[] = {{"frontLineShow", "not", "off"}};
                    };
                    class frontGroupForce : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_frontGroupForce";
                            displayName = "$STR_ALIVE_C2ISTAR_FRONT_GROUP_FORCE";
                            tooltip = "$STR_ALIVE_C2ISTAR_FRONT_GROUP_FORCE_COMMENT";
                            defaultValue = """0.25""";
                            typeName = "NUMBER";
                            ALiVE_showWhen[] = {{"frontLineShow", "not", "off"}};
                    };
                    class frontInterval : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_frontInterval";
                            displayName = "$STR_ALIVE_C2ISTAR_FRONT_INTERVAL";
                            tooltip = "$STR_ALIVE_C2ISTAR_FRONT_INTERVAL_COMMENT";
                            defaultValue = """60""";
                            typeName = "NUMBER";
                            ALiVE_showWhen[] = {{"frontLineShow", "not", "off"}};
                    };
                    class frontMinPocket : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_frontMinPocket";
                            displayName = "$STR_ALIVE_C2ISTAR_FRONT_MIN_POCKET";
                            tooltip = "$STR_ALIVE_C2ISTAR_FRONT_MIN_POCKET_COMMENT";
                            defaultValue = """4""";
                            typeName = "NUMBER";
                            ALiVE_showWhen[] = {{"frontLineShow", "not", "off"}};
                    };

                    // ---- Questioning and informants ----------------------------------
                    class HDR_QUESTIONING : ALiVE_ModuleSubTitle { property = "ALiVE_mil_c2istar_HDR_QUESTIONING"; displayName = "$STR_ALIVE_HDR_QUESTIONING_INFORMANTS"; };
                    class askFriendlies
                    {
                            property = "ALiVE_MIL_C2ISTAR_askFriendlies";
                            displayName = "$STR_ALIVE_C2ISTAR_ASK_FRIENDLIES";
                            tooltip = "$STR_ALIVE_C2ISTAR_ASK_FRIENDLIES_COMMENT";
                            control = "Checkbox";
                            typeName = "BOOL";
                            expression = "_this setVariable ['askFriendlies', _value, true];";
                            defaultValue = "true";
                    };
                    // Any percentage (#1077); missions saved with the old list's 0, 10, 25 or 50
                    // load into it unchanged
                    class aiSurrenderChance : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_aiSurrenderChance";
                            displayName = "$STR_ALIVE_C2ISTAR_AI_SURRENDER";
                            tooltip = "$STR_ALIVE_C2ISTAR_AI_SURRENDER_COMMENT";
                            defaultValue = """0""";
                            typeName = "NUMBER";
                    };
                    class fieldLieChance : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_fieldLieChance";
                            displayName = "$STR_ALIVE_C2ISTAR_FIELD_LIES";
                            tooltip = "$STR_ALIVE_C2ISTAR_FIELD_LIES_COMMENT";
                            defaultValue = """0""";
                            typeName = "NUMBER";
                    };
                    // A prison answer's task can be a hostage rescue or an HVT (Will501 on Discord, 23 Oct)
                    class intelTaskVariety : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_intelTaskVariety";
                            displayName = "$STR_ALIVE_C2ISTAR_INTEL_VARIETY";
                            tooltip = "$STR_ALIVE_C2ISTAR_INTEL_VARIETY_COMMENT";
                            defaultValue = """20""";
                            typeName = "NUMBER";
                            ALiVE_showWhen[] = {{"autoPlayerTasks", "is", "true"}};
                            ALiVE_showStyle = "dim";
                    };
                    // The kinds of Extract Informant (Will501 and NeisAEL on Discord, 23 Oct)
                    class informantExtractKind : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_informantExtractKind";
                            displayName = "$STR_ALIVE_C2ISTAR_EXTRACT_KIND";
                            tooltip = "$STR_ALIVE_C2ISTAR_EXTRACT_KIND_COMMENT";
                            defaultValue = """classic""";
                            class Values
                            {
                                    class Random  { name = "$STR_ALIVE_C2ISTAR_EXTRACT_RANDOM";  value = "random"; };
                                    class Hot     { name = "$STR_ALIVE_C2ISTAR_EXTRACT_HOT";     value = "hot"; };
                                    class Timed   { name = "$STR_ALIVE_C2ISTAR_EXTRACT_TIMED";   value = "timed"; };
                                    class Cold    { name = "$STR_ALIVE_C2ISTAR_EXTRACT_COLD";    value = "cold"; };
                                    class Classic { name = "$STR_ALIVE_C2ISTAR_EXTRACT_CLASSIC"; value = "classic"; default = 1; };
                            };
                    };
                    class informantHuntTime : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_informantHuntTime";
                            displayName = "$STR_ALIVE_C2ISTAR_HUNT_TIME";
                            tooltip = "$STR_ALIVE_C2ISTAR_HUNT_TIME_COMMENT";
                            defaultValue = """900""";
                            typeName = "NUMBER";
                            ALiVE_showWhen[] = {{"informantExtractKind", "is", {"timed", "random"}}};
                    };
                    // How players open Talk to soldier: ACE when it's loaded, the scroll wheel,
                    // or both, as Civilian Interaction UI does for civilians
                    class talkInterface : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_talkInterface";
                            displayName = "$STR_ALIVE_C2ISTAR_TALK_UI";
                            tooltip = "$STR_ALIVE_C2ISTAR_TALK_UI_COMMENT";
                            defaultValue = """AUTO""";
                            class Values
                            {
                                    class AUTO   { name = "$STR_ALIVE_C2ISTAR_TALK_UI_AUTO";   value = "AUTO"; default = 1; };
                                    class SCROLL { name = "$STR_ALIVE_C2ISTAR_TALK_UI_SCROLL"; value = "SCROLL"; };
                                    class ACE    { name = "$STR_ALIVE_C2ISTAR_TALK_UI_ACE";    value = "ACE"; };
                                    class BOTH   { name = "$STR_ALIVE_C2ISTAR_TALK_UI_BOTH";   value = "BOTH"; };
                            };
                    };

                    // ---- Friendly and sector markers ---------------------------------
                    class HDR_MAP_SECTORS : ALiVE_ModuleSubTitle { property = "ALiVE_mil_c2istar_HDR_MAP_SECTORS"; displayName = "$STR_ALIVE_HDR_FRIENDLY_SECTOR_MARKERS"; };
                    class friendlyIntel : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_friendlyIntel";
                            displayName = "$STR_ALIVE_C2ISTAR_FRIENDLY_INTEL";
                            tooltip = "$STR_ALIVE_C2ISTAR_FRIENDLY_INTEL_COMMENT";
                            defaultValue = """false""";
                            class Values
                            {
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                    class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                            };
                    };
                    class friendlyIntelRadius : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_friendlyIntelRadius";
                            displayName = "$STR_ALIVE_C2ISTAR_FRIENDLY_INTEL_RADIUS";
                            tooltip = "$STR_ALIVE_C2ISTAR_FRIENDLY_INTEL_RADIUS_COMMENT";
                            defaultValue = """2000""";
                            typeName = "NUMBER";
                            ALiVE_showWhen[] = {{"friendlyIntel", "is", "true"}};
                    };
                    class displayMilitarySectors : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_displayMilitarySectors";
                            displayName = "$STR_ALIVE_C2ISTAR_DISPLAY_MIL_SECTORS";
                            tooltip = "$STR_ALIVE_C2ISTAR_DISPLAY_MIL_SECTORS_COMMENT";
                            defaultValue = """false""";
                            class Values
                            {
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                    class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                            };
                    };
                    class displayPlayerSectors : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_displayPlayerSectors";
                            displayName = "$STR_ALIVE_C2ISTAR_DISPLAY_PLAYER_SECTORS";
                            tooltip = "$STR_ALIVE_C2ISTAR_DISPLAY_PLAYER_SECTORS_COMMENT";
                            defaultValue = """false""";
                            class Values
                            {
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                    class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                            };
                    };
                    // Refresh interval for the legacy sector / friendly / military / spotrep
                    // map markers driven by `ALIVE_fnc_militaryIntel`. Has no effect on the
                    // COP overlay further below — COP has its own internal Loop A (30s) and
                    // Loop B (60s) intervals defined in `cop/fnc_COPConfig.sqf`.
                    class runEvery: Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_runEvery";
                            displayName = "$STR_ALIVE_C2ISTAR_RUN_EVERY";
                            tooltip = "$STR_ALIVE_C2ISTAR_RUN_EVERY_COMMENT";
                            defaultValue = "2";
                            typeName = "NUMBER";
                            ALiVE_showWhenAny[] = {{"displayMilitarySectors", "is", "true"}, {"displayPlayerSectors", "is", "true"}};
                    };

                    // ---- T.R.A.C.E. --------------------------------------------------
                    // ELINT-style probability shading of likely enemy presence based on
                    // OPCOM activity patterns. Separate code path from both legacy
                    // spotreps and the COP overlay.
                    class HDR_TRACE : ALiVE_ModuleSubTitle { property = "ALiVE_mil_c2istar_HDR_TRACE"; displayName = "$STR_ALIVE_HDR_T_R_A_C_E_PROBABILITY_SHADING"; };
                    class displayTraceGrid : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_displayTraceGrid";
                            displayName = "$STR_ALIVE_C2ISTAR_DISPLAY_TRACEGRID";
                            tooltip = "$STR_ALIVE_C2ISTAR_DISPLAY_TRACEGRID_COMMENT";
                            defaultValue = """None""";
                            class Values
                            {
                                    class None       { name = "$STR_ALIVE_OPT_NONE";       value = "None"; };
                                    class Solid      { name = "$STR_ALIVE_OPT_SOLID";      value = "Solid"; };
                                    class Horizontal { name = "$STR_ALIVE_OPT_HORIZONTAL"; value = "Horizontal"; };
                                    class Vertical   { name = "$STR_ALIVE_OPT_VERTICAL";   value = "Vertical"; };
                                    class FDiagonal  { name = "$STR_ALIVE_OPT_F_DIAGONAL"; value = "FDiagonal"; };
                                    class BDiagonal  { name = "$STR_ALIVE_OPT_B_DIAGONAL"; value = "BDiagonal"; };
                                    class Cross      { name = "$STR_ALIVE_OPT_CROSS";      value = "Cross"; };
                            };
                    };

                    // ---- COP: the last block, so Commander Intel Mode at Off removes all of it ----
                    // Per-frame map-overlay rendering of commander intel: enemy clusters,
                    // BFT (friendly profile positions), objective control state, and
                    // asymmetric activity zones. Data feed comes from each side's OPCOM
                    // module — place a `mil_opcom` for every side you want intel from.
                    // Independent of the legacy spotrep / diary / sector toggles above.
                    class HDR_COP : ALiVE_ModuleSubTitle { property = "ALiVE_mil_c2istar_HDR_COP"; displayName = "$STR_ALIVE_HDR_COP_COMMON_OPERATIONAL_PICTURE"; };
                    class commanderIntelMode : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_commanderIntelMode";
                            displayName = "$STR_ALIVE_C2ISTAR_COP_MODE";
                            tooltip = "$STR_ALIVE_C2ISTAR_COP_MODE_COMMENT";
                            defaultValue = """Off""";
                            class Values
                            {
                                    class Off      { name = "$STR_ALIVE_C2ISTAR_COP_MODE_OFF";      value = "Off"; };
                                    class Basic    { name = "$STR_ALIVE_C2ISTAR_COP_MODE_BASIC";    value = "Basic"; };
                                    class Partial  { name = "$STR_ALIVE_C2ISTAR_COP_MODE_PARTIAL";  value = "Partial"; };
                                    class Full     { name = "$STR_ALIVE_C2ISTAR_COP_MODE_FULL";     value = "Full"; };
                                    class Advanced { name = "$STR_ALIVE_C2ISTAR_COP_MODE_ADVANCED"; value = "Advanced"; };
                            };
                    };
                    class copCommandViewEnabled : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_copCommandViewEnabled";
                            displayName = "$STR_ALIVE_C2ISTAR_COP_COMMAND_VIEW";
                            tooltip = "$STR_ALIVE_C2ISTAR_COP_COMMAND_VIEW_COMMENT";
                            defaultValue = """false""";
                            class Values
                            {
                                    class No  { name = "$STR_ALIVE_C2ISTAR_COP_COMMAND_VIEW_NO";  value = "false"; default = 1; };
                                    class Yes { name = "$STR_ALIVE_C2ISTAR_COP_COMMAND_VIEW_YES"; value = "true"; };
                            };
                            ALiVE_showWhen[] = {{"commanderIntelMode", "not", "off"}};
                    };
                    class copAnchorDistance : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_copAnchorDistance";
                            displayName = "$STR_ALIVE_C2ISTAR_COP_ANCHOR_DISTANCE";
                            tooltip = "$STR_ALIVE_C2ISTAR_COP_ANCHOR_DISTANCE_COMMENT";
                            defaultValue = "1000";
                            typeName = "NUMBER";
                            ALiVE_showWhen[] = {{"commanderIntelMode", "not", "off"}};
                    };
                    class copUpdateInterval : Edit
                    {
                            property = "ALiVE_MIL_C2ISTAR_copUpdateInterval";
                            displayName = "$STR_ALIVE_C2ISTAR_COP_UPDATE_INTERVAL";
                            tooltip = "$STR_ALIVE_C2ISTAR_COP_UPDATE_INTERVAL_COMMENT";
                            defaultValue = """60""";
                            typeName = "NUMBER";
                            ALiVE_showWhen[] = {{"commanderIntelMode", "not", "off"}};
                    };
                    class copDisplaySides
                    {
                            property      = "ALiVE_MIL_C2ISTAR_copDisplaySides";
                            displayName   = "$STR_ALIVE_C2ISTAR_COP_DISPLAY_SIDES";
                            tooltip       = "$STR_ALIVE_C2ISTAR_COP_DISPLAY_SIDES_COMMENT";
                            control       = "ALiVE_C2ISTARCopSidesChoice";
                            typeName      = "STRING";
                            expression    = "_this setVariable ['copDisplaySides', _value];";
                            defaultValue  = """""";
                            // its own control (Cfg3DEN.hpp): Eden ignores load / save set here
                            ALiVE_showWhen[] = {{"commanderIntelMode", "not", "off"}};
                    };

                    // ---- COP layers --------------------------------------------------
                    class HDR_COP_LAYERS : ALiVE_ModuleSubTitle { property = "ALiVE_mil_c2istar_HDR_COP_LAYERS"; displayName = "$STR_ALIVE_HDR_COP_LAYERS"; ALiVE_showWhen[] = {{"commanderIntelMode", "not", "off"}}; };
                    // Auto / On / Off like the other layers. It was Yes / No with Yes the default,
                    // written before the Commander Intel Mode tier, so the tier could never turn it
                    // off. A mission saved with Yes or No reads as On or Off, unchanged.
                    class copShowBft : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_copShowBft";
                            displayName = "$STR_ALIVE_C2ISTAR_COP_SHOW_BFT";
                            tooltip = "$STR_ALIVE_C2ISTAR_COP_SHOW_BFT_COMMENT";
                            defaultValue = """auto""";
                            typeName = "STRING";
                            expression = "_this setVariable ['copShowBft', _value];";
                            class Values
                            {
                                    class Auto { name = "$STR_ALIVE_C2ISTAR_COP_LAYER_AUTO"; value = "auto"; default = 1; };
                                    class On   { name = "$STR_ALIVE_C2ISTAR_COP_LAYER_ON";   value = "on"; };
                                    class Off  { name = "$STR_ALIVE_C2ISTAR_COP_LAYER_OFF";  value = "off"; };
                            };
                    };
                    class copLayerAxisArrows : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_copLayerAxisArrows";
                            displayName = "$STR_ALIVE_C2ISTAR_COP_LAYER_AXIS";
                            tooltip = "$STR_ALIVE_C2ISTAR_COP_LAYER_AXIS_COMMENT";
                            defaultValue = """auto""";
                            typeName = "STRING";
                            expression = "_this setVariable ['copLayerAxisArrows', _value];";
                            class Values
                            {
                                    class Auto { name = "$STR_ALIVE_C2ISTAR_COP_LAYER_AUTO"; value = "auto"; default = 1; };
                                    class On   { name = "$STR_ALIVE_C2ISTAR_COP_LAYER_ON";   value = "on"; };
                                    class Off  { name = "$STR_ALIVE_C2ISTAR_COP_LAYER_OFF";  value = "off"; };
                            };
                    };
                    // Per-layer visibility overrides. Each is Auto / On / Off:
                    //   Auto = follow the COP Mode preset (default, behaviour unchanged)
                    //   On / Off = override the preset for just this one layer.
                    // COP Mode "Off" still disables the whole overlay regardless.
                    class copLayerEnemies : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_copLayerEnemies";
                            displayName = "$STR_ALIVE_C2ISTAR_COP_LAYER_ENEMIES";
                            tooltip = "$STR_ALIVE_C2ISTAR_COP_LAYER_ENEMIES_COMMENT";
                            defaultValue = """auto""";
                            typeName = "STRING";
                            expression = "_this setVariable ['copLayerEnemies', _value];";
                            class Values
                            {
                                    class Auto { name = "$STR_ALIVE_C2ISTAR_COP_LAYER_AUTO"; value = "auto"; default = 1; };
                                    class On   { name = "$STR_ALIVE_C2ISTAR_COP_LAYER_ON";   value = "on"; };
                                    class Off  { name = "$STR_ALIVE_C2ISTAR_COP_LAYER_OFF";  value = "off"; };
                            };
                    };

                    // ---- COP insurgency layers ---------------------------------------
                    class HDR_COP_ASYM : ALiVE_ModuleSubTitle { property = "ALiVE_mil_c2istar_HDR_COP_ASYM"; displayName = "$STR_ALIVE_HDR_COP_INSURGENCY_LAYERS"; ALiVE_showWhen[] = {{"commanderIntelMode", "not", "off"}}; };
                    class commanderIntelAsymmetric : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_commanderIntelAsymmetric";
                            displayName = "$STR_ALIVE_C2ISTAR_COP_ASYM";
                            tooltip = "$STR_ALIVE_C2ISTAR_COP_ASYM_COMMENT";
                            defaultValue = """false""";
                            class Values
                            {
                                    class No  { name = "$STR_ALIVE_C2ISTAR_COP_ASYM_NO";  value = "false"; };
                                    class Yes { name = "$STR_ALIVE_C2ISTAR_COP_ASYM_YES"; value = "true"; };
                            };
                    };
                    class copLayerSentiment : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_copLayerSentiment";
                            displayName = "$STR_ALIVE_C2ISTAR_COP_LAYER_SENTIMENT";
                            tooltip = "$STR_ALIVE_C2ISTAR_COP_LAYER_SENTIMENT_COMMENT";
                            defaultValue = """auto""";
                            typeName = "STRING";
                            expression = "_this setVariable ['copLayerSentiment', _value];";
                            class Values
                            {
                                    class Auto { name = "$STR_ALIVE_C2ISTAR_COP_LAYER_AUTO"; value = "auto"; default = 1; };
                                    class On   { name = "$STR_ALIVE_C2ISTAR_COP_LAYER_ON";   value = "on"; };
                                    class Off  { name = "$STR_ALIVE_C2ISTAR_COP_LAYER_OFF";  value = "off"; };
                            };
                            ALiVE_showWhen[] = {{"commanderIntelAsymmetric", "is", "true"}};
                    };
                    class copLayerActivity : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_copLayerActivity";
                            displayName = "$STR_ALIVE_C2ISTAR_COP_LAYER_ACTIVITY";
                            tooltip = "$STR_ALIVE_C2ISTAR_COP_LAYER_ACTIVITY_COMMENT";
                            defaultValue = """auto""";
                            typeName = "STRING";
                            expression = "_this setVariable ['copLayerActivity', _value];";
                            class Values
                            {
                                    class Auto { name = "$STR_ALIVE_C2ISTAR_COP_LAYER_AUTO"; value = "auto"; default = 1; };
                                    class On   { name = "$STR_ALIVE_C2ISTAR_COP_LAYER_ON";   value = "on"; };
                                    class Off  { name = "$STR_ALIVE_C2ISTAR_COP_LAYER_OFF";  value = "off"; };
                            };
                            ALiVE_showWhen[] = {{"commanderIntelAsymmetric", "is", "true"}};
                    };
                    // Legacy Eden attribute preserved as hidden so the migration shim
                    // in fnc_C2ISTAR.sqf can still read its value off existing missions
                    // (a true legacy setting auto-maps to commanderIntelMode="Advanced"
                    // when the new attribute is at its default "Off"). New missions
                    // should configure via commanderIntelMode instead.
                    class enableLiveCommanderIntel
                    {
                            property = "ALiVE_MIL_C2ISTAR_enableLiveCommanderIntel";
                            displayName = "";
                            control = "ALiVE_HiddenAttribute";
                            typeName = "STRING";
                            expression = "_this setVariable ['enableLiveCommanderIntel', _value];";
                            defaultValue = """false""";
                    };

                    // ---- COP markers -------------------------------------------------
                    // Per-state Show toggles for the OPCOM objective overlay
                    // (Attack / Defend / Recon / Reserve / Held). These mirror
                    // OPCOM's opcom_state / tacom_state; COP renders them. Held
                    // additionally gets colour + icon styling below (its colour
                    // values are Arma CfgMarkerColors class names).
                    class HDR_OBJ_MARKERS : ALiVE_ModuleSubTitle { property = "ALiVE_mil_c2istar_HDR_OBJ_MARKERS"; displayName = "$STR_ALIVE_HDR_COP_MARKERS"; ALiVE_showWhen[] = {{"commanderIntelMode", "not", "off"}}; };
                    class copShowAttack : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_copShowAttack";
                            displayName = "$STR_ALIVE_C2ISTAR_COP_SHOW_ATTACK";
                            tooltip = "$STR_ALIVE_C2ISTAR_COP_SHOW_ATTACK_COMMENT";
                            defaultValue = """true""";
                            typeName = "STRING";
                            expression = "_this setVariable ['copShowAttack', _value];";
                            class Values { class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; default = 1; }; class No { name = "$STR_ALIVE_OPT_NO"; value = "false"; }; };
                    };
                    class copAttackColour : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_copAttackColour";
                            displayName = "$STR_ALIVE_C2ISTAR_COP_ATTACK_COLOUR";
                            tooltip = "$STR_ALIVE_C2ISTAR_COP_ATTACK_COLOUR_COMMENT";
                            defaultValue = """ColorRed""";
                            typeName = "STRING";
                            expression = "_this setVariable ['copAttackColour', _value];";
                            class Values
                            {
                                    class Black       { name = "$STR_ALIVE_OPT_BLACK";        value = "ColorBlack"; };
                                    class Grey        { name = "$STR_ALIVE_OPT_GREY";         value = "ColorGrey"; };
                                    class Red         { name = "$STR_ALIVE_OPT_RED";          value = "ColorRed"; default = 1; };
                                    class Brown       { name = "$STR_ALIVE_OPT_BROWN";        value = "ColorBrown"; };
                                    class Orange      { name = "$STR_ALIVE_OPT_ORANGE";       value = "ColorOrange"; };
                                    class Yellow      { name = "$STR_ALIVE_OPT_YELLOW";       value = "ColorYellow"; };
                                    class Khaki       { name = "$STR_ALIVE_OPT_KHAKI";        value = "ColorKhaki"; };
                                    class Green       { name = "$STR_ALIVE_OPT_GREEN";        value = "ColorGreen"; };
                                    class Blue        { name = "$STR_ALIVE_OPT_BLUE";         value = "ColorBlue"; };
                                    class Pink        { name = "$STR_ALIVE_OPT_PINK";         value = "ColorPink"; };
                                    class White       { name = "$STR_ALIVE_OPT_WHITE";        value = "ColorWhite"; };
                                    class BLUFOR      { name = "BLUFOR";       value = "ColorWEST"; };
                                    class OPFOR       { name = "OPFOR";        value = "ColorEAST"; };
                                    class Independent { name = "$STR_ALIVE_OPT_INDEPENDENT";  value = "ColorGUER"; };
                                    class Civilian    { name = "$STR_ALIVE_OPT_CIVILIAN";     value = "ColorCIV"; };
                                    class Unknown     { name = "$STR_ALIVE_OPT_UNKNOWN_SIDE"; value = "ColorUNKNOWN"; };
                            };
                            ALiVE_showWhenAny[] = {{"copShowAttack", "is", "true"}, {"copLayerAxisArrows", "not", "off"}};
                    };
                    class copAttackIcon : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_copAttackIcon";
                            displayName = "$STR_ALIVE_C2ISTAR_COP_ATTACK_ICON";
                            tooltip = "$STR_ALIVE_C2ISTAR_COP_ATTACK_ICON_COMMENT";
                            defaultValue = """none""";
                            typeName = "STRING";
                            expression = "_this setVariable ['copAttackIcon', _value];";
                            class Values
                            {
                                    class None         { name = "$STR_ALIVE_OPT_NONE";            value = "none"; default = 1; };
                                    class Objective    { name = "$STR_ALIVE_OPT_CROSS_IN_CIRCLE"; value = "objective"; };
                                    class Dot          { name = "$STR_ALIVE_OPT_DOT";             value = "dot"; };
                                    class Flag         { name = "$STR_ALIVE_OPT_FLAG";            value = "flag"; };
                                    class Box          { name = "$STR_ALIVE_OPT_BOX";             value = "box"; };
                                    class Installation { name = "$STR_ALIVE_OPT_INSTALLATION";    value = "install"; };
                                    class Warning      { name = "$STR_ALIVE_OPT_WARNING";         value = "warning"; };
                            };
                            ALiVE_showWhen[] = {{"copShowAttack", "is", "true"}};
                    };
                    class copShowDefend : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_copShowDefend";
                            displayName = "$STR_ALIVE_C2ISTAR_COP_SHOW_DEFEND";
                            tooltip = "$STR_ALIVE_C2ISTAR_COP_SHOW_DEFEND_COMMENT";
                            defaultValue = """true""";
                            typeName = "STRING";
                            expression = "_this setVariable ['copShowDefend', _value];";
                            class Values { class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; default = 1; }; class No { name = "$STR_ALIVE_OPT_NO"; value = "false"; }; };
                    };
                    class copDefendColour : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_copDefendColour";
                            displayName = "$STR_ALIVE_C2ISTAR_COP_DEFEND_COLOUR";
                            tooltip = "$STR_ALIVE_C2ISTAR_COP_DEFEND_COLOUR_COMMENT";
                            defaultValue = """ColorBrown""";
                            typeName = "STRING";
                            expression = "_this setVariable ['copDefendColour', _value];";
                            class Values
                            {
                                    class Black       { name = "$STR_ALIVE_OPT_BLACK";        value = "ColorBlack"; };
                                    class Grey        { name = "$STR_ALIVE_OPT_GREY";         value = "ColorGrey"; };
                                    class Red         { name = "$STR_ALIVE_OPT_RED";          value = "ColorRed"; };
                                    class Brown       { name = "$STR_ALIVE_OPT_BROWN";        value = "ColorBrown"; default = 1; };
                                    class Orange      { name = "$STR_ALIVE_OPT_ORANGE";       value = "ColorOrange"; };
                                    class Yellow      { name = "$STR_ALIVE_OPT_YELLOW";       value = "ColorYellow"; };
                                    class Khaki       { name = "$STR_ALIVE_OPT_KHAKI";        value = "ColorKhaki"; };
                                    class Green       { name = "$STR_ALIVE_OPT_GREEN";        value = "ColorGreen"; };
                                    class Blue        { name = "$STR_ALIVE_OPT_BLUE";         value = "ColorBlue"; };
                                    class Pink        { name = "$STR_ALIVE_OPT_PINK";         value = "ColorPink"; };
                                    class White       { name = "$STR_ALIVE_OPT_WHITE";        value = "ColorWhite"; };
                                    class BLUFOR      { name = "BLUFOR";       value = "ColorWEST"; };
                                    class OPFOR       { name = "OPFOR";        value = "ColorEAST"; };
                                    class Independent { name = "$STR_ALIVE_OPT_INDEPENDENT";  value = "ColorGUER"; };
                                    class Civilian    { name = "$STR_ALIVE_OPT_CIVILIAN";     value = "ColorCIV"; };
                                    class Unknown     { name = "$STR_ALIVE_OPT_UNKNOWN_SIDE"; value = "ColorUNKNOWN"; };
                            };
                            ALiVE_showWhen[] = {{"copShowDefend", "is", "true"}};
                    };
                    class copDefendIcon : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_copDefendIcon";
                            displayName = "$STR_ALIVE_C2ISTAR_COP_DEFEND_ICON";
                            tooltip = "$STR_ALIVE_C2ISTAR_COP_DEFEND_ICON_COMMENT";
                            defaultValue = """none""";
                            typeName = "STRING";
                            expression = "_this setVariable ['copDefendIcon', _value];";
                            class Values
                            {
                                    class None         { name = "$STR_ALIVE_OPT_NONE";            value = "none"; default = 1; };
                                    class Objective    { name = "$STR_ALIVE_OPT_CROSS_IN_CIRCLE"; value = "objective"; };
                                    class Dot          { name = "$STR_ALIVE_OPT_DOT";             value = "dot"; };
                                    class Flag         { name = "$STR_ALIVE_OPT_FLAG";            value = "flag"; };
                                    class Box          { name = "$STR_ALIVE_OPT_BOX";             value = "box"; };
                                    class Installation { name = "$STR_ALIVE_OPT_INSTALLATION";    value = "install"; };
                                    class Warning      { name = "$STR_ALIVE_OPT_WARNING";         value = "warning"; };
                            };
                            ALiVE_showWhen[] = {{"copShowDefend", "is", "true"}};
                    };
                    class copShowRecon : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_copShowRecon";
                            displayName = "$STR_ALIVE_C2ISTAR_COP_SHOW_RECON";
                            tooltip = "$STR_ALIVE_C2ISTAR_COP_SHOW_RECON_COMMENT";
                            defaultValue = """true""";
                            typeName = "STRING";
                            expression = "_this setVariable ['copShowRecon', _value];";
                            class Values { class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; default = 1; }; class No { name = "$STR_ALIVE_OPT_NO"; value = "false"; }; };
                    };
                    class copReconColour : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_copReconColour";
                            displayName = "$STR_ALIVE_C2ISTAR_COP_RECON_COLOUR";
                            tooltip = "$STR_ALIVE_C2ISTAR_COP_RECON_COLOUR_COMMENT";
                            defaultValue = """ColorYellow""";
                            typeName = "STRING";
                            expression = "_this setVariable ['copReconColour', _value];";
                            class Values
                            {
                                    class Black       { name = "$STR_ALIVE_OPT_BLACK";        value = "ColorBlack"; };
                                    class Grey        { name = "$STR_ALIVE_OPT_GREY";         value = "ColorGrey"; };
                                    class Red         { name = "$STR_ALIVE_OPT_RED";          value = "ColorRed"; };
                                    class Brown       { name = "$STR_ALIVE_OPT_BROWN";        value = "ColorBrown"; };
                                    class Orange      { name = "$STR_ALIVE_OPT_ORANGE";       value = "ColorOrange"; };
                                    class Yellow      { name = "$STR_ALIVE_OPT_YELLOW";       value = "ColorYellow"; default = 1; };
                                    class Khaki       { name = "$STR_ALIVE_OPT_KHAKI";        value = "ColorKhaki"; };
                                    class Green       { name = "$STR_ALIVE_OPT_GREEN";        value = "ColorGreen"; };
                                    class Blue        { name = "$STR_ALIVE_OPT_BLUE";         value = "ColorBlue"; };
                                    class Pink        { name = "$STR_ALIVE_OPT_PINK";         value = "ColorPink"; };
                                    class White       { name = "$STR_ALIVE_OPT_WHITE";        value = "ColorWhite"; };
                                    class BLUFOR      { name = "BLUFOR";       value = "ColorWEST"; };
                                    class OPFOR       { name = "OPFOR";        value = "ColorEAST"; };
                                    class Independent { name = "$STR_ALIVE_OPT_INDEPENDENT";  value = "ColorGUER"; };
                                    class Civilian    { name = "$STR_ALIVE_OPT_CIVILIAN";     value = "ColorCIV"; };
                                    class Unknown     { name = "$STR_ALIVE_OPT_UNKNOWN_SIDE"; value = "ColorUNKNOWN"; };
                            };
                            ALiVE_showWhen[] = {{"copShowRecon", "is", "true"}};
                    };
                    class copReconIcon : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_copReconIcon";
                            displayName = "$STR_ALIVE_C2ISTAR_COP_RECON_ICON";
                            tooltip = "$STR_ALIVE_C2ISTAR_COP_RECON_ICON_COMMENT";
                            defaultValue = """none""";
                            typeName = "STRING";
                            expression = "_this setVariable ['copReconIcon', _value];";
                            class Values
                            {
                                    class None         { name = "$STR_ALIVE_OPT_NONE";            value = "none"; default = 1; };
                                    class Objective    { name = "$STR_ALIVE_OPT_CROSS_IN_CIRCLE"; value = "objective"; };
                                    class Dot          { name = "$STR_ALIVE_OPT_DOT";             value = "dot"; };
                                    class Flag         { name = "$STR_ALIVE_OPT_FLAG";            value = "flag"; };
                                    class Box          { name = "$STR_ALIVE_OPT_BOX";             value = "box"; };
                                    class Installation { name = "$STR_ALIVE_OPT_INSTALLATION";    value = "install"; };
                                    class Warning      { name = "$STR_ALIVE_OPT_WARNING";         value = "warning"; };
                            };
                            ALiVE_showWhen[] = {{"copShowRecon", "is", "true"}};
                    };
                    class copShowReserve : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_copShowReserve";
                            displayName = "$STR_ALIVE_C2ISTAR_COP_SHOW_RESERVE";
                            tooltip = "$STR_ALIVE_C2ISTAR_COP_SHOW_RESERVE_COMMENT";
                            defaultValue = """false""";
                            typeName = "STRING";
                            expression = "_this setVariable ['copShowReserve', _value];";
                            class Values { class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; }; class No { name = "$STR_ALIVE_OPT_NO"; value = "false"; default = 1; }; };
                    };
                    class copReserveColour : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_copReserveColour";
                            displayName = "$STR_ALIVE_C2ISTAR_COP_RESERVE_COLOUR";
                            tooltip = "$STR_ALIVE_C2ISTAR_COP_RESERVE_COLOUR_COMMENT";
                            defaultValue = """ColorGrey""";
                            typeName = "STRING";
                            expression = "_this setVariable ['copReserveColour', _value];";
                            class Values
                            {
                                    class Black       { name = "$STR_ALIVE_OPT_BLACK";        value = "ColorBlack"; };
                                    class Grey        { name = "$STR_ALIVE_OPT_GREY";         value = "ColorGrey"; default = 1; };
                                    class Red         { name = "$STR_ALIVE_OPT_RED";          value = "ColorRed"; };
                                    class Brown       { name = "$STR_ALIVE_OPT_BROWN";        value = "ColorBrown"; };
                                    class Orange      { name = "$STR_ALIVE_OPT_ORANGE";       value = "ColorOrange"; };
                                    class Yellow      { name = "$STR_ALIVE_OPT_YELLOW";       value = "ColorYellow"; };
                                    class Khaki       { name = "$STR_ALIVE_OPT_KHAKI";        value = "ColorKhaki"; };
                                    class Green       { name = "$STR_ALIVE_OPT_GREEN";        value = "ColorGreen"; };
                                    class Blue        { name = "$STR_ALIVE_OPT_BLUE";         value = "ColorBlue"; };
                                    class Pink        { name = "$STR_ALIVE_OPT_PINK";         value = "ColorPink"; };
                                    class White       { name = "$STR_ALIVE_OPT_WHITE";        value = "ColorWhite"; };
                                    class BLUFOR      { name = "BLUFOR";       value = "ColorWEST"; };
                                    class OPFOR       { name = "OPFOR";        value = "ColorEAST"; };
                                    class Independent { name = "$STR_ALIVE_OPT_INDEPENDENT";  value = "ColorGUER"; };
                                    class Civilian    { name = "$STR_ALIVE_OPT_CIVILIAN";     value = "ColorCIV"; };
                                    class Unknown     { name = "$STR_ALIVE_OPT_UNKNOWN_SIDE"; value = "ColorUNKNOWN"; };
                            };
                            ALiVE_showWhen[] = {{"copShowReserve", "is", "true"}};
                    };
                    class copReserveIcon : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_copReserveIcon";
                            displayName = "$STR_ALIVE_C2ISTAR_COP_RESERVE_ICON";
                            tooltip = "$STR_ALIVE_C2ISTAR_COP_RESERVE_ICON_COMMENT";
                            defaultValue = """none""";
                            typeName = "STRING";
                            expression = "_this setVariable ['copReserveIcon', _value];";
                            class Values
                            {
                                    class None         { name = "$STR_ALIVE_OPT_NONE";            value = "none"; default = 1; };
                                    class Objective    { name = "$STR_ALIVE_OPT_CROSS_IN_CIRCLE"; value = "objective"; };
                                    class Dot          { name = "$STR_ALIVE_OPT_DOT";             value = "dot"; };
                                    class Flag         { name = "$STR_ALIVE_OPT_FLAG";            value = "flag"; };
                                    class Box          { name = "$STR_ALIVE_OPT_BOX";             value = "box"; };
                                    class Installation { name = "$STR_ALIVE_OPT_INSTALLATION";    value = "install"; };
                                    class Warning      { name = "$STR_ALIVE_OPT_WARNING";         value = "warning"; };
                            };
                            ALiVE_showWhen[] = {{"copShowReserve", "is", "true"}};
                    };
                    class copShowHeld : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_copShowHeld";
                            displayName = "$STR_ALIVE_C2ISTAR_COP_SHOW_HELD";
                            tooltip = "$STR_ALIVE_C2ISTAR_COP_SHOW_HELD_COMMENT";
                            defaultValue = """true""";
                            typeName = "STRING";
                            expression = "_this setVariable ['copShowHeld', _value];";
                            class Values
                            {
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; default = 1; };
                                    class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                            };
                    };
                    // Held colour is split per holding side so friendly /
                    // enemy / independent held objectives are distinguishable.
                    // Absolute side colours: Blufor-held always draws in the
                    // Blufor colour regardless of who is viewing the COP.
                    class copHeldColourWest : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_copHeldColourWest";
                            displayName = "$STR_ALIVE_C2ISTAR_COP_HELD_COLOUR_WEST";
                            tooltip = "$STR_ALIVE_C2ISTAR_COP_HELD_COLOUR_WEST_COMMENT";
                            defaultValue = """ColorWEST""";
                            typeName = "STRING";
                            expression = "_this setVariable ['copHeldColourWest', _value];";
                            class Values
                            {
                                    class Black       { name = "$STR_ALIVE_OPT_BLACK";        value = "ColorBlack"; };
                                    class Grey        { name = "$STR_ALIVE_OPT_GREY";         value = "ColorGrey"; };
                                    class Red         { name = "$STR_ALIVE_OPT_RED";          value = "ColorRed"; };
                                    class Brown       { name = "$STR_ALIVE_OPT_BROWN";        value = "ColorBrown"; };
                                    class Orange      { name = "$STR_ALIVE_OPT_ORANGE";       value = "ColorOrange"; };
                                    class Yellow      { name = "$STR_ALIVE_OPT_YELLOW";       value = "ColorYellow"; };
                                    class Khaki       { name = "$STR_ALIVE_OPT_KHAKI";        value = "ColorKhaki"; };
                                    class Green       { name = "$STR_ALIVE_OPT_GREEN";        value = "ColorGreen"; };
                                    class Blue        { name = "$STR_ALIVE_OPT_BLUE";         value = "ColorBlue"; };
                                    class Pink        { name = "$STR_ALIVE_OPT_PINK";         value = "ColorPink"; };
                                    class White       { name = "$STR_ALIVE_OPT_WHITE";        value = "ColorWhite"; };
                                    class BLUFOR      { name = "BLUFOR";       value = "ColorWEST"; default = 1; };
                                    class OPFOR       { name = "OPFOR";        value = "ColorEAST"; };
                                    class Independent { name = "$STR_ALIVE_OPT_INDEPENDENT";  value = "ColorGUER"; };
                                    class Civilian    { name = "$STR_ALIVE_OPT_CIVILIAN";     value = "ColorCIV"; };
                                    class Unknown     { name = "$STR_ALIVE_OPT_UNKNOWN_SIDE"; value = "ColorUNKNOWN"; };
                            };
                            ALiVE_showWhen[] = {{"copShowHeld", "is", "true"}};
                    };
                    class copHeldColourEast : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_copHeldColourEast";
                            displayName = "$STR_ALIVE_C2ISTAR_COP_HELD_COLOUR_EAST";
                            tooltip = "$STR_ALIVE_C2ISTAR_COP_HELD_COLOUR_EAST_COMMENT";
                            defaultValue = """ColorEAST""";
                            typeName = "STRING";
                            expression = "_this setVariable ['copHeldColourEast', _value];";
                            class Values
                            {
                                    class Black       { name = "$STR_ALIVE_OPT_BLACK";        value = "ColorBlack"; };
                                    class Grey        { name = "$STR_ALIVE_OPT_GREY";         value = "ColorGrey"; };
                                    class Red         { name = "$STR_ALIVE_OPT_RED";          value = "ColorRed"; };
                                    class Brown       { name = "$STR_ALIVE_OPT_BROWN";        value = "ColorBrown"; };
                                    class Orange      { name = "$STR_ALIVE_OPT_ORANGE";       value = "ColorOrange"; };
                                    class Yellow      { name = "$STR_ALIVE_OPT_YELLOW";       value = "ColorYellow"; };
                                    class Khaki       { name = "$STR_ALIVE_OPT_KHAKI";        value = "ColorKhaki"; };
                                    class Green       { name = "$STR_ALIVE_OPT_GREEN";        value = "ColorGreen"; };
                                    class Blue        { name = "$STR_ALIVE_OPT_BLUE";         value = "ColorBlue"; };
                                    class Pink        { name = "$STR_ALIVE_OPT_PINK";         value = "ColorPink"; };
                                    class White       { name = "$STR_ALIVE_OPT_WHITE";        value = "ColorWhite"; };
                                    class BLUFOR      { name = "BLUFOR";       value = "ColorWEST"; };
                                    class OPFOR       { name = "OPFOR";        value = "ColorEAST"; default = 1; };
                                    class Independent { name = "$STR_ALIVE_OPT_INDEPENDENT";  value = "ColorGUER"; };
                                    class Civilian    { name = "$STR_ALIVE_OPT_CIVILIAN";     value = "ColorCIV"; };
                                    class Unknown     { name = "$STR_ALIVE_OPT_UNKNOWN_SIDE"; value = "ColorUNKNOWN"; };
                            };
                            ALiVE_showWhen[] = {{"copShowHeld", "is", "true"}};
                    };
                    class copHeldColourGuer : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_copHeldColourGuer";
                            displayName = "$STR_ALIVE_C2ISTAR_COP_HELD_COLOUR_GUER";
                            tooltip = "$STR_ALIVE_C2ISTAR_COP_HELD_COLOUR_GUER_COMMENT";
                            defaultValue = """ColorGUER""";
                            typeName = "STRING";
                            expression = "_this setVariable ['copHeldColourGuer', _value];";
                            class Values
                            {
                                    class Black       { name = "$STR_ALIVE_OPT_BLACK";        value = "ColorBlack"; };
                                    class Grey        { name = "$STR_ALIVE_OPT_GREY";         value = "ColorGrey"; };
                                    class Red         { name = "$STR_ALIVE_OPT_RED";          value = "ColorRed"; };
                                    class Brown       { name = "$STR_ALIVE_OPT_BROWN";        value = "ColorBrown"; };
                                    class Orange      { name = "$STR_ALIVE_OPT_ORANGE";       value = "ColorOrange"; };
                                    class Yellow      { name = "$STR_ALIVE_OPT_YELLOW";       value = "ColorYellow"; };
                                    class Khaki       { name = "$STR_ALIVE_OPT_KHAKI";        value = "ColorKhaki"; };
                                    class Green       { name = "$STR_ALIVE_OPT_GREEN";        value = "ColorGreen"; };
                                    class Blue        { name = "$STR_ALIVE_OPT_BLUE";         value = "ColorBlue"; };
                                    class Pink        { name = "$STR_ALIVE_OPT_PINK";         value = "ColorPink"; };
                                    class White       { name = "$STR_ALIVE_OPT_WHITE";        value = "ColorWhite"; };
                                    class BLUFOR      { name = "BLUFOR";       value = "ColorWEST"; };
                                    class OPFOR       { name = "OPFOR";        value = "ColorEAST"; };
                                    class Independent { name = "$STR_ALIVE_OPT_INDEPENDENT";  value = "ColorGUER"; default = 1; };
                                    class Civilian    { name = "$STR_ALIVE_OPT_CIVILIAN";     value = "ColorCIV"; };
                                    class Unknown     { name = "$STR_ALIVE_OPT_UNKNOWN_SIDE"; value = "ColorUNKNOWN"; };
                            };
                            ALiVE_showWhen[] = {{"copShowHeld", "is", "true"}};
                    };
                    class copHeldIcon : Combo
                    {
                            property = "ALiVE_MIL_C2ISTAR_copHeldIcon";
                            displayName = "$STR_ALIVE_C2ISTAR_COP_HELD_ICON";
                            tooltip = "$STR_ALIVE_C2ISTAR_COP_HELD_ICON_COMMENT";
                            defaultValue = """dot""";
                            typeName = "STRING";
                            expression = "_this setVariable ['copHeldIcon', _value];";
                            class Values
                            {
                                    class Objective    { name = "$STR_ALIVE_OPT_CROSS_IN_CIRCLE"; value = "objective"; };
                                    class Dot          { name = "$STR_ALIVE_OPT_DOT";             value = "dot"; default = 1; };
                                    class Flag         { name = "$STR_ALIVE_OPT_FLAG";            value = "flag"; };
                                    class Box          { name = "$STR_ALIVE_OPT_BOX";             value = "box"; };
                                    class Installation { name = "$STR_ALIVE_OPT_INSTALLATION";    value = "install"; };
                                    class Warning      { name = "$STR_ALIVE_OPT_WARNING";         value = "warning"; };
                            };
                            ALiVE_showWhen[] = {{"copShowHeld", "is", "true"}};
                    };
                    class ModuleDescription: ModuleDescription{};
                };

                class ModuleDescription: ModuleDescription
                {
                    //description = "$STR_ALIVE_C2ISTAR_COMMENT"; // Short description, will be formatted as structured text
                    description[] = {
                            "$STR_ALIVE_C2ISTAR_COMMENT",
                            "",
                            "$STR_ALIVE_C2ISTAR_USAGE",
                            "",
                            "$STR_ALIVE_C2ISTAR_USAGE_MARKERS"
                    };
                    // OPCOM is read by this module's OPCOM-side code path (fnc_OPCOM.sqf ~328-341
                    // iterates synchronizedObjects looking for ALiVE_mil_c2istar to set up the
                    // G2 intel pipeline per-OPCOM). Declare the peer here so Eden's module-info
                    // panel lists it and downstream sync validation treats the edge as legitimate.
                    sync[] = {"ALiVE_mil_OPCOM"};
                    class ALiVE_mil_OPCOM { description[] = {"$STR_ALIVE_OPCOM_COMMENT","","$STR_ALIVE_OPCOM_USAGE"}; position=0; direction=0; optional=1; duplicate=1; };
                };
        };

};
