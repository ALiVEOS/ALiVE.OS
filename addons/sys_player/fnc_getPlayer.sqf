#include "\x\alive\addons\sys_player\script_component.hpp"
SCRIPT(getPlayer);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_getPlayer
Description:
Apply player state data to current player object

Parameters:
Object - If Nil, return a new instance. If Object, reference an existing instance.
Array - The selected parameters

Returns:
Hash - Array of player data

Examples:
(begin example)
//
(end)

See Also:
- <ALIVE_fnc_playerInit>
- <ALIVE_fnc_playerMenuDef>

Author:
Tupolov
Jman

Peer reviewed:
nil
---------------------------------------------------------------------------- */

private ["_logic","_args","_player","_find","_saveLoadout","_saveHealth","_savePosition","_saveScores","_data","_playerHash","_result","_data"];

_logic = _this param [0, objNull, [objNull,[]]];
_args = _this param [1, objNull, [objNull,[],"",0,true,false]];

_player = _args select 0;
_playerHash = _args select 1;

_result = false;

TRACE_2("SYS_PLAYER GET PLAYER ON CLIENT", _player, _playerHash);

if (local _player) then {

    // Store the data on client in case of reset requested
    _player setVariable [QGVAR(player_data), _playerHash];
    GVAR(resetAvailable) = true;

    // Store the document revision number on the player object
    _player setVariable ["_rev", [_playerHash,"_rev"] call CBA_fnc_hashGet, true];

    // Get save options
    _saveLoadout = _logic getvariable ["saveLoadout",true];
    _saveHealth = _logic getvariable ["saveHealth",true];
    _savePosition = _logic getvariable ["savePosition",true];
    _saveScores = _logic getvariable ["saveScores",true];
    _saveAmmo = _logic getvariable ["saveAmmo",false];

    // Create Data Command Array. Persisting by slot, the slot's state is put back and the last occupant's own is
    // not: his name, voice, face, rank, rating and scores stay his, and the class check doesn't apply (the slot's
    // class is the slot).
    private _bySlot = (MOD(sys_player) getVariable ["persistBy", "player"]) == "slot";
    _data = GVAR(UNIT_DATA);
    if (_bySlot) then {
        _data = _data select { !((_x select 0) in ["name","speaker","nameSound","pitch","face","class","rating","rank"]) };
    };

    if ( _savePosition) then {
        _data = _data + GVAR(POSITION_DATA);
    };

    if ( _saveHealth) then {
        _data = _data + GVAR(HEALTH_DATA);
    };

    if ( _saveLoadout) then {
        _data =_data + GVAR(LOADOUT_DATA);
    };

    if ( _saveScores && {!_bySlot}) then {
        _data =_data + GVAR(SCORE_DATA);
    };

    TRACE_5("SYS_PLAYER GET PLAYER SETTINGS",_saveLoadout,_saveHealth,_savePosition,_saveScores, count _data);

    // Run data commands
    {
        private ["_key","_cmd","_value"];
        _key = _x select 0;
        _value = [_playerHash, _key] call CBA_fnc_hashGet;
        _cmd = _x select 2;

        if (typeName _cmd != "STRING" && !(isNil "_value")) then {
            // Execute
            [_player,_value] call _cmd;

            TRACE_3("SYS_PLAYER GET PLAYER DATA", _player, _key, _value);
        } else {
            TRACE_1("SKIPPING GET PLAYER CMD",_cmd);
        };

    } foreach _data;

    // Left while dead or down (the server marks the save as they go, ALIVE_fnc_player "leftWhileDown"): never back
    // up and well. Down with ACE, the save holds ACE's unconscious state, put back above; anything else comes back dead
    private _left = [_playerHash, "leftDown", ""] call ALIVE_fnc_hashGet;
    if (_left isEqualType "" && {_left != ""}) then {
        [_player, _left] spawn {
            params ["_player", "_left"];
            // ACE puts its unconscious state back through its own state machine: give it a moment
            sleep 2;
            if (!alive _player) exitWith {};
            // whatever kills them now is their own doing (#1192): ACE, and mods that read ACE (KP Ranks), take the
            // killer from ACE's last damage source, which otherwise names whoever last hurt them, or no one
            _player setVariable ["ace_medical_lastDamageSource", _player, true];
            _player setVariable ["ace_medical_lastInstigator", _player, true];
            if (_left == "down" && {_player getVariable ["ACE_isUnconscious", false]}) exitWith {
                ["SYS_PLAYER - %1 left while down and is back down where they lay", name _player] call ALiVE_fnc_dump;
            };
            // killed on the server: the game ignores a killer given to setDamage on a player's own machine, and with
            // none it credited a team mate, so the debrief and KP Ranks blamed them for a teamkill. remoteExecCall, not
            // BIS_fnc_MP: the server checks the caller's owner (remoteExecutedOwner) against the player's
            [MOD(sys_player), "rejoinDeath", [_player]] remoteExecCall ["ALiVE_fnc_player", 2];
            ["SYS_PLAYER - %1 left while %2 and is back dead, to respawn", name _player, _left] call ALiVE_fnc_dump;
        };
    };

    _player setVariable[QGVAR(playerloaded), true];

    // Unless the restore has just sent this player off for joining in the wrong role, hand the
    // server the gear they now carry. The server marks them restored for its timed saves when that
    // gear arrives, in the same message, so a timed save can't write the state from before it.
    if !(_player getVariable [QGVAR(kicked), false]) then {
        private _gearHash = [_logic, "setGear", [_player]] call ALIVE_fnc_player;
        [[_logic, "updateGear", [_player, _gearHash, true]], "ALiVE_fnc_player", false, false] call BIS_fnc_MP;
    };

    _result = true;
};

_result;
