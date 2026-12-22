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
                displayName = "$STR_ALIVE_DATA";
                function = "ALIVE_fnc_dataInit";
                functionPriority = 30;
                isGlobal = 2;
                icon = "x\alive\addons\sys_data\icon_sys_data.paa";
                picture = "x\alive\addons\sys_data\icon_sys_data.paa";
                author = MODULE_AUTHOR;
                class ModuleDescription
                {
                        description = "$STR_ALIVE_WIN_SAVES_MISSION_DATA_LOCALLY_OR_TO_AN_EXTERNAL";
                };
                class Attributes : AttributesBase
                {
                        class HDR_GENERAL : ALiVE_ModuleSubTitle { property = "ALiVE_sys_data_HDR_GENERAL"; displayName = "$STR_ALIVE_HDR_GENERAL"; };
                        class debug : Combo { property = "ALiVE_sys_data_debug"; displayName = "$STR_ALIVE_data_DEBUG"; tooltip = "$STR_ALIVE_data_DEBUG_COMMENT"; defaultValue = """false"""; class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=true;}; class No{name="$STR_ALIVE_OPT_NO";value=false;default=1;}; }; };
                        class source : Combo
                        {
                                property = "ALiVE_sys_data_source";
                                displayName = "$STR_ALIVE_data_SOURCE";
                                tooltip = "$STR_ALIVE_data_SOURCE_COMMENT";
                                defaultValue = """pns""";
                                class Values
                                {
                                    class pns { name = "$STR_ALIVE_OPT_LOCAL"; value = "pns"; default = 1; };
                                };
                        };
                        class HDR_SAVING : ALiVE_ModuleSubTitle { property = "ALiVE_sys_data_HDR_SAVING"; displayName = "$STR_ALIVE_HDR_SAVING"; };
                        class saveDateTime : Combo { property = "ALiVE_sys_data_saveDateTime"; displayName = "$STR_ALIVE_data_SAVEDATETIME"; tooltip = "$STR_ALIVE_data_SAVEDATETIME_COMMENT"; defaultValue = """false"""; class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=true;}; class No{name="$STR_ALIVE_OPT_NO";value=false;default=1;}; }; };
                        class saveCompositions : Combo { property = "ALiVE_sys_data_saveCompositions"; displayName = "$STR_ALIVE_data_SAVECOMPOSITIONS"; tooltip = "$STR_ALIVE_data_SAVECOMPOSITIONS_COMMENT"; defaultValue = """true"""; class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=true;default=1;}; class No{name="$STR_ALIVE_OPT_NO";value=false;}; }; };
                        class autoSaveInterval : Edit
                        {
                                property = "ALiVE_sys_data_autoSaveInterval";
                                displayName = "$STR_ALIVE_data_AUTOSAVEINTERVAL";
                                tooltip = "$STR_ALIVE_data_AUTOSAVEINTERVAL_COMMENT";
                                defaultValue = """0""";
                                typeName = "NUMBER";
                                ALiVE_showWhen[] = {{"source", "is", "pns"}};
                        };
                        class HDR_FEEDS : ALiVE_ModuleSubTitle { property = "ALiVE_sys_data_HDR_FEEDS"; displayName = "$STR_ALIVE_HDR_KILL_FEED_AND_STATISTICS"; };
                        class killFeed : Combo
                        {
                                property = "ALiVE_sys_data_killFeed";
                                displayName = "$STR_ALIVE_data_killFeed";
                                tooltip = "$STR_ALIVE_data_killFeed_COMMENT";
                                defaultValue = """None""";
                                class Values
                                {
                                    class Group { name = "$STR_ALIVE_OPT_GROUP"; value = "group"; };
                                    class Yes { name = "$STR_ALIVE_OPT_SIDE"; value = "side"; };
                                    class None { name = "$STR_ALIVE_OPT_NONE"; value = "None"; default = 1; };
                                };
                        };
                        class disableStats : Combo { property = "ALiVE_sys_data_disableStats"; displayName = "$STR_ALIVE_data_disableStats"; tooltip = "$STR_ALIVE_data_disableStats_COMMENT"; defaultValue = """false"""; class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=true;}; class No{name="$STR_ALIVE_OPT_NO";value=false;default=1;}; }; };
                        class disableAAR : Combo { property = "ALiVE_sys_data_disableAAR"; displayName = "$STR_ALIVE_data_disableAAR"; tooltip = "$STR_ALIVE_data_disableAAR_COMMENT"; defaultValue = """false"""; class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=true;}; class No{name="$STR_ALIVE_OPT_NO";value=false;default=1;}; }; };
                        class HDR_PERF : ALiVE_ModuleSubTitle { property = "ALiVE_sys_data_HDR_PERF"; displayName = "$STR_ALIVE_HDR_PERFORMANCE_MONITORING"; };
                        class disablePerf : Combo { property = "ALiVE_sys_data_disablePerf"; displayName = "$STR_ALIVE_data_disablePerf"; tooltip = "$STR_ALIVE_data_disablePerf_COMMENT"; defaultValue = """false"""; class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=true;}; class No{name="$STR_ALIVE_OPT_NO";value=false;default=1;}; }; };
                        class disablePerfMon : Combo { property = "ALiVE_sys_data_disablePerfMon"; displayName = "$STR_ALIVE_data_disablePerfMon"; tooltip = "$STR_ALIVE_data_disablePerfMon_COMMENT"; defaultValue = """true"""; class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=true;default=1;}; class No{name="$STR_ALIVE_OPT_NO";value=false;}; }; };
                        class customPerfMonCode : Edit
                        {
                                property = "ALiVE_sys_data_customPerfMonCode";
                                displayName = "$STR_ALIVE_data_customPerfMonCode";
                                tooltip = "$STR_ALIVE_data_customPerfMonCode_COMMENT";
                                defaultValue = """[['entities',150],['vehicles',300],['agents',450],['allDead',600],['objects',750],['triggers',900],['activeScripts',1050]]""";
                                ALiVE_showWhen[] = {{"disablePerf", "is", "false"}};
                        };
                        class HDR_ACCESS : ALiVE_ModuleSubTitle { property = "ALiVE_sys_data_HDR_ACCESS"; displayName = "$STR_ALIVE_HDR_ACCESS"; };
                        class saveAllowlist : Edit
                        {
                                property = "ALiVE_sys_data_saveAllowlist";
                                displayName = "$STR_ALIVE_data_saveAllowlist";
                                tooltip = "$STR_ALIVE_data_saveAllowlist_COMMENT";
                                defaultValue = """""";
                        };
                        class ModuleDescription : ModuleDescription {};
                };
        };
};
