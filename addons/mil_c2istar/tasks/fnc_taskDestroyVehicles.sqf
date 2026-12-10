#include "\x\alive\addons\mil_c2istar\script_component.hpp"
SCRIPT(taskDestroyVehicles);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_taskDestroyVehicles

Description:
Assault Task

Parameters:

Returns:

Examples:
(begin example)
(end)

See Also:

Author:
ARJay
Jman
---------------------------------------------------------------------------- */

private ["_taskState","_taskID","_task","_params","_debug","_result","_nextState"];

_taskState = _this select 0;
_taskID = _this select 1;
_task = _this select 2;
_params = _this select 3;
_debug = _this select 4;
_result = [];

switch (_taskState) do {
    case "init":{

        private["_taskID","_requestPlayerID","_taskSide","_taskFaction","_taskLocationType","_taskLocation","_taskEnemyFaction","_taskCurrent",
        "_taskApplyType","_taskEnemySide","_targetSector","_targetVehicles","_taskPlayers","_targets"];

        _taskID = _task select 0;
        _requestPlayerID = _task select 1;
        _taskSide = _task select 2;
        _taskFaction = _task select 3;
        _taskLocationType = _task select 5;
        _taskLocation = _task select 6;
        _taskPlayers = _task select 7;
        _taskEnemyFaction = _task select 8;
        _taskCurrent = _task select 9;
        _taskApplyType = _task select 10;

        if (_taskID == "") exitwith {["C2ISTAR - Task DestroyVehicles - Wrong input for _taskID!"] call ALiVE_fnc_Dump};
        if (_requestPlayerID == "") exitwith {["C2ISTAR - Task DestroyVehicles - Wrong input for _requestPlayerID!"] call ALiVE_fnc_Dump};
        if (_taskFaction == "") exitwith {["C2ISTAR - Task DestroyVehicles - Wrong input for _taskFaction!"] call ALiVE_fnc_Dump};
        if (_taskLocationType == "") exitwith {["C2ISTAR - Task DestroyVehicles - Wrong input for _taskLocationType!"] call ALiVE_fnc_Dump};
        if (count _taskLocation == 0) exitwith {["C2ISTAR - Task DestroyVehicles - Wrong input for _taskLocation!"] call ALiVE_fnc_Dump};
        if (count _taskPlayers == 0) exitwith {["C2ISTAR - Task DestroyVehicles - Wrong input for _taskPlayers!"] call ALiVE_fnc_Dump};
        if (_taskEnemyFaction == "") exitwith {["C2ISTAR - Task DestroyVehicles - Wrong input for _taskEnemyFaction!"] call ALiVE_fnc_Dump};
        if (_taskApplyType == "") exitwith {["C2ISTAR - Task DestroyVehicles - Wrong input for _taskApplyType!"] call ALiVE_fnc_Dump};

        // #426 - heli shoot-down variant: payload (index 12) element 3 flags it,
        // element 4 carries the heli's vehicle profile ID. Existing callers pass
        // a 3-element (convoy) or no index-12 payload, so _isHeli stays false.
        private _isHeli = false;
        private _heliProfileID = "";
        if (count _task > 12) then {
            private _p = _task select 12;
            _isHeli = (_p param [3, ""]) == "HELI";
            _heliProfileID = _p param [4, ""];
        };

        _taskEnemySide = _taskEnemyFaction call ALiVE_fnc_factionSide;
        _taskEnemySide = [_taskEnemySide] call ALIVE_fnc_sideObjectToNumber;
        _taskEnemySide = [_taskEnemySide] call ALIVE_fnc_sideNumberToText;

        // establish the location for the task
        // get enemy vehicles

        //Freezes game for a few seconds
        //_targetSector = [_taskLocation,_taskLocationType,_taskEnemySide] call ALIVE_fnc_taskGetSideSectorVehicles;
        //_targetVehicles = [_targetSector,_taskEnemySide] call ALIVE_fnc_taskGetRandomSideVehicleFromSector;

        if (count _task > 11) then {

            _targetVehicles = _task select 11;

        } else {

            _targets = +([ALiVE_profileHandler, "getProfilesByType", "vehicle"] call ALIVE_fnc_profileHandler);

            _targets = [_targets,[_taskLocation,_taskEnemySide],{
                private ["_profile","_pos"];

                _profile = [ALiVE_ProfileHandler, "getProfile",_x] call ALIVE_fnc_ProfileHandler;
                _pos = [_profile,"position"] call ALiVE_fnc_HashGet;

                _pos distance _Input0
            },"ASCEND",{
                private ["_profile","_side"];

                _profile = [ALiVE_ProfileHandler, "getProfile",_x] call ALIVE_fnc_ProfileHandler;
                _side = [_profile,"side"] call ALiVE_fnc_HashGet;

                count ([_profile,"entitiesInCommandOf",[]] call ALiVE_fnc_HashGet) > 0 && {_side == _Input1};
            }] call ALiVE_fnc_SortBy;

            // Tasks Only Against Known Enemy (C2ISTAR module): only what the side knows of (ALIVE_fnc_taskKnownEnemy);
            // a task placed on the map is the player's own choice
            if (_taskLocationType != "Map") then { _targets = ["vehicles", _taskSide, _targets] call ALIVE_fnc_taskKnownEnemy };
            // skip a target another task is already aimed at, and claim this one (ALIVE_fnc_taskTargetClaim)
            _targets = ["outside", _targets] call ALIVE_fnc_taskTargetClaim;
            _targets = ["free", _targets] call ALIVE_fnc_taskTargetClaim;
            _targetVehicles = if (count _targets > 0) then {[_targets select 0]} else {[]};
            if (count _targetVehicles > 0) then { ["claim", _targetVehicles select 0] call ALIVE_fnc_taskTargetClaim };
        };

        if(count _targetVehicles > 0) then {

            private["_targetVehicle","_vehicleProfile","_vehiclePosition","_vehicleType","_vehicleName"];

            private _targetVehicle = _targetVehicles select 0;
            private _vehicleProfile = [];
            private _vehiclePosition = _taskLocation;
            private _vehicleType = "";

            if (typeName _targetVehicle != "OBJECT") then {
                _vehicleProfile = [ALIVE_profileHandler, "getProfile", _targetVehicle] call ALIVE_fnc_profileHandler;
                // _vehicleProfile call ALIVE_fnc_inspectHash;
                // artillery destroy tasks pass their targets at index 11 and
                // a deliberately fuzzed location (counter-battery intel, not
                // psychic) - keep it. The auto/player-anchored path computes
                // its target HERE and must snap the marker to the vehicle's
                // true profile position, not the requesting player's location
                // #426 - a heli target is a profile-ID string that could be
                // reaped between raise and init; getProfile then returns nil.
                // Guard the dereferences (position stays _taskLocation, type "").
                if (!isNil "_vehicleProfile") then {
                    if (count _task <= 11) then {
                        _vehiclePosition = _vehicleProfile select 2 select 2;
                    };
                    _vehicleType = _vehicleProfile select 2 select 11;
                };
            } else {
                // convoy/counter-battery callers pass objects at index 11 with a
                // deliberately fuzzed reveal location (index 6) - keep it, don't
                // leak the object's true spawn position. Only the auto path (no
                // index 11) snaps the marker to the object itself.
                if (count _task <= 11) then {
                    _vehiclePosition = position _targetVehicle;
                };
                _vehicleType = typeof _targetVehicle;
            };

            _vehicleName = getText(configFile >> "CfgVehicles" >> _vehicleType >> "displayName");

            private["_stagingPosition","_dialogOptions","_dialogOption"];

            // select the random text

            _dialogOptions = [ALIVE_generatedTasks, if (_isHeli) then {"DestroyHeli"} else {"DestroyVehicles"}] call ALIVE_fnc_hashGet;
            _dialogOptions = _dialogOptions select 1;
            _dialogOption = +(selectRandom _dialogOptions);

            // format the dialog options

            private["_nearestTown","_dialog","_formatTitle","_formatDescription","_formatChat","_formatMessage","_formatMessageText"];

            _nearestTown = [_vehiclePosition] call ALIVE_fnc_taskGetNearestLocationName;

            _dialog = [_dialogOption,"Parent"] call ALIVE_fnc_hashGet;

            _formatTitle = [_dialog,"title"] call ALIVE_fnc_hashGet;
            _formatTitle = format[_formatTitle,_vehicleName];
            [_dialog,"title",_formatTitle] call ALIVE_fnc_hashSet;

            _formatDescription = [_dialog,"description"] call ALIVE_fnc_hashGet;
            _formatDescription = format[_formatDescription,_vehicleName,_nearestTown];
            [_dialog,"description",_formatDescription] call ALIVE_fnc_hashSet;

            _dialog = [_dialogOption,"Destroy"] call ALIVE_fnc_hashGet;

            _formatDescription = [_dialog,"description"] call ALIVE_fnc_hashGet;
            _formatDescription = format[_formatDescription,_vehicleName,_nearestTown];
            [_dialog,"description",_formatDescription] call ALIVE_fnc_hashSet;

            _formatChat = [_dialog,"chat_start"] call ALIVE_fnc_hashGet;
            _formatMessage = _formatChat select 0;
            _formatMessageText = _formatMessage select 1;
            _formatMessageText = format[_formatMessageText,_vehicleName,_nearestTown];
            _formatMessage set [1,_formatMessageText];
            _formatChat set [0,_formatMessage];
            [_dialog,"chat_start",_formatChat] call ALIVE_fnc_hashSet;

            // create the tasks

            private["_state","_tasks","_taskIDs","_dialog","_taskTitle","_taskDescription","_newTask","_newTaskID","_taskParams","_taskSource"];

            if(_taskCurrent == 'Y')then {
                _state = "Assigned";
            }else{
                _state = "Created";
            };

            _tasks = [];
            _taskIDs = [];

            // create the parent task

            _dialog = [_dialogOption,"Parent"] call ALIVE_fnc_hashGet;
            _taskTitle = [_dialog,"title"] call ALIVE_fnc_hashGet;
            _taskDescription = [_dialog,"description"] call ALIVE_fnc_hashGet;
            _taskSource = format["%1-DestroyVehicles-Parent",_taskID];
            _newTask = [_taskID,_requestPlayerID,_taskSide,_vehiclePosition,_taskFaction,_taskTitle,_taskDescription,_taskPlayers,_state,_taskApplyType,"N","None",_taskSource,false];

            _tasks pushback _newTask;
            _taskIDs pushback _taskID;

            // create the destroy task

            _dialog = [_dialogOption,"Destroy"] call ALIVE_fnc_hashGet;
            _taskTitle = [_dialog,"title"] call ALIVE_fnc_hashGet;
            _taskDescription = [_dialog,"description"] call ALIVE_fnc_hashGet;
            _newTaskID = format["%1_c2",_taskID];
            _taskSource = format["%1-DestroyVehicles-Destroy",_taskID];
            _newTask = [_newTaskID,_requestPlayerID,_taskSide,_vehiclePosition,_taskFaction,_taskTitle,_taskDescription,_taskPlayers,_state,_taskApplyType,_taskCurrent,_taskID,_taskSource,true];

            _tasks pushback _newTask;
            _taskIDs pushback _newTaskID;

            // store task data in the params for this task set

            _taskParams = [] call ALIVE_fnc_hashCreate;
            [_taskParams,"nextTask",_taskIDs select 1] call ALIVE_fnc_hashSet;
            [_taskParams,"taskIDs",_taskIDs] call ALIVE_fnc_hashSet;
            [_taskParams,"dialog",_dialogOption] call ALIVE_fnc_hashSet;
            [_taskParams,"enemyFaction",_taskEnemyFaction] call ALIVE_fnc_hashSet;
            [_taskParams,"vehicleProfileIDs",_targetVehicles] call ALIVE_fnc_hashSet;
            [_taskParams,"lastState",""] call ALIVE_fnc_hashSet;

            // Task-bound lock: flag the target vehicles' crew entities
            // as busy so OPCOM's TACOM reassignment skips them. The
            // utility expands vehicle profile IDs into their crew entity
            // profile IDs (entitiesInCommandOf + entitiesInCargoOf) and
            // sets busy on each — OPCOM gates troop selection on the
            // entity's busy flag, not the vehicle's. Released centrally
            // on Succeeded / Failed / Canceled via the taskHandler hook.
            // Only profile-ID (string) targets expand into crew entities;
            // raw objects (convoy trucks) have none and taskLockProfiles
            // expects ID strings, so it is skipped for object targets.
            // #426: a heli target IS a profile-ID string but must NOT lock -
            // taskLockProfiles clearWaypoints's the pilot entity, stripping the
            // delivery waypoint and wrecking the flight the task rides.
            if (_targetVehicles isEqualTypeAll "" && {!_isHeli}) then {
                [_newTaskID, _targetVehicles] call ALIVE_fnc_taskLockProfiles;
            };

            // #263: convoy ambush metadata (index 12) - lets the Destroy stage
            // read the mil_logistics latch instead of bare `alive`, which can't
            // tell "deleted after delivery" from "destroyed".
            if (count _task > 12) then {
                private _convoyPayload = _task select 12;
                [_taskParams,"convoyID",_convoyPayload select 0] call ALIVE_fnc_hashSet;
                [_taskParams,"destPos",_convoyPayload select 1] call ALIVE_fnc_hashSet;
                [_taskParams,"popEffect",_convoyPayload select 2] call ALIVE_fnc_hashSet;
                [_taskParams,"nullTicks",0] call ALIVE_fnc_hashSet;
                // #426 - heli variant: which latch the Destroy stage reads + the tracked profile
                [_taskParams,"latchVar", if (_isHeli) then {"ALIVE_MLHeliTaskStates"} else {"ALIVE_MLConvoyTaskStates"}] call ALIVE_fnc_hashSet;
                [_taskParams,"heliProfileID",_heliProfileID] call ALIVE_fnc_hashSet;
            };

            // return the created tasks and params

            _result = [_tasks,_taskParams];

        } else {
            ["C2ISTAR - Task DestroyVehicles - No vehicles for side %1 found! Aborting...",_taskEnemySide] call ALiVE_fnc_Dump;
        };

    };
    case "Parent":{

    };
    case "Destroy":{

        private["_taskID","_requestPlayerID","_taskSide","_taskPosition","_taskFaction","_taskTitle","_taskDescription","_taskPlayers",
        "_vehicleProfiles","_vehiclesState","_allDestroyed","_lastState","_taskDialog","_vehicles","_currentTaskDialog","_taskEnemyFaction","_taskEnemySide"];

        _taskID = _task select 0;
        _requestPlayerID = _task select 1;
        _taskSide = _task select 2;
        _taskPosition = _task select 3;
        _taskFaction = _task select 4;
        _taskTitle = _task select 5;
        _taskDescription = _task select 6;
        _taskPlayers = _task select 7 select 0;

        _lastState = [_params,"lastState"] call ALIVE_fnc_hashGet;
        _taskDialog = [_params,"dialog"] call ALIVE_fnc_hashGet;
        _currentTaskDialog = [_taskDialog,_taskState] call ALIVE_fnc_hashGet;
        _vehicleProfiles = [_params,"vehicleProfileIDs"] call ALIVE_fnc_hashGet;

        if(_lastState != "Destroy") then {

            ["chat_start",_currentTaskDialog,_taskSide,_taskPlayers] call ALIVE_fnc_taskCreateRadioBroadcastForPlayers;

            [_params,"lastState","Destroy"] call ALIVE_fnc_hashSet;
        };

        // #263: convoy ambush - the target is a real truck object, so its
        // outcome is read from the mil_logistics latch. Bare `alive` cannot
        // tell "deleted after delivery" (ambush failed) from "destroyed"
        // (ambush succeeded), because `alive objNull` is false either way.
        private _convoyID = [_params,"convoyID",""] call ALIVE_fnc_hashGet;

        if (_convoyID != "") then {

            private _popEffect = [_params,"popEffect",false] call ALIVE_fnc_hashGet;
            private _destPos = [_params,"destPos",_taskPosition] call ALIVE_fnc_hashGet;
            private _cvyEnemyFaction = [_params,"enemyFaction"] call ALIVE_fnc_hashGet;
            private _cvyEnemySide = _cvyEnemyFaction call ALiVE_fnc_factionSide;
            // #426 - heli variant reads a different latch and tracks a profile
            private _latchVar = [_params,"latchVar","ALIVE_MLConvoyTaskStates"] call ALIVE_fnc_hashGet;
            private _heliProfileID = [_params,"heliProfileID",""] call ALIVE_fnc_hashGet;
            private _latchHash = missionNamespace getVariable _latchVar;
            private _convoyState = if (isNil "_latchHash") then {"enroute"} else {
                ([_latchHash, _convoyID, ["enroute",0]] call ALIVE_fnc_hashGet) select 0
            };

            private _anyAlive = false;
            private _anyNonNull = false;
            if (_heliProfileID != "") then {
                // #426 - the heli virtualises mid-flight; liveness comes from the
                // profile (_vehicleProfiles holds a profile-ID STRING here, on which
                // isNull/alive would be a type error), not from a live object
                private _vProf = [ALIVE_profileHandler, "getProfile", _heliProfileID] call ALIVE_fnc_profileHandler;
                if (!isNil "_vProf") then {
                    _anyNonNull = true;
                    private _hObj = _vProf select 2 select 10;
                    _anyAlive = isNull _hObj || {alive _hObj};
                };
            } else {
                {
                    if (!isNull _x) then {
                        _anyNonNull = true;
                        if (alive _x) then { _anyAlive = true; };
                    };
                } forEach _vehicleProfiles;
            };
            // target died before the ML monitor latched "destroyed"
            if (_convoyState == "enroute" && _anyNonNull && {!_anyAlive}) then { _convoyState = "destroyed"; };

            switch (_convoyState) do {
                case "destroyed":{
                    // ambush succeeded
                    [_params,"nextTask",""] call ALIVE_fnc_hashSet;
                    _task set [8,"Succeeded"];
                    _task set [10,"N"];
                    _result = _task;
                    [_taskPlayers,_taskID] call ALIVE_fnc_taskDeleteMarkersForPlayers;
                    [_taskID] call ALIVE_fnc_taskReleaseTaskLocks;
                    ["chat_success",_currentTaskDialog,_taskSide,_taskPlayers] call ALIVE_fnc_taskCreateRadioBroadcastForPlayers;
                    [_currentTaskDialog,_taskSide,_taskFaction] call ALIVE_fnc_taskCreateReward;
                    if (_popEffect isEqualTo true) then {
                        [_destPos,_taskSide,10,["","DestroyVehicles",3000,"success"]] call ALIVE_fnc_taskApplyPopulationEffect;
                    };
                };
                case "arrived":{
                    // convoy got through - ambush failed
                    [_params,"nextTask",""] call ALIVE_fnc_hashSet;
                    _task set [8,"Failed"];
                    _task set [10,"N"];
                    _result = _task;
                    [_taskPlayers,_taskID] call ALIVE_fnc_taskDeleteMarkersForPlayers;
                    [_taskID] call ALIVE_fnc_taskReleaseTaskLocks;
                    ["chat_failed",_currentTaskDialog,_taskSide,_taskPlayers] call ALIVE_fnc_taskCreateRadioBroadcastForPlayers;
                    if (_popEffect isEqualTo true) then {
                        [_destPos,_taskSide,10,["","DestroyVehicles",3000,"failure"]] call ALIVE_fnc_taskApplyPopulationEffect;
                    };
                };
                case "aborted":{
                    [_params,"nextTask",""] call ALIVE_fnc_hashSet;
                    _task set [8,"Canceled"];
                    _task set [10,"N"];
                    _result = _task;
                    [_taskPlayers,_taskID] call ALIVE_fnc_taskDeleteMarkersForPlayers;
                    [_taskID] call ALIVE_fnc_taskReleaseTaskLocks;
                };
                default {
                    // still enroute
                    if (!_anyNonNull) then {
                        // convoy objects gone but no terminal latch - the ML
                        // monitor likely died; cancel after 3 idle ticks
                        private _nullTicks = ([_params,"nullTicks",0] call ALIVE_fnc_hashGet) + 1;
                        [_params,"nullTicks",_nullTicks] call ALIVE_fnc_hashSet;
                        if (_nullTicks >= 3) then {
                            [_params,"nextTask",""] call ALIVE_fnc_hashSet;
                            _task set [8,"Canceled"];
                            _task set [10,"N"];
                            _result = _task;
                            [_taskPlayers,_taskID] call ALIVE_fnc_taskDeleteMarkersForPlayers;
                            [_taskID] call ALIVE_fnc_taskReleaseTaskLocks;
                        };
                    } else {
                        [_params,"nullTicks",0] call ALIVE_fnc_hashSet;
                        if (_heliProfileID != "") then {
                            // #426 - mark the heli (air icon) at its live or virtual position
                            private _vProf = [ALIVE_profileHandler, "getProfile", _heliProfileID] call ALIVE_fnc_profileHandler;
                            if (!isNil "_vProf") then {
                                private _hObj = _vProf select 2 select 10;
                                private _mPos = if (!isNull _hObj) then { getPos _hObj } else { +(_vProf select 2 select 2) };
                                [_mPos,_cvyEnemySide,_taskPlayers,_taskID,"vehicle","Helicopter",_taskTitle] call ALIVE_fnc_taskCreateMarkersForPlayers;
                            };
                        } else {
                            {
                                if (alive _x) then {
                                    [getPos _x,_cvyEnemySide,_taskPlayers,_taskID,"vehicle",typeOf _x,_taskTitle] call ALIVE_fnc_taskCreateMarkersForPlayers;
                                };
                            } forEach _vehicleProfiles;
                        };
                    };
                };
            };

        } else {

        if (typename (_vehicleProfiles select 0) == "STRING") then {
            _vehiclesState = [_vehicleProfiles] call ALIVE_fnc_taskGetStateOfVehicleProfiles;
            _allDestroyed = [_vehiclesState,"allDestroyed"] call ALIVE_fnc_hashGet;
        } else {
            _allDestroyed = true;
            {
                if (alive _x) then {
                    _allDestroyed = false;
                };
            } foreach _vehicleProfiles;
            _vehiclesState = [] call ALIVE_fnc_hashCreate;
        };

        if(_allDestroyed) then {

            [_params,"nextTask",""] call ALIVE_fnc_hashSet;

            _task set [8,"Succeeded"];
            _task set [10, "N"];
            _result = _task;

            [_taskPlayers,_taskID] call ALIVE_fnc_taskDeleteMarkersForPlayers;

            // Release the task-bound lock. taskHandler's terminal-state
            // hook will also catch this — idempotent so calling here
            // first is safe.
            [_taskID] call ALIVE_fnc_taskReleaseTaskLocks;

            ["chat_success",_currentTaskDialog,_taskSide,_taskPlayers] call ALIVE_fnc_taskCreateRadioBroadcastForPlayers;

            [_currentTaskDialog,_taskSide,_taskFaction] call ALIVE_fnc_taskCreateReward;

        }else{

            private["_taskEnemyFaction","_taskEnemySide","_profiles","_position","_objectType"];

            _taskEnemyFaction = [_params,"enemyFaction"] call ALIVE_fnc_hashGet;
            _taskEnemySide = _taskEnemyFaction call ALiVE_fnc_factionSide;

            _profiles = [_vehiclesState,"profiles",[]] call ALIVE_fnc_hashGet;

            {
                _position = _x select 2 select 2;
                _objectType = _x select 2 select 6;
                [_position,_taskEnemySide,_taskPlayers,_taskID,"vehicle",_objectType,_taskTitle] call ALIVE_fnc_taskCreateMarkersForPlayers;

            } forEach _profiles;

        };

        };

    };
};

_result
