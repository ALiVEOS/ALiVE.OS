// #define DEBUG_MODE_FULL
#include "script_component.hpp"

// https://dev-heaven.net/projects/cca/wiki/Extended_Eventhandlers#New-in-19-version-stringtable-and-pre-init-EH-code
// https://dev-heaven.net/projects/cca/wiki/Extended_Eventhandlers#New-in-200-Support-for-ArmA-II-serverInit-and-clientInit-entries

LOG(MSG_INIT);

// Off until the ALiVE Data module reaches the War Room and switches statistics on, as that's the
// only place they can go. Starting them on left every mission without the Data module recording
// for nobody, and throwing script errors on every vehicle hit or kill and whenever a player got
// in or out of a vehicle or fired its weapon. A client's half of the statistics start-up
// (fnc_statisticsInit.sqf) can read this before the server's decision arrives, so a rebuilt War
// Room needs that start-up to wait for the Data module's startupComplete first.
GVAR(ENABLED) = false;
GVAR(DISABLED) = false;

// PREP any functions required during XEH init process


// Handling units firing (for recording player shots)
PREP(firedEH);
PREP(playerfiredEH);

// Units damaged
//PREP(handleDamageEH);
PREP(handleHealEH);
PREP(hitEH);

// Soldiers note who last hit them and where both stood, for the distance of a kill that comes late (vehicles
// do it from their own Hit handler). With ACE medical the game's Hit doesn't come for a wound, so its own
// wound event is noted too
// The note itself: who last hit this soldier or vehicle, when, and where both stood. The kill handler measures a
// kill's distance from it, as the victim can die long after the shot with the shooter somewhere else by then.
// Kept on the unit where it's local, which is where its Killed handler runs too. Defined here, not in a file of
// its own, so it's there on a file-patched client whose PBO is older than this
GVAR(fnc_hitMark) = {
    params [["_hit", objNull, [objNull]], ["_by", objNull, [objNull]]];
    if (isNull _hit || {isNull _by} || {_by == _hit} || {vehicle _by == _hit}) exitWith {};
    _hit setVariable [QGVAR(lastHitBy), [_by, time, getPosASL (vehicle _by), getPosASL _hit]];
};
if (isNil QGVAR(hitMarkOn)) then {
    GVAR(hitMarkOn) = true;
    ["CAManBase", "Hit", { params ["_unit", "_source", "", ["_instigator", objNull]]; [_unit, if (isNull _instigator) then {_source} else {_instigator}] call GVAR(fnc_hitMark) }] call CBA_fnc_addClassEventHandler;
    ["ace_medical_woundReceived", { params [["_unit", objNull], "", ["_shooter", objNull]]; if (_shooter isEqualType objNull) then { [_unit, _shooter] call GVAR(fnc_hitMark) } }] call CBA_fnc_addEventHandler;
};

// Units landing
PREP(landedTouchDownEH);

// Missile Launch!
PREP(incomingMissileEH);

// Handling units killed (for recording player kills/deaths)
PREP(unitKilledEH);

// Handling units getting into and out of vehicles
PREP(getInEH);
PREP(getOutEH);

// Handling Combat Dives
PREP(divingEH);

// What kind of weapon, vehicle and soldier, for the War Room's pictures
PREP(weaponKind);
PREP(vehicleKind);
PREP(roleKind);
PREP(seatKind);
// mission events for the War Room's live feed, from other modules
PREP(feedEvent);

// Arma's own scoreboard (AshTray, 24 Nov): a player's kamikaze drone blowing up scored him as destroying his
// own side's UAV and killing its AI crew, a minus on the scoreboard after every strike. HandleScore runs on the
// server for each player; a score for a UAV of his own side, or for its AI crew, is refused (the whole update:
// score and kill counts). Enemy killed by the blast still score, and a drone shot down by the enemy is not his.
// It does not outlive a respawn, so each new player body gets it. Started here, not with the statistics, so it
// also runs in missions that switch statistics off
if (isServer && {isMultiplayer} && {isNil QGVAR(scoreGuard)}) then {
    GVAR(scoreGuard) = [] spawn {
        private _fnc_own = {
            params ["_unit", "_object"];
            if (isNull _object) exitWith { false };
            private _sideOf = { [east, west, independent, civilian] param [getNumber (configOf _this >> "side"), civilian] };
            private _uav = if (_object isKindOf "Man") then {
                [objNull, _object] select (_object isKindOf "UAV_AI_base_F" || {!isPlayer _object && {unitIsUAV (objectParent _object)}})
            } else {
                [objNull, _object] select (unitIsUAV _object)
            };
            !isNull _uav && {(side group _unit) == (_uav call _sideOf)}
        };
        missionNamespace setVariable [QGVAR(fnc_scoreOwnUAV), _fnc_own];
        while { true } do {
            {
                if !(_x getVariable [QGVAR(scoreEH), false]) then {
                    _x setVariable [QGVAR(scoreEH), true];
                    _x addEventHandler ["HandleScore", {
                        params ["_unit", "_object", "_score"];
                        !([_unit, _object] call (missionNamespace getVariable QGVAR(fnc_scoreOwnUAV)))
                    }];
                };
            } forEach (allPlayers - entities "HeadlessClient_F");
            sleep 5;
        };
    };
};
