#include "\x\alive\addons\x_lib\script_component.hpp"
SCRIPT(airThreatAt);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_airThreatAt

Description:
    Is a position within reach of enemy air defence that is known to be there?
    Asked before a helicopter is sent somewhere (ATO sorties, Military Logistics
    helicopter inserts), so it is not sent straight over a launcher that will
    bring it down.

    What counts, for the side whose aircraft would fly:
    - a spawned ground vehicle or static that can engage aircraft
      (ALiVE_fnc_isAntiAirCapable) and still has a live crew
    - a spawned soldier carrying a launcher whose missile locks on aircraft
    - a virtual vehicle profile of an anti-air class, and a virtual group
      profile with a soldier whose kit includes such a launcher

    Each counts out to a reach: about 3 km for a shoulder-launched missile or an
    anti-air gun, 1 km for a plain heavy machine gun (.50 cal class), and the
    missile's own lock distance for a launcher vehicle (up to 8 km). The
    list is built at most every 20 seconds per side and kept, so asking often costs
    a distance test per threat.

Parameters:
    0: SIDE or STRING - the side whose aircraft would fly there
    1: ARRAY - the position
    2: NUMBER (optional) - extra margin in metres added to every reach (default 0)
    3: BOOL (optional) - true to answer every known threat instead, whatever the position (default false)

Returns:
    ARRAY - [position, reach, class] of the first threat that reaches the
    position, or [] when none does; with 3 true, an array of all of them

Examples:
    (begin example)
    if ([west, _lz] call ALiVE_fnc_airThreatAt isNotEqualTo []) then { ... };
    (end)

See Also:
    ALiVE_fnc_isAntiAirCapable

Author:
    Jman
---------------------------------------------------------------------------- */

#define REFRESH 20
#define REACH_MANPAD 3000
#define REACH_GUN 3000
#define REACH_HMG 1000
#define REACH_MAX 8000

params [["_side", sideUnknown, [sideUnknown, ""]], ["_pos", [], [[]]], ["_margin", 0, [0]], ["_all", false, [false]]];

if (_side isEqualType "") then { _side = [_side] call ALIVE_fnc_sideTextToObject };
if ((!_all && {count _pos < 2}) || {!(_side in [west, east, resistance])}) exitWith { [] };

// how far a class reaches, worked out once: 0 is not air defence
if (isNil "ALiVE_airThreatReach") then { ALiVE_airThreatReach = createHashMap };
private _fnc_missileReach = {
    // the longest air-locking missile among these magazines, or -1 for none
    private _best = -1;
    {
        private _ammoCfg = configFile >> "CfgAmmo" >> getText (configFile >> "CfgMagazines" >> _x >> "ammo");
        if (getNumber (_ammoCfg >> "airLock") > 1 || {getNumber (_ammoCfg >> "missileLockMaxSpeed") >= 150}) then {
            _best = _best max (getNumber (_ammoCfg >> "missileLockMaxDistance") max getNumber (_ammoCfg >> "maxRange"));
        };
    } forEach _this;
    _best
};
// Nothing heavier than a machine gun: its hardest hitting round is .50 cal class (those hit for about 30, a 20 or
// 23 mm shell for 60 and up) and doesn't burst, and no gun on it is a cannon or fires as fast as a multi-barrelled
// anti-air mount. The class of the gun matters: a single 14.5 mm anti-air gun is no faster than a .50 cal. So do
// shells that split in the air (shotSubmunitions): they are all that tells POOK's C-RAM from the .50 cal on its cab.
// Read from the rounds and the guns, so it holds for mods too.
private _fnc_isHMG = {
    params ["_class", "_mags"];
    private _bullets = _mags select {
        private _magCfg = configFile >> "CfgMagazines" >> _x;
        private _ammoCfg = configFile >> "CfgAmmo" >> getText (_magCfg >> "ammo");
        private _speed = getNumber (_magCfg >> "initSpeed") max getNumber (_ammoCfg >> "typicalSpeed");
        // grenades are too slow to count (see isAntiAirCapable), so a grenade launcher beside a machine gun changes nothing
        getText (_ammoCfg >> "simulation") in ["shotBullet", "shotShell", "shotSpread", "shotSubmunitions"] && {getNumber (_ammoCfg >> "hit") > 0}
        && {_speed <= 0 || {_speed >= 400}}
    };
    if (_bullets isEqualTo []) exitWith { false };
    if ((_bullets findIf {
        private _ammoCfg = configFile >> "CfgAmmo" >> getText (configFile >> "CfgMagazines" >> _x >> "ammo");
        getNumber (_ammoCfg >> "hit") > 40 || {getNumber (_ammoCfg >> "explosive") >= 0.5}
    }) > -1) exitWith { false };
    private _fits = _bullets apply { toLowerANSI _x };
    private _guns = (if (isNil "BIS_fnc_weaponsEntityType") then { [] } else { [_class, true] call BIS_fnc_weaponsEntityType }) select {
        ((compatibleMagazines _x) findIf { (toLowerANSI _x) in _fits }) > -1
    };
    (_guns findIf {
        private _w = configFile >> "CfgWeapons" >> _x;
        _x isKindOf ["CannonCore", configFile >> "CfgWeapons"] || {(getArray (_w >> "modes") findIf {
            private _gap = getNumber ((if (_x == "this") then { _w } else { _w >> _x }) >> "reloadTime");
            _gap > 0 && {_gap < 0.06}
        }) > -1}
    }) < 0
};
private _fnc_reachOf = {
    private _class = _this;
    private _r = ALiVE_airThreatReach get _class;
    if (isNil "_r") then {
        _r = 0;
        private _cfg = configFile >> "CfgVehicles" >> _class;
        if (_class isKindOf "Man") then {
            // a soldier: any of its weapons a launcher with air-locking missiles
            {
                private _w = configFile >> "CfgWeapons" >> _x;
                if (getNumber (_w >> "type") == 4) then {
                    private _mags = getArray (_w >> "magazines");
                    { _mags append getArray (_w >> _x >> "magazines") } forEach (getArray (_w >> "muzzles") select { _x != "this" });
                    if ((_mags call _fnc_missileReach) >= 0) exitWith { _r = REACH_MANPAD };
                };
            } forEach getArray (_cfg >> "weapons");
        } else {
            if ([_class] call ALiVE_fnc_isAntiAirCapable) then {
                private _mags = if (isNil "BIS_fnc_magazinesEntityType") then { [] } else { [_class, true] call BIS_fnc_magazinesEntityType };
                private _m = _mags call _fnc_missileReach;
                _r = if (_m > 0) then { (_m max REACH_GUN) min REACH_MAX } else { [REACH_GUN, REACH_HMG] select ([_class, _mags] call _fnc_isHMG) };
            };
        };
        ALiVE_airThreatReach set [_class, _r];
    };
    _r
};

// the list for this side, rebuilt when stale
if (isNil "ALiVE_airThreatLists") then { ALiVE_airThreatLists = createHashMap };
private _key = str _side;
private _held = ALiVE_airThreatLists getOrDefault [_key, [-1e9, []]];
if (time - (_held select 0) > REFRESH) then {
    private _list = [];
    private _isEnemy = { (_side getFriend _this) < 0.6 };

    // spawned vehicles: by the faction's side, since an empty or drone-crewed one answers CIV to side
    {
        private _v = _x;
        if (alive _v && {((crew _v) findIf { alive _x }) > -1}) then {
            private _r = (typeOf _v) call _fnc_reachOf;
            if (_r > 0) then {
                private _fc = configFile >> "CfgFactionClasses" >> faction _v;
                private _vs = if (isClass _fc) then { [east, west, resistance, civilian] param [getNumber (_fc >> "side"), civilian] } else { side group effectiveCommander _v };
                if (_vs call _isEnemy) then { _list pushBack [getPosATL _v, _r, typeOf _v] };
            };
        };
    } forEach (vehicles select { _x isKindOf "LandVehicle" || {_x isKindOf "StaticWeapon"} });

    // spawned soldiers on foot carrying an air-locking launcher
    {
        if (alive _x && {isNull objectParent _x} && {secondaryWeapon _x != ""} && {(side group _x) call _isEnemy}) then {
            private _r = ALiVE_airThreatReach get ("w:" + secondaryWeapon _x);
            if (isNil "_r") then {
                private _w = configFile >> "CfgWeapons" >> secondaryWeapon _x;
                _r = [0, REACH_MANPAD] select ((getArray (_w >> "magazines") call _fnc_missileReach) >= 0);
                ALiVE_airThreatReach set ["w:" + secondaryWeapon _x, _r];
            };
            if (_r > 0) then { _list pushBack [getPosATL _x, _r, typeOf _x] };
        };
    } forEach allUnits;

    // virtual profiles of the enemy sides, worked out once per profile (its classes never change)
    if (!isNil "ALIVE_profileHandler") then {
        if (isNil "ALiVE_airThreatById") then { ALiVE_airThreatById = createHashMap };
        {
            private _s = _x;
            if (([_s] call ALIVE_fnc_sideTextToObject) call _isEnemy) then {
                private _h = [ALIVE_profileHandler, "getInActiveBySide", _s] call ALIVE_fnc_profileHandler;
                if (!isNil "_h" && {_h isEqualType []} && {count _h > 2}) then {
                    private _ids = _h select 1;
                    private _profiles = _h select 2;
                    // Each record read in one step, and one that is being cleared or has no class left out this time and
                    // looked at again when the list is next built. A damaged one used to give script errors.
                    private _fnc_field = {
                        params ["_p", "_key", "_default"];
                        private _v = [_p, _key, _default] call ALIVE_fnc_hashGet;
                        if (isNil "_v" || {!(_v isEqualType _default)}) then { _default } else { _v }
                    };
                    { isNil {
                        private _id = _x;
                        private _hit = ALiVE_airThreatById get _id;
                        private _p = _profiles param [_forEachIndex, []];
                        if !(_p isEqualType [] && {count _p > 2}) exitWith {};
                        if (isNil "_hit") then {
                            _hit = [0, ""];
                            private _known = false;
                            if (_p isEqualType []) then {
                                private _type = [_p, "type", ""] call _fnc_field;
                                private _classes = if (_type isEqualTo "vehicle") then {
                                    private _oType = toLower ([_p, "objectType", ""] call _fnc_field);
                                    if (_oType in ["plane", "helicopter"]) then { [] } else { [[_p, "vehicleClass", ""] call _fnc_field] }
                                } else { [_p, "unitClasses", []] call _fnc_field };
                                _known = _type != "" && {!("" in _classes)} && {_type isEqualTo "vehicle" || {_classes isNotEqualTo []}};
                                {
                                    if (_x isEqualType "" && {_x != ""}) then {
                                        private _r = _x call _fnc_reachOf;
                                        if (_r > (_hit select 0)) then { _hit = [_r, _x] };
                                    };
                                } forEach _classes;
                            };
                            if (_known) then { ALiVE_airThreatById set [_id, _hit] };
                        };
                        if ((_hit select 0) > 0 && {_p isEqualType []}) then {
                            private _at = [_p, "position", []] call _fnc_field;
                            if (_at isEqualType [] && {count _at >= 2}) then { _list pushBack [_at, _hit select 0, _hit select 1] };
                        };
                    } } forEach _ids;
                };
            };
        } forEach ["EAST", "WEST", "GUER"];
    };

    _held = [time, _list];
    ALiVE_airThreatLists set [_key, _held];
};

if (_all) exitWith { +(_held select 1) };
private _i = (_held select 1) findIf { (_pos distance2D (_x select 0)) < ((_x select 1) + _margin) };
if (_i < 0) then { [] } else { +((_held select 1) select _i) }
