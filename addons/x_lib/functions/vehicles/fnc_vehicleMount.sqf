#include "\x\alive\addons\x_lib\script_component.hpp"
SCRIPT(vehicleMount);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_vehicleMount

Description:
Mount vehicle by passed vehicle assignment array

Parameters:
Array - assignments array
Vehicle - The vehicle

Returns:

Examples:
(begin example)
// mount all assignments
_result = [[[_unit],[_unit,_unit],[],[]], _vehicle] call ALIVE_fnc_vehicleMount;
(end)

See Also:


Author:
ARJay
Jman
---------------------------------------------------------------------------- */

params ["_assignments","_vehicle"];

// a man on another machine (a group on a headless client) is given his seat and told in on that machine, as vehicleMoveIn
// and the logistics module do: orderGetIn only acts where the man is local, so from the server a man given a new seat
// (one he can fire from) stayed out
private _fnc_board = {
    params ["_unit", "_cmd", "_arg"];
    if (local _unit) then {
        switch (_cmd) do {
            case "assignAsDriver": { _unit assignAsDriver _arg };
            case "assignAsGunner": { _unit assignAsGunner _arg };
            case "assignAsCommander": { _unit assignAsCommander _arg };
            case "assignAsTurret": { _unit assignAsTurret _arg };
            case "assignAsCargo": { _unit assignAsCargo _arg };
        };
        [_unit] orderGetIn true;
    } else {
        [_unit, _arg] remoteExecCall [_cmd, _unit];
        [[_unit], true] remoteExecCall ["orderGetIn", _unit];
    };
};

// driver
private _driver = _assignments select 0;
{
    [_x, "assignAsDriver", _vehicle] call _fnc_board;
} forEach _driver;

// gunner
private _gunners = _assignments select 1;
{
    [_x, "assignAsGunner", _vehicle] call _fnc_board;
} forEach _gunners;

// commander
private _commander = _assignments select 2;
{
    [_x, "assignAsCommander", _vehicle] call _fnc_board;
} forEach _commander;

// turrets
private _turretAssignments = _assignments select 3;
if (_turretAssignments isnotequalto []) then {
    // get turrets for this class ignoring gunner and commander turrets
    private _turrets = [typeOf _vehicle, true, true, true] call ALIVE_fnc_configGetVehicleTurretPositions;

    {
        if (_turrets isEqualTo []) exitWith {};

        private _turretPath = _turrets deleteAt ((count _turrets) - 1);
        [_x, "assignAsTurret", [_vehicle, _turretPath]] call _fnc_board;
    } forEach _turretAssignments;
};

// player turrets: the seats passengers can fire from go first: a man told in as plain cargo can be given one of
// them, and the man it is for then finds it taken and stays out
private _playerTurretAssignments = _assignments select 5;
if (_playerTurretAssignments isnotequalto []) then {
    // get turrets for this class ignoring gunner and commander turrets
    private _turrets = [typeOf _vehicle, true, true, false, true, true] call ALIVE_fnc_configGetVehicleTurretPositions;
    // seats that open only with a door or cover come last: the count leaves them out when it is asked for firing seats
    _turrets = (_turrets select { getText (([_vehicle, _x] call CBA_fnc_getTurret) >> "enabledByAnimationSource") != "" }) + (_turrets select { getText (([_vehicle, _x] call CBA_fnc_getTurret) >> "enabledByAnimationSource") == "" });

    {
        if (_turrets isEqualTo []) exitWith {};

        private _turretPath = _turrets deleteAt ((count _turrets) - 1);
        [_x, "assignAsTurret", [_vehicle, _turretPath]] call _fnc_board;
    } forEach _playerTurretAssignments;
};

// cargo
private _cargo = _assignments select 4;
{
    [_x, "assignAsCargo", _vehicle] call _fnc_board;
} forEach _cargo;
