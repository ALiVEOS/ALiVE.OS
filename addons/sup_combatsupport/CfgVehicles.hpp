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
                displayName = "$STR_ALIVE_COMBATSUPPORT";
                function = "ALIVE_fnc_CombatSupportInit";
                author = MODULE_AUTHOR;
                functionPriority = 160;
                isGlobal = 2;
                icon = "x\alive\addons\sup_combatsupport\icon_sup_combatsupport.paa";
                picture = "x\alive\addons\sup_combatsupport\icon_sup_combatsupport.paa";
                class Attributes : AttributesBase
                {
                        class HDR_GENERAL : ALiVE_ModuleSubTitle { property = "ALiVE_sup_combatsupport_HDR_GENERAL"; displayName = "$STR_ALIVE_HDR_GENERAL"; };
                        class combatsupport_debug : Combo
                        {
                                property = "ALiVE_sup_combatsupport_combatsupport_debug";
                                displayName = "$STR_ALIVE_CS_DEBUG";
                                tooltip = "$STR_ALIVE_CS_DEBUG_COMMENT";
                                expression = "_this setVariable ['combatsupport_debug', _value];";
                                defaultValue = """0""";
                                class Values
                                {
                                    class off { name="$STR_ALIVE_OPT_NO"; value = 0; default = 1; };
                                    class on { name="$STR_ALIVE_OPT_YES"; value = 1; };
                                };
                        };

                        class HDR_ACCESS : ALiVE_ModuleSubTitle { property = "ALiVE_sup_combatsupport_HDR_ACCESS"; displayName = "$STR_ALIVE_HDR_ACCESS"; };
                        class combatsupport_item
                        {
                                property     = "ALiVE_sup_combatsupport_combatsupport_item";
                                displayName  = "$STR_ALIVE_CS_ALLOW";
                                tooltip      = "$STR_ALIVE_CS_ALLOW_COMMENT";
                                control      = "ALiVE_CSAccessItemsChoice";
                                typeName     = "STRING";
                                expression   = "_this setVariable ['combatsupport_item', _value];";
                                defaultValue = """LaserDesignators""";
                        };
                        class combatsupport_item_custom : Edit
                        {
                                property     = "ALiVE_sup_combatsupport_combatsupport_item_custom";
                                displayName  = "$STR_ALIVE_CS_CUSTOM_ITEMS";
                                tooltip      = "$STR_ALIVE_CS_CUSTOM_ITEMS_COMMENT";
                                typeName     = "STRING";
                                expression   = "_this setVariable ['combatsupport_item_custom', _value];";
                                defaultValue = """""";
                        };
                        class combatsupport_singleoperator : Combo
                        {
                                property = "ALiVE_sup_combatsupport_combatsupport_singleoperator";
                                displayName = "$STR_ALIVE_CS_SINGLEOP";
                                tooltip = "$STR_ALIVE_CS_SINGLEOP_COMMENT";
                                defaultValue = """1""";
                                class Values
                                {
                                    class all { name="$STR_ALIVE_OPT_ALL_PLAYERS"; value = 0; };
                                    class first { name="$STR_ALIVE_OPT_FIRST_PLAYER_ONLY"; value = 1; default = 1; };
                                };
                        };

                        // Who may use it by rank, slot or a condition of the mission's own (Jman 27 Nov 2026, AshTray and A. Ares on Discord).
                        // Read by ALIVE_fnc_playerHasAccessRole; empty or Any keeps everyone in, as before.
                        class access_rank : Combo
                        {
                            property = "ALiVE_sup_combatsupport_access_rank";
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
                            property = "ALiVE_sup_combatsupport_access_slots";
                            displayName = "$STR_ALIVE_ACCESS_SLOTS";
                            tooltip = "$STR_ALIVE_ACCESS_SLOTS_COMMENT";
                            typeName = "STRING";
                            expression = "_this setVariable ['ALiVE_accessSlots', _value];";
                            defaultValue = """""";
                        };
                        class access_condition : Edit
                        {
                            property = "ALiVE_sup_combatsupport_access_condition";
                            displayName = "$STR_ALIVE_ACCESS_COND";
                            tooltip = "$STR_ALIVE_ACCESS_COND_COMMENT";
                            control = "EditCodeMulti3";
                            typeName = "STRING";
                            expression = "_this setVariable ['ALiVE_accessCondition', _value];";
                            defaultValue = """""";
                        };
                        class HDR_RESPAWN : ALiVE_ModuleSubTitle { property = "ALiVE_sup_combatsupport_HDR_RESPAWN"; displayName = "$STR_ALIVE_HDR_ASSET_REPLACEMENT"; };
                        // a typed number of seconds since #1079; the old drop-down's 60/600/1200/1800 load into it as they are
                        class combatsupport_respawn : Edit
                        {
                                property = "ALiVE_sup_combatsupport_combatsupport_respawn";
                                displayName = "$STR_ALIVE_CS_RESPAWN";
                                tooltip = "$STR_ALIVE_CS_RESPAWN_COMMENT";
                                defaultValue = """600""";
                        };
                        class combatsupport_casrespawnlimit : Edit { property = "ALiVE_sup_combatsupport_combatsupport_casrespawnlimit"; displayName = "$STR_ALIVE_CAS_LIMIT"; tooltip = "$STR_ALIVE_CAS_LIMIT_COMMENT"; defaultValue = """3"""; };
                        class combatsupport_transportrespawnlimit : Edit { property = "ALiVE_sup_combatsupport_combatsupport_transportrespawnlimit"; displayName = "$STR_ALIVE_TRANS_LIMIT"; tooltip = "$STR_ALIVE_TRANS_LIMIT_COMMENT"; defaultValue = """3"""; };
                        class combatsupport_groundrespawnlimit : Edit { property = "ALiVE_sup_combatsupport_combatsupport_groundrespawnlimit"; displayName = "$STR_ALIVE_GROUND_LIMIT"; tooltip = "$STR_ALIVE_GROUND_LIMIT_COMMENT"; defaultValue = """3"""; };
                        class combatsupport_artyrespawnlimit : Edit { property = "ALiVE_sup_combatsupport_combatsupport_artyrespawnlimit"; displayName = "$STR_ALIVE_ARTY_LIMIT"; tooltip = "$STR_ALIVE_ARTY_LIMIT_COMMENT"; defaultValue = """3"""; };

                        class HDR_MISC : ALiVE_ModuleSubTitle { property = "ALiVE_sup_combatsupport_HDR_MISC"; displayName = "$STR_ALIVE_HDR_MISC"; };
                        class combatsupport_audio : Combo
                        {
                                property = "ALiVE_sup_combatsupport_combatsupport_audio";
                                displayName = "$STR_ALIVE_CS_AUDIO";
                                tooltip = "$STR_ALIVE_CS_AUDIO_COMMENT";
                                defaultValue = """1""";
                                class Values
                                {
                                    class true { name="$STR_ALIVE_OPT_YES"; value = 1; default = 1; };
                                    class false { name="$STR_ALIVE_OPT_NO"; value = 0; };
                                };
                        };
                        // an order's destination (and a road patrol's two ends) stay on the map while it runs
                        class combatsupport_ordermarkers : Combo
                        {
                                property = "ALiVE_sup_combatsupport_combatsupport_ordermarkers";
                                displayName = "$STR_ALIVE_CS_ORDERMARKERS";
                                tooltip = "$STR_ALIVE_CS_ORDERMARKERS_COMMENT";
                                defaultValue = """1""";
                                class Values
                                {
                                    class true { name="$STR_ALIVE_OPT_YES"; value = 1; default = 1; };
                                    class false { name="$STR_ALIVE_OPT_NO"; value = 0; };
                                };
                        };
                        // Share With Friendly Sides (A. Ares on Discord, 27 Oct): No keeps each side's supports to its own players
                        class combatsupport_sharefriendly : Combo
                        {
                                property = "ALiVE_sup_combatsupport_combatsupport_sharefriendly";
                                displayName = "$STR_ALIVE_CS_SHAREFRIENDLY";
                                tooltip = "$STR_ALIVE_CS_SHAREFRIENDLY_COMMENT";
                                defaultValue = """1""";
                                class Values
                                {
                                    class true { name="$STR_ALIVE_OPT_YES"; value = 1; default = 1; };
                                    class false { name="$STR_ALIVE_OPT_NO"; value = 0; };
                                };
                        };
                        // Ground Transport Avoids Known Enemy (Jman, 4 Nov, from AshTray on Discord): the way is planned round
                        // the places the side's AI Commander has seen the enemy
                        class combatsupport_groundavoid : Combo
                        {
                                property = "ALiVE_sup_combatsupport_combatsupport_groundavoid";
                                displayName = "$STR_ALIVE_CS_GROUNDAVOID";
                                tooltip = "$STR_ALIVE_CS_GROUNDAVOID_COMMENT";
                                defaultValue = """0""";
                                class Values
                                {
                                    class false { name="$STR_ALIVE_OPT_NO"; value = 0; default = 1; };
                                    class true { name="$STR_ALIVE_OPT_YES"; value = 1; };
                                };
                        };
                        // Air Transport Avoids Known Enemy (A. Ares on Discord, 4 Nov): where the Route box on each
                        // helicopter request starts; the ground setting above does the same for ground transport
                        class combatsupport_airavoid : Combo
                        {
                                property = "ALiVE_sup_combatsupport_combatsupport_airavoid";
                                displayName = "$STR_ALIVE_CS_AIRAVOID";
                                tooltip = "$STR_ALIVE_CS_AIRAVOID_COMMENT";
                                defaultValue = """0""";
                                class Values
                                {
                                    class false { name="$STR_ALIVE_OPT_NO"; value = 0; default = 1; };
                                    class true { name="$STR_ALIVE_OPT_YES"; value = 1; };
                                };
                        };
                        // the tablet may call the AI Commander's own batteries (mil_artillery) at a grid
                        class combatsupport_artycommander : Combo
                        {
                                property = "ALiVE_sup_combatsupport_combatsupport_artycommander";
                                displayName = "$STR_ALIVE_CS_ARTYCOMMANDER";
                                tooltip = "$STR_ALIVE_CS_ARTYCOMMANDER_COMMENT";
                                defaultValue = """0""";
                                class Values
                                {
                                    class off { name = "$STR_ALIVE_CS_ARTYCOMMANDER_OFF"; value = 0; default = 1; };
                                    class mortars { name = "$STR_ALIVE_CS_ARTYCOMMANDER_MORTARS"; value = 1; };
                                    class all { name = "$STR_ALIVE_CS_ARTYCOMMANDER_ALL"; value = 2; };
                                };
                        };
                        class ModuleDescription : ModuleDescription {};
                };
                class ModuleDescription
                {
                    description[] = {"$STR_ALIVE_CS_COMMENT","","$STR_ALIVE_CS_USAGE"};
                    sync[] = {"ALiVE_SUP_TRANSPORT","ALiVE_SUP_GROUND","ALiVE_SUP_CAS","ALiVE_SUP_ARTILLERY"};
                    class ALiVE_SUP_TRANSPORT { description[] = {"$STR_ALIVE_TRANSPORT_COMMENT","","$STR_ALIVE_TRANSPORT_USAGE"}; position=1; direction=1; optional=1; duplicate=1; };
                    class ALiVE_SUP_GROUND { description[] = {"$STR_ALIVE_GROUND_COMMENT","","$STR_ALIVE_GROUND_USAGE"}; position=1; direction=1; optional=1; duplicate=1; };
                    class ALiVE_SUP_CAS { description[] = {"$STR_ALIVE_CAS_COMMENT","","$STR_ALIVE_CAS_USAGE"}; position=1; direction=1; optional=1; duplicate=1; };
                    class ALiVE_SUP_ARTILLERY { description[] = {"$STR_ALIVE_ARTILLERY_COMMENT","","$STR_ALIVE_ARTILLERY_USAGE"}; position=1; direction=1; optional=1; duplicate=1; };
                };
        };
};
