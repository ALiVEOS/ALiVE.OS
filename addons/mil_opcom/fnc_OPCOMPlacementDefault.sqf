#include "\x\alive\addons\mil_opcom\script_component.hpp"
SCRIPT(OPCOMPlacementDefault);
/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_OPCOMPlacementDefault

Description:
A placement area's readiness or reserve setting left blank or at Default (#1155): the
value the AI Commander it is synced to sets for its placement areas, else the module's
own built-in default. Only a commander on the area's side counts. Read straight off the commander's attributes, which are set as
the mission starts, so this does not wait on the commander's init. With more than one
commander synced, the first that sets the value is used.

Parameters:
Object - the placement module (Military Placement, Civ Obj. or their Custom versions)
String - the setting, e.g. "readinessLevel"; the commander's is that name + "Default"
String - the built-in default, used when no synced commander sets it

Returns:
String - the value to use

Author:
Jman
---------------------------------------------------------------------------- */

params [["_placement", objNull, [objNull]], ["_what", "", [""]], ["_fallback", "", [""]]];

if (isNull _placement || {_what == ""}) exitWith { _fallback };

// Only a commander on the placement area's side counts (friznit on Discord, 1 Dec): a BLUE commander synced to a
// RED area to give it objectives must not set how alert the RED groups are. Sides come from the factions'
// config; an area or commander whose side can't be read is not filtered, as before.
private _sideOf = { getNumber (configFile >> "CfgFactionClasses" >> _this >> "side") };
private _faction = format ["%1", _placement getVariable ["faction", ""]];
private _side = if (_faction != "" && {isClass (configFile >> "CfgFactionClasses" >> _faction)}) then { _faction call _sideOf } else { -1 };

private _value = "";
{
    if (_value == "" && {typeOf _x == "ALiVE_mil_OPCOM"}) then {
        private _cmd = _x;
        private _sides = [];
        if (_side >= 0) then {
            // the commander's own rule (fnc_OPCOM init): the Factions picks, else the old single slots, else BLU_F
            private _ok = { _this select { _x isEqualType "" && {_x != ""} && {_x != "NONE"} } };
            private _list = (([_cmd getVariable ["factions", []]] call ALiVE_fnc_parseArrayFromString)
                + ([_cmd getVariable ["factionsManual", []]] call ALiVE_fnc_parseArrayFromString)) call _ok;
            if (_list isEqualTo []) then { _list = (["faction1","faction2","faction3","faction4"] apply { _cmd getVariable [_x, ""] }) call _ok };
            if (_list isEqualTo []) then { _list = ["BLU_F"] };
            { if (isClass (configFile >> "CfgFactionClasses" >> _x)) then { _sides pushBackUnique (_x call _sideOf) } } forEach _list;
        };
        if (_side < 0 || {_sides isEqualTo []} || {_side in _sides}) then {
            _value = format ["%1", _cmd getVariable [_what + "Default", ""]];
        };
    };
} forEach (synchronizedObjects _placement);

if (_value == "") then { _fallback } else { _value }
