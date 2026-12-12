#include "\x\alive\addons\mil_opcom\script_component.hpp"
SCRIPT(fieldworksActions);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_fieldworksActions

Description:
The players' Fieldworks actions (#1264), added only when the mission has an ALiVE Fieldworks module:
- Dig Trench Here: an outline of the trench shows 5 m in front of the player, square to where they look. Turn it
  with Turn Left / Turn Right, then Dig Here or Cancel. The server checks the rules and the ground first; then the
  player kneels to dig for the module's Dig Time while a bar counts it down. Moving away, being hit, getting into
  a vehicle or Esc stops it, and nothing is dug.
- Fill In This Trench, within 15 m of a trench: the server decides whether this player may.
On the scroll wheel, in the ACE self-interaction menu (a Fieldworks entry), or both, as the player's own choice in
Addon Options > ALiVE > Game says; with no choice, ACE when it is loaded and the scroll wheel when it isn't.

Everything here only asks: ALIVE_fnc_fieldworksRequest on the server decides.

Parameters:
String - "init", "place", "turn" [degrees], "confirm", "cancelPlace", "fill", "timer" [seconds] (from the server),
         "tick", "stop" [why], "ace"

Returns:
Nothing

Author:
Jman
---------------------------------------------------------------------------- */

if (!hasInterface) exitWith {};
params [["_op", "", [""]], ["_args", [], [[]]]];

switch (_op) do {

    case "init": {
        if (isNull (missionNamespace getVariable ["ALiVE_mil_fieldworks", objNull])) exitWith {};
        // the nearest trench within 15 m, every half second, so an action's condition costs nothing per frame
        if (isNil "ALiVE_fieldworksCacheLoop") then {
            ALiVE_fieldworksNear = "";
            ALiVE_fieldworksCacheLoop = [] spawn {
                while { true } do {
                    private _near = "";
                    if (alive player) then {
                        private _p = getPosATL player;
                        private _best = 15;
                        {
                            private _d = _p distance2D (_x select 0);
                            if (_d < _best) then { _best = _d; _near = _x select 1 };
                        } forEach (missionNamespace getVariable ["ALiVE_fieldworksSpots", []]);
                    };
                    ALiVE_fieldworksNear = _near;
                    sleep 0.5;
                };
            };
        };
        private _prefUI = missionNamespace getVariable ["ALiVE_prefInterface", "MODULE"];
        private _hasAce = isClass (configFile >> "CfgPatches" >> "ace_interact_menu");
        private _useAce = _hasAce && {(_prefUI find "SCROLL") < 0};
        private _useScroll = !_hasAce || {(_prefUI find "SCROLL") >= 0} || {(_prefUI find "BOTH") >= 0};
        if (_useAce) then { [] spawn { ["ace"] call ALIVE_fnc_fieldworksActions } };
        // the ALiVE key menu, beside Logistics and the tablet: Dig Trench Here, and Fill In This Trench beside one
        if (isNil "ALiVE_fieldworksFlexiAdded" && {!isNil "CBA_fnc_flexiMenu_Add"}) then {
            ALiVE_fieldworksFlexiAdded = true;
            ["player", [] call ALiVE_fnc_menuKeys, -9500, ["['menuDef', _this] call ALIVE_fnc_fieldworksActions", ["main", "alive_flexiMenu_rscPopup"]]] call CBA_fnc_flexiMenu_Add;
        };

        { player removeAction _x } forEach (player getVariable ["ALiVE_fieldworksActionIDs", []]);
        if (!_useScroll) exitWith { player setVariable ["ALiVE_fieldworksActionIDs", []] };
        player setVariable ["ALiVE_fieldworksActionIDs", [
            player addAction [(localize "STR_ALIVE_FIELDWORKS_ACTION_DIG") call ALiVE_fnc_actionTitle, { ["place"] call ALIVE_fnc_fieldworksActions }, nil, 1.2, false, true, "",
                "vehicle _this == _this && {isNil 'ALiVE_fieldworksPlacing'} && {isNil 'ALiVE_fieldworksTimer'}"],
            player addAction [(localize "STR_ALIVE_FIELDWORKS_ACTION_FILL") call ALiVE_fnc_actionTitle, { ["fill"] call ALIVE_fnc_fieldworksActions }, nil, 1.19, false, true, "",
                "vehicle _this == _this && {ALiVE_fieldworksNear != ''} && {isNil 'ALiVE_fieldworksPlacing'} && {isNil 'ALiVE_fieldworksTimer'}"]
        ]];
        if (isNil "ALiVE_fieldworksRespawnEH") then {
            ALiVE_fieldworksRespawnEH = player addEventHandler ["Respawn", { ["init"] call ALIVE_fnc_fieldworksActions }];
        };
    };

    // The same in the ACE self-interaction menu: under ALiVE's own ACE menu (sys_acemenu, beside Logistics and C2ISTAR),
    // put on each body the player has, as that menu is; without it (ACE loaded late), on its own root, once, as a
    // class action ACE keeps across respawns
    case "ace": {
        waitUntil { sleep 1; !isNil "ace_interact_menu_fnc_createAction" && {!isNull player} };
        private _wait = time + 20;
        waitUntil { sleep 1; !isNil "ALiVE_sys_acemenu_MenuRoot" || {time > _wait} };
        private _mk = { params ["_id", "_key", "_code", "_cond"]; [_id, localize _key, "", _code, _cond] call ace_interact_menu_fnc_createAction };
        private _root = ["ALiVE_Fieldworks", "STR_ALIVE_FIELDWORKS", {}, { vehicle _player == _player && {isNil "ALiVE_fieldworksPlacing"} && {isNil "ALiVE_fieldworksTimer"} }] call _mk;
        private _kids = [
            ["ALiVE_Fieldworks_Dig", "STR_ALIVE_FIELDWORKS_ACTION_DIG", { ["place"] call ALIVE_fnc_fieldworksActions }, { true }],
            ["ALiVE_Fieldworks_Fill", "STR_ALIVE_FIELDWORKS_ACTION_FILL", { ["fill"] call ALIVE_fnc_fieldworksActions }, { ALiVE_fieldworksNear != "" }]
        ];
        if (!isNil "ALiVE_sys_acemenu_MenuRoot") exitWith {
            if (player getVariable ["ALiVE_fieldworksAce", false]) exitWith {};
            player setVariable ["ALiVE_fieldworksAce", true];
            private _path = +ALiVE_sys_acemenu_MenuRoot;
            [player, 1, _path, _root] call ace_interact_menu_fnc_addActionToObject;
            { [player, 1, _path + ["ALiVE_Fieldworks"], _x call _mk] call ace_interact_menu_fnc_addActionToObject } forEach _kids;
        };
        if (!isNil "ALiVE_fieldworksAceAdded") exitWith {};
        ALiVE_fieldworksAceAdded = true;
        ["CAManBase", 1, ["ACE_SelfActions"], _root, true] call ace_interact_menu_fnc_addActionToClass;
        { ["CAManBase", 1, ["ACE_SelfActions", "ALiVE_Fieldworks"], _x call _mk, true] call ace_interact_menu_fnc_addActionToClass } forEach _kids;
    };

    // The Permissions window (ALiVE_fnc_siteWhoDialog), for admins, from the ALiVE admin menu: Who Can Dig and Who Can Fill
    // In side by side, each with its names list, for every player. Apply sends both to the server, which checks the sender
    // is an admin again; Use module settings drops the change
    case "permOpen": {
        private _logic = missionNamespace getVariable ["ALiVE_mil_fieldworks", objNull];
        if (isNull _logic || {!(["isAdmin", [player]] call ALiVE_fnc_siteWho)}) exitWith {};
        private _set = missionNamespace getVariable ["ALiVE_fieldworksPerm", []];
        private _now = {
            params ["_i", "_pre"];
            private _row = _set param [_i, []];
            if (_row isEqualTypeArray ["", ""]) exitWith { _row };
            [_logic getVariable [_pre + "_who", "SIDE"], _logic getVariable [_pre + "_list", ""]]
        };
        private _tokens = ["SIDE", "LEADER", "ITEM", "LIST"] apply {
            [_x, localize ("STR_ALIVE_FIELDWORKS_WHO_" + _x), localize ("STR_ALIVE_FIELDWORKS_WHO_" + _x + "_COMMENT")]
        };
        ([0, "fw_dig"] call _now) params ["_digWho", "_digList"];
        ([1, "fw_fill"] call _now) params ["_fillWho", "_fillList"];
        ["open", [localize "STR_ALIVE_FIELDWORKS_UI_PERMISSIONS", localize "STR_ALIVE_FIELDWORKS_UI_PERMISSIONS_NOTE", [
                [localize "STR_ALIVE_FIELDWORKS_DIG_WHO", localize "STR_ALIVE_FIELDWORKS_DIG_LIST", localize "STR_ALIVE_FIELDWORKS_DIG_LIST_COMMENT", _tokens, _digWho, _digList],
                [localize "STR_ALIVE_FIELDWORKS_FILL_WHO", localize "STR_ALIVE_FIELDWORKS_FILL_LIST", localize "STR_ALIVE_FIELDWORKS_FILL_LIST_COMMENT", _tokens, _fillWho, _fillList]
            ],
            { (_this select 0) params ["_dw", "_dl"]; (_this select 1) params ["_fw", "_fl"]; ["permissions", [_dw, _dl, _fw, _fl]] remoteExecCall ["ALIVE_fnc_fieldworksRequest", 2] },
            { ["permReset", []] remoteExecCall ["ALIVE_fnc_fieldworksRequest", 2]; closeDialog 0 }
        ]] call ALiVE_fnc_siteWhoDialog;
    };

    // The ALiVE key menu's Fieldworks entries (CBA flexiMenu, [target, menu name or [name, resource]]): the same two
    // actions, shown when the scroll-wheel ones would be
    case "menuDef": {
        _args params ["_target", ["_params", "main"]];
        private _name = if (_params isEqualType []) then { _params param [0, "main"] } else { _params };
        private _rsc = if (_params isEqualType []) then { _params param [1, "popup"] } else { "popup" };
        private _free = vehicle player == player && {isNil "ALiVE_fieldworksPlacing"} && {isNil "ALiVE_fieldworksTimer"};
        private _menus = [[["main", "ALiVE", _rsc], [
            [localize "STR_ALIVE_FIELDWORKS_ACTION_DIG", { ["place"] call ALIVE_fnc_fieldworksActions }, "", localize "STR_ALIVE_FIELDWORKS", "", -1, true, _free],
            [localize "STR_ALIVE_FIELDWORKS_ACTION_FILL", { ["fill"] call ALIVE_fnc_fieldworksActions }, "", localize "STR_ALIVE_FIELDWORKS", "", -1, true, _free && {(missionNamespace getVariable ["ALiVE_fieldworksNear", ""]) != ""}]
        ]]];
        _menus call ALiVE_fnc_normalizeFlexiMenuActions;
        (_menus select { (_x select 0 select 0) == _name }) param [0, []]
    };

    // The outline, 5 m ahead and square to where the player looks, turned by the player's own offset
    case "place": {
        if (!isNil "ALiVE_fieldworksPlacing" || {!isNil "ALiVE_fieldworksTimer"}) exitWith {};
        private _logic = missionNamespace getVariable ["ALiVE_mil_fieldworks", objNull];
        private _len = _logic getVariable ["fw_length", "30"];
        if (_len isEqualType "") then { _len = parseNumber _len };
        if !(_len isEqualType 0) then { _len = 30 };
        _len = (_len max 10) min 60;
        // the outline is local helper objects too, which look the same at any graphics setting (a line's colour comes
        // out white with low HDR): green balls along the back, yellow along the front, a yellow arrow the way it faces
        private _ball = {
            params ["_tex"];
            private _o = "Sign_Sphere25cm_F" createVehicleLocal [0, 0, 0];
            _o enableSimulation false;
            _o setObjectTexture [0, _tex];
            _o
        };
        private _k = (ceil (_len / 2)) max 2;
        private _backs = []; private _fronts = [];
        for "_i" from 0 to _k do {
            _backs pushBack (["#(argb,8,8,3)color(0.1,0.9,0.1,1,ca)"] call _ball);
            _fronts pushBack (["#(argb,8,8,3)color(1,0.8,0,1,ca)"] call _ball);
        };
        private _arrow = ["Sign_Arrow_Direction_Yellow_F", "Sign_Arrow_Yellow_F"] select !(isClass (configFile >> "CfgVehicles" >> "Sign_Arrow_Direction_Yellow_F"));
        _arrow = _arrow createVehicleLocal [0, 0, 0];
        _arrow enableSimulation false;
        // [length, turn, draw handler, action IDs, [back balls, front balls, arrow]]
        ALiVE_fieldworksPlacing = [_len, 0, -1, [], [_backs, _fronts, _arrow]];
        ALiVE_fieldworksPlacing set [2, addMissionEventHandler ["Draw3D", {
            if (isNil "ALiVE_fieldworksPlacing" || {!alive player} || {vehicle player != player}) exitWith { ["cancelPlace"] call ALIVE_fnc_fieldworksActions };
            ALiVE_fieldworksPlacing params ["_len", "_turn", "", "", "_helpers"];
            private _dir = getDir player + _turn;
            private _fw = [sin _dir, cos _dir, 0];
            private _al = [cos _dir, -(sin _dir), 0];
            private _c = (getPosATL player) vectorAdd (_fw vectorMultiply 5);
            private _h = _len / 2;
            _helpers params ["_backs", "_fronts", "_arrow"];
            private _k = count _backs - 1;
            {
                _x params ["_balls", "_off"];
                {
                    private _p = (_c vectorAdd (_al vectorMultiply (-_h + (2 * _h * _forEachIndex / _k)))) vectorAdd (_fw vectorMultiply _off);
                    _x setPosASL [_p select 0, _p select 1, (getTerrainHeightASL _p) + 0.35];
                } forEach _balls;
            } forEach [[_backs, -1], [_fronts, 1]];
            private _ap = _c vectorAdd (_fw vectorMultiply 2.5);
            _arrow setPosASL [_ap select 0, _ap select 1, (getTerrainHeightASL _ap) + 0.6];
            _arrow setDir _dir;
            // drawn 0.4 m up and bent with the ground every 2 m, thick, so it stands out of grass and over a rise:
            // green back and ends, a thick yellow front edge, posts at the corners and an arrow the way it faces
            private _at = { ASLToAGL [_this select 0, _this select 1, (getTerrainHeightASL _this) + 0.4] };
            private _edge = {
                params ["_p", "_q", "_col", "_w"];
                private _n = (ceil ((_p distance2D _q) / 2)) max 1;
                private _prev = _p call _at;
                for "_i" from 1 to _n do {
                    private _next = (_p vectorAdd ((_q vectorDiff _p) vectorMultiply (_i / _n))) call _at;
                    drawLine3D [_prev, _next, _col, _w];
                    _prev = _next;
                };
            };
            // a line's colour is lit with the scene, so in daylight [0,1,0] comes out nearly white: over 1 keeps it green
            private _green = [0.3, 6, 0.3, 1];
            private _yellow = [7, 5, 0.2, 1];
            // back left, back right, front right, front left
            private _corners = [[-_h, -1], [_h, -1], [_h, 1], [-_h, 1]] apply { (_c vectorAdd (_al vectorMultiply (_x select 0))) vectorAdd (_fw vectorMultiply (_x select 1)) };
            _corners params ["_bl", "_br", "_fr", "_fl"];
            [_bl, _br, _green, 6] call _edge;
            [_br, _fr, _green, 6] call _edge;
            [_fl, _bl, _green, 6] call _edge;
            [_fr, _fl, _yellow, 10] call _edge;
            {
                private _g = ASLToAGL [_x select 0, _x select 1, getTerrainHeightASL _x];
                drawLine3D [_g, _g vectorAdd [0, 0, 1.5], _green, 6];
            } forEach _corners;
            // and a flag on the middle of the front edge
            private _front = _c vectorAdd _fw;
            drawIcon3D ["\a3\ui_f\data\map\markers\military\flag_CA.paa", [1, 0.85, 0.1, 1], ASLToAGL [_front select 0, _front select 1, (getTerrainHeightASL _front) + 1.2], 1.5, 1.5, 0];
            private _tip = _c vectorAdd (_fw vectorMultiply 4);
            [_c, _tip, _yellow, 8] call _edge;
            {
                private _d = _dir + 180 + _x;
                [_tip, _tip vectorAdd ([sin _d, cos _d, 0] vectorMultiply 1.2), _yellow, 8] call _edge;
            } forEach [-35, 35];
        }]];
        ALiVE_fieldworksPlacing set [3, [
            player addAction [(localize "STR_ALIVE_FIELDWORKS_ACTION_HERE") call ALiVE_fnc_actionTitle, { ["confirm"] call ALIVE_fnc_fieldworksActions }, nil, 9.9, true, true, "", "!isNil 'ALiVE_fieldworksPlacing'"],
            player addAction [(localize "STR_ALIVE_FIELDWORKS_ACTION_LEFT") call ALiVE_fnc_actionTitle, { ["turn", [-15]] call ALIVE_fnc_fieldworksActions }, nil, 9.89, false, false, "", "!isNil 'ALiVE_fieldworksPlacing'"],
            player addAction [(localize "STR_ALIVE_FIELDWORKS_ACTION_RIGHT") call ALiVE_fnc_actionTitle, { ["turn", [15]] call ALIVE_fnc_fieldworksActions }, nil, 9.88, false, false, "", "!isNil 'ALiVE_fieldworksPlacing'"],
            player addAction [(localize "STR_ALIVE_FIELDWORKS_ACTION_CANCEL") call ALiVE_fnc_actionTitle, { ["cancelPlace"] call ALIVE_fnc_fieldworksActions }, nil, 9.87, false, true, "", "!isNil 'ALiVE_fieldworksPlacing'"]
        ]];
        [localize "STR_ALIVE_FIELDWORKS", localize "STR_ALIVE_FIELDWORKS_PLACE_HINT", true] call ALIVE_fnc_sendHint;
    };

    case "turn": {
        if (isNil "ALiVE_fieldworksPlacing") exitWith {};
        _args params [["_by", 15, [0]]];
        ALiVE_fieldworksPlacing set [1, ((ALiVE_fieldworksPlacing select 1) + _by) mod 360];
    };

    case "cancelPlace": {
        if (isNil "ALiVE_fieldworksPlacing") exitWith {};
        ALiVE_fieldworksPlacing params ["", "", "_draw", "_ids", ["_helpers", [[], [], objNull]]];
        ALiVE_fieldworksPlacing = nil;
        // hidden and moved off first: a deleted object is still there until the frame ends, and where the player is the
        // server too the dig is checked in that same frame (#1272: "Sign_Sphere25cm_F is in the way")
        { _x hideObject true; _x setPosATL [0, 0, 0]; deleteVehicle _x } forEach ((_helpers select 0) + (_helpers select 1) + [_helpers select 2]);
        removeMissionEventHandler ["Draw3D", _draw];
        { player removeAction _x } forEach _ids;
    };

    // The spot goes to the server, which checks it and the rules and starts the bar
    case "confirm": {
        if (isNil "ALiVE_fieldworksPlacing") exitWith {};
        private _dir = ((getDir player + (ALiVE_fieldworksPlacing select 1)) mod 360 + 360) mod 360;
        private _c = (getPosATL player) vectorAdd ([sin _dir, cos _dir, 0] vectorMultiply 5);
        ["cancelPlace"] call ALIVE_fnc_fieldworksActions;
        ["start", [[_c select 0, _c select 1], _dir]] remoteExecCall ["ALIVE_fnc_fieldworksRequest", 2];
    };

    case "fill": {
        if (ALiVE_fieldworksNear == "") exitWith {};
        ["fill", [ALiVE_fieldworksNear]] remoteExecCall ["ALIVE_fnc_fieldworksRequest", 2];
    };

    // Dig Time: only the server starts it, once its checks have passed. The player kneels to work and stays put
    case "timer": {
        if (isRemoteExecuted && {remoteExecutedOwner != 2}) exitWith {};
        if (!isNil "ALiVE_fieldworksTimer") exitWith {};
        _args params [["_wait", 0, [0]]];
        if (!alive player) exitWith { ["cancel", []] remoteExecCall ["ALIVE_fnc_fieldworksRequest", 2] };
        if (_wait <= 0) exitWith { ["finish", []] remoteExecCall ["ALIVE_fnc_fieldworksRequest", 2] };
        private _d = findDisplay 46;
        private _x0 = 0.37 * safezoneW + safezoneX;
        private _y0 = 0.74 * safezoneH + safezoneY;
        private _w = 0.26 * safezoneW;
        private _ctrls = [];
        private _back = _d ctrlCreate ["RscText", -1];
        _back ctrlSetPosition [_x0, _y0, _w, 0.075 * safezoneH];
        _back ctrlSetBackgroundColor [0, 0, 0, 0.65];
        private _head = _d ctrlCreate ["RscText", -1];
        _head ctrlSetPosition [_x0, _y0 - 0.028 * safezoneH, _w, 0.028 * safezoneH];
        _head ctrlSetBackgroundColor [0.788, 0.443, 0.157, 0.65];
        _head ctrlSetText localize "STR_ALIVE_FIELDWORKS_TIMER";
        private _track = _d ctrlCreate ["RscText", -1];
        _track ctrlSetPosition [_x0 + 0.01 * safezoneW, _y0 + 0.012 * safezoneH, _w - 0.02 * safezoneW, 0.016 * safezoneH];
        _track ctrlSetBackgroundColor [1, 1, 1, 0.15];
        private _fill = _d ctrlCreate ["RscText", -1];
        _fill ctrlSetPosition [_x0 + 0.01 * safezoneW, _y0 + 0.012 * safezoneH, 0, 0.016 * safezoneH];
        _fill ctrlSetBackgroundColor [0.788, 0.443, 0.157, 0.9];
        private _text = _d ctrlCreate ["RscStructuredText", -1];
        _text ctrlSetPosition [_x0 + 0.01 * safezoneW, _y0 + 0.034 * safezoneH, _w - 0.02 * safezoneW, 0.035 * safezoneH];
        { _x ctrlCommit 0; _ctrls pushBack _x } forEach [_back, _head, _track, _fill, _text];
        private _hit = player addEventHandler ["Hit", { if (!isNil "ALiVE_fieldworksTimer") then { ALiVE_fieldworksTimer set [6, true] } }];
        private _key = _d displayAddEventHandler ["KeyDown", {
            params ["", "_dik"];
            if (_dik == 1 && {!isNil "ALiVE_fieldworksTimer"}) exitWith { ["stop", ["CANCEL"]] call ALIVE_fnc_fieldworksActions; true };
            false
        }];
        private _frame = addMissionEventHandler ["EachFrame", { ["tick"] call ALIVE_fnc_fieldworksActions }];
        //                       0     1      2                 3               4       5     6      7     8       9
        ALiVE_fieldworksTimer = [time, _wait, getPosASL player, vehicle player, _ctrls, _hit, false, _key, _frame, -10];
    };

    case "tick": {
        if (isNil "ALiVE_fieldworksTimer") exitWith {};
        ALiVE_fieldworksTimer params ["_t0", "_wait", "_at", "_veh", "_ctrls", "", "_hit", "", "", "_animAt"];
        if (!alive player || {lifeState player == "INCAPACITATED"} || {vehicle player != _veh}) exitWith { ["stop", ["CANCEL"]] call ALIVE_fnc_fieldworksActions };
        if (_hit) exitWith { ["stop", ["HIT"]] call ALIVE_fnc_fieldworksActions };
        if (((getPosASL player) distance2D _at) > 1.5) exitWith { ["stop", ["MOVED"]] call ALIVE_fnc_fieldworksActions };
        private _done = time - _t0;
        if (_done >= _wait) exitWith { ["stop", [""]] call ALIVE_fnc_fieldworksActions };
        if (time - _animAt > 1 && {!("medic" in toLower animationState player)}) then {
            player playActionNow "Medic";
            ALiVE_fieldworksTimer set [9, time];
        };
        _ctrls params ["", "", "_track", "_fill", "_text"];
        private _p = ctrlPosition _track;
        _fill ctrlSetPosition [_p select 0, _p select 1, (_p select 2) * ((_done / _wait) min 1), _p select 3];
        _fill ctrlCommit 0;
        _text ctrlSetStructuredText parseText format ["<t align='left' size='0.9'>%1</t><t align='right' size='0.8' color='#B0B0B0'>%2</t>",
            format [localize "STR_ALIVE_FIELDWORKS_TIMER_LEFT", ceil (_wait - _done)], localize "STR_ALIVE_FIELDWORKS_TIMER_ESC"];
    };

    case "stop": {
        if (isNil "ALiVE_fieldworksTimer") exitWith {};
        _args params [["_why", "CANCEL", [""]]];
        ALiVE_fieldworksTimer params ["", "", "", "", "_ctrls", "_hit", "", "_key", "_frame"];
        ALiVE_fieldworksTimer = nil;
        { ctrlDelete _x } forEach _ctrls;
        player removeEventHandler ["Hit", _hit];
        (findDisplay 46) displayRemoveEventHandler ["KeyDown", _key];
        removeMissionEventHandler ["EachFrame", _frame];
        if (_why == "") exitWith { ["finish", []] remoteExecCall ["ALIVE_fnc_fieldworksRequest", 2] };
        ["cancel", []] remoteExecCall ["ALIVE_fnc_fieldworksRequest", 2];
        [localize "STR_ALIVE_FIELDWORKS", localize (switch (_why) do {
            case "MOVED": { "STR_ALIVE_FIELDWORKS_TIMER_MOVED" };
            case "HIT": { "STR_ALIVE_FIELDWORKS_TIMER_HIT" };
            default { "STR_ALIVE_FIELDWORKS_STOPPED" };
        }), true] call ALIVE_fnc_sendHint;
    };
};
