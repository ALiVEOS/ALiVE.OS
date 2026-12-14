#include "\x\alive\addons\mil_ied\script_component.hpp"
SCRIPT(removeIED);

#define SUPERCLASS ALIVE_fnc_baseClass
#define MAINCLASS ALIVE_fnc_ied
// Remove IED
private ["_IEDs","_town","_position","_size","_j","_nodel","_debug"];

if !(isServer) exitWith {["RemoveIED Not running on server!"] call ALiVE_fnc_dump;};

_position = _this select 0;
_town = _this select 1;

// the area's decoy clutter goes with its IEDs, and is remembered for the next visit (#1286)
if (!isNil QGVAR(DECOYS) && {_town in GVAR(DECOYS)}) then {
    private _rec = GVAR(DECOYS) get _town;
    _rec set ["turn", (_rec get "turn") + 1];
    private _kept = (_rec get "list") select {
        _x params ["", "", "", "_obj", "_down"];
        // one that was never put back this time stays on the list; one destroyed or taken away does not come back
        if (_down && {!alive _obj}) then { false } else {
            if (!isNull _obj) then {
                // only a piece that can be pushed about is remembered anew; the rest keep the place they were given
                if (toLower getText (configOf _obj >> "simulation") == "thingx") then { _x set [1, getPosATL _obj]; _x set [2, [vectorDir _obj, vectorUp _obj]] };
                deleteVehicle _obj;
            };
            _x set [3, objNull]; _x set [4, false];
            true
        };
    };
    _rec set ["list", _kept];
};

_IEDs = [[GVAR(STORE), "IEDs"] call ALiVE_fnc_hashGet, _town] call ALiVE_fnc_hashGet;
// an area where no IED could go down is not recorded
if (isNil "_IEDs") exitWith {};


    //["REMOVE IED: %1",_IEDs] call ALIVE_fnc_dump;

_removeIED = {
    private ["_IED","_IEDObj","_IEDCharge","_IEDskin","_IEDpos","_trgr"];

    // Resolved integration mode - "mine" means we defer to Arma's mineActive
    // detection (legacy thirdParty=Yes), "alive" means full ALiVE pipeline.
    private _integrationMode = ADDON getVariable ["resolvedIntegrationMode", "alive"];
    private _thirdParty = (_integrationMode == "mine");

    _IEDpos = [_value, "IEDpos", [0,0,0]] call ALiVE_fnc_hashGet;
    _IEDskin = [_value, "IEDskin", "ALIVE_IEDUrbanSmall_Remote_Ammo"] call ALiVE_fnc_hashGet;

    // The IED itself, as createIED put it down, so one of another town or a piece of clutter of the same class is never
    // taken for it. It used to be whatever of its class lay within 1 m of the stored position: an IED that had settled or
    // been nudged past that was left standing, armed, and its area counted as cleared.
    _IEDObjArr = [(missionNamespace getVariable [QGVAR(PLACED), createHashMap]) getOrDefault [_key, objNull]] select { !isNull _x };

    // If no object found at exact position, remove from store and skip. A charge left lying there by an IED
    // removed some other way (defused with ACE before the IED's own clean-up was in) goes too
    // An IED skipped on entry because a player stood near its spot was never put down: keep it for the next visit
    if (count _IEDObjArr == 0 && {[_value, "IEDdeferred", false] call ALiVE_fnc_hashGet}) exitWith {
        [_value, "IEDdeferred"] call ALiVE_fnc_hashRem;
    };
    if (count _IEDObjArr == 0) then {
        _forget pushBack _key;
        { if (isNull attachedTo _x) then { deleteVehicle _x } } forEach (_IEDpos nearObjects ["ALIVE_DemoCharge_Remote_Ammo", 2]);
    } else {

    _IEDObj = _IEDObjArr select 0;

    // An IEDD Notebook IED that players defused stays in place with iedd_ied_bomb false: forget
    // it too, or the next visit brings it back armed. Every other IED leaves that variable unset.
    private _defused = !((_IEDObj getVariable ["iedd_ied_bomb", true]) isEqualTo true);

    // Assuming 3rd party IED mods are using mines
    if (isNil "_IEDObj" || {_defused} || {(!(mineActive _IEDObj) && (_thirdParty))}) then {
        //["IED NOT FOUND at %1 for %2", _IEDpos, _IEDskin] call ALiVE_fnc_dump;

        // Remove the IED from the store
        _forget pushBack _key;
    };

    if (ADDON getVariable "debug") then {
        private _debugmarkers = ADDON getVariable ["debugmarkers",[]];
        {

            if ((markerPos _x) distance _IEDpos < 3) then {
                // ["IED delete marker: %1, %2, %3", _x, markerpos _x, _IEDpos] call ALiVE_fnc_dump;
                [_x] call cba_fnc_deleteEntity;
                _debugmarkers set [_foreachindex, -1];
                ADDON setVariable ["debugmarkers", _debugmarkers - [-1]];
            };
        } foreach _debugmarkers;
    };

    // A dud is never armed, so it has no charge: nothing to delete rather than an error.
    _IEDCharge = _IEDobj getVariable ["charge", objNull];

    // Delete the IED's own triggers, not every trigger within 3 m of it: a town's or an
    // ambush's IED trigger can stand that close, and the town would plant no more.
    {
        deleteVehicle (_IEDObj getVariable [_x, objNull]);
    } foreach ["Trigger", "Detect_Trigger", "Det_Trigger"];

    deleteVehicle _IEDCharge;
    deleteVehicle _IEDObj;

    }; // end else (IED object found)

};

// Keys are forgotten after the walk, not during it: taking one out mid-walk shifted the rest, so the
// next IED was skipped, left standing, and placed a second time on the next visit.
private _forget = [];
[_IEDs, _removeIED] call CBA_fnc_hashEachPair;
if (_forget isNotEqualTo []) then {
    { [_IEDs, _x] call ALiVE_fnc_hashRem } forEach _forget;
    [[GVAR(STORE), "IEDs"] call ALiVE_fnc_hashGet, _town, _IEDs] call ALiVE_fnc_hashSet;
};

if ([ADDON, "debug"] call MAINCLASS) then {
    ["Removed IEDs at %1 (%2)", _town, _position ] call ALIVE_fnc_dump;
};