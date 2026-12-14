#include "\x\alive\addons\mil_ied\script_component.hpp"
SCRIPT(IEDAmbush);

/* ----------------------------------------------------------------------------
Function: ALiVE_fnc_IEDAmbush

Description:
A squad that comes in after an IED goes off, to finish the survivors (Ambush Chance After a
Blast; Will501 on Discord, 15 Oct). It is the nearest hostile force's: the unit classes of
the nearest virtual group hostile to the players' side within 3 km, so it matches whoever
holds the area, a mod faction included. With no such group, or no player near the blast,
there is no ambush.

The squad appears 150-300 m away where no player near the blast can see it, searches and
destroys round the blast, then pulls back after 3 to 5 minutes or once half of it is down,
and is removed once no player is within 800 m. It costs no commander anything and is kept out
of the profile system, so it never joins anyone's forces.

With Ambush Squad set to wait (#1282) it is given the IED itself as it is armed. The squad then
lies in cover 80-180 m from it, put down out of sight once a player is within 600 m, and holds
its fire until the IED goes off. It also attacks if it is shot at or a player walks into it. If
the IED is disarmed, or taken away because the players have left, it slips off and is removed.
At most AMBUSH_WAITING_MAX squads wait at once, whatever the number of IEDs.

Parameters:
Array - the blast position
Array - optional: who it is after, in place of the players within 300 m (tests)
Object - optional: an armed IED to wait beside

Returns:
Nothing

Author:
Jman
Goldwep
---------------------------------------------------------------------------- */

#define AMBUSH_WAITING_MAX 2

if (!isServer) exitWith {};
params [["_pos", [0,0,0], [[]]], ["_targets", [], [[]]], ["_ied", objNull, [objNull]]];
private _wait = !isNull _ied;

private _debug = ADDON getVariable ["debug", false];
if (_debug isEqualType "") then { _debug = _debug in ["true", "1"] };
private _say = { if (_debug) then { ["ALIVE-%1 IED ambush: %2", time, _this] call ALiVE_fnc_dump } };

private _fnc_near = { if (_targets isNotEqualTo []) then { _targets select { alive _x } } else { allPlayers select { alive _x && {(vehicle _x) distance2D _pos < _this} } } };
// [the players it is after, nearest and farthest it may appear from the IED, how far from any player, in cover]:
// the squad, or grpNull when there is no ambush
private _fnc_squad = {
    params ["_players", "_from", "_spread", "_clear", "_cover"];
    if (isNil "ALiVE_profileHandler") exitWith { "no profile system to find a hostile force from, no ambush" call _say; grpNull };

    // the nearest virtual group hostile to the players' side
    private _pSide = side group (_players select 0);
    private _best = [];
    private _bestD = 1e9;
    {
        _x params ["_sideObj", "_sideText"];
        if ((_pSide getFriend _sideObj) < 0.6) then {
            {
                private _d = (_x select 2 select 2) distance2D _pos;
                if (_d < _bestD) then { _bestD = _d; _best = _x };
            } forEach ([_pos, 3000, [_sideText, "entity"]] call ALIVE_fnc_getNearProfiles);
        };
    } forEach [[east, "EAST"], [west, "WEST"], [resistance, "GUER"]];
    if (_best isEqualTo []) exitWith { "no hostile force within 3 km, no ambush" call _say; grpNull };

    private _classes = ([_best, "unitClasses", []] call ALIVE_fnc_hashGet) select { isClass (configFile >> "CfgVehicles" >> _x) && {_x isKindOf "CAManBase"} };
    if (_classes isEqualTo []) exitWith { "the nearest hostile force has no infantry classes, no ambush" call _say; grpNull };
    _classes = _classes select [0, 6];
    private _side = [[_best, "side", "EAST"] call ALIVE_fnc_hashGet] call ALiVE_fnc_sideTextToObject;

    // on land, where no player near the blast can see it; one that waits lies by something to hide behind, off the road
    private _spot = [];
    for "_i" from 1 to 40 do {
        private _p = _pos getPos [_from + random _spread, random 360];
        _p set [2, 0];
        private _eye = (ATLToASL _p) vectorAdd [0, 0, 1.6];
        if (!surfaceIsWater _p && {([_p, _clear] call ALiVE_fnc_anyPlayersInRange) == 0}
            && {!_cover || {!isOnRoad _p && {_i > 25 || {(nearestTerrainObjects [_p, ["TREE", "SMALL TREE", "BUSH", "ROCK", "ROCKS", "HIDE", "WALL", "HOUSE"], 12, false]) isNotEqualTo []}}}}
            && {(_players findIf {
                private _pe = eyePos _x;
                !(terrainIntersectASL [_pe, _eye]) && {(lineIntersectsSurfaces [_pe, _eye, vehicle _x, objNull, true, 1, "VIEW", "FIRE"]) isEqualTo []}
            }) < 0}) exitWith { _spot = _p };
    };
    if (_spot isEqualTo []) exitWith { format ["no spot out of sight %1-%2 m from the blast, no ambush", _from, _from + _spread] call _say; grpNull };

    private _grp = createGroup [_side, true];
    _grp setVariable ["ALIVE_profileIgnore", true, true];
    { _grp createUnit [_x, _spot, [], 5, "FORM"] } forEach _classes;
    { _x setVariable ["ALIVE_profileIgnore", true, true] } forEach units _grp;
    format ["%1 men of %2 (%3) %4 m from the IED at %5", count units _grp, [_best, "faction", ""] call ALIVE_fnc_hashGet, _side, round (_spot distance2D _pos), _pos] call _say;
    _grp
};

private _grp = grpNull;
// how it starts: "blast" goes in to the IED, "found" fights where it is, "gone" just leaves
private _go = "blast";
if (_wait) then {
    private _fnc_armed = { !isNull _ied && {!(_ied getVariable ["ALiVE_IED_Disarmed", false])} };
    if (isNil "ALiVE_IED_ambushWaiting") then { ALiVE_IED_ambushWaiting = [] };
    while { isNull _grp && {call _fnc_armed} } do {
        sleep (5 + random 5);
        private _about = 600 call _fnc_near;
        // a place is taken in one step: a whole town's IEDs are armed together and look at the same moment
        private _mine = false;
        isNil {
            ALiVE_IED_ambushWaiting = ALiVE_IED_ambushWaiting select { !isNull _x };
            if (call _fnc_armed && {_about isNotEqualTo []} && {count ALiVE_IED_ambushWaiting < AMBUSH_WAITING_MAX}) then {
                ALiVE_IED_ambushWaiting pushBack _ied;
                _mine = true;
            };
        };
        if (_mine) then {
            _grp = [_about, 80, 100, 200, true] call _fnc_squad;
            if (isNull _grp) then { ALiVE_IED_ambushWaiting = ALiVE_IED_ambushWaiting - [_ied]; sleep 20 };
        };
    };
    if (isNull _grp) exitWith {};

    // the blast has no second squad, and the IED's end tells this one whether it went off or was only taken away
    _ied setVariable ["ALiVE_IED_AmbushGroup", _grp];
    _ied addEventHandler ["Deleted", {
        params ["_ied"];
        private _g = _ied getVariable ["ALiVE_IED_AmbushGroup", grpNull];
        if (!isNull _g) then { _g setVariable ["ALiVE_IED_blast", (_ied getVariable ["ALiVE_IED_WentOff", false]) || {_ied getVariable ["ALiVE_IED_Detonating", false]}] };
    }];
    ["guard", [_grp]] call ALiVE_fnc_modConflicts;
    _grp setBehaviour "STEALTH";
    _grp setCombatMode "GREEN";
    {
        _x setUnitPos "DOWN";
        _x disableAI "PATH";
        _x disableAI "AUTOCOMBAT";
        _x doWatch _pos;
        // a near miss rouses them as well as a hit
        _x addEventHandler ["Suppressed", {
            params ["_u", "", "_by"];
            if (!isNull _by && {((side group _by) getFriend (side group _u)) < 0.6}) then { (group _u) setVariable ["ALiVE_IED_found", true, true] };
        }];
    } forEach units _grp;
    private _size = count units _grp;
    _go = "";
    while { _go == "" } do {
        sleep 1;
        private _men = (units _grp) select { alive _x };
        _go = switch (true) do {
            case (isNull _grp || {_men isEqualTo []}): { "dead" };
            // nobody left to finish off, the blast is let go
            case (isNull _ied): { ["gone", "blast"] select ((_grp getVariable ["ALiVE_IED_blast", false]) && {(300 call _fnc_near) isNotEqualTo []}) };
            case !(call _fnc_armed): { "gone" };
            case (count _men < _size || {_grp getVariable ["ALiVE_IED_found", false]} || {(_men findIf { damage _x > 0.05 }) > -1}
                || {((600 call _fnc_near) findIf { private _p = _x; (_men findIf { (_x distance _p) < 30 }) > -1 }) > -1}): { "found" };
            default { "" };
        };
    };
    ALiVE_IED_ambushWaiting = ALiVE_IED_ambushWaiting - [_ied];
    format ["the waiting squad: %1", _go] call _say;
    if (isNull _grp) exitWith {};
    {
        _x enableAI "PATH";
        _x enableAI "AUTOCOMBAT";
        _x setUnitPos "AUTO";
        _x doWatch objNull;
        _x doFollow leader _grp;
    } forEach units _grp;
    _grp setBehaviour "AWARE";
} else {
    private _players = 300 call _fnc_near;
    if (_players isEqualTo []) exitWith { "no player within 300 m of the blast, no ambush" call _say };
    _grp = [_players, 150, 150, 120, false] call _fnc_squad;
};
if (isNull _grp || {_go == "dead"}) exitWith {};

private _units = units _grp;
if (_go != "gone") then {
    private _at = [_pos, getPosATL leader _grp] select (_go == "found");
    // kept out of other AI mods under Guard, like the rest of ALiVE's groups; under Integrate, LAMBS Danger
    // stalks the survivors with it instead, once it is in close
    if (["creep", [_grp, _at]] call ALiVE_fnc_lambs) then {
        // the other AI mods are still kept off it
        ["guard", [_grp, "PROFILE"]] call ALiVE_fnc_modConflicts;
    } else {
        ["guard", [_grp]] call ALiVE_fnc_modConflicts;
    };
    _grp setCombatMode "RED";
    // in fast to the blast, then search and destroy round it; told nothing about the players, so it
    // closes in rather than starting a long-range firefight from where it appears
    if (_go == "blast") then {
        private _in = _grp addWaypoint [_pos getPos [40, _pos getDir (leader _grp)], 0];
        _in setWaypointType "MOVE";
        _in setWaypointBehaviour "AWARE";
        _in setWaypointSpeed "FULL";
        _grp setCurrentWaypoint _in;
    };
    private _wp = _grp addWaypoint [_at, 30];
    _wp setWaypointType "SAD";
    _wp setWaypointBehaviour "COMBAT";
} else { _grp setCombatMode "YELLOW" };

[_grp, _pos, count _units, _debug, _go == "gone"] spawn {
    params ["_grp", "_pos", "_size", "_debug", "_leave"];
    private _say = { if (_debug) then { ["ALIVE-%1 IED ambush: %2", time, _this] call ALiVE_fnc_dump } };
    private _pullAt = if (_leave) then { 0 } else { time + 180 + random 120 };
    waitUntil { sleep 5; isNull _grp || {({ alive _x } count units _grp) <= _size / 2} || {time > _pullAt} };
    if (isNull _grp || {({ alive _x } count units _grp) == 0}) exitWith {};
    // back the way it came, away from the blast
    private _leader = leader _grp;
    // Integrate: the LAMBS stalk ends first
    ["stop", [_grp, "pulling back"]] call ALiVE_fnc_lambs;
    while { (count waypoints _grp) > 0 } do { deleteWaypoint ((waypoints _grp) select 0) };
    _grp setBehaviour "AWARE";
    _grp addWaypoint [_pos getPos [700, _pos getDir _leader], 50];
    "pulling back" call _say;
    waitUntil { sleep 10; isNull _grp || {({ alive _x } count units _grp) == 0} || {(units _grp) findIf { alive _x && {([getPosATL _x, 800] call ALiVE_fnc_anyPlayersInRange) > 0} } < 0} };
    if (!isNull _grp) then {
        { if (alive _x) then { deleteVehicle _x } } forEach units _grp;
        "removed, out of every player's reach" call _say;
    };
};
