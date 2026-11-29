#include "\x\alive\addons\x_lib\script_component.hpp"
SCRIPT(configGetFactionArtilleryVehicles);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_configGetFactionArtilleryVehicles

Description:
List every public artillery vehicle class a faction owns. Some factions have
artillery vehicles but define no artillery groups at all (e.g. RHS MSV's 2S3),
so group-based pulls can never field them - this scan is the basis for
composing batteries directly from vehicles. Results are cached per faction
for the mission's lifetime (the CfgVehicles walk is expensive).

Parameters:
String - faction classname

Returns:
Array of vehicle classnames (may be empty)

Examples:
(begin example)
_classes = "rhs_faction_msv" call ALIVE_fnc_configGetFactionArtilleryVehicles;
(end)

Author:
Jman
---------------------------------------------------------------------------- */

private _faction = _this;

// A native hashmap, not an ALiVE hash: an ALiVE hash adds a key and its value in two steps, and a scheduled
// script suspended between them let the next class read its neighbour's answer (SOG mortars typed "",
// machine guns counted as artillery). A hashmap sets both at once.
if (isNil "ALIVE_factionArtilleryVehicleCache" || {!(ALIVE_factionArtilleryVehicleCache isEqualType createHashMap)}) then { ALIVE_factionArtilleryVehicleCache = createHashMap };

private _cached = ALIVE_factionArtilleryVehicleCache get _faction;
if (!isNil "_cached") exitWith { +_cached };

private _result = [];
private _condition = format ["toLower getText (_x >> 'faction') == '%1' && {getNumber (_x >> 'scope') == 2}", toLower _faction];
{
    private _class = configName _x;
    if ([_class] call ALIVE_fnc_isArtillery) then {
        _result pushBack _class;
    };
} forEach (_condition configClasses (configFile >> "CfgVehicles"));

ALIVE_factionArtilleryVehicleCache set [_faction, +_result];

_result
