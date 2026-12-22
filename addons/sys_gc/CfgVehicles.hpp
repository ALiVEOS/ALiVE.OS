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
                scope = 1;
                displayName = "$STR_ALIVE_GC";
                function = "ALIVE_fnc_emptyInit";
                author = MODULE_AUTHOR;
                functionPriority = 46;
                isGlobal = 2;
                icon = "x\alive\addons\sys_GC\icon_sys_GC.paa";
                picture = "x\alive\addons\sys_GC\icon_sys_GC.paa";
                class Attributes : AttributesBase
                {
                        class HDR_GENERAL : ALiVE_ModuleSubTitle { property = "ALiVE_sys_gc_HDR_GENERAL"; displayName = "$STR_ALIVE_HDR_GENERAL"; };
                        class debug : Combo
                        {
                                property = "ALiVE_sys_gc_debug";
                                displayName = "$STR_ALIVE_GC_DEBUG";
                                tooltip = "$STR_ALIVE_GC_DEBUG_COMMENT";
                                defaultValue = """false""";
                                class Values
                                {
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; };
                                    class No { name = "$STR_ALIVE_OPT_NO"; value = false; default = 1; };
                                };
                        };
                        class ALiVE_GC_INTERVAL : Edit { property = "ALiVE_sys_gc_ALiVE_GC_INTERVAL"; displayName = "$STR_ALIVE_GC_INTERVAL"; tooltip = "$STR_ALIVE_GC_INTERVAL_COMMENT"; defaultValue = """300"""; };
                        class ALiVE_GC_THRESHHOLD : Edit { property = "ALiVE_sys_gc_ALiVE_GC_THRESHHOLD"; displayName = "$STR_ALIVE_GC_THRESHHOLD"; tooltip = "$STR_ALIVE_GC_THRESHHOLD_COMMENT"; defaultValue = """100"""; ALiVE_showWhen[] = {{"ALiVE_GC_INTERVAL", ">", 0.99}}; };
                        class ALiVE_GC_INDIVIDUALTYPES : Edit { property = "ALiVE_sys_gc_ALiVE_GC_INDIVIDUALTYPES"; displayName = "$STR_ALIVE_GC_INDIVIDUALTYPES"; tooltip = "$STR_ALIVE_GC_INDIVIDUALTYPES_COMMENT"; defaultValue = """"""; ALiVE_showWhen[] = {{"ALiVE_GC_INTERVAL", ">", 0.99}}; };
                        class ALiVE_GC_EJECTION : Combo
                        {
                                property = "ALiVE_sys_gc_ALiVE_GC_EJECTION";
                                displayName = "$STR_ALIVE_GC_EJECTION";
                                tooltip = "$STR_ALIVE_GC_EJECTION_COMMENT";
                                defaultValue = """true""";
                                class Values
                                {
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; default = 1; };
                                    class No { name = "$STR_ALIVE_OPT_NO"; value = "false"; };
                                };
                                ALiVE_showWhen[] = {{"ALiVE_GC_INTERVAL", ">", 0.99}};
                        };
                        class HDR_ABANDONED : ALiVE_ModuleSubTitle { property = "ALiVE_sys_gc_HDR_ABANDONED"; displayName = "$STR_ALIVE_HDR_ABANDONED_VEHICLES"; };
                        class ALiVE_GC_ABANDONED : Combo
                        {
                                property = "ALiVE_sys_gc_ALiVE_GC_ABANDONED";
                                displayName = "$STR_ALIVE_GC_ABANDONED";
                                tooltip = "$STR_ALIVE_GC_ABANDONED_COMMENT";
                                defaultValue = """off""";
                                class Values
                                {
                                    class Off { name = "$STR_ALIVE_GC_ABANDONED_OFF"; value = "off"; default = 1; };
                                    class Remove { name = "$STR_ALIVE_GC_ABANDONED_REMOVE"; value = "remove"; };
                                    class Wreck { name = "$STR_ALIVE_GC_ABANDONED_WRECK"; value = "wreck"; };
                                };
                        };
                        class ALiVE_GC_ABANDONED_DELAY : Edit { property = "ALiVE_sys_gc_ALiVE_GC_ABANDONED_DELAY"; displayName = "$STR_ALIVE_GC_ABANDONED_DELAY"; tooltip = "$STR_ALIVE_GC_ABANDONED_DELAY_COMMENT"; defaultValue = """15"""; };
                        class ALiVE_GC_ABANDONED_DISTANCE : Edit { property = "ALiVE_sys_gc_ALiVE_GC_ABANDONED_DISTANCE"; displayName = "$STR_ALIVE_GC_ABANDONED_DISTANCE"; tooltip = "$STR_ALIVE_GC_ABANDONED_DISTANCE_COMMENT"; defaultValue = """1000"""; };
                        class ModuleDescription : ModuleDescription {};
                };
        };
};
