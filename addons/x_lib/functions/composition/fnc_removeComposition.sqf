#include "\x\alive\addons\x_lib\script_component.hpp"
SCRIPT(removeComposition);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_removeComposition

Description:
Removes a spawned composition

Parameters:
Array - position
Number - radius

Returns: nothing

Examples:
(begin example)
//
_result = [getpos player,50] call ALIVE_fnc_removeComposition;
(end)

See Also:

Author:
Highhead
Jman
---------------------------------------------------------------------------- */

params ["_position","_radius"];

//["- Removing  Composition: %1", _this] call ALiVE_fnc_dump;

private _compositions = [MOD(PCOMPOSITIONS),"compositions",[]] call ALiVE_fnc_HashGet;
private _positions = _compositions select 0;
private _data = _compositions select 1;
private _indexes = [];

{
    private _compositionPosition = _x;

    if (_compositionPosition distance _position < _radius) then {
        _indexes pushBack _foreachIndex;

        // The composition's own handler is the charge that carries its object list. The nearest charge of any kind
        // was taken, and an insurgent roadblock's "disable" action keeps a second hidden charge on the same spot:
        // when that one was the nearer, the list came back empty, nothing was deleted and the roadblock stayed
        // standing after the "disabled" message (#1275). An IED's charge close by could be picked the same way
        private _handlers = (nearestObjects [_compositionPosition, ["ALIVE_DemoCharge_Remote_Ammo"], 5]) select {
            (_x getVariable [QGVAR(COMPOSITION_OBJECTS),[]]) isNotEqualTo []
        };
        private _dataHandler = _handlers param [0, objNull];
        private _objects = _dataHandler getvariable [QGVAR(COMPOSITION_OBJECTS),[]];

        ["ALiVE Remove Composition - at %1: %2 object(s) removed%3", mapGridPosition _compositionPosition, {!isNull _x} count _objects,
            ["", "; no object list was found for it within 5 m"] select (isNull _dataHandler)] call ALiVE_fnc_dump;

        {deleteVehicle _x} foreach _objects;
        if (!isNull _dataHandler) then {deleteVehicle _dataHandler};
    };
} foreach _positions;

{
    _positions set [_x,objNull];
    _positions = _positions - [objNull];

    _data set [_x,objNull];
    _data = _data - [objNull];
} foreach _indexes;

_compositions set [0,_positions];
_compositions set [1,_data];

if (!isnil "ALiVE_CIV_PLACEMENT_ROADBLOCKS") then {
    {
        if (_x distance _position < _radius) then {
            ALiVE_CIV_PLACEMENT_ROADBLOCKS set [_foreachIndex,objNull];
        };
    } foreach ALiVE_CIV_PLACEMENT_ROADBLOCKS;

    ALiVE_CIV_PLACEMENT_ROADBLOCKS = ALiVE_CIV_PLACEMENT_ROADBLOCKS - [objNull];
};

