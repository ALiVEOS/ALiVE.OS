#include "\x\alive\addons\mil_c2istar\script_component.hpp"
SCRIPT(taskGetStateOfVehicleProfiles);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_taskGetStateOfVehicleProfiles

Description:
Get the current state of some vehicle profiles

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

private ["_taskProfiles","_profiles","_state","_vehicleProfile","_active","_vehicle"];

_taskProfiles = _this select 0;

_profiles = [];
_state = [] call ALIVE_fnc_hashCreate;
[_state,"allDestroyed",true] call ALIVE_fnc_hashSet;

{
    _vehicleProfile = [ALIVE_profileHandler, "getProfile", _x] call ALIVE_fnc_profileHandler;

    // a record that is being cleared while it is read has no true or false here: that vehicle is on its way out,
    // so it is left out like one that is already gone (#1339)
    _active = if (isNil "_vehicleProfile") then { 0 } else { (_vehicleProfile select 2) param [1, 0] };

    if (_active isEqualType true) then {

        _profiles pushback _vehicleProfile;

        if(_active) then {

            _vehicle = (_vehicleProfile select 2) param [10, objNull];
            if !(_vehicle isEqualType objNull) then { _vehicle = objNull };

            if(alive _vehicle) then {

                [_state,"allDestroyed",false] call ALIVE_fnc_hashSet;

            };

        }else{

            [_state,"allDestroyed",false] call ALIVE_fnc_hashSet;

        };

    };

} forEach _taskProfiles;

[_state,"profiles",_profiles] call ALIVE_fnc_hashSet;

_state
