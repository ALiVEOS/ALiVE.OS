#include "\x\alive\addons\sys_logistics\script_component.hpp"
SCRIPT(setObjectPointDamage);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_setObjectPointDamage
Description:

Set specific hitpoint damage of given object.

Parameters:
_this: ARRAY of OBJECTs

Returns:
ARRAY - Damage hitpoint ARRAY

See Also:
- <ALIVE_fnc_setObjectCargo>

Author:
Trapw0w
Jman

Peer Reviewed:
nil
---------------------------------------------------------------------------- */

params [["_object", objNull, [objNull]], ["_damage", objNull]];

if(ALiVE_SYS_DATA_DEBUG_ON) then {
    ["SYS_LOGISTICS - SETTING HP: %1 - %2",_object, _damage] call ALiVE_fnc_dump;
};

if (isNull _object) exitwith {};

// The game ignores part damage on an object that can't be damaged. The load holds everything that way while it puts it
// back (#1306), so every damaged vehicle came back repaired. The hold is lifted just for this, in one go: isNil lets
// nothing else run in between, so nothing can knock it meanwhile. One the mission made undamageable itself is left so
isNil {
	private _held = _object getVariable [QGVAR(LOADHELD), false];
	if (_held) then { _object allowDamage true };
	{
		private _value = ((_damage select 2) select _forEachIndex);
		_object setHitPointDamage [_x, _value];
	} forEach (_damage select 0);
	if (_held) then { _object allowDamage false };
};

_damage;
