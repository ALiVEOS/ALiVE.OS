#include "\x\alive\addons\amb_civ_population\script_component.hpp"
SCRIPT(agentKilledEventHandler);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_agentKilledEventHandler

Description:
Killed event handler for agent units

Parameters:

Returns:

Examples:
(begin example)
_eventID = _agent addEventHandler["Killed", ALIVE_fnc_agentKilledEventHandler];
(end)

See Also:

Author:
ARJay
Jman
---------------------------------------------------------------------------- */

params ["_unit","_killer"];

private _agentID = _unit getVariable "agentID";
private _agent = [ALIVE_agentHandler, "getAgent", _agentID] call ALIVE_fnc_agentHandler;

[_unit,""] call ALIVE_fnc_switchMove;

private _killerSide = str(side (group _killer));
// Outbreak: a zombie's kill still counts as a casualty, but it must not turn the town against
// whichever human faction shares the zombies' side.
if (_killer getVariable ["ALiVE_zombie", false]) then { _killerSide = "" };

if (isnil "_agent" || {!isServer}) exitwith {};

[_agent, "handleDeath"] call ALIVE_fnc_civilianAgent;

[ALIVE_agentHandler, "unregisterAgent", _agent] call ALIVE_fnc_agentHandler;

// A town's elder, mayor or other role killed: two minutes on, another of its civilians takes the role on, so the
// town still has one to find (#1247, arismagicgr). Only the roles the dead civilian held, and only if nobody in
// the town has taken it on meanwhile; one without a role already, unarmed and not detained when out and about
private _roles = missionNamespace getVariable [QGVAR(ROLES), []];
private _rolesHeld = if (_roles isEqualType []) then { _roles select { ([_agent, _x, false] call ALIVE_fnc_hashGet) isEqualTo true } } else { [] };
if (_rolesHeld isNotEqualTo [] && {!(missionNamespace getVariable [QGVAR(ROLES_DISABLED), true])}) then {
    [[_agent, "homeCluster", ""] call ALIVE_fnc_hashGet, _rolesHeld, _roles] spawn {
        params ["_clusterID", "_rolesHeld", "_roles"];
        sleep 120;
        if (isNil "ALIVE_agentHandler") exitWith {};
        private _townAgents = [[ALIVE_agentHandler, "agentsByCluster"] call ALIVE_fnc_hashGet, _clusterID] call ALIVE_fnc_hashGet;
        if (isNil "_townAgents") exitWith {};
        private _fnc_hasRole = {
            params ["_a", "_list"];
            (_list findIf { ([_a, _x, false] call ALIVE_fnc_hashGet) isEqualTo true }) >= 0
        };
        {
            private _role = _x;
            private _agents = _townAgents select 2;
            if !(_agents findIf { [_x, [_role]] call _fnc_hasRole } >= 0) then {
                private _free = _agents select {
                    private _unit = (_x select 2) select 5;
                    ((_x select 2) select 4) == "agent" && {((_x select 2) select 8) == "CIV"} && {!([_x, _roles] call _fnc_hasRole)}
                    && {isNull _unit || {alive _unit && {primaryWeapon _unit == ""} && {handgunWeapon _unit == ""} && {!(_unit getVariable ["detained", false])}}}
                };
                if (_free isNotEqualTo []) then {
                    private _heir = selectRandom _free;
                    [_heir, _role, true] call ALIVE_fnc_hashSet;
                    // out and about: the players' machines read the role from the unit, as when it spawns
                    private _unit = (_heir select 2) select 5;
                    if (!isNull _unit) then { _unit setVariable [_role, true, true] };
                    ["ALiVE civilians: %1 in town %2 is the new %3 (%4)", (_heir select 2) select 3, _clusterID, _role, ["spawned", "not spawned"] select (isNull _unit)] call ALIVE_fnc_dump;
                };
            };
        } forEach _rolesHeld;
    };
};

// log event

private _position = getPosASL _unit;
private _faction = _agent select 2 select 7;
private _side = _agent select 2 select 8;

private _event = ['AGENT_KILLED', [_position,_faction,_side,_killerSide],"Agent"] call ALIVE_fnc_event;
private _eventID = [ALIVE_eventLog, "addEvent",_event] call ALIVE_fnc_eventLog;