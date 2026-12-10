#include "\x\alive\addons\mil_c2istar\script_component.hpp"
SCRIPT(taskSEAD);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_taskSEAD

Description:
SEAD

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

        if (_taskID == "") exitwith {["C2ISTAR - Task SEAD - Wrong input for _taskID!"] call ALiVE_fnc_Dump};
        if (_requestPlayerID == "") exitwith {["C2ISTAR - Task SEAD - Wrong input for _requestPlayerID!"] call ALiVE_fnc_Dump};
        if (_taskFaction == "") exitwith {["C2ISTAR - Task SEAD - Wrong input for _taskFaction!"] call ALiVE_fnc_Dump};
        if (_taskLocationType == "") exitwith {["C2ISTAR - Task SEAD - Wrong input for _taskLocationType!"] call ALiVE_fnc_Dump};
        if (count _taskLocation == 0) exitwith {["C2ISTAR - Task SEAD - Wrong input for _taskLocation!"] call ALiVE_fnc_Dump};
        if (count _taskPlayers == 0) exitwith {["C2ISTAR - Task SEAD - Wrong input for _taskPlayers!"] call ALiVE_fnc_Dump};
        if (_taskEnemyFaction == "") exitwith {["C2ISTAR - Task SEAD - Wrong input for _taskEnemyFaction!"] call ALiVE_fnc_Dump};
        if (_taskApplyType == "") exitwith {["C2ISTAR - Task SEAD - Wrong input for _taskApplyType!"] call ALiVE_fnc_Dump};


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
            // Tasks Only Against Known Enemy covers a site handed over too (#1153, A. Ares): the Air Commander sees
            // every enemy air defence in its airspaces, spawned or virtual, whether or not the side has seen it, so
            // one it hands to players passes the same check as one picked here (a spawned one without a profile
            // by where it stands)
            if (_taskLocationType != "Map" && {missionNamespace getVariable ["ALiVE_c2istar_tasksKnownOnly", false]}) then {
                _targetVehicles = _targetVehicles select {
                    if (_x isEqualType "") then { (["vehicles", _taskSide, [_x]] call ALIVE_fnc_taskKnownEnemy) isNotEqualTo [] } else {
                        _x isEqualType objNull && {!isNull _x} && {["place", _taskSide, getPosATL _x] call ALIVE_fnc_taskKnownEnemy}
                    }
                };
                if (_debug && {_targetVehicles isEqualTo []}) then { ["C2ISTAR - Task SEAD - the site handed over is not known to %1, no task", _taskSide] call ALiVE_fnc_Dump };
            };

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
                // Was ALiVE_fnc_isAA, which only asks whether a turret elevates past
                // 65 degrees - satisfied by any hull with a high-elevation remote
                // mount, armed or not, which is why unarmed cars and troop carriers
                // were being handed out as suppression targets (#828). This asks
                // whether the vehicle can actually engage aircraft. isAA is left
                // alone because the virtual damage model relies on it meaning
                // something else.
                _isAA = [([_profile,"vehicleClass"] call ALiVE_fnc_HashGet)] call ALiVE_fnc_isAntiAirCapable;

                count ([_profile,"entitiesInCommandOf",[]] call ALiVE_fnc_HashGet) > 0 && {_side == _Input1 && _isAA};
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

        // held for the players: the air commander's own SEAD jets leave these alone while this task stands
        // (fnc_ATOWatch); let go when the task succeeds; each check while it stands renews it, so it lapses 5 minutes after the task ends
        private _seadHeld = missionNamespace getVariable ["ALiVE_C2_seadHeld", createHashMap];
        missionNamespace setVariable ["ALiVE_C2_seadHeld", _seadHeld];
        { if (_x isEqualType "") then { _seadHeld set [_x, serverTime + 1800] } } forEach _targetVehicles;

        if(count _targetVehicles > 0) then {

            private["_targetVehicle","_vehicleProfile","_vehiclePosition","_vehicleType","_vehicleName"];

            private _targetVehicle = _targetVehicles select 0;
            private _vehicleProfile = [];
            private _vehiclePosition = _taskLocation;
            private _vehicleType = "";

            if (typeName _targetVehicle != "OBJECT") then {
                _vehicleProfile = [ALIVE_profileHandler, "getProfile", _targetVehicle] call ALIVE_fnc_profileHandler;
                // the air commander can hand over a virtual site by its profile id; one destroyed or removed
                // since then has no profile, and the task keeps the location it was given
                if (!isNil "_vehicleProfile" && {_vehicleProfile isEqualType []}) then {
                    if (_debug) then {
                        _vehicleProfile call ALIVE_fnc_inspectHash;
                    };
                    _vehiclePosition = [_vehicleProfile, "position", _taskLocation] call ALIVE_fnc_hashGet;
                    _vehicleType = [_vehicleProfile, "vehicleClass", ""] call ALIVE_fnc_hashGet;
                };
            } else {
                _vehiclePosition = position _targetVehicle;
                _vehicleType = typeof _targetVehicle;
            };

            _vehicleName = getText(configFile >> "CfgVehicles" >> _vehicleType >> "displayName");
            if (_vehicleName == "") then { _vehicleName = "air defence" };

            private["_stagingPosition","_dialogOptions","_dialogOption"];

            // select the random text

            _dialogOptions = [ALIVE_generatedTasks,"SEAD"] call ALIVE_fnc_hashGet;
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
            _taskSource = format["%1-SEAD-Parent",_taskID];
            _newTask = [_taskID,_requestPlayerID,_taskSide,_vehiclePosition,_taskFaction,_taskTitle,_taskDescription,_taskPlayers,_state,_taskApplyType,"N","None",_taskSource,false];

            _tasks pushback _newTask;
            _taskIDs pushback _taskID;

            // create the destroy task

            _dialog = [_dialogOption,"Destroy"] call ALIVE_fnc_hashGet;
            _taskTitle = [_dialog,"title"] call ALIVE_fnc_hashGet;
            _taskDescription = [_dialog,"description"] call ALIVE_fnc_hashGet;
            _newTaskID = format["%1_c2",_taskID];
            _taskSource = format["%1-SEAD-Destroy",_taskID];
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

            // return the created tasks and params

            _result = [_tasks,_taskParams];

        } else {
            ["C2ISTAR - Task SEAD - No vehicles for side %1 found! Aborting...",_taskEnemySide] call ALiVE_fnc_Dump;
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
        _vehicleProfiles = [_params,"vehicleProfileIDs",[]] call ALIVE_fnc_hashGet;

        if (count _vehicleProfiles == 0) exitWith {
            [_params,"nextTask",""] call ALIVE_fnc_hashSet;

            _task set [8,"Succeeded"];
            _task set [10, "N"];
            _result = _task;

            [_taskPlayers,_taskID] call ALIVE_fnc_taskDeleteMarkersForPlayers;

            ["chat_success",_currentTaskDialog,_taskSide,_taskPlayers] call ALIVE_fnc_taskCreateRadioBroadcastForPlayers;

        };

        if(_lastState != "Destroy") then {

            ["chat_start",_currentTaskDialog,_taskSide,_taskPlayers] call ALIVE_fnc_taskCreateRadioBroadcastForPlayers;

            [_params,"lastState","Destroy"] call ALIVE_fnc_hashSet;
        };

        if (typename (_vehicleProfiles select 0) == "STRING") then {
            _vehiclesState = [_vehicleProfiles] call ALIVE_fnc_taskGetStateOfVehicleProfiles;
            _allDestroyed = [_vehiclesState,"allDestroyed"] call ALIVE_fnc_hashGet;
        } else {
            _vehiclesState = [] call ALIVE_fnc_hashCreate;
            _allDestroyed = true;
            {
                if (alive _x) then {
                    _allDestroyed = false;
                };
            } foreach _vehicleProfiles;

        };

        if(_allDestroyed) then {

            // Who destroyed them (fnc_profileKilledEventHandler and the virtual combat keep the record). When
            // nobody playing did, the task doesn't just tick itself off with a "well done" (A. Ares, 23 Oct):
            // HQ says who did it if it was a friendly, or only that they are gone, and there is no reward.
            // A player's kill among them, or no known killer at all, is the usual success.
            // a target held as an object is looked up by the profile ID it carries (a wreck keeps its variables)
            private _ids = (_vehicleProfiles apply { if (_x isEqualType "") then {_x} else { _x getVariable ["profileID", ""] } }) select { _x != "" };
            private _seadHeldNow = missionNamespace getVariable ["ALiVE_C2_seadHeld", createHashMap];
            { _seadHeldNow deleteAt _x } forEach _ids;
            private _killedBy = missionNamespace getVariable ["ALiVE_profileKilledBy", createHashMap];
            private _recs = (_ids apply { _killedBy getOrDefault [_x, []] }) select { _x isNotEqualTo [] };
            // all unknown (no killer, a hull burning out): the players get the benefit of the doubt
            private _byOthers = (_recs findIf { _x select 0 }) < 0 && {(_recs findIf { (_x select 1) != "" }) >= 0};

            [_params,"nextTask",""] call ALIVE_fnc_hashSet;

            _task set [8,"Succeeded"];
            _task set [10, "N"];
            _result = _task;

            [_taskPlayers,_taskID] call ALIVE_fnc_taskDeleteMarkersForPlayers;

            if (_byOthers) then {
                private _ourSide = [_taskSide] call ALIVE_fnc_sideTextToObject;
                private _friendly = _recs select {
                    (_x select 1) != "" && {(_ourSide getFriend ([_x select 1] call ALIVE_fnc_sideTextToObject)) >= 0.6}
                };
                private _line = if (_friendly isEqualTo []) then {
                    "The enemy air defences you were tasked with are confirmed destroyed. Task complete."
                } else {
                    private _what = (_friendly select { (_x select 2) != "" }) apply { _x select 2 };
                    format ["The enemy air defences you were tasked with have been destroyed by %1. Task complete.",
                        if (_what isEqualTo []) then { "friendly forces" } else { format ["friendly %1", _what select 0] }]
                };
                private _d = [] call ALIVE_fnc_hashCreate;
                [_d, "chat_others", [["HQ", _line]]] call ALIVE_fnc_hashSet;
                ["chat_others", _d, _taskSide, _taskPlayers] call ALIVE_fnc_taskCreateRadioBroadcastForPlayers;
            } else {
                ["chat_success",_currentTaskDialog,_taskSide,_taskPlayers] call ALIVE_fnc_taskCreateRadioBroadcastForPlayers;

                [_currentTaskDialog,_taskSide,_taskFaction] call ALIVE_fnc_taskCreateReward;
            };

        }else{

            private["_taskEnemyFaction","_taskEnemySide","_profiles","_position","_objectType"];

            // still standing and still the players' job: the air commander's SEAD jets keep off it
            // (fnc_ATOWatch) until 5 minutes after this task stops being checked
            private _seadHeldNow = missionNamespace getVariable ["ALiVE_C2_seadHeld", createHashMap];
            missionNamespace setVariable ["ALiVE_C2_seadHeld", _seadHeldNow];
            {
                private _hid = if (_x isEqualType "") then {_x} else { _x getVariable ["profileID", ""] };
                if (_hid != "") then { _seadHeldNow set [_hid, serverTime + 300] };
            } forEach _vehicleProfiles;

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

_result
