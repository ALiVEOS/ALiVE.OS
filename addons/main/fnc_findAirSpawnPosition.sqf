#include "\x\alive\addons\main\script_component.hpp"
SCRIPT(findAirSpawnPosition);

/* ----------------------------------------------------------------------------
Function: ALiVE_fnc_findAirSpawnPosition
Description:
    Unified air-unit spawn-position validator. Mirrors the role of
    ALiVE_fnc_findVehicleSpawnPosition for ground vehicles, but with
    aircraft-specific tiers and obstacle rules.

    Cascade (highest preference first):
      1. HELIPAD - HeliH or map-helipad classes within the search radius.
         Rotor-disc footprint check. Helis + VTOLs.
      2. HANGAR  - ALIVE_airBuildingTypes matches. Bbox fits internal
         dimensions (per-axis); openable doors verified via animateSource;
         auto-orient nose-out via raycast clear-distance comparison;
         ALIVE_problematicHangarBuildings retained as final-fallback
         override when raycast is uncertain.
      3. APRON   - paved area near hangars / airport tower. Excluded
         within (taxiwayHalfWidth + bboxHalf + 8) from any taxiway
         centreline and (runwayHalfWidth + bboxHalf + 12) from any
         runway centreline (mil_ato AI taxi/take-off paths must remain
         clear).
      4. FIELD   - open ground inside _maxDistance. Surface whitelist +
         slope filter. Last resort.

    Every tier runs the obstacle-table footprint sweep (rotor disc for
    helis, bbox rectangle for planes) so map-maker-placed HeliH markers
    in cluttered camps don't spawn aircraft on top of fences/walls/signs.

    A session registry (ALiVE_airSpawnRegistry) memoises chosen positions
    with a 60-second TTL; subsequent calls reject candidates within
    bbox-aware separation distance to prevent same-cluster spawn races.

Parameters:
    _this select 0: STRING - aircraft classname.
    _this select 1: ARRAY  - centre position [x, y, z] for the search.
    _this select 2: NUMBER - search radius (default 500 m).
    _this select 3: STRING - "auto" / "helipad" / "hangar" / "apron" /
                             "field" (default "auto").
    _this select 4: OBJECT - the aircraft's own live airframe, passed ONLY when
                             re-validating an already-parked heli so it keeps its
                             own pad (a sibling cannot evict it). A fresh placement
                             passes objNull (default) and deconflicts normally.

Returns:
    ARRAY [_pos, _dir] on success, [] on failure.

Examples:
    (begin example)
    private _result = ["B_Heli_Light_01_F", getPosATL player, 600, "auto"]
        call ALiVE_fnc_findAirSpawnPosition;
    if (count _result == 0) exitWith {};
    _result params ["_safePos", "_safeDir"];
    private _veh = createVehicle ["B_Heli_Light_01_F", _safePos, [], 0, "CAN_COLLIDE"];
    _veh setDir _safeDir;
    (end)

See Also:
    ALiVE_fnc_getAirfieldGeometry, ALiVE_fnc_getVehicleBoundingBox,
    ALiVE_fnc_findVehicleSpawnPosition, ALiVE_fnc_buildAirsideCache

Author:
    Jman
Peer Reviewed:
    nil
---------------------------------------------------------------------------- */

params [
    ["_vehicleClass", "", [""]],
    ["_centerPos", [0,0,0], [[]], [2,3]],
    ["_maxDistance", 500, [0]],
    ["_preference", "auto", [""]],
    ["_ownVeh", objNull, [objNull]],
    ["_ownerID", "", [""]],
    ["_ignoreObjects", [], [[]]],
    ["_clearanceMargin", -1, [0]]
];


// Objects the caller knows are not real obstacles for THIS placement. The case that matters:
// a crewed profile spawns its CREW first, standing on the very spot the vehicle is about to be
// validated against, so the aircraft's own pilots reject its own pad and it cascades to open
// ground. Those crew are moved into the hull moments later, so they never actually occupy it.
// Strictly a widening of the existing _ownVeh exemption - it can never reject a spot accepted today.
_ignoreObjects = _ignoreObjects select { !isNull _x };

if (_vehicleClass == "" || count _centerPos < 2) exitWith { [] };

// ------------------------------------------------------------------------
// Aircraft classification + dimensions.
// ------------------------------------------------------------------------
private _isHeli = _vehicleClass isKindOf "Helicopter";
private _isPlane = _vehicleClass isKindOf "Plane";
private _isVTOL = _isPlane && {(_vehicleClass isKindOf "VTOL_01_base_F") || (_vehicleClass isKindOf "VTOL_02_base_F")};
private _isUAV  = getNumber (configFile >> "CfgVehicles" >> _vehicleClass >> "isUav") > 0;

if !(_isHeli || _isPlane) exitWith { [] };

private _bbox = [_vehicleClass] call ALiVE_fnc_getVehicleBoundingBox;
_bbox params ["_vehLen", "_vehWid", "_vehHt"];
private _hl = _vehLen / 2;
private _hw = _vehWid / 2;
// Effective hazard radius. For helis the rotor disc is the dominant
// hazard; estimate from longest bbox axis with a 0.55 factor (rotors
// extend slightly beyond fuselage). For planes the wingspan IS the
// width axis so use the longer axis directly with a small margin.
// How much room a parked aircraft gets beyond its own extent, in metres.
// Named so it can be tuned from init.sqf without a rebuild. Raising it makes
// aircraft sit further from structures at the cost of finding fewer spots on a
// cramped field; the tier simply returns nothing when it cannot oblige.
if (isNil "ALiVE_airSpawn_clearanceMargin") then { ALiVE_airSpawn_clearanceMargin = 8 };

// Per-call clearance margin. -1 keeps the global default. A caller that has already failed the
// normal search can retry with a smaller courtesy margin (0 = the airframe's own true footprint,
// no extra breathing room) rather than fall through to a last resort that parks on a taxiway.
// Resolved AFTER the global's lazy init above, or the first call of the mission would read nil.
private _clearMargin = if (_clearanceMargin < 0) then { ALiVE_airSpawn_clearanceMargin } else { _clearanceMargin };

private _hazardRadius = if (_isHeli) then {
    (_vehLen max _vehWid) * 0.55
} else {
    (_vehLen max _vehWid) * 0.5 + 0.5
};

// Paved-surface allowlist + linear-strip discriminator, hoisted to function
// scope so BOTH the apron tier and the field tier can consult it.
//
// A taxiway or runway is a NARROW paved band; an apron is a BROAD paved area. On
// Stratis the apron, taxiway and runway are all one terrain surface
// (GdtStratisConcrete), so a surface allowlist cannot tell them apart, and the
// object/capsule model _fnc_clearOfRunwayTaxiway relies on has coverage gaps a
// wide airframe lands in (14 sparse taxiway capsules over a 1.3 km field). Ask
// the ground directly instead: probe the paved surface at the aircraft's own
// footprint half-extent along four opposing axes; if the centre is paved but
// some axis runs off the pavement at BOTH ends, the pavement is a band narrower
// than the airframe is wide on that axis - a taxiway/runway strip - so reject
// it. A broad apron, or an apron edge/corner (only the outward side runs off,
// the inward end of each through-axis stays paved), is accepted. It never
// consults the capsule cache, so a gap cannot defeat it, and it scales with the
// aircraft (a wide transport demands wide pavement, a small fighter is content
// with a narrower hardstand) at a cost of at most eight surfaceType reads.
private _pavedSurfaces = ["asphalt", "concrete", "road", "runway", "pave", "tarmac"];
private _fnc_pavedAt = {
    params ["_p"];
    private _s = toLower (surfaceType _p);
    if ((_s select [0, 1]) == "#") then { _s = _s select [1] };
    _pavedSurfaces findIf {_s find _x > -1} >= 0
};
private _fnc_onNarrowStrip = {
    params ["_pos"];
    // Self-guard: only a paved CENTRE can be a strip, so this is inert on the
    // field tier's open-ground (non-paved) samples and can never misfire there.
    if (!([_pos] call _fnc_pavedAt)) exitWith { false };
    private _probe = _hazardRadius;
    ([0, 45, 90, 135] findIf {
        private _a = _x;
        !([_pos getPos [_probe, _a]]        call _fnc_pavedAt) &&
        {!([_pos getPos [_probe, _a + 180]] call _fnc_pavedAt)}
    }) >= 0
};

// A "wide" airframe is a large VTOL / transport whose wing or rotor span fits no
// helipad and no hangar, so the cascade drops it to the apron and field tiers.
// On Stratis those tiers park it wrong: apron, taxiway and runway share one
// concrete paint so the paved-surface allowlist cannot tell an apron from a
// taxiway, and the taxiway capsules have coverage gaps a wide span lands in, so a
// 29 m Blackfish ends up with a wingtip over a live taxiway or its belly on a
// road. Helis are excluded (they take real pads at tier 1, and a pad-less heli
// must not be pushed to a distant field, b0675164); a normal fighter (~17 m span)
// stays below the threshold and keeps the apron. Dimension-based, so it is
// independent of VTOL config inheritance - a re-classed airframe (DAO_Gunship_B)
// that no longer isKindOf a VTOL base is still caught on its ~29 m span alone.
// Tunable from init.sqf without a rebuild.
if (isNil "ALiVE_airSpawn_wideAirframeSpan") then { ALiVE_airSpawn_wideAirframeSpan = 24 };
private _wideAirframe = _isPlane && {(_vehLen max _vehWid) >= ALiVE_airSpawn_wideAirframeSpan};

// Whole-footprint OFF-PAVEMENT + OFF-ROAD test for a wide airframe. The capsule
// taxiway model has coverage gaps, and the surface allowlist cannot separate an
// apron from a taxiway where they share one paint, so neither can keep a wing off
// a movement surface. The ground itself can: a movement surface is paved, open
// dispersal is not, and a road answers isOnRoad. Sample the footprint - centre, a
// 12-point perimeter ring at the hazard radius (~15 m for the Blackfish, i.e. the
// wingtip arc; the 30-degree spacing is a ~7.6 m chord, finer than any Stratis
// taxiway is wide, so a wing overhang cannot slip between probes) and a 6-point
// mid ring - and reject if ANY sample is paved OR on a road. What survives stands
// wholly on open, non-paved, non-road ground and by construction cannot overhang
// a concrete taxiway/runway nor sit on a road. Surface-based, so a capsule gap
// cannot defeat it. Reuses _fnc_pavedAt and _hazardRadius, both in scope here.
private _fnc_footprintOffPavement = {
    params ["_pos"];
    private _pts = [_pos];
    { _pts pushBack (_pos getPos [_hazardRadius, _x]) } forEach [0,30,60,90,120,150,180,210,240,270,300,330];
    { _pts pushBack (_pos getPos [_hazardRadius * 0.6, _x]) } forEach [0,60,120,180,240,300];
    (_pts findIf { isOnRoad _x || {[_x] call _fnc_pavedAt} }) < 0
};

// ------------------------------------------------------------------------
// Obstacle tables. Same shape as the ground validator's lists - keep in
// sync with addons/main/fnc_findVehicleSpawnPosition.sqf when adding
// classes.
// ------------------------------------------------------------------------
private _staticTerrainTypes = [
    "BUILDING", "BUNKER", "BUSH", "BUSSTOP", "CHAPEL", "CHURCH", "CROSS",
    "FENCE", "FOREST BORDER", "FOREST SQUARE", "FOREST TRIANGLE", "FOREST",
    "FORTRESS", "FOUNTAIN", "FUELSTATION", "HIDE", "HOSPITAL", "HOUSE",
    "LIGHTHOUSE", "POWER LINES", "POWERSOLAR", "POWERWAVE", "POWERWIND",
    "QUAY", "RAILWAY", "ROCK", "ROCKS", "RUIN", "SHIPWRECK", "SMALL TREE",
    "STACK", "TOURISM", "TRANSMITTER", "TREE", "VIEW-TOWER", "WALL",
    "WATERTOWER", "Wreck_Base"
];
private _classObstacles = [
    "Wall", "House", "AllVehicles",
    // Wrecks, terrain or mission-placed: a wreck is a Building, not a House, so neither of the
    // two above names one, and an aircraft was created on top of one lying on a pad (F248).
    "Wreck_Base",
    "Land_JunkPile_F", "Land_GarbageContainer_closed_F",
    "Land_GarbageBags_F", "Land_Tyres_F", "Land_GarbagePallet_F",
    "Land_Basket_F", "Land_Sack_F", "Land_Sacks_goods_F",
    "Land_Sacks_heap_F", "Land_BarrelTrash_F",
    // Fortifications, as in the ground list (#850): the header asks for the two to
    // be kept in step and they had drifted. They descend straight from NonStrategic
    // or Strategic, so neither "Wall" nor "House" names them. Measured 8 Oct on open
    // ground, a ring of them was already refused through the flat-ground test, so
    // this is the sweep's own list catching up rather than a new refusal. Pads still
    // excuse them on purpose, see the pad tier.
    "Land_HBarrier_1_F", "Land_HBarrier_3_F", "Land_HBarrier_5_F",
    "Land_HBarrier_Big_F", "Land_HBarrierWall4_F", "Land_HBarrierWall6_F",
    "Land_HBarrierWall_corner_F", "Land_HBarrierWall_corridor_F",
    "Land_HBarrierTower_F",
    "Land_BagFence_Round_F", "Land_BagFence_Long_F",
    "Land_BagFence_Short_F", "Land_BagFence_End_F",
    "Land_BagFence_Corner_F",
    "Land_BagBunker_Small_F", "Land_BagBunker_Large_F",
    "Land_BagBunker_Tower_F",
    "Land_CncBarrier_F", "Land_CncBarrierMedium_F",
    "Land_CncBarrierMedium4_F", "Land_CncShelter_F",
    "Land_CncWall1_F", "Land_CncWall4_F",
    "Land_Razorwire_F"
];

// ------------------------------------------------------------------------
// Obstacles big enough that their body reaches ground their origin does not.
//
// Both engine queries above match on an object ORIGIN, not on its extent, so
// an obstacle is only seen once its own reference point falls inside the search
// radius. Many structures carry their origin at a corner or a front edge rather
// than the middle - _fnc_hangarBayCentre further down exists for exactly that
// reason - so a tent hangar is invisible to this check until the aircraft is
// already most of the way inside it. Measured on Stratis: two airframes parked
// with their hulls three and two metres INSIDE hangar walls, both passing the
// footprint check, because both hangar origins sat just beyond its radius.
//
// So the things whose bodies are big enough to matter get a second, wider look
// that measures the real footprint instead of the origin. Vegetation and the
// small clutter props are deliberately left out of it: their bodies are soft or
// tiny, the origin pass already catches them, and treating tree canopies as
// solid is what refused nearly every camp site on a jungle map before a37e8954.
// ------------------------------------------------------------------------
private _reachTerrainTypes = [
    "BUILDING", "BUNKER", "BUSSTOP", "CHAPEL", "CHURCH", "FENCE", "FORTRESS",
    "FUELSTATION", "HIDE", "HOSPITAL", "HOUSE", "LIGHTHOUSE",
    "POWERSOLAR", "POWERWAVE", "POWERWIND", "QUAY", "RAILWAY",
    "RUIN", "SHIPWRECK", "STACK", "TOURISM", "TRANSMITTER", "VIEW-TOWER",
    "WALL", "WATERTOWER", "Wreck_Base"
];
private _reachClassObstacles = ["Wall", "House", "Wreck_Base"];
// Rocks and other aircraft are measured too, but without the courtesy margin - see the
// second half of the body pass. A rock and a parked neighbour are things not to be ON,
// not things to stand politely back from, and both carry their origin under their own
// bulk so the margin buys nothing. Power lines are left out altogether: a pylon stands
// over its own origin, and on terrains that bake the wire span into the model the box is
// mostly air, which would sterilise a long band of apron for geometry ten metres up.
private _reachTightTerrainTypes = ["ROCK", "ROCKS"];
// How far past the clearance disc to go looking for those bodies. 25m is measured, not
// borrowed: the biggest hangars in the base game run about 25m from origin to far wall.
// fnc_findCompositionSpawnPosition uses +15 with a 25 floor for its buildings and +25 for
// its rocks, so this sits inside the range both of those settled on. Wider costs more than
// it catches, the returned set growing with the square of the radius until the filtering
// is the expense. Anything reaching further than this from its own origin - a fifty metre
// A2 service hangar with the origin at one end - is still measured the old way.
private _reachPad = 25;

// True when this object's real footprint comes within _radius of _pos.
//
// Puts the spot into the object's own frame and clamps it to the model bounding
// box, which gives the exact distance from the spot to the object's true rotated
// rectangle. Same test fnc_findCompositionSpawnPosition uses on buildings, so a
// long hangar approached end-on is refused while the same hangar pointing away is
// correctly accepted. No blanket radius, so widening the search does not start
// refusing ground that is genuinely clear.
private _fnc_bodyReaches = {
    params ["_obj", "_pos", "_radius"];
    private _bbox = boundingBoxReal _obj;
    _bbox params ["_bMin", "_bMax"];
    // Flat things are ground, not obstacles. Measured on the Stratis apron: the paving is laid as
    // invisibleroadway_square_f.p3d, twenty metre squares that exist so vehicles roll on them
    // properly, and they carry a terrain tag that puts them in the query. Measuring their bodies
    // correctly turned the entire apron solid and refused ninety four percent of the parking a UAV
    // could previously use. Runway edge lights and helipads come back the same way, and a helipad is
    // the last thing that should stop an aircraft parking.
    //
    // Height separates them cleanly with nothing borderline in between: a hangar stands eight metres,
    // a wall two, while paving, painted pads and lights are flat or very nearly. Volume would not do
    // it - a long thin wall is only a few cubic metres and has to keep counting.
    if (((_bMax select 2) - (_bMin select 2)) < 1) exitWith { false };
    // Test at the object's OWN height, not at whatever height the caller happened to
    // carry. Callers here mix position, getPos and capsule sample points, so the third
    // component is sometimes ground height and sometimes height above ground. Feeding
    // that difference through the rotation of a tilted object - a rock, a shed on a
    // slope - would push the answer sideways by metres. Levelling with the object removes
    // that. What is left is second order and only on genuinely tilted objects, which the
    // buildings this runs against are not.
    private _flat = [_pos select 0, _pos select 1, (position _obj) select 2];
    private _local = _obj worldToModel _flat;
    private _cx = (((_local select 0) max (_bMin select 0)) min (_bMax select 0));
    private _cy = (((_local select 1) max (_bMin select 1)) min (_bMax select 1));
    private _dx = (_local select 0) - _cx;
    private _dy = (_local select 1) - _cy;
    sqrt ((_dx * _dx) + (_dy * _dy)) < _radius
};

// ------------------------------------------------------------------------
// Session registry. Mission-scope, prevents same-cluster races by
// memoising recently-chosen positions for ~60 s.
// ------------------------------------------------------------------------
if (isNil "ALiVE_airSpawnRegistry") then { ALiVE_airSpawnRegistry = []; };
// Prune entries older than 60 s.
private _now = diag_tickTime;
ALiVE_airSpawnRegistry = ALiVE_airSpawnRegistry select { (_x select 2) + 60 > _now };

private _fnc_registryClear = {
    params ["_pos", "_minSeparation"];
    private _occupied = ALiVE_airSpawnRegistry findIf {
        // Own reservations are exempt (Phase 2a): a profile re-validating on respawn - or ATO reserving
        // a pad that its own sys_profile spawn then re-validates moments later - must not see its OWN
        // 60s reservation as "occupied" and evict itself off its pad (the self-eviction that kept adopted
        // airframes off empty pads). _ownerID "" (every caller that passes no owner, plus the shared
        // flying-ingress entries which carry no 4th element) never matches, so those stay unchanged.
        // The bigger of the two aircraft sets the distance: a small helicopter placed after a
        // Blackfish was kept only its own small distance away and could reserve inside the
        // Blackfish's span. An entry's class gives its size (bounding boxes are cached); an
        // air commander entry holds a tail number instead, so it keeps the incoming size.
        private _entryClass = _x param [1, ""];
        private _entrySep = if (_entryClass isEqualType "" && {isClass (configFile >> "CfgVehicles" >> _entryClass)}) then {
            private _eb = [_entryClass] call ALiVE_fnc_getVehicleBoundingBox;
            ((_eb param [0, 0]) max (_eb param [1, 0])) + 6
        } else { 0 };
        ((_pos distance2D (_x select 0)) < (_minSeparation max _entrySep))
        && {!(_ownerID != "" && {(_x param [3, ""]) isEqualTo _ownerID})}
    };
    _occupied < 0
    // A placed aircraft that has not spawned is only a profile, not an object, so nothing above sees it once
    // its 60 s reservation lapses: the air commander parked a live Mi-24 on the very pad an unspawned Mi-8
    // profile held, and they would have met when it spawned. Any unspawned vehicle profile near the spot holds
    // it, at the same distance a reservation would. The asker's own profile is left out: its id, or (for a
    // caller passing none) a profile of the same class standing where the search is centred.
    && {
        if (isNil "ALiVE_profileSystem" || {isNil "ALIVE_fnc_getNearProfiles"}) exitWith { true };
        private _near = [_pos, (_minSeparation max 12) + 30, ["all", "vehicle"], true] call ALIVE_fnc_getNearProfiles;
        (_near findIf {
            private _pp = [_x, "position", [0,0,0]] call ALiVE_fnc_hashGet;
            private _pc = [_x, "vehicleClass", ""] call ALiVE_fnc_hashGet;
            private _pid = [_x, "profileID", ""] call ALiVE_fnc_hashGet;
            !([_x, "active", false] call ALiVE_fnc_hashGet)
            && {!(_ownerID != "" && {_pid isEqualTo _ownerID})}
            && {!(_pc isEqualTo _vehicleClass && {(_pp distance2D _centerPos) < 1})}
            && {
                private _pb = if (_pc isEqualType "" && {isClass (configFile >> "CfgVehicles" >> _pc)}) then { [_pc] call ALiVE_fnc_getVehicleBoundingBox } else { [] };
                (_pos distance2D _pp) < (_minSeparation max (((_pb param [0, 0]) max (_pb param [1, 0])) + 6))
            }
        }) < 0
    }
};

// ------------------------------------------------------------------------
// Footprint clearance check. Disc-style for both helis and planes - the
// disc covers all asymmetric overhang at the cost of a slight over-
// rejection on long-fuselage planes (acceptable for spawn safety).
//
// _ignore: an array of objects (the helipad or hangar we're spawning
// at) that should not count as obstacles. Without this, helipads of
// class Land_HelipadEmpty_F (which is `isKindOf "House"`) reject
// themselves on every check, and helipads on or beside terrain-tagged
// BUILDING objects reject on the building hosting them.
// ------------------------------------------------------------------------
private _fnc_footprintClear = {
    params ["_pos", "_dir", ["_ignore", []]];
    // Caller-supplied non-obstacles (see _ignoreObjects above) apply at every tier.
    _ignore = _ignore + _ignoreObjects;

    // Water rejection for non-amphibious craft. Helicopters operate over
    // water, but parking on it is a different proposition - reject
    // unconditionally. Mission-makers wanting carrier spawns should
    // route via the ship-deck path upstream.
    //
    // Sampled densely enough that a narrow inlet cannot sit between two samples.
    // Nine points (the centre and eight on the rim at 45 degrees) left 14.5 m of
    // rim unchecked between neighbours on a gunship's 19 m disc and no inner ring
    // at all. Now 24 on the rim, 12 at two thirds and 6 at one third of the
    // radius, plus the centre. Measured on Malden's coast, of 143 dry spots with
    // water inside the disc the old test missed 4 and this one 1.
    private _samples = [_pos];
    { _samples pushBack (_pos getPos [_hazardRadius, _x]) } forEach [0, 15, 30, 45, 60, 75, 90, 105, 120, 135, 150, 165, 180, 195, 210, 225, 240, 255, 270, 285, 300, 315, 330, 345];
    { _samples pushBack (_pos getPos [_hazardRadius * 0.66, _x]) } forEach [0, 30, 60, 90, 120, 150, 180, 210, 240, 270, 300, 330];
    { _samples pushBack (_pos getPos [_hazardRadius * 0.33, _x]) } forEach [0, 60, 120, 180, 240, 300];
    if ({surfaceIsWater _x} count _samples > 0) exitWith { false };

    // Sweep the WHOLE footprint, not nine dots on its edge.
    //
    // This used to test a one metre circle around each of the nine samples
    // above, which for a transport with a forty metre span meant nine small
    // dots on a twenty metre ring and enormous unchecked gaps between them. A
    // hangar or an office block sitting in one of those gaps was missed
    // entirely, the aircraft spawned inside it, and the pair detonated. That
    // destroyed the air commander's own headquarters on one run and took the
    // whole air component offline with it.
    //
    // One query at the hazard radius covers the area the aircraft actually
    // occupies. It is also cheaper than nine, and it fails safe: if nothing
    // clear can be found the tier simply returns nothing and the caller falls
    // back, which is the correct outcome for "there is no room here".
    // Clearance, not merely non-overlap. The hazard radius is the aircraft's own
    // extent, so testing at exactly that distance accepts a wingtip a hand's
    // breadth from a hangar wall: legal, but it looks wrong and leaves nothing
    // for the settling the engine does on spawn. Add a margin so parked aircraft
    // sit with visible room around them.
    private _clearRadius = _hazardRadius + _clearMargin;

    // Origin pass. Cheap, covers every listed type, and rejects on the object
    // reference point. Flat things are let through here as the body pass below lets them
    // through: apron paving squares, painted pads and runway lights are ground to park on.
    // Counting them refused a disc round the middle of every twenty metre paving square,
    // which on Stratis left the whole apron with no spot for a UAV and one each for a
    // helicopter and a jet. Only objects found here pay for the height check.
    private _fnc_standsUp = { boundingBoxReal _this params ["_bMin", "_bMax"]; ((_bMax select 2) - (_bMin select 2)) >= 1 };
    private _terrainHits = (nearestTerrainObjects [_pos, _staticTerrainTypes, _clearRadius, false, true]) - _ignore;
    if (_terrainHits findIf { _x call _fnc_standsUp } >= 0) exitWith { false };

    private _classHits = (nearestObjects [_pos, _classObstacles, _clearRadius]) - _ignore;
    if (_classHits findIf { _x call _fnc_standsUp } >= 0) exitWith { false };

    // Body pass. Both queries above are blind to anything whose origin sits outside
    // the disc, however far its walls reach in, which is how airframes ended up
    // parked inside hangars. Look further out for the big stuff and measure the real
    // footprint. Both halves of the sweep get this: terrain-authored structures are
    // the worse offender of the two, since they are the largest objects on any map
    // and on terrains with no hangar data they are all that stands between the
    // aircraft and a building.
    //
    // What this costs. Candidates the origin pass already threw out skip it entirely.
    // But do not read that as free: on the pad tier the exemptions below deliberately
    // excuse the surrounding structures, and on the apron and field tiers the candidate
    // has already been shown to be flat open ground, so at those three sites the origin
    // pass usually accepts and this runs on most candidates that reach it. Each half
    // stops at the first hit rather than gathering all four sets.
    private _reachRadius = _clearRadius + _reachPad;
    private _hits = (nearestTerrainObjects [_pos, _reachTerrainTypes, _reachRadius, false, true]) - _ignore;
    if (_hits findIf { [_x, _pos, _clearRadius] call _fnc_bodyReaches } >= 0) exitWith { false };

    _hits = (nearestObjects [_pos, _reachClassObstacles, _reachRadius]) - _ignore;
    if (_hits findIf { [_x, _pos, _clearRadius] call _fnc_bodyReaches } >= 0) exitWith { false };

    // Rocks and other aircraft are measured against the hull alone, with no courtesy
    // margin. The margin exists so a parked aircraft is not left a hand's breadth off a
    // hangar wall; applied to a neighbour it refuses ground nobody is on. Stratis pads sit
    // 30.08m apart, and a transport on the next pad reaches its hull to within about 15m,
    // so charging the margin against it would refuse an aircraft the pad beside its own
    // and send it to open ground. Overlap is still refused, which is all that is wanted.
    private _tightRadius = _hazardRadius + _reachPad;
    _hits = (nearestObjects [_pos, ["AllVehicles"], _tightRadius]) - _ignore;
    if (_hits findIf { [_x, _pos, _hazardRadius] call _fnc_bodyReaches } >= 0) exitWith { false };

    _hits = (nearestTerrainObjects [_pos, _reachTightTerrainTypes, _tightRadius, false, true]) - _ignore;
    if (_hits findIf { [_x, _pos, _hazardRadius] call _fnc_bodyReaches } >= 0) exitWith { false };

    true
};

// ------------------------------------------------------------------------
// Hangar door verification. Returns true if the hangar has at least one
// recognisable door animation source AND all such sources reach phase
// >= 0.95 after an instant open.
//
// Source names come from CfgVehicles >> typeOf veh >> AnimationSources;
// SQF has no run-time command that lists them, so we enumerate the
// config sub-class and filter by name substring.
// ------------------------------------------------------------------------
private _fnc_doorsOpenable = {
    params ["_hangar"];
    private _hangarType = typeOf _hangar;
    private _numDoors = getNumber (configFile >> "CfgVehicles" >> _hangarType >> "numberOfDoors");
    // Doorless hangars (tent hangars, open-fronted shelters) are
    // accessible by design - accept without further checks.
    if (_numDoors <= 0) exitWith { true };

    private _animSrcsConfig = configFile >> "CfgVehicles" >> _hangarType >> "AnimationSources";
    private _doorSources = [];
    if (isClass _animSrcsConfig) then {
        for "_i" from 0 to (count _animSrcsConfig - 1) do {
            private _entry = _animSrcsConfig select _i;
            if (isClass _entry) then {
                private _name = configName _entry;
                private _l = toLower _name;
                // CBA_fnc_find expects [haystack, needle].
                if (([_l, "door"] call CBA_fnc_find != -1) || ([_l, "hangar"] call CBA_fnc_find != -1)) then {
                    _doorSources pushBack _name;
                };
            };
        };
    };
    // numberOfDoors > 0 but no recognisable source - treat as
    // accessible (the doors are conceptual, no animation gate).
    if (count _doorSources == 0) exitWith { true };

    private _allOpen = true;
    {
        _hangar animateSource [_x, 1, true];
        if ((_hangar animationSourcePhase _x) < 0.95) exitWith { _allOpen = false };
    } forEach _doorSources;
    _allOpen
};

// ------------------------------------------------------------------------
// Hangar bbox-centre helper - returns the world-space centre of the
// hangar's bounding box. Many hangar models have their origin at a
// corner or front edge rather than the bay centre, so position _hangar
// is unreliable for both the orientation raycast and the spawn point.
// modelToWorld converts a local-space bbox-centre back to world coords
// using the hangar's actual rotation and origin.
// ------------------------------------------------------------------------
private _fnc_hangarBayCentre = {
    params ["_hangar"];
    private _bbox = boundingBoxReal _hangar;
    _bbox params ["_min", "_max"];
    private _localCentre = [
        ((_min select 0) + (_max select 0)) / 2,
        ((_min select 1) + (_max select 1)) / 2,
        0
    ];
    // Returned on the ground (height 0 above terrain). It used to carry the
    // terrain's height above sea level, which callers stored as a height above
    // ground: on a 30 m high airfield the aircraft was made 30 m up and dropped
    // through the hangar roof, and the bay-occupied check looked 30 m above
    // the floor and never saw a parked aircraft.
    private _world = _hangar modelToWorld _localCentre;
    _world set [2, 0];
    _world
};

// ------------------------------------------------------------------------
// Hangar auto-orient.
//
// Casts 4 rays from the bay centre at the building's cardinal axes
// (baseDir, baseDir+90, baseDir+180, baseDir+270). Whichever model
// axis is along the long axis of the bay, the door is at one of
// those four cardinals - never at a diagonal, so testing diagonals
// would only produce off-axis aircraft orientations.
//
// The rays do NOT ignore the hangar; walls block them, the open
// door is a hole in the GEOM lod (animateSource phase 1 ran in the
// door-precondition check earlier in the tier), and the longest
// clear distance identifies the door direction.
//
// For both-ends-open tent hangars (Land_TentHangar_V1_F is the
// canonical case), two cardinals end up with similar clear
// distances because either opening leads to clear airfield. A
// road-bearing tiebreaker picks whichever opening faces the
// nearest taxiway / apron, biasing parked aircraft to face out
// toward the active surface where they'd naturally taxi from.
//
// Final fallback: the ALIVE_problematicHangarBuildings override
// list, applied when the raycast couldn't find any clear path
// (bay centre outside the bay, or GEOM lod missing).
// ------------------------------------------------------------------------
private _fnc_orientHangar = {
    params ["_hangar", "_bayCentre"];

    // Two-stage orient:
    //
    //   Stage 1 -- raycast 4 cardinals from bay centre, identify
    //   which AXIS (pair of cardinals 180 deg apart) is the
    //   "long" axis by comparing average clear distance. The long
    //   axis runs through the hangar's open end(s); the short
    //   axis runs perpendicular into the side walls.
    //
    //   Stage 2 -- between the 2 cardinals along the long axis,
    //   pick whichever is closest to the bearing from bay centre
    //   to the nearest road / taxiway / apron object within 80 m.
    //   For one-ended hangars the road is on the apron side -> picks
    //   the opening end. For two-ended tent hangars (Land_TentHangar_V1_F
    //   on Stratis) both ends are openings; road bearing picks
    //   whichever end faces the active taxiway.
    //
    // Earlier approaches that failed:
    //   - "Longest single cardinal" -- broke on SS hangars in tight
    //     rows where the opening direction was blocked by an
    //     adjacent hangar at 21 m and the back wall at 24 m won.
    //   - "Doesn't hit own GEOM" -- A2 hangar GEOM lods returned
    //     hits on the hangar in all 4 directions for middle hangars.
    //   - "Road bearing only" -- regressed Stratis tents because
    //     the road is perpendicular to the long axis, not along it.
    //
    // This hybrid uses raycasts for AXIS detection (robust against
    // adjacent-building contamination because both long-axis ends
    // get equal contamination, both still beat the side cardinals
    // which hit walls at ~5-15 m) and road bearing for END
    // selection (robust against ambiguous tied distances because
    // the road is an unambiguous external signal).
    private _baseDir = direction _hangar;
    private _rayLen = 60;

    private _fnc_clearDist = {
        params ["_dir"];
        private _start = AGLToASL (_bayCentre vectorAdd [0, 0, 1.5]);
        private _end = _start vectorAdd [_rayLen * sin _dir, _rayLen * cos _dir, 0];
        private _hits = lineIntersectsSurfaces [_start, _end, objNull, objNull, true, 1, "GEOM", "NONE"];
        if (count _hits == 0) exitWith { _rayLen };
        (_hits select 0 select 0) distance _start
    };

    private _fnc_angDiff = {
        params ["_a", "_b"];
        abs (((_a - _b) + 540) mod 360 - 180)
    };

    // Sample all 4 cardinals.
    private _c0 = _baseDir;
    private _c1 = _baseDir + 90;
    private _c2 = _baseDir + 180;
    private _c3 = _baseDir + 270;
    private _d0 = [_c0] call _fnc_clearDist;
    private _d1 = [_c1] call _fnc_clearDist;
    private _d2 = [_c2] call _fnc_clearDist;
    private _d3 = [_c3] call _fnc_clearDist;

    // Identify long axis. Pair A = (baseDir, baseDir+180); pair B =
    // (baseDir+90, baseDir+270). Whichever pair has the higher
    // average clear distance is the long axis.
    private _avgA = (_d0 + _d2) / 2;
    private _avgB = (_d1 + _d3) / 2;
    private _longCardinals = if (_avgA >= _avgB) then {
        [[_c0, _d0], [_c2, _d2]]
    } else {
        [[_c1, _d1], [_c3, _d3]]
    };

    // End selection logic:
    //   - If both long-axis cardinals have similar clear distance
    //     (within 15 m -- e.g. two-ended tent hangars where both
    //     openings are unblocked, or hangars where the GEOM is
    //     ambiguous), use road bearing as tiebreaker.
    //   - Otherwise, the cardinal with the greater clear distance
    //     is the more sensible opening (unobstructed vs partially
    //     blocked). The 15 m tied tolerance is wide enough that the
    //     SS-hangar-in-tight-row case (23.9 vs 21.3, diff 2.6 m)
    //     falls into the "use road bearing" branch -- both ends are
    //     blocked by neighbours, road bearing picks the apron side.
    //   - For one-ended hangars with a clearly unblocked opening
    //     (e.g. ServiceHangars where one end is 60 m clear and the
    //     other is 15 m), the larger clear distance wins outright
    //     and road bearing is not consulted.
    private _d0Long = (_longCardinals select 0) select 1;
    private _d1Long = (_longCardinals select 1) select 1;
    private _clearDelta = abs (_d0Long - _d1Long);
    private _useRoadTiebreaker = _clearDelta < 15;

    // Default = longer-clear long-axis cardinal when we're in the
    // "clear delta is significant" branch (delta >= 15 m).
    // Otherwise default to baseDir + 180, the historical convention
    // for A2-era hangars where one-ended models open opposite their
    // setDir. Road tiebreaker (below) overrides if a road is found.
    private _result = if (!_useRoadTiebreaker) then {
        if (_d0Long >= _d1Long) then {
            (_longCardinals select 0) select 0
        } else {
            (_longCardinals select 1) select 0
        }
    } else {
        // Tied long axis: prefer the cardinal closest to
        // baseDir+180 (the A2 convention). Falls through to road
        // tiebreaker below if a road exists.
        private _convDir = _baseDir + 180;
        private _convDiff0 = [_convDir, (_longCardinals select 0) select 0] call _fnc_angDiff;
        private _convDiff1 = [_convDir, (_longCardinals select 1) select 0] call _fnc_angDiff;
        if (_convDiff0 <= _convDiff1) then {
            (_longCardinals select 0) select 0
        } else {
            (_longCardinals select 1) select 0
        }
    };

    // Wider road search than the usual 80 m -- airfields often have
    // RoadBase objects only along the perimeter / access road, not
    // along the taxiway itself (the taxiway is a terrain-surface
    // runway, not a road object). 200 m catches perimeter roads
    // and access tracks for typical airfields.
    private _nearRoads = _bayCentre nearRoads 200;
    private _roadDir = -1;
    if (_useRoadTiebreaker && {count _nearRoads > 0}) then {
        private _nearestRoad = _nearRoads select 0;
        {
            if ((_bayCentre distance2D _x) < (_bayCentre distance2D _nearestRoad)) then {
                _nearestRoad = _x;
            };
        } forEach _nearRoads;
        _roadDir = _bayCentre getDir (position _nearestRoad);

        private _diff0 = [_roadDir, (_longCardinals select 0) select 0] call _fnc_angDiff;
        private _diff1 = [_roadDir, (_longCardinals select 1) select 0] call _fnc_angDiff;
        _result = if (_diff0 <= _diff1) then {
            (_longCardinals select 0) select 0
        } else {
            (_longCardinals select 1) select 0
        };
    };

    // DIAG-STRIP orient result. Strip per
    // strategy_diag_strip_cleanup_pass.md.
    if (!isNil "ALiVE_airSpawn_debug" && {ALiVE_airSpawn_debug}) then {
        [
            "DIAG-STRIP orientHangar result: type=%1, model=%2, baseDir=%3, samples=[[%4,%5],[%6,%7],[%8,%9],[%10,%11]], longAxis=[%12,%13], clearDelta=%14, useRoad=%15, roadDir=%16, chosenDir=%17 (delta=%18)",
            typeOf _hangar,
            toLower(getText(configFile >> "CfgVehicles" >> (typeOf _hangar) >> "model")),
            _baseDir,
            _c0, _d0, _c1, _d1, _c2, _d2, _c3, _d3,
            _d0Long, _d1Long,
            _clearDelta,
            _useRoadTiebreaker,
            _roadDir,
            _result,
            ((_result - _baseDir) + 540) mod 360 - 180
        ] call ALiVE_fnc_dump;
    };

    _result
};

// ------------------------------------------------------------------------
// Runway / taxiway exclusion check for the apron tier.
// ------------------------------------------------------------------------
// Runways and taxiways only. This runs on every air placement, and the wider survey
// of the whole airfield area is not read here.
private _airfieldGeom = [_centerPos, _maxDistance max 500, false] call ALiVE_fnc_getAirfieldGeometry;
_airfieldGeom params ["_runwaySegments", "_taxiwaySegments"];

// Heading of the runway aircraft parked here should line up with, or -1 when
// nothing can supply one.
//
// The tiers below used to read this straight off the first runway segment, and on
// most missions that segment has no length: only an authored runway attribute or a
// tagged object produces one with two distinct ends, and where neither exists the
// survey falls back to recording each runway p3d as a single point. Asking a point
// for its bearing gives `pos getDir pos`, which is 0, so aircraft meant to line up
// with the runway were lined up with due north instead, on every field that had
// not been marked up by hand.
//
// First choice is the airside cache, which has already worked out a runway axis per
// airfield from the best source available to it: an authored segment, else the
// terrain's own ILS approach data, else a line fitted through the scattered runway
// pieces. Capsule kind 1 is that axis and it is already in memory on every machine,
// so reading it costs a lookup rather than another survey of the field.
private _runwayHeading = -1;
if (!isNil "ALiVE_airsideFields" && {!(ALiVE_airsideFields isEqualTo [])}) then {
    private _px = _centerPos select 0;
    private _py = _centerPos select 1;
    private _nearest = -1;
    private _nearestDist = 1e10;
    private _fieldCount = count ALiVE_airsideFields;
    for "_f" from 0 to (_fieldCount - 1) do {
        private _field = ALiVE_airsideFields select _f;
        private _dx = _px - ((_field select 0) select 0);
        private _dy = _py - ((_field select 0) select 1);
        // Squared, because this only ever gets compared against another of its own.
        private _d = (_dx * _dx) + (_dy * _dy);
        // Only a field this position actually sits on gets to speak for its runway.
        // Nearest alone is not enough: an airstrip the cache never mapped would take
        // its heading from an airport kilometres away and look confidently wrong,
        // where falling through to the segments below reads the real one. Twice the
        // stored radius, so a dispersal pad just outside the survey circle still
        // counts. The squared radius is already in the cache at record index 2.
        if (_d < _nearestDist && {_d <= (_field select 2) * 4}) then {
            _nearestDist = _d; _nearest = _f;
        };
    };
    if (_nearest >= 0 && {_nearest < count ALiVE_airsideFields}) then {
        private _caps = (ALiVE_airsideFields select _nearest) select 3;
        {
            private _cap = _x;
            // Kind 1 is the runway. Its inverse squared length is 0 when the capsule
            // collapsed to a disc, which means the cache could not find an axis for
            // this field either, so there is no bearing to take from it.
            if ((_cap select 7) == 1 && {(_cap select 6) > 0}) exitWith {
                _runwayHeading = [_cap select 0, _cap select 1, 0]
                          getDir [_cap select 2, _cap select 3, 0];
            };
        } forEach _caps;
    };
};

// The cache builds one airfield per frame from mission start, so an aircraft placed
// in the first moments can arrive before it is ready. Fall back to the longest
// segment the survey above returned, skipping any with no length rather than
// believing the due north they would otherwise report.
if (_runwayHeading < 0) then {
    private _longestRunway = 0;
    {
        _x params ["_segStart", "_segEnd"];
        private _segLen = _segStart distance2D _segEnd;
        if (_segLen > 1 && {_segLen > _longestRunway}) then {
            _longestRunway = _segLen;
            _runwayHeading = _segStart getDir _segEnd;
        };
    } forEach _runwaySegments;
};

// The hangars near a point, for the hangar mouths and the hangar tier. ALIVE_airBuildingTypes holds
// either classname fragments ("hangar") or, in every index the web indexer made, full model paths
// ("a3\structures_f\ind\airport\hangar_f.p3d"). Matching only classnames found nothing on those
// terrains, so no plane was ever put in a hangar there. A model path is matched against the
// building's own model; a fragment against its classname as before. The list also holds runway and
// taxiway pieces, which are never a hangar. Asks for buildings only, not every object in range.
private _fnc_nearHangars = {
    params ["_pos", "_radius"];
    private _models = [];
    private _parts = [];
    {
        private _e = toLower _x;
        if (_e select [0, 1] == "\") then { _e = _e select [1] };
        if ((_e find ".p3d") > 0) then {
            if ((_e find "runway") < 0 && {(_e find "\roads") < 0} && {(_e find "taxiway") < 0}) then { _models pushBackUnique _e };
        } else {
            _parts pushBackUnique _e;
        };
    } forEach ALIVE_airBuildingTypes;
    private _near = (nearestTerrainObjects [_pos, ["BUILDING", "HOUSE"], _radius, false, true])
        + (nearestObjects [_pos, ["House", "Building"], _radius, true]);
    private _hangars = (_near arrayIntersect _near) select {
        private _t = toLower (typeOf _x);
        private _m = toLower ((getModelInfo _x) select 1);
        if (_m select [0, 1] == "\") then { _m = _m select [1] };
        (_m in _models) || {_t != "" && {(_parts findIf { [_t, _x] call CBA_fnc_find != -1 }) >= 0}}
    };
    // nearest first, as nearestObjects gave them before
    [_hangars, [_pos], { _x distance2D _input0 }, "ASCEND"] call BIS_fnc_sortBy
};

private _fnc_pointToSegmentDist2D = {
    params ["_p", "_a", "_b"];
    private _ax = _a select 0; private _ay = _a select 1;
    private _bx = _b select 0; private _by = _b select 1;
    private _px = _p select 0; private _py = _p select 1;
    private _dx = _bx - _ax; private _dy = _by - _ay;
    private _lenSq = _dx*_dx + _dy*_dy;
    if (_lenSq < 0.01) exitWith { sqrt ((_px-_ax)^2 + (_py-_ay)^2) };
    private _t = (((_px-_ax)*_dx) + ((_py-_ay)*_dy)) / _lenSq;
    _t = 0 max (_t min 1);
    private _qx = _ax + _t*_dx;
    private _qy = _ay + _t*_dy;
    sqrt ((_px-_qx)^2 + (_py-_qy)^2)
};

// A public road passes every other test here: it is paved, dead flat, and kept
// clear of obstacles by design, which is precisely the profile the apron and
// field tiers go looking for. Aircraft parked across one block traffic and look
// wrong, so the road network has to be asked directly.
//
// Surface type cannot settle it. The apron tier accepts "road" as a paved
// surface, and to the flatness check a road is indistinguishable from an ideal
// parking spot.
//
// Airfield parking is exempt. Some terrains build aprons and hardstanding out of
// road pieces, and refusing those outright would empty the apron tier on exactly
// the maps where it earns its keep. Kind 3 is parking: somewhere aircraft are
// meant to sit rather than a thoroughfare.
private _fnc_clearOfRoad = {
    params ["_pos"];

    // Test the footprint, not only the centre. A wingtip overhanging the
    // carriageway is still parked on the road.
    private _onRoad = isOnRoad _pos
        || {[0, 90, 180, 270] findIf {isOnRoad (_pos getPos [_hazardRadius, _x])} > -1};
    if (!_onRoad) exitWith { true };

    !isNil "ALiVE_fnc_isAirside"
        && {!(ALiVE_airsideFields isEqualTo [])}
        && {[_pos, 0, [3]] call ALiVE_fnc_isAirside}
};

private _fnc_clearOfRunwayTaxiway = {
    params ["_pos"];
    private _taxiBuffer   = _hw + 8;   // half-width + AI taxi clearance
    private _runwayBuffer = _hw + 12;  // half-width + active runway clearance

    // Ask the airfield model first, where one has been built.
    //
    // The segment lists below come from scanning for runway and taxiway OBJECTS,
    // and on a terrain whose runway is painted into the ground texture rather than
    // built from objects there is almost nothing to find. Stratis is exactly that
    // case: the segments are a few sparse fragments, the gaps between them are wide
    // open, and aircraft were being parked on the runway edge through one of them.
    //
    // The mission start airfield pass fits a proper centreline from whatever
    // evidence the terrain does offer and stores it with a sensible width, plus the
    // approach strips off each end. Runway and taxiway only: parking areas are
    // where aircraft are supposed to sit, so kind 3 is deliberately not consulted.
    // One condition, one exitWith, at the function's own level. Nesting the
    // exitWith inside a then-block would exit only that block and the function
    // would carry on and return true, silently ignoring the answer.
    if (!isNil "ALiVE_fnc_isAirside"
        && {!(ALiVE_airsideFields isEqualTo [])}
        && {[_pos, _hw + 8, [1,2]] call ALiVE_fnc_isAirside}) exitWith { false };

    if (_taxiwaySegments findIf {
        _x params ["_segStart", "_segEnd", "_segHW"];
        ([_pos, _segStart, _segEnd] call _fnc_pointToSegmentDist2D) < (_segHW + _taxiBuffer)
    } >= 0) exitWith { false };
    if (_runwaySegments findIf {
        _x params ["_segStart", "_segEnd", "_segHW"];
        ([_pos, _segStart, _segEnd] call _fnc_pointToSegmentDist2D) < (_segHW + _runwayBuffer)
    } >= 0) exitWith { false };
    true
};

// ------------------------------------------------------------------------
// Hangar doorways.
// ------------------------------------------------------------------------
// A doorway is invisible to every clearance test above it. The mouth is open
// space, so an aircraft parked squarely in front of one overlaps nothing and
// passes the origin sweep, the body sweep and the tight sweep alike. Measured
// in game: V-44 gunships lined up across the front of three Stratis tent
// hangars, nothing else able to get in or out.
//
// Only the approach is refused, not the building. Parking alongside a hangar
// stays legal, because refusing the whole footprint would sterilise most of a
// cramped apron and push a wide airframe out into the hills.
//
// Worked out once here rather than per candidate. The open-end test needs a
// raycast, the field tier walks a lot of candidates, and the answer is the same
// for all of them.
//
// Both ends are tested. A Stratis tent hangar is open at each end, so picking
// one the way the orient helper does would leave the other doorway blocked. A
// one-ended hangar answers false for its back wall and keeps that ground.
private _mouths = [];
if (_preference in ["auto", "apron", "field"] && {!isNil "ALIVE_airBuildingTypes"}) then {
    private _nearHangars = [_centerPos, _maxDistance] call _fnc_nearHangars;
    {
        private _h = _x;
        private _bb = boundingBoxReal _h;
        _bb params ["_bmin", "_bmax"];
        private _ex = ((_bmax select 0) - (_bmin select 0)) / 2;
        private _ey = ((_bmax select 1) - (_bmin select 1)) / 2;
        // The doors are at the ends of the LONG axis: that is the way a hangar
        // is driven into, and the short axis runs into the side walls.
        private _axisIsY = _ey >= _ex;
        private _half = _ex max _ey;         // to the end wall
        private _halfWide = _ex min _ey;     // to a side wall, so the door width
        private _cx = ((_bmin select 0) + (_bmax select 0)) / 2;
        private _cy = ((_bmin select 1) + (_bmax select 1)) / 2;
        {
            private _sign = _x;
            // Start just inside the end and fire outwards. Clearing the whole
            // ray means the end is open; hitting something at once means a wall.
            private _inner = if (_axisIsY) then {
                [_cx, _cy + (_sign * (_half - 1)), 1.5]
            } else {
                [_cx + (_sign * (_half - 1)), _cy, 1.5]
            };
            private _outer = if (_axisIsY) then {
                [_cx, _cy + (_sign * (_half + 4)), 1.5]
            } else {
                [_cx + (_sign * (_half + 4)), _cy, 1.5]
            };
            private _hits = lineIntersectsSurfaces [
                ATLToASL (_h modelToWorld _inner), ATLToASL (_h modelToWorld _outer),
                objNull, objNull, true, 1, "GEOM", "NONE"
            ];
            if (count _hits == 0) then {
                _mouths pushBack [_h, _axisIsY, _sign, _half, _halfWide];
            };
        } forEach [1, -1];
    } forEach _nearHangars;
};

// Depth scales with the aircraft, so a gunship is held further off a doorway
// than a light plane, and neither is measured by a number picked in advance.
private _mouthDepth = _vehLen max _vehWid;

private _fnc_clearOfHangarMouth = {
    params ["_p"];
    private _clear = true;
    {
        _x params ["_h", "_axisIsY", "_sign", "_half", "_halfWide"];
        private _m = _h worldToModel _p;
        private _along = if (_axisIsY) then { (_m select 1) * _sign } else { (_m select 0) * _sign };
        private _across = if (_axisIsY) then { abs (_m select 0) } else { abs (_m select 1) };
        if (_along > _half && {_along < _half + _mouthDepth} && {_across <= _halfWide}) exitWith {
            _clear = false;
        };
    } forEach _mouths;
    _clear
};

// ------------------------------------------------------------------------
// Cascade.
// ------------------------------------------------------------------------
private _found = [];
// Which tier answered, for the log line at the end. Nothing recorded it before,
// so a successful placement left no trace of HOW it was reached: a pad tier that
// found no pads and a pad tier that found one and refused it looked identical
// from outside, and those two want opposite fixes.
private _tier = "";
private _padRef = "";
private _minSeparation = (_vehLen max _vehWid) + 6;

// Tier 1: helipad (helis + VTOLs, never UAVs - per design rule).
if (count _found == 0 && {_preference in ["auto", "helipad"]} && {_isHeli || _isVTOL} && !_isUAV) then {
    private _heliClasses = ["HeliH", "HelipadCircle_F", "HelipadSquare_F", "Land_HelipadEmpty_F", "Land_HelipadSquare_F", "Land_HelipadCircle_F"];
    private _candidates = nearestObjects [_centerPos, _heliClasses, _maxDistance];
    // Why each pad was turned down, so a base whose pads are all unusable can say
    // which kind of unusable. A helicopter on the grass beside perfectly good
    // looking pads took two people three days to explain, and the answer was
    // burned-out wrecks parked on them, which the log could have said at once.
    private _noSlot = 0;   // another aircraft reserved it
    private _blocked = 0;  // something is standing on it
    private _other = 0;    // somebody else's pad, or an ATO slot too far away
    {
        if (count _found > 0) exitWith {};
        private _padPos = position _x;
        private _padDir = direction _x;
        // Own-pad fast-path: this validator is re-run when a heli that is ALREADY parked on a
        // pad is re-validated (the ATO reposition-on-return path passes its live airframe). If a
        // candidate pad is essentially where THIS aircraft's OWN airframe already sits, accept it
        // outright, ahead of the registry and footprint rejections, so a sibling heli reserved-on
        // or parked-near an adjacent pad cannot evict this airframe from the pad it owns and dump
        // it onto open ground (the pad then sitting empty).
        // GATED on the caller's OWN airframe (_ownVeh) being at this pad - NOT "any Air nearby".
        // The old any-Air proxy misfired when a sibling was DISPLACED onto this aircraft's authored
        // pad: a fresh placement then grabbed the occupied pad via this fast-path and spawned one
        // airframe on top of another. A fresh placement passes objNull (no own airframe yet), so it
        // now correctly falls through to the registry + footprint + occupied-pad checks below and
        // deconflicts onto a distinct pad.
        if (_padPos distance2D _centerPos < 3 && {!isNull _ownVeh} && {alive _ownVeh} && {_ownVeh distance2D _padPos < 5}) exitWith { _tier = "T1PAD-OWN"; _found = [_padPos, _padDir]; };
        // An ATO-stamped pad is one aircraft's slot marker, not shared parking, so it is offered only
        // when it is near the spot being asked for. The measured failure was an Apache being handed a
        // stray pad 88m away that a gunship had left behind on 5-degree grass, abandoning the real
        // helipad it already held.
        //
        // The threshold is bracketed by two measurements rather than borrowed from a constant:
        //
        //   ~0m    an aircraft's own pad - the profile position IS the pad
        //   30.08m the ADJACENT pad on a Stratis airfield, legitimately wanted after a pad swap
        //   88m    the measured harm - an Apache dragged onto a gunship's abandoned pad
        //
        // 60m sits clear of both. 30m was tried first and refused a helicopter the neighbouring pad by
        // eight centimetres, sending it 104m to an apron disc, because real pad spacing lands exactly on
        // that line. 5m was tried before that and was worse still: ATO deliberately leaves an AI landing
        // up to 30m off its slot (fnc_ATO.sqf:8407-8408 skips the reposition inside 30m), the aircraft
        // despawns where it stands, and its next respawn searches from THERE rather than from startPos.
        //
        // Deliberately a distance test and not an ownership one. An owner id has to be released when an
        // aircraft is lost or replaced, and nothing here ever deletes a pad or clears a tag; an identity
        // scheme was tried and reverted after it blacklisted replacements, then let siblings steal pads,
        // then overrode physical occupancy. Distance needs no lifecycle at all.
        //
        // Note the own-airframe fast path above does NOT rescue this case: the only caller passing a
        // live hull is _fnc_safeReposition, and its callers pass the stored slot while the hull is
        // elsewhere, so it is never within 5m of the pad under test. This distance rule is what keeps
        // an aircraft its own pad, not that exemption. A terrain-authored pad carries no mark.
        if ((_x getVariable ["ALiVE_atoStamped", false]) && {_padPos distance2D _centerPos > 60}) then { _other = _other + 1; continue };
        // A pad another module made for one landing or one job is not parking.
        // Logistics, tasking and the command tablet put invisible pads down for
        // their own helicopters to land on, and they are pads to this search
        // like any other, so an aircraft could be handed one as its stand while
        // the helicopter it was made for was on its way in. They are marked when
        // they are made. The mission maker's own invisible pads carry no mark and
        // stay on offer.
        //
        // This is not the ownership scheme the comment above records reverting.
        // That one tagged a pad with the aircraft it belonged to, and had to be
        // released when the aircraft was lost or replaced. This mark says the pad
        // is nobody's parking at all: it is set once, when the pad is made, never
        // changes, and goes when the pad goes.
        if !((_x getVariable ["ALiVE_padOwner", ""]) isEqualTo "") then { _other = _other + 1; continue };
        if !([_padPos, _minSeparation] call _fnc_registryClear) then { _noSlot = _noSlot + 1; continue };
        // Filter the helipad object itself (and any host building it
        // sits on, picked up via 2 m proximity) out of the obstacle
        // returns, so the helipad doesn't count as the obstacle that
        // blocks its own check.
        // A helipad is a deliberate landing spot: whoever placed it accepted the
        // structures around it, and pads are very often tucked against a tower or a
        // hangar and ringed by camp set-dressing (HESCO, sandbags, sack piles). So
        // ignore static structures across the whole footprint, and also ignore the
        // class-table clutter (junk props, non-terrain-tagged barriers) - but that
        // clutter only out in the clearance MARGIN, beyond the aircraft's own hazard
        // radius, where nothing the aircraft physically occupies can reach it. Clutter
        // standing inside the rotor/fuselage disc still rejects the pad, and vehicles
        // (AllVehicles) are never ignored at any distance, so a pad with something
        // parked on it - or an obstacle actually in the rotor's way - is still refused.
        // Completes cb3776ae, which widened the sweep to the whole disc and excused
        // House/Building + terrain-tagged clutter to match, but left the class-query
        // clutter (runtime-spawned camp props) with no ignore term, so deliberate pads
        // were rejected and helis dropped onto open dirt beside the camp.
        // Ignore our OWN airframe when re-validating in place: if the fast-path above missed
        // because a large airframe's model origin sits >5m from the HeliH point, the footprint
        // sweep must not reject the pad on the craft's own hull and evict it onto open ground.
        // objNull (a fresh placement) adds nothing, so a SIBLING parked on the pad is still rejected.
        private _ignore = [_x];
        if (!isNull _ownVeh) then { _ignore pushBack _ownVeh };
        // The structure exemptions reach as far as the sweep does, margin plus the body
        // pad. They have to move together: the moment the sweep starts seeing a hangar by
        // its walls rather than its origin, an exemption still measured from the origin
        // stops covering it, and every pad deliberately tucked against a tower or a hangar
        // is refused on the very building it belongs to. That is the fault cb3776ae was
        // written to clear, and it would come straight back.
        private _padIgnoreRadius = _hazardRadius + _clearMargin + _reachPad;
        _ignore = _ignore
            + (nearestObjects [_padPos, ["House", "Building"], _padIgnoreRadius])
            // Two terrain queries rather than one wide one. Only the reach list can be a
            // hit beyond the disc, so asking for the full list out there would drag every
            // tree in a wooded clearing into the ignore array and make every later
            // subtraction walk them for nothing.
            + (nearestTerrainObjects [_padPos, _staticTerrainTypes, (_hazardRadius + _clearMargin), false, true])
            + (nearestTerrainObjects [_padPos, _reachTerrainTypes, _padIgnoreRadius, false, true])
            // Clutter is excused only where it cannot be under the aircraft. That used to
            // be judged on the prop origin, which let a pile whose middle stood at twenty
            // metres off a nineteen metre disc be excused while its body sat six metres
            // inside the rotors. Judge it on the body, the same way the sweep now does.
            //
            // This query reaches as far as the sweep does as well. It is the only exemption
            // covering runtime-spawned Wall-class barriers, and the sweep now finds those by
            // their bodies out to the same distance. Left at the old radius, a camp pad ringed
            // by barrier segments would be refused on its own set-dressing, which is exactly
            // what cb3776ae was written to stop.
            + ((nearestObjects [_padPos, (_classObstacles - ["AllVehicles"]), _padIgnoreRadius]) select { !([_x, _padPos, _hazardRadius] call _fnc_bodyReaches) });
        // A wreck is not set-dressing. Whether terrain-placed or put down by the mission, one whose body reaches
        // under the aircraft stays an obstacle: the structure exemptions above caught wrecks too (a wreck is a
        // Building), so a helicopter was created on top of one lying on a pad (F248). Terrain wrecks often carry
        // no class, so their model name is checked as well.
        _ignore = _ignore select {
            !((_x isKindOf "Wreck_Base" || {"wreck" in toLower ((getModelInfo _x) select 0)}) && {[_x, _padPos, _hazardRadius] call _fnc_bodyReaches})
        };
        if !([_padPos, _padDir, _ignore] call _fnc_footprintClear) then { _blocked = _blocked + 1; continue };
        _tier = "T1PAD"; _padRef = typeOf _x;
        _found = [_padPos, _padDir];
    } forEach _candidates;

    // Said plainly and NOT behind the debug switch, because this is the explanation
    // for something a mission maker can see with their own eyes: aircraft parked on
    // open ground next to a row of helipads. It only fires when pads were actually
    // found and every one was refused, so it cannot chatter on a base that simply
    // has no pads.
    if (count _found == 0 && {count _candidates > 0}) then {
        ["ALIVE FASP - %1 helipad(s) within %2 m of %3 and none usable for %4 (%5 occupied, %6 already taken by another aircraft, %7 reserved to a module or too far from an ATO slot). Parking falls back to a hangar, apron or open ground.",
            count _candidates, round _maxDistance, _centerPos, _vehicleClass,
            _blocked, _noSlot, _other] call ALiVE_fnc_dump;
    };
};

// Tier 2: hangar (manned planes only - helis and UAVs of any class
// must use helipads / aprons / field per design rule).
if (count _found == 0 && {_preference in ["auto", "hangar"]} && _isPlane && !_isUAV) then {
    if (!isNil "ALIVE_airBuildingTypes") then {
        // by classname fragment or model path, buildings only (_fnc_nearHangars)
        private _hangars = [_centerPos, _maxDistance] call _fnc_nearHangars;
        {
            if (count _found > 0) exitWith {};
            private _hangar = _x;
            private _hPos = [_hangar] call _fnc_hangarBayCentre;

            // Bbox fit. BIS_fnc_boundingBoxDimensions returns
            // [width, length, height] in the building's local axes,
            // which don't necessarily map to the aircraft's local
            // axes - sort dimensions and compare longest-to-longest,
            // shortest-to-shortest so the orientation mismatch
            // doesn't produce false rejections.
            private _hangarSize = _hangar call BIS_fnc_boundingBoxDimensions;
            private _hLong  = (_hangarSize select 0) max (_hangarSize select 1);
            private _hShort = (_hangarSize select 0) min (_hangarSize select 1);
            private _vLong  = _vehLen max _vehWid;
            private _vShort = _vehLen min _vehWid;
            if (_hLong < _vLong) then { continue };
            if (_hShort < _vShort) then { continue };
            // Vertical clearance for rotor / tail.
            if ((count _hangarSize >= 3) && {(_hangarSize select 2) > 0 && (_hangarSize select 2) < _vehHt}) then { continue };

            // Is anything already parked in the bay?
            //
            // The bbox-fit test above says the aircraft FITS the hangar. It said
            // nothing about whether the hangar was empty, and until now nothing else
            // asked, so a returning aircraft was set down on top of whatever was
            // already in there and the pair detonated.
            //
            // Only vehicles are looked for, deliberately. The full obstacle sweep the
            // other tiers run would cost five spatial queries per candidate here, and
            // every plane placed at mission start reaches this tier, so that is paid
            // on the startup path for coverage this does not need: every reported case
            // is an aircraft set down on another aircraft or on a wreck, and both are
            // vehicles. One query answers that. Structures are not consulted at all,
            // which also sidesteps the reason the sweep was skipped in the first place,
            // that a hangar reports itself as an obstacle.
            //
            // The aircraft being re-validated in place does not count against itself,
            // and neither does anything the caller has already said to disregard, which
            // is how a crewed profile's own pilots avoid rejecting their own hangar.
            //
            // Placed before the door test on purpose: that test walks the hangar's
            // animation config and physically opens its doors, so an occupied hangar is
            // now refused without paying for that, and without doors being swung open on
            // a hangar this then turns down.
            // Bounded by the HANGAR, not by the aircraft. This asks the engine for
            // everything within a distance, and that question does not stop at a wall,
            // so a radius sized to the aircraft plus its courtesy margin reaches out
            // through the sides of an ordinary hangar and onto the apron. A lorry
            // driving past the doors would then cost a bay that was empty. Half the
            // building's narrower side is the distance from the middle of the bay to
            // the nearest wall, so it keeps the question inside the building. Whichever
            // is smaller wins: a snug hangar is measured by the hangar, a cavernous one
            // by the aircraft, and neither reaches outside.
            private _bayRadius = (_hazardRadius + _clearMargin) min (_hShort / 2);
            private _bayBlockers = (nearestObjects [_hPos, ["AllVehicles"], _bayRadius])
                - [_ownVeh] - _ignoreObjects;
            if (count _bayBlockers > 0) then { continue };


            // Door precondition.
            if !([_hangar] call _fnc_doorsOpenable) then { continue };

            // Auto-orient. Pass the bay centre we already computed
            // so the orient raycast starts from the same point the
            // aircraft will spawn at.
            private _hDir = [_hangar, _hPos] call _fnc_orientHangar;


            // Kept as well as the sweep, not instead of it: this catches a slot another
            // aircraft has just been promised but has not yet occupied, which no amount
            // of looking at the world can see.
            if !([_hPos, _minSeparation] call _fnc_registryClear) then { continue };

            _tier = "T2HANGAR";
            _found = [_hPos, _hDir];
        } forEach _hangars;
    };
};

// Tier 2.5: wide-airframe open dispersal (large plane / VTOL).
//
// A wide VTOL (Blackfish-class, ~29 m span) fits no helipad and no hangar, so it
// falls to the apron and field tiers where Stratis's uniform concrete paint and
// gap-riddled taxiway capsules park it half over a movement surface or on a road
// (RPT-proven: a wing over a taxiway from a grass dispersal, a belly on a dirt
// road, a straddle of the concrete taxiway). Ask the ground under the WHOLE
// footprint instead: an airframe standing entirely on open, non-paved, non-road
// ground cannot overhang a concrete taxiway/runway nor sit on a road, whatever
// the capsule coverage.
//
// GRACEFUL: a PREFERENCE pass, not a hard gate. It searches the SAME _maxDistance
// the apron/field tiers use (no radius relaxation - a distant field was
// explicitly rejected), so any spot it finds is in taxi range of the field. If no
// fully-off-pavement open spot exists nearby it finds nothing, count stays 0, and
// the tiers below run unchanged as the fallback. Scoped to wide PLANES only, so
// every heli taking a real pad at tier 1 and every normal plane on the apron are
// untouched.
// Nearest first. The distance used to be picked at random each try and the first
// spot that passed was taken, so an answer 20 m away and one 380 m away were
// equally likely and the aircraft usually ended up somewhere in between. That is
// how a Blackfish came to stand 80 to 380 m from the airfield with open ground
// much closer, and why a wide aircraft moved every time it was respawned: this
// same search runs at the aircraft's own position and answers somewhere else.
// The distance now grows with the attempt: the anchor itself first, then steadily
// wider, out to the same limit as before. Same 500 tries, same tests in the same
// order, same stop on the first hit; only the order of distances changes.
if (count _found == 0 && _wideAirframe && {_preference in ["auto", "apron", "field"]}) then {
    private _openDir = if (_runwayHeading >= 0) then { _runwayHeading } else { random 360 };
    for "_i" from 1 to 500 do {
        if (count _found > 0) exitWith {};
        // Eight bearings, one per 45-degree sector, at each distance before it
        // grows: one random bearing per distance could still miss open ground
        // 60 m away and answer 300 m out.
        private _radius = (_maxDistance * ((floor ((_i - 1) / 8)) / 62)) min _maxDistance;
        private _pos = _centerPos getPos [_radius, (((_i - 1) mod 8) * 45) + (random 45)];
        // Whole footprint off pavement and off road - the decisive test.
        if !([_pos] call _fnc_footprintOffPavement) then { continue };
        // Slope / clear-around, identical to the field tier so behaviour matches.
        if ((_pos isFlatEmpty [-1, -1, 0.3, _hazardRadius, 0, false, objNull]) isEqualTo []) then { continue };
        // Belt-and-suspenders: object/capsule taxiway model too (a terrain whose
        // taxiway is built from objects on non-paved ground would pass the surface
        // test but not this), plus sibling deconfliction and the full
        // obstacle / water / building footprint sweep the other tiers apply.
        if !([_pos] call _fnc_clearOfRunwayTaxiway) then { continue };
        // A doorway is open space, so nothing above this can see it.
        if !([_pos] call _fnc_clearOfHangarMouth) then { continue };
        if !([_pos, _minSeparation] call _fnc_registryClear) then { continue };
        if !([_pos, _openDir] call _fnc_footprintClear) then { continue };
        _tier = "T25WIDE";
        _found = [_pos, _openDir];
    };
};

// Tier 3: apron (planes; helis as final fallback if no hangar fit).
if (count _found == 0 && {_preference in ["auto", "apron"]}) then {
    // Parking pre-pass. buildAirsideCache infers where aircraft are meant to
    // SIT - authored ALiVE_parking tags, the far ends of taxi routes, and the
    // hangar and helipad discs - and stores them as kind-3 capsules. Unlike the
    // random paved sample below, these sit OFF the runway and taxiway movement
    // surfaces by construction, which is what a wide VTOL needs when every real
    // pad is taken: a hardstand near the field rather than a broad concrete
    // sample that _fnc_onNarrowStrip (weak on Stratis's uniform concrete) and
    // the capsule-gapped taxiway exclusion can both wave through onto a live
    // taxiway. Prefer a real parking disc; the random loop stays as the fallback
    // when every disc is blocked.
    //
    // Trust the kind-3 classification and skip the narrow-strip test here (a
    // parking disc is meant to be broad), but still run footprint, registry and
    // runway/taxiway checks so a mis-inferred or occupied disc self-rejects: a
    // helipad disc already holding an aircraft, a hangar-centre disc (a BUILDING
    // terrain hit), or a taxi tail that is really a runway hold point on a
    // kind-2 taxiway. The registry check deconflicts sibling VTOLs, one airframe
    // per parking spot.
    if (!isNil "ALiVE_airsideFields" && {!(ALiVE_airsideFields isEqualTo [])}) then {
        private _parkDir = if (_runwayHeading >= 0) then { _runwayHeading } else { random 360 };
        {
            if (count _found > 0) exitWith {};
            private _caps = _x select 3;
            {
                private _cap = _x;
                if (count _found > 0) exitWith {};
                if ((_cap select 7) == 3) then {
                    private _pCentre = [_cap select 0, _cap select 1, 0];
                    if ((_pCentre distance2D _centerPos) <= _maxDistance) then {
                        private _r = _cap select 4;
                        private _cands = [_pCentre];
                        if (_r > (_hazardRadius + 4)) then {
                            private _ring = (_r - _hazardRadius) min (_r * 0.6);
                            { _cands pushBack (_pCentre getPos [_ring, _x]) } forEach [0, 60, 120, 180, 240, 300];
                        };
                        {
                            if (count _found > 0) exitWith {};
                            private _pos = _x;
                            if ([_pos] call _fnc_clearOfRoad && {[_pos] call _fnc_clearOfRunwayTaxiway} && {[_pos, _minSeparation] call _fnc_registryClear} && {[_pos, _parkDir] call _fnc_footprintClear} && {[_pos] call _fnc_clearOfHangarMouth}) then {
                                _tier = "T3APRON";
                                _found = [_pos, _parkDir];
                            };
                        } forEach _cands;
                    };
                };
            } forEach _caps;
        } forEach ALiVE_airsideFields;
    };

    // Paved-surface match by SUBSTRING, case-insensitive. An exact-name list
    // does not survive contact with real terrains: Stratis Air Station's apron
    // reports GdtStratisConcrete, so an exact list rejected all 300 samples and
    // this tier silently returned nothing on the map it is most needed on.
    // The sibling ground validator hit the same wall and solved it this way, and
    // it names GdtStratisConcrete in its own comment.
    private _surfaceAllowed = ["asphalt", "concrete", "road", "runway", "pave", "tarmac"];
    // Random-sample inside _maxDistance, reject anything outside paved
    // surface, anything inside runway/taxiway exclusion, anything that
    // fails footprint or registry checks.
    for "_i" from 1 to 300 do {
        if (count _found > 0) exitWith {};
        private _pos = _centerPos getPos [random _maxDistance, random 360];
        private _surface = toLower (surfaceType _pos);
        if ((_surface select [0, 1]) == "#") then { _surface = _surface select [1] };
        if (_surfaceAllowed findIf {_surface find _x > -1} < 0) then { continue };
        // Reject a narrow taxiway/runway strip the capsule model missed (planes
        // only -- a heli lifts vertically and does not taxi a departure path, so
        // a heli on a strip does not stall take-offs, and gating here keeps a
        // pad-less heli off the distant-field fallback b0675164 fixed).
        if (_isPlane && {[_pos] call _fnc_onNarrowStrip}) then { continue };
        if !([_pos] call _fnc_clearOfRoad) then { continue };
        if !([_pos] call _fnc_clearOfRunwayTaxiway) then { continue };
        // A doorway is open space, so nothing above this can see it.
        if !([_pos] call _fnc_clearOfHangarMouth) then { continue };
        if !([_pos, _minSeparation] call _fnc_registryClear) then { continue };
        // Aircraft on apron: orient roughly toward the runway if we
        // know one, otherwise random. Aircraft will be repositioned
        // by AI taxi when it engages.
        private _dir = if (_runwayHeading >= 0) then { _runwayHeading } else { random 360 };
        if !([_pos, _dir] call _fnc_footprintClear) then { continue };
        _tier = "T3APRON-RWY";
        _found = [_pos, _dir];
    };
};

// Tier 4: field fallback. Same heuristic as the ground validator's
// stage 3 with relaxed surface set (helis can land on more surfaces
// than ground vehicles can drive on, but slope still matters).
if (count _found == 0 && {_preference in ["auto", "field"]}) then {
    // Blocklist rather than allowlist here, for the same reason as the apron
    // tier above: an allowlist cannot know every terrain's bespoke surface
    // names. Reject what an aircraft genuinely should not sit on and let the
    // slope and footprint checks below do the real work.
    private _surfaceBlocked = ["beach", "sand", "mud", "seabed", "swamp", "water"];
    // Nearest first, eight bearings per distance, as tier 2.5 does: a random
    // distance per try sent a Blackfish 380 m out with clear ground 60 m away.
    for "_i" from 1 to 500 do {
        if (count _found > 0) exitWith {};
        private _pos = _centerPos getPos [(_maxDistance * ((floor ((_i - 1) / 8)) / 62)) min _maxDistance, (((_i - 1) mod 8) * 45) + (random 45)];
        private _surface = toLower (surfaceType _pos);
        if ((_surface select [0, 1]) == "#") then { _surface = _surface select [1] };
        if (_surfaceBlocked findIf {_surface find _x > -1} > -1) then { continue };
        // A flat concrete taxiway/runway strip in a capsule gap passes this
        // blocklist and the isFlatEmpty test below; reject it here too, because
        // the apron tier's apron->field retry and the auto-cascade both feed the
        // field tier (planes only, same reasoning as the apron tier).
        if (_isPlane && {[_pos] call _fnc_onNarrowStrip}) then { continue };
        // Slope / clear-around check.
        if ((_pos isFlatEmpty [-1, -1, 0.3, _hazardRadius, 0, false, objNull]) isEqualTo []) then { continue };
        // Roads clear this tier's blocklist and its flatness test effortlessly,
        // being neither sand nor sloped nor cluttered, so they need refusing by
        // name here as well as on the apron.
        if !([_pos] call _fnc_clearOfRoad) then { continue };
        // Runway / taxiway exclusion still applies in field tier - we
        // never want to drop an aircraft on an active path even by
        // random luck.
        if !([_pos] call _fnc_clearOfRunwayTaxiway) then { continue };
        // A doorway is open space, so nothing above this can see it.
        if !([_pos] call _fnc_clearOfHangarMouth) then { continue };
        if !([_pos, _minSeparation] call _fnc_registryClear) then { continue };
        private _dir = random 360;
        if !([_pos, _dir] call _fnc_footprintClear) then { continue };
        _tier = "T4FIELD";
        _found = [_pos, _dir];
    };
};


// Reserve the chosen position in the session registry.
if (count _found > 0) then {
    ALiVE_airSpawnRegistry pushBack [_found select 0, _vehicleClass, _now, _ownerID];
};

// F9 (DIAG-STRIP): log a validator failure so the next over-subscribed test can confirm whether
// F4a's _ownVeh pass cleared the []. Read-only, fires only on failure. Strip with the ATO air diags.
// Which tier answered, and what it anchored on. A placement that looks wrong from
// outside is nearly always the wrong TIER winning rather than a bad position within
// the right one, and until now nothing said which. T4FIELD for a helicopter means no
// pad was found at all, which points at the pad class list rather than at any
// rejection; T1PAD means a pad was taken. Behind the existing debug switch, so a
// reporter can turn it on without a build.
if (count _found > 0 && {!isNil "ALiVE_airSpawn_debug"} && {ALiVE_airSpawn_debug}) then {
    ["ALIVE FASP chose tier=%1 for %2 at %3 (pref=%4 maxDist=%5 anchoredOn=%6 offset=%7m)",
        _tier, _vehicleClass, _found select 0, _preference, _maxDistance,
        if (_padRef isEqualTo "") then { "-" } else { _padRef },
        round ((_found select 0) distance2D _centerPos)] call ALiVE_fnc_dump;
};

if (count _found == 0 && {_preference != "helipad"}) then {
    // NOTE: the "helipad"-pref probe (Phase 2c pad search) returns [] whenever no empty pad is nearby -
    // the common case - so it is excluded here to avoid spamming; only the auto/apron/field misses log.
    ["ALIVE FASP returned [] for %1 at %2 (pref=%3 ownVeh=%4 maxDist=%5)", _vehicleClass, _centerPos, _preference, (if (isNull _ownVeh) then {"objNull"} else {typeOf _ownVeh}), _maxDistance] call ALiVE_fnc_dump;
};

_found
