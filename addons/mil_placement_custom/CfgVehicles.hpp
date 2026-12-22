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
                displayName = "$STR_ALIVE_CMP";
                function = "ALIVE_fnc_CMPInit";
                author = MODULE_AUTHOR;
                functionPriority = 100;
                isGlobal = 1;
                icon = "x\alive\addons\mil_placement_custom\icon_mil_CMP.paa";
                picture = "x\alive\addons\mil_placement_custom\icon_mil_CMP.paa";
                class Attributes : AttributesBase
                {
                        // ---- General -----------------------------------------------------
                        class HDR_GENERAL : ALiVE_ModuleSubTitle { property = "ALiVE_mil_placement_custom_HDR_GENERAL"; displayName = "$STR_ALIVE_HDR_GENERAL"; };
                        class debug : Combo { property = "ALiVE_mil_placement_custom_debug"; displayName = "$STR_ALIVE_CMP_DEBUG"; tooltip = "$STR_ALIVE_CMP_DEBUG_COMMENT"; defaultValue = """false"""; class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=true;}; class No{name="$STR_ALIVE_OPT_NO";value=false;default=1;}; }; };
                        class factions
                        {
                                property     = "ALiVE_mil_placement_custom_factions";
                                displayName  = "$STR_ALIVE_NAME_FORCE_FACTIONS";
                                tooltip      = "$STR_ALIVE_TIP_OPTIONAL_THE_FACTIONS_THIS_OBJECTIVE_SPAWNS";
                                control      = "ALiVE_FactionChoiceMulti_Military_CustomObjectives";
                                typeName     = "STRING";
                                expression   = "_this setVariable ['factions', _value];";
                                defaultValue = """[]""";
                        };
                        // Legacy single-faction slot. Hidden for new missions
                        // but kept so existing SQMs still load. Empty default
                        // lets unsaved legacy values inherit synced OPCOM factions.
                        class faction
                        {
                                property     = "ALiVE_mil_placement_custom_faction";
                                displayName  = "";
                                tooltip      = "";
                                control      = "ALiVE_HiddenAttribute";
                                typeName     = "STRING";
                                expression   = "_this setVariable ['faction', _value];";
                                defaultValue = """""";
                        };
                        class priority : Edit { property = "ALiVE_mil_placement_custom_priority"; displayName = "$STR_ALIVE_CMP_PRIORITY"; tooltip = "$STR_ALIVE_CMP_PRIORITY_COMMENT"; defaultValue = """50"""; };
                        class size : Edit { property = "ALiVE_mil_placement_custom_size"; displayName = "$STR_ALIVE_CMP_SIZE"; tooltip = "$STR_ALIVE_CMP_SIZE_COMMENT"; defaultValue = """300"""; };
                        class allowPlayerTasking : Combo { property = "ALiVE_mil_placement_custom_allowPlayerTasking"; displayName = "$STR_ALIVE_CMP_ALLOW_PLAYER_TASK"; tooltip = "$STR_ALIVE_CMP_ALLOW_PLAYER_TASK_COMMENT"; defaultValue = """true"""; class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=true;default=1;}; class No{name="$STR_ALIVE_OPT_NO";value=false;}; }; };

                        // ---- Mission-wide garrison rules: read from every placement module ----
                        class HDR_GARRISON_BLDG : ALiVE_ModuleSubTitle { property = "ALiVE_mil_placement_custom_HDR_GARRISON_BLDG"; displayName = "$STR_ALIVE_HDR_MISSION_WIDE_GARRISON_RULES"; };
                        class guardPatrolPercentage : Edit { property = "ALiVE_mil_placement_custom_guardPatrolPercentage"; displayName = "$STR_ALIVE_MP_AMBIENT_GUARD_PATROL_PERCENT"; tooltip = "$STR_ALIVE_MP_AMBIENT_GUARD_PATROL_PERCENT_COMMENT"; defaultValue = """50"""; };
                        class preferredGarrisonPositions : ALiVE_EditMultilineSQF
                        {
                                property = "ALiVE_mil_placement_custom_preferredGarrisonPositions";
                                displayName = "$STR_ALIVE_MP_PREFERRED_GARRISON_POSITIONS";
                                tooltip = "$STR_ALIVE_MP_PREFERRED_GARRISON_POSITIONS_COMMENT";
                                defaultValue = """""";
                        };
                        class garrisonBuildingBlacklist : ALiVE_EditMultilineSQF
                        {
                                property = "ALiVE_mil_placement_custom_garrisonBuildingBlacklist";
                                displayName = "$STR_ALIVE_MP_GARRISON_BUILDING_BLACKLIST";
                                tooltip = "$STR_ALIVE_MP_GARRISON_BUILDING_BLACKLIST_COMMENT";
                                defaultValue = """""";
                        };
                        class garrisonAreaBlacklist : Edit { property = "ALiVE_mil_placement_custom_garrisonAreaBlacklist"; displayName = "$STR_ALIVE_MP_GARRISON_AREA_BLACKLIST"; tooltip = "$STR_ALIVE_MP_GARRISON_AREA_BLACKLIST_COMMENT"; defaultValue = """"""; };
                        class garrisonOccupancyLimit : Edit { property = "ALiVE_mil_placement_custom_garrisonOccupancyLimit"; displayName = "$STR_ALIVE_MP_GARRISON_OCCUPANCY_LIMIT"; tooltip = "$STR_ALIVE_MP_GARRISON_OCCUPANCY_LIMIT_COMMENT"; defaultValue = """"""; };

                        // ---- Force composition -------------------------------------------
                        class HDR_FORCE : ALiVE_ModuleSubTitle { property = "ALiVE_mil_placement_custom_HDR_FORCE"; displayName = "$STR_ALIVE_HDR_FORCE_COMPOSITION"; };
                        class customInfantryCount : Edit { property = "ALiVE_mil_placement_custom_customInfantryCount"; displayName = "$STR_ALIVE_CMP_CUSTOM_INFANTRY_COUNT"; tooltip = "$STR_ALIVE_CMP_CUSTOM_INFANTRY_COUNT_COMMENT"; defaultValue = """0"""; };
                        class customMotorisedCount : Edit { property = "ALiVE_mil_placement_custom_customMotorisedCount"; displayName = "$STR_ALIVE_CMP_CUSTOM_MOTORISED_COUNT"; tooltip = "$STR_ALIVE_CMP_CUSTOM_MOTORISED_COUNT_COMMENT"; defaultValue = """0"""; };
                        class customMechanisedCount : Edit { property = "ALiVE_mil_placement_custom_customMechanisedCount"; displayName = "$STR_ALIVE_CMP_CUSTOM_MECHANISED_COUNT"; tooltip = "$STR_ALIVE_CMP_CUSTOM_MECHANISED_COUNT_COMMENT"; defaultValue = """0"""; };
                        class customArmourCount : Edit { property = "ALiVE_mil_placement_custom_customArmourCount"; displayName = "$STR_ALIVE_CMP_CUSTOM_ARMOUR_COUNT"; tooltip = "$STR_ALIVE_CMP_CUSTOM_ARMOUR_COUNT_COMMENT"; defaultValue = """0"""; };
                        class customSpecOpsCount : Edit { property = "ALiVE_mil_placement_custom_customSpecOpsCount"; displayName = "$STR_ALIVE_CMP_CUSTOM_SPECOPS_COUNT"; tooltip = "$STR_ALIVE_CMP_CUSTOM_SPECOPS_COUNT_COMMENT"; defaultValue = """0"""; };

                        // ---- Ambush and patrol groups (#1281) ----------------------------
                        class HDR_FIELD : ALiVE_ModuleSubTitle { property = "ALiVE_mil_placement_custom_HDR_FIELD"; displayName = "$STR_ALIVE_CMP_HDR_FIELD"; };
                        class fieldCount : Edit { property = "ALiVE_mil_placement_custom_fieldCount"; displayName = "$STR_ALIVE_CMP_FIELD_COUNT"; tooltip = "$STR_ALIVE_CMP_FIELD_COUNT_COMMENT"; defaultValue = """0"""; };
                        class fieldDuty : Combo
                        {
                                property = "ALiVE_mil_placement_custom_fieldDuty";
                                displayName = "$STR_ALIVE_CMP_FIELD_DUTY";
                                tooltip = "$STR_ALIVE_CMP_FIELD_DUTY_COMMENT";
                                defaultValue = """AMBUSH""";
                                class Values
                                {
                                    class Ambush { name = "$STR_ALIVE_CMP_FIELD_DUTY_AMBUSH"; value = "AMBUSH"; default = 1; };
                                    class Patrol { name = "$STR_ALIVE_CMP_FIELD_DUTY_PATROL"; value = "PATROL"; };
                                };
                                ALiVE_showWhen[] = {{"fieldCount", ">", 0}};
                        };
                        class fieldType : Combo
                        {
                                property = "ALiVE_mil_placement_custom_fieldType";
                                displayName = "$STR_ALIVE_CMP_FIELD_TYPE";
                                tooltip = "$STR_ALIVE_CMP_FIELD_TYPE_COMMENT";
                                defaultValue = """Infantry""";
                                class Values
                                {
                                    class Infantry { name = "$STR_ALIVE_CMP_FIELD_TYPE_INFANTRY"; value = "Infantry"; default = 1; };
                                    class SpecOps { name = "$STR_ALIVE_CMP_FIELD_TYPE_SPECOPS"; value = "SpecOps"; };
                                    class Motorized { name = "$STR_ALIVE_CMP_FIELD_TYPE_MOTORISED"; value = "Motorized"; };
                                };
                                ALiVE_showWhen[] = {{"fieldCount", ">", 0}};
                        };
                        class fieldSize : Combo
                        {
                                property = "ALiVE_mil_placement_custom_fieldSize";
                                displayName = "$STR_ALIVE_CMP_FIELD_SIZE";
                                tooltip = "$STR_ALIVE_CMP_FIELD_SIZE_COMMENT";
                                defaultValue = """ANY""";
                                class Values
                                {
                                    class Any { name = "$STR_ALIVE_CMP_FIELD_SIZE_ANY"; value = "ANY"; default = 1; };
                                    class Small { name = "$STR_ALIVE_CMP_FIELD_SIZE_SMALL"; value = "SMALL"; };
                                    class Large { name = "$STR_ALIVE_CMP_FIELD_SIZE_LARGE"; value = "LARGE"; };
                                };
                                ALiVE_showWhen[] = {{"fieldCount", ">", 0}};
                        };
                        class fieldRadius : Edit { property = "ALiVE_mil_placement_custom_fieldRadius"; displayName = "$STR_ALIVE_CMP_FIELD_RADIUS"; tooltip = "$STR_ALIVE_CMP_FIELD_RADIUS_COMMENT"; defaultValue = """500"""; ALiVE_showWhen[] = {{"fieldCount", ">", 0}}; };
                        class fieldChance : Edit { property = "ALiVE_mil_placement_custom_fieldChance"; displayName = "$STR_ALIVE_CMP_FIELD_CHANCE"; tooltip = "$STR_ALIVE_CMP_FIELD_CHANCE_COMMENT"; defaultValue = """100"""; ALiVE_showWhen[] = {{"fieldCount", ">", 0}}; };

                        // ---- Garrison groups ---------------------------------------------
                        class HDR_GARRISON_GROUPS : ALiVE_ModuleSubTitle { property = "ALiVE_mil_placement_custom_HDR_GARRISON_GROUPS"; displayName = "$STR_ALIVE_HDR_GARRISON_GROUPS"; ALiVE_showWhen[] = {{"customInfantryCount", ">", 1}}; };
                        class guardProbability : Combo
                        {
                                property = "ALiVE_mil_placement_custom_guardProbability"; displayName = "$STR_ALIVE_MP_AMBIENT_GUARD_AMOUNT"; tooltip = "$STR_ALIVE_CMP_GUARD_AMOUNT_COMMENT"; defaultValue = """0.2""";
                                class Values { class NONE{name="$STR_ALIVE_MP_AMBIENT_GUARD_AMOUNT_NONE";value="0";}; class LOW{name="$STR_ALIVE_MP_AMBIENT_GUARD_AMOUNT_LOW";value="0.2";default=1;}; class MEDIUMLOW{name="$STR_ALIVE_MP_AMBIENT_GUARD_AMOUNT_MEDIUMLOW";value="0.4";}; class MEDIUM{name="$STR_ALIVE_MP_AMBIENT_GUARD_AMOUNT_MEDIUM";value="0.6";}; class MEDIUMHIGH{name="$STR_ALIVE_MP_AMBIENT_GUARD_AMOUNT_MEDIUMHIGH";value="0.8";}; class HIGH{name="$STR_ALIVE_MP_AMBIENT_GUARD_AMOUNT_HIGH";value="1";}; };
                                ALiVE_showWhen[] = {{"guardCount", "empty"}};
                                ALiVE_showStyle = "dim";
                        };
                        class guardCount : Edit { property = "ALiVE_mil_placement_custom_guardCount"; displayName = "$STR_ALIVE_MP_AMBIENT_GUARD_COUNT"; tooltip = "$STR_ALIVE_MP_AMBIENT_GUARD_COUNT_COMMENT"; defaultValue = """"""; };

                        // ---- Garrisons ---------------------------------------------------
                        class HDR_AMBIENT : ALiVE_ModuleSubTitle { property = "ALiVE_mil_placement_custom_HDR_AMBIENT"; displayName = "$STR_ALIVE_HDR_GARRISONS"; };
                        class guardRadius : Edit { property = "ALiVE_mil_placement_custom_guardRadius"; displayName = "$STR_ALIVE_MP_AMBIENT_GUARD_RADIUS"; tooltip = "$STR_ALIVE_MP_AMBIENT_GUARD_RADIUS_COMMENT"; defaultValue = """200"""; };
                        class garrisonPatrolBehaviour : Combo
                        {
                                property = "ALiVE_mil_placement_custom_garrisonPatrolBehaviour";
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
                                property = "ALiVE_mil_placement_custom_garrisonPatrolSpeed";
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
                        // Fieldworks (#1155 follow-up): the trenches and bunkers the terrain's index lists, as on Military Placement
                        class fieldworkUse : Combo
                        {
                                property = "ALiVE_mil_placement_custom_fieldworkUse";
                                displayName = "$STR_ALIVE_MP_FIELDWORK_USE";
                                tooltip = "$STR_ALIVE_CMP_FIELDWORK_USE_COMMENT";
                                defaultValue = """IGNORE""";
                                class Values
                                {
                                    class Ignore { name = "$STR_ALIVE_MP_FIELDWORK_USE_IGNORE"; value = "IGNORE"; default = 1; };
                                    class Garrison { name = "$STR_ALIVE_MP_FIELDWORK_USE_GARRISON"; value = "GARRISON"; };
                                };
                        };
                        class garrisonCompositions : Combo { property = "ALiVE_mil_placement_custom_garrisonCompositions"; displayName = "$STR_ALIVE_CMP_GARRISON_COMPOSITIONS"; tooltip = "$STR_ALIVE_CMP_GARRISON_COMPOSITIONS_COMMENT"; defaultValue = """true"""; class Values { class Yes{name="$STR_ALIVE_OPT_YES";value="true";default=1;}; class No{name="$STR_ALIVE_OPT_NO";value="false";}; }; };

                        // ---- Readiness and reserves --------------------------------------
                        // Reserve-pool attributes - shared semantics with mil_placement.
                        // Stringtable keys are canonical in mil_placement (STR_ALIVE_MP_*)
                        // and cross-referenced here; keeps a single source of truth across
                        // the four placement modules that have a Readiness attribute.
                        class HDR_RESERVE : ALiVE_ModuleSubTitle { property = "ALiVE_mil_placement_custom_HDR_RESERVE"; displayName = "$STR_ALIVE_MP_HDR_RESERVE"; };
                        class readinessLevel : Edit { property = "ALiVE_mil_placement_custom_readinessLevel"; displayName = "$STR_ALIVE_CMP_READINESS_LEVEL"; tooltip = "$STR_ALIVE_CMP_READINESS_LEVEL_COMMENT"; defaultValue = """"""; };
                        class activePatrolPercent : Edit { property = "ALiVE_mil_placement_custom_activePatrolPercent"; displayName = "$STR_ALIVE_MP_ACTIVE_PATROL_PERCENT"; tooltip = "$STR_ALIVE_MP_ACTIVE_PATROL_PERCENT_COMMENT"; defaultValue = """"""; };
                        class reserveEmptyVehicleLocked : Combo
                        {
                                property = "ALiVE_mil_placement_custom_reserveEmptyVehicleLocked"; displayName = "$STR_ALIVE_MP_RESERVE_EMPTY_VEHICLE_LOCKED"; tooltip = "$STR_ALIVE_MP_RESERVE_EMPTY_VEHICLE_LOCKED_COMMENT"; defaultValue = """""";
                                class Values { class DEFAULT{name="$STR_ALIVE_OPT_DEFAULT";value="";default=1;}; class YES{name="$STR_ALIVE_OPT_YES";value="1";}; class NO{name="$STR_ALIVE_OPT_NO";value="0";}; };
                        };
                        class reserveActivationThreshold : Edit { property = "ALiVE_mil_placement_custom_reserveActivationThreshold"; displayName = "$STR_ALIVE_MP_RESERVE_ACTIVATION_THRESHOLD"; tooltip = "$STR_ALIVE_MP_RESERVE_ACTIVATION_THRESHOLD_COMMENT"; defaultValue = """"""; ALiVE_showWhen[] = {{"readinessLevel", "<", 100}, {"readinessLevel", "not", "1"}}; };
                        class reserveActivationCooldown : Edit { property = "ALiVE_mil_placement_custom_reserveActivationCooldown"; displayName = "$STR_ALIVE_MP_RESERVE_ACTIVATION_COOLDOWN"; tooltip = "$STR_ALIVE_MP_RESERVE_ACTIVATION_COOLDOWN_COMMENT"; defaultValue = """"""; ALiVE_showWhen[] = {{"readinessLevel", "<", 100}, {"readinessLevel", "not", "1"}}; };
                        class reserveEngagementMultiplier : Combo
                        {
                                property = "ALiVE_mil_placement_custom_reserveEngagementMultiplier"; displayName = "$STR_ALIVE_MP_RESERVE_ENGAGEMENT_MULTIPLIER"; tooltip = "$STR_ALIVE_MP_RESERVE_ENGAGEMENT_MULTIPLIER_COMMENT"; defaultValue = """""";
                                class Values { class DEFAULT{name="$STR_ALIVE_OPT_DEFAULT";value="";default=1;}; class CLOSE{name="$STR_ALIVE_OPT_1_5X_CLUSTER";value="1.5";}; class NEAR{name="$STR_ALIVE_OPT_2X_CLUSTER";value="2";}; class STANDARD{name="$STR_ALIVE_OPT_3X_CLUSTER";value="3";}; class FAR{name="$STR_ALIVE_OPT_4X_CLUSTER";value="4";}; class WIDE{name="$STR_ALIVE_OPT_6X_CLUSTER";value="6";}; };
                                ALiVE_showWhen[] = {{"readinessLevel", "<", 100}, {"readinessLevel", "not", "1"}};
                        };
                        class reserveLockClearedBuildings : Combo
                        {
                                property = "ALiVE_mil_placement_custom_reserveLockClearedBuildings"; displayName = "$STR_ALIVE_MP_RESERVE_LOCK_CLEARED_BUILDINGS"; tooltip = "$STR_ALIVE_MP_RESERVE_LOCK_CLEARED_BUILDINGS_COMMENT"; defaultValue = """""";
                                class Values { class DEFAULT{name="$STR_ALIVE_OPT_DEFAULT";value="";default=1;}; class YES{name="$STR_ALIVE_OPT_YES";value="1";}; class NO{name="$STR_ALIVE_OPT_NO";value="0";}; };
                                ALiVE_showWhen[] = {{"readinessLevel", "<", 100}, {"readinessLevel", "not", "1"}};
                        };
                        class reserveOrphanCrewBehaviour : Combo
                        {
                                property = "ALiVE_mil_placement_custom_reserveOrphanCrewBehaviour"; displayName = "$STR_ALIVE_MP_RESERVE_ORPHAN_CREW_BEHAVIOUR"; tooltip = "$STR_ALIVE_MP_RESERVE_ORPHAN_CREW_BEHAVIOUR_COMMENT"; defaultValue = """""";
                                class Values { class DEFAULT{name="$STR_ALIVE_OPT_DEFAULT";value="";default=1;}; class INFANTRY{name="$STR_ALIVE_OPT_SPAWN_AS_INFANTRY";value="SpawnAsInfantry";}; class DROP{name="$STR_ALIVE_OPT_DROP_SILENTLY";value="Drop";}; };
                                ALiVE_showWhen[] = {{"readinessLevel", "<", 100}, {"readinessLevel", "not", "1"}};
                        };

                        // ---- AI artillery ------------------------------------------------
                        class HDR_ARTILLERY : ALiVE_ModuleSubTitle { property = "ALiVE_mil_placement_custom_HDR_ARTILLERY"; displayName = "$STR_ALIVE_HDR_AI_ARTILLERY"; };
                        class customArtilleryCount : Edit { property = "ALiVE_mil_placement_custom_customArtilleryCount"; displayName = "$STR_ALIVE_CMP_CUSTOM_ARTILLERY_COUNT"; tooltip = "$STR_ALIVE_CMP_CUSTOM_ARTILLERY_COUNT_COMMENT"; defaultValue = """0"""; };
                        // Optional donor-faction dropdown - shared ALiVE_FactionChoice
                        // substrate, artillery-capable factions only, "(none)" = use
                        // the composition factions. See addons/main/CfgVehicles.hpp.
                        class customArtilleryFaction {
                            property     = "ALiVE_mil_placement_custom_customArtilleryFaction";
                            displayName  = "$STR_ALIVE_CMP_CUSTOM_ARTILLERY_FACTION";
                            tooltip      = "$STR_ALIVE_CMP_CUSTOM_ARTILLERY_FACTION_COMMENT";
                            control      = "ALiVE_FactionChoice_Military_CustomArtilleryFaction";
                            typeName     = "STRING";
                            expression   = "_this setVariable ['customArtilleryFaction', _value];";
                            defaultValue = """""";
                                ALiVE_showWhen[] = {{"customArtilleryCount", ">", 0}};
                        };
                        // #876 - guns per battery when composing artillery from vehicles
                        // (e.g. RHS M252/M119, which ship no CfgGroups Artillery group)
                        class customArtillerySectionSize : Combo
                        {
                                property     = "ALiVE_mil_placement_custom_customArtillerySectionSize";
                                displayName  = "$STR_ALIVE_CMP_CUSTOM_ARTILLERY_SECTION_SIZE";
                                tooltip      = "$STR_ALIVE_CMP_CUSTOM_ARTILLERY_SECTION_SIZE_COMMENT";
                                defaultValue = """4""";
                                class Values
                                {
                                    class Sz1 { name = "1"; value = "1"; };
                                    class Sz2 { name = "2"; value = "2"; };
                                    class Sz3 { name = "3"; value = "3"; };
                                    class Sz4 { name = "4"; value = "4"; default = 1; };
                                    class Sz6 { name = "6"; value = "6"; };
                                    class Sz8 { name = "8"; value = "8"; };
                                };
                                ALiVE_showWhen[] = {{"customArtilleryCount", ">", 0}};
                        };
                        // Artillery type (A. Ares on Discord, 26 Oct)
                        class customArtilleryType : Combo
                        {
                                property     = "ALiVE_mil_placement_custom_customArtilleryType";
                                displayName  = "$STR_ALIVE_CMP_CUSTOM_ARTILLERY_TYPE";
                                tooltip      = "$STR_ALIVE_CMP_CUSTOM_ARTILLERY_TYPE_COMMENT";
                                defaultValue = """ANY""";
                                class Values
                                {
                                    class Any    { name = "$STR_ALIVE_OPT_ANY_SELF_PROPELLED_FIRST"; value = "ANY"; default = 1; };
                                    class Mortar { name = "$STR_ALIVE_OPT_MORTARS"; value = "MORTAR"; };
                                    class Towed  { name = "$STR_ALIVE_OPT_TOWED_GUNS"; value = "TOWED"; };
                                    class SP     { name = "$STR_ALIVE_OPT_SELF_PROPELLED"; value = "SP"; };
                                };
                                ALiVE_showWhen[] = {{"customArtilleryCount", ">", 0}};
                        };

                        // ---- Anti-air ----------------------------------------------------
                        class HDR_ANTIAIR : ALiVE_ModuleSubTitle { property = "ALiVE_mil_placement_custom_HDR_ANTIAIR"; displayName = "$STR_ALIVE_CMP_HDR_ANTIAIR"; };
                        class aaCount : Edit { property = "ALiVE_mil_placement_custom_aaCount"; displayName = "$STR_ALIVE_CMP_AA_COUNT"; tooltip = "$STR_ALIVE_CMP_AA_COUNT_COMMENT"; defaultValue = """0"""; };
                        class aaBehaviour : Combo
                        {
                                property = "ALiVE_mil_placement_custom_aaBehaviour";
                                displayName = "$STR_ALIVE_CMP_AA_BEHAVIOUR";
                                tooltip = "$STR_ALIVE_CMP_AA_BEHAVIOUR_COMMENT";
                                defaultValue = """static""";
                                class Values
                                {
                                    class STATIC  { name = "$STR_ALIVE_CMP_AA_BEHAVIOUR_STATIC";  value = "static"; default = 1; };
                                    class ROAMING { name = "$STR_ALIVE_CMP_AA_BEHAVIOUR_ROAMING"; value = "roaming"; };
                                };
                                ALiVE_showWhen[] = {{"aaCount", ">", 0}};
                        };
                        class aaClasses
                        {
                                property     = "ALiVE_mil_placement_custom_aaClasses";
                                displayName  = "$STR_ALIVE_CMP_AA_CLASSES";
                                tooltip      = "$STR_ALIVE_CMP_AA_CLASSES_COMMENT";
                                control      = "ALiVE_AAUnitChoiceMulti";
                                typeName     = "STRING";
                                expression   = "_this setVariable ['aaClasses', _value];";
                                defaultValue = """""";
                                ALiVE_showWhen[] = {{"aaCount", ">", 0}};
                        };

                        // ---- HQ and placed assets ----------------------------------------
                        class HDR_ASSETS : ALiVE_ModuleSubTitle { property = "ALiVE_mil_placement_custom_HDR_ASSETS"; displayName = "$STR_ALIVE_HDR_HQ_PLACED_ASSETS"; };
                        class composition
                        {
                                property     = "ALiVE_mil_placement_custom_composition";
                                displayName  = "$STR_ALIVE_CMP_COMPOSITION";
                                tooltip      = "$STR_ALIVE_CMP_COMPOSITION_COMMENT";
                                control      = "ALiVE_CompositionChoice_MPCustom";
                                typeName     = "STRING";
                                expression   = "_this setVariable ['composition', _value];";
                                defaultValue = """""";
                        };
                        class createHQ : Combo { property = "ALiVE_mil_placement_custom_createHQ"; displayName = "$STR_ALIVE_CMP_CREATE_HQ"; tooltip = "$STR_ALIVE_CMP_CREATE_HQ_COMMENT"; defaultValue = """false"""; class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=true;}; class No{name="$STR_ALIVE_OPT_NO";value=false;default=1;}; }; };
                        class createFieldHQ : Combo { property = "ALiVE_mil_placement_custom_createFieldHQ"; displayName = "$STR_ALIVE_CMP_CREATE_FIELD_HQ"; tooltip = "$STR_ALIVE_CMP_CREATE_FIELD_HQ_COMMENT"; defaultValue = """false"""; class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=true;}; class No{name="$STR_ALIVE_OPT_NO";value=false;default=1;}; }; };
                        class mcsJammer : Combo { property = "ALiVE_mil_placement_custom_mcsJammer"; displayName = "$STR_ALIVE_MP_MCS_JAMMER"; tooltip = "$STR_ALIVE_MP_MCS_JAMMER_COMMENT"; defaultValue = """false"""; class Values { class No{name="$STR_ALIVE_OPT_NO";value="false";default=1;}; class Yes{name="$STR_ALIVE_OPT_YES";value="true";}; }; };
                        // ambientVehicleAmount + allowPlayerTasking moved up to
                        // bottom of GENERAL 2026-05-08 so they don't trail
                        // the OBJECTIVE OBJECTS section without their own
                        // header.
                        class ambientVehicleAmount : Combo
                        {
                                property = "ALiVE_mil_placement_custom_ambientVehicleAmount"; displayName = "$STR_ALIVE_MP_AMBIENT_VEHICLE_AMOUNT"; tooltip = "$STR_ALIVE_MP_AMBIENT_VEHICLE_AMOUNT_COMMENT"; defaultValue = """0""";
                                class Values { class NONE{name="$STR_ALIVE_MP_AMBIENT_VEHICLE_AMOUNT_NONE";value="0";default=1;}; class LOW{name="$STR_ALIVE_MP_AMBIENT_VEHICLE_AMOUNT_LOW";value="0.2";}; class MEDIUM{name="$STR_ALIVE_MP_AMBIENT_VEHICLE_AMOUNT_MEDIUM";value="0.6";}; class HIGH{name="$STR_ALIVE_MP_AMBIENT_VEHICLE_AMOUNT_HIGH";value="1";}; };
                        };
                        class placeHelis : Combo { property = "ALiVE_mil_placement_custom_placeHelis"; displayName = "$STR_ALIVE_MP_PLACE_HELI"; tooltip = "$STR_ALIVE_MP_PLACE_HELI_COMMENT"; defaultValue = """true"""; class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=true;default=1;}; class No{name="$STR_ALIVE_OPT_NO";value=false;}; }; };
                        class placeSupplies : Combo { property = "ALiVE_mil_placement_custom_placeSupplies"; displayName = "$STR_ALIVE_MP_PLACE_SUPPLIES"; tooltip = "$STR_ALIVE_MP_PLACE_SUPPLIES_COMMENT"; defaultValue = """true"""; class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=true;default=1;}; class No{name="$STR_ALIVE_OPT_NO";value=false;}; }; };

                        // ---- Objective objects -------------------------------------------
                        class HDR_OBJECTIVES : ALiVE_ModuleSubTitle { property = "ALiVE_mil_placement_custom_HDR_OBJECTIVES"; displayName = "$STR_ALIVE_OBJECTIVE_HDR"; };
                        // AA-style triplet: count Edit + behaviour Combo + picker.
                        class objectiveObjectsCount : Edit
                        {
                                property     = "ALiVE_mil_placement_custom_objectiveObjectsCount";
                                displayName  = "$STR_ALIVE_OBJECTIVE_OBJECTS_COUNT";
                                tooltip      = "$STR_ALIVE_OBJECTIVE_OBJECTS_COUNT_COMMENT";
                                defaultValue = """0""";
                        };
                        class objectiveObjectsChance : Edit
                        {
                                property     = "ALiVE_mil_placement_custom_objectiveObjectsChance";
                                displayName  = "$STR_ALIVE_OBJECTIVE_OBJECTS_CHANCE";
                                tooltip      = "$STR_ALIVE_OBJECTIVE_OBJECTS_CHANCE_COMMENT";
                                defaultValue = """100""";
                                ALiVE_showWhen[] = {{"objectiveObjectsCount", ">", 0}};
                        };
                        class objectiveObjectsBehaviour : Combo
                        {
                                property     = "ALiVE_mil_placement_custom_objectiveObjectsBehaviour";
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
                                property     = "ALiVE_mil_placement_custom_objectiveObjects";
                                displayName  = "$STR_ALIVE_OBJECTIVE_OBJECTS";
                                tooltip      = "$STR_ALIVE_OBJECTIVE_OBJECTS_COMMENT";
                                control      = "ALiVE_ObjectiveObjectChoice";
                                typeName     = "STRING";
                                expression   = "_this setVariable ['objectiveObjects', _value];";
                                defaultValue = """""";
                                ALiVE_showWhen[] = {{"objectiveObjectsCount", ">", 0}};
                        };

                        // ---- On spawn hook -----------------------------------------------
                        class HDR_HOOK : ALiVE_ModuleSubTitle { property = "ALiVE_mil_placement_custom_HDR_HOOK"; displayName = "$STR_ALIVE_HDR_ON_SPAWN_HOOK"; };
                        class onEachSpawn : ALiVE_EditMultilineSQF
                        {
                                property = "ALiVE_mil_placement_custom_onEachSpawn";
                                displayName = "$STR_ALIVE_MP_ON_EACH_SPAWN";
                                tooltip = "$STR_ALIVE_MP_ON_EACH_SPAWN_COMMENT";
                                defaultValue = """""";
                        };
                        class onEachSpawnOnce : Combo
                        {
                                property = "ALiVE_mil_placement_custom_onEachSpawnOnce";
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
                    description[] = {"$STR_ALIVE_CMP_COMMENT","","$STR_ALIVE_CMP_USAGE"};
                    sync[] = {"ALiVE_mil_OPCOM","ALiVE_mil_CQB","ALiVE_sys_factioncompiler"};
                    class ALiVE_mil_OPCOM { description[] = {"$STR_ALIVE_OPCOM_COMMENT","","$STR_ALIVE_OPCOM_USAGE"}; position=0; direction=0; optional=1; duplicate=1; };
                    class ALiVE_mil_CQB { description[] = {"$STR_ALIVE_CQB_COMMENT","","$STR_ALIVE_CQB_USAGE"}; position=0; direction=0; optional=1; duplicate=1; };
                    class ALiVE_sys_factioncompiler { description[] = {"Compiled custom faction override module."}; position=0; direction=0; optional=1; duplicate=0; };
                };
        };
};
