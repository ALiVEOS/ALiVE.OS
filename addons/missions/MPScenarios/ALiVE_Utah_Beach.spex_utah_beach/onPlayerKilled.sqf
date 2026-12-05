/*
* Filename:
* onPlayerKilled.sqf
*
* Description:
* Executed locally when the player dies. Keeps the kit so onPlayerRespawn.sqf can hand it back.
*
* Author: Jman
* Creation date: 04/12/2026
*
* */
// ====================================================================================
params ["_oldUnit", "_killer", "_respawn", "_respawnDelay"];

[_oldUnit, [missionNamespace, "UTAH_inventory"]] call BIS_fnc_saveInventory;
