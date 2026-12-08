#include "\x\alive\addons\mil_opcom\script_component.hpp"
SCRIPT(OPCOMIncrementStartForceStrength);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_OPCOMIncrementStartForceStrength
Description:
Increment StartForceStrength of targeted side of OPCOM_INSTANCES

Parameters:
STRING - _side ("WEST","EAST","GUER")
STRING - _type (string of "Infantry", "Motorized", "Mechanized", "Armored", "Artillery", "AAA", "Air", "Sea")
NUMBER - _incrementAmount (increase StartForceStrength type by amount


Returns:
startForceStrength

Attributes:
none

Examples:
(begin example)
["GUER","Armored",10] call ALIVE_fnc_OPCOMIncrementStartForceStrength;
(end)

See Also:

Author:
Jman

Peer reviewed:
nil
---------------------------------------------------------------------------- */

private ["_sideTarget","_typeNum","_currentVal","_newVal","_result","_instance"];

params ["_side","_type","_incrementAmount"];

_result = [];

// DEBUG -------------------------------------------------------------------------------------
if (ALiVE_SYS_PROFILE_DEBUG_ON) then {
 ["OPCOM Call ALIVE_fnc_OPCOMIncrementStartForceStrength: _side: %1 _type %2 _incrementAmount: %3", _side, _type, _incrementAmount] call ALIVE_fnc_dump;
};
// DEBUG -------------------------------------------------------------------------------------

// Execute on Server only
if !(isServer) exitwith {
    [localize "STR_ALIVE_OPCOM", "Requesting update to OPCOM! Please have some patience, soldier!"] call ALIVE_fnc_sendHint;
    [_side,_type,_incrementAmount] remoteExec ["ALIVE_fnc_OPCOMIncrementStartForceStrength",2];
};

switch _type do {
  case ("Infantry") : {
   _typeNum = 0;
  };
  case ("Motorized") : {
   _typeNum = 1;
  };
  case ("Mechanized") : {
   _typeNum = 2;
  };
  case ("Armored") : {
  	_typeNum = 3;
  };
  // The commander keeps its starting force as [infantry, motorised, mechanised, armoured,
  // air, sea, artillery, AAA] (fnc_OPCOM.sqf, the _count it stores), so Air and Sea come
  // before Artillery and AAA. These four used to point at each other's slots.
  case ("Air") : {
   _typeNum = 4;
  };
  case ("Sea") : {
   _typeNum = 5;
  };
  case ("Artillery") : {
   _typeNum = 6;
  };
  case ("AAA") : {
   _typeNum = 7;
  };
};
   
{ 
	_sideTarget = [_x, "side", ""] call ALIVE_fnc_hashGet;
	if (_sideTarget == _side) then { 
		_instance =  [_x,"startForceStrength"] call ALiVE_fnc_HashGet;
		_currentVal = _instance select _typeNum;
		// No more than twice the commander's original strength in all: Inc. Force Strength adds to it on every
		// capture with no end, and a commander that never got back to its raised strength asked for reinforcements
		// for ever while the ones it had stood idle (#1202). Its original is kept with it (startForceStrengthBase).
		private _base = [_x, "startForceStrengthBase", []] call ALiVE_fnc_HashGet;
		if !(_base isEqualType [] && {count _base == 8}) then { _base = +_instance; [_x, "startForceStrengthBase", _base] call ALiVE_fnc_HashSet };
		private _baseSum = 0; { _baseSum = _baseSum + _x } forEach _base;
		private _nowSum = 0; { _nowSum = _nowSum + _x } forEach _instance;
		private _room = ((2 * _baseSum) - _nowSum) max 0;
		if (_incrementAmount > _room) then {
		    ["ALiVE OPCOM %1: starting strength held at %2, twice its original %3; %4 %5 not added", _side, 2 * _baseSum, _baseSum, _incrementAmount - _room, _type] call ALIVE_fnc_dump;
		    _incrementAmount = _room;
		};
		_instance set [_typeNum, (_instance select _typeNum) + _incrementAmount];
    _result = [_x,"startForceStrength"] call ALiVE_fnc_HashGet;  
    _newVal = _result select _typeNum;  
    // DEBUG -------------------------------------------------------------------------------------
     if (ALiVE_SYS_PROFILE_DEBUG_ON) then {
		   ["OPCOM %1 incremented %2 StartForceStrength from: %3 to: %4, increment amount: %5, startForceStrength: %6", _side, _type, _currentVal, _newVal, _incrementAmount, _result] call ALIVE_fnc_dump;
		 };
		// DEBUG -------------------------------------------------------------------------------------
		break;
	}; 
} forEach OPCOM_INSTANCES;

_result


