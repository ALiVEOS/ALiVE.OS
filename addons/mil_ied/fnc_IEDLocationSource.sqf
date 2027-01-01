#include "\x\alive\addons\mil_ied\script_component.hpp"
SCRIPT(IEDLocationSource);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_IEDLocationSource

Description:
Return the population centres this module should consider placing IEDs around,
as [position, size, label] tuples.

Three sources are tried in order, cheapest first, and the first one that yields
anything wins:

  1. The settlement clusters ALiVE already ships pre-built for the terrain.
     Every other consumer of this data reads them; only this module used to
     rebuild them at mission start. Rebuilding took eighty five seconds of a
     two minute startup on a dense terrain, against a fraction of a second to
     read the file, and on any mission that also runs civilian placement the
     file is in memory already and the cost is nothing at all.

  2. Building up the clusters at runtime, exactly as this module did before.
     Kept for terrains ALiVE has never indexed, where there is nothing to read.

  3. The engine's own named locations, unchanged. Last because it is what the
     module used before, and what it was moved away from: on a terrain whose
     author never tagged the towns, it finds almost nothing.

The villages of Custom Civilian Objectives are added to whichever source
answered (#1390): none of the three knows about them. One inside a settlement
that is already in the list is left out.

Whichever source answers, the result is the same shape, so nothing downstream
of the caller can tell the difference.

Parameters:
    0: ARRAY  - map centre, for the engine location search
    1: NUMBER - map radius, for the engine location search
    2: BOOL   - debug

Returns:
    ARRAY - [[position, size, label], ...]

Examples:
(begin example)
private _locations = [_center, _radius, _debug] call ALIVE_fnc_IEDLocationSource;
(end)

See Also:
- <ALIVE_fnc_IED>

Author:
Jman

Peer Reviewed:
nil
---------------------------------------------------------------------------- */

params [
    ["_center", [0,0,0], [[]]],
    ["_radius", 0, [0]],
    ["_debug", false, [false]]
];

private _locations = [];
private _source = "none";

// Build the tuples the rest of the module expects. Centre and size are read
// through the cluster accessor rather than straight out of the hash, and that
// matters more than it looks: a cluster is stored with its centre and size
// deliberately blanked, and the accessor is what works them out from the
// buildings on first read. Reading the raw values instead would hand back the
// blanks as though they were real, and on a few terrains whose entire
// settlement list is a single cluster stored that way, the module would place
// no IEDs at all and report success while doing it.
private _fnc_toTuples = {
    params ["_clusters"];

    private _out = [];

    {
        private _pos = [_x, "center"] call ALIVE_fnc_cluster;

        if (count _pos > 1) then {
            private _size = [_x, "size"] call ALIVE_fnc_cluster;
            if (_size < 250) then { _size = 250 };

            private _nearLoc = (nearestLocations [_pos, ["NameCityCapital","NameCity","NameVillage","Strategic"], 200]) select 0;
            private _label = if (!isNil "_nearLoc" && {!(_nearLoc isEqualTo locationNull)}) then {
                text _nearLoc
            } else {
                format ["Area_%1", mapGridPosition _pos]
            };

            _out pushBack [_pos, _size, _label];
        };
    } forEach _clusters;

    _out
};

// ---------------------------------------------------------------------------
// 1. The settlement clusters that ship with the terrain.
// ---------------------------------------------------------------------------
// Load the shared terrain index atomically, as the placement modules do.
private _worldName = toLower worldName;
private _clusterFile = format ["x\alive\addons\civ_placement\clusters\clusters.%1_civ.sqf", _worldName];

// Keep the load guard, index compilation and completion flag in one unscheduled call.
[{
    if (isNil "ALIVE_clustersCiv" && isNil "ALIVE_loadedCIVClusters") then {
        if (_debug) then {
            ["ALIVE IED - no other module has loaded the terrain's clusters, loading them here"] call ALiVE_fnc_dump;
        };
        ALIVE_loadedCIVClusters = false;
        call compile preprocessFileLineNumbers _clusterFile;
        ALIVE_loadedCIVClusters = true;
    };
}] call CBA_fnc_directCall;

waitUntil {!(isNil "ALIVE_loadedCIVClusters") && {ALIVE_loadedCIVClusters}};

if (!isNil "ALIVE_clustersCivSettlement") then {
    private _baked = (ALIVE_clustersCivSettlement select 2) select {!isNil "_x" && {_x isEqualType []}};
    _locations = [_baked] call _fnc_toTuples;
    if (count _locations > 0) then { _source = "shipped clusters" };
};

// ---------------------------------------------------------------------------
// 2. Build them here, as this module used to.
// ---------------------------------------------------------------------------
// Only reached when the terrain has nothing to read. The index guard is here
// because without it the loader quietly compiles a file that isn't there and
// carries on with an empty answer.
if (count _locations == 0) then {
    call ALiVE_fnc_staticDataHandler;

    private _indexFile = format ["x\alive\addons\fnc_strategic\indexes\objects.%1.sqf", _worldName];
    private _haveIndex = [_indexFile] call ALiVE_fnc_fileExists;

    // An index made for another version of the map isn't read here: each of its buildings would be searched for across
    // the whole map (ALIVE_fnc_cluster "findNode" sets this while the clusters above load)
    if (_haveIndex && {isNil "ALiVE_indexOutdated"} && {!isNil "ALIVE_civilianSettlementBuildingTypes"} && {count ALIVE_civilianSettlementBuildingTypes > 0}) then {
        if (_debug) then {
            ["ALIVE IED - nothing pre-built for this terrain, working the settlements out here instead"] call ALiVE_fnc_dump;
        };

        private _clusters = [ALIVE_civilianSettlementBuildingTypes] call ALIVE_fnc_findTargets;
        _clusters = [_clusters] call ALIVE_fnc_consolidateClusters;

        _locations = [_clusters] call _fnc_toTuples;
        if (count _locations > 0) then { _source = "built here" };
    };
};

// ---------------------------------------------------------------------------
// 3. Whatever the terrain author tagged.
// ---------------------------------------------------------------------------
// The original source, kept as the last resort. On a terrain where the towns
// were never tagged this finds a handful of entries for a whole map, which is
// the reason the module stopped relying on it.
if (count _locations == 0) then {
    if (_debug) then {
        ["ALIVE IED - falling back to the terrain's own named locations"] call ALiVE_fnc_dump;
    };

    private _engineLocs = nearestLocations [_center, ["NameCityCapital","NameCity","NameVillage","Strategic"], _radius];

    _locations = _engineLocs apply {
        private _pos = position _x;
        private _size = (size _x) select 0;
        if (_size < 250) then { _size = 250 };
        [_pos, _size, text _x]
    };

    if (count _locations > 0) then { _source = "terrain named locations" };
};

// ---------------------------------------------------------------------------
// The mission maker's own villages (#1390)
// ---------------------------------------------------------------------------
// Read from the modules themselves, not from the clusters they make: those may not be there yet at this point.
private _custom = 0;
{
    private _pos = getPosATL _x;
    _pos set [2, 0];
    // inside a town that is already there: that town's IEDs cover it
    if ((_locations findIf { ((_x select 0) distance2D _pos) < (_x select 1) }) == -1) then {
        private _size = [_x, "objectiveSize"] call ALIVE_fnc_CPC;
        if (_size isEqualType "") then { _size = parseNumber _size };
        private _nearLoc = (nearestLocations [_pos, ["NameCityCapital","NameCity","NameVillage","Strategic"], 200]) param [0, locationNull];
        private _label = text _nearLoc;
        // the save keeps one record per label, so a town's name is not used twice
        if (_label == "" || {(_locations findIf { (_x select 2) == _label }) > -1}) then { _label = format ["Area_%1", mapGridPosition _pos] };
        _locations pushBack [_pos, _size max 250, _label];
        _custom = _custom + 1;
    };
} forEach (allMissionObjects "ALiVE_civ_placement_custom");
if (_custom > 0) then {
    ["ALIVE IED - custom civilian objectives added: %1", _custom] call ALiVE_fnc_dump;
};

["ALIVE IED - population centres from %1: %2", _source, count _locations] call ALiVE_fnc_dump;

_locations
