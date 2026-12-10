#define SUPERCLASS ALIVE_fnc_baseClass
#define MAINCLASS ALIVE_fnc_ied
#define DEFAULT_VB_IED_THREAT 5
#define DEFAULT_VBIED_SIDE "CIV"
#include "\x\alive\addons\mil_IED\script_component.hpp"
SCRIPT(createVBIED);

// Rig a vehicle as a car bomb.
// Parameters: the vehicle, (optional) the threat in percent (the module's VB-IED Threat),
// (optional, Jman) true to rig it whatever its side, the threat or the module's areas

private ["_IEDskins","_IED","_trg","_vehicle","_debug","_threat","_side"];

if (isNil QUOTE(ADDON)) exitWith {};

_vehicle = _this select 0;
_threat = if (count _this > 1) then {_this select 1} else {ADDON getvariable ["VB_IED_Threat", DEFAULT_VB_IED_THREAT]};

_debug = ADDON getVariable ["debug", false];
_side = ADDON getvariable ["VB_IED_Side", DEFAULT_VBIED_SIDE];

if (_vehicle getVariable [QUOTE(ADDON(VBIED)),false]) exitWith {};

_fate = random 100;

if (_debug) then {
    ["Threat: %1, Fate: %4, Side: %2, VBIED: %3", _threat, _side, (_vehicle getvariable [QUOTE(ADDON(VBIED)), false]), _fate] call ALiVE_fnc_dump;
};

// The side the setting means. The game reports an empty car as civilian whatever it is, so EAST,
// WEST and IND never rigged a parked one: an empty car goes by the side its class is made for. A
// car with somebody alive in it keeps the side of who is in it, so one a player is driving is never
// taken for a civilian car. placeVBIED judges the cars it picks the same way.
private _vehicleSide = if (((crew _vehicle) findIf {alive _x}) < 0) then {
    [getNumber (configFile >> "CfgVehicles" >> typeOf _vehicle >> "side")] call ALIVE_fnc_sideNumberToText
} else {
    str (side _vehicle)
};

// A third argument of true rigs this car whatever its side, the threat or the module's areas:
// a Zeus picked it by hand
private _force = _this param [2, false, [true]];
if (!alive _vehicle) exitWith {};
if (!_force && {_fate > _threat || _vehicleSide != _side || (_vehicle isKindOf "Quadbike_01_base_F")}) exitWith {};

// Make sure vehicle is not in blacklist

_taor = [ADDON, "taor"] call MAINCLASS;
_blacklist = [ADDON, "blacklist"] call MAINCLASS;

// check markers for existance
private ["_marker","_counter","_black","_t"];

_black = false;
_t = true;

// Inside any of the markers, not just the last: each pass of the old loops overwrote the answer,
// so with 2 or more markers only the last one counted.
if(count _blacklist > 0) then {
    _black = (_blacklist findIf { [_vehicle, _x] call ALiVE_fnc_inArea }) > -1;
};

if (_black && {!_force}) exitWith {};

if(count _taor > 0) then {
    _t = (_taor findIf { [_vehicle, _x] call ALiVE_fnc_inArea }) > -1;
};

if (!_t && {!_force}) exitWith {};

// create IED object and attach to vehicle
//_IEDskins = ["Land_IED_v1_PMC","Land_IED_v2_PMC","Land_IED_v3_PMC","Land_IED_v4_PMC"];

_IED = createVehicle ["ALIVE_DemoCharge_Remote_Ammo",getposATL _vehicle, [], 0, "CAN_COLLIDE"];
_IED setDir 270;
if (_vehicle isKindOf "vn_bicycle_base" || _vehicle isKindOf "Motorcycle") then {
    _IED attachTo [_vehicle, [0,0,-1]];
} else {

    _IED attachTo [_vehicle, [0,-1,-1.08]];
};
_IED setVectorUp [0,0,-1];




[_vehicle] spawn {
    _vehicle = _this select 0;
    while {alive _vehicle} do {
        if  (ADDON getVariable ["debug",false]) then {
            private "_marker";
            _marker = _vehicle getvariable ["marker",nil];
            if (isNil "_marker" || {!(_marker in allMapMarkers)}) then {
                private ["_vbiedm","_t","_markers"];
                _t = format["vbied_r%1", floor (random 1000)];
                _marker = [_t, getposATL _vehicle, "Icon", [0.5,0.5], "TYPE:", "mil_dot_noShadow", "COLOR:", "ColorRed", "GLOBAL","TEXT:","VBIED"] call CBA_fnc_createMarker;
                _vehicle setVariable ["marker",_marker];
            } else {
                _marker setmarkerpos position _vehicle;
            };
        } else {
            // with Debug off there is only a marker to take away once: checked every 5 s, not every 0.3 s
            // (71 of these loops ran all night on an empty server, WR, 4 Dec)
            _marker = _vehicle getVariable ["marker", ""];
            if (_marker != "") then { [_marker] call CBA_fnc_deleteEntity; _vehicle setVariable ["marker", nil] };
            sleep 4.7;
        };
        sleep 0.3;
    };
    _marker = _vehicle getvariable ["marker",nil];
    if (!isNil "_marker") then {[_marker] call CBA_fnc_deleteEntity;};
};


// Add damage handler
_ehID = _IED addeventhandler ["HandleDamage",{
//    diag_log str(_this);

    // A stray scrap doesn't set it off: with ACE, fragments from another blast touch a charge 150 m away
    // with 0.002 to 0.025 damage, and every one of them set off a second car bomb (Eric on Discord, 25 Oct).
    // A blast close enough to count, or a hit on the charge itself, carries far more.
    if ((_this select 2) < 0.3) exitWith { 0 };

    if (MOD(mil_IED) getVariable "debug") then {
        ["ALIVE-%1 IED: %2 explodes due to damage by %3", time, (_this select 0), (_this select 3)] call ALiVE_fnc_dump;
        [(_this select 0) getvariable "Marker"] call cba_fnc_deleteEntity;
    };

    // Spawn an ammo class that detonates at rest (#890). The M_Mo_*_AT_LG
    // round used before spawns non-null but inert (guided ammo, no velocity)
    // -> the VBIED did no damage. A car bomb is a big blast, so weight toward
    // the larger bombs; a demo charge as the lighter option (#1224). Confirmed
    // detonating classes per the in-game test 2026-05-30.
    private _vbShell = [["Bomb_04_F","Bomb_03_F","DemoCharge_Remote_Ammo_Scripted"],[3,3,1]] call BIS_fnc_selectRandomWeighted;
    (_vbShell createVehicle [(getpos (_this select 0)) select 0, (getpos (_this select 0)) select 1,0]) setDamage 1;

    // A VBIED has no triggers of its own, so nothing is swept up here: a sweep of every
    // trigger within 3 m took a town's or an ambush's IED trigger if it blew up that close.

    // Update Sector Hostility
    [position (_this select 0), [str(side (_this select 3))], +10] call ALiVE_fnc_updateSectorHostility;

    deletevehicle (_this select 0);
}];

_IED setVariable ["ehID",_ehID, true];
// The charge is its own: a disarm, a Combat Support crew or removeIED delete what this names,
// and naming the car took the car away with it.
_IED setvariable ["charge", _IED, true];

// Set off by whoever comes near, as a roadside IED is (#1102): a parked car bomb beeped at a player
// walking up and did nothing. armIED was left out in April because it took the empty car it sits
// under for a vehicle driving onto it; it now counts only men and vehicles with someone alive in
// them, so the car sets it off only once a player gets in. An engineer gets its careful approach
// and Disarm action, and the charge can still be shot. A car bomb's blast, as when the charge is shot:
// the roadside IED's mostly small shell barely scratched the car.
[_IED, typeOf _vehicle, [["Bomb_04_F","Bomb_03_F","DemoCharge_Remote_Ammo_Scripted"],[3,3,1]] call BIS_fnc_selectRandomWeighted] call ALIVE_fnc_armIED;

// what gives it away: the load, sitting low, the beeping, a detector (each set in the module)
[_vehicle, _IED] call ALiVE_fnc_vbiedTells;

if (_debug) then {
    ["ALIVE-%1 IED: Creating VB-IED for %2 at %3", time, typeof _vehicle, getposATL _vehicle] call ALiVE_fnc_dump;
};

_vehicle setVariable [QUOTE(ADDON(VBIED)),true];