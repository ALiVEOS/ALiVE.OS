/*
* Filename:
* initServer.sqf
*
* Description:
* Executed only on the server when the mission starts.
*
* Author: Jman
* Creation date: 04/12/2026
*
* Where players start and respawn
* -------------------------------
* ALiVE's Start From Ship stands its own groups on the ship's helipad memory points, or failing those on flat open
* deck it finds by looking straight down on the ship (mil_opcom, fnc_OPCOM.sqf, shipStart). The Naval Legends
* destroyer sab_nl_sims has neither: the rig run of 4 Dec logged "0 parts, 1 helipads", the last-resort spot 20 m
* above the ship's middle. So there is no spot on its deck known to be safe for a player, and players do not start
* on it. They start in two SPEX_LCVP landing craft, with their squads, moved at the start to a line of departure
* about 1 km off the beach: each slot's
* init line seats the unit (player or AI) as a passenger in the craft beside it (utah_fnc_seat), and
* utah_fnc_boardBoat (from initPlayerLocal.sqf) catches a player it missed, such as a late joiner whose craft has gone.
* An AI coxswain drives each craft, with the helm locked to players. Craft 1 and 2 run in, line abreast, with the
* first AI wave (or 5 minutes after the start) to the beach that wave lands on. At the beach everyone goes over the
* side, and the coxswain takes the craft back to its mooring; from then on a craft runs in 30 s after a player gets
* aboard.
*
* Respawn (MenuPosition) is a third craft, UTAH_LCVP_3, moored with the others. A craft that is sunk, or stuck on its
* way home, is put back at its mooring after a minute with a fresh coxswain, but never while a player is in it, on it
* or within 150 m of it. Once no Wehrmacht soldier is left within 300 m of the UTAH_BEACHHEAD marker and an American
* is standing
* there, the beachhead becomes a second respawn point.
*/
// ====================================================================================
["Initialize", [true]] call BIS_fnc_dynamicGroups;

if (isDedicated) then {
    disableRemoteSensors true;
};

// A logged-in admin's Zeus can see and move everything
[] spawn {
    while {true} do {
        {
            if (!isNull (getAssignedCuratorUnit _x)) then {
                _x addCuratorEditableObjects [allUnits + vehicles, true];
            };
        } forEach allCurators;
        sleep 10;
    };
};

// The morning of 6 June 1944: low cloud and a little wind, no rain
0 setOvercast 0.6;
0 setRain 0;
0 setFog 0.03;
forceWeatherChange;

// ====================================================================================
// Where the craft run in to: the beach the first AI wave lands on. OPCOM picks it (the objective nearest the ship that
// it attacks) and names it in shipBeachheadID; until it has, the UTAH_BEACHHEAD marker stands in. The craft aim for
// the last stretch of water on the line from the ship
// A player, or the test stand-in a NUC probe sets up in place of one (UTAH_standIn): the craft loop treats both the same,
// so the player paths can be checked with no client
UTAH_fnc_isPlayer = { isPlayer _this || {_this getVariable ["UTAH_standIn", false]} };

UTAH_fnc_landingFor = {
    params ["_target"];
    private _from = getPosASL UTAH_SHIP;
    private _dir = _from getDir _target;
    private _point = +_target;
    for "_d" from 0 to (_from distance2D _target) step 10 do {
        private _p = _from getPos [_d, _dir];
        if !(surfaceIsWater _p) exitWith { _point = _from getPos [(_d - 20) max 0, _dir] };
    };
    _point
};
UTAH_fnc_beachhead = {
    private _centre = [];
    {
        if (_x isEqualType [] && {[_x, "shipStart", false] call ALiVE_fnc_HashGet}) then {
            private _id = [_x, "shipBeachheadID", ""] call ALiVE_fnc_HashGet;
            if (_id != "") then {
                {
                    if (([_x, "objectiveID", ""] call ALiVE_fnc_HashGet) == _id) exitWith { _centre = [_x, "center", []] call ALiVE_fnc_HashGet };
                } forEach ([_x, "objectives", []] call ALiVE_fnc_HashGet);
            };
        };
    } forEach (missionNamespace getVariable ["OPCOM_instances", []]);
    _centre
};
UTAH_landingPoint = [getMarkerPos "UTAH_BEACHHEAD"] call UTAH_fnc_landingFor;

// The line of departure: the craft wait 800 m off the beach, on the line from the ship, 60 m apart, with the spare
// craft behind and the first wave's six craft on either side. They go in together 25 s after the start, so the
// first ramp drops about 3 minutes in (Jman, UTST4: waiting for ALiVE's wave from the ship took 9-10 minutes).
// ALiVE's own waves from the ship follow as the second and later waves
UTAH_lineOfDeparture = UTAH_landingPoint getPos [800, UTAH_landingPoint getDir (getPosASL UTAH_SHIP)];

// The first wave: six landing craft of the mission's own, each with an AI rifle squad, abreast of the player craft
// 60 m apart. They are run by the same craft loop as the player craft: in together, ramp, the squads push inland
// (UTAH_fnc_unload), and back out to the line. Squads are kept out of ALiVE's profiles (no commander owns them)
UTAH_waveCraft = [];
{
    private _toBeach = UTAH_lineOfDeparture getDir UTAH_landingPoint;
    private _p = UTAH_lineOfDeparture getPos [_x, _toBeach + 90];
    private _name = format ["UTAH_WAVE_%1", _forEachIndex + 1];
    private _boat = createVehicle ["SPEX_LCVP", [0, 0, 0], [], 0, "CAN_COLLIDE"];
    _boat setDir _toBeach;
    _boat setPosASL [_p select 0, _p select 1, 0];
    missionNamespace setVariable [_name, _boat, true];
    [_boat, _name] remoteExec ["setVehicleVarName", 0, _boat];
    UTAH_waveCraft pushBack [_name, _x];
} forEach [-240, -180, -120, 120, 180, 240];
{
    _x params ["_name", "_side", "_back"];
    private _boat = missionNamespace getVariable [_name, objNull];
    if (!isNull _boat) then {
        private _toBeach = UTAH_lineOfDeparture getDir UTAH_landingPoint;
        private _p = (UTAH_lineOfDeparture getPos [_side, _toBeach + 90]) getPos [_back, _toBeach + 180];
        _boat setDir _toBeach;
        _boat setPosASL [_p select 0, _p select 1, (getPosASL _boat) select 2];
    };
} forEach [["UTAH_LCVP_1", -60, 0], ["UTAH_LCVP_2", 60, 0], ["UTAH_LCVP_3", 0, 80]];

// Landing craft: remember where each is moored, and keep the spare one as a respawn point
UTAH_moorings = (["UTAH_LCVP_1", "UTAH_LCVP_2", "UTAH_LCVP_3"] + (UTAH_waveCraft apply { _x select 0 })) apply {
    private _boat = missionNamespace getVariable [_x, objNull];
    [_x, typeOf _boat, getPosASL _boat, getDir _boat]
} select { (_x select 1) != "" };
// the clients read it too: a player at a mooring is seated there, not put ashore (utah_fnc_boardBoat)
publicVariable "UTAH_moorings";
// the spare craft is the respawn point while it is there; the beachhead respawn later does not depend on it
private _spare = missionNamespace getVariable ["UTAH_LCVP_3", objNull];
UTAH_respawnBoat = if (isNull _spare) then { [] } else { [independent, _spare] call BIS_fnc_addRespawnPosition };


// Each craft has an AI coxswain, so a player never has to drive; the helm is locked to players
UTAH_fnc_coxswain = {
    params ["_boat"];
    if (!alive _boat || {alive (driver _boat)}) exitWith {};
    private _grp = createGroup [independent, true];
    _grp setVariable ["ALIVE_profileIgnore", true, true];
    private _cox = _grp createUnit ["SPE_US_Rifleman", getPosATL _boat, [], 0, "CAN_COLLIDE"];
    _cox moveInDriver _boat;
    // kept on the server: moved to a headless client, it ignored the server's orders and the craft never left (UTCLI, 4 Dec)
    _cox setVariable ["ALiVE_ignore_HC", true, true];
    _boat lockDriver true;
    // men aboard stay aboard under fire until the ramp drops: left to the game, cargo AI got out at sea when shot at
    // and SPEX lowered the ramp for them, 300-1000 m out (UTST4)
    [_boat, [false, false]] remoteExecCall ["setUnloadInCombat", _boat];
    _boat setVariable ["ALIVE_profileIgnore", true, true];
    // the coxswain only steers: no stopping to fight, no running off, and lasts the trip
    { _cox disableAI _x } forEach ["AUTOCOMBAT", "TARGET", "AUTOTARGET", "FSM"];
    _cox allowFleeing 0;
    _cox allowDamage false;
    _grp setBehaviour "CARELESS";
    _grp setCombatMode "BLUE";
    _grp setSpeedMode "FULL";
};
{ [missionNamespace getVariable [_x select 0, objNull]] call UTAH_fnc_coxswain } forEach UTAH_moorings;

// the first wave's squads, seated in their craft (SPE's 1944 rifle squad)
{
    _x params ["_name"];
    private _boat = missionNamespace getVariable [_name, objNull];
    private _grp = createGroup [independent, true];
    _grp setVariable ["ALIVE_profileIgnore", true, true];
    {
        private _u = _grp createUnit [_x, getPosATL _boat, [], 0, "CAN_COLLIDE"];
        _u moveInCargo _boat;
        _u setVariable ["ALIVE_profileIgnore", true, true];
    } forEach ["SPE_US_HBT44_SquadLead", "SPE_US_HBT44_Assist_SquadLead", "SPE_US_HBT44_Autorifleman", "SPE_US_HBT44_Rifleman",
        "SPE_US_HBT44_Rifleman", "SPE_US_HBT44_Grenadier", "SPE_US_HBT44_AT_Soldier", "SPE_US_HBT44_Engineer"];
    _grp setBehaviour "AWARE";
} forEach UTAH_waveCraft;
["| Utah Beach - first wave: %1 craft with %2 men at the line of departure", count UTAH_waveCraft, 8 * count UTAH_waveCraft] call ALiVE_fnc_dump;

// The coxswain's orders go to the machine its unit is on: move and doMove only act where the unit is local
UTAH_fnc_drive = {
    params ["_cox", "_to"];
    if (!alive _cox) exitWith {};
    if (count _to == 0) exitWith { [_cox] remoteExecCall ["doStop", _cox] };
    [group _cox, _to] remoteExecCall ["move", _cox];
    [_cox, _to] remoteExecCall ["doMove", _cox];
};

// The run in is a straight line of points 75 m apart from where the craft is to its target, driven with
// setDriveOnPath: a single far waypoint let the AI pathfind and weave across the water (item 47)
UTAH_fnc_driveStraight = {
    params ["_cox", "_to"];
    private _boat = vehicle _cox;
    if (!alive _cox || {_boat == _cox}) exitWith {};
    private _from = getPosASL _boat;
    private _dir = _from getDir _to;
    private _len = _from distance2D _to;
    private _path = [];
    for "_d" from 75 to _len step 75 do { private _p = _from getPos [_d, _dir]; _path pushBack [_p select 0, _p select 1, 0] };
    _path pushBack [_to select 0, _to select 1, 0];
    [_cox, _to] call UTAH_fnc_drive;
    [_boat, _path] remoteExecCall ["setDriveOnPath", _cox];
};

// The coxswain is held still from grounding until the craft leaves: left to itself it kept trying for a path end on
// dry land and backed the craft up under the men walking off (UTCLI2, 4 Dec). On release it backs off slowly first
UTAH_fnc_hold = {
    params ["_cox", "_hold"];
    if (!alive _cox) exitWith {};
    if (_hold) then {
        [_cox, []] call UTAH_fnc_drive;
        [_cox, "MOVE"] remoteExecCall ["disableAI", _cox];
    } else {
        [_cox, "MOVE"] remoteExecCall ["enableAI", _cox];
    };
};
// A craft has grounded when it has stopped with the sea bed under its bow less than 1.5 m down: the test SPEX's own
// LCVP "Open ramp" action uses
UTAH_fnc_grounded = {
    params ["_boat"];
    (abs speed _boat < 1) && {(getTerrainHeightASL (_boat modelToWorld (_boat selectionPosition "pos_cargo_dir_1"))) > -1.5}
};
UTAH_fnc_ramp = {
    params ["_boat", "_down"];
    [_boat, ["ramp_rotate", [0, 1] select _down]] remoteExecCall ["animateDoor", _boat];
};

// Whoever gets out of a craft whose ramp is down (a player choosing to, or AI ordered out) stands on the hold floor
// just behind the ramp, facing the bow, and walks off down it; the game's own get-out points put them beside the hull
// in the water. The floor is found by a line down through the hull, so no height is assumed; with no floor found
// they keep the game's spot
UTAH_fnc_toDeck = {
    params ["_unit", "_boat"];
    if (!alive _unit || {(_boat doorPhase "ramp_rotate") < 0.9}) exitWith {};
    private _y = (((boundingBoxReal _boat) select 1) select 1) - 3;
    private _side = 0.9 - random 1.8;
    private _hit = (lineIntersectsSurfaces [_boat modelToWorldWorld [_side, _y, 3], _boat modelToWorldWorld [_side, _y, -3], _unit, objNull, true, 4, "GEOM", "FIRE"])
        select { (_x select 2) isEqualTo _boat };
    if (_hit isEqualTo []) exitWith {};
    _unit setPosASL (((_hit select 0) select 0) vectorAdd [0, 0, 0.05]);
    _unit setDir (getDir _boat);
};
UTAH_fnc_deckEH = {
    params ["_boat"];
    if (_boat getVariable ["UTAH_deckEH", false]) exitWith {};
    _boat setVariable ["UTAH_deckEH", true];
    _boat addEventHandler ["GetOut", { params ["_boat", "", "_unit"]; [_unit, _boat] call UTAH_fnc_toDeck }];
};

// With the ramp down the AI aboard go out over the bow; players seated in the hold are put out on their own machine
// (utah_fnc_playerOut). A squad led by AI pushes
// inland to the objective the wave is taking; a player's AI squadmates follow the player
UTAH_fnc_unload = {
    params ["_boat"];
    private _out = (crew _boat) select { _x != driver _boat && {!(_x call UTAH_fnc_isPlayer)} };
    private _groups = [];
    { _groups pushBackUnique (group _x) } forEach _out;
    // one at a time, 0.4 s apart, so they file off the ramp; each walks 25 m on, off the bow into the shallows
    [_out, _boat] spawn {
        params ["_out", "_boat"];
        {
            if (alive _x && {vehicle _x == _boat}) then {
                [_x] remoteExecCall ["unassignVehicle", _x];
                [[_x], false] remoteExecCall ["allowGetIn", _x];
                [_x] remoteExecCall ["moveOut", _x];
                [_x, _boat getPos [25, getDir _boat]] remoteExecCall ["doMove", _x];
                sleep 0.4;
            };
        } forEach _out;
    };
    // AI still assigned to the craft climb back in (rig test of 4 Dec), so each group lets it go
    { [_x, _boat] remoteExecCall ["leaveVehicle", leader _x] } forEach _groups;
    private _inland = UTAH_landingPoint getPos [400, (getPosASL UTAH_SHIP) getDir UTAH_landingPoint];
    private _goal = [] call UTAH_fnc_beachhead;
    if (_goal isEqualTo []) then { _goal = _inland };
    {
        private _g = _x;
        if ((leader _g) call UTAH_fnc_isPlayer) then {
            // once they are off the ramp (12 s), back into formation on the player
            _g spawn { sleep 12; { if (!(_x call UTAH_fnc_isPlayer)) then { [_x, leader _this] remoteExecCall ["doFollow", _x] } } forEach (units _this) };
        } else {
            [_g, _inland, _goal] spawn {
                params ["_g", "_inland", "_goal"];
                sleep 12;
                { [[_x], true] remoteExecCall ["allowGetIn", _x] } forEach (units _g);
                for "_i" from (count waypoints _g - 1) to 0 step -1 do { deleteWaypoint [_g, _i] };
                _g setBehaviour "AWARE"; _g setCombatMode "RED"; _g setSpeedMode "FULL";
                (_g addWaypoint [_inland, 30]) setWaypointType "MOVE";
                (_g addWaypoint [_goal, 50]) setWaypointType "SAD";
            };
        };
    } forEach _groups;
    count _out
};

// The first run of craft 1 and 2 and the first wave goes in 25 s after the start. The landing point moves to the beach
// ALiVE's commander attacks first, if it has picked one, and the beachhead marker with it
UTAH_runIn = false;
[] spawn {
    // everyone goes in together once a player has been aboard 10 s (time to read the opening hint), or after 3 minutes
    // with nobody: a player who joins as the mission starts is not left behind (on the test rig the client joins late)
    private _firstAboard = -1;
    waitUntil {
        sleep 1;
        if (_firstAboard < 0 && {(UTAH_moorings findIf { private _b = missionNamespace getVariable [_x select 0, objNull]; ((crew _b) findIf { _x call UTAH_fnc_isPlayer }) > -1 }) > -1}) then { _firstAboard = time };
        (_firstAboard >= 0 && {time - _firstAboard > 10}) || {time > 180}
    };
    private _beach = [] call UTAH_fnc_beachhead;
    if (_beach isNotEqualTo []) then {
        UTAH_landingPoint = [_beach] call UTAH_fnc_landingFor;
        "UTAH_BEACHHEAD" setMarkerPos (UTAH_landingPoint getPos [40, (getPosASL UTAH_SHIP) getDir UTAH_landingPoint]);
    };
    UTAH_runIn = true;
    ["| Utah Beach - landing craft run in at %1 s, to %2", round time, mapGridPosition UTAH_landingPoint] call ALiVE_fnc_dump;
};

[] spawn {
    // name of a craft -> [state, first run done, time the state started, time a player was first seen aboard]
    // states: "moored" (waiting by the ship), "running" (heading for the beach), "beached" (putting its load ashore),
    // "returning" (heading back to its mooring)
    private _crafts = createHashMap;
    { _crafts set [_x select 0, ["moored", false, time, -1]] } forEach UTAH_moorings;
    // the craft go in line abreast, 60 m apart
    private _offsets = createHashMapFromArray ([["UTAH_LCVP_1", -60], ["UTAH_LCVP_2", 60], ["UTAH_LCVP_3", 0]] + UTAH_waveCraft);
    private _since = createHashMap;
    while {true} do {
        sleep 3;
        {
            _x params ["_name", "_class", "_posASL", "_dir"];
            private _boat = missionNamespace getVariable [_name, objNull];
            private _mooring = ASLToAGL _posASL;
            (_crafts get _name) params ["_state", "_ranOnce", "_stateTime", "_aboardSince"];
            private _cox = driver _boat;
            private _riders = (crew _boat) - [_cox];
            private _players = _riders select { (_x call UTAH_fnc_isPlayer) && {alive _x} };

            if (alive _boat) then {
                [_boat] call UTAH_fnc_deckEH;
                if (!alive _cox) then { [_boat] call UTAH_fnc_coxswain; _cox = driver _boat };
                if (_players isEqualTo []) then { _aboardSince = -1 } else { if (_aboardSince < 0) then { _aboardSince = time } };
                switch (_state) do {
                    case "moored": {
                        // a ramp left down at the mooring (SPEX lowers it when someone leaves the craft) comes up
                        if ((_boat doorPhase "ramp_rotate") > 0.5 && {(time - _stateTime) > 5}) then { [_boat, false] call UTAH_fnc_ramp };
                        // craft 1 and 2 first go with the wave, whoever is aboard (an AI squad rides too); the spare
                        // craft, and any craft after its first run, leaves 30 s after a player gets aboard
                        private _go = if (!_ranOnce && {_name != "UTAH_LCVP_3"}) then {
                            UTAH_runIn && {_riders isNotEqualTo []}
                        } else {
                            (_players isNotEqualTo []) && {(time - _aboardSince) >= 30}
                        };
                        if (_go && {alive _cox}) then {
                            // aimed 100 m past the landing point, so the craft keeps going until it grounds at the waterline
                            private _in = (getPosASL UTAH_SHIP) getDir UTAH_landingPoint;
                            private _to = (UTAH_landingPoint getPos [_offsets getOrDefault [_name, 0], _in + 90]) getPos [100, _in];
                            _boat setVariable ["UTAH_dest", _to];
                            _boat setVariable ["UTAH_slowSince", nil];
                            [_cox, _to] call UTAH_fnc_driveStraight;
                            _state = "running"; _stateTime = time; _ranOnce = true;
                            ["| Utah Beach - %1 running in with %2 aboard (%3 players); coxswain on the server %4 (owner %5)", _name, count _riders, count _players,
                                local _cox, owner _cox] call ALiVE_fnc_dump;
                        };
                    };
                    case "running": {
                        private _dest = _boat getVariable ["UTAH_dest", UTAH_landingPoint];
                        // kept level with the front of the wave: more than 40 m nearer the beach than the leading quarter
                        // of the AI landing craft heading in, the craft slows to 6 km/h until they catch up, so they hit
                        // the sand together (UTCLI2: the player craft landed 90-240 s before the AI boats; held to the
                        // middle of the wave in UTST3, 40-60 s after the first)
                        // only the player craft pace, only against the first wave's craft, and never in the last 400 m
                        // (Jman, UTST4: the run-in took too long held to ALiVE's slower wave from the ship)
                        private _wave = if (_name in ["UTAH_LCVP_1", "UTAH_LCVP_2", "UTAH_LCVP_3"] && {(_boat distance2D UTAH_landingPoint) > 400}) then {
                            (UTAH_waveCraft apply { missionNamespace getVariable [_x select 0, objNull] }) select { alive _x && {alive driver _x}
                                && {(_x distance2D UTAH_landingPoint) < 2000} && {(_x doorPhase "ramp_rotate") < 0.5} }
                        } else { [] };
                        private _ahead = if (_wave isEqualTo []) then { false } else {
                            private _d = (_wave apply { _x distance2D UTAH_landingPoint }); _d sort true;
                            ((_d select floor (count _d / 4)) - (_boat distance2D UTAH_landingPoint)) > 40
                        };
                        if (_ahead isNotEqualTo (_boat getVariable ["UTAH_pacing", false])) then {
                            _boat setVariable ["UTAH_pacing", _ahead];
                            [_boat, [1000, 6] select _ahead] remoteExecCall ["limitSpeed", _cox];
                        };
                        if (speed _boat < 1) then {
                            if (isNil { _boat getVariable "UTAH_slowSince" }) then { _boat setVariable ["UTAH_slowSince", time] };
                        } else {
                            _boat setVariable ["UTAH_slowSince", nil];
                        };
                        // the ramp drops only once the craft has grounded. Stopped anywhere short of that, the coxswain is
                        // sent on again every 20 s; it never unloads at sea (UTCLI, 4 Dec: both craft emptied 1 km out).
                        // The one exception: stuck for 2 minutes within 150 m of the waterline (on an obstacle), it
                        // drops the ramp there
                        private _slow = time - (_boat getVariable ["UTAH_slowSince", time]);
                        private _grounded = [_boat] call UTAH_fnc_grounded;
                        if (!_grounded && {_slow > 20} && {(time - (_boat getVariable ["UTAH_pushedAt", -100])) > 20}) then {
                            _boat setVariable ["UTAH_pushedAt", time];
                            [_cox, _dest] call UTAH_fnc_driveStraight;
                            ["| Utah Beach - %1 stopped %2 s short of the beach, %3 m out, sent on", _name, round _slow, round (_boat distance2D UTAH_landingPoint)] call ALiVE_fnc_dump;
                        };
                        private _nearShore = !surfaceIsWater ((getPosASL _boat) getPos [150, getDir _boat]);
                        if (_grounded || {_slow > 120 && {_nearShore}}) then {
                            [_cox, true] call UTAH_fnc_hold;
                            _boat setVariable ["UTAH_pacing", nil];
                            [_boat, 1000] remoteExecCall ["limitSpeed", _cox];
                            [_boat, true] call UTAH_fnc_ramp;
                            if (isNil "UTAH_rampDownAt") then { UTAH_rampDownAt = time; publicVariable "UTAH_rampDownAt" };
                            _boat setVariable ["UTAH_pushedAt", nil];
                            _state = "ramp"; _stateTime = time;
                            ["| Utah Beach - %1 ramp down %2 m from its landing point, sea bed %3 m at the bow, %4 aboard (%5 players)", _name,
                                round (_boat distance2D UTAH_landingPoint), (round (10 * getTerrainHeightASL (_boat modelToWorld (_boat selectionPosition "pos_cargo_dir_1")))) / 10,
                                count _riders, count _players] call ALiVE_fnc_dump;
                        };
                    };
                    case "ramp": {
                        // the ramp takes 3 s to come down; then the AI go out over it
                        if ((time - _stateTime) > 3.5) then {
                            private _n = [_boat] call UTAH_fnc_unload;
                            _state = "beached"; _stateTime = time;
                            ["| Utah Beach - %1 ramp is down, %2 AI ordered out", _name, _n] call ALiVE_fnc_dump;
                            { [_x, _boat] remoteExec ["utah_fnc_playerOut", _x] } forEach _players;
                        };
                    };
                    case "beached": {
                        // AI that climb back in go ashore again. The craft leaves once it has been beached at least 25 s,
                        // is empty, and nobody has been near it for 5 s; an AI still aboard after a minute is taken
                        // back out to the ship, once nobody else is near. A player aboard never is: a squad respawn put
                        // Jman in a beached craft, which a minute later took him back out to sea (UTST3, 4 Dec)
                        if ((_riders select { !(_x call UTAH_fnc_isPlayer) }) isNotEqualTo [] && {(time - _stateTime) < 60}) then { [_boat] call UTAH_fnc_unload };
                        private _nearby = ((_boat nearEntities ["CAManBase", 15]) select { alive _x && {_x != _cox} && {vehicle _x != _boat} }) isNotEqualTo [];
                        private _ready = (time - _stateTime) > 25 && {!_nearby} && {_players isEqualTo []} && {_riders isEqualTo [] || {(time - _stateTime) >= 60}};
                        if (!_ready) then { _boat setVariable ["UTAH_clearSince", nil] } else {
                            if (isNil { _boat getVariable "UTAH_clearSince" }) then { _boat setVariable ["UTAH_clearSince", time] };
                        };
                        if (_ready && {time - (_boat getVariable ["UTAH_clearSince", time]) >= 5} && {alive _cox}) then {
                            [_boat, false] call UTAH_fnc_ramp;
                            _boat setVariable ["UTAH_clearSince", nil];
                            _state = "closing"; _stateTime = time;
                        };
                    };
                    case "closing": {
                        // the ramp takes 3 s to come up. Anyone stepping back onto it or into the hold puts it down again
                        private _nearby = ((_boat nearEntities ["CAManBase", 15]) select { alive _x && {_x != _cox} && {vehicle _x != _boat} }) isNotEqualTo [];
                        if (_nearby) then {
                            [_boat, true] call UTAH_fnc_ramp;
                            _state = "beached"; _stateTime = time - 20;
                        } else {
                            if ((time - _stateTime) > 3.5) then {
                                [_cox, false] call UTAH_fnc_hold;
                                // backs off at walking pace for its first 30 m, then full speed home
                                [_boat, 8] remoteExecCall ["limitSpeed", _cox];
                                [_cox, _mooring] call UTAH_fnc_drive;
                                _boat setVariable ["UTAH_leftFrom", getPosASL _boat];
                                _state = "returning"; _stateTime = time;
                                private _d = ((_boat nearEntities ["CAManBase", 200]) select { alive _x && {_x != _cox} }) apply { _x distance2D _boat };
                                ["| Utah Beach - %1 leaves the beach, nearest man %2 m", _name, [round selectMin _d, -1] select (_d isEqualTo [])] call ALiVE_fnc_dump;
                            };
                        };
                    };
                    case "returning": {
                        if (((_boat getVariable ["UTAH_leftFrom", getPosASL _boat]) distance2D _boat) > 30 && {!isNil { _boat getVariable "UTAH_leftFrom" }}) then {
                            _boat setVariable ["UTAH_leftFrom", nil];
                            [_boat, 1000] remoteExecCall ["limitSpeed", _cox];
                        };
                        if ((_boat distance2D _mooring) < 40) then {
                            [_cox, []] call UTAH_fnc_drive;
                            _state = "moored"; _stateTime = time; _aboardSince = -1;
                        };
                    };
                };
            };

            // A craft is put back at its mooring, with a fresh coxswain, when it is sunk or stuck: sunk, or two
            // minutes over its time heading home. Never while a player is in it, on it or within 150 m of it, and a
            // reset only deletes the coxswain, so it can never carry a player anywhere
            private _playerNear = !isNull _boat && {
                ((allPlayers + (allUnits select { _x getVariable ["UTAH_standIn", false] })) findIf {
                    alive _x && {(_x distance2D _boat) < 150 || {objectParent _x isEqualTo _boat} || {attachedTo _x isEqualTo _boat}}
                }) > -1
            };
            private _gone = !_playerNear && {
                !alive _boat || {_state == "returning" && {(time - _stateTime) > 240}}
            };
            if (!_gone) then {
                _since deleteAt _name;
            } else {
                private _first = _since getOrDefaultCall [_name, {time}, true];
                if ((time - _first) >= 60) then {
                    _since deleteAt _name;
                    if (!isNull _boat) then {
                        { deleteVehicle _x } forEach ((crew _boat) select { !(_x call UTAH_fnc_isPlayer) });
                        deleteVehicle _boat;
                    };
                    private _new = createVehicle [_class, [0, 0, 0], [], 0, "CAN_COLLIDE"];
                    _new setDir _dir;
                    _new setPosASL _posASL;
                    missionNamespace setVariable [_name, _new, true];
                    [_new, _name] remoteExec ["setVehicleVarName", 0, _new];
                    [_new] call UTAH_fnc_coxswain;
                    _state = "moored"; _stateTime = time; _aboardSince = -1;
                    if (_name == "UTAH_LCVP_3") then {
                        if (UTAH_respawnBoat isNotEqualTo []) then { UTAH_respawnBoat call BIS_fnc_removeRespawnPosition };
                        UTAH_respawnBoat = [independent, _new] call BIS_fnc_addRespawnPosition;
                    };
                    ["| Utah Beach - landing craft %1 put back at its mooring", _name] call ALiVE_fnc_dump;
                };
            };
            _crafts set [_name, [_state, _ranOnce, _stateTime, _aboardSince]];
            // told to every machine: the clients' stranded-player watcher (initPlayerLocal.sqf) acts only on a craft
            // that is closing its ramp or heading back out, never on one running in or waiting at its mooring
            if (!isNull _boat && {(_boat getVariable ["UTAH_state", ""]) != _state}) then { _boat setVariable ["UTAH_state", _state, true] };
        } forEach UTAH_moorings;
    };
};

// ====================================================================================
// The beachhead respawn opens once the beach around UTAH_BEACHHEAD is clear
[] spawn {
    // the marker moves to the beach the first wave lands on when the craft run in
    waitUntil { sleep 5; UTAH_runIn };
    private _pos = getMarkerPos "UTAH_BEACHHEAD";
    // keep it on dry sand: step inland, away from the ship, until the ground is dry
    if (surfaceIsWater _pos) then {
        private _inland = (getPosASL UTAH_SHIP) getDir _pos;
        private _start = +_pos;
        for "_d" from 10 to 500 step 10 do {
            private _p = _start getPos [_d, _inland];
            if !(surfaceIsWater _p) exitWith { _pos = _p };
        };
        "UTAH_BEACHHEAD" setMarkerPos _pos;
    };

    waitUntil {
        sleep 15;
        private _near = _pos nearEntities [["CAManBase", "LandVehicle", "StaticWeapon"], 300];
        ((_near findIf {alive _x && {side _x == west}}) < 0)
        && {(_near findIf {alive _x && {side _x == independent}}) > -1}
    };

    UTAH_beachRespawn = [independent, "UTAH_BEACHHEAD"] call BIS_fnc_addRespawnPosition;
    // told to every machine, late joiners included, so a player left in the water can be put ashore
    missionNamespace setVariable ["UTAH_beachOpen", true, true];
    [] remoteExec ["utah_fnc_beachheadTaken", 0];
    ["| Utah Beach - beachhead taken, respawn open at %1", mapGridPosition _pos] call ALiVE_fnc_dump;
};

// the German beach defences on the dune line (items 10, 13-18, 23, 34, 38), hidden until the run-in
[] spawn utah_fnc_defences;

// Teller mines on the beach obstacles, armed as the craft set off; the player craft lanes stay clear (item 15)
["init"] spawn utah_fnc_obstacles;
// the anti-tank line of Belgian gates along the dunes, with Exit 2 and Exit 3 left open (item 16)
["atline"] spawn utah_fnc_obstacles;

// German fire on the beach from the run-in until the defences are silenced (items 11, 18, 34, 46)
[] spawn utah_fnc_beachFire;

// the task chain, the Shermans, the German counter-attacks and the end (build step 4: items 10, 12, 26)
[] spawn utah_fnc_tasks;
// radio posts, snipers and Panzerschreck teams inland (items 21, 25, 31)
[] spawn utah_fnc_inland;
