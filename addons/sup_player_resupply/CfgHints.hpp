class CfgHints
{
    class PREFIX
    {
        // Topic title (displayed only in topic listbox in Field Manual)
        displayName = "$STR_ALIVE_NAME_ALIVE_MOD";
        class ADDON
        {
            // Hint title, filled by arguments from 'arguments' param
            displayName = "$STR_ALIVE_NAME_LOGISTICS_RESUPPLY";
            // Optional hint subtitle, filled by arguments from 'arguments' param
            displayNameShort = "$STR_ALIVE_WIN_PLAYER_RESUPPLY_REQUESTS";
            // Structured text, filled by arguments from 'arguments' param
            description = "$STR_ALIVE_WIN_LETS_PLAYERS_SUBMIT_REQUESTS_FOR_VEHICLES_EQ";
            // Optional structured text, filled by arguments from 'arguments' param (first argument is %11, see notes bellow), grey color of text
            tip = "$STR_ALIVE_WIN_THE_DELIVERY_TYPE_DETERMINES_AVAILABLE_CAPAC";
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
        // Logistics Hub (#1091)
        class sup_logistics_hub
        {
            displayName = "$STR_ALIVE_NAME_LOGISTICS_HUBS";
            displayNameShort = "$STR_ALIVE_WIN_COLLECTING_A_REQUISITION_AT_A_HUB";
            description = "$STR_ALIVE_WIN_A_LOGISTICS_HUB_IS_A_DEPOT_THE_MISSION_HAS_P";
            tip = "$STR_ALIVE_WIN_IF_THE_TABLET_SAYS_YOU_ARE_NOT_AT_A_HUB_STAN";
            arguments[] = {};
            image = "x\alive\addons\ui\logo_alive_square.paa";
            noImage = false;
        };
        // Trade In at a hub, a towed gun included (#1145), and where a collection is set down
        class sup_logistics_hub_tradein
        {
            displayName = "$STR_ALIVE_HUB_HINT_TRADE";
            displayNameShort = "$STR_ALIVE_HUB_HINT_TRADE_SHORT";
            description = "$STR_ALIVE_HUB_HINT_TRADE_DESC";
            tip = "$STR_ALIVE_HUB_HINT_TRADE_TIP";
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

