#include "script_component.hpp"
SCRIPT(presetShare);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_presetShare

Description:
Puts the scenario's ALiVE setup on the clipboard as a preset, and says what went
into it.

This is the whole of sharing for now: copy, and paste it wherever you like. The
message names how many modules and settings were taken and what was left out, so
a preset that quietly lost a commander's area marker says so on the way past
rather than on somebody else's map a week later.

Parameters:
    None.

Returns:
    STRING - the preset text, also on the clipboard, or "" if there was nothing
    to share

Examples:
    (begin example)
    [] call ALIVE_fnc_presetShare;
    (end)

See Also:
    ALIVE_fnc_presetCollect, ALIVE_fnc_presetSerialize

Author:
    Jman
---------------------------------------------------------------------------- */

params [["_choice", [], [[]]]];

if (!is3DEN) exitWith { "" };

// Nothing chosen means everything, which is what the right click entry asks for.
// The window hands over two lists instead, so somebody can share part of what is
// in front of them.
([_choice] call ALIVE_fnc_presetCollect) params ["_preset", "_report"];
_report params [["_modules", 0], ["_settings", 0], ["_links", 0], ["_dropped", []], ["_mods", []], ["_missing", []], ["_squads", 0], ["_squadsLeftOut", 0]];

if (count _preset == 0) exitWith {
    [localize "STR_ALIVE_PRESETS_UI_NO_MODULES", 1, 8] call BIS_fnc_3DENNotification;
    ""
};

private _text = _preset call ALIVE_fnc_presetSerialize;
if (_text isEqualTo "") exitWith {
    [localize "STR_ALIVE_PRESETS_UI_NOT_WRITTEN", 2, 10] call BIS_fnc_3DENNotification;
    ""
};

copyToClipboard _text;

private _msg = format [localize "STR_ALIVE_PRESETS_SHARE_COPIED", _modules, _settings, _links, count _text];

private _areas = count (_preset param [7, []]);
if (_areas > 0) then {
    _msg = _msg + " " + format [localize "STR_ALIVE_PRESETS_SAY_AREAS", _areas];
};
// Said here because nothing else would tell anybody: placed on this same map, a
// preset goes straight back where it was taken from, with no click. Without the
// layout only the areas have somewhere to go back to; the modules go in a row.
if (count ((_preset select 2) param [6, []]) > 0) then {
    _msg = _msg + " " + (if (_choice param [2, true]) then {
        format [localize "STR_ALIVE_PRESETS_SHARE_HOME", worldName]
    } else {
        format [localize "STR_ALIVE_PRESETS_SHARE_HOME_AREAS", worldName]
    });
};
if (_squads > 0) then {
    _msg = _msg + " " + format [localize "STR_ALIVE_PRESETS_SAY_SQUADS", _squads];
};
if (_squadsLeftOut > 0) then {
    _msg = _msg + " " + format [localize "STR_ALIVE_PRESETS_SHARE_DRONES", _squadsLeftOut];
};
if (count _dropped > 0) then {
    _msg = _msg + " " + format [localize "STR_ALIVE_PRESETS_SHARE_LEFT_OUT", _dropped joinString ", "];
};
// Named by a setting and not carried, which is why that setting was left out.
// Saying only that the setting went would leave the person guessing at the cause.
if (count _missing > 0) then {
    _msg = _msg + " " + format [localize "STR_ALIVE_PRESETS_SHARE_AREAS_GONE", _missing joinString ", "];
};
if (count _mods > 0) then {
    _msg = _msg + " " + format [localize "STR_ALIVE_PRESETS_SHARE_EXPECTS", _mods joinString ", "];
};

[_msg, 0, 12] call BIS_fnc_3DENNotification;
["ALIVE_fnc_presetShare - %1", _msg] call ALiVE_fnc_dump;
["ALIVE_fnc_presetShare - %1", _text] call ALiVE_fnc_dump;

_text
