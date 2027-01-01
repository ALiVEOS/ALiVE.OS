#include "script_component.hpp"

// Advance the shared ALiVE simulation clock only while the game is running.
// On resume, establish a fresh baseline without counting the paused interval.
[{
    private _now = diag_tickTime;

    if (isGamePaused) then {
        ALiVE_isGamePaused = true;
    } else {
        if (!ALiVE_isGamePaused) then {
            ALiVE_simulationTime = ALiVE_simulationTime + (_now - ALiVE_simulationTimeLastUpdate);
        };

        ALiVE_isGamePaused = false;
    };

    ALiVE_simulationTimeLastUpdate = _now;
}, 0, []] call CBA_fnc_addPerFrameHandler;

// List problems the server found (a List that isn't a list, names not in this game): a hint to an
// admin, now and whenever another is found
if (hasInterface && {!isServer}) then {
    "ALiVE_lists_problems" addPublicVariableEventHandler { ["show"] call ALIVE_fnc_lists };
    [] spawn { sleep 10; ["show"] call ALIVE_fnc_lists };
};

// The terrain index was made for another version of the map (ALIVE_fnc_cluster "findNode" on the server): a hint to an
// admin. The buildings are looked up while the modules start, so it's watched for through the first ten minutes
if (hasInterface) then {
    [] spawn {
        sleep 10;
        private _end = time + 600;
        waitUntil { sleep 5; !isNil "ALiVE_indexOutdated" || {time > _end} };
        if (!isNil "ALiVE_indexOutdated" && {call ALIVE_fnc_isServerAdmin}) then {
            hint "This map has been updated since its ALiVE index was made. ALiVE objectives may be missing buildings. The map needs a new index.";
        };
    };
};

// Down player sites (FOBs, hubs, rally points) on this player's map, from the list the server keeps
if (hasInterface) then {
    "ALiVE_siteDown" addPublicVariableEventHandler { ["draw"] call ALiVE_fnc_siteClock };
    if !(isNil "ALiVE_siteDown") then { ["draw"] call ALiVE_fnc_siteClock };
};

// Places that belong to a vehicle on a Vehicle Respawn module (the game's own): where the mission puts it, and where the
// module makes it again. They stay taken while the vehicle is away or destroyed, so no aircraft is given one as its
// stand and no vehicle is parked there. Read once at the start, as a vehicle made again by the module is not synced to
// it. [position, half its length, class]; asked by the two spawn searches and by the Air Commander
if (isServer) then {
    ALiVE_respawnSpots = [];
    {
        {
            private _veh = vehicle _x;
            if (_veh isKindOf "AllVehicles" && {!(_veh isKindOf "CAManBase")}) then {
                private _box = [typeOf _veh] call ALiVE_fnc_getVehicleBoundingBox;
                ALiVE_respawnSpots pushBackUnique [
                    ((_veh getVariable ["BIS_fnc_moduleRespawnVehicle_pos", []]) param [0, getPosATL _veh]) select [0, 2],
                    ((_box param [0, 0]) max (_box param [1, 0])) / 2,
                    typeOf _veh
                ];
            };
        } forEach (synchronizedObjects _x);
    } forEach (allMissionObjects "ModuleRespawnVehicle_F");
    if (ALiVE_respawnSpots isNotEqualTo []) then {
        publicVariable "ALiVE_respawnSpots";
        ["ALiVE - %1 place(s) kept for vehicles on a Vehicle Respawn module: %2", count ALiVE_respawnSpots, ALiVE_respawnSpots] call ALiVE_fnc_dump;
    };
};

//To be enabled when ZEUS is stable
PREPMAIN(ZEUSinit);
[] call ALIVE_fnc_ZEUSinit;

// 3DEN faction-sync validator registration lives in XEH_preInit - postInit
// doesn't fire in pure Eden-editor mode (no scenario = no post-init).

// HC naked-unit workaround (issue #604). When ALIVE_fnc_AI_Distributor
// transfers a group to a headless client via setGroupOwner, the engine
// occasionally resets affected units' loadouts to their config default -
// visibly stripping 3rd-party faction uniforms / gear back to vanilla.
// The server side snapshots each unit's loadout into the public variable
// ALiVE_HC_SavedLoadout before the transfer; this handler reapplies the
// snapshot on the receiving machine when the unit becomes local and
// appears naked (uniform == ""). Falls back to the class config default
// if no snapshot is available. Registered with the JIP flag so it
// attaches to every machine, including headless clients that join
// mid-mission. Mirrors the pattern in ACEX's acex_headless postInit.
// A reset is not always a naked man: a faction built on another one's units (CFP and other ORBAT
// Creator factions are built on CSAT and the like) resets to its base class's uniform, which is not
// empty, so those men kept the base gear (NeisAEL on Discord, three headless clients). A man who
// arrives in his class's config uniform while the snapshot taken just before the move has another
// is reset as well.
["CAManBase", "Local", {
    params ["_unit", "_local"];
    if (!_local) exitWith {};
    private _saved = _unit getVariable ["ALiVE_HC_SavedLoadout", []];
    private _now = uniform _unit;
    private _reset = _now == "" || {
        _saved isNotEqualTo []
        && {_now == getText (configFile >> "CfgVehicles" >> typeOf _unit >> "uniformClass")}
        && {((_saved param [3, []]) param [0, ""]) != _now}
    };
    if (_reset) then {
        _unit setUnitLoadout ([_saved, typeOf _unit] select (_saved isEqualTo []));
    };
    // The reset does not always come before this event: a man who arrives dressed and loses his uniform a moment
    // later was never looked at again, and stayed in his helmet and vest with no uniform (#1274, a custom faction's
    // men on two headless clients). He is looked at again 2 and 8 seconds on, and if the uniform in his snapshot
    // has gone, the snapshot goes back on; a uniform that kit will not take is put on directly, with what it held
    private _want = (_saved param [3, []]) param [0, ""];
    if (_want != "") then {
        {
            [{
                params ["_unit", "_saved", "_want", "_after"];
                if (isNull _unit || {!alive _unit} || {!local _unit} || {uniform _unit != ""}) exitWith {};
                _unit setUnitLoadout _saved;
                private _forced = uniform _unit == "";
                if (_forced) then {
                    _unit forceAddUniform _want;
                    {
                        // items and magazines by class and count; a weapon kept in the uniform is left out
                        if (_x isEqualType [] && {(_x param [0, 0]) isEqualType ""} && {(_x param [1, 0]) isEqualType 0}) then {
                            for "_i" from 1 to (_x select 1) do { _unit addItemToUniform (_x select 0) };
                        };
                    } forEach ((_saved select 3) param [1, []]);
                };
                ["ALiVE headless handover - %1 (%2) had lost its uniform %3 s after the move; %4 put back%5: now wearing %6", _unit, typeOf _unit, _after, _want,
                    ["", " directly"] select _forced, uniform _unit] call ALiVE_fnc_dump;
            }, [_unit, _saved, _want, _x], _x] call CBA_fnc_waitAndExecute;
        } forEach [2, 8];
    };
}, true] call CBA_fnc_addClassEventHandler;

// Integrate: a group LAMBS runs for ALiVE is taken on by the machine it moves to (a headless client).
// The event fires for each man; the attach is done once per group.
["CAManBase", "Local", {
    params ["_unit", "_local"];
    if (!_local || {(group _unit) getVariable ["ALiVE_lambs", []] isEqualTo []}) exitWith {};
    [{ ["attach", [group _this]] call ALiVE_fnc_lambs }, _unit, 2] call CBA_fnc_waitAndExecute;
}, true] call CBA_fnc_addClassEventHandler;

// A man moved to a headless client while he sits in a land vehicle can keep, on that machine, the place he was at when
// he was moved: he rides along with the vehicle, but when he gets out he is standing where the vehicle was then,
// hundreds of metres back. Where he arrives aboard, that place is noted; a man who gets out there (within 20 m) while
// his vehicle is more than 100 m away is set down beside the vehicle, on dry ground. Nobody is put back in a seat,
// players and men in a player's group are left alone, and the watch ends after his first get-out or when he moves on.
["CAManBase", "Local", {
    params ["_unit", "_local"];
    private _eh = _unit getVariable ["ALiVE_HC_getOutEH", -1];
    if (_eh >= 0) then { _unit removeEventHandler ["GetOutMan", _eh] };
    _unit setVariable ["ALiVE_HC_getOutEH", nil];
    _unit setVariable ["ALiVE_HC_arrivedAt", nil];
    if (!_local || {isPlayer _unit} || {isPlayer leader _unit} || {isNull objectParent _unit} || {!(objectParent _unit isKindOf "LandVehicle")}) exitWith {};
    _unit setVariable ["ALiVE_HC_arrivedAt", getPosASL _unit];
    _unit setVariable ["ALiVE_HC_getOutEH", _unit addEventHandler ["GetOutMan", {
        params ["_unit", "", "_vehicle"];
        _unit removeEventHandler [_thisEvent, _thisEventHandler];
        _unit setVariable ["ALiVE_HC_getOutEH", nil];
        {
            [{
                params ["_unit", "_vehicle", "_last"];
                private _at = _unit getVariable ["ALiVE_HC_arrivedAt", []];
                if (_last) then { _unit setVariable ["ALiVE_HC_arrivedAt", nil] };
                if (_at isEqualTo [] || {isNull _vehicle} || {!local _unit} || {!alive _unit} || {!isNull objectParent _unit} || {isPlayer _unit} || {isPlayer leader _unit}
                    || {((getPosASL _unit) distance2D _at) > 20} || {(_unit distance2D _vehicle) < 100}) exitWith {};
                // to one side of the vehicle, clear of a column behind it
                private _spot = (_vehicle getRelPos [7 + random 4, selectRandom [90, 270] + random 40 - 20]) findEmptyPosition [0, 15, typeOf _unit];
                if (_spot isEqualTo [] || {surfaceIsWater _spot}) exitWith {};
                private _far = round (_unit distance2D _vehicle);
                _unit setPos _spot;
                ["ALiVE headless handover - %1 (%2) got out %3 m from its %4, at the spot it had when it was moved: set down beside the vehicle", _unit, typeOf _unit, _far, typeOf _vehicle] call ALiVE_fnc_dump;
            }, [_unit, _vehicle, _x == 3], _x] call CBA_fnc_waitAndExecute;
        } forEach [1, 3];
    }]];
}, true] call CBA_fnc_addClassEventHandler;

// A passenger moved to a headless client while his group sits in its truck is sometimes put out of his seat a moment after
// the move, while everyone else stays aboard. The driver then sets off and can run him over beside it. The man it happens to
// arrives on the headless client sitting in the seat but no longer assigned to the vehicle, so the game orders him out:
// he is given that seat again as he arrives. For 20 s after the move, a passenger who gets out like that anyway, alone, next
// to his own vehicle while it stands still, is put back in a free passenger seat: twice at most. A man ordered out (his group getting out, or OPCOM holding the vehicle for a dismount),
// or anyone no longer assigned to it, a garrison man, a player's group, a captive or a man with no free seat to go to is left alone.
["CAManBase", "Local", {
    params ["_unit", "_local"];
    private _eh = _unit getVariable ["ALiVE_HC_seatEH", -1];
    if (_eh >= 0) then { _unit removeEventHandler ["GetOutMan", _eh] };
    _unit setVariable ["ALiVE_HC_seatEH", nil];
    _unit setVariable ["ALiVE_HC_seatTries", nil];
    _unit setVariable ["ALiVE_HC_seatLost", nil];
    if (!_local || {isServer} || {isPlayer _unit} || {isPlayer leader _unit} || {isNull objectParent _unit} || {!(objectParent _unit isKindOf "LandVehicle")}) exitWith {};
    _unit setVariable ["ALiVE_HC_seatUntil", time + 20];
    private _veh = objectParent _unit;
    // only the odd one out: a group the server has just ordered out arrives with nobody assigned, and is left to get out
    if ((assignedVehicleRole _unit) isEqualTo [] && {(fullCrew [_veh, "cargo", false]) findIf { (_x select 0) == _unit } > -1}
        && {!(_veh getVariable ["ALiVE_OPCOM_dismountHold", false])}
        && {(units group _unit) findIf { _x != _unit && {objectParent _x == _veh} && {assignedVehicle _x == _veh} } > -1}) then {
        _unit setVariable ["ALiVE_HC_seatLost", true];
        _unit assignAsCargoIndex [_veh, _veh getCargoIndex _unit];
        // once it took, a later unassignVehicle of this man counts as an order out again
        if (assignedVehicle _unit == _veh) then { _unit setVariable ["ALiVE_HC_seatLost", nil] };
        [{
            params ["_unit", "_veh"];
            ["ALiVE headless handover - %1 (%2) arrived in passenger seat %3 of its %4 without being assigned to it: assigned again (%5, %6)", _unit, typeOf _unit,
                _veh getCargoIndex _unit, typeOf _veh, ["not assigned", "assigned"] select (assignedVehicle _unit == _veh), ["now outside", "still aboard, " + str currentCommand _unit] select (objectParent _unit == _veh)] call ALiVE_fnc_dump;
        }, [_unit, _veh], 0.5] call CBA_fnc_waitAndExecute;
    };
    _unit setVariable ["ALiVE_HC_seatEH", _unit addEventHandler ["GetOutMan", {
        params ["_unit", "_role", "_vehicle"];
        if (time > (_unit getVariable ["ALiVE_HC_seatUntil", 0]) || {(_unit getVariable ["ALiVE_HC_seatTries", 0]) >= 2}) exitWith {
            _unit removeEventHandler [_thisEvent, _thisEventHandler];
            _unit setVariable ["ALiVE_HC_seatEH", nil];
        };
        // ordered out (every ALiVE get-out, a mission's leaveVehicle or unassignVehicle) he is no longer assigned to it; a man
        // who arrived unassigned may still have nothing assigned
        private _av = assignedVehicle _unit;
        if (toLower _role != "cargo" || {_av != _vehicle && {!(isNull _av && {_unit getVariable ["ALiVE_HC_seatLost", false]})}}) exitWith {};
        [{
            params ["_unit", "_vehicle"];
            private _group = group _unit;
            private _others = (units _group) select { _x != _unit && {alive _x} };
            if (isNull _vehicle || {!alive _vehicle} || {!local _unit} || {!alive _unit} || {!isNull objectParent _unit} || {captive _unit}
                || {isPlayer _unit} || {(units _group) findIf { isPlayer _x } > -1}
                || {_unit getVariable ["ALiVE_garrisonHeld", false]}
                // still assigned to this vehicle as a passenger (or, having arrived unassigned, to nothing): not ordered out, or
                // to the driver's seat, in that second
                || {assignedVehicle _unit != _vehicle && {!(isNull assignedVehicle _unit && {_unit getVariable ["ALiVE_HC_seatLost", false]})}}
                || {!isNull assignedVehicle _unit && {toLower ((assignedVehicleRole _unit) param [0, ""]) != "cargo"}}
                || {_vehicle getVariable ["ALiVE_OPCOM_dismountHold", false]}
                || {(_unit distance _vehicle) > 10} || {speed _vehicle > 3} || {!canMove _vehicle}
                || {_others isEqualTo []} || {_others findIf { objectParent _x != _vehicle } > -1}
                || {(_vehicle emptyPositions "Cargo") < 1} || {locked _vehicle >= 2}) exitWith {};
            _unit setVariable ["ALiVE_HC_seatTries", (_unit getVariable ["ALiVE_HC_seatTries", 0]) + 1];
            _unit assignAsCargo _vehicle;
            _unit moveInCargo _vehicle;
            ["ALiVE headless handover - %1 (%2) was put out of its passenger seat %3 s after the move while the rest stayed aboard: given a free seat again (%4, try %5)", _unit, typeOf _unit,
                round (20 - ((_unit getVariable ["ALiVE_HC_seatUntil", time]) - time)), ["still outside", "aboard"] select (objectParent _unit == _vehicle), _unit getVariable ["ALiVE_HC_seatTries", 0]] call ALiVE_fnc_dump;
        }, [_unit, _vehicle], 1] call CBA_fnc_waitAndExecute;
    }]];
}, true] call CBA_fnc_addClassEventHandler;

// Work out where every airfield's runways, taxiways and parking are, once, on
// the server, and broadcast the result, so that aircraft are not later parked or
// routed across an active runway. Parking in particular is inferred rather than
// declared by the game, and on some terrains it will resolve to nothing, which is
// why each airfield reports what was actually found.
//
// Only worth doing if ALiVE is actually running the mission. Everything that reads
// this comes from an ALiVE module, so on a mission with none placed the survey was
// pure cost, and on a map with several airfields that was seconds of stutter while
// loading for people who were only previewing terrain from the editor.
//
// Waits for the mission to start so terrain objects and any mission-authored
// runway tags exist to be found.
// The isNil guard matters here: this file is picked up live under file
// patching, but the function it calls only exists once the config carrying its
// CfgFunctions entry has been rebuilt. Without the guard, every mission started
// between the source edit and the rebuild throws an undefined variable error.
if (isServer) then {
    [] spawn {
        waitUntil {time > 0};
        if (isNil "ALiVE_fnc_buildAirsideCache") exitWith {
            diag_log "ALiVE airside: buildAirsideCache not compiled yet, airside exclusion inactive (addons/main needs a rebuild)";
        };
        // Modules are placed in the editor, so they exist long before the mission starts
        // running. Reading placement rather than waiting on their own start-up avoids
        // racing them. isKindOf walks the class hierarchy, so this finds any ALiVE module
        // whatever it is, without needing to know their names.
        if (((entities "Module_F") findIf {_x isKindOf "ModuleAliveBase"}) < 0) exitWith {
            diag_log "ALiVE airside: no ALiVE module placed, skipping the airfield survey";
        };
        
        // some external callers build the cache before this code is reached
        // gracefully exit if this has happened
        if (missionNamespace getVariable ["ALiVE_airsideCacheReady", false]) exitWith {};
        if (!isNil "ALiVE_airsideCacheBuilding") exitWith {};
        [] call ALiVE_fnc_buildAirsideCache;
    };
};

// A player who takes a Wallet (ID) from someone a task or a commander is about (ALiVE_fnc_giveTargetPapers),
// from his body or from him as a prisoner, is told who he was
if (hasInterface) then {
    ["CAManBase", "Take", {
        params ["_unit", "_container", "_item"];
        if (_item != "Wallet_ID" || {_unit != player}) exitWith {};
        // the container is his body, his uniform or vest, or the ground by him: the owner is the man there who
        // carries an identity and no longer has his wallet
        private _from = [_container, objectParent _container] + (nearestObjects [_unit, ["CAManBase"], 6]);
        private _i = _from findIf { !isNull _x && {_x != _unit} && {!isNil {_x getVariable "ALiVE_targetIdentity"}} && {!("Wallet_ID" in magazines _x)} };
        if (_i < 0) exitWith {};
        ((_from select _i) getVariable "ALiVE_targetIdentity") params ["_name", "_role", ["_arg", ""]];
        [localize "STR_ALIVE_TARGETID_TITLE", format [localize "STR_ALIVE_TARGETID_TEXT", _name, format [localize _role, _arg]]] call ALIVE_fnc_sendHint;
    }, true, [], true] call CBA_fnc_addClassEventHandler;

    // Check ID: read his wallet where it is, on his body or on him as a prisoner, without taking it
    // (A. Ares on Discord, 5 Nov). A scroll action, and an ACE interaction when ACE is loaded.
    [] spawn {
        waitUntil { sleep 1; !isNull player };
        ALiVE_checkIdAdd = {
            _this addAction [(localize "STR_ALIVE_TARGETID_CHECK") call ALiVE_fnc_actionTitle, { [cursorObject] call ALiVE_fnc_readTargetPapers }, nil, 1.3, false, true, "",
                "[cursorObject, true] call ALiVE_fnc_readTargetPapers", 4];
        };
        player call ALiVE_checkIdAdd;
        player addEventHandler ["Respawn", { params ["_unit"]; _unit call ALiVE_checkIdAdd }];
        if (isClass (configFile >> "CfgPatches" >> "ace_interact_menu")) then {
            waitUntil { sleep 1; !isNil "ace_interact_menu_fnc_createAction" && {!isNull ace_player} };
            private _action = ["ALiVE_CheckID", localize "STR_ALIVE_TARGETID_CHECK", "", { [_target] call ALiVE_fnc_readTargetPapers },
                { [_target, true] call ALiVE_fnc_readTargetPapers }] call ace_interact_menu_fnc_createAction;
            ["CAManBase", 0, ["ACE_MainActions"], _action, true] call ace_interact_menu_fnc_addActionToClass;
        };
    };
};

// Wider task list (Jman, 30 Oct): the map screen's list of tasks and diary pages is 10 grid units wide, so a task name
// such as "Intercept Communications near Kavala" was cut off. While the map is open, the list (and the Players page's
// header row in the same column) is kept 4 units wider and the text pane beside it 4 units further right. Checked twice
// a second, as the game may lay the screen out again when a page is opened. ALiVE > Game > Wider task list turns it off.
if (hasInterface) then {
    addMissionEventHandler ["Map", {
        params ["_open"];
        if (!_open || {!(missionNamespace getVariable ["ALiVE_prefWideTaskList", true])}) exitWith {};
        if (!isNil "ALiVE_wideTaskListLoop" && {!scriptDone ALiVE_wideTaskListLoop}) exitWith {};
        ALiVE_wideTaskListLoop = [] spawn {
            waitUntil { visibleMap || {!isNull findDisplay 12} };
            private _w = ((safezoneW / safezoneH) min 1.2) / 40;
            private _more = 4;
            // [idc, x in grid units from the left of the safe zone or -1 to keep, width in grid units or -1 to keep]
            private _layout = [
                [1022, -1, 10 + _more], [1002, -1, 10 + _more], [117, -1, 8.6 + _more],
                [118, 15 + _more, -1], [119, 15.8 + _more, -1],
                [1023, 17.4 + _more, -1], [1013, 17.4 + _more, -1]
            ];
            while { visibleMap && {missionNamespace getVariable ["ALiVE_prefWideTaskList", true]} } do {
                private _d = findDisplay 12;
                if (!isNull _d) then {
                    {
                        _x params ["_idc", "_gx", "_gw"];
                        private _c = _d displayCtrl _idc;
                        if (!isNull _c) then {
                            private _p = ctrlPosition _c;
                            private _x0 = if (_gx < 0) then { _p select 0 } else { safezoneX + _gx * _w };
                            private _w0 = if (_gw < 0) then { _p select 2 } else { _gw * _w };
                            if (abs ((_p select 0) - _x0) > 0.0005 || {abs ((_p select 2) - _w0) > 0.0005}) then {
                                _c ctrlSetPosition [_x0, _p select 1, _w0, _p select 3];
                                _c ctrlCommit 0;
                            };
                        };
                    } forEach _layout;
                };
                sleep 0.5;
            };
        };
    }];
};

//Automated tests (define in script_mod.hpp)
#ifdef AUTOMATED_TESTS
[AUTOMATED_TESTS] spawn {

        //Wait for game to run
        waituntil {time > 0};

        {
            if !([_x] call ALiVE_fnc_isModuleAvailable) then {
                private _test = execVM format["\x\alive\addons\%1\tests\test.sqf",_x];
                waituntil {scriptdone _test};
            } else {
                ["Automated Tests: %1 already existing! Exiting test...",_x] call ALiVE_fnc_dumpH;
            };
        } foreach _this;
};
#endif
