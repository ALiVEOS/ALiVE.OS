/*
    Author: Jman
    Date: 04/12/2026

    Description:
        The German beach defences on the dune line above the landing (items 10, 13-18, 23, 34, 38): MG42 nests, guns,
        Pak 40s at the exits, dug-in tanks, mortar pits, flak, snipers and artillery observers, from a fixed table of
        spots surveyed on the dune crest (125-200 m inland, all with a view of the water).
        - Made at mission start, hidden and frozen; they come alive as the craft set off (UTAH_runIn), so nothing is
          seen being placed.
        - Each crew is its own group, kept out of ALiVE's profiles and on the server, with PATH off: they stay at their
          posts and turn to fight. Skills are low on aim and high on suppression, so the beach is dangerous, not a
          killing field.
        - They hold fire until a craft carrying players is within 400 m of the beach or a ramp has dropped.
        - UTAH_mortars lists the mortar pits for utah_fnc_beachFire; UTAH_defenceStrength (1 to 0) is the share
          of positions still manned, and tapers the beach fire. UTAH_observers lists the artillery observers; while
          any lives, Nebelwerfer salvos (SPE's own 28 cm rocket ordnance) fall on the waterline every few minutes.

    Parameter(s):
        None. Server only; spawned once from initServer.sqf.

    Returns:
        Nothing
*/

if (!isServer) exitWith {};

// facing the sea from the dunes (the craft come in on a bearing of 244)
private _sea = 64;
// [kind, class, position on the crest (ATL), facing offset]
private _table = [
    // MG42 nests along the crest, arcs crossing over the landing
    ["mg", "SPE_MG42_Lafette_trench_Deployed", [5947, 2957, 0], 15],
    ["mg", "SPE_MG42_Lafette_low_Deployed", [5886, 3038, 0], 10],
    ["mg", "SPE_MG42_Lafette_trench_Deployed", [5807, 3167, 0], 0],
    ["mg", "SPE_MG42_Lafette_low_Deployed", [5723, 3237, 0], -5],
    ["mg", "SPE_MG42_Lafette_trench_Deployed", [5652, 3314, 0], -10],
    ["mg", "SPE_MG42_Lafette_low_Deployed", [5573, 3387, 0], -15],
    ["mg", "SPE_MG42_Lafette_trench_Deployed", [5511, 3468, 0], -20],
    ["mg", "SPE_MG42_Lafette_low_Deployed", [5428, 3594, 0], -25],
    // guns covering the beach: a leFH 18 firing over open sights and a Pak 40, at WN5
    ["gun", "SPE_leFH18_AT", [5829, 3122, 0], 0],
    ["gun", "SPE_Pak40", [5678, 3271, 0], 0],
    // Pak 40s at the two exits off the beach (item 38), looking down the exit roads
    ["pak", "SPE_Pak40", [5859, 3081, 0], 20],
    ["pak", "SPE_Pak40", [5445, 3547, 0], -20],
    // dug-in tanks behind the dunes (item 23): a Panzer IV at WN5, a StuG at the northern exit; no fuel, no moving
    ["tank", "SPE_PzKpfwIV_G", [5767, 3203, 0], 0],
    ["tank", "SPE_StuG_III_G_Early", [5551, 3432, 0], -10],
    // mortar pits 150 m behind the crest
    ["mortar", "SPE_GrW278_1", [5752, 2933, 0], 0],
    ["mortar", "SPE_GrW278_1", [5544, 3205, 0], 0],
    ["mortar", "SPE_GrW278_1", [5310, 3530, 0], 0],
    // flak behind the crest, which also depresses onto the beach
    ["flak", "SPE_FlaK_38", [5885, 2985, 0], 0],
    ["flak", "SPE_FlaK_38", [5600, 3280, 0], 0],
    ["flak", "SPE_FlaK_38", [5340, 3600, 0], 0],
    ["flak", "SPE_FlaK_36_AA", [5700, 3170, 0], 0],
    // snipers in the dunes
    ["sniper", "SPE_GER_scout_sniper", [5921, 3000, 0], 0],
    ["sniper", "SPE_GER_scout_sniper", [5978, 2916, 0], 0],
    ["sniper", "SPE_GER_scout_sniper", [5344, 3665, 0], 0],
    ["sniper", "SPE_GER_scout_sniper", [5379, 3626, 0], 0],
    // artillery observers with a radio, who call the batteries and the Nebelwerfer
    ["observer", "SPE_GER_radioman", [6040, 2835, 0], 0],
    ["observer", "SPE_GER_radioman", [5617, 3349, 0], 0]
];

private _side = [east, west, independent] select ((getNumber (configFile >> "CfgFactionClasses" >> "SPE_WEHRMACHT" >> "side")) min 2);
private _posts = [];      // [kind, vehicle or unit, group]
UTAH_mortars = [];
UTAH_observers = [];
private _wire = 0;

private _newGroup = {
    private _g = createGroup [_side, true];
    _g setVariable ["ALIVE_profileIgnore", true, true];
    _g setCombatMode "BLUE";
    _g setBehaviour "AWARE";
    _g
};
private _tune = {
    params ["_u", ["_aim", 0.2]];
    _u setVariable ["ALiVE_ignore_HC", true, true];
    _u setVariable ["ALIVE_profileIgnore", true, true];
    _u disableAI "PATH";
    _u setSkill ["aimingAccuracy", _aim];
    _u setSkill ["aimingShake", 0.3];
    _u setSkill ["aimingSpeed", 0.4];
    _u setSkill ["spotDistance", 0.7];
    _u setSkill ["spotTime", 0.6];
    _u setSkill ["courage", 1];
    _u allowFleeing 0;
};

{
    _x params ["_kind", "_class", "_pos", ["_turn", 0]];
    // a step forward of the crest, on to its seaward face
    private _p = _pos getPos [6, _sea];
    _p set [2, 0];
    private _dir = _sea + _turn;
    if (_kind in ["sniper", "observer"]) then {
        private _g = call _newGroup;
        private _u = _g createUnit [_class, _p, [], 0, "CAN_COLLIDE"];
        _u setDir _dir;
        _u setUnitPos (["MIDDLE", "DOWN"] select (_kind == "sniper"));
        [_u, [0.2, 0.35] select (_kind == "sniper")] call _tune;
        _u enableSimulationGlobal false;
        _u hideObjectGlobal true;
        _posts pushBack [_kind, _u, _g];
        if (_kind == "observer") then { UTAH_observers pushBack _u };
    } else {
        // "NONE" lets the engine shift it to a clear spot nearby: placed into a map object (CAN_COLLIDE), the exit 2
        // Pak 40 was wrecked as it was made (UTST3, 4 Dec)
        // UTST6: the Pak 40 at WN5 and a FlaK 38 were still dead at 28 s, so the gun goes on the nearest clear spot within
        // 12 m and takes no damage for its first 10 s while it settles
        private _clear = _p findEmptyPosition [0, 12, _class];
        if (_clear isNotEqualTo []) then { _p = _clear };
        private _v = createVehicle [_class, _p, [], 0, "NONE"];
        _v allowDamage false;
        _v setDir _dir;
        _v setPosATL [(getPosATL _v) select 0, (getPosATL _v) select 1, 0];
        _v spawn { sleep 10; _this allowDamage true };
        _v setVariable ["ALIVE_profileIgnore", true, true];
        private _g = call _newGroup;
        createVehicleCrew _v;
        // some statics come with no crew (the FlaK 36 AA, UTST4): a gunner from the Wehrmacht's own riflemen
        if ((crew _v) isEqualTo [] && {(_v emptyPositions "gunner") > 0}) then {
            private _gg = createGroup [_side, true];
            private _gu = _gg createUnit [["SPE_GER_radioman", "SPE_GER_rifleman"] select (isClass (configFile >> "CfgVehicles" >> "SPE_GER_rifleman")), _p, [], 0, "CAN_COLLIDE"];
            _gu moveInGunner _v;
        };
        { [_x] joinSilent _g; [_x, 0.2] call _tune } forEach crew _v;
        if (_kind == "tank") then {
            // dug in: no fuel, never moves, turret free; a sandbag ring hides the hull
            _v setFuel 0;
            { _x disableAI "MOVE" } forEach crew _v;
            for "_a" from -60 to 60 step 30 do {
                private _s = createSimpleObject ["Land_SPE_Sandbag_Long", AGLToASL (_v getPos [4.5, _dir + _a])];
                _s setDir (_dir + _a);
            };
        };
        if (_kind in ["mg", "gun", "pak", "mortar"]) then {
            // a sandbag ring around the pit
            for "_a" from -90 to 90 step 45 do {
                private _s = createSimpleObject ["Land_SPE_Sandbag_Short", AGLToASL (_v getPos [2.2, _dir + _a])];
                _s setDir (_dir + _a);
            };
        };
        if (_kind == "mg") then {
            // wire in front of the nest (item 16), where the map has none within 25 m on the seaward side:
            // three rolls 18 m out, across the line of approach, with gaps for the defenders' own fire
            private _front = _p getPos [18, _dir];
            private _have = (nearestTerrainObjects [_front, [], 25, false, true]) findIf { ((toLower ((getModelInfo _x) select 0)) find "barbedwire") > -1 };
            if (_have < 0) then {
                {
                    private _w = _front getPos [_x, _dir + 90];
                    private _s = createSimpleObject ["Land_SPE_BarbedWire_01", AGLToASL _w];
                    _s setDir (_dir + 90);
                    _s setVectorUp surfaceNormal _w;
                    _wire = _wire + 1;
                } forEach [-14, 0, 14];
            };
        };
        if (_kind == "mortar") then { UTAH_mortars pushBack _v };
        { _x enableSimulationGlobal false; _x hideObjectGlobal true } forEach ([_v] + crew _v);
        _posts pushBack [_kind, _v, _g];
    };
} forEach _table;
UTAH_defencePosts = _posts;
{
    _x params ["_kind", "_o"];
    if (!alive _o || {!(_o isKindOf "CAManBase") && {(crew _o) isEqualTo []}}) then {
        ["| Utah Beach - defence post %1 (%2, %3) has no crew or is wrecked: alive %4", _forEachIndex, _kind, typeOf _o, alive _o] call ALiVE_fnc_dump;
    };
} forEach _posts;
["| Utah Beach - beach defences made: %1 posts, %2 mortar pits, %3 observers, %4 wire rolls added", count _posts, count UTAH_mortars, count UTAH_observers, _wire] call ALiVE_fnc_dump;

// they come alive as the craft set off
waitUntil { sleep 2; missionNamespace getVariable ["UTAH_runIn", false] };
{
    _x params ["", "_o"];
    { _x hideObjectGlobal false; _x enableSimulationGlobal true } forEach ([_o] + (if (_o isKindOf "CAManBase") then { [] } else { crew _o }));
} forEach _posts;
["| Utah Beach - beach defences manned"] call ALiVE_fnc_dump;

// hold fire until a craft with players is within 400 m of the beach, or a ramp has dropped; then open up
waitUntil {
    sleep 2;
    !isNil "UTAH_rampDownAt" || {
        ((["UTAH_LCVP_1", "UTAH_LCVP_2", "UTAH_LCVP_3"] apply { missionNamespace getVariable [_x, objNull] }) findIf {
            alive _x && {((crew _x) findIf { isPlayer _x }) > -1} && {(_x distance2D UTAH_landingPoint) < 400}
        }) > -1
    }
};
{ (_x select 2) setCombatMode "RED" } forEach _posts;
["| Utah Beach - beach defences open fire"] call ALiVE_fnc_dump;

// Nebelwerfer salvos while an observer lives, and the defences' strength for the beach fire
private _total = count _posts;
private _lastSalvo = time - 60;
while { true } do {
    sleep 10;
    private _manned = { private _o = _x select 1; if (_o isKindOf "CAManBase") then { alive _o } else { alive _o && {({ alive _x } count crew _o) > 0} } } count _posts;
    UTAH_defenceStrength = _manned / (_total max 1);
    private _eyes = UTAH_observers select { alive _x };
    if (_eyes isNotEqualTo [] && {time - _lastSalvo > 150 + random 60}) then {
        _lastSalvo = time;
        private _in = (getPosASL UTAH_SHIP) getDir UTAH_landingPoint;
        private _water = UTAH_landingPoint getPos [20, _in];
        private _spot = (_water getPos [-350 + random 700, _in + 90]) getPos [random 60, _in];
        if (((allPlayers - entities "HeadlessClient_F") findIf { alive _x && {(_x distance2D _spot) < 80} }) < 0) then {
            private _grp = createGroup [sideLogic, true];
            private _m = _grp createUnit ["SPE_ModuleOrdnanceNebelWerfer28cm_F", _spot, [], 0, "CAN_COLLIDE"];
            _m setVariable ["BIS_fnc_initModules_disableAutoActivation", false, true];
            ["| Utah Beach - Nebelwerfer salvo on %1 (%2 observers left)", mapGridPosition _spot, count _eyes] call ALiVE_fnc_dump;
            [_m, _grp] spawn { params ["_m", "_grp"]; sleep 120; deleteVehicle _m; deleteGroup _grp };
        };
    };
    if (_manned == 0) exitWith { UTAH_defenceStrength = 0; ["| Utah Beach - the beach defences are all silenced"] call ALiVE_fnc_dump };
};
