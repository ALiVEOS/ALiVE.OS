#include "\x\alive\addons\x_lib\script_component.hpp"
SCRIPT(vehicleMoveIn);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_vehicleMoveIn

Description:
Move in vehicle by passed vehicle assignment array

Parameters:
Array - assignments array
Vehicle - The vehicle

Returns:

Examples:
(begin example)
// move in all assignments
_result = [[[_unit],[_unit,_unit],[],[]], _vehicle] call ALIVE_fnc_vehicleMoveIn;
(end)

See Also:


Author:
ARJay
Jman
---------------------------------------------------------------------------- */

params ["_assignments","_vehicle"];

// moveIn takes effect only where the man is local, and a group the AI Distributor hands to a headless client is
// local there, so for one of those it goes to his own machine, with the assignAs before it (which works from
// anywhere) so that both run there in the order sent

// driver
private _driver = _assignments select 0;
{
    if !(isnil "_x") then {
        if (local _x) then {
            _x assignAsDriver _vehicle;
            _x moveInDriver _vehicle;
        } else {
            [_x, _vehicle] remoteExecCall ["assignAsDriver", _x];
            [_x, _vehicle] remoteExecCall ["moveInDriver", _x];
        };
    };
} forEach _driver;

// gunner
private _gunners = _assignments select 1;
{
    if !(isnil "_x") then {
        if (local _x) then {
            _x assignAsGunner _vehicle;
            _x moveInGunner _vehicle;
        } else {
            [_x, _vehicle] remoteExecCall ["assignAsGunner", _x];
            [_x, _vehicle] remoteExecCall ["moveInGunner", _x];
        };
    };
} forEach _gunners;

// commander
private _commander = _assignments select 2;
{
    if !(isnil "_x") then {
        if (local _x) then {
            _x assignAsCommander _vehicle;
            _x moveInCommander _vehicle;
        } else {
            [_x, _vehicle] remoteExecCall ["assignAsCommander", _x];
            [_x, _vehicle] remoteExecCall ["moveInCommander", _x];
        };
    };
} forEach _commander;

// turrets
private _turret = _assignments select 3;

if (count _turret > 0) then {
    // get turrets for this class ignoring gunner and commander turrets
    private _turrets = [typeOf _vehicle, true, true, true] call ALIVE_fnc_configGetVehicleTurretPositions;

    {
        if (_turrets isEqualTo []) exitWith {};

        private _turretPath = _turrets deleteAt ((count _turrets) - 1);
        if (local _x) then {
            _x assignAsTurret [_vehicle, _turretPath];
            _x moveInTurret [_vehicle, _turretPath];
        } else {
            [_x, [_vehicle, _turretPath]] remoteExecCall ["assignAsTurret", _x];
            [_x, [_vehicle, _turretPath]] remoteExecCall ["moveInTurret", _x];
        };
    } forEach _turret;
};

// player turrets: the seats passengers can fire from go first: a man put in as plain cargo can be given one of them, and the man it is
// for then finds it taken and stays out
private _ffv = _assignments select 5;

if (count _ffv > 0) then {
    // get turrets for this class ignoring gunner and commander turrets
    private _turrets = [typeOf _vehicle, true, true, false, true, true] call ALIVE_fnc_configGetVehicleTurretPositions;
    // seats that open only with a door or cover come last: the count leaves them out when it is asked for firing seats
    _turrets = (_turrets select { getText (([_vehicle, _x] call CBA_fnc_getTurret) >> "enabledByAnimationSource") != "" }) + (_turrets select { getText (([_vehicle, _x] call CBA_fnc_getTurret) >> "enabledByAnimationSource") == "" });

    {
        if (_turrets isEqualTo []) exitWith {};

        private _turretPath = _turrets deleteAt ((count _turrets) - 1);
        if (local _x) then {
            _x assignAsTurret [_vehicle, _turretPath];
            _x moveInTurret [_vehicle, _turretPath];
        } else {
            [_x, [_vehicle, _turretPath]] remoteExecCall ["assignAsTurret", _x];
            [_x, [_vehicle, _turretPath]] remoteExecCall ["moveInTurret", _x];
        };
    } forEach _ffv;
};

// cargo
private _cargo = _assignments select 4;
{
    if !(isnil "_x") then {
        if (local _x) then {
            _x assignAsCargo _vehicle;
            _x moveInCargo _vehicle;
        } else {
            [_x, _vehicle] remoteExecCall ["assignAsCargo", _x];
            [_x, _vehicle] remoteExecCall ["moveInCargo", _x];
        };
    };
} forEach _cargo;

// A light static weapon (a Stinger or Igla tripod) is often knocked over by its own crewman,
// who is created where it stands; he then can't get into a gun on its side and stands next to
// it. For a few seconds after crewing, a static weapon that has gone over is stood back up on
// the ground, and a gunner still outside it is put back in.
if (_vehicle isKindOf "StaticWeapon") then {
    [_vehicle, _gunners] spawn {
        params ["_vehicle", "_gunners"];
        for "_i" from 1 to 10 do {
            sleep 1;
            if (isNull _vehicle || {!alive _vehicle}) exitWith {};
            // Only one standing on the ground: a gun on a roof or a platform is left where it is.
            if (((vectorUp _vehicle) select 2) < 0.8 && {((getPosATL _vehicle) select 2) < 1.5}) then {
                private _p = getPosATL _vehicle;
                private _up = surfaceNormal _p;
                private _at = [_p select 0, _p select 1, 0];
                if (local _vehicle) then {
                    _vehicle setVectorUp _up;
                    _vehicle setPosATL _at;
                } else {
                    [_vehicle, _up] remoteExecCall ["setVectorUp", _vehicle];
                    [_vehicle, _at] remoteExecCall ["setPosATL", _vehicle];
                };
            };
            // A gunner is put back only in the first seconds, while the fall is what kept him out;
            // one who gets out later is left to do so.
            if (_i <= 4 && {isNull (gunner _vehicle)}) then {
                {
                    if (!isNil "_x" && {alive _x} && {vehicle _x == _x}) then {
                        if (local _x) then { _x moveInGunner _vehicle } else { [_x, _vehicle] remoteExecCall ["moveInGunner", _x] };
                    };
                } forEach _gunners;
            };
        };
    };
};
