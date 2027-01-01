#include "script_component.hpp"

LOG(MSG_INIT);

// AI Skill: the server has read the module's settings, so this machine gives the soldiers it already runs their skills
["ALiVE_aiskill_placed", { [ADDON, "placed"] call ALiVE_fnc_AISkill }] call CBA_fnc_addEventHandler;

// the settings came while this machine was still loading. The server has done its own by now, and a player who joins
// later only gets soldiers who have been done
if (!isServer && {!didJIP || {!hasInterface}} && {!isNil QUOTE(ADDON)} && {ADDON getVariable ["startupComplete", false]}) then {
    [ADDON, "placed"] call ALiVE_fnc_AISkill;
};

// Easier Enemies: the server asks every machine to go over the soldiers it runs, once
["ALiVE_easier_refresh", { ["refresh"] call ALiVE_fnc_AIEasier }] call CBA_fnc_addEventHandler;

// what this machine put on a soldier comes off when he leaves it; the machine that gets him
// puts it on, a moment later once his whole group has arrived
["CAManBase", "Local", {
    params ["_unit", "_local"];
    if (((missionNamespace getVariable ["ALiVE_easier_factions", [[]]]) select 0) isEqualTo []) exitWith {};
    if (_local) then {
        [{ ["apply", [_this]] call ALiVE_fnc_AIEasier }, _unit, 2] call CBA_fnc_waitAndExecute;
    } else {
        ["remove", [_unit]] call ALiVE_fnc_AIEasier;
    };
}, true] call CBA_fnc_addClassEventHandler;

// one soldier, on the machine that runs him
["ALiVE_easier_check", { params ["_unit"]; if (local _unit) then { ["apply", [_unit]] call ALiVE_fnc_AIEasier } }] call CBA_fnc_addEventHandler;

// a player, or a Zeus with remote control, takes over a soldier or leaves him. The soldier may be run by
// another machine, so that one looks at both men, a second later when it knows who is in control
if (hasInterface) then {
    ["unit", {
        params ["_unit", ["_left", objNull]];
        ["remove", [_unit]] call ALiVE_fnc_AIEasier;
        if (((missionNamespace getVariable ["ALiVE_easier_factions", [[]]]) select 0) isEqualTo []) exitWith {};
        {
            if (!isNull _x) then {
                [{ if (!isNull _this) then { ["ALiVE_easier_check", [_this], _this] call CBA_fnc_targetEvent } }, _x, 1] call CBA_fnc_waitAndExecute;
            };
        } forEach [_unit, _left];
    }] call CBA_fnc_addPlayerEventHandler;
};

// Soldier behaviour follows a group to whichever machine runs it. When a group
// becomes local here (handed to a headless client, or back to the server when
// one drops out), take it on a moment later once all its men have arrived.
// Only groups ALiVE spawned from a profile are marked eligible.
["CAManBase", "Local", {
    params ["_unit", "_local"];
    if (_local && {(group _unit) getVariable ["ALiVE_AIB_eligible", false]} && {!isNil "ALiVE_fnc_AIBehaviour"}) then {
        [{ ["attach", [_this]] call ALiVE_fnc_AIBehaviour }, group _unit, 2] call CBA_fnc_waitAndExecute;
    };
}, true] call CBA_fnc_addClassEventHandler;
