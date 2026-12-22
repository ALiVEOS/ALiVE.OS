class CfgHints
{
    class PREFIX
    {
        // Topic title (displayed only in topic listbox in Field Manual)
        displayName = "$STR_ALIVE_NAME_ALIVE_MOD";
        class ADDON
        {
            // Hint title, filled by arguments from 'arguments' param
            displayName = "$STR_ALIVE_NAME_ALIVE_MISSIONS";
            // Optional hint subtitle, filled by arguments from 'arguments' param
            displayNameShort = "$STR_ALIVE_WIN_HOW_TO_PLAY_ALIVE";
            // Structured text, filled by arguments from 'arguments' param
            description = "$STR_ALIVE_WIN_SCENARIOS_BUILT_WITH_ALIVE_CAN_BE_PLAYED_JUS";
            // Optional structured text, filled by arguments from 'arguments' param (first argument is %11, see notes bellow), grey color of text
            tip = "$STR_ALIVE_WIN_REQUEST_AN_AUTO_GENERATED_TASK_FROM_THE_AI_C";
            arguments[] = {
                {{"getOver"}},  // Double nested array means assigned key (will be specially formatted)
                {"name"},       // Nested array means element (specially formatted part of text)
                "name player"   // Simple string will be simply compiled and called
                                // String is used as a link to localization database in case it starts by str_
            };
            // Optional image
            image = "x\alive\addons\ui\logo_alive_square.paa";
            // optional parameter for not showing of image in context hint in mission (default false))
            noImage = false;
        };
        class ALiVE_access
        {
            displayName = "$STR_ALIVE_HINT_ACCESS_TITLE";
            displayNameShort = "$STR_ALIVE_HINT_ACCESS_SHORT";
            description = "$STR_ALIVE_HINT_ACCESS_DESC";
            tip = "$STR_ALIVE_HINT_ACCESS_TIP";
            arguments[] = {};
            image = "x\alive\addons\ui\logo_alive_square.paa";
            noImage = false;
        };
        class ALiVE_campGroups
        {
            displayName = "$STR_ALIVE_HINT_CAMPS_TITLE";
            displayNameShort = "$STR_ALIVE_HINT_CAMPS_SHORT";
            description = "$STR_ALIVE_HINT_CAMPS_DESC";
            tip = "$STR_ALIVE_HINT_CAMPS_TIP";
            arguments[] = {};
            image = "x\alive\addons\ui\logo_alive_square.paa";
            noImage = false;
        };
        class ALiVE_killBox
        {
            displayName = "$STR_ALIVE_HINT_KILLBOX_TITLE";
            displayNameShort = "$STR_ALIVE_HINT_KILLBOX_SHORT";
            description = "$STR_ALIVE_HINT_KILLBOX_DESC";
            tip = "$STR_ALIVE_HINT_KILLBOX_TIP";
            arguments[] = {};
            image = "x\alive\addons\ui\logo_alive_square.paa";
            noImage = false;
        };
        class ALiVE_rejoinPass
        {
            displayName = "$STR_ALIVE_HINT_REJOIN_TITLE";
            displayNameShort = "$STR_ALIVE_HINT_REJOIN_SHORT";
            description = "$STR_ALIVE_HINT_REJOIN_DESC";
            tip = "$STR_ALIVE_HINT_REJOIN_TIP";
            arguments[] = {};
            image = "x\alive\addons\ui\logo_alive_square.paa";
            noImage = false;
        };
        class ALiVE_aceC2istar
        {
            displayName = "$STR_ALIVE_HINT_ACEC2_TITLE";
            displayNameShort = "$STR_ALIVE_HINT_ACEC2_SHORT";
            description = "$STR_ALIVE_HINT_ACEC2_DESC";
            tip = "$STR_ALIVE_HINT_ACEC2_TIP";
            arguments[] = {};
            image = "x\alive\addons\ui\logo_alive_square.paa";
            noImage = false;
        };
        class ALiVE_modConflicts
        {
            displayName = "$STR_ALIVE_HINT_MODCONFLICTS_TITLE";
            displayNameShort = "$STR_ALIVE_HINT_MODCONFLICTS_SHORT";
            description = "$STR_ALIVE_HINT_MODCONFLICTS_DESC";
            tip = "$STR_ALIVE_HINT_MODCONFLICTS_TIP";
            arguments[] = {};
            image = "x\alive\addons\ui\logo_alive_square.paa";
            noImage = false;
        };
    };
};

/*

    First item from arguments field in config is inserted in text via variable %11, second item via %12, etc.
    Variables %1 - %10 are hardcoded:
         %1 - small empty line
         %2 - bullet (for item in list)
         %3 - highlight start
         %4 - highlight end
         %5 - warning color formated for using in structured text tag
         %6 - BLUFOR color attribute
         %7 - OPFOR color attribute
         %8 - Independent color attribute
         %9 - Civilian color attribute
         %10 - Unknown side color attribute
    color formated for using in structured text is string: "color = 'given_color'"
*/

