#include "\x\alive\addons\mil_cqb\script_component.hpp"
SCRIPT(CQBSpawnStep);

/* ----------------------------------------------------------------------------
Function: ALiVE_fnc_CQBSpawnStep

Description:
Advances one small step of an unscheduled CQB house spawn. Engine and CBA
query commands used by individual steps remain indivisible.

Parameters:
Object - CQB module logic
Object - House at the head of the spawn queue
HashMap - Temporary progress for this spawn

Returns:
String - "running", "complete", or "failed"

Per-call batches:
Up to 256 profiles or groups within a 0.75 ms local scan budget, 64 config
classes, 16 class/position operations, 4 rooftop ray checks, up to 48 view
and 400 short footing ray checks for a static weapon, and at most one
created unit or static weapon. Scans always process at least one entry.

Author:
Jman
---------------------------------------------------------------------------- */

params ["_logic", "_house", "_context"];

private _phase = _context getOrDefault ["phase", "faction"];
private _result = "running";
private _position = getPosATL _house;

PROFILE_SCOPE(CQBSPAWNSTEP, _phase)

switch (_phase) do {
    case "faction": {
        if (_logic getVariable ["CQB_UseDominantFaction", false]) then {
            private _range = _logic getVariable ["spawnDistance", 700];
            if (!isNil {_house getVariable "staticWeapons"}) then {
                _range = _range max (_logic getVariable ["spawnDistanceStatic", 1200]);
            };
            private _fallbackRadius = 250 max _range;
            private _profiles = [];
            private _usedProfileGrid = false;
            if (!isNil "ALiVE_profileSystem") then {
                private _grid = [ALiVE_profileSystem, "spacialGridProfiles"] call ALiVE_fnc_hashGet;
                if (!isNil "_grid") then {
                    _profiles = _grid call ["findInRange", [_position, _fallbackRadius, false, true, false]];
                    _usedProfileGrid = true;
                };
            };
            if (!_usedProfileGrid && {!isNil "ALIVE_profileHandler"}) then {
                private _allProfiles = [ALIVE_profileHandler, "profiles"] call ALIVE_fnc_hashGet;
                _profiles = +(_allProfiles select 2);
            };

            _context set ["dominantFallbackRadius", _fallbackRadius];
            _context set ["dominantProfiles", _profiles];
            _context set ["dominantGroups", +allGroups];
            _context set ["dominantCursor", 0];
            _context set ["dominantNearCounts", createHashMap];
            _context set ["dominantFarCounts", createHashMap];
            _context set ["dominantNearOrder", []];
            _context set ["dominantFarOrder", []];
            _context set ["dominantOwnSkipped", 0];
            _context set ["phase", "factionProfiles"];
        } else {
            private _factions = _logic getVariable ["factions", ["OPF_F"]];
            if (_factions isEqualTo []) then {
                _result = "failed";
            } else {
                _context set ["faction", selectRandom _factions];
                _context set ["phase", "classes"];
            };
        };
    };

    case "factionProfiles": {
        private _profiles = _context get "dominantProfiles";
        private _cursor = _context get "dominantCursor";
        private _farRadius = _context get "dominantFallbackRadius";
        private _nearCounts = _context get "dominantNearCounts";
        private _farCounts = _context get "dominantFarCounts";
        private _nearOrder = _context get "dominantNearOrder";
        private _farOrder = _context get "dominantFarOrder";
        private _started = diag_tickTime;
        private _processed = 0;

        while {_cursor < count _profiles && {_processed < 256} && {_processed == 0 || {diag_tickTime - _started < 0.00075}}} do {
            private _profile = _profiles select _cursor;
            private _profilePosition = _profile select 2 select 2;
            private _distance = _profilePosition distance _position;
            if (((_profile select 2 select 5) == "entity") && {!(_profile select 2 select 1)} && {!(_profile select 2 select 30)} && {_distance < _farRadius}) then {
                private _faction = _profile select 2 select 29;
                if !(_faction in _farCounts) then {_farOrder pushBack _faction};
                _farCounts set [_faction, (_farCounts getOrDefault [_faction, 0]) + 1];
                if (_distance < 250) then {
                    if !(_faction in _nearCounts) then {_nearOrder pushBack _faction};
                    _nearCounts set [_faction, (_nearCounts getOrDefault [_faction, 0]) + 1];
                };
            };
            _cursor = _cursor + 1;
            _processed = _processed + 1;
        };

        _context set ["dominantCursor", _cursor];
        if (_cursor >= count _profiles) then {
            _context set ["dominantCursor", 0];
            _context set ["phase", "factionGroups"];
        };
    };

    case "factionGroups": {
        private _groups = _context get "dominantGroups";
        private _cursor = _context get "dominantCursor";
        private _farRadius = _context get "dominantFallbackRadius";
        private _nearCounts = _context get "dominantNearCounts";
        private _farCounts = _context get "dominantFarCounts";
        private _nearOrder = _context get "dominantNearOrder";
        private _farOrder = _context get "dominantFarOrder";
        private _started = diag_tickTime;
        private _processed = 0;

        while {_cursor < count _groups && {_processed < 256} && {_processed == 0 || {diag_tickTime - _started < 0.00075}}} do {
            private _group = _groups select _cursor;
            private _leader = leader _group;
            // A group CQB made itself is its own output, not the force holding the area: counted, one
            // garrison of the wrong faction would make the next house nearby pick that faction too.
            if (!isNull _leader && {!isNull (_leader getVariable ["ALIVE_cqb_instance", objNull])}) then {
                _context set ["dominantOwnSkipped", (_context getOrDefault ["dominantOwnSkipped", 0]) + 1];
                _leader = objNull;
            };
            if (!isNull _leader) then {
                private _distance = _position distance getPosATL _leader;
                if (_distance < _farRadius && {{isPlayer _x} count units _group < 1}) then {
                    private _grounded = (units _group) select {
                        alive _x && {
                            isNull objectParent _x ||
                            {!((objectParent _x) isKindOf "Air")} ||
                            {(objectParent _x) isKindOf "ParachuteBase"}
                        }
                    };
                    if !(_grounded isEqualTo []) then {
                        private _faction = faction _leader;
                        if !(_faction in _farCounts) then {_farOrder pushBack _faction};
                        _farCounts set [_faction, (_farCounts getOrDefault [_faction, 0]) + 1];
                        if (_distance < 250) then {
                            if !(_faction in _nearCounts) then {_nearOrder pushBack _faction};
                            _nearCounts set [_faction, (_nearCounts getOrDefault [_faction, 0]) + 1];
                        };
                    };
                };
            };
            _cursor = _cursor + 1;
            _processed = _processed + 1;
        };

        _context set ["dominantCursor", _cursor];
        if (_cursor >= count _groups) then {
            _context set ["phase", "factionSelect"];
        };
    };

    case "factionSelect": {
        private _selectWinner = {
            params ["_counts", "_order"];
            private _winner = "";
            private _bestCount = 0;
            {
                private _count = _counts get _x;
                if (_count > _bestCount && {(_x call ALiVE_fnc_factionSide) != CIVILIAN}) then {
                    _winner = _x;
                    _bestCount = _count;
                };
            } forEach _order;
            _winner
        };
        private _bestFaction = [_context get "dominantNearCounts", _context get "dominantNearOrder"] call _selectWinner;
        private _scan = "close";
        if (_bestFaction == "") then {
            _bestFaction = [_context get "dominantFarCounts", _context get "dominantFarOrder"] call _selectWinner;
            _scan = "wide";
        };

        // Which scan answered, what it counted and what won (#976): the only way to tell a house
        // garrisoned by its own neighbourhood from one that borrowed a faction from further away.
        if (_logic getVariable ["debug", false]) then {
            private _fnc_tally = {
                params ["_counts", "_order"];
                (_order apply { format ["%1 x%2", _x, _counts get _x] }) joinString ", "
            };
            private _near = [_context get "dominantNearCounts", _context get "dominantNearOrder"] call _fnc_tally;
            private _far = [_context get "dominantFarCounts", _context get "dominantFarOrder"] call _fnc_tally;
            private _own = _context getOrDefault ["dominantOwnSkipped", 0];
            private _wide = _context get "dominantFallbackRadius";
            if (_bestFaction == "") then {
                ["CQB Population: No dominant faction within %1m of house at %2 - nothing spawned, house will retry. Counted within %1m: [%3]. CQB's own groups left out: %4",
                    _wide, _position, _far, _own] call ALiVE_fnc_Dump;
            } else {
                if (_scan == "close") then {
                    ["CQB Population: Dominant faction %1 detected on close scan (250m) of house at %2. Counted within 250m: [%3]; within %4m: [%5]. CQB's own groups left out: %6",
                        _bestFaction, _position, _near, _wide, _far, _own] call ALiVE_fnc_Dump;
                } else {
                    ["CQB Population: Dominant faction %1 detected on wide scan (%2m) of house at %3 - nothing within 250m. Counted within %2m: [%4]. CQB's own groups left out: %5",
                        _bestFaction, _wide, _position, _far, _own] call ALiVE_fnc_Dump;
                };
            };
        };

        if (_bestFaction == "") then {
            _result = "failed";
        } else {
            _context set ["faction", _bestFaction];
            _context set ["phase", "classes"];
        };
    };

    case "classes": {
        private _faction = _context get "faction";
        private _units = _house getVariable ["unittypes", []];
        private _houseFaction = _house getVariable ["faction", ""];
        private _isCompiled = !isNil "ALiVE_fnc_factionCompilerIsCompiledFaction" && {[_faction] call ALiVE_fnc_factionCompilerIsCompiledFaction};

        // A house's saved list is used again only when every man on it belongs to the faction (NeisAEL,
        // 2 Nov: a CQB set to al-Nusra built one group of vanilla CSAT). A Faction Compiler faction may
        // borrow other factions' men, so its list is taken as it is
        if (!(_units isEqualTo []) && {_houseFaction == _faction} && {_isCompiled || {(_units findIf { (toLower getText (configFile >> "CfgVehicles" >> _x >> "faction")) != toLower _faction }) == -1}}) then {
            _context set ["classSource", "the house's saved list"];
            _context set ["unitClasses", +_units];
            _context set ["phase", "positions"];
        } else {
            private _blacklist = _logic getVariable ["UnitsBlackList", GVAR(UNITBLACKLIST)];
            private _cacheKey = str [_faction, _blacklist, ["winter", worldName] call BIS_fnc_inString];
            private _cache = _logic getVariable ["ALIVE_CQB_eligibleUnitCache", createHashMap];
            if (_cacheKey in _cache) then {
                private _eligible = _cache get _cacheKey;
                if (_eligible isEqualTo []) then {
                    _result = "failed";
                } else {
                    private _amount = if (GVAR(STRATEGICPLATFORMS) find typeOf _house != -1) then {1} else {ceil random (_logic getVariable ["amount", 2])};
                    private _selected = [];
                    for "_i" from 1 to _amount do {_selected pushBack selectRandom _eligible};
                    if (_selected isEqualTo []) then {
                        _result = "failed";
                    } else {
                        _house setVariable ["unittypes", _selected, true];
                        _house setVariable ["faction", _faction, true];
                        _context set ["classSource", "the module's cached list"];
                        _context set ["unitClasses", _selected];
                        _context set ["phase", "positions"];
                    };
                };
            } else {
                private _sourceFaction = _faction;
                private _compiled = [];
                private _compiledSource = false;
                if (!isNil "ALiVE_fnc_factionCompilerIsCompiledFaction" && {!isNil "ALiVE_fnc_factionCompilerGetFactionData"} && {[_faction] call ALiVE_fnc_factionCompilerIsCompiledFaction}) then {
                    private _factionData = [_faction] call ALiVE_fnc_factionCompilerGetFactionData;
                    _compiled = ([_factionData, "unitClasses", []] call ALiVE_fnc_hashGet) + ([_factionData, "vehicleClasses", []] call ALiVE_fnc_hashGet);
                    _compiledSource = true;
                    if (!isNil "ALiVE_fnc_factionCompilerGetConfigFaction") then {
                        _sourceFaction = [_faction] call ALiVE_fnc_factionCompilerGetConfigFaction;
                    };
                };

                _context set ["classCandidates", +_compiled];
                _context set ["classFaction", _sourceFaction];
                _context set ["classCacheKey", _cacheKey];
                _context set ["compiledSource", _compiledSource];
                _context set ["classSource", ["a scan of the config", "the Faction Compiler"] select _compiledSource];
                _context set ["baseEligibleCount", 0];
                if (_compiledSource) then {
                    _context set ["classCursor", 0];
                    _context set ["eligibleClasses", []];
                    _context set ["phase", "classFilter"];
                } else {
                    private _indexReady = !isNil "ALiVE_findVehicleTypeCachedFactions" && {ALiVE_findVehicleTypeCachedFactions getOrDefault [_sourceFaction, false]};
                    private _indexed = if (_indexReady && {!isNil "ALiVE_findVehicleTypeFactionIndex"}) then {ALiVE_findVehicleTypeFactionIndex getOrDefault [_sourceFaction, []]} else {[]};
                    if !(_indexed isEqualTo []) then {
                        _context set ["classSource", "the faction's class index"];
                        _context set ["classCandidates", +_indexed];
                        _context set ["classCursor", 0];
                        _context set ["eligibleClasses", []];
                        _context set ["phase", "classFilter"];
                    } else {
                        _context set ["classCursor", 1];
                        _context set ["phase", "classConfigs"];
                    };
                };
            };
        };
    };

    case "classConfigs": {
        private _cfg = configFile >> "CfgVehicles";
        private _cursor = _context get "classCursor";
        private _end = (_cursor + 63) min (count _cfg - 1);
        private _faction = _context get "classFaction";
        private _candidates = _context get "classCandidates";

        for "_i" from _cursor to _end do {
            private _entry = _cfg select _i;
            if (isClass _entry && {getText (_entry >> "faction") == _faction}) then {
                private _class = configName _entry;
                if (!(getText (_entry >> "simulation") in ["parachute", "house"]) && {(["StaticWeapon", "CruiseMissile1", "CruiseMissile2", "Chukar_EP1", "Chukar", "Chukar_AllwaysEnemy_EP1"] findIf {_class isKindOf _x}) == -1}) then {
                    _candidates pushBackUnique _class;
                };
            };
        };

        _context set ["classCursor", _end + 1];
        if (_end >= count _cfg - 1) then {
            _context set ["phase", "classMission"];
        };
    };

    case "classMission": {
        private _faction = _context get "classFaction";
        if (isClass (missionConfigFile >> "CfgFactionClasses" >> _faction)) then {
            (_context get "classCandidates") append (_faction call ALiVE_fnc_configGetFactionUnitsByGroups);
        };
        _context set ["classCursor", 0];
        _context set ["eligibleClasses", []];
        _context set ["baseEligibleCount", 0];
        _context set ["phase", "classFilter"];
    };

    case "classFilter": {
        private _candidates = _context get "classCandidates";
        private _cursor = _context getOrDefault ["classCursor", 0];
        private _end = (_cursor + 16) min count _candidates;
        private _eligible = _context getOrDefault ["eligibleClasses", []];
        private _blacklist = _logic getVariable ["UnitsBlackList", GVAR(UNITBLACKLIST)];
        private _winter = ["winter", worldName] call BIS_fnc_inString;

        for "_i" from _cursor to (_end - 1) do {
            private _class = _candidates select _i;
            private _lower = toLower _class;
            private _gm = (_lower find "gm_") >= 0;
            private _baseEligible = isClass (configFile >> "CfgVehicles" >> _class) &&
                {getNumber (configFile >> "CfgVehicles" >> _class >> "scope") >= 1} &&
                {getNumber (configFile >> "CfgVehicles" >> _class >> "TransportSoldier") >= 0} &&
                {_class isKindOf "Man"} &&
                {[_class] call ALiVE_fnc_isArmed};
            if (_baseEligible) then {
                _context set ["baseEligibleCount", (_context getOrDefault ["baseEligibleCount", 0]) + 1];
            };
            private _excluded = _class in _blacklist ||
                {_gm && {_winter != ((_lower find "_win") >= 0)}} ||
                {_gm && {(_lower find "_sf_") >= 0 || {(_lower find "_blk") >= 0} || {(_lower find "_90_") >= 0}}} ||
                {(_lower find "crew") >= 0 || {(_lower find "pilot") >= 0} || {(_lower find "officer") >= 0} || {(_lower find "police") >= 0}};
            if (_baseEligible && {!_excluded}) then {
                _eligible pushBackUnique _class;
            };
        };

        _context set ["classCursor", _end];
        _context set ["eligibleClasses", _eligible];
        if (_end >= count _candidates) then {
            if ((_context getOrDefault ["compiledSource", false]) && {(_context getOrDefault ["baseEligibleCount", 0]) == 0}) then {
                _context set ["compiledSource", false];
                _context set ["classSource", "a scan of the config"];
                _context set ["classCandidates", []];
                _context set ["classCursor", 1];
                _context set ["eligibleClasses", []];
                _context set ["phase", "classConfigs"];
            } else {
                private _cache = _logic getVariable ["ALIVE_CQB_eligibleUnitCache", createHashMap];
                _cache set [_context get "classCacheKey", +_eligible];
                _logic setVariable ["ALIVE_CQB_eligibleUnitCache", _cache];
                if (_eligible isEqualTo []) then {
                    _result = "failed";
                } else {
                    private _amount = if (GVAR(STRATEGICPLATFORMS) find typeOf _house != -1) then {1} else {ceil random (_logic getVariable ["amount", 2])};
                    private _units = [];
                    for "_i" from 1 to _amount do {_units pushBack selectRandom _eligible};
                    if (_units isEqualTo []) then {
                        _result = "failed";
                    } else {
                        _house setVariable ["unittypes", _units, true];
                        _house setVariable ["faction", _context get "faction", true];
                        _context set ["unitClasses", _units];
                        _context set ["phase", "positions"];
                    };
                };
            };
        };
    };

    case "positions": {
        // The first building of a model takes a few steps to look over for bare roofs, the next ones none
        if !(([_house, 0.002] call ALIVE_fnc_bareRoofModel) select 0) exitWith {};
        _context set ["positions", []];
        _context set ["positionCursor", 0];
        _context set ["phase", "positionEngine"];
    };

    case "positionEngine": {
        private _positions = _context get "positions";
        private _cursor = _context get "positionCursor";
        private _finished = false;
        for "_i" from 1 to 16 do {
            private _candidate = _house buildingPos _cursor;
            if (_candidate isEqualTo [0, 0, 0]) exitWith {_finished = true};
            _positions pushBack _candidate;
            _cursor = _cursor + 1;
        };
        _context set ["positionCursor", _cursor];

        if (_finished) then {
            _context set ["enginePositions", +_positions];
            // No man goes on a bare roof, and a tower takes one unless it has room for more. The roof guns
            // still look at every position (enginePositions).
            private _all = _house buildingPos -1;
            _positions = (([_house] call ALIVE_fnc_garrisonPlaces) select { _x < count _all }) apply { _all select _x };
            _context set ["positions", _positions];
            if (isNil QGVAR(HASCBAPOSITIONS)) then {
                GVAR(HASCBAPOSITIONS) = !((allMissionObjects "CBA_buildingPos") isEqualTo []);
            };
            _context set ["positionCursor", 0];
            if (GVAR(HASCBAPOSITIONS) && {!(_house isKindOf "CBA_buildingPos")}) then {
                _context set ["cbaPositions", [_house] call CBA_fnc_buildingPositions];
                _context set ["phase", "positionMerge"];
            } else {
                // a house class the mission or ALiVE lists for CQB keeps its roof places when it has no other
                if (_positions isEqualTo [] && {[_logic, "isListedHouse", _house] call ALiVE_fnc_CQB}) then { _positions append (_context get "enginePositions") };
                _context set ["shuffleCursor", count _positions - 1];
                _context set ["phase", "positionShuffle"];
            };
        };
    };

    case "positionMerge": {
        private _positions = _context get "positions";
        private _cba = _context get "cbaPositions";
        // the building's own positions come back in the CBA list, so the ones left out above aren't new spots
        private _own = _context get "enginePositions";
        private _cursor = _context get "positionCursor";
        private _end = (_cursor + 16) min count _cba;
        for "_i" from _cursor to (_end - 1) do {
            private _candidate = _cba select _i;
            if ((_positions findIf {_x distance _candidate < 0.5}) == -1 && {(_own findIf {_x distance _candidate < 0.5}) == -1}) then {_positions pushBack _candidate};
        };
        _context set ["positionCursor", _end];
        if (_end >= count _cba) then {
            if (_positions isEqualTo [] && {[_logic, "isListedHouse", _house] call ALiVE_fnc_CQB}) then { _positions append _own };
            _context set ["shuffleCursor", count _positions - 1];
            _context set ["phase", "positionShuffle"];
        };
    };

    case "positionShuffle": {
        private _positions = _context get "positions";
        private _cursor = _context get "shuffleCursor";
        private _iterations = 0;
        while {_cursor > 0 && {_iterations < 16}} do {
            private _j = floor random (_cursor + 1);
            private _value = _positions select _cursor;
            _positions set [_cursor, _positions select _j];
            _positions set [_j, _value];
            _cursor = _cursor - 1;
            _iterations = _iterations + 1;
        };
        _context set ["shuffleCursor", _cursor];
        if (_cursor <= 0) then {
            _context set ["positionCursor", 0];
            _context set ["usablePositions", []];
            _context set ["phase", "positionFilter"];
        };
    };

    case "positionFilter": {
        private _positions = _context get "positions";
        private _cursor = _context get "positionCursor";
        private _end = (_cursor + 16) min count _positions;
        private _usable = _context get "usablePositions";
        private _strategic = GVAR(STRATEGICPLATFORMS) find typeOf _house != -1;
        for "_i" from _cursor to (_end - 1) do {
            private _candidate = _positions select _i;
            if (!_strategic || {(_candidate select 2) > 1}) then {_usable pushBack _candidate};
        };
        _context set ["positionCursor", _end];
        if (_end >= count _positions) then {
            // a platform whose raised places were all left out keeps them
            if (_usable isEqualTo [] && {_strategic}) then { _usable append ((_context get "enginePositions") select { (_x select 2) > 1 }) };
            if (_usable isEqualTo [] || {!([_house] call ALiVE_fnc_isHouseEnterable)} || {(toLower typeOf _house) in (call ALIVE_fnc_garrisonBuildingBlacklist)}) then {
                _result = "failed";
            } else {
                // a building that lost places gets fewer men rather than two in one spot
                if (count _usable < count (_context get "enginePositions")) then {
                    _context set ["unitClasses", (_context get "unitClasses") select [0, count _usable]];
                };
                _context set ["phase", "group"];
            };
        };
    };

    case "group": {
        private _units = _context get "unitClasses";
        private _side = [_logic, "houseSide", [_context getOrDefault ["faction", ""], _units select 0]] call ALiVE_fnc_CQB;
        private _group = createGroup _side;
        _group setVariable ["house", _house];
        _group setVariable ["ALIVE_profileIgnore", true];
        ["guard", [_group]] call ALiVE_fnc_modConflicts;
        _house setVariable ["group", _group];
        // Retain the owned resource if the house object is deleted before the
        // controller handles a failure or module shutdown.
        _context set ["group", _group];
        _context set ["nextUnitAt", time];
        _context set ["phase", "units"];
    };

    case "units": {
        private _classes = _context get "unitClasses";

        if (_classes isequalto []) then {
            private _group = _house getVariable ["group", grpNull];
            if (isNull _group || {units _group isEqualTo []}) then {
                _result = "failed";
            } else {
                _context set ["phase", "staticInit"];
            };
        } else {
            if (time >= (_context get "nextUnitAt")) then {
                private _group = _house getVariable ["group", grpNull];

                if (isNull _group) then {
                    _result = "failed";
                } else {
                    private _unitClass = _classes deleteat 0;
                    PROFILE_SCOPE(CREATEUNIT,"createUnit")
                    private _unit = _group createUnit [_unitClass, [0,0,0], [], 0, "CAN_COLLIDE"];
                    PROFILE_SCOPE_END(CREATEUNIT)

                    if (!isNull _unit) then {
                        // a man of another side's class keeps his class's side until he joins the group again
                        if (side _unit != side _group) then { [_unit] joinSilent _group };
                        private _positions = _context get "usablePositions";
                        private _unitPosition = _positions select ((count units _group) % count _positions);
                        PROFILE_SCOPE(SETPOS,"SetPosATL")
                        _unit setPosATL [_unitPosition select 0, _unitPosition select 1, (_unitPosition select 2) + 0.4];
                        PROFILE_SCOPE_END(SETPOS)
                        _unit setVariable ["house", _house];
                        _unit setVariable ["ALIVE_profileIgnore", true];
                        _unit setVariable ["ALIVE_cqb_instance", _logic, true];
                        ["unit", [_unit]] call ALiVE_fnc_modConflicts;
                    };

                    _context set ["nextUnitAt", time + MOD(smoothSpawn)];
                };
            };
        };
    };

    case "staticInit": {
        private _existing = _house getVariable ["staticWeapons", []];
        if ({alive _x} count _existing > 0) then {
            _context set ["phase", "finalize"];
        } else {
            private _intensity = _logic getVariable ["StaticWeaponsIntensity", 0];
            private _classes = _logic getVariable ["staticWeaponsClassnames", []];
            if (_intensity <= 0 || {_classes isEqualTo []} || {random 1 >= _intensity}) then {
                _context set ["phase", "finalize"];
            } else {
                _context set ["staticPositions", +(_context get "enginePositions")];
                _context set ["staticCursor", 0];
                _context set ["staticTop", []];
                _context set ["staticWeapons", _existing];
                _context set ["createdStatics", []];
                _context set ["staticTarget", ceil _intensity];
                _context set ["phase", "staticScan"];
            };
        };
    };

    case "staticScan": {
        private _positions = _context get "staticPositions";
        private _cursor = _context get "staticCursor";
        private _end = (_cursor + 4) min count _positions;
        private _top = _context get "staticTop";
        for "_i" from _cursor to (_end - 1) do {
            private _asl = AGLToASL (_positions select _i);
            private _check = +_asl;
            _check set [2, (_check select 2) + 10];
            if (lineIntersectsSurfaces [_asl, _check] isEqualTo []) then {_top pushBack ASLToAGL _asl};
        };
        _context set ["staticCursor", _end];
        if (_end >= count _positions) then {
            _context set ["staticShuffleCursor", count _top - 1];
            _context set ["phase", "staticShuffle"];
        };
    };

    case "staticShuffle": {
        private _positions = _context get "staticTop";
        private _cursor = _context get "staticShuffleCursor";
        private _iterations = 0;
        while {_cursor > 0 && {_iterations < 16}} do {
            private _j = floor random (_cursor + 1);
            private _value = _positions select _cursor;
            _positions set [_cursor, _positions select _j];
            _positions set [_j, _value];
            _cursor = _cursor - 1;
            _iterations = _iterations + 1;
        };
        _context set ["staticShuffleCursor", _cursor];
        if (_cursor <= 0) then {
            _context set ["staticCursor", 0];
            _context set ["phase", "statics"];
        };
    };

    case "statics": {
        private _created = _context get "staticWeapons";
        private _positions = _context get "staticTop";
        private _cursor = _context get "staticCursor";
        if (count _created >= (_context get "staticTarget") || {_cursor >= count _positions}) then {
            if !(_created isEqualTo []) then {_house setVariable ["staticWeapons", _created, true]};
            _context set ["phase", "finalize"];
        } else {
            private _placement = +(_positions select _cursor);
            private _buildingPosition = getPosATL _house;
            _placement set [2, (_placement select 2) + 0.3];
            _placement = [_placement, 1.5, _placement getDir _buildingPosition] call BIS_fnc_relPos;
            // The top of a low bank, like Khe Sanh's paddy dykes, counts as a building position, but a gun made
            // there has no level footing: it rolls off and lands on its side (30 of 36 on dykes). On something
            // under 3 m high whose top isn't level under the gun, it's made on the nearest clear, flat ground
            // within 6 m instead, clear for a metre each side so it doesn't clip the bank's edge. A roof, or a
            // low bunker with a flat top, keeps its gun.
            // height above the terrain of whatever is straight below, 0 when it is the terrain itself
            private _fnc_under = {
                params ["_p", ["_ignore", objNull]];
                private _h = lineIntersectsSurfaces [AGLToASL [_p select 0, _p select 1, 6], AGLToASL [_p select 0, _p select 1, -1], _ignore, objNull, true, 1, "GEOM", "NONE"];
                if (_h isEqualTo []) exitWith { 0 };
                if (isNull ((_h select 0) select 2) && {isNull ((_h select 0) select 3)}) exitWith { 0 };
                (ASLToAGL ((_h select 0) select 0)) select 2
            };
            // [position, object to ignore]: the nearest clear, flat ground within 6 m, or []
            private _fnc_clearGround = {
                params ["_from", ["_ignore", objNull]];
                private _spot = [];
                {
                    private _r = _x;
                    {
                        private _p = if (_r == 0) then { _from } else { _from getPos [_r, _x] };
                        if (!surfaceIsWater _p && {((surfaceNormal _p) select 2) > 0.97} && {([_p, _ignore] call _fnc_under) == 0} && {[0, 90, 180, 270] findIf { ([_p getPos [1, _x], _ignore] call _fnc_under) != 0 } < 0}) exitWith { _spot = [_p select 0, _p select 1, 0.1] };
                    } forEach ([[0], [0, 45, 90, 135, 180, 225, 270, 315]] select (_r > 0));
                    if (_spot isNotEqualTo []) exitWith {};
                } forEach [0, 2, 3, 4, 6];
                _spot
            };
            private _bank = [_placement] call _fnc_under;
            private _onBank = _bank > 0.15 && {_bank < 3} && {[0, 90, 180, 270] findIf { abs (([_placement getPos [1, _x]] call _fnc_under) - _bank) > 0.2 } >= 0};
            if (_onBank) then {
                private _spot = [_placement] call _fnc_clearGround;
                if (_spot isNotEqualTo []) then { _placement = _spot };
            };
            // Anywhere else it stands on a level bit of floor clear of walls, and is let down from 0.3 m: dropped from
            // about a metre up, against a parapet or a step, about a quarter of them tipped over (#1321)
            private _floor = if (_onBank) then { [] } else { [_logic, "staticWeaponSpot", [_house, _positions select _cursor]] call ALiVE_fnc_CQB };
            private _pulled = _placement;
            if (_floor isNotEqualTo []) then { _placement = ASLToAGL _floor };
            // Facing out from the building when it can see that way, else the nearest way round that it can. With a wall
            // or parapet in front of it whichever way it faces, the next position is tried instead (#1321).
            private _class = selectRandom (_logic getVariable ["staticWeaponsClassnames", []]);
            private _facing = [_logic, "staticWeaponView", [_class, _placement, _buildingPosition getDir _placement]] call ALiVE_fnc_CQB;
            // no view from there: the spot straight in from the position may still have one
            if (_facing < 0 && {_floor isNotEqualTo []}) then {
                _floor = [];
                _placement = _pulled;
                _facing = [_logic, "staticWeaponView", [_class, _placement, _buildingPosition getDir _placement]] call ALiVE_fnc_CQB;
            };
            private _weapon = if (_facing < 0) then { objNull } else { createVehicle [_class, _placement, [], 0, "CAN_COLLIDE"] };
            if (!isNull _weapon) then {
                _weapon setDir _facing;
                if (_floor isEqualTo []) then { _weapon setPos _placement } else { _weapon setPosASL (_floor vectorAdd [0, 0, 0.3]) };
                // Its weight goes down to its feet: the RHS DShKM is so top-heavy it fell over on flat ground too
                if (!_onBank) then {
                    private _mass = getCenterOfMass _weapon;
                    _weapon setCenterOfMass [_mass select 0, _mass select 1, ((boundingBoxReal _weapon) select 0 select 2) + 0.15];
                };
                // For its first 15 seconds a gun moved off a bank that tips over anyway is stood level again,
                // facing the same way, on clear ground near where it lies (or where it lies, when there is none)
                if (_onBank) then {
                    [_weapon, _facing, _fnc_under, _fnc_clearGround] spawn {
                        params ["_gun", "_dir", "_fnc_under", "_fnc_clearGround"];
                        {
                            sleep _x;
                            if (isNull _gun || {!alive _gun}) exitWith {};
                            if (((vectorUp _gun) select 2) < 0.94 && {local _gun}) then {
                                private _spot = [getPosATL _gun, _gun] call _fnc_clearGround;
                                _gun setVelocity [0, 0, 0];
                                if (_spot isNotEqualTo []) then { _gun setPosATL _spot };
                                _gun setVectorUp [0, 0, 1];
                                _gun setDir _dir;
                            };
                        } forEach [1, 2, 3, 4, 5];
                    };
                };
                // "holdGunCrew" in fnc_CQB.sqf keeps the men who man it on the server
                _weapon setVariable ["ALiVE_CQB_roofGun", true];
                _created pushBack _weapon;
                (_context get "createdStatics") pushBack _weapon;
                _house setVariable ["staticWeapons", _created, true];
            };
            _context set ["staticCursor", _cursor + 1];
        };
    };

    case "finalize": {
        private _group = _house getVariable ["group", grpNull];
        if (isNull _group || {units _group isEqualTo []}) then {
            _result = "failed";
        } else {
            PROFILE_SCOPE(CQBFINALIZEREGISTRATION,"CQB finalize: registration")
            [_logic, "addGroup", [_house, _group]] call ALiVE_fnc_CQB;
            PROFILE_SCOPE_END(CQBFINALIZEREGISTRATION)
            if (isNull _group || {!((_house getVariable ["group", grpNull]) isEqualTo _group)}) then {
                _result = "failed";
            } else {
                // Said, so the cause shows in the log: a group on another side than its faction's
                private _fClass = configFile >> "CfgFactionClasses" >> (_context getOrDefault ["faction", ""]);
                if (isClass _fClass && {getNumber (_fClass >> "side") in [0, 1, 2, 3]} && {side _group != ([east, west, resistance, civilian] select getNumber (_fClass >> "side"))}) then {
                    ["CQB [%1] - Warning a group at %2 was built for %3 but is on side %4: %5, picked from %6", _logic getVariable ["id", ""], mapGridPosition _house,
                        _context get "faction", side _group, (units _group) apply { typeOf _x }, _context getOrDefault ["classSource", "an unknown source"]] call ALiVE_fnc_dumpR;
                };
                PROFILE_SCOPE(CQBFINALIZEHOOKS,"CQB finalize: hooks")
                private _hookSource = _logic getVariable ["onEachSpawn", ""];
                if (_hookSource != "") then {
                    private _cachedHook = _logic getVariable ["ALIVE_CQB_onEachSpawnCode", ["", {}]];
                    if ((_cachedHook select 0) != _hookSource) then {
                        _cachedHook = [_hookSource, compile _hookSource];
                        _logic setVariable ["ALIVE_CQB_onEachSpawnCode", _cachedHook];
                    };
                    private _hook = _cachedHook select 1;
                    private _once = _logic getVariable ["onEachSpawnOnce", true];
                    {
                        if (!_once || {!(_x getVariable ["ALIVE_hookFired", false])}) then {
                            _x setVariable ["ALIVE_hookFired", true];
                            // The faction is the one the group was built for, kept on the house: the
                            // soldiers never carry one, so reading theirs always handed over "".
                            [_x, _x getVariable ["profileID", ""], side group _x, _house getVariable ["faction", ""]] spawn _hook;
                        };
                    } forEach units _group;
                };
                PROFILE_SCOPE_END(CQBFINALIZEHOOKS)

                private _chance = _logic getVariable ["CQB_patrol_chance", 0.30];
                if (random 1 <= _chance) then {
                    private _minDistance = _logic getVariable ["CQB_patrol_mindist", 50];
                    private _maxDistance = _logic getVariable ["CQB_patrol_maxist", 100];
                    PROFILE_SCOPE(CQBFINALIZEPATROL,"CQB finalize: patrol request")
                    [
                        _group,
                        getPos leader _group,
                        _minDistance + random (_maxDistance - _minDistance),
                        [3, 7] call BIS_fnc_randomInt,
                        "MOVE",
                        _logic getVariable ["CQB_patrol_behaviour", "SAFE"],
                        "YELLOW",
                        _logic getVariable ["CQB_patrol_speed", "LIMITED"],
                        "STAG COLUMN",
                        "_module = this getVariable ['ALIVE_cqb_instance', objNull]; _chance = if (isNull _module) then {0.3} else {_module getVariable ['CQB_patrol_searchchance', 0.3]}; if (random 1 <= _chance) then {_group = group this; if (!isNull this && {alive this} && {!isNull _group} && {!((units _group) isEqualTo [])}) then {[_group] call ALIVE_fnc_searchNearby}};",
                        [
                            _logic getVariable ["CQB_patrol_minwaittime", 0],
                            _logic getVariable ["CQB_patrol_midwaittime", 15],
                            _logic getVariable ["CQB_patrol_maxwaittime", 30]
                        ]
                    ] call ALIVE_fnc_taskPatrol;
                    PROFILE_SCOPE_END(CQBFINALIZEPATROL)
                } else {
                    [_logic, "holdGunCrew", _group] call ALiVE_fnc_CQB;
                    private _fsm = "\x\alive\addons\mil_cqb\HousePatrol.fsm";
                    PROFILE_SCOPE(CQBFINALIZEFSM,"CQB finalize: FSM")
                    private _handle = [_logic, leader _group, 50, true, 60] execFSM _fsm;
                    (leader _group) setVariable ["FSM", [_handle, _fsm], true];
                    PROFILE_SCOPE_END(CQBFINALIZEFSM)
                };
                _result = "complete";
            };
        };
    };

    default {_result = "failed"};
};

PROFILE_SCOPE_END(CQBSPAWNSTEP)

_result
