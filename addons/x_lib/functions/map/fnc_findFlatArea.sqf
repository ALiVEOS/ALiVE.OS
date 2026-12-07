#include "\x\alive\addons\x_lib\script_component.hpp"
SCRIPT(findFlatArea);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_findFlatArea
Description: Finds an empty flat area within given radius

Parameters:
0: position to search from
1: radius to search
2: flat size
3: gradient (allowed height difference of flatarea in mtrs)
4: building clearance in metres (optional, default 0 = no check): no building, terrain or placed,
   within this distance of the spot
5: tries (optional, default 3000) before it gives up and hands back the position it was given
6: clear of trees, rocks, walls and fences (not bushes) in metres (optional, default 0 = no check), for a
   helicopter setting down: isFlatEmpty keeps its distance from objects but not from all of these

Returns:
guess what

Examples:
(begin example)
//finds an empty flat area within 200mtrs from the player
_flatpos = [getpos player, 200] call ALIVE_fnc_findFlatArea;
(end)

See Also:
- nil

Author:
BON INF
Jman

Peer reviewed:
HighHead
Jman
---------------------------------------------------------------------------- */
private ["_position","_radius","_pos","_maxgradient","_gradientarea","_debug"];

_position = _this select 0;

if(count _this > 1) then {_radius = _this select 1;} else {_radius = 2;};
if(count _this > 2) then {_gradientarea = _this select 2} else {_gradientarea = 5};   // in metres
if(count _this > 3) then {_maxgradient = _this select 3} else {_maxgradient = 0.1};   // in [0,1]
private _clearance = _this param [4, 0, [0]];
private _tries = (_this param [5, 3000, [0]]) max 1;
private _objectClearance = _this param [6, 0, [0]];

if (isnil "_position" || {!(_position isEqualType [])} || {count _position < 2}) exitWith {
    // Bail on bad input instead of falling through: the 3000-iteration loop below reads
    // (_position select 0/1) every pass, so a nil/short position spammed thousands of
    // "Undefined variable _position" errors per call. Return [] (the normal no-flat-area
    // result) so callers handle it as "not found".
    ["ALiVE_fnc_findFlatArea retrieved wrong input %1 from %2!",_this,_fnc_scriptNameParent] call ALiVE_fnc_Dump;
    []
};

_debug = false;
_pos = [];

for "_i" from 1 to _tries do {
        _pos = [(_position select 0) + _radius - random (2*_radius),(_position select 1) + _radius - random (2*_radius),0];
        _pos = _pos isflatempty [
                10,            	//--- Minimal distance from another object
                1,				//--- If 0, just check position. If >0, select new one
                _maxgradient,   //--- Max gradient
                _gradientarea,  //--- Gradient area
                0,              //--- 0 for restricted water, 2 for required water,
                false,          //--- True if some water can be in 25m radius
                ObjNull         //--- Ignored object
        ];
        if (count _pos > 0) then {
                _pos set [2,0];
                // Avoid roads and helipads
                if (count (_pos nearRoads 20) != 0 || {count (_pos nearObjects ["HeliH", 30]) != 0}) then {
                        _pos = [];
                };
                // and buildings, when asked: isFlatEmpty only keeps 10 m from other objects
                if (_clearance > 0 && {count _pos > 0} && {
                        (nearestTerrainObjects [_pos, ["HOUSE", "BUILDING", "CHURCH", "CHAPEL", "FUELSTATION", "HOSPITAL", "LIGHTHOUSE", "TRANSMITTER", "WATERTOWER", "BUNKER", "FORTRESS", "RUIN"], _clearance, false, true]) isNotEqualTo []
                        || {(_pos nearObjects ["House", _clearance]) isNotEqualTo []}
                }) then {
                        _pos = [];
                };

        };
        if (_objectClearance > 0 && {count _pos > 0} && {
                (nearestTerrainObjects [_pos, ["TREE", "SMALL TREE", "ROCK", "ROCKS", "WALL", "FENCE"], _objectClearance, false, true]) isNotEqualTo []
        }) then {
                _pos = [];
        };
        if (count _pos > 0) exitWith {
                if (_debug) then {["ALiVE-%1 Attempts to find flat area: %3 - found pos: %2", time, _pos, _i] call ALiVE_fnc_dump;};

                _pos;
        };
};

if (count _pos == 0) then {
        _pos = _position;

        if (_debug) then {["ALiVE-%1 ALiVE_fnc_findFlatArea defaulting to original pos after 3000 attempts: %2", time, _pos] call ALiVE_fnc_dump;};
};

_pos;
