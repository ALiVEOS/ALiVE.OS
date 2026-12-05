/*
    Author: Jman
    Date: 04/12/2026

    Description:
        Teller mines on the beach obstacles (item 15). The map already has the obstacle belt (hedgehogs and
        Rommelspargel, some of them carrying a mine model); this arms it.
        - Once the craft set off (UTAH_runIn): the mined Rommelspargel in the surf, plus a Teller mine on the nearest
          hedgehogs in the water, up to 60 in all, within 600 m of the landing point.
        - The player craft lanes are cleared of the map's obstacles for their last 300 m (12 m either side), and stay
          clear of mines: nothing within 25 m of the straight line a player craft runs in on, so
          the coxswains pass between the obstacles and the AI waves take the losses (about one boat per landing).
        - Every 0.5 s, a landing craft under way within 4 m of a mine sets it off: a real Teller mine blast and heavy
          damage. A boat with no player aboard is wrecked; a boat carrying players is holed but keeps going.
        - An engineer with an explosive charge can blow a mined obstacle (utah_fnc_obstacles "clear", from the action
          added in initPlayerLocal.sqf): a 10 s fuse, the obstacle and its mine go, and the lane shows on the map.
        UTAH_mines (public) holds the armed spots, [position ASL, id], for the clients' action.
        The anti-tank line (item 16, "atline", made at mission start): Belgian gates (C Elements) along the foot of the
        dunes, 40 m seaward of the crest, from end to end of the defended stretch. The gaps between them let a man
        through but not a tank. Two exits stay open: Exit 2 (the La Madeleine causeway) and Exit 3, each 40 m wide (24 m stopped AI tanks), where
        the Pak 40s look down the exit roads. An engineer's charge on a gate ("breach") blows it and opens a breach.
        UTAH_atLine (public) holds the gates, [position ASL, id].

    Parameter(s):
        0: STRING - "init" or "atline" (server, spawned once each from initServer.sqf), or "clear" / "breach"
                    (server, from a client)
        1: ARRAY  - for "clear" and "breach": [mine or gate id, the engineer]

    Returns:
        Nothing
*/

params [["_mode", "init"], ["_args", []]];
if (!isServer) exitWith {};

private _blast = {
    // a real Teller mine set off at the spot, so the sound and the damage are SPE's own
    params ["_pos"];
    private _m = createMine ["SPE_TMI_42_MINE", ASLToAGL _pos, [], 0];
    if (isNull _m) then { _m = createMine ["ATMine", ASLToAGL _pos, [], 0] };
    _m setDamage 1;
};
private _drop = {
    // remove a mine and the obstacle it sat on
    params ["_id"];
    private _i = UTAH_mines findIf { (_x select 1) == _id };
    if (_i < 0) exitWith { [] };
    private _rec = UTAH_mines deleteAt _i;
    publicVariable "UTAH_mines";
    private _data = UTAH_mineData getOrDefault [_id, []];
    _data params [["_obst", objNull], ["_prop", objNull]];
    if (!isNull _prop) then { deleteVehicle _prop };
    if (!isNull _obst) then { _obst hideObjectGlobal true };
    UTAH_mineData deleteAt _id;
    _rec
};

if (_mode == "clear") exitWith {
    _args params [["_id", -1], ["_who", objNull]];
    private _rec = [_id] call _drop;
    if (_rec isEqualTo []) exitWith {};
    private _pos = _rec select 0;
    [_pos] call _blast;
    private _mk = createMarker [format ["UTAH_lane_%1", _id], ASLToAGL _pos];
    _mk setMarkerType "mil_dot";
    _mk setMarkerColor "ColorGreen";
    _mk setMarkerText localize "STR_UTAH_LANE_CLEARED";
    ["| Utah Beach - obstacle %1 blown by %2 at %3, %4 mines left", _id, name _who, mapGridPosition ASLToAGL _pos, count UTAH_mines] call ALiVE_fnc_dump;
};

if (_mode == "breach") exitWith {
    _args params [["_id", -1], ["_who", objNull]];
    private _i = UTAH_atLine findIf { (_x select 1) == _id };
    if (_i < 0) exitWith {};
    private _rec = UTAH_atLine deleteAt _i;
    publicVariable "UTAH_atLine";
    private _gate = UTAH_atLineObj getOrDefault [_id, objNull];
    UTAH_atLineObj deleteAt _id;
    private _pos = _rec select 0;
    private _b = createVehicle ["DemoCharge_Remote_Ammo_Scripted", ASLToAGL _pos, [], 0, "CAN_COLLIDE"];
    _b setDamage 1;
    if (!isNull _gate) then { deleteVehicle _gate };
    private _mk = createMarker [format ["UTAH_breach_%1", _id], ASLToAGL _pos];
    _mk setMarkerType "mil_dot";
    _mk setMarkerColor "ColorGreen";
    _mk setMarkerText localize "STR_UTAH_BREACH";
    ["| Utah Beach - anti-tank gate %1 blown by %2 at %3: a breach in the line", _id, name _who, mapGridPosition ASLToAGL _pos] call ALiVE_fnc_dump;
};

if (_mode == "atline") exitWith {
    UTAH_atLine = [];
    UTAH_atLineObj = createHashMap;
    private _sea = 64;
    // the dune crest from the UTDEF survey, south to north (two spots set back off the line are left out)
    private _crest = [[6132, 2713], [6106, 2756], [6070, 2794], [6040, 2835], [5978, 2916], [5947, 2957], [5921, 3000],
        [5886, 3038], [5859, 3081], [5829, 3122], [5807, 3167], [5767, 3203], [5723, 3237], [5678, 3271], [5652, 3314],
        [5617, 3353], [5573, 3387], [5551, 3432], [5511, 3468], [5445, 3547], [5428, 3594], [5379, 3626], [5344, 3665],
        [5313, 3705], [5251, 3731], [5238, 3780], [5198, 3816]] apply { ([_x select 0, _x select 1, 0]) getPos [40, _sea] };
    // the exits: where the exit roads leave the beach, below the two exit Pak 40s
    private _exits = [[5859, 3081, 0], [5445, 3547, 0]] apply { _x getPos [40, _sea] };
    private _class = "Land_SPE_Element_c";
    private _probe = createSimpleObject [_class, [0, 0, 0]];
    private _bb = boundingBoxReal _probe;
    deleteVehicle _probe;
    private _width = (abs (((_bb select 1) select 0) - ((_bb select 0) select 0))) max 2;
    private _step = _width + 1.8;
    private _n = 0;
    for "_i" from 0 to (count _crest - 2) do {
        private _a = _crest select _i;
        private _b = _crest select (_i + 1);
        private _dir = _a getDir _b;
        private _len = _a distance2D _b;
        for "_d" from 0 to (_len - 0.1) step _step do {
            private _p = _a getPos [_d, _dir];
            if ((_exits findIf { (_x distance2D _p) < 20 }) < 0 && {!surfaceIsWater _p}) then {
                private _g = createSimpleObject [_class, AGLToASL _p];
                _g setDir _dir;
                _g setVectorUp surfaceNormal _p;
                UTAH_atLine pushBack [getPosASL _g, _n];
                UTAH_atLineObj set [_n, _g];
                _n = _n + 1;
            };
        };
    };
    publicVariable "UTAH_atLine";
    ["| Utah Beach - anti-tank line made: %1 gates (%2 m apart), exits open at %3", _n, (round (10 * _step)) / 10, _exits apply { mapGridPosition _x }] call ALiVE_fnc_dump;
};

// ---- init ----
UTAH_mines = [];
UTAH_mineData = createHashMap;
publicVariable "UTAH_mines";
waitUntil { sleep 2; missionNamespace getVariable ["UTAH_runIn", false] };

private _in = (getPosASL UTAH_SHIP) getDir UTAH_landingPoint;
// the straight lines the player craft run in on (initServer: aimed at the landing point +-60 m across the beach)
private _lanes = [-60, 0, 60] apply {
    // to where the craft is aimed, 100 m past the landing point (initServer), so it keeps going until it grounds
    private _end = (UTAH_landingPoint getPos [_x, _in + 90]) getPos [100, _in];
    private _start = _end getPos [-1600, _in];
    [[_start select 0, _start select 1, 0], [_end select 0, _end select 1, 0]]
};
private _offLane = {
    params ["_p"];
    _p = [_p select 0, _p select 1, 0];
    (_lanes findIf {
        _x params ["_a", "_b"];
        private _along = ((_b vectorDiff _a) vectorDotProduct (_p vectorDiff _a)) / ((_a distance2D _b) ^ 2);
        private _c = _a vectorAdd ((_b vectorDiff _a) vectorMultiply ((_along max 0) min 1));
        (_c distance2D _p) < 25
    }) < 0
};

private _all = nearestTerrainObjects [UTAH_landingPoint, [], 600, false, true];
private _isModel = { params ["_o", "_key"]; ((toLower ((getModelInfo _o) select 0)) find _key) > -1 };
private _mined = _all select { [_x, "rommelspargel_02m"] call _isModel };
private _hogs = _all select { [_x, "hedgehog"] call _isModel };
// the last 400 m of each craft lane is cleared of the map's obstacles, 12 m either side: left in, the coxswain
// steered round them and slid 110 m along the beach before grounding (LCVP_2 in UTCLI2 and UTDEF2, 46-51 m off its line)
private _cleared = 0;
// every craft lane: the player craft at -60/0/+60 and the first wave's at +-120/180/240 (initServer)
private _clearLanes = ([-240, -180, -120, -60, 0, 60, 120, 180, 240]) apply {
    private _end = (UTAH_landingPoint getPos [_x, _in + 90]) getPos [100, _in];
    private _start = _end getPos [-1600, _in];
    [[_start select 0, _start select 1, 0], [_end select 0, _end select 1, 0]]
};
{
    private _o = _x;
    private _m = toLower ((getModelInfo _o) select 0);
    if ((["hedgehog", "rommelspargel", "tetrahedron", "element_c", "czech"] findIf { (_m find _x) > -1 }) > -1) then {
        private _p = getPosASL _o; _p = [_p select 0, _p select 1, 0];
        if ((_clearLanes findIf {
            _x params ["_a", "_b"];
            private _along = ((_b vectorDiff _a) vectorDotProduct (_p vectorDiff _a)) / ((_a distance2D _b) ^ 2);
            private _c = _a vectorAdd ((_b vectorDiff _a) vectorMultiply ((_along max 0) min 1));
            (_c distance2D _p) < 12 && {(_p distance2D _b) < 400}
        }) > -1) then { _o hideObjectGlobal true; _cleared = _cleared + 1 };
    };
} forEach _all;
["| Utah Beach - %1 obstacles cleared from the player craft lanes", _cleared] call ALiVE_fnc_dump;

private _pick = (_mined + _hogs) select { surfaceIsWater getPosASL _x && {[getPosASL _x] call _offLane} };
// the nearest to the landing first, so the mines lie where the boats come in
_pick = [_pick, [], { _x distance2D UTAH_landingPoint }, "ASCEND"] call BIS_fnc_sortBy;
_pick resize ((count _pick) min 60);

private _propClass = ["", "SPE_TMI_42_MINE"] select (isClass (configFile >> "CfgVehicles" >> "SPE_TMI_42_MINE"));
{
    private _o = _x;
    private _pos = getPosASL _o;
    private _prop = objNull;
    // a Teller mine on top of a hedgehog (the Rommelspargel M models carry their own)
    if (_propClass != "" && {[_o, "hedgehog"] call _isModel}) then {
        private _top = (boundingBoxReal _o) select 1 select 2;
        _prop = createSimpleObject [_propClass, _pos vectorAdd [0, 0, _top]];
    };
    UTAH_mines pushBack [_pos, _forEachIndex];
    UTAH_mineData set [_forEachIndex, [_o, _prop]];
} forEach _pick;
publicVariable "UTAH_mines";
["| Utah Beach - Teller mines armed: %1 (%2 mined stakes, %3 hedgehogs nearby, lanes kept clear for the player craft)", count UTAH_mines, count _mined, count _hogs] call ALiVE_fnc_dump;

// a craft under way that touches a mine sets it off
private _lost = 0;
while { UTAH_mines isNotEqualTo [] } do {
    sleep 0.5;
    private _boats = (UTAH_landingPoint nearEntities [["Ship"], 700]) select { alive _x && {abs speed _x > 1} && {_x != UTAH_SHIP} };
    {
        private _b = _x;
        private _bp = getPosASL _b;
        private _hit = UTAH_mines findIf { ((_x select 0) distance2D _bp) < 4 };
        if (_hit > -1) then {
            private _rec = [(UTAH_mines select _hit) select 1] call _drop;
            [_rec select 0] call _blast;
            private _players = ((crew _b) findIf { isPlayer _x }) > -1;
            private _dmg = 0.95;
            if (_players) then {
                _dmg = ((damage _b) + 0.35) min 0.6;
                [_b, _dmg] remoteExecCall ["setDamage", _b];
            } else {
                // where the boat is local (ML's wave boats can sit on the headless client): set from here it stayed at 0
                [_b, 0.95] remoteExecCall ["setDamage", _b];
                _lost = _lost + 1;
            };
            ["| Utah Beach - %1 hit a Teller mine at %2 (players aboard %3, damage set to %4); boats wrecked %5, mines left %6", typeOf _b, mapGridPosition _b, _players, (round (100 * _dmg)) / 100, _lost, count UTAH_mines] call ALiVE_fnc_dump;
        };
    } forEach _boats;
};
