private ["_display", "_map"];
([] call ALiVE_fnc_tabletBox) params ["_uiX","_uiY","_uiW","_uiH"];
_display = findDisplay 655555;
_map = _display displayCtrl 655560;

private
[
    "_casArray", "_casUnitLb", "_casUnitText", "_casHelpUnitText", "_casConfirmButton", "_casBaseButton", "_casTaskLb", "_casTaskText",
    "_casTaskHelpText", "_casFlyHeightSlider", "_casFlyHeighSliderText", "_casRadiusSlider", "_casRadiusSliderText", "_supportMarker",
    "_veh", "_status"
];
_casArray = NEO_radioLogic getVariable [format ["NEO_radioCasArray_%1", playerSide], []];
_casUnitLb = _display displayCtrl 655582;
_casUnitText = _display displayCtrl 655583;
_casHelpUnitText = _display displayCtrl 655584;
_casConfirmButton = _display displayCtrl 655585;
_casBaseButton = _display displayCtrl 655586;
_casTaskLb = _display displayCtrl 655587;
_sitRepButton = _display displayCtrl 655625;
_casTaskText = _display displayCtrl 655588;
_casTaskHelpText = _display displayCtrl 655589;
_casFlyHeightSlider = _display displayCtrl 655590;
_casFlyHeighSliderText = _display displayCtrl 655591;
_casRadiusSlider = _display displayCtrl 655592;
_casRadiusSliderText = _display displayCtrl 655593;
_casAttackRunText = _display displayCtrl 655614;
_casAttackRunLB = _display displayCtrl 655613;
_casROELb = _display displayCtrl 655615;
_casROEText = _display displayCtrl 655616;
_supportMarker = NEO_radioLogic getVariable "NEO_supportMarker";
_veh = _casArray select (lbCurSel _casUnitLb) select 0;
_status = _veh getVariable "NEO_radioCasUnitStatus";
[_veh] call NEO_fnc_supportFocusMap; // show the player where the aircraft is

//Status Text
_casHelpUnitText ctrlSetStructuredText parseText (switch (_status) do
{
    case "NONE" : { format ["<t color='#9FD88A' size='0.8' font='PuristaMedium'>%1</t>", localize "STR_ALIVE_CS_UI_UNIT_AVAILABLE"] };
    case "KILLED" : { format ["<t color='#FF7070' size='0.8' font='PuristaMedium'>%1</t>", localize "STR_ALIVE_CS_UI_UNIT_INEFFECTIVE"] };
    case "MISSION" : { format ["<t color='#FFFFFF' size='0.8' font='PuristaMedium'>%1</t>", localize "STR_ALIVE_CS_UI_UNIT_ON_MISSION"] };
    case "RTB" : { format ["<t color='#FFFFFF' size='0.8' font='PuristaMedium'>%1</t>", localize "STR_ALIVE_CS_UI_UNIT_RTB"] };
});

//Marker
uinamespace setVariable ["NEO_casMarkerCreated", nil];
_supportMarker setMarkerAlphaLocal 0;
[[], 0] call NEO_fnc_supportDrawRing; // clear any ring from the previous asset/target

//Base Button
if (_status == "RTB" || _status == "NONE" || _status == "KILLED" || getPos _veh select 2 < 10) then
{
    _casBaseButton ctrlEnable false;
}
else
{
    _casBaseButton ctrlEnable true;
};

//Re-initialize Controls
        { _x ctrlSetPosition [1, 1, (_uiW / 1000), (_uiH / 1000)]; _x ctrlCommit 0; } forEach [_casFlyHeightSlider, _casRadiusSlider];
{ _x ctrlSetText "" } forEach [_casTaskText, _casTaskHelpText, _casROEText, _casFlyHeighSliderText, _casRadiusSliderText, _casAttackRunText];
{ lbClear _x } forEach [_casTaskLb,_casAttackRunLB, _casROELb];
{ _x ctrlSetBackgroundColor [0, 0, 0, 0] } forEach [_casAttackRunLB, _casROELb];

if (_status != "KILLED") then
{
    //Targets Text
    _casTaskText ctrlSetStructuredText parseText format ["<t color='#B4B4B4' size='0.8' font='PuristaMedium'>%1</t>", localize "STR_ALIVE_CS_UI_TASK"];
    _casTaskHelpText ctrlSetStructuredText parseText format ["<t color='#FFFFFF' size='0.8' font='PuristaMedium'>%1</t>", localize "STR_ALIVE_CS_UI_SELECT_TASK"];

    //Tasks LB
    _casTaskLb ctrlEnable true;
    _sitRepButton ctrlEnable true;
    lbClear _casTaskLb;
    {
        _casTaskLb lbAdd (_x select 0);
        _casTaskLb lbSetData [_foreachIndex, (_x select 1)];
    // Display labels are cosmetic; the token in lbData is what fn_casTaskLbSelChanged,
    // fn_casConfirmButton and cas.fsm compare against. ATTACK dispatches as "ATTACK GROUND"
    // (auto-engages everything in the area incl. empty vehicles, honouring a manual laser
    // designation); SEARCH AND DESTROY dispatches as "SAD". ATTACK leads so the default
    // selection (below) arms the weapon + ROE lists straight away.
    } forEach [[localize "STR_ALIVE_CS_UI_CAS_TASK_ATTACK","ATTACK"], [localize "STR_ALIVE_CS_UI_CAS_TASK_SAD","SAD"], [localize "STR_ALIVE_CS_UI_CAS_TASK_LOITER","LOITER"], [(["ESCORT ME", localize "STR_ALIVE_CS_UI_CAS_TASK_ESCORT"] select (isLocalized "STR_ALIVE_CS_UI_CAS_TASK_ESCORT")),"ESCORT"]];

    //GPS
    uinamespace setVariable ["NEO_casMarkerCreated", nil];
    _supportMarker setMarkerAlphaLocal 0;

    //Sliders
    // A plane's attack height is set in feet, 500 to 5,000 ft in 100 ft steps, 1,000 ft unless changed: only
    // heights that work can be chosen (Jman, 17 Dec). A helicopter keeps its three steps (low, medium, high).
    NEO_fnc_casAltText = {
        params ["_ft"];
        private _n = if (_ft >= 1000) then { format ["%1,%2", floor (_ft / 1000), ((str ((_ft mod 1000) + 1000)) select [1, 3])] } else { str _ft };
        // above the plain bomb limit (2,000 ft, fn_casScriptedAttack) the label says so
        if (_ft > 2000) exitWith {
            format [[localize "STR_ALIVE_CS_UI_ALT_FEET_CAP", "Altitude: %1 ft (plain bombs %2 ft)"] select !(isLocalized "STR_ALIVE_CS_UI_ALT_FEET_CAP"), _n, "2,000"]
        };
        private _fmt = if (isLocalized "STR_ALIVE_CS_UI_ALT_FEET") then { localize "STR_ALIVE_CS_UI_ALT_FEET" } else { "Altitude: %1 ft" };
        format [_fmt, _n]
    };
    private _casPlane = !(_veh isKindOf "Helicopter");
    _casFlyHeighSliderText ctrlSetStructuredText parseText format ["<t color='#B4B4B4' size='0.8' font='PuristaMedium'>%1</t>", [localize "STR_ALIVE_CS_UI_ALT_MEDIUM", [1000] call NEO_fnc_casAltText] select _casPlane];
        _casFlyHeighSliderText ctrlSetPosition [0.397304 * _uiW + _uiX, 0.514 * _uiH + _uiY, (0.105169 * _uiW), (0.028 * _uiH)];
    _casFlyHeighSliderText ctrlCommit 0;
        _casFlyHeightSlider ctrlSetPosition [0.402708 * _uiW + _uiX, 0.5508 * _uiH + _uiY, (0.0927966 * _uiW), (0.0196 * _uiH)];
    _casFlyHeightSlider ctrlCommit 0;

    // what the height does for each kind of run, shown on hovering over the slider (blank for a helicopter)
    private _altNote = if (!_casPlane) then { "" } else {
        if (isLocalized "STR_ALIVE_CS_UI_ALT_NOTE") then { localize "STR_ALIVE_CS_UI_ALT_NOTE" } else {
            "Guided bombs and missiles fly at this height, up to 5,000 ft. Plain bombs go no higher than 2,000 ft, or they may not drop. Guns and rockets always attack low."
        }
    };
    // one sentence to a line: on one line it ran over the map and off the screen in French and Russian
    _altNote = (_altNote regexReplace ["\. ", "." + endl]) regexReplace ["。", "。" + endl];
    _casFlyHeightSlider ctrlSetTooltip _altNote;
    // this kind of slider only shows its tooltip while it has the focus, so the pointer over it gives it the focus
    _casFlyHeightSlider ctrlSetEventHandler ["MouseMoving", "params ['_c', '', '', ['_over', false]]; if (_over && {focusedCtrl (ctrlParent _c) isNotEqualTo _c}) then { ctrlSetFocus _c }; false"];
    if (_casPlane) then {
        // hundreds of feet
        _casFlyHeightSlider sliderSetRange [5, 50];
        _casFlyHeightSlider sliderSetspeed [1, 5];
        _casFlyHeightSlider sliderSetPosition 10;
    } else {
        _casFlyHeightSlider sliderSetRange [1, 3];
        _casFlyHeightSlider sliderSetspeed [1, 1];
        _casFlyHeightSlider sliderSetPosition 2;
    };
    _casFlyHeightSlider ctrlSetEventHandler ["SliderPosChanged",
    "
        private [""_slider"", ""_pos"", ""_casFlyHeightSliderText"", ""_text""];
        _slider = _this select 0;
        _pos = round (_this select 1);
        _casFlyHeightSliderText = (findDisplay 655555) displayCtrl 655591;
        _text = if (((sliderRange _slider) select 1) > 3) then {
            [_pos * 100] call NEO_fnc_casAltText
        } else {
            switch (_pos) do
            {
                case 1 : { localize ""STR_ALIVE_CS_UI_ALT_LOW"" };
                case 2 : { localize ""STR_ALIVE_CS_UI_ALT_MEDIUM"" };
                case 3 : { localize ""STR_ALIVE_CS_UI_ALT_HIGH"" };
            }
        };

        _slider sliderSetPosition _pos;
        _casFlyHeightSliderText ctrlSetStructuredText parseText format [""<t color='#B4B4B4' size='0.8' font='PuristaMedium'>%1</t>"", _text];
    "];

    //GPS
    _map ctrlSetEventHandler ["MouseButtonDown", "_this call NEO_fnc_radioMapEvent"];
    uinamespace setVariable ["NEO_radioMapClickArmed", true]; // #698 mirror the map-click handler state for the terrain toggle

    // default-select the first task (ATTACK) so its weapon + ROE sub-lists populate
    // immediately - the task lb's LBSelChanged (wired in fn_radioLbSelChanged) fires
    // fn_casTaskLbSelChanged. Without this the panel showed a highlighted-but-inert
    // first task with blank sub-lists until the player clicked a row.
    _casTaskLb lbSetCurSel 0;
};

//Confirm Button
[] call NEO_fnc_casConfirmButtonEnable;
