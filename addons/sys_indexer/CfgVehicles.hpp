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
                displayName = "$STR_ALIVE_INDEXER";
                function = "ALIVE_fnc_indexerInit";
                functionPriority = 1;
                isGlobal = 1;
                isPersistent = 1;
                icon = "x\alive\addons\sys_indexer\icon_sys_indexer.paa";
                picture = "x\alive\addons\sys_indexer\icon_sys_indexer.paa";
                class Attributes : AttributesBase
                {
                        class HDR_GENERAL : ALiVE_ModuleSubTitle { property = "ALiVE_sys_indexer_HDR_GENERAL"; displayName = "$STR_ALIVE_HDR_GENERAL"; };
                        class customStatic : Combo
                        {
                                property = "ALiVE_sys_indexer_customStatic";
                                displayName = "$STR_ALIVE_INDEXER_STATICDATA";
                                tooltip = "$STR_ALIVE_INDEXER_STATICDATA_COMMENT";
                                // Read with a boolean default, so the stored value has to be a
                                // boolean too. Without this the getter's type guard discards the
                                // choice and substitutes its own default, and No never takes.
                                typeName = "BOOL";
                                defaultValue = "true";
                                class Values
                                {
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = 1; };
                                    class No { name = "$STR_ALIVE_OPT_NO"; value = 0; };
                                };
                        };
                        class knownCategories : Combo
                        {
                                property = "ALiVE_sys_indexer_knownCategories";
                                displayName = "$STR_ALIVE_INDEXER_KNOWNCATEGORIES";
                                tooltip = "$STR_ALIVE_INDEXER_KNOWNCATEGORIES_COMMENT";
                                // Read with a boolean default, as customStatic above.
                                typeName = "BOOL";
                                defaultValue = "true";
                                class Values
                                {
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = 1; };
                                    class No { name = "$STR_ALIVE_OPT_NO"; value = 0; };
                                };
                                ALiVE_showWhen[] = {{"customStatic", "not", {"false", "0"}}};
                        };
                        class mapPath : Edit
                        {
                                property = "ALiVE_sys_indexer_mapPath";
                                displayName = "$STR_ALIVE_INDEXER_MAPPATH";
                                tooltip = "$STR_ALIVE_INDEXER_MAPPATH_COMMENT";
                                defaultValue = """@CustomMap\Addons\custom_map.pbo""";
                        };
                        class customMapBound : Edit
                        {
                                property = "ALiVE_sys_indexer_customMapBound";
                                displayName = "$STR_ALIVE_INDEXER_MAPBOUND";
                                tooltip = "$STR_ALIVE_INDEXER_MAPBOUND_COMMENT";
                                defaultValue = """0""";
                                typeName = "NUMBER";
                        };
                        // the Windows 7 / Windows 10 choice went with the old ALiVEClient extension (9f8d317e): the
                        // terrain is now listed in SQF, so it chose nothing. A mission saved with it keeps loading:
                        // the saved value is still set on the module, and the indexer no longer uses it.
                        class environment : Combo
                        {
                                property = "ALiVE_sys_indexer_environment";
                                displayName = "$STR_ALIVE_INDEXER_ENVIRONMENT";
                                tooltip = "$STR_ALIVE_INDEXER_ENVIRONMENT_COMMENT";
                                // Values match the composition sets shipped with the
                                // composition PBOs (see fnc_getCompositions). Urban is
                                // the base set and what the search falls back to, so it
                                // stays the default.
                                typeName = "STRING";
                                defaultValue = """Urban""";
                                class Values
                                {
                                    class Urban { name = "$STR_ALIVE_OPT_URBAN"; value = "Urban"; };
                                    class Woodland { name = "$STR_ALIVE_OPT_WOODLAND"; value = "Woodland"; };
                                    class Desert { name = "$STR_ALIVE_OPT_DESERT"; value = "Desert"; };
                                    class Jungle { name = "$STR_ALIVE_OPT_JUNGLE"; value = "Jungle"; };
                                    class Pacific { name = "$STR_ALIVE_OPT_PACIFIC"; value = "Pacific"; };
                                    class Bocage { name = "$STR_ALIVE_OPT_BOCAGE"; value = "Bocage"; };
                                };
                        };
                        class ModuleDescription : ModuleDescription {};
                };
        };
};
