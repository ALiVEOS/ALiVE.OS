#include "\x\alive\addons\mil_opcom\script_component.hpp"
SCRIPT(OPCOMstrikeDrone);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_OPCOMstrikeDrone

Description:
One-way strike drones (#1328). With the commander's Strike Drones setting on, it sends fixed-wing drones that fly in
low from behind its own lines and blow up on an enemy it knows about: on its own, for a share of its artillery
requests (and those no gun answers), and with its attacks, as When To Use Them says. Settled on the ledger, like the
artillery's virtual missions, when no player is near the target or the drone's line. Needs no other module.

The commander's FPV drones are something else (ALiVE_fnc_createFPVDrone, ALiVE_fnc_OPCOMdroneSupport).

Runs on the server. Nothing about a drone is saved.

Parameters:
String - mode
Array - its arguments:
    "pass"      [handler, state]              the commander's own look every 30 s
    "building"  [handler, module, ways, known contacts, state] -> true when a drone was sent at a building
    "raze"      [building, drone, pilot]      brings it down
    "kept"      [building]                    has Player Logistics save it as destroyed
    "level"     [module]                      -> [share of artillery requests, most in the air, wait, drones for each attack], [] when off
    "ways"      [module]                      -> which of "OWN", "ARTILLERY" and "ATTACK" it uses them in
    "ready"     [module]                      -> "" when one may be sent now, otherwise the reason why not
    "commander" [request]                     -> the module that would answer an artillery request with a drone, objNull when none
    "share"     [artillery module]            -> takes at most one request off that module's queue for a drone
    "unanswered" [request, artillery module]  -> true when a drone took a request no gun answered
    "request"   [module, target profile ID, target position, faction, building instead of a profile] -> true when a drone was sent
    "class"     [module, side, faction]       -> the drone's class, "" when there is none
    "clear"     [module, side, position, building] -> "" when it may be hit, otherwise the reason why not
    "launch"    [module, side, class, from ATL, target profile ID, target position, launching group's profile, building] -> the flight, [] when it failed
    "hits"      [drone, from an add-on]       keeps note of who hit it
    "broken"    [drone]                       -> true when its engine or pilot is gone
    "blow", "disarm", "wreck", "end"          the flight's own steps

Returns:
Any

Author:
Jman
---------------------------------------------------------------------------- */

#define DRONE_SPEED 50          // m/s on the way in, about a Shahed's
#define DRONE_DIVE_SPEED 65
#define DRONE_HEIGHT 100        // over the highest ground just ahead of it
#define DRONE_DIVE_AT 220       // m from the target
#define DRONE_ON_TARGET 15      // m: this near, it goes off even as it breaks up
#define DRONE_CHECK_AT 800      // m from the target: the blacklist, its own side and civilians are looked at once a second from here
#define DRONE_OWN_SIDE 200      // m
#define DRONE_CIVILIANS 50      // m
#define DRONE_TRACK 500         // m the target may move from where it was reported and still be followed
#define DRONE_RANGE_MIN 3000
#define DRONE_RANGE_MAX 10000
#define DRONE_MARKER_MIN 1500   // m from the Launch From marker to the target
#define DRONE_MARKER_MAX 30000
#define DRONE_VISUAL 3000       // m: a player this near the target or the line to it, and the drone is real
#define DRONE_AGAIN 1800        // s before a place hit is picked again while there is another
#define DRONE_BUILDING_AGAIN 3600 // s before another building is hit on the same objective
// never hit: what people live, pray and are treated in, bridges, and things too small to send a drone at
#define DRONE_SPARED ["bridge", "pier", "hospital", "clinic", "mash", "_med", "medevac", "school", "church", "chapel", "mosque", "synagogue", "dum01", "zalchata", "ruin", "mirror", "panel", "_feed", "pump", "tbox", "powerbox"]
#define DRONE_TRIES 5           // targets tried in one look
#define DRONE_APART 200         // m between them
#define DRONE_HARD 25           // m from its target: past being shot down, or it breaks up against it before its warhead goes off
#define DRONE_UNSEEN 2500       // m: no player nearer than this, and it can be removed
// about a Shahed's warhead. Set off where the drone is: an artillery shell does no damage that way, it has to fall on something
#define DRONE_AMMO "Bo_Mk82"

params [["_mode", "", [""]], ["_args", [], [[]]]];

switch (_mode) do {

    // every 30 s from the commander's own loop (fnc_OPCOM), which only runs with the setting on
    case "pass": {
        _args params ["_handler", "_state"];
        private _logic = [_handler, "module", objNull] call ALiVE_fnc_HashGet;
        if ((["ready", [_logic]] call ALIVE_fnc_OPCOMstrikeDrone) != "") exitWith {};
        private _ways = ["ways", [_logic]] call ALIVE_fnc_OPCOMstrikeDrone;
        private _objectives = if ("ATTACK" in _ways) then { [_handler, "objectives", []] call ALiVE_fnc_HashGet } else { [] };
        private _counts = _state getOrDefault ["counts", createHashMap, true];
        // objectives under attack that still have drones to come; the count starts again once an attack is over
        private _most = (["level", [_logic]] call ALIVE_fnc_OPCOMstrikeDrone) select 3;
        private _attacks = _objectives select {
            private _id = [_x, "objectiveID", ""] call ALiVE_fnc_HashGet;
            if (([_x, "opcom_state", ""] call ALiVE_fnc_HashGet) in ["attack", "attacking"]) then {
                (_counts getOrDefault [_id, 0]) < _most
            } else { _counts deleteAt _id; false }
        };
        if (_attacks isEqualTo [] && {!("OWN" in _ways)}) exitWith {};

        // only what the commander knows of. An Asymmetric one never fills its list of contacts, so it looks here,
        // without leaving the result behind
        private _known = if (([_handler, "controltype", ""] call ALiVE_fnc_HashGet) == "asymmetric") then {
            [_handler, "scanFriendliesForNearEnemies", [false]] call ALiVE_fnc_OPCOM
        } else { [_handler, "knownentities", []] call ALiVE_fnc_HashGet };
        // What They Hit: with both, one look in three is for a building first
        private _what = toLower format ["%1", _logic getVariable ["strikeDroneTargets", "troops"]];
        if (_what in ["buildings", "both"] && {_what == "buildings" || {random 1 < 0.34}}
            && {["building", [_handler, _logic, _ways, _known, _state]] call ALIVE_fnc_OPCOMstrikeDrone}) exitWith {};
        if (_what == "buildings") exitWith {};

        private _targets = [];
        {
            if (!isNil "_x" && {_x isEqualType []} && {count _x > 1}) then {
                private _profile = [ALIVE_profileHandler, "getProfile", _x select 0] call ALIVE_fnc_profileHandler;
                if (!isNil "_profile") then {
                    // aircraft are left to the air defences
                    private _inAir = (([_profile, "vehiclesInCommandOf", []] call ALiVE_fnc_HashGet) + ([_profile, "vehiclesInCargoOf", []] call ALiVE_fnc_HashGet)) findIf {
                        private _v = [ALIVE_profileHandler, "getProfile", _x] call ALIVE_fnc_profileHandler;
                        !isNil "_v" && {([_v, "vehicleClass", ""] call ALiVE_fnc_HashGet) isKindOf "Air"}
                    };
                    private _pos = [_profile, "position", []] call ALiVE_fnc_HashGet;
                    if (_inAir < 0 && {_pos isEqualTypeParams [0, 0, 0]}) then { _targets pushBack [_x select 0, +_pos] };
                };
            };
        } forEach (_known select { true });
        if (_targets isEqualTo []) exitWith {};
        // the first few that are not beside one another: a crowd in a place that can't be hit would take every try
        private _fnc_apart = {
            private _tried = [];
            {
                private _at = _x select 1;
                if (count _tried < DRONE_TRIES && {(_tried findIf { ((_x select 1) distance2D _at) < DRONE_APART }) < 0}) then { _tried pushBack _x };
            } forEach _this;
            _tried
        };

        private _faction = ([_handler, "factions", []] call ALiVE_fnc_HashGet) param [0, ""];
        private _sent = false;
        // with its attacks first
        {
            if (_sent) exitWith {};
            private _centre = [_x, "center", [0, 0, 0]] call ALiVE_fnc_HashGet;
            private _reach = (([_x, "size", 150] call ALiVE_fnc_HashGet) max 50) + 150;
            private _id = [_x, "objectiveID", ""] call ALiVE_fnc_HashGet;
            private _there = ((_targets select { ((_x select 1) distance2D _centre) < _reach }) call BIS_fnc_arrayShuffle) call _fnc_apart;
            {
                if (["request", [_logic, _x select 0, _x select 1, _faction]] call ALIVE_fnc_OPCOMstrikeDrone) exitWith {
                    _sent = true;
                    _counts set [_id, (_counts getOrDefault [_id, 0]) + 1];
                };
            } forEach _there;
        } forEach _attacks;
        if (_sent || {!("OWN" in _ways)}) exitWith {};

        // then on its own: where most of the enemy stand together, the places it hit in the last half hour last
        private _hits = (_logic getVariable ["strikeDroneHits", []]) select { time - (_x select 1) < DRONE_AGAIN };
        _logic setVariable ["strikeDroneHits", _hits];
        private _order = _targets apply {
            _x params ["_tid", "_tpos"];
            private _n = { ((_x select 1) distance2D _tpos) < 200 } count _targets;
            [[_n, _n - 10000] select ((_hits findIf { ((_x select 0) distance2D _tpos) < 300 }) >= 0), random 1, _tid, _tpos]
        };
        _order sort false;
        {
            if (["request", [_logic, _x select 0, _x select 1, _faction]] call ALIVE_fnc_OPCOMstrikeDrone) exitWith {};
        } forEach ((_order apply { [_x select 2, _x select 3] }) call _fnc_apart);
    };

    // one building worth a warhead, on an objective the enemy holds (or, with attacks, one under attack): a headquarters or
    // stores, or a town's power, comms or fuel. True when a drone was sent
    case "building": {
        _args params ["_handler", "_logic", "_ways", "_contacts", "_state"];
        private _places = [];
        private _held = ["defend", "defending", "reserve", "reserving", "idle"];
        private _mine = ([_handler, "objectives", []] call ALiVE_fnc_HashGet) select { !([_x, "deleted", false] call ALiVE_fnc_HashGet) };
        if ("ATTACK" in _ways) then {
            { _places pushBack _x } forEach (_mine select { ([_x, "opcom_state", ""] call ALiVE_fnc_HashGet) in ["attack", "attacking"] });
        };
        if ("OWN" in _ways) then {
            private _enemy = [_handler, "sidesenemy", []] call ALiVE_fnc_HashGet;
            {
                if (_x isEqualType [] && {([_x, "side", ""] call ALiVE_fnc_HashGet) in _enemy}) then {
                    _places append (([_x, "objectives", []] call ALiVE_fnc_HashGet) select {
                        ([_x, "opcom_state", ""] call ALiVE_fnc_HashGet) in _held && {!([_x, "deleted", false] call ALiVE_fnc_HashGet)}
                    });
                };
            } forEach (missionNamespace getVariable ["OPCOM_instances", []]);
            // and where it knows of the enemy, for a side without a commander; never on one it holds itself
            private _known = [];
            {
                private _profile = if (_x isEqualType [] && {_x isNotEqualTo []}) then { [ALIVE_profileHandler, "getProfile", _x select 0] call ALIVE_fnc_profileHandler } else { nil };
                if (!isNil "_profile") then { _known pushBack ([_profile, "position", [0, 0, 0]] call ALiVE_fnc_HashGet) };
            } forEach (_contacts select { true });
            {
                private _c = [_x, "center", [0, 0, 0]] call ALiVE_fnc_HashGet;
                private _r = ([_x, "size", 150] call ALiVE_fnc_HashGet) max 150;
                if ((_known findIf { _x distance2D _c < _r }) >= 0) then { _places pushBack _x };
            } forEach (_mine select { !(([_x, "opcom_state", ""] call ALiVE_fnc_HashGet) in _held) });
        };
        // for all of the side's commanders together
        private _sideText = [_handler, "side", ""] call ALiVE_fnc_HashGet;
        ALiVE_strikeDroneBuildingHits = (missionNamespace getVariable ["ALiVE_strikeDroneBuildingHits", []]) select { time - (_x select 1) < DRONE_BUILDING_AGAIN };
        private _done = ALiVE_strikeDroneBuildingHits select { (_x select 2) == _sideText };
        // places with nothing worth it, looked at again after half an hour
        private _bare = _state getOrDefault ["bare", createHashMap, true];
        _places = _places select {
            private _c = [_x, "center", [0, 0, 0]] call ALiVE_fnc_HashGet;
            private _r = (([_x, "size", 150] call ALiVE_fnc_HashGet) max 150) min 500;
            time > (_bare getOrDefault [[_x, "objectiveID", ""] call ALiVE_fnc_HashGet, -1]) && {(_done findIf { ((_x select 0) distance2D _c) < (_r + 100) }) < 0}
        };
        if (_places isEqualTo []) exitWith { false };

        if (isNil "ALiVE_strikeDroneBuildingTypes") then {
            private _types = [];
            {
                { if (_x isEqualType "" && {_x != ""}) then { _types pushBackUnique toLower _x } } forEach (missionNamespace getVariable [_x, []]);
            } forEach ["ALIVE_militaryHQBuildingTypes", "ALIVE_militarySupplyBuildingTypes", "ALIVE_civilianPowerBuildingTypes", "ALIVE_civilianCommsBuildingTypes", "ALIVE_civilianFuelBuildingTypes"];
            ALiVE_strikeDroneBuildingTypes = _types;
            // models a warhead didn't bring down, left alone from then on
            ALiVE_strikeDroneSolid = [];
        };
        private _faction = ([_handler, "factions", []] call ALiVE_fnc_HashGet) param [0, ""];
        private _sent = false;
        {
            if (_sent) exitWith {};
            private _c = [_x, "center", [0, 0, 0]] call ALiVE_fnc_HashGet;
            private _r = (([_x, "size", 150] call ALiVE_fnc_HashGet) max 150) min 500;
            private _found = (nearestObjects [[_c select 0, _c select 1, 0], ["House"], _r, true]) select {
                (getModelInfo _x) params [["_name", ""], ["_path", ""]];
                _name = toLower _name;
                _path = toLower _path;
                alive _x && {!isObjectHidden _x} && {_path != ""} && {!(_name in ALiVE_strikeDroneSolid)}
                && {(ALiVE_strikeDroneBuildingTypes findIf { (_path find _x) > -1 }) >= 0}
                && {(DRONE_SPARED findIf { (_name find _x) > -1 }) < 0}
                && {(_name find "house") < 0 || {(["warehouse", "mil_house", "guardhouse", "blockhouse"] findIf { (_name find _x) > -1 }) >= 0}}
                && {
                    (boundingBoxReal _x) params ["_low", "_high"];
                    private _size = _high vectorDiff _low;
                    (_size select 2) >= 3 && {(_size select 0) * (_size select 1) * (_size select 2) >= 60}
                }
            };
            if (_found isEqualTo []) then { _bare set [[_x, "objectiveID", ""] call ALiVE_fnc_HashGet, time + 1800] };
            // one of each model, so a row of the same tanks isn't most of the choice
            private _models = createHashMap;
            { (_models getOrDefault [(getModelInfo _x) select 0, [], true]) pushBack _x } forEach _found;
            _found = (values _models) apply { selectRandom _x };
            {
                private _b = _x;
                private _at = getPosATL _b;
                if (((_at nearRoads 40) findIf { (getRoadInfo _x) select 8 }) < 0
                    && {["request", [_logic, format ["the building %1 (%2)", (getModelInfo _b) select 0, mapGridPosition _b], [_at select 0, _at select 1, 0], _faction, _b]] call ALIVE_fnc_OPCOMstrikeDrone}) exitWith { _sent = true };
            } forEach ((_found call BIS_fnc_arrayShuffle) select [0, 3]);
        } forEach ((_places call BIS_fnc_arrayShuffle) select [0, 3]);
        _sent
    };

    // the end of a building the warhead went off on: some take more than one, and one drone is all that is sent
    case "raze": {
        _args params ["_building", ["_uav", objNull], ["_pilot", objNull]];
        if (isNull _building) exitWith {};
        if (alive _building) then {
            _building setDamage [1, true, _uav, _pilot];
            if (!alive _building) then { ["kept", [_building]] call ALIVE_fnc_OPCOMstrikeDrone };
        };
        private _model = toLower ((getModelInfo _building) select 0);
        if (alive _building && {!isNil "ALiVE_strikeDroneSolid"}) then { ALiVE_strikeDroneSolid pushBackUnique _model };
    };

    // Player Logistics saves a building when the game puts a ruin in its place. One that has no ruin, such as a radio station,
    // was back whole after a load, so it is told of the target at once, while it still stands where it was
    case "kept": {
        _args params ["_building"];
        if (!isNil "ALiVE_SYS_LOGISTICS") then { [ALiVE_SYS_LOGISTICS, "keep", [_building]] call ALIVE_fnc_logistics };
    };

    case "level": {
        _args params ["_logic"];
        private _level = switch (toLower format ["%1", _logic getVariable ["strikeDrones", "none"]]) do {
            case "few":    { [0.25, 1, 600, 1] };
            case "normal": { [0.34, 2, 300, 2] };
            case "many":   { [0.5,  3, 120, 3] };
            default { [] };
        };
        // Wait Between Launches, when it is filled in
        private _wait = trim format ["%1", _logic getVariable ["strikeDroneWait", ""]];
        if (_level isNotEqualTo [] && {_wait != ""}) then { _level set [2, 60 * ((parseNumber _wait) max 0)] };
        _level
    };

    case "ways": {
        _args params ["_logic"];
        switch (toLower format ["%1", _logic getVariable ["strikeDroneWhen", "own"]]) do {
            case "artillery": { ["ARTILLERY"] };
            case "attack":    { ["ATTACK"] };
            case "all":       { ["OWN", "ARTILLERY", "ATTACK"] };
            default { ["OWN"] };
        }
    };

    case "ready": {
        _args params [["_logic", objNull]];
        if (isNull _logic) exitWith { "its commander is gone" };
        private _handler = _logic getVariable "handler";
        if (isNil "_handler") exitWith { "the commander hasn't started" };
        private _level = ["level", [_logic]] call ALIVE_fnc_OPCOMstrikeDrone;
        if (_level isEqualTo []) exitWith { "the setting is off" };
        _level params ["", "_most"];
        if ((missionNamespace getVariable ["ALiVE_PAUSEMODULES_PAUSEDAT", -1]) >= 0) exitWith { "ALiVE is paused" };
        if ([_handler, "pause", false] call ALiVE_fnc_HashGet) exitWith { "the commander is paused" };
        // how many are left; Number Available at 0 is no limit
        private _left = _logic getVariable "strikeDronesLeft";
        if (isNil "_left") then {
            private _stock = trim format ["%1", _logic getVariable ["strikeDroneStock", 12]];
            _left = if (_stock == "") then { 12 } else { floor parseNumber _stock };
            if (_left < 1) then { _left = -1 };
            _logic setVariable ["strikeDronesLeft", _left];
        };
        if (_left == 0) exitWith { "none left" };
        if (time < (_logic getVariable ["strikeDroneNext", 0])) exitWith { "the last one was too recent" };
        private _flying = { !(_x get "gone") && {(_x get "logic") isEqualTo _logic} } count (missionNamespace getVariable ["ALiVE_strikeDrones", []]);
        ["", "enough in the air"] select (_flying >= _most)
    };

    // by side and faction: one from another source (LAMBS, counter-battery) counts only when it names a faction of the
    // commander's. A paused commander takes none, so they stay with the guns
    case "commander": {
        _args params ["_request"];
        private _side = toUpper format ["%1", _request param [3, ""]];
        private _faction = _request param [4, ""];
        private _of = objNull;
        {
            private _handler = if (isNull _x) then { nil } else { _x getVariable "handler" };
            if (!isNil "_handler" && {"ARTILLERY" in (["ways", [_x]] call ALIVE_fnc_OPCOMstrikeDrone)}
                && {(toUpper ([_handler, "side", ""] call ALiVE_fnc_HashGet)) == _side}
                && {_faction in ([_handler, "factions", []] call ALiVE_fnc_HashGet)}
                && {!([_handler, "pause", false] call ALiVE_fnc_HashGet)}) exitWith { _of = _x };
        } forEach (missionNamespace getVariable ["ALiVE_strikeDroneCommanders", []]);
        _of
    };

    // called by the artillery module (fnc_ARTILLERY's monitor) before the guns' own limit on missions, so busy guns don't
    // keep the drones waiting. Each request is drawn for once; one that isn't taken stays in the queue for the guns
    case "share": {
        _args params ["_guns"];
        private _taken = false;
        {
            if (!_taken && {!(_x param [7, false])}) then {
                private _logic = ["commander", [_x]] call ALIVE_fnc_OPCOMstrikeDrone;
                if (!isNull _logic) then {
                    if (count _x < 7) then { _x set [6, false] };
                    _x set [7, true];
                    if (random 1 < ((["level", [_logic]] call ALIVE_fnc_OPCOMstrikeDrone) param [0, 0])) then {
                        _taken = (_x param [2, 1]) >= ((_guns getVariable ["intensityProfile", [420, 120, 75, 6, 2, 1, 90]]) select 4)
                            && {["request", [_logic, _x select 0, _x select 1, _x select 4]] call ALIVE_fnc_OPCOMstrikeDrone};
                        if (_taken) then {
                            // read again: a request may have come in meanwhile
                            private _now = _guns getVariable ["requestQueue", []];
                            private _i = _now find _x;
                            if (_i >= 0) then { _now deleteAt _i };
                            _guns setVariable ["requestQueue", _now];
                        };
                    };
                };
            };
        } forEach ((_guns getVariable ["requestQueue", []]) select { true });
        _taken
    };

    case "unanswered": {
        _args params ["_request", "_guns"];
        private _logic = ["commander", [_request]] call ALIVE_fnc_OPCOMstrikeDrone;
        // too few of the enemy there for the guns is too few for a drone
        !isNull _logic && {(_request param [2, 1]) >= ((_guns getVariable ["intensityProfile", [420, 120, 75, 6, 2, 1, 90]]) select 4)}
            && {["request", [_logic, _request select 0, _request select 1, _request select 4]] call ALIVE_fnc_OPCOMstrikeDrone}
    };

    case "request": {
        _args params ["_logic", "_targetID", "_targetPos", ["_faction", "", [""]], ["_building", objNull, [objNull]]];
        private _debug = (toLower format ["%1", _logic getVariable ["debug", false]]) in ["true", "1"];
        private _fnc_no = {
            if (_debug) then { ["ALiVE OPCOM - strike drone not sent to grid %1: %2", mapGridPosition _targetPos, _this] call ALiVE_fnc_dump };
            false
        };
        private _why = ["ready", [_logic]] call ALIVE_fnc_OPCOMstrikeDrone;
        if (_why != "") exitWith { _why call _fnc_no };
        private _handler = _logic getVariable "handler";
        private _wait = (["level", [_logic]] call ALIVE_fnc_OPCOMstrikeDrone) select 2;
        if (((missionNamespace getVariable ["ALiVE_strikeDrones", []]) findIf { !(_x get "gone") && {(_x get "targetID") == _targetID} }) >= 0) exitWith { "one is on its way there" call _fnc_no };

        private _targetProfile = if (isNull _building) then { [ALIVE_profileHandler, "getProfile", _targetID] call ALIVE_fnc_profileHandler } else { [] };
        if (isNil "_targetProfile") exitWith { "the target is gone" call _fnc_no };

        private _sideText = toUpper ([_handler, "side", ""] call ALiVE_fnc_HashGet);
        private _side = [_sideText] call ALIVE_fnc_sideTextToObject;
        _why = ["clear", [_logic, _side, _targetPos, _building]] call ALIVE_fnc_OPCOMstrikeDrone;
        if (_why != "") exitWith { _why call _fnc_no };

        // from the Launch From marker, when there is one
        private _marker = _logic getVariable ["strikeDroneFrom", ""];
        _marker = if (_marker isEqualType "") then { trim _marker } else { "" };
        if (_marker != "" && {markerShape _marker == ""}) then {
            if !(_logic getVariable ["strikeDroneFromTold", false]) then {
                _logic setVariable ["strikeDroneFromTold", true];
                ["ALiVE OPCOM - strike drones: there is no marker called %1 (Launch From), so they come from the commander's own groups", _marker] call ALiVE_fnc_dump;
            };
            _marker = "";
        };
        private _players = allPlayers - entities "HeadlessClient_F";
        private _from = [];
        if (_marker != "") then { _from = markerPos _marker };
        if (_from isNotEqualTo [] && {(_from distance2D _targetPos) < DRONE_MARKER_MIN || {(_from distance2D _targetPos) > DRONE_MARKER_MAX}}) exitWith {
            "the target is not 1.5 to 30 km from the Launch From marker" call _fnc_no
        };
        if (_from isNotEqualTo [] && {(_players findIf { _x distance2D _from < 1500 }) >= 0}) exitWith { "a player is near the Launch From marker" call _fnc_no };

        // otherwise from behind its own lines: the furthest of its land groups in range, out of the players' sight. With a
        // marker the group nearest it stands in the record as the launcher
        private _launcher = [];
        private _best = [0, 1e10] select (_marker != "");
        {
            if (_x isEqualType [] && {([_x, "type", ""] call ALiVE_fnc_hashGet) == "entity"}
                && {(toUpper ([_x, "side", ""] call ALiVE_fnc_hashGet)) == _sideText}
                && {!([_x, "isPlayer", false] call ALiVE_fnc_hashGet)}) then {
                private _p = [_x, "position", [0,0,0]] call ALiVE_fnc_hashGet;
                if (_marker != "") then {
                    private _dist = _p distance2D _from;
                    if (_dist < _best) then { _launcher = _x; _best = _dist };
                } else {
                    private _dist = _p distance2D _targetPos;
                    if (_dist > _best && {_dist >= DRONE_RANGE_MIN} && {_dist <= DRONE_RANGE_MAX} && {!surfaceIsWater _p}
                        && {(_players findIf { _x distance2D _p < 1500 }) < 0}) then {
                        _launcher = _x;
                        _best = _dist;
                    };
                };
            };
        } forEach ((([ALIVE_profileHandler, "profiles"] call ALIVE_fnc_hashGet) select 2) select { true });
        if (_launcher isEqualTo []) exitWith {
            (["no group of its side is 3 to 10 km from the target and out of the players' sight", "its side has no groups"] select (_marker != "")) call _fnc_no
        };
        if (_marker == "") then { _from = +([_launcher, "position"] call ALiVE_fnc_hashGet) };
        _from set [2, 0];

        // seen or heard by nobody: settled on the ledger as one accurate round. A target that is spawned always gets a
        // real drone, or the kill would be nobody's
        private _way = (_targetPos vectorDiff _from) select [0, 2];
        _way pushBack 0;
        private _seen = (_players findIf {
            private _q = (getPosATL _x) vectorDiff _from;
            _q set [2, 0];
            private _u = ((_q vectorDotProduct _way) / ((_way vectorDotProduct _way) max 1)) max 0 min 1;
            (vectorMagnitude (_q vectorDiff (_way vectorMultiply _u))) < DRONE_VISUAL
        }) >= 0;
        // the commander's own look and the artillery's can both be here at once: taken for this one in one unbroken step
        private _nextWas = _logic getVariable ["strikeDroneNext", 0];
        isNil {
            _why = ["ready", [_logic]] call ALIVE_fnc_OPCOMstrikeDrone;
            if (_why == "" && {((missionNamespace getVariable ["ALiVE_strikeDrones", []]) findIf { !(_x get "gone") && {(_x get "targetID") == _targetID} }) >= 0}) then { _why = "one is on its way there" };
            if (_why == "") then {
                // for a minute at least while it is made, whatever the wait
                _logic setVariable ["strikeDroneNext", time + (_wait max 60)];
            };
        };
        if (_why != "") exitWith { _why call _fnc_no };
        private _done = if (!_seen && {!isNull _building || {!([_targetProfile, "active", false] call ALiVE_fnc_hashGet)}}) then {
            if (!isNull _building) exitWith {
                ["raze", [_building]] call ALIVE_fnc_OPCOMstrikeDrone;
                ["ALiVE OPCOM - virtual strike drone: %1 on %2 at grid %3: %4", _sideText, _targetID, mapGridPosition _targetPos, ["destroyed", "still standing"] select (alive _building)] call ALiVE_fnc_dump;
                true
            };
            ["settle", [_logic, _sideText, _launcher, _targetID, _targetProfile, _targetPos, _from]] call ALIVE_fnc_OPCOMstrikeDrone
        } else {
            private _class = ["class", [_logic, _side, _faction]] call ALIVE_fnc_OPCOMstrikeDrone;
            // in one unbroken step, so an add-on's own scripts can't start on it before they are turned off
            private _d = [];
            if (_class != "") then { isNil { _d = ["launch", [_logic, _side, _class, _from, _targetID, _targetPos, _launcher, _building]] call ALIVE_fnc_OPCOMstrikeDrone } };
            _d isNotEqualTo []
        };
        if (!_done) exitWith { _logic setVariable ["strikeDroneNext", _nextWas]; "it couldn't be made" call _fnc_no };
        private _left = _logic getVariable ["strikeDronesLeft", -1];
        if (_left > 0) then { _logic setVariable ["strikeDronesLeft", _left - 1] };
        _logic setVariable ["strikeDroneNext", time + _wait];
        private _hits = _logic getVariable ["strikeDroneHits", []];
        _hits pushBack [+_targetPos, time];
        _logic setVariable ["strikeDroneHits", _hits];
        if (!isNull _building) then { ALiVE_strikeDroneBuildingHits pushBack [+_targetPos, time, [_handler, "side", ""] call ALiVE_fnc_HashGet] };
        true
    };

    // through the guns' own virtual mission, as a battery of one round that is on no register. True when the round was used
    case "settle": {
        _args params ["_logic", "_sideText", "_launcher", "_targetID", "_targetProfile", "_targetPos", "_from"];
        private _record = [] call ALiVE_fnc_hashCreate;
        {
            [_record, _x select 0, _x select 1] call ALiVE_fnc_hashSet;
        } forEach [["entityID", [_launcher, "profileID", ""] call ALiVE_fnc_hashGet], ["kind", "drone"], ["vehicleIDs", []], ["side", _sideText], ["rounds", 1], ["state", "IDLE"]];
        [_logic, "virtualFireMission", [_record, _targetID, _targetProfile, _targetPos, _from, [0, 0, 15, 1], _launcher, false]] call ALIVE_fnc_MilArtillery;
        ([_record, "rounds"] call ALiVE_fnc_hashGet) <= 0
    };

    case "clear": {
        _args params ["_logic", "_side", "_pos", ["_building", objNull]];
        if (!isNull _building && {((allPlayers - entities "HeadlessClient_F") findIf { _x distance2D _pos < DRONE_CIVILIANS }) >= 0}) exitWith { "a player is too near the building" };
        if (isNull _logic) exitWith { "its commander is gone" };
        // the commander's own blacklist markers (read by the artillery's check under this name), and those of each artillery
        // module that serves its side
        _logic setVariable ["blacklist", _logic getVariable ["strikeDroneBlacklist", ""]];
        private _marker = [_logic, "blacklisted", [_pos, 50]] call ALIVE_fnc_MilArtillery;
        private _sideName = [_side] call ALIVE_fnc_sideToSideText;
        {
            if (_marker != "") exitWith {};
            // one with no commander synced to it lists no sides and serves any
            private _serves = if (isNull _x) then { ["-"] } else { _x getVariable ["handledSides", []] };
            if (_serves isEqualTo [] || {_sideName in _serves}) then {
                _marker = [_x, "blacklisted", [_pos, 50]] call ALIVE_fnc_MilArtillery;
            };
        } forEach (missionNamespace getVariable ["ALIVE_MilArtilleryInstances", []]);
        if (_marker != "") exitWith { format ["it is in the blacklist marker %1", _marker] };

        // its own side: soldiers, and vehicles with someone aboard, spawned or not
        private _fnc_friend = { ([_this, _side] call BIS_fnc_sideIsFriendly) };
        private _own = ((([ALIVE_profileHandler, "profiles"] call ALIVE_fnc_hashGet) select 2) findIf {
            _x isEqualType [] && {
                private _type = [_x, "type", ""] call ALiVE_fnc_hashGet;
                _type == "entity" || {_type == "vehicle" && {([_x, "entitiesInCommandOf", []] call ALiVE_fnc_hashGet) isNotEqualTo [] || {([_x, "entitiesInCargoOf", []] call ALiVE_fnc_hashGet) isNotEqualTo []}}}
            } && {([_x, "position", [0,0,0]] call ALiVE_fnc_hashGet) distance2D _pos < DRONE_OWN_SIDE} && {
                private _s = [_x, "side", ""] call ALiVE_fnc_hashGet;
                (if (_s isEqualType west) then { _s } else { [_s] call ALIVE_fnc_sideTextToObject }) call _fnc_friend
            } && {
                // those in an aircraft: spawned, they are looked at below; virtual, they count only when it isn't on its way
                private _air = if (([_x, "type", ""] call ALiVE_fnc_hashGet) == "vehicle") then { [_x, "vehicleClass", ""] call ALiVE_fnc_hashGet } else {
                    private _v = [ALIVE_profileHandler, "getProfile", (([_x, "vehiclesInCommandOf", []] call ALiVE_fnc_hashGet) + ([_x, "vehiclesInCargoOf", []] call ALiVE_fnc_hashGet)) param [0, ""]] call ALIVE_fnc_profileHandler;
                    if (isNil "_v") then { "" } else { [_v, "vehicleClass", ""] call ALiVE_fnc_hashGet }
                };
                !(_air isKindOf "Air") || {!([_x, "active", false] call ALiVE_fnc_hashGet) && {([_x, "waypoints", []] call ALiVE_fnc_hashGet) isEqualTo []}}
            }
        }) >= 0;
        private _at = [_pos select 0, _pos select 1, 0];
        private _men = [];
        if (!_own) then {
            {
                if (_x isKindOf "CAManBase") then { _men pushBack _x } else {
                    // a manned aircraft on the ground or low counts, one flying over or any drone doesn't
                    if (!(_x isKindOf "Air") || {((getPosATL _x) select 2) < 50 && {!unitIsUAV _x}}) then { _men append (crew _x) };
                };
            } forEach (_at nearEntities [["CAManBase", "LandVehicle", "Ship", "Air"], DRONE_OWN_SIDE]);
            _men = _men select { alive _x };
            _own = (_men findIf { !isNull group _x && {side group _x != civilian} && {(side group _x) call _fnc_friend} }) >= 0;
        };
        if (_own) exitWith { "its own side is too near" };

        // the people of ALiVE's crowds are agents, with no group
        private _civ = (_men findIf { (isNull group _x || {side group _x == civilian}) && {_x distance2D _at < DRONE_CIVILIANS} }) >= 0;
        if (!_civ && {!isNil "ALIVE_agentHandler"}) then {
            private _agents = [ALIVE_agentHandler, "agents"] call ALIVE_fnc_hashGet;
            if (!isNil "_agents" && {_agents isEqualType []} && {count _agents > 2}) then {
                _civ = ((_agents select 2) findIf {
                    _x isEqualType [] && {([_x, "type", ""] call ALiVE_fnc_hashGet) == "agent"} && {([_x, "position", [0,0,0]] call ALiVE_fnc_hashGet) distance2D _at < DRONE_CIVILIANS}
                }) >= 0;
            };
        };
        ["", "civilians are too near"] select _civ
    };

    case "class": {
        _args params ["_logic", "_side", ["_faction", "", [""]]];
        private _vehicles = configFile >> "CfgVehicles";
        private _fnc_ok = {
            _this != "" && {isClass (_vehicles >> _this)} && {getNumber (_vehicles >> _this >> "isUav") == 1}
            && {_this isKindOf "Plane"} && {getNumber (_vehicles >> _this >> "scope") > 0}
        };
        private _named = _logic getVariable ["strikeDroneClass", ""];
        _named = if (_named isEqualType "") then { trim _named } else { "" };
        // an add-on drone kept for players is never used, named or not
        private _refused = _named != "" && {((missionNamespace getVariable ["ALiVE_strikeDroneRefused", []]) findIf { _named isKindOf _x }) >= 0};
        if (!_refused && {_named call _fnc_ok}) exitWith { _named };
        if (_named != "" && {!(_logic getVariable ["strikeDroneClassTold", false])}) then {
            _logic setVariable ["strikeDroneClassTold", true];
            [["ALiVE OPCOM - strike drones: Drone Class %1 is not a fixed-wing drone in the loaded mods, so one is picked automatically",
                "ALiVE OPCOM - strike drones: Drone Class %1 is from an add-on made for players to fly, which ALiVE doesn't use, so one is picked automatically"] select _refused, _named] call ALiVE_fnc_dump;
        };

        // the listed add-on drones loaded here, looked up once: [class, side number, faction]
        if (isNil "ALiVE_strikeDroneClasses") then {
            private _bases = (keys (missionNamespace getVariable ["ALiVE_strikeDroneTypes", createHashMap])) select { isClass (_vehicles >> _x) };
            private _found = [];
            if (_bases isNotEqualTo []) then {
                // in one go: class by class in a script it took up to a minute, and the guns waited for it
                {
                    private _name = configName _x;
                    if ((_bases findIf { _name isKindOf _x }) >= 0 && {_name call _fnc_ok}) then {
                        _found pushBack [_name, getNumber (_x >> "side"), toLower getText (_x >> "faction")];
                    };
                } forEach ("getNumber (_x >> 'scope') == 2 && {getNumber (_x >> 'isUav') == 1}" configClasses _vehicles);
            };
            ALiVE_strikeDroneClasses = _found;
        };
        private _num = [east, west, independent] find _side;
        private _mine = ALiVE_strikeDroneClasses select { (_x select 2) == toLower _faction };
        if (_mine isEqualTo []) then { _mine = ALiVE_strikeDroneClasses select { (_x select 1) == _num } };
        if (_mine isNotEqualTo []) exitWith { (selectRandom _mine) select 0 };

        private _vanilla = ["O_UAV_02_dynamicLoadout_F", "B_UAV_02_dynamicLoadout_F", "I_UAV_02_dynamicLoadout_F"] param [_num, ""];
        if !(_logic getVariable ["strikeDroneVanillaTold", false]) then {
            _logic setVariable ["strikeDroneVanillaTold", true];
            ["ALiVE OPCOM - no strike drone add-on has one for %1 (%2), so its strike drones are %3", _side, _faction, [_vanilla, "not sent"] select (_vanilla == "")] call ALiVE_fnc_dump;
        };
        _vanilla
    };

    case "launch": {
        _args params ["_logic", "_side", "_class", "_from", "_targetID", "_targetPos", "_launcher", ["_building", objNull]];
        private _dir = _from getDir _targetPos;
        private _p = [_from select 0, _from select 1, ((getTerrainHeightASL _from) max 0) + DRONE_HEIGHT];
        private _uav = createVehicle [_class, ASLToAGL _p, [], 0, "FLY"];
        if (isNull _uav) exitWith { [] };
        // the add-on's own warhead and flight scripts off (and kept off by "fly", as an add-on can set them again as it starts)
        private _off = [];
        private _addon = false;
        {
            if (_class isKindOf _x) then { _off append _y; _addon = true };
        } forEach (missionNamespace getVariable ["ALiVE_strikeDroneTypes", createHashMap]);
        { _uav setVariable [_x select 0, _x select 1, true] } forEach _off;
        _uav setDir _dir;
        _uav setPosASL _p;
        createVehicleCrew _uav;
        private _crew = crew _uav;
        if (_crew isEqualTo []) exitWith { deleteVehicle _uav; [] };
        if ((side group (_crew select 0)) != _side) then {
            private _g = createGroup [_side, true];
            if (!isNull _g) then {
                private _old = group (_crew select 0);
                _crew joinSilent _g;
                if (!isNull _old && {(units _old) isEqualTo []}) then { deleteGroup _old };
            };
        };
        private _group = group (_crew select 0);
        // no group to be had (the game's limit for a side): no drone, or its kills would go to another side
        if (isNull _group || {side _group != _side}) exitWith {
            { deleteVehicle _x } forEach _crew;
            deleteVehicle _uav;
            if (!isNull _group) then { deleteGroup _group };
            []
        };
        _group deleteGroupWhenEmpty true;
        // kept on the server, out of the profiles (so out of the save) and out of advanced civilians
        {
            private _o = _x;
            { _o setVariable [_x, true, true] } forEach ["ALiVE_ignore_HC", "acex_headless_blacklist", "ALiVE_advciv_blacklist", "ALIVE_profileIgnore"];
        } forEach ([_uav, _group] + _crew);
        // read by the statistics (fnc_unitKilledEH): the side that flies it, whatever side its class is of
        _uav setVariable ["ALiVE_strikeDroneSide", _side, true];
        _group setBehaviour "CARELESS";
        _group setCombatMode "BLUE";
        _group allowFleeing 0;
        // the pilot only gives it a crew and a side; the flight is scripted
        { _x disableAI "MOVE"; _x disableAI "PATH"; _x disableAI "TARGET"; _x disableAI "AUTOTARGET" } forEach _crew;
        _uav lockDriver true;
        _uav setVehicleAmmo 0;
        { _uav setPylonLoadout [_forEachIndex + 1, "", true] } forEach (getPylonMagazines _uav);
        { _uav removeWeaponGlobal _x } forEach (weapons _uav);
        _uav engineOn true;
        // no player's UAV terminal can connect to it, joining in progress too
        private _jip = format ["ALiVE_strikeDroneLink_%1", netId _uav];
        ["nolink", [_uav]] remoteExecCall ["ALiVE_fnc_createFPVDrone", 0, _jip];
        ["hits", [_uav, _addon]] call ALIVE_fnc_OPCOMstrikeDrone;

        private _dist = _from distance2D _targetPos;
        private _aim = AGLToASL [_targetPos select 0, _targetPos select 1, 0];
        // a building is hit half way up; its walls are this far from its middle
        private _wide = 0;
        if (!isNull _building) then {
            (boundingBoxReal _building) params ["_low", "_high"];
            _aim = _building modelToWorldWorld [0, 0, ((_low select 2) + (_high select 2)) / 2];
            _aim set [2, (_aim select 2) max ((getTerrainHeightASL _aim) + 2)];
            _wide = 0.5 * (((_high select 0) - (_low select 0)) max ((_high select 1) - (_low select 1)));
        };
        private _head = [sin _dir, cos _dir, 0];
        private _d = createHashMapFromArray [
            ["logic", _logic], ["uav", _uav], ["crew", _crew], ["group", _group], ["off", _off], ["addon", _addon], ["nose", 1 max (((boundingBoxReal _uav) select 1) select 1) min 5], ["side", _side], ["launcher", _launcher], ["from", _from],
            ["targetID", _targetID], ["reported", _targetPos], ["aim", _aim], ["aimObj", objNull], ["tracked", isNull _building], ["building", _building], ["wide", _wide],
            ["phase", "cruise"], ["armed", true], ["gone", false], ["heading", _head], ["turnedTo", []], ["turnAt", 0], ["tick", 0], ["jip", _jip],
            ["last", _p], ["deadline", time + _dist / DRONE_SPEED + 60], ["debug", (toLower format ["%1", _logic getVariable ["debug", false]]) in ["true", "1"]]
        ];
        _uav setVectorDirAndUp [_head, [0, 0, 1]];
        _uav setVelocity (_head vectorMultiply DRONE_SPEED);
        if (isNil "ALiVE_strikeDrones") then { ALiVE_strikeDrones = [] };
        ALiVE_strikeDrones = (ALiVE_strikeDrones select { !(_x get "gone") }) + [_d];
        ["ALiVE OPCOM - strike drone: a %1 of %2 launched at grid %3 against %4 at grid %5, %6 m away", _class, _side, mapGridPosition _from, _targetID, mapGridPosition _targetPos, round _dist] call ALiVE_fnc_dump;
        addMissionEventHandler ["EachFrame", {
            _thisArgs params ["_d"];
            if (_d get "gone") exitWith { removeMissionEventHandler ["EachFrame", _thisEventHandler] };
            ["fly", [_d]] call ALIVE_fnc_OPCOMstrikeDrone;
        }, [_d]];
        _d
    };

    // every frame while it is up
    case "fly": {
        _args params ["_d"];
        private _uav = _d get "uav";
        if (isNull _uav) exitWith { ["end", [_d, "deleted"]] call ALIVE_fnc_OPCOMstrikeDrone };
        private _pos = getPosASL _uav;
        private _aim = _d get "aim";
        private _phase = _d get "phase";
        // broken up against its target, or shot in the last few metres before it: the warhead still goes off there. So it does
        // where it flew into something else in its dive, with nobody having hit it
        if (!alive _uav && {_phase == "dive"} && {_d get "armed"}
            && {(_pos distance _aim) < (DRONE_ON_TARGET + (_d get "wide")) || {(_uav getVariable ["ALiVE_strikeDroneHitBy", []]) isEqualTo []}}) exitWith {
            ["blow", [_d, _pos]] call ALIVE_fnc_OPCOMstrikeDrone;
        };
        if (!alive _uav) exitWith { ["wreck", [_d, "shot down"]] call ALIVE_fnc_OPCOMstrikeDrone };
        private _last = _d get "last";
        _d set ["last", _pos];
        private _head = _d get "heading";

        // once a second: where the target is, whether it may still be hit, and whether the flight is over
        if (time >= (_d get "tick")) then {
            _d set ["tick", time + 1];
            // its engine shot out or its pilot dead: down it comes
            if (["broken", [_uav]] call ALIVE_fnc_OPCOMstrikeDrone) exitWith {
                (_uav getVariable ["ALiVE_strikeDroneHitBy", []]) params [["_source", objNull], ["_instigator", objNull]];
                // brought down, not flown into something, so no warhead
                _uav setVariable ["ALiVE_strikeDroneHitBy", [_source, _instigator]];
                _uav setDamage [1, true, _source, _instigator];
            };
            {
                if ((_uav getVariable (_x select 0)) isNotEqualTo (_x select 1)) then { _uav setVariable [_x select 0, _x select 1, true] };
            } forEach (_d get "off");
            if (_d get "addon") then { ["hits", [_uav, true]] call ALIVE_fnc_OPCOMstrikeDrone };
            if (_phase in ["cruise", "dive"]) then {
                if (isNull (_d get "logic")) exitWith { ["disarm", [_d, "its commander is gone"]] call ALIVE_fnc_OPCOMstrikeDrone };
                if (_d get "tracked") then {
                    private _profile = [ALIVE_profileHandler, "getProfile", _d get "targetID"] call ALIVE_fnc_profileHandler;
                    private _at = [];
                    private _obj = objNull;
                    if (!isNil "_profile") then {
                        _at = [_profile, "position", []] call ALiVE_fnc_hashGet;
                        if ([_profile, "active", false] call ALiVE_fnc_hashGet) then {
                            _obj = if (([_profile, "type", ""] call ALiVE_fnc_hashGet) == "vehicle") then {
                                [_profile, "vehicle", objNull] call ALiVE_fnc_hashGet
                            } else {
                                private _units = ([_profile, "units", []] call ALiVE_fnc_hashGet) select { _x isEqualType objNull && {alive _x} };
                                private _lead = if (_units isEqualTo []) then { objNull } else { leader (_units select 0) };
                                vehicle ([_units param [0, objNull], _lead] select (_lead in _units))
                            };
                            if (isNil "_obj") then { _obj = objNull };
                            // something in the air is not chased
                            if (!isNull _obj && {alive _obj}) then {
                                _at = getPosATL _obj;
                                if ((_at select 2) > 15 && {_obj isKindOf "Air"}) then { _at = []; _obj = objNull };
                            } else { _obj = objNull };
                        };
                    };
                    // gone, or further off than it is worth following: the last place it was known to be
                    if (_at isEqualTo [] || {(_at distance2D (_d get "reported")) > DRONE_TRACK}) then {
                        _d set ["tracked", false];
                        _d set ["aimObj", objNull];
                        if (_d get "debug") then { ["ALiVE OPCOM - strike drone: %1 is gone or has moved off, going for the last place it was", _d get "targetID"] call ALiVE_fnc_dump };
                    } else {
                        _d set ["aimObj", _obj];
                        _aim = if (isNull _obj) then { AGLToASL [_at select 0, _at select 1, 0] } else { getPosASL _obj };
                        _d set ["aim", _aim];
                    };
                };
                if ((_pos distance2D _aim) < DRONE_CHECK_AT) then {
                    private _why = ["clear", [_d get "logic", _d get "side", ASLToATL _aim, _d get "building"]] call ALIVE_fnc_OPCOMstrikeDrone;
                    if (_why != "") then { ["disarm", [_d, _why]] call ALIVE_fnc_OPCOMstrikeDrone };
                };
                if (time > (_d get "deadline")) then { ["disarm", [_d, "it took too long"]] call ALIVE_fnc_OPCOMstrikeDrone };
            };
            // nobody there to see it go
            private _paused = (missionNamespace getVariable ["ALiVE_PAUSEMODULES_PAUSEDAT", -1]) >= 0;
            if (_paused || {(_d get "phase") in ["leave", "glide"]}) then {
                private _eyes = ["eyes", [allPlayers - entities "HeadlessClient_F"]] call ALiVE_fnc_createFPVDrone;
                if ((_eyes findIf { _x distance2D _pos < DRONE_UNSEEN }) < 0) exitWith { ["end", [_d, "out of sight"]] call ALIVE_fnc_OPCOMstrikeDrone };
                // someone has kept it in sight for 5 minutes: its engine stops and it glides down, over nobody
                if ((_d get "phase") == "leave" && {time > (_d get "deadline") + 300}
                    && {(["clear", [_d get "logic", _d get "side", (ASLToATL _pos) vectorAdd (_head vectorMultiply ((((ASLToAGL _pos) select 2) / 8) * DRONE_SPEED))]] call ALIVE_fnc_OPCOMstrikeDrone) in ["", "its commander is gone"]}) then {
                    _d set ["phase", "glide"];
                    _uav setFuel 0;
                    _uav engineOn false;
                };
            };
            _phase = _d get "phase";
        };
        if (_d get "gone" || {!alive _uav}) exitWith {};

        if (_phase == "dive") exitWith {
            private _obj = _d get "aimObj";
            if (!isNull _obj) then { _aim = (getPosASL _obj) vectorAdd ((velocity _obj) vectorMultiply (((_pos distance (getPosASL _obj)) / DRONE_DIVE_SPEED) min 3)); _d set ["aim", _aim] };
            private _to = _aim vectorDiff _pos;
            private _far = vectorMagnitude _to;
            if (_far < (DRONE_HARD + (_d get "wide")) && {isDamageAllowed _uav}) then { { _x allowDamage false } forEach ([_uav] + (crew _uav)) };
            // what an add-on hangs on it (its sound, its engine glow) is not in the way
            private _own = [_uav] + (attachedObjects _uav) + (crew _uav);
            // steered from its own last order: the airframe's drag and lift change the speed in between, and steering from
            // that added up until it dived into the ground well short. It starts from its heading: some are thrown upwards
            // for a moment just as the dive begins
            private _was = _d getOrDefault ["order", _head vectorMultiply DRONE_DIVE_SPEED];
            // on it, past it, or something solid in the way since the last frame or before the next
            // (from its nose, not its middle, or it could strike the target and break up first)
            private _next = _pos vectorAdd (_was vectorMultiply (((diag_deltaTime * 1.5) max 0.05) + ((_d get "nose") / DRONE_DIVE_SPEED)));
            private _hit = (lineIntersectsSurfaces [_last, _next, _uav, objNull, true, 5, "GEOM", "NONE"]) select {
                // nor is anything flying along with it, such as a bird
                private _o = _x select 2;
                !(_o in _own) && {isNull _o || {_o isEqualTo _obj} || {(vectorMagnitude (velocity _o)) < 25}}
            };
            // held up against a wall the line went through (some buildings have none for it): it is there
            // (over 0.4 s: it doesn't move on every frame)
            private _mark = _d getOrDefault ["mark", [_pos, time], true];
            if ((_pos distance (_mark select 0)) > 3) then { _mark = [_pos, time]; _d set ["mark", _mark] };
            private _held = _far < (DRONE_HARD + (_d get "wide")) && {time - (_mark select 1) > 0.4};
            if (_far < 3 || {_held} || {_far < 60 && {(_to vectorDotProduct _was) < 0}} || {_hit isNotEqualTo []} || {((ASLToAGL _pos) select 2) < 2}) exitWith {
                ["blow", [_d, if (_hit isNotEqualTo []) then { (_hit select 0) select 0 } else { [_pos, _aim vectorAdd [0, 0, 1]] select (_far < 15) }]] call ALIVE_fnc_OPCOMstrikeDrone;
            };
            // the nose comes down at up to 60 degrees a second
            private _dir = vectorNormalized (((vectorNormalized _was) vectorMultiply (1 - ((diag_deltaTime * 3) min 1))) vectorAdd ((vectorNormalized _to) vectorMultiply ((diag_deltaTime * 3) min 1)));
            private _order = _dir vectorMultiply DRONE_DIVE_SPEED;
            _d set ["order", _order];
            _uav setVelocity _order;
            if (time >= (_d get "turnAt")) then {
                _d set ["turnAt", time + 0.1];
                _uav setVectorDirAndUp [_dir, vectorNormalized ((_dir vectorCrossProduct [0, 0, 1]) vectorCrossProduct _dir)];
            };
        };

        if (_phase == "cruise") then {
            private _flat = _aim vectorDiff _pos;
            _flat set [2, 0];
            if ((vectorMagnitude _flat) > 1) then { _head = vectorNormalized _flat; _d set ["heading", _head] };
            if ((vectorMagnitude _flat) < DRONE_DIVE_AT) then { _d set ["phase", "dive"] };
        };
        private _glide = _phase == "glide";
        private _vz = -8;
        if (_glide) then {
            // down, with no blast
            if (((ASLToAGL _pos) select 2) < 3 || {(lineIntersectsSurfaces [_last, _pos vectorAdd (_head vectorMultiply ((_d get "nose") + (DRONE_SPEED * ((diag_deltaTime * 1.5) max 0.05)))), _uav, objNull, true, 1, "GEOM", "NONE"]) isNotEqualTo []}) then {
                _uav setDamage [1, false];
            };
        } else {
            private _ground = 0;
            { _ground = _ground max (getTerrainHeightASL (_pos vectorAdd (_head vectorMultiply _x))) } forEach [0, 100, 200, 350];
            _vz = (((_ground + DRONE_HEIGHT) - (_pos select 2)) * 0.5) max -8 min 25;
        };
        if (!alive _uav) exitWith {};
        _uav setVelocity ((_head vectorMultiply DRONE_SPEED) vectorAdd [0, 0, _vz]);
        // turned only when it needs to be: turning it every frame makes it judder on the players' screens
        if (time >= (_d get "turnAt")) then {
            _d set ["turnAt", time + 0.5];
            if ((_d get "turnedTo") isEqualTo [] || {((vectorDir _uav) vectorDotProduct _head) < 0.9995}) then {
                _d set ["turnedTo", _head];
                _uav setVectorDirAndUp [_head, [0, 0, 1]];
            };
        };
    };

    // who last hit it, for the kill if it comes down. An add-on's own Hit handlers go (some are only added seconds after it is
    // made, in a hosted game): one drops a second bomb when its drone is hit near the ground
    case "hits": {
        _args params ["_uav", "_addon"];
        // one shot that kills it often raises no Hit at all
        if !(_uav getVariable ["ALiVE_strikeDroneKilled", false]) then {
            _uav setVariable ["ALiVE_strikeDroneKilled", true];
            _uav addEventHandler ["Killed", {
                params ["_u", "_source", "_instigator"];
                private _who = [_source, _instigator] select (!isNull _instigator);
                if (!isNull _who && {_who != _u} && {!(_who in crew _u)}) then { _u setVariable ["ALiVE_strikeDroneHitBy", [_source, _instigator]] };
            }];
        };
        if (_addon) then { _uav removeAllEventHandlers "Hit" };
        _uav addEventHandler ["Hit", {
            params ["_u", "_source", "", "_instigator"];
            private _who = [_source, _instigator] select (!isNull _instigator);
            if (!isNull _who && {_who != _u} && {!(_who in crew _u)}) then { _u setVariable ["ALiVE_strikeDroneHitBy", [_source, _instigator]] };
        }];
    };

    case "broken": {
        _args params ["_uav"];
        // nil on an airframe with no such hit point
        private _engine = _uav getHitPointDamage "HitEngine";
        if (isNil "_engine") then { _engine = 0 };
        _engine >= 0.9 || {damage _uav >= 0.7} || {((crew _uav) findIf { alive _x }) < 0}
    };

    // it will not go off any more, whatever happens to it: it flies straight on until nobody can see it
    case "disarm": {
        _args params ["_d", "_why"];
        if !(_d get "armed") exitWith {};
        _d set ["armed", false];
        _d set ["phase", "leave"];
        { _x allowDamage true } forEach ([_d get "uav"] + crew (_d get "uav"));
        private _v = velocity (_d get "uav");
        _v set [2, 0];
        if ((vectorMagnitude _v) > 1) then { _d set ["heading", vectorNormalized _v] };
        ["ALiVE OPCOM - strike drone: called off at grid %1, %2; it flies on unarmed", mapGridPosition (_d get "uav"), _why] call ALiVE_fnc_dump;
    };

    // one blast, on the target or on what it struck in its dive
    case "blow": {
        _args params ["_d", "_at"];
        if (_d get "gone" || {!(_d get "armed")}) exitWith {};
        private _uav = _d get "uav";
        // shot out in the last second of its dive: brought down, not on target
        if ((_at distance (_d get "aim")) >= (DRONE_ON_TARGET + (_d get "wide")) && {(_uav getVariable ["ALiVE_strikeDroneHitBy", []]) isNotEqualTo []} && {["broken", [_uav]] call ALIVE_fnc_OPCOMstrikeDrone}) exitWith {
            (_uav getVariable ["ALiVE_strikeDroneHitBy", []]) params [["_source", objNull], ["_instigator", objNull]];
            _uav setDamage [1, true, _source, _instigator];
        };
        // a last look where it goes off, at most a moment after the last one
        private _why = ["clear", [_d get "logic", _d get "side", ASLToATL _at, _d get "building"]] call ALIVE_fnc_OPCOMstrikeDrone;
        if (_why != "") exitWith {
            ["disarm", [_d, _why]] call ALIVE_fnc_OPCOMstrikeDrone;
            // too low to pull out: it breaks up without a blast
            if (alive _uav) then { _uav setDamage [1, false] };
        };
        _d set ["armed", false];
        private _pilot = (crew _uav) param [0, objNull];
        // the drone is moved off and hidden, not deleted, for 5 minutes: the blast is credited to it and its pilot, and
        // a man it hurts can die well after it (as fnc_createFPVDrone)
        _uav setVariable ["ALiVE_IED_fpvStrike", true, true];
        _uav allowDamage false;
        { _x allowDamage false } forEach (crew _uav);
        _uav hideObjectGlobal true;
        _uav setPosASL (_at vectorAdd [0, 0, 400]);
        _uav enableSimulationGlobal false;
        { _x removeCuratorEditableObjects [[_uav] + (crew _uav), true] } forEach allCurators;
        private _fnc_state = { [damage _this, getAllHitPointsDamage _this param [2, []], str (_this getVariable ["ace_medical_openWounds", ""])] };
        private _near = [];
        {
            { _near pushBack [_x, _x call _fnc_state]; _x setVariable ["ALiVE_IED_fpvHit", [_uav, serverTime], true] } forEach ([_x] + ([crew _x, []] select (_x isKindOf "CAManBase")));
        } forEach ((ASLToAGL _at) nearEntities [["CAManBase", "LandVehicle", "Ship", "Air"], 40]);
        // one it didn't hurt is no kill of its own if it dies later of something else
        [{
            params ["_near", "_fnc_state", "_uav"];
            {
                _x params ["_who", "_was"];
                if (!isNull _who && {alive _who} && {(_who call _fnc_state) isEqualTo _was}
                    && {((_who getVariable ["ALiVE_IED_fpvHit", []]) param [0, objNull]) isEqualTo _uav}) then { _who setVariable ["ALiVE_IED_fpvHit", nil, true] };
            } forEach _near;
        }, [_near, _fnc_state, _uav], 3] call CBA_fnc_waitAndExecute;
        private _building = _d get "building";
        if (!isNull _building && {(_at distance (_d get "aim")) < (DRONE_ON_TARGET + (_d get "wide"))}) then {
            _building addEventHandler ["Killed", { ["kept", [_this select 0]] call ALIVE_fnc_OPCOMstrikeDrone }];
            // the blast can change it for a damaged one first: that is the one to bring down then
            private _swap = addMissionEventHandler ["BuildingChanged", {
                params ["_was", "_now", "_ruin"];
                _thisArgs params ["_d"];
                if (!_ruin && {_was isEqualTo (_d get "building")}) then { _d set ["building", _now] };
            }, [_d]];
            [{
                params ["_d", "_uav", "_pilot", "_swap"];
                removeMissionEventHandler ["BuildingChanged", _swap];
                ["raze", [_d get "building", _uav, _pilot]] call ALIVE_fnc_OPCOMstrikeDrone;
            }, [_d, _uav, _pilot, _swap], 1] call CBA_fnc_waitAndExecute;
        };
        private _shell = createVehicle [DRONE_AMMO, ASLToAGL _at, [], 0, "CAN_COLLIDE"];
        _shell setPosASL _at;
        _shell setVectorDirAndUp [[0, 0, -1], [0, 1, 0]];
        _shell setShotParents [_uav, _pilot];
        triggerAmmo _shell;
        ["ALiVE OPCOM - strike drone: exploded at grid %1, %2 m from its aim point", mapGridPosition (ASLToAGL _at), round (_at distance (_d get "aim"))] call ALiVE_fnc_dump;

        // a target that is still virtual was not there to be hurt: its loss is settled on the ledger
        if (_d get "tracked" && {(_at distance2D (_d get "aim")) < 40}) then {
            [_d] spawn {
                params ["_d"];
                private _id = _d get "targetID";
                private _profile = [ALIVE_profileHandler, "getProfile", _id] call ALIVE_fnc_profileHandler;
                if (isNil "_profile" || {[_profile, "active", false] call ALiVE_fnc_hashGet}) exitWith {};
                ["settle", [_d get "logic", toUpper str (_d get "side"), _d get "launcher", _id, _profile, ASLToATL (_d get "aim"), _d get "from"]] call ALIVE_fnc_OPCOMstrikeDrone;
            };
        };
        ["end", [_d, "exploded", 300]] call ALIVE_fnc_OPCOMstrikeDrone;
    };

    // brought down: no warhead goes off, and the wreck is cleared after a minute
    case "wreck": {
        _args params ["_d", "_why"];
        ["ALiVE OPCOM - strike drone: %1 at grid %2", ["came down unarmed", _why] select (_d get "armed"), mapGridPosition (_d get "uav")] call ALiVE_fnc_dump;
        _d set ["armed", false];
        ["end", [_d, _why, 60]] call ALIVE_fnc_OPCOMstrikeDrone;
    };

    case "end": {
        _args params ["_d", "_why", ["_after", 0]];
        if (_d get "gone") exitWith {};
        _d set ["gone", true];
        remoteExec ["", _d get "jip"];
        if (_d get "debug") then { ["ALiVE OPCOM - strike drone: flight over (%1)", _why] call ALiVE_fnc_dump };
        [_d get "uav", _d get "group", _after, _d get "crew"] spawn {
            params ["_uav", "_group", "_after", "_crew"];
            sleep _after;
            { if (!isNull _x) then { deleteVehicle _x } } forEach _crew;
            if (!isNull _uav) then { deleteVehicle _uav };
            if (!isNull _group && {(units _group) isEqualTo []}) then { deleteGroup _group };
        };
    };
}
