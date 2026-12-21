#include "\x\alive\addons\x_lib\script_component.hpp"
SCRIPT(bareRoofModel);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_bareRoofModel
Description:
Which places of a building's model are open to the sky with nothing at knee or
chest height beside them. The roof and walls belong to the model, so it's worked
out once for each model, from the first building that needs it.

A big building takes several milliseconds, so the work can be spread: give a
time limit and call again until it says it's done.

Parameters:
Object - Building
Number - Seconds this call may spend, or -1 to finish now (default -1)

Returns:
Array - [Bool done, Array open indices so far, Number places checked so far]

Examples:
(begin example)
([_building, 0.002] call ALIVE_fnc_bareRoofModel) params ["_done", "_open", "_checked"];
(end)

See Also:
- <ALIVE_fnc_bareRoofPositions>

Author:
Jman
---------------------------------------------------------------------------- */

params [["_building", objNull, [objNull]], ["_limit", -1, [0]]];

if (isNil "ALiVE_bareRoofModels") then { ALiVE_bareRoofModels = createHashMap };
private _name = (getModelInfo _building) param [1, ""];
if (_name == "") then { _name = typeOf _building };
// A wreck or a simple object may have no places, which says nothing about the others of its model
private _all = _building buildingPos -1;
if (_all isEqualTo []) exitWith { ALiVE_bareRoofModels getOrDefault [_name, [true, [], 0]] };
private _known = ALiVE_bareRoofModels getOrDefault [_name, [false, [], 0], true];
if (_known select 0) exitWith { _known };

private _started = diag_tickTime;
// Written back place by place, so two scripts at the same model don't undo each other's work
while { !(_known select 0) && {_limit < 0 || {diag_tickTime - _started < _limit}} } do {
    private _i = _known select 2;
    if (_i >= count _all) then {
        _known set [0, true];
    } else {
        private _p = _all select _i;
        private _open = _p isNotEqualTo [0,0,0] && {[AGLToASL _p, objNull, _building] call ALIVE_fnc_isBareRoof};
        if (_open) then { (_known select 1) pushBackUnique _i };
        _known set [2, (_known select 2) max (_i + 1)];
    };
};
_known
