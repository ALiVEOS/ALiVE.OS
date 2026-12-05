/*
* Filename:
* initPlayerLocal.sqf
*
* Arguments:
* [player:Object, didJIP:Boolean]
*
* Description:
* Executed locally when a player joins the mission (at the start and on join in progress).
*
* Author: Jman
* Creation date: 04/12/2026
*
* */
// ====================================================================================
params ["_player", "_didJIP"];

// The respawn spectator, as Operation Cobra sets it up
{
    missionNamespace setVariable [_x, true];
} forEach [
    "BIS_respSpecShowControlsHelper",
    "BIS_respSpecShowHeader",
    "BIS_respSpecLists"
];
missionNamespace setVariable ["BIS_EGSpectator_allowAiSwitch", false];
missionNamespace setVariable ["BIS_respSpecAllowFreeCamera", missionNamespace getVariable ["SPE_CadetMode", false]];
missionNamespace setVariable ["BIS_respSpecAllow3PPCamera", (difficultyOption "thirdPersonView") isEqualTo 1];

// Quiet AI chatter
{ _x setVariable ["BIS_noCoreConversations", true] } forEach allUnits;
0 fadeRadio 0;
enableSentences false;

// Each slot is seated in its landing craft by its init line; this catches anyone left in the water (a late joiner
// whose craft has gone in, say) and puts them in the nearest craft, or ashore once the beachhead is open
[_player] spawn utah_fnc_boardBoat;

// Squad leaders carry the ALiVE tablet, which opens combat support (NEPTUNE's naval guns, the P-47s) and resupply
if (leader group _player == _player && {!("ALIVE_Tablet" in items _player)}) then { _player addItem "ALIVE_Tablet" };

// Shown when this player's landing craft drops its ramp (the server calls it): the next move, for a first-time player
UTAH_fnc_landedHint = {
    private _title = format ["<t size='1.5' color='#68a7b7' shadow='1'>%1</t><br/>", localize "STR_SPE_HINT_COALIVE_TITLE_UTAH"];
    ["openSideSmall", 0.4] call ALIVE_fnc_displayMenu;
    ["setSideSmallText", format ["%1<t>%2</t>", _title, localize "STR_SPE_HINT_COALIVE_LANDED_UTAH"]] call ALIVE_fnc_displayMenu;
};

// Engineers blow the mined beach obstacles (item 15): with an explosive charge, beside one of the armed obstacles
// (UTAH_mines, from utah_fnc_obstacles), a 10 s fuse; the server sets it off and marks the lane
UTAH_fnc_charge = {
    params ["_u"];
    private _mags = magazines _u;
    private _i = _mags findIf {
        private _ammo = getText (configFile >> "CfgMagazines" >> _x >> "ammo");
        (_x == "SPE_US_Bangalore") || {_ammo isKindOf ["PipeBombBase", configFile >> "CfgAmmo"]} || {_ammo isKindOf ["DirectionalBombBase", configFile >> "CfgAmmo"]}
    };
    if (_i < 0) then { "" } else { _mags select _i }
};
// the obstacle beside a man that a charge can blow: ["clear", mine id] or ["breach", gate id], or [] if none
UTAH_fnc_blowTarget = {
    params ["_u"];
    private _p = getPosASL _u;
    private _mines = missionNamespace getVariable ["UTAH_mines", []];
    private _i = _mines findIf { ((_x select 0) distance2D _p) < 5 };
    if (_i > -1) exitWith { ["clear", (_mines select _i) select 1] };
    private _gates = missionNamespace getVariable ["UTAH_atLine", []];
    _i = _gates findIf { ((_x select 0) distance2D _p) < 4 };
    if (_i > -1) exitWith { ["breach", (_gates select _i) select 1] };
    []
};
UTAH_fnc_addBlowAction = {
    params ["_u"];
    _u addAction [localize "STR_UTAH_ACTION_BLOW", {
        params ["_u"];
        private _tgt = [_u] call UTAH_fnc_blowTarget;
        private _mag = [_u] call UTAH_fnc_charge;
        if (_tgt isEqualTo [] || {_mag == ""}) exitWith {};
        _u removeMagazine _mag;
        _u playActionNow "PutDown";
        [_tgt, _u] spawn {
            params ["_tgt", "_u"];
            sleep 10;
            [_tgt select 0, [_tgt select 1, _u]] remoteExecCall ["utah_fnc_obstacles", 2];
        };
    }, nil, 6, true, true, "",
    "_this == _target && {isNull objectParent _this} && {([_this] call UTAH_fnc_blowTarget) isNotEqualTo []} && {([_this] call UTAH_fnc_charge) != ''}"];
};
[_player] call UTAH_fnc_addBlowAction;

// Nobody is left shut in a landing craft (Jman, UTST3, 4 Dec: killed on the beach, respawned on a squadmate and found
// in an empty LCVP with the ramp up and no way out). Checked every second, whatever put the player there (the respawn
// menu moves the new unit to the chosen squadmate after the Respawn event, so a one-off check can miss it):
// - on foot in a craft's hold with the ramp up for 5 s: seated in it at the ship, put ashore anywhere else
// - seated for 5 s in a mission craft that is closing its ramp or heading back out from the beach (its UTAH_state):
//   put ashore. A craft running in or waiting at its mooring is left alone.
// Both go through utah_fnc_boardBoat, which puts them beside a squadmate on land, a rally point, or the beachhead.
[] spawn utah_fnc_holdWatch;
