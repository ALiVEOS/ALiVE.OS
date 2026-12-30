#include "\x\alive\addons\x_lib\script_component.hpp"
SCRIPT(landRemote);

/* ----------------------------------------------------------------------------
Function: ALiVE_fnc_landRemote

Description:
Executes land on the units remote location automatically

Parameters:
Object - Given unit
Array - position

Returns:
Nothing

Examples:
[_unit, _type] call ALiVE_fnc_landRemote;

See Also:
-

Author:
Highhead
Jman
---------------------------------------------------------------------------- */

params [
    ["_unit", objNull, [objNull]],
    ["_args", "Land", [""]]
];

if !(alive _unit) exitwith {["landRemote failed - dead/empty unit"] call ALiVE_fnc_dump};

//Flag for usage with ALiVE_fnc_unitReadyRemote
_unit setvariable [QGVAR(MOVEDESTINATION),getpos _unit];
// #1409: the last flight order of a Combat Support aircraft, for a pilot who gets the seat back (NEO_fnc_pilotSeatWatch)
if (_unit getVariable ["ALIVE_CombatSupport", false]) then { _unit setVariable ["ALiVE_CS_flightOrder", [["LAND", _args], []] select (toUpper _args == "NONE")] };

if (local _unit) exitwith {
    _unit land _args;
};

//if !local send to server to distribute
if !(isServer) then {
    _this remoteExecCall ["ALiVE_fnc_landRemote",2];
} else {
    _this remoteExecCall ["ALiVE_fnc_landRemote", owner _unit];
};
