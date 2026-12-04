#include "script_component.hpp"
SCRIPT(presetCollect);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_presetCollect

Description:
Reads the ALiVE modules in the open editor scenario and builds a preset out of
them: every module, the settings that were actually chosen, and the sync lines
between them.

By default every ALiVE module is taken. A caller can name which modules and which
areas it wants instead, which is what the window does when somebody ticks them,
but ALiVE Required and the Virtual AI System are taken whether they were ticked or
not: a preset without them places cleanly and then does nothing at all, with no
error to explain it, and that is the one failure a mission maker cannot debug.

A sync line to a module that was not taken goes with it, because there is nothing
left for it to point at.

Only settings that differ from the module's own default are carried. That keeps a
preset a few hundred characters instead of forty thousand, and it means a default
improved later reaches presets written today. The rest of the module's settings
are not missing from the preset so much as deliberately left to ALiVE.

Settings are dropped in two cases, and the caller is told which, by name:
  - the three that hold script rather than data: the per-spawn hook and the two
    runway ends, which mil_ato reads with call compile. Carrying any of them would
    make a shared preset a way to run somebody else's code.
  - a setting naming an area, when that area is not coming too. Keeping it would
    point a commander at ground that does not exist, which reads as configured and
    behaves as broken.

An area that IS coming travels with the preset, so the setting naming it can come
as well. That is the whole reason presets carry areas at all.

Both lists live in config, under CfgALiVEPresets, so the editor side and the
tooling that reviews a submission read the same list rather than two copies.

Parameters:
    _choice - ARRAY - optional [_modules, _markers]; nothing means everything
      _modules - ARRAY of the module entities to take
      _markers - ARRAY of STRING, the area names to take

Returns:
    ARRAY [_preset, _report]
      _preset - the preset array, ready for ALIVE_fnc_presetSerialize. Versioned
                by what is actually in it, so a preset gains a part only when it
                has something to put there and stays readable by older builds
                otherwise: seven parts and version 1 plain, eight and version 2
                once it carries areas, nine and version 3 once it carries the
                record of which mods it needs, ten and version 4 once it carries
                objects synced to its modules, eleven and version 5 once it
                carries Faction Compiler template squads. When anything in it has a place,
                its description part also says where the middle of it all was,
                so on the map it came from it can go back there.
      _report - [_moduleCount, _settingCount, _linkCount, _dropped, _mods, _missing,
                _squadCount, _squadsLeftOut]

Examples:
    (begin example)
    ([] call ALIVE_fnc_presetCollect) params ["_preset", "_report"];
    ([[_someModules, ["BLUFOR_TAOR"]]] call ALIVE_fnc_presetCollect) params ["_preset"];
    (end)

See Also:
    ALIVE_fnc_presetSerialize, ALIVE_fnc_presetDefault, ALIVE_fnc_presetShare

Author:
    Jman
---------------------------------------------------------------------------- */

params [["_choice", [], [[]]]];

if (!is3DEN) exitWith {
    ["ALIVE_fnc_presetCollect - only the editor has a scenario to read"] call ALiVE_fnc_dump;
    [[], [0, 0, 0, [], [], [], 0, 0]]
};

// Nothing chosen means everything, which is what the right click entry does. The
// window passes two explicit lists instead: which modules, and which areas.
_choice params [["_pickModules", [], [[]]], ["_pickMarkers", [], [[]]], ["_keepLayout", true, [true]]];
private _choosing = count _choice > 0;

// Both lists live in config so the editor and the tooling that reviews a
// submission read the same thing. The fallbacks matter more than they look: a
// config read comes back empty until the addon is rebuilt, and a fallback that
// disagrees with config is a second source of truth that only bites later.
private _skip = getArray (configFile >> "CfgALiVEPresets" >> "skipAttributes");
if (count _skip == 0) then { _skip = ["onEachSpawn", "runwaystartpos", "runwayendpos"] };

private _markerSettings = getArray (configFile >> "CfgALiVEPresets" >> "markerAttributes");
if (count _markerSettings == 0) then { _markerSettings = ["taor", "blacklist", "airspace", "ingressMarker"] };

// A ticked area is carried because it was ticked, and for no other reason.
// Working it out from the settings instead meant ticking an area whose module
// was not also ticked carried nothing at all, which is not what the tick says.
private _here = ["find"] call ALIVE_fnc_presetMarkers;
private _wantedLower = _pickMarkers apply { toLower _x };
private _carry = if (_choosing) then {
    _here select { (toLower _x) in _wantedLower }
} else {
    +_here
};
private _carryLower = _carry apply { toLower _x };

// Without its area, a setting naming one is dropped too: a taor pointing at a
// marker that is not there widens the placement modules to the whole map and
// stops mil_ato starting at all, so half the pair is worse than neither.
private _missing = [];    // named by a setting, and not coming with it

// Everything the editor holds, whatever list it keeps it in. Asking by list
// index would tie this to an order the engine is free to change; asking each
// thing what it is cannot go stale.
private _modules = [];
{
    if (_x isEqualType []) then {
        {
            if (_x isEqualType objNull && {!isNull _x} && {(typeOf _x) isKindOf "ModuleAliveBase"}) then {
                _modules pushBackUnique _x;
            };
        } forEach _x;
    };
} forEach all3DENEntities;

// Only what was chosen, when a choice was made. ALiVE Required and the profile
// system are never dropped even if they were not ticked: a preset without them
// places cleanly and then does nothing at all, with no error to explain it, and
// that is the one failure a mission maker cannot debug.
if (_choosing) then {
    _modules = _modules select {
        _x in _pickModules || {(toLower (typeOf _x)) in ["alive_require", "alive_sys_profile"]}
    };
};

if (count _modules == 0) exitWith {
    [[], [0, 0, 0, [], [], [], 0, 0]]
};

// A stable order, so the same scenario always writes the same preset and two
// presets can be compared as text.
_modules = [_modules, [], { get3DENEntityID _x }, "ASCEND"] call BIS_fnc_sortBy;

// Two values mean the same setting when they read the same written out: the
// editor hands back the text "false" for most, and a real true/false for the
// few that declare a type.
private _fnc_same = {
    params ["_a", "_b"];
    private _fnc_text = {
        if (isNil "_this") exitWith { "<nothing>" };
        if (_this isEqualType true) exitWith { if (_this) then { "true" } else { "false" } };
        if (_this isEqualType "") exitWith { _this };
        str _this
    };
    (_a call _fnc_text) isEqualTo (_b call _fnc_text)
};

private _out = [];
private _dropped = [];
private _settingCount = 0;

{
    private _entity = _x;
    private _type = typeOf _entity;
    private _attrs = configFile >> "CfgVehicles" >> _type >> "Attributes";
    private _kept = [];

    for "_i" from 0 to (count _attrs) - 1 do {
        private _a = _attrs select _i;
        if (isClass _a) then {
            private _prop = getText (_a >> "property");
            private _name = configName _a;
            // A heading is not a setting: it carries a property so the editor can
            // draw it, and no value at all.
            private _isHeading = (configName (inheritsFrom _a)) isEqualTo "ALiVE_ModuleSubTitle";
            // Neither is the game's own module description, which every module
            // inherits, has no default, and reads as true everywhere. Without
            // this it came out on all four modules of the first preset taken.
            private _isDescription = (_prop isEqualTo "ModuleInfo") || {_name isEqualTo "ModuleDescription"};
            if (!(_prop isEqualTo "") && {!_isHeading} && {!_isDescription}) then {
                private _read = _entity get3DENAttribute _prop;
                if (count _read > 0) then {
                    private _value = _read select 0;
                    ([_a, _entity] call ALIVE_fnc_presetDefault) params ["_known", "_default"];
                    private _chosen = !_known || {!([_value, _default] call _fnc_same)};
                    if (_chosen) then {
                        // A setting that names an area is kept only if every area
                        // it names is coming too. Keeping it otherwise would point
                        // a commander at something that is not there.
                        private _namesAreas = (_markerSettings findIf { _x isEqualTo _name }) >= 0;
                        private _areasOk = false;
                        if (_namesAreas) then {
                            private _named = ["names", [_name, _value]] call ALIVE_fnc_presetMarkers;
                            private _all = count _named > 0;
                            {
                                if !((toLower _x) in _carryLower) then {
                                    _missing pushBackUnique _x;
                                    _all = false;
                                };
                            } forEach _named;
                            _areasOk = _all;
                        };

                        if ((_skip findIf { _x isEqualTo _name }) >= 0 || {_namesAreas && {!_areasOk}}) then {
                            _dropped pushBackUnique _name;
                        } else {
                            // Carried as the editor holds it, so its type survives
                            // and the value goes back in exactly as it came out.
                            _kept pushBack [_prop, _value];
                            _settingCount = _settingCount + 1;
                        };
                    };
                };
            };
        };
    };

    // Where the module sits, kept as an offset from the middle of the group, the
    // same way an area is kept. It is not decoration: mil_placement_custom,
    // civ_placement_custom and mil_placement_garrison place their objective AT it,
    // mil_ato writes it into its own hash, mil_logistics uses it as the default
    // static source, and both placement modules centre their objective scenery
    // on it. Dropping it, which is what a preset did until now, leaves those
    // modules working off wherever a tidy grid happened to put them.
    if (_keepLayout) then {
        private _at = getPosATL _entity;
        _out pushBack [_type, _kept, [(_at param [0, 0]), (_at param [1, 0])]];
    } else {
        _out pushBack [_type, _kept];
    };
} forEach _modules;

// The sync lines, as positions in the list above, so a preset carries no editor
// ids and can be placed anywhere. Each pair once: the editor reports a link from
// both ends.
private _links = [];
{
    private _from = _forEachIndex;
    {
        if ((_x select 0) isEqualTo "Sync") then {
            private _to = _modules find (_x select 1);
            if (_to >= 0 && {_to != _from}) then {
                private _pair = [_from min _to, _from max _to];
                _links pushBackUnique _pair;
            };
        };
    } forEach (get3DENConnections _x);
} forEach _modules;

// The objects a few modules work from rather than settings: Field HQs for Player
// FOBs, rally points, recruitment points, the multispawn vehicle, objects kept out
// of player logistics. Each is carried with its class, where it stands, which way
// it faces and which module it is synced to. Only for those modules: an object
// synced to anything else would place and do nothing. Never a unit, because a
// preset carries no people, and a playable unit is the mission maker's own; nor a
// trigger, which Eden keeps as a different kind of thing and would not remake.
// An AI Commander carries only a ship, the one it starts aboard with Start From
// Ship on (Jman, 4 Dec 2026, for a landing preset): synced to it, or else the one
// it would find itself within 400 m of the module.
private _objectModules = getArray (configFile >> "CfgALiVEPresets" >> "objectModules");
if (count _objectModules == 0) then {
    _objectModules = ["ALiVE_SUP_FOB", "ALiVE_sup_rally", "ALiVE_sup_recruit", "ALiVE_sup_multispawn", "ALiVE_SYS_LOGISTICSDISABLE", "ALiVE_sup_logistics_hub", "ALiVE_mil_OPCOM"];
};
_objectModules = _objectModules apply { toLower _x };
private _objectRows = [];
// a ship as the parse takes it: not a boat (Boat_F, a landing craft) and not a submarine
private _fnc_bigShip = { params ["_o"]; (_o isKindOf "StaticShip") || {(_o isKindOf "Ship") && {!(_o isKindOf "Boat_F")} && {!(_o isKindOf "Submarine")} && {(sizeOf (typeOf _o)) >= 40}} };
{
    private _owner = _forEachIndex;
    private _module = _x;
    private _commander = (toLower (typeOf _module)) isEqualTo "alive_mil_opcom";
    private _rows = [];
    if ((toLower (typeOf _module)) in _objectModules) then {
        {
            private _o = _x param [1, objNull];
            if ((_x param [0, ""]) isEqualTo "Sync" && {_o isEqualType objNull} && {!isNull _o}
                && {!(_o isKindOf "Logic")} && {!(_o isKindOf "CAManBase")} && {!(_o isKindOf "EmptyDetector")}
                && {!_commander || {[_o] call _fnc_bigShip}}) then {
                _rows pushBack _o;
            };
        } forEach (get3DENConnections _module);
    };
    if (_commander && {_rows isEqualTo []}
        && {(toLower format ["%1", (_module get3DENAttribute "ALiVE_mil_opcom_shipStart") param [0, "false"]]) in ["true", "1"]}) then {
        // as the commander looks: a static ship first, else a sailing one (every Naval Legends ship is one)
        private _near = (nearestObjects [getPosATL _module, ["StaticShip"], 400]) param [0, objNull];
        if (isNull _near) then { _near = ((nearestObjects [getPosATL _module, ["Ship"], 400]) select { [_x] call _fnc_bigShip }) param [0, objNull] };
        if (!isNull _near) then { _rows pushBack _near };
    };
    {
        private _rot = (_x get3DENAttribute "rotation") param [0, [0, 0, 0]];
        _objectRows pushBack [typeOf _x, getPosATL _x, round (_rot param [2, 0]), _owner];
    } forEach _rows;
} forEach _modules;

// The Faction Compiler's template squads: the groups synced to a category module.
// A compiler with no squads is a module that does nothing, so a preset that carried
// the compiler without them was no use. Every man in the group is carried, leader
// first, because the compiler takes the whole group of any man synced to it and
// measures the formation from the leader at mission start. Classes, where each man
// stands, which way he faces and his rank. No loadouts: they are long and full of
// numbers, so a placed squad wears its classes' own kit, and kit changed in the
// Arsenal has to be changed again.
//
// A squad with vehicles carries them too (AshTray on Discord, 5 Nov): each vehicle's
// class, where it stands and which way it faces, and each man in one his seat, as
// [vehicle, role, cargo index, turret path] in place of the -1 a man on foot has.
// Eden only keeps a crew it seated itself, so a placed squad's men are seated by
// their init line when the mission starts (ALIVE_fnc_presetPlace), and such a man
// is on foot in the editor after a reload: his seat is read back from that line.
// A squad with a drone is still left out and counted: its crew is the game's
// hidden drone AI, which the Faction Compiler makes for itself.
private _squadRows = [];
private _squadsLeftOut = 0;
private _squadSides = [];
// The seat a placed man's init line gives him (ALIVE_fnc_presetPlace writes it):
// [vehicle, role, cargo index, turret path], or [] when the line is not one of ours
private _fnc_seatFromInit = {
    params ["_man"];
    private _init = (_man get3DENAttribute "init") param [0, ""];
    if (!(_init isEqualType "") || {(_init find "if (local this) then {this moveIn") != 0}) exitWith { [] };
    // what follows "this moveIn", without the closing brace
    private _rest = _init select [33, (count _init) - 34];
    private _kind = "";
    { if ((_rest find _x) == 0) exitWith { _kind = _x } } forEach ["Driver ", "Cargo [", "Turret ["];
    if (_kind isEqualTo "") exitWith { [] };
    private _args = _rest select [count _kind];
    private _name = _args;
    private _arg = "";
    if !(_kind isEqualTo "Driver ") then {
        private _comma = _args find ", ";
        _name = if (_comma < 0) then { "" } else { _args select [0, _comma] };
        _arg = if (_comma < 0) then { "" } else { _args select [_comma + 2, (count _args) - _comma - 3] };
    };
    if (_name isEqualTo "") exitWith { [] };
    private _objs = all3DENEntities param [0, []];
    private _veh = _objs param [_objs findIf { ((_x get3DENAttribute "name") param [0, ""]) isEqualTo _name }, objNull];
    if (isNull _veh) exitWith { [] };
    switch (_kind) do {
        case "Driver ": { [_veh, "driver", -1, []] };
        case "Cargo [": { [_veh, "cargo", parseNumber _arg, []] };
        default {
            private _path = parseSimpleArray _arg;
            if (_path isEqualType [] && {(_path findIf { !(_x isEqualType 0) }) < 0}) then { [_veh, "turret", -1, _path] } else { [] }
        };
    }
};
// Across every category, as the compiler takes a group once however many
// categories it is synced to.
private _seenGroups = [];
{
    private _owner = _forEachIndex;
    if ((toLower (typeOf _x)) isEqualTo "alive_sys_factioncompiler_category") then {
        {
            private _m = _x param [1, objNull];
            if ((_x param [0, ""]) isEqualTo "Sync" && {_m isEqualType objNull} && {!isNull _m} && {_m isKindOf "CAManBase"}) then {
                private _group = group _m;
                if !(_group in _seenGroups) then {
                    _seenGroups pushBack _group;
                    private _men = [leader _group] + ((units _group) - [leader _group]);
                    // each man's vehicle and seat, from the editor or, after a reload, from his init line
                    private _seatsNow = _men apply {
                        private _man = _x;
                        private _veh = vehicle _man;
                        if (_veh isEqualTo _man) then {
                            [_man] call _fnc_seatFromInit
                        } else {
                            private _crew = fullCrew [_veh, "", false];
                            private _row = _crew param [_crew findIf { (_x select 0) isEqualTo _man }, []];
                            if (_row isEqualTo []) then { [] } else {
                                _row params ["", "_role", ["_cargo", -1], ["_path", []]];
                                _role = toLower _role;
                                switch (true) do {
                                    case (_role isEqualTo "driver"): { [_veh, "driver", -1, []] };
                                    case (_role isEqualTo "cargo"): { [_veh, "cargo", _cargo, []] };
                                    default { [_veh, "turret", -1, _path] };
                                }
                            }
                        }
                    };
                    private _vehicles = [];
                    { if (_x isNotEqualTo []) then { _vehicles pushBackUnique (_x select 0) } } forEach _seatsNow;
                    if ((_vehicles findIf { unitIsUAV _x }) >= 0) then {
                        _squadsLeftOut = _squadsLeftOut + 1;
                        ["ALiVE presets: a template squad with a drone is left out (%1)", groupId _group] call ALIVE_fnc_dump;
                    } else {
                        _squadSides pushBackUnique (side _group);
                        private _menRows = [];
                        {
                            private _seat = _seatsNow select _forEachIndex;
                            private _rot = (_x get3DENAttribute "rotation") param [0, [0, 0, 0]];
                            private _seatRow = if (_seat isEqualTo []) then { -1 } else { [_vehicles find (_seat select 0), _seat select 1, _seat select 2, _seat select 3] };
                            // a seated man is carried where his vehicle stands
                            private _at = if (_seat isEqualTo []) then { getPosATL _x } else { getPosATL (_seat select 0) };
                            _menRows pushBack [typeOf _x, _at, round (_rot param [2, 0]), toUpper ((_x get3DENAttribute "rank") param [0, "PRIVATE"]), _seatRow];
                        } forEach _men;
                        _squadRows pushBack [_owner, _menRows, _vehicles apply {
                            private _vrot = (_x get3DENAttribute "rotation") param [0, [0, 0, 0]];
                            [typeOf _x, getPosATL _x, round (_vrot param [2, 0])]
                        }];
                    };
                };
            };
        } forEach (get3DENConnections _x);
    };
} forEach _modules;
// The compiler keeps the side of the first squad it reads and drops any squad on
// another side, so a mix would place fine and lose men at mission start.
if (count _squadSides > 1) then {
    ["ALiVE presets: template squads on more than one side (%1); the Faction Compiler keeps only the first side it reads", _squadSides] call ALIVE_fnc_dump;
};

// Everything that has a place is placed relative to ONE middle, worked out from
// the modules, the areas and the objects together.
//
// Centring each kind on its own middle would be the obvious thing and would be
// wrong: a TAOR drawn around a custom objective would come out centred on the
// areas while the objective came out centred on the modules, and the objective
// would no longer be inside its own area. The arrangement is the thing being
// carried, so there is one origin for all of it.
//
// Carried as offsets, the whole arrangement lands wherever it is put and keeps its
// shape, on any map. The middle is written down as well, because on the map the
// preset came from it should go back exactly where it was: somebody who saves
// their setup and loads it into a fresh scenario on the same map wants it where
// they built it, not wherever they manage to click. On any other map the middle
// means nothing and is ignored. Sizes stay in real metres, because an area's size
// is a thing the mission maker actually chose.
private _rows = [];
{
    private _row = ["read", _x] call ALIVE_fnc_presetMarkers;
    if (count _row >= 10) then { _rows pushBack _row };
} forEach _carry;

private _places = [];
if (_keepLayout) then {
    { _places pushBack (_x select 2) } forEach _out;
};
{ _places pushBack (_x select 3) } forEach _rows;
{ _places pushBack (_x select 1) } forEach _objectRows;
{ { _places pushBack (_x select 1) } forEach (_x select 1); { _places pushBack (_x select 1) } forEach (_x select 2) } forEach _squadRows;

private _midX = 0;
private _midY = 0;
if (count _places > 0) then {
    private _sumX = 0;
    private _sumY = 0;
    {
        _sumX = _sumX + (_x param [0, 0]);
        _sumY = _sumY + (_x param [1, 0]);
    } forEach _places;
    // Whole metres before anything is measured from it. The middle is written down
    // as whole metres, and offsets measured from an unrounded middle would put a
    // module up to a metre out when the two are added back together.
    _midX = round (_sumX / count _places);
    _midY = round (_sumY / count _places);
};

// Whole metres, because str writes six significant digits and the round trip
// check refuses anything that does not come back identical.
private _fnc_offset = {
    params ["_at"];
    [round ((_at param [0, 0]) - _midX), round ((_at param [1, 0]) - _midY)]
};

if (_keepLayout) then {
    { _x set [2, [_x select 2] call _fnc_offset] } forEach _out;
};

private _markers = [];
{
    private _row = +_x;
    _row set [3, [_row select 3] call _fnc_offset];
    _markers pushBack _row;
} forEach _rows;

private _objects = _objectRows apply { [_x select 0, [_x select 1] call _fnc_offset, _x select 2, _x select 3] };

// Men stand two to four metres apart in a formation, so whole metres would stack
// them. Tenths survive the round trip for anything under ten kilometres from the
// middle (measured in Eden).
private _fnc_offsetTenths = {
    params ["_at"];
    [round (((_at param [0, 0]) - _midX) * 10) / 10, round (((_at param [1, 0]) - _midY) * 10) / 10]
};
private _squads = _squadRows apply {
    _x params ["_owner", "_men", "_vehicles"];
    [_owner, _men apply { [_x select 0, [_x select 1] call _fnc_offsetTenths, _x select 2, _x select 3, _x select 4] },
        _vehicles apply { [_x select 0, [_x select 1] call _fnc_offsetTenths, _x select 2] }]
};
private _squadClasses = [];
{ { _squadClasses pushBack [_x select 0, []] } forEach ((_x select 1) + (_x select 2)) } forEach _squads;
// The object classes count towards what the preset needs loaded, as the module
// classes do: a Field HQ from a mod needs that mod.

// Seven parts and version 1 when there are no areas, so a preset that gains
// nothing from the new slot stays readable by every build that already ships.
// Eight and version 2 only when there is something in it.
// Who made it, when, and a name, rather than three empty strings. A preset used
// to come out of here with no title, no author and no date, so a copied one was
// anonymous and undated the moment it left the library.
//
// The author is the profile name, which is the handle the person is already known
// by in any game they join. It is put in the preset so credit travels with it,
// and the window shows it in a box they can edit or clear, because a name that
// travels invisibly is not a name anybody agreed to share.
//
// systemTime, not date: date is the SCENARIO's clock, which a mission maker sets
// to whatever suits the mission, so a preset made today would be filed under the
// year the editor happens to be showing.
private _now = systemTime;
private _fnc_pad = { if (_this < 10) then { "0" + str _this } else { str _this } };
private _stamp = format ["%1-%2-%3", _now select 0,
    (_now select 1) call _fnc_pad, (_now select 2) call _fnc_pad];

// What the preset needs loaded, worked out from the preset itself once it is
// finished rather than while it is being built. Done here it also sees the
// module classes, so a module from somewhere else counts, where the scan this
// replaced only ever looked at faction settings.
private _mods = [_out + (_objects apply { [_x select 0, []] }) + _squadClasses] call ALIVE_fnc_presetAddons;

// And the mod behind each of those addons, by NAME and Steam id, recorded now
// while this machine has them loaded.
//
// This is the whole point of the slot. A recipient who is MISSING a mod can work
// nothing out about it: none of its classes are in their config and it is not in
// their getLoadedModsInfo, so they cannot be told what it is called or where to
// get it. Whoever made the preset could. So it is written down here, once, and
// travels with the preset.
private _carried = [];
{
    _x params ["_name", "", "", "", "", "_id", "_isDLC", "_addons"];
    // Nothing worth carrying for a mod with no Steam id and nothing but its
    // addon name, which is what an unresolvable source looks like.
    if (!(_name isEqualTo "") && {count _addons > 0}) then {
        _carried pushBack [_name, _id, _isDLC, _addons];
    };
} forEach ([_out + (_objects apply { [_x select 0, []] }) + _squadClasses, [], "mods"] call ALIVE_fnc_presetAddons);

private _meta = [
    format ["%1 preset, %2", worldName, _stamp],
    "",
    profileName,
    worldName,
    getText (configFile >> "CfgPatches" >> "ALiVE_main" >> "version"),
    _stamp
];
// Where the middle of it all was, so on this map the preset goes back there. A
// seventh entry in the description rather than a part of its own: every build
// that already ships reads the description by position and never counts it, so an
// older build ignores this and asks for a click, which places the preset
// correctly. A new part would have been refused by all of them as not a preset.
// Left out when nothing has a place, because then there is nothing to put back.
if (count _places > 0) then { _meta pushBack [_midX, _midY] };
// Version by what is actually in it, so a preset gains a slot only when it has
// something to put there and stays readable by older builds otherwise. Seven
// parts for the plainest preset, eight once it carries areas, nine once it
// carries a mod record. A version 3 preset always has the areas slot, empty if
// there are no areas, because the mod record sits after it.
private _preset = switch (true) do {
    // Version 5, eleven parts, only when there are template squads: a build that
    // reads 4 still reads every preset without them.
    case (count _squads > 0): {
        ["ALIVEPRESET", 5, _meta, _out, _links, _mods, _dropped, _markers, _carried, _objects, _squads]
    };
    // Version 4, ten parts, only when there are objects: a build that reads 3 still
    // reads every preset without them.
    case (count _objects > 0): {
        ["ALIVEPRESET", 4, _meta, _out, _links, _mods, _dropped, _markers, _carried, _objects]
    };
    case (count _carried > 0): {
        ["ALIVEPRESET", 3, _meta, _out, _links, _mods, _dropped, _markers, _carried]
    };
    case (count _markers > 0): {
        ["ALIVEPRESET", 2, _meta, _out, _links, _mods, _dropped, _markers]
    };
    default {
        ["ALIVEPRESET", 1, _meta, _out, _links, _mods, _dropped]
    };
};

[_preset, [count _modules, _settingCount, count _links, _dropped, _mods, _missing, count _squads, _squadsLeftOut]]
