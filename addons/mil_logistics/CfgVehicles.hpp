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
            class ALiVE_ModuleSubTitle;
            class ALiVE_EditMultilineSQF;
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
                displayName = "$STR_ALIVE_ML";
                function = "ALIVE_fnc_MLInit";
                author = MODULE_AUTHOR;
                functionPriority = 190;
                isGlobal = 1;
                icon = "x\alive\addons\mil_logistics\icon_mil_ML.paa";
                picture = "x\alive\addons\mil_logistics\icon_mil_ML.paa";
                class Attributes : AttributesBase
                {
                        // ---- General --------------------------------------------------------
                        class HDR_GENERAL : ALiVE_ModuleSubTitle { property = "ALiVE_mil_logistics_HDR_GENERAL"; displayName = "$STR_ALIVE_HDR_GENERAL"; };
                        class debug : Combo
                        {
                                property = "ALiVE_mil_logistics_debug";
                                displayName = "$STR_ALIVE_ML_DEBUG";
                                tooltip = "$STR_ALIVE_ML_DEBUG_COMMENT";
                                defaultValue = """false""";
                                class Values
                                {
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; };
                                    class No { name = "$STR_ALIVE_OPT_NO"; value = false; default = 1; };
                                };
                        };
                        class persistent : Combo
                        {
                                property = "ALiVE_mil_logistics_persistent";
                                displayName = "$STR_ALIVE_ML_PERSISTENT";
                                tooltip = "$STR_ALIVE_ML_PERSISTENT_COMMENT";
                                defaultValue = """false""";
                                class Values
                                {
                                    class No { name = "$STR_ALIVE_OPT_NO"; value = false; default = 1; };
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; };
                                };
                        };
                        class type : Combo
                        {
                                property = "ALiVE_mil_logistics_type";
                                displayName = "$STR_ALIVE_ML_TYPE";
                                tooltip = "$STR_ALIVE_ML_TYPE_COMMENT";
                                defaultValue = """DYNAMIC""";
                                class Values
                                {
                                    class Dynamic { name = "$STR_ALIVE_ML_TYPE_DYNAMIC"; value = "DYNAMIC"; default = 1; };
                                    class FP1000 { name = "$STR_ALIVE_ML_TYPE_STATIC"; value = "STATIC"; };
                                };
                        };
                        class forcePool : Combo
                        {
                                property = "ALiVE_mil_logistics_forcePool";
                                displayName = "$STR_ALIVE_ML_FORCE_POOL";
                                tooltip = "$STR_ALIVE_ML_FORCE_POOL_COMMENT";
                                defaultValue = """1000""";
                                class Values
                                {
                                    class Dynamic { name = "$STR_ALIVE_ML_FORCE_POOL_DYNAMIC"; value = "10"; };
                                    class FPInfinite { name = "$STR_ALIVE_ML_FORCE_POOL_INFINITE"; value = "100000"; };
                                    class FP20000 { name = "$STR_ALIVE_ML_FORCE_POOL_20000"; value = "20000"; };
                                    class FP10000 { name = "$STR_ALIVE_ML_FORCE_POOL_10000"; value = "10000"; };
                                    class FP5000 { name = "$STR_ALIVE_ML_FORCE_POOL_5000"; value = "5000"; };
                                    class FP2500 { name = "$STR_ALIVE_ML_FORCE_POOL_2500"; value = "2500"; };
                                    class FP1000 { name = "$STR_ALIVE_ML_FORCE_POOL_1000"; value = "1000"; default = 1; };
                                    class FP500 { name = "$STR_ALIVE_ML_FORCE_POOL_500"; value = "500"; };
                                    class FP200 { name = "$STR_ALIVE_ML_FORCE_POOL_200"; value = "200"; };
                                    class FP100 { name = "$STR_ALIVE_ML_FORCE_POOL_100"; value = "100"; };
                                    class FP50 { name = "$STR_ALIVE_ML_FORCE_POOL_50"; value = "50"; };
                                    class Typed { name = "$STR_ALIVE_ML_FORCE_POOL_TYPED"; value = "-2"; };
                                    class DynamicTyped { name = "$STR_ALIVE_ML_FORCE_POOL_DYNAMIC_TYPED"; value = "-3"; };
                                };
                        };
                        // #1083: the pool typed in, when Force Pool is set to Typed
                        class forcePoolTyped : Edit
                        {
                                property = "ALiVE_mil_logistics_forcePoolTyped";
                                displayName = "$STR_ALIVE_ML_FORCE_POOL_TYPED_VALUE";
                                tooltip = "$STR_ALIVE_ML_FORCE_POOL_TYPED_VALUE_COMMENT";
                                defaultValue = """1000""";
                                typeName = "NUMBER";
                        };
                        // #263 - generate C2ISTAR protect/ambush tasks that ride real resupply convoys (opt-in)
                        class generateConvoyTasks : Combo
                        {
                                property = "ALiVE_mil_logistics_generateConvoyTasks";
                                displayName = "$STR_ALIVE_ML_CONVOY_TASKS";
                                tooltip = "$STR_ALIVE_ML_CONVOY_TASKS_COMMENT";
                                defaultValue = """false""";
                                class Values
                                {
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                    class No { name = "$STR_ALIVE_OPT_NO"; value = "false"; default = 1; };
                                };
                        };
                        // #426 - generate C2ISTAR protect/shoot-down tasks that ride real heli deliveries (opt-in)
                        class generateHeliTasks : Combo
                        {
                                property = "ALiVE_mil_logistics_generateHeliTasks";
                                displayName = "$STR_ALIVE_ML_HELI_TASKS";
                                tooltip = "$STR_ALIVE_ML_HELI_TASKS_COMMENT";
                                defaultValue = """false""";
                                class Values
                                {
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                    class No { name = "$STR_ALIVE_OPT_NO"; value = "false"; default = 1; };
                                };
                        };
                        // an armed helicopter of the convoy's own faction flying ahead of some ground resupply convoys (opt-in)
                        class convoyEscortChance : Combo
                        {
                                property = "ALiVE_mil_logistics_convoyEscortChance";
                                displayName = "$STR_ALIVE_ML_CONVOY_ESCORT";
                                tooltip = "$STR_ALIVE_ML_CONVOY_ESCORT_COMMENT";
                                defaultValue = """0""";
                                class Values
                                {
                                    class Off { name = "$STR_ALIVE_OPT_OFF"; value = "0"; default = 1; };
                                    class P25 { name = "25%"; value = "25"; };
                                    class P50 { name = "50%"; value = "50"; };
                                    class P75 { name = "75%"; value = "75"; };
                                    class P100 { name = "100%"; value = "100"; };
                                };
                        };
                        // ---- Reinforcement Types --------------------------------------------
                        class HDR_REINF : ALiVE_ModuleSubTitle { property = "ALiVE_mil_logistics_HDR_REINF"; displayName = "$STR_ALIVE_HDR_BATTLEFIELD_CASUALTY_REPLACEMENTS"; };
                        // When to ask, from the AI Commander (#1155). "" is "not set here": an older mission has no value saved
                        // for these, and its commanders keep using their own setting (fnc_OPCOM.sqf)
                        class reinforceThreshold : Combo
                        {
                                property = "ALiVE_mil_logistics_reinforceThreshold";
                                displayName = "$STR_ALIVE_ML_REINF_THRESHOLD";
                                tooltip = "$STR_ALIVE_ML_REINF_THRESHOLD_COMMENT";
                                defaultValue = """""";
                                class Values
                                {
                                    class Default      { name = "$STR_ALIVE_OPT_DEFAULT_75";      value = "";     default = 1; };
                                    class Aggressive   { name = "$STR_ALIVE_OPT_AGGRESSIVE_90";   value = "0.9";  };
                                    class Moderate     { name = "$STR_ALIVE_OPT_MODERATE_75";     value = "0.75"; };
                                    class Conservative { name = "$STR_ALIVE_OPT_CONSERVATIVE_50"; value = "0.5";  };
                                };
                                ALiVE_showWhen[] = {{"reinforceThresholdTyped", "empty"}};
                                ALiVE_showStyle = "dim";
                        };
                        class reinforceThresholdTyped : Edit { property = "ALiVE_mil_logistics_reinforceThresholdTyped"; displayName = "$STR_ALIVE_ML_REINF_THRESHOLD_TYPED"; tooltip = "$STR_ALIVE_ML_REINF_THRESHOLD_TYPED_COMMENT"; defaultValue = """"""; };
                        class reinforceMatchEnemy : Combo
                        {
                                property = "ALiVE_mil_logistics_reinforceMatchEnemy";
                                displayName = "$STR_ALIVE_ML_REINF_MATCH_ENEMY";
                                tooltip = "$STR_ALIVE_ML_REINF_MATCH_ENEMY_COMMENT";
                                defaultValue = """""";
                                class Values
                                {
                                        class Default { name = "$STR_ALIVE_OPT_DEFAULT_NO"; value = "";      default = 1; };
                                        class No      { name = "$STR_ALIVE_OPT_NO";           value = "false"; };
                                        class Yes     { name = "$STR_ALIVE_OPT_YES";          value = "true";  };
                                };
                        };
                        class allowInfantryReinforcement : Combo
                        {
                                property = "ALiVE_mil_logistics_allowInfantryReinforcement";
                                displayName = "$STR_ALIVE_ML_ALLOW_INF";
                                tooltip = "$STR_ALIVE_ML_ALLOW_INF_COMMENT";
                                defaultValue = """true""";
                                class Values
                                {
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; default = 1; };
                                    class No { name = "$STR_ALIVE_OPT_NO"; value = false; };
                                };
                        };
                        class allowMechanisedReinforcement : Combo
                        {
                                property = "ALiVE_mil_logistics_allowMechanisedReinforcement";
                                displayName = "$STR_ALIVE_ML_ALLOW_MECH";
                                tooltip = "$STR_ALIVE_ML_ALLOW_MECH_COMMENT";
                                defaultValue = """true""";
                                class Values
                                {
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; default = 1; };
                                    class No { name = "$STR_ALIVE_OPT_NO"; value = false; };
                                };
                        };
                        class allowMotorisedReinforcement : Combo
                        {
                                property = "ALiVE_mil_logistics_allowMotorisedReinforcement";
                                displayName = "$STR_ALIVE_ML_ALLOW_MOT";
                                tooltip = "$STR_ALIVE_ML_ALLOW_MOT_COMMENT";
                                defaultValue = """true""";
                                class Values
                                {
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; default = 1; };
                                    class No { name = "$STR_ALIVE_OPT_NO"; value = false; };
                                };
                        };
                        class allowArmourReinforcement : Combo
                        {
                                property = "ALiVE_mil_logistics_allowArmourReinforcement";
                                displayName = "$STR_ALIVE_ML_ALLOW_ARM";
                                tooltip = "$STR_ALIVE_ML_ALLOW_ARM_COMMENT";
                                defaultValue = """true""";
                                class Values
                                {
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; default = 1; };
                                    class No { name = "$STR_ALIVE_OPT_NO"; value = false; };
                                };
                        };
                        class allowHeliReinforcement : Combo
                        {
                                property = "ALiVE_mil_logistics_allowHeliReinforcement";
                                displayName = "$STR_ALIVE_ML_ALLOW_HELI";
                                tooltip = "$STR_ALIVE_ML_ALLOW_HELI_COMMENT";
                                defaultValue = """true""";
                                class Values
                                {
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; default = 1; };
                                    class No { name = "$STR_ALIVE_OPT_NO"; value = false; };
                                };
                        };
                        class allowPlaneReinforcement : Combo
                        {
                                property = "ALiVE_mil_logistics_allowPlaneReinforcement";
                                displayName = "$STR_ALIVE_ML_ALLOW_PLANE";
                                tooltip = "$STR_ALIVE_ML_ALLOW_PLANE_COMMENT";
                                defaultValue = """true""";
                                class Values
                                {
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; default = 1; };
                                    class No { name = "$STR_ALIVE_OPT_NO"; value = false; };
                                };
                        };
                        class excludeKinds : Edit
                        {
                                property = "ALiVE_mil_logistics_excludeKinds";
                                displayName = "$STR_ALIVE_ML_EXCLUDE_KINDS";
                                tooltip = "$STR_ALIVE_ML_EXCLUDE_KINDS_COMMENT";
                                defaultValue = """""";
                                typeName = "STRING";
                        };
                        // ---- Transport ------------------------------------------------------
                        class HDR_TRANSPORT : ALiVE_ModuleSubTitle { property = "ALiVE_mil_logistics_HDR_TRANSPORT"; displayName = "$STR_ALIVE_HDR_TRANSPORT"; };
                        class enableAirTransport : Combo
                        {
                                property = "ALiVE_mil_logistics_enableAirTransport";
                                displayName = "$STR_ALIVE_ML_ENABLE_AIR_TRANSPORT";
                                tooltip = "$STR_ALIVE_ML_ENABLE_AIR_TRANSPORT_COMMENT";
                                defaultValue = """true""";
                                class Values
                                {
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; default = 1; };
                                    class No { name = "$STR_ALIVE_OPT_NO"; value = false; };
                                };
                        };
                        class limitTransportToFaction : Combo
                        {
                                property = "ALiVE_mil_logistics_limitTransportToFaction";
                                displayName = "$STR_ALIVE_ML_LIMIT";
                                tooltip = "$STR_ALIVE_ML_LIMIT_COMMENT";
                                defaultValue = """false""";
                                class Values
                                {
                                    class No { name = "$STR_ALIVE_OPT_SIDE_AND_FACTION"; value = false; default = 1; };
                                    class Yes { name = "$STR_ALIVE_OPT_FACTION_ONLY"; value = true; };
                                };
                        };
                        class heliDepartFromAirfield : Combo
                        {
                                property = "ALiVE_mil_logistics_heliDepartFromAirfield";
                                displayName = "$STR_ALIVE_ML_HELI_DEPART_AIRFIELD";
                                tooltip = "$STR_ALIVE_ML_HELI_DEPART_AIRFIELD_COMMENT";
                                defaultValue = """false""";
                                class Values
                                {
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; };
                                    class No { name = "$STR_ALIVE_OPT_NO"; value = false; default = 1; };
                                };
                        };
                        class markSupplyDrops : Combo
                        {
                                property = "ALiVE_mil_logistics_markSupplyDrops";
                                displayName = "$STR_ALIVE_ML_MARK_SUPPLY_DROPS";
                                tooltip = "$STR_ALIVE_ML_MARK_SUPPLY_DROPS_COMMENT";
                                defaultValue = """true""";
                                class Values
                                {
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; default = 1; };
                                    class No { name = "$STR_ALIVE_OPT_NO"; value = false; };
                                };
                        };
                        class truckPoolCap : Edit
                        {
                                property = "ALiVE_mil_logistics_truckPoolCap";
                                displayName = "$STR_ALIVE_ML_TRUCK_POOL_CAP";
                                tooltip = "$STR_ALIVE_ML_TRUCK_POOL_CAP_COMMENT";
                                defaultValue = """0""";
                                typeName = "NUMBER";
                        };
                        class truckPoolMaxWait : Edit
                        {
                                property = "ALiVE_mil_logistics_truckPoolMaxWait";
                                displayName = "$STR_ALIVE_ML_TRUCK_POOL_MAX_WAIT";
                                tooltip = "$STR_ALIVE_ML_TRUCK_POOL_MAX_WAIT_COMMENT";
                                defaultValue = """600""";
                                typeName = "NUMBER";
                        };
                        // ---- Custom Static Data ---------------------------------------------
                        class HDR_CUSTOM : ALiVE_ModuleSubTitle { property = "ALiVE_mil_logistics_HDR_CUSTOM"; displayName = "$STR_ALIVE_HDR_CUSTOM_TRANSPORT_CLASSES"; };
                        class customStaticDataMode : Combo
                        {
                                property = "ALiVE_mil_logistics_customStaticDataMode";
                                displayName = "$STR_ALIVE_ML_CUSTOM_MODE";
                                tooltip = "$STR_ALIVE_ML_CUSTOM_MODE_COMMENT";
                                defaultValue = """REPLACE""";
                                class Values
                                {
                                    class Replace { name = "$STR_ALIVE_OPT_REPLACE"; value = "REPLACE"; default = 1; };
                                    class Append  { name = "$STR_ALIVE_OPT_APPEND";  value = "APPEND";  };
                                };
                        };
                        class customLandTransport
                        {
                                property     = "ALiVE_mil_logistics_customLandTransport";
                                displayName  = "$STR_ALIVE_ML_CUSTOM_LAND_TRANSPORT";
                                tooltip      = "$STR_ALIVE_ML_CUSTOM_LAND_TRANSPORT_COMMENT";
                                control      = "ALiVE_FactionStaticDataChoice_LandTransport";
                                typeName     = "STRING";
                                expression   = "_this setVariable ['customLandTransport', _value];";
                                defaultValue = """""";
                        };
                        class customAirTransport
                        {
                                property     = "ALiVE_mil_logistics_customAirTransport";
                                displayName  = "$STR_ALIVE_ML_CUSTOM_AIR_TRANSPORT";
                                tooltip      = "$STR_ALIVE_ML_CUSTOM_AIR_TRANSPORT_COMMENT";
                                control      = "ALiVE_FactionStaticDataChoice_AirTransport";
                                typeName     = "STRING";
                                expression   = "_this setVariable ['customAirTransport', _value];";
                                defaultValue = """""";
                        };
                        class customContainers
                        {
                                property     = "ALiVE_mil_logistics_customContainers";
                                displayName  = "$STR_ALIVE_ML_CUSTOM_CONTAINERS";
                                tooltip      = "$STR_ALIVE_ML_CUSTOM_CONTAINERS_COMMENT";
                                control      = "ALiVE_FactionStaticDataChoice_Containers";
                                typeName     = "STRING";
                                expression   = "_this setVariable ['customContainers', _value];";
                                defaultValue = """""";
                        };
                        // ---- Starting Force Strength ----------------------------------------
                        class HDR_STRENGTH : ALiVE_ModuleSubTitle { property = "ALiVE_mil_logistics_HDR_STRENGTH"; displayName = "$STR_ALIVE_HDR_STARTING_FORCE_STRENGTH"; };
                        class startForceStrengthInc : Combo
                        {
                                property = "ALiVE_mil_logistics_startForceStrengthInc";
                                displayName = "$STR_ALIVE_ML_START_FORCE_STRENGTH_INC";
                                tooltip = "$STR_ALIVE_ML_START_FORCE_STRENGTH_INC_COMMENT";
                                defaultValue = """false""";
                                class Values
                                {
                                    class No { name = "$STR_ALIVE_OPT_NO"; value = false; default = 1; };
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; };
                                };
                        };
                        class startForceStrengthIncFactor : Edit { property = "ALiVE_mil_logistics_startForceStrengthIncFactor"; displayName = "$STR_ALIVE_ML_START_FORCE_STRENGTH_INC_FACTOR"; tooltip = "$STR_ALIVE_ML_START_FORCE_STRENGTH_INC_FACTOR_COMMENT"; defaultValue = """1"""; };
                        class startForceStrengthDec : Combo
                        {
                                property = "ALiVE_mil_logistics_startForceStrengthDec";
                                displayName = "$STR_ALIVE_ML_START_FORCE_STRENGTH_DEC";
                                tooltip = "$STR_ALIVE_ML_START_FORCE_STRENGTH_DEC_COMMENT";
                                defaultValue = """false""";
                                class Values
                                {
                                    class No { name = "$STR_ALIVE_OPT_NO"; value = false; default = 1; };
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; };
                                };
                        };
                        class startForceStrengthDecFactor : Edit { property = "ALiVE_mil_logistics_startForceStrengthDecFactor"; displayName = "$STR_ALIVE_ML_START_FORCE_STRENGTH_DEC_FACTOR"; tooltip = "$STR_ALIVE_ML_START_FORCE_STRENGTH_DEC_FACTOR_COMMENT"; defaultValue = """1"""; };
                        // ---- Force Pool Income ----------------------------------------------
                        class forcePoolIncome : Edit { property = "ALiVE_mil_logistics_forcePoolIncome"; displayName = "$STR_ALIVE_ML_FORCE_POOL_INCOME"; tooltip = "$STR_ALIVE_ML_FORCE_POOL_INCOME_COMMENT"; defaultValue = """0"""; };
                        class forcePoolIncomeInterval : Combo
                        {
                                property = "ALiVE_mil_logistics_forcePoolIncomeInterval";
                                displayName = "$STR_ALIVE_ML_FORCE_POOL_INCOME_INTERVAL";
                                tooltip = "$STR_ALIVE_ML_FORCE_POOL_INCOME_INTERVAL_COMMENT";
                                defaultValue = """15""";
                                class Values
                                {
                                    class M5 { name = "5"; value = "5"; };
                                    class M10 { name = "10"; value = "10"; };
                                    class M15 { name = "15"; value = "15"; default = 1; };
                                    class M30 { name = "30"; value = "30"; };
                                    class M60 { name = "60"; value = "60"; };
                                };
                        };
                        class forcePoolIncomeObjectives : Combo
                        {
                                property = "ALiVE_mil_logistics_forcePoolIncomeObjectives";
                                displayName = "$STR_ALIVE_ML_FORCE_POOL_INCOME_OBJECTIVES";
                                tooltip = "$STR_ALIVE_ML_FORCE_POOL_INCOME_OBJECTIVES_COMMENT";
                                defaultValue = """ALL""";
                                class Values
                                {
                                    class All { name = "$STR_ALIVE_ML_FORCE_POOL_INCOME_OBJECTIVES_ALL"; value = "ALL"; default = 1; };
                                    class Mil { name = "$STR_ALIVE_ML_FORCE_POOL_INCOME_OBJECTIVES_MIL"; value = "MIL"; };
                                    class MilCus { name = "$STR_ALIVE_ML_FORCE_POOL_INCOME_OBJECTIVES_MILCUS"; value = "MILCUS"; };
                                };
                        };
                        class forcePoolIncomeCap : Edit { property = "ALiVE_mil_logistics_forcePoolIncomeCap"; displayName = "$STR_ALIVE_ML_FORCE_POOL_INCOME_CAP"; tooltip = "$STR_ALIVE_ML_FORCE_POOL_INCOME_CAP_COMMENT"; defaultValue = """0"""; };
                        // ---- On Spawn Hook (#1083) --------------------------------------------
                        class HDR_HOOK : ALiVE_ModuleSubTitle { property = "ALiVE_mil_logistics_HDR_HOOK"; displayName = "$STR_ALIVE_HDR_ON_SPAWN_HOOK"; };
                        class onEachSpawn : ALiVE_EditMultilineSQF
                        {
                                property = "ALiVE_mil_logistics_onEachSpawn";
                                displayName = "$STR_ALIVE_ML_ON_EACH_SPAWN";
                                tooltip = "$STR_ALIVE_ML_ON_EACH_SPAWN_COMMENT";
                                defaultValue = """""";
                        };
                        class onEachSpawnOnce : Combo
                        {
                                property = "ALiVE_mil_logistics_onEachSpawnOnce";
                                displayName = "$STR_ALIVE_ML_ON_EACH_SPAWN_ONCE";
                                tooltip = "$STR_ALIVE_ML_ON_EACH_SPAWN_ONCE_COMMENT";
                                defaultValue = """true""";
                                class Values
                                {
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; default = 1; };
                                    class No { name = "$STR_ALIVE_OPT_NO"; value = false; };
                                };
                        };
                        class ModuleDescription : ModuleDescription {};
                };
                class ModuleDescription
                {
                    description[] = {"$STR_ALIVE_ML_COMMENT","","$STR_ALIVE_ML_USAGE"};
                    sync[] = {"ALiVE_mil_OPCOM"};
                    class ALiVE_mil_OPCOM
                    {
                        description[] = {"$STR_ALIVE_OPCOM_COMMENT","","$STR_ALIVE_OPCOM_USAGE"};
                        position = 0; direction = 0; optional = 1; duplicate = 1;
                    };
                };
        };
        class NATO_Box_Base;
        class IND_Box_Base;
        class EAST_Box_Base;
        class Box_IND_AmmoVeh_F : IND_Box_Base { class Eventhandlers; };
        class Box_NATO_AmmoVeh_F : NATO_Box_Base { class Eventhandlers; };
        class Box_East_AmmoVeh_F : EAST_Box_Base { class Eventhandlers; };
        class ALIVE_O_supplyCrate_F : Box_East_AmmoVeh_F
        {
            transportSoldier = 3; scope = 1; mass = 650;
            class EventHandlers : Eventhandlers { class ADDON { init = "(_this select 0) setMass 650"; }; };
        };
        class ALIVE_I_supplyCrate_F : Box_IND_AmmoVeh_F
        {
            transportSoldier = 3; scope = 1; mass = 650;
            class EventHandlers : Eventhandlers { class ADDON { init = "(_this select 0) setMass 650"; }; };
        };
        class ALIVE_B_supplyCrate_F : Box_NATO_AmmoVeh_F
        {
            transportSoldier = 3; scope = 1; mass = 650;
            class EventHandlers : Eventhandlers { class ADDON { init = "(_this select 0) setMass 650"; }; };
        };
};
