#include "\x\alive\addons\mil_c2istar\script_component.hpp"
SCRIPT(C2ISTARPrisonerCollect);

/* ----------------------------------------------------------------------------
Function: ALiVE_fnc_C2ISTARPrisonerCollect

Description:
Call for pickup: a player with a prisoner asks base to send someone to take him away.
At base he is questioned as he would be at a prison, and what he gives up goes to the
player who called.

Base is the nearest of, in order: a prison marker (an editor marker whose name or text
starts with "prison"), the side's active Player FOB, the side's respawn marker, an
objective the side's AI Commander holds, the side's Air Commander airfield, and the
AI Commander's HQ.

How he is fetched depends on the ground and on what the side has:
- a helicopter when base is over 3 km away or known enemies sit along the road, as
  long as the side has a transport helicopter and no known air defence reaches the
  pickup or base;
- a vehicle that drives out when base is within 6 km and the road is clear;
- otherwise nobody is seen to come: after a wait he is simply gone to base.
Nobody is sent while enemies are within 300 m of him.

Runs on the server. Reached from the soldier interaction window's "Call for pickup".

Parameters:
String - operation
    "request" [prisoner, caller]
Any - arguments

Returns:
Nothing

Author:
Jman
---------------------------------------------------------------------------- */

#define HOT_RADIUS 300
#define HELI_RANGE 3000
#define TRUCK_RANGE 6000

params [["_operation", "", [""]], ["_args", []]];

if (!isServer) exitWith {};

switch (_operation) do {

    case "request": {
        _args params [["_prisoner", objNull], ["_caller", objNull]];
        if (isNull _prisoner || {!alive _prisoner} || {isNull _caller}) exitWith {};

        // what the caller is told, in the window if it is open and as a hint if not
        private _fnc_tell = {
            params ["_text", ["_marks", []], ["_secs", 0]];
            if (isNull _caller) exitWith {};
            ALiVE_c2istar_soldierReply = [_text, _marks, _secs];
            if (local _caller) then { ["reply", ALiVE_c2istar_soldierReply] call ALiVE_fnc_C2ISTARSoldierInteract } else { (owner _caller) publicVariableClient "ALiVE_c2istar_soldierReply" };
        };

        if (_prisoner getVariable ["ALiVE_prisonerCollecting", false]) exitWith { [["STR_ALIVE_C2ISTAR_SI_COLLECT_ALREADY", name _prisoner]] call _fnc_tell };

        private _side = side group _caller;
        private _sideNum = [_side] call ALIVE_fnc_sideObjectToNumber;
        private _pSide = _prisoner getVariable ["ALiVE_prisonerSide", side group _prisoner];
        private _here = getPosATL _prisoner;

        // enemies about, other than prisoners; the rabbits and snakes the game puts round a player are "Man"
        // too, on no side, which every side counts as an enemy
        private _fnc_hostiles = {
            params ["_pos", "_radius"];
            (_pos nearEntities [["Man", "LandVehicle", "StaticWeapon"], _radius]) select {
                alive _x && {!(_x isKindOf "Animal")} && {!captive _x} && {!(_x getVariable ["ALiVE_surrendered", false])}
                && {(_side getFriend (side group _x)) < 0.6} && {side group _x != civilian}
                && {_x isKindOf "Man" || {(crew _x) findIf { alive _x } > -1}}
            }
        };
        if ([_here, HOT_RADIUS] call _fnc_hostiles isNotEqualTo []) exitWith { [["STR_ALIVE_C2ISTAR_SI_COLLECT_HOT"]] call _fnc_tell };

        // ---- base ----
        private _base = [];
        private _baseName = "";
        private _fnc_nearest = {
            params ["_list"];
            private _best = [];
            { if (_best isEqualTo [] || {((_x select 0) distance2D _here) < ((_best select 0) distance2D _here)}) then { _best = _x } } forEach _list;
            _best
        };
        private _sideText = ["EAST", "WEST", "GUER", "CIV"] select (_sideNum max 0 min 3);
        private _tiers = [
            // a prison marker
            {
                (allMapMarkers select {
                    ((_x find "_USER_DEFINED") != 0)
                    && {(((toLower _x) splitString " _-") param [0, ""]) == "prison" || {(((toLower markerText _x) splitString " _-") param [0, ""]) == "prison"}}
                }) apply { [markerPos _x, [markerText _x, "$STR_ALIVE_C2ISTAR_SI_BASE_PRISON"] select (markerText _x == "")] }
            },
            // the side's active Player FOB
            {
                ((missionNamespace getVariable ["ALiVE_FOB_registryMirror", []]) select { (_x select 1) == _sideText && {(_x select 4) == "active"} }) apply { [_x select 3, _x select 2] }
            },
            // the side's respawn marker
            {
                private _prefix = ["respawn_east", "respawn_west", "respawn_guerrila", "respawn_civilian"] select (_sideNum max 0 min 3);
                (allMapMarkers select { (toLower _x) find _prefix == 0 }) apply { [markerPos _x, "$STR_ALIVE_C2ISTAR_SI_BASE_BASE"] }
            },
            // an objective the side's AI Commander holds
            {
                private _out = [];
                {
                    private _s = [_x, "side", ""] call ALiVE_fnc_HashGet;
                    if (_s == "RESISTANCE") then { _s = "GUER" };
                    if (_s == _sideText) then {
                        {
                            private _c = [_x, "center", []] call ALiVE_fnc_HashGet;
                            if (!([_x, "deleted", false] call ALiVE_fnc_HashGet) && {count _c >= 2}
                                && {([_x, "opcom_state", ""] call ALiVE_fnc_HashGet) in ["reserve", "reserving", "idle"]}) then {
                                _out pushBack [_c, "$STR_ALIVE_C2ISTAR_SI_BASE_BASE"];
                            };
                        } forEach ([_x, "objectives", []] call ALiVE_fnc_HashGet);
                    };
                } forEach (missionNamespace getVariable ["OPCOM_instances", []]);
                _out
            },
            // the side's Air Commander airfield
            {
                (allMissionObjects "ALiVE_mil_ato") select {
                    private _f = _x getVariable ["faction", ""];
                    _f != "" && {getNumber (configFile >> "CfgFactionClasses" >> _f >> "side") == _sideNum}
                } apply { [getPos _x, "$STR_ALIVE_C2ISTAR_SI_BASE_AIRFIELD"] }
            },
            // the AI Commander's HQ
            {
                (allMissionObjects "ALiVE_mil_OPCOM") select {
                    private _h = _x getVariable "handler";
                    _h isEqualType [] && {private _s = [_h, "side", ""] call ALiVE_fnc_HashGet; if (_s == "RESISTANCE") then { _s = "GUER" }; _s == _sideText}
                } apply { [getPos _x, "$STR_ALIVE_C2ISTAR_SI_BASE_BASE"] }
            }
        ];
        {
            private _b = [call _x] call _fnc_nearest;
            if (_b isNotEqualTo []) exitWith { _base = [(_b select 0) select 0, (_b select 0) select 1, 0]; _baseName = _b select 1 };
        } forEach _tiers;
        if (_base isEqualTo []) exitWith { [["STR_ALIVE_C2ISTAR_SI_COLLECT_NOBASE"]] call _fnc_tell };
        private _dist = _base distance2D _here;

        // ---- what the side has ----
        if (isNil "ALiVE_c2istar_collectTypes") then { ALiVE_c2istar_collectTypes = createHashMap };
        private _fnc_types = {
            params ["_kind"];
            private _key = format ["%1|%2|%3", faction _caller, _sideNum, _kind];
            private _have = ALiVE_c2istar_collectTypes get _key;
            if (!isNil "_have") exitWith { _have };
            private _find = {
                params ["_fac"];
                private _t = if (_kind == "heli") then { [4, _fac, "Helicopter"] call ALiVE_fnc_findVehicleType } else { [2, _fac, "Car"] call ALiVE_fnc_findVehicleType };
                _t = _t select { getNumber (configFile >> "CfgVehicles" >> _x >> "isUav") == 0 && {getNumber (configFile >> "CfgVehicles" >> _x >> "side") == _sideNum} };
                // unarmed transport where the side has it, armed only if it has nothing else
                private _unarmed = _t select { !([_x] call ALiVE_fnc_isArmed) };
                [_t, _unarmed] select (_unarmed isNotEqualTo [])
            };
            _have = [faction _caller] call _find;
            if (_have isEqualTo []) then {
                {
                    if (getNumber (_x >> "side") == _sideNum) then { _have = [configName _x] call _find };
                    if (_have isNotEqualTo []) exitWith {};
                } forEach ("true" configClasses (configFile >> "CfgFactionClasses"));
            };
            ALiVE_c2istar_collectTypes set [_key, _have];
            _have
        };

        // ---- threats ----
        private _airThreat = !isNil "ALiVE_fnc_airThreatAt" && {
            ([_side, _here] call ALiVE_fnc_airThreatAt) isNotEqualTo [] || {([_side, _base] call ALiVE_fnc_airThreatAt) isNotEqualTo []}
        };
        // known enemies within 400 m of the straight line from base, a point every 500 m
        private _roadThreat = false;
        for "_d" from 0 to _dist step 500 do {
            private _p = _base getPos [_d, _base getDir _here];
            if (([_p, 400] call _fnc_hostiles) findIf { (_side knowsAbout _x) > 1 } > -1) exitWith { _roadThreat = true };
        };
        private _helis = if (_airThreat) then { [] } else { "heli" call _fnc_types };
        private _cars = if (_dist > TRUCK_RANGE || {_roadThreat}) then { [] } else { "car" call _fnc_types };
        private _method = switch (true) do {
            case (_helis isNotEqualTo [] && {_dist > HELI_RANGE || {_cars isEqualTo []}}): { "heli" };
            case (_cars isNotEqualTo []): { "car" };
            case (_helis isNotEqualTo []): { "heli" };
            default { "none" };
        };
        ["C2ISTAR: pickup for prisoner %1 at %2 by %3 from %4 (%5 m): %6 (air threat %7, road threat %8)",
            name _prisoner, mapGridPosition _here, name _caller, mapGridPosition _base, round _dist, _method, _airThreat, _roadThreat] call ALiVE_fnc_dump;

        _prisoner setVariable ["ALiVE_prisonerCollecting", true, true];
        // he waits where he is
        ["server", ["stay", _prisoner, _caller]] call ALiVE_fnc_C2ISTARSoldierInteract;

        private _minutes = 1 max round ((switch (_method) do {
            case "heli": { 90 + _dist / 45 };
            case "car":  { 60 + _dist / 9 };
            default      { (90 + _dist / 20) min 300 };
        }) / 60);
        // a helicopter or vehicle is told of once its pickup point is known, with the point marked
        if (_method == "none") then { [["STR_ALIVE_C2ISTAR_SI_COLLECT_WAIT", _baseName, name _prisoner, _minutes]] call _fnc_tell };

        [_prisoner, _caller, _method, _base, _baseName, _helis, _cars, _minutes, _fnc_tell, _fnc_hostiles, _side] spawn {
            params ["_prisoner", "_caller", "_method", "_base", "_baseName", "_helis", "_cars", "_minutes", "_fnc_tell", "_fnc_hostiles", "_side"];
            private _veh = objNull;
            private _grp = grpNull;
            private _ok = false;

            // the prisoner on the machine that owns him
            private _fnc_onPrisoner = {
                params ["_code", ["_arg", objNull]];
                if (local _prisoner) then { [_prisoner, _arg] call _code } else { [[_prisoner, _arg], _code] remoteExecCall ["call", _prisoner] };
            };
            // his AI is off for the ride: with it on he got straight out of the other side's vehicle, seat assigned
            // and cargo locked or not, and it drove back without him
            private _fnc_board = {
                [{
                    params ["_p", "_v"];
                    _p disableAI "ALL";
                    [_p, ""] remoteExecCall ["switchMove", 0];
                    _p assignAsCargo _v;
                    _p moveInCargo _v;
                }, _veh] call _fnc_onPrisoner;
            };
            private _fnc_unload = {
                [{
                    params ["_p", "_v"];
                    unassignVehicle _p;
                    moveOut _p;
                    // his AI back on, still held where he stands and as calm as his surrender left him
                    _p enableAI "ALL";
                    { _p disableAI _x } forEach ["PATH", "MOVE", "AUTOTARGET", "TARGET"];
                }, _veh] call _fnc_onPrisoner;
            };
            // the crew and their vehicle: their own group, kept off the profiles, never stopping to fight
            private _fnc_crew = {
                createVehicleCrew _veh;
                _grp = group effectiveCommander _veh;
                _grp setVariable ["ALIVE_profileIgnore", true, true];
                _grp setBehaviour "CARELESS";
                _grp setCombatMode "BLUE";
                _grp allowFleeing 0;
            };
            // gone once they are out of sight of every player, or after five minutes whatever
            private _fnc_leave = {
                if (isNull _veh) exitWith {};
                if (alive _veh && {canMove _veh}) then { _veh doMove (_base getPos [3000, random 360]); if (_veh isKindOf "Air") then { _veh land "NONE" } };
                [_veh, _grp] spawn {
                    params ["_v", "_g"];
                    private _t0 = time;
                    waitUntil { sleep 5; time > _t0 + 300 || {allPlayers findIf { (_x distance _v) < 1200 } == -1} };
                    { deleteVehicle _x } forEach (crew _v);
                    deleteVehicle _v;
                    if (!isNull _g) then { deleteGroup _g };
                };
            };
            private _fnc_wait = {
                params ["_cond", "_secs"];
                private _t0 = time;
                waitUntil { sleep 1; !alive _prisoner || {!isNull _veh && {!alive _veh || {!canMove _veh} || {!alive driver _veh}}} || {call _cond} || {time > _t0 + _secs} };
                alive _prisoner && {isNull _veh || {alive _veh && {canMove _veh} && {alive driver _veh}}} && {call _cond}
            };
            private _here = getPosATL _prisoner;

            switch (_method) do {
                case "heli": {
                    private _lz = [_here, 20, 200, 12, 0, 0.25, 0, [], [_here, _here]] call BIS_fnc_findSafePos;
                    _lz = [_lz select 0, _lz select 1, 0];
                    private _pad = createVehicle ["Land_HelipadEmpty_F", _lz, [], 0, "CAN_COLLIDE"];
                    [["STR_ALIVE_C2ISTAR_SI_COLLECT_HELI", _baseName, name _prisoner, _minutes], [[_lz, "hd_objective", ["STR_ALIVE_C2ISTAR_SI_MARK_PICKUP"]]], _minutes * 60 + 240] call _fnc_tell;
                    _veh = createVehicle [selectRandom _helis, _base getPos [300, _base getDir _lz], [], 0, "FLY"];
                    _veh setPos ((getPos _veh) vectorAdd [0, 0, 150]);
                    _veh setDir (_veh getDir _lz);
                    call _fnc_crew;
                    _veh flyInHeight 120;
                    _veh doMove _lz;
                    if ([{ (_veh distance2D _lz) < 400 }, _minutes * 60 + 300] call _fnc_wait) then {
                        _veh land "GET IN";
                        if ([{ isTouchingGround _veh || {((getPosATL _veh) select 2) < 2} }, 180] call _fnc_wait) then {
                            sleep 3;
                            call _fnc_board;
                            sleep 3;
                            _veh land "NONE";
                            _veh flyInHeight 120;
                            private _bp = [_base, 0, 150, 12, 0, 0.25, 0, [], [_base, _base]] call BIS_fnc_findSafePos;
                            private _padB = createVehicle ["Land_HelipadEmpty_F", [_bp select 0, _bp select 1, 0], [], 0, "CAN_COLLIDE"];
                            _veh doMove (getPos _padB);
                            if ([{ (_veh distance2D _padB) < 300 }, 900] call _fnc_wait) then {
                                _veh land "GET OUT";
                                if ([{ isTouchingGround _veh || {((getPosATL _veh) select 2) < 2} }, 180] call _fnc_wait) then {
                                    call _fnc_unload;
                                    _ok = true;
                                };
                            };
                            deleteVehicle _padB;
                        };
                    };
                    deleteVehicle _pad;
                };
                case "car": {
                    private _fnc_road = {
                        params ["_p"];
                        private _r = (_p nearRoads 300) select { isOnRoad _x };
                        if (_r isEqualTo []) exitWith { _p };
                        _r = [_r, [], { _x distance2D _p }, "ASCEND"] call BIS_fnc_sortBy;
                        getPosATL (_r select 0)
                    };
                    private _start = [_base] call _fnc_road;
                    private _stop = [_here] call _fnc_road;
                    [["STR_ALIVE_C2ISTAR_SI_COLLECT_CAR", _baseName, name _prisoner, _minutes], [[_stop, "hd_objective", ["STR_ALIVE_C2ISTAR_SI_MARK_PICKUP"]]], _minutes * 60 + 240] call _fnc_tell;
                    _veh = createVehicle [selectRandom _cars, _start, [], 10, "NONE"];
                    _veh setDir (_veh getDir _stop);
                    call _fnc_crew;
                    _veh forceFollowRoad true;
                    (driver _veh) doMove _stop;
                    if ([{ (_veh distance2D _stop) < 40 || {(_veh distance2D _prisoner) < 60} }, _minutes * 60 + 300] call _fnc_wait) then {
                        doStop (driver _veh);
                        sleep 3;
                        call _fnc_board;
                        sleep 3;
                        (driver _veh) doMove _start;
                        if ([{ (_veh distance2D _start) < 60 || {(_veh distance2D _base) < 80} }, 1200] call _fnc_wait) then {
                            doStop (driver _veh);
                            sleep 2;
                            call _fnc_unload;
                            _ok = true;
                        };
                    };
                };
                default {
                    // nobody is seen to come: he is gone to base once the wait is over, unless enemies are near
                    private _t0 = time;
                    waitUntil { sleep 5; !alive _prisoner || {time > _t0 + _minutes * 60 && {[getPosATL _prisoner, 300] call _fnc_hostiles isEqualTo []}} || {time > _t0 + _minutes * 60 + 600} };
                    if (alive _prisoner && {[getPosATL _prisoner, 300] call _fnc_hostiles isEqualTo []}) then {
                        // out of the players' group, if he was following
                        if (isPlayer leader group _prisoner) then { ["server", ["stay", _prisoner, leader group _prisoner]] call ALiVE_fnc_C2ISTARSoldierInteract };
                        _ok = true;
                    };
                };
            };

            if (_ok && {alive _prisoner}) then {
                // at base: put down on clear ground there, held, and questioned as at a prison
                private _drop = [_base, 0, 60, 2, 0, 0.5, 0, [], [_base, _base]] call BIS_fnc_findSafePos;
                if (vehicle _prisoner != _prisoner) then { call _fnc_unload; sleep 1 };
                [{ params ["_p", "_at"]; _p setPosATL [_at select 0, _at select 1, 0]; doStop _p; _p disableAI "PATH"; _p disableAI "MOVE" }, _drop] call _fnc_onPrisoner;
                _prisoner setVariable ["ALiVE_prisonerCollecting", nil, true];
                _prisoner setVariable ["ALiVE_prisonerDelivered", true, true];
                [["STR_ALIVE_C2ISTAR_SI_COLLECT_DONE", name _prisoner, _baseName]] call _fnc_tell;
                ["C2ISTAR: prisoner %1 taken to %2 at %3", name _prisoner, _baseName, mapGridPosition _base] call ALiVE_fnc_dump;
                // questioned for the caller while they are still in the game: the answers are shown on their screen
                if (!isNull _caller && {isPlayer _caller} && {!isNil "ALiVE_c2istar_fnc_interrogate"}) then { [_prisoner, _caller] call ALiVE_c2istar_fnc_interrogate };
                call _fnc_leave;
                // held there until nobody is near, then gone
                [_prisoner] spawn {
                    params ["_p"];
                    sleep 60;
                    waitUntil { sleep 20; !alive _p || {allPlayers findIf { (_x distance _p) < 300 } == -1} };
                    deleteVehicle _p;
                };
            } else {
                _prisoner setVariable ["ALiVE_prisonerCollecting", nil, true];
                if (alive _prisoner) then {
                    call _fnc_unload;
                    [["STR_ALIVE_C2ISTAR_SI_COLLECT_FAILED", name _prisoner]] call _fnc_tell;
                } else {
                    [["STR_ALIVE_C2ISTAR_SI_COLLECT_LOST", name _prisoner]] call _fnc_tell;
                };
                ["C2ISTAR: pickup for prisoner %1 failed (%2, prisoner alive %3, vehicle %4)", name _prisoner, _method, alive _prisoner, if (isNull _veh) then {"none"} else {[typeOf _veh, alive _veh]}] call ALiVE_fnc_dump;
                call _fnc_leave;
            };
        };
    };
};
