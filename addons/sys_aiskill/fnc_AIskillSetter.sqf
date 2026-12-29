#include "\x\alive\addons\sys_aiskill\script_component.hpp"
SCRIPT(AISkillSetter);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_AISkillSetter
Description:

Sets a defined set of skills on the given unit. Skills are defined on the AI Skill main class

Parameters:
_this select 0: OBJECT - unit

Returns:
_unit

See Also:
- <ALIVE_fnc_AISkillSetter>

Author:
Highhead
Jman

Peer Reviewed:

---------------------------------------------------------------------------- */

private ["_unit"];

PARAMS_1(_unit);

// Exit if unit is not local
if !(local _unit) exitwith {};

// Waituntil game starts
// Sadly init EH kicks in on editor placed units before the AI skill main class is created.
waituntil {time > 0};

// Exit if main class is not available (or has not been initialised yet)
if (isnil QUOTE(ADDON) || {!(ADDON getVariable ["startupComplete", false])}) exitwith {
    //["AI Skill not active exiting! Unit: %1!",_unit] call ALiVE_fnc_dumpR
};

// Easier Enemies: bullet scatter, toughness and medical supplies
["apply", [_unit]] call ALiVE_fnc_AIEasier;

private _factionSkills = [ADDON, "factionSkills"] call ALiVE_fnc_AISkill;
private _debug = [ADDON, "debug"] call ALiVE_fnc_AISkill;

private _faction = faction _unit;

private _aimingAccuracy = _unit skill "aimingAccuracy";
private _aimingShake = _unit skill "aimingShake";
private _aimingSpeed = _unit skill "aimingSpeed";

if ((_faction in (_factionSkills select 1)) && {!(side group _unit == CIVILIAN)}) then {
    _factionSkill = [_factionSkills,_faction] call ALIVE_fnc_hashGet;

    // Skip a unit only when all three already match, as they do once it has been set. Needing all
    // three to differ skipped any unit that matched one of them, so it kept its old skills.
    if((_aimingAccuracy != _factionSkill select 2) || {_aimingShake != _factionSkill select 3} || {_aimingSpeed != _factionSkill select 4}) then {

        _factionSkill params [
            "_minSkill","_maxSkill","_aimingAccuracy","_aimingShake",
            "_aimingSpeed","_endurance","_spotDistance","_spotTime",
            "_courage","_fleeing","_reloadSpeed","_commanding","_general"
        ];

        // No setUnitAbility from the Min/Max Ability roll: it sets every sub-skill, and the ten
        // set just below replaced it, so the roll never changed a unit.
        _unit setSkill ["aimingAccuracy", _aimingAccuracy];
        _unit setSkill ["aimingShake", _aimingShake];
        _unit setSkill ["aimingSpeed", _aimingSpeed];
        _unit setSkill ["endurance", _endurance];
        _unit setSkill ["spotDistance", _spotDistance];
        _unit setSkill ["spotTime", _spotTime];
        _unit setSkill ["courage", _courage];
        _unit setSkill ["reloadSpeed", _reloadSpeed];
        _unit setSkill ["commanding", _commanding];
        _unit setSkill ["general", _general];

        _unit allowFleeing _fleeing;

        if (_debug) then {["Skill set on %1: %2",_unit,_factionSkill] call ALiVE_fnc_dumpR};
    };
};

_unit;