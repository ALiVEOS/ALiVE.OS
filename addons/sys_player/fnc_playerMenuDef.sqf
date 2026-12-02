#include "\x\alive\addons\sys_player\script_component.hpp"
#include "\a3\editor_f\Data\Scripts\dikCodes.h"

SCRIPT(playerMenuDef);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_playerMenuDef
Description:
This function controls the View portion of player.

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
    ["call ALIVE_fnc_playerMenuDef","main"]
] call CBA_fnc_flexiMenu_Add;
(end)

See Also:
- <ALIVE_fnc_player>
- <CBA_fnc_flexiMenu_Add>

Author:
Wolffy.au
Jman
Peer reviewed:
nil
---------------------------------------------------------------------------- */
private ["_menuDef", "_target", "_params", "_menuName", "_menuRsc", "_menus"];
// _this==[_target, _menuNameOrParams]

PARAMS_2(_target,_params);

_menuName = "";
_menuRsc = "popup";

if (typeName _params == typeName []) then {
    if (count _params < 1) exitWith {["Error: Invalid params: %1, %2", _this, __FILE__] call ALiVE_fnc_dump;};
    _menuName = _params select 0;
    _menuRsc = if (count _params > 1) then {_params select 1} else {_menuRsc};
} else {
    _menuName = _params;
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
        ]
    ]
];

if (_menuName == "playerAdmin") then {
    _menus set [count _menus,
        [
            ["adminOptions", "Admin Options", "popup"],
            [
            ]
        ]
    ];
    _menus set [count _menus,
        [

            ["playerAdmin", localize "STR_ALIVE_player", "popup"],
            [
                // ADMIN MENUS
                [localize "STR_ALIVE_player_allowReset_ENABLE",
                    { MOD(sys_player) setVariable ["allowReset", true, true]; },
                    "",
                    localize "STR_ALIVE_player_allowReset_COMMENT",
                    "",
                    -1,
                    !(MOD(sys_player) getVariable ["allowReset",true]),
                    (call ALIVE_fnc_isServerAdmin && !( (MOD(sys_player) getVariable ["allowReset",true])))
                ],
                [localize "STR_ALIVE_player_allowReset_DISABLE",
                    {  MOD(sys_player) setVariable ["allowReset", false, true];},
                    "",
                    localize "STR_ALIVE_player_allowReset_COMMENT",
                    "",
                    -1,
                     (MOD(sys_player) getVariable ["allowReset", true]),
                    (call ALIVE_fnc_isServerAdmin && ( (MOD(sys_player) getVariable ["allowReset", true])))
                ],

                [localize "STR_ALIVE_player_allowDiffClass_ENABLE",
                    { MOD(sys_player) setVariable ["allowDiffClass", true, true]},
                    "",
                    localize "STR_ALIVE_player_allowDiffClass_COMMENT",
                    "",
                    -1,
                    !( (MOD(sys_player) getVariable ["allowDiffClass", false])),
                    (call ALIVE_fnc_isServerAdmin && !( (MOD(sys_player) getVariable ["allowDiffClass",false])))
                ],
                [localize "STR_ALIVE_player_allowDiffClass_DISABLE",
                    { MOD(sys_player) setVariable ["allowDiffClass", false, true]; },
                    "",
                    localize "STR_ALIVE_player_allowDiffClass_COMMENT",
                    "",
                    -1,
                     (MOD(sys_player) getVariable ["allowDiffClass",false]),
                    (call ALIVE_fnc_isServerAdmin && ( (MOD(sys_player) getVariable ["allowDiffClass", false])))
                ],
                // One player, once (AshTray, #1181): the next player who rejoins in a class other than their saved one
                // keeps their save, and the pass is used up. Unused, it lapses after 15 minutes. Only while the
                // different class rejoin above is off, as with it on everyone already gets through
                ["Let the next player rejoin as a different class",
                    {
                        MOD(sys_player) setVariable ["diffClassPassUntil", serverTime + 900, true];
                        hint "The next player who rejoins in a different class keeps their save. The pass is used up then, or lapses unused in 15 minutes.";
                    },
                    "",
                    "Lets one player swap to another slot and keep their save. Used up by the first player who rejoins in a different class, or lapses after 15 minutes.",
                    "",
                    -1,
                    true,
                    (call ALIVE_fnc_isServerAdmin && {!(MOD(sys_player) getVariable ["allowDiffClass", false])} && {serverTime >= (MOD(sys_player) getVariable ["diffClassPassUntil", -1])})
                ],
                ["Cancel the different class pass",
                    {
                        MOD(sys_player) setVariable ["diffClassPassUntil", -1, true];
                        hint "The different class pass is cancelled.";
                    },
                    "",
                    "Withdraws the pass before anyone uses it.",
                    "",
                    -1,
                    true,
                    (call ALIVE_fnc_isServerAdmin && {!(MOD(sys_player) getVariable ["allowDiffClass", false])} && {serverTime < (MOD(sys_player) getVariable ["diffClassPassUntil", -1])})
                ],

                [localize "STR_ALIVE_player_allowManualSave_ENABLE",
                    { MOD(sys_player) setVariable ["allowManualSave", true, true]; },
                    "",
                    localize "STR_ALIVE_player_allowManualSave_COMMENT",
                    "",
                    -1,
                    !( (MOD(sys_player) getVariable ["allowManualSave", false])),
                    (call ALIVE_fnc_isServerAdmin && !( (MOD(sys_player) getVariable ["allowManualSave", true])))
                ],
                [localize "STR_ALIVE_player_allowManualSave_DISABLE",
                    { MOD(sys_player) setVariable ["allowManualSave", false, true]; },
                    "",
                    localize "STR_ALIVE_player_allowManualSave_COMMENT",
                    "",
                    -1,
                     (MOD(sys_player) getVariable ["allowManualSave", true]),
                    (call ALIVE_fnc_isServerAdmin && ( (MOD(sys_player) getVariable ["allowManualSave", true])))
                ]

/*                [localize "STR_ALIVE_player_storeToDB_ENABLE",
                    { MOD(sys_player) setVariable ["storeToDB",true, true]; },
                    "",
                    localize "STR_ALIVE_player_storeToDB_COMMENT",
                    "",
                    -1,
                    !( (MOD(sys_player) getVariable ["storeToDB", true])),
                    (call ALIVE_fnc_isServerAdmin && !( (MOD(sys_player) getVariable ["storeToDB", true])))
                ],
                [localize "STR_ALIVE_player_storeToDB_DISABLE",
                    { MOD(sys_player) setVariable ["storeToDB", false, true]; },
                    "",
                    localize "STR_ALIVE_player_storeToDB_COMMENT",
                    "",
                    -1,
                     (MOD(sys_player) getVariable ["storeToDB", true]),
                    (call ALIVE_fnc_isServerAdmin && ( (MOD(sys_player) getVariable ["storeToDB", true])))
                ],

                [localize "STR_ALIVE_player_autoSaveTime_SET",
                    { createDialog "ALIVE_ui_sys_player_setautoSaveTime";},
                    "",
                    localize "STR_ALIVE_player_autoSaveTime_COMMENT",
                    "",
                    -1,
                    !isNil QMOD(sys_data) && {MOD(sys_data_DISABLED) && MOD(sys_player) getVariable ["storeToDB", false]},
                    call ALIVE_fnc_isServerAdmin
                ]*/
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
