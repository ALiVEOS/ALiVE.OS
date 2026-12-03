/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_mainMenuLogo

Description:
    Shows the gold Arma 3 logo on the main menu for a profile that has beaten
    Arma Invaders. The game only does this when no mod adds controls to the
    main menu, and ALiVE adds its own logos there, so with ALiVE loaded the
    logo stayed white. This does what the game's own main menu script does:
    if the profile stopped the invasion and has not turned Arma Invaders off,
    the Logo / LogoApex pictures are given the gold texture.

    Called straight from the onLoad of ALiVE's main menu logo, before the
    game's own script picks which of the two logos to show, so both get the
    gold texture and the hidden one stays hidden. With a mod's controls on
    the menu that script never sets the logo itself, so nothing changes it
    back.

Parameters:
    0: CONTROL - any control on the main menu

Returns:
    Nothing

Examples:
    (begin example)
    [_ctrl] call (uiNamespace getVariable "ALIVE_fnc_mainMenuLogo");
    (end)

Author:
    Jman
---------------------------------------------------------------------------- */

params [["_ctrl", controlNull, [controlNull]]];
disableSerialization;

if !(profileNamespace getVariable ["BIN_ArmaInvasionStopped", false]) exitWith {};
if (profileNamespace getVariable ["BIN_ArmaInvadersOff", false]) exitWith {};

private _display = ctrlParent _ctrl;
if (isNull _display) exitWith {};

{
    if ((ctrlClassName _x) in ["Logo", "LogoApex"]) then {
        _x ctrlSetText "\A3\Ui_f\data\Logos\arma3_special_ca";
        diag_log format ["ALiVE - main menu: gold Arma 3 logo set on %1 (this profile beat Arma Invaders)", ctrlClassName _x];
    };
} forEach (allControls _display);
