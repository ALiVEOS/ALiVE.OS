#include "\x\alive\addons\mil_IED\script_component.hpp"

SCRIPT(createIED);

#define SUPERCLASS ALIVE_fnc_baseClass
#define MAINCLASS ALIVE_fnc_ied
#define DEFAULT_IED_THREAT 60
#define DEFAULT_IED_CHARGE "ALIVE_IEDUrbanSmall_Remote_Ammo"

// IED - create IED(s) at location
// Parameters: position, size (m), the location's name in the IED store, (optional) how many,
// (optional, Jman) the exact spots to put them, in place of the ones found round the position
private ["_position","_town","_debug","_numIEDs","_j","_size","_posloc","_IEDs","_threat","_IEDData","_IEDcount", "_dud"];

if !(isServer) exitWith {["IED Not running on server!"] call ALiVE_fnc_dump;};

TRACE_1("IED",_this);

_debug = ADDON getVariable ["debug", false];
_threat = ADDON getVariable ["IED_Threat", DEFAULT_IED_THREAT];
// Resolved at module init by ALIVE_fnc_detectIEDIntegrations. Possible values:
//   "alive"      - full ALiVE pipeline (arm + proximity + disarm + charge).
//   "mine"       - createVehicle but skip ALiVE arming (legacy thirdParty=Yes).
//   "passive"    - createVehicle, no arming, no charge, no addAction.
//                  Engine handles via collision damage. For SOG punji sticks etc.
//   "engineMine" - createMINE (not createVehicle) so the engine arms the object
//                  as a proper mine. No ALiVE pipeline. For tripwire mines.
private _integrationMode = ADDON getVariable ["resolvedIntegrationMode", "alive"];
private _thirdParty       = (_integrationMode != "alive");   // legacy alias
private _isAlive          = (_integrationMode == "alive");
private _isPassive        = (_integrationMode == "passive");
private _isEngineMine     = (_integrationMode == "engineMine");

// The mission's own Additional Classes have nothing to set them off in the modes that leave arming
// to a mod or the engine, so ALiVE arms them there as it does in its own mode, unless they're
// mines. Left alone they were duds. Passive mode is left as it is: its objects hurt by contact,
// and a prop added there is meant to do the same, not to carry a charge.
private _additionalIED = ADDON getVariable ["resolvedAdditionalIEDClasses", []];
private _fnc_aliveArms = { _isAlive || {!_isPassive && {(_this in _additionalIED) && {!(_this isKindOf "MineBase")}}} };

// An IED stood at the integration's height above the ground (placementZ, -0.1 = half buried). The game sinks
// some classes further on its own: the vanilla IED mines the ACE integration places, the land ones by 0.11 m,
// so they ended up all but under the ground, and every return of the town (put back at the height they had
// sunk to) took them lower until nothing showed (NeisAEL on Discord, 3 Nov). Set back to the height asked for.
private _fnc_seat = {
    params ["_IED", "_z"];
    if (isNull _IED) exitWith {};
    private _p = getPosATL _IED;
    if ((_p select 2) < _z - 0.03) then { _IED setPosATL [_p select 0, _p select 1, _z] };
};

if (_thirdParty && _debug) then {
    ["MIL IED: Using non-alive integration mode: %1", _integrationMode] call ALiVE_fnc_dump;
};

_position = _this select 0;
_size = _this select 1;

if ((count _this) > 2) then {
    _town = _this select 2;
};

if ((count _this) > 3) then {
    _numIEDs = _this select 3;
} else {
    // IMPROVED: Reduced spawn formula - divisor changed from 50 to 150 for 67% reduction
    _numIEDs = round ((_size / 150) * ( _threat / 100));
    // Ensure minimum of 1 IED if threat > 0
    if (_numIEDs < 1 && _threat > 0) then {_numIEDs = 1;};
};

// Optional fifth argument: the exact spots to put them, in place of the ones found round the
// position. A Zeus places these by hand, so a player nearby doesn't stop them.
private _exactPositions = _this param [4, [], [[]]];

// ---- Clutter -------------------------------------------------------------------------------------------
// Decoy Clutter: how many spots with no IED by them get the same clutter in each area (0 = none, the default);
// Clutter Over IEDs: a piece on top of the IED as well as around it (#1286)
private _decoys = parseNumber format ["%1", ADDON getVariable ["Clutter_Decoys", 0]];
private _coverIED = (parseNumber format ["%1", ADDON getVariable ["Clutter_Cover", 0]]) > 0;
private _clutterPool = ADDON getVariable ["resolvedClutterClasses", [ADDON, "clutterClasses"] call MAINCLASS];
if (isNil QGVAR(CLUTTERED)) then { GVAR(CLUTTERED) = [] };

// How much clutter goes round a spot, and how: [pieces, spread in metres, nudge in metres, tries].
// By houses it is dense, 3 to 8 pieces within 40 m. On an open road it is sparse, 2 or 3 pieces tight to the spot,
// to break up the IED's silhouette against the verge.
private _fnc_clutterRule = {
    params ["_at"];
    if (!isOnRoad _at && {(_at nearObjects ["House", 40]) isNotEqualTo []}) then { [2 + ceil random 6, 40, 20, 10] } else { [1 + ceil random 2, 8, 12, 8] }
};

// One piece, nudged off the tarmac if it lands on a road. A bounded number of tries: in a dense town the nudge can keep
// landing on roads, and without a limit that hung mission init when a trigger fired at startup.
private _fnc_clutterPiece = {
    params ["_class", "_at", "_spread", "_step", "_tries"];
    // On the ground: the spot still carries the height of whatever it was taken from (a house's position is often
    // metres up), and clutter made there floated.
    private _clut = createVehicle [_class, [_at select 0, _at select 1, 0], [], _spread, "NONE"];
    _clut setVariable [QUOTE(ADDON), true];
    private _try = 0;
    while { isOnRoad _clut && {_try < _tries} } do {
        private _p = position _clut;
        _clut setPos [(_p select 0) - _step / 2 + random _step, (_p select 1) - _step / 2 + random _step, _p select 2];
        _try = _try + 1;
    };
    _clut
};

// Clutter round an IED, so it's not so obvious that there is one. Gives back the pieces it put down
private _fnc_clutterAround = {
    params ["_at"];
    if (_clutterPool isEqualTo []) exitWith { [] };
    ([_at] call _fnc_clutterRule) params ["_pieces", "_spread", "_step", "_tries"];
    private _made = [];
    for "_c" from 1 to _pieces do { _made pushBack ([selectRandom _clutterPool, _at, _spread, _step, _tries] call _fnc_clutterPiece) };
    _made
};

// The clutter round an IED stands only while its area is on, as the IED does (#1302). It was never taken away, so
// every town anyone had been near kept its clutter for good, about 5 pieces an IED, and on a long session they ran
// to hundreds. Where each piece stands is kept in the IED's record ([class, position, direction]), so it is saved
// with it; ALiVE_fnc_removeIED takes the pieces away when the area goes quiet, and the next visit puts the same ones
// back. An IED gone by then (set off, defused or cleared) takes its clutter with it.
private _fnc_keepClutter = {
    params ["_ID", "_data", "_pieces"];
    _pieces = _pieces select { !isNull _x };
    [_data, "IEDclutter", _pieces apply {
        private _p = getPosATL _x;
        [typeOf _x, [(round ((_p select 0) * 100)) / 100, (round ((_p select 1) * 100)) / 100, (round ((_p select 2) * 100)) / 100], round (getDir _x)]
    }] call ALiVE_fnc_hashSet;
    if (isNil QGVAR(CLUTTER)) then { GVAR(CLUTTER) = createHashMap };
    GVAR(CLUTTER) set [_ID, [_town, _pieces]];
    // a barrel or tyre can roll a few metres as it settles, and was then taken for one a player had moved and left
    // behind for good: where the pieces stand once they have settled is what is kept
    [_ID, _data, _pieces] spawn {
        params ["_ID", "_data", "_pieces"];
        sleep 10;
        private _now = GVAR(CLUTTER) getOrDefault [_ID, []];
        if ((_now param [1, []]) isNotEqualTo _pieces) exitWith {};
        private _layout = [_data, "IEDclutter", []] call ALiVE_fnc_hashGet;
        {
            if (!isNull _x && {_forEachIndex < count _layout}) then {
                private _p = getPosATL _x;
                _layout set [_forEachIndex, [typeOf _x, [(round ((_p select 0) * 100)) / 100, (round ((_p select 1) * 100)) / 100, (round ((_p select 2) * 100)) / 100], round (getDir _x)]];
            };
        } forEach _pieces;
    };
};

// Decoys stand only while the area's IED trigger is on, as its IEDs do: ALiVE_fnc_removeIED takes them away when the
// players leave and the next visit puts the same ones back. At most 150 pieces at once over the whole map. They go
// down a few at a time, so a town's worth doesn't cost one long frame.
private _fnc_decoys = {
    params ["_spots"];
    if (_decoys <= 0 || {_exactPositions isNotEqualTo []} || {_clutterPool isEqualTo []}) exitWith {};
    if (isNil QGVAR(DECOYS)) then { GVAR(DECOYS) = createHashMap };
    private _rec = GVAR(DECOYS) getOrDefault [_town, createHashMap, true];
    private _turn = (_rec getOrDefault ["turn", 0]) + 1;
    _rec set ["turn", _turn];
    if !("list" in _rec) then {
        _rec set ["list", []];
        // the spots an IED could have had, so a decoy stands where an IED would
        if (isNil "_spots") then { _spots = [_position, true, true, true, _size] call ALIVE_fnc_placeIED };
        private _taken = [];
        [[[GVAR(STORE), "IEDs"] call ALiVE_fnc_hashGet, _town, [] call ALiVE_fnc_hashCreate] call ALiVE_fnc_hashGet, {
            _taken pushBack ([_value, "IEDpos", [0, 0, 0]] call ALiVE_fnc_hashGet);
        }] call CBA_fnc_hashEachPair;
        private _players = [] call BIS_fnc_listPlayers;
        _spots = (_spots select {
            private _s = _x;
            (_taken findIf { (_x distance2D _s) < 25 }) < 0 && {(_players findIf { (_x distance2D _s) < 75 }) < 0}
        }) call BIS_fnc_arrayShuffle;
        _rec set ["spots", _spots select [0, _decoys]];
    };
    [_rec, _turn, _town, _clutterPool, _fnc_clutterRule, _fnc_clutterPiece, _debug] spawn {
        params ["_rec", "_turn", "_town", "_clutterPool", "_fnc_clutterRule", "_fnc_clutterPiece", "_debug"];
        private _fnc_room = {
            private _n = 0;
            { _n = _n + ({ !isNull (_x select 3) } count (_y get "list")) } forEach GVAR(DECOYS);
            _n < 150
        };
        private _list = _rec get "list";
        // what stood here on the last visit: [class, position, direction and up, object, has it been down]
        {
            if ((_rec get "turn") != _turn) exitWith {};
            _x params ["_class", "_pos", "_dirUp", "_obj"];
            if (isNull _obj && {call _fnc_room} && {(([] call BIS_fnc_listPlayers) findIf { (_x distance2D _pos) < 75 }) < 0}) then {
                private _entry = _x;
                isNil {
                    if ((_rec get "turn") == _turn) then {
                        private _new = createVehicle [_class, _pos, [], 0, "CAN_COLLIDE"];
                        _new setVariable [QUOTE(ADDON), true];
                        _new setVectorDirAndUp _dirUp; _new setPosATL _pos;
                        _entry set [3, _new]; _entry set [4, true];
                    };
                };
                sleep 0.05;
            };
        } forEach (_list select { true });
        // the spots not done yet, all of them on the first visit
        private _spots = _rec getOrDefault ["spots", []];
        private _later = [];
        while { _spots isNotEqualTo [] && {(_rec get "turn") == _turn} && {call _fnc_room} } do {
            private _at = _spots deleteAt 0;
            // not under a player's nose: that spot waits for the next visit
            if ((([] call BIS_fnc_listPlayers) findIf { (_x distance2D _at) < 75 }) > -1) then { _later pushBack _at; continue };
            ([_at] call _fnc_clutterRule) params ["_pieces", "_spread", "_step", "_tries"];
            for "_c" from 1 to _pieces do {
                isNil {
                    if ((_rec get "turn") == _turn) then {
                        private _new = [selectRandom _clutterPool, _at, _spread, _step, _tries] call _fnc_clutterPiece;
                        _list pushBack [typeOf _new, getPosATL _new, [vectorDir _new, vectorUp _new], _new, true];
                    };
                };
                sleep 0.05;
            };
        };
        _spots append _later;
        if (_debug) then { ["ALIVE-%1 IED: %2 pieces of decoy clutter standing at %3", time, { !isNull (_x select 3) } count _list, _town] call ALiVE_fnc_dump };
    };
};

// The piece on top: one that covers an IED without hiding it under a wall of rubbish, so nothing taller than 1.6 m or
// wider than 5 m, one wider than the IED if there is any, and none that rolls about. Never the IED's own class:
// ALiVE_fnc_removeIED finds an IED by its class and place. Sizes are taken once per class.
private _fnc_coverPiece = {
    params ["_IED"];
    if (isNil QGVAR(CLUTTERSIZE)) then { GVAR(CLUTTERSIZE) = createHashMap };
    private _fnc_width = { (boundingBoxReal _this) params ["_lo", "_hi"]; ((_hi select 0) - (_lo select 0)) max ((_hi select 1) - (_lo select 1)) };
    private _skin = typeOf _IED;
    private _fit = _clutterPool select {
        private _size = GVAR(CLUTTERSIZE) get _x;
        if (isNil "_size") then {
            private _o = _x createVehicleLocal [0, 0, 0];
            _size = if (isNull _o) then { [0, 0] } else { [_o call _fnc_width, ((boundingBoxReal _o) select 1 select 2) - ((boundingBoxReal _o) select 0 select 2)] };
            deleteVehicle _o;
            GVAR(CLUTTERSIZE) set [_x, _size];
        };
        (_size select 0) > 0.8 && {(_size select 0) < 5} && {(_size select 1) > 0.2} && {(_size select 1) < 1.6}
            && {!(_x isKindOf _skin)} && {toLower getText (configFile >> "CfgVehicles" >> _x >> "simulation") != "thingx"}
    };
    if (_fit isEqualTo []) exitWith {};
    private _wide = _IED call _fnc_width;
    private _over = _fit select { ((GVAR(CLUTTERSIZE) get _x) select 0) > _wide };
    if (_over isNotEqualTo []) then { _fit = _over };
    private _p = getPosATL _IED;
    private _piece = createVehicle [selectRandom _fit, [_p select 0, _p select 1, 0], [], 0, "CAN_COLLIDE"];
    _piece setDir random 360;
    _piece setPosATL [_p select 0, _p select 1, 0];
    _piece setVectorUp surfaceNormal _p;
    _piece setVariable [QUOTE(ADDON), true];
    // an IED in something that can be pushed, a barrel say, was shoved metres off by the clutter standing in it, and
    // then counted as cleared when the players left. Fixed to it, the two no longer collide
    if (toLower getText (configOf _IED >> "simulation") == "thingx") then { _piece attachTo [_IED] };
    _piece setVariable ["ALiVE_IED_coverOf", _IED, true];
    _IED setVariable ["ALiVE_IED_cover", _piece, true];
    // it goes when the IED goes, whatever takes it
    _IED addEventHandler ["Deleted", { deleteVehicle ((_this select 0) getVariable ["ALiVE_IED_cover", objNull]) }];
};

// Get IEDs from store if available
_IEDs = [[GVAR(STORE), "IEDs"] call ALiVE_fnc_hashGet, _town, [] call ALiVE_fnc_hashCreate] call ALiVE_fnc_hashGet;
_IEDcount = count (_IEDs select 1);

// An area that has had IEDs and has none left was cleared, and stays clear: an empty list used to read
// as "never armed", so every visit after the last one was cleared put a fresh set down (Red Sector
// Seven, 13 Nov: the same areas armed again 8 to 22 minutes apart). Re-arm Cleared Areas sets how many
// in-game hours after it was found clear an area may be armed again; Never keeps it clear.
private _stayClear = false;
private _armed = [GVAR(STORE), "armed", []] call ALiVE_fnc_hashGet;
if (_IEDcount == 0 && {_exactPositions isEqualTo []} && {_town in _armed} && {_town in (([GVAR(STORE), "IEDs"] call ALiVE_fnc_hashGet) select 1)}) then {
    private _cleared = [GVAR(STORE), "cleared"] call ALiVE_fnc_hashGet;
    if (isNil "_cleared" || {!([_cleared] call ALiVE_fnc_isHash)}) then {
        _cleared = [] call ALiVE_fnc_hashCreate;
        [GVAR(STORE), "cleared", _cleared] call ALiVE_fnc_hashSet;
    };
    // the in-game date it was found clear, kept as a date so it survives a save exactly
    private _since = [_cleared, _town, []] call ALiVE_fnc_hashGet;
    if (_since isEqualType "") then { _since = parseSimpleArray _since };
    private _hours = if (_since isEqualType [] && {count _since >= 5}) then {
        (((date select 0) - (_since select 0)) + (dateToNumber date - dateToNumber _since)) * 8760
    } else { -1 };
    // no date yet, or the clock has gone back past it (a restart on the editor date): start counting now
    if (_hours < 0) then {
        _hours = 0;
        [_cleared, _town, +date] call ALiVE_fnc_hashSet;
    };
    private _rearmHours = ADDON getVariable ["IED_Rearm_Cleared", 0];
    if (_rearmHours > 0 && {_hours >= _rearmHours}) then {
        ["ALIVE-%1 IED: %2 was cleared %3 in-game hours ago, arming it again", time, _town, round _hours] call ALiVE_fnc_dump;
    } else {
        _stayClear = true;
    };
};
if (_stayClear) exitWith {
    ["ALIVE-%1 IED: %2 was cleared, left clear", time, _town] call ALiVE_fnc_dump;
    // its decoys still stand, or an area without them would be known to be clear
    [] call _fnc_decoys;
};

// IF first time creating IEDs for location go work out how many IEDs
if (_IEDcount == 0) then {
    ["ALIVE-%1 IED: creating %2 IEDs at %5 (%3) - size %4", time, _numIEDs, mapgridposition  _position, _size, _town] call ALiVE_fnc_dump;

    // Find positions in area
    _posloc = [];
    _posloc = if (_exactPositions isEqualTo []) then { [_position, true, true, true, _size] call ALIVE_fnc_placeIED } else { +_exactPositions };
    if (_debug) then {
        ["ALIVE-%1 IED: Found %2 spots for IEDs",time, count _posloc] call ALiVE_fnc_dump;
    };

    // Clamp numIEDs to available positions.
    // Use (count _posloc) not (count _posloc) - 1 to avoid going negative.
    // If posloc is empty the for-loop handles it naturally since 1 to 0 never executes.
    if (_numIEDs > (count _posloc)) then {
        _numIEDs = count _posloc;
    };

    // Bail out early with a clear debug message if there are no valid positions. The town is
    // stored empty below, so the data has to exist before this leaves.
    _IEDData = [] call ALiVE_fnc_hashCreate;
    if (_numIEDs == 0) exitWith {
        ["ALIVE-%1 IED: No valid positions found for IEDs at %2 - skipping", time, _town] call ALiVE_fnc_dump;
    };

} else {
    _numIEDs = _IEDcount;
};

for "_j" from 1 to _numIEDs do {
    private ["_IEDpos","_pos","_cen","_near","_IED","_IEDskin","_data","_ID","_error","_IEDskins"];
    private _aliveArms = _isAlive;

    // Select Position for IED and remove position used
    _error = false;

    If (_IEDcount == 0) then {
        _index = round (random ((count _posloc) -1));
        _pos = _posloc select _index;
        _posloc set [_index, -1];
        _posloc = _posloc - [-1];

        // Use validated position directly - our placement validation already handled terrain/obstacles
        _IEDpos = _pos;

        private ["_IEDskins","_near","_choice","_allIEDClasses"];

        // Check no other IEDs nearby - IMPROVED: increased from 3m to 12m for better spacing
        // IMPORTANT: use only the actual ALIVE IED model classes here, NOT urbanIEDClasses.
        // urbanIEDClasses includes clutter objects (Land_Sacks_heap_F etc.) which are also
        // placed as camouflage by earlier iterations - using the full list causes false positives
        // where the proximity check finds its own clutter and skips the IED placement.
        private _realIEDClasses = ["ALIVE_IEDUrbanSmall_Remote_Ammo","ALIVE_IEDLandSmall_Remote_Ammo","ALIVE_IEDUrbanBig_Remote_Ammo","ALIVE_IEDLandBig_Remote_Ammo","ALIVE_DemoCharge_Remote_Ammo","ALIVE_SatchelCharge_Remote_Ammo"];
        _near = nearestObjects [_IEDpos, _realIEDClasses, 12];

        // Exit THIS ITERATION if other IEDs are found or position is on water
        if (count _near > 0) then {
            ["ALIVE-%1 IED: skipping - other IEDs found %2",time,_near] call ALiVE_fnc_dump; 
            _error = true;
        };
        if (surfaceIsWater _IEDpos) then {
            ["ALIVE-%1 IED: skipping - pos was on water.",time] call ALiVE_fnc_dump; 
            _error = true;
        };

        // Check not placed near a player
        // Skip THIS ITERATION if position is too close to a player
        if (_exactPositions isEqualTo [] && {{(getpos _x distance _IEDpos) < 75} count ([] call BIS_fnc_listPlayers) > 0}) then {
            ["ALIVE-%1 IED: skipping - placement too close to player.",time] call ALiVE_fnc_dump; 
            _error = true;
        };

        // If error occurred, skip IED creation for this iteration
        if (!_error) then {
        private _isRoadContext = false;
        private _clutPieces = [];

        if (isOnRoad _IEDpos) then {
            _IEDskins = ADDON getVariable ["resolvedRoadIEDClasses", [ADDON, "roadIEDClasses"] call MAINCLASS];
            _isRoadContext = true;
        } else {
            // Check to see proximity to houses (use "House" base class to catch all map building types)
            if (count (_IEDpos nearObjects ["House", 40]) > 0) then {
                _IEDskins = ADDON getVariable ["resolvedUrbanIEDClasses", [ADDON, "urbanIEDClasses"] call MAINCLASS];

                // Add clutter nearby so its not so obvious that there is an IED
                _clutPieces = [_IEDpos] call _fnc_clutterAround;
            } else {
                _IEDskins = ADDON getVariable ["resolvedRoadIEDClasses", [ADDON, "roadIEDClasses"] call MAINCLASS];
                _isRoadContext = true;
            };
        };

        if (_isRoadContext) then { _clutPieces = [_IEDpos] call _fnc_clutterAround };

        // Guard: the resolved pool could be empty if a selected integration
        // declares no classes for this category AND the user has wiped the
        // base attribute and _additional field. Skip this iteration cleanly
        // rather than feeding nil to createVehicle.
        if (count _IEDskins == 0) exitWith {
            _error = true;
            { deleteVehicle _x } forEach _clutPieces;
            ["ALIVE-%1 MIL_IED: empty class pool, skipping placement (check integrationChoice + <cat>_additional fields)", time] call ALiVE_fnc_dump;
        };

        // Apply per-integration vertical offset. Default -0.1 (ALiVE classic
        // burial); registry entries can override (e.g. RHS sets 0 so visible
        // mine objects don't sink under terrain).
        _IEDpos set [2, ADDON getVariable ["resolvedPlacementZ", -0.1]];
        _IEDskin = (selectRandom _IEDskins);
        _aliveArms = _IEDskin call _fnc_aliveArms;

        // engineMine mode uses createMine instead of createVehicle so the
        // engine treats the placed object as a properly armed mine - this is
        // what makes pressure / tripwire triggers actually fire on it.
        // Other modes (alive, mine, passive) all use createVehicle, as does
        // an Additional Class that ALiVE arms itself.
        _IED = if (_isEngineMine && {!_aliveArms}) then {
            createMine [_IEDskin, _IEDpos, [], 0]
        } else {
            createVehicle [_IEDskin, _IEDpos, [], 0, "NONE"]
        };
        [_IED, _IEDpos select 2] call _fnc_seat;

        _ID = format ["%1-%2", _town, _j];
        if (random 1 < 0.95) then {_dud = false} else {_dud = true};

        _data = [] call ALiVE_fnc_hashCreate;
        [_data, "IEDskin", _IEDskin] call ALiVE_fnc_hashSet;
        [_data, "IEDpos", getposATL _IED] call ALiVE_fnc_hashSet;
        [_data, "IEDtype", "IED"] call ALiVE_fnc_hashSet;
        [_data, "IEDDud", _dud] call ALiVE_fnc_hashSet;
        [_IEDData, _ID, _data] call ALiVE_fnc_hashSet;
        GVAR(CLUTTERED) pushBackUnique _ID;
        [_ID, _data, _clutPieces] call _fnc_keepClutter;

        }; // End of if (!_error) block - only create IED if no errors

    } else {
        private ["_data"];
        _ID = (_IEDs select 1) select (_j-1);
        _data = [_IEDs, _ID] call ALiVE_fnc_hashGet;
        _dud = [_data, "IEDDud"] call ALiVE_fnc_hashGet;
        private _storedPos = [_data, "IEDpos", [0,0,0]] call ALiVE_fnc_hashGet;

        // Player-distance guard on store replay. mil_ied uses repeating
        // triggers (size+250m) per IED town; first-time placement (above)
        // checks 75m to any player before spawning, but the replay branch
        // previously did not — so a player camping or walking onto a
        // stored IED position when the trigger refired would see the IED
        // pop out of the ground under their feet (#899). Defer THIS
        // iteration if a player is within 75m; the trigger will fire
        // again as players move and the IED will reappear when clear.
        if ({(getpos _x distance _storedPos) < 75} count ([] call BIS_fnc_listPlayers) > 0) then {
            ["ALIVE-%1 IED: store-replay skipped - player within 75m of stored pos %2", time, _storedPos] call ALiVE_fnc_dump;
            _error = true;
            // kept when players leave: no object was put down, so finding none is not a sign it was cleared
            [_data, "IEDdeferred", true] call ALiVE_fnc_hashSet;
        } else {
            [_data, "IEDdeferred"] call ALiVE_fnc_hashRem;
            private _storedSkin = [_data, "IEDskin", "ALIVE_IEDUrbanSmall_Remote_Ammo"] call ALiVE_fnc_hashGet;
            _aliveArms = _storedSkin call _fnc_aliveArms;
            // at the integration's height, not the saved one: that is where it had sunk to
            private _z = ADDON getVariable ["resolvedPlacementZ", -0.1];
            _IED = createVehicle [_storedSkin, [_storedPos select 0, _storedPos select 1, _z], [], 0, "NONE"];
            if (_thirdParty && {!_aliveArms}) then {
                _IED setpos [(position _IED) select 0, (position _IED) select 1, 0.15];
            } else {
                [_IED, _z] call _fnc_seat;
            };
            // its clutter, the same pieces where they stood, unless they still stand (the area was never let go)
            private _layout = [_data, "IEDclutter", []] call ALiVE_fnc_hashGet;
            private _standing = ((missionNamespace getVariable [QGVAR(CLUTTER), createHashMap]) getOrDefault [_ID, ["", []]]) select 1;
            if ((_standing findIf { !isNull _x }) < 0) then {
                if (_layout isNotEqualTo []) then {
                    private _pieces = _layout apply {
                        _x params ["_class", "_at", "_dir"];
                        private _o = createVehicle [_class, _at, [], 0, "CAN_COLLIDE"];
                        _o setVariable [QUOTE(ADDON), true];
                        _o setDir _dir; _o setPosATL _at;
                        _o
                    };
                    [_ID, _data, _pieces] call _fnc_keepClutter;
                } else {
                    // a save from before the clutter was kept brings back its IEDs without it. With decoys about,
                    // clutter would then mark the places with no IED, so it is put back round each one once
                    if ((_decoys > 0 || {_coverIED}) && {!(_ID in GVAR(CLUTTERED))}) then {
                        GVAR(CLUTTERED) pushBack _ID;
                        [_ID, _data, [getPosATL _IED] call _fnc_clutterAround] call _fnc_keepClutter;
                    };
                };
            };
        };
    };

    // Only proceed with IED setup if no error occurred and IED was created
    if (!_error) then {
        // Guard: skip the rest of the per-IED setup if createVehicle returned objNull.
        // Without this guard the demo charge below would be created at world origin
        // (or wherever attachTo objNull places it) and ACE would see a loose
        // explosive with no parent mine - the "lone charge" symptom.
        if (isNull _IED) then {
            ["ALIVE-%1 MIL_IED arm/charge SKIPPED for null _IED (skin=%2 pos=%3) - this would have produced an orphaned charge",
                time, _IEDskin, _IEDpos] call ALiVE_fnc_dump;
        } else {
        _IED setvariable ["ID", _ID];
    _IED setvariable ["town", _town];
    // which object each stored IED is at the moment: removeIED takes that one away, wherever it has got to
    if (isNil QGVAR(PLACED)) then { GVAR(PLACED) = createHashMap };
    GVAR(PLACED) set [_ID, _IED];
    if (_coverIED && {!_isPassive} && {!_isEngineMine || {_aliveArms}}) then { [_IED] call _fnc_coverPiece };

    // Check if Dud IED
    if (!_dud && {_aliveArms}) then {
        [_IED, typeOf _IED] call ALIVE_fnc_armIED;

        // Attach the demo charge. chargeOffsetZ controls Z relative to the IED:
        //   0 (default)  - sit at IED reference point (correct for trash-pile
        //                  IEDs where the c4 model is "inside" the visual)
        //   negative     - bury below the IED (used by RHS so the visible mine
        //                  isn't covered up by the c4 model on top)
        _IEDCharge = createVehicle ["ALIVE_DemoCharge_Remote_Ammo",getposATL _IED, [], 0, "CAN_COLLIDE"];
        _IEDCharge attachTo [_IED, [0, 0, ADDON getVariable ["resolvedChargeOffsetZ", 0]]];
        // The IED taken away by anything else (an ACE defuse removes the mine): its charge and triggers go with
        // it, rather than the charge being left lying where the IED was (NeisAEL on Discord, 3 Nov)
        _IED addEventHandler ["Deleted", {
            params ["_ied"];
            { deleteVehicle (_ied getVariable [_x, objNull]) } forEach ["charge", "Trigger", "Detect_Trigger", "Det_Trigger"];
        }];

        // Damage-handler logic shared by both EHs (charge AND mine). Either
        // can fire when a bullet/explosive hits its target; the
        // `ALiVE_IED_Detonating` flag prevents both running. Mine-side EH is
        // the path that matters when the charge is buried out of sight (RHS):
        // shooting the visible mine still detonates the IED.
        _ehID = _IEDCharge addeventhandler ["HandleDamage",{
            params ["_charge", "", "", "_killer"];
            private _IED = attachedTo _charge;
            if (isNull _IED) exitWith {};
            if (_IED getVariable ["ALiVE_IED_Detonating", false]) exitWith {};
            _IED setVariable ["ALiVE_IED_Detonating", true];
            private _pos = getpos _charge;

            if (isPlayer _killer) then {
                if (ADDON getVariable "debug") then {
                    ["ALIVE-%1 IED: %2 explodes due to damage by %3 (via charge)", time, _IED, _killer] call ALiVE_fnc_dump;
                    [_IED getvariable "Marker"] call cba_fnc_deleteEntity;
                };
                [position _IED, [str(side (group _killer))], +10] call ALiVE_fnc_updateSectorHostility;
                _pos set [2,0];
                // Detonate with an ammo class that explodes at rest (#890) --
                // the old M_Mo_120mm_AT_LG spawns inert. Confirmed-detonating
                // classes per the 2026-05-30 in-game test.
                (([["DemoCharge_Remote_Ammo_Scripted","Bomb_03_F","Bomb_04_F"],[8,1,1]] call BIS_fnc_selectRandomWeighted) createVehicle _pos) setDamage 1;
            };

            // Its own triggers only (removeIED takes them too once it finds the IED)
            {
                deleteVehicle (_IED getVariable [_x, objNull]);
            } foreach ["Trigger", "Detect_Trigger", "Det_Trigger"];
            [ADDON, "removeIED", _IED] call ALiVE_fnc_IED;
            detach _charge;
            deleteVehicle _IED;
            deletevehicle _charge;
        }];

        // Mirrored damage handler on the IED (mine) itself. Critical for
        // visible-mine integrations like RHS where the buried charge is out
        // of line-of-sight and a player's bullet hits the mine model first.
        //
        // Gated: vanilla A3 IED ammo classes used by ACE_Explosives integration
        // (e.g. IEDUrbanSmall_Remote_Ammo) inherit from an ammo-prop base that
        // doesn't expose the "HandleDamage" EH enum -- attempting to attach it
        // raises a recurring `Foreign error: Unknown enum value: HandleDamage`
        // to the RPT and returns -1. ALiVE_IED-derived classes (Thing base)
        // and MineBase-derived classes (RHS mines) DO support it, so restrict
        // the attach to those. The charge-side handler above covers the
        // single-model integrations where there is no separate mine model.
        private _supportsHandleDamage = ((typeOf _IED) isKindOf "ALiVE_IED") || ((typeOf _IED) isKindOf "MineBase");
        private _ehIDmine = -1;
        if (_supportsHandleDamage) then {
            _ehIDmine = _IED addEventHandler ["HandleDamage", {
            params ["_ied", "", "", "_killer"];
            if (_ied getVariable ["ALiVE_IED_Detonating", false]) exitWith {};
            _ied setVariable ["ALiVE_IED_Detonating", true];
            private _charge = _ied getVariable ["charge", objNull];
            private _pos = getpos _ied;

            if (isPlayer _killer) then {
                if (ADDON getVariable "debug") then {
                    ["ALIVE-%1 IED: %2 explodes due to damage by %3 (via mine)", time, _ied, _killer] call ALiVE_fnc_dump;
                    [_ied getvariable "Marker"] call cba_fnc_deleteEntity;
                };
                [position _ied, [str(side (group _killer))], +10] call ALiVE_fnc_updateSectorHostility;
                _pos set [2,0];
                // Detonate with an ammo class that explodes at rest (#890) --
                // the old M_Mo_120mm_AT_LG spawns inert. Confirmed-detonating
                // classes per the 2026-05-30 in-game test.
                (([["DemoCharge_Remote_Ammo_Scripted","Bomb_03_F","Bomb_04_F"],[8,1,1]] call BIS_fnc_selectRandomWeighted) createVehicle _pos) setDamage 1;
            };

            {
                deleteVehicle (_ied getVariable [_x, objNull]);
            } foreach ["Trigger", "Detect_Trigger", "Det_Trigger"];
            [ADDON, "removeIED", _ied] call ALiVE_fnc_IED;
            if (!isNull _charge) then { detach _charge; deleteVehicle _charge; };
            deleteVehicle _ied;
        }];
        };
        // A disguise with no damage handler of its own (a tyre, a bin) destroyed without the charge being hit, by a
        // vehicle or a blast: the IED is taken off the store and away with its charge, so its clutter is not put back
        // on the next visit and nothing is left armed under a wreck (#1302)
        // A disguise made from an explosive class (CfgAmmo, no CfgVehicles entry) takes no Killed handler either: each
        // one added logged "Unknown enum value: Killed" (102 times on a server, 17 Dec), so those are left out.
        if (!_supportsHandleDamage && {isClass (configFile >> "CfgVehicles" >> typeOf _IED)}) then {
            _IED addEventHandler ["Killed", {
                params ["_ied"];
                if (_ied getVariable ["ALiVE_IED_Detonating", false]) exitWith {};
                _ied setVariable ["ALiVE_IED_Detonating", true];
                [ADDON, "removeIED", _ied] call ALiVE_fnc_IED;
                deleteVehicle _ied;
            }];
        };

        _IED setVariable ["ehID",_ehID, true];
        _IED setVariable ["ehIDmine",_ehIDmine, true];
        _IED setvariable ["charge", _IEDCharge, true];
    };

    if (_thirdParty) then {

        // ["MIL IED: Adding EH to 3rd party IEDs : %1 - %2", typeOf _IED, _IED] call ALiVE_fnc_dump;

    };

    if (_debug) then {
        private ["_t","_markers","_text","_iedm"];

        //Mark IED position
        _t = format["ied_r%1", floor (random 1000)];
        _text = "IED";

        _iedm = [_t, position _IED, "Icon", [0.5,0.5], "TEXT:", _text, "TYPE:", "mil_dot_noShadow", "COLOR:", "ColorRed", "GLOBAL"] call CBA_fnc_createMarker;
        _IED setvariable ["Marker", _iedm];

        _markers = ADDON getVariable ["debugMarkers",[]];
        _markers pushback _iedm;
        ADDON setVariable ["debugMarkers",_markers];

    };
        }; // End of else (isNull _IED guard)
    }; // End of if (!_error) - only set up IED if it was successfully created
};

// Set data. Only an area that got at least one IED is recorded: one where none could go down (no spot
// found, or players on all of them) is tried again next time rather than read as cleared.
if (_IEDcount == 0 && {count (_IEDData select 1) > 0}) then {
    [[GVAR(STORE), "IEDs"] call ALiVE_fnc_hashGet, _town, _IEDData] call ALiVE_fnc_hashSet;
    // armed: when this set is gone the area counts as cleared, and a fresh set restarts the clearing clock
    private _armedList = [GVAR(STORE), "armed", []] call ALiVE_fnc_hashGet;
    _armedList pushBackUnique _town;
    [GVAR(STORE), "armed", _armedList] call ALiVE_fnc_hashSet;
    private _clearedRec = [GVAR(STORE), "cleared"] call ALiVE_fnc_hashGet;
    if (!isNil "_clearedRec" && {[_clearedRec] call ALiVE_fnc_isHash}) then { [_clearedRec, _town] call ALiVE_fnc_hashRem };
};

// the spots found for this area, or none when its IEDs came from the store: the decoys then look for their own
if (_IEDcount == 0) then { [_posloc] call _fnc_decoys } else { [] call _fnc_decoys };
