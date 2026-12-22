class CfgVehicles {
    class Logic;
    class Module_F : Logic
    {
        class AttributesBase { class Edit; class Combo; class ModuleDescription; class ALiVE_EditMultilineSQF; };
    };
    class ModuleAliveBase : Module_F
    {
        class AttributesBase : AttributesBase { class ALiVE_ModuleSubTitle; };
        class ModuleDescription;
    };
        class ADDON : ModuleAliveBase
        {
                scope = 1;
                displayName = "$STR_ALIVE_GM";
                function = "ALIVE_fnc_emptyInit";
                functionPriority = 152;
                isGlobal = 2;
                icon = "x\alive\addons\sup_group_manager\icon_sup_group_manager.paa";
                picture = "x\alive\addons\sup_group_manager\icon_sup_group_manager.paa";
                author = MODULE_AUTHOR;
        };
        // Recruitment (#977): sync to objects; players recruit AI into their own group there.
        class ALiVE_sup_recruit : ModuleAliveBase
        {
                scope = 2;
                displayName = "$STR_ALIVE_RECRUIT";
                function = "ALIVE_fnc_recruitInit";
                functionPriority = 153;
                isGlobal = 2;
                icon = "x\alive\addons\sup_group_manager\icon_sup_recruit.paa";
                picture = "x\alive\addons\sup_group_manager\icon_sup_recruit.paa";
                author = MODULE_AUTHOR;
                class Attributes : AttributesBase
                {
                        class HDR_UNITS : ALiVE_ModuleSubTitle { property = "ALiVE_sup_recruit_HDR_UNITS"; displayName = "$STR_ALIVE_HDR_UNITS"; };
                        class unitClasses : Edit
                        {
                                property = "ALiVE_sup_recruit_unitClasses";
                                displayName = "$STR_ALIVE_RECRUIT_CLASSES";
                                tooltip = "$STR_ALIVE_RECRUIT_CLASSES_COMMENT";
                                defaultValue = """""";
                        };
                        class maxGroupSize : Edit
                        {
                                property = "ALiVE_sup_recruit_maxGroupSize";
                                displayName = "$STR_ALIVE_RECRUIT_MAX";
                                tooltip = "$STR_ALIVE_RECRUIT_MAX_COMMENT";
                                defaultValue = """8""";
                                typeName = "NUMBER";
                        };
                        class recruitSkill : Combo
                        {
                                property = "ALiVE_sup_recruit_recruitSkill";
                                displayName = "$STR_ALIVE_RECRUIT_SKILL";
                                tooltip = "$STR_ALIVE_RECRUIT_SKILL_COMMENT";
                                defaultValue = """0""";
                                class Values
                                {
                                        class Default { name = "$STR_ALIVE_OPT_GAME_DEFAULT"; value = "0"; };
                                        class Low     { name = "$STR_ALIVE_OPT_LOW_0_3";    value = "0.3"; };
                                        class Medium  { name = "$STR_ALIVE_OPT_MEDIUM_0_5"; value = "0.5"; };
                                        class High    { name = "$STR_ALIVE_OPT_HIGH_0_7";   value = "0.7"; };
                                        class Elite   { name = "$STR_ALIVE_OPT_ELITE_1_0";  value = "1"; };
                                };
                        };
                        // #1148: recruits get better with kills and time alive, up to a cap; a player save keeps it
                        class recruitExperience : Combo
                        {
                                property = "ALiVE_sup_recruit_recruitExperience";
                                displayName = "$STR_ALIVE_RECRUIT_EXPERIENCE";
                                tooltip = "$STR_ALIVE_RECRUIT_EXPERIENCE_COMMENT";
                                defaultValue = """true""";
                                class Values
                                {
                                        class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                };
                        };
                        class recruitSkillCap : Edit
                        {
                                property = "ALiVE_sup_recruit_recruitSkillCap";
                                displayName = "$STR_ALIVE_RECRUIT_SKILLCAP";
                                tooltip = "$STR_ALIVE_RECRUIT_SKILLCAP_COMMENT";
                                defaultValue = """0.9""";
                                typeName = "STRING";
                                ALiVE_showWhen[] = {{"recruitExperience", "is", "true"}};
                        };
                        class HDR_VEHICLES : ALiVE_ModuleSubTitle { property = "ALiVE_sup_recruit_HDR_VEHICLES"; displayName = "$STR_ALIVE_HDR_VEHICLES"; };
                        class vehicleClasses : Edit
                        {
                                property = "ALiVE_sup_recruit_vehicleClasses";
                                displayName = "$STR_ALIVE_RECRUIT_VEHICLES";
                                tooltip = "$STR_ALIVE_RECRUIT_VEHICLES_COMMENT";
                                defaultValue = """""";
                                ALiVE_showWhen[] = {{"maxVehicles", ">", 0}};
                        };
                        class maxVehicles : Edit
                        {
                                property = "ALiVE_sup_recruit_maxVehicles";
                                displayName = "$STR_ALIVE_RECRUIT_MAX_VEHICLES";
                                tooltip = "$STR_ALIVE_RECRUIT_MAX_VEHICLES_COMMENT";
                                defaultValue = """2""";
                                typeName = "NUMBER";
                        };
                        class HDR_SPAWNING : ALiVE_ModuleSubTitle { property = "ALiVE_sup_recruit_HDR_SPAWNING"; displayName = "$STR_ALIVE_HDR_SPAWNING"; };
                        class spawnPoints : Edit
                        {
                                property = "ALiVE_sup_recruit_spawnPoints";
                                displayName = "$STR_ALIVE_RECRUIT_SPAWN_POINTS";
                                tooltip = "$STR_ALIVE_RECRUIT_SPAWN_POINTS_COMMENT";
                                defaultValue = """""";
                        };
                        class spawnHeight : Edit
                        {
                                property = "ALiVE_sup_recruit_spawnHeight";
                                displayName = "$STR_ALIVE_RECRUIT_SPAWN_HEIGHT";
                                tooltip = "$STR_ALIVE_RECRUIT_SPAWN_HEIGHT_COMMENT";
                                defaultValue = """0""";
                                typeName = "NUMBER";
                                ALiVE_showWhen[] = {{"spawnPoints", "filled"}};
                        };
                        class HDR_FORCEPOOL : ALiVE_ModuleSubTitle { property = "ALiVE_sup_recruit_HDR_FORCEPOOL"; displayName = "$STR_ALIVE_HDR_FORCE_POOL"; };
                        class unitCost : Edit
                        {
                                property = "ALiVE_sup_recruit_unitCost";
                                displayName = "$STR_ALIVE_RECRUIT_UNIT_COST";
                                tooltip = "$STR_ALIVE_RECRUIT_UNIT_COST_COMMENT";
                                defaultValue = """0""";
                                typeName = "NUMBER";
                        };
                        class vehicleCost : Edit
                        {
                                property = "ALiVE_sup_recruit_vehicleCost";
                                displayName = "$STR_ALIVE_RECRUIT_VEHICLE_COST";
                                tooltip = "$STR_ALIVE_RECRUIT_VEHICLE_COST_COMMENT";
                                defaultValue = """0""";
                                typeName = "NUMBER";
                        };
                        class costOverrides : Edit
                        {
                                property = "ALiVE_sup_recruit_costOverrides";
                                displayName = "$STR_ALIVE_RECRUIT_COST_CLASSES";
                                tooltip = "$STR_ALIVE_RECRUIT_COST_CLASSES_COMMENT";
                                defaultValue = """""";
                        };
                        class HDR_OPTIONS : ALiVE_ModuleSubTitle { property = "ALiVE_sup_recruit_HDR_OPTIONS"; displayName = "$STR_ALIVE_HDR_OPTIONS"; };
                        class recruitCode : Edit
                        {
                                property = "ALiVE_sup_recruit_recruitCode";
                                displayName = "$STR_ALIVE_RECRUIT_CODE";
                                tooltip = "$STR_ALIVE_RECRUIT_CODE_COMMENT";
                                control = "EditCodeMulti5";
                                defaultValue = """""";
                        };
                        class recruitInterface : Combo
                        {
                                property = "ALiVE_sup_recruit_recruitInterface";
                                displayName = "$STR_ALIVE_RECRUIT_INTERFACE";
                                tooltip = "$STR_ALIVE_RECRUIT_INTERFACE_COMMENT";
                                defaultValue = """window""";
                                class Values
                                {
                                        class Window  { name = "$STR_ALIVE_RECRUIT_INTERFACE_WINDOW";  value = "window"; };
                                        class Actions { name = "$STR_ALIVE_RECRUIT_INTERFACE_ACTIONS"; value = "actions"; };
                                };
                        };
                        class allowDismiss : Combo
                        {
                                property = "ALiVE_sup_recruit_allowDismiss";
                                displayName = "$STR_ALIVE_RECRUIT_DISMISS";
                                tooltip = "$STR_ALIVE_RECRUIT_DISMISS_COMMENT";
                                defaultValue = """true""";
                                class Values
                                {
                                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                        class Base { name = "$STR_ALIVE_RECRUIT_DISMISS_BASE"; value = "base"; };
                                        class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                };
                        };
                        // what a recruit dismissed at a Logistics Hub gives back (arismagicgr, #1225)
                        class dismissRefund : Combo
                        {
                                property = "ALiVE_sup_recruit_dismissRefund";
                                displayName = "$STR_ALIVE_RECRUIT_REFUND";
                                tooltip = "$STR_ALIVE_RECRUIT_REFUND_COMMENT";
                                defaultValue = """full""";
                                class Values
                                {
                                        class Full { name = "$STR_ALIVE_RECRUIT_REFUND_FULL"; value = "full"; };
                                        class Hub  { name = "$STR_ALIVE_RECRUIT_REFUND_HUB";  value = "hub"; };
                                };
                                ALiVE_showWhen[] = {{"allowDismiss", "not", "false"}};
                        };
                        // recruits rearmed with the kit they came with, at a recruitment point or a Logistics Hub (#1226)
                        class allowRearm : Combo
                        {
                                property = "ALiVE_sup_recruit_allowRearm";
                                displayName = "$STR_ALIVE_RECRUIT_REARM";
                                tooltip = "$STR_ALIVE_RECRUIT_REARM_COMMENT";
                                defaultValue = """true""";
                                class Values
                                {
                                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                        class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                };
                        };
                        class syncedTemplates : Combo
                        {
                                property = "ALiVE_sup_recruit_syncedTemplates";
                                displayName = "$STR_ALIVE_RECRUIT_SYNCED";
                                tooltip = "$STR_ALIVE_RECRUIT_SYNCED_COMMENT";
                                defaultValue = """false""";
                                class Values
                                {
                                        class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                };
                        };
                        // Who may use it by rank, slot or a condition of the mission's own (Jman 27 Nov 2026, AshTray and A. Ares on Discord).
                        // Read by ALIVE_fnc_playerHasAccessRole; empty or Any keeps everyone in, as before.
                        class access_rank : Combo
                        {
                            property = "ALiVE_sup_recruit_access_rank";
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
                            property = "ALiVE_sup_recruit_access_slots";
                            displayName = "$STR_ALIVE_ACCESS_SLOTS";
                            tooltip = "$STR_ALIVE_ACCESS_SLOTS_COMMENT";
                            typeName = "STRING";
                            expression = "_this setVariable ['ALiVE_accessSlots', _value];";
                            defaultValue = """""";
                        };
                        class access_condition : Edit
                        {
                            property = "ALiVE_sup_recruit_access_condition";
                            displayName = "$STR_ALIVE_ACCESS_COND";
                            tooltip = "$STR_ALIVE_ACCESS_COND_COMMENT";
                            control = "EditCodeMulti3";
                            typeName = "STRING";
                            expression = "_this setVariable ['ALiVE_accessCondition', _value];";
                            defaultValue = """""";
                        };
                        class ModuleDescription : ModuleDescription {};
                };
                class ModuleDescription
                {
                        description[] = {"$STR_ALIVE_RECRUIT_COMMENT"};
                        sync[] = {"AnyStaticObject", "AnyVehicle", "AnyPerson"};
                };
        };
        // Rally Points: sync to objects; players (and a leader's AI) travel between them.
        class ALiVE_sup_rally : ModuleAliveBase
        {
                scope = 2;
                displayName = "$STR_ALIVE_RALLY";
                function = "ALIVE_fnc_rallyInit";
                functionPriority = 154;
                isGlobal = 2;
                icon = "x\alive\addons\sup_group_manager\icon_sup_rally.paa";
                picture = "x\alive\addons\sup_group_manager\icon_sup_rally.paa";
                author = MODULE_AUTHOR;
                class Attributes : AttributesBase
                {
                        class HDR_POINTS : ALiVE_ModuleSubTitle { property = "ALiVE_sup_rally_HDR_POINTS"; displayName = "$STR_ALIVE_HDR_RALLY_POINTS"; };
                        class rallyClasses : Edit
                        {
                                property = "ALiVE_sup_rally_rallyClasses";
                                displayName = "$STR_ALIVE_RALLY_CLASSES";
                                tooltip = "$STR_ALIVE_RALLY_CLASSES_COMMENT";
                                defaultValue = """""";
                        };
                        class rallyFOBs : Combo
                        {
                                property = "ALiVE_sup_rally_rallyFOBs";
                                displayName = "$STR_ALIVE_RALLY_FOBS";
                                tooltip = "$STR_ALIVE_RALLY_FOBS_COMMENT";
                                defaultValue = """2""";
                                class Values
                                {
                                        class Off { name = "$STR_ALIVE_OPT_OFF"; value = "0"; };
                                        class T1  { name = "$STR_ALIVE_OPT_FROM_TIER_1_AS_SOON_AS_IT_S_DEPLOYED"; value = "1"; };
                                        class T2  { name = "$STR_ALIVE_OPT_FROM_TIER_2"; value = "2"; };
                                        class T3  { name = "$STR_ALIVE_OPT_FROM_TIER_3"; value = "3"; };
                                };
                        };
                        class rallyHQs : Combo
                        {
                                property = "ALiVE_sup_rally_rallyHQs";
                                displayName = "$STR_ALIVE_RALLY_HQS";
                                tooltip = "$STR_ALIVE_RALLY_HQS_COMMENT";
                                defaultValue = """true""";
                                class Values
                                {
                                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                        class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                };
                        };
                        class rallySide : Combo
                        {
                                property = "ALiVE_sup_rally_rallySide";
                                displayName = "$STR_ALIVE_RALLY_SIDE";
                                tooltip = "$STR_ALIVE_RALLY_SIDE_COMMENT";
                                defaultValue = """ANY""";
                                class Values
                                {
                                        class Any    { name = "$STR_ALIVE_OPT_ANY_SIDE"; value = "ANY"; };
                                        class Blufor { name = "BLUFOR"; value = "WEST"; };
                                        class Opfor  { name = "OPFOR"; value = "EAST"; };
                                        class Indfor { name = "$STR_ALIVE_OPT_INDEPENDENT"; value = "GUER"; };
                                };
                        };
                        // placed rally points can be overrun too (A. Ares on Discord, 27 Oct)
                        class pointOverrun : Edit
                        {
                                property = "ALiVE_sup_rally_pointOverrun";
                                displayName = "$STR_ALIVE_RALLY_POINTOVERRUN";
                                tooltip = "$STR_ALIVE_RALLY_POINTOVERRUN_COMMENT";
                                typeName = "NUMBER";
                                defaultValue = "0";
                        };
                        // an overrun rally point comes back after this long, as a Logistics Hub does
                        class repairTime : Edit
                        {
                                property = "ALiVE_sup_rally_repairTime";
                                displayName = "$STR_ALIVE_RALLY_REPAIRTIME";
                                tooltip = "$STR_ALIVE_RALLY_REPAIRTIME_COMMENT";
                                typeName = "NUMBER";
                                defaultValue = "0";
                        };
                        // a placed one comes back for the enemy holding its ground then (Jman, 4 Nov)
                        class pointCapture : Combo
                        {
                                property = "ALiVE_sup_rally_pointCapture";
                                displayName = "$STR_ALIVE_RALLY_POINTCAPTURE";
                                tooltip = "$STR_ALIVE_RALLY_POINTCAPTURE_COMMENT";
                                defaultValue = """false""";
                                class Values
                                {
                                        class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                };
                        };
                        // a placed one's object deleted when it is overrun (A. Ares on Discord, 27 Oct)
                        class deleteOverrun : Combo
                        {
                                property = "ALiVE_sup_rally_deleteOverrun";
                                displayName = "$STR_ALIVE_RALLY_DELETEOVERRUN";
                                tooltip = "$STR_ALIVE_RALLY_DELETEOVERRUN_COMMENT";
                                defaultValue = """false""";
                                class Values
                                {
                                        class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                };
                        };
                        class HDR_TRAVEL : ALiVE_ModuleSubTitle { property = "ALiVE_sup_rally_HDR_TRAVEL"; displayName = "$STR_ALIVE_HDR_TRAVEL_RULES"; };
                        class squadRadius : Edit
                        {
                                property = "ALiVE_sup_rally_squadRadius";
                                displayName = "$STR_ALIVE_RALLY_SQUAD";
                                tooltip = "$STR_ALIVE_RALLY_SQUAD_COMMENT";
                                defaultValue = """150""";
                                typeName = "NUMBER";
                        };
                        class enemyCheck : Combo
                        {
                                property = "ALiVE_sup_rally_enemyCheck";
                                displayName = "$STR_ALIVE_RALLY_ENEMYCHECK";
                                tooltip = "$STR_ALIVE_RALLY_ENEMYCHECK_COMMENT";
                                defaultValue = """BOTH""";
                                class Values
                                {
                                        class Both { name = "$STR_ALIVE_OPT_BOTH_ENDS"; value = "BOTH"; };
                                        class Dest { name = "$STR_ALIVE_OPT_DESTINATION_ONLY"; value = "DEST"; };
                                        class Here { name = "$STR_ALIVE_OPT_WHERE_YOU_ARE_ONLY"; value = "HERE"; };
                                        class Off  { name = "$STR_ALIVE_OPT_OFF"; value = "OFF"; };
                                };
                        };
                        class enemyRadius : Edit
                        {
                                property = "ALiVE_sup_rally_enemyRadius";
                                displayName = "$STR_ALIVE_RALLY_ENEMY";
                                tooltip = "$STR_ALIVE_RALLY_ENEMY_COMMENT";
                                defaultValue = """100""";
                                typeName = "NUMBER";
                        };
                        class cooldown : Edit
                        {
                                property = "ALiVE_sup_rally_cooldown";
                                displayName = "$STR_ALIVE_RALLY_COOLDOWN";
                                tooltip = "$STR_ALIVE_RALLY_COOLDOWN_COMMENT";
                                defaultValue = """60""";
                                typeName = "NUMBER";
                        };
                        class HDR_LEADER : ALiVE_ModuleSubTitle { property = "ALiVE_sup_rally_HDR_LEADER"; displayName = "$STR_ALIVE_HDR_LEADER_RALLY_POINTS"; };
                        class leaderRally : Combo
                    {
                            property = "ALiVE_sup_rally_leaderRally";
                            displayName = "$STR_ALIVE_RALLY_LEADER";
                            tooltip = "$STR_ALIVE_RALLY_LEADER_COMMENT";
                            defaultValue = """OFF""";
                            class Values
                            {
                                    class Off   { name = "$STR_ALIVE_OPT_OFF"; value = "OFF"; };
                                    class Group { name = "$STR_ALIVE_RALLY_LEADER_GROUP"; value = "GROUP"; };
                                    class Side  { name = "$STR_ALIVE_RALLY_LEADER_SIDE"; value = "SIDE"; };
                            };
                    };
                    class leaderCooldown : Edit
                    {
                            property = "ALiVE_sup_rally_leaderCooldown";
                            displayName = "$STR_ALIVE_RALLY_LEADERCD";
                            tooltip = "$STR_ALIVE_RALLY_LEADERCD_COMMENT";
                            typeName = "NUMBER";
                            defaultValue = "120";
                            ALiVE_showWhen[] = {{"leaderRally", "not", "OFF"}};
                    };
                    class leaderOverrun : Edit
                    {
                            property = "ALiVE_sup_rally_leaderOverrun";
                            displayName = "$STR_ALIVE_RALLY_LEADEROVERRUN";
                            tooltip = "$STR_ALIVE_RALLY_LEADEROVERRUN_COMMENT";
                            typeName = "NUMBER";
                            defaultValue = "30";
                            ALiVE_showWhen[] = {{"leaderRally", "not", "OFF"}};
                    };
                    // one per squad leader, kept after the squad is gone, a respawn position (arismagicgr, #1235)
                    class leaderRallyOne : Combo
                    {
                            property = "ALiVE_sup_rally_leaderRallyOne";
                            displayName = "$STR_ALIVE_RALLY_LEADERONE";
                            tooltip = "$STR_ALIVE_RALLY_LEADERONE_COMMENT";
                            defaultValue = """false""";
                            class Values
                            {
                                    class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                            };
                            ALiVE_showWhen[] = {{"leaderRally", "not", "OFF"}};
                    };
                    class leaderRallyKeep : Combo
                    {
                            property = "ALiVE_sup_rally_leaderRallyKeep";
                            displayName = "$STR_ALIVE_RALLY_LEADERKEEP";
                            tooltip = "$STR_ALIVE_RALLY_LEADERKEEP_COMMENT";
                            defaultValue = """false""";
                            class Values
                            {
                                    class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                            };
                            ALiVE_showWhen[] = {{"leaderRally", "not", "OFF"}};
                    };
                    class leaderRallyRespawn : Combo
                    {
                            property = "ALiVE_sup_rally_leaderRallyRespawn";
                            displayName = "$STR_ALIVE_RALLY_LEADERRESPAWN";
                            tooltip = "$STR_ALIVE_RALLY_LEADERRESPAWN_COMMENT";
                            defaultValue = """false""";
                            class Values
                            {
                                    class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                            };
                            ALiVE_showWhen[] = {{"leaderRally", "not", "OFF"}};
                    };
                    class leaderRallyClass : Edit
                    {
                            property = "ALiVE_sup_rally_leaderRallyClass";
                            displayName = "$STR_ALIVE_RALLY_LEADERCLASS";
                            tooltip = "$STR_ALIVE_RALLY_LEADERCLASS_COMMENT";
                            typeName = "STRING";
                            defaultValue = """""";
                            ALiVE_showWhen[] = {{"leaderRally", "not", "OFF"}};
                    };
                    class leaderRallyInit : ALiVE_EditMultilineSQF
                    {
                            property = "ALiVE_sup_rally_leaderRallyInit";
                            displayName = "$STR_ALIVE_RALLY_LEADERINIT";
                            tooltip = "$STR_ALIVE_RALLY_LEADERINIT_COMMENT";
                            defaultValue = """""";
                            ALiVE_showWhen[] = {{"leaderRally", "not", "OFF"}};
                    };
                    class HDR_MANAGE : ALiVE_ModuleSubTitle { property = "ALiVE_sup_rally_HDR_MANAGE"; displayName = "$STR_ALIVE_HDR_WHO_CAN_MANAGE"; };
                    class rallyManageWho { property = "ALiVE_sup_rally_rallyManageWho"; displayName = "$STR_ALIVE_RALLY_MANAGE_WHO"; tooltip = "$STR_ALIVE_RALLY_MANAGE_WHO_COMMENT"; control = "ALiVE_RallyManageChoice"; typeName = "STRING"; defaultValue = """OWNER"""; };
                    class rallyManageList : Edit { property = "ALiVE_sup_rally_rallyManageList"; displayName = "$STR_ALIVE_RALLY_MANAGE_LIST"; tooltip = "$STR_ALIVE_RALLY_MANAGE_LIST_COMMENT"; typeName = "STRING"; defaultValue = """"""; ALiVE_showWhen[] = {{"rallyManageWho", "has", "LIST"}}; };
                    class HDR_DISPLAY : ALiVE_ModuleSubTitle { property = "ALiVE_sup_rally_HDR_DISPLAY"; displayName = "$STR_ALIVE_HDR_DISPLAY"; };
                    class rallyMarkers : Combo
                        {
                                property = "ALiVE_sup_rally_rallyMarkers";
                                displayName = "$STR_ALIVE_RALLY_MARKERS";
                                tooltip = "$STR_ALIVE_RALLY_MARKERS_COMMENT";
                                defaultValue = """true""";
                                class Values
                                {
                                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                        class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                };
                        };
                        class rallyInterface : Combo
                        {
                                property = "ALiVE_sup_rally_rallyInterface";
                                displayName = "$STR_ALIVE_RALLY_INTERFACE";
                                tooltip = "$STR_ALIVE_RALLY_INTERFACE_COMMENT";
                                defaultValue = """AUTO""";
                                class Values
                                {
                                        class Auto   { name = "$STR_ALIVE_OPT_AUTO"; value = "AUTO"; };
                                        class Scroll { name = "$STR_ALIVE_OPT_SCROLL_WHEEL"; value = "SCROLL"; };
                                        class Ace    { name = "$STR_ALIVE_OPT_ACE_INTERACTION_MENU"; value = "ACE"; };
                                        class Both   { name = "$STR_ALIVE_OPT_BOTH"; value = "BOTH"; };
                                };
                        };
                        class ModuleDescription : ModuleDescription {};
                };
                class ModuleDescription
                {
                        description[] = {"$STR_ALIVE_RALLY_COMMENT"};
                        sync[] = {"AnyStaticObject", "AnyVehicle"};
                };
        };
};
