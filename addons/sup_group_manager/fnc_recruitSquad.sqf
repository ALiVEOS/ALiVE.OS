#include "\x\alive\addons\sup_group_manager\script_component.hpp"
SCRIPT(recruitSquad);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_recruitSquad

Description:
Who commands a player's recruits (#1352). In Arma only the leader of a group gives its AI orders, so only a
player who leads their group recruits soldiers or gets saved ones back. Anyone else is offered a group of
their own; nobody is taken out of their squad unasked. Used by the Recruitment module and the player save.

Parameters:
String - operation:
    "uid" [unit]            the player's ID, also for one who is just disconnecting
    "living" [uid, side]    that player's living recruits, wherever they are
    "leads" [unit, take]    true when the unit leads its group. One of its own recruits leading it (the player
                            died and came back) counts too; take: the player then leads it again
    "leadOwn" [unit]        where the unit is local: it leaves its group for one of its own, and its own recruits come along
    "offer" [unit, seconds] on the player's machine: the hold action "Lead your own group", for so long
    "save" [unit]           server: what the player save keeps of the player's recruits
    "hold" [uid, list]      server: saved recruits not made yet, which every save keeps until they are
    "restore" [unit, list]  where the player is local (scheduled): the saved recruits back, once the player leads
    "keepLead" [players]    server, every 2 seconds: a player who leads a group with recruits stays its leader when
                            another player joins, and leads it again after a respawn
    "give" [group, unit]    server: the unit leads the group from now on
    "kept" [unit]           true when another player in its group is the one "keepLead" keeps as leader
    "left" [uid]            server: that player has left the server, so none of this waits for them
    "tell" [key, name]      on a player's machine: a hint about who leads; with the key of a lost lead, the offer too
Any - arguments

Returns:
Any - as above

Author:
Jman
---------------------------------------------------------------------------- */

params [["_operation", "", [""]], ["_args", []]];

private _result = false;

switch (_operation) do {

    case "uid": {
        _args params ["_unit"];
        // getPlayerUID is already blank in the save made as a player disconnects; their body still carries it
        _result = getPlayerUID _unit;
        if (_result == "") then { _result = _unit getVariable ["ALiVE_sys_player_ownerUID", ""] };
    };

    case "living": {
        _args params ["_uid", "_side"];
        _result = if (_uid == "") then { [] } else {
            // not the ones in a High Command team (sys_player saves those as teams), unless a player is in it
            allUnits select {
                alive _x && {!isPlayer _x} && {(_x getVariable ["ALiVE_recruitedBy", ""]) == _uid} && {side group _x == _side}
                && {(group _x) getVariable ["ALiVE_hcTeam", ""] == "" || {(units group _x) findIf { isPlayer _x } >= 0}}
            }
        };
    };

    case "leads": {
        _args params ["_unit", ["_take", false]];
        // B has the lead for a moment when they join A's group: it is still A's (see "keepLead")
        if (["kept", [_unit]] call ALiVE_fnc_recruitSquad) exitWith {};
        private _leader = leader group _unit;
        _result = _leader == _unit;
        if (_result || {isNull _leader}) exitWith {};
        private _mine = if (alive _leader) then {
            private _by = _leader getVariable ["ALiVE_recruitedBy", ""];
            _by != "" && {!isPlayer _leader} && {_by isEqualTo (["uid", [_unit]] call ALiVE_fnc_recruitSquad)}
        } else {
            // after a respawn the old body can lead the group for a while: the first living player in it does then
            alive _unit && {(((units group _unit) select { alive _x && {isPlayer _x} }) param [0, objNull]) isEqualTo _unit}
        };
        if (_mine) then {
            if (_take) then { ["give", [group _unit, _unit]] remoteExecCall ["ALiVE_fnc_recruitSquad", 2] };
            _result = true;
        };
    };

    case "leadOwn": {
        _args params ["_unit"];
        if (!alive _unit || {leader group _unit == _unit}) exitWith {};
        private _old = group _unit;
        private _mine = ["living", [["uid", [_unit]] call ALiVE_fnc_recruitSquad, side _old]] call ALiVE_fnc_recruitSquad;
        private _new = createGroup [side _old, false];
        if (isNull _new) exitWith {};
        // a squad that opted out of C2ISTAR's automatic orders doesn't get them again by splitting up
        if (_old getVariable ["ALiVE_mil_c2istar_playerOrdersOptOut", false]) then { _new setVariable ["ALiVE_mil_c2istar_playerOrdersOptOut", true, true] };
        // kept when empty, or the player had no group to come back to after dying; the server removes it once they rejoin
        _new setVariable ["ALiVE_recruitOwnGroup", ["uid", [_unit]] call ALiVE_fnc_recruitSquad, true];
        [_unit] joinSilent _new;
        if (_mine isNotEqualTo []) then { _mine joinSilent _new };
        if (leader _new != _unit) then { _new selectLeader _unit };
        ["ALiVE Recruitment: %1 leads a group of their own, %2 recruits came along", name _unit, count _mine] call ALiVE_fnc_dump;
        if (hasInterface) then {
            [localize "STR_ALIVE_RECRUIT", if (missionNamespace getVariable ["ALiVE_recruitRestoring", false]) then { localize "STR_ALIVE_RECRUIT_UI_LEAD_BACK" } else { format [localize "STR_ALIVE_RECRUIT_UI_LEAD_DONE", count _mine] }] call ALIVE_fnc_sendHint;
        };
        _result = true;
    };

    case "offer": {
        _args params ["_unit", "_seconds"];
        ALiVE_recruitLeadOffer = (missionNamespace getVariable ["ALiVE_recruitLeadOffer", 0]) max (time + _seconds);
        // once per body: it is put on the new one after a respawn
        if (_unit getVariable ["ALiVE_recruitLeadHere", false]) exitWith {};
        _unit setVariable ["ALiVE_recruitLeadHere", true];
        [
            _unit,
            localize "STR_ALIVE_RECRUIT_UI_LEAD_OWN",
            "\a3\ui_f\data\IGUI\Cfg\holdactions\holdAction_requestleadership_ca.paa",
            "\a3\ui_f\data\IGUI\Cfg\holdactions\holdAction_requestleadership_ca.paa",
            "_this isEqualTo _target && {_this isEqualTo player} && {leader group _this != _this} && {time < (missionNamespace getVariable ['ALiVE_recruitLeadOffer', 0])}",
            "alive _target",
            {}, {},
            { ["leadOwn", [_this select 1]] call ALiVE_fnc_recruitSquad },
            {},
            // above the game's own "Reload" and weapon actions, which could take its place on screen; doors still come first
            [], 2, 4, false, false
        ] call BIS_fnc_holdActionAdd;
    };

    case "save": {
        _args params ["_unit"];
        private _uid = ["uid", [_unit]] call ALiVE_fnc_recruitSquad;
        // Only this player's own: everyone in a group saw the same men, and each would have brought them back
        private _living = ["living", [_uid, side group _unit]] call ALiVE_fnc_recruitSquad;
        _result = if (_living isEqualTo [] && {_uid != ""}) then {
            // the ones still waiting for the player to lead a group
            +(missionNamespace getVariable ["ALiVE_recruitsWaiting_" + _uid, []])
        } else {
            _living apply {
                [typeOf _x, getUnitLoadout _x, _x getVariable ["ALiVE_recruitSkill", skill _x], damage _x, (getPosATL _x) vectorDiff (getPosATL _unit), _x getVariable ["ALiVE_recruitCode", ""], _x getVariable ["ALiVE_recruitCost", 0], _x getVariable ["ALiVE_recruitKills", 0], _x getVariable ["ALiVE_recruitLoadout", []]]
            }
        };
    };

    case "hold": {
        _args params ["_uid", ["_list", []]];
        if (_uid == "") exitWith {};
        if !(_list isEqualType []) then { _list = [] };
        missionNamespace setVariable ["ALiVE_recruitsWaiting_" + _uid, +_list];
    };

    case "restore": {
        _args params ["_unit", "_list"];
        // the module waits for this before it makes a new recruit
        ALiVE_recruitRestoring = true;
        sleep 3;
        private _uid = ["uid", [_unit]] call ALiVE_fnc_recruitSquad;
        private _from = time;
        private _told = false;
        private _mine = [];
        private _leads = false;
        private _mates = 0;
        while { true } do {
            // the body they have now: they can die and come back while their recruits wait
            if (hasInterface && {!isNull player}) then { _unit = player };
            _mine = ["living", [_uid, side group _unit]] call ALiVE_fnc_recruitSquad;
            // recruits still on the map are the ones to have back, and the saved list would make them a second time
            if (_mine isNotEqualTo [] && {_list isNotEqualTo []}) then {
                _list = [];
                ["hold", [_uid, []]] remoteExecCall ["ALiVE_fnc_recruitSquad", 2];
            };
            // squad mates of the save who wait on the server (sys_player, fnc_player "getPlayer")
            _mates = missionNamespace getVariable ["ALiVE_squadWaitingN", 0];
            _leads = alive _unit && {["leads", [_unit, true]] call ALiVE_fnc_recruitSquad} && {!_told || {vehicle _unit == _unit}};
            if (_leads || {_list isEqualTo [] && {_mine isEqualTo []} && {_mates == 0}}) exitWith {};
            // the server can take a few seconds to make a returning leader the leader again
            if (time - _from > 8 && {alive _unit}) then {
                if (hasInterface) then { ["offer", [_unit, 10]] call ALiVE_fnc_recruitSquad };
                if (!_told) then {
                    _told = true;
                    private _n = _mates + ((count _list) max (count _mine));
                    ["ALiVE Recruitment: %1 saved soldiers of %2 wait, %3 leads the group", _n, name _unit, name leader group _unit] call ALiVE_fnc_dump;
                    if (hasInterface) then {
                        [localize "STR_ALIVE_RECRUIT", format [localize "STR_ALIVE_RECRUIT_UI_WAITING", _n, name leader group _unit]] call ALIVE_fnc_sendHint;
                    };
                };
            };
            sleep 2;
        };
        if (!_leads) exitWith { ALiVE_recruitRestoring = false };
        private _away = _mine select { group _x != group _unit };
        if (_away isNotEqualTo []) then { _away joinSilent (group _unit) };
        {
            _x params [["_class", "", [""]], ["_loadout", [], [[]]], ["_skill", -1, [0]], ["_damage", 0, [0]], ["_offset", [0,0,0], [[]]], ["_code", "", [""]], ["_cost", 0, [0, ""]], ["_kills", 0, [0]], ["_kit", [], [[]]]];
            if (isClass (configFile >> "CfgVehicles" >> _class)) then {
                // where they stood from the player; after a wait the player is somewhere else, so close by
                private _u = (group _unit) createUnit [_class, (getPosATL _unit) vectorAdd ([_offset, [0,0,0]] select _told), [], [3, 6] select _told, "NONE"];
                [_u] joinSilent (group _unit);
                if (_loadout isNotEqualTo []) then { _u setUnitLoadout _loadout };
                if (_skill >= 0) then { _u setSkill _skill; _u setVariable ["ALiVE_recruitSkill", _skill, true] };
                _u setDamage _damage;
                _u setVariable ["ALiVE_recruited", true, true];
                _u setVariable ["ALiVE_recruitedBy", _uid, true];
                // what he cost, so the Recruitment module gives his Dismiss back with the refund
                if (_cost isEqualType "") then { _cost = parseNumber _cost };
                _u setVariable ["ALiVE_recruitCost", _cost, true];
                if (_kills > 0) then { _u setVariable ["ALiVE_recruitKills", _kills, true] };
                // the kit he was recruited with, which Rearm gives him again
                if (_kit isNotEqualTo []) then { _u setVariable ["ALiVE_recruitLoadout", _kit, true] };
                // the Recruitment module's code, run on him again as it was when he joined
                if (_code != "") then { _u setVariable ["ALiVE_recruitCode", _code, true]; _u call compile _code };
            };
        } forEach _list;
        // the server makes the waiting squad mates, recruits of older saves among them
        private _t = time;
        waitUntil { sleep 0.5; (missionNamespace getVariable ["ALiVE_squadWaitingN", 0]) == 0 || {time - _t > 10} };
        ALiVE_recruitRestoring = false;
        // only now: a save made in between keeps the living ones, or the list
        if (_list isNotEqualTo []) then { ["hold", [_uid, []]] remoteExecCall ["ALiVE_fnc_recruitSquad", 2] };
        if (_told) then { ["ALiVE Recruitment: %1 leads a group now, recruits made %2, taken back %3", name _unit, count _list, count _away] call ALiVE_fnc_dump };
    };

    case "keepLead": {
        _args params [["_players", []]];
        private _groups = [];
        {
            if (alive _x && {!isNull group _x}) then {
                // since when this body is in its group
                if !(((_x getVariable ["ALiVE_recruitSeen", [grpNull, 0]]) select 0) isEqualTo (group _x)) then { _x setVariable ["ALiVE_recruitSeen", [group _x, time]] };
                _groups pushBackUnique (group _x);
            };
        } forEach _players;
        {
            private _grp = _x;
            private _leader = leader _grp;
            private _leaderUID = if (alive _leader && {isPlayer _leader}) then { getPlayerUID _leader } else { "" };
            // who leads this group with recruits: their ID and body, tries in a row, when last seen, and when the lead was
            // given back in the last minute
            private _old = _grp getVariable ["ALiVE_recruitKeeper", ["", objNull, 0, 0, []]];
            _old params ["_uid", "_body", "_tries", "_seen", "_times"];
            _times = _times select { time - _x < 60 };
            private _has = {
                params ["_id"];
                (units _grp) findIf { alive _x && {!isPlayer _x} && {(_x getVariable ["ALiVE_recruitedBy", ""]) == _id} } >= 0
                || {(missionNamespace getVariable ["ALiVE_recruitsWaiting_" + _id, []]) isNotEqualTo []}
            };
            private _keep = ["", objNull, 0, 0, []];
            if (_leaderUID != "" && {_uid in ["", _leaderUID]}) then {
                if ([_leaderUID] call _has) then { _keep = [_leaderUID, _leader, 0, time, _times] };
            } else {
                if (_uid == "" || {!([_uid] call _has)}) exitWith {};
                private _now = _players select { getPlayerUID _x == _uid };
                private _who = (_now select { alive _x }) param [0, objNull];
                // their own body is still in the group: they only look through another one (Zeus, a spectator camera)
                private _bodyHere = alive _body && {group _body == _grp};
                if (isNull _who || {group _who != _grp}) exitWith {
                    // dead for the moment, or away without having left the server ("left" ends it for one who has)
                    if (_now isNotEqualTo [] && {isNull _who}) then { _seen = time };
                    if (_bodyHere || {isNull _who && {time - _seen <= 120}}) then { _keep = [_uid, _body, 0, _seen, _times] };
                };
                // out cold: nothing is done until they are up again, and then the lead is theirs as after a respawn
                if (lifeState _who == "INCAPACITATED" || {_who getVariable ["ACE_isUnconscious", false]}) exitWith { _keep = [_uid, objNull, 0, time, _times] };
                private _since = (_leader getVariable ["ALiVE_recruitSeen", [grpNull, 0]]) select 1;
                // the lead went to someone who has just come in, to an AI soldier, or on while the player was dead.
                // Anything else was wanted, and stands. Three tries in a row and six a minute, then whoever insists has it
                if (_tries < 3 && {count _times < 6} && {_leaderUID == "" || {_who != _body} || {time - _since <= 30}}) then {
                    ["give", [_grp, _who]] call ALiVE_fnc_recruitSquad;
                    _keep = [_uid, _body, _tries + 1, time, _times + [time]];
                    if (_tries == 0) then {
                        ["ALiVE Recruitment: %1 has recruits in this group and leads it again, not %2", name _who, name _leader] call ALiVE_fnc_dump;
                        if (_leaderUID != "") then { ["tell", ["STR_ALIVE_RECRUIT_UI_LEAD_KEPT", name _who]] remoteExec ["ALiVE_fnc_recruitSquad", _leader] };
                    };
                } else {
                    ["ALiVE Recruitment: %1 leads the group now, %2 has recruits in it", name _leader, name _who] call ALiVE_fnc_dump;
                    ["tell", ["STR_ALIVE_RECRUIT_UI_LEAD_LOST", name _leader]] remoteExec ["ALiVE_fnc_recruitSquad", _who];
                };
            };
            // the players' machines need to know who it is, not the rest
            if (_keep isNotEqualTo _old) then { _grp setVariable ["ALiVE_recruitKeeper", _keep, (_keep select 0) != _uid] };
        } forEach _groups;
    };

    case "give": {
        _args params ["_grp", "_unit"];
        // selectLeader works only where the group is local, and only the server knows where that is
        if (!isNull _grp && {alive _unit} && {group _unit == _grp}) then { [_grp, _unit] remoteExecCall ["selectLeader", groupOwner _grp] };
    };

    case "kept": {
        _args params ["_unit"];
        private _uid = ((group _unit) getVariable ["ALiVE_recruitKeeper", [""]]) select 0;
        _result = _uid != "" && {_uid != (["uid", [_unit]] call ALiVE_fnc_recruitSquad)} && {(units group _unit) findIf { isPlayer _x && {getPlayerUID _x == _uid} } >= 0};
    };

    case "left": {
        _args params ["_uid"];
        if (_uid == "") exitWith {};
        {
            if (((_x getVariable ["ALiVE_recruitKeeper", [""]]) select 0) == _uid) then { _x setVariable ["ALiVE_recruitKeeper", nil, true] };
            // the group they made for themselves goes once it is empty
            if ((_x getVariable ["ALiVE_recruitOwnGroup", ""]) == _uid) then {
                _x spawn {
                    sleep 10;
                    if (isNull _this || {(units _this) findIf { isPlayer _x } >= 0}) exitWith {};
                    if (units _this isEqualTo []) then { [_this] remoteExecCall ["deleteGroup", groupOwner _this] } else { [_this, true] remoteExecCall ["deleteGroupWhenEmpty", groupOwner _this] };
                };
            };
        } forEach allGroups;
    };

    case "tell": {
        _args params ["_key", "_name"];
        if (!hasInterface) exitWith {};
        if (_key == "STR_ALIVE_RECRUIT_UI_LEAD_LOST") then { ["offer", [player, 120]] call ALiVE_fnc_recruitSquad };
        [localize "STR_ALIVE_RECRUIT", format [localize _key, _name]] call ALIVE_fnc_sendHint;
    };
};

_result
