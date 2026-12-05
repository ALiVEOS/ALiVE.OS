/*
* Filename:
* onPlayerRespawn.sqf
*
* Description:
* Executed locally when the player respawns. Gives back the kit carried at death, and puts the player
* into a landing craft if the respawn left them in the water by the ship.
*
* Author: Jman
* Creation date: 04/12/2026
*
* */
// ====================================================================================
params ["_newUnit", "_oldUnit", "_respawn", "_respawnDelay"];

[_newUnit, [missionNamespace, "UTAH_inventory"]] call BIS_fnc_loadInventory;
[_newUnit] spawn utah_fnc_boardBoat;
if (leader group _newUnit == _newUnit && {!("ALIVE_Tablet" in items _newUnit)}) then { _newUnit addItem "ALIVE_Tablet" };
if (!isNil "UTAH_fnc_addBlowAction") then { [_newUnit] call UTAH_fnc_addBlowAction };
