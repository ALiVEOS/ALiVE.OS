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
                displayName = "$STR_ALIVE_MP";
                function = "ALIVE_fnc_MPInit";
                author = MODULE_AUTHOR;
                functionPriority = 90;
                isGlobal = 1;
                icon = "x\alive\addons\mil_placement\icon_mil_MP.paa";
                picture = "x\alive\addons\mil_placement\icon_mil_MP.paa";
                class Attributes : AttributesBase
                {
                        // ---- General -----------------------------------------------------
                        class HDR_GENERAL : ALiVE_ModuleSubTitle { property = "ALiVE_mil_placement_HDR_GENERAL"; displayName = "$STR_ALIVE_HDR_GENERAL"; };
                        class debug : Combo { property = "ALiVE_mil_placement_debug"; displayName = "$STR_ALIVE_MP_DEBUG"; tooltip = "$STR_ALIVE_MP_DEBUG_COMMENT"; defaultValue = """false"""; class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=true;}; class No{name="$STR_ALIVE_OPT_NO";value=false;default=1;}; }; };
                        class taor : Edit { property = "ALiVE_mil_placement_taor"; displayName = "$STR_ALIVE_MP_TAOR"; tooltip = "$STR_ALIVE_MP_TAOR_COMMENT"; defaultValue = """"""; };
                        class blacklist : Edit { property = "ALiVE_mil_placement_blacklist"; displayName = "$STR_ALIVE_MP_BLACKLIST"; tooltip = "$STR_ALIVE_MP_BLACKLIST_COMMENT"; defaultValue = """"""; };
                        // Dynamic faction dropdown - populated at Eden-panel-open time from
                        // loaded CfgFactionClasses entries (see ALiVE_FactionChoice in
                        // addons/main/CfgVehicles.hpp). Stored value is the faction classname
                        // STRING. Legacy SQMs with hand-typed faction strings preserve their
                        // value via an "(unrecognised)" dropdown entry if the stored string
                        // doesn't match any currently-loaded faction (typo, mod unloaded,
                        // custom faction). Case-insensitive matching on restore closes #651.
                        //
                        // `property` unchanged (ALiVE_mil_placement_faction) so SQM storage
                        // stays backward-compatible with missions saved before this change.
                        class faction
                        {
                                property     = "ALiVE_mil_placement_faction";
                                displayName  = "$STR_ALIVE_MP_FACTION";
                                tooltip      = "$STR_ALIVE_MP_FACTION_COMMENT";
                                control      = "ALiVE_FactionChoice_Military";
                                typeName     = "STRING";
                                expression   = "_this setVariable ['faction', _value];";
                                defaultValue = """BLU_F""";
                        };

                        // ---- Objectives and camps ----------------------------------------
                        class HDR_FILTERS : ALiVE_ModuleSubTitle { property = "ALiVE_mil_placement_HDR_FILTERS"; displayName = "$STR_ALIVE_HDR_MILITARY_OBJECTIVES"; };
                        class sizeFilter : Combo
                        {
                                property = "ALiVE_mil_placement_sizeFilter"; displayName = "$STR_ALIVE_MP_SIZE_FILTER"; tooltip = "$STR_ALIVE_MP_SIZE_FILTER_COMMENT"; defaultValue = """0""";
                                class Values { class NONE{name="$STR_ALIVE_MP_SIZE_FILTER_NONE";value="0";default=1;}; class SMALL{name="$STR_ALIVE_MP_SIZE_FILTER_SMALL";value="100";}; class MEDIUM{name="$STR_ALIVE_MP_SIZE_FILTER_MEDIUM";value="200";}; class LARGE{name="$STR_ALIVE_MP_SIZE_FILTER_LARGE";value="300";}; class SMALL_INVERSE{name="$STR_ALIVE_MP_SIZE_FILTER_SMALL_INVERSE";value="-100";}; class MEDIUM_INVERSE{name="$STR_ALIVE_MP_SIZE_FILTER_MEDIUM_INVERSE";value="-200";}; class LARGE_INVERSE{name="$STR_ALIVE_MP_SIZE_FILTER_LARGE_INVERSE";value="-300";}; };
                        };
                        // Objective size by (#1267): what the Size Filter measures. Area (default) keeps today's behaviour
                        class sizeFilterBy : Combo
                        {
                                property = "ALiVE_mil_placement_sizeFilterBy"; displayName = "$STR_ALIVE_MP_SIZE_FILTER_BY"; tooltip = "$STR_ALIVE_MP_SIZE_FILTER_BY_COMMENT"; defaultValue = """AREA""";
                                class Values { class AREA{name="$STR_ALIVE_MP_SIZE_FILTER_BY_AREA";value="AREA";default=1;}; class BUILDINGS{name="$STR_ALIVE_MP_SIZE_FILTER_BY_BUILDINGS";value="BUILDINGS";}; };
                        };
                        class priorityFilter : Combo
                        {
                                property = "ALiVE_mil_placement_priorityFilter"; displayName = "$STR_ALIVE_MP_PRIORITY_FILTER"; tooltip = "$STR_ALIVE_MP_PRIORITY_FILTER_COMMENT"; defaultValue = """0""";
                                class Values { class NONE{name="$STR_ALIVE_MP_PRIORITY_FILTER_NONE";value="0";default=1;}; class LOW{name="$STR_ALIVE_MP_PRIORITY_FILTER_LOW";value="10";}; class MEDIUM{name="$STR_ALIVE_MP_PRIORITY_FILTER_MEDIUM";value="30";}; class HIGH{name="$STR_ALIVE_MP_PRIORITY_FILTER_HIGH";value="40";}; };
                        };

                        // ---- Fieldworks --------------------------------------------------
                        class HDR_FIELDWORKS : ALiVE_ModuleSubTitle { property = "ALiVE_mil_placement_HDR_FIELDWORKS"; displayName = "$STR_ALIVE_HDR_MILITARY_OBJECTIVES_FIELDWORKS"; };
                        class fieldworkUse : Combo
                        {
                                property = "ALiVE_mil_placement_fieldworkUse";
                                displayName = "$STR_ALIVE_MP_FIELDWORK_USE";
                                tooltip = "$STR_ALIVE_MP_FIELDWORK_USE_COMMENT";
                                defaultValue = """IGNORE""";
                                class Values
                                {
                                    class Ignore { name = "$STR_ALIVE_MP_FIELDWORK_USE_IGNORE"; value = "IGNORE"; default = 1; };
                                    class Garrison { name = "$STR_ALIVE_MP_FIELDWORK_USE_GARRISON"; value = "GARRISON"; };
                                    class Strengthen { name = "$STR_ALIVE_MP_FIELDWORK_USE_STRENGTHEN"; value = "STRENGTHEN"; };
                                    class Own { name = "$STR_ALIVE_MP_FIELDWORK_USE_OWN"; value = "OWN"; };
                                };
                        };
                        class fieldworkPriority : Edit { property = "ALiVE_mil_placement_fieldworkPriority"; displayName = "$STR_ALIVE_MP_FIELDWORK_PRIORITY"; tooltip = "$STR_ALIVE_MP_FIELDWORK_PRIORITY_COMMENT"; defaultValue = """"""; };
                        class fieldworkPriorityMax : Edit { property = "ALiVE_mil_placement_fieldworkPriorityMax"; displayName = "$STR_ALIVE_MP_FIELDWORK_PRIORITY_MAX"; tooltip = "$STR_ALIVE_MP_FIELDWORK_PRIORITY_MAX_COMMENT"; defaultValue = """"""; };
                        class fieldworkObjectives : Edit { property = "ALiVE_mil_placement_fieldworkObjectives"; displayName = "$STR_ALIVE_MP_FIELDWORK_OBJECTIVES"; tooltip = "$STR_ALIVE_MP_FIELDWORK_OBJECTIVES_COMMENT"; defaultValue = """"""; };

                        // ---- Objective objects -------------------------------------------
                        class HDR_OBJECTIVES : ALiVE_ModuleSubTitle { property = "ALiVE_mil_placement_HDR_OBJECTIVES"; displayName = "$STR_ALIVE_OBJECTIVE_HDR"; ALiVE_showWhen[] = {{"withPlacement", "not", "false"}}; };
                        // AA-style triplet: count Edit + behaviour Combo + picker.
                        class objectiveObjectsCount : Edit
                        {
                                property     = "ALiVE_mil_placement_objectiveObjectsCount";
                                displayName  = "$STR_ALIVE_OBJECTIVE_OBJECTS_COUNT";
                                tooltip      = "$STR_ALIVE_OBJECTIVE_OBJECTS_COUNT_COMMENT";
                                defaultValue = """0""";
                        };
                        class objectiveObjectsChance : Edit
                        {
                                property     = "ALiVE_mil_placement_objectiveObjectsChance";
                                displayName  = "$STR_ALIVE_OBJECTIVE_OBJECTS_CHANCE";
                                tooltip      = "$STR_ALIVE_OBJECTIVE_OBJECTS_CHANCE_COMMENT";
                                defaultValue = """100""";
                                ALiVE_showWhen[] = {{"objectiveObjectsCount", ">", 0}};
                        };
                        class objectiveObjectsBehaviour : Combo
                        {
                                property     = "ALiVE_mil_placement_objectiveObjectsBehaviour";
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
                                property     = "ALiVE_mil_placement_objectiveObjects";
                                displayName  = "$STR_ALIVE_OBJECTIVE_OBJECTS";
                                tooltip      = "$STR_ALIVE_OBJECTIVE_OBJECTS_COMMENT";
                                control      = "ALiVE_ObjectiveObjectChoice";
                                typeName     = "STRING";
                                expression   = "_this setVariable ['objectiveObjects', _value];";
                                defaultValue = """""";
                                ALiVE_showWhen[] = {{"objectiveObjectsCount", ">", 0}};
                        };

                        // ---- Unit placement: Objectives Only hides every section from FORCE COMPOSITION down ----
                        class HDR_PLACEMENT : ALiVE_ModuleSubTitle { property = "ALiVE_mil_placement_HDR_PLACEMENT"; displayName = "$STR_ALIVE_HDR_MILITARY_FORCE_PLACEMENT"; };
                        class withPlacement : Combo { property = "ALiVE_mil_placement_withPlacement"; displayName = "$STR_ALIVE_MP_PLACEMENT"; tooltip = "$STR_ALIVE_MP_PLACEMENT_COMMENT"; defaultValue = """true"""; class Values { class Yes{name="$STR_ALIVE_MP_PLACEMENT_YES";value="true";default=1;}; class No{name="$STR_ALIVE_MP_PLACEMENT_NO";value="false";}; class Units{name="$STR_ALIVE_MP_PLACEMENT_UNITS";value="units";}; }; };

                        // ---- Force composition: the unit sections start here -------------
                        class HDR_FORCE : ALiVE_ModuleSubTitle { property = "ALiVE_mil_placement_HDR_FORCE"; displayName = "$STR_ALIVE_HDR_FORCE_COMPOSITION"; ALiVE_showWhen[] = {{"withPlacement", "not", "false"}}; };
                        class size : Combo
                        {
                                property = "ALiVE_mil_placement_size"; displayName = "$STR_ALIVE_MP_SIZE"; tooltip = "$STR_ALIVE_MP_SIZE_COMMENT"; defaultValue = """200""";
                                class Values { class BNx3{name="$STR_ALIVE_MP_SIZE_BNx3";value=1200;}; class BNx2{name="$STR_ALIVE_MP_SIZE_BNx2";value=800;}; class BN{name="$STR_ALIVE_MP_SIZE_BN";value=400;}; class CYx2{name="$STR_ALIVE_MP_SIZE_CYx2";value=200;default=1;}; class CY{name="$STR_ALIVE_MP_SIZE_CY";value=100;}; class PLx2{name="$STR_ALIVE_MP_SIZE_PLx2";value=60;}; class PL{name="$STR_ALIVE_MP_SIZE_PL";value=30;}; };
                        };
                        class type : Combo
                        {
                                property = "ALiVE_mil_placement_type"; displayName = "$STR_ALIVE_MP_TYPE"; tooltip = "$STR_ALIVE_MP_TYPE_COMMENT"; defaultValue = """Random""";
                                class Values { class RANDOM{name="$STR_ALIVE_MP_TYPE_RANDOM";value="Random";default=1;}; class ARMOR{name="$STR_ALIVE_MP_TYPE_ARMOR";value="Armored";}; class MECH{name="$STR_ALIVE_MP_TYPE_MECH";value="Mechanized";}; class MOTOR{name="$STR_ALIVE_MP_TYPE_MOTOR";value="Motorized";}; class LIGHT{name="$STR_ALIVE_MP_TYPE_LIGHT";value="Infantry";}; class AIR{name="$STR_ALIVE_MP_TYPE_AIR";value="Air";}; class SPECOPS{name="$STR_ALIVE_MP_TYPE_SPECOPS";value="Specops";}; };
                        };
                        class customInfantryCount : Edit { property = "ALiVE_mil_placement_customInfantryCount"; displayName = "$STR_ALIVE_MP_CUSTOM_INFANTRY_COUNT"; tooltip = "$STR_ALIVE_MP_CUSTOM_INFANTRY_COUNT_COMMENT"; defaultValue = """"""; };
                        class customMotorisedCount : Edit { property = "ALiVE_mil_placement_customMotorisedCount"; displayName = "$STR_ALIVE_MP_CUSTOM_MOTORISED_COUNT"; tooltip = "$STR_ALIVE_MP_CUSTOM_MOTORISED_COUNT_COMMENT"; defaultValue = """"""; };
                        class customMechanisedCount : Edit { property = "ALiVE_mil_placement_customMechanisedCount"; displayName = "$STR_ALIVE_MP_CUSTOM_MECHANISED_COUNT"; tooltip = "$STR_ALIVE_MP_CUSTOM_MECHANISED_COUNT_COMMENT"; defaultValue = """"""; };
                        class customArmourCount : Edit { property = "ALiVE_mil_placement_customArmourCount"; displayName = "$STR_ALIVE_MP_CUSTOM_ARMOUR_COUNT"; tooltip = "$STR_ALIVE_MP_CUSTOM_ARMOUR_COUNT_COMMENT"; defaultValue = """"""; };
                        class customSpecOpsCount : Edit { property = "ALiVE_mil_placement_customSpecOpsCount"; displayName = "$STR_ALIVE_MP_CUSTOM_SPECOPS_COUNT"; tooltip = "$STR_ALIVE_MP_CUSTOM_SPECOPS_COUNT_COMMENT"; defaultValue = """"""; };

                        // ---- HQ and placed assets ----------------------------------------
                        class HDR_ASSETS : ALiVE_ModuleSubTitle { property = "ALiVE_mil_placement_HDR_ASSETS"; displayName = "$STR_ALIVE_HDR_FORCE_COMPOSITION_PLACED_ASSETS"; ALiVE_showWhen[] = {{"withPlacement", "not", "false"}}; };
                        // ambientVehicleAmount moved up to bottom of GENERAL
                        // 2026-05-08 so it doesn't trail the OBJECTIVE
                        // OBJECTS section without its own header.
                        class ambientVehicleAmount : Combo
                        {
                                property = "ALiVE_mil_placement_ambientVehicleAmount"; displayName = "$STR_ALIVE_MP_AMBIENT_VEHICLE_AMOUNT"; tooltip = "$STR_ALIVE_MP_AMBIENT_VEHICLE_AMOUNT_COMMENT"; defaultValue = """0""";
                                class Values { class NONE{name="$STR_ALIVE_MP_AMBIENT_VEHICLE_AMOUNT_NONE";value="0";default=1;}; class LOW{name="$STR_ALIVE_MP_AMBIENT_VEHICLE_AMOUNT_LOW";value="0.2";}; class MEDIUM{name="$STR_ALIVE_MP_AMBIENT_VEHICLE_AMOUNT_MEDIUM";value="0.6";}; class HIGH{name="$STR_ALIVE_MP_AMBIENT_VEHICLE_AMOUNT_HIGH";value="1";}; };
                        };
                        class placeHelis : Combo { property = "ALiVE_mil_placement_placeHelis"; displayName = "$STR_ALIVE_MP_PLACE_HELI"; tooltip = "$STR_ALIVE_MP_PLACE_HELI_COMMENT"; defaultValue = """true"""; class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=true;default=1;}; class No{name="$STR_ALIVE_OPT_NO";value=false;}; }; };
                        class placePlanes : Combo { property = "ALiVE_mil_placement_placePlanes"; displayName = "$STR_ALIVE_MP_PLACE_PLANE"; tooltip = "$STR_ALIVE_MP_PLACE_PLANE_COMMENT"; defaultValue = """true"""; class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=true;default=1;}; class No{name="$STR_ALIVE_OPT_NO";value=false;}; }; };
                        class placeSupplies : Combo { property = "ALiVE_mil_placement_placeSupplies"; displayName = "$STR_ALIVE_MP_PLACE_SUPPLIES"; tooltip = "$STR_ALIVE_MP_PLACE_SUPPLIES_COMMENT"; defaultValue = """true"""; class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=true;default=1;}; class No{name="$STR_ALIVE_OPT_NO";value=false;}; }; };

                        // ---- Anti-air ----------------------------------------------------
                        class HDR_ANTIAIR : ALiVE_ModuleSubTitle { property = "ALiVE_mil_placement_HDR_ANTIAIR"; displayName = "$STR_ALIVE_HDR_FORCE_COMPOSITION_ANTI_AIR"; ALiVE_showWhen[] = {{"withPlacement", "not", "false"}}; };
                        class aaCount : Edit { property = "ALiVE_mil_placement_aaCount"; displayName = "$STR_ALIVE_MP_AA_COUNT"; tooltip = "$STR_ALIVE_MP_AA_COUNT_COMMENT"; defaultValue = """0"""; };
                        class aaBehaviour : Combo
                        {
                                property = "ALiVE_mil_placement_aaBehaviour";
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
                                property     = "ALiVE_mil_placement_aaClasses";
                                displayName  = "$STR_ALIVE_MP_AA_CLASSES";
                                tooltip      = "$STR_ALIVE_MP_AA_CLASSES_COMMENT";
                                control      = "ALiVE_AAUnitChoiceMulti";
                                typeName     = "STRING";
                                expression   = "_this setVariable ['aaClasses', _value];";
                                defaultValue = """""";
                                ALiVE_showWhen[] = {{"aaCount", ">", 0}};
                        };

                        // ---- AI artillery ------------------------------------------------
                        class HDR_ARTILLERY : ALiVE_ModuleSubTitle { property = "ALiVE_mil_placement_HDR_ARTILLERY"; displayName = "$STR_ALIVE_HDR_FORCE_COMPOSITION_AI_ARTILLERY"; ALiVE_showWhen[] = {{"withPlacement", "not", "false"}}; };
                        // #1155: Default takes the AI Commander Artillery module's setting for placement areas. The old Yes/No is
                        // kept, hidden, so an older mission's Yes still counts (fnc_MP/fnc_CP "placeArtillery") and Eden shows it here
                        class placeArtillery : ALiVE_MovedAttribute { property = "ALiVE_mil_placement_placeArtillery"; typeName = "BOOL"; expression = "_this setVariable ['placeArtillery', _value];"; defaultValue = "false"; };
                        class placeArtilleryMode : Combo { property = "ALiVE_mil_placement_placeArtilleryMode"; displayName = "$STR_ALIVE_MP_PLACE_ARTILLERY"; tooltip = "$STR_ALIVE_MP_PLACE_ARTILLERY_MODE_COMMENT"; defaultValue = """"""; class Values { class Default{name="$STR_ALIVE_OPT_DEFAULT";value="";default=1;}; class Yes{name="$STR_ALIVE_OPT_YES";value="true";}; class No{name="$STR_ALIVE_OPT_NO";value="false";}; }; };
                        // Optional donor-faction dropdown - shared ALiVE_FactionChoice
                        // substrate, artillery-capable factions only, "(none)" = use
                        // the force faction. See addons/main/CfgVehicles.hpp.
                        class artilleryFaction {
                            property     = "ALiVE_mil_placement_artilleryFaction";
                            displayName  = "$STR_ALIVE_MP_ARTILLERY_FACTION";
                            tooltip      = "$STR_ALIVE_MP_ARTILLERY_FACTION_COMMENT";
                            control      = "ALiVE_FactionChoice_Military_ArtilleryFaction";
                            typeName     = "STRING";
                            expression   = "_this setVariable ['artilleryFaction', _value];";
                            defaultValue = """""";
                                ALiVE_showWhen[] = {{"placeArtilleryMode", "not", "false"}};
                        };
                        // #876 - guns per battery when composing artillery from vehicles
                        // (e.g. RHS M252/M119, which ship no CfgGroups Artillery group)
                        class artillerySectionSize : Combo
                        {
                                property     = "ALiVE_mil_placement_artillerySectionSize";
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
                                property     = "ALiVE_mil_placement_artilleryType";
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
                        class HDR_SEAPATROLS : ALiVE_ModuleSubTitle { property = "ALiVE_mil_placement_HDR_SEAPATROLS"; displayName = "$STR_ALIVE_HDR_FORCE_COMPOSITION_SEA_PATROLS"; ALiVE_showWhen[] = {{"withPlacement", "not", "false"}}; };
                        class placeSeaPatrols : Combo
                        {
                                property = "ALiVE_mil_placement_placeSeaPatrols";
                                displayName = "$STR_ALIVE_MP_PLACE_SEAPATROLS";
                                tooltip = "$STR_ALIVE_MP_PLACE_SEAPATROLS_COMMENT";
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
                                property = "ALiVE_mil_placement_seaPatrolFaction";
                                displayName = "$STR_ALIVE_MP_SEAPATROL_FACTION";
                                tooltip = "$STR_ALIVE_MP_SEAPATROL_FACTION_COMMENT";
                                expression = "_this setVariable ['seaPatrolFaction', _value, true];";
                                defaultValue = """""";
                                ALiVE_showWhen[] = {{"placeSeaPatrols", ">", 0}};
                        };

                        // ---- Readiness and reserves --------------------------------------
                        class HDR_RESERVE : ALiVE_ModuleSubTitle { property = "ALiVE_mil_placement_HDR_RESERVE"; displayName = "$STR_ALIVE_MP_HDR_RESERVE"; ALiVE_showWhen[] = {{"withPlacement", "not", "false"}}; };
                        class readinessLevel : Edit { property = "ALiVE_mil_placement_readinessLevel"; displayName = "$STR_ALIVE_MP_READINESS_LEVEL"; tooltip = "$STR_ALIVE_MP_READINESS_LEVEL_COMMENT"; defaultValue = """"""; };
                        class activePatrolPercent : Edit { property = "ALiVE_mil_placement_activePatrolPercent"; displayName = "$STR_ALIVE_MP_ACTIVE_PATROL_PERCENT"; tooltip = "$STR_ALIVE_MP_ACTIVE_PATROL_PERCENT_COMMENT"; defaultValue = """"""; };
                        class reserveEmptyVehicleLocked : Combo
                        {
                                property = "ALiVE_mil_placement_reserveEmptyVehicleLocked"; displayName = "$STR_ALIVE_MP_RESERVE_EMPTY_VEHICLE_LOCKED"; tooltip = "$STR_ALIVE_MP_RESERVE_EMPTY_VEHICLE_LOCKED_COMMENT"; defaultValue = """""";
                                class Values { class DEFAULT{name="$STR_ALIVE_OPT_DEFAULT";value="";default=1;}; class YES{name="$STR_ALIVE_OPT_YES";value="1";}; class NO{name="$STR_ALIVE_OPT_NO";value="0";}; };
                        };
                        class reserveActivationThreshold : Edit { property = "ALiVE_mil_placement_reserveActivationThreshold"; displayName = "$STR_ALIVE_MP_RESERVE_ACTIVATION_THRESHOLD"; tooltip = "$STR_ALIVE_MP_RESERVE_ACTIVATION_THRESHOLD_COMMENT"; defaultValue = """"""; ALiVE_showWhen[] = {{"readinessLevel", "<", 100}, {"readinessLevel", "not", "1"}}; };
                        class reserveActivationCooldown : Edit { property = "ALiVE_mil_placement_reserveActivationCooldown"; displayName = "$STR_ALIVE_MP_RESERVE_ACTIVATION_COOLDOWN"; tooltip = "$STR_ALIVE_MP_RESERVE_ACTIVATION_COOLDOWN_COMMENT"; defaultValue = """"""; ALiVE_showWhen[] = {{"readinessLevel", "<", 100}, {"readinessLevel", "not", "1"}}; };
                        class reserveEngagementMultiplier : Combo
                        {
                                property = "ALiVE_mil_placement_reserveEngagementMultiplier"; displayName = "$STR_ALIVE_MP_RESERVE_ENGAGEMENT_MULTIPLIER"; tooltip = "$STR_ALIVE_MP_RESERVE_ENGAGEMENT_MULTIPLIER_COMMENT"; defaultValue = """""";
                                class Values { class DEFAULT{name="$STR_ALIVE_OPT_DEFAULT";value="";default=1;}; class CLOSE{name="$STR_ALIVE_OPT_1_5X_CLUSTER";value="1.5";}; class NEAR{name="$STR_ALIVE_OPT_2X_CLUSTER";value="2";}; class STANDARD{name="$STR_ALIVE_OPT_3X_CLUSTER";value="3";}; class FAR{name="$STR_ALIVE_OPT_4X_CLUSTER";value="4";}; class WIDE{name="$STR_ALIVE_OPT_6X_CLUSTER";value="6";}; };
                                ALiVE_showWhen[] = {{"readinessLevel", "<", 100}, {"readinessLevel", "not", "1"}};
                        };
                        class reserveLockClearedBuildings : Combo
                        {
                                property = "ALiVE_mil_placement_reserveLockClearedBuildings"; displayName = "$STR_ALIVE_MP_RESERVE_LOCK_CLEARED_BUILDINGS"; tooltip = "$STR_ALIVE_MP_RESERVE_LOCK_CLEARED_BUILDINGS_COMMENT"; defaultValue = """""";
                                class Values { class DEFAULT{name="$STR_ALIVE_OPT_DEFAULT";value="";default=1;}; class YES{name="$STR_ALIVE_OPT_YES";value="1";}; class NO{name="$STR_ALIVE_OPT_NO";value="0";}; };
                                ALiVE_showWhen[] = {{"readinessLevel", "<", 100}, {"readinessLevel", "not", "1"}};
                        };
                        class reserveOrphanCrewBehaviour : Combo
                        {
                                property = "ALiVE_mil_placement_reserveOrphanCrewBehaviour"; displayName = "$STR_ALIVE_MP_RESERVE_ORPHAN_CREW_BEHAVIOUR"; tooltip = "$STR_ALIVE_MP_RESERVE_ORPHAN_CREW_BEHAVIOUR_COMMENT"; defaultValue = """""";
                                class Values { class DEFAULT{name="$STR_ALIVE_OPT_DEFAULT";value="";default=1;}; class INFANTRY{name="$STR_ALIVE_OPT_SPAWN_AS_INFANTRY";value="SpawnAsInfantry";}; class DROP{name="$STR_ALIVE_OPT_DROP_SILENTLY";value="Drop";}; };
                                ALiVE_showWhen[] = {{"readinessLevel", "<", 100}, {"readinessLevel", "not", "1"}};
                        };

                        // ---- Garrisons ---------------------------------------------------
                        class HDR_AMBIENT : ALiVE_ModuleSubTitle { property = "ALiVE_mil_placement_HDR_AMBIENT"; displayName = "$STR_ALIVE_HDR_GARRISONS"; ALiVE_showWhen[] = {{"withPlacement", "not", "false"}}; };
                        class guardProbability : Combo
                        {
                                property = "ALiVE_mil_placement_guardProbability"; displayName = "$STR_ALIVE_MP_AMBIENT_GUARD_AMOUNT"; tooltip = "$STR_ALIVE_MP_AMBIENT_GUARD_AMOUNT_COMMENT"; defaultValue = """0.2""";
                                class Values { class NONE{name="$STR_ALIVE_MP_AMBIENT_GUARD_AMOUNT_NONE";value="0";}; class LOW{name="$STR_ALIVE_MP_AMBIENT_GUARD_AMOUNT_LOW";value="0.2";default=1;}; class MEDIUMLOW{name="$STR_ALIVE_MP_AMBIENT_GUARD_AMOUNT_MEDIUMLOW";value="0.4";}; class MEDIUM{name="$STR_ALIVE_MP_AMBIENT_GUARD_AMOUNT_MEDIUM";value="0.6";}; class MEDIUMHIGH{name="$STR_ALIVE_MP_AMBIENT_GUARD_AMOUNT_MEDIUMHIGH";value="0.8";}; class HIGH{name="$STR_ALIVE_MP_AMBIENT_GUARD_AMOUNT_HIGH";value="1";}; };
                                ALiVE_showWhen[] = {{"guardCount", "empty"}};
                                ALiVE_showStyle = "dim";
                        };
                        class guardCount : Edit { property = "ALiVE_mil_placement_guardCount"; displayName = "$STR_ALIVE_MP_AMBIENT_GUARD_COUNT"; tooltip = "$STR_ALIVE_MP_AMBIENT_GUARD_COUNT_COMMENT"; defaultValue = """"""; };
                        class guardRadius : Edit { property = "ALiVE_mil_placement_guardRadius"; displayName = "$STR_ALIVE_MP_AMBIENT_GUARD_RADIUS"; tooltip = "$STR_ALIVE_MP_AMBIENT_GUARD_RADIUS_COMMENT"; defaultValue = """200"""; };
                        class garrisonPatrolBehaviour : Combo
                        {
                                property = "ALiVE_mil_placement_garrisonPatrolBehaviour";
                                displayName = "$STR_ALIVE_MP_GARRISON_PATROL_BEHAVIOUR";
                                tooltip = "$STR_ALIVE_MP_GARRISON_PATROL_BEHAVIOUR_COMMENT";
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
                                property = "ALiVE_mil_placement_garrisonPatrolSpeed";
                                displayName = "$STR_ALIVE_MP_GARRISON_PATROL_SPEED";
                                tooltip = "$STR_ALIVE_MP_GARRISON_PATROL_SPEED_COMMENT";
                                defaultValue = """LIMITED""";
                                class Values
                                {
                                    class Limited { name = "$STR_ALIVE_OPT_LIMITED_WALK"; value = "LIMITED"; default = 1; };
                                    class Normal { name = "$STR_ALIVE_OPT_NORMAL_JOG"; value = "NORMAL"; };
                                    class Full { name = "$STR_ALIVE_OPT_FULL_RUN"; value = "FULL"; };
                                };
                                ALiVE_showWhen[] = {{"guardPatrolPercentage", ">", 0}};
                        };
                        class vehiclePatrolRadius : Edit { property = "ALiVE_mil_placement_vehiclePatrolRadius"; displayName = "$STR_ALIVE_MP_VEHICLE_PATROL_RADIUS"; tooltip = "$STR_ALIVE_MP_VEHICLE_PATROL_RADIUS_COMMENT"; defaultValue = """"""; };
                        class patrolInsideTAOR : Combo
                        {
                                property = "ALiVE_mil_placement_patrolInsideTAOR";
                                displayName = "$STR_ALIVE_MP_PATROL_INSIDE_TAOR";
                                tooltip = "$STR_ALIVE_MP_PATROL_INSIDE_TAOR_COMMENT";
                                defaultValue = """true""";
                                class Values
                                {
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; default = 1; };
                                    class No { name = "$STR_ALIVE_OPT_NO"; value = "false"; };
                                };
                                ALiVE_showWhenAny[] = {{"taor", "filled"}, {"blacklist", "filled"}};
                        };
                        class garrisonCompositions : Combo { property = "ALiVE_mil_placement_garrisonCompositions"; displayName = "$STR_ALIVE_MP_GARRISON_COMPOSITIONS"; tooltip = "$STR_ALIVE_MP_GARRISON_COMPOSITIONS_COMMENT"; defaultValue = """true"""; class Values { class Yes{name="$STR_ALIVE_OPT_YES";value="true";default=1;}; class No{name="$STR_ALIVE_OPT_NO";value="false";}; }; ALiVE_showWhenAny[] = {{"createFieldHQ", "is", "true"}, {"randomcamps", ">", 0}}; };
                        class fieldworkGarrison : Combo
                        {
                                property = "ALiVE_mil_placement_fieldworkGarrison"; displayName = "$STR_ALIVE_MP_FIELDWORK_GARRISON"; tooltip = "$STR_ALIVE_MP_FIELDWORK_GARRISON_COMMENT"; defaultValue = """PRESET""";
                                class Values { class PRESET{name="$STR_ALIVE_MP_FIELDWORK_FROM_PRESET";value="PRESET";default=1;}; class YES{name="$STR_ALIVE_OPT_YES";value="1";}; class NO{name="$STR_ALIVE_OPT_NO";value="0";}; };
                        };

                        // ---- Mission-wide garrison rules: read from every placement module, whatever its Place units ----
                        class HDR_GARRISON_BLDG : ALiVE_ModuleSubTitle { property = "ALiVE_mil_placement_HDR_GARRISON_BLDG"; displayName = "$STR_ALIVE_HDR_MISSION_WIDE_GARRISON_RULES"; };
                        class guardPatrolPercentage : Edit { property = "ALiVE_mil_placement_guardPatrolPercentage"; displayName = "$STR_ALIVE_MP_AMBIENT_GUARD_PATROL_PERCENT"; tooltip = "$STR_ALIVE_MP_AMBIENT_GUARD_PATROL_PERCENT_COMMENT"; defaultValue = """50"""; };
                        class preferredGarrisonPositions : ALiVE_EditMultilineSQF
                        {
                                property = "ALiVE_mil_placement_preferredGarrisonPositions";
                                displayName = "$STR_ALIVE_MP_PREFERRED_GARRISON_POSITIONS";
                                tooltip = "$STR_ALIVE_MP_PREFERRED_GARRISON_POSITIONS_COMMENT";
                                defaultValue = """""";
                        };
                        class garrisonBuildingBlacklist : ALiVE_EditMultilineSQF
                        {
                                property = "ALiVE_mil_placement_garrisonBuildingBlacklist";
                                displayName = "$STR_ALIVE_MP_GARRISON_BUILDING_BLACKLIST";
                                tooltip = "$STR_ALIVE_MP_GARRISON_BUILDING_BLACKLIST_COMMENT";
                                defaultValue = """""";
                        };
                        class garrisonAreaBlacklist : Edit { property = "ALiVE_mil_placement_garrisonAreaBlacklist"; displayName = "$STR_ALIVE_MP_GARRISON_AREA_BLACKLIST"; tooltip = "$STR_ALIVE_MP_GARRISON_AREA_BLACKLIST_COMMENT"; defaultValue = """"""; };
                        class garrisonOccupancyLimit : Edit { property = "ALiVE_mil_placement_garrisonOccupancyLimit"; displayName = "$STR_ALIVE_MP_GARRISON_OCCUPANCY_LIMIT"; tooltip = "$STR_ALIVE_MP_GARRISON_OCCUPANCY_LIMIT_COMMENT"; defaultValue = """"""; };
                        class HDR_CAMPS : ALiVE_ModuleSubTitle { property = "ALiVE_mil_placement_HDR_CAMPS"; displayName = "$STR_ALIVE_HDR_FIELD_CAMPS_COMPOSITIONS"; };
                        class createHQ : Combo { property = "ALiVE_mil_placement_createHQ"; displayName = "$STR_ALIVE_MP_CREATE_HQ"; tooltip = "$STR_ALIVE_MP_CREATE_HQ_COMMENT"; defaultValue = """true"""; class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=true;default=1;}; class No{name="$STR_ALIVE_OPT_NO";value=false;}; };  ALiVE_showWhen[] = {{"withPlacement", "not", "false"}}; };
                        class createFieldHQ : Combo { property = "ALiVE_mil_placement_createFieldHQ"; displayName = "$STR_ALIVE_MP_CREATE_FIELDHQ"; tooltip = "$STR_ALIVE_MP_CREATE_FIELDHQ_COMMENT"; defaultValue = """true"""; class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=true;default=1;}; class No{name="$STR_ALIVE_OPT_NO";value=false;}; };  ALiVE_showWhen[] = {{"withPlacement", "not", "false"}}; };
                        class mcsJammer : Combo { property = "ALiVE_mil_placement_mcsJammer"; displayName = "$STR_ALIVE_MP_MCS_JAMMER"; tooltip = "$STR_ALIVE_MP_MCS_JAMMER_COMMENT"; defaultValue = """false"""; class Values { class No{name="$STR_ALIVE_OPT_NO";value="false";default=1;}; class Yes{name="$STR_ALIVE_OPT_YES";value="true";}; };  ALiVE_showWhen[] = {{"withPlacement", "not", "false"}}; };
                        class randomcamps : Edit
                        {
                                property = "ALiVE_mil_placement_randomcamps";
                                displayName = "$STR_ALIVE_MP_RANDOMCAMPS";
                                tooltip = "$STR_ALIVE_MP_RANDOMCAMPS_COMMENT";
                                defaultValue = """0""";
                                typeName = "NUMBER";
                        };
                        class campSource : Combo { property = "ALiVE_mil_placement_campSource"; displayName = "$STR_ALIVE_MP_CAMP_SOURCE"; tooltip = "$STR_ALIVE_MP_CAMP_SOURCE_COMMENT"; defaultValue = """all"""; class Values { class All{name="$STR_ALIVE_MP_CAMP_SOURCE_ALL";value="all";default=1;}; class Mission{name="$STR_ALIVE_MP_CAMP_SOURCE_MISSION";value="mission";}; }; ALiVE_showWhenAny[] = {{"randomcamps", ">", 0}}; };
                        // the most groups at one random camp or fieldwork objective, its garrison included (#1175); blank = as any objective
                        // how far random camps stay from military and civilian objectives (#1194); blank = the random camps spacing, from military objectives only
                        class campObjectiveDistance : Edit { property = "ALiVE_mil_placement_campObjectiveDistance"; displayName = "$STR_ALIVE_MP_CAMP_OBJECTIVE_DISTANCE"; tooltip = "$STR_ALIVE_MP_CAMP_OBJECTIVE_DISTANCE_COMMENT"; defaultValue = """"""; ALiVE_showWhenAny[] = {{"randomcamps", ">", 0}}; };
                        class smallObjectiveGroups : Edit { property = "ALiVE_mil_placement_smallObjectiveGroups"; displayName = "$STR_ALIVE_MP_SMALL_OBJECTIVE_GROUPS"; tooltip = "$STR_ALIVE_MP_SMALL_OBJECTIVE_GROUPS_COMMENT"; defaultValue = """"""; };
                        // groups shared out by objective size instead of evenly (#1218)
                        class groupsByObjectiveSize : Combo { property = "ALiVE_mil_placement_groupsByObjectiveSize"; displayName = "$STR_ALIVE_MP_GROUPS_BY_SIZE"; tooltip = "$STR_ALIVE_MP_GROUPS_BY_SIZE_COMMENT"; defaultValue = """true"""; class Values { class No{name="$STR_ALIVE_OPT_NO";value=false;}; class Yes{name="$STR_ALIVE_OPT_YES";value=true;default=1;}; }; };

                        // ---- Custom support classes --------------------------------------
                        class HDR_CUSTOM : ALiVE_ModuleSubTitle { property = "ALiVE_mil_placement_HDR_CUSTOM"; displayName = "$STR_ALIVE_HDR_CUSTOM_SUPPORT_CLASSES"; };
                        class customStaticDataMode : Combo
                        {
                                property = "ALiVE_mil_placement_customStaticDataMode";
                                displayName = "$STR_ALIVE_MP_CUSTOM_MODE";
                                tooltip = "$STR_ALIVE_MP_CUSTOM_MODE_COMMENT";
                                defaultValue = """REPLACE""";
                                class Values
                                {
                                    class Replace { name = "$STR_ALIVE_OPT_REPLACE"; value = "REPLACE"; default = 1; };
                                    class Append  { name = "$STR_ALIVE_OPT_APPEND";  value = "APPEND";  };
                                };
                                ALiVE_showWhenAny[] = {{"customSupports", "filled"}, {"customSupplies", "filled"}};
                        };
                        class customSupports
                        {
                                property     = "ALiVE_mil_placement_customSupports";
                                displayName  = "$STR_ALIVE_MP_CUSTOM_SUPPORTS";
                                tooltip      = "$STR_ALIVE_MP_CUSTOM_SUPPORTS_COMMENT";
                                control      = "ALiVE_FactionStaticDataChoice_Supports";
                                typeName     = "STRING";
                                expression   = "_this setVariable ['customSupports', _value];";
                                defaultValue = """""";
                        };
                        class customSupplies
                        {
                                property     = "ALiVE_mil_placement_customSupplies";
                                displayName  = "$STR_ALIVE_MP_CUSTOM_SUPPLIES";
                                tooltip      = "$STR_ALIVE_MP_CUSTOM_SUPPLIES_COMMENT";
                                control      = "ALiVE_FactionStaticDataChoice_Supplies";
                                typeName     = "STRING";
                                expression   = "_this setVariable ['customSupplies', _value];";
                                defaultValue = """""";
                        };

                        // ---- On spawn hook -----------------------------------------------
                        class HDR_HOOK : ALiVE_ModuleSubTitle { property = "ALiVE_mil_placement_HDR_HOOK"; displayName = "$STR_ALIVE_HDR_ON_SPAWN_HOOK"; ALiVE_showWhen[] = {{"withPlacement", "not", "false"}}; };
                        class onEachSpawn : ALiVE_EditMultilineSQF
                        {
                                property = "ALiVE_mil_placement_onEachSpawn";
                                displayName = "$STR_ALIVE_MP_ON_EACH_SPAWN";
                                tooltip = "$STR_ALIVE_MP_ON_EACH_SPAWN_COMMENT";
                                defaultValue = """""";
                        };
                        class onEachSpawnOnce : Combo
                        {
                                property = "ALiVE_mil_placement_onEachSpawnOnce";
                                displayName = "$STR_ALIVE_MP_ON_EACH_SPAWN_ONCE";
                                tooltip = "$STR_ALIVE_MP_ON_EACH_SPAWN_ONCE_COMMENT";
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
                    description[] = {"$STR_ALIVE_MP_COMMENT","","$STR_ALIVE_MP_USAGE"};
                    sync[] = {"ALiVE_mil_OPCOM","ALiVE_mil_CQB","ALiVE_sys_factioncompiler"};
                    class ALiVE_mil_OPCOM { description[] = {"$STR_ALIVE_OPCOM_COMMENT","","$STR_ALIVE_OPCOM_USAGE"}; position=0; direction=0; optional=1; duplicate=1; };
                    class ALiVE_mil_CQB { description[] = {"$STR_ALIVE_CQB_COMMENT","","$STR_ALIVE_CQB_USAGE"}; position=0; direction=0; optional=1; duplicate=1; };
                    class ALiVE_sys_factioncompiler { description[] = {"Compiled custom faction override module."}; position=0; direction=0; optional=1; duplicate=0; };
                };
        };
};
