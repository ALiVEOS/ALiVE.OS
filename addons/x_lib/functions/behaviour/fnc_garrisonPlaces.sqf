#include "\x\alive\addons\x_lib\script_component.hpp"
SCRIPT(garrisonPlaces);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_garrisonPlaces
Description:
Which of a building's own positions a garrison may be put on.

Bare roofs are left out: a man there has no cover and walks off the edge when
he's called away. A tower takes one man, and more only where it has the room: 3 m
apart on one level, or another level with a roof and walls. Positions the
mission's own list names are always kept.

Kept on the building once worked out.

Parameters:
Object - Building
Array - Indices the mission's own list names for this class (optional)
Number - Seconds to spend on a model not worked out yet, or -1 to finish it now
    (default -1). Raised places not checked yet are left out for now.

Returns:
Array - Indices into (_building buildingPos -1). In a tower, best first

Examples:
(begin example)
_places = [_building] call ALIVE_fnc_garrisonPlaces;
(end)

See Also:
- <ALIVE_fnc_isBareRoof>

Author:
Jman
---------------------------------------------------------------------------- */

params [["_building", objNull, [objNull]], ["_named", [], [[]]], ["_limit", -1, [0]]];

private _known = _building getVariable ["ALiVE_garrisonPlaces", []];
if (_known isNotEqualTo [] && {(_known select 0) isEqualTo _named}) exitWith { +(_known select 1) };

private _all = _building buildingPos -1;
private _places = (_named arrayIntersect _named) select { _x isEqualType 0 && {_x >= 0} && {_x < count _all} && {(_all select _x) isNotEqualTo [0,0,0]} };

private _bare = [_building, _limit] call ALIVE_fnc_bareRoofPositions;
private _others = [];
{ if (_x isNotEqualTo [0,0,0] && {!(_forEachIndex in _bare)} && {!(_forEachIndex in _places)}) then { _others pushBack _forEachIndex } } forEach _all;

if ([_building] call ALIVE_fnc_isTower) then {
    // Heights in the model's own space: above the ground they change with the slope it stands on
    private _heights = _all apply { round (((_building worldToModel _x) select 2) * 10) / 10 };

    // Men sent off the upper floors of the military control tower walk off its edges on the way down
    if ("mil_controltower" in toLower typeOf _building && {_all isNotEqualTo []}) then {
        private _foot = selectMin _heights;
        _others = _others select { (_heights select _x) - _foot < 6 };
    };

    // The curated positions first, in the order written, then the highest
    private _curated = [ALIVE_garrisonPositions, typeOf _building, []] call ALiVE_fnc_hashGet;
    if (isNil "_curated" || {!(_curated isEqualType [])}) then { _curated = [] };
    private _order = (_curated arrayIntersect _curated) select { _x in _others };
    private _rest = (_others - _order) apply { [-(_heights select _x), _x] };
    _rest sort true;
    _order append (_rest apply { _x select 1 });

    // A roof over it and walls close by on at least two sides
    private _fnc_covered = {
        params ["_feet"];
        private _eye = _feet vectorAdd [0, 0, 1.7];
        ((lineIntersectsSurfaces [_eye, _eye vectorAdd [0, 0, 6], objNull, objNull, true, 4]) findIf { !((_x select 2) isKindOf "CAManBase") }) > -1 && {
            ({
                private _from = _feet vectorAdd [0, 0, 0.9];
                ((lineIntersectsSurfaces [_from, _from vectorAdd [1.5 * sin _x, 1.5 * cos _x, 0], objNull, objNull, true, 4]) findIf { !((_x select 2) isKindOf "CAManBase") }) > -1
            } count [0, 45, 90, 135, 180, 225, 270, 315]) >= 2
        }
    };
    {
        private _p = _all select _x;
        private _height = _heights select _x;
        private _near = _places select { abs ((_heights select _x) - _height) < 1.5 };
        if (_places isEqualTo [] || {
            if (_near isEqualTo []) then { [AGLToASL _p] call _fnc_covered } else { (_near findIf { ((_all select _x) distance2D _p) < 3 }) < 0 }
        }) then { _places pushBack _x };
    } forEach _order;
} else {
    _places append _others;
};

if (([_building, 0] call ALIVE_fnc_bareRoofModel) select 0) then { _building setVariable ["ALiVE_garrisonPlaces", [+_named, +_places]] };
_places
