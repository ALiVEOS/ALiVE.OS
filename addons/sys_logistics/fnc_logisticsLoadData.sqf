#include "\x\alive\addons\sys_logistics\script_component.hpp"
SCRIPT(logisticsLoadData);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_logisticsLoadData

Description:
Triggers Loading Data on all running SYS LOGISTICS instances, triggers and ends Loadingscreen
Needs to run serverside

Parameters:
none

Returns:
Boolean

Examples:
(begin example)
//trigger SYS LOGISTICS load from DB
call ALIVE_fnc_logisticsLoadData;
(end)

See Also:
ALIVE_fnc_logisticsSaveData

Author:
Highhead
Jman
---------------------------------------------------------------------------- */

if !(isServer && {!(isNil "ALIVE_sys_data")} && {!(ALIVE_sys_data_DISABLED)}) exitwith {false};

private ["_data"];

if(ALiVE_SYS_DATA_DEBUG_ON) then {
    [true, "ALiVE SYS LOGISTICS persistence load data started", "logisticsper"] call ALIVE_fnc_timer;
};

_async = false;
_missionName = ([""] call ALiVE_fnc_storeKeys) select 0; // group, mission and map

if (isNil QGVAR(DATAHANDLER)) then {

    if(ALiVE_SYS_DATA_DEBUG_ON) then {
        ["LOAD SYS LOGISTICS, CREATE DATA HANDLER!"] call ALIVE_fnc_dump;
    };

    GVAR(DATAHANDLER) = [nil, "create"] call ALIVE_fnc_Data;
    [GVAR(DATAHANDLER),"storeType",true] call ALIVE_fnc_Data;
};

private _readT0 = diag_tickTime;
_data = [GVAR(DATAHANDLER), "bulkLoad", ["sys_logistics", _missionName, _async]] call ALIVE_fnc_Data;
private _readT1 = diag_tickTime;

_data = [MOD(SYS_LOGISTICS),"convertData",_data] call ALiVE_fnc_logistics;
// for the load's times line: reading the save, converting it
GVAR(LOADTIMES) = [_readT1 - _readT0, diag_tickTime - _readT1];

if (!(isnil "_this") && {typeName _this == "BOOL"} && {!_this}) exitwith {

    if(ALiVE_SYS_DATA_DEBUG_ON) then {
        [false, "ALiVE SYS LOGISTICS persistence load data complete", "logisticsper"] call ALIVE_fnc_timer;
    };

    _data
};

_data