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
    given a target in the search area every few seconds: armour, other
    vehicles and static weapons, and men, each kind in turn. The gun suits the target
    (the heaviest for armour, the lightest for men), and nothing is fired at a
    target with friendly troops or crewed friendly vehicles close by, at one
    that has surrendered, or once the station's order is over: all three are
    asked again before every pull of the trigger. The
    gun is pointed with the lead the aircraft's own speed calls for and the
    gunner fires it; where the rounds go is the game's own ballistics.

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
    3: NUMBER (optional) - orbit height above the ground, -1 for the type's (default -1);
       held to the type's orbit radius, above which its guns cannot point down far enough
    4: NUMBER (optional) - orbit radius, -1 for the type's (default -1)
    5: BOOL (optional) - false to orbit without firing (default true)
    6: ANY (optional) - argument handed to the keep condition
    7: STRING (optional) - the only gun to use, by weapon class; the others take
       over once it is empty. "" for every gun (default "")
    8: NUMBER (optional) - search radius round the target, when wider than the
       type's own (default 0)

Returns:
    ARRAY - [height, radius, search radius, side guns tested] of its type (the last one may be missing), or [] when the aircraft is not a gunship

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
#define AIM_WAIT 10
// how long the guns stay on the aim before the first round, in tenths of a second: fired sooner, the 40 mm's first went widest
#define STEADY 10

params [
    ["_veh", objNull, [objNull]],
    ["_centre", [], [[]]],
    ["_keep", { true }, [{}]],
    ["_height", -1, [0]],
    ["_radius", -1, [0]],
    ["_fire", true, [true]],
    ["_keepArg", ""],
    ["_only", "", [""]],
    ["_wide", 0, [0]]
];

if (isNull _veh || {isNil "ALiVE_gunshipTypes"}) exitWith { [] };

private _settings = [];
{ if (_veh isKindOf _x) exitWith { _settings = _y } } forEach ALiVE_gunshipTypes;
if (_settings isEqualTo [] || {count _centre < 2}) exitWith { _settings };

if !(local _veh) exitWith {
    [_veh, _centre, _keep, _height, _radius, _fire, _keepArg, _only, _wide] remoteExecCall ["ALiVE_fnc_gunshipStation", _veh];
    _settings
};

_settings params ["_typeHeight", "_typeRadius", "_area"];
if (_height <= 0) then { _height = _typeHeight };
if (_radius <= 0) then { _radius = _typeRadius };
// No higher than the type's orbit is wide: the guns only point so far down. The AC-130U's stop 23 degrees below its
// wing line, and from 1,524 m up at 1,200 m out the target is further down than that, so none of them could fire.
private _tested = (_settings param [3, false]) isEqualTo true; // "home" is the way home only
if (_tested) then {
    _height = _height min (_typeRadius max _typeHeight);
    _area = _area max _wide;
};
if ((_settings param [4, 0]) > 0) then {
    _height = _height min (_typeRadius max _typeHeight);
    _area = _area max _wide;
};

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

// A type whose guns have not been tested with the aiming below keeps the plain station: the gunner aims by himself.
if (!_tested) exitWith {
    [_veh, _grp, _token, _keep, _keepArg, _height, _radius, _area, _fire, _guns, _combatMode, _settings param [4, 0]] spawn {
        params ["_veh", "_grp", "_token", "_keep", ["_keepArg", ""], "_height", "_radius", "_area", "_fire", "_guns", "_combatMode", "_below"];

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
            private _until = time + 8;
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

        // The pilot's own guns, fixed out of the left side (the AC-47's miniguns). No gunner can point them, so they fire each time
        // the turn brings them to within 1.5 degrees of an enemy, and each round is turned that last bit onto them.
        // Where they point comes from the type's settings: weaponDirection answers [0,0,0] for them on a server.
        _veh setVariable ["ALiVE_gunshipTrim", nil];
        _veh setVariable ["ALiVE_gunshipRing", nil];
        if (_fire && {_below > 0}) then {
            [_veh, _token, _keep, _keepArg, _area, _mySide, _below, _height, _radius] spawn {
                params ["_veh", "_token", "_keep", ["_keepArg", ""], "_area", "_mySide", "_below", "_height", "_radius"];
                private _line = [-(cos _below), 0, -(sin _below)];
                private _guns = [];
                {
                    private _wc = configFile >> "CfgWeapons" >> _x;
                    private _mags = compatibleMagazines _x;
                    private _mag = configFile >> "CfgMagazines" >> (_mags param [0, ""]);
                    private _ammo = configFile >> "CfgAmmo" >> getText (_mag >> "ammo");
                    if ((toLower getText (_ammo >> "simulation")) isEqualTo "shotbullet") then {
                        private _speed = getNumber (_mag >> "initSpeed");
                        private _own = getNumber (_wc >> "initSpeed");
                        if (_own > 0) then { _speed = _own };
                        if (_own < 0) then { _speed = _speed * abs _own };
                        _guns pushBack [_x, (getArray (_wc >> "modes")) param [0, "this"], _speed max 100, _mags, (abs getNumber (_ammo >> "airFriction")) max 0.00001];
                    };
                } forEach (_veh weaponsTurret [-1]);

                _veh setVariable ["ALiVE_gunshipAim", nil];
                private _handler = _veh addEventHandler ["Fired", {
                    params ["_veh", "_weapon", "", "", "", "", "_round"];
                    (_veh getVariable ["ALiVE_gunshipAim", []]) params [["_tgt", objNull], ["_guns", []], ["_drag", 0.001], ["_until", 0]];
                    // only the fixed guns, only at the enemy they were just fired at, and never one that is down or has given up
                    if (isNull _round || {!local _round} || {isNull _tgt} || {!alive _tgt} || {captive _tgt} || {time > _until} || {!(_weapon in _guns)}
                        || {isPlayer driver _veh} || {isPlayer currentPilot _veh}) exitWith {};
                    private _vel = velocity _veh;
                    private _own = (velocity _round) vectorDiff _vel;
                    private _speed = vectorMagnitude _own;
                    if (_speed < 100) exitWith {};
                    private _from = getPosASL _round;
                    private _aim = aimPos _tgt;
                    private _d = _from distance _aim;
                    private _tof = ((exp (_drag * _d)) - 1) / (_drag * _speed);
                    private _dir = vectorNormalized (((_aim vectorAdd ((velocity _tgt) vectorMultiply _tof)) vectorAdd [0, 0, 3.8 * _tof * _tof]) vectorDiff ((_vel vectorMultiply (_d / _speed)) vectorAdd _from));
                    // never more than 2 degrees: a round further off than that flies as it left the gun
                    if ((_dir vectorDotProduct vectorNormalized _own) < cos 2) exitWith {};
                    // some spread, within 0.3 degrees: 5 m at 900 m
                    private _across = vectorNormalized (_dir vectorCrossProduct [0, 0, 1]);
                    private _angle = random 360;
                    private _wide = (tan 0.3) * sqrt random 1;
                    _dir = vectorNormalized ((_dir vectorAdd (_across vectorMultiply (_wide * cos _angle))) vectorAdd ((_across vectorCrossProduct _dir) vectorMultiply (_wide * sin _angle)));
                    _round setVelocity (_vel vectorAdd (_dir vectorMultiply _speed));
                }];

                private _enemies = [];
                private _next = 0;
                private _gaps = [];
                private _wanted = 30;
                private _laps = 0;
                private _foe = objNull;
                private _last = objNull;
                private _names = _guns apply { _x select 0 };
                private _foeAt = time;
                while {
                    alive _veh && {alive driver _veh}
                    && {(_veh getVariable ["ALiVE_gunshipStation", []]) isEqualTo _token}
                    && {[_veh, _keepArg] call _keep}
                } do {
                    private _pilot = driver _veh;
                    if (time > _next) then {
                        _next = time + 1;
                        private _centre = _veh getVariable ["ALiVE_gunshipCentre", getPosATL _veh];
                        // the area has moved on (an escort): so does the circle
                        if (((_veh getVariable ["ALiVE_gunshipRing", _centre]) distance2D _centre) > _area + 200) then { _veh setVariable ["ALiVE_gunshipRing", nil]; _gaps = [] };
                        // no friendly troops or crewed friendly vehicles within 100 m, and no civilians within 50 m
                        _enemies = if (isPlayer _pilot || {(_veh distance2D _centre) > 1500}) then { [] } else {
                            (_centre nearEntities [["CAManBase", "Car", "Tank", "StaticWeapon", "Ship"], _area]) select {
                                alive _x && {!captive _x} && {(_mySide getFriend (side _x)) < 0.6}
                                && {_x isKindOf "CAManBase" || {(crew _x) findIf { alive _x && {!captive _x} } > -1}}
                                && {((_x nearEntities [["CAManBase", "LandVehicle", "StaticWeapon", "Air", "Ship"], 100]) findIf {
                                    alive _x && {side _x != civilian} && {(_mySide getFriend (side _x)) >= 0.6}
                                    && {_x isKindOf "CAManBase" || {(crew _x) findIf { alive _x } > -1}}
                                }) == -1}
                                // an enemy who has given up counts as a civilian too, and does not shield the rest of the squad
                                && {((_x nearEntities [["CAManBase", "LandVehicle", "Air", "Ship"], 50]) findIf { alive _x && {side _x == civilian}
                                    && {!captive _x || {(_mySide getFriend ([east, west, independent] param [getNumber (configOf _x >> "side"), civilian])) >= 0.6}}
                                    && {_x isKindOf "CAManBase" || {(crew _x) findIf { alive _x } > -1}} }) == -1}
                            }
                        };
                        // rifle rounds do nothing to a tank, so it is fired at only when there is nothing else
                        private _soft = _enemies select { !(_x isKindOf "Tank") };
                        if (_soft isNotEqualTo []) then { _enemies = _soft };
                        // none to fire at with the guns empty
                        if ((magazinesAllTurrets _veh) findIf { private _m = _x; (_m select 1) isEqualTo [-1] && {(_m select 2) > 0} && {(_guns findIf { (_m select 0) in (_x select 3) }) > -1} } == -1) then { _enemies = [] };
                        if (_enemies isEqualTo []) then {
                            // a minute without an enemy and it is back at the height and circle it was given
                            _gaps = [];
                            if (time - _foeAt > 60) then { _veh setVariable ["ALiVE_gunshipTrim", nil]; _veh setVariable ["ALiVE_gunshipRing", nil] };
                        } else {
                            _foeAt = time;
                            (_guns select 0) params ["", "", "_speed", "", "_drag"];
                            // The rounds keep the aircraft's own speed, so on an even circle they come down on a ring round its
                            // middle (68 m at 226 km/h) and never on the middle. The circle is moved over by that much, so that
                            // the ring runs through one of the enemies. Two laps for each, one when that enemy is gone.
                            private _ring = _veh getVariable ["ALiVE_gunshipRing", []];
                            if ((_veh distance2D _centre) < _radius + ([400, 100] select (_ring isEqualTo [])) && {_ring isEqualTo [] || {_laps >= 2} || {_laps == 1 && {!(_foe in _enemies)}}}) then {
                                _foe = selectRandom _enemies;
                                _laps = 0;
                                private _wide = (vectorMagnitude velocity _veh) * (sqrt (_radius * _radius + _height * _height)) / _speed;
                                _ring = _foe getPos [_wide min 90, _foe getDir _centre];
                                _veh setVariable ["ALiVE_gunshipRing", _ring];
                            };
                            // How far the guns point above (minus) or below the middle of its circle, in degrees. The bank is the
                            // pilot's, and a degree or two of it had the guns pass over everybody on every lap: a lap's average
                            // moves it up or down until they cross. A degree is about 20 m of height.
                            private _flat = if (_ring isEqualTo []) then { 1 } else { (_veh distance2D _ring) max 1 };
                            if (_ring isNotEqualTo [] && {_flat < _radius + 300} && {abs ((_veh getRelDir _ring) - 270) < 25}) then {
                                private _down = ((getPosASL _veh) select 2) - ((getTerrainHeightASL _ring) max 0);
                                private _d = sqrt (_flat * _flat + _down * _down);
                                private _tof = ((exp (_drag * _d)) - 1) / (_drag * _speed);
                                _gaps pushBack ((asin -((_veh vectorModelToWorldVisual _line) select 2)) - ((_down - 4 * _tof * _tof) atan2 _flat));
                                if (count _gaps >= _wanted) then {
                                    // the first time after half a lap, then a whole one, as sloping ground evens out over a lap
                                    if (_wanted == 70) then { _laps = _laps + 1 };
                                    _wanted = 70;
                                    private _mean = 0;
                                    { _mean = _mean + _x / count _gaps } forEach _gaps;
                                    _gaps = [];
                                    _veh setVariable ["ALiVE_gunshipTrim", (((_veh getVariable ["ALiVE_gunshipTrim", 0]) + 15 * _mean) max -150) min 60];
                                };
                            };
                        };
                    };
                    if (_enemies isNotEqualTo [] && {!isPlayer _pilot} && {!isPlayer currentPilot _veh}) then {
                        private _dir = _veh vectorModelToWorldVisual _line;
                        private _from = getPosASL _veh;
                        private _vel = velocity _veh;
                        {
                            _x params ["_w", "_mode", "_speed", "_mags", "_drag"];
                            // where it has to point: its rounds leave with the aircraft's own speed, and the air slows them on the
                            // way, so they take longer and drop further. 1 degree is 16 m at 940 m
                            private _fnc_on = {
                                private _aim = aimPos _x;
                                private _d = _from distance _aim;
                                private _tof = ((exp (_drag * _d)) - 1) / (_drag * _speed);
                                private _lead = ((_aim vectorAdd ((velocity _x) vectorMultiply _tof)) vectorDiff (_vel vectorMultiply (_d / _speed))) vectorAdd [0, 0, 3.8 * _tof * _tof];
                                alive _x && {!captive _x} && {(_dir vectorDotProduct (vectorNormalized (_lead vectorDiff _from))) > cos 1.5}
                            };
                            // the one it is already firing at for as long as the gun is on them, then the next
                            private _on = _enemies find _last;
                            if (_on > -1 && {!(_last call { private _x = _this; call _fnc_on })}) then { _on = -1 };
                            if (_on == -1) then { _on = _enemies findIf _fnc_on };
                            // rounds left are read from the magazines: the ammo command answers 0 for these guns
                            if (_on > -1 && {(magazinesAllTurrets _veh) findIf { (_x select 1) isEqualTo [-1] && {(_x select 2) > 0} && {(_x select 0) in _mags} } > -1}) then {
                                _last = _enemies select _on;
                                _veh setVariable ["ALiVE_gunshipTarget", [_last, _w]];
                                _veh setVariable ["ALiVE_gunshipAim", [_last, _names, _drag, time + 0.5]];
                                _pilot forceWeaponFire [_w, _mode];
                            };
                        } forEach _guns;
                    };
                    sleep 0.02;
                };
                if (!isNull _veh) then {
                    _veh removeEventHandler ["Fired", _handler];
                    if ((_veh getVariable ["ALiVE_gunshipStation", _token]) isEqualTo _token) then { _veh setVariable ["ALiVE_gunshipAim", nil] };
                };
                // back to the height it was given. Not when a newer station has it, nor on an order that sets a height of its own
                if (alive _veh && {!isNil { _veh getVariable "ALiVE_gunshipTrim" }}
                    && {_veh getVariable ["ALIVE_CombatSupport", false]} // the Air Commander sets its own heights
                    && {(_veh getVariable ["ALiVE_gunshipStation", _token]) isEqualTo _token}
                    && {!((((_veh getVariable ["NEO_radioCurrentTask", []]) param [0, ""])) in ["ATTACK RUN", "ATTACK GROUND", "SAD"])}) then {
                    _veh setVariable ["ALiVE_gunshipTrim", nil];
                    _veh flyInHeight _height;
                };
            };
        };

        private _placed = []; // where its circle was last put, as the game may move a waypoint a little
        while {
            alive _veh
            && {canMove _veh}
            && {alive driver _veh}
            && {(_veh getVariable ["ALiVE_gunshipStation", []]) isEqualTo _token}
            && {[_veh, _keepArg] call _keep}
        } do {
            private _centre = _veh getVariable ["ALiVE_gunshipCentre", getPosATL _veh];

            // ---- the orbit ----
            // height above the ground below it, never lower than 450 m on account of the pilot's fixed guns
            _veh flyInHeight (if (_below > 0) then { (_height + (_veh getVariable ["ALiVE_gunshipTrim", 0])) max (_height min 450) } else { _height });
            _grp setCombatMode "BLUE";
            private _wpIndex = currentWaypoint _grp;
            private _wps = waypoints _grp;
            private _wp = if (_wpIndex < count _wps) then { _wps select _wpIndex } else { [] };
            // a pilot who fires has the circle beside an enemy (see the guns above), and over the target again when there is none
            private _over = if (_below > 0) then { _veh getVariable ["ALiVE_gunshipRing", _centre] } else { _centre };
            private _near = if (_below <= 0) then { 500 } else { [100, 25] select (!isNil { _veh getVariable "ALiVE_gunshipRing" }) };
            if (_wp isNotEqualTo [] && {waypointType _wp == "LOITER"} && {(([waypointPosition _wp, _placed] select (_below > 0 && {_placed isNotEqualTo []})) distance2D _over) < _near}) then {
                if (waypointLoiterType _wp != "CIRCLE_L") then { _wp setWaypointLoiterType "CIRCLE_L" };
                if (waypointLoiterRadius _wp != _radius) then { _wp setWaypointLoiterRadius _radius };
            } else {
                // nobody else has given it an orbit here: one of its own, which the pilot takes over from any move order
                for "_i" from (count _wps - 1) to 0 step -1 do { deleteWaypoint [_grp, _i] };
                private _new = _grp addWaypoint [_over, 0];
                _placed = +_over;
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
                                _busy set [_key, time + 18];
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
};

[_veh, _grp, _token, _keep, _keepArg, _height, _radius, _area, _fire, _guns, _combatMode, _only] spawn {
    params ["_veh", "_grp", "_token", "_keep", ["_keepArg", ""], "_height", "_radius", "_area", "_fire", "_guns", "_combatMode", "_only"];

    private _mySide = side _grp;
    private _busy = createHashMap;     // turret path (as text) -> time it is free again

    private _order = ["heavy", "middle", "light"]; // the kinds of target, the next one up first
    private _up = false;               // it has taken off

    // what has ammunition left
    private _fnc_loaded = {
        params ["_gun"];
        _gun params ["", "_path", "", "", "", "", "", "_mags"];
        (magazinesAllTurrets _veh) findIf { (_x select 1) isEqualTo _path && {(_x select 2) > 0} && {(_x select 0) in _mags} } > -1
    };

    // where a gun has to point: its rounds leave with the aircraft's own sideways speed, which a gunner left to
    // himself does not allow for (the AC-130U's guns sat 5 to 9 degrees off and were never lined up to fire)
    private _fnc_lead = {
        params ["_veh", "_tgt", "_speed"];
        private _aim = aimPos _tgt;
        private _tof = ((getPosASL _veh) distance _aim) / _speed;
        (_aim vectorAdd (((velocity _tgt) vectorDiff (velocity _veh)) vectorMultiply _tof)) vectorAdd [0, 0, 4.9 * _tof * _tof]
    };

    // an enemy that may be fired on: alive, not surrendered or captive, and with a crew if it is a vehicle
    private _fnc_valid = {
        params ["_tgt", "_mySide"];
        alive _tgt
        && {!captive _tgt}
        && {!(_tgt isKindOf "Animal")} // wildlife is on no side, which reads as hostile
        && {(_mySide getFriend (side _tgt)) < 0.6}
        && {_tgt isKindOf "Man" || {(crew _tgt) findIf { alive _x && {!captive _x} } > -1}}
    };

    // no friendly troops or crewed friendly vehicles near the target: 50 to 150 m, by how heavy the round is
    private _fnc_clear = {
        params ["_tgt", "_hit", "_mySide"];
        private _close = [150, [100, 50] select (_hit < 60)] select (_hit < 150);
        ((_tgt nearEntities [["Man", "LandVehicle", "StaticWeapon"], _close]) findIf {
            alive _x && {side _x != civilian} && {(_mySide getFriend (side _x)) >= 0.6}
            && {_x isKindOf "Man" || {(crew _x) findIf { alive _x } > -1}}
        }) == -1
    };

    // one burst from one gun at one target, by the gunner of that turret; the turret is free again when it is over
    private _fnc_engage = {
        params ["_veh", "_gun", "_tgt", "_grp", "_role", "_busy", "_token", "_keep", "_keepArg", "_mySide", "_fnc_lead", "_fnc_valid", "_fnc_clear"];
        _gun params ["_hit", "_path", "_w", "_muzzle", "_mode", "_reload", "_burst", "_mags"];
        private _gunner = _veh turretUnit _path;
        if (isNull _gunner || {!alive _gunner} || {isPlayer _gunner}) exitWith {};
        // the round's speed: the weapon's own, a share of the magazine's (negative), or the magazine's
        private _speed = getNumber (configFile >> "CfgMagazines" >> (_mags select 0) >> "initSpeed");
        private _own = getNumber (configFile >> "CfgWeapons" >> _w >> "initSpeed");
        if (_own > 0) then { _speed = _own };
        if (_own < 0) then { _speed = _speed * abs _own };
        _speed = _speed max 100;
        _grp reveal [_tgt, 4];
        _veh selectWeaponTurret [_w, _path];
        _gunner doWatch _tgt;
        _gunner doTarget _tgt;
        // keeps the gun on that point, and answers whether it is there (0.8 degrees: 20 m at 1,500 m)
        private _fnc_on = {
            private _lead = [_veh, _tgt, _speed] call _fnc_lead;
            _veh lockCameraTo [_lead, _path, false];
            private _off = acos (((vectorNormalized (_veh weaponDirection _w)) vectorDotProduct (vectorNormalized (_lead vectorDiff (getPosASL _veh)))) min 1 max -1);
            _off < 0.8 || {(_veh aimedAtTarget [_tgt, _w]) > 0.5}
        };
        // still this station's order: another one, a cancel or a return to base takes the gunner off the trigger
        private _fnc_ordered = {
            alive _veh && {alive _gunner} && {(_veh turretUnit _path) isEqualTo _gunner}
            && {(_veh getVariable ["ALiVE_gunshipStation", []]) isEqualTo _token}
            && {[_veh, _keepArg] call _keep}
        };
        private _until = time + AIM_WAIT;
        private _steady = 0;
        waitUntil {
            sleep 0.1;
            if (call _fnc_on) then { _steady = _steady + 1 } else { _steady = 0 };
            !alive _tgt || {!(call _fnc_ordered)} || {time > _until} || {_steady >= STEADY}
        };
        if (_steady >= STEADY) then {
            _veh setVariable ["ALiVE_gunshipTarget", [_tgt, _w]];
            // trigger pulls: a long burst from the light gun, a few rounds from the middle one, one from the heaviest
            private _pulls = switch (_role) do {
                case "light":  { ceil (20 / _burst) };
                case "middle": { ceil (4 / _burst) };
                default        { 1 };
            };
            for "_i" from 1 to _pulls do {
                // asked again before every pull: the aim and the burst take seconds, and people move
                if (!(call _fnc_on) || {!(call _fnc_ordered)} || {!([_tgt, _mySide] call _fnc_valid)} || {!([_tgt, _hit, _mySide] call _fnc_clear)}) exitWith {};
                _gunner forceWeaponFire [_muzzle, _mode];
                private _next = time + (_reload * _burst) + 0.05;
                waitUntil { sleep 0.05; call _fnc_on; time >= _next || {!alive _veh} };
            };
        };
        if (alive _veh) then { _veh lockCameraTo [objNull, _path] };
        if (alive _gunner) then { _gunner doWatch objNull; _gunner doTarget objNull };
        _busy set [str _path, time + 2];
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
        // a gunship still taking off is left to it: given its orbit on the taxiway it never got away, and it fired from there
        if (!_up && {!isTouchingGround _veh} && {(((getPosATL _veh) select 2) min ((getPosASL _veh) select 2)) > 100}) then { _up = true }; // over the sea: above the water, not the sea bed
        if (_up) then {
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
        };

        // ---- the guns ----
        private _loaded = _guns select { [_x] call _fnc_loaded };
        if (_guns isNotEqualTo [] && {_loaded isEqualTo []}) exitWith {
            ["ALIVE_fnc_gunshipStation - %1 is out of ammunition and leaves its station", typeOf _veh] call ALiVE_fnc_dump;
        };
        // told to use one gun: only that one, for as long as it has rounds
        private _named = _loaded select { (_x select 2) == _only };
        if (_named isNotEqualTo []) then { _loaded = _named };
        if (_up && {_fire} && {_loaded isNotEqualTo []} && {(_veh distance2D _centre) < (_radius + 800)}) then {
            private _enemies = (_centre nearEntities [["Man", "Car", "Tank", "StaticWeapon", "Ship"], _area]) select { [_x, _mySide] call _fnc_valid };
            if (_enemies isNotEqualTo []) then {
                // armour, other vehicles and static weapons, then men, each kind in turn: with armour always first, one tank
                // took every round for five minutes while the men round it were left alone
                private _classes = _order apply {
                    private _kind = _x;
                    [_kind, _enemies select {
                        _kind == (switch (true) do { case (_x isKindOf "Man"): { "light" }; case (_x isKindOf "Tank"): { "heavy" }; default { "middle" } })
                    }]
                };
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
                            if (isNull _tgt && {_list isNotEqualTo []}) then {
                                // the heaviest gun for armour, the middle one for vehicles, the lightest for men (now and then the next one up)
                                private _i = switch (_want) do {
                                    case "heavy":  { _n - 1 };
                                    case "middle": { floor (_n / 2) };
                                    default        { [0, 1 min (_n - 1)] select (random 1 < 0.25) };
                                };
                                private _g = _mine select _i;
                                // never with friendly troops or crewed friendly vehicles this close to the target
                                private _safe = _list select { [_x, _g select 0, _mySide] call _fnc_clear };
                                if (_safe isNotEqualTo []) exitWith { _gun = _g; _tgt = selectRandom _safe; _order = (_order - [_want]) + [_want] };
                            };
                        } forEach _classes;
                        if (!isNull _tgt) then {
                            _busy set [_key, time + 60]; // until the burst is over
                            // how long a burst: by its place among all the turret's guns, also when it is the only one ordered or loaded,
                            // or by its round when the turret has just the one
                            private _rank = _guns select { (_x select 1) isEqualTo _path };
                            private _place = _rank find _gun;
                            private _role = switch (true) do {
                                case (count _rank == 1): { ["heavy", ["middle", "light"] select ((_gun select 0) < 60)] select ((_gun select 0) < 150) };
                                case (_place == count _rank - 1): { "heavy" };
                                case (_place == 0): { "light" };
                                default { "middle" };
                            };
                            [_veh, _gun, _tgt, _grp, _role, _busy, _token, _keep, _keepArg, _mySide, _fnc_lead, _fnc_valid, _fnc_clear] spawn _fnc_engage;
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
