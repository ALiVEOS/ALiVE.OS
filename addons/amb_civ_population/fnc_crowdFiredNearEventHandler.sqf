#include "\x\alive\addons\amb_civ_population\script_component.hpp"
SCRIPT(crowdFiredNearEventHandler);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_crowdFiredNearEventHandler

Description:
FiredNear event handler for crowd units

Parameters:

Returns:

Examples:
(begin example)
_eventID = _agent addEventHandler["FiredNear", ALIVE_fnc_crowdFiredNearEventHandler];
(end)

See Also:

Author:
Tupolov
Jman
---------------------------------------------------------------------------- */

params ["_unit", "_firer", "_distance"];

// Issue #15: isServer guard must be the first substantive check so FSM variable
// writes and doStop/moveTo commands are never executed on clients.
if (!isServer) exitWith {};

if (side group _firer == civilian) exitWith {};

// Set the crowd system to stop spawning due to combat in the area
private _crowdActivatorFSM = [ALIVE_civilianPopulationSystem, "crowd_FSM"] call ALiVE_fnc_HashGet;
_crowdActivatorFSM setFSMVariable ["_noCombat",(time + 60)];

// Let them run
_unit forceWalk false;

// Play panic animation
private _anim = "ApanPercMstpSnonWnonDnon_ApanPknlMstpSnonWnonDnon";

if (random 1 > 0.4 && !(_unit getVariable ["ALiVE_Crowd_Fleeing", false]) && alive _unit) then {
	[_unit, _anim] call ALIVE_fnc_switchMove;

	// Watchdog: switchMove locks the AI animation until "" clears it.
	// crowdActivator.fsm normally resets ALiVE_Crowd_Fleeing and
	// clears the anim, but if the FSM doesn't run that branch (mission
	// save/reload, civ virtualised mid-flee, etc.) the civ stays in
	// the kneeling-panic / hands-over-head pose indefinitely. 90 s is
	// the safety net - longer than any reasonable flee duration, so
	// the FSM remains primary and the watchdog only catches stuck
	// cases.
	[{
		params ["_unit"];
		if (isNull _unit || {!alive _unit}) exitWith {};
		private _anim = toLower animationState _unit;
		if (_anim find "apanp" >= 0) then {
			[_unit, ""] call ALIVE_fnc_switchMove;
			_unit setVariable ["ALiVE_Crowd_Fleeing", false, false];
		};
	}, [_unit], 90] call CBA_fnc_waitAndExecute;
} else {
	if (!(_unit getVariable ["ALiVE_Crowd_Fleeing", false]) && alive _unit) then {[_unit, ""] call ALIVE_fnc_switchMove;};
};

// Play panic noise, unless Disable Civilian Cries is on (#1284)
if (random 1 > 0.85 && !(_unit getVariable ["ALiVE_Crowd_Fleeing", false]) && {!(missionNamespace getVariable ["ALiVE_CivPop_CriesDisabled", false])}) then {
	private _panicNoise = selectRandom ALiVE_CivPop_PanicNoises;
	if (isMultiplayer) then {
		[_unit, _panicNoise] remoteExec ["say3D"];
	} else {
		_unit say3D _panicNoise;
	};
};

if (_distance < 15 && !(_unit getVariable ["alreadyPissedOff", false])) then {

	// Hostility will increase towards firer faction
	[position _unit,[str(side group _firer)], +0.5] call ALiVE_fnc_updateSectorHostility;

	// They can only be angry once
	_unit setVariable ["alreadyPissedOff", true, false];
};

if (isnil "_unit") exitWith {};

if !(_unit getVariable ["ALiVE_Crowd_Fleeing", false]) then {

	// Stop current command
	doStop _unit;

	// Get them to run
	_unit setSpeedMode "FULL";

	// Choose somewhere to run to inside
	private _pos = [position _unit, 50] call ALIVE_fnc_findIndoorHousePositions;

	if (count _pos == 0) then {
		_pos = [position _unit,60,["House"]] call ALIVE_fnc_findNearHousePositions;
	};

	if (count _pos > 0) then {
		_pos = selectRandom _pos;
	} else {
		_pos = _unit getPos [100, random 360];
	};


	[_unit,_pos] call ALiVE_fnc_doMoveRemote;
	_unit moveTo _pos;

	_unit setVariable ["ALiVE_Crowd_Fleeing", true, false];
	_unit setVariable ["ALiVE_Crowd_Busy", (time + 60), false];
	_unit setVariable ["ALIVE_CIV_ACTION", "Fleeing", false];
};
