#include "\x\alive\addons\sys_logistics\script_component.hpp"
// what is in its backpacks, uniforms and vests (#1363), and on its loose weapons (#1364)
#define OBJ_CONTENTS(OBJ) (if (everyContainer OBJ isEqualTo [] && {weaponsItemsCargo OBJ isEqualTo []} && {magazinesAmmoCargo OBJ isEqualTo []}) then { [] } else { [objNull, "contentsRead", OBJ] call ALiVE_fnc_logistics })
#define OBJ_PRINT(OBJ) (hashValue [getItemCargo OBJ, getMagazineCargo OBJ, getWeaponCargo OBJ, getBackpackCargo OBJ, OBJ_CONTENTS(OBJ), round (fuel OBJ * 100), round (damage OBJ * 100)])
SCRIPT(setObjectState);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_setObjectState
Description:

Sets the state of the given object with given state

Parameters:
_this select 0: object to set state on
_this select 1: ARRAY (#HASH) of state

Returns:
ARRAY - Hash of objects state

See Also:
- <ALIVE_fnc_getObjectSize>

Author:
Highhead
Jman

Peer Reviewed:
nil
---------------------------------------------------------------------------- */
if (isnil "_this") exitwith {};

params [["_object", objNull, [objNull]], ["_state", ["",[],[],nil], [[]]]];

private ["_id","_data"];

_id = [MOD(SYS_LOGISTICS),"id",_object] call ALiVE_fnc_logistics;
[GVAR(STORE),_id,_state] call ALiVE_fnc_HashSet;

// Kept for players (#1210): marked again before anything below saves it, so the save gate keeps it
private _keep = [_state, QGVAR(KEEP), false] call ALiVE_fnc_HashGet;
if (_keep isEqualType "") then { _keep = (toLower _keep) in ["true", "1"] };
if (_keep isEqualType 0) then { _keep = _keep != 0 };
// A record saved before the gate has no such mark. One put back on an object already there (not made by the load,
// not placed in Eden) was kept for a reason the save no longer shows, so it stays kept rather than dropped; one the
// load makes is kept as made from a record. Another module's own object is still left out (see "gate")
if (!(_keep isEqualTo true) && {isNil {[_state, QGVAR(KEEP)] call ALiVE_fnc_HashGet}} && {isNil {[_state, QGVAR(EDITOR)] call ALiVE_fnc_HashGet}}
    && {!((_object getVariable [QGVAR(MADE), false]) isEqualTo true)} && {!((_object getVariable [QGVAR(START), false]) isEqualTo true)}) then { _keep = true };
if (_keep isEqualTo true) then { _object setVariable [QGVAR(KEEP), true] };
// Placed in Eden, and saved as such: marked so again. On a dedicated server the start's own mark (XEH_postInit) comes after
// the load and leaves out what is kept for players, so a used Eden vehicle lost the mark at the first restart. Moved in Eden
// after that, it came back twice, and deleted in the game, it came back at the next start
private _eden = [_state, QGVAR(EDITOR), false] call ALiVE_fnc_HashGet;
if (_eden isEqualType "") then { _eden = (toLower _eden) in ["true", "1"] };
if (_eden isEqualType 0) then { _eden = _eden != 0 };
if (_eden isEqualTo true && {(_object getVariable [QGVAR(EDITOR), false]) isEqualTo true} && {!((_object getVariable [QGVAR(MADE), false]) isEqualTo true)}
    && {(_object getVariable ["ALiVE_recruitedVehicleBy", ""]) isEqualTo ""}) then { _object setVariable [QGVAR(START), true] };

// A crate players ordered (#1306): marked before setEH below, which protects it from vehicles again
private _ordered = [_state, QGVAR(ORDERED), false] call ALiVE_fnc_HashGet;
if (_ordered isEqualType "") then { _ordered = (toLower _ordered) in ["true", "1"] };
if (_ordered isEqualType 0) then { _ordered = _ordered != 0 };
if (_ordered isEqualTo true) then { _object setVariable [QGVAR(ORDERED), true] };

[_logic,"setEH",[_object]] call ALiVE_fnc_logistics;

// A piece of a composition still held still while the rest goes up (fnc_spawnComposition) is the load's from here: its
// saved place counts, not its place in the composition. Not let go if it is already stowed, which is off for that
if (!isNil {_object getVariable "ALiVE_compositionHeld"}) then {
    _object setVariable ["ALiVE_compositionHeld", nil];
    if (!isObjectHidden _object && {isNull (_object getVariable [QGVAR(CONTAINER), objNull])}) then { _object enableSimulationGlobal true };
};

_object setposATL ([_state,QGVAR(POSITION)] call ALiVE_fnc_HashGet);
_object setVectorDirAndUp ([_state,QGVAR(VECDIRANDUP)] call ALiVE_fnc_HashGet);

// Nothing is saved while the cargo goes back in (see "updateObject"): stowing, towing or lifting saves both the vehicle and
// what it carries, and at this point the vehicle has its starting fuel, damage, paint and buyer, which
// replaced the saved ones before they are put back below. What it carries lost its mark as kept for players the same way
call {
    private _ALiVE_logisticsRestoring = true;
    [_object,([_state,QGVAR(CARGO)] call ALiVE_fnc_HashGet)] call ALiVE_fnc_setObjectCargo;
};
// Put the saved inventory back once more after ACE has given out its ropes (#1131). With its Add Rope To
// Vehicle Inventory setting on, ACE adds a rope to every vehicle once its settings are in force, a few
// seconds into the mission, so a vehicle restored before that got the saved rope and a new one, and every
// load gave one more. Only the weapon, magazine and item lists are put back; what is stowed, towed or lifted
// is left as the line above set it. Without ACE's towing, nothing is added and this doesn't run.
private _cargoAgain = [_state,QGVAR(CARGO)] call ALiVE_fnc_HashGet;
if (!isNil "ace_towing_fnc_addRopeToVehicle" && {!isNil "_cargoAgain"} && {_cargoAgain isEqualType []} && {count _cargoAgain > 4}) then {
    [_object, [[], [], [], _cargoAgain select 3, _cargoAgain select 4]] spawn {
        params ["_v", "_cargo"];
        // its settings in force means the rope is on its way; the setting off, it never is, and 30 s ends the wait
        waitUntil { sleep 1; !isNil "ace_towing_addRopeToVehicleInventory_initialized" || {time > 30} };
        sleep 2;
        if (!isNull _v && {alive _v}) then { [_v, _cargo] call ALiVE_fnc_setObjectCargo };
    };
};
[_object,([_state,QGVAR(FUEL)] call ALiVE_fnc_HashGet)] call ALiVE_fnc_setObjectFuel;

// ACE fuel and ammo cargo as saved (#869), through ACE's own setters so it updates what it shows.
private _aceFuel = [_state, QGVAR(ACEFUEL), -1] call ALiVE_fnc_HashGet;
if (_aceFuel isEqualType 0 && {_aceFuel >= 0}) then {
    if (!isNil "ace_refuel_fnc_setFuel") then { [_object, _aceFuel] call ace_refuel_fnc_setFuel } else { _object setVariable ["ace_refuel_currentFuelCargo", _aceFuel, true] };
};
private _aceAmmo = [_state, QGVAR(ACEAMMO), -1] call ALiVE_fnc_HashGet;
if (_aceAmmo isEqualType 0 && {_aceAmmo >= 0}) then {
    if (!isNil "ace_rearm_fnc_setSupplyCount") then { [_object, _aceAmmo] call ace_rearm_fnc_setSupplyCount } else { _object setVariable ["ace_rearm_currentSupply", _aceAmmo, true] };
};


// A Combat Support transport players took stays theirs: Combat Support doesn't take it back (#1202)
private _taken = [_state, QGVAR(TAKEN), false] call ALiVE_fnc_HashGet;
if (_taken isEqualType "") then { _taken = (toLower _taken) in ["true", "1"] };
if (_taken isEqualType 0) then { _taken = _taken != 0 };
if (_taken isEqualTo true) then { _object setVariable ["ALiVE_CS_takenByPlayers", true, true] };

// The sides it has had (#1202): first, last AI crew, last crew. An empty vehicle reads civilian, so without them one
// taken from the AI lost who it came from at every load (Logistics Hub Trade In and the War Room read them)
private _sides = [_state, QGVAR(SIDES), []] call ALiVE_fnc_HashGet;
if (_sides isEqualType [] && {count _sides == 3}) then {
    {
        if (_x isEqualType "" && {_x in ["WEST", "EAST", "GUER", "CIV"]}) then { _object setVariable [["ALiVE_originalSide", "ALiVE_lastCrewSide", "ALiVE_WR_lastSide"] select _forEachIndex, _x, true] };
    } forEach _sides;
};

// A Recruitment vehicle keeps its buyer and price, and stays out of the profile system as it was
private _boughtBy = [_state, QGVAR(RECRUITEDBY), ""] call ALiVE_fnc_HashGet;
if (_boughtBy isEqualType "" && {(_boughtBy select [0, 1]) == "U"}) then { _boughtBy = _boughtBy select [1] };
if (_boughtBy isEqualType "" && {_boughtBy != ""}) then {
    private _paid = [_state, QGVAR(RECRUITCOST), 0] call ALiVE_fnc_HashGet;
    if (_paid isEqualType "") then { _paid = parseNumber _paid };
    if !(_paid isEqualType 0) then { _paid = 0 };
    _object setVariable ["ALiVE_recruitedVehicleBy", _boughtBy, true];
    _object setVariable ["ALiVE_recruitCost", _paid, true];
};
// The same for an aircraft collected at a Logistics Hub (#1396), known by the key it was given there (ML playerCollect),
// so the air commander doesn't take it after a restart
if ((_boughtBy isEqualType "" && {_boughtBy != ""}) || {_object isKindOf "Air" && {_id isEqualType ""} && {"_collect_" in _id}}) then {
    _object setVariable ["ALIVE_profileIgnore", true, true];
    // destroyed, it leaves the save, as when it was bought: the buyer's machine can own it, where the
    // server's own hooks don't fire, so an empty one blown up would come back whole
    _object addMPEventHandler ["MPKilled", {
        if (isServer && {!isNil "ALiVE_SYS_LOGISTICS"}) then {
            private _id = (_this select 0) getVariable ["ALiVE_sys_logistics_ID", ""];
            if (_id != "") then { [ALiVE_SYS_LOGISTICS, "removeObject", [_id]] call ALIVE_fnc_logistics };
        };
    }];
};

// Paint and fitted parts as saved (#1104), before the damage, as putting parts on can repair them
private _custom = [_state, QGVAR(CUSTOM)] call ALiVE_fnc_HashGet;
if (!isNil "_custom" && {_custom isEqualType []} && {count _custom == 2} && {(_custom select 0) isEqualType []} && {(_custom select 1) isEqualType []}) then {
    // an empty list as false, which leaves that half alone: given [] the function may pick at random
    _custom params ["_tex", "_anim"];
    [_object, [false, _tex] select (_tex isNotEqualTo []), [false, _anim] select (_anim isNotEqualTo [])] call BIS_fnc_initVehicle;
};

_damageModel = [_state,QGVAR(POINTDAMAGE)] call ALiVE_fnc_HashGet;


if (_object isKindof "LandVehicle" || _object isKindOf "Air" || _object isKindOf "Ship") then {
	// _damageModel returns Nil if HP currently not set. This is needed for backwards compatibility
	if (isNil "_damageModel") then {
		if(ALiVE_SYS_DATA_DEBUG_ON) then {
			["SYS_LOGISTICS - RESTORING LEGACY DAMAGE FOR %1", _object] call ALiVE_fnc_dump;
		};
		[_object,([_state,QGVAR(DAMAGE)] call ALiVE_fnc_HashGet)] call ALiVE_fnc_setObjectDamage;
	} else {
		[_object,_damageModel] call ALiVE_fnc_setObjectPointDamage;
	};
} else {
	[_object,([_state,QGVAR(DAMAGE)] call ALiVE_fnc_HashGet)] call ALiVE_fnc_setObjectDamage;
};

// Held still until the ground under it has settled (#1104). Craters, and mods that reshape the ground,
// put their changes back after a load without moving what stands there, so a vehicle restored first sat
// on ground that then dropped or rose under it, and it bounced, flipped or blew up. Frozen, it is set
// back on the ground each time the ground under it moves, and let go once it has stayed put for 15 s
// and ALiVE's craters are all back (3 minutes at most), or as soon as someone gets in. Stowed in a
// container, it's left alone.
if ((_object isKindOf "LandVehicle" || {_object isKindOf "Ship"} || {_object isKindOf "Air" && {((getPosATL _object) select 2) < 2}}) && {simulationEnabled _object}) then {
    [_object, getPosATL _object, [vectorDir _object, vectorUp _object]] spawn {
        params ["_v", "_at", "_dirUp"];
        private _fnc_sim = { params ["_on"]; if (isMultiplayer) then { _v enableSimulationGlobal _on } else { _v enableSimulation _on } };
        private _fnc_free = { isNull _v || {!alive _v} || {isObjectHidden _v} || {!isNull attachedTo _v} || {(crew _v) isNotEqualTo []} };
        if (call _fnc_free) exitWith {};
        [false] call _fnc_sim;
        private _ground = getTerrainHeightASL _at;
        private _still = time;
        private _until = time + 180;
        waitUntil {
            sleep 1;
            if (call _fnc_free) exitWith { true };
            private _now = getTerrainHeightASL _at;
            if (abs (_now - _ground) > 0.05) then {
                _ground = _now;
                _still = time;
                // a frozen vehicle ignores a move, so it is let go for the move alone
                [true] call _fnc_sim;
                _v setPosATL _at;
                _v setVectorDirAndUp _dirUp;
                _v setVelocity [0, 0, 0];
                [false] call _fnc_sim;
            };
            // ALiVE's own craters say when they are all back; until then the ground may still move
            ((time - _still) > 15 && {isNil "ALiVE_sys_craters" || {ALiVE_sys_craters getVariable ["startupComplete", false]}}) || {time > _until}
        };
        // stowed or gone in the meantime: whatever stowed it decides
        if (!isNull _v && {alive _v} && {!isObjectHidden _v} && {isNull attachedTo _v}) then { [true] call _fnc_sim };
    };
};

// as loaded: the next save compares with this, so an object nobody touched isn't saved again (#1202)
if (!isNull _object) then { _object setVariable [QGVAR(PRINT), OBJ_PRINT(_object)] };

_state;