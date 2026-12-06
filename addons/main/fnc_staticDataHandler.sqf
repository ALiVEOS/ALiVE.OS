#include "\x\alive\addons\main\script_component.hpp"
SCRIPT(staticDataHandler);


/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_staticDataHandler

Description:
Handles central loading of staticData

Parameters:

Returns:

Examples:
(begin example)
call ALiVE_fnc_staticDataHandler;
(end)

See Also:

Author:
Whigital
Jman

Peer Reviewed:
nil
---------------------------------------------------------------------------- */

if (!canSuspend) then {
    ["WARNING: staticData Handler called from unscheduled environment - %1", _fnc_scriptNameParent] call ALiVE_fnc_dump;
};

// Already loaded or loading, standby //
// ALiVE_STATIC_DATA_LOADED stays undefined until the data is all there (staticData.sqf sets it true at its end);
// the load in progress is marked by a flag of its own. Faction packs wait on the first being defined: Project
// OPFOR's static data waits for !isNil "ALiVE_STATIC_DATA_LOADED", and when it was set false as the load began,
// they went on at once and wrote into tables not yet made, 13 "_hash undefined" errors at start and their
// transport entries lost
if (!isNil QMOD(STATIC_DATA_LOADED) || {!isNil QMOD(STATIC_DATA_LOADING)}) exitWith {
    waitUntil {missionNamespace getVariable [QMOD(STATIC_DATA_LOADED), false]};
};

// Nothing loaded, fire away //
MOD(STATIC_DATA_LOADING) = true;
["staticData Handler loading started"] call ALiVE_fnc_dump;
call compile preprocessFileLineNumbers "\x\alive\addons\main\static\staticData.sqf";
["staticData Handler loading finished"] call ALiVE_fnc_dump;