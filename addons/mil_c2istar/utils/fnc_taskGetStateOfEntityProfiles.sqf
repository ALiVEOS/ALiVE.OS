#include "\x\alive\addons\mil_c2istar\script_component.hpp"
SCRIPT(taskGetStateOfEntityProfiles);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_taskGetStateOfEntityProfiles

Description:
Get the current state of some entity profiles

Parameters:

Returns:

Examples:
(begin example)
(end)

See Also:

Author:
ARJay
Jman
---------------------------------------------------------------------------- */

private ["_taskProfiles","_profiles","_state","_entityProfile","_active","_vehicle","_units"];

_taskProfiles = _this select 0;

_profiles = [];
_state = [] call ALIVE_fnc_hashCreate;
[_state,"allDestroyed",true] call ALIVE_fnc_hashSet;

{
    _entityProfile = [ALIVE_profileHandler, "getProfile", _x] call ALIVE_fnc_profileHandler;

    // a record that is being cleared while it is read has no true or false here: that group is on its way out,
    // so it is left out like one that is already gone (#1339)
    _active = if (isNil "_entityProfile") then { 0 } else { (_entityProfile select 2) param [1, 0] };

    if (_active isEqualType true) then {

        _profiles pushback _entityProfile;

        if(_active) then {

            _units = (_entityProfile select 2) param [21, []];
            if !(_units isEqualType []) then { _units = [] };

            {

                if(alive _x) then {

                    [_state,"allDestroyed",false] call ALIVE_fnc_hashSet;

                };

            } forEach _units;

        }else{

            [_state,"allDestroyed",false] call ALIVE_fnc_hashSet;

        };

    };

} forEach _taskProfiles;

[_state,"profiles",_profiles] call ALIVE_fnc_hashSet;

_state
