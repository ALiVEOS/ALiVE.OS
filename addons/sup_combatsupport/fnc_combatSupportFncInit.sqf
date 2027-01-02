//----------------------
//Misc
//----------------------
// A support asset's own respawn time and limit (#1079), set on its CAS, Transport, Artillery or Ground
// Transport module and kept in ALiVE_CS_respawnReg by kind and callsign; the Combat Support module's
// values for an asset that sets none. _kind is "CAS", "TRANS", "ARTY" or "GROUND".
NEO_fnc_respawnTime = {
    params ["_kind", "_callsign", "_default"];
    private _e = (missionNamespace getVariable ["ALiVE_CS_respawnReg", createHashMap]) getOrDefault [_kind + "|" + toUpper _callsign, [-1, -1]];
    [_default, _e select 0] select ((_e select 0) >= 0)
};
// replacements left for it: its own count, or the shared one for its kind (below 0: no limit)
NEO_fnc_respawnLeft = {
    params ["_kind", "_callsign", "_global"];
    private _e = (missionNamespace getVariable ["ALiVE_CS_respawnReg", createHashMap]) getOrDefault [_kind + "|" + toUpper _callsign, [-1, -1]];
    if ((_e select 1) >= 0) then { _e select 1 } else { missionNamespace getVariable [_global, -1] }
};
// takes one replacement; false when none is left. Call unscheduled (inside isNil) so 2 losses close
// together can't both take the last one
NEO_fnc_respawnTake = {
    params ["_kind", "_callsign", "_global"];
    private _reg = missionNamespace getVariable ["ALiVE_CS_respawnReg", createHashMap];
    private _key = _kind + "|" + toUpper _callsign;
    private _e = _reg getOrDefault [_key, [-1, -1]];
    if ((_e select 1) >= 0) exitWith {
        if ((_e select 1) == 0) then { false } else { _reg set [_key, [_e select 0, (_e select 1) - 1]]; true }
    };
    private _left = missionNamespace getVariable [_global, -1];
    if (_left == 0) then { false } else { missionNamespace setVariable [_global, _left - 1]; true }
};
// The tablet's lists of assets (#1346): one per kind ("Trasport" as it has always been spelled, "Cas", "Arty", "Ground")
// and side, sent to everyone as NEO_radio<kind>Array_<side> on NEO_radioLogic. What the server sends comes back to it a
// moment later and overwrites its own newer value: an asset added just then read the older list, and the one added before
// it was gone from the tablet for good. So the server keeps its own copy, never sent, and every change goes through it.
// Reading for a change: a copy of the server's own list, or on another machine the one it was sent
NEO_fnc_csList = {
    params ["_kind", "_side"];
    private _key = format ["NEO_radio%1Array_%2", _kind, _side];
    private _sent = NEO_radioLogic getVariable [_key, []];
    if (!isServer) exitWith { +_sent };
    if (isNil "NEO_csLists") then { NEO_csLists = createHashMap };
    +(NEO_csLists getOrDefault [_key, _sent])
};
// [kind, side, "empty"]; [.., "add", row]; [.., "drop", vehicle, or a battery's group: its leader's
// body can be gone while the battery still has crew]; [.., "guns", [group, its guns now]]
NEO_fnc_csListChange = {
    params ["_kind", "_side", "_what", "_arg"];
    if (!isServer) exitWith { _this remoteExecCall ["NEO_fnc_csListChange", 2] };
    isNil {
        private _list = [_kind, _side] call NEO_fnc_csList;
        switch (_what) do {
            case "empty": { _list = [] };
            case "add": { _list pushBack _arg };
            // a row whose vehicle no longer exists goes too, except a battery's
            case "drop": {
                _list = _list select { _x isEqualType [] && {if (_kind == "Arty") then { !((_x param [1, grpNull]) isEqualTo _arg) } else { !isNull (_x param [0, objNull]) && {!((_x select 0) isEqualTo _arg)} }} };
            };
            case "guns": { { if ((_x select 1) isEqualTo (_arg select 0)) then { _x set [3, +(_arg select 1)] } } forEach _list };
        };
        private _key = format ["NEO_radio%1Array_%2", _kind, _side];
        NEO_csLists set [_key, _list];
        NEO_radioLogic setVariable [_key, +_list, true];
    };
};
// Whether an asset of one side is listed for another: its own side always, a friendly one unless Share With Friendly
// Sides is No
NEO_fnc_csShared = {
    params ["_side", "_other"];
    _side isEqualTo _other || {(NEO_radioLogic getVariable ["combatsupport_sharefriendly", true]) && {(_side getFriend _other) >= 0.6}}
};
// The lost assets waiting for their replacement, on the server: [kind, side, callsign, removed, vehicles, group].
// An asset the mission removed during that wait used to come back all the same: it is marked here, and its respawn ends.
// "start" gives the entry its respawn script keeps, "remove" marks one and clears what is left of it, "done" ends it
NEO_fnc_csWaiting = {
    params ["_what", "_arg"];
    if (isNil "NEO_csWaitList") then { NEO_csWaitList = [] };
    switch (_what) do {
        case "start": { private _e = [_arg select 0, _arg select 1, _arg select 2, false, _arg select 3, _arg select 4]; NEO_csWaitList pushBack _e; _e };
        case "done": { NEO_csWaitList = NEO_csWaitList select { !(_x isEqualRef _arg) }; _arg select 3 };
        case "remove": {
            _arg params ["_kind", "_side", "_callsign"];
            private _i = NEO_csWaitList findIf { (_x select 0) == _kind && {!(_x select 3)} && {(_x select 2) == _callsign} && {[_x select 1, _side] call NEO_fnc_csShared} };
            if (_i < 0) exitWith { false };
            private _e = NEO_csWaitList select _i;
            _e set [3, true];
            // a wreck or hull with a player aboard, or one players took for themselves, stays theirs
            {
                if (!isNull _x && {(crew _x) findIf { isPlayer _x } < 0} && {!(_x getVariable ["ALiVE_CS_takenByPlayers", false])}) then {
                    private _veh = _x;
                    { deleteVehicle _x } forEach (crew _veh);
                    deleteVehicle _veh;
                };
            } forEach (_e select 4);
            private _grp = _e select 5;
            if (!isNull _grp) then {
                { if (!isPlayer _x) then { deleteVehicle _x } } forEach (units _grp);
                _grp call ALiVE_fnc_DeleteGroupRemote;
            };
            true
        };
    };
};
NEO_fnc_smokeColor = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_smokeColor.sqf";
NEO_fnc_messageBroadcast = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_messageBroadcast.sqf";
NEO_fnc_callsignFix = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_callsignFix.sqf";
NEO_fnc_artyUnitAvailableRounds = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_artyUnitAvailableRounds.sqf";
NEO_fnc_artyUnitFiringDistance = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_artyUnitFiringDistance.sqf";
// Whether a battery is a missile launcher with no artillery computer, such as the MK41 VLS (The Horny Latino on
// Discord, 23 Oct): the engine won't aim it at a map position, so it fires its guided missiles at a laser target
// instead. Takes a classname, a gun or a crewman, or a list of them (the first vehicle in it). Kept per class.
// Shared with the AI Commander's artillery, in x_lib.
NEO_fnc_artyIsMissileLauncher = { [_this, "isLauncher"] call ALIVE_fnc_missileArtillery };
// [probe (a gun or class), the battery's guns, its rounds] -> its rounds. For a missile launcher battery: no more rounds
// than the missiles its launchers carry, and the launchers locked against UAV terminals for every player (it's a UAV
// to the game, and one taken over can't be fired by the radio), now, after the player respawns and for anyone joining
// later. Called wherever a battery is built: at the start, on a respawn, and when one is added during the mission.
NEO_fnc_artyLauncherSetup = { [_this, "setup"] call ALIVE_fnc_missileArtillery };
// Keeps ACE's crew-served weapons from taking the rounds out of a battery's gun (#1323). In Assembly Mode ACE leaves
// one round in a mortar, puts the rest on the ground, and after each shot has the crew load any type that lies
// there. The gun then held smoke while the tablet still listed 19 HE, and Confirm answered "no rounds to fire".
// ACE looks at the gun a second after it is made, so a new gun only needs its marks. A gun placed in the editor can
// have been emptied by then: it gets its own weapon and magazines again. Call where the gun is local.
NEO_fnc_artyKeepRounds = {
    params ["_gun"];
    if (getNumber (configOf _gun >> "ace_csw" >> "enabled") != 1) exitWith {};
    private _swapped = _gun getVariable ["ace_csw_proxyHandled_[0]", false];
    // 0 is ACE's own "Assembly Mode off" for one gun; the second mark stops it swapping the gun's weapon
    _gun setVariable ["ace_csw_assemblyMode", 0, true];
    _gun setVariable ["ace_csw_proxyHandled_[0]", true, true];
    if (!_swapped) exitWith {};
    private _turret = configOf _gun >> "Turrets" >> "MainTurret";
    { _gun removeMagazineTurret [_x select 0, [0]] } forEach ((magazinesAllTurrets _gun) select { (_x select 1) isEqualTo [0] });
    { _gun removeWeaponTurret [_x, [0]] } forEach (_gun weaponsTurret [0]);
    { _gun addMagazineTurret [_x, [0]] } forEach getArray (_turret >> "magazines");
    { _gun addWeaponTurret [_x, [0]] } forEach getArray (_turret >> "weapons");
};
NEO_fnc_supportDrawRing = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_supportDrawRing.sqf";
NEO_fnc_supportFocusMap = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_supportFocusMap.sqf";
NEO_fnc_supportSetTargetPos = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_supportSetTargetPos.sqf";
NEO_fnc_radioGridToPos = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_radioGridToPos.sqf";
NEO_fnc_radioPosToGrid = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_radioPosToGrid.sqf";
NEO_fnc_transportGunnerDefend = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_transportGunnerDefend.sqf";
// the driver's seat taken by somebody else's AI (#1408)
NEO_fnc_driverStranger = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_driverStranger.sqf";
NEO_fnc_driverSeatBack = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_driverSeatBack.sqf";
NEO_fnc_pilotAway = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_pilotAway.sqf";
NEO_fnc_pilotSeatWatch = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_pilotSeatWatch.sqf";
// a transport helicopter that takes off again by itself after landing (#1410)
NEO_fnc_transportStayDown = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_transportStayDown.sqf";
NEO_fnc_transportLandingSpot = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_transportLandingSpot.sqf";
NEO_fnc_transportInsertionHold = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_transportInsertionHold.sqf";
NEO_fnc_transportMedevac = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_transportMedevac.sqf";
NEO_fnc_transportParadrop = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_transportParadrop.sqf";
NEO_fnc_transportParadropUnit = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_transportParadropUnit.sqf";
NEO_fnc_radioCreateMarker = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_createMarker.sqf";
NEO_fnc_radioHint = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_radioHint.sqf";
NEO_fnc_radioSupportAdd = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_supportAdd.sqf";
NEO_fnc_radioSupportRemove = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_supportRemove.sqf";
fnc_setGroupID = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_setGroupID.sqf";
fnc_addAction = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_addAction.sqf";
fnc_setFlyInHeight = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_setFlyInHeight.sqf";
fnc_setSpeed = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_setSpeed.sqf";
fnc_setROE = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_setROE.sqf";
fnc_getSitrep = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_getSitrep.sqf";
ALIVE_fnc_RespawnArtyAsset = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_RespawnArtyAsset.sqf";
ALIVE_fnc_RespawnTransportAsset = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_RespawnTransportAsset.sqf";
NEO_fnc_supportOrderMarkers = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_supportOrderMarkers.sqf";
// Route round known enemy for helicopters (A. Ares on Discord, 4 Nov)
NEO_fnc_transportAvoidLegs = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_transportAvoidLegs.sqf";
NEO_fnc_transportAvoidFly = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_transportAvoidFly.sqf";
// Escorts for transport (Eric on Discord, 22 Oct)
NEO_fnc_transportEscortList = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\ui\transport\fn_transportEscortList.sqf";
NEO_fnc_transportEscort = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_transportEscort.sqf";
// Ground transport (#690)
NEO_fnc_groundPanel = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\ui\ground\fn_groundPanel.sqf";
ALIVE_fnc_RespawnGroundAsset = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_RespawnGroundAsset.sqf";
NEO_fnc_groundSpawn = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_groundSpawn.sqf";
NEO_fnc_groundBrain = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_groundBrain.sqf";
NEO_fnc_groundStop = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_groundStop.sqf";
NEO_fnc_groundDrive = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_groundDrive.sqf";
NEO_fnc_groundRoadPatrol = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_groundRoadPatrol.sqf";
NEO_fnc_groundMineCheck = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_groundMineCheck.sqf";

ALIVE_fnc_RespawnCASAsset = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_RespawnCASAsset.sqf";
// A two-seat jet's back seat can own pylons, the S.O.G. F-4C's bombs among them, and the CAS menu and the
// attack only use the pilot's weapons: hand every pylon to the pilot, with the rounds it carries. Planes only:
// an attack helicopter's gunner owns its missile pylons and fires them. So does a gunship's side gunner: the AC-119K's gun
// pods are on pylons, and handed to the pilot they left its gunners nothing to fire (ALiVE_gunshipTypes).
NEO_fnc_casPylonsToPilot = {
    params ["_veh"];
    if !(_veh isKindOf "Plane") exitWith {};
    if (!isNil "ALiVE_gunshipTypes" && {(keys ALiVE_gunshipTypes) findIf { _veh isKindOf _x } > -1}) exitWith {};
    {
        _x params ["_index", "", "_turret", "_magazine", "_rounds"];
        if (_turret isNotEqualTo [-1] && {_magazine != ""}) then {
            _veh setPylonLoadout [_index, _magazine, true, [-1]];
            _veh setAmmoOnPylon [_index, _rounds];
        };
    } forEach getAllPylonsInfo _veh;
};
// A support aircraft's home stand never sits on an airfield's taxi route or at the start of its runway. A CAS plane
// whose stand was on the first taxi leg of Takistan's main field (RSS7's A-10) started up by itself, was put back on
// that stand by the hold above and held there, and the air commander's drone taxiing out stopped 18 m behind it for
// good (19 Nov). The taxi lines are the ones the air commander taxis along (fnc_ATOEffect, "taxiOut"): each airport's
// ilsTaxiIn and ilsTaxiOff from the terrain's config, or the runway found on the ground where the config has none.
// [position] -> [[airport index, [a, b]], ...], the main airport 0 and its secondary airports from 1
NEO_fnc_csTaxiLines = {
    params ["_pos"];
    private _w = configFile >> "CfgWorlds" >> worldName;
    private _fields = [_w];
    private _sec = _w >> "SecondaryAirports";
    for "_i" from 0 to ((count _sec) - 1) do { _fields pushBack (_sec select _i) };
    private _lines = [];
    {
        private _field = _x;
        private _id = _forEachIndex;
        {
            private _pts = getArray (_field >> _x);
            for "_i" from 0 to ((count _pts) - 4) step 2 do {
                _lines pushBack [_id, [[_pts select _i, _pts select (_i + 1), 0], [_pts select (_i + 2), _pts select (_i + 3), 0]]];
            };
        } forEach ["ilsTaxiIn", "ilsTaxiOff"];
    } forEach _fields;
    if (_lines isEqualTo [] && {!isNil "ALiVE_fnc_getRunwayCentreline"}) then {
        private _cl = [_pos, 1500] call ALiVE_fnc_getRunwayCentreline;
        if (count _cl > 1) then {
            _lines pushBack [0, [[(_cl select 0) select 0, (_cl select 0) select 1, 0], [(_cl select 1) select 0, (_cl select 1) select 1, 0]]];
        };
    };
    _lines
};
// Each airport's runway, from its ilsPosition and ilsDirection: it starts 100 m short of the threshold and runs along
// the take-off heading as far as that airport's taxi points reach, plus 100 m (800 m at least, 4 km at most).
// [] -> [[airport index, [a, b]], ...]
NEO_fnc_csRunwayLines = {
    private _w = configFile >> "CfgWorlds" >> worldName;
    private _fields = [_w];
    private _sec = _w >> "SecondaryAirports";
    for "_i" from 0 to ((count _sec) - 1) do { _fields pushBack (_sec select _i) };
    private _lines = [];
    {
        private _id = _forEachIndex;
        private _ils = getArray (_x >> "ilsPosition");
        private _dirV = getArray (_x >> "ilsDirection");
        if (count _ils >= 2 && {count _dirV >= 3} && {(_ils select 0) != 0 || {(_ils select 1) != 0}}) then {
            private _a = [_ils select 0, _ils select 1, 0];
            // ilsDirection points back out along the approach, so the take-off run is the other way
            private _u = vectorNormalized [-(_dirV select 0), -(_dirV select 2), 0];
            private _far = 0;
            private _field = _x;
            {
                private _pts = getArray (_field >> _x);
                for "_i" from 0 to ((count _pts) - 2) step 2 do {
                    _far = _far max (([_pts select _i, _pts select (_i + 1), 0] vectorDiff _a) vectorDotProduct _u);
                };
            } forEach ["ilsTaxiIn", "ilsTaxiOff"];
            private _len = ((_far + 100) max 800) min 4000;
            _lines pushBack [_id, [_a vectorDiff (_u vectorMultiply 100), _a vectorAdd (_u vectorMultiply _len)]];
        };
    } forEach _fields;
    _lines
};
// [point, a, b] -> metres from the point to the line from a to b, on the ground
NEO_fnc_csDistToLine = {
    params ["_p", "_a", "_b"];
    private _q = [_p select 0, _p select 1, 0];
    private _ab = _b vectorDiff _a;
    private _l2 = _ab vectorDotProduct _ab;
    if (_l2 < 1) exitWith { _q distance2D _a };
    private _t = ((((_q vectorDiff _a) vectorDotProduct _ab) / _l2) max 0) min 1;
    (_a vectorAdd (_ab vectorMultiply _t)) distance2D _q
};
// [lines, point, reach] -> [airport index, metres] of the nearest line closer than the reach, or [] when it is clear
NEO_fnc_csOnTaxiLine = {
    params ["_lines", "_p", "_reach"];
    private _hit = [];
    private _best = _reach;
    {
        _x params ["_id", "_ab"];
        private _d = [_p, _ab select 0, _ab select 1] call NEO_fnc_csDistToLine;
        if (_d < _best) then { _best = _d; _hit = [_id, round _d] };
    } forEach _lines;
    _hit
};
// [lines, point] -> the nearest point to it on any of the lines, or [] when there are none
NEO_fnc_csNearestOnLines = {
    params ["_lines", "_p"];
    private _q = [_p select 0, _p select 1, 0];
    private _best = 1e9;
    private _at = [];
    {
        (_x select 1) params ["_a", "_b"];
        private _ab = _b vectorDiff _a;
        private _l2 = _ab vectorDotProduct _ab;
        private _t = if (_l2 < 1) then { 0 } else { ((((_q vectorDiff _a) vectorDotProduct _ab) / _l2) max 0) min 1 };
        private _c = _a vectorAdd (_ab vectorMultiply _t);
        private _d = _c distance2D _q;
        if (_d < _best) then { _best = _d; _at = _c };
    } forEach _lines;
    _at
};
// [vehicle, stand, callsign] -> the stand to use: the one given when it is clear, else the nearest spot off every taxi
// line within 180 m that is flat open ground, away from other support stands, the air commander's stands and anything
// standing there. A stand on a deck or roof, or with no taxi line near it, is left as it is. Each stand chosen is kept
// in NEO_csStands by callsign, so 2 support aircraft never stand on the same spot. A stand that is moved also needs a
// clear way from it to the nearest taxi line, and the aircraft faces down that way: the heading set in the mission is
// for the spot it was placed on, and on RSS7 an A-10 moved 141 m to a spot by the hangars faced a hangar wall and could
// not taxi out (19 Nov). That heading is left on the aircraft as NEO_csStandDir for the caller to use.
// A stand under a roof (a hangar or a helicopter stall) is left as it is: the mission maker put the aircraft there, and
// the search could only move it out into the open. A helicopter lifts straight off, so it only moves when it stands on
// the runway itself, never for a taxi line or the strip beside the runway. No new spot is on a road: aircraft moved out of their stalls were parked on the access roads.
NEO_fnc_csClearStand = {
    params ["_veh", "_stand", ["_callsign", ""]];
    _veh setVariable ["NEO_csStandDir", nil];
    if (!(_stand isEqualType []) || {count _stand < 2}) exitWith { _stand };
    if (count _stand > 2 && {(_stand select 2) >= 1.5}) exitWith { _stand };
    // a roof straight above the stand, up to 25 m
    private _base = AGLToASL [_stand select 0, _stand select 1, 1];
    private _roofed = (lineIntersectsSurfaces [_base, _base vectorAdd [0, 0, 25], _veh, objNull, true, 4, "GEOM", "NONE"]) findIf {
        ((_x select [2, 2]) findIf { !isNull _x && {_x isKindOf "Building"} }) >= 0
    };
    // or inside a revetment's walls: most have no roof, so the ray goes up between the walls and finds nothing. Khe
    // Sanh's aircraft revetments sit 42-55 m from the runway centreline, inside the strip kept clear for planes (21 Nov).
    if (_roofed < 0) then {
        _roofed = ((nearestObjects [_stand, [], 40, true]) + (nearestTerrainObjects [_stand, [], 40, false, true])) findIf {
            ((toLower (typeOf _x + ((getModelInfo _x) select 0))) find "revet") >= 0 && {
                (boundingBoxReal [_x, "Geometry"]) params ["_lo", "_hi"];
                private _m = _x worldToModel [_stand select 0, _stand select 1, 0];
                (_m select 0) > ((_lo select 0) - 2) && {(_m select 0) < ((_hi select 0) + 2)}
                    && {(_m select 1) > ((_lo select 1) - 2)} && {(_m select 1) < ((_hi select 1) + 2)}
            }
        };
    };
    private _heli = _veh isKindOf "Helicopter";
    private _halfOf = {
        (boundingBoxReal _this) params ["_lo", "_hi"];
        ((abs ((_hi select 0) - (_lo select 0))) max (abs ((_hi select 1) - (_lo select 1)))) / 2
    };
    private _half = _veh call _halfOf;
    // room either side of a taxi line for the aircraft that use it to pass, wingtip to wingtip
    private _reach = _half + 20;
    private _lines = if (_heli) then { [] } else { [_stand] call NEO_fnc_csTaxiLines };
    private _taken = missionNamespace getVariable ["NEO_csStands", []];
    _taken = _taken select { !((_x select 2) isEqualTo toUpper _callsign) };
    private _fnc_record = {
        _taken pushBack [_this, _half, toUpper _callsign];
        missionNamespace setVariable ["NEO_csStands", _taken];
        _this
    };
    // and room either side of a runway: the strip kept clear for aircraft taking off and landing, 75 m from the
    // centreline. RSS7's A-10, moved off the taxi route, stood 81 m from Takistan's main runway centreline (19 Nov).
    private _runways = [] call NEO_fnc_csRunwayLines;
    // a helicopter is only in the way standing on the runway itself: Khe Sanh's helicopter revetments sit 48-55 m from
    // the centreline, and every helicopter there was moved out of them (20 Nov)
    private _rwReach = if (_heli) then { _half + 10 } else { _half + 75 };
    private _on = [_lines, _stand, _reach] call NEO_fnc_csOnTaxiLine;
    private _onRw = [_runways, _stand, _rwReach] call NEO_fnc_csOnTaxiLine;
    // and ground steeper than 10 degrees, which the clear spots below are kept under: an aircraft made there slides off.
    // A Blackfoot on Quickstart's 18 degree CAS stand slid 46 m downhill and was destroyed (6 Dec)
    private _tilt = acos ((((surfaceNormal _stand) select 2) max -1) min 1);
    if (_on isEqualTo [] && {_onRw isEqualTo []} && {_tilt <= 10}) exitWith { +_stand call _fnc_record };
    if (_roofed >= 0) exitWith {
        ["COMBAT SUPPORT - %1 (%2): its stand at %3 is under a roof or in a revetment, so it stays there", _callsign, typeOf _veh, mapGridPosition _stand] call ALiVE_fnc_dump;
        +_stand call _fnc_record
    };
    private _why = if (_on isEqualTo [] && {_onRw isEqualTo []}) then { format ["on a slope of %1 degrees", round _tilt] } else { if (_on isEqualTo []) then {
        format ["%1 m from the runway centreline of airport %2", _onRw select 1, _onRw select 0]
    } else {
        format ["%1 m from a taxi route of airport %2", _on select 1, _on select 0]
    } };

    // the air commander's stands, from its ledger, when it has placed them by now
    private _ato = [];
    if (!isNil "ALIVE_ATOGlobalRegistry") then {
        private _mods = [ALIVE_ATOGlobalRegistry, "getModules"] call ALIVE_fnc_ATOGlobalRegistry;
        if (!isNil "_mods" && {[_mods] call ALIVE_fnc_isHash}) then {
            {
                private _k = _x getVariable ["ALiVE_mil_ato_kernel", []];
                if ([_k] call ALIVE_fnc_isHash) then {
                    private _ledger = [_k, "ledger", []] call ALIVE_fnc_hashGet;
                    if ([_ledger] call ALIVE_fnc_isHash) then {
                        private _proj = [_ledger, "projection"] call ALIVE_fnc_ATOLedger;
                        if (_proj isEqualType []) then {
                            { private _h = _x param [3, []]; if (_h isEqualType [] && {count _h >= 2} && {(_h distance2D [0, 0]) > 1}) then { _ato pushBack _h } } forEach _proj;
                        };
                    };
                };
            } forEach (_mods select 2);
        };
    };
    private _blockers = ["BUILDING", "HOUSE", "TREE", "SMALL TREE", "WALL", "FENCE", "ROCK", "ROCKS", "BUNKER", "FORTRESS", "FUELSTATION", "TRANSMITTER", "POWER LINES", "CHURCH", "CHAPEL", "LIGHTHOUSE", "VIEW-TOWER"];
    // the way out leads to the nearest taxi line, or the runway at a field with none
    private _wayLines = if (_lines isEqualTo []) then { _runways } else { _lines };
    private _needWay = true;
    // anything standing within reach of a spot, by its own size: the type list missed SOG's sandbag walls and other large
    // pieces, and a 10 m trench wall whose centre was 11 m off a moved OV-10 had its edge 6 m from it (Khe Sanh, 21 Nov).
    // The size is the geometry's, so flat tarmac pieces, cables and litter on the ground, and markers with no geometry, pass.
    private _fnc_blocked = {
        params ["_p", "_r"];
        private _objs = (nearestObjects [_p, [], _r + 15, true]) + (nearestTerrainObjects [_p, [], _r + 15, false, true]);
        (_objs findIf {
            !(_x isEqualTo _veh) && {!(_x isKindOf "Man")} && {
                (boundingBoxReal [_x, "Geometry"]) params ["_lo", "_hi"];
                private _wide = ((_hi select 0) - (_lo select 0)) max ((_hi select 1) - (_lo select 1));
                ((_hi select 2) - (_lo select 2)) >= 0.5 && {_wide >= 1} && {(_x distance2D _p) < (_r + _wide / 2 + 2)}
            }
        }) >= 0
    };
    private _fnc_clear = {
        params ["_p"];
        if (surfaceIsWater _p) exitWith { false };
        // a road: by its type, since on some maps the airfield's own tarmac is laid as road pieces too
        if (((_p nearRoads (_half max 6)) findIf { ((getRoadInfo _x) select 0) in ["ROAD", "MAIN ROAD", "TRACK"] }) >= 0) exitWith { false };
        if (((surfaceNormal _p) select 2) < 0.985) exitWith { false };
        if !(([_lines, _p, _reach] call NEO_fnc_csOnTaxiLine) isEqualTo []) exitWith { false };
        if !(([_runways, _p, _rwReach] call NEO_fnc_csOnTaxiLine) isEqualTo []) exitWith { false };
        if ((_taken findIf { ((_x select 0) distance2D _p) < (_half + (_x select 1) + 5) }) >= 0) exitWith { false };
        if ((_ato findIf { (_x distance2D _p) < (_half + 20) }) >= 0) exitWith { false };
        if ((vehicles findIf { (_x isKindOf "Air" || {_x isKindOf "LandVehicle"}) && {!(_x isEqualTo _veh)} && {((getPosATL _x) select 2) < 5} && {(_x distance2D _p) < (_half + (_x call _halfOf) + 3)} }) >= 0) exitWith { false };
        if !((nearestTerrainObjects [_p, _blockers, _half, false, true]) isEqualTo []) exitWith { false };
        private _wayOk = true;
        if !((nearestObjects [_p, ["House", "Wall"], _half]) isEqualTo []) exitWith { false };
        if ([_p, _half] call _fnc_blocked) exitWith { false };
        // a clear way out: nothing built or grown across the strip a wingspan wide from the nose to the taxi line
        if (_needWay) then {
            private _q = [_wayLines, _p] call NEO_fnc_csNearestOnLines;
            if (_q isEqualTo []) exitWith {};
            private _len = _p distance2D _q;
            private _h = _p getDir _q;
            private _d = _half;
            while { _d < _len && {_wayOk} } do {
                private _s = _p getPos [_d, _h];
                if (!((nearestTerrainObjects [_s, _blockers, _half, false, true]) isEqualTo [])
                    || {!((nearestObjects [_s, ["House", "Wall"], _half]) isEqualTo [])}
                    || {[_s, _half] call _fnc_blocked}) then { _wayOk = false };
                _d = _d + 8;
            };
        };
        _wayOk
    };
    private _spot = [];
    // first a spot with a clear way out, then any clear spot
    {
        _needWay = _x;
        private _r = 15;
        while { _spot isEqualTo [] && {_r <= 180} } do {
            private _n = 8 max (ceil ((2 * pi * _r) / 15));
            for "_i" from 0 to (_n - 1) do {
                private _p = _stand getPos [_r, (360 / _n) * _i];
                _p set [2, 0];
                if ([_p] call _fnc_clear) exitWith { _spot = _p };
            };
            _r = _r + 15;
        };
        if (_spot isNotEqualTo []) exitWith {};
    } forEach ([[true, false], [false]] select _heli);
    if (_spot isEqualTo []) exitWith {
        ["COMBAT SUPPORT - %1 (%2): its stand at %3 is %4, and no clear spot was found within 180 m, so it stays there%5",
            _callsign, typeOf _veh, mapGridPosition _stand, _why, ["", " and may be in the way of other aircraft"] select (_on isNotEqualTo [] || {_onRw isNotEqualTo []})] call ALiVE_fnc_dump;
        +_stand call _fnc_record
    };
    private _q = [_wayLines, _spot] call NEO_fnc_csNearestOnLines;
    // a helicopter keeps its heading: it needs no way out
    private _hdg = if (_heli || {_q isEqualTo []}) then { getDir _veh } else { _spot getDir _q };
    _veh setVariable ["NEO_csStandDir", _hdg];
    private _inWay = _on isNotEqualTo [] || {_onRw isNotEqualTo []};
    ["COMBAT SUPPORT - %1 (%2): its stand at %3 was %4, %10, so its stand is now %5 m away at %6 (%7), facing %8%9",
        _callsign, typeOf _veh, format ["%1 (%2)", mapGridPosition _stand, [round (_stand select 0), round (_stand select 1)]], _why, round (_spot distance2D _stand), mapGridPosition _spot, [round (_spot select 0), round (_spot select 1)],
        round _hdg, if (_heli || {_q isEqualTo []}) then { "" } else { if (_needWay) then { " towards the taxi route" } else { " towards the taxi route (no spot nearby had a clear way to it)" } },
        ["where an aircraft would slide off", "where it would be in the way of other aircraft"] select _inWay] call ALiVE_fnc_dump;
    _spot call _fnc_record
};
// [vehicle, stand, direction] puts an aircraft standing on the ground somewhere else onto its stand: after a load it
// stands where it was saved, and that can be on the taxi route too
NEO_fnc_csToStand = {
    params ["_veh", "_stand", "_dir"];
    if (!alive _veh || {((getPosATL _veh) select 2) > 2} || {(_veh distance2D _stand) <= 3}) exitWith {};
    if (((crew _veh) findIf { isPlayer _x }) >= 0) exitWith {};
    _veh allowDamage false;
    _veh setVelocity [0, 0, 0];
    private _fnc_put = {
        // moved first and turned after, as the hold does: turned first, a crewed RHS A-10 ignored the move and
        // stayed where it was (19 Nov)
        _veh setPosATL [_stand select 0, _stand select 1, 0];
        _veh setDir _dir;
        // lined up with the ground, not forced level: a stand may slope up to 10 degrees, and a level Blackfoot put
        // there had one end in the ground and was thrown 150 m into the air each time it was put on it (6 Dec)
        _veh setVectorUp (surfaceNormal _stand);
        _veh setVelocity [0, 0, 0];
    };
    call _fnc_put;
    // In its first seconds a freshly crewed aircraft can be set back where it stood, once, after a move: RSS7's
    // A-10 was back on its old spot 2 s after each early move, and every later move held. Watched for 30 s and put
    // back on its stand while it is untasked, on the ground and has no player aboard.
    [_veh, _stand, _dir, _fnc_put] spawn {
        params ["_veh", "_stand", "_dir", "_fnc_put"];
        private _said = false;
        private _until = time + 30;
        while { time < _until && {alive _veh} } do {
            sleep 0.5;
            private _off = _veh distance2D _stand;
            if (_off > 3 && {((getPosATL _veh) select 2) < 2} && {((crew _veh) findIf { isPlayer _x }) < 0}
                && {(_veh getVariable ["NEO_radioCurrentTask", []]) isEqualTo []}) then {
                call _fnc_put;
                if (!_said) then {
                    _said = true;
                    ["COMBAT SUPPORT - %1 was set back %2 m from its stand just after it was moved there, so it was put on it again", typeOf _veh, round _off] call ALiVE_fnc_dump;
                };
            };
        };
        _veh allowDamage true;
    };
};
// A gunship flown home by its AI is put on its stand, not landed (NEO_fnc_casRearmService asks for it).
// Is a player at the controls, in either pilot's seat?
NEO_fnc_casFlownByPlayer = {
    params ["_veh"];
    private _players = allPlayers - entities "HeadlessClient_F";
    (driver _veh) in _players || {(currentPilot _veh) in _players}
};

// Has a plane on its way home been given something else to do? An order still waiting for its FSM counts too.
NEO_fnc_casOrderedAway = {
    params ["_veh"];
    [_veh getVariable ["NEO_radioCasNewTask", []], _veh getVariable ["NEO_radioCurrentTask", []]] findIf { !((_x param [0, "RTB"]) in ["", "RTB"]) } > -1
};

// The gunship settings of an aircraft whose side guns have been tested (ALiVE_gunshipTypes: fourth value true, or a fifth
// value for fixed guns), or [] for every other aircraft.
NEO_fnc_casSideGuns = {
    params ["_veh"];
    private _set = if (isNil "ALiVE_fnc_gunshipStation") then { [] } else { [_veh] call ALiVE_fnc_gunshipStation };
    [[], _set] select ((_set param [3, false]) isEqualTo true || {(_set param [4, 0]) > 0})
};
// The gunship settings of an aircraft that is put on its stand from the air (fourth value true or "home"), or [].
NEO_fnc_casGunshipHome = {
    params ["_veh"];
    private _set = if (isNil "ALiVE_fnc_gunshipStation") then { [] } else { [_veh] call ALiVE_fnc_gunshipStation };
    [[], _set] select ((_set param [3, false]) in [true, "home"])
};

// How far everything else has to be from the middle of its spot: half its own size and 15 m, 25 m at least (an AC-130U is
// 40 m across the wings).
NEO_fnc_casStandReach = {
    params ["_veh"];
    (boundingBoxReal _veh) params ["_a", "_b"];
    25 max (15 + (((_b select 0) - (_a select 0)) max ((_b select 1) - (_a select 1))) / 2)
};

// Is there room for it at this spot: no vehicle, wreck, static weapon or man within that distance, its own crew aside?
NEO_fnc_casStandFree = {
    params ["_veh", "_p"];
    private _reach = [_veh] call NEO_fnc_casStandReach;
    ((nearestObjects [_p, ["Air", "LandVehicle", "Ship", "StaticWeapon", "Wreck_base", "Wreck_base_F"], _reach, true]) - [_veh]) isEqualTo []
        && {((_p nearEntities [["CAManBase"], _reach]) - (crew _veh)) isEqualTo []}
};

// A plane held on its stand with an empty tank gets back what was in it, wherever the plane is local.
NEO_fnc_casFuelBack = {
    params ["_veh"];
    private _kept = _veh getVariable ["NEO_casHeldFuel", -1];
    if (_kept < 0) exitWith {};
    _veh setVariable ["NEO_casHeldFuel", nil, true];
    if (local _veh) then {
        _veh setFuel _kept;
        _veh allowCrewInImmobile false;
    } else {
        [_veh, _kept] remoteExec ["setFuel", _veh];
        [_veh, false] remoteExec ["allowCrewInImmobile", _veh];
    };
};

// The move itself. Run on every machine: each one keeps the aircraft and the men aboard that are its own from being hurt
// until it is over, and the one the aircraft is local to moves it. Whoever took the controls meanwhile keeps them.
// An aircraft put down out of flight is thrown about by the ground for some seconds: an AC-130U left to itself there sank
// 12 m into it and blew up at its next take-off. So it is held as the air commander holds its own (fnc_ATOSurface): engine
// off, tank empty, no drift, no spin and nothing upward, until it has stood still for three seconds. The empty tank is the
// hold every parked CAS plane is on (NEO_fnc_casHoldWhenParked), and the next task gives the fuel back.
// The answer is left on the aircraft: ALiVE_gunshipPlaced = [_id, is it down on the spot].
NEO_fnc_casGunshipPlace = {
    params ["_veh", "_spot", "_id", ["_dir", -1]];
    if (isNull _veh || {!alive _veh}) exitWith {};
    private _mine = ([_veh] + crew _veh) select { local _x && {isDamageAllowed _x} };
    { _x allowDamage false } forEach _mine;
    if (_mine isNotEqualTo []) then {
        [_veh, _id, _mine] spawn {
            params ["_veh", "_id", "_mine"];
            private _by = time + 75;
            waitUntil { sleep 0.5; isNull _veh || {((_veh getVariable ["ALiVE_gunshipPlaced", []]) param [0, -1]) isEqualTo _id} || {time > _by} };
            { if (!isNull _x) then { if (local _x) then { _x allowDamage true } else { [_x, true] remoteExec ["allowDamage", _x] } } } forEach _mine;
        };
    };
    if (!local _veh) exitWith {};
    [_veh, _spot, _id, _dir] spawn {
        params ["_veh", "_spot", "_id", "_dir"];
        sleep 1;
        private _ok = false;
        // a new order may have come in since this was asked for: then it is not moved, its waypoints, height and pilot are the
        // new order's, and the answer below ends the no-damage hold at once
        if (alive _veh && {!([_veh] call NEO_fnc_casOrderedAway)} && {!([_veh] call NEO_fnc_casFlownByPlayer)} && {[_veh, _spot] call NEO_fnc_casStandFree}) then {
            private _pilot = driver _veh;
            private _grp = group _pilot;
            if (!isNull _pilot) then {
                _pilot action ["LandGear", _veh];
                for "_i" from (count waypoints _grp - 1) to 0 step -1 do { deleteWaypoint [_grp, _i] };
                doStop _pilot;
            };
            private _up = surfaceNormal _spot;
            private _fnc_seat = {
                _veh setVelocity [0, 0, 0];
                _veh setAngularVelocity [0, 0, 0];
                // level before it is moved: moved in a 61 degree bank, one had a wing in the ground and sank through it
                _veh setDir ([getDir _veh, _dir] select (_dir >= 0)); // the way it was parked, from where it knows its way to the runway
                _veh setVectorUp [0, 0, 1];
                _veh setPosATL _spot;
                _veh setVectorUp _up;
                _veh setVelocity [0, 0, 0];
                _veh setAngularVelocity [0, 0, 0];
            };
            private _fnc_hold = {
                if (fuel _veh > 0) then {
                    _veh setVariable ["NEO_casHeldFuel", (_veh getVariable ["NEO_casHeldFuel", 0]) max (fuel _veh), true];
                    _veh setFuel 0;
                };
                _veh engineOn false;
            };
            _veh allowCrewInImmobile true;
            call _fnc_hold;
            call _fnc_seat;

            private _began = time;
            private _by = time + 60;
            private _still = time;
            private _at = getPosASL _veh;
            private _seats = 0;
            private _sunk = 0;
            while { alive _veh && {local _veh} && {!_ok} && {time < _by} && {!([_veh] call NEO_fnc_casFlownByPlayer)} } do {
                sleep 0.1;
                call _fnc_hold;
                private _now = getPosASL _veh;
                // sinking into the ground: back on its spot at once, not once it has come to rest down there
                if (((getPosATL _veh) select 2) < -2 && {_seats < 5}) then { _seats = _seats + 1; _sunk = _sunk + 1; call _fnc_seat; _now = getPosASL _veh; _at = _now; _still = time };
                if ((_now vectorDistance _at) > 0.15) then {
                    // still moving: it may only fall
                    _at = _now;
                    _still = time;
                    _veh setVelocity [0, 0, ((velocity _veh) select 2) min 0];
                    _veh setAngularVelocity [0, 0, 0];
                } else {
                    if (time - _still > 3) then {
                        private _z = (getPosATL _veh) select 2;
                        if ((_veh distance2D _spot) < 5 && {_z > -1.5} && {_z < 3.5} && {((vectorUp _veh) vectorDotProduct _up) > 0.9}) then {
                            _ok = true;
                        } else {
                            // at rest somewhere wrong: put back from rest, a few times at most
                            if (_seats >= 5) then { _by = 0 } else { _seats = _seats + 1; call _fnc_seat; _at = getPosASL _veh; _still = time };
                        };
                    };
                };
            };
            // tasked again meanwhile, or a player has the controls: it needs its fuel now
            private _task = (_veh getVariable ["NEO_radioCurrentTask", []]) param [0, "RTB"];
            if (_task != "RTB" || {[_veh] call NEO_fnc_casFlownByPlayer}) then { [_veh] call NEO_fnc_casFuelBack };
            if (!isNil "ALiVE_sup_combatsupport_debug" && {ALiVE_sup_combatsupport_debug}) then { ["CAS-GUNSHIP: %1 on the ground %2 s after it was put down, still %3, %4 m off, %5 m up, set down again %6 times, %7 of them from under the ground", typeOf _veh, round (time - _began), _ok, round (_veh distance2D _spot), ((getPosATL _veh) select 2) toFixed 1, _seats, _sunk] call ALiVE_fnc_dump };
        };
        _veh setVariable ["ALiVE_gunshipPlaced", [_id, _ok], true];
    };
};

// A CAS plane parked where the game's own AI treats it as lined up for take-off (the start of a runway, facing down it)
// starts up and takes off by itself before it has been given anything to do: two F-100Ds parked at the start of the
// Khe Sanh SF strip were airborne 15 s into the mission, and side by side they met on the runway. Combat Support had not
// tasked them, so it showed them waiting at home and offered no RTB. This watches a plane while it has no task: the
// moment it starts its engine or rolls on the ground, it is put back on its stand and held there with an empty tank, the
// one thing that keeps a crewed jet still (the air commander holds its parked jets the same way). What was in the tank is
// kept on the plane (NEO_casHeldFuel) and the next task gives it back (cas.fsm, state "_"); the crew stays aboard.
NEO_fnc_casHoldWhenParked = {
    params ["_veh", "_callsign", "_dir"];
    if (!(_veh isKindOf "Plane")) exitWith {};
    if (unitIsUAV _veh) exitWith { [_veh] call NEO_fnc_casDroneLeft };
    private _said = false;
    while { alive _veh } do {
        sleep 1;
        // a gunship with a player at the controls is that player's: its fuel back, and it is not held
        private _gunship = ([_veh] call NEO_fnc_casGunshipHome) isNotEqualTo [];
        if (_gunship && {[_veh] call NEO_fnc_casFlownByPlayer}) then { [_veh] call NEO_fnc_casFuelBack; _veh setVariable ["NEO_casPutDownAt", nil]; continue };
        if ((_veh getVariable ["NEO_radioCurrentTask", []]) isEqualTo []) then {
            private _kept = _veh getVariable ["NEO_casHeldFuel", -1];
            if (_kept >= 0) then {
                // refuelled while held (a resupply truck): keep the larger figure and empty it again
                if (fuel _veh > 0) then {
                    _veh setVariable ["NEO_casHeldFuel", _kept max (fuel _veh), true];
                    _veh setFuel 0;
                };
            } else {
                if (isTouchingGround _veh && {((getPos _veh) select 2) < 2} && {isEngineOn _veh || {(abs speed _veh) > 2}}) then {
                    _veh setVariable ["NEO_casHeldFuel", fuel _veh, true];
                    _veh allowCrewInImmobile true;
                    _veh setFuel 0;
                    _veh engineOn false;
                    _veh setVelocity [0, 0, 0];
                    private _stand = _veh getVariable ["ALIVE_CombatSupport_Base", []];
                    if (_stand isEqualType [] && {count _stand >= 2} && {(_veh distance2D _stand) > 3}
                        // a gunship is never put where something else stands
                        && {!_gunship || {[_veh, _stand] call NEO_fnc_casStandFree}}) then {
                        _veh allowDamage false;
                        _veh setPosATL [_stand select 0, _stand select 1, 0];
                        _veh setDir _dir;
                        _veh setVectorUp [0, 0, 1];
                        _veh setVelocity [0, 0, 0];
                        [_veh] spawn { sleep 3; (_this select 0) allowDamage true; };
                    };
                    if (!_said) then {
                        _said = true;
                        ["COMBAT SUPPORT - %1 (%2) started up by itself where it is parked, most likely at the start of a runway, where the game treats it as lined up for take-off. It is held on its stand until it is given a task. Parking it away from the start of the runway avoids this.",
                            _callsign, typeOf _veh] call ALiVE_fnc_dump;
                    };
                };
            };
        };
    };
};

// Holds a parked drone with an empty tank, as the jets are: what it had is kept (NEO_casHeldFuel), and it gets that back with
// its next task (cas.fsm, state "_"), when a player takes it, or when it is sent off with a waypoint.
// Called on the server, for a drone that is local to it and not held yet.
NEO_fnc_casHoldDrone = {
    params ["_veh"];
    _veh setVariable ["NEO_casHeldFuel", fuel _veh, true];
    _veh allowCrewInImmobile true;
    _veh setFuel 0;
    [_veh] spawn {
        params ["_veh"];
        private _was = (waypoints group _veh) apply { waypointPosition _x };
        private _empty = fuel _veh == 0;
        while { alive _veh && {(_veh getVariable ["NEO_casHeldFuel", -1]) >= 0} } do {
            isNil {
                private _kept = _veh getVariable ["NEO_casHeldFuel", -1];
                if (_kept < 0) exitWith {};
                if (!isNull ((UAVControl _veh) param [0, objNull])) exitWith {
                    [_veh] call NEO_fnc_casFuelBack;
                    // the drone passes to the player's machine about now, so the order can go astray: asked again
                    // for 10 s while the tank is still empty
                    [_veh, _kept] spawn {
                        params ["_veh", "_kept"];
                        for "_i" from 1 to 20 do {
                            sleep 0.5;
                            if (alive _veh && {_kept > 0.02} && {fuel _veh < 0.01} && {(_veh getVariable ["NEO_casHeldFuel", -1]) < 0}) then {
                                [_veh, _kept] remoteExec ["setFuel", _veh];
                            };
                        };
                    };
                };
                // a player can also send it off with a waypoint from the terminal, without taking the controls
                if (((waypoints group _veh) apply { waypointPosition _x }) findIf { _x distance2D _veh > 50 && {!(_x in _was)} } > -1) exitWith { [_veh] call NEO_fnc_casFuelBack };
                // Refuelled while held: what a fuel truck pumps in bit by bit is added to what it had, a tank
                // filled in one go counts as that figure if it is the larger. Then it is emptied again.
                if (local _veh && {fuel _veh > 0}) then {
                    private _in = fuel _veh;
                    if (_empty) then { _veh setVariable ["NEO_casHeldFuel", [(_kept + _in) min 1, _kept max _in] select (_in > 0.1), true] };
                    _veh setFuel 0;
                };
                _empty = fuel _veh == 0;
            };
            sleep 0.25;
        };
    };
};

// A parked drone a player took from its stand and left on the ground: its AI rolled off with it (25 Dec). Once nobody flies it,
// it is stopped where it is. If its AI starts it again, it is held there. One left in the air, one with a task and one the
// player gave a waypoint are not touched.
NEO_fnc_casDroneLeft = {
    params ["_veh"];
    private _had = false;    // a player has had it
    private _free = 0;       // checks in a row without a player
    private _stops = 0;
    while { alive _veh } do {
        sleep 0.5;
        if (!isNull ((UAVControl _veh) param [0, objNull])) then { _had = true; _free = 0; _stops = 0; continue };
        if (!_had) then { continue };
        _free = _free + 1;
        // let go of for a second, and with its landing over (NEO_fnc_casRearmService does the rest until then)
        if (_free < 2 || {_veh getVariable ["NEO_casRearmCycleActive", false] && {!(_veh getVariable ["ALIVE_cas_parked", false])}}) then { continue };
        if ((_veh getVariable ["NEO_radioCurrentTask", []]) isNotEqualTo [] || {!isNil { _veh getVariable "NEO_radioCasNewTask" }} || {((getPos _veh) select 2) > 10}) then { _had = false; continue };
        if ((_veh getVariable ["NEO_casHeldFuel", -1]) >= 0 || {!isTouchingGround _veh} || {(abs speed _veh) > 120} || {!isEngineOn _veh && {(abs speed _veh) < 2}}) then { continue };
        // waypoint 0 is Combat Support's own, at its stand or where it was parked. Any later one still to come is the player's
        private _grp = group _veh;
        private _stand = _veh getVariable ["ALIVE_CombatSupport_Base", getPosATL _veh];
        if ((waypoints _grp) findIf { (_x select 1) >= currentWaypoint _grp && {(_x select 1) > 0 || {(waypointPosition _x) distance2D _veh > 50 && {(waypointPosition _x) distance2D _stand > 50}}} } > -1) then { continue };
        // in one go, so that no player can take it and no task can come between the check and the orders
        isNil {
            if (!isNull ((UAVControl _veh) param [0, objNull])) exitWith {};
            if ((_veh getVariable ["NEO_radioCurrentTask", []]) isNotEqualTo [] || {!isNil { _veh getVariable "NEO_radioCasNewTask" }} || {(_veh getVariable ["NEO_casHeldFuel", -1]) >= 0}) exitWith {};
            // still the player's machine's: these orders only work where its AI is
            if (!local _veh) exitWith { if (isServer) then { _grp setGroupOwner 2 } };
            // still rolling with its engine off: no restart, so not counted
            if (isEngineOn _veh) then { _stops = _stops + 1 };
            if (_stops > 2) then { [_veh] call NEO_fnc_casHoldDrone };
            if (waypoints _grp isNotEqualTo []) then { [_grp, 0] setWaypointPosition [getPosATL _veh, 0] };
            doStop (driver _veh);
            _veh engineOn false;
        };
    };
};

// The runway nearest to a plane, the world's main airfield or one of its secondary ones: [its config, how far it is].
// A position off the map, or the [0,0] of a terrain without a runway, is none.
NEO_fnc_casNearestRunway = {
    params ["_veh"];
    private _cfg = configFile >> "CfgWorlds" >> worldName;
    private _best = configNull;
    private _bestD = 1e10;
    {
        private _p = getArray (_x >> "ilsPosition");
        _p params [["_px", 0], ["_py", 0]];
        if (_px isEqualType 0 && {_py isEqualType 0} && {_px > 0} && {_py > 0} && {_px < worldSize} && {_py < worldSize} && {count getArray (_x >> "ilsDirection") >= 3}) then {
            private _d = _veh distance2D [_px, _py];
            if (_d < _bestD) then { _bestD = _d; _best = _x };
        };
    } forEach ([_cfg] + configProperties [_cfg >> "SecondaryAirports", "isClass _x", true]);
    [_best, _bestD]
};

// A CAS plane tasked while on the ground taxis out by itself, but only from a spot the game's AI can join the
// airfield's take-off route from: one parked in a row on an apron (RSS7's A-10 between two other airframes) sat with its
// engine running and never moved. Watched from the task: no 40 m of movement in 75 s, or not airborne in 4 min, and it is
// put at the start of the nearest runway lined up for take-off. With anything on the take-off roll (a vehicle, a wreck)
// it is put in the air over the far end of the runway instead, and with no runway within 3 km, in the air over where it
// stands. Either way it then carries on with its task (Jman, 17 Nov:
// "If it cannot taxi then teleport it").
NEO_fnc_casTakeoffWatch = {
    params ["_veh", "_callsign"];
    // A drone gets the watch too: one tasked behind a parked plane had no way out at all (19 Nov). One a player is
    // flying from a UAV terminal is left to that player. The server sees that through UAVControl only: isUAVConnected
    // stays false there for a remote player's terminal, and a terminal merely connected shows nothing at all.
    private _flown = { unitIsUAV _veh && {!isNull ((UAVControl _veh) param [0, objNull])} };
    if (!(_veh isKindOf "Plane") || {call _flown} || {_veh getVariable ["NEO_casTakeoffWatch", false]}) exitWith {};
    _veh setVariable ["NEO_casTakeoffWatch", true];
    private _from = getPosATL _veh;
    private _task = _veh getVariable ["NEO_radioCurrentTask", []];
    private _t0 = time;
    private _same = { (_veh getVariable ["NEO_radioCurrentTask", []]) isEqualTo _task };
    private _up = { ((getPosATL _veh) select 2) > 10 && {!isTouchingGround _veh} };
    // A gunship put on its stand out of flight counts as just landed: left to itself it drove the whole way off the runway
    // before it went to take off, four minutes or more. Stood where that way ends, which is where the way out begins, it takes
    // off like any other. Asked for the first 20 s, and only with nobody near enough to see it moved and that place clear.
    private _headBy = -1;
    private _fnc_head = {
        if (_headBy < 0) then { _headBy = time + 20 };
        if (time > _headBy || {(_task param [0, "RTB"]) in ["", "RTB"]}) exitWith { _veh setVariable ["NEO_casPutDownAt", nil] };
        if (!local _veh || {!isTouchingGround _veh} || {(_veh getVariable ["NEO_casHeldFuel", -1]) >= 0} || {[_veh] call NEO_fnc_casFlownByPlayer}) exitWith {};
        ([_veh] call NEO_fnc_casNearestRunway) params ["_best", "_bestD"];
        private _way = if (isNull _best) then { [] } else { getArray (_best >> "ilsTaxiOff") };
        private _n = count _way;
        if (_bestD > 3000 || {_n < 4}) exitWith {};
        private _end = [_way select (_n - 2), _way select (_n - 1), 0];
        if ((allPlayers - entities "HeadlessClient_F") findIf { (_x distance2D _veh) < 400 || {(_x distance2D _end) < 400} } > -1) exitWith {};
        if !([_veh, _end] call NEO_fnc_casStandFree) exitWith {};
        _veh setVariable ["NEO_casPutDownAt", nil];
        _veh allowDamage false;
        _veh setVelocity [0, 0, 0];
        _veh setDir ([_way select (_n - 4), _way select (_n - 3), 0] getDir _end);
        _veh setPosATL _end;
        _veh setVectorUp (surfaceNormal _end);
        _veh setVelocity [0, 0, 0];
        _veh engineOn true;
        [_veh] spawn { sleep 5; (_this select 0) allowDamage true };
        _from = _end;
        _t0 = time;
        if (!isNil "ALiVE_sup_combatsupport_debug" && {ALiVE_sup_combatsupport_debug}) then { ["CAS-GUNSHIP: %1 stood at the start of the way out to the runway, at %2", _callsign, mapGridPosition _end] call ALiVE_fnc_dump };
    };
    waitUntil {
        sleep 2;
        // two seconds after it was put down: by then the hold has given it back its fuel, and its own no-damage time is over
        if (alive _veh && {call _same} && {time > (_veh getVariable ["NEO_casPutDownAt", 1e10]) + 2}) then { call _fnc_head };
        !alive _veh || {call _up} || {!(call _same)} || {call _flown}
            || {(time - _t0) > 75 && {(_veh distance2D _from) < 40}} || {(time - _t0) > 240}
    };
    _veh setVariable ["NEO_casTakeoffWatch", nil];
    if (!alive _veh || {call _up} || {!(call _same)} || {call _flown} || {_task isEqualTo []} || {(_task param [0, ""]) == "RTB"}) exitWith {};

    // the nearest runway: the world's main airfield or one of its secondary ones
    ([_veh] call NEO_fnc_casNearestRunway) params ["_best", "_bestD"];
    if (isNull _best || {_bestD > 3000}) exitWith {
        // no runway to put it on: it starts in the air over where it stands, facing the way it stood, 300 m above the highest
        // ground of the first 3 km, and 150 m higher for each aircraft already there (its neighbour, tasked at the same time)
        private _hdg = getDir _veh;
        private _at = getPosASL _veh;
        private _waited = round (time - _t0);
        // in one step, and by height: a neighbour lifted in the same frame can still read as touching the ground
        isNil {
            private _top = 0;
            for "_m" from 0 to 3000 step 100 do { _top = _top max (getTerrainHeightASL (_at getPos [_m, _hdg])) };
            private _alt = _top + 300;
            private _others = ((_at nearEntities ["Air", 3000]) - [_veh]) select { ((getPosATL _x) select 2) > 50 };
            while { _others findIf { abs (((getPosASL _x) select 2) - _alt) < 100 } > -1 } do { _alt = _alt + 150 };
            private _speed = ((getNumber (configFile >> "CfgVehicles" >> typeOf _veh >> "maxSpeed")) / 3.6 * 0.5) max 70;
            _veh allowDamage false;
            _veh setVelocity [0, 0, 0];
            _veh setDir _hdg;
            _veh setPosASL [_at select 0, _at select 1, _alt];
            _veh engineOn true;
            _veh setVelocityModelSpace [0, _speed, 0];
        };
        ["COMBAT SUPPORT - %1 (%2) has not taken off %3 s after its task and there is no runway within 3 km, so it was put in the air over its stand at %4",
            _callsign, typeOf _veh, _waited, mapGridPosition _at] call ALiVE_fnc_dump;
        [_veh] spawn { sleep 5; (_this select 0) allowDamage true };
    };
    private _ils = getArray (_best >> "ilsPosition");
    private _dirV = getArray (_best >> "ilsDirection");
    // ilsDirection points back out along the approach, so the take-off run is the other way
    private _hdg = (-(_dirV select 0)) atan2 (-(_dirV select 2));
    private _start = [_ils select 0, _ils select 1, 0];

    // the take-off roll, 800 m from the threshold: anything on it, a wreck included, and the ground start is no good
    private _blocker = objNull;
    for "_m" from 0 to 800 step 40 do {
        private _pt = _start getPos [_m, _hdg];
        private _near = (nearestObjects [_pt, ["Air", "LandVehicle", "Ship", "Wreck_base", "Wreck_base_F"], 25]) - [_veh];
        if (count _near > 0) exitWith { _blocker = _near select 0 };
    };

    private _moved = round (_veh distance2D _from);
    private _waited = round (time - _t0);
    _veh allowDamage false;
    _veh setVelocity [0, 0, 0];
    if (isNull _blocker) then {
        _veh setDir _hdg;
        _veh setPosATL _start;
        _veh setVectorUp (surfaceNormal _start);
        _veh setVelocity [0, 0, 0];
        _veh engineOn true;
        ["COMBAT SUPPORT - %1 (%2) did not get airborne (%3 s, %4 m moved), so it was put at the start of the runway at %5, lined up for take-off",
            _callsign, typeOf _veh, _waited, _moved, mapGridPosition _start] call ALiVE_fnc_dump;
    } else {
        private _air = _start getPos [2000, _hdg];
        _air set [2, 300];
        private _speed = ((getNumber (configFile >> "CfgVehicles" >> typeOf _veh >> "maxSpeed")) / 3.6 * 0.5) max 70;
        _veh setDir _hdg;
        _veh setPosATL _air;
        _veh engineOn true;
        _veh setVelocityModelSpace [0, _speed, 0];
        ["COMBAT SUPPORT - %1 (%2) did not get airborne (%3 s, %4 m moved) and the runway's take-off roll is blocked by %5 at %6, so it was put in the air over the far end of the runway",
            _callsign, typeOf _veh, _waited, _moved, typeOf _blocker, mapGridPosition _blocker] call ALiVE_fnc_dump;
    };
    [_veh] spawn { sleep 5; (_this select 0) allowDamage true };
};

//----------------------
//UI
//----------------------
NEO_fnc_radioOnLoad = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\ui\fn_radioOnLoad.sqf";
NEO_fnc_radioOnUnload = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\ui\fn_radioOnUnload.sqf";
NEO_fnc_radioLbSelChanged = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\ui\fn_radioLbSelChanged.sqf";
NEO_fnc_radioMapEvent = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\ui\fn_radioMapEvent.sqf";
NEO_fnc_radioGridSetButton = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\ui\fn_radioGridSetButton.sqf";
NEO_fnc_radioRefreshUi = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\ui\fn_radioRefreshUi.sqf";
NEO_fnc_mapRestoreView = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\ui\fn_mapRestoreView.sqf";
NEO_fnc_mapControlSwap = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\ui\fn_mapControlSwap.sqf";
NEO_fnc_radioSetTerrainMode = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\ui\fn_radioSetTerrainMode.sqf";

//Transport
NEO_fnc_transportUnitLbSelChanged = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\ui\transport\fn_transportUnitLbSelChanged.sqf";
NEO_fnc_transportTaskLbSelChanged = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\ui\transport\fn_transportTaskLbSelChanged.sqf";
NEO_fnc_transportConfirmButton = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\ui\transport\fn_transportConfirmButton.sqf";
NEO_fnc_transportConfirmButtonEnable = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\ui\transport\fn_transportConfirmButtonEnable.sqf";
NEO_fnc_transportBaseButton = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\ui\transport\fn_transportBaseButton.sqf";
NEO_fnc_transportSmokeFoundButton = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\ui\transport\fn_transportSmokeFoundButton.sqf";
NEO_fnc_transportSmokeNotFoundButton = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\ui\transport\fn_transportSmokeNotFoundButton.sqf";
NEO_fnc_radioTransportOnComboCurSelChanged = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\ui\transport\fn_transportOnComboCurSelChanged.sqf";

//CAS
NEO_fnc_casUnitLbSelChanged = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\ui\cas\fn_casUnitLbSelChanged.sqf";
NEO_fnc_casTaskLbSelChanged = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\ui\cas\fn_casTaskLbSelChanged.sqf";
NEO_fnc_casConfirmButton = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\ui\cas\fn_casConfirmButton.sqf";
NEO_fnc_casBaseButton = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\ui\cas\fn_casBaseButton.sqf";
NEO_fnc_casConfirmButtonEnable = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\ui\cas\fn_casConfirmButtonEnable.sqf";
NEO_fnc_pickCasTarget = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_pickCasTarget.sqf";
NEO_fnc_casScriptedAttack = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_casScriptedAttack.sqf";
NEO_fnc_casRearmService = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_casRearmService.sqf";
NEO_fnc_disableOtherWeapons = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_disableOtherWeapons.sqf";
NEO_fnc_reenableWeapons = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_reenableWeapons.sqf";
NEO_fnc_casWeaponFamily = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_casWeaponFamily.sqf";
NEO_fnc_casUsableWeapons = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_casUsableWeapons.sqf";
NEO_fnc_casNextWeapon = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_casNextWeapon.sqf";
NEO_fnc_casWeaponAmmo = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_casWeaponAmmo.sqf";
NEO_fnc_casPrepareWeapons = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_casPrepareWeapons.sqf";

//ARTY
NEO_fnc_artyUnitLbSelChanged = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\ui\arty\fn_artyUnitLbSelChanged.sqf";
NEO_fnc_artyConfirmButtonEnable = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\ui\arty\fn_artyConfirmButtonEnable.sqf";
NEO_fnc_artyConfirmButton = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\ui\arty\fn_artyConfirmButton.sqf";
NEO_fnc_artyMoveButtons = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\ui\arty\fn_artyMoveButtons.sqf";
NEO_fnc_artyBaseButton = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\ui\arty\fn_artyBaseButton.sqf";
NEO_fnc_artyOrdLbSelChanged = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\ui\arty\fn_artyOrdLbSelChanged.sqf";
NEO_fnc_artyDispersionOnSliderPosChanged = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\ui\arty\fn_artyDispersionOnSliderPosChanged.sqf";
NEO_fnc_artyRateDelayOnSliderPosChanged = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\ui\arty\fn_artyRateDelayOnSliderPosChanged.sqf";
NEO_fnc_artyRateOfFireLbOnSelChanged = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\ui\arty\fn_artyRateOfFireLbOnSelChanged.sqf";
// Commander's guns (F509): the AI Commander's batteries on the tablet's Artillery list
NEO_fnc_artyCmdrBoard = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_artyCmdrBoard.sqf";
NEO_fnc_artyCmdrUnitSelected = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\ui\arty\fn_artyCmdrUnitSelected.sqf";
NEO_fnc_artyCmdrConfirm = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\ui\arty\fn_artyCmdrConfirm.sqf";
ALIVE_fnc_ExecuteMission = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_ExecuteMission.sqf";
ALIVE_fnc_GetMagazineType = compile preprocessFileLineNumbers "x\alive\addons\sup_combatsupport\scripts\NEO_radio\functions\misc\fn_GetMagazineType.sqf";
