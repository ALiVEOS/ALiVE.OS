#include "\x\alive\addons\mil_artillery\script_component.hpp"
SCRIPT(ARTILLERY_fireMission);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_MilArtilleryFireMission

Description:
Executes one AI fire mission. Force-spawns the battery and the target with
preventDespawn, waits for the guns to be crewed, resolves the magazine,
checks range and friendlies at the impact area, fires a ranging round then
the main volley with extra dispersion, and releases everything afterwards.
Every abort path releases the profiles and stamps a cooldown so a broken
battery can never wedge the system. Spawned, not called.

Parameters:
Object - module logic
Hash - battery registry record
String - target profile ID
Array - target position (as known at request time)
Boolean - optional, a forced debug strike (skips the friendly check)
String - optional, the round: HE (default), SMOKE or ILLUM
Number - optional, rounds for this mission, capped by the commander's own volley (default the volley)
Object - optional, the player who called it from the Combat Support tablet; they get the HQ's answers
Boolean - optional, a flare over a night fight (Night Illumination): illumination only, never HE, no
          friendly-fire abort, no warnings or announcements, and a short cooldown after

Returns:
Nil

Author:
Jman
---------------------------------------------------------------------------- */

params ["_logic","_record","_targetID","_targetPos",["_force", false, [false]],["_ordnance", "HE", [""]],["_rounds", -1, [0]],["_caller", objNull, [objNull]],["_illumOnly", false, [false]]];

// _force = a debug/test strike: skip the friendly-fire abort so the strike is
// always observable (the caller accepts firing near friendlies)
private _debug = [_logic, "debug"] call ALIVE_fnc_MilArtillery;
private _settings = _logic getVariable ["intensityProfile", [420,120,75,6,2,1,90]];
_settings params ["_cooldownBase","_cooldownJitter","_dispersion","_roundsPerMission","_minContacts","_maxConcurrent","_ledgerSize"];
// a player's call from the Combat Support tablet names its round and count; the commander's own
// missions fire HE and the full volley
_ordnance = toUpper _ordnance;
if !(_ordnance in ["HE", "SMOKE", "ILLUM"]) then { _ordnance = "HE" };
if (_illumOnly) then { _ordnance = "ILLUM" };
private _roundsThisMission = if (_rounds > 0) then { _rounds min _roundsPerMission } else { _roundsPerMission };
// danger-close: when on, batteries fire even with friendlies in the impact
// area (the module's ignore-nearby-friendlies toggle - use with caution)
private _dangerClose = [_logic, "dangerClose"] call ALIVE_fnc_MilArtillery;

private _entityID = [_record,"entityID"] call ALiVE_fnc_hashGet;
private _vehicleIDs = [_record,"vehicleIDs"] call ALiVE_fnc_hashGet;
private _sideText = [_record,"side"] call ALiVE_fnc_hashGet;
// a missile launcher with no artillery computer (Missile launchers, the MK41 VLS): each round is one guided
// missile at a laser put on the target, fired by ALIVE_fnc_missileArtillery where the launcher is local
private _missile = ([_record,"kind",""] call ALiVE_fnc_hashGet) == "missile";
private _released = false;
private _boardEntry = [];

// every profile this mission holds is recorded with the spawnType it had
// before, so release restores holds owned by other systems (e.g. an air
// component preventDespawn on the same target) instead of clobbering them
private _priorHolds = [];
// the crews of the guns, held still while the battery fires (see after the guns are crewed)
private _heldCrew = [];

private _fnc_hold = {
    params ["_p","_pid","_pkind"];
    private _prior = [_p,"spawnType",[]] call ALiVE_fnc_hashGet;
    _priorHolds pushBack [_pid, _pkind, +_prior];
    // marker survives a war-state save so the module init sweep can heal
    // holds this thread never got to release
    [_p,"ALiVE_artyHold",true] call ALiVE_fnc_hashSet;
    if (_pkind == "vehicle") then {
        [_p,"spawnType",["preventDespawn"]] call ALiVE_fnc_profileVehicle;
    } else {
        [_p,"spawnType",["preventDespawn"]] call ALiVE_fnc_profileEntity;
    };
};

// single release point - every exit runs through here exactly once
private _fnc_release = {
    params ["_cooldownFactor"];
    if (_released) exitWith {};
    _released = true;
    // over, on the list of fire missions (see _fnc_board)
    if (_boardEntry isNotEqualTo []) then { _boardEntry set [7, 2]; _boardEntry set [9, time] };

    {
        _x params ["_pid","_pkind","_prior"];
        private _p = [ALIVE_profileHandler, "getProfile", _pid] call ALIVE_fnc_profileHandler;
        if (!isNil "_p") then {
            [_p,"ALiVE_artyHold",false] call ALiVE_fnc_hashSet;
            if (_pkind == "vehicle") then {
                [_p,"spawnType",_prior] call ALiVE_fnc_profileVehicle;
            } else {
                [_p,"spawnType",_prior] call ALiVE_fnc_profileEntity;
            };
        };
    } forEach _priorHolds;

    if (([_record,"rounds"] call ALiVE_fnc_hashGet) <= 0) then {
        [_record,"state","DRY"] call ALiVE_fnc_hashSet;
        if (_debug) then {
            ["ALiVE MIL_ARTILLERY - battery %1 is out of ammunition and falls silent", _entityID] call ALiVE_fnc_dump;
        };
    } else {
        [_record,"state","IDLE"] call ALiVE_fnc_hashSet;
    };
    [_record,"cooldownUntil", time + (_cooldownBase * _cooldownFactor) + random _cooldownJitter] call ALiVE_fnc_hashSet;

    _logic setVariable ["activeMissions", ((_logic getVariable ["activeMissions", 1]) - 1) max 0];

    // the battery moves on again
    { if (!isNull _x) then { [_x, "PATH"] remoteExec ["enableAI", _x] } } forEach _heldCrew;
    if (_debug && {_heldCrew isNotEqualTo []}) then {
        ["ALiVE MIL_ARTILLERY - battery %1 moves on again (%2 crew)", _entityID, count _heldCrew] call ALiVE_fnc_dump;
    };
};

// the HQ's answer to a player who called this mission from the Combat Support tablet
private _fnc_tell = {
    params ["_key"];
    if (isNull _caller) exitWith {};
    private _s = side group _caller;
    private _hqClass = switch (_s) do { case west: {"BLU"}; case east: {"OPF"}; case resistance: {"IND"}; default {"HQ"} };
    private _hqid = getText (configFile >> "CfgHQIdentities" >> _hqClass >> "name");
    if (_hqid == "") then { _hqid = "HQ" };
    [str _s, [objNull, format [localize _key, _hqid, mapGridPosition _targetPos], "side", _s, false, false, false, true, _hqClass]] call ALIVE_fnc_radioBroadcastToSide;
};

if (_debug) then {
    ["ALiVE MIL_ARTILLERY - fire mission: battery %1 (%2 gun(s)) -> %3", _entityID, count _vehicleIDs, _targetPos] call ALiVE_fnc_dump;
};

// activate battery and target - the same preventDespawn pattern the air
// component uses, so the profile system keeps both ends physical until release
private _entityProfile = [ALIVE_profileHandler, "getProfile", _entityID] call ALIVE_fnc_profileHandler;
if (isNil "_entityProfile") exitWith { ["STR_ALIVE_MIL_ARTILLERY_CALL_NOGUNS"] call _fnc_tell; [1] call _fnc_release; };

// the last check before anything spawns: never into a blacklist marker, flares included, unless a player called it (#1327)
private _blMarker = if (isNull _caller) then { [_logic, "blacklisted", [_targetPos, _dispersion]] call ALIVE_fnc_MilArtillery } else { "" };
if (_blMarker != "") exitWith {
    if (_debug) then {
        ["ALiVE MIL_ARTILLERY - fire mission dropped: %1 is in the blacklist marker %2", _targetPos, _blMarker] call ALiVE_fnc_dump;
    };
    [0.1] call _fnc_release;
};

// The list of fire missions the War Room's artillery markers read: ALIVE_artyMissions, an array on the server only,
// one entry per mission [battery ID, side, kind, battery [x,y], target [x,y], rounds, time ordered, phase (0 laying,
// 1 firing, 2 over), virtual 0/1, end time (-1 while running)]. Put on here, set firing when the first round goes and
// over in the release every exit runs through; entries over for a minute are pruned when the next goes on. A virtual
// mission goes on already over (virtualFireMission).
if (isNil "ALIVE_artyMissions") then { ALIVE_artyMissions = [] };
ALIVE_artyMissions = ALIVE_artyMissions select { (_x select 9) < 0 || {time - (_x select 9) < 60} };
private _bp = [_entityProfile,"position",[0,0,0]] call ALiVE_fnc_hashGet;
_boardEntry = [_entityID, if (_sideText isEqualType west) then { str _sideText } else { toUpper _sideText },
    [_record,"kind","gun"] call ALiVE_fnc_hashGet, [_bp select 0, _bp select 1], [_targetPos select 0, _targetPos select 1],
    _roundsThisMission, time, 0, 0, -1];
ALIVE_artyMissions pushBack _boardEntry;
private _fnc_board = { if (!_released) then { _boardEntry set [7, 1] } };

// a launcher crewed by UAV AI has no crew profile, so its record names the launcher's own vehicle profile:
// nothing to hold but the launcher, which brings its crew with it when it spawns
private _crewless = ([_entityProfile,"type",""] call ALiVE_fnc_hashGet) == "vehicle";
if (!_crewless) then {
    [_entityProfile, _entityID, "entity"] call _fnc_hold;
};
{
    private _vp = [ALIVE_profileHandler, "getProfile", _x] call ALIVE_fnc_profileHandler;
    if (!isNil "_vp") then {
        [_vp, _x, "vehicle"] call _fnc_hold;
    };
} forEach _vehicleIDs;

if (_crewless) then {
    {
        private _vp = [ALIVE_profileHandler, "getProfile", _x] call ALIVE_fnc_profileHandler;
        if (!isNil "_vp" && {!([_vp,"active"] call ALiVE_fnc_hashGet)}) then {
            [_vp,"spawn"] call ALiVE_fnc_profileVehicle;
        };
    } forEach _vehicleIDs;
} else {
    if !([_entityProfile,"active"] call ALiVE_fnc_hashGet) then {
        [_entityProfile,"spawn"] call ALiVE_fnc_profileEntity;
    };
};

// _targetID "" = a position-only strike (the debug force-fire path passes no
// target profile); fire at _targetPos without spawning anything at that end
if (_targetID != "") then {
    private _targetProfile = [ALIVE_profileHandler, "getProfile", _targetID] call ALIVE_fnc_profileHandler;
    if (!isNil "_targetProfile") then {
        private _tType = [_targetProfile,"type",""] call ALiVE_fnc_hashGet;
        if (_tType == "vehicle") then {
            [_targetProfile, _targetID, "vehicle"] call _fnc_hold;
            if !([_targetProfile,"active"] call ALiVE_fnc_hashGet) then {
                [_targetProfile,"spawn"] call ALiVE_fnc_profileVehicle;
            };
        } else {
            [_targetProfile, _targetID, "entity"] call _fnc_hold;
            if !([_targetProfile,"active"] call ALiVE_fnc_hashGet) then {
                [_targetProfile,"spawn"] call ALiVE_fnc_profileEntity;
            };
        };
    };
};

// wait for physical, crewed guns - spawn latency doubles as the realistic
// call-for-fire delay
private _guns = [];
private _deadline = time + 90;
waitUntil {
    sleep 5;
    _guns = [];
    {
        private _vp = [ALIVE_profileHandler, "getProfile", _x] call ALIVE_fnc_profileHandler;
        if (!isNil "_vp") then {
            private _veh = [_vp,"vehicle"] call ALiVE_fnc_hashGet;
            if (!isNil "_veh" && {!isNull _veh} && {alive _veh} && {count crew _veh > 0}) then {
                _guns pushBack _veh;
            };
        };
    } forEach _vehicleIDs;
    (count _guns > 0) || {time > _deadline}
};

if (count _guns == 0) exitWith {
    if (_debug) then {
        ["ALiVE MIL_ARTILLERY - fire mission aborted: battery %1 never produced a crewed gun", _entityID] call ALiVE_fnc_dump;
    };
    ["STR_ALIVE_MIL_ARTILLERY_CALL_NOGUNS"] call _fnc_tell;
    [0.5] call _fnc_release;
};

// The battery holds still from here to its last round. It used to go on along its route as it fired, so its
// guns fired from wherever they happened to be and drove on afterwards. Set where each crewman is local.
{ { _heldCrew pushBack _x; [_x, "PATH"] remoteExec ["disableAI", _x] } forEach (crew _x) } forEach _guns;

// a missile launcher at sea comes up under water, where it can't fire: put back on its deck, and given a
// moment to settle there before anything is aimed. It holds its fire, so it doesn't launch at whatever the
// datalink shows (set where its crew's group is local)
if (_missile) then {
    private _deckASL = [_record,"deckASL",-1] call ALiVE_fnc_hashGet;
    private _moved = false;
    {
        private _vp = [ALIVE_profileHandler, "getProfile", _x] call ALIVE_fnc_profileHandler;
        if (!isNil "_vp") then {
            private _veh = [_vp,"vehicle",objNull] call ALiVE_fnc_hashGet;
            if (!isNil "_veh" && {_veh in _guns}) then {
                if ([_logic, "floatLauncher", [_veh, _vp, _deckASL]] call ALIVE_fnc_MilArtillery) then { _moved = true };
            };
        };
    } forEach _vehicleIDs;
    { private _g = group gunner _x; if (!isNull _g) then { [_g, "BLUE"] remoteExec ["setCombatMode", groupOwner _g] } } forEach _guns;
    if (_moved) then { sleep 5 };
    if (_debug) then {
        ["ALiVE MIL_ARTILLERY - missile launchers %1: %2 m ASL, gunners %3, local %4, loaded %5", _guns apply { typeOf _x },
            _guns apply { round ((getPosASL _x) select 2) }, _guns apply { typeOf gunner _x },
            _guns apply { local _x }, _guns apply { currentMagazine _x }] call ALiVE_fnc_dump;
    };
};

// resolve the magazine - the round asked for (HE unless a player chose otherwise), then whatever the gun carries
private _gunLead = _guns select 0;

// ALiVE counts the rounds of a battery, but the gun holds far fewer (a D-30 10 HE of the battery's 60), and nothing
// filled it up again: once its HE was gone it fired its smoke at the enemy. So a gun with too few rounds of this kind
// for the mission is loaded afresh, where it is local. A missile launcher has its own count (below)
if (!_missile) then {
    private _need = 1 + ceil ((_roundsThisMission max 1) / count _guns);
    private _low = _guns select {
        private _gun = _x;
        private _held = 0;
        private _mags = (magazinesAllTurrets _gun) select { (_x select 2) > 0 && {[_ordnance, _x select 0] call ALIVE_fnc_isMagazineOfOrdnanceType} };
        { _held = _held + (_x select 2) } forEach _mags;
        // one that never carries this kind isn't filled up for it
        _held < _need && {([typeOf _gun, _ordnance] call ALIVE_fnc_getArtyMagazineType) != ""}
    };
    if (_low isNotEqualTo []) then {
        { [_x, { _this setVehicleAmmo 1 }] remoteExec ["call", _x] } forEach _low;
        if (_debug) then {
            ["ALiVE MIL_ARTILLERY - %1 gun(s) of battery %2 had too few %3 rounds for this mission and were loaded again", count _low, _entityID, _ordnance] call ALiVE_fnc_dump;
        };
        sleep 2;
    };
};
// what an HE order may fall back to among these magazines: anything but smoke and flares. "" for none
private _fnc_lethal = {
    private _i = _this findIf { [_ordnance, _x] call ALIVE_fnc_isMagazineOfOrdnanceType };
    if (_i < 0) then { _i = _this findIf { !(["SMOKE", _x] call ALIVE_fnc_isMagazineOfOrdnanceType) && {!(["ILLUM", _x] call ALIVE_fnc_isMagazineOfOrdnanceType)} } };
    if (_i < 0) then { "" } else { _this select _i }
};
private _mag = [_gunLead, _ordnance] call ALIVE_fnc_getArtyMagazineType;
// a flare over a night fight is never swapped for a shell
if (_illumOnly && {_mag == "" || {!([_targetPos select 0, _targetPos select 1, 0] inRangeOfArtillery [[_gunLead], _mag])}}) exitWith {
    if (_debug) then {
        ["ALiVE MIL_ARTILLERY - night illumination dropped: %1 has no flare that reaches %2", typeOf _gunLead, _targetPos] call ALiVE_fnc_dump;
    };
    // a gun whose config lists flares but that carries none isn't asked again for half an hour; one whose flare
    // can't reach this spot (too close or too far for it) sits out 5 minutes, as the next fight may be in reach
    [_record, "noFlareUntil", time + ([1800, 300] select (_mag != ""))] call ALiVE_fnc_hashSet;
    [0.1] call _fnc_release;
};
if (_mag == "" && {_ordnance != "HE"}) then {
    if (_debug) then {
        ["ALiVE MIL_ARTILLERY - %1 has no %2 round, firing HE instead", typeOf _gunLead, _ordnance] call ALiVE_fnc_dump;
    };
    _ordnance = "HE";
    _mag = [_gunLead, "HE"] call ALIVE_fnc_getArtyMagazineType;
};
if (_mag == "") then {
    private _types = ((typeOf _gunLead) call ALiVE_fnc_GetArtyRounds) - ["SMOKE", "ILLUM"];
    if (count _types > 0) then {
        _mag = [_gunLead, _types select 0] call ALIVE_fnc_getArtyMagazineType;
    };
};
if (_mag == "") then {
    // ask the live gun what it is holding. The config read is only ever as good
    // as where it looks - every rocket launcher hid from it until it learned to
    // read pylons - and there may be somewhere else it still does not look.
    // Prefer an HE-classified magazine, else take the first offered.
    private _liveMags = getArtilleryAmmo [_gunLead];
    if (count _liveMags > 0) then {
        _mag = _liveMags call _fnc_lethal;
        if (_debug) then {
            ["ALiVE MIL_ARTILLERY - ordnance resolved from the live gun for %1: %2", typeOf _gunLead, _mag] call ALiVE_fnc_dump;
        };
    };
};
if (_mag == "") then {
    // last resort: an artillery piece only carries artillery magazines - take
    // whatever the config lists rather than standing down
    private _cfgMags = (typeOf _gunLead) call ALIVE_fnc_getArtyMagazines;
    if (count _cfgMags > 0) then {
        _mag = _cfgMags call _fnc_lethal;
        if (_debug) then {
            ["ALiVE MIL_ARTILLERY - ordnance unclassifiable for %1, falling back to its first magazine %2", typeOf _gunLead, _mag] call ALiVE_fnc_dump;
        };
    };
};
if (_mag == "") exitWith {
    ["ALiVE MIL_ARTILLERY - fire mission aborted: no usable ordnance found for %1 - battery stood down", typeOf _gunLead] call ALiVE_fnc_dump;
    ["STR_ALIVE_MIL_ARTILLERY_CALL_NOGUNS"] call _fnc_tell;
    [1] call _fnc_release;
};

// a gun can only fire a magazine it is actually holding. Some mods advertise
// compatible magazines a piece never loads - IFA3's BM-13 lists a BM-21 grad
// round in config yet spawns carrying LIB_16Rnd_BM13 - and inRangeOfArtillery
// refuses an unloaded magazine at EVERY range, reading exactly like an
// out-of-range abort. If the config pick is not among the live loadout, swap to
// a carried magazine (preferring HE) so the range check and the shot agree.
private _liveMags = getArtilleryAmmo [_gunLead];
if (count _liveMags > 0 && {!(_mag in _liveMags)}) then {
    if (_debug) then {
        ["ALiVE MIL_ARTILLERY - %1: config named %2 but the gun carries %3 - firing a carried round instead", typeOf _gunLead, _mag, _liveMags] call ALiVE_fnc_dump;
    };
    _mag = _liveMags call _fnc_lethal;
};
if (_mag == "") exitWith {
    ["ALiVE MIL_ARTILLERY - fire mission aborted: %1 holds nothing but smoke and flares - battery stood down", typeOf _gunLead] call ALiVE_fnc_dump;
    ["STR_ALIVE_MIL_ARTILLERY_CALL_NOGUNS"] call _fnc_tell;
    [1] call _fnc_release;
};

// a missile launcher fires no more missiles than it carries, HE first and its cluster missiles once those
// are gone, and is locked against UAV terminals (again: the registry's own lock may not have reached it yet)
if (_missile) then {
    private _carried = [[_gunLead, _guns, [[_ordnance, 1e6], ["CLUSTER", 1e6]]], "setup"] call ALIVE_fnc_missileArtillery;
    private _pick = _carried param [0, ["", 0]];
    if ((_pick select 0) != "" && {(_pick select 0) != _ordnance}) then {
        _ordnance = _pick select 0;
        _mag = [_gunLead, _ordnance] call ALIVE_fnc_getArtyMagazineType;
    };
    _roundsThisMission = _roundsThisMission min (_pick select 1);
    // the ledger holds every missile it carries, HE and cluster alike
    private _all = 0;
    { _all = _all + (_x select 1) } forEach _carried;
    [_record,"rounds", ([_record,"rounds"] call ALiVE_fnc_hashGet) min _all] call ALiVE_fnc_hashSet;
};
if (_missile && {_roundsThisMission <= 0}) exitWith {
    if (_debug) then {
        ["ALiVE MIL_ARTILLERY - fire mission aborted: missile battery %1 (%2) has no missiles left", _entityID, typeOf _gunLead] call ALiVE_fnc_dump;
    };
    ["STR_ALIVE_MIL_ARTILLERY_CALL_NOGUNS"] call _fnc_tell;
    [1] call _fnc_release;
};

// first-activation capability probe: measure the gun's real engagement
// envelope, because no config heuristic predicts it - the RHS Grad turned out
// to be an 8-20km system, nothing like the howitzer defaults. Cached on the
// record so battery picks stop offering it unreachable targets. A missile
// launcher has no artillery computer to ask; its range came from config
// Measured in steps first, then closer until both ends are right to about 50 m. Steps alone called a D-30 ready from
// 1500 m when it can't fire below some 1900, and cut a gun that reaches 15 km short at 12. "envelope" marks a record
// measured this way, as older saves hold one with the steps alone
if (!_missile && {([_record,"envelope",0] call ALiVE_fnc_hashGet) < 2}) then {
    private _probeMags = getArtilleryAmmo [_gunLead];
    private _probeMag = if (_ordnance == "HE") then { _mag } else { _probeMags call { private _i = _this findIf { ["HE", _x] call ALIVE_fnc_isMagazineOfOrdnanceType }; _this param [_i max 0, _mag] } };
    if (_probeMag != "") then {
        private _fnc_reaches = { (_gunLead getPos [_this, 0]) inRangeOfArtillery [[_gunLead], _probeMag] };
        // between a distance it reaches and one it doesn't
        private _fnc_closer = { params ["_in", "_out"]; while { abs (_in - _out) > 50 } do { private _m = (_in + _out) / 2; if (_m call _fnc_reaches) then { _in = _m } else { _out = _m } }; _in };
        private _minR = -1;
        private _maxR = -1;
        private _below = 0;
        private _above = -1;
        {
            if (_x call _fnc_reaches) then {
                if (_minR < 0) then { _minR = _x; };
                _maxR = _x;
                _above = -1;
            } else {
                if (_minR < 0) then { _below = _x };
                if (_maxR > 0 && {_above < 0}) then { _above = _x };
            };
        } forEach [500, 1000, 2000, 4000, 6000, 8000, 12000, 16000, 20000, 24000, 32000, 40000];
        if (_minR > 0) then {
            // the shells are spread round the target, so the nearest target is that much further out
            _minR = ceil (([_minR, _below] call _fnc_closer) + _dispersion);
            if (_above > 0) then { _maxR = floor ([_maxR, _above] call _fnc_closer) };
            // only a SUCCESSFUL sweep pins the flag - a blank sweep (bad
            // probe magazine, terrain blanking the samples) must retry on
            // the next mission or the coarse defaults are frozen forever
            [_record,"probed",true] call ALiVE_fnc_hashSet;
            [_record,"envelope",2] call ALiVE_fnc_hashSet;
            [_record,"minRange", _minR] call ALiVE_fnc_hashSet;
            [_record,"maxRange", _maxR] call ALiVE_fnc_hashSet;
            if (_debug) then {
                ["ALiVE MIL_ARTILLERY - battery %1 envelope probed: %2m to %3m (%4)", _entityID, _minR, _maxR, _probeMag] call ALiVE_fnc_dump;
            };
        };
    };
};

private _aimBase = [_targetPos select 0, _targetPos select 1, 0];

// real range check now a crewed gun exists; refine the coarse default so the
// next battery pick knows this battery's true reach. A missile launcher, which
// the engine never calls in range, is held to its missiles' lock range
if !(if (_missile) then {
        private _d = _gunLead distance2D _aimBase;
        _d >= ([_record,"minRange",0] call ALiVE_fnc_hashGet) && {_d <= ([_record,"maxRange"] call ALiVE_fnc_hashGet)}
    } else { _aimBase inRangeOfArtillery [_guns, _mag] }) exitWith {
    private _dist = _gunLead distance2D _aimBase;
    private _maxRange = [_record,"maxRange"] call ALiVE_fnc_hashGet;
    // only revise unprobed defaults - a measured envelope is authoritative - and only from an HE
    // round: a smoke or flare round a player called has its own, usually shorter, reach
    if (_ordnance == "HE" && {!([_record,"probed",false] call ALiVE_fnc_hashGet)} && {_dist > _maxRange * 0.5}) then {
        // never above what it was: a player's call can ask beyond the commander's own reach
        [_record,"maxRange", (((_dist * 0.9) min _maxRange) max 1500)] call ALiVE_fnc_hashSet;
    };
    if (_debug) then {
        // name the round, and say what the gun is actually carrying. What refused
        // the shot is the engine being asked whether THIS gun can put THIS
        // magazine there - the envelope below is only a record of an earlier
        // measurement, taken with whatever the gun reported carrying, and it
        // takes no part in the decision. A magazine the gun cannot fire is
        // refused at every range, and reads exactly like a range problem unless
        // the round is named: if the round below is not among what it carries,
        // the range is a red herring and the ordnance lookup is the fault.
        ["ALiVE MIL_ARTILLERY - fire mission aborted: %1 will not put %2 on a target %3m away. It is carrying %4. Envelope last measured %5m to %6m",
            typeOf _gunLead, _mag, round _dist,
            getArtilleryAmmo [_gunLead],
            round ([_record,"minRange",300] call ALiVE_fnc_hashGet),
            [_record,"maxRange"] call ALiVE_fnc_hashGet] call ALiVE_fnc_dump;
    };
    ["STR_ALIVE_MIL_ARTILLERY_CALL_RANGE"] call _fnc_tell;
    [0.5] call _fnc_release;
};

// friendly-fire check on the impact area (skipped on a forced debug strike,
// or when the module's danger-close / ignore-friendlies toggle is on)
private _sideObject = [_sideText] call ALIVE_fnc_sideTextToObject;
private _ffRadius = _dispersion + 150;
private _ffBlocked = false;

// a flare harms nobody, and lighting a fight its own side is in is the point of it
if (!_force && !_dangerClose && !_illumOnly) then {
// soldiers, and vehicles only with someone aboard: an empty allied truck parked near the
// target is no reason to hold fire (#1125)
{
    if (!_ffBlocked && {(([_x,"type",""] call ALiVE_fnc_hashGet) == "entity" || {([_x,"type",""] call ALiVE_fnc_hashGet) == "vehicle" && {([_x,"entitiesInCommandOf",[]] call ALiVE_fnc_hashGet) isNotEqualTo [] || {([_x,"entitiesInCargoOf",[]] call ALiVE_fnc_hashGet) isNotEqualTo []}}})}) then {
        private _pSide = [_x,"side",""] call ALiVE_fnc_hashGet;
        if (_pSide isEqualType "" && {_pSide != ""}) then {
            if ([([_pSide] call ALIVE_fnc_sideTextToObject), _sideObject] call BIS_fnc_sideIsFriendly) then {
                if (([_x,"position"] call ALiVE_fnc_hashGet) distance2D _aimBase < _ffRadius) then {
                    _ffBlocked = true;
                };
            };
        };
    };
} forEach (([ALIVE_profileHandler, "profiles"] call ALIVE_fnc_hashGet) select 2);

if (!_ffBlocked) then {
    _ffBlocked = ((allPlayers - entities "HeadlessClient_F") findIf {
        (_x distance2D _aimBase < _ffRadius) && {[side group _x, _sideObject] call BIS_fnc_sideIsFriendly}
    }) > -1;
};
};

if (_ffBlocked) exitWith {
    if (_debug) then {
        ["ALiVE MIL_ARTILLERY - fire mission aborted: friendlies inside the impact area at %1", _aimBase] call ALiVE_fnc_dump;
    };
    ["STR_ALIVE_MIL_ARTILLERY_CALL_FRIENDLIES"] call _fnc_tell;
    [0.5] call _fnc_release;
};

// players about to be shelled get a radio warning from their HQ, and being
// shelled reveals the battery: a destroy-artillery task is raised for the
// victim side (approximate position - counter-battery intel, not psychic)
private _victimPlayers = if (_illumOnly) then { [] } else { (allPlayers - entities "HeadlessClient_F") select {
    (_x distance2D _aimBase < 600) && {!([side group _x, _sideObject] call BIS_fnc_sideIsFriendly)}
} };
if (count _victimPlayers > 0) then {
    private _victimSides = [];
    { _victimSides pushBackUnique (side group _x) } forEach _victimPlayers;

    {
        private _vSide = _x;
        private _vSideText = str _vSide;

        // one warning per side per 10 minutes
        private _lastVar = format ["artyWarnLast_%1", _vSideText];
        if (time - (_logic getVariable [_lastVar, -3600]) > 600) then {
            _logic setVariable [_lastVar, time];
            private _hqClass = switch (_vSide) do { case west: {"BLU"}; case east: {"OPF"}; case resistance: {"IND"}; default {"HQ"} };
            private _hqid = getText (configFile >> "CfgHQIdentities" >> _hqClass >> "name");
            private _message = format [localize "STR_ALIVE_MIL_ARTILLERY_INCOMING", _hqid, mapGridPosition _aimBase];
            private _radioBroadcast = [objNull, _message, "side", _vSide, false, false, false, true, _hqClass];
            [_vSideText, _radioBroadcast] call ALIVE_fnc_radioBroadcastToSide;
        };

        // destroy-artillery task, once per battery per side, via the task system
        if (([_logic,"generateTasks"] call ALIVE_fnc_MilArtillery)
            && {["ALiVE_mil_c2istar"] call ALiVE_fnc_IsModuleAvailable}) then {
            private _taskedVar = format ["artyTasked_%1", _vSideText];
            private _tasked = _logic getVariable [_taskedVar, []];
            if !(_entityID in _tasked) then {
                _tasked pushBack _entityID;
                _logic setVariable [_taskedVar, _tasked];

                // Everyone on the side who is still taking tasks they did not ask for.
                // C2ISTAR leaves the opted-out off the list when it hands a side task
                // round, so this only saves raising one that nobody would receive.
                private _sidePlayers = [];

                if (isServer) then {
                    _sidePlayers = ["getAutoOrderSidePlayers", [_vSideText]] call ALiVE_fnc_playerOrders;
                };

                if (isNil "_sidePlayers" || {!(_sidePlayers isEqualType [])} || {count _sidePlayers < 2}) then {
                    private _everyone = [_vSideText] call ALiVE_fnc_getPlayersDataSource;
                    _sidePlayers = [_everyone select 1, _everyone select 0];
                };
                // attribute the task to a victim of THIS side - with two
                // hostile sides in the impact area the first victim overall
                // may belong to the other one
                private _vFaction = faction (_victimPlayers select ((_victimPlayers findIf { side group _x == _vSide }) max 0));
                private _batFaction = [_record,"faction",""] call ALiVE_fnc_hashGet;
                private _revealPos = ([_entityProfile,"position"] call ALiVE_fnc_hashGet) getPos [50 + random 150, random 360];
                private _requestID = format ["ARTY_%1_%2", _entityID, floor time];
                private _taskData = [_requestID, "ARTY", _vSideText, _vFaction, "DestroyVehicles", "NULL", _revealPos, _sidePlayers, _batFaction, "Y", "Side", +_vehicleIDs];
                // Nobody on the side is taking them, so none is raised.
                if !((_sidePlayers param [0, []]) isEqualTo []) then {
                    private _tEvent = ["TASK_GENERATE", _taskData, "MilArtillery"] call ALIVE_fnc_event;
                    [ALIVE_eventLog, "addEvent", _tEvent] call ALIVE_fnc_eventLog;
                };

                if (_debug) then {
                    ["ALiVE MIL_ARTILLERY - destroy-artillery task raised for %1 against battery %2", _vSideText, _entityID] call ALiVE_fnc_dump;
                };
            };
        };
    } forEach _victimSides;
};

// the battery's own side hears the fire-support call too - players allied
// with the guns get the HQ announcement wherever they are on the map. A mission a player called
// from the tablet is answered to that player's side instead ("Shot", below)
private _friendlyPlayers = if (isNull _caller && {!_illumOnly}) then { (allPlayers - entities "HeadlessClient_F") select {
    [side group _x, _sideObject] call BIS_fnc_sideIsFriendly
} } else { [] };
if (count _friendlyPlayers > 0) then {
    private _friendlySides = [];
    { _friendlySides pushBackUnique (side group _x) } forEach _friendlyPlayers;
    {
        private _fSide = _x;
        private _fSideText = str _fSide;
        private _hqClass = switch (_fSide) do { case west: {"BLU"}; case east: {"OPF"}; case resistance: {"IND"}; default {"HQ"} };
        private _hqid = getText (configFile >> "CfgHQIdentities" >> _hqClass >> "name");
        private _message = format [localize "STR_ALIVE_MIL_ARTILLERY_FIRE_SUPPORT", _hqid, mapGridPosition _aimBase];
        private _radioBroadcast = [objNull, _message, "side", _fSide, false, false, false, true, _hqClass];
        [_fSideText, _radioBroadcast] call ALIVE_fnc_radioBroadcastToSide;
    } forEach _friendlySides;
};

// fired watchdog counters - no fire event within the window means a broken
// battery (wrong mags, engine refusal) and it must not spin on retries
// add the counters where each gun is LOCAL (guns can live on a headless
// client) and publish the count so the server-side watchdog reads it
{
    _x setVariable ["ALiVE_artyMissionFired", 0, true];
    [[_x, _mag], {
        params ["_gun", "_missionMag"];
        // a smoke or illumination mission a player called counts its own rounds: they are not
        // lethal ordnance, so the test below would read the volley as never fired
        _gun setVariable ["ALiVE_artyMissionMag", _missionMag];
        // count only artillery ordnance - a battery defending itself with its
        // machine gun must not satisfy the volley watchdog (or feed the enemy
        // counter-battery watch a volley that never flew). Classify by the
        // fired AMMO's simulation family: shells/rockets/missiles count,
        // bullets and countermeasure smoke do not. Judging the round that
        // actually flew needs no config read at all, so nothing can hide
        private _eh = _gun addEventHandler ["Fired", {
            params ["_unit","","","","_ammo","_magazine"];
            // #876 - flares excluded: the night illumination pre-shot must not
            // satisfy the volley watchdog - only lethal ordnance proves the
            // volley flew. Vanilla flares usually fail the tests below anyway;
            // this guards mod illum ammo parented under its HE shell tree.
            if ((_ammo isKindOf ["ShellBase", configFile >> "CfgAmmo"]
                || {_ammo isKindOf ["RocketBase", configFile >> "CfgAmmo"]}
                || {_ammo isKindOf ["MissileBase", configFile >> "CfgAmmo"]})
                && {!(_ammo isKindOf ["FlareCore", configFile >> "CfgAmmo"])}
                || {_magazine == (_unit getVariable ["ALiVE_artyMissionMag", ""])}) then {
                _unit setVariable ["ALiVE_artyMissionFired", (_unit getVariable ["ALiVE_artyMissionFired", 0]) + 1, true];
            };
        }];
        _gun setVariable ["ALiVE_artyMissionFiredEH", _eh];
    }] remoteExec ["call", _x];
} forEach _guns;

private _fnc_firedCount = {
    private _n = 0;
    { _n = _n + (_x getVariable ["ALiVE_artyMissionFired", 0]) } forEach _guns;
    _n
};

private _volleyStart = time;

// The 3CB M270 ignores the engine's artillery orders: its rocket launcher is off the turret the AI aims, so the
// crew never fires. Its rounds are launched from it by script instead, with the drag-free launch for the
// distance, which is how the engine's own artillery flies (within 5 m at 3 km and 50 m at 6 km).
// The weapon holding the mission's round on a gun, and where it points: a gun whose AI is aiming turns it.
private _fnc_aim = {
    params ["_gun"];
    // every turret's weapons: weapons on a vehicle lists only the driver's, and a gun sits on a turret.
    // [] when no weapon is found to take the round, which reads as can't tell, not as stuck
    private _dir = [];
    {
        private _turret = _x;
        { if (_dir isEqualTo [] && {_mag in compatibleMagazines _x}) then { _dir = _gun weaponDirection _x } } forEach (_gun weaponsTurret _turret);
    } forEach ([[-1]] + allTurrets [_gun, false]);
    _dir
};
// Whether a gun may have its rounds launched by script: standing, crewed at the gun, holding the round, the
// target on land and in its reach as the engine reckons it, and a round the engine flies as a shell or a
// submunition carrier (a script-made one keeps to the worked-out launch), not a rocket or missile.
private _fnc_canScript = {
    params ["_gun"];
    private _ammo = getText (configFile >> "CfgMagazines" >> _mag >> "ammo");
    alive _gun
    && {alive (gunner _gun) || {alive (effectiveCommander _gun)}}
    && {(magazinesAllTurrets _gun) findIf { (_x select 0) == _mag && {(_x select 2) > 0} } > -1}
    && {!surfaceIsWater _aimBase}
    && {_aimBase inRangeOfArtillery [[_gun], _mag]}
    && {_ammo != ""}
    && {(toLower getText (configFile >> "CfgAmmo" >> _ammo >> "simulation")) in ["shotshell", "shotsubmunitions"]}
};
// [gun, aim point, rounds]; returns the rounds launched. Each one counts on the gun's fired watchdog, as an
// aimed round does through its Fired handler.
private _fnc_scriptFire = {
    params ["_gun", "_aim", "_rounds"];
    private _ammo = getText (configFile >> "CfgMagazines" >> _mag >> "ammo");
    private _shooter = [gunner _gun, effectiveCommander _gun] select (!alive (gunner _gun));
    // the rounds the gun holds, counted once here: a gun on a headless client reports its magazines to the
    // server late, so a fresh read each round could launch more than it carries
    private _held = 0;
    { if ((_x select 0) == _mag) then { _held = _held + (_x select 2) } } forEach (magazinesAllTurrets _gun);
    private _launched = 0;
    for "_i" from 1 to (_rounds min _held) do {
        if (!alive _gun) exitWith {};
        // the engine adds its own spread to an aimed round; a launched one gets the same, at least 50 m
        private _at = _aim getPos [random (_dispersion max 50), random 360];
        private _from = (getPosASL _gun) vectorAdd [0, 0, 4];
        private _d = _from distance2D _at;
        private _dh = (getTerrainHeightASL _at) - (_from select 2);
        // the lower of 45 and 60 degrees that clears the climb to the target
        private _sol = [];
        { private _den = 2 * ((cos _x) ^ 2) * (_d * (tan _x) - _dh); if (_den > 0 && {_sol isEqualTo []}) then { _sol = [_x, sqrt (9.80665 * _d * _d / _den)] } } forEach [45, 60];
        if (_sol isEqualTo []) exitWith {};
        _sol params ["_a", "_v"];
        private _bearing = _from getDir _at;
        private _dir = [(sin _bearing) * (cos _a), (cos _bearing) * (cos _a), sin _a];
        private _round = createVehicle [_ammo, ASLToAGL _from, [], 0, "CAN_COLLIDE"];
        _round setPosASL _from;
        _round setVectorDirAndUp [_dir, [0, 0, 1]];
        _round setVelocity (_dir vectorMultiply _v);
        // the gun and its gunner fired it, for kills, friendly fire and anything that asks who shot
        _round setShotParents [_gun, _shooter];
        // one round off the gun's magazine, read and set where the gun is local (it can be a headless client)
        [[_gun, _mag], {
            params ["_gun", "_mag"];
            private _in = (magazinesAllTurrets _gun) select { (_x select 0) == _mag && {(_x select 2) > 0} };
            if (_in isNotEqualTo []) then {
                (_in select 0) params ["", "_path", "_count"];
                _gun setMagazineTurretAmmo [_mag, _count - 1, _path];
            };
        }] remoteExec ["call", _gun];
        _gun setVariable ["ALiVE_artyMissionFired", (_gun getVariable ["ALiVE_artyMissionFired", 0]) + 1, true];
        _launched = _launched + 1;
        sleep 1.5;
    };
    _launched
};
// [guns, rounds]: the rounds shared out over those guns that may launch by script; returns [launched, guns used]
private _fnc_scriptVolley = {
    params ["_from", "_rounds"];
    private _holders = _from select { [_x] call _fnc_canScript };
    if (_holders isEqualTo []) exitWith { [0, 0] };
    private _each = ceil (_rounds / count _holders);
    private _left = _rounds;
    private _total = 0;
    {
        if (_left <= 0) exitWith {};
        private _n = [_x, _aimBase, _each min _left] call _fnc_scriptFire;
        _left = _left - _n;
        _total = _total + _n;
    } forEach _holders;
    [_total, count _holders]
};
// a gun type that needed it once is launched by script at once on later missions, gun by gun, so a mixed
// battery still gives its other guns the AI's orders; Combat Support learns the same
ALiVE_artyScriptFireClasses = missionNamespace getVariable ["ALiVE_artyScriptFireClasses", []];
private _scriptGuns = _guns select { (typeOf _x) in ALiVE_artyScriptFireClasses };
private _scriptFirst = _gunLead in _scriptGuns;

// #876 - when it's properly dark, put one illumination round dead-centre on the
// target ahead of everything else, so the ranging round and HE volley that
// follow land under the flare. sunOrMoon < 0.3 = genuinely dark (skips dusk/dawn
// twilight, where a flare adds little). Fire and forget: a gun with no illum
// magazine, or one out of flare range, just proceeds exactly as in daylight.
// This runs only on the real-fire path (a player is near), so a flare is always
// seen; virtual missions never reach this file.
private _sunOrMoon = sunOrMoon;
private _illumMag = if (_sunOrMoon < 0.3 && {_ordnance != "ILLUM"} && {!_scriptFirst} && {!_missile}) then {
    [_gunLead, "ILLUM"] call ALIVE_fnc_getArtyMagazineType
} else { "" };
// illum magazines have their own (usually shorter) firing solution - if the
// flare cannot reach the target the engine silently refuses the order, so skip
// the shot and its delay rather than pay 20s for nothing
if (_illumMag != "" && {!(_aimBase inRangeOfArtillery [[_gunLead], _illumMag])}) then {
    if (_debug) then {
        ["ALiVE MIL_ARTILLERY - illumination skipped: target outside %1's envelope for %2", typeOf _gunLead, _illumMag] call ALiVE_fnc_dump;
    };
    _illumMag = "";
};
if (_illumMag != "") then {
    [_gunLead, [_aimBase, _illumMag, 1]] remoteExec ["doArtilleryFire", _gunLead];
    if (_debug) then {
        ["ALiVE MIL_ARTILLERY - illumination round ordered: %1 firing %2 at %3 (sunOrMoon %4)", typeOf _gunLead, _illumMag, _aimBase, _sunOrMoon] call ALiVE_fnc_dump;
    };
    // let the flare leave the tube before the same gun takes its next order -
    // a fresh doArtilleryFire overrides one still being laid
    sleep 20;
};

// a flare over a night fight: one round from the lead gun, then done. No ranging round, volley or settle,
// one round off the ledger, and the gun is marked so the shell watch doesn't hand the battery to the
// enemy's counter-battery for a flare
if (_illumOnly) exitWith {
    _gunLead setVariable ["ALiVE_artyIllumOnly", true, true];
    call _fnc_board;
    [_gunLead, [_aimBase, _mag, 1]] remoteExec ["doArtilleryFire", _gunLead];
    private _illumDeadline = time + 60;
    waitUntil { sleep 3; ((call _fnc_firedCount) > 0) || {time > _illumDeadline} };
    private _illumFired = call _fnc_firedCount;
    sleep 5;
    _gunLead setVariable ["ALiVE_artyIllumOnly", nil, true];
    {
        [_x, {
            private _eh = _this getVariable ["ALiVE_artyMissionFiredEH", -1];
            if (_eh >= 0) then { _this removeEventHandler ["Fired", _eh]; };
            _this setVariable ["ALiVE_artyMissionFiredEH", nil];
            _this setVariable ["ALiVE_artyMissionMag", nil];
        }] remoteExec ["call", _x];
    } forEach _guns;
    if (_illumFired > 0) then {
        [_record,"rounds", (([_record,"rounds"] call ALiVE_fnc_hashGet) - 1) max 0] call ALiVE_fnc_hashSet;
    } else {
        [_record, "noFlareUntil", time + 1800] call ALiVE_fnc_hashSet;
    };
    if (_debug) then {
        ["ALiVE MIL_ARTILLERY - night illumination: battery %1 fired %2 flare(s) at %3", _entityID, _illumFired, _aimBase] call ALiVE_fnc_dump;
    };
    [0.15] call _fnc_release;
};

private _aimAtOrder = [];
if (_missile) then {
    // no ranging round: every round is a missile, one after another from the launchers in turn, run where the
    // lead launcher is local (it sleeps, so it is spawned there). Its end is published on the lead launcher with
    // the last missile's flight time; cleared first, so an earlier mission's answer isn't read as this one's
    _gunLead setVariable ["ALiVE_artyMissileDone", nil, true];
    [[[_guns, _mag, _aimBase, _dispersion, _roundsThisMission, 2], _gunLead], {
        _this spawn {
            params ["_fireArgs", "_lead"];
            private _r = [_fireArgs, "fire"] call ALIVE_fnc_missileArtillery;
            if (isNil "_r") then { _r = [0, 0] };
            _lead setVariable ["ALiVE_artyMissileDone", _r, true];
        };
    }] remoteExec ["call", _gunLead];
    if (_debug) then {
        ["ALiVE MIL_ARTILLERY - missiles ordered: %1 launcher(s), %2 %3 at %4, dispersion %5m", count _guns, _roundsThisMission, _mag, _aimBase, _dispersion] call ALiVE_fnc_dump;
    };
    ["STR_ALIVE_MIL_ARTILLERY_CALL_SHOT"] call _fnc_tell;
} else {
// ranging round next - it doubles as the audible warning at the target end
private _rangingAim = _aimBase getPos [random _dispersion, random 360];
if (_scriptFirst && {[_gunLead] call _fnc_canScript}) then {
    [_gunLead, _rangingAim, 1] call _fnc_scriptFire;
} else {
    [_gunLead, [_rangingAim, _mag, 1]] remoteExec ["doArtilleryFire", _gunLead];
};

if (_debug) then {
    ["ALiVE MIL_ARTILLERY - ranging round ordered: %1 firing %2 at %3", typeOf _gunLead, _mag, _rangingAim] call ALiVE_fnc_dump;
};
["STR_ALIVE_MIL_ARTILLERY_CALL_SHOT"] call _fnc_tell;
call _fnc_board;

sleep 25;

// main volley - every gun, per-round aim offset via the mission dispersion
call _fnc_board;
private _roundsPerGun = 1 max ceil (_roundsThisMission / count _guns);
{
    private _volleyAim = _aimBase getPos [random _dispersion, random 360];
    [_x, [_volleyAim, _mag, _roundsPerGun]] remoteExec ["doArtilleryFire", _x];
} forEach (_guns - _scriptGuns);
if (_scriptGuns isNotEqualTo []) then {
    [_scriptGuns, _roundsPerGun * count _scriptGuns] call _fnc_scriptVolley;
};
// where each gun's weapon points just after the orders, to tell a gun whose AI is aiming from one that is stuck
_aimAtOrder = _guns apply { [_x] call _fnc_aim };

if (_debug) then {
    ["ALiVE MIL_ARTILLERY - volley ordered: %1 gun(s), %2 round(s) each, dispersion %3m", count _guns, _roundsPerGun, _dispersion] call ALiVE_fnc_dump;
};
};

// a missile can take up to 5 minutes to leave: a launcher changing missile type reloads for about 3
private _missileDone = { _missile && {isNull _gunLead || {!isNil { _gunLead getVariable "ALiVE_artyMissileDone" }}} };
_deadline = time + ([90, 330] select _missile);
waitUntil {
    sleep 5;
    ((call _fnc_firedCount) > 0) || {time > _deadline} || _missileDone
};

private _fired = call _fnc_firedCount;
// Nothing left the guns on the AI's orders: the rounds are launched by script from the guns whose weapon never
// moved (a gun that is turning is slow, not stuck, and would fire twice), and their types are remembered when
// every gun that could have fired was stuck. Counted before the launch, which can empty a gun.
if (_fired == 0 && {_scriptGuns isEqualTo []} && {!_missile}) then {
    private _eligible = _guns select { [_x] call _fnc_canScript };
    private _stuck = _eligible select {
        private _now = [_x] call _fnc_aim;
        private _then = _aimAtOrder select (_guns find _x);
        _now isNotEqualTo [] && {_then isNotEqualTo []} && {(_now vectorDistance _then) < 0.01}
    };
    ([_stuck, _roundsThisMission + 1] call _fnc_scriptVolley) params ["_launched", "_used"];
    if (_launched > 0 && {count _stuck == count _eligible}) then {
        { ALiVE_artyScriptFireClasses pushBackUnique (typeOf _x) } forEach _stuck;
        ["ALiVE MIL_ARTILLERY - %1 ignored the artillery order, so its rounds were launched by script, and will be from now on", typeOf _gunLead] call ALiVE_fnc_dump;
    };
    _fired = call _fnc_firedCount;
};

// counter-battery self-verification: if the shell watch missed THIS volley
// (wrong event name or params, per-client locality, guns local to a headless
// client), record the volley ourselves so AI-vs-AI detection never depends on
// the engine event. Weight is the volley size - the watch counts per shell
if (_fired > 0 && {!isNil "ALIVE_artyShellEvents"}) then {
    private _events = ALIVE_artyShellEvents;
    if ((_events findIf { (_x select 0) in _vehicleIDs && {(_x select 3) > _volleyStart} }) == -1) then {
        // IN-PLACE mutation only - see the watch installer in the monitor
        // a missile mission has no ranging round
        private _shells = _roundsThisMission + ([1, 0] select _missile);
        _events pushBack [_vehicleIDs param [0, ""], getPosATL _gunLead, toUpper str _sideObject, time, _shells, time];
        while {count _events > 30} do { _events deleteAt 0; };
        if (_debug) then {
            ["ALiVE MIL_ARTILLERY - counter-battery: fallback fire event recorded for battery %1 (%2 shell(s))", _entityID, _shells] call ALiVE_fnc_dump;
        };
    };
};

if (_fired == 0) then {
    ["ALiVE MIL_ARTILLERY - battery %1 (%2) took a fire order but never fired - stood down for a full cooldown", _entityID, typeOf _gunLead] call ALiVE_fnc_dump;
    ["STR_ALIVE_MIL_ARTILLERY_CALL_NOGUNS"] call _fnc_tell;
} else {
    // dwell so the rounds land and the AI settles before anything despawns,
    // then re-read the true total (the waitUntil above exits on the FIRST
    // round, so _fired would otherwise report 1 for the whole volley)
    if (_missile) then {
        // the missiles leave one at a time, each allowed 5 minutes to go, and the last is still flying when
        // the launchers are done: both ends stay spawned until it has landed
        private _start = time;
        waitUntil { sleep 5; call _missileDone || {time > _start + 300 * _roundsThisMission + 60} };
        private _eta = if (isNull _gunLead) then { 0 } else { (_gunLead getVariable ["ALiVE_artyMissileDone", [0, 0]]) param [1, 0] };
        sleep ((_eta max 30) + 10);
    } else {
        sleep 90;
    };
    _fired = call _fnc_firedCount;
    ["STR_ALIVE_MIL_ARTILLERY_CALL_COMPLETE"] call _fnc_tell;
};

{
    [_x, {
        private _eh = _this getVariable ["ALiVE_artyMissionFiredEH", -1];
        if (_eh >= 0) then { _this removeEventHandler ["Fired", _eh]; };
        _this setVariable ["ALiVE_artyMissionFiredEH", nil];
        _this setVariable ["ALiVE_artyMissionMag", nil];
    }] remoteExec ["call", _x];
} forEach _guns;

// logical ammunition ledger - the long-term cadence cap. A missile battery's ledger was capped at the missiles
// it carries, so only the missiles that left come off it
[_record,"rounds", (([_record,"rounds"] call ALiVE_fnc_hashGet) - ([_roundsThisMission + 1, _fired min _roundsThisMission] select _missile)) max 0] call ALiVE_fnc_hashSet;
if (_missile && {!isNull _gunLead}) then { _gunLead setVariable ["ALiVE_artyMissileDone", nil, true] };

if (_debug) then {
    ["ALiVE MIL_ARTILLERY - fire mission complete: battery %1 fired %2 round(s), %3 left in the ledger", _entityID, _fired, [_record,"rounds"] call ALiVE_fnc_hashGet] call ALiVE_fnc_dump;
};

[1] call _fnc_release;
