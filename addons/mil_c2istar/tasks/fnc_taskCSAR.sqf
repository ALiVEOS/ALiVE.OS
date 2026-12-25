#include "\x\alive\addons\mil_c2istar\script_component.hpp"
SCRIPT(taskCSAR);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_taskCSAR

Description:
Combat Search and Rescue Task.

The task is only ever offered for a real pilot: an AI crewman who ejects from a
plane and lands alive while his side has players taking tasks. It is raised at
the spot he landed on, he is held there, and if nobody reaches him in time the
task, the pilot and his strobe are all cleared away. A pool pick or a tablet
request carries no pilot, so "init" returns [] for it and the task handler picks
another type.

With C2ISTAR's CSAR Starts At The Crash Site on, and the aircraft down as a wreck,
the task opens at the wreck instead ("Wreck"): reaching it tells the players
whether the crew got out and where to search, or ends the task if they are dead.
With the setting on, a plane or helicopter that comes down with its crew still
aboard raises the same task at its wreck: crew alive near it are held for the
rescue, and with none alive, reaching the wreck ends it. A crew rescued this way
is taken out of the AI Commander's hands; with nobody on their side to rescue
them, the commander keeps them as infantry on foot.

With Capture Enemy Pilots set to "Yes, both sides race" (A. Ares on Discord), a
pilot whose own side has players gets a rescue for that side and, at the same
moment, a capture for a hostile side with players. The first side to reach him
takes him, and the other side chases them: until he is handed over at their base
the losers can take him back with the same hold action, and the roles swap
(ALIVE_csarRetakeBy is the side allowed to, while its task chases; A. Ares on
Discord, 26 Nov). The chasing task fails once he is handed over. The pilot then carries two task ids:
ALIVE_csarTaskID (the rescue) and ALIVE_csarCaptureID (the capture), and a task
that ends lets go of its own id only, so the pilot stays with the task still
running. ALIVE_csarTakenBy is the side text of whoever took him.

Besides the task stages ("init", "Parent", "Wreck", "Rescue", "Return") this file holds
the operations that drive the task, because it is the only file the task has:

    "watchTick"    - the ejection watcher, run on the server every 2 s by the
                     per-frame handler in XEH_postInit.sqf
    "findRestSpot" - [position, ignoreObject] -> nearest safe spot (ATL) or []
    "pilotHold"    - [unit] keep a landed pilot crouched in place; runs where
                     the pilot is local
    "pilotRelease" - [unit] give a pilot his AI back; runs on the rescuing
                     player
    "retirePilots" - [units, "delete" | "retire"] clear the pilots of a task

Parameters:
String - task stage or operation
String - task ID
Array - the task, or the operation's arguments
Array - task params hash
Bool - debug

Returns:
Array - stage result, rest spot, or nothing

Test hook:
ALiVE_c2istar_csarTestSides - an array of side texts, e.g. ["WEST"]. A side
listed here counts as having players at the side gate, so a test rig with
nobody connected can still raise the task. Nil, and so off, by default.
Nothing in ALiVE sets it.

Examples:
(begin example)
private _spot = ["findRestSpot", "", [getPosATL _pilot, _pilot], [], false] call ALIVE_fnc_taskCSAR;
(end)

See Also:

Author:
Tupolov
Jman
---------------------------------------------------------------------------- */

// A crew-seat sighting stays good for this long. The pilot rides the ejection
// seat for up to ~9.6 s before the canopy opens, so 10 s missed most of them.
#define CSAR_SEAT_WINDOW 20
// Seconds a pilot may hang under a canopy before he is given up on.
#define CSAR_TRACK_LIMIT 300
// Crew of one aircraft landing this close together, this soon after each
// other, share one task.
#define CSAR_CREW_WINDOW 60
#define CSAR_CREW_RADIUS 300
#define CSAR_DEFAULT_TIMEOUT 1800
#define CSAR_MIN_TIMEOUT 300
// How far a landed pilot may be moved off bad ground, on land and from water.
#define CSAR_LAND_CAP 150
#define CSAR_WATER_CAP 400
// An offer is an event; the task appears a moment later. This long without it
// means it was never going to.
#define CSAR_OFFER_GRACE 30
#define CSAR_RETIRE_DELAY 60
// An aircraft counts as having come down with its crew when it is wrecked this
// soon after it was last seen flying; it is looked at once it has lain still
// this long, so the crew in it have lived or died.
#define CSAR_CRASH_WINDOW 30
#define CSAR_CRASH_SETTLE 8
#define CSAR_CRASH_RADIUS 150

private ["_taskState","_taskID","_task","_params","_debug","_result"];

_taskState = _this select 0;
_taskID = _this select 1;
_task = _this select 2;
_params = _this select 3;
_debug = _this select 4;
_result = [];

// Pilots by netId, each one only if he still carries this task's id. NetIds are
// reissued per session, so a stale id could point at somebody else entirely.
private _fnc_resolvePilots = {
    params ["_netIDs", "_rootID"];

    _netIDs apply {
        private _unit = if (_x isEqualType "") then {_x call BIS_fnc_objectFromNetId} else {objNull};
        if (isNull _unit || {!(_rootID in [_unit getVariable ["ALIVE_csarTaskID", ""], _unit getVariable ["ALIVE_csarCaptureID", ""]])}) then {objNull} else {_unit};
    };
};

// A task lets go of a pilot. With a race, the other side's task keeps him: true only when no other
// task holds him, so he may be cleared.
private _fnc_dropClaim = {
    params ["_unit", "_rootID"];

    private _captureID = _unit getVariable ["ALIVE_csarCaptureID", ""];
    if (_captureID == "") exitWith {true};
    if (_captureID == _rootID) exitWith {
        _unit setVariable ["ALIVE_csarCaptureID", nil, true];
        false
    };
    if ((_unit getVariable ["ALIVE_csarTaskID", ""]) == _rootID) exitWith {
        _unit setVariable ["ALIVE_csarTaskID", _captureID, true];
        _unit setVariable ["ALIVE_csarCaptureID", nil, true];
        false
    };
    false
};

// [lost, sideText] for a task's pilots: one of them taken by a side hostile to the task's own
private _fnc_lostPilot = {
    params ["_pilots", "_taskSide"];

    private _own = [_taskSide] call ALIVE_fnc_sideTextToObject;
    private _at = _pilots findIf {
        !isNull _x && {_x getVariable ["ALIVE_csarRescued", false]}
        && {(_x getVariable ["ALIVE_csarTakenBy", ""]) != ""}
        && {(([_x getVariable ["ALIVE_csarTakenBy", ""]] call ALIVE_fnc_sideTextToObject) getFriend _own) < 0.6}
    };
    [_at > -1, if (_at > -1) then {(_pilots select _at) getVariable ["ALIVE_csarTakenBy", ""]} else {""}]
};

// a pilot handed over at a side's base, ending every other task that held him
private _fnc_delivered = {
    params ["_pilots"];
    (_pilots findIf {!isNull _x && {(_x getVariable ["ALIVE_csarDeliveredBy", ""]) != ""}}) > -1
};

// The other side has the pilot and is taking him home (both sides race): this side may take him back
// with the hold action, the pin follows him, and the chase gets as long as the captors' trip home.
private _fnc_chase = {
    params ["_taskParams", "_pilots", "_taskSide", "_markerID", "_players", "_dialog", "_title", "_rootID"];

    private _own = [_taskSide] call ALIVE_fnc_sideTextToObject;
    private _held = _pilots select {
        !isNull _x && {_x getVariable ["ALIVE_csarRescued", false]}
        && {(_x getVariable ["ALIVE_csarTakenBy", ""]) != ""}
        && {(([_x getVariable ["ALIVE_csarTakenBy", ""]] call ALIVE_fnc_sideTextToObject) getFriend _own) < 0.6}
    };
    if (_held isEqualTo []) exitWith {};

    {
        if ((_x getVariable ["ALIVE_csarRetakeBy", ""]) != _taskSide) then {
            _x setVariable ["ALIVE_csarRetakeBy", _taskSide, true];
            _x setVariable ["ALIVE_csarRetakeID", _rootID];
        };
    } forEach _held;

    private _pos = getPosATL (_held select 0);
    private _sent = [_taskParams, "chasePinPos", []] call ALIVE_fnc_hashGet;
    if (_sent isEqualTo [] || {(_sent distance2D _pos) > 20}) then {
        [_taskParams, "chasePinPos", _pos] call ALIVE_fnc_hashSet;
        [_pos, _taskSide, _players, _markerID, "csar", "", _title] call ALIVE_fnc_taskCreateMarkersForPlayers;
    };

    if !([_taskParams, "chasing", false] call ALIVE_fnc_hashGet) then {
        [_taskParams, "chasing", true] call ALIVE_fnc_hashSet;
        private _timeout = missionNamespace getVariable ["ALIVE_taskCsarTimeout", CSAR_DEFAULT_TIMEOUT];
        if !(_timeout isEqualType 0) then {_timeout = CSAR_DEFAULT_TIMEOUT};
        [_taskParams, "expiresAt", ([_taskParams, "expiresAt", 0] call ALIVE_fnc_hashGet) max ((call ALiVE_fnc_taskTime) + (_timeout max CSAR_MIN_TIMEOUT))] call ALIVE_fnc_hashSet;
        ["chat_snatched", "", _dialog, _taskSide, _players] call _fnc_chat;
        ["C2ISTAR - Task CSAR - %1: %2 has the pilot, %3 can take him back until he is handed over", _rootID, (_held select 0) getVariable ["ALIVE_csarTakenBy", ""], _taskSide] call ALiVE_fnc_Dump;
    };
};

private _fnc_sideText = {
    params ["_side"];
    [[_side] call ALIVE_fnc_sideObjectToNumber] call ALIVE_fnc_sideNumberToText
};

// Every terminal stage comes through here: strobes off, then the pilots.
private _fnc_cleanupTask = {
    params ["_taskParams", "_mode"];

    {
        if !(isNull _x) then {
            detach _x;
            deleteVehicle _x;
        };
    } forEach ([_taskParams, "strobes", []] call ALIVE_fnc_hashGet);

    [_taskParams, "strobes", []] call ALIVE_fnc_hashSet;

    private _rootID = ([_taskParams, "taskIDs", [""]] call ALIVE_fnc_hashGet) select 0;
    private _pilots = [[_taskParams, "pilotNetIDs", []] call ALIVE_fnc_hashGet, _rootID] call _fnc_resolvePilots;

    // a chase that ends can no longer take him back
    {
        if ((_x getVariable ["ALIVE_csarRetakeID", ""]) == _rootID) then {
            _x setVariable ["ALIVE_csarRetakeBy", "", true];
            _x setVariable ["ALIVE_csarRetakeID", nil];
        };
    } forEach (_pilots select {!isNull _x});

    // a pilot the other side's task still holds stays with it
    ["retirePilots", "", [_pilots select {!isNull _x && {alive _x} && {[_x, _rootID] call _fnc_dropClaim}}, _mode], [], false] call ALIVE_fnc_taskCSAR;
};

// A chat line that may be missing from an older Tasks.hpp falls back to another.
private _fnc_chat = {
    params ["_code", "_fallback", "_dialog", "_side", "_players"];

    if !(_code in (_dialog select 1)) then {_code = _fallback};
    if !(_code in (_dialog select 1)) exitWith {};
    [_code, _dialog, _side, _players] call ALIVE_fnc_taskCreateRadioBroadcastForPlayers;
};

// What a step is waiting for, in the RPT: once, and again only when what is missing changes (#1341)
private _fnc_waiting = {
    params ["_taskParams", "_key", "_line"];

    if (([_taskParams, "waitingFor", []] call ALIVE_fnc_hashGet) isEqualTo _key) exitWith {};
    [_taskParams, "waitingFor", _key] call ALIVE_fnc_hashSet;
    _line call ALiVE_fnc_Dump;
};

// how far the task's nearest player is from a spot, measured as the task measures it; -1 with none of them in the game
private _fnc_nearestPlayer = {
    params ["_spot", "_taskPlayers"];

    private _near = -1;
    {
        private _player = [_x] call ALIVE_fnc_getPlayerByUID;
        if !(isNull _player) then {
            private _distance = (position _player) distance _spot;
            if (_near < 0 || {_distance < _near}) then {_near = _distance};
        };
    } forEach _taskPlayers;
    round _near
};

// taken by the hold action, and no player left in the group that has him
private _fnc_leftBehind = {
    params ["_unit"];
    _unit getVariable ["ALIVE_csarRescued", false] && {((units group _unit) findIf {isPlayer _x}) < 0}
};

// each crew member with what matters for the task, for the RPT
private _fnc_crewReport = {
    params ["_pilots", ["_spot", []]];

    _pilots apply {
        if (isNull _x) then {"gone"} else {
            private _about = [];
            if (!alive _x) then {_about pushBack "dead"} else {
                _about pushBack (["not taken", "taken"] select (_x getVariable ["ALIVE_csarRescued", false]));
                if ([_x] call _fnc_leftBehind) then {_about pushBack "no player in the group"};
                if (lifeState _x == "INCAPACITATED" || {_x getVariable ["ACE_isUnconscious", false]}) then {_about pushBack "unconscious"};
                if !(isNull objectParent _x) then {_about pushBack format ["in %1", typeOf objectParent _x]};
            };
            if (_spot isNotEqualTo []) then {_about pushBack format ["%1 m away", round (_x distance2D _spot)]};
            format ["%1 (%2)", _x, _about joinString ", "]
        }
    }
};

switch (_taskState) do {

    // ---- the ejection watcher --------------------------------------------------
    case "watchTick": {
        if (!isServer || {isNil "ALIVE_taskHandler"}) exitWith {};

        if (isNil "ALiVE_c2istar_csarTracked") then {
            // under a canopy: [unit, seenAt, hullKey, class, groundTicks, sideText]
            ALiVE_c2istar_csarTracked = [];
            // landed and held, waiting for an offer: [unit, landedAt, hullKey, class, sideText]
            ALiVE_c2istar_csarLanded = [];
            // offered: [unit, rootTaskID, offeredAt]
            ALiVE_c2istar_csarOffered = [];
            // flying with a crew, for a crash nobody ejects from:
            // hullKey -> [aircraft, class, sideText, crew, tail, lastFlyingAt, downAt]
            ALiVE_c2istar_csarAirframes = createHashMap;
            // side text -> [rootTaskID, offeredAt], one open rescue per side
            ALiVE_c2istar_csarOpen = createHashMap;
            ALiVE_c2istar_csarCount = 0;
        };

        private _now = call ALiVE_fnc_taskTime;
        private _timeout = missionNamespace getVariable ["ALIVE_taskCsarTimeout", CSAR_DEFAULT_TIMEOUT];
        if !(_timeout isEqualType 0) then {_timeout = CSAR_DEFAULT_TIMEOUT};
        _timeout = _timeout max CSAR_MIN_TIMEOUT;
        private _autoOff = !isNil "ALiVE_c2istar_autoPlayerTasks" && {!ALiVE_c2istar_autoPlayerTasks};

        private _taskKeys = ([ALIVE_taskHandler, "tasks", ["", [], [], nil]] call ALIVE_fnc_hashGet) select 1;

        // [ok, players, enemyFaction] for a side text. The side must have
        // somebody taking tasks and must not be set to generate none.
        private _fnc_sideGate = {
            params ["_sideText"];

            private _autoSides = [ALIVE_taskHandler, "autoGenerateSides", ["", [], [], ""]] call ALIVE_fnc_hashGet;
            private _mode = [_autoSides, _sideText, ["None", ""]] call ALIVE_fnc_hashGet;
            if ((_mode select 0) == "None") exitWith {[false, [[], []], ""]};

            private _players = ["getAutoOrderSidePlayers", [_sideText]] call ALiVE_fnc_playerOrders;
            if (isNil "_players" || {!(_players isEqualType [])} || {count _players < 2}) then {_players = [[], []]};

            private _testSides = missionNamespace getVariable ["ALiVE_c2istar_csarTestSides", []];
            private _testSide = _testSides isEqualType [] && {_sideText in _testSides};

            if (((_players select 0) isEqualTo []) && {!_testSide}) exitWith {[false, _players, ""]};

            [true, _players, _mode param [1, ""]]
        };

        // [ok, players, enemyFaction, taskSideText] for a downed pilot of this side: a rescue for his own
        // side, or with C2ISTAR's Capture Enemy Pilots, a capture for a hostile side when his own can't
        // take a rescue (AshTray on Discord)
        private _fnc_offerGate = {
            params ["_sideText"];

            private _gate = [_sideText] call _fnc_sideGate;
            if (_gate select 0) exitWith {_gate + [_sideText]};
            if !((missionNamespace getVariable ["ALIVE_taskCsarCaptureEnemy", false]) isEqualTo true) exitWith {_gate + [""]};

            private _own = [_sideText] call ALIVE_fnc_sideTextToObject;
            private _found = _gate + [""];
            {
                private _other = [_x] call _fnc_sideText;
                if (_other != _sideText && {(_x getFriend _own) < 0.6}) then {
                    private _otherGate = [_other] call _fnc_sideGate;
                    if (_otherGate select 0) then {
                        _found = _otherGate + [_other];
                        break;
                    };
                };
            } forEach [west, east, resistance];

            _found
        };

        // [allowed, chance] for an air commander's aircraft: its own task switch
        // and its chance of rescue, read off the module flying that faction.
        private _fnc_atoTerms = {
            params ["_faction", "_sideText"];

            // A module flying this faction first, else one on this side, else
            // the module's own default of always offering.
            private _byFaction = [];
            private _bySide = [];
            {
                private _kernel = _x getVariable ["ALiVE_mil_ato_kernel", []];
                if ([_kernel] call ALIVE_fnc_isHash) then {
                    private _atoTask = [_kernel, "task", []] call ALIVE_fnc_hashGet;
                    if ([_atoTask] call ALIVE_fnc_isHash) then {
                        private _chance = [_atoTask, "chanceOfRescue", 1] call ALIVE_fnc_hashGet;
                        if !(_chance isEqualType 0) then {_chance = 1};
                        private _terms = [([_atoTask, "generateTasks", false] call ALIVE_fnc_hashGet) isEqualTo true, _chance];

                        if (_byFaction isEqualTo [] && {([_atoTask, "faction", ""] call ALIVE_fnc_hashGet) == _faction}) then {_byFaction = _terms};
                        if (_bySide isEqualTo [] && {([_atoTask, "side", ""] call ALIVE_fnc_hashGet) == _sideText}) then {_bySide = _terms};
                    };
                };
            } forEach (entities "ALiVE_mil_ATO");

            switch (true) do {
                case (!(_byFaction isEqualTo [])): {_byFaction};
                case (!(_bySide isEqualTo [])): {_bySide};
                default {[true, 1]};
            }
        };

        // Out of the profile system and into a group of his own, in this order:
        // a pilot left in his aircraft's group runs off once he lands (330-410 m
        // in two minutes), in an empty group he stays where he is.
        private _fnc_releasePilot = {
            params ["_unit"];

            private _grp = createGroup [side group _unit, true];
            if (isNull _grp) exitWith {grpNull};

            [_unit] joinSilent _grp;
            _grp setVariable ["ALIVE_profileIgnore", true, true];

            private _profileID = _unit getVariable ["profileID", ""];
            if (_profileID isEqualType "" && {_profileID != ""} && {!isNil "ALIVE_profileHandler"}) then {
                private _profile = [ALIVE_profileHandler, "getProfile", _profileID] call ALIVE_fnc_profileHandler;
                if (!isNil "_profile") then {
                    // false means the profile is now empty
                    private _hasUnits = [_profile, "handleDeath", _unit] call ALiVE_fnc_profileEntity;
                    if (!isNil "_hasUnits" && {_hasUnits isEqualTo false}) then {
                        [ALIVE_profileHandler, "unregisterProfile", _profile] call ALIVE_fnc_profileHandler;
                    };
                };
            };

            _unit setVariable ["profileID", nil, true];
            _unit setVariable ["profileIndex", nil, true];
            // Kept on the server: the AI distributor hands any server group
            // without this flag to a headless client, mid hold.
            _unit setVariable ["ALiVE_ignore_HC", true, true];

            _grp
        };

        private _fnc_untrack = {
            params ["_unit", "_why"];

            if !(isNull _unit) then {
                _unit setVariable ["ALIVE_csarTracked", nil, true];
                _unit setVariable ["ALIVE_csarHeld", nil, true];
                _unit setVariable ["ALIVE_csarTaskID", nil, true];
            };
            ["C2ISTAR - Task CSAR - %1 no longer followed: %2", _unit, _why] call ALiVE_fnc_dump;
        };

        // A pilot already out of the profile system who will get no task: the
        // profile system will never clear him, so he is held and removed a
        // minute later, the same way a finished task's pilots are.
        private _fnc_dropPilot = {
            params ["_unit", "_why"];

            [_unit, _why] call _fnc_untrack;
            if (!isNull _unit && {alive _unit}) then {
                ["retirePilots", "", [[_unit], "retire"], [], false] call ALIVE_fnc_taskCSAR;
            };
        };

        // Rescue Downed Air Crews (#1159): a crew nobody can be tasked to rescue goes to its own AI Commander when one
        // has the setting on. It takes them out of the profile system only once a commander has accepted them.
        private _fnc_toCommander = {
            params ["_men", "_sideText", "_class", "_hullKey", ["_tail", ""]];
            if !(missionNamespace getVariable ["ALiVE_opcom_rescueAirCrews", false]) exitWith {};
            _men = _men select {!isNull _x && {alive _x} && {!isPlayer _x}};
            if (_men isEqualTo []) exitWith {};
            if ((_tail isEqualType "" && {_tail != ""}) || {(_men findIf {_x getVariable ["ALiVE_mil_ato_crew", false]}) > -1}) then {
                private _terms = [faction (_men select 0), _sideText] call _fnc_atoTerms;
                if ((random 1) >= (_terms select 1)) then {_men = []};
            };
            if (_men isEqualTo []) exitWith {
                ["C2ISTAR - Task CSAR - %1 came down, air commander rolled no rescue by the AI Commander", _class] call ALiVE_fnc_dump;
            };
            private _took = [[], "rescueCrew", [_men, _sideText, _class, _hullKey]] call ALiVE_fnc_OPCOM;
            if !(_took isEqualTo true) exitWith {};
            { [_x] call _fnc_releasePilot } forEach _men;
        };

        // A man under a canopy or in an ejection seat. Only somebody seen in a
        // plane's crew seat a moment ago is a pilot; paratroopers never are.
        private _fnc_considerPilot = {
            params ["_unit"];

            private _seat = _unit getVariable ["ALIVE_csarSeat", []];
            if (_seat isEqualTo [] || {(_now - (_seat select 0)) > CSAR_SEAT_WINDOW}) exitWith {};
            if (((units group _unit) findIf {isPlayer _x}) > -1) exitWith {};

            _unit setVariable ["ALIVE_csarSeen", true];
            _seat params ["", "_hullKey", "_class", "_tail"];
            private _sideText = [side group _unit] call _fnc_sideText;
            // No task can be offered: his own AI Commander may send for him, else he is left in his profile.
            if (_autoOff) exitWith {[[_unit], _sideText, _class, _hullKey, _tail] call _fnc_toCommander};

            private _offerGate = [_sideText] call _fnc_offerGate;
            if !(_offerGate select 0) exitWith {[[_unit], _sideText, _class, _hullKey, _tail] call _fnc_toCommander};

            // The air commander's own aircraft keep its chance of rescue; a capture has no such roll.
            private _isATO = ((_offerGate select 3) == _sideText) && {(_tail isEqualType "" && {_tail != ""}) || {_unit getVariable ["ALiVE_mil_ato_crew", false]}};
            if (_isATO) then {
                private _terms = [faction _unit, _sideText] call _fnc_atoTerms;
                if (!(_terms select 0) || {(random 1) >= (_terms select 1)}) then {_isATO = "refused"};
            };
            if (_isATO isEqualTo "refused") exitWith {
                ["C2ISTAR - Task CSAR - %1 ejected from %2, air commander rolled no rescue", _unit, _class] call ALiVE_fnc_dump;
            };

            private _grp = [_unit] call _fnc_releasePilot;
            if (isNull _grp) exitWith {};

            _unit setVariable ["ALIVE_csarTracked", true, true];
            _unit setVariable ["ALIVE_csarAircraft", _class, true];
            // papers that say who he is, found on him by whoever reaches him
            [_unit, "STR_ALIVE_TARGETID_PILOT"] call ALiVE_fnc_giveTargetPapers;

            ALiVE_c2istar_csarTracked pushBack [_unit, _now, _hullKey, _class, 0, _sideText];

            ["C2ISTAR - Task CSAR - %1 (%2) ejected from %3, following him down", _unit, _sideText, _class] call ALiVE_fnc_dump;
        };

        // On the ground: move him off bad ground if he must, hold him, queue him.
        private _fnc_onLanded = {
            params ["_entry"];
            _entry params ["_unit", "", "_hullKey", "_class", "", "_sideText"];

            if !(([_sideText] call _fnc_offerGate) select 0) exitWith {
                [_unit, "nobody on his side to rescue him or on the other side to capture him"] call _fnc_dropPilot;
            };

            // Down still strapped in his seat or chute: out of it first.
            if !(isNull objectParent _unit) then {
                if (local _unit) then {moveOut _unit} else {[_unit] remoteExecCall ["moveOut", _unit]};
            };

            private _spot = ["findRestSpot", "", [getPosATL _unit, _unit], [], false] call ALIVE_fnc_taskCSAR;
            if (_spot isEqualTo []) exitWith {
                [_unit, "no safe ground within reach"] call _fnc_dropPilot;
            };

            if ((_spot distance2D _unit) > 0.5) then {
                _unit setPosATL _spot;
            };

            _unit setVariable ["ALIVE_csarHeld", true, true];
            ["pilotHold", "", [_unit], [], false] remoteExec ["ALIVE_fnc_taskCSAR", _unit];

            ALiVE_c2istar_csarLanded pushBack [_unit, _now, _hullKey, _class, _sideText];

            ["C2ISTAR - Task CSAR - %1 landed alive at %2", _unit, _spot] call ALiVE_fnc_dump;
        };

        // ---- 1. crew seats of every live plane
        {
            private _veh = _x;
            if (alive _veh && {_veh isKindOf "Plane"} && {!unitIsUAV _veh}) then {
                private _hullKey = _veh call BIS_fnc_netId;
                private _class = typeOf _veh;
                private _tail = _veh getVariable ["ALiVE_mil_ato_tail", ""];
                {
                    _x params ["_unit", "_role", "", "", ["_personTurret", false]];
                    // Person turrets are FFV seats; profile passengers sit in them.
                    if (alive _unit && {!isPlayer _unit} && {!_personTurret} && {(toLower _role) in ["driver", "gunner", "commander", "turret"]}) then {
                        _unit setVariable ["ALIVE_csarSeat", [_now, _hullKey, _class, _tail]];
                    };
                } forEach (fullCrew _veh);
            };
        } forEach vehicles;

        // ---- 1b. aircraft that come down with their crew aboard, with CSAR Starts At The Crash Site on
        if ((missionNamespace getVariable ["ALIVE_taskCsarCrashFirst", false]) isEqualTo true && {!_autoOff}) then {
            if (isNil "ALiVE_c2istar_csarAirframes") then {ALiVE_c2istar_csarAirframes = createHashMap};

            {
                private _veh = _x;
                if (alive _veh && {_veh isKindOf "Plane" || {_veh isKindOf "Helicopter"}} && {!unitIsUAV _veh}) then {
                    // the men flying it, not passengers in the back or in FFV seats
                    private _crew = ((fullCrew _veh) select {
                        _x params ["_unit", "_role", "", "", ["_personTurret", false]];
                        alive _unit && {!isPlayer _unit} && {!_personTurret} && {(toLower _role) in ["driver", "gunner", "commander", "turret"]}
                    }) apply {_x select 0};
                    if (_crew isNotEqualTo []
                        && {!isTouchingGround _veh}
                        && {((getPosATL _veh) select 2) > 5}
                        && {((units group (_crew select 0)) findIf {isPlayer _x}) == -1}
                    ) then {
                        private _hullKey = _veh call BIS_fnc_netId;
                        private _known = ALiVE_c2istar_csarAirframes getOrDefault [_hullKey, []];
                        // the crew seen aboard in flight, kept across ticks so men killed in the air still count
                        private _all = _known param [3, []];
                        { _all pushBackUnique _x } forEach _crew;
                        ALiVE_c2istar_csarAirframes set [_hullKey, [_veh, typeOf _veh, [side group (_crew select 0)] call _fnc_sideText, _all, _veh getVariable ["ALiVE_mil_ato_tail", ""], _now, -1]];
                    };
                };
            } forEach vehicles;

            {
                private _hullKey = _x;
                _y params ["_veh", "_class", "_sideText", "_crew", "_tail", "_flyingAt", "_downAt"];

                // gone with the profile system, or never came to rest
                if (isNull _veh || {(_now - _flyingAt) > (CSAR_CRASH_WINDOW + CSAR_CRASH_SETTLE * 4)}) then {
                    ALiVE_c2istar_csarAirframes deleteAt _hullKey;
                    continue
                };
                if (_flyingAt == _now) then {continue};

                // landed whole, or still on its way down
                private _wrecked = !alive _veh || {!canMove _veh};
                if (!_wrecked) then {
                    if ((_now - _flyingAt) > CSAR_CRASH_WINDOW) then {ALiVE_c2istar_csarAirframes deleteAt _hullKey};
                    continue
                };

                // let it come to rest first, so the crew in it have lived or died
                if (_downAt < 0) then {
                    private _pos = getPosATL _veh;
                    if ((speed _veh) < 3 && {isTouchingGround _veh || {(_pos select 2) < 2} || {surfaceIsWater _pos}}) then {
                        (ALiVE_c2istar_csarAirframes get _hullKey) set [6, _now];
                    };
                    continue
                };
                if ((_now - _downAt) < CSAR_CRASH_SETTLE) then {continue};
                ALiVE_c2istar_csarAirframes deleteAt _hullKey;

                // a crew that got out by seat or canopy is the ejection watcher's
                private _aboard = _crew select {!isNull _x};
                if (_aboard isEqualTo [] || {(_aboard findIf {(_x getVariable ["ALIVE_csarSeen", false]) || {_x getVariable ["ALIVE_csarTracked", false]}}) > -1}) then {continue};

                private _survivors = _aboard select {alive _x && {(_x distance2D _veh) <= CSAR_CRASH_RADIUS} && {!isPlayer _x}};

                // a rescue only: the side must be taking tasks, one rescue per side at a time
                private _gate = [_sideText] call _fnc_sideGate;
                if !(_gate select 0) then {
                    ["C2ISTAR - Task CSAR - %1 came down with %2 of %3 crew alive, nobody on %4 to send", _class, count _survivors, count _aboard, _sideText] call ALiVE_fnc_dump;
                    [_survivors, _sideText, _class, _hullKey, _tail] call _fnc_toCommander;
                    continue
                };
                private _open = ALiVE_c2istar_csarOpen getOrDefault [_sideText, ["", -1e9]];
                if (((_open select 0) in _taskKeys) || {(_now - (_open select 1)) < CSAR_OFFER_GRACE}) then {
                    ["C2ISTAR - Task CSAR - %1 came down, %2 already has a rescue open", _class, _sideText] call ALiVE_fnc_dump;
                    continue
                };
                if ((_tail isEqualType "" && {_tail != ""}) || {(_aboard findIf {_x getVariable ["ALiVE_mil_ato_crew", false]}) > -1}) then {
                    private _terms = [faction (_aboard select 0), _sideText] call _fnc_atoTerms;
                    if (!(_terms select 0) || {(random 1) >= (_terms select 1)}) then {_gate = "refused"};
                };
                if (_gate isEqualTo "refused") then {
                    ["C2ISTAR - Task CSAR - %1 came down, air commander rolled no rescue", _class] call ALiVE_fnc_dump;
                    continue
                };

                // the survivors leave the AI Commander for the rescue: out of the wreck, held where they are
                private _held = [];
                {
                    private _unit = _x;
                    if !(isNull objectParent _unit) then {
                        if (local _unit) then {moveOut _unit} else {[_unit] remoteExecCall ["moveOut", _unit]};
                    };
                    private _spot = ["findRestSpot", "", [getPosATL _unit, _unit], [], false] call ALIVE_fnc_taskCSAR;
                    if (_spot isNotEqualTo []) then {
                        private _grp = [_unit] call _fnc_releasePilot;
                        if !(isNull _grp) then {
                            if ((_spot distance2D _unit) > 0.5) then {_unit setPosATL _spot};
                            _unit setVariable ["ALIVE_csarTracked", true, true];
                            _unit setVariable ["ALIVE_csarAircraft", _class, true];
                            [_unit, "STR_ALIVE_TARGETID_PILOT"] call ALiVE_fnc_giveTargetPapers;
                            _unit setVariable ["ALIVE_csarHeld", true, true];
                            ["pilotHold", "", [_unit], [], false] remoteExec ["ALIVE_fnc_taskCSAR", _unit];
                            _held pushBack _unit;
                        };
                    };
                } forEach _survivors;

                // none alive: the dead crew are the task's, and reaching the wreck ends it
                private _group = [_held, _aboard select {!alive _x}] select (_held isEqualTo []);
                if (_group isEqualTo []) then {continue};
                ALiVE_c2istar_csarCount = ALiVE_c2istar_csarCount + 1;
                private _rootID = format ["CSAR_%1_%2_%3", _sideText, floor _now, ALiVE_c2istar_csarCount];
                { _x setVariable ["ALIVE_csarTaskID", _rootID, true]; } forEach _group;

                private _taskData = [
                    _rootID, "C2ISTAR", _sideText, faction (_aboard select 0), "CSAR", "NULL",
                    getPosATL ([_held param [0, objNull], _veh] select (_held isEqualTo [])), _gate select 1, _gate select 2, "Y", "Side",
                    [_group apply {_x call BIS_fnc_netId}, _hullKey, true]
                ];
                private _event = ["TASK_GENERATE", _taskData, "C2ISTAR"] call ALIVE_fnc_event;
                [ALIVE_eventLog, "addEvent", _event] call ALIVE_fnc_eventLog;

                ALiVE_c2istar_csarOpen set [_sideText, [_rootID, _now]];
                { ALiVE_c2istar_csarOffered pushBack [_x, _rootID, _now]; } forEach _held;

                ["C2ISTAR - Task CSAR - %1 came down with its crew, %2 of %3 alive, rescue %4 offered to %5", _class, count _held, count _aboard, _rootID, _sideText] call ALiVE_fnc_dump;
            } forEach +ALiVE_c2istar_csarAirframes;
        };

        // ---- 1b. a rescue ended from the tablet ------------------------------------
        // A player can set the rescue, or one of its stages, to Succeeded, Failed or Canceled with the tablet's Edit.
        // That stops its stages being run, so the task's own end never came: the pilot stayed held where he was, no
        // finished record was written for an AI Commander waiting on it, a stage-only change left the rescue at
        // Assigned for good, and while it stayed listed no other pilot of that side was offered a rescue. Only a
        // state set from outside the stages counts: the task handler notes those (ALiVE_c2istar_taskEndedByHand),
        // so the handover from one stage to the next, however slow under load, is never taken for one. The end is
        // then run here as its stages would run it.
        if (isNil "ALiVE_c2istar_taskEndedByHand") then {ALiVE_c2istar_taskEndedByHand = createHashMap};
        // notes for tasks that are gone, of any type, go
        { if !(_x in _taskKeys) then {ALiVE_c2istar_taskEndedByHand deleteAt _x} } forEach (keys ALiVE_c2istar_taskEndedByHand);
        private _managed = [ALIVE_taskHandler, "managedTaskParams", ["", [], [], nil]] call ALIVE_fnc_hashGet;
        {
            private _rootID = _x;
            private _root = [ALIVE_taskHandler, "getTask", _rootID] call ALIVE_fnc_taskHandler;
            if (isNil "_root" || {!(_root isEqualType [])} || {count _root < 13}) then {continue};
            if ((([ALIVE_taskHandler, "parseTaskSource", _root select 12] call ALIVE_fnc_taskHandler) param [1, ""]) != "CSAR") then {continue};

            private _tParams = [_managed, _rootID] call ALIVE_fnc_hashGet;
            private _ids = ([_tParams, "taskIDs", [_rootID]] call ALIVE_fnc_hashGet) select {_x != _rootID};
            private _stages = _ids apply {[ALIVE_taskHandler, "getTask", _x] call ALIVE_fnc_taskHandler} select {!isNil "_x" && {_x isEqualType []}};
            private _active = ([ALIVE_taskHandler, "activeTasks", ["", [], [], nil]] call ALIVE_fnc_hashGet) select 1;
            private _ended = ["Succeeded", "Failed", "Canceled"];
            private _state = "";
            if ((_root select 8) in _ended) then {
                _state = _root select 8;
            } else {
                // no stage still running, and one of them ended by hand
                if ((_ids findIf {_x in _active}) < 0) then {
                    private _i = _stages findIf {(_x select 8) in _ended};
                    if (_i > -1) then {_state = (_stages select _i) select 8};
                };
            };
            if (_state == "") then {continue};
            // set by hand, not by its own stages
            private _byHand = ([_rootID] + _ids) select {_x in ALiVE_c2istar_taskEndedByHand};
            if (_byHand isEqualTo []) then {continue};

            // The stages' own end: markers and strobes off, the pilots retired (a rescue that succeeded) or
            // removed, as the stages do, every stage and the rescue itself ended, the finished record, then the
            // task deleted, which is what lets the next pilot of that side be offered a rescue.
            { [(_x select 7) select 0, _x select 0] call ALIVE_fnc_taskDeleteMarkersForPlayers } forEach _stages;
            [_tParams, ["delete", "retire"] select (_state == "Succeeded")] call _fnc_cleanupTask;
            {
                if !((_x select 8) in _ended) then {
                    _x set [8, _state]; _x set [10, "N"];
                    [ALIVE_taskHandler, "updateTask", _x] call ALIVE_fnc_taskHandler;
                    [ALIVE_taskHandler, "updateTaskState", _x] call ALIVE_fnc_taskHandler;
                };
            } forEach _stages;
            _root set [8, _state]; _root set [10, "N"];
            [ALIVE_taskHandler, "updateTask", _root] call ALIVE_fnc_taskHandler;
            [ALIVE_taskHandler, "updateTaskState", _root] call ALIVE_fnc_taskHandler;
            private _finished = missionNamespace getVariable ["ALiVE_c2istar_finishedTasks", createHashMap];
            _finished set [_rootID, _state];
            ALiVE_c2istar_finishedTasks = _finished;
            [ALIVE_taskHandler, "TASK_DELETE", [_rootID, _root select 1, _root select 2]] call ALIVE_fnc_taskHandler;
            { ALiVE_c2istar_taskEndedByHand deleteAt _x } forEach _byHand;
            ["C2ISTAR - Task CSAR - %1 set to %2 from the tablet: ended as its stages would end it, pilots %3", _rootID, _state, ["removed", "retired"] select (_state == "Succeeded")] call ALiVE_fnc_dump;
        } forEach +(_managed select 1);

        // ---- 2. men in an ejection seat or under a canopy
        {
            private _carrier = _x;
            if (_carrier isKindOf "ParachuteBase" || {_carrier isKindOf "Ejection_Seat_Base_F"}) then {
                {
                    if (alive _x && {!isPlayer _x} && {!(_x getVariable ["ALIVE_csarSeen", false])}) then {
                        [_x] call _fnc_considerPilot;
                    };
                } forEach (crew _carrier);
            };
        } forEach vehicles;

        // ---- 3. follow them down
        private _airborne = [];
        {
            private _entry = _x;
            _entry params ["_unit", "_seenAt", "", "", "_groundTicks"];

            if (isNull _unit || {!alive _unit}) then {
                [_unit, "died before landing"] call _fnc_untrack;
            } else {
                private _pos = getPosATL _unit;
                private _carrier = objectParent _unit;
                // Two ticks in a row, because there is a moment between the seat
                // and the canopy when he is in nothing at all. A seat or chute
                // that reaches the ground with him still in it counts too.
                private _onGround = if (isNull _carrier) then {
                    isTouchingGround _unit
                    || {(_pos select 2) < 2}
                    || {surfaceIsWater _pos && {((getPosASLW _unit) select 2) < 2}}
                } else {
                    (_carrier isKindOf "ParachuteBase" || {_carrier isKindOf "Ejection_Seat_Base_F"})
                    && {isTouchingGround _carrier || {((getPosATL _carrier) select 2) < 1}}
                };

                if (_onGround) then {
                    _entry set [4, _groundTicks + 1];
                    if ((_groundTicks + 1) >= 2) then {
                        [_entry] call _fnc_onLanded;
                    } else {
                        _airborne pushBack _entry;
                    };
                } else {
                    _entry set [4, 0];
                    if ((_now - _seenAt) > CSAR_TRACK_LIMIT) then {
                        [_unit, "never reached the ground"] call _fnc_dropPilot;
                    } else {
                        _airborne pushBack _entry;
                    };
                };
            };
        } forEach ALiVE_c2istar_csarTracked;
        ALiVE_c2istar_csarTracked = _airborne;

        // ---- 4. offer the landed, one rescue per side at a time
        private _waiting = [];
        private _handled = [];

        {
            _x params ["_leader", "_landedAt", "_hullKey", "_class", "_sideText"];

            if (_leader in _handled) then {continue};

            if (isNull _leader || {!alive _leader}) then {
                _handled pushBack _leader;
                [_leader, "died before a rescue was offered"] call _fnc_untrack;
                continue
            };

            // his crewmates who came down close by
            private _crew = ALiVE_c2istar_csarLanded select {
                (_x select 2) == _hullKey
                && {!((_x select 0) in _handled)}
                && {alive (_x select 0)}
                && {((_x select 0) distance2D _leader) <= CSAR_CREW_RADIUS}
                && {((_x select 1) - _landedAt) <= CSAR_CREW_WINDOW}
            };
            private _group = _crew apply {_x select 0};
            if !(_leader in _group) then {_group = [_leader] + _group};
            _handled append _group;

            private _crewAirborne = (ALiVE_c2istar_csarTracked findIf {(_x select 2) == _hullKey}) > -1;
            private _gate = [_sideText] call _fnc_offerGate;
            // the side the task goes to: his own for a rescue, the other for a capture
            private _taskSideText = _gate select 3;
            private _open = ALiVE_c2istar_csarOpen getOrDefault [_taskSideText, ["", -1e9]];
            private _busy = ((_open select 0) in _taskKeys) || {(_now - (_open select 1)) < CSAR_OFFER_GRACE};

            private _giveUp = _autoOff || {(_now - _landedAt) > _timeout};
            private _wait = (_crewAirborne && {(_now - _landedAt) < CSAR_CREW_WINDOW}) || {_busy} || {!(_gate select 0)};

            if (_giveUp) then {
                {
                    [_x, "no rescue was offered in time"] call _fnc_dropPilot;
                } forEach _group;
            } else {
                if (_wait) then {
                    _waiting append (ALiVE_c2istar_csarLanded select {(_x select 0) in _group});
                } else {
                    ALiVE_c2istar_csarCount = ALiVE_c2istar_csarCount + 1;
                    private _rootID = format ["CSAR_%1_%2_%3", _taskSideText, floor _now, ALiVE_c2istar_csarCount];
                    private _netIDs = _group apply {_x call BIS_fnc_netId};

                    // a capture is the capturing side's task, in a player's faction from that side
                    private _fnc_captureFaction = {
                        params ["_captureSideText"];
                        private _taskSideObj = [_captureSideText] call ALIVE_fnc_sideTextToObject;
                        private _players = allPlayers select {(side group _x) == _taskSideObj && {!(_x isKindOf "HeadlessClient_F")}};
                        if (_players isEqualTo []) then {
                            // only a test side has nobody on it: any faction of that side
                            private _sideNo = [_taskSideObj] call ALIVE_fnc_sideObjectToNumber;
                            private _cfg = (format ["getNumber (_x >> 'side') == %1", _sideNo]) configClasses (configFile >> "CfgFactionClasses");
                            if (_cfg isEqualTo []) then {""} else {configName (_cfg select 0)}
                        } else {faction (_players select 0)}
                    };
                    private _taskFaction = faction _leader;
                    if (_taskSideText != _sideText) then {_taskFaction = [_taskSideText] call _fnc_captureFaction};

                    { _x setVariable ["ALIVE_csarTaskID", _rootID, true]; } forEach _group;

                    private _taskData = [
                        _rootID, "C2ISTAR", _taskSideText, _taskFaction, "CSAR", "NULL",
                        getPosATL _leader, _gate select 1, _gate select 2, "Y", "Side",
                        [_netIDs, _hullKey]
                    ];

                    private _event = ["TASK_GENERATE", _taskData, "C2ISTAR"] call ALIVE_fnc_event;
                    [ALIVE_eventLog, "addEvent", _event] call ALIVE_fnc_eventLog;

                    ALiVE_c2istar_csarOpen set [_taskSideText, [_rootID, _now]];
                    { ALiVE_c2istar_csarOffered pushBack [_x, _rootID, _now]; } forEach _group;

                    ["C2ISTAR - Task CSAR - %1 %2 offered to %3 for %4 (%5)", ["capture", "rescue"] select (_taskSideText == _sideText), _rootID, _taskSideText, _group, _class] call ALiVE_fnc_dump;

                    // Both sides race (A. Ares on Discord): a rescue for his own side, and a capture for a
                    // hostile side with players and no capture or rescue of its own open
                    if (_taskSideText == _sideText && {(missionNamespace getVariable ["ALIVE_taskCsarCaptureRace", false]) isEqualTo true}) then {
                        private _own = [_sideText] call ALIVE_fnc_sideTextToObject;
                        private _race = [];
                        {
                            private _other = [_x] call _fnc_sideText;
                            if (_other != _sideText && {(_x getFriend _own) < 0.6}) then {
                                private _otherGate = [_other] call _fnc_sideGate;
                                private _otherOpen = ALiVE_c2istar_csarOpen getOrDefault [_other, ["", -1e9]];
                                if ((_otherGate select 0) && {!((_otherOpen select 0) in _taskKeys)} && {(_now - (_otherOpen select 1)) >= CSAR_OFFER_GRACE}) then {
                                    _race = _otherGate + [_other];
                                    break;
                                };
                            };
                        } forEach [west, east, resistance];

                        if (_race isEqualTo []) exitWith {
                            ["C2ISTAR - Task CSAR - %1: no hostile side free to race for %2", _rootID, _group] call ALiVE_fnc_dump;
                        };

                        private _raceSide = _race select 3;
                        ALiVE_c2istar_csarCount = ALiVE_c2istar_csarCount + 1;
                        private _captureID = format ["CSAR_%1_%2_%3", _raceSide, floor _now, ALiVE_c2istar_csarCount];
                        { _x setVariable ["ALIVE_csarCaptureID", _captureID, true]; } forEach _group;

                        private _captureData = [
                            _captureID, "C2ISTAR", _raceSide, [_raceSide] call _fnc_captureFaction, "CSAR", "NULL",
                            getPosATL _leader, _race select 1, _race select 2, "Y", "Side",
                            [_netIDs, _hullKey]
                        ];
                        private _captureEvent = ["TASK_GENERATE", _captureData, "C2ISTAR"] call ALIVE_fnc_event;
                        [ALIVE_eventLog, "addEvent", _captureEvent] call ALIVE_fnc_eventLog;

                        ALiVE_c2istar_csarOpen set [_raceSide, [_captureID, _now]];
                        { ALiVE_c2istar_csarOffered pushBack [_x, _captureID, _now]; } forEach _group;

                        ["C2ISTAR - Task CSAR - capture %1 offered to %2 for %3, racing rescue %4", _captureID, _raceSide, _group, _rootID] call ALiVE_fnc_dump;
                    };
                };
            };
        } forEach ALiVE_c2istar_csarLanded;
        ALiVE_c2istar_csarLanded = _waiting;

        // ---- 5. pilots whose task has gone
        private _offered = [];
        {
            _x params ["_unit", "_rootID", "_offeredAt"];

            if (isNull _unit) then {continue};

            if (_rootID in _taskKeys) then {
                _offered pushBack _x;
                continue
            };

            // with a race, the other side's task may still hold him
            private _claimed = _rootID in [_unit getVariable ["ALIVE_csarTaskID", ""], _unit getVariable ["ALIVE_csarCaptureID", ""]];
            // let go of by its own task when it ended, so the other side's task has him
            if (!_claimed) then {continue};

            if (_rootID in (_unit getVariable ["ALIVE_csarLiveIDs", []])) then {
                if ((_unit getVariable ["ALIVE_csarRetakeID", ""]) == _rootID) then {
                    _unit setVariable ["ALIVE_csarRetakeBy", "", true];
                    _unit setVariable ["ALIVE_csarRetakeID", nil];
                };
                // The task existed and is now gone, cancelled or deleted by some
                // other route than its own stages: a pilot still held goes too.
                if !([_unit, _rootID] call _fnc_dropClaim) then {continue};
                if (alive _unit && {_unit getVariable ["ALIVE_csarHeld", false]} && {!(_unit getVariable ["ALIVE_csarRetiring", false])}) then {
                    ["retirePilots", "", [[_unit], "delete"], [], false] call ALIVE_fnc_taskCSAR;
                    ["C2ISTAR - Task CSAR - %1 removed, rescue %2 no longer exists", _unit, _rootID] call ALiVE_fnc_dump;
                };
                continue
            };

            if ((_now - _offeredAt) < CSAR_OFFER_GRACE) then {
                _offered pushBack _x;
                continue
            };

            // The offer never became a task: the other side's task keeps him if it did
            if !([_unit, _rootID] call _fnc_dropClaim) then {
                ["C2ISTAR - Task CSAR - %1 was never created, %2 stays with the other side's task", _rootID, _unit] call ALiVE_fnc_dump;
                continue
            };
            [_unit, format ["rescue %1 was never created", _rootID]] call _fnc_dropPilot;
        } forEach ALiVE_c2istar_csarOffered;
        ALiVE_c2istar_csarOffered = _offered;
    };

    // ---- the nearest place a pilot can sit -------------------------------------
    // Where he landed if that will do; otherwise the smallest move: rings out to
    // 60 m, then a wider search to 150 m. From water, rings out to 400 m.
    case "findRestSpot": {
        private _pos = _task param [0, []];
        private _ignore = _task param [1, objNull];

        if !(_pos isEqualType [] && {count _pos >= 2}) exitWith {};
        _pos = [_pos select 0, _pos select 1, 0];

        private _fnc_spotOK = {
            params ["_spot", "_ignore"];

            if (surfaceIsWater _spot) exitWith {false};
            if (((surfaceNormal _spot) select 2) < 0.93) exitWith {false};
            if !((nearestObjects [_spot, ["House", "Building", "Wall"], 2]) isEqualTo []) exitWith {false};
            // a wreck or a vehicle, but not his own canopy or seat lying beside him
            private _vehicles = (nearestObjects [_spot, ["LandVehicle", "Air", "Ship"], 4]) select {
                _x != _ignore && {!(_x isKindOf "ParachuteBase")} && {!(_x isKindOf "Ejection_Seat_Base_F")}
            };
            if !(_vehicles isEqualTo []) exitWith {false};

            // anything solid from head height down into the ground; the terrain
            // itself comes back with no object and does not count
            private _hits = lineIntersectsSurfaces [
                AGLToASL (_spot vectorAdd [0, 0, 3]),
                AGLToASL (_spot vectorAdd [0, 0, -0.5]),
                _ignore, objNull, true, 3, "GEOM", "NONE"
            ];
            (_hits findIf {!isNull (_x select 2)}) == -1
        };

        private _fnc_ring = {
            params ["_centre", "_radius", "_count"];

            private _found = [];
            private _start = random 360;
            for "_i" from 0 to (_count - 1) do {
                private _spot = _centre getPos [_radius, _start + (_i * 360 / _count)];
                _spot = [_spot select 0, _spot select 1, 0];
                if ([_spot, _ignore] call _fnc_spotOK) exitWith {_found = _spot};
            };
            _found
        };

        private _spot = [];

        if !(surfaceIsWater _pos) then {
            if ([_pos, _ignore] call _fnc_spotOK) then {
                _spot = _pos;
            } else {
                private _radius = 5;
                while {_spot isEqualTo [] && {_radius <= 60}} do {
                    _spot = [_pos, _radius, 12] call _fnc_ring;
                    _radius = _radius + 5;
                };

                if (_spot isEqualTo []) then {
                    private _safe = [_pos, 0, CSAR_LAND_CAP, 2, 0, 0.25, 0, [], [[0, 0], [0, 0]]] call BIS_fnc_findSafePos;
                    if (_safe isEqualType [] && {count _safe >= 2}) then {
                        _safe = [_safe select 0, _safe select 1, 0];
                        if ((_safe distance2D _pos) <= CSAR_LAND_CAP && {[_safe, _ignore] call _fnc_spotOK}) then {
                            _spot = _safe;
                        };
                    };
                };
            };
        } else {
            private _radius = 20;
            while {_spot isEqualTo [] && {_radius <= CSAR_WATER_CAP}} do {
                _spot = [_pos, _radius, ((ceil (_radius * 2 * pi / 20)) max 12) min 72] call _fnc_ring;
                _radius = _radius + 20;
            };
        };

        _result = _spot;
    };

    // ---- where the pilot is local: stay put --------------------------------------
    case "pilotHold": {
        private _unit = _task param [0, objNull];
        private _hops = _task param [1, 0];

        if (isNull _unit || {!alive _unit}) exitWith {};

        // Ownership can move while the message travels; follow it a few times.
        if !(local _unit) exitWith {
            if (_hops < 3) then {
                ["pilotHold", "", [_unit, _hops + 1], [], false] remoteExec ["ALIVE_fnc_taskCSAR", _unit];
            };
        };

        { _unit disableAI _x; } forEach ["AUTOTARGET", "TARGET", "FSM", "MOVE", "PATH", "AUTOCOMBAT"];
        _unit allowFleeing 0;
        doStop _unit;
        _unit setUnitPos "MIDDLE";
        _unit setCaptive true;
        removeHeadgear _unit;
    };

    // ---- give the pilot his AI back ----------------------------------------------
    // After joinSilent the pilot only becomes local to his new leader a moment
    // later, so this waits for that before touching him.
    case "pilotRelease": {
        private _unit = _task param [0, objNull];
        private _hops = _task param [1, 0];

        if (isNull _unit) exitWith {};

        [_unit, _hops] spawn {
            params ["_unit", "_hops"];

            private _start = diag_tickTime;
            waitUntil {sleep 0.25; isNull _unit || {local _unit} || {(diag_tickTime - _start) > 10}};

            if (isNull _unit || {!alive _unit}) exitWith {};
            if !(local _unit) exitWith {
                if (_hops < 3) then {
                    ["pilotRelease", "", [_unit, _hops + 1], [], false] remoteExec ["ALIVE_fnc_taskCSAR", _unit];
                };
            };

            { _unit enableAI _x; } forEach ["AUTOTARGET", "TARGET", "FSM", "MOVE", "PATH", "AUTOCOMBAT"];
            // A detained enemy pilot is a prisoner: no weapons. Done here because removeAllWeapons only
            // works where he is local, and he only becomes the players' a moment after he joins them.
            if ((_unit getVariable ["ALIVE_csarForSide", ""]) != "" && {(_unit getVariable ["ALIVE_csarForSide", ""]) == (_unit getVariable ["ALIVE_csarTakenBy", ""])}) then { removeAllWeapons _unit };
            _unit setCaptive false;
            _unit setUnitPos "AUTO";
            // He still has the behaviour his aircraft's group flew with, which is CARELESS for
            // Combat Support CAS and the air commander's quiet aircraft, and a CARELESS man
            // ignores the enemy. He takes his new group's.
            _unit setCombatBehaviour (combatBehaviour (group _unit));
            // A pilot held with nothing in his hands sits in the panic kneel (ApanPknl..., hands on his head),
            // and nothing moves him out of it: he answers "roger" to every order and stays put, with all his AI
            // on (measured on a rescued A-10 pilot carrying an M9). Back to a normal stance, his gun in hand.
            if ((toLowerANSI (animationState _unit)) select [0, 4] == "apan") then {
                [_unit, ""] remoteExec ["switchMove", 0];
            };
            private _gun = [primaryWeapon _unit, handgunWeapon _unit] select (primaryWeapon _unit == "");
            if (_gun != "") then { _unit selectWeapon _gun };
            // A pilot usually outranks the players, so on joining he leads for a moment until the player is
            // made leader again (the hold action's selectLeader). Wait for that, then end the hold's doStop:
            // checked straight away he was his own leader, got no follow order and stayed put.
            private _wait = diag_tickTime;
            waitUntil {sleep 0.25; isNull _unit || {leader group _unit != _unit} || {(diag_tickTime - _wait) > 5}};
            if (isNull _unit) exitWith {};
            if (leader group _unit != _unit) then {
                _unit doFollow (leader group _unit);
            };
            // He can fall back into the panic kneel whenever danger comes back. While he is with the players
            // and his task runs, every 3 s: out of it, gun in hand, follow the leader.
            while {!isNull _unit && {alive _unit} && {local _unit} && {_unit getVariable ["ALIVE_csarRescued", false]}
                && {!(_unit getVariable ["ALIVE_csarRetiring", false])} && {((units group _unit) findIf {isPlayer _x}) > -1}} do {
                sleep 3;
                if (alive _unit && {(toLowerANSI (animationState _unit)) select [0, 4] == "apan"}) then {
                    [_unit, ""] remoteExec ["switchMove", 0];
                    private _g = [primaryWeapon _unit, handgunWeapon _unit] select (primaryWeapon _unit == "");
                    if (_g != "") then { _unit selectWeapon _g };
                    if (leader group _unit != _unit) then { _unit doFollow (leader group _unit) };
                };
            };
        };
    };

    // ---- clear the pilots of a finished task -------------------------------------
    // "delete": gone now, with his group. "retire": out of the player's group,
    // held where he stands, gone a minute later.
    case "retirePilots": {
        private _pilots = _task param [0, []];
        private _mode = _task param [1, "delete"];

        {
            private _unit = _x;

            private _strobe = _unit getVariable ["ALIVE_csarStrobe", objNull];
            if !(isNull _strobe) then {
                detach _strobe;
                deleteVehicle _strobe;
            };

            private _withPlayers = ((units group _unit) findIf {isPlayer _x}) > -1;

            if (_mode == "delete" && {!_withPlayers}) then {
                // the unit first: deleteGroup does nothing to a group with men in it
                private _grp = group _unit;
                deleteVehicle _unit;
                _grp call ALiVE_fnc_DeleteGroupRemote;
            } else {
                _unit setVariable ["ALIVE_csarRetiring", true];
                private _grp = createGroup [side group _unit, true];
                [_unit] joinSilent _grp;
                _grp setVariable ["ALIVE_profileIgnore", true, true];
                _unit setVariable ["ALIVE_csarHeld", true, true];
                _unit setVariable ["ALiVE_ignore_HC", true, true];

                // Out of a player's group he only becomes the server's a moment
                // later, and a hold applied on the old owner is lost in the move.
                [{
                    params ["_unit"];
                    isNull _unit || {local _unit}
                }, {
                    params ["_unit"];
                    ["pilotHold", "", [_unit], [], false] call ALIVE_fnc_taskCSAR;
                }, [_unit], 10, {
                    params ["_unit"];
                    ["pilotHold", "", [_unit], [], false] remoteExec ["ALIVE_fnc_taskCSAR", _unit];
                }] call CBA_fnc_waitUntilAndExecute;

                [{
                    params ["_unit", "_grp"];
                    if !(isNull _unit) then {deleteVehicle _unit};
                    _grp call ALiVE_fnc_DeleteGroupRemote;
                }, [_unit, _grp], CSAR_RETIRE_DELAY] call CBA_fnc_waitAndExecute;
            };
        } forEach (_pilots select {!isNull _x});
    };

    // ---- the task ------------------------------------------------------------------
    case "init": {
        _task params [
            ["_taskID", ""],
            ["_requestPlayerID", ""],
            ["_taskSide", ""],
            ["_taskFaction", ""],
            ["_taskType", ""],
            ["_taskLocationType", ""],
            ["_taskLocation", []],
            ["_taskPlayers", []],
            ["_taskEnemyFaction", ""],
            ["_taskCurrent", "Y"],
            ["_taskApplyType", "Side"]
        ];

        // Index 11 is [[pilot netIds], hull netId], put there by the watcher.
        // Anything else (a pool pick, a tablet request) has no pilot to rescue.
        private _targets = _task param [11, []];

        if (_taskID == "") exitwith {["C2ISTAR - Task CSAR - Wrong input for _taskID!"] call ALiVE_fnc_Dump};
        if (_taskFaction == "") exitwith {["C2ISTAR - Task CSAR - Wrong input for _taskFaction!"] call ALiVE_fnc_Dump};
        if !(_taskLocation isEqualType [] && {count _taskLocation >= 2}) exitwith {["C2ISTAR - Task CSAR - Wrong input for _taskLocation!"] call ALiVE_fnc_Dump};

        if !(_targets isEqualType [] && {count _targets > 0} && {(_targets select 0) isEqualType []} && {count (_targets select 0) > 0}) exitWith {
            ["C2ISTAR - Task CSAR - %1 has no pilot; this task is only raised when a pilot ejects and lands", _taskID] call ALiVE_fnc_Dump;
        };

        private _netIDs = _targets select 0;
        private _wreckNetID = _targets param [1, ""];
        // a crash nobody ejected from; with no crew alive, the task is the wreck alone
        private _crashed = (_targets param [2, false]) isEqualTo true;

        private _pilots = [];
        private _bad = false;
        private _dead = 0;
        {
            private _unit = if (_x isEqualType "") then {_x call BIS_fnc_objectFromNetId} else {objNull};
            if (_crashed && {isNull _unit || {!alive _unit}}) then {
                _dead = _dead + 1;
                continue
            };
            if (isNull _unit
                || {!alive _unit}
                || {!(_unit getVariable ["ALIVE_csarTracked", false])}
                || {!((_unit getVariable ["ALIVE_csarTaskID", ""]) in ["", _taskID]) && {(_unit getVariable ["ALIVE_csarCaptureID", ""]) != _taskID}}
            ) then {
                _bad = true;
            } else {
                _pilots pushBack _unit;
            };
        } forEach _netIDs;

        if (_bad || {_pilots isNotEqualTo [] && {_dead > 0}}) exitWith {
            ["C2ISTAR - Task CSAR - %1: a pilot in %2 is gone or not this task's", _taskID, _netIDs] call ALiVE_fnc_Dump;
        };
        private _crashWreck = if (_crashed && {_wreckNetID isEqualType ""}) then {_wreckNetID call BIS_fnc_objectFromNetId} else {objNull};
        if (_pilots isEqualTo [] && {isNull _crashWreck}) exitWith {
            ["C2ISTAR - Task CSAR - %1: no crew alive and the wreck is gone", _taskID] call ALiVE_fnc_Dump;
        };

        private _dialogOptions = [ALIVE_generatedTasks, "CSAR", ["", []]] call ALIVE_fnc_hashGet;
        _dialogOptions = _dialogOptions param [1, []];
        if (_dialogOptions isEqualTo []) exitWith {
            ["C2ISTAR - Task CSAR - %1: no CSAR dialog in the task data", _taskID] call ALiVE_fnc_Dump;
        };
        private _dialogOption = +(_dialogOptions select 0);

        private _leader = _pilots param [0, objNull];
        private _targetPosition = getPosATL ([_leader, _crashWreck] select (isNull _leader));

        // An enemy pilot: the same stages, worded as a capture, and taken with a Detain action
        private _capture = !isNull _leader && {([side group _leader] call _fnc_sideText) != _taskSide};
        if (_capture) then {
            if !("Capture" in (_dialogOption select 1)) exitWith {_capture = "no dialog"};
            {
                _x params ["_stage", "_from"];
                [_dialogOption, _stage, +([_dialogOption, _from] call ALIVE_fnc_hashGet)] call ALIVE_fnc_hashSet;
            } forEach [["Parent", "CaptureParent"], ["Rescue", "Capture"], ["Return", "CaptureReturn"]];
        };
        if (_capture isEqualTo "no dialog") exitWith {
            ["C2ISTAR - Task CSAR - %1: an enemy pilot, but no Capture dialog in the task data", _taskID] call ALiVE_fnc_Dump;
        };

        // Return location: first try the friendly side's OPCOM main HQ
        // (the OPCOM module's Eden placement position). When no friendly
        // OPCOM is placed, fall back to the legacy friendly-cluster ->
        // random-safe-pos -> spawn-camp chain.
        if (_taskLocationType == "NULL") then {_taskLocationType = "MEDIUM";};
        // C2ISTAR's Delivery Destination can send it to the nearest Player FOB or friendly base, never one
        // within 1 km of the pilot
        private _returnPosition = [_taskSide, [], _taskLocation, false, _taskLocation, 1000, true] call ALIVE_fnc_taskGetReturnPosition;

        if (count _returnPosition == 0) then {
            // legacy fallback - friendly cluster
            _returnPosition = [_taskLocation,_taskLocationType,_taskSide] call ALIVE_fnc_taskGetSideCluster;

            if (count _returnPosition == 0) then {
                // no friendly cluster found
                // try to get a position containing friendlies
                _returnPosition = [_taskLocation,_taskLocationType,_taskSide] call ALIVE_fnc_taskGetSideSectorCompositionPosition;

                if (count _returnPosition == 0) then {
                    _returnPosition = [
                        _taskLocation,
                        50,
                        500,
                        1,
                        0,
                        0.25,
                        0,
                        [],
                        [_taskLocation]
                    ] call BIS_fnc_findSafePos;
                };

                _returnPosition = [_returnPosition, 250] call ALIVE_fnc_findFlatArea;

                // spawn a populated composition
                private _compType = "Military";
                private _category = [];
                If (_taskFaction call ALiVE_fnc_factionSide == RESISTANCE) then {
                    _compType = "Guerrilla";
                    _category = ["HQ", "Outposts", "FieldHQ", "Camps","Supports","Comms"];
                } else {
                    _category = ["Outposts", "FieldHQ", "Camps","Supports","Heliports","Comms"];
                };
                [_returnPosition, _compType, _category, _taskFaction, ["Medium","Small"], 2] call ALIVE_fnc_spawnRandomPopulatedComposition;
            };
        };

        if (isNil "_returnPosition" || {!(_returnPosition isEqualType [])} || {count _returnPosition < 2}) exitWith {
            ["C2ISTAR - Task CSAR - %1: no return position for %2", _taskID, _taskSide] call ALiVE_fnc_Dump;
        };

        private _aircraft = if (isNull _leader) then {typeOf _crashWreck} else {_leader getVariable ["ALIVE_csarAircraft", ""]};
        private _aircraftName = if (_aircraft != "") then {getText (configFile >> "CfgVehicles" >> _aircraft >> "displayName")} else {""};
        if (_aircraftName == "") then {_aircraftName = "An aircraft"};

        // The marker sits 200-400 m from the pilot, so players have to search.
        private _newTaskPosition = _targetPosition getPos [200 + (random 200), random 360];

        // Crash site first (A. Ares on Discord): only for an aircraft that is down as a wreck, and only
        // when the task data has the stage (an older Tasks.hpp may not)
        private _wreck = if (_wreckNetID isEqualType "" && {_wreckNetID != ""}) then {_wreckNetID call BIS_fnc_objectFromNetId} else {objNull};
        private _crashFirst = (missionNamespace getVariable ["ALIVE_taskCsarCrashFirst", false]) isEqualTo true
            && {!_capture} && {!isNull _wreck} && {!alive _wreck || {_crashed && {!canMove _wreck}}} && {"Wreck" in (_dialogOption select 1)};
        if (_crashed && {!_crashFirst}) exitWith {
            ["C2ISTAR - Task CSAR - %1: a crash with no ejection needs the crash site stage", _taskID] call ALiVE_fnc_Dump;
        };
        private _crashPosition = if (_crashFirst) then {getPosATL _wreck} else {[]};

        // Rescue
        private _nearestTown = [_newTaskPosition] call ALIVE_fnc_taskGetNearestLocationName;
        private _dialog = [_dialogOption,"Rescue"] call ALIVE_fnc_hashGet;

        private _formatDescription = [_dialog,"description"] call ALIVE_fnc_hashGet;
        _formatDescription = format[_formatDescription,_aircraftName,_nearestTown];
        [_dialog,"description",_formatDescription] call ALIVE_fnc_hashSet;

        private _formatChat = [_dialog,"chat_start"] call ALIVE_fnc_hashGet;
        private _formatMessage = _formatChat select 0;
        private _formatMessageText = _formatMessage select 1;
        _formatMessageText = format[_formatMessageText,_aircraftName,_nearestTown];
        _formatMessage set [1,_formatMessageText];
        _formatChat set [0,_formatMessage];
        [_dialog,"chat_start",_formatChat] call ALIVE_fnc_hashSet;

        // Crash site
        if (_crashFirst) then {
            private _crashTown = [_crashPosition] call ALIVE_fnc_taskGetNearestLocationName;
            _dialog = [_dialogOption,"Wreck"] call ALIVE_fnc_hashGet;
            _formatDescription = [_dialog,"description"] call ALIVE_fnc_hashGet;
            [_dialog,"description",format[_formatDescription,_aircraftName,_crashTown]] call ALIVE_fnc_hashSet;
            _formatChat = [_dialog,"chat_start"] call ALIVE_fnc_hashGet;
            _formatMessage = _formatChat select 0;
            _formatMessage set [1, format[_formatMessage select 1,_aircraftName,_crashTown]];
            _formatChat set [0,_formatMessage];
            [_dialog,"chat_start",_formatChat] call ALIVE_fnc_hashSet;
        };

        // Return
        _nearestTown = [_returnPosition] call ALIVE_fnc_taskGetNearestLocationName;
        _dialog = [_dialogOption,"Return"] call ALIVE_fnc_hashGet;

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
        private _state = if (_taskCurrent == "Y") then {"Assigned"} else {"Created"};
        private _tasks = [];
        private _taskIDs = [];

        // parent
        _dialog = [_dialogOption,"Parent"] call ALIVE_fnc_hashGet;
        private _taskTitle = [_dialog,"title"] call ALIVE_fnc_hashGet;
        private _taskDescription = [_dialog,"description"] call ALIVE_fnc_hashGet;
        private _taskSource = format["%1-CSAR-Parent",_taskID];
        _tasks pushback [_taskID,_requestPlayerID,_taskSide,[_newTaskPosition, _crashPosition] select _crashFirst,_taskFaction,_taskTitle,_taskDescription,_taskPlayers,_state,_taskApplyType,"N","None",_taskSource,false];
        _taskIDs pushback _taskID;

        // crash site, when the task starts there; the rescue then waits its turn
        private _childNo = 1;
        if (_crashFirst) then {
            _dialog = [_dialogOption,"Wreck"] call ALIVE_fnc_hashGet;
            _taskTitle = [_dialog,"title"] call ALIVE_fnc_hashGet;
            _taskDescription = [_dialog,"description"] call ALIVE_fnc_hashGet;
            _taskSource = format["%1-CSAR-Wreck",_taskID];
            _tasks pushback [format["%1_c%2",_taskID,_childNo],_requestPlayerID,_taskSide,_crashPosition,_taskFaction,_taskTitle,_taskDescription,_taskPlayers,_state,_taskApplyType,_taskCurrent,_taskID,_taskSource,true];
            _taskIDs pushback format["%1_c%2",_taskID,_childNo];
            _childNo = _childNo + 1;
        };

        // rescue
        _dialog = [_dialogOption,"Rescue"] call ALIVE_fnc_hashGet;
        _taskTitle = [_dialog,"title"] call ALIVE_fnc_hashGet;
        _taskDescription = [_dialog,"description"] call ALIVE_fnc_hashGet;
        private _newTaskID = format["%1_c%2",_taskID,_childNo];
        _taskSource = format["%1-CSAR-Rescue",_taskID];
        _tasks pushback [_newTaskID,_requestPlayerID,_taskSide,_newTaskPosition,_taskFaction,_taskTitle,_taskDescription,_taskPlayers,["Created", _state] select !_crashFirst,_taskApplyType,["N", _taskCurrent] select !_crashFirst,_taskID,_taskSource,true];
        _taskIDs pushback _newTaskID;
        private _rescueID = _newTaskID;
        _childNo = _childNo + 1;

        // return
        _dialog = [_dialogOption,"Return"] call ALIVE_fnc_hashGet;
        _taskTitle = [_dialog,"title"] call ALIVE_fnc_hashGet;
        _taskDescription = [_dialog,"description"] call ALIVE_fnc_hashGet;
        _newTaskID = format["%1_c%2",_taskID,_childNo];
        _taskSource = format["%1-CSAR-Return",_taskID];
        _tasks pushback [_newTaskID,_requestPlayerID,_taskSide,_returnPosition,_taskFaction,_taskTitle,_taskDescription,_taskPlayers,"Created",_taskApplyType,"N",_taskID,_taskSource,true];
        _taskIDs pushback _newTaskID;

        private _timeout = missionNamespace getVariable ["ALIVE_taskCsarTimeout", CSAR_DEFAULT_TIMEOUT];
        if !(_timeout isEqualType 0) then {_timeout = CSAR_DEFAULT_TIMEOUT};
        _timeout = _timeout max CSAR_MIN_TIMEOUT;

        private _taskParams = [] call ALIVE_fnc_hashCreate;
        [_taskParams,"nextTask",_taskIDs select 1] call ALIVE_fnc_hashSet;
        [_taskParams,"taskIDs",_taskIDs] call ALIVE_fnc_hashSet;
        [_taskParams,"dialog",_dialogOption] call ALIVE_fnc_hashSet;
        [_taskParams,"pilotNetIDs",_netIDs] call ALIVE_fnc_hashSet;
        [_taskParams,"wreckNetID",_wreckNetID] call ALIVE_fnc_hashSet;
        [_taskParams,"expiresAt",(call ALiVE_fnc_taskTime) + _timeout] call ALIVE_fnc_hashSet;
        [_taskParams,"strobes",[]] call ALIVE_fnc_hashSet;
        [_taskParams,"pilotFound",false] call ALIVE_fnc_hashSet;
        [_taskParams,"lastState",""] call ALIVE_fnc_hashSet;
        [_taskParams,"aircraft",_aircraft] call ALIVE_fnc_hashSet;
        [_taskParams,"actualPosition",_targetPosition] call ALIVE_fnc_hashSet;
        [_taskParams,"enemyFaction",_taskEnemyFaction] call ALIVE_fnc_hashSet;
        [_taskParams,"rescueID",_rescueID] call ALIVE_fnc_hashSet;
        [_taskParams,"returnID",_newTaskID] call ALIVE_fnc_hashSet;
        [_taskParams,"crashPosition",_crashPosition] call ALIVE_fnc_hashSet;
        [_taskParams,"searchCentre",_newTaskPosition] call ALIVE_fnc_hashSet;
        [_taskParams,"capture",_capture] call ALIVE_fnc_hashSet;

        // The pilots belong to this task now, and carry the hold action that
        // hands them to whoever reaches them. Keyed to the pilot, so it goes
        // when he does.
        {
            // the capture of a race keeps its own id beside the rescue's
            private _racing = (_x getVariable ["ALIVE_csarCaptureID", ""]) == _taskID;
            if (!_racing) then {_x setVariable ["ALIVE_csarTaskID", _taskID, true]};
            _x setVariable ["ALIVE_csarLive", true];
            private _liveIDs = _x getVariable ["ALIVE_csarLiveIDs", []];
            _liveIDs pushBackUnique _taskID;
            _x setVariable ["ALIVE_csarLiveIDs", _liveIDs];
            // the side that may detain him; empty for a rescue, and a race's rescue leaves the capture's side
            if (_capture) then {
                _x setVariable ["ALIVE_csarForSide", _taskSide, true];
            } else {
                if ((_x getVariable ["ALIVE_csarCaptureID", ""]) == "") then {_x setVariable ["ALIVE_csarForSide", "", true]};
            };

            // taken, but no player is left in the group that has him: another player of that side may take him on,
            // or the task can only wait for its time to run out (#1341)
            private _leftBehind = "(_target getVariable ['ALIVE_csarRescued', false]) && {!(_target getVariable ['ALIVE_csarHeld', false])} && {(str side group _this) == (_target getVariable ['ALIVE_csarTakenBy', ''])} && {((units group _target) findIf {isPlayer _x}) < 0}";
            private _mayTake = ["(str side group _this) == (_target getVariable ['ALIVE_csarRetakeBy', '']) || {!(_target getVariable ['ALIVE_csarRescued', false]) && {((side group _this) getFriend (side group _target)) >= 0.6}}",
                "(str side group _this) == (_target getVariable ['ALIVE_csarForSide', '']) && {!(_target getVariable ['ALIVE_csarRescued', false]) || {(str side group _this) == (_target getVariable ['ALIVE_csarRetakeBy', ''])}}"] select _capture;

            [
                _x,
                format [["Rescue %1", "Detain %1"] select _capture, name _x],
                "\a3\ui_f\data\IGUI\Cfg\holdactions\holdAction_unbind_ca.paa",
                "\a3\ui_f\data\IGUI\Cfg\holdactions\holdAction_unbind_ca.paa",
                // free, or held by the other side while this side's task chases them (ALIVE_csarRetakeBy)
                format ["_this distance _target < 3 && {alive _target} && {(%1) || {%2}}", _mayTake, _leftBehind],
                "_caller distance _target < 3",
                {},
                {},
                {
                    params ["_target", "_caller"];

                    // taken already, unless this side is taking him back from the other, or no player is left in his group
                    if ((_target getVariable ["ALIVE_csarRescued", false]) && {(str side group _caller) != (_target getVariable ["ALIVE_csarRetakeBy", ""])}
                        && {((units group _target) findIf {isPlayer _x}) > -1 || {_target getVariable ["ALIVE_csarHeld", false]}}) exitWith {};

                    _target setVariable ["ALIVE_csarRetakeBy", "", true];
                    _target setVariable ["ALIVE_csarRescued", true, true];
                    _target setVariable ["ALIVE_csarHeld", false, true];
                    // which side has him, so in a race the other side's task knows it has lost him
                    _target setVariable ["ALIVE_csarTakenBy", str side group _caller, true];
                    // a prisoner is disarmed by pilotRelease, once he is local to the group that took him
                    private _prisoner = (_target getVariable ["ALIVE_csarForSide", ""]) == str side group _caller;
                    // A pilot often outranks the players; keep their leader.
                    private _prevLeader = leader group _caller;
                    [_target] joinSilent (group _caller);
                    [group _caller, _prevLeader] remoteExecCall ["selectLeader", _prevLeader];
                    ["pilotRelease", "", [_target], [], false] call ALIVE_fnc_taskCSAR;

                    // the task wants the whole crew, so say how many are still out there (#1341)
                    private _more = {
                        _x != _target && {alive _x}
                        && {(_x getVariable ["ALIVE_csarTaskID", ""]) == (_target getVariable ["ALIVE_csarTaskID", ""])}
                        && {(_x getVariable ["ALIVE_csarTaskID", ""]) != ""}
                        && {!(_x getVariable ["ALIVE_csarRescued", false]) || {((units group _x) findIf {isPlayer _x}) < 0}}
                    } count allUnits;
                    if (_prisoner) then {
                        ["Capture", format [["You have detained %1!", "You have detained %1! Pilots still to detain: %2."] select (_more > 0), name _target, _more]] call ALIVE_fnc_taskSubtitle;
                    } else {
                        ["Rescue", format [["You have rescued %1!", "You have rescued %1! Crew still to pick up: %2."] select (_more > 0), name _target, _more]] call ALIVE_fnc_taskSubtitle;
                    };
                },
                {},
                [],
                6
            ] remoteExec ["BIS_fnc_holdActionAdd", [0, -2] select isDedicated, _x];
        } forEach _pilots;

        ["C2ISTAR - Task CSAR - %1 created for %2 at %3, expires in %4 s", _taskID, _pilots, _targetPosition, _timeout] call ALiVE_fnc_Dump;

        _result = [_tasks,_taskParams];
    };

    case "Parent":{
    };

    // ---- the crash site ------------------------------------------------------------
    // Reaching the wreck tells the players whether the crew got out. Some alive: HQ passes on their
    // beacon's search area and the rescue starts. All dead: there is nobody to search for, so finding
    // the wreck is the end of the task.
    case "Wreck":{
        _task params ["_taskID", "_requestPlayerID", "_taskSide", "_taskPosition", "_taskFaction", "_taskTitle", "_taskDescription", "_taskPlayers"];
        _taskPlayers = _taskPlayers select 0;

        private _taskIDs = [_params, "taskIDs", [""]] call ALIVE_fnc_hashGet;
        private _rootID = _taskIDs select 0;
        private _taskDialog = [_params, "dialog"] call ALIVE_fnc_hashGet;
        private _currentTaskDialog = [_taskDialog, _taskState] call ALIVE_fnc_hashGet;
        private _netIDs = [_params, "pilotNetIDs", []] call ALIVE_fnc_hashGet;
        private _pilots = [_netIDs, _rootID] call _fnc_resolvePilots;
        private _expiresAt = [_params, "expiresAt", 0] call ALIVE_fnc_hashGet;
        private _crash = [_params, "crashPosition", []] call ALIVE_fnc_hashGet;
        if !(_crash isEqualType [] && {count _crash >= 2}) then {_crash = _taskPosition};

        if !([_params, "chatStartDone_Wreck", false] call ALIVE_fnc_hashGet) then {
            ["chat_start",_currentTaskDialog,_taskSide,_taskPlayers] call ALIVE_fnc_taskCreateRadioBroadcastForPlayers;
            [_params, "chatStartDone_Wreck", true] call ALIVE_fnc_hashSet;
        };

        switch (true) do {
            case ((call ALiVE_fnc_taskTime) > _expiresAt): {
                [_params,"nextTask",""] call ALIVE_fnc_hashSet;

                _task set [8,"Canceled"];
                _task set [10,"N"];
                _result = _task;

                [_taskPlayers,_taskID] call ALIVE_fnc_taskDeleteMarkersForPlayers;
                ["chat_expired", "chat_cancelled", _currentTaskDialog, _taskSide, _taskPlayers] call _fnc_chat;
                [_params, "delete"] call _fnc_cleanupTask;

                ["C2ISTAR - Task CSAR - %1 expired before the crash site was reached", _rootID] call ALiVE_fnc_Dump;
            };

            // the other side reached the crew while this side was still on its way to the wreck
            case (([_pilots, _taskSide] call _fnc_lostPilot) select 0): {
                [_params,"nextTask",""] call ALIVE_fnc_hashSet;

                _task set [8,"Failed"];
                _task set [10,"N"];
                _result = _task;

                [_taskPlayers,_taskID] call ALIVE_fnc_taskDeleteMarkersForPlayers;
                private _rescueDialog = [_taskDialog, "Rescue"] call ALIVE_fnc_hashGet;
                ["chat_lost", "chat_failed", _rescueDialog, _taskSide, _taskPlayers] call _fnc_chat;
                [_params, "delete"] call _fnc_cleanupTask;

                ["C2ISTAR - Task CSAR - %1 lost before the crash site was reached, %2 reached the crew first", _rootID, ([_pilots, _taskSide] call _fnc_lostPilot) select 1] call ALiVE_fnc_Dump;
            };

            // at ground or sea level: a wreck at sea lies on the bottom, its height measured from there
            case ([[_crash select 0, _crash select 1, 0], _taskPlayers, 30] call ALIVE_fnc_taskHavePlayersReachedDestination): {
                _task set [8,"Succeeded"];
                _task set [10,"N"];
                _result = _task;
                [_taskPlayers,_taskID] call ALIVE_fnc_taskDeleteMarkersForPlayers;

                private _alive = [];
                {
                    private _unit = _pilots param [_forEachIndex, objNull];
                    if (!isNull _unit && {alive _unit}) then {_alive pushBack _x};
                } forEach _netIDs;

                if (_alive isEqualTo []) then {
                    [_params,"nextTask",""] call ALIVE_fnc_hashSet;
                    ["chat_success",_currentTaskDialog,_taskSide,_taskPlayers] call ALIVE_fnc_taskCreateRadioBroadcastForPlayers;
                    [_currentTaskDialog,_taskSide,_taskFaction] call ALIVE_fnc_taskCreateReward;
                    [_params, "delete"] call _fnc_cleanupTask;
                    ["C2ISTAR - Task CSAR - %1 crash site reached, no survivors", _rootID] call ALiVE_fnc_Dump;
                } else {
                    // the rescue follows only the crew still alive, or it would fail on the first one dead
                    [_params, "pilotNetIDs", _alive] call ALIVE_fnc_hashSet;

                    private _chat = +([_currentTaskDialog,"chat_update"] call ALIVE_fnc_hashGet);
                    private _message = +(_chat select 1);
                    _message set [1, format [_message select 1, mapGridPosition ([_params, "searchCentre", _crash] call ALIVE_fnc_hashGet), count _alive]];
                    _chat set [1, _message];
                    private _updateDialog = +_currentTaskDialog;
                    [_updateDialog, "chat_update", _chat] call ALIVE_fnc_hashSet;
                    ["chat_update",_updateDialog,_taskSide,_taskPlayers] call ALIVE_fnc_taskCreateRadioBroadcastForPlayers;

                    // HQ has just told them where to look; the rescue's own opening call would repeat it
                    [_params, "chatStartDone_Rescue", true] call ALIVE_fnc_hashSet;
                    [_params,"nextTask",[_params,"rescueID",""] call ALIVE_fnc_hashGet] call ALIVE_fnc_hashSet;

                    // the search gets a window of its own
                    private _timeout = missionNamespace getVariable ["ALIVE_taskCsarTimeout", CSAR_DEFAULT_TIMEOUT];
                    if !(_timeout isEqualType 0) then {_timeout = CSAR_DEFAULT_TIMEOUT};
                    [_params, "expiresAt", (call ALiVE_fnc_taskTime) + (_timeout max CSAR_MIN_TIMEOUT)] call ALIVE_fnc_hashSet;

                    ["C2ISTAR - Task CSAR - %1 crash site reached, %2 of %3 crew alive, search starts", _rootID, count _alive, count _netIDs] call ALiVE_fnc_Dump;
                };
            };

            default {
                private _near = [[_crash select 0, _crash select 1, 0], _taskPlayers] call _fnc_nearestPlayer;
                [_params, ["Wreck", _near < 0], ["C2ISTAR - Task CSAR - %1 Wreck: waiting for a player within 30 m of the crash site at %2, nearest %3", _rootID, mapGridPosition _crash, [format ["%1 m", _near], "none in the game"] select (_near < 0)]] call _fnc_waiting;
            };
        };
    };

    case "Rescue":{
        _task params ["_taskID", "_requestPlayerID", "_taskSide", "_taskPosition", "_taskFaction", "_taskTitle", "_taskDescription", "_taskPlayers"];
        _taskPlayers = _taskPlayers select 0;

        private _taskIDs = [_params, "taskIDs", [""]] call ALIVE_fnc_hashGet;
        private _rootID = _taskIDs select 0;
        private _taskDialog = [_params, "dialog"] call ALIVE_fnc_hashGet;
        private _currentTaskDialog = [_taskDialog, _taskState] call ALIVE_fnc_hashGet;
        private _pilots = [[_params, "pilotNetIDs", []] call ALIVE_fnc_hashGet, _rootID] call _fnc_resolvePilots;
        private _expiresAt = [_params, "expiresAt", 0] call ALIVE_fnc_hashGet;

        if !([_params, "chatStartDone_Rescue", false] call ALIVE_fnc_hashGet) then {
            ["chat_start",_currentTaskDialog,_taskSide,_taskPlayers] call ALIVE_fnc_taskCreateRadioBroadcastForPlayers;
            [_params, "chatStartDone_Rescue", true] call ALIVE_fnc_hashSet;
        };

        switch (true) do {
            // a pilot killed, or gone some other way
            case (_pilots isEqualTo [] || {(_pilots findIf {isNull _x || {!alive _x}}) > -1}): {
                [_params,"nextTask",""] call ALIVE_fnc_hashSet;

                _task set [8,"Failed"];
                _task set [10,"N"];
                _result = _task;

                [_taskPlayers,_taskID] call ALIVE_fnc_taskDeleteMarkersForPlayers;
                ["chat_failed",_currentTaskDialog,_taskSide,_taskPlayers] call ALIVE_fnc_taskCreateRadioBroadcastForPlayers;
                ["C2ISTAR - Task CSAR - %1 Rescue: failed, a crew member is dead or gone: %2", _rootID, [_pilots] call _fnc_crewReport] call ALiVE_fnc_Dump;
                [_params, "delete"] call _fnc_cleanupTask;
            };

            // the other side reached him first (both sides race) and has handed him over at their base
            case ((([_pilots, _taskSide] call _fnc_lostPilot) select 0) && {[_pilots] call _fnc_delivered}): {
                [_params,"nextTask",""] call ALIVE_fnc_hashSet;

                _task set [8,"Failed"];
                _task set [10,"N"];
                _result = _task;

                [_taskPlayers,_taskID] call ALIVE_fnc_taskDeleteMarkersForPlayers;
                ["chat_lost", "chat_failed", _currentTaskDialog, _taskSide, _taskPlayers] call _fnc_chat;
                [_params, "delete"] call _fnc_cleanupTask;

                ["C2ISTAR - Task CSAR - %1 lost, %2 handed the pilot over at their base", _rootID, ([_pilots, _taskSide] call _fnc_lostPilot) select 1] call ALiVE_fnc_Dump;
            };

            // nobody came in time
            case ((call ALiVE_fnc_taskTime) > _expiresAt): {
                [_params,"nextTask",""] call ALIVE_fnc_hashSet;

                _task set [8,"Canceled"];
                _task set [10,"N"];
                _result = _task;

                [_taskPlayers,_taskID] call ALIVE_fnc_taskDeleteMarkersForPlayers;
                ["chat_expired", "chat_cancelled", _currentTaskDialog, _taskSide, _taskPlayers] call _fnc_chat;
                [_params, "delete"] call _fnc_cleanupTask;

                ["C2ISTAR - Task CSAR - %1 expired, pilots %2 cleared", _rootID, _pilots] call ALiVE_fnc_Dump;
            };

            // the other side has him and is taking him home: chase them and take him back
            case (([_pilots, _taskSide] call _fnc_lostPilot) select 0): {
                [_params, _pilots, _taskSide, _taskID, _taskPlayers, _currentTaskDialog, _taskTitle, _rootID] call _fnc_chase;
            };

            default {
                private _leader = _pilots select 0;
                private _position = getPosATL _leader;

                if (!([_params, "pilotFound", false] call ALIVE_fnc_hashGet) && {[_position,_taskPlayers,500] call ALIVE_fnc_taskHavePlayersReachedDestination}) then {
                    private _chat = +([_currentTaskDialog,"chat_update"] call ALIVE_fnc_hashGet);
                    private _message = _chat select 0;
                    _message set [1, format [_message select 1, mapGridPosition _position, count _pilots]];
                    _chat set [0, _message];
                    private _updateDialog = +_currentTaskDialog;
                    [_updateDialog, "chat_update", _chat] call ALIVE_fnc_hashSet;
                    ["chat_update",_updateDialog,_taskSide,_taskPlayers] call ALIVE_fnc_taskCreateRadioBroadcastForPlayers;

                    [_position,_taskSide,_taskPlayers,_taskID,"csar","",_taskTitle] call ALIVE_fnc_taskCreateMarkersForPlayers;

                    private _strobes = [];
                    {
                        private _strobe = "NVG_TargetW" createVehicle (getPos _x);
                        _strobe attachTo [_x, [0, 0, 0.2], "neck"];
                        _x setVariable ["ALIVE_csarStrobe", _strobe];
                        _strobes pushBack _strobe;
                    } forEach _pilots;

                    [_params, "strobes", _strobes] call ALIVE_fnc_hashSet;
                    [_params, "pilotFound", true] call ALIVE_fnc_hashSet;
                };

                // every pilot taken by the hold action
                if ((_pilots findIf {!(_x getVariable ["ALIVE_csarRescued", false])}) == -1) then {
                    {
                        if !(isNull _x) then {
                            detach _x;
                            deleteVehicle _x;
                        };
                    } forEach ([_params, "strobes", []] call ALIVE_fnc_hashGet);
                    [_params, "strobes", []] call ALIVE_fnc_hashSet;
                    // a pilot taken back ends the chase
                    [_params, "chasing", false] call ALIVE_fnc_hashSet;
                    [_params, "chasePinPos", []] call ALIVE_fnc_hashSet;

                    _task set [8,"Succeeded"];
                    _task set [10, "N"];
                    _task set [3, _position];
                    _result = _task;

                    [_taskPlayers,_taskID] call ALIVE_fnc_taskDeleteMarkersForPlayers;

                    ["chat_success",_currentTaskDialog,_taskSide,_taskPlayers] call ALIVE_fnc_taskCreateRadioBroadcastForPlayers;

                    [_currentTaskDialog,_taskSide,_taskFaction] call ALIVE_fnc_taskCreateReward;

                    [_params,"nextTask",[_params,"returnID",_taskIDs select 2] call ALIVE_fnc_hashGet] call ALIVE_fnc_hashSet;

                    // the trip home gets a window of its own
                    private _timeout = missionNamespace getVariable ["ALIVE_taskCsarTimeout", CSAR_DEFAULT_TIMEOUT];
                    if !(_timeout isEqualType 0) then {_timeout = CSAR_DEFAULT_TIMEOUT};
                    [_params, "expiresAt", (call ALiVE_fnc_taskTime) + (_timeout max CSAR_MIN_TIMEOUT)] call ALIVE_fnc_hashSet;

                    ["C2ISTAR - Task CSAR - %1 Rescue: all %2 crew taken, on the way home", _rootID, count _pilots] call ALiVE_fnc_Dump;
                } else {
                    private _found = [_params, "pilotFound", false] call ALIVE_fnc_hashGet;
                    private _left = _pilots select {!(_x getVariable ["ALIVE_csarRescued", false])};
                    // the player nearest to any of those not taken
                    private _near = selectMin (_left apply {[getPosATL _x, _taskPlayers] call _fnc_nearestPlayer});
                    // some taken, and nobody near the others any more: HQ says so, once for each number left (#1341)
                    if (_near > 300 && {count _left < count _pilots} && {([_params, "remindedLeft", 0] call ALIVE_fnc_hashGet) != count _left}) then {
                        [_params, "remindedLeft", count _left] call ALIVE_fnc_hashSet;
                        if ("chat_remaining" in (_currentTaskDialog select 1)) then {
                            private _chat = +([_currentTaskDialog, "chat_remaining"] call ALIVE_fnc_hashGet);
                            (_chat select 0) set [1, format [(_chat select 0) select 1, mapGridPosition (_left select 0), count _left]];
                            private _reminder = +_currentTaskDialog;
                            [_reminder, "chat_remaining", _chat] call ALIVE_fnc_hashSet;
                            ["chat_remaining", _reminder, _taskSide, _taskPlayers] call ALIVE_fnc_taskCreateRadioBroadcastForPlayers;
                        };
                    };
                    [_params, ["Rescue", _found, _near < 0, _left], [
                        "C2ISTAR - Task CSAR - %1 Rescue: %2 of %3 crew taken, waiting for a player (nearest %4) %5: %6", _rootID, (count _pilots) - (count _left), count _pilots,
                        [format ["%1 m", _near], "none in the game"] select (_near < 0),
                        ["to come within 500 m of the crew", "to use the hold action on each of these"] select _found, [_left, getPosATL (_left select 0)] call _fnc_crewReport
                    ]] call _fnc_waiting;
                };
            };
        };
    };

    case "Return":{
        _task params ["_taskID", "_requestPlayerID", "_taskSide", "_taskPosition", "_taskFaction", "_taskTitle", "_taskDescription", "_taskPlayers"];
        _taskPlayers = _taskPlayers select 0;

        private _taskIDs = [_params, "taskIDs", [""]] call ALIVE_fnc_hashGet;
        private _rootID = _taskIDs select 0;
        private _taskDialog = [_params, "dialog"] call ALIVE_fnc_hashGet;
        private _currentTaskDialog = [_taskDialog, _taskState] call ALIVE_fnc_hashGet;
        private _pilots = [[_params, "pilotNetIDs", []] call ALIVE_fnc_hashGet, _rootID] call _fnc_resolvePilots;
        private _expiresAt = [_params, "expiresAt", 0] call ALIVE_fnc_hashGet;

        if !([_params, "chatStartDone_Return", false] call ALIVE_fnc_hashGet) then {
            ["chat_start",_currentTaskDialog,_taskSide,_taskPlayers] call ALIVE_fnc_taskCreateRadioBroadcastForPlayers;
            [_params, "chatStartDone_Return", true] call ALIVE_fnc_hashSet;
        };

        if (_pilots isEqualTo [] || {(_pilots findIf {isNull _x || {!alive _x}}) > -1}) then {
            [_params,"nextTask",""] call ALIVE_fnc_hashSet;

            _task set [8,"Failed"];
            _task set [10, "N"];
            _result = _task;

            [_taskPlayers,_taskID] call ALIVE_fnc_taskDeleteMarkersForPlayers;
            [_taskPlayers, format ["%1_pilot", _taskID]] call ALIVE_fnc_taskDeleteMarkersForPlayers;
            ["chat_failed",_currentTaskDialog,_taskSide,_taskPlayers] call ALIVE_fnc_taskCreateRadioBroadcastForPlayers;
            ["C2ISTAR - Task CSAR - %1 Return: failed, a crew member is dead or gone: %2", _rootID, [_pilots] call _fnc_crewReport] call ALiVE_fnc_Dump;
            [_params, "retire"] call _fnc_cleanupTask;
        } else {
            // never brought home in time
            if ((call ALiVE_fnc_taskTime) > _expiresAt) exitWith {
                [_params,"nextTask",""] call ALIVE_fnc_hashSet;

                _task set [8,"Canceled"];
                _task set [10, "N"];
                _result = _task;

                [_taskPlayers,_taskID] call ALIVE_fnc_taskDeleteMarkersForPlayers;
                [_taskPlayers, format ["%1_pilot", _taskID]] call ALIVE_fnc_taskDeleteMarkersForPlayers;
                ["chat_expired", "chat_cancelled", _currentTaskDialog, _taskSide, _taskPlayers] call _fnc_chat;
                [_params, "retire"] call _fnc_cleanupTask;

                ["C2ISTAR - Task CSAR - %1 expired on the way home, pilots %2 retired", _rootID, _pilots] call ALiVE_fnc_Dump;
            };

            // both sides race: the other side took him back from them
            private _lost = ([_pilots, _taskSide] call _fnc_lostPilot) select 0;

            // ... and handed him over at their base
            if (_lost && {[_pilots] call _fnc_delivered}) exitWith {
                [_params,"nextTask",""] call ALIVE_fnc_hashSet;

                _task set [8,"Failed"];
                _task set [10, "N"];
                _result = _task;

                [_taskPlayers,_taskID] call ALIVE_fnc_taskDeleteMarkersForPlayers;
                [_taskPlayers, format ["%1_pilot", _taskID]] call ALIVE_fnc_taskDeleteMarkersForPlayers;
                ["chat_lost", "chat_failed", _currentTaskDialog, _taskSide, _taskPlayers] call _fnc_chat;
                [_params, "retire"] call _fnc_cleanupTask;

                ["C2ISTAR - Task CSAR - %1 lost on the way home, %2 handed the pilot over at their base", _rootID, ([_pilots, _taskSide] call _fnc_lostPilot) select 1] call ALiVE_fnc_Dump;
            };

            // ... and is taking him home: chase them and take him back
            if (_lost) exitWith {
                [_params, _pilots, _taskSide, format ["%1_pilot", _taskID], _taskPlayers, _currentTaskDialog, _taskTitle, _rootID] call _fnc_chase;
            };

            // taken back from them: on with the trip home
            if ([_params, "chasing", false] call ALIVE_fnc_hashGet) then {
                [_params, "chasing", false] call ALIVE_fnc_hashSet;
                [_params, "chasePinPos", []] call ALIVE_fnc_hashSet;
                [_taskPlayers, format ["%1_pilot", _taskID]] call ALIVE_fnc_taskDeleteMarkersForPlayers;
                ["chat_regained", "", _currentTaskDialog, _taskSide, _taskPlayers] call _fnc_chat;
                ["C2ISTAR - Task CSAR - %1: pilot taken back, on the way home again", _rootID] call ALiVE_fnc_Dump;
            };

            if ([_taskPosition, _taskPlayers, 10] call ALIVE_fnc_taskHavePlayersReachedDestination
                && {(_pilots findIf {(_x distance2D _taskPosition) > 30}) == -1}
            ) then {
                [_params,"nextTask",""] call ALIVE_fnc_hashSet;

                _task set [8,"Succeeded"];
                _task set [10, "N"];
                _result = _task;

                [_taskPlayers,_taskID] call ALIVE_fnc_taskDeleteMarkersForPlayers;
                ["chat_success",_currentTaskDialog,_taskSide,_taskPlayers] call ALIVE_fnc_taskCreateRadioBroadcastForPlayers;
                [_currentTaskDialog,_taskSide,_taskFaction] call ALIVE_fnc_taskCreateReward;

                // handed over, which ends a chase by the other side: nobody can take him back now
                {
                    _x setVariable ["ALIVE_csarDeliveredBy", _taskSide];
                    _x setVariable ["ALIVE_csarRetakeBy", "", true];
                } forEach (_pilots select {!isNull _x});

                // handed over: out of the player's group, gone in a minute
                [_params, "retire"] call _fnc_cleanupTask;
                ["C2ISTAR - Task CSAR - %1 Return: all %2 crew handed over", _rootID, count _pilots] call ALiVE_fnc_Dump;
            } else {
                private _near = [_taskPosition, _taskPlayers] call _fnc_nearestPlayer;
                private _home = {(_x distance2D _taskPosition) <= 30} count _pilots;
                // said again when a player gets close, when the number of crew there changes, and when crew are left without a player
                [_params, ["Return", _near < 0, _near >= 0 && {_near <= 100}, _near >= 0 && {_near <= 10}, _home, {[_x] call _fnc_leftBehind} count _pilots], [
                    "C2ISTAR - Task CSAR - %1 Return: waiting for a player within 10 m of the hand-over at %2 (nearest %3) and all crew within 30 m of it (%4 of %5): %6",
                    _rootID, mapGridPosition _taskPosition, [format ["%1 m", _near], "none in the game"] select (_near < 0), _home, count _pilots, [_pilots, _taskPosition] call _fnc_crewReport
                ]] call _fnc_waiting;
            };
        };
    };
};

_result
