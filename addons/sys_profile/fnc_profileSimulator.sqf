#include "\x\ALiVE\addons\sys_profile\script_component.hpp"
SCRIPT(profileSimulator);

/* ----------------------------------------------------------------------------
Function: ALiVE_fnc_profileSimulator

Description:
Simulates profile movement and combat

Notes:
    - Simulate up to 4 profiles per frame
    - Once all profiles have been simulated once, simulation will shift to profile attacks
    - Simulate up to 3 attacks per frame
    - Once all profile attacks have been simulated once, simulation will shift back to profile movement

    - Each profile and attack will store it's time of last simulation
    - To simulate profiles regardless of time passed between simulations, subtract the time of last simulation from the current time
      Multiply the resulting value by any anything that relates to time, such as distance moved or damage dealt

Parameters:

Returns:

Examples:
(begin example)
[] call ALiVE_fnc_profileSimulator;
(end)

See Also:
profileHandler
profileCombatHandler
profileAttack

Author:
ARJay
Highhead
SpyderBlack723
Jman
---------------------------------------------------------------------------- */

if (ALiVE_isGamePaused) exitWith {};

private _simulationTime = ALiVE_simulationTime;

// parse CBA perFrameHandler arguments
//_this = _this select 0;


([MOD(profileSystem), [
    "debug",
    "paused",
    "profilesToSim",
    "simulatingAttacks"
]] call ALiVE_fnc_hashGetMany) params [
    "_debug",
    "_profileSystemPaused",
    "_profilesToSim",
    "_simAttacks"
];

private _combatRange = [MOD(profileCombatHandler),"combatRange"] call ALiVE_fnc_hashGet;
private _profilesById = [MOD(profileHandler),"profilesById"] call ALiVE_fnc_hashGet;

// A spawned group moves the profiles of the vehicles it commands to where its leader is. A crew that had got out
// on foot then dragged its parked vehicle's profile along behind it (400 m away in a test), and when a player
// drove that vehicle off, its profile stayed with the crew on foot, 222 m from the vehicle. While the leader
// rides in one of the group's vehicles nothing changes. When the leader is in none of
// them, on foot or in another vehicle, each spawned vehicle's profile stays with the vehicle itself and the
// group's own profile follows the leader.
private _fnc_moveSpawnedCrew = {
    params ["_profile", "_leader", "_vehicleIDs"];
    private _ride = vehicle _leader;
    private _vehicleProfiles = (_vehicleIDs apply { _profilesById get _x }) select { !isNil "_x" };
    if (_ride == _leader || {(_vehicleProfiles findIf { (_x select 2 select 10) == _ride }) < 0}) then {
        // also on foot, a vehicle not spawned (no object) still goes with the group, as before
        {
            private _object = _x select 2 select 10;
            if (isNull _object) then {
                [_x,"position", getPosATL _ride] call ALiVE_fnc_profileVehicle;
            } else {
                [_x,"position", getPosATL _object] call ALiVE_fnc_profileVehicle;
            };
        } forEach _vehicleProfiles;
        [_profile,"position", getPosATL _ride] call ALiVE_fnc_profileEntity;
        [_profile,"mergePositions"] call ALiVE_fnc_profileEntity;
    } else {
        private _newPosition = getPosATL _ride;
        {
            [_x,"position", _newPosition] call ALiVE_fnc_profileVehicle;
            [_x,"mergePositions"] call ALiVE_fnc_profileVehicle;
        } forEach _vehicleProfiles;
    };
};

if (_profilesToSim isEqualTo []) then {
    private _profilesByType = [MOD(profileHandler),"profilesByType"] call ALiVE_fnc_hashGet;
    private _entities = [_profilesByType,"entity"] call ALiVE_fnc_hashGet;
    _profilesToSim append _entities;

    // A spawned vehicle that no profiled group commands (driven by a player's own AI, say) has nothing
    // above that moves its profile, which stayed where it spawned. Once the players were a spawn radius
    // from that spot the vehicle was put away from under its crew. Its profile now follows the vehicle.
    // The same when the group that commands it rides in none of its vehicles (its crew got out and a player
    // drove it off): the group stood still, nothing moved the profile, and it stayed 222 m behind in a test.
    // A group riding in one of its vehicles (a convoy's lead car) still moves them all, as before.
    {
        private _vehicleProfile = _profilesById get _x;
        if (!isNil "_vehicleProfile") then {
            private _data = _vehicleProfile select 2;
            if ((_data select 1) && {
                (_data select 8) findIf {
                    private _commander = _profilesById get _x;
                    !isNil "_commander" && {
                        private _ride = vehicle (_commander select 2 select 10);
                        (_commander select 2 select 8) findIf {
                            private _own = _profilesById get _x;
                            !isNil "_own" && {(_own select 2 select 10) == _ride}
                        } >= 0
                    }
                } < 0
            }) then {
                private _object = _data select 10;
                if (!isNull _object && {alive _object}) then {
                    private _newPosition = getPosATL _object;
                    if ((_newPosition distance (_data select 2)) > 10) then {
                        [_vehicleProfile,"position", _newPosition] call ALiVE_fnc_profileVehicle;
                    };
                };
            };
        };
    } forEach ([_profilesByType,"vehicle",[]] call ALiVE_fnc_hashGet);

    _simAttacks = true;
    [MOD(profileSystem),"simulatingAttacks", true] call ALiVE_fnc_hashSet;

};

if (!_simAttacks) then {
    PROFILE_SCOPE(PROFILEMOVEMENT, "ALiVE profileSimulator: profile movement")

    ([MOD(profileSystem), [
        "speedModifier",
        "seaTransport",
        "pathfinding",
        "spacialGridProfiles"
    ]] call ALiVE_fnc_hashGetMany) params [
        ["_speedModifier", 1],
        ["_seaTransportMode", "auto"],
        ["_pathfindingEnabled", false],
        "_spacialGridProfiles"
    ];

    _seaTransportMode = toLower _seaTransportMode;
    private _boatsEnabled = _seaTransportMode != "never";
    private _enemySidesBySide = createHashMap;
    // enemy groups waiting for a place under the Active Limiter that are on their way to a player (#1393)
    private _approachHold = missionNamespace getVariable ["ALiVE_approachHold",createHashMap];

    // find profile to sim
    // sim up to 4 profiles per frame

    for "_i" from 0 to 3 do {

        if (_profilesToSim isEqualTo []) exitwith {};

        PROFILE_SCOPE(PROFILERETRIEVE, "Retrieve Profile")
        private "_profile";

        while {isnil "_profile" && !(_profilesToSim isEqualTo [])} do {
            _profile = _profilesById get (_profilesToSim select 0);
            _profilesToSim deleteat 0;
        };
        PROFILE_SCOPE_END(PROFILERETRIEVE)

        if (!isnil "_profile") then {
            PROFILE_SCOPE(PROFILESIM, "ALiVE profileSimulator: profile simulation")

            if (!_profileSystemPaused) then {
                // begin sim

                ([_profile, ["locked","combat","timeLastSim"]] call ALiVE_fnc_hashGetMany) params [
                    ["_locked", false],
                    ["_combat", false],
                    ["_timeLastSim", -1]
                ];

                // -1 is a profile that has never been simulated: either freshly
                // created, or out of a save written before the field was declared.
                // Anything that is not a sane number lands here too, deliberately.
                // Its first step has to be worth almost nothing rather than the whole
                // elapsed mission, because the difference below drives how far a
                // profile moves and how much damage it takes.
                if (!(_timeLastSim isEqualType 0) || {_timeLastSim < 0}) then {
                    _timeLastSim = _simulationTime - 0.001;
                };

                // only sim if profile is not locked or in combat
                // locked entities could be spawning/despawning or other

                if (!_locked && !_combat) then {

                    private _simModifier = _simulationTime - _timeLastSim;

                    // gather info on this profile

                    private _profilePosition = _profile select 2 select 2;
                    private _isPlayer = _profile select 2 select 30;
                    // Some profiles are SHORTER than one built today, and reading
                    // this field by its position then runs off the end of the
                    // array and takes the rest of the tick with it. Reported from
                    // a running mission as "38 elements provided, 40 expected",
                    // on a load after a scheduled dedicated restart. Absent counts
                    // as pending, which is what a fresh profile starts as, so a
                    // short one gets its scan rather than quietly losing it.
                    //
                    // WHERE THE SHORT ONE COMES FROM IS NOT KNOWN. Every path that
                    // builds a profile goes through profileEntity init, which sets
                    // the full list, and the persistence import rebuilds that way
                    // too rather than registering the saved hash. A vehicle profile
                    // is a different length again. So rather than guess, this says
                    // what it found: the id, what it thinks it is, how long it
                    // actually is and the last keys it carries, which together name
                    // the missing fields and point at whatever made it. Once per
                    // profile, so a mission with many of them says so once each.
                    //
                    // All of that sits inside the short branch. The cost on the
                    // normal path is one count and one string compare.
                    private _values = _profile select 2;
                    // The test is the KEY at that position, not the length, because
                    // a length check is not safe here. A hashSet of a field the array
                    // does not carry APPENDS it, and this function writes two that a
                    // short profile is missing: combatScanPending below, and
                    // timeLastSim, which is not in the declared field list at all and
                    // so gets appended to every entity profile on its first tick. A
                    // 38-value profile therefore climbs to exactly 40 during tick one
                    // with combatScanPending at 38 and timeLastSim at 39. From tick
                    // two a length check waves it through, reads index 39, and gets a
                    // number, which is where "Error ||: Type Number, expected Bool"
                    // further down this function came from. Measured: 347 of those in
                    // 40 seconds from one short profile, none once this reads the key.
                    private _keys = _profile select 1;
                    private _combatScanPending = if (count _keys > 39
                        && {(_keys select 39) isEqualTo "combatScanPending"}) then {
                        _values select 39
                    } else {
                        if (isNil "ALiVE_profileShortReported") then {
                            ALiVE_profileShortReported = createHashMap;
                        };
                        private _pid = [_profile, "profileID", "(none)"] call ALiVE_fnc_hashGet;
                        if !(_pid in ALiVE_profileShortReported) then {
                            ALiVE_profileShortReported set [_pid, true];
                            private _tail = [];
                            for "_i" from ((count _keys) - 4) to ((count _keys) - 1) do {
                                if (_i >= 0) then { _tail pushBack (_keys select _i) };
                            };
                            ["SYS PROFILE - profile %1 does not carry combatScanPending where it is expected: %2 values, type %3, last keys %4. Its combat scan is treated as pending. Please report this line, it names what built it.",
                                _pid, count _values, [_profile, "type", "(none)"] call ALiVE_fnc_hashGet, _tail] call ALiVE_fnc_dump;
                        };
                        true
                    };
                    private _profileMoved = false;

                    // determine if entity occupies a vehicle
                    private _vehiclesInCommandOf = _profile select 2 select 8;
                    private _vehiclesInCargoOf = _profile select 2 select 9;

                    private _vehicleCommander = false;
                    private _isAir = false;

                    PROFILE_SCOPE(VEHICLECOMMANDCHECK, "Determine profile vehicle commander status")
                    if !(_vehiclesInCommandOf isEqualTo []) then {
                        _vehicleCommander = true;

                        // determine if vehicles is a moving air unit
                        {
                            private _vehicle = _profilesById get _x;

                            // if engineOn and vehicleClass is air vehicle
                            if (!isnil "_vehicle" && {(_vehicle select 2 select 15)} && {(_vehicle select 2 select 11) isKindOf "Air"}) then {
                                _isAir = true;
                            };
                        } foreach _vehiclesInCommandOf;
                    };
                    PROFILE_SCOPE_END(VEHICLECOMMANDCHECK)

                    private _vehicleCargo = _vehiclesInCargoOf isNotEqualTo [];

                    // Scan for virtual combat only after an inactive profile has moved.
                    // Position setters update the spatial grid, so this sees the new location.
                    PROFILE_SCOPE(SCANFORCOMBATDEFINITION, "Defining _scanForCombat")
                    private _scanForCombat = {
                        PROFILE_SCOPE(COMBATSCAN, "ALiVE profileSimulator: combat scan")
                        // A profile protected until a time (simProtectUntil, set on C2ISTAR task waves) neither
                        // starts a fight here nor is picked as a target below, so a wave isn't fought and lost as
                        // virtual groups before players are near enough for it to spawn.
                        if (!_vehicleCargo && !_isPlayer && !_isAir && !_combat && {([_profile, "simProtectUntil", -1] call ALiVE_fnc_hashGet) <= time}) then {
                            // get enemy sides
                            private _side = _profile select 2 select 3;
                            private _sidesEnemy = _enemySidesBySide getOrDefaultCall [_side, {
                                private _sideObj = [_side] call ALiVE_fnc_sideTextToObject;
                                private _computedEnemySides = [];

                                if (_sideObj getfriend east < 0.6) then {_computedEnemySides pushback "EAST"};
                                if (_sideObj getfriend west < 0.6) then {_computedEnemySides pushback "WEST"};
                                if (_sideObj getfriend resistance < 0.6) then {_computedEnemySides pushback "GUER"};

                                _computedEnemySides
                            }, true];

                            private _nearEnemies = [];
                            if !(_sidesEnemy isEqualTo []) then {
                                private _combatPosition = _profile select 2 select 2;
                                _nearEnemies = _spacialGridProfiles call ["findCombatTargets", [_combatPosition,_combatRange,_sidesEnemy]];
                                _nearEnemies = _nearEnemies select {
                                    private _target = _profilesById get _x;
                                    isNil "_target" || {([_target, "simProtectUntil", -1] call ALiVE_fnc_hashGet) <= time}
                                };
                            };

                            if !(_nearEnemies isEqualTo []) then {
                                private _profileID = _profile select 2 select 4;

                                private _profileAttack = [nil,"create", [(_profile select 2 select 2),_profileID,_nearEnemies,_side]] call ALiVE_fnc_profileAttack;
                                private _attackID = [MOD(profileCombatHandler),"addAttack", _profileAttack] call ALiVE_fnc_profileCombatHandler;

                                if (!isnil "_attackID") then {
                                    //["%1 begins attacking %2", _profileID, _nearEnemies] call ALiVE_fnc_Dump;
                                    _combat = true;
                                    [_profile, [
                                        ["combat", true],
                                        ["attackID", _attackID]
                                    ]] call ALiVE_fnc_hashSetMany;

                                    // Queue a scan for each found profile instead of creating an
                                    // immediate reciprocal attack. It will decide whether to attack
                                    // when its own scheduled profile simulation runs.
                                    {
                                        private _foundProfile = _profilesById get _x;
                                        if (!isnil "_foundProfile") then {
                                            [_foundProfile,"combatScanPending",true] call ALiVE_fnc_hashSet;
                                        };
                                    } forEach _nearEnemies;
                                };
                            };
                        };
                        PROFILE_SCOPE_END(COMBATSCAN)
                    };
                    PROFILE_SCOPE_END(SCANFORCOMBATDEFINITION)

                    private _waypoints = _profile select 2 select 16;
                    
                    if (!_isPlayer && !_vehicleCargo && !_combat) then {
                        if (!(_waypoints isEqualTo [])) then {
                            // profile has waypoints

                            private _active = _profile select 2 select 1;
                            if (!_active) then {
                                PROFILE_SCOPE(INACTIVEWAYPOINT, "ALiVE profileSimulator: inactive waypoint")

                                // profile is not spawned, simulate movement
                                PROFILE_SCOPE(INACTIVEWAYPOINTPLAN, "ALiVE profileSimulator: inactive waypoint planning")

                                private _activeWaypoint = _waypoints select 0;
                                ([_activeWaypoint, [
                                    "position",
                                    "completionRadius",
                                    "statements",
                                    "speed",
                                    "type",
                                    "name"
                                ]] call ALiVE_fnc_hashGetMany) params [
                                    "_destination",
                                    "_completionRadius",
                                    "_statements",
                                    "_waypointSpeed",
                                    "_waypointType",
                                    ["_waypointName",""]
                                ];
                                private _distanceToWaypoint = _profilePosition distance2D _destination;

                                private _speedPerSecondArray = _profile select 2 select 22;
                                private _speedPerSecond = _speedPerSecondArray select 1;

                                switch (_waypointSpeed) do {
                                    case "LIMITED": {_speedPerSecond = _speedPerSecondArray select 0};
                                    case "NORMAL":  {_speedPerSecond = _speedPerSecondArray select 1};
                                    case "FULL":    {_speedPerSecond = _speedPerSecondArray select 2};
                                };

                                private _direction = 0;
                                private _moveDistance = _speedPerSecond * _simModifier * _speedModifier * accTime;

                                private _navalRoute = _waypointName == "pathfound:naval";
                                // Naval bends must be reached before moving onto the next leg.
                                // Random standoff and early completion can cut through a river bank.
                                if (_navalRoute) then {
                                    _moveDistance = (_moveDistance max 0) min _distanceToWaypoint;
                                } else {
                                    if (_moveDistance > _distanceToWaypoint) then {
                                        _moveDistance = _distanceToWaypoint - (random (_completionRadius * 0.7));
                                    };
                                };

                                // It doesn't walk up to the player while it is virtual: near them it stops until it has its place, a
                                // matter of seconds as a rule. A step that takes it no nearer is free
                                private _hold = _approachHold getOrDefault [_profile select 2 select 4,[]];
                                if (_hold isNotEqualTo []) then {
                                    private _next = (_profilePosition getPos [_moveDistance, _profilePosition getDir _destination]) distance2D (_hold select 0);
                                    if (_next < (_hold select 1) && {_next < _profilePosition distance2D (_hold select 0)}) then { _moveDistance = 0 };
                                };

                                if (!isnil "_profilePosition" && {!(_profilePosition isEqualTo [])} && {!isnil "_destination"}) then {

                                    // add z-index since some profiles dont one defined
                                    if ((count _profilePosition) == 2) then {
                                        _profilePosition pushBack 0;
                                    };

                                    if ((count _destination) == 2) then {
                                        _destination pushBack 0;
                                    };

                                    private _newPosition = _profilePosition;
                                    private _executeStatements = false;
                                    private _handleWPcomplete = {};
                                    // A statement copied from a real waypoint (CBA's search tasks, a mission's own) is written
                                    // for the engine, which sets this and thisList. Run here while the group is virtual, both are
                                    // nil: CBA's building search was handed nil and threw script errors (#1172). Such a condition
                                    // counts as met and such an action is left for the engine
                                    // Whole words only, outside quoted text: _this, thisTrigger or a hint that says "this" are not it
                                    private _fnc_engineOnly = {
                                        private _out = [];
                                        private _q = -1;
                                        {
                                            if (_q < 0) then {
                                                if (_x in [34, 39]) then { _q = _x; _out pushBack 32 } else { _out pushBack _x };
                                            } else {
                                                if (_x == _q) then { _q = -1 };
                                            };
                                        } forEach (toArray (toLower _this));
                                        private _words = (toString _out) splitString (" ;,.()[]{}!=<>+-*/&|#^%:" + toString [9, 10, 13]);
                                        "this" in _words || {"thislist" in _words}
                                    };

                                    switch (_waypointType) do {
                                        case "CYCLE" : {
                                            _direction = _profilePosition getDir _destination;
                                            _newPosition = _profilePosition getPos [_moveDistance, _direction];
                                            // the loop starts again: the waypoints done this lap go back on the route and
                                            // the done list empties. Read and clear them on the profile itself, as the
                                            // list pushed to below lives only inside that if block.
                                            _handleWPcomplete = {
                                                _waypoints append (_profile select 2 select 17);
                                                [_profile, "waypointsCompleted", []] call ALIVE_fnc_hashSet;
                                            };
                                        };
                                        default {
                                            //Default MOVE command for all other types
                                            _direction = _profilePosition getDir _destination;
                                            _newPosition = _profilePosition getPos [_moveDistance, _direction];
                                            _handleWPcomplete = {};
                                        };
                                    };

                                    // getPos above returns AGL
                                    if (surfaceIsWater _newPosition) then {
                                        _newPosition = ASLtoATL _newPosition;
                                    };

                                    // if distance to wp destination is within completion radius
                                    // mark waypoint as complete
                                    private _arrived = if (_navalRoute) then {
                                        (_newPosition distance2D _destination) <= 0.01
                                    } else {
                                        _distanceToWaypoint <= (_moveDistance * 2)
                                    };
                                    if (_arrived) then {
                                        private _waypointComplete = true;
                                        if (count _statements > 0) then {
                                            private _waypointCondition = _statements select 0;
                                            private _waypointConditionSatisfied = if (_waypointCondition call _fnc_engineOnly) then { true } else { call compile _waypointCondition }; // TODO; Fix after https://github.com/ALiVEOS/ALiVE.OS/issues/582

                                            if (!_waypointConditionSatisfied) then { _waypointComplete = false };
                                        };

                                        if (_waypointComplete) then {
                                            private _isCycling = _profile select 2 select 25;
                                            if (_isCycling) then {
                                                private _waypointsCompleted = _profile select 2 select 17;
                                                _waypointsCompleted pushback _activeWaypoint;
                                            };

                                            _waypoints deleteat 0;

                                            call _handleWPcomplete;
                                            if (count _statements > 0) then {_executeStatements = true;}; // Fix for "empty string" error below - only works if _statements was set to "" or []
                                        };
                                    };
                                    if (_vehicleCommander) then {
                                        PROFILE_SCOPE(INACTIVEVEHICLEMOVE, "ALiVE profileSimulator: inactive vehicle movement")
                                        // move vehicles that profile is in
                                        [_profile,"hasSimulated", true] call ALiVE_fnc_hashSet;

                                        {
                                            private _vehicleProfile = _profilesById get _x;

                                            if (!isnil "_vehicleProfile") then {
                                                // turn engineOn virtually
                                                // move all entities within the vehicle
                                                // set the vehicle position and merge all assigned entities positions

                                                [_vehicleProfile,"hasSimulated", true] call ALiVE_fnc_hashSet;
                                                [_vehicleProfile,"engineOn", true] call ALiVE_fnc_profileVehicle;
                                                if !((_vehicleProfile select 2 select 2) isEqualTo _newPosition) then {
                                                    [_vehicleProfile,"position", _newPosition] call ALiVE_fnc_profileVehicle;
                                                    [_vehicleProfile,"mergePositions"] call ALiVE_fnc_profileVehicle;
                                                    _profileMoved = true;
                                                };
                                                [_vehicleProfile,"direction", _direction] call ALiVE_fnc_profileVehicle;

                                                // if profile is in boat, and is no longer on water
                                                // remove boat

                                                private _boat = [_profile,"boat"] call ALiVE_fnc_hashGet;
                                                // An order can reach a group while its boat is in the shallows, and the new route can't start
                                                // there: it leaves the boat and that route and wades on (F754)
                                                private _boatStuck = _pathfindingEnabled && {!isnil "_boat"} && {_navalRoute}
                                                    && {_statements isEqualType []} && {(_statements param [0,""]) isEqualTo "false"}
                                                    && {!([_profilePosition,_profilePosition,[missionNamespace getVariable ["ALiVE_pathfinding_seaLevel",0],
                                                        (missionNamespace getVariable ["ALiVE_pathfinding_navalDepth",1]) max 0.1,
                                                        (missionNamespace getVariable ["ALiVE_pathfinding_navalClearance",2.5]) max 0]] call ALiVE_fnc_pathfinderNavalSegment)};
                                                if (_boatsEnabled && {!isnil "_boat"} && {_boatStuck || {!surfaceIsWater _profilePosition}}) then {
                                                    private _boatProfileID = _boat select 0;
                                                    private _boatProfile = _profilesById get _boatProfileID;

                                                    if (isnil "_boatProfile") then {
                                                        if (_debug) then {["Profile Simulator _boatProfile is nil _profile is %1",_profile] call ALiVE_fnc_dumpR};
                                                    } else {
                                                        private _profileID = [_profile,"profileID", "no-ID"] call ALiVE_fnc_hashGet;
                                                        private _boatID = [_boatProfile,"profileID", "no-ID"] call ALiVE_fnc_hashGet;

                                                        if (_debug) then {["Profile Simulator is removing boat %1 from entity profile %2", _boatID, _profileID] call ALiVE_fnc_dump};

                                                        if (_boatStuck || {count _waypoints > 1}) then {_waypoints deleteAt 0};

                                                        [_profile,_boatProfile] call ALiVE_fnc_removeProfileVehicleAssignment;
                                                        [MOD(profileHandler),"unregisterProfile", _boatProfile] call ALiVE_fnc_profileHandler;
                                                    };

                                                    [_profile,"boat"] call ALiVE_fnc_hashRem;
                                                };
                                            };
                                        } forEach _vehiclesInCommandOf;
                                        PROFILE_SCOPE_END(INACTIVEVEHICLEMOVE)
                                    } else {
                                        PROFILE_SCOPE(INACTIVEENTITYMOVE, "ALiVE profileSimulator: inactive entity movement")
                                        // assign a boat to entities if on water

                                        private _isSeaTravel = if (_pathfindingEnabled) then {
                                            // layer1SeaTravelCheck returns false on a land-search budget timeout (#936,
                                            // 4736c6ef); on a large landmass that hides a genuine cross-water objective, so
                                            // OR-in the straight-line crossesSea fallback. Origin is _profilePosition (the
                                            // group's real position -- the prior undefined _position defaulted the check to
                                            // map corner [0,0,0]). (#943)
                                            {
                                                ([Alive_pathfinder,"layer1SeaTravelCheck",[_profilePosition,_destination]] call Alive_fnc_pathfinder)
                                                || {[_profilePosition,_destination] call ALiVE_fnc_crossesSea}
                                            }
                                        } else {
                                            {[_profilePosition,_destination] call ALiVE_fnc_crossesSea;}
                                        };
                                        // The boat's route is worked out from here and needs water a boat can use: given one in 0.3 m of
                                        // water, a group had a route that couldn't start and stood there for good. Until it's deep
                                        // enough the group wades on (F754)
                                        private _boatFloats = {
                                            !_pathfindingEnabled || {
                                                [_profilePosition,_newPosition,[missionNamespace getVariable ["ALiVE_pathfinding_seaLevel",0],
                                                    (missionNamespace getVariable ["ALiVE_pathfinding_navalDepth",1]) max 0.1,
                                                    (missionNamespace getVariable ["ALiVE_pathfinding_navalClearance",2.5]) max 0]] call ALiVE_fnc_pathfinderNavalSegment
                                            }
                                        };
                                        // one that has a boat keeps it either way: the branch below takes it away
                                        private _hasBoat = !isnil {[_profile,"boat"] call ALiVE_fnc_hashGet};
                                        if (_boatsEnabled && {surfaceIsWater _profilePosition} && {surfaceIsWater _newPosition} && {_hasBoat || {call _boatFloats}} && {call _isSeaTravel}) then {
                                            if (isnil {[_profile,"boat"] call ALiVE_fnc_hashGet}) then {
                                                private _unitPositions = _profile select 2 select 18;
                                                private _faction = [_profile, "faction"] call ALiVE_fnc_hashGet;
                                                private _side = _profile select 2 select 3;

                                                // Boats that can seat the group are filtered upstream by
                                                // findVehicleType (TransportSoldier >= group-1), so this just
                                                // randomises among already-capable faction boats. The generic
                                                // civilian boat is a fallback ONLY when the faction fields none:
                                                // allowed for everyone in Always mode, but in Auto mode only for
                                                // civilian groups - so a military faction with no boats in its
                                                // ORBAT gets none and stays on land.
                                                private _boatTypes = [(count _unitPositions) - 1, [_faction],"SHIP"] call ALiVE_fnc_findVehicleType;
                                                private _boatType = "";
                                                if (count _boatTypes > 0) then {
                                                    _boatType = selectRandom _boatTypes;
                                                } else {
                                                    if (_seaTransportMode == "always" || {(toUpper _side) == "CIV"}) then {
                                                        _boatType = "C_Boat_Transport_02_F";
                                                    };
                                                };

                                                if (_boatType != "") then {
                                                    if (_debug) then {["Profile Simulator is adding a %1 boat to entity profile %2",_boatType,_profileID] call ALiVE_fnc_dump};
                                                    private _boatProfile = [_boatType,_side,_faction,_newPosition,0,false,_faction,[]] call ALiVE_fnc_createProfileVehicle;
                                                    [_profile,_boatProfile] call ALiVE_fnc_createProfileVehicleAssignment;

                                                    // create waypoint to nearest shore point
                                                    private _shore = [_newPosition,_destination] call ALiVE_fnc_findNearestShore;
                                                    if !(_shore isEqualTo [0,0,0]) then {
                                                        private _shoreWaypoint = [_shore, 10] call ALiVE_fnc_createProfileWaypoint;
                                                        [_profile,"insertWaypoint", _shoreWaypoint] call ALiVE_fnc_profileEntity;
                                                    };

                                                    [_profile, "boat", [[_boatProfile,"profileID"] call ALiVE_fnc_HashGet, _newPosition]] call ALiVE_fnc_hashSet;
                                                };
                                            };
                                        } else {
                                            // Remove boat if not on water anymore
                                            // failsafe, will be handled by _vehicleCommander case above

                                            private _boat = [_profile,"boat"] call ALiVE_fnc_hashGet;
                                            if (_boatsEnabled && {!isnil "_boat"}) then {
                                                private _boatProfileID = _boat select 0;
                                                private _boatProfile = _profilesById get _boatProfileID;

                                                if (isnil "_boatProfile") then {
                                                    if (_debug) then {["Profile Simulator _boatProfile is nil _profile is %1",_profile] call ALiVE_fnc_dumpR};
                                                } else {
                                                    private _profileID = [_profile,"profileID","no-ID"] call ALiVE_fnc_hashGet;
                                                    private _boatID = [_boatProfile,"profileID","no-ID"] call ALiVE_fnc_hashGet;

                                                    if (_debug) then {["Profile Simulator is removing boat %1 from entity profile %2",_boatID,_profileID] call ALiVE_fnc_dump};

                                                    if (count _waypoints > 1) then {_waypoints deleteAt 0};

                                                    [_profile,_boatProfile] call ALiVE_fnc_removeProfileVehicleAssignment;
                                                    [MOD(profileHandler),"unregisterProfile", _boatProfile] call ALiVE_fnc_profileHandler;
                                                };

                                                [_profile,"boat"] call ALiVE_fnc_hashRem;
                                            };
                                        };

                                        // set the profile position and merge all unit positions to group position
                                        [_profile,"hasSimulated", true] call ALiVE_fnc_hashSet;
                                        if !(_profilePosition isEqualTo _newPosition) then {
                                            [_profile,"position", _newPosition] call ALiVE_fnc_profileEntity;
                                            [_profile,"mergePositions"] call ALiVE_fnc_profileEntity;
                                            _profileMoved = true;
                                            // a security patrol in Coverage mode marks the sector it is in for its commander (#1092)
                                            if (!isNil "ALiVE_coverageActive" && {[_profile,"securityPatrol",false] call ALiVE_fnc_hashGet}) then {
                                                [nil,"mark",[_profile select 2 select 3, _newPosition, _profile select 2 select 4]] call ALIVE_fnc_OPCOMcoverage;
                                            };
                                        };
                                        PROFILE_SCOPE_END(INACTIVEENTITYMOVE)
                                    };

                                    // Execute statements at the end, needs review of any variables in hashes
                                    if (_executeStatements) then {
                                        if((_statements isEqualType []) && {count _statements >= 2}) then {
                                            private _onCompletion = _statements select 1;
                                            if !(_onCompletion call _fnc_engineOnly) then { call compile _onCompletion };
                                        } else {
                                            ["FIXME: Possible empty string. Content: %1",_statements] call ALiVE_fnc_dump; //Fixed above by setting _executeStatements to true only if non-empty string
                                        };
                                    };
                                } else {
                                    if (_debug) then {["Profile-Simulator profile movement stopped for profile %1: currentPosition: %2 destination: %3", [_profile,"profileID","no-ID"] call ALiVE_fnc_hashGet, _profilePosition, _destination] call ALiVE_fnc_dump};
                                };

                                PROFILE_SCOPE_END(INACTIVEWAYPOINTPLAN)
                                PROFILE_SCOPE_END(INACTIVEWAYPOINT)

                            } else {
                                PROFILE_SCOPE(ACTIVEWAYPOINT, "ALiVE profileSimulator: active waypoint")

                                // profile is spawned, update positions
                                PROFILE_SCOPE(ACTIVEWAYPOINTUPDATE, "ALiVE profileSimulator: active waypoint update")

                                private _group = _profile select 2 select 13;
                                private _leader = leader _group;
                                private _newPosition = getPosATL _leader;

                                if (!isnil "_newPosition" && {!(_newPosition isEqualTo [])} && {!isnil "_profilePosition"} && {!(_profilePosition isEqualTo [])}) then {
                                    private _activeWaypoint = _waypoints select 0;
                                    private _destination = [_activeWaypoint,"position"] call ALiVE_fnc_hashGet;

                                    private _moveDistance = _newPosition distance _profilePosition;
                                    private _nearDestination = _newPosition distance _destination < 100;

                                    // handle waypoint completion

                                    if (_moveDistance > 10 || {_nearDestination}) then {
                                        if (_vehicleCommander) then {

                                            // move all entities within the vehicle
                                            // set the vehicle position and merge all assigned entities positions

                                            _newPosition = getPosATL vehicle _leader;

                                            [_profile, _leader, _vehiclesInCommandOf] call _fnc_moveSpawnedCrew;

                                            // remove any boat if not on water anymore
                                            // if (_boatsEnabled && {_shallow} && {!isnil {[_profile,"boat"] call ALiVE_fnc_hashGet}} && {!(([_newPosition,0,50,0,0,0.5,1,[],[[0,0,0]]] call BIS_fnc_findSafePos) isEqualto [0,0,0])}) then {...};

                                            private _boat = [_profile,"boat"] call ALiVE_fnc_hashGet;
                                            if (_boatsEnabled && {((_newPosition) select 2) < 4} && {_nearDestination} && {!isnil "_boat"}) then {
                                                private _boatProfileID = _boat select 0;
                                                private _creation = ([_profile,"boat"] call ALiVE_fnc_hashGet) select 1;
                                                private _boatProfile = _profilesById get _boatProfileID;

                                                if (isnil "_boatProfile") then {
                                                    if (_debug) then {["Profile Simulator _boatProfile is nil _profile is %1",_profile] call ALiVE_fnc_dumpR};
                                                } else {
                                                    if (_newPosition distance _creation > 100) then {
                                                        private _profileID = [_profile,"profileID", "no-ID"] call ALiVE_fnc_hashGet;

                                                        if (_debug) then {["Profile Simulator is removing boat %1 from entity profile %2 (LIVE)",_boatProfileID,_profileID] call ALiVE_fnc_dump};

                                                        [MOD(SYS_GC),"trashIt", vehicle _leader] call ALiVE_fnc_GC;

                                                        [_profile,_boatProfile] call ALiVE_fnc_removeProfileVehicleAssignment;
                                                        [MOD(profileHandler),"unregisterProfile", _boatProfile] call ALiVE_fnc_profileHandler;

                                                        if (count _waypoints > 1) then {
                                                            _waypoints deleteAt 0;
                                                            [_waypoints, _group] call ALiVE_fnc_profileWaypointsToWaypoints;
                                                        };
                                                    };
                                                };

                                                [_profile,"boat"] call ALiVE_fnc_hashRem;
                                            };

                                        } else {

                                            private _deepEnough = ((ATLtoASL _newPosition) select 2) < 1 && {(_newPosition select 2) > 4};
                                            private _isSeaTravel = if (_pathfindingEnabled) then {
                                                // layer1SeaTravelCheck returns false on a land-search budget timeout (#936,
                                                // 4736c6ef); on a large landmass that hides a genuine cross-water objective, so
                                                // OR-in the straight-line crossesSea fallback. Origin is _profilePosition (the
                                                // group's real position -- the prior undefined _position defaulted the check to
                                                // map corner [0,0,0]). (#943)
                                                {
                                                    ([Alive_pathfinder,"layer1SeaTravelCheck",[_profilePosition,_destination]] call Alive_fnc_pathfinder)
                                                    || {[_profilePosition,_destination] call ALiVE_fnc_crossesSea}
                                                }
                                            } else {
                                                {[_profilePosition,_destination] call ALiVE_fnc_crossesSea;}
                                            };

                                            // Assign a boat to entities if on water
                                            if (_boatsEnabled && {surfaceIsWater _profilePosition} && {surfaceIsWater _newPosition} && {_deepEnough} && {call _isSeaTravel}) then {
                                                if (isnil {[_profile,"boat"] call ALiVE_fnc_hashGet}) then {

                                                    if (_debug) then {["Profile Simulator is adding a boat to entity profile (LIVE) %1",_profileID] call ALiVE_fnc_dump};

                                                    private _unitPositions = _profile select 2 select 18;
                                                    private _faction = [_profile, "faction"] call ALiVE_fnc_hashGet;
                                                    private _side = _profile select 2 select 3;

                                                    private _boatTypes = [(count _unitPositions) - 1, [_faction],"SHIP"] call ALiVE_fnc_findVehicleType;
                                                    private _boatType = if (count _boatTypes > 0) then {selectRandom _boatTypes} else {"C_Boat_Transport_02_F"};

                                                    private _boatProfile = [_boatType,_side,_faction,_newPosition,0,false,_faction,[]] call ALiVE_fnc_createProfileVehicle;
                                                    [_profile,_boatProfile] call ALiVE_fnc_createProfileVehicleAssignment;

                                                    private _vehicleAssignments = [_profile,"vehicleAssignments"] call ALiVE_fnc_hashGet;
                                                    [_vehicleAssignments,_profile, true] call ALiVE_fnc_profileVehicleAssignmentsToVehicleAssignments;

                                                    // create waypoint to nearest shore point
                                                    private _shore = [_newPosition,_destination] call ALiVE_fnc_findNearestShore;
                                                    if !(_shore isEqualTo [0,0,0]) then {
                                                        private _shoreWaypoint = [_shore, 10] call ALiVE_fnc_createProfileWaypoint;
                                                        [_profile,"insertWaypoint", _shoreWaypoint] call ALiVE_fnc_profileEntity;
                                                    };

                                                    [_profile,"boat", [[_boatProfile,"profileID"] call ALiVE_fnc_HashGet, _newPosition]] call ALiVE_fnc_hashSet;
                                                };
                                            };

                                            // set the entity position and merge all unit positions to group position
                                            [_profile,"position", _newPosition] call ALiVE_fnc_profileEntity;
                                            [_profile,"mergePositions"] call ALiVE_fnc_profileEntity;
                                            // a spawned security patrol marks its sector too (#1092): the ground walked near players counts
                                            if (!isNil "ALiVE_coverageActive" && {[_profile,"securityPatrol",false] call ALiVE_fnc_hashGet}) then {
                                                [nil,"mark",[_profile select 2 select 3, _newPosition, _profile select 2 select 4]] call ALIVE_fnc_OPCOMcoverage;
                                            };

                                        };
                                    };
                                } else {
                                    if (_debug) then {["Profile-Simulator corrupted spawned profile detected %1: _newPosition %2 _profilePosition %3",_profileID,_newPosition,_profilePosition] call ALiVE_fnc_dump};
                                };

                                PROFILE_SCOPE_END(ACTIVEWAYPOINTUPDATE)
                                PROFILE_SCOPE_END(ACTIVEWAYPOINT)
                            };
                        } else {
                            // profile has no waypoints
                            PROFILE_SCOPE(NOWAYPOINT, "ALiVE profileSimulator: no waypoints")

                            private _active = _profile select 2 select 1;
                            if (_active) then {
                                PROFILE_SCOPE(NOWAYPOINTUPDATE, "ALiVE profileSimulator: no-waypoint update")
                                private _group = _profile select 2 select 13;
                                private _leader = _profile select 2 select 10;
                                private _currentWaypoint = currentWaypoint _group;

                                if ((_currentWaypoint < count waypoints _group) && (_currentWaypoint > 0)) then {
                                    _leader = leader _group;
                                    private _newPosition = getPosATL _leader;

                                    if (!isnil "_newPosition" && {!(_newPosition isEqualTo [])} && {!isnil "_profilePosition"} && {!(_profilePosition isEqualTo [])}) then {
                                        private _moveDistance = _newPosition distance _profilePosition;

                                        if (_moveDistance > 10) then {
                                            if (_vehicleCommander) then {
                                                // if in command of vehicle move all entities within the vehicle
                                                // set the vehicle position and merge all assigned entities positions

                                                _newPosition = getPosATL vehicle _leader;

                                                [_profile, _leader, _vehiclesInCommandOf] call _fnc_moveSpawnedCrew;
                                            } else {
                                                // set the entity position and merge all unit positions to group position
                                                [_profile,"position", _newPosition] call ALiVE_fnc_profileEntity;
                                                [_profile,"mergePositions"] call ALiVE_fnc_profileEntity;
                                            };
                                        };
                                    } else {
                                        if (_debug) then {["Profile-Simulator corrupted profile detected %1: _newPosition %2 _profilePosition %3",_profileID,_newPosition,_profilePosition] call ALiVE_fnc_dump};
                                    };
                                };
                                PROFILE_SCOPE_END(NOWAYPOINTUPDATE)
                            };

                            // remove any ambient sea transport if no waypoint is assigned (should not happen - failsafe)
                            if (_boatsEnabled && {_vehicleCommander} && {!isnil {[_profile,"boat"] call ALiVE_fnc_hashGet}}) then {
                                private _boatProfileID = ([_profile,"boat"] call ALiVE_fnc_hashGet) select 0;
                                private _boatProfile = _profilesById get _boatProfileID;

                                if (isnil "_boatProfile") then {
                                    ["Profile Simulator _boatProfile is nil _profile is %1",_profile] call ALiVE_fnc_dumpR;
                                } else {
                                    private _profileID = [_profile,"profileID","no-ID"] call ALiVE_fnc_hashGet;

                                    if (_debug) then {["Profile Simulator is removing boat %1 from entity profile %2",_boatProfileID,_profileID] call ALiVE_fnc_dump};

                                    [_profile,_boatProfile] call ALiVE_fnc_removeProfileVehicleAssignment;

                                    [MOD(profileHandler),"unregisterProfile", _boatProfile] call ALiVE_fnc_profileHandler;
                                };

                                [_profile,"boat"] call ALiVE_fnc_hashRem;
                            };
                            PROFILE_SCOPE_END(NOWAYPOINT)
                        };
                    };

                    // A newly created or just-despawned inactive profile gets one scan even
                    // when it has no waypoints. Moved profiles scan here as well.
                    PROFILE_SCOPE(COMBATSCAN, "Scan for combat")
                    if (!_isPlayer && !_vehicleCargo && !_combat && {!(_profile select 2 select 1)} && {(_profileMoved || _combatScanPending)}) then {
                        call _scanForCombat;
                        [_profile,"combatScanPending", false] call ALiVE_fnc_hashSet;
                    };
                    PROFILE_SCOPE_END(COMBATSCAN)

                    if (_isPlayer) then {
                        PROFILE_SCOPE(PLAYERPROFILESIM, "Simulate Player Profile")
                        private _leader = _profile select 2 select 10;
                        private _newPosition = getPosATL _leader;

                        // verify that position is valid

                        if (!isnil "_newPosition" && {_newPosition isnotequalto [0,0,0]} && {!isnil "_profilePosition"} && {_profilePosition isnotequalto [0,0,0]}) then {
                            private _moveDistance = _newPosition distance _profilePosition;

                            if (_moveDistance > 10) then {
                                if (_vehicleCommander) then {
                                    // if in command of vehicle move all entities within the vehicle
                                    // set the vehicle position and merge all assigned entities positions

                                    //_leader = _profile select 2 select 10; //_leader = [_profile,"leader"] call ALiVE_fnc_hashGet;
                                    _newPosition = getPosATL vehicle _leader;

                                    [_profile, _leader, _vehiclesInCommandOf] call _fnc_moveSpawnedCrew;
                                } else {
                                    _newPosition = getPosATL _leader;

                                    // set the entity position and merge all unit positions to group position
                                    [_profile,"position", _newPosition] call ALiVE_fnc_profileEntity;
                                    [_profile,"mergePositions"] call ALiVE_fnc_profileEntity;
                                };
                            };
                        } else {
                            // position is invalid
                            // (due to missing player object or corrupted profile)

                            ["DISCONNECT"] call ALiVE_fnc_createProfilesFromPlayers;
                        };
                        PROFILE_SCOPE_END(PLAYERPROFILESIM)
                    };
                };

            };

            //[_profile,"timeLastSim", _simulationTime] call ALiVE_fnc_hashSet;
            [_profile, [["timeLastSim", _simulationTime]]] call ALiVE_fnc_hashSetMany;
            PROFILE_SCOPE_END(PROFILESIM)
        };
    };

    PROFILE_SCOPE_END(PROFILEMOVEMENT)
} else {

    // Simulate attacks
    PROFILE_SCOPE(VIRTUALCOMBAT, "ALiVE profileSimulator: virtual combat")

    ([MOD(profileCombatHandler), ["combatRate","attacksByID"]] call ALiVE_fnc_hashGetMany) params [
        "_combatRate",
        "_attacksByID"
    ];
    private _attacksToSim = [MOD(profileSystem),"profileAttacksToSim"] call ALiVE_fnc_hashGet;

    if (_attacksToSim isEqualTo []) then {

        _attacksToSim append (keys _attacksByID);

        [MOD(profileSystem),"simulatingAttacks", false] call ALiVE_fnc_hashSet;

    } else {

        private _attacksToRemove = [];
        private _toBeUnassigned = [];
        private _toBeKilled = [];

        // sim 3 attack per frame
        for "_i" from 0 to 2 do {
            if (_attacksToSim isEqualTo []) exitwith {};

            private ["_attacker"];

            private _attackID = _attacksToSim select 0;
            private _attack = _attacksByID get _attackID;
            _attacksToSim deleteat 0;

            if (!isnil "_attack") then {
                PROFILE_SCOPE(ATTACKSIM, "ALiVE profileSimulator: attack simulation")

                if (!_profileSystemPaused) then {

                    private _cyclesLeft = _attack get "cyclesLeft";
                    private _timeLastSim = _attack getOrDefault ["timeLastSim", _simulationTime - 0.001];
                    private _simModifier = (_simulationTime - _timeLastSim) * accTime;

                    private _active = false;

                    if (_cyclesLeft > 0) then {
                        _attack set ["cyclesLeft", _cyclesLeft - 1];

                        private _attackerID = _attack get "attacker";
                        private _targetIDs = _attack get "targets";

                        _attacker = _profilesById get _attackerID;

                        if (!isnil "_attacker") then {
                            private "_target";
                            while {isnil "_target" && !(_targetIDs isEqualTo [])} do {
                                _target = _profilesById get (_targetIDs select 0);

                                // if target is active, remove it
                                if (isnil "_target" || {_target select 2 select 1}) then {
                                    _targetIDs deleteat 0;
                                    _target = nil;
                                };
                            };

                            if (!isnil "_target") then {
                                private _attackerPos = _attacker select 2 select 2;                     // [_attacker,"position"] call ALiVE_fnc_hashGet;
                                private _targetPos = _target select 2 select 2;                         // [_target,"position"] call ALiVE_fnc_hashGet;

                                if (_attackerPos distance2D _targetPos <= _combatRange) then {
                                    PROFILE_SCOPE(ATTACKDAMAGE, "ALiVE profileSimulator: attack damage")
                                    private "_targetToAttack";
                                    private _targetComponentsRemaining = 0;
                                    private _targetVehiclesInCommandOf = _target select 2 select 8;

                                    {
                                        private _targetVehicle = _profilesById get _x;

                                        if (!isnil "_targetVehicle") then {
                                            _targetToAttack = _targetVehicle;
                                            _targetComponentsRemaining = _targetComponentsRemaining + 1;
                                        };
                                    } foreach _targetVehiclesInCommandOf;

                                    // entity shouldn't be attacked separately if it's in a vehicle
                                    if (isnil "_targetToAttack") then {
                                        _targetToAttack = _target;
                                        _targetComponentsRemaining = 1;
                                    };

                                    // attack each target profile individually
                                    // if vehicle is destroyed, unassign it from its entity

                                    private _targetToAttackID = _targetToAttack select 2 select 4;
                                    private _targetToAttackType = _targetToAttack select 2 select 5;

                                    private _profileToAttackHealth = [];

                                    if (_targetToAttackType == "entity") then {
                                        // must be copied so that calling "removeUnit" doesn't alter the new damage array
                                        _profileToAttackHealth = +([_targetToAttack,"damages"] call ALiVE_fnc_hashGet);
                                    } else {
                                        _profileToAttackHealth = [_targetToAttack,"damage"] call ALiVE_fnc_hashGet;

                                        // if vehicle hasn't been spawned yet
                                        // init hitpoint values

                                        if (_profileToAttackHealth isEqualTo []) then {
                                            private _vehicleClass = _targetToAttack select 2 select 11;
                                            private _totalHitpoints = _vehicleClass call ALiVE_fnc_configGetVehicleHitPoints;

                                            {_profileToAttackHealth pushback [_x,0]} foreach _totalHitpoints;
                                        };
                                    };

                                    // get total damage that can be dealt this turn
                                    // damage is calculated from each vehicle the entity controls
                                    // if entity controls no vehicles, the entity itself attacks

                                    private _damageToInflict = 0;
                                    private _damageModifier = _combatRate * _simModifier;
                                    private _attackerComponentFound = false;
                                    private _attackerVehiclesInCommandOf = _attacker select 2 select 8;

                                    {
                                        private _vehicleUnderCommand = _profilesById get _x;

                                        if (!isnil "_vehicleUnderCommand") then {
                                            _attackerComponentFound = true;
                                            _damageToInflict = _damageToInflict + (([_vehicleUnderCommand,_targetToAttack] call ALiVE_fnc_profileGetDamageOutput) * _damageModifier);
                                        };
                                    } foreach _attackerVehiclesInCommandOf;

                                    // Entity shouldn't attack separately if it has a valid commanded vehicle.
                                    if (!_attackerComponentFound) then {
                                        _damageToInflict = ([_attacker,_targetToAttack] call ALiVE_fnc_profileGetDamageOutput) * _damageModifier;
                                    };

                                    if (_damageToInflict > 0) then {
                                        private _damageToInflictLeft = _damageToInflict;

                                        if (_targetToAttackType == "entity") then {
                                            // attacking entity
                                            // spread damage randomly over units

                                            private _unitCount = count _profileToAttackHealth;

                                            if (_unitCount > 0) then {
                                                private _dmgPerUnitEven = _damageToInflict / _unitCount;

                                                private _randomDamageMin = _dmgPerUnitEven / 2;
                                                private _randomDamageMax = _dmgPerUnitEven * 8;

                                                while {_damageToInflictLeft > 0 && {_unitCount > 0}} do {
                                                    private _randomIndex = floor random _unitCount;
                                                    private _randomIndexDamage = _profileToAttackHealth select _randomIndex;

                                                    // calc damage - ensure no overdamage
                                                    private _randomDamage = random [_randomDamageMin, _dmgPerUnitEven, _randomDamageMax];
                                                    if (_randomDamage > _damageToInflictLeft) then {
                                                        _randomDamage = _damageToInflictLeft;
                                                    };

                                                    _randomIndexDamage = _randomIndexDamage + _randomDamage;
                                                    _damageToInflictLeft = _damageToInflictLeft - _randomDamage;

                                                    if (_randomIndexDamage >= 1) then {
                                                        _profileToAttackHealth deleteAt _randomIndex;
                                                        [_targetToAttack,"removeUnit", _randomIndex] call ALiVE_fnc_profileEntity;
                                                        _unitCount = _unitCount - 1;
                                                    } else {
                                                        _profileToAttackHealth set [_randomIndex,_randomIndexDamage];
                                                    };
                                                };

                                                [_targetToAttack,"damages", _profileToAttackHealth] call ALiVE_fnc_hashSet;

                                                if (_unitCount == 0) then {
                                                    _toBeKilled pushbackunique [_attacker,_targetToAttack];
                                                    _targetComponentsRemaining = _targetComponentsRemaining - 1;

                                                    private _attackTargetsKilled = _attack get "targetsKilled";
                                                    _attackTargetsKilled pushback _targetToAttackID;
                                                };
                                            } else {
                                                _toBeKilled pushbackunique [_attacker,_targetToAttack];
                                                _targetComponentsRemaining = _targetComponentsRemaining - 1;

                                                private _attackTargetsKilled = _attack get "targetsKilled";
                                                _attackTargetsKilled pushback _targetToAttackID;
                                            };
                                        } else {
                                            // attacking vehicle
                                            // spread damage randomly over hit points

                                            private _hitPointCount = count _profileToAttackHealth;
                                            if (_hitPointCount > 0) then {
                                                private _dmgPerHitPointEven = _damageToInflict / _hitPointCount;

                                                private _randomDamageMin = _dmgPerHitPointEven / 2;
                                                private _randomDamageMax = _dmgPerHitPointEven * 8;

                                                // HitFuel can lead to rapid explosions on spawn if damaged at all.
                                                // Build the eligible index set once so every loop iteration makes progress.
                                                private _damageableHitPointIndexes = [];
                                                {
                                                    if ((_x select 0) != "HitFuel") then {
                                                        _damageableHitPointIndexes pushBack _forEachIndex;
                                                    };
                                                } foreach _profileToAttackHealth;

                                                private _damageableHitPointCount = count _damageableHitPointIndexes;
                                                while {_damageToInflictLeft > 0 && {_damageableHitPointCount > 0}} do {
                                                    private _randomIndex = selectRandom _damageableHitPointIndexes;
                                                    private _randomHitPoint = _profileToAttackHealth select _randomIndex;

                                                    private _randomHitPointDmg = _randomHitPoint select 1;
                                                    private _randomDamage = random [_randomDamageMin, _dmgPerHitPointEven, _randomDamageMax];

                                                    _randomHitPointDmg = _randomHitPointDmg + _randomDamage;
                                                    _damageToInflictLeft = _damageToInflictLeft - _randomDamage;

                                                    if (_randomHitPointDmg >= 1) then {
                                                        _randomHitPoint set [1,1];
                                                    } else {
                                                        _randomHitPoint set [1,_randomHitPointDmg];
                                                    };

                                                    _profileToAttackHealth set [_randomIndex,_randomHitPoint];
                                                };

                                                // if all of the vehicles hitpoints are 0, vehicle is dead

                                                private _vehCritical = false;
                                                private _deadHitPointCount = 0;
                                                {
                                                    if ((_x select 0) != "HitHull" && {(_x select 0) != "HitFuel"}) then {
                                                        if ((_x select 1) == 1) then {_deadHitPointCount = _deadHitPointCount + 1};
                                                    } else {
                                                        // HitHull, HitFuel damage of > 0.90 causes most vehicles to explode upon spawn
                                                        if ((_x select 1) > 0.85) then {_vehCritical = true};
                                                    };
                                                } foreach _profileToAttackHealth;

                                                if (_deadHitPointCount < floor (_hitPointCount * 0.75) && !_vehCritical) then {
                                                    [_targetToAttack,"damage", _profileToAttackHealth] call ALiVE_fnc_hashSet;
                                                } else {
                                                    _toBeUnassigned pushbackunique [_target,_targetToAttack];
                                                    _toBeKilled pushbackunique [_attacker,_targetToAttack];
                                                    _targetComponentsRemaining = _targetComponentsRemaining - 1;

                                                    private _attackTargetsKilled = _attack get "targetsKilled";
                                                    _attackTargetsKilled pushback _targetToAttackID;

                                                    // if this vehicle is the last vehicle it's commanding entity controls
                                                    // kill the commanding entity as well

                                                    {
                                                        private _entityInCommandOf = _profilesById get _x;
                                                        private _assignedVehicles = _entityInCommandOf select 2 select 8;

                                                        if (_assignedVehicles isEqualTo [_targetToAttackID]) then {
                                                            _toBeKilled pushbackunique [_attacker, (_profilesById get _x)];
                                                            
                                                            _attackTargetsKilled pushback _x;
                                                        };
                                                    } foreach ([_targetToAttack,"entitiesInCommandOf"] call ALiVE_fnc_hashGet);
                                                    };
                                            };
                                        };
                                    };

                                    // combat simulation over
                                    // end attack if no targets remain

                                    if (_targetComponentsRemaining > 0) then {
                                        _active = true;
                                    };
                                    PROFILE_SCOPE_END(ATTACKDAMAGE)
                                };
                            };
                        };
                    };

                    if (!_active) then {
                        _attacksToRemove pushback _attackID;

                        if (!isnil "_attacker") then {
                            [_attacker,"combat", false] call ALiVE_fnc_hashSet;
                        };
                    };

                };

                _attack set ["timeLastSim", _simulationTime];
                PROFILE_SCOPE_END(ATTACKSIM)
            };
        };

        {
            private _commandingEntity = _x select 0;
            private _subordinateVehicle = _x select 1;

            // remove crew from commanding entity

            private _vehAssignments = _commandingEntity select 2 select 7;
            private _crewIdx = [];

            if (count (_vehAssignments select 1) > 0) then {
                private _vehicleID = _subordinateVehicle select 2 select 4;

                // none when a group with nobody left was let go of it by an earlier wreck this cycle
                private _vehAssignment = [_vehAssignments,_vehicleID,[]] call ALiVE_fnc_hashGet;

                // flatten the position groups and remove in DESCENDING unit
                // index order. The groups hold ascending indexes, so reversing
                // only the group list still removed multi-man groups bottom-up
                // - each deleteAt shifted the arrays and later removals hit
                // the wrong unit (or none)
                { _crewIdx append _x } forEach (_vehAssignment param [2, [], [[]]]);
                _crewIdx sort false;

                {
                    [_commandingEntity,"removeUnit", _x] call ALiVE_fnc_profileEntity
                } foreach _crewIdx;
            } else {
                // expected for a group an earlier wreck this cycle emptied and queued for the kill: it let go of everything
                if ((_toBeKilled findIf { (_x select 1 select 2 select 4) == (_commandingEntity select 2 select 4) }) == -1) then {
                    ["FIXME: _vehAssignments is empty while we expect it not to be?!"] call ALiVE_fnc_dump;
                };
            };

            // unassign vehicle from entity
            _x call ALiVE_fnc_removeProfileVehicleAssignment;

            // Any other group aboard (passengers, or a group manning only a gun) wasn't unassigned above, so
            // it kept a link to a vehicle that's about to be removed: the AI Commander leaves out a group with
            // a vehicle link, and one listed in cargo isn't moved while virtual. Each one loses the men it had
            // in the vehicle, as the crew does, and is released from it with the men it has left. A group
            // with nobody left is killed by whoever destroyed the vehicle.
            private _commandingID = _commandingEntity select 2 select 4;
            private _destroyedID = _subordinateVehicle select 2 select 4;
            private _aboardIDs = (([_subordinateVehicle, "entitiesInCommandOf", []] call ALiVE_fnc_hashGet) + ([_subordinateVehicle, "entitiesInCargoOf", []] call ALiVE_fnc_hashGet)) - [_commandingID];
            {
                private _otherProfile = _profilesById get _x;
                if (!isNil "_otherProfile" && {(_otherProfile select 2 select 5) == "entity"}) then {
                    if (_otherProfile select 2 select 1) then {
                        // spawned: only let go of the wreck. Its men are real, and taking them off its
                        // record would leave them in the world with no profile.
                        [_otherProfile, _subordinateVehicle] call ALiVE_fnc_removeProfileVehicleAssignment;
                    } else {
                        private _otherAssignments = _otherProfile select 2 select 7;
                        private _otherClasses = _otherProfile select 2 select 11;

                        // the men it had aboard, removed in DESCENDING index order as for the crew. Seats past
                        // its last man are skipped: a group shot at while riding loses men without its seats
                        // being renumbered, so they can point too far.
                        private _aboardIdx = [];
                        { _aboardIdx append _x } forEach (([_otherAssignments, _destroyedID, []] call ALiVE_fnc_hashGet) param [2, [], [[]]]);
                        _aboardIdx = (_aboardIdx arrayIntersect _aboardIdx) select { _x < count _otherClasses };
                        _aboardIdx sort false;

                        {
                            [_otherProfile, "removeUnit", _x] call ALiVE_fnc_profileEntity;
                        } forEach _aboardIdx;

                        [_otherProfile, _subordinateVehicle] call ALiVE_fnc_removeProfileVehicleAssignment;

                        // re-base its other vehicle assignments on the shifted unit arrays
                        if (count _aboardIdx > 0) then {
                            {
                                private _otherAssign = [_otherAssignments, _x] call ALiVE_fnc_hashGet;
                                if (!isNil "_otherAssign") then {
                                    {
                                        private _group = _x;
                                        {
                                            private _old = _x;
                                            _group set [_forEachIndex, _old - ({ _x < _old } count _aboardIdx)];
                                        } forEach _group;
                                    } forEach (_otherAssign param [2, [], [[]]]);
                                };
                            } forEach +(_otherAssignments select 1);
                        };

                        if (count _aboardIdx > 0 && {_otherClasses isEqualTo []}) then {
                            // nobody left: it lets go of any other vehicle it still holds, so none keeps a
                            // link to a group that's about to be removed, and is killed by whoever
                            // destroyed this one
                            {
                                private _heldVehicle = _profilesById get _x;
                                if (!isNil "_heldVehicle") then {
                                    [_otherProfile, _heldVehicle] call ALiVE_fnc_removeProfileVehicleAssignment;
                                };
                            } forEach +(_otherAssignments select 1);

                            private _otherID = _otherProfile select 2 select 4;
                            private _vehicleKill = _toBeKilled findIf { (_x select 1 select 2 select 4) == _destroyedID };
                            if (_vehicleKill > -1 && {(_toBeKilled findIf { (_x select 1 select 2 select 4) == _otherID }) == -1}) then {
                                _toBeKilled pushBack [(_toBeKilled select _vehicleKill) select 0, _otherProfile];
                            };
                        };
                    };
                };
            } forEach (_aboardIDs arrayIntersect _aboardIDs);

            // re-base the entity's remaining vehicle assignments - the crew
            // removal shifted the unit arrays down, so surviving vehicles'
            // stored indexes would point at the wrong soldiers
            if (count _crewIdx > 0) then {
                {
                    private _otherAssign = [_vehAssignments, _x] call ALiVE_fnc_hashGet;
                    if (!isNil "_otherAssign") then {
                        {
                            private _group = _x;
                            {
                                private _old = _x;
                                _group set [_forEachIndex, _old - ({ _x < _old } count _crewIdx)];
                            } forEach _group;
                        } forEach (_otherAssign param [2, [], [[]]]);
                    };
                } forEach +(_vehAssignments select 1);
            };
        } foreach _toBeUnassigned;

        {
            private _killer = _x select 0;
            private _victim = _x select 1;

            private _victimType = _victim select 2 select 5;

            if (_victimType == "entity") then {
                private _victimPos = _victim select 2 select 2;
                private _victimFaction = _victim select 2 select 29;
                private _victimSide = _victim select 2 select 3;
                private _killerSide = _killer select 2 select 3;
                private _victimProfileID = _victim select 2 select 4;
                private _victimObjectType = _victim select 2 select 6;
								
                // log event
                private _event = ['PROFILE_KILLED', [_victimPos,_victimFaction,_victimSide,_killerSide,_victim,_killer,_victimProfileID,_victimObjectType], "ProfileSimulator"] call ALiVE_fnc_event;
               [MOD(eventLog),"addEvent",_event] call ALiVE_fnc_eventLog;
            } else {
                // who destroyed it, for a task aimed at it (fnc_profileKilledEventHandler keeps the same record)
                if (isNil "ALiVE_profileKilledBy") then { ALiVE_profileKilledBy = createHashMap };
                if (count ALiVE_profileKilledBy > 200) then {
                    { if (time - (_y select 3) > 900) then { ALiVE_profileKilledBy deleteAt _x } } forEach +ALiVE_profileKilledBy;
                };
                ALiVE_profileKilledBy set [_victim select 2 select 4, [false, _killer select 2 select 3, "", time]];
                // A virtual aircraft shot down is told to the other sides' players (#968).
                if (!isNil "ALiVE_c2istar_fnc_reportAirLoss") then {
                    [_victim select 2 select 11, _victim select 2 select 2, [_victim select 2 select 3] call ALIVE_fnc_sideTextToObject, _victim select 2 select 4] call ALiVE_c2istar_fnc_reportAirLoss;
                };
            };

            [MOD(profileHandler),"unregisterProfile", _victim] call ALiVE_fnc_profileHandler;
        } foreach _toBekilled;

        if !(_attacksToRemove isEqualTo []) then {
            [MOD(profileCombatHandler),"removeAttacks", _attacksToRemove] call ALiVE_fnc_profileCombatHandler;
        };

    };

    PROFILE_SCOPE_END(VIRTUALCOMBAT)
};
