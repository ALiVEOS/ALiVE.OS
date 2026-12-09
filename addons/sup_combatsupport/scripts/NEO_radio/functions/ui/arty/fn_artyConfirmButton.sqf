private
[
    "_display", "_artyArray", "_artyConfirmButton", "_artyUnitLb", "_artyOrdnanceTypeLb", "_artyRateOfFireLb",
    "_artyRoundCountLb", "_artyDispersionSlider", "_artyRateDelaySlider", "_battery", "_status", "_supportMarker",
    "_pos", "_type", "_ord", "_rate", "_count", "_dispersion", "_coord"
];
// #940 follow-up: in "first player only" mode, only the current operator may dispatch.
if !(call ALIVE_fnc_combatSupportIsOperator) exitWith { [localize "STR_ALIVE_COMBATSUPPORT", localize "STR_ALIVE_CS_NOTOPERATOR"] call ALIVE_fnc_sendHint; };
_display = findDisplay 655555;

  	    _has_SPE_leFH18 = false;
  	    {
  	    	if(_x select 1 == "SPE_leFH18") then {
  	    		_has_SPE_leFH18 = true;
  	    	}
  	    } forEach SUP_ARTYARRAYS;
  
        _artyArray = []; 
        _artyArray append (NEO_radioLogic getVariable [format ["NEO_radioArtyArray_%1", playerSide], []]);
 
	      if (_has_SPE_leFH18) then { 
	      	if (playerSide != WEST) then {
	        _artyArray append (NEO_radioLogic getVariable [format ["NEO_radioArtyArray_%1", WEST], []]);
	        };
	      };

_audio = NEO_radioLogic getVariable format ["combatsupport_audio", true];
_artyConfirmButton = _display displayCtrl 655597;
_artyUnitLb = _display displayCtrl 655594;
_artyOrdnanceTypeLb = _display displayCtrl 655601;
_artyRateOfFireLb = _display displayCtrl 655603;
_artyRoundCountLb = _display displayCtrl 655605;
_artyDispersionSlider = _display displayCtrl 655609;
_artyRateDelaySlider = _display displayCtrl 655612;
// the AI Commander's guns (F509) go to the server, not to a battery of the players' own
if (["selected"] call NEO_fnc_artyCmdrBoard) exitWith { [] call NEO_fnc_artyCmdrConfirm };
_battery = _artyArray select (lbCurSel _artyUnitLb) select 0; if (!isNil { NEO_radioLogic getVariable "NEO_radioTalkWithArty" }) then { _battery = ((NEO_radioLogic getVariable "NEO_radioTalkWithArty") getVariable "NEO_radioArtyModule") select 0 };
_unit = _artyArray select (lbCurSel _artyUnitLb) select 1;

_status = _battery getVariable "NEO_radioArtyUnitStatus";
_supportMarker = NEO_radioLogic getVariable "NEO_supportMarker";
// a fresh map click takes precedence; otherwise fall back to the last-shot
// marker so a fire mission can be repeated on the same grid without re-clicking
_pos = if (!isNil { uinamespace getVariable "NEO_artyMarkerCreated" }) then {
    getMarkerPos _supportMarker
} else {
    getMarkerPos (NEO_radioLogic getVariable ["NEO_supportMarkerArtyLastShot", _supportMarker])
};
_pos set [2, 0];
_type = "IMMEDIATE";
_ordnanceType = _artyOrdnanceTypeLb lbData (lbCurSel _artyOrdnanceTypeLb);

//_ord = [_battery, _ordnanceType] CALL ALIVE_fnc_GetMagazineType;
_ord = [_battery, _ordnanceType] CALL ALIVE_fnc_getArtyMagazineType;
// a battery with no rounds of any kind it can fire (all set to 0 in the module) has nothing in the round list.
// The order went out with no round: the gun could not be ranged, so it was offered a move and drove to the
// target (#1208)
if (_ordnanceType == "" || {_ord isEqualTo ""}) exitWith { hint localize "STR_ALIVE_CS_UI_NOROUND" };

_rate = switch (_artyRateOfFireLb lbData (lbCurSel _artyRateOfFireLb)) do
{
    case "RAPID" : { 0 };
    case "STAGGERED" : { round (sliderPosition _artyRateDelaySlider) };
    case DEFAULT { 0 };
};
_count = (parseNumber (_artyRoundCountLb lbData (lbCurSel _artyRoundCountLb))) max 1;
_dispersion = sliderPosition _artyDispersionSlider;
_coord = _pos call BIS_fnc_posToGrid;
_callsign = _artyArray select (lbCurSel _artyUnitLb) select 2; if (!isNil { NEO_radioLogic getVariable "NEO_radioTalkWithArty" }) then { _callsign = ((NEO_radioLogic getVariable "NEO_radioTalkWithArty") getVariable "NEO_radioArtyModule") select 1 };
_callsignPlayer = (format ["%1", group player]) call NEO_fnc_callsignFix;

//Dislog from player
[[player,["STR_ALIVE_CS_MSG_48", _callsign, _callSignPlayer, _coord select 0, _coord select 1, "$STR_ALIVE_CS_WORD_IMMEDIATE", _ordnanceType, _count, _dispersion, _rate],"side"],"NEO_fnc_messageBroadcast",true,false] spawn BIS_fnc_MP;


if (_audio) then {
    player kbAddtopic["ALIVE_SUPP_protocol", "a3\modules_f\supports\kb\protocol.bikb"];
    _battery kbAddtopic["ALIVE_SUPP_protocol", "a3\modules_f\supports\kb\protocol.bikb"];

    player kbTell [_battery, "ALIVE_SUPP_protocol", "Artillery_Request", "GROUP"];
};


//NEW TASK
_battery setVariable ["NEO_radioArtyNewTask", [_type, _ordnanceType, _rate, _count, _dispersion, _pos, _unit, _ord, _callsignPlayer, player], true];

// for the War Room's live feed (Statistics)
if (!isNil "ALIVE_sys_statistics_fnc_feedEvent") then {
    [["Event","SupportCall"], ["support","Artillery"], ["callsign",_callsign], ["side",str playerSide], ["PlayerName",name player], ["pos",[round (_pos select 0), round (_pos select 1)]], ["task",format ["%1 x%2", _ordnanceType, _count]]] call ALIVE_sys_statistics_fnc_feedEvent;
};

// show the panel the battery is engaged the moment the mission is called - the
// FSM only flips the status to MISSION once it actually fires (after crew-up and
// the ranging round), which left Confirm active and the status reading
// "available" until then. The FSM re-affirms MISSION when it fires, or corrects
// to RESPONSE a moment later if the target is out of range.
_battery setVariable ["NEO_radioArtyUnitStatus", "MISSION", true];

// where this battery last fired, for every player: picking it on the tablet again pans the map
// there, the spot a follow-up mission is usually called on (AshTray on Discord, 4 Nov)
_battery setVariable ["NEO_radioArtyLastTarget", +_pos, true];

// the click is spent on this mission: a later Relocate asks for a new spot. Kept, Relocate took the target grid
// itself and sent the battery onto its own target (#1208). Another mission on this grid still uses the marker
// left at it (NEO_supportMarkerArtyLastShot below)
uinamespace setVariable ["NEO_artyMarkerCreated", nil];

// remember where this fire mission was called. A marker at the target grid that
// stays on the map after the tablet closes, so a ranging round can be followed
// by a fire-for-effect on the same spot without hunting the map for it again
// (danger close, or expert mode with no unit icons). Local like every marker
// here, overwritten each mission, and deliberately left out of the tablet's
// marker-hide on close and on unit re-select so it persists.
private _lastShotMarker = NEO_radioLogic getVariable ["NEO_supportMarkerArtyLastShot", ""];
if (_lastShotMarker == "") then {
    _lastShotMarker = createMarkerLocal ["NEO_supportMarkerArtyLastShot", _pos];
    // ALiVE's strike target pin when the player has its pins on, Arma's otherwise (ALiVE_fnc_mapPins)
    ["pin", [_lastShotMarker, "hd_Destroy_noShadow", "strikeTarget", "ColorOrange"]] call ALiVE_fnc_mapPins;
    NEO_radioLogic setVariable ["NEO_supportMarkerArtyLastShot", _lastShotMarker];
};
_lastShotMarker setMarkerPosLocal _pos;
_lastShotMarker setMarkerTextLocal format [localize "STR_ALIVE_CS_UI_MARKER_LAST_FIRE", mapGridPosition _pos];
_lastShotMarker setMarkerAlphaLocal 1;

//Interface
[lbCurSel 655565] call NEO_fnc_radioRefreshUi;
