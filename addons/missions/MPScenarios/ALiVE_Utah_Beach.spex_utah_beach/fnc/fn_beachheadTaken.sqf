/*
    Author: Jman
    Date: 04/12/2026

    Description:
        Tells the player the beach is clear and the beachhead respawn is open. Sent by the server
        (initServer.sqf) to every machine.

    Parameter(s):
        NONE

    Returns:
        true if the card was shown [BOOL]
*/

if (!hasInterface) exitWith {false};

private _title = format ["<t size='1.5' color='#68a7b7' shadow='1'>%1</t><br/>", localize "STR_SPE_HINT_COALIVE_TITLE_UTAH"];
["openSideSmall", 0.4] call ALIVE_fnc_displayMenu;
["setSideSmallText", format ["%1<t>%2</t>", _title, localize "STR_SPE_HINT_COALIVE_BEACHHEAD_UTAH"]] call ALIVE_fnc_displayMenu;

true
