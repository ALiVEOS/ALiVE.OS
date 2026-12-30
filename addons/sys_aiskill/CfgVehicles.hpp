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
    class ADDON: ModuleAliveBase {
        author = MODULE_AUTHOR;
        scope = 2;
        displayName = "$STR_ALIVE_AISkill";
        icon = "x\alive\addons\sys_aiskill\icon_sys_AISkill.paa";
        function = "ALIVE_fnc_AISkillInit";
        functionPriority = 50;
        isGlobal = 0;
        isTriggerActivated = 0;
        picture = "x\alive\addons\sys_aiskill\icon_sys_AISkill.paa";
        class ModuleDescription { description = "$STR_ALIVE_AISKILL_COMMENT"; };
        class Attributes : AttributesBase
        {
            // ── GENERAL ──────────────────────────────────────────────────────
            class HDR_GENERAL : ALiVE_ModuleSubTitle { property = "ALiVE_sys_aiskill_HDR_GENERAL"; displayName = "$STR_ALIVE_HDR_GENERAL"; };
            class debug : Combo
            {
                    property = "ALiVE_sys_aiskill_debug";
                    displayName = "$STR_ALIVE_AISKILL_DEBUG";
                    tooltip = "$STR_ALIVE_AISKILL_DEBUG_COMMENT";
                    defaultValue = """0""";
                    class Values
                    {
                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = 1; };
                        class No { name = "$STR_ALIVE_OPT_NO"; value = 0; default = 1; };
                    };
            };
            // ── SKILL PRESETS BY FACTION ──────────────────────────────────────
            class HDR_PRESETS : ALiVE_ModuleSubTitle { property = "ALiVE_sys_aiskill_HDR_PRESETS"; displayName = "$STR_ALIVE_HDR_SKILL_PRESETS_BY_FACTION"; };
            // Consolidated skill-tier picker (replaces the previous ten-
            // attribute layout: per-tier listbox + per-tier Manual edit
            // + spacer x 5). Stored in structured format
            // "recruit:Faction1;regular:Faction2,Faction3;veteran:;expert:;custom:Faction4"
            // via the ALiVE_FactionTierChoice control. The filter cycle
            // button SWAPS which tier's ticks display - rows themselves
            // stay constant. Runtime resolver in fnc_aiskill prefers
            // this attribute; legacy per-tier attrs below remain
            // defined as hidden back-compat aliases so missions saved
            // before consolidation still resolve when this key is empty.
            class skillTierFactions
            {
                property     = "ALiVE_sys_aiskill_skillTierFactions";
                displayName  = "$STR_ALIVE_AISKILL_TIER_FACTIONS";
                tooltip      = "$STR_ALIVE_AISKILL_TIER_FACTIONS_COMMENT";
                control      = "ALiVE_FactionTierChoice";
                typeName     = "STRING";
                expression   = "_this setVariable ['skillTierFactions', _value];";
                defaultValue = """""";
            };
            // Hidden legacy aliases - SQM-stored values from missions
            // saved before the consolidated picker existed are still
            // pushed onto the logic at scenario init via these
            // expressions, and the runtime resolver falls back to
            // them when skillTierFactions is empty.
            class skillFactionsRecruit         { property = "ALiVE_sys_aiskill_skillFactionsRecruit";         control = "ALiVE_HiddenAttribute"; defaultValue = """[]"""; expression = "_this setVariable ['skillFactionsRecruit', _value];";         typeName = "STRING"; displayName = ""; };
            class skillFactionsRecruitManual   { property = "ALiVE_sys_aiskill_skillFactionsRecruitManual";   control = "ALiVE_HiddenAttribute"; defaultValue = """""";   expression = "_this setVariable ['skillFactionsRecruitManual', _value];";   typeName = "STRING"; displayName = ""; };
            class skillFactionsRegular         { property = "ALiVE_sys_aiskill_skillFactionsRegular";         control = "ALiVE_HiddenAttribute"; defaultValue = """[]"""; expression = "_this setVariable ['skillFactionsRegular', _value];";         typeName = "STRING"; displayName = ""; };
            class skillFactionsRegularManual   { property = "ALiVE_sys_aiskill_skillFactionsRegularManual";   control = "ALiVE_HiddenAttribute"; defaultValue = """""";   expression = "_this setVariable ['skillFactionsRegularManual', _value];";   typeName = "STRING"; displayName = ""; };
            class skillFactionsVeteran         { property = "ALiVE_sys_aiskill_skillFactionsVeteran";         control = "ALiVE_HiddenAttribute"; defaultValue = """[]"""; expression = "_this setVariable ['skillFactionsVeteran', _value];";         typeName = "STRING"; displayName = ""; };
            class skillFactionsVeteranManual   { property = "ALiVE_sys_aiskill_skillFactionsVeteranManual";   control = "ALiVE_HiddenAttribute"; defaultValue = """""";   expression = "_this setVariable ['skillFactionsVeteranManual', _value];";   typeName = "STRING"; displayName = ""; };
            class skillFactionsExpert          { property = "ALiVE_sys_aiskill_skillFactionsExpert";          control = "ALiVE_HiddenAttribute"; defaultValue = """[]"""; expression = "_this setVariable ['skillFactionsExpert', _value];";          typeName = "STRING"; displayName = ""; };
            class skillFactionsExpertManual    { property = "ALiVE_sys_aiskill_skillFactionsExpertManual";    control = "ALiVE_HiddenAttribute"; defaultValue = """""";   expression = "_this setVariable ['skillFactionsExpertManual', _value];";    typeName = "STRING"; displayName = ""; };
            class customSkillFactions          { property = "ALiVE_sys_aiskill_customSkillFactions";          control = "ALiVE_HiddenAttribute"; defaultValue = """[]"""; expression = "_this setVariable ['customSkillFactions', _value];";          typeName = "STRING"; displayName = ""; };
            class customSkillFactionsManual    { property = "ALiVE_sys_aiskill_customSkillFactionsManual";    control = "ALiVE_HiddenAttribute"; defaultValue = """""";   expression = "_this setVariable ['customSkillFactionsManual', _value];";    typeName = "STRING"; displayName = ""; };
            // ── CUSTOM SKILL OVERRIDE ─────────────────────────────────────────
            class HDR_CUSTOM : ALiVE_ModuleSubTitle { property = "ALiVE_sys_aiskill_HDR_CUSTOM"; displayName = "$STR_ALIVE_HDR_CUSTOM_SKILL_VALUES"; ALiVE_showWhen[] = {{"skillTierFactions", "filled"}}; };
            // Hidden: Min and Max Ability never did anything. The ability they rolled sets every
            // sub-skill, and the skill values below are set straight after it and replace it. Kept,
            // not removed, so a mission's saved values still load.
            class customSkillAbilityMin { property = "ALiVE_sys_aiskill_customSkillAbilityMin"; control = "ALiVE_HiddenAttribute"; defaultValue = """0.2"""; expression = "_this setVariable ['customSkillAbilityMin', _value, true];"; typeName = "NUMBER"; displayName = ""; };
            class customSkillAbilityMax { property = "ALiVE_sys_aiskill_customSkillAbilityMax"; control = "ALiVE_HiddenAttribute"; defaultValue = """0.25"""; expression = "_this setVariable ['customSkillAbilityMax', _value, true];"; typeName = "NUMBER"; displayName = ""; };
            class customSkillAimAccuracy : Edit { property = "ALiVE_sys_aiskill_customSkillAimAccuracy"; displayName = "$STR_ALIVE_AISKILL_CUSTOM_AIM_ACCURACY"; tooltip = "$STR_ALIVE_AISKILL_CUSTOM_AIM_ACCURACY_COMMENT"; defaultValue = """0.3"""; typeName = "NUMBER"; };
            class customSkillAimShake : Edit { property = "ALiVE_sys_aiskill_customSkillAimShake"; displayName = "$STR_ALIVE_AISKILL_CUSTOM_AIM_SHAKE"; tooltip = "$STR_ALIVE_AISKILL_CUSTOM_AIM_SHAKE_COMMENT"; defaultValue = """0.9"""; typeName = "NUMBER"; };
            class customSkillAimSpeed : Edit { property = "ALiVE_sys_aiskill_customSkillAimSpeed"; displayName = "$STR_ALIVE_AISKILL_CUSTOM_AIM_SPEED"; tooltip = "$STR_ALIVE_AISKILL_CUSTOM_AIM_SPEED_COMMENT"; defaultValue = """0.3"""; typeName = "NUMBER"; };
            class customSkillSpotDistance : Edit { property = "ALiVE_sys_aiskill_customSkillSpotDistance"; displayName = "$STR_ALIVE_AISKILL_CUSTOM_SPOT_DISTANCE"; tooltip = "$STR_ALIVE_AISKILL_CUSTOM_SPOT_DISTANCE_COMMENT"; defaultValue = """0.9"""; typeName = "NUMBER"; };
            class customSkillSpotTime : Edit { property = "ALiVE_sys_aiskill_customSkillSpotTime"; displayName = "$STR_ALIVE_AISKILL_CUSTOM_SPOT_TIME"; tooltip = "$STR_ALIVE_AISKILL_CUSTOM_SPOT_TIME_COMMENT"; defaultValue = """0.5"""; typeName = "NUMBER"; };

            class HDR_CUSTOM_OTHER : ALiVE_ModuleSubTitle { property = "ALiVE_sys_aiskill_HDR_CUSTOM_OTHER"; displayName = "$STR_ALIVE_HDR_CUSTOM_MORALE_AND_COMMAND"; ALiVE_showWhen[] = {{"skillTierFactions", "filled"}}; };
            class customSkillCourage : Edit { property = "ALiVE_sys_aiskill_customSkillCourage"; displayName = "$STR_ALIVE_AISKILL_CUSTOM_COURAGE"; tooltip = "$STR_ALIVE_AISKILL_CUSTOM_COURAGE_COMMENT"; defaultValue = """0.7"""; typeName = "NUMBER"; };
            class customSkillFleeing : Edit { property = "ALiVE_sys_aiskill_customSkillFleeing"; displayName = "$STR_ALIVE_AISKILL_CUSTOM_FLEEING"; tooltip = "$STR_ALIVE_AISKILL_CUSTOM_FLEEING_COMMENT"; defaultValue = """0.3"""; typeName = "NUMBER"; };
            class customSkillReload : Edit { property = "ALiVE_sys_aiskill_customSkillReload"; displayName = "$STR_ALIVE_AISKILL_CUSTOM_RELOAD"; tooltip = "$STR_ALIVE_AISKILL_CUSTOM_RELOAD_COMMENT"; defaultValue = """0.3"""; typeName = "NUMBER"; };
            class customSkillCommanding : Edit { property = "ALiVE_sys_aiskill_customSkillCommanding"; displayName = "$STR_ALIVE_AISKILL_CUSTOM_COMMANDING"; tooltip = "$STR_ALIVE_AISKILL_CUSTOM_COMMANDING_COMMENT"; defaultValue = """1"""; typeName = "NUMBER"; };
            class customSkillGeneral : Edit { property = "ALiVE_sys_aiskill_customSkillGeneral"; displayName = "$STR_ALIVE_AISKILL_CUSTOM_GENERAL"; tooltip = "$STR_ALIVE_AISKILL_CUSTOM_GENERAL_COMMENT"; defaultValue = """0.5"""; typeName = "NUMBER"; };
            // Hidden: Arma 3 ignores the endurance sub-skill. Kept, not removed, so a mission's saved value still loads
            class customSkillEndurance { property = "ALiVE_sys_aiskill_customSkillEndurance"; control = "ALiVE_HiddenAttribute"; defaultValue = """0.3"""; expression = "_this setVariable ['customSkillEndurance', _value, true];"; typeName = "NUMBER"; displayName = ""; };
            // Easier Enemies: on by default for hostile factions in a skill level. A mission saved before these
            // existed has no value for them and gets the same defaults (fnc_AIEasier, "start").
            class HDR_EASIER : ALiVE_ModuleSubTitle { property = "ALiVE_sys_aiskill_HDR_EASIER"; displayName = "$STR_ALIVE_AISKILL_HDR_EASIER"; ALiVE_showWhen[] = {{"skillTierFactions", "filled"}}; };
            class easierApplyTo : Combo
            {
                    property = "ALiVE_sys_aiskill_easierApplyTo";
                    displayName = "$STR_ALIVE_AISKILL_EASIER_APPLY";
                    tooltip = "$STR_ALIVE_AISKILL_EASIER_APPLY_COMMENT";
                    typeName = "STRING";
                    defaultValue = """enemies""";
                    expression = "_this setVariable ['easierApplyTo', _value, true];";
                    ALiVE_showWhen[] = {{"skillTierFactions", "filled"}};
                    class Values
                    {
                        class Enemies { name = "$STR_ALIVE_AISKILL_EASIER_APPLY_ENEMIES"; value = "enemies"; default = 1; };
                        class All { name = "$STR_ALIVE_AISKILL_EASIER_APPLY_ALL"; value = "all"; };
                        class Nobody { name = "$STR_ALIVE_AISKILL_EASIER_APPLY_NOBODY"; value = "nobody"; };
                    };
            };
            class easierScatter : Combo
            {
                    property = "ALiVE_sys_aiskill_easierScatter";
                    displayName = "$STR_ALIVE_AISKILL_EASIER_SCATTER";
                    tooltip = "$STR_ALIVE_AISKILL_EASIER_SCATTER_COMMENT";
                    typeName = "STRING";
                    defaultValue = """level""";
                    expression = "_this setVariable ['easierScatter', _value, true];";
                    ALiVE_showWhen[] = {{"skillTierFactions", "filled"}, {"easierApplyTo", "is", {"enemies", "all"}}};
                    class Values
                    {
                        class Level { name = "$STR_ALIVE_AISKILL_EASIER_BY_LEVEL"; value = "level"; default = 1; };
                        class Off { name = "$STR_ALIVE_OPT_OFF"; value = "0"; };
                        class Low { name = "$STR_ALIVE_OPT_LOW"; value = "0.01"; };
                        class Medium { name = "$STR_ALIVE_OPT_MEDIUM"; value = "0.02"; };
                        class High { name = "$STR_ALIVE_OPT_HIGH"; value = "0.04"; };
                    };
            };
            // No by default, also for a mission saved before it existed (fnc_AIEasier, "start")
            class easierVehicles : Combo
            {
                    property = "ALiVE_sys_aiskill_easierVehicles";
                    displayName = "$STR_ALIVE_AISKILL_EASIER_VEHICLES";
                    tooltip = "$STR_ALIVE_AISKILL_EASIER_VEHICLES_COMMENT";
                    typeName = "STRING";
                    defaultValue = """false""";
                    expression = "_this setVariable ['easierVehicles', _value, true];";
                    ALiVE_showWhen[] = {{"skillTierFactions", "filled"}, {"easierApplyTo", "is", {"enemies", "all"}}};
                    class Values
                    {
                        class No { name = "$STR_ALIVE_OPT_NO"; value = "false"; default = 1; };
                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                    };
            };
            class easierToughness : Combo
            {
                    property = "ALiVE_sys_aiskill_easierToughness";
                    displayName = "$STR_ALIVE_AISKILL_EASIER_TOUGHNESS";
                    tooltip = "$STR_ALIVE_AISKILL_EASIER_TOUGHNESS_COMMENT";
                    typeName = "STRING";
                    defaultValue = """level""";
                    expression = "_this setVariable ['easierToughness', _value, true];";
                    ALiVE_showWhen[] = {{"skillTierFactions", "filled"}, {"easierApplyTo", "is", {"enemies", "all"}}};
                    class Values
                    {
                        class Level { name = "$STR_ALIVE_AISKILL_EASIER_BY_LEVEL"; value = "level"; default = 1; };
                        class Unchanged { name = "$STR_ALIVE_AISKILL_EASIER_UNCHANGED"; value = "-1"; };
                        class Medium { name = "$STR_ALIVE_OPT_MEDIUM"; value = "0.7"; };
                        class Low { name = "$STR_ALIVE_OPT_LOW"; value = "0.1"; };
                    };
            };
            class easierSupplies : Combo
            {
                    property = "ALiVE_sys_aiskill_easierSupplies";
                    displayName = "$STR_ALIVE_AISKILL_EASIER_SUPPLIES";
                    tooltip = "$STR_ALIVE_AISKILL_EASIER_SUPPLIES_COMMENT";
                    typeName = "STRING";
                    defaultValue = """true""";
                    expression = "_this setVariable ['easierSupplies', _value, true];";
                    ALiVE_showWhen[] = {{"skillTierFactions", "filled"}, {"easierApplyTo", "is", {"enemies", "all"}}};
                    class Values
                    {
                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; default = 1; };
                        class No { name = "$STR_ALIVE_OPT_NO"; value = "false"; };
                    };
            };
            class HDR_BEHAVIOUR : ALiVE_ModuleSubTitle { property = "ALiVE_sys_aiskill_HDR_BEHAVIOUR"; displayName = "$STR_ALIVE_HDR_SOLDIER_BEHAVIOUR"; };
            // Soldiers of spawned ALiVE groups react to fire on their own; off by default. Set public: the
            // machine that owns a group (server or headless client) reads them from this module.
            class behaviourEnabled : Combo
            {
                    property = "ALiVE_sys_aiskill_behaviourEnabled";
                    displayName = "$STR_ALIVE_AISKILL_BEHAVIOUR";
                    tooltip = "$STR_ALIVE_AISKILL_BEHAVIOUR_COMMENT";
                    typeName = "STRING";
                    defaultValue = """false""";
                    expression = "_this setVariable ['behaviourEnabled', _value, true];";
                    class Values
                    {
                        class No { name = "$STR_ALIVE_OPT_NO"; value = "false"; default = 1; };
                        class Yes { name = "$STR_ALIVE_OPT_YES"; value = "true"; };
                    };
            };
            class behaviourMaxUnits : Combo
            {
                    property = "ALiVE_sys_aiskill_behaviourMaxUnits";
                    displayName = "$STR_ALIVE_AISKILL_BEHAVIOUR_MAX_UNITS";
                    tooltip = "$STR_ALIVE_AISKILL_BEHAVIOUR_MAX_UNITS_COMMENT";
                    typeName = "STRING";
                    defaultValue = """48""";
                    expression = "_this setVariable ['behaviourMaxUnits', _value, true];";
                    ALiVE_showWhen[] = {{"behaviourEnabled", "is", "true"}};
                    class Values
                    {
                        class U16 { name = "16"; value = "16"; };
                        class U32 { name = "32"; value = "32"; };
                        class U48 { name = "48"; value = "48"; default = 1; };
                        class U64 { name = "64"; value = "64"; };
                    };
            };
            class behaviourMaxEngaged : Combo
            {
                    property = "ALiVE_sys_aiskill_behaviourMaxEngaged";
                    displayName = "$STR_ALIVE_AISKILL_BEHAVIOUR_MAX_ENGAGED";
                    tooltip = "$STR_ALIVE_AISKILL_BEHAVIOUR_MAX_ENGAGED_COMMENT";
                    typeName = "STRING";
                    defaultValue = """180""";
                    expression = "_this setVariable ['behaviourMaxEngaged', _value, true];";
                    ALiVE_showWhen[] = {{"behaviourEnabled", "is", "true"}};
                    class Values
                    {
                        class S60 { name = "$STR_ALIVE_OPT_1_MINUTE"; value = "60"; };
                        class S120 { name = "$STR_ALIVE_OPT_2_MINUTES"; value = "120"; };
                        class S180 { name = "$STR_ALIVE_OPT_3_MINUTES"; value = "180"; default = 1; };
                        class S300 { name = "$STR_ALIVE_OPT_5_MINUTES"; value = "300"; };
                    };
            };
            class behaviourShareRange : Combo
            {
                    property = "ALiVE_sys_aiskill_behaviourShareRange";
                    displayName = "$STR_ALIVE_AISKILL_BEHAVIOUR_SHARE_RANGE";
                    tooltip = "$STR_ALIVE_AISKILL_BEHAVIOUR_SHARE_RANGE_COMMENT";
                    typeName = "STRING";
                    defaultValue = """300""";
                    expression = "_this setVariable ['behaviourShareRange', _value, true];";
                    ALiVE_showWhen[] = {{"behaviourEnabled", "is", "true"}};
                    class Values
                    {
                        class R0 { name = "$STR_ALIVE_OPT_OFF"; value = "0"; };
                        class R150 { name = "150 m"; value = "150"; };
                        class R300 { name = "300 m"; value = "300"; default = 1; };
                        class R500 { name = "500 m"; value = "500"; };
                    };
            };
            class ModuleDescription : ModuleDescription {};
        };
    };
};
