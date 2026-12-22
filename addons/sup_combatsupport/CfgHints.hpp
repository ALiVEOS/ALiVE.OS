class CfgHints
{
    class PREFIX
    {
        // Topic title (displayed only in topic listbox in Field Manual)
        displayName = "$STR_ALIVE_NAME_ALIVE_MOD";
        class ADDON
        {
            // Hint title, filled by arguments from 'arguments' param
            displayName = "$STR_ALIVE_NAME_COMBAT_SUPPORT";
            // Optional hint subtitle, filled by arguments from 'arguments' param
            displayNameShort = "$STR_ALIVE_WIN_CAS_OS_TRANSPORT";
            // Structured text, filled by arguments from 'arguments' param
            description = "$STR_ALIVE_WIN_COMBAT_SUPPORT_PROVIDES_AN_INTERFACE_FOR_PLA";
            // Optional structured text, filled by arguments from 'arguments' param (first argument is %11, see notes bellow), grey color of text
            tip = "$STR_ALIVE_WIN_SUPPORT_MAY_TAKE_SOME_TIME_TO_ARRIVE_ON_STAT";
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
        // Ground Transport on a road patrol (#1146)
        class sup_ground_patrol
        {
            displayName = "$STR_ALIVE_CS_HINT_GROUNDPATROL";
            displayNameShort = "$STR_ALIVE_CS_HINT_GROUNDPATROL_SHORT";
            description = "$STR_ALIVE_CS_HINT_GROUNDPATROL_DESC";
            tip = "$STR_ALIVE_CS_HINT_GROUNDPATROL_TIP";
            arguments[] = {};
            image = "x\alive\addons\ui\logo_alive_square.paa";
            noImage = false;
        };
        // An escort for a transport, behind it or ahead of it (#1135)
        class sup_transport_escort
        {
            displayName = "$STR_ALIVE_CS_HINT_ESCORT";
            displayNameShort = "$STR_ALIVE_CS_HINT_ESCORT_SHORT";
            description = "$STR_ALIVE_CS_HINT_ESCORT_DESC";
            tip = "$STR_ALIVE_CS_HINT_ESCORT_TIP";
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

