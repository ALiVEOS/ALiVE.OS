#include "\x\alive\addons\sys_orbatcreator\script_component.hpp"
SCRIPT(fsRealWeapons);

/* ----------------------------------------------------------------------------
Function: ALiVE_fnc_fsRealWeapons

Description:
A loadout read from an exported soldier's class, with the real weapons: an
exported faction's own weapon class (ALiVE_fnc_fsGenWeapon) is named by its
soldiers' classes only. The attachments and magazines are already in the
loadout. Any other weapon stays as it is.

Parameters:
    _loadout - ARRAY - a getUnitLoadout array

Returns:
    ARRAY - a copy

Examples:
    (begin example)
    private _loadout = [getUnitLoadout "NTO_Rifleman"] call ALiVE_fnc_fsRealWeapons;
    (end)

Author:
    Jman
---------------------------------------------------------------------------- */

params [["_loadout", [], [[]]]];

_loadout = +_loadout;
{
    private _w = _loadout param [_x, []];
    if (_w isEqualType [] && {count _w > 0}) then {
        private _real = getText (configFile >> "CfgWeapons" >> (_w select 0) >> "ALiVE_FS_weapon");
        if !(_real isEqualTo "") then { _w set [0, _real] };
    };
} forEach [0, 1, 2];
_loadout
