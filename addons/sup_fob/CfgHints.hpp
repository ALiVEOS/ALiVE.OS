class CfgHints
{
    class PREFIX
    {
        // Topic title (displayed only in topic listbox in Field Manual)
        displayName = "$STR_ALIVE_NAME_ALIVE_MOD";
        // Putting up a FOB from its kit, and the FOB types a mission can offer
        class sup_fob_deploy
        {
            displayName = "$STR_ALIVE_FOB_HINT_DEPLOY";
            displayNameShort = "$STR_ALIVE_FOB_HINT_DEPLOY_SHORT";
            description = "$STR_ALIVE_FOB_HINT_DEPLOY_DESC";
            tip = "$STR_ALIVE_FOB_HINT_DEPLOY_TIP";
            arguments[] = {};
            image = "x\alive\addons\ui\logo_alive_square.paa";
            noImage = false;
        };
        // The Build Menu: favourites, placing one after another, tiers
        class sup_fob_build
        {
            displayName = "$STR_ALIVE_FOB_HINT_BUILD";
            displayNameShort = "$STR_ALIVE_FOB_HINT_BUILD_SHORT";
            description = "$STR_ALIVE_FOB_HINT_BUILD_DESC";
            tip = "$STR_ALIVE_FOB_HINT_BUILD_TIP";
            arguments[] = {};
            image = "x\alive\addons\ui\logo_alive_square.paa";
            noImage = false;
        };
        // Supply, the FOB Arsenal, enemy capture and repair
        class sup_fob_hold
        {
            displayName = "$STR_ALIVE_FOB_HINT_HOLD";
            displayNameShort = "$STR_ALIVE_FOB_HINT_HOLD_SHORT";
            description = "$STR_ALIVE_FOB_HINT_HOLD_DESC";
            tip = "$STR_ALIVE_FOB_HINT_HOLD_TIP";
            arguments[] = {};
            image = "x\alive\addons\ui\logo_alive_square.paa";
            noImage = false;
        };
        // Players taking an enemy FOB on foot (#1303)
        class sup_fob_capture
        {
            displayName = "$STR_ALIVE_FOB_HINT_CAPTURE";
            displayNameShort = "$STR_ALIVE_FOB_HINT_CAPTURE_SHORT";
            description = "$STR_ALIVE_FOB_HINT_CAPTURE_DESC";
            tip = "$STR_ALIVE_FOB_HINT_CAPTURE_TIP";
            arguments[] = {};
            image = "x\alive\addons\ui\logo_alive_square.paa";
            noImage = false;
        };
    };
};

/*
    Variables %1 - %4: %1 small empty line, %2 bullet, %3 highlight start, %4 highlight end
*/
