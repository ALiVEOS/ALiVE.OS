#include "\x\alive\addons\sys_profile\script_component.hpp"
SCRIPT(getNearProfiles);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_getNearProfiles

Description:
Returns an array of profiles within the passed radius

Parameters:
Array - position center of search
Scalar - radius of search
Array - category selector
Boolean - use 2D distance for precise filtering
Boolean - precisely filter candidates by distance, or return grid-sector matches

Returns:
Array of profiles

Examples:
(begin example)
// get profiles within the radius
_profiles = [getPos player, 500, ["WEST","vehicle","Car"]] call ALIVE_fnc_getNearProfiles;
(end)

See Also:

Author:
ARJay
Jman
---------------------------------------------------------------------------- */

params [
    "_position",
    "_radius",
    ["_categorySelector", []],
    ["_filter2D", false],
    ["_preciseDistance", true]
];

// a mission with no Virtual AI module has no profiles to find (objective checks still ask)
if (isNil "ALiVE_profileSystem") exitWith { [] };

private _spacialGrid = [ALiVE_profileSystem,"spacialGridProfiles"] call ALiVE_fnc_hashGet;
private _near = _spacialGrid call ["findInRange", [_position,_radius,_filter2D,true,_preciseDistance]];

if (_categorySelector isEqualTo []) then {
    _near select {(_x select 2) isNotEqualTo [] && {(_x select 2 select 5) == "entity"}};
} else {
    _categorySelector params [
        ["_categorySide", "all"],
        ["_categoryType", "all"],
        ["_categoryObjectType", "none"],
        ["_customFilter", {}]
    ];

    private _hasSideFilter = !(_categorySide isEqualTo "all");
    private _hasTypeFilter = _categoryType != "all";
    private _hasObjectTypeFilter = !(_categoryObjectType isEqualTo "none");
    private _hasCustomFilter = !(_customFilter isEqualTo {});

    if (
        !_hasSideFilter
        && {!_hasTypeFilter}
        && {!_hasObjectTypeFilter}
        && {!_hasCustomFilter}
    ) exitWith {
        _near
    };

    private _filtered = _near;

    if (_hasSideFilter || {_hasTypeFilter} || {_hasObjectTypeFilter}) then {
        // (_x select 2) is [] for a profile destroyed since findInRange returned it (#1071), and slot 2 no
        // longer holds a position for one caught partway through "destroy" (its keys go one at a time).
        // The side and type slots shift the same way, and comparing a list there with == throws.
        _filtered = _near select {
            // copy the slots out first: a destroy can empty the entry between this check and the compares below
            ((_x select 2) select [0, 7]) params ["", "", ["_ePos", 0], ["_eSide", 0], "", ["_eType", 0], ["_eObjType", ""]];
            if !(_ePos isEqualTypeParams [0,0,0] && {_eSide isEqualType ""} && {_eType isEqualType ""}) then {false} else {
                private _sideMatches = if (!_hasSideFilter) then {
                    true
                } else {
                    if (_categorySide isEqualType []) then {
                        _eSide in _categorySide
                    } else {
                        _eSide == _categorySide
                    }
                };

                private _typeMatches = !_hasTypeFilter || {_eType == _categoryType};

                private _objectTypeMatches = if (!_hasObjectTypeFilter) then {
                    true
                } else {
                    if (_categoryObjectType isEqualType []) then {
                        _eObjType in _categoryObjectType
                    } else {
                        _eObjType == _categoryObjectType
                    }
                };

                _sideMatches && {_typeMatches} && {_objectTypeMatches}
            }
        };
    };

    if (_hasCustomFilter) then {
        _filtered select _customFilter
    } else {
        _filtered
    };
};
