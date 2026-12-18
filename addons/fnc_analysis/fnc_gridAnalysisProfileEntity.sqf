#include "\x\alive\addons\fnc_analysis\script_component.hpp"
SCRIPT(gridAnalysisProfileEntity);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_gridAnalysisProfileEntity

Description:
Perform analysis of profile positions on passed grid

Parameters:
None

Returns:
...

Examples:
(begin example)
// add profile units to sector data
_result = [_grid] call ALIVE_fnc_gridAnalysisProfileEntity;
(end)

See Also:


Author:
ARJay
Jman
---------------------------------------------------------------------------- */

private ["_grid","_err","_profilesBySide","_sectors","_updatedSectors","_sideProfiles","_side","_profiles",
"_profile","_profileID","_profileType","_profileActive","_leader","_position","_sector","_sectorData","_sideProfile"];

_grid = _this select 0;


// reset existing analysis data

//["RESET SECTORS"] call ALIVE_fnc_dump;
//[true] call ALIVE_fnc_timer;

_sectors = [_grid, "sectors"] call ALIVE_fnc_sectorGrid;
_updatedSectors = [];

{
    _sector = _x;

    _sectorData = [_sector, "data", ["",[],[],nil]] call ALIVE_fnc_HashGet;

    if("entitiesBySide" in (_sectorData select 1)) then {
        _sideProfiles = [_sectorData, "entitiesBySide"] call ALIVE_fnc_hashGet;
        [_sideProfiles, "EAST", []] call ALIVE_fnc_hashSet;
        [_sideProfiles, "WEST", []] call ALIVE_fnc_hashSet;
        [_sideProfiles, "CIV", []] call ALIVE_fnc_hashSet;
        [_sideProfiles, "GUER", []] call ALIVE_fnc_hashSet;

        [_sector, "data", ["entitiesBySide",_sideProfiles]] call ALIVE_fnc_sector;
    };

} forEach _sectors;

//[] call ALIVE_fnc_timer;

// run analysis on all profiles

//["ANALYSE PROFILES"] call ALIVE_fnc_dump;
//[true] call ALIVE_fnc_timer;

_profiles = [ALIVE_profileHandler, "profiles"] call ALIVE_fnc_hashGet;

{
    _profile = _x;

    // active, position, side, ID, type and leader, copied out in one go: a group wiped out while this runs is an empty
    // list, or one part way through being emptied, and is left out
    private _values = (_profile select 2) select [0, 11];
    _profileID = _values param [4, 0];
    _profileType = _values param [5, 0];
    _profileActive = _values param [1, 0];
    _side = _values param [3, 0];

    if (_profileType isEqualTo "entity" && {_profileID isEqualType ""} && {_side isEqualType ""} && {_profileActive isEqualType true}
        && {if (_profileActive) then { (_values param [10, 0]) isEqualType objNull } else { (_values param [2, 0]) isEqualTypeParams [0,0,0] }}) then {

        if(_profileActive) then {
            _leader = _values select 10;
            _position = getPosATL _leader;
        } else {
            _position = _values select 2;
        };

        _sector = [_grid, "positionToSector", _position] call ALIVE_fnc_sectorGrid;
        _sectorData = [_sector, "data", ["",[],[],nil]] call ALIVE_fnc_HashGet;
        //_sectorData = _sector select 2 select 0; //[_sector, "data"] call ALIVE_fnc_sector;

        //_sectorData call ALIVE_fnc_inspectHash;

        if (count (_sectorData select 1) > 0) then {
            if("entitiesBySide" in (_sectorData select 1)) then {
                _sideProfiles = [_sectorData, "entitiesBySide"] call ALIVE_fnc_hashGet;
                _sideProfile = [_sideProfiles, _side] call ALIVE_fnc_hashGet;
            }else{
                _sideProfiles = [] call ALIVE_fnc_hashCreate;
                [_sideProfiles, "EAST", []] call ALIVE_fnc_hashSet;
                [_sideProfiles, "WEST", []] call ALIVE_fnc_hashSet;
                [_sideProfiles, "CIV", []] call ALIVE_fnc_hashSet;
                [_sideProfiles, "GUER", []] call ALIVE_fnc_hashSet;

                [_sector, "data", ["entitiesBySide",_sideProfiles]] call ALIVE_fnc_sector;

                _sideProfile = [_sideProfiles, _side] call ALIVE_fnc_hashGet;
            };

            _sideProfile pushback [_profileID,_position];

            // store the result of the analysis on the sector instance
            [_sector, "data", ["entitiesBySide",_sideProfiles]] call ALIVE_fnc_sector;

            if!(_sector in _updatedSectors) then {
                _updatedSectors pushback _sector;
            };
        };
    };

} forEach (_profiles select 2);

//[] call ALIVE_fnc_timer;

_updatedSectors
