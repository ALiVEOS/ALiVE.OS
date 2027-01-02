#include "\x\alive\addons\mil_artillery\script_component.hpp"
SCRIPT(ARTILLERY);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_MilArtillery

Description:
Military AI Artillery module. Lets AI commanders run real fire missions with
profiled artillery batteries. OPCOM raises ARTY_REQUEST events from its
artillery engagement branch; this module owns the battery registry and every
throttle: per-battery cooldowns, limited ammunition, extra dispersion,
minimum-contact targeting and a friendly-fire check on the impact area.
Batteries and targets are force-spawned for the duration of a mission using
the same preventDespawn pattern the air component uses for CAS targets.

Parameters:
Object - module logic
String - operation
Any - arguments

Returns:
Any

Author:
Jman
---------------------------------------------------------------------------- */

#define SUPERCLASS ALIVE_fnc_baseClass
#define MAINCLASS ALIVE_fnc_MilArtillery

// coarse per-kind range defaults until a battery's first activation
// confirms real capability (engine range checks need a crewed gun)
#define DEFAULT_RANGE_MORTAR 4000
#define DEFAULT_RANGE_GUN 12000
#define DEFAULT_RANGE_ROCKET 15000
#define DEFAULT_MINRANGE_MORTAR 100
#define DEFAULT_MINRANGE_GUN 500
#define DEFAULT_MINRANGE_ROCKET 6000

private ["_logic","_operation","_args","_result"];

TRACE_1("ARTILLERY - input",_this);

_logic = param [0, objNull];
_operation = param [1, ""];
_args = param [2, objNull];
_result = nil;

switch(_operation) do {

    case "init": {

        if (isServer) then {

            // one module per AI commander (sync it to the OPCOM), or a single
            // unsynced module to serve every commander. First module also goes
            // into ALIVE_MilArtillery for console convenience.
            private _instances = missionNamespace getVariable ["ALIVE_MilArtilleryInstances", []];
            _instances pushBack _logic;
            missionNamespace setVariable ["ALIVE_MilArtilleryInstances", _instances];
            if (isNil "ALIVE_MilArtillery") then { ALIVE_MilArtillery = _logic; };

            // event log dispatch resolves the handler through these
            _logic setVariable ["super", QUOTE(SUPERCLASS)];
            _logic setVariable ["class", QUOTE(MAINCLASS)];

            private _debug = [_logic, "debug"] call MAINCLASS;
            private _intensity = [_logic, "intensity"] call MAINCLASS;

            // single dial scaling every throttle:
            // [cooldown base, cooldown jitter, dispersion m, rounds per mission, min contacts, max concurrent, rounds ledger, cb acquisition per shell]
            // min contacts follows the Target selectivity names: Low is Strict (3), Medium is Standard (2), High and
            // Extreme are Loose (1). Medium asked for 3 known enemies within 200 m of a target, as many as Strict, which
            // a fight rarely gathers, so at the default the artillery hardly ever fired.
            private _profile = switch (_intensity) do {
                case "LOW":  { [600, 120, 100, 4, 3, 1, 60, 0.05] };
                case "HIGH": { [300, 120, 50, 8, 1, 2, 120, 0.18] };
                // EXTREME - saturation mode. Short cooldown, fires on a single
                // contact, more rounds and ammunition. Its concurrency (index 5)
                // defaults to the "Scale with guns" mode (see the concurrency dial
                // + buildRegistry), so more guns mean more simultaneous fire.
                case "EXTREME": { [180, 60, 40, 10, 1, 2, 160, 0.25] };
                default      { [420, 120, 75, 6, 2, 1, 90, 0.10] };
            };

            // per-parameter fine tuning: each override replaces just its slice
            // of the preset when set to something other than "Use preset"
            private _cadence = [_logic, "cadenceLevel"] call MAINCLASS;
            if (_cadence != "PRESET") then {
                _profile set [0, switch (_cadence) do { case "LOW": {600}; case "HIGH": {300}; default {420} }];
            };
            private _spread = [_logic, "spreadLevel"] call MAINCLASS;
            if (_spread != "PRESET") then {
                _profile set [2, switch (_spread) do { case "LOW": {100}; case "HIGH": {50}; default {75} }];
            };
            private _rounds = [_logic, "roundsLevel"] call MAINCLASS;
            if (_rounds != "PRESET") then {
                _profile set [3, switch (_rounds) do { case "LOW": {4}; case "HIGH": {8}; default {6} }];
            };
            private _ammo = [_logic, "ammoLevel"] call MAINCLASS;
            if (_ammo != "PRESET") then {
                _profile set [6, switch (_ammo) do { case "LOW": {60}; case "HIGH": {120}; case "VERYHIGH": {240}; case "EXTREME": {500}; case "INFINITE": {1e7}; default {90} }];
            };
            private _selectivity = [_logic, "selectivityLevel"] call MAINCLASS;
            if (_selectivity != "PRESET") then {
                _profile set [4, switch (_selectivity) do { case "LOOSE": {1}; case "STRICT": {3}; default {2} }];
            };
            private _cb = [_logic, "counterBatteryLevel"] call MAINCLASS;
            if (_cb != "PRESET") then {
                _profile set [7, switch (_cb) do { case "OFF": {0}; case "LOW": {0.05}; case "HIGH": {0.18}; default {0.10} }];
            };

            // concurrency dial (index 5) - the one throttle with no preset
            // dimension of its own. PRESET follows intensity (EXTREME defaults to
            // scaling with guns); an explicit 1-4 sets a fixed cap; SCALE scales
            // with battery count. The scaling itself happens in buildRegistry,
            // which knows the live battery count; here we only flag the mode and
            // apply any fixed cap.
            private _concurrency = [_logic, "concurrencyLevel"] call MAINCLASS;
            private _concurrencyAuto = false;
            switch (_concurrency) do {
                case "PRESET": { if (_intensity == "EXTREME") then { _concurrencyAuto = true; }; };
                case "SCALE":  { _concurrencyAuto = true; };
                default {
                    private _n = parseNumber _concurrency;
                    if (_n >= 1) then { _profile set [5, _n]; };
                };
            };
            _logic setVariable ["concurrencyAuto", _concurrencyAuto];

            _logic setVariable ["intensityProfile", _profile];
            _logic setVariable ["batteryRegistry", []];
            _logic setVariable ["requestQueue", []];
            _logic setVariable ["activeMissions", 0];
            _logic setVariable ["cbContacts", []];
            _logic setVariable ["cbLastScan", 0];
            _logic setVariable ["cbRolled", []];

            // request-rate lever: resolve this module's [contactsPerScan, cooldown]
            // and stash it on the logic. resolveSides then publishes it per served
            // side (ALIVE_MilArtillery_requestRate_<SIDE>) so OPCOM reads a per-side
            // rate and two modules on different sides can run different rates.
            // Normal -> [0,0] (OPCOM's re-request stanza does nothing).
            _logic setVariable ["requestRateCfg", switch ([_logic, "requestRateLevel"] call MAINCLASS) do {
                case "HIGH": { [3, 45] };
                case "SURGE": { [6, 20] };
                default { [0, 0] };
            }];

            // settings are logged from the monitor once sides are resolved, so
            // the line can say WHICH commander this module serves

            [_logic,"listen"] call MAINCLASS;
            [_logic,"monitor"] call MAINCLASS;
        };

        _result = _logic;
    };

    // module attributes ------------------------------------------------------

    case "debug": {
        if (_args isEqualType true) then {
            _logic setVariable ["debug", _args];
        } else {
            // read the short name first, then the 3DEN property name (which the
            // editor writes directly), so the attribute works with or without a
            // framework copy to the short name
            _args = _logic getVariable ["debug", _logic getVariable ["ALiVE_mil_artillery_debug", false]];
        };
        if (_args isEqualType "") then {
            _args = (toLower _args) == "true";
        };
        if !(_args isEqualType true) then { _args = false; };
        _logic setVariable ["debug", _args];
        _result = _args;
    };

    case "intensity": {
        if (_args isEqualType "" && {_args != ""}) then {
            _args = toUpper _args;
        } else {
            _args = _logic getVariable ["intensity", _logic getVariable ["ALiVE_mil_artillery_intensity", "MEDIUM"]];
        };
        if !(_args isEqualType "") then { _args = "MEDIUM"; };
        _args = toUpper _args;
        _logic setVariable ["intensity", _args];
        _result = _args;
    };

    case "generateTasks": {
        if (_args isEqualType true) then {
            _logic setVariable ["generateTasks", _args];
        } else {
            _args = _logic getVariable ["generateTasks", _logic getVariable ["ALiVE_mil_artillery_generateTasks", true]];
        };
        if (_args isEqualType "") then {
            _args = (toLower _args) == "true";
        };
        if !(_args isEqualType true) then { _args = true; };
        _logic setVariable ["generateTasks", _args];
        _result = _args;
    };

    // danger-close: ignore the friendly-fire abort so batteries shell targets
    // even with friendly units in the impact area (default off - use with care)
    case "dangerClose": {
        if (_args isEqualType true) then {
            _logic setVariable ["dangerClose", _args];
        } else {
            _args = _logic getVariable ["dangerClose", _logic getVariable ["ALiVE_mil_artillery_dangerClose", false]];
        };
        if (_args isEqualType "") then {
            _args = (toLower _args) == "true";
        };
        if !(_args isEqualType true) then { _args = false; };
        _logic setVariable ["dangerClose", _args];
        _result = _args;
    };

    // Night Illumination (The Horny Latino on Discord, 18 Oct 2026): in the dark the guns put a flare over
    // a fight their side's men are in, where a player can see it. Default off.
    case "nightIllumination": {
        _args = _logic getVariable ["nightIllumination", _logic getVariable ["ALiVE_mil_artillery_nightIllumination", false]];
        if (_args isEqualType "") then { _args = (toLower _args) == "true" };
        if !(_args isEqualType true) then { _args = false };
        _result = _args;
    };

    // Missile launchers (The Horny Latino on Discord, 23 Oct 2026): a launcher with no artillery computer, such
    // as the MK41 VLS, is a battery too, each round one guided missile at a laser on the target. Default off.
    case "missileLaunchers": {
        _args = _logic getVariable ["missileLaunchers", _logic getVariable ["ALiVE_mil_artillery_missileLaunchers", false]];
        if (_args isEqualType "") then { _args = (toLower _args) == "true" };
        if !(_args isEqualType true) then { _args = false };
        _result = _args;
    };

    // real-fire radius (metres): a mission spawns visible guns and shells only
    // if a player is within this range of the target or the battery; beyond it
    // the mission resolves virtually on the ledger. Default 3000.
    case "visualRange": {
        _args = _logic getVariable ["visualRange", _logic getVariable ["ALiVE_mil_artillery_visualRange", "3000"]];
        // typed since #1083, so a number as well as the old dropdown's text; kept as text for the reader
        _args = str ((parseNumber format ["%1", _args]) max 500);
        _logic setVariable ["visualRange", _args];
        _result = _args;
    };

    // Blacklist markers (#1327): area markers the commander's batteries never fire into, names separated by
    // commas as in the placement modules. [position, spread] -> the marker that covers the aim or any point the
    // spread could put a shell, or "" when none does. A player's call from the Combat Support tablet isn't checked
    case "blacklisted": {
        _args params [["_pos", [], [[]]], ["_spread", 0, [0]]];
        _result = "";
        if (count _pos < 2) exitWith {};
        private _names = _logic getVariable ["blacklist", ""];
        if (_names isEqualType "") then { _names = [[_names, " ", ""] call CBA_fnc_replace, ","] call CBA_fnc_split };
        _names = _names select { _x isEqualType "" && {markerShape _x in ["RECTANGLE", "ELLIPSE"]} };
        if (_names isEqualTo []) exitWith {};
        _spread = _spread max 50; // rounds launched by script scatter at least this far (fnc_ARTILLERY_fireMission)
        {
            // the aim point on the marker's own axes, and how far it is from the marker's edge. Points on the spread's rim
            // alone missed a marker smaller than the gaps between them
            (markerSize _x) params ["_a", "_b"];
            _a = abs _a; _b = abs _b;
            private _dir = markerDir _x;
            private _off = [_pos select 0, _pos select 1] vectorDiff [(markerPos _x) select 0, (markerPos _x) select 1];
            private _px = abs (((_off select 0) * cos _dir) - ((_off select 1) * sin _dir));
            private _py = abs (((_off select 0) * sin _dir) + ((_off select 1) * cos _dir));
            private _away = if (markerShape _x == "RECTANGLE") then {
                sqrt (((((_px - _a) max 0)) ^ 2) + ((((_py - _b) max 0)) ^ 2))
            } else {
                // the furthest the point lies beyond the ellipse in any direction: never more than the true distance, so a
                // long thin one errs towards refusing
                private _most = 0;
                for "_d" from 0 to 90 step 5 do {
                    _most = _most max ((_px * cos _d) + (_py * sin _d) - sqrt (((_a * cos _d) ^ 2) + ((_b * sin _d) ^ 2)));
                };
                _most
            };
            if (_away <= _spread) exitWith { _result = _x };
        } forEach _names;
    };

    // call-for-fire rate: Normal / High / Surge. Broadcast to OPCOM at init so
    // its contact response fans more fire missions across known enemy contacts.
    case "requestRateLevel": {
        _args = _logic getVariable ["requestRateLevel", _logic getVariable ["ALiVE_mil_artillery_requestRateLevel", "NORMAL"]];
        if !(_args isEqualType "") then { _args = "NORMAL"; };
        _args = toUpper _args;
        _logic setVariable ["requestRateLevel", _args];
        _result = _args;
    };

    // fine-tuning overrides - "PRESET" defers to the intensity dial
    case "cadenceLevel";
    case "concurrencyLevel";
    case "spreadLevel";
    case "roundsLevel";
    case "selectivityLevel";
    case "counterBatteryLevel";
    case "ammoLevel": {
        private _attr = _operation;
        if (_args isEqualType "" && {_args != ""}) then {
            _args = toUpper _args;
        } else {
            _args = _logic getVariable [_attr, _logic getVariable [format ["ALiVE_mil_artillery_%1", _attr], "PRESET"]];
        };
        if !(_args isEqualType "") then { _args = "PRESET"; };
        _args = toUpper _args;
        _logic setVariable [_attr, _args];
        _result = _args;
    };

    // side ownership -------------------------------------------------------------

    // Derive which sides this module serves from the OPCOM modules synced to it.
    // A module with nothing synced serves every side not claimed by a synced one.
    // First module to claim a side wins; a competing claim is logged once.
    case "resolveSides": {

        private _handled = [];
        private _asymBySide = [];
        {
            if ((typeOf _x) == "ALiVE_mil_OPCOM") then {
                private _handler = _x getVariable "handler";
                if (!isNil "_handler" && {_handler isEqualType []}) then {
                    private _oSide = toUpper ([_handler,"side",""] call ALiVE_fnc_hashGet);
                    if (_oSide != "") then {
                        _handled pushBackUnique _oSide;
                        if (([_handler,"controltype",""] call ALiVE_fnc_hashGet) == "asymmetric") then {
                            _asymBySide pushBackUnique _oSide;
                        };
                    };
                };
            };
        } forEach (synchronizedObjects _logic);

        private _claims = missionNamespace getVariable ["ALIVE_MilArtillerySideClaims", []];
        // release orphaned claims: module logics that no longer exist, and
        // this module's own claims for sides it no longer handles (re-sync)
        _claims = _claims select {
            !isNull (_x select 1)
            && {!((_x select 1) isEqualTo _logic) || {(_x select 0) in _handled}}
        };
        private _final = [];
        {
            private _side = _x;
            private _idx = _claims findIf { (_x select 0) == _side };
            if (_idx == -1) then {
                _claims pushBack [_side, _logic];
                _final pushBack _side;
            } else {
                if (((_claims select _idx) select 1) isEqualTo _logic) then {
                    _final pushBack _side;
                } else {
                    private _warned = _logic getVariable ["sideClaimWarned", []];
                    if !(_side in _warned) then {
                        _warned pushBack _side;
                        _logic setVariable ["sideClaimWarned", _warned];
                        ["ALiVE MIL_ARTILLERY - side %1 is already served by another Military AI Commander Artillery module; this module ignores it", _side] call ALiVE_fnc_dump;
                    };
                };
            };
        } forEach _handled;
        missionNamespace setVariable ["ALIVE_MilArtillerySideClaims", _claims];

        _logic setVariable ["handledSides", _final];
        // publish this module's request rate per served side so OPCOM reads the
        // right rate for its commander's side (sides are arbitrated to one module
        // each, so no cross-module clobber; two modules on different sides can run
        // different Call-for-fire rates)
        {
            missionNamespace setVariable [format ["ALIVE_MilArtillery_requestRate_%1", _x], _logic getVariable ["requestRateCfg", [0,0]]];
        } forEach _final;

        // A module with nothing synced to it serves every side no other module has
        // claimed, but it resolves an empty side list, so the loop above published
        // nothing for it. The commander then read the default and skipped the whole
        // multi-target fan-out, which meant the Call-for-fire rate lever did nothing
        // at all in the unsynced setup - the very one the setup notes recommend.
        // Publish for the sides this module actually covers, matching sideInScope.
        if (count _final == 0
            && {((synchronizedObjects _logic) findIf { (typeOf _x) == "ALiVE_mil_OPCOM" }) == -1}) then {
            private _rate = _logic getVariable ["requestRateCfg", [0,0]];
            {
                private _side = _x;
                if ((_claims findIf { (_x select 0) == _side }) == -1) then {
                    missionNamespace setVariable [format ["ALIVE_MilArtillery_requestRate_%1", _side], _rate];
                };
            } forEach ["EAST", "WEST", "GUER"];
        };
        // counter-battery requests inherit the commander's control type -
        // asymmetric commanders answer with mortars only (processRequest gate).
        // Built from the arbitrated set so a lost side can't linger here
        _logic setVariable ["asymSides", _asymBySide select { _x in _final }];

        // two unsynced modules would silently double-serve every side; warn
        // once so the mission maker splits them by syncing to commanders.
        // "Unsynced" is judged by the actual sync links, not handledSides -
        // a synced module resolves empty sides until its commander finishes
        // initialising and must not trip this
        if (count _final == 0
            && {!(_logic getVariable ["unsyncedWarned", false])}
            && {((synchronizedObjects _logic) findIf { (typeOf _x) == "ALiVE_mil_OPCOM" }) == -1}) then {
            private _otherIdx = (missionNamespace getVariable ["ALIVE_MilArtilleryInstances", []]) findIf {
                !(_x isEqualTo _logic) && {!isNull _x}
                && {((synchronizedObjects _x) findIf { (typeOf _x) == "ALiVE_mil_OPCOM" }) == -1}
            };
            if (_otherIdx >= 0) then {
                _logic setVariable ["unsyncedWarned", true];
                ["ALiVE MIL_ARTILLERY - more than one module has no synced AI commander; each will serve every unclaimed side and fire twice - sync the modules to commanders to split them"] call ALiVE_fnc_dump;
            };
        };
        _result = _final;
    };

    case "sideInScope": {
        private _sideText = toUpper _args;
        private _handled = _logic getVariable ["handledSides", []];
        if (count _handled > 0) exitWith { _result = _sideText in _handled; };
        // unsynced module: cover any side no synced module has claimed
        private _claims = missionNamespace getVariable ["ALIVE_MilArtillerySideClaims", []];
        _result = (_claims findIf { (_x select 0) == _sideText && {!((_x select 1) isEqualTo _logic)} }) == -1;
    };

    // battery registry ---------------------------------------------------------

    case "buildRegistry": {

        private _debug = [_logic, "debug"] call MAINCLASS;
        private _registry = _logic getVariable ["batteryRegistry", []];
        private _ledgerSize = (_logic getVariable ["intensityProfile", [420,120,75,6,2,1,90]]) select 6;
        // Missile launchers: a launcher with no artillery computer (the MK41 VLS) is a battery too. Read
        // once per sweep; with it off a launcher is never even tested
        private _missileOn = [_logic, "missileLaunchers"] call MAINCLASS;

        private _knownEntityIDs = [];
        {
            _knownEntityIDs pushBack ([_x,"entityID"] call ALiVE_fnc_hashGet);
        } forEach _registry;

        // drop records whose crew profile no longer exists or whose guns are
        // all destroyed - a dead battery must not keep winning "nearest" picks
        // and burning the concurrency slot on 90s crewed-gun timeouts
        private _live = [];
        {
            private _record = _x;
            private _entityID = [_record,"entityID"] call ALiVE_fnc_hashGet;
            private _entityProfile = [ALIVE_profileHandler, "getProfile", _entityID] call ALIVE_fnc_profileHandler;
            private _gunsAlive = ([_record,"vehicleIDs",[]] call ALiVE_fnc_hashGet) select {
                !isNil { [ALIVE_profileHandler, "getProfile", _x] call ALIVE_fnc_profileHandler }
            };
            private _recSide = [_record,"side"] call ALiVE_fnc_hashGet;
            private _recSideText = if (_recSide isEqualType west) then { toUpper str _recSide } else { toUpper _recSide };
            if (!isNil "_entityProfile" && {count _gunsAlive > 0} && {[_logic,"sideInScope",_recSideText] call MAINCLASS}) then {
                [_record,"vehicleIDs",_gunsAlive] call ALiVE_fnc_hashSet;
                _live pushBack _record;
            } else {
                // Said always, not only with debug on: a commander's seven rocket batteries went one by one over
                // five hours with nothing in the log (RSS7, 13 Nov), and its guns then refused every grid
                private _why = if (isNil "_entityProfile") then {"crew profile gone"} else {
                    if (count _gunsAlive == 0) then {"all guns destroyed"} else {"side no longer served"}
                };
                ["ALiVE MIL_ARTILLERY - battery %1 (%2, %3) lost: %4. %5 left", _entityID, _recSideText, [_record,"kind","gun"] call ALiVE_fnc_hashGet,
                    _why, count _live + ((count _registry) - _forEachIndex - 1)] call ALiVE_fnc_dump;
            };
        } forEach _registry;
        _registry = _live;

        // sweep vehicle profiles for artillery pieces and group them into
        // batteries by their commanding crew entity
        private _profiles = [ALIVE_profileHandler, "profiles"] call ALIVE_fnc_hashGet;
        {
            private _profile = _x;
            // A record that is damaged, or being cleared by another script while it is read, can hand back a value of
            // the wrong type. It is skipped, so the guns listed after it are still found (#1339)
            if (([_profile,"type",""] call ALiVE_fnc_hashGet) isEqualTo "vehicle") then {
                private _class = [_profile,"vehicleClass",""] call ALiVE_fnc_hashGet;
                if !(_class isEqualType "") then { _class = "" };

                private _classMissile = _class != "" && {_missileOn} && {[_class, "isLauncher"] call ALIVE_fnc_missileArtillery};

                if (_class != "" && {_classMissile || {[_class] call ALIVE_fnc_isArtillery}}) then {
                    private _entities = [_profile,"entitiesInCommandOf",[]] call ALiVE_fnc_hashGet;
                    if !(_entities isEqualType []) then { _entities = [] };

                    // static weapons (towed guns, mortars) have no driver seat,
                    // so their crew never counts as "commanding" - derive the
                    // crew entity from the vehicle's assignment keys instead
                    if (count _entities == 0) then {
                        private _assignments = [_profile,"vehicleAssignments",[[],[],[]]] call ALiVE_fnc_hashGet;
                        if (_assignments isEqualType [] && {count _assignments > 1} && {(_assignments select 1) isEqualType []} && {count (_assignments select 1) > 0}) then {
                            _entities = +(_assignments select 1);
                        };
                    };

                    // a launcher crewed by UAV AI (the MK41 VLS) has no crew profile: the profile system never
                    // profiles UAV crews, and the launcher spawns with its own. The launcher itself stands in
                    // for the crew, so the record names its vehicle profile as the battery
                    private _crewless = false;
                    if (count _entities == 0 && {_classMissile}) then {
                        _entities = [[_profile,"profileID",""] call ALiVE_fnc_hashGet];
                        _crewless = true;
                    };

                    if (count _entities > 0) then {
                        private _entityID = _entities select 0;

                        if !(_entityID in _knownEntityIDs) then {
                            // new battery - collect every artillery vehicle this crew commands
                            private _entityProfile = [ALIVE_profileHandler, "getProfile", _entityID] call ALIVE_fnc_profileHandler;

                            // only batteries of the sides this module serves
                            private _crewSide = if (isNil "_entityProfile") then { 0 } else { [_entityProfile,"side",""] call ALiVE_fnc_hashGet };
                            if (_crewSide isEqualType "" && {[_logic,"sideInScope", _crewSide] call MAINCLASS}) then {
                                // same static-weapon caveat as above: fall back
                                // to the entity's assignment keys (vehicle IDs)
                                private _candidateVehicles = if (_crewless) then { [_entityID] } else { [_entityProfile,"vehiclesInCommandOf",[]] call ALiVE_fnc_hashGet };
                                if !(_candidateVehicles isEqualType []) then { _candidateVehicles = [] };
                                if (count _candidateVehicles == 0) then {
                                    private _eAssignments = [_entityProfile,"vehicleAssignments",[[],[],[]]] call ALiVE_fnc_hashGet;
                                    if (_eAssignments isEqualType [] && {count _eAssignments > 1} && {(_eAssignments select 1) isEqualType []}) then {
                                        _candidateVehicles = +(_eAssignments select 1);
                                    };
                                };
                                private _vehicleIDs = [];
                                {
                                    private _vp = [ALIVE_profileHandler, "getProfile", _x] call ALIVE_fnc_profileHandler;
                                    if (!isNil "_vp") then {
                                        private _vc = [_vp,"vehicleClass",""] call ALiVE_fnc_hashGet;
                                        // a battery is all launchers or all guns: each kind fires its own way
                                        if (_vc isEqualType "" && {_vc != ""} && {if (_classMissile) then { [_vc, "isLauncher"] call ALIVE_fnc_missileArtillery } else { [_vc] call ALIVE_fnc_isArtillery }}) then {
                                            _vehicleIDs pushBack _x;
                                        };
                                    };
                                } forEach _candidateVehicles;

                                // a missile launcher at sea profiled at the waterline: noted once, never a battery
                                if (_classMissile && {count _vehicleIDs > 0}) then {
                                    private _vp0 = [ALIVE_profileHandler, "getProfile", _vehicleIDs select 0] call ALIVE_fnc_profileHandler;
                                    if (surfaceIsWater ([_vp0,"position",[0,0,0]] call ALiVE_fnc_hashGet) && {([_logic, "launcherDeckASL", _vp0] call MAINCLASS) < 2}) then {
                                        private _skipped = _logic getVariable ["awashLaunchers", []];
                                        if !((_vehicleIDs select 0) in _skipped) then {
                                            _skipped pushBack (_vehicleIDs select 0);
                                            _logic setVariable ["awashLaunchers", _skipped];
                                            ["ALiVE MIL_ARTILLERY - %1 (%2) is at sea with no deck under it, so it can't fire and isn't used. Place it on a ship's deck or on land", _class, _vehicleIDs select 0] call ALiVE_fnc_dump;
                                        };
                                        _vehicleIDs = [];
                                    };
                                };

                                if (count _vehicleIDs > 0) then {
                                    private _kind = "gun";
                                    private _range = DEFAULT_RANGE_GUN;
                                    private _minRange = DEFAULT_MINRANGE_GUN;
                                    private _probed = false;
                                    private _deckASL = -1;
                                    if (_classMissile) then {
                                        // the missile's own lock range, read from config: nothing to measure
                                        // later, so the battery counts as probed
                                        _kind = "missile";
                                        private _mMag = [_class, "HE"] call ALIVE_fnc_getArtyMagazineType;
                                        if (_mMag == "") then { _mMag = [_class, "CLUSTER"] call ALIVE_fnc_getArtyMagazineType };
                                        ([[_class, _mMag], "range"] call ALIVE_fnc_missileArtillery) params ["_mMin", "_mMax"];
                                        _range = _mMax;
                                        _minRange = _mMin;
                                        _probed = true;
                                        // a launcher at sea stands on a deck; one profiled at the waterline can't
                                        // fire (its missiles go into the sea), so it's no battery
                                        private _vp0 = [ALIVE_profileHandler, "getProfile", _vehicleIDs select 0] call ALIVE_fnc_profileHandler;
                                        if (surfaceIsWater ([_vp0,"position",[0,0,0]] call ALiVE_fnc_hashGet)) then {
                                            _deckASL = [_logic, "launcherDeckASL", _vp0] call MAINCLASS;
                                        };
                                    } else {
                                    if (_class isKindOf "StaticMortar" || {([_class] call ALIVE_fnc_getArtilleryType) == "MORTAR"}) then { // StaticMortar, or a tube placement's classifier finds by name or barrel
                                        _kind = "mortar";
                                        _range = DEFAULT_RANGE_MORTAR;
                                        _minRange = DEFAULT_MINRANGE_MORTAR;
                                    } else {
                                        // ask the shared test rather than reading the ordnance here.
                                        // Rocket artillery rarely answers to ROCKETS: a salvo modelled
                                        // as one submunition shot reads CLUSTER (the M270, the BM-21,
                                        // the Calliope), and the Grad lists HE alongside it, so reading
                                        // ordnance alone books all three in as howitzers - short of the
                                        // 6 km a rocket needs and blind to the 3 km beyond a gun's reach
                                        if ([_class] call ALiVE_fnc_isRocketArtillery) then {
                                            _kind = "rocket";
                                            _range = DEFAULT_RANGE_ROCKET;
                                            _minRange = DEFAULT_MINRANGE_ROCKET;
                                        };
                                    };
                                    };

                                    private _record = [] call ALIVE_fnc_hashCreate;
                                    [_record,"entityID",_entityID] call ALiVE_fnc_hashSet;
                                    [_record,"vehicleIDs",_vehicleIDs] call ALiVE_fnc_hashSet;
                                    [_record,"side",_crewSide] call ALiVE_fnc_hashSet;
                                    [_record,"faction",[_entityProfile,"faction",""] call ALiVE_fnc_hashGet] call ALiVE_fnc_hashSet;
                                    [_record,"kind",_kind] call ALiVE_fnc_hashSet;
                                    [_record,"maxRange",_range] call ALiVE_fnc_hashSet;
                                    [_record,"minRange",_minRange] call ALiVE_fnc_hashSet;
                                    // a missile battery's ledger is the missiles its launchers carry
                                    [_record,"rounds", if (_kind == "missile") then { (count _vehicleIDs) * ([_logic, "launcherLoad", _class] call MAINCLASS) } else { _ledgerSize }] call ALiVE_fnc_hashSet;
                                    [_record,"cooldownUntil",0] call ALiVE_fnc_hashSet;
                                    [_record,"state","IDLE"] call ALiVE_fnc_hashSet;
                                    if (_probed) then { [_record,"probed",true] call ALiVE_fnc_hashSet };
                                    if (_crewless) then { [_record,"crewless",true] call ALiVE_fnc_hashSet };
                                    if (_deckASL >= 0) then { [_record,"deckASL",_deckASL] call ALiVE_fnc_hashSet };

                                    // crew the profile is carrying across all its guns - a
                                    // battery with crew < guns is short a gunner somewhere
                                    private _crewCount = [_entityProfile,"unitCount",0] call ALiVE_fnc_hashGet;
                                    if !(_crewCount isEqualType 0) then {
                                        private _crewUnits = [_entityProfile,"units",[]] call ALiVE_fnc_hashGet;
                                        _crewCount = if (_crewUnits isEqualType []) then { count _crewUnits } else { 0 };
                                    };
                                    [_record,"crewCount",_crewCount] call ALiVE_fnc_hashSet;

                                    _registry pushBack _record;
                                    _knownEntityIDs pushBack _entityID;

                                    if (_debug) then {
                                        ["ALiVE MIL_ARTILLERY - battery registered: %1 side %2 faction %3 kind %4 guns %5 crew %6 class %7",
                                            _entityID,
                                            [_record,"side"] call ALiVE_fnc_hashGet,
                                            [_record,"faction"] call ALiVE_fnc_hashGet,
                                            _kind, count _vehicleIDs, _crewCount, _class] call ALiVE_fnc_dump;

                                        // everything the ordnance lookup could see for this gun, so a
                                        // battery that later refuses to fire can be read out of one log
                                        // rather than reproduced. The abort names the round it tried to
                                        // load; this names what it had to choose from. If those do not
                                        // meet, the lookup is the fault and this line says how - nothing
                                        // found at all means it is declared somewhere unread, while a
                                        // list of hull machine guns means it was read and misjudged.
                                        // Distinct names, not a count: a Calliope reporting eleven
                                        // magazines looks healthy until you see they are all the coax.
                                        private _cfgMags = _class call ALiVE_fnc_getArtyMagazines;
                                        private _distinct = _cfgMags arrayIntersect _cfgMags;
                                        ["ALiVE MIL_ARTILLERY - battery %1 ordnance: %2 magazine(s), %3 distinct %4, classified as %5, engaging %6m to %7m",
                                            _entityID, count _cfgMags, count _distinct,
                                            if (count _distinct > 10) then { (_distinct select [0,10]) + ["(more)"] } else { _distinct },
                                            _class call ALiVE_fnc_GetArtyRounds,
                                            _minRange, _range] call ALiVE_fnc_dump;
                                    };
                                };
                            };
                        };
                    };
                };
            };
        } forEach (_profiles select 2);

        _logic setVariable ["batteryRegistry", _registry];

        // report what the module has to work with. Always on (not gated on
        // debug) and only when the count changes, so late placements show up
        // without repeating the list on every refresh.
        private _count = count _registry;
        if (_count != (_logic getVariable ["lastRegistryCount", -1])) then {
            _logic setVariable ["lastRegistryCount", _count];
            // concurrency "Scale with guns" mode (the dial's SCALE value, and
            // EXTREME's default): scale the concurrency cap (intensityProfile
            // index 5) with the number of batteries available, capped at 4.
            // Recomputed on every count change - covers late placements and
            // post-load rebuilds. Fixed 1-4 caps are set at init and skip this.
            if (_logic getVariable ["concurrencyAuto", false]) then {
                private _prof = _logic getVariable ["intensityProfile", []];
                if (count _prof > 5) then {
                    _prof set [5, (_count min 4) max 1];
                    _logic setVariable ["intensityProfile", _prof];
                };
            };
            private _handled = _logic getVariable ["handledSides", []];
            private _scopeText = if (count _handled > 0) then { str _handled } else { "every unclaimed side (nothing synced)" };
            if (_count == 0) then {
                ["ALiVE MIL_ARTILLERY - no artillery batteries found for %1. Enable 'Place artillery units' on a placement module (or place profiled artillery in the editor) and give the faction artillery groups. Still watching for late placements.", _scopeText] call ALiVE_fnc_dump;
            } else {
                ["ALiVE MIL_ARTILLERY - %1 artillery batteries available (serving %2)", _count, _scopeText] call ALiVE_fnc_dump;
                // per-battery detail is debug-only; the count line above is the
                // always-on (change-only) mission feedback
                if (_debug) then {
                    {
                        private _ep = [ALIVE_profileHandler, "getProfile", [_x,"entityID"] call ALiVE_fnc_hashGet] call ALIVE_fnc_profileHandler;
                        private _bpos = if (!isNil "_ep") then { [_ep,"position"] call ALiVE_fnc_hashGet } else { [0,0,0] };
                        ["  - battery %1: side %2 faction %3 kind %4 guns %5 crew %6 grid %7",
                            [_x,"entityID"] call ALiVE_fnc_hashGet,
                            [_x,"side"] call ALiVE_fnc_hashGet,
                            [_x,"faction"] call ALiVE_fnc_hashGet,
                            [_x,"kind"] call ALiVE_fnc_hashGet,
                            count ([_x,"vehicleIDs"] call ALiVE_fnc_hashGet),
                            [_x,"crewCount",0] call ALiVE_fnc_hashGet,
                            mapGridPosition _bpos] call ALiVE_fnc_dump;
                    } forEach _registry;
                };
            };
        };

        _result = _registry;
    };

    // A missile launcher the commander fires (Missile launchers) is a UAV to the game, and a new object each
    // time the profile system spawns it. Each one is locked against UAV terminals for every player and holds
    // its fire as soon as it's seen, so nobody takes it over between missions (a launcher taken over sits its
    // missions out) and it doesn't launch at whatever the datalink shows. The fire mission does the same again
    // before it fires.
    // [launcher, its vehicle profile]: a launcher placed at sea stands on a ship's deck (BI's own missions mount
    // the MK41 on a destroyer, 11.66 m ASL). It's a static weapon to the game, not a ship, so when the profile
    // system spawns it nothing puts it back up there: it came up 10 m under water, and a launcher under water or
    // awash launches its missiles into the sea (they ended 3 m from it after 0.1 s). It's put back at the height
    // it was profiled at, read from where it was last despawned (the live profile's position follows the
    // vehicle down). Leaves a launcher on land alone. Returns true when it moved one
    case "floatLauncher": {
        _result = false;
        _args params ["_veh", "_vp", ["_want", -1]];
        if (isNull _veh) exitWith {};
        private _asl = getPosASL _veh;
        if (!surfaceIsWater _asl) exitWith {};
        // the height kept on the battery's record when it was registered, so a despawn on the sea bed can't lose it
        if (_want < 0) then { _want = [_logic, "launcherDeckASL", _vp] call MAINCLASS };
        if ((_asl select 2) > _want - 1) exitWith {};
        _veh setVelocity [0, 0, 0];
        _veh setPosASL [_asl select 0, _asl select 1, _want];
        _result = true;
        if ([_logic, "debug"] call MAINCLASS) then {
            ["ALiVE MIL_ARTILLERY - %1 put back on its deck: was %2 m ASL, now %3 m", typeOf _veh, round (_asl select 2), round _want] call ALiVE_fnc_dump;
        };
    };

    // a launcher's vehicle profile -> the height (m ASL) it was profiled at, from where it was placed or last
    // despawned; a position stored with no height counts as sea level
    case "launcherDeckASL": {
        private _vp = _args;
        private _p = +([_vp,"despawnPosition",[0,0,0]] call ALiVE_fnc_hashGet);
        if (((_p select 0) + (_p select 1)) == 0) then { _p = +([_vp,"position",[0,0,0]] call ALiVE_fnc_hashGet) };
        if (count _p < 3) then { _p set [2, 0] };
        _result = if ((_p select 2) == 0) then { 0 } else { (ATLToASL _p) select 2 };
    };

    // a launcher class -> the missiles it carries when full, HE and cluster: its ledger, which neither a virtual
    // mission nor a refill may take past what it can really fire
    case "launcherLoad": {
        private _mags = (_args call ALIVE_fnc_getArtyMagazines);
        _mags = _mags arrayIntersect _mags;
        private _n = 0;
        {
            if ((["HE", _x, true] call ALIVE_fnc_isMagazineOfOrdnanceType) || {["CLUSTER", _x, true] call ALIVE_fnc_isMagazineOfOrdnanceType}) then {
                _n = _n + getNumber (configFile >> "CfgMagazines" >> _x >> "count");
            };
        } forEach _mags;
        _result = _n;
    };

    case "lockLaunchers": {
        if !([_logic, "missileLaunchers"] call MAINCLASS) exitWith {};
        {
            if (([_x,"kind",""] call ALiVE_fnc_hashGet) == "missile") then {
                private _rec = _x;
                {
                    private _vp = [ALIVE_profileHandler, "getProfile", _x] call ALIVE_fnc_profileHandler;
                    if (!isNil "_vp" && {[_vp,"active",false] call ALiVE_fnc_hashGet}) then {
                        private _veh = [_vp,"vehicle",objNull] call ALiVE_fnc_hashGet;
                        if (!isNil "_veh" && {!isNull _veh} && {alive _veh} && {!isNull gunner _veh}
                            && {!(_veh getVariable ["ALiVE_artyLocked", false])}) then {
                            _veh setVariable ["ALiVE_artyLocked", true];
                            [_logic, "floatLauncher", [_veh, _vp, [_rec,"deckASL",-1] call ALiVE_fnc_hashGet]] call MAINCLASS;
                            [[_veh, [_veh], []], "setup"] call ALIVE_fnc_missileArtillery;
                            // set where the crew's group is local (a headless client can own it)
                            private _g = group gunner _veh;
                            [_g, "BLUE"] remoteExec ["setCombatMode", groupOwner _g];
                        };
                    };
                } forEach ([_x,"vehicleIDs",[]] call ALiVE_fnc_hashGet);
            };
        } forEach (_logic getVariable ["batteryRegistry", []]);
    };

    // events -------------------------------------------------------------------

    case "listen": {
        private _listenerID = [ALIVE_eventLog, "addListener",[_logic, ["ARTY_REQUEST","ARTY_RESUPPLY_ARRIVED"]]] call ALIVE_fnc_eventLog;
        _logic setVariable ["listenerID", _listenerID];
    };

    case "handleEvent": {
        if (_args isEqualType []) then {
            private _event = _args;
            private _type = [_event, "type"] call ALIVE_fnc_hashGet;
            switch (_type) do {
                case "ARTY_REQUEST": {
                    // the event log only holds a handful of events - copy the
                    // request into the module's own queue immediately, but only
                    // when the requesting side is one this module serves
                    private _data = [_event, "data"] call ALIVE_fnc_hashGet;
                    if ([_logic,"sideInScope", str (_data select 3)] call MAINCLASS) then {
                        private _queue = _logic getVariable ["requestQueue", []];
                        if (count _queue < 12) then {
                            _queue pushBack _data;
                            _logic setVariable ["requestQueue", _queue];
                        };
                    };
                };
                // a LOGCOM convoy reached a dry battery - refill it
                case "ARTY_RESUPPLY_ARRIVED": {
                    private _data = [_event, "data"] call ALIVE_fnc_hashGet;
                    [_logic,"refillBattery", _data select 0] call MAINCLASS;
                };
            };
        };
    };

    // main loop ------------------------------------------------------------------

    case "monitor": {

        if ([_logic,"debug"] call MAINCLASS) then {
            ["ALiVE MIL_ARTILLERY - monitor case reached (isServer %1)", isServer] call ALiVE_fnc_dump;
        };

        if (isServer) then {
            [_logic] spawn {
                params ["_logic"];

                private _monDebug = [_logic,"debug"] call ALIVE_fnc_MilArtillery;
                if (_monDebug) then {
                    ["ALiVE MIL_ARTILLERY - monitor thread live, waiting for the profile system"] call ALiVE_fnc_dump;
                };

                // wait for the profile system, then let placement finish so the
                // first registry scan sees the guns the placement modules spawn.
                // (No sleep inside waitUntil - it has no effect there and can
                // abort the thread.)
                waitUntil { !isNil "ALIVE_profileHandler" };
                sleep 20;

                // heal despawn-holds frozen by a war-state save made while a
                // fire mission was in flight: the mission thread is gone after
                // load, so any marked hold is stale by definition. The war-state
                // import runs inside profile-system init - wait for it so the
                // loaded profiles exist before the one-shot sweep runs
                waitUntil { missionNamespace getVariable ["ALIVE_profileSystemInit", false] };
                if (isNil "ALIVE_artyHoldSweepDone") then {
                    ALIVE_artyHoldSweepDone = true;
                    private _healed = 0;
                    {
                        if (_x isEqualType [] && {[_x,"ALiVE_artyHold",false] call ALiVE_fnc_hashGet}) then {
                            [_x,"ALiVE_artyHold",false] call ALiVE_fnc_hashSet;
                            if (([_x,"type",""] call ALiVE_fnc_hashGet) == "vehicle") then {
                                [_x,"spawnType",[]] call ALiVE_fnc_profileVehicle;
                            } else {
                                [_x,"spawnType",[]] call ALiVE_fnc_profileEntity;
                            };
                            _healed = _healed + 1;
                        };
                    } forEach (([ALIVE_profileHandler, "profiles"] call ALIVE_fnc_hashGet) select 2);
                    if (_healed > 0) then {
                        ["ALiVE MIL_ARTILLERY - cleared %1 stale despawn-hold(s) left by a mid-mission save", _healed] call ALiVE_fnc_dump;
                    };
                };

                // counter-battery watch: one global shell detector shared by all
                // instances; the guard is set FIRST so two monitors racing in the
                // scheduler can't both install. Records one event per firer per
                // volley (60s coalescing window), pruned at 120s, capped at 30
                if (isNil "ALIVE_artyShellWatchInstalled") then {
                    ALIVE_artyShellWatchInstalled = true;
                    // single shared buffer, created once and only ever mutated
                    // IN PLACE - writing back a filtered copy would let the
                    // unscheduled handler and scheduled threads overwrite each
                    // other's updates
                    if (isNil "ALIVE_artyShellEvents") then { ALIVE_artyShellEvents = []; };
                    private _handle = addMissionEventHandler ["ArtilleryShellFired", {
                        params ["_vehicle","_weapon","_ammo","_gunner"];
                        private _pid = _vehicle getVariable ["profileID", ""];
                        if (_pid == "") exitWith {};
                        // a flare over a night fight (Night Illumination) doesn't give the battery away
                        if (_vehicle getVariable ["ALiVE_artyIllumOnly", false]) exitWith {};
                        private _events = ALIVE_artyShellEvents;
                        private _idx = _events findIf { (_x select 0) == _pid && {time - (_x select 3) < 60} };
                        if (_idx >= 0) then {
                            private _e = _events select _idx;
                            _e set [1, getPosATL _vehicle];
                            _e set [3, time];
                            _e set [4, (_e select 4) + 1];
                        } else {
                            private _side = if (!isNull _gunner) then { side group _gunner } else { side _vehicle };
                            // [profileID, firing pos, side, last shell time, shells, volley id]
                            _events pushBack [_pid, getPosATL _vehicle, toUpper str _side, time, 1, time];
                        };
                        for "_i" from (count _events - 1) to 0 step -1 do {
                            if (time - ((_events select _i) select 3) >= 120) then { _events deleteAt _i; };
                        };
                        while {count _events > 30} do { _events deleteAt 0; };
                    }];
                    if (_monDebug) then {
                        ["ALiVE MIL_ARTILLERY - counter-battery watch installed (ArtilleryShellFired handle %1)", _handle] call ALiVE_fnc_dump;
                    };
                };

                if (_monDebug) then {
                    ["ALiVE MIL_ARTILLERY - monitor started, scanning for artillery batteries"] call ALiVE_fnc_dump;
                };

                private _tick = 0;
                while {!isNull _logic} do {
                    // rebuild on the first pass and periodically after, so late
                    // placements and editor batteries are picked up. Sides are
                    // re-resolved first so late-inited or re-synced commanders
                    // are honoured.
                    // This and the rest of the pass each run in their own script and are waited for: a script error
                    // (a group record read while it was being cleared, #1339) ends that part of this pass only
                    if (_tick mod 8 == 0) then {
                        private _scan = [_logic] spawn {
                            params ["_logic"];
                            [_logic,"resolveSides"] call ALIVE_fnc_MilArtillery;
                            [_logic,"buildRegistry"] call ALIVE_fnc_MilArtillery;
                        };
                        waitUntil { scriptDone _scan };
                    };

                    private _pass = [_logic, _tick] spawn {
                    params ["_logic", "_tick"];

                    // one settings line per module, once the served sides are known
                    if (_tick == 0 && {[_logic, "debug"] call ALIVE_fnc_MilArtillery}) then {
                        private _handled = _logic getVariable ["handledSides", []];
                        private _scopeText = if (count _handled > 0) then { str _handled } else { "every unclaimed side (nothing synced)" };
                        private _p = _logic getVariable ["intensityProfile", [420,120,75,6,2,1,90]];
                        ["ALiVE MIL_ARTILLERY - module serving %1: intensity %2 -> cooldown %3+%4s dispersion %5m rounds %6 minContacts %7 concurrent %8 ledger %9 cbAcquire %10",
                            _scopeText, [_logic,"intensity"] call ALIVE_fnc_MilArtillery,
                            _p select 0, _p select 1, _p select 2, _p select 3, _p select 4, _p select 5, _p select 6, _p param [7, 0.10]] call ALiVE_fnc_dump;
                    };

                    // a commander with Strike Drones may answer some of the requests with one first (#1328); no commander has them by default
                    private _drones = !isNil "ALiVE_strikeDroneCommanders";
                    if (_drones) then { ["share", [_logic]] call ALIVE_fnc_OPCOMstrikeDrone };

                    private _queue = _logic getVariable ["requestQueue", []];
                    private _rr = _logic getVariable ["requestRateCfg", [0,0]];
                    if ((_rr select 0) > 0) then {
                        // request-rate lever raised: drain up to the free
                        // concurrency slots per tick so the extra requests reach
                        // the guns instead of trickling one per ~20s
                        private _maxCon = (_logic getVariable ["intensityProfile", [420,120,75,6,2,1,90]]) select 5;
                        private _drained = 0;
                        while { count _queue > 0 && {_drained < _maxCon} && {(_logic getVariable ["activeMissions", 0]) < _maxCon} } do {
                            private _request = _queue deleteAt 0;
                            _logic setVariable ["requestQueue", _queue];
                            private _fired = [_logic,"processRequest",_request] call ALIVE_fnc_MilArtillery;
                            // no gun could answer it: a strike drone may
                            if (_drones && {isNil "_fired"}) then { ["unanswered", [_request, _logic]] call ALIVE_fnc_OPCOMstrikeDrone };
                            _drained = _drained + 1;
                            _queue = _logic getVariable ["requestQueue", []];
                        };
                    } else {
                        // default: one request per tick (unchanged)
                        if (count _queue > 0) then {
                            private _request = _queue deleteAt 0;
                            _logic setVariable ["requestQueue", _queue];
                            private _fired = [_logic,"processRequest",_request] call ALIVE_fnc_MilArtillery;
                            // no gun could answer it: a strike drone may
                            if (_drones && {isNil "_fired"}) then { ["unanswered", [_request, _logic]] call ALIVE_fnc_OPCOMstrikeDrone };
                        };
                    };

                    // counter-battery: age tracks and roll acquisition against
                    // fresh enemy fire every tick; convert surviving tracks into
                    // fire requests on a slower beat (~60-100s)
                    [_logic,"cbScan"] call ALIVE_fnc_MilArtillery;
                    if (_tick mod 4 == 0) then {
                        [_logic,"cbConvert"] call ALIVE_fnc_MilArtillery;
                    };
                    // a flare over a night fight (Night Illumination), about once a minute
                    if (_tick mod 3 == 1) then {
                        [_logic,"illumScan"] call ALIVE_fnc_MilArtillery;
                    };
                    // a missile launcher just spawned is locked against UAV terminals and holds its fire
                    [_logic,"lockLaunchers"] call ALIVE_fnc_MilArtillery;

                    // dry batteries request resupply, capped so they don't all
                    // dispatch at once (reuses the concurrency dial)
                    private _resupplyCap = (_logic getVariable ["intensityProfile", [420,120,75,6,2,1,90]]) select 5;
                    private _registry = _logic getVariable ["batteryRegistry", []];
                    private _resupplying = { ([_x,"state"] call ALiVE_fnc_hashGet) == "RESUPPLYING" } count _registry;
                    {
                        if (_resupplying >= _resupplyCap) exitWith {};
                        if (([_x,"state"] call ALiVE_fnc_hashGet) == "DRY") then {
                            [_logic,"requestResupply",_x] call ALIVE_fnc_MilArtillery;
                            _resupplying = _resupplying + 1;
                        };
                    } forEach _registry;
                    };
                    waitUntil { scriptDone _pass };

                    _tick = _tick + 1;
                    uiSleep (15 + random 10);
                };
            };
        };
    };

    // resupply -------------------------------------------------------------------

    // A battery has shot dry. Ask any LOGCOM module for a supply convoy (visible
    // immersion) AND arm a guaranteed fallback timer so the ledger always
    // refills even with no logistics module in the mission. The battery holds
    // in "RESUPPLYING" until refillBattery flips it back to IDLE - that state
    // keeps the DRY scan from re-raising it and processRequest from re-firing it.
    case "requestResupply": {

        private _record = _args;
        private _entityID = [_record,"entityID"] call ALiVE_fnc_hashGet;
        private _entityProfile = [ALIVE_profileHandler, "getProfile", _entityID] call ALIVE_fnc_profileHandler;
        if (isNil "_entityProfile") exitWith {};

        private _pos = [_entityProfile,"position"] call ALiVE_fnc_hashGet;
        private _recSide = [_record,"side"] call ALiVE_fnc_hashGet;
        private _sideText = if (_recSide isEqualType west) then { str _recSide } else { toUpper _recSide };

        [_record,"state","RESUPPLYING"] call ALiVE_fnc_hashSet;

        private _profileSettings = _logic getVariable ["intensityProfile", [420,120,75,6,2,1,90]];

        if ([_logic, "debug"] call MAINCLASS) then {
            ["ALiVE MIL_ARTILLERY - battery %1 is dry, requesting resupply to %2", _entityID, mapGridPosition _pos] call ALiVE_fnc_dump;
        };

        // guaranteed fallback: refill after a convoy-travel-scale delay whether
        // or not a truck ever arrives. refillBattery is idempotent, so if the
        // convoy arrives first this timer just no-ops.
        private _delay = (_profileSettings select 0) * 1.5 + random (_profileSettings select 1);
        [_logic, _entityID, _delay] spawn {
            params ["_logic","_entityID","_delay"];
            sleep _delay;
            [_logic,"refillBattery",_entityID] call ALIVE_fnc_MilArtillery;
        };

        // after the timer, so an error in asking can't leave the battery waiting for good
        // ask for a convoy (a LOGCOM module answers with ARTY_RESUPPLY_ARRIVED)
        private _event = ['ARTY_RESUPPLY_REQUEST', [_pos, _sideText, "ARTY", format ["ARTY-%1", _entityID], _entityID], "MilArtillery"] call ALIVE_fnc_event;
        [ALIVE_eventLog, "addEvent", _event] call ALIVE_fnc_eventLog;
    };

    // Single owner of the RESUPPLYING -> IDLE transition. Idempotent: only the
    // FIRST caller (convoy arrival OR fallback timer) refills; the other no-ops.
    case "refillBattery": {

        private _entityID = _args;
        private _registry = _logic getVariable ["batteryRegistry", []];
        private _idx = _registry findIf { ([_x,"entityID"] call ALiVE_fnc_hashGet) == _entityID };
        if (_idx < 0) exitWith {};

        private _record = _registry select _idx;
        if (([_record,"state"] call ALiVE_fnc_hashGet) != "RESUPPLYING") exitWith {};

        private _profileSettings = _logic getVariable ["intensityProfile", [420,120,75,6,2,1,90]];
        private _refill = _profileSettings select 6;
        // a missile launcher is rearmed for real, or the next mission would find it empty and go dry again at once:
        // a spawned one where it's local, a virtual one by dropping the load its profile saved, so it spawns full.
        // Its ledger is the missiles that gives it
        if (([_record,"kind",""] call ALiVE_fnc_hashGet) == "missile") then {
            _refill = 0;
            {
                private _vp = [ALIVE_profileHandler, "getProfile", _x] call ALIVE_fnc_profileHandler;
                if (!isNil "_vp") then {
                    _refill = _refill + ([_logic, "launcherLoad", [_vp,"vehicleClass",""] call ALiVE_fnc_hashGet] call MAINCLASS);
                    private _veh = [_vp,"vehicle",objNull] call ALiVE_fnc_hashGet;
                    if ([_vp,"active",false] call ALiVE_fnc_hashGet && {!isNil "_veh"} && {!isNull _veh}) then {
                        [_veh, { _this setVehicleAmmo 1 }] remoteExec ["call", _veh];
                    } else {
                        [_vp,"ammo",[]] call ALIVE_fnc_profileVehicle;
                    };
                };
            } forEach ([_record,"vehicleIDs",[]] call ALiVE_fnc_hashGet);
        };
        [_record,"rounds",_refill] call ALiVE_fnc_hashSet;
        [_record,"cooldownUntil",0] call ALiVE_fnc_hashSet;
        // deaf to counter-battery for one cooldown cycle: without this a
        // resupplied battery rejoins a counter-battery duel immediately and
        // two in-range batteries exchange fire forever on the resupply loop.
        // Organic contact requests are unaffected
        [_record,"cbDeafUntil", time + (_profileSettings select 0) + (_profileSettings select 1)] call ALiVE_fnc_hashSet;
        [_record,"state","IDLE"] call ALiVE_fnc_hashSet;

        if ([_logic, "debug"] call MAINCLASS) then {
            ["ALiVE MIL_ARTILLERY - battery %1 resupplied, %2 rounds back in the ledger", _entityID, _refill] call ALiVE_fnc_dump;
        };
    };

    // Debug/test: force an idle battery dry so the resupply path fires without
    // shooting it empty. Console: [ALIVE_MilArtillery,"debugDry"] call ALIVE_fnc_MilArtillery;
    case "debugDry": {
        private _record = [];
        {
            private _registry = _x getVariable ["batteryRegistry", []];
            private _idx = _registry findIf { ([_x,"state"] call ALiVE_fnc_hashGet) == "IDLE" };
            if (_idx >= 0) exitWith { _record = _registry select _idx; };
        } forEach (missionNamespace getVariable ["ALIVE_MilArtilleryInstances", [_logic]]);
        if (_record isEqualTo []) exitWith {
            ["ALiVE MIL_ARTILLERY - debugDry: no idle battery to dry out"] call ALiVE_fnc_dump;
        };
        [_record,"rounds",0] call ALiVE_fnc_hashSet;
        [_record,"state","DRY"] call ALiVE_fnc_hashSet;
        ["ALiVE MIL_ARTILLERY - debugDry: battery %1 forced dry - resupply dispatches on the next monitor tick", [_record,"entityID"] call ALiVE_fnc_hashGet] call ALiVE_fnc_dump;
    };

    // A mission's own call for fire on a position, as an observer it controls would make it:
    //   [ALIVE_MilArtillery, "observerRequest", [position, side, rounds, round type]] call ALIVE_fnc_MilArtillery;
    // rounds (default: the module's volley) and round type ("HE" default, "SMOKE", "ILLUM") are optional.
    // The nearest idle battery of that side with rounds, in range and off cooldown, fires a position-only mission
    // through the same fire-mission code as the commander's own (ranging round, then the volley), with the module's
    // concurrency limit and friendly-fire check. Searches every module instance. Returns true if a battery took it.
    case "observerRequest": {
        _args params [["_pos", [], [[]]], ["_side", west, [west]], ["_rounds", -1, [0]], ["_ordnance", "HE", [""]]];
        _result = false;
        if (count _pos < 2 || {(_pos distance2D [0,0,0]) < 10}) exitWith {};
        _pos = [_pos select 0, _pos select 1, 0];
        private _sideText = str _side;
        private _best = [];
        private _bestDist = 1e9;
        private _bestLogic = objNull;
        {
            private _instLogic = _x;
            private _maxConcurrent = (_instLogic getVariable ["intensityProfile", [420,120,75,6,2,1,90]]) param [5, 1];
            if ((_instLogic getVariable ["activeMissions", 0]) < _maxConcurrent) then {
                {
                    private _rec = _x;
                    private _recSide = [_rec,"side",""] call ALiVE_fnc_hashGet;
                    private _recSideText = if (_recSide isEqualType west) then { str _recSide } else { toUpper _recSide };
                    if ((([_rec,"state"] call ALiVE_fnc_hashGet) == "IDLE")
                        && {_recSideText == _sideText}
                        && {time > ([_rec,"cooldownUntil",0] call ALiVE_fnc_hashGet)}
                        && {([_rec,"rounds"] call ALiVE_fnc_hashGet) > 0}) then {
                        private _ep = [ALIVE_profileHandler, "getProfile", [_rec,"entityID"] call ALiVE_fnc_hashGet] call ALIVE_fnc_profileHandler;
                        if (!isNil "_ep") then {
                            private _d = ([_ep,"position"] call ALiVE_fnc_hashGet) distance2D _pos;
                            if (_d < (([_rec,"maxRange"] call ALiVE_fnc_hashGet) * 0.95)
                                && {_d > (([_rec,"minRange",300] call ALiVE_fnc_hashGet) max 300)}
                                && {_d < _bestDist}) then {
                                _best = _rec; _bestDist = _d; _bestLogic = _instLogic;
                            };
                        };
                    };
                } forEach (_instLogic getVariable ["batteryRegistry", []]);
            };
        } forEach (missionNamespace getVariable ["ALIVE_MilArtilleryInstances", [_logic]]);
        if (_best isEqualTo []) exitWith {
            if ([_logic, "debug"] call MAINCLASS) then {
                ["ALiVE MIL_ARTILLERY - observerRequest: no idle %1 battery with rounds in range of %2", _sideText, _pos] call ALiVE_fnc_dump;
            };
        };
        private _blMarker = [_bestLogic, "blacklisted", [_pos, (_bestLogic getVariable ["intensityProfile", [420,120,75]]) param [2, 75]]] call MAINCLASS;
        if (_blMarker != "") exitWith {
            ["ALiVE MIL_ARTILLERY - observerRequest: %1 is in the blacklist marker %2, so nothing fires", _pos apply { round _x }, _blMarker] call ALiVE_fnc_dump;
        };
        ["ALiVE MIL_ARTILLERY - observerRequest: battery %1 fires on %2 (%3 m)", [_best,"entityID"] call ALiVE_fnc_hashGet, _pos apply { round _x }, round _bestDist] call ALiVE_fnc_dump;
        [_best,"state","FIRING"] call ALiVE_fnc_hashSet;
        _bestLogic setVariable ["activeMissions", (_bestLogic getVariable ["activeMissions", 0]) + 1];
        [_bestLogic, _best, "", _pos, false, _ordnance, _rounds] spawn ALIVE_fnc_MilArtilleryFireMission;
        _result = true;
    };

    // Debug / test: force the nearest ammo'd battery to fire at a position.
    // Console:
    //   [ALIVE_MilArtillery, "debugStrike", screenToWorld [0.5,0.5]] call ALIVE_fnc_MilArtillery;
    //   [ALIVE_MilArtillery, "debugStrike", "strike"] call ALIVE_fnc_MilArtillery;          (marker name or label)
    //   [ALIVE_MilArtillery, "debugStrike", ["strike", east]] call ALIVE_fnc_MilArtillery;  (restrict to a side's batteries)
    case "debugStrike": {

        private _pos = _args;
        private _sideFilter = "";

        // optional [target, side] form - restrict the battery pick to one side
        if (_pos isEqualType [] && {count _pos == 2} && {(_pos select 1) isEqualType west}) then {
            _sideFilter = str (_pos select 1);
            _pos = _pos select 0;
        };

        // accept a marker string: resolve by marker variable-name first, then
        // fall back to matching the marker's text / description field (Eden
        // markers are often labelled but not named)
        if (_pos isEqualType "") then {
            private _mName = _pos;
            _pos = getMarkerPos _mName;
            if (_pos distance2D [0,0,0] < 10) then {
                private _hit = allMapMarkers select { markerText _x == _mName };
                _pos = if (count _hit > 0) then { getMarkerPos (_hit select 0) } else { [0,0,0] };
            };
            if (_pos distance2D [0,0,0] < 10) exitWith {
                ["ALiVE MIL_ARTILLERY - debugStrike: no marker named or labelled '%1' found. Check the marker, or aim and use screenToWorld [0.5,0.5]", _mName] call ALiVE_fnc_dump;
            };
        };

        if (!(_pos isEqualType []) || {count _pos < 2}) exitWith {
            ["ALiVE MIL_ARTILLERY - debugStrike: pass a position or marker name, e.g. [ALIVE_MilArtillery,'debugStrike',screenToWorld [0.5,0.5]] or [ALIVE_MilArtillery,'debugStrike','strike']"] call ALiVE_fnc_dump;
        };
        _pos set [2, 0];
        if (_pos distance2D [0,0,0] < 10) exitWith {
            ["ALiVE MIL_ARTILLERY - debugStrike: position is [0,0,0] - a named marker probably wasn't found. Pass a marker name/label string, or aim and use screenToWorld [0.5,0.5]"] call ALiVE_fnc_dump;
        };

        // nearest battery with rounds that isn't already mid-mission, in range
        private _best = [];
        private _bestDist = 1e9;
        // search every module instance so the console command works no matter
        // which module owns the side; the mission runs under the owning module
        private _bestLogic = _logic;
        private _searched = 0;
        {
            private _instLogic = _x;
            {
                private _rec = _x;
                _searched = _searched + 1;
                private _recSide = [_rec,"side",""] call ALiVE_fnc_hashGet;
                private _recSideText = if (_recSide isEqualType west) then { str _recSide } else { toUpper _recSide };
                if ((([_rec,"state"] call ALiVE_fnc_hashGet) in ["IDLE","DRY"])
                    && {([_rec,"rounds"] call ALiVE_fnc_hashGet) > 0}
                    && {_sideFilter == "" || {_recSideText == _sideFilter}}) then {
                    private _ep = [ALIVE_profileHandler, "getProfile", [_rec,"entityID"] call ALiVE_fnc_hashGet] call ALIVE_fnc_profileHandler;
                    if (!isNil "_ep") then {
                        private _d = ([_ep,"position"] call ALiVE_fnc_hashGet) distance2D _pos;
                        if (_d < (([_rec,"maxRange"] call ALiVE_fnc_hashGet) * 0.95)
                            && {_d > ([_rec,"minRange",300] call ALiVE_fnc_hashGet)}
                            && {_d < _bestDist}) then {
                            _best = _rec; _bestDist = _d; _bestLogic = _instLogic;
                        };
                    };
                };
            } forEach (_instLogic getVariable ["batteryRegistry", []]);
        } forEach (missionNamespace getVariable ["ALIVE_MilArtilleryInstances", [_logic]]);

        if (_best isEqualTo []) exitWith {
            ["ALiVE MIL_ARTILLERY - debugStrike: no battery with ammo in range of %1 (side filter '%3', %2 batteries searched)", _pos, _searched, _sideFilter] call ALiVE_fnc_dump;
        };

        private _blMarker = [_bestLogic, "blacklisted", [_pos, (_bestLogic getVariable ["intensityProfile", [420,120,75]]) param [2, 75]]] call MAINCLASS;
        if (_blMarker != "") exitWith {
            ["ALiVE MIL_ARTILLERY - debugStrike: %1 is in the blacklist marker %2, so nothing fires", _pos, _blMarker] call ALiVE_fnc_dump;
        };
        ["ALiVE MIL_ARTILLERY - debugStrike: forcing battery %1 to fire at %2 (%3m)",
            [_best,"entityID"] call ALiVE_fnc_hashGet, _pos, round _bestDist] call ALiVE_fnc_dump;

        [_best,"state","FIRING"] call ALiVE_fnc_hashSet;
        _bestLogic setVariable ["activeMissions", (_bestLogic getVariable ["activeMissions", 0]) + 1];
        [_bestLogic, _best, "", _pos, true] spawn ALIVE_fnc_MilArtilleryFireMission;
    };

    case "processRequest": {

        private _debug = [_logic, "debug"] call MAINCLASS;
        private _request = _args;
        _request params ["_targetID","_targetPos","_contacts","_reqSide","_reqFaction","_asym",["_cbRequest",false,[false]]];

        private _profileSettings = _logic getVariable ["intensityProfile", [420,120,75,6,2,1,90]];
        _profileSettings params ["_cooldownBase","_cooldownJitter","_dispersion","_roundsPerMission","_minContacts","_maxConcurrent","_ledgerSize"];

        // targeting rules: no shells on lone scouts
        if (_contacts < _minContacts) exitWith {
            if (_debug) then {
                ["ALiVE MIL_ARTILLERY - request denied: %1 contact(s) near target, %2 required", _contacts, _minContacts] call ALiVE_fnc_dump;
            };
        };

        if ((_logic getVariable ["activeMissions", 0]) >= _maxConcurrent) exitWith {
            if (_debug) then {
                ["ALiVE MIL_ARTILLERY - request denied: %1 mission(s) already active", _logic getVariable ["activeMissions", 0]] call ALiVE_fnc_dump;
            };
        };

        // target must still exist; fire at its position as known at request time
        private _targetProfile = [ALIVE_profileHandler, "getProfile", _targetID] call ALIVE_fnc_profileHandler;
        if (isNil "_targetProfile") exitWith {
            if (_debug) then {
                ["ALiVE MIL_ARTILLERY - request denied: target profile %1 gone", _targetID] call ALiVE_fnc_dump;
            };
        };

        // never into a blacklist marker, whether the mission would be fired or settled on the ledger
        private _blMarker = [_logic, "blacklisted", [_targetPos, _dispersion]] call MAINCLASS;
        if (_blMarker != "") exitWith {
            if (_debug) then {
                ["ALiVE MIL_ARTILLERY - request denied: %1 is in the blacklist marker %2", _targetPos, _blMarker] call ALiVE_fnc_dump;
            };
        };

        // pick the nearest eligible battery of the requesting side
        private _reqSideText = str _reqSide;
        private _best = [];
        private _bestDist = 1e9;
        {
            private _record = _x;
            private _state = [_record,"state"] call ALiVE_fnc_hashGet;
            private _recSide = [_record,"side"] call ALiVE_fnc_hashGet;
            private _sideMatches = if (_recSide isEqualType west) then { str _recSide == _reqSideText } else { toUpper _recSide == toUpper _reqSideText };

            if (_state == "IDLE"
                && {_sideMatches}
                && {time > ([_record,"cooldownUntil"] call ALiVE_fnc_hashGet)}
                && {([_record,"rounds"] call ALiVE_fnc_hashGet) > 0}
                && {!_asym || {([_record,"kind"] call ALiVE_fnc_hashGet) == "mortar"}}
                && {!_cbRequest || {time > ([_record,"cbDeafUntil",0] call ALiVE_fnc_hashGet)}}) then {

                private _entityProfile = [ALIVE_profileHandler, "getProfile", [_record,"entityID"] call ALiVE_fnc_hashGet] call ALIVE_fnc_profileHandler;
                if (!isNil "_entityProfile") then {
                    private _batteryPos = [_entityProfile,"position"] call ALiVE_fnc_hashGet;
                    private _dist = _batteryPos distance2D _targetPos;
                    if (_dist < (([_record,"maxRange"] call ALiVE_fnc_hashGet) * 0.95)
                        && {_dist > (([_record,"minRange",300] call ALiVE_fnc_hashGet) max 300)}
                        && {_dist < _bestDist}) then {
                        _best = _record;
                        _bestDist = _dist;
                    };
                };
            };
        } forEach (_logic getVariable ["batteryRegistry", []]);

        if (_best isEqualTo []) exitWith {
            if (_debug) then {
                ["ALiVE MIL_ARTILLERY - request denied: no eligible battery in range of %1 (side %2, asym %3)", _targetPos, _reqSideText, _asym] call ALiVE_fnc_dump;
            };
        };

        // a player's call on the commander's guns (Combat Support tablet) runs unscheduled and may
        // have taken this battery, or the last free mission slot, while this thread was suspended
        // above. Checked before both the virtual and the real mission
        if (([_best,"state"] call ALiVE_fnc_hashGet) != "IDLE" || {(_logic getVariable ["activeMissions", 0]) >= _maxConcurrent}) exitWith {
            if (_debug) then {
                ["ALiVE MIL_ARTILLERY - request dropped: battery %1 or the last mission slot was taken while the pick was in flight", [_best,"entityID"] call ALiVE_fnc_hashGet] call ALiVE_fnc_dump;
            };
        };

        // no players anywhere near either end: nothing would be seen or heard.
        // Resolve the mission virtually - casualties on the ledger, ammunition
        // spent, full cooldown, counter-battery event - with no spawning at all
        private _entityProfile = [ALIVE_profileHandler, "getProfile", [_best,"entityID"] call ALiVE_fnc_hashGet] call ALIVE_fnc_profileHandler;
        if (isNil "_entityProfile") exitWith {
            if (_debug) then {
                ["ALiVE MIL_ARTILLERY - request denied: battery %1 crew profile gone", [_best,"entityID"] call ALiVE_fnc_hashGet] call ALiVE_fnc_dump;
            };
        };
        private _batteryPos = [_entityProfile,"position"] call ALiVE_fnc_hashGet;
        private _humanPlayers = allPlayers - entities "HeadlessClient_F";
        private _visualRange = parseNumber ([_logic,"visualRange"] call MAINCLASS);
        if (_visualRange <= 0) then { _visualRange = 3000; };
        if (((_humanPlayers findIf { _x distance2D _targetPos < _visualRange }) == -1)
            && {(_humanPlayers findIf { _x distance2D _batteryPos < _visualRange }) == -1}) exitWith {
            [_logic,"virtualFireMission",[_best, _targetID, _targetProfile, _targetPos, _batteryPos, _profileSettings, _entityProfile, _cbRequest]] call MAINCLASS;
            _result = true; // answered by a gun (read by the monitor for the strike drones)
        };

        [_best,"state","FIRING"] call ALiVE_fnc_hashSet;
        _logic setVariable ["activeMissions", (_logic getVariable ["activeMissions", 0]) + 1];

        [_logic, _best, _targetID, _targetPos] spawn ALIVE_fnc_MilArtilleryFireMission;
        _result = true;
    };

    // A flare over a night fight: when it's dark, one of the side's own groups in combat with an enemy it
    // knows of, where a player can see it, gets an illumination round from the nearest idle battery that
    // carries flares. One at a time, only while a fire mission slot is free, none within 600 m of a flare in
    // the last 150 s, 12 an hour at most. A flare is one round from one gun, and leaves the battery a short cooldown.
    case "illumScan": {
        if !([_logic, "nightIllumination"] call MAINCLASS) exitWith {};
        if (sunOrMoon >= 0.3) exitWith {};
        private _debug = [_logic, "debug"] call MAINCLASS;
        private _maxConcurrent = (_logic getVariable ["intensityProfile", [420,120,75,6,2,1,90]]) select 5;
        if ((_logic getVariable ["activeMissions", 0]) >= _maxConcurrent) exitWith {};
        private _lit = (_logic getVariable ["illumLog", []]) select { time - (_x select 1) < 3600 };
        _logic setVariable ["illumLog", _lit];
        if (count _lit >= 12) exitWith {};
        private _humanPlayers = allPlayers - entities "HeadlessClient_F";
        if (_humanPlayers isEqualTo []) exitWith {};
        private _visualRange = parseNumber ([_logic, "visualRange"] call MAINCLASS);
        if (_visualRange <= 0) then { _visualRange = 3000 };
        private _registry = _logic getVariable ["batteryRegistry", []];
        private _sides = [];
        {
            private _s = [_x, "side", ""] call ALiVE_fnc_hashGet;
            if (_s isEqualType west) then { _s = str _s };
            if (([_x, "state"] call ALiVE_fnc_hashGet) == "IDLE") then { _sides pushBackUnique toUpper _s };
        } forEach _registry;
        private _fired = false;
        {
            private _sideText = _x;
            if (_fired) exitWith {};
            private _sideObj = [_sideText] call ALiVE_fnc_sideTextToObject;
            {
                if (_fired) exitWith {};
                private _group = _x;
                private _lead = leader _group;
                private _enemy = if (alive _lead && {!isPlayer _lead} && {behaviour _lead == "COMBAT"}) then { _lead findNearestEnemy _lead } else { objNull };
                if (!isNull _enemy && {(_enemy distance2D _lead) < 400}) then {
                    private _pos = getPosATL _enemy;
                    _pos set [2, 0];
                    // a fight in a blacklist marker gets no flare, asked here so that it costs no battery its turn (#1327)
                    if ((_humanPlayers findIf { _x distance2D _pos < _visualRange }) > -1
                        && {(_lit findIf { ((_x select 0) distance2D _pos) < 600 && {time - (_x select 1) < 150} }) < 0}
                        && {([_logic, "blacklisted", [_pos, (_logic getVariable ["intensityProfile", [420,120,75]]) param [2, 75]]] call MAINCLASS) == ""}) then {
                        // the nearest idle battery of the side, in range, with flares
                        private _best = [];
                        private _bestDist = 1e9;
                        {
                            private _record = _x;
                            private _recSide = [_record, "side"] call ALiVE_fnc_hashGet;
                            if (_recSide isEqualType west) then { _recSide = str _recSide };
                            if (([_record, "state"] call ALiVE_fnc_hashGet) == "IDLE"
                                && {toUpper _recSide == _sideText}
                                && {time > ([_record, "cooldownUntil"] call ALiVE_fnc_hashGet)}
                                && {time > ([_record, "noFlareUntil", 0] call ALiVE_fnc_hashGet)}
                                && {([_record, "rounds"] call ALiVE_fnc_hashGet) > 0}) then {
                                private _ep = [ALIVE_profileHandler, "getProfile", [_record, "entityID"] call ALiVE_fnc_hashGet] call ALIVE_fnc_profileHandler;
                                private _vp = [ALIVE_profileHandler, "getProfile", ([_record, "vehicleIDs", []] call ALiVE_fnc_hashGet) param [0, ""]] call ALIVE_fnc_profileHandler;
                                if (!isNil "_ep" && {!isNil "_vp"}) then {
                                    private _d = ([_ep, "position"] call ALiVE_fnc_hashGet) distance2D _pos;
                                    if (_d < (([_record, "maxRange"] call ALiVE_fnc_hashGet) * 0.95)
                                        && {_d > (([_record, "minRange", 300] call ALiVE_fnc_hashGet) max 300)}
                                        && {_d < _bestDist}
                                        && {([[_vp, "vehicleClass", ""] call ALiVE_fnc_hashGet, "ILLUM"] call ALIVE_fnc_getArtyMagazineType) != ""}) then {
                                        _best = _record;
                                        _bestDist = _d;
                                    };
                                };
                            };
                        } forEach _registry;
                        if (_best isNotEqualTo []) then {
                            _fired = true;
                            _lit pushBack [_pos, time];
                            _logic setVariable ["illumLog", _lit];
                            [_best, "state", "FIRING"] call ALiVE_fnc_hashSet;
                            _logic setVariable ["activeMissions", (_logic getVariable ["activeMissions", 0]) + 1];
                            if (_debug) then {
                                ["ALiVE MIL_ARTILLERY - night illumination: battery %1 lights the fight of %2 at %3 (%4 m)", [_best, "entityID"] call ALiVE_fnc_hashGet, groupId _group, mapGridPosition _pos, round _bestDist] call ALiVE_fnc_dump;
                            };
                            [_logic, _best, "", _pos, false, "ILLUM", 1, objNull, true] spawn ALIVE_fnc_MilArtilleryFireMission;
                        };
                    };
                };
            } forEach (allGroups select { side _x == _sideObj });
        } forEach _sides;
    };

    // virtual resolution -------------------------------------------------------

    // No player can see or hear this mission, so it resolves on the ledgers
    // instead of in the engine: calibrated casualties on the target profile,
    // ammunition and a full cooldown spent, and the enemy counter-battery watch
    // fed exactly as a real volley would. No spawning, no sleeps, no warnings -
    // there is nobody to warn
    case "virtualFireMission": {

        _args params ["_record","_targetID","_targetProfile","_targetPos","_batteryPos","_settings","_batteryEntityProfile","_cbRequest"];
        _settings params ["_cooldownBase","_cooldownJitter","_dispersion","_roundsPerMission"];

        private _debug = [_logic, "debug"] call MAINCLASS;
        // Nothing is fired while ALiVE is paused with no players on (#1107): the commanders and
        // profiles are stopped, so a battery killing profiles meanwhile changed a world nobody saw.
        // Same window the air commander waits on.
        if ((missionNamespace getVariable ["ALiVE_PAUSEMODULES_PAUSEDAT", -1]) >= 0) exitWith {
            if (_debug) then {
                ["ALiVE MIL_ARTILLERY - virtual fire mission held: ALiVE is paused"] call ALiVE_fnc_dump;
            };
        };
        private _entityID = [_record,"entityID"] call ALiVE_fnc_hashGet;
        private _kind = [_record,"kind","gun"] call ALiVE_fnc_hashGet;
        private _vehicleIDs = [_record,"vehicleIDs",[]] call ALiVE_fnc_hashGet;
        private _recSide = [_record,"side"] call ALiVE_fnc_hashGet;
        private _sideText = if (_recSide isEqualType west) then { toUpper str _recSide } else { toUpper _recSide };

        // authored volley model, calibrated so an unobserved mission matches
        // what a real one typically achieves: prune 1-3 of a squad, rarely
        // wipe; soft vehicles sometimes die, armor is nearly immune
        // a missile battery has no ranging round, and fires no more than its ledger (the missiles it carries)
        private _n = if (_kind in ["missile", "drone"]) then { _roundsPerMission min ([_record,"rounds"] call ALiVE_fnc_hashGet) } else { _roundsPerMission + 1 };
        private _kindF = switch (_kind) do { case "mortar": {0.75}; case "rocket": {1.25}; default {1.0} };
        private _pRound = 0.04 * ((75 / (_dispersion max 1)) ^ 2) * _kindF;
        private _pKill = (1 - (1 - _pRound) ^ _n) min 0.5;

        // real missions abort when friendlies sit inside the beaten zone -
        // mirror that over virtual positions before any casualties are rolled.
        // Soldiers count, and vehicles only with someone aboard: an empty allied truck
        // parked near the target stopped every mission there (#1125)
        private _ffRadius = (_dispersion max 50) + 150;
        private _sideObj = [_sideText] call ALIVE_fnc_sideTextToObject;
        private _ffBlocked = false;
        {
            if (!_ffBlocked && {_x isEqualType []} && {(([_x,"type",""] call ALiVE_fnc_hashGet) isEqualTo "entity" || {([_x,"type",""] call ALiVE_fnc_hashGet) isEqualTo "vehicle" && {([_x,"entitiesInCommandOf",[]] call ALiVE_fnc_hashGet) isNotEqualTo [] || {([_x,"entitiesInCargoOf",[]] call ALiVE_fnc_hashGet) isNotEqualTo []}}})}) then {
                private _pPos = [_x,"position",[0,0,0]] call ALiVE_fnc_hashGet;
                // a damaged record's position is no position: skipped, like the registry does (#1339)
                if (_pPos isEqualType [] && {_pPos distance2D _targetPos < _ffRadius}) then {
                    private _pSide = [_x,"side",""] call ALiVE_fnc_hashGet;
                    private _pSideObj = if (_pSide isEqualType west) then { _pSide } else { [_pSide] call ALIVE_fnc_sideTextToObject };
                    if ([_pSideObj, _sideObj] call BIS_fnc_sideIsFriendly) then { _ffBlocked = true; };
                };
            };
        } forEach (([ALIVE_profileHandler, "profiles"] call ALIVE_fnc_hashGet) select 2);
        if (_ffBlocked) exitWith {
            [_record,"cooldownUntil", time + (_cooldownBase / 2)] call ALiVE_fnc_hashSet;
            if (_debug) then {
                ["ALiVE MIL_ARTILLERY - virtual mission aborted: friendlies inside the impact area at %1", _targetPos] call ALiVE_fnc_dump;
            };
        };

        private _fnc_vehKillChance = {
            private _hard = (toLower _this) in ["tank","armored"];
            private _p = (if (_hard) then {0.03} else {0.18}) * ((75 / (_dispersion max 1)) ^ 2) * _kindF * (_n / 7);
            _p min (if (_hard) then {0.10} else {0.40})
        };

        // a crew wiped out by a virtual volley lets go of its guns before it comes off the register. A static gun's
        // crew is linked through vehicleAssignments only (no command or cargo seats), so clearVehicleAssignments alone
        // left the gun naming a crew that no longer existed (16 Nov soak: a battery's crew went, its gun kept the ID)
        private _fnc_freeCrewVehicles = {
            params ["_entity"];
            private _vAssign = [_entity,"vehicleAssignments",[]] call ALiVE_fnc_hashGet;
            private _vehIDs = if (_vAssign isEqualType [] && {count _vAssign > 1} && {(_vAssign select 1) isEqualType []}) then { +(_vAssign select 1) } else { [] };
            _vehIDs append ([_entity,"vehiclesInCommandOf",[]] call ALiVE_fnc_hashGet);
            _vehIDs append ([_entity,"vehiclesInCargoOf",[]] call ALiVE_fnc_hashGet);
            {
                private _vp = [ALIVE_profileHandler, "getProfile", _x] call ALIVE_fnc_profileHandler;
                if (!isNil "_vp") then { [_entity, _vp] call ALIVE_fnc_removeProfileVehicleAssignment };
            } forEach (_vehIDs arrayIntersect _vehIDs);
            [_entity,"vehicleAssignments",[] call ALIVE_fnc_hashCreate] call ALiVE_fnc_hashSet;
            [_entity,"vehiclesInCommandOf",[]] call ALiVE_fnc_hashSet;
            [_entity,"vehiclesInCargoOf",[]] call ALiVE_fnc_hashSet;
        };

        // destroying a vehicle profile takes its crew with it and, when it was
        // the commanding entity's last vehicle (or crew and vehicles are both
        // gone), the entity too. Returns true when an entity was lost
        private _fnc_killVehicleProfile = {
            params ["_vehProfile","_vehID"];
            private _entityLost = false;
            // static weapons have no driver seat, so no "in command" links -
            // the crew entity is the assignment key on the vehicle instead
            private _cmdEntities = +([_vehProfile,"entitiesInCommandOf",[]] call ALiVE_fnc_hashGet);
            if (count _cmdEntities == 0) then {
                private _vAssignments = [_vehProfile,"vehicleAssignments",[[],[],[]]] call ALiVE_fnc_hashGet;
                if (_vAssignments isEqualType [] && {count _vAssignments > 1}) then {
                    _cmdEntities = +(_vAssignments select 1);
                };
            };
            {
                private _cmdEID = _x;
                private _cmdE = [ALIVE_profileHandler, "getProfile", _cmdEID] call ALIVE_fnc_profileHandler;
                if (!isNil "_cmdE") then {
                    private _lastVeh = ([_cmdE,"vehiclesInCommandOf",[]] call ALiVE_fnc_hashGet) isEqualTo [_vehID];
                    private _assignment = [([_cmdE,"vehicleAssignments"] call ALiVE_fnc_hashGet), _vehID] call ALiVE_fnc_hashGet;
                    private _crewIdx = [];
                    if (!isNil "_assignment") then {
                        // the crew dies with its vehicle. Assignment position
                        // groups hold ascending unit indexes - flatten and
                        // remove in DESCENDING order so every queued index
                        // stays valid as the profile arrays shrink
                        { _crewIdx append _x } forEach (_assignment param [2, [], [[]]]);
                        _crewIdx sort false;
                        { [_cmdE,"removeUnit",_x] call ALIVE_fnc_profileEntity } forEach _crewIdx;
                    };
                    [_cmdE, _vehProfile] call ALIVE_fnc_removeProfileVehicleAssignment;
                    if (count _crewIdx > 0) then {
                        // removeUnit shifted the entity's unit arrays down -
                        // re-base the surviving guns' crew indexes or a later
                        // kill on the same battery removes the wrong soldiers
                        private _assignments = [_cmdE,"vehicleAssignments"] call ALiVE_fnc_hashGet;
                        if (!isNil "_assignments" && {_assignments isEqualType []} && {count _assignments > 1}) then {
                            {
                                private _otherAssign = [_assignments, _x] call ALiVE_fnc_hashGet;
                                if (!isNil "_otherAssign") then {
                                    {
                                        private _group = _x;
                                        {
                                            private _old = _x;
                                            _group set [_forEachIndex, _old - ({ _x < _old } count _crewIdx)];
                                        } forEach _group;
                                    } forEach (_otherAssign param [2, [], [[]]]);
                                };
                            } forEach +(_assignments select 1);
                        };
                    };
                    private _vehsLeft = [_cmdE,"vehiclesInCommandOf",[]] call ALiVE_fnc_hashGet;
                    if (_lastVeh || {(count ([_cmdE,"unitClasses",[]] call ALiVE_fnc_hashGet)) == 0 && {_vehsLeft isEqualTo []}}) then {
                        // same payload the profile simulator pushes for its
                        // own virtual kills
                        private _event = ['PROFILE_KILLED', [
                            [_cmdE,"position"] call ALiVE_fnc_hashGet,
                            [_cmdE,"faction"] call ALiVE_fnc_hashGet,
                            [_cmdE,"side"] call ALiVE_fnc_hashGet,
                            _sideText,
                            _cmdE,
                            _batteryEntityProfile,
                            _cmdEID,
                            [_cmdE,"objectType"] call ALiVE_fnc_hashGet
                        ], "MilArtillery"] call ALIVE_fnc_event;
                        [ALIVE_eventLog,"addEvent",_event] call ALIVE_fnc_eventLog;
                        [ALIVE_profileHandler,"unregisterProfile",_cmdE] call ALIVE_fnc_profileHandler;
                        _entityLost = true;
                    };
                };
            } forEach _cmdEntities;
            [ALIVE_profileHandler,"unregisterProfile",_vehProfile] call ALIVE_fnc_profileHandler;
            _entityLost
        };

        private _tType = [_targetProfile,"type",""] call ALiVE_fnc_hashGet;
        private _tActive = [_targetProfile,"active",false] call ALiVE_fnc_hashGet;
        private _resultText = "no casualties";
        private _gunKills = 0;

        if (_tType == "vehicle") then {

            private _ot = toLower ([_targetProfile,"objectType",""] call ALiVE_fnc_hashGet);
            if (random 1 < (_ot call _fnc_vehKillChance)) then {
                if (_tActive) then {
                    // live vehicle: the engine and the profile killed handlers
                    // do the bookkeeping
                    private _veh = [_targetProfile,"vehicle"] call ALiVE_fnc_hashGet;
                    if (!isNil "_veh" && {!isNull _veh} && {alive _veh}) then {
                        [_veh, 1] remoteExec ["setDamage", _veh];
                    };
                } else {
                    if ([_targetProfile, _targetID] call _fnc_killVehicleProfile) then {
                        _resultText = format ["%1 destroyed, crew entity lost with it", _ot];
                    };
                };
                if (_resultText == "no casualties") then { _resultText = format ["%1 destroyed", _ot]; };
            } else {
                _resultText = format ["%1 survived the volley", _ot];
            };

        } else {

            // counter-battery missions roll the enemy GUNS before the crew -
            // gun attrition is what actually silences a battery, and killing
            // guns first keeps the crew-unassignment bookkeeping correct
            if (_cbRequest) then {
                // static-weapon batteries (towed guns, mortars) have no driver
                // seat, so nothing is "in command of" them - fall back to the
                // assignment keys, the same derivation buildRegistry uses
                private _targetGuns = +([_targetProfile,"vehiclesInCommandOf",[]] call ALiVE_fnc_hashGet);
                if (count _targetGuns == 0) then {
                    private _tAssignments = [_targetProfile,"vehicleAssignments",[[],[],[]]] call ALiVE_fnc_hashGet;
                    if (_tAssignments isEqualType [] && {count _tAssignments > 1}) then {
                        _targetGuns = +(_tAssignments select 1);
                    };
                };
                {
                    private _gunID = _x;
                    private _gunProfile = [ALIVE_profileHandler, "getProfile", _gunID] call ALIVE_fnc_profileHandler;
                    if (!isNil "_gunProfile") then {
                        private _got = toLower ([_gunProfile,"objectType",""] call ALiVE_fnc_hashGet);
                        if (random 1 < (_got call _fnc_vehKillChance)) then {
                            if ([_gunProfile,"active",false] call ALiVE_fnc_hashGet) then {
                                private _gVeh = [_gunProfile,"vehicle"] call ALiVE_fnc_hashGet;
                                if (!isNil "_gVeh" && {!isNull _gVeh} && {alive _gVeh}) then {
                                    [_gVeh, 1] remoteExec ["setDamage", _gVeh];
                                    _gunKills = _gunKills + 1;
                                };
                            } else {
                                [_gunProfile, _gunID] call _fnc_killVehicleProfile;
                                _gunKills = _gunKills + 1;
                            };
                        };
                    };
                } forEach _targetGuns;
            };

            // the last-gun rule may have taken the crew entity with it
            if (isNil { [ALIVE_profileHandler, "getProfile", _targetID] call ALIVE_fnc_profileHandler }) then {
                _resultText = "crew entity lost with its guns";
            } else {

                private _unitClasses = [_targetProfile,"unitClasses",[]] call ALiVE_fnc_hashGet;
                if (count _unitClasses == 0) then {
                    // a zero-unit profile would soak fire missions forever -
                    // the profile simulator treats these as killed on contact
                    [_targetProfile] call _fnc_freeCrewVehicles;
                    [ALIVE_profileHandler,"unregisterProfile",_targetProfile] call ALIVE_fnc_profileHandler;
                    if (_debug) then {
                        ["ALiVE MIL_ARTILLERY - virtual mission: empty target profile %1 removed", _targetID] call ALiVE_fnc_dump;
                    };
                } else {

                    private _squadSize = count _unitClasses;
                    private _kills = [];
                    private _wounds = [];
                    {
                        private _roll = random 1;
                        if (_roll < _pKill) then {
                            _kills pushBack _forEachIndex;
                        } else {
                            if (_roll < _pKill * 2) then { _wounds pushBack _forEachIndex; };
                        };
                    } forEach _unitClasses;

                    if (_tActive) then {
                        // live squad: resolve every victim object BEFORE the
                        // first kill - the profile killed handlers delete from
                        // the same live units array mid-loop
                        private _units = [_targetProfile,"units",[]] call ALiVE_fnc_hashGet;
                        private _kVictims = _kills apply { _units param [_x, objNull] };
                        private _wVictims = _wounds apply { _units param [_x, objNull] };
                        { if (!isNull _x && {alive _x}) then { [_x, 1] remoteExec ["setDamage", _x]; }; } forEach _kVictims;
                        { if (!isNull _x && {alive _x}) then { [_x, (damage _x + random 0.5) min 0.95] remoteExec ["setDamage", _x]; }; } forEach _wVictims;
                        if (count _kills > 0) then { _resultText = format ["%1 of %2 infantry killed", count _kills, _squadSize]; };
                    } else {
                        private _damages = +([_targetProfile,"damages",[]] call ALiVE_fnc_hashGet);
                        if (count _damages != _squadSize) then {
                            _damages = [];
                            for "_i" from 1 to _squadSize do { _damages pushBack 0; };
                        };
                        { _damages set [_x, ((_damages select _x) + random 0.5) min 0.95] } forEach _wounds;

                        private _wiped = false;
                        reverse _kills;   // descending: every index stays valid
                        {
                            _damages deleteAt _x;
                            _wiped = !([_targetProfile,"removeUnit",_x] call ALIVE_fnc_profileEntity);
                        } forEach _kills;

                        if (_wiped) then {
                            private _event = ['PROFILE_KILLED', [
                                [_targetProfile,"position"] call ALiVE_fnc_hashGet,
                                [_targetProfile,"faction"] call ALiVE_fnc_hashGet,
                                [_targetProfile,"side"] call ALiVE_fnc_hashGet,
                                _sideText,
                                _targetProfile,
                                _batteryEntityProfile,
                                _targetID,
                                [_targetProfile,"objectType"] call ALiVE_fnc_hashGet
                            ], "MilArtillery"] call ALIVE_fnc_event;
                            [ALIVE_eventLog,"addEvent",_event] call ALIVE_fnc_eventLog;
                            [_targetProfile] call _fnc_freeCrewVehicles;
                            [ALIVE_profileHandler,"unregisterProfile",_targetProfile] call ALIVE_fnc_profileHandler;
                            _resultText = format ["squad of %1 wiped out", _squadSize];
                        } else {
                            [_targetProfile,"damages",_damages] call ALiVE_fnc_hashSet;
                            if (count _kills > 0) then {
                                _resultText = format ["%1 of %2 infantry killed", count _kills, _squadSize];
                            };
                        };
                    };
                };
            };

            if (_gunKills > 0) then {
                _resultText = format ["%1, %2 gun(s) destroyed", _resultText, _gunKills];
            };
        };

        // a commander's strike drone (ALIVE_fnc_OPCOMstrikeDrone) comes from no battery: no guns to locate, no ammunition or
        // cooldown to keep, and not on the list of fire missions
        if (_kind == "drone") exitWith {
            [_record,"rounds",0] call ALiVE_fnc_hashSet;
            ["ALiVE OPCOM - virtual strike drone: from %1 -> %2 at grid %3: %4", _entityID, _targetID, mapGridPosition _targetPos, _resultText] call ALiVE_fnc_dump;
        };

        // the virtual volley is still a firing battery - feed the counter-
        // battery watch the same tuple a real volley's fallback would push
        if (isNil "ALIVE_artyShellEvents") then { ALIVE_artyShellEvents = []; };
        private _events = ALIVE_artyShellEvents;
        _events pushBack [_vehicleIDs param [0, ""], _batteryPos, _sideText, time, _n, time];
        while {count _events > 30} do { _events deleteAt 0; };
        if (_debug) then {
            ["ALiVE MIL_ARTILLERY - counter-battery: virtual fire event recorded for battery %1 (%2 shell(s))", _entityID, _n] call ALiVE_fnc_dump;
        };

        // parity bookkeeping: ammunition, state, full cooldown plus a nominal
        // mission duration (a real mission runs 2-4 minutes before its cooldown
        // stamp - without the extra term virtual batteries would fire faster)
        private _roundsLeft = (([_record,"rounds"] call ALiVE_fnc_hashGet) - _n) max 0;
        [_record,"rounds",_roundsLeft] call ALiVE_fnc_hashSet;
        if (_roundsLeft <= 0) then {
            [_record,"state","DRY"] call ALiVE_fnc_hashSet;
            if (_debug) then {
                ["ALiVE MIL_ARTILLERY - battery %1 is out of ammunition and falls silent", _entityID] call ALiVE_fnc_dump;
            };
        };
        [_record,"cooldownUntil", time + _cooldownBase + random _cooldownJitter + 120 + random 120] call ALiVE_fnc_hashSet;

        if (_debug) then {
            if (_tType == "vehicle") then {
                ["ALiVE MIL_ARTILLERY - virtual mission detail: %1 shell(s), dispersion %2m, kind %3 -> vehicle kill chance %4", _n, _dispersion, _kind,
                    (toLower ([_targetProfile,"objectType",""] call ALiVE_fnc_hashGet)) call _fnc_vehKillChance] call ALiVE_fnc_dump;
            } else {
                ["ALiVE MIL_ARTILLERY - virtual mission detail: %1 shell(s), dispersion %2m, kind %3 -> per-unit kill chance %4", _n, _dispersion, _kind, _pKill] call ALiVE_fnc_dump;
            };
        };
        ["ALiVE MIL_ARTILLERY - virtual fire mission: battery %1 (%2) -> %3 at grid %4: %5. %6 round(s) left in the ledger",
            _entityID, _kind, _targetID, mapGridPosition _targetPos, _resultText, _roundsLeft] call ALiVE_fnc_dump;

        // on the list of fire missions (see ALIVE_fnc_MilArtilleryFireMission), already over: it is settled at once
        if (isNil "ALIVE_artyMissions") then { ALIVE_artyMissions = [] };
        ALIVE_artyMissions = ALIVE_artyMissions select { (_x select 9) < 0 || {time - (_x select 9) < 60} };
        ALIVE_artyMissions pushBack [_entityID, _sideText, _kind, [_batteryPos select 0, _batteryPos select 1], [_targetPos select 0, _targetPos select 1], _n, time, 2, 1, time];
    };

    // counter-battery --------------------------------------------------------

    // Roll preset-scaled acquisition against fresh enemy fire events and keep
    // a short ledger of located enemy batteries (hot tracks). Tracks age out
    // after 180s unless refreshed by more fire. Detection is per commander:
    // every side this module fields guns for rolls its own dice against every
    // enemy volley - two hostile sides may both locate the same battery
    case "cbScan": {

        private _profile = _logic getVariable ["intensityProfile", [420,120,75,6,2,1,90]];
        private _pAcquire = _profile param [7, 0.10];
        private _contactsList = _logic getVariable ["cbContacts", []];
        // stamp is taken BEFORE the events read: shells recorded while this
        // pass is suspended must still satisfy _evtAt > _lastScan next tick
        private _scanStamp = time;
        private _events = missionNamespace getVariable ["ALIVE_artyShellEvents", []];
        private _lastScan = _logic getVariable ["cbLastScan", 0];
        private _rolled = _logic getVariable ["cbRolled", []];
        private _debug = [_logic, "debug"] call MAINCLASS;

        // sides this module can actually answer for: the sides of its own
        // registered batteries (a side with no guns cannot counter-fire),
        // scope-filtered so arbitration between modules is honoured
        private _detSides = [];
        {
            private _s = [_x,"side"] call ALiVE_fnc_hashGet;
            private _sText = if (_s isEqualType west) then { toUpper str _s } else { toUpper _s };
            if (!(_sText in _detSides) && {[_logic,"sideInScope",_sText] call MAINCLASS}) then {
                _detSides pushBack _sText;
            };
        } forEach (_logic getVariable ["batteryRegistry", []]);

        if (_pAcquire > 0 && {count _detSides > 0} && {count _events > 0}) then {
            {
                _x params ["_evtPid","_evtPos","_evtSide","_evtAt","_evtShots","_evtBorn"];
                if (_evtAt > _lastScan) then {
                    // the watch refreshes a volley's event per shell, so this
                    // event may come around several times while it grows. Roll
                    // only the shells not rolled before - re-rolling the
                    // cumulative count would inflate acquisition well past the
                    // designed 1-(1-p)^shells curve. Ledger is per volley
                    // (profileID + volley id) so a battery's NEXT volley is
                    // not masked by the last one's ledger entry
                    private _rKey = format ["%1#%2", _evtPid, _evtBorn];
                    private _rIdx = _rolled findIf { (_x select 0) == _rKey };
                    private _newShots = _evtShots - (if (_rIdx >= 0) then { (_rolled select _rIdx) select 1 } else { 0 });
                    if (_newShots > 0) then {
                    if (_rIdx >= 0) then {
                        (_rolled select _rIdx) set [1, _evtShots];
                    } else {
                        _rolled pushBack [_rKey, _evtShots];
                    };
                    private _evtSideObj = [_evtSide] call ALIVE_fnc_sideTextToObject;
                    {
                        private _detSide = _x;
                        // cumulative chance over the fresh shells: 1-(1-p)^n
                        if (!([[_detSide] call ALIVE_fnc_sideTextToObject, _evtSideObj] call BIS_fnc_sideIsFriendly)
                            && {random 1 < (1 - (1 - _pAcquire) ^ _newShots)}) then {

                            // resolve the shooter to something processRequest can
                            // target: its battery entity when any module registers
                            // it, else the firing vehicle's own profile
                            private _targetID = _evtPid;
                            {
                                private _reg = _x getVariable ["batteryRegistry", []];
                                private _rIdx = _reg findIf { _evtPid in ([_x,"vehicleIDs",[]] call ALiVE_fnc_hashGet) };
                                if (_rIdx >= 0) exitWith { _targetID = [(_reg select _rIdx),"entityID"] call ALiVE_fnc_hashGet; };
                            } forEach (missionNamespace getVariable ["ALIVE_MilArtilleryInstances", []]);

                            // counter-battery intel, not psychic - same fuzz as
                            // the player-facing reveal
                            private _fuzzedPos = _evtPos getPos [50 + random 150, random 360];
                            private _hits = 1;
                            private _cIdx = _contactsList findIf { (_x select 0) == _targetID && {(_x select 2) == _detSide} };
                            if (_cIdx >= 0) then {
                                private _c = _contactsList select _cIdx;
                                _c set [1, _fuzzedPos];
                                _c set [3, time];
                                _c set [4, (_c select 4) + 1];
                                _hits = _c select 4;
                            } else {
                                if (count _contactsList < 10) then {
                                    _contactsList pushBack [_targetID, _fuzzedPos, _detSide, time, 1];
                                } else {
                                    _hits = 0;
                                };
                            };
                            if (_debug && {_hits > 0}) then {
                                ["ALiVE MIL_ARTILLERY - counter-battery: %1 acquired enemy battery %2 at grid %3 (hits %4)", _detSide, _targetID, mapGridPosition _fuzzedPos, _hits] call ALiVE_fnc_dump;
                            };
                        };
                    } forEach _detSides;
                    };
                };
            } forEach _events;
            _logic setVariable ["cbLastScan", _scanStamp];
        };

        // forget roll ledgers whose event has pruned away
        _rolled = _rolled select {
            private _k = _x select 0;
            (_events findIf { format ["%1#%2", _x select 0, _x param [5, 0]] == _k }) >= 0
        };
        _logic setVariable ["cbRolled", _rolled];

        // age out cold tracks; drop tracks whose target no longer exists
        {
            private _gone = isNil { [ALIVE_profileHandler, "getProfile", _x select 0] call ALIVE_fnc_profileHandler };
            if ((time - (_x select 3) > 180) || _gone) then {
                if (_debug) then {
                    ["ALiVE MIL_ARTILLERY - counter-battery: track on %1 went cold", _x select 0] call ALiVE_fnc_dump;
                };
                _contactsList set [_forEachIndex, "x"];
            };
        } forEach _contactsList;
        _contactsList = _contactsList - ["x"];
        _logic setVariable ["cbContacts", _contactsList];
    };

    // Turn hot tracks into fire requests through the normal throttled pipeline.
    // A track is deleted only when its request is actually queued; a track that
    // loses the queue cap or the concurrency race stays hot and retries until
    // it ages out - located batteries keep being answered while they keep firing
    case "cbConvert": {

        private _contactsList = _logic getVariable ["cbContacts", []];
        if (count _contactsList > 0) then {

            private _profile = _logic getVariable ["intensityProfile", [420,120,75,6,2,1,90]];
            private _minContacts = _profile select 4;
            private _maxConcurrent = _profile select 5;
            private _queue = _logic getVariable ["requestQueue", []];
            private _asymSides = _logic getVariable ["asymSides", []];
            private _keep = [];
            // count this pass's own pushes: activeMissions only moves when the
            // monitor drains the queue, so without this a single pass would
            // batch-queue past the concurrency cap and the surplus would be
            // denied downstream AFTER the tracks were already deleted
            private _pending = 0;
            // synced modules learn asymmetric sides from their commanders; an
            // unsynced module looks the commander up directly so insurgent
            // counter-battery still gets the mortars-only rule
            private _fnc_detSideIsAsym = {
                private _side = _this;
                if (_side in _asymSides) exitWith { true };
                ((missionNamespace getVariable ["OPCOM_instances", []]) findIf {
                    _x isEqualType []
                    && {toUpper ([_x,"side",""] call ALiVE_fnc_hashGet) == _side}
                    && {([_x,"controltype",""] call ALiVE_fnc_hashGet) == "asymmetric"}
                }) >= 0
            };

            {
                _x params ["_targetID","_fuzzedPos","_detSide"];
                private _targetProfile = [ALIVE_profileHandler, "getProfile", _targetID] call ALIVE_fnc_profileHandler;
                if (!isNil "_targetProfile") then {
                    private _queued = (_queue findIf { (_x select 0) == _targetID && {(toUpper str (_x select 3)) == _detSide} }) >= 0;
                    if (_queued || {count _queue >= 12} || {((_logic getVariable ["activeMissions", 0]) + _pending) >= _maxConcurrent}) then {
                        _keep pushBack _x;
                    } else {
                        // own faction is cosmetic (processRequest never reads it)
                        private _ownFaction = "";
                        {
                            private _s = [_x,"side"] call ALiVE_fnc_hashGet;
                            private _sText = if (_s isEqualType west) then { toUpper str _s } else { toUpper _s };
                            if (_sText == _detSide) exitWith { _ownFaction = [_x,"faction",""] call ALiVE_fnc_hashGet; };
                        } forEach (_logic getVariable ["batteryRegistry", []]);

                        // a located firing battery is never a lone scout - pass
                        // the selectivity floor so the lone-target rule doesn't
                        // veto counter-battery; frequency is governed by the
                        // acquisition roll, not the contact count
                        // trailing true marks a counter-battery request - freshly
                        // resupplied batteries refuse those for one cooldown cycle
                        _queue pushBack [_targetID, _fuzzedPos, _minContacts, [_detSide] call ALIVE_fnc_sideTextToObject, _ownFaction, _detSide call _fnc_detSideIsAsym, true];
                        _pending = _pending + 1;
                        ["ALiVE MIL_ARTILLERY - counter-battery target queued: %1 answering enemy battery %2 at grid %3", _detSide, _targetID, mapGridPosition _fuzzedPos] call ALiVE_fnc_dump;
                    };
                };
            } forEach _contactsList;

            _logic setVariable ["cbContacts", _keep];
            _logic setVariable ["requestQueue", _queue];
        };
    };

    default {
        _result = [_logic, _operation, _args] call SUPERCLASS;
    };
};

TRACE_1("ARTILLERY - output",_result);

if (isNil "_result") then { nil } else { _result };
