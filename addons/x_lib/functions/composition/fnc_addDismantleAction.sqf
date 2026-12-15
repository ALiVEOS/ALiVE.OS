#include "\x\alive\addons\x_lib\script_component.hpp"
SCRIPT(addDismantleAction);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_addDismantleAction

Description:
Lets players take apart a roadblock or a fortification once its area is clear (A. Ares on Discord,
14 Oct 2026). A traffic cone is set beside it, with a 15 second hold action that shows only when no
enemy of the player is within 60 m of the cone. Finishing it removes the composition (and its saved
copy) through ALIVE_fnc_removeComposition. Used for Military Placement roadblocks and the AI
Commander's prepared defences; insurgent roadblocks keep their own action. Server only.

Wrecking it counts the same (Jman, 15 Dec 2026): when half of its main pieces that can be destroyed
(bar gates, barriers, bunkers, sandbags) are destroyed, by explosives or anything else, it is removed
as a finished dismantle would, the side that did it is told it was destroyed, and the cone goes.

Parameters:
    _this select 0: ARRAY  - the composition's position
    _this select 1: NUMBER - the radius it covers
    _this select 2: STRING - what it is, for the message ("roadblock", "fortifications")

Examples:
    (begin example)
    [_pos, 30, "roadblock"] call ALIVE_fnc_addDismantleAction;
    (end)

Author:
Jman
---------------------------------------------------------------------------- */

params [["_pos", [0,0,0], [[]]], ["_radius", 30, [0]], ["_what", "roadblock", [""]]];
if (!isServer) exitWith {};

[_pos, _radius, _what] spawn {
    params ["_pos", "_radius", "_what"];
    // the composition is spawned in its own thread; let it land first
    sleep 5;

    // a cone a few metres out, on clear ground where there is some
    private _conePos = _pos getPos [(_radius * 0.6) max 6, random 360];
    private _clear = _conePos findEmptyPosition [0, 12, "RoadCone_L_F"];
    if (_clear isNotEqualTo []) then { _conePos = _clear };
    private _cone = createVehicle ["RoadCone_L_F", _conePos, [], 0, "CAN_COLLIDE"];
    _cone allowDamage false;
    _cone enableSimulationGlobal false;
    _cone setVectorUp (surfaceNormal (getPosWorld _cone));
    _cone setVariable ["ALiVE_dismantle", [_pos, _radius, _what], true];

    // an empty vehicle or static has no group, and the side of no group is an enemy of everyone (getFriend -1): the
    // player's own parked quad hid the action as soon as they got off it (#1169). Only crewed ones count
    private _clearArea = "({alive _x && {!isNull group _x} && {(side group _x) getFriend (side group _this) < 0.6}} count (_target nearEntities [['CAManBase','LandVehicle','StaticWeapon'], 60])) == 0";
    [
        _cone,
        format ["Dismantle the %1", _what],
        "\a3\ui_f\data\IGUI\Cfg\holdactions\holdAction_unbind_ca.paa",
        "\a3\ui_f\data\IGUI\Cfg\holdactions\holdAction_unbind_ca.paa",
        "_this distance2D _target < 8 && {" + _clearArea + "}",
        "_caller distance2D _target < 8",
        {},
        {},
        {
            params ["_target", "_caller", "_ID"];
            (_target getVariable ["ALiVE_dismantle", []]) params [["_pos", getPosATL _target], ["_radius", 30], ["_what", "roadblock"]];
            [_target, _ID] remoteExec ["BIS_fnc_holdActionRemove", 0, _target];
            [_pos, _radius] remoteExec ["ALiVE_fnc_removeComposition", 2];
            ["ALiVE", format ["%1 dismantled the %2 at grid %3.", name _caller, _what, mapGridPosition _pos]] remoteExec ["ALIVE_fnc_sendHint", side (group _caller)];
            [_target] remoteExec ["deleteVehicle", 2];
        },
        {},
        [],
        15
    // as for the insurgent roadblocks: a dedicated server has no player to hold it
    ] remoteExec ["BIS_fnc_holdActionAdd", [0, -2] select isDedicated, _cone];

    // Wrecked counts as dismantled: a Killed event on each main piece that can be destroyed, no polling
    private _handler = objNull;
    for "_t" from 1 to 25 do {
        _handler = ((nearestObjects [_pos, ["ALIVE_DemoCharge_Remote_Ammo"], _radius]) select {
            (_x getVariable [QGVAR(COMPOSITION_OBJECTS), []]) isNotEqualTo []
        }) param [0, objNull];
        if (!isNull _handler || {isNull _cone}) exitWith {};
        sleep 1;
    };
    if (isNull _handler || {isNull _cone}) exitWith {};
    private _main = (_handler getVariable [QGVAR(COMPOSITION_OBJECTS), []]) select {
        private _c = toLower typeOf _x;
        !isNull _x && {alive _x}
        && {["bargate", "barrier", "bunker", "bagfence", "sandbag", "bagbunker"] findIf { (_c find _x) > -1 } > -1}
        && {getText (configOf _x >> "destrType") != "DestructNo"}
    };
    if (_main isEqualTo []) exitWith {
        ["ALiVE Dismantle - the %1 at grid %2 has no main piece that can be destroyed, so only the action takes it down", _what, mapGridPosition _pos] call ALiVE_fnc_dump;
    };
    _cone setVariable ["ALiVE_dismantleWreck", [0, ceil ((count _main) / 2)]];
    {
        _x setVariable ["ALiVE_dismantleCone", _cone];
        _x addEventHandler ["Killed", {
            params ["_piece", "_killer", "_instigator"];
            private _cone = _piece getVariable ["ALiVE_dismantleCone", objNull];
            if (isNull _cone) exitWith {};
            (_cone getVariable ["ALiVE_dismantleWreck", [0, 1]]) params ["_down", "_need"];
            _down = _down + 1;
            _cone setVariable ["ALiVE_dismantleWreck", [_down, _need]];
            if (_down < _need) exitWith {};
            (_cone getVariable ["ALiVE_dismantle", []]) params [["_pos", getPosATL _cone], ["_radius", 30], ["_what", "roadblock"]];
            private _by = if (!isNull _instigator) then { _instigator } else { _killer };
            private _byOK = !isNull _by && {!isNull group _by};
            ["ALiVE Dismantle - the %1 at grid %2 was destroyed (%3 of %4 main pieces) by %5", _what, mapGridPosition _pos, _down, _need, [_by, "unknown"] select !_byOK] call ALiVE_fnc_dump;
            // the cone goes first, and its action with it, so nobody can dismantle what is already down
            deleteVehicle _cone;
            // out of the event: the pieces are deleted, the one being killed among them
            [_pos, _radius] spawn { sleep 1; _this call ALiVE_fnc_removeComposition };
            if (_byOK) then {
                ["ALiVE", format ["%1 destroyed the %2 at grid %3.", name _by, _what, mapGridPosition _pos]] remoteExec ["ALIVE_fnc_sendHint", side group _by];
            };
        }];
    } forEach _main;
    ["ALiVE Dismantle - the %1 at grid %2 counts as destroyed once %3 of its %4 main pieces are", _what, mapGridPosition _pos, ceil ((count _main) / 2), count _main] call ALiVE_fnc_dump;
};
