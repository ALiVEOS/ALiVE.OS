#include "script_component.hpp"

LOG(MSG_INIT);

// ALiVE's entry in CBA's Addon Options, in Eden and in game (#1083). Each player's own choice, kept in
// their profile; the setting's value is the variable of the same name.
// Opening a module section in Eden closes the module's other open sections, or leaves them open
// (fnc_edenSectionCollapse.sqf).
[
    "ALiVE_edenSectionsCloseOthers", "LIST",
    [localize "STR_ALIVE_SETTINGS_SECTIONS", localize "STR_ALIVE_SETTINGS_SECTIONS_COMMENT"],
    [localize "STR_ALIVE_SETTINGS_CATEGORY", localize "STR_ALIVE_SETTINGS_EDEN"],
    [[true, false], [localize "STR_ALIVE_SETTINGS_SECTIONS_CLOSE", localize "STR_ALIVE_SETTINGS_SECTIONS_KEEP"], 0]
] call CBA_fnc_addSetting;
// which sections a module not opened before shows open
[
    "ALiVE_edenSectionsFirstOpen", "LIST",
    [localize "STR_ALIVE_SETTINGS_FIRSTOPEN", localize "STR_ALIVE_SETTINGS_FIRSTOPEN_COMMENT"],
    [localize "STR_ALIVE_SETTINGS_CATEGORY", localize "STR_ALIVE_SETTINGS_EDEN"],
    [["first", "none", "all"], [localize "STR_ALIVE_SETTINGS_FIRSTOPEN_FIRST", localize "STR_ALIVE_SETTINGS_FIRSTOPEN_NONE", localize "STR_ALIVE_SETTINGS_FIRSTOPEN_ALL"], 0]
] call CBA_fnc_addSetting;
// how many rows ALiVE's picker lists show before they scroll (fnc_edenListToggle.sqf)
[
    "ALiVE_edenPickerRows", "LIST",
    [localize "STR_ALIVE_SETTINGS_PICKERROWS", localize "STR_ALIVE_SETTINGS_PICKERROWS_COMMENT"],
    [localize "STR_ALIVE_SETTINGS_CATEGORY", localize "STR_ALIVE_SETTINGS_EDEN"],
    [[4, 6, 8], [localize "STR_ALIVE_SETTINGS_ROWS_4", localize "STR_ALIVE_SETTINGS_ROWS_6", localize "STR_ALIVE_SETTINGS_ROWS_8"], 0]
] call CBA_fnc_addSetting;
// settings that only apply to another choice (a module's show/hide rules, fnc_edenSectionCollapse.sqf):
// hidden, greyed out, or all shown
[
    "ALiVE_edenRuleMode", "LIST",
    [localize "STR_ALIVE_SETTINGS_RULES", localize "STR_ALIVE_SETTINGS_RULES_COMMENT"],
    [localize "STR_ALIVE_SETTINGS_CATEGORY", localize "STR_ALIVE_SETTINGS_EDEN"],
    [["hide", "dim", "off"], [localize "STR_ALIVE_SETTINGS_RULES_HIDE", localize "STR_ALIVE_SETTINGS_RULES_DIM", localize "STR_ALIVE_SETTINGS_RULES_OFF"], 0]
] call CBA_fnc_addSetting;
// the ALiVE logo at the top of a module's settings
[
    "ALiVE_edenShowLogo", "CHECKBOX",
    [localize "STR_ALIVE_SETTINGS_LOGO", localize "STR_ALIVE_SETTINGS_LOGO_COMMENT"],
    [localize "STR_ALIVE_SETTINGS_CATEGORY", localize "STR_ALIVE_SETTINGS_EDEN"],
    true
] call CBA_fnc_addSetting;

// ALiVE > Game: each player's own preferences in a mission. None lets a player past a limit the
// mission maker set (#1083).
// starting view distance, inside the View Distance module's minimum and maximum (fnc_vDist.sqf)
["ALiVE_prefViewDistance", "SLIDER", [localize "STR_ALIVE_SETTINGS_VD", localize "STR_ALIVE_SETTINGS_VD_COMMENT"], [localize "STR_ALIVE_SETTINGS_CATEGORY", localize "STR_ALIVE_SETTINGS_GAME"], [0, 20000, 0, 0]] call CBA_fnc_addSetting;
// starting object view distance, inside the View Distance module's minimum, its object maximum and the view distance (fnc_vDist.sqf)
["ALiVE_prefObjectViewDistance", "SLIDER", [localize "STR_ALIVE_SETTINGS_OVD", localize "STR_ALIVE_SETTINGS_OVD_COMMENT"], [localize "STR_ALIVE_SETTINGS_CATEGORY", localize "STR_ALIVE_SETTINGS_GAME"], [0, 20000, 0, 0]] call CBA_fnc_addSetting;
// starting terrain detail, the View Distance module's tiers 1 to 5, inside its minimum and maximum (fnc_vDist.sqf)
["ALiVE_prefTerrainGrid", "LIST", [localize "STR_ALIVE_SETTINGS_TG", localize "STR_ALIVE_SETTINGS_TG_COMMENT"], [localize "STR_ALIVE_SETTINGS_CATEGORY", localize "STR_ALIVE_SETTINGS_GAME"], [[0, 1, 2, 3, 4, 5], [localize "STR_ALIVE_SETTINGS_MISSION", localize "STR_ALIVE_SETTINGS_TG_1", localize "STR_ALIVE_SETTINGS_TG_2", localize "STR_ALIVE_SETTINGS_TG_3", localize "STR_ALIVE_SETTINGS_TG_4", localize "STR_ALIVE_SETTINGS_TG_5"], 0]] call CBA_fnc_addSetting;
// player tags hidden, or shorter than the mission's (fnc_playertags.sqf)
["ALiVE_prefTagsHide", "CHECKBOX", [localize "STR_ALIVE_SETTINGS_TAGSHIDE", localize "STR_ALIVE_SETTINGS_TAGSHIDE_COMMENT"], [localize "STR_ALIVE_SETTINGS_CATEGORY", localize "STR_ALIVE_SETTINGS_GAME"], false] call CBA_fnc_addSetting;
["ALiVE_prefTagDistance", "SLIDER", [localize "STR_ALIVE_SETTINGS_TAGDIST", localize "STR_ALIVE_SETTINGS_TAGDIST_COMMENT"], [localize "STR_ALIVE_SETTINGS_CATEGORY", localize "STR_ALIVE_SETTINGS_GAME"], [0, 100, 0, 0]] call CBA_fnc_addSetting;
// the vehicle crew list's side of the screen, or off (fnc_crewinfo.sqf)
["ALiVE_prefCrewInfo", "LIST", [localize "STR_ALIVE_SETTINGS_CREW", localize "STR_ALIVE_SETTINGS_CREW_COMMENT"], [localize "STR_ALIVE_SETTINGS_CATEGORY", localize "STR_ALIVE_SETTINGS_GAME"], [["MODULE", "RIGHT", "LEFT", "OFF"], [localize "STR_ALIVE_SETTINGS_MISSION", localize "STR_ALIVE_SETTINGS_RIGHT", localize "STR_ALIVE_SETTINGS_LEFT", localize "STR_ALIVE_SETTINGS_OFF"], 0]] call CBA_fnc_addSetting;
// how C2ISTAR task updates are shown (ALIVE_fnc_taskSubtitle); no "off", the hold countdown needs a way in
["ALiVE_prefTaskMessages", "LIST", [localize "STR_ALIVE_SETTINGS_MSG", localize "STR_ALIVE_SETTINGS_MSG_COMMENT"], [localize "STR_ALIVE_SETTINGS_CATEGORY", localize "STR_ALIVE_SETTINGS_GAME"], [["subtitle", "hint", "chat"], [localize "STR_ALIVE_SETTINGS_MSG_SUB", localize "STR_ALIVE_SETTINGS_MSG_HINT", localize "STR_ALIVE_SETTINGS_MSG_CHAT"], 0]] call CBA_fnc_addSetting;
// how the AI Commander's Report Mission Critical Events and Force Report lines are shown (ALIVE_fnc_radioBroadcast); chat is HQ side chat, as before
["ALiVE_prefCommanderMessages", "LIST", [localize "STR_ALIVE_SETTINGS_CMDMSG", localize "STR_ALIVE_SETTINGS_CMDMSG_COMMENT"], [localize "STR_ALIVE_SETTINGS_CATEGORY", localize "STR_ALIVE_SETTINGS_GAME"], [["subtitle", "hint", "chat"], [localize "STR_ALIVE_SETTINGS_MSG_SUB", localize "STR_ALIVE_SETTINGS_MSG_HINT", localize "STR_ALIVE_SETTINGS_MSG_CHAT"], 2]] call CBA_fnc_addSetting;
// target tasks of one kind under one entry in the task list (fnc_taskHandlerClient)
["ALiVE_prefTaskGroup", "CHECKBOX", [localize "STR_ALIVE_SETTINGS_TASKGROUP", localize "STR_ALIVE_SETTINGS_TASKGROUP_COMMENT"], [localize "STR_ALIVE_SETTINGS_CATEGORY", localize "STR_ALIVE_SETTINGS_GAME"], true] call CBA_fnc_addSetting;
// the map screen's task list 4 grid units wider, so long task names aren't cut off (XEH_postInit.sqf)
["ALiVE_prefWideTaskList", "CHECKBOX", [localize "STR_ALIVE_SETTINGS_WIDELIST", localize "STR_ALIVE_SETTINGS_WIDELIST_COMMENT"], [localize "STR_ALIVE_SETTINGS_CATEGORY", localize "STR_ALIVE_SETTINGS_GAME"], true] call CBA_fnc_addSetting;
// ALiVE's pins for tasks, units, FOBs and rally points on the map and in the task list (Arma's own icons on the side's NATO frame), (the default), or Arma's own markers (ALIVE_fnc_taskCreateMarker, ALIVE_fnc_taskHandlerClient, ALiVE_fnc_mapPins)
["ALiVE_prefTaskPins", "LIST", [localize "STR_ALIVE_SETTINGS_PINS", localize "STR_ALIVE_SETTINGS_PINS_COMMENT"], [localize "STR_ALIVE_SETTINGS_CATEGORY", localize "STR_ALIVE_SETTINGS_GAME"], [["default", "alive"], [localize "STR_ALIVE_SETTINGS_PINS_DEFAULT", localize "STR_ALIVE_SETTINGS_PINS_ALIVE"], 1], 0, {
    // FOBs and rally points pick their pin from this too, so they redraw straight away
    if (!isNil "ALiVE_mapPins_reg") then { ["refresh"] call ALiVE_fnc_mapPins };
}] call CBA_fnc_addSetting;
// ALiVE writes the names of its own map markers itself, each moved clear of other names and icons (ALiVE_fnc_mapPins)
["ALiVE_prefMapLayer", "CHECKBOX", [localize "STR_ALIVE_SETTINGS_MAPLAYER", localize "STR_ALIVE_SETTINGS_MAPLAYER_COMMENT"], [localize "STR_ALIVE_SETTINGS_CATEGORY", localize "STR_ALIVE_SETTINGS_GAME"], true, 0, {
    if (!isNil "ALiVE_mapPins_reg") then { ["refresh"] call ALiVE_fnc_mapPins };
}] call CBA_fnc_addSetting;
// how solid ALiVE's map pins are, 20 to 100 percent; their names stay solid (ALiVE_fnc_mapPinsLayout, ALiVE_fnc_mapPinsDraw)
["ALiVE_prefPinOpacity", "SLIDER", [localize "STR_ALIVE_SETTINGS_PINALPHA", localize "STR_ALIVE_SETTINGS_PINALPHA_COMMENT"], [localize "STR_ALIVE_SETTINGS_CATEGORY", localize "STR_ALIVE_SETTINGS_GAME"], [20, 100, 100, 0], 0, {
    if (!isNil "ALiVE_mapPins_reg") then { ["refresh"] call ALiVE_fnc_mapPins };
}] call CBA_fnc_addSetting;
// scroll wheel or ACE for rally points, talking to soldiers and FOBs (rallyInit, C2ISTAR, fobActions)
["ALiVE_prefInterface", "LIST", [localize "STR_ALIVE_SETTINGS_UI", localize "STR_ALIVE_SETTINGS_UI_COMMENT"], [localize "STR_ALIVE_SETTINGS_CATEGORY", localize "STR_ALIVE_SETTINGS_GAME"], [["MODULE", "SCROLL", "ACE", "BOTH"], [localize "STR_ALIVE_SETTINGS_MISSION", localize "STR_ALIVE_SETTINGS_UI_SCROLL", localize "STR_ALIVE_SETTINGS_UI_ACE", localize "STR_ALIVE_SETTINGS_UI_BOTH"], 0]] call CBA_fnc_addSetting;
// Local saves in the mission's own save file rather than the profile file every mission shares (ALiVE_fnc_storeFile)
["ALiVE_storeMissionFile", "CHECKBOX", [localize "STR_ALIVE_SETTINGS_MISSIONFILE", localize "STR_ALIVE_SETTINGS_MISSIONFILE_COMMENT"], [localize "STR_ALIVE_SETTINGS_CATEGORY", localize "STR_ALIVE_SETTINGS_SERVER"], true, 1] call CBA_fnc_addSetting;
// clears other missions' old copies out of the shared profile file, off by default: see "flush" in ALiVE_fnc_storeFile (#1193)
["ALiVE_storeClearOldCopies", "CHECKBOX", [localize "STR_ALIVE_SETTINGS_CLEARCOPIES", localize "STR_ALIVE_SETTINGS_CLEARCOPIES_COMMENT"], [localize "STR_ALIVE_SETTINGS_CATEGORY", localize "STR_ALIVE_SETTINGS_SERVER"], false, 1] call CBA_fnc_addSetting;
// with that off, one RPT line a session saying how many old copies there are ("[ALiVE Data] [Old saves]")
["ALiVE_storeOldCopiesNote", "CHECKBOX", [localize "STR_ALIVE_SETTINGS_OLDCOPIESNOTE", localize "STR_ALIVE_SETTINGS_OLDCOPIESNOTE_COMMENT"], [localize "STR_ALIVE_SETTINGS_CATEGORY", localize "STR_ALIVE_SETTINGS_SERVER"], true, 1] call CBA_fnc_addSetting;
// ALiVE > Server: the group name a server registered with the old War Room had in its alive.cfg. ALiVEPlugIn
// passed it on and the saves made then are named after it; the plugin is no longer called (ALIVE_fnc_DataInit).
["ALiVE_dataGroupName", "EDITBOX", [localize "STR_ALIVE_SETTINGS_GROUPNAME", localize "STR_ALIVE_SETTINGS_GROUPNAME_COMMENT"], [localize "STR_ALIVE_SETTINGS_CATEGORY", localize "STR_ALIVE_SETTINGS_SERVER"], "", 1] call CBA_fnc_addSetting;
// ALiVE's scroll-wheel actions in a colour of the player's choosing, off by default (ALiVE_fnc_actionTitle)
["ALiVE_prefActionColourOn", "CHECKBOX", [localize "STR_ALIVE_SETTINGS_ACTCOL_ON", localize "STR_ALIVE_SETTINGS_ACTCOL_ON_COMMENT"], [localize "STR_ALIVE_SETTINGS_CATEGORY", localize "STR_ALIVE_SETTINGS_GAME"], false] call CBA_fnc_addSetting;
["ALiVE_prefActionColour", "COLOR", [localize "STR_ALIVE_SETTINGS_ACTCOL", localize "STR_ALIVE_SETTINGS_ACTCOL_COMMENT"], [localize "STR_ALIVE_SETTINGS_CATEGORY", localize "STR_ALIVE_SETTINGS_GAME"], [0.788, 0.443, 0.157]] call CBA_fnc_addSetting;
// the tablet artwork: as the mission sets (by default, picked by scenario), or one era always (ALiVE_fnc_tabletEra)
["ALiVE_prefTabletEra", "LIST", [localize "STR_ALIVE_SETTINGS_TABLET", localize "STR_ALIVE_SETTINGS_TABLET_COMMENT"], [localize "STR_ALIVE_SETTINGS_CATEGORY", localize "STR_ALIVE_SETTINGS_GAME"], [["auto", "modern", "coldwar", "vietnam", "ww2"], [localize "STR_ALIVE_SETTINGS_MISSION", localize "STR_ALiVE_TABLET_MODERN", localize "STR_ALiVE_TABLET_COLDWAR", localize "STR_ALiVE_TABLET_VIETNAM", localize "STR_ALiVE_TABLET_WW2"], 0]] call CBA_fnc_addSetting;
// ALiVE's hints (ALIVE_fnc_sendHint): how long one stays up, its text size and the logo. Where the hint box sits
// and how big it is are the game's own, in Options > Game > Layout (#1173)
["ALiVE_prefHintDuration", "SLIDER", [localize "STR_ALIVE_SETTINGS_HINTTIME", localize "STR_ALIVE_SETTINGS_HINTTIME_COMMENT"], [localize "STR_ALIVE_SETTINGS_CATEGORY", localize "STR_ALIVE_SETTINGS_GAME"], [0, 60, 0, 0]] call CBA_fnc_addSetting;
["ALiVE_prefHintSize", "LIST", [localize "STR_ALIVE_SETTINGS_HINTSIZE", localize "STR_ALIVE_SETTINGS_HINTSIZE_COMMENT"], [localize "STR_ALIVE_SETTINGS_CATEGORY", localize "STR_ALIVE_SETTINGS_GAME"], [[1, 0.8], [localize "STR_ALIVE_SETTINGS_HINTSIZE_NORMAL", localize "STR_ALIVE_SETTINGS_HINTSIZE_SMALL"], 0]] call CBA_fnc_addSetting;
["ALiVE_prefHintLogo", "CHECKBOX", [localize "STR_ALIVE_SETTINGS_HINTLOGO", localize "STR_ALIVE_SETTINGS_HINTLOGO_COMMENT"], [localize "STR_ALIVE_SETTINGS_CATEGORY", localize "STR_ALIVE_SETTINGS_GAME"], true] call CBA_fnc_addSetting;

// ALiVE > Diagnostics: the server's record for the War Room, development builds only (ALiVE_fnc_diagnostics).
// The server's value counts; the War Room's own switch, ALiVE_WR_diagOn, overrides it once set.
["ALiVE_diagEnabled", "CHECKBOX", [localize "STR_ALIVE_SETTINGS_DIAG", localize "STR_ALIVE_SETTINGS_DIAG_COMMENT"], [localize "STR_ALIVE_SETTINGS_CATEGORY", localize "STR_ALIVE_SETTINGS_DIAGCAT"], true, 1] call CBA_fnc_addSetting;
// Started once the mission runs; does nothing in a release build. The function exists only once addons/main
// has been rebuilt, so a game still on the old build skips it.
if (isServer && {!is3DEN}) then {
    [] spawn { waitUntil {time > 0}; if (!isNil "ALiVE_fnc_diagnostics") then { [] call ALiVE_fnc_diagnostics } };
};

// Every module's own areas (TAOR, blacklist, CQB's lists, the air commander's airspace) out of sight at once, on
// every machine with a screen, from the first module init on that machine (ALIVE_fnc_dumpModuleInit). Each module
// also hides its own when it starts, but they start one after another, and a module late in a cold start left its
// area on the briefing map for minutes. Measured on the rig: a module's settings are not there yet when its object
// init runs, and a mission keeps the setting expressions it was saved with, so the first module init is the
// earliest point every module's settings can be read.
// Fields by module, never by name alone: Logistics keeps vehicle classes under "blacklist".
ALiVE_moduleAreaFields = createHashMapFromArray [
    ["ALiVE_mil_placement", ["taor", "blacklist"]],
    ["ALiVE_civ_placement", ["taor", "blacklist"]],
    ["ALiVE_amb_civ_placement", ["taor", "blacklist"]],
    ["ALiVE_mil_ied", ["taor", "blacklist"]],
    ["ALiVE_mil_cqb", ["whitelist", "blacklist"]],
    ["ALiVE_mil_ato", ["airspace", "airspaceBlacklist"]]
];
ALiVE_moduleAreaSweep = {
    if (!hasInterface || {is3DEN}) exitWith {};
    {
        private _logic = _x;
        {
            // the comma separated text the mission maker typed, or a list when a script made the module
            private _value = _logic getVariable [_x, ""];
            private _names = [];
            if (_value isEqualType []) then { _names = _value };
            if (_value isEqualType "") then { _names = (_value splitString ",") apply { _x trim [" ", 0] } };
            {
                if (_x isEqualType "" && {_x != ""} && {markerShape _x != ""}) then { _x setMarkerAlphaLocal 0 };
            } forEach _names;
        } forEach (ALiVE_moduleAreaFields getOrDefault [typeOf _logic, []]);
    } forEach (allMissionObjects "Logic");
};

// C2ISTAR task clock: mission time less the seconds ALiVE's auto pause has held the mission, so task
// deadlines wait with it (fnc_pauseModulesAuto.sqf). serverTime in multiplayer, time in single player
// (as fnc_siteClock). Equals that base when auto pause is off or has never fired. Defined here so it
// exists on every machine before any task code runs.
ALiVE_fnc_taskTime = {
    private _base = [time, serverTime] select isMultiplayer;
    private _at = missionNamespace getVariable ["ALiVE_PAUSEMODULES_PAUSEDAT", -1];
    private _total = missionNamespace getVariable ["ALiVE_PAUSEMODULES_PAUSEDTOTAL", 0];
    if (_at >= 0) then { _total = _total + (serverTime - _at) };
    _base - _total
};

// A man inside an object (#1207): something solid whose top is between his knees and 1.9 m over his feet, with
// nothing over him when looking up from his knees, so he is in it rather than under a roof or a net. A building
// is left alone, as men are put in buildings on purpose. Returns true if he was in one; with move true he goes to
// the nearest spot within 20 m that the same test calls clear (rings out from him; the engine's own empty-spot
// search counted a heap of garbage bags as room for a man). Men in vehicles and men held on a floor are skipped.
ALiVE_fnc_unitInObject = {
    params ["_u", ["_move", false]];
    if (isNull _u || {vehicle _u != _u} || {_u getVariable ["ALiVE_garrisonHeld", false]}) exitWith { false };
    private _fnc_in = {
        params ["_feet", "_u"];
        private _hit = (lineIntersectsSurfaces [_feet vectorAdd [0, 0, 2], _feet vectorAdd [0, 0, 0.4], _u, objNull, true, 1, "GEOM", "NONE"]) param [0, []];
        private _obj = _hit param [2, objNull];
        // a camo net slopes to the ground at its edges, and seen from under that edge it shows no underside
        !isNull _obj && {!(_obj isKindOf "Man")} && {(_obj buildingPos -1) isEqualTo []} && {((toLower typeOf _obj) find "camonet") < 0}
            && {(((_hit select 0) select 2) - (_feet select 2)) < 1.9}
            && {((lineIntersectsSurfaces [_feet vectorAdd [0, 0, 0.4], _feet vectorAdd [0, 0, 2.2], _u, objNull, true, 1, "GEOM", "NONE"]) findIf { (_x select 2) isEqualTo _obj }) < 0}
    };
    private _feet = getPosASL _u;
    if !([_feet, _u] call _fnc_in) exitWith { false };
    if (_move) then {
        private _clear = [];
        {
            private _r = _x;
            for "_a" from 0 to 315 step 45 do {
                private _c = (ASLToAGL _feet) getPos [_r, _a];
                _c set [2, 0];
                if (!surfaceIsWater _c && {!([AGLToASL _c, _u] call _fnc_in)} && {(lineIntersectsSurfaces [(AGLToASL _c) vectorAdd [0, 0, 2], (AGLToASL _c) vectorAdd [0, 0, 0.4], _u, objNull, true, 1, "GEOM", "NONE"]) isEqualTo []}) exitWith { _clear = _c };
            };
            if (_clear isNotEqualTo []) exitWith {};
        } forEach [1.5, 3, 5, 8, 12, 20];
        // a line for each of the first 20 moved, so a report of men standing in the open beside a camp can be
        // traced to this without a busy server writing one per soldier
        ALiVE_unitInObjectMoved = (missionNamespace getVariable ["ALiVE_unitInObjectMoved", 0]) + 1;
        private _hitObj = ((lineIntersectsSurfaces [_feet vectorAdd [0, 0, 2], _feet vectorAdd [0, 0, 0.4], _u, objNull, true, 1, "GEOM", "NONE"]) param [0, []]) param [2, objNull];
        if (ALiVE_unitInObjectMoved <= 20) then {
            ["ALiVE: %1 was inside %2 at %3, so he was moved %4", _u, typeOf _hitObj, mapGridPosition (ASLToAGL _feet), if (_clear isEqualTo []) then { "nowhere (no clear spot within 20 m)" } else { format ["%1 m", round (_clear distance2D (ASLToAGL _feet))] }] call ALiVE_fnc_dump;
        };
        if (_clear isNotEqualTo []) then { _u setPosATL _clear };
    };
    true
};

// Mortar pit (#1194): sandbags on three sides of a static mortar, 2.6 m out, open at the back where the crew
// gets in. Left out where sandbags already stand within 4 m of the gun (a composition that brings its own).
// Takes the gun's position and direction; returns the sandbags made, so a caller that removes the gun can
// remove them too. Server only: the sandbags are global objects.
ALiVE_fnc_mortarPit = {
    params [["_p", [], [[]]], ["_d", 0, [0]]];
    if (count _p < 2 || {surfaceIsWater _p}) exitWith { [] };
    if ((nearestObjects [_p, [], 4]) findIf { private _t = toLower typeOf _x; (_t find "bagfence") >= 0 || {(_t find "sandbag") >= 0} } > -1) exitWith { [] };
    private _bags = [];
    {
        private _a = _d + _x;
        private _bag = createVehicle ["Land_BagFence_Long_F", _p getPos [2.6, _a], [], 0, "CAN_COLLIDE"];
        _bag setDir _a;
        _bag setVectorUp (surfaceNormal (getPosATL _bag));
        _bags pushBack _bag;
    } forEach [0, 90, 270];
    _bags
};
// The same for every static mortar among a group's profiles. The spot is checked first, as the mortar's
// spawn would check it, and the mortar is then kept on it (exactPosition): checked only when it spawned, the
// pit's own sandbags made the spot look taken and the mortar was moved out, 10 m or more from its pit (#1207).
ALiVE_fnc_mortarPitsForProfiles = {
    params [["_profiles", [], [[]]]];
    {
        private _class = [_x, "vehicleClass", ""] call ALIVE_fnc_hashGet;
        if (([_x, "type", ""] call ALIVE_fnc_hashGet) == "vehicle" && {_class isKindOf "StaticMortar"}) then {
            private _pos = [_x, "position", []] call ALIVE_fnc_hashGet;
            private _dir = [_x, "direction", 0] call ALIVE_fnc_hashGet;
            if (count _pos >= 2 && {!surfaceIsWater _pos}) then {
                private _fit = [_class, _pos, 100, "auto", _dir] call ALiVE_fnc_findVehicleSpawnPosition;
                if (count _fit >= 2) then {
                    _pos = _fit select 0;
                    _dir = _fit select 1;
                    [_x, "position", _pos] call ALIVE_fnc_profileVehicle;
                    [_x, "direction", _dir] call ALIVE_fnc_profileVehicle;
                    if (count ([_x, "despawnPosition", []] call ALIVE_fnc_hashGet) > 0) then { [_x, "despawnPosition", _pos] call ALIVE_fnc_profileVehicle };
                };
                [_x, "exactPosition", true] call ALIVE_fnc_hashSet;
                [_pos, _dir] call ALiVE_fnc_mortarPit;
            };
        };
    } forEach _profiles;
};
// ...and for every static mortar standing within a radius, as a composition brings them.
ALiVE_fnc_mortarPitsNear = {
    params [["_pos", [], [[]]], ["_radius", 30, [0]]];
    { [getPosATL _x, getDir _x] call ALiVE_fnc_mortarPit } forEach (nearestObjects [_pos, ["StaticMortar"], _radius]);
};

// One line saying exactly what this install is, first thing in the log. Which
// build a report came from has had to be worked out from which diagnostic lines
// happen to be present, and getting that wrong has cost a reporter a wasted test
// run more than once.
//
// The version is read from the packed config rather than from the macro, so it
// reports what actually shipped. With file patching on, the loose source and the
// packed config can disagree, and it is the packed one a report is really about.
// The macro is only a fallback for when the config cannot be read at all.
private _aliveVersion = getText (configFile >> "CfgPatches" >> QUOTE(ADDON) >> "versionStr");
if (_aliveVersion isEqualTo "") then {
    _aliveVersion = format ["%1.%2.%3.%4", MAJOR, MINOR, PATCHLVL, QUOTE(BUILD)];
};
private _buildType = getText (configFile >> "CfgPatches" >> QUOTE(ADDON) >> "buildType");
if (_buildType isEqualTo "") then { _buildType = BUILDTYPE; };
//
// Arma reports its own version as one integer, 222 for 2.22, and printing that
// straight out gives "Arma 222.153995", which is not how the version is written
// anywhere else and not what a reporter will quote back. Split it, keeping the
// leading zero so 2.06 does not come out as 2.6. Anything unexpected is printed
// as-is rather than risking an error in the earliest hook we have.
private _fmtArmaVersion = {
    params ["_raw"];

    if !(_raw isEqualType 0) exitWith {str _raw};

    private _minor = _raw mod 100;
    private _minorStr = str _minor;
    if (_minor < 10) then { _minorStr = "0" + _minorStr; };

    format ["%1.%2", floor (_raw / 100), _minorStr]
};
private _builtFor = [CLUSTERBUILD];
["ALiVE %1 %2 | built for Arma %3 build %4 | running on %5 build %6",
    _aliveVersion, _buildType,
    [_builtFor select 2] call _fmtArmaVersion, _builtFor select 3,
    [productVersion select 2] call _fmtArmaVersion, productVersion select 3] call ALiVE_fnc_dump;

// Airside exclusion cache. Declared at the earliest hook on every machine so
// the hot path can read plain globals rather than fall back to a getVariable,
// and so anything reaching the test before the server has finished building
// reads empty instead of erroring on an undefined variable.
//
// Empty means no airfield, and every consumer short-circuits on that one
// comparison. See ALiVE_fnc_buildAirsideCache for the shapes.
if (isServer || {isNil "ALiVE_airsideFields"}) then { ALiVE_airsideFields = [] };

// Where the airfield search actually looked, and how far, recorded per place it looked
// at rather than per airfield it found. Stride 3: x, y, radius searched.
//
// This exists because the bounds above cannot answer "could anything have been found
// here". They measure the airfield features that survived a cap on how many are kept,
// so on a busy field they come out smaller than the ground that was actually swept.
// Anything deciding whether a search can be skipped has to measure against the ground.
ALiVE_airsideSurveyed = [];

// False until a build has finished, and set here so a restart cannot leave a stale true
// standing. An empty list on its own says nothing: it reads the same before the build
// has run as it does on a map with no airfields, and those two need opposite answers.
// Local classification data belongs to this mission; never broadcast object identities.
ALiVE_airfieldRetainedSurveys = [];
ALiVE_airsideRegisteredBounds = nil;
// a player joining mid-mission may already hold the server's broadcast copies of these two
// (the Player FOBs plane preview reads them): only the server starts them afresh
if (isServer || {isNil "ALiVE_airsideCacheReady"}) then { ALiVE_airsideCacheReady = false };
ALiVE_airsideCacheBuilding = nil;

// Shared clock for ALiVE systems which doesn't count time spent in pause menu
private _simulationTimeNow = diag_tickTime;
ALiVE_isGamePaused = isGamePaused;
ALiVE_simulationTime = _simulationTimeNow;
ALiVE_simulationTimeLastUpdate = _simulationTimeNow;

//Set ALiVE Interaction menu on custom userkey 20 and if none is defined fallback to 221 App key
if ((count ActionKeys "User20") > 0) then {
    SELF_INTERACTION_KEY = [(ActionKeys "User20" select 0),[false,false,false]];
} else {
    SELF_INTERACTION_KEY = [221,[false,false,false]];
};

["ALiVE","openMenu", "Open Menu (Requires Restart)", {playsound "HintCollapse"}, {}, SELF_INTERACTION_KEY] call CBA_fnc_addKeybind;

// 3DEN editor-time OPCOM<->placement faction-sync validator.
//
// Registered in preInit because XEH_postInit does NOT fire in pure-
// Eden editor mode (no scenario = no mission post-init). PreInit
// always fires and at that point the 3DEN editor display is already
// loaded (CBA's "3DEN item list preloaded" log precedes PreInit
// start in Eden sessions).
//
// Notify-only - does NOT auto-fix (placement modules' `faction`
// field is single-value, so auto-adding would silently destroy the
// mission-maker's existing choice).
if (is3DEN) then {
    // Event names per BI wiki Arma_3:_Eden_Editor_Event_Handlers
    // (verified valid enum values - earlier guesses like
    // OnConnectionChanged / OnAttributesChanged throw "Unknown enum
    // value" at registration):
    //   OnEntityAttributeChanged - fires when an entity's attribute
    //                              is changed (via dialog OR via
    //                              script commands).
    //   OnConnectingEnd          - fires when user finishes drawing
    //                              a sync connection line between
    //                              two entities.
    //   OnMissionPreview         - fires when user hits Play/Preview
    //                              (last-chance safety net).
    // 500ms debounce inside the validator collapses bursts of these
    // events into one run.
    // CfgFunctions may not be compiled in pure-Eden mode (no scenario
    // = no mission preInit = BI's own CfgFunctions phase may be skipped).
    // Inline-compile the validators that use editor-local names, and only fill
    // missing CfgFunctions globals. In normal mission contexts those globals
    // are compileFinal and must not be overwritten.
    ALiVE_edenFactionValidator = compile preprocessFileLineNumbers "\x\alive\addons\main\fnc_edenValidateOpcomFactions.sqf";
    ALiVE_edenValidateFactionCompilerSync = compile preprocessFileLineNumbers "\x\alive\addons\main\fnc_edenValidateFactionCompilerSync.sqf";
    // leaf function (config reads + get3DENAttribute only, no ALiVE deps)
    if (isNil "ALIVE_fnc_edenArtilleryDependencyCheck") then {
        ALIVE_fnc_edenArtilleryDependencyCheck = compile preprocessFileLineNumbers "\x\alive\addons\main\fnc_edenArtilleryDependencyCheck.sqf";
    };

    // Class picker write back. Compiled here rather than reached through
    // CfgFunctions because that phase does not run in the editor, so a function
    // registered that way is simply never defined and calling it does nothing at
    // all, silently.
    ALIVE_fnc_edenApplyGarrisonList = compile preprocessFileLineNumbers "\x\alive\addons\sys_classpicker\fnc_edenApplyGarrisonList.sqf";

    // Settings that moved to another module (#1155): an older mission's values are copied to where the setting
    // lives now when it is opened. preInit runs again on each mission load here, so this spawn does too; once
    // moved, nothing is left to move. Waits for the editor and the mission's entities, never in a preview.
    ALIVE_fnc_edenMoveSettings = compile preprocessFileLineNumbers "\x\alive\addons\main\fnc_edenMoveSettings.sqf";
    [] spawn {
        waitUntil { uiSleep 1; is3DEN && {worldName != ""} && {!is3DENPreview} && {!isNull (findDisplay 313)} };
        uiSleep 2;
        if (!is3DENPreview) then { [] call ALIVE_fnc_edenMoveSettings };
    };
    // and on a mission opened from inside the editor, in case preInit does not run again for it; a second run
    // finds nothing left to move
    add3DENEventHandler ["OnMissionLoad", {
        [] spawn { uiSleep 2; if (!isNil "ALIVE_fnc_edenMoveSettings" && {!is3DENPreview}) then { [] call ALIVE_fnc_edenMoveSettings } };
    }];

    // The faction classes entry in the editor's right click menu, for the same
    // reason. It has been in the menu for years reaching a function that is not
    // defined while the editor is open, so clicking it has been doing nothing.
    // Guarded, because in a mission the CfgFunctions copy is compileFinal.
    if (isNil "ALIVE_fnc_copyFactionClasses") then {
        ALIVE_fnc_copyFactionClasses = compile preprocessFileLineNumbers "\x\alive\addons\ui\fnc_copyFactionClasses.sqf";
    };

    // Sharing a scenario's ALiVE setup as a preset, from the same menu and for
    // the same reason: the editor never runs the CfgFunctions phase, so these
    // have to be compiled here to exist while somebody is in the editor.
    ALIVE_fnc_presetCollect = compile preprocessFileLineNumbers "\x\alive\addons\sys_presets\fnc_presetCollect.sqf";
    ALIVE_fnc_presetShare = compile preprocessFileLineNumbers "\x\alive\addons\sys_presets\fnc_presetShare.sqf";
    ALIVE_fnc_presetPlace = compile preprocessFileLineNumbers "\x\alive\addons\sys_presets\fnc_presetPlace.sqf";
    ALIVE_fnc_presetLoad = compile preprocessFileLineNumbers "\x\alive\addons\sys_presets\fnc_presetLoad.sqf";
    ALIVE_fnc_presetLibrary = compile preprocessFileLineNumbers "\x\alive\addons\sys_presets\fnc_presetLibrary.sqf";
    ALIVE_fnc_presetWindow = compile preprocessFileLineNumbers "\x\alive\addons\sys_presets\fnc_presetWindow.sqf";
    ALIVE_fnc_presetWorldAt = compile preprocessFileLineNumbers "\x\alive\addons\sys_presets\fnc_presetWorldAt.sqf";
    ALIVE_fnc_presetPlaceClick = compile preprocessFileLineNumbers "\x\alive\addons\sys_presets\fnc_presetPlaceClick.sqf";
    ALIVE_fnc_presetChoose = compile preprocessFileLineNumbers "\x\alive\addons\sys_presets\fnc_presetChoose.sqf";
    ALIVE_fnc_presetUrlEncode = compile preprocessFileLineNumbers "\x\alive\addons\sys_presets\fnc_presetUrlEncode.sqf";
    ALIVE_fnc_presetAddons = compile preprocessFileLineNumbers "\x\alive\addons\sys_presets\fnc_presetAddons.sqf";
    ALIVE_fnc_presetFit = compile preprocessFileLineNumbers "\x\alive\addons\sys_presets\fnc_presetFit.sqf";
    ALIVE_fnc_presetNeeds = compile preprocessFileLineNumbers "\x\alive\addons\sys_presets\fnc_presetNeeds.sqf";
    ALIVE_fnc_presetShortcut = compile preprocessFileLineNumbers "\x\alive\addons\sys_presets\fnc_presetShortcut.sqf";
    // These are registered in CfgFunctions as well, so in a mission they are
    // already compileFinal and must be left alone.
    if (isNil "ALIVE_fnc_presetMarkers") then {
        ALIVE_fnc_presetMarkers = compile preprocessFileLineNumbers "\x\alive\addons\sys_presets\fnc_presetMarkers.sqf";
    };
    if (isNil "ALIVE_fnc_presetDefault") then {
        ALIVE_fnc_presetDefault = compile preprocessFileLineNumbers "\x\alive\addons\sys_presets\fnc_presetDefault.sqf";
    };
    if (isNil "ALIVE_fnc_presetParse") then {
        ALIVE_fnc_presetParse = compile preprocessFileLineNumbers "\x\alive\addons\sys_presets\fnc_presetParse.sqf";
    };
    if (isNil "ALIVE_fnc_presetSerialize") then {
        ALIVE_fnc_presetSerialize = compile preprocessFileLineNumbers "\x\alive\addons\sys_presets\fnc_presetSerialize.sqf";
    };

    // What to do with a list when the preview ends is the picker module's own
    // setting, left in uiNamespace by the module because the mission namespace
    // does not survive the trip back to the editor.
    add3DENEventHandler ["OnMissionPreviewEnd", {
        // The wiki is explicit that entities cannot be manipulated during this
        // event without letting it settle first.
        [] spawn {
            uiSleep 1;

            // Every way out of here says which way it went. Without that, a
            // handler that did nothing on purpose and one that never fired at
            // all leave exactly the same trace, which is none.
            private _mode = uiNamespace getVariable ["ALIVE_classPicker_onReturn", ""];

            if (_mode == "") exitWith {
                ["ALiVE class picker - preview ended, but no picker module ran, so there is nothing to put anywhere"] call ALiVE_fnc_dump;
            };
            if (_mode == "off") exitWith {
                ["ALiVE class picker - preview ended, the module is set to do nothing on return"] call ALiVE_fnc_dump;
            };

            private _dest = uiNamespace getVariable ["ALIVE_classPicker_destination", []];
            private _stash = uiNamespace getVariable ["ALIVE_classPicker_stash", []];
            private _list = "";
            if (_dest isEqualType [] && {count _dest > 1}) then { _list = _dest select 1 };
            // The stash holds the positions render. Falling back to it when a blacklist
            // was asked for and nothing was collected would write a Class=1,2 list into
            // the blacklist field, so that fallback is for the positions path only.
            private _destKeyEarly = "";
            if (_dest isEqualType [] && {count _dest > 0}) then { _destKeyEarly = toLower (_dest select 0) };
            if (_list == "" && {_destKeyEarly != "garrisonblacklist"} && {_stash isEqualType []} && {count _stash > 0}) then { _list = _stash select 0 };

            // Buildings excluded during the preview, which the picker stashes whether or
            // not anybody copied them for a setting. Pressing Delete a few times and then
            // Escape is the ordinary way this feature gets used, and without this the
            // return finds an empty positions list and decides nothing was picked at all.
            private _blacklistStash = "";
            if (_stash isEqualType [] && {count _stash > 4}) then {
                private _b = _stash select 4;
                if (!isNil "_b" && {_b isEqualType ""}) then { _blacklistStash = _b };
            };

            // A blacklist is bare class names, so the "=" a positions list always carries
            // is not a test it can pass.
            private _haveSomething =
                (_blacklistStash != "")
                || {_destKeyEarly == "garrisonblacklist" && {_list != ""}}
                || {_list != "" && {"=" in _list}};

            if !(_haveSomething) exitWith {
                ["ALiVE class picker - preview ended with nothing collected to apply"] call ALiVE_fnc_dump;
            };

            if (_mode == "apply") then {
                // This event has been seen to fire twice a second apart, and
                // applying twice would write the list in twice wherever the field
                // is being added to rather than replaced.
                private _last = uiNamespace getVariable ["ALiVE_classPicker_lastAutoApply", -1e9];
                if (diag_tickTime - _last < 5) exitWith {
                    ["ALiVE class picker - preview ended again within a few seconds, already applied, doing nothing"] call ALiVE_fnc_dump;
                };
                uiNamespace setVariable ["ALiVE_classPicker_lastAutoApply", diag_tickTime];

                // Positions and exclusions are separate settings and a session can have
                // produced both, so each is applied to its own field. Which ones were
                // picked is read from what was collected rather than from what was last
                // copied: asking what was copied meant that copying the exclusions threw
                // away a positions list picked in the same session.
                private _positionsStash = "";
                if (_stash isEqualType [] && {count _stash > 0}) then {
                    private _p = _stash select 0;
                    if (!isNil "_p" && {_p isEqualType ""}) then { _positionsStash = _p };
                };
                private _wantPositions = _positionsStash != "" && {"=" in _positionsStash};

                if (_wantPositions) then {
                    ["ALiVE class picker - preview ended, applying positions to the synced modules: %1", _positionsStash] call ALiVE_fnc_dump;
                    [[], true, "positions"] call ALIVE_fnc_edenApplyGarrisonList;
                };

                if (_blacklistStash != "") then {
                    ["ALiVE class picker - preview ended, applying exclusions to the synced modules: %1", _blacklistStash] call ALiVE_fnc_dump;
                    [[], true, "blacklist"] call ALIVE_fnc_edenApplyGarrisonList;
                };

                if (!_wantPositions && {_blacklistStash == ""}) then {
                    ["ALiVE class picker - preview ended, applying to the synced modules: %1", _list] call ALiVE_fnc_dump;
                    [[], true] call ALIVE_fnc_edenApplyGarrisonList;
                };
            } else {
                ["ALiVE class picker - preview ended, reminding rather than applying: %1", _list] call ALiVE_fnc_dump;
                [format [localize "STR_ALIVE_EDEN_CP_REMIND", _list], 1, 60] call BIS_fnc_3DENNotification;
            };
        };
    }];

    // Viability Eden chain. Inline-compile the helper functions
    // the assessor reaches transitively, plus the assessor itself,
    // so the full M1-M5 score block + notification can render in Eden.
    // CfgFunctions postInit doesn't fire in pure-Eden, so without
    // these the hashGet/hashSet/etc. helpers would be nil + the
    // bundled data file (which uses ALIVE_fnc_hashCreate etc.)
    // couldn't even be loaded. Five helpers needed: hashCreate +
    // hashSet for loading the data file; hashGet for the assessor
    // reading it; dump for the assessor's RPT score block; and the
    // assessor itself. All are leaf functions (no further ALiVE
    // deps) -- verified by grepping ALI(V|v)E_fnc_ across their
    // sources.
    if (isNil "ALIVE_fnc_hashCreate") then { ALIVE_fnc_hashCreate = compile preprocessFileLineNumbers "\x\alive\addons\x_lib\functions\data\fnc_hashCreate.sqf"; };
    if (isNil "ALIVE_fnc_hashSet") then { ALIVE_fnc_hashSet = compile preprocessFileLineNumbers "\x\alive\addons\x_lib\functions\data\fnc_hashSet.sqf"; };
    if (isNil "ALIVE_fnc_hashGet") then { ALIVE_fnc_hashGet = compile preprocessFileLineNumbers "\x\alive\addons\x_lib\functions\data\fnc_hashGet.sqf"; };
    if (isNil "ALIVE_fnc_dump") then { ALIVE_fnc_dump = compile preprocessFileLineNumbers "\x\alive\addons\x_lib\functions\logging\fnc_dump.sqf"; };
    if (isNil "ALIVE_fnc_assessIndexViability") then { ALIVE_fnc_assessIndexViability = compile preprocessFileLineNumbers "\x\alive\addons\fnc_analysis\fnc_assessIndexViability.sqf"; };
    if (isNil "ALIVE_fnc_indexViabilityEdenCheck") then { ALIVE_fnc_indexViabilityEdenCheck = compile preprocessFileLineNumbers "\x\alive\addons\fnc_analysis\fnc_indexViabilityEdenCheck.sqf"; };
    // "Index this terrain" in the editor's top menu. Needs only dump (above).
    if (isNil "ALIVE_fnc_indexTerrainMenu") then { ALIVE_fnc_indexTerrainMenu = compile preprocessFileLineNumbers "\x\alive\addons\fnc_analysis\fnc_indexTerrainMenu.sqf"; };

    // #887 artillery-donor dropdown (FactionChoice "artilleryOnly" flag):
    // the Eden load handler runs the isArtillery chain to keep only
    // gun-owning factions in the list. Same pure-Eden gap as above, so
    // inline-compile the chain. getArtyRounds reaches getArtyMagazines +
    // isMagazineOfOrdnanceType; isArtillery additionally needs the hash
    // trio compiled above for its per-class result cache. No other ALiVE
    // deps (verified by grepping the sources).
    if (isNil "ALIVE_fnc_isArtillery") then { ALIVE_fnc_isArtillery = compile preprocessFileLineNumbers "\x\alive\addons\x_lib\functions\vehicles\fnc_isArtillery.sqf"; };
    if (isNil "ALIVE_fnc_getArtyRounds") then { ALIVE_fnc_getArtyRounds = compile preprocessFileLineNumbers "\x\alive\addons\x_lib\functions\config\fnc_getArtyRounds.sqf"; };
    if (isNil "ALIVE_fnc_getArtyMagazines") then { ALIVE_fnc_getArtyMagazines = compile preprocessFileLineNumbers "\x\alive\addons\x_lib\functions\config\fnc_getArtyMagazines.sqf"; };
    if (isNil "ALIVE_fnc_isMagazineOfOrdnanceType") then { ALIVE_fnc_isMagazineOfOrdnanceType = compile preprocessFileLineNumbers "\x\alive\addons\x_lib\functions\config\fnc_isMagazineOfOrdnanceType.sqf"; };
    ["ALiVE 3DEN: inline-compiled validators; OPCOM=%1, compilerSync=%2, hashCreate=%3, hashSet=%4, hashGet=%5, dump=%6, assessor=%7, edenViability=%8",
        typeName ALiVE_edenFactionValidator,
        typeName ALiVE_edenValidateFactionCompilerSync,
        typeName ALIVE_fnc_hashCreate,
        typeName ALIVE_fnc_hashSet,
        typeName ALIVE_fnc_hashGet,
        typeName ALIVE_fnc_dump,
        typeName ALIVE_fnc_assessIndexViability,
        typeName ALIVE_fnc_indexViabilityEdenCheck] call ALiVE_fnc_dump;

    // EH callbacks scope validation to the OPCOMs actually affected by
    // each event, then hand off to the debounced validator. Without
    // scoping, every sync/attr event triggered a global re-walk and
    // surfaced pre-existing misconfigs on unrelated OPCOMs - confusing
    // feedback when the user's action was on a different OPCOM.
    //
    // Scoping rules per trigger:
    //   sync    - validate only OPCOMs at the endpoints of the changed
    //             connection. If neither endpoint is an OPCOM, skip.
    //   attr    - if the changed entity is an OPCOM, validate just it.
    //             If it's a placement, validate only the OPCOMs the
    //             placement is currently synced to.
    //   preview - empty scope -> validator falls back to global walk
    //             (last-chance safety net before mission load).
    //
    // Each EH passes a trigger tag so the validator can tune output
    // (only "sync" / "attr" emit the green "all OK" toast; "preview"
    // skips green because the user is about to see the mission run).
    //
    // No per-fire diag_log in EH callbacks: OnEntityAttributeChanged
    // fires once per attribute (one OPCOM Save = ~16 calls). The
    // validator's own diag_log (after 500ms debounce) gives exactly one
    // log line per user action.

    // OnEntityAttributeChanged fires on EVERY attribute change including
    // position, rotation, layer reassignment, etc. Filter on property-
    // name containing "faction" first so unrelated edits don't even
    // reach the scope computation:
    //   ALiVE_mil_opcom_factions / factionsManual / faction1..faction4
    //   ALiVE_<placement>_faction
    add3DENEventHandler ["OnEntityAttributeChanged", {
        params ["_entity", "_property"];
        // The Virtual AI System's Synchronisation Options decide which editor-placed
        // units it turns into forces, which the faction check counts, so changing
        // them checks every AI Commander again.
        if (_property == "ALiVE_sys_profile_syncronised") exitWith {
            ["attr", []] call ALiVE_edenFactionValidator;
        };
        if ((toLower _property) find "faction" < 0) exitWith {};

        // Entity must be part of a sync graph - otherwise the mission-
        // maker is still configuring a standalone module and the pre-
        // sync gate inside the validator would skip it anyway.
        private _syncs = (get3DENConnections _entity) select {(_x select 0) == "Sync"};
        if (count _syncs == 0) exitWith {};

        // Build scope. If entity IS an OPCOM, scope is just that OPCOM.
        // If it's a placement (or any other entity), walk its sync
        // peers and collect the OPCOMs at the other end - those are the
        // OPCOMs whose validation state could have changed.
        private _scope = [];
        if ((typeOf _entity) == "ALiVE_mil_OPCOM") then {
            _scope pushBack _entity;
        } else {
            {
                private _peer = _x select 1;
                if (!isNil "_peer" && {_peer isEqualType objNull} && {!isNull _peer} && {(typeOf _peer) == "ALiVE_mil_OPCOM"}) then {
                    _scope pushBackUnique _peer;
                };
            } forEach _syncs;
        };

        if (count _scope > 0) then {
            ["attr", _scope] call ALiVE_edenFactionValidator;
        };
    }];

    // OnConnectingEnd fires on BOTH connect AND disconnect.
    // Observed parameter structure (A3 2.18):
    //   _this[0] = connection type string ("Sync")
    //   _this[1] = 6-element metadata array (not useful for endpoint recovery)
    //   _this[2] = destination endpoint object (the entity the user dropped on),
    //              or nil on disconnect
    //
    // The DESTINATION is the only reliable endpoint in _this. We infer which
    // OPCOM(s) need revalidation from it:
    //   - destination is an OPCOM      -> scope that OPCOM directly
    //   - destination is a placement   -> walk its sync peers and collect
    //     (or other module-type)          OPCOMs. OnConnectingEnd fires AFTER
    //                                     the connection is established, so
    //                                     the just-drawn edge shows up in
    //                                     get3DENConnections and the source-
    //                                     side OPCOM is reachable from the
    //                                     destination-side peer list.
    //   - destination is nil           -> disconnect action; source endpoint
    //     (disconnect)                    is not recoverable from _this.
    //                                     Skip - the PREVIEW safety net or
    //                                     the next attr/sync action will
    //                                     catch any resulting issue.
    add3DENEventHandler ["OnConnectingEnd", {
        private _connType = _this param [0, ""];
        private _src      = _this param [1, []];
        private _dest     = _this param [2, objNull];
        if (isNil "_dest") exitWith {};                   // disconnect
        if !(_dest isEqualType objNull) exitWith {};      // unexpected shape
        if (isNull _dest) exitWith {};

        // _src arrives as a 6-bucket nested array:
        //   [[obj0a, obj0b, ...], [], ..., [obj3a, ...], [], []]
        // Each bucket holds entities of one Eden type (units in 0,
        // modules / systems around 3, etc.). Flatten to a list of
        // objects so we can iterate uniformly with _dest.
        private _srcs = [];
        if (_src isEqualType []) then {
            {
                if (_x isEqualType []) then {
                    {
                        if (_x isEqualType objNull && {!isNull _x}) then {
                            _srcs pushBack _x;
                        };
                    } forEach _x;
                };
            } forEach _src;
        };

        // OPCOM faction-source validator: runs only when dest is a
        // Logic-derived module. OnConnectingEnd fires for every
        // connection type (Sync between modules, Group between units,
        // etc.) - walking get3DENConnections on a non-Logic destination
        // returns connection entries that don't fit the [type, peers]
        // array shape Sync entries do.
        if (_dest isKindOf "Logic") then {
            private _scope = [];
            if ((typeOf _dest) == "ALiVE_mil_OPCOM") then {
                _scope pushBack _dest;
            } else {
                // Destination is not an OPCOM - it's the other end of the
                // sync (typically a placement). Walk its current sync
                // connections to find the OPCOM(s) the user just linked it
                // to. Defensive type check on each entry: get3DENConnections
                // can return non-array entries on some destination types.
                private _syncs = (get3DENConnections _dest) select {
                    _x isEqualType [] && {count _x >= 2} && {(_x select 0) == "Sync"}
                };
                {
                    private _peer = _x select 1;
                    if (!isNil "_peer" && {_peer isEqualType objNull} && {!isNull _peer} && {(typeOf _peer) == "ALiVE_mil_OPCOM"}) then {
                        _scope pushBackUnique _peer;
                    };
                } forEach _syncs;
            };

            if (count _scope > 0) then {
                ["sync", _scope] call ALiVE_edenFactionValidator;
            };
        };

        // A sync to or from the Virtual AI System changes which editor-placed units it
        // turns into forces, which the faction check counts, so every AI Commander is
        // checked again. The unit end of the line isn't a Logic, so the block above
        // misses it; and this comes after that block because the validator runs only
        // the last call it's given.
        if (_connType == "Sync" && {((_srcs + [_dest]) findIf {typeOf _x == "ALiVE_sys_profile"}) >= 0}) then {
            ["sync", []] call ALiVE_edenFactionValidator;
        };

        // Faction-compiler category sync hint. Fires only on Sync
        // connections (Group / IsAttachedTo / etc. don't carry the
        // misuse pattern). Inspects the immediate endpoints of the
        // connection - no need to query peer lists, the event tells
        // us exactly which two entities just got linked.
        if (_connType == "Sync") then {
            private _endpoints = _srcs + [_dest];
            private _categories = _endpoints select {
                (typeOf _x) == "ALiVE_sys_factioncompiler_category"
            };

            if (count _categories > 0) then {
                // A category module is one of the endpoints. The OTHER
                // endpoints should be CAManBase (template unit) or
                // Logic (the compiler module). Anything else is the
                // misuse pattern - vehicle / static / decoration.
                // A drone, or a vehicle placed with its crew in it, is taken as
                // its crew's group, so it is a valid endpoint too.
                private _bads = _endpoints select {
                    !(_x in _categories)
                    && {!(_x isKindOf "Logic")}
                    && {!(_x isKindOf "CAManBase")}
                    && {!(unitIsUAV _x)}
                    && {!(_x isKindOf "AllVehicles") || {(crew _x) isEqualTo []}}
                };
                if (count _bads > 0) then {
                    private _types = _bads apply { typeOf _x };
                    private _categoryAttr = (_categories select 0) getVariable ["category", "Infantry"];
                    private _msg = format [
                        localize "STR_ALIVE_EDEN_FC_EMPTY_ONE",
                        _categoryAttr,
                        _types joinString ", "
                    ];
                    [_msg, 1, 60] call BIS_fnc_3DENNotification;
                    [
                        "ALiVE 3DEN compiler-sync hint: category '%1' synced to non-CAManBase [%2]",
                        _categoryAttr,
                        _types joinString ", "
                    ] call ALiVE_fnc_dump;
                } else {
                    // Sync involves a category but all other endpoints
                    // are valid (CAManBase or compiler Logic). Quick
                    // green confirmation.
                    private _categoryAttr = (_categories select 0) getVariable ["category", "Infantry"];
                    private _hasUnit = (_endpoints findIf { _x isKindOf "CAManBase" || {_x isKindOf "AllVehicles" && {!(_x isKindOf "Logic")}} }) >= 0;
                    if (_hasUnit) then {
                        private _msg = format [
                            localize "STR_ALIVE_EDEN_FC_SYNCED",
                            _categoryAttr
                        ];
                        [_msg, 0, 10] call BIS_fnc_3DENNotification;
                    };
                };
            };
        };
    }];

    // Preview: empty scope -> validators walk every OPCOM / every
    // category module in the scene.
    add3DENEventHandler ["OnMissionPreview", {
        ["preview", []] call ALiVE_edenFactionValidator;
        ["preview", []] call ALiVE_edenValidateFactionCompilerSync;
        [] call ALIVE_fnc_edenArtilleryDependencyCheck;

        // Game Mode: a mode whose required mods aren't loaded refuses to start, so say so before the
        // preview ends itself. The mod list is CfgALiVEGameModes, the same one ALIVE_fnc_aliveInit checks.
        {
            if ((typeOf _x) == "ALiVE_require") exitWith {
                private _mode = (_x get3DENAttribute "ALiVE_require_ALiVE_GAMEMODE") param [0, "standard"];
                if !(_mode isEqualType "") exitWith {};
                private _missing = [];
                {
                    _x params [["_patch", ""], ["_workshop", ""], ["_name", ""], ["_required", 1]];
                    if (_required == 1 && {((_patch splitString "|") findIf { isClass (configFile >> "CfgPatches" >> _x) }) < 0}) then {
                        _missing pushBack format ["%1 (Workshop %2)", _name, _workshop];
                    };
                } forEach getArray (configFile >> "CfgALiVEGameModes" >> _mode >> "addons");
                if (_missing isNotEqualTo []) then {
                    private _modeName = getText (configFile >> "CfgALiVEGameModes" >> _mode >> "displayName");
                    if (_modeName == "") then { _modeName = _mode };
                    private _msg = format [
                        localize "STR_ALIVE_EDEN_MODE_MODS",
                        _modeName,
                        _missing joinString ", "
                    ];
                    // parentheses only: the notification reads its text as XML
                    [_msg, 1, 20] call BIS_fnc_3DENNotification;
                };
            };
        } forEach ((all3DENEntities) select 3);
    }];

    // Index viability check uses a spawn-and-poll rather than a
    // 3DEN event handler, because the relevant lifecycle events
    // (OnTerrainNew / OnMissionLoad / OnMissionNew) do NOT fire
    // when Eden auto-restores the last mission on launch. The
    // mission-maker case where the notification matters most is "I opened
    // Eden on a thin terrain" -- and that path triggers no event
    // we can hook. The spawn loops on a cheap condition until Eden
    // is fully ready + a real terrain is loaded + the user isn't
    // currently mid-preview, then fires the check exactly once per
    // terrain (gated by ALiVE_indexViabilityEdenLatch).
    //
    // CBA preInit re-fires on mission load in Eden, so this spawn
    // may run multiple times per session. The latch dedupes per
    // terrain. No coupling to is3DENMultiplayer mode -- the notification
    // is identical whether the maker plans to preview SP or MP.
    [] spawn {
        waitUntil {
            sleep 1;
            is3DEN && {worldName != ""} && {!is3DENPreview}
        };
        // Brief grace so the terrain has fully settled before we
        // load + read the bundled data.
        sleep 2;
        if (!isNil "ALiVE_indexViabilityEdenLatch"
            && {ALiVE_indexViabilityEdenLatch isEqualTo worldName}
        ) exitWith {};
        ALiVE_indexViabilityEdenLatch = worldName;
        [] call ALIVE_fnc_indexViabilityEdenCheck;
    };

    // "Index this terrain" in the editor's top menu. Each time the editor
    // display is built (launch auto-restore, a terrain switch, coming back
    // from preview) the entry is back at its greyed config default, and no
    // one editor event covers all of those. So, like the preset shortcut,
    // this waits for the display, sets the entry up, then waits for the
    // display to go, a preview to start or the terrain to change, and
    // loops. uiSleep because mission time does not move in the editor.
    //
    // preInit re-fires on mission load, so the loop's handle is kept in
    // uiNamespace (missionNamespace does not survive in the editor) and
    // another loop only starts if that one has ended.
    private _menuLoop = uiNamespace getVariable ["ALiVE_indexTerrainMenuLoop", scriptNull];
    if (isNull _menuLoop || {scriptDone _menuLoop}) then {
        uiNamespace setVariable ["ALiVE_indexTerrainMenuLoop", [] spawn {
            while {true} do {
                waitUntil { uiSleep 1; !isNull (findDisplay 313) && {worldName != ""} && {!is3DENPreview} };
                uiSleep 2;
                private _eden = findDisplay 313;
                private _world = worldName;
                [] call ALIVE_fnc_indexTerrainMenu;
                waitUntil {
                    uiSleep 1;
                    is3DENPreview || {!((findDisplay 313) isEqualTo _eden)} || {worldName != _world}
                };
            };
        }];
    };

    ["ALiVE 3DEN: faction-sync + compiler-sync validators registered (OnEntityAttributeChanged + OnConnectingEnd + OnMissionPreview); viability check spawned (latched on worldName); index terrain menu loop running"] call ALiVE_fnc_dump;
};

// A soldier a player is about to take over is not dressed by his faction on the server. The game hands him to the
// player's machine a frame later, and a uniform, vest and backpack just put on him are lost on the way: he started
// with only his weapon and helmet (issue 1349). His faction dresses him on the player's machine instead, as soon as he
// is there. Whose he is shows only one frame after he is made, the frame his faction dresses him in; this was queued
// first, so it runs first. The mark is the one the factions exported from the ORBAT Creator set on a dressed soldier.
["CAManBase", "init", {
    if (isServer && isMultiplayer) then {
        [{
            params ["_unit"];
            if (local _unit && {isPlayer _unit} && {isDedicated || {!isNull player && {_unit != player}}}) then { _unit setVariable ["ALiVE_FS_done", true] };
        }, _this] call CBA_fnc_execNextFrame;
    };
}] call CBA_fnc_addClassEventHandler;

// RHS holds a vehicle still while its engine starts (about 20 s for an M1A1): it is tied to a hidden object, with a solid one in
// the same place, and only the machine the engine started on takes them away again. A tank that moved to a headless client in
// that time was thrown into the air or wrecked (#1354). RHS's own switch turns the delay off on the server and the headless
// clients, for what the AI drives. A player still has it in a vehicle they drive, and a mission that has set the switch keeps its choice.
if (!hasInterface && {isNil "RHS_ENGINE_STARTUP_OFF"} && {isClass (configFile >> "CfgVehicles" >> "rhs_collider_simple")}) then { RHS_ENGINE_STARTUP_OFF = true };
