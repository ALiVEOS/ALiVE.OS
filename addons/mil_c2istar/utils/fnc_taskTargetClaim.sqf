#include "\x\alive\addons\mil_c2istar\script_component.hpp"
SCRIPT(taskTargetClaim);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_taskTargetClaim

Description:
Keeps the destroy tasks (SEAD, DCA, Destroy Vehicles, Destroy Infantry) off targets another task is
already aimed at. Each picks the enemy profile nearest the task, so an open, failed or expired task
left its target alive and the next task picked the same one again; with several players or sides
they piled up on the same few positions. A task now claims its target for 30 minutes, and the next
one skips claimed targets. A claim runs out on its own, so a target nobody dealt with comes round
again later. Server only.

Parameters:
    _this select 0: STRING - "free", "outside" or "claim"
    _this select 1: ARRAY  - "free", "outside": the profile IDs to choose from, nearest first
                    STRING - "claim": the profile ID a new task is aimed at
    _this select 2: NUMBER - "claim": seconds (optional, 1800)

Returns:
    "free": ARRAY - the IDs nobody has claimed, in the same order
    "outside": ARRAY - the IDs whose profile stands outside every Task Blacklist marker (#1243)
    "claim": nothing

Author:
Jman
---------------------------------------------------------------------------- */

params ["_mode", "_arg", ["_seconds", 1800]];

private _claims = missionNamespace getVariable ["ALiVE_C2_taskTargetClaims", createHashMap];
missionNamespace setVariable ["ALiVE_C2_taskTargetClaims", _claims];

switch (_mode) do {
    case "free": {
        _arg select { !(_x isEqualType "") || {(_claims getOrDefault [_x, -1]) < serverTime} }
    };
    // a target inside an area the mission keeps tasks out of (Task Blacklist on the C2ISTAR module) is left
    // alone: the task was placed on it all the same, inside a player base (#1243)
    case "outside": {
        private _bl = missionNamespace getVariable ["ALIVE_taskBlacklistMarkers", []];
        if (_bl isEqualTo []) exitWith { _arg };
        _arg select {
            private _p = if (_x isEqualType "") then {
                private _prof = [ALiVE_ProfileHandler, "getProfile", _x] call ALIVE_fnc_ProfileHandler;
                if (isNil "_prof") then { [] } else { [_prof, "position", []] call ALiVE_fnc_HashGet }
            } else { if (_x isEqualType objNull && {!isNull _x}) then { getPosATL _x } else { [] } };
            _p isEqualTo [] || {(_bl findIf { _p inArea _x }) < 0}
        }
    };
    case "claim": {
        if (_arg isEqualType "" && {_arg != ""}) then { _claims set [_arg, serverTime + _seconds] };
    };
};
