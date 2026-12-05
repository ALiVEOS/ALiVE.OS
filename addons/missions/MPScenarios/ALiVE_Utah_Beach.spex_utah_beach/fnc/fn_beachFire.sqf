/*
    Author: Jman
    Date: 04/12/2026

    Description:
        German fire on the landing beach (items 11, 18, 34 and 46). From shortly after the craft set off until the
        beach defences are silenced, shells and mortar bombs keep landing on the sand and in the surf, a few every
        half minute, in clusters, so the landing is made under a barrage:
        - pre-registered fire: the German batteries of ALiVE's Artillery module fire on spots along the beach that
          they ranged before the landing (the module's observerRequest), with no spotter needed
          while an artillery observer lives; with them all dead, one strike on the waterline every 3 min
        - the mortar pits behind the dunes (UTAH_mortars, made by the beach defences) add their own bombs
        It tapers as the defences are knocked out: UTAH_defenceStrength (1 = all standing, 0 = all gone) stretches
        the gap between strikes, and below 5% it stops. UTAH_beachSilenced ends it at once.
        Rounds aim near troops, not on them: a spot within 80 m of a player, or within 120 m of a landing craft
        carrying players before its ramp is down, is never chosen.
        Each strike is logged, so a test run can count them.

    Parameter(s):
        None. Server only; spawned once from initServer.sqf.

    Returns:
        Nothing
*/

if (!isServer) exitWith {};

waitUntil { sleep 5; missionNamespace getVariable ["UTAH_runIn", false] };
// the first rounds come down as the craft close the beach, not as they leave the line of departure
sleep 60;

private _side = [east, west, independent] select ((getNumber (configFile >> "CfgFactionClasses" >> "SPE_WEHRMACHT" >> "side")) min 2);
private _start = time;
private _strikes = 0;
private _mortarLast = createHashMap;
private _batteryLast = -1000;
["| Utah Beach - German fire on the beach begins (%1 batteries)", _side] call ALiVE_fnc_dump;

while { !(missionNamespace getVariable ["UTAH_beachSilenced", false]) && {time - _start < 2400} } do {
    private _strength = missionNamespace getVariable ["UTAH_defenceStrength", 1];
    if (_strength < 0.05) exitWith { ["| Utah Beach - German fire on the beach stops: the defences are gone"] call ALiVE_fnc_dump };

    private _in = (getPosASL UTAH_SHIP) getDir UTAH_landingPoint;
    private _water = UTAH_landingPoint getPos [20, _in];
    private _players = (allPlayers - entities "HeadlessClient_F") select { alive _x };
    private _craft = (["UTAH_LCVP_1", "UTAH_LCVP_2", "UTAH_LCVP_3"] apply { missionNamespace getVariable [_x, objNull] })
        select { alive _x && {(_x doorPhase "ramp_rotate") < 0.5} && {((crew _x) findIf { isPlayer _x }) > -1} };
    private _pick = {
        private _spot = [];
        for "_try" from 1 to 10 do {
            // up to 450 m along the beach either side, from 40 m out in the surf to 140 m up the sand
            private _p = (_water getPos [-450 + random 900, _in + 90]) getPos [-40 + random 180, _in];
            if ((_players findIf { (_x distance2D _p) < 80 }) < 0 && {(_craft findIf { (_x distance2D _p) < 120 }) < 0}) exitWith { _spot = _p };
        };
        _spot
    };

    // the batteries: a short volley on a pre-registered spot. With every artillery observer dead (UTAH_observers,
    // from the beach defences) they have nobody to correct them and fire only on the waterline, once every 3 min
    private _eyes = (missionNamespace getVariable ["UTAH_observers", []]) select { alive _x };
    private _blind = !isNil "UTAH_observers" && {_eyes isEqualTo []};
    private _tgt = call _pick;
    if (_blind && {_tgt isNotEqualTo []}) then {
        private _w = (_water getPos [-450 + random 900, _in + 90]) getPos [-20 + random 40, _in];
        _tgt = if ((_players findIf { (_x distance2D _w) < 80 }) < 0 && {(_craft findIf { (_x distance2D _w) < 120 }) < 0}) then { _w } else { [] };
    };
    if (_tgt isNotEqualTo [] && {!isNil "ALIVE_MilArtillery"} && {!_blind || {time - _batteryLast > 180}}) then {
        if ([ALIVE_MilArtillery, "observerRequest", [_tgt, _side, 2 + floor random 3]] call ALIVE_fnc_MilArtillery) then {
            _strikes = _strikes + 1;
            _batteryLast = time;
            ["| Utah Beach - registered fire %1 on %2%3", _strikes, mapGridPosition _tgt, ["", " (no observers left: the waterline only)"] select _blind] call ALiVE_fnc_dump;
        };
    };

    // the mortar pits: each fires 2-3 bombs on its own spot, at most once every 90 s
    {
        private _m = _x;
        private _g = gunner _m;
        if (alive _m && {alive _g} && {time - (_mortarLast getOrDefault [netId _m, -1000]) > 90}) then {
            private _spot = call _pick;
            private _mag = (getArtilleryAmmo [_m]) param [0, ""];
            if (_spot isNotEqualTo [] && {_mag != ""} && {_spot inRangeOfArtillery [[_m], _mag]}) then {
                _mortarLast set [netId _m, time];
                [_m, [_spot, _mag, 2 + floor random 2]] remoteExecCall ["commandArtilleryFire", _g];
                ["| Utah Beach - mortar pit %1 fires on %2", netId _m, mapGridPosition _spot] call ALiVE_fnc_dump;
            };
        };
    } forEach (missionNamespace getVariable ["UTAH_mortars", []]);

    sleep ((15 + random 15) / (_strength max 0.25));
};
