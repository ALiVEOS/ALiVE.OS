// Kept at top level so this one custom Eden attribute can inherit the engine
// control classes without shadowing BI's built-in Cfg3DEN attribute classes.
class ctrlControlsGroupNoScrollbars;
class ctrlStatic;
class ctrlCheckbox;

class CfgVehicles {
    class Logic;
    class Module_F : Logic
    {
        class AttributesBase { class Edit; class Combo; class ModuleDescription; };
    };
    class ModuleAliveBase : Module_F
    {
        class AttributesBase : AttributesBase { class ALiVE_ModuleSubTitle; };
        class ModuleDescription;
    };
        class ADDON : ModuleAliveBase
        {
                scope = 2;
                displayName = "$STR_ALIVE_PROFILE_SYSTEM";
                function = "ALIVE_fnc_profileSystemInit";
                author = MODULE_AUTHOR;
                functionPriority = 60;
                isGlobal = 2;
                icon = "x\alive\addons\sys_profile\icon_sys_profile.paa";
                picture = "x\alive\addons\sys_profile\icon_sys_profile.paa";
                class Attributes : AttributesBase
                {
                    // ---- General -----------------------------------------------------
                    class HDR_GENERAL : ALiVE_ModuleSubTitle { property = "ALiVE_sys_profile_HDR_GENERAL"; displayName = "$STR_ALIVE_HDR_GENERAL"; };
                    class debug : Combo { property = "ALiVE_sys_profile_debug"; displayName = "$STR_ALIVE_PROFILE_SYSTEM_DEBUG"; tooltip = "$STR_ALIVE_PROFILE_SYSTEM_DEBUG_COMMENT"; defaultValue = """false"""; class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=true;}; class No{name="$STR_ALIVE_OPT_NO";value=false;default=1;}; }; };
                    class debugVirtualisedProfiles : Combo { property = "ALiVE_sys_profile_debugVirtualisedProfiles"; displayName = "$STR_ALIVE_PROFILE_SYSTEM_DEBUG_VIRT"; tooltip = "$STR_ALIVE_PROFILE_SYSTEM_DEBUG_VIRT_COMMENT"; defaultValue = """false"""; class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=true;}; class No{name="$STR_ALIVE_OPT_NO";value=false;default=1;}; }; };
                    class persistent : Combo { property = "ALiVE_sys_profile_persistent"; displayName = "$STR_ALIVE_PROFILE_SYSTEM_PERSISTENT"; tooltip = "$STR_ALIVE_PROFILE_SYSTEM_PERSISTENT_COMMENT"; defaultValue = """false"""; class Values { class No{name="$STR_ALIVE_OPT_NO";value=false;default=1;}; class Yes{name="$STR_ALIVE_OPT_YES";value=true;}; }; };
                    class syncronised : Combo
                    {
                            property = "ALiVE_sys_profile_syncronised";
                            displayName = "$STR_ALIVE_PROFILE_SYSTEM_SYNC";
                            tooltip = "$STR_ALIVE_PROFILE_SYSTEM_SYNC_COMMENT";
                            defaultValue = """ADD""";
                            class Values
                            {
                                class Add { name = "$STR_ALIVE_PROFILE_SYSTEM_SYNC_ADD"; value = "ADD"; default = 1; };
                                class Ignore { name = "$STR_ALIVE_PROFILE_SYSTEM_SYNC_IGNORE"; value = "IGNORE"; };
                            };
                    };
                    class activeLimiter : Edit { property = "ALiVE_sys_profile_activeLimiter"; displayName = "$STR_ALIVE_PROFILE_SYSTEM_ACTIVE_LIMITER"; tooltip = "$STR_ALIVE_PROFILE_SYSTEM_ACTIVE_LIMITER_COMMENT"; defaultValue = """50"""; };
                    class fairShare : Combo { property = "ALiVE_sys_profile_fairShare"; displayName = "$STR_ALIVE_PROFILE_SYSTEM_FAIR_SHARE"; tooltip = "$STR_ALIVE_PROFILE_SYSTEM_FAIR_SHARE_COMMENT"; expression = "_this setVariable ['fairShare', _value, true];"; defaultValue = """false"""; class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=true;}; class No{name="$STR_ALIVE_OPT_NO";value=false;default=1;}; }; };
                    class zeusSpawn : Combo { property = "ALiVE_sys_profile_zeusSpawn"; displayName = "$STR_ALIVE_PROFILE_SYSTEM_ZEUSSPAWN"; tooltip = "$STR_ALIVE_PROFILE_SYSTEM_ZEUSSPAWN_COMMENT"; defaultValue = """true"""; class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=true;default=1;}; class No{name="$STR_ALIVE_OPT_NO";value=false;}; }; };
                    // crews stand an overturned vehicle up again (profileVehicle "checkOverturned", #1287)
                    class rightOverturned : Combo
                    {
                            property = "ALiVE_sys_profile_rightOverturned";
                            displayName = "$STR_ALIVE_PROFILE_SYSTEM_RIGHTOVERTURNED";
                            tooltip = "$STR_ALIVE_PROFILE_SYSTEM_RIGHTOVERTURNED_COMMENT";
                            typeName = "STRING";
                            defaultValue = """crew""";
                            class Values
                            {
                                class Off    { name = "$STR_ALIVE_PROFILE_SYSTEM_RIGHTOVERTURNED_OFF"; value = "off"; };
                                class Unseen { name = "$STR_ALIVE_PROFILE_SYSTEM_RIGHTOVERTURNED_UNSEEN"; value = "unseen"; };
                                class Crew   { name = "$STR_ALIVE_PROFILE_SYSTEM_RIGHTOVERTURNED_CREW"; value = "crew"; default = 1; };
                            };
                    };

                    // ---- Profile Spawn Modes -----------------------------------------
                    class HDR_SPAWN : ALiVE_ModuleSubTitle { property = "ALiVE_sys_profile_HDR_SPAWN"; displayName = "$STR_ALIVE_HDR_PROFILE_SPAWN_MODES"; };
                    class proximitySpawning
                    {
                            property = "ALiVE_sys_profile_proximitySpawning";
                            displayName = "$STR_ALIVE_PROFILE_SYSTEM_PROXIMITY_SETTINGS";
                            tooltip = "$STR_ALIVE_PROFILE_SYSTEM_PROXIMITY_SPAWNING_COMMENT";
                            control = "ALiVE_ProximitySpawningLocked";
                            typeName = "BOOL";
                            expression = "_this setVariable ['proximitySpawning', true, true];";
                            defaultValue = "true";
                    };
                    class spawnRadius : Edit { property = "ALiVE_sys_profile_spawnRadius"; displayName = "$STR_ALIVE_PROFILE_SYSTEM_SPAWN_RADIUS"; tooltip = "$STR_ALIVE_PROFILE_SYSTEM_SPAWN_RADIUS_COMMENT"; expression = "_this setVariable ['spawnRadius', _value, true];"; defaultValue = """1500"""; };
                    class spawnTypeHeliRadius : Edit { property = "ALiVE_sys_profile_spawnTypeHeliRadius"; displayName = "$STR_ALIVE_PROFILE_SYSTEM_SPAWN_HELI_RADIUS"; tooltip = "$STR_ALIVE_PROFILE_SYSTEM_SPAWN_HELI_RADIUS_COMMENT"; expression = "_this setVariable ['spawnTypeHeliRadius', _value, true];"; defaultValue = """1500"""; };
                    class spawnTypeHeliFastRadius : Edit { property = "ALiVE_sys_profile_spawnTypeHeliFastRadius"; displayName = "$STR_ALIVE_PROFILE_SYSTEM_SPAWN_HELI_FAST_RADIUS"; tooltip = "$STR_ALIVE_PROFILE_SYSTEM_SPAWN_HELI_FAST_RADIUS_COMMENT"; expression = "_this setVariable ['spawnTypeHeliFastRadius', _value, true];"; defaultValue = """600"""; };
                    class spawnTypeJetRadius : Edit { property = "ALiVE_sys_profile_spawnTypeJetRadius"; displayName = "$STR_ALIVE_PROFILE_SYSTEM_SPAWN_JET_RADIUS"; tooltip = "$STR_ALIVE_PROFILE_SYSTEM_SPAWN_JET_RADIUS_COMMENT"; expression = "_this setVariable ['spawnTypeJetRadius', _value, true];"; defaultValue = """0"""; };
                    class spawnRadiusVehicle : Edit { property = "ALiVE_sys_profile_spawnRadiusVehicle"; displayName = "$STR_ALIVE_PROFILE_SYSTEM_SPAWN_VEHICLE_RADIUS"; tooltip = "$STR_ALIVE_PROFILE_SYSTEM_SPAWN_VEHICLE_RADIUS_COMMENT"; expression = "_this setVariable ['spawnRadiusVehicle', _value, true];"; defaultValue = """"""; };
                    class killBoxMarkers
                    {
                            property = "ALiVE_sys_profile_killBoxMarkers";
                            displayName = "$STR_ALIVE_PROFILE_SYSTEM_KILLBOX";
                            tooltip = "$STR_ALIVE_PROFILE_SYSTEM_KILLBOX_COMMENT";
                            control = "Checkbox";
                            typeName = "BOOL";
                            expression = "_this setVariable ['killBoxMarkers', _value, true];";
                            defaultValue = "false";
                    };
                    // who may make a kill box (#1176): blank = anyone
                    class killBoxUsers : Edit { property = "ALiVE_sys_profile_killBoxUsers"; displayName = "$STR_ALIVE_PROFILE_SYSTEM_KILLBOX_USERS"; tooltip = "$STR_ALIVE_PROFILE_SYSTEM_KILLBOX_USERS_COMMENT"; expression = "_this setVariable ['killBoxUsers', _value, true];"; defaultValue = """"""; ALiVE_showWhen[] = {{"killBoxMarkers", "is", "true"}}; };
                    class spawnRadiusUAV : Edit { property = "ALiVE_sys_profile_spawnRadiusUAV"; displayName = "$STR_ALIVE_PROFILE_SYSTEM_SPAWN_UAV_RADIUS"; tooltip = "$STR_ALIVE_PROFILE_SYSTEM_SPAWN_UAV_RADIUS_COMMENT"; expression = "_this setVariable ['spawnRadiusUAV', _value, true];"; defaultValue = """-1"""; };
                    class SPACER_AIR_COMBAT : ALiVE_ModuleSubTitle { property = "ALiVE_sys_profile_SPACER_AIR_COMBAT"; displayName = " "; };
                    class airCombatSpawning
                    {
                            property = "ALiVE_sys_profile_airCombatSpawning";
                            displayName = "$STR_ALIVE_PROFILE_SYSTEM_AIR_COMBAT_SETTINGS";
                            tooltip = "$STR_ALIVE_PROFILE_SYSTEM_AIR_COMBAT_SPAWNING_COMMENT";
                            control = "Checkbox";
                            typeName = "BOOL";
                            expression = "_this setVariable ['airCombatSpawning', _value, true];";
                            defaultValue = "false";
                    };
                    class airCombatPlaneVehicleRadius : Edit { property = "ALiVE_sys_profile_airCombatPlaneVehicleRadius"; displayName = "$STR_ALIVE_PROFILE_SYSTEM_AIR_COMBAT_PLANE_RADIUS"; tooltip = "$STR_ALIVE_PROFILE_SYSTEM_AIR_COMBAT_PLANE_RADIUS_COMMENT"; expression = "_this setVariable ['airCombatPlaneVehicleRadius', _value, true];"; defaultValue = """2500"""; ALiVE_showWhen[] = {{"airCombatSpawning", "is", "true"}}; };
                    class airCombatHelicopterVehicleRadius : Edit { property = "ALiVE_sys_profile_airCombatHelicopterVehicleRadius"; displayName = "$STR_ALIVE_PROFILE_SYSTEM_AIR_COMBAT_HELI_RADIUS"; tooltip = "$STR_ALIVE_PROFILE_SYSTEM_AIR_COMBAT_HELI_RADIUS_COMMENT"; expression = "_this setVariable ['airCombatHelicopterVehicleRadius', _value, true];"; defaultValue = """2000"""; ALiVE_showWhen[] = {{"airCombatSpawning", "is", "true"}}; };
                    // AI Commanders' (MACC) aircraft spawn the enemy's anti-air near them (sys_profile/fnc_profileActivatorAirDefence.sqf)
                    class airDefenceSpawning
                    {
                            property = "ALiVE_sys_profile_airDefenceSpawning";
                            displayName = "$STR_ALIVE_PROFILE_SYSTEM_AIR_DEFENCE_SPAWNING";
                            tooltip = "$STR_ALIVE_PROFILE_SYSTEM_AIR_DEFENCE_SPAWNING_COMMENT";
                            control = "Checkbox";
                            typeName = "BOOL";
                            expression = "_this setVariable ['airDefenceSpawning', _value, true];";
                            defaultValue = "true";
                    };
                    class airDefenceRadius : Edit { property = "ALiVE_sys_profile_airDefenceRadius"; displayName = "$STR_ALIVE_PROFILE_SYSTEM_AIR_DEFENCE_RADIUS"; tooltip = "$STR_ALIVE_PROFILE_SYSTEM_AIR_DEFENCE_RADIUS_COMMENT"; expression = "_this setVariable ['airDefenceRadius', _value, true];"; defaultValue = """4000"""; ALiVE_showWhen[] = {{"airDefenceSpawning", "is", "true"}}; };
                    class SPACER_POST_AIR_COMBAT : ALiVE_ModuleSubTitle { property = "ALiVE_sys_profile_SPACER_POST_AIR_COMBAT"; displayName = " "; };

                    // ---- Despawn Linger ----------------------------------------------
                    class HDR_LINGER : ALiVE_ModuleSubTitle { property = "ALiVE_sys_profile_HDR_LINGER"; displayName = "$STR_ALIVE_HDR_DESPAWN_LINGER"; };
                    class playerOccupantGrace : Edit { property = "ALiVE_sys_profile_playerOccupantGrace"; displayName = "$STR_ALIVE_PROFILE_SYSTEM_PLAYER_OCCUPANT_GRACE"; tooltip = "$STR_ALIVE_PROFILE_SYSTEM_PLAYER_OCCUPANT_GRACE_COMMENT"; defaultValue = """300"""; };
                    class postDeathGrace : Edit { property = "ALiVE_sys_profile_postDeathGrace"; displayName = "$STR_ALIVE_PROFILE_SYSTEM_POST_DEATH_GRACE"; tooltip = "$STR_ALIVE_PROFILE_SYSTEM_POST_DEATH_GRACE_COMMENT"; defaultValue = """120"""; };
                    class postDeathRadius : Edit { property = "ALiVE_sys_profile_postDeathRadius"; displayName = "$STR_ALIVE_PROFILE_SYSTEM_POST_DEATH_RADIUS"; tooltip = "$STR_ALIVE_PROFILE_SYSTEM_POST_DEATH_RADIUS_COMMENT"; defaultValue = """500"""; };
                    class midCombatExtension : Edit { property = "ALiVE_sys_profile_midCombatExtension"; displayName = "$STR_ALIVE_PROFILE_SYSTEM_MID_COMBAT_EXTENSION"; tooltip = "$STR_ALIVE_PROFILE_SYSTEM_MID_COMBAT_EXTENSION_COMMENT"; defaultValue = """60"""; };

                    // ---- Virtual Combat ----------------------------------------------
                    class HDR_VCOMBAT : ALiVE_ModuleSubTitle { property = "ALiVE_sys_profile_HDR_VCOMBAT"; displayName = "$STR_ALIVE_HDR_VIRTUAL_COMBAT"; };
                    class speedModifier : Combo
                    {
                            property = "ALiVE_sys_profile_speedModifier";
                            displayName = "$STR_ALIVE_PROFILE_SYSTEM_SPEED_MODIFIER";
                            tooltip = "$STR_ALIVE_PROFILE_SYSTEM_SPEED_MODIFIER_COMMENT";
                            defaultValue = """1.00""";
                            class Values
                            {
                                class Insane { name = "$STR_ALIVE_OPT_FASTEST_2_00"; value = "2.00"; };
                                class Crazy { name = "$STR_ALIVE_OPT_FASTER_1_75"; value = "1.75"; };
                                class Extremer { name = "$STR_ALIVE_OPT_FAST_1_50"; value = "1.50"; };
                                class Extreme { name = "$STR_ALIVE_OPT_QUICK_1_25"; value = "1.25"; };
                                class None { name = "$STR_ALIVE_OPT_REGULAR_1_00"; value = "1.00"; default = 1; };
                                class High { name = "$STR_ALIVE_OPT_SLOW_0_75"; value = "0.75"; };
                                class Medium { name = "$STR_ALIVE_OPT_SLOWER_0_50"; value = "0.50"; };
                                class Low { name = "$STR_ALIVE_OPT_SLOWEST_0_25"; value = "0.25"; };
                            };
                    };
                    class virtualcombat_speedmodifier : Combo
                    {
                            property = "ALiVE_sys_profile_virtualcombat_speedmodifier";
                            displayName = "$STR_ALIVE_PROFILE_SYSTEM_VIRTUAL_COMBAT_SPEED_MODIFIER";
                            tooltip = "$STR_ALIVE_PROFILE_SYSTEM_VIRTUAL_COMBAT_SPEED_MODIFIER_COMMENT";
                            defaultValue = """0.75""";
                            class Values
                            {
                                class Fastest { name = "$STR_ALIVE_OPT_FASTEST_1_75"; Value = 1.75; };
                                class Faster { name = "$STR_ALIVE_OPT_FASTER_1_50"; Value = 1.50; };
                                class Fast { name = "$STR_ALIVE_OPT_FAST_1_25"; Value = 1.25; };
                                class Quick { name = "$STR_ALIVE_OPT_QUICK_1_00"; Value = 1.00; };
                                class Regular { name = "$STR_ALIVE_OPT_REGULAR_0_75"; Value = 0.75; default = 1; };
                                class Slow { name = "$STR_ALIVE_OPT_SLOW_0_50"; Value = 0.50; };
                                class Slower { name = "$STR_ALIVE_OPT_SLOWER_0_35"; Value = 0.35; };
                                class Slowest { name = "$STR_ALIVE_OPT_SLOWEST_0_10"; Value = 0.10; };
                            };
                    };
                    class virtualcombat_rangemodifier : Edit { property = "ALiVE_sys_profile_virtualcombat_rangemodifier"; displayName = "$STR_ALIVE_PROFILE_SYSTEM_VIRTUAL_COMBAT_RANGE_MODIFIER"; tooltip = "$STR_ALIVE_PROFILE_SYSTEM_VIRTUAL_COMBAT_RANGE_MODIFIER_COMMENT"; defaultValue = """255"""; };

                    // ---- Pathfinding -------------------------------------------------
                    class HDR_PATH : ALiVE_ModuleSubTitle { property = "ALiVE_sys_profile_HDR_PATH"; displayName = "$STR_ALIVE_HDR_PATHFINDING"; };
                    class pathfinding : Combo { property = "ALiVE_sys_profile_pathfinding"; displayName = "$STR_ALIVE_PROFILE_SYSTEM_PATHFINDING"; tooltip = "$STR_ALIVE_PROFILE_SYSTEM_PATHFINDING_COMMENT"; defaultValue = """true"""; class Values { class No{name="$STR_ALIVE_OPT_NO";value=false;}; class Yes{name="$STR_ALIVE_OPT_YES";value=true;default=1;}; }; };
                    class pathfindingSize : Combo
                    {
                            property = "ALiVE_sys_profile_pathfindingSize";
                            displayName = "$STR_ALIVE_PROFILE_SYSTEM_PATHFINDING_GRID";
                            tooltip = "$STR_ALIVE_PROFILE_SYSTEM_PATHFINDING_GRID_COMMENT";
                            // Auto-size tokens (STRING) size the grid from the map's
                            // own worldSize at grid-create, so there's no need to
                            // match a km tier by hand. Default "auto" (balanced).
                            // The 12 hand-tuned km tiers were removed - Auto picks
                            // the right one automatically and the quality levels
                            // cover the only real choice (accuracy vs CPU). A power
                            // user can still force an exact grid from init.sqf via
                            //   [<logic>, "pathfindingSize", [sectorSize, subSize]] call ALiVE_fnc_profileSystem;
                            // the resolver in fnc_pathfinder still accepts an explicit
                            // pair, so older missions that saved one keep working.
                            typeName = "STRING";
                            defaultValue = """auto""";
                            class Values
                            {
                                class Auto { name = "$STR_ALIVE_OPT_AUTO_SIZE_TO_MAP_RECOMMENDED"; value = "auto"; default = 1; };
                                class AutoHigh { name = "$STR_ALIVE_OPT_AUTO_HIGH_DETAIL"; value = "high"; };
                                class AutoMed { name = "$STR_ALIVE_OPT_AUTO_BALANCED"; value = "med"; };
                                class AutoLow { name = "$STR_ALIVE_OPT_AUTO_PERFORMANCE"; value = "low"; };
                            };
                            ALiVE_showWhen[] = {{"pathfinding", "is", "true"}};
                    };
                    // Route memory (#1086): ground routes avoid where their side has been hurt and vary
                    // from one request to the next. Off routes exactly as before.
                    class routeMemory : Combo
                    {
                            property = "ALiVE_sys_profile_routeMemory";
                            displayName = "$STR_ALIVE_PROFILE_SYSTEM_ROUTEMEMORY";
                            tooltip = "$STR_ALIVE_PROFILE_SYSTEM_ROUTEMEMORY_COMMENT";
                            typeName = "STRING";
                            defaultValue = """off""";
                            class Values
                            {
                                class Off  { name = "$STR_ALIVE_OPT_OFF"; value = "off"; default = 1; };
                                class Low  { name = "$STR_ALIVE_OPT_LOW"; value = "low"; };
                                class High { name = "$STR_ALIVE_OPT_HIGH"; value = "high"; };
                            };
                            ALiVE_showWhen[] = {{"pathfinding", "is", "true"}};
                    };
                    // Debug-draw toggles (independent of the module Debug flag).
                    // Both can also be flipped live by a logged-in admin via the
                    // ALiVE menu (Admin Options -> Profile System).
                    class pathfindingDrawGrid : Combo
                    {
                            property = "ALiVE_sys_profile_pathfindingDrawGrid";
                            displayName = "$STR_ALIVE_PROFILE_SYSTEM_PATHFINDING_DRAWGRID";
                            tooltip = "$STR_ALIVE_PROFILE_SYSTEM_PATHFINDING_DRAWGRID_COMMENT";
                            defaultValue = """false""";
                            class Values { class No{name="$STR_ALIVE_OPT_NO";value=false;default=1;}; class Yes{name="$STR_ALIVE_OPT_YES";value=true;}; };
                            ALiVE_showWhen[] = {{"pathfinding", "is", "true"}};
                    };
                    class pathfindingDrawPaths : Combo
                    {
                            property = "ALiVE_sys_profile_pathfindingDrawPaths";
                            displayName = "$STR_ALIVE_PROFILE_SYSTEM_PATHFINDING_DRAWPATHS";
                            tooltip = "$STR_ALIVE_PROFILE_SYSTEM_PATHFINDING_DRAWPATHS_COMMENT";
                            defaultValue = """false""";
                            class Values { class No{name="$STR_ALIVE_OPT_NO";value=false;default=1;}; class Yes{name="$STR_ALIVE_OPT_YES";value=true;}; };
                            ALiVE_showWhen[] = {{"pathfinding", "is", "true"}};
                    };
                    class seaTransport : Combo
                    {
                            property = "ALiVE_sys_profile_seaTransport";
                            displayName = "$STR_ALIVE_PROFILE_SYSTEM_SEATRANSPORT";
                            tooltip = "$STR_ALIVE_PROFILE_SYSTEM_SEATRANSPORT_COMMENT";
                            typeName = "STRING";
                            defaultValue = """auto""";
                            class Values
                            {
                                class Auto   { name = "$STR_ALIVE_OPT_AUTO_FACTION_BOATS_ONLY";     value = "auto"; default = 1; };
                                class Always { name = "$STR_ALIVE_OPT_ALWAYS_GENERIC_BOAT_FALLBACK"; value = "always"; };
                                class Never  { name = "$STR_ALIVE_OPT_NEVER_INFANTRY_STAY_ON_LAND";  value = "never"; };
                            };
                    };

                    // ---- Advanced (#1155): settings most missions leave alone ----------
                    class HDR_ADVANCED : ALiVE_ModuleSubTitle { property = "ALiVE_sys_profile_HDR_ADVANCED"; displayName = "$STR_ALIVE_HDR_ADVANCED"; };
                    class smoothSpawn : Edit { property = "ALiVE_sys_profile_smoothSpawn"; displayName = "$STR_ALIVE_PROFILE_SYSTEM_SMOOTHSPAWN"; tooltip = "$STR_ALIVE_PROFILE_SYSTEM_SMOOTHSPAWN_COMMENT"; defaultValue = """0.3"""; };
                    class vehicleSpawnSettleSeconds : Edit
                    {
                            property = "ALiVE_sys_profile_vehicleSpawnSettleSeconds";
                            displayName = "$STR_ALIVE_PROFILE_SYSTEM_VEH_SETTLE";
                            tooltip = "$STR_ALIVE_PROFILE_SYSTEM_VEH_SETTLE_COMMENT";
                            defaultValue = """15""";
                            typeName = "NUMBER";
                    };

                    // ---- Outbreak: shows when the Required module's Game Mode is Outbreak ----
                    class HDR_OUTBREAK : ALiVE_ModuleSubTitle { property = "ALiVE_sys_profile_HDR_OUTBREAK"; displayName = "$STR_ALIVE_HDR_OUTBREAK_GAME_MODE"; ALiVE_showWhen[] = {{"@ALiVE_require/ALiVE_GAMEMODE", "is", "outbreak"}}; };
                    class zombieFactions : Edit { property = "ALiVE_sys_profile_zombieFactions"; displayName = "$STR_ALIVE_PROFILE_SYSTEM_ZOMBIE_FACTIONS"; tooltip = "$STR_ALIVE_PROFILE_SYSTEM_ZOMBIE_FACTIONS_COMMENT"; defaultValue = """"""; };
                    class zombieMeleeDamage : Edit { property = "ALiVE_sys_profile_zombieMeleeDamage"; displayName = "$STR_ALIVE_PROFILE_SYSTEM_ZOMBIE_MELEE"; tooltip = "$STR_ALIVE_PROFILE_SYSTEM_ZOMBIE_MELEE_COMMENT"; defaultValue = """0.015"""; };
                    class zombieHuntRange : Edit { property = "ALiVE_sys_profile_zombieHuntRange"; displayName = "$STR_ALIVE_PROFILE_SYSTEM_ZOMBIE_HUNT_RANGE"; tooltip = "$STR_ALIVE_PROFILE_SYSTEM_ZOMBIE_HUNT_RANGE_COMMENT"; defaultValue = """100"""; };
                    class zombieBiteDamage : Edit { property = "ALiVE_sys_profile_zombieBiteDamage"; displayName = "$STR_ALIVE_PROFILE_SYSTEM_ZOMBIE_BITE"; tooltip = "$STR_ALIVE_PROFILE_SYSTEM_ZOMBIE_BITE_COMMENT"; defaultValue = """0.3"""; };
                    class zombieInfection : Combo { property = "ALiVE_sys_profile_zombieInfection"; displayName = "$STR_ALIVE_PROFILE_SYSTEM_ZOMBIE_INFECTION"; tooltip = "$STR_ALIVE_PROFILE_SYSTEM_ZOMBIE_INFECTION_COMMENT"; defaultValue = """true"""; class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=true;default=1;}; class No{name="$STR_ALIVE_OPT_NO";value=false;}; }; };
                    class zombieInfectionCap : Edit { property = "ALiVE_sys_profile_zombieInfectionCap"; displayName = "$STR_ALIVE_PROFILE_SYSTEM_ZOMBIE_INFECTION_CAP"; tooltip = "$STR_ALIVE_PROFILE_SYSTEM_ZOMBIE_INFECTION_CAP_COMMENT"; defaultValue = """40"""; ALiVE_showWhen[] = {{"zombieInfection", "is", "true"}}; };
                    class outbreakCaches : Combo { property = "ALiVE_sys_profile_outbreakCaches"; displayName = "$STR_ALIVE_PROFILE_SYSTEM_OUTBREAK_CACHES"; tooltip = "$STR_ALIVE_PROFILE_SYSTEM_OUTBREAK_CACHES_COMMENT"; defaultValue = """false"""; class Values { class No{name="$STR_ALIVE_OPT_NO";value="false";default=1;}; class Yes{name="$STR_ALIVE_OPT_YES";value="true";}; }; };
                    class outbreakCacheCount : Edit { property = "ALiVE_sys_profile_outbreakCacheCount"; displayName = "$STR_ALIVE_PROFILE_SYSTEM_OUTBREAK_CACHE_COUNT"; tooltip = "$STR_ALIVE_PROFILE_SYSTEM_OUTBREAK_CACHE_COUNT_COMMENT"; defaultValue = """12"""; ALiVE_showWhen[] = {{"outbreakCaches", "is", "true"}}; };
                    class outbreakCacheWhere : Combo { property = "ALiVE_sys_profile_outbreakCacheWhere"; displayName = "$STR_ALIVE_PROFILE_SYSTEM_OUTBREAK_CACHE_WHERE"; tooltip = "$STR_ALIVE_PROFILE_SYSTEM_OUTBREAK_CACHE_WHERE_COMMENT"; defaultValue = """fallen"""; class Values { class Fallen{name="$STR_ALIVE_PROFILE_SYSTEM_OUTBREAK_CACHE_WHERE_FALLEN";value="fallen";default=1;}; class Any{name="$STR_ALIVE_PROFILE_SYSTEM_OUTBREAK_CACHE_WHERE_ANY";value="any";}; }; ALiVE_showWhen[] = {{"outbreakCaches", "is", "true"}}; };
                    class outbreakCacheRefill : Edit { property = "ALiVE_sys_profile_outbreakCacheRefill"; displayName = "$STR_ALIVE_PROFILE_SYSTEM_OUTBREAK_CACHE_REFILL"; tooltip = "$STR_ALIVE_PROFILE_SYSTEM_OUTBREAK_CACHE_REFILL_COMMENT"; defaultValue = """60"""; ALiVE_showWhen[] = {{"outbreakCaches", "is", "true"}}; };
                    class outbreakCacheMarkers : Combo { property = "ALiVE_sys_profile_outbreakCacheMarkers"; displayName = "$STR_ALIVE_PROFILE_SYSTEM_OUTBREAK_CACHE_MARKERS"; tooltip = "$STR_ALIVE_PROFILE_SYSTEM_OUTBREAK_CACHE_MARKERS_COMMENT"; defaultValue = """found"""; class Values { class Found{name="$STR_ALIVE_PROFILE_SYSTEM_OUTBREAK_CACHE_MARKERS_FOUND";value="found";default=1;}; class Hidden{name="$STR_ALIVE_PROFILE_SYSTEM_OUTBREAK_CACHE_MARKERS_HIDDEN";value="hidden";}; class All{name="$STR_ALIVE_PROFILE_SYSTEM_OUTBREAK_CACHE_MARKERS_ALL";value="all";}; }; ALiVE_showWhen[] = {{"outbreakCaches", "is", "true"}}; };
                    class outbreakCacheLoot : Edit { property = "ALiVE_sys_profile_outbreakCacheLoot"; displayName = "$STR_ALIVE_PROFILE_SYSTEM_OUTBREAK_CACHE_LOOT"; tooltip = "$STR_ALIVE_PROFILE_SYSTEM_OUTBREAK_CACHE_LOOT_COMMENT"; defaultValue = """"""; ALiVE_showWhen[] = {{"outbreakCaches", "is", "true"}}; };
                    class ModuleDescription : ModuleDescription {};
                };
        };

        class ALiVE_ModuleVirtualise : ModuleAliveBase
        {
                scope = 1;
                scopeCurator = 2;
                displayName = "$STR_ALIVE_PROFILE_VIRTUALISE";
                function = "ALIVE_fnc_zeusVirtualiseInRadius";
                functionPriority = 1;
                isGlobal = 0;
                isDisposable = 1;
                curatorCanAttach = 0;
                author = MODULE_AUTHOR;
                icon = "x\alive\addons\sys_profile\icon_sys_profile.paa";
                picture = "x\alive\addons\sys_profile\icon_sys_profile.paa";
        };
};

// The only custom Eden control in this module: display Proximity Spawn as a
// visibly checked but non-editable setting because proximity spawning is
// mandatory. All other profile attributes use standard Eden controls.
class Cfg3DEN
{
    class Attributes
    {
        class ALiVE_ProximitySpawningLocked: ctrlControlsGroupNoScrollbars
        {
            type = 15;
            style = 0;
            idc = -1;
            x = 0;
            y = 0;
            w = "130 * (pixelW * pixelGrid * 0.5)";
            h = "5 * (pixelH * pixelGrid * 0.5)";
            colorBackground[] = {0, 0, 0, 0};
            colorText[] = {1, 1, 1, 1};
            text = "";
            font = "RobotoCondensed";
            sizeEx = "pixelH * pixelGrid * 2.2";
            attributeLoad = "private _group = if (_this isEqualType []) then { _this select 0 } else { _this }; private _check = _group controlsGroupCtrl 3101; _check cbSetChecked true; _check ctrlEnable false;";
            attributeSave = "true";

            class VScrollbar {};
            class HScrollbar {};

            class controls
            {
                class Title: ctrlStatic
                {
                    idc = 3100;
                    type = 0;
                    style = 1;
                    x = 0;
                    y = 0;
                    w = "48 * (pixelW * pixelGrid * 0.5)";
                    h = "5 * (pixelH * pixelGrid * 0.5)";
                    colorBackground[] = {0, 0, 0, 0};
                    colorText[] = {1, 1, 1, 1};
                    text = "$STR_ALIVE_PROFILE_SYSTEM_PROXIMITY_SETTINGS";
                    tooltip = "$STR_ALIVE_PROFILE_SYSTEM_PROXIMITY_SPAWNING_COMMENT";
                };

                class Enabled: ctrlCheckbox
                {
                    idc = 3101;
                    type = 77;
                    style = 0;
                    checked = 1;
                    x = "50 * (pixelW * pixelGrid * 0.5)";
                    y = 0;
                    w = "5 * (pixelW * pixelGrid * 0.5)";
                    h = "5 * (pixelH * pixelGrid * 0.5)";
                    color[] = {1, 1, 1, 1};
                    colorDisabled[] = {1, 1, 1, 0.25};
                    colorBackground[] = {0, 0, 0, 0};
                    colorBackgroundDisabled[] = {0, 0, 0, 0};
                    textureChecked = "A3\Ui_f\data\GUI\RscCommon\RscCheckBox\CheckBox_checked_ca.paa";
                    textureUnchecked = "A3\Ui_f\data\GUI\RscCommon\RscCheckBox\CheckBox_unchecked_ca.paa";
                    textureDisabledChecked = "A3\Ui_f\data\GUI\RscCommon\RscCheckBox\CheckBox_checked_ca.paa";
                    textureDisabledUnchecked = "A3\Ui_f\data\GUI\RscCommon\RscCheckBox\CheckBox_unchecked_ca.paa";
                };
            };
        };
    };
};
