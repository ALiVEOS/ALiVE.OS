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
        scope = 2;
        displayName = "$STR_ALIVE_TOUR";
        function = "ALIVE_fnc_tourInit";
        author = MODULE_AUTHOR;
        functionPriority = 250;
        isGlobal = 1;
        icon = "x\alive\addons\sys_tour\icon_sys_tour.paa";
        picture = "x\alive\addons\sys_tour\icon_sys_tour.paa";
        class Attributes : AttributesBase
        {
            // Hidden: nothing reads Enable Debug, and the tour has no debug output for it to switch
            // on. Kept, not removed, so a mission's saved value still loads.
            // The module has no settings to show. A section header with no text is a spacer: it draws nothing itself,
            // but it is what puts the ALiVE logo row, with the button for the module's docs page, in the window.
            class HDR_HELP : ALiVE_ModuleSubTitle { property = "ALiVE_sys_tour_HDR_HELP"; displayName = " "; };
            class debug { property = "ALiVE_sys_tour_debug"; control = "ALiVE_HiddenAttribute"; defaultValue = """false"""; expression = "_this setVariable ['debug', _value, true];"; typeName = "STRING"; displayName = ""; };
            class ModuleDescription : ModuleDescription {};
        };
    };
};
