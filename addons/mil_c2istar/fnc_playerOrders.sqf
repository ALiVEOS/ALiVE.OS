#include "\x\alive\addons\mil_c2istar\script_component.hpp"
SCRIPT(playerOrders);

/* ----------------------------------------------------------------------------
Function: ALiVE_fnc_playerOrders
Description:
Player-group level helpers for requesting, rerolling, and opting in/out of
OPCOM-directed orders that are surfaced through C2ISTAR.

Parameters:
String - operation
Array - operation arguments

Returns:
Any

Author:
Javen
Jman
---------------------------------------------------------------------------- */

#define MAINCLASS ALiVE_fnc_playerOrders

private _result = false;

// Every early return below assigns _result rather than handing its value to exitWith.
//
// exitWith leaves the block it is written in, not the function, so inside one of these
// case blocks it ends the case and its value is thrown away. This function answers with
// _result on the last line, so an exitWith carrying a value simply left _result at the
// false it starts as, and the caller was handed a boolean where it expected a list.
//
// That is what selectEligibleGroup did whenever no group was eligible. The caller in
// fnc_taskRequest guards with isEqualTo [], which a boolean sails straight through, and
// the next line read element nine of it: "Error select: Type Bool, expected Array".
// Reported from a dedicated server on 2026-08-14.
//
// exitWith inside the helper blocks further down is a different thing and is correct
// there, because those blocks really do answer with their own last value.

params [
    ["_operation", "", [""]],
    ["_args", [], [[]]]
];

switch (_operation) do {
    case "notify": {
        _args params [
            ["_player", objNull, [objNull]],
            ["_message", "", [""]]
        ];

        if (!isNull _player && {_message != ""}) then {
            [localize "STR_ALIVE_C2ISTAR", _message] remoteExec ["ALIVE_fnc_sendHint", owner _player];
        };
    };
    case "getGroupData": {
        _args params [
            ["_player", objNull, [objNull]]
        ];

        if (isNull _player) exitWith {_result = []};

        private _group = group _player;
        private _groupPlayers = (units _group) select {isPlayer _x};

        if (_groupPlayers isEqualTo []) exitWith {_result = []};

        private _requestPlayer = leader _group;
        if !(isPlayer _requestPlayer) then {
            _requestPlayer = _groupPlayers select 0;
        };

        private _playerIDs = _groupPlayers apply {getPlayerUID _x};
        private _playerNames = _groupPlayers apply {name _x};
        private _groupID = [format ["%1", _group], " ", "_"] call CBA_fnc_replace;
        private _groupPos = getPosATL _requestPlayer;
        private _side = [side _group] call ALIVE_fnc_sideObjectToNumber;
        _side = [_side] call ALIVE_fnc_sideNumberToText;

        _result = [
            _group,
            _groupID,
            _groupPlayers,
            _playerIDs,
            _playerNames,
            _requestPlayer,
            getPlayerUID _requestPlayer,
            _groupPos,
            _side,
            faction _requestPlayer
        ];
    };
    case "getGroupCurrentParentTask": {
        _args params [
            ["_groupID", "", [""]]
        ];

        if (_groupID == "" || {isNil "ALIVE_taskHandler"}) exitWith {_result = []};

        private _groupTasks = [ALIVE_taskHandler, "getTasksByGroup", _groupID] call ALiVE_fnc_taskHandler;
        private _currentTask = [];

        // The "current" marker never sits on the top of a task. Every task is built
        // with its top marked not current and carrying no parent, and the marker
        // handed to a step underneath it that names the top as its parent. Asking a
        // single record to be both could never match anything, so a group always
        // read as having nothing on, and asking the commander for a different order
        // added one alongside the old one instead of replacing it (#992). Confirmed
        // by a reporter trace on both a dedicated server and singleplayer: thirteen
        // lookups, none of which matched, against task lists growing to nine.
        //
        // Match the marker, then walk back up to the top of the task, because the
        // caller deletes whatever comes back and only the top takes the whole thing
        // with it. Handing back a step would strand the top and its siblings.
        //
        // Only a task given to this group speaks for this group. The commander's own
        // generated tasks are handed to every player on a side, so reading one of
        // those as "this group is busy" would mark every group busy at once and stop
        // anyone being given an order at all.
        //
        // No early exit here on purpose. A group should only ever have one task on the
        // go, but if it somehow has two, the later one is the one the player just asked
        // for, so that is the one to answer with. Deliberate, not a missing exit.
        {
            if (_x isEqualType [] && {count _x > 12}) then {
                private _taskState = _x param [8, "", [""]];
                private _applyType = _x param [9, "", [""]];
                private _taskCurrent = _x param [10, "", [""]];
                private _parent = _x param [11, "", [""]];

                if (_taskCurrent == "Y"
                    && {_applyType == "Group"}
                    && {!(_taskState in ["Succeeded", "Failed", "Canceled"])}) then {

                    if (_parent == "None") then {
                        // A task built by hand on the tablet has no steps beneath it,
                        // so it carries the marker itself. That is the one shape the
                        // old test did match, and it goes on matching.
                        _currentTask = _x;
                    } else {
                        private _parentTask = [ALIVE_taskHandler, "getTask", _parent] call ALiVE_fnc_taskHandler;

                        // Only accept a top that the task list still holds and that is
                        // itself parentless. Anything else leaves the group reading as
                        // free, which is how this behaved before, rather than handing
                        // the caller something it would then delete.
                        if (!isNil "_parentTask"
                            && {_parentTask isEqualType []}
                            && {count _parentTask > 12}
                            && {(_parentTask param [11, "", [""]]) == "None"}) then {
                            _currentTask = _parentTask;
                        };
                    };
                };
            };
        } forEach _groupTasks;

        // DIAG-STRIP (#992): says what this group was holding and which of it the test above
        // picked, so a log tells apart "found the one on the go" from "found nothing", and
        // if it found nothing, whether that is because the group genuinely had nothing on or
        // because the records are there and are being turned away. Carries the assignment
        // type, since that is what now separates a task given to this group from one the
        // commander handed to the whole side.
        // Gate: ALiVE_c2istar_taskDiag = true.
        if (!isNil "ALiVE_c2istar_taskDiag" && {ALiVE_c2istar_taskDiag}) then {
            ["[C2ISTAR #992 DIAG] lookup group=%1 groupTasks=%2 matched=%3",
                _groupID, count _groupTasks, _currentTask param [0, "<none>"]] call ALiVE_fnc_dump;
            {
                ["[C2ISTAR #992 DIAG]   record id=%1 state=%2 apply=%3 current=%4 parent=%5 source=%6",
                    _x param [0, ""], _x param [8, ""], _x param [9, ""], _x param [10, ""],
                    _x param [11, ""], _x param [12, ""]] call ALiVE_fnc_dump;
            } forEach _groupTasks;
        };

        _result = _currentTask;
    };
    case "getTaskManagedParams": {
        _args params [
            ["_taskID", "", [""]]
        ];

        if (_taskID == "" || {isNil "ALIVE_taskHandler"}) exitWith {_result = []};

        private _managedTaskParams = [ALIVE_taskHandler, "managedTaskParams"] call ALiVE_fnc_hashGet;
        if (!isNil "_managedTaskParams" && {_taskID in (_managedTaskParams select 1)}) then {
            _result = [_managedTaskParams, _taskID] call ALiVE_fnc_hashGet;
        } else {
            _result = [];
        };
    };
    case "getSideSettings": {
        _args params [
            ["_side", "", [""]]
        ];

        private _logic = missionNamespace getVariable ["ALIVE_MIL_C2ISTAR", objNull];
        if (isNull _logic) exitWith {_result = ["None", "OPF_F"]};

        // The task handler's copy first, as the C2ISTAR tablet's auto-generate button changes that
        // one. The module's own setting only ever holds what was set in the editor, so reading it
        // here put the editor's mode back over the tablet's whenever a group opted back in.
        private _sideKey = ["WEST", _side] select (_side in ["EAST", "GUER"]);
        private _stored = [];
        if (!isNil "ALIVE_taskHandler") then {
            private _autoGenerateSides = [ALIVE_taskHandler, "autoGenerateSides", []] call ALiVE_fnc_hashGet;
            if !(_autoGenerateSides isEqualTo []) then {
                _stored = [_autoGenerateSides, _sideKey, []] call ALiVE_fnc_hashGet;
            };
        };
        if (_stored isEqualType [] && {count _stored > 1} && {(_stored select 0) isEqualType ""} && {(_stored select 0) != ""}) exitWith {
            _result = +_stored;
        };

        _result = switch (_side) do {
            case "EAST": {
                [[_logic, "autoGenerateOpfor"] call ALiVE_fnc_C2ISTAR, [_logic, "autoGenerateOpforEnemyFaction"] call ALiVE_fnc_C2ISTAR]
            };
            case "GUER": {
                [[_logic, "autoGenerateIndfor"] call ALiVE_fnc_C2ISTAR, [_logic, "autoGenerateIndforEnemyFaction"] call ALiVE_fnc_C2ISTAR]
            };
            default {
                [[_logic, "autoGenerateBlufor"] call ALiVE_fnc_C2ISTAR, [_logic, "autoGenerateBluforEnemyFaction"] call ALiVE_fnc_C2ISTAR]
            };
        };
    };
    case "getAutoOrderSidePlayers": {
        // _skipBusy: leave out players already on a task, for automatic orders (F503). Side tasks ask without it,
        // so a busy player still has them in the list for later.
        _args params [
            ["_side", "", [""]],
            ["_skipBusy", false, [true]]
        ];

        if !(isServer) exitWith {_result = [[], []]};

        private _playerIDs = [];
        private _playerNames = [];

        {
            if !(isNull _x) then {
                private _playerSide = (faction _x) call ALiVE_fnc_FactionSide;
                _playerSide = [_playerSide] call ALIVE_fnc_sideObjectToNumber;
                _playerSide = [_playerSide] call ALIVE_fnc_sideNumberToText;

                // Not a player whose group is already on a task, as selectEligibleGroup tests a group. Given an
                // automatic order anyway, the player's chosen task lost its marker and tracking to it (F503);
                // with nobody free the caller holds the order until someone is.
                // A task the player asked for themselves counts too, whatever it was given to: the commander's
                // own tasks are requested as OPCOM and list every player on the side, so they don't.
                private _groupData = ["getGroupData", [_x]] call MAINCLASS;
                private _uid = getPlayerUID _x;
                private _onTask = _skipBusy && {(!(_groupData isEqualTo []) && {!((["getGroupCurrentParentTask", [_groupData select 1]] call MAINCLASS) isEqualTo [])})
                    || {!isNil "ALIVE_taskHandler" && {(([ALIVE_taskHandler, "getTasksByPlayer", _uid] call ALiVE_fnc_taskHandler) findIf {
                        !isNil "_x" && {_x isEqualType []} && {count _x > 12} && {(_x param [1, ""]) isEqualTo _uid}
                        && {!((_x param [8, ""]) in ["Succeeded", "Failed", "Canceled"])}
                    }) > -1}}};
                if (_playerSide == _side && {!_onTask} && {!(group _x getVariable [QGVAR(playerOrdersOptOut), false])}) then {
                    private _playerID = getPlayerUID _x;

                    if !(_playerID in _playerIDs) then {
                        _playerIDs pushBack _playerID;
                        _playerNames pushBack (format["%1 - %2", name _x, group _x]);
                    };
                };
            };
        } forEach (allPlayers - entities "HeadlessClient_F");

        _result = [_playerIDs, _playerNames];
    };
    case "selectEligibleGroup": {
        _args params [
            ["_side", "", [""]],
            ["_faction", "", [""]],
            ["_destination", [], [[]]],
            ["_taskType", "", [""]]
        ];

        if !(isServer) exitWith {_result = []};

        private _groupsByID = [] call ALiVE_fnc_hashCreate;
        private _candidates = [];

        {
            if (alive _x) then {
                private _playerSide = [side group _x] call ALIVE_fnc_sideObjectToNumber;
                _playerSide = [_playerSide] call ALIVE_fnc_sideNumberToText;

                if (_playerSide == _side) then {
                    private _groupData = ["getGroupData", [_x]] call MAINCLASS;

                    if !(_groupData isEqualTo []) then {
                        _groupData params [
                            "_group",
                            "_groupID",
                            "",
                            "",
                            "",
                            "",
                            "",
                            "_groupPos",
                            "",
                            "_groupFaction"
                        ];

                        if !(_groupID in (_groupsByID select 1)) then {
                            // A group given its own task types (#549) is only handed those.
                            private _allowed = (_group getVariable ["ALiVE_taskTypes", []]) apply { toLower _x };
                            if (!(_group getVariable [QGVAR(playerOrdersOptOut), false])
                                && {_taskType == "" || {_allowed isEqualTo []} || {(toLower _taskType) in _allowed}}) then {
                                if ((["getGroupCurrentParentTask", [_groupID]] call MAINCLASS) isEqualTo []) then {
                                    private _exactFactionMatch = _faction == "" || {_groupFaction == _faction};
                                    private _distance = if (_destination isEqualTo []) then {0} else {_groupPos distance2D _destination};

                                    [_groupsByID, _groupID, true] call ALiVE_fnc_hashSet;
                                    _candidates pushBack [_exactFactionMatch, _distance, _groupData];
                                };
                            };
                        };
                    };
                };
            };
        } forEach (allPlayers - entities "HeadlessClient_F");

        if (_candidates isEqualTo []) exitWith {_result = []};

        _candidates = [_candidates, [], {
            private _factionSort = if (_x select 0) then {0} else {1};
            [_factionSort, _x select 1]
        }, "ASCEND"] call ALiVE_fnc_SortBy;

        _result = (_candidates select 0) select 2;
    };
    case "createStrategicTaskForGroup": {
        _args params [
            ["_groupData", [], [[]]],
            ["_enemyFaction", "OPF_F", [""]],
            ["_excludedPositions", [], [[]]],
            ["_excludedReservationKeys", [], [[]]],
            ["_excludedTaskTypes", [], [[]]]
        ];

        if !(isServer) exitWith {_result = false};
        if (_groupData isEqualTo []) exitWith {_result = false};
        if (isNil "ALIVE_taskHandler") exitWith {_result = false};

        _groupData params [
            "",
            "_groupID",
            "",
            "_playerIDs",
            "_playerNames",
            "",
            "_requestPlayerID",
            "_groupPos",
            "_side",
            "_faction"
        ];

        private _opcom = [];
        {
            if (_x isEqualType []) then {
                if (_faction in ([_x, "factions", []] call ALiVE_fnc_hashGet)) exitWith {
                    _opcom = _x;
                };
            };
        } forEach (missionNamespace getVariable ["OPCOM_instances", []]);

        if (_opcom isEqualTo []) exitWith {_result = false};

        if (isNil QGVAR(playerRequests)) then {
            GVAR(playerRequests) = [] call ALiVE_fnc_hashCreate;
        };

        private _getObjectiveReservationKey = {
            params ["_objective", "_fallbackPos"];

            private _objectiveID = [_objective, "objectiveID", ""] call ALiVE_fnc_hashGet;
            if !(_objectiveID isEqualTo "") exitWith {_objectiveID};

            private _clusterID = [_objective, "clusterID", ""] call ALiVE_fnc_hashGet;
            if !(_clusterID isEqualTo "") exitWith {_clusterID};

            [_objective, "center", _fallbackPos] call ALiVE_fnc_hashGet;
        };

        private _getUnreservedObjective = {
            params ["_objectives", "_taskType", "_fallbackPos", "_excludedReservationKeys"];

            private _currentTargets = [GVAR(playerRequests), _taskType, []] call ALiVE_fnc_hashGet;
            private _selectedObjective = [];
            private _selectedReservationKey = [];

            {
                private _reservationKey = [_x, _fallbackPos] call _getObjectiveReservationKey;
                private _isExcludedReservation = (_excludedReservationKeys findIf {_reservationKey isEqualTo _x}) > -1;

                // Both tests in one, so the stop below leaves the loop rather than a block
                // sitting inside it. Written as a test within a test, the stop was already the
                // last thing in the inner block and so did nothing at all: the loop carried on
                // and every later objective that passed overwrote the one just chosen. These
                // arrive nearest first, so what came back was the furthest acceptable
                // objective rather than the nearest, and asking for a different order sent
                // groups steadily further out. Reported as objectives five to eight kilometres
                // away when nearer ones were free.
                if (!(_reservationKey in _currentTargets) && {!_isExcludedReservation}) exitWith {
                    _selectedObjective = _x;
                    _selectedReservationKey = _reservationKey;
                };
            } forEach _objectives;

            [_selectedObjective, _selectedReservationKey]
        };

        private _filterObjectives = {
            params ["_objectives", "_fallbackPos", "_excludedPositions"];

            if (_excludedPositions isEqualTo []) exitWith {_objectives};

            _objectives select {
                private _objectiveCenter = [_x, "center", _fallbackPos] call ALiVE_fnc_hashGet;
                _objectiveCenter isEqualTo []
                    || {(_excludedPositions findIf {_objectiveCenter distance2D _x <= 10}) < 0}
            }
        };

        private _taskType = "";
        private _taskLocation = [];
        private _reservationKey = [];
        private _objectives = +([_opcom, "nearestObjectives", [_groupPos, "attacking"]] call ALiVE_fnc_OPCOM);
        _objectives = [_objectives, _groupPos, _excludedPositions] call _filterObjectives;

        // A kind of job that has just been handed out is passed over here, the same as a
        // place is. This is the half that was missing: only two kinds of order can come from
        // the commander's objectives, and this route is tried before any other on every
        // request, so once it started succeeding it won every time and handed out the same
        // kind of job over and over. Ruling both out leaves nothing to offer, which is the
        // signal to fall through to the ordinary task list, where the choice is wider.
        if (!("CaptureObjective" in _excludedTaskTypes) && {!(_objectives isEqualTo [])}) then {
            private _objectiveSelection = [_objectives, "CaptureObjective", _groupPos, _excludedReservationKeys] call _getUnreservedObjective;
            private _objective = _objectiveSelection select 0;

            if !(_objective isEqualTo []) then {
                _taskType = "CaptureObjective";
                _taskLocation = [_objective, "center", _groupPos] call ALiVE_fnc_hashGet;
                _reservationKey = _objectiveSelection select 1;
            };
        };

        if (_taskType == "" && {!("MilDefence" in _excludedTaskTypes)}) then {
            _objectives = +([_opcom, "nearestObjectives", [_groupPos, "defending"]] call ALiVE_fnc_OPCOM);
            _objectives = [_objectives, _groupPos, _excludedPositions] call _filterObjectives;
            if !(_objectives isEqualTo []) then {
                private _objectiveSelection = [_objectives, "MilDefence", _groupPos, _excludedReservationKeys] call _getUnreservedObjective;
                private _objective = _objectiveSelection select 0;

                if !(_objective isEqualTo []) then {
                    _taskType = "MilDefence";
                    _taskLocation = [_objective, "center", _groupPos] call ALiVE_fnc_hashGet;
                    _reservationKey = _objectiveSelection select 1;
                };
            };
        };

        if (_taskType == "" || {_taskLocation isEqualTo []}) exitWith {_result = false};

        // One entry per holder: the task built from this order removes exactly one when it ends.
        private _currentTargets = [GVAR(playerRequests), _taskType, []] call ALiVE_fnc_hashGet;
        _currentTargets pushBack _reservationKey;
        [GVAR(playerRequests), _taskType, _currentTargets] call ALiVE_fnc_hashSet;

        private _taskID = format ["OPORD_%1_%2", _groupID, floor (diag_tickTime * 10)];

        // DIAG-STRIP (#992): this site and the one in the task request handler mint the same
        // ID shape, so an ID alone cannot say whether an order came from someone pressing the
        // menu or from the commander raising it unprompted. The tag can. Orders appearing
        // between a player's clicks mean a second source is running.
        // Gate: ALiVE_c2istar_taskDiag = true.
        if (!isNil "ALiVE_c2istar_taskDiag" && {ALiVE_c2istar_taskDiag}) then {
            ["[C2ISTAR #992 DIAG] minted by=TABLET id=%1 group=%2", _taskID, _groupID] call ALiVE_fnc_dump;
        };
        private _taskPlayers = [_playerIDs, _playerNames];
        // The key reserved above travels with the order (index 12, with nothing at 11), so the
        // task counts that objective as its own rather than as taken. Only CaptureObjective and
        // MilDefence come this way, the two types that read index 12 as a reservation.
        private _task = [_taskID, _requestPlayerID, _side, _faction, _taskType, "Map", _taskLocation, _taskPlayers, _enemyFaction, "Y", "Group", [], _reservationKey];

        [ALIVE_taskHandler, "generateTask", _task] call ALiVE_fnc_taskHandler;

        private _createdTask = [ALIVE_taskHandler, "getTask", _taskID] call ALiVE_fnc_taskHandler;
        // A failed order needs nothing handed back here: it carried its key at index 12, and
        // generateTask returns a carried key itself when no task is built. Taking a second
        // entry here could remove one belonging to another task holding the same place.
        if !(isNil "_createdTask") then {
            // Remember what this order sent the group to, so asking for a different one
            // can steer away from it.
            //
            // The record has to be started when there is not one already. An order raised
            // from the tablet is built by generateTask, which never starts one, so the
            // test below was never true and neither of these was ever written down. Every
            // later request then read back nothing to avoid, leaving it free to hand back
            // the objective the group had just been given. The commander's own orders
            // start the record the same way before writing to it.
            // Where the order actually sent the group, which is not always where it was
            // reserved. The part that picks an objective and the part that builds the task
            // choose for themselves, and a capture task runs its own search and takes the
            // first objective with live enemy on it. So the group can be sent somewhere the
            // picker never chose. Writing the reservation down meant the next request steered
            // away from a place nobody had been, leaving the place they had just been sent to
            // free to come straight back. Seen twice running against the same objective.
            //
            // The objective that was reserved is still avoided, by its reservation, so
            // nothing is let through by recording where the group actually went instead.
            // That matters most for a defence order, which can be built as much as a
            // kilometre from the objective it was reserved against, far enough that the
            // position it records will never match an objective again.
            private _builtLocation = _createdTask param [3, [], [[]]];
            if (_builtLocation isEqualTo []) then { _builtLocation = _taskLocation };

            private _managedTaskParams = [ALIVE_taskHandler, "managedTaskParams"] call ALiVE_fnc_hashGet;
            private _remembered = false;

            if (!isNil "_managedTaskParams") then {
                if !(_taskID in (_managedTaskParams select 1)) then {
                    [_managedTaskParams, _taskID, [] call ALiVE_fnc_hashCreate] call ALiVE_fnc_hashSet;
                };

                if (_taskID in (_managedTaskParams select 1)) then {
                    private _taskParams = [_managedTaskParams, _taskID] call ALiVE_fnc_hashGet;
                    [_taskParams, "strategicObjectivePosition", _builtLocation] call ALiVE_fnc_hashSet;
                    // generateTask has already stored the key of the objective the task was built
                    // on. It can differ from the one reserved above, which it then handed back, and
                    // writing ours over it would make the task's end free the wrong one.
                    private _storedKey = [_taskParams, "strategicReservationKey", []] call ALiVE_fnc_hashGet;
                    if (_storedKey isEqualTo [] || {_storedKey isEqualTo ""}) then {
                        [_taskParams, "strategicReservationKey", _reservationKey] call ALiVE_fnc_hashSet;
                    };
                    [_managedTaskParams, _taskID, _taskParams] call ALiVE_fnc_hashSet;
                    _remembered = true;
                };
            };

            // DIAG-STRIP (#992): says whether this order was written down well enough for
            // the next request to avoid it. remembered=false means the next request has
            // nothing to steer away from and can hand back the same objective.
            // Gate: ALiVE_c2istar_taskDiag = true.
            if (!isNil "ALiVE_c2istar_taskDiag" && {ALiVE_c2istar_taskDiag}) then {
                ["[C2ISTAR #992 DIAG] remembered id=%1 ok=%2 key=%3 pos=%4 reserved=%5",
                    _taskID, _remembered, _reservationKey, _builtLocation, _taskLocation] call ALiVE_fnc_dump;
            };

            ["rememberOrder", [_groupID, _builtLocation, _reservationKey, _taskType]] call MAINCLASS;

            _result = true;
        };
    };
    case "toggleAutoPlayerTasks": {
        // Flipped from the commander menu. Held on the server and sent out, so every
        // machine agrees and the menu shows the same thing to everyone.
        if !(isServer) exitWith {
            [_operation, _args] remoteExec ["ALiVE_fnc_playerOrders", 2];
        };

        private _now = true;
        if (!isNil "ALiVE_c2istar_autoPlayerTasks") then { _now = ALiVE_c2istar_autoPlayerTasks };

        ALiVE_c2istar_autoPlayerTasks = !_now;
        publicVariable "ALiVE_c2istar_autoPlayerTasks";

        if (!isNil "ALIVE_MIL_C2ISTAR") then {
            [ALIVE_MIL_C2ISTAR, "autoPlayerTasks", ALiVE_c2istar_autoPlayerTasks] call ALiVE_fnc_C2ISTAR;
        };

        ["C2ISTAR - automatic player tasks turned %1", [ "off", "on" ] select ALiVE_c2istar_autoPlayerTasks] call ALiVE_fnc_dump;
    };
    case "rememberOrder": {
        // Keep a short list of what this group has just been sent to do, so asking for a
        // different order can steer away from more than the one thing it is holding.
        //
        // Avoiding only the current order is not enough. With a handful of objectives to
        // choose from, the one before last comes straight back, so asking repeatedly walks
        // a short circle rather than finding anything new. Measured on a test mission: the
        // third request handed back the identical task and place as the first.
        _args params [
            ["_groupID", "", [""]],
            ["_position", [], [[]]],
            ["_reservationKey", [], [[], ""]],
            ["_taskType", "", [""]]
        ];

        if (_groupID == "") exitWith {};

        if (isNil QGVAR(orderHistory)) then {
            GVAR(orderHistory) = [] call ALiVE_fnc_hashCreate;
        };

        private _recent = [GVAR(orderHistory), _groupID, []] call ALiVE_fnc_hashGet;
        _recent = [[_position, _reservationKey, _taskType]] + _recent;

        // Four is enough to break the short circles without ruling out so much that a
        // small mission runs out of things to offer. Kept at four at least, even where the
        // setting for repeating a kind of job is lower, because places are avoided as far
        // back as this list goes and shortening it would let a group be sent somewhere it
        // has just come from. A setting above four lengthens it to match, or the setting
        // would silently do nothing past the fourth.
        private _keep = 4;
        if (!isNil "ALiVE_c2istar_orderRepeatBlock") then { _keep = _keep max ALiVE_c2istar_orderRepeatBlock };
        if (count _recent > _keep) then { _recent resize _keep };

        [GVAR(orderHistory), _groupID, _recent] call ALiVE_fnc_hashSet;
    };
    case "createGeneratedTaskForGroup": {
        _args params [
            ["_groupData", [], [[]]],
            ["_enemyFaction", "OPF_F", [""]],
            ["_excludedTaskTypes", [], [[]]],
            ["_excludedRootTaskID", "", [""]]
        ];

        if !(isServer) exitWith {_result = false};
        if (_groupData isEqualTo []) exitWith {_result = false};
        if (isNil "ALIVE_autoGeneratedTasks" || {ALIVE_autoGeneratedTasks isEqualTo []}) exitWith {_result = false};
        if (isNil "ALIVE_taskHandler") exitWith {_result = false};

        _groupData params [
            "",
            "_groupID",
            "",
            "_playerIDs",
            "_playerNames",
            "",
            "_requestPlayerID",
            "_groupPos",
            "_side",
            "_faction"
        ];

        private _excludedGeneratedTaskTypes = +_excludedTaskTypes;
        private _taskPlayers = [_playerIDs, _playerNames];
        private _attempt = 0;
        private _created = false;

        while {!_created} do {
            private _tasksCurrent = ([ALIVE_taskHandler, "getTasks"] call ALiVE_fnc_taskHandler) select 2;
            if (_excludedRootTaskID != "") then {
                private _filteredTasksCurrent = [];

                {
                    private _taskSource = _x param [12, "", [""]];
                    private _includeTask = true;

                    if (_taskSource != "") then {
                        private _parsedTaskSource = [ALIVE_taskHandler, "parseTaskSource", _taskSource] call ALiVE_fnc_taskHandler;
                        _includeTask = (_parsedTaskSource param [0, "", [""]]) != _excludedRootTaskID;
                    };

                    if (_includeTask) then {
                        _filteredTasksCurrent pushBack _x;
                    };
                } forEach _tasksCurrent;

                _tasksCurrent = _filteredTasksCurrent;
            };
            // a group crewing an artillery piece or a mortar is offered a fire mission first (Fitz, 9 Nov); with no
            // target in range it gets one of the usual tasks
            private _gunCrew = (_playerIDs findIf {
                private _p = [_x] call ALIVE_fnc_getPlayerByUID;
                !isNull _p && {vehicle _p != _p} && {[vehicle _p] call ALIVE_fnc_isArtillery}
            }) >= 0;
            private _taskType = if (_gunCrew && {!("FireMission" in _excludedGeneratedTaskTypes)}) then { "FireMission" } else {
                // the tasks that suit the group's role are tried first, then the usual pool
                private _prefPool = ["preferredPool", [_groupData select 0, ALIVE_autoGeneratedTasks]] call MAINCLASS;
                private _pick = "";
                if (_prefPool isNotEqualTo []) then {
                    _pick = [_prefPool, _groupPos, "Short", _side, _faction, _tasksCurrent, _excludedGeneratedTaskTypes, _enemyFaction] call ALiVE_fnc_taskSelectAutoGeneratedType;
                };
                if (_pick == "") then {
                    _pick = [ALIVE_autoGeneratedTasks, _groupPos, "Short", _side, _faction, _tasksCurrent, _excludedGeneratedTaskTypes, _enemyFaction] call ALiVE_fnc_taskSelectAutoGeneratedType;
                };
                _pick
            };

            if (_taskType == "") exitWith {};

            _attempt = _attempt + 1;

            private _taskID = format ["OPORD_AUTO_%1_%2_%3", _groupID, floor (diag_tickTime * 10), _attempt];
            private _task = [_taskID, _requestPlayerID, _side, _faction, _taskType, "Short", _groupPos, _taskPlayers, _enemyFaction, "Y", "Group"];

            [ALIVE_taskHandler, "generateTask", _task] call ALiVE_fnc_taskHandler;

            private _createdTask = [ALIVE_taskHandler, "getTask", _taskID] call ALiVE_fnc_taskHandler;
            if (isNil "_createdTask") then {
                if !(_taskType in _excludedGeneratedTaskTypes) then {
                    _excludedGeneratedTaskTypes pushBack _taskType;
                };
            } else {
                ["rememberOrder", [_groupID, [], [], _taskType]] call MAINCLASS;
                _created = true;
            };
        };

        _result = _created;
    };
    case "requestOrder": {
        if !(isServer) exitWith {
            [_operation, _args] remoteExec ["ALiVE_fnc_playerOrders", 2];
        };

        _args params [
            ["_player", objNull, [objNull]],
            ["_replaceCurrent", false, [true]]
        ];

        if (isNull _player) exitWith {};

        private _groupData = ["getGroupData", [_player]] call MAINCLASS;
        if (_groupData isEqualTo []) exitWith {
            ["notify", [_player, "OPCOM cannot identify your player group."]] call MAINCLASS;
        };

        _groupData params [
            "",
            "_groupID",
            "",
            "",
            "",
            "",
            "_requestPlayerID",
            "",
            "_side"
        ];

        private _currentTask = ["getGroupCurrentParentTask", [_groupID]] call MAINCLASS;

        // DIAG-STRIP (#992): says whether the replace branch below was entered at all. The
        // only delete in this flow sits inside it, so a log showing found=false on every
        // request is the whole of the reported fault. Gate: ALiVE_c2istar_taskDiag = true.
        if (!isNil "ALiVE_c2istar_taskDiag" && {ALiVE_c2istar_taskDiag}) then {
            ["[C2ISTAR #992 DIAG] requestOrder group=%1 replaceRequested=%2 foundCurrent=%3",
                _groupID, _replaceCurrent, !(_currentTask isEqualTo [])] call ALiVE_fnc_dump;
        };

        // What to steer away from, taken from the last few orders this group was given
        // rather than only the one it is holding. See the rememberOrder case above for
        // why one is not enough.
        private _excludedPositions = [];
        private _excludedReservationKeys = [];
        private _excludedGeneratedTaskTypes = [];
        private _excludedTaskRootID = "";

        // How many requests back a kind of job stays ruled out for. Places are always
        // avoided as far back as the list goes, because sending a group somewhere it has
        // just come from is never wanted. What kind of job to offer is a matter of taste, so
        // it is a setting: nought lets the same kind come straight back.
        private _typeBlock = 2;
        if (!isNil "ALiVE_c2istar_orderRepeatBlock") then { _typeBlock = ALiVE_c2istar_orderRepeatBlock };

        if !(isNil QGVAR(orderHistory)) then {
            {
                _x params [["_pastPosition", []], ["_pastKey", []], ["_pastType", ""]];

                if !(_pastPosition isEqualTo []) then { _excludedPositions pushBackUnique _pastPosition };
                if !(_pastKey isEqualTo []) then { _excludedReservationKeys pushBackUnique _pastKey };
                if (_pastType != "" && {_forEachIndex < _typeBlock}) then { _excludedGeneratedTaskTypes pushBackUnique _pastType };
            } forEach ([GVAR(orderHistory), _groupID, []] call ALiVE_fnc_hashGet);
        };

        // Kept apart so the order being replaced can still be avoided on its own if
        // avoiding the whole recent run turns up nothing to do.
        private _currentPositions = [];
        private _currentReservationKeys = [];
        private _currentTaskTypes = [];
        private _refused = false;
        private _replacedTaskID = "";

        if !(_currentTask isEqualTo []) then {
            private _taskID = _currentTask select 0;
            private _isPlayerOrderTask = _taskID find "OPORD_" == 0;
            private _currentTaskParams = ["getTaskManagedParams", [_taskID]] call MAINCLASS;
            private _taskSource = _currentTask param [12, "", [""]];

            if (_taskSource != "" && {!isNil "ALIVE_taskHandler"}) then {
                private _parsedTaskSource = [ALIVE_taskHandler, "parseTaskSource", _taskSource] call ALiVE_fnc_taskHandler;
                _parsedTaskSource params ["_rootTaskID", "_currentTaskType", ""];
                _excludedTaskRootID = _rootTaskID;

                if (_rootTaskID find "OPORD_AUTO_" == 0 && {_currentTaskType != ""}) then {
                    _currentTaskTypes pushBackUnique _currentTaskType;
                    _excludedGeneratedTaskTypes pushBackUnique _currentTaskType;
                };
            } else {
                _excludedTaskRootID = _taskID;
            };

            private _positionFromRecord = false;
            private _thisPosition = [];
            private _thisReservationKey = [];

            if !(_currentTaskParams isEqualTo []) then {
                _thisPosition = [_currentTaskParams, "strategicObjectivePosition", []] call ALiVE_fnc_hashGet;
                _thisReservationKey = [_currentTaskParams, "strategicReservationKey", []] call ALiVE_fnc_hashGet;
                _positionFromRecord = !(_thisPosition isEqualTo []);
            };

            if (_thisPosition isEqualTo []) then {
                _thisPosition = _currentTask param [3, [], [[]]];
            };

            if !(_thisPosition isEqualTo []) then {
                _currentPositions pushBackUnique _thisPosition;
                _excludedPositions pushBackUnique _thisPosition;
            };
            if !(_thisReservationKey isEqualTo []) then {
                _currentReservationKeys pushBackUnique _thisReservationKey;
                _excludedReservationKeys pushBackUnique _thisReservationKey;
            };

            // DIAG-STRIP (#992): the other half of the pair above. This says what the
            // request is actually steering away from. A missing key with a position that
            // came from the task rather than the record means only the ten metre position
            // test is doing any work. Both missing means nothing is being avoided at all,
            // and the same objective can come back however often it is asked for.
            // Gate: ALiVE_c2istar_taskDiag = true.
            if (!isNil "ALiVE_c2istar_taskDiag" && {ALiVE_c2istar_taskDiag}) then {
                ["[C2ISTAR #992 DIAG] avoiding id=%1 recordFound=%2 key=%3 pos=%4 posFromRecord=%5",
                    _taskID,
                    !(_currentTaskParams isEqualTo []),
                    _excludedReservationKeys,
                    _excludedPositions,
                    _positionFromRecord
                ] call ALiVE_fnc_dump;
            };

            // Both of these turn a request down, and both were written as exitWith. That leaves
            // the block it is written in, not the request, and both sit inside the block above
            // handling an existing task. So the group was told it could not have another order
            // and then given one anyway, on top of the one it already had and with nothing
            // deleted. That is the fault this issue was raised for. It stayed hidden because
            // the tablet greys the entry out while a group holds a task, but that is decided
            // from the client's own copy of the task list, so a server can still be asked in
            // the gap before the client has caught up.
            if !(_replaceCurrent) then {
                ["notify", [_player, "Your group already has an active task."]] call MAINCLASS;
                _refused = true;
            };

            if (!_refused && {!_isPlayerOrderTask}) then {
                ["notify", [_player, "Your group already has a non-OPCOM task and cannot reroll it here."]] call MAINCLASS;
                _refused = true;
            };

            // Noted rather than removed here. Removing it before knowing whether there is
            // anything to put in its place is what left a group holding nothing at all when
            // neither way of building an order came up with one. It is taken away below,
            // once there is a replacement in hand.
            if !(_refused) then {
                _replacedTaskID = _taskID;
            };
        };

        // Stops the request itself, which is what the two refusals above meant to do.
        if (_refused) exitWith {};

        private _sideSettings = ["getSideSettings", [_side]] call MAINCLASS;
        private _enemyFaction = _sideSettings param [1, "AUTO"];
        // AUTO (The mission's enemy) is the AI Commanders hostile to this side
        if (_enemyFaction isEqualType "") then { _enemyFaction = [objNull, "resolveEnemyFaction", [_side, _enemyFaction]] call ALiVE_fnc_C2ISTAR };
        // One faction from the side's enemy list for this order (#1061).
        if (_enemyFaction isEqualType "" && {_enemyFaction find "," >= 0}) then {
            private _enemies = (_enemyFaction splitString ", ") select { _x != "" };
            if (_enemies isNotEqualTo []) then { _enemyFaction = selectRandom _enemies };
        };

        // The strategic path picks CaptureObjective / MilDefence from nearby OPCOM
        // objectives and never consults the C2ISTAR auto-task whitelist. Only try it when
        // one of those types is actually permitted (or the whitelist is empty/unset =
        // allow-all); otherwise go straight to the whitelist-respecting generator so an
        // OPCOM Order honours the module's selected tasks (#942). NB CaptureObjective is
        // strategic-only (not a selectable auto-task), so in practice this keys on whether
        // MilDefence is whitelisted.
        private _strategicAllowed = (isNil "ALIVE_autoGeneratedTasks")
            || {ALIVE_autoGeneratedTasks isEqualTo []}
            || {((ALIVE_autoGeneratedTasks apply {toUpper _x}) arrayIntersect ["CAPTUREOBJECTIVE","MILDEFENCE"]) isNotEqualTo []};

        // Look for something new first, steering away from the whole recent run. If that
        // leaves nothing to offer, try again steering away only from the order being
        // replaced, which is how it behaved before. Repeating somewhere from a while back
        // is better than handing back nothing at all.
        private _created = false;

        {
            _x params ["_tryPositions", "_tryKeys", "_tryTypes"];

            if (_strategicAllowed) then {
                _created = ["createStrategicTaskForGroup", [_groupData, _enemyFaction, _tryPositions, _tryKeys, _tryTypes]] call MAINCLASS;
            };

            if !(_created) then {
                _created = ["createGeneratedTaskForGroup", [_groupData, _enemyFaction, _tryTypes, _excludedTaskRootID]] call MAINCLASS;
            };

            if (_created) exitWith {};
        } forEach [
            [_excludedPositions, _excludedReservationKeys, _excludedGeneratedTaskTypes],
            [_currentPositions, _currentReservationKeys, _currentTaskTypes]
        ];

        if (_created) then {
            // Only once there is something to put in its place. Asking for the old order to be
            // taken away up front already worked out in practice, because these are handed off
            // to be dealt with shortly rather than done on the spot, so the replacement was
            // usually built first anyway. What it could not survive was finding no replacement
            // at all: the request had already given the order away and had nothing to hand
            // back, so a group that asked for something different ended up with none. That
            // failing case is what changes here. Holding on to it this long costs nothing while
            // choosing, since the orders already out are filtered to ignore this one.
            if (_replacedTaskID != "") then {
                private _event = ["TASK_DELETE", [_replacedTaskID, _requestPlayerID, _side], "C2ISTAR"] call ALiVE_fnc_event;
                [ALIVE_eventLog, "addEvent", _event] call ALiVE_fnc_eventLog;
            };

            ["notify", [_player, "OPCOM has assigned a new order to your group."]] call MAINCLASS;
        } else {
            private _keptMessage = "OPCOM has no suitable order for your group right now.";
            if (_replacedTaskID != "") then {
                _keptMessage = "OPCOM has no other order for your group right now, so your current one stands.";
            };

            ["notify", [_player, _keptMessage]] call MAINCLASS;
        };
    };
    // Choice After Recon (Will501 on Discord, 22 Oct): a player's answer to the commander's question after a recon,
    // "take" or "hand", passed to their side's commander, which records it and acts on it in its own pass
    case "prepAnswer": {
        if !(isServer) exitWith {
            [_operation, _args] remoteExec ["ALiVE_fnc_playerOrders", 2];
        };

        _args params [
            ["_player", objNull, [objNull]],
            ["_answer", "", [""]]
        ];

        if (isNull _player) exitWith {};

        // every commander on the side that is waiting for one takes it
        private _side = str side group _player;
        private _taken = false;
        {
            if (([_x, "side", ""] call ALiVE_fnc_HashGet) == _side && {[_x, "prepAnswer", _answer] call ALiVE_fnc_OPCOM}) then { _taken = true };
        } forEach (missionNamespace getVariable ["OPCOM_instances", []]);

        ["notify", [_player, [
            "Nothing is waiting for an answer now.",
            ["Understood. The targets are yours.", "Understood. The commander is sending its own units."] select (_answer == "hand")
        ] select _taken]] call MAINCLASS;
    };
    // Players Can Call the Timing (#1232, arismagicgr): a player finishes their side's preparations early ("finish") or
    // asks for more time ("more"), passed to every commander on the side that has preparations in hand
    case "prepTiming": {
        if !(isServer) exitWith {
            [_operation, _args] remoteExec ["ALiVE_fnc_playerOrders", 2];
        };

        _args params [
            ["_player", objNull, [objNull]],
            ["_what", "", [""]]
        ];

        if (isNull _player || {!(_what in ["finish", "more"])}) exitWith {};

        private _side = str side group _player;
        private _done = [];
        {
            if (([_x, "side", ""] call ALiVE_fnc_HashGet) == _side) then {
                private _r = [_x, "prepTiming", _what] call ALiVE_fnc_OPCOM;
                if (!isNil "_r" && {_r != ""}) then { _done pushBackUnique _r };
            };
        } forEach (missionNamespace getVariable ["OPCOM_instances", []]);

        ["notify", [_player, switch (true) do {
            case (_done isEqualTo []): { "No preparations are under way now." };
            case ("finish" in _done): { "Understood. The assault goes ahead now." };
            case ("more" in _done): { "More time granted for the preparations." };
            default { "HQ can't give the preparations any more time." };
        }]] call MAINCLASS;
    };
    // A player group's role, and the tasks the commander offers it first (Fitz on Discord, 9 Nov). The role is the
    // group's ALiVE_groupRole: set from the C2ISTAR menu or by the mission (group setVariable ["ALiVE_groupRole",
    // "recon", true]), else worked out from what the group's players crew. A mission can give a group its own list
    // with group setVariable ["ALiVE_taskPrefs", ["ReconObjective", ...], true]. These are preferences only: when
    // none of them can be given, the group gets one of the usual tasks. ALiVE_taskTypes (#549) still limits a group.
    // [group] -> role
    case "groupRole": {
        _args params [["_group", grpNull, [grpNull]]];
        _result = "infantry";
        if (isNull _group) exitWith {};
        private _set = toLower (_group getVariable ["ALiVE_groupRole", ""]);
        if (_set in ["infantry", "recon", "engineers", "guncrew", "armour", "mechanised", "air"]) exitWith { _result = _set };
        private _vehs = [];
        { if (vehicle _x != _x) then { _vehs pushBackUnique (vehicle _x) } } forEach ((units _group) select { isPlayer _x });
        _result = switch (true) do {
            case (_vehs findIf { [_x] call ALIVE_fnc_isArtillery } > -1): { "guncrew" };
            case (_vehs findIf { _x isKindOf "Air" } > -1): { "air" };
            case (_vehs findIf { _x isKindOf "Wheeled_APC_F" || {_x isKindOf "Tank" && {getNumber (configOf _x >> "transportSoldier") >= 4}} } > -1): { "mechanised" };
            case (_vehs findIf { _x isKindOf "Tank" } > -1): { "armour" };
            default { "infantry" };
        };
    };
    // [group, task pool] -> the part of the pool the group prefers (weights kept), or [] for no preference
    case "preferredPool": {
        _args params [["_group", grpNull, [grpNull]], ["_pool", [], [[]]]];
        _result = [];
        if (isNull _group || {_pool isEqualTo []}) exitWith {};
        private _prefs = _group getVariable ["ALiVE_taskPrefs", []];
        if !(_prefs isEqualType [] && {_prefs isNotEqualTo []}) then {
            _prefs = switch (["groupRole", [_group]] call MAINCLASS) do {
                case "recon": { ["ReconObjective", "Wiretap", "Laze", "Assassination", "SabotageBuilding", "InformantExfiltration"] };
                case "engineers": { ["RemoveIED", "DestroyBuilding", "SabotageBuilding", "RepairCriticalService"] };
                case "guncrew": { ["FireMission"] };
                case "armour": { ["DestroyVehicles", "MilAssault", "CaptureObjective", "ProtectConvoy"] };
                case "mechanised": { ["MilAssault", "CaptureObjective", "MilDefence", "DestroyInfantry", "ProtectConvoy"] };
                case "air": { ["CAS", "SEAD", "OCA", "DCA", "TransportInsertion", "CSAR"] };
                default { [] };
            };
        };
        private _lower = (_prefs select { _x isEqualType "" }) apply { toLower _x };
        _result = _pool select { (toLower _x) in _lower };
    };
    // [player, role]: the group tells the commander what it is. Kept with the opt-outs, so it is saved with the mission.
    case "setGroupRole": {
        if !(isServer) exitWith {
            [_operation, _args] remoteExec ["ALiVE_fnc_playerOrders", 2];
        };
        _args params [["_player", objNull, [objNull]], ["_role", "", [""]]];
        _role = toLower _role;
        if (isNull _player || {!(_role in ["auto", "infantry", "recon", "engineers", "guncrew", "armour", "mechanised", "air"])}) exitWith {};
        private _group = group _player;
        _group setVariable ["ALiVE_groupRole", ["", _role] select (_role != "auto"), true];
        if (isNil "ALIVE_C2ISTAR_optOutGroups") then { ALIVE_C2ISTAR_optOutGroups = [] call ALIVE_fnc_hashCreate };
        private _roles = [ALIVE_C2ISTAR_optOutGroups, "#roles", []] call ALIVE_fnc_hashGet;
        if !([_roles] call ALIVE_fnc_isHash) then { _roles = [] call ALIVE_fnc_hashCreate; [ALIVE_C2ISTAR_optOutGroups, "#roles", _roles] call ALIVE_fnc_hashSet };
        private _groupName = [str _group, " ", "_"] call CBA_fnc_replace;
        if (_role == "auto") then {
            [_roles, _groupName] call ALIVE_fnc_hashRem;
        } else {
            [_roles, _groupName, [_role, ((units _group) select { isPlayer _x }) apply { getPlayerUID _x }]] call ALIVE_fnc_hashSet;
        };
        private _now = ["groupRole", [_group]] call MAINCLASS;
        ["notify", [_player, format ["HQ has your group down as %1%2. Tasks that suit it are offered first.", _now, ["", " (worked out from what you crew)"] select (_role == "auto")]]] call MAINCLASS;
    };
    // [group, player UID]: a saved role comes back when one of the players who set it is in a group of that name
    case "restoreGroupRole": {
        _args params [["_group", grpNull, [grpNull]], ["_uid", "", [""]]];
        if (isNull _group || {isNil "ALIVE_C2ISTAR_optOutGroups"}) exitWith {};
        private _roles = [ALIVE_C2ISTAR_optOutGroups, "#roles", []] call ALIVE_fnc_hashGet;
        if !([_roles] call ALIVE_fnc_isHash) exitWith {};
        private _saved = [_roles, [str _group, " ", "_"] call CBA_fnc_replace, []] call ALIVE_fnc_hashGet;
        if (_saved isEqualType [] && {count _saved == 2} && {_uid in (_saved select 1)}) then {
            _group setVariable ["ALiVE_groupRole", _saved select 0, true];
        };
    };
    case "toggleOptOut": {
        if !(isServer) exitWith {
            [_operation, _args] remoteExec ["ALiVE_fnc_playerOrders", 2];
        };

        _args params [
            ["_player", objNull, [objNull]]
        ];

        if (isNull _player) exitWith {};

        private _group = group _player;
        private _optedOut = !(_group getVariable [QGVAR(playerOrdersOptOut), false]);
        _group setVariable [QGVAR(playerOrdersOptOut), _optedOut, true];

        // Kept on the server by group name as well, so the choice is saved with the
        // mission and still there for a group that is empty when the save is made. The
        // players in the group are kept with it: a callsign is handed out again, and only
        // these players bring the opt-out back to a group of that name.
        if (isNil "ALIVE_C2ISTAR_optOutGroups") then { ALIVE_C2ISTAR_optOutGroups = [] call ALIVE_fnc_hashCreate };
        private _groupName = [str _group, " ", "_"] call CBA_fnc_replace;
        if (_optedOut) then {
            [ALIVE_C2ISTAR_optOutGroups, _groupName, ((units _group) select { isPlayer _x }) apply { getPlayerUID _x }] call ALIVE_fnc_hashSet;
        } else {
            [ALIVE_C2ISTAR_optOutGroups, _groupName] call ALIVE_fnc_hashRem;
        };

        private _message = if (_optedOut) then {
            "Your group is now opted out of automatic OPCOM orders."
        } else {
            "Your group is now opted in to automatic OPCOM orders."
        };

        ["notify", [_player, _message]] call MAINCLASS;

        if (!_optedOut && {!isNil "ALIVE_taskHandler"}) then {
            private _groupData = ["getGroupData", [_player]] call MAINCLASS;

            if !(_groupData isEqualTo []) then {
                _groupData params [
                    "",
                    "",
                    "",
                    "",
                    "",
                    "",
                    "_requestPlayerID",
                    "",
                    "_side",
                    "_faction"
                ];

                private _sideSettings = ["getSideSettings", [_side]] call MAINCLASS;
                private _autoGenerate = _sideSettings param [0, "None"];

                if (_autoGenerate == "Constant") then {
                    private _enemyFaction = _sideSettings param [1, "AUTO"];
                    private _generate = [format ["%1_%2", _side, time], _requestPlayerID, _side, _faction, _enemyFaction, _autoGenerate];
                    [ALIVE_taskHandler, "autoGenerateTasks", _generate] call ALiVE_fnc_taskHandler;
                };
            };
        };
    };
    case "startWar": {
        // Hold Until Go from the C2ISTAR menu: [player]. An admin, the host or the player in singleplayer, while
        // a commander is holding. Works whatever the Commander's Picture setting, unlike the tablet's button
        if !(isServer) exitWith {
            [_operation, _args] remoteExec ["ALiVE_fnc_playerOrders", 2];
        };

        _args params [["_player", objNull, [objNull]]];
        if (isNull _player) exitWith {};
        if (remoteExecutedOwner > 0 && {owner _player != remoteExecutedOwner}) exitWith {};

        if !(missionNamespace getVariable ["ALiVE_OPCOM_held", false]) exitWith {
            ["notify", [_player, "The war has already started."]] call MAINCLASS;
        };
        if !(!isMultiplayer || {owner _player == 2} || {(admin owner _player) > 0}) exitWith {
            ["notify", [_player, "Only an admin can start the war."]] call MAINCLASS;
        };

        private _n = [nil, "go", name _player] call ALiVE_fnc_OPCOM;
        ["C2ISTAR: %1 gave Go from the menu, %2 commanders start", name _player, _n] call ALiVE_fnc_dump;
        ["notify", [_player, "Go given. The AI Commanders are starting."]] call MAINCLASS;
    };
    case "changeStance": {
        if !(isServer) exitWith {
            [_operation, _args] remoteExec ["ALiVE_fnc_playerOrders", 2];
        };

        _args params [
            ["_player", objNull, [objNull]],
            ["_newControlType", "", [""]]
        ];

        if (isNull _player) exitWith {};

        // The server asks what the C2ISTAR menu asks before it shows OPCOM Stance: the request comes from the
        // player it names, the mission maker allowed stance changes, and that player carries a C2ISTAR access
        // item. Until now only the menu asked, so a script on any client could change any side's stance
        if (remoteExecutedOwner > 0 && {owner _player != remoteExecutedOwner}) exitWith {};
        if !(missionNamespace getVariable ["ALIVE_OPCOM_StanceControlEnabled", false]) exitWith {
            ["notify", [_player, "The mission maker hasn't allowed OPCOM stance changes."]] call MAINCLASS;
        };
        if (isNil QMOD(MIL_C2ISTAR) || {!([
            [MOD(MIL_C2ISTAR),"c2_item"] call ALIVE_fnc_C2ISTAR,
            [MOD(MIL_C2ISTAR),"c2_item_custom"] call ALIVE_fnc_C2ISTAR,
            ["ALIVE_Tablet"],
            _player
        ] call ALIVE_fnc_playerHasAccessItems)}) exitWith {
            ["notify", [_player, "You need a C2ISTAR access item to change the OPCOM stance."]] call MAINCLASS;
        };
        if !([MOD(MIL_C2ISTAR), _player] call ALIVE_fnc_playerHasAccessRole) exitWith {
            ["notify", [_player, "This mission keeps OPCOM stance changes for other ranks or slots."]] call MAINCLASS;
        };

        if !(_newControlType in ["invasion","occupation","asymmetric","dugin","assault"]) exitWith {
            ["notify", [_player, "Invalid OPCOM stance."]] call MAINCLASS;
        };

        private _groupData = ["getGroupData", [_player]] call MAINCLASS;
        if (_groupData isEqualTo []) exitWith {
            ["notify", [_player, "OPCOM cannot identify your player group."]] call MAINCLASS;
        };

        _groupData params [
            "",
            "",
            "",
            "",
            "",
            "",
            "",
            "",
            "_side"
        ];

        if (isNil "OPCOM_instances") exitWith {
            ["notify", [_player, "No OPCOM is active in this mission."]] call MAINCLASS;
        };

        private _opcom = [nil, "findOPCOMByAllegiance", _side] call ALiVE_fnc_OPCOM;
        if (isNil "_opcom") exitWith {
            ["notify", [_player, "No OPCOM found for your side."]] call MAINCLASS;
        };

        private _currentStance = [_opcom, "controltype", ""] call ALiVE_fnc_hashGet;
        if (_newControlType == _currentStance) exitWith {
            ["notify", [_player, format ["OPCOM is already in %1 stance.", _newControlType]]] call MAINCLASS;
        };

        if !([_opcom, "startupComplete", false] call ALiVE_fnc_hashGet) exitWith {
            ["notify", [_player, "OPCOM is still starting up - try again shortly."]] call MAINCLASS;
        };

        // Latch against overlapping swaps: during the FSM teardown
        // startupComplete stays true and controltype stays old, so a second
        // request would pass every check above and interleave a second
        // teardown/rebuild against dying FSM handles.
        if ([_opcom, "stanceChangeInProgress", false] call ALiVE_fnc_hashGet) exitWith {
            ["notify", [_player, "OPCOM is already changing stance - please wait."]] call MAINCLASS;
        };
        [_opcom, "stanceChangeInProgress", true] call ALiVE_fnc_hashSet;

        ["notify", [_player, format ["OPCOM is changing stance to %1 - this may take a minute.", _newControlType]]] call MAINCLASS;

        // changeControlType suspends (waitUntil + sleep during FSM teardown),
        // so it must run scheduled - both the remoteExec arrival path and the
        // hosted-server menu path (buttonSetAction UI context) are unscheduled.
        [_opcom, _newControlType, _player] spawn {
            params ["_opcom", "_newControlType", "_player"];

            // the checks above were made; changeControlType lets this caller through
            private _ALiVE_stanceCaller = true;
            [_opcom, "changeControlType", [_newControlType]] call ALiVE_fnc_OPCOM;

            [_opcom, "stanceChangeInProgress", false] call ALiVE_fnc_hashSet;

            private _stance = [_opcom, "controltype", ""] call ALiVE_fnc_hashGet;
            private _message = if (_stance == _newControlType) then {
                format ["OPCOM stance is now %1.", _newControlType]
            } else {
                "OPCOM could not change stance - see the server log."
            };
            ["notify", [_player, _message]] call MAINCLASS;
        };
    };
};

_result
