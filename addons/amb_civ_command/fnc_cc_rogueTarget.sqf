#include "\x\alive\addons\amb_civ_command\script_component.hpp"
SCRIPT(cc_rogueTarget);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_cc_rogueTarget

Description:
Rogue targeted agent command for civilians

Parameters:
Profile - profile
Args - array

Returns:

Examples:
(begin example)
//
_result = [_agent, []] call ALIVE_fnc_cc_rogueTarget;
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

    case "init":{

        // DEBUG -------------------------------------------------------------------------------------
        if(_debug) then {
            ["Managed Script Command - [%1] state: %2",_agentID,_state] call ALiVE_fnc_dump;
        };
        // DEBUG -------------------------------------------------------------------------------------

        _agent setVariable ["ALIVE_agentBusy", true, false];
        _agent setVariable ["ALIVE_Insurgent", true, false];
        // a civilian armed from an insurgent depot (cc_getWeapons) comes without the vest and charges
        if !(_args param [1, false]) then {
            // Vest class drawn from global override if set; falls back to default ALiVE vest.
            // Set ALIVE_civCommandSuicideVest in mission init or via amb_civ_population to customise.
            // Accepts a comma-separated list for random selection e.g. "V_ALiVE_Suicide_Vest,V_Chestrig_khk"
            private _vestRaw = if (isNil "ALIVE_civCommandSuicideVest" || {ALIVE_civCommandSuicideVest == ""}) then {
                "V_ALiVE_Suicide_Vest"
            } else {
                ALIVE_civCommandSuicideVest
            };
            private _vestList = [_vestRaw, " ", ""] call CBA_fnc_replace;
            _vestList = [_vestList, ","] call CBA_fnc_split;
            _agent addVest (selectRandom _vestList);
            _agent addMagazines ["DemoCharge_Remote_Mag", 2];
        };

        private _agentClusterID = _agentData select 2 select 9;
        private _agentCluster = [ALIVE_clusterHandler,"getCluster",_agentClusterID] call ALIVE_fnc_clusterHandler;

        private _targetSide = selectRandom (_args select 0);
        _targetSide = [_targetSide] call ALIVE_fnc_sideTextToObject;

        private _target = [getPosASL _agent, 600, _targetSide] call ALIVE_fnc_getSideManOrPlayerNear;

        if(count _target > 0) then {

            _target = _target select 0;

            private _armed = _agent getVariable ["ALIVE_agentArmed", false];

            if(_armed) then {
                 _nextStateArgs = [_target];

                _nextState = "target";
                [_commandState, _agentID, [_agentData, [_commandName,"managed",_args,_nextState,_nextStateArgs]]] call ALIVE_fnc_hashSet;
            }else{
                private _homePosition = _agentData select 2 select 10;
                private _positions = [_homePosition,5] call ALIVE_fnc_findIndoorHousePositions;

                if(count _positions > 0) then {
                    private _position = _positions call BIS_fnc_arrayPop;
                    [_agent] call ALIVE_fnc_agentSelectSpeedMode;
                    [_agent, _position] call ALiVE_fnc_doMoveRemote;

                    _nextStateArgs = [_target];

                    _nextState = "arm";
                    [_commandState, _agentID, [_agentData, [_commandName,"managed",_args,_nextState,_nextStateArgs]]] call ALIVE_fnc_hashSet;
                }else{
                    _nextState = "done";
                    [_commandState, _agentID, [_agentData, [_commandName,"managed",_args,_nextState,_nextStateArgs]]] call ALIVE_fnc_hashSet;
                };
            };
        }else{
            _nextState = "done";
            [_commandState, _agentID, [_agentData, [_commandName,"managed",_args,_nextState,_nextStateArgs]]] call ALIVE_fnc_hashSet;
        };

    };

    case "arm":{

        // DEBUG -------------------------------------------------------------------------------------
        if(_debug) then {
            ["Managed Script Command - [%1] state: %2",_agentID,_state] call ALiVE_fnc_dump;
        };
        // DEBUG -------------------------------------------------------------------------------------

        if(_agent call ALiVE_fnc_unitReadyRemote) then {

            //arm
            private _faction = _agentData select 2 select 7;
            private _weapons = [ALIVE_civilianWeapons, _faction,[["hgun_Pistol_heavy_01_F","11Rnd_45ACP_Mag"],["hgun_PDW2000_F","30Rnd_9x21_Mag"],["SMG_02_ARCO_pointg_F","30Rnd_9x21_Mag"],["arifle_TRG21_F","30Rnd_556x45_Stanag"]]] call ALIVE_fnc_hashGet;

            if(count _weapons == 0) then {
                _weapons = [ALIVE_civilianWeapons, "CIV"] call ALIVE_fnc_hashGet;
            };

            if(count _weapons > 0) then {
                private _weaponGroup = selectRandom _weapons;
                private _weapon = _weaponGroup select 0;
                private _ammo = _weaponGroup select 1;

                _agent addWeapon _weapon;
                _agent addMagazine _ammo;
                _agent addMagazine _ammo;

                _agent setVariable ["ALIVE_agentArmed", true, false];

                _nextStateArgs = _args;

                _nextState = "target";
                [_commandState, _agentID, [_agentData, [_commandName,"managed",_args,_nextState,_nextStateArgs]]] call ALIVE_fnc_hashSet;
            }else{
                _nextState = "done";
                [_commandState, _agentID, [_agentData, [_commandName,"managed",_args,_nextState,_nextStateArgs]]] call ALIVE_fnc_hashSet;
            };
        };

    };

    case "target":{

        // DEBUG -------------------------------------------------------------------------------------
        if(_debug) then {
            ["Managed Script Command - [%1] state: %2",_agentID,_state] call ALiVE_fnc_dump;
        };
        // DEBUG -------------------------------------------------------------------------------------

        private _target = _args select 0;

        if!(isNil "_target") then {

            _agent setSkill 0.3 + random 0.5;

            [_agent] call ALIVE_fnc_agentSelectSpeedMode;
            [_agent, getPosASL _target] call ALiVE_fnc_doMoveRemote;

            _nextStateArgs = _args;

            _nextState = "travel";
            [_commandState, _agentID, [_agentData, [_commandName,"managed",_args,_nextState,_nextStateArgs]]] call ALIVE_fnc_hashSet;
        }else{
            _nextState = "done";
            [_commandState, _agentID, [_agentData, [_commandName,"managed",_args,_nextState,_nextStateArgs]]] call ALIVE_fnc_hashSet;
        };

    };

    case "travel":{

        // DEBUG -------------------------------------------------------------------------------------
        if(_debug) then {
            ["Managed Script Command - [%1] state: %2",_agentID,_state] call ALiVE_fnc_dump;
        };
        // DEBUG -------------------------------------------------------------------------------------

        private _target = _args select 0;

        if(_agent call ALiVE_fnc_unitReadyRemote) then {

            if((isNil "_target") || !(alive _target)) then {
                _nextState = "done";
                [_commandState, _agentID, [_agentData, [_commandName,"managed",_args,_nextState,_nextStateArgs]]] call ALIVE_fnc_hashSet;
            };

            if(_agent distance _target > 20) then {
                [_agent, _target] call ALIVE_fnc_addToEnemyGroup;
                _agent setCombatMode "RED";
                _agent setBehaviour "AWARE";
                // Do NOT use addRating with extreme negative values — driving below -2000
                // flips the unit's effective side in Arma, causing loss of hostile intent.
                // addToEnemyGroup + combat mode is sufficient.
                [_agent] call ALIVE_fnc_agentSelectSpeedMode;
                [_agent, getPosASL _target] call ALiVE_fnc_doMoveRemote;
            }else{

                _agent doTarget _target;

                _nextState = "done";
                [_commandState, _agentID, [_agentData, [_commandName,"managed",_args,_nextState,_nextStateArgs]]] call ALIVE_fnc_hashSet;
            };
        };

    };

    case "done":{

        // DEBUG -------------------------------------------------------------------------------------
        if(_debug) then {
            ["Managed Script Command - [%1] state: %2",_agentID,_state] call ALiVE_fnc_dump;
        };
        // DEBUG -------------------------------------------------------------------------------------

        _agent setVariable ["ALIVE_agentBusy", false, false];

        if(alive _agent) then {
            _agent setCombatMode "WHITE";
            _agent setBehaviour "SAFE";
            _agent setSkill 0.1;
        };

        _nextState = "complete";
        _nextStateArgs = [];

        [_commandState, _agentID, [_agentData, [_commandName,"managed",_args,_nextState,_nextStateArgs]]] call ALIVE_fnc_hashSet;

    };

};
