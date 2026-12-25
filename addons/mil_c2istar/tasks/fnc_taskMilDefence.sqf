#include "\x\alive\addons\mil_c2istar\script_component.hpp"
SCRIPT(taskMilDefence);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_taskMilDefence

Description:
Defence Task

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
        "_taskApplyType","_taskEnemySide","_enemyClusters","_targetPosition","_taskPlayers"];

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

        if (_taskID == "") exitwith {["C2ISTAR - Task Mil Defence - Wrong input for _taskID!"] call ALiVE_fnc_Dump};
        if (_requestPlayerID == "") exitwith {["C2ISTAR - Task Mil Defence - Wrong input for _requestPlayerID!"] call ALiVE_fnc_Dump};
        if (_taskFaction == "") exitwith {["C2ISTAR - Task Mil Defence - Wrong input for _taskFaction!"] call ALiVE_fnc_Dump};
        if (_taskLocationType == "") exitwith {["C2ISTAR - Task Mil Defence - Wrong input for _taskLocationType!"] call ALiVE_fnc_Dump};
        if (count _taskLocation == 0) exitwith {["C2ISTAR - Task Mil Defence - Wrong input for _taskLocation!"] call ALiVE_fnc_Dump};
        if (count _taskPlayers == 0) exitwith {["C2ISTAR - Task Mil Defence - Wrong input for _taskPlayers!"] call ALiVE_fnc_Dump};
        if (_taskEnemyFaction == "") exitwith {["C2ISTAR - Task Mil Defence - Wrong input for _taskEnemyFaction!"] call ALiVE_fnc_Dump};
        if (_taskApplyType == "") exitwith {["C2ISTAR - Task Mil Defence - Wrong input for _taskApplyType!"] call ALiVE_fnc_Dump};

        _taskEnemySide = _taskEnemyFaction call ALiVE_fnc_factionSide;
        _taskEnemySide = [_taskEnemySide] call ALIVE_fnc_sideObjectToNumber;
        _taskEnemySide = [_taskEnemySide] call ALIVE_fnc_sideNumberToText;

        // establish the location for the task
        // get friendly occupied cluster position

        // Places another defence task of this side already holds are passed over: anywhere
        // within 500 m of a live defence task, and of objectives other requests have reserved
        // but not built yet. The key this request reserved itself (carried at index 12) is not
        // counted against it, and the air commander's defend-its-HQ order is left alone since
        // it names the HQ to defend.
        private _ownKey = _task param [12, []];
        private _excludedPositions = [];
        if (_requestPlayerID != "ATO") then {
            if (!isNil "ALIVE_taskHandler") then {
                {
                    private _livePos = _x param [3, [], [[]]];
                    if ((_x param [11, ""]) isEqualTo "None"
                        && {((_x param [12, "", [""]]) find "-MilDefence-Parent") > -1}
                        && {(_x param [2, ""]) == _taskSide}
                        && {!((_x param [8, ""]) in ["Succeeded", "Failed", "Canceled"])}
                        && {count _livePos >= 2}) then {
                        _excludedPositions pushBack _livePos;
                    };
                } forEach (([ALIVE_taskHandler, "getTasks"] call ALIVE_fnc_taskHandler) select 2);
            };
            if (!isNil QGVAR(playerRequests)) then {
                private _heldKeys = [GVAR(playerRequests), "MilDefence", []] call ALiVE_fnc_hashGet;
                // Where each objective of this side's commanders is, built once, for held keys
                // that name an objective or cluster rather than a position.
                private _centres = createHashMap;
                if ((_heldKeys findIf {_x isEqualType ""}) > -1) then {
                    {
                        if (_x isEqualType [] && {([_x, "side", ""] call ALiVE_fnc_hashGet) == _taskSide}) then {
                            {
                                private _centre = [_x, "center", []] call ALiVE_fnc_hashGet;
                                _centres set [[_x, "objectiveID", ""] call ALiVE_fnc_hashGet, _centre];
                                _centres set [[_x, "clusterID", ""] call ALiVE_fnc_hashGet, _centre];
                            } forEach ([_x, "objectives", []] call ALiVE_fnc_hashGet);
                        };
                    } forEach (missionNamespace getVariable ["OPCOM_instances", []]);
                };
                {
                    if !(_x isEqualTo _ownKey) then {
                        private _heldPos = if (_x isEqualType []) then {_x} else {_centres getOrDefault [_x, []]};
                        if (count _heldPos >= 2) then { _excludedPositions pushBack _heldPos };
                    };
                } forEach _heldKeys;
            };
        };

        // true = ignore custom military objectives that do not allow player tasking
        _targetPosition = [_taskLocation,_taskLocationType,_taskSide,"MIL",true,_excludedPositions] call ALIVE_fnc_taskGetSideCluster;

        private _usedComposition = false;
        if(count _targetPosition == 0 || {_taskLocationType == "Map" && {_targetPosition distance _taskLocation > 1000}}) then {
            private ["_category","_compType"];
            _usedComposition = true;
            // Coming here because the sites nearby are held, a spot within 500 m of one is no
            // better than the site itself. With nothing held, every spot passes, as before.
            private _fnc_clearOfHeld = {
                params ["_pos"];
                count _pos >= 2 && {(_excludedPositions findIf {_pos distance2D _x < 500}) < 0}
            };

            // no friendly occupied cluster found
            // try to get a position containing friendlies
            _targetPosition = [_taskLocation,_taskLocationType,_taskSide] call ALIVE_fnc_taskGetSideSectorCompositionPosition;
            if (count _targetPosition > 0) then {
                _targetPosition = [_targetPosition, 250] call ALIVE_fnc_findFlatArea;
                if !([_targetPosition] call _fnc_clearOfHeld) then { _targetPosition = [] };
            };

            // use selected map location or default player position. findSafePos picks at random
            // inside its ring, so a few tries find a spot clear of held places when there is
            // one; past that the last pick stands, as it always did.
            if (count _targetPosition == 0) then {
                for "_try" from 1 to 8 do {
                    _targetPosition = [[
                        _taskLocation,
                        50,
                        1500,
                        1,
                        0,
                        0.25,
                        0,
                        [],
                        [_taskLocation]
                    ] call BIS_fnc_findSafePos, 250] call ALIVE_fnc_findFlatArea;
                    if ([_targetPosition] call _fnc_clearOfHeld) exitWith {};
                };
            };

            // spawn a populated composition

            _compType = "Military";
            If (_taskFaction call ALiVE_fnc_factionSide == RESISTANCE) then {
                _compType = "Guerrilla";
            };
            [_targetPosition, _compType, ["Camps", "Communications", "Fort", "Outposts", "Supports"], _taskFaction, ["Medium"], 2] call ALIVE_fnc_spawnRandomPopulatedComposition;
        };

        if!(isNil "_targetPosition") then {

            private["_stagingPosition","_dialogOptions","_dialogOption"];

            // select the random text

            _dialogOptions = [ALIVE_generatedTasks,"MilDefence"] call ALIVE_fnc_hashGet;
            _dialogOptions = _dialogOptions select 1;
            _dialogOption = +(selectRandom _dialogOptions);

            // format the dialog options

            private["_nearestTown","_dialog","_formatDescription","_formatChat","_formatMessage","_formatMessageText"];

            _nearestTown = [_targetPosition] call ALIVE_fnc_taskGetNearestLocationName;

            _dialog = [_dialogOption,"Travel"] call ALIVE_fnc_hashGet;

            _formatDescription = [_dialog,"description"] call ALIVE_fnc_hashGet;
            _formatDescription = format[_formatDescription,_nearestTown];
            [_dialog,"description",_formatDescription] call ALIVE_fnc_hashSet;

            _formatChat = [_dialog,"chat_start"] call ALIVE_fnc_hashGet;
            _formatMessage = _formatChat select 0;
            _formatMessageText = _formatMessage select 1;
            _formatMessageText = format[_formatMessageText,_nearestTown];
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
            _taskSource = format["%1-MilDefence-Parent",_taskID];
            _newTask = [_taskID,_requestPlayerID,_taskSide,_targetPosition,_taskFaction,_taskTitle,_taskDescription,_taskPlayers,_state,_taskApplyType,"N","None",_taskSource,false];

            _tasks pushback _newTask;
            _taskIDs pushback _taskID;

            // create the travel task

            _dialog = [_dialogOption,"Travel"] call ALIVE_fnc_hashGet;
            _taskTitle = [_dialog,"title"] call ALIVE_fnc_hashGet;
            _taskDescription = [_dialog,"description"] call ALIVE_fnc_hashGet;
            _newTaskID = format["%1_c1",_taskID];
            _taskSource = format["%1-MilDefence-Travel",_taskID];
            _newTask = [_newTaskID,_requestPlayerID,_taskSide,_targetPosition,_taskFaction,_taskTitle,_taskDescription,_taskPlayers,_state,_taskApplyType,_taskCurrent,_taskID,_taskSource,false];

            _tasks pushback _newTask;
            _taskIDs pushback _newTaskID;

            // create the defend task
            // IF ATO or OPCOM is calling to defned HQ/Objective, don't create a wave of attackers.
            if (_requestPlayerID != "ATO" && _requestPlayerID != "OPCOM" ) then {
                _dialog = [_dialogOption,"DefenceWave"] call ALIVE_fnc_hashGet;
                _taskTitle = [_dialog,"title"] call ALIVE_fnc_hashGet;
                _taskDescription = [_dialog,"description"] call ALIVE_fnc_hashGet;
                _newTaskID = format["%1_c2",_taskID];
                _taskSource = format["%1-MilDefence-DefenceWave",_taskID];
                _newTask = [_newTaskID,_requestPlayerID,_taskSide,_targetPosition,_taskFaction,_taskTitle,_taskDescription,_taskPlayers,"Created",_taskApplyType,"N",_taskID,_taskSource,true];

                _tasks pushback _newTask;
                _taskIDs pushback _newTaskID;
            };

            // store task data in the params for this task set

            _taskParams = [] call ALIVE_fnc_hashCreate;
            [_taskParams,"nextTask",_taskIDs select 1] call ALIVE_fnc_hashSet;
            [_taskParams,"taskIDs",_taskIDs] call ALIVE_fnc_hashSet;
            [_taskParams,"dialog",_dialogOption] call ALIVE_fnc_hashSet;
            [_taskParams,"enemyFaction",_taskEnemyFaction] call ALIVE_fnc_hashSet;
            [_taskParams,"missileStrikeCreated",false] call ALIVE_fnc_hashSet;
            [_taskParams,"atmosphereCreated",false] call ALIVE_fnc_hashSet;

            // The key to claim for this place. A request that reserved an objective and was
            // built on a site keeps holding that objective, so the tablet and the commander keep
            // steering others away from it. Otherwise the commander's defending objective at the
            // site when there is one within 300 m, else the position itself (a composition put
            // down when no site was free claims only its own spot). generateTask claims it once
            // the task exists.
            private _chosenKey = _targetPosition;
            private _hasOwnKey = switch (typeName _ownKey) do {
                case "STRING": {_ownKey != ""};
                case "ARRAY": {!(_ownKey isEqualTo [])};
                default {false};
            };
            private _keyOpcom = [];
            if (_hasOwnKey && {!_usedComposition}) then {
                _chosenKey = _ownKey;
            } else {
                {
                    if (_x isEqualType [] && {_taskFaction in ([_x, "factions", []] call ALiVE_fnc_hashGet)}) exitWith { _keyOpcom = _x };
                } forEach (missionNamespace getVariable ["OPCOM_instances", []]);
            };
            if !(_keyOpcom isEqualTo []) then {
                private _nearObjectives = [_keyOpcom, "nearestObjectives", [_targetPosition, "defending"]] call ALiVE_fnc_OPCOM;
                if (isNil "_nearObjectives") then { _nearObjectives = [] };
                if !(_nearObjectives isEqualTo []) then {
                    private _nearest = _nearObjectives select 0;
                    private _nearestCenter = [_nearest, "center", []] call ALiVE_fnc_hashGet;
                    if (count _nearestCenter >= 2 && {_nearestCenter distance2D _targetPosition <= 300}) then {
                        _chosenKey = [_nearest, "objectiveID", ""] call ALiVE_fnc_hashGet;
                        if (_chosenKey isEqualTo "") then { _chosenKey = [_nearest, "clusterID", ""] call ALiVE_fnc_hashGet; };
                        if (_chosenKey isEqualTo "") then { _chosenKey = _nearestCenter; };
                    };
                };
            };
            [_taskParams,"strategicReservationKey",_chosenKey] call ALIVE_fnc_hashSet;
            [_taskParams,"strategicReservationType","MilDefence"] call ALIVE_fnc_hashSet;
            [_taskParams,"currentWave",1] call ALIVE_fnc_hashSet;
            [_taskParams,"lastWave",0] call ALIVE_fnc_hashSet;
            [_taskParams,"totalWaves",1 + floor(random 5)] call ALIVE_fnc_hashSet;
            [_taskParams,"entityProfileIDs",[]] call ALIVE_fnc_hashSet;
            [_taskParams,"cleanupObjects",[]] call ALIVE_fnc_hashSet;
            [_taskParams,"lastState",""] call ALIVE_fnc_hashSet;

            // return the created tasks and params

            _result = [_tasks,_taskParams];

        };

    };
    case "Parent":{

    };
    case "Travel":{

        private["_taskID","_requestPlayerID","_taskSide","_taskPosition","_taskFaction","_taskTitle","_taskDescription","_taskPlayers",
        "_destinationReached","_taskIDs","_lastState","_taskDialog","_currentTaskDialog"];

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

        if !([_params,"chatStartDone_Travel",false] call ALIVE_fnc_hashGet) then {

            ["chat_start",_currentTaskDialog,_taskSide,_taskPlayers] call ALIVE_fnc_taskCreateRadioBroadcastForPlayers;

            [_params,"chatStartDone_Travel",true] call ALIVE_fnc_hashSet;
        };

        _destinationReached = [_taskPosition,_taskPlayers,50] call ALIVE_fnc_taskHavePlayersReachedDestination;

        if(_destinationReached) then {

            _taskIDs = [_params,"taskIDs"] call ALIVE_fnc_hashGet;
            [_params,"nextTask",_taskIDs select 2] call ALIVE_fnc_hashSet;

            _task set [8,"Succeeded"];
            _task set [10, "N"];
            _result = _task;

        };

    };
    case "DefenceWave":{

        private["_taskID","_requestPlayerID","_taskSide","_taskPosition","_taskFaction","_taskTitle","_taskDescription","_taskPlayers",
        "_areaClear","_lastState","_taskDialog","_missileStrikeCreated","_atmosphereCreated","_currentTaskDialog","_taskEnemyFaction",
        "_taskEnemySide","_currentWave","_lastWave","_totalWaves","_enemyFaction","_entityProfileIDs","_cleanupObjects"];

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
        _missileStrikeCreated = [_params,"missileStrikeCreated"] call ALIVE_fnc_hashGet;
        _atmosphereCreated = [_params,"atmosphereCreated"] call ALIVE_fnc_hashGet;
        _currentWave = [_params,"currentWave"] call ALIVE_fnc_hashGet;
        _lastWave = [_params,"lastWave"] call ALIVE_fnc_hashGet;
        _totalWaves = [_params,"totalWaves"] call ALIVE_fnc_hashGet;
        _enemyFaction = [_params,"enemyFaction"] call ALIVE_fnc_hashGet;
        _entityProfileIDs = [_params,"entityProfileIDs"] call ALIVE_fnc_hashGet;
        _cleanupObjects = [_params,"cleanupObjects"] call ALIVE_fnc_hashGet;

        if !([_params,"chatStartDone_DefenceWave",false] call ALIVE_fnc_hashGet) then {

            ["chat_start",_currentTaskDialog,_taskSide,_taskPlayers] call ALIVE_fnc_taskCreateRadioBroadcastForPlayers;

            [_params,"chatStartDone_DefenceWave",true] call ALIVE_fnc_hashSet;
        };

        if(_currentWave > _lastWave) then {

            private["_groupCount","_remotePosition","_groups","_group","_remotePosition","_position","_profiles","_profileWaypoint","_diceRoll",
            "_profileIDs","_profileID"];

            //["CREATING WAVE: %1",_currentWave] call ALIVE_fnc_dump;

            _groupCount = _currentWave * floor(1 + random 2);
            _profileIDs = [];
            _groups = [];

            for "_i" from 0 to _groupCount -1 do {
                _group = ["Infantry",_enemyFaction] call ALIVE_fnc_configGetRandomGroup;
                if!(_group == "FALSE") then {
                    _groups pushback _group;
                }
            };

            _groups = _groups - ALiVE_PLACEMENT_GROUPBLACKLIST;

            //["INF GROUPS: %1",_groups] call ALIVE_fnc_dump;

            // Fallback when no qualifying remote sectors are found (small map,
            // dispersed players, or coastal-filter edge cases after #868):
            // selectRandom [] returns nil and the next line's `nil getPos`
            // would error. Mirror the fallback already used by
            // fnc_taskCheckpointPartnership: drop back to a 450 m offset
            // from the task position so the wave still spawns.
            private _remotePositions = [_taskPosition, 500, 5, true] call ALIVE_fnc_getPositionDistancePlayers;

            // Friendly-distance filter: drop candidate spawn sectors that
            // sit inside the profile-combat envelope of an existing
            // same-side (defender) profile. Without this filter, the wave
            // can spawn within ~250 m of a friendly OPCOM group and lose a
            // 1-vs-N profile-mode combat in 3 s before the engine ever
            // sees a unit -- vehicle-mounted squads especially get culled
            // this way (RPT 2026-05-19 09:08:07 entity_150 / vehicle_105
            // un-registered 3 s after register via profileSimulator
            // _toBekilled). 300 m clears the 255 m profile-attack maxRange
            // with a small margin.
            _remotePositions = _remotePositions select {
                private _candidate = _x;
                private _nearDefenders = [_candidate, 300, [_taskSide, "entity"]] call ALIVE_fnc_getNearProfiles;
                count _nearDefenders == 0
            };

            // Per-group anchor rotation: cycle through the surviving
            // remote positions instead of all groups clustering around
            // one. Reduces the "all wave members fall in the same kill
            // zone" risk and gives the attack a wider approach arc.
            private _anchorIdx = 0;
            private _haveAnchors = count _remotePositions > 0;

            {
                // Pick this group's anchor: rotate through filtered
                // remote positions if we have any; otherwise fall back
                // to a relPos offset from the task position so the wave
                // still spawns at all.
                private _anchor = if (_haveAnchors) then {
                    _remotePositions select (_anchorIdx mod count _remotePositions)
                } else {
                    [_taskPosition, 450, random 360] call BIS_fnc_relPos
                };
                _anchorIdx = _anchorIdx + 1;

                _position = (_anchor getPos [(random 200), (random 200)]);
                _profiles = [_x, _position, random(360), true, _enemyFaction, true] call ALIVE_fnc_createProfilesFromGroupConfig;
                // no group could be made: skipped, there is nothing to give waypoints to. The rest of the wave came
                // without this too, but each such group logged three script errors (#1339)
                if (_profiles isEqualTo []) then { continue };
                // a task's own men are never Outbreak zombies, whatever their faction
                { [_x, "noZombie", true] call ALIVE_fnc_hashSet } forEach _profiles;
                // a wave is left out of simulated combat for 15 minutes, or until players are near enough for it to
                // spawn, so it isn't fought and lost as virtual groups before anybody sees it (sys_profile simulator)
                if (_profiles isNotEqualTo []) then { [_profiles select 0, "simProtectUntil", time + 900] call ALIVE_fnc_hashSet };
                _profileID = _profiles select 0 select 2 select 4;

                // Two-waypoint chain: aggressive ingress to an
                // approach point 150 m short of the objective, then
                // search-and-destroy at the objective itself.
                // Replaces the single MOVE / SAFE / NO CHANGE
                // waypoint that had attackers walking in like a
                // patrol (#848). Approach bearing is per-group (from
                // each anchor toward the objective) so groups on
                // different anchors converge on the objective from
                // their own sectors rather than a single line.
                private _approachPos = _taskPosition getPos [150, _taskPosition getDir _anchor];
                private _attackPos = (_taskPosition getPos [(random 40), (random 40)]);
                private _approachWP = [_approachPos, 100, "MOVE", "FULL", 50, [], "LINE", "YELLOW", "AWARE"] call ALIVE_fnc_createProfileWaypoint;
                private _attackWP   = [_attackPos,   100, "SAD",  "FULL", 50, [], "LINE", "RED",    "COMBAT"] call ALIVE_fnc_createProfileWaypoint;
                [(_profiles select 0), "addWaypoint", _approachWP] call ALIVE_fnc_profileEntity;
                [(_profiles select 0), "addWaypoint", _attackWP]   call ALIVE_fnc_profileEntity;

                _profileIDs pushback _profileID;

            } forEach _groups;

            _diceRoll = random 1;

            if(_diceRoll > 0.5) then {

                private["_vehicleGroupTypes","_vehicleGroup"];

                _groups = [];

                _vehicleGroupTypes = ["Armored","Mechanized","Motorized"];
                _vehicleGroup = (selectRandom _vehicleGroupTypes);

                _group = [_vehicleGroup,_enemyFaction] call ALIVE_fnc_configGetRandomGroup;
                if!(_group == "FALSE") then {
                     _groups pushback _group;
                };

                _groups = _groups - ALiVE_PLACEMENT_GROUPBLACKLIST;

                //["VEH GROUPS: %1",_groups] call ALIVE_fnc_dump;

                {
                    // Per-group anchor rotation continues from where the
                    // infantry loop left off, so the vehicle group lands
                    // on a different anchor (when multiple survive the
                    // friendly-distance filter) rather than clustering on
                    // the same one. Same fallback path as the infantry
                    // loop for the no-anchors case.
                    private _anchor = if (_haveAnchors) then {
                        _remotePositions select (_anchorIdx mod count _remotePositions)
                    } else {
                        [_taskPosition, 450, random 360] call BIS_fnc_relPos
                    };
                    _anchorIdx = _anchorIdx + 1;

                    _position = (_anchor getPos [(random 200), (random 200)]);
                    _profiles = [_x, _position, random(360), true, _enemyFaction, true] call ALIVE_fnc_createProfilesFromGroupConfig;
                    if (_profiles isEqualTo []) then { continue }; // as above
                    // a task's own men are never Outbreak zombies, whatever their faction
                    { [_x, "noZombie", true] call ALIVE_fnc_hashSet } forEach _profiles;
                    // a wave is left out of simulated combat for 15 minutes, or until players are near enough for it to
                    // spawn, so it isn't fought and lost as virtual groups before anybody sees it (sys_profile simulator)
                    if (_profiles isNotEqualTo []) then { [_profiles select 0, "simProtectUntil", time + 900] call ALIVE_fnc_hashSet };
                    _profileID = _profiles select 0 select 2 select 4;

                    // Two-waypoint chain (matches the infantry path
                    // above): aggressive ingress at AWARE / YELLOW /
                    // FULL to an approach point 150 m short of the
                    // objective, then SAD / COMBAT / RED at the
                    // objective. Replaces the single MOVE / SAFE
                    // waypoint (#848).
                    private _approachPos = _taskPosition getPos [150, _taskPosition getDir _anchor];
                    private _attackPos = (_taskPosition getPos [(random 40), (random 40)]);
                    private _approachWP = [_approachPos, 100, "MOVE", "FULL", 50, [], "LINE", "YELLOW", "AWARE"] call ALIVE_fnc_createProfileWaypoint;
                    private _attackWP   = [_attackPos,   100, "SAD",  "FULL", 50, [], "LINE", "RED",    "COMBAT"] call ALIVE_fnc_createProfileWaypoint;
                    [(_profiles select 0), "addWaypoint", _approachWP] call ALIVE_fnc_profileEntity;
                    [(_profiles select 0), "addWaypoint", _attackWP]   call ALIVE_fnc_profileEntity;

                    _profileIDs pushback _profileID;

                } forEach _groups;
            };

            //["PROFILE IDS: %1",_profileIDs] call ALIVE_fnc_dump;

            [_params,"entityProfileIDs",_profileIDs] call ALIVE_fnc_hashSet;
            [_params,"lastWave",(_lastWave+1)] call ALIVE_fnc_hashSet;

        }else{

            private["_entitiesState","_allDestroyed","_areaClear"];

            _entitiesState = [_entityProfileIDs] call ALIVE_fnc_taskGetStateOfEntityProfiles;
            _allDestroyed = [_entitiesState,"allDestroyed"] call ALIVE_fnc_hashGet;

            //["FIGHTING WAVE : %1",_currentWave] call ALIVE_fnc_dump;

            if(_allDestroyed) then {

                if(_currentWave < _totalWaves) then {
                    [_params,"currentWave",(_currentWave+1)] call ALIVE_fnc_hashSet;
                }else{

                    _areaClear = [_taskPosition,_taskPlayers,_taskSide,200] call ALIVE_fnc_taskIsAreaClearOfEnemies;

                    if(_areaClear) then {

                        {
                            deleteVehicle _x;
                        } forEach _cleanupObjects;

                        [_params,"nextTask",""] call ALIVE_fnc_hashSet;

                        _task set [8,"Succeeded"];
                        _task set [10, "N"];
                        _result = _task;

                        [_taskPlayers,_taskID] call ALIVE_fnc_taskDeleteMarkersForPlayers;

                        ["chat_success",_currentTaskDialog,_taskSide,_taskPlayers] call ALIVE_fnc_taskCreateRadioBroadcastForPlayers;

                        [_currentTaskDialog,_taskSide,_taskFaction] call ALIVE_fnc_taskCreateReward;

                    };

                };

            }else{

                private["_entities","_entityCount","_totalDistance","_position","_distance","_averageDistance","_diceRoll","_object","_env","_dayState"];

                _entities = [_entitiesState,"profiles"] call ALIVE_fnc_hashGet;
                _entityCount = count _entities;
                _totalDistance = 0;

                {
                    _position = _x select 2 select 2;
                    _distance = _position distance _taskPosition;
                    _totalDistance = _totalDistance + _distance;
                } forEach _entities;

                _averageDistance = floor(_totalDistance / _entityCount);

                if(_averageDistance > 500) then {

                    if!(_missileStrikeCreated) then {

                        _diceRoll = random 1;

                        if(_diceRoll > 0.95) then {

                            ["chat_missile_strike",_currentTaskDialog,_taskSide,_taskPlayers] call ALIVE_fnc_taskCreateRadioBroadcastForPlayers;

                            sleep 10;

                            [_params,"missileStrikeCreated",true] call ALIVE_fnc_hashSet;

                            _position = (_taskPosition getPos [(random 300), (random 300)]);

                            _object = "Sign_Sphere100cm_F" createVehicle _position;
                            _object setPos _position;
                            _object hideObjectGlobal true;

                            _cleanupObjects pushback _object;
                            [_params,"cleanupObjects",_cleanupObjects] call ALIVE_fnc_hashSet;

                            [_object,"MISSILE_STRIKE_SMALL",floor(2+(random 10)),floor(30+(random 50)),true,10] call ALIVE_fnc_taskCreateBombardment;

                        };

                    };

                }else{

                    if!(_atmosphereCreated) then {

                        _diceRoll = random 1;

                        if(_diceRoll > 0.9) then {

                            [_params,"atmosphereCreated",true] call ALIVE_fnc_hashSet;

                            _object = "Sign_Sphere100cm_F" createVehicle _position;
                            _object setPos _taskPosition;
                            _object hideObjectGlobal true;

                            _cleanupObjects pushback _object;
                            [_params,"cleanupObjects",_cleanupObjects] call ALIVE_fnc_hashSet;

                            _env = call ALIVE_fnc_getEnvironment;
                            _dayState = _env select 0;

                            switch(_dayState) do {
                                case "DAY":{
                                    [_object,"SMOKE_SMALL",floor(2+(random 10)),floor(30+(random 50)),true,30] call ALIVE_fnc_taskCreateBombardment;
                                };
                                case "EVENING":{
                                    [_object,"FLARE_LARGE",floor(2+(random 10)),floor(30+(random 50)),true,30] call ALIVE_fnc_taskCreateBombardment;
                                };
                                case "NIGHT":{
                                    [_object,"FLARE_LARGE",floor(2+(random 10)),floor(30+(random 50)),true,30] call ALIVE_fnc_taskCreateBombardment;
                                };
                            };

                        };

                    };

                };

            };

        };

    };
};

_result
