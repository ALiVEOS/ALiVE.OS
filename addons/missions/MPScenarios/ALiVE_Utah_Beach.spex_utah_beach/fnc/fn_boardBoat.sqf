/*
    Author: Jman
    Date: 04/12/2026

    Description:
        Puts a player who is in the water near the ship or the craft into a landing craft with a free passenger seat:
        the one the rest of the squad is in, else the nearest.
        Used at the start (each slot is seated by its init line; this catches anyone it missed), on a late
        join after the craft have left, and after a respawn that left the player in the water rather than aboard
        the spare craft. With no free seat it keeps trying every 10 seconds, and goes ashore at the beachhead
        once that is open.
        After the first ramp has dropped (UTAH_rampDownAt), a player who comes back anywhere but at the ship is never
        put in a craft: one found in a craft or in the water away from the ship (a squad respawn on a man in the surf
        or still aboard) is put ashore beside the nearest squadmate on dry land, else at the nearest friendly ALiVE rally
        point, else at the beachhead, else just inland of the landing point. Respawning on squad used to put them back in a Higgins boat at sea.

    Parameter(s):
        0: OBJECT - the player's unit (default: player)
        1: OBJECT - a craft the unit stands in on foot with its ramp up (from the watcher in initPlayerLocal.sqf):
                    at the ship they are seated in it; anywhere else they are put ashore

    Returns:
        true if the unit was put aboard a craft [BOOL]
*/

params [["_unit", player, [objNull]], ["_stranded", objNull, [objNull]]];

// a NUC test runs it on a stand-in AI on the server (UTAH_standIn)
if (!local _unit || {!hasInterface && {!(_unit getVariable ["UTAH_standIn", false])}}) exitWith {false};

// let the respawn template finish placing the unit first
sleep 2;

if (!alive _unit) exitWith {false};

// "at the ship" means by the ship or at a craft's mooring on the line of departure (UTAH_moorings): there a player is
// seated and runs in with the next craft; anywhere else after the landing they go ashore
private _atShip = (!isNil "UTAH_SHIP" && {(_unit distance2D UTAH_SHIP) < 400})
    || {((missionNamespace getVariable ["UTAH_moorings", []]) findIf { (_unit distance2D (_x select 2)) < 150 }) > -1};
// standing in a hold with the ramp up: at the ship, a seat in that craft (it then runs in like the spare craft)
if (!isNull _stranded && {_atShip}) exitWith { [_unit, _stranded] call utah_fnc_seat };
// after the landing: away from the ship, nobody goes back into a craft
if (!_atShip && {!isNil "UTAH_rampDownAt" || {!isNull _stranded}}) exitWith {
    private _veh = vehicle _unit;
    private _inCraft = _veh != _unit && {_veh isKindOf "Ship"};
    if (!_inCraft && {isNull _stranded} && {!(surfaceIsWater (getPosASL _unit))}) exitWith {false};
    // a squadmate on dry land, on foot, within 300 m, nearest first; else a friendly rally point within 600 m; else dry
    // land straight ahead of the craft they were in; else the beachhead; else 60 m inland. The limits keep them by the
    // craft: in UTST6 the nearest squadmate ashore was 1.2 km away and the player was moved there
    private _mates = (units group _unit) select { _x != _unit && {alive _x} && {isNull objectParent _x} && {!surfaceIsWater (getPosASL _x)} && {(_x distance2D _unit) < 300} };
    _mates = [_mates, [], { _x distance2D _unit }, "ASCEND"] call BIS_fnc_sortBy;
    // then the nearest friendly ALiVE rally point on dry land (ALiVE_rallyPoints rows: [object, name, side, ...])
    private _sideText = str side group _unit;
    private _rallies = (missionNamespace getVariable ["ALiVE_rallyPoints", []]) select {
        alive (_x select 0) && {(_x select 2) in ["ANY", _sideText]} && {!surfaceIsWater (getPosASL (_x select 0))} && {((_x select 0) distance2D _unit) < 600}
    };
    _rallies = [_rallies, [], { (_x select 0) distance2D _unit }, "ASCEND"] call BIS_fnc_sortBy;
    private _from = [_stranded, _veh] select _inCraft;
    private _ahead = [];
    if (!isNull _from && {_from != _unit}) then {
        for "_d" from 5 to 200 step 5 do {
            private _p = _from getPos [_d, getDir _from];
            if (!surfaceIsWater _p) exitWith { _ahead = _from getPos [_d + 4, getDir _from] };
        };
    };
    private _how = "beside a squadmate";
    private _spot = if (_mates isNotEqualTo []) then { (_mates select 0) getPos [2 + random 2, random 360] } else {
        if (_rallies isNotEqualTo []) then { _how = format ["at rally point %1", (_rallies select 0) select 1]; ((_rallies select 0) select 0) getPos [3 + random 3, random 360] } else {
            if (_ahead isNotEqualTo []) then { _how = "on the sand ahead of the craft"; _ahead } else {
            if (missionNamespace getVariable ["UTAH_beachOpen", false]) then { _how = "at the beachhead"; getMarkerPos "UTAH_BEACHHEAD" } else {
                _how = "inland of the landing point";
                private _lp = missionNamespace getVariable ["UTAH_landingPoint", getMarkerPos "UTAH_BEACHHEAD"];
                _lp getPos [60, (getPosASL UTAH_SHIP) getDir _lp]
            }
            }
        }
    };
    if (_inCraft) then { moveOut _unit; sleep 0.5 };
    _unit setPosATL [_spot select 0, _spot select 1, 0.2];
    // tells the server log (and a test run) where they came back
    [format ["| Utah Beach - %1 came back after the landing or was stranded %2, put ashore at %3 (%4)", name _unit, [["in the water", "standing in a craft with its ramp up"] select !isNull _stranded, "in a craft"] select _inCraft,
        mapGridPosition _spot, _how]] remoteExecCall ["ALiVE_fnc_dump", 2];
    false
};

if (vehicle _unit != _unit || {!surfaceIsWater (getPosASL _unit)}) exitWith {false};
// only near the ship (where the slots are placed) or near the craft (a respawn on the spare craft)
private _crafts = (["UTAH_LCVP_1", "UTAH_LCVP_2", "UTAH_LCVP_3"] apply { missionNamespace getVariable [_x, objNull] }) select { alive _x };
if ((isNil "UTAH_SHIP" || {(_unit distance2D UTAH_SHIP) > 400}) && {(_crafts findIf { (_x distance2D _unit) < 400 }) < 0}) exitWith {false};

// A craft can be full, sunk or away at the beach. The server puts a lost craft back at its mooring within
// a minute or two, so keep trying every 10 seconds; once the beachhead is open, a player still in the water
// goes ashore there instead. The loop ends when the player is aboard, ashore or dead
private _aboard = false;
while { !_aboard && {alive _unit} && {vehicle _unit == _unit} && {surfaceIsWater (getPosASL _unit)} && {isNil "UTAH_rampDownAt" || {(_unit distance2D UTAH_SHIP) < 400}} } do {
    private _boats = (["UTAH_LCVP_1", "UTAH_LCVP_2", "UTAH_LCVP_3"] apply { missionNamespace getVariable [_x, objNull] }) select { alive _x };
    // the craft the rest of the squad is in comes first, then the nearest
    _boats = _boats apply {
        private _boat = _x;
        [[_x distance _unit, 0] select (((units group _unit) findIf { _x != _unit && {vehicle _x == _boat} }) > -1), _x]
    };
    _boats sort true;
    {
        if ([_unit, _x select 1] call utah_fnc_seat) exitWith { _aboard = true };
    } forEach _boats;
    if (!_aboard) then {
        if (missionNamespace getVariable ["UTAH_beachOpen", false]) then {
            _unit setPosATL ((getMarkerPos "UTAH_BEACHHEAD") vectorAdd [0, 0, 0.2]);
        };
        sleep 10;
    };
};

_aboard
