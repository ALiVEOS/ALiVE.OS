#include "\x\alive\addons\x_lib\script_component.hpp"
SCRIPT(spawnComposition);

#define MAP_TYPES_BUILDING          ["BUILDING","HOUSE","RUIN","BUNKER","BUSSTOP","CHAPEL","CHURCH","CROSS","FOUNTAIN","POWER LINES","FUELSTATION","HIDE","HOSPITAL","LIGHTHOUSE","TRANSMITTER","VIEW-TOWER","WATERTOWER","FORTRESS","POWERSOLAR","POWERWAVE","POWERWIND"]
#define MAP_TYPES_VEGETATION        ["TREE","SMALL TREE","BUSH","FOREST BORDER","FOREST SQUARE","FOREST TRIANGLE","FOREST"]
#define MAP_TYPES_WALL              ["FENCE","WALL"]
#define MAP_TYPES_MISC              ["ROCK","ROCKS","QUAY","RAILWAY","SHIPWRECK","STACK","TOURISM"]

#define CATEGORY_COMP               [MAP_TYPES_BUILDING,MAP_TYPES_WALL,MAP_TYPES_VEGETATION,MAP_TYPES_MISC]


/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_spawnComposition

Description:
Spawn a composition
Modified version of BIS_fnc_objectMapper to suit Zeus composition configs

Parameters:
Config - group
Array - position
Scalar - direction
String - Faction

Returns:

Examples:
(begin example)
//
_result = [] call ALIVE_fnc_spawnComposition;
(end)

See Also:

Author:
ARJay
Jman
---------------------------------------------------------------------------- */

params ["_config","_position","_azi","_faction"];

private _configFaction = if (!isNil "ALiVE_fnc_factionCompilerGetConfigFaction") then {[_faction] call ALiVE_fnc_factionCompilerGetConfigFaction} else {_faction};

if (!isNil "ALiVE_compSpawn_debug" && {ALiVE_compSpawn_debug}) then {
    ["Spawning Composition: %1", _this] call ALiVE_fnc_dump;
};

// #850 diagnostic: confirms spawnComposition was reached at all,
// before any per-object filter. Useful when COMP-VEHICLE lines are
// missing - tells whether the composition pipeline is firing or
// whether the spawn is happening on a different path entirely.
if (!isNil "ALiVE_vehicleSpawn_debug" && {ALiVE_vehicleSpawn_debug}) then {
    ["[ALiVE VehSpawn DEBUG] COMP-START config=%1 position=%2 azi=%3 faction=%4",
        if (typeName _config == "CONFIG") then {configName _config} else {str _config},
        _position, _azi, _faction] call ALiVE_fnc_dump;
};

private ["_posX", "_posY"];
_posX = _position select 0;
_posY = _position select 1;

// Workaround until LSD fixes ZEC compositions
private _brokenCheckpoints = [
    "CheckpointWatchtower",
    "CheckpointBunker",
    "CheckpointSandbags2",
    "CheckpointTower",
    "CheckpointBunkers",
    "CheckpointHBarrier"
];


// The config may arrive as an array path; resolve it before the clearing
// below, which now needs to know how big the composition is. Nothing above
// this point reads _config.
if (typename _config == "ARRAY") then {
    _config = [_config, configFile] call BIS_fnc_configPath;
};

// Hide Terrain objects around composition
private _hideLocaly = false;
private _flags = 12 call bis_fnc_decodeFlags2;
// Clear ground to suit the composition rather than always twenty metres.
// Twenty is fine for a checkpoint and far too little for a camp: the middle
// came out clear while trees stood through the huts around the edge. The
// envelope is a diameter, so halve it and allow a little past the outermost
// object. Small compositions stay at twenty exactly as before.
//
// Guarded because x_lib declares no dependency on main, and this file already
// reaches upward the same careful way elsewhere. If the function is not there,
// behaviour is exactly what it was.
private _radius = 20;
if (!isNil "ALiVE_fnc_getCompositionRadius") then {
    _radius = 20 max (((([_config] call ALiVE_fnc_getCompositionRadius) / 2) + 5));
};
private _hidingCode = switch (true) do
{
    case (_hideLocaly && isServer):
    {
        {
            _x hideObject true;
            _x allowDamage false;
        };
    };
    case (_hideLocaly && !isServer):
    {
        {_x hideObject true;};
    };
    default
    {
        {
            if (_x isEqualType objNull && {!(_x isKindOf "Logic")} ) then {
                _x hideObjectGlobal true;
                _x allowDamage false;
                //["Removing object: %1", _x] call ALiVE_fnc_dump;
            };
        };
    };

};

{
    if (_x == 1) then
    {
        private _found = nearestTerrainObjects [_position,CATEGORY_COMP select _forEachIndex,_radius,false,true];
        if (!isNil "ALiVE_compSpawn_debug" && {ALiVE_compSpawn_debug}) then {
            ["Removing objects: %1", CATEGORY_COMP select _forEachIndex] call ALiVE_fnc_dump;
            _found call ALiVE_fnc_inspectArray;
        };
        _hidingCode forEach (_found inAreaArray [_position, _radius, _radius]);
    };
}
forEach _flags;


/*
if (configName _config in _brokenCheckpoints) then {
    _azi = [_azi + 90] call ALiVE_fnc_modDegrees;
};
*/

//Function to multiply a [2, 2] matrix by a [2, 1] matrix
private _multiplyMatrixFunc =
{
    private ["_array1", "_array2", "_result"];
    _array1 = _this select 0;
    _array2 = _this select 1;

    _result =
    [
        (((_array1 select 0) select 0) * (_array2 select 0)) + (((_array1 select 0) select 1) * (_array2 select 1)),
        (((_array1 select 1) select 0) * (_array2 select 0)) + (((_array1 select 1) select 1) * (_array2 select 1))
    ];

    _result
};

private _objects = [];
private _positions = [];
private _azis = [];
private _created = [];
private _isFurniture = false;

if (str(_config) find "Furniture" != -1) then {
    _isFurniture = true;
};

for "_i" from 0 to ((count _config) - 1) do {
    private _item = _config select _i;

    if (isClass _item) then {
        _objects pushback (getText(_item >> "vehicle"));
        _positions pushback (getArray(_item >> "position"));
        _azis pushback (getNumber(_item >> "dir"));
    };
};

// Loose props and static weapons, held still until everything is up: see below the loop
private _held = [];
private _build = [false, time];   // let go yet, and when the last piece went up
private _letGo = {
    params ["_held", "_build"];
    if (_build select 0) exitWith {};
    _build set [0, true];
    // not one the load has put in its saved place (fnc_setObjectState), nor one stowed in a vehicle, which is off for that
    {
        _x params ["_piece"];
        if (!isNull _piece && {!isNil {_piece getVariable "ALiVE_compositionHeld"}} && {!isObjectHidden _piece} && {isNull (_piece getVariable ["ALiVE_sys_logistics_CONTAINER", objNull])}) then { _piece enableSimulationGlobal true };
    } forEach _held;
};
// if the build stops part way, nothing stays frozen: let go 20 s after the last piece
[{ params ["", "_build"]; (_build select 0) || {time - (_build select 1) > 20} }, _letGo, [_held, _build]] call CBA_fnc_waitUntilAndExecute;

private _startPos = [0,0,0];
for "_i" from 0 to ((count _objects) - 1) do {
    private _object = _objects select _i;
    private _relPos = _positions select _i;
    private _azimuth = _azis select _i;

    //Rotate the relative position using a rotation matrix
    private _rotMatrix =
    [
        [cos _azi, sin _azi],
        [-(sin _azi), cos _azi]
    ];
    private _newRelPos = [_rotMatrix, _relPos] call _multiplyMatrixFunc;

    //Backwards compatability causes for height to be optional
    private _z = if ((count _relPos) > 2) then {_relPos select 2} else {0};

    private _newPos = [_posX + (_newRelPos select 0), _posY + (_newRelPos select 1), _z];

    //Create the object and make sure it's in the correct location
    // Made and moved in one go (isNil), so nothing else can run while it is still at the map corner. Player Logistics
    // names a saved object after where it was made: pieces it saw at the corner got the corner's name, every one of a
    // class shared one saved record, and crates lost their contents after a restart.
    private _newObj = objNull;
    private _wrongFaction = false;
    isNil {
        _newObj = _object createVehicle _startPos; // TODO: simpleObject
        if (_isFurniture) then {
            _newObj enableSimulation false;
            _newPos = [_newPos select 0, _newPos select 1, (_newPos select 2) + (_position select 2)];
        };

        // if object is faction-specific
        // and doesn't belong to passed faction
        // delete it
        _wrongFaction = faction _newObj != _configFaction && {_newObj iskindof "LandVehicle" || {_newObj iskindof "FlagCarrier"}};
        if (_wrongFaction) then {
            deleteVehicle _newObj;
        } else {
            _newObj setDir (_azi + _azimuth);
            _newObj setPos _newPos;
            // setPos counts the height from a floor under the piece when there is one, not from the ground: a static weapon
            // for the top of a tower could end up a floor's height above it, and fell off. Its height is from the ground
            if (_z > 1 && {_newObj isKindOf "StaticWeapon"} && {!surfaceIsWater _newPos} && {((getPosATL _newObj) select 2) - _z > 1.5}) then { _newObj setPosATL _newPos };
            // and it is named after this spot even if it is carried off before Player Logistics first needs the name
            _newObj setVariable ["ALiVE_sys_logistics_STARTPOS", getPosATL _newObj];
            // a loose prop or a static weapon waits, with its physics off, for the pieces it stands on or beside
            if (!_isFurniture && {_newObj isKindOf "ThingX" || {_newObj isKindOf "StaticWeapon"}}) then {
                _newObj enableSimulationGlobal false;
                _newObj setVariable ["ALiVE_compositionHeld", true];
                _build set [1, time];
                _held pushBack [_newObj, getPosWorld _newObj, vectorDir _newObj, vectorUp _newObj];
            };
        };
    };

    if (!_wrongFaction) then {
        _created pushBack _newObj;

        // Composition-vehicle settle window + clip detection (#850).
        // Composition objects spawn at config-defined offsets from
        // the comp centre - we can't reposition them without breaking
        // the comp's spatial layout, so when the comp lands on
        // cluttered terrain a parked truck can clip into a wall or
        // building corner and detonate on the setPos settle.
        //
        // Strategy:
        //   - Suppress damage for 15 s while the engine resolves any
        //     clip-related physics.
        //   - At the 15 s mark, check whether the vehicle is still
        //     in trouble (accumulated damage > 0.1 or moving fast):
        //       - In trouble  -> freeze it as a decorative static
        //         (enableSimulationGlobal false). HQ comp vehicles
        //         are decorative anyway; freezing is preferable to
        //         letting allowDamage re-engage on a wreck-in-waiting.
        //       - Stable      -> re-enable damage so players can
        //         interact normally.
        //
        // Excludes furniture (already simulation-disabled above) and
        // non-vehicle props. Composition-level footprint validation
        // (Option B in the strategy memo) is the structural fix and
        // is deferred.
        if (_newObj isKindOf "AllVehicles" && {!_isFurniture}) then {
            _newObj allowDamage false;

            // Same debug flag as fnc_findVehicleSpawnPosition. Logs comp-
            // vehicle spawn position so the source path is identifiable
            // in the RPT (these spawns won't generate VehSpawn ENTER lines
            // because they bypass the validator).
            if (!isNil "ALiVE_vehicleSpawn_debug" && {ALiVE_vehicleSpawn_debug}) then {
                ["[ALiVE VehSpawn DEBUG] COMP-VEHICLE class=%1 pos=%2 dir=%3 (settle window applied, validator bypassed)",
                    typeOf _newObj, _newPos, _azi + _azimuth] call ALiVE_fnc_dump;
            };

            [{
                params ["_v"];
                if (isNull _v) exitWith {};
                private _stillBroken = (damage _v) > 0.1 || {(speed _v) > 1};
                if (_stillBroken) then {
                    // Vehicle is still struggling 15 s after spawn -
                    // almost certainly clipped. Freeze as a static
                    // decoration instead of letting damage re-engage
                    // on a wreck-in-waiting.
                    _v enableSimulationGlobal false;
                    if (!isNil "ALiVE_vehicleSpawn_debug" && {ALiVE_vehicleSpawn_debug}) then {
                        ["[ALiVE VehSpawn DEBUG] COMP-VEHICLE FROZEN class=%1 pos=%2 (post-settle clip detected: damage=%3 speed=%4)",
                            typeOf _v, getPosATL _v, damage _v, speed _v] call ALiVE_fnc_dump;
                    };
                } else {
                    _v allowDamage true;
                };
            }, [_newObj], 15] call CBA_fnc_waitAndExecute;
        };

    	// If vn trapdoor exists, 50% chance of spawning a tunnel. Random params.
    	if (typeOf _newObj == "Land_vn_o_trapdoor_01") then {
    		private _chance = [1,101] call BIS_fnc_randomInt;
			if (_chance >50) then {
				private _tunnelPosition = position _newObj;
				private _tunneltype = selectRandom [1,2,3,4,5,6];
				private _tunnelsize = selectRandom [2,3,4];
				private _tunnelClassname = selectRandom ["pavn_vc_local","pavn_vc_regional","pavn_vc_main"];
				private _classes = call compile getText(configfile >> "CfgVehicles" >> "vn_module_tunnel_init" >> "Attributes" >> "garrison_classnames_preselection" >> "values" >> _tunnelClassname >> "value");
				private _tunnelmoduleGroup = createGroup sideLogic;
			    private _tunnel = "vn_module_tunnel_init" createUnit [
				  	_tunnelPosition,
				 	 _tunnelmoduleGroup,
				  	format["this setVariable ['tunnel_position', %1, true]; this setVariable ['garrison_classnames_preselection', %2, true]; this setVariable ['garrison_side', 1, true]; this setVariable ['garrison_size', %3, true];  this setVariable ['BIS_fnc_initModules_disableAutoActivation', false, true];", _tunneltype, _classes, _tunnelsize]
				  ];
			 	  ["Placing tunnel entrance for tunnel %1 at %2, enemy are %3 man %4 group", _tunneltype, _tunnelPosition, _tunnelsize * 10, _tunnelClassname] call ALiVE_fnc_dump;
			    [_tunnelPosition] spawn
			    {
			        params["_tunnelPosition"];
			        private _object = objNull;
			        waitUntil { _object = _tunnelPosition nearestObject "Land_vn_o_trapdoor_01"; !isNull _object};
			        private _heightAdjust = random [0.2, 0.4, 0.5];
			        _object setpos [position _object select 0, position _object select 1, (position _object select 2) - _heightAdjust];
			    };

			};
			deleteVehicle _newObj;
		};
    };
};

// The pieces go up one at a time, so a static weapon listed before its tower fell to the ground, and a barrel or a water
// pump touching the piece put up after it was thrown, up to 50 m. They are let go once everything is standing. One that
// still ends up away from its place, or a weapon on its side, goes back, for the first ten seconds and unless it is in use
if (_held isNotEqualTo []) then {
    [_letGo, [_held, _build], 1] call CBA_fnc_waitAndExecute;
    {
        [{
            {
                _x params ["_piece", "_at", "_dir", "_up"];
                if (!isNull _piece && {!isNil {_piece getVariable "ALiVE_compositionHeld"}} && {alive _piece} && {!isObjectHidden _piece} && {isNull attachedTo _piece} && {crew _piece isEqualTo []}
                    && {!((_piece getVariable ["ALiVE_sys_logistics_KEEP", false]) isEqualTo true)}
                    && {((getPosWorld _piece) distance _at) > 1.5 || {_piece isKindOf "StaticWeapon" && {((vectorUp _piece) vectorDotProduct _up) < 0.7}}}) then {
                    _piece setVelocity [0, 0, 0];
                    _piece setVectorDirAndUp [_dir, _up];
                    _piece setPosWorld _at;
                };
            } forEach (_this select 0);
        }, [_held], _x] call CBA_fnc_waitAndExecute;
    } forEach [3, 6, 10];
    [{ { if (!isNull (_x select 0)) then { (_x select 0) setVariable ["ALiVE_compositionHeld", nil] } } forEach (_this select 0) }, [_held], 11] call CBA_fnc_waitAndExecute;
};

if (isNil QMOD(PCOMPOSITIONS)) then {
    MOD(PCOMPOSITIONS) = [] call ALiVE_fnc_hashCreate;
};

// Save Compositions to a hash. In one step (#1362): with another one built or removed between its position and its data,
// the two lists no longer belonged together, and a load built the wrong composition at a place
isNil {
    private _comp = [MOD(PCOMPOSITIONS), "compositions",[[],[]]] call ALiVE_fnc_hashGet;
    if !(_position in (_comp select 0)) then {
        (_comp select 0) pushBack _position;

        // Switch back original azi if broken checkpoint
        if (configName _config in _brokenCheckpoints) then {
            _azi = [_azi - 90] call ALiVE_fnc_modDegrees;
        };

        _config = [_config,[]] call BIS_fnc_configPath;

        (_comp select 1) pushBack [_config,_azi,_faction];
        [MOD(PCOMPOSITIONS), "compositions",_comp] call ALiVE_fnc_hashSet;
    };
};

// Men already standing where it was built are moved out of its objects (#1207): an AI commander's defences go up
// near the objectives its own men hold, and the site search does not count men as in the way.
if (!isNil "ALiVE_fnc_unitInObject" && {_created isNotEqualTo []}) then {
    private _reach = 5 + selectMax (_created apply { _x distance2D _position });
    { if (!isPlayer _x) then { [_x, true] call ALiVE_fnc_unitInObject } } forEach (_position nearEntities ["CAManBase", _reach]);
};

// Save created objects for removal during runtime
_charge = createVehicle ["ALIVE_DemoCharge_Remote_Ammo",_position, [], 0, "CAN_COLLIDE"];
_charge setvariable [QGVAR(COMPOSITION_OBJECTS),_created];
_charge enableSimulation false;
_charge hideObjectGlobal true;

