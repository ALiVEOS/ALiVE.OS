#include "\x\alive\addons\mil_OPCOM\script_component.hpp"
SCRIPT(OPCOMtrenches);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_OPCOMtrenches

Description:
Fieldworks (#22). A straight trench, facing the enemy: the ground is cut down
along the line, the trench is lined, and the trees, bushes, fences and rocks in
the way are hidden. Dug by an AI Commander in front of an objective it holds,
by a Frontline commander along its front line (in segments, "frontSegments"),
or at a mission maker's markers in any mission. Server only.

The floor is 2.4 m wide and 1.1 m down, shallow enough for a soldier standing
in it to see and shoot over the lip. The cut follows the ground along the line
(the floor is not levelled) and ramps out at each end. The terrain grid decides
how fine the cut can be: a map whose cell is over 10 m is left alone. TerrainLib
moves the ground when it is loaded, the game's own command when it isn't.

A site is refused, with the reason in the RPT, when any of these is true:
- the cell is over 10 m, or the cut would move more than 400 vertices
- any of it is water or near sea level
- a building is within 12 m, a road within 10 m, or it's on an airfield
- the ground falls more than 1.5 m across the line or 3 m along it
- anything that isn't part of the map stands in it (an object, a unit, a mine)
- another commander's trench, or one of the Earthworks mod, already holds one of its vertices
- a player is within the profile spawn radius (so nobody sees the ground drop)

What it is lined with comes from CfgALiVETrenchPieces, every class whose mod is
loaded: wooden frames on both walls, soil over the cut ground beside them,
sandbags on both lips (the front ones low enough to fire over, high enough to
hide a crouched man), Chameleon Trenches earth blocks when that mod is loaded,
and the obstacle belt out in front (razor wire, and Czech hedgehogs too). An
obstacle is left out where it would stand on a road, in water or against
something.

A mission maker can mark their own: a rectangle marker named
ALiVE_trench_line_<anything> is dug at the start along its long side, facing
the marker's direction when the marker is wider than it is tall.

A trench is kept on its objective as trench = [end A, end B, depth, pieces] and
trenchDug, which a saved mission keeps; on load the commander's loop digs it
again from the untouched ground (the "restore" path of build).

Parameters:
Array - the operation's arguments
String - the operation:
    "detectPieces" [] - the pieces to use, an array of HashMaps (empty when none)
    "plan"   [centre, dir, length, objectiveID, restoring, marked] - a HashMap
             with the cut, or with "veto" set to the reason it can't go there
             (restoring or marked: no unit, object or player check; marked:
             an airfield is allowed). A 9th argument, true, is a trench a
             player or Zeus digs: no player check, the rest stands. A 10th,
             objects the unit and object checks leave out: the player digging it
    "build"  [plan] - digs, places the pieces and hides what's in the way;
             returns the trench record (scheduled: call it from a spawn)
    "markers" [cutGrass, belt] - digs every ALiVE_trench_line_ rectangle marker
             (scheduled); returns their records
    "frontSegments" [line, home, back, segment, gap] - a front line (points
             [x,y]) cut into straight segments set back "back" metres toward
             "home" (a point on the commander's own side): [[centre, dir to
             the enemy, length], ...]; a line of one point gives one segment
             there
    "spendPool" [faction, cost] - takes cost from the faction's force pool;
             true when paid (or there is no pool, or cost is 0)
    "restore" [record] - puts the ground back, removes the pieces, shows
             what was hidden and frees the vertices

Returns:
As above

Author:
Jman
---------------------------------------------------------------------------- */
// The plan's "belt" (0 none, 1 wire, 2 wire and hedgehogs) and "cutGrass" decide which pieces go in.

params [["_args", []], ["_operation", "", [""]]];

private _result = nil;

// What can really be in the way of a trench (#1269, #1271, #1272): a man, a vehicle, a crate or a placed object. Never
// an effect the game makes on a player's own machine (blowing leaves and grass, insects, particles, sounds: single
// player and player-hosted games have them, a dedicated server doesn't), a helper sign, a dropped weapon, an animal,
// a game logic, anything hidden, anything carried on a unit or vehicle, or an object with no size
private _fnc_solid = {
    private _t = typeOf _this;
    if (_t == "" || {!isClass (configFile >> "CfgVehicles" >> _t)} || {!isNull attachedTo _this} || {isObjectHidden _this}) exitWith { false };
    if ((["Logic", "Animal", "Helper_Base_F", "WeaponHolder", "WeaponHolderSimulated", "ThingEffect"] findIf { _this isKindOf _x }) >= 0) exitWith { false };
    if (_this isKindOf "AllVehicles") exitWith { true };
    !((toLower getText (configFile >> "CfgVehicles" >> _t >> "simulation")) in ["thingeffect", "windanomaly", "fire", "alwaysshow", "invisible"])
        && {((boundingBoxReal _this) select 2) > 0.1}
};

switch (_operation) do {

    case "detectPieces": {
        _result = missionNamespace getVariable "ALiVE_OPCOM_trenchPieces";
        if (isNil "_result") then {
            // every class whose mod (if it needs one) is loaded and whose object exists
            _result = (("true" configClasses (configFile >> "CfgALiVETrenchPieces")) select {
                private _patch = getText (_x >> "cfgPatchesName");
                (_patch == "" || {isClass (configFile >> "CfgPatches" >> _patch)}) && {isClass (configFile >> "CfgVehicles" >> getText (_x >> "pieceClass"))}
            }) apply {
                private _mat = getText (_x >> "material");
                private _height = getArray (_x >> "height");
                createHashMapFromArray [
                    ["name", configName _x],
                    ["class", getText (_x >> "pieceClass")],
                    ["step", getNumber (_x >> "step") max 1],
                    ["sides", getArray (_x >> "sides")],
                    ["across", getNumber (_x >> "across")],
                    ["jitter", getNumber (_x >> "acrossJitter")],
                    ["heightAt", getNumber (_x >> "heightAt")],
                    ["height", [_height param [0, 0], _height param [1, _height param [0, 0]]]],
                    ["facing", getNumber (_x >> "facing")],
                    ["texture", getNumber (_x >> "groundTexture") == 1],
                    ["material", [_mat, ""] select (_mat == "" || {!fileExists _mat})],
                    ["hideSelections", getArray (_x >> "hideSelections")],
                    ["endCap", getNumber (_x >> "endCap") == 1],
                    ["onFloor", getNumber (_x >> "onFloor") == 1],
                    ["cutsGrass", getNumber (_x >> "cutsGrass") == 1],
                    ["top", [getNumber (_x >> "top"), -99] select !isNumber (_x >> "top")],
                    ["dropCap", getNumber (_x >> "dropCap")],
                    ["decal", getNumber (_x >> "decal") == 1],
                    ["belt", getNumber (_x >> "belt")],
                    ["fit", getNumber (_x >> "fit") == 1],
                    ["aridClass", getText (_x >> "aridClass")],
                    ["aridSkip", getNumber (_x >> "aridSkip") == 1],
                    ["fitStep", getNumber (_x >> "fitStep") == 1]
                ]
            };
            missionNamespace setVariable ["ALiVE_OPCOM_trenchPieces", _result];
            ["OPCOM: trench pieces %1", [(_result apply { _x get "name" }) joinString ", ", "none"] select (_result isEqualTo [])] call ALiVE_fnc_dump;
        };
    };

    case "plan": {
        _args params ["_centre", "_dir", "_length", ["_oid", "", [""]], ["_restoring", false, [false]], ["_marked", false, [false]], ["_joints", [[], []], [[]]], ["_share", "", [""]], ["_byHand", false, [false]], ["_ignore", [], [[]]]];
        // a joint is where this stretch meets the next one at a bend: [corner on the centre line, miter normal]. The
        // cut runs on at full depth past a joint instead of ramping up, so the floor is one through the turn, and the
        // ground the neighbour holds (an owner starting _share) is no veto
        private _veto = { _result set ["veto", _this]; };
        _result = createHashMapFromArray [["veto", ""], ["oid", _oid], ["dir", _dir], ["length", _length], ["joints", _joints]];
        private _jS = (_joints param [0, []]) isNotEqualTo [];
        private _jE = (_joints param [1, []]) isNotEqualTo [];
        private _depth = missionNamespace getVariable ["ALiVE_OPCOM_trenchDepth", 1.1];
        private _width = missionNamespace getVariable ["ALiVE_OPCOM_trenchWidth", 2.4];
        private _info = getTerrainInfo;
        private _cell = _info select 2;
        private _sea = _info select 4;
        _result set ["depth", _depth];
        _result set ["cell", _cell];
        if (_cell > (missionNamespace getVariable ["ALiVE_OPCOM_trenchMaxCell", 10])) exitWith { (format ["the terrain cell is %1 m", _cell]) call _veto };

        // along the line and toward the enemy, as unit vectors in the map plane
        private _n = [sin _dir, cos _dir, 0];
        private _a = [cos _dir, -(sin _dir), 0];
        private _c = [_centre select 0, _centre select 1, 0];
        private _half = _length / 2;
        _result set ["ends", [_c vectorAdd (_a vectorMultiply -_half), _c vectorAdd (_a vectorMultiply _half)]];
        // each joint to the end it is at: the trench runs along _a, which points either way along the front
        private _jOrd = [[], []];
        { if (_x isNotEqualTo []) then { _jOrd set [[0, 1] select (((((_x select 0) vectorDiff _c) vectorDotProduct _a)) > 0), _x] } } forEach _joints;
        _joints = _jOrd;
        _jS = (_joints select 0) isNotEqualTo [];
        _jE = (_joints select 1) isNotEqualTo [];
        _result set ["joints", _joints];
        // the vertices within half a cell of the floor go to full depth, plus the line's slant to the grid. A whole
        // cell left a pit three cells wide with the lining standing in it like a fence (TR43, 2 Nov)
        private _band = _width / 2 + 0.5 * _cell * ((abs sin _dir) + (abs cos _dir));
        private _tail = 2 * _cell;
        private _profile = { getTerrainHeightASL (_c vectorAdd (_a vectorMultiply (((_this max -_half) min _half)))) };
        // the lining reaches further out than the cut: what's in its way is checked and hidden too (obstacles
        // far out in front are checked one by one when they're placed)
        private _outer = _band;
        {
            if ((_x get "across") < 10) then { _outer = _outer max (_width / 2 + (_x get "across") + (_x get "jitter") + 4.6) };
        } forEach ([[], "detectPieces"] call ALiVE_fnc_OPCOMtrenches);
        _result set ["width", _width];

        // the vertices: the band at full depth below the ground along the centre line, the ends blended out over
        // two cells; the ground is never raised
        private _reach = _half + _tail + _outer + _cell;
        private _x0 = floor (((_c select 0) - _reach) / _cell);
        private _x1 = ceil (((_c select 0) + _reach) / _cell);
        private _y0 = floor (((_c select 1) - _reach) / _cell);
        private _y1 = ceil (((_c select 1) + _reach) / _cell);
        private _points = [];
        private _orig = [];
        private _keys = [];
        private _cells = missionNamespace getVariable ["ALiVE_OPCOM_trenchCells", createHashMap];
        private _claimed = "";
        private _wet = false;
        for "_i" from _x0 to _x1 do {
            for "_j" from _y0 to _y1 do {
                private _v = [_i * _cell, _j * _cell, 0];
                private _rel = _v vectorDiff _c;
                private _t = _rel vectorDotProduct _a;
                private _w = abs (_rel vectorDotProduct _n);
                if (_t >= -(_half + ([_tail, _cell] select _jS)) && {_t <= (_half + ([_tail, _cell] select _jE))} && {_w <= _band}) then {
                    private _h = getTerrainHeightASL _v;
                    private _f = if ((_t > _half && _jE) || {_t < -_half && _jS}) then { 1 } else { (1 - (((abs _t) - _half) max 0) / _tail) max 0 };
                    private _target = ((_t call _profile) - _depth * _f) min _h;
                    private _k = format ["%1_%2", _i, _j];
                    // any vertex in the band, cut or not: a crater already below the floor here would leave a hump
                    // when it fills back in
                    private _owner = _cells getOrDefault [_k, ""];
                    if (_owner == "" && {["holds", [_i, _j]] call ALiVE_fnc_earthworksGround}) then { _owner = "Earthworks" };
                    if (_owner != "" && {_owner != _oid} && {_share == "" || {(_owner find _share) != 0}}) then { _claimed = _owner };
                    if ((_h - _target) > 0.01) then {
                        if (surfaceIsWater _v || {_target < (_sea + 0.5)}) then { _wet = true };
                        _points pushBack [_v select 0, _v select 1, _target];
                        _orig pushBack [_v select 0, _v select 1, _h];
                        _keys pushBack _k;
                    };
                };
            };
        };
        if (_points isEqualTo []) exitWith { "nothing to cut" call _veto };
        if (count _points > (missionNamespace getVariable ["ALiVE_OPCOM_trenchMaxVerts", 400])) exitWith { (format ["the cut moves %1 vertices", count _points]) call _veto };
        if (_claimed != "") exitWith { (format ["another trench (%1) holds the ground", _claimed]) call _veto };
        if (_wet) exitWith { "water or sea level" call _veto };
        // the slope: across the line at each cell along it, and along the line end to end
        private _alongHeights = [];
        private _across = 0;
        for "_t" from -_half to _half step _cell do {
            private _p = _c vectorAdd (_a vectorMultiply _t);
            _alongHeights pushBack (getTerrainHeightASL _p);
            _across = _across max (abs ((getTerrainHeightASL (_p vectorAdd (_n vectorMultiply _band))) - (getTerrainHeightASL (_p vectorAdd (_n vectorMultiply -_band)))));
        };
        if (_across > (missionNamespace getVariable ["ALiVE_OPCOM_trenchCrossFall", 1.5])) exitWith { (format ["the ground falls %1 m across the line", _across toFixed 1]) call _veto };
        if (((selectMax _alongHeights) - (selectMin _alongHeights)) > 3) exitWith { (format ["the ground falls %1 m along the line", ((selectMax _alongHeights) - (selectMin _alongHeights)) toFixed 1]) call _veto };

        _result set ["points", _points];
        _result set ["orig", _orig];
        _result set ["keys", _keys];

        // what's in the footprint, by along and across distance from the line
        private _inside = { params ["_p", ["_pad", 0]]; private _rel = ([_p select 0, _p select 1, 0]) vectorDiff _c; ((abs (_rel vectorDotProduct _a)) <= (_half + _tail + _pad)) && {(abs (_rel vectorDotProduct _n)) <= (_outer + _pad)} };
        private _radius = _reach + 15;
        if ((nearestTerrainObjects [_c, ["BUILDING","HOUSE","CHURCH","CHAPEL","FUELSTATION","HOSPITAL","LIGHTHOUSE","TRANSMITTER","WATERTOWER","BUNKER","FORTRESS","VIEW-TOWER","POWER LINES","RAILWAY","RUIN"], _radius, false, true]) findIf { [getPosATL _x, 12] call _inside } >= 0) exitWith { "a building is too close" call _veto };
        if (((_c nearRoads _radius) findIf { [getPosATL _x, 10] call _inside }) >= 0) exitWith { "a road is too close" call _veto };
        if (!_marked && {!isNil "ALiVE_fnc_isAirside"} && {([_c, _half + 10] call ALiVE_fnc_isAirside)}) exitWith { "it's on an airfield" call _veto };
        // the map's own trees, bushes, fences, walls and rocks are hidden; anything else in the way stops the dig
        private _mapObjects = nearestTerrainObjects [_c, [], _radius, false, true];
        _result set ["hide", (nearestTerrainObjects [_c, ["TREE","SMALL TREE","BUSH","FENCE","WALL","ROCK","ROCKS","HIDE"], _radius, false, true]) select { !isObjectHidden _x && {[getPosATL _x, 1] call _inside} }];
        if (!_restoring) then {
            // only what can really be in the way counts (_fnc_solid, at the top)
            private _foreign = ((nearestObjects [_c, [], _radius, true]) - _mapObjects - _ignore) select { _x call _fnc_solid && {[getPosATL _x, 2] call _inside} };
            if (_foreign isNotEqualTo []) exitWith { (format ["%1 is in the way", typeOf (_foreign select 0)]) call _veto };
            // _ignore: the one player digging it by hand, who stands beside the outline; anyone else still stops it
            if ((((_c nearEntities [["CAManBase", "LandVehicle", "Air", "Ship", "StaticWeapon"], _radius]) - _ignore) findIf { [getPosATL _x, 2] call _inside }) >= 0) exitWith { "a unit or vehicle is in the way" call _veto };
            if ((allMines findIf { [getPosATL _x, 2] call _inside }) >= 0) exitWith { "a mine is in the way" call _veto };
            private _spawn = missionNamespace getVariable ["ALIVE_spawnRadius", 300];
            if !(_spawn isEqualType 0) then { _spawn = 300 };
            // a trench a player or Zeus digs (#1264) is dug in front of them: only the commander's and the War Room's wait for nobody near
            if (!_byHand && {([_c, _spawn max 300] call ALiVE_fnc_anyPlayersInRange) > 0}) exitWith { "a player is within the spawn radius" call _veto };
        };
    };

    case "build": {
        _args params ["_plan"];
        if (!isServer) exitWith { _result = [] };
        if ((_plan getOrDefault ["type", "trench"]) != "trench") exitWith { _result = [[_plan], "buildWork"] call ALiVE_fnc_OPCOMtrenches };
        private _points = _plan get "points";
        private _oid = _plan get "oid";
        private _cells = missionNamespace getVariable ["ALiVE_OPCOM_trenchCells", createHashMap];
        { _cells set [_x, _oid] } forEach (_plan get "keys");
        missionNamespace setVariable ["ALiVE_OPCOM_trenchCells", _cells];
        (_plan get "ends") params ["_e0", "_e1"];
        private _dir = _plan get "dir";
        private _n = [sin _dir, cos _dir, 0];
        private _a = [cos _dir, -(sin _dir), 0];
        private _len = _e0 distance2D _e1;
        private _wall = (_plan getOrDefault ["width", 2.4]) / 2;
        private _joints = _plan getOrDefault ["joints", [[], []]];
        private _jS = (_joints param [0, []]) isNotEqualTo [];
        private _jE = (_joints param [1, []]) isNotEqualTo [];
        private _set = [[], "detectPieces"] call ALiVE_fnc_OPCOMtrenches;
        // where each piece goes, with its height read from the ground before it's cut: [piece, centre, height,
        // side, ground fall along the piece]
        private _spots = [];
        private _blocked = {
            params ["_p"];
            surfaceIsWater _p || {isOnRoad _p} || {(nearestTerrainObjects [_p, ["BUILDING","HOUSE","WALL","FENCE","TREE","ROCK","ROCKS","BUNKER","RUIN"], 3, false, true]) isNotEqualTo []}
                || {((nearestObjects [_p, [], 3, true]) select { _x call _fnc_solid }) isNotEqualTo []}
        };
        // the ground palette (Jman 11 Dec): on arid ground a piece takes its arid class, or is left out when it has
        // none that matches (the Apex earth only comes grass and forest, so arid trenches are breastworks)
        private _ground = toLower (surfaceType ((_e0 vectorAdd _e1) vectorMultiply 0.5));
        private _arid = (["dirt", "sand", "desert", "dry", "stony", "stone", "gravel", "rock", "beach", "soil", "volcano"] findIf { (_ground find _x) >= 0 }) >= 0;
        _set = _set select { !(_arid && {_x getOrDefault ["aridSkip", false]}) };
        private _clsOf = { params ["_pc"]; private _ac = _pc getOrDefault ["aridClass", ""]; [_pc get "class", _ac] select (_arid && {_ac != ""}) };
        // a fitted piece is measured once: its long side runs along the line, a step a little under its length, its
        // inner edge on the wall. The list is shared by every trench: two dug at the same moment both added half the
        // piece's width, and the earth stood that much too far out in every later trench as well. So the check and the
        // change are one step
        {
            if ((_x getOrDefault ["fit", false]) && {!(_x getOrDefault ["fitted", false])}) then {
                private _tmp = createSimpleObject [_x get "class", [0, 0, 0], true];
                private _bb = boundingBoxReal _tmp;
                deleteVehicle _tmp;
                private _sx = ((_bb select 1) select 0) - ((_bb select 0) select 0);
                private _sy = ((_bb select 1) select 1) - ((_bb select 0) select 1);
                private _wide = (_sx min _sy) / 2;
                isNil {
                    if (_x getOrDefault ["fitted", false]) exitWith {};
                    _x set ["step", ((_sx max _sy) * 0.6) max 1];   // the ends are rounded: 0.92 left gaps between pieces (TRF 11 Dec)
                    _x set ["across", (_x get "across") + _wide];
                    _x set ["heightAt", (_x get "heightAt") + _wide];
                    _x set ["longY", _sy > _sx];
                    _x set ["fitted", true];
                };
            };
        } forEach _set;
        // a piece spaced by its own length: the class used here is measured (once per class), so the tan sandbags,
        // shorter than the green, leave no gaps a man could be seen through
        private _lengths = missionNamespace getVariable ["ALiVE_OPCOM_trenchLengths", createHashMap];
        {
            if (_x getOrDefault ["fitStep", false]) then {
                private _cls = [_x] call _clsOf;
                if !(_cls in _lengths) then {
                    private _tmp = createSimpleObject [_cls, [0, 0, 0], true];
                    private _bb = boundingBoxReal _tmp;
                    deleteVehicle _tmp;
                    _lengths set [_cls, ((((_bb select 1) select 0) - ((_bb select 0) select 0)) max (((_bb select 1) select 1) - ((_bb select 0) select 1)))];
                    missionNamespace setVariable ["ALiVE_OPCOM_trenchLengths", _lengths];
                };
                _x set ["step", ((_lengths get _cls) * 0.95) max 0.5];
            };
        } forEach _set;
        // with earth against the walls the bags bed into it rather than being dropped to the ground under them
        private _earth = (_set findIf { _x getOrDefault ["fit", false] }) >= 0;
        // the grass cutters only when the commander cuts the floor grass
        private _cut = _plan getOrDefault ["cutGrass", true];
        private _belt = _plan getOrDefault ["belt", 1];
        {
            private _piece = _x;
            if ((_piece get "cutsGrass") && {!_cut}) then { continue };
            if ((_piece get "belt") > _belt) then { continue };
            private _step = _piece get "step";
            private _far = (_piece get "across") >= 10;
            {
                private _side = _x;
                // the row runs from end to end, or at a joint to where its line crosses the miter, flush with the
                // neighbour's row there; a row with a joint is laid from that end, so the joint is closed and any
                // odd length is left at the free end (both ends joined: one more piece overlaps at the far end)
                private _off = _n vectorMultiply (_side * (([_wall, 0] select (_piece get "onFloor")) + (_piece get "across")));
                private _tAt = { params ["_j", "_dflt"]; if (_j isEqualTo []) exitWith { _dflt }; _j params ["_k", "_m"];
                    private _am = _a vectorDotProduct _m; if (abs _am < 0.05) exitWith { _dflt };
                    (((_k vectorDiff (_e0 vectorAdd _off)) vectorDotProduct _m) / _am) };
                private _tS = [_joints param [0, []], 0] call _tAt;
                private _tE = [_joints param [1, []], _len] call _tAt;
                private _span = _tE - _tS;
                if (_span < _step * 0.5) then { continue };
                private _count = floor (_span / _step) max 1;
                private _rowT = [];
                switch (true) do {
                    case (_jS && {_jE}): { for "_k" from 0 to (_count - 1) do { _rowT pushBack (_tS + _step / 2 + _k * _step) }; if ((_span - _count * _step) > 0.25 * _step) then { _rowT pushBack (_tE - _step / 2) } };
                    case _jS: { for "_k" from 0 to (_count - 1) do { _rowT pushBack (_tS + _step / 2 + _k * _step) } };
                    case _jE: { for "_k" from 0 to (_count - 1) do { _rowT pushBack (_tE - _step / 2 - _k * _step) } };
                    default { private _s0 = _tS + (_span - _count * _step) / 2 + _step / 2; for "_k" from 0 to (_count - 1) do { _rowT pushBack (_s0 + _k * _step) } };
                };
                private _start = (_rowT select 0) min (_rowT select -1);
                {
                    private _t = _x;
                    private _base = _e0 vectorAdd (_a vectorMultiply _t);
                    private _jit = random (_piece get "jitter");
                    private _p = _base vectorAdd (_n vectorMultiply (_side * (([_wall, 0] select (_piece get "onFloor")) + (_piece get "across") + _jit)));
                    private _g = _base vectorAdd (_n vectorMultiply (_side * (_wall + (_piece get "heightAt") + _jit)));
                    // the fall along the piece, measured only on this stretch's own ground: at a joint the ground past the
                    // miter is the neighbour's cut, and a frame tipped to it poked into the floor (Kujari, 11 Dec)
                    private _s0 = ((_t - _step / 2) max _tS) - _t;
                    private _s1 = ((_t + _step / 2) min _tE) - _t;
                    private _h0 = getTerrainHeightASL (_g vectorAdd (_a vectorMultiply _s0));
                    private _h1 = _h0 + (((getTerrainHeightASL (_g vectorAdd (_a vectorMultiply _s1))) - _h0) * _step / ((_s1 - _s0) max 0.5));
                    if (!_far || {!([_p] call _blocked)}) then {
                        _spots pushBack ([_piece, _p, ((_h0 + _h1) / 2) + ((_piece get "height") select ([0, 1] select (_side < 0))), _side, _h1 - _h0] + ([[], [_a]] select (_piece getOrDefault ["longY", false])));
                    };
                } forEach _rowT;
                private _count = count _rowT;
                // the row's ends: one more piece past each, facing back along the line, its high edge on the row's end
                if (_piece get "endCap") then {
                    {
                        private _end = _x;
                        if ((_end < 0 && _jS) || {_end > 0 && _jE}) then { continue };
                        private _t = [_start - _step / 2, _start - _step / 2 + _count * _step] select (_end > 0);
                        private _base = _e0 vectorAdd (_a vectorMultiply (_t + _end * _step / 2));
                        private _p = _base vectorAdd (_n vectorMultiply (_side * (_wall + (_piece get "across"))));
                        private _g = (_e0 vectorAdd (_a vectorMultiply _t)) vectorAdd (_n vectorMultiply (_side * (_wall + (_piece get "across"))));
                        _spots pushBack [_piece, _p, (getTerrainHeightASL _g) + ((_piece get "height") select ([0, 1] select (_side < 0))), _side, 0, _a vectorMultiply -_end];
                    } forEach [-1, 1];
                };
            } forEach (_piece get "sides");
        } forEach _set;
        // the cut: TerrainLib when it's loaded, which keeps the change for a saved game and sends it in parts;
        // the game's own command when it isn't, in slabs of the same vertices every time, a frame apart, rows
        // first so a slab is a strip of ground
        private _sorted = [_points, [], { (_x select 1) * 1e6 + (_x select 0) }, "ASCEND"] call BIS_fnc_sortBy;
        _sorted = ["send", _sorted] call ALiVE_fnc_earthworksGround;
        if (!isNil "TerrainLib_fnc_setTerrainHeight") then {
            [_sorted, false] call TerrainLib_fnc_setTerrainHeight;
        } else {
            private _slab = missionNamespace getVariable ["ALiVE_OPCOM_trenchSlab", 64];
            for "_i" from 0 to (count _sorted - 1) step _slab do {
                isNil { setTerrainHeight [_sorted select [_i, _slab], false] };
                sleep 0.1;
            };
        };
        // what was in the way goes, kept so it can come back
        private _hidden = _plan getOrDefault ["hide", []];
        { _x hideObjectGlobal true } forEach _hidden;
        // the pieces, upright but tilted along the line with the ground
        private _pieces = [];
        {
            _x params ["_piece", "_p", "_z", "_side", "_fall", ["_turned", []]];
            // a piece on the floor goes on the ground as it is now it's dug, and so does soil over the cut ground
            if ((_piece get "onFloor") || {_piece get "decal"}) then { _z = (getTerrainHeightASL _p) + ((_piece get "height") select 0); _fall = 0 };
            // the lowest ground under the piece's length now it's dug, and one terrain cell further out
            private _stepHalf = ((_piece get "step") / 2) min 2;
            private _under = [-_stepHalf, 0, _stepHalf] apply { getTerrainHeightASL (_p vectorAdd (_a vectorMultiply _x)) };
            private _cellOut = (getTerrainInfo) select 2;
            private _beyond = [-_stepHalf, 0, _stepHalf] apply { getTerrainHeightASL ((_p vectorAdd (_a vectorMultiply _x)) vectorAdd (_n vectorMultiply (_side * _cellOut))) };
            private _dropCap = _piece get "dropCap";
            if (_dropCap > 0 && {(_piece get "top") == -99}) then { _z = _z + ((((selectMin _beyond) - _z + ((_piece get "height") select ([0, 1] select (_side < 0)))) min 0) max -_dropCap) };
            private _posASL = [_p select 0, _p select 1, _z];
            private _o = createSimpleObject [[_piece] call _clsOf, _posASL];
            _o setPosWorld _posASL;
            // a piece set by its top: its top this far above the trench floor beside it, but never with its bottom
            // more than 5 cm above the lowest ground under it (a floating bag is lowered, even if the parapet drops)
            if ((_piece get "top") != -99) then {
                private _bb = boundingBoxReal _o;
                private _floorZ = getTerrainHeightASL (_p vectorAdd (_n vectorMultiply (-_side * (_wall + (_piece get "across")))));
                private _oz = _floorZ + (_piece get "top") - ((_bb select 1) select 2);
                private _want = _oz;
                if ((!_earth || {_piece get "fit"}) && {(_oz + ((_bb select 0) select 2)) > ((selectMin _under) - 0.05)}) then { _oz = (selectMin _under) - 0.05 - ((_bb select 0) select 2) };
                _posASL = [_p select 0, _p select 1, _oz];
                _o setPosWorld _posASL;
                _fall = 0;
                // lowered more than 15 cm to sit on the ground: a second course on top brings the parapet back up
                if (((_want - _oz) > 0.15) && {((_piece get "name") find "Sandbags") == 0}) then {
                    private _h = ((_bb select 1) select 2) - ((_bb select 0) select 2);
                    private _oz2 = ((_want max (_oz + 0.3)) min (_oz + _h - 0.05));
                    private _o2 = createSimpleObject [[_piece] call _clsOf, [_p select 0, _p select 1, _oz2]];
                    _o2 setPosWorld [_p select 0, _p select 1, _oz2];
                    _o2 setVectorDirAndUp [_n vectorMultiply (_side * (_piece get "facing")), [0, 0, 1]];
                    _pieces pushBack _o2;
                };
            };
            private _facing = _piece get "facing";
            private _vDir = if (_facing == 0) then { private _r = random 360; [sin _r, cos _r, 0] } else { _n vectorMultiply (_side * _facing) };
            private _along = (_a vectorMultiply (_piece get "step")) vectorAdd [0, 0, _fall];
            private _up = vectorNormalized (_along vectorCrossProduct (_n vectorMultiply _side));
            if ((_up select 2) < 0) then { _up = _up vectorMultiply -1 };
            if (_facing == 0 || {_turned isNotEqualTo []}) then { _up = [0, 0, 1] };
            if (_piece get "decal") then { _up = surfaceNormal _p; _vDir = vectorNormalized (_vDir vectorDiff (_up vectorMultiply (_vDir vectorDotProduct _up))) };
            if (_turned isNotEqualTo []) then { _vDir = _turned };
            _o setVectorDirAndUp [_vDir, _up];
            if (_piece get "texture") then { _o setObjectTextureGlobal [0, surfaceTexture (_p vectorAdd (_n vectorMultiply (_side * 6)))] };
            if ((_piece get "material") != "") then { _o setObjectMaterialGlobal [0, _piece get "material"] };
            { [_o, [_x, true]] remoteExec ["hideSelection", 0, _o] } forEach (_piece get "hideSelections");
            _pieces pushBack _o;
        } forEach _spots;
        _result = createHashMapFromArray [
            ["oid", _oid], ["ends", _plan get "ends"], ["dir", _dir], ["depth", _plan get "depth"],
            ["orig", _plan get "orig"], ["keys", _plan get "keys"], ["pieces", _pieces], ["hidden", _hidden],
            ["set", ((_set select { (_cut || {!(_x get "cutsGrass")}) && {(_x get "belt") <= _belt} }) apply { _x get "name" }) joinString ", "],
            ["belt", _belt], ["cutGrass", _cut], ["length", _plan get "length"], ["ground", _ground], ["arid", _arid], ["joints", _joints]
        ];
        _result set ["width", 2 * _wall];
        _result set ["posts", [[_result], "posts"] call ALiVE_fnc_OPCOMtrenches];
    };

    // Fieldworks types (#22): a one-man foxhole, a two-man pit, a machine-gun pit, a mortar pit and a tank position,
    // each one rectangle dug into a plane fitted over its ground, open at the back with a ramp out. [half width
    // (across the facing), half length (along it), depth, sides with frames, sides with sandbags, camouflage net]
    case "workTypes": {
        private _f = ["front", "left", "right"];
        _result = createHashMapFromArray [
            ["foxhole", [0.7, 0.7, 1.2, [], _f, ""]],
            ["pit2", [1.2, 1.2, 1.2, _f, _f, ""]],
            ["mgpit", [2.1, 1.2, 1.0, _f, _f, "small"]],
            ["mortarpit", [2.1, 2.1, 0.9, [], _f, ""]],
            ["tank", [2.4, 4.15, 1.7, _f, [], "big"]]
        ];
    };

    // [centre, dir, type, objectiveID, restoring, marked, search]: like "plan" for one of the types. With search on,
    // the best of the given spot and 24 more within 50 m (the ground nearest a plane, the gentlest slope); without
    // it, the given spot or a veto. The plan keeps the plane, the rectangle and the firing positions ("seats")
    case "planWork": {
        _args params ["_centre", "_dir", ["_type", "foxhole", [""]], ["_oid", "", [""]], ["_restoring", false, [false]], ["_marked", false, [false]], ["_search", false, [false]]];
        private _veto = { _result set ["veto", _this]; };
        private _spec = ([[], "workTypes"] call ALiVE_fnc_OPCOMtrenches) getOrDefault [_type, []];
        _result = createHashMapFromArray [["veto", ""], ["oid", _oid], ["dir", _dir], ["type", _type]];
        if (_spec isEqualTo []) exitWith { (format ["%1 is not a fieldworks type", _type]) call _veto };
        _spec params ["_hw", "_hl", "_depth", "_frames", "_bags", "_net"];
        private _info = getTerrainInfo;
        private _cell = _info select 2;
        private _sea = _info select 4;
        _result set ["depth", _depth];
        _result set ["cell", _cell];
        if (_cell > (missionNamespace getVariable ["ALiVE_OPCOM_trenchMaxCell", 10])) exitWith { (format ["the terrain cell is %1 m", _cell]) call _veto };
        private _n = [sin _dir, cos _dir, 0];
        private _a = [cos _dir, -(sin _dir), 0];
        private _big = _type == "tank";
        private _maxSlope = missionNamespace getVariable ["ALiVE_OPCOM_workMaxSlope", 15];
        private _maxOff = [0.6, 0.9] select _big;
        // the hole, the ramp lane behind it (two cells) and the pad round both, smoothed to the plane
        private _s = _cell * ((abs sin _dir) + (abs cos _dir));
        private _cutF = _hl + _s; private _cutW = _hw + _s; private _back = _cutF + 2 * _cell;
        private _padF = _cutF + 0.5 * _cell; private _padB = _back + 0.5 * _cell; private _padW = _cutW + 0.5 * _cell;
        private _e = (_padF max _padB max _padW) + _cell;
        // [cx, cy, height at centre, dz/dx, dz/dy, slope deg, worst m off the plane], or [] over water: a plane fitted
        // (least squares) over the ground the work moves, the hole, its ramp and the pad round them, not a square
        // round it all, so a ramp's length doesn't pull in ground off to the sides
        private _fit = {
            params ["_q"];
            private _cx = _q select 0; private _cy = _q select 1;
            private _h0 = getTerrainHeightASL [_cx, _cy];
            private _st = 2 max (_cell / 2);
            private _pts = [];
            private _wet = false;
            for "_u" from (0 - _padB) to _padF step _st do {
                for "_w" from (0 - _padW) to _padW step _st do {
                    private _p = (_q vectorAdd (_n vectorMultiply _u)) vectorAdd (_a vectorMultiply _w);
                    if (surfaceIsWater _p) exitWith { _wet = true };
                    _pts pushBack [(_p select 0) - _cx, (_p select 1) - _cy, (getTerrainHeightASL _p) - _h0];
                };
                if (_wet) exitWith {};
            };
            if (_wet) exitWith { [] };
            private _m = count _pts; private _sx = 0; private _sy = 0; private _sz = 0; private _sxx = 0; private _syy = 0; private _sxy = 0; private _sxz = 0; private _syz = 0;
            { _x params ["_dx", "_dy", "_h"]; _sx = _sx + _dx; _sy = _sy + _dy; _sz = _sz + _h; _sxx = _sxx + _dx * _dx; _syy = _syy + _dy * _dy; _sxy = _sxy + _dx * _dy; _sxz = _sxz + _dx * _h; _syz = _syz + _dy * _h } forEach _pts;
            // the normal equations [m sx sy; sx sxx sxy; sy sxy syy] [a b c] = [sz sxz syz], by Cramer's rule
            private _det3 = { params ["_r0", "_r1", "_r2"]; ((_r0 select 0) * ((_r1 select 1) * (_r2 select 2) - (_r1 select 2) * (_r2 select 1))) - ((_r0 select 1) * ((_r1 select 0) * (_r2 select 2) - (_r1 select 2) * (_r2 select 0))) + ((_r0 select 2) * ((_r1 select 0) * (_r2 select 1) - (_r1 select 1) * (_r2 select 0))) };
            private _D = [[_m, _sx, _sy], [_sx, _sxx, _sxy], [_sy, _sxy, _syy]] call _det3;
            if (abs _D < 1e-6) exitWith { [] };
            private _pa = ([[_sz, _sx, _sy], [_sxz, _sxx, _sxy], [_syz, _sxy, _syy]] call _det3) / _D;
            private _pb = ([[_m, _sz, _sy], [_sx, _sxz, _sxy], [_sy, _syz, _syy]] call _det3) / _D;
            private _pc = ([[_m, _sx, _sz], [_sx, _sxx, _sxz], [_sy, _sxy, _syz]] call _det3) / _D;
            private _worst = 0;
            { _x params ["_dx", "_dy", "_h"]; _worst = _worst max (abs (_h - (_pa + _pb * _dx + _pc * _dy))) } forEach _pts;
            [_cx, _cy, _h0 + _pa, _pb, _pc, atan (sqrt (_pb * _pb + _pc * _pc)), _worst]
        };
        private _pz = { params ["_pp", "_p"]; (_pp select 2) + (_pp select 3) * ((_p select 0) - (_pp select 0)) + (_pp select 4) * ((_p select 1) - (_pp select 1)) };
        private _cands = [[_centre select 0, _centre select 1, 0]];
        if (_search) then { for "_k" from 1 to 24 do { private _g = _centre getPos [5 + random 45, random 360]; _cands pushBack [_g select 0, _g select 1, 0] } };
        private _scored = [];
        private _why = "";
        private _bestSeen = [1e9, 0];
        {
            private _pp = [_x] call _fit;
            if (_pp isNotEqualTo [] && {(_pp select 6) < (_bestSeen select 0)}) then { _bestSeen = [_pp select 6, _pp select 5] };
            switch (true) do {
                case (_pp isEqualTo []): { if (_forEachIndex == 0) then { _why = "water" } };
                case ((_pp select 5) > _maxSlope): { if (_forEachIndex == 0) then { _why = format ["the ground slopes %1 deg (%2 at most)", round (_pp select 5), _maxSlope] } };
                case ((_pp select 6) > _maxOff): { if (_forEachIndex == 0) then { _why = format ["the ground is %1 m off level (%2 at most)", (_pp select 6) toFixed 1, _maxOff] } };
                // a machine gun on its tripod can't fire over ground rising steeply in front of it (11 Dec: facing up
                // a 14.5 deg slope, the ground 6 m out stood in its line of fire)
                case (_type == "mgpit" && {(((_pp select 3) * (_n select 0)) + ((_pp select 4) * (_n select 1))) > (tan 8)}): { if (_forEachIndex == 0) then { _why = "the ground rises too steeply in front for a machine gun" } };
                // the approach in sight (AS 11 Dec): a man 30 m out, 1 m over the ground, seen from the firing height
                // over the ground past the pad (the pad itself is cut to the plane); a pit behind a hill's own brow
                // can't fire down it
                case (_type in ["foxhole", "pit2", "mgpit"] && {
                    private _q = _x; private _fh = [1.6, 1.34] select (_type == "mgpit");
                    private _m0 = [_q select 0, _q select 1, ([_pp, _q] call _pz) - _depth + _fh];
                    ([-30, 0, 30] findIf {
                        private _dd = [(_n select 0) * cos _x + (_n select 1) * sin _x, (_n select 1) * cos _x - (_n select 0) * sin _x, 0];
                        private _t = _q vectorAdd (_dd vectorMultiply 30);
                        _t = [_t select 0, _t select 1, (getTerrainHeightASL _t) + 1];
                        private _s0 = _m0 vectorAdd ((_t vectorDiff _m0) vectorMultiply ((_padF + 1) / 30));
                        terrainIntersectASL [_s0, _t]
                    }) >= 0
                }): { if (_forEachIndex == 0) then { _why = "the slope's brow hides the ground 30 m in front" } };
                // a tank position leans hard toward flat ground: its net only fits, poles on the ground, where the
                // ground round it is near level (Altis 11 Dec: on 9 deg the net stood too low over the tank)
                default { _scored pushBack [(_pp select 6) + ([0.005, 0.06] select (_type == "tank")) * (_pp select 5), _x, _pp] };
            };
        } forEach _cands;
        if (_scored isEqualTo []) exitWith { ([format ["no spot within 50 m will take it (the most level is %1 m off its plane, sloping %2 deg)", (_bestSeen select 0) toFixed 2, round (_bestSeen select 1)], _why] select (!_search && {_why != ""})) call _veto };
        _scored sort true;
        private _cells = missionNamespace getVariable ["ALiVE_OPCOM_trenchCells", createHashMap];
        private _spawn = missionNamespace getVariable ["ALIVE_spawnRadius", 300];
        if !(_spawn isEqualType 0) then { _spawn = 300 };
        private _won = [];
        private _first = "";
        {
            _x params ["", "_c", "_pp"];
            private _reason = "";
            private _inside = { params ["_p", ["_pad", 0]]; private _rel = ([_p select 0, _p select 1, 0]) vectorDiff _c; private _u = _rel vectorDotProduct _n; ((abs (_rel vectorDotProduct _a)) <= (_padW + _pad)) && {_u <= (_padF + _pad)} && {_u >= -(_padB + _pad)} };
            // the vertices: the hole at full depth below the plane, the ramp rising to it, the pad on the plane, the
            // ground beyond blended back over a cell
            private _points = []; private _orig = []; private _keys = []; private _claimed = ""; private _wet = false;
            for "_i" from floor (((_c select 0) - _e - _cell) / _cell) to ceil (((_c select 0) + _e + _cell) / _cell) do {
                for "_j" from floor (((_c select 1) - _e - _cell) / _cell) to ceil (((_c select 1) + _e + _cell) / _cell) do {
                    private _v = [_i * _cell, _j * _cell, 0];
                    private _rel = _v vectorDiff _c; private _u = _rel vectorDotProduct _n; private _w = abs (_rel vectorDotProduct _a);
                    private _h = getTerrainHeightASL _v;
                    private _zi = [_pp, _v] call _pz;
                    private _t = 1e9;
                    if (_w <= _cutW && {_u <= _cutF} && {_u >= -_back}) then {
                        private _f = if (_u >= -_cutF) then { 1 } else { 1 - ((-_cutF) - _u) / (2 * _cell) };
                        _t = _zi - _depth * _f;
                    } else {
                        private _ei = ((_w - _padW) max (_u - _padF)) max ((-_padB) - _u);
                        if (_ei <= 0) then { _t = _zi } else { if (_ei < _cell) then { private _k = _ei / _cell; _t = _zi * (1 - _k) + _h * _k } };
                    };
                    if (_t < 1e8 && {abs (_h - _t) > 0.01}) then {
                        private _k = format ["%1_%2", _i, _j];
                        private _owner = _cells getOrDefault [_k, ""];
                        if (_owner == "" && {["holds", [_i, _j]] call ALiVE_fnc_earthworksGround}) then { _owner = "Earthworks" };
                        if (_owner != "" && {_owner != _oid}) then { _claimed = _owner };
                        if (surfaceIsWater _v || {_t < (_sea + 0.5)}) then { _wet = true };
                        _points pushBack [_v select 0, _v select 1, _t];
                        _orig pushBack [_v select 0, _v select 1, _h];
                        _keys pushBack _k;
                    };
                };
            };
            private _radius = _e + 15;
            switch (true) do {
                case (_points isEqualTo []): { _reason = "nothing to cut" };
                case (count _points > (missionNamespace getVariable ["ALiVE_OPCOM_trenchMaxVerts", 400])): { _reason = format ["the cut moves %1 vertices", count _points] };
                case (_claimed != ""): { _reason = format ["another trench (%1) holds the ground", _claimed] };
                case (_wet): { _reason = "water or sea level" };
                case ((nearestTerrainObjects [_c, ["BUILDING","HOUSE","CHURCH","CHAPEL","FUELSTATION","HOSPITAL","LIGHTHOUSE","TRANSMITTER","WATERTOWER","BUNKER","FORTRESS","VIEW-TOWER","POWER LINES","RAILWAY","RUIN"], _radius, false, true]) findIf { [getPosATL _x, 8] call _inside } >= 0): { _reason = "a building is too close" };
                case (((_c nearRoads _radius) findIf { [getPosATL _x, 6] call _inside }) >= 0): { _reason = "a road is too close" };
                case (!_marked && {!isNil "ALiVE_fnc_isAirside"} && {[_c, _e + 10] call ALiVE_fnc_isAirside}): { _reason = "it's on an airfield" };
                case (!_restoring && {(((nearestObjects [_c, [], _radius, true]) - (nearestTerrainObjects [_c, [], _radius, false, true])) findIf { _x call _fnc_solid && {[getPosATL _x, 1] call _inside} }) >= 0}): { _reason = "something is in the way" };
                case (!_restoring && {((_c nearEntities [["CAManBase", "LandVehicle", "Air", "Ship", "StaticWeapon"], _radius]) findIf { [getPosATL _x, 1] call _inside }) >= 0}): { _reason = "a unit or vehicle is in the way" };
                case (!_restoring && {(allMines findIf { [getPosATL _x, 1] call _inside }) >= 0}): { _reason = "a mine is in the way" };
                case (!_restoring && {([_c, _spawn max 300] call ALiVE_fnc_anyPlayersInRange) > 0}): { _reason = "a player is within the spawn radius" };
            };
            if (_reason == "") exitWith {
                _won = [_c, _pp, _points, _orig, _keys, (nearestTerrainObjects [_c, ["TREE","SMALL TREE","BUSH","FENCE","WALL","ROCK","ROCKS","HIDE"], _radius, false, true]) select { !isObjectHidden _x && {[getPosATL _x, 1] call _inside} }];
            };
            if (_first == "") then { _first = _reason };
        } forEach _scored;
        if (_won isEqualTo []) exitWith { _first call _veto };
        _won params ["_c", "_pp", "_points", "_orig", "_keys", "_hide"];
        // the firing positions: [position on the floor (2D), facing, what goes there]
        private _seats = switch (_type) do {
            case "pit2": { [-0.6, 0.6] apply { [(_c vectorAdd (_a vectorMultiply _x)) select [0, 2], _dir, "man"] } };
            case "mgpit": { [[_c select [0, 2], _dir, "weapon"], [(_c vectorAdd (_a vectorMultiply 1.2)) select [0, 2], _dir, "man"]] };
            case "mortarpit": { [[_c select [0, 2], _dir, "weapon"], [(_c vectorAdd (_a vectorMultiply 1.2)) select [0, 2], _dir, "man"]] };
            case "tank": { [[_c select [0, 2], _dir, "vehicle"]] };
            default { [[_c select [0, 2], _dir, "man"]] };
        };
        _result set ["centre", _c];
        _result set ["plane", _pp];
        _result set ["rect", [_hw, _hl, _cutF, _cutW, _back, _padF, _padB, _padW, _frames, _bags, _net]];
        _result set ["seats", _seats];
        _result set ["ends", [_c vectorAdd (_n vectorMultiply -_hl), _c vectorAdd (_n vectorMultiply _hl)]];
        _result set ["length", 2 * _hl];
        _result set ["width", 2 * _hw];
        _result set ["points", _points];
        _result set ["orig", _orig];
        _result set ["keys", _keys];
        _result set ["hide", _hide];
    };

    // [plan from "planWork"]: digs it and puts in its frames, sandbags (stacked until the wall top is 1.3-1.4 m over
    // the floor, a gap left at the back), its net, soil over the dug ground round it (not on arid ground) and grass
    // cutters on the floor. Returns the record, as "build" does, with the seats
    case "buildWork": {
        _args params ["_plan"];
        if (!isServer) exitWith { _result = [] };
        private _oid = _plan get "oid";
        private _cells = missionNamespace getVariable ["ALiVE_OPCOM_trenchCells", createHashMap];
        { _cells set [_x, _oid] } forEach (_plan get "keys");
        missionNamespace setVariable ["ALiVE_OPCOM_trenchCells", _cells];
        private _type = _plan get "type";
        private _dir = _plan get "dir";
        private _c = _plan get "centre";
        private _pp = _plan get "plane";
        private _cell = _plan get "cell";
        (_plan get "rect") params ["_hw", "_hl", "_cutF", "_cutW", "_back", "_padF", "_padB", "_padW", "_frameSides", "_bagSides", "_net"];
        private _n = [sin _dir, cos _dir, 0];
        private _a = [cos _dir, -(sin _dir), 0];
        private _pz = { params ["_p"]; (_pp select 2) + (_pp select 3) * ((_p select 0) - (_pp select 0)) + (_pp select 4) * ((_p select 1) - (_pp select 1)) };
        private _up = vectorNormalized [-(_pp select 3), -(_pp select 4), 1];
        private _proj = { vectorNormalized (_this vectorDiff (_up vectorMultiply (_this vectorDotProduct _up))) };
        private _ground = toLower (surfaceType _c);
        private _arid = (["dirt", "sand", "desert", "dry", "stony", "stone", "gravel", "rock", "beach", "soil", "volcano"] findIf { (_ground find _x) >= 0 }) >= 0;
        private _bagCls = ["Land_BagFence_01_short_green_F", "Land_BagFence_Short_F"] select _arid;
        private _measure = { params ["_cls"]; private _t = createSimpleObject [_cls, [0, 0, 0], true]; private _bb = boundingBoxReal _t; deleteVehicle _t; _bb };
        private _bagBB = [_bagCls] call _measure;
        private _bagLen = (((_bagBB select 1) select 0) - ((_bagBB select 0) select 0)) max (((_bagBB select 1) select 1) - ((_bagBB select 0) select 1));
        // the sides: [outward, along, distance from the centre to the wall, half its length, along from, along to]
        private _side = {
            switch (_this) do {
                case "front": { [_n, _a, _hl, _hw] };
                case "back":  { [_n vectorMultiply -1, _a, _hl, _hw] };
                case "right": { [_a, _n, _hw, _hl] };
                case "left":  { [_a vectorMultiply -1, _n, _hw, _hl] };
            }
        };
        // the ground first, then everything reads it
        private _points = [_plan get "points", [], { (_x select 1) * 1e6 + (_x select 0) }, "ASCEND"] call BIS_fnc_sortBy;
        _points = ["send", _points] call ALiVE_fnc_earthworksGround;
        if (!isNil "TerrainLib_fnc_setTerrainHeight") then { [_points, false] call TerrainLib_fnc_setTerrainHeight } else {
            for "_i" from 0 to (count _points - 1) step 64 do { isNil { setTerrainHeight [_points select [_i, 64], false] }; if (canSuspend) then { sleep 0.05 } };
        };
        if (canSuspend) then { sleep 0.5 };
        private _hidden = _plan getOrDefault ["hide", []];
        { _x hideObjectGlobal true } forEach _hidden;
        private _pieces = [];
        private _floorZ = [_c] call _pz;
        _floorZ = _floorZ - (_plan get "depth");
        // frames: along each framed wall, sitting on the floor, dropped to the lip ground (at most 0.25 m)
        {
            (_x call _side) params ["_out", "_along", "_wall", "_half"];
            private _fc = (round (2 * _half / 4.15)) max 1;
            for "_k" from 0 to (_fc - 1) do {
                private _t = -_half + (_k + 0.5) * (2 * _half / _fc);
                private _p = (_c vectorAdd (_along vectorMultiply _t)) vectorAdd (_out vectorMultiply (_wall + 0.16));
                private _lip = _p vectorAdd (_out vectorMultiply (0.6 + _cell));
                private _drop = (((selectMin ([-1.9, 0, 1.9] apply { getTerrainHeightASL (_lip vectorAdd (_along vectorMultiply _x)) })) - ([_lip] call _pz)) min 0) max -0.25;
                private _w = ([_p select 0, _p select 1, [_p] call _pz] vectorAdd (_up vectorMultiply -0.5)) vectorAdd [0, 0, _drop];
                private _o = createSimpleObject ["Land_TrenchFrame_01_F", _w];
                _o setPosWorld _w; _o setVectorDirAndUp [_out call _proj, _up];
                _pieces pushBack _o;
            };
        } forEach _frameSides;
        // sandbags on the lip: on the ground (none floating), stacked to 1.3 m over the floor below that wall, never
        // over 1.4 (a sloping pit's floor is higher at its uphill wall). A machine-gun pit's front stays under the
        // gun's muzzle (the high tripod's is 1.34 m over the floor): 1.1 there
        private _bagH = (((_bagBB select 1) select 2) - ((_bagBB select 0) select 2)) * 0.92;
        private _depth = _plan get "depth";
        {
            private _sn = _x;
            (_x call _side) params ["_out", "_along", "_wall", "_half"];
            private _want = [1.3, 1.1] select (_type == "mgpit" && {_sn == "front"});
            private _most = _want + 0.1;
            // on a forward slope the front stays under the line from the firing height down to a man 30 m out
            // (AS 11 Dec: a trench on a hillside fires down the slope), never under 1.2 for a man (cover crouched)
            // or 0.9 for the gun
            if (_sn == "front" && {_type in ["foxhole", "pit2", "mgpit"]}) then {
                private _fh = [1.6, 1.34] select (_type == "mgpit");
                private _cf = ([_c] call _pz) - _depth;
                private _t = _c vectorAdd (_n vectorMultiply 30);
                private _drop = ((_cf + _fh) - ((getTerrainHeightASL _t) + 1)) / 30;
                if (_drop > 0) then {
                    private _wz = ([(_c vectorAdd (_n vectorMultiply (_wall + 0.75)))] call _pz) - _depth;
                    private _cap = (_cf + _fh - (_drop * (_wall + 1.2)) - 0.08) - _wz;
                    _most = (_most min _cap) max ([1.2, 0.9] select (_type == "mgpit"));
                    _want = _want min (_most - 0.1);
                };
            };
            private _sl = 2 * _half + ([0.9, 2.1] select (_sn in ["front", "back"]));
            private _sc = (ceil (_sl / (_bagLen - 0.15))) max 1;
            for "_k" from 0 to (_sc - 1) do {
                private _t = -_sl / 2 + (_k + 0.5) * (_sl / _sc);
                private _p = (_c vectorAdd (_along vectorMultiply _t)) vectorAdd (_out vectorMultiply (_wall + 0.75));
                private _u = surfaceNormal _p;
                private _face = vectorNormalized ((_out) vectorDiff (_u vectorMultiply (_out vectorDotProduct _u)));
                // its bottom on the lowest ground under its corners
                private _gl = selectMin ([[-0.9, -0.25], [0.9, -0.25], [-0.9, 0.25], [0.9, 0.25], [0, 0]] apply { getTerrainHeightASL ((_p vectorAdd (_along vectorMultiply (_x select 0))) vectorAdd (_out vectorMultiply (_x select 1))) });
                private _inner = (_c vectorAdd (_along vectorMultiply _t)) vectorAdd (_out vectorMultiply _wall);
                private _fz = ([_inner] call _pz) - _depth;
                private _z = _gl - 0.05 - ((_bagBB select 0) select 2);
                private _top = _z + ((_bagBB select 1) select 2);
                if ((_top - _fz) > _most) then { _z = _z - ((_top - _fz) - _most); _top = _fz + _most };
                private _w = [_p select 0, _p select 1, _z];
                private _o = createSimpleObject [_bagCls, _w];
                _o setPosWorld _w; _o setVectorDirAndUp [_face, _u];
                _pieces pushBack _o;
                private _rows = 1;
                // up to four rows where the ground falls away outside the wall (Stratis 11 Dec: a mortar pit on a
                // forward slope left its crouched crew over a short wall)
                while { ((_fz + _want) - _top) > 0.12 && {_rows <= 3} } do {
                    private _w2 = _w vectorAdd [0, 0, _bagH * _rows];
                    private _o2 = createSimpleObject [_bagCls, _w2];
                    _o2 setPosWorld _w2; _o2 setVectorDirAndUp [_face, _u];
                    _pieces pushBack _o2;
                    _top = _top + _bagH; _rows = _rows + 1;
                };
                // a whole row is ~0.55 m, so an added one overshoots: the stack goes down into the ground until its
                // top is back at the most
                if ((_top - _fz) > (_most + 0.02)) then {
                    private _dn = (_top - _fz) - _most;
                    { _x setPosWorld ((getPosWorld _x) vectorAdd [0, 0, -_dn]) } forEach (_pieces select [(count _pieces) - _rows, _rows]);
                    _top = _top - _dn;
                };
            };
        } forEach _bagSides;
        // a roof-only camouflage net over the machine gun or the tank: the open net, green or tan by the ground
        // (Jman 11 Dec: "a canopy type that has no sides"). Measured 11 Dec on flat ground: no sides at all, the
        // canopy 4.1-5.2 m over its pole feet (3.6 at its lowest anywhere). It is tilted to the pit's fitted ground so
        // every pole stands on it, and kept only if nothing comes through it: over the hole and 1.2 m round it its
        // lowest point must be 2.2 m over the floor (4.3 for the tank position: a Slammer stands 3.85 m, and a margin), and
        // no pole may stand in the gun's arc (60 deg either side of the front, out to 15 m). A pole in the arc moves
        // it back a metre at a time, up to 4 m. Otherwise the pit has no net
        private _netInfo = ["", 0, 0, false];
        if (_net != "") then {
            private _cls = ["CamoNet_OPFOR_open_F", "CamoNet_BLUFOR_open_F"] select (!_arid);
            private _bb = [_cls] call _measure;
            // its pole feet (model height and where they stand), found once per class: a copy up in the air, swept
            // with level rays from the bottom of its box up; the lowest level any pole meets is the feet. The box
            // reaches well below them (11 Dec: a net set by its box had its poles end at head height)
            private _feetAll = missionNamespace getVariable ["ALiVE_OPCOM_netFeet", createHashMap];
            if !(_cls in _feetAll) then {
                private _t = createSimpleObject [_cls, [50, 50, 3000], true];
                _t setPosWorld [50, 50, 3000]; _t setVectorDirAndUp [[0, 1, 0], [0, 0, 1]];
                private _x0 = ((_bb select 0) select 0) - 1; private _x1 = ((_bb select 1) select 0) + 1;
                private _footZ = (_bb select 0) select 2; private _spots = [];
                for "_h" from ((_bb select 0) select 2) to (((_bb select 0) select 2) + 4) step 0.05 do {
                    for "_yy" from ((_bb select 0) select 1) to ((_bb select 1) select 1) step 0.1 do {
                        {
                            private _m = _t worldToModel (ASLToAGL (_x select 0));
                            if ((_spots findIf { ((_x select 0) - (_m select 0)) ^ 2 + ((_x select 1) - (_m select 1)) ^ 2 < 0.36 }) < 0) then { _spots pushBack [_m select 0, _m select 1] };
                        } forEach ((lineIntersectsSurfaces [_t modelToWorldWorld [_x0, _yy, _h], _t modelToWorldWorld [_x1, _yy, _h], objNull, objNull, true, 20, "GEOM", "FIRE"]) select { (_x select 2) == _t });
                    };
                    if (_spots isNotEqualTo []) exitWith { _footZ = _h };
                };
                // where every pole stands: a second sweep 0.3 m above the lowest tip (the poles don't all end at the
                // same height)
                _spots = [];
                for "_yy" from ((_bb select 0) select 1) to ((_bb select 1) select 1) step 0.1 do {
                    {
                        private _m = _t worldToModel (ASLToAGL (_x select 0));
                        if ((_spots findIf { ((_x select 0) - (_m select 0)) ^ 2 + ((_x select 1) - (_m select 1)) ^ 2 < 0.36 }) < 0) then { _spots pushBack [_m select 0, _m select 1] };
                    } forEach ((lineIntersectsSurfaces [_t modelToWorldWorld [_x0, _yy, _footZ + 0.3], _t modelToWorldWorld [_x1, _yy, _footZ + 0.3], objNull, objNull, true, 20, "GEOM", "FIRE"]) select { (_x select 2) == _t });
                };
                deleteVehicle _t;
                _feetAll set [_cls, [_footZ, _spots]];
                missionNamespace setVariable ["ALiVE_OPCOM_netFeet", _feetAll];
            };
            (_feetAll get _cls) params ["_footZ", "_feet"];
            private _clear = [2.2, missionNamespace getVariable ["ALiVE_OPCOM_workTankHeight", 4.0]] select (_type == "tank");
            private _gunH = [1.34, 2.0] select (_type == "tank");
            private _o = objNull; private _low = 1e9; private _blocked = true; private _back = 0;
            for "_b" from 0 to 4 do {
                if (!isNull _o) then { deleteVehicle _o };
                private _cc = _c vectorAdd (_n vectorMultiply -_b);
                private _w = ([_cc select 0, _cc select 1, [_cc] call _pz]) vectorAdd (_up vectorMultiply (-_footZ));
                _o = createSimpleObject [_cls, _w];
                _o setPosWorld _w; _o setVectorDirAndUp [_n call _proj, _up];
                // every pole foot on the outside ground: down until the one furthest above the ground touches it, the
                // rest go into it (never lifted, never floating)
                private _gap = -1e9;
                {
                    private _fw = _o modelToWorldWorld [_x select 0, _x select 1, _footZ];
                    _gap = _gap max ((_fw select 2) - getTerrainHeightASL _fw);
                } forEach _feet;
                if (_feet isNotEqualTo []) then { _w = _w vectorAdd [0, 0, -_gap]; _o setPosWorld _w; _o setVectorDirAndUp [_n call _proj, _up] };
                // then down to about half its own height (Jman 11 Dec): its lowest point over the pit and 1.2 m round
                // it 2.4 m over the outside ground (ALiVE_OPCOM_workNetHeight), the poles going further into the
                // ground; never lifted. That is 3.4 m or more over the floor of a pit 1 m deep or more
                private _lowP = 1e9; private _lowF = 1e9;
                for "_u" from (0 - _hl - 1.2) to (_hl + ([1.2, 5] select (_type == "tank"))) step 0.5 do {
                    for "_v" from (0 - _hw - 1.2) to (_hw + 1.2) step 0.5 do {
                        private _p = (_c vectorAdd (_n vectorMultiply _u)) vectorAdd (_a vectorMultiply _v);
                        private _gz = [_p] call _pz;
                        private _fzz = ([_p] call _pz) - _depth;
                        { _lowP = _lowP min (((_x select 0) select 2) - _gz); _lowF = _lowF min (((_x select 0) select 2) - _fzz) } forEach ((lineIntersectsSurfaces [[_p select 0, _p select 1, _gz + 14], [_p select 0, _p select 1, _gz - 3], objNull, objNull, true, 4, "FIRE", "GEOM"]) select { (_x select 2) == _o });
                    };
                };
                // and never under the clearance over the floor (on a slope the ground in front falls away below the floor's
                // own line: Altis 11 Dec, the tank net went down to 3.73 m over the floor and was dropped)
                private _sink = (_lowP - (missionNamespace getVariable ["ALiVE_OPCOM_workNetHeight", 2.4])) min (_lowF - _clear - 0.05);
                if (_lowP < 1e8 && {_sink > 0}) then { _w = _w vectorAdd [0, 0, -_sink]; _o setPosWorld _w; _o setVectorDirAndUp [_n call _proj, _up] };
                _back = _b;
                _blocked = false;
                for "_r" from -60 to 60 step 10 do {
                    private _g0 = [_c select 0, _c select 1, ([_c] call _pz) - _depth + _gunH];
                    private _g1 = _g0 vectorAdd ([sin (_dir + _r), cos (_dir + _r), 0] vectorMultiply 15);
                    if (((lineIntersectsSurfaces [_g0, _g1, objNull, objNull, true, 4, "FIRE", "GEOM"]) findIf { (_x select 2) == _o }) >= 0) exitWith { _blocked = true };
                };
                if (!_blocked) exitWith {};
            };
            _low = 1e9;
            for "_u" from (0 - _hl - 1.2) to (_hl + ([1.2, 5] select (_type == "tank"))) step 0.5 do {
                for "_v" from (0 - _hw - 1.2) to (_hw + 1.2) step 0.5 do {
                    private _p = (_c vectorAdd (_n vectorMultiply _u)) vectorAdd (_a vectorMultiply _v);
                    private _fz = ([_p] call _pz) - _depth;
                    { _low = _low min (((_x select 0) select 2) - _fz) } forEach ((lineIntersectsSurfaces [[_p select 0, _p select 1, _fz + 14], [_p select 0, _p select 1, _fz - 1], objNull, objNull, true, 4, "FIRE", "GEOM"]) select { (_x select 2) == _o });
                };
            };
            if (!_blocked && {_low >= (_clear - 0.1)}) then {
                _pieces pushBack _o;
                private _gaps = _feet apply { private _fw = _o modelToWorldWorld [_x select 0, _x select 1, _footZ]; (_fw select 2) - getTerrainHeightASL _fw };
                _netInfo = [_cls, _low, _back, false, count _feet, [selectMax _gaps, 0] select (_gaps isEqualTo []), [selectMin _gaps, 0] select (_gaps isEqualTo [])];
            } else {
                deleteVehicle _o;
                _netInfo = ["", _low, _back, _blocked];
                ["Fieldworks: no net over the %1 at %2: %3", _type, mapGridPosition _c, [format ["its lowest point would be %1 m over the floor (%2 wanted)", _low toFixed 1, _clear], "a pole would stand in the arc of fire"] select _blocked] call ALiVE_fnc_dump;
            };
        };
        // soil over the dug pad round the hole where it sank (left off on arid ground: grey on sand)
        if (!_arid) then {
            {
                _x params ["_out", "_along", "_wall", "_t0", "_t1"];
                private _nAl = (ceil ((_t1 - _t0) / 7.3)) max 1;
                for "_k" from 0 to (_nAl - 1) do {
                    private _t = _t0 + (_k + 0.5) * ((_t1 - _t0) / _nAl);
                    private _p = (_c vectorAdd (_along vectorMultiply _t)) vectorAdd (_out vectorMultiply (_wall + 0.3 + 3.8));
                    private _o = createSimpleObject ["Land_DisturbedSoil_02_decal_F", AGLToASL [_p select 0, _p select 1, 0]];
                    private _u = surfaceNormal _p;
                    _o setVectorDirAndUp [vectorNormalized (_along vectorDiff (_u vectorMultiply (_along vectorDotProduct _u))), _u];
                    _pieces pushBack _o;
                };
            } forEach [[_n, _a, _hl, -_padW, _padW], [_a, _n, _hw, -_padB, _hl + 0.3], [_a vectorMultiply -1, _n, _hw, -_padB, _hl + 0.3]];
        };
        // grass off the floor and the ramp
        {
            private _p = _c vectorAdd _x;
            private _o = createSimpleObject ["Land_ClutterCutter_medium_F", AGLToASL [_p select 0, _p select 1, 0]];
            _pieces pushBack _o;
        } forEach [[0, 0, 0], _a vectorMultiply (_hw / 2), _a vectorMultiply -(_hw / 2), _n vectorMultiply -(_hl + _cell)];
        _result = createHashMapFromArray [
            ["oid", _oid], ["ends", _plan get "ends"], ["dir", _dir], ["depth", _plan get "depth"], ["type", _type],
            ["orig", _plan get "orig"], ["keys", _plan get "keys"], ["pieces", _pieces], ["hidden", _hidden],
            ["set", _bagCls], ["belt", 0], ["cutGrass", true], ["length", _plan get "length"], ["ground", _ground], ["arid", _arid],
            ["joints", [[], []]], ["seats", _plan get "seats"], ["centre", _c], ["net", _netInfo], ["plane", _pp]
        ];
        _result set ["posts", [[_result], "posts"] call ALiVE_fnc_OPCOMtrenches];
    };

    case "markers": {
        // the mission maker's own: a rectangle marker named ALiVE_trench_line_<anything> is a straight trench along
        // its long side, facing the marker's direction (the long side across it) or its right (the long side along
        // it). Dug once at the start; nothing about a unit or a player stops it, the ground rules still do.
        _args params [["_cutGrass", true, [true]], ["_belt", 1, [0]]];
        if (!isServer) exitWith {};
        private _dug = missionNamespace getVariable ["ALiVE_OPCOM_trenchMarked", []];
        {
            private _m = _x;
            if (((toLower _m) find "alive_trench_line_") == 0 && {markerShape _m == "RECTANGLE"}) then {
                (markerSize _m) params ["_sx", "_sy"];
                private _face = ((markerDir _m) + ([0, 90] select (_sy > _sx))) mod 360;
                private _plan = [[markerPos _m, _face, 2 * (_sx max _sy), _m, true, true], "plan"] call ALiVE_fnc_OPCOMtrenches;
                if ((_plan get "veto") != "") then {
                    ["OPCOM: trench marker %1 not dug: %2", _m, _plan get "veto"] call ALiVE_fnc_dump;
                } else {
                    _plan set ["cutGrass", _cutGrass];
                    _plan set ["belt", _belt];
                    private _record = [[_plan], "build"] call ALiVE_fnc_OPCOMtrenches;
                    _dug pushBack _record;
                    ["OPCOM: trench marker %1 dug, %2 m facing %3, %4 pieces", _m, round (2 * (_sx max _sy)), round _face, count (_record get "pieces")] call ALiVE_fnc_dump;
                };
            };
        } forEach allMapMarkers;
        missionNamespace setVariable ["ALiVE_OPCOM_trenchMarked", _dug];
        _result = _dug;
    };

    // A front line cut into straight segments, each set back toward the commander's own side and facing across the
    // line at the enemy. Each stretch of the line between two of its points is done on its own; a stretch too short
    // for a segment of at least 15 m gives none. Segments start a gap apart, so at a bend the next one starts on
    // rather than crossing the last
    case "frontSegments": {
        _args params ["_line", "_home", ["_back", 150], ["_seg", 40], ["_gap", 3]];
        _result = [];
        // a front of one point (a commander with one front objective; TRN2, 11 Dec: WEST's line was one point for
        // its first 25 minutes and nothing was dug): one stretch there, set back toward home, facing away from it
        if (count _line == 1) exitWith {
            private _p = [(_line select 0) select 0, (_line select 0) select 1, 0];
            if ((_p distance2D _home) < 1) exitWith {};
            private _d = _home getDir _p;
            private _c = _p getPos [_back, _d + 180];
            _result = [[[_c select 0, _c select 1, 0], _d, _seg, [], []]];
        };
        // the line straightened first (Douglas-Peucker, 30 m): the front is the rounded edge of the held ground, a point
        // every 50 m or so, and a trench needs straight runs
        if (count _line > 2) then {
            private _keep = [0, count _line - 1];
            private _stack = [[0, count _line - 1]];
            while { _stack isNotEqualTo [] } do {
                (_stack deleteAt 0) params ["_a", "_b"];
                private _pa = _line select _a; private _pb = _line select _b;
                private _dx = (_pb select 0) - (_pa select 0); private _dy = (_pb select 1) - (_pa select 1);
                private _l = sqrt (_dx * _dx + _dy * _dy) max 0.01;
                private _far = -1; private _fd = 30;
                for "_k" from (_a + 1) to (_b - 1) do {
                    private _p = _line select _k;
                    private _d = abs (_dx * ((_pa select 1) - (_p select 1)) - _dy * ((_pa select 0) - (_p select 0))) / _l;
                    if (_d > _fd) then { _fd = _d; _far = _k };
                };
                if (_far >= 0) then { _keep pushBack _far; _stack pushBack [_a, _far]; _stack pushBack [_far, _b] };
            };
            _keep sort true;
            _line = _keep apply { _line select _x };
        };
        // each stretch of the line moved back toward home; where two moved stretches cross is a corner they share, so
        // the trench turns there with one floor and its walls meet on the miter (11 Dec: offsetting each stretch on
        // its own left the stretches crossing or apart at a bend)
        private _st = [];
        for "_i" from 0 to (count _line - 2) do {
            private _p0 = [(_line select _i) select 0, (_line select _i) select 1, 0];
            private _p1 = [(_line select (_i + 1)) select 0, (_line select (_i + 1)) select 1, 0];
            if ((_p0 distance2D _p1) < 15) then { continue };
            private _u = vectorNormalized (_p1 vectorDiff _p0);
            private _nrm = [_u select 1, -(_u select 0), 0];
            // the normal toward the enemy is the one pointing away from home
            if (((_home vectorDiff _p0) vectorDotProduct _nrm) > 0) then { _nrm = _nrm vectorMultiply -1 };
            _st pushBack [_p0 vectorAdd (_nrm vectorMultiply -_back), _p1 vectorAdd (_nrm vectorMultiply -_back), _u, _nrm];
        };
        // corners: the crossing of neighbouring moved stretches, when they turn by 10 to 120 degrees; otherwise the
        // stretches stay apart (a gap, no joint)
        private _corner = [];
        for "_i" from 0 to (count _st - 2) do {
            (_st select _i) params ["_a0", "", "_ua"];
            (_st select (_i + 1)) params ["_b0", "", "_ub"];
            private _cr = (_ua select 0) * (_ub select 1) - (_ua select 1) * (_ub select 0);
            private _turn = acos (((_ua vectorDotProduct _ub) min 1) max -1);
            private _k = [];
            if (_turn >= 10 && {_turn <= 120} && {abs _cr > 0.01}) then {
                private _d = _b0 vectorDiff _a0;
                private _s = ((_d select 0) * (_ub select 1) - (_d select 1) * (_ub select 0)) / _cr;
                _k = _a0 vectorAdd (_ua vectorMultiply _s);
                _k set [2, 0];
            };
            _corner pushBack [_k, vectorNormalized (_ua vectorAdd _ub)];
        };
        {
            _x params ["_q0", "_q1", "_u", "_nrm"];
            private _i = _forEachIndex;
            private _cIn = if (_i > 0) then { _corner select (_i - 1) } else { [[], []] };
            private _cOut = if (_i < (count _st - 1)) then { _corner select _i } else { [[], []] };
            // a stretch stops 4 m short of a bend, with its own end pieces, so stretches never meet or cross: joined
            // corners (one floor through the turn) didn't come out clean in time for this release (11 Dec), so no
            // joint is handed on and the rest of this works as if every stretch were on its own
            private _s0 = if ((_cIn select 0) isNotEqualTo []) then { (_cIn select 0) vectorAdd (_u vectorMultiply 4) } else { _q0 };
            private _s1 = if ((_cOut select 0) isNotEqualTo []) then { (_cOut select 0) vectorAdd (_u vectorMultiply -4) } else { _q1 };
            private _jIn = false;
            private _jOut = false;
            private _len = (_s1 vectorDiff _s0) vectorDotProduct _u;
            if (_len < 15) then { continue };
            private _dir = ((_nrm select 0) atan2 (_nrm select 1) + 360) % 360;
            // pieces: as even as the length allows, no longer than _seg; a gap between pieces of one stretch, none at a corner
            private _n = ceil ((_len - _gap) / (_seg + _gap)) max 1;
            private _l = ((_len - (_n - 1) * _gap - ([_gap / 2, 0] select _jIn) - ([_gap / 2, 0] select _jOut)) / _n);
            if (_l < 15) then { _n = 1; _l = _len - ([_gap / 2, 0] select _jIn) - ([_gap / 2, 0] select _jOut) };
            private _t = [_gap / 2, 0] select _jIn;
            for "_j" from 0 to (_n - 1) do {
                private _c = _s0 vectorAdd (_u vectorMultiply (_t + _l / 2));
                private _jS = if (_j == 0 && _jIn) then { [_cIn select 0, _cIn select 1] } else { [] };
                private _jE = if (_j == (_n - 1) && _jOut) then { [_cOut select 0, _cOut select 1] } else { [] };
                _result pushBack [_c, _dir, _l, _jS, _jE];
                _t = _t + _l + _gap;
            };
        } forEach _st;
    };

    // The cost of a trench out of the faction's force pool, as artillery resupply pays for its convoy: from the
    // Military Logistics module whose factions include it. No pool (no Military Logistics, or the faction isn't in
    // one) or a cost of 0: free
    case "spendPool": {
        _args params ["_faction", ["_cost", 0]];
        _result = true;
        if (_cost <= 0 || {isNil "ALIVE_globalForcePool"} || {isNil "ALIVE_MLGlobalRegistry"}) exitWith {};
        private _pool = [ALIVE_globalForcePool, _faction, -1] call ALIVE_fnc_hashGet;
        if (_pool isEqualType "") then { _pool = parseNumber _pool };
        if !(_pool isEqualType 0) exitWith {};
        if (_pool < 0) exitWith {};
        if (_pool < _cost) exitWith { _result = false };
        private _modules = [ALIVE_MLGlobalRegistry, "modules"] call ALIVE_fnc_hashGet;
        private _id = "";
        {
            private _m = [_modules, _x] call ALIVE_fnc_hashGet;
            if (!isNil "_m" && {((_m getVariable ["factions", []]) findIf { _x isEqualType [] && {_faction in (_x param [1, []])} }) >= 0}) exitWith { _id = _x };
        } forEach (_modules select 1);
        if (_id == "") exitWith {};
        [ALIVE_MLGlobalRegistry, "updateGlobalForcePool", [_id, _pool - _cost]] call ALIVE_fnc_MLGlobalRegistry;
    };

    // [record from "build"]: the firing positions men are put on, as CBA AI Building Positions (CBA_buildingPos), which
    // every ALiVE garrison fills first (ALIVE_fnc_garrisonUnitsOnCBAPositions): one every 3 m along a trench, 0.6 m in
    // from its front wall and facing out, or a dug position's own man and weapon seats. Returns them; "restore" removes them
    case "posts": {
        _args params ["_record"];
        _result = [];
        if (!isServer || {!isClass (configFile >> "CfgVehicles" >> "CBA_buildingPos")}) exitWith {};
        private _dir = _record get "dir";
        private _spots = [];
        if ((_record getOrDefault ["type", "trench"]) == "trench") then {
            (_record get "ends") params ["_e0", "_e1"];
            _e0 = [_e0 select 0, _e0 select 1, 0];
            _e1 = [_e1 select 0, _e1 select 1, 0];
            private _len = _e0 distance2D _e1;
            private _along = vectorNormalized (_e1 vectorDiff _e0);
            private _out = [sin _dir, cos _dir, 0] vectorMultiply ((((_record getOrDefault ["width", 2.4]) / 2) - 0.6) max 0.3);
            for "_t" from 1.5 to (_len - 1.4) step 3 do {
                _spots pushBack [(_e0 vectorAdd (_along vectorMultiply _t)) vectorAdd _out, _dir];
            };
        } else {
            {
                _x params ["_p", "_d", "_what"];
                if (_what in ["man", "weapon"]) then { _spots pushBack [[_p select 0, _p select 1, 0], _d] };
            } forEach (_record getOrDefault ["seats", []]);
        };
        {
            _x params ["_p", "_d"];
            private _o = createVehicle ["CBA_buildingPos", [_p select 0, _p select 1, 0], [], 0, "CAN_COLLIDE"];
            _o setDir _d;
            _o setPosATL [_p select 0, _p select 1, 0];
            _result pushBack _o;
        } forEach _spots;
    };

    // [record, side text, profile IDs to try first, how far to look for others]: hands one infantry group the profile's own
    // garrison command on a trench's firing positions, so it holds them spawned or not, and through a save. The group
    // holding the objective is tried first, then the nearest group of the side within reach that is under no other
    // command. Returns its profile ID ("" when none), which is kept on the record; "release" or "restore" lets it go
    case "man": {
        _args params ["_record", "_sideText", ["_prefer", []], ["_reach", 500]];
        _result = "";
        if (!isServer || {isNil "ALIVE_profileHandler"}) exitWith {};
        private _posts = (_record getOrDefault ["posts", []]) select { !isNull _x };
        if (_posts isEqualTo []) exitWith {};
        private _c = [0, 0, 0];
        { _c = _c vectorAdd (getPosATL _x) } forEach _posts;
        _c = _c vectorMultiply (1 / count _posts);
        _c = [_c select 0, _c select 1, 0];
        private _r = 10;
        { _r = _r max ((_x distance2D _c) + 5) } forEach _posts;
        private _manning = missionNamespace getVariable ["ALiVE_OPCOM_trenchManning", createHashMap];
        private _fit = {
            params ["_p", "_any"];
            !isNil "_p" && {_p isEqualType []} && {([_p, "type", ""] call ALiVE_fnc_HashGet) == "entity"}
                && {([_p, "side", ""] call ALiVE_fnc_HashGet) == _sideText}
                && {!([_p, "isPlayer", false] call ALiVE_fnc_HashGet)}
                && {([_p, "vehiclesInCommandOf", []] call ALiVE_fnc_HashGet) isEqualTo []}
                && {([_p, "vehiclesInCargoOf", []] call ALiVE_fnc_HashGet) isEqualTo []}
                && {!(([_p, "profileID", ""] call ALiVE_fnc_HashGet) in _manning)}
                && {_any || {([_p, "activeCommands", []] call ALiVE_fnc_HashGet) isEqualTo []}}
        };
        private _pick = [];
        {
            private _p = [ALIVE_profileHandler, "getProfile", _x] call ALIVE_fnc_profileHandler;
            // a group asked for by name may be gone (killed since it was listed): getProfile then returns nothing
            if (!isNil "_p" && {[_p, true] call _fit}) exitWith { _pick = _p };
        } forEach _prefer;
        if (_pick isEqualTo [] && {_reach > 0}) then {
            private _best = _reach + 1;
            {
                private _d = ([_x, "position", [0, 0, 0]] call ALiVE_fnc_HashGet) distance2D _c;
                if (_d < _best && {[_x, false] call _fit}) then { _best = _d; _pick = _x };
            } forEach ([_c, _reach, [_sideText, "entity"]] call ALIVE_fnc_getNearProfiles);
        };
        if (_pick isEqualTo []) exitWith {};
        private _id = [_pick, "profileID", ""] call ALiVE_fnc_HashGet;
        [_pick, "setActiveCommand", ["ALIVE_fnc_garrison", "spawn", [_r, "false", _c, "", 1, 0, "SAFE", "LIMITED", "", true, 0]]] call ALIVE_fnc_profileEntity;
        _manning set [_id, time];
        missionNamespace setVariable ["ALiVE_OPCOM_trenchManning", _manning];
        _record set ["manBy", _id];
        _record set ["manAt", _c];
        _record set ["manSince", time];
        _result = _id;
    };

    // [record]: whether the group manning a trench still holds it. A group that died, or that its commander gave another
    // order, is let go of here (true when it was). On fill-in ([record, true]) the group's garrison order is cleared too
    case "release": {
        _args params ["_record", ["_clear", false]];
        _result = false;
        private _id = _record getOrDefault ["manBy", ""];
        if (!isServer || {_id == ""}) exitWith {};
        private _p = if (isNil "ALIVE_profileHandler") then { nil } else { [ALIVE_profileHandler, "getProfile", _id] call ALIVE_fnc_profileHandler };
        private _ours = !isNil "_p" && {_p isEqualType []} && {
            private _cmd = ([_p, "activeCommands", []] call ALiVE_fnc_HashGet) param [0, []];
            (_cmd param [0, ""]) == "ALIVE_fnc_garrison" && {((_cmd param [2, []]) param [2, []]) isEqualTo (_record getOrDefault ["manAt", []])}
        };
        if (_ours && {!_clear}) exitWith {};
        if (_ours) then { [_p, "clearActiveCommands"] call ALIVE_fnc_profileEntity };
        (missionNamespace getVariable ["ALiVE_OPCOM_trenchManning", createHashMap]) deleteAt _id;
        _record set ["manBy", ""];
        _result = true;
    };

    case "restore": {
        _args params ["_record"];
        if (!isServer) exitWith {};
        [[_record, true], "release"] call ALiVE_fnc_OPCOMtrenches;
        { deleteVehicle _x } forEach ((_record getOrDefault ["posts", []]) select { !isNull _x });
        _record set ["posts", []];
        private _orig = _record get "orig";
        private _slab = missionNamespace getVariable ["ALiVE_OPCOM_trenchSlab", 64];
        private _sorted = [_orig, [], { (_x select 1) * 1e6 + (_x select 0) }, "ASCEND"] call BIS_fnc_sortBy;
        _sorted = ["send", _sorted] call ALiVE_fnc_earthworksGround;
        if (!isNil "TerrainLib_fnc_setTerrainHeight") then {
            [_sorted, false] call TerrainLib_fnc_setTerrainHeight;
        } else {
            for "_i" from 0 to (count _sorted - 1) step _slab do {
                isNil { setTerrainHeight [_sorted select [_i, _slab], false] };
                if (canSuspend) then { sleep 0.1 };
            };
        };
        { deleteVehicle _x } forEach ((_record get "pieces") select { !isNull _x });
        { _x hideObjectGlobal false } forEach ((_record get "hidden") select { !isNull _x });
        private _cells = missionNamespace getVariable ["ALiVE_OPCOM_trenchCells", createHashMap];
        private _oid = _record get "oid";
        { if ((_cells getOrDefault [_x, ""]) == _oid) then { _cells deleteAt _x } } forEach (_record get "keys");
        _result = true;
    };
};

if !(isNil "_result") then { _result } else { nil };
