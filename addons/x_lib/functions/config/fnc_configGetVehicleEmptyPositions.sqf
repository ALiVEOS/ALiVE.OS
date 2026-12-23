#include "\x\alive\addons\x_lib\script_component.hpp"
SCRIPT(configGetVehicleEmptyPositions);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_configGetVehicleEmptyPositions

Description:
Get an array of empty positions for the vehicle from config

Parameters:
String - The vehicle class name
Boolean - Also count the seats passengers can fire from that are marked dontCreateAI (every vanilla
          CargoTurret is). Optional, default false; never for armour (Tank, Wheeled_APC_F)

Returns:
Array of empty positions [driver, gunner, commander, turretsEmpty, cargo]

Examples:
(begin example)
// get empty positions array
_result = ["B_Truck_01_transport_F"] call ALIVE_fnc_configGetVehicleEmptyPositions;
// returns [1,0,0,0,17]
(end)

See Also:

Author:
Wolffy.au
Jman
---------------------------------------------------------------------------- */

private ["_vehicle","_positions","_class","_turretEmptyCount","_playerTurretEmptyCount","_findRecurse","_turrets","_vehicleKind","_showAsCargoStatus"];

_vehicle = _this select 0;
private _firing = (_this param [1, false]) && {!(_vehicle isKindOf "Tank")} && {!(_vehicle isKindOf "Wheeled_APC_F")};
private _cacheKey = [_vehicle, _vehicle + "|firing"] select _firing;

if (isNil "ALiVE_configVehicleEmptyPositionsCache") then {
    ALiVE_configVehicleEmptyPositionsCache = createHashMap;
};

if (_cacheKey in ALiVE_configVehicleEmptyPositionsCache) exitWith {
    +(ALiVE_configVehicleEmptyPositionsCache get _cacheKey)
};

_positions = [0,0,0,0,0,0];
_class = (configFile >> "CfgVehicles" >> _vehicle);

_positions set [0, getNumber(_class >> "hasDriver")];

// get turrets for this class ignoring gunner and commander turrets
_turretEmptyCount = 0;
_playerTurretEmptyCount = 0;
_showAsCargoStatus = [];

_vehicleKind = _vehicle call ALIVE_fnc_vehicleGetKindOf;

_findRecurse = {
    {
        if (getNumber (_x >> "dontCreateAi") != 1) then {
            if (getNumber (_x >> "showAsCargo") == 0) then {
            	  _showAsCargoStatus pushback 0;
                if(getNumber(_x >> "primaryGunner") == 1) then {
                    _positions set [1, 1];
                } else {
                    if(getNumber(_x >> "primaryObserver") == 1) then {
                        _positions set [2, 1];
                    } else {
                        _turretEmptyCount = _turretEmptyCount + 1;
                    };
                };
            } else {
            	
            		 if (getNumber (_x >> "showAsCargo") == 1) then {
            		 	_showAsCargoStatus pushback 1;
            		 };
            		 
                _playerTurretEmptyCount = _playerTurretEmptyCount + 1;
            };

            if (isClass (_x >> "Turrets")) then {
                _x call _findRecurse;
            };
        } else {
            // asked for: a seat a passenger can fire from is marked dontCreateAI, but a man can be put in it like any
            // other, unless it opens only with a door or cover. Static weapons count theirs below as before
            if (_firing && {getNumber (_x >> "showAsCargo") == 1} && {getNumber (_x >> "isPersonTurret") == 1} && {getText (_x >> "enabledByAnimationSource") == ""}) then {
                _playerTurretEmptyCount = _playerTurretEmptyCount + 1;
            };
        };
    } forEach ("true" configClasses (_this >> "Turrets")); // mimic BIS_fnc_crewCount (this skips over the inherited MainTurret which is good :))
};

_class call _findRecurse;


if (_vehicleKind == "StaticWeapon") then {
	_turretEmptyCount = 0;
  _playerTurretEmptyCount = 0;
  for "_i" from 0 to ((count _showAsCargoStatus)-1) do {
		if (_showAsCargoStatus select _i == 1) then {
			_turretEmptyCount = _turretEmptyCount +1
		};
  };
};
 
_positions set [3, _turretEmptyCount];
_positions set [4, getNumber(_class >> "transportSoldier")];
_positions set [5, _playerTurretEmptyCount];

ALiVE_configVehicleEmptyPositionsCache set [_cacheKey, +_positions];

_positions;
