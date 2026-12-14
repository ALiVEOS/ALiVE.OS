#include "\x\alive\addons\mil_ied\script_component.hpp"
SCRIPT(iedPhone);

/* ----------------------------------------------------------------------------
Function: ALiVE_fnc_iedPhone

Description:
A trigger man's phone (#1283). Once he is dead, unconscious or a prisoner, a player beside him
can take his phone, and with it set off the IED he was watching, from any distance. Each phone
belongs to its own IED: whoever took it holds it until the IED is gone or they die. A jammer
near the IED stops the phone, as it stops the trigger man. armIED gives the order: the IED goes
off as it would have by his hand, with everything that follows a blast.

Parameters:
String - "offer" [trigger man] (every player's machine): the action to take his phone
         "held" [trigger man]: is he past using it himself
         "take" [trigger man, player] (server): the phone changes hands, once
         "give" [IED, player, his name] (that player's machine): the action to ring it
         "ring" [IED, player] (server): set it off, unless it is jammed
         "tell" [string key]: a hint on this machine
Array - its arguments

Returns:
Bool for "held", else nothing

Author:
Jman
---------------------------------------------------------------------------- */

params [["_op", "", [""]], ["_args", [], [[]]]];

switch (_op) do {
    case "held": {
        _args params [["_d", objNull]];
        !isNull _d && {!alive _d || {captive _d} || {lifeState _d == "INCAPACITATED"}
            || {_d getVariable ["ALiVE_surrendered", false]} || {_d getVariable ["ace_captives_isHandcuffed", false]}}
    };
    case "offer": {
        _args params [["_d", objNull]];
        if (!hasInterface || {isNull _d}) exitWith {};
        [_d, localize "STR_ALIVE_IED_PHONE_TAKE",
            "\a3\ui_f\data\IGUI\Cfg\holdactions\holdAction_takeOff1_ca.paa", "\a3\ui_f\data\IGUI\Cfg\holdactions\holdAction_takeOff1_ca.paa",
            "(_this distance _target) < 3 && {side group _this != civilian} && {!(_target getVariable ['ALiVE_IED_PhoneTaken', false])} && {!isNull (_target getVariable ['ALiVE_IED_DickerOf', objNull])} && {!((_target getVariable ['ALiVE_IED_DickerOf', objNull]) getVariable ['ALiVE_IED_Disarmed', false])} && {['held', [_target]] call ALiVE_fnc_iedPhone}",
            "(_caller distance _target) < 3 && {!(_target getVariable ['ALiVE_IED_PhoneTaken', false])}",
            {}, {},
            { params ["_target", "_caller"]; ["take", [_target, _caller]] remoteExecCall ["ALiVE_fnc_iedPhone", 2] },
            {}, [], 2, 9, false, false] call BIS_fnc_holdActionAdd;
    };
    case "take": {
        _args params [["_d", objNull], ["_by", objNull]];
        if (!isServer || {isNull _by} || {_d getVariable ["ALiVE_IED_PhoneTaken", false]}) exitWith {};
        private _ied = _d getVariable ["ALiVE_IED_DickerOf", objNull];
        if (isNull _ied || {!(["held", [_d]] call ALiVE_fnc_iedPhone)}) exitWith {};
        _d setVariable ["ALiVE_IED_PhoneTaken", true, true];
        ["give", [_ied, _by, _d getVariable ["ALiVE_IED_PhoneName", ""]]] remoteExecCall ["ALiVE_fnc_iedPhone", _by];
        if (ADDON getVariable ["debug", false]) then { ["ALIVE-%1 IED: %2 took the phone for the IED at %3", time, name _by, getPosATL _ied] call ALiVE_fnc_dump };
    };
    case "give": {
        _args params [["_ied", objNull], ["_by", objNull], ["_name", ""]];
        if (isNull _ied || {isNull _by}) exitWith {};
        // the action's condition can't be given the IED, so each phone has a name of its own on its holder
        private _n = (_by getVariable ["ALiVE_IED_Phones", 0]) + 1;
        _by setVariable ["ALiVE_IED_Phones", _n];
        private _var = format ["ALiVE_IED_Phone%1", _n];
        _by setVariable [_var, _ied];
        private _cond = format ["_this == _target && {!isNull (_target getVariable ['%1', objNull])} && {!((_target getVariable ['%1', objNull]) getVariable ['ALiVE_IED_Disarmed', false])}", _var];
        [_by, format [localize "STR_ALIVE_IED_PHONE_RING", _name],
            "\a3\ui_f\data\IGUI\Cfg\holdactions\holdAction_connect_ca.paa", "\a3\ui_f\data\IGUI\Cfg\holdactions\holdAction_connect_ca.paa",
            _cond, "true",
            {}, {},
            { params ["_target", "_caller", "", "_arguments"]; ["ring", [_arguments select 0, _caller]] remoteExecCall ["ALiVE_fnc_iedPhone", 2] },
            {}, [_ied], 2, 0, false, false] call BIS_fnc_holdActionAdd;
        ["tell", ["STR_ALIVE_IED_PHONE_TAKEN"]] call ALiVE_fnc_iedPhone;
    };
    case "ring": {
        _args params [["_ied", objNull], ["_by", objNull]];
        if (!isServer || {isNull _ied} || {_ied getVariable ["ALiVE_IED_Disarmed", false]}) exitWith {};
        if ([_ied] call ALiVE_fnc_iedJammerNear) exitWith {
            if (ADDON getVariable ["debug", false]) then { ["ALIVE-%1 IED: a jammer stops the phone for the IED at %2", time, getPosATL _ied] call ALiVE_fnc_dump };
            ["tell", ["STR_ALIVE_IED_PHONE_JAMMED"]] remoteExecCall ["ALiVE_fnc_iedPhone", _by];
        };
        _ied setVariable ["ALiVE_IED_Rung", true];
        if (ADDON getVariable ["debug", false]) then { ["ALIVE-%1 IED: %2 rang the IED at %3 from %4 m", time, name _by, getPosATL _ied, round (_by distance _ied)] call ALiVE_fnc_dump };
    };
    case "tell": {
        if (hasInterface) then { [localize "STR_ALIVE_ied", localize (_args param [0, ""])] call ALIVE_fnc_sendHint };
    };
};
