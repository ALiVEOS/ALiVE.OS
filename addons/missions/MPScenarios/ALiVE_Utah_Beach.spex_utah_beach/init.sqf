/*
* Filename:
* init.sqf
*
* Description:
* Executed on every machine when the mission starts (before the briefing screen).
*
* Author: Jman
* Creation date: 04/12/2026
*
// ====================================================================================
*/

["| Utah Beach - Executing init.sqf..."] call ALiVE_fnc_dump;

if (!hasInterface) exitWith {};

// The beach is 2 km from the ship, so allow enough view distance to see it, but no more
if (viewDistance > 2000) then {
    setViewDistance 2000;
};
if ((getObjectViewDistance select 0) > 1600) then {
    setObjectViewDistance 1600;
};
setTerrainGrid 3.125;

// The cards that explain how the landing works, once ALiVE has loaded the player
[] spawn {
    private _start = time;
    waitUntil { (player getVariable ["alive_sys_player_playerloaded", false]) || ((time - _start) > 10) };
    sleep 20;

    private _title = format ["<t size='1.5' color='#68a7b7' shadow='1'>%1</t><br/>", localize "STR_SPE_HINT_COALIVE_TITLE_UTAH"];
    {
        ["openSideSmall", 0.4] call ALIVE_fnc_displayMenu;
        ["setSideSmallText", format ["%1<t>%2</t>", _title, localize _x]] call ALIVE_fnc_displayMenu;
        sleep 15;
    } forEach [
        "STR_SPE_HINT_COALIVE_BOATS_UTAH",
        "STR_SPE_HINT_COALIVE_WAVES_UTAH",
        "STR_SPE_HINT_COALIVE_RESPAWN_UTAH"
    ];
};
