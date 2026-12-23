#include "\x\alive\addons\sys_patrolrep\script_component.hpp"

SCRIPT(patrolrepOnLoad);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_patrolrepOnLoad
Description:
Handles the onload event for a dialog

Parameters:
_this select 0: DISPLAY - Reference to calling display

Returns:
Nil

See Also:
- <ALIVE_fnc_patrolrep>

Author:
Tupolov
Jman

Peer Reviewed:
nil
---------------------------------------------------------------------------- */

// SPAGHETTI!

private ["_params","_display","_color","_ValueIcon","_ValueSize","_ValueClass","_ValueFill","_class","_brush","_type","_i","_map","_pos","_data"];

_params = _this select 0;

_display = _params select 0;

// Map
_map = _display displayCtrl PATROLREP_MAP;
ctrlMapAnimClear _map;
_map ctrlMapAnimAdd [0.5, 1, position player];
ctrlMapAnimCommit _map;
_map ctrlSetEventHandler ["MouseButtonDown", "_this call ALiVE_fnc_patrolrepOnMapEvent"];

// However the form is closed, Esc included, the start and end markers it drew go with it
_display displayAddEventHandler ["Unload", {
    {
        private _marker = missionNamespace getVariable [_x, ""];
        if (_marker != "") then { deleteMarkerLocal _marker };
    } forEach [QGVAR(mapStartMarker), QGVAR(mapEndMarker)];
}];

// #698 the map always opens satellite (config default; PATROLREP re-centres on the player each open
// rather than restoring a saved view), so reset the terrain-mode flag to keep the Terrain button in
// step. The toggle is a within-session control here.
uinamespace setVariable ["patrolrepTerrainMode", true];

GVAR(epos) = position player;
GVAR(mapState) = "START";

// Ammo
_ammoControl = _display displayctrl AMMO_LIST;

// CAS
_casControl = _display displayctrl CAS_LIST;

// veh
_vehControl = _display displayctrl VEH_LIST;

// veh
_csControl = _display displayctrl CS_LIST;

private _states = [
    ["GREEN", 1],
    ["AMBER", 2],
    ["RED", 3]
];
private _ammoStates = _states + [["BLACK",4]];

{
    _index = _ammoControl lbAdd (_x select 0);
    _ammoControl lbSetData [_index, str(_x select 1)];
} foreach _ammoStates;

{
    _index = _casControl lbAdd (_x select 0);
    _casControl lbSetData [_index, str(_x select 1)];

    _index = _vehControl lbAdd (_x select 0);
    _vehControl lbSetData [_index, str(_x select 1)];

    _index = _csControl lbAdd (_x select 0);
    _csControl lbSetData [_index, str(_x select 1)];
} foreach _states;


// SPOTREPS
private "_spotreps";
_spotreps = {
    private ["_spotControl"];
    _spotControl = _display displayCtrl SPOT_LIST;
    _spotControl lbAdd _key;
};


[[MOD(SYS_spotrep), "state"] call ALIVE_fnc_spotrep, _spotreps] call CBA_fnc_hashEachPair;

// SITREPS
private "_sitreps";
_sitreps = {
    private ["_sitControl"];
    _sitControl = _display displayCtrl SIT_LIST;
    _sitControl lbAdd _key;
};

[[MOD(SYS_sitrep), "state"] call ALIVE_fnc_sitrep, _sitreps] call CBA_fnc_hashEachPair;


// Eyes Only
_eyesControl = _display displayctrl EYES_LIST;
_eyes = [
    ["UNCLASSIFIED (PUBLIC)", "GLOBAL"],
    [format ["CLASSIFIED Confidential (%1 ONLY)", side group player], "SIDE"],
    [format ["CLASSIFIED Secret (%1 ONLY)", getText (((faction player) call ALiVE_fnc_configGetFactionClass) >> "displayName")], "FACTION"],
    [format ["CLASSIFIED Top Secret (%1 ONLY)", group player], "GROUP"],
    ["PRIVATE", "LOCAL"]
];

{
    _index = _eyesControl lbAdd (_x select 0);
    _eyesControl lbSetData [_index, (_x select 1)];
} foreach _eyes;


///--- Initial icon set (after delay to distinguish icon/brush)
[_display] spawn {
        disableSerialization;
        params ["_form"];

        if (isNull _form) exitWith {};

        // Set UI controls to defaults
        ctrlSetText [NAME_VALUE, str(player)];
        ctrlSetText [DTG_VALUE, [date] call ALIVE_fnc_dateToDTG];
        ctrlSetText [SDATE_VALUE, [GVAR(sdate)] call ALIVE_fnc_dateToDTG];
        ctrlSetText [SLOC_VALUE, mapGridPosition (GVAR(spos))];
        ctrlSetText [EDATE_VALUE, [date] call ALIVE_fnc_dateToDTG];
        ctrlSetText [ELOC_VALUE, mapGridPosition (position player)];
        lbSetCurSel [EYES_LIST, 1];

        // in one go, and only while this form is still open: its Unload handler is what clears them
        isNil {
            if (isNull _form) exitWith {};
            private _markerName = "PR" + str(random time + 1);
            private _markers = createMarkerLocal [_markerName + "START", GVAR(spos)];
            _markers setMarkerAlphaLocal 1;
            _markers setMarkerTextLocal "PATROLREP START";
            ["pin", [_markers, "mil_marker_noShadow", "report", markerColor _markers]] call ALiVE_fnc_mapPins;
            GVAR(mapStartMarker) = _markers;

            private _markere = createMarkerLocal [_markerName + "END", (position player)];
            _markere setMarkerAlphaLocal 1;
            _markere setMarkerTextLocal "PATROLREP END";
            ["pin", [_markere, "mil_marker_noShadow", "report", markerColor _markere]] call ALiVE_fnc_mapPins;
            GVAR(mapEndMarker) = _markere;
        };
};

//Sets all static texts toUpper---------------------------------------------------------------------------------------------
_classInsideControls = configfile >> "RscDisplayALiVEPATROLREP" >> "controls";

for "_i" from 0 to (count _classInsideControls - 1) do {   //go to all subclasses
    _current = _classInsideControls select _i;

    //do not toUpper texts inserted by player
    if ( (configName(inheritsFrom(_current)) != "patrolrep_RscEdit")
        && (configName(inheritsFrom(_current)) != "patrolrep_RscText")
        && (configName(inheritsFrom(_current)) != "patrolrep_RscGUIListBox") ) then
    {
        //search inside main controls class
        _idc = getnumber (_current >> "idc");
        _control = _display displayctrl _idc;
        // Set combos to 0
        if (getnumber (_current >> "type") == 4) then {
            _control lbSetCurSel 0;
        } else {
            _control ctrlSetText (toUpper (ctrlText _control));
        };

    };
};
//Sets all static texts toUpper---------------------------------------------------------------------------------------------
