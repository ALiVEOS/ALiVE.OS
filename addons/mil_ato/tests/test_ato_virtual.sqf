#include "\x\alive\addons\mil_ato\script_component.hpp"

SCRIPT(test_ato_virtual);

/* ----------------------------------------------------------------------------
A base with no airfield: aircraft held at a point in the air.

Runs anywhere with water in reach. It picks the deepest water it can find
within a few kilometres on purpose, because the fault this kind of home is most
likely to have only appears in DEEP water: height measured the land way is
taken from the sea bed, so an aircraft held half a metre above the waves reads
tens of metres up and is judged to be flying with nobody aboard.

What it does NOT cover: the commander end to end. That needs a mission with no
airfield in the airspace, which this terrain is not. The last section is the
nearest thing to it: placement is driven directly, with the base declared to
have no airfield.

Author:
Jman
---------------------------------------------------------------------------- */

[] spawn {

    private _fails = [];
    private _fnc_check = {
        // _ok is taken as Any on purpose: an assertion whose expression threw
        // arrives as nil, and `if (nil)` throws again and prints nothing, so
        // the failure would disappear rather than be reported.
        params ["_name", ["_ok", nil, [true]]];
        if (isNil "_ok") exitWith {
            _fails pushBack _name;
            diag_log format ["  FAIL  %1  (assertion threw or returned nothing)", _name];
        };
        if (_ok) then {
            diag_log format ["  pass  %1", _name];
        } else {
            _fails pushBack _name;
            diag_log format ["  FAIL  %1", _name];
        };
    };

    diag_log "=== ATO Virtual base test ===";

    private _anchor = if (isNull player) then {[1839.76, 5750.47, 0]} else {getPosATL player};

    // The deepest water within reach. Depth is the point: in shallow water the
    // sea-bed fault hides, and the first run of this was written against 5 m of
    // water where everything passed.
    private _best = [];
    private _bestDepth = 0;
    {
        private _q = [_anchor select 0, _x, 0];
        private _d = getTerrainHeightASL _q;
        if (surfaceIsWater _q && {_d < _bestDepth}) then { _bestDepth = _d; _best = _q };
    } forEach [600, 1500, 2400, 3250, 4200];

    if (_best isEqualTo []) exitWith {
        diag_log "=== ATO Virtual base test: SKIPPED, no water within reach ===";
    };
    diag_log format ["  info  holding over %1 m of water at %2", round (abs _bestDepth), _best];

    private _surface = [nil, "create"] call ALIVE_fnc_ATOSurface;
    private _class = "B_Heli_Attack_01_F";

    // --- the ring of hold points ------------------------------------------
    private _homes = [];
    for "_i" from 1 to 4 do {
        private _h = [_surface, "cascade", ["virtual", _class, _best, []]] call ALIVE_fnc_ATOSurface;
        if (count _h > 2) then {
            _homes pushBack _h;
            // Taken, so the next ask cannot be given the same point. This is
            // what placement does after every home it is handed.
            [_surface, "reserve", [_h select 0, 14]] call ALIVE_fnc_ATOSurface;
        };
    };

    ["four asks give four hold points", count _homes == 4] call _fnc_check;
    ["and every one of them is a virtual home",
        (_homes findIf {!((_x select 2) isEqualTo "virtual")}) == -1] call _fnc_check;

    // Compared by INDEX, not by value. Written the obvious way this compared
    // each home's position against the home itself, which can never match, so
    // every point was measured against its own position and the check reported
    // four distances of nothing.
    private _tooClose = [];
    {
        private _a = (_x select 0);
        private _i = _forEachIndex;
        {
            if (_forEachIndex > _i && {(_a distance2D (_x select 0)) < 30}) then {
                _tooClose pushBack round (_a distance2D (_x select 0));
            };
        } forEach _homes;
    } forEach _homes;
    ["and no two of them are on top of each other", count _tooClose == 0] call _fnc_check;
    if (count _tooClose > 0) then {
        diag_log format ["  info  distances that were too close: %1", _tooClose];
    };

    // Above the waves, not on the sea bed. The whole reason the height is kept
    // in the home rather than zeroed like a terrain one.
    private _underWater = _homes select { ((_x select 0) select 2) <= 0 };
    ["and all of them are above the water rather than under it",
        count _underWater == 0] call _fnc_check;

    private _home = _homes select 0;
    ["a free hold point validates",
        ([_surface, "validate", [_home, _class, objNull]] call ALIVE_fnc_ATOSurface) param [0, false]] call _fnc_check;
    ["and it has no pad, because there is nothing to stamp one onto",
        isNull ([_surface, "stampPad", [_home, "TEST_1"]] call ALIVE_fnc_ATOSurface)] call _fnc_check;

    // --- a real aircraft, held there --------------------------------------
    // Born in flight, which is the whole trick: one created the ordinary way
    // can never afterwards be put into the air.
    private _v = createVehicle [_class, [(_home select 0) select 0, (_home select 0) select 1, 300], [], 0, "FLY"];
    _v setVariable ["ALIVE_profileIgnore", true, true];
    createVehicleCrew _v;
    sleep 3;

    ["placing it answers yes",
        [_surface, "place", [_v, _home]] call ALIVE_fnc_ATOSurface] call _fnc_check;
    sleep 4;

    ["it is alive after being held", alive _v] call _fnc_check;
    ["it is out of sight", isObjectHidden _v] call _fnc_check;
    ["it is stopped", !(simulationEnabled _v)] call _fnc_check;
    private _off = abs (((getPosASL _v) select 2) - ((_home select 0) select 2));
    diag_log format ["  info  it sits %1 m from its hold height", (round (_off * 100)) / 100];
    ["and it is at its hold point rather than on the sea bed", _off < 1] call _fnc_check;

    // It stays there. A held aircraft that drifts is one that is somewhere else
    // by the time it is wanted.
    // Both sides read the same way. Measuring an OBJECT against a position
    // taken from getPosASL compares two different frames, and over sixty
    // metres of water that is a sixty metre disagreement about an aircraft
    // that has not moved at all.
    private _was = getPosASL _v;
    sleep 20;
    ["and it has not moved twenty seconds later",
        ((getPosASL _v) distance _was) < 1 && {alive _v}] call _fnc_check;

    // --- what the commander reads about it ---------------------------------
    // The reading that matters. Over deep water the land measure says tens of
    // metres up, which is the reading that has a parked aircraft recrewed in
    // mid air every tick.
    private _o = [nil, "create"] call ALIVE_fnc_ATOObserve;
    private _obs = [_o, "observe", [_v, _home, false, [], time]] call ALIVE_fnc_ATOObserve;
    diag_log format ["  info  it reads %1 m up the right way and %2 m up the land way",
        (round (([_obs, "altAGL", -1] call ALIVE_fnc_hashGet) * 10)) / 10,
        (round (((getPosATL _v) select 2) * 10)) / 10];
    ["it is recognised as living at a virtual home",
        ([_obs, "virtualHome", false] call ALIVE_fnc_hashGet) isEqualTo true] call _fnc_check;
    ["and it is NOT reported as flying, whatever the water is doing underneath",
        ([_obs, "airborne", true] call ALIVE_fnc_hashGet) isEqualTo false] call _fnc_check;
    ["and its crew is not reported lost",
        ([_obs, "crewLoss", true] call ALIVE_fnc_hashGet) isEqualTo false] call _fnc_check;
    ["and it is at home", ([_obs, "atHome", false] call ALIVE_fnc_hashGet) isEqualTo true] call _fnc_check;

    // --- servicing reaches it while it is held -----------------------------
    _v setDamage 0.5;
    _v setFuel 0.3;
    sleep 1;
    _v setDamage 0;
    _v setFuel 1;
    sleep 2;
    ["it can be repaired and refuelled while it is held",
        damage _v < 0.01 && {fuel _v > 0.99}] call _fnc_check;

    // --- letting it go and putting it back ---------------------------------
    ["letting it go answers yes",
        [_surface, "release", _v] call ALIVE_fnc_ATOSurface] call _fnc_check;
    sleep 1;
    ["and it is visible and running again",
        !(isObjectHidden _v) && {simulationEnabled _v}] call _fnc_check;
    ["and letting go of one already let go answers no",
        !([_surface, "release", _v] call ALIVE_fnc_ATOSurface)] call _fnc_check;

    ["it can be held again", [_surface, "place", [_v, _home]] call ALIVE_fnc_ATOSurface] call _fnc_check;
    sleep 3;
    ["and is out of sight and stopped once more",
        isObjectHidden _v && {!(simulationEnabled _v)} && {alive _v}] call _fnc_check;

    // --- an occupied point is refused --------------------------------------
    ["a hold point with somebody else on it does not validate",
        !(([_surface, "validate", [_home, _class, objNull]] call ALIVE_fnc_ATOSurface) param [0, false])] call _fnc_check;
    ["but it validates for the aircraft that is already there",
        ([_surface, "validate", [_home, _class, _v]] call ALIVE_fnc_ATOSurface) param [0, false]] call _fnc_check;

    { deleteVehicle _x } forEach (crew _v);
    deleteVehicle _v;

    // --- the setting that cannot mean no -----------------------------------
    // Place Air Assets is off by default, and a base with no airfield has no
    // other source of aircraft at all: it refuses every one that already
    // exists. So initial placement stocks it whatever that setting says. This
    // is the guard for that carve-out, because putting the gate back reads
    // like an obvious tidy-up to anybody who has not met this case.
    private _ledgerV = [nil, "create"] call ALIVE_fnc_ATOLedger;
    private _placeV = [nil, "create"] call ALIVE_fnc_ATOPlace;
    private _asked = 2;
    [_placeV, "configure", [
        ["ledger", _ledgerV], ["surface", _surface],
        ["effect", [nil, "create"] call ALIVE_fnc_ATOEffect],
        ["side", "WEST"], ["faction", "BLU_F"], ["factions", ["BLU_F"]],
        ["base", [[
            ["center", _best], ["isCarrier", false], ["isVirtual", true],
            ["virtualSlots", _asked], ["airspace", ""]
        ]] call ALIVE_fnc_hashCreate]
    ]] call ALIVE_fnc_ATOPlace;
    // placeAir is deliberately NOT configured, so it keeps the create-time
    // default of false: what a mission with the setting untouched carries.
    private _stocked = [_placeV, "placeInitial", []] call ALIVE_fnc_ATOPlace;
    diag_log format ["  info  placement with Place Air Assets off answered %1", _stocked];
    ["a base with no airfield is stocked even with Place Air Assets off",
        _stocked isEqualType [] && {count _stocked > 0}] call _fnc_check;
    ["and it holds no more than Ingress Aircraft asked for",
        _stocked isEqualType [] && {count _stocked <= _asked}] call _fnc_check;

    if (_stocked isEqualType []) then {
        {
            private _h = [_placeV, "objFor", _x] call ALIVE_fnc_ATOPlace;
            if (!isNull _h) then {
                { deleteVehicle _x } forEach (crew _h);
                deleteVehicle _h;
            };
        } forEach _stocked;
    };

    // --- fighters and attack jets in turn ----------------------------------
    // Half of NATO's armed planes are attack jets with no radar, and only a
    // fighter flies a patrol or an interception. Picked at random, a base could
    // be stocked with attack jets alone and then never fly either. Eight slots
    // at an ingress point are four planes and four helicopters, and the four
    // planes have to come out fighter, attack jet, fighter, attack jet.
    private _ledgerM = [nil, "create"] call ALIVE_fnc_ATOLedger;
    private _placeM = [nil, "create"] call ALIVE_fnc_ATOPlace;
    [_placeM, "configure", [
        ["ledger", _ledgerM], ["surface", _surface],
        ["effect", [nil, "create"] call ALIVE_fnc_ATOEffect],
        ["side", "WEST"], ["faction", "BLU_F"], ["factions", ["BLU_F"]],
        ["base", [[
            ["center", _best], ["isCarrier", false], ["isVirtual", true],
            ["virtualSlots", 8], ["airspace", ""]
        ]] call ALIVE_fnc_hashCreate]
    ]] call ALIVE_fnc_ATOPlace;
    private _mixed = [_placeM, "placeInitial", []] call ALIVE_fnc_ATOPlace;
    if !(_mixed isEqualType []) then { _mixed = [] };
    private _planeKinds = [];
    {
        private _cls = [[_ledgerM, "get", _x] call ALIVE_fnc_ATOLedger, "vehicleClass", ""] call ALIVE_fnc_hashGet;
        if (_cls isKindOf "Plane") then {
            _planeKinds pushBack ("Fighter" in ([_cls] call ALiVE_fnc_getAircraftRoles));
        };
        private _h = [_placeM, "objFor", _x] call ALIVE_fnc_ATOPlace;
        if (!isNull _h) then {
            { deleteVehicle _x } forEach (crew _h);
            deleteVehicle _h;
        };
    } forEach _mixed;
    diag_log format ["  info  eight ingress slots placed %1 aircraft; for each plane in turn, is it a fighter: %2", count _mixed, _planeKinds];
    ["eight ingress slots hold four planes", count _planeKinds == 4] call _fnc_check;
    ["the first plane is a fighter", _planeKinds param [0, false]] call _fnc_check;
    ["fighters and attack jets take turns", _planeKinds isEqualTo [true, false, true, false]] call _fnc_check;

    // --- named slots (Ingress Aircraft Types) -------------------------------
    // Slot 1 names a fighter, slot 2 is left to the usual pick, slot 3 names one of two helicopters, slot 4 names
    // an aircraft of the other side and slot 5 a class that does not exist: both of those fall back to the usual
    // pick. Five slots, five aircraft, the named ones in their slots and nothing of the other side.
    private _parsed = ([" B_Plane_Fighter_01_F ;;B_Heli_Attack_01_dynamicLoadout_F, B_Heli_Light_01_dynamicLoadout_F;O_Plane_CAS_02_dynamicLoadout_F;not_a_class", ";"] call CBA_fnc_split) apply {
        (([_x, ","] call CBA_fnc_split) apply { [_x] call CBA_fnc_trim }) select { _x != "" }
    };
    diag_log format ["  info  Ingress Aircraft Types read as %1", _parsed];
    ["an empty slot between two named ones is kept as empty", count _parsed == 5 && {(_parsed select 1) isEqualTo []}] call _fnc_check;
    private _ledgerN = [nil, "create"] call ALIVE_fnc_ATOLedger;
    private _placeN = [nil, "create"] call ALIVE_fnc_ATOPlace;
    [_placeN, "configure", [
        ["ledger", _ledgerN], ["surface", _surface],
        ["effect", [nil, "create"] call ALIVE_fnc_ATOEffect],
        ["side", "WEST"], ["faction", "BLU_F"], ["factions", ["BLU_F"]],
        ["base", [[
            ["center", _best], ["isCarrier", false], ["isVirtual", true],
            ["virtualSlots", 5], ["virtualSlotTypes", _parsed], ["airspace", ""]
        ]] call ALIVE_fnc_hashCreate]
    ]] call ALIVE_fnc_ATOPlace;
    private _namedTails = [_placeN, "placeInitial", []] call ALIVE_fnc_ATOPlace;
    if !(_namedTails isEqualType []) then { _namedTails = [] };
    private _namedClasses = [];
    {
        _namedClasses pushBack ([[_ledgerN, "get", _x] call ALIVE_fnc_ATOLedger, "vehicleClass", ""] call ALIVE_fnc_hashGet);
        private _h = [_placeN, "objFor", _x] call ALIVE_fnc_ATOPlace;
        if (!isNull _h) then {
            { deleteVehicle _x } forEach (crew _h);
            deleteVehicle _h;
        };
    } forEach _namedTails;
    diag_log format ["  info  five ingress slots with named types placed %1", _namedClasses];
    ["five named and usual slots hold five aircraft", count _namedClasses == 5] call _fnc_check;
    ["slot 1 flies the named fighter", (_namedClasses param [0, ""]) == "B_Plane_Fighter_01_F"] call _fnc_check;
    ["slot 3 flies one of its two named helicopters", (_namedClasses param [2, ""]) in ["B_Heli_Attack_01_dynamicLoadout_F", "B_Heli_Light_01_dynamicLoadout_F"]] call _fnc_check;
    ["nothing of the other side is placed", (_namedClasses findIf { getNumber (configFile >> "CfgVehicles" >> _x >> "side") != 1 }) < 0] call _fnc_check;

    if (count _fails == 0) then {
        diag_log "=== ATO Virtual base test: ALL PASS ===";
    } else {
        diag_log format ["=== ATO Virtual base test: %1 FAILURE(S): %2 ===", count _fails, _fails];
    };
};

"ATO Virtual base test started, results follow in the log"
