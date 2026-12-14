#include "\x\alive\addons\mil_opcom\script_component.hpp"
SCRIPT(fieldworksInit);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_fieldworksInit

Description:
The ALiVE Fieldworks module (#1264): placed in Eden, it lets players dig trenches and fill them in, by its rules,
and gives Zeus its Dig Trench and Fill In Trench modules. With no Fieldworks module in the mission nobody can.

On the server it marks the module as the mission's (a second one is reported and does nothing) and keeps a short
list of where every trench is, for the players' Fill In Trench action. On each player's machine it adds the
actions (ALIVE_fnc_fieldworksActions).

Parameters:
_this select 0: OBJECT - the module

Returns:
Nothing

Author:
Jman
---------------------------------------------------------------------------- */

params [["_logic", objNull, [objNull]]];
if (isNull _logic) exitWith {};

if (isServer) then {
    if (!isNil "ALiVE_mil_fieldworks" && {!isNull ALiVE_mil_fieldworks} && {ALiVE_mil_fieldworks != _logic}) exitWith {
        ["ALiVE Fieldworks - a second Fieldworks module was placed; only the first is used"] call ALiVE_fnc_dumpR;
    };
    ALiVE_mil_fieldworks = _logic;
    publicVariable "ALiVE_mil_fieldworks";
    _logic setVariable ["startupComplete", true, true];

    // trenches of a side with no AI Commander (#1273): their record's name, so Clear Current Mission's Data knows it, and
    // a saved mission's dug again
    if (isNil "ALiVE_storeSuffixes") then { ALiVE_storeSuffixes = [] };
    ALiVE_storeSuffixes pushBackUnique "-FIELDWORKS";
    [] spawn {
        waitUntil { sleep 1; !isNil "ALiVE_REQUIRE_INITIALISED" };
        private _fieldworksTrusted = true;
        ["load"] call ALIVE_fnc_fieldworksOrder;
    };
    ["ALiVE Fieldworks - on: dig %1 (%2), fill %3 (%4), %5 m trenches, %6 s to dig, %7 per player, %8 per side, %9 s between digs, %10 from the force pool",
        _logic getVariable ["fw_dig_who", "SIDE"], _logic getVariable ["fw_dig_rank", "PRIVATE"], _logic getVariable ["fw_fill_who", "SIDE"], _logic getVariable ["fw_fill_scope", "OWN"],
        _logic getVariable ["fw_length", "30"], _logic getVariable ["fw_dig_time", "60"], _logic getVariable ["fw_per_player", "3"], _logic getVariable ["fw_per_side", "20"],
        _logic getVariable ["fw_cooldown", "300"], _logic getVariable ["fw_cost", "1"]] call ALiVE_fnc_dump;

    // where every trench is, for the Fill In Trench action: [[x, y], id, length], sent only when it changes
    if (isNil "ALiVE_fieldworksSpotsLoop") then {
        ALiVE_fieldworksSpots = [];
        publicVariable "ALiVE_fieldworksSpots";
        ALiVE_fieldworksSpotsLoop = [] spawn {
            private _clean = { (toString ((toArray format ["%1", _this]) apply { [95, _x] select ((_x >= 48 && _x <= 57) || {_x >= 65 && _x <= 90} || {_x >= 97 && _x <= 122} || {_x in [45, 95]}) })) select [0, 40] };
            while { true } do {
                private _rows = [];
                private _add = {
                    private _e = _x getOrDefault ["ends", [[0,0,0], [0,0,0]]];
                    private _m = ((_e select 0) vectorAdd (_e select 1)) vectorMultiply 0.5;
                    _rows pushBack [[round (_m select 0), round (_m select 1)], (_x getOrDefault ["oid", ""]) call _clean, round ((_e select 0) distance2D (_e select 1))];
                };
                { { call _add } forEach ([_x, "trenches", []] call ALiVE_fnc_HashGet) } forEach ((missionNamespace getVariable ["OPCOM_INSTANCES", []]) + (missionNamespace getVariable ["ALiVE_fieldworksKeepers", []]));
                { call _add } forEach (missionNamespace getVariable ["ALiVE_OPCOM_trenchMarked", []]);
                if (_rows isNotEqualTo ALiVE_fieldworksSpots) then {
                    ALiVE_fieldworksSpots = _rows;
                    publicVariable "ALiVE_fieldworksSpots";
                };
                sleep 15;
            };
        };
    };
};

if (hasInterface) then {
    ALiVE_mil_fieldworks = _logic;
    [] spawn {
        waitUntil { sleep 0.5; !isNull player };
        ["init"] call ALIVE_fnc_fieldworksActions;
    };
};
