/* ----------------------------------------------------------------------------
Function: ALiVE_fnc_GetNearestAirportID

Description:
    Finds the airport nearest to a position. An airport of the terrain counts only if its
    landing point is on the map and isn't the map template's own: many terrains without an
    airfield give [0,0] or [1024,1024].

Parameters:
    Array - Position

Returns:
    Number - ID of the nearest airport, as landAt takes it, or -1 if there is none.

Attributes:
    N/A

Examples:
    N/A

See Also:

Author:
    ?
    Jman
---------------------------------------------------------------------------- */

private ["_Airports","_pos","_i","_Primary","_Secondary","_ILS"];

_pos = _this select 0;

_Primary = getArray(configFile >> "cfgWorlds" >> WorldName >> "ilsPosition");
_Secondary = (configFile >> "cfgWorlds" >> WorldName >> "SecondaryAirports");
_Airports = [[_Primary,0]];

for "_i" from 0 to ((count _Secondary)-1) do {
    _ILS = getArray(((configFile >> "cfgWorlds" >> WorldName >> "SecondaryAirports") select _i) >> "ilsPosition");
    _Airports pushback [_ILS,_i+1];
};

// Only airports that are really there: planes sent to one at [0,0] flew to the corner of the map. One left at [1024,1024]
// with no taxi route is an unused leftover of the map template. The others keep their IDs.
_Airports = _Airports select {
    _x params ["_p", "_id"];
    private _cfg = configFile >> "cfgWorlds" >> worldName;
    if (_id > 0) then { _cfg = (_cfg >> "SecondaryAirports") select (_id - 1) };
    count _p >= 2 && {(_p select 0) isEqualType 0} && {(_p select 1) isEqualType 0}
        && {(_p select 0) > 0} && {(_p select 1) > 0} && {(_p select 0) < worldSize} && {(_p select 1) < worldSize}
        && {!((abs ((_p select 0) - 1024)) <= 2 && {(abs ((_p select 1) - 1024)) <= 2}
            && {(getArray (_cfg >> "ilsTaxiIn")) isEqualTo []} && {(getArray (_cfg >> "ilsTaxiOff")) isEqualTo []})}
};

// Find all dynamic airports (IDs will be 100, 101 etc.)
if (isNil "ALiVE_Carriers") then {

		ALiVE_Carriers = (allAirports select 1);
		{
			_Airports pushback [position _x, 100 + _foreachIndex];
		} foreach ALiVE_Carriers;
} else {
		{
			_Airports pushback [position _x, 100 + _foreachIndex];
		} foreach ALiVE_Carriers;
};

if (_Airports isEqualTo []) exitWith { -1 };

_Airports = [_Airports,[],{_pos distance (_x select 0)},"ASCEND"] call ALiVE_fnc_SortBy;
_Airports select 0 select 1;
