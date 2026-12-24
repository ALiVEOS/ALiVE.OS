#include "\x\alive\addons\sys_orbatcreator\script_component.hpp"
SCRIPT(fsImportCategoryNotes);

/* ----------------------------------------------------------------------------
Function: ALiVE_fnc_fsImportCategoryNotes

Description:
Notes about the group categories of a faction that ALiVE places nothing from.
Categories of a mod's own keep their name on import, and ALiVE only places from them
when one of its own categories is redirected there. A second note says how to do that
when the faction has no groups in Infantry (#1338).

Parameters:
    _faction - HASHMAP - a studio faction
    _label - STRING - the faction's name in the notes
    _only - ARRAY - optional: look at these categories only (after a merge)

Returns:
    ARRAY - of STRING, empty when there is nothing to say

Examples:
    (begin example)
    _notes append ([_incoming, "MY_FACTION"] call ALiVE_fnc_fsImportCategoryNotes);
    (end)

See Also:
    ALiVE_fnc_fsImportFaction, ALiVE_fnc_fsImportMerge, ALiVE_fnc_fsAliveCheck

Author:
    Jman
---------------------------------------------------------------------------- */

#include "\x\alive\addons\sys_orbatcreator\fs_defines.hpp"

params [["_faction", createHashMap, [createHashMap]], ["_label", "", [""]], "_only"];

// ALiVE places nothing for civilian factions by category
if ((_faction getOrDefault ["side", 1]) == 3) exitWith { [] };

private _notes = [];
private _checks = [_faction] call ALiVE_fnc_fsAliveCheck;
// with the ALiVE block switched off no redirect is exported
private _hook = (_faction getOrDefault ["alive", createHashMap]) getOrDefault ["hook", true];
private _targets = (_checks select { _hook && {(_x select 1) isEqualTo "redirect"} }) apply { _x select 3 };
private _unused = [];
{
    private _cat = _y getOrDefault ["category", ""];
    if ((_y getOrDefault ["members", []]) isNotEqualTo [] && {!(_cat in FS_ALIVE_CATEGORIES)} && {!(_cat in _targets)} && {isNil "_only" || {_cat in _only}}) then { _unused pushBackUnique _cat };
} forEach (_faction getOrDefault ["groups", createHashMap]);
if (_unused isNotEqualTo []) then {
    _unused sort true;
    _notes pushBack format [localize "STR_ALIVE_FS_N_CAT_UNUSED", _label, _unused joinString ", "];
    private _infantry = (_checks select { (_x select 0) isEqualTo "Infantry" }) param [0, ["Infantry", "none"]];
    if !((_infantry select 1) isEqualTo "ok" || {_hook && {(_infantry select 1) isEqualTo "redirect"}}) then {
        _notes pushBack format [localize "STR_ALIVE_FS_N_CAT_NO_INFANTRY", _label, localize "STR_ALIVE_FS_A_SEC_REDIRECTS", localize "STR_ALIVE_FS_A_REDIR_TO"];
    };
};

_notes
