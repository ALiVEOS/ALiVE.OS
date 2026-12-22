class CfgHints
{
    class PREFIX
    {
        // Topic title (displayed only in topic listbox in Field Manual)
        displayName = "$STR_ALIVE_NAME_ALIVE_MOD";
        class ADDON
        {
            // Hint title, filled by arguments from 'arguments' param
            displayName = "$STR_ALIVE_NAME_C2ISTAR_GROUP_MANAGER";
            // Optional hint subtitle, filled by arguments from 'arguments' param
            displayNameShort = "$STR_ALIVE_WIN_MISSIONS_AND_TASKS";
            // Structured text, filled by arguments from 'arguments' param
            description = "$STR_ALIVE_WIN_LETS_PLAYERS_MANAGE_THE_PLAYER_AND_AI_GROUPS";
            // Optional structured text, filled by arguments from 'arguments' param (first argument is %11, see notes bellow), grey color of text
            tip = "";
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
        // Recruits gaining experience (#1148)
        class sup_recruit_experience
        {
            displayName = "$STR_ALIVE_RECRUIT_HINT_XP";
            displayNameShort = "$STR_ALIVE_RECRUIT_HINT_XP_SHORT";
            description = "$STR_ALIVE_RECRUIT_HINT_XP_DESC";
            tip = "$STR_ALIVE_RECRUIT_HINT_XP_TIP";
            arguments[] = {};
            image = "x\alive\addons\ui\logo_alive_square.paa";
            noImage = false;
        };
        // A squad member's whole inventory (#1148)
        class sup_recruit_inventory
        {
            displayName = "$STR_ALIVE_RECRUIT_HINT_INV";
            displayNameShort = "$STR_ALIVE_RECRUIT_HINT_INV_SHORT";
            description = "$STR_ALIVE_RECRUIT_HINT_INV_DESC";
            tip = "$STR_ALIVE_RECRUIT_HINT_INV_TIP";
            arguments[] = {};
            image = "x\alive\addons\ui\logo_alive_square.paa";
            noImage = false;
        };
        // Travelling between rally points, and a squad leader's own rally point
        class sup_rally_travel
        {
            displayName = "$STR_ALIVE_RALLY_HINT";
            displayNameShort = "$STR_ALIVE_RALLY_HINT_SHORT";
            description = "$STR_ALIVE_RALLY_HINT_DESC";
            tip = "$STR_ALIVE_RALLY_HINT_TIP";
            arguments[] = {};
            image = "x\alive\addons\ui\logo_alive_square.paa";
            noImage = false;
        };
        // Leader rally point options: one per squad, kept, respawn (#1235)
        class sup_rally_leader
        {
            displayName = "$STR_ALIVE_RALLY_LEADER_HINT";
            displayNameShort = "$STR_ALIVE_RALLY_LEADER_HINT_SHORT";
            description = "$STR_ALIVE_RALLY_LEADER_HINT_DESC";
            tip = "$STR_ALIVE_RALLY_LEADER_HINT_TIP";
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

