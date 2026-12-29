#include "\x\alive\addons\mil_opcom\script_component.hpp"
SCRIPT(OPCOMgetHighestPrioObjective);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_OPCOMgetHighestPrioObjective

Description:
Gets current highest priority objective by states given ("attack","attacking","defend","defending","reserve","reserving")

Parameters:
Array - [_opcom (ARRAY) or _side (STRING), _states (ARRAY)]
    The AI Commander itself (an entry of OPCOM_instances), or a side: then the first commander found on that
    side is taken, so a side with a second commander has to be asked with the commander itself (#1386)

Returns:
objective as string, if none is found for that states its ""

Examples:
(begin example)
//
_result = ["WEST",["attacking"]] call ALIVE_fnc_OPCOMgetHighestPrioObjective;
_result = [OPCOM_instances select 1,["attacking"]] call ALIVE_fnc_OPCOMgetHighestPrioObjective;
(end)

See Also:

Author:
Highhead
Jman
---------------------------------------------------------------------------- */

private ["_opcom","_result"];

params ["_side","_states"];

_result = "";

if (_side isEqualType []) then { _opcom = _side } else {
    {
        private _handle = _x;

        if (([_handle,"side",""] call ALiVE_fnc_HashGet) == _side) exitwith {
            _opcom = _handle;
        };
    } foreach OPCOM_instances;
};

if (isnil "_opcom") exitwith {
    ["MIL OPCOM - fnc_OPCOMgetHighestPrioObjective didn't find an OPCOM for side %1! Exiting...",_side] call ALiVE_fnc_dump;
};

private _objectives = [_opcom,"objectives",[]] call ALiVE_fnc_HashGet;

{
    private _objective = _x;

    private _id = [_objective,"objectiveID",""] call ALiVE_fnc_HashGet;
    private _state = [_objective,"opcom_state","none"] call ALiVE_fnc_HashGet;

    if (_state in _states) exitwith {
        _result = _id;
    };
} foreach _objectives;

_result;