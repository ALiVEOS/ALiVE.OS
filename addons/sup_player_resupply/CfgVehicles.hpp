class CfgVehicles {
    class Logic;
    class Module_F : Logic
    {
        class AttributesBase { class Default; class Edit; class Combo; class ModuleDescription; };
    };
    class ModuleAliveBase : Module_F
    {
        class AttributesBase : AttributesBase { class ALiVE_ModuleSubTitle; };
        class ModuleDescription;
    };
        class ADDON : ModuleAliveBase
        {
                scope = 2;
                displayName = "$STR_ALIVE_PR";
                function = "ALIVE_fnc_PRInit";
                author = MODULE_AUTHOR;
                functionPriority = 170;
                isGlobal = 1;
                icon = "x\alive\addons\sup_player_resupply\icon_sup_PR.paa";
                picture = "x\alive\addons\sup_player_resupply\icon_sup_PR.paa";
                class Attributes : AttributesBase
                {
                    // ── GENERAL ──────────────────────────────────────────────
                    class HDR_GENERAL : ALiVE_ModuleSubTitle { property = "ALiVE_sup_player_resupply_HDR_GENERAL"; displayName = "$STR_ALIVE_HDR_GENERAL"; };
                    class pr_debug : Combo
                    {
                            property = "ALiVE_sup_player_resupply_pr_debug";
                            displayName = "$STR_ALIVE_PR_DEBUG";
                            tooltip = "$STR_ALIVE_PR_DEBUG_COMMENT";
                            expression = "_this setVariable ['pr_debug', _value];";
                            defaultValue = """0""";
                            class Values
                            {
                                class off { name="$STR_ALIVE_OPT_NO"; value = 0; default = 1; };
                                class on { name="$STR_ALIVE_OPT_YES"; value = 1; };
                            };
                    };
                    class pr_item
                    {
                            property     = "ALiVE_sup_player_resupply_pr_item";
                            displayName  = "$STR_ALIVE_PR_ALLOW";
                            tooltip      = "$STR_ALIVE_PR_ALLOW_COMMENT";
                            control      = "ALiVE_PRAccessItemsChoice";
                            typeName     = "STRING";
                            expression   = "_this setVariable ['pr_item', _value];";
                            defaultValue = """LaserDesignators""";
                    };
                    class pr_item_custom : Edit
                    {
                            property     = "ALiVE_sup_player_resupply_pr_item_custom";
                            displayName  = "$STR_ALIVE_PR_CUSTOM_ITEMS";
                            tooltip      = "$STR_ALIVE_PR_CUSTOM_ITEMS_COMMENT";
                            typeName     = "STRING";
                            expression   = "_this setVariable ['pr_item_custom', _value];";
                            defaultValue = """""";
                    };
                    // Who may use it by rank, slot or a condition of the mission's own (Jman 27 Nov 2026, AshTray and A. Ares on Discord).
                    // Read by ALIVE_fnc_playerHasAccessRole; empty or Any keeps everyone in, as before.
                    class access_rank : Combo
                    {
                        property = "ALiVE_sup_player_resupply_access_rank";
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
                        property = "ALiVE_sup_player_resupply_access_slots";
                        displayName = "$STR_ALIVE_ACCESS_SLOTS";
                        tooltip = "$STR_ALIVE_ACCESS_SLOTS_COMMENT";
                        typeName = "STRING";
                        expression = "_this setVariable ['ALiVE_accessSlots', _value];";
                        defaultValue = """""";
                    };
                    class access_condition : Edit
                    {
                        property = "ALiVE_sup_player_resupply_access_condition";
                        displayName = "$STR_ALIVE_ACCESS_COND";
                        tooltip = "$STR_ALIVE_ACCESS_COND_COMMENT";
                        control = "EditCodeMulti3";
                        typeName = "STRING";
                        expression = "_this setVariable ['ALiVE_accessCondition', _value];";
                        defaultValue = """""";
                    };
                    class pr_audio : Combo
                    {
                            property = "ALiVE_sup_player_resupply_pr_audio";
                            displayName = "$STR_ALIVE_PR_AUDIO";
                            tooltip = "$STR_ALIVE_PR_AUDIO_COMMENT";
                            defaultValue = """1""";
                            class Values
                            {
                                class true { name="$STR_ALIVE_OPT_YES"; value = 1; default = 1; };
                                class false { name="$STR_ALIVE_OPT_NO"; value = 0; };
                            };
                    };
                    // ── FACTION RESTRICTIONS ──────────────────────────────────
                    class HDR_FACTIONS : ALiVE_ModuleSubTitle { property = "ALiVE_sup_player_resupply_HDR_FACTIONS"; displayName = "$STR_ALIVE_HDR_FACTION_RESTRICTIONS"; };
                    class pr_restrictionType : Combo
                    {
                            property = "ALiVE_sup_player_resupply_pr_restrictionType";
                            displayName = "$STR_ALIVE_PR_RESTRICTION_TYPE";
                            tooltip = "$STR_ALIVE_PR_RESTRICTION_TYPE_COMMENT";
                            defaultValue = """FACTION""";
                            class Values
                            {
                                class Side { name = "$STR_ALIVE_PR_RESTRICTION_TYPE_SIDE"; value = "SIDE"; };
                                class Faction { name = "$STR_ALIVE_PR_RESTRICTION_TYPE_FACTION"; value = "FACTION"; default = 1; };
                            };
                    };
                    class pr_factionWhitelist
                    {
                        property     = "ALiVE_sup_player_resupply_pr_factionWhitelist";
                        displayName  = "$STR_ALIVE_PR_FACTION_WHITELIST";
                        tooltip      = "$STR_ALIVE_PR_FACTION_WHITELIST_COMMENT";
                        // Per-consumer variant of FactionChoiceMulti_Military.
                        // Visible Title "Faction Whitelist:" plus tooltip
                        // $STR_ALIVE_PR_FACTION_WHITELIST_COMMENT set by
                        // the LOAD handler on idc 101.
                        control      = "ALiVE_FactionChoiceMulti_Military_FactionWhitelist";
                        typeName     = "STRING";
                        expression   = "_this setVariable ['pr_factionWhitelist', _value, true];";
                        defaultValue = """[]""";
                    };
                    class pr_factionWhitelistManual : Edit { property = "ALiVE_sup_player_resupply_pr_factionWhitelistManual"; displayName = "$STR_ALIVE_PR_FACTION_WHITELIST_MANUAL"; tooltip = "$STR_ALIVE_PR_FACTION_WHITELIST_MANUAL_COMMENT"; defaultValue = """"""; typeName = "STRING"; };
                    class filterFriendlyFactions : Combo
                    {
                            property = "ALiVE_sup_player_resupply_filterFriendlyFactions";
                            displayName = "$STR_ALIVE_PR_FILTER_FRIENDLY_FACTIONS";
                            tooltip = "$STR_ALIVE_PR_FILTER_FRIENDLY_FACTIONS_COMMENT";
                            defaultValue = """true""";
                            class Values
                            {
                                class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; default = 1; };
                                class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                            };
                            ALiVE_showWhen[] = {{"pr_restrictionType", "is", "SIDE"}};
                    };
                    // ── DELIVERY METHODS ──────────────────────────────────────
                    class HDR_DELIVERY : ALiVE_ModuleSubTitle { property = "ALiVE_sup_player_resupply_HDR_DELIVERY"; displayName = "$STR_ALIVE_HDR_DELIVERY_METHODS"; };
                    class pr_restrictionDeliveryAirDrop : Combo
                    {
                            property = "ALiVE_sup_player_resupply_pr_restrictionDeliveryAirDrop";
                            displayName = "$STR_ALIVE_PR_RESTRICTION_DELIVERY_AIRDROP";
                            tooltip = "$STR_ALIVE_PR_RESTRICTION_DELIVERY_AIRDROP_COMMENT";
                            defaultValue = """true""";
                            class Values
                            {
                                class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; default = 1; };
                                class No { name = "$STR_ALIVE_OPT_NO"; value = false; };
                            };
                    };
                    class pr_restrictionDeliveryInsert : Combo
                    {
                            property = "ALiVE_sup_player_resupply_pr_restrictionDeliveryInsert";
                            displayName = "$STR_ALIVE_PR_RESTRICTION_DELIVERY_INSERT";
                            tooltip = "$STR_ALIVE_PR_RESTRICTION_DELIVERY_INSERT_COMMENT";
                            defaultValue = """true""";
                            class Values
                            {
                                class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; default = 1; };
                                class No { name = "$STR_ALIVE_OPT_NO"; value = false; };
                            };
                    };
                    class pr_restrictionDeliveryConvoy : Combo
                    {
                            property = "ALiVE_sup_player_resupply_pr_restrictionDeliveryConvoy";
                            displayName = "$STR_ALIVE_PR_RESTRICTION_DELIVERY_CONVOY";
                            tooltip = "$STR_ALIVE_PR_RESTRICTION_DELIVERY_CONVOY_COMMENT";
                            defaultValue = """true""";
                            class Values
                            {
                                class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; default = 1; };
                                class No { name = "$STR_ALIVE_OPT_NO"; value = false; };
                            };
                    };
                    class pr_setdown : Edit { property = "ALiVE_sup_player_resupply_pr_setdown"; displayName = "$STR_ALIVE_PR_SETDOWN"; tooltip = "$STR_ALIVE_PR_SETDOWN_COMMENT"; typeName = "STRING"; defaultValue = """"""; };
                    // ── TABLET CATALOGUE ──────────────────────────────────────
                    // The catalogue page's link, then the three lists it fills: Only These and Never keep
                    // their old property names so every saved mission keeps its lists.
                    class HDR_FILTERS : ALiVE_ModuleSubTitle { property = "ALiVE_sup_player_resupply_HDR_FILTERS"; displayName = "$STR_ALIVE_HDR_TABLET_CATALOGUE"; };
                    class pr_catalogue : Default { property = "ALiVE_sup_player_resupply_pr_catalogue"; displayName = "$STR_ALIVE_PR_CATALOGUE"; tooltip = "$STR_ALIVE_PR_CATALOGUE_COMMENT"; control = "ALiVE_PRCatalogueLink"; typeName = "STRING"; defaultValue = "''"; };
                    class pr_list : Combo
                    {
                            property = "ALiVE_sup_player_resupply_pr_list";
                            displayName = "$STR_ALIVE_PR_LIST";
                            tooltip = "$STR_ALIVE_PR_LIST_COMMENT";
                            defaultValue = """""";
                            typeName = "STRING";
                            class Values
                            {
                                class NotSet { name = "$STR_ALIVE_LISTS_STANDARD_DEFAULT"; value = ""; default = 1; };
                                class All { name = "$STR_ALIVE_LISTS_ALL"; value = "ALL"; };
                                class Supplies { name = "$STR_ALIVE_LISTS_SUPPLIES"; value = "SUPPLIES"; };
                                class Light { name = "$STR_ALIVE_LISTS_LIGHT"; value = "LIGHT"; };
                                class StaticsSupplies { name = "$STR_ALIVE_LISTS_STATICS_SUPPLIES"; value = "STATICS_SUPPLIES"; };
                                class Troops { name = "$STR_ALIVE_LISTS_TROOPS"; value = "TROOPS"; };
                                class Infantry { name = "$STR_ALIVE_LISTS_INFANTRY"; value = "INFANTRY"; };
                                class Mechanised { name = "$STR_ALIVE_LISTS_MECHANISED"; value = "MECHANISED"; };
                                class Armoured { name = "$STR_ALIVE_LISTS_ARMOURED"; value = "ARMOURED"; };
                                class Airfield { name = "$STR_ALIVE_LISTS_AIRFIELD"; value = "AIRFIELD"; };
                                class Custom { name = "$STR_ALIVE_LISTS_CUSTOM"; value = "CUSTOM"; };
                            };
                    };
                    class pr_list_name : Edit { property = "ALiVE_sup_player_resupply_pr_list_name"; displayName = "$STR_ALIVE_PR_LIST_NAME"; tooltip = "$STR_ALIVE_PR_LIST_NAME_COMMENT"; defaultValue = """"""; typeName = "STRING"; ALiVE_showWhen[] = {{"pr_list", "is", "CUSTOM"}}; };
                    class pr_restrictionWhitelist : Edit { property = "ALiVE_sup_player_resupply_pr_restrictionWhitelist"; displayName = "$STR_ALIVE_PR_RESTRICTION_WHITELIST"; tooltip = "$STR_ALIVE_PR_RESTRICTION_WHITELIST_COMMENT"; defaultValue = """"""; typeName = "STRING"; };
                    class pr_restrictionBlacklist : Edit { property = "ALiVE_sup_player_resupply_pr_restrictionBlacklist"; displayName = "$STR_ALIVE_PR_RESTRICTION_BLACKLIST"; tooltip = "$STR_ALIVE_PR_RESTRICTION_BLACKLIST_COMMENT"; defaultValue = """"""; typeName = "STRING"; };
                    class pr_restrictionAlso : Edit { property = "ALiVE_sup_player_resupply_pr_restrictionAlso"; displayName = "$STR_ALIVE_PR_RESTRICTION_ALSO"; tooltip = "$STR_ALIVE_PR_RESTRICTION_ALSO_COMMENT"; defaultValue = """"""; typeName = "STRING"; };
                    class pr_groups : Combo
                    {
                            property = "ALiVE_sup_player_resupply_pr_groups";
                            displayName = "$STR_ALIVE_PR_GROUPS";
                            tooltip = "$STR_ALIVE_PR_GROUPS_COMMENT";
                            defaultValue = """true""";
                            typeName = "STRING";
                            class Values
                            {
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                    class No { name = "$STR_ALIVE_OPT_NO"; value = "false"; };
                            };
                    };
                    class pr_listcheck : Default { property = "ALiVE_sup_player_resupply_pr_listcheck"; displayName = "$STR_ALIVE_LISTS_CHECK"; tooltip = "$STR_ALIVE_LISTS_CHECK_COMMENT"; control = "ALiVE_ListsCheck"; typeName = "STRING"; defaultValue = "''"; };
                    class ModuleDescription : ModuleDescription {};
                };
        };
        // Logistics Hub (#1091): the objects synced to it are hubs, where a player collects a
        // tablet requisition straight away instead of having it delivered
        class ALiVE_sup_logistics_hub : ModuleAliveBase
        {
                scope = 2;
                displayName = "$STR_ALIVE_HUB";
                function = "ALIVE_fnc_hubInit";
                author = MODULE_AUTHOR;
                // after Player Combat Logistics (170); it waits on Military Logistics itself
                functionPriority = 171;
                isGlobal = 0;
                icon = "x\alive\addons\sup_player_resupply\icon_sup_logistics_hub.paa";
                picture = "x\alive\addons\sup_player_resupply\icon_sup_logistics_hub.paa";
                class Attributes : AttributesBase
                {
                    class HDR_HUB : ALiVE_ModuleSubTitle { property = "ALiVE_sup_logistics_hub_HDR_HUB"; displayName = "$STR_ALIVE_HDR_LOGISTICS_HUB"; };
                    class hub_side : Combo
                    {
                            property = "ALiVE_sup_logistics_hub_hub_side";
                            displayName = "$STR_ALIVE_HUB_SIDE";
                            tooltip = "$STR_ALIVE_HUB_SIDE_COMMENT";
                            defaultValue = """WEST""";
                            typeName = "STRING";
                            class Values
                            {
                                    class WEST { name = "BLUFOR"; value = "WEST"; };
                                    class EAST { name = "OPFOR"; value = "EAST"; };
                                    class GUER { name = "$STR_ALIVE_OPT_INDEPENDENT"; value = "GUER"; };
                            };
                    };
                    class hub_radius : Edit { property = "ALiVE_sup_logistics_hub_hub_radius"; displayName = "$STR_ALIVE_HUB_RADIUS"; tooltip = "$STR_ALIVE_HUB_RADIUS_COMMENT"; typeName = "STRING"; defaultValue = """30"""; };
                    // where what is collected here is set down (arismagicgr, #1091 thread): a marker, or object classes in the radius
                    class hub_setdown : Edit { property = "ALiVE_sup_logistics_hub_hub_setdown"; displayName = "$STR_ALIVE_HUB_SETDOWN"; tooltip = "$STR_ALIVE_HUB_SETDOWN_COMMENT"; typeName = "STRING"; defaultValue = """"""; };

                    class HDR_COLLECT : ALiVE_ModuleSubTitle { property = "ALiVE_sup_logistics_hub_HDR_COLLECT"; displayName = "$STR_ALIVE_HDR_WHO_CAN_COLLECT"; };
                    class hub_collect_who { property = "ALiVE_sup_logistics_hub_hub_collect_who"; displayName = "$STR_ALIVE_HUB_COLLECT_WHO"; tooltip = "$STR_ALIVE_HUB_COLLECT_WHO_COMMENT"; control = "ALiVE_HubCollectChoice"; typeName = "STRING"; expression = "_this setVariable ['hub_collect_who', _value];"; defaultValue = """SIDE"""; };
                    class hub_collect_list : Edit { property = "ALiVE_sup_logistics_hub_hub_collect_list"; displayName = "$STR_ALIVE_HUB_COLLECT_LIST"; tooltip = "$STR_ALIVE_HUB_COLLECT_LIST_COMMENT"; typeName = "STRING"; defaultValue = """"""; ALiVE_showWhen[] = {{"hub_collect_who", "has", "LIST"}}; ALiVE_showStyle = "dim"; };

                    // the same catalogue page and the same three lists as the tablet's own, for what is
                    // collected at these hubs
                    class HDR_CATALOGUE : ALiVE_ModuleSubTitle { property = "ALiVE_sup_logistics_hub_HDR_CATALOGUE"; displayName = "$STR_ALIVE_HDR_HUB_CATALOGUE"; };
                    class hub_catalogue : Default { property = "ALiVE_sup_logistics_hub_hub_catalogue"; displayName = "$STR_ALIVE_HUB_LIST"; tooltip = "$STR_ALIVE_HUB_LIST_COMMENT"; control = "ALiVE_HubListLink"; typeName = "STRING"; defaultValue = "''"; };
                    class hub_list : Combo
                    {
                            property = "ALiVE_sup_logistics_hub_hub_list";
                            displayName = "$STR_ALIVE_HUB_NAMEDLIST";
                            tooltip = "$STR_ALIVE_HUB_NAMEDLIST_COMMENT";
                            defaultValue = """""";
                            typeName = "STRING";
                            class Values
                            {
                                class NotSet { name = "$STR_ALIVE_LISTS_NOTSET"; value = ""; default = 1; };
                                class Supplies { name = "$STR_ALIVE_LISTS_SUPPLIES"; value = "SUPPLIES"; };
                                class Light { name = "$STR_ALIVE_LISTS_LIGHT"; value = "LIGHT"; };
                                class StaticsSupplies { name = "$STR_ALIVE_LISTS_STATICS_SUPPLIES"; value = "STATICS_SUPPLIES"; };
                                class Troops { name = "$STR_ALIVE_LISTS_TROOPS"; value = "TROOPS"; };
                                class Infantry { name = "$STR_ALIVE_LISTS_INFANTRY"; value = "INFANTRY"; };
                                class Mechanised { name = "$STR_ALIVE_LISTS_MECHANISED"; value = "MECHANISED"; };
                                class Armoured { name = "$STR_ALIVE_LISTS_ARMOURED"; value = "ARMOURED"; };
                                class Airfield { name = "$STR_ALIVE_LISTS_AIRFIELD"; value = "AIRFIELD"; };
                                class Logistics { name = "$STR_ALIVE_LISTS_LOGISTICS"; value = "LOGISTICS"; };
                                class Custom { name = "$STR_ALIVE_LISTS_CUSTOM"; value = "CUSTOM"; };
                            };
                    };
                    class hub_list_name : Edit { property = "ALiVE_sup_logistics_hub_hub_list_name"; displayName = "$STR_ALIVE_HUB_NAMEDLIST_NAME"; tooltip = "$STR_ALIVE_HUB_NAMEDLIST_NAME_COMMENT"; typeName = "STRING"; defaultValue = """"""; ALiVE_showWhen[] = {{"hub_list", "is", "CUSTOM"}}; };
                    class hub_only : Edit { property = "ALiVE_sup_logistics_hub_hub_only"; displayName = "$STR_ALIVE_HUB_ONLY"; tooltip = "$STR_ALIVE_HUB_ONLY_COMMENT"; typeName = "STRING"; defaultValue = """"""; };
                    class hub_never : Edit { property = "ALiVE_sup_logistics_hub_hub_never"; displayName = "$STR_ALIVE_HUB_NEVER"; tooltip = "$STR_ALIVE_HUB_NEVER_COMMENT"; typeName = "STRING"; defaultValue = """"""; };
                    class hub_also : Edit { property = "ALiVE_sup_logistics_hub_hub_also"; displayName = "$STR_ALIVE_HUB_ALSO"; tooltip = "$STR_ALIVE_HUB_ALSO_COMMENT"; typeName = "STRING"; defaultValue = """"""; };
                    class hub_groups : Combo
                    {
                            property = "ALiVE_sup_logistics_hub_hub_groups";
                            displayName = "$STR_ALIVE_HUB_GROUPS";
                            tooltip = "$STR_ALIVE_HUB_GROUPS_COMMENT";
                            defaultValue = """true""";
                            typeName = "STRING";
                            class Values
                            {
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                    class No { name = "$STR_ALIVE_OPT_NO"; value = "false"; };
                            };
                    };
                    class hub_listcheck : Default { property = "ALiVE_sup_logistics_hub_hub_listcheck"; displayName = "$STR_ALIVE_LISTS_CHECK"; tooltip = "$STR_ALIVE_LISTS_CHECK_COMMENT"; control = "ALiVE_ListsCheck"; typeName = "STRING"; defaultValue = "''"; };

                    // trading in a vehicle driven to the hub for a share of a vehicle's place in the force pool (AshTray, 1 Nov)
                    class HDR_TRADEIN : ALiVE_ModuleSubTitle { property = "ALiVE_sup_logistics_hub_HDR_TRADEIN"; displayName = "$STR_ALIVE_HDR_TRADE_IN_VEHICLES"; };
                    class hub_trade_in : Combo
                    {
                            property = "ALiVE_sup_logistics_hub_hub_trade_in";
                            displayName = "$STR_ALIVE_HUB_TRADE_IN";
                            tooltip = "$STR_ALIVE_HUB_TRADE_IN_COMMENT";
                            defaultValue = """OFF""";
                            typeName = "STRING";
                            class Values
                            {
                                    class Off { name = "$STR_ALIVE_HUB_TRADE_IN_OFF"; value = "OFF"; };
                                    class Enemy { name = "$STR_ALIVE_HUB_TRADE_IN_ENEMY"; value = "ENEMY"; };
                                    class Any { name = "$STR_ALIVE_HUB_TRADE_IN_ANY"; value = "ANY"; };
                            };
                    };
                    class hub_trade_own : Combo
                    {
                            property = "ALiVE_sup_logistics_hub_hub_trade_own";
                            displayName = "$STR_ALIVE_HUB_TRADE_OWN";
                            tooltip = "$STR_ALIVE_HUB_TRADE_OWN_COMMENT";
                            defaultValue = """0.75""";
                            typeName = "STRING";
                            class Values
                            {
                                    class Half { name = "$STR_ALIVE_HUB_TRADE_OWN_HALF"; value = "0.5"; };
                                    class ThreeQuarters { name = "$STR_ALIVE_HUB_TRADE_OWN_3Q"; value = "0.75"; };
                                    class Full { name = "$STR_ALIVE_HUB_TRADE_OWN_FULL"; value = "1"; };
                            };
                            ALiVE_showWhen[] = {{"hub_trade_in", "is", "ANY"}};
                    };

                    // losing a hub: destroyed, or dismantled by the enemy or its own side, and the repair
                    class HDR_LOSING : ALiVE_ModuleSubTitle { property = "ALiVE_sup_logistics_hub_HDR_LOSING"; displayName = "$STR_ALIVE_HDR_LOSING_A_HUB"; };
                    class hub_dismantle : Combo
                    {
                            property = "ALiVE_sup_logistics_hub_hub_dismantle";
                            displayName = "$STR_ALIVE_HUB_DISMANTLE";
                            tooltip = "$STR_ALIVE_HUB_DISMANTLE_COMMENT";
                            defaultValue = """true""";
                            typeName = "STRING";
                            class Values
                            {
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                    class No { name = "$STR_ALIVE_OPT_NO"; value = "false"; };
                            };
                    };
                    class hub_dismantle_time : Edit { property = "ALiVE_sup_logistics_hub_hub_dismantle_time"; displayName = "$STR_ALIVE_HUB_DISMANTLE_TIME"; tooltip = "$STR_ALIVE_HUB_DISMANTLE_TIME_COMMENT"; typeName = "STRING"; defaultValue = """15"""; ALiVE_showWhen[] = {{"hub_dismantle", "is", "true"}}; };
                    class hub_repair_time : Edit { property = "ALiVE_sup_logistics_hub_hub_repair_time"; displayName = "$STR_ALIVE_HUB_REPAIR_TIME"; tooltip = "$STR_ALIVE_HUB_REPAIR_TIME_COMMENT"; typeName = "STRING"; defaultValue = """0"""; };
                    class hub_capture : Combo
                    {
                            property = "ALiVE_sup_logistics_hub_hub_capture";
                            displayName = "$STR_ALIVE_HUB_CAPTURE";
                            tooltip = "$STR_ALIVE_HUB_CAPTURE_COMMENT";
                            defaultValue = """false""";
                            typeName = "STRING";
                            class Values
                            {
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                    class No { name = "$STR_ALIVE_OPT_NO"; value = "false"; };
                            };
                    };

                    class HDR_DISMANTLE : ALiVE_ModuleSubTitle { property = "ALiVE_sup_logistics_hub_HDR_DISMANTLE"; displayName = "$STR_ALIVE_HDR_WHO_CAN_DISMANTLE"; };
                    class hub_dismantle_who { property = "ALiVE_sup_logistics_hub_hub_dismantle_who"; displayName = "$STR_ALIVE_HUB_DISMANTLE_WHO"; tooltip = "$STR_ALIVE_HUB_DISMANTLE_WHO_COMMENT"; control = "ALiVE_HubDismantleChoice"; typeName = "STRING"; expression = "_this setVariable ['hub_dismantle_who', _value];"; defaultValue = """SIDE"""; };
                    class hub_dismantle_list : Edit { property = "ALiVE_sup_logistics_hub_hub_dismantle_list"; displayName = "$STR_ALIVE_HUB_DISMANTLE_LIST"; tooltip = "$STR_ALIVE_HUB_DISMANTLE_LIST_COMMENT"; typeName = "STRING"; defaultValue = """"""; ALiVE_showWhen[] = {{"hub_dismantle_who", "has", "LIST"}}; ALiVE_showStyle = "dim"; };

                    class HDR_BUILT : ALiVE_ModuleSubTitle { property = "ALiVE_sup_logistics_hub_HDR_BUILT"; displayName = "$STR_ALIVE_HDR_BUILT_HUBS"; };
                    class hub_build : Combo
                    {
                            property = "ALiVE_sup_logistics_hub_hub_build";
                            displayName = "$STR_ALIVE_HUB_BUILD";
                            tooltip = "$STR_ALIVE_HUB_BUILD_COMMENT";
                            defaultValue = """OFF""";
                            typeName = "STRING";
                            class Values
                            {
                                    class OFF { name = "$STR_ALIVE_OPT_OFF"; value = "OFF"; };
                                    class FIELDHQ { name = "$STR_ALIVE_OPT_AT_FIELD_HQ"; value = "FIELDHQ"; };
                                    class HQ { name = "At HQ"; value = "HQ"; };
                                    class FIELDHQ_HQ { name = "$STR_ALIVE_OPT_AT_FIELD_HQ_AND_HQ"; value = "FIELDHQ_HQ"; };
                                    class SUPPLY { name = "$STR_ALIVE_OPT_AT_SUPPLY_POINTS"; value = "SUPPLY"; };
                                    class FIELDHQ_SUPPLY { name = "$STR_ALIVE_OPT_AT_FIELD_HQ_AND_SUPPLY_POINTS"; value = "FIELDHQ_SUPPLY"; };
                                    class HQ_SUPPLY { name = "$STR_ALIVE_OPT_AT_HQ_AND_SUPPLY_POINTS"; value = "HQ_SUPPLY"; };
                                    class FIELDHQ_HQ_SUPPLY { name = "$STR_ALIVE_OPT_AT_FIELD_HQ_HQ_AND_SUPPLY_POINTS"; value = "FIELDHQ_HQ_SUPPLY"; };
                            };
                    };
                    class hub_build_max : Edit { property = "ALiVE_sup_logistics_hub_hub_build_max"; displayName = "$STR_ALIVE_HUB_BUILD_MAX"; tooltip = "$STR_ALIVE_HUB_BUILD_MAX_COMMENT"; typeName = "STRING"; defaultValue = """3"""; ALiVE_showWhen[] = {{"hub_build", "not", "OFF"}}; };
                    class hub_build_spacing : Edit { property = "ALiVE_sup_logistics_hub_hub_build_spacing"; displayName = "$STR_ALIVE_HUB_BUILD_SPACING"; tooltip = "$STR_ALIVE_HUB_BUILD_SPACING_COMMENT"; typeName = "STRING"; defaultValue = """1000"""; ALiVE_showWhen[] = {{"hub_build", "not", "OFF"}}; };
                    class hub_build_age : Edit { property = "ALiVE_sup_logistics_hub_hub_build_age"; displayName = "$STR_ALIVE_HUB_BUILD_AGE"; tooltip = "$STR_ALIVE_HUB_BUILD_AGE_COMMENT"; typeName = "STRING"; defaultValue = """10"""; ALiVE_showWhen[] = {{"hub_build", "has", "supply"}}; };
                    class hub_build_supply_offer : Combo
                    {
                            property = "ALiVE_sup_logistics_hub_hub_build_supply_offer";
                            displayName = "$STR_ALIVE_HUB_BUILD_OFFER";
                            tooltip = "$STR_ALIVE_HUB_BUILD_OFFER_COMMENT";
                            defaultValue = """SUPPLIES""";
                            typeName = "STRING";
                            ALiVE_showWhen[] = {{"hub_build", "has", "supply"}};
                            class Values
                            {
                                    class SUPPLIES { name = "$STR_ALIVE_OPT_SUPPLIES_AND_AMMO_ONLY"; value = "SUPPLIES"; };
                                    class FULL { name = "$STR_ALIVE_OPT_EVERYTHING_THE_MODULE_OFFERS"; value = "FULL"; };
                            };
                    };
                    class hub_build_buildings : Combo
                    {
                            property = "ALiVE_sup_logistics_hub_hub_build_buildings";
                            displayName = "$STR_ALIVE_HUB_BUILD_BUILDINGS";
                            tooltip = "$STR_ALIVE_HUB_BUILD_BUILDINGS_COMMENT";
                            defaultValue = """NEVER""";
                            typeName = "STRING";
                            ALiVE_showWhen[] = {{"hub_build", "not", "OFF"}};
                            class Values
                            {
                                    class NEVER { name = "$STR_ALIVE_OPT_NEVER_A_LAYOUT_ON_OPEN_GROUND"; value = "NEVER"; };
                                    class PREFER { name = "$STR_ALIVE_OPT_PREFER_A_BUILDING_ELSE_A_LAYOUT"; value = "PREFER"; };
                                    class ONLY { name = "$STR_ALIVE_OPT_ONLY_IN_A_BUILDING_OR_NONE"; value = "ONLY"; };
                            };
                    };
                    class hub_build_mcs : Combo
                    {
                            property = "ALiVE_sup_logistics_hub_hub_build_mcs";
                            displayName = "$STR_ALIVE_HUB_BUILD_MCS";
                            tooltip = "$STR_ALIVE_HUB_BUILD_MCS_COMMENT";
                            defaultValue = """false""";
                            typeName = "STRING";
                            ALiVE_showWhen[] = {{"hub_build", "not", "OFF"}};
                            class Values
                            {
                                    class No { name = "$STR_ALIVE_OPT_NO"; value = "false"; };
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                            };
                    };

                    class HDR_GENERAL : ALiVE_ModuleSubTitle { property = "ALiVE_sup_logistics_hub_HDR_GENERAL"; displayName = "$STR_ALIVE_HDR_GENERAL"; };
                    class hub_debug : Combo
                    {
                            property = "ALiVE_sup_logistics_hub_hub_debug";
                            displayName = "$STR_ALIVE_HUB_DEBUG";
                            tooltip = "$STR_ALIVE_HUB_DEBUG_COMMENT";
                            defaultValue = """false""";
                            typeName = "STRING";
                            class Values
                            {
                                    class No { name = "$STR_ALIVE_OPT_NO"; value = "false"; };
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                            };
                    };
                    class ModuleDescription : ModuleDescription {};
                };
                class ModuleDescription
                {
                        description[] = {"$STR_ALIVE_HUB_COMMENT"};
                        sync[] = {"AnyStaticObject", "ALiVE_SUP_PLAYER_RESUPPLY", "ALiVE_mil_logistics", "ALiVE_mil_placement", "ALiVE_mil_opcom"};
                };
        };
};
