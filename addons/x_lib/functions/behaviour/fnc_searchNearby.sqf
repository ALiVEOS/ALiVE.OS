#include "\x\alive\addons\x_lib\script_component.hpp"
SCRIPT(searchNearby);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_searchNearby
Description:
A group searches the building nearest its leader and regroups, as
CBA_fnc_searchNearby does, but nobody is sent onto a bare roof.

Parameters:
Group or Object - Group, or a unit in it

Returns:
Nil

Examples:
(begin example)
[_group] call ALIVE_fnc_searchNearby;
(end)

See Also:
- <ALIVE_fnc_bareRoofPositions>

Author:
Jman
---------------------------------------------------------------------------- */

params [["_group", grpNull, [grpNull, objNull]]];

if (_group isEqualType objNull) then { _group = group _group };
if (isNull _group || {!local _group}) exitWith {};

private _building = nearestBuilding (leader _group);
if (isNull _building || {(leader _group) distance _building > 500}) exitWith {};

[_group, _building] spawn {
    params ["_group", "_building"];
    private _leader = leader _group;

    private _bare = [_building] call ALIVE_fnc_bareRoofPositions;
    private _places = [];
    { if (_x isNotEqualTo [0,0,0] && {!(_forEachIndex in _bare)}) then { _places pushBack _x } } forEach (_building buildingPos -1);
    if (_places isEqualTo []) exitWith {};

    // regroup here once everyone is done
    _group lockWP true;
    private _wp = _group addWaypoint [getPosASL _leader, -1, currentWaypoint _group];
    _wp setWaypointStatements [
        "({unitReady _x || !(alive _x)} count thisList) == count thisList",
        format ["this setFormation '%1'; this setBehaviour '%2'; deleteWaypoint [group this, currentWaypoint (group this)];", formation _group, behaviour _leader]
    ];

    _group setBehaviour "COMBAT";
    _group setFormDir (_leader getDir _building);

    // the leader waits outside when there are men enough to do without
    if (count units _group <= 2) then { _leader = objNull };

    while { _places isNotEqualTo [] } do {
        private _searchers = ((units _group) - [_leader]) select { alive _x };
        if (_searchers isEqualTo []) exitWith {};
        {
            if (_places isEqualTo []) exitWith {};
            if (unitReady _x) then {
                _x commandMove (_places deleteAt 0);
                sleep 2;
            };
        } forEach _searchers;
        sleep 0.25;
    };
    _group lockWP false;
};
nil
