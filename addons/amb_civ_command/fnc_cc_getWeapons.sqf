#include "\x\alive\addons\amb_civ_command\script_component.hpp"
SCRIPT(cc_getWeapons);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_cc_getWeapons

Description:
Get weapons from depot

Parameters:
Profile - profile
Args - array

Returns:

Examples:
(begin example)
//
_result = [_agent, [_depot,_destination]] call ALIVE_fnc_cc_getWeapons;
(end)

See Also:

Author:
ARJay
Jman
---------------------------------------------------------------------------- */

params ["_agentData","_commandState","_commandName","_args","_state","_debug"];

private _agentID = _agentData select 2 select 3;
private _agent = _agentData select 2 select 5;

private _nextState = _state;
private _nextStateArgs = [];


// DEBUG -------------------------------------------------------------------------------------
if(_debug) then {
    ["Managed Script Command - [%1] called args: %2",_agentID,_args] call ALiVE_fnc_dump;
};
// DEBUG -------------------------------------------------------------------------------------

switch (_state) do {
    case "init": {

        // DEBUG -------------------------------------------------------------------------------------
        if (_debug) then {
            ["Managed Script Command - [%1] state: %2",_agentID,_state] call ALiVE_fnc_dump;
        };
        // DEBUG -------------------------------------------------------------------------------------

        _agent setVariable ["ALIVE_agentBusy", true, false];

        private _agentClusterID = _agentData select 2 select 9;
        private _agentCluster = [ALIVE_clusterHandler,"getCluster",_agentClusterID] call ALIVE_fnc_clusterHandler;

        private _position = _args select 0;

        //_target = [getPosASL _agent, 600, _targetSide] call ALIVE_fnc_getSideManOrPlayerNear;

        if !(isnil "_position") then {
            [_agent, _position] call ALiVE_fnc_doMoveRemote;

            _position = selectRandom ([_position,10] call ALIVE_fnc_findIndoorHousePositions);

            _nextStateArgs = _args;
            _nextState = "move";

            [_commandState, _agentID, [_agentData, [_commandName,"managed",_args,_nextState,_nextStateArgs]]] call ALIVE_fnc_hashSet;
        } else {
            _nextState = "done";
            [_commandState, _agentID, [_agentData, [_commandName,"managed",_args,_nextState,_nextStateArgs]]] call ALIVE_fnc_hashSet;
        };
    };

    case "move": {

        // DEBUG -------------------------------------------------------------------------------------
        if (_debug) then {
            ["Managed Script Command - [%1] state: %2",_agentID,_state] call ALiVE_fnc_dump;
        };
        // DEBUG -------------------------------------------------------------------------------------

        private _position = _args select 0;

        if !(isNil "_position") then {

            _agent setSpeedMode "LIMITED";
            _agent setBehaviour "CARELESS";

            private _handle = [_agent, _position, _args param [1, ""]] spawn {

                params ["_agent", "_position", "_faction"];

                sleep 60 + (random 120);

                // Given 5 minutes to get there. This used to wait for the civilian to stop with no time limit, so one
                // whose way was blocked, or who kept stopping to take cover, never finished and never gave up.
                private _giveUp = time + 300;
                waituntil {
                    [_agent,_position] call ALiVE_fnc_doMoveRemote;

                    sleep 10;

                    _agent call ALiVE_fnc_unitReadyRemote || {!(alive _agent)} || {(_agent distance2D _position) < 15} || {time > _giveUp}
                };

                // What the civilian brings back from the depot (#1178): a weapon and magazines from the depot faction's own
                // riflemen, so the era fits the map, kept out of sight until they use it. It used to be a suicide vest and two
                // charges that nothing ever used, so the civilian went back to normal life wearing a bomb.
                if (alive _agent && {(_agent distance2D _position) < 30}) then {
                    _agent setVariable ["ALIVE_Insurgent", true, false];
                    // the rifles the faction's soldiers carry and their magazines, read once per faction
                    if (isNil "ALiVE_civDepotArms") then { ALiVE_civDepotArms = createHashMap };
                    private _list = ALiVE_civDepotArms getOrDefault [_faction, []];
                    if (_list isEqualTo [] && {_faction != ""} && {!(_faction in ALiVE_civDepotArms)}) then {
                        {
                            private _unitMags = getArray (_x >> "magazines");
                            {
                                // an exported faction names its own weapon class for a weapon with attachments: the real one is handed out
                                private _w = getText (configFile >> "CfgWeapons" >> _x >> "ALiVE_FS_weapon");
                                if (_w == "") then { _w = _x };
                                // only rifles: every soldier class of the faction is read, gunners and marksmen too, so their
                                // machine guns and sniper rifles are left out, and the divers' underwater rifle
                                if (getNumber (configFile >> "CfgWeapons" >> _w >> "type") == 1 && {((_w call BIS_fnc_itemType) select 1) in ["AssaultRifle", "Rifle"]} && {getNumber (configFile >> "CfgWeapons" >> _w >> "canShootInWater") == 0}) then {
                                    private _compatible = compatibleMagazines _w;
                                    private _i = _unitMags findIf { _x in _compatible };
                                    private _mag = if (_i >= 0) then { _unitMags select _i } else { _compatible param [0, ""] };
                                    if (_mag != "" && {(_list findIf { (_x select 0) == _w }) < 0}) then { _list pushBack [_w, _mag] };
                                };
                            } forEach getArray (_x >> "weapons");
                        } forEach (format ["getText (_x >> 'faction') == '%1' && {getNumber (_x >> 'scope') == 2} && {configName _x isKindOf 'CAManBase'}", _faction] configClasses (configFile >> "CfgVehicles"));
                        ALiVE_civDepotArms set [_faction, _list];
                    };
                    // a faction with no rifles to copy falls back to the civilian weapons the rogue command uses
                    if (_list isEqualTo []) then {
                        _list = [ALIVE_civilianWeapons, faction _agent, []] call ALIVE_fnc_hashGet;
                        if (_list isEqualTo []) then { _list = [ALIVE_civilianWeapons, "CIV", []] call ALIVE_fnc_hashGet };
                    };
                    if (_list isNotEqualTo []) then { _agent setVariable ["ALiVE_depotArms", selectRandom _list, false] };
                };
                sleep 30;
            };

            _nextStateArgs = _args + [_handle];

            _nextState = "travel";
            [_commandState, _agentID, [_agentData, [_commandName,"managed",_args,_nextState,_nextStateArgs]]] call ALIVE_fnc_hashSet;
        } else {
            _nextState = "done";
            [_commandState, _agentID, [_agentData, [_commandName,"managed",_args,_nextState,_nextStateArgs]]] call ALIVE_fnc_hashSet;
        };
    };

    case "travel": {

        // DEBUG -------------------------------------------------------------------------------------
        if (_debug) then {
            ["Managed Script Command - [%1] state: %2",_agentID,_state] call ALiVE_fnc_dump;
        };
        // DEBUG -------------------------------------------------------------------------------------

        private _position = _args select 0;
        private _handle = _args select (count _args - 1);

        _nextStateArgs = _args;

        if !(alive _agent) exitwith {
                terminate _handle;

                _nextState = "done";
                [_commandState, _agentID, [_agentData, [_commandName,"managed",_args,_nextState,_nextStateArgs]]] call ALIVE_fnc_hashSet;
        };

        if (scriptDone _handle) then {
            _nextState = "armed";
            [_commandState, _agentID, [_agentData, [_commandName,"managed",_args,_nextState,_nextStateArgs]]] call ALIVE_fnc_hashSet;
        };
    };

    case "armed": {

        // Back from the depot with a weapon. Only in a town that is hostile (posture 40 or more, the level where its
        // civilians go rogue 4 times in 10) do they use it: they wait at home, unarmed to look at, until an enemy of the
        // depot's side comes within 600 m, then arm and go for them (cc_rogueTarget). Elsewhere, or after 30 minutes
        // with nobody to fight, the weapon is put by and they go back to normal life.
        private _arms = _agent getVariable ["ALiVE_depotArms", []];
        private _sides = _args param [2, []];
        private _cluster = [ALIVE_clusterHandler, "getCluster", _agentData select 2 select 9] call ALIVE_fnc_clusterHandler;
        private _posture = if (isNil "_cluster") then {0} else {[_cluster, "posture", 0] call ALIVE_fnc_hashGet};

        if (!alive _agent || {_arms isEqualTo []} || {_sides isEqualTo []} || {_posture < 40}) exitWith {
            _nextState = "done";
            [_commandState, _agentID, [_agentData, [_commandName,"managed",_args,_nextState,_nextStateArgs]]] call ALIVE_fnc_hashSet;
        };

        private _homePosition = _agentData select 2 select 10;
        private _positions = [_homePosition,15] call ALIVE_fnc_findIndoorHousePositions;
        if (count _positions > 0) then {
            [_agent] call ALIVE_fnc_agentSelectSpeedMode;
            [_agent, selectRandom _positions] call ALiVE_fnc_doMoveRemote;
        };

        _nextStateArgs = _args + [time + 1800];
        _nextState = "wait";
        [_commandState, _agentID, [_agentData, [_commandName,"managed",_args,_nextState,_nextStateArgs]]] call ALIVE_fnc_hashSet;
    };

    case "wait": {

        private _arms = _agent getVariable ["ALiVE_depotArms", []];
        private _sides = _args param [2, []];
        private _until = _args select (count _args - 1);

        if (!alive _agent || {time > _until}) exitWith {
            _nextState = "done";
            [_commandState, _agentID, [_agentData, [_commandName,"managed",_args,_nextState,_nextStateArgs]]] call ALIVE_fnc_hashSet;
        };

        private _found = "";
        {
            if (_found == "" && {([getPosASL _agent, 600, [_x] call ALIVE_fnc_sideTextToObject] call ALIVE_fnc_getSideManOrPlayerNear) isNotEqualTo []}) then { _found = _x };
        } forEach _sides;

        if (_found != "") then {
            _arms params ["_weapon", "_mag"];
            _agent addMagazines [_mag, 3];
            _agent addWeapon _weapon;
            _agent setVariable ["ALIVE_agentArmed", true, false];
            _agent setVariable ["ALiVE_depotArms", nil, false];
            if (_debug) then { ["Managed Script Command - [%1] armed from the depot with %2, going for %3", _agentID, _weapon, _found] call ALiVE_fnc_dump };
            // the rogue command takes over from here, without the vest it would otherwise put on
            [_agentData, "setActiveCommand", ["ALIVE_fnc_cc_rogueTarget", "managed", [[_found], true]]] call ALIVE_fnc_civilianAgent;
        } else {
            _nextStateArgs = _args;
            [_commandState, _agentID, [_agentData, [_commandName,"managed",_args,_nextState,_nextStateArgs]]] call ALIVE_fnc_hashSet;
        };
    };

    case "done": {

        // DEBUG -------------------------------------------------------------------------------------
        if (_debug) then {
            ["Managed Script Command - [%1] state: %2",_agentID,_state] call ALiVE_fnc_dump;
        };
        // DEBUG -------------------------------------------------------------------------------------

        _agent setVariable ["ALiVE_depotArms", nil, false];

        if (alive _agent) then {
            _agent setCombatMode "WHITE";
            _agent setBehaviour "SAFE";
            _agent setSkill 0.1;

            private _homePosition = _agentData select 2 select 10;
            private _positions = [_homePosition,15] call ALIVE_fnc_findIndoorHousePositions;

            if (count _positions > 0) then {
                private _position = _positions call BIS_fnc_arrayPop;
                [_agent] call ALIVE_fnc_agentSelectSpeedMode;

                [_agent, _position] call ALiVE_fnc_doMoveRemote;
            };

            _agent setVariable ["ALIVE_agentBusy", false, false];
        };

        _nextState = "complete";
        _nextStateArgs = [];

        [_commandState, _agentID, [_agentData, [_commandName,"managed",_args,_nextState,_nextStateArgs]]] call ALIVE_fnc_hashSet;
    };
};