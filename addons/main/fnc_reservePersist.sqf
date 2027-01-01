#include "\x\alive\addons\main\script_component.hpp"
SCRIPT(reservePersist);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_reservePersist

Description:
    Keeps the placement modules' unwoken reserves across a persistent save.

    The reserve pools are built only while a module places its forces, and a
    persistent load skips placement, so every reserve not yet woken was lost
    on a reload. A vehicle reserve's parked vehicle came back (it is a
    profile) but its crew, held in the pool, did not, so it stayed parked,
    empty and locked for good.

    "save" lists each module's objectives that still hold reserves, for the
    mission store the Data module writes. "restore" rebuilds a module's
    objectives from that list on a persistent load and starts their watcher.

    A module is matched by its class and its position, rounded to the metre:
    the same module in the same mission. Buildings an objective had locked
    after players were near them are not kept: they are only marked again.

Parameters:
    _this select 0: STRING - "save" or "restore"
    _this select 1: OBJECT - the placement module logic ("restore")
    _this select 2: CODE   - the module's MAINCLASS function ("restore")

Returns:
    "save": ARRAY - [[module key, [[centre, size, pool, activeAtSpawn, activeProfileIDs], ...]], ...]
    "restore": NUMBER - reserve entries brought back

Examples:
    (begin example)
    private _saved = ["save"] call ALIVE_fnc_reservePersist;
    ["restore", _logic, MAINCLASS] call ALIVE_fnc_reservePersist;
    (end)

See Also:
    ALIVE_fnc_reserveWatch, ALIVE_fnc_activateReserve

Author:
    Jman
Peer Reviewed:
    nil
---------------------------------------------------------------------------- */

params [
    ["_op", "", [""]],
    ["_logic", objNull, [objNull]],
    ["_modClass", {}, [{}]]
];

private _fnc_key = {
    params ["_m"];
    format ["%1|%2", typeOf _m, (getPosATL _m) apply { round _x }]
};

switch (_op) do {

    case "save": {
        private _out = [];
        {
            private _m = _x;
            if (!isNull _m) then {
                private _rows = [];
                {
                    private _pool = [_x, "reservePool", []] call ALiVE_fnc_hashGet;
                    if (count _pool > 0) then {
                        _rows pushBack [
                            [_x, "center"] call ALiVE_fnc_hashGet,
                            [_x, "size", 200] call ALiVE_fnc_hashGet,
                            +_pool,
                            [_x, "reserveActiveAtSpawn", 0] call ALiVE_fnc_hashGet,
                            +([_x, "activeProfileIDs", []] call ALiVE_fnc_hashGet)
                        ];
                    };
                } forEach (_m getVariable ["ALiVE_reserveClusters", []]);
                if (count _rows > 0) then { _out pushBack [[_m] call _fnc_key, _rows] };
            };
        } forEach (missionNamespace getVariable ["ALiVE_reserveModules", []]);
        _out
    };

    case "restore": {
        if (isNull _logic || {isNil "ALiVE_fnc_getData"} || {isNil "ALiVE_sys_data_mission_data"}) exitWith { 0 };
        private _saved = ["ALiVE_reservePools"] call ALiVE_fnc_getData;
        if (isNil "_saved" || {!(_saved isEqualType [])}) exitWith { 0 };
        private _key = [_logic] call _fnc_key;
        private _i = _saved findIf { _x isEqualType [] && {(_x param [0, ""]) isEqualTo _key} };
        if (_i < 0) exitWith { 0 };

        private _hasProfile = { !isNil {[ALIVE_profileHandler, "getProfile", _this] call ALIVE_fnc_profileHandler} };
        private _clusters = [];
        private _count = 0;
        {
            _x params [["_center", [0,0,0]], ["_size", 200], ["_pool", []], ["_activeAtSpawn", 0], ["_activeIDs", []]];
            // A vehicle reserve needs its parked vehicle and the empty group its crew joins. The save leaves out
            // groups with no men (11 Dec), so that empty group is made again here, as the placement module makes
            // it. Under a new ID: the old one may be the next one given out, and by then belong to another group,
            // or to one made here for another reserve. So a group counts as this reserve's own only if it has no
            // men and wasn't made here (saves from before 11 Dec still hold them). With the vehicle gone its
            // people come on foot, as when the vehicle is destroyed before it wakes.
            private _keep = [];
            private _crewed = [];
            {
                if ((_x param [0, ""]) isEqualTo "VEHICLE") then {
                    _x params ["", "_group", "_vehID", "_entID", "_faction", "_onSpawn", "_onSpawnOnce"];
                    private _own = [ALIVE_profileHandler, "getProfile", _entID] call ALIVE_fnc_profileHandler;
                    private _hasOwn = !isNil "_own" && {([_own, "type", ""] call ALiVE_fnc_hashGet) isEqualTo "entity"}
                        && {([_own, "unitClasses", []] call ALiVE_fnc_hashGet) isEqualTo []}
                        && {!(_entID in (missionNamespace getVariable ["ALiVE_reserveCrewsMade", []]))};
                    if (_hasOwn || {!(_vehID call _hasProfile)}) then {
                        _keep pushBack _x;
                    } else {
                        private _veh = [ALIVE_profileHandler, "getProfile", _vehID] call ALIVE_fnc_profileHandler;
                        private _pos = +([_veh, "position"] call ALIVE_fnc_hashGet);
                        private _newID = format ["%1-%2", _faction, [ALIVE_profileHandler, "getNextInsertEntityID"] call ALIVE_fnc_profileHandler];
                        private _ent = [nil, "create"] call ALIVE_fnc_profileEntity;
                        [_ent, "init"] call ALIVE_fnc_profileEntity;
                        [_ent, "profileID", _newID] call ALIVE_fnc_profileEntity;
                        [_ent, "position", _pos] call ALIVE_fnc_profileEntity;
                        [_ent, "side", [_veh, "side"] call ALIVE_fnc_hashGet] call ALIVE_fnc_profileEntity;
                        [_ent, "faction", _faction] call ALIVE_fnc_profileEntity;
                        [_ent, "isSPE", false] call ALIVE_fnc_profileEntity;
                        [_ent, "objectType", _group select [(_group find ">") + 1]] call ALIVE_fnc_profileEntity;
                        [_ent, "aiBehaviour", "STEALTH"] call ALIVE_fnc_profileEntity;
                        [_ent, "onEachSpawn", _onSpawn] call ALIVE_fnc_profileEntity;
                        [_ent, "onEachSpawnOnce", _onSpawnOnce] call ALIVE_fnc_profileEntity;
                        [_ent, "despawnPosition", _pos] call ALIVE_fnc_profileEntity;
                        // the AI Commander leaves both alone until the reserve wakes
                        [_ent, "busy", true] call ALIVE_fnc_profileEntity;
                        if (isNil "ALiVE_reserveCrewsMade") then { ALiVE_reserveCrewsMade = [] };
                        ALiVE_reserveCrewsMade pushBack _newID;
                        [_veh, "busy", true] call ALIVE_fnc_profileVehicle;
                        [ALIVE_profileHandler, "registerProfile", _ent] call ALIVE_fnc_profileHandler;
                        [_ent, _veh] call ALIVE_fnc_createProfileVehicleAssignment;
                        private _entry = +_x;
                        _entry set [3, _newID];
                        _keep pushBack _entry;
                        _crewed pushBack _ent;
                    };
                } else {
                    _keep pushBack _x;
                };
            } forEach _pool;
            if (count _keep > 0) then {
                private _c = [] call ALiVE_fnc_hashCreate;
                [_c, "center", _center] call ALiVE_fnc_hashSet;
                [_c, "size", _size] call ALiVE_fnc_hashSet;
                [_c, "reservePool", _keep] call ALiVE_fnc_hashSet;
                [_c, "reserveActiveAtSpawn", _activeAtSpawn] call ALiVE_fnc_hashSet;
                [_c, "activeProfileIDs", _activeIDs] call ALiVE_fnc_hashSet;
                [_c, "lastReserveWake", -999] call ALiVE_fnc_hashSet;
                [_c, "reserveModule", _logic] call ALiVE_fnc_hashSet;
                [_c, "reserveModuleClass", _modClass] call ALiVE_fnc_hashSet;
                { [_x, "homeCluster", _c] call ALiVE_fnc_hashSet } forEach _crewed;
                _clusters pushBack _c;
                _count = _count + count _keep;
            };
        } forEach ((_saved select _i) param [1, []]);

        if (_clusters isNotEqualTo []) then {
            [_clusters, _logic] call ALIVE_fnc_reserveWatch;
            ["%1 - %2 reserves waiting at %3 objectives brought back from the save", typeOf _logic, _count, count _clusters] call ALiVE_fnc_dump;
        };
        _count
    };

    default { [] };
};
