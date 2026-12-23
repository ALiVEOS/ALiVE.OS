#include "\x\alive\addons\sys_acemenu\script_component.hpp"

SCRIPT(aceMenuC2);

/* ----------------------------------------------------------------------------
Function: ALiVE_fnc_aceMenuC2
Description:
Adds C2ISTAR items to players ACE selfinteraction menu

Parameters:

Returns:

Examples:
(begin example)
[] spawn ALiVE_fnc_aceMenuC2;
(end)

See Also:
<ALiVE_fnc_C2MenuDef>

Author:
Whigital
Jman

Peer reviewed:
nil
---------------------------------------------------------------------------- */

// Access is asked through the shared gate, which is the same pool and the same
// matcher the flexiMenu, the tablet, Combat Support and Player Resupply all use,
// so none of them can disagree about whether a player may open C2ISTAR.
//
// What this replaces built its own list and then substring-matched each entry
// against the player's inventory as text. Two faults came out of that. The
// setting holds CATEGORY KEYS, so the default of LaserDesignators was compared
// against inventory that contains Laserdesignator and never matched, and on ACE
// the whole C2ISTAR entry then vanished, because ACE hides a parent whose
// children all read false. And the Custom Access Items field was pushed in whole,
// so a list of two classnames was compared as one literal string and could only
// ever match nothing. Reported by a tester on the dev build, who had the Resupply
// menu and no C2ISTAR menu: Resupply already went through the shared gate.
//
// The gate reads the settings itself when ACE evaluates it, which is also why
// there is no list to keep: ACE runs these conditions long after the code around
// them has gone out of scope, and a changed attribute or a picked-up item now
// takes effect on the next menu open rather than needing a restart.

// Define local menu vars //
private _menu = "ALiVE_C2ISTAR";
private _menupath = +GVAR(MenuRoot);

// Condition code for C2 menu items //
private _c2Cond = {
    [
        [MOD(MIL_C2ISTAR), "c2_item"] call ALIVE_fnc_C2ISTAR,
        [MOD(MIL_C2ISTAR), "c2_item_custom"] call ALIVE_fnc_C2ISTAR,
        ["ALIVE_Tablet"]
    ] call ALIVE_fnc_playerHasAccessItems
    && {[MOD(MIL_C2ISTAR), player] call ALIVE_fnc_playerHasAccessRole}
};


// Add "ALiVE_C2ISTAR" parent //
// Clicking the parent itself opens the C2ISTAR menu, the same one a tablet's Back goes to (Jman 19 Oct), so the
// list of tablets is one click away from ACE too. Its children keep their own access conditions, and the menu
// checks access itself; the function only exists where C2ISTAR is in the mission.
private _action = [
    _menu,
    "C2ISTAR",
    QMENUICON(c2),
    { if (!isNil "ALiVE_c2istar_fnc_backToMenu") then { [] call ALiVE_c2istar_fnc_backToMenu } },
    {true}
] call ace_interact_menu_fnc_createAction;

[player, 1, _menupath, _action] call ace_interact_menu_fnc_addActionToObject;

// Populate local path var with path of this component //
_menupath pushBack _menu;


// Personnel item //
private _action = [
    "C2_Personnel",
    localize "STR_ALIVE_C2_MENU_PERSONNEL",
    QMENUICON2(c2,pers),
    {["OPEN",[]] call ALIVE_fnc_GMTabletOnAction},
    _c2Cond
] call ace_interact_menu_fnc_createAction;

[player, 1, _menupath, _action] call ace_interact_menu_fnc_addActionToObject;

// Intel item //
private _action = [
    "C2_Intel",
    localize "STR_ALIVE_C2_MENU_INTEL",
    QMENUICON2(c2,intel),
    {["OPEN_INTEL",[]] call ALIVE_fnc_SCOMTabletOnAction},
    _c2Cond
] call ace_interact_menu_fnc_createAction;

[player, 1, _menupath, _action] call ace_interact_menu_fnc_addActionToObject;

// Tasks item //
private _action = [
    "C2_Tasks",
    localize "STR_ALIVE_C2_MENU_TASKS",
    QMENUICON2(c2,task),
    {["OPEN",[]] call ALIVE_fnc_C2TabletOnAction},
    _c2Cond
] call ace_interact_menu_fnc_createAction;

[player, 1, _menupath, _action] call ace_interact_menu_fnc_addActionToObject;

// Operations item //
// Operations is the ONLY place an instant join can be ended, and a player who
// has taken over another unit is carrying that unit's kit rather than their own
// tablet. Gating it on the item alone therefore strands them as the unit they
// joined. The same exemption already exists on the CBA menu; without it here a
// player using the ACE self interaction menu is still stuck, which is what a
// tester reported after the first fix.
//
// Self-contained on purpose. ACE evaluates this long after everything around it
// has gone out of scope, so it asks the shared gate itself rather than borrowing
// _c2Cond, as the Command View condition below also does.
private _opsCond = {
    private _hasItem = [
        [MOD(MIL_C2ISTAR), "c2_item"] call ALIVE_fnc_C2ISTAR,
        [MOD(MIL_C2ISTAR), "c2_item_custom"] call ALIVE_fnc_C2ISTAR,
        ["ALIVE_Tablet"]
    ] call ALIVE_fnc_playerHasAccessItems
    && {[MOD(MIL_C2ISTAR), player] call ALIVE_fnc_playerHasAccessRole};

    private _joinActive = false;
    if (!isNil "ALIVE_SUP_COMMAND") then {
        private _joinState = [ALIVE_SUP_COMMAND,"commandState"] call ALIVE_fnc_SCOM;
        if (!isNil "_joinState") then {
            private _flag = [_joinState,"opsGroupInstantJoin",false] call ALiVE_fnc_hashGet;
            if (_flag isEqualType false) then { _joinActive = _flag };
        };
    };

    _hasItem || _joinActive
};

private _action = [
    "C2_Operations",
    localize "STR_ALIVE_C2_MENU_OPERATIONS",
    QMENUICON2(c2,ops),
    {["OPEN_OPS",[]] call ALIVE_fnc_SCOMTabletOnAction},
    _opsCond
] call ace_interact_menu_fnc_createAction;

[player, 1, _menupath, _action] call ace_interact_menu_fnc_addActionToObject;

// Command View toggle item — only surfaces when the mission-maker opted
// in via copCommandViewEnabled AND the player carries a c2_item. The
// in-game HUD label rendered by COPRender provides ON/OFF feedback so a
// static menu label is sufficient. Condition asks the shared gate itself
// rather than re-using `_c2Cond`, which goes out of scope before ACE
// evaluates the condition.
private _cvCond = {
    (missionNamespace getVariable ["ALIVE_COP_CommandViewEnabled", false])
    && {
        [
            [MOD(MIL_C2ISTAR), "c2_item"] call ALIVE_fnc_C2ISTAR,
            [MOD(MIL_C2ISTAR), "c2_item_custom"] call ALIVE_fnc_C2ISTAR,
            ["ALIVE_Tablet"]
        ] call ALIVE_fnc_playerHasAccessItems
    }
    && {[MOD(MIL_C2ISTAR), player] call ALIVE_fnc_playerHasAccessRole}
};
private _action = [
    "C2_CommandView",
    localize "STR_ALIVE_C2_MENU_COMMAND_VIEW",
    QMENUICON2(c2,ops),
    {
        ALIVE_COP_CommandViewOn = !(missionNamespace getVariable ["ALIVE_COP_CommandViewOn", false]);
    },
    _cvCond
] call ace_interact_menu_fnc_createAction;

[player, 1, _menupath, _action] call ace_interact_menu_fnc_addActionToObject;


// ##### Entries the ALiVE menu has that this menu lacked (#1180) ##### //
// Each one mirrors its entry in mil_c2istar/fnc_C2MenuDef.sqf: the same action and the same test of who sees it.
// ACE has no greyed-out state, so an entry the ALiVE menu shows disabled is hidden here instead. The conditions
// spell out the access test themselves for the reason given at Operations above.

// Commander's Picture: the Intel tablet opened on its Commander's Picture page, unless the mission maker turned it off
private _action = [
    "C2_CommanderPicture",
    localize "STR_ALIVE_C2ISTAR_COMMANDER_PICTURE",
    QMENUICON2(c2,intel),
    {["OPEN_COMMANDER",[]] call ALIVE_fnc_SCOMTabletOnAction},
    {
        ((missionNamespace getVariable ["ALiVE_c2istar_commanderPicture", "READ"]) != "OFF")
        && {[[MOD(MIL_C2ISTAR), "c2_item"] call ALIVE_fnc_C2ISTAR, [MOD(MIL_C2ISTAR), "c2_item_custom"] call ALIVE_fnc_C2ISTAR, ["ALIVE_Tablet"]] call ALIVE_fnc_playerHasAccessItems}
        && {[MOD(MIL_C2ISTAR), player] call ALIVE_fnc_playerHasAccessRole}
    }
] call ace_interact_menu_fnc_createAction;

[player, 1, _menupath, _action] call ace_interact_menu_fnc_addActionToObject;

// Hold Until Go: start the war while the commanders hold. An admin, the host or the player in singleplayer, with or
// without the C2ISTAR items, as on the ALiVE menu; the server checks the same
private _action = [
    "C2_StartWar",
    localize "STR_ALIVE_SCOM_CMD_WARGO",
    QMENUICON2(c2,ops),
    {["startWar", [player]] call ALiVE_fnc_playerOrders},
    {(missionNamespace getVariable ["ALiVE_OPCOM_held", false]) && {!isMultiplayer || {isServer} || {(call BIS_fnc_admin) > 0}}}
] call ace_interact_menu_fnc_createAction;

[player, 1, _menupath, _action] call ace_interact_menu_fnc_addActionToObject;

// Request CAS from the Air Component Commander: click the target on the map and the server hands it to the
// commander that flies for the player's side. Shown when the mission has one. Same code as the ALiVE menu entry
private _action = [
    "C2_RequestCAS",
    localize "STR_ALIVE_C2_MENU_CAS",
    QMENUICON(cs),
    {
        openMap [true, false];
        [] spawn {
            private _t = diag_tickTime + 3;
            waitUntil { sleep 0.1; visibleMap || {diag_tickTime > _t} };
            if (!visibleMap) exitWith { hint "The map didn't open, so no air support was requested." };
            hint "Click the map where you want close air support.";
            if (!isNil "ALiVE_ATO_casClickEH") then { removeMissionEventHandler ["MapSingleClick", ALiVE_ATO_casClickEH] };
            ALiVE_ATO_casClickEH = addMissionEventHandler ["MapSingleClick", {
                params ["", "_pos"];
                removeMissionEventHandler ["MapSingleClick", _thisEventHandler];
                ALiVE_ATO_casClickEH = nil;
                private _macc = (entities "Module_F") select { (typeOf _x) isEqualTo "ALiVE_mil_ato" };
                if (_macc isNotEqualTo []) then {
                    [_macc select 0, "playerRequest", [player, "CAS", _pos]] remoteExec ["ALiVE_fnc_ATOKernel", 2];
                    hint format ["Close air support requested at grid %1.", mapGridPosition _pos];
                };
            }];
            waitUntil { sleep 0.2; !visibleMap };
            if (!isNil "ALiVE_ATO_casClickEH") then { removeMissionEventHandler ["MapSingleClick", ALiVE_ATO_casClickEH]; ALiVE_ATO_casClickEH = nil };
        };
    },
    {
        (((entities "Module_F") findIf { (typeOf _x) isEqualTo "ALiVE_mil_ato" }) > -1)
        && {[[MOD(MIL_C2ISTAR), "c2_item"] call ALIVE_fnc_C2ISTAR, [MOD(MIL_C2ISTAR), "c2_item_custom"] call ALIVE_fnc_C2ISTAR, ["ALIVE_Tablet"]] call ALIVE_fnc_playerHasAccessItems}
        && {[MOD(MIL_C2ISTAR), player] call ALIVE_fnc_playerHasAccessRole}
    }
] call ace_interact_menu_fnc_createAction;

[player, 1, _menupath, _action] call ace_interact_menu_fnc_addActionToObject;

// Move a recon OP: shown while the player has a Recon task whose observation posts aren't done
private _action = [
    "C2_MoveReconOP",
    localize "STR_ALIVE_C2_MENU_RECON_OP",
    QMENUICON2(c2,task),
    {
        openMap [true, false];
        [] spawn {
            private _t = diag_tickTime + 3;
            waitUntil { sleep 0.1; visibleMap || {diag_tickTime > _t} };
            if (!visibleMap) exitWith {};
            hint "Click the map where you want an observation post. The one nearer your click moves there.";
            if (!isNil "ALiVE_c2istar_opClickEH") then { removeMissionEventHandler ["MapSingleClick", ALiVE_c2istar_opClickEH] };
            ALiVE_c2istar_opClickEH = addMissionEventHandler ["MapSingleClick", {
                params ["", "_pos"];
                removeMissionEventHandler ["MapSingleClick", _thisEventHandler];
                ALiVE_c2istar_opClickEH = nil;
                ALiVE_c2istar_reconMoveOP = [player, _pos];
                if (isServer) then { ALiVE_c2istar_reconMoveOP call ALiVE_c2istar_fnc_reconMoveOP } else { publicVariableServer "ALiVE_c2istar_reconMoveOP" };
            }];
            waitUntil { sleep 0.2; !visibleMap };
            if (!isNil "ALiVE_c2istar_opClickEH") then { removeMissionEventHandler ["MapSingleClick", ALiVE_c2istar_opClickEH]; ALiVE_c2istar_opClickEH = nil };
        };
    },
    {
        !isNil "ALIVE_taskHandlerClient"
        && {[[MOD(MIL_C2ISTAR), "c2_item"] call ALIVE_fnc_C2ISTAR, [MOD(MIL_C2ISTAR), "c2_item_custom"] call ALIVE_fnc_C2ISTAR, ["ALIVE_Tablet"]] call ALIVE_fnc_playerHasAccessItems}
        && {[MOD(MIL_C2ISTAR), player] call ALIVE_fnc_playerHasAccessRole}
        && {
            ((([ALIVE_taskHandlerClient, "tasks", [] call ALIVE_fnc_hashCreate] call ALIVE_fnc_hashGet) select 2) findIf {
                ((_x param [9, ""]) find "-ReconObjective-Observe") > -1 && {!((_x param [6, ""]) in ["Succeeded", "Failed", "Canceled"])}
            }) > -1
        }
    }
] call ace_interact_menu_fnc_createAction;

[player, 1, _menupath, _action] call ace_interact_menu_fnc_addActionToObject;

// Whether the player's group holds an order still being worked on, read the way the ALiVE menu reads it. Kept as a
// global because ACE runs the conditions below long after this script has ended
GVAR(c2HasOrder) = {
    private _hasOrder = false;
    if !(isNil "ALIVE_taskHandlerClient") then {
        private _groupID = [format ["%1", group player], " ", "_"] call CBA_fnc_replace;
        private _tasks = [ALIVE_taskHandlerClient, "tasks"] call ALiVE_fnc_hashGet;
        if (!isNil "_tasks" && {_tasks isEqualType []} && {count _tasks > 2}) then {
            _hasOrder = ((_tasks select 1) findIf {
                ((_x find "OPORD_") == 0)
                && {(_x find _groupID) > -1}
                && {
                    private _record = [_tasks, _x, []] call ALiVE_fnc_hashGet;
                    (_record param [6, ""]) in ["Created", "Assigned"]
                }
            }) > -1;
        };
    };
    _hasOrder
};

// OPCOM Orders submenu: what #1180 calls OPCOM Taskings
private _ordersPath = +_menupath;

private _action = [
    "ALiVE_C2ISTAR_ORDERS",
    localize "STR_ALIVE_C2_MENU_ORDERS",
    QMENUICON2(c2,task),
    {},
    _c2Cond
] call ace_interact_menu_fnc_createAction;

[player, 1, _ordersPath, _action] call ace_interact_menu_fnc_addActionToObject;
_ordersPath pushBack "ALiVE_C2ISTAR_ORDERS";

{
    _x params ["_id", "_label", "_statement", "_extraCond"];
    private _action = [
        _id,
        _label,
        QMENUICON2(c2,task),
        _statement,
        compile format ["(%1) && {call %2}", _extraCond, _c2Cond]
    ] call ace_interact_menu_fnc_createAction;
    [player, 1, _ordersPath, _action] call ace_interact_menu_fnc_addActionToObject;
} forEach [
    ["C2_RequestOrder", localize "STR_ALIVE_C2_MENU_REQUEST_ORDER", {["requestOrder", [player, false]] call ALiVE_fnc_playerOrders}, "!(call ALiVE_sys_acemenu_c2HasOrder)"],
    ["C2_RequestDifferentOrder", localize "STR_ALIVE_C2_MENU_DIFFERENT_ORDER", {["requestOrder", [player, true]] call ALiVE_fnc_playerOrders}, "call ALiVE_sys_acemenu_c2HasOrder"],
    ["C2_PrepTake", localize "STR_ALIVE_C2_MENU_PREP_TAKE", {["prepAnswer", [player, "take"]] call ALiVE_fnc_playerOrders}, "missionNamespace getVariable [format ['ALiVE_prep_choicePending_%1', str side group player], false]"],
    ["C2_PrepHand", localize "STR_ALIVE_C2_MENU_PREP_HAND", {["prepAnswer", [player, "hand"]] call ALiVE_fnc_playerOrders}, "missionNamespace getVariable [format ['ALiVE_prep_choicePending_%1', str side group player], false]"],
    ["C2_PrepFinish", localize "STR_ALIVE_C2_MENU_PREP_FINISH", {["prepTiming", [player, "finish"]] call ALiVE_fnc_playerOrders}, "missionNamespace getVariable [format ['ALiVE_prep_active_%1', str side group player], false]"],
    ["C2_PrepMore", localize "STR_ALIVE_C2_MENU_PREP_MORE", {["prepTiming", [player, "more"]] call ALiVE_fnc_playerOrders}, "missionNamespace getVariable [format ['ALiVE_prep_active_%1', str side group player], false]"]
];

// The two toggles name what they will do next, as on the ALiVE menu: the label is set each time the menu opens
private _action = [
    "C2_AutoTasks",
    localize "STR_ALIVE_C2_MENU_AUTOTASKS_STOP",
    QMENUICON2(c2,task),
    {["toggleAutoPlayerTasks", []] call ALiVE_fnc_playerOrders},
    _c2Cond,
    {},
    [],
    [0,0,0],
    2,
    [false, false, false, false, false],
    {
        params ["_target", "_player", "_params", "_actionData"];
        private _autoTasks = missionNamespace getVariable ["ALiVE_c2istar_autoPlayerTasks", true];
        if !(_autoTasks isEqualType true) then { _autoTasks = true };
        _actionData set [1, [localize "STR_ALIVE_C2_MENU_AUTOTASKS_ALLOW", localize "STR_ALIVE_C2_MENU_AUTOTASKS_STOP"] select _autoTasks];
    }
] call ace_interact_menu_fnc_createAction;

[player, 1, _ordersPath, _action] call ace_interact_menu_fnc_addActionToObject;

private _action = [
    "C2_OrdersOptOut",
    localize "STR_ALIVE_C2_MENU_OPT_OUT",
    QMENUICON2(c2,task),
    {["toggleOptOut", [player]] call ALiVE_fnc_playerOrders},
    _c2Cond,
    {},
    [],
    [0,0,0],
    2,
    [false, false, false, false, false],
    {
        params ["_target", "_player", "_params", "_actionData"];
        _actionData set [1, [localize "STR_ALIVE_C2_MENU_OPT_OUT", localize "STR_ALIVE_C2_MENU_OPT_IN"] select (group player getVariable ["ALiVE_mil_c2istar_playerOrdersOptOut", false])];
    }
] call ace_interact_menu_fnc_createAction;

[player, 1, _ordersPath, _action] call ace_interact_menu_fnc_addActionToObject;

// The role the group reports to HQ, so tasks that suit it are offered first (Fitz on Discord, 9 Nov)
private _action = [
    "C2_GroupRole",
    localize "STR_ALIVE_C2_MENU_OUR_ROLE",
    QMENUICON2(c2,task),
    {},
    _c2Cond,
    {},
    [],
    [0,0,0],
    2,
    [false, false, false, false, false],
    {
        params ["_target", "_player", "_params", "_actionData"];
        _actionData set [1, localize "STR_ALIVE_C2_MENU_OUR_ROLE" + ": " + localize ("STR_ALIVE_C2_MENU_ROLE_" + toUpper (["groupRole", [group player]] call ALiVE_fnc_playerOrders))];
    }
] call ace_interact_menu_fnc_createAction;

[player, 1, _ordersPath, _action] call ace_interact_menu_fnc_addActionToObject;

private _rolePath = _ordersPath + ["C2_GroupRole"];
{
    _x params ["_id", "_label"];
    private _action = [
        "C2_GroupRole_" + _id,
        _label,
        "",
        compile format ["[""setGroupRole"", [player, %1]] call ALiVE_fnc_playerOrders", str _id],
        {true}
    ] call ace_interact_menu_fnc_createAction;
    [player, 1, _rolePath, _action] call ace_interact_menu_fnc_addActionToObject;
} forEach [["auto", localize "STR_ALIVE_C2_MENU_ROLE_AUTO"], ["infantry", localize "STR_ALIVE_C2_MENU_ROLE_INFANTRY"], ["recon", localize "STR_ALIVE_C2_MENU_ROLE_RECON"], ["engineers", localize "STR_ALIVE_C2_MENU_ROLE_ENGINEERS"], ["guncrew", localize "STR_ALIVE_C2_MENU_ROLE_GUNCREW"], ["armour", localize "STR_ALIVE_C2_MENU_ROLE_ARMOUR"], ["mechanised", localize "STR_ALIVE_C2_MENU_ROLE_MECHANISED"], ["air", localize "STR_ALIVE_C2_MENU_ROLE_AIR"]];

// OPCOM Stance submenu: only when the mission has an OPCOM and the mission maker allowed stance changes
private _stancePath = +_menupath;

private _action = [
    "ALiVE_C2ISTAR_STANCE",
    localize "STR_ALIVE_C2_MENU_STANCE",
    QMENUICON2(c2,ops),
    {},
    {
        ([QMOD(MIL_OPCOM)] call ALiVE_fnc_isModuleAvailable)
        && {missionNamespace getVariable ["ALIVE_OPCOM_StanceControlEnabled", false]}
        && {[[MOD(MIL_C2ISTAR), "c2_item"] call ALIVE_fnc_C2ISTAR, [MOD(MIL_C2ISTAR), "c2_item_custom"] call ALIVE_fnc_C2ISTAR, ["ALIVE_Tablet"]] call ALIVE_fnc_playerHasAccessItems}
        && {[MOD(MIL_C2ISTAR), player] call ALIVE_fnc_playerHasAccessRole}
    }
] call ace_interact_menu_fnc_createAction;

[player, 1, _stancePath, _action] call ace_interact_menu_fnc_addActionToObject;
_stancePath pushBack "ALiVE_C2ISTAR_STANCE";

{
    _x params ["_stance", "_label"];
    private _action = [
        "C2_Stance_" + _stance,
        _label,
        QMENUICON2(c2,ops),
        compile format ["['changeStance', [player, '%1']] call ALiVE_fnc_playerOrders", _stance],
        _c2Cond
    ] call ace_interact_menu_fnc_createAction;
    [player, 1, _stancePath, _action] call ace_interact_menu_fnc_addActionToObject;
} forEach [
    ["invasion", localize "STR_ALIVE_OPT_OFFENSIVE_INVASION"],
    ["occupation", localize "STR_ALIVE_OPT_DEFENSIVE_OCCUPATION"],
    ["asymmetric", localize "STR_ALIVE_OPT_INSURGENCY_ASYMMETRIC"],
    ["dugin", localize "STR_ALIVE_OPT_STATIC_DEFENCE_DUG_IN"],
    ["assault", localize "STR_ALIVE_OPT_FOCUSED_ASSAULT"],
    ["frontline", localize "STR_ALIVE_OPT_FRONTLINE"]
];


// ##### Start of Reporting submenu section ##### //

// Add "Reporting" menu under "C2" //
private _menu = "ALiVE_C2ISTAR_REP";

private _action = [
    _menu,
    localize "STR_ALIVE_C2_MENU_REPORTING",
    QMENUICON2(c2,rep),
    {},
    _c2Cond
] call ace_interact_menu_fnc_createAction;

[player, 1, _menupath, _action] call ace_interact_menu_fnc_addActionToObject;

// Populate local path var with path of this component //
_menupath pushBack _menu;

// SITREP item //
private _action = [
    "C2_SITREP",
    localize "STR_ALIVE_C2_MENU_SEND_SITREP",
    QMENUICON2(c2,rep),
    {["situation"] call ALiVE_fnc_aceMenu_repDialog},
    _c2Cond
] call ace_interact_menu_fnc_createAction;

[player, 1, _menupath, _action] call ace_interact_menu_fnc_addActionToObject;

// Request SITREP from HQ by radio: shown when map intel needs a radio or the COP is off, as on the ALiVE menu;
// the server checks the radio and the five minute wait
private _action = [
    "C2_SITREPASK",
    localize "STR_ALIVE_C2_MENU_REQUEST_SITREP",
    QMENUICON2(c2,rep),
    {
        ALiVE_c2istar_sitrepAsk = player;
        if (isServer) then { [player] call ALiVE_c2istar_fnc_sitrepRequest } else { publicVariableServer "ALiVE_c2istar_sitrepAsk" };
    },
    {
        ((missionNamespace getVariable ["ALIVE_militaryIntelNeedsRadio", false]) || {!(missionNamespace getVariable ["ALIVE_COP_ACTIVE", false])})
        && {[[MOD(MIL_C2ISTAR), "c2_item"] call ALIVE_fnc_C2ISTAR, [MOD(MIL_C2ISTAR), "c2_item_custom"] call ALIVE_fnc_C2ISTAR, ["ALIVE_Tablet"]] call ALIVE_fnc_playerHasAccessItems}
        && {[MOD(MIL_C2ISTAR), player] call ALIVE_fnc_playerHasAccessRole}
    }
] call ace_interact_menu_fnc_createAction;

[player, 1, _menupath, _action] call ace_interact_menu_fnc_addActionToObject;

// PATROLREP item //
private _action = [
    "C2_PATREP",
    localize "STR_ALIVE_C2_MENU_SEND_PATROLREP",
    QMENUICON2(c2,rep),
    {["patrol"] call ALiVE_fnc_aceMenu_repDialog},
    _c2Cond
] call ace_interact_menu_fnc_createAction;

[player, 1, _menupath, _action] call ace_interact_menu_fnc_addActionToObject;

// ##### End of Reporting submenu section ##### //
