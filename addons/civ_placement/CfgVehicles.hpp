class CfgVehicles {
    class Logic;
    class Module_F : Logic
    {
        class AttributesBase { class Edit; class Combo; class ModuleDescription; };
    };
    class ModuleAliveBase : Module_F
    {
        class AttributesBase : AttributesBase { class ALiVE_ModuleSubTitle; class ALiVE_EditMultilineSQF; class ALiVE_MovedAttribute; };
        class ModuleDescription;
    };
        class ADDON : ModuleAliveBase
        {
                scope = 2;
                displayName = "$STR_ALIVE_CP";
                function = "ALIVE_fnc_CPInit";
                author = MODULE_AUTHOR;
                functionPriority = 100;
                isGlobal = 1;
                icon = "x\alive\addons\civ_placement\icon_civ_CP.paa";
                picture = "x\alive\addons\civ_placement\icon_civ_CP.paa";
                class Attributes : AttributesBase
                {
                        // ---- General -----------------------------------------------------
                        class HDR_GENERAL : ALiVE_ModuleSubTitle { property = "ALiVE_civ_placement_HDR_GENERAL"; displayName = "$STR_ALIVE_HDR_GENERAL"; };
                        class debug : Combo { property = "ALiVE_civ_placement_debug"; displayName = "$STR_ALIVE_CP_DEBUG"; tooltip = "$STR_ALIVE_CP_DEBUG_COMMENT"; defaultValue = """false"""; class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=true;}; class No{name="$STR_ALIVE_OPT_NO";value=false;default=1;}; }; };
                        class taor : Edit { property = "ALiVE_civ_placement_taor"; displayName = "$STR_ALIVE_CP_TAOR"; tooltip = "$STR_ALIVE_CP_TAOR_COMMENT"; defaultValue = """"""; };
                        class blacklist : Edit { property = "ALiVE_civ_placement_blacklist"; displayName = "$STR_ALIVE_CP_BLACKLIST"; tooltip = "$STR_ALIVE_CP_BLACKLIST_COMMENT"; defaultValue = """"""; };
                        // Dynamic faction dropdown - shared control with mil_placement /
                        // civ_placement_custom. See addons/main/CfgVehicles.hpp for the
                        // ALiVE_FactionChoice control definition and the rationale. `property`
                        // unchanged (ALiVE_civ_placement_faction) so SQM storage stays
                        // backward-compatible with missions saved before this change.
                        class faction
                        {
                                property     = "ALiVE_civ_placement_faction";
                                displayName  = "$STR_ALIVE_CP_FACTION";
                                tooltip      = "$STR_ALIVE_CP_FACTION_COMMENT";
                                control      = "ALiVE_FactionChoice_Military";
                                typeName     = "STRING";
                                expression   = "_this setVariable ['faction', _value];";
                                defaultValue = """BLU_F""";
                        };
                        // Cross-module attribute: read at runtime by the synced mil_opcom
                        // (asymmetric mode) to override how many installations of each
                        // type get seeded on this module's objectives. Lives here for
                        // mission-maker convenience but isn't consumed by civ_placement
                        // itself.
                        class asymmetricInstallationCountOverrides : Edit { property = "ALiVE_civ_placement_asymmetricInstallationCountOverrides"; displayName = "$STR_ALIVE_CP_ASYM_INSTALLATION_COUNT_OVERRIDES"; tooltip = "$STR_ALIVE_CP_ASYM_INSTALLATION_COUNT_OVERRIDES_COMMENT"; defaultValue = """"""; };

                        // ---- Objective filters -------------------------------------------
                        class HDR_FILTERS : ALiVE_ModuleSubTitle { property = "ALiVE_civ_placement_HDR_FILTERS"; displayName = "$STR_ALIVE_HDR_OBJECTIVE_FILTERS"; };
                        class clusterType : Combo
                        {
                                property = "ALiVE_civ_placement_clusterType";
                                displayName = "$STR_ALIVE_CP_CLUSTER_TYPE";
                                tooltip = "$STR_ALIVE_CP_CLUSTER_TYPE_COMMENT";
                                defaultValue = """All""";
                                class Values
                                {
                                    class ALL { name = "$STR_ALIVE_CP_CLUSTER_TYPE_ALL"; value = "All"; default = 1; };
                                    class HQ { name = "$STR_ALIVE_CP_CLUSTER_TYPE_HQ"; value = "HQ"; };
                                    class POWER { name = "$STR_ALIVE_CP_CLUSTER_TYPE_POWER"; value = "Power"; };
                                    class COMMS { name = "$STR_ALIVE_CP_CLUSTER_TYPE_COMMS"; value = "Comms"; };
                                    class FUEL { name = "$STR_ALIVE_CP_CLUSTER_TYPE_FUEL"; value = "Fuel"; };
                                    class MARINE { name = "$STR_ALIVE_CP_CLUSTER_TYPE_MARINE"; value = "Marine"; };
                                    class CONSTRUCTION { name = "$STR_ALIVE_CP_CLUSTER_TYPE_CONSTRUCTION"; value = "Construction"; };
                                    class SETTLEMENT { name = "$STR_ALIVE_CP_CLUSTER_TYPE_SETTLEMENT"; value = "Settlement"; };
                                };
                        };
                        class sizeFilter : Combo
                        {
                                property = "ALiVE_civ_placement_sizeFilter";
                                displayName = "$STR_ALIVE_CP_SIZE_FILTER";
                                tooltip = "$STR_ALIVE_CP_SIZE_FILTER_COMMENT";
                                defaultValue = """250""";
                                class Values
                                {
                                    class NONE { name = "$STR_ALIVE_CP_SIZE_FILTER_NONE"; value = "0"; };
                                    class VERYSMALL { name = "$STR_ALIVE_CP_SIZE_FILTER_VERYSMALL"; value = "160"; };
                                    class SMALL { name = "$STR_ALIVE_CP_SIZE_FILTER_SMALL"; value = "250"; default = 1; };
                                    class MEDIUM { name = "$STR_ALIVE_CP_SIZE_FILTER_MEDIUM"; value = "400"; };
                                    class LARGE { name = "$STR_ALIVE_CP_SIZE_FILTER_LARGE"; value = "700"; };
                                    class VERYSMALL_INVERSE { name = "$STR_ALIVE_CP_SIZE_FILTER_VERYSMALL_INVERSE"; value = "-160"; };
                                    class SMALL_INVERSE { name = "$STR_ALIVE_CP_SIZE_FILTER_SMALL_INVERSE"; value = "-250"; };
                                    class MEDIUM_INVERSE { name = "$STR_ALIVE_CP_SIZE_FILTER_MEDIUM_INVERSE"; value = "-400"; };
                                    class LARGE_INVERSE { name = "$STR_ALIVE_CP_SIZE_FILTER_LARGE_INVERSE"; value = "-700"; };
                                };
                        };
                        class priorityFilter : Combo
                        {
                                property = "ALiVE_civ_placement_priorityFilter";
                                displayName = "$STR_ALIVE_CP_PRIORITY_FILTER";
                                tooltip = "$STR_ALIVE_CP_PRIORITY_FILTER_COMMENT";
                                defaultValue = """0""";
                                class Values
                                {
                                    class NONE { name = "$STR_ALIVE_CP_PRIORITY_FILTER_NONE"; value = "0"; default = 1; };
                                    class LOW { name = "$STR_ALIVE_CP_PRIORITY_FILTER_LOW"; value = "10"; };
                                    class MEDIUM { name = "$STR_ALIVE_CP_PRIORITY_FILTER_MEDIUM"; value = "30"; };
                                    class HIGH { name = "$STR_ALIVE_CP_PRIORITY_FILTER_HIGH"; value = "40"; };
                                };
                        };

                        // ---- Objective objects -------------------------------------------
                        class HDR_OBJECTIVES : ALiVE_ModuleSubTitle { property = "ALiVE_civ_placement_HDR_OBJECTIVES"; displayName = "$STR_ALIVE_OBJECTIVE_HDR"; ALiVE_showWhen[] = {{"withPlacement", "not", "false"}}; };
                        // AA-style triplet: count Edit + behaviour Combo + picker.
                        class objectiveObjectsCount : Edit
                        {
                                property     = "ALiVE_civ_placement_objectiveObjectsCount";
                                displayName  = "$STR_ALIVE_OBJECTIVE_OBJECTS_COUNT";
                                tooltip      = "$STR_ALIVE_OBJECTIVE_OBJECTS_COUNT_COMMENT";
                                defaultValue = """0""";
                        };
                        class objectiveObjectsChance : Edit
                        {
                                property     = "ALiVE_civ_placement_objectiveObjectsChance";
                                displayName  = "$STR_ALIVE_OBJECTIVE_OBJECTS_CHANCE";
                                tooltip      = "$STR_ALIVE_OBJECTIVE_OBJECTS_CHANCE_COMMENT";
                                defaultValue = """100""";
                                ALiVE_showWhen[] = {{"objectiveObjectsCount", ">", 0}};
                        };
                        class objectiveObjectsBehaviour : Combo
                        {
                                property     = "ALiVE_civ_placement_objectiveObjectsBehaviour";
                                displayName  = "$STR_ALIVE_OBJECTIVE_OBJECTS_BEHAVIOUR";
                                tooltip      = "$STR_ALIVE_OBJECTIVE_OBJECTS_BEHAVIOUR_COMMENT";
                                defaultValue = """dispersed""";
                                class Values
                                {
                                    class CLUSTERED { name = "$STR_ALIVE_OBJECTIVE_OBJECTS_BEHAVIOUR_CLUSTERED"; value = "clustered"; };
                                    class DISPERSED { name = "$STR_ALIVE_OBJECTIVE_OBJECTS_BEHAVIOUR_DISPERSED"; value = "dispersed"; default = 1; };
                                    class PERIMETER { name = "$STR_ALIVE_OBJECTIVE_OBJECTS_BEHAVIOUR_PERIMETER"; value = "perimeter"; };
                                };
                                ALiVE_showWhen[] = {{"objectiveObjectsCount", ">", 0}};
                        };
                        class objectiveObjects
                        {
                                property     = "ALiVE_civ_placement_objectiveObjects";
                                displayName  = "$STR_ALIVE_OBJECTIVE_OBJECTS";
                                tooltip      = "$STR_ALIVE_OBJECTIVE_OBJECTS_COMMENT";
                                control      = "ALiVE_ObjectiveObjectChoice";
                                typeName     = "STRING";
                                expression   = "_this setVariable ['objectiveObjects', _value];";
                                defaultValue = """""";
                                ALiVE_showWhen[] = {{"objectiveObjectsCount", ">", 0}};
                        };

                        // ---- Unit placement: Objectives Only hides every section from FORCE COMPOSITION down ----
                        class HDR_PLACEMENT : ALiVE_ModuleSubTitle { property = "ALiVE_civ_placement_HDR_PLACEMENT"; displayName = "$STR_ALIVE_HDR_MILITARY_FORCE_PLACEMENT"; };
                        class withPlacement : Combo { property = "ALiVE_civ_placement_withPlacement"; displayName = "$STR_ALIVE_CP_PLACEMENT"; tooltip = "$STR_ALIVE_CP_PLACEMENT_COMMENT"; defaultValue = """true"""; class Values { class Yes{name="$STR_ALIVE_CP_PLACEMENT_YES";value=true;default=1;}; class No{name="$STR_ALIVE_CP_PLACEMENT_NO";value=false;}; class Units{name="$STR_ALIVE_CP_PLACEMENT_UNITS";value="units";}; }; };

                        // ---- Force composition: the unit sections start here -------------
                        class HDR_FORCE : ALiVE_ModuleSubTitle { property = "ALiVE_civ_placement_HDR_FORCE"; displayName = "$STR_ALIVE_HDR_FORCE_COMPOSITION"; ALiVE_showWhen[] = {{"withPlacement", "not", "false"}}; };
                        class size : Combo
                        {
                                property = "ALiVE_civ_placement_size";
                                displayName = "$STR_ALIVE_CP_SIZE";
                                tooltip = "$STR_ALIVE_CP_SIZE_COMMENT";
                                defaultValue = """200""";
                                class Values
                                {
                                    class BNx3 { name = "$STR_ALIVE_CP_SIZE_BNx3"; value = 1200; };
                                    class BNx2 { name = "$STR_ALIVE_CP_SIZE_BNx2"; value = 800; };
                                    class BN { name = "$STR_ALIVE_CP_SIZE_BN"; value = 400; };
                                    class CYx2 { name = "$STR_ALIVE_CP_SIZE_CYx2"; value = 200; default = 1; };
                                    class CY { name = "$STR_ALIVE_CP_SIZE_CY"; value = 100; };
                                    class PLx2 { name = "$STR_ALIVE_CP_SIZE_PLx2"; value = 60; };
                                    class PL { name = "$STR_ALIVE_CP_SIZE_PL"; value = 30; };
                                };
                        };
                        class type : Combo
                        {
                                property = "ALiVE_civ_placement_type";
                                displayName = "$STR_ALIVE_CP_TYPE";
                                tooltip = "$STR_ALIVE_CP_TYPE_COMMENT";
                                defaultValue = """Random""";
                                class Values
                                {
                                    class RANDOM { name = "$STR_ALIVE_CP_TYPE_RANDOM"; value = "Random"; default = 1; };
                                    class ARMOR { name = "$STR_ALIVE_CP_TYPE_ARMOR"; value = "Armored"; };
                                    class MECH { name = "$STR_ALIVE_CP_TYPE_MECH"; value = "Mechanized"; };
                                    class MOTOR { name = "$STR_ALIVE_CP_TYPE_MOTOR"; value = "Motorized"; };
                                    class LIGHT { name = "$STR_ALIVE_CP_TYPE_LIGHT"; value = "Infantry"; };
                                    class AIR { name = "$STR_ALIVE_CP_TYPE_AIR"; value = "Air"; };
                                    class SPECOPS { name = "$STR_ALIVE_CP_TYPE_SPECOPS"; value = "Specops"; };
                                };
                        };
                        class customInfantryCount : Edit { property = "ALiVE_civ_placement_customInfantryCount"; displayName = "$STR_ALIVE_CP_CUSTOM_INFANTRY_COUNT"; tooltip = "$STR_ALIVE_CP_CUSTOM_INFANTRY_COUNT_COMMENT"; defaultValue = """"""; };
                        class customMotorisedCount : Edit { property = "ALiVE_civ_placement_customMotorisedCount"; displayName = "$STR_ALIVE_CP_CUSTOM_MOTORISED_COUNT"; tooltip = "$STR_ALIVE_CP_CUSTOM_MOTORISED_COUNT_COMMENT"; defaultValue = """"""; };
                        class customMechanisedCount : Edit { property = "ALiVE_civ_placement_customMechanisedCount"; displayName = "$STR_ALIVE_CP_CUSTOM_MECHANISED_COUNT"; tooltip = "$STR_ALIVE_CP_CUSTOM_MECHANISED_COUNT_COMMENT"; defaultValue = """"""; };
                        class customArmourCount : Edit { property = "ALiVE_civ_placement_customArmourCount"; displayName = "$STR_ALIVE_CP_CUSTOM_ARMOUR_COUNT"; tooltip = "$STR_ALIVE_CP_CUSTOM_ARMOUR_COUNT_COMMENT"; defaultValue = """"""; };
                        class customSpecOpsCount : Edit { property = "ALiVE_civ_placement_customSpecOpsCount"; displayName = "$STR_ALIVE_CP_CUSTOM_SPECOPS_COUNT"; tooltip = "$STR_ALIVE_CP_CUSTOM_SPECOPS_COUNT_COMMENT"; defaultValue = """"""; };
                        // groups shared out by objective size instead of evenly (#1218)
                        class groupsByObjectiveSize : Combo { property = "ALiVE_civ_placement_groupsByObjectiveSize"; displayName = "$STR_ALIVE_MP_GROUPS_BY_SIZE"; tooltip = "$STR_ALIVE_MP_GROUPS_BY_SIZE_COMMENT"; defaultValue = """true"""; ALiVE_showWhen[] = {{"withPlacement", "not", "false"}}; class Values { class No{name="$STR_ALIVE_OPT_NO";value=false;}; class Yes{name="$STR_ALIVE_OPT_YES";value=true;default=1;}; }; };

                        // ---- Anti-air ----------------------------------------------------
                        class HDR_ANTIAIR : ALiVE_ModuleSubTitle { property = "ALiVE_civ_placement_HDR_ANTIAIR"; displayName = "$STR_ALIVE_MP_HDR_ANTIAIR"; ALiVE_showWhen[] = {{"withPlacement", "not", "false"}}; };
                        class aaCount : Edit { property = "ALiVE_civ_placement_aaCount"; displayName = "$STR_ALIVE_MP_AA_COUNT"; tooltip = "$STR_ALIVE_MP_AA_COUNT_COMMENT"; defaultValue = """0"""; };
                        class aaBehaviour : Combo
                        {
                                property = "ALiVE_civ_placement_aaBehaviour";
                                displayName = "$STR_ALIVE_MP_AA_BEHAVIOUR";
                                tooltip = "$STR_ALIVE_MP_AA_BEHAVIOUR_COMMENT";
                                defaultValue = """static""";
                                class Values
                                {
                                    class STATIC  { name = "$STR_ALIVE_MP_AA_BEHAVIOUR_STATIC";  value = "static"; default = 1; };
                                    class ROAMING { name = "$STR_ALIVE_MP_AA_BEHAVIOUR_ROAMING"; value = "roaming"; };
                                };
                                ALiVE_showWhen[] = {{"aaCount", ">", 0}};
                        };
                        class aaClasses
                        {
                                property     = "ALiVE_civ_placement_aaClasses";
                                displayName  = "$STR_ALIVE_MP_AA_CLASSES";
                                tooltip      = "$STR_ALIVE_MP_AA_CLASSES_COMMENT";
                                control      = "ALiVE_AAUnitChoiceMulti";
                                typeName     = "STRING";
                                expression   = "_this setVariable ['aaClasses', _value];";
                                defaultValue = """""";
                                ALiVE_showWhen[] = {{"aaCount", ">", 0}};
                        };

                        // ---- AI artillery ------------------------------------------------
                        // Opt-in artillery batteries at CIVILIAN objectives. Same toggle +
                        // donor-faction + section-size triplet as mil_placement. Stringtable
                        // keys are canonical in mil_placement (STR_ALIVE_MP_*) and reused here.
                        class HDR_ARTILLERY : ALiVE_ModuleSubTitle { property = "ALiVE_civ_placement_HDR_ARTILLERY"; displayName = "$STR_ALIVE_HDR_AI_ARTILLERY"; ALiVE_showWhen[] = {{"withPlacement", "not", "false"}}; };
                        // #1155: Default takes the AI Commander Artillery module's setting for placement areas. The old Yes/No is
                        // kept, hidden, so an older mission's Yes still counts (fnc_MP/fnc_CP "placeArtillery") and Eden shows it here
                        class placeArtillery : ALiVE_MovedAttribute { property = "ALiVE_civ_placement_placeArtillery"; typeName = "BOOL"; expression = "_this setVariable ['placeArtillery', _value];"; defaultValue = "false"; };
                        class placeArtilleryMode : Combo { property = "ALiVE_civ_placement_placeArtilleryMode"; displayName = "$STR_ALIVE_MP_PLACE_ARTILLERY"; tooltip = "$STR_ALIVE_MP_PLACE_ARTILLERY_MODE_COMMENT"; defaultValue = """"""; class Values { class Default{name="$STR_ALIVE_OPT_DEFAULT";value="";default=1;}; class Yes{name="$STR_ALIVE_OPT_YES";value="true";}; class No{name="$STR_ALIVE_OPT_NO";value="false";}; }; };
                        // Optional donor-faction dropdown - shared ALiVE_FactionChoice
                        // substrate, artillery-capable factions only, "(none)" = use
                        // the force faction. See addons/main/CfgVehicles.hpp.
                        class artilleryFaction {
                            property     = "ALiVE_civ_placement_artilleryFaction";
                            displayName  = "$STR_ALIVE_MP_ARTILLERY_FACTION";
                            tooltip      = "$STR_ALIVE_MP_ARTILLERY_FACTION_COMMENT";
                            control      = "ALiVE_FactionChoice_Military_ArtilleryFaction";
                            typeName     = "STRING";
                            expression   = "_this setVariable ['artilleryFaction', _value];";
                            defaultValue = """""";
                                ALiVE_showWhen[] = {{"placeArtilleryMode", "not", "false"}};
                        };
                        // #876 - guns per battery when composing artillery from vehicles
                        class artillerySectionSize : Combo
                        {
                                property     = "ALiVE_civ_placement_artillerySectionSize";
                                displayName  = "$STR_ALIVE_MP_ARTILLERY_SECTION_SIZE";
                                tooltip      = "$STR_ALIVE_MP_ARTILLERY_SECTION_SIZE_COMMENT";
                                defaultValue = """""";
                                class Values
                                {
                                    class SzDefault { name = "$STR_ALIVE_OPT_DEFAULT"; value = ""; default = 1; };
                                    class Sz1 { name = "1"; value = "1"; };
                                    class Sz2 { name = "2"; value = "2"; };
                                    class Sz3 { name = "3"; value = "3"; };
                                    class Sz4 { name = "4"; value = "4"; };
                                    class Sz6 { name = "6"; value = "6"; };
                                    class Sz8 { name = "8"; value = "8"; };
                                };
                                ALiVE_showWhen[] = {{"placeArtilleryMode", "not", "false"}};
                        };
                        // Artillery type (A. Ares on Discord, 26 Oct)
                        class artilleryType : Combo
                        {
                                property     = "ALiVE_civ_placement_artilleryType";
                                displayName  = "$STR_ALIVE_MP_ARTILLERY_TYPE";
                                tooltip      = "$STR_ALIVE_MP_ARTILLERY_TYPE_COMMENT";
                                defaultValue = """""";
                                class Values
                                {
                                    class Default { name = "$STR_ALIVE_OPT_DEFAULT"; value = ""; default = 1; };
                                    class Any    { name = "$STR_ALIVE_OPT_ANY_SELF_PROPELLED_FIRST"; value = "ANY"; };
                                    class Mortar { name = "$STR_ALIVE_OPT_MORTARS"; value = "MORTAR"; };
                                    class Towed  { name = "$STR_ALIVE_OPT_TOWED_GUNS"; value = "TOWED"; };
                                    class SP     { name = "$STR_ALIVE_OPT_SELF_PROPELLED"; value = "SP"; };
                                };
                                ALiVE_showWhen[] = {{"placeArtilleryMode", "not", "false"}};
                        };

                        // ---- Sea patrols -------------------------------------------------
                        class HDR_SEAPATROLS : ALiVE_ModuleSubTitle { property = "ALiVE_civ_placement_HDR_SEAPATROLS"; displayName = "$STR_ALIVE_CP_HDR_SEAPATROLS"; ALiVE_showWhen[] = {{"withPlacement", "not", "false"}}; };
                        class placeSeaPatrols : Combo
                        {
                                property = "ALiVE_civ_placement_placeSeaPatrols";
                                displayName = "$STR_ALIVE_CP_PLACE_SEAPATROLS";
                                tooltip = "$STR_ALIVE_CP_PLACE_SEAPATROLS_COMMENT";
                                defaultValue = """0""";
                                class Values
                                {
                                    class NONE { name = "$STR_ALIVE_OPT_NONE"; value = 0; default = 1; };
                                    class All { name = "$STR_ALIVE_OPT_ALL"; value = 1; };
                                    class EXTREME { name = "$STR_ALIVE_OPT_EXTREME"; value = 0.75; };
                                    class HIGH { name = "$STR_ALIVE_OPT_HIGH"; value = 0.55; };
                                    class MEDIUM { name = "$STR_ALIVE_OPT_MEDIUM"; value = 0.33; };
                                    class LOW { name = "$STR_ALIVE_OPT_LOW"; value = 0.2; };
                                };
                        };
                        class seaPatrolFaction : Edit
                        {
                                property = "ALiVE_civ_placement_seaPatrolFaction";
                                displayName = "$STR_ALIVE_CP_SEAPATROL_FACTION";
                                tooltip = "$STR_ALIVE_CP_SEAPATROL_FACTION_COMMENT";
                                expression = "_this setVariable ['seaPatrolFaction', _value, true];";
                                defaultValue = """""";
                                ALiVE_showWhen[] = {{"placeSeaPatrols", ">", 0}};
                        };
                        class seaPatrolTasks : Combo
                        {
                                property = "ALiVE_civ_placement_seaPatrolTasks";
                                displayName = "$STR_ALIVE_CP_SEAPATROL_TASKS";
                                tooltip = "$STR_ALIVE_CP_SEAPATROL_TASKS_COMMENT";
                                defaultValue = """false""";
                                class Values
                                {
                                    class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                };
                                ALiVE_showWhen[] = {{"placeSeaPatrols", ">", 0}};
                        };

                        // ---- Roadblocks --------------------------------------------------
                        class HDR_ROADBLOCKS : ALiVE_ModuleSubTitle { property = "ALiVE_civ_placement_HDR_ROADBLOCKS"; displayName = "$STR_ALIVE_CP_HDR_ROADBLOCKS"; ALiVE_showWhen[] = {{"withPlacement", "not", "false"}}; };
                        class roadblocks : Combo
                        {
                                property = "ALiVE_civ_placement_roadblocks";
                                displayName = "$STR_ALIVE_CP_ROADBLOCKS";
                                tooltip = "$STR_ALIVE_CP_ROADBLOCKS_COMMENT";
                                defaultValue = """0""";
                                class Values
                                {
                                    class NONE { name = "$STR_ALIVE_OPT_NONE"; value = "0"; default = 1; };
                                    class All { name = "$STR_ALIVE_OPT_ALL"; value = "100"; };
                                    class EXTREME { name = "$STR_ALIVE_OPT_EXTREME"; value = "75"; };
                                    class HIGH { name = "$STR_ALIVE_OPT_HIGH"; value = "50"; };
                                    class MEDIUM { name = "$STR_ALIVE_OPT_MEDIUM"; value = "35"; };
                                    class LOW { name = "$STR_ALIVE_OPT_LOW"; value = "15"; };
                                };
                        };
                        class roadblockCompositions
                        {
                                property     = "ALiVE_civ_placement_roadblockCompositions";
                                displayName  = "$STR_ALIVE_CP_ROADBLOCK_COMPOSITIONS";
                                tooltip      = "$STR_ALIVE_CP_ROADBLOCK_COMPOSITIONS_COMMENT";
                                control      = "ALiVE_CompositionChoice_CivRoadblock";
                                typeName     = "STRING";
                                expression   = "_this setVariable ['roadblockCompositions', _value];";
                                defaultValue = """""";
                                ALiVE_showWhen[] = {{"roadblocks", ">", 0}};
                        };
                        class roadblockGuardGroups : Combo
                        {
                                property     = "ALiVE_civ_placement_roadblockGuardGroups";
                                displayName  = "$STR_ALIVE_CP_ROADBLOCK_GUARD_GROUPS";
                                tooltip      = "$STR_ALIVE_CP_ROADBLOCK_GUARD_GROUPS_COMMENT";
                                typeName     = "STRING";
                                expression   = "_this setVariable ['roadblockGuardGroups', _value];";
                                defaultValue = """1""";
                                ALiVE_showWhen[] = {{"roadblocks", ">", 0}};
                                class Values
                                {
                                    class One   { name = "1"; value = "1"; default = 1; };
                                    class Two   { name = "2"; value = "2"; };
                                    class Three { name = "3"; value = "3"; };
                                    class Four  { name = "4"; value = "4"; };
                                };
                        };
                        class roadblockPatrolGroups : Combo
                        {
                                property     = "ALiVE_civ_placement_roadblockPatrolGroups";
                                displayName  = "$STR_ALIVE_CP_ROADBLOCK_PATROL_GROUPS";
                                tooltip      = "$STR_ALIVE_CP_ROADBLOCK_PATROL_GROUPS_COMMENT";
                                typeName     = "STRING";
                                expression   = "_this setVariable ['roadblockPatrolGroups', _value];";
                                defaultValue = """0""";
                                ALiVE_showWhen[] = {{"roadblocks", ">", 0}};
                                class Values
                                {
                                    class None  { name = "$STR_ALIVE_OPT_NONE"; value = "0"; default = 1; };
                                    class One   { name = "1"; value = "1"; };
                                    class Two   { name = "2"; value = "2"; };
                                    class Three { name = "3"; value = "3"; };
                                };
                        };
                        class roadblockStaticWeapons : Combo
                        {
                                property     = "ALiVE_civ_placement_roadblockStaticWeapons";
                                displayName  = "$STR_ALIVE_CP_ROADBLOCK_STATIC_WEAPONS";
                                tooltip      = "$STR_ALIVE_CP_ROADBLOCK_STATIC_WEAPONS_COMMENT";
                                typeName     = "STRING";
                                expression   = "_this setVariable ['roadblockStaticWeapons', _value];";
                                defaultValue = """0""";
                                ALiVE_showWhen[] = {{"roadblocks", ">", 0}};
                                class Values
                                {
                                    class None  { name = "$STR_ALIVE_OPT_NONE"; value = "0"; default = 1; };
                                    class One   { name = "1"; value = "1"; };
                                    class Two   { name = "2"; value = "2"; };
                                };
                        };
                        class roadblockStaticFallback : Combo
                        {
                                property     = "ALiVE_civ_placement_roadblockStaticFallback";
                                displayName  = "$STR_ALIVE_CP_ROADBLOCK_STATIC_FALLBACK";
                                tooltip      = "$STR_ALIVE_CP_ROADBLOCK_STATIC_FALLBACK_COMMENT";
                                typeName     = "STRING";
                                expression   = "_this setVariable ['roadblockStaticFallback', _value];";
                                defaultValue = """false""";
                                ALiVE_showWhen[] = {{"roadblockStaticWeapons", ">", 0}};
                                class Values
                                {
                                    class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; default = 1; };
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                };
                        };

                        // ---- Readiness and reserves --------------------------------------
                        // Reserve-pool attributes - shared semantics with mil_placement.
                        // Stringtable keys are canonical in mil_placement (STR_ALIVE_MP_*)
                        // and cross-referenced here.
                        class HDR_RESERVE : ALiVE_ModuleSubTitle { property = "ALiVE_civ_placement_HDR_RESERVE"; displayName = "$STR_ALIVE_MP_HDR_RESERVE"; ALiVE_showWhen[] = {{"withPlacement", "not", "false"}}; };
                        class readinessLevel : Edit { property = "ALiVE_civ_placement_readinessLevel"; displayName = "$STR_ALIVE_CP_READINESS_LEVEL"; tooltip = "$STR_ALIVE_CP_READINESS_LEVEL_COMMENT"; defaultValue = """"""; };
                        class activePatrolPercent : Edit { property = "ALiVE_civ_placement_activePatrolPercent"; displayName = "$STR_ALIVE_MP_ACTIVE_PATROL_PERCENT"; tooltip = "$STR_ALIVE_MP_ACTIVE_PATROL_PERCENT_COMMENT"; defaultValue = """"""; };
                        class reserveEmptyVehicleLocked : Combo
                        {
                                property = "ALiVE_civ_placement_reserveEmptyVehicleLocked"; displayName = "$STR_ALIVE_MP_RESERVE_EMPTY_VEHICLE_LOCKED"; tooltip = "$STR_ALIVE_MP_RESERVE_EMPTY_VEHICLE_LOCKED_COMMENT"; defaultValue = """""";
                                class Values { class DEFAULT{name="$STR_ALIVE_OPT_DEFAULT";value="";default=1;}; class YES{name="$STR_ALIVE_OPT_YES";value="1";}; class NO{name="$STR_ALIVE_OPT_NO";value="0";}; };
                        };
                        class reserveActivationThreshold : Edit { property = "ALiVE_civ_placement_reserveActivationThreshold"; displayName = "$STR_ALIVE_MP_RESERVE_ACTIVATION_THRESHOLD"; tooltip = "$STR_ALIVE_MP_RESERVE_ACTIVATION_THRESHOLD_COMMENT"; defaultValue = """"""; ALiVE_showWhen[] = {{"readinessLevel", "<", 100}, {"readinessLevel", "not", "1"}}; };
                        class reserveActivationCooldown : Edit { property = "ALiVE_civ_placement_reserveActivationCooldown"; displayName = "$STR_ALIVE_MP_RESERVE_ACTIVATION_COOLDOWN"; tooltip = "$STR_ALIVE_MP_RESERVE_ACTIVATION_COOLDOWN_COMMENT"; defaultValue = """"""; ALiVE_showWhen[] = {{"readinessLevel", "<", 100}, {"readinessLevel", "not", "1"}}; };
                        class reserveEngagementMultiplier : Combo
                        {
                                property = "ALiVE_civ_placement_reserveEngagementMultiplier"; displayName = "$STR_ALIVE_MP_RESERVE_ENGAGEMENT_MULTIPLIER"; tooltip = "$STR_ALIVE_MP_RESERVE_ENGAGEMENT_MULTIPLIER_COMMENT"; defaultValue = """""";
                                class Values { class DEFAULT{name="$STR_ALIVE_OPT_DEFAULT";value="";default=1;}; class CLOSE{name="$STR_ALIVE_OPT_1_5X_CLUSTER";value="1.5";}; class NEAR{name="$STR_ALIVE_OPT_2X_CLUSTER";value="2";}; class STANDARD{name="$STR_ALIVE_OPT_3X_CLUSTER";value="3";}; class FAR{name="$STR_ALIVE_OPT_4X_CLUSTER";value="4";}; class WIDE{name="$STR_ALIVE_OPT_6X_CLUSTER";value="6";}; };
                                ALiVE_showWhen[] = {{"readinessLevel", "<", 100}, {"readinessLevel", "not", "1"}};
                        };
                        class reserveLockClearedBuildings : Combo
                        {
                                property = "ALiVE_civ_placement_reserveLockClearedBuildings"; displayName = "$STR_ALIVE_MP_RESERVE_LOCK_CLEARED_BUILDINGS"; tooltip = "$STR_ALIVE_MP_RESERVE_LOCK_CLEARED_BUILDINGS_COMMENT"; defaultValue = """""";
                                class Values { class DEFAULT{name="$STR_ALIVE_OPT_DEFAULT";value="";default=1;}; class YES{name="$STR_ALIVE_OPT_YES";value="1";}; class NO{name="$STR_ALIVE_OPT_NO";value="0";}; };
                                ALiVE_showWhen[] = {{"readinessLevel", "<", 100}, {"readinessLevel", "not", "1"}};
                        };
                        class reserveOrphanCrewBehaviour : Combo
                        {
                                property = "ALiVE_civ_placement_reserveOrphanCrewBehaviour"; displayName = "$STR_ALIVE_MP_RESERVE_ORPHAN_CREW_BEHAVIOUR"; tooltip = "$STR_ALIVE_MP_RESERVE_ORPHAN_CREW_BEHAVIOUR_COMMENT"; defaultValue = """""";
                                class Values { class DEFAULT{name="$STR_ALIVE_OPT_DEFAULT";value="";default=1;}; class INFANTRY{name="$STR_ALIVE_OPT_SPAWN_AS_INFANTRY";value="SpawnAsInfantry";}; class DROP{name="$STR_ALIVE_OPT_DROP_SILENTLY";value="Drop";}; };
                                ALiVE_showWhen[] = {{"readinessLevel", "<", 100}, {"readinessLevel", "not", "1"}};
                        };

                        // ---- Garrisons ---------------------------------------------------
                        class HDR_AMBIENT : ALiVE_ModuleSubTitle { property = "ALiVE_civ_placement_HDR_AMBIENT"; displayName = "$STR_ALIVE_HDR_GARRISONS"; ALiVE_showWhen[] = {{"withPlacement", "not", "false"}}; };
                        class guardProbability : Combo
                        {
                                property = "ALiVE_civ_placement_guardProbability";
                                displayName = "$STR_ALIVE_CP_CUSTOM_GUARD_AMOUNT";
                                tooltip = "$STR_ALIVE_CP_CUSTOM_GUARD_AMOUNT_COMMENT";
                                defaultValue = """0.2""";
                                class Values
                                {
                                    class NONE { name = "$STR_ALIVE_CP_CUSTOM_GUARD_AMOUNT_NONE"; value = "0"; };
                                    class LOW { name = "$STR_ALIVE_CP_CUSTOM_GUARD_AMOUNT_LOW"; value = "0.2"; default = 1; };
                                    class MEDIUMLOW { name = "$STR_ALIVE_CP_CUSTOM_GUARD_AMOUNT_MEDIUMLOW"; value = "0.4"; };
                                    class MEDIUM { name = "$STR_ALIVE_CP_CUSTOM_GUARD_AMOUNT_MEDIUM"; value = "0.6"; };
                                    class MEDIUMHIGH { name = "$STR_ALIVE_CP_CUSTOM_GUARD_AMOUNT_MEDIUMHIGH"; value = "0.8"; };
                                    class HIGH { name = "$STR_ALIVE_CP_CUSTOM_GUARD_AMOUNT_HIGH"; value = "1"; };
                                };
                                ALiVE_showWhen[] = {{"guardCount", "empty"}};
                                ALiVE_showStyle = "dim";
                        };
                        class guardCount : Edit { property = "ALiVE_civ_placement_guardCount"; displayName = "$STR_ALIVE_CP_AMBIENT_GUARD_COUNT"; tooltip = "$STR_ALIVE_CP_AMBIENT_GUARD_COUNT_COMMENT"; defaultValue = """"""; };
                        class guardRadius : Edit { property = "ALiVE_civ_placement_guardRadius"; displayName = "$STR_ALIVE_CP_CUSTOM_GUARD_RADIUS"; tooltip = "$STR_ALIVE_CP_CUSTOM_GUARD_RADIUS_COMMENT"; defaultValue = """200"""; };
                        class garrisonPatrolBehaviour : Combo
                        {
                                property = "ALiVE_civ_placement_garrisonPatrolBehaviour";
                                displayName = "$STR_ALIVE_CP_GARRISON_PATROL_BEHAVIOUR";
                                tooltip = "$STR_ALIVE_CP_GARRISON_PATROL_BEHAVIOUR_COMMENT";
                                defaultValue = """SAFE""";
                                class Values
                                {
                                    class Careless { name = "$STR_ALIVE_OPT_CARELESS"; value = "CARELESS"; };
                                    class Safe { name = "$STR_ALIVE_OPT_SAFE"; value = "SAFE"; default = 1; };
                                    class Aware { name = "$STR_ALIVE_OPT_AWARE"; value = "AWARE"; };
                                    class Combat { name = "$STR_ALIVE_OPT_COMBAT"; value = "COMBAT"; };
                                    class Stealth { name = "$STR_ALIVE_OPT_STEALTH"; value = "STEALTH"; };
                                };
                                ALiVE_showWhen[] = {{"guardPatrolPercentage", ">", 0}};
                        };
                        class garrisonPatrolSpeed : Combo
                        {
                                property = "ALiVE_civ_placement_garrisonPatrolSpeed";
                                displayName = "$STR_ALIVE_CP_GARRISON_PATROL_SPEED";
                                tooltip = "$STR_ALIVE_CP_GARRISON_PATROL_SPEED_COMMENT";
                                defaultValue = """LIMITED""";
                                class Values
                                {
                                    class Limited { name = "$STR_ALIVE_OPT_LIMITED_WALK"; value = "LIMITED"; default = 1; };
                                    class Normal { name = "$STR_ALIVE_OPT_NORMAL_JOG"; value = "NORMAL"; };
                                    class Full { name = "$STR_ALIVE_OPT_FULL_RUN"; value = "FULL"; };
                                };
                                ALiVE_showWhen[] = {{"guardPatrolPercentage", ">", 0}};
                        };

                        // ---- Mission-wide garrison rules: read from every placement module, whatever its Place units ----
                        class HDR_GARRISON_BLDG : ALiVE_ModuleSubTitle { property = "ALiVE_civ_placement_HDR_GARRISON_BLDG"; displayName = "$STR_ALIVE_HDR_MISSION_WIDE_GARRISON_RULES"; };
                        class guardPatrolPercentage : Edit { property = "ALiVE_civ_placement_guardPatrolPercentage"; displayName = "$STR_ALIVE_CP_CUSTOM_GUARD_PATROL_PERCENT"; tooltip = "$STR_ALIVE_CP_CUSTOM_GUARD_PATROL_PERCENT_COMMENT"; defaultValue = """50"""; };
                        class preferredGarrisonPositions : ALiVE_EditMultilineSQF
                        {
                                property = "ALiVE_civ_placement_preferredGarrisonPositions";
                                displayName = "$STR_ALIVE_CP_PREFERRED_GARRISON_POSITIONS";
                                tooltip = "$STR_ALIVE_CP_PREFERRED_GARRISON_POSITIONS_COMMENT";
                                defaultValue = """""";
                        };
                        class garrisonBuildingBlacklist : ALiVE_EditMultilineSQF
                        {
                                property = "ALiVE_civ_placement_garrisonBuildingBlacklist";
                                displayName = "$STR_ALIVE_CP_GARRISON_BUILDING_BLACKLIST";
                                tooltip = "$STR_ALIVE_CP_GARRISON_BUILDING_BLACKLIST_COMMENT";
                                defaultValue = """""";
                        };
                        class garrisonAreaBlacklist : Edit { property = "ALiVE_civ_placement_garrisonAreaBlacklist"; displayName = "$STR_ALIVE_CP_GARRISON_AREA_BLACKLIST"; tooltip = "$STR_ALIVE_CP_GARRISON_AREA_BLACKLIST_COMMENT"; defaultValue = """"""; };
                        class garrisonOccupancyLimit : Edit { property = "ALiVE_civ_placement_garrisonOccupancyLimit"; displayName = "$STR_ALIVE_CP_GARRISON_OCCUPANCY_LIMIT"; tooltip = "$STR_ALIVE_CP_GARRISON_OCCUPANCY_LIMIT_COMMENT"; defaultValue = """"""; };

                        // ---- On spawn hook -----------------------------------------------
                        class HDR_HOOK : ALiVE_ModuleSubTitle { property = "ALiVE_civ_placement_HDR_HOOK"; displayName = "$STR_ALIVE_HDR_ON_SPAWN_HOOK"; ALiVE_showWhen[] = {{"withPlacement", "not", "false"}}; };
                        class onEachSpawn : ALiVE_EditMultilineSQF
                        {
                                property = "ALiVE_civ_placement_onEachSpawn";
                                displayName = "$STR_ALIVE_CP_ON_EACH_SPAWN";
                                tooltip = "$STR_ALIVE_CP_ON_EACH_SPAWN_COMMENT";
                                defaultValue = """""";
                        };
                        class onEachSpawnOnce : Combo
                        {
                                property = "ALiVE_civ_placement_onEachSpawnOnce";
                                displayName = "$STR_ALIVE_CP_ON_EACH_SPAWN_ONCE";
                                tooltip = "$STR_ALIVE_CP_ON_EACH_SPAWN_ONCE_COMMENT";
                                defaultValue = """true""";
                                class Values
                                {
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; default = 1; };
                                    class No { name = "$STR_ALIVE_OPT_NO"; value = false; };
                                };
                                ALiVE_showWhen[] = {{"onEachSpawn", "filled"}};
                        };
                        class ModuleDescription : ModuleDescription {};
                };
                class ModuleDescription
                {
                    description[] = {"$STR_ALIVE_CP_COMMENT","","$STR_ALIVE_CP_USAGE"};
                    sync[] = {"ALiVE_mil_OPCOM","ALiVE_mil_CQB","ALiVE_sys_factioncompiler"};
                    class ALiVE_mil_OPCOM { description[] = {"$STR_ALIVE_OPCOM_COMMENT","","$STR_ALIVE_OPCOM_USAGE"}; position=0; direction=0; optional=1; duplicate=1; };
                    class ALiVE_mil_CQB { description[] = {"$STR_ALIVE_CQB_COMMENT","","$STR_ALIVE_CQB_USAGE"}; position=0; direction=0; optional=1; duplicate=1; };
                    class ALiVE_sys_factioncompiler { description[] = {"Custom Faction Compiler module."}; position=0; direction=0; optional=1; duplicate=0; };
                };
        };
};
