#include "\x\alive\addons\mil_logistics\script_component.hpp"
SCRIPT(MLSaveData);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_MLSaveData

Description:
Save mil logistics persistence state via sys_data

Parameters:

Returns:
Boolean

Examples:
(begin example)
// save logistics data
_result = call ALIVE_fnc_MLSaveData;
(end)

See Also:
ALIVE_fnc_MLLoadData

Author:
ARJay
Jman
---------------------------------------------------------------------------- */

private ["_result","_data","_async","_missionName","_message","_messages","_saveResult"];

if !(isServer && {!(isNil "ALIVE_sys_data")} && {!(ALIVE_sys_data_DISABLED)}) exitwith {false};

if(ALiVE_SYS_DATA_DEBUG_ON) then {
    [true, "ALiVE MIL LOGISTICS - Saving data", "mlper"] call ALIVE_fnc_timer;
};

_async = false;
_missionName = (["_FORCE_POOL"] call ALiVE_fnc_storeKeys) select 0; // group, mission and map

_data = ALIVE_globalForcePool;

// Check whether there's at least 1 mil_logistics module with persistence set to true
//
// TODO(marcel): This can probably be done in a more fancy way, e.g. check which factions
// are or aren't persisted and remove them from a copy of ALIVE_globalForcePool and pass
// that to ALiVE_fnc_Data.
private _isPersistent = false;

{
    private _opcom = _x;
    private _module = [_opcom, "module"] call CBA_fnc_hashGet;

    {
        private _object = _x;

        if (_object isKindOf "alive_mil_logistics") then {
            private _persistent = [_object, "persistent"] call ALiVE_fnc_ML;

            if (_persistent) exitWith {
                _isPersistent = true;
            };
        };
    } forEach (synchronizedObjects _module);

    if (_isPersistent) exitWith {};
} forEach OPCOM_instances;

if (!_isPersistent || count (_data select 1) == 0) exitwith {
    //[["ALiVE_LOADINGSCREEN"],"BIS_fnc_endLoadingScreen",true,false] call BIS_fnc_MP;
};

_result = [false,[]];

// Deliveries aren't saved. One asked for but not sent yet (it waits while an empty server is paused) has its groups out of
// the pool already, so the saved copy gets them back: a restart then loses nothing. Once its groups are being made they are
// saved as profiles and don't count here. Only the copy changes, never the pool in play.
isNil {
_data = +_data;
{
    private _ml = _x;
    private _queue = [_ml, "eventQueue"] call ALiVE_fnc_ML;
    private _asked = 0;
    if (!isNil "_queue" && {_queue isEqualType []} && {count _queue > 2}) then {
        {
            private _reserved = [_x, "poolReservation", 0] call ALIVE_fnc_hashGet;
            if (_reserved isEqualType 0 && {!([_x, "poolSettling", false] call ALIVE_fnc_hashGet)}) then { _asked = _asked + _reserved };
            // A player's supplies on their way by helicopter: the load takes the helicopter and its supplies away (#1341),
            // so the saved copy gets back what they cost. Not once they are unloaded, or when the helicopter is lost.
            ([_x, "suppliesFlying", []] call ALIVE_fnc_hashGet) params [["_heliID", ""], ["_cost", 0]];
            private _state = [_x, "state", ""] call ALIVE_fnc_hashGet;
            if (_heliID != "" && {_state in ["transportLoad", "transportLoadWait", "heliTransportStart", "heliTransport", "heliTransportUnloadWait"]}) then {
                private _heli = [ALIVE_profileHandler, "getProfile", _heliID] call ALIVE_fnc_profileHandler;
                if (!isNil "_heli") then {
                    private _aboard = true;
                    if (_heli select 2 select 1) then {
                        private _obj = _heli select 2 select 10;
                        _aboard = _obj isEqualType objNull && {alive _obj}
                            && {_state != "heliTransportUnloadWait" || {!isNull getSlingLoad _obj} || {(_obj getVariable ["ALiVE_SYS_LOGISTICS_CARGO", []]) isNotEqualTo []}};
                    };
                    if (_aboard) then { _asked = _asked + _cost };
                };
            };
        } forEach (_queue select 2);
    };
    if (_asked > 0) then {
        private _factions = [];
        { { _factions pushBackUnique _x } forEach (_x select 1) } forEach (_ml getVariable ["factions", []]);
        {
            private _pool = [_data, _x, 0] call ALIVE_fnc_hashGet;
            if (_pool isEqualType "") then { _pool = parseNumber _pool };
            [_data, _x, _pool + _asked] call ALIVE_fnc_hashSet;
        } forEach _factions;
    };
} forEach (entities "ALiVE_mil_logistics");
};

_message = format["ALiVE Military Logistics - Preparing to save %1 forcepools..",count(_data select 1)];
_messages = _result select 1;
_messages pushback _message;

if(ALiVE_SYS_DATA_DEBUG_ON) then {
    ["SAVE MIL LOGISTICS DATA NOW - MISSION NAME: %1! PLEASE WAIT...",_missionName] call ALiVE_fnc_dump;
    _data call ALIVE_fnc_inspectHash;
};


if (isNil QGVAR(DATAHANDLER)) then {

    if(ALiVE_SYS_DATA_DEBUG_ON) then {
        ["SAVE MIL LOGISTICS, CREATE DATA HANDLER!"] call ALIVE_fnc_dump;
    };

    GVAR(DATAHANDLER) = [nil, "create"] call ALIVE_fnc_Data;
    [GVAR(DATAHANDLER),"storeType",true] call ALIVE_fnc_Data;
};

_saveResult = [GVAR(DATAHANDLER), "write", ["mil_logistics", _data, _async, _missionName]] call ALIVE_fnc_Data;
_result set [0,_saveResult];

_message = format["ALiVE Military Logistics - Save Result: %1",_saveResult];
_messages = _result select 1;
_messages pushback _message;


if(ALiVE_SYS_DATA_DEBUG_ON) then {
    [false, "ALiVE MIL LOGISTICS - Save data complete","mlper"] call ALIVE_fnc_timer;
    ["MIL LOGISTICS SAVE DATA RESULT: %1",_saveResult] call ALiVE_fnc_dump;
};

_result
