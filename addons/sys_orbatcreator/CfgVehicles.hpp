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
        class ADDON : ModuleAliveBase {
                scope = 2;
                displayName = "$STR_ALIVE_ORBATCREATOR";
                function = "ALiVE_fnc_orbatCreatorInit";
                functionPriority = 1;
                isGlobal = 2;
                icon = "x\alive\addons\sys_orbatcreator\icon_sys_orbatcreator.paa";
                picture = "x\alive\addons\sys_orbatcreator\icon_sys_orbatcreator.paa";
                author = MODULE_AUTHOR;
                class Attributes : AttributesBase
                {
                    // Hidden: nothing reads Enable Debug, and the ORBAT Creator has no debug output
                    // for it to switch on. Kept, not removed, so a mission's saved value still loads.
                    class debug { property = "ALiVE_sys_orbatcreator_debug"; control = "ALiVE_HiddenAttribute"; defaultValue = """false"""; expression = "_this setVariable ['debug', _value, true];"; typeName = "STRING"; displayName = ""; };
                    class HDR_GENERAL : ALiVE_ModuleSubTitle { property = "ALiVE_sys_orbatcreator_HDR_GENERAL"; displayName = "$STR_ALIVE_HDR_GENERAL"; };
                    class background : Combo
                    {
                            property = "ALiVE_sys_orbatcreator_background";
                            displayName = "$STR_ALIVE_ORBATCREATOR_BACKGROUND";
                            tooltip = "$STR_ALIVE_ORBATCREATOR_BACKGROUND_COMMENT";
                            defaultValue = """true""";
                            class Values
                            {
                                class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; default = 1; };
                                class No { name = "$STR_ALIVE_OPT_NO"; value = false; };
                            };
                    };
                    class prefix : Edit
                    {
                            property = "ALiVE_sys_orbatcreator_prefix";
                            displayName = "$STR_ALIVE_ORBATCREATOR_PREFIX";
                            tooltip = "$STR_ALIVE_ORBATCREATOR_PREFIX_COMMENT";
                            defaultValue = """""";
                    };
                    class copyParent : Combo
                    {
                            property = "ALiVE_sys_orbatcreator_copyParent";
                            displayName = "$STR_ALIVE_ORBATCREATOR_COPY";
                            tooltip = "$STR_ALIVE_ORBATCREATOR_COPY_COMMENT";
                            defaultValue = """false""";
                            class Values
                            {
                                class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; };
                                class No { name = "$STR_ALIVE_OPT_NO"; value = false; default = 1; };
                            };
                    };
                    class disableRandomization : Combo
                    {
                            property = "ALiVE_sys_orbatcreator_disableRandomization";
                            displayName = "$STR_ALIVE_ORBATCREATOR_DISABLE_RANDOMIZATION";
                            tooltip = "$STR_ALIVE_ORBATCREATOR_DISABLE_RANDOMIZATION_COMMENT";
                            defaultValue = """true""";
                            class Values
                            {
                                class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; default = 1; };
                                class No { name = "$STR_ALIVE_OPT_NO"; value = false; };
                            };
                    };
                    class arsenalType
                    {
                            property = "ALiVE_sys_orbatcreator_arsenalType";
                            displayName = "$STR_ALIVE_ORBATCREATOR_ARSENAL_TYPE";
                            tooltip = "$STR_ALIVE_ORBATCREATOR_ARSENAL_TYPE_COMMENT";
                            control = "ALiVE_ArsenalType";
                            typeName = "STRING";
                            defaultValue = """BIS""";
                            expression = "_this setVariable ['arsenalType',_value,true];";
                            class Values
                            {
                                class BIS { name = "$STR_ALIVE_ORBATCREATOR_ARSENAL_TYPE_BIS"; value = "BIS"; default = 1; };
                                class ACE { name = "$STR_ALIVE_ORBATCREATOR_ARSENAL_TYPE_ACE"; value = "ACE"; };
                            };
                    };
                    // Which editor the module opens. "auto" follows FS_DEFAULT_EDITOR (fs_defines.hpp),
                    // read by ALiVE_fnc_fsEditorChoice, so missions saved before this existed follow it too.
                    class studio : Combo
                    {
                            property = "ALiVE_sys_orbatcreator_studio";
                            displayName = "$STR_ALIVE_FS_MODULE_STUDIO";
                            tooltip = "$STR_ALIVE_FS_MODULE_STUDIO_COMMENT";
                            typeName = "STRING";
                            defaultValue = """auto""";
                            class Values
                            {
                                class auto { name = "$STR_ALIVE_FS_MODULE_AUTO"; value = "auto"; default = 1; };
                                class studio { name = "$STR_ALIVE_FS_NAME"; value = "studio"; };
                                class classic { name = "$STR_ALIVE_FS_MODULE_CLASSIC"; value = "classic"; };
                            };
                    };
                    class ModuleDescription : ModuleDescription {};
                };
        };
};
