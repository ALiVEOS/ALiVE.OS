#include "\x\alive\addons\mil_c2istar\script_component.hpp"
SCRIPT(taskGetNearestLocationName);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_taskGetNearestLocationName

Description:
Get the nearest location name for a task description

Parameters:
Array - position
Number - (optional) first search radius, default 1000
Boolean - (optional) add the direction from the place when the position is outside it, default true

Returns:
String - "Polovinka", "Polovinka (north-east)" outside the town, or "" with no named place within 5 km

Examples:
(begin example)
(end)

See Also:

Author:
Highhead
Jman
---------------------------------------------------------------------------- */

private ["_taskLocation","_distance","_nearLocations","_nearestLocation"];

_taskLocation = _this select 0;
_distance = if(count _this > 1) then {_this select 1} else {1000};
private _relative = _this param [2, true];

if(isnil "_taskLocation" || {count _taskLocation == 0}) exitWith {""};

// A town or village first, and a local name only when none is in reach: Altis's local names include plain labels
// such as "military", "factory", "power plant" and "quarry", which read badly in a task title ("Reconnoitre
// military") and say nothing about where the place is, while real local names (Kavala Pier, Cape Thelos) still
// serve where there is no settlement nearby.
// A location with no name (some terrains have nameless NameLocal ones) is no use in a sentence.
//
// Bounded expansion. Without an upper bound, callers passing an
// off-map position get a location name from far away that bears
// no real relation to the position -- Rujasu's 2026-05-19 report
// (Chernarus VIPEscort destination at [-2620.79, 3456.32], name
// returned "Pavlovo" from ~14 km away). 5 km cap: if no named
// location within that radius, the position isn't near a real
// settlement and "" is honest. Callers (e.g.
// fnc_taskVIPEscort:258) already handle "" by substituting "the
// destination settlement".
private _maxDistance = 5000;
private _startDistance = _distance;
_nearLocations = [];
{
    private _types = _x;
    _distance = _startDistance;
    _nearLocations = (nearestLocations [_taskLocation, _types, _distance]) select {text _x != ""};
    while {count _nearLocations < 1 && {_distance < _maxDistance}} do {
        _distance = _distance + 500;
        _nearLocations = (nearestLocations [_taskLocation, _types, _distance]) select {text _x != ""};
    };
    if (count _nearLocations > 0) exitWith {};
} forEach [["NameVillage","NameCity","NameCityCapital"], ["NameLocal"]];

if (count _nearLocations < 1) exitWith {""};

private _loc = _nearLocations select 0;
_nearestLocation = text _loc;

// Outside the place, its direction too: three tasks round one town all read "Reconnoitre Polovinka" (Will501),
// and a player can't tell them apart or tell which side of the town to make for. Written after the name, so it
// reads right after any word a title puts before it ("Secure VIP in Polovinka (north-east)"). The place's own
// size counts as inside, so a spot in a large city keeps the plain name.
if (_relative) then {
    private _from = locationPosition _loc;
    private _inside = 400 max ((size _loc) select 0) max ((size _loc) select 1);
    if ((_from distance2D _taskLocation) > _inside) then {
        private _dirs = ["north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west"];
        _nearestLocation = format ["%1 (%2)", _nearestLocation, _dirs select ((round ((_from getDir _taskLocation) / 45)) mod 8)];
    };
};

_nearestLocation