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
        displayName = "$STR_ALIVE_MIL_ARTILLERY";
        function = "ALIVE_fnc_MilArtilleryInit";
        author = MODULE_AUTHOR;
        functionPriority = 190;
        isGlobal = 1;
        icon = "x\alive\addons\mil_artillery\icon_mil_artillery.paa";
        picture = "x\alive\addons\mil_artillery\icon_mil_artillery.paa";
        class Attributes : AttributesBase
        {
                // ---- General --------------------------------------------------------
                class HDR_GENERAL : ALiVE_ModuleSubTitle { property = "ALiVE_mil_artillery_HDR_GENERAL"; displayName = "$STR_ALIVE_HDR_GENERAL"; };
                class debug : Combo
                {
                        property = "ALiVE_mil_artillery_debug";
                        displayName = "$STR_ALIVE_MIL_ARTILLERY_DEBUG";
                        tooltip = "$STR_ALIVE_MIL_ARTILLERY_DEBUG_COMMENT";
                        defaultValue = """false""";
                        class Values
                        {
                            class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; };
                            class No { name = "$STR_ALIVE_OPT_NO"; value = false; default = 1; };
                        };
                };
                // ---- Fire Missions --------------------------------------------------
                class HDR_FIRES : ALiVE_ModuleSubTitle { property = "ALiVE_mil_artillery_HDR_FIRES"; displayName = "$STR_ALIVE_HDR_FIRE_MISSIONS"; };
                class intensity : Combo
                {
                        property = "ALiVE_mil_artillery_intensity";
                        displayName = "$STR_ALIVE_MIL_ARTILLERY_INTENSITY";
                        tooltip = "$STR_ALIVE_MIL_ARTILLERY_INTENSITY_COMMENT";
                        defaultValue = """MEDIUM""";
                        class Values
                        {
                            class LOW { name = "$STR_ALIVE_MIL_ARTILLERY_INTENSITY_LOW"; value = "LOW"; };
                            class MEDIUM { name = "$STR_ALIVE_MIL_ARTILLERY_INTENSITY_MEDIUM"; value = "MEDIUM"; default = 1; };
                            class HIGH { name = "$STR_ALIVE_MIL_ARTILLERY_INTENSITY_HIGH"; value = "HIGH"; };
                            class EXTREME { name = "$STR_ALIVE_MIL_ARTILLERY_INTENSITY_EXTREME"; value = "EXTREME"; };
                        };
                };
                class generateTasks : Combo
                {
                        property = "ALiVE_mil_artillery_generateTasks";
                        displayName = "$STR_ALIVE_MIL_ARTILLERY_TASKS";
                        tooltip = "$STR_ALIVE_MIL_ARTILLERY_TASKS_COMMENT";
                        defaultValue = """true""";
                        class Values
                        {
                            class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; default = 1; };
                            class No { name = "$STR_ALIVE_OPT_NO"; value = false; };
                        };
                };
                // ---- Fine Tuning ----------------------------------------------------
                // per-parameter overrides; "Use intensity preset" leaves the master
                // dial in charge of that parameter
                class HDR_TUNING : ALiVE_ModuleSubTitle { property = "ALiVE_mil_artillery_HDR_TUNING"; displayName = "$STR_ALIVE_HDR_FIRE_RATE_AND_AMMUNITION"; };
                // How many fire missions the whole side may run at once - the real
                // limit on how often shells land. Own dial because it has no
                // intensity-preset dimension. SCALE ties it to the battery count.
                class concurrencyLevel : Combo
                {
                        property = "ALiVE_mil_artillery_concurrencyLevel";
                        displayName = "$STR_ALIVE_MIL_ARTILLERY_CONCURRENCY";
                        tooltip = "$STR_ALIVE_MIL_ARTILLERY_CONCURRENCY_COMMENT";
                        defaultValue = """PRESET""";
                        class Values
                        {
                            class PRESET { name = "$STR_ALIVE_MIL_ARTILLERY_PRESET"; value = "PRESET"; default = 1; };
                            class C1 { name = "1"; value = "1"; };
                            class C2 { name = "2"; value = "2"; };
                            class C3 { name = "3"; value = "3"; };
                            class C4 { name = "4"; value = "4"; };
                            class SCALE { name = "$STR_ALIVE_MIL_ARTILLERY_CONCURRENCY_SCALE"; value = "SCALE"; };
                        };
                };
                class cadenceLevel : Combo
                {
                        property = "ALiVE_mil_artillery_cadenceLevel";
                        displayName = "$STR_ALIVE_MIL_ARTILLERY_CADENCE";
                        tooltip = "$STR_ALIVE_MIL_ARTILLERY_CADENCE_COMMENT";
                        defaultValue = """PRESET""";
                        class Values
                        {
                            class PRESET { name = "$STR_ALIVE_MIL_ARTILLERY_PRESET"; value = "PRESET"; default = 1; };
                            class LOW { name = "$STR_ALIVE_MIL_ARTILLERY_CADENCE_LOW"; value = "LOW"; };
                            class MEDIUM { name = "$STR_ALIVE_MIL_ARTILLERY_CADENCE_MED"; value = "MEDIUM"; };
                            class HIGH { name = "$STR_ALIVE_MIL_ARTILLERY_CADENCE_HIGH"; value = "HIGH"; };
                        };
                };
                class spreadLevel : Combo
                {
                        property = "ALiVE_mil_artillery_spreadLevel";
                        displayName = "$STR_ALIVE_MIL_ARTILLERY_SPREAD";
                        tooltip = "$STR_ALIVE_MIL_ARTILLERY_SPREAD_COMMENT";
                        defaultValue = """PRESET""";
                        class Values
                        {
                            class PRESET { name = "$STR_ALIVE_MIL_ARTILLERY_PRESET"; value = "PRESET"; default = 1; };
                            class LOW { name = "$STR_ALIVE_MIL_ARTILLERY_SPREAD_LOW"; value = "LOW"; };
                            class MEDIUM { name = "$STR_ALIVE_MIL_ARTILLERY_SPREAD_MED"; value = "MEDIUM"; };
                            class HIGH { name = "$STR_ALIVE_MIL_ARTILLERY_SPREAD_HIGH"; value = "HIGH"; };
                        };
                };
                class roundsLevel : Combo
                {
                        property = "ALiVE_mil_artillery_roundsLevel";
                        displayName = "$STR_ALIVE_MIL_ARTILLERY_ROUNDS";
                        tooltip = "$STR_ALIVE_MIL_ARTILLERY_ROUNDS_COMMENT";
                        defaultValue = """PRESET""";
                        class Values
                        {
                            class PRESET { name = "$STR_ALIVE_MIL_ARTILLERY_PRESET"; value = "PRESET"; default = 1; };
                            class LOW { name = "$STR_ALIVE_MIL_ARTILLERY_ROUNDS_LOW"; value = "LOW"; };
                            class MEDIUM { name = "$STR_ALIVE_MIL_ARTILLERY_ROUNDS_MED"; value = "MEDIUM"; };
                            class HIGH { name = "$STR_ALIVE_MIL_ARTILLERY_ROUNDS_HIGH"; value = "HIGH"; };
                        };
                };
                class ammoLevel : Combo
                {
                        property = "ALiVE_mil_artillery_ammoLevel";
                        displayName = "$STR_ALIVE_MIL_ARTILLERY_AMMO";
                        tooltip = "$STR_ALIVE_MIL_ARTILLERY_AMMO_COMMENT";
                        defaultValue = """PRESET""";
                        class Values
                        {
                            class PRESET { name = "$STR_ALIVE_MIL_ARTILLERY_PRESET"; value = "PRESET"; default = 1; };
                            class LOW { name = "$STR_ALIVE_MIL_ARTILLERY_AMMO_LOW"; value = "LOW"; };
                            class MEDIUM { name = "$STR_ALIVE_MIL_ARTILLERY_AMMO_MED"; value = "MEDIUM"; };
                            class HIGH { name = "$STR_ALIVE_MIL_ARTILLERY_AMMO_HIGH"; value = "HIGH"; };
                            class VERYHIGH { name = "$STR_ALIVE_MIL_ARTILLERY_AMMO_VERYHIGH"; value = "VERYHIGH"; };
                            class EXTREME { name = "$STR_ALIVE_MIL_ARTILLERY_AMMO_EXTREME"; value = "EXTREME"; };
                            class INFINITE { name = "$STR_ALIVE_MIL_ARTILLERY_AMMO_INFINITE"; value = "INFINITE"; };
                        };
                };

                class HDR_TARGETING : ALiVE_ModuleSubTitle { property = "ALiVE_mil_artillery_HDR_TARGETING"; displayName = "$STR_ALIVE_HDR_TARGETING"; };
                class selectivityLevel : Combo
                {
                        property = "ALiVE_mil_artillery_selectivityLevel";
                        displayName = "$STR_ALIVE_MIL_ARTILLERY_SELECTIVITY";
                        tooltip = "$STR_ALIVE_MIL_ARTILLERY_SELECTIVITY_COMMENT";
                        defaultValue = """PRESET""";
                        class Values
                        {
                            class PRESET { name = "$STR_ALIVE_MIL_ARTILLERY_PRESET"; value = "PRESET"; default = 1; };
                            class LOOSE { name = "$STR_ALIVE_MIL_ARTILLERY_SEL_LOOSE"; value = "LOOSE"; };
                            class STANDARD { name = "$STR_ALIVE_MIL_ARTILLERY_SEL_STANDARD"; value = "STANDARD"; };
                            class STRICT { name = "$STR_ALIVE_MIL_ARTILLERY_SEL_STRICT"; value = "STRICT"; };
                        };
                };
                // call-for-fire rate: above Normal, commanders fan fire missions
                // across several known contacts per scan (needs OPCOM + batteries).
                // Default Normal = today's request cadence, unchanged.
                class requestRateLevel : Combo
                {
                        property = "ALiVE_mil_artillery_requestRateLevel";
                        displayName = "$STR_ALIVE_MIL_ARTILLERY_REQUESTRATE";
                        tooltip = "$STR_ALIVE_MIL_ARTILLERY_REQUESTRATE_COMMENT";
                        defaultValue = """NORMAL""";
                        class Values
                        {
                            class Normal { name = "$STR_ALIVE_OPT_NORMAL_1_TARGET"; value = "NORMAL"; default = 1; };
                            class High { name = "$STR_ALIVE_OPT_HIGH_3_TARGETS"; value = "HIGH"; };
                            class Surge { name = "$STR_ALIVE_OPT_SURGE_6_TARGETS"; value = "SURGE"; };
                        };
                };
                class counterBatteryLevel : Combo
                {
                        property = "ALiVE_mil_artillery_counterBatteryLevel";
                        displayName = "$STR_ALIVE_MIL_ARTILLERY_CB";
                        tooltip = "$STR_ALIVE_MIL_ARTILLERY_CB_COMMENT";
                        defaultValue = """PRESET""";
                        class Values
                        {
                            class PRESET { name = "$STR_ALIVE_MIL_ARTILLERY_PRESET"; value = "PRESET"; default = 1; };
                            class OFF { name = "$STR_ALIVE_MIL_ARTILLERY_CB_OFF"; value = "OFF"; };
                            class LOW { name = "$STR_ALIVE_MIL_ARTILLERY_CB_LOW"; value = "LOW"; };
                            class MEDIUM { name = "$STR_ALIVE_MIL_ARTILLERY_CB_MED"; value = "MEDIUM"; };
                            class HIGH { name = "$STR_ALIVE_MIL_ARTILLERY_CB_HIGH"; value = "HIGH"; };
                        };
                };

                class HDR_FLARES : ALiVE_ModuleSubTitle { property = "ALiVE_mil_artillery_HDR_FLARES"; displayName = "$STR_ALIVE_HDR_FLARES_AND_MISSILES"; };
                // Safety override: fire even with friendlies in the impact area.
                // Default off; the tooltip flags the friendly-fire risk.
                class nightIllumination : Combo
                {
                        property = "ALiVE_mil_artillery_nightIllumination";
                        displayName = "$STR_ALIVE_MIL_ARTILLERY_NIGHTILLUM";
                        tooltip = "$STR_ALIVE_MIL_ARTILLERY_NIGHTILLUM_COMMENT";
                        defaultValue = """false""";
                        class Values
                        {
                            class No { name = "$STR_ALIVE_OPT_NO"; value = false; default = 1; };
                            class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; };
                        };
                };
                // Missile launchers with no artillery computer (the MK41 VLS) as
                // batteries: each round is one guided missile. Default off.
                class missileLaunchers : Combo
                {
                        property = "ALiVE_mil_artillery_missileLaunchers";
                        displayName = "$STR_ALIVE_MIL_ARTILLERY_MISSILELAUNCHERS";
                        tooltip = "$STR_ALIVE_MIL_ARTILLERY_MISSILELAUNCHERS_COMMENT";
                        defaultValue = """false""";
                        class Values
                        {
                            class No { name = "$STR_ALIVE_OPT_NO"; value = false; default = 1; };
                            class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; };
                        };
                };

                // ---- Placement area defaults (#1155) ---------------------------------
                // what a Military Placement or Civ Obj. module served by this one uses when its own artillery settings
                // are left at Default (ALIVE_fnc_MilArtilleryPlacementDefault); a placement area's own Yes, No or value wins
                class HDR_PLACEMENT : ALiVE_ModuleSubTitle { property = "ALiVE_mil_artillery_HDR_PLACEMENT"; displayName = "$STR_ALIVE_HDR_PLACEMENT_AREA_DEFAULTS"; };
                class placeArtilleryDefault : Combo
                {
                        property = "ALiVE_mil_artillery_placeArtilleryDefault";
                        displayName = "$STR_ALIVE_MIL_ARTILLERY_PLACE_DEFAULT";
                        tooltip = "$STR_ALIVE_MIL_ARTILLERY_PLACE_DEFAULT_COMMENT";
                        defaultValue = """""";
                        class Values
                        {
                            class No  { name = "$STR_ALIVE_OPT_NO";  value = "";     default = 1; };
                            class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                        };
                };
                class artillerySectionSizeDefault : Combo
                {
                        property = "ALiVE_mil_artillery_artillerySectionSizeDefault";
                        displayName = "$STR_ALIVE_MP_ARTILLERY_SECTION_SIZE";
                        tooltip = "$STR_ALIVE_MIL_ARTILLERY_SIZE_DEFAULT_COMMENT";
                        defaultValue = """""";
                        class Values
                        {
                            class Sz4d { name = "4"; value = "";  default = 1; };
                            class Sz1  { name = "1"; value = "1"; };
                            class Sz2  { name = "2"; value = "2"; };
                            class Sz3  { name = "3"; value = "3"; };
                            class Sz6  { name = "6"; value = "6"; };
                            class Sz8  { name = "8"; value = "8"; };
                        };
                };
                class artilleryTypeDefault : Combo
                {
                        property = "ALiVE_mil_artillery_artilleryTypeDefault";
                        displayName = "$STR_ALIVE_MP_ARTILLERY_TYPE";
                        tooltip = "$STR_ALIVE_MIL_ARTILLERY_TYPE_DEFAULT_COMMENT";
                        defaultValue = """""";
                        class Values
                        {
                            class Any    { name = "$STR_ALIVE_OPT_ANY_SELF_PROPELLED_FIRST"; value = "";       default = 1; };
                            class Mortar { name = "$STR_ALIVE_OPT_MORTARS";                    value = "MORTAR"; };
                            class Towed  { name = "$STR_ALIVE_OPT_TOWED_GUNS";                 value = "TOWED";  };
                            class SP     { name = "$STR_ALIVE_OPT_SELF_PROPELLED";             value = "SP";     };
                        };
                };
                class HDR_SAFETY : ALiVE_ModuleSubTitle { property = "ALiVE_mil_artillery_HDR_SAFETY"; displayName = "$STR_ALIVE_HDR_SAFETY_AND_PERFORMANCE"; };
                class dangerClose : Combo
                {
                        property = "ALiVE_mil_artillery_dangerClose";
                        displayName = "$STR_ALIVE_MIL_ARTILLERY_DANGERCLOSE";
                        tooltip = "$STR_ALIVE_MIL_ARTILLERY_DANGERCLOSE_COMMENT";
                        defaultValue = """false""";
                        class Values
                        {
                            class No { name = "$STR_ALIVE_OPT_NO"; value = false; default = 1; };
                            class Yes { name = "$STR_ALIVE_OPT_YES"; value = true; };
                        };
                };
                // real-fire radius: how close a player must be (to target or
                // battery) for shells to actually spawn and be visible. Beyond
                // it the mission resolves on the ledger. Default 3 km.
                class visualRange : Edit
                {
                        property = "ALiVE_mil_artillery_visualRange";
                        displayName = "$STR_ALIVE_MIL_ARTILLERY_VISUALRANGE";
                        tooltip = "$STR_ALIVE_MIL_ARTILLERY_VISUALRANGE_COMMENT";
                        defaultValue = """3000""";
                        typeName = "NUMBER";
                };
                // classes a mission marks as artillery, at its own risk (TheLogatron, 12 Nov); read by ALIVE_fnc_isArtillery
                class extraArtillery : Edit
                {
                        property = "ALiVE_mil_artillery_extraArtillery";
                        displayName = "$STR_ALIVE_MIL_ARTILLERY_EXTRA";
                        tooltip = "$STR_ALIVE_MIL_ARTILLERY_EXTRA_COMMENT";
                        defaultValue = """""";
                };
                // area markers the batteries never fire into (#1327); read by the blacklisted case
                class blacklist : Edit { property = "ALiVE_mil_artillery_blacklist"; displayName = "$STR_ALIVE_MIL_ARTILLERY_BLACKLIST"; tooltip = "$STR_ALIVE_MIL_ARTILLERY_BLACKLIST_COMMENT"; defaultValue = """"""; };
                class ModuleDescription : ModuleDescription {};
        };
        class ModuleDescription
        {
            description[] = {"$STR_ALIVE_MIL_ARTILLERY_DESCRIPTION"};
        };
    };
};
