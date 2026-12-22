class CfgVehicles {
    class Logic;
    class Module_F : Logic
    {
        class AttributesBase { class Edit; class Combo; class ModuleDescription; };
    };
    class ModuleAliveBase : Module_F
    {
        class AttributesBase : AttributesBase { class ALiVE_ModuleSubTitle; class ALiVE_HiddenAttribute; class ALiVE_MovedAttribute; };
        class ModuleDescription;
    };
        class ADDON : ModuleAliveBase
        {
                scope = 2;
                displayName = "$STR_ALIVE_OPCOM";
                function = "ALIVE_fnc_OPCOMInit";
                author = MODULE_AUTHOR;
                functionPriority = 180;
                isGlobal = 1;
                icon = "x\alive\addons\mil_opcom\icon_mil_opcom.paa";
                picture = "x\alive\addons\mil_opcom\icon_mil_opcom.paa";
                class Attributes : AttributesBase
                {
                        // ---- General -----------------------------------------------------
                        class HDR_GENERAL : ALiVE_ModuleSubTitle { property = "ALiVE_mil_opcom_HDR_GENERAL"; displayName = "$STR_ALIVE_HDR_GENERAL"; };
                        class debug : Combo
                        {
                                property = "ALiVE_mil_opcom_debug";
                                displayName = "$STR_ALIVE_OPCOM_DEBUG";
                                tooltip = "$STR_ALIVE_OPCOM_DEBUG_COMMENT";
                                defaultValue = """false""";
                                class Values
                                {
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; };
                                    class No { name = "$STR_ALIVE_OPT_NO"; value = false; default = 1; };
                                };
                        };
                        class persistent : Combo
                        {
                                property = "ALiVE_mil_opcom_persistent";
                                displayName = "$STR_ALIVE_OPCOM_PERSISTENT";
                                tooltip = "$STR_ALIVE_OPCOM_PERSISTENT_COMMENT";
                                defaultValue = """false""";
                                class Values
                                {
                                    class No { name = "$STR_ALIVE_OPT_NO"; value = false; default = 1; };
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; };
                                };
                        };
                        class customName : Edit
                        {
                                property = "ALiVE_mil_opcom_customName";
                                displayName = "$STR_ALIVE_OPCOM_NAME";
                                tooltip = "$STR_ALIVE_OPCOM_NAME_COMMENT";
                                defaultValue = """""";
                        };

                        // ---- Commander Strategy ------------------------------------------
                        class HDR_CONTROL : ALiVE_ModuleSubTitle { property = "ALiVE_mil_opcom_HDR_CONTROL"; displayName = "$STR_ALIVE_HDR_COMMANDER_STRATEGY"; };
                        class controltype : Combo
                        {
                                property = "ALiVE_mil_opcom_controltype";
                                displayName = "$STR_ALIVE_OPCOM_CONTROLTYPE";
                                tooltip = "$STR_ALIVE_OPCOM_CONTROLTYPE_COMMENT";
                                defaultValue = """invasion""";
                                class Values
                                {
                                    class invasion { name = "$STR_ALIVE_OPT_OFFENSIVE_INVASION"; value = "invasion"; default = 1; };
                                    class occupation { name = "$STR_ALIVE_OPT_DEFENSIVE_OCCUPATION"; value = "occupation"; };
                                    class asymmetric { name = "$STR_ALIVE_OPT_INSURGENCY_ASYMMETRIC"; value = "asymmetric"; };
                                    class dugin { name = "$STR_ALIVE_OPT_STATIC_DEFENCE_DUG_IN"; value = "dugin"; };
                                    class assault { name = "$STR_ALIVE_OPT_FOCUSED_ASSAULT"; value = "assault"; };
                                    class frontline { name = "$STR_ALIVE_OPT_FRONTLINE"; value = "frontline"; };
                                };
                        };
                        class holdForGo : Combo
                        {
                                property = "ALiVE_mil_opcom_holdForGo";
                                displayName = "$STR_ALIVE_OPCOM_HOLD_FOR_GO";
                                tooltip = "$STR_ALIVE_OPCOM_HOLD_FOR_GO_COMMENT";
                                defaultValue = """false""";
                                class Values
                                {
                                        class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                };
                        };

                        // ---- Assault: only for an Assault commander ----------------------
                        class HDR_ASSAULT : ALiVE_ModuleSubTitle { property = "ALiVE_mil_opcom_HDR_ASSAULT"; displayName = "$STR_ALIVE_HDR_FOCUSED_ASSAULT"; ALiVE_showWhen[] = {{"controltype", "is", "assault"}}; };
                        class assaultWaveMins : Edit
                        {
                                property = "ALiVE_mil_opcom_assaultWaveMins";
                                displayName = "$STR_ALIVE_OPCOM_ASSAULT_WAVE_MINS";
                                tooltip = "$STR_ALIVE_OPCOM_ASSAULT_WAVE_MINS_COMMENT";
                                defaultValue = """15""";
                                typeName = "NUMBER";
                        };
                        class assaultWaveGroups : Edit
                        {
                                property = "ALiVE_mil_opcom_assaultWaveGroups";
                                displayName = "$STR_ALIVE_OPCOM_ASSAULT_WAVE_GROUPS";
                                tooltip = "$STR_ALIVE_OPCOM_ASSAULT_WAVE_GROUPS_COMMENT";
                                defaultValue = """4""";
                                typeName = "NUMBER";
                        };
                        class assaultTargets : Edit
                        {
                                property = "ALiVE_mil_opcom_assaultTargets";
                                displayName = "$STR_ALIVE_OPCOM_ASSAULT_TARGETS";
                                tooltip = "$STR_ALIVE_OPCOM_ASSAULT_TARGETS_COMMENT";
                                defaultValue = """""";
                                typeName = "STRING";
                        };
                        class assaultOrder : Combo
                        {
                                property = "ALiVE_mil_opcom_assaultOrder";
                                displayName = "$STR_ALIVE_OPCOM_ASSAULT_ORDER";
                                tooltip = "$STR_ALIVE_OPCOM_ASSAULT_ORDER_COMMENT";
                                defaultValue = """inorder""";
                                typeName = "STRING";
                                class Values
                                {
                                    class inorder { name = "$STR_ALIVE_OPT_ONE_AFTER_ANOTHER"; value = "inorder"; default = 1; };
                                    class pocket { name = "$STR_ALIVE_OPT_POCKET"; value = "pocket"; };
                                };
                        };
                        class assaultPocketRadius : Edit
                        {
                                property = "ALiVE_mil_opcom_assaultPocketRadius";
                                displayName = "$STR_ALIVE_OPCOM_ASSAULT_POCKET_RADIUS";
                                tooltip = "$STR_ALIVE_OPCOM_ASSAULT_POCKET_RADIUS_COMMENT";
                                defaultValue = """1500""";
                                typeName = "NUMBER";
                                ALiVE_showWhen[] = {{"assaultOrder", "is", "pocket"}};
                        };

                        // ---- Frontline: only for a Frontline commander --------------------
                        class HDR_FRONTLINE : ALiVE_ModuleSubTitle { property = "ALiVE_mil_opcom_HDR_FRONTLINE"; displayName = "$STR_ALIVE_HDR_FRONTLINE"; ALiVE_showWhen[] = {{"controltype", "is", "frontline"}}; };
                        class frontDepth : Edit
                        {
                                property = "ALiVE_mil_opcom_frontDepth";
                                displayName = "$STR_ALIVE_OPCOM_FRONT_DEPTH";
                                tooltip = "$STR_ALIVE_OPCOM_FRONT_DEPTH_COMMENT";
                                defaultValue = """1500""";
                                typeName = "NUMBER";
                                ALiVE_showWhen[] = {{"controltype", "is", "frontline"}};
                        };
                        class frontRearGarrison : Edit
                        {
                                property = "ALiVE_mil_opcom_frontRearGarrison";
                                displayName = "$STR_ALIVE_OPCOM_FRONT_REAR";
                                tooltip = "$STR_ALIVE_OPCOM_FRONT_REAR_COMMENT";
                                defaultValue = """1""";
                                typeName = "NUMBER";
                                ALiVE_showWhen[] = {{"controltype", "is", "frontline"}};
                        };

                        // ---- Fieldworks (#22): trenches, for every conventional commander ----------
                        class HDR_FIELDWORKS : ALiVE_ModuleSubTitle { property = "ALiVE_mil_opcom_HDR_FIELDWORKS"; displayName = "$STR_ALIVE_HDR_FIELDWORKS"; ALiVE_showWhen[] = {{"controltype", "is", {"invasion", "occupation", "dugin", "assault", "frontline"}}}; };
                        class fieldTrenches : Edit
                        {
                                property = "ALiVE_mil_opcom_fieldTrenches";
                                displayName = "$STR_ALIVE_OPCOM_FIELD_TRENCHES";
                                tooltip = "$STR_ALIVE_OPCOM_FIELD_TRENCHES_COMMENT";
                                defaultValue = """0""";
                                typeName = "NUMBER";
                                ALiVE_showWhen[] = {{"controltype", "is", {"invasion", "occupation", "dugin", "assault", "frontline"}}};
                        };
                        class frontTrenches : Combo
                        {
                                property = "ALiVE_mil_opcom_frontTrenches";
                                displayName = "$STR_ALIVE_OPCOM_FRONT_TRENCHES";
                                tooltip = "$STR_ALIVE_OPCOM_FRONT_TRENCHES_COMMENT";
                                defaultValue = """false""";
                                class Values
                                {
                                        class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                };
                                ALiVE_showWhen[] = {{"controltype", "is", "frontline"}};
                        };
                        class frontTrenchBack : Edit
                        {
                                property = "ALiVE_mil_opcom_frontTrenchBack";
                                displayName = "$STR_ALIVE_OPCOM_FRONT_TRENCH_BACK";
                                tooltip = "$STR_ALIVE_OPCOM_FRONT_TRENCH_BACK_COMMENT";
                                defaultValue = """150""";
                                typeName = "NUMBER";
                                ALiVE_showWhen[] = {{"controltype", "is", "frontline"}, {"frontTrenches", "is", "true"}};
                        };
                        class frontTrenchLength : Edit
                        {
                                property = "ALiVE_mil_opcom_frontTrenchLength";
                                displayName = "$STR_ALIVE_OPCOM_FRONT_TRENCH_LENGTH";
                                tooltip = "$STR_ALIVE_OPCOM_FRONT_TRENCH_LENGTH_COMMENT";
                                defaultValue = """400""";
                                typeName = "NUMBER";
                                ALiVE_showWhen[] = {{"controltype", "is", "frontline"}, {"frontTrenches", "is", "true"}};
                        };
                        class frontDigsPerHour : Edit
                        {
                                property = "ALiVE_mil_opcom_frontDigsPerHour";
                                displayName = "$STR_ALIVE_OPCOM_FRONT_DIGS_HOUR";
                                tooltip = "$STR_ALIVE_OPCOM_FRONT_DIGS_HOUR_COMMENT";
                                defaultValue = """6""";
                                typeName = "NUMBER";
                                ALiVE_showWhen[] = {{"controltype", "is", "frontline"}, {"frontTrenches", "is", "true"}};
                        };
                        class oldFrontTrenches : Combo
                        {
                                property = "ALiVE_mil_opcom_oldFrontTrenches";
                                displayName = "$STR_ALIVE_OPCOM_OLD_FRONT";
                                tooltip = "$STR_ALIVE_OPCOM_OLD_FRONT_COMMENT";
                                defaultValue = """rear""";
                                class Values
                                {
                                        class keep { name = "$STR_ALIVE_OPCOM_OLD_FRONT_KEEP"; value = "keep"; };
                                        class fill { name = "$STR_ALIVE_OPCOM_OLD_FRONT_FILL"; value = "fill"; };
                                        class rear { name = "$STR_ALIVE_OPCOM_OLD_FRONT_REAR"; value = "rear"; default = 1; };
                                };
                                ALiVE_showWhen[] = {{"controltype", "is", "frontline"}, {"frontTrenches", "is", "true"}};
                        };
                        class trenchBelt : Combo
                        {
                                property = "ALiVE_mil_opcom_trenchBelt";
                                displayName = "$STR_ALIVE_OPCOM_TRENCH_BELT";
                                tooltip = "$STR_ALIVE_OPCOM_TRENCH_BELT_COMMENT";
                                defaultValue = """wire""";
                                class Values
                                {
                                        class none { name = "$STR_ALIVE_OPCOM_TRENCH_BELT_NONE"; value = "none"; };
                                        class wire { name = "$STR_ALIVE_OPCOM_TRENCH_BELT_WIRE"; value = "wire"; default = 1; };
                                        class hedgehogs { name = "$STR_ALIVE_OPCOM_TRENCH_BELT_HEDGEHOGS"; value = "hedgehogs"; };
                                };
                                ALiVE_showWhen[] = {{"controltype", "is", {"invasion", "occupation", "dugin", "assault", "frontline"}}};
                        };
                        class trenchFloorGrass : Combo
                        {
                                property = "ALiVE_mil_opcom_trenchFloorGrass";
                                displayName = "$STR_ALIVE_OPCOM_TRENCH_GRASS";
                                tooltip = "$STR_ALIVE_OPCOM_TRENCH_GRASS_COMMENT";
                                defaultValue = """cut""";
                                class Values
                                {
                                        class cut { name = "$STR_ALIVE_OPCOM_TRENCH_GRASS_CUT"; value = "cut"; default = 1; };
                                        class overgrown { name = "$STR_ALIVE_OPCOM_TRENCH_GRASS_OVERGROWN"; value = "overgrown"; };
                                };
                                ALiVE_showWhen[] = {{"controltype", "is", {"invasion", "occupation", "dugin", "assault", "frontline"}}};
                        };
                        class trenchCost : Edit
                        {
                                property = "ALiVE_mil_opcom_trenchCost";
                                displayName = "$STR_ALIVE_OPCOM_TRENCH_COST";
                                tooltip = "$STR_ALIVE_OPCOM_TRENCH_COST_COMMENT";
                                defaultValue = """1""";
                                typeName = "NUMBER";
                                ALiVE_showWhen[] = {{"controltype", "is", {"invasion", "occupation", "dugin", "assault", "frontline"}}};
                        };

                        // ---- Factions ----------------------------------------------------
                        // Phase 4 design:
                        //   - `factions` (multi-select listbox) is the primary
                        //     UI. Inherits ALiVE_FactionChoiceMulti_Military
                        //     directly - control class's Save handler writes
                        //     to logic.factions, matching the attribute name.
                        //     Multi-select Load handler accepts SQF array
                        //     literal AND CSV AND single-faction string for
                        //     backward compat, so old missions that used
                        //     this slot as a free-text Edit (CSV / array)
                        //     load cleanly into the visual ticked state.
                        //   - `factionsManual` (Edit field, NEW attribute and
                        //     property) is the manual override: type extra
                        //     classnames here for mods not currently loaded
                        //     (authoring for someone else's modset) or as a
                        //     free-text supplement to the visual selection
                        //     above. Combined with `factions` at runtime.
                        //
                        // Pre-Phase-4 mil_opcom had separate faction1-faction4
                        // single-faction Combo dropdowns (each with hardcoded
                        // 9-option lists). Those are removed - the multi-
                        // select supersedes them. Missions saved with values
                        // in those four slots will lose those values on first
                        // re-save in this version (the SQM data still exists
                        // but no attribute reads it). Mission-makers re-pick
                        // their factions in the multi-select on first open.
                        //
                        // Multi-select UX hint: Ctrl+click toggles an
                        // individual row in/out of the selection.
                        // Shift+click range-selects. Plain click replaces
                        // the selection with just that one item.
                        class HDR_FACTIONS : ALiVE_ModuleSubTitle { property = "ALiVE_mil_opcom_HDR_FACTIONS"; displayName = "$STR_ALIVE_HDR_FACTIONS"; };
                        class factions
                        {
                                property     = "ALiVE_mil_opcom_factions";
                                displayName  = "$STR_ALIVE_OPCOM_FACTIONS";
                                tooltip      = "Pick one or more factions for this AI Commander to control.\n\nLeft-click = replace selection with just that item.\nCtrl + Left-click = toggle individual item (multi-select).\nShift + Left-click = select range.\n\nList is auto-populated from currently-loaded faction mods. Selections here are combined with the manual override field below at runtime.";
                                // Default-BLU_F variant of FactionChoiceMulti_Military.
                                // Pre-ticks BLU_F in the listbox when the resolved
                                // selection is empty. Mirrors the runtime fallback in
                                // fnc_OPCOM.sqf (warn + default to BLU_F when the
                                // factions list is empty) so the listbox visual state
                                // matches what the runtime is going to use.
                                control      = "ALiVE_FactionChoiceMulti_Military_Default_BLU_F";
                                typeName     = "STRING";
                                expression   = "_this setVariable ['factions', _value];";
                                defaultValue = """[]""";
                        };
                        class factionsManual : Edit
                        {
                                property     = "ALiVE_mil_opcom_factionsManual";
                                // Not an override. Whatever is typed here is ADDED to the
                                // selection above, which is what the tooltip has always said
                                // and what the runtime does. The old label said override and
                                // was read that way, by someone who then found the commander
                                // controlling both their faction and the one they had removed.
                                displayName  = "$STR_ALIVE_NAME_ADDITIONAL_FACTIONS_BY_NAME";
                                tooltip      = "$STR_ALIVE_TIP_OPTIONAL_EXTRA_FACTION_CLASS_NAMES_SEPARATED";
                                defaultValue = """""";
                        };
                        // Optional: a faction kept to one kind of objective (police in the towns, army at the bases)
                        class townFactions : Edit
                        {
                                property     = "ALiVE_mil_opcom_townFactions";
                                displayName  = "$STR_ALIVE_OPCOM_TOWN_FACTIONS";
                                tooltip      = "$STR_ALIVE_OPCOM_TOWN_FACTIONS_COMMENT";
                                defaultValue = """""";
                        };
                        class baseFactions : Edit
                        {
                                property     = "ALiVE_mil_opcom_baseFactions";
                                displayName  = "$STR_ALIVE_OPCOM_BASE_FACTIONS";
                                tooltip      = "$STR_ALIVE_OPCOM_BASE_FACTIONS_COMMENT";
                                defaultValue = """""";
                        };
                        // Hidden legacy slots - render no UI but apply
                        // SQM-saved values via expression at module init
                        // so missions that picked factions through the
                        // pre-Phase-4 single-faction dropdowns continue
                        // to work. Runtime in fnc_OPCOM.sqf reads them
                        // alongside the multi-select and manual override.
                        class faction1 : ALiVE_HiddenAttribute
                        {
                                property     = "ALiVE_mil_opcom_faction1";
                                typeName     = "STRING";
                                expression   = "_this setVariable ['faction1', _value];";
                                defaultValue = """""";
                        };
                        class faction2 : ALiVE_HiddenAttribute
                        {
                                property     = "ALiVE_mil_opcom_faction2";
                                typeName     = "STRING";
                                expression   = "_this setVariable ['faction2', _value];";
                                defaultValue = """""";
                        };
                        class faction3 : ALiVE_HiddenAttribute
                        {
                                property     = "ALiVE_mil_opcom_faction3";
                                typeName     = "STRING";
                                expression   = "_this setVariable ['faction3', _value];";
                                defaultValue = """""";
                        };
                        class faction4 : ALiVE_HiddenAttribute
                        {
                                property     = "ALiVE_mil_opcom_faction4";
                                typeName     = "STRING";
                                expression   = "_this setVariable ['faction4', _value];";
                                defaultValue = """""";
                        };

                        // ---- Objectives --------------------------------------------------
                        class HDR_OBJ : ALiVE_ModuleSubTitle { property = "ALiVE_mil_opcom_HDR_OBJ"; displayName = "$STR_ALIVE_HDR_OPERATIONAL_APPROACH"; };
                        class simultanObjectives : Edit
                        {
                                property = "ALiVE_mil_opcom_simultanObjectives";
                                displayName = "$STR_ALIVE_OPCOM_SIMULTAN";
                                tooltip = "$STR_ALIVE_OPCOM_SIMULTAN_COMMENT";
                                defaultValue = """10""";
                                typeName = "NUMBER";
                        };
                        // Terrain Tie-break (16 Nov 2026): objectives of equal priority are ordered by high ground and road junctions
                        class terrainPriority : Combo
                        {
                                property = "ALiVE_mil_opcom_terrainPriority";
                                displayName = "$STR_ALIVE_OPCOM_TERRAIN_PRIORITY";
                                tooltip = "$STR_ALIVE_OPCOM_TERRAIN_PRIORITY_COMMENT";
                                defaultValue = """false""";
                                class Values
                                {
                                        class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                };
                                ALiVE_showWhen[] = {{"controltype", "not", "asymmetric"}};
                        };
                        // A. Ares on GitHub (#1141): targets picked from what the commander's side has seen or been told of
                        class knownTargets : Combo
                        {
                                property = "ALiVE_mil_opcom_knownTargets";
                                displayName = "$STR_ALIVE_OPCOM_KNOWN_TARGETS";
                                tooltip = "$STR_ALIVE_OPCOM_KNOWN_TARGETS_COMMENT";
                                defaultValue = """false""";
                                class Values
                                {
                                        class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                };
                                ALiVE_showWhen[] = {{"controltype", "is", {"invasion", "occupation", "assault", "frontline"}}};
                        };

                        // ---- Occupation: only for an Occupation commander ----------------
                        class HDR_OCCUPATION : ALiVE_ModuleSubTitle { property = "ALiVE_mil_opcom_HDR_OCCUPATION"; displayName = "$STR_ALIVE_HDR_OPERATIONAL_APPROACH_OCCUPATION"; ALiVE_showWhen[] = {{"controltype", "is", "occupation"}}; };
                        class occPauseMins : Edit
                        {
                                property = "ALiVE_mil_opcom_occPauseMins";
                                displayName = "$STR_ALIVE_OPCOM_OCC_PAUSE";
                                tooltip = "$STR_ALIVE_OPCOM_OCC_PAUSE_COMMENT";
                                defaultValue = """0""";
                                typeName = "NUMBER";
                        };
                        // An Occupation commander that leaves the attacking to the players and garrisons
                        // what they clear (kawi0756 on Discord, 25 Oct)
                        class followPlayers : Combo
                        {
                                property = "ALiVE_mil_opcom_followPlayers";
                                displayName = "$STR_ALIVE_OPCOM_FOLLOW_PLAYERS";
                                tooltip = "$STR_ALIVE_OPCOM_FOLLOW_PLAYERS_COMMENT";
                                defaultValue = """false""";
                                class Values
                                {
                                        class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                };
                        };

                        // ---- Start From Ship: Invasion and Occupation --------------------
                        class HDR_SHIP : ALiVE_ModuleSubTitle { property = "ALiVE_mil_opcom_HDR_SHIP"; displayName = "$STR_ALIVE_HDR_OPERATIONAL_APPROACH_START_FROM_SHIP"; ALiVE_showWhen[] = {{"controltype", "is", {"invasion", "occupation", "frontline"}}}; };
                        class shipStart : Combo
                        {
                                property = "ALiVE_mil_opcom_shipStart";
                                displayName = "$STR_ALIVE_OPCOM_SHIP_START";
                                tooltip = "$STR_ALIVE_OPCOM_SHIP_START_COMMENT";
                                defaultValue = """false""";
                                class Values
                                {
                                        class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                };
                        };
                        class shipInfantry : Edit
                        {
                                property = "ALiVE_mil_opcom_shipInfantry";
                                displayName = "$STR_ALIVE_OPCOM_SHIP_INF";
                                tooltip = "$STR_ALIVE_OPCOM_SHIP_INF_COMMENT";
                                defaultValue = """6""";
                                typeName = "NUMBER";
                                ALiVE_showWhen[] = {{"shipStart", "is", "true"}};
                        };
                        class shipMotorised : Edit
                        {
                                property = "ALiVE_mil_opcom_shipMotorised";
                                displayName = "$STR_ALIVE_OPCOM_SHIP_MOT";
                                tooltip = "$STR_ALIVE_OPCOM_SHIP_MOT_COMMENT";
                                defaultValue = """0""";
                                typeName = "NUMBER";
                                ALiVE_showWhen[] = {{"shipStart", "is", "true"}};
                        };
                        // special forces aboard too (localjedi_ on Discord, #1277)
                        class shipSpecOps : Edit
                        {
                                property = "ALiVE_mil_opcom_shipSpecOps";
                                displayName = "$STR_ALIVE_OPCOM_SHIP_SPECOPS";
                                tooltip = "$STR_ALIVE_OPCOM_SHIP_SPECOPS_COMMENT";
                                defaultValue = """0""";
                                typeName = "NUMBER";
                                ALiVE_showWhen[] = {{"shipStart", "is", "true"}};
                        };
                        // wave size and gap (TheLogatron on Discord, 26 Oct)
                        class shipWaveSize : Edit
                        {
                                property = "ALiVE_mil_opcom_shipWaveSize";
                                displayName = "$STR_ALIVE_OPCOM_SHIP_WAVE_SIZE";
                                tooltip = "$STR_ALIVE_OPCOM_SHIP_WAVE_SIZE_COMMENT";
                                defaultValue = """2""";
                                typeName = "NUMBER";
                                ALiVE_showWhen[] = {{"shipStart", "is", "true"}};
                        };
                        class shipWaveGap : Edit
                        {
                                property = "ALiVE_mil_opcom_shipWaveGap";
                                displayName = "$STR_ALIVE_OPCOM_SHIP_WAVE_GAP";
                                tooltip = "$STR_ALIVE_OPCOM_SHIP_WAVE_GAP_COMMENT";
                                defaultValue = """200""";
                                typeName = "NUMBER";
                                ALiVE_showWhen[] = {{"shipStart", "is", "true"}};
                        };
                        class shipHoldRadius : Edit
                        {
                                property = "ALiVE_mil_opcom_shipHoldRadius";
                                displayName = "$STR_ALIVE_OPCOM_SHIP_HOLD_RADIUS";
                                tooltip = "$STR_ALIVE_OPCOM_SHIP_HOLD_RADIUS_COMMENT";
                                defaultValue = """1500""";
                                typeName = "NUMBER";
                                ALiVE_showWhen[] = {{"shipStart", "is", "true"}};
                        };
                        class shipLandBy : Combo
                        {
                                property = "ALiVE_mil_opcom_shipLandBy";
                                displayName = "$STR_ALIVE_OPCOM_SHIP_LAND_BY";
                                tooltip = "$STR_ALIVE_OPCOM_SHIP_LAND_BY_COMMENT";
                                defaultValue = """auto""";
                                class Values
                                {
                                        class Auto  { name = "$STR_ALIVE_OPT_HELICOPTERS_BOATS_WITH_NONE";  value = "auto"; };
                                        class Boats { name = "$STR_ALIVE_OPT_BOATS_HELICOPTERS_WITH_NONE"; value = "boats"; };
                                };
                                ALiVE_showWhen[] = {{"shipStart", "is", "true"}};
                        };

                        // ---- Battlefield Recon -----------------------------------
                        class HDR_INTEL : ALiVE_ModuleSubTitle { property = "ALiVE_mil_opcom_HDR_INTEL"; displayName = "$STR_ALIVE_HDR_TACTICS_BATTLEFIELD_RECON"; ALiVE_showWhen[] = {{"controltype", "is", {"invasion", "occupation", "assault", "frontline"}}}; };
                        class intelCycle : Combo
                        {
                                property = "ALiVE_mil_opcom_intelCycle";
                                displayName = "$STR_ALIVE_OPCOM_INTEL_CYCLE";
                                tooltip = "$STR_ALIVE_OPCOM_INTEL_CYCLE_COMMENT";
                                defaultValue = """false""";
                                class Values
                                {
                                        class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                };
                        };
                        class intelConfidence : Edit
                        {
                                property = "ALiVE_mil_opcom_intelConfidence";
                                displayName = "$STR_ALIVE_OPCOM_INTEL_CONFIDENCE";
                                tooltip = "$STR_ALIVE_OPCOM_INTEL_CONFIDENCE_COMMENT";
                                defaultValue = """0.5""";
                                typeName = "NUMBER";
                                ALiVE_showWhen[] = {{"intelCycle", "is", "true"}};
                        };
                        class intelTimeoutMins : Edit
                        {
                                property = "ALiVE_mil_opcom_intelTimeoutMins";
                                displayName = "$STR_ALIVE_OPCOM_INTEL_TIMEOUT";
                                tooltip = "$STR_ALIVE_OPCOM_INTEL_TIMEOUT_COMMENT";
                                defaultValue = """20""";
                                typeName = "NUMBER";
                                ALiVE_showWhen[] = {{"intelCycle", "is", "true"}};
                        };
                        class reconSpecOpsOnly : Combo
                        {
                                property = "ALiVE_mil_opcom_reconSpecOpsOnly";
                                displayName = "$STR_ALIVE_OPCOM_RECON_SF";
                                tooltip = "$STR_ALIVE_OPCOM_RECON_SF_COMMENT";
                                defaultValue = """false""";
                                class Values
                                {
                                        class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                };
                                ALiVE_showWhen[] = {{"intelCycle", "is", "true"}};
                        };
                        class playerReconTasks : Combo
                        {
                                property = "ALiVE_mil_opcom_playerReconTasks";
                                displayName = "$STR_ALIVE_OPCOM_PLAYER_RECON";
                                tooltip = "$STR_ALIVE_OPCOM_PLAYER_RECON_COMMENT";
                                defaultValue = """true""";
                                class Values
                                {
                                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                        class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                };
                        };
                        class intelMarkers : Combo
                        {
                                property = "ALiVE_mil_opcom_intelMarkers";
                                displayName = "$STR_ALIVE_OPCOM_INTEL_MARKERS";
                                tooltip = "$STR_ALIVE_OPCOM_INTEL_MARKERS_COMMENT";
                                defaultValue = """false""";
                                class Values
                                {
                                        class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                };
                                ALiVE_showWhen[] = {{"intelCycle", "is", "true"}};
                        };
                        class HDR_ASSAULT_TACTICS : ALiVE_ModuleSubTitle { property = "ALiVE_mil_opcom_HDR_ASSAULT_TACTICS"; displayName = "$STR_ALIVE_HDR_TACTICS_ASSAULT_TACTICS"; };
                        class arriveTogether : Combo
                        {
                                property = "ALiVE_mil_opcom_arriveTogether";
                                displayName = "$STR_ALIVE_OPCOM_ARRIVE_TOGETHER";
                                tooltip = "$STR_ALIVE_OPCOM_ARRIVE_TOGETHER_COMMENT";
                                defaultValue = """false""";
                                class Values
                                {
                                        class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                };
                                ALiVE_showWhen[] = {{"controltype", "not", "asymmetric"}};
                        };
                        // A. Ares on Discord, 24 Oct: one group holds the defenders, the others go round the side
                        class flanking : Combo
                        {
                                property = "ALiVE_mil_opcom_flanking";
                                displayName = "$STR_ALIVE_OPCOM_FLANKING";
                                tooltip = "$STR_ALIVE_OPCOM_FLANKING_COMMENT";
                                defaultValue = """false""";
                                class Values
                                {
                                        class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                };
                                ALiVE_showWhen[] = {{"controltype", "not", "asymmetric"}};
                        };
                        // Spicy on Discord, 24 Nov: passengers get out short of an objective and go in on foot
                        class dismount : Combo
                        {
                                property = "ALiVE_mil_opcom_dismount";
                                displayName = "$STR_ALIVE_OPCOM_DISMOUNT";
                                tooltip = "$STR_ALIVE_OPCOM_DISMOUNT_COMMENT";
                                defaultValue = """true""";
                                class Values
                                {
                                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                        class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                };
                        };
                        class HDR_OFFENSIVE_SUPPORT : ALiVE_ModuleSubTitle { property = "ALiVE_mil_opcom_HDR_OFFENSIVE_SUPPORT"; displayName = "$STR_ALIVE_HDR_TACTICS_OFFENSIVE_SUPPORT"; };
                        class prepFire : Combo
                        {
                                property = "ALiVE_mil_opcom_prepFire";
                                displayName = "$STR_ALIVE_OPCOM_PREP_FIRE";
                                tooltip = "$STR_ALIVE_OPCOM_PREP_FIRE_COMMENT";
                                defaultValue = """false""";
                                class Values
                                {
                                        class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                };
                                ALiVE_showWhen[] = {{"controltype", "not", "asymmetric"}};
                        };
                        class droneSupport : Combo
                        {
                                property = "ALiVE_mil_opcom_droneSupport";
                                displayName = "$STR_ALIVE_OPCOM_DRONE_SUPPORT";
                                tooltip = "$STR_ALIVE_OPCOM_DRONE_SUPPORT_COMMENT";
                                defaultValue = """none""";
                                class Values
                                {
                                        class None { name = "$STR_ALIVE_OPT_NONE"; value = "none"; };
                                        class Few  { name = "$STR_ALIVE_OPT_FEW";  value = "few"; };
                                        class Many { name = "$STR_ALIVE_OPT_MANY"; value = "many"; };
                                };
                        };

                        // ---- One-way strike drones (#1328, ALIVE_fnc_OPCOMstrikeDrone): needs no other module --------
                        class HDR_STRIKE_DRONES : ALiVE_ModuleSubTitle { property = "ALiVE_mil_opcom_HDR_STRIKE_DRONES"; displayName = "$STR_ALIVE_HDR_TACTICS_STRIKE_DRONES"; };
                        class strikeDrones : Combo
                        {
                                property = "ALiVE_mil_opcom_strikeDrones";
                                displayName = "$STR_ALIVE_OPCOM_STRIKEDRONES";
                                tooltip = "$STR_ALIVE_OPCOM_STRIKEDRONES_COMMENT";
                                defaultValue = """none""";
                                class Values
                                {
                                        class None { name = "$STR_ALIVE_OPCOM_STRIKEDRONES_NONE"; value = "none"; };
                                        class Few { name = "$STR_ALIVE_OPCOM_STRIKEDRONES_FEW"; value = "few"; };
                                        class Normal { name = "$STR_ALIVE_OPCOM_STRIKEDRONES_NORMAL"; value = "normal"; };
                                        class Many { name = "$STR_ALIVE_OPCOM_STRIKEDRONES_MANY"; value = "many"; };
                                };
                        };
                        class strikeDroneWhen : Combo
                        {
                                property = "ALiVE_mil_opcom_strikeDroneWhen";
                                displayName = "$STR_ALIVE_OPCOM_STRIKEDRONEWHEN";
                                tooltip = "$STR_ALIVE_OPCOM_STRIKEDRONEWHEN_COMMENT";
                                defaultValue = """own""";
                                class Values
                                {
                                        class Own { name = "$STR_ALIVE_OPCOM_STRIKEDRONEWHEN_OWN"; value = "own"; };
                                        class Artillery { name = "$STR_ALIVE_OPCOM_STRIKEDRONEWHEN_ARTILLERY"; value = "artillery"; };
                                        class Attack { name = "$STR_ALIVE_OPCOM_STRIKEDRONEWHEN_ATTACK"; value = "attack"; };
                                        class All { name = "$STR_ALIVE_OPCOM_STRIKEDRONEWHEN_ALL"; value = "all"; };
                                };
                                ALiVE_showWhen[] = {{"strikeDrones", "not", "none"}};
                        };
                        class strikeDroneTargets : Combo
                        {
                                property = "ALiVE_mil_opcom_strikeDroneTargets";
                                displayName = "$STR_ALIVE_OPCOM_STRIKEDRONETARGETS";
                                tooltip = "$STR_ALIVE_OPCOM_STRIKEDRONETARGETS_COMMENT";
                                defaultValue = """troops""";
                                class Values
                                {
                                        class Troops { name = "$STR_ALIVE_OPCOM_STRIKEDRONETARGETS_TROOPS"; value = "troops"; };
                                        class Buildings { name = "$STR_ALIVE_OPCOM_STRIKEDRONETARGETS_BUILDINGS"; value = "buildings"; };
                                        class Both { name = "$STR_ALIVE_OPCOM_STRIKEDRONETARGETS_BOTH"; value = "both"; };
                                };
                                ALiVE_showWhen[] = {{"strikeDrones", "not", "none"}};
                        };
                        class strikeDroneClass : Edit
                        {
                                property = "ALiVE_mil_opcom_strikeDroneClass";
                                displayName = "$STR_ALIVE_OPCOM_STRIKEDRONECLASS";
                                tooltip = "$STR_ALIVE_OPCOM_STRIKEDRONECLASS_COMMENT";
                                defaultValue = """""";
                                ALiVE_showWhen[] = {{"strikeDrones", "not", "none"}};
                        };
                        class strikeDroneStock : Edit
                        {
                                property = "ALiVE_mil_opcom_strikeDroneStock";
                                displayName = "$STR_ALIVE_OPCOM_STRIKEDRONESTOCK";
                                tooltip = "$STR_ALIVE_OPCOM_STRIKEDRONESTOCK_COMMENT";
                                defaultValue = """12""";
                                typeName = "NUMBER";
                                ALiVE_showWhen[] = {{"strikeDrones", "not", "none"}};
                        };
                        class strikeDroneWait : Edit
                        {
                                property = "ALiVE_mil_opcom_strikeDroneWait";
                                displayName = "$STR_ALIVE_OPCOM_STRIKEDRONEWAIT";
                                tooltip = "$STR_ALIVE_OPCOM_STRIKEDRONEWAIT_COMMENT";
                                defaultValue = """""";
                                ALiVE_showWhen[] = {{"strikeDrones", "not", "none"}};
                        };
                        class strikeDroneFrom : Edit
                        {
                                property = "ALiVE_mil_opcom_strikeDroneFrom";
                                displayName = "$STR_ALIVE_OPCOM_STRIKEDRONEFROM";
                                tooltip = "$STR_ALIVE_OPCOM_STRIKEDRONEFROM_COMMENT";
                                defaultValue = """""";
                                ALiVE_showWhen[] = {{"strikeDrones", "not", "none"}};
                        };
                        class strikeDroneBlacklist : Edit
                        {
                                property = "ALiVE_mil_opcom_strikeDroneBlacklist";
                                displayName = "$STR_ALIVE_OPCOM_STRIKEDRONEBLACKLIST";
                                tooltip = "$STR_ALIVE_OPCOM_STRIKEDRONEBLACKLIST_COMMENT";
                                defaultValue = """""";
                                ALiVE_showWhen[] = {{"strikeDrones", "not", "none"}};
                        };

                        // ---- Defensive Posture -------------------------------------------
                        class HDR_HOLD : ALiVE_ModuleSubTitle { property = "ALiVE_mil_opcom_HDR_HOLD"; displayName = "$STR_ALIVE_HDR_TACTICS_DEFENSIVE_POSTURE"; };
                        class preparedDefences : Combo
                        {
                                property = "ALiVE_mil_opcom_preparedDefences";
                                displayName = "$STR_ALIVE_OPCOM_PREPARED_DEFENCES";
                                tooltip = "$STR_ALIVE_OPCOM_PREPARED_DEFENCES_COMMENT";
                                defaultValue = """none""";
                                class Values
                                {
                                        class None { name = "$STR_ALIVE_OPT_NONE"; value = "none"; };
                                        class Few  { name = "$STR_ALIVE_OPT_FEW";  value = "few"; };
                                        class Many { name = "$STR_ALIVE_OPT_MANY"; value = "many"; };
                                };
                                ALiVE_showWhen[] = {{"controltype", "not", "asymmetric"}};
                        };
                        class frontlineMinefields : Combo
                        {
                                property = "ALiVE_mil_opcom_frontlineMinefields";
                                displayName = "$STR_ALIVE_OPCOM_FRONTLINE_MINEFIELDS";
                                tooltip = "$STR_ALIVE_OPCOM_FRONTLINE_MINEFIELDS_COMMENT";
                                defaultValue = """none""";
                                class Values
                                {
                                        class None { name = "$STR_ALIVE_OPT_NONE"; value = "none"; };
                                        class Few  { name = "$STR_ALIVE_OPT_FEW";  value = "few"; };
                                        class Many { name = "$STR_ALIVE_OPT_MANY"; value = "many"; };
                                };
                                ALiVE_showWhen[] = {{"controltype", "not", "asymmetric"}};
                        };
                        class securityPatrols : Combo
                        {
                                property = "ALiVE_mil_opcom_securityPatrols";
                                displayName = "$STR_ALIVE_OPCOM_SECURITY_PATROLS";
                                tooltip = "$STR_ALIVE_OPCOM_SECURITY_PATROLS_COMMENT";
                                defaultValue = """none""";
                                class Values
                                {
                                        class None { name = "$STR_ALIVE_OPT_NONE"; value = "none"; };
                                        class Few  { name = "$STR_ALIVE_OPT_FEW";  value = "few"; };
                                        class Some { name = "$STR_ALIVE_OPT_SOME"; value = "some"; };
                                        class Many { name = "$STR_ALIVE_OPT_MANY"; value = "many"; };
                                };
                                ALiVE_showWhen[] = {{"controltype", "not", "dugin"}};
                                ALiVE_showStyle = "dim";
                        };
                        // Security Patrols mode (#1092): a second mode where patrols walk the coldest ground of the commander's territory
                        class securityPatrolMode : Combo
                        {
                                property = "ALiVE_mil_opcom_securityPatrolMode";
                                displayName = "$STR_ALIVE_OPCOM_SECURITY_PATROL_MODE";
                                tooltip = "$STR_ALIVE_OPCOM_SECURITY_PATROL_MODE_COMMENT";
                                defaultValue = """objectives""";
                                class Values
                                {
                                        class Objectives { name = "$STR_ALIVE_OPT_OBJECTIVES"; value = "objectives"; };
                                        class Coverage { name = "$STR_ALIVE_OPT_COVERAGE"; value = "coverage"; };
                                };
                                ALiVE_showWhen[] = {{"securityPatrols", "not", "none"}};
                        };
                        // how far a patrol goes from its home objective, in either mode; the territory in Coverage reaches the same distance
                        class securityPatrolReach : Edit
                        {
                                property = "ALiVE_mil_opcom_securityPatrolReach";
                                displayName = "$STR_ALIVE_OPCOM_SECURITY_PATROL_REACH";
                                tooltip = "$STR_ALIVE_OPCOM_SECURITY_PATROL_REACH_COMMENT";
                                defaultValue = """3000""";
                                typeName = "NUMBER";
                                ALiVE_showWhen[] = {{"securityPatrols", "not", "none"}};
                        };
                        // ---- Readiness and reserves for placement areas (#1155) ------------
                        // what a placement module synced to this commander uses when its own setting is left blank or at Default
                        // (ALIVE_fnc_OPCOMPlacementDefault); a placement module's own value wins
                        class HDR_PLACEMENT_RESERVE : ALiVE_ModuleSubTitle { property = "ALiVE_mil_opcom_HDR_PLACEMENT_RESERVE"; displayName = "$STR_ALIVE_HDR_TACTICS_READINESS_AND_RESERVES"; };
                        class readinessLevelDefault : Edit { property = "ALiVE_mil_opcom_readinessLevelDefault"; displayName = "$STR_ALIVE_MP_READINESS_LEVEL"; tooltip = "$STR_ALIVE_OPCOM_PD_READINESS_LEVEL_COMMENT"; defaultValue = """"""; };
                        class activePatrolPercentDefault : Edit { property = "ALiVE_mil_opcom_activePatrolPercentDefault"; displayName = "$STR_ALIVE_MP_ACTIVE_PATROL_PERCENT"; tooltip = "$STR_ALIVE_OPCOM_PD_ACTIVE_PATROL_PERCENT_COMMENT"; defaultValue = """"""; };
                        class reserveEmptyVehicleLockedDefault : Combo
                        {
                                property = "ALiVE_mil_opcom_reserveEmptyVehicleLockedDefault"; displayName = "$STR_ALIVE_MP_RESERVE_EMPTY_VEHICLE_LOCKED"; tooltip = "$STR_ALIVE_OPCOM_PD_RESERVE_EMPTY_VEHICLE_LOCKED_COMMENT"; defaultValue = """""";
                                class Values { class DEFAULT{name="$STR_ALIVE_OPT_DEFAULT";value="";default=1;}; class YES{name="$STR_ALIVE_OPT_YES";value="1";}; class NO{name="$STR_ALIVE_OPT_NO";value="0";}; };
                        };
                        class reserveActivationThresholdDefault : Edit { property = "ALiVE_mil_opcom_reserveActivationThresholdDefault"; displayName = "$STR_ALIVE_MP_RESERVE_ACTIVATION_THRESHOLD"; tooltip = "$STR_ALIVE_OPCOM_PD_RESERVE_ACTIVATION_THRESHOLD_COMMENT"; defaultValue = """"""; };
                        class reserveActivationCooldownDefault : Edit { property = "ALiVE_mil_opcom_reserveActivationCooldownDefault"; displayName = "$STR_ALIVE_MP_RESERVE_ACTIVATION_COOLDOWN"; tooltip = "$STR_ALIVE_OPCOM_PD_RESERVE_ACTIVATION_COOLDOWN_COMMENT"; defaultValue = """"""; };
                        class reserveEngagementMultiplierDefault : Combo
                        {
                                property = "ALiVE_mil_opcom_reserveEngagementMultiplierDefault"; displayName = "$STR_ALIVE_MP_RESERVE_ENGAGEMENT_MULTIPLIER"; tooltip = "$STR_ALIVE_OPCOM_PD_RESERVE_ENGAGEMENT_MULTIPLIER_COMMENT"; defaultValue = """""";
                                class Values { class DEFAULT{name="$STR_ALIVE_OPT_DEFAULT";value="";default=1;}; class CLOSE{name="$STR_ALIVE_OPT_1_5X_CLUSTER";value="1.5";}; class NEAR{name="$STR_ALIVE_OPT_2X_CLUSTER";value="2";}; class STANDARD{name="$STR_ALIVE_OPT_3X_CLUSTER";value="3";}; class FAR{name="$STR_ALIVE_OPT_4X_CLUSTER";value="4";}; class WIDE{name="$STR_ALIVE_OPT_6X_CLUSTER";value="6";}; };
                        };
                        class reserveLockClearedBuildingsDefault : Combo
                        {
                                property = "ALiVE_mil_opcom_reserveLockClearedBuildingsDefault"; displayName = "$STR_ALIVE_MP_RESERVE_LOCK_CLEARED_BUILDINGS"; tooltip = "$STR_ALIVE_OPCOM_PD_RESERVE_LOCK_CLEARED_BUILDINGS_COMMENT"; defaultValue = """""";
                                class Values { class DEFAULT{name="$STR_ALIVE_OPT_DEFAULT";value="";default=1;}; class YES{name="$STR_ALIVE_OPT_YES";value="1";}; class NO{name="$STR_ALIVE_OPT_NO";value="0";}; };
                        };
                        class reserveOrphanCrewBehaviourDefault : Combo
                        {
                                property = "ALiVE_mil_opcom_reserveOrphanCrewBehaviourDefault"; displayName = "$STR_ALIVE_MP_RESERVE_ORPHAN_CREW_BEHAVIOUR"; tooltip = "$STR_ALIVE_OPCOM_PD_RESERVE_ORPHAN_CREW_BEHAVIOUR_COMMENT"; defaultValue = """""";
                                class Values { class DEFAULT{name="$STR_ALIVE_OPT_DEFAULT";value="";default=1;}; class INFANTRY{name="$STR_ALIVE_OPT_SPAWN_AS_INFANTRY";value="SpawnAsInfantry";}; class DROP{name="$STR_ALIVE_OPT_DROP_SILENTLY";value="Drop";}; };
                        };
                        // Stage Forward (#1236): spare groups at the rear move up to the objectives nearest the front
                        class stageForward : Combo
                        {
                                property = "ALiVE_mil_opcom_stageForward";
                                displayName = "$STR_ALIVE_OPCOM_STAGE_FORWARD";
                                tooltip = "$STR_ALIVE_OPCOM_STAGE_FORWARD_COMMENT";
                                defaultValue = """false""";
                                class Values
                                {
                                        class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                };
                                ALiVE_showWhen[] = {{"controltype", "is", {"invasion", "occupation", "assault"}}};
                        };
                        class HDR_TACTICAL_REINFORCE : ALiVE_ModuleSubTitle { property = "ALiVE_mil_opcom_HDR_TACTICAL_REINFORCE"; displayName = "$STR_ALIVE_HDR_TACTICS_REINFORCEMENTS"; };
                        // Tactical Reinforcement Requests (A. Ares on Discord, 26 Oct): a group losing a fight asks for the nearest free group
                        class callForHelp : Combo
                        {
                                property = "ALiVE_mil_opcom_callForHelp";
                                displayName = "$STR_ALIVE_OPCOM_CALL_FOR_HELP";
                                tooltip = "$STR_ALIVE_OPCOM_CALL_FOR_HELP_COMMENT";
                                defaultValue = """false""";
                                class Values
                                {
                                        class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                };
                                ALiVE_showWhen[] = {{"controltype", "not", "asymmetric"}};
                        };
                        // Calls Need A Radio (#1189, AshTrayBY): only a group with a working radio is heard by the commander
                        class radioCalls : Combo
                        {
                                property = "ALiVE_mil_opcom_radioCalls";
                                displayName = "$STR_ALIVE_OPCOM_RADIO_CALLS";
                                tooltip = "$STR_ALIVE_OPCOM_RADIO_CALLS_COMMENT";
                                defaultValue = """NO""";
                                class Values
                                {
                                        class No  { name = "$STR_ALIVE_OPT_NO";  value = "NO"; };
                                        class Any { name = "$STR_ALIVE_OPT_ANY_RADIO"; value = "ANY"; };
                                        class LR  { name = "$STR_ALIVE_OPT_LONG_RANGE_RADIO_ONLY"; value = "LR"; };
                                };
                        };
                        class radioCustom : Edit
                        {
                                property = "ALiVE_mil_opcom_radioCustom";
                                displayName = "$STR_ALIVE_OPCOM_RADIO_CUSTOM";
                                tooltip = "$STR_ALIVE_OPCOM_RADIO_CUSTOM_COMMENT";
                                defaultValue = """""";
                                ALiVE_showWhen[] = {{"radioCalls", "not", "NO"}};
                        };
                        // Players' Sightings (Jman, 7 Dec): what players' groups know of the enemy reaches the commander
                        class playerSightings : Combo
                        {
                                property = "ALiVE_mil_opcom_playerSightings";
                                displayName = "$STR_ALIVE_OPCOM_PLAYER_SIGHTINGS";
                                tooltip = "$STR_ALIVE_OPCOM_PLAYER_SIGHTINGS_COMMENT";
                                defaultValue = """true""";
                                class Values
                                {
                                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                        class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                };
                        };
                        // Reconstitute Groups (ashtray_by on Discord, 13 Nov): a worn-out group hands its place to a fresh one
                        class relieveWorn : Combo
                        {
                                property = "ALiVE_mil_opcom_relieveWorn";
                                displayName = "$STR_ALIVE_OPCOM_RELIEVE_WORN";
                                tooltip = "$STR_ALIVE_OPCOM_RELIEVE_WORN_COMMENT";
                                defaultValue = """true""";
                                class Values
                                {
                                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                        class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                };
                                ALiVE_showWhen[] = {{"controltype", "not", "asymmetric"}};
                        };
                        // Rescue Downed Air Crews (Spicy on Discord, #1159): a motorised group fetches its own side's downed crews
                        class rescueAirCrews : Combo
                        {
                                property = "ALiVE_mil_opcom_rescueAirCrews";
                                displayName = "$STR_ALIVE_OPCOM_RESCUE_AIR_CREWS";
                                tooltip = "$STR_ALIVE_OPCOM_RESCUE_AIR_CREWS_COMMENT";
                                defaultValue = """false""";
                                class Values
                                {
                                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                        class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                };
                                ALiVE_showWhen[] = {{"controltype", "not", "asymmetric"}};
                        };

                        // ---- Reinforcements: any commander but an Asymmetric one ---------
                        class HDR_REINFORCE : ALiVE_ModuleSubTitle { property = "ALiVE_mil_opcom_HDR_REINFORCE"; displayName = "$STR_ALIVE_HDR_TACTICS_CASUALTY_REPLACEMENTS"; ALiVE_showWhen[] = {{"controltype", "not", "asymmetric"}}; };
                        // Moved to Military Logistics (#1155): kept hidden so a value saved in an older mission is still set on
                        // the logic, and the commander falls back to it when its Mil Log leaves the setting at its default
                        class reinforcements : ALiVE_MovedAttribute
                        {
                                property     = "ALiVE_mil_opcom_reinforcements";
                                typeName     = "STRING";
                                expression   = "_this setVariable ['reinforcements', _value];";
                                defaultValue = """0.75""";
                        };
                        class reinforcementsTyped : ALiVE_MovedAttribute
                        {
                                property     = "ALiVE_mil_opcom_reinforcementsTyped";
                                typeName     = "STRING";
                                expression   = "_this setVariable ['reinforcementsTyped', _value];";
                                defaultValue = """""";
                        };
                        class reinforceMatchEnemy : ALiVE_MovedAttribute
                        {
                                property     = "ALiVE_mil_opcom_reinforceMatchEnemy";
                                typeName     = "STRING";
                                expression   = "_this setVariable ['reinforceMatchEnemy', _value];";
                                defaultValue = """false""";
                        };
                        class HDR_REPORTING : ALiVE_ModuleSubTitle { property = "ALiVE_mil_opcom_HDR_REPORTING"; displayName = "$STR_ALIVE_HDR_INTEL_REPORTING"; };
                        class intelchance : Combo
                        {
                                property = "ALiVE_mil_opcom_intelchance";
                                displayName = "$STR_ALIVE_OPCOM_INTELCHANCE";
                                tooltip = "$STR_ALIVE_OPCOM_INTELCHANCE_COMMENT";
                                defaultValue = """0""";
                                class Values
                                {
                                    class none { name = "$STR_ALIVE_OPT_NONE"; value = 0; default = 1; };
                                    class seldom { name = "$STR_ALIVE_OPT_SELDOM"; value = 5; };
                                    class often { name = "$STR_ALIVE_OPT_OFTEN"; value = 10; };
                                };
                        };
                        // a chance of their own for HVTs and group leaders, as a percentage (#1229); blank = the same as everyone
                        class intelChanceLeaders : Edit { property = "ALiVE_mil_opcom_intelChanceLeaders"; displayName = "$STR_ALIVE_OPCOM_INTELCHANCE_LEADERS"; tooltip = "$STR_ALIVE_OPCOM_INTELCHANCE_LEADERS_COMMENT"; defaultValue = """"""; };
                        // Report Mission Critical Events (TheLogatron on Discord, 18 Nov): a few moments told to the commander's side over the HQ radio
                        class keyMoments : Combo
                        {
                                property = "ALiVE_mil_opcom_keyMoments";
                                displayName = "$STR_ALIVE_OPCOM_KEY_MOMENTS";
                                tooltip = "$STR_ALIVE_OPCOM_KEY_MOMENTS_COMMENT";
                                defaultValue = """false""";
                                class Values
                                {
                                        class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                };
                        };
                        // Force Report (Jman, 27 Nov): the commander's own strength and reinforcement pool told to its side every so often
                        class forceReport : Combo
                        {
                                property = "ALiVE_mil_opcom_forceReport";
                                displayName = "$STR_ALIVE_OPCOM_FORCE_REPORT";
                                tooltip = "$STR_ALIVE_OPCOM_FORCE_REPORT_COMMENT";
                                defaultValue = """0""";
                                class Values
                                {
                                        class Off     { name = "$STR_ALIVE_OPT_OFF";              value = "0"; };
                                        class Every15 { name = "$STR_ALIVE_OPT_EVERY_15_MINUTES"; value = "15"; };
                                        class Every30 { name = "$STR_ALIVE_OPT_EVERY_30_MINUTES"; value = "30"; };
                                        class Every60 { name = "$STR_ALIVE_OPT_EVERY_60_MINUTES"; value = "60"; };
                                };
                        };

                        // ---- Preparation Tasks -------------------------------------------
                        class HDR_PLAYER_TASKS : ALiVE_ModuleSubTitle { property = "ALiVE_mil_opcom_HDR_PLAYER_TASKS"; displayName = "$STR_ALIVE_HDR_PREPARATION_TASKS"; ALiVE_showWhen[] = {{"controltype", "is", {"invasion", "occupation", "assault", "frontline"}}}; };
                        class prepTasks : Combo
                        {
                                property = "ALiVE_mil_opcom_prepTasks";
                                displayName = "$STR_ALIVE_OPCOM_PREP";
                                tooltip = "$STR_ALIVE_OPCOM_PREP_COMMENT";
                                defaultValue = """false""";
                                class Values
                                {
                                        class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                };
                        };
                        class prepTimeoutMins : Edit
                        {
                                property = "ALiVE_mil_opcom_prepTimeoutMins";
                                displayName = "$STR_ALIVE_OPCOM_PREP_TIMEOUT";
                                tooltip = "$STR_ALIVE_OPCOM_PREP_TIMEOUT_COMMENT";
                                defaultValue = """15""";
                                typeName = "NUMBER";
                                ALiVE_showWhen[] = {{"prepTasks", "is", "true"}};
                        };
                        class prepOften : Combo
                        {
                                property = "ALiVE_mil_opcom_prepOften";
                                displayName = "$STR_ALIVE_OPCOM_PREP_OFTEN";
                                tooltip = "$STR_ALIVE_OPCOM_PREP_OFTEN_COMMENT";
                                defaultValue = """all""";
                                class Values
                                {
                                        class All  { name = "$STR_ALIVE_OPT_EVERY_ATTACK"; value = "all"; };
                                        class Many { name = "$STR_ALIVE_OPT_MANY_ATTACKS_2_IN_3"; value = "many"; };
                                        class Few  { name = "$STR_ALIVE_OPT_A_FEW_ATTACKS_1_IN_3"; value = "few"; };
                                };
                                ALiVE_showWhen[] = {{"prepTasks", "is", "true"}};
                        };
                        class prepChoice : Combo
                        {
                                property = "ALiVE_mil_opcom_prepChoice";
                                displayName = "$STR_ALIVE_OPCOM_PREP_CHOICE";
                                tooltip = "$STR_ALIVE_OPCOM_PREP_CHOICE_COMMENT";
                                defaultValue = """false""";
                                class Values
                                {
                                        class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                };
                                ALiVE_showWhen[] = {{"prepTasks", "is", "true"}};
                        };
                        class prepPlayerTiming : Combo
                        {
                                property = "ALiVE_mil_opcom_prepPlayerTiming";
                                displayName = "$STR_ALIVE_OPCOM_PREP_PLAYER_TIMING";
                                tooltip = "$STR_ALIVE_OPCOM_PREP_PLAYER_TIMING_COMMENT";
                                defaultValue = """false""";
                                class Values
                                {
                                        class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                };
                                ALiVE_showWhen[] = {{"prepTasks", "is", "true"}};
                        };
                        class prepMoreTimeMins : Edit
                        {
                                property = "ALiVE_mil_opcom_prepMoreTimeMins";
                                displayName = "$STR_ALIVE_OPCOM_PREP_MORE_TIME";
                                tooltip = "$STR_ALIVE_OPCOM_PREP_MORE_TIME_COMMENT";
                                defaultValue = """10""";
                                typeName = "NUMBER";
                                ALiVE_showWhen[] = {{"prepTasks", "is", "true"}, {"prepPlayerTiming", "is", "true"}};
                        };
                        class opTasksMin : Edit
                        {
                                property = "ALiVE_mil_opcom_opTasksMin";
                                displayName = "$STR_ALIVE_OPCOM_OP_TASKS_MIN";
                                tooltip = "$STR_ALIVE_OPCOM_OP_TASKS_MIN_COMMENT";
                                defaultValue = """0""";
                                typeName = "NUMBER";
                                ALiVE_showWhenAny[] = {{"prepTasks", "is", "true"}, {"occPauseMins", ">", 0}};
                        };
                        class opTasksMax : Edit
                        {
                                property = "ALiVE_mil_opcom_opTasksMax";
                                displayName = "$STR_ALIVE_OPCOM_OP_TASKS_MAX";
                                tooltip = "$STR_ALIVE_OPCOM_OP_TASKS_MAX_COMMENT";
                                defaultValue = """0""";
                                typeName = "NUMBER";
                                ALiVE_showWhenAny[] = {{"prepTasks", "is", "true"}, {"occPauseMins", ">", 0}};
                        };
                        class opTasksKnownOnly : Combo
                        {
                                property = "ALiVE_mil_opcom_opTasksKnownOnly";
                                displayName = "$STR_ALIVE_OPCOM_OP_TASKS_KNOWN";
                                tooltip = "$STR_ALIVE_OPCOM_OP_TASKS_KNOWN_COMMENT";
                                defaultValue = """false""";
                                class Values
                                {
                                        class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                };
                                ALiVE_showWhenAny[] = {{"prepTasks", "is", "true"}, {"occPauseMins", ">", 0}};
                        };

                        // ---- High Value Target -------------------------------------------
                        class HDR_HVT : ALiVE_ModuleSubTitle { property = "ALiVE_mil_opcom_HDR_HVT"; displayName = "$STR_ALIVE_HDR_HIGH_VALUE_TARGET"; };
                        class hvt : Combo
                        {
                                property = "ALiVE_mil_opcom_hvt";
                                displayName = "$STR_ALIVE_OPCOM_HVT";
                                tooltip = "$STR_ALIVE_OPCOM_HVT_COMMENT";
                                defaultValue = """0""";
                                class Values
                                {
                                    class none { name = "$STR_ALIVE_OPCOM_HVT_NONE"; value = 0; default = 1; };
                                    class short { name = "$STR_ALIVE_OPCOM_HVT_10"; value = 600; };
                                    class medium { name = "$STR_ALIVE_OPCOM_HVT_20"; value = 1200; };
                                    class long { name = "$STR_ALIVE_OPCOM_HVT_30"; value = 1800; };
                                    class forever { name = "$STR_ALIVE_OPCOM_HVT_FOREVER"; value = -1; };
                                    class typed { name = "$STR_ALIVE_OPCOM_HVT_TYPED"; value = -2; };
                                };
                        };
                        class hvtPauseMins : Edit
                        {
                                property = "ALiVE_mil_opcom_hvtPauseMins";
                                displayName = "$STR_ALIVE_OPCOM_HVT_PAUSE";
                                tooltip = "$STR_ALIVE_OPCOM_HVT_PAUSE_COMMENT";
                                defaultValue = """15""";
                                typeName = "NUMBER";
                                ALiVE_showWhen[] = {{"hvt", "is", -2}};
                        };
                        class hvtRespawn : Combo
                        {
                                property = "ALiVE_mil_opcom_hvtRespawn";
                                displayName = "$STR_ALIVE_OPCOM_HVT_RESPAWN";
                                tooltip = "$STR_ALIVE_OPCOM_HVT_RESPAWN_COMMENT";
                                defaultValue = """false""";
                                class Values
                                {
                                        class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                };
                                ALiVE_showWhen[] = {{"hvt", "is", {600, 1200, 1800, -2}}};
                        };
                        class hvtClass
                        {
                                control = "ALiVE_HVTClassChoice";
                                typeName = "STRING";
                                expression = "_this setVariable ['hvtClass', _value];";
                                property = "ALiVE_mil_opcom_hvtClass";
                                displayName = "$STR_ALIVE_OPCOM_HVT_CLASS";
                                tooltip = "$STR_ALIVE_OPCOM_HVT_CLASS_COMMENT";
                                defaultValue = """""";
                                ALiVE_showWhen[] = {{"hvt", "not", 0}};
                        };
                        class hvtGuards
                        {
                                control = "ALiVE_HVTGuardsChoice";
                                typeName = "STRING";
                                expression = "_this setVariable ['hvtGuards', _value];";
                                property = "ALiVE_mil_opcom_hvtGuards";
                                displayName = "$STR_ALIVE_OPCOM_HVT_GUARDS";
                                tooltip = "$STR_ALIVE_OPCOM_HVT_GUARDS_COMMENT";
                                defaultValue = """""";
                                ALiVE_showWhen[] = {{"hvt", "not", 0}};
                        };
                        class hvtName : Edit
                        {
                                property = "ALiVE_mil_opcom_hvtName";
                                displayName = "$STR_ALIVE_OPCOM_HVT_NAME";
                                tooltip = "$STR_ALIVE_OPCOM_HVT_NAME_COMMENT";
                                defaultValue = """""";
                                ALiVE_showWhen[] = {{"hvt", "not", 0}};
                        };
                        class hvtKilledText : Edit
                        {
                                property = "ALiVE_mil_opcom_hvtKilledText";
                                displayName = "$STR_ALIVE_OPCOM_HVT_KILLED_TEXT";
                                tooltip = "$STR_ALIVE_OPCOM_HVT_KILLED_TEXT_COMMENT";
                                defaultValue = """""";
                                ALiVE_showWhen[] = {{"hvt", "not", 0}};
                        };
                        class hvtKilledOwnText : Edit
                        {
                                property = "ALiVE_mil_opcom_hvtKilledOwnText";
                                displayName = "$STR_ALIVE_OPCOM_HVT_KILLED_OWN_TEXT";
                                tooltip = "$STR_ALIVE_OPCOM_HVT_KILLED_OWN_TEXT_COMMENT";
                                defaultValue = """""";
                                ALiVE_showWhen[] = {{"hvt", "not", 0}};
                        };

                        // ---- Task Overrides: read at the start for any Commander Strategy
                        class TSK_OVR : ALiVE_ModuleSubTitle { property = "ALiVE_mil_opcom_TSK_OVR"; displayName = "$STR_ALIVE_HDR_TASK_OVERRIDES"; };
                        class taskProfileCountOverrides : Edit
                        {
                                property = "ALiVE_mil_opcom_taskProfileCountOverrides";
                                displayName = "$STR_ALIVE_OPCOM_TASK_PROFILE_COUNT_OVERRIDES";
                                tooltip = "$STR_ALIVE_OPCOM_TASK_PROFILE_COUNT_OVERRIDES_COMMENT";
                                defaultValue = """""";
                        };
                        class taskProfileTypeOverrides : Edit
                        {
                                property = "ALiVE_mil_opcom_taskProfileTypeOverrides";
                                displayName = "$STR_ALIVE_OPCOM_TASK_PROFILE_TYPE_OVERRIDES";
                                tooltip = "$STR_ALIVE_OPCOM_TASK_PROFILE_TYPE_OVERRIDES_COMMENT";
                                defaultValue = """""";
                        };

                        // ---- Asymmetric: every section below is for an Asymmetric commander only ----
                        class ASYM_SET : ALiVE_ModuleSubTitle { property = "ALiVE_mil_opcom_ASYM_SET"; displayName = "$STR_ALIVE_HDR_INSURGENCY_SETTINGS"; ALiVE_showWhen[] = {{"controltype", "is", "asymmetric"}}; };
                        class asym_occupation : Combo
                        {
                                property = "ALiVE_mil_opcom_asym_occupation";
                                displayName = "$STR_ALIVE_OPCOM_OCCUPATION";
                                tooltip = "$STR_ALIVE_OPCOM_OCCUPATION_COMMENT";
                                defaultValue = """-100""";
                                class Values
                                {
                                    class unused { name = "$STR_ALIVE_OPT_UNUSED"; value = -100; default = 1; };
                                    class low { name = "$STR_ALIVE_OPT_LOW"; value = 25; };
                                    class medium { name = "$STR_ALIVE_OPT_MEDIUM"; value = 50; };
                                    class high { name = "$STR_ALIVE_OPT_HIGH"; value = 75; };
                                    class extreme { name = "$STR_ALIVE_OPT_EXTREME"; value = 100; };
                                };
                        };
                        class asymInstallations
                        {
                                property = "ALiVE_mil_opcom_asymInstallations";
                                displayName = "$STR_ALIVE_OPCOM_INSTYPES";
                                tooltip = "$STR_ALIVE_OPCOM_INSTYPES_COMMENT";
                                control = "ALiVE_InsTypesChoice";
                                typeName = "STRING";
                                expression = "_this setVariable ['asymInstallations', _value];";
                                defaultValue = """factory,depot,recruit,ied,suicide,sabotage,ambush,roadblocks""";
                        };
                        class roadblocks : Combo
                        {
                                property = "ALiVE_mil_opcom_roadblocks";
                                displayName = "$STR_ALIVE_OPCOM_ROADBLOCKS";
                                tooltip = "$STR_ALIVE_OPCOM_ROADBLOCKS_COMMENT";
                                defaultValue = """1""";
                                class Values
                                {
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = 1; default = 1; };
                                    class No { name = "$STR_ALIVE_OPT_NO"; value = 0; };
                                };
                                ALiVE_showWhen[] = {{"asymInstallations", "has", "roadblocks"}};
                        };
                        // static weapons beside the roadblocks this commander sets up, as Civilian Placement has for its own (#1288)
                        class asym_roadblockStatics : Combo
                        {
                                property = "ALiVE_mil_opcom_asym_roadblockStatics";
                                displayName = "$STR_ALIVE_CP_ROADBLOCK_STATIC_WEAPONS";
                                tooltip = "$STR_ALIVE_CP_ROADBLOCK_STATIC_WEAPONS_COMMENT";
                                typeName = "STRING";
                                expression = "_this setVariable ['asym_roadblockStatics', _value];";
                                defaultValue = """0""";
                                class Values
                                {
                                    class None { name = "$STR_ALIVE_OPT_NONE"; value = "0"; default = 1; };
                                    class One { name = "1"; value = "1"; };
                                    class Two { name = "2"; value = "2"; };
                                };
                                ALiVE_showWhen[] = {{"asymInstallations", "has", "roadblocks"}};
                        };
                        class asym_roadblockStaticFallback : Combo
                        {
                                property = "ALiVE_mil_opcom_asym_roadblockStaticFallback";
                                displayName = "$STR_ALIVE_CP_ROADBLOCK_STATIC_FALLBACK";
                                tooltip = "$STR_ALIVE_CP_ROADBLOCK_STATIC_FALLBACK_COMMENT";
                                typeName = "STRING";
                                expression = "_this setVariable ['asym_roadblockStaticFallback', _value];";
                                defaultValue = """false""";
                                class Values
                                {
                                    class No { name = "$STR_ALIVE_OPT_NO"; value = "false"; default = 1; };
                                    class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                };
                                ALiVE_showWhen[] = {{"asymInstallations", "has", "roadblocks"}, {"asym_roadblockStatics", ">", 0}};
                        };
                        class drugLabs : Combo
                        {
                                property = "ALiVE_mil_opcom_drugLabs";
                                displayName = "$STR_ALIVE_OPCOM_DRUGLABS";
                                tooltip = "$STR_ALIVE_OPCOM_DRUGLABS_COMMENT";
                                typeName = "STRING";
                                expression = "_this setVariable ['drugLabs', _value];";
                                defaultValue = """false""";
                                class Values
                                {
                                        class No { name = "$STR_ALIVE_OPT_NO"; value = "false"; };
                                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                };
                                ALiVE_showWhen[] = {{"asymInstallations", "has", "factory"}};
                        };
                        class drugSmugglers : Combo
                        {
                                property = "ALiVE_mil_opcom_drugSmugglers";
                                displayName = "$STR_ALIVE_OPCOM_DRUGSMUGGLERS";
                                tooltip = "$STR_ALIVE_OPCOM_DRUGSMUGGLERS_COMMENT";
                                typeName = "STRING";
                                expression = "_this setVariable ['drugSmugglers', _value];";
                                defaultValue = """true""";
                                class Values
                                {
                                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                        class No { name = "$STR_ALIVE_OPT_NO"; value = "false"; };
                                };
                                ALiVE_showWhen[] = {{"drugLabs", "is", "true"}};
                        };
                        class asym_friendlyDisableInstallations : Combo
                        {
                                property = "ALiVE_mil_opcom_asym_friendlyDisableInstallations";
                                displayName = "$STR_ALIVE_OPCOM_ASYM_FRIENDLY_DISABLE";
                                tooltip = "$STR_ALIVE_OPCOM_ASYM_FRIENDLY_DISABLE_COMMENT";
                                typeName = "STRING";
                                defaultValue = """proximity""";
                                class Values
                                {
                                    class off       { name = "$STR_ALIVE_OPCOM_ASYM_FRIENDLY_DISABLE_OFF";       value = "off"; };
                                    class proximity { name = "$STR_ALIVE_OPCOM_ASYM_FRIENDLY_DISABLE_PROXIMITY"; value = "proximity"; default = 1; };
                                    class capture   { name = "$STR_ALIVE_OPCOM_ASYM_FRIENDLY_DISABLE_CAPTURE";   value = "capture"; };
                                    class both      { name = "$STR_ALIVE_OPCOM_ASYM_FRIENDLY_DISABLE_BOTH";      value = "both"; };
                                };
                        };
                        // how long friendly forces must stay near before they take it apart (#1230)
                        class asym_friendlyDisableMinutes : Edit { property = "ALiVE_mil_opcom_asym_friendlyDisableMinutes"; displayName = "$STR_ALIVE_OPCOM_ASYM_FRIENDLY_DISABLE_MINUTES"; tooltip = "$STR_ALIVE_OPCOM_ASYM_FRIENDLY_DISABLE_MINUTES_COMMENT"; typeName = "NUMBER"; defaultValue = "5"; ALiVE_showWhen[] = {{"asym_friendlyDisableInstallations", "is", {"proximity", "both"}}}; };
                        // the pop-ups when a recruiter is killed, a roadblock cleared or an installation taken apart (#1280)
                        class asym_eventMessages : Combo
                        {
                                property = "ALiVE_mil_opcom_asym_eventMessages";
                                displayName = "$STR_ALIVE_OPCOM_ASYM_EVENTMSG";
                                tooltip = "$STR_ALIVE_OPCOM_ASYM_EVENTMSG_COMMENT";
                                typeName = "STRING";
                                defaultValue = """show""";
                                class Values
                                {
                                    class show { name = "$STR_ALIVE_OPCOM_ASYM_EVENTMSG_SHOW"; value = "show"; default = 1; };
                                    class hide { name = "$STR_ALIVE_OPCOM_ASYM_EVENTMSG_HIDE"; value = "hide"; };
                                };
                        };

                        // ---- Asymmetric: installation interiors --------------------------
                        class HDR_INTERIORS : ALiVE_ModuleSubTitle { property = "ALiVE_mil_opcom_HDR_INTERIORS"; displayName = "$STR_ALIVE_HDR_INSURGENCY_INSTALLATION_INTERIORS"; ALiVE_showWhen[] = {{"controltype", "is", "asymmetric"}}; };
                        class insPropTheme : Combo
                        {
                                property = "ALiVE_mil_opcom_insPropTheme";
                                displayName = "$STR_ALIVE_OPCOM_INSPROPS_THEME";
                                tooltip = "$STR_ALIVE_OPCOM_INSPROPS_THEME_COMMENT";
                                defaultValue = """AUTO""";
                                class Values
                                {
                                        class Auto    { name = "$STR_ALIVE_OPCOM_INSPROPS_AUTO"; value = "AUTO"; };
                                        class Classic { name = "$STR_ALIVE_OPCOM_INSPROPS_CLASSIC"; value = "CLASSIC"; };
                                        class Modern  { name = "$STR_ALIVE_OPCOM_INSPROPS_MODERN"; value = "MODERN"; };
                                        class Vietnam { name = "$STR_ALIVE_OPCOM_INSPROPS_VIETNAM"; value = "VIETNAM"; };
                                        class WW2     { name = "$STR_ALIVE_OPCOM_INSPROPS_WW2"; value = "WW2"; };
                                        class ColdWar { name = "$STR_ALIVE_OPCOM_INSPROPS_COLDWAR"; value = "COLDWAR"; };
                                };
                        };
                        class insPropsFactory
                        {
                                control = "ALiVE_InsPropsFactoryChoice";
                                typeName = "STRING";
                                expression = "_this setVariable ['insPropsFactory', _value];";
                                property = "ALiVE_mil_opcom_insPropsFactory";
                                displayName = "$STR_ALIVE_OPCOM_INSPROPS_FACTORY";
                                tooltip = "$STR_ALIVE_OPCOM_INSPROPS_COMMENT";
                                defaultValue = """""";
                                ALiVE_showWhen[] = {{"drugLabs", "is", "false"}};
                        };
                        class insPropsDepot
                        {
                                control = "ALiVE_InsPropsDepotChoice";
                                typeName = "STRING";
                                expression = "_this setVariable ['insPropsDepot', _value];";
                                property = "ALiVE_mil_opcom_insPropsDepot";
                                displayName = "$STR_ALIVE_OPCOM_INSPROPS_DEPOT";
                                tooltip = "$STR_ALIVE_OPCOM_INSPROPS_COMMENT";
                                defaultValue = """""";
                        };
                        class insPropsHQ
                        {
                                control = "ALiVE_InsPropsHQChoice";
                                typeName = "STRING";
                                expression = "_this setVariable ['insPropsHQ', _value];";
                                property = "ALiVE_mil_opcom_insPropsHQ";
                                displayName = "$STR_ALIVE_OPCOM_INSPROPS_HQ";
                                tooltip = "$STR_ALIVE_OPCOM_INSPROPS_COMMENT";
                                defaultValue = """""";
                        };
                        class insPropsLab
                        {
                                control = "ALiVE_InsPropsLabChoice";
                                typeName = "STRING";
                                expression = "_this setVariable ['insPropsLab', _value];";
                                property = "ALiVE_mil_opcom_insPropsLab";
                                displayName = "$STR_ALIVE_OPCOM_INSPROPS_LAB";
                                tooltip = "$STR_ALIVE_OPCOM_INSPROPS_LAB_COMMENT";
                                defaultValue = """""";
                                ALiVE_showWhen[] = {{"drugLabs", "is", "true"}};
                        };

                        // ---- Asymmetric: insurgent forces --------------------------------
                        class HDR_INSURGENTS : ALiVE_ModuleSubTitle { property = "ALiVE_mil_opcom_HDR_INSURGENTS"; displayName = "$STR_ALIVE_HDR_INSURGENCY_INSURGENT_FORCES"; ALiVE_showWhen[] = {{"controltype", "is", "asymmetric"}}; };
                        class asym_escalationIntensity : Combo
                        {
                                property = "ALiVE_mil_opcom_asym_escalationIntensity";
                                displayName = "$STR_ALIVE_OPCOM_ASYM_ESCALATION_INTENSITY";
                                tooltip = "$STR_ALIVE_OPCOM_ASYM_ESCALATION_INTENSITY_COMMENT";
                                typeName = "STRING";
                                defaultValue = """off""";
                                class Values
                                {
                                    class off    { name = "$STR_ALIVE_OPCOM_ASYM_ESCALATION_INTENSITY_OFF";    value = "off"; default = 1; };
                                    class low    { name = "$STR_ALIVE_OPCOM_ASYM_ESCALATION_INTENSITY_LOW";    value = "low"; };
                                    class medium { name = "$STR_ALIVE_OPCOM_ASYM_ESCALATION_INTENSITY_MEDIUM"; value = "medium"; };
                                    class high   { name = "$STR_ALIVE_OPCOM_ASYM_ESCALATION_INTENSITY_HIGH";   value = "high"; };
                                };
                        };
                        class asym_excludeKinds : Edit
                        {
                                property = "ALiVE_mil_opcom_asym_excludeKinds";
                                displayName = "$STR_ALIVE_OPCOM_ASYM_EXCLUDE_KINDS";
                                tooltip = "$STR_ALIVE_OPCOM_ASYM_EXCLUDE_KINDS_COMMENT";
                                defaultValue = """Tank,Plane,Helicopter,Ship""";
                                typeName = "STRING";
                                ALiVE_showWhen[] = {{"asym_escalationIntensity", "not", "off"}};
                        };
                        // Recruit Only What Placements Place (A. Ares on Discord, 2 Nov): off by default, so a mission
                        // keeps recruiting AA and APC groups unless it asks for the placements to decide
                        class asym_recruitFollowsPlacements : Combo
                        {
                                property = "ALiVE_mil_opcom_asym_recruitFollowsPlacements";
                                displayName = "$STR_ALIVE_OPCOM_ASYM_RECRUIT_FOLLOWS_PLACEMENTS";
                                tooltip = "$STR_ALIVE_OPCOM_ASYM_RECRUIT_FOLLOWS_PLACEMENTS_COMMENT";
                                typeName = "STRING";
                                defaultValue = """false""";
                                class Values
                                {
                                        class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; default = 1; };
                                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                };
                                ALiVE_showWhen[] = {{"asym_escalationIntensity", "not", "off"}};
                        };
                        class asymForceLimit : Edit
                        {
                                property = "ALiVE_mil_opcom_asymForceLimit";
                                displayName = "$STR_ALIVE_OPCOM_ASYM_FORCE_LIMIT";
                                tooltip = "$STR_ALIVE_OPCOM_ASYM_FORCE_LIMIT_COMMENT";
                                defaultValue = """-1""";
                                typeName = "NUMBER";
                        };
                        class asymTaskRange : Edit
                        {
                                property = "ALiVE_mil_opcom_asymTaskRange";
                                displayName = "$STR_ALIVE_OPCOM_ASYM_TASK_RANGE";
                                tooltip = "$STR_ALIVE_OPCOM_ASYM_TASK_RANGE_COMMENT";
                                defaultValue = """0""";
                                typeName = "NUMBER";
                        };
                        class asymHarassFire : Combo
                        {
                                property = "ALiVE_mil_opcom_asymHarassFire";
                                displayName = "$STR_ALIVE_OPCOM_ASYM_HARASS";
                                tooltip = "$STR_ALIVE_OPCOM_ASYM_HARASS_COMMENT";
                                defaultValue = """false""";
                                class Values
                                {
                                        class No  { name = "$STR_ALIVE_OPT_NO";  value = "false"; };
                                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                };
                        };
                        class asymHarassCycle : Edit
                        {
                                property = "ALiVE_mil_opcom_asymHarassCycle";
                                displayName = "$STR_ALIVE_OPCOM_ASYM_HARASS_CYCLE";
                                tooltip = "$STR_ALIVE_OPCOM_ASYM_HARASS_CYCLE_COMMENT";
                                defaultValue = """20""";
                                typeName = "NUMBER";
                                ALiVE_showWhen[] = {{"asymHarassFire", "is", "true"}};
                        };

                        // ---- Asymmetric: hostility ---------------------------------------
                        class HDR_HOSTILITY : ALiVE_ModuleSubTitle { property = "ALiVE_mil_opcom_HDR_HOSTILITY"; displayName = "$STR_ALIVE_HDR_INSURGENCY_HOSTILITY"; ALiVE_showWhen[] = {{"controltype", "is", "asymmetric"}}; };
                        class hostilityPresenceMultiplier : Edit
                        {
                                property = "ALiVE_mil_opcom_hostilityPresenceMultiplier";
                                displayName = "$STR_ALIVE_OPCOM_HOSTILITY_PRESENCE_MULTIPLIER";
                                tooltip = "$STR_ALIVE_OPCOM_HOSTILITY_PRESENCE_MULTIPLIER_COMMENT";
                                defaultValue = """1""";
                                typeName = "NUMBER";
                        };
                        class hostilityInstallationMultiplier : Edit
                        {
                                property = "ALiVE_mil_opcom_hostilityInstallationMultiplier";
                                displayName = "$STR_ALIVE_OPCOM_HOSTILITY_INSTALLATION_MULTIPLIER";
                                tooltip = "$STR_ALIVE_OPCOM_HOSTILITY_INSTALLATION_MULTIPLIER_COMMENT";
                                defaultValue = """1""";
                                typeName = "NUMBER";
                        };
                        class hostilityInstallationInterval : Edit
                        {
                                property = "ALiVE_mil_opcom_hostilityInstallationInterval";
                                displayName = "$STR_ALIVE_OPCOM_HOSTILITY_INSTALLATION_INTERVAL";
                                tooltip = "$STR_ALIVE_OPCOM_HOSTILITY_INSTALLATION_INTERVAL_COMMENT";
                                defaultValue = """10""";
                                typeName = "NUMBER";
                        };

                        // ---- Asymmetric: recruitment, with recruitment installations ticked ----
                        class HDR_RECRUIT : ALiVE_ModuleSubTitle { property = "ALiVE_mil_opcom_HDR_RECRUIT"; displayName = "$STR_ALIVE_HDR_INSURGENCY_RECRUITMENT"; ALiVE_showWhen[] = {{"controltype", "is", "asymmetric"}, {"asymInstallations", "has", "recruit"}}; };
                        class minAgents : Edit
                        {
                                property = "ALiVE_mil_opcom_minAgents";
                                displayName = "$STR_ALIVE_OPCOM_MINAGENTS";
                                tooltip = "$STR_ALIVE_OPCOM_MINAGENTS_COMMENT";
                                defaultValue = """2""";
                                typeName = "NUMBER";
                        };
                        class recruitCycleMin : Edit
                        {
                                property = "ALiVE_mil_opcom_recruitCycleMin";
                                displayName = "$STR_ALIVE_OPCOM_RECRUIT_CYCLE_MIN";
                                tooltip = "$STR_ALIVE_OPCOM_RECRUIT_CYCLE_MIN_COMMENT";
                                defaultValue = """30""";
                                typeName = "NUMBER";
                        };
                        class recruitCycleMax : Edit
                        {
                                property = "ALiVE_mil_opcom_recruitCycleMax";
                                displayName = "$STR_ALIVE_OPCOM_RECRUIT_CYCLE_MAX";
                                tooltip = "$STR_ALIVE_OPCOM_RECRUIT_CYCLE_MAX_COMMENT";
                                defaultValue = """60""";
                                typeName = "NUMBER";
                        };
                        class recruitAttemptLimit : Edit
                        {
                                property = "ALiVE_mil_opcom_recruitAttemptLimit";
                                displayName = "$STR_ALIVE_OPCOM_RECRUIT_ATTEMPT_LIMIT";
                                tooltip = "$STR_ALIVE_OPCOM_RECRUIT_ATTEMPT_LIMIT_COMMENT";
                                defaultValue = """0""";
                                typeName = "NUMBER";
                        };
                        class recruitSuccessChance : Edit
                        {
                                property = "ALiVE_mil_opcom_recruitSuccessChance";
                                displayName = "$STR_ALIVE_OPCOM_RECRUIT_SUCCESS_CHANCE";
                                tooltip = "$STR_ALIVE_OPCOM_RECRUIT_SUCCESS_CHANCE_COMMENT";
                                defaultValue = """50""";
                                typeName = "NUMBER";
                        };

                        // ---- Asymmetric: recruiters --------------------------------------
                        class HDR_RECRUITERS : ALiVE_ModuleSubTitle { property = "ALiVE_mil_opcom_HDR_RECRUITERS"; displayName = "$STR_ALIVE_HDR_INSURGENCY_RECRUITERS"; ALiVE_showWhen[] = {{"controltype", "is", "asymmetric"}, {"asymInstallations", "has", "recruit"}}; };
                        class recruiters : Combo
                        {
                                property = "ALiVE_mil_opcom_recruiters";
                                displayName = "$STR_ALIVE_OPCOM_RECRUITERS";
                                tooltip = "$STR_ALIVE_OPCOM_RECRUITERS_COMMENT";
                                typeName = "STRING";
                                expression = "_this setVariable ['recruiters', _value];";
                                defaultValue = """false""";
                                class Values
                                {
                                        class No { name = "$STR_ALIVE_OPT_NO"; value = "false"; };
                                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                };
                        };
                        class recruiterTaskChance : Edit
                        {
                                property = "ALiVE_mil_opcom_recruiterTaskChance";
                                displayName = "$STR_ALIVE_OPCOM_RECRUITER_TASK_CHANCE";
                                tooltip = "$STR_ALIVE_OPCOM_RECRUITER_TASK_CHANCE_COMMENT";
                                defaultValue = """0""";
                                typeName = "NUMBER";
                        };
                        class recruiterClass
                        {
                                control = "ALiVE_RecruiterClassChoice";
                                typeName = "STRING";
                                expression = "_this setVariable ['recruiterClass', _value];";
                                property = "ALiVE_mil_opcom_recruiterClass";
                                displayName = "$STR_ALIVE_OPCOM_RECRUITER_CLASS";
                                tooltip = "$STR_ALIVE_OPCOM_RECRUITER_CLASS_COMMENT";
                                defaultValue = """""";
                                ALiVE_showWhen[] = {{"recruiters", "is", "true"}};
                        };
                        class recruiterGuards : Edit
                        {
                                property = "ALiVE_mil_opcom_recruiterGuards";
                                displayName = "$STR_ALIVE_OPCOM_RECRUITER_GUARDS";
                                tooltip = "$STR_ALIVE_OPCOM_RECRUITER_GUARDS_COMMENT";
                                defaultValue = """2""";
                                typeName = "NUMBER";
                                ALiVE_showWhen[] = {{"recruiters", "is", "true"}};
                        };
                        class recruiterSkips : Edit
                        {
                                property = "ALiVE_mil_opcom_recruiterSkips";
                                displayName = "$STR_ALIVE_OPCOM_RECRUITER_SKIPS";
                                tooltip = "$STR_ALIVE_OPCOM_RECRUITER_SKIPS_COMMENT";
                                defaultValue = """1""";
                                typeName = "NUMBER";
                                ALiVE_showWhen[] = {{"recruiters", "is", "true"}};
                        };
                        class recruiterBoost : Combo
                        {
                                property = "ALiVE_mil_opcom_recruiterBoost";
                                displayName = "$STR_ALIVE_OPCOM_RECRUITER_BOOST";
                                tooltip = "$STR_ALIVE_OPCOM_RECRUITER_BOOST_COMMENT";
                                typeName = "STRING";
                                expression = "_this setVariable ['recruiterBoost', _value];";
                                defaultValue = """1""";
                                class Values
                                {
                                        class None   { name = "$STR_ALIVE_OPT_NONE";   value = "1"; };
                                        class Some   { name = "$STR_ALIVE_OPT_SOME";   value = "1.25"; };
                                        class More   { name = "$STR_ALIVE_OPT_MORE";   value = "1.5"; };
                                        class Double { name = "$STR_ALIVE_OPT_DOUBLE"; value = "2"; };
                                };
                                ALiVE_showWhen[] = {{"recruiters", "is", "true"}};
                        };
                        class recruiterWalks : Combo
                        {
                                property = "ALiVE_mil_opcom_recruiterWalks";
                                displayName = "$STR_ALIVE_OPCOM_RECRUITER_WALKS";
                                tooltip = "$STR_ALIVE_OPCOM_RECRUITER_WALKS_COMMENT";
                                typeName = "STRING";
                                expression = "_this setVariable ['recruiterWalks', _value];";
                                defaultValue = """false""";
                                class Values
                                {
                                        class No { name = "$STR_ALIVE_OPT_NO"; value = "false"; };
                                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                };
                                ALiVE_showWhen[] = {{"recruiters", "is", "true"}};
                        };
                        class recruiterFlees : Combo
                        {
                                property = "ALiVE_mil_opcom_recruiterFlees";
                                displayName = "$STR_ALIVE_OPCOM_RECRUITER_FLEES";
                                tooltip = "$STR_ALIVE_OPCOM_RECRUITER_FLEES_COMMENT";
                                typeName = "STRING";
                                expression = "_this setVariable ['recruiterFlees', _value];";
                                defaultValue = """false""";
                                class Values
                                {
                                        class No { name = "$STR_ALIVE_OPT_NO"; value = "false"; };
                                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                                };
                                ALiVE_showWhen[] = {{"recruiters", "is", "true"}};
                        };

                        // ---- Asymmetric: civic state -------------------------------------
                        class HDR_CIVIC : ALiVE_ModuleSubTitle { property = "ALiVE_mil_opcom_HDR_CIVIC"; displayName = "$STR_ALIVE_HDR_INSURGENCY_CIVIC_STATE_HEARTS_MINDS"; ALiVE_showWhen[] = {{"controltype", "is", "asymmetric"}}; };
                        class civicRecruitmentMultiplier : Edit
                        {
                                property = "ALiVE_mil_opcom_civicRecruitmentMultiplier";
                                displayName = "$STR_ALIVE_OPCOM_CIVIC_RECRUITMENT_MULTIPLIER";
                                tooltip = "$STR_ALIVE_OPCOM_CIVIC_RECRUITMENT_MULTIPLIER_COMMENT";
                                defaultValue = """1""";
                                typeName = "NUMBER";
                        };
                        class civicInstallationMultiplier : Edit
                        {
                                property = "ALiVE_mil_opcom_civicInstallationMultiplier";
                                displayName = "$STR_ALIVE_OPCOM_CIVIC_INSTALLATION_MULTIPLIER";
                                tooltip = "$STR_ALIVE_OPCOM_CIVIC_INSTALLATION_MULTIPLIER_COMMENT";
                                defaultValue = """1""";
                                typeName = "NUMBER";
                        };
                        class civicRetaliationChance : Edit
                        {
                                property = "ALiVE_mil_opcom_civicRetaliationChance";
                                displayName = "$STR_ALIVE_OPCOM_CIVIC_RETALIATION_CHANCE";
                                tooltip = "$STR_ALIVE_OPCOM_CIVIC_RETALIATION_CHANCE_COMMENT";
                                defaultValue = """0""";
                                typeName = "NUMBER";
                        };
                        class civicRetaliationIntensity : Edit
                        {
                                property = "ALiVE_mil_opcom_civicRetaliationIntensity";
                                displayName = "$STR_ALIVE_OPCOM_CIVIC_RETALIATION_INTENSITY";
                                tooltip = "$STR_ALIVE_OPCOM_CIVIC_RETALIATION_INTENSITY_COMMENT";
                                defaultValue = """1""";
                                typeName = "NUMBER";
                        };

                        class ModuleDescription : ModuleDescription {};
                };
                class ModuleDescription
                {
                    description[] = {"$STR_ALIVE_OPCOM_COMMENT","","$STR_ALIVE_OPCOM_USAGE"};
                    // Sync peers reflect the code paths that actually treat this
                    // OPCOM's synchronizedObjects as peers (either this module's
                    // own synchronizedObjects iteration in fnc_OPCOM.sqf, or a
                    // peer module's iteration that walks this OPCOM's synced list
                    // looking for itself). mil_intelligence dropped - no code
                    // path reads it. mil_placement_garrison deliberately omitted - the
                    // module is designed as a fixed-position placement that
                    // should NOT be synced to OPCOM (runtime filter at
                    // fnc_OPCOM.sqf:437 / :545 is a known-bug leftover pending
                    // separate cleanup).
                    sync[] = {
                        "ALiVE_civ_placement",
                        "ALiVE_civ_placement_custom",
                        "ALiVE_mil_placement",
                        "ALiVE_mil_placement_custom",
                        "ALiVE_mil_cqb",
                        "ALiVE_mil_c2istar",
                        "ALiVE_mil_ato",
                        "ALiVE_mil_ied",
                        "ALiVE_mil_logistics"
                    };
                    class ALiVE_civ_placement { description[] = {"$STR_ALIVE_CP_COMMENT","","$STR_ALIVE_CP_USAGE"}; position=0; direction=0; optional=1; duplicate=1; };
                    class ALiVE_civ_placement_custom { description[] = {"$STR_ALIVE_CPC_COMMENT","","$STR_ALIVE_CPC_USAGE"}; position=0; direction=0; optional=1; duplicate=1; };
                    class ALiVE_mil_placement { description[] = {"$STR_ALIVE_MP_COMMENT","","$STR_ALIVE_MP_USAGE"}; position=0; direction=0; optional=1; duplicate=1; };
                    class ALiVE_mil_placement_custom { description[] = {"$STR_ALIVE_CMP_COMMENT","","$STR_ALIVE_CMP_USAGE"}; position=0; direction=0; optional=1; duplicate=1; };
                    class ALiVE_mil_cqb { description[] = {"$STR_ALIVE_CQB_COMMENT","","$STR_ALIVE_CQB_USAGE"}; position=0; direction=0; optional=1; duplicate=1; };
                    class ALiVE_mil_c2istar { description[] = {"$STR_ALIVE_C2ISTAR_COMMENT","","$STR_ALIVE_C2ISTAR_USAGE"}; position=0; direction=0; optional=1; duplicate=1; };
                    class ALiVE_mil_ato { description[] = {"$STR_ALIVE_ATO_COMMENT","","$STR_ALIVE_ATO_USAGE"}; position=0; direction=0; optional=1; duplicate=1; };
                    class ALiVE_mil_ied { description[] = {"$STR_ALIVE_IED_COMMENT","","$STR_ALIVE_IED_USAGE"}; position=0; direction=0; optional=1; duplicate=1; };
                    class ALiVE_mil_logistics { description[] = {"$STR_ALIVE_ML_COMMENT","","$STR_ALIVE_ML_USAGE"}; position=0; direction=0; optional=1; duplicate=1; };
                };
        };

        // ALiVE Fieldworks (#1264): players dig trenches and fill them in, by these rules; Zeus gets its own modules.
        // Nobody can without this module in the mission. ALIVE_fnc_fieldworksRequest checks every rule on the server
        class ALiVE_mil_fieldworks : ModuleAliveBase
        {
                scope = 2;
                displayName = "$STR_ALIVE_FIELDWORKS";
                function = "ALIVE_fnc_fieldworksInit";
                author = MODULE_AUTHOR;
                functionPriority = 185;
                isGlobal = 1;
                icon = "x\alive\addons\mil_opcom\icon_mil_fieldworks.paa";
                picture = "x\alive\addons\mil_opcom\icon_mil_fieldworks.paa";
                class Attributes : AttributesBase
                {
                        class HDR_DIG : ALiVE_ModuleSubTitle { property = "ALiVE_mil_fieldworks_HDR_DIG"; displayName = "$STR_ALIVE_HDR_WHO_CAN_DIG"; };
                        class fw_dig_who { property = "ALiVE_mil_fieldworks_fw_dig_who"; displayName = "$STR_ALIVE_FIELDWORKS_DIG_WHO"; tooltip = "$STR_ALIVE_FIELDWORKS_DIG_WHO_COMMENT"; control = "ALiVE_FieldworksDigChoice"; typeName = "STRING"; expression = "_this setVariable ['fw_dig_who', _value, true];"; defaultValue = """SIDE"""; };
                        class fw_dig_list : Edit { property = "ALiVE_mil_fieldworks_fw_dig_list"; displayName = "$STR_ALIVE_FIELDWORKS_DIG_LIST"; tooltip = "$STR_ALIVE_FIELDWORKS_DIG_LIST_COMMENT"; typeName = "STRING"; defaultValue = """"""; };
                        class fw_dig_rank : Combo
                        {
                                property = "ALiVE_mil_fieldworks_fw_dig_rank";
                                displayName = "$STR_ALIVE_FIELDWORKS_DIG_RANK";
                                tooltip = "$STR_ALIVE_FIELDWORKS_DIG_RANK_COMMENT";
                                defaultValue = """PRIVATE""";
                                class Values
                                {
                                        class PRIVATE { name = "$STR_ALIVE_FIELDWORKS_RANK_ANY"; value = "PRIVATE"; };
                                        class CORPORAL { name = "$STR_ALIVE_FIELDWORKS_RANK_CORPORAL"; value = "CORPORAL"; };
                                        class SERGEANT { name = "$STR_ALIVE_FIELDWORKS_RANK_SERGEANT"; value = "SERGEANT"; };
                                        class LIEUTENANT { name = "$STR_ALIVE_FIELDWORKS_RANK_LIEUTENANT"; value = "LIEUTENANT"; };
                                        class CAPTAIN { name = "$STR_ALIVE_FIELDWORKS_RANK_CAPTAIN"; value = "CAPTAIN"; };
                                        class MAJOR { name = "$STR_ALIVE_FIELDWORKS_RANK_MAJOR"; value = "MAJOR"; };
                                        class COLONEL { name = "$STR_ALIVE_FIELDWORKS_RANK_COLONEL"; value = "COLONEL"; };
                                };
                        };
                        class fw_dig_cond : Edit { property = "ALiVE_mil_fieldworks_fw_dig_cond"; displayName = "$STR_ALIVE_FIELDWORKS_DIG_COND"; tooltip = "$STR_ALIVE_FIELDWORKS_DIG_COND_COMMENT"; typeName = "STRING"; defaultValue = """true"""; };
                        class fw_dig_items : Edit { property = "ALiVE_mil_fieldworks_fw_dig_items"; displayName = "$STR_ALIVE_FIELDWORKS_DIG_ITEMS"; tooltip = "$STR_ALIVE_FIELDWORKS_DIG_ITEMS_COMMENT"; typeName = "STRING"; defaultValue = """"""; };
                        class HDR_FILL : ALiVE_ModuleSubTitle { property = "ALiVE_mil_fieldworks_HDR_FILL"; displayName = "$STR_ALIVE_HDR_WHO_CAN_FILL_IN"; };
                        class fw_fill_who { property = "ALiVE_mil_fieldworks_fw_fill_who"; displayName = "$STR_ALIVE_FIELDWORKS_FILL_WHO"; tooltip = "$STR_ALIVE_FIELDWORKS_FILL_WHO_COMMENT"; control = "ALiVE_FieldworksFillChoice"; typeName = "STRING"; expression = "_this setVariable ['fw_fill_who', _value, true];"; defaultValue = """SIDE"""; };
                        class fw_fill_list : Edit { property = "ALiVE_mil_fieldworks_fw_fill_list"; displayName = "$STR_ALIVE_FIELDWORKS_FILL_LIST"; tooltip = "$STR_ALIVE_FIELDWORKS_FILL_LIST_COMMENT"; typeName = "STRING"; defaultValue = """"""; };
                        class fw_fill_rank : Combo
                        {
                                property = "ALiVE_mil_fieldworks_fw_fill_rank";
                                displayName = "$STR_ALIVE_FIELDWORKS_FILL_RANK";
                                tooltip = "$STR_ALIVE_FIELDWORKS_FILL_RANK_COMMENT";
                                defaultValue = """PRIVATE""";
                                class Values
                                {
                                        class PRIVATE { name = "$STR_ALIVE_FIELDWORKS_RANK_ANY"; value = "PRIVATE"; };
                                        class CORPORAL { name = "$STR_ALIVE_FIELDWORKS_RANK_CORPORAL"; value = "CORPORAL"; };
                                        class SERGEANT { name = "$STR_ALIVE_FIELDWORKS_RANK_SERGEANT"; value = "SERGEANT"; };
                                        class LIEUTENANT { name = "$STR_ALIVE_FIELDWORKS_RANK_LIEUTENANT"; value = "LIEUTENANT"; };
                                        class CAPTAIN { name = "$STR_ALIVE_FIELDWORKS_RANK_CAPTAIN"; value = "CAPTAIN"; };
                                        class MAJOR { name = "$STR_ALIVE_FIELDWORKS_RANK_MAJOR"; value = "MAJOR"; };
                                        class COLONEL { name = "$STR_ALIVE_FIELDWORKS_RANK_COLONEL"; value = "COLONEL"; };
                                };
                        };
                        class fw_fill_cond : Edit { property = "ALiVE_mil_fieldworks_fw_fill_cond"; displayName = "$STR_ALIVE_FIELDWORKS_FILL_COND"; tooltip = "$STR_ALIVE_FIELDWORKS_FILL_COND_COMMENT"; typeName = "STRING"; defaultValue = """true"""; };
                        class fw_fill_scope : Combo
                        {
                                property = "ALiVE_mil_fieldworks_fw_fill_scope";
                                displayName = "$STR_ALIVE_FIELDWORKS_FILL_SCOPE";
                                tooltip = "$STR_ALIVE_FIELDWORKS_FILL_SCOPE_COMMENT";
                                defaultValue = """OWN""";
                                class Values
                                {
                                        class OWN { name = "$STR_ALIVE_FIELDWORKS_FILL_SCOPE_OWN"; value = "OWN"; };
                                        class SIDE { name = "$STR_ALIVE_FIELDWORKS_FILL_SCOPE_SIDE"; value = "SIDE"; };
                                        class ANY { name = "$STR_ALIVE_FIELDWORKS_FILL_SCOPE_ANY"; value = "ANY"; };
                                };
                        };
                        class HDR_LIMITS : ALiVE_ModuleSubTitle { property = "ALiVE_mil_fieldworks_HDR_LIMITS"; displayName = "$STR_ALIVE_HDR_LIMITS"; };
                        class fw_length : Edit { property = "ALiVE_mil_fieldworks_fw_length"; displayName = "$STR_ALIVE_FIELDWORKS_LENGTH"; tooltip = "$STR_ALIVE_FIELDWORKS_LENGTH_COMMENT"; typeName = "NUMBER"; defaultValue = """30"""; };
                        class fw_dig_time : Edit { property = "ALiVE_mil_fieldworks_fw_dig_time"; displayName = "$STR_ALIVE_FIELDWORKS_DIG_TIME"; tooltip = "$STR_ALIVE_FIELDWORKS_DIG_TIME_COMMENT"; typeName = "NUMBER"; defaultValue = """60"""; };
                        class fw_per_player : Edit { property = "ALiVE_mil_fieldworks_fw_per_player"; displayName = "$STR_ALIVE_FIELDWORKS_PER_PLAYER"; tooltip = "$STR_ALIVE_FIELDWORKS_PER_PLAYER_COMMENT"; typeName = "NUMBER"; defaultValue = """3"""; };
                        class fw_per_side : Edit { property = "ALiVE_mil_fieldworks_fw_per_side"; displayName = "$STR_ALIVE_FIELDWORKS_PER_SIDE"; tooltip = "$STR_ALIVE_FIELDWORKS_PER_SIDE_COMMENT"; typeName = "NUMBER"; defaultValue = """20"""; };
                        class fw_cooldown : Edit { property = "ALiVE_mil_fieldworks_fw_cooldown"; displayName = "$STR_ALIVE_FIELDWORKS_COOLDOWN"; tooltip = "$STR_ALIVE_FIELDWORKS_COOLDOWN_COMMENT"; typeName = "NUMBER"; defaultValue = """300"""; };
                        class fw_cost : Edit { property = "ALiVE_mil_fieldworks_fw_cost"; displayName = "$STR_ALIVE_FIELDWORKS_COST"; tooltip = "$STR_ALIVE_FIELDWORKS_COST_COMMENT"; typeName = "NUMBER"; defaultValue = """1"""; };
                        class ModuleDescription : ModuleDescription {};
                };
                class ModuleDescription
                {
                        description[] = {"$STR_ALIVE_FIELDWORKS_COMMENT", "", "$STR_ALIVE_FIELDWORKS_USAGE"};
                };
        };
        // Zeus's Dig Trench and Fill In Trench (ALIVE_fnc_fieldworksZeus): placed by Zeus only
        class ALiVE_mil_fieldworks_zeusDig : Module_F
        {
                scope = 1;
                scopeCurator = 2;
                displayName = "$STR_ALIVE_FIELDWORKS_ZEUS_DIG";
                category = "Alive";
                function = "ALIVE_fnc_fieldworksZeus";
                functionPriority = 1;
                isGlobal = 1;
                isTriggerActivated = 0;
                isDisposable = 1;
                curatorCanAttach = 0;
                icon = "x\alive\addons\mil_opcom\icon_mil_fieldworks.paa";
                picture = "x\alive\addons\mil_opcom\icon_mil_fieldworks.paa";
                ALiVE_fieldworksOp = "dig";
        };
        class ALiVE_mil_fieldworks_zeusFill : ALiVE_mil_fieldworks_zeusDig
        {
                displayName = "$STR_ALIVE_FIELDWORKS_ZEUS_FILL";
                ALiVE_fieldworksOp = "fill";
        };

        class Item_Base_F;
        class Item_ItemALiVEPhoneOld: Item_Base_F
        {
            scope = 2; scopeCurator = 2;
            displayName = "$STR_ALIVE_NAME_MOBILE_PHONE_OLD";
            author = "ALiVE Mod Team"; vehicleClass = "Items";
            class TransportItems { class ItemALiVEPhoneOld { name = "ItemALiVEPhoneOld"; count = 1; }; };
        };
        class Vest_Base_F;
        class Vest_V_ALiVE_Suicide_Belt: Vest_Base_F
        {
            scope = 2; scopeCurator = 2;
            displayName = "$STR_ALIVE_NAME_SUICIDE_BELT";
            author = "ALiVE Mod Team"; vehicleClass = "ItemsVests";
            class TransportItems { class V_ALiVE_Suicide_Belt { name = "V_ALiVE_Suicide_Belt"; count = 1; }; };
        };
};
