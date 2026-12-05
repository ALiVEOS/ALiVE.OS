/*
    Author: Jman
    Date: 04/12/2026

    Description:
        Types the mission's opening lines on screen, the way Operation Cobra does.

    Parameter(s):
        NONE

    Returns:
        true once the effect is started [BOOL]
*/

if (!hasInterface) exitWith {false};

[] spawn {
    sleep 2;
    [
        [
            [localize "STR_SPE_INTRO_COALIVE_TITLE_UTAH", "<t align = 'left' shadow = '1' size = '1' font='Nimbus_Mono'>%1</t><br/>"],
            [localize "STR_SPE_INTRO_COALIVE_PLACE_UTAH", "<t align = 'left' shadow = '1' size = '0.7' font='Nimbus_Mono'>%1</t><br/>"],
            [localize "STR_SPE_INTRO_COALIVE_TASK_UTAH", "<t align = 'left' shadow = '1' size = '0.5' font='Nimbus_Mono'>%1</t><br/>", 15]
        ]
    ] spawn SPE_fnc_typeText_WW2;
};

true
