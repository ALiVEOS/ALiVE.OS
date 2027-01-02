private [
    "_grp", "_callsign", "_pos", "_type", "_respawn","_code", "_side",
    "_leader", "_unitCount", "_rounds", "_roundsUnit", "_roundsAvailable",
    "_canMove", "_units", "_grp", "_vehDir", "_artyBatteries"
];

_units = _this select 0;
_grp = _this select 1;
_callsign = _this select 2;
_pos = _this select 3;
_availableRounds = _this select 4;
_canMove = _this select 5;
_type = _this select 6;
_battery = _this select 7;
_respawn = _this select 8;
_code = _this select 9;
_leader = _battery;
_side = _this select 10;

// The Military Logistics settings come off the old battery now: its leader is deleted below, and
// read after that (or after the body was cleaned up during the wait) they came back as off.
private _oldLogisticsEnabled = _battery getVariable ["ALIVE_logistics_enabled", false];
private _oldLogisticsSource = _battery getVariable ["ALIVE_logistics_source", 0];
private _oldDefaultRounds = _battery getVariable "ALIVE_resupply_defaultRounds";

_unitCount = count _units; if (_unitCount > 4) then { _unitCount = 4 }; if (_unitCount < 1) then { _unitCount = 1 };
// _canMove comes from the battery being replaced, which weighed both whether its class can
// move and the module's Allow Repositioning. Working it out again here from a list of
// vanilla classes dropped that setting and pinned every modded battery in place.
_rounds = _availableRounds;
_roundsAvailable = [];

// Off every side's list, before the limit check: a friendly side kept the dead battery, and the last one of a callsign
// stayed on its own side's list too
private _sides = [WEST, EAST, RESISTANCE, CIVILIAN];
{ ["Arty", _x, "drop", _grp] call NEO_fnc_csListChange } forEach _sides;

// the War Room's live feed (Statistics): the asset was lost; Exhausted follows if it has no respawns left
if (!isNil "ALIVE_sys_statistics_fnc_feedEvent") then { [["Event","SupportAsset"], ["what","Destroyed"], ["support","Artillery"], ["callsign",_callsign], ["side",[str _side, _side] select (_side isEqualType "")]] call ALIVE_sys_statistics_fnc_feedEvent };

//Exit if limit is reached
if ((["ARTY", _callsign, "ARTY_RESPAWN_LIMIT"] call NEO_fnc_respawnLeft) == 0) exitwith {
    _replen = ["STR_ALIVE_CS_MSG_OUT_OF_ARTY"];
    if (!isNil "ALIVE_sys_statistics_fnc_feedEvent") then { [["Event","SupportAsset"], ["what","Exhausted"], ["support","Artillery"], ["callsign",_callsign], ["side",[str _side, _side] select (_side isEqualType "")]] call ALIVE_sys_statistics_fnc_feedEvent };
    [[player,_replen,"side",_side],"NEO_fnc_messageBroadcast",true,false] spawn BIS_fnc_MP;
};

//Start respawning if not exited
private _wait = ["start", ["ARTY", _side, _callsign, +_units, _grp]] call NEO_fnc_csWaiting;
sleep (["ARTY", _callsign, _respawn] call NEO_fnc_respawnTime);
// removed by the mission during the wait
if (_wait select 3) exitWith { ["done", _wait] call NEO_fnc_csWaiting };
// Checked again after the wait, and taken in the same unscheduled step: 2 batteries lost close
// together both passed the check above, both took 1 off, and the limit went below 0, where it
// never stopped anything again.
private _outOfAssets = false;
isNil { _outOfAssets = !(["ARTY", _callsign, "ARTY_RESPAWN_LIMIT"] call NEO_fnc_respawnTake) };
if (_outOfAssets) exitwith {
    ["done", _wait] call NEO_fnc_csWaiting;
    _replen = ["STR_ALIVE_CS_MSG_OUT_OF_ARTY"];
    if (!isNil "ALIVE_sys_statistics_fnc_feedEvent") then { [["Event","SupportAsset"], ["what","Exhausted"], ["support","Artillery"], ["callsign",_callsign], ["side",[str _side, _side] select (_side isEqualType "")]] call ALIVE_sys_statistics_fnc_feedEvent };
    [[player,_replen,"side",_side],"NEO_fnc_messageBroadcast",true,false] spawn BIS_fnc_MP;
};


//Delete objects and groups
{deleteVehicle _x} foreach _units;
{deletevehicle _x} foreach units _grp;
_grp call ALiVE_fnc_DeleteGroupRemote;

sleep 5;
if (_wait select 3) exitWith { ["done", _wait] call NEO_fnc_csWaiting };

//Create new units and vehicles
_units = [];
_vehDir = 0;

_grp = createGroup _side;
_artyBatteries = [];

// A mortar team is named after its CfgGroups entry, not a vehicle, and the first spawn
// (fnc_combatSupport.sqf) puts down the side's static mortar in its place. Only NATO's
// motorised team had a case here, and it built a different team from the first spawn's;
// the other five names went to createVehicle, which made nothing, so the empty battery
// counted as lost at once and respawned again until the limit every battery shares ran out.
private _spawnClass = _type;
if (_type in ["BUS_Support_Mort","BUS_MotInf_MortTeam","OIA_MotInf_MortTeam","OI_support_Mort","HAF_MotInf_MortTeam","HAF_Support_Mort"]) then {
    _unitCount = 1;
    _spawnClass = switch (_type select [0,1]) do {
        case "O" : {"O_Mortar_01_F"};
        case "H" : {"I_Mortar_01_F"};
        default {"B_Mortar_01_F"};
    };
};

private ["_vehPos","_i"];
for "_i" from 1 to _unitCount do
{
    private ["_veh"];
    _vehPos = (_pos getPos [15, _vehDir]); _vehPos set [2, 0];
    _veh = createVehicle [_spawnClass, _vehPos, [], 0, "CAN_COLLIDE"];
    [_veh] call NEO_fnc_artyKeepRounds;
    _veh setDir _vehDir;
    _veh setPosATL _vehPos;
    createVehicleCrew _veh;
    _crew = crew _veh;
    _crew joinSilent _grp;
    _grp addVehicle _veh;
    _veh lock true;
    _vehDir = _vehDir + 90;

    _units pushback _veh;
    _artyBatteries pushback _veh;

    // kept out of other AI mods (LAMBS, VCOM) under Guard, as the rest of ALiVE's groups are
    ["guard", [group driver _veh]] call ALiVE_fnc_modConflicts;

    // set ownership flag for other modules
    _veh setVariable ["ALIVE_CombatSupport", true];

    // Kept out of the profile system, as the first spawn keeps it.
    _veh setVariable ["ALIVE_profileIgnore", true];
    _grp setVariable ["ALIVE_profileIgnore", true];

    // A leader and an assistant to pack and carry the mortar, as the first spawn gives it.
    // Not the motorised teams' cars: the first spawn's are still parked where it left them.
    if (_spawnClass in ["O_Mortar_01_F","B_Mortar_01_F","I_Mortar_01_F"]) then {
        private _prefix = _spawnClass select [0,1];
        private _newgrp = [_vehPos, _side, [format ["%1_soldier_TL_F", _prefix], format ["%1_soldier_F", _prefix]],[],[],[],[],[],_vehDir] call BIS_fnc_spawnGroup;
        (units _newgrp) joinSilent _grp;
        deleteGroup _newgrp;

        private _sptarr = _grp getVariable ["supportWeaponArray",[]];
        _sptarr pushback _veh;
        _grp setvariable ["supportWeaponArray", _sptarr];
    };
};
// A fire mission splits its rounds over this many guns and a mortar team's unpack waits for
// this many tubes, so the default of 3 left a 1-tube team firing a third of every mission.
_grp setVariable ["supportWeaponCount", count _units];

{_x setVariable ["NEO_radioArtyModule", [leader _grp, _callsign], true]} forEach _units;

[[(units _grp select 0),_callsign], "fnc_setGroupID", false, false] spawn BIS_fnc_MP;

//Validate rounds against what the new battery can fire: its live gun where there is one, as
//the first spawn does. NEO_fnc_artyUnitAvailableRounds only knows the vanilla classes, so a
//modded battery came back from a respawn with nothing on its tablet.
_roundsUnit = (if (count _artyBatteries > 0) then {_artyBatteries select 0} else {_type}) call ALiVE_fnc_GetArtyRounds;
// #1129 - a gun whose sole round is a salvo of rockets that each become a shell (Spearhead's Calliope)
// takes Number of ROCKET Rounds too, as on its first spawn
if (_roundsUnit isEqualTo ["CLUSTER"] && {((if (count _artyBatteries > 0) then {typeOf (_artyBatteries select 0)} else {_type}) call ALIVE_fnc_getArtyMagazines) findIf { ["ROCKET SALVO", _x] call ALIVE_fnc_isMagazineOfOrdnanceType } > -1}) then { _roundsUnit = ["CLUSTER", "ROCKETS"] };
{
    if ((_x select 0) in _roundsUnit) then
    {
        _roundsAvailable pushback _x;
    };
} forEach _rounds;

// a missile launcher (the MK41 VLS, 23 Oct): its count capped and the new launcher locked against UAV terminals
_roundsAvailable = [(if (count _artyBatteries > 0) then {_artyBatteries select 0} else {_type}), _artyBatteries, _roundsAvailable] call NEO_fnc_artyLauncherSetup;
leader _grp setVariable ["NEO_radioArtyBatteryRounds", _roundsAvailable, true];

// Carry the Military Logistics Simulation settings from the old leader, read at the top, onto
// the new battery so the resupply watchdog keeps monitoring the asset after respawn.
if (isNil "_oldDefaultRounds") then { _oldDefaultRounds = _roundsAvailable };
{
    _x setVariable ["ALIVE_logistics_enabled", _oldLogisticsEnabled, true];
    _x setVariable ["ALIVE_logistics_source", _oldLogisticsSource, true];
    _x setVariable ["ALIVE_resupply_defaultRounds", _oldDefaultRounds, true];
} forEach _units;
private _newLeader = leader _grp;
_newLeader setVariable ["ALIVE_logistics_enabled", _oldLogisticsEnabled, true];
_newLeader setVariable ["ALIVE_logistics_source", _oldLogisticsSource, true];
_newLeader setVariable ["ALIVE_resupply_defaultRounds", _oldDefaultRounds, true];
if (count _units > 0) then {
    _newLeader setVariable ["ALIVE_resupply_primaryVehicle", _units select 0, true];
};

_codeArray = [_code, ";"] Call CBA_fnc_split;
{
    _vehicle = _x;
    {
        If(_x != "") then {
            [_vehicle, _x] spawn {
                private ["_vehicle", "_spawn"];
                _vehicle = _this select 0;
                _spawn = compile(_this select 1);
                [_vehicle] spawn _spawn;
            };
        };
    } forEach _codeArray;
} forEach _artyBatteries;

private _audio = NEO_radioLogic getvariable ["combatsupport_audio",true];

// Keep the battery on its emplacement unless repositioning was allowed - see the
// matching note at the initial-creation site in fnc_combatSupport.sqf. The FSM
// puts the guns into COMBAT so they engage freely, and Arma treats COMBAT as
// licence to manoeuvre, which drives a self-propelled piece off its position.
// A respawned battery needs the same treatment as the original.
if (!_canMove) then {
    {
        _x disableAI "PATH";
    } forEach (units _grp);
};

//FSM
private _artyfsm = "\x\alive\addons\sup_combatSupport\scripts\NEO_radio\fsms\alivearty.fsm";
private _fsmHandle = [_units, _grp, _callsign, _pos, _roundsAvailable, _canMove, _type, leader _grp, _code, _audio, _side] execFSM _artyfsm;
if (!isNil "ALIVE_sys_statistics_fnc_feedEvent") then { [["Event","SupportAsset"], ["what","Respawned"], ["support","Artillery"], ["callsign",_callsign], ["side",[str _side, _side] select (_side isEqualType "")]] call ALIVE_sys_statistics_fnc_feedEvent };

{
    if ([_side, _x] call NEO_fnc_csShared) then {
        ["Arty", _x, "add", [leader _grp, _grp, _callsign, _units, _roundsAvailable, _fsmHandle]] call NEO_fnc_csListChange;
    };
} forEach _sides;

// removed while it was being made
if (["done", _wait] call NEO_fnc_csWaiting) exitWith { [_side, "ARTY", _callsign] call NEO_fnc_radioSupportRemove };

_replen = ["STR_ALIVE_CS_MSG_BACK_ON_STATION", _callsign];
[[player,_replen,"side",_side],"NEO_fnc_messageBroadcast",true,false] spawn BIS_fnc_MP;
