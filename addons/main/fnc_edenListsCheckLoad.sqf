/* ----------------------------------------------------------------------------
Eden attribute load: ALiVE_ListsCheck

Description:
The Check button on the resupply tablet, Logistics Hub and Player FOBs modules (Lists start-up report). It reads the
module's list settings as last saved with OK and says, in a message, which list it uses, what the lists keep, and which
names in them aren't a vehicle, crate, soldier, gear item or group in this game, the same checks the mission's start-up
report makes. What players are finally offered isn't known until the mission runs: it depends on the player's side and
the AI Commanders.

Parameters:
Control - the attribute's controls group

Author:
Jman
---------------------------------------------------------------------------- */

params [["_group", controlNull, [controlNull]]];
private _btn = _group controlsGroupCtrl 310;
if (isNull _btn) exitWith {};

_btn ctrlAddEventHandler ["ButtonClick", {
    private _ent = (get3DENSelected "logic") param [0, objNull];
    if (isNull _ent) exitWith {};
    private _get = {
        private _v = (_ent get3DENAttribute _this) param [0, ""];
        if (_v isEqualType []) then { _v = _v joinString "," };
        if (_v isEqualType "") then { _v } else { "" }
    };
    // a list's name, Custom read from its name box; empty, or one no list has, is the default
    private _listOf = {
        params ["_comboProp", "_nameProp", "_default"];
        private _n = _comboProp call _get;
        if (_n == "CUSTOM") then { _n = trim (_nameProp call _get) };
        private _known = _n != "" && {isClass (missionConfigFile >> "CfgALiVELists" >> _n) || {isClass (configFile >> "CfgALiVELists" >> _n)}};
        [[_default, _n] select _known, _n != "" && {!_known}, _n]
    };
    // edits since the last check count: the lists are read afresh
    ["reset"] call ALIVE_fnc_lists;
    private _lines = [];
    private _fnc_and = { _this joinString ", " };
    // what a set of rules keeps, as plain sentences; _boxes are this module's own names for its Only, Never and Also boxes
    private _fnc_explain = {
        params ["_rules", "_boxes", "_listName"];
        _boxes params ["_onlyBox", "_neverBox", "_alsoBox"];
        private _out = [];
        private _kindWords = createHashMapFromArray [["FORTIFICATION", localize "STR_ALIVE_EDEN_LISTS_W_FORTIFICATION"], ["SUPPLY", localize "STR_ALIVE_EDEN_LISTS_W_SUPPLY"], ["STATIC", localize "STR_ALIVE_EDEN_LISTS_W_STATIC"], ["VEHICLE", localize "STR_ALIVE_EDEN_LISTS_W_VEHICLE"], ["TROOPS", localize "STR_ALIVE_EDEN_LISTS_W_TROOPS"], ["GEAR", localize "STR_ALIVE_EDEN_LISTS_W_GEAR"]];
        private _vehWords = createHashMapFromArray [["CAR", localize "STR_ALIVE_EDEN_LISTS_W_CAR"], ["TRUCK", localize "STR_ALIVE_EDEN_LISTS_W_TRUCK"], ["APC", localize "STR_ALIVE_EDEN_LISTS_W_APC"], ["TANK", localize "STR_ALIVE_EDEN_LISTS_W_TANK"], ["ARMOUR", localize "STR_ALIVE_EDEN_LISTS_W_ARMOUR"], ["ARTILLERY", localize "STR_ALIVE_EDEN_LISTS_W_ARTILLERY"], ["AIR", localize "STR_ALIVE_EDEN_LISTS_W_AIR"], ["BOAT", localize "STR_ALIVE_EDEN_LISTS_W_BOAT"]];
        private _kinds = _rules getOrDefault ["kinds", []];
        _out pushBack (if (_kinds isEqualTo [] || {(keys _kindWords) findIf { !(_x in _kinds) } < 0}) then {
            localize "STR_ALIVE_EDEN_LISTS_ALL_KINDS"
        } else {
            format [localize "STR_ALIVE_EDEN_LISTS_KINDS", (_kinds apply { _kindWords getOrDefault [_x, toLower _x] }) call _fnc_and]
        });
        private _has = { _kinds isEqualTo [] || {_this in _kinds} };
        private _vk = _rules getOrDefault ["vehicleKinds", []];
        if (_vk isNotEqualTo [] && {"VEHICLE" call _has}) then {
            _out pushBack (if (_vk isEqualTo ["NONE"]) then { localize "STR_ALIVE_EDEN_LISTS_VEH_NONE" } else {
                format [localize "STR_ALIVE_EDEN_LISTS_VEH_ONLY", ((if ("APC" in _vk && {"TANK" in _vk}) then { (_vk - ["APC", "TANK"]) + ["ARMOUR"] } else { _vk }) apply { _vehWords getOrDefault [_x, toLower _x] }) call _fnc_and]
            });
        };
        private _tier = _rules getOrDefault ["staticTier", -1];
        if (_tier >= 0 && {"STATIC" call _has}) then {
            _out pushBack (switch (true) do {
                case (_tier >= 3): { localize "STR_ALIVE_EDEN_LISTS_ST_ALL" };
                case (_tier == 2): { localize "STR_ALIVE_EDEN_LISTS_ST_LIGHT" };
                default { localize "STR_ALIVE_EDEN_LISTS_ST_NONE" };
            });
        };
        if (_rules getOrDefault ["fieldWorksOnly", false] && {"FORTIFICATION" call _has}) then { _out pushBack localize "STR_ALIVE_EDEN_LISTS_LOW" };
        if ((_rules getOrDefault ["fold", -1]) > 0) then {
            _out pushBack localize "STR_ALIVE_EDEN_LISTS_FOLD";
        };
        private _n = { params ["_box"]; count (_rules getOrDefault [_box + "Classes", []]) + count (_rules getOrDefault [_box + "Groups", []]) + count (_rules getOrDefault [_box + "Gear", []]) };
        private _only = ["only"] call _n;
        private _never = ["never"] call _n;
        private _also = ["also"] call _n;
        if (_only > 0) then { _out pushBack format [localize "STR_ALIVE_EDEN_LISTS_ONLY", _only] };
        if (_never > 0) then { _out pushBack format [localize "STR_ALIVE_EDEN_LISTS_NEVER", _never] };
        if (_also > 0) then { _out pushBack format [localize "STR_ALIVE_EDEN_LISTS_ALSO", _also] };
        private _prices = count (_rules getOrDefault ["prices", createHashMap]);
        if (_prices > 0) then { _out pushBack format [localize "STR_ALIVE_EDEN_LISTS_PRICES", _prices] };
        // names that aren't in this game: typed in one of the module's boxes, or written in the list itself
        private _boxOf = createHashMapFromArray [["Only", _onlyBox], ["Never", _neverBox], ["Also", _alsoBox]];
        private _bad = ((_rules getOrDefault ["missing", []]) apply { format [localize "STR_ALIVE_EDEN_LISTS_BAD_TYPED", _x select 0, _boxOf getOrDefault [_x select 1, _x select 1]] })
            + ((_rules getOrDefault ["listMissing", []]) apply { format [localize "STR_ALIVE_EDEN_LISTS_BAD_LIST", _x select 0, _listName] });
        if (_bad isEqualTo []) then {
            _out pushBack "<t color='#7fd67f'>" + localize "STR_ALIVE_EDEN_LISTS_GOOD" + "</t>";
        } else {
            _out pushBack "<t color='#ff7f7f'>" + localize "STR_ALIVE_EDEN_LISTS_BAD" + "</t>";
            _out append _bad;
        };
        _out
    };
    // the List line: which list it uses, and why when that isn't the one set
    private _fnc_listLine = {
        params ["_list", "_default"];
        _list params ["_name", "_unknown", "_typedName"];
        if (_unknown) exitWith {
            if (_default == "") then { "<t color='#ff7f7f'>" + format [localize "STR_ALIVE_EDEN_LISTS_NOT_FOUND", _typedName] + "</t>" }
            else { "<t color='#ff7f7f'>" + format [localize "STR_ALIVE_EDEN_LISTS_NOT_FOUND_USES", _typedName, _default] + "</t>" }
        };
        if (_typedName == "") exitWith { ["", format [localize "STR_ALIVE_EDEN_LISTS_USES", _default]] select (_default != "") };
        format [localize "STR_ALIVE_EDEN_LISTS_USES", _name]
    };
    private _fnc_block = {
        params ["_title", "_typed", "_list", "_boxes", "_default"];
        private _name = _list select 0;
        private _rules = if (_name == "") then { _typed } else {
            private _r = ["merge", [["get", _name] call ALIVE_fnc_lists, _typed, false, true]] call ALIVE_fnc_lists;
            _r set ["listMissing", (["get", _name] call ALIVE_fnc_lists) getOrDefault ["listMissing", []]];
            _r
        };
        _lines pushBack format ["<t size='1.1' color='#ffb000'>%1</t>", _title];
        private _listLine = [_list, _default] call _fnc_listLine;
        if (_listLine != "") then { _lines pushBack _listLine };
        _lines append ([_rules, _boxes, _name] call _fnc_explain);
        _rules
    };
    private _tabletBoxes = [localize "STR_ALIVE_PR_RESTRICTION_WHITELIST", localize "STR_ALIVE_PR_RESTRICTION_BLACKLIST", localize "STR_ALIVE_PR_RESTRICTION_ALSO"];
    private _type = toLower typeOf _ent;
    private _tablet = (all3DENEntities select 3) select { toLower typeOf _x == "alive_sup_player_resupply" };
    private _fnc_tabletTyped = {
        params ["_e"];
        private _g = { private _v = (_e get3DENAttribute _this) param [0, ""]; if (_v isEqualType "") then { _v } else { "" } };
        ["parse", [
            "ALiVE_sup_player_resupply_pr_restrictionWhitelist" call _g,
            "ALiVE_sup_player_resupply_pr_restrictionBlacklist" call _g,
            "ALiVE_sup_player_resupply_pr_restrictionAlso" call _g
        ]] call ALIVE_fnc_lists
    };
    switch (true) do {
        case (_type == "alive_sup_player_resupply"): {
            [localize "STR_ALIVE_EDEN_LISTS_TABLET", [_ent] call _fnc_tabletTyped,
                ["ALiVE_sup_player_resupply_pr_list", "ALiVE_sup_player_resupply_pr_list_name", "STANDARD"] call _listOf, _tabletBoxes, "STANDARD"] call _fnc_block;
        };
        case (_type == "alive_sup_logistics_hub"): {
            private _typed = ["parse", ["ALiVE_sup_logistics_hub_hub_only" call _get, "ALiVE_sup_logistics_hub_hub_never" call _get, "ALiVE_sup_logistics_hub_hub_also" call _get]] call ALIVE_fnc_lists;
            [localize "STR_ALIVE_EDEN_LISTS_HUB", _typed, ["ALiVE_sup_logistics_hub_hub_list", "ALiVE_sup_logistics_hub_hub_list_name", ""] call _listOf,
                [localize "STR_ALIVE_HUB_ONLY", localize "STR_ALIVE_HUB_NEVER", localize "STR_ALIVE_HUB_ALSO"], ""] call _fnc_block;
            if (_tablet isNotEqualTo []) then {
                _lines pushBack "";
                _lines pushBack localize "STR_ALIVE_EDEN_LISTS_HUB_TOO";
                private _e = _tablet select 0;
                [localize "STR_ALIVE_EDEN_LISTS_TABLET", [_e] call _fnc_tabletTyped, [
                    ((_e get3DENAttribute "ALiVE_sup_player_resupply_pr_list") param [0, ""]),
                    ((_e get3DENAttribute "ALiVE_sup_player_resupply_pr_list_name") param [0, ""])
                ] call {
                    params ["_n", "_custom"];
                    if (_n == "CUSTOM") then { _n = trim _custom };
                    private _known = _n != "" && {isClass (missionConfigFile >> "CfgALiVELists" >> _n) || {isClass (configFile >> "CfgALiVELists" >> _n)}};
                    [["STANDARD", _n] select _known, _n != "" && {!_known}, _n]
                }, _tabletBoxes, "STANDARD"] call _fnc_block;
            };
        };
        case (_type == "alive_sup_fob"): {
            private _typed = ["parse", ["ALiVE_sup_fob_fob_only" call _get, "ALiVE_sup_fob_fob_blacklist" call _get, "ALiVE_sup_fob_fob_whitelist" call _get]] call ALIVE_fnc_lists;
            [localize "STR_ALIVE_EDEN_LISTS_FOB", _typed,
                ["ALiVE_sup_fob_fob_buildpreset", "ALiVE_sup_fob_fob_buildpreset_name", "FOB_STANDARD"] call _listOf,
                [localize "STR_ALIVE_FOB_ONLY", localize "STR_ALIVE_FOB_BLACKLIST", localize "STR_ALIVE_FOB_WHITELIST"], "FOB_STANDARD"] call _fnc_block;
            _lines pushBack localize "STR_ALIVE_EDEN_LISTS_FOB_SIZE";
        };
        default { _lines pushBack localize "STR_ALIVE_EDEN_LISTS_NO_LISTS" };
    };
    _lines pushBack "";
    _lines pushBack "<t color='#aaaaaa'>" + localize "STR_ALIVE_EDEN_LISTS_AS_SAVED" + "</t>";
    [parseText (_lines joinString "<br/>"), localize "STR_ALIVE_EDEN_LISTS_TITLE", true, false, findDisplay 313] spawn BIS_fnc_guiMessage;
}];
