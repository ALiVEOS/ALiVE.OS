#include "script_component.hpp"
SCRIPT(presetPlace);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_presetPlace

Description:
Puts a checked preset into the open scenario: one module per entry, its chosen
settings on it, the sync lines between them, and the objects synced to them.

Objects (version 4) are the things a few modules work from rather than settings:
Field HQs for Player FOBs, rally points, recruitment points, the multispawn
vehicle, objects kept out of player logistics. Each goes where the preset says,
facing the way it says, synced to its module. An object whose module was left out
because the scenario already had one is left out with it, so placing a preset
twice does not double its objects. One object synced to two of those modules is
carried as a row for each, and placed once with both sync lines.

A module goes back where it sat, if the preset remembered. That used to be
discarded, on the grounds that where an ALiVE module sits means nothing, and that
turned out to be wrong for a good number of them: mil_placement_custom,
civ_placement_custom and mil_placement_garrison place their objective AT their own
position, mil_ato writes its position into its own hash, mil_logistics uses it as
the default static source, and both placement modules centre objective scenery on
it. For those, the position IS a setting.

A preset that did not keep the layout, and every preset written before presets
could, still gets the old behaviour: a grid beside the point it is placed around,
six to a row, so nothing lands on top of anything else.

A module class the scenario already has is left alone rather than added a second
time, and is named in the answer. ALiVE Required and the Virtual AI System are
one-per-scenario things, and quietly giving somebody two is worse than telling
them the preset had its own. The exception is the modules a mission normally
holds several of, one per side or per area: AI Commanders, Logistics, CQB,
artillery, ATO, convoys, the placement modules and multispawn. Those always go
in, so a preset with both sides' AI Commanders places both into a mission that
already has one (AshTray on Discord, 5 Nov).

Areas the preset carries go down first, because the settings naming them have to
be pointed at whatever they ended up called. A marker IS its name in the editor,
and a name the scenario already uses is refused without a word, so an area can
arrive called something else; left alone, the module's setting would then name
the RECIPIENT's area of that name, which reads as working and is not. Placing the
same preset twice is enough to hit that, with no second author involved.

The whole placement is one history entry, so a preset that is not what somebody
expected goes away with a single undo.

Parameters:
    _preset - ARRAY - a preset that has been through ALIVE_fnc_presetParse
    _where  - ARRAY - optional, the point everything is placed around: where the
              person clicked, or where the preset was saved when it is back on
              that map. Nothing, or a point off this map, means the middle of
              the view.

Returns:
    ARRAY [_placed, _settings, _links, _skipped, _areas, _renamed, _trims, _objects, _moved, _squads]
      _placed   - NUMBER of modules created
      _settings - NUMBER of settings applied
      _links    - NUMBER of sync lines drawn
      _skipped  - ARRAY of STRING, module classes the scenario already had
      _areas    - NUMBER of areas created
      _renamed  - ARRAY of STRING, areas that had to come in under another name
      _trims    - ARRAY of STRING, areas too big for this map, cut down to fit
      _objects  - NUMBER of objects placed
      _moved    - ARRAY of [STRING class, NUMBER metres], objects whose spot was in a building,
                  rock, wall, tree, water or steep ground, moved to the nearest clear spot (a
                  negative distance: none within 60 m, left where the preset put it)
      _squads   - NUMBER of Faction Compiler template squads placed
      _squadsLeft - NUMBER of template squads left out because their category or
                  its Faction Compiler was not placed

Examples:
    (begin example)
    ([_preset] call ALIVE_fnc_presetPlace) params ["_placed", "_settings", "_links", "_skipped"];
    (end)

See Also:
    ALIVE_fnc_presetParse, ALIVE_fnc_presetLoad

Author:
    Jman
---------------------------------------------------------------------------- */

params [["_preset", [], [[]]], ["_where", [], [[]]]];

if (!is3DEN) exitWith { [0, 0, 0, [], 0, [], [], 0, [], 0, 0] };
if (!((count _preset) in [7, 8, 9, 10, 11])) exitWith {
    // Never silent. Nine parts arrived here from a version 3 preset while this
    // read 7 or 8, and placing simply did nothing with nothing in the log to
    // say why. If a fourth part is ever added, this is the line that has to know.
    ["ALIVE_fnc_presetPlace - a preset of %1 part(s) cannot be read; 7 to 11 expected",
        count _preset] call ALiVE_fnc_dump;
    [0, 0, 0, [], 0, [], [], 0, [], 0, 0]
};

_preset params ["_magic", "_version", "_meta", "_modules", "_links"];
// param, not select: every preset written before areas existed has seven parts,
// and this runs on all of them.
private _markers = _preset param [7, []];
private _objects = _preset param [9, []];
private _squads = _preset param [10, []];

// What the scenario already has, so nothing is doubled up.
private _have = [];
{
    if (_x isEqualType []) then {
        {
            if (_x isEqualType objNull && {!isNull _x} && {(typeOf _x) isKindOf "ModuleAliveBase"}) then {
                _have pushBackUnique (toLower (typeOf _x));
            };
        } forEach _x;
    };
} forEach all3DENEntities;
// The modules a mission routinely has more than one of. Every other ALiVE module
// is kept to one, as before.
private _manyAllowed = [
    "alive_mil_opcom", "alive_mil_logistics", "alive_mil_cqb", "alive_mil_artillery", "alive_mil_ato",
    "alive_mil_convoy", "alive_mil_placement", "alive_mil_placement_custom", "alive_mil_placement_spe", "alive_mil_placement_garrison",
    "alive_civ_placement", "alive_civ_placement_custom", "alive_amb_civ_placement", "alive_sup_multispawn"
];
// A scenario can hold more than one compiled faction, so a Faction Compiler and
// its categories are not kept to one each like the other modules. A compiler is
// left out only when the scenario already has one building the same faction id,
// because the second would be refused at mission start.
// Compared the way the compiler itself compares them: every run of anything but a
// letter or digit becomes one underscore, an id with no letters or digits is
// ALIVE_CUSTOM_FACTION, and case counts.
private _fnc_factionIdKey = {
    private _id = if (_this isEqualType "") then { _this } else { str _this };
    private _out = [];
    private _lastUnder = false;
    private _any = false;
    {
        if ((_x >= 48 && _x <= 57) || {(_x >= 65 && _x <= 90) || (_x >= 97 && _x <= 122)}) then {
            _out pushBack _x; _lastUnder = false; _any = true;
        } else {
            if (!_lastUnder) then { _out pushBack 95; _lastUnder = true };
        };
    } forEach (toArray _id);
    if (_any) then { toString _out } else { "ALIVE_CUSTOM_FACTION" }
};
private _haveFactionIds = ((all3DENEntities param [3, []]) select { (toLower (typeOf _x)) isEqualTo "alive_sys_factioncompiler" })
    apply { ((_x get3DENAttribute "ALiVE_sys_factioncompiler_factionId") param [0, "ALIVE_CUSTOM_FACTION"]) call _fnc_factionIdKey };
// The preset's compilers that would build a faction id the scenario already has.
private _compilersSkipped = [];
{
    _x params ["_class", "_settings"];
    if ((toLower _class) isEqualTo "alive_sys_factioncompiler") then {
        private _id = _settings findIf { (_x select 0) isEqualTo "ALiVE_sys_factioncompiler_factionId" };
        private _idValue = if (_id >= 0) then { (_settings select _id) select 1 } else { "ALIVE_CUSTOM_FACTION" };
        if ((_idValue call _fnc_factionIdKey) in _haveFactionIds) then { _compilersSkipped pushBack _forEachIndex };
    };
} forEach _modules;

// In the middle of what the person is looking at, and ON THE MAP.
//
// Every candidate is checked against the world's own bounds, because the middle
// of the screen is not a place when the editor is showing the map: asked there
// it answers from the camera's forward ray and gives a point off the island
// entirely. Measured: a preset placed that way landed at 2500, 16650 on Stratis,
// which is 8192 m square, so the modules existed and nothing was visible
// anywhere. A position that is merely positive is not good enough.
private _fnc_onMap = {
    params ["_p"];
    if (!(_p isEqualType []) || {count _p < 2}) exitWith { false };
    private _px = _p select 0;
    private _py = _p select 1;
    _px isEqualType 0 && {_py isEqualType 0} && {_px > 0} && {_py > 0}
        && {_px < worldSize} && {_py < worldSize}
};

private _camera = get3DENCamera;
private _anchor = [];
private _source = "the middle of the map";
{
    _x params ["_candidate", "_name"];
    if (_anchor isEqualTo [] && {[_candidate] call _fnc_onMap}) then {
        _anchor = +_candidate;
        _source = _name;
    };
} forEach [
    [_where, "where the caller said"],
    [screenToWorld [0.5, 0.5], "the middle of the view"],
    [if (isNull _camera) then { [] } else { getPosATL _camera }, "the editor camera"]
];

if (_anchor isEqualTo []) then { _anchor = [worldSize / 2, worldSize / 2, 0] };
_anchor set [2, 0];

private _created = [];
private _skipped = [];
private _applied = 0;
private _drawn = 0;
private _areas = 0;
private _madeAreas = [];
private _renamed = [];
private _trims = [];
private _madeObjects = [];
private _moved = [];
private _madeUnits = [];
private _squadsPlaced = 0;
private _squadsSkipped = 0;

// The areas go down first, because the settings that name them have to be
// rewritten before they are applied. A name already in use is taken by the
// scenario that is already here, and the marker would quietly end up called
// something else: left alone, the module's setting would then point at the
// RECIPIENT's area of that name, which reads as working and is not. Placing the
// same preset twice is enough to hit it, no second author needed.
private _renames = [];

collect3DENHistory {
    if (count _markers > 0) then {
        private _taken = ["find"] call ALIVE_fnc_presetMarkers;
        {
            (["make", [_x, _anchor, _taken]] call ALIVE_fnc_presetMarkers) params [["_wanted", ""], ["_actual", ""], ["_trimmed", false]];
            if !(_actual isEqualTo "") then {
                _areas = _areas + 1;
                _madeAreas pushBack _actual;
                _taken pushBackUnique _actual;
                if !(_actual isEqualTo _wanted) then {
                    _renames pushBack [toLower _wanted, _actual];
                    _renamed pushBack format [localize "STR_ALIVE_PRESETS_PLACED_RENAMED_AS", _wanted, _actual];
                };
                // An area from a bigger map that had to be cut down to fit this
                // one. Said out loud, because the person asked a commander to work
                // inside a shape and got a different shape.
                if (_trimmed) then { _trims pushBack _actual };
            };
        } forEach _markers;
    };

    {
        _x params ["_class", "_settings"];
        private _index = _forEachIndex;
        // The Garrison Obj. module's old class is hidden from the editor now, so a preset saved
        // with it places the new class, with the same settings under the new property names.
        if ((toLower _class) isEqualTo "alive_mil_placement_spe") then {
            _class = "ALiVE_mil_placement_garrison";
            _settings = _settings apply {
                private _row = +_x;
                _row set [0, [_row select 0, "ALiVE_mil_placement_spe_", "ALiVE_mil_placement_garrison_"] call CBA_fnc_replace];
                _row
            };
        };
        private _skip = switch (toLower _class) do {
            case "alive_sys_factioncompiler": { _index in _compilersSkipped };
            // A category goes with its compiler: one whose compiler was left out,
            // or that came without one, would be a module nothing reads.
            case "alive_sys_factioncompiler_category": {
                private _mine = [];
                {
                    _x params ["_a", "_b"];
                    private _other = if (_a == _index) then { _b } else { [-1, _a] select (_b == _index) };
                    if (_other >= 0 && {(toLower ((_modules param [_other, [""]]) select 0)) isEqualTo "alive_sys_factioncompiler"}) then { _mine pushBack _other };
                } forEach _links;
                _mine isEqualTo [] || {(_mine findIf { !(_x in _compilersSkipped) }) < 0}
            };
            // Modules a mission normally holds several of, one per side or per
            // area, go in even when the scenario has one already: a second AI
            // Commander for the other side is the usual case, not a double.
            default { !((toLower _class) in _manyAllowed) && {(toLower _class) in _have} };
        };
        if (_skip) then {
            _skipped pushBackUnique _class;
            // A place is still kept in the list, so the sync lines further down
            // still point at the module the preset meant.
            _created pushBack objNull;
        } else {
            // Where it sat, if the preset remembered. Several modules read their
            // own position and act on it, so this is not cosmetic: a custom
            // objective placed on a grid cell puts its objective on that cell.
            // A preset that did not keep the layout, or one written before
            // presets kept it, still gets the tidy six-per-row grid.
            private _spot = _x param [2, []];
            private _pos = if (_spot isEqualTo []) then {
                _anchor vectorAdd [(_forEachIndex % 6) * 8, -8 * floor (_forEachIndex / 6), 0]
            } else {
                // Held on the map, the same as an area. A layout from a larger
                // map would otherwise put modules in the sea, and a module in the
                // sea looks exactly like a module that was never placed.
                [
                    (((_anchor param [0, 0]) + (_spot param [0, 0])) max 1) min (worldSize - 1),
                    (((_anchor param [1, 0]) + (_spot param [1, 0])) max 1) min (worldSize - 1),
                    0
                ]
            };
            private _entity = create3DENEntity ["Logic", _class, _pos];
            if (isNull _entity) then {
                _created pushBack objNull;
            } else {
                {
                    private _prop = _x select 0;
                    private _value = _x select 1;

                    // If an area had to come in under a different name, the setting
                    // that names it is pointed at the name that actually exists.
                    if (count _renames > 0 && {_value isEqualType ""}) then {
                        private _setting = ["setting", [_class, _prop]] call ALIVE_fnc_presetMarkers;
                        if !(_setting isEqualTo "") then {
                            private _named = ["names", [_setting, _value]] call ALIVE_fnc_presetMarkers;
                            {
                                private _name = _x;
                                private _at = _renames findIf { (_x select 0) isEqualTo (toLower _name) };
                                if (_at >= 0) then {
                                    _value = [_value, _name, (_renames select _at) select 1] call CBA_fnc_replace;
                                };
                            } forEach _named;
                        };
                    };

                    if (_entity set3DENAttribute [_prop, _value]) then { _applied = _applied + 1 };
                } forEach _settings;
                _created pushBack _entity;
            };
        };
    } forEach _modules;

    {
        _x params ["_a", "_b"];
        private _from = _created param [_a, objNull];
        private _to = _created param [_b, objNull];
        if (!isNull _from && {!isNull _to}) then {
            add3DENConnection ["Sync", [_from], _to];
            _drawn = _drawn + 1;
        };
    } forEach _links;

    // The objects, each synced to the module just placed. One whose module was
    // left out (the scenario already had it) is left out too: placing a preset
    // twice would otherwise add its objects a second time. The same object synced
    // to two modules arrives as two matching rows and is placed once.
    private _made = [];        // [[class, offset, dir], object]
    // A spot the preset gives can be inside a building, a rock or a wall, in water or on a slope the map
    // it was built on was too coarse to show (Jman 19 Oct 2026). Each object is checked against what is
    // really there, by each blocker's own outline and facing, and moved to the nearest clear spot.
    private _blockers = ["BUILDING", "HOUSE", "CHURCH", "CHAPEL", "BUNKER", "FORTRESS", "FOUNTAIN", "LIGHTHOUSE",
        "FUELSTATION", "HOSPITAL", "TOWER", "VIEW-TOWER", "TRANSMITTER", "WATERTOWER", "POWERSOLAR", "POWERWAVE",
        "POWERWIND", "SHIPWRECK", "STACK", "RUIN", "WALL", "FENCE", "ROCK", "ROCKS", "TREE", "SMALL TREE"];
    private _fnc_blocked = {
        params ["_p", "_r", "_boat", "_self"];
        if ((surfaceIsWater _p) isNotEqualTo _boat) exitWith { true };
        if (!_boat && {((surfaceNormal _p) select 2) < 0.9}) exitWith { true };
        private _at = [_p select 0, _p select 1, 0];
        if ((nearestTerrainObjects [_at, _blockers, _r + 40, false, true]) findIf {
            // the solid shape, not the drawn one: a tree is its trunk, not its whole crown
            private _bb = boundingBoxReal [_x, "Geometry"];
            private _rel = _x worldToModel _at;
            (_rel select 0) > ((_bb select 0 select 0) - _r) && {(_rel select 0) < ((_bb select 1 select 0) + _r)}
                && {(_rel select 1) > ((_bb select 0 select 1) - _r)} && {(_rel select 1) < ((_bb select 1 select 1) + _r)}
        } >= 0) exitWith { true };
        // and the other objects this preset has put down
        (_madeObjects findIf { _x != _self && {(_x distance2D _at) < (_r + ((boundingBoxReal _x) select 2) * 0.6)} }) >= 0
    };
    // The ship an AI Commander starts aboard (Start From Ship; Jman, 4 Dec 2026, for a landing preset) goes on open
    // sea: at least 12 m deep, no land within 1500 m and some within 2000 m, so the landing is a real crossing but
    // still in reach. Where the preset puts it if that spot is right, else the nearest spot within 6 km that is;
    // with none the ship is left out and said so. The commander finds its ship within 400 m of the module, so the
    // module goes onto the ship when the two end up further apart than that.
    private _fnc_openSea = {
        params ["_p"];
        private _fnc_ok = {
            params ["_q"];
            if (!(surfaceIsWater _q) || {(getTerrainHeightASL _q) > -12}) exitWith { false };
            private _near = false;
            private _far = false;
            for "_r" from 250 to 2000 step 250 do {
                for "_b" from 0 to 345 step 15 do {
                    if (!(surfaceIsWater (_q getPos [_r, _b]))) then { if (_r < 1500) then { _near = true } else { _far = true } };
                };
                if (_near) exitWith {};
            };
            !_near && {_far}
        };
        if ([_p] call _fnc_ok) exitWith { _p };
        private _found = [];
        for "_d" from 250 to 6000 step 250 do {
            for "_b" from 0 to 345 step 15 do {
                private _c = _p getPos [_d, _b];
                if (_found isEqualTo [] && {[_c] call _fnc_ok}) then { _found = _c };
            };
            if (_found isNotEqualTo []) exitWith {};
        };
        _found
    };
    {
        _x params ["_class", "_offset", "_dir", "_owner"];
        private _module = _created param [_owner, objNull];
        if (isNull _module) then { continue };
        private _key = [_class, _offset, _dir];
        private _at = _made findIf { (_x select 0) isEqualTo _key };
        if (_at >= 0) then {
            add3DENConnection ["Sync", [(_made select _at) select 1], _module];
            continue;
        };
        // Held on the map, the same as a module.
        private _pos = [
            (((_anchor param [0, 0]) + (_offset param [0, 0])) max 1) min (worldSize - 1),
            (((_anchor param [1, 0]) + (_offset param [1, 0])) max 1) min (worldSize - 1),
            0
        ];
        // the same test as the parse: sizeOf reads 0 for a class with none on the map (a mod ship in a fresh Eden)
        private _ship = ((toLower (typeOf _module)) isEqualTo "alive_mil_opcom")
            && {(_class isKindOf "StaticShip") || {(_class isKindOf "Ship") && {
                // a boat (Boat_F, such as a landing craft) or a submarine never is; a size is read only while
                // one of the class exists, so with none on the map yet the class decides, and the commander
                // measures the real ship at the start
                !(_class isKindOf "Boat_F") && {!(_class isKindOf "Submarine")} && {
                    private _size = sizeOf _class;
                    _size <= 0 || {_size >= 40}
                }
            }}};
        if (_ship) then {
            private _sea = [_pos] call _fnc_openSea;
            if (_sea isEqualTo []) then {
                _pos = [];
            } else {
                if ((_sea distance2D _pos) > 1) then { _moved pushBack [_class, round (_sea distance2D _pos)] };
                _pos = [_sea select 0, _sea select 1, 0];
            };
        };
        if (_pos isEqualTo []) then { _moved pushBack [_class, -2]; continue };
        private _obj = create3DENEntity ["Object", _class, _pos];
        // Eden seats a vehicle's own crew in it when it is made. A synced object comes back as the empty
        // vehicle that was saved (a multispawn truck, a ship), so that crew is taken off, as the squads' vehicles are
        if (!isNull _obj && {(crew _obj) isNotEqualTo []}) then { delete3DENEntities (crew _obj) };
        if (!isNull _obj && {_ship}) then {
            _obj set3DENAttribute ["rotation", [0, 0, _dir]];
            // a ship of several parts puts them together itself when dragged in Eden; asked the same way here
            private _eh = getText (configOf _obj >> "EventHandlers" >> "dragged3DEN");
            if (_eh != "") then { [_obj] call compile _eh };
            if ((_module distance2D _obj) > 300) then { _module set3DENAttribute ["position", getPosATL _obj] };
            add3DENConnection ["Sync", [_obj], _module];
            _madeObjects pushBack _obj;
            _made pushBack [_key, _obj];
            continue;
        };
        if (!isNull _obj) then {
            _obj set3DENAttribute ["rotation", [0, 0, _dir]];
            private _bb = boundingBoxReal _obj;
            private _r = ((((_bb select 1 select 0) - (_bb select 0 select 0)) max ((_bb select 1 select 1) - (_bb select 0 select 1))) / 2) max 0.5;
            private _boat = _class isKindOf "Ship";
            if ([_pos, _r, _boat, _obj] call _fnc_blocked) then {
                private _to = [];
                for "_d" from 2.5 to 60 step 2.5 do {
                    if (_to isEqualTo []) then {
                        for "_b" from 0 to 345 step 15 do {
                            private _p = _pos getPos [_d, _b + _d * 7];
                            if (_to isEqualTo [] && {!([_p, _r, _boat, _obj] call _fnc_blocked)}) then { _to = _p };
                        };
                    };
                };
                if (_to isEqualTo []) then {
                    _moved pushBack [_class, -1];
                } else {
                    _obj set3DENAttribute ["position", [_to select 0, _to select 1, 0]];
                    _moved pushBack [_class, round (_to distance2D _pos)];
                };
            };
            add3DENConnection ["Sync", [_obj], _module];
            _madeObjects pushBack _obj;
            _made pushBack [_key, _obj];
        };
    } forEach _objects;

    // The Faction Compiler's template squads. Each goes in only when its category
    // AND the compiler that category is synced to were placed: a squad on a
    // category no compiler reads is men standing in a field doing nothing. The
    // leader is placed first, the rest join his group, and the leader is synced
    // to the category, which is all the compiler needs to take the whole group.
    {
        _x params ["_owner", "_men", ["_vehicles", []]];
        private _category = _created param [_owner, objNull];
        private _compilerPlaced = (_links findIf {
            _x params ["_a", "_b"];
            private _other = if (_a == _owner) then { _b } else { [-1, _a] select (_b == _owner) };
            _other >= 0 && {(toLower ((_modules param [_other, [""]]) select 0)) isEqualTo "alive_sys_factioncompiler"} && {!isNull (_created param [_other, objNull])}
        }) >= 0;
        if (isNull _category || {!_compilerPlaced}) then {
            _squadsSkipped = _squadsSkipped + 1;
            continue;
        };
        private _fnc_at = {
            params ["_offset"];
            [
                (((_anchor param [0, 0]) + (_offset param [0, 0])) max 1) min (worldSize - 1),
                (((_anchor param [1, 0]) + (_offset param [1, 0])) max 1) min (worldSize - 1),
                0
            ]
        };
        // The squad's vehicles (AshTray on Discord, 5 Nov). Eden puts the vehicle's own
        // crew in it and keeps only a crew it seated itself (measured in Eden, 5 Nov), so
        // that crew is taken off, the vehicle gets a name, and each man is seated by his
        // init line when the mission starts, before the Faction Compiler reads the squad.
        // He is seated in the editor as well, so the squad looks as it will play.
        private _vehNames = [];
        {
            _x params ["_vClass", "_vOffset", "_vDir"];
            private _veh = create3DENEntity ["Object", _vClass, [_vOffset] call _fnc_at];
            private _name = "";
            if (!isNull _veh) then {
                _veh set3DENAttribute ["rotation", [0, 0, _vDir]];
                if ((crew _veh) isNotEqualTo []) then { delete3DENEntities (crew _veh) };
                private _taken = (all3DENEntities param [0, []]) apply { (_x get3DENAttribute "name") param [0, ""] };
                private _n = 1;
                _name = format ["alive_preset_veh_%1", _n];
                while { _name in _taken || {!isNil _name} } do { _n = _n + 1; _name = format ["alive_preset_veh_%1", _n] };
                _veh set3DENAttribute ["name", _name];
                _madeUnits pushBack _veh;
            };
            _vehNames pushBack [_veh, _name];
        } forEach _vehicles;
        private _placed = [];
        {
            _x params ["_class", "_offset", "_dir", "_rank", ["_seat", -1]];
            private _man = create3DENEntity ["Object", _class, [_offset] call _fnc_at];
            if (!isNull _man) then {
                _man set3DENAttribute ["rotation", [0, 0, _dir]];
                _man set3DENAttribute ["rank", toUpper _rank];
                if (_seat isEqualType []) then {
                    _seat params ["_vi", "_role", "_cargo", "_path"];
                    (_vehNames param [_vi, [objNull, ""]]) params ["_veh", "_name"];
                    if (!isNull _veh) then {
                        private _how = switch (_role) do {
                            case "driver": { format ["moveInDriver %1", _name] };
                            case "cargo": { format ["moveInCargo [%1, %2]", _name, _cargo] };
                            default { format ["moveInTurret [%1, %2]", _name, _path] };
                        };
                        _man set3DENAttribute ["init", format ["if (local this) then {this %1}", _how]];
                        switch (_role) do {
                            case "driver": { _man moveInDriver _veh };
                            case "cargo": { _man moveInCargo [_veh, _cargo] };
                            default { _man moveInTurret [_veh, _path] };
                        };
                    };
                };
                _placed pushBack _man;
            };
        } forEach _men;
        if (_placed isNotEqualTo []) then {
            private _leader = _placed select 0;
            // Joined to the leader's GROUP: pointed at the leader himself, Eden
            // grouped nobody, one at a time or all at once (measured in Eden, 28 Oct).
            if (count _placed > 1) then { add3DENConnection ["Group", _placed - [_leader], group _leader] };
            add3DENConnection ["Sync", [_leader], _category];
            _madeUnits append _placed;
            _squadsPlaced = _squadsPlaced + 1;
        };
    } forEach _squads;
};

private _live = _created select { !isNull _x };
// The areas as well as the modules, so moving what just landed is one drag and a
// TAOR is never left behind at the spot its modules were dragged away from. The
// editor takes a marker by its name here, the same way its own mission statistics
// window selects every marker in a scenario.
private _pick = _live + _madeObjects + _madeUnits + _madeAreas;
if (count _pick > 0) then { set3DENSelected _pick };

// Said out loud, with where they went. "Nothing happened" is the one report that
// cannot be acted on, and modules placed somewhere off screen look exactly like
// modules not placed at all.
["ALIVE_fnc_presetPlace - placed %1 module(s), %2 setting(s), %3 link(s), %4 area(s), %10 of %11 object(s) at %5, taken from %6; already present: %7; renamed: %8; trimmed to fit the map: %9",
    count _live, _applied, _drawn, _areas, _anchor apply { round _x }, _source, _skipped, _renamed, _trims,
    count _madeObjects, count _objects] call ALiVE_fnc_dump;
if (count _squads > 0) then {
    ["ALIVE_fnc_presetPlace - placed %1 of %2 template squad(s) (%3 men); %4 left out because their category or its Faction Compiler was not placed",
        _squadsPlaced, count _squads, count _madeUnits, _squadsSkipped] call ALiVE_fnc_dump;
};
if (_moved isNotEqualTo []) then {
    ["ALIVE_fnc_presetPlace - objects moved off a building, rock, wall, tree, water or steep ground: %1", _moved] call ALiVE_fnc_dump;
};

[count _live, _applied, _drawn, _skipped, _areas, _renamed, _trims, count _madeObjects, _moved, _squadsPlaced, _squadsSkipped]
