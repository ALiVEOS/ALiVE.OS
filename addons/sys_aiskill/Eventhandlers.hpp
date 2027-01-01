class Extended_Init_EventHandlers {
    class CAManBase {
        // in a class of its own: CBA lets a more specific class replace an entry of the same name, and with a bare
        // "init" here every mod that has one for its own soldiers (3CB Factions, 3CB BAF Units) switched this off for them
        class ADDON {
            init = "_this spawn ALiVE_fnc_AIskillSetter";
        };
    };
};

class Extended_PostInit_EventHandlers {
    class ADDON {
        init = QUOTE(call COMPILE_FILE(XEH_postInit));
    };
};
