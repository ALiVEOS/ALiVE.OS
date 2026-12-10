#include "\x\alive\addons\mil_c2istar\script_component.hpp"
SCRIPT(taskHandler);

/* ----------------------------------------------------------------------------
Function: MAINCLASS
Description:
Task repository and handling

Parameters:
Nil or Object - If Nil, return a new instance. If Object, reference an existing instance.
String - The selected function
Array - The selected parameters

Returns:
Any - The new instance or the result of the selected function and parameters

Attributes:


Examples:
(begin example)
// create a task handler
_logic = [nil, "create"] call ALIVE_fnc_taskHandler;

// init task handler
_result = [_logic, "init"] call ALIVE_fnc_taskHandler;

(end)

See Also:

Author:
ARJay
Jman

Peer reviewed:
nil
---------------------------------------------------------------------------- */

#define SUPERCLASS ALIVE_fnc_baseClassHash
#define MAINCLASS ALIVE_fnc_taskHandler

private ["_result"];

TRACE_1("taskHandler - input",_this);

params [
    ["_logic", objNull, [objNull,[]]],
    ["_operation", "", [""]],
    ["_args", objNull, [objNull,[],"",0,true,false]]
];
//_result = true;

#define MTEMPLATE "ALiVE_TASKHANDLER_%1"

// A task created or ended, for the War Room's live feed (Statistics). Top-level tasks only, not their stages.
private _fnc_feedTask = {
    params ["_t", "_state"];
    if (isNil "ALIVE_sys_statistics_fnc_feedEvent" || {!isServer} || {(_t param [11, "None"]) != "None"}) exitWith {};
    private _source = _t param [12, ""];
    if !(_source isEqualType "") then { _source = "" };
    private _parts = _source splitString "-";
    private _pos = _t param [3, []];
    if !(_pos isEqualType [] && {count _pos > 1} && {(_pos select 0) isEqualType 0}) then { _pos = [0, 0] };
    private _who = "";
    if (_source == "PLAYER") then {
        private _u = [_t param [1, ""]] call ALIVE_fnc_getPlayerByUID;
        if (!isNull _u) then { _who = name _u };
    };
    [["Event","TaskState"], ["taskId",_t select 0], ["title",_t param [5, ""]],
        ["taskType", if (count _parts >= 3) then { toLower (_parts select (count _parts - 2)) } else { "" }],
        ["side",_t param [2, ""]], ["state",_state], ["pos",[round (_pos select 0), round (_pos select 1)]], ["PlayerName",_who]
    ] call ALIVE_sys_statistics_fnc_feedEvent;
};

switch (_operation) do {
    case "destroy": {
        [_logic, "debug", false] call MAINCLASS;
        if (isServer) then {
            [_logic, "destroy"] call SUPERCLASS;
        };
    };
    case "debug": {
        if !(_args isEqualType true) then {
            _args = [_logic, "debug", false] call ALIVE_fnc_hashGet;
        } else {
            [_logic, "debug", _args] call ALIVE_fnc_hashSet;
        };

        _result = _args;
    };
    case "init": {
        if (isServer) then {
            private["_tasksBySide","_autoGenerateSides","_tasksToDispatch"];

            // if server, initialise module game logic
            [_logic,"super"] call ALIVE_fnc_hashRem;
            [_logic,"class",MAINCLASS] call ALIVE_fnc_hashSet;
            TRACE_1("After module init",_logic);

            // set defaults
            [_logic,"debug",false] call ALIVE_fnc_hashSet;
            [_logic,"autoGenerate",false] call ALIVE_fnc_hashSet;
            [_logic,"tasks",[] call ALIVE_fnc_hashCreate] call ALIVE_fnc_hashSet;
            [_logic,"tasksBySide",[] call ALIVE_fnc_hashCreate] call ALIVE_fnc_hashSet;
            [_logic,"tasksByPlayer",[] call ALIVE_fnc_hashCreate] call ALIVE_fnc_hashSet;
            [_logic,"tasksByGroup",[] call ALIVE_fnc_hashCreate] call ALIVE_fnc_hashSet;
            [_logic,"tasksToDispatch",[] call ALIVE_fnc_hashCreate] call ALIVE_fnc_hashSet;
            [_logic,"activeTasks",[] call ALIVE_fnc_hashCreate] call ALIVE_fnc_hashSet;
            [_logic,"managedTasks",[] call ALIVE_fnc_hashCreate] call ALIVE_fnc_hashSet;
            [_logic,"managedTaskParams",[] call ALIVE_fnc_hashCreate] call ALIVE_fnc_hashSet;
            [_logic,"isManaging",false] call ALIVE_fnc_hashSet;
            [_logic,"managerHandle",scriptNull] call ALIVE_fnc_hashSet;
            [_logic,"listenerID",""] call ALIVE_fnc_hashSet;

            // the Task Pins a mission maker placed in Eden (alive_pin_<task>_<side>), read now, before any task has a
            // marker of its own; generateTask sends an automatic task of that type and side to one of them. Hidden
            // from players: a pin with no task on it would read as a task, and tell them where the next one goes.
            // ALiVE's own markers (ALiVE_hubMarker_0, ALiVE_FOB_..., ALiVE_rally_...) wear the same pins and can be
            // on the map already, a hub's made on the player's machine a moment earlier: those stay shown
            private _edenPins = allMapMarkers select { ((toLower markerType _x) select [0, 10]) == "alive_pin_" && {((toLower _x) select [0, 6]) != "alive_"} };
            ALiVE_C2_edenTaskPins = _edenPins apply { [toLower markerType _x, markerPos _x] };
            { _x setMarkerAlpha 0 } forEach _edenPins;
            if (_edenPins isNotEqualTo []) then {
                ["C2ISTAR - %1 Task Pins placed in Eden, hidden from players: automatic tasks of their type and side go to them first", count _edenPins] call ALiVE_fnc_dump;
            };

            _tasksBySide = [] call ALIVE_fnc_hashCreate;
            [_tasksBySide, "EAST", [] call ALIVE_fnc_hashCreate] call ALIVE_fnc_hashSet;
            [_tasksBySide, "WEST", [] call ALIVE_fnc_hashCreate] call ALIVE_fnc_hashSet;
            [_tasksBySide, "GUER", [] call ALIVE_fnc_hashCreate] call ALIVE_fnc_hashSet;
            [_tasksBySide, "CIV", [] call ALIVE_fnc_hashCreate] call ALIVE_fnc_hashSet;
            [_logic,"tasksBySide",_tasksBySide] call ALIVE_fnc_hashSet;

            _autoGenerateSides = [] call ALIVE_fnc_hashCreate;
            [_autoGenerateSides, "EAST", [[ALiVE_mil_c2istar, "autoGenerateOpfor"] call ALIVE_fnc_C2ISTAR,[ALiVE_mil_c2istar, "autoGenerateOpforEnemyFaction"] call ALIVE_fnc_C2ISTAR]] call ALIVE_fnc_hashSet;
            [_autoGenerateSides, "WEST", [[ALiVE_mil_c2istar, "autoGenerateBlufor"] call ALIVE_fnc_C2ISTAR,[ALiVE_mil_c2istar, "autoGenerateBluforEnemyFaction"] call ALIVE_fnc_C2ISTAR]] call ALIVE_fnc_hashSet;
            [_autoGenerateSides, "GUER", [[ALiVE_mil_c2istar, "autoGenerateIndfor"] call ALIVE_fnc_C2ISTAR,[ALiVE_mil_c2istar, "autoGenerateIndforEnemyFaction"] call ALIVE_fnc_C2ISTAR]] call ALIVE_fnc_hashSet;
            [_autoGenerateSides, "CIV", ["None",""]] call ALIVE_fnc_hashSet;
            [_logic,"autoGenerateSides",_autoGenerateSides] call ALIVE_fnc_hashSet;

            _tasksToDispatch = [] call ALIVE_fnc_hashCreate;
            [_tasksToDispatch, "create", [] call ALIVE_fnc_hashCreate] call ALIVE_fnc_hashSet;
            [_tasksToDispatch, "update", [] call ALIVE_fnc_hashCreate] call ALIVE_fnc_hashSet;
            [_tasksToDispatch, "delete", [] call ALIVE_fnc_hashCreate] call ALIVE_fnc_hashSet;
            [_logic,"tasksToDispatch",_tasksToDispatch] call ALIVE_fnc_hashSet;

            if ([QMOD(sys_profile)] call ALiVE_fnc_isModuleAvailable) then {
                waituntil {!(isnil "ALIVE_profileSystemInit")};
            };

            [_logic,"listen"] call MAINCLASS;
        };
    };
    case "loadTaskData": {
        private["_data","_taskID","_task","_newTask"];

        if (_args) then {

            _data = call ALIVE_fnc_taskHandlerLoadData;

            // The groups opted out of automatic orders. Put back on any group already
            // here; a player who joins later gets it back in syncTasks.
            if (!isNil QGVAR(DATAHANDLER) && {(toLower (missionNamespace getVariable ["ALiVE_sys_data_source", "pns"])) isEqualTo "pns"}) then {
                // the tablet's Intel Log
                private _intel = [GVAR(DATAHANDLER), "bulkLoad", ["sys_intellog", (["_INTEL"] call ALiVE_fnc_storeKeys) select 0, false]] call ALIVE_fnc_Data;
                if (!isNil "_intel" && {[_intel] call ALIVE_fnc_isHash}) then { ["restore", [_intel]] call ALIVE_fnc_intelLog };
                private _optOut = [GVAR(DATAHANDLER), "bulkLoad", ["sys_tasks_optout", (["_TASK_OPTOUT"] call ALiVE_fnc_storeKeys) select 0, false]] call ALIVE_fnc_Data;
                if (!isNil "_optOut" && {[_optOut] call ALIVE_fnc_isHash}) then {
                    ALIVE_C2ISTAR_optOutGroups = _optOut;
                    { private _g = _x; { ["restoreGroupRole", [_g, getPlayerUID _x]] call ALiVE_fnc_playerOrders } forEach ((units _g) select { isPlayer _x }) } forEach allGroups;
                    {
                        private _uids = [_optOut, [str _x, " ", "_"] call CBA_fnc_replace, []] call ALIVE_fnc_hashGet;
                        if (_uids isEqualType [] && {((units _x) findIf { (getPlayerUID _x) in _uids }) > -1}) then {
                            _x setVariable [QGVAR(playerOrdersOptOut), true, true];
                        };
                    } forEach allGroups;
                };
            };

            if(typeName _data == "ARRAY") then {

                {
                    _taskID = _x;

                    _task = _data select 2 select _forEachIndex;

                    _newTask = [];
                    _newTask set [0,_taskID];
                    _newTask set [1,[_task,"c2req_id"] call ALIVE_fnc_hashGet];
                    _newTask set [2,[_task,"c2task_side"] call ALIVE_fnc_hashGet];
                    _newTask set [3,[_task,"c2task_pos"] call ALIVE_fnc_hashGet];
                    _newTask set [4,[_task,"c2task_fac"] call ALIVE_fnc_hashGet];
                    _newTask set [5,[_task,"c2task_tit"] call ALIVE_fnc_hashGet];
                    _newTask set [6,[_task,"c2task_des"] call ALIVE_fnc_hashGet];
                    _newTask set [7,[_task,"c2task_pla"] call ALIVE_fnc_hashGet];
                    _newTask set [8,[_task,"c2task_sta"] call ALIVE_fnc_hashGet];
                    _newTask set [9,[_task,"c2task_app"] call ALIVE_fnc_hashGet];
                    _newTask set [10,[_task,"c2task_cur"] call ALIVE_fnc_hashGet];
                    _newTask set [11,[_task,"c2task_par"] call ALIVE_fnc_hashGet];
                    _newTask set [12,[_task,"c2task_sou"] call ALIVE_fnc_hashGet];
                    _newTask set [13,[_task,"c2task_all"] call ALIVE_fnc_hashGet];
                    _newTask set [14,[_task,"_rev"] call ALIVE_fnc_hashGet];
                    _newTask set [15,[_task,"_id"] call ALIVE_fnc_hashGet];

                    // a saved task coming back isn't a new one for the War Room's live feed
                    ALiVE_c2istar_taskLoading = true;
                    [_logic, "registerTask", _newTask] call MAINCLASS;
                    ALiVE_c2istar_taskLoading = nil;

                    [_logic, "updateTaskState", _newTask] call MAINCLASS;


                } forEach (_data select 1);
            };

        };
    };
    case "exportTaskData": {

        private["_tasks","_data","_taskID","_task","_taskHash","_taskSource"];

        _tasks = [_logic,"tasks"] call ALIVE_fnc_hashGet;

        _data = [] call ALIVE_fnc_hashCreate;

        {

            /*
            _taskID = _task select 0;
            _requestPlayerID = _task select 1;
            _side = _task select 2;
            _position = _task select 3;
            _faction = _task select 4;
            _title = _task select 5;
            _description = _task select 6;
            _players = _task select 7;
            _state = _task select 8;
            _applyType = _task select 9;
            _current = _task select 10;
            _parent = _task select 11;
            _source = _task select 12;
            _allowMapEditing = _task select 13;
            */

            _taskID = _x;
            _task = [_logic, "getTask", _taskID] call MAINCLASS;
            _taskSource = _task select 12;

            if(_taskSource == "PLAYER") then {

                _taskHash = [] call ALIVE_fnc_hashCreate;

                [_taskHash,"c2task_id",_taskID] call ALIVE_fnc_hashSet;
                [_taskHash,"c2req_id",_task select 1] call ALIVE_fnc_hashSet;
                [_taskHash,"c2task_side",_task select 2] call ALIVE_fnc_hashSet;
                [_taskHash,"c2task_pos",_task select 3] call ALIVE_fnc_hashSet;
                [_taskHash,"c2task_fac",_task select 4] call ALIVE_fnc_hashSet;
                [_taskHash,"c2task_tit",_task select 5] call ALIVE_fnc_hashSet;
                [_taskHash,"c2task_des",_task select 6] call ALIVE_fnc_hashSet;
                [_taskHash,"c2task_pla",_task select 7] call ALIVE_fnc_hashSet;
                [_taskHash,"c2task_sta",_task select 8] call ALIVE_fnc_hashSet;
                [_taskHash,"c2task_app",_task select 9] call ALIVE_fnc_hashSet;
                [_taskHash,"c2task_cur",_task select 10] call ALIVE_fnc_hashSet;
                [_taskHash,"c2task_par",_task select 11] call ALIVE_fnc_hashSet;
                [_taskHash,"c2task_sou",_task select 12] call ALIVE_fnc_hashSet;
                [_taskHash,"c2task_all",_task select 13] call ALIVE_fnc_hashSet;

                if!(_task select 14 == "") then {
                    [_taskHash,"_rev",_task select 14] call ALIVE_fnc_hashSet;
                    [_taskHash,"_id",_task select 15] call ALIVE_fnc_hashSet;
                };

                [_data,_taskID,_taskHash] call ALIVE_fnc_hashSet;

            };

        } forEach (_tasks select 1);

        _result = _data;

    };
    case "listen": {
        private["_listenerID"];

        _listenerID = [ALIVE_eventLog, "addListener",[_logic, ["TASKS_UPDATE","TASK_CREATE","TASK_UPDATE","TASK_DELETE","TASK_DECLINE","TASKS_SYNC","TASK_GENERATE","TASKS_AUTO_GENERATE"]]] call ALIVE_fnc_eventLog;
        [_logic,"listenerID",_listenerID] call ALIVE_fnc_hashSet;
    };
    case "handleEvent": {
        private["_event","_type","_eventData"];

        if(typeName _args == "ARRAY") then {

            _event = _args;
            _type = [_event, "type"] call ALIVE_fnc_hashGet;
            _eventData = [_event, "data"] call ALIVE_fnc_hashGet;
            // read by TASK_GENERATE below, to tell a task a player asked for from one that arrived unasked
            private _taskEventFrom = [_event, "from", ""] call ALIVE_fnc_hashGet;

            [_logic, _type, _eventData] call MAINCLASS;

        };
    };
    case "TASKS_UPDATE": {
        private["_debug","_eventData"];

        _debug = [_logic,"debug"] call ALIVE_fnc_hashGet;

        _eventData = _args;

        // DEBUG -------------------------------------------------------------------------------------
        if(_debug) then {
            ["----------------------------------------------------------------------------------------"] call ALIVE_fnc_dump;
            ["Task Handler - Update Tasks event received"] call ALiVE_fnc_dump;
            _eventData call ALIVE_fnc_inspectArray;
        };
        // DEBUG -------------------------------------------------------------------------------------



        [_logic, "updateTaskState", _eventData] call MAINCLASS;

    };
    case "TASK_CREATE": {
        private _debug = [_logic, "debug", false] call ALIVE_fnc_hashGet;
        private _eventData = _args;

        // DEBUG -------------------------------------------------------------------------------------
        if (_debug) then {
            ["----------------------------------------------------------------------------------------"] call ALIVE_fnc_dump;
            ["Task Handler - Create Task event received"] call ALiVE_fnc_dump;
            _eventData call ALIVE_fnc_inspectArray;
        };
        // DEBUG -------------------------------------------------------------------------------------

        [_logic, "registerTask", _eventData] call MAINCLASS;
        [_logic, "updateTaskState", _eventData] call MAINCLASS;
    };
    case "followTaskPosition": {
        // The task pin follows a person or object the players have to collect (an informant, a VIP, an aid vehicle
        // or crate), sent again once it has moved more than the threshold. Sent directly: a stage that returned
        // the task would end the stage (NeisAEL on Discord, 23 Oct)
        _args params ["_task", "_params", "_position", ["_threshold", 20]];
        private _sent = [_params, "pinSentPos", []] call ALIVE_fnc_hashGet;
        if (_position isNotEqualTo [] && {_sent isEqualTo [] || {(_sent distance2D _position) > _threshold}}) then {
            [_params, "pinSentPos", +_position] call ALIVE_fnc_hashSet;
            _task set [3, +_position];
            [_logic, "TASK_UPDATE", _task] call MAINCLASS;
        };
    };
    case "TASK_UPDATE": {
        private _debug = [_logic, "debug", false] call ALIVE_fnc_hashGet;
        private _eventData = _args;

        // DEBUG -------------------------------------------------------------------------------------
        if (_debug) then {
            ["----------------------------------------------------------------------------------------"] call ALIVE_fnc_dump;
            ["Task Handler - Update Task event received"] call ALiVE_fnc_dump;
            _eventData call ALIVE_fnc_inspectArray;
        };
        // DEBUG -------------------------------------------------------------------------------------

        private _taskID = _eventData select 0;
        private _state = _eventData select 8;
        private _tasks = [_logic, "getTasks"] call MAINCLASS;

        [_logic, "updateTask", _eventData] call MAINCLASS;
        [_logic, "updateTaskState", _eventData] call MAINCLASS;

        private _updateChildTask = {
			private _parent = _value select 11;
			private _curentState = _value select 8;

			// a stage that has already ended keeps how it ended: a recon whose OP 2 was manned first (Succeeded) and
			// whose task is then cancelled shows OP 2 done, not a second "cancelled" popup
			if ((_parent == _taskID) && (_state != _curentState) && {!(_curentState in ["Succeeded", "Failed", "Canceled"])}) then {
				_value params [
						"",
						"_requestingPlayer",
						"_side",
						"_position",
						"_faction",
						"_title",
						"_description",
						"_players",
						"",
						"_applyType",
						"_current",
						"",
						"_source"
					];

				private _childEventData = [_key, _requestingPlayer, _side, _position, _faction, _title, _description, _players, _state, _applyType, _current, _parent, _source, false, "", ""];

				[_logic, "updateTask", _childEventData] call MAINCLASS;
				[_logic, "updateTaskState", _childEventData] call MAINCLASS;
			};
		};

		{
			[_tasks, _updateChildTask] call CBA_fnc_hashEachPair;
		} forEach _tasks;

    };
    // A player declines a task from the tablet (#1233): they come off it and its steps, and their map loses it. The last
    // player on it declining cancels it, as Delete Task does. [taskID, player UID, side]
    case "TASK_DECLINE": {
        _args params [["_taskID", ""], ["_uid", ""], ["_side", ""]];
        if !(missionNamespace getVariable ["ALiVE_c2istar_taskDecline", true]) exitWith {};
        private _task = [_logic, "getTask", _taskID] call MAINCLASS;
        if (isNil "_task" || {!(_task isEqualType [])}) exitWith {};
        private _off = {
            params ["_t"];
            (_t select 7) params [["_uids", []], ["_names", []]];
            private _i = _uids find _uid;
            if (_i < 0) exitWith { false };
            _uids = +_uids; _names = +_names;
            _uids deleteAt _i;
            if (_i < count _names) then { _names deleteAt _i };
            _t set [7, [_uids, _names]];
            true
        };
        private _new = +_task;
        if !([_new] call _off) exitWith {};
        ["C2ISTAR - %1 declined task %2 (%3); %4 left on it", _uid, _taskID, _task select 5, count ((_new select 7) select 0)] call ALiVE_fnc_dump;
        if (((_new select 7) select 0) isEqualTo []) exitWith { [_logic, "TASK_DELETE", [_taskID, _uid, _side]] call MAINCLASS };
        private _children = [];
        [[_logic, "getTasks"] call MAINCLASS, { if ((_value select 11) == _taskID) then { _children pushBack +_value } }] call CBA_fnc_hashEachPair;
        [_logic, "updateTask", _new] call MAINCLASS;
        [_logic, "updateTaskState", _new] call MAINCLASS;
        {
            if ([_x] call _off) then {
                [_logic, "updateTask", _x] call MAINCLASS;
                [_logic, "updateTaskState", _x] call MAINCLASS;
            };
        } forEach _children;
    };

    case "TASK_DELETE": {
        private _debug = [_logic, "debug", false] call ALIVE_fnc_hashGet;
        private _eventData = _args;

        // DEBUG -------------------------------------------------------------------------------------
        if (_debug) then {
            ["----------------------------------------------------------------------------------------"] call ALIVE_fnc_dump;
            ["Task Handler - Delete Task event received"] call ALiVE_fnc_dump;
            _eventData call ALIVE_fnc_inspectArray;
        };
        // DEBUG -------------------------------------------------------------------------------------

        private _taskID = _eventData select 0;
        private _tasks = [_logic, "getTasks"] call MAINCLASS;

        // Hand back anything the task had reserved. Everything a task holds onto is
        // normally released when it finishes, succeeds or fails, and deleting one was
        // never a route anybody took while it was still running. Asking the commander
        // for a different order now cancels the old one outright, so without this the
        // units and vehicles the cancelled task had claimed stay claimed for the rest
        // of the mission and the commander keeps passing over them. Releasing twice
        // does no harm, so this cannot clash with the normal finish.
        [_taskID] call ALIVE_fnc_taskReleaseTaskLocks;
        // and a group sent in because the task ran long (#692)
        [_taskID + "_takeover"] call ALIVE_fnc_taskReleaseTaskLocks;
        if (!isNil "ALiVE_c2istar_taskTakeover") then { ALiVE_c2istar_taskTakeover deleteAt _taskID };

        [_logic, "unregisterTask", _taskID] call MAINCLASS;
        [_logic, "updateTaskState", _eventData] call MAINCLASS;
        if (!isNil "ALiVE_c2istar_manhunts") then { ["end", _taskID] call ALIVE_fnc_taskManhunt };

        // The task's steps are found first and taken out after: unregistering a step while hashEachPair walks the
        // same task list made it skip the next one, so every other step stayed on as an orphan (#1197).
        private _children = [];
        [_tasks, { if ((_value select 11) == _taskID) then { _children pushBack [_key, +_value] } }] call CBA_fnc_hashEachPair;
        {
            _x params ["_childID", "_childTask"];
            private _childEventData = [_childID, _childTask select 1, _childTask select 2];

            // Same release as the top of the task, for each step underneath it.
            [_childID] call ALIVE_fnc_taskReleaseTaskLocks;

            [_logic, "unregisterTask", _childID] call MAINCLASS;
            [_logic, "updateTaskState", _childEventData] call MAINCLASS;
        } forEach _children;
    };
    case "TASKS_SYNC": {
        private _debug = [_logic, "debug", false] call ALIVE_fnc_hashGet;
        private _eventData = _args;

        // DEBUG -------------------------------------------------------------------------------------
        if (_debug) then {
            ["----------------------------------------------------------------------------------------"] call ALIVE_fnc_dump;
            ["Task Handler - Sync Task event received"] call ALiVE_fnc_dump;
            _eventData call ALIVE_fnc_inspectArray;
        };
        // DEBUG -------------------------------------------------------------------------------------

        [_logic, "syncTasks", _eventData] call MAINCLASS;
    };
    case "TASK_GENERATE": {
        private _debug = [_logic, "debug", false] call ALIVE_fnc_hashGet;
        private _eventData = _args;

        // One switch turns off every automatic player task, whichever part of ALiVE
        // raised it. This is the single point they all arrive at: rescues, air taskings,
        // counter battery, convoy protection and the commander's own. Anything added
        // later arrives here too, so it is covered without being told about.
        //
        // A task a player makes on the tablet (Generate, then Create) does come through here, sent
        // from "C2ISTAR_PLAYER", and goes through: the switch silences what arrives unasked, not
        // what is requested. It was dropped with the rest, so a hand-made task never appeared with
        // Automatic Player Tasks set to No (Blazingfire on Discord, 6 Nov).
        if (!isNil "ALiVE_c2istar_autoPlayerTasks" && {!ALiVE_c2istar_autoPlayerTasks}
            && {isNil "_taskEventFrom" || {_taskEventFrom != "C2ISTAR_PLAYER"}}) exitWith {
            if (_debug) then {
                ["Task Handler - automatic player tasks are turned off, task not generated"] call ALiVE_fnc_dump;
            };

            // A commander request claims its objective BEFORE raising this event, and carries the
            // key it claimed at index 12. Dropping the event without handing that back left the
            // objective claimed with nothing in existence to ever release it. The commander then
            // asks again next cycle, claims the next objective, and loses that one too, so leaving
            // this switch off long enough quietly works through every objective on the map until
            // none can be handed out even after it is turned back on.
            //
            // Payloads that never claimed anything arrive with no key at all and are untouched, and
            // a find miss is a harmless no-op.
            private _droppedType = _eventData param [4, ""];
            private _droppedKey = _eventData param [12, []];
            private _hasDroppedKey = switch (typeName _droppedKey) do {
                case "STRING": {_droppedKey != ""};
                case "ARRAY": {!(_droppedKey isEqualTo [])};
                default {false};
            };

            if (_hasDroppedKey && {_droppedType != ""} && {!isNil QGVAR(playerRequests)}) then {
                private _heldTargets = [GVAR(playerRequests), _droppedType, []] call ALiVE_fnc_hashGet;
                private _heldIndex = _heldTargets find _droppedKey;

                if (_heldIndex > -1) then {
                    _heldTargets deleteAt _heldIndex;
                    [GVAR(playerRequests), _droppedType, _heldTargets] call ALiVE_fnc_hashSet;
                };
            };
        };

        // DEBUG -------------------------------------------------------------------------------------
        if (_debug) then {
            ["----------------------------------------------------------------------------------------"] call ALIVE_fnc_dump;
            ["Task Handler - Generate Task event received"] call ALiVE_fnc_dump;
            _eventData call ALIVE_fnc_inspectArray;
        };
        // DEBUG -------------------------------------------------------------------------------------

        [_logic, "generateTask", _eventData] call MAINCLASS;

    };
    case "TASKS_AUTO_GENERATE": {
        private _debug = [_logic,"debug"] call ALIVE_fnc_hashGet;
        private _eventData = _args;

        // DEBUG -------------------------------------------------------------------------------------
        if (_debug) then {
            ["----------------------------------------------------------------------------------------"] call ALIVE_fnc_dump;
            ["Task Handler - Auto Generate Tasks event received"] call ALiVE_fnc_dump;
            _eventData call ALIVE_fnc_inspectArray;
        };
        // DEBUG -------------------------------------------------------------------------------------

        [_logic, "autoGenerateTasks", _eventData] call MAINCLASS;
    };
    case "autoGenerateTasks": {
        if (_args isEqualType []) then {
            private _debug = [_logic, "debug", false] call ALIVE_fnc_hashGet;

            private _taskData = _args;

			_taskData params [
					"_taskID",
					"_requestPlayerID",
					"_taskSide",
					"_taskFaction",
					"_taskEnemyFaction",
					"_taskAutoGenerate"
				];

            // The side's mode is kept before the switch below is read, so a C2ISTAR tablet press
            // made while Automatic Player Tasks is off still counts once it's back on. Strategic
            // requests read this copy too.
            private _autoGenerateSides = [_logic, "autoGenerateSides"] call ALIVE_fnc_hashGet;
            [_autoGenerateSides, _taskSide, [_taskAutoGenerate, _taskEnemyFaction]] call ALIVE_fnc_hashSet;

            // A side's Enemy setting may list several factions (#1061): the side keeps the list above,
            // and each task is aimed at one of them, drawn here. AUTO (The mission's enemy) is the
            // factions of the AI Commanders hostile to the side, read now
            if (_taskEnemyFaction isEqualType "") then {
                _taskEnemyFaction = [objNull, "resolveEnemyFaction", [_taskSide, _taskEnemyFaction]] call ALIVE_fnc_C2ISTAR;
            };
            if (_taskEnemyFaction isEqualType "" && {_taskEnemyFaction find "," >= 0}) then {
                private _enemies = (_taskEnemyFaction splitString ", ") select { _x != "" };
                if (_enemies isNotEqualTo []) then { _taskEnemyFaction = selectRandom _enemies };
            };

            // Automatic Player Tasks off. The Constant cycle comes straight here rather than
            // through TASK_GENERATE, so the switch is read here too. Nothing has been claimed
            // yet, and the task manager keeps calling this every cycle while a side is on
            // Constant, so turning the switch back on picks up again by itself.
            if (!isNil "ALiVE_c2istar_autoPlayerTasks" && {!ALiVE_c2istar_autoPlayerTasks}) exitWith {
                if (_debug) then {
                    ["Task Handler - automatic player tasks are turned off, Constant task not generated"] call ALiVE_fnc_dump;
                };
            };

            private _tasksBySide = [_logic, "tasksBySide"] call ALIVE_fnc_hashGet;
            private _sideTasks = [_tasksBySide,_taskSide] call ALIVE_fnc_hashGet;
            private _activeTasks = [_logic, "activeTasks"] call ALIVE_fnc_hashGet;
            private _countActive = 0;

            {
                private _taskID = _x;
                if (_taskID in (_activeTasks select 1)) then {
                    _countActive = _countActive + 1;
                };
            } forEach (_sideTasks select 1);

            // DIAG-STRIP #942: log every auto-generation attempt with its gate values so a
            // reporter RPT shows regeneration firing after a completed task. countActive > 0
            // here when nothing is on the task board means stale activeTasks keys are
            // blocking generation (the pre-fix wedge signature).
            // Also carries the side's generation mode (#992). On Strategic the commander
            // raises its own group orders, so a task list can grow without anyone touching
            // the tablet, and a fix aimed only at the tablet would not stop it. Code cannot
            // tell which mode a reporter is on; this line can.
            //
            // Sits above the mode test below on purpose. It used to sit under it, so a side
            // set to generate nothing produced no line at all, which is why two reporter
            // logs came back with none of these in them and read as the probe not running
            // rather than as the answer. "mode=None" is the single most useful thing this
            // line can say and it could never say it.
            if (!isNil "ALiVE_c2istar_taskDiag" && {ALiVE_c2istar_taskDiag}) then {
                private _diagPool = if (isNil "ALIVE_autoGeneratedTasks") then { -1 } else { count ALIVE_autoGeneratedTasks };
                ["[C2ISTAR #942 DIAG] autoGenerateTasks side=%1 mode=%2 pool=%3 countActive=%4 players=%5", _taskSide, _taskAutoGenerate, _diagPool, _countActive, count (allPlayers - entities "HeadlessClient_F")] call ALIVE_fnc_dump;
            };

            if (_taskAutoGenerate == "None") exitWith {};

            // One auto-generation per side at a time. The new task only counts as active once generateTask has built
            // it, which takes a while (an HVT camp is found and spawned first), so two triggers close together (the
            // pause after a task ends, the manager's idle check, a tablet request) both passed the count above and
            // made two tasks at once (A. Ares, 18 Oct: two HVT tasks). It is set straight after the test, before the
            // player and type picks, which can pause in a scheduled thread. The latch is a start time, so a
            // generation that never returns frees the side again after five minutes.
            private _generating = [_logic, "autoGenerating", [] call ALIVE_fnc_hashCreate] call ALIVE_fnc_hashGet;
            private _genSince = [_generating, _taskSide, -1] call ALIVE_fnc_hashGet;
            private _busy = _genSince >= 0 && {diag_tickTime - _genSince < 300};

            if (!_busy && {!isNil "ALIVE_autoGeneratedTasks"} && {count ALIVE_autoGeneratedTasks > 0} && {_countActive == 0} && {count (allPlayers - entities "HeadlessClient_F") > 0}) then {
                [_generating, _taskSide, diag_tickTime] call ALIVE_fnc_hashSet;
                [_logic, "autoGenerating", _generating] call ALIVE_fnc_hashSet;
                private _taskPlayers = ["getAutoOrderSidePlayers", [_taskSide, true]] call ALiVE_fnc_playerOrders;
                private _taskPlayerIDs = _taskPlayers param [0, []];

                private _taskLocationType = "Short";
                private _taskLocation = [];
                private _taskCurrent = "Y";
                private _taskApplyType = "Individual";
                private _player = [_requestPlayerID] call ALIVE_fnc_getPlayerByUID;

                if (_taskPlayerIDs isEqualTo []) exitWith {
                    [_generating, _taskSide, -1] call ALIVE_fnc_hashSet;
                    if (_debug) then {
                        ["Task Handler - Auto generating tasks for side %1 skipped! No opted-in player groups available.", _taskSide] call ALiVE_fnc_dump;
                    };
                };

                if (!isNull _player && {!(_requestPlayerID in _taskPlayerIDs)}) then {
                    _player = objNull;
                };

                // With a Maximum Task Distance set, the next task is built round the player nearest where the last one was
                // built, so tasks lead one group across the map in steps rather than swapping between groups far apart
                // (TheLogatron on Discord, 23 Oct). Otherwise a player taking auto tasks is picked at random, as before
                private _lastAnchorVar = format ["ALiVE_c2istar_autoAnchor_%1", _taskSide];
                if (isNull _player && {count _taskPlayerIDs > 0} && {(missionNamespace getVariable ["ALIVE_taskMaxDistance", 0]) > 0}) then {
                    private _last = missionNamespace getVariable [_lastAnchorVar, []];
                    if (_last isNotEqualTo []) then {
                        private _cands = (_taskPlayerIDs apply { [_x] call ALIVE_fnc_getPlayerByUID }) select { !isNull _x };
                        if (_cands isNotEqualTo []) then {
                            _player = ([_cands, [], { _x distance2D _last }, "ASCEND"] call ALiVE_fnc_SortBy) select 0;
                        };
                    };
                };
                if (isNull _player && {count _taskPlayerIDs > 0}) then {
                    _player = [selectRandom _taskPlayerIDs] call ALIVE_fnc_getPlayerByUID;
                };

                if !(isNull _player) then {
                    _taskLocation = position _player;
                    _requestPlayerID = getPlayerUID _player;
                    _taskFaction = faction _player;
                    missionNamespace setVariable [_lastAnchorVar, +_taskLocation];
                };

                private _tasksCurrent = ([_logic, "tasks", ["", [], [], nil]] call ALIVE_fnc_hashGet) select 2;
                // A group given its own task types (#549), say a helicopter crew given only the air
                // tasks, is never offered the others.
                private _allowed = if (isNull _player) then {[]} else {((group _player) getVariable ["ALiVE_taskTypes", []]) apply { toLower _x }};
                private _notAllowed = if (_allowed isEqualTo []) then {[]} else {ALIVE_autoGeneratedTasks select { !((toLower _x) in _allowed) }};
                // A type the side already has on its list isn't picked again while another type can be, so the
                // player doesn't get two HVT hunts at once. This also keeps a type from one group while another
                // group on the same side has it. The type is the middle part of each task's source
                // ("<id>-Assassination-Parent"), read from the end. If that leaves nothing to pick, the pick runs as before.
                private _sideTypes = [];
                {
                    if ((_x param [2, sideUnknown]) isEqualTo _taskSide) then {
                        private _parts = (_x param [12, ""]) splitString "-";
                        // read from the end: a Player Orders id carries the group's name, which can hold a hyphen
                        // ("OPORD_AUTO_B_Alpha_1-1_...-SEAD-Parent")
                        if (count _parts >= 3) then { _sideTypes pushBackUnique (_parts select (count _parts - 2)) };
                    };
                } forEach _tasksCurrent;
                private _notAgain = _notAllowed + (ALIVE_autoGeneratedTasks select { _x in _sideTypes });
                // the tasks that suit the player's group (its role, or the mission's list for it) are tried first
                private _prefPool = if (isNull _player) then {[]} else {["preferredPool", [group _player, ALIVE_autoGeneratedTasks]] call ALiVE_fnc_playerOrders};
                private _taskType = "";
                if (_prefPool isNotEqualTo []) then {
                    _taskType = [_prefPool, _taskLocation, _taskLocationType, _taskSide, _taskFaction, _tasksCurrent, _notAgain, _taskEnemyFaction] call ALIVE_fnc_taskSelectAutoGeneratedType;
                };
                if (_taskType == "") then {
                    _taskType = [ALIVE_autoGeneratedTasks, _taskLocation, _taskLocationType, _taskSide, _taskFaction, _tasksCurrent, _notAgain, _taskEnemyFaction] call ALIVE_fnc_taskSelectAutoGeneratedType;
                };
                if (_taskType == "" && {_notAgain isNotEqualTo _notAllowed}) then {
                    _taskType = [ALIVE_autoGeneratedTasks, _taskLocation, _taskLocationType, _taskSide, _taskFaction, _tasksCurrent, _notAllowed, _taskEnemyFaction] call ALIVE_fnc_taskSelectAutoGeneratedType;
                };
                if (_taskType == "") exitWith { [_generating, _taskSide, -1] call ALIVE_fnc_hashSet };

                private _task = [_taskID,_requestPlayerID,_taskSide,_taskFaction,_taskType,_taskLocationType,_taskLocation,_taskPlayers,_taskEnemyFaction,_taskCurrent,_taskApplyType];

                // DEBUG -------------------------------------------------------------------------------------
                if (_debug) then {
                    ["----------------------------------------------------------------------------------------"] call ALIVE_fnc_dump;
                    ["Task Handler - Auto generate task for side: %1",_taskSide] call ALiVE_fnc_dump;
                    _task call ALIVE_fnc_inspectArray;
                };
                // DEBUG -------------------------------------------------------------------------------------

                // Flag the auto path so generateTask may re-pick a different task type on
                // a no-target failure -- player-issued orders must keep their requested
                // type. generateTask consumes the flag synchronously; this MUST stay a
                // direct call with no suspension between here and that consume, or the
                // flag could leak into a later player-order generateTask call. (#942)
                [_logic, "autoTaskRetryEligible", true] call ALIVE_fnc_hashSet;
                [_logic, "generateTask", _task] call MAINCLASS;
                [_generating, _taskSide, -1] call ALIVE_fnc_hashSet;
            } else {
                // DEBUG -------------------------------------------------------------------------------------
                if (_debug) then {
                    ["----------------------------------------------------------------------------------------"] call ALIVE_fnc_dump;
                    ["Task Handler - Auto generating tasks for side %1 failed! Tasks available %2! Active tasks %3!",_taskSide, !isnil "ALIVE_autoGeneratedTasks" && {count ALIVE_autoGeneratedTasks > 0}, _countActive] call ALiVE_fnc_dump;
                };
                // DEBUG -------------------------------------------------------------------------------------
            };
        };
    };
    case "generateTask": {
        if (_args isEqualType []) then {
            private _debug = [_logic, "debug", false] call ALIVE_fnc_hashGet;

            private _taskData = _args;

			_taskData params [
					"_taskID",
					"_requestPlayerID",
					"_taskSide",
					"_taskFaction",
					"_taskType",
					"_taskLocationType",
					"_taskLocation",
					"_taskPlayers",
					"_taskEnemyFaction",
					"_taskCurrent",
					"_taskApplyType"
				];

            // An enemy list (#1061) is narrowed to one faction for this task, here as well as in the
            // automatic cycle, so a commander order or a tablet request given the list works too.
            if (_taskEnemyFaction isEqualType "" && {_taskEnemyFaction find "," >= 0}) then {
                private _enemies = (_taskEnemyFaction splitString ", ") select { _x != "" };
                if (_enemies isNotEqualTo []) then { _taskEnemyFaction = selectRandom _enemies; _taskData set [8, _taskEnemyFaction] };
            };

            // _taskPlayers is [_uids, _displayNames]; (_taskPlayers select 0)
            // is the array of UID strings. When the auto-task scheduler is
            // set to "Constant" but no playable units of _taskSide exist
            // at runtime (all spectators / side empty / players left), the
            // UID list is empty - selectRandom returns nil and previously
            // cascaded through getPlayerByUID as "Undefined variable in
            // expression: _player" / "_playeruid".
            //
            // Defensive flow: try the requesting player first, then fall
            // back to a random side player. If NEITHER resolves and the
            // task type is player-anchored (Short / Medium / Long), set
            // _abortNoPlayer to skip the rest of generation - we do NOT
            // want to register a task with an empty / [0,0,0] location
            // (which is what the previous "let it continue" behaviour
            // would have done, producing tasks at the world origin).
            //
            // SQF gotcha: exitWith inside the `if (_taskLocationType...)
            // then {}` block would only exit the then-block, not the case
            // body. So we compute the abort decision as a flag inside the
            // inner block, then exitWith at outer level where it actually
            // exits the case body work.
            // Only the auto-generation path may re-pick a different task type on a
            // no-target failure; player-issued orders (createStrategicTaskForGroup /
            // createGeneratedTaskForGroup) must keep the exact type they requested.
            // Consume the one-shot flag immediately so a mid-call error can never leave
            // it set for the next (player) generateTask call. (#942)
            private _autoGenRetry = [_logic, "autoTaskRetryEligible", false] call ALIVE_fnc_hashGet;
            [_logic, "autoTaskRetryEligible", false] call ALIVE_fnc_hashSet;

            private _abortNoPlayer = false;

            if (_taskLocationType in ["Short", "Medium", "Long"]) then {
                private _player = [_requestPlayerID] call ALIVE_fnc_getPlayerByUID;

                if (isNull _player) then {
                    private _candidateUIDs = _taskPlayers param [0, []];
                    if (count _candidateUIDs > 0) then {
                        _player = [selectRandom _candidateUIDs] call ALIVE_fnc_getPlayerByUID;
                    };
                };

                if (!isNull _player) then {
                    _taskData set [6, position _player];
                } else {
                    _abortNoPlayer = true;
                };
            };

            if (_abortNoPlayer) exitWith {
                // Unconditional diag_log (NOT gated by _debug). Mission-makers
                // need to see WHY their auto-generated tasks aren't appearing
                // even when debug mode is off - this is the most common
                // "tasks silently not generating" cause, and demanding debug
                // mode just to discover it would make the failure invisible
                // to most users. Includes side / taskID / taskType / locType
                // so the cause can be correlated against module config.
                [
                    "ALiVE C2ISTAR generateTask: ABORTED task generation for side '%1' (taskID=%2, type=%3, locType=%4) - no playable units available to anchor the task position. Likely cause: 'Constant' auto-task mode firing while no players on this side are present (all spectators / side empty / players left mid-mission). Task will retry on next auto-generation cycle when players become available.",
                    _taskSide, _taskID, _taskType, _taskLocationType
                ] call ALiVE_fnc_dump;
            };

            private _strategicObjectivePosition = [];
            private _hasStrategicObjectivePosition = false;
            private _strategicReservationKey = [];
            private _hasStrategicReservationKey = false;
            // Captured before anything below can re-pick _taskType, so a failed generation hands
            // the reservation back under the type it was claimed for rather than another one.
            private _reservationTaskType = _taskType;

            if (_taskType in ["CaptureObjective", "MilDefence"]) then {
                private _taskTargets = _taskData param [11, []];

                if (_taskTargets isEqualType [] && {!(_taskTargets isEqualTo [])}) then {
                    private _taskObjective = _taskTargets select 0;
                    private _objectivePosition = [];

                    // The target gives the objective's position only. What a task holds in the
                    // claim store is the key its request carried at index 12 (below) or the key its
                    // own search reports; a key worked out from the target here was never entered
                    // in the store, so handing it back could remove another task's entry. The air
                    // commander's defend-its-HQ order passes its HQ here, with nothing at index 12.
                    switch (typeName _taskObjective) do {
                        case "ARRAY": {
                            _objectivePosition = [_taskObjective, "center", _taskLocation] call ALiVE_fnc_hashGet;
                        };
                        case "OBJECT": {
                            _objectivePosition = position _taskObjective;
                        };
                        case "STRING": {
                            _objectivePosition = _taskLocation;
                        };
                    };

                    if !(_objectivePosition isEqualTo []) then {
                        _strategicObjectivePosition = _objectivePosition;
                        _hasStrategicObjectivePosition = true;
                    };
                };

                // The key the request reserved, carried at index 12 by the commander and the
                // tablet. Release deletes exactly what the request wrote, whatever shape it is.
                // Payloads with no index 12 reserved nothing up front.
                private _carriedReservationKey = _taskData param [12, []];
                private _hasCarriedReservationKey = switch (typeName _carriedReservationKey) do {
                    case "STRING": {_carriedReservationKey != ""};
                    case "ARRAY": {!(_carriedReservationKey isEqualTo [])};
                    default {false};
                };

                if (_hasCarriedReservationKey) then {
                    _strategicReservationKey = _carriedReservationKey;
                    _hasStrategicReservationKey = true;
                };
            };

            // set by ALIVE_fnc_taskKnownEnemy when Tasks Only Against Known Enemy turns a target down
            ALiVE_c2istar_knownFiltered = false;

            // A Task Pin placed in Eden for this type and side is where an automatic task goes first: the nearest pin to
            // the player with no task of that type already on it (within the Maximum Task Distance, when one is set).
            // It is built as a task placed on the map, at that spot, so the Minimum and Maximum Task Distance can't push
            // it off the pin. Only automatic tasks: a player's request, a commander's order and a clean-up after an
            // attack keep their own place (A. Ares on Discord, 24 Oct). Nothing to build at the pin, and the task is
            // built round the player as before.
            private _anchor = +(_taskData select 6);
            private _anchorType = _taskData select 5;
            private _fnc_pin = {
                params ["_type"];
                private _pins = missionNamespace getVariable ["ALiVE_C2_edenTaskPins", []];
                if (!_autoGenRetry || {_pins isEqualTo []} || {!(_anchor isEqualType [])} || {count _anchor < 2}) exitWith { [] };
                private _letter = switch (_taskSide) do { case "WEST": {"w"}; case "EAST": {"e"}; case "GUER": {"i"}; default {"c"} };
                private _want = format ["alive_pin_%1_%2", toLower _type, _letter];
                private _max = missionNamespace getVariable ["ALIVE_taskMaxDistance", 0];
                // where tasks of this type already are ("<id>-<Type>-<Stage>" at 12, read from the end)
                private _taken = ((([_logic, "tasks", ["", [], [], nil]] call ALIVE_fnc_hashGet) select 2) select {
                    private _parts = (_x param [12, ""]) splitString "-";
                    count _parts >= 3 && {(_parts select (count _parts - 2)) == _type}
                }) apply { _x param [3, []] };
                private _spots = (_pins select {
                    private _p = _x select 1;
                    (_x select 0) == _want
                    && {_max <= 0 || {(_p distance2D _anchor) <= _max}}
                    && {(_taken findIf { _x isEqualType [] && {count _x >= 2} && {(_x distance2D _p) < 300} }) < 0}
                }) apply { _x select 1 };
                if (_spots isEqualTo []) exitWith { [] };
                +(([_spots, [], { _x distance2D _anchor }, "ASCEND"] call ALiVE_fnc_SortBy) select 0)
            };
            // Assault Waits For The Commander (#1248, localjedi_ on Discord): an automatic Military Objective Assault goes
            // only to an objective the side's own AI Commander has ordered the capture of, which it does once its recon
            // there is done; the nearest such objective to the player. "attack" is only the commander's plan to take an
            // objective, set long before any recon, and "attacking" starts with the recon: the capture order is the troops'
            // "capture" stage of that attack, given once the recon is done and the intel is in. TACOM also remembers the
            // order on the objective (captureOrdered, cleared by its next recon), so a later wave of the same attack keeps
            // it. With none, it isn't made now, and another type is tried as for a type with no target. Players' requests
            // and commanders' orders are not held.
            // [type] -> [] not held, [0] held with nowhere to go yet, else the objective's centre
            private _fnc_assaultWait = {
                params ["_type"];
                if (!_autoGenRetry || {_type != "MilAssault"} || {!(missionNamespace getVariable ["ALiVE_c2istar_assaultWaitsForCommander", false])}) exitWith { [] };
                private _best = [0];
                private _bestD = 1e10;
                private _from = if (_anchor isEqualType [] && {count _anchor >= 2}) then { _anchor } else { [0,0,0] };
                {
                    if (_x isEqualType [] && {([_x, "side", ""] call ALiVE_fnc_hashGet) == _taskSide}) then {
                        {
                            private _c = [_x, "center", []] call ALiVE_fnc_hashGet;
                            if (([_x, "opcom_state", ""] call ALiVE_fnc_hashGet) == "attacking" && {([_x, "tacom_state", ""] call ALiVE_fnc_hashGet) == "capture" || {[_x, "captureOrdered", false] call ALiVE_fnc_hashGet}} && {!([_x, "deleted", false] call ALiVE_fnc_hashGet)}
                                && {_c isEqualType []} && {count _c >= 2} && {(_c distance2D _from) < _bestD}) then { _best = +_c; _bestD = _c distance2D _from };
                        } forEach ([_x, "objectives", []] call ALiVE_fnc_hashGet);
                    };
                } forEach (missionNamespace getVariable ["OPCOM_instances", []]);
                _best
            };
            private _pinPos = [_taskType] call _fnc_pin;
            private _waitPos = [_taskType] call _fnc_assaultWait;
            if (_waitPos isEqualTo [0]) then { _pinPos = [] };
            if (_pinPos isNotEqualTo []) then {
                _taskData set [5, "Map"];
                _taskData set [6, _pinPos];
                if (_debug) then { ["C2ISTAR - generateTask: %1 task %2 for %3 goes to the Task Pin at %4", _taskType, _taskID, _taskSide, mapGridPosition _pinPos] call ALiVE_fnc_dump };
            };
            if (count _waitPos > 1) then {
                _pinPos = [];
                _taskData set [5, "Map"];
                _taskData set [6, _waitPos];
                ["C2ISTAR - generateTask: Military Objective Assault %1 for %2 goes to the objective at %3, which its commander has ordered taken", _taskID, _taskSide, mapGridPosition _waitPos] call ALiVE_fnc_dump;
            };
            private _taskSet = if (_waitPos isEqualTo [0]) then {
                ["C2ISTAR - generateTask: no Military Objective Assault for %1 yet, its commander hasn't ordered a capture (Assault Waits For The Commander)", _taskSide] call ALiVE_fnc_dump;
                []
            } else { ["init", _taskID, _taskData, [], _debug] call (missionNamespace getVariable [format["ALIVE_fnc_task%1", _taskType],{}]) };
            if (_pinPos isNotEqualTo [] && {isNil "_taskSet" || {!(_taskSet isEqualType [])} || {_taskSet isEqualTo []}}) then {
                ["C2ISTAR - generateTask: nothing to build for %1 task %2 at the Task Pin at %3, so it is built round the player", _taskType, _taskID, mapGridPosition _pinPos] call ALiVE_fnc_dump;
                _taskData set [5, _anchorType];
                _taskData set [6, +_anchor];
                _taskSet = ["init", _taskID, _taskData, [], _debug] call (missionNamespace getVariable [format["ALIVE_fnc_task%1", _taskType],{}]);
            };

            // If the selected type couldn't find a target on this map (init returns []),
            // exclude it and try another configured type within the SAME cycle instead of
            // wasting the cycle. Scoped to the auto-generation path via _autoGenRetry, and
            // capped so a total dry spell can't walk the whole pool (running heavy inits +
            // spamming the RPT) every cycle -- the per-side backoff in the else branch below
            // still defers the next attempt and ultimately covers a no-type-generates run. (#942)
            private _genOK = !isNil "_taskSet" && {_taskSet isEqualType []} && {!(_taskSet isEqualTo [])};
            if (!_genOK && _autoGenRetry) then {
                private _excludedTypes = [_taskType];
                // The retry keeps to the group's own task types too (#549).
                private _requester = [_requestPlayerID] call ALIVE_fnc_getPlayerByUID;
                private _allowed = if (isNull _requester) then {[]} else {((group _requester) getVariable ["ALiVE_taskTypes", []]) apply { toLower _x }};
                if (_allowed isNotEqualTo []) then { _excludedTypes append (ALIVE_autoGeneratedTasks select { !((toLower _x) in _allowed) }) };
                private _retryTasksCurrent = ([_logic, "tasks", ["", [], [], nil]] call ALIVE_fnc_hashGet) select 2;
                // held by Assault Waits For The Commander with nowhere to go: not tried again this cycle
                if ((["MilAssault"] call _fnc_assaultWait) isEqualTo [0]) then { _excludedTypes pushBackUnique "MilAssault" };
                private _retriesLeft = 4;
                while {!_genOK && _retriesLeft > 0} do {
                    _retriesLeft = _retriesLeft - 1;
                    private _retryType = [ALIVE_autoGeneratedTasks, _taskLocation, _taskLocationType, _taskSide, _taskFaction, _retryTasksCurrent, _excludedTypes, _taskEnemyFaction] call ALIVE_fnc_taskSelectAutoGeneratedType;
                    if (_retryType == "") exitWith {};
                    _taskType = _retryType;
                    _taskData set [4, _taskType];
                    private _retryPin = [_taskType] call _fnc_pin;
                    private _retryWait = [_taskType] call _fnc_assaultWait;
                    if (count _retryWait > 1) then { _retryPin = _retryWait };
                    _taskData set [5, [_anchorType, "Map"] select (_retryPin isNotEqualTo [])];
                    _taskData set [6, [+_anchor, _retryPin] select (_retryPin isNotEqualTo [])];
                    _taskSet = ["init", _taskID, _taskData, [], _debug] call (missionNamespace getVariable [format["ALIVE_fnc_task%1", _taskType],{}]);
                    _genOK = !isNil "_taskSet" && {_taskSet isEqualType []} && {!(_taskSet isEqualTo [])};
                    if (!_genOK) then { _excludedTypes pushBack _taskType; };
                };
            };

            if (!isNil "_taskSet" && {_taskSet isEqualType [] && !(_taskSet isEqualTo [])}) then {
                // Generation succeeded -- reset this side's Constant-mode retry
                // backoff so the next dry spell starts from the 10s base again.
                private _retryDelays = [_logic, "autoGenRetryDelay", []] call ALIVE_fnc_hashGet;
                if !(_retryDelays isEqualTo []) then { [_retryDelays, _taskSide, 10] call ALIVE_fnc_hashSet; };
				private _managedTaskParams = [_logic, "managedTaskParams"] call ALIVE_fnc_hashGet;

				if !(_taskID in (_managedTaskParams select 1)) then {
					[_managedTaskParams, _taskID, _taskSet select 1] call ALIVE_fnc_hashSet;
				};

                if (_taskID in (_managedTaskParams select 1)) then {
                    private _taskParams = [_managedTaskParams, _taskID] call ALiVE_fnc_hashGet;

                    if (_hasStrategicObjectivePosition) then {
                        [_taskParams, "strategicObjectivePosition", _strategicObjectivePosition] call ALiVE_fnc_hashSet;
                    };

                    // A capture or defence task reports the objective it was actually built on,
                    // which is not always the one its request reserved: the task runs its own
                    // search and passes over anything another task holds. Claim what it was built
                    // on, so no other route sends players there while it runs, and hand back a
                    // reserved key it did not use. Every route arrives here, the automatic ones
                    // included, which until now claimed nothing at all.
                    private _builtKey = [_taskParams, "strategicReservationKey", []] call ALiVE_fnc_hashGet;
                    private _builtType = [_taskParams, "strategicReservationType", ""] call ALiVE_fnc_hashGet;
                    private _hasBuiltKey = _builtType != "" && {switch (typeName _builtKey) do {
                        case "STRING": {_builtKey != ""};
                        case "ARRAY": {!(_builtKey isEqualTo [])};
                        default {false};
                    }};

                    if (_hasBuiltKey) then {
                        if (isNil QGVAR(playerRequests)) then {
                            GVAR(playerRequests) = [] call ALiVE_fnc_hashCreate;
                        };

                        if (_hasStrategicReservationKey && {!(_strategicReservationKey isEqualTo _builtKey)}) then {
                            private _heldReserved = [GVAR(playerRequests), _reservationTaskType, []] call ALiVE_fnc_hashGet;
                            private _reservedIndex = _heldReserved find _strategicReservationKey;

                            if (_reservedIndex > -1) then {
                                _heldReserved deleteAt _reservedIndex;
                                [GVAR(playerRequests), _reservationTaskType, _heldReserved] call ALiVE_fnc_hashSet;
                            };
                        };

                        // One entry per task holding a place, so two tasks on one place (the air
                        // commander's defend-its-HQ order, or a defence task put down beside a held
                        // objective) keep it held until the last of them ends; each end removes one.
                        // A key the request carried is in the list already, entered by the request.
                        private _heldBuilt = [GVAR(playerRequests), _builtType, []] call ALiVE_fnc_hashGet;
                        if !(_hasStrategicReservationKey && {_strategicReservationKey isEqualTo _builtKey}) then {
                            _heldBuilt pushBack _builtKey;
                        };
                        [GVAR(playerRequests), _builtType, _heldBuilt] call ALiVE_fnc_hashSet;

                        // DIAG-STRIP: which key each task took and what its request had reserved.
                        // A claim with no matching release line is a leak.
                        // Gate: ALiVE_c2istar_taskDiag = true.
                        if (!isNil "ALiVE_c2istar_taskDiag" && {ALiVE_c2istar_taskDiag}) then {
                            ["[C2ISTAR CLAIM DIAG] claim id=%1 type=%2 key=%3 reserved=%4 held=%5", _taskID, _builtType, _builtKey, [[], _strategicReservationKey] select _hasStrategicReservationKey, count _heldBuilt] call ALiVE_fnc_dump;
                        };
                    } else {
                        if (_hasStrategicReservationKey) then {
                            [_taskParams, "strategicReservationKey", _strategicReservationKey] call ALiVE_fnc_hashSet;
                        };
                    };

                    [_managedTaskParams, _taskID, _taskParams] call ALiVE_fnc_hashSet;

                    if (missionNamespace getVariable ["ALIVE_civicDebugIntel", false]) then {
                        private _taskTypeKey = [_taskParams, "taskType", _taskType] call ALiVE_fnc_hashGet;
                        private _heartsAndMindsTasks = ["AidDelivery", "SupplyConvoy", "MeetLocalLeader", "VIPEscort", "SecureCommunityEvent", "RepairCriticalService", "MedicalOutreach", "CheckpointPartnership", "InformantExfiltration", "MarketReopening"];

                        if (_taskTypeKey in _heartsAndMindsTasks) then {
                            private _debugPosition = _taskLocation;
                            if (count (_taskSet select 0) > 0) then {
                                _debugPosition = ((_taskSet select 0) select 0) param [3, _taskLocation, [[]]];
                            };

                            private _clusterID = [_taskParams, "clusterID", ""] call ALiVE_fnc_hashGet;
                            private _taskPositionForDebug = [_taskParams, "supportEffectPosition", _debugPosition] call ALiVE_fnc_hashGet;
                            private _debugDescription = [_clusterID, _taskSide, _taskPositionForDebug] call ALIVE_fnc_taskGetCivicDebugDescription;

                            if !(_debugDescription isEqualTo "") then {
                                {
                                    _x set [6, format ["%1\n\n%2", _x select 6, _debugDescription]];
                                } forEach (_taskSet select 0);
                            };
                        };
                    };
                };

				{
					[_logic, "registerTask", _x] call MAINCLASS;
					[_logic, "updateTaskState", _x] call MAINCLASS;
				} forEach (_taskSet select 0);
            } else {
                // Generation produced nothing, so give the reservation back. Without this the
                // objective stayed claimed with no task in existence to ever release it, and
                // every later request for it was refused. Payloads that reserved nothing arrive
                // here with no key at all. The commander and the tablet both carry their key at
                // index 12, so this is the one place a failed order hands it back.
                if (_hasStrategicReservationKey && {!isNil QGVAR(playerRequests)}) then {
                    private _heldTargets = [GVAR(playerRequests), _reservationTaskType, []] call ALiVE_fnc_hashGet;
                    private _heldIndex = _heldTargets find _strategicReservationKey;

                    if (_heldIndex > -1) then {
                        _heldTargets deleteAt _heldIndex;
                        [GVAR(playerRequests), _reservationTaskType, _heldTargets] call ALiVE_fnc_hashSet;
                    };
                };

                // An AI Commander's task that could not be built said nothing, so its capture pause looked as if the
                // task had never been asked for (#1120 RPT): one line, debug or not
                if (_requestPlayerID isEqualTo "OPCOM") then {
                    ["C2ISTAR - generateTask: the AI Commander's %1 task %2 for %3 could not be built at %4, nothing suitable there", _taskType, _taskID, _taskSide, if (_taskLocation isEqualType [] && {count _taskLocation >= 2}) then { mapGridPosition _taskLocation } else { "?" }] call ALiVE_fnc_dump;
                };

                // A player asked for a task against enemy kit and Tasks Only Against Known Enemy turned its target
                // down: say so, rather than leave them waiting (ALIVE_fnc_taskKnownEnemy). Not for the automatic
                // tasks or Player Orders, which go on to pick another kind
                if (!_autoGenRetry && {missionNamespace getVariable ["ALiVE_c2istar_knownFiltered", false]}
                    && {_taskID find "OPORD_AUTO_" != 0}) then {
                    private _asker = [_requestPlayerID] call ALIVE_fnc_getPlayerByUID;
                    if (!isNull _asker) then { [localize "STR_ALIVE_C2ISTAR_NOTHING_KNOWN"] remoteExecCall ["systemChat", _asker] };
                };

                private _autoGenerateSides = [_logic, "autoGenerateSides"] call ALIVE_fnc_hashGet;
                private _sideAutoGeneration = [_autoGenerateSides, _taskSide] call ALIVE_fnc_hashGet;

                if (_sideAutoGeneration select 0 == "Constant") then {
                    // Defer the retry via CBA_fnc_waitAndExecute (this handler is
                    // called unscheduled when a task init returns empty, so a direct
                    // suspend would throw). Back the retry off rather than hammering a
                    // fixed 10s: an enabled auto-task type that can never generate
                    // (e.g. Insurgency Patrol with no insurgency targets on the map)
                    // used to churn and spam the RPT every 10s for the whole mission.
                    // Exponential backoff per side (10s base, doubling, capped 120s);
                    // reset to base on the next successful generation.
                    private _retryDelays = [_logic, "autoGenRetryDelay", []] call ALIVE_fnc_hashGet;
                    if (_retryDelays isEqualTo []) then {
                        _retryDelays = [] call ALIVE_fnc_hashCreate;
                        [_logic, "autoGenRetryDelay", _retryDelays] call ALIVE_fnc_hashSet;
                    };
                    private _delay = [_retryDelays, _taskSide, 10] call ALIVE_fnc_hashGet;
                    [_retryDelays, _taskSide, (_delay * 2) min 120] call ALIVE_fnc_hashSet;

                    private _generate = [format ["%1_%2", _taskSide, time + 1], _requestPlayerID, _taskSide, _taskFaction, _taskEnemyFaction, _sideAutoGeneration select 0];

                    if (_debug) then { ["Task Handler - %1 Constant auto-task generated nothing; retrying in %2s", _taskSide, _delay] call ALiVE_fnc_dump; };
                    [{
                        params ["_logic", "_generate"];
                        [_logic, "autoGenerateTasks", _generate] call ALIVE_fnc_taskHandler;
                    }, [_logic, _generate], _delay] call CBA_fnc_waitAndExecute;
                };
            };
        };
    };
    case "syncTasks": {
        if (_args isEqualType []) then {
            [_logic, _args] spawn {
				params ["_logic", "_eventData"];

				private _debug = [_logic, "debug", false] call ALIVE_fnc_hashGet;
				_eventData params ["_playerID", "_groupID"];

                private _player = [_playerID] call ALIVE_fnc_getPlayerByUID;
                _groupID = [_groupID, " ", "_"] call CBA_fnc_replace;

                waitUntil {
                    sleep 1;
                    ((str(side group _player)) != "UNKNOWN")
                };

                // A group that opted out of automatic orders before the save stays out, when one
                // of the players who opted it out is back in a group of that name.
                private _optOutUIDs = if (isNil "ALIVE_C2ISTAR_optOutGroups") then { [] } else { [ALIVE_C2ISTAR_optOutGroups, _groupID, []] call ALIVE_fnc_hashGet };
                if (_optOutUIDs isEqualType [] && {_playerID in _optOutUIDs}) then {
                    (group _player) setVariable [QGVAR(playerOrdersOptOut), true, true];
                };
                // and the role the group told HQ it has
                ["restoreGroupRole", [group _player, _playerID]] call ALiVE_fnc_playerOrders;

                private _playerSide = side (group _player);
                _playerSide = [_playerSide] call ALIVE_fnc_sideObjectToNumber;
                _playerSide = [_playerSide] call ALIVE_fnc_sideNumberToText;

                private _playerTasks = [_logic, "getTasksByPlayer", _playerID] call MAINCLASS;
                private _groupTasks = [_logic, "getTasksByGroup", _groupID] call MAINCLASS;
                private _sideTasks = [_logic, "getTasksBySide", _playerSide] call MAINCLASS;

                // DEBUG -------------------------------------------------------------------------------------
                if (_debug) then {
                    ["----------------------------------------------------------------------------------------"] call ALIVE_fnc_dump;
                    ["Task Handler - Sync Connecting Player: %1 %2 %3 %4",_playerID,_groupID,_player,_playerSide] call ALiVE_fnc_dump;
                };
                // DEBUG -------------------------------------------------------------------------------------

                private _dispatchTasks = [];
                private _dispatchIDs = [];

                if (!isNil "_sideTasks") then {
					{
						private _taskID = _x select 0;
						private _applyType = _x select 9;

						if (_applyType == "Side") then {
							_dispatchTasks pushback _x;
							_dispatchIDs pushback _taskID;

							// A player who joins after a side task was made is sent it, and now goes on its list
							// of players too. A step looks for that list's players at its spot, and a cancel or
							// an ending reaches only them, so he could stand on an FRV with nothing happening,
							// and kept a cancelled task on his map (#1113). Each step is a side task of its own.
							private _stored = [_logic, "getTask", _taskID] call MAINCLASS;
							if (!isNil "_stored" && {_stored isEqualType []}) then {
								private _listed = _stored select 7;
								if (_listed isEqualType [] && {count _listed >= 2} && {!(_playerID in (_listed select 0))}) then {
									(_listed select 0) pushBack _playerID;
									(_listed select 1) pushBack (name _player);
									private _tasksByPlayer = [_logic, "tasksByPlayer"] call ALIVE_fnc_hashGet;
									if !(_playerID in (_tasksByPlayer select 1)) then {
										[_tasksByPlayer, _playerID, [] call ALIVE_fnc_hashCreate] call ALIVE_fnc_hashSet;
									};
									private _byPlayer = [_tasksByPlayer, _playerID] call ALIVE_fnc_hashGet;
									[_byPlayer, _taskID, _taskID] call ALIVE_fnc_hashSet;
									[_tasksByPlayer, _playerID, _byPlayer] call ALIVE_fnc_hashSet;
								};
							};

							// DEBUG -------------------------------------------------------------------------------------
							if (_debug) then {
								["Task Handler - Sync Side Task: %1",_x] call ALiVE_fnc_dump;
							};
							// DEBUG -------------------------------------------------------------------------------------
						};
					} forEach _sideTasks;
                };

                if (!isNil "_playerTasks") then {
					{
						_x params ["_taskID", "", "_taskSide"];

						if (_playerSide == _taskSide) then {
							if !(_taskID in _dispatchIDs) then {
								_dispatchTasks pushback _x;
								_dispatchIDs pushback _taskID;

								// DEBUG -------------------------------------------------------------------------------------
								if (_debug) then {
									["Task Handler - Sync Player Task: %1",_x] call ALiVE_fnc_dump;
								};
								// DEBUG -------------------------------------------------------------------------------------
							};
						};
					} forEach _playerTasks;
                };

                if (!isNil "_groupTasks") then {
					{
						_x params ["_taskID"];

						if !(_taskID in _dispatchIDs) then {
							_dispatchTasks pushback _x;
							_dispatchIDs pushback _taskID;

							// DEBUG -------------------------------------------------------------------------------------
							if (_debug) then {
								["Task Handler - Sync Group Task: %1",_x] call ALiVE_fnc_dump;
							};
							// DEBUG -------------------------------------------------------------------------------------
						};
					} forEach _groupTasks;
                };

                if (count _dispatchTasks > 0) then {
                    // dispatch tasks to player
                    // create the top level parent tasks first

                    private _parentTasks = [];
                    {
						_x params [
								"_taskID",
								"_requestPlayerID",
								"",
								"_position",
								"",
								"_title",
								"_description",
								"",
								"_state",
								"",
								"_current",
								"_parent",
								"_source"
							];

                        if (_parent == "None") then {
                            private _event = ["TASK_CREATE", _taskID, _requestPlayerID, _position, _title, _description, _state, _current, _parent, _source];

                            if !(isNull _player) then {
                                if ((isServer && isMultiplayer) || isDedicated) then {
                                    _event remoteExec ["ALIVE_fnc_taskHandlerEventToClient", _player];
                                } else {
                                    _event call ALIVE_fnc_taskHandlerEventToClient;
                                };
                            };

                            _parentTasks pushback _taskID;
                            _dispatchTasks set [_forEachIndex, "DELETE"];
                        };
                    } forEach _dispatchTasks;

                    _dispatchTasks = _dispatchTasks - ["DELETE"];

                    /*
                    ["DISPATCHED TOP LEVEL TASKS"] call ALIVE_fnc_dump;
                    _parentTasks call ALIVE_fnc_inspectArray;
                    _dispatchTasks call ALIVE_fnc_inspectArray;
                    */

                    uiSleep 4;

                    {
                        _x params [
								"_taskID",
								"_requestPlayerID",
								"",
								"_position",
								"",
								"_title",
								"_description",
								"",
								"_state",
								"",
								"_current",
								"_parent",
								"_source"
							];

                        if (_parent in _parentTasks) then {
                            private _event = ["TASK_CREATE", _taskID, _requestPlayerID, _position, _title, _description, _state, _current, _parent, _source];

                            if !(isNull _player) then {
                                if ((isServer && isMultiplayer) || isDedicated) then {
                                    _event remoteExec ["ALIVE_fnc_taskHandlerEventToClient",_player];
                                } else {
                                    _event call ALIVE_fnc_taskHandlerEventToClient;
                                };
                            };

                            _parentTasks pushback _taskID;
                            _dispatchTasks set [_forEachIndex, "DELETE"];

                        };

                    } forEach _dispatchTasks;

                    _dispatchTasks = _dispatchTasks - ["DELETE"];

                    /*
                    ["DISPATCHED SUB LEVEL TASKS"] call ALIVE_fnc_dump;
                    _parentTasks call ALIVE_fnc_inspectArray;
                    _dispatchTasks call ALIVE_fnc_inspectArray;
                    */

                    uiSleep 4;

                    {
                        private _task = _x;

                        if (_task != 'DELETE') then {
							_task params [
								"_taskID",
								"_requestPlayerID",
								"",
								"_position",
								"",
								"_title",
								"_description",
								"",
								"_state",
								"",
								"_current",
								"_parent",
								"_source"
							];

                            if !(_parent in _parentTasks) then {
                                {
									_x params [
											"_fTaskID",
											"_fRequestPlayerID",
											"",
											"_fPosition",
											"",
											"_fTitle",
											"_fDescription",
											"",
											"_fState",
											"",
											"_fCurrent",
											"_fParent",
											"_fSource"
										];

                                    if (_fTaskID == _parent) exitWith {
                                        private _fEvent = ["TASK_CREATE", _fTaskID, _fRequestPlayerID, _fPosition, _fTitle, _fDescription, _fState, _fCurrent, _fParent, _fSource];

                                        if !(isNull _player) then {
                                            if ((isServer && isMultiplayer) || isDedicated) then {
                                                _fEvent remoteExec ["ALIVE_fnc_taskHandlerEventToClient", _player];
                                            } else {
                                                _fEvent call ALIVE_fnc_taskHandlerEventToClient;
                                            };
                                        };

                                        _parentTasks pushback _taskID;
                                        _dispatchTasks set [_forEachIndex, "DELETE"];
                                    };
                                } forEach _dispatchTasks;
                            } else {
                                private _event = ["TASK_CREATE", _taskID, _requestPlayerID, _position, _title, _description, _state, _current, _parent, _source];

                                if !(isNull _player) then {
                                    if ((isServer && isMultiplayer) || isDedicated) then {
                                        _event remoteExec ["ALIVE_fnc_taskHandlerEventToClient", _player];
                                    } else {
                                        _event call ALIVE_fnc_taskHandlerEventToClient;
                                    };
                                };
                            };
                        };
                    } forEach _dispatchTasks;

                    _dispatchTasks = _dispatchTasks - ["DELETE"];

                    /*
                    ["DISPATCHED REMAINING TASKS"] call ALIVE_fnc_dump;
                    _parentTasks call ALIVE_fnc_inspectArray;
                    _dispatchTasks call ALIVE_fnc_inspectArray;
                    */
                };
            };
        };
    };
    case "registerTask": {
        if (_args isEqualType []) then {
            private _task = _args;
			_task params [
					"_taskID",
					"",
					"_taskSide",
					"",
					"",
					"",
					"",
					"_taskPlayers",
					"",
					"_taskApplyType",
					"_taskCurrent",
					"",
					"_taskSource"
				];

            _taskPlayers = _taskPlayers select 0;

            // Two of a side's tasks with the same title can't be told apart in the task list (Will501: three
            // tasks round one town all read "Reconnoitre Polovinka"). The place name now carries the direction
            // from the town, and where two still match, the later one is given its grid. A task's own stages
            // share a family with it and are left alone.
            private _title = _task param [5, ""];
            if (_title isEqualType "" && {_title != ""} && {_taskSide isEqualType ""}) then {
                private _parent = _task param [11, "None"];
                private _family = if (_parent isEqualTo "None") then { _taskID } else { _parent };
                private _clash = ([_logic, "getTasksBySide", _taskSide] call MAINCLASS) findIf {
                    _x isEqualType [] && {count _x > 11} && {(_x select 0) != _taskID} && {(_x select 5) isEqualTo _title}
                        && {(if ((_x select 11) isEqualTo "None") then { _x select 0 } else { _x select 11 }) != _family}
                };
                if (_clash >= 0) then {
                    _task set [5, format ["%1 (grid %2)", _title, mapGridPosition (_task select 3)]];
                };
            };

            // A side task goes to everyone on that side who is still taking tasks they
            // did not ask for.
            //
            // The opt-out is read here rather than in each place that raises a task,
            // because this runs after all of them and used to replace whatever they
            // passed with the plain side list, undoing any filtering they had done. So a
            // group that had asked to be left alone was handed rescues, air taskings,
            // counter battery and convoy protection regardless of what the raiser
            // intended. Reading it once here covers every one of them, and anything
            // added later.
            //
            // Falls back to the plain list if the filter cannot answer, so a task is
            // never sent to nobody by accident.
            if (_taskApplyType == "Side") then {
                // Only the server can answer who has opted out. An empty answer from it
                // means everyone on the side has, which is a real result and is left to
                // stand. Anywhere else the question cannot be asked at all, so fall back
                // rather than read silence as a no.
                private _sidePlayers = [];
                if (isServer) then {
                    _sidePlayers = ["getAutoOrderSidePlayers", [_taskSide]] call ALiVE_fnc_playerOrders;
                };

                if (isNil "_sidePlayers" || {!(_sidePlayers isEqualType [])} || {count _sidePlayers < 2}) then {
                    private _everyone = [_taskSide] call ALiVE_fnc_getPlayersDataSource;
                    _sidePlayers = [_everyone select 1, _everyone select 0];
                };

                _task set [7, _sidePlayers];
                _taskPlayers = _sidePlayers select 0;
            };

            // if the task is set to group application
            // replace the current player list with all
            // players from the groups
            if (_taskApplyType == "Group") then {
                private _groupPlayerOptions = [];
                private _groupPlayerValues = [];

                {
                    ([_x] call ALiVE_fnc_getPlayersInGroupDataSource) params ["_currentGroupPlayerOptions", "_currentGroupPlayerValues"];

                    {
                        if !(_x in _groupPlayerOptions) then {
                            _groupPlayerOptions pushBack _x;
                        };
                    } forEach _currentGroupPlayerOptions;

                    {
                        if !(_x in _groupPlayerValues) then {
                            _groupPlayerValues pushBack _x;
                        };
                    } forEach _currentGroupPlayerValues;
                } forEach _taskPlayers;

                _task set [7, [_groupPlayerValues, _groupPlayerOptions]];
                _taskPlayers = _groupPlayerValues;

            };

            // store in main tasks hash
            private _tasks = [_logic, "tasks"] call ALIVE_fnc_hashGet;
            [_tasks, _taskID, _task] call ALIVE_fnc_hashSet;

            // store in tasks by side hash
            private _tasksBySide = [_logic, "tasksBySide"] call ALIVE_fnc_hashGet;
            private _sideTasks = [_tasksBySide, _taskSide] call ALIVE_fnc_hashGet;
            [_sideTasks, _taskID, _taskID] call ALIVE_fnc_hashSet;

            if (isNil "ALiVE_c2istar_taskLoading") then { [_task, "Created"] call _fnc_feedTask };

            // store in tasks by player hash
            private _tasksByPlayer = [_logic, "tasksByPlayer"] call ALIVE_fnc_hashGet;

            // prepare tasks to dispatch
            private _tasksToDispatch = [_logic, "tasksToDispatch"] call ALIVE_fnc_hashGet;
            private _createTasks = [_tasksToDispatch, "create"] call ALIVE_fnc_hashGet;

            // if the task is set to current
            // store it in the active task array
            // remove any tasks for this side that are active
            if (_taskCurrent == "Y") then {
                private _activeTasks = [_logic, "activeTasks"] call ALIVE_fnc_hashGet;

                /*
                private _activeTasksToRemove = [];
                {
                    private _activeTaskID = _x;
                    if (_activeTaskID in (_sideTasks select 1)) then {
                        _activeTasksToRemove pushback _activeTaskID;
                    }
                } forEach (_activeTasks select 2);

                {
                    [_activeTasks, _x] call ALIVE_fnc_hashRem;
                    private _activeTask = [_logic, "getTask", _x] call MAINCLASS;
                    _activeTask set [10, "N"];
                } forEach _activeTasksToRemove;
                */

                [_activeTasks, _taskID, _taskID] call ALIVE_fnc_hashSet;

                // the task source is not player created
                // it must be a managed task
                // start management if not already started
                // and add the task to the management queue
                if (_taskSource != "PLAYER") then {
                    private _managedTasks = [_logic, "managedTasks"] call ALIVE_fnc_hashGet;
                    [_managedTasks, _taskID, _taskID] call ALIVE_fnc_hashSet;

                    [_logic, "ensureManagement"] call MAINCLASS;
                };
            };

            {
                private _player = _x;

				private _playerTasks = nil;
                if (_player in (_tasksByPlayer select 1)) then {
                    _playerTasks = [_tasksByPlayer, _player] call ALIVE_fnc_hashGet;
                } else {
                    [_tasksByPlayer, _player, [] call ALIVE_fnc_hashCreate] call ALIVE_fnc_hashSet;
                    _playerTasks = [_tasksByPlayer, _player] call ALIVE_fnc_hashGet;
                };

                // prepare task for dispatch to this player
                [_createTasks, _player, _task] call ALIVE_fnc_hashSet;

                // store the task by player
                [_playerTasks, _taskID, _taskID] call ALIVE_fnc_hashSet;
                [_tasksByPlayer, _player, _playerTasks] call ALIVE_fnc_hashSet;
            } forEach _taskPlayers;

            // store in tasks by group hash
            if (_taskApplyType == "Group") then {
                private _tasksByGroup = [_logic, "tasksByGroup"] call ALIVE_fnc_hashGet;

                {
                    private _player = [_x] call ALIVE_fnc_getPlayerByUID;

                    if !(isNull _player) then {
                        private _group = group _player;
                        _group = [format["%1", _group], " ", "_"] call CBA_fnc_replace;

						private _groupTasks = nil;
                        if (_group in (_tasksByGroup select 1)) then {
                            _groupTasks = [_tasksByGroup, _group] call ALIVE_fnc_hashGet;
                        } else {
                            [_tasksByGroup, _group, [] call ALIVE_fnc_hashCreate] call ALIVE_fnc_hashSet;
                            _groupTasks = [_tasksByGroup, _group] call ALIVE_fnc_hashGet;
                        };

                        [_groupTasks, _taskID, _taskID] call ALIVE_fnc_hashSet;
                        [_tasksByGroup, _group, _groupTasks] call ALIVE_fnc_hashSet;
                    };
                } forEach _taskPlayers;
            };
        };
    };
    case "updateTask": {
        if (_args isEqualType []) then {
            private _updatedTask = _args;
			_updatedTask params [
					"_taskID",
					"",
					"_taskSide",
					"",
					"",
					"",
					"",
					"_updatedTaskPlayers",
					"_taskState",
					"_taskApplyType",
					"_taskCurrent",
					"",
					"_taskSource"
				];

            _updatedTaskPlayers = _updatedTaskPlayers select 0;

            // a task given its grid when it was registered keeps it through updates sent with its first title
            private _was = [_logic, "getTask", _taskID] call MAINCLASS;
            if (!isNil "_was" && {_was isEqualType []} && {count _was > 5} && {(_updatedTask select 5) isEqualType ""}) then {
                if (((_was select 5) find ((_updatedTask select 5) + " (grid ")) == 0) then { _updatedTask set [5, _was select 5] };
            };

            // Central release of task-bound profile locks on terminal state
            // transitions. Task types (DestroyInfantry / DestroyVehicles)
            // call taskLockProfiles on init to flag their targets as busy
            // so OPCOM's TACOM reassignment skips them. Each task type's
            // success branch also calls taskReleaseTaskLocks, but the
            // player-cancel / timeout-fail / scripted-cancel paths exit
            // without that release — so a manually canceled or failed
            // destroy task would leave its OPFOR targets permanently
            // busy. This hook catches every terminal state regardless of
            // which path closed the task. taskReleaseTaskLocks is
            // idempotent so the per-task-type success-path call + this
            // central call don't conflict.
            if (_taskState in ["Succeeded", "Failed", "Canceled"]) then {
                [_taskID] call ALIVE_fnc_taskReleaseTaskLocks;
                // and a group sent in because the task ran long (#692): a cancelled task
                // never reaches TASK_DELETE, which left that group held for good
                [_taskID + "_takeover"] call ALIVE_fnc_taskReleaseTaskLocks;
                if (!isNil "ALiVE_c2istar_taskTakeover") then { ALiVE_c2istar_taskTakeover deleteAt _taskID };
            };

            private _task = [_logic, "getTask", _taskID] call MAINCLASS;
            // once per task: the stored task can already carry the new state when it is changed in place
            if (_taskState in ["Succeeded", "Failed", "Canceled"]) then {
                if (isNil "ALiVE_c2istar_taskFed") then { ALiVE_c2istar_taskFed = createHashMap };
                if ((ALiVE_c2istar_taskFed getOrDefault [_taskID, ""]) != _taskState) then {
                    ALiVE_c2istar_taskFed set [_taskID, _taskState];
                    [_updatedTask, _taskState] call _fnc_feedTask;
                };
            };
            private _previousTaskPlayers = _task select 7 select 0;
            private _previousTaskApplyType = _task select 9;
            private _previousTaskCurrent = _task select 10;

            // prepare tasks to dispatch
            private _tasksToDispatch = [_logic, "tasksToDispatch"] call ALIVE_fnc_hashGet;;
            private _createTasks = [_tasksToDispatch, "create"] call ALIVE_fnc_hashGet;
            private _updateTasks = [_tasksToDispatch, "update"] call ALIVE_fnc_hashGet;
            private _deleteTasks = [_tasksToDispatch, "delete"] call ALIVE_fnc_hashGet;

            // A side task goes to everyone on that side who is still taking tasks they
            // did not ask for.
            //
            // The opt-out is read here rather than in each place that raises a task,
            // because this runs after all of them and used to replace whatever they
            // passed with the plain side list, undoing any filtering they had done. So a
            // group that had asked to be left alone was handed rescues, air taskings,
            // counter battery and convoy protection regardless of what the raiser
            // intended. Reading it once here covers every one of them, and anything
            // added later.
            //
            // Falls back to the plain list if the filter cannot answer, so a task is
            // never sent to nobody by accident.
            if (_taskApplyType == "Side") then {
                // Only the server can answer who has opted out. An empty answer from it
                // means everyone on the side has, which is a real result and is left to
                // stand. Anywhere else the question cannot be asked at all, so fall back
                // rather than read silence as a no.
                private _sidePlayers = [];
                if (isServer) then {
                    _sidePlayers = ["getAutoOrderSidePlayers", [_taskSide]] call ALiVE_fnc_playerOrders;
                };

                if (isNil "_sidePlayers" || {!(_sidePlayers isEqualType [])} || {count _sidePlayers < 2}) then {
                    private _everyone = [_taskSide] call ALiVE_fnc_getPlayersDataSource;
                    _sidePlayers = [_everyone select 1, _everyone select 0];
                };

                _updatedTask set [7, _sidePlayers];
                _updatedTaskPlayers = _sidePlayers select 0;
            };

            // if the task is set to group application
            // replace the current player list with all
            // players from the groups
            if (_taskApplyType == "Group") then {
                private _groupPlayerOptions = [];
                private _groupPlayerValues = [];

                {
                    ([_x] call ALiVE_fnc_getPlayersInGroupDataSource) params ["_currentGroupPlayerOptions", "_currentGroupPlayerValues"];

                    {
                        if !(_x in _groupPlayerOptions) then {
                            _groupPlayerOptions pushback _x;
                        };
                    } forEach _currentGroupPlayerOptions;

                    {
                        if !(_x in _groupPlayerValues) then {
                            _groupPlayerValues pushback _x;
                        };
                    } forEach _currentGroupPlayerValues;
                } forEach _updatedTaskPlayers;

                _updatedTask set [7, [_groupPlayerValues, _groupPlayerOptions]];
                _updatedTaskPlayers = _groupPlayerValues;
            };

            // if the task is set to current
            // store it in the active task array
            // remove any other tasks for this side that are active
            if (_taskCurrent == "Y" || _taskState == "Assigned") then {
                private _activeTasks = [_logic, "activeTasks"] call ALIVE_fnc_hashGet;

                /*
                private _tasksBySide = [_logic, "tasksBySide"] call ALIVE_fnc_hashGet;
                _activeTasks = [_logic,"activeTasks"] call ALIVE_fnc_hashGet;
                private _activeTasksToRemove = [];
                {
                    private _activeTaskID = _x;
                    if (_activeTaskID in (_sideTasks select 1)) then {
                        _activeTasksToRemove pushback _activeTaskID;
                    }
                } forEach (_activeTasks select 1);

                [_activeTasksToRemove] call ALIVE_fnc_inspectArray;

                {
                    [_activeTasks,_x] call ALIVE_fnc_hashRem;
                    private _activeTask = [_logic, "getTask", _x] call MAINCLASS;
                    _activeTask set [10, "N"];
                } forEach _activeTasksToRemove;
                */

                [_activeTasks, _taskID, _taskID] call ALIVE_fnc_hashSet;

                // the task source is not player created
                // it must be a managed task
                // start management if not already started
                // and add the task to the management queue
                if (_taskSource != "PLAYER") then {
                    private _managedTasks = [_logic, "managedTasks"] call ALIVE_fnc_hashGet;
                    [_managedTasks, _taskID, _taskID] call ALIVE_fnc_hashSet;

                    [_logic, "ensureManagement"] call MAINCLASS;
                };
            };

            // if the task was previously current and
            // is now not current remove from the active tasks array
            if (_taskCurrent == "N" || _taskState in ["Succeeded", "Failed", "Canceled"]) then {
                private _activeTasks = [_logic, "activeTasks"] call ALIVE_fnc_hashGet;

				if (_taskID in (_activeTasks select 1)) then {
                    [_previousTaskPlayers, _taskID] call ALIVE_fnc_taskDeleteMarkersForPlayers;
                    [_activeTasks, _taskID] call ALIVE_fnc_hashRem;
                };
            };

            // remove the task from removed players
			private _countRemoved = 0;
            private _tasksByPlayer = [_logic, "tasksByPlayer"] call ALIVE_fnc_hashGet;
            {
                private _player = _x;

                if !(_player in _updatedTaskPlayers) then {
                    // remove task
                    private _playerTasks = [_tasksByPlayer, _player] call ALIVE_fnc_hashGet;
                    [_playerTasks, _taskID] call ALIVE_fnc_hashRem;
                    [_tasksByPlayer, _player, _playerTasks] call ALIVE_fnc_hashSet;

                    // prepare task for dispatch to this player
                    [_deleteTasks, _player, _task] call ALIVE_fnc_hashSet;

                    _countRemoved = _countRemoved + 1;
                };
            } forEach _previousTaskPlayers;

            // if some players have been removed need to also remove
            // the group if no other players from that group are selected
            if (_countRemoved > 0) then {
                if (_previousTaskApplyType == "Group") then {
                    if (_taskApplyType == "Group") then {
                        private _previousGroups = [];

                        {
                            private _player = [_x] call ALIVE_fnc_getPlayerByUID;

                            if !(isNull _player) then {
                                private _group = group _player;
                                _group = [format ["%1", _group], " ", "_"] call CBA_fnc_replace;

                                if !(_group in _previousGroups) then {
                                    _previousGroups pushback _group;
                                };
                            };
                        } forEach _previousTaskPlayers;

                        private _updatedGroups = [];
                        {

                            private _player = [_x] call ALIVE_fnc_getPlayerByUID;

                            if !(isNull _player) then {
                                private _group = group _player;
                                _group = [format ["%1", _group], " ", "_"] call CBA_fnc_replace;

                                if !(_group in _updatedGroups) then {
                                    _updatedGroups pushback _group;
                                };
                            };
                        } forEach _updatedTaskPlayers;

                        private _tasksByGroup = [_logic, "tasksByGroup"] call ALIVE_fnc_hashGet;
                        {
                            if !(_x in _updatedGroups) then {
                                if (_x in (_tasksByGroup select 1)) then {
                                    // remove task
                                    private _groupTasks = [_tasksByGroup, _x] call ALIVE_fnc_hashGet;
                                    [_groupTasks, _taskID] call ALIVE_fnc_hashRem;
                                    [_tasksByGroup, _x, _groupTasks] call ALIVE_fnc_hashSet;
                                };
                            };
                        } forEach _previousGroups;
                    };
                };
            };

            // update in tasks by player hash
            {
                private _player = _x;
				private _playerTasks = nil;

                if (_player in (_tasksByPlayer select 1)) then {
                    _playerTasks = [_tasksByPlayer, _player] call ALIVE_fnc_hashGet;

                    // prepare task for dispatch to this player
                    [_updateTasks, _player, _updatedTask] call ALIVE_fnc_hashSet;
                } else {
                    [_tasksByPlayer, _player, [] call ALIVE_fnc_hashCreate] call ALIVE_fnc_hashSet;
                    _playerTasks = [_tasksByPlayer, _player] call ALIVE_fnc_hashGet;

                    // prepare task for dispatch to this player
                    [_createTasks, _player, _updatedTask] call ALIVE_fnc_hashSet;
                };

                [_playerTasks, _taskID, _taskID] call ALIVE_fnc_hashSet;
                [_tasksByPlayer, _player, _playerTasks] call ALIVE_fnc_hashSet;

            } forEach _updatedTaskPlayers;

            // if the previous version of the task was for groups
            // and now has been set to individuals
            if (_previousTaskApplyType == "Group") then {
                if (_taskApplyType == "Individual" || _taskApplyType == "Side") then {
                    private _tasksByGroup = [_logic, "tasksByGroup"] call ALIVE_fnc_hashGet;

                    {
                        private _player = [_x] call ALIVE_fnc_getPlayerByUID;

                        if !(isNull _player) then {
                            private _group = group _player;
                            _group = [format ["%1", _group], " ", "_"] call CBA_fnc_replace;

                            if (_group in (_tasksByGroup select 1)) then {
                                // remove task
                                private _groupTasks = [_tasksByGroup, _group] call ALIVE_fnc_hashGet;
                                [_groupTasks,_taskID] call ALIVE_fnc_hashRem;
                                [_tasksByGroup, _group, _groupTasks] call ALIVE_fnc_hashSet;
                            };
                        };
                    } forEach _previousTaskPlayers;
                };
            };

            // if the previous version of the task was for individuals
            // and now has been set to groups
            if (_previousTaskApplyType == "Individual" || _previousTaskApplyType == "Side") then {
                if (_taskApplyType == "Group") then {
					private _tasksByGroup = [_logic, "tasksByGroup"] call ALIVE_fnc_hashGet;

                    {
                        private _player = [_x] call ALIVE_fnc_getPlayerByUID;

                        if !(isNull _player) then {
                            private _group = group _player;
                            _group = [format ["%1", _group], " ", "_"] call CBA_fnc_replace;
							private _groupTasks = nil;

                            if (_group in (_tasksByGroup select 1)) then {
                                _groupTasks = [_tasksByGroup, _group] call ALIVE_fnc_hashGet;
                            } else {
                                [_tasksByGroup, _group, [] call ALIVE_fnc_hashCreate] call ALIVE_fnc_hashSet;
                                _groupTasks = [_tasksByGroup, _group] call ALIVE_fnc_hashGet;
                            };

                            [_groupTasks, _taskID, _taskID] call ALIVE_fnc_hashSet;
                            [_tasksByGroup, _group, _groupTasks] call ALIVE_fnc_hashSet;
                        };
                    } forEach _updatedTaskPlayers;
                };
            };

            // update in main tasks hash
            private _tasks = [_logic, "tasks"] call ALIVE_fnc_hashGet;
            [_tasks, _taskID, _updatedTask] call ALIVE_fnc_hashSet;

            // update in tasks by side hash
            private _tasksBySide = [_logic, "tasksBySide"] call ALIVE_fnc_hashGet;
            private _sideTasks = [_tasksBySide, _taskSide] call ALIVE_fnc_hashGet;
            [_sideTasks, _taskID, _taskID] call ALIVE_fnc_hashSet;
        };
    };
    case "parseTaskSource": {
        if (_args isEqualType "") then {
            private _taskSource = _args;
            private _taskSourceParts = [_taskSource, "-"] call CBA_fnc_split;

            if (count _taskSourceParts >= 3) then {
                private _taskStage = _taskSourceParts select ((count _taskSourceParts) - 1);
                private _taskType = _taskSourceParts select ((count _taskSourceParts) - 2);
                private _rootTaskID = ((_taskSourceParts select [0, (count _taskSourceParts) - 2]) joinString "-");

                _result = [_rootTaskID, _taskType, _taskStage];
            } else {
                _result = [_taskSource, "", ""];
            };
        };
    };
    case "releaseTaskReservation": {
        if (_args isEqualType []) then {
            private _task = _args;

            _task params [
                "_taskID",
                "",
                "",
                "",
                "",
                "",
                "",
                "",
                "",
                "",
                "",
                "_parent",
                "_taskSource"
            ];

            if (_parent == "None") then {
                private _parsedTaskSource = [_logic, "parseTaskSource", _taskSource] call MAINCLASS;
                _parsedTaskSource params ["_rootTaskID", "_taskType", "_taskStage"];

                if (_taskType != "" && {_taskStage != ""} && {_rootTaskID == _taskID}) then {
                    private _managedTaskParams = [_logic, "managedTaskParams"] call ALIVE_fnc_hashGet;

                    if (_rootTaskID in (_managedTaskParams select 1)) then {
                        private _taskParams = [_managedTaskParams, _rootTaskID] call ALiVE_fnc_hashGet;
                        private _reservationKey = [_taskParams, "strategicReservationKey", []] call ALiVE_fnc_hashGet;

                        if (!isNil QGVAR(playerRequests)) then {
                            private _hasReservationKey = switch (typeName _reservationKey) do {
                                case "STRING": {_reservationKey != ""};
                                default {!(_reservationKey isEqualTo [])};
                            };

                            if (_hasReservationKey) then {
                                private _currentTargets = [GVAR(playerRequests), _taskType, []] call ALiVE_fnc_hashGet;
                                private _reservationIndex = _currentTargets find _reservationKey;

                                if (_reservationIndex > -1) then {
                                    _currentTargets deleteAt _reservationIndex;
                                    [GVAR(playerRequests), _taskType, _currentTargets] call ALiVE_fnc_hashSet;
                                };

                                // DIAG-STRIP: pairs with the claim line in generateTask. found=false
                                // means the task ended holding a key the store did not have.
                                // Gate: ALiVE_c2istar_taskDiag = true.
                                if (!isNil "ALiVE_c2istar_taskDiag" && {ALiVE_c2istar_taskDiag}) then {
                                    ["[C2ISTAR CLAIM DIAG] release id=%1 type=%2 key=%3 found=%4 held=%5", _rootTaskID, _taskType, _reservationKey, _reservationIndex > -1, count _currentTargets] call ALiVE_fnc_dump;
                                };
                            };
                        };

                        [_managedTaskParams, _rootTaskID] call ALIVE_fnc_hashRem;
                        [_logic, "managedTaskParams", _managedTaskParams] call ALIVE_fnc_hashSet;
                    };
                };
            };
        };
    };
    case "unregisterTask": {
        if (_args isEqualType "") then {
            private _taskID = _args;
            private _task = [_logic, "getTask", _taskID] call MAINCLASS;

            if (!isNil "_task") then {
                private _taskSide = _task select 2;
                private _taskPlayers = _task select 7 select 0;

                [_logic, "releaseTaskReservation", _task] call MAINCLASS;

                // Remove any markers
                [_taskPlayers,_taskID] call ALIVE_fnc_taskDeleteMarkersForPlayers;

                // prepare tasks to dispatch
                private _tasksToDispatch = [_logic, "tasksToDispatch"] call ALIVE_fnc_hashGet;
                private _deleteTasks = [_tasksToDispatch, "delete"] call ALIVE_fnc_hashGet;

                {
                    // prepare task for dispatch to this player
                    [_deleteTasks, _x, _task] call ALIVE_fnc_hashSet;
                } forEach _taskPlayers;

                // remove from main tasks hash
                private _tasks = [_logic, "tasks"] call ALIVE_fnc_hashGet;
                [_tasks, _taskID] call ALIVE_fnc_hashRem;
                [_logic, "tasks", _tasks] call ALIVE_fnc_hashSet;

                // A saved task is gone, so the next save is written even when it leaves nothing
                // to save; skipped, the last save's tasks came back on the next load.
                if ((_task select 12) isEqualTo "PLAYER") then {
                    [_logic, "saveEmptyStore", true] call ALIVE_fnc_hashSet;
                };

                // remove from tasks by side hash
                private _tasksBySide = [_logic, "tasksBySide"] call ALIVE_fnc_hashGet;
                private _sideTasks = [_tasksBySide, _taskSide] call ALIVE_fnc_hashGet;
                [_sideTasks, _taskID] call ALIVE_fnc_hashRem;
                [_tasksBySide, _taskSide, _sideTasks] call ALIVE_fnc_hashSet;

                // remove from tasks by groups hash
                private _tasksByGroup = [_logic, "tasksByGroup"] call ALIVE_fnc_hashGet;
                {
                    private _group = _x;
                    private _groupTasks = [_tasksByGroup, _group] call ALIVE_fnc_hashGet;
                    [_groupTasks, _taskID] call ALIVE_fnc_hashRem;
                    [_tasksByGroup, _group, _groupTasks] call ALIVE_fnc_hashSet;
                } forEach (_tasksByGroup select 1);

                // remove from tasks from player hash
                private _tasksByPlayer = [_logic, "tasksByPlayer"] call ALIVE_fnc_hashGet;
                {
                    private _player = _x;
                    private _playerTasks = [_tasksByPlayer, _player] call ALIVE_fnc_hashGet;
                    [_playerTasks, _taskID] call ALIVE_fnc_hashRem;
                    [_tasksByPlayer, _player, _playerTasks] call ALIVE_fnc_hashSet;
                } forEach (_tasksByPlayer select 1);

                // remove from active tasks
                private _activeTasks = [_logic, "activeTasks"] call ALIVE_fnc_hashGet;
                if (_taskID in (_activeTasks select 1)) then {
                    [_activeTasks, _taskID] call ALIVE_fnc_hashRem;
                };
            };
        };
    };
    case "updateTaskState": {
        private["_task","_taskID","_playerID","_taskSide","_event"];

        if (_args isEqualType []) then {
			_args params ["", "_playerID", "_taskSide"];

            private _debug = [_logic, "debug", false] call ALIVE_fnc_hashGet;
            private _tasksBySide = [_logic, "tasksBySide"] call ALIVE_fnc_hashGet;
            private _sideTasks = [_logic, "getTasksBySide", _taskSide] call MAINCLASS;

			private _tasksToDispatch = [_logic, "tasksToDispatch"] call ALIVE_fnc_hashGet;
            private _createTasks = [_tasksToDispatch, "create"] call ALIVE_fnc_hashGet;
            private _updateTasks = [_tasksToDispatch, "update"] call ALIVE_fnc_hashGet;
            private _deleteTasks = [_tasksToDispatch, "delete"] call ALIVE_fnc_hashGet;

			private _autoGenerateSides = [_logic, "autoGenerateSides"] call ALIVE_fnc_hashGet;
            private _autoGenerateSide = [_autoGenerateSides, _taskSide] call ALIVE_fnc_hashGet;

            // DEBUG -------------------------------------------------------------------------------------
            if (_debug) then {
                private _tasks = [_logic, "tasks"] call ALIVE_fnc_hashGet;
                private _tasksByGroup = [_logic, "tasksByGroup"] call ALIVE_fnc_hashGet;
                private _tasksByPlayer = [_logic, "tasksByPlayer"] call ALIVE_fnc_hashGet;
                private _activeTasks = [_logic, "activeTasks"] call ALIVE_fnc_hashGet;
                private _managedTasks = [_logic, "managedTasks"] call ALIVE_fnc_hashGet;

                ["TASK STATE UPDATED!!"] call ALIVE_fnc_dump;
                ["TASK STATE:"] call ALIVE_fnc_dump;
                _tasks call ALIVE_fnc_inspectHash;
                ["TASK BY SIDE STATE:"] call ALIVE_fnc_dump;
                _tasksBySide call ALIVE_fnc_inspectHash;
                ["SIDE TASKS: %1",_sideTasks] call ALIVE_fnc_dump;
                ["TASK BY GROUP STATE:"] call ALIVE_fnc_dump;
                _tasksByGroup call ALIVE_fnc_inspectHash;
                ["TASK BY PLAYER STATE:"] call ALIVE_fnc_dump;
                _tasksByPlayer call ALIVE_fnc_inspectHash;
                ["TASKS TO DISPATCH:"] call ALIVE_fnc_dump;
                _tasksToDispatch call ALIVE_fnc_inspectHash;
                ["ACTIVE TASKS:"] call ALIVE_fnc_dump;
                _activeTasks call ALIVE_fnc_inspectHash;
                ["MANAGED TASKS:"] call ALIVE_fnc_dump;
                _managedTasks call ALIVE_fnc_inspectHash;
                ["AUTO GENERATE SIDES:"] call ALIVE_fnc_dump;
                _autoGenerateSides call ALIVE_fnc_inspectHash;
            };
            // DEBUG -------------------------------------------------------------------------------------

            // dispatch create events
            {
                private _player = [_x] call ALIVE_fnc_getPlayerByUID;
                private _task = [_createTasks, _x] call ALIVE_fnc_hashGet;

				_task params [
						"_taskID",
						"_requestPlayerID",
						"",
						"_position",
						"",
						"_title",
						"_description",
						"",
						"_state",
						"",
						"_current",
						"_parent",
						"_source"
					];

                private _event = ["TASK_CREATE", _taskID, _requestPlayerID, _position, _title, _description, _state, _current, _parent, _source];

                if !(isNull _player) then {
                    if ((isServer && isMultiplayer) || isDedicated) then {
                        _event remoteExec ["ALIVE_fnc_taskHandlerEventToClient", _player];
                    } else {
                        _event call ALIVE_fnc_taskHandlerEventToClient;
                    };
                };
            } forEach (_createTasks select 1);

            // dispatch update events
            {
                private _player = [_x] call ALIVE_fnc_getPlayerByUID;
                private _task = [_updateTasks, _x] call ALIVE_fnc_hashGet;

				_task params [
						"_taskID",
						"_requestPlayerID",
						"",
						"_position",
						"",
						"_title",
						"_description",
						"",
						"_state",
						"",
						"_current",
						"_parent",
						"_source"
					];

                private _event = ["TASK_UPDATE", _taskID, _requestPlayerID, _position, _title, _description, _state, _current, _parent, _source];

                if !(isNull _player) then {
                    if ((isServer && isMultiplayer) || isDedicated) then {
                        _event remoteExec ["ALIVE_fnc_taskHandlerEventToClient", _player];
                    } else {
                        _event call ALIVE_fnc_taskHandlerEventToClient;
                    };
                };
            } forEach (_updateTasks select 1);

            // dispatch delete events
            {
                private ["_player","_task","_taskID","_requestPlayerID","_position","_title","_description","_state","_event","_current","_parent","_source"];

                private _player = [_x] call ALIVE_fnc_getPlayerByUID;
                private _task = [_deleteTasks, _x] call ALIVE_fnc_hashGet;

                _task params [
						"_taskID",
						"_requestPlayerID",
						"",
						"_position",
						"",
						"_title",
						"_description",
						"",
						"_state",
						"",
						"_current",
						"_parent",
						"_source"
					];

                private _event = ["TASK_DELETE", _taskID, _requestPlayerID, _position, _title, _description, _state, _current, _parent, _source];

                if !(isNull _player) then {
                    if ((isServer && isMultiplayer) || isDedicated) then {
                        _event remoteExec ["ALIVE_fnc_taskHandlerEventToClient", _player];
                    } else {
                        _event call ALIVE_fnc_taskHandlerEventToClient;
                    };
                };
            } forEach (_deleteTasks select 1);

            [_tasksToDispatch, "create", [] call ALIVE_fnc_hashCreate] call ALIVE_fnc_hashSet;
            [_tasksToDispatch, "update", [] call ALIVE_fnc_hashCreate] call ALIVE_fnc_hashSet;
            [_tasksToDispatch, "delete", [] call ALIVE_fnc_hashCreate] call ALIVE_fnc_hashSet;

            private _event = ['TASKS_UPDATED', [_playerID, [_sideTasks, _autoGenerateSide]], "TASK_HANDLER"] call ALIVE_fnc_event;
            [ALIVE_eventLog, "addEvent", _event] call ALIVE_fnc_eventLog;
        };
    };
    case "ensureManagement": {
        // Start the manager if it isn't running. Also recovers from a manager
        // thread that died without going through stopManagement (external
        // terminate, engine-side script loss) -- the "isManaging" latch alone
        // would block startManagement forever and nothing else re-spawns the
        // thread, killing tasking for the rest of the session (#942).
        private _isManaging = [_logic, "isManaging", false] call ALIVE_fnc_hashGet;

        if (_isManaging) then {
            private _handle = [_logic, "managerHandle", scriptNull] call ALIVE_fnc_hashGet;

            if (isNull _handle || {scriptDone _handle}) then {
                ["C2ISTAR - Task manager thread found dead - restarting (#942)"] call ALiVE_fnc_dump;
                _isManaging = false;
            };
        };

        if !(_isManaging) then {
            [_logic, "startManagement"] call MAINCLASS;
        };
    };

    case "startManagement": {
        private _debug = [_logic, "debug", false] call ALIVE_fnc_hashGet;

        // DEBUG -------------------------------------------------------------------------------------
        if (_debug) then {
            ["----------------------------------------------------------------------------------------"] call ALIVE_fnc_dump;
            ["Task Handler - Task Manager Started"] call ALiVE_fnc_dump;
        };
        // DEBUG -------------------------------------------------------------------------------------

        // spawn the manager thread
        private _handle = [_logic, _debug] spawn {
			params ["_logic", "_debug"];

            // start the manager loop
            waituntil {
                // auto pause has the mission: tasks wait with it (their clock is ALiVE_fnc_taskTime)
                if ((missionNamespace getVariable ["ALiVE_PAUSEMODULES_PAUSEDAT", -1]) >= 0) exitWith {
                    if (!isNil "ALiVE_c2istar_taskDiag" && {ALiVE_c2istar_taskDiag}) then { ["[C2ISTAR #1002 DIAG] manager cycle: paused with the mission"] call ALIVE_fnc_dump };
                    uiSleep 10; false
                };
                private _managedTasks = [_logic, "managedTasks"] call ALIVE_fnc_hashGet;
                private _activeTasks = [_logic, "activeTasks"] call ALIVE_fnc_hashGet;
                private _managedTaskParams = [_logic, "managedTaskParams"] call ALIVE_fnc_hashGet;
                private _managedTasksToRemove = [];

                {
                    private _managedTaskID = _x;
                    if !(_managedTaskID in (_activeTasks select 1)) then {
                        _managedTasksToRemove pushback _x;
                    };
                } forEach (_managedTasks select 1);

                {
                    [_managedTasks, _x] call ALIVE_fnc_hashRem;
                } forEach _managedTasksToRemove;

                // DIAG-STRIP #1002: heartbeat. An error thrown anywhere below ends this
                // waitUntil for good, and every managed task then sits at its current
                // stage for the rest of the mission looking exactly like a completion
                // check that never fires. If these lines stop, the thread died.
                // A "paused with the mission" line instead means alive and waiting.
                if (!isNil "ALiVE_c2istar_taskDiag" && {ALiVE_c2istar_taskDiag}) then {
                    ["[C2ISTAR #1002 DIAG] manager cycle: %1 managed task(s)", count (_managedTasks select 1)] call ALIVE_fnc_dump;
                };

                if (count (_managedTasks select 1) > 0) then {
                    // for each of the tasks
                    {
                        private _taskID = _x;
                        private _mainTask = [_logic, "getTask", _taskID] call MAINCLASS;
                        // Skip a managed entry whose task no longer exists (e.g. torn
                        // down earlier this cycle). getTask returns nil for a missing
                        // ID and the reads below assume an array.
                        if (isNil "_mainTask" || {!(_mainTask isEqualType [])}) then {
                            // DIAG-STRIP #942: transient right after a teardown (children are
                            // pruned next cycle) is expected; the same ID repeating every cycle
                            // means a stale managed key survived the prune -- the wedge signature.
                            if (!isNil "ALiVE_c2istar_taskDiag" && {ALiVE_c2istar_taskDiag}) then {
                                ["[C2ISTAR #942 DIAG] manager skip %1: task record missing", _taskID] call ALIVE_fnc_dump;
                            };
                            continue
                        };
                        private _taskSide = _mainTask select 2;
                        private _parsedTaskSource = [_logic, "parseTaskSource", _mainTask select 12] call MAINCLASS;
                        _parsedTaskSource params ["_rootTaskID", "_taskType", "_taskStage"];
                        private _taskParams = [_managedTaskParams, _rootTaskID] call ALIVE_fnc_hashGet;
                        // Same reasoning as the missing-record skip above, one step further along. A player
                        // asking the commander for a different order tears the old one down in its own
                        // thread, and that teardown releases the root's parameters before it sweeps the
                        // children. Land between those two and a child is still listed while its parameters
                        // are already gone, so this comes back with nothing and removes the variable. Every
                        // read below assumes a hash, including the debug dump immediately after, and the
                        // throw takes the manager down inside its own wait, which stops tasks being handed
                        // out until somebody asks for one by hand.
                        if (isNil "_taskParams") then {
                            if (!isNil "ALiVE_c2istar_taskDiag" && {ALiVE_c2istar_taskDiag}) then {
                                ["[C2ISTAR #942 DIAG] manager skip %1: managed parameters already released", _taskID] call ALIVE_fnc_dump;
                            };
                            continue
                        };

                        // A task players have left open too long gets the nearest idle friendly AI group sent
                        // to it (#692). The group is held off its commander while the task runs and handed back
                        // when the task ends (TASK_DELETE releases it); the task stays open for players.
                        private _takeoverMinutes = missionNamespace getVariable ["ALiVE_c2istar_aiTaskTakeover", 0];
                        if (_takeoverMinutes > 0) then {
                            if (isNil "ALiVE_c2istar_taskTakeover") then { ALiVE_c2istar_taskTakeover = createHashMap };
                            private _now = call ALiVE_fnc_taskTime;
                            private _since = ALiVE_c2istar_taskTakeover getOrDefault [_rootTaskID, -1];
                            if (_since isEqualTo -1) then { ALiVE_c2istar_taskTakeover set [_rootTaskID, _now]; _since = _now };
                            if (_since >= 0 && {_now - _since > _takeoverMinutes * 60}) then {
                                // handled once per task, whether or not a group was found
                                ALiVE_c2istar_taskTakeover set [_rootTaskID, -2];
                                private _taskPos = _mainTask select 3;
                                // a recruiter task with no position yet: its HQ area
                                if (_taskPos isEqualTo []) then { _taskPos = [_taskParams,"HVTArea",[0,0,0]] call ALIVE_fnc_hashGet };
                                private _best = [];
                                private _bestDist = 3001;
                                {
                                    private _p = _x;
                                    private _pid = [_p, "profileID", ""] call ALIVE_fnc_hashGet;
                                    private _d = ([_p, "position", [0,0,0]] call ALIVE_fnc_hashGet) distance2D _taskPos;
                                    if (_d < _bestDist
                                        && {[_p, "type", ""] call ALIVE_fnc_hashGet == "entity"}
                                        && {!([_p, "isPlayer", false] call ALIVE_fnc_hashGet)}
                                        && {!([_p, "busy", false] call ALIVE_fnc_hashGet)}
                                        && {!(!isNil "ALIVE_profileStationary" && {[ALIVE_profileStationary, _pid, false] call ALIVE_fnc_hashGet})}
                                        && {([_p, "vehiclesInCommandOf", []] call ALIVE_fnc_hashGet) findIf {
                                                private _v = [ALIVE_profileHandler, "getProfile", _x] call ALIVE_fnc_profileHandler;
                                                isNil "_v" || {private _c = [_v, "vehicleClass", ""] call ALIVE_fnc_hashGet; _c isKindOf "Air" || {_c isKindOf "Ship"} || {_c isKindOf "StaticWeapon"}}
                                            } == -1}
                                    ) then { _best = _p; _bestDist = _d };
                                } forEach ([_taskPos, 3000, [_taskSide, "entity"]] call ALIVE_fnc_getNearProfiles);
                                if !(_best isEqualTo []) then {
                                    private _pid = [_best, "profileID", ""] call ALIVE_fnc_hashGet;
                                    [_rootTaskID + "_takeover", [_pid]] call ALIVE_fnc_taskLockProfiles;
                                    private _approach = _taskPos getPos [150, _taskPos getDir ([_best, "position", _taskPos] call ALIVE_fnc_hashGet)];
                                    [_best, "addWaypoint", [_approach, 100, "MOVE", "NORMAL", 50, [], "LINE", "YELLOW", "AWARE"] call ALIVE_fnc_createProfileWaypoint] call ALIVE_fnc_profileEntity;
                                    [_best, "addWaypoint", [_taskPos, 100, "SAD", "NORMAL", 100, [], "LINE", "RED", "COMBAT"] call ALIVE_fnc_createProfileWaypoint] call ALIVE_fnc_profileEntity;
                                    private _msg = format ["%1 has been open %2 minutes. A friendly unit %3 m away is moving in to take it on.", _mainTask select 5, _takeoverMinutes, round _bestDist];
                                    [_taskSide, [objNull, _msg, "side", [_taskSide] call ALIVE_fnc_sideTextToObject, false, false, false, true, "HQ"]] call ALIVE_fnc_radioBroadcastToSide;
                                    ["C2ISTAR - task %1 open %2 min: profile %3 sent from %4 m", _rootTaskID, _takeoverMinutes, _pid, round _bestDist] call ALIVE_fnc_dump;
                                };
                            };
                        };

                        // DEBUG -------------------------------------------------------------------------------------
                        if (_debug) then {
                            ["Task Handler - Manage Task:"] call ALiVE_fnc_dump;
                            _mainTask call ALIVE_fnc_inspectArray;
                            _taskParams call ALIVE_fnc_inspectHash;
                        };
                        // DEBUG -------------------------------------------------------------------------------------

                        private _task = [_taskStage, _taskID, _mainTask, _taskParams, _debug] call (missionNamespace getVariable [format ["ALIVE_fnc_task%1", _taskType],{}]);

                        if (!isNil "_task" && {_task isEqualType [] && !(_task isEqualTo [])}) then {
                            [_logic, "updateTask", _task] call MAINCLASS;
                            [_logic, "updateTaskState", _task] call MAINCLASS;

                            private _nextTask = [_taskParams, "nextTask"] call ALIVE_fnc_hashGet;

                            // if the task has returned an update
                            // and there is a next task set in the params
                            // continue on to the next task
                            // Both branches below look a task up and write to it. Until
                            // now nothing could remove a task while it was still running,
                            // so the lookup always found one. Asking the commander for a
                            // different order now genuinely cancels the old one, which
                            // means either lookup can come back with nothing, and writing
                            // to nothing would throw here and kill this manager for the
                            // rest of the mission. Same guard the sibling read above uses.
                            if (_nextTask != "") then {
                                private _task = [_logic, "getTask", _nextTask] call MAINCLASS;

                                if (!isNil "_task" && {_task isEqualType []}) then {
                                    _task set [8, "Assigned"];
                                    _task set [10, "Y"];

                                    [_logic, "updateTask", _task] call MAINCLASS;
                                    [_logic, "updateTaskState", _task] call MAINCLASS;
                                };
                            } else {
                                private _taskState = _task select 8;
                                private _task = [_logic, "getTask", _rootTaskID] call MAINCLASS;

                                if (!isNil "_task" && {_task isEqualType []}) then {
                                    _task set [8, _taskState];
                                    _task set [10, "N"];

                                    [_logic, "updateTask", _task] call MAINCLASS;
                                    [_logic, "updateTaskState", _task] call MAINCLASS;
                                };

                                // Tear down the finished managed task and its subtasks.
                                // Without this the root + children stay in activeTasks and
                                // the manager re-runs their stage functions every cycle --
                                // reassigning then failing them against already-cleaned-up
                                // targets, re-broadcasting stage chatter, and never clearing
                                // them from the client task menu (#934). TASK_DELETE
                                // unregisters the root + all children, releases the managed
                                // task params, and dispatches the removal to clients.
                                // The requesting player comes off _mainTask, which the guard
                                // at the top of this iteration has already proved is an array.
                                // Reading it off the lookup above instead: when that lookup
                                // came back with nothing, select threw, the waitUntil ended,
                                // and the manager stopped re-checking every task it held --
                                // each one left open at its current stage for the rest of the
                                // mission. Same source is used for the Constant regeneration
                                // below, which had the identical problem.
                                // its outcome is kept by its id, as the rows go: an AI Commander waiting on a preparation
                                // task reads it there (F529)
                                private _finished = missionNamespace getVariable ["ALiVE_c2istar_finishedTasks", createHashMap];
                                _finished set [_rootTaskID, _taskState];
                                ALiVE_c2istar_finishedTasks = _finished;
                                [_logic, "TASK_DELETE", [_rootTaskID, (_mainTask select 1), _taskSide]] call MAINCLASS;

                                // DIAG-STRIP #942: prove the teardown really removed the root task --
                                // stillActive must read false here. true means stale activeTasks keys
                                // are back and regeneration will be gated off (the pre-fix wedge).
                                if (!isNil "ALiVE_c2istar_taskDiag" && {ALiVE_c2istar_taskDiag}) then {
                                    private _diagActiveTasks = [_logic, "activeTasks"] call ALIVE_fnc_hashGet;
                                    ["[C2ISTAR #942 DIAG] teardown %1: stillActive=%2 activeLeft=%3", _rootTaskID, _rootTaskID in (_diagActiveTasks select 1), count (_diagActiveTasks select 1)] call ALIVE_fnc_dump;
                                };

                                // Both reads now carry a default, the way the pair in the else
                                // branch below does. A side with no auto-generate entry -- the
                                // init only writes EAST, WEST, GUER and CIV -- read back as
                                // nothing, and the select on the next line took the manager down
                                // before it ever reached the Constant branch. "None" is what the
                                // init writes for a side that does not auto-generate.
                                private _autoGenerateSides = [_logic,"autoGenerateSides",["", [], [], ""]] call ALIVE_fnc_hashGet;
                                private _sideAutoGeneration = [_autoGenerateSides,_taskSide,["None",""]] call ALIVE_fnc_hashGet;

                                if (_sideAutoGeneration select 0 == "Constant") then {
                                    uiSleep (10 + (random 50));

                                    // Requesting player and faction come off _mainTask for the same
                                    // reason the teardown above does: the root lookup they used to
                                    // come off can return nothing now a running task is cancellable,
                                    // and params against nothing ends the manager thread. Both
                                    // records carry the same two values -- a child task is built
                                    // from its parent's requester and faction.
                                    _mainTask params ["", "_requestPlayerID", "", "", "_taskFaction"];

                                    private _taskEnemyFaction = [_taskParams, "enemyFaction"] call ALIVE_fnc_hashGet;
                                    // The side's own enemy list when it has one, so a follow-on can go after another of them (#1061).
                                    private _sideEnemies = _sideAutoGeneration param [1, ""];
                                    if (_sideEnemies isEqualType "" && {_sideEnemies != ""}) then { _taskEnemyFaction = _sideEnemies };
                                    private _generate = [format ["%1_%2", _taskSide, time], _requestPlayerID, _taskSide, _taskFaction, _taskEnemyFaction, _sideAutoGeneration select 0];

                                    [_logic, "autoGenerateTasks", _generate] call MAINCLASS;
                                };
                            };
                        };
                    } forEach (_managedTasks select 2);
                } else {
                    private _autoGenerateSides = [_logic, "autoGenerateSides", ["", [], [], ""]] call ALIVE_fnc_hashGet;
                    private _generatedTasks = 0;
                    private _anyConstant = false;

                    {
                        private _taskSide = _x;
                        private _taskSideData = [_autoGenerateSides, _taskSide] call ALiVE_fnc_HashGet;

                        if (_taskSideData select 0 == "Constant") then {
                            _anyConstant = true;

                            private _taskPlayers = ["getAutoOrderSidePlayers", [_taskSide, true]] call ALiVE_fnc_playerOrders;
                            private _taskPlayerIDs = _taskPlayers param [0, []];

                            if (count _taskPlayerIDs > 0) then {
                                private _taskEnemyFaction = _taskSideData select 1;
                                private _requestPlayerID = selectRandom _taskPlayerIDs;
                                private _taskFaction = faction ([_requestPlayerID] call ALIVE_fnc_getPlayerByUID);

                                private _generate = [format ["%1_%2", _taskSide, time], _requestPlayerID, _taskSide, _taskFaction, _taskEnemyFaction, _taskSideData select 0];
                                [_logic,"autoGenerateTasks",_generate] call MAINCLASS;

                                _generatedTasks = _generatedTasks + 1;
                            };
                        };
                    } foreach (_autoGenerateSides select 1);

                    // Only stop the manager when nothing is on Constant auto-gen. A
                    // Constant side must keep the thread alive to retry generation on a
                    // later cycle (players may be absent this instant); otherwise the
                    // first task ending permanently kills tasking for the session, since
                    // nothing re-spawns the manager (#942). The uiSleep below throttles
                    // the idle retry.
                    if (_generatedTasks == 0 && {!_anyConstant}) then {
                        [_logic, "stopManagement"] call MAINCLASS;
                    };
                };

                uiSleep 10;

                false
            };
        };

        [_logic, "isManaging", true] call ALIVE_fnc_hashSet;
        [_logic, "managerHandle", _handle] call ALIVE_fnc_hashSet;
    };
    case "stopManagement": {
        private _debug = [_logic, "debug", false] call ALIVE_fnc_hashGet;
        private _handle = [_logic, "managerHandle", scriptNull] call ALIVE_fnc_hashGet;

        if !(isNull _handle) then {
            terminate _handle;
        };

        [_logic, "isManaging", false] call ALIVE_fnc_hashSet;
        [_logic, "managerHandle", scriptNull] call ALIVE_fnc_hashSet;

        // DEBUG -------------------------------------------------------------------------------------
        if (_debug) then {
            ["----------------------------------------------------------------------------------------"] call ALIVE_fnc_dump;
            ["Task Handler - Task Manager Stopped"] call ALiVE_fnc_dump;
        };
        // DEBUG -------------------------------------------------------------------------------------
    };
    case "getTask": {
        if (_args isEqualType "") then {
            private _taskID = _args;
            private _tasks = [_logic, "tasks"] call ALIVE_fnc_hashGet;
            private _taskIndex = _tasks select 1;

            if (_taskID in _taskIndex) then {
                _result = [_tasks, _taskID] call ALIVE_fnc_hashGet;
            } else {
                _result = nil;
            };
        };
    };
    case "getTasks": {
        _result = [_logic, "tasks"] call ALIVE_fnc_hashGet;
    };
    case "getTasksBySide": {
        if (_args isEqualType "") then {
            private _side = _args;
            private _tasksBySide = [_logic, "tasksBySide"] call ALIVE_fnc_hashGet;
            private _sideTasks = [_tasksBySide, _side] call ALIVE_fnc_hashGet;
            private _tasks = [];

            if !(isNil "_sideTasks") then {
                {
                    _tasks pushback ([_logic, "getTask", _x] call MAINCLASS);
                } forEach (_sideTasks select 1);
            };

            _result = _tasks;
        };
    };
    case "getTasksByPlayer": {
        if (_args isEqualType "") then {
            private _player = _args;
            private _tasksByPlayer = [_logic, "tasksByPlayer"] call ALIVE_fnc_hashGet;
            private _playerTasks = [_tasksByPlayer, _player] call ALIVE_fnc_hashGet;
            private _tasks = [];

            if !(isNil "_playerTasks") then {
                {
                    _tasks pushback ([_logic, "getTask", _x] call MAINCLASS);
                } forEach (_playerTasks select 1);
            };

            _result = _tasks;
        };
    };
    case "getTasksByGroup": {
        if (_args isEqualType "") then {
            private _group = _args;
            private _tasksByGroup = [_logic, "tasksByGroup"] call ALIVE_fnc_hashGet;
            private _groupTasks = [_tasksByGroup, _group] call ALIVE_fnc_hashGet;
            private _tasks = [];

            if !(isNil "_groupTasks") then {
                {
                    _tasks pushback ([_logic, "getTask", _x] call MAINCLASS);
                } forEach (_groupTasks select 1);
            };

            _result = _tasks;
        };
    };
    default {
        _result = [_logic, _operation, _args] call SUPERCLASS;
    };
};
TRACE_1("taskHandler - output",_result);

if !(isNil "_result") then {_result} else {nil};
