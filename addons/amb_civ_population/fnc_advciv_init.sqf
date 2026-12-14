#include "\x\alive\addons\amb_civ_population\script_component.hpp"
SCRIPT(advciv_init);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_advciv_init
Description:
Main initialization for Advanced Civilians system

Parameters:
None

Returns:
Nothing

Examples:
(begin example)
call ALIVE_fnc_advciv_init;
(end)

See Also:

Author:
Jman
---------------------------------------------------------------------------- */

if (!isServer) exitWith {};

// Exit early if AdvCiv is disabled or ALiVE Civilian Population module not placed
if (isNil "ALiVE_advciv_enabled" || {!ALiVE_advciv_enabled}) exitWith {
    ["ALiVE Advanced Civilians - Not enabled (no Civilian Population module or disabled in settings)"] call ALIVE_fnc_dump;
};

["ALiVE Advanced Civilians - Initializing Realistic Civilians..."] call ALIVE_fnc_dump;

// Only sounds whose files ship. The shouted lines (don't shoot, please no, help, go away, screams) were listed but
// their files never committed, so they played nothing and each wrote an error to the RPT; panic stays silent until
// recorded lines are added, and the places that play these skip an empty list
ALiVE_advciv_voiceLines_panic = [];

// none with Disable Civilian Cries on (#1284)
private _criesOff = missionNamespace getVariable ["ALiVE_CivPop_CriesDisabled", false];
ALiVE_advciv_voiceLines_hit = [["ALiVE_advciv_crying"], []] select _criesOff;
ALiVE_advciv_voiceLines_hiding = [["ALiVE_advciv_crying"], []] select _criesOff;

// Near shots wear off in the once-a-second handler XEH_postInit adds after calling this. A second
// one here took 0.1 more every 30 frames, looping over every unit in the mission to do it, so how
// fast gunfire panic wore off depended on the frame rate. 2165b5d7 removed it once and a merge
// brought it back.

addMissionEventHandler ["EntityKilled", {
    params ["_killed", "_killer", "_instigator"];
    // A dead civilian is a person whose class is a civilian. Buildings, fences and wrecks
    // count as civilian side too, so every hut an airstrike flattened set the village
    // panicking and marked the pilot as a civilian killer (DrDetroit on Discord, 6 Nov).
    if (_killed isKindOf "CAManBase" && {getNumber (configOf _killed >> "side") == 3}) then {
        private _attackerUnit = if (!isNull _instigator) then {_instigator} else {_killer};
        if (!isNull _attackerUnit) then {
            _attackerUnit setVariable ["ALiVE_advciv_firedAtCivTime", time, true];
            if (ALiVE_advciv_debug) then { ["[ALiVE Threat DEBUG] firedAtCivTime SET unit=%1 side=%2 time=%3 origin=CivKilled", name _attackerUnit, side _attackerUnit, time] call ALiVE_fnc_dump; };
        };

        // Only civilians Advanced Civilians is running, as the killed handler in XEH_postInit
        // checks: this one also reached inactive civilians and the role civilians (elders,
        // priests) the brain leaves out, and left them marked as panicking.
        {
            if (alive _x && {side _x == civilian} && {!isPlayer _x} && {_x != _killed} && {_x getVariable ["ALiVE_advciv_active", false]}) then {
                _x setVariable ["ALiVE_advciv_state", "PANIC", true];
                _x setVariable ["ALiVE_advciv_panicSource", getPos _killed, true];
                _x setVariable ["ALiVE_advciv_nearShots", 10];
            };
        } forEach (_killed nearEntities ["CAManBase", ALiVE_advciv_reactionRadius]);
    };
}];

// Gunfire is handled by the FiredMan handler ALiVE_fnc_advciv_initUnit gives every non-civilian
// unit (ALiVE_fnc_advciv_handleFired). A second, older handler was added here to the units present
// at start. It compared distances with ALiVE_advciv_maxRange, which nothing defines, so beyond
// marking the shooter (which the newer handler does too) it never did anything, while looping over
// every unit in the mission on every shot.

{
    [_x] call ALiVE_fnc_advciv_brainLoop;
} forEach (allUnits select {side _x == civilian && alive _x && !isPlayer _x});

[] spawn {
    // Safety check: exit if AdvCiv is not enabled or variable doesn't exist
    if (isNil "ALiVE_advciv_enabled" || {!ALiVE_advciv_enabled}) exitWith {
        ["ALiVE Advanced Civilians - Not enabled or no Civilian Population module placed"] call ALIVE_fnc_dump;
    };
    
    while {ALiVE_advciv_enabled} do {
        {
            if (alive _x && {side _x == civilian} && {!isPlayer _x} && {!(_x getVariable ["ALiVE_advciv_active", false])}) then {
                [_x] call ALiVE_fnc_advciv_brainLoop;
            };
        } forEach allUnits;
        sleep 10;
    };
};

["ALiVE Advanced Civilians - Initialization complete"] call ALIVE_fnc_dump;
