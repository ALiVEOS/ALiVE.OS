#include "\x\alive\addons\sys_orbatcreator\script_component.hpp"
SCRIPT(orbatCreatorInit);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_orbatCreatorInit
Description:
Initializes the group configurator

Parameters:
_this select 0: OBJECT - Reference to module logic

Returns:
Nil

See Also:
- <ALIVE_fnc_orbatCreator>

Author:
SpyderBlack723
Jman

Peer Reviewed:
nil
---------------------------------------------------------------------------- */

private ["_logic","_moduleID"];

params ["_logic","_syncedObjects"];

// Confirm init function available

ASSERT_DEFINED("ALIVE_fnc_orbatCreator","Main function missing");

if (isnil "_logic") then {_logic = [nil, "create"] call ALIVE_fnc_orbatCreator};

_moduleID = [_logic, true] call ALIVE_fnc_dumpModuleInit;

// The ORBAT Creator runs on players' machines, and the Arsenal Type is set on the server: share it, so a player
// opens the arsenal the mission chose. A mission saved in Eden between August and December 2026 holds an expression
// that kept it on the server (Eden saves the expression into mission.sqm), so players read it as empty and got the
// BIS arsenal. A player's own copy is overwritten when this arrives.
if (isServer) then {
    _logic setVariable ["arsenalType", _logic getVariable ["arsenalType", "BIS"], true];
};

[_logic, "init", _syncedObjects] call ALIVE_fnc_orbatCreator;

[_logic, false, _moduleID] call ALIVE_fnc_dumpModuleInit;

true