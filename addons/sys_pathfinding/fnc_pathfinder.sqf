#include "\x\alive\addons\sys_pathfinding\script_component.hpp"

#define MAINCLASS alive_fnc_pathfinder

params [
    ["_logic", nil],
    ["_operation", ""],
    ["_args", objNull]
];

private "_result";

PROFILE_SCOPE(PFOPERATION, ("ALiVE pathfinder: " + _operation))

switch (_operation) do {

    case "create": {
        private _pathfindingSizeRaw = [ALIVE_profileSystem,"pathfindingSize"] call ALIVE_fnc_profileSystem;

        // Grid size accepts a positive [sector, subsector] pair, a stringified pair,
        // or an auto/high/med/low token. Auto uses medium resolution.
        // Select the first world-size tier covering the map, capped at the largest tier.
        private _resolvePathfindingSize = {
            params ["_raw"];
            // Invalid explicit arrays fall back to automatic sizing.
            private _validPair = {
                params ["_p"];
                (_p isEqualType []) && {count _p == 2}
                    && {(_p select 0) isEqualType 0} && {(_p select 0) > 0}
                    && {(_p select 1) isEqualType 0} && {(_p select 1) > 0}
            };
            if ([_raw] call _validPair) exitWith { _raw };        // explicit pair
            if (_raw isEqualType "" && {_raw != ""} && {(_raw select [0,1]) == "["}) exitWith {
                private _parsed = parseSimpleArray _raw;          // stringified manual pair "[x,y]"
                if ([_parsed] call _validPair) exitWith { _parsed };
                [250,50]                                          // malformed -> safe 10km-Med
            };
            private _q = if (_raw isEqualType "") then { toLower _raw } else { "auto" };
            private _qIdx = switch (_q) do {
                case "high": { 0 };
                case "low":  { 2 };
                default      { 1 };                               // "auto" / "med" / unknown -> balanced
            };
            private _tiers = [
                [10000, [[200,40],[250,50],[300,60]]],
                [20000, [[400,50],[480,60],[600,75]]],
                [30000, [[640,80],[720,90],[800,100]]],
                [40000, [[800,100],[1000,125],[1200,150]]]
            ];
            // First tier whose extent covers worldSize (round UP). findIf returns
            // -1 when the map is bigger than every tier (>40km) - fall back to the
            // LARGEST tier (last row), never the smallest.
            private _tierIdx = _tiers findIf { worldSize <= (_x select 0) };
            if (_tierIdx < 0) then { _tierIdx = (count _tiers) - 1; };
            ((_tiers select _tierIdx) select 1) select _qIdx
        };
        private _pathfindingSize = [_pathfindingSizeRaw] call _resolvePathfindingSize;

        private _sectorSize = _pathfindingSize select 0;
        private _subSectorSize = _pathfindingSize select 1;
        ["Pathfinding: grid size resolved to %1 (configured: %2, worldSize %3)", _pathfindingSize, _pathfindingSizeRaw, worldSize] call Alive_fnc_Dump;
        // Cache the map's sea level once (getTerrainInfo select 4) for the water
        // tests in grid classification + the A* coast checks. Heightmap-based water
        // detection is reliable at grid-create time; surfaceIsWater only sees inland
        // pond OBJECTS once they're loaded within view distance, so it silently
        // misses distant ponds during the one-time grid classification.
        ALiVE_pathfinding_seaLevel = (getTerrainInfo select 4);
        // Deep-water margin (metres below sea level) past which terrain counts as real
        // sea for the goal-snap + the A* deep-water traverse checks - anything shallower is walkable
        // beach/surf and must NOT be treated as water. isNil-guarded so a console
        // override (e.g. ALiVE_pathfinding_waterMargin = 0.5) survives a mission restart.
        if (isNil "ALiVE_pathfinding_waterMargin") then { ALiVE_pathfinding_waterMargin = 1.0 };
        // How much dearer an airfield-surface cell is to cross, for ground procedures.
        // A soft cost, not a hard block: grid cells are tens of metres, and a hard
        // wall could sever a field that sits across a narrow neck (Stratis Air Station
        // does exactly that) and starve the frontier into a dead route. Six is enough
        // to bend a route around a runway when any way around exists, and to fall back
        // to crossing when none does. isNil-guarded so a console override survives a
        // mission restart. Set to 1 to disable the penalty entirely.
        if (isNil "ALiVE_pathfinding_airsideWeight") then { ALiVE_pathfinding_airsideWeight = 6 };
        // Pathfinder state is an opaque HashMap handle passed to this dispatcher.
        // "terrainGrid" is added once the grid is built, below; until then route requests wait in the queue.
        _logic = createHashMapFromArray [
            ["pathfindingProcedures", createHashMap],
            ["currentJobData", []],
            ["pathJobs", []],
            ["pathDebugMarkers", []],
            ["pathDrawMarkers", []]
        ];

        [_logic,"addPathfindingProcedure", ["default",["Man", [true, true, true, true, false], [0.7, 30], [-0.1, 0.6, -0.1, -0.1]]]] call MAINCLASS;
        [_logic,"addPathfindingProcedure", ["default",["LandRoad", [true, false, true, false, false], [0.5, 2], [-0.5, 0, -0.1, 0.75]]]] call MAINCLASS;
        [_logic,"addPathfindingProcedure", ["default",["LandOffRoad", [true, false, true, false, false], [0.5, 2], [-0.5, 0, 0.1, 0.75]]]] call MAINCLASS;
        [_logic,"addPathfindingProcedure", ["default",["Naval", [false, false, false, true, false], [0, 0], [0, 0, 0, 0]]]] call MAINCLASS;
        [_logic,"addPathfindingProcedure", ["default",["Heli", [true, true, true, true, true], [0, 0], [0, 0, -0.1, 0]]]] call MAINCLASS;
        [_logic,"addPathfindingProcedure", ["default",["Plane", [true, true, true, true, true], [0, 0], [0, 0, 0, 0]]]] call MAINCLASS;

        addMissionEventHandler ["EachFrame", {
            [ALiVE_pathfinder,"onFrame"] call ALiVE_fnc_pathfinder;
        }];

        // The route grid is built in the background, so the Profile System and everything after it go on
        // starting up. On a large map the first look over the terrain kept them waiting 20 s or more. Routes
        // asked for meanwhile wait in the queue and are worked out, the same as before, once the grid is ready.
        [_logic, _pathfindingSize] spawn {
            params ["_logic", "_pathfindingSize"];
            private _start = diag_tickTime;
            private _terrainGrid = [nil,"create", _pathfindingSize] call ALiVE_fnc_pathfindingGrid;
            isNil {
                _logic set ["terrainGrid", _terrainGrid];
                if (count (_logic get "pathJobs") > 0) then {
                    [_logic,"loadCurrentJobData"] call ALiVE_fnc_pathfinder;
                };
                // the grid overlay asked for (Eden setting or admin menu) before the grid was there
                if (missionNamespace getVariable ["ALiVE_pathfinding_drawGrid", false]) then {
                    [_terrainGrid, "enableDebugMarkers", [true]] call ALiVE_fnc_pathfindingGrid;
                };
            };
            private _firstWait = _logic getOrDefault ["firstWaitStart", diag_tickTime];
            ["Pathfinding: route grid ready after %1 s; %2 routes were waiting for it, the first for %3 s", (diag_tickTime - _start) toFixed 1, count (_logic get "pathJobs"), (diag_tickTime - _firstWait) toFixed 1] call ALiVE_fnc_dump;
        };

        _result = _logic;

    };

    ////////// DEBUG-DRAW CONTROL //////////
    // Toggle the terrain-grid sector overlay on/off. Sets the global the Eden
    // param / admin menu read, and drives the grid's own enableDebugMarkers op
    // (which builds the coloured sector rectangles, or tears them down).
    //
    case "setDrawGrid": {
        private _enable = if (_args isEqualType true) then { _args } else { false };
        missionNamespace setVariable ["ALiVE_pathfinding_drawGrid", _enable, true];   // public, so every admin's menu shows the right toggle
        private _terrainGrid = _logic get "terrainGrid";
        if (!isNil "_terrainGrid") then {
            [_terrainGrid, "enableDebugMarkers", [_enable]] call ALiVE_fnc_pathfindingGrid;
        };
        _result = _enable;
    };

    // Toggle the computed-path overlay on/off. Off also clears any path markers
    // already drawn so the map doesn't keep stale routes.
    case "setDrawPaths": {
        private _enable = if (_args isEqualType true) then { _args } else { false };
        missionNamespace setVariable ["ALiVE_pathfinding_drawPaths", _enable, true];
        if (!_enable) then {
            private _pathMarkers = _logic get "pathDrawMarkers";
            { deleteMarker _x } forEach _pathMarkers;
            _logic set ["pathDrawMarkers", []];
        };
        _result = _enable;
    };

    // The admin menu's toggle, sent from the admin's own machine: the pathfinder only exists on the
    // server, so on a dedicated server the menu sends its choice here.
    case "adminSetDraw": {
        // A call sent from another machine counts as that machine's, whoever it names as the asker: an asker
        // owned by a different machine is refused, so nobody can send an admin's unit to pass as them.
        _args params [["_what", ""], ["_enable", false], ["_asker", objNull, [objNull]]];
        if (!isServer || {isNil "alive_pathfinder"} || {!(_enable isEqualType true)}) exitWith {};
        private _from = if (isRemoteExecuted) then { remoteExecutedOwner } else { clientOwner };
        private _allowed = _from > 0 && {isNull _asker || {owner _asker == _from}}
            && {_from == 2 || {admin _from > 0} || {!isNull _asker && {!isNull (getAssignedCuratorLogic _asker)}}};
        if (!_allowed) exitWith {
            ["Pathfinding: a map overlay change from client %1 (%2) was ignored: it isn't the host, an admin or a Zeus", _from, _asker] call ALiVE_fnc_dump;
        };
        ["Pathfinding: map overlay %1 turned %2 by client %3 (sent from another machine: %4)", _what, ["off","on"] select _enable, _from, isRemoteExecuted] call ALiVE_fnc_dump;
        switch (_what) do {
            case "grid":  { _result = [alive_pathfinder, "setDrawGrid", _enable] call ALiVE_fnc_pathfinder };
            case "paths": { _result = [alive_pathfinder, "setDrawPaths", _enable] call ALiVE_fnc_pathfinder };
        };
    };

    ////////// PROCEDURE FUNCTIONS //////////
    case "addPathfindingProcedure": {

        _args params [["_faction", "default"],"_procedure"];
        
        _procedure params [
            "_name",
            ["_capabilities", [true, true, true, true, true]],
            ["_limits", [0, 0]],
            ["_weights", [0, 0, 0, 0]]
        ];

        ////// FOR REFERENCE ///////
        // _capabilities params ["_canTraverseLand", "_canTraverseTrails", "_canTraverseRoads", "_canTraverseWater", "_canTraverseAir"];
        // _limits params ["_maxSlope", "_maxDensity"];
        // _weights params ["_roadWeight", "_waterWeight", "_heightWeight", "_densityWeight"];

        private _allProcedures = _logic get "pathfindingProcedures";
        private _factionProcedures = _allProcedures get _faction;
        if (isNil "_factionProcedures") then { _factionProcedures = createHashMap; };

        _factionProcedures set [_name, _procedure];
        _allProcedures set [_faction, _factionProcedures];

    };

    case "getPathfindingProcedure": {

        _args params [["_procedureName","LandRoad"],["_faction","default"]];

        private _allProcedures = _logic get "pathfindingProcedures";
        private _factionProcedures = _allProcedures get _faction;
        if (isNil "_factionProcedures") then { _factionProcedures = _allProcedures get "default"; };

        _result = _factionProcedures get _procedureName;
        // A faction that registered only some procedures of its own keeps the default ones for the
        // rest: a missing one came back nil, and the route job given it threw.
        if (isNil "_result") then {
            _result = (_allProcedures get "default") get _procedureName;
        };
    };

    ////////// SECTOR ANALYSIS //////////
    case "layer1SeaTravelCheck": {
        _args params [
            ["_startPos",[0,0,0],[[]],[2,3]],
            ["_endPos",[0,0,0],[[]],[2,3]],
            ["_maxIterations", 250, [0]],
            ["_procedure",["genericCanSwimButNoWater", [true, true, true, false, false], [0.7, 0], [-0.5, 0, 0, 0]],[[]],[4]]
        ];

        // before the route grid is ready, the straight-line check used with pathfinding off
        if (isNil {_logic get "terrainGrid"}) exitWith {
            _result = [_startPos,_endPos] call ALiVE_fnc_crossesSea;
        };

        private _terrainGrid = _logic get "terrainGrid";
        private _sectorSize = _terrainGrid get "sectorSize";
        private _waterEdgeCache = [_terrainGrid, _sectorSize] call ALiVE_fnc_pathfinderGetWaterEdgeCache;
        private _airsideActive =
            ALiVE_pathfinding_airsideWeight != 1
            && {!(((_procedure select 1) select 4))}
            && {!(ALiVE_airsideFields isEqualTo [])};
        private _airsideCanDiscount = _airsideActive && {ALiVE_pathfinding_airsideWeight < 1};
        private _startSector = [_terrainGrid,"positionToSector", _startPos] call ALiVE_fnc_pathfindingGrid;
        private _goalSector = [_terrainGrid,"positionToSector", _endPos] call ALiVE_fnc_pathfindingGrid;

        // Cost and predecessor maps use cell indices [x,y] as keys.
        private _cameFromMapLayer1 = createHashMap;
        private _costSoFarMapLayer1 = createHashMap;
        _costSoFarMapLayer1 set [_startSector select 0, 0];
        private _frontierLayer1 = [[0,_startSector,0]];
        private _layer1Complete = false;
        // An exhausted frontier indicates no land route. An iteration timeout is inconclusive.
        private _genuinelyBlocked = false;
        private _sectorIterations = 0;

        scopeName "Main";

        call {
            while {!_layer1Complete && _sectorIterations < _maxIterations} do {
                PROFILE_SCOPE(PFSEACHECK, "ALiVE pathfinder: sea-check expansion")
                _sectorIterations = _sectorIterations + 1;

                private _currentSector = [_frontierLayer1, _costSoFarMapLayer1] call ALiVE_fnc_pathfinderPriorityPullFresh;
                if (isNil "_currentSector") exitWith {
                    _genuinelyBlocked = true;
                    breakTo "Main";
                };
                _currentSector params ["_indxCS", "_posCS", "_centerPosCS", "_typeCS", "_modifiersCS"];
                private _currentCost = _costSoFarMapLayer1 get _indxCS;

                if ((_currentSector select 0) isequalto (_goalSector select 0)) exitwith {
                    _layer1Complete = true;
                    breakto "main";
                };
                {
                    private _neighSector = _x;

                    private _centerPos = _neighSector select 2;
                    private _moveCost = [_currentSector, _neighSector, _sectorSize] call ALiVE_fnc_pathfinderGetMovementCost;
                    private _knownCost = _costSoFarMapLayer1 get (_neighSector select 0);
                    private _baseCostCanImprove = isNil "_knownCost" || {_currentCost + _moveCost < _knownCost};
                    private _mustCheckTraversal = _neighSector isEqualTo _goalSector;
                    if (
                        _mustCheckTraversal
                        || {_airsideCanDiscount}
                        || {_baseCostCanImprove}
                    ) then {
                        // Only finalize candidates that survived the cheap base-cost filter.
                        // Mandatory goal/failure traversal checks still run without improvement.
                        if (_airsideActive && {_baseCostCanImprove || {_airsideCanDiscount}}) then {
                            // Classified cells need only the cached flag and current weight.
                            // Keep first-time classification in the helper.
                            if (count _neighSector > 5) then {
                                if (_neighSector select 5) then {
                                    _moveCost = _moveCost * ALiVE_pathfinding_airsideWeight;
                                };
                            } else {
                                _moveCost = [_neighSector, _sectorSize, _moveCost] call ALiVE_fnc_pathfinderGetFinalMovementCost;
                            };
                        };
                        private _newCostSoFar = _moveCost + _currentCost;
                        private _finalCostCanImprove = isNil "_knownCost" || {_newCostSoFar < _knownCost};
                        private _traversal = 0;
                        if (_mustCheckTraversal || {_finalCostCanImprove}) then {
                            _traversal = [_procedure, _neighSector, _currentSector, _sectorSize, _waterEdgeCache] call ALiVE_fnc_pathfinderCanTraverse;
                        };
                        if (_traversal > 0) then {
                            if (_finalCostCanImprove) then {
                                private _distanceToGoal = _centerPos distance (_goalSector select 2);
                                private _heuristicParams = [_neighSector,_currentSector,_procedure, _distanceToGoal,_sectorSize,_traversal == 2];
                                [_cameFromMapLayer1, _costSoFarMapLayer1, _frontierLayer1, _neighSector, _currentSector, _distanceToGoal, _heuristicParams, _moveCost, false, _newCostSoFar] call ALiVE_fnc_pathfinderSetNode;
                            };
                        };
                        // A rejected edge into the goal does not rule out other approaches.
                    };
                } foreach ([_terrainGrid, "getNeighborSectors", _indxCS] call Alive_fnc_pathfindingGrid);

                if (count _frontierLayer1 == 0) exitwith {_genuinelyBlocked = true; breakTo "Main";};
            };
        };

        // Budget exhaustion leaves reachability unknown and returns false.
        _result = _genuinelyBlocked;
    };

    ////////// WAY ROUND BY LAND //////////
    // How far it is by land from one place to another, over the coarse grid, in metres (#1375).
    // -1: no way by land within 15 km. -2: not known yet, ask again later.
    // One search per goal, outwards from it, gives the distance from everywhere at once, so it's kept per goal and
    // not per group. onFrame works it out a few cells at a time; the coarse grid has about 1700 cells at most.
    case "landDistance": {
        _args params ["_from","_to",["_onFoot",false]];

        _result = -2;
        if (isNil {_logic get "terrainGrid"}) exitWith {};

        private _key = [round ((_to select 0) / 10), round ((_to select 1) / 10), _onFoot];
        private "_field";
        isNil {
            private _fields = _logic getOrDefault ["landFields", createHashMap, true];
            _field = _fields get _key;
            if (isNil "_field") then {
                // the one asked for longest ago goes when there are many
                if (count _fields >= 200) then {
                    private _oldest = [];
                    { if ((_y get "done") && {_oldest isEqualTo [] || {(_y get "used") < (_oldest select 0)}}) then { _oldest = [_y get "used", _x] } } forEach _fields;
                    if (_oldest isNotEqualTo []) then { _fields deleteAt (_oldest select 1) };
                };
                _field = createHashMapFromArray [["goal", [_to select 0, _to select 1, 0]], ["onFoot", _onFoot], ["distances", createHashMap], ["next", createHashMap], ["frontier", []], ["started", false], ["done", false]];
                _fields set [_key, _field];
                (_logic getOrDefault ["landQueue", [], true]) pushBack _field;
            };
            _field set ["used", time];
        };
        if !(_field get "done") exitWith {};

        _result = -1;
        private _distances = _field get "distances";
        {
            _x params ["_index","_link"];
            private _d = _distances get _index;
            if (!isNil "_d" && {_result < 0 || {_d + _link < _result}}) then { _result = _d + _link };
        } forEach ([_logic,"landLinks",_from] call MAINCLASS);
    };

    // The points to go by on that way, [] when there is none or it isn't known yet. A route search for the whole way
    // gives up on a long way round and ends at the bank nearest the goal, so an order goes by these points: the
    // straight line from each to the next crosses no water, but for a bridge, and is 2 km at most.
    case "landWayPoints": {
        _args params ["_from","_to",["_onFoot",false]];

        _result = [];
        if (([_logic,"landDistance",_args] call MAINCLASS) < 0) exitWith {};
        private _field = (_logic get "landFields") get [round ((_to select 0) / 10), round ((_to select 1) / 10), _onFoot];
        private _distances = _field get "distances";
        private _next = _field get "next";
        private _terrainGrid = _logic get "terrainGrid";

        private _index = [];
        private _best = 1e10;
        {
            _x params ["_i","_link"];
            private _d = _distances get _i;
            if (!isNil "_d" && {_d + _link < _best}) then { _best = _d + _link; _index = _i };
        } forEach ([_logic,"landLinks",_from] call MAINCLASS);

        private _points = [];
        while {!isNil "_index" && {count _points < 200}} do {
            private _centre = ([_terrainGrid,"getSector", _index] call ALiVE_fnc_pathfindingGrid) select 2;
            _points pushBack [_centre select 0, _centre select 1, 0];
            _index = _next get _index;
        };
        _points pushBack [_to select 0, _to select 1, 0];

        private _anchor = [_from select 0, _from select 1, 0];
        for "_i" from 0 to (count _points - 2) do {
            private _after = _points select (_i + 1);
            if ((_anchor distance2D _after) > 2000 || {(([_anchor, _after] call ALiVE_fnc_pathfinderCheckCoastTravelForWater) select 1) > 30}) then {
                _anchor = _points select _i;
                _result pushBack _anchor;
            };
        };
    };

    // The cells a place is joined to by land: its own and those round it whose centre can be reached from it without
    // crossing water. The place itself counts, not its cell, as one cell can hold both sides of an inlet.
    case "landLinks": {
        private _pos = [_args select 0, _args select 1, 0];
        private _terrainGrid = _logic get "terrainGrid";
        private _sector = [_terrainGrid,"positionToSector", +_pos] call ALiVE_fnc_pathfindingGrid;
        _result = [];
        {
            if ((_x select 3) != "WATER") then {
                private _centre = [(_x select 2) select 0, (_x select 2) select 1, 0];
                if ((getTerrainHeightASL _centre) >= (ALiVE_pathfinding_seaLevel - ALiVE_pathfinding_waterMargin)
                    && {(([_pos, _centre] call ALiVE_fnc_pathfinderCheckCoastTravelForWater) select 1) <= 30}) then {
                    _result pushBack [_x select 0, _pos distance2D _centre, _x];
                };
            };
        } forEach ([_sector] + ([_terrainGrid,"getNeighborSectors", _sector select 0] call ALiVE_fnc_pathfindingGrid));
    };

    // one frame's share of the first search waiting
    case "stepLandDistance": {
        private _queue = _logic get "landQueue";
        private _field = _queue select 0;
        private _distances = _field get "distances";
        private _next = _field get "next";
        private _frontier = _field get "frontier";

        if !(_field get "started") exitWith {
            _field set ["started", true];
            {
                _x params ["_index","_link","_sector"];
                _distances set [_index, _link];
                [_frontier, _link, _sector, _link] call ALiVE_fnc_pathfinderPriorityAdd;
            } forEach ([_logic,"landLinks",_field get "goal"] call MAINCLASS);
        };

        private _terrainGrid = _logic get "terrainGrid";
        private _sectorSize = _terrainGrid get "sectorSize";
        private _waterEdgeCache = [_terrainGrid, _sectorSize] call ALiVE_fnc_pathfinderGetWaterEdgeCache;
        // as the "Man" and "LandOffRoad" routes go, but never through water
        private _procedure = [
            ["landVehicle", [true, false, true, false, false], [0.5, 2], [-0.5, 0, 0.1, 0.75]],
            ["landFoot", [true, true, true, false, false], [0.7, 30], [-0.1, 0.6, -0.1, -0.1]]
        ] select (_field get "onFoot");

        for "_i" from 1 to 4 do {
            private _current = [_frontier, _distances] call ALiVE_fnc_pathfinderPriorityPullFresh;
            if (isNil "_current") exitWith {
                _field set ["done", true];
                _field deleteAt "frontier";
                _queue deleteAt 0;
            };
            private _cost = _distances get (_current select 0);
            {
                if ((_x select 3) != "WATER") then {
                    private _new = _cost + ([_current, _x, _sectorSize] call ALiVE_fnc_pathfinderGetMovementCost);
                    private _known = _distances get (_x select 0);
                    // from there to here, as the search runs outwards from the goal
                    if (_new <= 15000 && {isNil "_known" || {_new < _known}}
                        && {([_procedure, _current, _x, _sectorSize, _waterEdgeCache] call ALiVE_fnc_pathfinderCanTraverse) > 0}) then {
                        _distances set [_x select 0, _new];
                        _next set [_x select 0, _current select 0];
                        [_frontier, _new, _x, _new] call ALiVE_fnc_pathfinderPriorityAdd;
                    };
                };
            } forEach ([_terrainGrid, "getNeighborSectors", _current select 0] call ALiVE_fnc_pathfindingGrid);
        };
    };

    ////////// PATHING FUNCTIONS //////////
    case "findOptimalPos": {
        _args params ["_sector", "_sectorSize", "_procedure", ["_nextPos",nil], ["_prevPos",nil]];

        _procedure params ["_name","_capabilities","_limits","_weights"];
        _capabilities params ["_canTraverseLand", "_canTraverseTrails", "_canTraverseRoads", "_canTraverseWater", "_canTraverseAir"];
        _limits params ["_maxSlope", "_maxDensity"];
        _weights params ["_roadWeight", "_waterWeight", "_heightWeight", "_densityWeight"];
        
        _sector params ["_indx", "_pos", "_centerPos", "_type", "_modifiers"];
        _modifiers params ["_road","_water","_height","_density"];
        _road params ["_hasRoads","_hasTrails","_hasBridge","_roadModifier"];
        _water params ["_hasWater","_waterModifier"];
        
        _result = _centerPos;
        
        private _size = _sectorSize/3;
        private _subPositions = [];
        { 
            private _a = (_centerPos select 0) + (_x select 0)*_size;
            private _b = (_centerPos select 1) + (_x select 1)*_size;
            private _newPos = [_a,_b];
            _subPositions pushback _newPos;
        } foreach [[-1,-1],[0,-1],[1,-1],[-1,0],[1,0],[-1,1],[0,1],[1,1]];

        if (_canTraverseWater && !(_canTraverseLand) && (_type != "LAND")) then { 
            // Boats: pick the probe that keeps the route straightest (min
            // prev->node->next detour) while staying in water, so adjacent naval
            // waypoints track a centreline instead of each lurching to the deepest
            // nearby pocket. Depth only breaks near-straight ties.
            if !((isNil "_prevPos") || (isNil "_nextPos")) then {
                private _seaLvl = missionNamespace getVariable ["ALiVE_pathfinding_seaLevel", 0];
                private _bestDetour = (_nextPos distance _result) + (_prevPos distance _result);
                private _bestDepth = getTerrainHeightASL _result;
                {
                    private _detour = (_nextPos distance _x) + (_prevPos distance _x);
                    private _depth = getTerrainHeightASL _x;
                    if ((_depth < _seaLvl) && {(_detour < _bestDetour) || ((_detour < _bestDetour + 30) && (_depth < _bestDepth))}) then {
                        _result = _x;
                        _bestDetour = _detour;
                        _bestDepth = _depth;
                    };
                } foreach _subPositions;
                // Never leave a naval waypoint on dry land: if nothing straighter and
                // wet was found, fall back to the deepest-water probe.
                if ((getTerrainHeightASL _result) >= _seaLvl) then {
                    {
                        if ((getTerrainHeightASL _x) < (getTerrainheightASL _result)) then {_result = _x;};
                    } foreach _subPositions;
                };
            } else {
                {
                    if ((getTerrainHeightASL _x) < (getTerrainheightASL _result)) then {_result = _x;};
                } foreach _subPositions;
            };
        };
        if (_canTraverseLand) then {
            if !((isNil "_prevPos") || (isNil "_nextPos")) then {
                {                    
                    private _distR1 = _nextPos distance _result;
                    private _distR2 = _prevPos distance _result;
                    private _distS1 = _nextPos distance _x;
                    private _distS2 = _prevPos distance _x;
                    if (((_distS1+_distS2) < (_distR1+_distR2)) && (getTerrainHeightASL _x >= (missionNamespace getVariable ["ALiVE_pathfinding_seaLevel", 0]))) then {_result = _x;};
                } foreach _subPositions;
            };
            private _useRoads = (_roadWeight < 0);
            private _isWalking = (_canTraverseLand && _canTraverseWater && !(_canTraverseAir));
            if (_useRoads && (_hasRoads || (_isWalking && _hasTrails))) then {                 
                private _searchArray = ["MAIN ROAD","ROAD","TRACK"];
                if (_isWalking) then {_searchArray pushback "TRAIL";};
                private _roads = nearestTerrainObjects [_result, _searchArray, _sectorSize * 0.7, true, true];
                if (count _roads > 0) exitwith {_result = getPosASL (_roads select 0);};
            };
        };
        _result;
    };

    // A search terminal queues reconstruction; the next frame owns the work.
    // Keep layer flags false until refinement and consolidation have finished.
    case "beginLayerPath": {
        _args params ["_layerIndex", "_start", "_goal", "_cameFrom", "_path", "_size", ["_retarget", false]];
        private _jobData = _logic get "currentJobData";
        // Coarse reconstruction changes the guidance route; discard its cached length.
        if (_layerIndex == 1) then {(_jobData select 2) set [5, -1]};
        _jobData set [8, [_layerIndex, _start, _goal, _cameFrom, _path, _size, _retarget, 0, 1]];
    };

    case "stepLayerPath": {
        _args params ["_procedure", "_state"];
        _state params ["_layerIndex", "_start", "_current", "_cameFrom", "_path", "_size", "_retarget", "_phase", "_index"];
        // Yield between complete steps. Cheap reversal/consolidation work can
        // share an update instead of holding the queue for four steps at a time.
        // Compare elapsed time, rather than a rounded absolute deadline, and
        // guarantee progress even when diag_tickTime precision is coarse.
        // A single refinement query may overshoot; the work cap also bounds
        // updates where the timer does not advance. Zero disables time limiting.
        private _reconstructionBudgetMs = missionNamespace getVariable ["ALiVE_pathfinding_reconstructionBudgetMs", 1];
        if !(_reconstructionBudgetMs isEqualType 0) then {_reconstructionBudgetMs = 1};
        private _reconstructionStarted = diag_tickTime;
        private _steps = 0;
        while {
            _phase < 3 && {_steps < 32}
            && {
                _steps == 0
                || {_reconstructionBudgetMs <= 0}
                || {1000 * (diag_tickTime - _reconstructionStarted) < _reconstructionBudgetMs}
            }
        } do {
            _steps = _steps + 1;
            switch (_phase) do {
                case 0: {
                    PROFILE_SCOPE(PFRECONSTRUCT, "ALiVE pathfinder: reconstruct step")
                    if ((_current select 0) isEqualTo (_start select 0)) then {
                        if (_path isEqualTo []) then {_path pushBack (_start select 2)};
                        _phase = 1;
                    } else {
                        private _next = _cameFrom get (_current select 0);
                        if (_path isEqualTo []) then {
                            _path pushBack (_current select 2);
                        } else {
                            private _previousPos = _path select (count _path - 1);
                            _path pushBack ([nil, "findOptimalPos", [_current, _size, _procedure, _next select 2, _previousPos]] call MAINCLASS);
                        };
                        _current = _next;
                    };
                };
                case 1: {
                    PROFILE_SCOPE(PFREVERSE, "ALiVE pathfinder: reverse route")
                    reverse _path;
                    _phase = if (_size < 200 && {count _path > 3}) then {2} else {3};
                };
                case 2: {
                    PROFILE_SCOPE(PFCONSOLIDATE, "ALiVE pathfinder: consolidate step")
                    if (_index < (count _path - 2)) then {
                        private _currentDir = (_path select (_index - 1)) getDir (_path select _index);
                        private _nextDir = (_path select _index) getDir (_path select (_index + 1));
                        if (abs (_nextDir - _currentDir) < 15) then {
                            _path deleteAt _index;
                        } else {
                            _index = _index + 1;
                        };
                    } else {
                        _phase = 3;
                    };
                };
            };
        };
        _state set [2, _current];
        _state set [7, _phase];
        _state set [8, _index];
        _result = _phase == 3;
    };

    case "getLayerPath": {

        _args params ["_procedure","_startSector","_goalSector","_cameFromMap","_pathLayer", "_sectorSize"];
        _procedure params ["_name","_capabilities","_limits","_weights"];
        _capabilities params ["_canTraverseLand", "_canTraverseTrails", "_canTraverseRoads", "_canTraverseWater", "_canTraverseAir"];
        
        private _end = _startSector select 0;
        
        private _currentSector = _goalSector;

        while { !((_currentSector select 0) isequalto _end) } do {            
            if (isNil "_procedure" || {count _pathLayer < 1}) then {
                _pathLayer pushback (_currentSector select 2);
                _currentSector = _cameFromMap get (_currentSector select 0);
            } else {
                private _nextSector = _cameFromMap get (_currentSector select 0);
                private _nextPos = _nextSector select 2;
                private _prevPos = _pathLayer select ((count _pathLayer)-1); 
                _pathLayer pushback ([nil, "findOptimalPos", [_currentSector, _sectorSize, _procedure, _nextPos, _prevPos]] call MAINCLASS);
                _currentSector = _nextSector;
            };
        };

        // No need for start sector waypoint unless: that is all we have because unit cannot traverse out of it's location
        // Goal Sector is never needed as that is addressed by the final waypoint that started this all
        if (_pathLayer isEqualTo []) then {
            _pathLayer pushback (_startSector select 2);
        };

        reverse _pathLayer;

        //Shrink path for small sector layer
        if (_sectorSize < 200) then {[nil, "consolidatePath", _pathLayer] call MAINCLASS;};


        _result = true;
    };

    case "consolidatePath": {
        _path = _args;

        if (count _path <= 3) exitwith {};

        private _i = 1;
        while {_i < (count _path - 2);} do {
            private _currDir = (_path select (_i - 1)) getdir (_path select _i);
            private _tempDir = (_path select _i) getdir (_path select (_i + 1));
            if (abs (_tempDir - _currDir) < 15) then { 
                _path deleteAt _i;
            } else {
                _i = _i + 1;
            };
        };
    };

    // Infantry may swim water, and the route search heads for the goal without weighing a
    // detour, so a group swam a river beside a bridge rather than walk to it. Vehicles cannot
    // swim, but the water check between grid cells misses a narrow river, so a route could
    // still drive through one. Each leg of a finished ground route that crosses deep water goes
    // over a bridge instead, when one is close enough that the way round is no more than
    // ALiVE_pathfinding_bridgeDetour metres longer.
    case "bridgeDetour": {
        _args params ["_from", "_path", ["_onFoot", false]];
        _result = _path;
        private _maxDetour = missionNamespace getVariable ["ALiVE_pathfinding_bridgeDetour", 1000];
        if (!(_maxDetour isEqualType 0) || {_maxDetour <= 0} || {_path isEqualTo []}) exitWith {};
        // A vehicle goes over a bridge, never through the river, and will drive much further to reach one: within
        // the usual allowance, on a map like Kujari a car found none and stopped on the bank for good (#1216)
        if (!_onFoot) then { _maxDetour = _maxDetour max (missionNamespace getVariable ["ALiVE_pathfinding_bridgeDetourVehicle", 5000]) };
        private _deep = ALiVE_pathfinding_seaLevel - ALiVE_pathfinding_waterMargin;
        // On a bridge deck: within half its width (plus a little) of a bridge road segment.
        // roadAt does not see a bridge deck, so measure to the segment itself.
        private _fnc_onBridge = {
            params ["_p"];
            ((_p nearRoads 30) findIf {
                private _info = getRoadInfo _x;
                (_info select 8) && {
                    private _s = _info select 6;
                    private _vx = ((_info select 7) select 0) - (_s select 0);
                    private _vy = ((_info select 7) select 1) - (_s select 1);
                    private _len2 = _vx * _vx + _vy * _vy;
                    private _t = if (_len2 == 0) then {0} else {
                        0 max ((((_p select 0) - (_s select 0)) * _vx + ((_p select 1) - (_s select 1)) * _vy) / _len2) min 1
                    };
                    ([(_s select 0) + _t * _vx, (_s select 1) + _t * _vy] distance2D _p) < ((_info select 1) / 2 + 4)
                }
            }) >= 0
        };
        // First point of a leg, every 10 m, standing in deep water off any bridge deck; [] if none.
        private _fnc_swim = {
            params ["_a", "_b", ["_scanFromGoal", false]];
            private _sampleCount = ceil ((_a distance2D _b) / 10) max 1;
            private _startX = _a select 0;
            private _startY = _a select 1;
            private _stepX = ((_b select 0) - _startX) / _sampleCount;
            private _stepY = ((_b select 1) - _startY) / _sampleCount;
            private _hit = [];
            // Only yes/no checks may start at the goal. Keep the original interpolation
            // direction even then, so rounding at the water line cannot move a sample.
            private _firstSample = if (_scanFromGoal) then {_sampleCount} else {0};
            private _sampleStep = if (_scanFromGoal) then {-1} else {1};
            for "_sampleIndex" from _firstSample to (_sampleCount - _firstSample) step _sampleStep do {
                private _p = [_startX + _stepX * _sampleIndex, _startY + _stepY * _sampleIndex];
                if ((getTerrainHeightASL _p) < _deep && {!([_p] call _fnc_onBridge)}) exitWith { _hit = _p };
            };
            _hit
        };
        // A dry way from P to Q: [] when the straight line is dry, [V] when it goes round a river
        // bend through one dry point V (shortest first), false when neither. A bridge end that the
        // waypoint before a crossing cannot see in a straight line, because the river bends between
        // them, was skipped and the group swam beside the bridge instead (Livonia).
        private _fnc_link = {
            params ["_p", "_q", "_limit", ["_approachGoal", false]];
            if (([_p, _q, _approachGoal] call _fnc_swim) isEqualTo []) exitWith { [] };
            private _m = [((_p select 0) + (_q select 0)) / 2, ((_p select 1) + (_q select 1)) / 2];
            private _cands = [];
            for "_r" from 100 to 500 step 100 do {
                for "_h" from 0 to 315 step 45 do {
                    private _v = _m getPos [_r, _h];
                    _cands pushBack [(_p distance2D _v) + (_v distance2D _q), [_v select 0, _v select 1]];
                };
            };
            _cands sort true;
            private _via = false;
            {
                _x params ["_length", "_v"];
                // shortest first, so nothing after this one fits either
                if (_length > _limit) exitWith {};
                if ((_v select 0) > 0 && {(_v select 1) > 0} && {(_v select 0) < worldSize} && {(_v select 1) < worldSize}
                    && {(getTerrainHeightASL _v) >= _deep} && {
                        // Check the approach from the fixed bank first. A blocked goal
                        // can reject a bend without walking the leg from the ford.
                        if (_approachGoal) then {
                            ([_v, _q, true] call _fnc_swim) isEqualTo [] && {([_p, _v] call _fnc_swim) isEqualTo []}
                        } else {
                            ([_p, _v] call _fnc_swim) isEqualTo [] && {([_v, _q] call _fnc_swim) isEqualTo []}
                        }
                    }
                    // for a vehicle, open ground: not in a wood, a yard or against a rock, where it would stick
                    && {_onFoot || {(nearestTerrainObjects [_v, ["TREE", "SMALL TREE", "FOREST", "HOUSE", "BUILDING", "WALL", "ROCK", "ROCKS"], 12, false, true]) isEqualTo []}}) exitWith { _via = [_v] };
            } forEach _cands;
            _via
        };
        private _fnc_length = {
            private _l = 0;
            for "_i" from 1 to (count _this - 1) do { _l = _l + ((_this select (_i - 1)) distance2D (_this select _i)) };
            _l
        };
        private _points = [_from] + _path;
        private _out = [];
        private _changed = false;
        for "_k" from 1 to (count _points - 1) do {
            private _a = _points select (_k - 1);
            private _b = _points select _k;
            private _swim = [_a, _b] call _fnc_swim;
            if (_swim isNotEqualTo []) then {
                // Bridge ends on dry ground near the crossing. The dry way from A to each, and from
                // each to B, is worked out only when a pair could still beat the best so far.
                private _ends = [];
                {
                    private _info = getRoadInfo _x;
                    if (_info select 8) then {
                        {
                            private _e = [_x select 0, _x select 1];
                            // a join between two pieces out over the river bed, the deck well above the ground, is no way
                            // on for a vehicle: on Kujari a car routed to one under a bridge stood there for good (#1216)
                            // (The wooden bridge at Kujari 058058 is still not always driven south to north: a lone car
                            // given a plain move order failed the same way, so that is the terrain or the game, not this route)
                            if ((getTerrainHeightASL _e) >= _deep && {_onFoot || {((_x select 2) - (getTerrainHeightASL _e)) < 1.5}}
                                && {(_ends findIf { _x distance2D _e < 1 }) < 0}) then {
                                _ends pushBack _e;
                            };
                        } forEach [_info select 6, _info select 7];
                    };
                } forEach (_swim nearRoads (_maxDetour / 2));
                private _best = [];
                private _maxLength = (_a distance2D _b) + _maxDetour;
                private _bestLength = _maxLength;
                // Pairs over a bridge (or a ford, below), shortest straight-line way first, so the first one
                // that works rules out most of the rest.
                private _fnc_bestPair = {
                    private _fromA = _ends apply { 0 };
                    private _toB = _ends apply { 0 };
                    private _pairs = [];
                    {
                        private _i1 = _forEachIndex;
                        private _e1 = _x;
                        {
                            private _span = _e1 distance2D _x;
                            // a ford's two ends are 300 m apart, so the limit takes them in: under 300 left every ford out
                            if (_span > 1 && {_span < 310}) then {
                                _pairs pushBack [(_a distance2D _e1) + _span + (_x distance2D _b), _i1, _forEachIndex];
                            };
                        } forEach _ends;
                    } forEach _ends;
                    _pairs sort true;
                    {
                        _x params ["_bound", "_i1", "_i2"];
                        if (_bound >= _bestLength) exitWith {};
                        // A failed bank link rules out every pair that uses that end in this
                        // direction. Its search limit depends only on the endpoint and the leg.
                        if ((_toB select _i2) isEqualTo false || {(_fromA select _i1) isEqualTo false}) then { continue };
                        private _e1 = _ends select _i1;
                        private _e2 = _ends select _i2;
                        if (([_e1, _e2] call _fnc_swim) isEqualTo []) then {
                            // the rest of the way is at least the straight line, so a link longer than this cannot fit
                            if ((_fromA select _i1) isEqualTo 0) then { _fromA set [_i1, [_a, _e1, _maxLength - (_e1 distance2D _b)] call _fnc_link] };
                            if ((_fromA select _i1) isEqualTo false) then { continue };
                            if ((_toB select _i2) isEqualTo 0) then { _toB set [_i2, [_e2, _b, _maxLength - (_a distance2D _e2), _onFoot] call _fnc_link] };
                            private _l1 = _fromA select _i1;
                            private _l2 = _toB select _i2;
                            if ((_l1 isEqualType []) && {_l2 isEqualType []}) then {
                                private _way = _l1 + [_e1, _e2] + _l2;
                                private _length = ([_a] + _way + [_b]) call _fnc_length;
                                if (_length < _bestLength) then { _bestLength = _length; _best = _way };
                            };
                        };
                    } forEach _pairs;
                };
                call _fnc_bestPair;
                // No bridge in reach: a ford, where the river is shallow enough to wade or drive through (#1216,
                // Kujari). Without one the leg went straight into deep water and the AI stopped on the bank. Tried
                // beside the crossing point, up to half the detour allowance either way along the river, each
                // 300 m across, square to the leg or turned 30 degrees: shallow all the way and dry at both ends
                if (_best isEqualTo [] && {_onFoot}) then {
                    private _dir = _a getDir _b;
                    private _seaLvl = missionNamespace getVariable ["ALiVE_pathfinding_seaLevel", 0];
                    _ends = [];
                    for "_o" from 0 to (_maxDetour / 2) step 50 do {
                        {
                            private _side = _x;
                            if (_o > 0 || {_side == 90}) then {
                                private _c = _swim getPos [_o, _dir + _side];
                                {
                                    private _turn = _x;
                                    private _e1 = _c getPos [150, _dir + _turn + 180];
                                    private _e2 = _c getPos [150, _dir + _turn];
                                    if ((getTerrainHeightASL _e1) >= _seaLvl && {(getTerrainHeightASL _e2) >= _seaLvl} && {([_e1, _e2] call _fnc_swim) isEqualTo []}) then {
                                        _ends pushBack [_e1 select 0, _e1 select 1];
                                        _ends pushBack [_e2 select 0, _e2 select 1];
                                    };
                                } forEach [0, 30, -30];
                            };
                        } forEach [90, -90];
                    };
                    if (_ends isNotEqualTo []) then { call _fnc_bestPair };
                };
                if (_best isNotEqualTo []) then {
                    { _out pushBack [_x select 0, _x select 1, 0] } forEach _best;
                    _changed = true;
                };
            };
            _out pushBack _b;
        };
        if (_changed) then { _result = _out };
    };

    ////////// JOB FUNCTIONS //////////
    case "findPath": {

        // _side (optional, side text) is who the route is for, read by route memory (#1086).
        // Profiles already pass it third in their callback arguments, so that is the fallback.
        // _avoid (optional): [[position, radius], ...], ground the route keeps clear of where it can, as
        // a Combat Support ground transport does with the enemy its side knows of
        _args params ["_startPos","_procedure","_waypoint","_previousWaypoint","_callbackArgs","_callback",["_side",""],["_avoid",[],[[]]]];

        private _pathJobs = _logic get "pathJobs";
        // Copy only the outer array. Waypoints and callback
        // arguments must keep their shared references: the callback marks the
        // profile's original pending-path record ready. Unary + deep-copies it.
        private _newJob = _args select [0, 6];
        // Cache the route type once when queuing the request.
        private _isNaval = (_procedure select 1) isEqualTo [false,false,false,true,false];
        _newJob pushBack _isNaval;
        if (_side isEqualTo "" && {_callbackArgs isEqualType []}) then { _side = _callbackArgs param [2, ""] };
        if (_side isEqualType west) then { _side = str _side };
        _newJob pushBack _side;
        _newJob pushBack _avoid;

        // Queue and load in one unscheduled step. From a scheduled caller the
        // per-frame worker could otherwise run between the two and step a job
        // whose data is still empty, and two callers queueing together could
        // each see two jobs and both skip the load, stalling the queue.
        isNil {
            _pathJobs pushBack _newJob;
            // when the first route began waiting for the grid, for the line logged once it is ready
            if (isNil {_logic get "terrainGrid"} && {isNil {_logic get "firstWaitStart"}}) then { _logic set ["firstWaitStart", diag_tickTime] };
            if (count _pathJobs == 1) then {
                [_logic,"loadCurrentJobData"] call MAINCLASS;
            };
        };
    };

    case "cancelProfilePaths": {
        private _pathJobs = _logic get "pathJobs";
        // One unscheduled step, as findPath: the per-frame worker must not run
        // between the check, the deletes and the reload, or it steps the next
        // job with the cancelled one's data.
        isNil {
            private _cancelCurrent = count _pathJobs > 0
                && {((_pathJobs select 0 select 4) param [0,""]) isEqualTo _args};
            for "_i" from (count _pathJobs - 1) to 0 step -1 do {
                if (((_pathJobs select _i select 4) param [0,""]) isEqualTo _args) then {
                    _pathJobs deleteAt _i;
                };
            };
            if (_cancelCurrent) then {
                [_logic,"loadCurrentJobData"] call MAINCLASS;
            };
        };
    };

    case "loadCurrentJobData": {

        // jobs wait in the queue until the route grid is ready, which loads the first of them
        if (isNil {_logic get "terrainGrid"}) exitWith {};

        private _pathJobs = _logic get "pathJobs";

        // load next job data
        if (count _pathJobs > 0) then {
            private _nextJob = _pathJobs select 0;
            _nextJob params ["_startPos","_procedure","_waypoint","_previousWaypoint","_callbackArgs","_callback"];

            if !(isNil "_previousWaypoint") then { 
                //update _startPos in the event the waypoint position changed e.g. during prev pathfinding job
                _startPos = [_previousWaypoint, "position"] call Alive_fnc_hashGet;
            };

            private _endPos = [_waypoint,"position"] call ALive_fnc_hashGet;

            // Ships need water connections, not cell labels. Keep their small graph
            // request-local, before the generic same-cell and invalid-goal shortcuts.
            if (_nextJob select 6) exitWith {
                private _naval = [nil, "create", [_startPos, _endPos]] call ALiVE_fnc_pathfinderNaval;
                // False layer flags keep the shared completion check inactive.
                // Naval work does not allocate the seven land placeholder arrays.
                _logic set ["currentJobData", [false,[false,false,false],nil,nil,nil,nil,nil,nil,nil,_naval]];
            };

            // An aeroplane flies straight to its waypoint. Every cell is open to it and none costs more than
            // another, so the search could only draw that line. On a large map it was one of the longest jobs
            // in the queue, and when it found no way through it came back as one point and left the aeroplane
            // where it was.
            if ((_procedure select 0) isEqualTo "Plane") exitWith {
                [_callbackArgs, [_endPos]] spawn _callback;
                _pathJobs deleteAt 0;
                [_logic,"loadCurrentJobData"] call MAINCLASS;
            };

            private _terrainGrid = _logic get "terrainGrid";

            // Goal-snap: a land-capable group must never be routed
            // into open sea. When the goal resolves over water - an objective/waypoint
            // placed offshore - retarget to the nearest land
            // so the route ends at the shore, not in the sea. Fires only for land
            // procedures with a water goal; a land goal is untouched, and a goal on an
            // island stays as-is (the A* still returns the closest reachable node).
            // getTerrainHeightASL < seaLevel matches the grid's own water classification
            // and is reliable at any range (unlike surfaceIsWater). Ring-search outward
            // in subsector steps for the nearest land point.
            private _canLand = (_procedure select 1) select 0;   // capabilities select 0 = canTraverseLand
            if (_canLand && {(getTerrainHeightASL [_endPos select 0, _endPos select 1]) < (ALiVE_pathfinding_seaLevel - ALiVE_pathfinding_waterMargin)}) then {
                private _step = (_terrainGrid get "subSectorSize") max 25;
                private _origEnd = _endPos;
                private _found = false;
                for "_ring" from 1 to 30 do {
                    if (!_found) then {
                        private _r = _ring * _step;
                        {
                            private _p = [(_origEnd select 0) + _r * cos _x, (_origEnd select 1) + _r * sin _x];
                            if (!_found && {(getTerrainHeightASL _p) >= ALiVE_pathfinding_seaLevel}) then {
                                _endPos = [_p select 0, _p select 1, 0];
                                _found = true;
                            };
                        } forEach [0,45,90,135,180,225,270,315];
                    };
                };
            };

            private _startSector = [_terrainGrid,"positionToSector", _startPos] call ALiVE_fnc_pathfindingGrid;
            private _goalSector = [_terrainGrid,"positionToSector", _endPos] call ALiVE_fnc_pathfindingGrid;
            private _startSubSector = [_terrainGrid,"positionToSubSector", _startPos] call ALiVE_fnc_pathfindingGrid;
            private _goalSubSector = [_terrainGrid,"positionToSubSector", _endPos] call ALiVE_fnc_pathfindingGrid;

            // Resolve same-cell requests after refreshing the previous waypoint position,
            // before allocating search state. Keep callback arguments shared.
            if (_startSubSector isEqualTo _goalSubSector) exitWith {
                [_callbackArgs, [_goalSubSector select 2]] spawn _callback;
                _pathJobs deleteAt 0;
                [_logic,"loadCurrentJobData"] call MAINCLASS;
            };

            // A vehicle route that starts on dry land in a cell whose centre is in the sea, on a shore,
            // was judged from that centre: every way out read as a water crossing, and the route came
            // back as the centre alone, out in the water. Such a start cell is searched from the start
            // point itself; a copy, so the grid's own cell keeps its centre. Not for a procedure that
            // can swim: it already gets out from the centre, and from the point it may not.
            // Edges out of such a cell are judged from this point, so they keep to this job's own cache
            // (slots 2 and 3, coarse and fine) rather than the grid's, which every other route reads.
            private _startFromPoint = [false, false, createHashMap, createHashMap];
            if (_canLand && {!((_procedure select 1) select 3)} && {(getTerrainHeightASL [_startPos select 0, _startPos select 1]) >= (ALiVE_pathfinding_seaLevel - ALiVE_pathfinding_waterMargin)}) then {
                private _deepStart = {
                    ((getTerrainHeightASL ((_this select 2) select [0, 2])) < (ALiVE_pathfinding_seaLevel - ALiVE_pathfinding_waterMargin))
                };
                if (_startSector call _deepStart) then {
                    _startSector = +_startSector;
                    _startSector set [2, [_startPos select 0, _startPos select 1, 0]];
                    _startFromPoint set [0, true];
                };
                if (_startSubSector call _deepStart) then {
                    _startSubSector = +_startSubSector;
                    _startSubSector set [2, [_startPos select 0, _startPos select 1, 0]];
                    _startFromPoint set [1, true];
                };
            };

            // Coarse search state.
            private _cameFromMapLayer1 = createHashMap;
            private _costSoFarMapLayer1 = createHashMap;
            private _frontierLayer1 = [[0,_startSector,0]];
            private _pathLayer1 = [];
            private _closestSector = [(_startSector select 2) distance (_goalSector select 2),_startSector];

            // Setup Layer 2
            private _cameFromMapLayer2 = createHashMap;
            private _costSoFarMapLayer2 = createHashMap;
            private _frontierLayer2 = [[0,_startSubSector,0]];
            private _pathLayer2 = [];
            private _closestSubSector = [(_startSubSector select 2) distance (_goalSubSector select 2),_startSubSector];
            private _itersSinceClosest = 0;

            // Init Layers
            _costSoFarMapLayer1 set [_startSector select 0, 0];
            _costSoFarMapLayer2 set [_startSubSector select 0, 0];

            // Slot 5 caches the coarse-route tail distance; -1 means not calculated. Slot 6: the coarse
            // search reached the goal's sector. Slot 7: that coarse route as first built, since the fine
            // search trims slot 3 from the front as it passes (both read by _fnc_coarseRoute).
            private _layer1Data = [_cameFromMapLayer1, _costSoFarMapLayer1, _frontierLayer1, _pathLayer1, _closestSector, -1, false, []];
            private _layer2Data = [_cameFromMapLayer2, _costSoFarMapLayer2, _frontierLayer2, _pathLayer2, _closestSubSector, _itersSinceClosest];

            _currentJobData = [false, [false,false,false], _layer1Data, _layer2Data, _startSector, _goalSector, _startSubSector, _goalSubSector, []];
            // Slot 10: route memory for this request (#1086), [] when it is off or not a ground route.
            _currentJobData set [10, [nil, "jobContext", [_procedure select 1, _nextJob param [7, ""], _callbackArgs, _nextJob param [8, []]]] call ALiVE_fnc_pathfinderRouteMemory];
            // Slot 11: the goal point itself, after the snap to land above (read by the invalid-goal check).
            _currentJobData set [11, _endPos];
            // Slot 12: whether the coarse and fine start cells are searched from the start point, and their edge caches.
            _currentJobData set [12, _startFromPoint];

            _logic set ["currentJobData", _currentJobData];
        } else {
            _logic set ["currentJobData", []];
        };

    };

    case "onFrame": {

        if ((_logic getOrDefault ["landQueue", []]) isNotEqualTo [] && {!isNil {_logic get "terrainGrid"}}) then {
            [_logic,"stepLandDistance"] call MAINCLASS;
        };

        private _pathJobs = _logic get "pathJobs";
        private _queuedPathCount = count _pathJobs;
        if (_queuedPathCount == 0) exitwith {};
        if (isNil {_logic get "terrainGrid"}) exitWith {};

        private _currentJob = _pathJobs select 0;
        private _currentJobData = _logic get "currentJobData";

        _currentJob params ["_startPos","_procedure","_waypoint","_previousWaypoint","_callbackArgs","_callback"];
        _currentJobData params ["_isActive","_jobDataFlags","_layer1", "_layer2","_startSector", "_goalSector", "_startSubSector", "_goalSubSector"];
        _jobDataFlags params ["_initComplete", "_layer1Complete", "_layer2Complete"];

        // Prevent this from executing the same job twice in the event of a race condition
        if (_isActive) exitwith {};
        _currentJobData set [0,true];

        private _jobComplete = false;

        scopename "main";

        call {

            if (_currentJob select 6) exitWith {
                private _naval = _currentJobData select 9;
                if ([_naval, "step"] call ALiVE_fnc_pathfinderNaval) then {
                    _result = _naval get "result";
                    private _status = _naval get "status";
                    [_waypoint,"position",+(_result select (count _result - 1))] call ALiVE_fnc_hashSet;
                    [_waypoint,"name","pathfound:naval"] call ALiVE_fnc_hashSet;
                    [_waypoint,"navalPathStatus",_status] call ALiVE_fnc_hashSet;
                    private _elapsedMs = 1000 * (diag_tickTime - (_naval get "createdAt"));
                    [_waypoint,"navalPathElapsedMs",_elapsedMs] call ALiVE_fnc_hashSet;
                    [_waypoint,"navalPathWorkMs",_naval get "workMs"] call ALiVE_fnc_hashSet;
                    [_waypoint,"navalPathNodes",_naval get "expanded"] call ALiVE_fnc_hashSet;
                    [_waypoint,"navalPathSpacing",_naval get "spacing"] call ALiVE_fnc_hashSet;
                    if (missionNamespace getVariable ["ALiVE_pathfinding_navalDebug",false]) then {
                        ["ALiVE naval route %1: %2; elapsed %3 ms; work %4 ms; %5 nodes; spacing %6 m",
                            _callbackArgs param [0,""], _status, _elapsedMs, _naval get "workMs",
                            _naval get "expanded", _naval get "spacing"] call ALiVE_fnc_dump;
                    };
                    if !(_status in ["complete","shore"]) then {
                        // A partial route is not a completed OPCOM order. Hold at its
                        // reachable end instead of firing the terminal success callback.
                        private _statements = [_waypoint,"statements",""] call ALiVE_fnc_hashGet;
                        private _spawnedOnly = _statements isEqualType [] && {count _statements > 1} && {(_statements select 1) == "_disableSimulation = true;"};
                        [_waypoint,"statements",["false",["","_disableSimulation = true;"] select _spawnedOnly]] call ALiVE_fnc_hashSet;
                        ["ALiVE naval route %1: %2 after %3 nodes; stopped at %4",
                            _callbackArgs param [0,""], _status, _naval get "expanded", _result select (count _result - 1)] call ALiVE_fnc_dump;
                    };
                    _jobComplete = true;
                };
            };

            _procedure params ["_name","_capabilities","_limits","_weights"];
            private _completion = _currentJobData param [8, []];
            if !(_completion isEqualTo []) then {
                if ([_logic, "stepLayerPath", [_procedure, _completion]] call MAINCLASS) then {
                    _completion params ["_completedLayer", "_start", "_end", "_cameFrom", "_path", "_size", "_retarget"];
                    if (_completedLayer == 1) then {_layer1 set [7, +_path]};
                    if (_retarget && {count _path > 0}) then {
                        [_waypoint, "position", _path select (count _path - 1)] call ALiVE_fnc_hashSet;
                    };
                    _jobDataFlags set [_completedLayer, true];
                    _layer1Complete = _jobDataFlags select 1;
                    _layer2Complete = _jobDataFlags select 2;
                    _currentJobData set [8, []];
                };
                // Never combine reconstruction with another search slice.
                breakTo "main";
            };

            private _terrainGrid = _logic get "terrainGrid";
            private _sectorSize = _terrainGrid get "sectorSize";
            private _subSectorSize = _terrainGrid get "subSectorSize";
            private _sectorWaterEdgeCache = [_terrainGrid, _sectorSize] call ALiVE_fnc_pathfinderGetWaterEdgeCache;
            private _subSectorWaterEdgeCache = [_terrainGrid, _subSectorSize] call ALiVE_fnc_pathfinderGetWaterEdgeCache;
            (_currentJobData param [12, [false, false, createHashMap, createHashMap]]) params ["_startCoarseFromPoint", "_startFineFromPoint", "_startCoarseEdgeCache", "_startFineEdgeCache"];
            private _airsideActive =
                ALiVE_pathfinding_airsideWeight != 1
                && {!((_capabilities select 4))}
                && {!(ALiVE_airsideFields isEqualTo [])};
            private _airsideCanDiscount = _airsideActive && {ALiVE_pathfinding_airsideWeight < 1};
            // Route memory (#1086): one factor per coarse sector for this request. The variation can make a
            // sector cheaper, by at most the amplitude, so the cheap pre-filter below allows for that floor;
            // danger only makes it dearer. Off leaves the floor at 1 and both searches unchanged.
            private _rmContext = _currentJobData param [10, []];
            private _rmActive = _rmContext isNotEqualTo [];
            private _rmFloor = if (_rmActive) then { 1 - (_rmContext select 0) } else { 1 };
            // The fine search gave up though the coarse search had reached the goal's sector, and it had
            // barely got away from where it started: no nearer the goal than its first cell, or under a
            // coarse sector nearer while still more than a sector short (dense ground all round with no
            // road: trees, walls, buildings, or a steep slope). Moving the order onto the closest cell
            // reached, as a failed search otherwise does, then put it where the unit already stood, and a
            // profile that isn't spawned in counts as arrived once it has no waypoint left. For a land
            // unit, hand back the coarse route as first built, less its last point (the goal sector's raw
            // centre, placed unlike the others and up to most of a sector off the goal), and leave the
            // order where it was given. A search that got well on its way still stops where it gave up.
            private _fnc_coarseRoute = {
                private _closest = _layer2 select 4;
                private _startDistance = (_startSubSector select 2) distance (_goalSubSector select 2);
                // A river the coarse grid has no land way over (#1216, Kujari): the coarse search never reached the
                // goal and the fine one never left the start, so a car stood where it was for good. Straight for the
                // goal instead, but only when a bridge takes it over the water on the way; with none, as before
                if ((_capabilities select 0) && {!(_capabilities select 1)} && {!(_capabilities select 4)} && {!(_layer1 param [6, false])}
                    && {((_closest select 1) select 0) isEqualTo (_startSubSector select 0)}) then {
                    private _straight = [_goalSubSector select 2];
                    private _over = [nil, "bridgeDetour", [_startPos, _straight, false]] call MAINCLASS;
                    if (_over isNotEqualTo _straight) then {
                        _result = _over;
                        _jobComplete = true;
                        ["ALiVE pathfinder: %1 found no way over the river on the coarse grid, %2 m from its goal: sent over a bridge (%3 points)",
                            _callbackArgs param [0, ""], round (_closest select 0), count _result] call ALiVE_fnc_dump;
                    };
                };
                if (_jobComplete) exitWith {true};
                // A car whose goal lies in a coarse cell it may not enter (on Kujari, one with no road and a pool at
                // its middle) never completed the coarse search and came back as a single point, so it went nowhere
                // (#1216). Its coarse route still ends well on the way, so it goes along it (cut short below at
                // deep water)
                private _partial = !(_layer1 param [6, false]) && {!(_capabilities select 1)} && {!(_capabilities select 4)}
                    && {count (_layer1 param [7, []]) > 1}
                    && {(((_layer1 select 7) select (count (_layer1 select 7) - 1)) distance2D (_goalSubSector select 2)) < (_startDistance - _sectorSize)};
                if !(
                    (_capabilities select 0)
                    && {(_layer1 param [6, false]) || {_partial}}
                    && {
                        ((_closest select 1) select 0) isEqualTo (_startSubSector select 0)
                        || {(_startDistance - (_closest select 0)) < _sectorSize && {(_closest select 0) > _sectorSize}}
                    }
                ) exitWith {false};
                private _route = +(_layer1 param [7, []]);
                if (_route isNotEqualTo [] && {!_partial}) then {_route deleteAt (count _route - 1)};
                _result = _route + [_goalSubSector select 2];
                // and over a bridge where it crosses a river, as a finished route is (#1216): a car sent
                // straight across stopped on the bank and never moved again
                if !(_capabilities select 4) then {
                    _result = [nil, "bridgeDetour", [_startPos, _result, _capabilities select 1]] call MAINCLASS;
                };
                // A vehicle never drives into deep water: the route is cut short where it would first reach deep
                // water off a bridge, and the vehicle stops on the bank there instead (#1216)
                if (!(_capabilities select 1) && {!(_capabilities select 4)}) then {
                    private _deep = ALiVE_pathfinding_seaLevel - ALiVE_pathfinding_waterMargin;
                    private _kept = [];
                    private _from = _startPos select [0, 2];
                    private _stop = false;
                    {
                        if (!_stop) then {
                            private _to = _x select [0, 2];
                            private _steps = ceil ((_from distance2D _to) / 10) max 1;
                            private _bank = _from;
                            for "_i" from 1 to _steps do {
                                if (!_stop) then {
                                    private _p = _from vectorAdd ((_to vectorDiff _from) vectorMultiply (_i / _steps));
                                    if ((getTerrainHeightASL _p) < _deep && {((_p nearRoads 12) findIf { (getRoadInfo _x) select 8 }) < 0}) then { _stop = true } else { _bank = _p };
                                };
                            };
                            if (!_stop) then { _kept pushBack _x; _from = _to } else {
                                // the last dry point before the water, a few metres back from it
                                if ((_bank distance2D _from) > 20) then { _kept pushBack (_bank vectorAdd ((_from vectorDiff _bank) vectorMultiply (10 / (_bank distance2D _from)))) };
                            };
                        };
                    } forEach _result;
                    _result = [_kept, [_startPos]] select (_kept isEqualTo []);
                };
                _jobComplete = true;
                ["ALiVE pathfinder: %1 couldn't get away from where it started, %2 m from its goal: %3",
                    _callbackArgs param [0, ""], round (_closest select 0),
                    [format ["sent along the coarse route (%1 points)", count _result], "sent straight to it"] select (count _result == 1)] call ALiVE_fnc_dump;
                true
            };

            if (!_initComplete) then {

                private _nonBiasProcedure =
                    _capabilities isEqualTo [true,true,true,true,true]
                    && {_limits isEqualTo [0,0]}
                    && {_weights isEqualTo [0,0,0,0]};
                if (_nonBiasProcedure) then {
                    _result = [_goalSubSector select 2];
                    _jobComplete = true;
                    breakto "main";
                };

                private _sameSubSector = (_startSubSector isEqualTo _goalSubSector);
                if (_sameSubSector) then {
                    _result = [_goalSubSector select 2];
                    _jobComplete = true;
                    breakto "main";
                };
                _initComplete = true;
                _jobDataFlags set [0,_initComplete];

            };

            // Destination-only failures cannot be repaired by another approach.
            // Preserve unrestricted air and same-cell behavior. Do not infer a
            // destination failure from slope or water-span checks on one edge.
            private _goalCaps = _procedure select 1;
            private _invalidGoal = false;
            if (!(_goalCaps select 4) && {!((_startSubSector select 0) isEqualTo (_goalSubSector select 0))}) then {
                // A land goal is judged by the point asked for, not by its cell's centre. A cell on a shore
                // can have its centre out in the water while the goal stands on dry land, as Anthrakia's does
                // on Altis: judged by the centre, the route came back as the cell the unit stood in, and
                // with pathfinding on a truck sent there never set off (Jman, 6 Nov).
                _invalidGoal = if (_goalCaps select 0) then {
                    private _goalPoint = _currentJobData param [11, (_goalSubSector select 2)];
                    (getTerrainHeightASL [_goalPoint select 0, _goalPoint select 1])
                        < (ALiVE_pathfinding_seaLevel - ALiVE_pathfinding_waterMargin)
                } else {
                    (_goalCaps select 3) && {!(_goalCaps select 1)} && {!(_goalCaps select 2)}
                        && {(_goalSubSector select 3) == "LAND"}
                };
            };
            if (_invalidGoal) exitWith {
                if (!_layer1Complete) then {
                    _layer1Complete = true;
                    _jobDataFlags set [1, true];
                };
                [_logic,"beginLayerPath", [2, _startSubSector, ((_layer2 select 4) select 1), _layer2 select 0, _layer2 select 3, _subSectorSize, true]] call MAINCLASS;
                breakTo "main";
            };

            ////// LAYER 1 PATHFINDING
            // Coarse search resumes from its saved frontier after three expansions.
            private _sectorIterations = 0;

            while {!(_layer1Complete) && _sectorIterations < 3} do {
                PROFILE_SCOPE(PFCOARSE, "ALiVE pathfinder: coarse expansion")
                _sectorIterations = _sectorIterations + 1;
                _layer1 params ["_cameFromMapLayer1", "_costSoFarMapLayer1", "_frontierLayer1", "_pathLayer1", "_closestSector"];

                private _currentSector = [_frontierLayer1, _costSoFarMapLayer1] call ALiVE_fnc_pathfinderPriorityPullFresh;
                if (isNil "_currentSector") exitWith {
                    // Filtering consumed the last queued entries because every one
                    // had already been superseded by a cheaper route.
                    [_logic,"beginLayerPath", [1, _startSector, (_closestSector select 1), _cameFromMapLayer1, _pathLayer1, _sectorSize, false]] call MAINCLASS;
                    breakTo "main";
                };
                _currentSector params ["_indxCS", "_posCS", "_centerPosCS", "_typeCS", "_modifiersCS"];
                private _currentCost = _costSoFarMapLayer1 get _indxCS;


                if ((_currentSector select 0) isequalto (_goalSector select 0)) exitwith {
                    _layer1 set [6, true];
                    [_logic,"beginLayerPath", [1, _startSector, _goalSector ,_cameFromMapLayer1, _pathLayer1, _sectorSize, false]] call MAINCLASS;
                    breakto "main";
                };

                private _currentDistanceToGoal = _centerPosCS distance (_goalSector select 2);
                if (_currentDistanceToGoal < (_closestSector select 0)) then {
                    _closestSector set [0, _currentDistanceToGoal];
                    _closestSector set [1, _currentSector];
                };
                {
                    private _neighSector = _x;

                    private _centerPos = _neighSector select 2;
                    private _distanceToGoal = _centerPos distance (_goalSector select 2);
                    private _moveCost = [_currentSector, _neighSector, _sectorSize] call ALiVE_fnc_pathfinderGetMovementCost;
                    private _knownCost = _costSoFarMapLayer1 get (_neighSector select 0);
                    private _baseCostCanImprove = isNil "_knownCost" || {_currentCost + _moveCost * _rmFloor < _knownCost};
                    private _mustCheckTraversal =
                        _neighSector isEqualTo _goalSector
                        || {_distanceToGoal > (_closestSector select 0) * 5};
                    if (
                        _mustCheckTraversal
                        || {_airsideCanDiscount}
                        || {_baseCostCanImprove}
                    ) then {
                        // Only finalize candidates that survived the cheap base-cost filter.
                        // Mandatory goal/failure traversal checks still run without improvement.
                        if (_airsideActive && {_baseCostCanImprove || {_airsideCanDiscount}}) then {
                            // Classified cells need only the cached flag and current weight.
                            // Keep first-time classification in the helper.
                            if (count _neighSector > 5) then {
                                if (_neighSector select 5) then {
                                    _moveCost = _moveCost * ALiVE_pathfinding_airsideWeight;
                                };
                            } else {
                                _moveCost = [_neighSector, _sectorSize, _moveCost] call ALiVE_fnc_pathfinderGetFinalMovementCost;
                            };
                        };
                        if (_rmActive) then {
                            _moveCost = _moveCost * ([nil, "factor", [_rmContext, _neighSector select 0]] call ALiVE_fnc_pathfinderRouteMemory);
                        };
                        private _newCostSoFar = _moveCost + _currentCost;
                        private _finalCostCanImprove = isNil "_knownCost" || {_newCostSoFar < _knownCost};
                        private _traversal = 0;
                        if (_mustCheckTraversal || {_finalCostCanImprove}) then {
                            _traversal = [_procedure, _neighSector, _currentSector, _sectorSize, [_sectorWaterEdgeCache, _startCoarseEdgeCache] select (_startCoarseFromPoint && {(_currentSector select 0) isEqualTo (_startSector select 0)})] call ALiVE_fnc_pathfinderCanTraverse;
                        };
                        if (_traversal > 0) then {
                            if (_finalCostCanImprove) then {
                                private _heuristicParams = [_neighSector,_currentSector,_procedure, _distanceToGoal,_sectorSize,_traversal == 2];
                                [_cameFromMapLayer1, _costSoFarMapLayer1, _frontierLayer1, _neighSector, _currentSector, _distanceToGoal, _heuristicParams, _moveCost, false, _newCostSoFar] call ALiVE_fnc_pathfinderSetNode;
                            };
                            if (_distanceToGoal > (_closestSector select 0)*5) exitwith {
                                // Unable to complete path to goal
                                [_logic,"beginLayerPath", [1, _startSector, (_closestSector select 1),_cameFromMapLayer1, _pathLayer1, _sectorSize, false]] call MAINCLASS;
                                breakto "main";
                            };
                        };
                        // A rejected edge into the goal does not rule out other approaches.
                    };
                } foreach ([_terrainGrid, "getNeighborSectors", _indxCS] call Alive_fnc_pathfindingGrid);

                if (count _frontierLayer1 == 0) exitwith {
                    // Unable to complete path to goal
                    [_logic,"beginLayerPath", [1, _startSector, (_closestSector select 1) ,_cameFromMapLayer1, _pathLayer1, _sectorSize, false]] call MAINCLASS;
                    breakto "main";
                };
            };

            // Yield between complete expansions; never interrupt an edge update.
            // At least one expansion avoids starvation when diag_tickTime has
            // coarse precision at long uptime. The existing work cap also bounds
            // frames where the timer does not advance. Zero disables the budget.
            private _fineBudgetMs = missionNamespace getVariable ["ALiVE_pathfinding_fineBudgetMs", 3];
            if !(_fineBudgetMs isEqualType 0) then {_fineBudgetMs = 3};
            // Request-local evidence. Refresh if procedure/water settings change.
            // Collect failed incoming edges during traversal.
            private _goalEvidenceKey = [_procedure, ALiVE_pathfinding_seaLevel, ALiVE_pathfinding_waterMargin];
            private _goalEvidence = _layer2 param [6, []];
            if (_goalEvidence isEqualTo [] || {!((_goalEvidence select 0) isEqualTo _goalEvidenceKey)}) then {
                _goalEvidence = [+_goalEvidenceKey, [], []];
                _layer2 set [6, _goalEvidence];
            };
            private _fineBudgetStarted = diag_tickTime;
            private _fineExpansionsThisFrame = 0;
            while {
                (_layer1Complete) && {!(_layer2Complete)} && {_sectorIterations < 6}
                && {
                    _fineExpansionsThisFrame == 0
                    || {_fineBudgetMs <= 0}
                    || {1000 * (diag_tickTime - _fineBudgetStarted) < _fineBudgetMs}
                }
            } do {
                _fineExpansionsThisFrame = _fineExpansionsThisFrame + 1;
                PROFILE_SCOPE(PFFINE, "ALiVE pathfinder: fine expansion")
                _sectorIterations = _sectorIterations + 1;
                _layer2 params ["_cameFromMapLayer2", "_costSoFarMapLayer2", "_frontierLayer2", "_pathLayer2", "_closestSubSector", "_itersSinceClosest"];
                _layer2 set [5, _itersSinceClosest + 1];
                // The coarse grid misses narrow rivers, so its route can cross one where no bridge is.
                // Led on by it, the fine search stays stuck on the bank and gave up after 500 steps, and
                // the group stopped short of its goal (Enoch). The first time that happens on a
                // route the coarse guidance is dropped and the search heads straight for the goal for
                // up to 4,000 more steps, room enough to find the way round to a bridge. A search already
                // within one coarse cell of its goal is left as it was: a detour can't bring it nearer.
                if (_itersSinceClosest > 500 && {!(_layer2 param [8, false])} && {_layer1 param [6, false]} && {((_layer2 select 4) select 0) > _sectorSize}) then {
                    _layer2 set [8, true];
                    (_layer1 select 3) resize 0;
                    _layer1 set [5, -1];
                    _itersSinceClosest = 0;
                    _layer2 set [5, 0];
                };
                private _stepCap = [500, 4000] select (_layer2 param [8, false]);
                private _pathLayer1 = _layer1 select 3;
                private _currentSubSector = [_frontierLayer2, _costSoFarMapLayer2] call ALiVE_fnc_pathfinderPriorityPullFresh;
                if (isNil "_currentSubSector") exitWith {
                    if (call _fnc_coarseRoute) then {breakTo "main"};
                    _layer2 set [7, "nothing left to search"]; // for the PATH_ONE_POINT event
                    [_logic,"beginLayerPath", [2, _startSubSector, (_closestSubSector select 1), _cameFromMapLayer2, _pathLayer2, _subSectorSize, true]] call MAINCLASS;
                    breakTo "main";
                };
                _currentSubSector params ["_indxCS", "_posCS", "_centerPosCS", "_typeCS", "_modifiersCS"];
                private _currentCost = _costSoFarMapLayer2 get _indxCS;


                if ((_currentSubSector select 0) isequalto (_goalSubSector select 0)) exitwith {
                    [_logic,"beginLayerPath", [2, _startSubSector, _goalSubSector ,_cameFromMapLayer2, _pathLayer2, _subSectorSize, false]] call MAINCLASS;
                    breakto "main";
                };

                private _currentDistanceToGoal = _centerPosCS distance (_goalSubSector select 2);
                if (_currentDistanceToGoal < (_closestSubSector select 0)) then {
                    _closestSubSector set [0, _currentDistanceToGoal];
                    _closestSubSector set [1, _currentSubSector];
                    _itersSinceClosest = 0;
                    _layer2 set [5,0];
                };
                
                if ((count _pathLayer1 > 0) && ((_centerPosCS distance (_pathLayer1 select 0)) < _sectorSize)) then {
                    _pathLayer1 deleteat 0;
                    _layer1 set [5, -1];
                };

                // Cache the route tail across expansions and frames in this job.
                // Recompute lazily after coarse reconstruction or waypoint removal,
                // using forward summation order. Any edit
                // to coarse waypoint positions must also invalidate layer1 slot 5.
                private _pathLayer1Count = count _pathLayer1;
                private _pathLayer1First = if (_pathLayer1Count > 0) then { _pathLayer1 select 0 } else { [] };
                private _pathLayer1TailDistance = _layer1 param [5, -1];
                private _pathLayer1TailReady = _pathLayer1TailDistance >= 0;

                // Base distances depend only on immutable grid topology and size.
                // Clear this cache with subSectorNeighborCache if either changes.
                private _neighborCostCache = _terrainGrid get "subSectorNeighborCostCache";
                if (isNil "_neighborCostCache") then {
                    _neighborCostCache = createHashMap;
                    _terrainGrid set ["subSectorNeighborCostCache", _neighborCostCache];
                };
                private _fineNeighborData = _neighborCostCache get _indxCS;
                if (isNil "_fineNeighborData") then {
                    private _neighbors = [_terrainGrid, "getNeighborSubSectors", _indxCS] call Alive_fnc_pathfindingGrid;
                    private _ix = _indxCS select 0;
                    private _iy = _indxCS select 1;
                    private _costs = _neighbors apply {
                        private _index = _x select 0;
                        if (_ix != (_index select 0) && {_iy != (_index select 1)}) then {
                            1.414 * _subSectorSize
                        } else {
                            1.0 * _subSectorSize
                        }
                    };
                    _fineNeighborData = [_neighbors, _costs];
                    _neighborCostCache set [_indxCS, _fineNeighborData];
                };
                _fineNeighborData params ["_fineNeighbors", "_fineNeighborCosts"];
                {
                    private _neighSubSector = _x;
                    if (isNil "_neighSubSector") exitwith {};

                    private _centerPos = _neighSubSector select 2;
                    private _isGoalNeighbor = (_neighSubSector select 0) isEqualTo (_goalSubSector select 0);
                    private _moveCost = _fineNeighborCosts select _forEachIndex;
                    private _knownCost = _costSoFarMapLayer2 get (_neighSubSector select 0);
                    private _baseCostCanImprove = isNil "_knownCost" || {_currentCost + _moveCost * _rmFloor < _knownCost};
                    private _mustCheckTraversal =
                        _isGoalNeighbor
                        || {_itersSinceClosest > _stepCap};
                    if (
                        _mustCheckTraversal
                        || {_airsideCanDiscount}
                        || {_baseCostCanImprove}
                    ) then {
                        // Only finalize candidates that survived the cheap base-cost filter.
                        // Mandatory goal/failure traversal checks still run without improvement.
                        if (_airsideActive && {_baseCostCanImprove || {_airsideCanDiscount}}) then {
                            // Classified cells need only the cached flag and current weight.
                            // Keep first-time classification in the helper.
                            if (count _neighSubSector > 5) then {
                                if (_neighSubSector select 5) then {
                                    _moveCost = _moveCost * ALiVE_pathfinding_airsideWeight;
                                };
                            } else {
                                _moveCost = [_neighSubSector, _subSectorSize, _moveCost] call ALiVE_fnc_pathfinderGetFinalMovementCost;
                            };
                        };
                        if (_rmActive) then {
                            // its coarse sector's factor, times any blockage for this size of group (#1086 step 2)
                            private _fineIndex = _neighSubSector select 0;
                            _moveCost = _moveCost * ([nil, "fineFactor", [_rmContext, _fineIndex]] call ALiVE_fnc_pathfinderRouteMemory);
                        };
                        private _newCostSoFar = _moveCost + _currentCost;
                        private _finalCostCanImprove = isNil "_knownCost" || {_newCostSoFar < _knownCost};
                        private _traversal = 0;
                        if (_mustCheckTraversal || {_finalCostCanImprove}) then {
                            _traversal = [_procedure, _neighSubSector, _currentSubSector, _subSectorSize, [_subSectorWaterEdgeCache, _startFineEdgeCache] select (_startFineFromPoint && {(_currentSubSector select 0) isEqualTo (_startSubSector select 0)})] call ALiVE_fnc_pathfinderCanTraverse;
                        };

                        if (_traversal > 0) then {
                            if (_isGoalNeighbor) then {
                                private _failedApproaches = _goalEvidence select 2;
                                private _failedIndex = _failedApproaches find _indxCS;
                                if (_failedIndex >= 0) then {_failedApproaches deleteAt _failedIndex};
                            };
                            if (_finalCostCanImprove) then {
                                private "_distanceToGoal";
                                // The destination has no remaining journey, even while coarse
                                // guidance still contains waypoints beyond this valid approach.
                                if (_isGoalNeighbor) then {
                                    _distanceToGoal = 0;
                                } else {
                                    if (_pathLayer1Count > 0) then {
                                        if (!_pathLayer1TailReady) then {
                                            PROFILE_SCOPE(PFTAIL, "ALiVE pathfinder: recompute route tail")
                                            _pathLayer1TailDistance = 0;
                                            private _i = 1;
                                            while {_i < _pathLayer1Count} do {
                                                _pathLayer1TailDistance = _pathLayer1TailDistance
                                                    + ((_pathLayer1 select (_i - 1)) distance (_pathLayer1 select _i));
                                                _i = _i + 1;
                                            };
                                            _layer1 set [5, _pathLayer1TailDistance];
                                            _pathLayer1TailReady = true;
                                        };
                                        _distanceToGoal = (_centerPos distance _pathLayer1First) + _pathLayer1TailDistance;
                                    } else {
                                        _distanceToGoal = _centerPos distance (_goalSubSector select 2);
                                    };
                                };
                                // Internal insertion: traversal and strict cost improvement have
                                // already passed. Insertion uses the same priority and write order as SetNode.
                                private _priority = [_neighSubSector,_currentSubSector,_procedure,_distanceToGoal,_subSectorSize,_traversal == 2] call ALiVE_fnc_pathfinderHeuristic;
                                private _neighborIndex = _neighSubSector select 0;
                                _costSoFarMapLayer2 set [_neighborIndex, _newCostSoFar];
                                [_frontierLayer2, _distanceToGoal + _priority + _moveCost, _neighSubSector, _newCostSoFar] call ALiVE_fnc_pathfinderPriorityAdd;
                                _cameFromMapLayer2 set [_neighborIndex, _currentSubSector];
                            };
                            if (/*(_distanceToGoal > (_closestSubSector select 0)*4) ||*/ (_itersSinceClosest > _stepCap)) exitwith {
                                // Unable to complete path to goal - spent too much time looking
                                if (call _fnc_coarseRoute) then {breakTo "main"};
                                _layer2 set [7, format ["%1 steps without getting closer", _stepCap]]; // for the PATH_ONE_POINT event
                                [_logic,"beginLayerPath", [2, _startSubSector, (_closestSubSector select 1),_cameFromMapLayer2, _pathLayer2, _subSectorSize, true]] call MAINCLASS;
                                breakto "main";
                            };
                        };
                        // Only an actual traversal rejection counts as evidence.
                        if (_isGoalNeighbor && {_traversal == 0}) then {
                            private _goalIncoming = _goalEvidence select 1;
                            if (_goalIncoming isEqualTo []) then {
                                _goalIncoming = ([_terrainGrid, "getNeighborSubSectors", _goalSubSector select 0] call ALiVE_fnc_pathfindingGrid) apply {+(_x select 0)};
                                _goalEvidence set [1, _goalIncoming];
                            };
                            private _failedApproaches = _goalEvidence select 2;
                            if (_indxCS in _goalIncoming) then {_failedApproaches pushBackUnique (+_indxCS)};
                            if (count _goalIncoming > 0 && {count _failedApproaches == count _goalIncoming}) exitWith {
                                if (call _fnc_coarseRoute) then {breakTo "main"};
                                _layer2 set [7, "every way into the goal cell is blocked"]; // for the PATH_ONE_POINT event
                                [_logic,"beginLayerPath", [2, _startSubSector, (_closestSubSector select 1), _cameFromMapLayer2, _pathLayer2, _subSectorSize, true]] call MAINCLASS;
                                breakTo "main";
                            };
                        };
                    };
                } foreach _fineNeighbors;

                if (count _frontierLayer2 == 0) exitwith {
                    // Unable to complete path to goal - ran out of sectors to check
                    if (call _fnc_coarseRoute) then {breakTo "main"};
                    _layer2 set [7, "nothing left to search"]; // for the PATH_ONE_POINT event
                    [_logic,"beginLayerPath", [2, _startSubSector, (_closestSubSector select 1), _cameFromMapLayer2, _pathLayer2, _subSectorSize, true]] call MAINCLASS;
                    breakto "main";
                };
            };
        };


        if (_layer1Complete && _layer2Complete) then {
            _jobComplete = true;
            _result = _layer2 select 3;
            // On the ground: a leg through a river goes over a nearby bridge instead.
            private _caps = _procedure select 1;
            if ((_caps select 0) && {!(_caps select 4)} && {_result isEqualType []}) then {
                _result = [nil, "bridgeDetour", [_startPos, _result, _caps select 1]] call MAINCLASS;
            };
        };

        if (_jobComplete) then {
            PROFILE_SCOPE(PFFINISH, "ALiVE pathfinder: finish job")
            if (isNil {_result select 0;}) then {["Error - Undefined value in path: %1 \n%2", _layer2, _result] call Alive_fnc_Dump;};
            // for the War Room (development builds): a route between two cells that came back as one point leaves the unit where it is
            if (!isNil "ALiVE_fnc_diagEvent" && {_result isEqualType []} && {count _result == 1} && {!isNil "_startSubSector"} && {!isNil "_goalSubSector"}
                && {(_startSubSector select 0) isNotEqualTo (_goalSubSector select 0)}
                // a goal in the next cell is reached in one step, so only a goal further away is a fault
                && {(abs (((_startSubSector select 0) select 0) - ((_goalSubSector select 0) select 0)) > 1) || {abs (((_startSubSector select 0) select 1) - ((_goalSubSector select 0) select 1)) > 1}}) then {
                ["PATH", "PATH_ONE_POINT", format ["%1 route for %2 came back as one point (%3) towards %4, %5 m away", _procedure select 0, _callbackArgs param [0, ""], _layer2 param [7, "no reason recorded"], [round ((_goalSubSector select 2) select 0), round ((_goalSubSector select 2) select 1)], round (_startPos distance2D (_goalSubSector select 2))], _startPos] call ALiVE_fnc_diagEvent;
            };

            // Optional debug draw of the final computed route (gated by the
            // "Draw Paths" toggle - Eden param ALiVE_sys_profile_pathfindingDrawPaths
            // or the live admin-menu toggle, both set the global below). Off by
            // default = zero cost (the flag short-circuits before any marker is
            // made). Each path's markers are tagged with a per-call id so the next
            // draw doesn't collide.
            // Only draw/log actual routes (>= 2 nodes). A 1-node "path" means start
            // and goal share a subsector (len 0) - drawing it leaves an orphaned dot
            // with no line, and it's the bulk of completed paths (log noise too).
            if (missionNamespace getVariable ["ALiVE_pathfinding_drawPaths", false] && {_result isEqualType []} && {count _result > 1}) then {
                PROFILE_SCOPE(PFDRAW, "ALiVE pathfinder: draw route")
                private _pathMarkers = _logic get "pathDrawMarkers";
                // Colour the route by the requesting profile's side (threaded as
                // the 3rd callbackArgs element from fnc_profileEntity's findPath
                // call). Standard A3 side marker colours; unknown -> ColorUNKNOWN.
                private _drawColor = switch (toUpper (_callbackArgs param [2, "UNKNOWN"])) do {
                    case "WEST": { "ColorWEST" };   // BLUFOR
                    case "EAST": { "ColorEAST" };   // OPFOR
                    case "GUER": { "ColorGUER" };   // Independent
                    case "CIV":  { "ColorCIV"  };   // Civilian
                    default      { "ColorUNKNOWN" };
                };
                private _tag = format ["ALiVE_pf_path_%1_%2", diag_frameNo, count _pathMarkers];
                // Drop a dot at each node and collect a flat [x1,y1,x2,y2,...]
                // coordinate list for the connecting polyline.
                private _line = [];
                {
                    private _mName = format ["%1_%2", _tag, _forEachIndex];
                    private _m = createMarker [_mName, _x];
                    _m setMarkerShape "ICON";
                    _m setMarkerType "hd_dot_noShadow";
                    _m setMarkerSize [0.5, 0.5];
                    _m setMarkerColor _drawColor;
                    _m setMarkerAlpha 0.7;
                    _pathMarkers pushBack _mName;
                    _line pushBack (_x select 0);
                    _line pushBack (_x select 1);
                } forEach _result;
                // Link the nodes with a single polyline marker so the route reads
                // as a line rather than a scatter of dots. setMarkerPolyline needs
                // a flat, even-length array of >= 2 points (>= 4 numbers).
                if (count _line >= 4) then {
                    private _plName = format ["%1_line", _tag];
                    createMarker [_plName, _result select 0];
                    _plName setMarkerShape "POLYLINE";
                    _plName setMarkerPolyline _line;
                    _plName setMarkerColor _drawColor;
                    _plName setMarkerAlpha 0.8;
                    _pathMarkers pushBack _plName;
                };
                _logic set ["pathDrawMarkers", _pathMarkers];
            };

            PROFILE_SCOPE(PFCALLBACK, "ALiVE pathfinder: callback dispatch")
            [_callbackArgs,_result] spawn _callback;
            PROFILE_SCOPE_END(PFCALLBACK)

            // remove job from queue and clean up the mess we made. The cost /
            // came-from HashMaps are released by garbage collection once the job
            // data holding them is cleared below - no explicit delete needed
            // (unlike the CBA namespaces these replaced).
            PROFILE_SCOPE(PFCLEANUP, "ALiVE pathfinder: release completed job")
            _pathJobs deleteat 0;
            _currentJobData resize 0;
            _currentJob resize 0;
            PROFILE_SCOPE_END(PFCLEANUP)
            // {deleteMarker _x} foreach _debugMarkers;
            // _debugMarkers resize 0;
            // load next job data
            [_logic,"loadCurrentJobData"] call MAINCLASS;
        };

        _currentJobData set [0,false];
    };

};

PROFILE_SCOPE_END(PFOPERATION)

if (isnil "_result") then {nil} else {_result};
