#include "\x\alive\addons\sup_combatsupport\script_component.hpp"
SCRIPT(resupplyWatchdog);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_resupplyWatchdog
Description:
    Monitors support assets with Military Logistics Simulation enabled and
    dispatches LOGCOM resupply requests when ammo, fuel, or damage thresholds
    are reached.

    Scans the NEO_radio per-side asset arrays on every tick rather than using
    a static registry, so newly-respawned assets are picked up automatically
    and dead-asset references are pruned by the live side-array reads.

    Runs server-side as a spawned loop started by fnc_combatSupport after all
    support assets are registered.

Parameters:
    None (reads NEO_radioLogic arrays live each tick).

Returns:
    Nothing (runs indefinitely)

Author:
    Goldwep
    Jman
---------------------------------------------------------------------------- */

// Watchdog constants.
#define WATCHDOG_INTERVAL 30
#define AMMO_LOW_THRESHOLD 0.25
#define FUEL_THRESHOLD 0.15
#define DAMAGE_THRESHOLD 0.5
#define COOLDOWN_SECONDS 600
#define MAX_CONCURRENT_DISPATCHES 3

if (!isServer) exitWith {};

["ALIVE Resupply Watchdog started - scanning NEO_radio arrays each cycle"] call ALiVE_fnc_dump;

private _sides = [WEST, EAST, RESISTANCE, CIVILIAN];

// #1204: what a gun or vehicle has run short of, as text ("" for nothing). Each magazine type is judged
// against the most of it this vehicle has held, not against a full magazine. The first look only notes the
// time; the amount is taken from the next pass on. A refill to the full load raises it again. A respawned
// gun is a new object and starts afresh.
// #1250: a static gun ACE's crew-served weapons run in Assembly Mode is not judged by its magazines at all.
// ACE keeps one round loaded and puts the rest beside it, in a ground weapon holder by default or an ammo
// box, under ACE's own magazine names. On a server with a headless client a full RHS 2B14 read
// "rhs_mag_3vo18_10 1 of 10" and called a truck every 10 minutes without firing a round. Its fire
// missions are still counted by the battery's rounds (checks 1a and 1b).
private _fnc_aceAssembled = {
    private _v = _this;
    (getNumber (configOf _v >> "ace_csw" >> "enabled")) == 1
    && {[false, true, true, missionNamespace getVariable ["ace_csw_defaultAssemblyMode", false]] select ((_v getVariable ["ace_csw_assemblyMode", 3]) min 3)}
};
private _fnc_ammoShort = {
    private _v = _this;
    if (_v call _fnc_aceAssembled) exitWith { "" };
    private _seenAt = _v getVariable "ALIVE_resupply_ammoSeenAt";
    if (isNil "_seenAt") exitWith { _v setVariable ["ALIVE_resupply_ammoSeenAt", serverTime]; "" };
    if (serverTime - _seenAt < WATCHDOG_INTERVAL) exitWith { "" };
    private _cls = [];
    private _tot = [];
    {
        _x params ["_m", "_c"];
        private _i = _cls find _m;
        if (_i < 0) then { _cls pushBack _m; _tot pushBack _c } else { _tot set [_i, (_tot select _i) + _c] };
    } forEach (_v call ALiVE_fnc_vehicleGetAmmo);
    (_v getVariable ["ALIVE_resupply_ammoBase", [[], []]]) params ["_bCls", "_bTot"];
    {
        private _i = _bCls find _x;
        if (_i < 0) then { _bCls pushBack _x; _bTot pushBack (_tot select _forEachIndex) } else { _bTot set [_i, (_bTot select _i) max (_tot select _forEachIndex)] };
    } forEach _cls;
    _v setVariable ["ALIVE_resupply_ammoBase", [_bCls, _bTot]];
    // a type it has had and no longer carries counts as none left
    private _low = -1;
    {
        private _b = _bTot select _forEachIndex;
        private _i = _cls find _x;
        if (_b > 0 && {(([0, _tot select (_i max 0)] select (_i >= 0)) / _b) < AMMO_LOW_THRESHOLD}) exitWith { _low = _forEachIndex };
    } forEach _bCls;
    if (_low < 0) exitWith { "" };
    private _i = _cls find (_bCls select _low);
    format ["%1 %2 of %3", _bCls select _low, [0, _tot select (_i max 0)] select (_i >= 0), _bTot select _low]
};

while {true} do {

    // Build this tick's live asset list by walking each side's NEO_radio arrays and
    // deduping by vehicle object reference. Side-sharing copies each asset into every
    // friendly side's array, so a single physical vehicle can appear multiple times.
    private _seen = [];
    private _assets = [];   // [_veh, _type, _side, _callsign]

    {
        private _sideCheck = _x;

        {
            private _veh = _x select 0;
            private _callsign = _x select 2;
            if (!isNull _veh && {alive _veh}) then {
                private _i = _seen find _veh;
                if (_i < 0) then {
                    _seen pushBack _veh;
                    _assets pushBack [_veh, "TRANSPORT", _sideCheck, _callsign, [_sideCheck]];
                } else {
                    ((_assets select _i) select 4) pushBackUnique _sideCheck;
                };
            };
        } forEach (NEO_radioLogic getVariable [format ["NEO_radioTrasportArray_%1", _sideCheck], []]);

        {
            private _veh = _x select 0;
            private _callsign = _x select 2;
            if (!isNull _veh && {alive _veh}) then {
                private _i = _seen find _veh;
                if (_i < 0) then {
                    _seen pushBack _veh;
                    _assets pushBack [_veh, "CAS", _sideCheck, _callsign, [_sideCheck]];
                } else {
                    ((_assets select _i) select 4) pushBackUnique _sideCheck;
                };
            };
        } forEach (NEO_radioLogic getVariable [format ["NEO_radioCasArray_%1", _sideCheck], []]);

        {
            private _veh = _x select 0;
            private _callsign = _x select 2;
            if (!isNull _veh && {alive _veh}) then {
                private _i = _seen find _veh;
                if (_i < 0) then {
                    _seen pushBack _veh;
                    _assets pushBack [_veh, "ARTY", _sideCheck, _callsign, [_sideCheck]];
                } else {
                    ((_assets select _i) select 4) pushBackUnique _sideCheck;
                };
            };
        } forEach (NEO_radioLogic getVariable [format ["NEO_radioArtyArray_%1", _sideCheck], []]);

        // ground transport (#690)
        {
            private _veh = _x select 0;
            private _callsign = _x select 2;
            if (!isNull _veh && {alive _veh}) then {
                private _i = _seen find _veh;
                if (_i < 0) then {
                    _seen pushBack _veh;
                    _assets pushBack [_veh, "GROUND", _sideCheck, _callsign, [_sideCheck]];
                } else {
                    ((_assets select _i) select 4) pushBackUnique _sideCheck;
                };
            };
        } forEach (NEO_radioLogic getVariable [format ["NEO_radioGroundArray_%1", _sideCheck], []]);

    } forEach _sides;

    // Iterate the live set and check thresholds.
    {
        private _veh = _x select 0;
        private _type = _x select 1;
        private _side = _x select 2;
        private _callsign = _x select 3;

        // Skip if logistics isn't enabled on this asset (opt-in via the module attribute).
        if (!(_veh getVariable ["ALIVE_logistics_enabled", false])) then { continue };

        // For artillery _veh is leader _grp (soldier). The tank is referenced via
        // ALIVE_resupply_primaryVehicle. For Transport/CAS _veh is already the vehicle.
        // _primaryVeh is the single source of truth for resupply state because LOGCOM
        // writes inProgress/lastDispatch back to it on completion.
        private _primaryVeh = _veh getVariable ["ALIVE_resupply_primaryVehicle", _veh];

        // Guard: primary vehicle died (e.g. tank destroyed but leader soldier still alive).
        if (isNull _primaryVeh || {!alive _primaryVeh}) then { continue };

        // Guard: skip if resupply already in progress.
        if (_primaryVeh getVariable ["ALIVE_resupply_inProgress", false]) then { continue };

        // Guard: skip if cooldown not expired. _lastDispatch is 0 before the first
        // dispatch, so only enforce the cooldown once one has actually happened.
        // a refusal for an empty force pool waits the same cooldown before the next ask
        private _lastDispatch = (_primaryVeh getVariable ["ALIVE_resupply_lastDispatch", 0]) max (_primaryVeh getVariable ["ALIVE_resupply_lastRefusal", 0]);
        if (_lastDispatch > 0 && {serverTime - _lastDispatch < COOLDOWN_SECONDS}) then { continue };

        // --- Threshold checks ---

        // Ammo trigger: any ordnance type below AMMO_LOW_THRESHOLD (25%) of its original capacity.
        // The 25% margin gives the supply truck/heli travel time to arrive before the asset is
        // fully dry, rather than dispatching after the battery is already useless.
        private _needsAmmo = false;
        // what was read, for the dispatch line
        private _why = [];

        if (_type == "ARTY") then {
            // Artillery has two depletion signals and we watch BOTH:
            //   (1) NEO_radioArtyBatteryRounds - tracked by alivearty.fsm for player fire missions.
            //       The FSM REMOVES a type from the array once its count hits 0 (not zero it),
            //       so a full depletion shows up as count dropping below the defaults snapshot.
            //   (2) Real vehicle magazines on each battery tank - catches mods (CBA arty control,
            //       AI CAS, etc.) firing the gun outside NEO_radio accounting so ordnance can be
            //       gone even when the tracked array still shows full rounds.
            private _batteryRounds = _veh getVariable ["NEO_radioArtyBatteryRounds", []];
            private _defaultRounds = _veh getVariable ["ALIVE_resupply_defaultRounds", _batteryRounds];

            // Check (1a): FSM has removed one of the tracked types (full depletion). alivearty.fsm
            // only ever deletes entries - it never adds - so count dropping below the defaults
            // snapshot means an ordnance type ran out and got pruned from the array.
            if (count _batteryRounds < count _defaultRounds) then { _needsAmmo = true; _why pushBack "a fire-mission round type ran out" };

            // Check (1b): any surviving type below 25% of its original count?
            if (!_needsAmmo) then {
                {
                    private _typeName = _x select 0;
                    private _currentCount = _x select 1;
                    private _defaultForType = 0;
                    {
                        if ((_x select 0) == _typeName) exitWith { _defaultForType = _x select 1 };
                    } forEach _defaultRounds;
                    if (_defaultForType > 0 && {(_currentCount / _defaultForType) < AMMO_LOW_THRESHOLD}) exitWith {
                        _needsAmmo = true;
                        _why pushBack format ["fire-mission %1 %2 of %3", _typeName, _currentCount, _defaultForType];
                    };
                } forEach _batteryRounds;
            };

            // Check (2): any gun in the battery down to under 25% of a magazine type it has held (#1204)
            if (!_needsAmmo) then {
                {
                    private _v = vehicle _x;
                    // the battery's guns only (#1250): a truck or car with the crew carries smoke and other
                    // magazines of its own, and using those is no reason to resupply the guns
                    if (_v != _x && {!isNil {_v getVariable "NEO_radioArtyModule"}}) then {
                        private _short = _v call _fnc_ammoShort;
                        if (_short != "") then { _needsAmmo = true; _why pushBack format ["%1 %2", typeOf _v, _short] };
                    };
                    if (_needsAmmo) exitWith {};
                } forEach (units (group _veh));
            };
        } else {
            // Transport/CAS: the heli/jet down to under 25% of a magazine type it has held (#1204)
            private _short = _primaryVeh call _fnc_ammoShort;
            if (_short != "") then { _needsAmmo = true; _why pushBack format ["%1 %2", typeOf _primaryVeh, _short] };
        };

        // Fuel and damage: read off the primary vehicle (the tank / heli / jet), not the
        // leader soldier - soldier fuel is always 1 and soldier damage is body hp.
        // a CAS plane held on its stand has an empty tank and the real figure kept on it
        private _needsFuel = (_primaryVeh getVariable ["NEO_casHeldFuel", fuel _primaryVeh]) < FUEL_THRESHOLD;
        private _needsRepair = damage _primaryVeh > DAMAGE_THRESHOLD && {damage _primaryVeh < 1};

        // RTB hand-off flag from the CAS attack loop: the aircraft flew home specifically to be
        // serviced, so treat it as a dispatch trigger even when no numeric threshold is tripped
        // (the RTB fuel trigger fires at <0.2 while the fuel threshold here is <0.15).
        if (!_needsAmmo && {!_needsFuel} && {!_needsRepair} && {_primaryVeh getVariable ["ALIVE_resupply_needsService", false]}) then {
            _needsAmmo = true;
            _why pushBack "flew home to be serviced";
        };
        if (_needsFuel) then { _why pushBack format ["fuel %1%2", round (100 * (_primaryVeh getVariable ["NEO_casHeldFuel", fuel _primaryVeh])), "%"] };
        if (_needsRepair) then { _why pushBack format ["damage %1%2", round (100 * damage _primaryVeh), "%"] };

        // No thresholds hit — skip.
        if (!_needsAmmo && {!_needsFuel} && {!_needsRepair}) then { continue };

        // Guard: skip if in active combat (enemy within 500m of the primary vehicle).
        private _nearestEnemy = _primaryVeh findNearestEnemy _primaryVeh;
        if (!isNull _nearestEnemy && {_primaryVeh distance _nearestEnemy < 500}) then { continue };

        // Guard: for air assets only dispatch once the aircraft is on the ground.
        // Log once when we start waiting, not every tick.
        if (_primaryVeh isKindOf "Air") then {
            private _agl = (getPosATL _primaryVeh) select 2;
            if (_agl > 3 || {!(isTouchingGround _primaryVeh)}) then {
                if (!(_primaryVeh getVariable ["ALIVE_resupply_waitingRTB", false])) then {
                    _primaryVeh setVariable ["ALIVE_resupply_waitingRTB", true, true];
                    ["ALIVE Resupply Watchdog: %1 (%2) needs resupply - waiting for RTB",
                        _callsign, _type] call ALiVE_fnc_dump;
                };
                continue
            };
            // On the ground isn't enough: a transport waits at a landing zone too (Land, Pickup, a
            // medevac), and a truck sent there found it gone when it flew on. Only at home, for a
            // helicopter: a plane comes home to the runway, which can be well away from its stand.
            private _home = _primaryVeh getVariable ["ALIVE_CombatSupport_Base", []];
            if (_home isEqualType objNull) then { _home = if (isNull _home) then { [] } else { getPosATL _home } };
            if (_primaryVeh isKindOf "Helicopter" && {_home isEqualType []} && {count _home >= 2} && {(_primaryVeh distance2D _home) > 300}) then { continue };
            _primaryVeh setVariable ["ALIVE_resupply_waitingRTB", false, true];
        };

        // Guard: a ground transport (#690) is serviced at home while it waits for orders, or
        // wherever it is when it can't move (a truck brings the repair to it); never mid-order.
        if (_type == "GROUND") then {
            private _gs = _primaryVeh getVariable ["NEO_radioGroundUnitStatus", ""];
            private _home = _primaryVeh getVariable ["ALIVE_CombatSupport_Base", []];
            private _atHome = _home isEqualType [] && {count _home >= 2} && {(_primaryVeh distance2D _home) < 150};
            if !(_gs == "IMMOBILE" || {_gs in ["NONE", "CARGO"] && {speed _primaryVeh < 3} && {_atHome}}) then { continue };
        };

        // Guard: only a Military Logistics module serving the side the request names answers it.
        // Without one it went nowhere, the asset stayed "in progress" and held a dispatch slot for
        // good, so after 3 such assets nothing was resupplied again. An asset shared with friendly
        // sides is listed under each, and a module answers only its own side (the register is set
        // for every AI Commander synced to it), so pick a side a module really serves, the asset's
        // own first. With none, say why, once per asset.
        private _servedSides = (_x select 4) select {
            private _s = _x;
            (MOD(Require) getVariable [format ["ALIVE_MIL_LOG_AVAIL_%1", _s], false]) &&
            {((allMissionObjects "ALiVE_mil_logistics") findIf { ([_x, "side"] call ALIVE_fnc_ML) == str _s }) > -1}
        };
        if (_servedSides isEqualTo []) then {
            if !(_primaryVeh getVariable ["ALIVE_resupply_noLogisticsSaid", false]) then {
                _primaryVeh setVariable ["ALIVE_resupply_noLogisticsSaid", true];
                ["ALIVE Resupply Watchdog: %1 (%2) needs resupply, but no Military Logistics module serves %3, so none can be sent | read: %4",
                    _callsign, _type, (_x select 4) apply { str _x }, _why joinString "; "] call ALiVE_fnc_dump;
            };
            continue
        };
        private _ownSide = side group _veh;
        _side = if (_ownSide in _servedSides) then { _ownSide } else { _servedSides select 0 };

        // Guard: concurrent dispatch limit.
        private _activeDispatches = missionNamespace getVariable ["ALIVE_resupply_activeCount", 0];
        if (_activeDispatches >= MAX_CONCURRENT_DISPATCHES) then { continue };

        // --- Dispatch resupply ---
        // State lives on the primary vehicle (single source of truth). Mirror the user-visible
        // state string onto the leader so the sitrep/tablet read on the arty leader is in sync.
        _primaryVeh setVariable ["ALIVE_resupply_inProgress", true, true];
        _primaryVeh setVariable ["ALIVE_resupply_state", "dispatched", true];
        if (_veh != _primaryVeh) then {
            _veh setVariable ["ALIVE_resupply_state", "dispatched", true];
        };
        missionNamespace setVariable ["ALIVE_resupply_activeCount", _activeDispatches + 1, true];
        _primaryVeh setVariable ["ALIVE_resupply_counted", true, true];

        private _needs = [_needsAmmo, _needsFuel, _needsRepair];
        private _sideText = str _side;
        private _source = _veh getVariable ["ALIVE_logistics_source", 0];

        // Pass the primary vehicle position/object to LOGCOM so the truck drives to the actual tank,
        // not to the soldier leader standing somewhere else.
        private _eventData = [getPos _primaryVeh, _sideText, _type, _callsign, _source, _needs, _primaryVeh];
        private _event = ['LOGCOM_RESUPPLY', _eventData, "CombatSupport"] call ALIVE_fnc_event;
        [ALIVE_eventLog, "addEvent", _event] call ALIVE_fnc_eventLog;

        [
            "ALIVE Resupply Watchdog: Dispatching for %1 (%2) | Ammo: %3, Fuel: %4, Repair: %5 | read: %6 | at %7",
            _callsign, _type, _needsAmmo, _needsFuel, _needsRepair, _why joinString "; ", mapGridPosition _primaryVeh
        ] call ALiVE_fnc_dump;

    } forEach _assets;

    sleep WATCHDOG_INTERVAL;
};
