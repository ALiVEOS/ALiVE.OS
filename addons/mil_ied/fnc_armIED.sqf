#include "\x\alive\addons\mil_IED\script_component.hpp"
SCRIPT(armIED);

#define SUPERCLASS ALIVE_fnc_baseClass
#define MAINCLASS ALIVE_fnc_ied

// Arms an IED with proximity detonation.
//
// Detonation model:
//   - Non-engineer units (or vehicle-borne engineers, or AI in aiTriggerable mode
//     who lack the engineer qualification) trip the IED instantly when inside the
//     proximity radius.
//   - Qualifying engineers build per-engineer-per-IED "trip pressure" each
//     0.5s poll, modulated by distance, stance, movement speed and skill. When
//     pressure crosses a per-IED randomized threshold the IED detonates. Trip
//     pressure decays when the engineer leaves the radius.
//
//     Engineer qualification (any of, while on foot):
//       - configured IED_Detection_Device (default "MineDetector") in items _u
//       - CfgVehicles displayName == "Explosive Specialist"
//       - vehicleVarName matches CBA "EOD" trait via CBA_fnc_find
//       - engine `getUnitTrait "explosiveSpecialist"` returns true (Ares 2026-05-14)
//       - ACE_isEngineer module variable > 0 (ACE level 1 or 2; Ares 2026-05-14)
//       - ACE_isEOD module variable true (ACE explosives-specialist role)
//
// Tunables (ADDON getVariable):
//   IED_Engineer_Trip_Base         - per-tick base increment (default 0.02)
//   IED_Engineer_Trip_ThresholdMin - min randomized threshold (default 0.7)
//   IED_Engineer_Trip_ThresholdMax - max randomized threshold (default 1.3)
//   IED_Engineer_Decay_Rate        - per-tick decay when clear (default 0.01)

private ["_IED","_type","_shell","_proximity","_debug"];

if !(isServer) exitWith {["ArmIED Not running on server!"] call ALiVE_fnc_dump;};

_debug     = ADDON getVariable ["debug", false];
_detection = ADDON getVariable ["IED_Detection", 1];
_device    = ADDON getVariable ["IED_Detection_Device", "MineDetector"];

private _aiTriggerable = ADDON getVariable ["aiTriggerable", false];

_IED  = _this select 0;
_type = _this select 1;

if (count _this > 2) then {
    _shell = _this select 2;
} else {
    // Pool of ammo classes that DETONATE when spawned static at rest via
    // createVehicle (#890). The M_Mo_*_AT / _AT_LG mortar rounds the previous
    // fix used spawn fine (non-null) but are guided/ballistic ammo that just
    // sits inert with no velocity or lock -> the IED did no damage. Confirmed
    // by in-game test 2026-05-30: only R_60mm_HE + Bomb_03_F + Bomb_04_F
    // (#1224: R_60mm_HE is a rocket, and players' machines drew it flying out of the blast for a moment, so the
    // small blast is now a scripted demo charge set off with setDamage 1, which goes off where it is made)
    // actually explode on creation; Sh_*_AMOS, G_40mm_HE and all M_Mo_*_AT*
    // spawn inert. Weighted toward the smaller demo charge for the common case,
    // with the two larger bombs rarer. Fallback below still catches any class
    // that returns objNull.
    _shell = [["DemoCharge_Remote_Ammo_Scripted","Bomb_03_F","Bomb_04_F"],[8,1,1]] call BIS_fnc_selectRandomWeighted;
};

_proximity = 2 + floor(random 10);

// Per-IED randomized trip threshold. Stored on the IED so debug/inspection tools
// can read it without re-rolling. Hidden from the player by design.
// Module-attribute type coercion is handled by fnc_IED.sqf's case handlers at
// init, so these reads are guaranteed SCALAR.
private _tripThresholdMin = ADDON getVariable ["IED_Engineer_Trip_ThresholdMin", 0.7];
private _tripThresholdMax = ADDON getVariable ["IED_Engineer_Trip_ThresholdMax", 1.3];
private _tripThreshold    = _tripThresholdMin + random (_tripThresholdMax - _tripThresholdMin);
_IED setVariable ["ALiVE_IED_TripThreshold", _tripThreshold];

if (_debug) then {
    ["ALIVE-%1 IED: arming IED at %2 of %3 as %4 with proximity %5, trip threshold %6",
        time, getposATL _IED, _type, _shell, _proximity, _tripThreshold] call ALiVE_fnc_dump;
};

_IED remoteExec ["ALiVE_fnc_addActionIED", 0, true];

// Arm-time grace period: trigger creation is delayed so an IED cannot detonate
// instantly on placement if a player is already present at spawn time. See the
// EmptyDetector rationale in git history - creating triggers with ANY/PRESENT
// against already-present units fires them synchronously, so we defer.
private _gracePeriod = 15;

[_IED, _type, _shell, _proximity, _gracePeriod] spawn {
    params ["_ied", "_type", "_shell", "_proximity", "_grace"];

    sleep _grace;

    if (isNull _ied || !alive _ied) exitWith {};

    // Wait for all players to clear the blast radius + buffer before we arm,
    // OR fall through after a hard timeout. AI are intentionally not held back
    // -- they are valid targets once armed.
    //
    // The timeout matters because IEDs spawn when a player triggers the town
    // EmptyDetector -- so at spawn time there is BY DEFINITION at least one
    // player inside the town radius. A small town (or a player slot placed
    // near an IED candidate position) means the player may never naturally
    // move outside this IED's clear radius, leaving the polling loop below
    // permanently un-entered. Reported on Discord 2026-05-12 (Eric): stepping
    // on a placed IED produced no detonation. The behaviour regressed in
    // commit 707ef292 which added the unbounded wait; before that, arming
    // happened on a flat 15s sleep regardless of player proximity.
    //
    // Cap chosen so a player legitimately trying to clear has time to do so
    // (typical foot speed: 60s @ ~5 km/h ~= 80m, well beyond _proximity+15),
    // while a player camping the spot eventually gets the right behaviour
    // (boom).
    private _clearRadius = _proximity + 15;
    private _maxWait = diag_tickTime + 60;
    waitUntil {
        if (isNull _ied || !alive _ied) exitWith { true };
        if (diag_tickTime > _maxWait) exitWith { true };
        sleep 0.5;
        ({(vehicle _x) distance _ied < _clearRadius} count ([] call BIS_fnc_listPlayers)) == 0
    };

    if (isNull _ied || !alive _ied) exitWith {};

    // A trigger man (#578). With Trigger Man Chance set, an IED may get a civilian watching it
    // from 60-150 m with a clear view. While he is alive and free he sets it off himself when
    // someone comes near, whoever they are, so an engineer's careful approach doesn't help.
    // Kill him, detain him or make him surrender and nobody is left to set it off: it no longer
    // goes off when approached, and is disarmed the usual way. ALiVE's own IEDs only.
    private _dickerChance = ADDON getVariable ["IED_Dicker_Chance", 0];
    if (_dickerChance isEqualType "") then { _dickerChance = parseNumber _dickerChance };
    if (_dickerChance > 0 && {(ADDON getVariable ["resolvedIntegrationMode", "alive"]) != "mine"} && {random 100 < _dickerChance}) then {
        private _target = (getPosASL _ied) vectorAdd [0, 0, 0.5];
        private _spot = [];
        // Indoors first (A. Ares on Discord, 19 Oct): a man stood in a field 100 m from the road is the only civilian in
        // the open, and players learn to shoot him on sight. So he takes a ground-floor spot in a house 40-150 m off
        // with a view of the IED through a door or window, and only stands outside when no house round about sees it.
        // At most 12 houses and 40 rays, as this runs once per IED.
        private _indoor = false;
        private _houses = ((nearestObjects [getPosATL _ied, ["House"], 150]) select { (_x distance _ied) >= 40 && {!(_x isKindOf "spe_bocage_base")} })
            call BIS_fnc_arrayShuffle;
        private _tried = 0;
        private _rays = 0;
        {
            private _h = _x;
            // ground floor: buildingPos gives height above the ground at that spot
            private _bps = (_h buildingPos -1) select { !(_x isEqualTo [0,0,0]) && {(_x select 2) < 2.5} && {(_x distance2D _ied) >= 40} };
            if (_bps isNotEqualTo []) then {
                _tried = _tried + 1;
                {
                    if (_rays >= 40) exitWith {};
                    _rays = _rays + 1;
                    private _foot = AGLToASL _x;
                    private _eye = _foot vectorAdd [0, 0, 1.6];
                    // under a roof, so he's inside rather than on a porch or a ruin's floor slab
                    private _roofed = (lineIntersectsSurfaces [_foot vectorAdd [0, 0, 0.5], _foot vectorAdd [0, 0, 15], objNull, objNull, true, 1, "GEOM", "NONE"]) isNotEqualTo [];
                    // a clear view: nothing in the way, or only his own house's window or door frame right at his eyes
                    // (within 1.5 m) with nothing beyond it, so he can't see through a wall
                    private _hits = lineIntersectsSurfaces [_eye, _target, _ied, objNull, true, 1, "VIEW", "FIRE"];
                    private _clear = _hits isEqualTo [] || {
                        private _hit = _hits select 0;
                        (_h in [_hit select 2, _hit select 3]) && {((_hit select 0) distance _eye) < 1.5}
                        && {(lineIntersectsSurfaces [(_hit select 0) vectorAdd ((_eye vectorFromTo _target) vectorMultiply 0.3), _target, _ied, objNull, true, 1, "VIEW", "FIRE"]) isEqualTo []}
                    };
                    if (_roofed
                        && {!(terrainIntersectASL [_eye, _target])}
                        && {_clear}
                        && {([_x, 300] call ALiVE_fnc_anyPlayersInRange) == 0}) exitWith { _spot = _x; _indoor = true };
                } forEach (_bps call BIS_fnc_arrayShuffle);
            };
            if (_indoor || {_tried >= 12} || {_rays >= 40}) exitWith {};
        } forEach _houses;
        if (!_indoor) then {
        for "_i" from 1 to 30 do {
            private _p = (getPosATL _ied) getPos [60 + random 90, random 360];
            _p set [2, 0];
            private _eye = (ATLToASL _p) vectorAdd [0, 0, 1.6];
            if (!surfaceIsWater _p && {!(terrainIntersectASL [_eye, _target])}
                && {(lineIntersectsSurfaces [_eye, _target, _ied, objNull, true, 1, "VIEW", "FIRE"]) isEqualTo []}
                && {([_p, 300] call ALiVE_fnc_anyPlayersInRange) == 0}) exitWith { _spot = _p };
        };
        };
        if (_spot isEqualTo []) exitWith {};
        // Dressed like the people of the place: the class of a civilian already about, if any.
        private _civs = (allUnits + (agents apply { agent _x })) select { (side group _x) isEqualTo civilian && {_x isKindOf "CAManBase"} && {!isPlayer _x} };
        // Or a class from the module's Trigger Man Classes, when set (#1194).
        private _dickerTypes = ADDON getVariable ["IED_Dicker_Types", []];
        private _cls = if (_dickerTypes isNotEqualTo []) then { selectRandom _dickerTypes } else {
            if (_civs isNotEqualTo []) then { typeOf (selectRandom _civs) } else { "C_man_1" }
        };
        private _d = (createGroup [civilian, true]) createUnit [_cls, _spot, [], 0, "CAN_COLLIDE"];
        if (isNull _d) exitWith {};
        // createUnit can nudge him out of the doorway: back onto the floor spot, standing, as the view was tested from there
        if (_indoor) then { _d setPosASL (AGLToASL _spot) };
        _d setDir (_d getDir _ied);
        _d disableAI "PATH";
        _d setBehaviour "CARELESS";
        _d setUnitPos (if (_indoor) then { "UP" } else { selectRandom ["UP", "MIDDLE"] });
        _ied setVariable ["ALiVE_IED_DickerIndoor", _indoor];
        _d doWatch (getPosATL _ied);
        if (isClass (configFile >> "CfgWeapons" >> "ACE_Cellphone")) then { _d addItem "ACE_Cellphone" };
        _d setVariable ["ALiVE_advciv_blacklist", true, true];
        _d setVariable ["ALiVE_CivPop_InsurgentContact", true, true];
        _d setVariable ["ALiVE_IED_DickerOf", _ied, true];
        _ied setVariable ["ALiVE_IED_Dicker", _d, true];
        _ied setVariable ["ALiVE_IED_DickerMode", true, true];
        // papers that say who he is (ALiVE_fnc_giveTargetPapers): take them from his body or from him as a prisoner
        if (!isNil "ALiVE_fnc_giveTargetPapers") then {
            private _near = if (isNil "ALIVE_fnc_taskGetNearestLocationName") then { "" } else { [getPosATL _ied] call ALIVE_fnc_taskGetNearestLocationName };
            if (_near isEqualTo "") then { _near = mapGridPosition _ied };
            [_d, "STR_ALIVE_TARGETID_TRIGGERMAN", _near] call ALiVE_fnc_giveTargetPapers;
        };
        // Detain, with or without ACE (Jman, 18 Oct 2026): a hold action makes him a prisoner. Captive, he can no longer
        // set the IED off. With C2ISTAR he is its prisoner like any other, the insurgency's man rather than a civilian,
        // so its Question action asks him about the insurgents round about.
        [_d, localize "STR_ALIVE_IED_DETAIN_TRIGGERMAN",
            "\a3\ui_f\data\IGUI\Cfg\holdactions\holdAction_secure_ca.paa", "\a3\ui_f\data\IGUI\Cfg\holdactions\holdAction_secure_ca.paa",
            "alive _target && {!(_target getVariable ['ALiVE_surrendered', false])} && {(_this distance _target) < 3} && {side group _this != civilian}",
            "alive _target && {(_caller distance _target) < 3}",
            {}, {},
            {
                params ["_target", "_caller"];
                [[_target, _caller], {
                    params ["_d", "_by"];
                    if (!alive _d || {_d getVariable ["ALiVE_surrendered", false]}) exitWith {};
                    if (!isNil "ALiVE_c2istar_fnc_surrender") then {
                        [_d] call ALiVE_c2istar_fnc_surrender;
                    } else {
                        _d setVariable ["ALiVE_surrendered", true, true];
                        [_d, true] remoteExecCall ["setCaptive", _d];
                        [_d, ["Surrender", _d]] remoteExecCall ["action", _d];
                    };
                    // the insurgency's man: questioned, he talks about the asymmetric commander's ground, not the town's
                    private _ins = civilian;
                    {
                        if (([_x, "controltype", ""] call ALiVE_fnc_hashGet) == "asymmetric") exitWith {
                            _ins = [[_x, "side", "EAST"] call ALiVE_fnc_hashGet] call ALiVE_fnc_sideTextToObject;
                        };
                    } forEach (missionNamespace getVariable ["OPCOM_instances", []]);
                    if !(_ins isEqualTo civilian) then { _d setVariable ["ALiVE_prisonerSide", _ins, true] };
                    ["ALIVE-%1 IED: trigger man %2 detained by %3 at %4", time, name _d, name _by, mapGridPosition _d] call ALiVE_fnc_dump;
                    // Tablet Intel Log (Eric on Discord, 25 Oct): where he was detained. Not the IED he was watching:
                    // nothing on the map shows that, so neither does the log
                    if (!isNil "ALIVE_fnc_intelLog") then {
                        ["add", [str side group _by, faction _by, "triggerman", getPosATL _d, format ["Trigger man %1 detained", name _d],
                            "Detained here. He was watching an IED nearby", "trigger man"]] call ALIVE_fnc_intelLog;
                    };
                }] remoteExecCall ["call", 2];
            },
            {}, [], 2, 10, true, false] remoteExec ["BIS_fnc_holdActionAdd", 0, _d];
        // His phone, for the player who kills or catches him (#1283). His name is kept for the action, as a body loses
        // it; the Detain action holds his own place in the join queue, so this one has a name and goes with the IED.
        _d setVariable ["ALiVE_IED_PhoneName", name _d, true];
        private _jip = "ALiVE_iedPhone_" + ((_d call BIS_fnc_netId) splitString ": " joinString "_");
        _ied setVariable ["ALiVE_IED_PhoneJip", _jip];
        ["offer", [_d]] remoteExec ["ALiVE_fnc_iedPhone", 0, _jip];
        if (ADDON getVariable ["debug", false]) then {
            ["ALIVE-%1 IED: trigger man %2 (%3) watching IED at %4 from %5 m, %6", time, name _d, _cls, getPosATL _ied, round (_d distance _ied), ["in the open", "indoors"] select _indoor] call ALiVE_fnc_dump;
        };
    };

    // Ambush Squad set to wait (#1282): the chance is rolled now, and the squad lies near the IED instead of coming in
    // after the blast. One that finds no hidden spot in time still comes in afterwards.
    if ((ADDON getVariable ["IED_Ambush_Waiting", 0]) == 1) then {
        private _chance = ADDON getVariable ["IED_Ambush_Chance", 0];
        if (_chance isEqualType "") then { _chance = parseNumber _chance };
        private _due = _chance > 0 && {random 100 < _chance};
        _ied setVariable ["ALiVE_IED_AmbushDue", _due];
        if (_due) then { [getPosATL _ied, [], _ied] spawn ALiVE_fnc_IEDAmbush };
    };

    // ---------------------------------------------------------------------
    // Polling-loop detonation model.
    // EmptyDetector-based triggers with ANY/PRESENT have synchronous-fire
    // edge cases; a polling loop is immune and lets us run the per-engineer
    // trip-pressure model below.
    // ---------------------------------------------------------------------
    [_ied, _type, _shell, _proximity] spawn {
        params ["_ied", "_type", "_shell", "_proximity"];

        private _aiTriggerable    = ADDON getVariable ["aiTriggerable", false];
        private _device           = ADDON getVariable ["IED_Detection_Device", "MineDetector"];
        private _detection        = ADDON getVariable ["IED_Detection", 1];
        private _challengeEnabled = (ADDON getVariable ["IED_Engineer_Challenge", 1]) == 1;
        private _tripBase         = ADDON getVariable ["IED_Engineer_Trip_Base", 0.02];
        private _decayRate        = ADDON getVariable ["IED_Engineer_Decay_Rate", 0.01];
        private _threshold        = _ied getVariable ["ALiVE_IED_TripThreshold", 1.0];
        // Trigger man (#578): set above when this IED got one.
        private _dickerMode = _ied getVariable ["ALiVE_IED_DickerMode", false];
        private _dicker     = _ied getVariable ["ALiVE_IED_Dicker", objNull];
        private _dickerAt   = -1;
        private _phoneJip   = _ied getVariable ["ALiVE_IED_PhoneJip", ""];
        private _fnc_dickerFree = {
            alive _dicker && {!captive _dicker} && {lifeState _dicker != "INCAPACITATED"}
            && {!(_dicker getVariable ["ace_captives_isHandcuffed", false])} && {!(_dicker getVariable ["ace_captives_isSurrendering", false])}
            && {(_dicker distance _ied) < 400}
        };
        // A jammer within Jammer Radius stops the trigger man (0 = off, and then nothing is looked for); the test is
        // shared with the FPV drone (ALiVE_fnc_iedJammerNear)
        private _fnc_jammed = { [_ied] call ALiVE_fnc_iedJammerNear };
        // An RHS RHINO (a heat decoy on a boom in front of the vehicle) that is fitted, lowered and not destroyed sets a
        // proximity IED off once the IED is in a corridor ahead of the hull, so it goes off in front of the vehicle
        // rather than under it. Found from the vehicle's animation sources (once per class), as the RHS Raise action does
        private _fnc_rhinoAhead = {
            private _v = _this;
            if (isNil "ALiVE_IED_RhinoFits") then { ALiVE_IED_RhinoFits = createHashMap };
            private _fit = ALiVE_IED_RhinoFits getOrDefault [typeOf _v, []];
            if (_fit isEqualTo []) then {
                private _src = configOf _v >> "AnimationSources";
                _fit = [isClass (_src >> "rhino") && {isClass (_src >> "hide_rhino")}, getText (_src >> "hit_rhino_source" >> "hitpoint")];
                ALiVE_IED_RhinoFits set [typeOf _v, _fit];
            };
            _fit params ["_has", "_hit"];
            if (!_has || {(_v doorPhase "rhino") <= 0.9} || {(_v animationPhase "hide_rhino") >= 0.5}
                || {_hit != "" && {(_v getHitPointDamage _hit) >= 1}}) exitWith { false };
            // ahead of the vehicle's centre, as wide as the hull plus 0.5 m a side, to 3 m past the front of its
            // bounding box plus the ground it covers in one poll
            (boundingBoxReal _v) params ["_lo", "_hi"];
            private _m = _v worldToModel (ASLToAGL (getPosASL _ied));
            private _ahead = (_m select 1) >= 0 && {(_m select 1) <= (_hi select 1) + 3 + ((((speed _v) max 0) / 3.6 * 0.5) min 5)};
            _ahead && {(abs (_m select 0)) <= (((_hi select 0) max (abs (_lo select 0))) + 0.5)}
        };
        private _jamLogged = false;
        private _debugLocal       = ADDON getVariable ["debug", false];
        private _stompRadius      = ADDON getVariable ["resolvedStompRadius", 0];

        private _detectedOnce = false;
        private _detonated    = false;
        // Per-engineer trip counters, keyed by netId. Lives for the IED's lifetime.
        private _tripMap = createHashMap;
        // Per-engineer "immune log already fired" latch, keyed by netId. Lives
        // for the IED's lifetime so we don't spam the once-per-0.5s poll. See
        // the silent-immunity branch below.
        private _loggedImmune = [];


        while {
            !_detonated &&
            !isNull _ied &&
            alive _ied &&
            !(_ied getVariable ["ALiVE_IED_Disarmed", false])
        } do {
            sleep 0.5;

            // under Auto Pause nobody is on and the AI near players has gone, so the charge waits: 71 car bombs kept
            // about 215 of these checks running all night on an empty server (WR, 4 Dec)
            if (!isNil "ALiVE_main_PAUSEMODULES_PAUSED") then { sleep 5; continue };

            // a Combat Support ground crew has stopped to deal with it (#690): it decides
            // what happens to this IED, so the trip checks wait until it lets go
            // (a player ringing the trigger man's phone sets it off under their hands)
            private _rung = _ied getVariable ["ALiVE_IED_Rung", false];
            if (!_rung && {_ied getVariable ["ALiVE_IED_Claimed", false]}) then { continue };

            if (isNull _ied || !alive _ied || (_ied getVariable ["ALiVE_IED_Disarmed", false])) then {
                _detonated = true;   // reuse the loop-exit flag; container may stay alive post-disarm
            } else {

                // --- Detection hint (engineer / mine detector) ---
                private _detectList = _ied nearEntities ["Man", _proximity + 5];
                if (!_detectedOnce) then {
                    private _detectors = _detectList select {
                        alive _x &&
                        ((getposATL _x) select 2 < 8) &&
                        (
                            (_device in (items _x)) ||
                            (getText (configFile >> "CfgVehicles" >> typeOf _x >> "displayName") == "Explosive Specialist") ||
                            ([vehicleVarName _x, "EOD"] call CBA_fnc_find != -1) ||
                            (_x getUnitTrait "explosiveSpecialist") ||           // vanilla A3 explosives-specialist trait
                            ((_x getVariable ["ACE_isEngineer", 0]) in [true, 1, 2]) || // ACE engineer, level 1 or 2 or true
                            (_x getVariable ["ACE_isEOD", false])                 // ACE EOD specialist (explosives role)
                        ) &&
                        // Players only, whatever AI Units Trigger IEDs says: the warning is a hint
                        // or a sound for a player, and an AI engineer used up the one warning an
                        // IED gives before any player got it.
                        (_x in ([] call BIS_fnc_listPlayers))
                    };
                    if (count _detectors > 0) then {
                        [_ied, _detection, _detectors, _detection, _device] call ALiVE_fnc_detectIED;
                        // detectIED only warns a unit carrying the detector, so only that uses up the
                        // one warning: an engineer without one nearby mustn't take it from the next man.
                        if ((_detectors findIf { _device in (items _x) }) > -1) then { _detectedOnce = true };
                    };
                };

                // --- Detonation / accumulator check ---
                // Candidate pool: men + ground vehicles within proximity, alive, ground level.
                //
                // Velocity-anticipation: scan a wider radius (_proximity + 5m)
                // and accept candidates whose projected position one poll
                // cycle from now is inside _proximity. Buffers against
                // scheduler drift on low-FPS dedis where the 0.5s sleep can
                // stretch to 1-2s, causing a walking player to clear the
                // small proximity radius between polls. Stationary
                // candidates (velocity 0) behave identically to the prior
                // tight-radius check. Anticipated displacement is capped at
                // 5m so fast vehicles don't trigger at long range. Reported
                // 2026-05-24 (Ares #890): "no luck at all" on a retest with
                // server FPS <25 - the polling loop was missing his passes
                // through tight proximity radii.
                private _anticipateMax = 5;     // metres - cap on look-ahead distance
                private _pollLookahead = 0.5;   // seconds - matches the loop's sleep above
                private _detonateList = _ied nearEntities ["Man", _proximity + _anticipateMax];
                _detonateList append (_ied nearEntities ["LandVehicle", _proximity + _anticipateMax]);
                // Men and crewed vehicles only: with AI Units Trigger IEDs on, an empty car, an
                // unmanned static weapon or an animal (all found by the searches above) set it off.
                _detonateList = _detonateList select {
                    alive _x && ((getposATL (vehicle _x)) select 2 < 8) &&
                    {(_x isKindOf "CAManBase") || {!(_x isKindOf "Man") && {({alive _x} count (crew _x)) > 0}}} &&
                    {
                        private _speedMs    = vectorMagnitude (velocity (vehicle _x));
                        private _anticipate = (_speedMs * _pollLookahead) min _anticipateMax;
                        ((_x distance _ied) - _anticipate) <= _proximity
                    }
                };

                private _players       = [] call BIS_fnc_listPlayers;
                private _shouldDetonate = false;
                private _engineersSeen = [];

                // --- Stomp check (per-integration pressure-trigger) ---
                // For pressure-mine integrations (e.g. RHS) where stepping on
                // the mine should detonate immediately. Bypasses the engineer
                // accumulator entirely - intentional, because the fundamental
                // contract of a pressure mine is "weight on it = boom" and no
                // amount of skill or careful stance changes that. Engineers
                // can still defuse from outside the stomp radius via the
                // 3m addAction.
                //
                // Uses 2D (horizontal) distance, NOT nearEntities's 3D radius.
                // A standing player has a center ~0.9m above the ground - their
                // 3D distance to a ground-level mine is ~0.9m even when standing
                // on top of it, so a 3D 0.6m radius would never match. Cast a
                // wider 3D net (4m) to capture candidates, then filter by 2D
                // ground distance against the configured stompRadius.
                // Vehicles included so driving over a mine fires the same path.
                if (_stompRadius > 0) then {
                    private _stompCandidates = _ied nearEntities ["Man", 4];
                    _stompCandidates append (_ied nearEntities ["LandVehicle", 4]);
                    private _stompList = _stompCandidates select {
                        alive _x &&
                        ((getposATL (vehicle _x)) select 2 < 8) &&
                        ((_x isKindOf "CAManBase") || {!(_x isKindOf "Man") && {({alive _x} count (crew _x)) > 0}}) &&
                        ((_x in _players) || {(vehicle _x) in _players} || {((crew _x) findIf {_x in _players}) > -1} || {_aiTriggerable && {_x call ALiVE_fnc_iedAICounts}}) &&
                        ((_x distance2D _ied) < _stompRadius)
                    };
                    if (count _stompList > 0) then {
                        _shouldDetonate = true;
                        if (_debugLocal) then {
                            ["ALIVE-%1 IED stomp: detonating, %2 unit(s) within 2D %3m of mine at %4",
                                time, count _stompList, _stompRadius, getposATL _ied] call ALiVE_fnc_dump;
                        };
                    };
                };

                {
                    private _u = _x;
                    // A vehicle is a candidate in its own right (the search finds it, not the men in
                    // it), so a player in it counts through its crew; compared as it stood, a player's
                    // vehicle never did.
                    private _isPlayer = (_u in _players) || {(vehicle _u) in _players} || {((crew _u) findIf {_x in _players}) > -1};
                    // With AI triggering on, AI count only on a player's side or one friendly to it.
                    private _relevant = _isPlayer || {_aiTriggerable && {_u call ALiVE_fnc_iedAICounts}};

                    if (_relevant && !_shouldDetonate) then {
                        private _inVehicle = (vehicle _u) != _u;

                        // Engineer qualification applies to dismounted units only.
                        // Vehicle-borne engineers lose the exemption - vehicles aren't
                        // "carefully approaching". Shared with the disarm-action gate
                        // via ALiVE_fnc_iedUnitQualifies (which also enforces dismounted).
                        private _qualifies = [_u, _device] call ALiVE_fnc_iedUnitQualifies;

                        if (!_qualifies) then {
                            // Non-engineer or vehicle-borne: instant detonation (legacy behaviour).
                            _shouldDetonate = true;
                        } else {
                            if (!_challengeEnabled) then {
                                // Master toggle off: qualifying engineer is fully immune (legacy).
                                // Nothing to do - fall through without accumulating.
                                //
                                // With Debug on, say once per engineer per IED that
                                // this one is immune, so a tester can see why a qualifying
                                // unit walked through without anything happening (kept
                                // on purpose after #890; the other traces were removed).
                                private _key = netId _u;
                                if (_debugLocal && !(_key in _loggedImmune)) then {
                                    _loggedImmune pushBack _key;
                                    ["ALIVE-%1 IED: %2 qualifies as engineer AND IED_Engineer_Challenge is disabled -- IED is immune to this unit, will not detonate",
                                        time, name _u] call ALiVE_fnc_dump;
                                };
                            } else {
                            // Engineer: accumulate trip pressure.
                            private _key = netId _u;
                            _engineersSeen pushBack _key;
                            private _trip = _tripMap getOrDefault [_key, 0];

                            // Distance factor: quadratic falloff, with a close-contact boost.
                            private _dist = _u distance _ied;
                            private _distFactor = if (_dist < 1) then {
                                1.5
                            } else {
                                ((1 - (_dist / _proximity)) ^ 2) max 0
                            };

                            // Stance factor, from the stance the unit is in. unitPos only gives a stance a script
                            // has ordered, so a player always read as standing (#1321).
                            private _stanceFactor = switch (stance _u) do {
                                case "PRONE":  { 0.3 };
                                case "CROUCH": { 0.6 };
                                default        { 1.0 };   // "STAND", or none to read
                            };

                            // Speed factor (kph, absolute value).
                            private _spd = abs (speed _u);
                            private _speedFactor = switch (true) do {
                                case (_spd <= 1):  { 0.3 };
                                case (_spd <= 4):  { 0.6 };
                                case (_spd <= 8):  { 1.2 };
                                default            { 2.0 };
                            };

                            // Skill factor is a divisor, clamped. Player skill is typically 1.0
                            // in MP so the variance mainly matters for AI engineers.
                            private _skill = _u skillFinal "commanding";
                            private _skillFactor = ((_skill + 0.5) max 0.5) min 2.0;

                            private _increment = _tripBase * _distFactor * _stanceFactor * _speedFactor / _skillFactor;
                            _trip = _trip + _increment;
                            _tripMap set [_key, _trip];

                            if (_debugLocal) then {
                                ["ALIVE-%1 IED accum: %2 trip=%3/%4 (d=%5 st=%6 sp=%7 sk=%8)",
                                    time, name _u, _trip toFixed 3, _threshold toFixed 3,
                                    _distFactor toFixed 2, _stanceFactor, _speedFactor, _skillFactor toFixed 2] call ALiVE_fnc_dump;
                            };

                            if (_trip >= _threshold) then {
                                _shouldDetonate = true;
                            };
                            }; // end else (challengeEnabled)
                        };
                    };
                } forEach _detonateList;

                // Decay trip pressure for engineers no longer in range.
                {
                    private _key = _x;
                    if !(_key in _engineersSeen) then {
                        private _trip = (_tripMap getOrDefault [_key, 0]) - _decayRate;
                        if (_trip <= 0) then {
                            _tripMap deleteAt _key;
                        } else {
                            _tripMap set [_key, _trip];
                        };
                    };
                } forEach (+(keys _tripMap));

                // a lowered RHINO ahead of a vehicle that counts sets off a proximity IED (one with a trigger man is
                // left to him, below: the RHINO fools a heat fuse, not a man watching)
                if (!_shouldDetonate && {!_dickerMode}) then {
                    private _rv = (_ied nearEntities ["LandVehicle", 25]) select {
                        alive _x && {({alive _x} count (crew _x)) > 0} && {((getposATL _x) select 2) < 8}
                        && {(((crew _x) findIf {_x in _players}) > -1) || {_aiTriggerable && {_x call ALiVE_fnc_iedAICounts}}}
                        && {_x call _fnc_rhinoAhead}
                    };
                    if (_rv isNotEqualTo []) then {
                        _shouldDetonate = true;
                        if (_debugLocal) then { ["ALIVE-%1 IED: set off ahead of %2 by its RHINO, %3 m from the IED", time, typeOf (_rv select 0), round ((_rv select 0) distance _ied)] call ALiVE_fnc_dump };
                    };
                };

                // With a trigger man the IED is his to set off, not a pressure device: free, he
                // fires it a second or two after anyone comes within 15 m of the blast radius;
                // gone, nothing sets it off.
                if (_dickerMode) then {
                    _shouldDetonate = false;
                    if (call _fnc_dickerFree) then {
                        private _near = ((_ied nearEntities [["Man", "LandVehicle"], _proximity + 15]) select {
                            alive _x && {((getposATL (vehicle _x)) select 2) < 8} && {!(_x isEqualTo _dicker)}
                            && {(_x in _players) || {((crew _x) findIf {_x in _players}) > -1} || {_aiTriggerable && {_x call ALiVE_fnc_iedAICounts}}}
                        }) isNotEqualTo [];
                        private _jammed = _near && {call _fnc_jammed};
                        if (_jammed && {_debugLocal} && {!_jamLogged}) then {
                            _jamLogged = true;
                            ["ALIVE-%1 IED: a jammer stops trigger man %2 setting off the IED at %3", time, name _dicker, getPosATL _ied] call ALiVE_fnc_dump;
                        };
                        if (!_near || {_jammed}) then { _dickerAt = -1 } else {
                            _jamLogged = false;
                            if (_dickerAt < 0) then { _dickerAt = time + 1 + random 2 };
                            if (time >= _dickerAt) then {
                                _shouldDetonate = true;
                                if (_debugLocal) then { ["ALIVE-%1 IED: trigger man %2 set off the IED at %3", time, name _dicker, getPosATL _ied] call ALiVE_fnc_dump };
                            };
                        };
                    };
                };

                if (_rung) then { _shouldDetonate = true };

                if (_shouldDetonate) then {
                    private _iedPos = getpos _ied;
                    // a squad that waited for this one is told it went off; nil when squads only come in afterwards
                    private _ambushDue = _ied getVariable "ALiVE_IED_AmbushDue";
                    if (!isNil { _ied getVariable "ALiVE_IED_AmbushGroup" }) then { _ambushDue = false };
                    _ied setVariable ["ALiVE_IED_WentOff", true];
                    deletevehicle (_ied getVariable ["Detect_Trigger", objNull]);
                    deletevehicle (_ied getVariable ["Det_Trigger",    objNull]);
                    deletevehicle (_ied getVariable ["Trigger",        objNull]);
                    [ALiVE_mil_ied, "removeIED", _ied] call ALiVE_fnc_IED;
                    private _explosionPos = [_iedPos select 0, _iedPos select 1, 0];
                    private _explosionVehicle = _shell createVehicle _explosionPos; _explosionVehicle setDamage 1;
                    // Fallback: defensive guard for any future ammo class
                    // that silently returns objNull from createVehicle the
                    // way M_Mo_120mm_AT does. The demo charge is in the pool
                    // above and verified spawnable on the Ares retest.
                    if (isNull _explosionVehicle) then {
                        _explosionVehicle = "DemoCharge_Remote_Ammo_Scripted" createVehicle _explosionPos; _explosionVehicle setDamage 1;
                    };
                    deletevehicle _ied;
                    _detonated = true;
                    // a squad of the nearest hostile force may come in to finish the survivors
                    private _ambush = ADDON getVariable ["IED_Ambush_Chance", 0];
                    if (_ambush isEqualType "") then { _ambush = parseNumber _ambush };
                    if (isNil "_ambushDue") then { _ambushDue = _ambush > 0 && {random 100 < _ambush} };
                    if (_ambushDue) then { [_explosionPos] spawn ALiVE_fnc_IEDAmbush };
                };

            }; // end isNull check
        }; // end while

        // his phone is no use to players who join from now on
        if (_phoneJip != "") then { remoteExec ["", _phoneJip] };

        // The IED is gone, disarmed or blown. A trigger man still free walks off and is removed
        // once no player is within 400 m; a detained or dead one is left to the players.
        private _fnc_dickerLoose = { alive _dicker && {!captive _dicker} && {!(_dicker getVariable ["ace_captives_isHandcuffed", false])} };
        if (_dickerMode && _fnc_dickerLoose) then {
            _dicker enableAI "PATH";
            _dicker setUnitPos "AUTO";
            _dicker doWatch objNull;
            _dicker doMove (_dicker getPos [300, random 360]);
            waitUntil { sleep 10; !(call _fnc_dickerLoose) || {([getPosATL _dicker, 400] call ALiVE_fnc_anyPlayersInRange) == 0} };
            if (call _fnc_dickerLoose) then { deleteVehicle _dicker };
        };
    };

    // Stub triggers. Condition is hardcoded "false" so they never fire; detonation is
    // driven entirely by the polling loop above. They're kept on the IED, for every
    // machine, as removeIED and a player's disarm delete them by name.
    private _trg = createTrigger ["EmptyDetector", getposATL _ied];
    _trg setTriggerArea [1, 1, 0, false];
    _trg setTriggerActivation ["NONE", "PRESENT", false];
    _trg setTriggerStatements ["false", "", ""];
    _ied setVariable ["Trigger", _trg, true];

    private _trgDetect = createTrigger ["EmptyDetector", getposATL _ied];
    _trgDetect setTriggerArea [1, 1, 0, false];
    _trgDetect setTriggerActivation ["NONE", "PRESENT", false];
    _trgDetect setTriggerStatements ["false", "", ""];
    _ied setVariable ["Detect_Trigger", _trgDetect, true];

    private _trgDisarm = createTrigger ["EmptyDetector", getposATL _ied];
    _trgDisarm setTriggerArea [1, 1, 0, false];
    _trgDisarm setTriggerActivation ["NONE", "PRESENT", false];
    _trgDisarm setTriggerStatements ["false", "", ""];
    _ied setVariable ["Det_Trigger", _trgDisarm, true];
};

// Note: the per-IED triggers are created asynchronously above after the grace period.
// The IED object itself exists immediately; only the trigger creation is deferred.
