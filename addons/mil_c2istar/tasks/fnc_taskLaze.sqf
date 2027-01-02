#include "\x\alive\addons\mil_c2istar\script_component.hpp"
SCRIPT(taskLaze);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_taskLaze

Description:
ATO laze-assist player task. Raised by mil_ato when a Strike sortie is genuinely
inbound against a building target (the aircraftStart branch that already spawns
the LaserTargetW/E decoys). The player is asked to designate the marked building
with a laser designator while the air strike runs. The sortie does the killing:
the task SUCCEEDS when the tracked building is destroyed and FAILS when the strike
window expires or the strike's last aircraft has turned for home. With a player near,
the jet waits up to 3 minutes over the target for a mark (fnc_ATOEffect,
"revealTargets"), then bombs on its own, so marking never gates completion. A mark
says which building to bomb; the bomb goes for the middle of it. Coloured smoke
thrown close to the building is a mark too, and the task asks for that when no player
of the side has a laser designator (#1335).

Task data array (_task):
    0  taskID
    1  requestPlayerID ("ATO")
    2  taskSide (side text)
    3  taskFaction
    4  taskType ("Laze")
    5  taskLocationType ("NULL")
    6  destination (target position)
    7  sidePlayers
    8  enemyFaction
    9  current ("Y")
    10 applyType ("Side")
    11 [targetBuilding]
    12 [buildings, windowSeconds, sortieID, civilian distance]   <- ATO sortie pairing payload

Parameters:
    0: STRING - task state ("init" / "Parent" / "Designate")
    1: STRING - task id
    2: ARRAY  - task data
    3: HASH   - persistent task params
    4: BOOL   - debug

Returns:
    ARRAY

Author:
Jman
---------------------------------------------------------------------------- */

private ["_taskState","_taskID","_task","_params","_debug","_result"];

_taskState = _this select 0;
_taskID = _this select 1;
_task = _this select 2;
_params = _this select 3;
_debug = _this select 4;
_result = [];

switch (_taskState) do {
    case "init":{

        private _taskID = _task param [0, "", [""]];
        private _requestPlayerID = _task param [1, "", [""]];
        private _taskSide = _task param [2, "", [""]];
        private _taskFaction = _task param [3, "", [""]];
        private _taskType = _task param [4, "", [""]];
        private _taskLocationType = _task param [5, "", [""]];
        private _taskLocation = _task param [6, [], [[]]];
        private _taskPlayers = _task param [7, [], [[]]];
        private _taskEnemyFaction = _task param [8, "", [""]];
        private _taskCurrent = _task param [9, "", [""]];
        private _taskApplyType = _task param [10, "", [""]];
        private _targetBuildings = _task param [11, [], [[]]];

        if (_debug) then {
            ["ALIVE_fnc_taskLaze Task inputs: %1 | %2 | %3 | %4 | %5 | %6 | %7 | %8 | %9 | %10 | %11 | %12",
                _taskID,_requestPlayerID,_taskSide,_taskFaction,_taskLocationType,_taskLocation,
                _taskPlayers,_taskEnemyFaction,_taskCurrent,_taskApplyType,_taskType,_targetBuildings
            ] call ALiVE_fnc_Dump;
        };

        if (_taskID == "") exitwith {["C2ISTAR - Task Laze - Wrong input for _taskID!"] call ALiVE_fnc_Dump};
        if (_requestPlayerID == "") exitwith {["C2ISTAR - Task Laze - Wrong input for _requestPlayerID!"] call ALiVE_fnc_Dump};
        if (_taskFaction == "") exitwith {["C2ISTAR - Task Laze - Wrong input for _taskFaction!"] call ALiVE_fnc_Dump};
        if (count _taskPlayers == 0) exitwith {["C2ISTAR - Task Laze - Wrong input for _taskPlayers!"] call ALiVE_fnc_Dump};
        if (_taskEnemyFaction == "") exitwith {["C2ISTAR - Task Laze - Wrong input for _taskEnemyFaction!"] call ALiVE_fnc_Dump};
        if (_taskApplyType == "") exitwith {["C2ISTAR - Task Laze - Wrong input for _taskApplyType!"] call ALiVE_fnc_Dump};

        // This task only ever exists paired to a live sortie - there is no target
        // auto-resolution fallback (unlike SEAD/DestroyVehicles).
        if (count _task <= 12) exitwith {["C2ISTAR - Task Laze - No sortie payload, aborting! %1",_task] call ALiVE_fnc_Dump};
        if (count _targetBuildings == 0) exitwith {["C2ISTAR - Task Laze - No target object, aborting!"] call ALiVE_fnc_Dump};

        private _targetBuilding = _targetBuildings select 0;
        if (isNull _targetBuilding || {!alive _targetBuilding}) exitwith {["C2ISTAR - Task Laze - Target already gone, aborting!"] call ALiVE_fnc_Dump};

        private _sortiePayload = _task select 12;
        private _buildings = _sortiePayload param [0,[]];
        private _windowSeconds = (_sortiePayload param [1,900]) max 900;

        private _targetPosition = getposATL _targetBuilding;
        private _targetDisplayType = getText(configfile >> "CfgVehicles" >> (typeOf _targetBuilding) >> "displayName");
        if (_targetDisplayType == "") then {_targetDisplayType = "enemy position";};
        private _nearestTown = [_targetPosition] call ALIVE_fnc_taskGetNearestLocationName;

        // select the random dialog set (guard against a stale addons/main PBO that
        // predates the "Laze" dialog block, so we abort cleanly instead of erroring)
        private _dialogData = [ALIVE_generatedTasks,"Laze",[]] call ALIVE_fnc_hashGet;
        if (count _dialogData < 2) exitwith {["C2ISTAR - Task Laze - No 'Laze' dialog data found (rebuild addons/main), aborting!"] call ALiVE_fnc_Dump};
        private _dialogOptions = _dialogData select 1;
        private _dialogOption = +(selectRandom _dialogOptions);

        // Nobody has anything to laser with, as in a Second World War mission: the texts ask for coloured smoke instead
        private _sideObj = [_taskSide] call ALIVE_fnc_sideTextToObject;
        private _fnc_lasers = {
            (_this findIf { getNumber (configFile >> "CfgWeapons" >> _x >> "laser") > 0 || {_x isKindOf ["Laserdesignator", configFile >> "CfgWeapons"]} || {_x isKindOf ["Laserdesignator_mounted", configFile >> "CfgWeapons"]} }) >= 0
        };
        private _canLase = ((allPlayers - entities "HeadlessClient_F") findIf {
            private _p = _x;
            alive _p && {(_sideObj getFriend side group _p) >= 0.6} && {
                ((weapons _p) + (items _p)) call _fnc_lasers || {
                    ([objectParent _p, getConnectedUAV _p] findIf {
                        private _v = _x;
                        !isNull _v && {(flatten (([[-1]] + allTurrets _v) apply { _v weaponsTurret _x })) call _fnc_lasers}
                    }) >= 0
                }
            }
        }) >= 0;
        // what the aircraft wants kept clear: of troops and players, and of civilians (0 when they don't hold it back)
        private _safe = missionNamespace getVariable ["ALiVE_ATO_laserSafeDistance", 150];
        private _civClear = _sortiePayload param [3, _safe, [0]];
        if (!_canLase) then {
            private _texts = [_dialogOption,"Designate"] call ALIVE_fnc_hashGet;
            private _desc = [_texts,["smoke_description_no_civilians","smoke_description"] select (_civClear > 0),""] call ALIVE_fnc_hashGet;
            if (_desc != "") then { [_texts,"description",format [_desc, "%1", "%2", _safe, _civClear]] call ALIVE_fnc_hashSet };
            private _chat = [_texts,"smoke_start",[]] call ALIVE_fnc_hashGet;
            if (_chat isNotEqualTo []) then { [_texts,"chat_start",_chat] call ALIVE_fnc_hashSet };
        };
        // the same distance in the line that answers the smoke; those about holding fire get theirs when they are said
        {
            _x set [1, format [_x select 1, _safe]];
        } forEach ([[_dialogOption,"Designate"] call ALIVE_fnc_hashGet,"chat_smoke",[]] call ALIVE_fnc_hashGet);

        // Pre-format the Designate chat_start now (the work state broadcasts it by
        // key, so the %2 town placeholder has to be resolved at creation time -
        // same pattern as fnc_taskDestroyBuilding.sqf).
        private _dialogDesignate = [_dialogOption,"Designate"] call ALIVE_fnc_hashGet;
        private _formatChat = [_dialogDesignate,"chat_start"] call ALIVE_fnc_hashGet;
        if !(_formatChat isEqualTo []) then {
            private _formatMessage = _formatChat select 0;
            _formatMessage set [1, format[_formatMessage select 1, _targetDisplayType, _nearestTown]];
            _formatChat set [0,_formatMessage];
            [_dialogDesignate,"chat_start",_formatChat] call ALIVE_fnc_hashSet;
        };

        private _state = if (_taskCurrent == 'Y') then {"Assigned"} else {"Created"};

        private _tasks = [];
        private _taskIDs = [];

        // parent task
        private _dialogParent = [_dialogOption,"Parent"] call ALIVE_fnc_hashGet;
        private _parentTitle = format[[_dialogParent,"title"] call ALIVE_fnc_hashGet, _targetDisplayType, _nearestTown];
        private _parentDesc = format[[_dialogParent,"description"] call ALIVE_fnc_hashGet, _targetDisplayType, _nearestTown];
        private _parentSource = format["%1-Laze-Parent",_taskID];
        _tasks pushback [_taskID,_requestPlayerID,_taskSide,_targetPosition,_taskFaction,_parentTitle,_parentDesc,_taskPlayers,_state,_taskApplyType,"N","None",_parentSource,false];
        _taskIDs pushback _taskID;

        // child "Designate" task
        private _childTitle = format[[_dialogDesignate,"title"] call ALIVE_fnc_hashGet, _targetDisplayType, _nearestTown];
        private _childDesc = format[[_dialogDesignate,"description"] call ALIVE_fnc_hashGet, _targetDisplayType, _nearestTown];
        private _childID = format["%1_c2",_taskID];
        private _childSource = format["%1-Laze-Designate",_taskID];
        _tasks pushback [_childID,_requestPlayerID,_taskSide,_targetPosition,_taskFaction,_childTitle,_childDesc,_taskPlayers,_state,_taskApplyType,_taskCurrent,_taskID,_childSource,true];
        _taskIDs pushback _childID;

        // store task data in the params for this task set
        private _taskParams = [] call ALIVE_fnc_hashCreate;
        [_taskParams,"nextTask",_childID] call ALIVE_fnc_hashSet;
        [_taskParams,"taskIDs",_taskIDs] call ALIVE_fnc_hashSet;
        [_taskParams,"dialog",_dialogOption] call ALIVE_fnc_hashSet;
        [_taskParams,"enemyFaction",_taskEnemyFaction] call ALIVE_fnc_hashSet;
        [_taskParams,"targets",[_targetBuilding]] call ALIVE_fnc_hashSet;
        [_taskParams,"strikeBuildings",_buildings] call ALIVE_fnc_hashSet;
        [_taskParams,"expiryTime",(call ALiVE_fnc_taskTime) + _windowSeconds] call ALIVE_fnc_hashSet;
        [_taskParams,"sortieID",_sortiePayload param [2,""]] call ALIVE_fnc_hashSet;
        [_taskParams,"lazeConfirmed",false] call ALIVE_fnc_hashSet;
        [_taskParams,"lastState",""] call ALIVE_fnc_hashSet;

        if (_debug) then {["C2ISTAR - Task Laze - Building: %1 | Type: %2 | Pos: %3 | Window: %4s",_targetBuilding,_targetDisplayType,_targetPosition,_windowSeconds] call ALiVE_fnc_Dump;};

        _result = [_tasks,_taskParams];
    };
    case "Parent":{

    };
    case "Designate":{

        private _taskID = _task select 0;
        private _taskSide = _task select 2;
        private _taskPosition = _task select 3;
        private _taskFaction = _task select 4;
        private _taskTitle = _task select 5;
        private _taskPlayers = _task select 7 select 0;

        private _lastState = [_params,"lastState"] call ALIVE_fnc_hashGet;
        private _taskDialog = [_params,"dialog"] call ALIVE_fnc_hashGet;
        private _currentTaskDialog = [_taskDialog,_taskState] call ALIVE_fnc_hashGet;
        private _targets = [_params,"targets"] call ALIVE_fnc_hashGet;
        private _expiryTime = [_params,"expiryTime",0] call ALIVE_fnc_hashGet;
        private _lazeConfirmed = [_params,"lazeConfirmed",false] call ALIVE_fnc_hashGet;

        // clears nextTask so taskHandler tears the finished task down instead of
        // re-running it every tick (matches the sibling task terminate pattern)
        private _fnc_terminate = {
            params ["_stateOut","_broadcast"];
            [_params,"nextTask",""] call ALIVE_fnc_hashSet;
            _task set [8,_stateOut];
            _task set [10,"N"];
            _result = _task;
            [_taskPlayers,_taskID] call ALIVE_fnc_taskDeleteMarkersForPlayers;
            if (_broadcast != "") then {
                [_broadcast,_currentTaskDialog,_taskSide,_taskPlayers] call ALIVE_fnc_taskCreateRadioBroadcastForPlayers;
            };
        };

        // vacuous guard (defensive - Laze always tracks exactly one target)
        if (count _targets == 0) exitWith { ["Succeeded","chat_success"] call _fnc_terminate; };

        // one-shot task-start radio
        if (_lastState != "Designate") then {
            ["chat_start",_currentTaskDialog,_taskSide,_taskPlayers] call ALIVE_fnc_taskCreateRadioBroadcastForPlayers;
            [_params,"lastState","Designate"] call ALIVE_fnc_hashSet;
        };

        // COMPLETION: the sortie destroyed the tracked building. Checked BEFORE
        // expiry so a strike landing on the deadline tick still succeeds. The util
        // treats null-or-dead as destroyed, which matters because mil_ato's KILLED
        // handler deleteVehicle's the building.
        private _targetsState = [_targets] call ALIVE_fnc_taskGetStateOfObjects;
        private _allDestroyed = [_targetsState,"allDestroyed"] call ALIVE_fnc_hashGet;

        if (_allDestroyed) then {

            ["Succeeded","chat_success"] call _fnc_terminate;
            [_currentTaskDialog,_taskSide,_taskFaction] call ALIVE_fnc_taskCreateReward;

        } else {

            // the strike's last aircraft has turned for home or is lost: 45 s for a bomb still falling, then it is over
            private _sortieID = [_params,"sortieID",""] call ALIVE_fnc_hashGet;
            if (_sortieID != "" && {!(_sortieID in (missionNamespace getVariable ["ALiVE_ATO_strikesOut", createHashMap]))}) then {
                private _overAt = [_params,"overAt",-1] call ALIVE_fnc_hashGet;
                if (_overAt < 0) then {
                    _overAt = (call ALiVE_fnc_taskTime) + 45;
                    [_params,"overAt",_overAt] call ALIVE_fnc_hashSet;
                };
                _expiryTime = _expiryTime min _overAt;
            };

            if ((call ALiVE_fnc_taskTime) > _expiryTime) then {

                // strike window closed - the sortie was shot down, aborted, missed,
                // or never flew. Fail cleanly rather than hang forever.
                ["Failed","chat_failed"] call _fnc_terminate;

            } else {

                // A player's laser on the building gets one call on the radio, and so does one on a building that
                // isn't a target of this strike. Neither gates completion: see the description above.
                private _sideObj = [_taskSide] call ALIVE_fnc_sideTextToObject;
                private _buildings = ((([_params,"strikeBuildings",[]] call ALIVE_fnc_hashGet) + _targets) select { _x isEqualType objNull }) select { !isNull _x };
                if (!isNil "ALIVE_fnc_ATOEffect") then {
                    // what every strike out now is going for, kept fresh by its own task: marking another strike's building is right too
                    if (isNil "ALiVE_lazeBuildings") then { ALiVE_lazeBuildings = createHashMap };
                    ALiVE_lazeBuildings set [_taskID, [time + 60, _buildings]];
                    private _on = _buildings findIf { !isNull ([nil, "playerMark", [_x, _sideObj]] call ALIVE_fnc_ATOEffect) };
                    if (_on >= 0) then {
                        if !(_lazeConfirmed) then {
                            [_params,"lazeConfirmed",true] call ALIVE_fnc_hashSet;
                            ["chat_laze",_currentTaskDialog,_taskSide,_taskPlayers] call ALIVE_fnc_taskCreateRadioBroadcastForPlayers;
                        };
                    } else {
                        // coloured smoke by it: one call on the radio as well, telling them to get clear
                        if (!([_params,"smokeConfirmed",false] call ALIVE_fnc_hashGet) && {!isNull ([nil, "smokedBuilding", [_buildings, _sideObj]] call ALIVE_fnc_ATOEffect)}) then {
                            [_params,"smokeConfirmed",true] call ALIVE_fnc_hashSet;
                            // time to get clear before the line below
                            [_params,"holdSaidAt",time - 20] call ALIVE_fnc_hashSet;
                            ["chat_smoke",_currentTaskDialog,_taskSide,_taskPlayers] call ALIVE_fnc_taskCreateRadioBroadcastForPlayers;
                        };
                        // the aircraft is there and holds its fire, because of friends or civilians near the target: said once
                        // a minute, as its time over the target runs out. It then goes home, which ends the task. Said without
                        // any smoke too, or with white smoke nobody heard why it didn't bomb
                        private _heldOn = _buildings findIf { time - (_x getVariable ["ALiVE_mil_ato_heldAt", -1e6]) < 5 };
                        if (_heldOn >= 0 && {time > ([_params,"holdSaidAt",-60] call ALIVE_fnc_hashGet) + 60}) then {
                            // which of the two it is, or a player who has walked away can't tell what to do
                            private _safe = missionNamespace getVariable ["ALiVE_ATO_laserSafeDistance", 150];
                            private _civClear = (_buildings select _heldOn) getVariable ["ALiVE_mil_ato_heldCivClear", _safe];
                            ([nil, "houseBlockers", [_buildings, _sideObj, _civClear]] call ALIVE_fnc_ATOEffect) params ["_friends", "_civilians"];
                            if (_friends || {_civilians}) then {
                                [_params,"holdSaidAt",time] call ALIVE_fnc_hashSet;
                                private _line = if (_friends && {_civilians}) then { "chat_hold_both" } else { ["chat_hold_civilians","chat_hold"] select _friends };
                                // the two distances of the aircraft that is holding its fire
                                private _spoken = [] call ALIVE_fnc_hashCreate;
                                // which building it is (the target is in the list twice, so a strike on a single one gives its grid too)
                                private _where = if (({ alive _x } count _buildings) > 1) then { format ["Target at grid %1. ", mapGridPosition (_buildings select _heldOn)] } else { "" };
                                [_spoken,_line,([_currentTaskDialog,_line,[]] call ALIVE_fnc_hashGet) apply { [_x select 0, _where + format [_x select 1, _safe, _civClear]] }] call ALIVE_fnc_hashSet;
                                [_line,_spoken,_taskSide,_taskPlayers] call ALIVE_fnc_taskCreateRadioBroadcastForPlayers;
                            };
                        };
                        private _told = [_params,"wrongBuildings",[]] call ALIVE_fnc_hashGet;
                        private _others = [];
                        { _y params ["_until", "_theirs"]; if (time < _until) then { _others append _theirs } else { ALiVE_lazeBuildings deleteAt _x } } forEach +ALiVE_lazeBuildings;
                        private _said = false;
                        {
                            private _laser = _x;
                            if (!_said && {(_laser distance2D (_targets select 0)) < 2000}) then {
                                private _wrong = (nearestObjects [_laser, ["House"], 30]) select {
                                    (boundingBoxReal _x) params ["_low", "_top"];
                                    private _at = _x worldToModel (ASLToAGL getPosASL _laser);
                                    (_at select 0) > (_low select 0) - 2 && {(_at select 0) < (_top select 0) + 2} && {(_at select 1) > (_low select 1) - 2} && {(_at select 1) < (_top select 1) + 2}
                                };
                                if (_wrong isNotEqualTo [] && {!((_wrong select 0) in _told)} && {(_wrong arrayIntersect _others) isEqualTo []}) then {
                                    _said = true;
                                    _told pushBack (_wrong select 0);
                                    [_params,"wrongBuildings",_told] call ALIVE_fnc_hashSet;
                                    ["chat_wrong",_currentTaskDialog,_taskSide,_taskPlayers] call ALIVE_fnc_taskCreateRadioBroadcastForPlayers;
                                };
                            };
                        } forEach ([nil, "playerLasers", [_sideObj]] call ALIVE_fnc_ATOEffect);
                    };
                };

                // refresh markers (single tracked target, alive here since not allDestroyed)
                private _taskEnemyFaction = [_params,"enemyFaction"] call ALIVE_fnc_hashGet;
                private _taskEnemySide = _taskEnemyFaction call ALiVE_fnc_factionSide;
                {
                    private _position = getposATL _x;
                    private _objectType = getText(configfile >> "CfgVehicles" >> (typeOf _x) >> "displayName");
                    [_position,_taskEnemySide,_taskPlayers,_taskID,"building",_objectType,_taskTitle] call ALIVE_fnc_taskCreateMarkersForPlayers;
                } forEach ([_targetsState,"targets"] call ALIVE_fnc_hashGet);
            };
        };
    };
};

_result
