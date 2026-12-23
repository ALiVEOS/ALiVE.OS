#include "script_component.hpp"
SCRIPT(presetFit);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_presetFit

Description:
Puts a line of text on a control of the preset windows and makes it fit.

The windows are laid out as a share of the screen, but the game's own text grows
with the interface size and is longer in some languages than in others, so a line
that fits in English could lose its end in French or Russian. The text is set at a
size that keeps its share of the screen, and made smaller when it is still wider
than the control, down to two thirds of that.

Place the control first: the text is measured against its width.

Parameters:
    CONTROL - a text line or a button
    STRING - the text

Returns:
    Nothing

Examples:
    (begin example)
    [_title, localize "STR_ALIVE_PRESETS_NEEDS_TITLE"] call ALIVE_fnc_presetFit;
    (end)

See Also:
    ALIVE_fnc_presetChoose, ALIVE_fnc_presetNeeds

Author:
    Jman
---------------------------------------------------------------------------- */

params [["_ctrl", controlNull, [controlNull]], ["_text", "", [""]]];

if (isNull _ctrl) exitWith {};

private _size = 0.022 * safezoneH;
private _font = getText (configFile >> ctrlClassName _ctrl >> "font");
if (_font isEqualTo "") then { _font = "RobotoCondensed" };

// the game leaves a small gap at each end of a line, about a third of the text's height
private _room = ((ctrlPosition _ctrl) select 2) - 0.7 * _size;
private _wide = _text getTextWidth [_font, _size];
if (_wide > _room && {_wide > 0}) then { _size = _size * ((_room / _wide) max 0.66) };

_ctrl ctrlSetFontHeight _size;
_ctrl ctrlSetText _text;
