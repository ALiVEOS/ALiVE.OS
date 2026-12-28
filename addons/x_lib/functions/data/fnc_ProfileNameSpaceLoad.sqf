#include "\x\alive\addons\x_lib\script_component.hpp"
SCRIPT(ProfileNameSpaceLoad);

/* ----------------------------------------------------------------------------
Function: AliVE_fnc_ProfileNameSpaceLoad

Description:
Loads a Hash with given ID from to ProfileNameSpace

Parameters:
String: ID (f.e. "ALiVE_SYS_LOGISTICS")

Returns:
stored data for mission and ID, false (BOOL) if no data available

Examples:
(begin example)
_state = "ALiVE_SYS_LOGISTICS" call ALiVE_fnc_ProfileNameSpaceLoad
(end)

See Also:
ALiVE_fnc_ProfileNameSpaceSave

Author:
Highhead
Jman
---------------------------------------------------------------------------- */

if !(isServer) exitwith {};

private _id = _this;
private _result = false;
// Storage key includes `worldName` so copies of `mission.sqm` across
// map folders don't collide on the same profileNamespace entry. See
// 4990aaad for the parallel fix in sys_data + sys_player.
private _mission = format["ALiVE_%1_%2",missionName,worldName];

private _data = ["get", _mission] call ALiVE_fnc_storeFile;

_result = if (isnil "_data") then {false} else {[_data,_id,false] call ALiVE_fnc_HashGet};

// a copy: a change to it that is never saved would otherwise be written with the next save of anything else (#1367)
if (_result isEqualTypeAny [[], createHashMap]) then { _result = +_result };

_result