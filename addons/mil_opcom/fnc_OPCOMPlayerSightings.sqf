#include "\x\alive\addons\mil_opcom\script_component.hpp"
SCRIPT(OPCOMPlayerSightings);

/* ----------------------------------------------------------------------------
Function: ALiVE_fnc_OPCOMPlayerSightings

Description:
Players' Sightings: what players' groups know of enemy units reaches the AI commanders of their own and friendly
sides, as a group of its own would report it. One player per player group sends (the leader, or the player with the
lowest player UID when the leader isn't a player), every 12 s, only what changed. A group led by AI is local to the
server, which reads that group's knowledge itself. The server keeps the newest sighting of each enemy profile, and
each commander's scan adds those under 90 s old (fnc_OPCOM, scanFriendliesForNearEnemies).

Parameters:
String - "server" starts the server side once; "client" runs the sending loop on a player's machine

Examples:
(begin example)
["server"] call ALiVE_fnc_OPCOMPlayerSightings;
(end)

Author:
Jman
---------------------------------------------------------------------------- */

params [["_mode", "client", [""]]];
private _result = [];

switch (_mode) do {

    // [rows] for one group: [netId, x, y, secondsAgo] of each enemy unit within 2 km it knows of, x and y rounded to
    // 10 m; _last remembers what was sent, so a row goes again only when new, moved more than 50 m or 60 s old
    case "rows": {
        _this params ["", "_grp", "_last"];
        private _leader = leader _grp;
        private _sides = [west, east, resistance] select { (side _grp) getFriend _x < 0.6 };
        private _rows = [];
        {
            if (count _rows >= 60) exitWith {};
            private _k = _grp knowsAbout _x;
            if (_k >= 1.5 && {alive _x} && {side group _x in _sides}) then {
                private _tk = _leader targetKnowledge _x;
                private _p = _tk select 6;
                // last seen is unset (0 or less) for what the group was told of rather than saw: it counts from when
                // this machine first found it known, once, and ages from there, so an old contact can't stay fresh
                private _id = netId _x;
                private _seenAt = _tk select 2;
                if (_seenAt > 0) then { _last deleteAt (_id + "#told") } else { _seenAt = _last getOrDefaultCall [_id + "#told", { time }, true] };
                private _ago = round ((time - _seenAt) max 0);
                if (_ago <= 120) then {
                    private _xy = [10 * round ((_p select 0) / 10), 10 * round ((_p select 1) / 10)];
                    private _prev = _last get _id;
                    if (isNil "_prev" || {(_prev select 0) distance2D _xy > 50} || {time - (_prev select 1) >= 60}) then {
                        _last set [_id, [_xy, time]];
                        _rows pushBack [_id, _xy select 0, _xy select 1, _ago];
                    };
                };
            };
        } forEach (allUnits select { _x distance2D _leader <= 2000 });
        _result = _rows;
    };

    case "client": {
        if (!hasInterface) exitWith {};
        [] spawn {
            waitUntil { sleep 1; !isNull player };
            // each machine's 12 s timer starts at its own point, so reports don't all arrive together
            sleep (random 12);
            private _last = createHashMap;
            private _sent = 0;
            ALiVE_OPCOM_spotLoop = "running";
            while { true } do {
                private _grp = group player;
                private _leader = leader _grp;
                private _sender = if (isPlayer _leader) then { _leader } else {
                    private _pl = (units _grp) select { isPlayer _x };
                    _pl = [_pl, [], { getPlayerUID _x }, "ASCEND"] call BIS_fnc_sortBy;
                    _pl param [0, objNull]
                };
                // a group led by AI is the server's to read
                if (_sender isEqualTo player && {isPlayer _leader} && {alive player}) then {
                    private _rows = ["rows", _grp, _last] call ALiVE_fnc_OPCOMPlayerSightings;
                    if (_rows isNotEqualTo []) then {
                        // a player hosting the game is the server: publicVariableServer doesn't reach its own handler
                        if (isServer) then { [player, _rows] call ALiVE_OPCOM_fnc_spotMerge } else {
                            ALiVE_OPCOM_spotPV = [player, _rows];
                            publicVariableServer "ALiVE_OPCOM_spotPV";
                        };
                        _sent = _sent + 1;
                        if (_sent <= 3) then { ["ALiVE OPCOM player sightings: sent %1 row(s)", count _rows] call ALiVE_fnc_dump };
                    };
                } else { _last = createHashMap };
                sleep 12;
            };
        };
    };

    case "server": {
        if (!isServer || {!isNil "ALiVE_OPCOM_playerSightings"}) exitWith {};
        // profileID: [position, time, reporter group, reporter side as text]
        ALiVE_OPCOM_playerSightings = createHashMap;
        ALiVE_OPCOM_spotCounts = [0, 0, 0, 0];   // reports in, rows in, rows kept, rows skipped as just accepted

        ALiVE_OPCOM_fnc_spotMerge = {
            params ["_reporter", "_rows"];
            private _grp = group _reporter;
            private _sideText = [side _grp] call ALiVE_fnc_sideToSideText;
            private _from = getPosATL _reporter;
            ALiVE_OPCOM_spotCounts set [0, (ALiVE_OPCOM_spotCounts select 0) + 1];
            {
                if (_forEachIndex >= 60) exitWith {};
                ALiVE_OPCOM_spotCounts set [1, (ALiVE_OPCOM_spotCounts select 1) + 1];
                _x params [["_id", ""], ["_x0", 0], ["_y0", 0], ["_ago", 0]];
                private _unit = objectFromNetId _id;
                private _pid = _unit getVariable ["profileID", ""];
                if (_pid isEqualTo "") then { _pid = (vehicle _unit) getVariable ["profileID", ""] };
                private _old = ALiVE_OPCOM_playerSightings get _pid;
                if (!isNil "_old" && {time - (_old select 1) < 10}) then {
                    ALiVE_OPCOM_spotCounts set [3, (ALiVE_OPCOM_spotCounts select 3) + 1];
                } else {
                    if (_pid != "" && {alive _unit} && {_ago isEqualType 0} && {_ago >= 0} && {_ago <= 1800}
                        && {_unit distance2D _from <= 2000} && {(side _grp) getFriend (side group _unit) < 0.6}) then {
                        // the reported spot stands when it is within 300 m of where the unit is; otherwise where it is
                        private _pos = getPosATL _unit;
                        if ([_x0, _y0] distance2D _pos <= 300) then { _pos = [_x0, _y0, 0] };
                        ALiVE_OPCOM_playerSightings set [_pid, [_pos, time - _ago, _grp, _sideText]];
                        ALiVE_OPCOM_spotCounts set [2, (ALiVE_OPCOM_spotCounts select 2) + 1];
                    };
                };
            } forEach _rows;
        };

        "ALiVE_OPCOM_spotPV" addPublicVariableEventHandler {
            private _v = _this select 1;
            if !(_v isEqualType [] && {count _v == 2}) exitWith {};
            _v params [["_reporter", objNull, [objNull]], ["_rows", [], [[]]]];
            if (!alive _reporter || {!isPlayer _reporter}) exitWith {};
            // one report each 8 s per player at most
            if (time - (_reporter getVariable ["ALiVE_spotLast", -60]) < 8) exitWith {};
            _reporter setVariable ["ALiVE_spotLast", time];
            [_reporter, _rows] call ALiVE_OPCOM_fnc_spotMerge;
        };

        // the clients' loop, for players now and joining later
        ["client"] remoteExec ["ALiVE_fnc_OPCOMPlayerSightings", -2, "ALiVE_OPCOM_spotClient"];
        if (hasInterface) then { ["client"] call ALiVE_fnc_OPCOMPlayerSightings };

        // groups led by AI with players in them are the server's own: it reads them, and logs the counts each minute
        [] spawn {
            private _last = createHashMap;
            private _logAt = time + 60;
            while { true } do {
                {
                    private _grp = _x;
                    if (local _grp && {!isPlayer leader _grp} && {(units _grp) findIf { isPlayer _x } > -1}) then {
                        private _l = _last getOrDefaultCall [hashValue _grp, { createHashMap }, true];
                        private _rows = ["rows", _grp, _l] call ALiVE_fnc_OPCOMPlayerSightings;
                        if (_rows isNotEqualTo []) then { [leader _grp, _rows] call ALiVE_OPCOM_fnc_spotMerge };
                    };
                } forEach allGroups;
                if (count _last > 200) then { _last = createHashMap };
                { if (time - (_y select 1) > 1800) then { ALiVE_OPCOM_playerSightings deleteAt _x } } forEach +ALiVE_OPCOM_playerSightings;
                if (time >= _logAt) then {
                    _logAt = time + 60;
                    if (ALiVE_OPCOM_spotCounts select 0 > 0) then {
                        ["ALiVE OPCOM player sightings: last minute %1 report(s) in, %2 row(s) in, %3 kept, %4 skipped as just reported",
                            ALiVE_OPCOM_spotCounts select 0, ALiVE_OPCOM_spotCounts select 1, ALiVE_OPCOM_spotCounts select 2, ALiVE_OPCOM_spotCounts select 3] call ALiVE_fnc_dump;
                    };
                    ALiVE_OPCOM_spotCounts = [0, 0, 0, 0];
                };
                sleep 12;
            };
        };
    };
};

_result
