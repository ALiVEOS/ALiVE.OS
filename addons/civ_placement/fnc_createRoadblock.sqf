#include "\x\alive\addons\civ_placement\script_component.hpp"
SCRIPT(createRoadBlock);
/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_createRoadBlock

Description:
    Generates a RoadBlock at one or more road points within radius.

    Per roadpoint the function:
        1. Skips dead-ends and points within 100 m of an existing roadblock
        2. Resolves a composition from the multi-class picker pool, the
           legacy ALiVE_compositions_roadblocks global override, or the
           category-based fallback (CheckpointsBarricades + Medium/Small)
        3. Runs the chosen composition (or each in shuffled order when the
           picker has multiple ticks) through ALiVE_fnc_findCompositionSpawnPosition
           in mode="roadblock". The validator snaps to the road centreline,
           reports the road tangent as the spawn direction, and rejects the
           candidate if the composition's bbox-sized footprint clips into a
           building / static / sloped surface / sand or mud surface
        4. Spawns the first composition that fits; skips the roadpoint
           entirely when nothing fits

    Validator wiring replaces the old inline checks (fixed 10 m isFlatEmpty
    + 20 m nearestBuilding test) which underestimated the footprint of
    larger checkpoint compositions and could spawn them clipping into
    buildings or onto verges.

    Spawn direction = road tangent (parallel-to-road), turned by the
    direction of the composition's bar gate or road barrier when it has
    one, so a composition laid out with the road across it is faced
    along the road too.

Parameters:
    Array  - centre position
    Scalar - search radius
    Scalar - roadblock count (capped at 5)
    Bool   - debug
    String - optional. Picker pool: comma-separated class CSV, with optional
             [F:s,z,c,m] filter prefix from the Eden picker. Empty string =
             fall through to the legacy global / category fallback

Returns:
    Array of road positions where roadblocks have been created

Examples:
    (begin example)
    [getPos player, 100, 2] call ALiVE_fnc_createRoadblock;
    [getPos player, 200, 1, true, "RoadBlock_BLU_F,Mil_Concrete_Walls"] call ALiVE_fnc_createRoadblock;
    (end)

See Also:
    ALiVE_fnc_findCompositionSpawnPosition
    ALiVE_fnc_getCompositionRadius

Author:
    Tupolov
    shukari
    Jman
---------------------------------------------------------------------------- */

private [
    "_grp","_roadpos","_vehicle","_vehtype","_blockers","_roads",
    "_roadConnectedTo", "_connectedRoad","_direction","_checkpoint",
    "_checkpointComp","_roadpoints"
];

params [
    ["_pos", [0,0,0], [[]]],
    ["_radius", 500, [-1]],
    ["_num", 1, [-1]],
    ["_debug", false, [true]],
    ["_compClasses", "", [""]],
    // The module's Garrison Building Patrol, already bounded to at least one by the caller.
    // Defaults to one, which is what this call passed before the setting reached it, so a
    // caller that does not supply it behaves exactly as it did (#1017).
    ["_guardPatrolPercentage", 1, [0]],
    // The placing module's faction and its On unit spawn code. Without a faction the guards
    // come from whoever dominates the road, as they always did (the insurgent commander's way).
    ["_moduleFaction", "", [""]],
    ["_onEachSpawn", "", [""]],
    ["_onEachSpawnOnce", true, [true]],
    // Military Placement roadblocks can be dismantled once the area is clear (ALIVE_fnc_addDismantleAction);
    // the insurgent commander leaves this off and adds its own action
    ["_dismantle", false, [true]],
    // How many groups hold each roadblock and how many patrol round it (#1184). One and none are what a
    // roadblock always had, so a caller that does not pass them gets the roadblock it always got.
    ["_guardGroups", 1, [0]],
    ["_patrolGroups", 0, [0]],
    // Static weapons set up beside the roadblock for its guards to man (#1194). None unless the caller asks.
    ["_staticWeapons", 0, [0]],
    // A faction with no static weapons of its own gets none, unless this asks for its side's standard HMG (#1194)
    ["_staticFallback", false, [true]]
];

private _result = [];
_vehicle = objNull;

if (isnil QGVAR(ROADBLOCKS)) then {GVAR(ROADBLOCKS) = []};

// A place with no road inside the search radius will never grow one. Road segments
// are terrain objects, so an empty answer here is settled rather than a passing
// miss, and it is worth remembering: the civilian placement spawn checker asks
// again about every queued cluster once a second for as long as a player is near,
// and on one Khe Sanh session a single road-free cluster turned that into seven
// thousand identical lines in the log, each one preceded by a full pass over the
// virtual population.
//
// Held as centre and radius, and only a search wholly CONTAINED by a remembered
// failure is waved off: the roads within r of p can only be a subset of the roads
// within R of P when r plus the distance between them comes to no more than R. A
// wider search at the same place still runs, because it can reach a road the
// narrower one could not, and that matters because the callers ask about the same
// objective at different radii.
//
// Runtime only, deliberately not saved. A reload learns it again in one pass.
if (isnil QGVAR(ROADBLOCKS_NOROADS)) then {GVAR(ROADBLOCKS_NOROADS) = []};

if ((GVAR(ROADBLOCKS_NOROADS) findIf {_radius + (_pos distance2D (_x select 0)) <= (_x select 1)}) > -1) exitWith {
    _result;
};

// Limit Roadblock number
if (_num > 5) then {_num = 5};

// Find all the roads
_roads = _pos nearRoads (_radius + 20);

// scan road positions, filter trails, filter runways and find those roads on outskirts. All three
// have to hold: joined with OR, almost every road passed, so a roadblock could land anywhere in town.
_roads = _roads select {_x distance _pos >= (_radius - 10) && {isOnRoad _x} && {(str _x) find "invisible" == -1}};

if (_roads isEqualTo []) exitWith {
    GVAR(ROADBLOCKS_NOROADS) pushBackUnique [_pos, _radius];

    ["No roads found for roadblock at %1 within %2m! Cannot create...", _pos, _radius] call ALiVE_fnc_dump;

    _result;
};

// Which faction is dominant decides the composition pool and the units, so it is
// only worth a full pass over the virtual population once there is somewhere to
// put a roadblock. Nothing between here and the road scan above reads it, and it
// writes nothing outside itself, so waiting until now costs nothing.
private _fac = if (_moduleFaction != "") then {_moduleFaction} else {[_pos, _radius] call ALiVE_fnc_getDominantFaction};

if (isNil "_fac") exitWith {
    ["Unable to find a dominant faction within %1 radius", _radius] call ALiVE_fnc_Dump;

    _result;
};

if (_num > count _roads) then {_num = count _roads};

private _roadpoints = [];
for "_i" from 1 to _num do {
    private "_roadsel";
    while {
        _roadsel = selectRandom _roads;
        (count _roads > 1 && ({_roadsel distance _x < 60} count _roadpoints) != 0)
    } do {
        _roads = _roads - [_roadsel];
    };

    _roadpoints pushback _roadsel;
};

// Composition type for the dominant faction. Determined once outside the
// per-roadpoint loop because it doesn't vary by position.
private _compType = "Military";
if (_fac call ALiVE_fnc_factionSide == RESISTANCE) then {
    _compType = "Guerrilla";
};

// Resolve the picker pool. Cascade:
//   1. Picker (Eden multi-select)        - _compClasses param, after stripping [F:..] prefix
//   2. Legacy global override            - ALiVE_compositions_roadblocks
//   3. Category fallback                 - CheckpointsBarricades / Medium-or-Small
// Picker classes are validated against the composition registry; misspelt
// or absent classes are silently dropped (the user's Override Edit is the
// place to add mod compositions the listbox doesn't surface).
private _pickerPool = [];
private _pickerForParse = _compClasses;
if (count _pickerForParse > 3 && {(_pickerForParse select [0, 3]) == "[F:"}) then {
    private _closeIdx = _pickerForParse find "]";
    if (_closeIdx > 3) then { _pickerForParse = _pickerForParse select [_closeIdx + 1] };
};
if (typeName _pickerForParse == "STRING" && {_pickerForParse != ""} && {_pickerForParse != "false"}) then {
    {
        private _t = _x;
        while {count _t > 0 && {(_t select [0, 1]) == " "}} do { _t = _t select [1] };
        while {count _t > 0 && {(_t select [count _t - 1, 1]) == " "}} do { _t = _t select [0, count _t - 1] };
        if (_t != "") then { _pickerPool pushBackUnique _t };
    } forEach ([_pickerForParse, ","] call CBA_fnc_split);
};

for "_j" from 1 to (count _roadpoints) do {
    // Each roadpoint is tried on its own. The refusals below mean "this spot will not
    // do", not "stop looking", but exitWith leaves the nearest enclosing block and
    // inside a for loop that is the whole loop. One dead end, or one spot too near a
    // roadblock already placed, abandoned every remaining roadpoint, so a cluster that
    // HAS roads could still come back with nothing and be asked again a second later.
    // Wrapping the body gives those refusals an iteration to leave instead of the loop.
    //
    // call with no argument passes _this straight through, so the blocks further down
    // that read it are unaffected. The body is left at its original indent so the
    // change reads as the two lines it actually is.
    call {

    _roadpos = _roadpoints select (_j - 1);
    _vehicle = objNull;

    if ({_roadpos distance _x < 100} count GVAR(ROADBLOCKS) > 0) exitWith {/* ["Roadblock %1 too close to another! Not created...",_roadpos] call ALiVE_fnc_dump */};

    _roadConnectedTo = roadsConnectedTo _roadpos;

    if (count _roadConnectedTo == 0) exitWith {["Selected road %1 for roadblock is a dead end! Not created...",_roadpos] call ALiVE_fnc_dump};

    // Build the candidate-composition pool for THIS roadpoint. Picker
    // wins; legacy global next; category fallback last. Picker entries are
    // resolved against the live composition registry so an entry the user
    // saved against one mission's mod loadout silently no-ops if that mod
    // isn't loaded this session.
    //
    // Picker entries can be qualified `class|category|size` (new format,
    // disambiguates size variants of the same class) or legacy `class`
    // (old saves + Override Edit free-text). Qualified entries use the
    // size hint to pull the exact variant via getCompositions; legacy
    // entries fall back to findComposition's first-match.
    private _candidates = [];   // array of [_class, _compConfig]
    if (count _pickerPool > 0) then {
        {
            private _entry = _x;
            private _class = _entry;
            private _entrySize = "";
            private _entryCat = "";
            private _pipeIdx = _entry find "|";
            if (_pipeIdx > 0) then {
                _class = _entry select [0, _pipeIdx];
                private _rest = _entry select [_pipeIdx + 1];
                private _pipe2 = _rest find "|";
                if (_pipe2 > 0) then {
                    _entryCat  = _rest select [0, _pipe2];
                    _entrySize = _rest select [_pipe2 + 1];
                } else {
                    _entryCat = _rest;
                };
            };
            private _comp = [];
            if (_entrySize != "" && {_entrySize != "Unspecified"}) then {
                // Qualified path: pull only compositions matching class +
                // size. Lets BIS Checkpoint_BLU_F (Large) and (Medium) be
                // chosen independently rather than collapsing to a random
                // size.
                private _compDef = ([_compType, [_class], [_entrySize], _fac] call ALiVE_fnc_getCompositions);
                if (count _compDef > 0) then { _comp = selectRandom _compDef };
            };
            if (count _comp == 0) then {
                _comp = [_class, _compType] call ALIVE_fnc_findComposition;
            };
            if (count _comp == 0) then {
                private _compDef = ([_compType, [_class], [], _fac] call ALiVE_fnc_getCompositions);
                if (count _compDef > 0) then { _comp = selectRandom _compDef };
            };
            if (count _comp > 0) then { _candidates pushBack [_class, _comp] };
        } forEach _pickerPool;
    };
    if (count _candidates == 0 && {!isNil "ALiVE_compositions_roadblocks"}) then {
        // Legacy mission-init override - one random pick from the global,
        // resolved via findComposition (matches original behaviour).
        private _class = selectRandom ALiVE_compositions_roadblocks;
        private _comp = [_class, _compType] call ALiVE_fnc_findComposition;
        if (count _comp > 0) then { _candidates pushBack [_class, _comp] };
    };
    if (count _candidates == 0) then {
        // Category fallback. Pull up to 3 random Medium/Small CheckpointsBarricades
        // entries so the validator has alternates to try if the closest
        // road point doesn't suit the first pick.
        private _pool = [_compType, ["CheckpointsBarricades"], ["Medium","Small"], _fac] call ALiVE_fnc_getCompositions;
        if (count _pool > 0) then {
            private _shuffled = +_pool;
            private _take = (count _shuffled) min 3;
            for "_k" from 1 to _take do {
                private _c = _shuffled deleteAt (floor random count _shuffled);
                _candidates pushBack [configName _c, _c];
            };
        };
    };

    if (count _candidates == 0) exitWith {
        ["CMP createRoadblock - no candidate compositions for faction %1 (%2) at %3", _fac, _compType, _roadpos] call ALiVE_fnc_dump;
    };

    // Multi-class fitment search. Shuffle once and iterate; first that
    // passes the validator wins. Validator handles snap-to-road, slope,
    // surface, static-obstacle, building-footprint and clearance using
    // the composition's own envelope (from getCompositionRadius). Search
    // radius 60 m matches the existing roadpoint spacing - we want the
    // validator to tolerate a small offset along the road but not jump
    // to a totally different stretch.
    private _shuffled = +_candidates;
    private _spawnedComp = configNull;
    private _spawnedClass = "";
    private _spawnedSafePos = position _roadpos;
    private _spawnedSafeDir = 0;
    while {count _shuffled > 0 && {isNull _spawnedComp}} do {
        private _pick = _shuffled deleteAt (floor random count _shuffled);
        _pick params ["_class", "_comp"];
        private _envelope = ([_comp] call ALiVE_fnc_getCompositionRadius) max 15;
        private _validatorResult = [position _roadpos, 60, _envelope, "roadblock", -1, _debug] call ALiVE_fnc_findCompositionSpawnPosition;
        if (count _validatorResult > 0) then {
            _validatorResult params ["_sp", "_sd"];
            _spawnedComp     = _comp;
            _spawnedClass    = _class;
            _spawnedSafePos  = _sp;
            _spawnedSafeDir  = _sd;
        };
    };

    if (isNull _spawnedComp) exitWith {
        // ["CMP createRoadblock [%1] - no candidate fit at roadpoint %2 (%3 candidates tried, validator rejected all - slope / clearance / building footprint)", _fac, _roadpos, count _candidates] call ALiVE_fnc_dump;
    };

    // Checked again where the roadblock really goes, and recorded in the same step. The check at the top is on the
    // road point, but the spot found above can be up to 60 m from it; and on a slow server two callers could both
    // pass that check before either had recorded its roadblock. Either way two roadblocks ended up under 100 m apart
    // (#1100). isNil runs the check and the record with nothing in between.
    private _clear = false;
    isNil {
        if (({_spawnedSafePos distance2D _x < 100} count GVAR(ROADBLOCKS)) == 0) then {
            GVAR(ROADBLOCKS) pushBack _spawnedSafePos;
            _clear = true;
        };
    };
    if (!_clear) exitWith {};
    // where the roadblock went, by its road point, which is what this returns: the insurgents' disable action
    // looks for the roadblock there (ALiVE_fnc_INS_getRoadblockPosition)
    if (isNil QGVAR(ROADBLOCK_AT)) then {GVAR(ROADBLOCK_AT) = createHashMap};
    GVAR(ROADBLOCK_AT) set [getPosATL _roadpos, _spawnedSafePos];

    if (_debug) then {
        ["CMP createRoadblock [%1] - %2 spawned at %3 dir %4 (envelope=%5)", _fac, _spawnedClass, _spawnedSafePos, _spawnedSafeDir, ([_spawnedComp] call ALiVE_fnc_getCompositionRadius)] call ALiVE_fnc_dump;
        // Delete the cluster's queue marker (and its anchor) now that the
        // actual roadblock has spawned. CP / CPC name the queue marker
        // deterministically against the cluster centre so we can target
        // it from here without threading the name through the call args.
        // _pos is the cluster centre (param #1); matching format keeps
        // the two sites in lock-step.
        private _qName = format ["ALiVE_RB_Q_%1_%2", floor (_pos select 0), floor (_pos select 1)];
        deleteMarker _qName;
        deleteMarker (_qName + "_anchor");
        // ColorBrown to distinguish from the civilian cluster palette
        // (HQ=Black, Power=Yellow, Comms=White, Marine=Blue, Rail=Khaki,
        // Fuel=Orange, Construction=Pink, Settlement=Green) and from
        // the per-module placement markers (mil_placement = blue,
        // mil_placement_custom = orange). No emitter id - roadblocks
        // land at unique road points so the compass-slot offset doesn't
        // apply. Deterministic name lets fnc_RB_recapture replace the
        // marker on capture rather than stack a second one over it.
        private _rbMarkerName = format ["ALiVE_RB_M_%1_%2", floor (_spawnedSafePos select 0), floor (_spawnedSafePos select 1)];
        [_spawnedSafePos, 1, format ["RoadBlock - %1 (%2)", _fac, _spawnedClass], "ColorBrown", "", _rbMarkerName] call ALiVE_fnc_placeDebugMarker;
    };

    // Walk the composition class list - used downstream by getParkingPosition
    // to avoid parking the road-side vehicle on top of one of its own statics.
    _checkpoint     = _spawnedComp;
    _checkpointComp = _spawnedComp;
    private _config = _checkpoint;
    if (typeName _checkpoint == "ARRAY") then {
        _config = [_checkpoint, configFile] call BIS_fnc_configPath;
    };
    private _compClassnames = [];
    private _objects = [];
    // A bar gate or road barrier is built across the road it closes, so its own direction in the composition is the
    // way the road runs through it. The composition is turned by that much, which faces it along the road whichever way
    // its maker laid it out. ALiVE's own checkpoints have their gates at 0 or 180 and are unchanged; a composition
    // with no gate keeps the road's direction, as before.
    // (to within 20 degrees: hand-placed barriers sit at 359 or 4 as often as 0, and the small ones are set at a slant)
    // A bar gate wins over road barriers: CheckpointBunkers2 has its gate at 0 and road barriers set at a slant
    // round it, and the first of those is listed before the gate.
    private _gateDir = 999;
    private _barrierDir = 999;
    for "_i" from 0 to ((count _config) - 1) do {
        private _item = _config select _i;
        if (isClass _item) then {
            private _class = getText(_item >> "vehicle");
            _objects pushback _class;
            private _c = toLower _class;
            private _isGate = (_c find "bargate") > -1;
            if ((_isGate && {_gateDir == 999}) || {_barrierDir == 999 && {(_c find "roadbarrier") > -1}}) then {
                private _d = (getNumber (_item >> "dir")) mod 180;
                if (_d > 90) then { _d = _d - 180 };
                if (_isGate) then { _gateDir = _d } else { _barrierDir = _d };
            };
        };
    };
    {
        if !(_x in _compClassnames) then { _compClassnames pushback _x };
    } forEach _objects;

    _direction = _spawnedSafeDir;
    // a road barrier alone only when it is clearly laid across the layout (60 degrees or more): barriers at a slant
    // beside a workshop or service station are dressing, not a gate
    if (_gateDir == 999 && {_barrierDir != 999} && {abs _barrierDir >= 60}) then { _gateDir = _barrierDir };
    if (_gateDir != 999 && {abs _gateDir > 20}) then {
        _direction = (_spawnedSafeDir - _gateDir + 360) mod 360;
        ["CMP createRoadblock [%1] - %2 has its gate at %3 degrees, so it is turned to face along the road (%4 to %5)", _fac, _spawnedClass, _gateDir, round _spawnedSafeDir, round _direction] call ALiVE_fnc_dump;
    };

    // Spawn composition
    [_checkpoint,_spawnedSafePos,_direction,_fac] spawn {[_this select 0, _this select 1, _this select 2, _this select 3] call ALiVE_fnc_spawnComposition};
    if (_dismantle) then { [_spawnedSafePos, 30, "roadblock"] call ALIVE_fnc_addDismantleAction };

    _result pushback _roadpos;

    // Place a vehicle at side of road
    private _vehicleTypes = [1, _fac, "Car"] call ALiVE_fnc_findVehicleType;
    _vehicleTypes = _vehicleTypes - (missionNamespace getVariable ["ALiVE_PLACEMENT_VEHICLEBLACKLIST", []]);
    // no rocket or gun trucks: a faction's artillery is a car too, and stood at a roadblock, never firing (#1200)
    _vehicleTypes = _vehicleTypes select { !([_x] call ALIVE_fnc_isArtillery) };

    if (count _vehicleTypes > 0) then {
        _vehtype = selectRandom _vehicleTypes;

        // randomise 50/50 spawn...
        private _randomVehicleDice = round(random 99);
        if (_randomVehicleDice % 2 == 0) then {
            if (!isNil "_vehtype") then {
                private _parkingPosition = [_vehtype, _roadpos, _compClassnames, false] call ALIVE_fnc_getParkingPosition;
                if (count _parkingPosition > 0) then {
                    private _parkPosition = _parkingPosition select 0;
                    private _parkDirection = _parkingPosition select 1;
                    if !(isnil "ALiVE_ProfileHandler") then {
                        // isSPE false: true skipped the spawn validator, so a car parked against a tree or
                        // wall was created there with CAN_COLLIDE and blew up (Jman 14 Oct 2026). The
                        // validator keeps a clear spot and its heading as they are, so the parking still holds.
                        _vehicle = [_vehtype, [_fac call ALiVE_fnc_factionSide] call ALiVE_fnc_sideToSideText, _fac, _parkPosition, _parkDirection, true, _fac, [], false] call ALiVE_fnc_createProfileVehicle;
                        // Remember which module placed it: a label only, it does not pin the vehicle.
                        if (!isNil "_vehicle" && {_vehicle isEqualType []}) then { if (isNil "ALIVE_profilePlacedBy") then { ALIVE_profilePlacedBy = [] call ALIVE_fnc_hashCreate }; [ALIVE_profilePlacedBy, [_vehicle, "profileID"] call ALIVE_fnc_hashGet, "roadblock"] call ALIVE_fnc_hashSet };
                    } else {
                        // No-profile-handler fallback path: route through the
                        // unified vehicle spawn validator (#850 Phase 2) so
                        // the roadblock vehicle gets the same bbox-aware
                        // footprint clearance + geometry sweep that profile
                        // activations get. Without this the vehicle just
                        // takes _parkPosition unvalidated and can spawn
                        // through walls / fences. Falls back to _parkPosition
                        // if the validator can't find a clear spot - the
                        // allowDamage window below catches the residual case.
                        private _spawnResult = [_vehtype, _parkPosition, 50, "auto", _parkDirection] call ALiVE_fnc_findVehicleSpawnPosition;
                        if (count _spawnResult >= 2) then {
                            _parkPosition = _spawnResult select 0;
                            _parkDirection = _spawnResult select 1;
                        };
                        _vehicle = createVehicle [_vehtype, _parkPosition, [], 0, "NONE"];
                        _vehicle setDir _parkDirection;
                        _vehicle setposATL (getposATL _vehicle);
                        // Same allowDamage settle pattern as the profile path -
                        // if the vehicle did spawn slightly clipped, the engine
                        // gets time to resolve before damage re-engages.
                        _vehicle allowDamage false;
                        [{_this allowDamage true;}, _vehicle, 15] call CBA_fnc_waitAndExecute;
                    };
                    if(_debug) then {
                        ["ALIVE_fnc_createRoadBlock _vehicleClass: %1, _parkPosition: %2, _parkDirection: %3", _vehtype, _parkPosition, _parkDirection] call ALiVE_fnc_dump;
                    };
                };
            };
        };
    };

    // Static weapons beside the roadblock, one each side of the road, facing out along it either way (#1194).
    // The faction's own guns (no drones or mortars); with none, its side's standard HMG only when the module asks. The guards garrison 30 m
    // round the roadblock and man any static weapon in that, so nothing else is needed to crew them.
    if (_staticWeapons > 0) then {
        // read from config: ALiVE_fnc_findVehicleType leaves every static weapon out. Kept per faction.
        if (isNil "ALiVE_roadblockGuns") then { ALiVE_roadblockGuns = createHashMap };
        // a gun has a main turret and is not one of CBA's invisible targets, which are static weapons too
        private _guns = ALiVE_roadblockGuns get _fac;
        if (isNil "_guns") then {
            _guns = (("getNumber (_x >> 'scope') >= 2 && {configName _x isKindOf 'StaticWeapon'} && {isClass (_x >> 'Turrets' >> 'MainTurret')} && {getArray (_x >> 'Turrets' >> 'MainTurret' >> 'magazines') isNotEqualTo []} && {((toLower configName _x) find 'invisibletarget') < 0}
                && {getNumber (_x >> 'isUav') != 1} && {getNumber (_x >> 'artilleryScanner') != 1}" configClasses (configFile >> "CfgVehicles"))
                select { getText (_x >> "faction") == _fac }
                // an anti-aircraft launcher (every round it has locks on air only) stands at a checkpoint with
                // nothing to aim at, and its crew fired it off at nothing (#1220)
                select { (getArray (_x >> "Turrets" >> "MainTurret" >> "magazines") findIf {
                    getNumber (configFile >> "CfgAmmo" >> getText (configFile >> "CfgMagazines" >> _x >> "ammo") >> "airLock") < 2 }) >= 0 }) apply { configName _x };
            ALiVE_roadblockGuns set [_fac, _guns];
        };
        ["CMP createRoadblock [%1] - the faction's own static weapons: %2", _fac, _guns] call ALiVE_fnc_dump;
        if (_guns isEqualTo [] && {!_staticFallback}) then {
            ["CMP createRoadblock [%1] - the faction has no static weapons of its own, so this roadblock gets none", _fac] call ALiVE_fnc_dump;
        };
        if (_guns isEqualTo [] && {_staticFallback}) then {
            _guns = [switch (_fac call ALiVE_fnc_factionSide) do { case west: {"B_HMG_01_high_F"}; case resistance: {"I_HMG_01_high_F"}; default {"O_HMG_01_high_F"} }];
        };
        private _reach = 6 + (([_spawnedComp] call ALiVE_fnc_getCompositionRadius) min 12) * 0.5;
        // after the composition is up (it is spawned above), so the guns are not set inside its objects
        if (_guns isNotEqualTo []) then {
            [_guns, _staticWeapons min 2, _spawnedSafePos, _spawnedSafeDir, _reach, _fac] spawn {
                params ["_guns", "_count", "_centre", "_roadDir", "_reach", "_fac"];
                sleep 3;
                for "_i" from 0 to (_count - 1) do {
                    private _cls = selectRandom _guns;
                    private _side = [90, -90] select _i;
                    private _face = (_roadDir + ([0, 180] select _i)) mod 360;
                    private _p = _centre getPos [_reach, _roadDir + _side];
                    private _spot = [_cls, _p, 12, "auto", _face] call ALiVE_fnc_findVehicleSpawnPosition;
                    if (count _spot >= 2) then { _p = _spot select 0 };
                    private _gun = createVehicle [_cls, _p, [], 0, "NONE"];
                    // with no room at the side, the search can set it down in the roadblock's middle, on the road it
                    // blocks, where no way is "out" and it pointed back across the roadblock: that roadblock does without it
                    if ((_centre distance2D _gun) < 4) then {
                        ["CMP createRoadblock [%1] - no room beside the road for static weapon %2 at %3, left out", _fac, _cls, mapGridPosition _gun] call ALiVE_fnc_dump;
                        deleteVehicle _gun;
                    } else {
                        // moved round to the far side of the roadblock to find room, it would face back across it (#1222):
                        // it faces along the road, whichever way leads away from the roadblock's middle. Judged from where
                        // it stands, as createVehicle can move it on again to clear room
                        if (abs ((((_centre getDir _gun) - _face) + 540) mod 360 - 180) > 90) then {
                            _face = (_face + 180) mod 360;
                        };
                        // With something solid in front of the barrel it turns to the nearest clear way, never
                        // back across the roadblock (#1222). Walled in all round, as it is inside a bunker, it moves to clear ground farther out
                        // that has a view, up to 10 m on; with none of that either, it faces the way it sees furthest (#1321).
                        _gun setDir _face;
                        private _muzzle = _gun selectionPosition [getText (configOf _gun >> "Turrets" >> "MainTurret" >> "gunBeg"), "Memory"];
                        private _height = if (_muzzle isEqualTo [0,0,0]) then { 1 } else { ((((_gun modelToWorldWorld _muzzle) select 2) - getTerrainHeightASL (getPosASL _gun)) max 0.4) min 2.5 };
                        // how far it sees from a place one way, at barrel height over the ground, up to a distance
                        private _fnc_sees = {
                            params ["_at", "_dir", "_far", ["_up", _height]];
                            private _from = [_at select 0, _at select 1, getTerrainHeightASL _at + _up];
                            private _to = _from getPos [_far, _dir];
                            _to set [2, getTerrainHeightASL _to + _up];
                            private _hit = lineIntersectsSurfaces [_from, _to, _gun, objNull, true, 1, "GEOM", "FIRE"];
                            if (_hit isEqualTo []) then { _far } else { _from distance ((_hit select 0) select 0) }
                        };
                        // the way to face from a place, and how far it sees there
                        private _fnc_face = {
                            params ["_at", "_ahead"];
                            private _best = [_ahead, -1];
                            {
                                private _dir = (_ahead + _x + 360) mod 360;
                                if (_x != 0 && {abs ((((_centre getDir _at) - _dir) + 540) mod 360 - 180) > 100}) then { continue };
                                private _sees = selectMin ([0, -5, 5] apply { [_at, _dir + _x, 20] call _fnc_sees });
                                if (_sees > (_best select 1)) then { _best = [_dir, _sees] };
                                if (_sees >= 20) exitWith {};
                            } forEach [0, 15, -15, 30, -30, 45, -45, 60, -60, 75, -75, 90, -90];
                            _best
                        };
                        private _moved = "";
                        ([getPosATL _gun, _face] call _fnc_face) params ["_dir", "_sees"];
                        if (_sees < 20) then {
                            {
                                private _at = _centre getPos [_reach + (_x select 0), (_centre getDir _gun) + (_x select 1)];
                                if (!isOnRoad _at && {!surfaceIsWater _at} && {((surfaceNormal _at) select 2) > 0.95}
                                    && {private _low = AGLToASL [_at select 0, _at select 1, 0.2]; (lineIntersectsSurfaces [_low, _low vectorAdd [0, 0, 20], _gun, objNull, true, 1, "GEOM", "FIRE"]) isEqualTo []}
                                    && {[0, 45, 90, 135, 180, 225, 270, 315] findIf { ([_at, _x, 2.5] call _fnc_sees) < 2.5 || {([_at, _x, 2.5, 0.3] call _fnc_sees) < 2.5} } < 0}) then {
                                    private _away = _centre getDir _at;
                                    private _ahead = if (abs (((_away - _roadDir) + 540) mod 360 - 180) > 90) then { (_roadDir + 180) mod 360 } else { _roadDir };
                                    private _there = [_at, _ahead] call _fnc_face;
                                    if ((_there select 1) >= 20) then {
                                        _dir = _there select 0;
                                        _sees = 20;
                                        _moved = format [", moved %1 m to see out", round (_gun distance2D _at)];
                                        _gun setPosATL [_at select 0, _at select 1, 0.1];
                                    };
                                };
                                if (_moved != "") exitWith {};
                            } forEach [[2, 0], [2, 25], [2, -25], [4, 0], [4, 25], [4, -25], [6, 0], [6, 25], [6, -25], [8, 0], [8, 25], [8, -25], [10, 0], [10, 25], [10, -25]];
                        };
                        _face = _dir;
                        _gun setDir _face;
                        // its gunner looks that way too, whenever the guards man it (groupGarrison)
                        _gun setVariable ["ALiVE_watchDir", _face];
                        _gun setVectorUp (surfaceNormal (getPosATL _gun));
                        ["CMP createRoadblock [%1] - static weapon %2 at %3, facing %4, %5 deg from straight out of the roadblock, %6 m from its middle, sees %7 m%8", _fac, _cls, mapGridPosition _gun, round _face, round abs ((((_centre getDir _gun) - _face) + 540) mod 360 - 180), round (_centre distance2D _gun), round _sees, _moved] call ALiVE_fnc_dump;
                    };
                };
            };
        };
    };

    // Spawn static virtual group if Profile System is loaded and get them to defend
    if !(isnil "ALiVE_ProfileHandler") then {
        // The roadblock's objects, so its guards can find its own posts each time they spawn: its middle, how far
        // its objects reach and their classes.
        private _roadblockPosts = [_spawnedSafePos, [_spawnedComp] call ALiVE_fnc_getCompositionRadius, _compClassnames];
        private _guards = [];
        for "_g" from 1 to (1 max (_guardGroups min 4)) do {
            private _group = ["Infantry",_fac] call ALIVE_fnc_configGetRandomGroup;
            _guards append ([_group, _spawnedSafePos, random(360), true, _fac, true, false, "STEALTH", _onEachSpawn, _onEachSpawnOnce] call ALIVE_fnc_createProfilesFromGroupConfig);
        };
        ["ALIVE_fnc_createRoadBlock [%1] - %2 guard group(s) and %3 patrol group(s) from ALIVE_fnc_configGetRandomGroup", _fac, 1 max (_guardGroups min 4), 0 max (_patrolGroups min 4)] call ALiVE_fnc_dump;

        // Patrol groups walk the ground round the roadblock instead of holding it. They are pinned to it the
        // same way as the guards, so the commander never takes them away.
        private _patrols = [];
        for "_g" from 1 to (0 max (_patrolGroups min 4)) do {
            private _group = ["Infantry",_fac] call ALIVE_fnc_configGetRandomGroup;
            _patrols append ([_group, _spawnedSafePos getPos [20, random 360], random(360), true, _fac, true, false, "SAFE", _onEachSpawn, _onEachSpawnOnce] call ALIVE_fnc_createProfilesFromGroupConfig);
        };
        {
            if (([_x,"type"] call ALiVE_fnc_HashGet) == "entity") then {
                [_x, "setActiveCommand", ["ALIVE_fnc_ambientMovement","spawn",[150,"SAFE",[0,0,0]]]] call ALIVE_fnc_profileEntity;
                [_x,"busy",true] call ALIVE_fnc_hashSet; [_x, "busyReason", "roadblock"] call ALIVE_fnc_hashSet;
                private _pid = [_x,"profileID",""] call ALiVE_fnc_HashGet;
                if (_pid != "") then {
                    if (isNil "ALIVE_profileStationary") then { ALIVE_profileStationary = [] call ALIVE_fnc_hashCreate; };
                    [ALIVE_profileStationary, _pid, true] call ALIVE_fnc_hashSet; if (isNil "ALIVE_profileStationaryBy") then { ALIVE_profileStationaryBy = [] call ALIVE_fnc_hashCreate }; [ALIVE_profileStationaryBy, _pid, "roadblock"] call ALIVE_fnc_hashSet;
                };
            };
        } forEach _patrols;

        {
            if (([_x,"type"] call ALiVE_fnc_HashGet) == "entity") then {
                // The empty ninth slot says this caller has a list and it is empty, which
                // keeps the checkpoint guards off the mission's pooled one. A listed house
                // class near the road would otherwise outrank the roadblock itself, and
                // these guards are registered stationary below, so nothing would ever move
                // them back and the checkpoint would stand empty for the rest of the run.
                // The [0,0,0] centre is the same argument: the checkpoint is what these men
                // hold, not the objective around it, so the 30 m stays drawn on them (#1016).
                // Slot fourteen is the roadblock itself, so the guards take its own posts, the highest first (#1184).
                // The slots between are each one's default.
                [_x, "setActiveCommand", ["ALIVE_fnc_garrison","spawn",[30,"false",[0,0,0],"",1, _guardPatrolPercentage, "SAFE", "LIMITED", "", true, 0, true, false, false, _roadblockPosts]]] call ALIVE_fnc_profileEntity;
                [_x,"busy",true] call ALIVE_fnc_hashSet; [_x, "busyReason", "roadblock"] call ALIVE_fnc_hashSet;
                // Hold the roadblock: register the guard "stationary" so
                // OPCOM/TACOM never drains it (busy alone doesn't cover the QRF path).
                // Saved with the profile, so a persistent reload pins it again.
                private _pid = [_x,"profileID",""] call ALiVE_fnc_HashGet;
                if (_pid != "") then {
                    if (isNil "ALIVE_profileStationary") then { ALIVE_profileStationary = [] call ALIVE_fnc_hashCreate; };
                    [ALIVE_profileStationary, _pid, true] call ALIVE_fnc_hashSet; if (isNil "ALIVE_profileStationaryBy") then { ALIVE_profileStationaryBy = [] call ALIVE_fnc_hashCreate }; [ALIVE_profileStationaryBy, _pid, "roadblock"] call ALIVE_fnc_hashSet;
                };
            };
        } foreach _guards;

    // else spawn real AI and get them to defend
    } else {
        // Passed in: a spawn does not inherit the scope it was started from, and without it
        // these guards patrolled at fifty whatever the module said.
        [_vehicle, _spawnedSafePos, _fac, _guardPatrolPercentage, _staticWeapons] spawn {
            private["_roadpos","_fac","_vehicle","_side","_blockers","_guardPatrolPercentage"];

            _vehicle = _this select 0;
            _roadpos = _this select 1;
            _fac = _this select 2;
            _guardPatrolPercentage = _this select 3;
            _side = _fac call ALiVE_fnc_factionSide;

            // Spawn group and get them to defend
            _blockers = [_roadpos, _side, "Infantry", _fac] call ALiVE_fnc_randomGroupByType;
            ["guard", [_blockers]] call ALiVE_fnc_modConflicts;
            if !(isNull _vehicle) then {
                _blockers addVehicle _vehicle;
            };

            // with static weapons, until they are set up (3 s after the roadblock), so the guards man them
            sleep ([1, 4] select ((_this select 4) > 0));

            ["ALIVE_fnc_createRoadBlock [%1] - Calling ALIVE_fnc_groupGarrison", _fac] call ALiVE_fnc_dump;

            [_blockers, _roadpos, 100, true, false, 1, nil, _guardPatrolPercentage] call ALIVE_fnc_groupGarrison;
        };
    };

    // Register the capture watchdog. Tracks defender vs attacker presence
    // in the composition's envelope; if defenders die and attackers hold
    // for 30s, dominant attacker faction takes over via fnc_RB_recapture.
    // Anchor state stored on an invisible Logic object at the spawn pos.
    private _compReach = [_spawnedComp] call ALiVE_fnc_getCompositionRadius;
    private _watchdogEnv = _compReach max 15;
    [_spawnedSafePos, _fac, _spawnedClass, _watchdogEnv, _debug, _guardPatrolPercentage, [_spawnedSafePos, _compReach, _compClassnames]]
        call ALIVE_fnc_RB_captureWatchdog;

    };
};

_result;
