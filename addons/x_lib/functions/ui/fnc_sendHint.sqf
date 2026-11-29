/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_sendHint

Description:
Displays a hint on screen: the ALiVE logo, the module's name as a yellow title, then the
message. Every message a module shows a player goes through here, so players can tell at a
glance it is ALiVE talking and which part of it.

The message is structured text: <br/> breaks a line, and so does \n, so a message written for
a plain hint shows the same here. The title is shown as plain text, so a player's name can be
used as one.

Each player picks the text size, whether the logo shows and how long a hint stays up, in ALiVE's
Addon Options (#1173). Where the hint box sits and its size are the game's own (Options, Game, Layout).

Parameters:
String - The module sending the hint (used for a title)
String - The message to be sent
Bool - (optional) true to show it without the hint sound, for a readout that changes often

Returns:
Nothing

Examples:
(begin example)
    [ _module, _msg] call ALIVE_fnc_sendHint;
    [localize "STR_ALIVE_MARKER", "Free Draw Mode", true] call ALIVE_fnc_sendHint;
(end)

Author:
Tupolov
Jman

Peer Reviewed:

---------------------------------------------------------------------------- */

#include "\x\alive\addons\x_lib\script_component.hpp"
SCRIPT(sendHint);

params [["_module", "", [""]], ["_message", "", [""]], ["_silent", false, [false]]];

_module = ((_module regexReplace ["&", "&amp;"]) regexReplace ["<", "&lt;"]) regexReplace [">", "&gt;"];
_message = (_message regexReplace ["\\n", "<br/>"]) regexReplace [toString [10], "<br/>"];

// Each player's own choices, from ALiVE's Addon Options (main XEH_preInit): text size, the logo, and how long
// the hint stays up. A mission can force them through CBA's server settings.
private _size = missionNamespace getVariable ["ALiVE_prefHintSize", 1];
private _logo = missionNamespace getVariable ["ALiVE_prefHintLogo", true];
private _keep = missionNamespace getVariable ["ALiVE_prefHintDuration", 0];

private _logText = ["", format ["<br/><img size='%1' image='\x\alive\addons\UI\logo_alive_crop.paa' /><br/>", 7 * _size]] select _logo;
_logText = _logText + format ["<br/><t color='#ffff00' size='%1' shadow='1' shadowColor='#000000' align='center'>", _size] + _module + format ["</t><br/><br/><t align='left' size='%1'>", _size] + _message + "</t><br/><br/>";
if (_silent) then { hintSilent parseText _logText } else { hint parseText _logText };

// Clear it after the player's chosen time, unless a later ALiVE hint has taken its place by then
ALiVE_hintSerial = (missionNamespace getVariable ["ALiVE_hintSerial", 0]) + 1;
if (_keep > 0) then {
    [{ if (ALiVE_hintSerial == _this) then { hintSilent "" } }, ALiVE_hintSerial, _keep] call CBA_fnc_waitAndExecute;
};
