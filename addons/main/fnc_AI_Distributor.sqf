#include "\x\alive\addons\main\script_component.hpp"
SCRIPT(AI_Distributor);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_AI_Distributor

Description:
Switches AI to available headlessClients

Parameters:
BOOL (true to turn on, false to turn off, default is false)
SCALAR (seconds between distribution cycles, default is 60)

Examples:
(begin example)
[true] spawn ALiVE_fnc_AI_Distributor
[true, 30] spawn ALiVE_fnc_AI_Distributor
[false] spawn ALiVE_fnc_AI_Distributor
(end)

See Also:
-

Author:
Highhead
Jman
Goldwep
---------------------------------------------------------------------------- */

params
[
    ["_mode", false],
    ["_interval", 60]
];

if (!isServer) exitwith {["AI Distributor should ONLY run on the server !"] call ALiVE_fnc_Dump};

GVAR(AI_DISTRIBUTOR_MODE) = _mode;

// Initialize GVAR as correctly //
if (isNil QGVAR(AI_DISTRIBUTOR)) then {
    GVAR(AI_DISTRIBUTOR) = scriptNull;
};

// Handle mode: <false> (disabled) calls //
if (!GVAR(AI_DISTRIBUTOR_MODE) && {isNull GVAR(AI_DISTRIBUTOR)}) exitWith {["AI Distributor not enabled (mode: %1).", GVAR(AI_DISTRIBUTOR_MODE)] call ALiVE_fnc_dump};

// Handle duplicate start calls //
if (GVAR(AI_DISTRIBUTOR_MODE) && {!isNull GVAR(AI_DISTRIBUTOR)}) exitwith {["AI Distributor already running !"] call ALiVE_fnc_dump};

// Handle shutdown call //
if (!GVAR(AI_DISTRIBUTOR_MODE) && {!isNull GVAR(AI_DISTRIBUTOR)}) exitWith {
    ["AI Distributor shutting down (mode: %1).", GVAR(AI_DISTRIBUTOR_MODE)] call ALiVE_fnc_dump;
    terminate GVAR(AI_DISTRIBUTOR);
    waitUntil {scriptDone GVAR(AI_DISTRIBUTOR)};
};

waituntil {time > 0};

// ACE Headless detection //
// ACE now ships its headless transfer as ace_headless (it was acex_headless); both still read
// acex_headless_enabled and acex_headless_blacklist. With ACE's transfer on, ALiVE stands down,
// and instead keeps ACE's blacklist set on what ALiVE itself keeps off headless clients:
// units marked ALiVE_ignore_HC, tank crews (#1354), Combat Support vehicles and the air tasking module's aircraft and
// crews, which ACE would otherwise move.
if (isClass(configFile >> "CfgPatches" >> "acex_headless") || {isClass(configFile >> "CfgPatches" >> "ace_headless")}) then {
    waitUntil {!isNil "acex_headless_enabled"};

    if (acex_headless_enabled) then {
        ["AI Distributor detected ACE Headless enabled, standing down and passing ALiVE's exclusions to it."] call ALiVE_fnc_dump;
        if (isNil QGVAR(ACE_HC_BLACKLIST)) then {
            GVAR(ACE_HC_BLACKLIST) = [] spawn {
                while {true} do {
                    {
                        private _keep = (_x getVariable ["ALiVE_ignore_HC", false]) isEqualTo true
                            || {((vehicle _x) getVariable ["ALiVE_CombatSupport", false]) isEqualTo true}
                            || {(_x getVariable ["ALiVE_mil_ato_crew", false]) isEqualTo true}
                            || {((vehicle _x) getVariable ["ALiVE_mil_ato_tail", ""]) isNotEqualTo ""}
                            || {([vehicle _x, assignedVehicle _x] findIf { alive _x && {_x isKindOf "Tank"} }) > -1};
                        private _ours = _x getVariable ["ALiVE_aceBlacklisted", false];
                        if (_keep && {!(_x getVariable ["acex_headless_blacklist", false])}) then {
                            _x setVariable ["acex_headless_blacklist", true, true];
                            _x setVariable ["ALiVE_aceBlacklisted", true];
                        };
                        // Let go of what ALiVE set once ALiVE no longer keeps it.
                        if (!_keep && {_ours}) then {
                            _x setVariable ["acex_headless_blacklist", nil, true];
                            _x setVariable ["ALiVE_aceBlacklisted", nil];
                        };
                    } forEach allUnits;
                    sleep 15;
                };
            };
        };
        terminate _thisScript;
        waitUntil {scriptDone _thisScript};
    };
};

GVAR(AI_DISTRIBUTOR) = [_interval] spawn {

    params ["_delay"];

    private _HC_index = 0;
    private _debug = false;

    // A group this machine may hand to a headless client: one of its own, with a living man the
    // checks below do not keep here.
    // The air tasking module's aircraft stay on the server with their crews: it orders them
    // from there, and a crew moved to a headless client took the aircraft with it, so every
    // order was refused from then on and the aircraft flew no more sorties
    //
    // A group with tanks stays on the server for good (#1354): on a headless client a tank standing still can be thrown into
    // the air or wrecked within half a minute of the move, with nothing near it that explains it. On the server that didn't
    // happen. It stays for 2 minutes after its last man was in a tank or assigned to one, so a crew that got out for a
    // moment doesn't take its tank along after all. A group the profile system is still making waits too, because its tanks
    // may not be there yet.
    private _fnc_tanks = {
        if ((units _this) findIf { alive _x && {([vehicle _x, assignedVehicle _x] findIf { alive _x && {_x isKindOf "Tank"} }) > -1} } > -1) then {
            _this setVariable ["ALiVE_HC_tankAt", time];
        };
        (_this getVariable ["ALiVE_profileSpawning", -1]) > time || {time - (_this getVariable ["ALiVE_HC_tankAt", -1e9]) < 120}
    };
    private _fnc_eligible = {
        // a group just sent may still read as local for a moment, so it is not sent twice; a new one
        // waits 15 seconds from when it was first seen, so the profile system or CQB have made all its
        // men and set them up before it moves
        (local _this) && {time - (_this getVariable ["ALiVE_HC_sentAt", -1e9]) > 30}
        && {time - (_this getVariable ["ALiVE_HC_seenAt", 1e9]) >= 15} && {!(_this call _fnc_tanks)} && { { (alive _x) && { !((vehicle _x) getVariable ["ALiVE_CombatSupport", false])} && {!(_x getVariable ["ALiVE_ignore_HC", false])}
            && {!(_x getVariable ["ALiVE_mil_ato_crew", false])} && {((vehicle _x) getVariable ["ALiVE_mil_ato_tail", ""]) isEqualTo ""}} count (units _this) > 0}
    };
    private _fnc_note = {
        if (local _this && {isNil {_this getVariable "ALiVE_HC_seenAt"}}) then { _this setVariable ["ALiVE_HC_seenAt", time] };
    };
    // groups no headless client may take (LAMBS), so they do not wake the next pass early
    private _held = [];

    waitUntil {!isNil QMOD(REQUIRE_INITIALISED)};

    ["AI Distributor starting."] call ALiVE_fnc_dump;
    // said once each time it finds no headless client, not at every pass while there is none
    private _idleLogged = false;

    while {GVAR(AI_DISTRIBUTOR_MODE)} do {

        // Create data //
        GVAR(AI_LOCALITIES) = [] call ALiVE_fnc_HashCreate;

        // Detect HCs //
        GVAR(AI_DISTRIBUTOR_HCLIST) = [];

        {
            if ((typeOf _x) == "HeadlessClient_F") then
            {
                GVAR(AI_DISTRIBUTOR_HCLIST) pushBack _x;
            };
        } forEach allPlayers;

        {
            // Abandon loop if no HCs connected //
            if (GVAR(AI_DISTRIBUTOR_HCLIST) isEqualTo []) exitWith {
                if (!_idleLogged) then { _idleLogged = true; ["AI Distributor detected no HCs, idling for %1 seconds.", _delay] call ALiVE_fnc_Dump };
            };
            _idleLogged = false;

            _x call _fnc_note;
            if (_x call _fnc_eligible) then {

                // A vehicle the profile system has just made is kept from harm on the machine that made it until it
                // has settled: damage off and a guard that undoes any part damage. Neither goes with the vehicle when its
                // crew's group moves, so a group moved in that window took the vehicle to the headless client with no
                // protection, and one that came out against a fence was hurt, abandoned and blew up (arismagicgr, #1178).
                // Its group, and any group riding in it or ordered into it, stays here until the settle has run.
                private _g = _x;
                if ((units _g) findIf {
                    private _vs = [vehicle _x, assignedVehicle _x] select { !isNull _x };
                    (_vs findIf { (_x getVariable ["ALiVE_settleUntil", -1]) > time }) > -1
                } > -1) then { continue };

                // Distribute to available HCs //
                private _hcCount = count GVAR(AI_DISTRIBUTOR_HCLIST);
                if (_HC_index > (_hcCount - 1)) then {_HC_index = 0};

                // Integrate: a group LAMBS runs only goes to a headless client that has said it runs LAMBS;
                // on any other it would be left with neither LAMBS nor Soldier Behaviour. The round robin
                // starts at its turn and takes the first headless client the group may go to, so a group is
                // not left on the server because its turn kept falling on one without LAMBS.
                private _group = _x;
                private _HC = objNull;
                for "_i" from 0 to (_hcCount - 1) do {
                    private _try = GVAR(AI_DISTRIBUTOR_HCLIST) select ((_HC_index + _i) mod _hcCount);
                    if (["mayMove", [_group, owner _try]] call ALiVE_fnc_lambs) exitWith {
                        _HC = _try;
                        _HC_index = (_HC_index + _i + 1) mod _hcCount;
                    };
                };
                if (isNull _HC) then { _held pushBackUnique _group; continue };

                // Naked-unit workaround for issue #604. The engine
                // occasionally resets affected units' loadouts to their
                // config default during ownership transfer, visibly
                // stripping 3rd-party faction uniforms / gear back to
                // vanilla. Snapshot each unit's current loadout into a
                // public variable immediately before setGroupOwner; the
                // class event handler registered in main/XEH_postInit.sqf
                // reapplies the snapshot on the receiving machine when
                // the unit becomes local and appears naked. Mirrors the
                // pattern in ACEX's fnc_transferGroups.sqf.
                {
                    _x setVariable ["ALiVE_HC_SavedLoadout", getUnitLoadout _x, true];
                } forEach (units _x);

                // soldier behaviour puts back what it changed while it can still reach the men;
                // the headless client takes the group on again once it arrives
                if (!isNil "ALiVE_fnc_AIBehaviour" && {_x getVariable ["ALiVE_AIB_attached", false]}) then {
                    // in one go: the soldier behaviour tick must not act on the group half way through
                    private _g = _x;
                    isNil { ["release", [_g, "moving to a headless client"]] call ALiVE_fnc_AIBehaviour };
                };
                // Integrate: a LAMBS task the group is on ends here, while the men can still be reached
                private _g = _x;
                isNil { ["release", [_g]] call ALiVE_fnc_lambs };

                _x setGroupOwner (owner _HC);
                _x setVariable ["ALiVE_HC_sentAt", time];

                ["AI Distributor switching group '%1' to HC '%2'.", _x, _HC] call ALiVE_fnc_dump;

                // a short gap between moves spreads the network load; groups that stay are passed without one
                sleep 0.25;
            };

            if (_debug) then {
                [GVAR(AI_LOCALITIES), (groupOwner _x), ([GVAR(AI_LOCALITIES), (groupOwner _x), []] call ALiVE_fnc_HashGet) + [_x]] call ALiVE_fnc_HashSet;
            };

       } foreach allGroups;

        // Debug section //
        if (_debug) then {
            private _t = ["AI DISTRIBUTION", lineBreak];
            {
                private _key = ((GVAR(AI_LOCALITIES) select 1) select _foreachIndex);
                private _valueCount = (count _x);

                _t = _t + [format ["Loc. %1 | Groups: %2", _key, _valueCount], lineBreak];
            } foreach (GVAR(AI_LOCALITIES) select 2);

            [composeText _t] call ALiVE_fnc_DumpMPH;
        };

        // Delete data //
        GVAR(AI_LOCALITIES) = nil;

        // Freshly spawned groups waited for the next pass, up to a minute after it and half a second for
        // every group on the map before their turn, so a busy spawn kept 100 to 180 men on the server for
        // minutes. The wait now ends early, checked every 5 seconds, once a group appears that could go.
        _held = _held select { !isNull _x && {local _x} };
        private _wakeAt = time + _delay;
        waitUntil {
            sleep 5;
            { _x call _fnc_note } forEach allGroups;
            time >= _wakeAt
            || {!GVAR(AI_DISTRIBUTOR_MODE)}
            || {(allPlayers findIf { typeOf _x == "HeadlessClient_F" }) > -1
                && {(allGroups findIf { !(_x in _held) && {_x call _fnc_eligible} }) > -1}}
        };
    };
};
