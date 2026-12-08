#include "\x\alive\addons\sys_profile\script_component.hpp"
SCRIPT(profileGetInEventHandler);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_profileGetInEventHandler

Description:
Get in event handler for profile units

Parameters:

Returns:

Examples:
(begin example)
_eventID = _agent addEventHandler["GetIn", ALIVE_fnc_profileGetInEventHandler];
(end)

See Also:

Author:
ARJay
Jman
---------------------------------------------------------------------------- */
private ["_unit","_getInUnit","_profileID","_profile"];

_unit = _this select 0;
_getInUnit = _this select 2;

if(isPlayer _getInUnit) then {
    _profileID = _unit getVariable "profileID";
    _profile = [ALIVE_profileHandler, "getProfile", _profileID] call ALIVE_fnc_profileHandler;

    if (isnil "_profile") exitwith {};
    
    private _entitiesInCommandOf = _profile select 2 select 8;
    private _entitiesInCargoOf = _profile select 2 select 9;

    if (_entitiesInCommandOf isequalto [] && { _entitiesInCargoOf isequalto [] }) then {
        // the side whose vehicle it was stays on it, for the server, once the profile is gone
        private _side = _profile select 2 select 3;
        if (_side in ["WEST", "EAST", "GUER"]) then { _unit setVariable ["ALiVE_lastCrewSide", _side, true] };
        [ALIVE_profileHandler, "unregisterProfile", _profile] call ALIVE_fnc_profileHandler;
        // The vehicle is the player's now, so Player Logistics saves it from here on. It kept its profile's mark,
        // and Player Logistics leaves anything with one to the profiles, so a vehicle taken from the AI was saved
        // by neither and gone after a restart (#1202, a GAZ-66 found and driven off)
        _unit setVariable ["profileID", nil, true];
        if (!isNil "ALiVE_SYS_LOGISTICS") then { [ALiVE_SYS_LOGISTICS, "updateObject", [_unit]] call ALiVE_fnc_logistics };
    };
};
