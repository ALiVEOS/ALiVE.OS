
#define DEFAULT_TRANSPORT_TASKS ["Pickup", "Land", "Land (Eng off)", "Move", "Circle", "Insertion", "Paradrop", "Slingload", "Unhook", "Medevac"]

private ["_veh", "_grp", "_callsign", "_pos", "_dir","_height","_type", "_respawn","_code","_tasks","_faction","_side","_sides","_slingloading"];

_veh = _this select 0;
_grp = _this select 1;
_callsign = _this select 2;
_pos = _this select 3;
_dir = _this select 4;
_height = _this select 5;
_type = _this select 6;
_respawn = _this select 7;
_code = _this select 8;
_slingloading = _this select 9;

// Snapshot Military Logistics Simulation settings off the old vehicle before it's replaced
// so the new Transport asset stays registered with the resupply watchdog.
private _oldLogisticsEnabled = _veh getVariable ["ALIVE_logistics_enabled", false];
private _oldLogisticsSource = _veh getVariable ["ALIVE_logistics_source", 0];

//define defaults

_faction = gettext(configfile >> "CfgVehicles" >> _type >> "faction");
_sides = [WEST,EAST,RESISTANCE,CIVILIAN];

//get side
switch ((getNumber(configfile >> "CfgVehicles" >> _type >> "side"))) do {
    case 0 : {_side = EAST};
    case 1 : {_side = WEST};
    case 2 : {_side = RESISTANCE};
    default {_side = EAST};
};

//Remove from all side-lists
// Taken off the lists first: after the limit check, the last one of a callsign stayed on them for good
{
    private ["_sideArray","_sideIn"];
    _sideIn = _x;
    _sideArray = NEO_radioLogic getVariable [format["NEO_radioTrasportArray_%1", _sideIn],[]];

    // Remove backwards so deleting an entry cannot invalidate a later index.
    // Also purge malformed or sparse entries left by older cleanup passes.
    {
        if (isNil "_x") then {
            _sideArray deleteAt _forEachIndex;
        } else {
            private _entry = _x;
            if !(_entry isEqualType []) then {
                _sideArray deleteAt _forEachIndex;
            } else {
                private _entryVehicle = _entry param [0, objNull, [objNull]];
                if (isNull _entryVehicle || {_entryVehicle == _veh}) then {
                    _sideArray deleteAt _forEachIndex;
                };
            };
        };
    } forEachReversed _sideArray;

    NEO_radioLogic setVariable [format["NEO_radioTrasportArray_%1", _sideIn], _sideArray, true];
} foreach _sides;

// the War Room's live feed (Statistics): the asset was lost; Exhausted follows if it has no respawns left
if (!isNil "ALIVE_sys_statistics_fnc_feedEvent") then { [["Event","SupportAsset"], ["what","Destroyed"], ["support","Transport"], ["callsign",_callsign], ["side",[str _side, _side] select (_side isEqualType "")]] call ALIVE_sys_statistics_fnc_feedEvent };

//Exit if limit is reached
if ((["TRANS", _callsign, "TRANS_RESPAWN_LIMIT"] call NEO_fnc_respawnLeft) == 0) exitwith {
    _replen = ["STR_ALIVE_CS_MSG_OUT_OF_TRANSPORT"];
    if (!isNil "ALIVE_sys_statistics_fnc_feedEvent") then { [["Event","SupportAsset"], ["what","Exhausted"], ["support","Transport"], ["callsign",_callsign], ["side",[str _side, _side] select (_side isEqualType "")]] call ALIVE_sys_statistics_fnc_feedEvent };
    [[player,_replen,"side",_side],"NEO_fnc_messageBroadcast",true,false] spawn BIS_fnc_MP;
};

//Start respawning if not exited
sleep (["TRANS", _callsign, _respawn] call NEO_fnc_respawnTime);
// Checked again after the wait, and taken in the same unscheduled step: 2 aircraft lost close
// together both passed the check above, both took 1 off, and the limit went below 0, where it
// never stopped anything again.
private _outOfAssets = false;
isNil { _outOfAssets = !(["TRANS", _callsign, "TRANS_RESPAWN_LIMIT"] call NEO_fnc_respawnTake) };
if (_outOfAssets) exitwith {
    _replen = ["STR_ALIVE_CS_MSG_OUT_OF_TRANSPORT"];
    if (!isNil "ALIVE_sys_statistics_fnc_feedEvent") then { [["Event","SupportAsset"], ["what","Exhausted"], ["support","Transport"], ["callsign",_callsign], ["side",[str _side, _side] select (_side isEqualType "")]] call ALIVE_sys_statistics_fnc_feedEvent };
    [[player,_replen,"side",_side],"NEO_fnc_messageBroadcast",true,false] spawn BIS_fnc_MP;
};


sleep (floor (random [3,6,9]));

// Don't yank a disabled transport out from under the player who called it. If a player is
// aboard or standing next to the downed asset (e.g. it hard-landed at their position and cut
// its engine), leave the airframe + crew where they are - it's already de-listed above, so it's
// no longer a callable asset, and garbage collection cleans it up later. The replacement still
// comes in from base. Anything downed away from players is recycled immediately as before.
private _keepAsset = (!isNull _veh) && {
    ({ isPlayer _x } count crew _veh > 0)
    || ({ isPlayer _x && { alive _x } && { _x distance _veh < 120 } } count allPlayers > 0)
};

// #530: door gunners used to live in their own group (NEO_radioGunnerGroup) and so weren't in
// units _grp. They stay in the crew's group now; a helicopter from before that still carries
// the old group, so it is recycled alongside the rest when set
private _gunGrp = if (!isNull _veh) then { _veh getVariable ["NEO_radioGunnerGroup", grpNull] } else { grpNull };

//Delete objects and groups
if (!isNull _veh && {!_keepAsset}) then {
    deletevehicle _veh;
};

if (!isNull _grp && {!_keepAsset}) then {
    {deletevehicle _x} foreach units _grp;
    _grp call ALiVE_fnc_DeleteGroupRemote;
};

if (!isNull _gunGrp && {!_keepAsset}) then {
    {deletevehicle _x} foreach units _gunGrp;
    deleteGroup _gunGrp;
};

if (!_keepAsset) then { waitUntil {isNull _veh} };

// a kept airframe is no longer the asset: unmarked, so the search below can't take the wreck for the
// replacement (Basic (MP), 28 Nov: the dead one was picked up as the new asset and lost again every
// minute), and the replacement is put down clear of it rather than inside it
private _kept = if (_keepAsset) then { _veh } else { objNull };
if (!isNull _kept) then { _kept setVariable ["ALIVE_CombatSupport", false, true] };

private ["_veh","_grp"];

// a kept deck or roof height needs something still under it (a building can be destroyed since):
// with nothing there the asset comes back on the ground below, as it always did
_pos = +_pos;
if ((_pos select 2) >= 1.5 && {(lineIntersectsSurfaces [(ATLToASL _pos) vectorAdd [0, 0, 0.5], (ATLToASL _pos) vectorAdd [0, 0, -3], objNull, objNull, true, 1, "GEOM", "NONE"]) isEqualTo []}) then { _pos set [2, 0] };

// only one of ours: a stranger's aircraft parked close by (on a deck they stand close) never
// becomes a Combat Support asset, and waiting for it below would hang this respawn for good
_veh = (nearestObjects [ASLToAGL ATLToASL _pos, [_type], 5]) select { alive _x && {_x getVariable ["ALIVE_CombatSupport", false]} };

// anything on the pad within 15 m (a kept wreck from this loss or an earlier one, its crew, or anything else): the replacement comes in on clear ground nearby (a ground pad only; a deck or
// roof height has nowhere else to go; Basic (MP), 28 Nov: a second loss 30 m out sent the next one back onto the first wreck).
// findEmptyPosition can answer nothing on a busy airfield, and a kept wreck
// is never cleaned up while players are near, so waiting for it would stop the respawns for good: a ring of
// spots 30 to 70 m out is tried next (dry land, nothing within 9 m), and failing that the side away from the wreck.
// The pad stays the asset's home: the next respawn starts from it again, not from the spot used here
private _homePos = +_pos;
private _blockers = if ((_pos select 2) < 1.5 && {count _veh == 0}) then { nearestObjects [_pos, ["AllVehicles"], 15] } else { [] };
if (_blockers isNotEqualTo []) then {
    private _block = _blockers select 0;
    private _clear = _pos findEmptyPosition [20, 80, _type];
    if (_clear isEqualTo []) then {
        private _away = _block getDir _pos;
        {
            private _r = _x;
            {
                private _p = _pos getPos [_r, _away + _x];
                if (_clear isEqualTo [] && {!surfaceIsWater _p} && {(nearestObjects [_p, ["AllVehicles", "Building", "Wall"], 9]) isEqualTo []}) then { _clear = _p };
            } forEach [0, 45, -45, 90, -90, 135, -135, 180];
        } forEach [30, 45, 60, 70];
    };
    if (_clear isEqualTo []) then { _clear = _pos getPos [30, _block getDir _pos] };
    _pos = [_clear select 0, _clear select 1, 0];
};

if (count _veh == 0) then {
    _grp = createGroup _side;
    _veh = createVehicle [_type, _pos, [], 0, "CAN_COLLIDE"];
    _veh setDir _dir;
    _veh setPosATL _pos;

    If (_height > 0) then {
        _veh setposasl [getposASL _veh select 0, getposASL _veh select 1, _height];
        _veh setVelocity [0, 0, -1];
    } else {
        _veh setPosATL _pos
    };

    createVehicleCrew _veh;
    _crew = crew _veh;
    _crew joinSilent _grp;
    _grp addVehicle _veh;

    _veh lockDriver true;
    _veh setVariable ["ALIVE_CombatSupport", true];

    // A respawned support asset needs the same profiler shield the module-init
    // path applies, otherwise sys_profile captures it on its next runtime sweep
    // and the AI commander - or mil_ato, which adopts any armed air profile of a
    // matching faction standing in its airspace - can claim the player's asset.
    _veh setVariable ["ALIVE_profileIgnore", true];
    if (!isNull _grp) then { _grp setVariable ["ALIVE_profileIgnore", true]; };

    ["guard", [group driver _veh]] call ALiVE_fnc_modConflicts;
} else {
    _veh = _veh select 0;
    waitUntil {(_veh getVariable ["ALIVE_CombatSupport", false])};
    _grp = (group (driver _veh));
};

// Restore Military Logistics Simulation settings on the respawned Transport asset.
_veh setVariable ["ALIVE_logistics_enabled", _oldLogisticsEnabled, true];
_veh setVariable ["ALIVE_logistics_source", _oldLogisticsSource, true];

_ffvTurrets = [_type,true,true,false,true] call ALIVE_fnc_configGetVehicleTurretPositions;
_gunnerTurrets = [_type,false,true,true,true] call ALIVE_fnc_configGetVehicleTurretPositions;
_ffvTurrets = _ffvTurrets - _gunnerTurrets;

if(count _ffvTurrets > 0) then
{
    for "_i" from 0 to (count _ffvTurrets)-1 do {
        _turretPath = _ffvTurrets call BIS_fnc_arrayPop;
        [_veh turretUnit _turretPath] join grpNull;
        deleteVehicle (_veh turretUnit _turretPath);
    };
};

_hdl = [[(units _grp select 0),_callsign], "fnc_setGroupID", false, false] spawn BIS_fnc_MP;
waituntil {scriptdone _hdl};

sleep 1;

_codeArray = [_code, ";"] Call CBA_fnc_split;
{
  If(_x != "") then {
      [_veh, _x] spawn {
         private ["_veh", "_spawn"];
         _veh = _this select 0;
         _spawn = compile(_this select 1);
         [_veh] spawn _spawn;
      };
  };
} forEach _codeArray;

if (!_slingloading) then {
    _tasks = DEFAULT_TRANSPORT_TASKS - ["Slingload","Unhook"];
} else {
    _tasks = DEFAULT_TRANSPORT_TASKS;
};

//Set variables and run FSM and optionally passed code
_veh setVariable ["NEO_transportAvailableTasks", _tasks, true];

private _audio = NEO_radioLogic getvariable ["combatsupport_audio",true];

//Start FSM
private _transportfsm = "\x\alive\addons\sup_combatSupport\scripts\NEO_radio\fsms\transport.fsm";
private _fsmHandle = [_veh, _grp, _callsign, _homePos, _dir,_height,_type, _respawn,_code,_audio,_slingloading] execFSM _transportfsm;
if (!isNil "ALIVE_sys_statistics_fnc_feedEvent") then { [["Event","SupportAsset"], ["what","Respawned"], ["support","Transport"], ["callsign",_callsign], ["side",[str _side, _side] select (_side isEqualType "")]] call ALIVE_sys_statistics_fnc_feedEvent };

//Register to all friendly side-lists
{
    if (_side getfriend _x >= 0.6) then {
        private ["_array"];

        _array = NEO_radioLogic getVariable format["NEO_radioTrasportArray_%1", _x];
        _array pushback ([_veh, _grp, _callsign, _fsmHandle]);

        NEO_radioLogic setVariable [format["NEO_radioTrasportArray_%1", _x], _array,true];
    };
} foreach _sides;

_replen = ["STR_ALIVE_CS_MSG_BACK_ON_STATION", _callsign];
[[player,_replen,"side",_side],"NEO_fnc_messageBroadcast",true,false] spawn BIS_fnc_MP;
