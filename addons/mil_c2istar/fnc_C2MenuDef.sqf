#include "\x\alive\addons\mil_c2istar\script_component.hpp"
#include "\a3\editor_f\Data\Scripts\dikCodes.h"

SCRIPT(C2MenuDef);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_C2MenuDef
Description:
This function controls the View portion

Parameters:
Object - The object to attach the menu too
Array - The menu parameters

Returns:
Array - Returns the menu definitions for FlexiMenu

Examples:
(begin example)
// initialise main menu
[
    "player",
    [221,[false,false,false]],
    -9500,
    ["call ALIVE_fnc_vdistMenuDef","main"]
] call CBA_fnc_flexiMenu_Add;
(end)

See Also:
- <ALIVE_fnc_C2ISTAR>
- CBA_fnc_flexiMenu_Add

Author:
ARJay
Jman
Peer reviewed:
nil
---------------------------------------------------------------------------- */

private ["_menuDef","_target","_params","_menuName","_menuRsc","_menus","_result","_otherResult","_csResult"];
// _this==[_target, _menuNameOrParams]

PARAMS_2(_target,_params);

_menuName = "";
_menuRsc = "popup";

// Shared access-item gate (ALIVE_fnc_playerHasAccessItems): expands Access Item
// Categories from CfgALiVEC2ISTARAccessItems + the free-text custom classnames,
// then matches one player pool. The same gate backs the standalone flexiMenu and
// ACE self-interaction entries, so every entry point agrees on who has access.
_result = ([
    [MOD(MIL_C2ISTAR),"c2_item"] call ALIVE_fnc_C2ISTAR,
    [MOD(MIL_C2ISTAR),"c2_item_custom"] call ALIVE_fnc_C2ISTAR,
    ["ALIVE_Tablet"]
] call ALIVE_fnc_playerHasAccessItems) && {[MOD(MIL_C2ISTAR), player, true, localize "STR_ALIVE_C2ISTAR", true] call ALIVE_fnc_playerHasAccessRole};

_otherResult = false;
_csResult = false;

// A player who has instant joined another unit IS that unit now, and the unit
// they joined is not carrying the tablet that got them there. The gate above
// therefore hides every commander entry from them, including Operations, which
// is the only place an active join can be ended. They are left as the unit they
// joined with no way back.
//
// While a join is active, the honest answer to "should this player have
// Operations" is that they already do: they are in the middle of using it. So
// let that ONE entry through. Nothing else is opened, because nothing else is
// needed to undo this, and the tablet requirement is otherwise the point.
//
// Read exactly the way the death handler reads it (sup_command/fnc_SCOM.sqf:494).
private _joinActive = false;
private _joinDiag = "no ALIVE_SUP_COMMAND";     // DIAG-STRIP (#989)
if (!isNil "ALIVE_SUP_COMMAND") then {
    private _joinState = [ALIVE_SUP_COMMAND,"commandState"] call ALIVE_fnc_SCOM;
    if (isNil "_joinState") then {
        _joinDiag = "commandState nil";          // DIAG-STRIP (#989)
    } else {
        _joinActive = [_joinState,"opsGroupInstantJoin",false] call ALiVE_fnc_hashGet;
        _joinDiag = format ["flag=%1 (%2)", _joinActive, typeName _joinActive];   // DIAG-STRIP (#989)
        if !(_joinActive isEqualType false) then {_joinActive = false};
    };
};

if ([QMOD(SUP_PLAYER_RESUPPLY)] call ALiVE_fnc_isModuleAvailable) then {
    // or standing at a Logistics Hub the player may collect at (#1091)
    _otherResult = (([
        [MOD(SUP_PLAYER_RESUPPLY),"pr_item"] call ALIVE_fnc_PR,
        [MOD(SUP_PLAYER_RESUPPLY),"pr_item_custom"] call ALIVE_fnc_PR,
        ["ALIVE_Tablet"]
    ] call ALIVE_fnc_playerHasAccessItems) && {[MOD(SUP_PLAYER_RESUPPLY), player, true, localize "STR_ALIVE_PR", true] call ALIVE_fnc_playerHasAccessRole}) || {!isNil "ALiVE_hub_list" && {["mayCollect", [player, ["nearHub", [player]] call ALIVE_fnc_hub]] call ALIVE_fnc_hub}};
};

// Tests NEO_radioLogic rather than scanning for the Combat Support module. That
// scan is what failed in #958, which hid this entry on a dedicated server while
// it worked on a listen host, and 157c46bc swapped it for this test.
//
// This comment used to explain the failure by saying Combat Support is
// isGlobal = 2, so its logic never reaches a dedicated client. That is wrong, and
// backwards. isGlobal controls where a module FUNCTION executes, not whether its
// logic exists on a machine: 0 server only, 1 global, 2 persistent global (Biki,
// "Modules", Creating the Module Config). 2 is MORE global than 1.
//
// Measured on 2026-09-22 on a dedicated server with a client joined over the
// network: 40 module logics were present on that client, the isGlobal = 2 ones
// among them, and isModuleAvailable(SUP_COMBATSUPPORT) returned true both at the
// instant a menu is built and later. An issue was raised against the ACE menu on
// the strength of the old sentence and withdrawn once it was tested.
//
// So why the scan failed in #958 is still not established. It was not this.
// Testing NEO_radioLogic is sound either way: it is the Combat Support client
// logic and this branch reads its settings, so it checks the thing it needs.
if (!isNil "NEO_radioLogic") then {
    _csResult = [
        NEO_radioLogic getVariable ["combatsupport_item","LaserDesignators"],
        NEO_radioLogic getVariable ["combatsupport_item_custom",""],
        // the Combat Support Tablet (ALIVE_Tablet) always grants access, matching C2ISTAR / Player Resupply
        ["ALIVE_Tablet"]
    ] call ALIVE_fnc_playerHasAccessItems;
};

if (typeName _params == typeName []) then {
    if (count _params < 1) exitWith {["Error: Invalid params: %1, %2", _this, __FILE__] call ALiVE_fnc_dump;};
    _menuName = _params select 0;
    _menuRsc = if (count _params > 1) then {_params select 1} else {_menuRsc};
} else {
    _menuName = _params;
};

// DIAG-STRIP (#989): reports what the menu sees AT THE MOMENT IT DECIDES, which a
// console reading cannot, because that samples a different instant. It also answers
// the prior question: if NO line appears when the menu is opened as the joined unit,
// this function is not being re-run and no condition inside it can matter.
// Gate: ALiVE_mil_c2istar_debug = true.
if (!isNil "ALiVE_mil_c2istar_debug" && {ALiVE_mil_c2istar_debug}) then {
    ["C2MENU DIAG-STRIP (#989): menu=%1 tabletResult=%2 joinActive=%3 (%4) playerIs=%5",
        _menuName, _result, _joinActive, _joinDiag, typeOf player] call ALiVE_fnc_dump;
};
//-----------------------------------------------------------------------------
/*
        ["Menu Caption", "flexiMenu resource dialog", "optional icon folder", menuStayOpenUponSelect],
        [
            ["caption",
                "action",
                "icon",
                "tooltip",
                {"submenu"|["menuName", "", {0|1} (optional - use embedded list menu)]},
                -1 (shortcut DIK code),
                {0|1/"0"|"1"/false|true} (enabled),
                {-1|0|1/"-1"|"0"|"1"/false|true} (visible)
            ],
             ...
*/
_menus =
[
    [
        ["main", "ALiVE", _menuRsc],
        [
            [localize "STR_ALIVE_C2ISTAR_COMMANDER" + " >",
                "",
                "",
                localize "STR_ALIVE_C2ISTAR_COMMENT",
                ["call ALiVE_fnc_C2MenuDef", "C2ISTAR", 1],
                -1,
                true,
                // Also shown mid-join. Operations is the only way to end an instant
                // join, and it lives behind this entry, so opening it up further in
                // is no use while the door itself is shut. The unit a player takes
                // over carries none of the three items tested here, so all three
                // read false and the way back disappears with them. Traced in a
                // reporter's log: as the joined unit the menu was built as "main"
                // twice and never once as "C2ISTAR", so the entry below was never
                // even reached. See _joinActive above.
                _result || _csResult || _otherResult || _joinActive
            ]
        ]
    ]
];

if (_menuName == "C2ISTAR") then {
        _menus set [count _menus,
        [
            // the style it was asked for: reopened on its own from a tablet (ALiVE_c2istar_fnc_backToMenu) it is
            // alive_flexiMenu_rscPopup, the ALiVE menu's own look, not CBA's default "popup" (Jman 19 Oct)
            ["C2ISTAR", localize "STR_ALIVE_C2ISTAR", _menuRsc],
            [

                ["Personnel",
                    {["OPEN",[]] call ALIVE_fnc_GMTabletOnAction},
                    "",
                    localize "STR_ALIVE_GM_COMMENT",
                     "",
                     -1,
                     true,
                     _result
                ],
                ["Intel",
                    {["OPEN_INTEL",[]] call ALIVE_fnc_SCOMTabletOnAction},
                    "",
                    localize "STR_ALIVE_SCOM_INTEL_COMMENT",
                     "",
                     -1,
                     true,
                     _result
                ],
                // the Intel tablet opened on the Commander's Picture page, unless the mission maker has turned it off
                [localize "STR_ALIVE_C2ISTAR_COMMANDER_PICTURE",
                    {["OPEN_COMMANDER",[]] call ALIVE_fnc_SCOMTabletOnAction},
                    "",
                    localize "STR_ALIVE_C2ISTAR_COMMANDER_PICTURE_MENU_COMMENT",
                     "",
                     -1,
                     true,
                     _result && {(missionNamespace getVariable ["ALiVE_c2istar_commanderPicture", "READ"]) != "OFF"}
                ],
                // Hold Until Go: Start the war for an admin, the host or the player in singleplayer while the
                // commanders hold, whatever the Commander's Picture setting (the server checks the same)
                [localize "STR_ALIVE_SCOM_CMD_WARGO",
                    {["startWar", [player]] call ALiVE_fnc_playerOrders},
                    "",
                    localize "STR_ALIVE_SCOM_CMD_WARGO_COMMENT",
                     "",
                     -1,
                     true,
                     (missionNamespace getVariable ["ALiVE_OPCOM_held", false]) && {!isMultiplayer || {isServer} || {(call BIS_fnc_admin) > 0}}
                ],
                ["Logistics",
                    {["OPEN",[]] call ALIVE_fnc_PRTabletOnAction},
                    "",
                    localize "STR_ALIVE_PR_COMMENT",
                     "",
                     -1,
                     (MOD(Require) getVariable [format["ALIVE_MIL_LOG_AVAIL_%1", (side group player)], false]),
                     [QMOD(SUP_PLAYER_RESUPPLY)] call ALiVE_fnc_isModuleAvailable && {_otherResult}
                ],
                ["Tasks",

                    {["OPEN",[]] call ALIVE_fnc_C2TabletOnAction},
                    "",
                    localize "STR_ALIVE_C2ISTAR_COMMENT",
                     "",
                     -1,
                     true,
                     _result
                ],
                // Ask the Air Component Commander for close air support (A. Ares and Javen on Discord, 21 Oct): click the
                // target on the map and the server hands it to the commander that flies for your side. Shown when the
                // mission has one; the side hears it acknowledged or turned down on the radio.
                ["Request CAS",
                    {
                        openMap [true, false];
                        // armed only once the map is open, and gone when it closes: an ordinary click later is just a click.
                        // A mission event handler, not onMapSingleClick, which the admin teleport takes over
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
                    "",
                    "Ask the Air Component Commander for close air support where you click on the map",
                     "",
                     -1,
                     true,
                     _result && {((entities "Module_F") findIf { (typeOf _x) isEqualTo "ALiVE_mil_ato" }) > -1}
                ],
                // Move an observation post of the player's Recon task to a spot of his own (Will501 on Discord, 29 Oct):
                // the OP nearer the click moves there, once the server has checked the spot. Shown while the player has
                // a Recon task whose OPs aren't done
                ["Move a recon OP",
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
                    "",
                    "Click the map to move the nearer observation post of your Recon task",
                     "",
                     -1,
                     true,
                     _result && {!isNil "ALIVE_taskHandlerClient"} && {
                        ((([ALIVE_taskHandlerClient, "tasks", [] call ALIVE_fnc_hashCreate] call ALIVE_fnc_hashGet) select 2) findIf {
                            ((_x param [9, ""]) find "-ReconObjective-Observe") > -1 && {!((_x param [6, ""]) in ["Succeeded", "Failed", "Canceled"])}
                        }) > -1
                     }
                ],
                [
                    // Caption reflects current state — flexi menu re-runs
                    // C2MenuDef on each open, so the label flips correctly
                    // after a toggle.
                    if (missionNamespace getVariable ["ALIVE_COP_CommandViewOn", false])
                        then {localize "STR_ALIVE_C2ISTAR_COP_COMMAND_VIEW_MENU_ON"}
                        else {localize "STR_ALIVE_C2ISTAR_COP_COMMAND_VIEW_MENU_OFF"},
                    {
                        ALIVE_COP_CommandViewOn = !(missionNamespace getVariable ["ALIVE_COP_CommandViewOn", false]);
                    },
                    "",
                    localize "STR_ALIVE_C2ISTAR_COP_COMMAND_VIEW_COMMENT",
                     "",
                     -1,
                     true,
                     // Visible only when the mission-maker opted in via the
                     // Eden attribute AND the player carries a c2_item.
                     (missionNamespace getVariable ["ALIVE_COP_CommandViewEnabled", false]) && {_result}
                ],
                ["OPCOM Orders >",
                    "",
                    "",
                    "Manage automatic OPCOM tasking for your player group.",
                    ["call ALiVE_fnc_C2MenuDef", "C2_PLAYER_ORDERS", 1],
                     -1,
                     true,
                     _result
                ],
                ["OPCOM Stance >",
                    "",
                    "",
                    "Change your side's OPCOM stance at runtime.",
                    ["call ALiVE_fnc_C2MenuDef", "C2_OPCOM_STANCE", 1],
                     -1,
                     true,
                     // Visible only when an OPCOM module exists, the
                     // mission-maker opted in via the Eden attribute AND the
                     // player carries a c2_item.
                     ([QMOD(MIL_OPCOM)] call ALiVE_fnc_isModuleAvailable) && {missionNamespace getVariable ["ALIVE_OPCOM_StanceControlEnabled", false]} && {_result}
                ],
                ["Operations",
                    {["OPEN_OPS",[]] call ALIVE_fnc_SCOMTabletOnAction},
                    "",
                    localize "STR_ALIVE_SCOM_OPS_COMMENT",
                     "",
                     -1,
                     true,
                     // Also shown mid-join, so the player can get back to their
                     // own body. See _joinActive above.
                     _result || _joinActive
                ],
                ["Combat Support",
                    {["radio"] call ALIVE_fnc_radioAction},
                    "",
                    localize "STR_ALIVE_CS_COMMENT",
                     "",
                     -1,
                     true,
                     (!isNil "NEO_radioLogic") && {_csResult} && {[NEO_radioLogic, player, true, localize "STR_ALIVE_COMBATSUPPORT", true] call ALIVE_fnc_playerHasAccessRole} && {call ALIVE_fnc_combatSupportIsOperator}
                ],
                // Ask HQ for a SITREP by radio (Fitz on Discord, 9 Nov). Shown when map intel needs a radio or the
                // COP is off; the server checks the radio and the 5 minute wait, and answers after a short delay
                ["Request SITREP from HQ",
                    {
                        ALiVE_c2istar_sitrepAsk = player;
                        if (isServer) then { [player] call ALiVE_c2istar_fnc_sitrepRequest } else { publicVariableServer "ALiVE_c2istar_sitrepAsk" };
                    },
                    "",
                    "Ask HQ by radio for the enemy reported near you",
                    "",
                     -1,
                     true,
                     _result && {(missionNamespace getVariable ["ALIVE_militaryIntelNeedsRadio", false]) || {!(missionNamespace getVariable ["ALIVE_COP_ACTIVE", false])}}
                ],
                ["Send SITREP",
                    {
                        ["RscDisplayALIVESITREP"] call ALiVE_fnc_tabletOpen;
                    },
                    "",
                    "",
                    "",
                     -1,
                     true,
                     _result
                ],
                ["Send PATROLREP",
                    {
                        ["RscDisplayALIVEPATROLREP"] call ALiVE_fnc_tabletOpen;
                    },
                    "",
                    "",
                    "",
                     -1,
                     true,
                     _result
                ]
            ]
        ]
    ];
};

if (_menuName == "C2_PLAYER_ORDERS") then {
        private _optedOut = group player getVariable [QGVAR(playerOrdersOptOut), false];
        private _toggleLabel = if (_optedOut) then {"Opt In to OPCOM Orders"} else {"Opt Out of OPCOM Orders"};

        // Whether tasks arrive unasked at all, for everyone, as set on the module and
        // changeable here. Reads the live value rather than the module attribute so it
        // shows what is true now, including a change someone else just made.
        private _autoTasks = true;
        if (!isNil "ALiVE_c2istar_autoPlayerTasks") then { _autoTasks = ALiVE_c2istar_autoPlayerTasks };
        // Belt and braces: anything that is not a plain yes or no reads as on, so the
        // menu never shows the wrong thing because of how the setting arrived.
        if !(_autoTasks isEqualType true) then { _autoTasks = true };
        private _autoTasksLabel = if (_autoTasks) then {"Stop Automatic Tasks (all players)"} else {"Allow Automatic Tasks (all players)"};

        // Whether this group already has an order on the go, so only the entry that can
        // actually do something is offered.
        //
        // Asking for a new order while holding one did nothing but explain itself
        // afterwards, and asking for a different one without holding anything did nothing
        // at all. Both stayed selectable, so both read as broken.
        //
        // Read from the copy of the task list this machine already keeps, which the server
        // keeps in step as tasks are created, changed and removed. Nothing new has to be
        // sent and there is no separate flag to fall out of date. Orders are named after
        // the group they belong to, which is how one is told from another player's.
        private _hasOrder = false;

        if !(isNil "ALIVE_taskHandlerClient") then {
            private _groupID = [format ["%1", group player], " ", "_"] call CBA_fnc_replace;
            private _tasks = [ALIVE_taskHandlerClient, "tasks"] call ALiVE_fnc_hashGet;

            if (!isNil "_tasks" && {_tasks isEqualType []} && {count _tasks > 2}) then {
                _hasOrder = ((_tasks select 1) findIf {
                    ((_x find "OPORD_") == 0)
                    && {(_x find _groupID) > -1}
                    && {
                        // Finished, given up on or cancelled orders stay in the list, so
                        // only one still being worked on counts.
                        private _record = [_tasks, _x, []] call ALiVE_fnc_hashGet;
                        (_record param [6, ""]) in ["Created", "Assigned"]
                    }
                }) > -1;
            };
        };

        _menus set [count _menus,
        [
            ["C2_PLAYER_ORDERS", "OPCOM Orders", "popup"],
            [
                ["Request Order",
                    {["requestOrder", [player, false]] call ALiVE_fnc_playerOrders},
                    "",
                    "Ask OPCOM for a new task for your player group.",
                    "",
                    -1,
                    !_hasOrder,
                    _result
                ],
                ["Request Different Order",
                    {["requestOrder", [player, true]] call ALiVE_fnc_playerOrders},
                    "",
                    "Cancel the current group order and ask OPCOM for a different one.",
                    "",
                    -1,
                    _hasOrder,
                    _result
                ],
                // Choice After Recon (Will501 on Discord, 22 Oct): only while the commander is waiting for the answer
                ["Take the Targets Ourselves",
                    {["prepAnswer", [player, "take"]] call ALiVE_fnc_playerOrders},
                    "",
                    "Your side deals with what the recon found, with further preparation tasks against any vehicles and emplacements. The attack waits for them.",
                    "",
                    -1,
                    missionNamespace getVariable [format ["ALiVE_prep_choicePending_%1", str side group player], false],
                    _result
                ],
                ["Hand the Targets to the Commander",
                    {["prepAnswer", [player, "hand"]] call ALiVE_fnc_playerOrders},
                    "",
                    "The commander sends its own units against what the recon found, where it has any in reach. Stay in overwatch.",
                    "",
                    -1,
                    missionNamespace getVariable [format ["ALiVE_prep_choicePending_%1", str side group player], false],
                    _result
                ],
                // Players Can Call the Timing (#1232): only while their side's preparations are under way
                ["Finish Preparations Now",
                    {["prepTiming", [player, "finish"]] call ALiVE_fnc_playerOrders},
                    "",
                    "Tell the commander the preparations are done. The assault goes ahead now and any preparation tasks still open are cancelled.",
                    "",
                    -1,
                    missionNamespace getVariable [format ["ALiVE_prep_active_%1", str side group player], false],
                    _result
                ],
                ["Ask for More Time",
                    {["prepTiming", [player, "more"]] call ALiVE_fnc_playerOrders},
                    "",
                    "Ask the commander to hold the assault longer while you finish the preparation tasks. Up to twice for each objective.",
                    "",
                    -1,
                    missionNamespace getVariable [format ["ALiVE_prep_active_%1", str side group player], false],
                    _result
                ],
                [_autoTasksLabel,
                    {["toggleAutoPlayerTasks", []] call ALiVE_fnc_playerOrders},
                    "",
                    "Turn off every task that arrives without being asked for, for every player on every side. Orders you request from this menu still work.",
                    "",
                    -1,
                    true,
                    _result
                ],
                [_toggleLabel,
                    {["toggleOptOut", [player]] call ALiVE_fnc_playerOrders},
                    "",
                    "Toggle whether your group receives automatic OPCOM orders, preparation tasks included.",
                    "",
                    -1,
                    true,
                    _result
                ],
                [format ["Our Role: %1 >", ["groupRole", [group player]] call ALiVE_fnc_playerOrders],
                    "",
                    "",
                    "Tell HQ what your group is, so tasks that suit it are offered first.",
                    ["call ALiVE_fnc_C2MenuDef", "C2_GROUP_ROLE", 1],
                    -1,
                    true,
                    _result
                ]
            ]
        ]
    ];
};

// The role a player group reports to HQ (Fitz on Discord, 9 Nov): tasks that suit it are offered first
if (_menuName == "C2_GROUP_ROLE") then {
        private _roleItems = [
            ["Worked Out From What We Crew", "auto", "HQ works out your role from the vehicles your players crew: gun crew, air, armour, mechanised, else infantry."],
            ["Infantry", "infantry", "No preference: any task."],
            ["Recon", "recon", "Recon, wiretaps, lasing, high value targets and sabotage first."],
            ["Engineers", "engineers", "IED clearance, demolition and repairs first."],
            ["Gun Crew", "guncrew", "Fire missions first, when your group crews a gun."],
            ["Armour", "armour", "Destroying vehicles, assaults and convoy escort first."],
            ["Mechanised", "mechanised", "Assaults, captures, defence and convoy escort first."],
            ["Air", "air", "Close air support, SEAD, air strikes, air defence, transport and rescue first."]
        ];
        _menus set [count _menus,
        [
            ["C2_GROUP_ROLE", "Our Role", "popup"],
            _roleItems apply {
                [_x select 0,
                    compile format ["[""setGroupRole"", [player, %1]] call ALiVE_fnc_playerOrders", str (_x select 1)],
                    "",
                    _x select 2,
                    "",
                    -1,
                    true,
                    _result
                ]
            }
        ]
    ];
};

if (_menuName == "C2_OPCOM_STANCE") then {
        _menus set [count _menus,
        [
            ["C2_OPCOM_STANCE", "OPCOM Stance", "popup"],
            [
                ["Offensive (Invasion)",
                    {["changeStance", [player, "invasion"]] call ALiVE_fnc_playerOrders},
                    "",
                    "OPCOM advances objective by objective from its start point, massing forces forward.",
                    "",
                    -1,
                    true,
                    _result
                ],
                ["Defensive (Occupation)",
                    {["changeStance", [player, "occupation"]] call ALiVE_fnc_playerOrders},
                    "",
                    "OPCOM spreads out to hold and defend its objectives rather than push forward.",
                    "",
                    -1,
                    true,
                    _result
                ],
                ["Insurgency (Asymmetric)",
                    {["changeStance", [player, "asymmetric"]] call ALiVE_fnc_playerOrders},
                    "",
                    "OPCOM fights as an insurgency - recruitment, ambushes, IEDs and hidden installations.",
                    "",
                    -1,
                    true,
                    _result
                ],
                ["Static Defence (Dug In)",
                    {["changeStance", [player, "dugin"]] call ALiVE_fnc_playerOrders},
                    "",
                    "OPCOM holds the objectives it has and takes no more. Vehicles stay parked, and groups from other objectives answer an attack and go back.",
                    "",
                    -1,
                    true,
                    _result
                ],
                ["Focused Assault",
                    {["changeStance", [player, "assault"]] call ALiVE_fnc_playerOrders},
                    "",
                    "OPCOM takes one objective at a time, most important first, sending a fresh wave at it every Wave Interval minutes until it falls.",
                    "",
                    -1,
                    true,
                    _result
                ]
            ]
        ]
    ];
};

//-----------------------------------------------------------------------------
// Normalize CBA flexiMenu code-block actions to the string form required by
// buttonSetAction (CBA fnc_list.sqf / fnc_menu.sqf passes the action slot
// straight through, which strictly needs STRING).
_menus call ALiVE_fnc_normalizeFlexiMenuActions;

_menuDef = [];
{
    if (_x select 0 select 0 == _menuName) exitWith {_menuDef = _x};
} forEach _menus;

if (count _menuDef == 0) then {
    hintC format ["Error: Menu not found: %1\n%2\n%3", str _menuName, if (_menuName == "") then {_this}else{""}, __FILE__];
    ["Error: Menu not found: %1, %2, %3", str _menuName, _this, __FILE__] call ALiVE_fnc_dump;
};

_menuDef // return value

