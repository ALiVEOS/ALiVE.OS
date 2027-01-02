#include "\x\alive\addons\mil_ato\script_component.hpp"
SCRIPT(effect);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_ATOEffect
Description:
Does things to an aircraft. The only piece that changes the world.

Every effect has a name from a closed list, and applying one twice leaves the
world exactly as it was and says so. Nothing here decides anything: the state
table decides, this carries it out, and if it cannot it refuses out loud rather
than half-doing it quietly. Guards that refused correctly and silently for four
days are why the refusal is spoken.

Four refusals are absolute and are checked here rather than trusted to callers,
so no caller can forget one:

  A player in the aircraft. Nothing that moves it, and nothing that removes its
  crew. A player being carried somewhere is the whole reason the aircraft is
  worth having, and teleporting it out from under them is the complaint this
  module exists to stop.

  A hull owned by another machine. Anything that only works locally is refused
  and reported, never applied and silently lost, which is what made the same
  fault look intermittent.

  A hull put out of sight on its stand. No crew is made in it and nothing
  launches it, whoever asks: it would happen where nobody can see, and a held
  hull has no ray geometry, so nothing could collide with it. It is shown
  first.

  Orders for an aircraft in the air that do not end in a hold. An order chain
  that simply runs out is an aircraft with nothing to do, and that is four
  seconds from the ground.

apply(effect, obj, home, extra) -> [status, alreadyMatched, detail]

Parameters:
Nil or Array - If Nil, return a new instance. If a hash, reference an existing one.
String - The selected function
Array - The selected parameters

Returns:
Any - The new instance or the result of the selected function

Examples:
(begin example)
_r = [_e, "apply", ["engineOn", _veh, _home, []]] call ALIVE_fnc_ATOEffect;
_r params ["_status", "_alreadyMatched", "_detail"];

(end)

See Also:
<ALIVE_fnc_ATOMachine>, <ALIVE_fnc_ATOSurface>, <ALIVE_fnc_ATOObserve>

Author:
Jman
---------------------------------------------------------------------------- */

#define SUPERCLASS ALIVE_fnc_baseClassHash
#define MAINCLASS ALIVE_fnc_ATOEffect

// Anything that moves the aircraft, plus taking its crew away. Refused outright
// while a player is in it, from any state, by any path. A catapult tows the
// aircraft onto the wire before it fires, so it belongs here with the rest.
#define PLAYER_UNSAFE ["airborneStart","forceLaunch","virtualLaunch","taxiOut","placeOnSlot","forceLanded","spawnAtHome","standDownCrew","takeOwnership","catapult","holdOnStand","sleep"]

// Effects that only work where the object lives. On a hull owned elsewhere these
// do nothing at all, so they are refused and reported instead. releaseHold is not
// here on purpose: it sets the tank wherever the hull lives, so a player who took
// the aircraft is never left with it empty.
#define LOCAL_ONLY ["engineOn","engineOff","airborneStart","forceLaunch","virtualLaunch","taxiOut","placeOnSlot","forceLanded","spawnAtHome","seatCrew","recrewInPlace","standDownCrew","issueOrders","clearOrders","land","taxiTo","revealTargets","revealAir","revealGround","releaseTargets","catapult","tailhook","deckRecover","landOnRunway","holdOnStand","sleep"]

// Refused on a hull this module has put out of sight on its stand, whoever
// asks: a crew made in it or a launch from it would happen where nobody can see
// and nothing can collide, because a held hull has no ray geometry. The table
// shows it first; this holds for every other caller as well.
#define ASLEEP_REFUSED ["mintCrew","mintDroneCrew","recrewInPlace","holdOnStand","engineOn","taxiOut","catapult","forceLaunch","airborneStart","virtualLaunch"]

// The sorties a jet keeps its radar for (_fnc_radar).
#define RADAR_SORTIES ["SEAD"]

// Not built in this pass. Named so a caller reaching one is told, rather than
// finding that nothing happened. deckLaunch stays here on purpose: it would be
// a second name for catapult, and two names for one thing is how two callers
// come to disagree.
#define NOT_BUILT ["deckLaunch","decoyLasers","addThreatHandlers","holdTargets","unquiesce","siren","deleteWreckNear","rehome","unshield"]

// The catapult, in numbers.
//
// How long one launch is allowed to own the aircraft. A second ask inside
// this window is answered "matched" rather than started on top of the first:
// the tow takes up to eight seconds, the pin six, the launch itself a couple,
// and the deflectors come down four seconds after that.
// One launch owns its aircraft for this long. The arithmetic has to hold or
// the state table's own deadline lands inside a running sequence: up to 30 s of
// tow, 6 s pinned, and about 7 s for the shot and the kick is 43, so 60 leaves
// room without letting a wedged attempt hold an aircraft for long.
#define CATAPULT_WINDOW 60

// How far an aircraft may be towed to reach a catapult, and how long that may
// take. The distance is a REFUSAL, not a cap on the time: capping the time
// while letting the distance grow is what dragged a jet three kilometres
// across the sea in eight seconds. A hundred and fifty metres reaches any
// stand on this deck, and at the engine's own five metres a second that is
// thirty seconds of visible movement.
//
// Further than that when the nearest catapult can't be reached and the aircraft
// goes to the other one or round parked aircraft (#1415). The time follows the
// length, so it is still the same pace.
#define CATAPULT_TOW_REACH 250
// The tow onto the wire, in metres a second and degrees a second, and the
// longest it may take. These are the engine's own figures for a player's
// aircraft (fn_carrier01catapultlockto.sqf), so an AI jet crosses the deck
// at the same pace a player's does.
#define CATAPULT_TOW_SPEED 5
#define CATAPULT_TOW_TURN 15
#define CATAPULT_TOW_MAX 50
// Slower than this after its shot, in metres a second, a jet has come to rest. In the
// sea or on the bow below the deck it drifts and bobs, so there it may be faster.
#define CATAPULT_STILL 5
#define CATAPULT_ADRIFT 15
// Further from the ship than this it is not on the deck any more.
#define CATAPULT_SHIP_NEAR 250
// How often a blocked deck is looked over again, in seconds.
#define CATAPULT_RETRY 20
// Held on the wire this long before the shot, engine running, so the
// engine's own launch finds a settled aircraft. The old module waited three
// seconds for the deflectors and six pinned; the deflectors take one, so the
// pin covers both.
#define CATAPULT_PIN 6
// How often a jet on its way to a catapult looks for anything new on the deck, in seconds.
#define CATAPULT_LOOK 0.25

// How long to leave a plane alone once it has been sent to the airport.
//
// Measured from three kilometres out at three hundred metres: a jet took 106
// seconds to fly the circuit and touch down, and a VTOL 126. Re-issuing the
// order restarts the circuit, so re-aiming on the thirty-five second interval
// the pad approach uses would restart it three times and it would never land.
// Three minutes is longer than any circuit measured and still short enough to
// rescue an approach the engine has quietly dropped.
#define RUNWAY_REAIM 180

// The same for a runway landing, which is longer. A circuit entered high or far
// out runs past three minutes (on LAN an F-22 that began its landing 6953 m up
// was down 256 s later, an A-10 from 3694 m 229 s later), and both Blackfish
// landings there took about 300 s (302 and 319), which is what a re-aim at 180 s
// followed by the 126 s VTOL circuit makes. The deck keeps RUNWAY_REAIM, which
// was measured for the wire.
#define RUNWAY_CIRCUIT_REAIM 360

// How long a returned aircraft waits for a supply truck before it is serviced
// where it stands. The old module made every aircraft wait between three and
// thirteen minutes after landing before it could be tasked again, for no
// reason anybody wrote down, so three minutes of waiting for a real truck
// costs nothing against what it used to do and buys a truck that is actually
// driving there.
#define SERVICE_WAIT 180

// How high a held aircraft is lifted to when it is let go. Measured: both a jet
// and a gunship released from here flew on under their own power and levelled
// off around a hundred and twenty metres.
#define VIRTUAL_LAUNCH_ALT 300

// How far from its stand a plane may be moved to start its taxi. The furthest
// stand on Stratis is 792 m from the head of the taxi route. A route starting
// further off than this belongs to some other field, and following it would be
// moving the aircraft across the map rather than out of its hangar.
#define TAXI_REACH 3000
// how far past an enemy air commander's base an airport still counts as theirs
#define ENEMY_FIELD_MARGIN 1500
// a player this close to a stand or a taxi point would see an aircraft moved there
#define PLAYER_SIGHT 1500
// how far ahead of a stand a plane with no route or runway needs a clear run to be sent up at all
#define RUN_LENGTH 600

// How long the path ahead of a launching plane is kept clear, at most. Launches
// measured from the taxi route took 67 to 302 seconds to reach fifty metres; the
// sweep stops as soon as the aircraft does.
#define SWEEP_SPAN 300

#define ATO_RADIO_DELAY (2 + random 3)
#define ATO_RADIO_DELAY_AIRCRAFT_LOSS (5 + random 5)

private ["_result"];

TRACE_1("ATO Effect - input",_this);

params [
    ["_logic", objNull, [objNull,[]]],
    ["_operation", "", [""]],
    ["_args", objNull, [objNull,[],"",0,true,false]]
];

_result = true;

switch(_operation) do {

    case "create": {
        _result = [[["class", MAINCLASS]]] call ALIVE_fnc_hashCreate;
    };

    // The name the HQ speaks under, for a caller assembling radio arguments.
    //
    // Here rather than in every caller because the keys want it in different
    // places and each caller would otherwise have to know how to look it up,
    // which is how two of them end up disagreeing. An HQ with no identity still
    // has a voice, it just has no name.
    case "hqName": {
        private _hqClass = _args;
        if !(_hqClass isEqualType "") then { _hqClass = "" };
        _result = "HQ";
        if !(_hqClass isEqualTo "") then {
            private _fromConfig = getText (configFile >> "CfgHQIdentities" >> _hqClass >> "name");
            if !(_fromConfig isEqualTo "") then { _result = _fromConfig };
        };
    };

    // The way a land plane leaves its stand: [route, along a taxi leg, airport id]. The terrain's own taxi route at the airport
    // nearest the stand when it starts within reach, else the runway on the ground by the stand. An empty route
    // means there is nowhere to take off from (a jet parked at a helipad-only base).
    // Called with a position, or with [position, reach]: a reach past TAXI_REACH looks for the nearest airport at any
    // distance, for a plane whose own stand has no way out (see "farTakeoff").
    case "takeoffRoute": {
        private _from = _args;
        private _reach = TAXI_REACH;
        if (_args isEqualType [] && {count _args > 0} && {(_args select 0) isEqualType []}) then {
            _from = _args select 0;
            _reach = _args param [1, TAXI_REACH];
            if !(_reach isEqualType 0) then { _reach = TAXI_REACH };
        };
        if (!(_from isEqualType []) || {count _from < 2}) exitWith { _result = [[], false, -1] };
        // The airport nearest the home, as for a landing: a plane that
        // has drifted from its stand still leaves from its own field.
        // Only the terrain's own airports. The shared lookup counts
        // carriers as well, and a land plane is not taxiing out along
        // a ship.
        //
        // Not an airport an enemy air commander's base stands on: a jet sent there was shot down taxiing out
        // (an OPFOR Yak moved onto BLUFOR's airfield on Stratis). The bases come from the kernel, which keeps
        // [centre, radius] for every enemy air commander on this effect as "enemyBases".
        private _enemyBases = [_logic, "enemyBases", []] call ALIVE_fnc_hashGet;
        if !(_enemyBases isEqualType []) then { _enemyBases = [] };
        private _fnc_enemyHeld = {
            params ["_p"];
            private _held = false;
            {
                _x params [["_c", [], [[]]], ["_r", 150, [0]]];
                if (count _c > 1 && {(_p distance2D _c) < (_r + ENEMY_FIELD_MARGIN)}) exitWith { _held = true };
            } forEach _enemyBases;
            _held
        };
        private _w = configFile >> "CfgWorlds" >> worldName;
        private _secondary = _w >> "SecondaryAirports";
        private _airportID = -1;
        private _nearest = 1e10;
        // Only airports that are really there, by the same rule as ALiVE_fnc_getNearestAirportID: one at [0,0] (or with no
        // usable position) sent the plane that left from it back to the corner of the map; one left at [1024,1024] with no
        // taxi route is an unused leftover of the map template
        private _fnc_real = {
            params ["_p", "_cfg"];
            count _p >= 2 && {(_p select 0) isEqualType 0} && {(_p select 1) isEqualType 0}
                && {(_p select 0) > 0} && {(_p select 1) > 0} && {(_p select 0) < worldSize} && {(_p select 1) < worldSize}
                && {!((abs ((_p select 0) - 1024)) <= 2 && {(abs ((_p select 1) - 1024)) <= 2}
                    && {(getArray (_cfg >> "ilsTaxiIn")) isEqualTo []} && {(getArray (_cfg >> "ilsTaxiOff")) isEqualTo []})}
        };
        private _ilsMain = getArray (_w >> "ilsPosition");
        if ([_ilsMain, _w] call _fnc_real && {!([_ilsMain] call _fnc_enemyHeld)}) then { _airportID = 0; _nearest = _from distance2D _ilsMain };
        for "_i" from 0 to ((count _secondary) - 1) do {
            private _ils = getArray ((_secondary select _i) >> "ilsPosition");
            if ([_ils, _secondary select _i] call _fnc_real && {(_from distance2D _ils) < _nearest} && {!([_ils] call _fnc_enemyHeld)}) then {
                _nearest = _from distance2D _ils;
                _airportID = _i + 1;
            };
        };

        // The route, read from the terrain's config here rather than
        // through the shared taxi helper, which is only defined once
        // the module has been initialised and which also knows carriers.
        private _in = [];
        if (_airportID == 0) then { _in = getArray (_w >> "ilsTaxiIn") };
        if (_airportID > 0) then { _in = getArray ((_secondary select (_airportID - 1)) >> "ilsTaxiIn") };
        private _route = [];
        for "_i" from 0 to ((count _in) - 2) step 2 do {
            _route pushBack [_in select _i, _in select (_i + 1), 0];
        };
        if (count _route > 1 && {(_from distance2D (_route select 0)) > _reach}) then { _route = [] };

        // A terrain with no route in its config: the runway on the
        // ground by the stand instead, from the nearer end and pointing
        // down it, which is what the old module fell back on. That leg
        // IS the runway, so the aircraft goes to its end and is never
        // stood part way along it.
        private _alongLeg = true;
        if (count _route < 2) then {
            _route = [];
            _alongLeg = false;
            private _cl = [];
            // only by the stand itself; a far search is for airports
            if (_reach <= TAXI_REACH && {!isNil "ALiVE_fnc_getRunwayCentreline"}) then { _cl = [_from, 1500] call ALiVE_fnc_getRunwayCentreline };
            if (_cl isEqualType [] && {count _cl > 1}) then {
                private _ca = _cl select 0;
                private _cb = _cl select 1;
                if ((_from distance2D _cb) < (_from distance2D _ca)) then {
                    private _swap = _ca; _ca = _cb; _cb = _swap;
                };
                if !([_ca] call _fnc_enemyHeld) then { _route = [[_ca select 0, _ca select 1, 0], [_cb select 0, _cb select 1, 0]] };
            };
        };
        _result = [[[], _route] select (count _route > 1), _alongLeg, [-1, _airportID] select (count _route > 1 && {_alongLeg})];
    };

    // Whether an aircraft of this class can take off from this home. Only a land plane that is not a VTOL needs
    // anything: a taxi route or a runway by its stand, or failing both, a clear straight run ahead of the stand.
    // That last one keeps what worked before: with no route it leaves from its stand, which is fine on a road strip
    // or a modded field with no runway data, and is a crash on a helipad among buildings.
    case "canTakeOff": {
        _args params [["_class", "", [""]], ["_home", [], [[]]]];
        _result = true;
        if (_class isKindOf "Plane" && {getNumber (configFile >> "CfgVehicles" >> _class >> "vtol") == 0}
            && {!(count _home > 2 && {(_home select 2) in ["deck","virtual"]})}) then {
            private _from = _home param [0, []];
            if (!(_from isEqualType []) || {count _from < 2}) exitWith {};
            if (count (([_logic, "takeoffRoute", _from] call MAINCLASS) select 0) > 1) exitWith {};
            _result = [_logic, "clearRun", [_from, _home param [1, 0]]] call MAINCLASS;
        };
    };

    // For a plane canTakeOff says no to: the nearest airport its side can use at any distance, as
    // [taxi route start, airport id], or [] when there is none. The taxi out then moves it there out of sight
    // (only with no player near, see the kernel), and it rolls and takes off as from its own field. Jman, 3 Dec:
    // lifting it into the air from its stand instead was measured, and a jet made on the ground and lifted that
    // way was destroyed within seconds in two tries of three.
    case "farTakeoff": {
        _args params [["_home", [], [[]]]];
        _result = [];
        private _from = _home param [0, []];
        if (!(_from isEqualType []) || {count _from < 2}) exitWith {};
        ([_logic, "takeoffRoute", [_from, 1e9]] call MAINCLASS) params [["_route", []], ["_alongLeg", false], ["_airportID", -1]];
        if (count _route > 1 && {_alongLeg} && {_airportID >= 0}) then { _result = [_route select 0, _airportID] };
    };

    // A straight run of RUN_LENGTH ahead of a stand, on the heading the aircraft is parked on: dry, no step in the
    // ground of more than 3 m between samples 50 m apart, and nothing standing in the way 2 m up.
    case "clearRun": {
        _args params [["_from", [], [[]]], ["_dir", 0, [0]]];
        _result = false;
        if (count _from < 2) exitWith {};
        // from 25 m out, clear of the aircraft's own nose
        private _prev = _from getPos [25, _dir];
        _prev = [_prev select 0, _prev select 1, 0];
        private _ok = true;
        for "_d" from 75 to RUN_LENGTH step 50 do {
            if (!_ok) exitWith {};
            private _p = _from getPos [_d, _dir];
            _p = [_p select 0, _p select 1, 0];
            if (surfaceIsWater _p) exitWith { _ok = false };
            if (abs ((getTerrainHeightASL _p) - (getTerrainHeightASL _prev)) > 3) exitWith { _ok = false };
            private _a = (AGLToASL _prev) vectorAdd [0, 0, 2];
            private _b = (AGLToASL _p) vectorAdd [0, 0, 2];
            if (terrainIntersectASL [_a, _b] || {(lineIntersectsSurfaces [_a, _b, objNull, objNull, true, 1, "GEOM", "NONE"]) isNotEqualTo []}) exitWith { _ok = false };
            _prev = _p;
        };
        _result = _ok;
    };

    // The lasers players of a side, or of one allied to it, are holding: from a hand-held designator, the vehicle the
    // player is in or the drone they are flying. A laser attached to something is a script's and never counts.
    case "playerLasers": {
        _args params [["_side", sideUnknown, [sideUnknown]]];
        _result = [];
        {
            private _s = side group _x;
            if (alive _x && {_s in [west, east, independent]} && {(_side getFriend _s) >= 0.6}) then {
                { if (!isNull _x && {isNull attachedTo _x}) then { _result pushBackUnique _x } } forEach [laserTarget _x, laserTarget vehicle _x, laserTarget getConnectedUAV _x];
            };
        } forEach (allPlayers - entities "HeadlessClient_F");
    };

    case "holdFire": {
        // [group, true] lets nothing off the rails, [group, false] gives the crew back what it was allowed before.
        // A crew left to itself bombs any laser of its own side that it comes across, a player's on the wrong building too.
        _args params ["_g", "_hold"];
        if (!isNull _g) then {
            private _was = _g getVariable ["ALiVE_mil_ato_heldFire", ""];
            if (_hold) then {
                if (_was isEqualTo "") then {
                    _g setVariable ["ALiVE_mil_ato_heldFire", combatMode _g, false];
                    _g setCombatMode "BLUE";
                };
            } else {
                if (_was isNotEqualTo "") then {
                    _g setVariable ["ALiVE_mil_ato_heldFire", nil, false];
                    _g setCombatMode _was;
                };
            };
        };
    };

    // The one of those on a building: [building, side of the jet]. Anywhere on it or within 50 m of its walls.
    // objNull when there is none.
    case "playerMark": {
        _args params [["_building", objNull, [objNull]], ["_side", sideUnknown, [sideUnknown]]];
        _result = objNull;
        if (isNull _building) exitWith {};
        (boundingBoxReal _building) params ["_low", "_top"];
        {
            private _at = _building worldToModel (ASLToAGL getPosASL _x);
            private _dx = (((_low select 0) - (_at select 0)) max ((_at select 0) - (_top select 0))) max 0;
            private _dy = (((_low select 1) - (_at select 1)) max ((_at select 1) - (_top select 1))) max 0;
            if (sqrt (_dx * _dx + _dy * _dy) <= 50) exitWith { _result = _x };
        } forEach ([nil, "playerLasers", [_side]] call ALIVE_fnc_ATOEffect);
    };

    // Coloured smoke does as well as a laser, for players without a designator (#1335): [building, side of the jet]. How far
    // off its walls the smoke is, or was (it burns for about a minute and the jet can still be on its way, so it counts for 10 minutes after it goes out), and -1
    // when there is none. It has to be thrown by a player of that side or one allied to it and lie within 50 m of the
    // building. White smoke is cover and never counts. Unlike a laser it doesn't let the jet bomb with friends close by:
    // whoever threw it stands there.
    case "playerSmoke": {
        _args params [["_building", objNull, [objNull]], ["_side", sideUnknown, [sideUnknown]]];
        _result = -1;
        if (isNull _building) exitWith {};
        private _seen = _building getVariable ["ALiVE_mil_ato_smoke", []]; // [side of the thrower, time, distance]
        if (time >= (_building getVariable ["ALiVE_mil_ato_smokeNext", 0])) then {
            _building setVariable ["ALiVE_mil_ato_smokeNext", time + 1, false];
            (boundingBoxReal _building) params ["_low", "_top"];
            if (isNil "ALiVE_ATO_smokeColours") then { ALiVE_ATO_smokeColours = createHashMap };
            // the side each player is on, for the smoke of one who is killed right after the throw
            { if (alive _x) then { _x setVariable ["ALiVE_mil_ato_side", side group _x, false] } } forEach allPlayers;
            {
                private _class = typeOf _x;
                private _coloured = ALiVE_ATO_smokeColours get _class;
                if (isNil "_coloured") then {
                    private _cfg = configFile >> "CfgAmmo" >> _class;
                    private _rgb = ((getArray (_cfg >> "smokeColor")) select [0, 3]) apply { if (_x isEqualType 0) then { _x } else { parseNumber _x } };
                    _coloured = count _rgb == 3 && {(selectMax _rgb) - (selectMin _rgb) > 0.15};
                    // some mods leave the colour as it was and change only the effect
                    if (!_coloured) then {
                        private _names = toLower (_class + " " + getText (_cfg >> "effectsSmoke"));
                        _coloured = (["red", "green", "blue", "yellow", "orange", "purple", "violet"] findIf { _x in _names }) >= 0;
                    };
                    // light sticks and hand flares are smoke shells to the game too
                    if (_class isKindOf ["Chemlight_base", configFile >> "CfgAmmo"] || {(["chemlight", "flare", "strobe"] findIf { _x in toLower _class }) >= 0}) then { _coloured = false };
                    ALiVE_ATO_smokeColours set [_class, _coloured];
                };
                // lying still: one in the air can still roll or fly past
                if (_coloured && {vectorMagnitude velocity _x < 1}) then {
                    private _at = _building worldToModel (ASLToAGL getPosASL _x);
                    private _dx = (((_low select 0) - (_at select 0)) max ((_at select 0) - (_top select 0))) max 0;
                    private _dy = (((_low select 1) - (_at select 1)) max ((_at select 1) - (_top select 1))) max 0;
                    private _off = sqrt (_dx * _dx + _dy * _dy);
                    (getShotParents _x) params [["_from", objNull], ["_who", objNull]];
                    if (isNull _who) then { _who = _from };
                    private _dead = !alive _who && {!isNil { _who getVariable "ALiVE_mil_ato_side" }};
                    private _s = if (_dead) then { _who getVariable "ALiVE_mil_ato_side" } else { side group _who };
                    if (_off <= 50 && {_dead || {isPlayer _who}} && {_s in [west, east, independent]}) then {
                        private _i = _seen findIf { (_x select 0) isEqualTo _s };
                        if (_i < 0) then { _seen pushBack [_s, time, _off] } else {
                            private _was = _seen select _i;
                            // two of them burning at once: the closer one
                            _was set [2, if (time - (_was select 1) < 3) then { (_was select 2) min _off } else { _off }];
                            _was set [1, time];
                        };
                    };
                };
            } forEach (_building nearObjects ["SmokeShell", 50 + (sizeOf typeOf _building) / 2 + 10]);
            _building setVariable ["ALiVE_mil_ato_smoke", _seen, false];
        };
        {
            _x params ["_s", "_when", "_off"];
            if (time - _when < 600 && {(_side getFriend _s) >= 0.6} && {_result < 0 || {_off < _result}}) then { _result = _off };
        } forEach _seen;
    };

    // Which of these buildings a player's smoke is closest to: [buildings, side of the jet]. objNull when there is none.
    case "smokedBuilding": {
        _args params [["_of", [], [[]]], ["_side", sideUnknown, [sideUnknown]]];
        _result = objNull;
        private _least = 1e6;
        {
            if (_x isEqualType objNull && {!isNull _x} && {alive _x} && {_x isKindOf "House"}) then {
                private _off = [nil, "playerSmoke", [_x, _side]] call ALIVE_fnc_ATOEffect;
                if (_off >= 0 && {_off < _least}) then { _least = _off; _result = _x };
            };
        } forEach _of;
    };

    case "houseBlocked": {
        // [targets, side, civilian distance]: true while one of them is a building no player has marked that has somebody
        // near it who holds the strike back (houseBlockers)
        _args params [["_aims", [], [[]]], ["_side", sideUnknown, [sideUnknown]], "_civClear"];
        private _unmarked = _aims select {
            _x isEqualType objNull && {!isNull _x} && {alive _x} && {_x isKindOf "House"}
            && {isNull ([nil, "playerMark", [_x, _side]] call ALIVE_fnc_ATOEffect)}
        };
        _result = true in ([nil, "houseBlockers", [_unmarked, _side, if (isNil "_civClear") then { nil } else { _civClear }, true]] call ALIVE_fnc_ATOEffect);
    };

    // Who that is: [targets, side, civilian distance] gives [friendly troops or players near, civilians near]. Troops and
    // players of a side friendly to this one count within ALiVE_ATO_laserSafeDistance (150 m), a player on the civilian side
    // too. Civilians count within the distance the Air Commander who sent the aircraft is set to, 0 for not at all; with
    // none given it is the same 150 m. A fourth value of true: only whether there is anybody, so it stops at the first found.
    case "houseBlockers": {
        _args params [["_aims", [], [[]]], ["_side", sideUnknown, [sideUnknown]], "_civClear", ["_anybody", false, [false]]];
        private _safe = missionNamespace getVariable ["ALiVE_ATO_laserSafeDistance", 150];
        if (isNil "_civClear" || {!(_civClear isEqualType 0)}) then { _civClear = _safe };
        private _friends = false;
        private _civilians = false;
        private _fnc_near = {
            // [building, metres, looking for civilians]
            params ["_at", "_within", "_wantCivilians"];
            ((_at nearEntities [["CAManBase","LandVehicle","Helicopter","Ship"], _within]) findIf {
                (!(_x isKindOf "Helicopter") || {isTouchingGround _x}) && {
                    ((if (_x isKindOf "CAManBase") then { [_x] } else { crew _x }) findIf {
                        // most of ALiVE's civilians are agents, which have no group
                        private _s = if (isNull group _x) then { civilian } else { side group _x };
                        alive _x && {
                            if (_wantCivilians) then { _s isEqualTo civilian && {!isPlayer _x} } else {
                                if (_s isEqualTo civilian) then { isPlayer _x } else {
                                    (_s in [west, east, independent] || {isPlayer _x}) && {(_side getFriend _s) >= 0.6}
                                }
                            }
                        }
                    }) >= 0
                }
            }) >= 0
        };
        {
            if (!(_anybody && {_friends || {_civilians}}) && {_x isEqualType objNull} && {!isNull _x} && {alive _x} && {_x isKindOf "House"}) then {
                if (!_friends) then { _friends = [_x, _safe, false] call _fnc_near };
                if (!_civilians && {_civClear > 0} && {!(_anybody && {_friends})}) then { _civilians = [_x, _civClear, true] call _fnc_near };
            };
        } forEach _aims;
        _result = [_friends, _civilians];
    };

    case "vocabulary": {
        _result = ["spawnAtHome","airborneStart","mintCrew","mintDroneCrew","seatCrew","recrewInPlace",
                   "standDownCrew","takeOwnership","engineOn","engineOff","issueOrders","clearOrders",
                   "revealTargets","revealAir","revealGround","releaseTargets","landAtPad","releaseApproach",
                   "taxiTo","taxiOut","land","forceLaunch","forceLanded","placeOnSlot","shield",
                   "broadcast","broadcastStart","broadcastOnStation","broadcastReturn",
                   "broadcastLost","retryLanding","emergencyLanding","turnaround",
                   "mintDroneCrew","recrewInPlace","takeOwnership","engineOn","engineOff",
                   "seatCrew","standDownCrew","clearOrders","airborneStart",
                   "catapult","tailhook","deckRecover","landOnRunway","holdOnStand","releaseHold",
                   "sweepTaxiPath","playerLock","sleep","wake","showFrozen"];
    };

    case "apply": {
        _args params [
            ["_effect", "", [""]],
            ["_obj", objNull, [objNull]],
            ["_home", [], [[]]],
            ["_extra", [], [[],"",0,true]]
        ];

        private _status = "ok";
        private _matched = false;
        private _detail = "";

        // ---- the absolute refusals ----------------------------------------
        // Checked before anything looks at what the effect is, so a new effect
        // added later inherits them rather than having to remember them.

        if (isNull _obj && {!(_effect isEqualTo "broadcast")}) exitWith {
            _result = ["refused", false, "no object"];
        };

        if (!isNull _obj && {(_effect in PLAYER_UNSAFE)} && {({alive _x && {isPlayer _x}} count (crew _obj)) > 0}) exitWith {
            ["ALIVE_fnc_ATOEffect - %1 refused on %2: a player is aboard", _effect, typeOf _obj] call ALiVE_fnc_dump;
            _result = ["refused", false, "player aboard"];
        };

        if (!isNull _obj && {(_effect in LOCAL_ONLY)} && {!local _obj}) exitWith {
            // said once per aircraft and effect: the table asks again every few seconds, which put
            // thousands of these lines in an evening's log
            private _said = _obj getVariable ["ALiVE_mil_ato_remoteSaid", []];
            if !(_effect in _said) then {
                _said pushBack _effect;
                _obj setVariable ["ALiVE_mil_ato_remoteSaid", _said];
                ["ALIVE_fnc_ATOEffect - %1 refused on %2: the hull is owned elsewhere (said once for this aircraft)", _effect, typeOf _obj] call ALiVE_fnc_dump;
            };
            _result = ["refused", false, "remote"];
        };

        if (!isNull _obj && {_effect in ASLEEP_REFUSED}
            && {(_obj getVariable ["ALiVE_mil_ato_asleep", false]) isEqualTo true} && {isObjectHidden _obj}) exitWith {
            ["ALIVE_fnc_ATOEffect - %1 refused on %2: it is out of sight on its stand", _effect, typeOf _obj] call ALiVE_fnc_dump;
            _result = ["refused", false, "asleep"];
        };

        if (_effect in NOT_BUILT) exitWith {
            ["ALIVE_fnc_ATOEffect - %1 is not built yet, refusing rather than doing nothing quietly", _effect] call ALiVE_fnc_dump;
            _result = ["refused", false, "not built"];
        };

        // How far up the aircraft is, measured against what is UNDER it. On a
        // deck that is getPos: getPosATL measures from the terrain, and over
        // water the terrain is the sea bed forty metres down, so an aircraft
        // standing on a carrier read as sixty-odd metres airborne. That made
        // orders for a parked jet refuse as "an airborne chain must end in a
        // hold", and forceLaunch answer "matched" and do nothing. The
        // observer makes the same choice for the same reason; terrain homes
        // keep getPosATL so nothing on land changes.
        private _fnc_up = {
            params ["_o", "_h"];
            // A deck and a hold point are both measured from what is
            // underneath rather than from terrain level, because over water
            // terrain level is the SEA BED and everything above it reads as
            // tens of metres up.
            if (count _h > 2 && {(_h select 2) in ["deck","virtual"]}) then {
                (getPos _o) select 2
            } else {
                (getPosATL _o) select 2
            }
        };

        // How far a point is from a runway's centre line, and which side of it
        // it is on: [distance, side]. Two points with the same side can be
        // joined without crossing the runway. [1e9, 0] with no runway known.
        // Used by the taxi sweep, which moves things off an aircraft's path to
        // the side away from the runway.
        private _fnc_offRunway = {
            params ["_p", "_cl"];
            if !(_cl isEqualType [] && {count _cl > 1}) exitWith { [1e9, 0] };
            private _ra = _cl select 0;
            private _rb = _cl select 1;
            private _dx = (_rb select 0) - (_ra select 0);
            private _dy = (_rb select 1) - (_ra select 1);
            private _l2 = (_dx * _dx) + (_dy * _dy);
            if (_l2 <= 0) exitWith { [1e9, 0] };
            private _px = (_p select 0) - (_ra select 0);
            private _py = (_p select 1) - (_ra select 1);
            private _t = ((_px * _dx) + (_py * _dy)) / _l2;
            _t = (_t max 0) min 1;
            // SQF has no sign command; this is the sign of the cross product.
            private _cross = (_dx * _py) - (_dy * _px);
            private _side = if (_cross > 0) then { 1 } else { if (_cross < 0) then { -1 } else { 0 } };
            [_p distance2D [(_ra select 0) + (_t * _dx), (_ra select 1) + (_t * _dy), 0], _side]
        };
        // Kept off Drongo's Air Operations when that mod is loaded, so there is
        // one air commander per aircraft. That mod takes over every crewed
        // vehicle it sees, two seconds after the crew appears. Measured with it
        // loaded: a plane the ATO crewed on its stand went from AWARE and YELLOW
        // to CARELESS and BLUE, weapons held, within six seconds, and it takes
        // an aircraft only the first time it is crewed, so that is the crew the
        // first sortie flies with. The mod looks at each crewed vehicle once and
        // marks it daoRegistered, so the hull is marked that way before its crew
        // exists and the mod never takes it: the same plane stayed AWARE and
        // YELLOW. daoExclude on the hull and the group keeps it off the mod's
        // tablet. Nothing goes on the mod's daoIgnore list: its tablet runs
        // "isKindOf" over that list, which only takes class names, so an aircraft
        // or group there threw "Type Object, expected Array,String" and the
        // tablet opened with no aircraft on it (Eric on Discord, 25 Oct).
        // Nothing happens without the mod.
        private _fnc_keepOffAirOps = {
            params ["_o", ["_g", grpNull, [grpNull]]];
            if (isNil "daoIgnore") exitWith { false };
            _o setVariable ["daoRegistered", true, true];
            _o setVariable ["daoExclude", true, true];
            if (!isNull _g) then { _g setVariable ["daoExclude", true, true] };
            true
        };

        // A bomb that only homes on a laser (a GBU-12, say) is never dropped by the AI without a laser spot to drop
        // it on. So while the aircraft holds a target and still carries such a bomb, one target has a spot on it, and
        // the next one once that is destroyed. The spot goes with the last target, the last bomb, the aircraft, or
        // its orders to come home (releaseTargets empties the list it reads), once any bomb already falling is down.
        // A building to strike always gets one.
        // A vehicle, gun or soldier only:
        //   - once the aircraft has no missile left that finds its own target: with a spot up the crew takes the bomb
        //     and leaves the missiles on the rails;
        //   - with no troops or crewed vehicle of its own or an allied side, and no player whose side isn't hostile, within
        //     ALiVE_ATO_laserSafeDistance (150 m) of it. How often that held it back is logged. If they walk
        //     in, the spot goes, unless a bomb is already falling on it.
        // A player's own laser on a building (playerMark) says which of its buildings to bomb, not where on it: the spot
        // stays in the middle. A bomb sent to the mark itself hit near the wall and left the building standing more
        // often than not.
        // An enemy aircraft that takes the spot as its own target is told to drop it: one let a laser bomb go over its
        // own side's tanks. (ignoreTarget made no difference: it still took the spot.)
        private _fnc_ordnance = {
            // "bomb" = a bomb that needs a laser, "missile" = a guided missile for ground targets that doesn't
            params ["_o", "_want"];
            if (isNil "ALiVE_ATO_ordnance") then { ALiVE_ATO_ordnance = createHashMap };
            (magazinesAllTurrets _o) findIf {
                _x params ["_mag", "", "_rounds"];
                _rounds > 0 && {
                    private _is = ALiVE_ATO_ordnance get _mag;
                    if (isNil "_is") then {
                        private _ammo = getText (configFile >> "CfgMagazines" >> _mag >> "ammo");
                        private _cfg = configFile >> "CfgAmmo" >> _ammo;
                        private _sensors = (configProperties [_cfg >> "Components" >> "SensorsManagerComponent" >> "Components", "isClass _x", true]) apply { getText (_x >> "componentType") };
                        private _own = getNumber (_cfg >> "irLock") > 0
                            || {(_sensors arrayIntersect ["IRSensorComponent","VisualSensorComponent","ActiveRadarSensorComponent","PassiveRadarSensorComponent","DataLinkSensorComponent"]) isNotEqualTo []};
                        private _air = getNumber (_cfg >> "airLock");
                        _is = switch (true) do {
                            case (_ammo isKindOf ["BombCore", configFile >> "CfgAmmo"]): {
                                ["", "bomb"] select (!_own && {_air <= 0} && {getNumber (_cfg >> "laserLock") > 0 || {"LaserSensorComponent" in _sensors}})
                            };
                            case (_own && {_air < 2} && {_ammo isKindOf ["MissileCore", configFile >> "CfgAmmo"]}): { "missile" };
                            default { "" };
                        };
                        ALiVE_ATO_ordnance set [_mag, _is];
                    };
                    _is isEqualTo _want
                }
            } > -1
        };
        private _fnc_lase = {
            params ["_o", "_g"];
            if (!isNil { _g getVariable "ALiVE_mil_ato_lasing" }
                || {(_g getVariable ["ALiVE_mil_ato_revealed", []]) isEqualTo []}
                || {!([_o, "bomb"] call _fnc_ordnance)}) exitWith {};
            _g setVariable ["ALiVE_mil_ato_lasing", true, false];
            private _fired = _o addEventHandler ["Fired", {
                params ["_o", "", "", "", "_ammo", "_mag", "_round"];
                if (((missionNamespace getVariable ["ALiVE_ATO_ordnance", createHashMap]) getOrDefault [_mag, ""]) isEqualTo "bomb") then {
                    _o setVariable ["ALiVE_mil_ato_falling", _round];
                    // let go just as the spot was taken away: it falls up to 300 m off without one, so the spot goes
                    // back where it was until the bomb is down
                    (_o getVariable ["ALiVE_mil_ato_spot", []]) params [["_spot", objNull], ["_on", objNull], ["_class", ""], ["_high", 0], ["_state", []]];
                    if (!isNull _spot && {_on isKindOf "House"}) then { _round setMissileTarget _spot };
                    if (isNull _spot && {!isNull _on}) then {
                        _spot = _class createVehicle (getPosATL _on);
                        _spot attachTo [_on, [0, 0, _high]];
                        _round setMissileTarget _spot;
                        _o setVariable ["ALiVE_mil_ato_spot", [_spot, _on, _class, _high, _state]];
                        _state set [2, _spot];
                        _state set [3, _on];
                    };
                };
            }];
            [{
                params ["_a", "_handle"];
                _a params ["_o", "_g", "_spot", "_on", "_fnc_ordnance", "_fired", "_refused", "_lased", "_nextAt"];
                private _side = side _g;
                // four times a second: a building it was sent for that a player marks goes first
                if (!isNull _spot && {alive _o} && {_on isKindOf "House"}) then {
                    private _bomb = _o getVariable ["ALiVE_mil_ato_falling", objNull];
                    private _falling = !isNull _bomb;
                    // a bomb let go at another laser close by (another aircraft's, or a player's on the wrong building)
                    if (_falling && {missileTarget _bomb != _spot}) then { _bomb setMissileTarget _spot };
                    private _laser = [nil, "playerMark", [_on, _side]] call ALIVE_fnc_ATOEffect;
                    if (isNull _laser && {!_falling} && {!isNull _g}) then {
                        // on another building it was sent for
                        private _i = (_g getVariable ["ALiVE_mil_ato_revealed", []]) findIf {
                            !isNull _x && {_x != _on} && {alive _x} && {_x isKindOf "House"} && {
                                _laser = [nil, "playerMark", [_x, _side]] call ALIVE_fnc_ATOEffect;
                                !isNull _laser
                            }
                        };
                        // no laser on any of them so far: the one with a player's smoke by it. A building chosen with a laser stays
                        // the target when the laser goes off, until it's down
                        if (_i < 0 && {time - (_a param [9, -1e6]) > ([8, 1e5] select (alive _on))}) then {
                            private _all = _g getVariable ["ALiVE_mil_ato_revealed", []];
                            private _smoked = [nil, "smokedBuilding", [_all, _side]] call ALIVE_fnc_ATOEffect;
                            if (!isNull _smoked && {_smoked != _on} && {!([nil, "houseBlocked", [[_smoked], _side, _g getVariable "ALiVE_mil_ato_civClear"]] call ALIVE_fnc_ATOEffect)}) then { _i = _all find _smoked };
                        };
                        if (_i >= 0) then {
                            _on = (_g getVariable "ALiVE_mil_ato_revealed") select _i;
                            _a set [3, _on];
                            (_o getVariable ["ALiVE_mil_ato_spot", []]) set [1, _on];
                            _spot attachTo [_on, [0, 0, 1]];
                        };
                    };
                    if (!isNull _laser) then { _a set [9, time] };
                    // the crew takes the player's laser for a target of its own when it gets close: back to the spot
                    private _at = assignedTarget driver _o;
                    if (_at != _spot && {_at isKindOf "LaserTargetBase"} && {!isNull _g}) then { (units _g) doTarget _spot };
                };
                if (time < _nextAt) exitWith {};
                _a set [8, time + 2];
                if (!isNull _spot) then {
                    {
                        private _crew = group driver _x;
                        if (!isNull _crew && {(_side getFriend side _crew) < 0.6} && {(crew _x) findIf { assignedTarget _x == _spot || {getAttackTarget _x == _spot} } >= 0}) then {
                            if (local _crew) then {
                                _crew forgetTarget _spot;
                                (units _crew) doTarget objNull;
                            } else {
                                [_crew, _spot] remoteExecCall ["forgetTarget", _crew];
                                [units _crew, objNull] remoteExecCall ["doTarget", _crew];
                            };
                        };
                    } forEach (entities [["Plane", "Helicopter"], [], false, true]);
                };
                // a bomb on its way down keeps its spot, also when it was the last one or the aircraft has been sent home
                if (!isNull _spot && {alive _o} && {!isNull (_o getVariable ["ALiVE_mil_ato_falling", objNull])}) exitWith {};
                private _held = if (isNull _g || {!alive _o} || {!local _o} || {(group driver _o) isNotEqualTo _g}) then { [] } else {
                    (_g getVariable ["ALiVE_mil_ato_revealed", []]) select { !isNull _x && {alive _x} }
                };
                if (_held isEqualTo [] || {!([_o, "bomb"] call _fnc_ordnance)}) exitWith {
                    deleteVehicle _spot;
                    if (!isNull _g) then {
                        _g setVariable ["ALiVE_mil_ato_lasing", nil, false];
                        // its buildings are down and it hasn't been sent home yet: nothing more until then
                        private _was = _g getVariable ["ALiVE_mil_ato_revealed", []];
                        if (alive _o && {_lased > 0} && {_held isEqualTo []} && {_was isNotEqualTo []} && {(_was findIf { !isNull _x && {!(_x isKindOf "House")} }) < 0}) then { [nil, "holdFire", [_g, true]] call ALIVE_fnc_ATOEffect; };
                    };
                    if (!isNull _o) then { _o removeEventHandler ["Fired", _fired]; _o setVariable ["ALiVE_mil_ato_spot", nil] };
                    if (_refused + _lased > 0) then {
                        ["ALIVE_fnc_ATOEffect - laser bombs, %1: %2 targets marked, held back for %3 s by friendly troops or players near the targets", if (isNull _o) then { "aircraft gone" } else { typeOf _o }, _lased, _refused * 2] call ALiVE_fnc_dump;
                    };
                    [_handle] call CBA_fnc_removePerFrameHandler;
                };
                private _missiles = [_o, "missile"] call _fnc_ordnance;
                private _safe = missionNamespace getVariable ["ALiVE_ATO_laserSafeDistance", 150];
                private _close = false;
                // only what it was sent for, or an enemy within 200 m of that: everything hostile round the target is
                // shown to the crew, and a crew that had left its tank or a launcher up to 1 km off was bombed instead
                (_g getVariable ["ALiVE_mil_ato_job", []]) params [["_jobAt", [], [[]]], ["_own", [], [[]]]];
                private _places = (_own select { _x isEqualType objNull && {!isNull _x} && {alive _x} }) + ([[], [_jobAt]] select (count _jobAt > 1));
                private _fnc_may = {
                    if (_this isKindOf "House") then { !([nil, "houseBlocked", [[_this], _side, _g getVariable "ALiVE_mil_ato_civClear"]] call ALIVE_fnc_ATOEffect) } else {
                        !_missiles && {
                            private _it = _this;
                            _places isEqualTo [] || {(_places findIf { (_it distance2D _x) <= 200 }) >= 0}
                        } && {
                            private _clear = ((_this nearEntities [["Man","LandVehicle","Helicopter","Ship"], _safe]) findIf {
                                private _near = _x;
                                (!(_near isKindOf "Helicopter") || {isTouchingGround _near}) && {
                                    (crew _near) findIf {
                                        private _s = side group _x;
                                        alive _x && {_s in [west, east, independent] || {isPlayer _x}} && {(_side getFriend _s) >= 0.6}
                                    } >= 0
                                }
                            }) < 0;
                            if (!_clear) then { _close = true };
                            _clear
                        }
                    }
                };
                if (!isNull _spot && {_on in _held} && {_on call _fnc_may}) exitWith {};
                if (!isNull _spot) then {
                    // the crew is taken off it first, or it can still let a bomb go at where it was
                    _g forgetTarget _spot;
                    (units _g) doTarget objNull;
                    deleteVehicle _spot;
                };
                // a building first, then vehicles and guns, then soldiers
                private _next = _held findIf { (_x isKindOf "House") && {_x call _fnc_may} };
                if (_next < 0) then { _next = _held findIf { !(_x isKindOf "Man") && {_x call _fnc_may} } };
                if (_next < 0) then { _next = _held findIf { (_x isKindOf "Man") && {_x call _fnc_may} } };
                if (_next < 0) exitWith {
                    _a set [2, objNull]; _a set [3, objNull];
                    if (_close) then { _a set [6, (_a select 6) + 1] };
                };
                _a set [7, (_a select 7) + 1];
                _on = _held select _next;
                private _class = ["LaserTargetE", "LaserTargetW"] select ((_side getFriend west) > 0.6);
                _spot = _class createVehicle (getPosATL _on);
                // low on a vehicle: a spot above the roof is overflown by a bomb coming in shallow, which lands 8-14 m long
                private _high = switch (true) do { case (_on isKindOf "House"): { 1 }; case (_on isKindOf "Man"): { 0.5 }; default { -0.5 } };
                _spot attachTo [_on, [0, 0, _high]];
                _o setVariable ["ALiVE_mil_ato_spot", [_spot, _on, _class, _high, _a]];
                _g reveal [_spot, 4];
                (units _g) doTarget _spot;
                _a set [2, _spot];
                _a set [3, _on];
            }, 0.25, [_o, _g, objNull, objNull, _fnc_ordnance, _fired, 0, 0, 0]] call CBA_fnc_addPerFrameHandler;
        };

        // A jet on a strike or close air support lets a laser bomb go only at what it was sent for, so from take-off until it
        // is shown its targets it drops none. Its crew bombs any laser of its own side that it passes: a player's on the
        // wrong building was bombed that way, by a jet on its way and by one busy with a tank 2 km off.
        // Only those bombs are held, so it can still fight off an enemy aircraft with its guns and missiles. The bomb is
        // taken away the moment it leaves the rail and put back on it. Nothing needs to lift this when the attack starts:
        // it looks at what each bomb is going for. Only aircraft on the Air Commander's orders get this, never one called in through Combat Support.
        // A fighter on patrol or sent up after enemy aircraft (CAP, DCA) was sent to bomb nothing, so it keeps every one: one
        // sent after a helicopter bombed the building a player was marking for somebody else's strike.
        // It stays on for the way home, and runs out by itself 30 minutes after the last orders.
        private _fnc_guardBombs = {
            params ["_o", "_on"];
            private _eh = _o getVariable ["ALiVE_mil_ato_bombGuard", -1];
            if (!_on) exitWith {
                if (_eh >= 0) then { _o removeEventHandler ["Fired", _eh]; _o setVariable ["ALiVE_mil_ato_bombGuard", nil, false] };
            };
            _o setVariable ["ALiVE_mil_ato_bombGuardUntil", time + 1800, false];
            // what it carries now, so a bomb goes back on its own pylon after a rearm too
            if (_eh >= 0) exitWith { _o setVariable ["ALiVE_mil_ato_bombGuardLoad", getAllPylonsInfo _o, false] };
            // "every" matches nothing, so each magazine aboard is looked at and remembered
            if ([_o, "every"] call _fnc_ordnance || {!([_o, "bomb"] call _fnc_ordnance)}) exitWith {};
            _o setVariable ["ALiVE_mil_ato_bombGuardLoad", getAllPylonsInfo _o, false];
            _o setVariable ["ALiVE_mil_ato_bombGuardSaid", nil, false];
            _o setVariable ["ALiVE_mil_ato_bombGuard", _o addEventHandler ["Fired", {
                params ["_o", "", "", "", "", "_mag", "_round"];
                if (isNull _round || {!local _o} || {time > (_o getVariable ["ALiVE_mil_ato_bombGuardUntil", 0])}
                    || {((missionNamespace getVariable ["ALiVE_ATO_ordnance", createHashMap]) getOrDefault [_mag, ""]) isNotEqualTo "bomb"}
                    || {((crew _o) findIf { isPlayer _x }) >= 0}
                    // a drone a player has linked to, or an aircraft Zeus has taken over, drops where they say
                    || {((UAVControl _o) findIf { _x isEqualType objNull && {isPlayer _x} }) >= 0}
                    || {!isNull ((driver _o) getVariable ["bis_fnc_moduleRemoteControl_owner", objNull])}) exitWith {};
                private _g = group driver _o;
                private _load = getAllPylonsInfo _o;
                // meant for a target of its own: its own spot, or any laser within 60 m of one. One sent for a tank 2 km off
                // bombed the player's laser it flew past. With no laser to go by, one of its own in reach will do
                private _own = (_g getVariable ["ALiVE_mil_ato_revealed", []]) select { !isNull _x && {alive _x} };
                private _at = [missileTarget _round, getAttackTarget driver _o, assignedTarget driver _o] select { !isNull _x && {_x isKindOf "LaserTargetBase"} } param [0, objNull];
                // never at a building with friendly troops, players or civilians near it, unless a player has marked it (with
                // several to attack, one of them marked is enough: its spot is only ever put on one that may be bombed)
                private _blocked = (_own findIf { _x isKindOf "House" && {!isNull ([nil, "playerMark", [_x, side _g]] call ALIVE_fnc_ATOEffect)} }) < 0
                    && {[nil, "houseBlocked", [_own, side _g, _g getVariable "ALiVE_mil_ato_civClear"]] call ALIVE_fnc_ATOEffect};
                private _good = _own isNotEqualTo [] && {!_blocked} && {
                    if (isNull _at) then {
                        (_own findIf { (_x distance2D _o) < 2500 }) >= 0
                    } else {
                        _at isEqualTo ((_o getVariable ["ALiVE_mil_ato_spot", []]) param [0, objNull]) || {(_own findIf { (_x distance2D _at) < 60 }) >= 0}
                    }
                };
                // its crew is on another laser, but its own spot is lit, ahead and about where a bomb let go here comes down:
                // this one is turned onto it. Held instead, a jet with a player's laser near its target never bombed
                private _mine = (_o getVariable ["ALiVE_mil_ato_spot", []]) param [0, objNull];
                if (!_good && {!_blocked} && {_own isNotEqualTo []} && {!isNull _mine}) then {
                    private _far = _o distance2D _mine;
                    private _fall = (vectorMagnitude velocity _o) * sqrt ((2 * (((getPosASL _o) select 2) - ((getPosASL _mine) select 2) max 1)) / 9.8);
                    if (_far > 0.4 * _fall && {_far < 1.5 * _fall} && {abs (((_o getRelDir _mine) + 180) % 360 - 180) < 25}) then {
                        _round setMissileTarget _mine;
                        _good = true;
                    };
                };
                if (_good) exitWith {
                    _o setVariable ["ALiVE_mil_ato_bombGuardLoad", _load, false];
                };
                _o setVariable ["ALiVE_mil_ato_blocked", _round, false];
                deleteVehicle _round;
                private _had = _o getVariable ["ALiVE_mil_ato_bombGuardLoad", []];
                private _from = _load findIf {
                    private _p = _x;
                    (_p select 3) == _mag && {(_had findIf { (_x select 0) isEqualTo (_p select 0) && {(_x select 4) > (_p select 4)} }) >= 0}
                };
                if (_from >= 0) then {
                    _o setAmmoOnPylon [(_load select _from) select 0, ((_load select _from) select 4) + 1];
                } else {
                    private _left = ((magazinesAllTurrets _o) select { (_x select 0) == _mag }) param [0, []];
                    if (_left isNotEqualTo []) then { _o setMagazineTurretAmmo [_mag, (_left select 2) + 1, _left select 1] };
                };
                private _crewOn = [assignedTarget driver _o, getAttackTarget driver _o];
                {
                    private _t = _x;
                    if (!isNull _t && {_t isKindOf "LaserTargetBase"} && {_t != _mine}) then { _g forgetTarget _t };
                } forEach _crewOn;
                // back to its own spot, if it has one, or to the enemy aircraft it was fighting
                if (!isNull _mine) then { _g reveal [_mine, 4] };
                (units _g) doTarget (if (isNull _mine) then { (_crewOn select { !isNull _x && {alive _x} && {_x isKindOf "Air"} }) param [0, objNull] } else { _mine });
                if !(_o getVariable ["ALiVE_mil_ato_bombGuardSaid", false]) then {
                    _o setVariable ["ALiVE_mil_ato_bombGuardSaid", true, false];
                    ["ALIVE_fnc_ATOEffect - %1 (%2) kept a laser bomb aboard: its crew went for a laser that isn't on its target", typeOf _o, _o getVariable ["ALiVE_mil_ato_tail", "no tail"]] call ALiVE_fnc_dump;
                };
            }], false];
        };

        // The radar of a jet the AI flies costs the server a lot: one or two in the air took it from 47 fps to between 23 and
        // 31, and with their radar off it was back at 46. So a jet on the Air Commander's orders flies with it off until an
        // enemy aircraft is in the air within ALiVE_ATO_radarRange (12 km, half that for a helicopter) and about where the
        // radar looks, and off again 10 s after there is none. It can't stay off: without its radar a fighter fired nothing
        // at an enemy jet it had been told about, in nine fights out of nine, and switched on at 8 km it often missed its
        // first pass. At 12 km it shot as soon and won as often as with it on all the time, met head-on, from the side or
        // from behind. Set the range to 0 and it stays off.
        // It keeps its radar on a sortie that looks for something on the ground with it (RADAR_SORTIES), and with a weapon
        // for ground targets that only the radar can aim.
        // Every pass of orders keeps this going for another five minutes: long enough for a landing, which gets no orders.
        // When that runs out, or a player or Zeus takes the aircraft, or it moves to another machine, it gets its radar
        // back. That is set where the aircraft lives, and again 2 s later, as it may be changing hands just then. What it
        // gets back is the game's automatic setting, on with an alert crew and off with a careless one. The game can't be
        // asked what a mission maker chose for it in Eden, so an aircraft set there to always on or always off doesn't go
        // back to that. A radar that Zeus or another mod switches on meanwhile is switched off again.
        private _fnc_radar = {
            params ["_o", "_type"];
            private _fnc_taken = {
                params ["_v"];
                ((crew _v) findIf { isPlayer _x }) >= 0
                    || {((UAVControl _v) findIf { _x isEqualType objNull && {isPlayer _x} }) >= 0}
                    || {!isNull ((driver _v) getVariable ["bis_fnc_moduleRemoteControl_owner", objNull])}
            };
            if (!local _o || {[_o] call _fnc_taken}) exitWith {};
            // the watch below gives it back within a second
            if (_type in RADAR_SORTIES || {[_o] call _fnc_aimsByRadar}) exitWith { _o setVariable ["ALiVE_mil_ato_radarUntil", -1, false] };
            _o setVariable ["ALiVE_mil_ato_radarUntil", time + 300, false];
            if (_o getVariable ["ALiVE_mil_ato_radarWatched", false]) exitWith {};
            _o setVariable ["ALiVE_mil_ato_radarWatched", true, false];
            _o setVehicleRadar 2;
            // how far off its nose its radar looks, and 20 degrees over
            private _wide = ((configProperties [configOf _o >> "Components" >> "SensorsManagerComponent" >> "Components", "isClass _x", true])
                select { getText (_x >> "componentType") == "ActiveRadarSensorComponent" }) apply { getNumber (_x >> "angleRangeHorizontal") };
            private _cone = (if (_wide isEqualTo []) then { 180 } else { (selectMax _wide) / 2 }) + 20;
            [{
                (_this select 0) params ["_o", "_fnc_taken", "_on", "_cone", "_seenAt"];
                private _gone = isNull _o || {!alive _o};
                if (!_gone && {local _o} && {time < (_o getVariable ["ALiVE_mil_ato_radarUntil", -1])} && {!([_o] call _fnc_taken)}) exitWith {
                    // the aircraft in the air, listed once a second for all of them: off the ground, 20 m up over land or
                    // sea, and no parachutes, as a patrol is told about them
                    (missionNamespace getVariable ["ALiVE_ATO_inTheAir", [-1, []]]) params ["_at", "_air"];
                    if (_at < 0 || {abs (time - _at) >= 1}) then {
                        _air = (entities [["Air"], ["ParachuteBase"], false, true]) select { !isTouchingGround _x && {((getPos _x) select 2) > 20} };
                        ALiVE_ATO_inTheAir = [time, _air];
                    };
                    private _range = missionNamespace getVariable ["ALiVE_ATO_radarRange", 12000];
                    private _ours = side group driver _o;
                    // a helicopter only from half as far, and either only while it is about where the radar looks
                    private _near = (_air findIf {
                        alive _x && {(_x distance _o) < (_range * ([0.5, 1] select (_x isKindOf "Plane")))} && {(_ours getFriend side _x) < 0.6}
                            && {abs (((_o getRelDir _x) + 180) % 360 - 180) < _cone}
                    }) >= 0;
                    // it stays on for 10 s after that: a jet that turns away once it has fired still has a missile to guide
                    if (_near) then { (_this select 0) set [4, time] } else { _near = _on && {time - _seenAt < 10} };
                    // the radar itself is read too, as Zeus or another mod can switch it on
                    if (_near isEqualTo _on) exitWith {
                        if ((isVehicleRadarOn _o) isEqualTo _on) exitWith {};
                        _o setVehicleRadar ([2, 1] select _on);
                        if (_on) exitWith {};
                        // counted for each type, and said once, five minutes after the first time
                        if (isNil "ALiVE_ATO_radarBackOn") then { ALiVE_ATO_radarBackOn = createHashMap };
                        private _kind = typeOf _o;
                        private _times = (ALiVE_ATO_radarBackOn getOrDefault [_kind, 0]) + 1;
                        ALiVE_ATO_radarBackOn set [_kind, _times];
                        if (_times > 1) exitWith {};
                        [{
                            ["ALIVE_fnc_ATOEffect - something else turned the radar of %1 back on, %2 times in 5 minutes. It was switched off again each time", _this, ALiVE_ATO_radarBackOn get _this] call ALiVE_fnc_dump;
                        }, _kind, 300] call CBA_fnc_waitAndExecute;
                    };
                    (_this select 0) set [2, _near];
                    _o setVehicleRadar ([2, 1] select _near);
                };
                [_this select 1] call CBA_fnc_removePerFrameHandler;
                if (_gone) exitWith {};
                _o setVariable ["ALiVE_mil_ato_radarWatched", nil, false];
                _o setVariable ["ALiVE_mil_ato_radarUntil", nil, false];
                // sent over the network only if it has moved: a server may allow remoteExec for listed commands only
                private _fnc_back = {
                    params ["_o"];
                    if (!alive _o || {_o getVariable ["ALiVE_mil_ato_radarWatched", false]}) exitWith {};
                    if (local _o) then { _o setVehicleRadar 0 } else { [_o, 0] remoteExec ["setVehicleRadar", _o] };
                };
                [_o] call _fnc_back;
                [_fnc_back, [_o], 2] call CBA_fnc_waitAndExecute;
            }, 1, [_o, _fnc_taken, false, _cone, -1e9]] call CBA_fnc_addPerFrameHandler;
        };

        // Does it carry a missile or bomb for ground targets that has nothing but radar to find them by? Looked up once
        // for each magazine. An anti-air missile doesn't count: it isn't what the aircraft was sent with.
        private _fnc_aimsByRadar = {
            params ["_o"];
            if (isNil "ALiVE_ATO_radarMags") then { ALiVE_ATO_radarMags = createHashMap };
            (magazinesAllTurrets _o) findIf {
                _x params ["_mag", "", "_rounds"];
                _rounds > 0 && {
                    private _is = ALiVE_ATO_radarMags get _mag;
                    if (isNil "_is") then {
                        private _ammo = getText (configFile >> "CfgMagazines" >> _mag >> "ammo");
                        private _cfg = configFile >> "CfgAmmo" >> _ammo;
                        private _sensors = (configProperties [_cfg >> "Components" >> "SensorsManagerComponent" >> "Components", "isClass _x", true]) apply { getText (_x >> "componentType") };
                        _is = getNumber (_cfg >> "airLock") < 2
                            && {(["MissileCore", "BombCore"] findIf { _ammo isKindOf [_x, configFile >> "CfgAmmo"] }) >= 0}
                            && {_sensors isNotEqualTo []} && {(_sensors - ["ActiveRadarSensorComponent"]) isEqualTo []};
                        ALiVE_ATO_radarMags set [_mag, _is];
                        if (_is) then { ["ALIVE_fnc_ATOEffect - %1 keeps its radar on: %2 finds its target by radar only", typeOf _o, _mag] call ALiVE_fnc_dump };
                    };
                    _is
                }
            } > -1
        };

        // A strike on a building that players were asked to mark: the aircraft is not shown its targets until one of them
        // is marked, so it circles without attacking. Only while a player of its own side is within 2 km of a target,
        // since nobody further off can mark it. The wait ends, and it attacks, as soon as there is a mark, after _limit
        // seconds, when nobody is near any more, or when the aircraft is shot at or runs low on fuel. A mark that goes
        // off for 8 s before anything was dropped starts the rest of the wait again. Orders home end it without an attack.
        // A building nobody has marked isn't attacked while friendly troops, players or civilians are near it: the aircraft
        // holds its fire until they are gone, before the attack and during it.
        private _fnc_waitForMark = {
            params ["_o", "_g", "_targets", "_limit", "_fnc_lase"];
            private _token = str [time, random 1];
            _g setVariable ["ALiVE_mil_ato_waiting", _token, false];
            _g setVariable ["ALiVE_mil_ato_houseSaid", nil, false];
            [nil, "holdFire", [_g, true]] call ALIVE_fnc_ATOEffect;
            _o setVariable ["ALiVE_mil_ato_shotAt", nil, false];
            _o setVariable ["ALiVE_mil_ato_dropped", nil, false];
            private _ehs = [
                ["Hit", _o addEventHandler ["Hit", { (_this select 0) setVariable ["ALiVE_mil_ato_shotAt", true, false] }]],
                ["IncomingMissile", _o addEventHandler ["IncomingMissile", { (_this select 0) setVariable ["ALiVE_mil_ato_shotAt", true, false] }]],
                ["Fired", _o addEventHandler ["Fired", {
                    params ["_o", "", "", "", "_ammo", "", "_round"];
                    // a bomb that was put back (_fnc_guardBombs) wasn't dropped
                    if ((_o getVariable ["ALiVE_mil_ato_blocked", objNull]) isEqualTo _round) exitWith {};
                    if ((["BombCore", "MissileCore", "RocketCore"] findIf { _ammo isKindOf [_x, configFile >> "CfgAmmo"] }) > -1) then { _o setVariable ["ALiVE_mil_ato_dropped", true, false] };
                }]]
            ];
            [{
                params ["_a", "_handle"];
                _a params ["_o", "_g", "_targets", "_until", "_fnc_lase", "_token", "_ehs", "_side", "_phase", "_seenAt"];
                private _live = _targets select { !isNull _x && {alive _x} };
                private _fnc_end = {
                    if (!isNull _o) then { { _o removeEventHandler _x } forEach _ehs };
                    if (!isNull _g && {(_g getVariable ["ALiVE_mil_ato_waiting", ""]) isEqualTo _token}) then { _g setVariable ["ALiVE_mil_ato_waiting", nil, false];
                        // with its buildings down it keeps holding its fire until it is sent home (releaseTargets)
                        if (_live isNotEqualTo []) then { [nil, "holdFire", [_g, false]] call ALIVE_fnc_ATOEffect } };
                    [_handle] call CBA_fnc_removePerFrameHandler;
                };
                if (isNull _o || {!alive _o} || {isNull _g} || {!local _o} || {(group driver _o) isNotEqualTo _g} || {_live isEqualTo []}
                    || {(_g getVariable ["ALiVE_mil_ato_waiting", ""]) isNotEqualTo _token}) exitWith { call _fnc_end };
                private _marked = _live findIf { _x isKindOf "House" && {!isNull ([nil, "playerMark", [_x, _side]] call ALIVE_fnc_ATOEffect)} };
                if (_marked >= 0) then { _a set [9, time] };
                // smoke ends the wait too, but the attack is then flown as on a building nobody marked: fire is held while friends are near
                private _smoked = if (_marked < 0) then { _live find ([nil, "smokedBuilding", [_live, _side]] call ALIVE_fnc_ATOEffect) } else { -1 };
                private _why = switch (true) do {
                    case (_marked >= 0): { "a player has marked it" };
                    case (_smoked >= 0): { "a player has marked it with smoke" };
                    case (time >= _until): { "nobody marked it in time" };
                    case (_o getVariable ["ALiVE_mil_ato_shotAt", false]): { "it is being shot at" };
                    case (fuel _o < 0.3): { "it is low on fuel" };
                    case (((allPlayers - entities "HeadlessClient_F") findIf {
                        private _p = _x;
                        alive _p && {side group _p isEqualTo _side} && {(_live findIf { (_x distance2D _p) < 2000 }) >= 0}
                    }) < 0): { "no player is near enough to mark it" };
                    default { "" };
                };
                if (_phase == 0) then {
                    if (_why isEqualTo "") exitWith {};
                    if (_marked < 0 && {[nil, "houseBlocked", [_live, _side, _g getVariable "ALiVE_mil_ato_civClear"]] call ALIVE_fnc_ATOEffect}) exitWith {
                        // read by the task, which tells the players why nothing is dropped (fnc_taskLaze)
                        // with its own civilian distance, as another commander's strike may have the task for this building
                        {
                            _x setVariable ["ALiVE_mil_ato_heldAt", time, false];
                            _x setVariable ["ALiVE_mil_ato_heldCivClear", _g getVariable "ALiVE_mil_ato_civClear", false];
                        } forEach _live;
                        if (isNil { _g getVariable "ALiVE_mil_ato_houseSaid" }) then {
                            _g setVariable ["ALiVE_mil_ato_houseSaid", true, false];
                            private _safe = missionNamespace getVariable ["ALiVE_ATO_laserSafeDistance", 150];
                            ([nil, "houseBlockers", [_live, _side, _g getVariable "ALiVE_mil_ato_civClear"]] call ALIVE_fnc_ATOEffect) params ["_friends", "_civilians"];
                            ["ALIVE_fnc_ATOEffect - %1 holds its fire at %2: friendly troops or players within %3 m %4, civilians within %5 m %6", typeOf _o, (getModelInfo (_live select 0)) select 0,
                                _safe, _friends, _g getVariable ["ALiVE_mil_ato_civClear", _safe], _civilians] call ALiVE_fnc_dump;
                        };
                    };
                    ["ALIVE_fnc_ATOEffect - %1 attacks %2 after waiting %3 s for a mark: %4", typeOf _o, typeOf (_live select (_marked max _smoked max 0)), round (time - (_a select 10)), _why] call ALiVE_fnc_dump;
                    [nil, "holdFire", [_g, false]] call ALIVE_fnc_ATOEffect;
                    // the marked building is named last, as that is the one the crew goes for
                    private _order = if (_marked max _smoked < 0) then { _live } else { private _m = _live select (_marked max _smoked); (_live - [_m]) + [_m] };
                    // circling uses up its attack order after a minute or two, and without one it never goes in: start it again
                    private _sad = (waypoints _g) findIf { waypointType _x isEqualTo "SAD" };
                    if (_sad >= 0 && {currentWaypoint _g > _sad}) then { _g setCurrentWaypoint [_g, _sad] };
                    { _g reveal [_x, 4]; (units _g) doTarget _x } forEach _order;
                    _g setVariable ["ALiVE_mil_ato_revealed", _order, false];
                    [_o, _g] call _fnc_lase;
                    _a set [8, [1, 2] select (_marked < 0)];
                } else {
                    // attacking a building nobody marked: back to holding fire when somebody comes near it
                    if (_phase == 2) exitWith {
                        if (_marked >= 0) exitWith { _a set [8, 1] };
                        if !([nil, "houseBlocked", [_live, _side, _g getVariable "ALiVE_mil_ato_civClear"]] call ALIVE_fnc_ATOEffect) exitWith {};
                        { private _t = _x; { _x forgetTarget _t } forEach units _g } forEach _live;
                        (units _g) doTarget objNull;
                        [nil, "holdFire", [_g, true]] call ALIVE_fnc_ATOEffect;
                        _g setVariable ["ALiVE_mil_ato_revealed", nil, false];
                        _a set [8, 0];
                    };
                    // attacking on a mark. Once that has gone out it is a building nobody marked again (2 above) when something has
                    // been dropped, somebody is near it or there is no more waiting for a mark
                    if (_marked >= 0) exitWith {};
                    if (_o getVariable ["ALiVE_mil_ato_dropped", false] || {[nil, "houseBlocked", [_live, _side, _g getVariable "ALiVE_mil_ato_civClear"]] call ALIVE_fnc_ATOEffect}) exitWith { _a set [8, 2] };
                    if (time - _seenAt < 8) exitWith {};
                    if (_why isNotEqualTo "") exitWith { _a set [8, 2] };
                    ["ALIVE_fnc_ATOEffect - %1 lost the mark before dropping anything and waits again, %2 s left", typeOf _o, round (_until - time)] call ALiVE_fnc_dump;
                    { private _t = _x; { _x forgetTarget _t } forEach units _g } forEach _live;
                    (units _g) doTarget objNull;
                    [nil, "holdFire", [_g, true]] call ALIVE_fnc_ATOEffect;
                    _g setVariable ["ALiVE_mil_ato_revealed", nil, false];
                    _a set [8, 0];
                };
            }, 0.5, [_o, _g, _targets, time + _limit, _fnc_lase, _token, _ehs, side _g, 0, -1, time]] call CBA_fnc_addPerFrameHandler;
        };

        // What an aircraft that has been told to land is actually doing, for the
        // log. An RHS Apache on LAN hovered over its stand until the five minute
        // landing deadline put it down, in two runs (36 m up the time the height
        // was recorded), and the log could not say why: nothing on the landing
        // path wrote anything down. On the test server the same airframe lands in
        // about a minute with RHS alone and with every other mod that LAN run had,
        // and a vanilla attack helicopter does with soldiers or a truck beside the
        // pad, so what stops it is something only a real mission has. This names
        // the command in force, the crew's mood, what is broken, and what the
        // crew knows about. A hit point the airframe does not have reads -1.
        private _fnc_landingState = {
            params ["_o", "_padPos"];
            private _d = driver _o;
            private _g = group _d;
            private _fnc_hit = {
                private _v = _o getHitPointDamage _this;
                if (isNil "_v") then { -1 } else { _v }
            };
            format ["%1 m up, %2 m from the pad, %3 km/h, climbing %4 m/s, command '%5', %6 %7, %8 waypoints, engine %9, fuel %10, damage %11 (main rotor %12, tail rotor %13, engine %14, can move %15), local %16, %17 enemies known, Drongo '%18', spin %19 rad/s",
                round ((getPosATL _o) select 2), round (_o distance2D _padPos), round (speed _o), ((velocity _o) select 2) toFixed 1,
                if (isNull _d) then {"no pilot"} else {currentCommand _d},
                if (isNull _d) then {"-"} else {behaviour _d},
                if (isNull _g) then {"-"} else {combatMode _g},
                if (isNull _g) then {0} else {count (waypoints _g)},
                isEngineOn _o, (fuel _o) toFixed 2, (damage _o) toFixed 2,
                ("HitHRotor" call _fnc_hit) toFixed 2, ("HitVRotor" call _fnc_hit) toFixed 2, ("HitEngine" call _fnc_hit) toFixed 2,
                canMove _o, local _o,
                if (isNull _d) then {0} else {count (_d targets [true, 2000])},
                _o getVariable ["daoAction", "-"],
                // How fast it is turning over. A Blackfish put down from banked
                // flight on LAN was destroyed ten seconds later with nothing in
                // the log to say it had been thrown; spin is the first sign.
                (vectorMagnitude (angularVelocity _o)) toFixed 2]
        };

        // A crew told to come home and land: no targeting, no evasion, no
        // running away. Applied again on every tick of an approach, because
        // the engine turns evasion back on by itself; logistics does the same
        // to its helicopters for the same reason.
        private _fnc_quiesce = {
            params ["_g"];
            if (isNull _g) exitWith {};
            _g setBehaviour "CARELESS";
            _g allowFleeing 0;
            _g setCombatMode "BLUE";
            {
                _x disableAI "AUTOTARGET";
                _x disableAI "TARGET";
                _x setSkill ["courage", 1];
            } forEach (units _g);
        };

        // The other way, for a crew already aboard that is given a new sortie:
        // ready to fight and its targeting back. A landing crew is calmed on
        // the way in, and the same men can be kept for the next sortie.
        // Courage and fleeing stay as the calming left them, which is what a
        // combat crew keeps anyway.
        private _fnc_unquiesce = {
            params ["_g"];
            if (isNull _g) exitWith {};
            _g setBehaviour "AWARE";
            _g setVariable ["ALiVE_mil_ato_calmHome", nil, false];
            _g setVariable ["ALiVE_mil_ato_heldFire", nil, false];
            _g setCombatMode "YELLOW";
            {
                _x enableAI "AUTOTARGET";
                _x enableAI "TARGET";
            } forEach (units _g);
        };

        // Said once per approach, two minutes after the aircraft was first
        // told to land, counted from the first approach tick rather than from
        // the moment it was over its pad: the Apaches that circled on LAN
        // never got over it, so a clock started there never started. Healthy
        // landings from 2 km are down in 75 to 90 s, so a minute would speak
        // for a good one.
        private _fnc_stallSay = {
            params ["_g", "_o", "_stand", "_tail", "_step"];
            private _since = _g getVariable ["ALiVE_mil_ato_landingSince", -1];
            if (_since >= 0 && {(time - _since) >= 120} && {((getPosATL _o) select 2) > 5}
                && {!(_g getVariable ["ALiVE_mil_ato_landingStallSaid", false])}) then {
                _g setVariable ["ALiVE_mil_ato_landingStallSaid", true, false];
                ["ALIVE_fnc_ATOEffect - %1 (%2) told to land %3 s ago and not down: %4; last step '%5'",
                    typeOf _o, _tail, round (time - _since), [_o, _stand] call _fnc_landingState, _step] call ALiVE_fnc_dump;
            };
        };

        // Seventy metres off to one side of a heading, the side further from the
        // runway first, on a spot that has been looked at: not in the sea, not
        // on or beside the runway, and for anything bigger than a man a spot it
        // fits with no building standing on it. [] when neither side has one,
        // and then nothing is moved.
        //
        // It used to fall back to the raw point when no spot was found. On LAN a
        // supply truck put aside that way landed in a building and was destroyed
        // seventeen seconds later; the apron beside that taxiway is lined with
        // tent hangars, whose open insides pass the empty-spot search.
        private _fnc_aside = {
            params ["_u", "_heading", "_cl"];
            private _a = _u getPos [70, _heading + 90];
            private _b = _u getPos [70, _heading - 90];
            private _sides = if ((([_a, _cl] call _fnc_offRunway) select 0) >= (([_b, _cl] call _fnc_offRunway) select 0)) then { [_a, _b] } else { [_b, _a] };
            private _isMan = _u isKindOf "CAManBase";
            private _reach = 2;
            if (!_isMan) then {
                (boundingBoxReal _u) params ["_lo", "_hi"];
                _reach = (((abs ((_hi select 0) - (_lo select 0))) max (abs ((_hi select 1) - (_lo select 1)))) / 2) + 2;
            };
            private _to = [];
            {
                if (count _to < 2) then {
                    private _p = _x;
                    if (!_isMan) then { _p = _p findEmptyPosition [0, 60, typeOf _u] };
                    if (count _p > 1) then {
                        _p = [_p select 0, _p select 1, 0];
                        // Nothing overhead at its middle or its four corners,
                        // which is what finds the inside of a hangar, and no
                        // building standing within its reach.
                        private _roofed = false;
                        {
                            if (!_roofed) then {
                                private _q = _p getPos [_x select 0, _x select 1];
                                private _hits = lineIntersectsSurfaces [AGLToASL [_q select 0, _q select 1, 30], AGLToASL [_q select 0, _q select 1, 0.5], _u, objNull, true, 1, "GEOM", "NONE"];
                                if (count _hits > 0 && {!isNull ((_hits select 0) select 2)}) then { _roofed = true };
                            };
                        } forEach [[0, 0], [_reach, 45], [_reach, 135], [_reach, 225], [_reach, 315]];
                        private _clear = !_roofed
                            && {!(surfaceIsWater _p)}
                            && {(([_p, _cl] call _fnc_offRunway) select 0) > 40}
                            && {(nearestObjects [_p, ["House", "Building"], _reach]) isEqualTo []}
                            // And not where an aircraft's own stand check
                            // would find it. The roof test above passes through
                            // a jet held out of sight on its stand, which has no
                            // ray geometry, so without this a car moved off a
                            // taxi route could be parked on a sleeping jet; and
                            // one left inside that check refuses the jet's wake
                            // and moves it to another stand. The reach is the
                            // surface's: half the aircraft's longer side plus
                            // four metres, never under twelve.
                            && {((nearestObjects [_p, ["Air"], 45]) findIf {
                                private _bbA = [typeOf _x] call ALiVE_fnc_getVehicleBoundingBox;
                                private _reachA = 12;
                                if (count _bbA > 1) then { _reachA = ((((_bbA select 0) max (_bbA select 1)) / 2) + 4) max 12 };
                                (_x distance2D _p) < _reachA
                            }) == -1};
                        if (_clear) then { _to = _p };
                    };
                };
            } forEach _sides;
            _to
        };

        switch (_effect) do {

            // ---- engine ---------------------------------------------------
            case "engineOn": {
                if (isEngineOn _obj) then { _matched = true } else { _obj engineOn true };
            };
            case "engineOff": {
                // Never in the air, whoever asks. A gunship that lifted off on its
                // own while it waited for the runway was parked at 199 m, and
                // parking switches the engine off. A stopped engine at height is
                // a crash.
                if (([_obj, _home] call _fnc_up) > 5) exitWith { _status = "refused"; _detail = "in the air" };
                if (!isEngineOn _obj) then { _matched = true } else { _obj engineOn false };
            };

            // ---- ownership ------------------------------------------------
            // Only ever moved to the server, and only when empty: taking a hull
            // with somebody in it away from the machine they are on is not a
            // thing to do to a person.
            case "takeOwnership": {
                if (local _obj) then {
                    _matched = true;
                } else {
                    if (count (crew _obj) > 0) then {
                        _status = "refused"; _detail = "crew aboard";
                    } else {
                        _obj setOwner 2;
                    };
                };
            };

            // ---- crew ------------------------------------------------------
            case "mintCrew": {
                // Counted, so a stand-down held back by a hold (below) can tell
                // that the men aboard have been claimed for new work since.
                _obj setVariable ["ALiVE_mil_ato_crewClaims", (_obj getVariable ["ALiVE_mil_ato_crewClaims", 0]) + 1, false];
                if (count (crew _obj) > 0) then {
                    _matched = true;
                    [group ((crew _obj) select 0)] call _fnc_unquiesce;
                } else {
                    [_obj] call _fnc_keepOffAirOps;
                    private _grp = createVehicleCrew _obj;
                    if (isNull _grp) then {
                        _status = "refused"; _detail = "crew could not be created";
                    } else {
                        [_obj, _grp] call _fnc_keepOffAirOps;
                        // Marked so nothing else adopts them, and so they are
                        // recognisable as ours when they are stood down.
                        { _x setVariable ["ALiVE_mil_ato_crew", true, true] } forEach (units _grp);
                        _detail = str (count (units _grp));
                        // Aircraft have been turning up with an empty cockpit,
                        // which stops any order reaching them: issueOrders and
                        // landAtPad both refuse with "no group", and one
                        // helicopter finished a patrol and then hung over the
                        // airfield because it could not be told to land. Nothing
                        // in here recorded a crew being built or taken away, so
                        // the sequence could never be read off a log. Both ends
                        // say so now.
                        ["ALIVE_fnc_ATOEffect - crew of %1 built for %2 (%3)",
                            count (units _grp), typeOf _obj,
                            _obj getVariable ["ALiVE_mil_ato_tail", "no tail"]] call ALiVE_fnc_dump;
                    };
                };
            };

            case "mintDroneCrew": {
                _obj setVariable ["ALiVE_mil_ato_crewClaims", (_obj getVariable ["ALiVE_mil_ato_crewClaims", 0]) + 1, false];
                if (count (crew _obj) > 0) then {
                    _matched = true;
                    [group ((crew _obj) select 0)] call _fnc_unquiesce;
                } else {
                    [_obj] call _fnc_keepOffAirOps;
                    [_obj, createVehicleCrew _obj] call _fnc_keepOffAirOps;
                    // A drone flown by nobody is still meant to be operable from
                    // a terminal, so the crew must not be treated as pilots.
                    { _x setVariable ["ALiVE_mil_ato_crew", true, true] } forEach (crew _obj);
                };
            };

            case "recrewInPlace": {
                if (({alive _x} count (crew _obj)) > 0) then {
                    _matched = true;
                } else {
                    // The dead have to be taken out of the seats first. Crew
                    // creation only fills seats it finds EMPTY, and a body still
                    // occupies one, so an aircraft whose pilot was killed would
                    // be handed no replacement at all and fly on with nobody in
                    // it. The table leaves an aircraft whose crew was killed to
                    // come down, and asks for this only if it is still in the
                    // air once its time to come down has run out.
                    { deleteVehicle _x } forEach (crew _obj);
                    [_obj] call _fnc_keepOffAirOps;
                    [_obj, createVehicleCrew _obj] call _fnc_keepOffAirOps;
                    { _x setVariable ["ALiVE_mil_ato_crew", true, true] } forEach (crew _obj);
                    _detail = "recrewed";
                };
            };

            case "seatCrew": {
                _matched = ({alive _x} count (crew _obj)) > 0;
            };

            case "standDownCrew": {
                private _ours = (crew _obj) select { _x getVariable ["ALiVE_mil_ato_crew", false] };
                private _tailNow = _obj getVariable ["ALiVE_mil_ato_tail", "no tail"];
                // Only the men named, when a caller names them: the deferred
                // stand-down below comes back for the crew it kept aboard, and a
                // crew seated for the next sortie in the meantime is not theirs.
                private _only = (_extra param [0, [], [[]]]) select { _x isEqualType objNull };
                if (count _only > 0) then { _ours = _ours select { _x in _only } };
                // Nor a crew claimed for a new sortie since the deferred stand-down
                // looked: it passes the count it saw, compared here, right before
                // anyone is moved, so a roster tick cannot claim them in between.
                private _claimsSeen = _extra param [1, -1];
                if ((_claimsSeen isEqualType 0) && {_claimsSeen >= 0}
                    && {(_obj getVariable ["ALiVE_mil_ato_crewClaims", 0]) != _claimsSeen}) exitWith {
                    _matched = true;
                    _detail = "claimed for a new sortie";
                };
                // Not beside a hull that is still being held down after being put
                // down from the air. On LAN the four crew of a Blackfish put down
                // from flight were let out beside it and died when it was thrown
                // and destroyed ten seconds later. They stay aboard, with its
                // damage off and its tank held empty, and these same men are
                // stood down once the hold has ended.
                // Asked before the height, because a held hull can be thrown
                // well up while it settles, and refused as in the air here the
                // crew would never be asked for again.
                private _settling = _obj getVariable ["ALiVE_mil_ato_settlingUntil", -1];
                if (count _ours > 0 && {_settling isEqualType 0} && {time < _settling}) exitWith {
                    [_logic, _obj, _home, +_ours, _obj getVariable ["ALiVE_mil_ato_crewClaims", 0]] spawn {
                        params ["_l", "_v", "_h", "_men", "_claims"];
                        // The stamp is cleared when the hold ends, and a cleared
                        // stamp reads as zero, which has always passed.
                        waitUntil {
                            sleep 0.5;
                            isNull _v || {!alive _v}
                                || {time >= (_v getVariable ["ALiVE_mil_ato_settlingUntil", 0])}
                        };
                        if (isNull _v || {!alive _v}) exitWith {};
                        // The tank comes back as the hold ends, so a sortie can be
                        // given to the aircraft in the moment before this wakes,
                        // and it keeps the men already aboard as its crew. Those
                        // are left where they are.
                        if ((_v getVariable ["ALiVE_mil_ato_crewClaims", 0]) != _claims) exitWith {
                            ["ALIVE_fnc_ATOEffect - held crew of %1 kept aboard: crewed for a new sortie as its hold ended", typeOf _v] call ALiVE_fnc_dump;
                        };
                        private _aboard = _men select { !isNull _x && {alive _x} && {(objectParent _x) isEqualTo _v} };
                        if (count _aboard == 0) exitWith {};
                        // Asked again while the hull still reads as up, which it
                        // can after the hold lets it go: every 15 s for up to ten
                        // minutes, while the aircraft is there, because nothing
                        // else asks again once it is parked. Any other refusal is
                        // said and left.
                        private _tAsk = time;
                        private _asked = false;
                        while { !_asked && {alive _v} && {(time - _tAsk) < 600} } do {
                            private _r = [_l, "apply", ["standDownCrew", _v, _h, [_aboard, _claims]]] call ALIVE_fnc_ATOEffect;
                            private _why = _r param [2, ""];
                            if ((_r param [0, ""]) isEqualTo "ok") then {
                                _asked = true;
                            } else {
                                if !(_why isEqualTo "in the air") then {
                                    _asked = true;
                                    ["ALIVE_fnc_ATOEffect - held crew of %1 not stood down: %2", typeOf _v, _why] call ALiVE_fnc_dump;
                                } else {
                                    sleep 15;
                                };
                            };
                        };
                        if (!_asked && {alive _v}) then {
                            ["ALIVE_fnc_ATOEffect - held crew of %1 not stood down: still in the air ten minutes after its hold ended", typeOf _v] call ALiVE_fnc_dump;
                        };
                    };
                    _detail = "deferred until the hull has settled";
                };
                // Never in the air, whoever asks: the crew is the pilot.
                if (([_obj, _home] call _fnc_up) > 5) exitWith { _status = "refused"; _detail = "in the air" };
                if (count _ours == 0) then {
                    _matched = true;
                } else {
                    // Deleted from the aircraft, whoever is watching.
                    //
                    // With a player or a Zeus camera within 300 m they used to be
                    // let out to walk to a building and be deleted later, on the
                    // grounds that men vanishing in front of somebody is worse
                    // than a few extra men standing about. The walk-off cost more
                    // than it bought. A gunship parked that way was 62 m up again
                    // 55 seconds later with one of the men it had let out as its
                    // pilot, and the timer that came back for them deleted the four
                    // men of a gunship while it was flying: it crashed seven
                    // seconds later. Men leaving a parked aircraft from inside its
                    // cockpit are hard to see.
                    private _groupsOut = [];
                    { _groupsOut pushBackUnique (group _x) } forEach _ours;
                    { deleteVehicle _x } forEach _ours;
                    // And the engine switched off once they are out of it. Parking
                    // switches it off before the crew goes, and a pilot still in
                    // his seat starts it again (see holdOnStand), so with the men
                    // deleted after that nobody was left to stop it: on LAN an
                    // Apache sat on its pad with its engine running and nobody in
                    // it. Never with a player aboard, and set where the hull lives.
                    private _fnc_engineStop = {
                        params ["_v"];
                        if (isNull _v || {!alive _v} || {!isEngineOn _v}) exitWith {};
                        if (({isPlayer _x} count (crew _v)) > 0) exitWith {};
                        if (local _v) then { _v engineOn false } else { [_v, false] remoteExec ["engineOn", _v] };
                    };
                    [_obj] call _fnc_engineStop;
                    // Their group goes too once it is empty. Every sortie is crewed
                    // with a new group, and one left behind counts against the
                    // side's group limit for the rest of the mission. Looked at a
                    // second later, once the men are gone, and the engine with it:
                    // a man deleted this frame can still count as aboard.
                    [_groupsOut, _obj, _fnc_engineStop] spawn {
                        params ["_groups", "_v", "_fnc_engineStop"];
                        sleep 1;
                        { if (!isNull _x && {(count (units _x)) == 0}) then { _x call ALiVE_fnc_DeleteGroupRemote } } forEach _groups;
                        if (!isNull _v && {({alive _x} count (crew _v)) == 0}) then { [_v] call _fnc_engineStop };
                    };
                    ["ALIVE_fnc_ATOEffect - crew of %1 deleted from %2 (%3)",
                        count _ours, typeOf _obj, _tailNow] call ALiVE_fnc_dump;
                    _detail = "deleted";
                };
            };

            // ---- holding a crewed aircraft on its stand ------------------------
            // A plane given its crew starts its engine within a second and rolls
            // on idle thrust, about fourteen metres at up to nine kilometres an
            // hour, orders or none. In a tent hangar that puts its nose through
            // the door while it waits for the runway, and a gunship waiting the
            // same way lifted off altogether. Measured in one hangar bay, a minute
            // each: switching the pilot's movement off still rolled it 13.7 m;
            // switching the engine off as well still rolled it 13.8 m, because
            // the pilot starts it again; an empty tank held it at 0 m with the
            // engine never starting. So the tank is emptied before the crew is
            // made, and what was in it is kept on the hull and given back when
            // the wait ends, whichever way it ends. Given back and launched, the
            // same jet was fifty metres up 101 seconds later.
            //
            // Nothing here is saved: a restored aircraft is a fresh hull with a
            // full tank, so a hold cannot outlive a save.
            case "holdOnStand": {
                // A new launch: the time the last one began waiting for its taxi
                // route is not this one's.
                _obj setVariable ["ALiVE_mil_ato_taxiRefusedAt", nil, false];
                // A hull still held down after it was put down from the air may
                // be bouncing, and that hold already keeps its tank empty, so it
                // is not refused as being in the air. The fuel that hold keeps
                // is counted here too, because the tank reads empty while it runs.
                private _settlingH = _obj getVariable ["ALiVE_mil_ato_settlingUntil", -1];
                private _heldDown = (_settlingH isEqualType 0) && {time < _settlingH};
                if (!_heldDown && {([_obj, _home] call _fnc_up) > 5}) exitWith { _status = "refused"; _detail = "in the air" };
                private _kept = _obj getVariable ["ALiVE_mil_ato_heldFuel", -1];
                if (_kept isEqualType 0 && {_kept >= 0}) exitWith { _matched = true; _detail = "already held" };
                private _tank = fuel _obj;
                private _settleKept = _obj getVariable ["ALiVE_mil_ato_settleFuel", -1];
                if (_settleKept isEqualType 0 && {_settleKept >= 0}) then { _tank = _tank max _settleKept };
                _obj setVariable ["ALiVE_mil_ato_heldFuel", _tank, true];
                _obj engineOn false;
                _obj setFuel 0;
                // And its crew kept aboard: a crew gets out of an aircraft that
                // cannot move, and an empty tank makes one. Measured on a
                // Blackfish, whose gunners were out 3.5 s after its tank emptied.
                _obj allowCrewInImmobile true;
                _detail = "held";
            };

            // Given back on every way out of the wait. The hull may be on another
            // machine by then, a player's for one, and a tank set from here would
            // simply not change, so it is set where the hull lives. So is the
            // crew's leave to get out again, unless the hull is still held down
            // after a put-down from the air, which keeps its crew aboard as well.
            case "releaseHold": {
                private _kept = _obj getVariable ["ALiVE_mil_ato_heldFuel", -1];
                if (!(_kept isEqualType 0) || {_kept < 0}) exitWith { _matched = true; _detail = "not held" };
                private _settlingR = _obj getVariable ["ALiVE_mil_ato_settlingUntil", -1];
                private _stayR = (_settlingR isEqualType 0) && {time < _settlingR};
                if (local _obj) then {
                    _obj setFuel _kept;
                    _obj allowCrewInImmobile _stayR;
                } else {
                    [_obj, _kept] remoteExec ["setFuel", _obj];
                    [_obj, _stayR] remoteExec ["allowCrewInImmobile", _obj];
                };
                _obj setVariable ["ALiVE_mil_ato_heldFuel", nil, true];
                _detail = format ["fuel back to %1", _kept toFixed 2];
            };

            // ---- orders ------------------------------------------------------
            // Orders arrive already resolved to places: [[type, position], ...].
            // Turning a name like "go to the target" into a position needs to
            // know what the sortie is, and that is not this piece's business.
            case "issueOrders": {
                private _chain = _extra param [0, []];
                private _airborne = ([_obj, _home] call _fnc_up) > 50;

                if (count _chain == 0) exitWith { _status = "refused"; _detail = "empty chain" };

                // An order list for an aircraft in the air that does not end in
                // a hold is an aircraft that runs out of things to do, and that
                // was four seconds from the ground.
                //
                // Landing is the exception, and the only one: an approach is
                // MEANT to end, because the aircraft finishes it on the ground.
                // Requiring a hold there refused every approach the moment one
                // was ordered, and the aircraft circled with nothing accepted.
                private _lastType = (_chain select (count _chain - 1)) param [0, ""];
                if (_airborne && {!(_lastType in ["LOITER","GETOUT"])}) exitWith {
                    ["ALIVE_fnc_ATOEffect - orders refused for %1: an airborne chain must end in a hold", typeOf _obj] call ALiVE_fnc_dump;
                    _status = "refused"; _detail = "no terminal hold";
                };

                private _grp = group (driver _obj);
                if (isNull _grp) exitWith { _status = "refused"; _detail = "no group" };

                // before anything below leaves early: these run with every tick's orders
                if (_obj isKindOf "Plane") then {
                    private _state = _extra param [2, ""];
                    [_obj, _extra param [1, ""]] call _fnc_radar;
                    if (_state in ["RTB", "LANDING"] || {!(_state in ["LAUNCHING", "ENROUTE", "ON_STATION"]) && {!isTouchingGround _obj}}) then {
                        // a hold already on stays on until it is down: a crew still set on a laser let a bomb go a second after
                        // it was sent home, and a jet can be booked as parked while it is still in the air
                        if ((_obj getVariable ["ALiVE_mil_ato_bombGuard", -1]) >= 0) then { _obj setVariable ["ALiVE_mil_ato_bombGuardUntil", time + 1800, false] };
                    } else {
                        [_obj, (_extra param [1, ""]) in ["Strike", "CAS", "CAP", "DCA"] && {_state in ["LAUNCHING", "ENROUTE", "ON_STATION"]}] call _fnc_guardBombs;
                    };
                };

                // A plane sent home from a fight stayed in COMBAT, turned back to its target and circled 20 to 30 km from
                // home. Calmed as for a landing it turns for home within 20 s and still defends itself against missiles.
                // With every tick's orders, as the engine turns the fight back on by itself. A new sortie ends the calm.
                if (_obj isKindOf "Plane") then {
                    private _state = _extra param [2, ""];
                    private _calm = _state isEqualTo "RTB";
                    // The same for a fighter on patrol with no enemy aircraft to fight: free to choose, it left its patrol
                    // and flew 8 to 9 km to an anti-air gun, which shot it down. Ready to fight again as soon as an enemy
                    // plane is in the air within 12 km, as far as its radar is used (_fnc_radar), or a helicopter within
                    // 8 km, as far as a patrol is told about one. It defends itself against missiles either way.
                    if (!_calm && {(_extra param [1, ""]) in ["CAP", "DCA"]} && {_state in ["ENROUTE", "ON_STATION"]}) then {
                        private _ourSide = side _grp;
                        // the list _fnc_radar keeps, if it is fresh
                        (missionNamespace getVariable ["ALiVE_ATO_inTheAir", [-1, []]]) params ["_at", "_air"];
                        if (_at < 0 || {abs (time - _at) > 2}) then {
                            _air = (entities [["Air"], ["ParachuteBase"], false, true]) select { !isTouchingGround _x && {((getPos _x) select 2) > 20} };
                        };
                        _calm = (_air findIf {
                            !isNull _x && {alive _x} && {(_ourSide getFriend side _x) < 0.6}
                            && {(_x distance2D _obj) < ([8000, 12000] select (_x isKindOf "Plane"))}
                        }) < 0;
                    };
                    if (_calm) then {
                        [_grp] call _fnc_quiesce;
                        _grp setVariable ["ALiVE_mil_ato_calmHome", true, false];
                    } else {
                        if (_state in ["LAUNCHING", "ENROUTE", "ON_STATION"] && {_grp getVariable ["ALiVE_mil_ato_calmHome", false]}) then { [_grp] call _fnc_unquiesce };
                    };
                };

                // A gunship (ALiVE_gunshipTypes) sent on CAS flies out at its orbit's height, calm, its pilot after no
                // target: free to pick one, it went down to 7 m on the way instead of climbing. Its guns are aimed for
                // it once it is on its orbit, so its pilot stays off targets there too.
                private _gunship = if (!isNil "ALiVE_fnc_gunshipStation" && {(_extra param [1, ""]) isEqualTo "CAS"} && {(_extra param [2, ""]) in ["ENROUTE","ON_STATION"]}) then { [_obj] call ALiVE_fnc_gunshipStation } else { [] };
                if !((_gunship param [3, false]) isEqualTo true) then { _gunship = [] }; // only a type whose side guns have been tested
                if (_gunship isNotEqualTo []) then {
                    private _out = (_extra param [2, ""]) isEqualTo "ENROUTE";
                    if (((behaviour (driver _obj)) isEqualTo "CARELESS") isNotEqualTo _out) then {
                        _grp setBehaviour (["AWARE", "CARELESS"] select _out);
                        _grp setCombatMode (["YELLOW", "BLUE"] select _out);
                    };
                    { (driver _obj) disableAI _x } forEach ["TARGET", "AUTOTARGET"];
                    if (_out) then { (driver _obj) doWatch objNull; (driver _obj) doTarget objNull };
                };

                // Already flying exactly this? Leave it alone. Re-issuing the
                // same chain every tick restarts the aircraft's plan each time.
                private _signature = str _chain;
                if ((_grp getVariable ["ALiVE_mil_ato_orders", ""]) isEqualTo _signature) exitWith {
                    _matched = true; _detail = "unchanged";
                };

                // A fighter going to or on a patrol (CAP, DCA) flies at a set height: given none, it climbed on its
                // loiter to whatever the engine and any flight mod chose, as high as ten kilometres, where it never
                // saw the enemy aircraft it was there for (A. Ares on Discord, 17 Oct). ALiVE_ATO_patrolHeight, 1500 m.
                // The height stays on the hull, so once the patrol is over it's set back to a plain cruise height
                // (300 m) for whatever it flies next; the landing code takes it lower near the field.
                // A recce over a ground commander's objective likewise: given no height it circled some 50 m over
                // it in plain view (#1231). ALiVE_ATO_recceHeight, 800 m for a plane, 300 m for a helicopter, on
                // a tighter circle so the objective stays in sight.
                private _patrolHeight = -1;
                private _loiterRadius = 2500;
                private _isRecce = (_extra param [1, ""]) == "Recce" && {(_extra param [2, ""]) in ["ENROUTE","ON_STATION"]} && {_obj isKindOf "Air"};
                if (_isRecce || {_gunship isNotEqualTo []} || {_obj isKindOf "Plane" && {(_extra param [1, ""]) in ["CAP","DCA"]} && {(_extra param [2, ""]) in ["ENROUTE","ON_STATION"]}}) then {
                    _patrolHeight = switch (true) do {
                        case (_gunship isNotEqualTo []): {
                            _loiterRadius = _gunship select 1;
                            _gunship select 0
                        };
                        case (_isRecce): {
                            _loiterRadius = [1000, 400] select (_obj isKindOf "Helicopter");
                            [missionNamespace getVariable ["ALiVE_ATO_recceHeight", 800], 300] select (_obj isKindOf "Helicopter")
                        };
                        default { missionNamespace getVariable ["ALiVE_ATO_patrolHeight", 1500] };
                    };
                    _obj flyInHeight _patrolHeight;
                    _obj setVariable ["ALiVE_mil_ato_patrolHeight", true];
                } else {
                    if (_obj getVariable ["ALiVE_mil_ato_patrolHeight", false]) then {
                        _obj flyInHeight 300;
                        _obj setVariable ["ALiVE_mil_ato_patrolHeight", nil];
                    };
                };

                // The side's no-fly zones, its air commanders' Airspace Blacklists (published by ATOBase). A point of
                // the orders inside one is moved out past its edge, and a leg that crosses one goes round it by a
                // turning point off its far side, so no route, patrol orbit or way in or out passes over it (Jman,
                // 17 Nov: "that's what the MACC blacklists are meant to be - no fly zones").
                private _noFly = (missionNamespace getVariable [format ["ALiVE_ATO_noFly_%1", side _grp], []]) select { _x isEqualType "" && {(markerShape _x) in ["RECTANGLE","ELLIPSE"]} };
                if (count _noFly > 0) then {
                    private _fnc_zoneAt = { params ["_p"]; private _i = _noFly findIf { _p inArea _x }; if (_i < 0) then { "" } else { _noFly select _i } };
                    private _fnc_reach = {
                        params ["_m"];
                        (getMarkerSize _m) params ["_a", "_b"];
                        (if ((markerShape _m) isEqualTo "RECTANGLE") then { sqrt (_a * _a + _b * _b) } else { _a max _b }) * 1.25 + 300
                    };
                    // a point inside a zone, or a hold whose circle would reach into one, is moved out from the zone's centre
                    private _fnc_outside = {
                        params ["_p", ["_circle", 0]];
                        private _i = _noFly findIf { (_p inArea _x) || {_circle > 0 && {(_p distance2D (getMarkerPos _x)) < (([_x] call _fnc_reach) + _circle)}} };
                        if (_i < 0) exitWith { _p };
                        private _m = _noFly select _i;
                        private _c = getMarkerPos _m;
                        private _dir = if ((_c distance2D _p) < 1) then { 0 } else { _c getDir _p };
                        private _out = _c getPos [([_m] call _fnc_reach) + _circle, _dir];
                        [_out select 0, _out select 1, _p param [2, 0]]
                    };
                    // the turning points that take the leg from _a to _b round every zone it crosses, three deep at most
                    private _fnc_detour = {
                        params ["_a", "_b", "_depth"];
                        private _d = _a distance2D _b;
                        if (_d < 50 || {_depth > 3}) exitWith { [] };
                        private _steps = ceil (_d / 150) min 150;
                        private _hit = "";
                        for "_k" from 1 to (_steps - 1) do {
                            if (_hit isEqualTo "") then { _hit = [_a vectorAdd ((_b vectorDiff _a) vectorMultiply (_k / _steps))] call _fnc_zoneAt };
                        };
                        if (_hit isEqualTo "") exitWith { [] };
                        private _c = getMarkerPos _hit;
                        private _dirAB = _a getDir _b;
                        // round the side the zone's centre is NOT on
                        private _cross = ((_b select 0) - (_a select 0)) * ((_c select 1) - (_a select 1)) - ((_b select 1) - (_a select 1)) * ((_c select 0) - (_a select 0));
                        private _turn = _c getPos [[_hit] call _fnc_reach, _dirAB + ([-90, 90] select (_cross > 0))];
                        _turn = [_turn select 0, _turn select 1, (_a param [2, 0]) max (_b param [2, 0])];
                        ([_a, _turn, _depth + 1] call _fnc_detour) + [_turn] + ([_turn, _b, _depth + 1] call _fnc_detour)
                    };
                    private _routed = [];
                    private _from = getPosATL _obj;
                    private _moved = 0;
                    {
                        _x params [["_type","MOVE",[""]], ["_pos",[0,0,0],[[]]]];
                        private _safe = [_pos, [0, [200, _loiterRadius] select (_patrolHeight > 0)] select (_type isEqualTo "LOITER")] call _fnc_outside;
                        if !(_safe isEqualTo _pos) then { _moved = _moved + 1 };
                        { _routed pushBack ["MOVE", _x] } forEach ([_from, _safe, 0] call _fnc_detour);
                        _routed pushBack [_type, _safe];
                        _from = _safe;
                    } forEach _chain;
                    if (count _routed > count _chain || {_moved > 0}) then {
                        ["ALIVE_fnc_ATOEffect - %1 routed round the no-fly zones %2: %3 turning point(s) added, %4 order point(s) moved out", typeOf _obj, _noFly, count _routed - count _chain, _moved] call ALiVE_fnc_dump;
                    };
                    _chain = _routed;
                };

                private _wps = waypoints _grp;
                for "_i" from (count _wps - 1) to 0 step -1 do { deleteWaypoint [_grp, _i] };
                {
                    _x params [["_type","MOVE",[""]], ["_pos",[0,0,0],[[]]]];
                    private _wp = _grp addWaypoint [_pos, 0];
                    _wp setWaypointType _type;
                    if (_patrolHeight > 0 && {_type isEqualTo "LOITER"}) then {
                        _wp setWaypointLoiterAltitude _patrolHeight;
                        _wp setWaypointLoiterRadius _loiterRadius;
                    };
                } forEach _chain;

                // Point the group back at the FIRST of the new orders. Emptying
                // the list and refilling it does not move the group's place in
                // it: a group that had finished order one carries on from order
                // two, so a fresh set of orders was joined halfway through. That
                // is how an aircraft told to fly eight kilometres to a target
                // instead flew to the end of its takeoff and circled there.
                //
                // Index ZERO is the first of the new orders, and asking for
                // one skipped it.
                //
                // A fresh group does carry an automatic waypoint at index 0 for
                // its own starting position, which is where the belief that one
                // is the first real order came from. But deleteWaypoint removes
                // that one too, so after the list is emptied the first ADDED
                // waypoint IS index 0. Measured: after clearing and adding two,
                // addWaypoint returned [grp,0] and [grp,1], and a group set to
                // one walked to the SECOND order's position while the first went
                // unvisited. Every two-item chain this module issues was losing
                // its first order that way.
                _grp setCurrentWaypoint [_grp, 0];
                // Only worth saying when the group is reading past the orders
                // it was just given, which now means something has gone wrong
                // rather than being the expected answer.
                private _landed = currentWaypoint _grp;
                if (_landed >= count (waypoints _grp)) then {
                    ["ALIVE_fnc_ATOEffect - new orders given but the group reads %1 of %2, past the end",
                        _landed, count (waypoints _grp)] call ALiVE_fnc_dump;
                };
                // Told directly where to go as well as by the plan.
                //
                // This was added to paper over the index fault above: the group
                // was reading the wrong entry, so the plan alone sent it to the
                // wrong place and a direct order was the only thing that worked.
                // The index is right now, so this is no longer load-bearing.
                //
                // It stays because it aims at the SAME place as the first order,
                // so the two agree rather than compete, and because a direct
                // command is what actually gets a parked aircraft moving. It
                // would be wrong to point it anywhere else: a pending doMove
                // outranks the plan, and that is exactly how an approach was
                // lost earlier, with the aircraft orbiting a stale move
                // destination while its landing order was discarded.
                (_chain select 0) params ["", ["_firstPos",[0,0,0],[[]]]];
                _obj doMove _firstPos;
                (driver _obj) doMove _firstPos;

                _grp setVariable ["ALiVE_mil_ato_orders", _signature, false];
                _detail = str (count _chain);
            };

            case "clearOrders": {
                private _grp = group (driver _obj);
                if (isNull _grp) then {
                    _matched = true;
                } else {
                    private _wps = waypoints _grp;
                    // Forget what was last issued, as well as deleting it.
                    // issueOrders refuses a chain whose signature matches the
                    // one on the group, so a signature left behind here meant
                    // the next identical chain was reported "unchanged" against
                    // an EMPTY waypoint list, and the aircraft sat doing nothing
                    // until a deadline forced it. Reachable in one step: two
                    // launch timeouts, recovery, parked, assigned, and the same
                    // takeoff chain comes round again.
                    private _sig = _grp getVariable ["ALiVE_mil_ato_orders", ""];
                    if (count _wps == 0 && {_sig isEqualTo ""}) then {
                        _matched = true;
                    } else {
                        for "_i" from (count _wps - 1) to 0 step -1 do { deleteWaypoint [_grp, _i] };
                        _grp setVariable ["ALiVE_mil_ato_orders", nil, false];
                    };
                };
            };

            // ---- what the aircraft is allowed to know ------------------------
            // A gunship that has not been told where the enemy is orbits its
            // station and never fires. Knowledge is handed over deliberately on
            // arrival and taken back on the way out, so an aircraft does not
            // carry a target list home and shoot at it in passing.
            case "revealTargets": {
                private _targets = (_extra param [0, [], [[]]]) select { !isNull _x && {alive _x} };
                private _grp = group (driver _obj);
                if (isNull _grp) exitWith { _status = "refused"; _detail = "no group" };
                if (count _targets == 0) exitWith { _matched = true; _detail = "nothing to reveal" };

                private _held = _grp getVariable ["ALiVE_mil_ato_revealed", []];
                if (_held isEqualTo _targets) exitWith { _matched = true; _detail = "unchanged" };
                // [seconds] to wait for a player's mark first (_fnc_waitForMark), 0 to attack at once
                private _limit = _extra param [1, 0, [0]];
                // how near civilians may be to a building for it to be attacked with no laser on it, its Air Commander's setting
                _grp setVariable ["ALiVE_mil_ato_civClear", _extra param [2, nil, [0]], false];
                // a building goes that way with no wait too, as nobody may be near it when it is attacked
                if ((_targets findIf { _x isKindOf "House" }) >= 0) exitWith {
                    [_obj, _grp, _targets, _limit, _fnc_lase] call _fnc_waitForMark;
                    _detail = "waiting for a mark";
                };
                _grp setVariable ["ALiVE_mil_ato_waiting", nil, false];
                [nil, "holdFire", [_grp, false]] call ALIVE_fnc_ATOEffect;

                {
                    // Four is certainty. Anything less and the crew goes hunting
                    // for a contact it has already been handed.
                    _grp reveal [_x, 4];
                    (units _grp) doTarget _x;
                } forEach _targets;
                _grp setVariable ["ALiVE_mil_ato_revealed", _targets, false];
                [_obj, _grp] call _fnc_lase;
                _detail = str (count _targets);
            };

            // A patrol's air picture: enemy aircraft it hasn't been told about yet are revealed, nothing more. No
            // doTarget, so the crew chooses whom to fight, and the order the list comes in doesn't matter.
            case "revealAir": {
                private _targets = (_extra param [0, [], [[]]]) select { !isNull _x && {alive _x} };
                private _grp = group (driver _obj);
                if (isNull _grp) exitWith { _status = "refused"; _detail = "no group" };
                private _held = (_grp getVariable ["ALiVE_mil_ato_airPicture", []]) select { !isNull _x && {alive _x} };
                private _new = _targets - _held;
                if (_new isEqualTo []) exitWith { _matched = true; _detail = "nothing new" };
                [nil, "holdFire", [_grp, false]] call ALIVE_fnc_ATOEffect;
                { _grp reveal [_x, 4] } forEach _new;
                _grp setVariable ["ALiVE_mil_ato_airPicture", _held + _new, false];
                _detail = str (count _new);
            };

            // Close air support on station: the enemy near its target that it hasn't been told about yet is
            // revealed, and everything it holds is told again every 30 s so its knowledge doesn't fade. Only a
            // planned target turning up new is pointed at; otherwise the crew chooses, so a death or a man
            // walking into the circle doesn't swing the aircraft off its run. Held in the same list as
            // revealTargets, so releaseTargets takes it all back on the way home.
            case "revealGround": {
                private _targets = (_extra param [0, [], [[]]]) select { !isNull _x && {alive _x} };
                private _planned = _extra param [1, [], [[]]];
                // what the aircraft was sent for, [position, targets]: a laser spot goes nowhere else (_fnc_lase)
                private _job = _extra param [2, [], [[]]];
                private _grp = group (driver _obj);
                if (!isNull _grp) then {
                    _grp setVariable ["ALiVE_mil_ato_job", _job, false];
                    _grp setVariable ["ALiVE_mil_ato_civClear", _extra param [3, nil, [0]], false];
                };
                if (isNull _grp) exitWith { _status = "refused"; _detail = "no group" };
                private _held = (_grp getVariable ["ALiVE_mil_ato_revealed", []]) select { !isNull _x && {alive _x} };
                private _new = _targets - _held;
                private _refresh = time >= (_grp getVariable ["ALiVE_mil_ato_revealAgainAt", 0]);
                if (_new isEqualTo [] && {!_refresh}) exitWith { _matched = true; _detail = "nothing new" };
                [nil, "holdFire", [_grp, false]] call ALIVE_fnc_ATOEffect;
                { _grp reveal [_x, 4] } forEach ([_new, _held + _new] select _refresh);
                if (_refresh) then { _grp setVariable ["ALiVE_mil_ato_revealAgainAt", time + 30, false] };
                private _aim = _new findIf { _x in _planned };
                if (_aim >= 0) then { (units _grp) doTarget (_new select _aim) };
                _grp setVariable ["ALiVE_mil_ato_revealed", _held + _new, false];
                [_obj, _grp] call _fnc_lase;
                _detail = str (count _new);
            };

            case "releaseTargets": {
                private _grp = group (driver _obj);
                if (isNull _grp) exitWith { _status = "refused"; _detail = "no group" };
                _grp setVariable ["ALiVE_mil_ato_waiting", nil, false];
                [nil, "holdFire", [_grp, false]] call ALIVE_fnc_ATOEffect;
                private _held = _grp getVariable ["ALiVE_mil_ato_revealed", []];
                if (count _held == 0) exitWith { _matched = true; _detail = "nothing held" };

                {
                    private _t = _x;
                    if (!isNull _t) then { { _x forgetTarget _t } forEach (units _grp) };
                } forEach _held;
                (units _grp) doTarget objNull;
                _grp setVariable ["ALiVE_mil_ato_revealed", nil, false];
                _grp setVariable ["ALiVE_mil_ato_job", nil, false];
                _detail = str (count _held);
            };

            // ---- putting it places -------------------------------------------
            case "placeOnSlot": {
                private _surface = _extra param [0, []];
                if (_surface isEqualTo []) exitWith { _status = "refused"; _detail = "no surface" };
                // "Already there" means ON the slot, not merely inside the
                // thirty metres that counts as home.
                //
                // This asked atHome, which is that 30 m tolerance, so an
                // aircraft that set itself down 26 m from its pad was already
                // home by definition and was never tidied onto it. That skip is
                // the old module's deliberate choice and its reason is on record:
                // a reposition from a few metres is a visible shuffle sideways
                // and a spin onto a heading it was not flying. But the result is
                // a fleet parked beside its pads rather than on them, which is
                // worse to look at than the shuffle and drifts further every
                // turnaround.
                //
                // atHome KEEPS its 30 m, because main's 60 m pad threshold is
                // calibrated against that figure (IN-14). Only the decision to
                // tidy is tightened, not the definition of home. forceLanded
                // below still uses atHome, deliberately: that path is an
                // emergency and near enough is the point of it.
                if ((_obj distance2D (_home select 0)) < 5) then {
                    _matched = true;
                } else {
                    if !([_surface, "place", [_obj, _home]] call ALIVE_fnc_ATOSurface) then {
                        _status = "refused"; _detail = "surface refused the placement";
                    };
                };
                // Back on its stand, its failed catapult shots are over with.
                if !(_status isEqualTo "refused") then {
                    { _obj setVariable [_x, nil, false] } forEach ["ALiVE_mil_ato_catapultFails", "ALiVE_mil_ato_catapultLost", "ALiVE_mil_ato_catapultFailed"];
                };
            };

            case "forceLanded": {
                private _surface = _extra param [0, []];
                if (_surface isEqualTo []) exitWith { _status = "refused"; _detail = "no surface" };
                if ([_surface, "atHome", [_obj, _home]] call ALIVE_fnc_ATOSurface) then {
                    _matched = true;
                } else {
                    ["ALIVE_fnc_ATOEffect - %1 put down at its home rather than left flying", typeOf _obj] call ALiVE_fnc_dump;
                    // And what it was doing up there, the moment before, for a
                    // landing that ran out of time rather than failing outright.
                    if (count _home > 0 && {([_obj, _home] call _fnc_up) > 5}) then {
                        ["ALIVE_fnc_ATOEffect - %1 (%2) when it was put down: %3", typeOf _obj,
                            _obj getVariable ["ALiVE_mil_ato_tail", "no tail"], [_obj, _home select 0] call _fnc_landingState] call ALiVE_fnc_dump;
                    };
                    // Said when it did not happen. The surface now also refuses a
                    // stand with a vehicle on it, and the aircraft is then still
                    // flying; recovery brings it round again.
                    if !([_surface, "place", [_obj, _home]] call ALIVE_fnc_ATOSurface) then {
                        _status = "refused"; _detail = "surface refused the placement";
                    };
                };
            };

            case "airborneStart": {
                if (([_obj, _home] call _fnc_up) > 50) then {
                    _matched = true;
                } else {
                    private _alt = _extra param [0, 300];
                    private _p = getPosATL _obj;
                    _obj setPosATL [_p select 0, _p select 1, _alt];
                    _obj engineOn true;
                    _obj setVelocity [(sin (getDir _obj)) * 90, (cos (getDir _obj)) * 90, 0];
                };
            };

            // A parked aircraft put out of sight and frozen on its stand while
            // nobody is near, and shown again. Both are the surface's to do,
            // because it owns what is on a stand; both ends are logged, once
            // each way, and a refused wake names what is on the stand.
            case "sleep": {
                private _surfaceS = _extra param [0, []];
                private _tailS = _extra param [1, ""];
                if !([_surfaceS] call ALIVE_fnc_isHash) exitWith { _status = "refused"; _detail = "no surface" };
                ([_surfaceS, "sleep", _obj] call ALIVE_fnc_ATOSurface) params [["_okS", false, [false]], ["_whyS", "", [""]]];
                if (_okS) then {
                    _matched = !(_whyS isEqualTo "");
                    _detail = _whyS;
                    // a stand going to sleep or waking is logged with the Air Commander's debug on only (the registry holds it)
                    if (!_matched && {!isNil "ALIVE_ATOGlobalRegistry" && {([ALIVE_ATOGlobalRegistry, "debug", false] call ALIVE_fnc_hashGet) isEqualTo true}}) then { ["ALIVE_fnc_ATOEffect - %1 (%2) asleep on its stand, nobody near", typeOf _obj, _tailS] call ALiVE_fnc_dump };
                } else {
                    _status = "refused";
                    _detail = _whyS;
                };
            };
            case "wake": {
                private _surfaceW = _extra param [0, []];
                private _tailW = _extra param [1, ""];
                if !([_surfaceW] call ALIVE_fnc_isHash) exitWith { _status = "refused"; _detail = "no surface" };
                ([_surfaceW, "wake", _obj] call ALIVE_fnc_ATOSurface) params [["_okW", false, [false]], ["_whyW", "", [""]]];
                if (_okW) then {
                    _matched = !(_whyW isEqualTo "");
                    _detail = _whyW;
                    if (!_matched && {!isNil "ALIVE_ATOGlobalRegistry" && {([ALIVE_ATOGlobalRegistry, "debug", false] call ALIVE_fnc_hashGet) isEqualTo true}}) then { ["ALIVE_fnc_ATOEffect - %1 (%2) awake%3", typeOf _obj, _tailW, if (alive _obj) then {""} else {", a wreck"}] call ALiVE_fnc_dump };
                } else {
                    _status = "refused";
                    _detail = _whyW;
                };
            };
            // Shown but left frozen: the last resort for a hull that cannot be
            // woken when nothing will ask again. The surface gives it its
            // simulation back once its stand is clear.
            case "showFrozen": {
                private _surfaceF = _extra param [0, []];
                private _tailF = _extra param [1, ""];
                if !([_surfaceF] call ALIVE_fnc_isHash) exitWith { _status = "refused"; _detail = "no surface" };
                ([_surfaceF, "showFrozen", _obj] call ALIVE_fnc_ATOSurface) params [["_okF", false, [false]], ["_whyF", "", [""]]];
                if (_okF) then {
                    _matched = !(_whyF isEqualTo "");
                    _detail = _whyF;
                    if (!_matched) then { ["ALIVE_fnc_ATOEffect - %1 (%2) shown but left frozen until its stand is clear", typeOf _obj, _tailF] call ALiVE_fnc_dump };
                } else {
                    _status = "refused";
                    _detail = _whyF;
                };
            };

            // Let a held aircraft go and put it into the air. The whole of a
            // launch from a base with no airfield.
            //
            // The order is measured and it matters. It is let go first, then
            // lifted, then given its engine, and only a PLANE is pushed: a
            // hundred and twenty metres a second is past a helicopter's top
            // speed. Both airframes flew two sorties each this way and were
            // holding their point in between.
            //
            // What makes this possible at all is not here: an aircraft that
            // lives at a virtual base is CREATED in flight (see placement), and
            // one created the ordinary way can never afterwards be put into the
            // air. Measured on a gunship, every way round: teleported up with
            // its engine running it was dead in fifteen seconds, frozen first
            // or not, pushed or not, with somewhere to go or nowhere.
            case "virtualLaunch": {
                if (([_obj, _home] call _fnc_up) > 50) then {
                    _matched = true;
                } else {
                    private _surfaceV = _extra param [0, []];
                    if ([_surfaceV] call ALIVE_fnc_isHash) then {
                        [_surfaceV, "release", _obj] call ALIVE_fnc_ATOSurface;
                    };
                    private _pV = getPosASL _obj;
                    _obj setPosASL [_pV select 0, _pV select 1, VIRTUAL_LAUNCH_ALT];
                    _obj setVectorUp [0,0,1];
                    _obj engineOn true;
                    if (_obj isKindOf "Plane") then {
                        _obj setVelocity [(sin (getDir _obj)) * 120, (cos (getDir _obj)) * 120, 0];
                    };
                };
            };

            // Never an aircraft that cannot move. An Apache with its rotors
            // broken off against a hangar was thrown six hundred metres up by
            // this and fell. The table no longer asks for it then; this holds
            // whoever asks.
            case "forceLaunch": {
                if (([_obj, _home] call _fnc_up) > 50) then {
                    _matched = true;
                } else {
                    // Its fuel back first if it was held while it waited: an
                    // empty tank reads as an aircraft that cannot move.
                    [_logic, "apply", ["releaseHold", _obj, _home, []]] call MAINCLASS;
                    if !(canMove _obj) then {
                        _status = "refused"; _detail = "it cannot fly";
                    } else {
                        private _p = getPosATL _obj;
                        _obj setPosATL [_p select 0, _p select 1, 600];
                        _obj engineOn true;
                        _obj setVelocity [(sin (getDir _obj)) * 120, (cos (getDir _obj)) * 120, 0];
                    };
                };
            };

            // ---- the taxi out ---------------------------------------------
            // Stands a plane on its airport's taxi route, pointing along it,
            // and leaves the engine to taxi it to the runway and take off.
            //
            // Nothing moved a land plane at launch before this. The launch was
            // the engine and a radio call, so the engine had to drive the
            // aircraft out from wherever it was parked, and a jet in a Stratis
            // tent hangar cannot: they stalled in the doorway or never moved,
            // and reached the air only when the launch deadline threw them six
            // hundred metres up.
            //
            // The route is the airport's ilsTaxiIn, which runs from the apron to
            // the runway threshold and is the path the engine's own taxi
            // follows. The module this one replaced started every departure on
            // its first point, facing the second. Measured on Stratis with
            // nothing else running: an A-164 stood there taxied the 908 m to the
            // threshold by itself and was fifty metres up 101 seconds later,
            // well inside the three minutes a launch is given.
            //
            // Not always on the first point, though. The engine joins the route
            // wherever the aircraft stands on it and carries on towards the
            // runway: an F/A-181 stood 45 m down the first leg, with a jet
            // parked on the head behind it, drove on to the threshold, took off
            // in 99 seconds and never came back towards the head. So the
            // aircraft goes to the point on the first leg nearest its own
            // stand. A jet in a hangar beside the far end of the taxiway is
            // moved a hundred metres onto it, rather than eight hundred back up
            // to the head, and has less of the taxiway to drive.
            //
            // Nothing is put on top of anything. Another aircraft, a vehicle,
            // somebody on foot or a wreck on the spot moves it further down the
            // leg, which keeps it AHEAD of whatever is in the way, as measured
            // with a parked one. Something MOVING on the leg behind the spot is
            // different: that is traffic coming this way, a player taxiing out
            // or another commander's launch on a shared field, and a jet stood
            // in front of it gets run into. Either that, or nothing clear
            // before the end of the leg within a hundred metres or so, is a
            // refusal, and the aircraft keeps the old launch from its stand.
            //
            // Fixed wing planes on land. A helicopter or a VTOL lifts where it
            // stands, and a deck plane or a held one has its own launch.
            //
            // The table asks for this every tick while the plane is held on its
            // stand, and stops asking once the hull carries the stamp this sets
            // (ALiVE_mil_ato_taxiOutAt): when it has been stood on its route,
            // when it is found there already, and when there is no route to
            // stand it on, which leaves it to leave from its stand as it always
            // did. A refusal that can clear, something standing on the route or
            // moving along it, sets no stamp, so it is asked again next tick. A
            // plane that has rolled is never pulled back: the stamp stops the
            // asking, and a plane moving over 40 km/h answers here without
            // being moved.
            case "taxiOut": {
                private _fnc_taxiDone = { _obj setVariable ["ALiVE_mil_ato_taxiOutAt", time, false] };
                if !(_obj isKindOf "Plane") exitWith { call _fnc_taxiDone; _matched = true; _detail = "not a plane" };
                if (getNumber (configFile >> "CfgVehicles" >> typeOf _obj >> "vtol") != 0) exitWith {
                    call _fnc_taxiDone; _matched = true; _detail = "a VTOL lifts where it stands";
                };
                if (count _home > 2 && {(_home select 2) in ["deck","virtual"]}) exitWith {
                    call _fnc_taxiDone; _matched = true; _detail = "not a land home";
                };
                if (([_obj, _home] call _fnc_up) > 5) exitWith { call _fnc_taxiDone; _matched = true; _detail = "not on the ground" };
                if ((speed _obj) > 40) exitWith { call _fnc_taxiDone; _matched = true; _detail = "already rolling" };
                private _surfaceT = _extra param [0, []];
                if (_surfaceT isEqualTo []) exitWith { call _fnc_taxiDone; _status = "refused"; _detail = "no surface" };

                private _from = _home param [0, []];
                if (!(_from isEqualType []) || {count _from < 2}) then { _from = getPosATL _obj };
                ([_logic, "takeoffRoute", _from] call MAINCLASS) params [["_route", []], ["_alongLeg", false], ["_airportID", -1]];
                // Where it lands when it comes back: the field it left from when that was not its own (landOnRunway).
                _obj setVariable ["ALiVE_mil_ato_departAirport", -1, false];
                // Nothing by the stand and no clear run ahead of it: the nearest airport its side can use, at any
                // distance, but only with no player near enough to see it go (the kernel only sends such a plane then).
                if (count _route < 2 && {!([_logic, "clearRun", [_from, _home param [1, 0]]] call MAINCLASS)}) then {
                    private _far = [_logic, "farTakeoff", [_home]] call MAINCLASS;
                    if (count _far > 1) then {
                        private _seen = allPlayers findIf {
                            alive _x && {!(_x isKindOf "HeadlessClient_F")} && {((_x distance2D _from) < PLAYER_SIGHT) || {(_x distance2D (_far select 0)) < PLAYER_SIGHT}}
                        };
                        if (_seen < 0) then {
                            ([_logic, "takeoffRoute", [_from, 1e9]] call MAINCLASS) params [["_r2", []], ["_a2", false], ["_id2", -1]];
                            _route = _r2; _alongLeg = _a2; _airportID = _id2;
                            if (count _route > 1) then { _obj setVariable ["ALiVE_mil_ato_departAirport", _airportID, false] };
                        };
                    };
                };
                if (count _route < 2) exitWith { call _fnc_taxiDone; _status = "refused"; _detail = "no taxi route or runway near its stand, so it leaves from its stand" };

                private _a = _route select 0;
                private _b = _route select 1;
                private _dir = _a getDir _b;
                private _dx = (_b select 0) - (_a select 0);
                private _dy = (_b select 1) - (_a select 1);
                private _leg = _a distance2D _b;
                if (_leg < 1) exitWith { call _fnc_taxiDone; _status = "refused"; _detail = "the taxi route has no first leg, so it leaves from its stand" };

                // How far a thing reaches from its centre, the larger of its
                // length and width halved. Two things are in each other's way
                // when their centres are closer than their two reaches together.
                // Asking only whether something's CENTRE is within this
                // aircraft's own reach, the way a stand is checked, would let two
                // jets be stood thirteen metres apart with their wings through
                // each other.
                private _fnc_halfSpan = {
                    (boundingBoxReal _this) params ["_lo", "_hi"];
                    ((abs ((_hi select 0) - (_lo select 0))) max (abs ((_hi select 1) - (_lo select 1)))) / 2
                };
                private _half = _obj call _fnc_halfSpan;

                // Whatever is standing on a spot. A wreck counts, as it does for
                // parking: driving into one is no better than driving into a
                // live one. A body on the ground does not, and nor does anyone
                // sitting in a vehicle, who is found as the vehicle, and nor does
                // a helicopter passing overhead. This aircraft is not in its own
                // way. Never closer than the stand's own check allows either, so
                // the placing below does not then refuse a spot passed here.
                private _fnc_standing = {
                    params ["_at"];
                    ((nearestObjects [_at, ["Air","LandVehicle","CAManBase"], _half + 60]) select {
                        !(_x isEqualTo _obj) && {isNull (objectParent _x)}
                        && {alive _x || {!(_x isKindOf "CAManBase")}}
                        && {((getPosATL _x) select 2) < 5}
                        && {(_x distance2D _at) < ((_half + (_x call _fnc_halfSpan) + 3) max ((_half + 4) max 12))}
                    }) param [0, objNull]
                };

                // Where on the first leg, as a distance from its start. The
                // nearest point to the stand, and never within an aircraft's
                // length of the turn at the far end, which is left for the engine
                // to take. On the runway itself only its end will do: anywhere
                // further along is a shorter run to take off in.
                private _last = if (_alongLeg) then { (_leg - (2 * _half) - 10) max 0 } else { 0 };
                private _along = 0;
                if (_alongLeg && {_leg > 0}) then {
                    _along = ((((_from select 0) - (_a select 0)) * _dx) + (((_from select 1) - (_a select 1)) * _dy)) / _leg;
                    _along = (_along max 0) min _last;
                };

                // Down the leg from there, a few metres at a time, for about a
                // hundred metres at most. Further than that and whatever is in
                // the way is more than a parked aircraft.
                private _spot = [];
                private _first = objNull;
                private _d = _along;
                private _tries = 0;
                while { count _spot == 0 && {_d <= _last} && {_tries < 12} } do {
                    private _p = _a getPos [_d, _dir];
                    _p set [2, 0];
                    private _there = [_p] call _fnc_standing;
                    if (isNull _there) then { _spot = _p } else { if (isNull _first) then { _first = _there } };
                    _d = _d + (_half max 5);
                    _tries = _tries + 1;
                };
                if (count _spot == 0) exitWith {
                    if ((_obj getVariable ["ALiVE_mil_ato_taxiRefusedAt", -1]) < 0) then { _obj setVariable ["ALiVE_mil_ato_taxiRefusedAt", time, false] };
                    _status = "refused";
                    _detail = format ["the taxi route is blocked by %1", if (isNull _first) then {"nothing it could name"} else {typeOf _first}];
                };

                // Traffic coming this way. Anything on the ground and moving,
                // between a little before the start of the leg and the spot,
                // within forty metres of the line of it.
                private _upTo = _a distance2D _spot;
                private _coming = objNull;
                {
                    private _c = _x;
                    if (isNull _coming && {!(_c isEqualTo _obj)} && {alive _c} && {(speed _c) > 5}
                        && {((getPosATL _c) select 2) < 5}) then {
                        private _rx = ((getPosATL _c) select 0) - (_a select 0);
                        private _ry = ((getPosATL _c) select 1) - (_a select 1);
                        private _t = ((_rx * _dx) + (_ry * _dy)) / _leg;
                        private _off = abs (((_rx * _dy) - (_ry * _dx)) / _leg);
                        if (_t > -50 && {_t < _upTo} && {_off < 40}) then { _coming = _c };
                    };
                } forEach (nearestObjects [_a getPos [_upTo / 2, _dir], ["Air","LandVehicle"], (_upTo / 2) + 70]);
                if (!isNull _coming) exitWith {
                    if ((_obj getVariable ["ALiVE_mil_ato_taxiRefusedAt", -1]) < 0) then { _obj setVariable ["ALiVE_mil_ato_taxiRefusedAt", time, false] };
                    _status = "refused";
                    _detail = format ["%1 is moving on the taxi route behind that spot", typeOf _coming];
                };

                // Already there. A second ask while it still stands where it was
                // put changes nothing; one after it has rolled would move it
                // back, which is why the table only asks once.
                if ((_obj distance2D _spot) < 5) exitWith { call _fnc_taxiDone; _matched = true; _detail = "already on the taxi route" };

                private _moved = round (_obj distance2D _spot);
                if !([_surfaceT, "place", [_obj, [_spot, _dir, "taxi"]]] call ALIVE_fnc_ATOSurface) exitWith {
                    if ((_obj getVariable ["ALiVE_mil_ato_taxiRefusedAt", -1]) < 0) then { _obj setVariable ["ALiVE_mil_ato_taxiRefusedAt", time, false] };
                    _status = "refused"; _detail = "the surface refused the placement";
                };
                call _fnc_taxiDone;
                // Its orders given again, now that it stands where it will go from.
                // They were given while it waited on its stand and are unchanged,
                // so without this no fresh move would reach it.
                private _grpT = group (driver _obj);
                if (!isNull _grpT) then { _grpT setVariable ["ALiVE_mil_ato_orders", nil, false] };
                private _refusedAt = _obj getVariable ["ALiVE_mil_ato_taxiRefusedAt", -1];
                _obj setVariable ["ALiVE_mil_ato_taxiRefusedAt", nil, false];
                _detail = format ["moved %1 m to the taxi route", _moved];
                // Said out loud, because a detail is only ever written down when
                // an effect is refused, and moving an aircraft hundreds of
                // metres is worth a line whether or not anything went wrong.
                ["ALIVE_fnc_ATOEffect - %1 (%2) moved %3 m onto the taxi route of airport %4, %5 m down its first leg, heading %6%7%8",
                    typeOf _obj, _obj getVariable ["ALiVE_mil_ato_tail", "no tail"], _moved,
                    if (_alongLeg) then {str _airportID} else {"none, the runway itself"},
                    round (_a distance2D _spot), round _dir,
                    if (isNull _first) then {""} else {format [", further down because %1 was in the way", typeOf _first]},
                    if (_refusedAt isEqualType 0 && {_refusedAt >= 0}) then {format [", after %1 s waiting for the route to clear", round (time - _refusedAt)]} else {""}
                ] call ALiVE_fnc_dump;
            };

            // ---- keeping the taxi path clear ----------------------------------
            // Anything in a plane's path as it taxis out, up to 120 m ahead and
            // within thirty metres of its line, is moved aside, from the moment it
            // is stood on its route until it is fifty metres up.
            //
            // The module this one replaced did this, and the rewrite had it only
            // as a name nobody had built. An empty civilian van left where the
            // taxiway joins the runway held a jet on the ground until a player
            // moved it by hand.
            //
            // Soldiers and crewed vehicles are told to move first and put there
            // if they have not gone five seconds later, as the old watch did. An
            // EMPTY vehicle cannot move itself, so a civilian one is put aside at
            // once. An empty military vehicle is left where it is: somebody put
            // it there. Nothing a player is in or leads, a player on foot, or
            // this aircraft's own crew is touched. Aside is seventy metres off
            // the aircraft's line, on a spot that has been checked (see
            // _fnc_aside), and with no such spot the thing is left where it is.
            //
            // Nor a supply truck on its way to an aircraft or servicing one. On
            // LAN one servicing an A-10 on its stand was in the path of another
            // A-10 stuck in its hangar and was put aside into a building. The
            // aircraft it serves names it, and the sweep leaves it alone.
            //
            // The table only asks for this once the plane is stood on its taxi
            // route, so a plane still in its hangar never sweeps the apron.
            //
            // Civilian is asked of the vehicle's FACTION, not its side: an empty
            // vehicle reads as civilian side whatever it belongs to.
            case "sweepTaxiPath": {
                if !(_obj isKindOf "Plane") exitWith { _matched = true; _detail = "not a plane" };
                if (([_obj, _home] call _fnc_up) > 5) exitWith { _matched = true; _detail = "not on the ground" };
                private _sweeping = _obj getVariable ["ALiVE_mil_ato_sweepUntil", -1];
                if (_sweeping isEqualType 0 && {time < _sweeping}) exitWith { _matched = true; _detail = "already sweeping" };
                _obj setVariable ["ALiVE_mil_ato_sweepUntil", time + SWEEP_SPAN, false];

                // The side helpers go in with it: a spawned thread does not see
                // the privates of the scope that started it.
                [_obj, _obj getVariable ["ALiVE_mil_ato_tail", "no tail"], _fnc_offRunway, _fnc_aside] spawn {
                    params ["_jet", "_tail", "_fnc_offRunway", "_fnc_aside"];
                    private _stop = time + SWEEP_SPAN;

                    // The runway's line, to pick the side away from it.
                    private _cl = [];
                    if (!isNil "ALiVE_fnc_getRunwayCentreline") then { _cl = [getPosATL _jet, 1500] call ALiVE_fnc_getRunwayCentreline };
                    // Nowhere clear on either side: left where it is, and said once.
                    private _fnc_nowhere = {
                        params ["_u"];
                        if !(_u getVariable ["ALiVE_mil_ato_sweepNowhere", false]) then {
                            _u setVariable ["ALiVE_mil_ato_sweepNowhere", true, false];
                            ["ALIVE_fnc_ATOEffect - %1 in the taxi path of %2 (%3) left where it is: no clear spot within 60 m either side",
                                typeOf _u, _tail, typeOf _jet] call ALiVE_fnc_dump;
                        };
                    };
                    private _fnc_putAside = {
                        params ["_u", "_to", "_how"];
                        private _was = getPosATL _u;
                        _u setVelocity [0,0,0];
                        _u setPosATL _to;
                        ["ALIVE_fnc_ATOEffect - %1 %2 put %3 m aside from the taxi path of %4 (%5)",
                            _how, typeOf _u, round (_was distance2D _to), _tail, typeOf _jet] call ALiVE_fnc_dump;
                    };

                    while { !isNull _jet && {alive _jet} && {((getPosATL _jet) select 2) < 50} && {time < _stop} } do {
                        private _serving = [];
                        {
                            private _t = _x getVariable ["ALIVE_resupply_vehicle", objNull];
                            if (_t isEqualType objNull && {!isNull _t}) then { _serving pushBack _t };
                        } forEach vehicles;
                        private _pos = getPosATL _jet;
                        private _heading = getDir _jet;
                        private _hx = sin _heading;
                        private _hy = cos _heading;
                        // What this module's own hulls left behind (see "shield"): a wreck, or what appeared
                        // where one was deleted, such as an RHS A-10's ejection seat. In the path, a wreck is
                        // put aside like an empty civilian vehicle and anything else is deleted; a wreck with
                        // no clear spot is deleted only with no player within 500 m. Anything with a living
                        // soul in it or on it stays, and the plane may then wait. Entries go from the list
                        // once cleared, gone, or moved more than 30 m from where their hull went.
                        private _leftObjs = [];
                        if (!isNil "ALiVE_mil_ato_leftovers" && {!(ALiVE_mil_ato_leftovers isEqualTo [])}) then {
                            // Also dropped: anything too small to stand in a jet's way, such as the fire logic
                            // ACE puts on a wreck, which is not this module's to clear.
                            ALiVE_mil_ato_leftovers = ALiVE_mil_ato_leftovers select {
                                !isNull (_x select 0) && {((_x select 0) distance2D (_x select 1)) < 30}
                                && {((boundingBoxReal (_x select 0)) select 2) >= 0.5}
                            };
                            private _cleared = [];
                            {
                                _x params ["_o", "_from"];
                                private _rxL = ((getPosATL _o) select 0) - (_pos select 0);
                                private _ryL = ((getPosATL _o) select 1) - (_pos select 1);
                                private _aheadL = (_rxL * _hx) + (_ryL * _hy);
                                if (!(_o isEqualTo _jet) && {!(_o in _cleared)} && {_aheadL > 0} && {_aheadL < 120} && {(abs ((_rxL * _hy) - (_ryL * _hx))) < 30}) then {
                                    private _manned = ((crew _o) findIf { alive _x } > -1) || {((attachedObjects _o) findIf { _x isKindOf "CAManBase" && {alive _x} }) > -1};
                                    if (_manned) then {
                                        if !(_o getVariable ["ALiVE_mil_ato_leftMannedSaid", false]) then {
                                            _o setVariable ["ALiVE_mil_ato_leftMannedSaid", true, false];
                                            ["ALIVE_fnc_ATOEffect - %1 in the taxi path of %2 (%3) left where it is: somebody is in it",
                                                typeOf _o, _tail, typeOf _jet] call ALiVE_fnc_dump;
                                        };
                                    } else {
                                        private _wreck = !alive _o && {!((_o getVariable ["ALiVE_mil_ato_tail", ""]) isEqualTo "")};
                                        private _how = "deleted";
                                        if (_wreck) then {
                                            private _toW = [_o, _heading, _cl] call _fnc_aside;
                                            if (count _toW > 1) then {
                                                [_o, _toW, "the wreck of"] call _fnc_putAside;
                                                _how = "";
                                            } else {
                                                if ((allPlayers findIf { !(_x isKindOf "HeadlessClient_F") && {(_x distance2D _o) < 500} }) > -1) then { _how = "kept" };
                                            };
                                        };
                                        if (_how isEqualTo "deleted") then {
                                            ["ALIVE_fnc_ATOEffect - %1 left behind %2 m from where a hull of this module went, in the taxi path of %3 (%4), deleted",
                                                typeOf _o, round (_o distance2D _from), _tail, typeOf _jet] call ALiVE_fnc_dump;
                                            deleteVehicle _o;
                                        };
                                        if (_how isEqualTo "kept") then {
                                            [_o] call _fnc_nowhere;
                                        } else {
                                            _cleared pushBack _o;
                                        };
                                    };
                                };
                            } forEach ALiVE_mil_ato_leftovers;
                            if !(_cleared isEqualTo []) then {
                                ALiVE_mil_ato_leftovers = ALiVE_mil_ato_leftovers select { !((_x select 0) in _cleared) };
                            };
                            _leftObjs = ALiVE_mil_ato_leftovers apply { _x select 0 };
                        };
                        {
                            private _u = _x;
                            // In the aircraft's PATH: ahead of it and within thirty
                            // metres of its line, not merely in front of it. The old
                            // watch swept a sixty degree cone, which at a hundred
                            // metres is a hundred metres either side, so a pickup
                            // moved seventy metres aside was still inside it and was
                            // moved again the next second.
                            private _rx = ((getPosATL _u) select 0) - (_pos select 0);
                            private _ry = ((getPosATL _u) select 1) - (_pos select 1);
                            private _ahead = (_rx * _hx) + (_ry * _hy);
                            private _lateral = abs ((_rx * _hy) - (_ry * _hx));
                            private _isMan = _u isKindOf "CAManBase";
                            private _aboard = if (_isMan) then { [] } else { (crew _u) select { alive _x } };
                            private _players = if (_isMan) then {
                                isPlayer _u || {isPlayer (leader (group _u))}
                            } else {
                                (_aboard findIf { isPlayer _x || {isPlayer (leader (group _x))} }) > -1
                            };
                            private _civilianEmpty = !_isMan && {count _aboard == 0}
                                && {getNumber (configFile >> "CfgFactionClasses" >> (faction _u) >> "side") == 3};
                            if (alive _u && {!(_u isEqualTo _jet)} && {isNull (objectParent _u)} && {!_players}
                                && {!(_u getVariable ["ALiVE_mil_ato_crew", false])}
                                && {!(_u in _serving)}
                                // what this module's hulls left behind is handled above, and stays put while
                                // somebody is in it: an ejection seat with its pilot is never pushed aside
                                && {!(_u in _leftObjs)}
                                && {_isMan || {count _aboard > 0} || {_civilianEmpty}}
                                && {_ahead > 0} && {_lateral < 30}) then {
                                if (_civilianEmpty) then {
                                    private _toE = [_u, _heading, _cl] call _fnc_aside;
                                    if (count _toE > 1) then {
                                        [_u, _toE, "an empty"] call _fnc_putAside;
                                    } else {
                                        [_u] call _fnc_nowhere;
                                    };
                                } else {
                                    private _warned = _u getVariable ["ALiVE_mil_ato_sweepAt", -1];
                                    if (_warned < 0) then {
                                        private _to = [_u, _heading, _cl] call _fnc_aside;
                                        _u setVariable ["ALiVE_mil_ato_sweepAt", time, false];
                                        _u setVariable ["ALiVE_mil_ato_sweepFrom", getPosATL _u, false];
                                        _u setVariable ["ALiVE_mil_ato_sweepTo", _to, false];
                                        private _mover = if (_isMan) then { _u } else {
                                            if (!isNull (driver _u)) then { driver _u } else { effectiveCommander _u }
                                        };
                                        if (!isNull _mover && {count _to > 1}) then { _mover doMove _to };
                                    } else {
                                        private _from = _u getVariable ["ALiVE_mil_ato_sweepFrom", getPosATL _u];
                                        if ((_u distance2D _from) > 10) then {
                                            // Gone of its own accord. Warned afresh if it wanders back.
                                            _u setVariable ["ALiVE_mil_ato_sweepAt", -1, false];
                                        } else {
                                            if ((time - _warned) > 5) then {
                                                private _toC = _u getVariable ["ALiVE_mil_ato_sweepTo", []];
                                                if !(_toC isEqualType [] && {count _toC > 1}) then { _toC = [_u, _heading, _cl] call _fnc_aside };
                                                if (count _toC > 1) then {
                                                    [_u, _toC, "a"] call _fnc_putAside;
                                                } else {
                                                    [_u] call _fnc_nowhere;
                                                };
                                                _u setVariable ["ALiVE_mil_ato_sweepAt", -1, false];
                                            };
                                        };
                                    };
                                };
                            };
                        } forEach (nearestObjects [_pos, ["CAManBase","LandVehicle"], 120]);
                        sleep 1;
                    };
                    if (!isNull _jet) then { _jet setVariable ["ALiVE_mil_ato_sweepUntil", nil, false] };
                };
                _detail = "sweeping";
            };

            // ---- the catapult -----------------------------------------------
            // Finds a free catapult on the aircraft's own ship, tows the
            // aircraft onto it and shoots it off. One effect rather than three
            // because the three are one sequence with one window in which a
            // second ask must do nothing, and split up the table would have
            // three things that can each be half done.
            //
            // What happens synchronously, before this answers: the pilot's
            // MOVE AI is switched off so the pending takeoff order cannot
            // taxi the aircraft out from under the tow, damage is switched
            // off, and the launch is stamped on the hull. Everything that
            // takes time is spawned. The stamp is a local variable and is
            // never saved, so a reload cannot resurrect a launch.
            case "catapult": {
                private _surface = _extra param [0, []];
                private _tail = _extra param [1, ""];
                if (_surface isEqualTo []) exitWith { _status = "refused"; _detail = "no surface" };

                // A launch already under way owns the aircraft until its stamp
                // runs out. The stamp carries its own expiry rather than a
                // start time, so the length of the window lives here, beside
                // the sequence that owns it, and the observer can read the same
                // variable without agreeing a number with this file.
                private _until = _obj getVariable ["ALiVE_mil_ato_catapultUntil", -99999];
                if !(_until isEqualType 0) then { _until = -99999 };
                if (time < _until) exitWith { _matched = true; _detail = "launch in progress" };

                // Come to rest in the sea, or caught on the bow below the deck,
                // after a shot that failed. Such a jet kept its launch open with
                // its damage off: no other jet could launch for eight minutes,
                // and then it was set into the air again. It is lost, and that
                // gives the deck and its place in the fleet free. Asked before
                // the pilot, who may have drowned. One that came to rest on the
                // deck itself is simply towed to a catapult again.
                private _failedAt = _obj getVariable ["ALiVE_mil_ato_catapultFailed", -9999];
                // A jet found lying there when its shot failed stays lost: one
                // caught on the bow was pushed up along the hull again, close to
                // the level of the deck, and kept the deck after all.
                if ((_obj getVariable ["ALiVE_mil_ato_catapultLost", false]
                        || {_failedAt > -9000 && {((getPosASL _obj) select 2) < (_failedAt - 6)}
                            && {vectorMagnitude (velocity _obj) < CATAPULT_ADRIFT}})
                    && {(crew _obj) findIf { alive _x && {isPlayer _x} } < 0}) exitWith {
                    _obj allowDamage true;
                    _obj setDamage 1;
                    _status = "refused";
                    _detail = "in the sea or off the bow after its launch, counted as lost";
                };

                // Standing still with its pilot dead in the seat. Every ask was
                // refused for want of a pilot until the time for the launch was
                // up, and then it was set into the air like that. No second try:
                // the body is taken out, so that the next crew finds the seat
                // free, and the jet goes back to its stand.
                private _dead = driver _obj;
                if (!isNull _dead && {!alive _dead} && {!isPlayer _dead} && {alive _obj}
                    && {vectorMagnitude (velocity _obj) < CATAPULT_STILL}
                    && {(crew _obj) findIf { alive _x } < 0}) then {
                    { if (_x getVariable ["ALiVE_mil_ato_crew", false]) then { deleteVehicle _x } } forEach (crew _obj);
                    _obj allowDamage true;
                    _obj setVariable ["ALiVE_mil_ato_catapultFails", 2, false];
                    [_logic, "apply", ["releaseHold", _obj, _home, []]] call MAINCLASS;
                    ["ALIVE_fnc_ATOEffect - %1 (%2) lost its pilot on the deck; back to its stand and out of service",
                        typeOf _obj, _obj getVariable ["ALiVE_mil_ato_tail", "no tail"]] call ALiVE_fnc_dump;
                };

                // Two failed shots in a row. The observer reports it as unable to
                // fly, which takes it back to its stand and off the rota.
                if ((_obj getVariable ["ALiVE_mil_ato_catapultFails", 0]) > 1) exitWith {
                    _status = "refused"; _detail = "its catapult shots failed, it goes back to its stand";
                };

                // The MOVE AI toggle needs somebody at the controls. The table
                // only asks this with the crew seated, so a refusal here is
                // something worth reading.
                private _pilot = driver _obj;
                if (isNull _pilot || {!alive _pilot}) exitWith { _status = "refused"; _detail = "no pilot" };

                private _ship = [_surface, "carrierFor", _home param [3, []]] call ALIVE_fnc_ATOSurface;
                if (isNull _ship) exitWith { _status = "refused"; _detail = "no carrier" };

                // IS IT ON THE DECK. Asked before anything else is touched,
                // and the reason it has to be asked is worth writing down.
                //
                // The table asks for a launch on every tick while the aircraft
                // is not airborne, and airborne means fifty metres up. The
                // engine's own shot leaves a jet at about twenty four, which is
                // airborne and under the gate, so the state stays in LAUNCHING
                // and this is asked again. With no test for where the aircraft
                // actually is, the next attempt found its catapult empty, said
                // free, and towed a jet that was by then kilometres away and
                // flying back across the sea, pinned it above the plating where
                // the engine's launch cannot fire, and released it to fall. A
                // jet that had rolled off the bow into the water was pinned
                // inside the hull instead.
                //
                // Both go away if the question is asked. Near the ship, and at
                // the height of its deck.
                private _deckZ = ([_surface, "deckGeometry", _ship] call ALIVE_fnc_ATOSurface) param [0, -9999];
                if (_deckZ < -9000) exitWith { _status = "refused"; _detail = "the deck level is not known" };
                private _dShip = _obj distance2D _ship;
                private _dDeck = abs (((getPosASL _obj) select 2) - _deckZ);
                if (_dShip > CATAPULT_SHIP_NEAR || {_dDeck > 6}) exitWith {
                    _status = "refused";
                    _detail = format ["not on the deck (%1 m from the ship, %2 m off deck level)",
                        round _dShip, round _dDeck];
                };

                // Which catapult, and the way there. Never through another
                // aircraft: with every way blocked the launch is refused, it is
                // asked for again until its time is up, and then it leaves the
                // way a launch without a catapult always did. The table asks
                // every tick, so a blocked deck is looked over now and then only.
                //
                // The straight way is answered here and now. A way round takes
                // longer than one frame should, so a script of its own works it
                // out, the launch is refused until that has an answer, and the
                // answer is looked over once more before it is used.
                //
                // It is held on its stand with an empty tank for as long as it
                // waits (holdOnStand). On a USS Nimitz a jet with its engine
                // running rolled off the bow into the sea in the 17 s it waited.
                private _fnc_hold = { [_logic, "apply", ["holdOnStand", _obj, _home, []]] call MAINCLASS };
                private _blocked = _obj getVariable ["ALiVE_mil_ato_catapultBlocked", [-99999, ""]];
                if (time < (_blocked select 0)) exitWith { call _fnc_hold; _status = "refused"; _detail = _blocked select 1 };
                private _search = _obj getVariable ["ALiVE_mil_ato_catapultSearch", []];
                private _answer = [];
                private _wait = false;
                if (count _search > 0) then {
                    _answer = _obj getVariable ["ALiVE_mil_ato_catapultAnswer", []];
                    if (count _answer == 0 && {!scriptDone (_search select 0)}) then { _wait = true } else {
                        _obj setVariable ["ALiVE_mil_ato_catapultSearch", nil, false];
                        _obj setVariable ["ALiVE_mil_ato_catapultAnswer", nil, false];
                        // a way was found: does it still hold?
                        if (count (_answer param [0, []]) > 0) then {
                            _answer = [_surface, "catapultFor", [_ship, _obj, "check", _answer]] call ALIVE_fnc_ATOSurface;
                            if (count (_answer select 0) == 0) then { _search = [] };
                        };
                    };
                };
                if (!_wait && {count _search == 0}) then {
                    _answer = [_surface, "catapultFor", [_ship, _obj, "straight"]] call ALIVE_fnc_ATOSurface;
                    if (count (_answer select 0) == 0 && {_answer select 3}) then {
                        _wait = true;
                        _obj setVariable ["ALiVE_mil_ato_catapultAnswer", nil, false];
                        private _script = [_surface, _ship, _obj] spawn {
                            params ["_surface", "_ship", "_obj"];
                            private _way = [_surface, "catapultFor", [_ship, _obj, "round"]] call ALIVE_fnc_ATOSurface;
                            if (!isNull _obj && {!isNil "_way"}) then { _obj setVariable ["ALiVE_mil_ato_catapultAnswer", _way, false] };
                        };
                        _obj setVariable ["ALiVE_mil_ato_catapultSearch", [_script], false];
                    };
                };
                if (_wait) exitWith { call _fnc_hold; _status = "refused"; _detail = "working out a way to a catapult" };
                _answer params [["_free", []], ["_legs", []], ["_blocker", ""]];
                if !(_free isEqualType [] && {count _free > 4} && {count _legs > 0}) exitWith {
                    call _fnc_hold;
                    _status = "refused";
                    _detail = if (_blocker isEqualTo "") then { "no free catapult" } else { format ["the way to every free catapult is blocked, by a %1 among others", _blocker] };
                    _obj setVariable ["ALiVE_mil_ato_catapultBlocked", [time + CATAPULT_RETRY, _detail], false];
                };
                _free params ["_part", "_mem", "_dirOffset", "_anims", "_catPos"];

                // Too far to tow is a refusal, not a faster tow. Capping the
                // TIME while letting the distance grow is what turned a long
                // tow into a three kilometre drag at three hundred and
                // seventy five metres a second.
                // The height the aircraft is held at is TRACED, not taken
                // from the catapult's own memory point.
                //
                // The memory point sits at 23.70 on this ship and the plating
                // traces at 23.48, and setPosWorld at the memory point slid the
                // aircraft seven metres off the wire where setPosASL at the
                // traced height put it on it to the metre. Measured, five
                // placements side by side.
                private _catTop = ([_surface, "deckTop", [[_catPos select 0, _catPos select 1, 0], []]] call ALIVE_fnc_ATOSurface) select 0;
                if (_catTop < -9000) then { _catTop = _catPos select 2 };

                private _towDist = _obj distance2D _catPos;
                if (_towDist > CATAPULT_TOW_REACH) exitWith {
                    call _fnc_hold;
                    _status = "refused";
                    _detail = format ["%1 m is too far to tow to %2", round _towDist, _mem];
                };

                // The launch heading: the part's own heading less the
                // catapult's offset, less a further 180, brought back into 0
                // to 360 because SQF's remainder keeps the sign. The 180 is the
                // engine's own (fn_carrier01catapultlockto.sqf), and the old
                // module used it too.
                //
                // A USS Freedom and its parts face their STERN: the bow is at
                // model y minus 190, the landing threshold at plus 125, the
                // island on the starboard side at x minus 30. Leaving the 180
                // out pointed every jet aft, so it was towed round, run 250 m
                // down the deck the wrong way and shot off the stern. It still
                // flew, because of the kick below, which is why it read as
                // working when it was measured.
                private _launchDir = ((((getDir _part) - _dirOffset - 180) % 360) + 360) % 360;

                // On its way: its fuel back. One that turns out broken, which
                // an empty tank hides, is not towed: the table sees it now.
                [_logic, "apply", ["releaseHold", _obj, _home, []]] call MAINCLASS;
                if !(canMove _obj) exitWith { _status = "refused"; _detail = "it cannot fly" };

                // How long the way takes at the tow's own pace.
                private _towTime = 0;
                private _atW = getPosASL _obj;
                private _atD = getDir _obj;
                {
                    _x params ["_toW", "_toD"];
                    private _turnW = abs (((_toD - _atD) % 360 + 540) % 360 - 180);
                    _towTime = _towTime + (((_atW distance2D _toW) / CATAPULT_TOW_SPEED) max (_turnW / CATAPULT_TOW_TURN));
                    _atW = _toW; _atD = _toD;
                } forEach _legs;

                _pilot disableAI "MOVE";
                _obj engineOn true;
                _obj allowDamage false;
                // And whoever sits in it: a knock during the tow killed the
                // pilot of an aircraft that couldn't be damaged itself.
                private _spared = (crew _obj) select { isDamageAllowed _x };
                { _x allowDamage false } forEach _spared;
                // Stamped NOW, so the catapult is claimed from this moment
                // rather than from whenever the tow happens to arrive. Without
                // that there was a window of up to thirty seconds in which the
                // aircraft was still on its stand, nothing was near the
                // catapult, and a second aircraft was told the same catapult
                // was free.
                _obj setVariable ["ALiVE_mil_ato_catapultUntil", time + CATAPULT_WINDOW + ((_towTime - 30) max 0), false];
                _obj setVariable ["ALiVE_mil_ato_catapult", _mem, false];

                ["ALIVE_fnc_ATOEffect - %1 (%2) towed to %3 on %4, launch heading %5%6",
                    typeOf _obj, _tail, _mem, typeOf _part, round _launchDir,
                    if (count _legs > 1) then { format [", in %1 legs round what is in the way", count _legs] } else { "" }] call ALiVE_fnc_dump;

                // The sequence. It is the old module's launch, which worked,
                // with two things in front of it: the wings are unfolded,
                // because the engine's own catapult refuses a folded aircraft
                // and it costs nothing on one without folding wings, and the
                // aircraft is TOWED to the wire rather than set on it. A jet
                // on its stand is twenty to sixty metres from a catapult, so
                // at the engine's five metres a second that is four to twelve
                // seconds of visible movement rather than a jump, and it is
                // the same loop the pin needs anyway.
                [_obj, _pilot, _part, _anims, _catPos, _launchDir, _deckZ, _catTop, _legs, _spared, _surface, _ship, _answer] spawn {
                    params ["_obj", "_pilot", "_part", "_anims", "_catPos", "_launchDir", "_deckZ", "_catTop", "_legs", "_spared", "_surface", "_ship", "_plan"];

                    // Why the sequence may no longer proceed, asked at every
                    // step rather than once at the start.
                    //
                    // This used to ask only whether the hull was dead, and the
                    // three absolute refusals in front of the effect are
                    // evaluated ONCE. Everything that matters here happens over
                    // the next half minute. So a player who took a seat two
                    // seconds in was towed across the deck, pinned for six
                    // seconds where he could neither fly nor get out, and shot
                    // off the bow with his damage turned off. The table had
                    // already stopped asking; the running thread did not care.
                    // Teleporting an aircraft out from under somebody is the
                    // thing this module exists to stop.
                    // The blast deflector behind the catapult, up or down. A
                    // USS Freedom's are named on the catapult's own part and
                    // the engine's function moves them. A Nimitz's live on
                    // other deck parts and come as [part, source] pairs, moved
                    // the way the mod moves them, to phase one for up.
                    private _fnc_deflectors = {
                        params ["_up"];
                        if (count _anims == 0) exitWith {};
                        if ((_anims findIf { _x isEqualType [] }) > -1) then {
                            {
                                if (_x isEqualType [] && {!isNull (_x param [0, objNull])}) then {
                                    (_x select 0) animate [_x select 1, [0, 1] select _up];
                                };
                            } forEach _anims;
                        } else {
                            [_part, _anims, [0, 10] select _up] call BIS_fnc_Carrier01AnimateDeflectors;
                        };
                    };

                    private _fnc_stop = {
                        if (isNull _obj) exitWith { "the hull is gone" };
                        if (!alive _obj) exitWith { "the hull is dead" };
                        if (!local _obj) exitWith { "the hull moved to another machine" };
                        if (({alive _x && {isPlayer _x}} count (crew _obj)) > 0) exitWith { "somebody got in" };
                        if (isNull _pilot || {!alive _pilot}) exitWith { "the pilot is gone" };
                        ""
                    };

                    // And one way out, reached from every check, which puts
                    // back everything the sequence changed. The deflectors
                    // especially: they used to come down on the success path
                    // only, so a hull that died while pinned left that
                    // catapult's blast deflector standing up for the rest of
                    // the mission, and the next aircraft towed onto it was
                    // pinned inside raised geometry.
                    private _fnc_standDown = {
                        params ["_why"];
                        [false] call _fnc_deflectors;
                        { if (!isNull _x) then { _x allowDamage true } } forEach _spared;
                        if (!isNull _obj) then {
                            _obj allowDamage true;
                            _obj setVariable ["ALiVE_mil_ato_catapultUntil", nil, false];
                            _obj setVariable ["ALiVE_mil_ato_catapult", nil, false];
                        };
                        if (!isNull _pilot && {alive _pilot}) then { _pilot enableAI "MOVE" };
                        ["ALIVE_fnc_ATOEffect - the launch stood down: %1", _why] call ALiVE_fnc_dump;
                    };
                    // The way was clear when the tow set off. Since then a replacement
                    // may have been built on a stand beside it, or a jet put back on
                    // one: both lost jets to a tow that went on regardless (#1415).
                    // So whatever is new on the deck, or has moved, is looked for all
                    // the way, and only then is the rest of the way worked out again.
                    private _cut = "";
                    private _known = [];
                    private _knownAt = [];
                    private _fnc_onDeckNow = {
                        (nearestObjects [getPosASL _ship, ["Air", "LandVehicle"], CATAPULT_SHIP_NEAR]) select {
                            _x isNotEqualTo _obj && {abs (((getPosASL _x) select 2) - _deckZ) < 6}
                        }
                    };
                    private _fnc_know = { _known = call _fnc_onDeckNow; _knownAt = _known apply { getPosASL _x } };
                    private _fnc_look = {
                        params ["_from"];
                        private _new = (call _fnc_onDeckNow) select {
                            private _i = _known find _x;
                            _i < 0 || {((_knownAt select _i) distance (getPosASL _x)) > 1}
                        };
                        if (count _new == 0) exitWith {};
                        private _left = _legs select [_from, count _legs];
                        private _again = [_surface, "catapultFor", [_ship, _obj, "check", [_plan select 0, _left, "", false, _plan param [4, false]]]] call ALIVE_fnc_ATOSurface;
                        if (count (_again select 0) == 0) then {
                            _cut = format ["a %1 came into its way", typeOf (_new select 0)];
                        } else {
                            call _fnc_know;
                        };
                    };
                    call _fnc_know;
                    private _fnc_gone = { !(_cut isEqualTo "") || {!(([] call _fnc_stop) isEqualTo "")} };
                    // Stopped short: it is kept still where it is until the next time
                    // its launch is asked for, which holds it or finds it another way,
                    // and for two more seconds once it is held, while its engine runs
                    // down. At the height it stood at before the tow: the tow's own
                    // height is 0.3 m inside the deck of a USS Nimitz, and a jet let
                    // go there was pushed 1.7 m aside.
                    private _restZ = (getPosASL _obj) select 2;
                    private _fnc_wait = {
                        [_cut] call _fnc_standDown;
                        private _by = time + 8;
                        private _heldAt = -1;
                        private _here = getPosASL _obj;
                        if (abs (_restZ - (_here select 2)) < 1) then { _here set [2, _restZ] };
                        private _facing = getDir _obj;
                        waitUntil {
                            if (_heldAt < 0 && {(_obj getVariable ["ALiVE_mil_ato_heldFuel", -1]) >= 0}) then { _heldAt = time };
                            private _over = time > _by || {!(([] call _fnc_stop) isEqualTo "")}
                                || {_heldAt >= 0 && {time > _heldAt + 2}}
                                || {time < (_obj getVariable ["ALiVE_mil_ato_catapultUntil", -99999])}
                                || {(_obj distance _here) > 5};
                            if (!_over) then { _obj engineOn false; _obj setVelocity [0,0,0]; _obj setDir _facing; _obj setPosASL _here };
                            _over
                        };
                    };

                    private _aas = configFile >> "CfgVehicles" >> typeOf _obj >> "AircraftAutomatedSystems";
                    private _unfolded = getNumber (_aas >> "wingStateUnFolded");
                    { _obj animate [_x, _unfolded] } forEach (getArray (_aas >> "wingFoldAnimations"));

                    // The tow. Straight line at the aircraft's OWN height, so
                    // the frame the aircraft is standing in is the frame it
                    // arrives in: the deck is level and the catapult is on
                    // it. Position and heading each take as long as they
                    // need at the engine's pace, capped, and the aircraft is
                    // held level throughout because the surface normal over
                    // water answers about the sea.
                    // Above sea level, at the height the plating traces at,
                    // and set with setPosASL rather than setPosWorld.
                    //
                    // Taking the height from the AIRCRAFT was tried, and it
                    // meant an attempt on an aircraft that was not on the deck
                    // pinned it at its own altitude over the catapult, where
                    // the engine's launch, which fires only under a metre up,
                    // did nothing and the aircraft was released in mid-air.
                    private _target = [_catPos select 0, _catPos select 1, _catTop];
                    private _height = _catTop;
                    // One leg when nothing is in the way, which is the straight
                    // line this always was. More when it goes round something
                    // (catapultFor), each driven the same way.
                    {
                        if (call _fnc_gone) exitWith {};
                        _x params ["_legTo", "_legDir"];
                        if (_forEachIndex == (count _legs) - 1) then { _legTo = _target; _legDir = _launchDir };
                        private _startW = getPosASL _obj;
                        private _dist = (_startW distance2D _legTo) max 0.1;
                        private _dirStart = (getDir _obj) % 360;
                        private _dirDelta = (_legDir - _dirStart) % 360;
                        if (_dirDelta < -180) then { _dirDelta = _dirDelta + 360 };
                        if (_dirDelta > 180) then { _dirDelta = _dirDelta - 360 };
                        private _tMove = (_dist / CATAPULT_TOW_SPEED) min CATAPULT_TOW_MAX;
                        private _tTurn = ((abs _dirDelta) / CATAPULT_TOW_TURN) min CATAPULT_TOW_MAX;
                        private _leg = _forEachIndex;
                        private _lookAt = 0;
                        private _t0 = time;
                        private _towing = true;
                        while { _towing && {!(call _fnc_gone)} } do {
                            private _dt = time - _t0;
                            if (time >= _lookAt) then { _lookAt = time + CATAPULT_LOOK; [_leg] call _fnc_look };
                            if !(_cut isEqualTo "") exitWith {};
                            _dt = time - _t0;
                            _obj setVectorUp [0,0,1];
                            private _f = (_dt / _tMove) min 1;
                            _obj setPosASL [
                                (_startW select 0) + (((_legTo select 0) - (_startW select 0)) * _f),
                                (_startW select 1) + (((_legTo select 1) - (_startW select 1)) * _f),
                                _height
                            ];
                            if (_dt >= _tTurn) then {
                                _obj setDir _legDir;
                            } else {
                                _obj setDir (_dirStart + (_dirDelta * (_dt / _tTurn)));
                            };
                            _towing = (_dt < _tMove) || {_dt < _tTurn};
                            sleep 0.01;
                        };
                    } forEach _legs;
                    private _why = [] call _fnc_stop;
                    if !(_why isEqualTo "") exitWith { [_why] call _fnc_standDown };
                    if !(_cut isEqualTo "") exitWith { call _fnc_wait };
                    _obj setVelocity [0,0,0];

                    // From here on it is the old module's sequence, which is
                    // the one measured to work: deflectors up, then the
                    // aircraft pinned to the wire with its engine running,
                    // then the engine's own launch, then a kick if the
                    // engine's launch left it low, then the deflectors down
                    // and damage back on.
                    [true] call _fnc_deflectors;

                    _obj setFuel 1;
                    _obj engineOn true;
                    private _until = time + CATAPULT_PIN;
                    waitUntil {
                        if (!(call _fnc_gone)) then {
                            _obj setPosASL _target;
                            _obj setDir _launchDir;
                        };
                        (time >= _until) || {call _fnc_gone}
                    };
                    _why = [] call _fnc_stop;
                    if !(_why isEqualTo "") exitWith { [_why] call _fnc_standDown };
                    // And the last look, along the run ahead of it.
                    [(count _legs) - 1] call _fnc_look;
                    if !(_cut isEqualTo "") exitWith { call _fnc_wait };

                    // The pilot is given the controls back and pointed
                    // straight ahead AND UP.
                    //
                    // The height is the whole of it. This was first written
                    // aiming two thousand metres out at the height the aircraft
                    // was standing at, which on a deck is about zero, so the
                    // point was on the water: the jet flew level off the bow at
                    // the sea, stayed under the fifty metres that counts as
                    // airborne, and so never left LAUNCHING, which let the
                    // whole launch be asked for again from scratch.
                    //
                    // Issuing NOTHING was then tried, on the grounds that the
                    // old module issued nothing and relied on the take-off
                    // order already sitting on the group. Measured: with no
                    // sortie behind it there is no such order, and the jet left
                    // the wire with nowhere to go, coasted off the bow and was
                    // in the sea twenty seconds later, 243 m out at eleven
                    // metres above sea level doing nothing. Relying on an order
                    // that may or may not be there is the fault in both
                    // directions.
                    //
                    // So the point is built here, explicitly: two thousand
                    // metres down the launch heading at three hundred metres
                    // above the surface. That is an above-surface height
                    // because doMove takes one, and over water above-surface
                    // and above-sea-level are the same number. ENROUTE
                    // replaces it a tick or two later on a real sortie.
                    if (!isNull _pilot && {alive _pilot}) then {
                        _pilot enableAI "MOVE";
                        private _ahead = _obj getPos [2000, _launchDir];
                        _ahead set [2, 300];
                        _obj doMove _ahead;
                        _pilot doMove _ahead;
                    };

                    // Spawned, because it sleeps. It refuses a hull that is not
                    // local, which the LOCAL_ONLY refusal above already ruled out.
                    _obj setVariable ["ALiVE_mil_ato_catapultFailed", nil, false];
                    private _shot = [_obj, _launchDir] spawn BIS_fnc_AircraftCatapultLaunch;

                    // Eight tenths of a second, not two and two tenths.
                    //
                    // The catapults sit at model y minus sixty three and the
                    // bow is at minus a hundred and ninety, so an aircraft shot
                    // from one travels about a hundred and thirty metres ALONG
                    // the deck before it clears the ship. Measured at the old
                    // two and two tenths: twenty four metres above sea level
                    // against a deck at twenty three and a half, so it had
                    // spent that whole time flying half a metre above the
                    // plating at nearly five hundred kilometres an hour. The
                    // climb was arriving after the part of the launch that
                    // needed it, which is why the same code put a jet 1595 m
                    // clear on one run and in the sea on the next.
                    sleep 0.8;
                    // With an AI pilot the engine's script goes on for a second
                    // after the shot and sets the climb back to one metre a
                    // second every frame, so the push below was lost whenever
                    // that script had the last word. The jet then stays half a
                    // metre above the plating: from the aft catapult of a USS
                    // Freedom it then caught on the deck beside the forward one,
                    // in 4 of 17 shots measured, and could end on the bow or in
                    // the sea. The script's work is done once the jet is at its
                    // launch speed, so it ends here.
                    private _launchSpeed = (getNumber (configFile >> "CfgVehicles" >> typeOf _obj >> "CarrierOpsCompatability" >> "LaunchVelocity")) max 210;
                    private _shotBy = time + 1.4;
                    waitUntil { (speed _obj) >= _launchSpeed || {scriptDone _shot} || {time > _shotBy} || {call _fnc_gone} };
                    // An ended script can still run once more in the frame it is
                    // ended in, which took the climb away in 18 of 24 shots.
                    // So the push waits until two frames later.
                    if (!scriptDone _shot) then { terminate _shot };
                    private _frame = diag_frameNo;
                    waitUntil { diag_frameNo > _frame + 1 };
                    _why = [] call _fnc_stop;
                    if !(_why isEqualTo "") exitWith { [_why] call _fnc_standDown };
                    // Not going fast enough to fly after the shot: the
                    // measured kick, seventy forward and fifty up, exactly as
                    // the old module gave it.
                    //
                    // The gate is height, and the height is well clear of the
                    // deck. The vertical half of the kick is what makes the
                    // difference: the engine's shot gives real forward speed
                    // and almost no climb, so a jet that is not helped upward
                    // leaves the bow level at deck height and is in the water
                    // seconds later.
                    //
                    // Measured three ways. With the kick: 409 km/h at 104
                    // metres four seconds out, 1980 m from the ship at 434
                    // km/h, alive. Gated on airspeed instead, so that a jet
                    // already doing over two hundred was NOT helped: in the sea
                    // 349 m out, destroyed. Gated on the old module's twenty
                    // four metres above sea level: a coin toss, because this
                    // deck is at twenty three and a half and the aircraft
                    // starts on it.
                    //
                    // Sixty is the figure because it is far enough above any
                    // deck that the deck cannot sit on the line, and low enough
                    // that an aircraft which is genuinely climbing away is left
                    // alone. The second clause catches one that is high but
                    // sinking.
                    private _aslNow = (getPosASL _obj) select 2;
                    private _velNow = velocity _obj;
                    if (_aslNow < 60 || {(_velNow select 2) < 2}) then {
                        // ADDED to what the aircraft already has, which is the
                        // old module's measured kick and is kept for a reason.
                        //
                        // Setting the velocity outright was tried instead, on
                        // the grounds that it removes the run to run variance
                        // in what the engine's launch gives. It made things
                        // worse, nought out of three, and the diagnostic said
                        // why: the aircraft was already doing 294 km/h at
                        // twenty four metres with a rate of plus one, which is
                        // a sound launch, and an absolute set to a twelve metre
                        // climb replaced a fifty metre one. Fifty metres a
                        // second of climb, even for a second, is what buys the
                        // altitude to clear the water while the pilot takes
                        // over. That is the whole point of it.
                        private _dir = direction _obj;
                        private _vel = velocity _obj;
                        _obj setVelocity [
                            (_vel select 0) + (sin _dir * 70),
                            (_vel select 1) + (cos _dir * 70),
                            (_vel select 2) + 50
                        ];
                        ["ALIVE_fnc_ATOEffect - %1 off the wire was %2 m up at %3 km/h, rate %4; set to a climb",
                            typeOf _obj, round _aslNow, round (speed _obj), round (_velNow select 2)] call ALiVE_fnc_dump;
                    } else {
                        ["ALIVE_fnc_ATOEffect - %1 off the wire was %2 m up at %3 km/h, rate %4; left alone",
                            typeOf _obj, round _aslNow, round (speed _obj), round (_velNow select 2)] call ALiVE_fnc_dump;
                    };

                    // Damage stays off until the aircraft is actually flying,
                    // not for a fixed four seconds.
                    //
                    // A jet dips towards the water after the shot before it
                    // starts climbing, and with damage back on a graze kills
                    // it. On a fixed timer that made the whole launch a coin
                    // toss: the same code flew to 1401 m at 467 km/h on one run
                    // and was in the sea 476 m out on the next. The module
                    // already does it this way when it sets an aircraft down on
                    // a stand, and for the same reason.
                    //
                    // Clear means a hundred metres up and moving like an
                    // aircraft. If it never gets there, the deflectors still
                    // come down and the catapult is still released, but damage
                    // is left off and that is said out loud, exactly as the
                    // placing does.
                    private _clearBy = time + 25;
                    //
                    // One that has come to rest isn't waited for any longer.
                    private _flying = false;
                    private _still = 0;
                    while { !_flying && {_still < 3} && {time < _clearBy} && {!(call _fnc_gone)} } do {
                        sleep 1;
                        _flying = ((getPosASL _obj) select 2) > 100 && {(speed _obj) > 250};
                        private _low = ((getPosASL _obj) select 2) < (_deckZ - 6);
                        _still = if (vectorMagnitude (velocity _obj) < ([CATAPULT_STILL, CATAPULT_ADRIFT] select _low)) then { _still + 1 } else { 0 };
                    };
                    _why = [] call _fnc_stop;
                    if !(_why isEqualTo "") exitWith { [_why] call _fnc_standDown };

                    if (_flying) then {
                        // The same stand-down as every failure path, because a
                        // finished launch and an abandoned one have to leave
                        // the catapult in the same state.
                        _obj setVariable ["ALiVE_mil_ato_catapultFails", nil, false];
                        ["the launch finished"] call _fnc_standDown;
                    } else {
                        [false] call _fnc_deflectors;
                        { if (!isNull _x) then { _x allowDamage true } } forEach _spared;
                        _obj setVariable ["ALiVE_mil_ato_catapultUntil", nil, false];
                        _obj setVariable ["ALiVE_mil_ato_catapult", nil, false];
                        // The deck level it was shot from, for the next time it is
                        // asked to launch: at rest below that, it is lost.
                        _obj setVariable ["ALiVE_mil_ato_catapultFailed", _deckZ, false];
                        private _below = ((getPosASL _obj) select 2) < (_deckZ - 6);
                        if (_still > 2 && {_below}) then { _obj setVariable ["ALiVE_mil_ato_catapultLost", true, false] };
                        // At rest on the deck: one more try, then it is taken out
                        // of service, so that it can't keep the deck for good.
                        if (_still > 2 && {!_below}) then {
                            private _fails = (_obj getVariable ["ALiVE_mil_ato_catapultFails", 0]) + 1;
                            _obj setVariable ["ALiVE_mil_ato_catapultFails", _fails, false];
                            if (_fails > 1) then {
                                _obj allowDamage true;
                                ["ALIVE_fnc_ATOEffect - %1 (%2) can't be launched again after its catapult shot failed; back to its stand and out of service",
                                    typeOf _obj, _obj getVariable ["ALiVE_mil_ato_tail", "no tail"]] call ALiVE_fnc_dump;
                            };
                        };
                        ["ALIVE_fnc_ATOEffect - %1 never got established after its launch (%2 m up, %3 km/h); damage left off",
                            typeOf _obj, round ((getPosASL _obj) select 2), round (speed _obj)] call ALiVE_fnc_dump;
                    };
                };

                _detail = _mem;
            };

            // ---- the hook ---------------------------------------------------
            // Drops the arrestor hook and hands the arrest to the engine, which
            // waits until the aircraft is on the deck and within reach of the
            // wire and then slows it. Idempotent against itself through the
            // flag, and against the aircraft's own config landing handler
            // (vanilla jets drop the hook themselves on an airport approach)
            // because animating a hook that is already down moves nothing.
            //
            // The engine's wait has no timeout: it ends when the hook is
            // raised, the hull dies, or the aircraft touches down. So
            // releaseApproach raises a hook this put out, which is what ends
            // that thread on an approach that never landed.
            case "tailhook": {
                private _cfg = configFile >> "CfgVehicles" >> typeOf _obj;
                if (getNumber (_cfg >> "tailHook") == 0) exitWith {
                    _status = "refused"; _detail = "no hook on this aircraft";
                };
                private _list = getArray (_cfg >> "CarrierOpsCompatability" >> "ArrestHookAnimationList");
                private _states = getArray (_cfg >> "CarrierOpsCompatability" >> "ArrestHookAnimationStates");
                if (count _list == 0) exitWith {
                    _status = "refused"; _detail = "this aircraft has no hook to animate";
                };
                // States are [down, caught, up], the engine's own order.
                private _down = _states param [0, 0];
                private _first = _list param [0, ""];

                // Is the hook DOWN, asked of the hook.
                //
                // This used to read a flag this module had set, and the engine
                // raises the hook on its own in three places: when an aircraft
                // touches down with no wire in reach, which is a bolter; at the
                // end of every arrest; and through the aircraft's own
                // landing-cancelled handler. After a bolter the flag still said
                // out, so every following tick answered "nothing to do" and the
                // go-around was flown hook up with the wire never catching. The
                // observer's own rule applies here: nothing downstream should
                // have to trust a flag somebody set earlier and forgot to clear.
                //
                // The phase is the engine's own test for this.
                if ((_obj animationPhase _first) < ((_down + 0.1) max 0.1)) exitWith {
                    _matched = true; _detail = "hook already down";
                };

                { _obj animate [_x, _down] } forEach _list;

                // The arrest thread is only started when the aircraft does not
                // already start one for itself. A vanilla jet carries a landing
                // event handler that spawns the engine's arrest on any
                // engine-driven approach, which is exactly what this module's
                // own landing order produces. Two threads then run the same
                // deceleration loop on one hull, and the first arrest slows it
                // at twice the rate the config asks for.
                private _ownHandler = getText (_cfg >> "EventHandlers" >> "landing");
                if (_ownHandler isEqualTo "") then {
                    [_obj] spawn BIS_fnc_aircraftTailhook;
                };

                // The flag is kept, but only to record that THIS module put the
                // hook out, so the approach being given back knows to raise it.
                // It is never read as "is the hook down" again.
                _obj setVariable ["ALiVE_mil_ato_hookOut", true, false];
                _detail = if (_ownHandler isEqualTo "") then { "hook out" } else { "hook out, the aircraft arrests itself" };
            };

            case "land": {
                private _mode = _extra param [0, "LAND"];
                private _grp = group (driver _obj);
                if (isNull _grp) then { _status = "refused"; _detail = "no group" }
                else { _obj land _mode };
            };

            case "taxiTo": { _detail = "taxi not modelled in this pass"; };

            // Everything a landing needs, kept simple for a helicopter: tell it
            // to come down. Planes and decks get their own handling later.
            // The one that puts a helicopter on a chosen spot. land "LAND" sets
            // the intent to come down, landAt names WHERE, and it needs an
            // object because this engine has no landing waypoint type. Both
            // together are what the old module used and what logistics still
            // uses at every one of its landing sites.
            // Brings a PLANE down, which the pad approach cannot do.
            //
            // Every aircraft used to be aimed at its own parking stand, and a
            // stand is twelve metres across. Measured on Stratis, all three
            // given the same approach from 900 m out at 120 m, the order
            // re-issued every two seconds exactly as the table does it:
            //
            //   helicopter   came down 2 m from its stand, alive
            //   jet          overflew at 24 m, climbed away, DESTROYED 1649 m out
            //   VTOL         139 km/h at three metres, DESTROYED
            //
            // So every fixed-wing aircraft this module owned was destroyed on
            // its way home, and nothing caught it because the landing checks
            // only ever flew a helicopter.
            //
            // The engine has a primitive for this and it works. The same two
            // airframes given the airport flew the circuit and came down on the
            // runway alive, in 106 and 126 seconds. It is exactly wrong for a
            // helicopter, which under the same order hovered at 116 m, two
            // kilometres out, indefinitely: the two kinds need opposite orders
            // and each one's correct order is the other's failure.
            case "landOnRunway": {
                private _surface = _extra param [0, []];
                private _tail = _extra param [1, ""];

                private _grp = group (driver _obj);
                if (isNull _grp) exitWith { _status = "refused"; _detail = "no group" };

                // The airport is taken from the HOME, not from where the
                // aircraft happens to be: a jet that wandered on its way back
                // should come home, not to whatever field it drifted over.
                private _from = _home param [0, []];
                if (!(_from isEqualType []) || {count _from < 2}) then { _from = getPosATL _obj };
                private _airportID = -1;
                if (!isNil "ALiVE_fnc_getNearestAirportID") then {
                    private _got = [_from] call ALiVE_fnc_getNearestAirportID;
                    if (_got isEqualType 0) then { _airportID = _got };
                };
                // A plane that had to leave from a field away from its stand (farTakeoff) comes back to that field,
                // not to the nearest one, which can be the enemy's; it is put back on its stand once it is down.
                private _departed = _obj getVariable ["ALiVE_mil_ato_departAirport", -1];
                if (_departed isEqualType 0 && {_departed >= 0}) then { _airportID = _departed };
                if (_airportID < 0) exitWith { _status = "refused"; _detail = "no airport to land at" };

                private _aimedAt = _grp getVariable ["ALiVE_mil_ato_runwayAimedAt", -1];
                if !(_aimedAt isEqualType 0) then { _aimedAt = -1 };

                if (_aimedAt < 0) then {
                    // The chain goes first. A pending waypoint outranks a
                    // landing order, which is how an approach was lost before.
                    private _wps = waypoints _grp;
                    for "_i" from (count _wps - 1) to 0 step -1 do { deleteWaypoint [_grp, _i] };
                    _grp setVariable ["ALiVE_mil_ato_orders", nil, false];
                    _grp setVariable ["ALiVE_mil_ato_landing", true, false];
                    // And the direct move that came with it. Every chain is given
                    // as a doMove to its first point as well as waypoints, and
                    // deleting the waypoints leaves the move standing. A VTOL
                    // lands with it still pending and flies off to finish it:
                    // measured on Stratis, a Blackfish given the return chain
                    // and then this landing touched down, still under MOVE to
                    // the approach fix, and was 176 and 240 m up again within a
                    // minute and a half, one of them 7.5 km away. On LAN one was
                    // put down 48 km out. doStop on the pilot first, and both
                    // Blackfish types stayed down (53 and 56 m of roll).
                    private _pilot = driver _obj;
                    private _wasCmd = currentCommand _pilot;
                    if !(_wasCmd isEqualTo "") then {
                        private _wasTo = (expectedDestination _pilot) param [0, []];
                        doStop _pilot;
                        ["ALIVE_fnc_ATOEffect - %1 (%2) landing on the runway, its '%3' order to %4 cancelled first",
                            typeOf _obj, _tail, _wasCmd, if (_wasTo isEqualType [] && {count _wasTo > 1}) then { _wasTo apply { round _x } } else { "nowhere" }] call ALiVE_fnc_dump;
                    };
                };

                // Quiesced on every tick, not only when the order is given: a
                // pilot with evasion and targeting live ignores a landing order
                // outright, this aircraft has just spent its sortie on a search
                // and destroy waypoint, and the engine turns evasion back on by
                // itself over a circuit that can run four minutes.
                [_grp] call _fnc_quiesce;

                // Never re-aimed while it is low and coming down: that is the
                // final approach, and a re-aim there sends it round again inside
                // the extension it was given for being on final. A plane still
                // high when the time is up has dropped its circuit and is sent
                // again as before.
                private _onFinal = (((getPosATL _obj) select 2) < 300) && {((velocity _obj) select 2) < 0};
                if (_aimedAt < 0 || {((time - _aimedAt) > RUNWAY_CIRCUIT_REAIM) && {!_onFinal}}) then {
                    // "NONE" first, to clear any standing landing order, then
                    // the airport. This is the pair that was measured working;
                    // land "LAND" is the helicopter's order and it is what
                    // destroyed these aircraft.
                    _obj land "NONE";
                    _obj landAt _airportID;
                    _grp setVariable ["ALiVE_mil_ato_runwayAimedAt", time, false];
                    _detail = format ["sent to airport %1", _airportID];
                } else {
                    _detail = format ["on the circuit for airport %1, %2 s",
                        _airportID, round (time - _aimedAt)];
                };
            };

            case "landAtPad": {
                private _surface = _extra param [0, []];
                private _tail = _extra param [1, ""];
                if (_surface isEqualTo []) exitWith { _status = "refused"; _detail = "no surface" };

                private _grp = group (driver _obj);
                if (isNull _grp) exitWith { _status = "refused"; _detail = "no group" };

                // Clear the approach chain first. A pending waypoint or move
                // competes with the landing and wins, which is how one aircraft
                // stopped dead and hovered rather than coming down.
                private _wps = waypoints _grp;
                for "_i" from (count _wps - 1) to 0 step -1 do { deleteWaypoint [_grp, _i] };
                _grp setVariable ["ALiVE_mil_ato_orders", nil, false];

                // Arrive over the stand FIRST, then come down. That order is the
                // whole of this and it is taken from the one landing sequence in
                // this codebase that demonstrably works.
                //
                // Neither landing command will travel. landAt holds an
                // aircraft over a pad and never descends; land "LAND" brings
                // one down where it already is. So whichever is used, the
                // aircraft has to be over its stand BEFORE either is issued,
                // and getting it there is this module's own work.
                //
                // Logistics reaches the same arrangement from the other end: it
                // waits until the aircraft has arrived and then creates a pad
                // directly beneath it, so the landing never has anywhere to go.
                //
                // This module has to put the aircraft on an ASSIGNED stand
                // rather than wherever it happens to be, so the arriving is ours
                // to do. Everything after the arrival is logistics' sequence.
                //
                // What that replaces, and why each piece went:
                //
                //   Committing at five hundred metres. It released the height
                //   floor while the aircraft was still half a kilometre out, so
                //   every descent was the floor letting it sink rather than the
                //   landing placing it. Measured settling 26 to 38 m from the
                //   pad with both painted pads clearly visible alongside.
                //
                //   flyInHeight 0. It does land promptly, and wherever it
                //   happens to be: one came down on a hillside two kilometres
                //   out. Logistics never uses it to land and neither does this.
                //
                //   Steering with doMove while landing. A pending doMove is a
                //   direct command and outranks landAt, so every aim was
                //   discarded while the aircraft orbited its own move
                //   destination. Measured 259 m out, command still MOVE, no
                //   waypoints, 197 km/h in a circle. Here the steering STOPS at
                //   the moment of commitment, and by then the move has completed
                //   by arriving rather than by being cancelled, so nothing is
                //   left pending to outrank the landing.
                //
                // What counts as overhead is set below, loose enough that an
                // aircraft circling its pad reaches it. landAt closes what is
                // left, and whatever it still leaves is what placeOnSlot tidies
                // once the wheels are down.
                private _stand = _home select 0;
                private _dPad = _obj distance2D _stand;
                private _agl = (getPosATL _obj) select 2;
                private _spd = abs (speed _obj);
                private _committed = _grp getVariable ["ALiVE_mil_ato_landing", false];

                // ---- a VTOL ---------------------------------------------------
                // Comes down on its stand in VTOL mode by its own landing, flying
                // to the stand at 100 m and told to land once within 600 m, and
                // is never given landAt. Measured on Stratis, DAO_Gunship_B and
                // B_T_VTOL_01_armed_F from 2.2 km after the return chain:
                //
                //   the helicopter approach below (down to 30 m, limited speed,
                //   commit within 150 m, 150 m up, 120 km/h): never slow enough
                //   to commit, destroyed 3 of 3 at 169 to 432 km/h;
                //   landAt its pad: both flew straight off at 537 km/h and were
                //   33 km out four minutes later, and a landAt given as it came
                //   down sent it up again after it had landed;
                //   told only to fly to the stand: it arrived and flew on, 33 km
                //   out at 470 km/h;
                //   land "LAND" once within 600 m: down 0 to 4 m from its stand in
                //   about 100 s, with a decoy pad 70 m away never chosen.
                if ((_obj isKindOf "Plane") && {getNumber (configFile >> "CfgVehicles" >> typeOf _obj >> "vtol") != 0}) exitWith {
                    // The stand's own pad, so the nearest pad is the right one.
                    private _padV = [_surface, "padFor", [_home, _tail]] call ALIVE_fnc_ATOSurface;
                    if (isNull _padV) exitWith { _status = "refused"; _detail = "no pad" };
                    [_grp] call _fnc_quiesce;
                    private _firstV = (_grp getVariable ["ALiVE_mil_ato_landingSince", -1]) < 0;
                    if (_firstV) then {
                        _grp setVariable ["ALiVE_mil_ato_landingSince", time, false];
                    };
                    _obj flyInHeight 100;
                    if (!_committed) then {
                        // Never told to land on its first tick, however near. The
                        // move to its stand has to be the order it lands with: its
                        // return orders gave it a move to a point 800 m out, still
                        // pending, and a VTOL that lands with a move pending flies
                        // off to finish it (see the runway landing). Every measured
                        // landing had the move to its stand given first.
                        if (_dPad < 600 && {!_firstV}) then {
                            _obj land "LAND";
                            _grp setVariable ["ALiVE_mil_ato_landing", true, false];
                            _grp setVariable ["ALiVE_mil_ato_landingAimedAt", time, false];
                            _detail = format ["VTOL told to come down %1 m out, %2 m up", round _dPad, round _agl];
                        } else {
                            (driver _obj) doMove _stand;
                            _detail = format ["VTOL inbound %1 m, %2 m up, %3 km/h", round _dPad, round _agl, round _spd];
                        };
                    } else {
                        // Told again every 35 s while it is still up, as the
                        // helicopter's landing is.
                        private _aimedAtV = _grp getVariable ["ALiVE_mil_ato_landingAimedAt", -1];
                        if ((time - _aimedAtV) > 35 && {_agl > 2}) then {
                            _obj land "LAND";
                            _grp setVariable ["ALiVE_mil_ato_landingAimedAt", time, false];
                            _detail = format ["VTOL told again to come down, %1 m out, %2 m up", round _dPad, round _agl];
                        } else {
                            _detail = format ["VTOL landing, %1 m out, %2 m up", round _dPad, round _agl];
                        };
                    };
                    [_grp, _obj, _stand, _tail, _detail] call _fnc_stallSay;
                };

                // Arriving is being low, slow and over the stand, not merely
                // being near it on the map.
                //
                // Measured with a horizontal test alone: the aircraft closed
                // from 900 m to 26 m, committed there while still 150 m up and
                // doing 199 km/h, and flew straight over the top. Committing
                // also stops the steering, so from that moment it had no order
                // at all and drifted back out to 257 m, climbing to 203 m as the
                // engine returned it to its cruise height. landAt issued no
                // command throughout, which is what landAt does when the pad is
                // not underneath the aircraft.
                //
                // Loose on purpose, because a gate the aircraft cannot satisfy is
                // worse than one that lets it commit early. It was sixty metres
                // out, sixty up and forty km/h, and an RHS AH-64D sent home came
                // in too fast, flared 300 m up over its pad and then looped it 21
                // to 257 m out at 34 to 109 km/h, never inside all three on the
                // same tick, for as long as it was let; capping its speed on the
                // way in did not slow it. Committed within 150 m and under 150 m
                // up, the landing below (land "LAND", then landAt the stand's own
                // helipad) took it straight down: four Apache approaches down in
                // 73 to 87 s, 2 to 4 m off, two Blackfoot in 79 and 91 s, 6 and
                // 1 m off, committing at 72 to 93 km/h. Held under 120 km/h all
                // the same, for the overflight above that committed at 199.
                // A helicopter coming back to a deck keeps the gate it had: the
                // looser one was measured on land stands only.
                private _overhead = if (count _home > 2 && {(_home select 2) isEqualTo "deck"}) then {
                    _dPad < 60 && {_agl < 60} && {_spd < 40}
                } else {
                    _dPad < 150 && {_agl < 150} && {_spd < 120}
                };

                // ---- transit ---------------------------------------------
                // Still on the way in, so fly to the stand and say nothing about
                // landing. Slowed for the last stretch: it arrives at 280 km/h,
                // which is 155 metres a second, so between two ticks it crossed
                // from 768 m out to 107 m and the arrival gate never saw
                // anything in between. Arriving fast is also what made it
                // overshoot the stand.
                if (!_committed && {!_overhead}) exitWith {
                    // The clock for the stall line starts here, at the first
                    // approach tick.
                    if ((_grp getVariable ["ALiVE_mil_ato_landingSince", -1]) < 0) then {
                        _grp setVariable ["ALiVE_mil_ato_landingSince", time, false];
                    };
                    // Quiesced on the way in, not only once it is over the
                    // stand: the return chain leaves the crew aware and ready
                    // to turn and fight on the way in.
                    [_grp] call _fnc_quiesce;
                    // Come down ON THE WAY IN rather than arriving at cruise
                    // height and then diving. Tapered early because it closes
                    // the last three hundred metres in four seconds: setting a
                    // lower height only inside that radius left no time to use
                    // it, and the aircraft arrived a hundred and fifty metres up.
                    _obj flyInHeight (switch (true) do {
                        case (_dPad > 1000): {100};
                        case (_dPad > 400):  {60};
                        default              {30};
                    });
                    // Slowed from well out, for the same reason. At 277 km/h it
                    // covers 77 metres a second, so it overshoots the stand
                    // before any arrival test can see it there.
                    if (_dPad < 800) then { _grp setSpeedMode "LIMITED" };
                    (driver _obj) doMove _stand;
                    _detail = format ["inbound %1 m, %2 m up, %3 km/h",
                        round _dPad, round _agl, round _spd];
                    [_grp, _obj, _stand, _tail, _detail] call _fnc_stallSay;
                };

                // ---- overhead --------------------------------------------
                // Latched, so an aircraft that drifts back outside the radius
                // while it is coming down is not sent round again.
                // Arrived. The pad goes ON THE STAND, which is where the
                // aircraft is meant to end up.
                //
                // Putting it beneath the aircraft instead was tried, on the
                // grounds that logistics does that and logistics works. It does
                // work, at 2 m, but not for the reason it appeared to: the
                // aircraft moved forty metres AWAY from that pad while coming
                // down, pulled onto the stand by the transit order it had not
                // finished. The pad beneath was doing nothing. Logistics puts
                // its pad underneath because it is content to land wherever it
                // arrived; this module is not.
                //
                // On the stand, the two orders pull the same way: landAt has
                // very strong horizontal authority, measured holding an
                // aircraft at 0 m over its pad for a full minute, so aiming it
                // at the stand closes the last forty metres that steering will
                // not.
                private _pad = [_surface, "padFor", [_home, _tail]] call ALIVE_fnc_ATOSurface;
                if (isNull _pad) exitWith { _status = "refused"; _detail = "no pad" };

                if (!_committed) then {
                    _grp setVariable ["ALiVE_mil_ato_landing", true, false];
                    _grp setVariable ["ALiVE_mil_ato_landingAimedAt", -1, false];
                    // Kept from the first approach tick when there was one, and
                    // the stall line is not re-armed here: releaseApproach and
                    // retryLanding clear both at the end of every approach.
                    if ((_grp getVariable ["ALiVE_mil_ato_landingSince", -1]) < 0) then {
                        _grp setVariable ["ALiVE_mil_ato_landingSince", time, false];
                    };
                };

                // Quiesce and aim, on a timer rather than every tick.
                //
                // The quiesce is not optional and logistics wrote down why: a
                // pilot with evasion and targeting live ignores landAt outright,
                // banking away and climbing instead of coming down. It matters
                // more here, because this aircraft has just spent its whole
                // sortie on a search-and-destroy waypoint and so is in combat
                // behaviour by definition. It is re-done with every re-aim,
                // because the engine turns evasion back on by itself.
                //
                // Every tick was wrong. Re-issuing landAt restarts the approach,
                // so at one call every two seconds the aircraft never got far
                // enough into one to finish it. Logistics re-issues every
                // thirty-five seconds, so that is the interval used here.
                private _aimedAt = _grp getVariable ["ALiVE_mil_ato_landingAimedAt", -1];
                private _held = _grp getVariable ["ALiVE_mil_ato_landingHeld", false];
                if (_aimedAt < 0 || {(time - _aimedAt) > 35}) then {
                    [_grp] call _fnc_quiesce;
                    // Both orders, in this order, and the order matters.
                    //
                    // land "LAND" is the one that actually brings a helicopter
                    // down. landAt does not: it holds one dead centre over the
                    // pad at whatever height it already has, indefinitely.
                    // Measured, four aircraft side by side, each hovering 45 m
                    // over its own pad, quiesced, held for a minute:
                    //
                    //   landAt alone            never came down. 53 m up,
                    //                           0 m from the pad, stable.
                    //   landAt + flyInHeight 0  down, 17 m out.
                    //   flyInHeight 0 alone     down, 12 m out.
                    //   land "LAND"             down, 5 m out.
                    //
                    // So they do different jobs, and neither name says which:
                    // landAt is a station-keeper with perfect horizontal
                    // accuracy and no vertical effect, and land "LAND" is the
                    // landing. Used together, land "LAND" first to start the
                    // descent and landAt second to hold the centre while it
                    // happens, the aircraft comes down 1 m from the pad against
                    // 2 m for land "LAND" on its own and 7 m for both issued in
                    // the same breath.
                    //
                    // land "LAND" was ruled out here once, on the grounds that
                    // it means come down HERE and immediately and so freezes an
                    // aircraft wherever it happens to be. That is true, and it
                    // is why it is wrong as an APPROACH order and right as an
                    // ARRIVAL one. By this point the aircraft is already
                    // hovering over its stand, so here is where it should come
                    // down.
                    // The descent first, ALONE, and the centring a few
                    // seconds later. Issued in the same breath the two fight:
                    // the aircraft came down and then wandered 26 m off the
                    // pad, worse than either order on its own. Six seconds
                    // apart, in this order, is the 1 m result.
                    _obj land "LAND";
                    _grp setVariable ["ALiVE_mil_ato_landingAimedAt", time, false];
                    _grp setVariable ["ALiVE_mil_ato_landingHeld", false, false];
                    _detail = format ["coming down from %1 m, %2 m up", round _dPad, round _agl];
                } else {
                    if (!_held && {(time - _aimedAt) >= 5}) then {
                        // Already on the way down. Hold the centre while it is.
                        _obj landAt _pad;
                        _grp setVariable ["ALiVE_mil_ato_landingHeld", true, false];
                        _detail = format ["centring at %1 m, %2 m up", round _dPad, round _agl];
                    } else {
                        _detail = format ["landing from %1 m, %2 m up", round _dPad, round _agl];
                    };
                };

                // Still up two minutes after it was first told to land: said
                // once, with everything that could be holding it.
                [_grp, _obj, _stand, _tail, _detail] call _fnc_stallSay;
            };

            // ---- a plane coming back to a ship --------------------------------
            // The plane's equivalent of landAtPad, re-issued every tick by the
            // table. A jet cannot be brought down on a pad: landAtPad's arrival
            // gate wants it slow and low over the pad, which a jet cannot be.
            // Its approach is the engine's own, aimed at the airport object the
            // carrier carries, and its arrival is the wire.
            //
            // Nothing here slows it or sets a height. A jet held to a landing
            // pace stalls, and the engine flies a carrier approach on its own
            // once it has been told where the airport is. Both landing orders
            // are given, in this order, because that is what the old module
            // did for carriers: land "LAND" is the intent to come down, landAt
            // names where, in the object form so no airport id arithmetic is
            // needed. Re-issued every thirty-five seconds rather than every
            // tick, for landAtPad's reason: re-issuing restarts the approach.
            case "deckRecover": {
                private _surface = _extra param [0, []];
                private _tail = _extra param [1, ""];
                if (_surface isEqualTo []) exitWith { _status = "refused"; _detail = "no surface" };

                private _grp = group (driver _obj);
                if (isNull _grp) exitWith { _status = "refused"; _detail = "no group" };

                private _ship = [_surface, "carrierFor", _home param [3, []]] call ALIVE_fnc_ATOSurface;
                if (isNull _ship) exitWith { _status = "refused"; _detail = "no carrier" };

                // The DynamicAirport_01_F the carrier carries. The hull's own
                // config has no landing data at all; deckGeometry finds the
                // lines to keep clear the same way.
                private _airObj = (nearestObjects [getPosASL _ship, ["AirportBase"], 400]) param [0, objNull];
                if (isNull _airObj) exitWith { _status = "refused"; _detail = "carrier has no airport" };

                private _committed = _grp getVariable ["ALiVE_mil_ato_landing", false];
                if (!_committed) then {
                    // Clear the chain first, as landAtPad does: a pending
                    // waypoint or move competes with the landing and wins.
                    private _wps = waypoints _grp;
                    for "_i" from (count _wps - 1) to 0 step -1 do { deleteWaypoint [_grp, _i] };
                    _grp setVariable ["ALiVE_mil_ato_orders", nil, false];
                    // Any standing landing order is cleared by the aim below
                    // rather than here. Clearing it here as well meant it was
                    // issued and then contradicted twenty lines later in the
                    // same call, so the "start clean" step did nothing.
                    _grp setVariable ["ALiVE_mil_ato_landing", true, false];
                    _grp setVariable ["ALiVE_mil_ato_landingAimedAt", -1, false];
                };

                private _dShip = _obj distance2D _ship;
                private _up = [_obj, _home] call _fnc_up;
                private _aimedAt = _grp getVariable ["ALiVE_mil_ato_landingAimedAt", -1];
                if !(_aimedAt isEqualType 0) then { _aimedAt = -1 };

                // Once, and then left alone for three minutes.
                //
                // Two things were wrong here and both are measured. The
                // interval was thirty five seconds, which is right for a
                // helicopter being re-centred over a pad and wrong for an
                // aircraft flying a circuit: a jet takes 106 seconds to fly one
                // and a VTOL 126, and re-issuing the order starts the circuit
                // again, so at thirty five seconds it was restarted three times
                // over and never completed.
                //
                // And it issued land "LAND" together with landAt. This file
                // already records, eighty lines above, that the two issued in
                // the same breath fight and come out worse than either alone.
                // Worse than that, land "LAND" means come down HERE and it is
                // the helicopter's order: given to a plane it destroyed every
                // one it was given, at the airfield and presumably at sea. The
                // pair that was measured landing a plane is land "NONE" to
                // clear any standing order, then the airport.
                if (_aimedAt < 0 || {(time - _aimedAt) > RUNWAY_REAIM}) then {
                    // The same quiesce as landAtPad, for the same reason: a
                    // pilot with evasion and targeting live ignores a landing
                    // order outright, and the engine turns evasion back on by
                    // itself, so it is re-done with every re-aim.
                    [_grp] call _fnc_quiesce;
                    _obj land "NONE";
                    _obj landAt _airObj;
                    _grp setVariable ["ALiVE_mil_ato_landingAimedAt", time, false];
                    ["ALIVE_fnc_ATOEffect - %1 (%2) sent to %3's deck, %4 m out",
                        typeOf _obj, _tail, typeOf _ship, round _dShip] call ALiVE_fnc_dump;
                };

                // The hook, every tick. Its answer is taken apart rather than
                // passed through: _result is assembled AFTER the switch, so
                // assigning it here would be thrown away, the trap that once
                // made three refusals report success.
                private _h = [_logic, "apply", ["tailhook", _obj, _home, []]] call MAINCLASS;
                private _hook = _h param [2, ""];

                // A Nimitz's wires are its own. The game's arrest, which the
                // hook above starts or the aircraft starts for itself, only
                // knows a USS Freedom's, so a jet flew the approach, touched
                // down and rolled off the bow: measured three times, the wreck
                // 190 to 217 m forward of the deck centre. The mod's own arrest
                // is started instead, once per approach (it marks the aircraft
                // with NimitzTailhook while it runs). It waits for the
                // touchdown beside its arrestor, brakes the aircraft to a stop
                // and then holds it still until the hook is raised, which
                // releaseApproach does. The mod's arrest finds its arrestor by
                // asking for the carrier nearest the player, so with two
                // Nimitz in one mission it may watch the other one's wires.
                if (!isNil "TTT_fnc_arrest"
                    && {!isNull (_ship getVariable ["jdgNimArrestor", objNull])}
                    && {isNil {_obj getVariable "NimitzTailhook"}}) then {
                    [_obj, false] spawn TTT_fnc_arrest;
                    _obj setVariable ["ALiVE_mil_ato_nimitzArrest", true, false];
                    _hook = _hook + ", the Nimitz arrest armed";
                };
                _detail = format ["approach %1 m out, %2 m up, %3", round _dShip, round _up, _hook];
            };

            // The approach is over, however it ended. Gives back a pad this
            // surface minted and leaves a real one alone, so the object cannot
            // outlive the state that needed it.
            case "releaseApproach": {
                // The runway approach is let go here as well, so an aircraft
                // that leaves LANDING and comes back is sent round again rather
                // than being told it is already on a circuit it has abandoned.
                private _grpR = group (driver _obj);
                if (!isNull _grpR) then {
                    _grpR setVariable ["ALiVE_mil_ato_runwayAimedAt", nil, false];
                };
                // And the landing order itself is cancelled, not just the note
                // that one was given. Giving the approach back and leaving the
                // aircraft under orders to land means it goes on trying to
                // land while whatever asked for it to stop has moved on.
                _obj land "NONE";
                private _surface = _extra param [0, []];
                private _tail = _extra param [1, ""];
                if (_surface isEqualTo []) exitWith { _status = "refused"; _detail = "no surface" };
                [_surface, "unstampPad", _tail] call ALIVE_fnc_ATOSurface;
                // A hook this module put out is raised again. That is what
                // ends the engine's arrest thread on an approach that never
                // touched the deck, and a jet flying its next sortie with the
                // hook down is a jet that snags the first wire it crosses.
                if (_obj getVariable ["ALiVE_mil_ato_hookOut", false]) then {
                    private _cfg = configFile >> "CfgVehicles" >> typeOf _obj;
                    private _list = getArray (_cfg >> "CarrierOpsCompatability" >> "ArrestHookAnimationList");
                    private _up = (getArray (_cfg >> "CarrierOpsCompatability" >> "ArrestHookAnimationStates")) param [2, 1];
                    { _obj animate [_x, _up] } forEach _list;
                    _obj setVariable ["ALiVE_mil_ato_hookOut", nil, false];
                };
                // And a Nimitz arrest this module started is ended the mod's
                // own way. Left running, it zeroes the aircraft's speed every
                // twentieth of a second for as long as it lives, so the next
                // catapult shot would go nowhere.
                if (_obj getVariable ["ALiVE_mil_ato_nimitzArrest", false]) then {
                    if (!isNil "TTT_fnc_tailhookUp") then { [_obj] call TTT_fnc_tailhookUp };
                    _obj setVariable ["NimitzTailhook", nil];
                    _obj setVariable ["ALiVE_mil_ato_nimitzArrest", nil, false];
                };
                // And forget that a landing was committed to, or the next
                // approach starts already believing it is on finals.
                private _grp = group (driver _obj);
                if (!isNull _grp) then {
                    _grp setVariable ["ALiVE_mil_ato_landing", nil, false];
                    // The re-aim timer goes with it, or the next approach sits
                    // overhead for thirty-five seconds before aiming at all.
                    _grp setVariable ["ALiVE_mil_ato_landingAimedAt", nil, false];
                    _grp setVariable ["ALiVE_mil_ato_landingHeld", nil, false];
                    _grp setVariable ["ALiVE_mil_ato_landingSince", nil, false];
                    _grp setVariable ["ALiVE_mil_ato_landingStallSaid", nil, false];
                    // Give the throttle back, or the next sortie flies at a
                    // landing pace all the way to its target.
                    _grp setSpeedMode "NORMAL";
                };
                _detail = "released";
            };

            // Start the approach again from the beginning.
            //
            // The table asks for this when the landing deadline has run out
            // with somebody aboard, where putting the hull down is not allowed
            // and giving up is not either. So it is a real retry: forget that
            // the aircraft was ever on finals, and the next tick transits back
            // to the stand and aims afresh.
            //
            // It used to issue land "LAND", which means come down HERE and
            // immediately. On an approach that freezes the aircraft wherever it
            // happens to be, with nothing left navigating to the stand, and it
            // is measured doing exactly that. Coming down on the spot is right
            // for emergencyLanding below, which is why that one keeps it.
            case "retryLanding": {
                private _grp = group (driver _obj);
                if (isNull _grp) then { _status = "refused"; _detail = "no group" }
                else {
                    _obj land "NONE";
                    _grp setVariable ["ALiVE_mil_ato_landing", nil, false];
                    _grp setVariable ["ALiVE_mil_ato_landingAimedAt", nil, false];
                    _grp setVariable ["ALiVE_mil_ato_landingHeld", nil, false];
                    _grp setVariable ["ALiVE_mil_ato_landingSince", nil, false];
                    _grp setVariable ["ALiVE_mil_ato_landingStallSaid", nil, false];
                    _detail = "approach restarted";
                };
            };
            case "emergencyLanding": {
                _obj land "LAND";
                _detail = "emergency";
            };

            // Back on the ground and ready to go again.
            // Refuelled, REARMED and repaired, by a truck that drives to it
            // where there is a logistics commander to send one.
            //
            // This used to do it instantly and in place, and despite its own
            // comment saying rearm it never did: there is no ammo restore
            // anywhere in the module this replaced either. So an aircraft came
            // back repaired and refuelled and still carrying whatever ordnance
            // was left, and its next sortie went out half armed or dry.
            //
            // The truck is the logistics commander's own resupply dispatch,
            // raised as the event it already listens for, rather than a second
            // copy of that machinery living here. It already knows how to
            // handle an aircraft: its own handler defers a ground truck while
            // the target is airborne or moving and sends it once the aircraft
            // is parked and still.
            //
            // With no logistics commander placed, the aircraft is serviced
            // where it stands exactly as before, so a mission without one is
            // unchanged.
            case "turnaround": {
                private _tail = _extra param [0, ""];

                // Already done. The stamp is what distinguishes "serviced" from
                // "happens to be undamaged and full", because an aircraft that
                // flew a sortie without being shot at reads the same as a
                // serviced one on damage and fuel alone and would never be
                // rearmed.
                //
                // Done for THIS landing, that is. It was a flag that was set
                // after the first service and never cleared, so every later
                // landing answered "already serviced" and nothing was refuelled
                // or rearmed again for the rest of the mission: an A-10 back
                // with 0.44 of a tank asked for no truck at all. A time answers
                // the one question the guard is for, a second ask for the same
                // arrival, and lets the next landing be serviced.
                private _servicedAt = _obj getVariable ["ALiVE_mil_ato_servicedAt", -1e9];
                if (!(_servicedAt isEqualType 0)) then { _servicedAt = -1e9 };
                // Not for an aircraft that cannot move. A launch called off for a
                // break on start-up asks for this too, and a helicopter that lost
                // its rotors inside a minute of its last service would have been
                // answered "already serviced", sat out its five minutes off the
                // rota, been offered the next job and been called off again. A
                // hull that cannot move has nothing to be "already" about.
                // canMove also reads false on an empty tank, which is serviced
                // either way.
                if ((time - _servicedAt) < 60 && {canMove _obj}) exitWith {
                    _matched = true; _detail = "already serviced";
                };

                _obj engineOn false;

                // Asked for once. The state table asks for this on arrival and
                // not again, so the waiting and the falling back belong to a
                // thread of its own rather than to a later tick that never
                // comes.
                if (_obj getVariable ["ALiVE_mil_ato_serviceAsked", false]) exitWith {
                    _matched = true; _detail = "service already asked for";
                };
                _obj setVariable ["ALiVE_mil_ato_serviceAsked", true, false];

                // The last visit's answer is cleared before this one is asked for.
                // The logistics commander writes "complete" on the hull when its
                // truck is done and nothing ever clears it, and the wait below
                // reads that word as "a truck did it" and skips the repair. So a
                // second service of the same aircraft could read the previous
                // truck's "complete" at its first look and stamp the hull serviced
                // with its rotors still off. Public, as the logistics side writes it.
                _obj setVariable ["ALIVE_resupply_state", "", true];

                // A truck only when the module shows them and there is a
                // logistics commander to send one. Otherwise serviced here, at
                // once, as it always was with no logistics commander placed.
                private _showTrucks = _extra param [1, true];
                if !(_showTrucks isEqualType true) then { _showTrucks = true };
                private _hasLogcom = _showTrucks && {(count (allMissionObjects "ALiVE_mil_logistics")) > 0};
                private _side = "";
                private _grpT = group (driver _obj);
                if (!isNull _grpT) then { _side = str (side _grpT) };
                // With nobody aboard the side came out empty, no logistics module answered, and the
                // aircraft waited out the whole turnaround for a truck that never came. Its class's
                // side stands in.
                if (_side isEqualTo "") then {
                    _side = ["EAST", "WEST", "GUER"] param [getNumber (configFile >> "CfgVehicles" >> typeOf _obj >> "side"), ""];
                };

                if (_hasLogcom && {!isNil "ALIVE_fnc_event"} && {!isNil "ALIVE_eventLog"}) then {
                    // All three are asked for. An aircraft back from a sortie
                    // wants fuel, ordnance and whatever it collected on the
                    // way, and they are one visit rather than three.
                    private _data = [
                        getPos _obj, _side, typeOf _obj,
                        if (_tail isEqualTo "") then { typeOf _obj } else { _tail },
                        0, [true, true, true], _obj
                    ];
                    private _ev = ["LOGCOM_RESUPPLY", _data, "ATO"] call ALIVE_fnc_event;
                    [ALIVE_eventLog, "addEvent", _ev] call ALIVE_fnc_eventLog;
                    _detail = "a truck has been asked for";
                    ["ALIVE_fnc_ATOEffect - a supply truck asked for %1 (%2) at %3",
                        _tail, typeOf _obj, getPos _obj] call ALiVE_fnc_dump;
                } else {
                    _detail = if (_showTrucks) then { "no logistics commander, servicing it here" } else { "support trucks are off, servicing it here" };
                };

                [_obj, _tail, _hasLogcom] spawn {
                    params ["_v", "_tail", "_waited"];
                    // Given time to be serviced properly, then done here.
                    private _until = time + (if (_waited) then { SERVICE_WAIT } else { 0 });
                    // Waiting ends on the truck finishing, on it giving up, or
                    // on running out of patience. Giving up is worth its own
                    // exit: a dispatch that failed or was cancelled is never
                    // going to arrive, so making the aircraft stand there for
                    // the rest of the three minutes would be waiting for
                    // nothing.
                    waitUntil {
                        sleep 5;
                        private _state = _v getVariable ["ALIVE_resupply_state", ""];
                        if !(_state isEqualType "") then { _state = "" };
                        isNull _v
                        || {!alive _v}
                        || {time >= _until}
                        || {_state isEqualTo "complete"}
                        || {_state in ["failed", "cancelled"]}
                    };
                    if (isNull _v || {!alive _v}) exitWith {};

                    private _endState = _v getVariable ["ALIVE_resupply_state", ""];
                    if !(_endState isEqualType "") then { _endState = "" };
                    private _byTruck = _endState isEqualTo "complete";
                    // A full tank, unless the aircraft is being held on its stand
                    // for a launch by now, which keeps its tank empty so it cannot
                    // roll: then the fuel is added to what the hold gives back.
                    // Filled here, a crewed plane waiting for its runway rolls.
                    private _fnc_fill = {
                        private _kept = _v getVariable ["ALiVE_mil_ato_heldFuel", -1];
                        if (_kept isEqualType 0 && {_kept >= 0}) then {
                            _v setVariable ["ALiVE_mil_ato_heldFuel", 1, true];
                        } else {
                            _v setFuel 1;
                        };
                    };
                    private _fuelWas = fuel _v;
                    if (!_byTruck) then {
                        // Where it stands. This is the old behaviour, plus the
                        // rearm it always said it did.
                        _v setDamage 0;
                        call _fnc_fill;
                        _v setVehicleAmmo 1;
                    } else {
                        // And the tank filled after a truck has been, so an aircraft
                        // of this module leaves its turnaround full whether or not a
                        // truck came. The truck's service fills to full itself now
                        // (0f7ebc59); this stays for an aircraft held on its stand,
                        // whose fuel the service puts aside rather than in the tank.
                        call _fnc_fill;
                    };
                    _v setVariable ["ALiVE_mil_ato_servicedAt", time, false];
                    _v setVariable ["ALiVE_mil_ato_serviceAsked", nil, false];
                    ["ALIVE_fnc_ATOEffect - %1 is serviced%2, fuel %3 -> %4", _tail,
                        if (_byTruck) then { " by a truck" } else {
                            format [" where it stands (the truck said '%1')", _endState]
                        }, _fuelWas toFixed 2, (fuel _v) toFixed 2] call ALiVE_fnc_dump;
                };
            };

            // One broadcast effect, named by what it is announcing.

            // ---- protecting it -----------------------------------------------
            // An aircraft this module owns carries no profile, so nothing that
            // removes profiles can reach it. Clearing a leftover stamp is the
            // whole of the protection.
            case "shield": {
                private _tail = _extra param [0, ""];
                if ((_obj getVariable ["ALiVE_mil_ato_tail", ""]) isEqualTo _tail && {_tail != ""}) then {
                    _matched = true;
                } else {
                    _obj setVariable ["ALiVE_mil_ato_tail", _tail, true];
                    _obj setVariable ["ALIVE_profileIgnore", true, true];
                    _obj setVariable ["profileID", nil, true];
                    _obj setVariable ["profileIndex", nil, true];
                    _obj setVariable ["runtimeProfiled", nil, true];
                    // With no profile, the profile system's loss line never fires for it, so a hull lost on
                    // its stand was only ever noticed as gone at the next check. Say once what killed it and
                    // what state it was in: asleep, held or put down. MPKilled, so it is heard here even when
                    // the hull is local elsewhere (a player took it); taken off when the module lets go.
                    if (isNil { _obj getVariable "ALiVE_mil_ato_lossEH" }) then {
                        // the last hit someone else gave it, for a hull hit and then crashed (the loss line below)
                        _obj setVariable ["ALiVE_mil_ato_hitEH", _obj addMPEventHandler ["MPHit", {
                            if (!isServer) exitWith {};
                            params ["_v", "_src", "_dmg", ["_inst", objNull]];
                            private _by = [_src, _inst] select (!isNull _inst);
                            // only a hostile side's hit counts (a friendly bump on the taxiway is not a kill); the hull's own side from its
                            // config, as an empty one reads civilian
                            private _vs = [east, west, resistance, civilian] param [getNumber (configOf _v >> "side"), civilian];
                            if (_dmg < 0.01 || {isNull _by} || {_by == _v} || {vehicle _by == _v} || {_by in crew _v} || {(_vs getFriend (side group _by)) >= 0.6}) exitWith {};
                            _v setVariable ["ALiVE_lastHitBy", [_src, _inst, time, str (side group _by), getText (configOf (vehicle _by) >> "displayName"), isPlayer _by || {(crew vehicle _by) findIf { isPlayer _x } >= 0}]];
                        }], false];
                        // What a hull leaves behind on the ground, for the taxi path sweep. Its wreck when it
                        // dies, and whatever appears within 30 m in the 3 s after it is deleted or dies: an
                        // RHS A-10 deleted on a taxiway leaves its empty ejection seat there, and on Stratis
                        // the next jet stopped in front of it until its launch deadline threw it into the air.
                        // Only these are ever cleared, by where they came from and never by their class, so a
                        // mission's objects and a player's things are never touched. Server only: the notes,
                        // the list and the handlers live there. A hull a headless client owns is the same,
                        // as deleteVehicle and death are seen on every machine.
                        if (isServer) then {
                            if (isNil "ALiVE_mil_ato_leftovers") then { ALiVE_mil_ato_leftovers = [] };
                            if (isNil "ALiVE_mil_ato_goneNotes") then { ALiVE_mil_ato_goneNotes = [] };
                            if (isNil "ALiVE_mil_ato_createdEH") then {
                                ALiVE_mil_ato_createdEH = addMissionEventHandler ["EntityCreated", {
                                    // costs nothing unless a hull has just gone
                                    if (ALiVE_mil_ato_goneNotes isEqualTo []) exitWith {};
                                    params ["_e"];
                                    ALiVE_mil_ato_goneNotes = ALiVE_mil_ato_goneNotes select { (time - (_x select 1)) <= 3 };
                                    // a thing that can stand in a taxiing jet's way: not a person, a logic, a sound or a shell
                                    if (ALiVE_mil_ato_goneNotes isEqualTo [] || {_e isKindOf "CAManBase"} || {_e isKindOf "Logic"}
                                        || {!isClass (configFile >> "CfgVehicles" >> typeOf _e)}) exitWith {};
                                    // where the hull went; the sweep clears it only while it is within 30 m of there
                                    { ALiVE_mil_ato_leftovers pushBack [_e, _x select 0] } forEach ALiVE_mil_ato_goneNotes;
                                }];
                            };
                            _obj addEventHandler ["Deleted", {
                                params ["_hull"];
                                if (!isNil "ALiVE_mil_ato_goneNotes") then { ALiVE_mil_ato_goneNotes pushBack [getPosATL _hull, time] };
                            }];
                        };
                        _obj setVariable ["ALiVE_mil_ato_lossEH", _obj addMPEventHandler ["MPKilled", {
                            if (!isServer) exitWith {};
                            params ["_hull", "_killer", "_instigator"];
                            if (!isNil "ALiVE_mil_ato_leftovers") then {
                                ALiVE_mil_ato_goneNotes pushBack [getPosATL _hull, time];
                                ALiVE_mil_ato_leftovers pushBack [_hull, getPosATL _hull];
                            };
                            private _by = if (isNull _instigator) then { _killer } else { _instigator };
                            // hit and then crashed: Arma names nobody, the hull or its crew, so the last hit anyone
                            // else gave it in the last 2 minutes is the real killer
                            private _viaHit = -1;
                            private _facts = [];
                            if (isNull _by || {_by == _hull} || {vehicle _by == _hull} || {_by in crew _hull}) then {
                                private _lh = _hull getVariable "ALiVE_lastHitBy";
                                if (!isNil "_lh" && {time - (_lh select 2) <= 120}) then {
                                    _by = [_lh select 0, _lh select 1] select (!isNull (_lh select 1));
                                    _viaHit = round (time - (_lh select 2));
                                    _facts = _lh select [3, 3];
                                };
                            };
                            ["ALIVE_fnc_ATOEffect - %1 (%2) destroyed at %3 (%4) by %5 (side %6, %7 m away, hit %13 s before, -1 for none); asleep %8, hidden %9, simulated %10, put down %11, damage allowed %12",
                                typeOf _hull, _hull getVariable ["ALiVE_mil_ato_tail", "no tail"], (getPosATL _hull) apply { round _x }, mapGridPosition _hull,
                                if (isNull _by) then { if (count _facts == 3) then { format ["%1 (gone since its hit)", _facts select 1] } else { "nobody recorded" } } else { if (_by isEqualTo _hull) then { "itself" } else { typeOf _by } },
                                if (isNull _by || {_by isEqualTo _hull}) then { if (count _facts == 3) then { _facts select 0 } else { "-" } } else { if (isNull group _by) then { side _by } else { side group _by } },
                                if (isNull _by) then { -1 } else { round (_by distance _hull) },
                                (_hull getVariable ["ALiVE_mil_ato_asleep", false]) isEqualTo true, isObjectHidden _hull, simulationEnabled _hull,
                                _hull getVariable ["ALiVE_mil_ato_settleResult", "no"], isDamageAllowed _hull, _viaHit] call ALiVE_fnc_dump;
                        }], false];
                    };
                };
            };

            // Locked to players, or given back to them. Lock state 3 is locked for
            // players only: AI crews and scripted seating are not affected (BIKI,
            // lock). An aircraft somebody else has locked is left alone, and only a
            // lock this module put on is ever taken off, back to whatever it was
            // before. lock has to run where the aircraft is local, so a remote one
            // is sent to its owner.
            case "playerLock": {
                private _allow = _extra param [0, true];
                if !(_allow isEqualType true) then { _allow = true };
                private _ours = _obj getVariable ["ALiVE_mil_ato_playerLocked", false];
                if (_allow) then {
                    if (!_ours) exitWith { _matched = true; _detail = "not locked by this module" };
                    // Back to what it was before this module locked it.
                    private _was = _obj getVariable ["ALiVE_mil_ato_playerLockFrom", 0];
                    if !(_was isEqualType 0) then { _was = 0 };
                    if (local _obj) then { _obj lock _was } else { [_obj, _was] remoteExec ["lock", _obj] };
                    _obj setVariable ["ALiVE_mil_ato_playerLocked", nil, true];
                    _obj setVariable ["ALiVE_mil_ato_playerLockFrom", nil, true];
                    _detail = "unlocked for players";
                } else {
                    if (_ours) exitWith { _matched = true; _detail = "already locked to players" };
                    // Locked already by somebody else, as tightly or more: left as it is.
                    if ((locked _obj) >= 2) exitWith { _matched = true; _detail = "already locked" };
                    // Never with somebody already aboard: locked in, they could not get out.
                    if (({isPlayer _x} count (crew _obj)) > 0) exitWith { _status = "refused"; _detail = "a player is aboard" };
                    _obj setVariable ["ALiVE_mil_ato_playerLockFrom", locked _obj, true];
                    if (local _obj) then { _obj lock 3 } else { [_obj, 3] remoteExec ["lock", _obj] };
                    _obj setVariable ["ALiVE_mil_ato_playerLocked", true, true];
                    _detail = "locked to players";
                };
            };

            case "spawnAtHome": {
                _status = "refused"; _detail = "creation belongs to placement";
            };

            // ---- the commander's voice (N1) -----------------------------------
            // Says something to everybody on the side, as their HQ.
            //
            // This used to validate the key and then say nothing at all, so
            // every announcement the module makes was silently dropped: the
            // establishment notice, the acknowledgements, the returns, the
            // losses. Fifteen runtime keys, none of them ever heard, and the
            // state table has been asking for four of them since it was
            // written.
            //
            // The extras are [key, args, sideText, hqClass, onRadio]:
            //
            //   key       a stringtable key, spoken through localize
            //   args      whatever that key's %1..%n need, IN ORDER and
            //             COMPLETE, including the HQ name where the key wants
            //             it (see below)
            //   sideText  "WEST" / "EAST" / "GUER" / "CIV", whose players hear
            //   hqClass   a CfgHQIdentities class, so the voice has a name
            //   onRadio   false keeps it silent, which is a mission maker's
            //             setting and not a failure
            //
            // The caller supplies every argument rather than having the HQ name
            // prepended here, because the keys do not agree about where it
            // goes: most open with it, and STR_ALIVE_ATO_RETURN is "on %1. Air
            // tasking complete" where %1 is the sortie. Prepending it would
            // have put the HQ's name in place of the mission on that one. Ask
            // "hqName" for the name and put it where the key wants it.
            case "broadcast": {
                private _key = _extra param [0, ""];
                private _say = _extra param [1, []];
                private _sideText = _extra param [2, ""];
                private _hqClass = _extra param [3, ""];
                private _onRadio = _extra param [4, true];
                if !(_say isEqualType []) then { _say = [_say] };

                if (_key isEqualTo "") exitWith { _status = "refused"; _detail = "no key" };

                // Silence is a setting, so it reports what it would have said
                // and sends nothing.
                if !(_onRadio) exitWith { _matched = true; _detail = format ["%1 (radio off)", _key] };

                if (isNil "ALIVE_fnc_radioBroadcastToSide") exitWith {
                    _status = "refused"; _detail = "no radio";
                };

                // A key with no text behind it answers EMPTY, measured, not
                // with the key as the documentation suggests. Both are checked,
                // because the empty answer is the dangerous one: it passes a
                // key-name test, needs no arguments, and sends a blank
                // transmission that looks like a working radio saying nothing.
                private _template = localize _key;
                if (_template isEqualTo "" || {_template isEqualTo _key}) exitWith {
                    ["ALIVE_fnc_ATOEffect - no text for radio key %1, saying nothing", _key] call ALiVE_fnc_dump;
                    _status = "refused"; _detail = "no text for that key";
                };

                // How many arguments the text actually wants, read from the
                // text rather than written down here, so adding a %5 to a
                // translation cannot leave this out of step.
                //
                // Worth checking rather than trusting: format leaves a literal
                // %2 in the message when an argument is missing, and players
                // would read it out loud on the radio.
                private _needed = 0;
                {
                    if ((_template find format ["%1%2", "%", _x]) > -1) then { _needed = _x };
                } forEach [1,2,3,4,5,6,7,8,9];
                if (count _say < _needed) exitWith {
                    ["ALIVE_fnc_ATOEffect - radio key %1 wants %2 argument(s) and was given %3, saying nothing",
                        _key, _needed, count _say] call ALiVE_fnc_dump;
                    _status = "refused"; _detail = "not enough to say it with";
                };

                // format takes the template and its arguments as ONE array, and
                // the count varies by key, so the array is built.
                private _message = format ([_template] + _say);

                private _sideObject = objNull;
                if (!isNil "ALIVE_fnc_sideTextToObject" && {!(_sideText isEqualTo "")}) then {
                    _sideObject = [_sideText] call ALIVE_fnc_sideTextToObject;
                };

                private _broadcast = [_sideText, [objNull, _message, "side", _sideObject, false, false, false, true, _hqClass]];
                private _delay = if (_key isEqualTo "STR_ALIVE_ATO_AIRCRAFT_LOST") then {
                    ATO_RADIO_DELAY_AIRCRAFT_LOSS
                } else {
                    ATO_RADIO_DELAY
                };
                [ALIVE_fnc_radioBroadcastToSide, _broadcast, _delay] call CBA_fnc_waitAndExecute;
                _detail = _message;
            };

            // The four the state table names, each one of the keys above with
            // its key already chosen. The table says what to announce and never
            // how to say it, which is why these exist at all; the words still
            // come from the caller, because only the caller knows the callsign,
            // the grid and the mission.
            case "broadcastStart";
            case "broadcastOnStation";
            case "broadcastReturn";
            case "broadcastLost": {
                private _key = switch (_effect) do {
                    case "broadcastStart":     { "STR_ALIVE_ATO_START" };
                    case "broadcastOnStation": { "STR_ALIVE_ATO_ON_STATION" };
                    case "broadcastReturn":    { "STR_ALIVE_ATO_RETURN" };
                    default                    { "STR_ALIVE_ATO_AIRCRAFT_LOST" };
                };
                // Its answer is taken apart rather than passed through.
                // _result is assembled from these three AFTER the switch, so
                // assigning _result here would be thrown away, which is the
                // same trap that once made three refusals report success.
                private _r = [_logic, "apply", ["broadcast", _obj, _home,
                    [_key] + (_extra select [0, 4])]] call MAINCLASS;
                _status = _r param [0, "ok"];
                _matched = _r param [1, false];
                _detail = _r param [2, ""];
                // An air commander's aircraft has no profile, so its loss is told to the other
                // sides' players from here (#968).
                if (_effect isEqualTo "broadcastLost" && {!isNull _obj} && {!isNil "ALiVE_c2istar_fnc_reportAirLoss"}) then {
                    [typeOf _obj, getPosATL _obj, sideUnknown, format ["ato_%1", netId _obj]] call ALiVE_c2istar_fnc_reportAirLoss;
                };
            };

            default {
                ["ALIVE_fnc_ATOEffect - %1 is not an effect this knows", _effect] call ALiVE_fnc_dump;
                _status = "refused"; _detail = "unknown effect";
            };
        };

        _result = [_status, _matched, _detail];
    };

    default {
        _result = [_logic, _operation, _args] call SUPERCLASS;
    };
};

TRACE_1("ATO Effect - output",_result);

_result;
