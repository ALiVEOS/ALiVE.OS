#include "\x\alive\addons\mil_ied\script_component.hpp"
SCRIPT(addActionIED);

if (!(hasInterface)) exitWith {};

// Add action to IED
private _debug = (MOD(mil_ied) getVariable ["debug", false]);

if (isServer && _debug) then {["addActionIED running."] call ALiVE_fnc_dump};

// Condition hides the action once the container has been disarmed (the
// container stays in the world but the charge has been recovered), and
// only offers it to qualifying engineers / EOD specialists. _this in an
// addAction condition is the caller; ALiVE_mil_ied is the client-side
// module logic carrying the configured detection device.
{
_x addAction [
    "<t color='#ff0000'>Disarm IED</t>",
    {
        params ["_target", "_caller", "_id"];
        private _ied = _target getVariable ["ALiVE_IED_coverOf", objNull];
        if (isNull _ied) then { _this call ALiVE_fnc_disarmIED } else { [_ied, _caller, -1] call ALiVE_fnc_disarmIED };
    },
    "",
    6,
    false,
    true,
    "",
    "!((_target getVariable ['ALiVE_IED_coverOf', _target]) getVariable ['ALiVE_IED_Disarmed', false]) && {[_this, (ALiVE_mil_ied getVariable ['IED_Detection_Device', 'MineDetector'])] call ALiVE_fnc_iedUnitQualifies}",
    3
];
// clutter lying on top of the IED carries the action too, as it can be what the player is looking at (#1286)
} forEach ([_this, _this getVariable ["ALiVE_IED_cover", objNull]] select { !isNull _x });

_this call ALiVE_fnc_aceMenu_addActionIED;
