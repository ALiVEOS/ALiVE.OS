#include "\x\alive\addons\mil_IED\script_component.hpp"
SCRIPT(createBomber);

// Suicide Bomber - create Suicide Bomber at location
private ["_location","_debug","_victim","_size","_faction","_bomber"];

if !(isServer) exitWith {["Suicide Bomber Not running on server!"] call ALiVE_fnc_dump;};

_victim = objNull;

if (typeName (_this select 0) == "ARRAY") then {
    _location = (_this select 0) select 0;
    _size = (_this select 0) select 1;
    _faction = (_this select 0) select 2;
} else {
    _bomber = _this select 0;
};

// Pick the first valid target from the trigger's thisList, excluding any
// player who has a Zeus curator assigned. This is the real fix for the
// bomber chasing the Zeus camera: victim SELECTION is where it matters, so
// even if a curator armed the trigger the bomber can't lock onto the camera.
// Deliberately kept here (not on the trigger-arming condition in fnc_IED):
// the engine offers no reliable server-side "in Zeus camera vs on the
// ground" test, and applying this same filter to trigger arming suppressed
// IED spawning for every GM-hosted mission. Skipping a Zeus-assigned GM as a
// bomber victim is an acceptable trade. Jman 2026-05-28 / refined 2026-05-30.
// Only someone the trigger counts: a player, or with AI Units Trigger IEDs on, AI on a player's
// side or one friendly to it. The first in the list could be a civilian or one of the town's own
// men, and the town's one bomber went after them.
private _aiCounts = ADDON getVariable ["aiTriggerable", false];
_victim = ((_this select 1) select {
    private _person = if (vehicle _x != _x) then { driver (vehicle _x) } else { _x };
    // A Zeus counts with the Zeus modules' Solo Test on, so one Zeus can try a bomber alone
    !isNull _person && {(missionNamespace getVariable ["ALiVE_zeusSoloTest", false]) || {isNull (getAssignedCuratorLogic _person)}} &&
    {if (_aiCounts) then { _x call ALiVE_fnc_iedAICounts } else { ((crew _x) findIf {isPlayer _x}) > -1 }} &&
    // never one on the insurgents' side or a friend of it
    {isNil "ALiVE_fnc_iedBomberSpares" || {!(_x call ALiVE_fnc_iedBomberSpares)}}
}) param [0, objNull];

_debug = ADDON getVariable ["debug", false];

if(isnil "_debug") then {_debug = false};

// Create suicide bomber
private ["_grp","_side","_pos","_time","_marker","_class","_btype"];

// a third argument of true: after that one person, not someone from his group (a bomber insurgents sent)
private _exactVictim = _this param [2, false];

if (isNil "_bomber") then {
    _pos = [_location, 0, _size - 10, 3, 0, 0, 0] call BIS_fnc_findSafePos;
    // with no clear spot there it gives the map's centre: the bomber starts at the place itself instead
    if ((_pos distance2D _location) > _size + 100) then { _pos = +_location; };
    _side = _faction call ALiVE_fnc_factionSide;
    _grp = createGroup _side;
    _btype = ADDON getVariable ["Bomber_Type", ""];
    if ( isNil "_btype" || _btype == "") then {
        _class = ([[_faction], 1, ALiVE_MIL_CQB_UNITBLACKLIST, false] call ALiVE_fnc_chooseRandomUnits) select 0;
        if (isNil "_class") then {
            _class = ([[_faction], 1, ALiVE_MIL_CQB_UNITBLACKLIST, true] call ALiVE_fnc_chooseRandomUnits) select 0;
        };
    } else {
        _class = (selectRandom (parseSimpleArray (ADDON getVariable "Bomber_Type")));
    };
    // the group goes too, or each failed call leaves an empty one behind
    if (isNil "_class") exitWith {deleteGroup _grp; ["No bomber class defined."] call ALiVE_fnc_dump};
    _bomber = _grp createUnit [_class, _pos, [], _size, "NONE"];
    // kept on the server from the start: a headless client given him would run neither the handlers
    // nor the chase below, and a move can reset his loadout and lose the vest. ACE's own transfer reads
    // its blacklist, which ALiVE otherwise only copies across every 15 s.
    // set before anything waits: an ORBAT Creator faction's own loadout script runs 0.2 s after he is made (#1103)
    _bomber setVariable ["ALiVE_OverrideLoadout", true, true];
    _bomber setVariable ["ALiVE_ignore_HC", true, true];
    _bomber setVariable ["acex_headless_blacklist", true, true];
    _grp setVariable ["acex_headless_blacklist", true, true];

    // ["SURFACE %1, %2", surfaceIsWater (position _bomber), (position _bomber)] call ALiVE_fnc_dump;
    if (surfaceIsWater (position _bomber)) exitWith { deleteVehicle _bomber; ["Bomber pos was in water, aborting"] call ALiVE_fnc_dump;};
};

if (isNil "_bomber") exitWith {};

// Flag nearby civilians with ALiVE_CivPop_InsurgentContact for the
// amb_civ_population "Pressure" dialog question (read in
// fnc_questionHandler.sqf to drive the "yes, someone's been pressuring
// me" branch). Specific-event slice complementing mil_opcom's
// installation-ambient sweep (commit 047ec753): mil_opcom flags civs
// near INS-controlled installations (ambient presence); this flags
// civs near a discrete bomber event ("a bomber was lurking here just
// before the strike").
//
// 25m sweep matches the typical urban civilian crowd radius. nearEntities
// returns only physical (spawned) Man entities -- virtualised civilians
// aren't present in the world and correctly excluded; they didn't
// witness the bomber.
//
// isNil getVariable check preserves the earliest flag-time semantics
// (no overwrites). public=true so the per-client dialog handler sees
// the flag.
private _civFlagged = 0;
{
    if (
        side _x == civilian
        && {!isPlayer _x}
        && {!(_x getVariable ["ALiVE_CivPop_InsurgentContact", false])}
    ) then {
        _x setVariable ["ALiVE_CivPop_InsurgentContact", true, true];
        _civFlagged = _civFlagged + 1;
    };
} forEach ((getPos _bomber) nearEntities ["CAManBase", 25]);

if (_debug) then {
    ["ALIVE-%1 Suicide Bomber InsurgentContact sweep: %2 civilian(s) flagged within 25m of %3",
        time, _civFlagged, getPos _bomber] call ALiVE_fnc_dump;
};

// Exclude bomber from AdvCiv brain loop so the ambient civilian AI
// does not override the pursuit behaviour set below.
// ALiVE_advciv_blacklist is the established mechanism used by both
// isMissionCritical and isValidCiv - setting it prevents registration.
_bomber setVariable ["ALiVE_advciv_blacklist", true, true];
// Also remove from active units list if already registered before this ran
if (!isNil "ALiVE_advciv_activeUnits") then {
    ALiVE_advciv_activeUnits = ALiVE_advciv_activeUnits - [_bomber];
};

// Add radio, suicide vest and charge. The vest comes from the Bomber_Vest setting (one class or a
// comma separated list, one picked per bomber); left at the default, a loaded mod's own suicide vest
// is used if there is one. Charges strapped to his chest show what he is.
private _vestRaw = ADDON getVariable ["Bomber_Vest", ""];
if (isNil "_vestRaw") then { _vestRaw = "" };
if (local _bomber) then { _bomber addweapon (selectRandom ["ItemRadio","ItemALiVEPhoneOld"]) } else { [_bomber, selectRandom ["ItemRadio","ItemALiVEPhoneOld"]] remoteExecCall ["addWeapon", _bomber] };
[_bomber, _vestRaw, ["DemoCharge_Remote_Mag"]] call ALiVE_fnc_bomberVest;

// Select victim - resolve to an actual infantry unit from the triggering group
// _victim at this point is the first unit from thisList (may be a vehicle)
// Unwrap to the actual person and pick a random squadmate
if (isNil "_victim" || {isNull _victim}) exitWith { deleteVehicle _bomber; };
private _victimUnit = if (vehicle _victim != _victim) then { driver (vehicle _victim) } else { _victim };
_victim = if (_exactVictim) then { _victimUnit } else { selectRandom (units (group _victimUnit)) };
if (isNil "_victim" || {isNull _victim}) exitWith { deleteVehicle _bomber; };

// Add debug marker
if (_debug) then {
    ["ALIVE-%1 Suicide Bomber: created at %2 going after %3", time, _pos, name _victim] call ALiVE_fnc_dump;
};

// Kept on the server, as a headless client given his group would run neither the handler below nor the
// orders the chase gives him.
_bomber setVariable ["ALiVE_ignore_HC", true, true];

// Killed with the vest still on, it goes off three times in ten. Not once he has stripped it to detonate
// (that blast is his own), and not when the blast that killed him was that one.
// Heard on the server even if something else has moved him to another machine
_bomber addMPEventHandler ["MPKilled", {
    params ["_unit"];
    if (!isServer) exitWith {};
    if (_unit getVariable ["ALiVE_bomberArmed", false] || {vest _unit == ""} || {random 1 >= 0.3}) exitWith {};
    _unit setVariable ["ALiVE_bomberArmed", true];
    // the vest is spent, and the charges on it go with it
    { deleteVehicle _x } forEach (_unit getVariable ["ALiVE_bomberCharges", []]);
    if (local _unit) then { removeVest _unit } else { [_unit] remoteExecCall ["removeVest", _unit] };
    private _at = getPosATL _unit;
    private _shell = [["DemoCharge_Remote_Ammo_Scripted","Bomb_03_F","Bomb_04_F"],[8,1,1]] call BIS_fnc_selectRandomWeighted;
    (_shell createVehicle [_at select 0, _at select 1, 0]) setDamage 1;
    ["ALIVE-%1 Suicide Bomber: killed, and his vest went off at %2", time, _at] call ALiVE_fnc_dump;
}];

// a town's own bomber: once he's dead, a save no longer gives the town a new one (case "state" in fnc_IED)
private _town = _this param [3, ""];
if (_town != "") then {
    private _townBombs = ADDON getVariable ["townBombs", []];
    _townBombs pushBack [_town, "LocationFateBomber", [_bomber]];
    ADDON setVariable ["townBombs", _townBombs];
};

[_victim,_bomber, _pos] spawn {

    private["_victim","_bomber","_debug","_marker","_shell","_pos","_time","_timer"];

    _victim = _this select 0;
    _bomber = _this select 1;
    _pos = _this select 2;
    // Close enough to go off: his target, or any other player, within 8 m on the same level. Only his target
    // counted, so a bomber who reached the rest of the group stood beside them and did nothing (#1219)
    private _fnc_close = {
        (!isNil "_victim" && {!isNull _victim} && {_bomber distance _victim < 8})
        || {((allPlayers - entities "HeadlessClient_F") findIf { alive _x && {(_x distance2D _bomber) < 8} && {abs (((getPosASL _x) select 2) - ((getPosASL _bomber) select 2)) < 4} }) >= 0}
    };
    sleep (random 60);

    // Enable combat behaviour so the bomber actively moves
    _bomber setBehaviour "COMBAT";
    _bomber setCombatMode "RED";
    _bomber setUnitPos "MIDDLE";

    // Have bomber go after victim for up to 10 minutes
    _time = time + 600;
    _timer = time;
    // A bomber who stops closing on his target (in COMBAT he can go to ground, or the long path fails) is
    // nudged: after 30 s CARELESS and standing up, after 60 s a short leg 25 m towards the target, after 90 s,
    // with no player within 100 m of him, moved 25 m on towards the target. Any progress starts it over
    private _bestD = 1e9;
    private _stallAt = time;
    private _stallStep = 0;
    waitUntil {

        if (!isNil "_victim" && {!isNull _victim} && {!isNull _bomber} && {alive _bomber}) then {
            private _dNow = _bomber distance _victim;
            if (_dNow < _bestD - 3) then {
                _bestD = _dNow;
                _stallAt = time;
                _stallStep = 0;
            } else {
                if (time - _stallAt > 30) then {
                    _stallAt = time;
                    _stallStep = _stallStep + 1;
                    private _toward = (getPosATL _bomber) getPos [25 min (_dNow - 2), _bomber getDir _victim];
                    switch (_stallStep) do {
                        case 1: {
                            [_bomber, "CARELESS"] remoteExecCall ["setBehaviour", _bomber];
                            [_bomber, "UP"] remoteExecCall ["setUnitPos", _bomber];
                            [_bomber, getPos _victim] remoteExecCall ["doMove", _bomber];
                        };
                        case 2: {
                            [_bomber, _toward] remoteExecCall ["doMove", _bomber];
                        };
                        default {
                            if (((allPlayers - entities "HeadlessClient_F") findIf { (_x distance _bomber) < 100 }) < 0) then {
                                private _to = _toward findEmptyPosition [0, 15, typeOf _bomber];
                                if (_to isEqualTo []) then { _to = _toward };
                                _bomber setPosATL _to;
                            };
                            [_bomber, getPos _victim] remoteExecCall ["doMove", _bomber];
                        };
                    };
                    ["ALIVE-%1 Suicide Bomber: no closer than %2 m for 30 s, nudge %3", time, round _bestD, _stallStep] call ALiVE_fnc_dump;
                    _timer = time;
                };
            };
        };

        if (!isNil "_victim" && {!isNull _victim} && {time - _timer > 15}) then {
            // doMove must execute on the machine where the bomber is local.
            // remoteExec ensures the order reaches the correct locality.
            [_bomber, getpos _victim] remoteExecCall ["doMove", _bomber];
            ["ALIVE-%1 Suicide Bomber: moving to %2", time, getpos _victim] call ALiVE_fnc_dump;
            if (ADDON getVariable ["debug",false]) then {
                _marker = _bomber getVariable ["marker", nil];
                if (isNil "_marker" || {!(_marker in allMapMarkers)}) then {
                    private ["_markers"];
                    _marker = [format ["suic_%1", random 1000], position _bomber , "Icon", [1,1], "TEXT:", "Suicide bomber", "TYPE:", "mil_dot_noShadow", "COLOR:", "ColorRed", "GLOBAL"] call CBA_fnc_createMarker;
                    _bomber setVariable ["marker", _marker];
                } else {
                    _marker setmarkerpos position _bomber;
                };
            } else {
                 _marker = _bomber getVariable ["marker", ""];
                [_marker] call CBA_fnc_deleteEntity;
            };
            _timer = time;
        };

        sleep 1;

        (isNil "_victim") ||
        {isNull _victim} ||
        {!(alive _victim)} ||
        {isNil "_bomber"} ||
        {isNull _bomber} ||
        {!(alive _bomber)} ||
        {call _fnc_close} ||
        {time > _time}
    };

    if ((isNil "_bomber") || {isNull _bomber} || {!(alive _bomber)}) exitWith {};
    if ((isNil "_victim") || {isNull _victim} || {!(alive _victim)}) exitWith {deleteVehicle _bomber;};

    // Blow up bomber
    if ((alive _bomber) && {call _fnc_close}) then {
        [_bomber, "Alive_Beep", 50] call CBA_fnc_globalSay3d;

        // Immediately lock AI and strip the vest so the player cannot
        // confiscate the charge during the detonation countdown.
        // disableAI must happen before sleep.
        _bomber disableAI "ANIM";
        _bomber disableAI "MOVE";
        _bomber disableAI "FSM";
        _bomber setVariable ["ALiVE_bomberArmed", true];
        removeVest _bomber;

        _bomber playMoveNow "AmovPercMstpSsurWnonDnon";
        sleep 5;

        // Detonate regardless - the vest has already been stripped so
        // there is nothing to confiscate. The 10% dud chance is removed:
        // a bomber who reached the target and armed should always detonate.
        // Only ammo classes that actually detonate when spawned static at rest
        // (#890 fix, see fnc_armIED.sqf). The M_Mo_*_AT* mortar rounds spawn
        // inert -- confirmed in-game 2026-05-30 that only R_60mm_HE / Bomb_03_F (R_60mm_HE since swapped for a
        // demo charge set off by setDamage: players saw the rocket fly out of the bomber, #1224)
        // / Bomb_04_F explode on createVehicle.
        _shell = [["DemoCharge_Remote_Ammo_Scripted","Bomb_03_F","Bomb_04_F"],[8,1,1]] call BIS_fnc_selectRandomWeighted;
        (_shell createVehicle [(getpos _bomber) select 0, (getpos _bomber) select 1, 0]) setDamage 1;
        ["ALIVE-%1 Suicide Bomber: DETONATED at %2", time, getpos _bomber] call ALiVE_fnc_dump;
        sleep 0.3;
        // read before the bomber goes: with debug turned on part-way, no marker had been made and _marker was undefined
        _marker = _bomber getVariable ["marker", ""];
        deletevehicle _bomber;

        if (ADDON getVariable ["debug", false] && {_marker != ""}) then {
            ["BANG! Suicide Bomber %1", _bomber] call ALiVE_fnc_dump;
            [_marker] call CBA_fnc_deleteEntity;
        };
    } else {
        sleep 1;
        if (ADDON getVariable ["debug", false]) then {
            ["Ending Suicide Bomber %1 as out of time or dead.", _bomber] call ALiVE_fnc_dump;
            _marker = _bomber getVariable ["marker", ""];
            [_marker] call CBA_fnc_deleteEntity;
        };
        if ((random 100) > 50) then {
            // Dead man switch - bomber timed out or victim died, detonate anyway
            // Only ammo classes that actually detonate when spawned static at rest
        // (#890 fix, see fnc_armIED.sqf). The M_Mo_*_AT* mortar rounds spawn
        // inert -- confirmed in-game 2026-05-30 that only R_60mm_HE / Bomb_03_F (R_60mm_HE since swapped for a
        // demo charge set off by setDamage: players saw the rocket fly out of the bomber, #1224)
        // / Bomb_04_F explode on createVehicle.
        _shell = [["DemoCharge_Remote_Ammo_Scripted","Bomb_03_F","Bomb_04_F"],[8,1,1]] call BIS_fnc_selectRandomWeighted;
            _bomber setVariable ["ALiVE_bomberArmed", true];
            (_shell createVehicle [(getpos _bomber) select 0, (getpos _bomber) select 1,0]) setDamage 1;
            ["ALIVE-%1 Suicide Bomber: dead man switch DETONATED at %2", time, getpos _bomber] call ALiVE_fnc_dump;
            sleep 0.3;
            deletevehicle _bomber;
        } else {
            // Bomb didn't go off - delete the bomber cleanly rather than
            // leaving an armed civilian unit alive in the world indefinitely
            ["ALIVE-%1 Suicide Bomber: dead man switch FAILED, removing bomber at %2", time, getpos _bomber] call ALiVE_fnc_dump;
            deletevehicle _bomber;
        };
    };
};

_bomber
