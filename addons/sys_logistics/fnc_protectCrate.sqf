#include "\x\alive\addons\sys_logistics\script_component.hpp"
SCRIPT(protectCrate);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_protectCrate

Description:
Keeps a crate players ordered, at a Logistics Hub or through Player Resupply, from being damaged by a vehicle driving
into or over it (#1306). A lorry at walking pace could destroy one: it still looked whole, but had lost its contents
and its Inventory action, and was gone after the next load.

Only damage with no ammunition behind it is left out: vehicles, falls and other knocks. Bullets and explosives damage
and destroy the crate as before.

Call it on the server. The game asks for the damage only on the machine the crate is local to, and that changes when
a player moves it, so the handler goes onto every machine, those that join later included.

Parameters:
Object - The crate. Anything that isn't one, a vehicle or a weapon among the delivery, is left alone
Boolean - Internal: add the handler on this machine (default false)

Returns:
Nil

Examples:
(begin example)
[_crate] call ALIVE_fnc_protectCrate;
(end)

See Also:
- <ALIVE_fnc_logistics>

Author:
Jman
---------------------------------------------------------------------------- */

params [["_crate", objNull, [objNull]], ["_here", false, [false]]];

if (isNull _crate) exitWith {};

if (!_here) exitWith {
    if (!isServer || {!(_crate isKindOf "ThingX")} || {getNumber (configOf _crate >> "maximumLoad") <= 0}) exitWith {};
    if (_crate getVariable [QGVAR(PROTECTED), false]) exitWith {};
    _crate setVariable [QGVAR(PROTECTED), true];
    // one entry for later joiners per crate, replaced if its number is used again
    [_crate, true] remoteExecCall ["ALIVE_fnc_protectCrate", 0, format ["ALiVE_crate_%1", netId _crate]];
};

if (!isNil {_crate getVariable QGVAR(EH_PROTECT)}) exitWith {};
_crate setVariable [QGVAR(EH_PROTECT), _crate addEventHandler ["HandleDamage", {
    params ["_unit", "_selection", "", "", "_projectile", "_hitIndex"];
    // nil leaves the damage to the game and to other mods
    if (_projectile isNotEqualTo "") then { nil } else {
        // keep what it had: the part that was hit, or the whole crate
        private _had = if (_selection != "" && {_hitIndex >= 0}) then { _unit getHitIndex _hitIndex } else { nil };
        if (isNil "_had") then { damage _unit } else { _had }
    }
}]];
