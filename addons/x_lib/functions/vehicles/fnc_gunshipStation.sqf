#include "\x\alive\addons\x_lib\script_component.hpp"
SCRIPT(gunshipStation);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_gunshipStation

Description:
    Puts a gunship on station over a target: a left-hand orbit with its side
    guns on the inside of the turn, and its gunners firing on enemies round the
    target. Gunships are the classes in ALiVE_gunshipTypes (main static data).

    The pilot is held on combat mode BLUE so it keeps circling instead of
    breaking off into attack runs, the way a jet would. Each gun turret is
    given a target in the search area every few seconds: armour first, then
    other vehicles and static weapons, then men. The gun suits the target
    (the heaviest for armour, the lightest for men), and nothing is fired at a
    target with friendly troops or crewed friendly vehicles close by. The
    gunner aims the gun and fires it; where the rounds go is the game's own
    ballistics.

    Runs where the aircraft is local (sent there when it is not). It ends when
    the aircraft or its crew is gone, when the keep condition answers false,
    when the station is replaced by a newer one, or when every gun is empty,
    and then gives the group back its combat mode.

    The orbit's centre can be moved while it runs:
    _veh setVariable ["ALiVE_gunshipCentre", _pos];

Parameters:
    0: OBJECT - the aircraft
    1: ARRAY (optional) - the target position. Left out, nothing starts: the
       gunship's settings are answered, so the call doubles as "is it a gunship?"
    2: CODE (optional) - keep condition, called with [aircraft, argument 6];
       the station ends when it returns false (default: never)
    3: NUMBER (optional) - orbit height above the ground, -1 for the type's (default -1)
    4: NUMBER (optional) - orbit radius, -1 for the type's (default -1)
    5: BOOL (optional) - false to orbit without firing (default true)
    6: ANY (optional) - argument handed to the keep condition

Returns:
    ARRAY - [height, radius, search radius] of its type, or [] when the aircraft is not a gunship

Examples:
    (begin example)
    if ([_plane] call ALiVE_fnc_gunshipStation isNotEqualTo []) then {
        [_plane, _targetPos, { alive (_this select 1) }, -1, -1, true, _spotter] call ALiVE_fnc_gunshipStation;
    };
    (end)

Author:
    Jman
---------------------------------------------------------------------------- */

#define TICK 3
#define AIM_WAIT 8

params [
    ["_veh", objNull, [objNull]],
    ["_centre", [], [[]]],
    ["_keep", { true }, [{}]],
    ["_height", -1, [0]],
    ["_radius", -1, [0]],
    ["_fire", true, [true]],
    ["_keepArg", ""]
];

if (isNull _veh || {isNil "ALiVE_gunshipTypes"}) exitWith { [] };

private _settings = [];
{ if (_veh isKindOf _x) exitWith { _settings = _y } } forEach ALiVE_gunshipTypes;
if (_settings isEqualTo [] || {count _centre < 2}) exitWith { _settings };

if !(local _veh) exitWith {
    [_veh, _centre, _keep, _height, _radius, _fire, _keepArg] remoteExecCall ["ALiVE_fnc_gunshipStation", _veh];
    _settings
};

_settings params ["_typeHeight", "_typeRadius", "_area"];
if (_height <= 0) then { _height = _typeHeight };
if (_radius <= 0) then { _radius = _typeRadius };

// The guns, read once per class: every turret weapon that fires bullets or shells (not the
// laser, not the flares), lightest round first, with the muzzle and fire mode to pull.
private _class = typeOf _veh;
if (isNil "ALiVE_gunshipGuns") then { ALiVE_gunshipGuns = createHashMap };
private _guns = ALiVE_gunshipGuns get _class;
if (isNil "_guns") then {
    _guns = [];
    {
        private _path = _x;
        {
            private _w = _x;
            private _wc = configFile >> "CfgWeapons" >> _w;
            private _mags = compatibleMagazines _w;
            private _ammo = if (_mags isEqualTo []) then { "" } else { getText (configFile >> "CfgMagazines" >> (_mags select 0) >> "ammo") };
            private _sim = toLower getText (configFile >> "CfgAmmo" >> _ammo >> "simulation");
            if (_sim in ["shotbullet", "shotshell"]) then {
                private _muzzles = getArray (_wc >> "muzzles");
                private _muzzle = if (_muzzles isEqualTo [] || {(_muzzles select 0) == "this"}) then { _w } else { _muzzles select 0 };
                private _mc = [_wc >> _muzzle, _wc] select (_muzzle isEqualTo _w);
                // the first mode a gunner could pick himself; "this" means the weapon's own settings
                private _mode = "this";
                {
                    private _show = _mc >> _x >> "showToPlayer";
                    if (_x == "this" || {!isNumber _show} || {getNumber _show > 0}) exitWith { _mode = _x };
                } forEach getArray (_mc >> "modes");
                private _modeCfg = [_mc >> _mode, _mc] select (_mode == "this");
                private _modeName = [_mode, _muzzle] select (_mode == "this");
                private _hit = getNumber (configFile >> "CfgAmmo" >> _ammo >> "hit") max getNumber (configFile >> "CfgAmmo" >> _ammo >> "indirectHit");
                private _reload = getNumber (_modeCfg >> "reloadTime") max 0.01;
                private _burst = getNumber (_modeCfg >> "burst") max 1;
                _guns pushBack [_hit, _path, _w, _muzzle, _modeName, _reload, _burst, _mags];
            };
        } forEach (_veh weaponsTurret _path);
    } forEach (allTurrets [_veh, false]);
    _guns = [_guns, [], { _x select 0 }, "ASCEND"] call BIS_fnc_sortBy;
    ALiVE_gunshipGuns set [_class, _guns];
};

private _grp = group effectiveCommander _veh;
private _token = [diag_tickTime, random 1e6];
_veh setVariable ["ALiVE_gunshipStation", _token];
_veh setVariable ["ALiVE_gunshipCentre", +_centre];
private _combatMode = combatMode _grp;

["ALIVE_fnc_gunshipStation - %1 on station at %2: orbit %3 m up, %4 m out, %5 gun(s) %6, firing %7",
    _class, mapGridPosition _centre, _height, _radius, count _guns, _guns apply { _x select 2 }, _fire] call ALiVE_fnc_dump;

[_veh, _grp, _token, _keep, _keepArg, _height, _radius, _area, _fire, _guns, _combatMode] spawn {
    params ["_veh", "_grp", "_token", "_keep", ["_keepArg", ""], "_height", "_radius", "_area", "_fire", "_guns", "_combatMode"];

    private _mySide = side _grp;
    private _busy = createHashMap;     // turret path (as text) -> time it is free again

    // what has ammunition left
    private _fnc_loaded = {
        params ["_gun"];
        _gun params ["", "_path", "", "", "", "", "", "_mags"];
        (magazinesAllTurrets _veh) findIf { (_x select 1) isEqualTo _path && {(_x select 2) > 0} && {(_x select 0) in _mags} } > -1
    };

    // one burst from one gun at one target, by the gunner of that turret
    private _fnc_engage = {
        params ["_veh", "_gun", "_tgt", "_grp", "_role"];
        _gun params ["_hit", "_path", "_w", "_muzzle", "_mode", "_reload", "_burst"];
        private _gunner = _veh turretUnit _path;
        if (isNull _gunner || {!alive _gunner} || {isPlayer _gunner}) exitWith {};
        _grp reveal [_tgt, 4];
        _veh selectWeaponTurret [_w, _path];
        _gunner doWatch _tgt;
        _gunner doTarget _tgt;
        private _until = time + AIM_WAIT;
        waitUntil { sleep 0.25; !alive _tgt || {!alive _gunner} || {time > _until} || {(_veh aimedAtTarget [_tgt, _w]) > 0.5} };
        if (!alive _tgt || {!alive _gunner} || {(_veh aimedAtTarget [_tgt, _w]) <= 0.5}) exitWith {};
        _veh setVariable ["ALiVE_gunshipTarget", [_tgt, _w]];
        // trigger pulls: a long burst from the light gun, a few rounds from the middle one, one from the heaviest
        private _pulls = switch (_role) do {
            case "light":  { ceil (20 / _burst) };
            case "middle": { ceil (4 / _burst) };
            default        { 1 };
        };
        for "_i" from 1 to _pulls do {
            if (!alive _gunner || {!alive _tgt}) exitWith {};
            _gunner forceWeaponFire [_muzzle, _mode];
            sleep ((_reload * _burst) + 0.05);
        };
    };

    while {
        alive _veh
        && {canMove _veh}
        && {alive driver _veh}
        && {(_veh getVariable ["ALiVE_gunshipStation", []]) isEqualTo _token}
        && {[_veh, _keepArg] call _keep}
    } do {
        private _centre = _veh getVariable ["ALiVE_gunshipCentre", getPosATL _veh];

        // ---- the orbit ----
        _veh flyInHeight _height;
        _grp setCombatMode "BLUE";
        private _wpIndex = currentWaypoint _grp;
        private _wps = waypoints _grp;
        private _wp = if (_wpIndex < count _wps) then { _wps select _wpIndex } else { [] };
        if (_wp isNotEqualTo [] && {waypointType _wp == "LOITER"} && {((waypointPosition _wp) distance2D _centre) < 500}) then {
            if (waypointLoiterType _wp != "CIRCLE_L") then { _wp setWaypointLoiterType "CIRCLE_L" };
            if (waypointLoiterRadius _wp != _radius) then { _wp setWaypointLoiterRadius _radius };
        } else {
            // nobody else has given it an orbit here: one of its own, which the pilot takes over from any move order
            for "_i" from (count _wps - 1) to 0 step -1 do { deleteWaypoint [_grp, _i] };
            private _new = _grp addWaypoint [_centre, 0];
            _new setWaypointType "LOITER";
            _new setWaypointLoiterType "CIRCLE_L";
            _new setWaypointLoiterRadius _radius;
            _grp setCurrentWaypoint _new;
            (driver _veh) doFollow (driver _veh);
        };

        // ---- the guns ----
        private _loaded = _guns select { [_x] call _fnc_loaded };
        if (_guns isNotEqualTo [] && {_loaded isEqualTo []}) exitWith {
            ["ALIVE_fnc_gunshipStation - %1 is out of ammunition and leaves its station", typeOf _veh] call ALiVE_fnc_dump;
        };
        if (_fire && {_loaded isNotEqualTo []} && {(_veh distance2D _centre) < (_radius + 800)}) then {
            private _enemies = (_centre nearEntities [["Man", "Car", "Tank", "StaticWeapon", "Ship"], _area]) select {
                alive _x
                && {!captive _x}
                && {(_mySide getFriend (side _x)) < 0.6}
                && {_x isKindOf "Man" || {(crew _x) findIf { alive _x } > -1}}
            };
            if (_enemies isNotEqualTo []) then {
                // armour first, then other vehicles and static weapons, then men
                private _classes = [
                    ["heavy",  _enemies select { _x isKindOf "Tank" }],
                    ["middle", _enemies select { !(_x isKindOf "Man") && {!(_x isKindOf "Tank")} }],
                    ["light",  _enemies select { _x isKindOf "Man" }]
                ];
                // each turret with a gunner free: its loaded guns, lightest first
                private _turrets = [];
                { _turrets pushBackUnique (_x select 1) } forEach _loaded;
                {
                    private _path = _x;
                    private _key = str _path;
                    private _mine = _loaded select { (_x select 1) isEqualTo _path };
                    if (time >= (_busy getOrDefault [_key, 0])) then {
                        private _n = count _mine;
                        private _gun = [];
                        private _tgt = objNull;
                        {
                            _x params ["_want", "_list"];
                            if (_list isNotEqualTo []) then {
                                // the heaviest gun for armour, the middle one for vehicles, the lightest for men (now and then the next one up)
                                private _i = switch (_want) do {
                                    case "heavy":  { _n - 1 };
                                    case "middle": { floor (_n / 2) };
                                    default        { [0, 1 min (_n - 1)] select (random 1 < 0.25) };
                                };
                                private _g = _mine select _i;
                                // never with friendly troops or crewed friendly vehicles this close to the target
                                private _close = [150, [100, 50] select ((_g select 0) < 60)] select ((_g select 0) < 150);
                                private _safe = _list select {
                                    ((_x nearEntities [["Man", "LandVehicle", "StaticWeapon"], _close]) findIf {
                                        alive _x && {side _x != civilian} && {(_mySide getFriend (side _x)) >= 0.6}
                                        && {_x isKindOf "Man" || {(crew _x) findIf { alive _x } > -1}}
                                    }) == -1
                                };
                                if (_safe isNotEqualTo []) exitWith { _gun = _g; _tgt = selectRandom _safe };
                            };
                        } forEach _classes;
                        if (!isNull _tgt) then {
                            _busy set [_key, time + AIM_WAIT + 10];
                            // how long a burst: by its place on the turret, or by its round when it is the turret's only gun
                            private _role = switch (true) do {
                                case (_n == 1): { ["heavy", ["middle", "light"] select ((_gun select 0) < 60)] select ((_gun select 0) < 150) };
                                case ((_mine find _gun) == _n - 1): { "heavy" };
                                case ((_mine find _gun) == 0): { "light" };
                                default { "middle" };
                            };
                            [_veh, _gun, _tgt, _grp, _role] spawn _fnc_engage;
                        };
                    };
                } forEach _turrets;
            };
        };

        sleep TICK;
    };

    if ((_veh getVariable ["ALiVE_gunshipStation", []]) isEqualTo _token) then {
        _veh setVariable ["ALiVE_gunshipStation", nil];
        if (!isNull _grp) then { _grp setCombatMode _combatMode };
    };
    ["ALIVE_fnc_gunshipStation - %1 off station", typeOf _veh] call ALiVE_fnc_dump;
};

_settings
