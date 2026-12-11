//#define DEBUG_MODE_FULL
#include "\x\alive\addons\fnc_strategic\script_component.hpp"
SCRIPT(copyClusters);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_copyClusters
Description:
Duplicate an array of clusters

Parameters:
Array - Array of clusters
Number - (optional) size filter: keep clusters at least this size, or at most minus it when negative; 0 keeps all
Number - (optional) priority filter: keep clusters of at least this priority
Boolean - (optional) measure the size filter in buildings (the cluster's node count) instead of its radius in metres

Returns:
Array - array of duplicated clusters

Examples:
(begin example)
_clusters = [_clusters] call ALIVE_fnc_copyClusters;
(end)

See Also:

Author:
Wolffy
ARJay
Jman
Peer Reviewed:
nil
---------------------------------------------------------------------------- */


private ["_clustersCopy","_priority","_size","_nodes","_newNodes","_cluster"];

params [
    ["_clusters", [], [[]]],
    ["_sizeFilter", 0, [0]],
    ["_priorityFilter", 0, [0]],
    ["_byBuildings", false, [false]]
];

_clustersCopy = [];

{
    _priority = [_x,"priority"] call ALIVE_fnc_hashGet;
    // Read through the cluster accessor, not raw hashGet. A cluster whose nodes were
    // replaced (consolidateClusters merge) has had center/size invalidated to []/0 and
    // only recomputes when asked through ALIVE_fnc_cluster. A raw read copies the
    // invalidated values straight into the copy, which is how ALIVE_clustersCivPower
    // ended up holding clusters with center [] (upstream #812).
    _size = [_x,"size"] call ALIVE_fnc_cluster;
    // Objective size by Buildings (#1267): the filter counts the cluster's buildings instead of its radius, so a packed
    // site isn't "small" and three buildings spread over a wide area aren't "large". The copy keeps its real radius
    private _measure = if (_byBuildings) then { count ([_x,"nodes",[]] call ALIVE_fnc_hashGet) } else { _size };
    // If (greater than size filter OR less than inverse size filter) AND greater than priority filter
    if (
        (
            ((_sizeFilter >= 0) && (_measure >= _sizeFilter)) || ((_sizeFilter < 0) && (_measure <= -1 * _sizeFilter))
        ) &&
        (_priority >= _priorityFilter)
    ) then {
        _nodes = [_x,"nodes"] call ALIVE_fnc_hashGet;

        _cluster = [nil,"create"] call ALIVE_fnc_cluster;
        [_cluster, [
            ["nodes", +_nodes],
            ["clusterID", [_x,"clusterID"] call ALIVE_fnc_hashGet],
            ["center", [_x,"center"] call ALIVE_fnc_cluster],
            ["size", _size],
            ["type", [_x,"type"] call ALIVE_fnc_hashGet],
            ["priority", _priority],
            ["debugColor", [_x,"debugColor"] call ALIVE_fnc_hashGet]
        ]] call ALIVE_fnc_hashSetMany;

        _clustersCopy pushback _cluster;
    };
} forEach _clusters;

_clustersCopy
