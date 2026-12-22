class CfgHints
{
    class PREFIX
    {
        // Topic title (displayed only in topic listbox in Field Manual)
        displayName = "$STR_ALIVE_NAME_ALIVE_MOD";
        class ADDON
        {
            // Hint title, filled by arguments from 'arguments' param
            displayName = "$STR_ALIVE_OPCOM";
            // Optional hint subtitle, filled by arguments from 'arguments' param
            displayNameShort = "$STR_ALIVE_OPCOM";
            // Structured text, filled by arguments from 'arguments' param
            description = "$STR_ALIVE_OPCOM_COMMENT";
            // Optional structured text, filled by arguments from 'arguments' param (first argument is %11, see notes bellow), grey color of text
            tip = "$STR_ALIVE_OPCOM_USAGE";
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
        // Force Report (Jman, 27 Nov)
        class opcom_forcereport
        {
            displayName = "$STR_ALIVE_OPCOM_HINT_FORCE";
            displayNameShort = "$STR_ALIVE_OPCOM_HINT_FORCE_SHORT";
            description = "$STR_ALIVE_OPCOM_HINT_FORCE_DESC";
            tip = "$STR_ALIVE_OPCOM_HINT_FORCE_TIP";
            arguments[] = {};
            image = "x\alive\addons\ui\logo_alive_square.paa";
            noImage = false;
        };
        // Digging and filling in trenches with the Fieldworks module (#1264)
        class opcom_fieldworks
        {
            displayName = "$STR_ALIVE_FIELDWORKS_HINT";
            displayNameShort = "$STR_ALIVE_FIELDWORKS_HINT_SHORT";
            description = "$STR_ALIVE_FIELDWORKS_HINT_DESC";
            tip = "$STR_ALIVE_FIELDWORKS_HINT_TIP";
            arguments[] = {};
            image = "x\alive\addons\ui\logo_alive_square.paa";
            noImage = false;
        };
        // Finish Preparations Now and Ask for More Time (#1232)
        class opcom_timing
        {
            displayName = "$STR_ALIVE_OPCOM_HINT_TIMING";
            displayNameShort = "$STR_ALIVE_OPCOM_HINT_TIMING_SHORT";
            description = "$STR_ALIVE_OPCOM_HINT_TIMING_DESC";
            tip = "$STR_ALIVE_OPCOM_HINT_TIMING_TIP";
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

