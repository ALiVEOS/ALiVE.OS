#include "\x\alive\addons\sys_logistics\script_component.hpp"
SCRIPT(getObjectCargo);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_getObjectCargo
Description:

Gets an cargo-array of the given object.

Parameters:
_this: ARRAY of OBJECTs

Returns:
ARRAY - select 0: Logistics Cargo (Array)
ARRAY - select 1: Towed vehicles (Array)
ARRAY - select 2: Lifted vehicles (Array)
ARRAY - select 3: Weapons/Magazines/Items/Backpacks/What is in the containers (Array)
ARRAY - select 4: Current Ammo (Array)

See Also:
- <ALIVE_fnc_setObjectCargo>

Author:
Highhead
Jman

Peer Reviewed:
nil
---------------------------------------------------------------------------- */

private ["_object","_cargo","_weapons","_magazines","_items","_backpacks","_ammo"];

_object = _this param [0, objNull, [objNull]];

_weapons = [getWeaponCargo _object] param [0, [], [[]]];
_magazines = [getMagazineCargo _object] param [0, [], [[]]];
_items = [getItemCargo _object] param [0, [], [[]]];
// backpacks too (8 Dec): without them a backpack left in a crate or vehicle was gone after every restart
_backpacks = [getBackpackCargo _object] param [0, [], [[]]];
_ammo = [if ({_object isKindOf _x} count ["ReammoBox","ReammoBox_F"] == 0) then {magazinesAmmo _object} else {[]}] param [0, [], [[]]]; // Thank you BIS, magazinesAmmo _box returns different resultset than magazinesAmmo _car. Applause!

_cargo = [];
{
    private ["_cargoIDs"];
    _cargoIDs = [];
    
    {_cargoIDs set [count _cargoIDs,[MOD(SYS_LOGISTICS),"id",_x] call ALiVE_fnc_logistics]} foreach (_object getvariable [_x,[]]);
    
    _cargo set [_foreachIndex,_cargoIDs];
} foreach [QGVAR(CARGO),QGVAR(CARGO_TOW),QGVAR(CARGO_LIFT)];

// and what is inside the backpacks, uniforms and vests among them (#1363), and on the weapons (#1364)
private _contents = [objNull,"contentsRead",_object] call ALiVE_fnc_logistics;
// Loose weapons and magazines that are all plain and full are noted as well: an Eden crate can start with a scope on a
// rifle that a player has taken off since
if (((_weapons select 0) + (_magazines select 0)) isNotEqualTo [] && {(_contents findIf { (_x select 0) == "" }) < 0}) then { _contents pushBack ["",0,[]] };
_cargo set [3,[_weapons,_magazines,_items,_backpacks,_contents]];
_cargo set [4,_ammo];

_cargo;