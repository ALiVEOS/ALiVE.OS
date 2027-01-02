/*
    ALIVE_fnc_RespawnGroundAsset
    #690: replace a lost Combat Support ground transport at its base, within the module's
    Ground Transport respawn limit. The lost one is taken off the tablet; when players are
    aboard it or near it, the hull is left where it is (its crew is cleared once they move
    away) and the replacement still comes from base.
    Once a player has got into a lost one, it is theirs for good (#1202): never deleted at respawn, saved by Player
    Logistics, and not taken back by Combat Support after a load.
    Params: [vehicle, group, callsign, base, direction, class, respawn seconds, code, audio]
    Author: Jman
*/
params ["_veh", "_grp", "_callsign", "_pos", "_dir", "_type", "_respawn", "_code", ["_audio", false], ["_settings", []]];
private _side = _veh getVariable ["NEO_groundSide", switch (getNumber (configFile >> "CfgVehicles" >> _type >> "side")) do { case 1: {WEST}; case 2: {RESISTANCE}; default {EAST} }];
private _say = { [[player, _this, "side", _side], "NEO_fnc_messageBroadcast", true, false] spawn BIS_fnc_MP };

// A player who gets into the lost one takes it (#1202): marked, so the respawn below leaves it and a load doesn't
// hand it back to Combat Support, and saved by Player Logistics from then on. A GAZ-66 transport taken by players
// was deleted at the respawn when nobody happened to be aboard, and lost
[_veh] spawn {
    params ["_veh"];
    waitUntil { sleep 2; isNull _veh || {!alive _veh} || {({ isPlayer _x } count crew _veh) > 0} };
    if (isNull _veh || {!alive _veh}) exitWith {};
    _veh setVariable ["ALiVE_CS_takenByPlayers", true, true];
    _veh setVariable ["ALiVE_CS_syncedFor", nil, true];
    if (!isNil "ALiVE_SYS_LOGISTICS") then { [ALiVE_SYS_LOGISTICS, "updateObject", [_veh]] call ALiVE_fnc_logistics };
};

// off the tablet straight away, the last one of its callsign too: taken off only after the respawn limit check, one
// lost with no respawns left stayed listed for good, its empty hull pinned on the map as if it served BLUFOR
{ ["Ground", _x, "drop", _veh] call NEO_fnc_csListChange } forEach [WEST, EAST, RESISTANCE, CIVILIAN];

// the War Room's live feed (Statistics): the asset was lost; Exhausted follows if it has no respawns left
if (!isNil "ALIVE_sys_statistics_fnc_feedEvent") then { [["Event","SupportAsset"], ["what","Destroyed"], ["support","Ground"], ["callsign",_callsign], ["side",[str _side, _side] select (_side isEqualType "")]] call ALIVE_sys_statistics_fnc_feedEvent };
if ((["GROUND", _callsign, "GROUND_RESPAWN_LIMIT"] call NEO_fnc_respawnLeft) == 0) exitWith { ["STR_ALIVE_CS_MSG_OUT_OF_GROUND"] call _say; if (!isNil "ALIVE_sys_statistics_fnc_feedEvent") then { [["Event","SupportAsset"], ["what","Exhausted"], ["support","Ground"], ["callsign",_callsign], ["side",[str _side, _side] select (_side isEqualType "")]] call ALIVE_sys_statistics_fnc_feedEvent }; };

private _wait = ["start", ["GROUND", _side, _callsign, [_veh], _grp]] call NEO_fnc_csWaiting;
sleep (["GROUND", _callsign, _respawn] call NEO_fnc_respawnTime);
// removed by the mission during the wait
if (_wait select 3) exitWith { ["done", _wait] call NEO_fnc_csWaiting };
private _out = false;
isNil { _out = !(["GROUND", _callsign, "GROUND_RESPAWN_LIMIT"] call NEO_fnc_respawnTake) };
if (_out) exitWith { ["done", _wait] call NEO_fnc_csWaiting; ["STR_ALIVE_CS_MSG_OUT_OF_GROUND"] call _say; if (!isNil "ALIVE_sys_statistics_fnc_feedEvent") then { [["Event","SupportAsset"], ["what","Exhausted"], ["support","Ground"], ["callsign",_callsign], ["side",[str _side, _side] select (_side isEqualType "")]] call ALIVE_sys_statistics_fnc_feedEvent }; };

// a supply truck still working on it: let it finish or give up first
private _t = time;
waitUntil { sleep 5; !(_veh getVariable ["ALIVE_resupply_inProgress", false]) || {time - _t > 300} };

// kept when players are aboard or took it earlier; theirs to drive out, its crew cleared once they're gone
private _keep = !isNull _veh && {alive _veh} && {(_veh getVariable ["ALiVE_CS_takenByPlayers", false]) || {({ isPlayer _x } count crew _veh) > 0}};
["COMBAT SUPPORT - %1 respawn: the lost %2 is %3 (there %4, alive %5, taken by players %6, players aboard %7)", _callsign, _type, ["replaced and removed", "kept for the players, a new one comes from base"] select _keep, !isNull _veh, alive _veh, _veh getVariable ["ALiVE_CS_takenByPlayers", false], { isPlayer _x } count crew _veh] call ALiVE_fnc_dump;
if (_keep) then {
    _veh setVariable ["NEO_groundDefendPaused", true, true];
    _veh lockDriver false;
    [_veh, _grp] spawn {
        params ["_veh", "_grp"];
        waitUntil { sleep 10; isNull _veh || {({ isPlayer _x } count crew _veh) == 0} };
        { if (!isPlayer _x) then { deleteVehicle _x } } forEach (units _grp);
        _grp call ALiVE_fnc_DeleteGroupRemote;
    };
} else {
    if (!isNull _veh) then { deleteVehicle _veh };
    { deleteVehicle _x } forEach (units _grp);
    _grp call ALiVE_fnc_DeleteGroupRemote;
    waitUntil { isNull _veh };
};

if (_wait select 3) exitWith { ["done", _wait] call NEO_fnc_csWaiting };
[_type, _pos, _dir, _callsign, _code, _settings, _side] call NEO_fnc_groundSpawn;
// removed while it was being made
if (["done", _wait] call NEO_fnc_csWaiting) exitWith { [_side, "GROUND", _callsign] call NEO_fnc_radioSupportRemove };
["STR_ALIVE_CS_MSG_BACK_ON_STATION", _callsign] call _say;
if (!isNil "ALIVE_sys_statistics_fnc_feedEvent") then { [["Event","SupportAsset"], ["what","Respawned"], ["support","Ground"], ["callsign",_callsign], ["side",[str _side, _side] select (_side isEqualType "")]] call ALIVE_sys_statistics_fnc_feedEvent };
