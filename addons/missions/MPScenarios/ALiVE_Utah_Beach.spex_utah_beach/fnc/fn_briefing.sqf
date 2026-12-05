/*
    Author: Jman
    Date: 04/12/2026

    Description:
        Adds the briefing to the map screen. Records are added last first, so they read
        Situation, Mission, Execution, Mods needed from the top.

    Parameter(s):
        NONE

    Returns:
        true once the briefing is added [BOOL]
*/

if (!hasInterface) exitWith {false};

[] spawn {
    waitUntil { !isNull player };

    player createDiaryRecord [
        "Diary", [localize "STR_SPE_BRIEFING_COALIVE_MODS_TITLE_UTAH", localize "STR_SPE_BRIEFING_COALIVE_MODS_UTAH"]
    ];
    player createDiaryRecord [
        "Diary", [localize "STR_A3_Diary_Execution_title", localize "STR_SPE_BRIEFING_COALIVE_EXECUTION_UTAH"]
    ];
    player createDiaryRecord [
        "Diary", [localize "STR_A3_Diary_Mission_title", localize "STR_SPE_BRIEFING_COALIVE_MISSION_UTAH"]
    ];
    player createDiaryRecord [
        "Diary", [localize "STR_A3_Diary_Situation_title", localize "STR_SPE_BRIEFING_COALIVE_SITUATION_UTAH"]
    ];
};

true
