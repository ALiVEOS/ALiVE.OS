// NEO_fnc_casScriptedAttack
// ------------------------------------------------------------------
// Scripted Close Air Support delivery. Extracted from cas.fsm state __9
// (the old embedded-string spawn body). A fixed-wing gun run can't slew its
// airframe-axis gun onto the point (lockCameraTo won't move a fixed forward
// gun), so instead of puppet-flying the aircraft (which fought the flight
// model - froze the plane, dropped gear, missed) the plane gun case now flies
// a NORMAL AI pass (flyInHeight + doMove, no velocity/orientation writes),
// still fires the real gun for tracers/audio, and delivers guaranteed damage
// by simulating the weapon's own ordnance detonating on the aim point once
// per inbound pass. Guided (laser/IR) and heli-gun deliveries are unchanged.
//
// Spawned by the FSM:
//   _attackRunHandle = [...] spawn NEO_fnc_casScriptedAttack;
// so the FSM completion contract `scriptDone _attackRunHandle` still holds.
//
// Params: [_veh,_callsign,_ammoCount,_grp,_ROE,_oldPos,_restoreAmmo,_weapon,_posCas,_radiusCas,_task]
// Returns: nothing
//
// Author: Neo, Tupolov, Jman
// ------------------------------------------------------------------

private ["_veh","_callsign","_ammoCount","_grp","_ROE","_oldPos","_restoreAmmo","_weapon","_posCas","_radiusCas","_task","_groundAttack","_dummy","_laze","_lazeGrp","_lasedObj","_playerLaze","_casGuideEH","_guideMethod","_aceLaserUuid","_parents","_isBomb","_canLock","_guided","_bareGroundGun","_sleep","_turret","_unit","_muzzle","_firemode","_target","_isPlane","_casStart","_nextMove","_aimPos","_aimASL","_movePos","_dir","_toTgt","_noseOn","_ammoClass","_struckThisLeg","_runBearing","_legToFar","_legStart","_sideCas","_sideTxt","_enemySides","_friendlySides","_enemiesNear","_rtbNeeded","_rtbReason","_passCount","_killableNear","_usableWeapons","_setupWeapon","_retargetForWeapon","_mySortie","_myTask","_isPlaneW","_floorOn","_floorH","_pullUp","_floorUse"];

_veh         = _this select 0;
_callsign    = _this select 1;
_ammoCount   = _this select 2;
_grp         = _this select 3;
_ROE         = _this select 4;
_oldPos      = _this select 5;
_restoreAmmo = _this select 6;
_weapon      = _this select 7;
_posCas      = _this select 8;
_radiusCas   = _this select 9;
_task        = _this select 10;

// nothing to fly if the asset is already gone - still lets scriptDone fire cleanly
if (isNull _veh) exitWith {};

// ---- a gunship with tested side guns (ALiVE_gunshipTypes) does not make runs at the target: its guns fire out of the side, and the run-in
// flew it into the ground. It circles the marked area with ALiVE_fnc_gunshipStation, its gunners firing, until no
// enemy has been left there for 20 s, it has had 5 min there, its guns are empty, or it has to go home. ----
private _gunship = [_veh] call NEO_fnc_casSideGuns;
if (_gunship isNotEqualTo []) exitWith {
    private _mine = [_veh getVariable ["NEO_casSortieId", 0], _veh getVariable ["NEO_radioCurrentTask", []]];
    private _fnc_mine = {
        params ["_v", "_order"];
        // an order waiting to be taken up ends this one at once: the guns ask here before every shot
        isNil { _v getVariable "NEO_radioCasNewTask" } && {!(_v getVariable ["NEO_radioCasUnitBreakOff", false])}
        && {[_v getVariable ["NEO_casSortieId", 0], _v getVariable ["NEO_radioCurrentTask", []]] isEqualTo _order}
    };
    private _area = _radiusCas max (_gunship select 2);
    // the gunners aim and fire; the pilot goes after nothing
    { _x enableAI "TARGET"; _x enableAI "AUTOTARGET" } forEach ((crew _veh) - [driver _veh]);
    _grp setBehaviour "COMBAT";
    _grp enableAttack false;
    // the pick as it was ordered: a named gun fires alone, "AUTO" (Pilot's choice) names none and leaves every gun to the crew
    private _height = ((_mine select 1) param [3, 0]) max (_gunship select 0);
    private _pick = (_mine select 1) param [4, ""];
    [_veh, _posCas, _fnc_mine, _height, _radiusCas max (_gunship select 1), true, _mine, _pick, _radiusCas] call ALiVE_fnc_gunshipStation;

    private _end = time + 900; // with the way in; 5 min from when it gets there
    private _there = -1;
    private _clearSince = -1;
    private _home = "";
    // fixed side guns (fifth value) are the pilot's, and "weapons" does not name those
    private _fixed = if ((_gunship param [4, 0]) > 0) then {
        (_veh weaponsTurret [-1]) select { (toLower getText (configFile >> "CfgAmmo" >> getText (configFile >> "CfgMagazines" >> ((compatibleMagazines _x) param [0, ""]) >> "ammo") >> "simulation")) isEqualTo "shotbullet" }
    } else { [] };
    waitUntil {
        sleep 3;
        if (alive _veh) then {
            private _foes = (_posCas nearEntities [["Man", "Car", "Tank", "StaticWeapon", "Ship"], _area]) findIf {
                alive _x && {!captive _x} && {!(_x isKindOf "Animal")} && {((side _grp) getFriend (side _x)) < 0.6} && {_x isKindOf "Man" || {(crew _x) findIf { alive _x } > -1}}
            };
            if (_there < 0 && {(((getPosATL _veh) select 2) min ((getPosASL _veh) select 2)) > 300} && {(_veh distance2D _posCas) < ((_radiusCas max (_gunship select 1)) + 800)}) then { _there = time; _end = time + 300 };
            if (_foes > -1) then { _clearSince = -1 } else { if (_clearSince < 0) then { _clearSince = time } };
            _home = switch (true) do {
                case ((([_veh] call NEO_fnc_casUsableWeapons) + _fixed) findIf { ([_veh, _x] call NEO_fnc_casWeaponAmmo) > 0 } == -1): { "AMMO" };
                case ((fuel _veh) < 0.2): { "FUEL" };
                case ((damage _veh) > 0.5): { "DAMAGE" };
                default { "" };
            };
        };
        !alive _veh || {_home != ""} || {time > _end} || {_clearSince >= 0 && {time - _clearSince > 20}}
            || {_veh getVariable ["NEO_radioCasUnitBreakOff", false]} || {!([_veh, _mine] call _fnc_mine)}
    };
    if (!isNil "ALiVE_sup_combatsupport_debug" && {ALiVE_sup_combatsupport_debug}) then {
        private _why = switch (true) do {
            case (!alive _veh): { "aircraft lost" };
            case (!([_veh, _mine] call _fnc_mine)): { "another order" };
            case (_home != ""): { _home };
            case (_clearSince >= 0 && {time - _clearSince > 20}): { "area clear" };
            case (time > _end): { "5 minutes up" };
            default { "told to break off" };
        };
        ["CAS-GUNSHIP: %1 attack over, %2 s over the target: %3", _callsign, [round (time - _there), -1] select (_there < 0), _why] call ALiVE_fnc_dump;
    };
    // lost, or given another order: that order owns the aircraft now
    if (!alive _veh || {!([_veh, _mine] call _fnc_mine)}) exitWith {};
    if (_home == "AMMO") then {
        [[_veh, ["STR_ALIVE_CS_MSG_43", _callsign], "side"], "NEO_fnc_messageBroadcast", true, false] spawn BIS_fnc_MP;
    } else {
        [[_veh, ["STR_ALIVE_CS_MSG_44", _callsign], "side"], "NEO_fnc_messageBroadcast", true, false] spawn BIS_fnc_MP;
    };
    if (_home != "") then {
        // home, as for any other CAS aircraft at the end of its attack
        _veh setVariable ["ALIVE_resupply_needsService", true, true];
        _veh setVariable ["NEO_radioCasNewTask", ["RTB", _veh getVariable ["ALIVE_CombatSupport_Base", _oldPos], 0, 0, "", "", objNull], true];
        if (!isNil "ALiVE_sup_combatsupport_debug" && {ALiVE_sup_combatsupport_debug}) then { ["CAS-RTB: %1 gunship reason=%2 fuel=%3 damage=%4", _callsign, _home, fuel _veh, damage _veh] call ALiVE_fnc_dump };
    };
};

_groundAttack = _task == "ATTACK GROUND";
_dummy   = objNull;
_laze    = objNull;
_lazeGrp = grpNull;
_casGuideEH = -1;   // Fired EH id for scripted projectile guidance; the guided setup overwrites it, gun path keeps -1
_guideMethod  = "VANILLA";   // tiered guided delivery: ACE | VANILLA (real laser) -> scripted watchdog fallback
_aceLaserUuid = "";          // handle from ace_laser_fnc_laserOn, for laserOff in cleanup ("" = none)

// ---- sortie token: the FSM Attack link bumps NEO_casSortieId once per sortie.
// If it changes under us, a newer scripted attack now owns this aircraft and we
// retire on the next loop pass (see the while gate + the stale-aware cleanup). ----
_mySortie = _veh getVariable ["NEO_casSortieId", 0];
// the task this delivery was spawned for. The FSM writes NEO_radioCurrentTask on EVERY
// task consumption (every New_Task link, not just ATTACK), so if it changes under us the
// player has re-tasked this aircraft - RTB / SAD / LOITER / a fresh attack - and we retire
// quietly on the next pass instead of fighting the new order. The sortie token still covers
// an identical attack-to-attack re-task (same task array) that this compare would miss.
_myTask = _veh getVariable ["NEO_radioCurrentTask", []];

// the weapons the pilot may fire this sortie - the SAME shared filter the picker
// used, so a switch can never land on a weapon the list hid.
_usableWeapons = [_veh] call NEO_fnc_casUsableWeapons;

// ---- per-weapon setup: run once at the start and re-run on every mid-attack
// weapon switch, so the tuned per-family delivery (guided tiering, cadence,
// turret/muzzle, simulated on-target ordnance) always matches the weapon that is
// actually firing. SCOPE RULE: anything the delivery loop reads back MUST be set
// here by BARE assignment - a params/private inside this call-block would declare
// block-locals that shadow the outer vars and the loop would fire an empty muzzle. ----
_setupWeapon = {
    // guided munitions need a laser/IR designation, guns and unguided fire down the
    // run. Detection is by launcher-base NAME token because mods do not share a clean
    // class tree (RHS rhs_weap_gbu12 has no BombLauncher parent, isBomb=false,
    // canLock=0 - its base is "weapon_LGBLauncherBase" + a "Bomb_04.." parent).
    _parents = [ (configFile >> "CfgWeapons" >> _weapon),true] call BIS_fnc_returnParents;
    _isBomb  = getText (configFile >> "CfgWeapons" >> _weapon >> "cursorAim") == "bomb";
    _canLock = getNumber (configFile >> "CfgWeapons" >> _weapon >> "canLock");
    private _pu = _parents apply { toUpper _x };
    _guided = (_pu findIf { ((_x find "MISSILE") >= 0) || {(_x find "BOMB") >= 0} || {(_x find "LGB") >= 0} } > -1)
              || {_isBomb} || {_canLock > 1};
    _bareGroundGun = _groundAttack && !_guided;
    // the run-height floor holds for bombs and guided missiles from a plane; gun and rocket runs stay low
    _floorOn = _isPlaneW && {_guided} && {!("RocketPods" in _parents)};
    // a plain (unguided) bomb is dropped from no higher than 2,000 ft (610 m): above that the AI often will not
    // release it, and it falls where it is dropped. Guided bombs and missiles steer themselves, so they keep the
    // full chosen height, up to 5,000 ft (Jman, 17 Dec)
    private _bAm = configFile >> "CfgAmmo" >> getText (configFile >> "CfgMagazines" >> ((getArray (configFile >> "CfgWeapons" >> _weapon >> "magazines")) param [0, ""]) >> "ammo");
    _floorUse = if ((configName _bAm) isKindOf ["BombCore", configFile >> "CfgAmmo"]
        && {(getNumber (_bAm >> "irLock")) + (getNumber (_bAm >> "laserLock")) + (getNumber (_bAm >> "manualControl")) == 0}
        && {!isClass (_bAm >> "Components" >> "SensorsManagerComponent")}) then { _floorH min 610 } else { _floorH };

    // fire cadence per weapon family (governs the guided + heli branches; the plane
    // gun uses its own small frame step)
    if ("RocketPods" in _parents) then {
        _sleep = 3;
    } else {
        if ("MissileLauncher" in _parents) then {
            _sleep = 12;
        } else {
            if ("MGunCore" in _parents) then {
                _sleep = 0.3;
            } else {
                _sleep = 0.5;
            };
        };
    };

    // resolve the turret holding the chosen weapon and the unit that pulls its
    // trigger (single-seat CAS plane: the pilot/driver)
    _turret = [];
    {
        if (_weapon in (_veh weaponsTurret _x)) exitWith { _turret = _x; };
    } forEach ([[]] + allTurrets [_veh, true]);
    _unit = _veh turretUnit _turret;
    if (isNull _unit) then { _unit = driver _veh; };
    // BARE assignment (NOT params, which would privatise _muzzle/_firemode to this
    // block and leave the outer ones empty - every gun/heli forceWeaponFire would miss)
    private _ws = weaponState [_veh, _turret, _weapon];
    _muzzle   = _ws param [1, ""];
    _firemode = _ws param [2, ""];
    if (_muzzle isEqualTo "") then { _muzzle = _weapon; };
    if (_firemode isEqualTo "") then {
        private _modes = getArray (configFile >> "CfgWeapons" >> _weapon >> _muzzle >> "modes");
        if (_modes isEqualTo []) then { _modes = getArray (configFile >> "CfgWeapons" >> _weapon >> "modes"); };
        _firemode = _modes param [0, "this"];
        if (_firemode isEqualTo "this") then { _firemode = _muzzle; };
    };

    // resolve the chosen weapon own shell/rocket ammo for the simulated on-target
    // ordnance (plane gun pass). Guns often declare magazines per-muzzle, so fall back
    // to the muzzle when the weapon root has none. A kinetic-only shell (indirectHit 0)
    // is swapped for a known HE cannon shell so the simulated impact always craters.
    _ammoClass = "";
    private _cvMags = getArray (configFile >> "CfgWeapons" >> _weapon >> "magazines");
    if (_cvMags isEqualTo []) then { _cvMags = getArray (configFile >> "CfgWeapons" >> _weapon >> _muzzle >> "magazines"); };
    _ammoClass = getText (configFile >> "CfgMagazines" >> (_cvMags param [0, ""]) >> "ammo");
    if (_ammoClass isEqualTo "" || {getNumber (configFile >> "CfgAmmo" >> _ammoClass >> "indirectHit") <= 0}) then {
        _ammoClass = "G_20mm_HE";
    };

    // tiered guided delivery: ACE (SALH seeker) / SELF (lockable IR) / STEER (ACE, no
    // seeker) / VANILLA (engine laser). Only meaningful for a guided weapon.
    if (_guided) then {
        if (_canLock > 0) then {
            _guideMethod = "SELF";
        } else {
            private _aceLoaded = isClass (configFile >> "CfgPatches" >> "ace_laser");
            private _aceSeeker = "SALH" in (getArray (configFile >> "CfgAmmo" >> _ammoClass >> "ace_missileguidance" >> "seekerTypes"));
            _guideMethod = "VANILLA";
            if (_aceLoaded) then { _guideMethod = if (_aceSeeker) then {"ACE"} else {"STEER"}; };
        };
        _veh setVariable ["NEO_casGuideMethod", _guideMethod];
        if (!isNil "ALiVE_sup_combatsupport_debug" && {ALiVE_sup_combatsupport_debug}) then { ["CAS-GUIDE: weapon=%1 ammo=%2 canLock=%3 method=%4", _weapon, _ammoClass, _canLock, _guideMethod] call ALiVE_fnc_dump; };
    };

    _veh selectWeapon _weapon;
};

// ---- re-aim after a weapon switch: the valid target set, the auto-lase hand-off
// and any live designation all depend on the weapon family. ----
_retargetForWeapon = {
    // the shared steer target belongs to the OLD weapon guidance - a stale value here
    // would let the Fired EH hijack the new weapon unguided rounds onto the last lased
    // target. The guided per-pass branch re-arms it; the EH is inert on objNull.
    _veh setVariable ["NEO_casGuideTgt", objNull];
    // an ACE designation lit for the previous bomb must not keep burning on a target
    // we no longer service (other friendly SALH ordnance would home on it).
    if (_aceLaserUuid != "" && {!isNil "ace_laser_fnc_laserOff"}) then {
        [_aceLaserUuid] call ace_laser_fnc_laserOff;
        _aceLaserUuid = "";
    };
    if (_groundAttack) then {
        // hand the standing laser to a guided weapon, or aim the gun at the bare point;
        // reset the once-per-vehicle throttle so the new weapon re-engages
        _lasedObj = objNull;
        _veh setVariable ["NEO_casLastFired", objNull];
        _target = if (_guided) then { _laze } else { objNull };
    } else {
        // attack run: target class list + auto-lase are weapon-driven - re-pick with the
        // same widen-once fallback the death-of-target re-pick uses
        if (!isNull _target && {_target getVariable ["NEO_radioAutoLase", false]}) then { deleteVehicle _target; };
        _target = [_veh, _posCas, _radiusCas, _weapon] call NEO_fnc_pickCasTarget;
        if (isNull _target) then {
            // widen once for THIS pick only - do not compound _radiusCas across switches
            _target = [_veh, _posCas, _radiusCas * 2, _weapon] call NEO_fnc_pickCasTarget;
        };
    };
};

// The height the player chose for the attack (150, 250 or 500 m for a plane) is the lowest a plane drops
// to on a bomb or guided missile run. The AI dives on whatever it is told to target, and flyInHeight
// alone does not hold a jet up in that dive (it ran in as low as 7 m and flew into the ground), so the
// floor is kept by pulling up: targeting off, climb, nose ahead, then back on the run once above it.
_isPlaneW = _veh isKindOf "Plane";
_floorOn  = false;
_floorH   = (_myTask param [3, 0]) max 0;
_pullUp   = false;
// on a gun or rocket run a plane slower than this stops firing and climbs: firing slows an A-164 by about 7 km/h a second, more
// than its engine makes up, and it used to sink into the ground
private _slow = 1.3 * getNumber (configFile >> "CfgVehicles" >> typeOf _veh >> "stallSpeed");
private _nextLook = 0;    // when to look at the ground ahead again, on a gun or rocket run
private _rise = 0;        // how far it rises there
_floorUse = _floorH;
call _setupWeapon;

// target setup
if (_groundAttack) then {
    // Create the laser designation for EVERY ground attack (not just a guided first
    // pick), so a gun-first sortie that later switches to a bomb already has a live
    // designator. The Fired EH steers a released bomb/missile onto NEO_casGuideTgt and
    // is INERT while that is objNull (only the guided per-pass branch arms it). The old
    // random +/-15m attach offset made bombs land long, so it is [0,0,1] with no jitter.
    _lazeGrp = createGroup SideLogic;
    _dummy = _lazeGrp createUnit ["Logic", _posCas, [], 0, "NONE"];

    private _lazor = "LaserTargetE";
    if (side _grp getFriend WEST > 0.6) then {_lazor = "LaserTargetW"};

    _laze = _lazor createVehicle _posCas;
    _laze attachTo [_dummy,[0, 0, 1]];
    _dummy setPos _posCas;

    _grp reveal _laze;

    _veh setVariable ["NEO_casGuideTgt", objNull];
    _veh setVariable ["NEO_casLastFired", objNull];
    _casGuideEH = _veh addEventHandler ["Fired", {
        params ["_shooter", "", "", "", "", "", "_proj"];
        private _t = _shooter getVariable ["NEO_casGuideTgt", objNull];
        // Catch the released round by ORDNANCE TYPE (the Fired EH reports a pylon/muzzle
        // weapon name for aircraft bombs, so a name match was unreliable). SubmunitionBase
        // covers cluster/DAGR-style rounds.
        private _isOrd = !isNull _proj && {(_proj isKindOf "BombCore") || {_proj isKindOf "MissileBase"} || {_proj isKindOf "RocketBase"} || {_proj isKindOf "SubmunitionBase"}};
        if (!_isOrd || {isNull _t}) exitWith {};
        // STEER the REAL round onto the target: it flies from the jet, decelerating on
        // final approach so it converges in ~2s, oriented along its path so it does not
        // tumble. On arrival (<12m) bin it + set off a real bomb ON the target + a sure kill.
        [_proj, _t] spawn {
            params ["_p", "_t"];
            // the first bomb of an attack can come off its rack with no speed. Steered like that, its position stops being a number
            // and it fills the log with errors. One that isn't moving within a second is left alone, and the jet makes another pass
            private _by = time + 1;
            waitUntil { sleep 0.02; isNull _p || {!alive _p} || {vectorMagnitude (velocity _p) > 1} || {time > _by} };
            if (isNull _p || {vectorMagnitude (velocity _p) <= 1}) exitWith {};
            while { !isNull _p && {alive _p} && {!isNull _t} && {alive _t} } do {
                private _to = ((getPosASL _t) vectorAdd [0, 0, 0.5]) vectorDiff (getPosASL _p);
                private _dist = vectorMagnitude _to;
                if (_dist < 12) exitWith {
                    deleteVehicle _p;
                    "Bomb_04_F" createVehicle (getPosATL _t);
                    _t setDamage 1;
                    if (!isNil "ALiVE_sup_combatsupport_debug" && {ALiVE_sup_combatsupport_debug}) then { ["CAS-GUIDE: STEER hit on %1", _t] call ALiVE_fnc_dump; };
                };
                private _dir = vectorNormalized _to;
                private _spd = ((_dist * 1.5) min 180) max 45;
                _p setVelocity (_dir vectorMultiply _spd);
                _p setVectorDirAndUp [_dir, [0, 0, 1]];
                sleep 0.02;
            };
        };
    }];

    _lasedObj = objNull;
    _target = if (_guided) then { _laze } else { objNull };
    if (_guided) then {
        if (!isNil "ALiVE_sup_combatsupport_debug" && {ALiVE_sup_combatsupport_debug}) then { ["Telling %1 (%2) to designate and strike area at %3 (radius %4) with %5",_veh,_callsign,_posCas,_radiusCas,_weapon] call ALiVE_fnc_dump; };
    } else {
        if (!isNil "ALiVE_sup_combatsupport_debug" && {ALiVE_sup_combatsupport_debug}) then { ["Telling %1 (%2) to saturate area at %3 (radius %4) with %5 (scripted gun run)",_veh,_callsign,_posCas,_radiusCas,_weapon] call ALiVE_fnc_dump; };
    };
} else {
    _target = [_veh, _posCas, _radiusCas,_weapon] call NEO_fnc_pickCasTarget;

    if (!isNil "ALiVE_sup_combatsupport_debug" && {ALiVE_sup_combatsupport_debug}) then { ["Telling %1 to target %2 (%3 %4)",_veh,_target, _posCas,_radiusCas] call ALiVE_fnc_dump; };
};

_isPlane  = _veh isKindOf "Plane";
_casStart = time;
_nextMove = 0;
_struckThisLeg = false;   // guaranteed strike fires once per inbound racetrack leg; re-armed on each leg flip
_runBearing    = -1;      // fixed attack axis (compass bearing plane->target), set on the first plane pass
_legToFar      = true;    // which racetrack end the jet is currently running toward
_legStart      = -1;      // time the current leg began; drives the per-leg flip timeout (set on first plane pass)

// ---- persist-until-clear + RTB state (seeded before the loop; the per-pass scan updates it) ----
_sideCas    = side _grp;                                   // CAS side (the laser pick already reads side _grp)
_sideTxt    = [_sideCas] call ALiVE_fnc_sideToSideText;    // "WEST"/"EAST"/"GUER" for getNearProfiles
_enemySides = ["EAST","WEST","GUER"] - [_sideTxt];
// friendly MILITARY sides for the empty-vehicle allegiance test. CIVILIAN is deliberately never in this
// set, so an enemy-used empty CIVILIAN-faction vehicle sitting in the marked area still counts as a target.
_friendlySides = [WEST,EAST,RESISTANCE] select { _x == _sideCas || {(_sideCas getFriend _x) >= 0.6} };
_enemiesNear = 1;
// The area the per-pass scan clears is the one the player set on the tablet (250 to 1000 m), not a
// fixed 150 m: enemies inside the drawn ring but further out were neither attacked nor counted, so
// the attack ended with them still there. Taken once here, because an attack run doubles
// _radiusCas below whenever it has to widen a target search.
private _scanRadius = _radiusCas;
_killableNear = 1;   // real (killable) objects only - drives loop completion; profiles are advisory       // seed > 0 so the first pass always runs; the scan then reflects the true count
_playerLaze  = objNull;   // a player's own manual laser designation in the area - takes priority when present
_rtbNeeded   = false;
_rtbReason   = "";
_passCount   = 0;

// Keep attack-running the marked area while LIVE enemies remain within the player's radius (crewed
// units/vehicles, virtualised enemy profiles, empty hostile vehicles, and empty civilian ones within
// 150m of the mark), breaking off to RTB on low fuel,
// damage, or winchester. Hard time + pass backstops guarantee the loop can never run away.
// Hold the group at BLUE for the whole scripted delivery: fireAtTarget / forceWeaponFire
// bypass ROE so the scripted shots still fire, but the now fully-loaded rack cannot be
// rippled autonomously at the lased target (belt-and-braces with the FSM disableAi leash).
_grp setCombatMode "BLUE";

// alive _veh leads (lazy braces on the rest) so a wreck GC'd mid-sleep never runs a
// getVariable/ammo on objNull. The sortie token AND the current-task latch both retire a
// superseded delivery; the loop also switches through the whole usable set before winchester.
while {
    alive _veh
    && {(_usableWeapons findIf { ([_veh, _x] call NEO_fnc_casWeaponAmmo) > 0 }) > -1}
    && {(_veh getVariable ["NEO_casSortieId", 0]) == _mySortie}
    && {(_veh getVariable ["NEO_radioCurrentTask", []]) isEqualTo _myTask}
    && {!(_veh getVariable ["NEO_radioCasUnitBreakOff", false])}
    && {if (_groundAttack) then {_killableNear > 0 || {!isNull _playerLaze}} else {alive _target}}
    && {!_rtbNeeded}
    && {_passCount < 1000}
    && {(time - _casStart) < 300}
} do {
    _passCount = _passCount + 1;

    // A gunner killed mid-attack takes the weapons on his seat with him: they come off
    // the list here, so the attack moves to what is left, or the gate ends it and the
    // aircraft heads home, instead of holding a gun nobody can fire until the timeout.
    _usableWeapons = [_veh] call NEO_fnc_casUsableWeapons;

    // current weapon empty (or its gunner gone) but the jet is not dry: switch to the next usable loaded
    // weapon (same priority as AUTO), re-run the per-family setup + re-aim, and keep
    // attacking. A specific pick no longer forces an early winchester. The while gate
    // only let this pass run because something is still loaded, so a pick always lands.
    if (([_veh, _weapon] call NEO_fnc_casWeaponAmmo) <= 0 || {!(_weapon in _usableWeapons)}) then {
        private _next = [_veh, _usableWeapons] call NEO_fnc_casNextWeapon;
        if (_next != "" && {_next != _weapon}) then {
            [[_veh, ["STR_ALIVE_CS_MSG_42", _callsign, [configFile >> "CfgWeapons" >> _weapon] call bis_fnc_displayName, [configFile >> "CfgWeapons" >> _next] call bis_fnc_displayName], "side"],"NEO_fnc_messageBroadcast",true,false] spawn BIS_fnc_MP;
            _weapon = _next;
            call _setupWeapon;
            call _retargetForWeapon;
            if (!isNil "ALiVE_sup_combatsupport_debug" && {ALiVE_sup_combatsupport_debug}) then { ["CAS-SWITCH: %1 now on %2 (guided %3 method %4)", _callsign, _weapon, _guided, _guideMethod] call ALiVE_fnc_dump; };
        };
    };

    // ---- per-pass enemy scan (once per pass): crewed enemies + virtualised enemy profiles +
    //      empty hostile vehicles within the player's radius of the marker. Drives persist-until-clear + strike aim. ----
    private _nearUnits = _posCas nearEntities [["Man","Car","Tank"], _scanRadius];
    // Allied sides are spared as they are for empty vehicles: across the player's ring a friendly
    // unit of another side (GUER beside a WEST jet, say) is far more likely than within 150 m.
    private _crewedEnemies = _nearUnits select { alive _x && {side _x != civilian} && {!((side _x) in _friendlySides)} && {_x != _veh} };

    private _enemyProfiles = [_posCas, _scanRadius, [_enemySides, "entity"], true] call ALIVE_fnc_getNearProfiles;
    _enemyProfiles = _enemyProfiles select {
        ((_x select 2 select 3) != "CIV") && {(_x select 2 select 3) != "CIVILIAN"}
    };

    // empty vehicles: with no crew their `side` reads CIVILIAN, so resolve allegiance from the config
    // faction. Include unless it resolves to a FRIENDLY military side - friendly empties are spared, while
    // hostile-military AND enemy-used civilian empties both count (CIVILIAN is never a friendly-military side).
    // A civilian empty only counts within 150 m of the mark, the old scan radius: across the player's
    // ring it would be every parked car in town, and the jet kept strafing them after the enemy was dead.
    private _emptyVeh = (_posCas nearEntities [["Car","Tank"], _scanRadius]) select {
        (crew _x isEqualTo []) && {alive _x} && {damage _x < 1} && {_x != _veh} &&
        {
            private _vehSide = (faction _x) call ALiVE_fnc_factionSide;
            !(_vehSide in _friendlySides) && {_vehSide != civilian || {(_x distance2D _posCas) <= 150}}
        }
    };

    // player manual designation: a friendly laser in the area (not our own) beats auto-detection - the
    // player lases to choose the target, stops lasing to hand control back to the automatic scan.
    // nearestObjects (not nearEntities) so laser-target objects are found reliably; accept allied sides
    // (e.g. an independent JTAC lasing for a BLUFOR jet).
    _playerLaze = objNull;
    // a manual lase is an explicit order - honour it well beyond the marker circle (the slider radius can
    // be as tight as 250m and the player's target may sit outside it), capped so a stray laser across the
    // map can't hijack the engagement
    private _laseR = (_radiusCas * 1.5) max 1500;
    private _pRaw = nearestObjects [_posCas, ["LaserTargetBase"], _laseR];
    // match friendly lasers by CLASS convention (LaserTargetW = west-friendly, LaserTargetE = east), the
    // same rule the codebase uses when CREATING them - `side` on a laser object is unreliable (a WEST
    // player's LaserTargetW reports side EAST, which is what blinded the earlier side-based filter)
    private _ownLaserClass = if (_sideCas getFriend WEST > 0.6) then {"LaserTargetW"} else {"LaserTargetE"};
    private _pLazes = _pRaw select {
        _x != _laze && {_x isKindOf _ownLaserClass} && {isNull attachedTo _x}
    };
    // second route: ask each friendly player directly what they are lasing (engine laserTarget command) -
    // robust when the laser object's side reads oddly or the object hunt misses it
    if (_pLazes isEqualTo []) then {
        {
            private _lt = laserTarget _x;
            if (!isNull _lt && {_lt distance2D _posCas <= _laseR} && {!(_lt isEqualTo _laze)}) exitWith { _pLazes = [_lt]; };
        } forEach (allPlayers select { (side _x) == _sideCas || {(_sideCas getFriend (side _x)) >= 0.6} });
    };
    if !(_pLazes isEqualTo []) then { _playerLaze = _pLazes select 0; };

    private _enemyList = _crewedEnemies + _emptyVeh;
    _enemiesNear  = (count _crewedEnemies) + (count _enemyProfiles) + (count _emptyVeh);
    _killableNear = (count _crewedEnemies) + (count _emptyVeh);   // spawned objects the sim strike can actually kill

    // ---- RTB-on-low-resources: flag it here; the while gate (!_rtbNeeded) then breaks the loop cleanly
    //      so cleanup / loiter hand-off / completion contract below still run. ammo==0 exits via its gate. ----
    if (!_rtbNeeded && {(fuel _veh) < 0.2 || {(damage _veh) > 0.5}}) then {
        if ((fuel _veh) < 0.2) then { _rtbReason = "FUEL"; } else { _rtbReason = "DAMAGE"; };
        _rtbNeeded = true;
    };

    if (_guided) then {
        // GUIDED - aim onto the NEAREST live enemy VEHICLE each pass. HOW depends on the seeker:
        //   - lockable missiles (canLock>0, e.g. the IR AGM-65 Maverick) are fired at the VEHICLE itself so
        //     the missile's own seeker locks it directly;
        //   - laser bombs (canLock==0, e.g. GBU-12) can't be locked, so they're fired at a LASER attached to
        //     the vehicle at [0,0,4] (no jitter - the old +/-15m offset is what made the bomb land long).
        // This mirrors fn_pickCasTarget's split (the proven ATTACK RUN path). The laser rides the vehicle
        // either way, so a laser-guided missile also has a valid designation. Re-targets as vehicles die.
        if (_groundAttack) then {
            // the player's own laser designation beats the automatic nearest-vehicle pick: the released
            // round is steered onto the LASER (the player's chosen point) for as long as they hold the lase
            private _laseTargets = if (!isNull _playerLaze) then { [_playerLaze] } else {
                private _lt = _enemyList select { _x isKindOf "Car" || {_x isKindOf "Tank"} };
                if (_lt isEqualTo []) then { _lt = _enemyList; };
                _lt
            };
            if !(_laseTargets isEqualTo []) then {
                private _byDist = _laseTargets apply { [_x distance2D _posCas, _x] };
                _byDist sort true;
                private _pick = (_byDist select 0) select 1;
                if (_pick != _lasedObj) then {
                    if (!isNull _laze) then { _laze attachTo [_pick, [0, 0, 4]]; };
                    // ACE tier: (re)emit an ACE laser designation on the new target with the aircraft's laser
                    // code so an ACE SALH seeker homes on it. laserOff the previous designation first.
                    if (_guideMethod == "ACE") then {
                        if (_aceLaserUuid != "") then { [_aceLaserUuid] call ace_laser_fnc_laserOff; };
                        private _code = if (!isNil "ace_laser_fnc_getLaserCode") then { _veh call ace_laser_fnc_getLaserCode } else { 1111 };
                        _aceLaserUuid = [_pick, _veh, [[0, 0, 2], ""], 1550, _code, 1] call ace_laser_fnc_laserOn;
                    };
                    _target = if (_canLock > 0) then { _pick } else { _laze };
                    _lasedObj = _pick;
                    _veh setVariable ["NEO_casGuideTgt", _pick];   // watchdog / (any) guidance target
                };
            };
        };

        // Run in over the lased target at bombing altitude before releasing. A loitering / banking jet
        // force-fired via fireAtTarget drops the bomb ballistic and it lands long (the observed ~10m-long
        // misses - four GBUs all long as a group = no guidance, poor release, not a laser-position error).
        // Commanding a straight run PAST the target (a point 2.5km beyond it, re-aimed each cadence) makes
        // the jet overfly with its nose tracking the target, so the LGB releases with a valid solution and
        // guides onto the laser; recomputing the bearing each pass racetracks it back over for the next bomb.
        // ATTACK GROUND only - ATTACK RUN keeps the FSM's own approach.
        // the height floor: below it and still descending, break the dive off and climb straight ahead
        if (_floorOn && {_floorUse > 0}) then {
            private _agl = ((getPosASL _veh) select 2) - (0 max (getTerrainHeightASL (getPosATL _veh)));
            if (!_pullUp && {_agl < _floorUse} && {((velocity _veh) select 2) < 0}) then {
                _pullUp = true;
                _veh doTarget objNull;
                _veh doWatch objNull;
                _veh flyInHeight (_floorUse + 100);
                _veh doMove (_veh getPos [2000, getDir _veh]);
                _nextMove = time + 6;
                if (!isNil "ALiVE_sup_combatsupport_debug" && {ALiVE_sup_combatsupport_debug}) then { ["CAS-FLOOR: %1 pulled up at %2 m (floor %3 m, %4)", _callsign, round _agl, _floorUse, _weapon] call ALiVE_fnc_dump; };
            };
            if (_pullUp && {_agl > (_floorUse + 50)}) then { _pullUp = false; _nextMove = 0; };
        };

        if (_groundAttack && {!_pullUp} && {!isNull _lasedObj} && {alive _lasedObj} && {time > _nextMove}) then {
            private _brg = _veh getDir _lasedObj;
            _veh flyInHeight (300 max _floorUse);
            _veh doMove (_lasedObj getPos [2500, _brg]);
            _nextMove = time + 6;
        };

        if (!_pullUp) then {
            _veh doWatch _target;
            _veh doTarget _target;
        };
        // fire ONCE per vehicle for ATTACK GROUND - the scripted detonation (Fired EH) kills it within ~2s,
        // before the next pass, so the loop drops it from the scan and moves to the next target instead of
        // dumping the whole rack at one vehicle. ATTACK RUN fires each pass (its target is a fresh live pick).
        if (alive _target) then {
            if (_groundAttack) then {
                if (!isNull _lasedObj && {_lasedObj != (_veh getVariable ["NEO_casLastFired", objNull])}) then {
                    _veh fireAtTarget [_target, _weapon];
                    _veh setVariable ["NEO_casLastFired", _lasedObj];
                    // Per-shot watchdog: if this vehicle is still alive after the round's flight time, the shot
                    // missed (or the round wasn't caught). First miss -> RE-ARM the once-per-vehicle throttle so
                    // the aircraft comes around and ATTACKS AGAIN (it used to circle forever, never re-firing).
                    // Second miss -> guaranteed scripted kill so the engagement always completes.
                    [_lasedObj, _veh] spawn {
                        params ["_t", "_veh"];
                        private _end = time + 16;
                        waitUntil { sleep 0.5; isNull _t || {!alive _t} || {time > _end} };
                        if (isNull _t || {!alive _t}) exitWith {};
                        private _tries = _t getVariable ["NEO_casShotsAt", 1];
                        if (_tries < 2) then {
                            _t setVariable ["NEO_casShotsAt", _tries + 1];
                            if (!isNull _veh) then { _veh setVariable ["NEO_casLastFired", objNull]; };
                            if (!isNil "ALiVE_sup_combatsupport_debug" && {ALiVE_sup_combatsupport_debug}) then { ["CAS-GUIDE: REATTACK %1 (round missed, pass %2)", _t, _tries + 1] call ALiVE_fnc_dump; };
                        } else {
                            "Bomb_04_F" createVehicle (getPosATL _t);
                            _t setDamage 1;
                            if (!isNil "ALiVE_sup_combatsupport_debug" && {ALiVE_sup_combatsupport_debug}) then { ["CAS-GUIDE: WATCHDOG killed %1 (2 rounds missed)", _t] call ALiVE_fnc_dump; };
                        };
                    };
                };
            } else {
                _veh fireAtTarget [_target, _weapon];
            };
        };
        if (_sleep > 0.5) then { _veh doWatch objNull; };

        sleep _sleep;
    } else {
        // GUN / UNGUIDED - resolve this pass's aim point (a player's laser overrides the random area aim)
        if (_bareGroundGun) then {
            _aimPos  = if (!isNull _playerLaze) then { getPosATL _playerLaze } else { _posCas getPos [random _radiusCas, random 360] };
            _aimASL  = AGLToASL [_aimPos select 0, _aimPos select 1, 0];
            _movePos = if (!isNull _playerLaze) then { getPosATL _playerLaze } else { _posCas };
        } else {
            _aimASL  = getPosASL _target;
            _movePos = getPosATL _target;
        };

        if (_isPlane) then {
            // ---- PLANE GUN: normal AI pass + real fire + simulated on-target ordnance (Path B) ----
            // No puppeting. The AI flies the pass itself (flyInHeight + doMove). The real gun still
            // fires (tracers/audio) on a loose nose-on gate; the guaranteed damage is delivered by
            // weapon-appropriate ordnance detonated on the aim point, once per inbound pass.

            // where the simulated ordnance lands: the commanded point for ATTACK GROUND, the live
            // enemy for ATTACK RUN. Gun walks a short line through it; rockets scatter around it.
            private _strikeCtr = _posCas;
            if (!_bareGroundGun && {!isNull _target}) then {
                _strikeCtr = getPosATL _target;
            } else {
                // bareGroundGun: a player's laser designates the strike point outright; otherwise walk the
                // GUARANTEED-DAMAGE ordnance over the NEAREST detected live enemy so kills accrue and the
                // area clears pass by pass. Fall back to the bare marker when no real object remains.
                if (!isNull _playerLaze) then {
                    _strikeCtr = getPosATL _playerLaze;
                } else {
                    if (count _enemyList > 0) then {
                        private _byDist = _enemyList apply { [_veh distance _x, _x] };
                        _byDist sort true;
                        _strikeCtr = getPosATL ((_byDist select 0) select 1);
                    };
                };
            };
            // ---- RACETRACK ATTACK RUN ----
            // A fixed-wing AI given doMove to the marker just loiters it high and tight (an orbit),
            // rarely closing on the target - so the gun barely fires. Instead drive a racetrack:
            // command a move point WELL BEYOND the strike centre along a fixed attack axis so the jet
            // commits to a straight low run-in, overflies, then flips to the reciprocal end and runs
            // back. Genuine low diving gun runs with wide turns at each end, not a high tight loiter.
            private _runDist   = 1500;   // how far past the target the run-in / run-out ends sit
            private _runHeight = 70;     // low run-in altitude (120 read as "too high" in testing)

            // fix the attack axis on the first pass (bearing plane->target at engagement start), then
            // recompute the two racetrack ends from the CURRENT strike centre each pass so a moving /
            // retargeted enemy stays on the run line without the jet weaving.
            if (_runBearing < 0) then { _runBearing = _veh getDir _strikeCtr; };
            private _pFar  = _strikeCtr getPos [_runDist, _runBearing];
            private _pNear = _strikeCtr getPos [_runDist, _runBearing + 180];

            private _slantToPoint = _veh distance2D _strikeCtr;

            // leg flip on GEOMETRY ALONE (never on whether the strike armed): commit the racetrack turn
            // when the jet reaches the commanded run-out end, or a per-leg timeout elapses. Decoupling the
            // turn from _struckThisLeg is essential - if a single inbound pass misses the 700m strike gate
            // (wide jet turn / off-axis alignment), the jet must STILL turn around and re-arm, else it
            // loiters one end forever (the exact orbit-and-stop failure this redesign exists to kill).
            // _struckThisLeg gates only the once-per-leg ordnance below, never the turn.
            private _dest = _pNear;
            if (_legToFar) then { _dest = _pFar; };

            if (_legStart < 0) then { _legStart = time; };
            if ((_veh distance2D _dest < 500) || {(time - _legStart) > 45}) then {
                _legToFar = !_legToFar;
                _struckThisLeg = false;
                _legStart = time;
                _dest = _pNear;
                if (_legToFar) then { _dest = _pFar; };
            };

            // The AI follows the ground beneath it and starts to climb too late where it rises: a Neophron flew into a hill at
            // 570 km/h in the turn past its target. Once a second the run goes up by as much as the ground ahead does, 1,500 m
            // out and 60 degrees to either side, so a turn is covered too.
            if (time > _nextLook) then {
                _nextLook = time + 1;
                private _here = (getTerrainHeightASL (getPosATL _veh)) max 0;
                private _track = (velocity _veh select 0) atan2 (velocity _veh select 1);
                _rise = 0;
                {
                    private _to = _track + _x;
                    { _rise = _rise max ((getTerrainHeightASL (_veh getPos [_x, _to])) - _here) } forEach [300, 600, 900, 1200, 1500];
                } forEach [-60, -30, 0, 30, 60];
                _veh flyInHeight (([_runHeight, 200] select _pullUp) + _rise);
            };

            // re-issue the low run-in on a slow cadence
            if (time > _nextMove) then {
                _veh doMove _dest;
                _nextMove = time + 4;
            };

            // real gun fire for tracers/audio. The gun is FIXED to the airframe axis (lockCameraTo can't
            // slew it) so it fires straight ahead. A fixed gun on a level pass points ABOVE a ground target
            // (depression angle), so dot>0.95 (within 18 deg) almost never triggers = no visible tracers.
            // dot>0.8 (within ~37 deg) fires the strafing burst across the run-in - tracers walk toward the
            // target instead of the earlier off-to-the-side spray at 0.3. (The sim strike below does the kill.)
            private _aimCtrASL = AGLToASL [_strikeCtr select 0, _strikeCtr select 1, 0];
            _dir    = _veh weaponDirection _weapon;
            _toTgt  = vectorNormalized (_aimCtrASL vectorDiff (getPosASL _veh));
            _noseOn = (_dir vectorDotProduct _toTgt) > 0.8;

            _veh lockCameraTo [_aimCtrASL, _turret, false];
            // low and sinking, or slow: off the trigger and up until it has height and speed again
            private _agl = ((getPosASL _veh) select 2) - (0 max (getTerrainHeightASL (getPosATL _veh)));
            private _kmh = 3.6 * vectorMagnitude (velocity _veh);
            if (!_pullUp && {(_agl < 45 && {((velocity _veh) select 2) < -3}) || {_kmh < _slow}}) then {
                _pullUp = true;
                _veh flyInHeight (200 + _rise);
                if (!isNil "ALiVE_sup_combatsupport_debug" && {ALiVE_sup_combatsupport_debug}) then { ["CAS-GUNRUN: %1 stopped firing to climb at %2 m, %3 km/h (slowest allowed %4)", _callsign, round _agl, round _kmh, round _slow] call ALiVE_fnc_dump };
            };
            if (_pullUp && {_agl > 60} && {_kmh > _slow * 1.15}) then { _pullUp = false; _nextMove = 0; _nextLook = 0; };
            if (!_pullUp && {_noseOn} && {(getPosASL _veh) distance _aimCtrASL < 2000}) then {
                _veh setWeaponReloadingTime [_unit, _muzzle, 0];
                _unit forceWeaponFire [_muzzle, _firemode];
            };

            // GUARANTEED DAMAGE: applied ONCE per inbound leg (each leg flies THROUGH the target, so the
            // gate below trips every run and the area clears reliably - the old proximity+closing gate
            // starved on the loiter). The KILL is deterministic: spawning the gun's own round and letting
            // it "detonate" does NOT damage anything - most ammo classes (incl. kinetic gun AP rounds like
            // PGU-14) do not explode from a bare createVehicle. ALiVE's own IED code notes only R_60mm_HE /
            // Bomb_03/04_F reliably do. So we setDamage the detected objects directly (as ALiVE's IED/CSAR
            // tasks do) and use R_60mm_HE purely for the visible impacts.
            private _simImpacts = 0;
            if (!_struckThisLeg && {_slantToPoint < 700}) then {
                // deterministic kill on the real objects near the strike centre: infantry drop to a
                // strafing pass; vehicles brew up over ~2 runs (so it reads as being worn down, not
                // instantly gibbed). Virtual profiles aren't real objects, so _enemyList (crewed + empty
                // vehicles) is the set we can actually damage - matching _killableNear that drives the loop.
                {
                    if (_x distance2D _strikeCtr < 30) then {
                        if (_x isKindOf "Man") then {
                            _x setDamage 1;
                        } else {
                            _x setDamage ((damage _x) + 0.6);
                        };
                    };
                } forEach _enemyList;

                // visible walking impacts through the strike centre along the run-in axis. R_60mm_HE is
                // confirmed (ALiVE IED in-game test) to explode on createVehicle, unlike the gun's round.
                for "_i" from 0 to 4 do {
                    private _along = ((_i - 2) * 12);
                    private _ip = _strikeCtr getPos [_along, _runBearing];
                    "R_60mm_HE" createVehicle [_ip select 0, _ip select 1, 0];
                    _simImpacts = _simImpacts + 1;
                };
                _struckThisLeg = true;
            };

            sleep _sleep;
        } else {
            // ---- HELI GUN: AI orbit-aim (unchanged) - a heli can hover/orbit-aim ----
            // re-issue the run-in on a slow cadence, gate fire on nose-on
            if (time > _nextMove) then { _veh doMove _movePos; _nextMove = time + 5; };

            _dir    = _veh weaponDirection _weapon;
            _toTgt  = vectorNormalized (_aimASL vectorDiff (getPosASL _veh));
            _noseOn = (_dir vectorDotProduct _toTgt) > 0.85;

            _veh lockCameraTo [_aimASL, _turret, false];
            if (_noseOn) then {
                _veh setWeaponReloadingTime [_unit, _muzzle, 0];
                _unit forceWeaponFire [_muzzle, _firemode];
            };


            sleep _sleep;
        };
    };

    // ATTACK RUN - if the tracked target died, pick another (widen the search once).
    // Sits outside the guided/gun branch so it applies to both delivery types.
    if (!_groundAttack && {!alive _target}) then {
        _target = [_veh, _posCas, _radiusCas,_weapon] call NEO_fnc_pickCasTarget;
        if (isNull _target) then {
            _radiusCas = 2 * _radiusCas;
            _target = [_veh, _posCas, _radiusCas,_weapon] call NEO_fnc_pickCasTarget;
        };
        if (!isNull _target && {!isNil "ALiVE_sup_combatsupport_debug" && {ALiVE_sup_combatsupport_debug}}) then { ["Telling %1 to target %2 (%3 %4)",_veh,_target, _posCas,_radiusCas] call ALiVE_fnc_dump; };
    };
};

// ---- cleanup (always runs on any loop exit) ----
// a newer sortie may have superseded us (the FSM Attack link bumped the token and
// spawned a fresh delivery on this same aircraft). If so, retire QUIETLY: tear down
// only OUR own listeners/objects and touch nothing shared - no ammo restore, no
// movement, no message, no RTB - so we cannot clobber the sortie now in control.
// null vehicle (shot down + wreck GC'd mid-sleep) counts as superseded/dry, so the shared
// teardown is skipped and no getVariable/ammo runs on objNull. Also stale if the sortie
// token OR the current task changed under us (any re-task).
private _stale = isNull _veh
    || {(_veh getVariable ["NEO_casSortieId", 0]) != _mySortie}
    || {!((_veh getVariable ["NEO_radioCurrentTask", []]) isEqualTo _myTask)};
// genuinely dry = every USABLE weapon is empty (a specific pick running out is a switch)
private _winchester = isNull _veh || {(_usableWeapons findIf { ([_veh, _x] call NEO_fnc_casWeaponAmmo) > 0 }) == -1};

// per-instance teardown (our own laser/dummy/EH/ACE handle - safe even when stale; a
// superseding sortie created its OWN objects and holds a different Fired EH id)
if (!isNull _laze)  then {deleteVehicle _laze};
if (!isNull _dummy) then {deleteVehicle _dummy};
if (!isNull _lazeGrp) then {deleteGroup _lazeGrp};
if (_casGuideEH >= 0 && {!isNull _veh}) then { _veh removeEventHandler ["Fired", _casGuideEH]; };
if (_aceLaserUuid != "" && {!isNil "ace_laser_fnc_laserOff"}) then { [_aceLaserUuid] call ace_laser_fnc_laserOff; };
// run-mode auto-lased bomb target (fn_pickCasTarget) is tagged - clear it, but ONLY while we
// still own the sortie: a superseded pickCasTarget can have returned the NEW sortie's laser.
if (!_stale && {!isNull _target} && {_target getVariable ["NEO_radioAutoLase", false]}) then {deleteVehicle _target};

if (!_stale) then {
    // shared guidance state is ours to clear only while we still own the aircraft
    if (!isNull _veh) then { _veh setVariable ["NEO_casGuideTgt", objNull]; _veh setVariable ["NEO_casLastFired", objNull]; };

    [_veh,_oldPos] call ALiVE_fnc_doMoveRemote;
    // move the loiter point to here
    [_grp,0] setWaypointPosition [_oldPos,0];

    if (alive _veh) then {
        if (_winchester) then {
            [[_veh,["STR_ALIVE_CS_MSG_43",_callsign],"side"],"NEO_fnc_messageBroadcast",true,false] spawn BIS_fnc_MP;
        } else {
            if (_groundAttack) then {
                [[_veh, ["STR_ALIVE_CS_MSG_44",_callsign], "side"],"NEO_fnc_messageBroadcast",true,false] spawn BIS_fnc_MP;
            } else {
                if( isNull _target) then {
                    sleep 8;
                    [[_veh,["STR_ALIVE_CS_MSG_45",_callsign],"side"],"NEO_fnc_messageBroadcast",true,false] spawn BIS_fnc_MP;
                } else {
                    [[_veh, ["STR_ALIVE_CS_MSG_46",_callsign], "side"],"NEO_fnc_messageBroadcast",true,false] spawn BIS_fnc_MP;
                };
            };
        };

        // restore weapons: prepare only zeroed the never-usable stores, so this gives
        // back countermeasures/etc - spent usable ammo correctly stays spent for the
        // resupply watchdog.
        if(_restoreAmmo) then {
            _restoreAmmo = false;
            [_veh,_ammoCount] call NEO_fnc_reenableWeapons;
        };

        _veh doWatch objNull;
        _veh forceSpeed -1;
        _grp setCombatMode "BLUE";
        _grp setBehaviour "CARELESS";
        _grp setSpeedMode "FULL";
        _grp enableAttack false;
    };

    // ---- RTB hand-off (winchester / low fuel / damage): overrides the loiter hand-off above ----
    // a dry usable set breaks the loop via its own gate without a reason set - attribute it here.
    if ((_rtbReason isEqualTo "") && {alive _veh} && {_winchester}) then { _rtbReason = "AMMO"; };
    if (!(_rtbReason isEqualTo "") && {alive _veh}) then {
        // breadcrumb for the resupply watchdog (it self-scans fuel/damage/ammo each cycle
        // and services this asset once it is parked, per the queued rearm-land cycle).
        _veh setVariable ["ALIVE_resupply_needsService", true, true];

        // route the airframe home: the FSM New_Task link (attack-run state, priority over
        // the loiter hand-off) reads NEO_radioCasNewTask and flies the jet back to base.
        private _basePos = _veh getVariable ["ALIVE_CombatSupport_Base", _oldPos];
        _veh setVariable ["NEO_radioCasNewTask", ["RTB", _basePos, 0, 0, "", "", objNull], true];

        if (!isNil "ALiVE_sup_combatsupport_debug" && {ALiVE_sup_combatsupport_debug}) then { ["CAS-RTB: %1 reason=%2 fuel=%3 damage=%4 usableAmmo=%5", _callsign, _rtbReason, fuel _veh, damage _veh, _usableWeapons apply { [_x, [_veh, _x] call NEO_fnc_casWeaponAmmo] }] call ALiVE_fnc_dump; };
    };
};
