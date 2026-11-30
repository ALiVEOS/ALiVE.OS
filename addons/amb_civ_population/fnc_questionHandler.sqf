/* ----------------------------------------------------------------------------
Function: ALiVE_fnc_questionHandler

Description:
Main handler for questions

Parameters:
String - Question

Returns:
none

Examples:
(begin example)
["Home"] call ALiVE_fnc_questionHandler; //-- Ask where they live
["Insurgents"] call ALiVE_fnc_questionHandler; //-- Ask if they've seen any insurgents
["StrangeBehavior"] call ALiVE_fnc_questionHandler; //-- Ask if they've seen any strange behavior
(end)

Notes:
Civilians will stay stay hostile after becoming hostile (persistent through menu closing)
Civilians may become annoyed when you keep asking questions, which will raise their hostility
Some responses are shared by the hostile and non-hostile sections, this is done to keep a gray line between hostile and non-hostile

See Also:
- nil

Author:
SpyderBlack723
Jman

Peer Reviewed:
nil
---------------------------------------------------------------------------- */

private ["_civData","_civInfo","_hostile","_hostility","_asked","_civ","_answerGiven"];
params [
    ["_logic", objNull],
    ["_question", ""]
];

//-- Set by the case that records an answer. It starts false, or a question that records
//   none reads it undefined after the switch.
_answerGiven = false;

//-- Define control ID's
#define MAINCLASS ALiVE_fnc_civInteract
#define CIVINTERACT_RESPONSELIST (findDisplay 923 displayCtrl 9239)

//-- Get civ hostility
_hostile =  false;
_civData = [_logic, "CivData"] call ALiVE_fnc_hashGet;
_civInfo = [_civData, "CivInfo"] call ALiVE_fnc_hashGet;
_civ = [_logic, "Civ"] call ALiVE_fnc_hashGet;
_civName = name _civ;

private _intelQuality = [_civData, "IntelQuality", [0,1,0,"Stabilize",10,0]] call ALiVE_fnc_hashGet;
private _intelChanceBonus = 0;
private _intelRadiusMultiplier = 1;
private _intelMarkerDuration = 30;
private _exactIntelChance = 10;
private _baseDeceptionChance = 0;
private _personalHostility = ((_civInfo select 1) max 0) min 100;
private _hostileDeceptionChance = 0;

if (_intelQuality isEqualType [] && {count _intelQuality >= 3}) then {
    _intelChanceBonus = ((_intelQuality select 0) max 0) min 40;
    _intelRadiusMultiplier = ((_intelQuality select 1) max 0.35) min 1;
    _intelMarkerDuration = 30 + (((_intelQuality select 2) max 0) min 45);
    if (count _intelQuality >= 5) then {
        _exactIntelChance = ((_intelQuality select 4) max 5) min 85;
    };
    if (count _intelQuality >= 6) then {
        _baseDeceptionChance = ((_intelQuality select 5) max 0) min 40;
    };
};

_hostileDeceptionChance = (_baseDeceptionChance + round (((_personalHostility - 40) max 0) * 0.45)) min 85;

private _passesIntelRoll = {
    params [["_threshold", 50, [0]], ["_bonus", 0, [0]]];

    floor random 100 > ((_threshold - _bonus) max 5)
};

private _passesHostileIntelRoll = {
    params [["_bonus", 0, [0]], ["_minimumThreshold", 25, [0]]];

    floor random 100 > ((_personalHostility - _bonus) max _minimumThreshold)
};

private _scaledIntelRadius = {
    params [["_baseRadius", 50, [0]], ["_multiplier", 1, [0]], ["_minimumRadius", 10, [0]]];

    ((_baseRadius * _multiplier) max _minimumRadius)
};

private _selectFalseIntelPosition = {
    params [["_originPos", [0,0,0], [[]]], ["_actualPos", [0,0,0], [[]]], ["_preferTrap", false, [false]]];

    private _nearbyMines = allMines select {_x distance2D _originPos < 1200};

    if (_preferTrap && {count _nearbyMines > 0} && {floor random 100 < 65}) exitWith {
        getPos (_nearbyMines call BIS_fnc_selectRandom)
    };

    private _falsePos = [_originPos, 250 + ceil random 350] call CBA_fnc_randPos;
    if (_falsePos distance2D _actualPos < 150) then {
        _falsePos = [_falsePos, 175 + ceil random 175] call CBA_fnc_randPos;
    };

    _falsePos
};

private _placeThreatIntelMarker = {
    params [
        ["_actualPos", [0,0,0], [[]]],
        ["_markerName", "Intel", [""]],
        ["_markerColor", "ColorRed", [""]],
        ["_baseRadius", 75, [0]],
        ["_minimumRadius", 18, [0]],
        ["_iconType", "mil_dot", [""]],
        ["_originPos", [0,0,0], [[]]],
        ["_preferTrap", false, [false]]
    ];

    private _searchRadius = [_baseRadius, _intelRadiusMultiplier, _minimumRadius] call _scaledIntelRadius;
    // the ALiVE pin each player sees in place of the icon, if they have ALiVE's pins on
    private _pinKey = switch (_iconType) do { case "mil_circle": {["threat", "civilian"] select (_markerColor == "ColorCIV")}; case "n_installation": {"installation"}; default {"threat"} };
    private _markerPos = +_actualPos;
    private _isDeceptive = _hostile && {floor random 100 < _hostileDeceptionChance};

    if (_isDeceptive) then {
        _markerPos = [_originPos, _actualPos, _preferTrap] call _selectFalseIntelPosition;
    };

    // Tablet Intel Log (Eric on Discord, 25 Oct): the answer as it was drawn, the ellipse's centre and size for a
    // rough one, so the log never shows more than the map did, nor tells a lie apart
    private _fnc_log = {
        params ["_at", "_detail"];
        if (isNil "ALIVE_fnc_intelLog" || {!(missionNamespace getVariable ["ALiVE_c2istar_intelLogEnabled", false])}) exitWith {};
        private _kind = switch (true) do {
            case (_iconType == "n_installation"): { "installation" };
            case (_markerName == "IED"): { "ied" };
            default { "civilian" };
        };
        ["add", [str side group player, faction player, _kind, _at, format ["%1: %2", name _civ, _markerName], _detail, "a civilian"]] call ALIVE_fnc_intelLog;
    };

    if (!_isDeceptive && {floor random 100 < _exactIntelChance}) then {
        private _marker = [str _markerPos, _markerPos, "ICON", [1,1], _markerColor, _markerName, _iconType, "Solid", 0, 0.5, _pinKey] call ALIVE_fnc_createMarkerGlobal;
        [_marker,_intelMarkerDuration] spawn {params ["_marker","_duration"]; sleep _duration; deleteMarker _marker; remoteExec ["", "ALiVE_pin_" + _marker]};
        [_markerPos, "Pointed out the spot"] call _fnc_log;

        "exact"
    } else {
        private _markerCenter = [_markerPos, _searchRadius] call CBA_fnc_randPos;
        private _markerSize = [(_searchRadius max 35), (_searchRadius max 35)];
        private _marker = [str _markerCenter, _markerCenter, "ELLIPSE", _markerSize, _markerColor, _markerName, "n_installation", "FDiagonal", 0, 0.5] call ALIVE_fnc_createMarkerGlobal;
        private _text = [str (str _markerCenter),_markerCenter,"ICON", [0.1,0.1],_markerColor,_markerName, "mil_dot", "FDiagonal",0,0.5] call ALIVE_fnc_createMarkerGlobal;
        [_marker,_text,_intelMarkerDuration] spawn {params ["_marker","_text","_duration"]; sleep _duration; deleteMarker _marker; deleteMarker _text};
        [_markerCenter, format ["Somewhere within %1 m of here", round (_searchRadius max 35)]] call _fnc_log;

        if (_isDeceptive) then {"deceptive"} else {"approximate"};
    };
};

//-- Set questions asked
_asked = ([_civData, "Asked"] call ALiVE_fnc_hashGet) + 1;
[_civData, "Asked", _asked] call ALiVE_fnc_hashSet;

if (!isNil {[_civData, "Hostile"] call ALiVE_fnC_hashGet}) then {
    _hostile = true;
} else {
    // A civilian's own value rests at 30, so only the amount above that counts, and a civilian
    // nobody has upset, in a quiet town, is never hostile in conversation. The threat their town
    // is under still counts in full, as it always has.
    _hostility = (((_civInfo param [4, _civInfo select 1]) - 30) max 0) max (_civInfo select 2);
    if (random 100 < _hostility) then {
        _hostile = true;
        [_civData, "Hostile", true] call ALiVE_fnc_hashSet;
    };
};

//-- Hash new data to logic
[_logic, "CivData", _civData] call ALiVE_fnc_hashSet;

//-- Get previous responses
_answersGiven = [_civData, "AnswersGiven"] call ALiVE_fnc_hashGet;

//-- Clear previous responses
CIVINTERACT_RESPONSELIST ctrlSetText "";

//-- Check if question has already been answered
if ((_question in _answersGiven) and (floor random 100 < 75)) exitWith {
    _response1 = localize "STR_ALIVE_CIV_INTERACT_ANSWERGIVEN_1";
    _response2 = localize "STR_ALIVE_CIV_INTERACT_ANSWERGIVEN_2";
    _response3 = localize "STR_ALIVE_CIV_INTERACT_ANSWERGIVEN_3";
    _response4 = localize "STR_ALIVE_CIV_INTERACT_ANSWERGIVEN_4";
    _response5 = localize "STR_ALIVE_CIV_INTERACT_ANSWERGIVEN_5";
    _response6 = localize "STR_ALIVE_CIV_INTERACT_ANSWERGIVEN_6";
    _response7 = localize "STR_ALIVE_CIV_INTERACT_ANSWERGIVEN_7";
    _response8 = localize "STR_ALIVE_CIV_INTERACT_ANSWERGIVEN_8";
    _response = [_response1,_response2,_response3,_response4,_response5,_response6,_response7,_response8] call BIS_fnc_selectRandom;
    CIVINTERACT_RESPONSELIST ctrlSetText _response;

    //-- Check if civilian is irritated, and show it on the indicator now: this exitWith
    //   leaves the handler before the refresh at its end
    [_logic,"isIrritated", [_hostile,_asked,_civ]] call MAINCLASS;
    [_logic, "refreshHostilityIndicator"] call MAINCLASS;
};

switch (_question) do {

    //-- Where is your home located
    case "Home": {
        _homePos = _civInfo select 0;

        if (!(_hostile) and (floor random 100 > 15)) then {
            _response1 = format [localize "STR_ALIVE_CIV_INTERACT_HOME_NOTHOSTILE_1", _civName];
            _response2 = format [localize "STR_ALIVE_CIV_INTERACT_HOME_NOTHOSTILE_2", _civName];
            _response3 = format [localize "STR_ALIVE_CIV_INTERACT_HOME_NOTHOSTILE_3", _civName];
            _response4 = format [localize "STR_ALIVE_CIV_INTERACT_HOME_NOTHOSTILE_4", _civName];
            _response5 = format [localize "STR_ALIVE_CIV_INTERACT_HOME_NOTHOSTILE_5", _civName];
            _response6 = format [localize "STR_ALIVE_CIV_INTERACT_HOME_NOTHOSTILE_6", _civName];
            _response = [_response1,_response2,_response3,_response4,_response5,_response6] call BIS_fnc_selectRandom;
            CIVINTERACT_RESPONSELIST ctrlSetText _response;

            //-- Create marker on home
            _answersGiven pushBack "Home";_answerGiven = true;
            _markerName = format ["%1's home", _civName];
            _marker = [str _homePos, _homePos, "ICON", [.35, .35], "ColorCIV", _markerName, "mil_circle", "Solid", 0, .5, "civilian"] call ALIVE_fnc_createMarkerGlobal;
            [_marker,_intelMarkerDuration] spawn {params ["_marker","_duration"]; sleep _duration; deleteMarker _marker; remoteExec ["", "ALiVE_pin_" + _marker]};
        } else {
            _response1 = localize "STR_ALIVE_CIV_INTERACT_HOME_HOSTILE_1";
            _response2 = localize "STR_ALIVE_CIV_INTERACT_HOME_HOSTILE_2";
            _response3 = localize "STR_ALIVE_CIV_INTERACT_HOME_HOSTILE_3";
            _response4 = localize "STR_ALIVE_CIV_INTERACT_HOME_HOSTILE_4";
            _response5 = localize "STR_ALIVE_CIV_INTERACT_HOME_HOSTILE_5";
            _response6 = localize "STR_ALIVE_CIV_INTERACT_HOME_HOSTILE_6";
            _response = [_response1,_response2,_response3,_response4,_response5,_response6] call BIS_fnc_selectRandom;
            CIVINTERACT_RESPONSELIST ctrlSetText _response;
        };
    };

    //-- What town do you live in
    case "Town": {
        _homePos = _civInfo select 0;
        _town = [_homePos, 1000, false] call ALIVE_fnc_taskGetNearestLocationName;

        if !(_hostile) then {
            if (floor random 100 > 15) then {
                _response1 = format [localize "STR_ALIVE_CIV_INTERACT_TOWN_NOTHOSTILE_1", _town];
                _response2 = format [localize "STR_ALIVE_CIV_INTERACT_TOWN_NOTHOSTILE_2", _town];
                _response3 = format [localize "STR_ALIVE_CIV_INTERACT_TOWN_NOTHOSTILE_3", _town];
                _response4 = format [localize "STR_ALIVE_CIV_INTERACT_TOWN_NOTHOSTILE_4", _town];
                _response5 = localize "STR_ALIVE_CIV_INTERACT_TOWN_NOTHOSTILE_5";
                _response6 = localize "STR_ALIVE_CIV_INTERACT_TOWN_NOTHOSTILE_6";
                _response = [_response1, _response2, _response3, _response4, _response5, _response6] call BIS_fnc_selectRandom;
                CIVINTERACT_RESPONSELIST ctrlSetText _response;
                _answersGiven pushBack "Town";_answerGiven = true;
            } else {
                _response1 = localize "STR_ALIVE_CIV_INTERACT_TOWN_BADLUCK_1";
                _response2 = localize "STR_ALIVE_CIV_INTERACT_TOWN_BADLUCK_2";
                _response3 = localize "STR_ALIVE_CIV_INTERACT_TOWN_BADLUCK_3";
                _response4 = localize "STR_ALIVE_CIV_INTERACT_TOWN_BADLUCK_4";
                _response5 = localize "STR_ALIVE_CIV_INTERACT_TOWN_BADLUCK_5";
                _response = [_response1,_response2,_response3,_response4,_response5] call BIS_fnc_selectRandom;
                CIVINTERACT_RESPONSELIST ctrlSetText _response;
            };
        } else {
            _response1 = localize "STR_ALIVE_CIV_INTERACT_TOWN_HOSTILE_1";
            _response2 = localize "STR_ALIVE_CIV_INTERACT_TOWN_HOSTILE_2";
            _response3 = localize "STR_ALIVE_CIV_INTERACT_TOWN_HOSTILE_3";
            _response4 = localize "STR_ALIVE_CIV_INTERACT_TOWN_HOSTILE_4";
            _response5 = localize "STR_ALIVE_CIV_INTERACT_TOWN_HOSTILE_5";
            _response6 = localize "STR_ALIVE_CIV_INTERACT_TOWN_HOSTILE_6";
            _response7 = localize "STR_ALIVE_CIV_INTERACT_TOWN_HOSTILE_7";
            _response = [_response1, _response2, _response3, _response4, _response5, _response6, _response7] call BIS_fnc_selectRandom;
            CIVINTERACT_RESPONSELIST ctrlSetText _response;
        };
    };

    //-- Have you seen any IED's nearby
    case "IEDs": {

        _IEDs = [];
        {
            if (_x distance2D (getPos _civ) < 1000) then {_IEDs pushBack _x};
        } forEach allMines;

        if (count _IEDs == 0) then {
            if !(_hostile) then {
                if (floor random 100 > 25) then {
                    _response1 = localize "STR_ALIVE_CIV_INTERACT_IEDS_NOPRESENCE_NOTHOSTILE_1";
                    _response2 = localize "STR_ALIVE_CIV_INTERACT_IEDS_NOPRESENCE_NOTHOSTILE_2";
                    _response3 = localize "STR_ALIVE_CIV_INTERACT_IEDS_NOPRESENCE_NOTHOSTILE_3";
                    _response4 = localize "STR_ALIVE_CIV_INTERACT_IEDS_NOPRESENCE_NOTHOSTILE_4";
                    _response = [_response1, _response2, _response3, _response4] call BIS_fnc_selectRandom;
                    CIVINTERACT_RESPONSELIST ctrlSetText _response;
                    _answersGiven pushBack "IEDs";_answerGiven = true;
                } else {
                    _response1 = localize "STR_ALIVE_CIV_INTERACT_IEDS_BADLUCK_1";
                    _response2 = localize "STR_ALIVE_CIV_INTERACT_IEDS_BADLUCK_2";
                    _response3 = localize "STR_ALIVE_CIV_INTERACT_IEDS_BADLUCK_3";
                    _response4 = localize "STR_ALIVE_CIV_INTERACT_IEDS_BADLUCK_4";
                    _response = [_response1, _response2, _response3, _response4] call BIS_fnc_selectRandom;
                    CIVINTERACT_RESPONSELIST ctrlSetText _response;
                };
            } else {
                _response1 = localize "STR_ALIVE_CIV_INTERACT_IEDS_HOSTILE_1";
                _response2 = localize "STR_ALIVE_CIV_INTERACT_IEDS_HOSTILE_2";
                _response3 = localize "STR_ALIVE_CIV_INTERACT_IEDS_HOSTILE_3";
                _response4 = localize "STR_ALIVE_CIV_INTERACT_IEDS_HOSTILE_4";
                _response5 = localize "STR_ALIVE_CIV_INTERACT_IEDS_HOSTILE_5";
                _response = [_response1, _response2, _response3, _response4, _response5] call BIS_fnc_selectRandom;
                CIVINTERACT_RESPONSELIST ctrlSetText _response;
            };

        } else {
            _iedLocation = getPos (_IEDs call BIS_fnc_selectRandom);

            if !(_hostile) then {
                if (floor random 100 > 25) then {
                    _response1 = localize "STR_ALIVE_CIV_INTERACT_IEDS_PRESENCE3_NOTHOSTILE_1";
                    _response2 = localize "STR_ALIVE_CIV_INTERACT_IEDS_PRESENCE_NOTHOSTILE_2";
                    _response3 = localize "STR_ALIVE_CIV_INTERACT_IEDS_PRESENCE_NOTHOSTILE_3";
                    _response4 = localize "STR_ALIVE_CIV_INTERACT_IEDS_PRESENCE_NOTHOSTILE_4";
                    _response = [_response1, _response2, _response3, _response4] call BIS_fnc_selectRandom;
                    CIVINTERACT_RESPONSELIST ctrlSetText _response;
                    _answersGiven pushBack "IEDs";_answerGiven = true;

                    [_iedLocation, "IED", "ColorRed", 45, 12, "mil_dot", getPos _civ, false] call _placeThreatIntelMarker;
                } else {
                    _response1 = localize "STR_ALIVE_CIV_INTERACT_IEDS_BADLUCK_1";
                    _response2 = localize "STR_ALIVE_CIV_INTERACT_IEDS_BADLUCK_2";
                    _response3 = localize "STR_ALIVE_CIV_INTERACT_IEDS_BADLUCK_3";
                    _response4 = localize "STR_ALIVE_CIV_INTERACT_IEDS_BADLUCK_4";
                    _response = [_response1, _response2, _response3, _response4] call BIS_fnc_selectRandom;
                    CIVINTERACT_RESPONSELIST ctrlSetText _response;
                };
            } else {
                if ([_intelChanceBonus, 35] call _passesHostileIntelRoll) then {
                    _response1 = localize "STR_ALIVE_CIV_INTERACT_IEDS_PRESENCE3_NOTHOSTILE_1";
                    _response2 = localize "STR_ALIVE_CIV_INTERACT_IEDS_PRESENCE_NOTHOSTILE_2";
                    _response3 = localize "STR_ALIVE_CIV_INTERACT_IEDS_PRESENCE_NOTHOSTILE_3";
                    _response4 = localize "STR_ALIVE_CIV_INTERACT_IEDS_PRESENCE_NOTHOSTILE_4";
                    _response = [_response1, _response2, _response3, _response4] call BIS_fnc_selectRandom;
                    CIVINTERACT_RESPONSELIST ctrlSetText _response;
                    _answersGiven pushBack "IEDs";_answerGiven = true;

                    [_iedLocation, "IED", "ColorRed", 60, 15, "mil_dot", getPos _civ, false] call _placeThreatIntelMarker;
                } else {
                    _response1 = localize "STR_ALIVE_CIV_INTERACT_IEDS_HOSTILE_1";
                    _response2 = localize "STR_ALIVE_CIV_INTERACT_IEDS_HOSTILE_2";
                    _response3 = localize "STR_ALIVE_CIV_INTERACT_IEDS_HOSTILE_3";
                    _response4 = localize "STR_ALIVE_CIV_INTERACT_IEDS_HOSTILE_4";
                    _response5 = localize "STR_ALIVE_CIV_INTERACT_IEDS_HOSTILE_5";
                    _response = [_response1, _response2, _response3, _response4, _response5] call BIS_fnc_selectRandom;
                    CIVINTERACT_RESPONSELIST ctrlSetText _response;
                };
            };

        };
    };

    //-- Have you seen any insurgent activity lately
    case "Insurgents": {

        _insurgentFaction = [_logic, "InsurgentFaction"] call ALiVE_fnc_hashGet;
        _pos = getPos _civ;
        _town = [_pos, 1000, false] call ALIVE_fnc_taskGetNearestLocationName;

        // Asked by a player fighting for the insurgents, the same question is about the soldiers hunting them:
        // the groups of any side hostile to his, weighed by the same trust as ever
        // (his side is that of one of the module's insurgent factions)
        if (isNil "_insurgentFaction") then { _insurgentFaction = [] };
        private _insFactions = if (_insurgentFaction isEqualType []) then { _insurgentFaction } else { [_insurgentFaction] };
        private _askerInsurgent = (side group player) in ((_insFactions select { isClass (configFile >> "CfgFactionClasses" >> _x) }) apply { [east, west, independent, civilian] param [getNumber (configFile >> "CfgFactionClasses" >> _x >> "side"), sideUnknown] });
        private _mySide = side group player;

        //-- Get nearby insurgents (multi-faction: leader's faction must be
        //   one of the insurgent factions configured on the module), or for an insurgent asker the soldiers
        _insurgents = [];
        {
            _leader = leader _x;

            if (_askerInsurgent) then {
                // a military side hostile to his, and not one of the insurgent factions themselves
                if (alive _leader && {side _x in [west, east, independent]} && {(_mySide getFriend (side _x)) < 0.6}
                    && {(_insFactions findIf { _x == faction _leader }) < 0} && {_leader distance2D _pos < 1100}) then {
                    _insurgents pushBack _leader;
                };
            } else {
                if (((_insFactions findIf { _x == faction _leader }) > -1) and {_leader distance2D _pos < 1100}) then {
                    _insurgents pushBack _leader;
                };
            };
        } forEach allGroups;
        private _who = ["Insurgents", "Soldiers"] select _askerInsurgent;
        private _fnc_whoColor = { params ["_leader"]; if (!_askerInsurgent) exitWith { "ColorEAST" }; switch (side group _leader) do { case west: {"ColorWEST"}; case east: {"ColorEAST"}; case independent: {"ColorGUER"}; default {"ColorUNKNOWN"} } };

        if (count _insurgents == 0) then {
            //-- Insurgents are not nearby
            if !(_hostile) then {
                if ([40, _intelChanceBonus] call _passesIntelRoll) then {
                    _response1 = localize "STR_ALIVE_CIV_INTERACT_INSURGENTS_NOPRESENCE_NOTHOSTILE_1";
                    _response2 = localize "STR_ALIVE_CIV_INTERACT_INSURGENTS_NOPRESENCE_NOTHOSTILE_2";
                    _response3 = localize "STR_ALIVE_CIV_INTERACT_INSURGENTS_NOPRESENCE_NOTHOSTILE_3";
                    _response4 = localize "STR_ALIVE_CIV_INTERACT_INSURGENTS_NOPRESENCE_NOTHOSTILE_4";
                    _response5 = localize "STR_ALIVE_CIV_INTERACT_INSURGENTS_NOPRESENCE_NOTHOSTILE_5";
                    _response = [_response1, _response2, _response3, _response4,_response5] call BIS_fnc_selectRandom;
                    CIVINTERACT_RESPONSELIST ctrlSetText _response;
                    _answersGiven pushBack "Insurgents";_answerGiven = true;
                } else {
                    _response1 = localize "STR_ALIVE_CIV_INTERACT_INSURGENTS_NOPRESENCE_BADLUCK_1";
                    _response2 = localize "STR_ALIVE_CIV_INTERACT_INSURGENTS_NOPRESENCE_BADLUCK_2";
                    _response3 = localize "STR_ALIVE_CIV_INTERACT_INSURGENTS_NOPRESENCE_BADLUCK_3";
                    _response4 = localize "STR_ALIVE_CIV_INTERACT_INSURGENTS_NOPRESENCE_BADLUCK_4";
                    _response5 = localize "STR_ALIVE_CIV_INTERACT_INSURGENTS_NOPRESENCE_BADLUCK_5";
                    _response = [_response1, _response2, _response3, _response4,_response5] call BIS_fnc_selectRandom;
                    CIVINTERACT_RESPONSELIST ctrlSetText _response;
                };
            } else {
                _response1 = localize "STR_ALIVE_CIV_INTERACT_INSURGENTS_NOPRESENCE_HOSTILE_1";
                _response2 = localize "STR_ALIVE_CIV_INTERACT_INSURGENTS_NOPRESENCE_HOSTILE_2";
                _response3 = localize "STR_ALIVE_CIV_INTERACT_INSURGENTS_NOPRESENCE_HOSTILE_3";
                _response4 = localize "STR_ALIVE_CIV_INTERACT_INSURGENTS_NOPRESENCE_HOSTILE_4";
                _response5 = localize "STR_ALIVE_CIV_INTERACT_INSURGENTS_NOPRESENCE_HOSTILE_5";
                _response = [_response1, _response2, _response3, _response4,_response5] call BIS_fnc_selectRandom;
                CIVINTERACT_RESPONSELIST ctrlSetText _response;
            };
        } else {
            //-- Insurgents are nearby
            if !(_hostile) then {
                //-- Random chance to reveal insurgents
                if ([50, _intelChanceBonus] call _passesIntelRoll) then {
                    //-- Reveal location
                    _response1 = format [localize (["STR_ALIVE_CIV_INTERACT_INSURGENTS_PRESENCE_NOTHOSTILE_1", "STR_ALIVE_CIV_INTERACT_SOLDIERS_PRESENCE_1"] select _askerInsurgent), _town];
                    _response2 = localize (["STR_ALIVE_CIV_INTERACT_INSURGENTS_PRESENCE_NOTHOSTILE_2", "STR_ALIVE_CIV_INTERACT_SOLDIERS_PRESENCE_2"] select _askerInsurgent);
                    _response3 = localize (["STR_ALIVE_CIV_INTERACT_INSURGENTS_PRESENCE_NOTHOSTILE_3", "STR_ALIVE_CIV_INTERACT_SOLDIERS_PRESENCE_3"] select _askerInsurgent);
                    _response4 = localize (["STR_ALIVE_CIV_INTERACT_INSURGENTS_PRESENCE_NOTHOSTILE_4", "STR_ALIVE_CIV_INTERACT_SOLDIERS_PRESENCE_4"] select _askerInsurgent);
                    _response = [_response1, _response2, _response3, _response4] call BIS_fnc_selectRandom;
                    CIVINTERACT_RESPONSELIST ctrlSetText _response;
                    _answersGiven pushBack "Insurgents";_answerGiven = true;

                    //-- Create marker on insurgent group
                    _insurgentLeaders = [_insurgents,[getPos player],{_Input0 distance2D getPos _x},"ASCEND"] call BIS_fnc_sortBy;
                    _insurgentPos = getPos (_insurgentLeaders select 0);
                    [_insurgentPos, _who, [_insurgentLeaders select 0] call _fnc_whoColor, 100, 18, "mil_dot", _pos, false] call _placeThreatIntelMarker;
                    // what the civilian tells becomes known to the side's AI Commander (ALIVE_fnc_taskKnownEnemy "report")
                    if (!isNil "ALIVE_fnc_taskKnownEnemy") then { ["report", str side group player, [_insurgentPos]] call ALIVE_fnc_taskKnownEnemy };
                } else {
                    //-- Don't reveal location
                    _response1 = localize "STR_ALIVE_CIV_INTERACT_INSURGENTS_PRESENCE_BADLUCK_1";
                    _response2 = localize "STR_ALIVE_CIV_INTERACT_INSURGENTS_PRESENCE_BADLUCK_2";
                    _response3 = localize "STR_ALIVE_CIV_INTERACT_INSURGENTS_PRESENCE_BADLUCK_3";
                    _response4 = localize "STR_ALIVE_CIV_INTERACT_INSURGENTS_PRESENCE_BADLUCK_4";
                    _response5 = localize "STR_ALIVE_CIV_INTERACT_INSURGENTS_PRESENCE_BADLUCK_5";
                    _response6 = localize "STR_ALIVE_CIV_INTERACT_INSURGENTS_PRESENCE_BADLUCK_6";
                    _response = [_response1, _response2, _response3, _response4] call BIS_fnc_selectRandom;
                    CIVINTERACT_RESPONSELIST ctrlSetText _response;
                };
            } else {
                if ([_intelChanceBonus, 30] call _passesHostileIntelRoll) then {
                    _response1 = format [localize (["STR_ALIVE_CIV_INTERACT_INSURGENTS_PRESENCE_NOTHOSTILE_1", "STR_ALIVE_CIV_INTERACT_SOLDIERS_PRESENCE_1"] select _askerInsurgent), _town];
                    _response2 = localize (["STR_ALIVE_CIV_INTERACT_INSURGENTS_PRESENCE_NOTHOSTILE_2", "STR_ALIVE_CIV_INTERACT_SOLDIERS_PRESENCE_2"] select _askerInsurgent);
                    _response3 = localize (["STR_ALIVE_CIV_INTERACT_INSURGENTS_PRESENCE_NOTHOSTILE_3", "STR_ALIVE_CIV_INTERACT_SOLDIERS_PRESENCE_3"] select _askerInsurgent);
                    _response4 = localize (["STR_ALIVE_CIV_INTERACT_INSURGENTS_PRESENCE_NOTHOSTILE_4", "STR_ALIVE_CIV_INTERACT_SOLDIERS_PRESENCE_4"] select _askerInsurgent);
                    _response = [_response1, _response2, _response3, _response4] call BIS_fnc_selectRandom;
                    CIVINTERACT_RESPONSELIST ctrlSetText _response;
                    _answersGiven pushBack "Insurgents";_answerGiven = true;

                    _insurgentLeaders = [_insurgents,[getPos player],{_Input0 distance2D getPos _x},"ASCEND"] call BIS_fnc_sortBy;
                    _insurgentPos = getPos (_insurgentLeaders select 0);
                    [_insurgentPos, _who, [_insurgentLeaders select 0] call _fnc_whoColor, 125, 20, "mil_dot", _pos, !_askerInsurgent] call _placeThreatIntelMarker;
                    if (!isNil "ALIVE_fnc_taskKnownEnemy") then { ["report", str side group player, [_insurgentPos]] call ALIVE_fnc_taskKnownEnemy };
                } else {
                    _response1 = localize "STR_ALIVE_CIV_INTERACT_INSURGENTS_PRESENCE_HOSTILE_1";
                    _response2 = localize "STR_ALIVE_CIV_INTERACT_INSURGENTS_PRESENCE_HOSTILE_2";
                    _response3 = localize "STR_ALIVE_CIV_INTERACT_INSURGENTS_PRESENCE_HOSTILE_3";
                    _response4 = localize "STR_ALIVE_CIV_INTERACT_INSURGENTS_PRESENCE_HOSTILE_4";
                    _response5 = localize "STR_ALIVE_CIV_INTERACT_INSURGENTS_PRESENCE_HOSTILE_5";
                    _response = [_response1, _response2, _response3, _response4, _response5] call BIS_fnc_selectRandom;
                    CIVINTERACT_RESPONSELIST ctrlSetText _response;
                };
            };
        };

    };

    //-- Do you know the location of any insurgent hideouts
    case "Hideouts": {
        _installations = [_civData, "Installations"] call ALiVE_fnc_hashGet;
        _actions = [_civData, "Actions"] call ALiVE_fnc_hashGet;
        _installations params ["_factory","_HQ","_depot","_roadblocks"];
        _actions params ["_ambush","_sabotage","_ied","_suicide"];

        if ((_factory isEqualTo []) and (_HQ isEqualTo []) and (_depot isEqualTo []) and (_roadblocks isEqualTo [])) then {

            if !(_hostile) then {
                if ([30, _intelChanceBonus] call _passesIntelRoll) then {
                    _response1 = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_NOPRESENCE_NOTHOSTILE_1";
                    _response2 = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_NOPRESENCE_NOTHOSTILE_2";
                    _response3 = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_NOPRESENCE_NOTHOSTILE_3";
                    _response4 = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_NOPRESENCE_NOTHOSTILE_4";
                    _response5 = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_NOPRESENCE_NOTHOSTILE_5";
                    _response6 = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_NOPRESENCE_NOTHOSTILE_6";
                    _response7 = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_NOPRESENCE_NOTHOSTILE_7";
                    _response8 = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_NOPRESENCE_NOTHOSTILE_8";
                    _response9 = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_NOPRESENCE_NOTHOSTILE_9";
                    _response = [_response1,_response2,_response3,_response4,_response5,_response6,_response7,_response8,_response9] call BIS_fnc_selectRandom;
                    CIVINTERACT_RESPONSELIST ctrlSetText _response;
                    _answersGiven pushBack "Hideouts";_answerGiven = true;
                } else {
                    _response1 = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_NOPRESENCE_BADLUCK_1";
                    _response2 = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_NOPRESENCE_BADLUCK_2";
                    _response3 = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_NOPRESENCE_BADLUCK_3";
                    _response4 = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_NOPRESENCE_BADLUCK_4";
                    _response5 = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_NOPRESENCE_BADLUCK_5";
                    _response = [_response1,_response2,_response3,_response4,_response5] call BIS_fnc_selectRandom;
                    CIVINTERACT_RESPONSELIST ctrlSetText _response;
                };
            } else {
                _response1 = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_NOPRESENCE_HOSTILE_1";
                _response2 = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_NOPRESENCE_HOSTILE_2";
                _response3 = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_NOPRESENCE_HOSTILE_3";
                _response4 = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_NOPRESENCE_HOSTILE_4";
                _response5 = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_NOPRESENCE_HOSTILE_5";
                _response6 = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_NOPRESENCE_HOSTILE_6";
                _response7 = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_NOPRESENCE_HOSTILE_7";
                _response8 = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_NOPRESENCE_HOSTILE_8";
                _response9 = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_NOPRESENCE_HOSTILE_9";
                _response = [_response1,_response2,_response3,_response4,_response5,_response6,_response7,_response8,_response9] call BIS_fnc_selectRandom;
                CIVINTERACT_RESPONSELIST ctrlSetText _response;
            };
        } else {

            private ["_installation","_type","_typeName","_installationData"];
            // with the recruiter in his Recruitment HQ right now, that is what people talk about, 2 times in 3
            private _recruiterTip = [_civData, "RecruiterTip", []] call ALiVE_fnc_hashGet;
            if (isNil "_recruiterTip" || {!(_recruiterTip isEqualType [])}) then { _recruiterTip = [] };
            if (_recruiterTip isNotEqualTo [] && {!(_HQ isEqualTo [])} && {random 1 < 0.67}) then {
                _typeName = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_TYPENAME_RECRUITMENTHQ";_type = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_TYPE_RECRUITMENTHQ";
                _installation = _HQ;
            };
            // the recruiter, named with his HQ once it has been given away: a line more and a marker on him
            private _fnc_recruiterTip = {
                if (_recruiterTip isEqualTo [] || {!(_installation isEqualTo _HQ)}) exitWith {};
                _recruiterTip params ["_tipPos", "_tipWalking"];
                CIVINTERACT_RESPONSELIST ctrlSetText (_response + " " + localize (["STR_ALIVE_CIV_INTERACT_HIDEOUTS_RECRUITER_IN", "STR_ALIVE_CIV_INTERACT_HIDEOUTS_RECRUITER_WALKING"] select _tipWalking));
                [_tipPos, localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_RECRUITER_MARK", "ColorEAST", 60, 10, "mil_dot", getPos _civ, false] call _placeThreatIntelMarker;
            };
            for "_i" from 0 to 3 do {
                _installationArray = _installations call BIS_fnc_selectRandom;

                if (!(_installationArray isEqualTo []) and (isNil "_installation")) then {
                    _index = _installations find _installationArray;
                    switch (str _index) do {
                        case "0": {
                            // War on Drugs (#1080): the insurgents' factories are drug labs
                            if (missionNamespace getVariable ["ALiVE_INS_drugLabsAny", false]) then {
                                _typeName = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_TYPENAME_DRUGLAB";_type = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_TYPE_DRUGLAB";
                            } else {
                                _typeName = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_TYPENAME_IEDFACTORY";_type = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_TYPE_IEDFACTORY";
                            };
                        };
                        case "1": {_typeName = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_TYPENAME_RECRUITMENTHQ";_type = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_TYPE_RECRUITMENTHQ"};
                        case "2": {_typeName = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_TYPENAME_MUNITIONSDEPOT";_type = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_TYPE_MUNITIONSDEPOT"};
                        case "3": {_typeName = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_TYPENAME_ROADBLOCK";_type = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_TYPE_ROADBLOCK"};
                    };
                    _installation = _installationArray;
                };
            };

            if ((isNil "_type") or (isNil "_installation")) exitWith {

                _response1 = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_NOPRESENCE_BADLUCK_1";
                _response2 = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_NOPRESENCE_BADLUCK_2";
                _response3 = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_NOPRESENCE_BADLUCK_3";
                _response4 = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_NOPRESENCE_BADLUCK_4";
                _response5 = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_NOPRESENCE_BADLUCK_5";
                _response = [_response1,_response2,_response3,_response4,_response5] call BIS_fnc_selectRandom;
                CIVINTERACT_RESPONSELIST ctrlSetText _response;
                _answersGiven pushBack "Hideouts";_answerGiven = true;
            };

            if !(_hostile) then {
                if ([60, _intelChanceBonus] call _passesIntelRoll) then {
                    if ([60, _intelChanceBonus] call _passesIntelRoll) then {
                        _response1 = format [localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_PRESENCE_NOTHOSTILE_MAP_1", _type,_typeName];
                        _response2 = format [localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_PRESENCE_NOTHOSTILE_MAP_2", _type,_typeName];
                        _response3 = format [localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_PRESENCE_NOTHOSTILE_MAP_3", _type,_typeName];
                        _response4 = format [localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_PRESENCE_NOTHOSTILE_MAP_4", _type,_typeName];
                        _response5 = format [localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_PRESENCE_NOTHOSTILE_MAP_5", _type,_typeName];
                        _response6 = format [localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_PRESENCE_NOTHOSTILE_MAP_6", _type,_typeName];
                        _response7 = format [localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_PRESENCE_NOTHOSTILE_MAP_7", _type,_typeName];
                        _response8 = format [localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_PRESENCE_NOTHOSTILE_MAP_8", _type,_typeName];
                        _response9 = format [localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_PRESENCE_NOTHOSTILE_MAP_9", _type,_typeName];
                        _response = [_response1,_response2,_response3,_response4,_response5,_response6,_response7,_response8,_response9] call BIS_fnc_selectRandom;
                        CIVINTERACT_RESPONSELIST ctrlSetText _response;
                        _answersGiven pushBack "Hideouts";_answerGiven = true;

                        _installationPos = getPos _installation;
                        [_installationPos, _typeName, "ColorEAST", 100, 18, "n_installation", getPos _civ, false] call _placeThreatIntelMarker;
                        if (!isNil "ALIVE_fnc_taskKnownEnemy") then { ["report", str side group player, [_installationPos]] call ALIVE_fnc_taskKnownEnemy };
                        call _fnc_recruiterTip;
                    } else {
                        _response1 = format [localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_PRESENCE_NOTHOSTILE_1", _type];
                        _response2 = format [localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_PRESENCE_NOTHOSTILE_2", _type];
                        _response3 = format [localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_PRESENCE_NOTHOSTILE_3", _type];
                        _response4 = format [localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_PRESENCE_NOTHOSTILE_4", _type];
                        _response5 = format [localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_PRESENCE_NOTHOSTILE_5", _type];
                        _response6 = format [localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_PRESENCE_NOTHOSTILE_6", _type];
                        _response7 = format [localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_PRESENCE_NOTHOSTILE_7", _type];
                        _response8 = format [localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_PRESENCE_NOTHOSTILE_8", _type];
                        _response9 = format [localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_PRESENCE_NOTHOSTILE_9", _type];
                        _response = [_response1,_response2,_response3,_response4,_response5,_response6,_response7,_response8,_response9] call BIS_fnc_selectRandom;
                        CIVINTERACT_RESPONSELIST ctrlSetText _response;
                        _answersGiven pushBack "Hideouts";_answerGiven = true;
                    };
                } else {
                    _response1 = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_NOPRESENCE_BADLUCK_1";
                	_response2 = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_NOPRESENCE_BADLUCK_2";
                	_response3 = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_NOPRESENCE_BADLUCK_3";
                	_response4 = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_NOPRESENCE_BADLUCK_4";
                	_response5 = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_NOPRESENCE_BADLUCK_5";
                    _response = [_response1,_response2,_response3,_response4,_response5] call BIS_fnc_selectRandom;
                    CIVINTERACT_RESPONSELIST ctrlSetText _response;
                    _answersGiven pushBack "Hideouts";_answerGiven = true;
                };
            } else {
                if ([_intelChanceBonus, 30] call _passesHostileIntelRoll) then {
                    _response1 = format [localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_PRESENCE_NOTHOSTILE_1", _type];
                    _response2 = format [localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_PRESENCE_NOTHOSTILE_2", _type];
                    _response3 = format [localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_PRESENCE_NOTHOSTILE_3", _type];
                    _response4 = format [localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_PRESENCE_NOTHOSTILE_4", _type];
                    _response5 = format [localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_PRESENCE_NOTHOSTILE_5", _type];
                    _response6 = format [localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_PRESENCE_NOTHOSTILE_6", _type];
                    _response7 = format [localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_PRESENCE_NOTHOSTILE_7", _type];
                    _response8 = format [localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_PRESENCE_NOTHOSTILE_8", _type];
                    _response9 = format [localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_PRESENCE_NOTHOSTILE_9", _type];
                    _response = [_response1,_response2,_response3,_response4,_response5,_response6,_response7,_response8,_response9] call BIS_fnc_selectRandom;
                    CIVINTERACT_RESPONSELIST ctrlSetText _response;
                    _answersGiven pushBack "Hideouts";_answerGiven = true;

                    _installationPos = getPos _installation;
                    [_installationPos, _typeName, "ColorEAST", 125, 20, "n_installation", getPos _civ, true] call _placeThreatIntelMarker;
                    if (!isNil "ALIVE_fnc_taskKnownEnemy") then { ["report", str side group player, [_installationPos]] call ALIVE_fnc_taskKnownEnemy };
                    call _fnc_recruiterTip;
                } else {
                    _response1 = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_PRESENCE_HOSTILE_1";
                    _response2 = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_PRESENCE_HOSTILE_2";
                    _response3 = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_PRESENCE_HOSTILE_3";
                    _response4 = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_PRESENCE_HOSTILE_4";
                    _response5 = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_PRESENCE_HOSTILE_5";
                    _response6 = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_PRESENCE_HOSTILE_6";
                    _response7 = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_PRESENCE_HOSTILE_7";
                    _response8 = localize "STR_ALIVE_CIV_INTERACT_HIDEOUTS_PRESENCE_HOSTILE_8";
                    _response = [_response1,_response2,_response3,_response4,_response5,_response6,_response7,_response8] call BIS_fnc_selectRandom;
                    CIVINTERACT_RESPONSELIST ctrlSetText _response;
                    _answersGiven pushBack "Hideouts";_answerGiven = true;
                };
            };
        };
    };

    //-- Have you noticed any strange behavior lately
    case "StrangeBehavior": {
        _hostileCivInfo = [_civData, "HostileCivInfo"] call ALiVE_fnc_hashGet;    //-- [_civ,_homePos,_activeCommands]
        //-- Check if data exists
        if (count _hostileCivInfo == 0) then {
            if !(_hostile) then {
                if ([70, _intelChanceBonus] call _passesIntelRoll) then {
                    _response1 = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_NOPRESENCE_NOTHOSTILE_1";
                    _response2 = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_NOPRESENCE_NOTHOSTILE_2";
                    _response3 = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_NOPRESENCE_NOTHOSTILE_3";
                    _response4 = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_NOPRESENCE_NOTHOSTILE_4";
                    _response5 = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_NOPRESENCE_NOTHOSTILE_5";
                    _response6 = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_NOPRESENCE_NOTHOSTILE_6";
                    _response = [_response1, _response2, _response3, _response4, _response5, _response6] call BIS_fnc_selectRandom;
                    CIVINTERACT_RESPONSELIST ctrlSetText _response;
                    _answersGiven pushBack "StrangeBehavior";_answerGiven = true;
                } else {
                    _response1 = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_NOPRESENCE_BADLUCK_1";
                    _response2 = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_NOPRESENCE_BADLUCK_2";
                    _response3 = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_NOPRESENCE_BADLUCK_3";
                    _response4 = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_NOPRESENCE_BADLUCK_4";
                    _response5 = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_NOPRESENCE_BADLUCK_5";
                    _response6 = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_NOPRESENCE_BADLUCK_6";
                    _response = [_response1, _response2, _response3, _response4, _response5,_response6] call BIS_fnc_selectRandom;
                    CIVINTERACT_RESPONSELIST ctrlSetText _response;
                };
            } else {
                _response1 = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_HOSTILE_1";
                _response2 = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_HOSTILE_2";
                _response3 = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_HOSTILE_3";
                _response4 = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_HOSTILE_4";
                _response5 = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_HOSTILE_5";
                _response6 = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_HOSTILE_6";
                _response7 = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_HOSTILE_7";
                _response = [_response1,_response2,_response3,_response4,_response5,_response6,_response7] call BIS_fnc_selectRandom;
                CIVINTERACT_RESPONSELIST ctrlSetText _response;
                _answersGiven pushBack "StrangeBehavior";_answerGiven = true;
            };
        } else {
            _hostileCivInfo params ["_hostileCiv","_homePos","_activeCommands"];
            _activeCommand = _activeCommands call BIS_fnc_selectRandom;
            _activeCommand = _activeCommand select 0;
            _activePlan = [_logic,"getActivePlan",_activeCommand] call MAINCLASS;

            if (isNil "_activePlan") exitWith {CIVINTERACT_RESPONSELIST ctrlSetText (localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_HOSTILE_7")};

            if (!(_hostile) and ([70, _intelChanceBonus] call _passesIntelRoll)) then {
                _response1 = format [localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_PRESENCE_NOTHOSTILE_1", name _hostileCiv, _activePlan];
                _response2 = format [localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_PRESENCE_NOTHOSTILE_2", name _hostileCiv, _activePlan];
                _response3 = format [localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_PRESENCE_NOTHOSTILE_3", name _hostileCiv, _activePlan];
                _response4 = format [localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_PRESENCE_NOTHOSTILE_4", name _hostileCiv, _activePlan];
                _response5 = format [localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_PRESENCE_NOTHOSTILE_5", name _hostileCiv, _activePlan];
                _response6 = format [localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_PRESENCE_NOTHOSTILE_6", name _hostileCiv, _activePlan];
                _response = [_response1, _response2, _response3, _response4, _response5, _response6] call BIS_fnc_selectRandom;
                CIVINTERACT_RESPONSELIST ctrlSetText _response;
                _answersGiven pushBack "StrangeBehavior";_answerGiven = true;

                if (floor random 100 <= ((35 + (_intelChanceBonus * 0.5)) min 85)) then {
                    switch (str floor random 2) do {
                        case "0": {
                            _response1 = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_PRESENCE_NOTHOSTILE_MAP_1";
                            _response2 = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_PRESENCE_NOTHOSTILE_MAP_2";
                            _response3 = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_PRESENCE_NOTHOSTILE_MAP_3";
                            _response4 = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_PRESENCE_NOTHOSTILE_MAP_4";
                            _response = [_response1, _response2, _response3,_response4] call BIS_fnc_selectRandom;
                            CIVINTERACT_RESPONSELIST ctrlSetText ((ctrlText CIVINTERACT_RESPONSELIST) + _response);

                            _markerName = format ["%1's location", name _hostileCiv];
                            [getPos _hostileCiv, _markerName, "ColorRed", 25, 6, "mil_dot", getPos _civ, false] call _placeThreatIntelMarker;
                        };
                        case "1": {
                            _response1 = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_PRESENCE_NOTHOSTILE_HOME_1";
                            _response2 = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_PRESENCE_NOTHOSTILE_HOME_2";
                            _response3 = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_PRESENCE_NOTHOSTILE_HOME_3";
                            _response4 = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_PRESENCE_NOTHOSTILE_HOME_4";
                            _response = [_response1, _response2, _response3,_response4] call BIS_fnc_selectRandom;
                            CIVINTERACT_RESPONSELIST ctrlSetText ((ctrlText CIVINTERACT_RESPONSELIST) + _response);

                            _markerName = format ["%1's home", name _hostileCiv];
                            [_homePos, _markerName, "ColorRed", 35, 10, "mil_circle", getPos _civ, false] call _placeThreatIntelMarker;
                        };
                    };
                };
            } else {
                if ([_intelChanceBonus, 25] call _passesHostileIntelRoll) then {
                    _response1 = format [localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_PRESENCE_NOTHOSTILE_1", name _hostileCiv, _activePlan];
                    _response2 = format [localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_PRESENCE_NOTHOSTILE_2", name _hostileCiv, _activePlan];
                    _response3 = format [localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_PRESENCE_NOTHOSTILE_3", name _hostileCiv, _activePlan];
                    _response4 = format [localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_PRESENCE_NOTHOSTILE_4", name _hostileCiv, _activePlan];
                    _response5 = format [localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_PRESENCE_NOTHOSTILE_5", name _hostileCiv, _activePlan];
                    _response6 = format [localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_PRESENCE_NOTHOSTILE_6", name _hostileCiv, _activePlan];
                    _response = [_response1, _response2, _response3, _response4, _response5, _response6] call BIS_fnc_selectRandom;
                    CIVINTERACT_RESPONSELIST ctrlSetText _response;
                    _answersGiven pushBack "StrangeBehavior";_answerGiven = true;

                    if (floor random 100 <= ((25 + (_intelChanceBonus * 0.5)) min 70)) then {
                        switch (str floor random 2) do {
                            case "0": {
                                _response1 = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_PRESENCE_NOTHOSTILE_MAP_1";
                                _response2 = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_PRESENCE_NOTHOSTILE_MAP_2";
                                _response3 = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_PRESENCE_NOTHOSTILE_MAP_3";
                                _response4 = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_PRESENCE_NOTHOSTILE_MAP_4";
                                _response = [_response1, _response2, _response3,_response4] call BIS_fnc_selectRandom;
                                CIVINTERACT_RESPONSELIST ctrlSetText ((ctrlText CIVINTERACT_RESPONSELIST) + _response);

                                _markerName = format ["%1's location", name _hostileCiv];
                                [getPos _hostileCiv, _markerName, "ColorRed", 40, 10, "mil_dot", getPos _civ, true] call _placeThreatIntelMarker;
                            };
                            case "1": {
                                _response1 = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_PRESENCE_NOTHOSTILE_HOME_1";
                                _response2 = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_PRESENCE_NOTHOSTILE_HOME_2";
                                _response3 = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_PRESENCE_NOTHOSTILE_HOME_3";
                                _response4 = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_PRESENCE_NOTHOSTILE_HOME_4";
                                _response = [_response1, _response2, _response3,_response4] call BIS_fnc_selectRandom;
                                CIVINTERACT_RESPONSELIST ctrlSetText ((ctrlText CIVINTERACT_RESPONSELIST) + _response);

                                _markerName = format ["%1's home", name _hostileCiv];
                                [_homePos, _markerName, "ColorRed", 50, 12, "mil_circle", getPos _civ, true] call _placeThreatIntelMarker;
                            };
                        };
                    };
                } else {
                    _response1 = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_HOSTILE_1";
                    _response2 = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_HOSTILE_2";
                    _response3 = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_HOSTILE_3";
                    _response4 = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_HOSTILE_4";
                    _response5 = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_HOSTILE_5";
                    _response6 = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_HOSTILE_6";
                    _response7 = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_HOSTILE_7";
                    _response = [_response1,_response2,_response3,_response4,_response5,_response6,_response7] call BIS_fnc_selectRandom;
                    CIVINTERACT_RESPONSELIST ctrlSetText _response;
                    _answersGiven pushBack "StrangeBehavior";_answerGiven = true;
                };
            };
        };
    };

    //-- What is your opinion of our forces
    case "Opinion": {
        private ["_response"];
        // The civilian's own value rather than the reading (the higher of own and town), so a
        // civilian who is calm but too scared to talk in a hostile town can still say so below.
        _personalHostility = _civInfo param [4, _civInfo select 1];
        _townHostility = _civInfo select 2;

        if (((_townHostility / 2.5) > 45) and (floor random 100 > 25) and (_personalHostility < 50)) exitWith {
            _response1 = localize "STR_ALIVE_CIV_INTERACT_OPINION_TOWN_1";
            _response2 = localize "STR_ALIVE_CIV_INTERACT_OPINION_TOWN_2";
            _response3 = localize "STR_ALIVE_CIV_INTERACT_OPINION_TOWN_3";
            _response4 = localize "STR_ALIVE_CIV_INTERACT_OPINION_TOWN_4";
            _response5 = localize "STR_ALIVE_CIV_INTERACT_OPINION_TOWN_5";
            _response6 = localize "STR_ALIVE_CIV_INTERACT_OPINION_TOWN_6";
            _response7 = localize "STR_ALIVE_CIV_INTERACT_OPINION_TOWN_7";
            _response = [_response1, _response2, _response3, _response4, _response5, _response6,_response7] call BIS_fnc_selectRandom;
            CIVINTERACT_RESPONSELIST ctrlSetText _response;

            //-- Irritation is rolled once for every question, after the switch. This
            //   exitWith only leaves the case, so rolling it here as well rolled it twice.
        };

        if !(_hostile) then {
            if (floor random 100 < 70) then {

                //-- Give answer
                if (_personalHostility <= 25) then {
                    _response1 = localize "STR_ALIVE_CIV_INTERACT_OPINION_SUPPORT_STRONG_1";
                    _response2 = localize "STR_ALIVE_CIV_INTERACT_OPINION_SUPPORT_STRONG_2";
                    _response3 = localize "STR_ALIVE_CIV_INTERACT_OPINION_SUPPORT_STRONG_3";
                    _response4 = localize "STR_ALIVE_CIV_INTERACT_OPINION_SUPPORT_STRONG_4";
                    _response5 = localize "STR_ALIVE_CIV_INTERACT_OPINION_SUPPORT_STRONG_5";
                    _response = [_response1, _response2, _response3, _response4, _response5] call BIS_fnc_selectRandom;
                };

                if ((_personalHostility > 25) and (_personalHostility <= 50)) then {
                    _response1 = localize "STR_ALIVE_CIV_INTERACT_OPINION_SUPPORT_MEDIUM_1";
                    _response2 = localize "STR_ALIVE_CIV_INTERACT_OPINION_SUPPORT_MEDIUM_2";
                    _response3 = localize "STR_ALIVE_CIV_INTERACT_OPINION_SUPPORT_MEDIUM_3";
                    _response4 = localize "STR_ALIVE_CIV_INTERACT_OPINION_SUPPORT_MEDIUM_4";
                    _response5 = localize "STR_ALIVE_CIV_INTERACT_OPINION_SUPPORT_MEDIUM_5";
                    _response = [_response1, _response2, _response3, _response4, _response5] call BIS_fnc_selectRandom;
                };

                if ((_personalHostility > 50) and (_personalHostility <= 75)) then {
                    _response1 = localize "STR_ALIVE_CIV_INTERACT_OPINION_SUPPORT_WEAK_1";
                    _response2 = localize "STR_ALIVE_CIV_INTERACT_OPINION_SUPPORT_WEAK_2";
                    _response3 = localize "STR_ALIVE_CIV_INTERACT_OPINION_SUPPORT_WEAK_3";
                    _response4 = localize "STR_ALIVE_CIV_INTERACT_OPINION_SUPPORT_WEAK_4";
                    _response5 = localize "STR_ALIVE_CIV_INTERACT_OPINION_SUPPORT_WEAK_5";
                    _response = [_response1, _response2, _response3, _response4, _response5] call BIS_fnc_selectRandom;
                };

                if ((_personalHostility > 75) and (_personalHostility <= 100)) then {
                    _response1 = localize "STR_ALIVE_CIV_INTERACT_OPINION_OPPOSE_STRONG_1";
                    _response2 = localize "STR_ALIVE_CIV_INTERACT_OPINION_OPPOSE_STRONG_2";
                    _response3 = localize "STR_ALIVE_CIV_INTERACT_OPINION_OPPOSE_STRONG_3";
                    _response4 = localize "STR_ALIVE_CIV_INTERACT_OPINION_OPPOSE_STRONG_4";
                    _response5 = localize "STR_ALIVE_CIV_INTERACT_OPINION_OPPOSE_STRONG_5";
                    _response = [_response1, _response2, _response3, _response4, _response5] call BIS_fnc_selectRandom;
                };

                if (_personalHostility > 100) then {
                    _response1 = localize "STR_ALIVE_CIV_INTERACT_OPINION_OPPOSE_EXTREME_1";
                    _response2 = localize "STR_ALIVE_CIV_INTERACT_OPINION_OPPOSE_EXTREME_2";
                    _response3 = localize "STR_ALIVE_CIV_INTERACT_OPINION_OPPOSE_EXTREME_3";
                    _response4 = localize "STR_ALIVE_CIV_INTERACT_OPINION_OPPOSE_EXTREME_4";
                    _response5 = localize "STR_ALIVE_CIV_INTERACT_OPINION_OPPOSE_EXTREME_5";
                    _response = [_response1, _response2, _response3, _response4, _response5] call BIS_fnc_selectRandom;
                };

                if ((isNil "_response") or (isNil "_personalHostility")) then {_response = localize "STR_ALIVE_CIV_INTERACT_OPINION_NOANSWER_1"};
                CIVINTERACT_RESPONSELIST ctrlSetText _response;
                _answersGiven pushBack "Opinion";_answerGiven = true;
            } else {
                //-- Decline to answer
                _response1 = localize "STR_ALIVE_CIV_INTERACT_OPINION_NOANSWER_1";
                _response2 = localize "STR_ALIVE_CIV_INTERACT_OPINION_NOANSWER_2";
                _response3 = localize "STR_ALIVE_CIV_INTERACT_OPINION_NOANSWER_3";
                _response4 = localize "STR_ALIVE_CIV_INTERACT_OPINION_NOANSWER_4";
                _response5 = localize "STR_ALIVE_CIV_INTERACT_OPINION_NOANSWER_5";
                _response = [_response1, _response2, _response3, _response4, _response5] call BIS_fnc_selectRandom;
                CIVINTERACT_RESPONSELIST ctrlSetText _response;
            };
        } else {
            if (floor random 100 > _personalHostility) then {
                //-- Give answer
                if (_personalHostility <= 25) then {
                    _response1 = localize "STR_ALIVE_CIV_INTERACT_OPINION_SUPPORT_STRONG_1";
                    _response2 = localize "STR_ALIVE_CIV_INTERACT_OPINION_SUPPORT_STRONG_2";
                    _response3 = localize "STR_ALIVE_CIV_INTERACT_OPINION_SUPPORT_STRONG_3";
                    _response4 = localize "STR_ALIVE_CIV_INTERACT_OPINION_SUPPORT_STRONG_4";
                    _response5 = localize "STR_ALIVE_CIV_INTERACT_OPINION_SUPPORT_STRONG_5";
                    _response = [_response1, _response2, _response3, _response4, _response5] call BIS_fnc_selectRandom;
                };

                if ((_personalHostility > 25) and (_personalHostility <= 50)) then {
                    _response1 = localize "STR_ALIVE_CIV_INTERACT_OPINION_SUPPORT_MEDIUM_1";
                    _response2 = localize "STR_ALIVE_CIV_INTERACT_OPINION_SUPPORT_MEDIUM_2";
                    _response3 = localize "STR_ALIVE_CIV_INTERACT_OPINION_SUPPORT_MEDIUM_3";
                    _response4 = localize "STR_ALIVE_CIV_INTERACT_OPINION_SUPPORT_MEDIUM_4";
                    _response5 = localize "STR_ALIVE_CIV_INTERACT_OPINION_SUPPORT_MEDIUM_5";
                    _response = [_response1, _response2, _response3, _response4, _response5] call BIS_fnc_selectRandom;
                };

                if ((_personalHostility > 50) and (_personalHostility <= 75)) then {
                    _response1 = localize "STR_ALIVE_CIV_INTERACT_OPINION_SUPPORT_WEAK_1";
                    _response2 = localize "STR_ALIVE_CIV_INTERACT_OPINION_SUPPORT_WEAK_2";
                    _response3 = localize "STR_ALIVE_CIV_INTERACT_OPINION_SUPPORT_WEAK_3";
                    _response4 = localize "STR_ALIVE_CIV_INTERACT_OPINION_SUPPORT_WEAK_4";
                    _response5 = localize "STR_ALIVE_CIV_INTERACT_OPINION_SUPPORT_WEAK_5";
                    _response = [_response1, _response2, _response3, _response4, _response5] call BIS_fnc_selectRandom;
                };

                if ((_personalHostility > 75) and (_personalHostility <= 100)) then {
                    _response1 = localize "STR_ALIVE_CIV_INTERACT_OPINION_OPPOSE_STRONG_1";
                    _response2 = localize "STR_ALIVE_CIV_INTERACT_OPINION_OPPOSE_STRONG_2";
                    _response3 = localize "STR_ALIVE_CIV_INTERACT_OPINION_OPPOSE_STRONG_3";
                    _response4 = localize "STR_ALIVE_CIV_INTERACT_OPINION_OPPOSE_STRONG_4";
                    _response5 = localize "STR_ALIVE_CIV_INTERACT_OPINION_OPPOSE_STRONG_5";
                    _response = [_response1, _response2, _response3, _response4, _response5] call BIS_fnc_selectRandom;
                };

                if (_personalHostility > 100) then {
                    _response1 = localize "STR_ALIVE_CIV_INTERACT_OPINION_OPPOSE_EXTREME_1";
                    _response2 = localize "STR_ALIVE_CIV_INTERACT_OPINION_OPPOSE_EXTREME_2";
                    _response3 = localize "STR_ALIVE_CIV_INTERACT_OPINION_OPPOSE_EXTREME_3";
                    _response4 = localize "STR_ALIVE_CIV_INTERACT_OPINION_OPPOSE_EXTREME_4";
                    _response5 = localize "STR_ALIVE_CIV_INTERACT_OPINION_OPPOSE_EXTREME_5";
                    _response = [_response1, _response2, _response3, _response4, _response5] call BIS_fnc_selectRandom;
                };

                if ((isNil "_response") or (isNil "_personalHostility")) then {_response = localize "STR_ALIVE_CIV_INTERACT_STRANGEBEHAVIOR_HOSTILE_7"};
                CIVINTERACT_RESPONSELIST ctrlSetText _response;
                _answersGiven pushBack "Opinion";_answerGiven = true;
            } else {
                //-- Decline to answer
                _response1 = localize "STR_ALIVE_CIV_INTERACT_OPINION_NOANSWER_1";
                _response2 = localize "STR_ALIVE_CIV_INTERACT_OPINION_NOANSWER_2";
                _response3 = localize "STR_ALIVE_CIV_INTERACT_OPINION_NOANSWER_3";
                _response4 = localize "STR_ALIVE_CIV_INTERACT_OPINION_NOANSWER_4";
                _response5 = localize "STR_ALIVE_CIV_INTERACT_OPINION_NOANSWER_5";
                _response6 = localize "STR_ALIVE_CIV_INTERACT_OPINION_NOANSWER_6";
                _response = [_response1, _response2, _response3, _response4, _response5,_response6] call BIS_fnc_selectRandom;
                CIVINTERACT_RESPONSELIST ctrlSetText _response;
            };
        };
    };

    //-- What is the general opinion of our forces in your town
    case "TownOpinion": {
        private ["_response"];
        // The civilian's own value rather than the reading (the higher of own and town), so a
        // civilian who is calm but too scared to talk in a hostile town can still say so below.
        _personalHostility = _civInfo param [4, _civInfo select 1];
        _townHostility = _civInfo select 2;

        if (((_townHostility / 2.5) > 45) and (floor random 100 > 25) and (_personalHostility < 50)) exitWith {
            _response1 = "They wouldn't like me talking to you.";
            _response2 = "I can't talk about this.";
            _response3 = "You must leave this place immediately.";
            _response4 = "You are in severe danger here.";
            _response5 = "Please leave before they see you.";
            _response6 = "You must leave immediately.";
            _response7 = "They must not see me talking to you.";
            _response = [_response1, _response2, _response3, _response4, _response5, _response6,_response7] call BIS_fnc_selectRandom;
            CIVINTERACT_RESPONSELIST ctrlSetText _response;

            //-- Irritation is rolled once for every question, after the switch. This
            //   exitWith only leaves the case, so rolling it here as well rolled it twice.
        };

        //-- This really needs to be a switch, couldn't get it to work properly the first time
        if !(_hostile) then {
            if (floor random 100 < 70) then {

                //-- Give answer
                if (_townHostility <= 25) then {
                    _response1 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_SUPPORT_STRONG_1";
                    _response2 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_SUPPORT_STRONG_2";
                    _response3 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_SUPPORT_STRONG_3";
                    _response4 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_SUPPORT_STRONG_4";
                    _response5 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_SUPPORT_STRONG_5";
                    _response = [_response1, _response2, _response3, _response4, _response5] call BIS_fnc_selectRandom;
                };

                if ((_townHostility > 25) and (_townHostility <= 50)) then {
                    _response1 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_SUPPORT_MEDIUM_1";
                    _response2 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_SUPPORT_MEDIUM_2";
                    _response3 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_SUPPORT_MEDIUM_3";
                    _response4 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_SUPPORT_MEDIUM_4";
                    _response5 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_SUPPORT_MEDIUM_5";
                    _response = [_response1, _response2, _response3, _response4, _response5] call BIS_fnc_selectRandom;
                };

                if ((_townHostility > 50) and (_townHostility <= 75)) then {
                    _response1 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_OPPOSE_MEDIUM_1";
                    _response2 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_OPPOSE_MEDIUM_2";
                    _response3 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_OPPOSE_MEDIUM_3";
                    _response4 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_OPPOSE_MEDIUM_4";
                    _response5 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_OPPOSE_MEDIUM_5";
                    _response = [_response1, _response2, _response3, _response4, _response5] call BIS_fnc_selectRandom;
                };

                if ((_townHostility > 75) and (_townHostility <= 100)) then {
                    _response1 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_OPPOSE_STRONG_1";
                    _response2 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_OPPOSE_STRONG_2";
                    _response3 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_OPPOSE_STRONG_3";
                    _response4 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_OPPOSE_STRONG_4";
                    _response5 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_OPPOSE_STRONG_5";
                    _response = [_response1, _response2, _response3, _response4, _response5] call BIS_fnc_selectRandom;
                };

                if (_townHostility > 100) then {
                    _response1 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_OPPOSE_EXTREME_1";
                    _response2 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_OPPOSE_EXTREME_2";
                    _response3 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_OPPOSE_EXTREME_3";
                    _response4 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_OPPOSE_EXTREME_4";
                    _response5 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_OPPOSE_EXTREME_5";
                    _response = [_response1, _response2, _response3, _response4, _response5] call BIS_fnc_selectRandom;
                };

                if ((isNil "_response") or (isNil "_townHostility")) then {_response = localize "STR_ALIVE_CIV_INTERACT_OPINION_NOANSWER_1"};
                CIVINTERACT_RESPONSELIST ctrlSetText _response;
                _answersGiven pushBack "TownOpinion";_answerGiven = true;
            } else {
                //-- Decline to answer
                _response1 = localize "STR_ALIVE_CIV_INTERACT_OPINION_NOANSWER_1";
                _response2 = localize "STR_ALIVE_CIV_INTERACT_OPINION_NOANSWER_2";
                _response3 = localize "STR_ALIVE_CIV_INTERACT_OPINION_NOANSWER_3";
                _response4 = localize "STR_ALIVE_CIV_INTERACT_OPINION_NOANSWER_4";
                _response5 = localize "STR_ALIVE_CIV_INTERACT_OPINION_NOANSWER_5";
                _response = [_response1, _response2, _response3, _response4, _response5] call BIS_fnc_selectRandom;
                CIVINTERACT_RESPONSELIST ctrlSetText _response;
            };
        } else {
            if (floor random 100 > _personalHostility) then {
                //-- Give answer
                if (_townHostility <= 25) then {
                    _response1 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_SUPPORT_STRONG_1";
                    _response2 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_SUPPORT_STRONG_2";
                    _response3 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_SUPPORT_STRONG_3";
                    _response4 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_SUPPORT_STRONG_4";
                    _response5 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_SUPPORT_STRONG_5";
                    _response = [_response1, _response2, _response3, _response4, _response5] call BIS_fnc_selectRandom;
                };

                if ((_townHostility > 25) and (_townHostility <= 50)) then {
                    _response1 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_SUPPORT_MEDIUM_1";
                    _response2 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_SUPPORT_MEDIUM_2";
                    _response3 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_SUPPORT_MEDIUM_3";
                    _response4 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_SUPPORT_MEDIUM_4";
                    _response5 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_SUPPORT_MEDIUM_5";
                    _response = [_response1, _response2, _response3, _response4, _response5] call BIS_fnc_selectRandom;
                };

                if ((_townHostility > 50) and (_townHostility <= 75)) then {
                    _response1 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_OPPOSE_MEDIUM_1";
                    _response2 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_OPPOSE_MEDIUM_2";
                    _response3 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_OPPOSE_MEDIUM_3";
                    _response4 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_OPPOSE_MEDIUM_4";
                    _response5 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_OPPOSE_MEDIUM_5";
                    _response = [_response1, _response2, _response3, _response4, _response5] call BIS_fnc_selectRandom;
                };

                if ((_townHostility > 75) and (_townHostility <= 100)) then {
                    _response1 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_OPPOSE_STRONG_1";
                    _response2 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_OPPOSE_STRONG_2";
                    _response3 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_OPPOSE_STRONG_3";
                    _response4 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_OPPOSE_STRONG_4";
                    _response5 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_OPPOSE_STRONG_5";
                    _response = [_response1, _response2, _response3, _response4, _response5] call BIS_fnc_selectRandom;
                };

                if (_townHostility > 100) then {
                    _response1 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_OPPOSE_EXTREME_1";
                    _response2 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_OPPOSE_EXTREME_2";
                    _response3 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_OPPOSE_EXTREME_3";
                    _response4 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_OPPOSE_EXTREME_4";
                    _response5 = localize "STR_ALIVE_CIV_INTERACT_TOWNOPINION_OPPOSE_EXTREME_5";
                    _response = [_response1, _response2, _response3, _response4, _response5] call BIS_fnc_selectRandom;
                };

                if ((isNil "_response") or (isNil "_townHostility")) then {_response = localize "STR_ALIVE_CIV_INTERACT_OPINION_NOANSWER_1"};
                CIVINTERACT_RESPONSELIST ctrlSetText _response;
                _answersGiven pushBack "TownOpinion";_answerGiven = true;
            } else {
                //-- Decline to answer
                _response1 = localize "STR_ALIVE_CIV_INTERACT_OPINION_NOANSWER_1";
                _response2 = localize "STR_ALIVE_CIV_INTERACT_OPINION_NOANSWER_2";
                _response3 = localize "STR_ALIVE_CIV_INTERACT_OPINION_NOANSWER_3";
                _response4 = localize "STR_ALIVE_CIV_INTERACT_OPINION_NOANSWER_4";
                _response5 = localize "STR_ALIVE_CIV_INTERACT_OPINION_NOANSWER_5";
                _response6 = localize "STR_ALIVE_CIV_INTERACT_OPINION_NOANSWER_6";
                _response = [_response1, _response2, _response3, _response4, _response5,_response6] call BIS_fnc_selectRandom;
                CIVINTERACT_RESPONSELIST ctrlSetText _response;
            };
        };
    };

    //-- What humanitarian aid does the civilian need
    case "Needs": {
        // Lazy-init the civ's per-needs profile on first ask. Random per
        // civ (60% chance each independently), persisted via setVariable
        // broadcast so re-asks - and re-opens by other clients - return
        // the same answer. Drives the player toward Give Ration / Give
        // Water without forcing them to guess.
        if (isNil {_civ getVariable "ALiVE_CivPop_NeedsFood"}) then {
            _civ setVariable ["ALiVE_CivPop_NeedsFood", random 1 < 0.6, true];
        };
        if (isNil {_civ getVariable "ALiVE_CivPop_NeedsWater"}) then {
            _civ setVariable ["ALiVE_CivPop_NeedsWater", random 1 < 0.6, true];
        };
        private _needsFood  = _civ getVariable ["ALiVE_CivPop_NeedsFood", false];
        private _needsWater = _civ getVariable ["ALiVE_CivPop_NeedsWater", false];

        if (_hostile) then {
            _response1 = localize "STR_ALIVE_CIV_INTERACT_NEEDS_HOSTILE_1";
            _response2 = localize "STR_ALIVE_CIV_INTERACT_NEEDS_HOSTILE_2";
            _response3 = localize "STR_ALIVE_CIV_INTERACT_NEEDS_HOSTILE_3";
            _response = [_response1, _response2, _response3] call BIS_fnc_selectRandom;
            CIVINTERACT_RESPONSELIST ctrlSetText _response;
        } else {
            private _stem = switch (true) do {
                case (_needsFood && _needsWater): { "STR_ALIVE_CIV_INTERACT_NEEDS_BOTH" };
                case (_needsFood):                 { "STR_ALIVE_CIV_INTERACT_NEEDS_FOOD" };
                case (_needsWater):                { "STR_ALIVE_CIV_INTERACT_NEEDS_WATER" };
                default                            { "STR_ALIVE_CIV_INTERACT_NEEDS_NOTHING" };
            };
            _response1 = localize format ["%1_1", _stem];
            _response2 = localize format ["%1_2", _stem];
            _response3 = localize format ["%1_3", _stem];
            _response = [_response1, _response2, _response3] call BIS_fnc_selectRandom;
            CIVINTERACT_RESPONSELIST ctrlSetText _response;
            _answersGiven pushBack "Needs"; _answerGiven = true;
        };
    };

    //-- Has anyone been pressuring the civilian (insurgent contact)
    case "Pressure": {
        // Reads the per-civ insurgent-contact flag set by mil_opcom's
        // INS_registerInstallationOnBuilding when an insurgent installation
        // registers onto a building - every civ within 50 m of that building
        // gets flagged. Civs in clean areas keep the default `false` and get
        // the PRESSURE_NONE_* responses; flagged civs get PRESSURE_YES_*.
        //
        // _response1/2/3 are pre-declared `private` at the case scope so
        // the nested if-then-else (insurgent vs none) updates the same
        // variables the outer branch's `BIS_fnc_selectRandom` reads.
        // Without `private`, an assignment inside an inner `then` block
        // would create the variable local to that block and the outer
        // read would get nil.
        private _insurgentContact = _civ getVariable ["ALiVE_CivPop_InsurgentContact", false];
        private _response1 = "";
        private _response2 = "";
        private _response3 = "";

        if (_hostile) then {
            _response1 = localize "STR_ALIVE_CIV_INTERACT_PRESSURE_HOSTILE_1";
            _response2 = localize "STR_ALIVE_CIV_INTERACT_PRESSURE_HOSTILE_2";
            _response3 = localize "STR_ALIVE_CIV_INTERACT_PRESSURE_HOSTILE_3";
            _response = [_response1, _response2, _response3] call BIS_fnc_selectRandom;
            CIVINTERACT_RESPONSELIST ctrlSetText _response;
        } else {
            if (_insurgentContact) then {
                _response1 = localize "STR_ALIVE_CIV_INTERACT_PRESSURE_YES_1";
                _response2 = localize "STR_ALIVE_CIV_INTERACT_PRESSURE_YES_2";
                _response3 = localize "STR_ALIVE_CIV_INTERACT_PRESSURE_YES_3";
            } else {
                _response1 = localize "STR_ALIVE_CIV_INTERACT_PRESSURE_NONE_1";
                _response2 = localize "STR_ALIVE_CIV_INTERACT_PRESSURE_NONE_2";
                _response3 = localize "STR_ALIVE_CIV_INTERACT_PRESSURE_NONE_3";
            };
            _response = [_response1, _response2, _response3] call BIS_fnc_selectRandom;
            CIVINTERACT_RESPONSELIST ctrlSetText _response;
            _answersGiven pushBack "Pressure"; _answerGiven = true;
        };
    };

    //-- Where can I find the town elder (or mayor: the first role in the module's list)
    //   The contact was looked up on the server with the rest of the civilian's data: the
    //   nearest one in their town, the asked-for role first. A willing civilian marks the
    //   house; a hostile one mostly refuses, and when they do answer it goes through the
    //   same marker path as the threat questions, so it may be vague or a lie.
    case "FindRole": {
        private _contact = [_civData, "RoleContact", []] call ALiVE_fnc_hashGet;
        private _wanted = (missionNamespace getVariable ["ALiVE_amb_civ_population_ROLES", []]) param [0, "townelder"];
        private _wantedWord = localize format ["STR_ALIVE_CIV_INTERACT_ACTIONS_ROLE_%1", toUpper _wanted];

        if (_contact isEqualTo []) then {
            _response1 = format [localize "STR_ALIVE_CIV_INTERACT_FINDROLE_NONE_1", _wantedWord];
            _response2 = format [localize "STR_ALIVE_CIV_INTERACT_FINDROLE_NONE_2", _wantedWord];
            _response3 = format [localize "STR_ALIVE_CIV_INTERACT_FINDROLE_NONE_3", _wantedWord];
            _response = [_response1, _response2, _response3] call BIS_fnc_selectRandom;
            CIVINTERACT_RESPONSELIST ctrlSetText _response;
            _answersGiven pushBack "FindRole"; _answerGiven = true;
        } else {
            _contact params ["_flag", "_pos", "_homePos", "_name"];
            private _roleWord = localize format ["STR_ALIVE_CIV_INTERACT_ACTIONS_ROLE_%1", toUpper _flag];
            private _markerText = format ["%1 (%2)", _name, [_roleWord] call CBA_fnc_capitalize];
            _response1 = format [localize "STR_ALIVE_CIV_INTERACT_FINDROLE_NOTHOSTILE_1", _name, _roleWord];
            _response2 = format [localize "STR_ALIVE_CIV_INTERACT_FINDROLE_NOTHOSTILE_2", _name, _roleWord];
            _response3 = format [localize "STR_ALIVE_CIV_INTERACT_FINDROLE_NOTHOSTILE_3", _name, _roleWord];

            if (!(_hostile) and (floor random 100 > 15)) then {
                _response = [_response1, _response2, _response3] call BIS_fnc_selectRandom;
                CIVINTERACT_RESPONSELIST ctrlSetText _response;
                _answersGiven pushBack "FindRole"; _answerGiven = true;

                private _marker = [format ["ALiVE_findRole_%1", str _homePos], _homePos, "ICON", [.35, .35], "ColorCIV", _markerText, "mil_circle", "Solid", 0, .5, "civilian"] call ALIVE_fnc_createMarkerGlobal;
                [_marker,_intelMarkerDuration] spawn {params ["_marker","_duration"]; sleep _duration; deleteMarker _marker; remoteExec ["", "ALiVE_pin_" + _marker]};
            } else {
                if (_hostile && {[_intelChanceBonus, 35] call _passesHostileIntelRoll}) then {
                    _response = [_response1, _response2, _response3] call BIS_fnc_selectRandom;
                    CIVINTERACT_RESPONSELIST ctrlSetText _response;
                    _answersGiven pushBack "FindRole"; _answerGiven = true;

                    [_homePos, _markerText, "ColorCIV", 60, 15, "mil_circle", getPos _civ, false] call _placeThreatIntelMarker;
                } else {
                    _response1 = format [localize "STR_ALIVE_CIV_INTERACT_FINDROLE_HOSTILE_1", _wantedWord];
                    _response2 = format [localize "STR_ALIVE_CIV_INTERACT_FINDROLE_HOSTILE_2", _wantedWord];
                    _response3 = format [localize "STR_ALIVE_CIV_INTERACT_FINDROLE_HOSTILE_3", _wantedWord];
                    _response = [_response1, _response2, _response3] call BIS_fnc_selectRandom;
                    CIVINTERACT_RESPONSELIST ctrlSetText _response;
                };
            };
        };
    };

};

//-- Check if civilian is irritated, once per question: no case rolls it itself
[_logic,"isIrritated", [_hostile,_asked,_civ]] call MAINCLASS;

//-- Refresh the hostility indicator label and tier-driven button
//   states. The irritation post-processing above may have just
//   bumped the civ's posture (UpdateHostility +10 every few
//   questions, scaled by _asked). The player should see the
//   indicator label and any newly-greyed buttons react in real
//   time, not only on the next dialog open.
[_logic, "refreshHostilityIndicator"] call MAINCLASS;

if (_answerGiven) then {
    [_civData, "AnswersGiven", _answersGiven] call ALiVE_fnc_hashSet;
    _civ setVariable ["AnswersGiven",_answersGiven];
    _civ setVariable ["AnswersGiven",_answersGiven, false]; //-- Broadcasting could bring server perf loss with high use (set false to true at risk)
};


/*
Threat outline

ADD THREATS THAT CAN LOWER OR RAISE HOSTILITY DEPENDING ON THE CIVILIANS CURRENT
HOSTILITY AND THE AMOUNT OF QUESTIONS ASKED ALREADY
THREATS TOWARDS LOW HOSTILITY CIVS COULD HAVE A HIGHER CHANCE OF RAISING HOSTILITY
WHILE THREATS TOWARDS HIGH HOSTILITY CIVS COULD HAVE A HIGHER CHANCE (MAKE IT BALANCED)

if (floor random 100 > _hostility) then {
    _hostility = ceil (_hostility / 3);
    _civInfo = [_civInfo select 0, _hostility, _civInfo select 2];
    [_logic, "CivInfo", _civInfo] call ALiVE_fnc_hashSet;
} else {
    if (floor random 100 > 20) then {
        _hostility = ceil (_hostility / 3);
        _civInfo = [_civInfo select 0, _hostility, _civInfo select 2];
        [_logic, "CivInfo", _civInfo] call ALiVE_fnc_hashSet;
    };
};
*/



