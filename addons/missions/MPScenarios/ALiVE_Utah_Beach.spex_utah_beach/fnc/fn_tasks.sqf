/*
    utah_fnc_tasks (server)

    The mission's task chain and the armour that goes with it (build step 4: plan items 10, 12, 26):
      1  Get ashore            done when the beachhead opens (UTAH_beachOpen)
      2  Destroy WN5           every gun, nest, pit and dug-in tank on the dune line silenced, with a count left
      3  Open the beach exits  Exit 2 and Exit 3 each clear of Germans within 100 m with a US soldier there
      4  Link up at Pouppeville  any US soldier within 150 m of the 101st squad holding the village
      5  Hold                  the second German attack on Exit 2 beaten: its armour dead, stopped or crewless
      optional: Silence the observers (the two radiomen on the dunes)
    All five done ends the mission with "Beachhead secured".

    Armour:
      - 4 Shermans come ashore 3 min after the first ramp drops, 2 below each exit, and push through it inland
      - a first German attack on Exit 2, 12 min after the beachhead opens
      - a bigger one when task 5 is given

    Author: Jman
*/
if (!isServer) exitWith {};

private _ger = [east, west, independent] select ((getNumber (configFile >> "CfgFactionClasses" >> "SPE_WEHRMACHT" >> "side")) min 2);
private _sea = 64;
UTAH_exitPos = [[5859, 3081, 0], [5445, 3547, 0]];   // the exit Pak 40s, looking down the exit roads
private _wn5 = [5829, 3122, 0];

// a place by its map name, else the given position
private _placeOf = {
    params ["_name", "_else"];
    private _l = (nearestLocations [_else, ["NameVillage", "NameCity", "NameLocal", "NameCityCapital"], 2500]) select { (toLower text _x) find (toLower _name) > -1 };
    if (_l isEqualTo []) then { _else } else { locationPosition (_l select 0) }
};
private _pouppeville = ["Pouppeville", [5650, 750, 0]] call _placeOf;
private _stMartin = ["Martin", [3950, 3050, 0]] call _placeOf;
private _stMarie = ["Marie", [4450, 450, 0]] call _placeOf;

private _task = {
    params ["_id", "_title", "_desc", "_dest", ["_state", "CREATED"], ["_parent", ""]];
    private _tid = if (_parent == "") then { _id } else { [_id, _parent] };
    [independent, _tid, [_desc, _title, ""], _dest, _state, -1, true, "default", true] call BIS_fnc_taskCreate;
};
private _done = { [_this, "SUCCEEDED", true] call BIS_fnc_taskSetState };

// a rally point and a respawn point where the US has taken ground (item 26)
UTAH_fnc_rallyAt = {
    params ["_pos", "_name"];
    private _p = _pos findEmptyPosition [0, 25, "Box_NATO_Ammo_F"];
    if (_p isEqualTo []) then { _p = _pos };
    private _o = createVehicle ["Box_NATO_Ammo_F", _p, [], 0, "NONE"];
    _o allowDamage false;
    _o setVariable ["ALIVE_profileIgnore", true, true];
    [independent, _o, _name] call BIS_fnc_addRespawnPosition;
    if (!isNil "ALiVE_fnc_rallyPoint") then { ["add", [_o, _name, "GUER", "script"]] call ALiVE_fnc_rallyPoint };
    ["| Utah Beach - rally point %1 at %2", _name, mapGridPosition _p] call ALiVE_fnc_dump;
    _o
};

// a German armoured group: tanks and a half-track of grenadiers from _from, attacking _to
// Each vehicle is a group of its own and starts on the road out of its village toward the exit; spawned together in
// the village centre they wedged in its houses and walls, and as one group in a wedge the lot crawled across the
// bocage at the pace of the one stuck (UTST13, 5 Dec: a StuG never moved, a Panzer IV was wrecked where it appeared)
UTAH_fnc_germanArmour = {
    params ["_from", "_to", "_tanks", "_tracks", "_ger"];
    // sized by the German radio posts still on the air (utah_fnc_inland): all 3 the full force, 1-2 about two
    // thirds, none half. Cutting the radios makes an attack smaller, never calls it off
    private _live = missionNamespace getVariable ["UTAH_radioLive", 3];
    private _share = [0.5, 0.67, 0.67, 1] select ((_live max 0) min 3);
    _tanks = _tanks select [0, (ceil ((count _tanks) * _share)) max 1];
    _tracks = (ceil (_tracks * _share)) max 1;
    private _classes = +_tanks;
    for "_i" from 1 to _tracks do { _classes pushBack "SPE_SdKfz250_1" };

    // the start spots: road pieces 250-750 m out of the village on the way to the exit, 40 m apart, clear of houses
    // and walls, outside the beachhead's 300 m and out of sight of both exits (within 1200 m of one)
    private _dir = _from getDir _to;
    private _bh = getMarkerPos "UTAH_BEACHHEAD";
    private _spots = [];
    for "_d" from 250 to 750 step 25 do {
        if (count _spots >= count _classes) exitWith {};
        private _c = _from getPos [_d, _dir];
        {
            if (count _spots >= count _classes) exitWith {};
            private _p = getPosATL _x;
            if ((_spots findIf { (_x select 0) distance2D _p < 40 }) < 0
                && {(_p distance2D _bh) > 300}
                && {(nearestTerrainObjects [_p, ["HOUSE", "BUILDING", "WALL", "FENCE", "CHURCH", "CHAPEL", "RUIN"], 8, false, true]) isEqualTo []}
                && {(nearestObjects [_p, ["House", "Wall"], 8]) isEqualTo []}
                // clear of trees and bushes too: a StuG made against one sat there for minutes (UTST15, 5 Dec)
                && {(nearestTerrainObjects [_p, ["TREE", "SMALL TREE", "BUSH"], 6, false, true]) isEqualTo []}
                && {(UTAH_exitPos findIf { (_x distance2D _p) < 1200 && {([objNull, "VIEW"] checkVisibility [AGLToASL _p vectorAdd [0, 0, 2], AGLToASL _x vectorAdd [0, 0, 2]]) > 0} }) < 0}) then {
                // facing along the road, the way to the exit
                private _next = roadsConnectedTo _x;
                private _face = _p getDir _to;
                if (_next isNotEqualTo []) then {
                    _next = [_next, [], { (getPosATL _x) distance2D _to }, "ASCEND"] call BIS_fnc_sortBy;
                    _face = _p getDir (getPosATL (_next select 0));
                };
                _spots pushBack [_p, _face];
            };
        } forEach ([_c nearRoads 60, [], { _x distance2D _c }, "ASCEND"] call BIS_fnc_sortBy);
    };
    // short of road spots, only the vehicles left over start in the village (UTST14: one short sent all three there)
    private _onRoad = count _spots;
    if (_onRoad < count _classes) then {
        ["| Utah Beach - German armour: only %1 of %2 road spots out of %3, so the rest start in the village", _onRoad, count _classes, mapGridPosition _from] call ALiVE_fnc_dump;
        for "_i" from 0 to ((count _classes) - _onRoad - 1) do {
            private _c = _classes select (_onRoad + _i);
            private _p = (_from getPos [35 * _i, _dir + 90]) findEmptyPosition [0, 40, _c];
            if (_p isEqualTo []) then { _p = _from getPos [35 * _i, _dir + 90] };
            _spots pushBack [_p, _p getDir _to];
        };
    };

    private _vehs = [];
    {
        (_spots select _forEachIndex) params ["_p", "_face"];
        private _v = createVehicle [_x, _p, [], 0, ["NONE", "CAN_COLLIDE"] select (_forEachIndex < _onRoad)];
        _v setDir _face;
        _v setVectorUp (surfaceNormal _p);
        _v setVariable ["ALIVE_profileIgnore", true, true];
        createVehicleCrew _v;
        private _g = createGroup [_ger, true];
        _g setVariable ["ALIVE_profileIgnore", true, true];
        { [_x] joinSilent _g } forEach crew _v;
        if (_x == "SPE_SdKfz250_1") then {
            // grenadiers in the back: the Wehrmacht's mechanised recon team, else riflemen
            for "_k" from 1 to ((_v emptyPositions "cargo") min 6) do {
                private _u = _g createUnit ["SPE_GER_rifleman", [0, 0, 0], [], 0, "CAN_COLLIDE"];
                _u moveInCargo _v;
            };
        };
        { _x setVariable ["ALIVE_profileIgnore", true, true]; _x setVariable ["ALiVE_ignore_HC", true, true] } forEach units _g;
        // 10 s with damage off while it settles where it was made
        { _x allowDamage false } forEach ([_v] + units _g);
        [_v, units _g] spawn { params ["_v", "_men"]; sleep 10; { _x allowDamage true } forEach ([_v] + _men) };
        // on the roads at speed until 600 m short of the exit; SAFE only sets how they start, and the group goes to
        // COMBAT on its own once fired on. Then up to 150 m short ready for a fight, and the attack itself
        _g setBehaviour "SAFE";
        _g setCombatMode "RED";
        _g setSpeedMode "FULL";
        private _back = _to getDir _from;
        {
            _x params ["_pos", "_type", "_beh", "_speed"];
            private _w = _g addWaypoint [_pos, 0];
            _w setWaypointType _type;
            _w setWaypointBehaviour _beh;
            _w setWaypointSpeed _speed;
            _w setWaypointFormation "COLUMN";
        } forEach [[_to getPos [600, _back], "MOVE", "SAFE", "FULL"], [_to getPos [150, _back], "MOVE", "AWARE", "NORMAL"], [_to, "SAD", "COMBAT", "NORMAL"]];
        _vehs pushBack _v;
    } forEach _classes;

    // a vehicle that has hardly moved for a minute (more than 400 m from the exit, driver alive) is sent on again; after
    // three tries, with no player within 800 m, it is put on the road 30 m ahead. One that has not left its start spot
    // 25 s after it was made is put on the road at once: sending it on never freed one there, only the road put did,
    // three minutes late (UTST16, 5 Dec: a StuG in the first attack and a Panzer IV in the second)
    [_vehs, _to] spawn {
        params ["_vehs", "_to"];
        private _t0 = time;
        { _x setVariable ["UTAH_stuckAt", [getPosATL _x, time, 0]]; _x setVariable ["UTAH_atStart", true] } forEach _vehs;
        private _put = {
            params ["_v", "_g"];
            if ((allPlayers findIf { alive _x && {(_x distance2D _v) < 800} }) >= 0) exitWith { false };
            private _ahead = _v getPos [30, _v getDir (waypointPosition [_g, currentWaypoint _g])];
            // a road at least 25 m from where it sits: the nearest one can be the piece it is stuck on (UTST15)
            private _r = [(_ahead nearRoads 150) select { (_x distance2D _v) >= 25 }, [], { _x distance2D _ahead }, "ASCEND"] call BIS_fnc_sortBy;
            if (_r isEqualTo []) exitWith { false };
            _v setPosATL (getPosATL (_r select 0));
            true
        };
        while { !(_vehs call UTAH_fnc_armourBeaten) && {time - _t0 < 2400} } do {
            // every 10 s for the first two minutes, to catch one that never leaves its start spot
            sleep ([20, 10] select (time - _t0 < 120));
            {
                private _v = _x;
                (_v getVariable ["UTAH_stuckAt", [getPosATL _v, time, 0]]) params ["_was", "_since", "_tries"];
                if (!alive _v || {!canMove _v} || {!alive driver _v} || {(_v distance2D _to) < 400}) then { continue };
                // stopped to fight is not stuck: an assault gun halts to fire (UTST14 nudged StuGs firing 600 m out)
                private _cmd = effectiveCommander _v;
                if (!isNull _cmd && {(_cmd targets [true, 1200]) isNotEqualTo []}) then {
                    // logged once each time it stops to fight, so a run shows the skip happening
                    if !(_v getVariable ["UTAH_fighting", false]) then {
                        _v setVariable ["UTAH_fighting", true];
                        ["| Utah Beach - German %1 fighting at %2, %3 m from the exit, so not counted as stuck", typeOf _v, mapGridPosition _v, round (_v distance2D _to)] call ALiVE_fnc_dump;
                    };
                    _v setVariable ["UTAH_stuckAt", [getPosATL _v, time, 0]];
                    continue;
                };
                _v setVariable ["UTAH_fighting", false];
                if ((_v distance2D _was) > 10) then { _v setVariable ["UTAH_stuckAt", [getPosATL _v, time, 0]]; _v setVariable ["UTAH_atStart", false]; continue };
                private _g = group driver _v;
                if ((_v getVariable ["UTAH_atStart", false]) && {time - _since >= 25}) then {
                    _v setVariable ["UTAH_atStart", false];
                    private _at = mapGridPosition _v;
                    if ([_v, _g] call _put) then {
                        ["| Utah Beach - German %1 had not left its start spot at %2 after %3 s, put on the road at %4", typeOf _v, _at, round (time - _since), mapGridPosition _v] call ALiVE_fnc_dump;
                    };
                    _v setVariable ["UTAH_stuckAt", [getPosATL _v, time, 0]];
                    continue;
                };
                if (time - _since < 60) then { continue };
                _tries = _tries + 1;
                if (_tries <= 3) then {
                    _g setCurrentWaypoint [_g, currentWaypoint _g];
                    (driver _v) doMove (waypointPosition [_g, currentWaypoint _g]);
                    ["| Utah Beach - German %1 stuck at %2, sent on (try %3)", typeOf _v, mapGridPosition _v, _tries] call ALiVE_fnc_dump;
                } else {
                    if ([_v, _g] call _put) then {
                        ["| Utah Beach - German %1 stuck, put on the road at %2", typeOf _v, mapGridPosition _v] call ALiVE_fnc_dump;
                    };
                    _tries = 0;
                };
                _v setVariable ["UTAH_stuckAt", [getPosATL _v, time, _tries]];
            } forEach _vehs;
        };
    };
    ["| Utah Beach - German armour: %1 vehicles from %2 on %3, %4 starting on the road at %5", count _vehs, mapGridPosition _from, mapGridPosition _to,
        _onRoad min (count _vehs), (_spots select [0, _onRoad]) apply { mapGridPosition (_x select 0) }] call ALiVE_fnc_dump;
    _vehs
};
// out of the fight: destroyed, unable to move, or with nobody left inside
UTAH_fnc_armourBeaten = {
    (_this findIf { alive _x && {canMove _x} && {({ alive _x } count crew _x) > 0} }) < 0
};

// ---- 1: get ashore, 2: WN5, optional: observers
["utah_ashore", "Get ashore", "Land on Utah Beach and get off the sand. The beachhead opens once the beach is clear of Germans.", getMarkerPos "UTAH_BEACHHEAD", "ASSIGNED"] call _task;
["utah_wn5", "Destroy WN5", "Strongpoint WN5 and the dune line: machine-gun nests, guns, mortar pits and dug-in tanks. Silence every one.", _wn5] call _task;

[_done] spawn {
    params ["_done"];
    // the marker moves to the first wave's beach at the run-in
    waitUntil { sleep 5; missionNamespace getVariable ["UTAH_runIn", false] };
    sleep 10;
    ["utah_ashore", getMarkerPos "UTAH_BEACHHEAD"] call BIS_fnc_taskSetDestination;
    waitUntil { sleep 5; missionNamespace getVariable ["UTAH_beachOpen", false] };
    "utah_ashore" call _done;
};

[_task, _done] spawn {
    params ["_task", "_done"];
    waitUntil { sleep 5; !isNil "UTAH_observers" && {UTAH_observers isNotEqualTo []} };
    waitUntil { sleep 5; missionNamespace getVariable ["UTAH_runIn", false] };
    ["utah_observers", "Silence the observers (optional)", "Two German artillery observers with radios in the dunes call down the batteries on the beach. Kill them and the guns fire blind.", objNull] call _task;
    waitUntil { sleep 10; (UTAH_observers findIf { alive _x }) < 0 };
    "utah_observers" call _done;
    ["| Utah Beach - the artillery observers are dead"] call ALiVE_fnc_dump;
};

[_done, _wn5] spawn {
    params ["_done", "_wn5"];
    waitUntil { sleep 5; !isNil "UTAH_defencePosts" };
    private _posts = UTAH_defencePosts select { (_x select 0) in ["mg", "gun", "pak", "tank", "mortar", "flak"] };
    private _manned = {
        { private _o = _x select 1; alive _o && {({ alive _x } count crew _o) > 0} } count _posts
    };
    private _last = -1;
    waitUntil {
        sleep 15;
        private _n = call _manned;
        if (_n != _last) then {
            _last = _n;
            ["utah_wn5", [format ["Strongpoint WN5 and the dune line: machine-gun nests, guns, mortar pits and dug-in tanks. Positions still manned: %1 of %2.", _n, count _posts], "Destroy WN5", ""]] call BIS_fnc_taskSetDescription;
        };
        _n == 0
    };
    "utah_wn5" call _done;
    [_wn5, "WN5"] call UTAH_fnc_rallyAt;
    ["| Utah Beach - WN5 silenced"] call ALiVE_fnc_dump;
};

// ---- the Shermans: 3 min after the first ramp, 2 below each exit, through it and inland
// UTST10: 3 of 4 got through. The fourth ran into its pair at the Exit 3 gap, backed off, took the engine's long way
// round (its path to the Exit 3 road goal was 1.2 km) and stuck on the gate line further north. Now each pair is one
// group in column, the second tank comes in 25 s behind the first, Exit 3's tanks stop on open ground 80 m in rather
// than at a road the engine can only reach the long way, and a tank that stands still short of its exit is sent at the
// gap again
[_sea] spawn {
    params ["_sea"];
    waitUntil { sleep 5; !isNil "UTAH_rampDownAt" };
    sleep 180;
    private _tanks = [];
    private _route = [];     // [tank, exit] for the watch below
    {
        private _exit = _x;
        private _mouth = _exit getPos [40, _sea];
        private _goal = _exit getPos [80, _sea + 180];
        if (_forEachIndex == 0) then {
            // Exit 2: the nearest road 100-250 m inland, else open ground 150 m in (UTST8-10: both tanks there passed)
            private _in = _exit getPos [150, _sea + 180];
            private _roads = (_in nearRoads 120) select { private _d = _exit distance2D _x; _d > 100 && {_d < 250} };
            _goal = if (_roads isEqualTo []) then { _in } else { getPosATL (([_roads, [], { _x distance2D _in }, "ASCEND"] call BIS_fnc_sortBy) select 0) };
        };
        private _g = createGroup [independent, true];
        _g setVariable ["ALIVE_profileIgnore", true, true];
        _g setFormation "COLUMN";
        _g setBehaviour "AWARE";
        _g setCombatMode "YELLOW";
        { private _w = _g addWaypoint [_x, 0]; _w setWaypointType "MOVE"; _w setWaypointCompletionRadius 12 } forEach [_exit getPos [70, _sea], _exit getPos [15, _sea], _exit getPos [40, _sea + 180], _goal];
        private _h = _g addWaypoint [_goal, 0]; _h setWaypointType "HOLD";
        {
            if (_forEachIndex > 0) then { sleep 25 };
            private _start = _mouth getPos [90, _sea];
            private _t = createVehicle ["SPE_M4A1_75", _start, [], 0, "NONE"];
            _t setDir (_sea + 180);
            _t setVariable ["ALIVE_profileIgnore", true, true];
            _t allowDamage false;
            _t spawn { sleep 15; _this allowDamage true };
            createVehicleCrew _t;
            { [_x] joinSilent _g; _x setVariable ["ALIVE_profileIgnore", true, true]; _x setVariable ["ALiVE_ignore_HC", true, true] } forEach crew _t;
            _tanks pushBack _t;
            _route pushBack [_t, _exit, 0];
        } forEach [0, 1];
    } forEach UTAH_exitPos;
    UTAH_shermans = _tanks;
    ["| Utah Beach - %1 Shermans ashore", count _tanks] call ALiVE_fnc_dump;
    ["Shermans are coming ashore below the exits."] remoteExec ["utah_fnc_hint", 0];

    // the watch: for 8 min, a tank that has not moved for 30 s and is not yet 40 m inland of its exit is sent at the
    // gap again: in front of it if it is still on the beach side, else through it
    private _end = time + 480;
    while { time < _end && {(_route findIf { (_x select 2) >= 0 }) > -1} } do {
        sleep 15;
        {
            _x params ["_t", "_exit", "_still"];
            if (_still < 0) then { continue };
            // inland of the gap by 40 m, or out of the fight: done with it
            if (!alive _t || {!canMove _t} || {((_t distance2D (_exit getPos [40, _sea + 180])) < 25)} || {(_t distance2D _exit) > 400}) then { _x set [2, -1]; continue };
            if (abs speed _t < 1) then { _x set [2, _still + 1] } else { _x set [2, 0] };
            if ((_x select 2) >= 2) then {
                _x set [2, 0];
                private _seaSide = (_t distance2D (_exit getPos [40, _sea])) < (_t distance2D (_exit getPos [40, _sea + 180]));
                private _to = if (_seaSide) then { _exit getPos [15, _sea] } else { _exit getPos [40, _sea + 180] };
                (effectiveCommander _t) doMove _to;
                ["| Utah Beach - a Sherman stood still at %1, sent to %2", mapGridPosition _t, mapGridPosition _to] call ALiVE_fnc_dump;
            };
        } forEach _route;
    };
};

// ---- 3: the exits, then the first German attack
[_task, _done, _ger, _stMartin] spawn {
    params ["_task", "_done", "_ger", "_stMartin"];
    waitUntil { sleep 5; missionNamespace getVariable ["UTAH_beachOpen", false] };
    ["utah_exits", "Open the beach exits", "Take the two exits off the beach, so the armour and the follow-up waves can move inland. Each is held once no German is within 100 m and a US soldier is there.", objNull, "ASSIGNED"] call _task;
    ["utah_exit2", "Exit 2", "The La Madeleine causeway, below WN5.", UTAH_exitPos select 0, "CREATED", "utah_exits"] call _task;
    ["utah_exit3", "Exit 3", "The northern exit, covered by a StuG.", UTAH_exitPos select 1, "CREATED", "utah_exits"] call _task;

    // the first German attack: 12 min after the beachhead opens, on Exit 2
    [_ger, _stMartin] spawn {
        params ["_ger", "_from"];
        sleep 720;
        private _to = UTAH_exitPos select 0;
        UTAH_attack1 = [_from, _to, ["SPE_PzKpfwIV_G", "SPE_StuG_III_G_Early"], 1, _ger] call UTAH_fnc_germanArmour;
        private _m = createMarker ["UTAH_attack1", _from];
        _m setMarkerType "hd_warning"; _m setMarkerColor "ColorRed"; _m setMarkerText "German armour";
        ["German armour reported moving on Exit 2."] remoteExec ["utah_fnc_hint", 0];
        // the marker follows the lead vehicle while it lives
        while { !(UTAH_attack1 call UTAH_fnc_armourBeaten) } do {
            private _lead = UTAH_attack1 select { alive _x };
            if (_lead isNotEqualTo []) then { _m setMarkerPos getPosATL (_lead select 0) };
            sleep 20;
        };
        deleteMarker _m;
        ["| Utah Beach - the first German attack is beaten"] call ALiVE_fnc_dump;
    };

    private _held = [false, false];
    waitUntil {
        sleep 10;
        {
            if !(_held select _forEachIndex) then {
                private _near = _x nearEntities [["CAManBase", "LandVehicle", "StaticWeapon"], 100];
                if ((_near findIf { alive _x && {side group _x == _ger || {side _x == _ger}} }) < 0
                    && {(_near findIf { alive _x && {side _x == independent} }) > -1}) then {
                    _held set [_forEachIndex, true];
                    (["utah_exit2", "utah_exit3"] select _forEachIndex) call _done;
                    [_x, ["Exit 2", "Exit 3"] select _forEachIndex] call UTAH_fnc_rallyAt;
                };
            };
        } forEach UTAH_exitPos;
        (_held find false) < 0
    };
    "utah_exits" call _done;
    ["| Utah Beach - both exits open"] call ALiVE_fnc_dump;
};

// ---- 4: link up with the 101st at Pouppeville
[_task, _done, _pouppeville] spawn {
    params ["_task", "_done", "_pos"];
    // the squad holds the village from the start: a static group, outside the profile system
    private _classes = ("(configName _x) find 'SPE_US_' == 0 && {getNumber (_x >> 'scope') == 2} && {(configName _x) find '101' > -1} && {configName _x isKindOf 'CAManBase'}" configClasses (configFile >> "CfgVehicles")) apply { configName _x };
    if (_classes isEqualTo []) then { _classes = ["SPE_US_Rifleman"] };
    private _g = createGroup [independent, true];
    _g setVariable ["ALIVE_profileIgnore", true, true];
    for "_i" from 0 to 5 do {
        private _u = _g createUnit [_classes select (_i mod count _classes), _pos, [], 15, "NONE"];
        _u setVariable ["ALIVE_profileIgnore", true, true];
        _u setVariable ["ALiVE_ignore_HC", true, true];
        _u disableAI "PATH";
        _u setUnitPos "MIDDLE";
    };
    _g setBehaviour "AWARE";
    UTAH_airborne = _g;
    ["| Utah Beach - 101st squad at Pouppeville %1: %2 men (%3)", mapGridPosition _pos, count units _g, _classes select 0] call ALiVE_fnc_dump;

    waitUntil { sleep 10; "utah_exits" call BIS_fnc_taskCompleted };
    ["utah_linkup", "Link up at Pouppeville", "Men of the 101st Airborne dropped in the night and hold Pouppeville. Push inland and reach them.", _pos, "ASSIGNED"] call _task;
    waitUntil {
        sleep 10;
        private _at = getPosATL leader _g;
        if ((units _g) findIf { alive _x } < 0) then { _at = _pos };
        ((_at nearEntities [["CAManBase", "LandVehicle"], 150]) findIf { alive _x && {side group _x == independent} && {group _x != _g} }) > -1
    };
    "utah_linkup" call _done;
    [_pos, "Pouppeville"] call UTAH_fnc_rallyAt;
    ["| Utah Beach - linked up with the 101st at Pouppeville"] call ALiVE_fnc_dump;
};

// ---- 5: hold against the second attack, then the end
[_task, _done, _ger, _stMarie] spawn {
    params ["_task", "_done", "_ger", "_from"];
    waitUntil { sleep 10; "utah_linkup" call BIS_fnc_taskCompleted };
    sleep 60;
    private _to = UTAH_exitPos select 0;
    ["utah_hold", "Hold the beachhead", "A bigger German attack, with tanks, is coming on Exit 2. Hold the exit until their armour is destroyed or turns back.", _to, "ASSIGNED"] call _task;
    UTAH_attack2 = [_from, _to, ["SPE_PzKpfwIV_G", "SPE_PzKpfwIV_G", "SPE_StuG_III_G_Early", "SPE_StuG_III_G_Early"], 2, _ger] call UTAH_fnc_germanArmour;
    private _m = createMarker ["UTAH_attack2", _from];
    _m setMarkerType "hd_warning"; _m setMarkerColor "ColorRed"; _m setMarkerText "German counter-attack";
    ["German armour is attacking Exit 2 in strength. Hold the exit!"] remoteExec ["utah_fnc_hint", 0];
    private _t0 = time;
    // beaten, or 20 min on with the exit still in US hands
    waitUntil {
        sleep 15;
        private _lead = UTAH_attack2 select { alive _x };
        if (_lead isNotEqualTo []) then { _m setMarkerPos getPosATL (_lead select 0) };
        (UTAH_attack2 call UTAH_fnc_armourBeaten)
        || {time - _t0 > 1200 && {((_to nearEntities [["CAManBase", "LandVehicle"], 100]) findIf { alive _x && {side group _x == independent} }) > -1}}
    };
    deleteMarker _m;
    "utah_hold" call _done;
    ["| Utah Beach - the counter-attack is beaten after %1 s", round (time - _t0)] call ALiVE_fnc_dump;

    waitUntil { sleep 5; (["utah_ashore", "utah_wn5", "utah_exits", "utah_linkup", "utah_hold"] findIf { !(_x call BIS_fnc_taskCompleted) }) < 0 };
    sleep 15;
    ["| Utah Beach - all tasks done: beachhead secured"] call ALiVE_fnc_dump;
    ["BeachheadSecured", true] remoteExec ["BIS_fnc_endMission", 0];
};
