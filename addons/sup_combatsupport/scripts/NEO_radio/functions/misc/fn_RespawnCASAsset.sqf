private ["_veh","_grp","_callsign","_pos", "_dir", "_type", "_airport", "_code","_height","_side","_respawn","_sides"];

_veh = _this select 0;
_grp = _this select 1;
_callsign = _this select 2;
_pos = _this select 3;
_dir = _this select 4;
_height = _this select 5;
_type = _this select 6;
_airport = _this select 7;
_respawn = _this select 8;

// Snapshot Military Logistics Simulation settings off the old vehicle before it's replaced
// so the new CAS asset stays registered with the resupply watchdog.
private _oldLogisticsEnabled = _veh getVariable ["ALIVE_logistics_enabled", false];
private _oldLogisticsSource = _veh getVariable ["ALIVE_logistics_source", 0];

//define defaults
_code = _this select 9;
_tasks = ["Pickup", "Land", "land (Eng off)", "Move", "Circle","Insertion"];
_faction = gettext(configfile >> "CfgVehicles" >> _type >> "faction");
_sides = [WEST,EAST,RESISTANCE,CIVILIAN];

//get side
switch ((getNumber(configfile >> "CfgVehicles" >> _type >> "side"))) do {
    case 0 : {_side = EAST};
    case 1 : {_side = WEST};
    case 2 : {_side = RESISTANCE};
    default {_side = EAST};
};

// the War Room's live feed (Statistics): the asset was lost; Exhausted follows if it has no respawns left
if (!isNil "ALIVE_sys_statistics_fnc_feedEvent") then { [["Event","SupportAsset"], ["what","Destroyed"], ["support","CAS"], ["callsign",_callsign], ["side",[str _side, _side] select (_side isEqualType "")]] call ALIVE_sys_statistics_fnc_feedEvent };

//Exit if limit is reached
if ((["CAS", _callsign, "CAS_RESPAWN_LIMIT"] call NEO_fnc_respawnLeft) == 0) exitwith {
    _replen = ["STR_ALIVE_CS_MSG_OUT_OF_CAS"];
    if (!isNil "ALIVE_sys_statistics_fnc_feedEvent") then { [["Event","SupportAsset"], ["what","Exhausted"], ["support","CAS"], ["callsign",_callsign], ["side",[str _side, _side] select (_side isEqualType "")]] call ALIVE_sys_statistics_fnc_feedEvent };
    [[player,_replen,"side",_side],"NEO_fnc_messageBroadcast",true,false] spawn BIS_fnc_MP;
};

//Start respawning if not exited
sleep (["CAS", _callsign, _respawn] call NEO_fnc_respawnTime);
// Checked again after the wait, and taken in the same unscheduled step: 2 aircraft lost close
// together both passed the check above, both took 1 off, and the limit went below 0, where it
// never stopped anything again.
private _outOfAssets = false;
isNil { _outOfAssets = !(["CAS", _callsign, "CAS_RESPAWN_LIMIT"] call NEO_fnc_respawnTake) };
if (_outOfAssets) exitwith {
    _replen = ["STR_ALIVE_CS_MSG_OUT_OF_CAS"];
    if (!isNil "ALIVE_sys_statistics_fnc_feedEvent") then { [["Event","SupportAsset"], ["what","Exhausted"], ["support","CAS"], ["callsign",_callsign], ["side",[str _side, _side] select (_side isEqualType "")]] call ALIVE_sys_statistics_fnc_feedEvent };
    [[player,_replen,"side",_side],"NEO_fnc_messageBroadcast",true,false] spawn BIS_fnc_MP;
};

//Remove from all side-lists
{
    private ["_sideArray","_sideIn"];
    _sideIn = _x;
    _sideArray = NEO_radioLogic getVariable [format["NEO_radioCasArray_%1", _sideIn],[]];
    {
        if (isnull (_x select 0) || {((_x select 0) == _veh)}) then {
            _sideArray set [_foreachIndex, -1];
            _sideArray = _sideArray - [-1];
        };
    } foreach _sideArray;
    NEO_radioLogic setVariable [format["NEO_radioCasArray_%1", _sideIn], _sideArray, true];
} foreach _sides;

sleep (floor (random [3,6,9]));

//Delete objects and groups
if (!isNull _veh) then {
    deletevehicle _veh;
};

if (!isNull _grp) then {
    {deletevehicle _x} foreach units _grp;
    _grp call ALiVE_fnc_DeleteGroupRemote;
};

waitUntil {isNull _veh};

private ["_veh","_grp"];

// a kept deck or roof height needs something still under it (a building can be destroyed since):
// with nothing there the asset comes back on the ground below, as it always did
_pos = +_pos;
if ((_pos select 2) >= 1.5 && {(lineIntersectsSurfaces [(ATLToASL _pos) vectorAdd [0, 0, 0.5], (ATLToASL _pos) vectorAdd [0, 0, -3], objNull, objNull, true, 1, "GEOM", "NONE"]) isEqualTo []}) then { _pos set [2, 0] };

// only one of ours: a stranger's aircraft parked close by (on a deck they stand close) never
// becomes a Combat Support asset, and waiting for it below would hang this respawn for good
_veh = (nearestObjects [ASLToAGL ATLToASL _pos, [_type], 5]) select { _x getVariable ["ALIVE_CombatSupport", false] };

if (count _veh == 0) then {
    _grp = createGroup _side;
    _veh = createVehicle [_type, _pos, [], 0, "CAN_COLLIDE"];
    _veh setDir _dir;
    _veh setPosATL _pos;

    if (_height > 0) then {
        _veh setposasl [getposASL _veh select 0, getposASL _veh select 1, _height];
        _veh setVelocity [0, 0, -1];
    } else {
        _veh setPosATL _pos
    };

    if (getNumber(configFile >> "CfgVehicles" >> _type >> "isUav") == 1) then {
        createVehicleCrew _veh;
    } else {
        createVehicleCrew _veh;
        _crew = crew _veh;
        _crew joinSilent _grp;
        _grp addVehicle _veh;
    };

    // a two-seater's back-seat pylons (the S.O.G. F-4C's bombs) go to the pilot, who flies the attack
    [_veh] call NEO_fnc_casPylonsToPilot;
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

// Restore Military Logistics Simulation settings on the respawned CAS asset.
_veh setVariable ["ALIVE_logistics_enabled", _oldLogisticsEnabled, true];
_veh setVariable ["ALIVE_logistics_source", _oldLogisticsSource, true];

_ffvTurrets = [_type,true,true,false,true] call ALIVE_fnc_configGetVehicleTurretPositions;
_gunnerTurrets = [_type,false,true,true,true] call ALIVE_fnc_configGetVehicleTurretPositions;
_ffvTurrets = _ffvTurrets - _gunnerTurrets;

if (count _ffvTurrets > 0) then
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
    if (_x != "") then {
        [_veh, _x] spawn {
            private ["_veh", "_spawn"];
            _veh = _this select 0;
            _spawn = compile(_this select 1);
            [_veh] spawn _spawn;
        };
    };
} forEach _codeArray;

private _audio = NEO_radioLogic getvariable ["combatsupport_audio",true];

//FSM
private _casfsm = "\x\alive\addons\sup_combatSupport\scripts\NEO_radio\fsms\cas.fsm";
private _fsmHandle = [_veh, _grp, _callsign, _pos, _airport, _dir, _height, _type, _respawn, _code,_audio] execFSM _casfsm;
if (!isNil "ALIVE_sys_statistics_fnc_feedEvent") then { [["Event","SupportAsset"], ["what","Respawned"], ["support","CAS"], ["callsign",_callsign], ["side",[str _side, _side] select (_side isEqualType "")]] call ALIVE_sys_statistics_fnc_feedEvent };


//Register to all friendly side-lists
{
    if (_side getfriend _x >= 0.6) then {
        private ["_array"];

        _array = NEO_radioLogic getVariable format["NEO_radioCasArray_%1", _x];
        _array pushback ([_veh, _grp, _callsign, _fsmHandle]);

        NEO_radioLogic setVariable [format["NEO_radioCasArray_%1", _x], _array,true];
    };
} foreach _sides;

_replen = ["STR_ALIVE_CS_MSG_BACK_ON_STATION", _callsign];
[[player,_replen,"side",_side],"NEO_fnc_messageBroadcast",true,false] spawn BIS_fnc_MP;
