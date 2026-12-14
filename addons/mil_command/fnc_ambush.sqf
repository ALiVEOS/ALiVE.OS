#include "\x\alive\addons\mil_command\script_component.hpp"
SCRIPT(ambush);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_ambush

Description:
Two ambush commands for active units:
- [x, y, position]: goes to the position, lays mines on its roads and moves off
- ["hold", road position, distance, home position]: the Ambush and Patrol Groups of the Custom Military Placement
  module (#1281). The group lies in a line at its home position facing the road, holding fire, until an enemy it has
  seen comes within the distance of the road position, one comes within 50 m, or it takes a loss. Then it opens fire,
  and goes back to waiting three minutes after the last enemy has gone. Runs each time the group is spawned

Parameters:
Profile - profile
Args - array

Returns:

Examples:
(begin example)
[_profile, "setActiveCommand", ["ALIVE_fnc_ambush","spawn",[_destinationPos]]] call ALIVE_fnc_profileEntity;
(end)

See Also:

Author:
Highhead
Jman
---------------------------------------------------------------------------- */

params [
    ["_profile", ["",[],[],nil], [[]]],
    ["_params", [], [[]]]
];

if ((_params param [0, ""]) isEqualTo "hold") exitWith {
    _params params ["", ["_road", [0,0,0], [[]]], ["_reach", 120, [0]], ["_home", [0,0,0], [[]]]];
    waitUntil { sleep 0.5; [_profile, "active", false] call ALiVE_fnc_HashGet };
    private _t0 = time;
    waitUntil { sleep 0.5; !isNull (_profile select 2 select 13) || {time - _t0 > 30} };
    private _group = _profile select 2 select 13;
    if (isNull _group) exitWith {};
    sleep 0.5;
    private _facing = _home getDir _road;
    private _id = [_profile, "profileID", ""] call ALiVE_fnc_HashGet;

    // each man to his place in the line, down and watching the road. Moved there at once when no player is near to see it
    private _fnc_lie = {
        params ["_instantly"];
        _group setVariable ["ALiVE_lambs_mute", true, true];
        [_group, "STEALTH"] remoteExecCall ["setBehaviour", leader _group];
        [_group, "GREEN"] remoteExecCall ["setCombatMode", leader _group];
        [_group, false] remoteExecCall ["enableAttack", leader _group];
        private _men = (units _group) select { alive _x && {vehicle _x == _x} };
        {
            private _spot = _home getPos [5 * (_forEachIndex - ((count _men) - 1) / 2), _facing + 90];
            _spot set [2, 0];
            private _free = _spot findEmptyPosition [0, 8, typeOf _x];
            if (_free isNotEqualTo []) then { _spot = _free };
            if (surfaceIsWater _spot) then { _spot = getPosATL _x };
            if (_instantly) then { _x setPosATL _spot; [_x, _facing] remoteExecCall ["setDir", _x]; _x remoteExecCall ["doStop", _x] } else { [_x, _spot] remoteExecCall ["doMove", _x] };
            // prone where he can see the road from there, else kneeling
            private _eye = (AGLToASL _spot) vectorAdd [0, 0, 0.4];
            private _low = !(terrainIntersectASL [_eye, (AGLToASL _road) vectorAdd [0, 0, 1]]);
            [_x, ["MIDDLE", "DOWN"] select _low] remoteExecCall ["setUnitPos", _x];
            [_x, _road] remoteExecCall ["doWatch", _x];
        } forEach _men;
    };
    private _side = side _group;
    // the enemies that set it off: in the killing ground and seen, or almost on top of it
    private _fnc_enemies = {
        params ["_far"];
        private _lead = leader _group;
        (((_road nearEntities [["CAManBase", "LandVehicle"], _far]) + (_lead nearEntities [["CAManBase", "LandVehicle"], 50])) select {
            alive _x && {(side _x) != civilian} && {(_side getFriend (side _x)) < 0.6} && {(_group knowsAbout _x) > 0.5 || {(_x distance2D _lead) < 50}}
        })
    };
    private _fnc_men = { { alive _x } count units _group };

    [([_home, 300] call ALiVE_fnc_anyPlayersInRange) == 0] call _fnc_lie;
    private _strength = call _fnc_men;
    private _owner = groupOwner _group;
    private _sprung = false;
    private _lastSeen = 0;
    while { !isNull _group && {[_profile, "active", false] call ALiVE_fnc_HashGet} && {(call _fnc_men) > 0} } do {
        private _found = [[_reach, 400] select _sprung] call _fnc_enemies;
        if (_sprung) then {
            if (_found isNotEqualTo []) then { _lastSeen = time };
            if (time - _lastSeen > 180) then {
                _sprung = false;
                _strength = call _fnc_men;
                [false] call _fnc_lie;
                ["ALiVE ambush %1 at %2: no enemy for 3 minutes, waiting again", _id, mapGridPosition _home] call ALiVE_fnc_dump;
            };
        } else {
            if (_found isNotEqualTo [] || {(call _fnc_men) < _strength}) then {
                _sprung = true;
                _lastSeen = time;
                _group setVariable ["ALiVE_lambs_mute", false, true];
                { [_group, _x] remoteExecCall ["reveal", leader _group] } forEach _found;
                [_group, "COMBAT"] remoteExecCall ["setBehaviour", leader _group];
                [_group, "RED"] remoteExecCall ["setCombatMode", leader _group];
                [_group, true] remoteExecCall ["enableAttack", leader _group];
                {
                    [_x, "AUTO"] remoteExecCall ["setUnitPos", _x];
                    [_x, objNull] remoteExecCall ["doWatch", _x];
                    if (_x != leader _group) then { [_x, leader _group] remoteExecCall ["doFollow", _x] };
                } forEach units _group;
                ["ALiVE ambush %1 at %2: opened fire, %3 enemies near the road, %4 of %5 men", _id, mapGridPosition _home, count _found, call _fnc_men, _strength] call ALiVE_fnc_dump;
            } else {
                // handed to another machine, which doesn't know the orders it had
                if (groupOwner _group != _owner) then { _owner = groupOwner _group; [false] call _fnc_lie };
            };
        };
        sleep 2;
    };
};

//["Params %1",_params] call AliVE_fnc_DumpH; getRelDir

private _destination = _params param [2, [0,0,0], [[]]];

if (isnil "_profile") exitwith {};

private _profileID = [_profile,"profileID"] call ALiVE_fnc_HashGet;
private _type = [_profile,"type",""] call ALiVE_fnc_HashGet;
private _assignments = [_profile,"vehicleAssignments",["",[],[],nil]] call ALIVE_fnc_HashGet;
private _pos = [_profile,"position"] call ALiVE_fnc_HashGet;
private _bombs = [];

if (isnil "_pos") exitwith {};

waituntil {sleep 0.5; [_profile,"active"] call ALiVE_fnc_HashGet};
waituntil {sleep 0.5; !isnil {(_profile select 2 select 13)} && {!isnull (_profile select 2 select 13)}};

if (_type == "entity") then {
    private ["_driver","_gunner","_inVehicle"];

    private _group = _profile select 2 select 13;
    private _units = +(units _group);

    //["Waiting for Entity to arrive!"] call AliVE_fnc_DumpH;
    waituntil {sleep 2; {alive _x && _x distance _destination < 50} count _units > 0 || count _units == 0};

    private _roads = _destination nearRoads 50;

    if (count _roads > 0) then {

        //["Entity arrived and Roads found!"] call AliVE_fnc_DumpH;
        {
            private _agent = _x;
            private _road = selectRandom _roads;

            [_agent, _road, _bombs] spawn {

                private _agent = _this select 0;
                private _road = _this select 1;
                private _bombs = _this select 2;

                private _bombTypes = ["ALIVE_IEDUrbanSmall_Remote_Ammo","ALIVE_IEDLandSmall_Remote_Ammo","ALIVE_IEDLandBig_Remote_Ammo"];
                private _roadPos = _road getRelPos [4,90];

                private _time = time;
                private _timeout = 30;

                [_agent, _roadPos] call ALiVE_fnc_doMoveRemote;

                waituntil {_agent call ALiVE_fnc_UnitReadyRemote || {time - _time >= _timeout}};

                private _bombPos = getposATL _agent; 
                
                //set pos a little below ground to not make IED object clip
                _bombPos set [2,-0.1];

                //["Creating IED at %1!",_bombPos] call AliVE_fnc_DumpH;
                private _bombObject = createVehicle [selectRandom _bombTypes, _bombPos, [], 0, "CAN_COLLIDE"];

                //place real mine a little above IED or they won't explode
                _bombPos set [2,0.1];

                //Create real mine
                private _bomb = createMine [selectRandom ["ATMine","APERSMine"], _bombPos, [], 0];

                //disableSim to not make them explode on placement (esp. happening for APERS)
                _bomb enableSimulationGlobal false;
                _bomb hideObjectGlobal true;

                _agent playActionNow "PutDown";

                _bombs pushBack _bomb;
                _bombs pushBack _bombObject;
            };
        } foreach _units;

        private _newPosition = [
            _destination,
            100,
            250,
            1,
            0,
            100,
            0,
            [],
            [_destination]
        ] call BIS_fnc_findSafePos;

        //["Entity moves off site!"] call AliVE_fnc_DumpH;
        [_group,_newPosition] call ALiVE_fnc_MoveRemote;
        _group setbehaviour "AWARE";
        _group setSpeedmode "NORMAL";

        [_bombs,_destination] spawn {
            private _time = time;
            private _timeout = 1800;

            sleep 30;

            //["Enabling bombs!"] call AliVE_fnc_DumpH;
            {_x enableSimulationGlobal true} foreach (_this select 0);
            
            waituntil {sleep 10; time - _time > _timeout};

            //["Cleaning up whats left"] call AliVE_fnc_DumpH;
            {deletevehicle _x} foreach (_this select 0);
        };
    };
};
