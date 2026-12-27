#include "script_component.hpp"
// what is in its backpacks, uniforms and vests (#1363), and on its loose weapons (#1364)
#define OBJ_CONTENTS(OBJ) (if (everyContainer OBJ isEqualTo [] && {weaponsItemsCargo OBJ isEqualTo []} && {magazinesAmmoCargo OBJ isEqualTo []}) then { [] } else { [objNull, "contentsRead", OBJ] call ALiVE_fnc_logistics })
#define OBJ_PRINT(OBJ) (hashValue [getItemCargo OBJ, getMagazineCargo OBJ, getWeaponCargo OBJ, getBackpackCargo OBJ, OBJ_CONTENTS(OBJ), round (fuel OBJ * 100), round (damage OBJ * 100)])

// _id = [] spawn ALiVE_fnc_logisticsInit;

// ============================================================================
// ACE Fortify integration (#865)
// ----------------------------------------------------------------------------
// Forward ACEX Fortify object-placement and -deletion events into the ALiVE
// logistics object registry, so fortified items (sandbags, walls, hesco
// barriers, etc.) are tracked alongside player-deployed crates and visible
// to player resupply / logistics flows.
//
// Wiki had this as a recommended snippet for mission-makers to drop into
// their init.sqf. Promoting it into the addon so every ALiVE mission gets
// the integration automatically when ACEX Fortify is loaded - no per-
// mission boilerplate required.
//
// CfgPatches isClass gate keeps the handlers idle on missions without
// ACEX Fortify (the events would never fire anyway, but the gate means
// the registration cost is also zero on those missions).
//
// The inner !isNil guard catches missions that load ACEX Fortify but
// don't place a Player Logistics module - the event still fires but the
// integration safely no-ops.
// ============================================================================
if (isClass (configFile >> "CfgPatches" >> "acex_fortify")) then {
    ["acex_fortify_objectPlaced", {
        if (!isNil "ALiVE_SYS_LOGISTICS") then {
            [ALiVE_SYS_LOGISTICS, "keep", [(_this select 2)]] call ALIVE_fnc_logistics;
        };
    }] call CBA_fnc_addEventHandler;

    ["acex_fortify_objectDeleted", {
        if (!isNil "ALiVE_SYS_LOGISTICS") then {
            [ALiVE_SYS_LOGISTICS, "removeObject", [(_this select 2)]] call ALIVE_fnc_logistics;
        };
    }] call CBA_fnc_addEventHandler;
};

// ============================================================================
// ACE trenches
// ----------------------------------------------------------------------------
// A trench dug with ACE's entrenching tool is kept like a Fortify build, from
// the moment ACE says it has been dug all the way. One left half dug is not:
// put back on a load it would stand at its half-dug depth with no way to finish
// it, as ACE takes a trench with no progress of its own to be complete.
//
// ACE raises nothing when a trench is removed with the shovel, it just deletes
// it, so setEH gives every trench a Deleted handler that takes it back out of
// the store. Server only: the event reaches every machine, and the store and
// the handler both live on the server.
// ============================================================================
if (isServer && {isClass (configFile >> "CfgPatches" >> "ace_trenches")}) then {
    ["ace_trenches_finished", {
        params ["", ["_trench", objNull]];
        // ACE lifts the trench to its final height on the digger's machine just before it
        // says so, and the last move can arrive after the event. Read it a second later.
        [{
            params ["_trench"];
            if (isNil "ALiVE_SYS_LOGISTICS" || {isNull _trench}) exitWith {};
            [ALiVE_SYS_LOGISTICS, "keep", [_trench]] call ALIVE_fnc_logistics;
            [ALiVE_SYS_LOGISTICS, "setEH", [_trench]] call ALIVE_fnc_logistics;
        }, [_trench], 1] call CBA_fnc_waitAndExecute;
    }] call CBA_fnc_addEventHandler;
};

// ============================================================================
// ACE cargo unload
// ----------------------------------------------------------------------------
// Something unloaded from a vehicle's ACE cargo onto the ground, or dropped from
// it by parachute, is kept from then on. While in the cargo it is saved with the
// vehicle, so it had no record of its own, and nothing added one when it came
// out: a body bag left on the ground was gone after a restart. ACE raises the
// event on every machine, whether a player or a script unloads. The store is on
// the server, and it is read a second later, once the object is in its spot. One
// still under its parachute is saved where it lands, as each save takes every
// stored object's spot again.
// ============================================================================
if (isServer && {isClass (configFile >> "CfgPatches" >> "ace_cargo")}) then {
    ["ace_cargoUnloaded", {
        params [["_item", objNull], ["_vehicle", objNull]];
        if !(_item isEqualType objNull) exitWith {};
        [{
            params ["_item", "_vehicle"];
            if (isNil "ALiVE_SYS_LOGISTICS" || {isNull _item} || {!alive _item}) exitWith {};
            // out of a vehicle Player Logistics keeps, it is kept too (#1210): it was saved in that vehicle's cargo
            private _keep = _vehicle isEqualType objNull && {!isNull _vehicle} && {[ALiVE_SYS_LOGISTICS, "gate", _vehicle] call ALIVE_fnc_logistics};
            // and so is the vehicle, as one nobody has driven may have no record (#1324): without one it got a new spare
            // wheel from ACE at each start, beside the one taken out of it. Not an aircraft in the air, which drops its cargo
            // by parachute: the save leaves one alone up there, so it kept that spot and the load put it back in mid-air
            private _flying = { _this isKindOf "Air" && {((getPosATL _this) select 2) > 2} };
            private _what = [[_item], [_item, _vehicle]] select (_keep && {!(_vehicle call _flying)});
            // "keep" adds what an object stands on as well. One that stood on the aircraft before it was loaded into its
            // cargo still names it, and has left it now
            private _on = _item getVariable [QGVAR(CONTAINER), objNull];
            if (_on isEqualType objNull && {!isNull _on} && {_on call _flying}) then {
                _item setVariable [QGVAR(PLACED), nil, true];
                _item setVariable [QGVAR(CONTAINER), nil, true];
                _on setVariable [QGVAR(CARGO_PLACED), (_on getVariable [QGVAR(CARGO_PLACED), []]) - [_item, objNull], true];
            };
            [ALiVE_SYS_LOGISTICS, ["updateObject", "keep"] select _keep, _what] call ALIVE_fnc_logistics;
        }, [_item, _vehicle], 1] call CBA_fnc_waitAndExecute;
    }] call CBA_fnc_addEventHandler;
};

// ============================================================================
// A body bag ACE makes on the ground, where the body lay, had no record either
// unless someone moved it or put it through a vehicle's cargo, so it was gone
// after a restart (AshTray on Discord, 7 Dec). ACE raises this on every machine
// when a body goes into a bag; a grave is left alone. Read a second later, as
// above, once the bag is in its spot.
// ============================================================================
if (isServer && {isClass (configFile >> "CfgPatches" >> "ace_medical_treatment")}) then {
    ["ace_placedInBodyBag", {
        params ["", ["_bag", objNull], ["_isGrave", false]];
        if (!(_bag isEqualType objNull) || {_isGrave isEqualTo true}) exitWith {};
        [{
            params ["_bag"];
            if (isNil "ALiVE_SYS_LOGISTICS" || {isNull _bag}) exitWith {};
            [ALiVE_SYS_LOGISTICS, "keep", [_bag]] call ALIVE_fnc_logistics;
        }, [_bag], 1] call CBA_fnc_waitAndExecute;
    }] call CBA_fnc_addEventHandler;
};

// ============================================================================
// A crate or vehicle a Zeus places is saved (#1202): nobody had used ALiVE's
// actions on it, so it had no record and was gone after a restart. The event
// fires on the Zeus player's machine, so every machine hooks the curators it
// has, and any added later (as main's fnc_ZEUSinit does), and the save is asked
// of the server a second later, once Zeus has set it down.
// ============================================================================
[] spawn {
    waitUntil { sleep 5; !isNil QMOD(SYS_LOGISTICS) || {time > 600} };
    if (isNil QMOD(SYS_LOGISTICS)) exitWith {};
    private _hooked = [];
    while {true} do {
        {
            if !(_x in _hooked) then {
                _x addEventHandler ["CuratorObjectPlaced", {
                    params ["", "_object"];
                    if ((["ReammoBox_F","ThingX","LandVehicle","Air","Ship"] findIf {_object isKindOf _x}) > -1) then {
                        [{
                            params ["_object"];
                            if (isNull _object || {isNil QMOD(SYS_LOGISTICS)}) exitWith {};
                            [MOD(SYS_LOGISTICS), "keep", [_object]] call ALIVE_fnc_logistics;
                        }, [_object], 1] call CBA_fnc_waitAndExecute;
                    };
                }];
                _hooked pushBack _x;
            };
        } forEach allCurators;
        sleep 10;
    };
};

// ============================================================================
// Where each mission-placed object stood when the mission started, before
// anything moved it. Player Logistics keys an Eden object on this spot, so it
// gets the same key on every load wherever it settles (a vehicle set down
// above the ground rolled a few metres each time, so its saved entry was
// dropped and the next load deleted it). Server only: the store lives there.
// ============================================================================
if (isServer) then {
    private _kinds = ["Reammobox_F","Static","ThingX","LandVehicle","Air","Ship"];
    {
        private _object = _x;
        if ((_kinds findIf {_object isKindOf _x}) > -1) then {
            // there at the start: the save gate keeps it, and its record is marked as placed in Eden (#1210). On a
            // dedicated server this can run after the logistics load (9 Dec, 30 s in), so what the load made from the
            // save, or players kept or bought by then, is left unmarked: marked, its record read as an Eden object's,
            // and the next load dropped it with no Eden object to match
            private _bought = _object getVariable ["ALiVE_recruitedVehicleBy", ""];
            if !((_object getVariable [QGVAR(MADE), false]) isEqualTo true || {(_object getVariable [QGVAR(KEEP), false]) isEqualTo true} || {_bought isEqualType "" && {_bought != ""}}) then {
                _object setVariable [QGVAR(START), true];
            };
            if (isNil {_object getVariable QGVAR(STARTPOS)}) then { _object setVariable [QGVAR(STARTPOS), getPosATL _object] };
            // its cargo, fuel and damage as the mission starts it: changed later, a save takes it (#1202). Taken on
            // its own: the module can set the spot above first, and an Eden crate filled by a script was then missed
            if (isNil {_object getVariable QGVAR(PRINT)}) then { _object setVariable [QGVAR(PRINT), OBJ_PRINT(_object)] };
        };
    } forEach (allMissionObjects "");

    // The same for anything made after the start and before the saved objects are put back, such as a
    // vehicle another system restores: keyed on where it was made, it still finds its saved entry when
    // someone has driven it off before the load. Keyed on where it stood at the load, it found none,
    // and the load made a second one at the saved spot (#1195). Taken off once the load is done.
    // Only with the module placed: nothing else would take it off again.
    if ((allMissionObjects "ALiVE_SYS_LOGISTICS") isNotEqualTo []) then {
        GVAR(STARTPOSEH) = addMissionEventHandler ["EntityCreated", {
            params ["_object"];
            if (["Reammobox_F","Static","ThingX","LandVehicle","Air","Ship"] findIf {_object isKindOf _x} > -1
                && {isNil {_object getVariable QGVAR(STARTPOS)}}
                // not while it is at the map corner: scripts make objects there and move them a moment later, and every
                // one of a class noted there got the same key, so one saved record between them. Left out, it is keyed
                // on where it stands when it is first needed
                && {(_object distance2D [0, 0]) > 20}) then {
                _object setVariable [QGVAR(STARTPOS), getPosATL _object];
            };
        }];
    };
};
