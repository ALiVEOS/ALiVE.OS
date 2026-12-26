#include "\x\alive\addons\x_lib\script_component.hpp"
SCRIPT(baseClassHash);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_baseClassHash
Description:
Base class

Parameters:
Nil or Object - If Nil, return a new instance. If Object, reference an existing instance.
String - The selected function
Array - The selected parameters

Returns:
Any - The new instance or the result of the selected function and parameters

Attributes:
Nil - create - Create instance
Nil - destroy - Destroy instance

Examples:
(begin example)
// Create instance
_logic = [nil, "create"] call ALIVE_fnc_baseClassHash;

// Destroy instance
[_logic, "destroy"] call ALIVE_fnc_baseClassHash;
(end)

See Also:
- nil

Author:
Wolffy.au
Jman

Peer reviewed:
nil
---------------------------------------------------------------------------- */
if(
    isNil "_this" ||
    {typeName _this != "ARRAY"} ||
    {count _this == 0} ||
    {typeName (_this select 0) != "ARRAY"} // changed to array
) then {
    _this = [[], "create"]; // changed to array
};

TRACE_1("baseClassHash - input",_this);

//logic: changed to array as the allowed not sure if this is right..
params [
    ["_logic", objNull, [objNull,[]]],
    ["_operation", "", [""]],
    ["_args", objNull, [objNull,[],"",0,true,false]]
];

private _result = true;

switch(_operation) do {

    case "create": {
        // Create a module object for settings and persistence
        _result = [
            [
                ["class", ALIVE_fnc_baseClassHash]
            ]
        ] call ALiVE_fnc_hashCreate;
    };

    case "destroy": {
        // Emptied in two steps, with new lists, never one key at a time: another script reading the hash meanwhile
        // got the value of a neighbouring key ("busy" of a group came back as text in the commander's search for
        // groups). The old lists stay whole for whoever holds them. The keys go first: with no keys, a reader gets
        // its default.
        _logic set [1, []];
        _logic set [2, []];

        _logic = nil;
    };

    default {
        private _baseclass = [_logic,"class", _fnc_scriptNameParent] call ALiVE_fnc_hashGet;
        ["class '%3' does not support operation '%2' - %1", _logic, _operation, _baseclass] call ALiVE_fnc_dump;
    };

};

TRACE_1("baseClassHash - output",_result);

_result;
