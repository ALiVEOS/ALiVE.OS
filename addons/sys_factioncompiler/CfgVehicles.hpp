class CfgVehicles {
    class Logic;
    class Module_F : Logic {
        class AttributesBase {
            class Edit;
            class Combo;
            class ModuleDescription;
        };
    };
    class ModuleAliveBase : Module_F {
        class AttributesBase : AttributesBase {
            class ALiVE_ModuleSubTitle;
        };
        class ModuleDescription;
    };

    class ALiVE_sys_factioncompiler : ModuleAliveBase {
        scope = 2;
        displayName = "$STR_ALIVE_FACTIONCOMPILER";
        function = "ALiVE_fnc_factionCompilerInit";
        author = MODULE_AUTHOR;
        functionPriority = 1;
        isGlobal = 1;
        icon = "x\alive\addons\sys_factioncompiler\icon_sys_factioncompiler.paa";
        picture = "x\alive\addons\sys_factioncompiler\icon_sys_factioncompiler.paa";
        class Attributes : AttributesBase {
            class HDR_GENERAL : ALiVE_ModuleSubTitle { property = "ALiVE_sys_factioncompiler_HDR_GENERAL"; displayName = "$STR_ALIVE_HDR_GENERAL"; };
            class debug : Combo {
                property = "ALiVE_sys_factioncompiler_debug";
                displayName = "$STR_ALIVE_NAME_DEBUG";
                tooltip = "$STR_ALIVE_TIP_ENABLE_DEBUG_OUTPUT_FOR_COMPILER_PROCESSING";
                defaultValue = """false""";
                class Values {
                    class Yes {name = "$STR_ALIVE_OPT_YES"; value = true;};
                    class No {name = "$STR_ALIVE_OPT_NO"; value = false; default = 1;};
                };
            };
            class factionId : Edit {
                property = "ALiVE_sys_factioncompiler_factionId";
                displayName = "$STR_ALIVE_NAME_FACTION_ID";
                tooltip = "$STR_ALIVE_TIP_INTERNAL_FACTION_ID_USED_BY_SYNCED_PLACEMENT";
                defaultValue = """ALIVE_CUSTOM_FACTION""";
            };
            class displayName : Edit {
                property = "ALiVE_sys_factioncompiler_displayName";
                displayName = "$STR_ALIVE_NAME_DISPLAY_NAME";
                tooltip = "$STR_ALIVE_TIP_HUMAN_READABLE_NAME_STORED_WITH_THE_COMPILED";
                defaultValue = """Custom Faction""";
            };
            class proxyFaction {
                property = "ALiVE_sys_factioncompiler_proxyFaction";
                displayName = "$STR_ALIVE_NAME_PROXY_FACTION";
                tooltip = "$STR_ALIVE_TIP_NEW_FACTION_MODE_ONLY_AN_EXISTING_CONFIG_FAC";
                control = "ALiVE_FactionChoice_Military";
                typeName = "STRING";
                // Internal setVariable key is "faction" so the shared
                // save / load handlers in addons/main (which hardcode
                // "faction" in their broadcast write + default read
                // path) persist the value end-to-end. Per-attribute
                // attributeLoad overrides on this `class X { control
                // = "Y"; }` shape are not honoured by Eden, so we
                // align the variable name with the handlers' default
                // instead. Init code reads getVariable ["faction"].
                expression = "_this setVariable ['faction', _value];";
                defaultValue = """OPF_F""";
                ALiVE_showWhen[] = {{"overrideMode", "is", "NewFaction"}};
            };
            class deleteTemplates : Combo {
                property = "ALiVE_sys_factioncompiler_deleteTemplates";
                displayName = "$STR_ALIVE_NAME_DELETE_TEMPLATES";
                tooltip = "$STR_ALIVE_TIP_DELETE_SYNCED_TEMPLATE_GROUPS_AFTER_THEY_ARE";
                defaultValue = """true""";
                class Values {
                    class Yes {name = "$STR_ALIVE_OPT_YES"; value = true; default = 1;};
                    class No {name = "$STR_ALIVE_OPT_NO"; value = false;};
                };
            };
            class overrideMode : Combo {
                property = "ALiVE_sys_factioncompiler_overrideMode";
                displayName = "$STR_ALIVE_NAME_FACTION_OVERRIDE_MODE";
                tooltip = "$STR_ALIVE_TIP_HOW_THE_COMPILED_GROUPS_INTEGRATE_WITH_THE_F";
                defaultValue = """NewFaction""";
                class Values {
                    class NewFaction {name = "$STR_ALIVE_OPT_NEW_FACTION"; value = "NewFaction"; default = 1;};
                    class OverrideCategories {name = "$STR_ALIVE_OPT_OVERRIDE_CATEGORIES"; value = "OverrideCategories";};
                };
            };
            class unitGear : Combo {
                property = "ALiVE_sys_factioncompiler_unitGear";
                displayName = "$STR_ALIVE_NAME_SPAWNED_UNITS_GEAR";
                tooltip = "$STR_ALIVE_TIP_SOME_MODS_DRESS_THEIR_SOLDIERS_AT_RANDOM_AS";
                defaultValue = """Auto""";
                class Values {
                    class Auto {name = "$STR_ALIVE_OPT_OWN_RANDOM_CLOTHES"; value = "Auto"; default = 1;};
                    class Template {name = "$STR_ALIVE_OPT_TEMPLATE_S_GEAR"; value = "Template";};
                };
            };
            class ModuleDescription : ModuleDescription {};
        };
        class ModuleDescription : ModuleDescription {
            description[] = {
                "Compile synced Eden template groups into a mission-local ALiVE faction.",
                "",
                "Sync one or more category helper modules to this compiler, then sync one unit, or a vehicle with its crew in it, from each template group to a category helper. Sync placement modules to this compiler to use the compiled faction at runtime."
            };
            sync[] = {
                "ALiVE_sys_factioncompiler_category",
                "ALiVE_mil_placement",
                "ALiVE_mil_placement_custom",
                "ALiVE_mil_placement_garrison",
                "ALiVE_civ_placement",
                "ALiVE_civ_placement_custom",
                "ALiVE_mil_ato"
            };
            class ALiVE_sys_factioncompiler_category {
                description[] = {"Group category helper module."};
                position = 0;
                direction = 0;
                optional = 1;
                duplicate = 1;
            };
            class ALiVE_mil_placement {
                description[] = {"Military Placement module."};
                position = 0;
                direction = 0;
                optional = 1;
                duplicate = 1;
            };
            class ALiVE_mil_placement_custom {
                description[] = {"Custom Military Placement module."};
                position = 0;
                direction = 0;
                optional = 1;
                duplicate = 1;
            };
            class ALiVE_mil_placement_garrison {
                description[] = {"Garrison-Objective Military Placement module."};
                position = 0;
                direction = 0;
                optional = 1;
                duplicate = 1;
            };
            class ALiVE_civ_placement {
                description[] = {"Military Placement at Civilian Objectives module."};
                position = 0;
                direction = 0;
                optional = 1;
                duplicate = 1;
            };
            class ALiVE_civ_placement_custom {
                description[] = {"Custom Military Placement at Civilian Objectives module."};
                position = 0;
                direction = 0;
                optional = 1;
                duplicate = 1;
            };
            class ALiVE_mil_ato {
                description[] = {"Air Tasking Order module."};
                position = 0;
                direction = 0;
                optional = 1;
                duplicate = 1;
            };
        };
    };

    class ALiVE_sys_factioncompiler_category : ModuleAliveBase {
        scope = 2;
        displayName = "$STR_ALIVE_FACTIONCOMPILER_CATEGORY";
        author = MODULE_AUTHOR;
        functionPriority = 2;
        isGlobal = 0;
        icon = "x\alive\addons\sys_factioncompiler\icon_sys_factioncompiler_category.paa";
        picture = "x\alive\addons\sys_factioncompiler\icon_sys_factioncompiler_category.paa";
        class Attributes : AttributesBase {
            class HDR_GENERAL : ALiVE_ModuleSubTitle { property = "ALiVE_sys_factioncompiler_category_HDR_GENERAL"; displayName = "$STR_ALIVE_HDR_GENERAL"; };
            class category : Combo {
                property = "ALiVE_sys_factioncompiler_category_category";
                displayName = "$STR_ALIVE_NAME_CATEGORY";
                tooltip = "$STR_ALIVE_TIP_ALIVE_GROUP_CATEGORY_ASSIGNED_TO_ALL_TEMPLAT";
                defaultValue = """Infantry""";
                class Values {
                    class Infantry {name = "$STR_ALIVE_OPT_INFANTRY"; value = "Infantry"; default = 1;};
                    class SpecOps {name = "$STR_ALIVE_OPT_SPEC_OPS"; value = "SpecOps";};
                    class Motorized {name = "$STR_ALIVE_OPT_MOTORIZED"; value = "Motorized";};
                    class MotorizedMTP {name = "$STR_ALIVE_OPT_MOTORIZED_MTP"; value = "Motorized_MTP";};
                    class Mechanized {name = "$STR_ALIVE_OPT_MECHANIZED"; value = "Mechanized";};
                    class MechanizedMTP {name = "$STR_ALIVE_OPT_MECHANIZED_MTP"; value = "Mechanized_MTP";};
                    class Armored {name = "$STR_ALIVE_OPT_ARMORED"; value = "Armored";};
                    class Air {name = "$STR_ALIVE_OPT_AIR"; value = "Air";};
                    class Naval {name = "$STR_ALIVE_OPT_NAVAL"; value = "Naval";};
                    class Support {name = "$STR_ALIVE_OPT_SUPPORT"; value = "Support";};
                    class Artillery {name = "$STR_ALIVE_OPT_ARTILLERY"; value = "Artillery";};
                };
            };
            class ModuleDescription : ModuleDescription {};
        };
        class ModuleDescription : ModuleDescription {
            description[] = {
                "Assign synced template groups to an ALiVE force category.",
                "",
                "Sync this module to a compiler module, then sync one unit, or a vehicle with its crew in it, from each template group to this helper."
            };
            sync[] = {"ALiVE_sys_factioncompiler"};
            class ALiVE_sys_factioncompiler {
                description[] = {"Compiler module."};
                position = 0;
                direction = 0;
                optional = 0;
                duplicate = 0;
            };
        };
    };
};

