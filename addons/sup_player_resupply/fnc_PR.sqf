//#define DEBUG_MODE_FULL
#include "\x\alive\addons\sup_player_resupply\script_component.hpp"
SCRIPT(PR);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_PR
Description:
Player Resupply

Parameters:
Nil or Object - If Nil, return a new instance. If Object, reference an existing instance.
String - The selected function
Array - The selected parameters

Returns:
Any - The new instance or the result of the selected function and parameters

Attributes:
Nil - init - Intiate instance
Nil - destroy - Destroy instance

Examples:
[_logic, "debug", true] call ALiVE_fnc_PR;

See Also:
- <ALIVE_fnc_PRnit>

Author:
ARJay
Jman

Peer Reviewed:
---------------------------------------------------------------------------- */

#define SUPERCLASS ALIVE_fnc_baseClass
#define MAINCLASS ALIVE_fnc_PR
#define MTEMPLATE "ALiVE_PR_%1"
#define DEFAULT_PR_ITEM "LaserDesignators"
#define DEFAULT_PR_ITEM_CUSTOM ""
#define DEFAULT_RESTRICTION_TYPE "FACTION"
#define DEFAULT_RESTRICTION_BLACKLIST []
#define DEFAULT_RESTRICTION_WHITELIST []
#define DEFAULT_SELECTED_INDEX 0
#define DEFAULT_SELECTED_VALUE ""
#define DEFAULT_SELECTED_OPTIONS []
#define DEFAULT_SELECTED_VALUES []
#define DEFAULT_SELECTED_DEPTH 0
#define DEFAULT_SORTED_VEHICLES []
#define DEFAULT_SORTED_GROUPS []
#define DEFAULT_STATE "INIT"
#define DEFAULT_SIDE "WEST"
#define DEFAULT_FACTION "BLU_F"
#define DEFAULT_FACTIONS []
#define DEFAULT_FILTER_FRIENDLY_FACTIONS true
#define DEFAULT_MARKER []
#define DEFAULT_DESTINATION_MARKER []
#define DEFAULT_DESTINATION []
#define DEFAULT_SCALAR 0
#define DEFAULT_COUNT_AIR []
#define DEFAULT_COUNT_INSERT []
#define DEFAULT_COUNT_CONVOY []
#define DEFAULT_PAYLOAD_READY false
#define DEFAULT_REQUEST_STATUS []

// Display components
#define PRTablet_CTRL_MainDisplay 60001
#define PRTablet_CTRL_Map 60002
#define PRTablet_CTRL_ButtonRequest 60003
#define PRTablet_CTRL_DeliveryList 60005
#define PRTablet_CTRL_SupplyList 60006
#define PRTablet_CTRL_ReinforceList 60007
#define PRTablet_CTRL_PayloadList 60008
#define PRTablet_CTRL_PayloadInfo 60009
#define PRTablet_CTRL_PayloadDelete 60010
#define PRTablet_CTRL_PayloadOptions 60011
#define PRTablet_CTRL_PayloadWeight 60012
#define PRTablet_CTRL_PayloadSize 60023
#define PRTablet_CTRL_PayloadGroups 60013
#define PRTablet_CTRL_PayloadVehicles 60014
#define PRTablet_CTRL_PayloadIndividuals 60015
#define PRTablet_CTRL_PayloadStatus 60016
#define PRTablet_CTRL_DeliveryTypeTitle 60017
#define PRTablet_CTRL_SupplyListTitle 60018
#define PRTablet_CTRL_ReinforceListTitle 60019
#define PRTablet_CTRL_PayloadListTitle 60020
#define PRTablet_CTRL_StatusTitle 60021
#define PRTablet_CTRL_StatusText 60022
#define PRTablet_CTRL_StatusList 60024
#define PRTablet_CTRL_ButtonStatus 60025
#define PRTablet_CTRL_ButtonBack 60029
#define PRTablet_CTRL_ButtonL1 60026
#define PRTablet_CTRL_ButtonR1 60027
#define PRTablet_CTRL_StatusMap 60028
#define PRTablet_CTRL_ForcePool 60099
#define PRTablet_CTRL_Preview 60051
#define PRTablet_CTRL_SupplySearch 60052
#define PRTablet_CTRL_PayloadAdd 60053

// Control Macros
#define PR_getControl(disp,ctrl) ((findDisplay ##disp) displayCtrl ##ctrl)
#define PR_getSelData(ctrl) (lbData[##ctrl,(lbCurSel ##ctrl)])


private ["_logic","_operation","_args","_result"];

TRACE_1("PR - input",_this);

_logic = _this param [0, objNull, [objNull]];
_operation = _this param [1, "", [""]];
_args = _this param [2, objNull, [objNull,[],"",0,true,false]];
_result = true;

switch(_operation) do {
    default {
        _result = [_logic, _operation, _args] call SUPERCLASS;
    };
    // The supply list shows only folders that lead to something (Jman, 30 Oct): a top-level choice or a category
    // whose every item is filtered out by the delivery (too heavy for an airdrop, a car that can't be slung) used to
    // open onto nothing but << Back.
    // [category, top-level choice, stop at the first item] -> [names, classes] of what that category offers for the
    // selected delivery, the same filter the third level applies; nil while the vehicle cache is still building
    case "supplyItems": {
        _args params ["_category", ["_top", ""], ["_anyOnly", false]];
        _result = nil;
        if (!isNil "ALIVE_PR_vehicleCacheReady" && {ALIVE_PR_vehicleCacheReady}) then {
            private _sortedVehicles = [_logic,"sortedVehicles"] call MAINCLASS;
            if (isNil "_sortedVehicles" || {!(_sortedVehicles isEqualType [])} || {count _sortedVehicles < 2}) then { _sortedVehicles = [] call ALiVE_fnc_hashCreate };
            private _classes = [_sortedVehicles, _category, []] call ALIVE_fnc_hashGet;
            if !(_classes isEqualType []) then { _classes = [] };
            // under Combat Supplies only the crates of a category are listed
            if (_top == "Combat Supplies") then {
                _classes = _classes select {
                    _x isKindOf "Ammo" || {_x isKindOf "ReammoBox"} || {_x isKindOf "AmmoBox"} || {_x isKindOf "ReammoBox_F"}
                    || {(_x in ALiVE_PR_WHITELIST || {_x in (missionNamespace getVariable ["ALiVE_PR_ALSO", []])} || {_x in (missionNamespace getVariable ["ALiVE_PR_HUB_ALSO", []])}) && {!(_x isKindOf "AllVehicles")}}
                };
            };
            if (_top == "Vehicles") then { _classes = [_logic, "boatsOnly", [_category, _classes]] call MAINCLASS };
            private _deliveryType = [_logic,"selectedDeliveryListValue"] call MAINCLASS;
            private _counts = switch (_deliveryType) do {
                case "PR_AIRDROP":     { [_logic,"countsAir"] call MAINCLASS };
                case "PR_HELI_INSERT": { [_logic,"countsInsert"] call MAINCLASS };
                default                { [_logic,"countsConvoy"] call MAINCLASS };
            };
            private _maxWeight = _counts select 0;
            private _names = [];
            private _vals = [];
            {
                private _cached = [ALIVE_PR_vehicleCache, _x, ["", 0]] call ALIVE_fnc_hashGet;
                private _ok = false;
                if (_deliveryType == "PR_HELI_INSERT" || _deliveryType == "PR_AIRDROP") then {
                    private _slingable = count ([(configFile >> "CfgVehicles" >> _x >> "slingLoadCargoMemoryPoints")] call ALiVE_fnc_getConfigValue) > 0;
                    _ok = (_slingable || {_deliveryType != "PR_HELI_INSERT"} || {!(_category in ["Car", "Ship"])}) && {(_cached select 1) < _maxWeight};
                } else {
                    _ok = _deliveryType in ["PR_STANDARD", "PR_COLLECT"];
                };
                if (_ok) then { _names pushBack (_cached select 0); _vals pushBack _x };
                if (_anyOnly && {_vals isNotEqualTo []}) exitWith {};
            } forEach _classes;
            _result = [_names, _vals];
        };
    };
    // [category, classes] -> at a hub, the boats and aircraft alone of a category on the list only for them (#1369,
    // #1396), and no aircraft the hub doesn't offer; else all of them
    case "boatsOnly": {
        _args params ["_category", "_classes"];
        _result = _classes;
        if (([_logic,"selectedDeliveryListValue"] call MAINCLASS) == "PR_COLLECT") then {
            private _only = _category in (_logic getVariable ["ALiVE_PR_boatCats", []]);
            private _rules = _logic getVariable ["ALiVE_PR_hubRules", createHashMap];
            _result = _classes select { if (_x isKindOf "Air") then { ["airOffered", [_rules, _x]] call ALIVE_fnc_hub } else { !_only || {_x isKindOf "Ship"} } };
        };
    };
    // [top-level choice] -> [names, values] of its categories, << Back first, each one leading to at least one item
    // once the vehicle cache is ready (before that, every category, as the items can't be checked yet)
    case "supplyRawCategories": {
        _args params ["_selectedValue"];
        private _sortedVehicles = [_logic,"sortedVehicles"] call MAINCLASS;
        if (isNil "_sortedVehicles" || {!(_sortedVehicles isEqualType [])} || {count _sortedVehicles < 2}) then { _sortedVehicles = [] call ALiVE_fnc_hashCreate };
        private _faction = [_logic,"faction"] call MAINCLASS;
        private _side = [_logic,"side"] call MAINCLASS;
        private _selectedDeliveryValue = [_logic,"selectedDeliveryListValue"] call MAINCLASS;
        private _selectedSupplyListOptions = [[], ["<< Back"]];
        private _selectedSupplyListValues = [[], ["<< Back"]];
        private _options = [];
        private _values = [];

        switch(_selectedValue) do {
            case "Vehicles": {

                private ["_staticOptions"];

                // attempt to get options by faction
                _staticOptions = [ALIVE_factionDefaultResupplyVehicleOptions,_faction,[]] call ALIVE_fnc_hashGet;

                // if no options found for the faction use side options
                if(count _staticOptions == 0) then {
                    _staticOptions = [ALIVE_sideDefaultResupplyVehicleOptions,_side] call ALIVE_fnc_hashGet;
                    ["Player Resupply", _faction, "resupply vehicle options", _side] call ALiVE_fnc_reportVanillaFallback;
                };

                // Collect at a hub offers what a convoy would bring (Jman, 29 Oct: the
                // table has no entry for it, so the list came up empty with no way back)
                private _optionsKey = [_selectedDeliveryValue, "PR_STANDARD"] select (_selectedDeliveryValue == "PR_COLLECT");
                _staticOptions = [_staticOptions,_optionsKey,[]] call ALIVE_fnc_hashGet;
                if !(_staticOptions isEqualTypeArray [[], []]) then { _staticOptions = [["<< Back"], ["<< Back"]] };

                _options = +(_staticOptions select 0);
                _values = +(_staticOptions select 1);
                // always a way back, whatever a faction's own table holds
                if !("<< Back" in _values) then { _options = ["<< Back"] + _options; _values = ["<< Back"] + _values };
                // and the category of any land vehicle the mission names itself in Only These or Also (the tablet's or this
                // hub's): a mod's own category ("a truck under its mod's vehicle class") is in no faction's table, so the
                // vehicle was offered nowhere (#1201). Only for deliveries that drive in; the tables decide the rest.
                private _named = (missionNamespace getVariable ["ALiVE_PR_WHITELIST", []]) + (missionNamespace getVariable ["ALiVE_PR_ALSO", []])
                    + (missionNamespace getVariable ["ALiVE_PR_HUB_ONLY", []]) + (missionNamespace getVariable ["ALiVE_PR_HUB_ALSO", []]);
                if (_selectedDeliveryValue in ["PR_STANDARD", "PR_COLLECT"] && {_named isNotEqualTo []}) then {
                {
                    private _catKey = _x;
                    private _classList = [_sortedVehicles, _catKey, []] call ALIVE_fnc_hashGet;
                    if (!(_catKey in _values) && {_classList isEqualType []}
                        && {(_classList findIf { _x in _named && {_x isKindOf "LandVehicle"} && {!(_x isKindOf "StaticWeapon")} }) > -1}) then {
                        private _catName = getText (configFile >> "CfgVehicleClasses" >> _catKey >> "displayName");
                        if (_catName == "") then { private _parts = [_catKey, "_"] call CBA_fnc_split; _catName = (_parts select (count _parts - 1)) call CBA_fnc_capitalize };
                        _options pushBack _catName;
                        _values pushBack _catKey;
                    };
                } forEach (_sortedVehicles select 1);
                };

                // A hub with water near it offers boats, which a convoy doesn't (#1369): any category of the hub's
                // catalogue that holds one, as mods keep boats in categories of their own. With no water near,
                // collectCatalogue has taken them out. Only the boats of a category added here are listed: a mod may keep
                // tanks or soldiers in the same one (boatsOnly). Aircraft the hub offers come in the same way (#1396).
                _logic setVariable ["ALiVE_PR_boatCats", []];
                if (_selectedDeliveryValue == "PR_COLLECT") then {
                    private _hubRules = _logic getVariable ["ALiVE_PR_hubRules", createHashMap];
                    {
                        private _classList = [_sortedVehicles, _x, []] call ALIVE_fnc_hashGet;
                        if (!(_x in _values) && {_classList isEqualType []} && {(_classList findIf { _x isKindOf "Ship" || {_x isKindOf "Air" && {["airOffered", [_hubRules, _x]] call ALIVE_fnc_hub}} }) > -1}) then {
                            private _catName = getText (configFile >> "CfgVehicleClasses" >> _x >> "displayName");
                            _options pushBack ([_catName, _x] select (_catName == ""));
                            _values pushBack _x;
                            (_logic getVariable "ALiVE_PR_boatCats") pushBack _x;
                        };
                    } forEach (_sortedVehicles select 1);
                };

                // PR_HELI_INSERT: static data only includes "Air" by default.
                // Supplement with slingable ground categories so players can
                // request vehicles that can be underslung and delivered by heli.
                if (_selectedDeliveryValue == "PR_HELI_INSERT") then {
                    private _extraCategories = ["Car","Armored","Support","Static"];
                    {
                        if !(_x in _values) then {
                            _options pushBack _x;
                            _values pushBack _x;
                        };
                    } forEach _extraCategories;
                };

                _selectedSupplyListOptions set [1,_options];
                _selectedSupplyListValues set [1,_values];
            };
            case "Defence Stores": {

                // Scan sortedVehicles for categories containing static/structure objects
                // (not Man, not crewed vehicles, not ammo boxes).
                // The static side options ("Fortifications", "Tents" etc.) are vanilla
                // vehicleClass names that mod factions don't use.
                _options = ["<< Back"];
                _values  = ["<< Back"];

                private _vehicleCats = ["Car","Armored","Air","Ship","Support","Static","StaticWeapon"];

                {
                    private _catKey = _x;
                    if !(_catKey in _vehicleCats) then {
                        private _classList = [_sortedVehicles, _catKey] call ALIVE_fnc_hashGet;
                        if (!isNil "_classList" && {_classList isEqualType []} && {count _classList > 0}) then {
                            private _hasStatic = false;
                            {
                                if (!(_x isKindOf "Man") && !(_x isKindOf "LandVehicle") && !(_x isKindOf "Air") && !(_x isKindOf "Ship") && !(_x isKindOf "Ammo")) exitWith {
                                    _hasStatic = true;
                                };
                            } forEach _classList;
                            if (_hasStatic && !(_catKey in _values)) then {
                                private _parts = [_catKey, "_"] call CBA_fnc_split;
                                private _catName = (_parts select (count _parts - 1)) call CBA_fnc_capitalize;
                                _options pushBack _catName;
                                _values  pushBack _catKey;
                            };
                        };
                    };
                } forEach (_sortedVehicles select 1);

                // Always include Static (sandbags, barbed wire etc.)
                if !("Static" in _values) then {
                    private _staticList = [_sortedVehicles, "Static"] call ALIVE_fnc_hashGet;
                    if (!isNil "_staticList" && {count _staticList > 0}) then {
                        _options pushBack "Static";
                        _values  pushBack "Static";
                    };
                };

                _selectedSupplyListOptions set [1,_options];
                _selectedSupplyListValues  set [1,_values];
            };
            case "Combat Supplies": {

                // Scan sortedVehicles for categories containing ammo/supply objects.
                // The static side option ("Ammo") is a vanilla vehicleClass name
                // that mod factions may not use.
                _options = ["<< Back"];
                _values  = ["<< Back"];

                {
                    private _catKey = _x;
                    private _classList = [_sortedVehicles, _catKey] call ALIVE_fnc_hashGet;
                    if (!isNil "_classList" && {_classList isEqualType []} && {count _classList > 0}) then {
                        private _hasAmmo = false;
                        {
                            // Arma 3's ammo and supply crates descend from ReammoBox_F, a
                            // separate base from ReammoBox, so without it no crate counted
                            // and the category holding them was never offered.
                            // A box the mission whitelists counts too: cardboard and wooden
                            // boxes are plain objects, not ammo crates (AshTray on Discord). The Also list
                            // brings boxes in the same way.
                            if (_x isKindOf "Ammo" || {_x isKindOf "ReammoBox"} || {_x isKindOf "AmmoBox"} || {_x isKindOf "ReammoBox_F"}
                                || {(_x in ALiVE_PR_WHITELIST || {_x in (missionNamespace getVariable ["ALiVE_PR_ALSO", []])} || {_x in (missionNamespace getVariable ["ALiVE_PR_HUB_ALSO", []])}) && {!(_x isKindOf "AllVehicles")}}) exitWith {
                                _hasAmmo = true;
                            };
                        } forEach _classList;
                        if (_hasAmmo && !(_catKey in _values)) then {
                            private _parts = [_catKey, "_"] call CBA_fnc_split;
                            private _catName = (_parts select (count _parts - 1)) call CBA_fnc_capitalize;
                            _options pushBack _catName;
                            _values  pushBack _catKey;
                        };
                    };
                } forEach (_sortedVehicles select 1);

                _selectedSupplyListOptions set [1,_options];
                _selectedSupplyListValues  set [1,_values];
            };
        };
        _options = _selectedSupplyListOptions select 1;
        _values = _selectedSupplyListValues select 1;
        private _keep = [];
        {
            private _items = [_logic, "supplyItems", [_x, _selectedValue, true]] call MAINCLASS;
            if (_x == "<< Back" || {isNil "_items"} || {(_items select 1) isNotEqualTo []}) then { _keep pushBack _forEachIndex };
        } forEach _values;
        _result = [_keep apply { _options select _x }, _keep apply { _values select _x }];
    };
    // Folders by kind (Jman, 30 Oct): the second level used to be the config's own category names
    // ("Weaponssecondary", "Structures_Military"). It's now the kinds the shared lists use (ALIVE_fnc_lists).
    // [class] -> CAR, TRUCK, ARMOUR, ARTILLERY, AIR or BOAT for a vehicle, else STATIC, FORTIFICATION,
    // SUPPLY, GEAR, TROOPS, or OTHER for what the lists don't place
    case "supplyKindOf": {
        (["kindOf", _args] call ALIVE_fnc_lists) params [["_kind", ""], "", ["_sub", ""]];
        _result = switch (_kind) do {
            // APCs and tanks share the Armour folder
            case "VEHICLE": { switch (_sub) do { case "": {"CAR"}; case "APC"; case "TANK": {"ARMOUR"}; default {_sub} } };
            case "": { "OTHER" };
            default { _kind };
        };
    };
    // What each top-level choice offers for the selected delivery, by kind: a HashMap of top ->
    // [[kind, names, classes, categories], ...], folders in a fixed order and items by name. It's built
    // from the same categories and the same delivery filter as before, so a choice offers exactly what it
    // did. Each item keeps its category, because the delivery reads it (a helicopter's "Air" means it flies
    // itself in). nil until the vehicle cache is ready; kept until the delivery or the catalogue changes.
    case "supplyTree": {
        _result = nil;
        if (!isNil "ALIVE_PR_vehicleCacheReady" && {ALIVE_PR_vehicleCacheReady}) then {
            private _delivery = [_logic,"selectedDeliveryListValue"] call MAINCLASS;
            private _sorted = [_logic,"sortedVehicles"] call MAINCLASS;
            if (isNil "_sorted" || {!(_sorted isEqualType [])} || {count _sorted < 2}) then { _sorted = [] call ALiVE_fnc_hashCreate };
            // the catalogue itself is part of the key: at a hub, or back from one, it's a different list
            // and so is what decides on aircraft, as two hubs with the same catalogue can differ there
            private _hubRules = if (_delivery == "PR_COLLECT") then { _logic getVariable ["ALiVE_PR_hubRules", createHashMap] } else { createHashMap };
            private _key = [_delivery, count (ALIVE_PR_vehicleCache select 1), +(_sorted select 1), +(_sorted select 2), _hubRules getOrDefault ["airList", false], +(_hubRules getOrDefault ["airNamed", []])];
            private _kept = _logic getVariable ["ALiVE_PR_supplyTree", []];
            if ((_kept param [0, []]) isEqualTo _key) exitWith { _result = _kept select 1 };
            private _order = ["CAR","TRUCK","ARMOUR","ARTILLERY","AIR","BOAT","STATIC","FORTIFICATION","SUPPLY","GEAR","TROOPS","OTHER"];
            private _tree = createHashMap;
            {
                private _top = _x;
                private _buckets = createHashMap;
                private _seen = createHashMap;
                {
                    private _cat = _x;
                    private _items = if (_cat == "<< Back") then { nil } else { [_logic, "supplyItems", [_cat, _top]] call MAINCLASS };
                    if (!isNil "_items") then {
                        private _names = _items select 0;
                        {
                            if !(_x in _seen) then {
                                _seen set [_x, true];
                                private _kind = [_logic, "supplyKindOf", _x] call MAINCLASS;
                                if !(_kind in _buckets) then { _buckets set [_kind, []] };
                                (_buckets get _kind) pushBack [_names select _forEachIndex, _x, _cat];
                            };
                        } forEach (_items select 1);
                    };
                } forEach (([_logic, "supplyRawCategories", [_top]] call MAINCLASS) select 1);
                private _folders = [];
                {
                    if (_x in _buckets) then {
                        private _b = _buckets get _x;
                        _b sort true;
                        _folders pushBack [_x, _b apply { _x select 0 }, _b apply { _x select 1 }, _b apply { _x select 2 }];
                    };
                } forEach _order;
                _tree set [_top, _folders];
            } forEach ["Vehicles","Defence Stores","Combat Supplies"];
            // a crate is listed once, under Combat Supplies: the old categories put a category's crates under
            // Defence Stores as well, which the kind folders made plain ("Supply crates" under both). Anything
            // else a mission's lists bring into Combat Supplies (sandbags on an Also list) stays in both.
            private _crates = createHashMap;
            { if ((_x select 0) == "SUPPLY") then { { _crates set [_x, true] } forEach (_x select 2) } } forEach (_tree get "Combat Supplies");
            private _defence = [];
            {
                _x params ["_kind", "_n", "_c", "_k"];
                private _keep = [];
                { if !(_x in _crates) then { _keep pushBack _forEachIndex } } forEach _c;
                if (_keep isNotEqualTo []) then { _defence pushBack [_kind, _keep apply { _n select _x }, _keep apply { _c select _x }, _keep apply { _k select _x }] };
            } forEach (_tree get "Defence Stores");
            _tree set ["Defence Stores", _defence];
            _logic setVariable ["ALiVE_PR_supplyTree", [_key, _tree]];
            _result = _tree;
        };
    };
    // [top-level choice] -> [names, values] of its folders, << Back first, each named with what it holds for
    // this delivery ("Cars (12)"). Until the vehicle cache is ready, the categories as they were, unchecked.
    case "supplyCategories": {
        _args params ["_selectedValue"];
        private _tree = [_logic, "supplyTree"] call MAINCLASS;
        if (isNil "_tree") exitWith { _result = [_logic, "supplyRawCategories", [_selectedValue]] call MAINCLASS };
        private _names = ["<< Back"];
        private _values = ["<< Back"];
        {
            _names pushBack format [localize "STR_ALIVE_PR_UI_FOLDER_COUNT", localize format ["STR_ALIVE_PR_KIND_%1", _x select 0], count (_x select 1)];
            _values pushBack ("KIND:" + (_x select 0));
        } forEach (_tree getOrDefault [_selectedValue, []]);
        _result = [_names, _values];
    };
    // [top-level choice, "KIND:x"] -> [names, classes, categories] in that folder
    case "supplyFolder": {
        _args params ["_top", "_value"];
        _result = [[], [], []];
        private _tree = [_logic, "supplyTree"] call MAINCLASS;
        if (!isNil "_tree") then {
            private _folders = _tree getOrDefault [_top, []];
            private _i = _folders findIf { ("KIND:" + (_x select 0)) == _value };
            if (_i > -1) then { _result = (_folders select _i) select [1, 3] };
        };
    };
    // text -> [names, classes, categories, top-level choices] of the items whose name or class name holds
    // it, from every folder, by name, at most 150
    case "supplySearch": {
        private _text = toLower _args;
        private _hits = [];
        private _tree = [_logic, "supplyTree"] call MAINCLASS;
        if (!isNil "_tree" && {_text != ""}) then {
            {
                private _top = _x;
                {
                    _x params ["", "_n", "_c", "_k"];
                    {
                        if (_text in toLower _x || {_text in toLower (_c select _forEachIndex)}) then { _hits pushBack [_x, _c select _forEachIndex, _k select _forEachIndex, _top] };
                    } forEach _n;
                } forEach (_tree getOrDefault [_top, []]);
            } forEach ["Vehicles","Defence Stores","Combat Supplies"];
        };
        _hits sort true;
        _hits resize ((count _hits) min 150);
        _result = [_hits apply { _x select 0 }, _hits apply { _x select 1 }, _hits apply { _x select 2 }, _hits apply { _x select 3 }];
    };
    // Leaves a search: the box emptied and, when asked, the top level drawn again
    case "supplySearchClear": {
        _args params [["_redraw", false]];
        _logic setVariable ["ALiVE_PR_searchRows", []];
        uiNamespace setVariable ["ALiVE_PR_lastSearch", ""];
        private _box = PR_getControl(PRTablet_CTRL_MainDisplay, PRTablet_CTRL_SupplySearch);
        if (!isNull _box) then { _box ctrlSetText "" };
        if (_redraw) then {
            private _list = PR_getControl(PRTablet_CTRL_MainDisplay, PRTablet_CTRL_SupplyList);
            private _topChoices = [_logic,"supplyTop"] call MAINCLASS;
            private _o = [_logic,"selectedSupplyListOptions"] call MAINCLASS;
            private _v = [_logic,"selectedSupplyListValues"] call MAINCLASS;
            _o set [0, _topChoices];
            _v set [0, +_topChoices];
            [_logic,"selectedSupplyListOptions",_o] call MAINCLASS;
            [_logic,"selectedSupplyListValues",_v] call MAINCLASS;
            [_logic,"selectedSupplyListDepth",0] call MAINCLASS;
            if (!isNull _list) then {
                lbClear _list;
                { _list lbAdd format ["%1", _x] } forEach _topChoices;
            };
        };
    };
    // [name, class, parents]: one supply item into the payload, from a folder or a search
    case "supplyAddPayload": {
        _args params ["_name", "_class", "_parents"];
        private _payloadListOptions = [_logic,"payloadListOptions"] call MAINCLASS;
        private _payloadListValues = [_logic,"payloadListValues"] call MAINCLASS;
        _payloadListOptions pushback _name;
        _payloadListValues pushback [_class, _parents];
        [_logic,"payloadListOptions",_payloadListOptions] call MAINCLASS;
        [_logic,"payloadListValues",_payloadListValues] call MAINCLASS;
        private _payloadList = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadList);
        private _index = _payloadList lbAdd format["%1", _name];
        _payloadList lbSetTooltip [_index, _class];
        [_logic,"payloadUpdated"] call MAINCLASS;
    };
    // [list idc, row, name, SUPPLY or REINFORCE, value, parents]: the item a click picked out, for Add; [] for none
    case "pendingAdd": {
        _logic setVariable ["ALiVE_PR_pendingAdd", _args];
    };
    // true while the picked item's row is still the one highlighted in its list
    case "pendingLive": {
        private _pending = _logic getVariable ["ALiVE_PR_pendingAdd", []];
        _result = false;
        if (count _pending > 5) then {
            private _list = (findDisplay PRTablet_CTRL_MainDisplay) displayCtrl (_pending select 0);
            private _row = _pending select 1;
            _result = !isNull _list && {ctrlShown _list} && {lbCurSel _list == _row} && {(_list lbText _row) == format ["%1", _pending select 2]};
        };
    };
    // Add: the picked item into the payload; it stays picked, so Add again adds another
    case "addPending": {
        _result = false;
        if !([_logic, "pendingLive"] call MAINCLASS) exitWith {};
        (_logic getVariable ["ALiVE_PR_pendingAdd", []]) params ["_idc", "_row", "_name", "_kind", "_value", "_parents"];
        if (_kind == "SUPPLY") then {
            [_logic, "supplyAddPayload", [_name, _value, +_parents]] call MAINCLASS;
        } else {
            private _payloadListOptions = [_logic,"payloadListOptions"] call MAINCLASS;
            private _payloadListValues = [_logic,"payloadListValues"] call MAINCLASS;
            _payloadListOptions pushback _name;
            _payloadListValues pushback [_value, +_parents, "Reinforce"];
            [_logic,"payloadListOptions",_payloadListOptions] call MAINCLASS;
            [_logic,"payloadListValues",_payloadListValues] call MAINCLASS;
            private _payloadList = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadList);
            private _index = _payloadList lbAdd format["%1", _name];
            _payloadList lbSetTooltip [_index, _value];
            [_logic,"payloadUpdated"] call MAINCLASS;
        };
        _result = true;
    };
    // the top-level choices that lead to at least one item for the selected delivery
    case "supplyTop": {
        private _all = ["Vehicles","Defence Stores","Combat Supplies"];
        _result = _all select { count (([_logic, "supplyCategories", [_x]] call MAINCLASS) select 1) > 1 };
    };
    // Reinforce offers Individuals only when the catalogue holds a soldier, and Groups only when it holds a
    // group (Jman, 30 Oct). Both while the catalogue isn't built yet.
    case "reinforceTop": {
        private _sorted = [_logic,"sortedVehicles"] call MAINCLASS;
        private _groups = [_logic,"sortedGroups"] call MAINCLASS;
        if (isNil "_sorted" || {!(_sorted isEqualType [])} || {count _sorted < 2}) exitWith { _result = ["Individuals","Groups"] };
        private _men = false;
        {
            private _list = [_sorted, _x, []] call ALIVE_fnc_hashGet;
            if (_list isEqualType [] && {(_list findIf { _x isKindOf "Man" }) > -1}) exitWith { _men = true };
        } forEach (_sorted select 1);
        private _anyGroup = false;
        if (!isNil "_groups" && {_groups isEqualType []} && {count _groups > 1}) then {
            {
                private _cats = [_groups, _x] call ALIVE_fnc_hashGet;
                if (!isNil "_cats" && {_cats isEqualType []} && {count _cats > 1} && {(_cats select 1) isNotEqualTo []}) exitWith { _anyGroup = true };
            } forEach (_groups select 1);
        };
        _result = [];
        if (_men) then { _result pushBack "Individuals" };
        if (_anyGroup) then { _result pushBack "Groups" };
    };
    // The crates standing within 300 m of a request's destination when it is sent, on this machine: the Supplies
    // markers the delivery puts up leave them out and mark only what the request brings (#1091). [requestID, position]
    case "noteCratesBefore": {
        _args params [["_requestID", -1, [0]], ["_destination", [], [[]]]];
        if (count _destination < 2) exitWith {};
        private _before = _logic getVariable ["PR_cratesBefore", createHashMap];
        _before set [_requestID, (_destination nearObjects ["ReammoBox_F", 300]) + (_destination nearObjects ["Slingload_base_F", 300])];
        _logic setVariable ["PR_cratesBefore", _before];
    };
    case "destroy": {
        if (isServer) then {
            // if server
            _logic setVariable ["super", nil];
            _logic setVariable ["class", nil];

            [_logic, "destroy"] call SUPERCLASS;
        };
    };

    case "pr_item": {
        _result = [_logic,_operation,_args,DEFAULT_PR_ITEM] call ALIVE_fnc_OOsimpleOperation;
    };
    case "pr_item_custom": {
        _result = [_logic,_operation,_args,DEFAULT_PR_ITEM_CUSTOM] call ALIVE_fnc_OOsimpleOperation;
    };
    case "pr_restrictionType": {
        _result = [_logic,_operation,_args,DEFAULT_RESTRICTION_TYPE] call ALIVE_fnc_OOsimpleOperation;
    };
    case "pr_restrictionDeliveryAirDrop": {
        if (typeName _args == "BOOL") then {
            _logic setVariable ["pr_restrictionDeliveryAirDrop", _args];
        } else {
            _args = _logic getVariable ["pr_restrictionDeliveryAirDrop", true];
        };
        if (typeName _args == "STRING") then {
                if(_args == "true") then {_args = true;} else {_args = false;};
                _logic setVariable ["pr_restrictionDeliveryAirDrop", _args];
        };
        ASSERT_TRUE(typeName _args == "BOOL",str _args);

        _result = _args;
    };
    case "pr_restrictionDeliveryInsert": {
        if (typeName _args == "BOOL") then {
            _logic setVariable ["pr_restrictionDeliveryInsert", _args];
        } else {
            _args = _logic getVariable ["pr_restrictionDeliveryInsert", true];
        };
        if (typeName _args == "STRING") then {
                if(_args == "true") then {_args = true;} else {_args = false;};
                _logic setVariable ["pr_restrictionDeliveryInsert", _args];
        };
        ASSERT_TRUE(typeName _args == "BOOL",str _args);

        _result = _args;
    };
    case "pr_restrictionDeliveryConvoy": {
        if (typeName _args == "BOOL") then {
            _logic setVariable ["pr_restrictionDeliveryConvoy", _args];
        } else {
            _args = _logic getVariable ["pr_restrictionDeliveryConvoy", true];
        };
        if (typeName _args == "STRING") then {
                if(_args == "true") then {_args = true;} else {_args = false;};
                _logic setVariable ["pr_restrictionDeliveryConvoy", _args];
        };
        ASSERT_TRUE(typeName _args == "BOOL",str _args);

        _result = _args;
    };
    case "pr_audio": {
        // The editor stores a yes or no here as text. The shared settings helper replaces
        // any value whose type differs from the default it is handed, and writes that
        // default back onto the module, so handing it a plain yes or no threw the setting
        // away and stamped the default over it permanently. Keep it as text on the way
        // through for that reason, and settle it on the way out so callers need not care.
        if (_args isEqualType true) then { _args = ["false", "true"] select _args };

        private _value = [_logic, _operation, _args, "true"] call ALIVE_fnc_OOsimpleOperation;

        if (_value isEqualType true) then {
            _result = _value;
        } else {
            _result = (toLower (_value + "")) in ["true", "yes", "1"];
        };
    };
    case "countsAir": {
        _result = [_logic,_operation,_args,DEFAULT_COUNT_AIR] call ALIVE_fnc_OOsimpleOperation;
    };
    case "countsInsert": {
        _result = [_logic,_operation,_args,DEFAULT_COUNT_INSERT] call ALIVE_fnc_OOsimpleOperation;
    };
    case "countsConvoy": {
        _result = [_logic,_operation,_args,DEFAULT_COUNT_CONVOY] call ALIVE_fnc_OOsimpleOperation;
    };
    case "currentWeight": {
        _result = [_logic,_operation,_args,DEFAULT_SCALAR] call ALIVE_fnc_OOsimpleOperation;
    };
    case "currentGroups": {
        _result = [_logic,_operation,_args,DEFAULT_SCALAR] call ALIVE_fnc_OOsimpleOperation;
    };
    case "currentVehicles": {
        _result = [_logic,_operation,_args,DEFAULT_SCALAR] call ALIVE_fnc_OOsimpleOperation;
    };
    case "currentIndividuals": {
        _result = [_logic,_operation,_args,DEFAULT_SCALAR] call ALIVE_fnc_OOsimpleOperation;
    };

    case "state": {
        _result = [_logic,_operation,_args,DEFAULT_STATE] call ALIVE_fnc_OOsimpleOperation;
    };
    case "side": {
        _result = [_logic,_operation,_args,DEFAULT_SIDE] call ALIVE_fnc_OOsimpleOperation;
    };
    case "faction": {
        _result = [_logic,_operation,_args,DEFAULT_FACTION] call ALIVE_fnc_OOsimpleOperation;
    };

    case "deliveryListOptions": {
        _result = [_logic,_operation,_args,DEFAULT_SELECTED_OPTIONS] call ALIVE_fnc_OOsimpleOperation;
    };
    case "deliveryListValues": {
        _result = [_logic,_operation,_args,DEFAULT_SELECTED_VALUES] call ALIVE_fnc_OOsimpleOperation;
    };
    case "selectedDeliveryListIndex": {
        _result = [_logic,_operation,_args,DEFAULT_SELECTED_INDEX] call ALIVE_fnc_OOsimpleOperation;
    };
    case "selectedDeliveryListValue": {
        _result = [_logic,_operation,_args,DEFAULT_SELECTED_VALUE] call ALIVE_fnc_OOsimpleOperation;
    };

    case "selectedSupplyListOptions": {
        _result = [_logic,_operation,_args,DEFAULT_SELECTED_OPTIONS] call ALIVE_fnc_OOsimpleOperation;
    };
    case "selectedSupplyListValues": {
        _result = [_logic,_operation,_args,DEFAULT_SELECTED_VALUES] call ALIVE_fnc_OOsimpleOperation;
    };
    case "selectedSupplyListDepth": {
        _result = [_logic,_operation,_args,DEFAULT_SELECTED_DEPTH] call ALIVE_fnc_OOsimpleOperation;
    };
    case "selectedSupplyListIndex": {
        _result = [_logic,_operation,_args,DEFAULT_SELECTED_INDEX] call ALIVE_fnc_OOsimpleOperation;
    };
    case "selectedSupplyListValue": {
        _result = [_logic,_operation,_args,DEFAULT_SELECTED_VALUE] call ALIVE_fnc_OOsimpleOperation;
    };
    case "selectedSupplyListParents": {
        _result = [_logic,_operation,_args,DEFAULT_SELECTED_VALUES] call ALIVE_fnc_OOsimpleOperation;
    };

    case "selectedReinforceListOptions": {
        _result = [_logic,_operation,_args,DEFAULT_SELECTED_OPTIONS] call ALIVE_fnc_OOsimpleOperation;
    };
    case "selectedReinforceListValues": {
        _result = [_logic,_operation,_args,DEFAULT_SELECTED_VALUES] call ALIVE_fnc_OOsimpleOperation;
    };
    case "selectedReinforceListDepth": {
        _result = [_logic,_operation,_args,DEFAULT_SELECTED_DEPTH] call ALIVE_fnc_OOsimpleOperation;
    };
    case "selectedReinforceListIndex": {
        _result = [_logic,_operation,_args,DEFAULT_SELECTED_INDEX] call ALIVE_fnc_OOsimpleOperation;
    };
    case "selectedReinforceListValue": {
        _result = [_logic,_operation,_args,DEFAULT_SELECTED_VALUE] call ALIVE_fnc_OOsimpleOperation;
    };
    case "selectedReinforceListParents": {
        _result = [_logic,_operation,_args,DEFAULT_SELECTED_VALUES] call ALIVE_fnc_OOsimpleOperation;
    };

    case "payloadListOptions": {
        _result = [_logic,_operation,_args,DEFAULT_SELECTED_OPTIONS] call ALIVE_fnc_OOsimpleOperation;
    };
    case "payloadListValues": {
        _result = [_logic,_operation,_args,DEFAULT_SELECTED_VALUES] call ALIVE_fnc_OOsimpleOperation;
    };
    case "payloadListIndex": {
        _result = [_logic,_operation,_args,DEFAULT_SELECTED_INDEX] call ALIVE_fnc_OOsimpleOperation;
    };
    case "payloadListValue": {
        _result = [_logic,_operation,_args,DEFAULT_SELECTED_VALUE] call ALIVE_fnc_OOsimpleOperation;
    };

    case "payloadComboOptions": {
        _result = [_logic,_operation,_args,DEFAULT_SELECTED_OPTIONS] call ALIVE_fnc_OOsimpleOperation;
    };
    case "payloadComboValues": {
        _result = [_logic,_operation,_args,DEFAULT_SELECTED_VALUES] call ALIVE_fnc_OOsimpleOperation;
    };
    case "payloadComboIndex": {
        _result = [_logic,_operation,_args,DEFAULT_SELECTED_INDEX] call ALIVE_fnc_OOsimpleOperation;
    };
    case "payloadComboValue": {
        _result = [_logic,_operation,_args,DEFAULT_SELECTED_VALUE] call ALIVE_fnc_OOsimpleOperation;
    };

    // With Collect at a Hub chosen, the tablet reads the hub's copy of the catalogue (collectCatalogue)
    case "sortedVehicles": {
        if (isNil "_args" || {_args isEqualTo objNull}) then {
            if ((_logic getVariable ["selectedDeliveryListValue", ""]) == "PR_COLLECT") exitWith { _result = ([_logic, "collectCatalogue"] call MAINCLASS) select 0 };
            _result = [_logic,_operation,_args,DEFAULT_SORTED_VEHICLES] call ALIVE_fnc_OOsimpleOperation;
        } else {
            _result = [_logic,_operation,_args,DEFAULT_SORTED_VEHICLES] call ALIVE_fnc_OOsimpleOperation;
        };
    };
    case "sortedGroups": {
        if (isNil "_args" || {_args isEqualTo objNull}) then {
            if ((_logic getVariable ["selectedDeliveryListValue", ""]) == "PR_COLLECT") exitWith { _result = ([_logic, "collectCatalogue"] call MAINCLASS) select 1 };
            _result = [_logic,_operation,_args,DEFAULT_SORTED_GROUPS] call ALIVE_fnc_OOsimpleOperation;
        } else {
            _result = [_logic,_operation,_args,DEFAULT_SORTED_GROUPS] call ALIVE_fnc_OOsimpleOperation;
        };
    };
    // The catalogue at the hub the player stands at (#1091): the tablet's own, then that hub's Only
    // These, Never and Also lists on top, as [vehicles, groups]. Built on a copy, so Convoy and the
    // other deliveries never see a hub's Also. Kept until the player is at another Hub module's hub.
    case "collectCatalogue": {
        private _vehicles = [_logic,"sortedVehicles",objNull,DEFAULT_SORTED_VEHICLES] call ALIVE_fnc_OOsimpleOperation;
        private _groups = [_logic,"sortedGroups",objNull,DEFAULT_SORTED_GROUPS] call ALIVE_fnc_OOsimpleOperation;
        if (isNil "_vehicles" || {!(_vehicles isEqualType [])} || {count _vehicles < 2}) then { _vehicles = [] call ALIVE_fnc_hashCreate };
        if (isNil "_groups" || {!(_groups isEqualType [])} || {count _groups < 2}) then { _groups = [] call ALIVE_fnc_hashCreate };
        private _hub = ["nearHub", [player]] call ALIVE_fnc_hub;
        private _module = if (isNull _hub) then { objNull } else { (_hub getVariable ["ALiVE_hub", []]) param [3, objNull] };
        if (isNull _module) exitWith { _logic setVariable ["ALiVE_PR_hubRules", createHashMap]; _result = [_vehicles, _groups] };
        private _rules = ["catalogueRules", [_module, _hub]] call ALIVE_fnc_hub;
        _logic setVariable ["ALiVE_PR_hubRules", _rules];
        // no water near this hub: no boats (#1369). hubBoatsCut tells the tablet to say so
        private _water = [_logic, "hubWater", _hub] call MAINCLASS;
        private _cutBoats = {
            private _cut = false;
            {
                private _list = [_vehicles, _x] call ALIVE_fnc_hashGet;
                private _dry = _list select { !(_x isKindOf "Ship") };
                if (count _dry < count _list) then {
                    _cut = true;
                    if (_dry isEqualTo []) then { [_vehicles, _x] call ALIVE_fnc_hashRem } else { [_vehicles, _x, _dry] call ALIVE_fnc_hashSet };
                };
            } forEach +(_vehicles select 1);
            _logic setVariable ["ALiVE_PR_hubBoatsCut", _cut];
        };
        private _noRules = ["empty", _rules] call ALIVE_fnc_lists;
        private _uncut = if (_rules getOrDefault ["ownList", false]) then { _logic getVariable ["ALiVE_PR_uncutVehicles", []] } else { [] };
        if (_noRules && {_water} && {_uncut isEqualTo []}) exitWith { _logic setVariable ["ALiVE_PR_hubBoatsCut", false]; _result = [_vehicles, _groups] };
        // by module, whether the hub is a supply point one with its own cut (#1091), and whether it has water
        private _keyKept = [_module, (_hub getVariable ["ALiVE_hub_built", ""]) == "SUPPLY", _water];
        private _kept = _logic getVariable ["ALiVE_PR_collectCatalogue", []];
        if ((_kept param [0, []]) isEqualTo _keyKept) exitWith {
            _logic setVariable ["ALiVE_PR_hubBoatsCut", _kept param [3, false]];
            _result = [_kept select 1, _kept select 2];
        };
        private _tablets = createHashMap;
        { { _tablets set [_x, true] } forEach _x } forEach (_vehicles select 2);
        if (_uncut isNotEqualTo []) then {
            // aircraft where the tablet itself lists them, and the ones this hub offers (#1396)
            _uncut = +_uncut;
            {
                private _list = ([_uncut, _x] call ALIVE_fnc_hashGet) select { !(_x isKindOf "Air") || {_x in _tablets} || {["airOffered", [_rules, _x]] call ALIVE_fnc_hub} };
                if (_list isEqualTo []) then { [_uncut, _x] call ALIVE_fnc_hashRem } else { [_uncut, _x, _list] call ALIVE_fnc_hashSet };
            } forEach +(_uncut select 1);
            _vehicles = _uncut;
        } else {
            _vehicles = +_vehicles;
        };
        _groups = +_groups;
        {
            private _category = _x;
            private _list = ([_vehicles, _category] call ALIVE_fnc_hashGet) select { ["allows", [_rules, _x]] call ALIVE_fnc_PRCatalogueRules };
            if (_list isEqualTo []) then { [_vehicles, _category] call ALIVE_fnc_hashRem } else { [_vehicles, _category, _list] call ALIVE_fnc_hashSet };
        } forEach +(_vehicles select 1);
        // one of each model, as the tablet's default list shows its own. An Only These list of vehicles or crates is shown
        // as written
        if (_uncut isNotEqualTo [] && {!(_rules getOrDefault ["onlyObjects", false])}) then {
            private _every = [];
            { _every append _x } forEach (_vehicles select 2);
            private _fold = createHashMapFromArray [["fold", 1], ["onlyClasses", _rules getOrDefault ["onlyClasses", []]], ["alsoClasses", _rules getOrDefault ["alsoClasses", []]]];
            private _one = createHashMap;
            { _one set [_x, true] } forEach (["fold", [_fold, _every]] call ALIVE_fnc_lists);
            {
                private _list = ([_vehicles, _x] call ALIVE_fnc_hashGet) select { _x in _one };
                if (_list isEqualTo []) then { [_vehicles, _x] call ALIVE_fnc_hashRem } else { [_vehicles, _x, _list] call ALIVE_fnc_hashSet };
            } forEach +(_vehicles select 1);
        };
        ["addAlso", [_rules, _vehicles]] call ALIVE_fnc_PRCatalogueRules;
        ["filterGroups", [_rules, _groups, [_logic,"side"] call MAINCLASS]] call ALIVE_fnc_PRCatalogueRules;
        if (_water) then { _logic setVariable ["ALiVE_PR_hubBoatsCut", false] } else { call _cutBoats };
        // the hub's Also classes the tablet never listed get a name to show; a hub never weighs a load
        ALiVE_PR_HUB_ALSO = _rules getOrDefault ["alsoClasses", []];
        ALiVE_PR_HUB_ONLY = _rules getOrDefault ["onlyClasses", []];
        // nor do those the hub's own list keeps and the tablet's default list doesn't (#1399)
        private _unnamed = +ALiVE_PR_HUB_ALSO;
        if (_uncut isNotEqualTo []) then { { _unnamed append (_x select { !(_x in _tablets) }) } forEach (_vehicles select 2) };
        if (!isNil "ALIVE_PR_vehicleCache") then {
            {
                if !(_x in (ALIVE_PR_vehicleCache select 1)) then {
                    private _name = getText (configFile >> "CfgVehicles" >> _x >> "displayName");
                    [ALIVE_PR_vehicleCache, _x, [[_name, _x] select (_name == ""), 0]] call ALIVE_fnc_hashSet;
                };
            } forEach _unnamed;
        };
        _logic setVariable ["ALiVE_PR_collectCatalogue", [_keyKept, _vehicles, _groups, _logic getVariable ["ALiVE_PR_hubBoatsCut", false]]];
        _result = [_vehicles, _groups];
    };
    // Whether a hub has water near enough for a boat, looked for again every 10 s, as the tablet asks many times over
    // while it builds its lists. [hub] or hub -> true or false
    case "hubWater": {
        private _known = _logic getVariable ["ALiVE_PR_hubWater", [objNull, -100, false]];
        if ((_known select 0) isEqualTo _args && {diag_tickTime - (_known select 1) < 10}) exitWith { _result = _known select 2 };
        _result = (["boatSpots", [_args, 1]] call ALIVE_fnc_hub) isNotEqualTo [];
        _logic setVariable ["ALiVE_PR_hubWater", [_args, diag_tickTime, _result]];
    };
    case "marker": {
        _result = [_logic,_operation,_args,DEFAULT_MARKER] call ALIVE_fnc_OOsimpleOperation;
    };
    case "destinationMarker": {
        _result = [_logic,_operation,_args,DEFAULT_DESTINATION_MARKER] call ALIVE_fnc_OOsimpleOperation;
    };
    case "destination": {
        _result = [_logic,_operation,_args,DEFAULT_DESTINATION] call ALIVE_fnc_OOsimpleOperation;
    };
    // Where a delivery is set down (arismagicgr, #1091 thread): the module's Set Down At lists marker names and object
    // classes; a destination picked within 300 m of one of them moves to the nearest, so a mission can keep deliveries
    // on its pads. Empty (and every mission saved before the setting) leaves the picked spot as it is.
    // [position] -> position
    case "setDownAt": {
        _result = +_args;
        private _text = _logic getVariable ["pr_setdown", ""];
        if (!(_text isEqualType "") || {count _args < 2}) exitWith {};
        private _names = (_text splitString ", ;") select { _x != "" };
        if (_names isEqualTo []) exitWith {};
        private _at = [_args select 0, _args select 1, 0];
        private _spots = (_names select { (getMarkerPos _x) isNotEqualTo [0, 0, 0] }) apply { getMarkerPos _x };
        private _classes = _names select { isClass (configFile >> "CfgVehicles" >> _x) };
        if (_classes isNotEqualTo []) then { _spots append ((nearestObjects [_at, _classes, 300]) apply { getPosATL _x }) };
        _spots = _spots select { (_x distance2D _at) <= 300 };
        if (_spots isEqualTo []) exitWith {};
        private _best = _spots select 0;
        { if ((_x distance2D _at) < (_best distance2D _at)) then { _best = _x } } forEach _spots;
        _result = [_best select 0, _best select 1, 0];
    };
    case "payloadReady": {
        _result = [_logic,_operation,_args,DEFAULT_PAYLOAD_READY] call ALIVE_fnc_OOsimpleOperation;
    };
    case "requestStatus": {
        _result = [_logic,_operation,_args,DEFAULT_REQUEST_STATUS] call ALIVE_fnc_OOsimpleOperation;
    };

    case "statusListOptions": {
        _result = [_logic,_operation,_args,DEFAULT_SELECTED_OPTIONS] call ALIVE_fnc_OOsimpleOperation;
    };
    case "statusListValues": {
        _result = [_logic,_operation,_args,DEFAULT_SELECTED_VALUES] call ALIVE_fnc_OOsimpleOperation;
    };
    case "statusListIndex": {
        _result = [_logic,_operation,_args,DEFAULT_SELECTED_INDEX] call ALIVE_fnc_OOsimpleOperation;
    };
    case "statusListValue": {
        _result = [_logic,_operation,_args,DEFAULT_SELECTED_VALUE] call ALIVE_fnc_OOsimpleOperation;
    };
    case "statusMarker": {
        _result = [_logic,_operation,_args,DEFAULT_MARKER] call ALIVE_fnc_OOsimpleOperation;
    };

    case "factions": {
        if !(isnil "_args") then {
            if(typeName _args == "STRING") then {
                if !(_args == "") then {
                    _args = [_args, " ", ""] call CBA_fnc_replace;
                    _args = [_args, "[", ""] call CBA_fnc_replace;
                    _args = [_args, "]", ""] call CBA_fnc_replace;
                    _args = [_args, "'", ""] call CBA_fnc_replace;
                    _args = [_args, """", ""] call CBA_fnc_replace;
                    _args = [_args, ","] call CBA_fnc_split;

                    if(count _args > 0) then {
                        _logic setVariable [_operation, _args];
                    };
                } else {
                    _logic setVariable [_operation, []];
                };
            } else {
                if(typeName _args == "ARRAY") then {
                    _logic setVariable [_operation, _args];
                };
            };
        };

        _args = _logic getVariable [_operation, DEFAULT_FACTIONS];

        _result = _args;
    };

    case "filterFriendlyFactions": {
        if (typeName _args == "BOOL") then {
            _logic setVariable ["filterFriendlyFactions", _args];
        } else {
            _args = _logic getVariable ["filterFriendlyFactions", DEFAULT_FILTER_FRIENDLY_FACTIONS];
        };
        if (typeName _args == "STRING") then {
            if (_args == "true") then {_args = true;} else {_args = false;};
            _logic setVariable ["filterFriendlyFactions", _args];
        };
        ASSERT_TRUE(typeName _args == "BOOL", str _args);

        _result = _args;
    };

    case "blacklist": {
        if !(isnil "_args") then {
            if(typeName _args == "STRING") then {
                if !(_args == "") then {
                    _args = [_args, " ", ""] call CBA_fnc_replace;
                    _args = [_args, "[", ""] call CBA_fnc_replace;
                    _args = [_args, "]", ""] call CBA_fnc_replace;
                    _args = [_args, "'", ""] call CBA_fnc_replace;
                    _args = [_args, """", ""] call CBA_fnc_replace;
                    _args = [_args, ","] call CBA_fnc_split;

                    if(count _args > 0) then {
                        _logic setVariable [_operation, _args];
                    };
                } else {
                    _logic setVariable [_operation, []];
                };
            } else {
                if(typeName _args == "ARRAY") then {
                    _logic setVariable [_operation, _args];
                };
            };
        };

        _args = _logic getVariable [_operation, DEFAULT_RESTRICTION_BLACKLIST];

        _result = _args;
    };

    case "whitelist": {
        if !(isnil "_args") then {
            if(typeName _args == "STRING") then {
                if !(_args == "") then {
                    _args = [_args, " ", ""] call CBA_fnc_replace;
                    _args = [_args, "[", ""] call CBA_fnc_replace;
                    _args = [_args, "]", ""] call CBA_fnc_replace;
                    _args = [_args, "'", ""] call CBA_fnc_replace;
                    _args = [_args, """", ""] call CBA_fnc_replace;
                    _args = [_args, ","] call CBA_fnc_split;

                    if(count _args > 0) then {
                        _logic setVariable [_operation, _args];
                    };
                } else {
                    _logic setVariable [_operation, []];
                };
            } else {
                if(typeName _args == "ARRAY") then {
                    _logic setVariable [_operation, _args];
                };
            };
        };

        _args = _logic getVariable [_operation, DEFAULT_RESTRICTION_WHITELIST];

        _result = _args;
    };

    case "buildCatalogue": {
        // What the tablet offers one side: [sortedVehicles, sortedGroups]. The tablet builds it when
        // a player joins; the catalogue page's rig run and the Logistics Hub call it too, so it reads
        // everything off the module and the globals rather than the player.
        // [sideText, rules (optional: the module's own), factions (optional: ALIVE_PR_FACTIONLIST)]
        _args params [
            ["_sideText", DEFAULT_SIDE],
            ["_rules", _logic getVariable ["pr_catalogueRules", createHashMap]],
            ["_factionList", missionNamespace getVariable ["ALIVE_PR_FACTIONLIST", []]]
        ];
        private _sideNumber = [_sideText] call ALIVE_fnc_sideTextToNumber;
        // a faction's side as its config gives it, unless its ALiVE mapping is marked SideFromMapping
        // (Project OPFOR's North Korea, Syria and Turkey say WEST while their men and vehicles are not)
        private _factionSideNumber = {
            private _m = if (!isNil "ALIVE_factionCustomMappings" && {_this in (ALIVE_factionCustomMappings select 1)}) then { [ALIVE_factionCustomMappings, _this] call ALIVE_fnc_hashGet } else { [] };
            if (_m isNotEqualTo [] && {([_m, "SideFromMapping", false] call ALIVE_fnc_hashGet) isEqualTo true}) then { [_this call ALiVE_fnc_factionSide] call ALIVE_fnc_sideObjectToNumber } else { getNumber (configFile >> "CfgFactionClasses" >> _this >> "side") }
        };
        private _restrictionType = _logic getVariable ["pr_restrictionType", DEFAULT_RESTRICTION_TYPE];
        private _filterFriendlyFactions = missionNamespace getVariable ["ALIVE_pr_filterFriendlyFactions", DEFAULT_FILTER_FRIENDLY_FACTIONS];
        private _merged = _logic getVariable ["pr_factionWhitelist", []];
        if !(_merged isEqualType []) then { _merged = [] };
        private _blacklist = _rules getOrDefault ["neverClasses", []];
        private _whitelist = _rules getOrDefault ["onlyClasses", []];

        private _sortedVehicles = [] call ALiVE_fnc_hashCreate;
        private _sortedGroups = [] call ALiVE_fnc_hashCreate;

        // Check to see if there's a faction whitelist
        private _pr_faction_whitelist = [_logic, "factions", _logic getVariable ["pr_factionWhitelist", DEFAULT_FACTIONS]] call MAINCLASS;
        private _civ = count _pr_faction_whitelist == 0;

        // With no Factions list set and Filter Friendly Factions off, Side mode shows every
        // faction on the player's side, as that setting's tooltip says. _factionList
        // then holds only the player's own faction, put there for Faction mode, and narrowed
        // the side to it. The side's factions come from their config: the side-wide sort
        // below takes in other sides' and neutral vehicles too.
        private _sideFactions = _factionList;
        if (!_filterFriendlyFactions && {count _merged == 0}) then {
            _sideFactions = (("true" configClasses (configFile >> "CfgFactionClasses")) select {((configName _x) call _factionSideNumber) == _sideNumber}) apply {configName _x};
        };

        // get sorted config data
        if(_restrictionType == "SIDE") then {
            // Build the full side-wide vehicle hash first, then filter each
            // category's classname list to only vehicles whose CfgVehicles
            // faction entry matches one of the _factionList factions.
            // This prevents all installed mod factions appearing when only a
            // subset of friendly OPCOM factions should be available.
            private _allVehicles = [_sideText,_blacklist,_whitelist] call ALIVE_fnc_sortCFGVehiclesByClass;
            {
                private _category = _x;
                private _classList = [_allVehicles, _category] call ALiVE_fnc_hashGet;
                if (!isNil "_classList" && {_classList isEqualType []}) then {
                    // Supply crates tagged Default belong to no faction, so the faction test
                    // alone dropped every one of them: all of vanilla's and Expeditionary
                    // Forces' only crate. Faction mode already lets them in through side 3.
                    private _filtered = _classList select {
                        private _vFaction = getText (configFile >> "CfgVehicles" >> _x >> "faction");
                        _vFaction in _sideFactions || {_vFaction == "Default" && {_x isKindOf "ReammoBox_F"}}
                        // a crate the mission names in its whitelist, whatever it's built on (AshTray on Discord)
                        || {_x in _whitelist && {!(_x isKindOf "AllVehicles")}}
                    };
                    if (count _filtered > 0) then {
                        [_sortedVehicles, _category, _filtered] call ALiVE_fnc_hashSet;
                    };
                };
            } forEach (_allVehicles select 1);
            // A listed faction from another side (an allied AAF for a NATO player, or an allied
            // commander's faction) isn't in the side-wide sort at all, so the tablet came up with
            // no vehicles. Its own vehicles are taken as Faction mode takes them.
            {
                private _faction = _x;
                private _tempVehicles = [_faction, _blacklist, _whitelist, false] call ALIVE_fnc_sortCFGVehiclesByFactionClass;
                {
                    private _category = _x;
                    private _add = ([_tempVehicles, _category] call ALiVE_fnc_hashGet) select { getText (configFile >> "CfgVehicles" >> _x >> "faction") == _faction };
                    if (_add isNotEqualTo []) then {
                        private _list = [_sortedVehicles, _category, []] call ALiVE_fnc_hashGet;
                        { _list pushBackUnique _x } forEach _add;
                        [_sortedVehicles, _category, _list] call ALiVE_fnc_hashSet;
                    };
                } forEach (_tempVehicles select 1);
            } forEach (_sideFactions select { (_x call _factionSideNumber) != _sideNumber });
        }else{
            {
                private _tempVehicles = [_x,_blacklist,_whitelist, _civ] call ALIVE_fnc_sortCFGVehiclesByFactionClass;
                private _mergeHash = {
                    private _listOfVeh = [_sortedVehicles, _key, []] call ALiVE_fnc_hashGet;
                    {
                        private _item = _x;
                        _listOfVeh pushbackUnique _item;
                    } foreach _Value;
                    [_sortedVehicles,_key,_listOfVeh] call ALIVE_fnc_hashSet;
                };
                [_tempVehicles, _mergeHash] call CBA_fnc_hashEachPair;
            } foreach _factionList;
            // the faction sort takes in every civilian-side object in the game, thousands of
            // props on a modded game. Of those, keep the civilian vehicles and what a FOB would
            // build: crates, helipads, military walls, fences and structures, portable lights. Not
            // the gear lying on the ground (weapon holders), which counts as an ammo box too.
            {
                private _category = _x;
                private _list = ([_sortedVehicles, _category] call ALIVE_fnc_hashGet) select {
                    private _cfg = configFile >> "CfgVehicles" >> _x;
                    private _cat = toLower getText (_cfg >> "editorCategory");
                    private _sub = getText (_cfg >> "editorSubcategory");
                    getNumber (_cfg >> "side") != 3
                    || {getText (_cfg >> "faction") in _factionList}
                    || {_x isKindOf "AllVehicles"}
                    || {_x isKindOf "ReammoBox_F"}
                    || {_sub == "EdSubcat_Helipads"}
                    || {_sub == "EdSubcat_Military" && {(["walls", "fences", "structures"] findIf { _x in _cat }) >= 0} && {!("ruins" in _cat)} && {!("target" in toLower _x)}}
                    || {_sub == "EdSubcat_Lamps" && {"portablelight" in toLower _x}}
                    || {_x in _whitelist}
                };
                if (_list isEqualTo []) then { [_sortedVehicles, _category] call ALIVE_fnc_hashRem } else { [_sortedVehicles, _category, _list] call ALIVE_fnc_hashSet };
            } forEach +(_sortedVehicles select 1);
        };


        // get sorted group data
        // When filterFriendlyFactions is active, only include CfgGroups
        // entries for factions in _factionList (which has already
        // been narrowed to friendly OPCOM factions). This mirrors the
        // vehicle list filtering and prevents showing all mod factions.
        if(_restrictionType == "SIDE") then {
            // Build side-wide hash first, then discard keys not in _factionList
            private _allGroups = [_sideText] call ALIVE_fnc_sortCFGGroupsBySide;
            // The hash is keyed by CfgGroups folder, which is not always the faction's own name:
            // S.O.G. keeps B_MACV's groups under VN_MACV, the game BLU_G_F's under Guerilla. The
            // custom mappings name that folder, so a side's factions bring their folders in too.
            private _groupFolders = +_sideFactions;
            if (!isNil "ALIVE_factionCustomMappings") then {
                {
                    private _mapping = [ALIVE_factionCustomMappings, _x] call ALIVE_fnc_hashGet;
                    if (!isNil "_mapping" && {_mapping isEqualType []}) then {
                        private _folder = [_mapping, "GroupFactionName", ""] call ALIVE_fnc_hashGet;
                        if (_folder isEqualType "" && {_folder != ""}) then { _groupFolders pushBackUnique _folder };
                    };
                } forEach (_sideFactions select {_x in (ALIVE_factionCustomMappings select 1)});
            };
            {
                private _faction = _x;
                if (_faction in _groupFolders) then {
                    private _factionGroups = [_allGroups, _faction] call ALiVE_fnc_hashGet;
                    if (!isNil "_factionGroups" && {_factionGroups isEqualType []} && {count (_factionGroups select 1) > 0}) then {
                        [_sortedGroups, _faction, _factionGroups] call ALiVE_fnc_hashSet;
                    };
                };
            } forEach (_allGroups select 1);
            // a listed faction from another side has its groups under that side, so read them by faction
            {
                private _faction = _x;
                private _factionGroups = [[_sideText, _faction] call ALIVE_fnc_sortCFGGroupsByFaction, _faction] call ALiVE_fnc_hashGet;
                if (!isNil "_factionGroups" && {_factionGroups isEqualType []} && {count (_factionGroups select 1) > 0}) then {
                    [_sortedGroups, _faction, _factionGroups] call ALiVE_fnc_hashSet;
                };
            } forEach (_sideFactions select { !(_x in (_sortedGroups select 1)) && {(_x call _factionSideNumber) != _sideNumber} });
        }else{
            {
                private _tempGroups = [_sideText, _x] call ALIVE_fnc_sortCFGGroupsByFaction;
                private _factionGroups = [_tempGroups, _x] call ALiVE_fnc_hashGet;
                [_sortedGroups, _x, _factionGroups] call ALiVE_fnc_hashSet;
            } foreach _factionList;
        };
        if (missionNamespace getVariable ["ALiVE_sup_player_resupply_debug", false]) then {["SUP_PR - sortedGroups factions: %1", _sortedGroups select 1] call ALiVE_fnc_dump;};


        // A tablet left on its default list cuts its own catalogue just below, but not that of a hub with a list of its own.
        // Kept whole for those hubs, or a hub set to Armoured had no tanks to offer (#1399). Only for the tablet's own rules
        if (_rules isEqualTo (_logic getVariable ["pr_catalogueRules", createHashMap])) then {
            _logic setVariable ["ALiVE_PR_uncutVehicles", if ((_rules getOrDefault ["listDefault", false]) && {!(_rules getOrDefault ["onlyObjects", false])}) then { +_sortedVehicles } else { [] }];
            _logic setVariable ["ALiVE_PR_collectCatalogue", []];
        };

        // the List's kinds (SUPPLIES, TROOPS and so on): what the side or faction offers, cut to
        // the kinds it keeps; an Only These list of vehicles or crates sets the catalogue instead
        if ((_rules getOrDefault ["kinds", []]) isNotEqualTo [] && {!(_rules getOrDefault ["onlyObjects", false])}) then {
            {
                private _category = _x;
                private _list = ([_sortedVehicles, _category] call ALIVE_fnc_hashGet) select { ["allows", [_rules, _x]] call ALIVE_fnc_lists };
                if (_list isEqualTo []) then { [_sortedVehicles, _category] call ALIVE_fnc_hashRem } else { [_sortedVehicles, _category, _list] call ALIVE_fnc_hashSet };
            } forEach +(_sortedVehicles select 1);
        };
        // one of each model when the List folds variants (Standard does); an Only These list of
        // vehicles or crates is shown as written
        // across the whole catalogue, as one model may sit in two categories
        if ((_rules getOrDefault ["fold", -1]) > 0 && {!(_rules getOrDefault ["onlyObjects", false])}) then {
            private _every = [];
            { _every append ([_sortedVehicles, _x] call ALIVE_fnc_hashGet) } forEach (_sortedVehicles select 1);
            private _kept = createHashMap;
            { _kept set [_x, true] } forEach (["fold", [_rules, _every]] call ALIVE_fnc_lists);
            {
                private _list = ([_sortedVehicles, _x] call ALIVE_fnc_hashGet) select { _x in _kept };
                if (_list isEqualTo []) then { [_sortedVehicles, _x] call ALIVE_fnc_hashRem } else { [_sortedVehicles, _x, _list] call ALIVE_fnc_hashSet };
            } forEach +(_sortedVehicles select 1);
        };
        ["addAlso", [_rules, _sortedVehicles]] call ALIVE_fnc_PRCatalogueRules;
        ["filterGroups", [_rules, _sortedGroups, _sideText]] call ALIVE_fnc_PRCatalogueRules;

        _result = [_sortedVehicles, _sortedGroups];
    };

    case "init": {

        //Only one init per instance is allowed
        if !(isnil {_logic getVariable "initGlobal"}) exitwith {["SUP RESUPPLY - Only one init process per instance allowed! Exiting..."] call ALiVE_fnc_dump};

        //Start init
        _logic setVariable ["initGlobal", false];

        _logic setVariable ["super", SUPERCLASS];
        _logic setVariable ["class", MAINCLASS];
        _logic setVariable ["moduleType", "ALIVE_PR"];
        _logic setVariable ["startupComplete", false];

        ALIVE_SUP_PLAYER_RESUPPLY = _logic;

        // Enable Debug attribute drives the module-wide diagnostic gate. Coerce like pr_audio
        // below (bool when binarised, STRING "0"/"1" on -packonly builds). Only the server holds
        // the setting, as its Eden expression doesn't broadcast, so only the server works it out
        // and sends it: each player's machine used to find no value and send false over it.
        if (isServer) then {
            private _prDebug = _logic getVariable ["pr_debug", false];
            if !(_prDebug isEqualType true) then { _prDebug = parseNumber format ["%1", _prDebug] > 0; };
            ALiVE_sup_player_resupply_debug = _prDebug;
            publicVariable "ALiVE_sup_player_resupply_debug";
        };

        // pr_audio arrives as STRING "0"/"1" on builds packed without binarisation; the getter's
        // BOOL default would silently overwrite a "0" back to true, making audio impossible to
        // disable. Normalise once before any getter call (same guard Combat Support uses).
        private _prAudio = _logic getVariable ["pr_audio", true];
        if !(_prAudio isEqualType true) then {
            _prAudio = parseNumber format ["%1", _prAudio] > 0;
            _logic setVariable ["pr_audio", _prAudio];
        };

        // The Trigger Item attributes are put on the module by the Eden expression,
        // which runs on the server and does not broadcast. The menu gates read them
        // off the module on the machine they run on, so on a dedicated server a
        // client never receives them and falls back to the LaserDesignators default,
        // quietly ignoring whatever the mission asked for. The host is the server, so
        // the host alone gets the real value, which reads in game as "only the host
        // can call resupply". Broadcast them, the way Combat Support already does for
        // its own pair. (#958, which was only fixed in Combat Support)
        if (isServer) then {
            _logic setVariable ["pr_item", _logic getVariable ["pr_item", DEFAULT_PR_ITEM], true];
            _logic setVariable ["pr_item_custom", _logic getVariable ["pr_item_custom", DEFAULT_PR_ITEM_CUSTOM], true];
            // rank, slot and condition access, read on each player's machine (ALIVE_fnc_playerHasAccessRole)
            { _logic setVariable [_x, _logic getVariable [_x, ""], true] } forEach ["ALiVE_accessRank", "ALiVE_accessSlots", "ALiVE_accessCondition"];
            // The Factions list has the same gap: a mission saved before its expression was made
            // to broadcast keeps the old one, so it's sent from here, then a flag to say it's there.
            _logic setVariable ["pr_factionWhitelist", _logic getVariable ["pr_factionWhitelist", []], true];
            _logic setVariable ["pr_restrictionType", _logic getVariable ["pr_restrictionType", DEFAULT_RESTRICTION_TYPE], true];
            // The tablet catalogue's List and three lists, for the same reason: each machine reads
            // them into its own rules below
            {
                _logic setVariable [_x, _logic getVariable [_x, ""], true];
            } forEach ["pr_restrictionWhitelist", "pr_restrictionBlacklist", "pr_restrictionAlso", "pr_list", "pr_list_name", "pr_groups"];
            _logic setVariable ["pr_factionWhitelistSent", true, true];
        } else {
            // A player's machine waits for the server's copy, briefly: read too early, an empty
            // list would open the Side and Faction lists to more than the mission chose.
            private _t0 = time;
            waitUntil { sleep 0.2; (_logic getVariable ["pr_factionWhitelistSent", false]) || {time - _t0 > 30} };
        };

        // load static data
        call ALiVE_fnc_staticDataHandler;

        // Union multi-select list + manual override field; dedup and drop empties
        private _factionsRaw    = _logic getVariable ["pr_factionWhitelist",       []];
        private _factionsManual = _logic getVariable ["pr_factionWhitelistManual", ""];
        // Accepts ARRAY, bare CSV "a,b,c", or SQF array literal STRING
        // '["a","b"]' (canonical form emitted by fnc_edenFactionChoiceMultiSave).
        // Same strip-then-split pattern mil_opcom's `case "convert"` uses.
        private _factionsArr = if (typeName _factionsRaw == "ARRAY") then {
            +_factionsRaw
        } else {
            if (_factionsRaw == "") then { [] } else {
                private _stripped = [_factionsRaw, " ", ""] call CBA_fnc_replace;
                _stripped = [_stripped, "[", ""] call CBA_fnc_replace;
                _stripped = [_stripped, "]", ""] call CBA_fnc_replace;
                _stripped = [_stripped, """", ""] call CBA_fnc_replace;
                [_stripped, ","] call CBA_fnc_split
            }
        };
        private _manualArr = if (_factionsManual == "") then { [] } else {
            private _strippedManual = [_factionsManual, " ", ""] call CBA_fnc_replace;
            _strippedManual = [_strippedManual, "[", ""] call CBA_fnc_replace;
            _strippedManual = [_strippedManual, "]", ""] call CBA_fnc_replace;
            _strippedManual = [_strippedManual, """", ""] call CBA_fnc_replace;
            [_strippedManual, ","] call CBA_fnc_split
        };
        private _merged = [];
        {
            if (typeName _x == "STRING" && {_x != ""} && {_x != "NONE"} && {!(_x in _merged)}) then {
                _merged pushBack _x;
            };
        } forEach (_factionsArr + _manualArr);
        // Store merged result so the filterFriendlyFactions check below still works
        _logic setVariable ["pr_factionWhitelist", _merged];
        ALIVE_PR_FACTIONLIST = [_logic, "factions", _merged] call MAINCLASS;

        // If filterFriendlyFactions is enabled and no explicit whitelist was set,
        // replace ALIVE_PR_FACTIONLIST with factions from OPCOM instances friendly
        // to the server-side logic. The client-side init block does the same after
        // player side is resolved, so this covers the server path.
        private _filterFriendlyFactions = [_logic, "filterFriendlyFactions"] call MAINCLASS;
        missionNamespace setVariable ["ALIVE_pr_filterFriendlyFactions", _filterFriendlyFactions, true];

        // The catalogue's Only These, Never and Also lists, with the mission's own custom lists and
        // the placement blacklist folded in. Class names go to the two lists the config sort takes,
        // in their config spelling (so case no longer matters); group names stay in the rules and
        // never reach them, where a list naming only groups would empty the vehicle catalogue.
        private _rules = ["parseLogic", _logic] call ALIVE_fnc_PRCatalogueRules;
        ALiVE_PR_BLACKLIST = _rules get "neverClasses";
        ALiVE_PR_WHITELIST = _rules get "onlyClasses";
        ALiVE_PR_ALSO = _rules get "alsoClasses";
        // a hub that read the lists before the tablet had reads them again
        ALiVE_HUB_sideCatalogue = createHashMap;
        { _x setVariable ["ALiVE_hub_catRules", nil]; _x setVariable ["ALiVE_hub_catRulesSupply", nil] } forEach (missionNamespace getVariable ["ALiVE_hub_modules", []]);
        // a hub that started first has written its lists; one still to start writes them then
        [_logic, "blacklist", ALiVE_PR_BLACKLIST] call MAINCLASS;
        [_logic, "whitelist", ALiVE_PR_WHITELIST] call MAINCLASS;

        // Get on with it
        [_logic, "start"] call MAINCLASS;

        // Filter Friendly Factions reads the AI commanders, which only the server has, so a
        // dedicated server's clients found none and kept the player's own faction. The server
        // publishes, per side, the factions of every commander friendly to it, once each
        // commander placed in the mission is up (straight away when there are none).
        if (isServer && {_filterFriendlyFactions}) then {
            [] spawn {
                private _t0 = time;
                private _placed = count (allMissionObjects "ALiVE_mil_OPCOM");
                waitUntil { sleep 2; (count (missionNamespace getVariable ["OPCOM_instances", []]) >= _placed) || {time - _t0 > 120} };
                private _bySide = [["WEST", []], ["EAST", []], ["GUER", []], ["CIV", []]];
                {
                    if (_x isEqualType []) then {
                        private _opcomFactions = ([_x, "factions", []] call ALIVE_fnc_hashGet) select {(_x isEqualType "") && {_x != ""}};
                        {
                            private _friendSide = _x;
                            private _i = _bySide findIf {(_x select 0) == _friendSide};
                            if (_i > -1) then {
                                private _list = (_bySide select _i) select 1;
                                { if !(_x in _list) then { _list pushBack _x } } forEach _opcomFactions;
                            };
                        } forEach ([_x, "sidesfriendly", []] call ALIVE_fnc_hashGet);
                    };
                } forEach (missionNamespace getVariable ["OPCOM_instances", []]);
                ALIVE_PR_opcomFriendlyFactions = _bySide;
                publicVariable "ALIVE_PR_opcomFriendlyFactions";
            };
        };

        // The machine has an interface? Must be a MP client, SP client or a client that acts as host!
        if (hasInterface) then {

            _logic setVariable ["startupComplete", true];

            // set the player side

            private ["_playerSide","_sideNumber","_sideText","_playerFaction"];

            waitUntil {
                sleep 0.1;
                ((str side group player) != "UNKNOWN")
            };

            _playerSide = side group player;
            _sideNumber = [_playerSide] call ALIVE_fnc_sideObjectToNumber;
            _sideText = [_sideNumber] call ALIVE_fnc_sideNumberToText;

            if(_sideText == "CIV") then {
                _playerFaction = faction player;
                _playerSide = _playerFaction call ALiVE_fnc_factionSide;
                _sideNumber = [_playerSide] call ALIVE_fnc_sideObjectToNumber;
                _sideText = [_sideNumber] call ALIVE_fnc_sideNumberToText;
            };

            [_logic,"side",_sideText] call MAINCLASS;

            // set the player faction

            private ["_playerFaction"];

            _playerFaction = faction player;

            // A new array: the empty list is the same one kept as the module's Factions and as
            // pr_factionWhitelist, so adding to it made both read as set. The friendly filter
            // then stood aside for a list nobody chose, and Faction mode left out civilian vehicles.
            if (count ALIVE_PR_FACTIONLIST == 0) then {
                ALIVE_PR_FACTIONLIST = ALIVE_PR_FACTIONLIST + [_playerFaction];
            };

            // When filterFriendlyFactions is enabled, narrow ALIVE_PR_FACTIONLIST
            // to only factions commanded by OPCOM instances that are friendly to
            // the player's side. Uses each OPCOM's own sidesfriendly array so the
            // getFriend logic is consistent with how OPCOM computed it at init.
            // Only applies when no explicit pr_factionWhitelist has been set —
            // a non-empty whitelist already expresses deliberate mission designer intent.
            // Side mode only: Faction mode is the player's own faction, or the ticked ones.
            if (_filterFriendlyFactions && {(_logic getVariable ["pr_restrictionType", DEFAULT_RESTRICTION_TYPE]) == "SIDE"}) then {
                private _explicitWhitelist = _logic getVariable ["pr_factionWhitelist", ""];
                if (_explicitWhitelist isEqualTo "" || {_explicitWhitelist isEqualTo []}) then {
                    private _friendlyFactions = [];
                    if (isServer) then {
                        {
                            if (_x isEqualType []) then {
                                private _sidesFriendly = [_x, "sidesfriendly", []] call ALIVE_fnc_hashGet;
                                if (_sideText in _sidesFriendly) then {
                                    private _opcomFactions = [_x, "factions", []] call ALIVE_fnc_hashGet;
                                    {
                                        if ((_x isEqualType "") && {!(_x isEqualTo "")} && {!(_x in _friendlyFactions)}) then {
                                            _friendlyFactions pushBack _x;
                                        };
                                    } forEach _opcomFactions;
                                };
                            };
                        } forEach (missionNamespace getVariable ["OPCOM_instances", []]);
                    } else {
                        // Not the server: the commanders live there, so read what it publishes. A
                        // slow persistent load can start the server's side well after this.
                        private _t0 = time;
                        waitUntil { sleep 1; !isNil "ALIVE_PR_opcomFriendlyFactions" || {time - _t0 > 300} };
                        private _bySide = missionNamespace getVariable ["ALIVE_PR_opcomFriendlyFactions", []];
                        private _i = _bySide findIf {(_x select 0) == _sideText};
                        if (_i > -1) then { _friendlyFactions = +((_bySide select _i) select 1) };
                    };

                    if (count _friendlyFactions > 0) then {
                        ALIVE_PR_FACTIONLIST = _friendlyFactions;
                        if (missionNamespace getVariable ["ALiVE_sup_player_resupply_debug", false]) then {["SUP_PR filterFriendlyFactions - ALIVE_PR_FACTIONLIST filtered to OPCOM friendly factions: %1", ALIVE_PR_FACTIONLIST] call ALiVE_fnc_dump;};
                    } else {
                        if (missionNamespace getVariable ["ALiVE_sup_player_resupply_debug", false]) then {["SUP_PR filterFriendlyFactions - no OPCOM friendly factions found yet, keeping existing ALIVE_PR_FACTIONLIST: %1", ALIVE_PR_FACTIONLIST] call ALiVE_fnc_dump;};
                    };
                };
            };

            [_logic,"faction",_playerFaction] call MAINCLASS;

            // get the restriction type

            private ["_restrictionType","_restrictionTypeAirDrop","_restrictionTypeHeliInsert","_restrictionTypeConvoy"];

            _restrictionTypeAirDrop = _logic getVariable ["pr_restrictionDeliveryAirDrop",true];
            _restrictionTypeHeliInsert = _logic getVariable ["pr_restrictionDeliveryInsert",true];
            _restrictionTypeConvoy = _logic getVariable ["pr_restrictionDeliveryConvoy",true];

            if (typeName _restrictionTypeAirDrop == "STRING") then {
                    if(_restrictionTypeAirDrop == "true") then {_restrictionTypeAirDrop = true;} else {_restrictionTypeAirDrop = false;};
                    _logic setVariable ["pr_restrictionDeliveryAirDrop", _restrictionTypeAirDrop];
            };

            if (typeName _restrictionTypeHeliInsert == "STRING") then {
                    if(_restrictionTypeHeliInsert == "true") then {_restrictionTypeHeliInsert = true;} else {_restrictionTypeHeliInsert = false;};
                    _logic setVariable ["pr_restrictionDeliveryInsert", _restrictionTypeHeliInsert];
            };

            if (typeName _restrictionTypeConvoy == "STRING") then {
                    if(_restrictionTypeConvoy == "true") then {_restrictionTypeConvoy = true;} else {_restrictionTypeConvoy = false;};
                    _logic setVariable ["pr_restrictionDeliveryConvoy", _restrictionTypeConvoy];
            };

            _restrictionType = _logic getVariable ["pr_restrictionType", DEFAULT_RESTRICTION_TYPE];

            // set the counts

            private ["_countAir","_countInsert","_countConvoy","_heliLiftCapacity","_heliLiftClasses"];

            // Works out maximum helicopter load (anywhere from 2000 to 12000 kg)
            _heliLiftCapacity = 2000;
            _heliLiftClasses = [ALIVE_factionDefaultAirTransport,_playerFaction, [ALIVE_sideDefaultAirTransport,_sideText] call ALIVE_fnc_hashGet] call ALIVE_fnc_hashGet;
            if (([ALIVE_factionDefaultAirTransport, _playerFaction, []] call ALIVE_fnc_hashGet) isEqualTo []) then { ["Player Resupply", _playerFaction, "air transport", _sideText] call ALiVE_fnc_reportVanillaFallback };

            if (count _heliLiftClasses > 0) then {
                {
                    private ["_capacity","_slingloadmax","_maxLoad"];
                    _slingloadmax = [(configFile >> "CfgVehicles" >> _x >> "slingLoadMaxCargoMass")] call ALiVE_fnc_getConfigValue;
                    if (!isNil "_slingloadmax") then {
                        _maxLoad = [(configFile >> "CfgVehicles" >> _x >> "maximumLoad")] call ALiVE_fnc_getConfigValue;
                        if (_slingloadmax > _maxLoad) then {_capacity = _slingloadmax;} else {_capacity = _maxLoad;};
                        if (_capacity > _heliLiftCapacity) then {_heliLiftCapacity = _capacity;};
                    };
                } foreach _heliLiftClasses;
            };

             // Weight, Groups, Vehicles, Individuals, Size
            _countInsert =  [_heliLiftCapacity,2,2,8,80];
            _countAir =     [18000,5,5,8,100]; // Parachute can drop ~18,000kg
            _countConvoy =  [10000,5,5,8,200]; // HEMTT can carry 10 tons = ~10,000kg

            [_logic,"countsAir",_countAir] call MAINCLASS;
            [_logic,"countsInsert",_countInsert] call MAINCLASS;
            [_logic,"countsConvoy",_countConvoy] call MAINCLASS;


            // set the delivery type list options

            private ["_deliveryListOptions","_deliveryListValues"];

            _deliveryListOptions = [];
            _deliveryListValues = [];

            // PR_AIRDROP is a genuinely distinct delivery: the transport paradrops
            // infantry mid-air and parachutes cargo, reaching destinations with no safe
            // landing zone, whereas PR_HELI_INSERT lands to unload. Both currently draw
            // from the same rotary-wing transport pool (ALIVE_factionDefaultAirTransport /
            // ALIVE_sideDefaultAirTransport), so they share an aircraft; a dedicated
            // fixed-wing C-130-style para-transport is a separate piece of work. The
            // delivery FSM (airdropStart / Fly / Return / ReturnWait in fnc_ML.sqf) is
            // reached only via this player option. (#944)
            if(_restrictionTypeAirDrop) then {
                _deliveryListOptions pushback ("Airdrop  -  Parachuted in; no landing zone needed");
                _deliveryListValues pushback "PR_AIRDROP";
            };

            if(_restrictionTypeHeliInsert) then {
                _deliveryListOptions pushback ("Helicopter  -  Lands to unload (rotary wing or VTOL)");
                _deliveryListValues pushback "PR_HELI_INSERT";
            };

            if(_restrictionTypeConvoy) then {
                _deliveryListOptions pushback ("Convoy  -  Ground vehicles deliver assets by road");
                _deliveryListValues pushback "PR_STANDARD";
            };

            // Collect at a Hub (#1091): offered whenever a Logistics Hub module is synced to this one. A hub
            // that's out of reach, or whose rules keep the player out, is turned down when they send.
            if ((synchronizedObjects _logic) findIf { typeOf _x == "ALiVE_sup_logistics_hub" } > -1) then {
                _deliveryListOptions pushback (localize "STR_ALIVE_HUB_OPTION");
                _deliveryListValues pushback "PR_COLLECT";
            };

            if(count _deliveryListOptions == 0) then {
                ["There are no delivery methods allowed, enable one or more delivery methods on the Player Combat Logistics module!"] call ALIVE_fnc_dumpR;
                _deliveryListOptions pushback ("Convoy  -  Ground vehicles deliver assets by road");
                _deliveryListValues pushback "PR_STANDARD";
            };

            [_logic,"deliveryListOptions",_deliveryListOptions] call MAINCLASS;

            // set the delivery list values
            [_logic,"deliveryListValues",_deliveryListValues] call MAINCLASS;


            // set the supply list options

            private ["_supplyListOptions","_supplyListValues","_selectedSupplyListOptions","_selectedSupplyListValues"];

            _supplyListOptions = ["Vehicles","Defence Stores","Combat Supplies"];
            _supplyListValues = ["Vehicles","Defence","Combat"];

            _selectedSupplyListOptions = [_logic,"selectedSupplyListOptions"] call MAINCLASS;
            _selectedSupplyListOptions pushback _supplyListOptions;
            [_logic,"selectedSupplyListOptions",_selectedSupplyListOptions] call MAINCLASS;

            // set the supply list values
            _selectedSupplyListValues = [_logic,"selectedSupplyListValues"] call MAINCLASS;
            _selectedSupplyListValues pushback _supplyListOptions;
            [_logic,"selectedSupplyListValues",_selectedSupplyListValues] call MAINCLASS;


            // set the reinforcement list options

            private ["_reinforceListOptions","_selectedReinforceListOptions","_selectedReinforceListValues"];

            _reinforceListOptions = ["Individuals","Groups"];

            _selectedReinforceListOptions = [_logic,"selectedReinforceListOptions"] call MAINCLASS;
            _selectedReinforceListOptions pushback _reinforceListOptions;
            [_logic,"selectedReinforceListOptions",_selectedReinforceListOptions] call MAINCLASS;

            // set the reinforcement list values
            _selectedReinforceListValues = [_logic,"selectedReinforceListValues"] call MAINCLASS;
            _selectedReinforceListValues pushback _reinforceListOptions;
            [_logic,"selectedReinforceListValues",_selectedReinforceListValues] call MAINCLASS;



            // set the payload combo options

            private ["_payloadComboOptions","_payloadComboValues"];

            _payloadComboOptions = ["Join Player Group","Static Defence","Reinforce"];
            _payloadComboValues = ["Join","Static","Reinforce"];

            [_logic,"payloadComboOptions",_payloadComboOptions] call MAINCLASS;

            // set the payload combo values
            [_logic,"payloadComboValues",_payloadComboValues] call MAINCLASS;


            private ["_file"];

            // load static data
            call ALiVE_fnc_staticDataHandler;

            // The catalogue: vehicles, crates and soldiers by category, groups by faction and category,
            // with the Only These, Never and Also lists applied
            ([_logic, "buildCatalogue", [_sideText]] call MAINCLASS) params ["_sortedVehicles", "_sortedGroups"];
            // what this player's tablet ended up offering, for the mission maker (one line in this machine's RPT)
            private _nVeh = 0; { _nVeh = _nVeh + count _x } forEach (_sortedVehicles select 2);
            private _nGrp = 0; { { _nGrp = _nGrp + count (_x select 1) } forEach (_x select 2) } forEach (_sortedGroups select 2);
            // RPT only; it reaches the player's chat only with the module's debug on
            // the faction count is of the factions whose groups it offers, so it says so: "0 factions" read as no factions at all (#1201)
            ["ALiVE Lists: the resupply tablet offers %1 vehicles, crates and soldiers and %2 groups (from %4 %6) to side %3%5", _nVeh, _nGrp, _sideText, count (_sortedGroups select 1),
                ["", ". It offers nothing: check the List, the Factions and the Restriction Type"] select (_nVeh == 0 && {_nGrp == 0}),
                ["factions", "faction"] select (count (_sortedGroups select 1) == 1)]
                call ([ALiVE_fnc_dump, ALiVE_fnc_dumpR] select (missionNamespace getVariable ["ALiVE_sup_player_resupply_debug", false]));

            [_logic,"sortedVehicles",_sortedVehicles] call MAINCLASS;

            // Pre-compute vehicle display names and weights into a cache hash.
            // Done in a spawn so the 22,000+ config reads do not block the
            // scheduler or prevent the tablet from opening.
            // ALIVE_PR_vehicleCacheReady is false until the spawn completes.
            // The Supply List UI checks this flag and shows a loading message
            // if the cache is not yet ready.
            ALIVE_PR_vehicleCacheReady = false;
            if (isNil "ALIVE_PR_vehicleCache") then {
                ALIVE_PR_vehicleCache = [] call ALiVE_fnc_hashCreate;
            };

            [_sortedVehicles] spawn {
                private _sortedVehicles = _this select 0;

                private _typeWeightFallbacks = [
                    ["Truck_F",    1000],
                    ["Car",         540],
                    ["Tank",       6500],
                    ["Air",         327],
                    ["Ship",        750],
                    ["Reammobox_F", 200],
                    ["Static",      400],
                    ["ThingX",        7],
                    ["Man",         200],
                    ["StaticWeapon", 60]
                ];

                private _categoryKeys  = _sortedVehicles select 1;
                private _totalCategories = count _categoryKeys;
                private _processed = 0;
                ALIVE_PR_vehicleCachePercent = 0;

                {
                    private _category = _x;
                    private _classes = [_sortedVehicles, _category] call ALIVE_fnc_hashGet;
                    if (!isNil "_classes" && {_classes isEqualType []}) then {
                        {
                            private _class = _x;
                            if !(_class in (ALIVE_PR_vehicleCache select 1)) then {
                                private _displayName = getText (configFile >> "CfgVehicles" >> _class >> "displayName");
                                if (_displayName isEqualTo "") then { _displayName = _class; };
                                private _mass = getNumber (configFile >> "CfgVehicles" >> _class >> "mass");
                                if (_mass == 0) then {
                                    { if (_class isKindOf (_x select 0)) exitWith { _mass = _x select 1; }; } forEach _typeWeightFallbacks;
                                };
                                [ALIVE_PR_vehicleCache, _class, [_displayName, _mass]] call ALIVE_fnc_hashSet;
                            };
                        } forEach _classes;
                    };
                    _processed = _processed + 1;
                    ALIVE_PR_vehicleCachePercent = floor ((_processed / _totalCategories) * 100);
                } forEach _categoryKeys;

                ALIVE_PR_vehicleCacheReady = true;
                // the top level was drawn before items could be checked: drawn again now without the choices that hold nothing
                if ((isNil "ALIVE_PR_pendingSupplyCategory" || {ALIVE_PR_pendingSupplyCategory == ""}) && {!isNil "ALIVE_SUP_PLAYER_RESUPPLY"} && {([ALIVE_SUP_PLAYER_RESUPPLY, "selectedSupplyListDepth"] call MAINCLASS) == 0}) then {
                    [] spawn {
                        disableSerialization;
                        private _supplyList = PR_getControl(PRTablet_CTRL_MainDisplay, PRTablet_CTRL_SupplyList);
                        if (isNull _supplyList) exitWith {};
                        private _topChoices = [ALIVE_SUP_PLAYER_RESUPPLY, "supplyTop"] call MAINCLASS;
                        private _o = [ALIVE_SUP_PLAYER_RESUPPLY, "selectedSupplyListOptions"] call MAINCLASS;
                        private _v = [ALIVE_SUP_PLAYER_RESUPPLY, "selectedSupplyListValues"] call MAINCLASS;
                        _o set [0, _topChoices];
                        _v set [0, +_topChoices];
                        [ALIVE_SUP_PLAYER_RESUPPLY, "selectedSupplyListOptions", _o] call MAINCLASS;
                        [ALIVE_SUP_PLAYER_RESUPPLY, "selectedSupplyListValues", _v] call MAINCLASS;
                        lbClear _supplyList;
                        { _supplyList lbAdd format ["%1", _x] } forEach _topChoices;
                        // the rows' pictures, and the search box, which waits for the cache
                        [ALIVE_SUP_PLAYER_RESUPPLY, "decorateLists", ["CACHE_READY", []]] call MAINCLASS;
                    };
                };
                if (missionNamespace getVariable ["ALiVE_sup_player_resupply_debug", false]) then {["SUP_PR - vehicle cache built: %1 entries", count (ALIVE_PR_vehicleCache select 1)] call ALiVE_fnc_dump;};

                // If the user selected a category while the cache was still building,
                // trigger the UI refresh on a new spawn so disableSerialization works
                // correctly for listbox control access.
                if (!isNil "ALIVE_PR_pendingSupplyCategory" && {ALIVE_PR_pendingSupplyCategory != ""}) then {
                    [] spawn {
                        disableSerialization;
                        private _pendingCategory = ALIVE_PR_pendingSupplyCategory;
                        ALIVE_PR_pendingSupplyCategory = "";

                        private _supplyList = PR_getControl(PRTablet_CTRL_MainDisplay, PRTablet_CTRL_SupplyList);
                        if (isNull _supplyList) exitWith {
                            if (missionNamespace getVariable ["ALiVE_sup_player_resupply_debug", false]) then {["SUP_PR - cache refresh: supply list control not found, tablet may be closed"] call ALiVE_fnc_dump;};
                        };

                        private _sortedVehicles = [ALIVE_SUP_PLAYER_RESUPPLY, "sortedVehicles"] call MAINCLASS;
                        private _deliveryType   = [ALIVE_SUP_PLAYER_RESUPPLY, "selectedDeliveryListValue"] call MAINCLASS;
                        private _vehicleClasses = [_sortedVehicles, _pendingCategory] call ALIVE_fnc_hashGet;
                        if (!isNil "_vehicleClasses" && {_vehicleClasses isEqualType []}) then { _vehicleClasses = [ALIVE_SUP_PLAYER_RESUPPLY, "boatsOnly", [_pendingCategory, _vehicleClasses]] call MAINCLASS };
                        private _counts = switch (_deliveryType) do {
                            case "PR_AIRDROP":     { [ALIVE_SUP_PLAYER_RESUPPLY, "countsAir"]    call MAINCLASS };
                            case "PR_HELI_INSERT": { [ALIVE_SUP_PLAYER_RESUPPLY, "countsInsert"] call MAINCLASS };
                            default                { [ALIVE_SUP_PLAYER_RESUPPLY, "countsConvoy"] call MAINCLASS };
                        };
                        private _maxWeight = _counts select 0;
                        private _options = ["<< Back"];
                        private _values  = ["<< Back"];
                        if (!isNil "_vehicleClasses" && {_vehicleClasses isEqualType []}) then {
                            {
                                private _cached      = [ALIVE_PR_vehicleCache, _x, ["", 0]] call ALIVE_fnc_hashGet;
                                private _displayName = _cached select 0;
                                private _cachedMass  = _cached select 1;
                                if (_deliveryType == "PR_HELI_INSERT" || _deliveryType == "PR_AIRDROP") then {
                                    private _slingable = count ([(configFile >> "CfgVehicles" >> _x >> "slingLoadCargoMemoryPoints")] call ALiVE_fnc_getConfigValue) > 0;
                                    if (!_slingable && _deliveryType == "PR_HELI_INSERT" && (_pendingCategory == "Car" || _pendingCategory == "Ship")) then {
                                    } else {
                                        if (_cachedMass < _maxWeight) then { _options pushBack _displayName; _values pushBack _x; };
                                    };
                                } else {
                                    if (_deliveryType in ["PR_STANDARD", "PR_COLLECT"]) then { _options pushBack _displayName; _values pushBack _x; };
                                };
                            } forEach _vehicleClasses;
                        };
                        private _supplyListOptions = [ALIVE_SUP_PLAYER_RESUPPLY, "selectedSupplyListOptions"] call MAINCLASS;
                        private _supplyListValues  = [ALIVE_SUP_PLAYER_RESUPPLY, "selectedSupplyListValues"]  call MAINCLASS;
                        _supplyListOptions set [2, _options];
                        _supplyListValues  set [2, _values];
                        [ALIVE_SUP_PLAYER_RESUPPLY, "selectedSupplyListDepth",   2]                  call MAINCLASS;
                        [ALIVE_SUP_PLAYER_RESUPPLY, "selectedSupplyListOptions", _supplyListOptions] call MAINCLASS;
                        [ALIVE_SUP_PLAYER_RESUPPLY, "selectedSupplyListValues",  _supplyListValues]  call MAINCLASS;
                        lbClear _supplyList;
                        { _supplyList lbAdd format["%1", _x]; } forEach _options;
                        [ALIVE_SUP_PLAYER_RESUPPLY, "decorateLists", ["CACHE_READY", []]] call MAINCLASS;
                        if (missionNamespace getVariable ["ALiVE_sup_player_resupply_debug", false]) then {["SUP_PR - cache refresh complete for category '%1' (%2 items)", _pendingCategory, count _options - 1] call ALiVE_fnc_dump;};
                    };
                };
            };


            [_logic,"sortedGroups",_sortedGroups] call MAINCLASS;

            _audio = [_logic,"pr_audio"] call MAINCLASS;

            // Create HQ Audio source
            if (_audio) then {
                private _hqClass = "HQ";
                private _identity = "EPC_B_BHQ";
                switch (_playerSide) do {
                    case EAST: {
                        _hqClass = "OPF";
                        _identity = "Male01PER";
                    };
                    case RESISTANCE: {
                        _hqClass = "IND";
                        _identity = "Male01GRE";
                    };
                    default {
                        _identity = "EPC_B_BHQ";
                        _hqClass = "HQ";
                    };
                };
                private _HQ = getText(configFile >> "CfgHQIdentities" >> _hqClass >> "name");
                ALIVE_PR_HQ = (createGroup _playerSide) createUnit ["Logic", [10,10,1000], [], 0, "NONE"];
                ALIVE_PR_HQ setGroupId [_HQ];
                ALIVE_PR_HQ setIdentity _identity;
                // The HQ speaks the player's own language: another voice that shares the language of the
                // player's. The side's voice above is only the fallback, and on its own it gave an OPFOR
                // player a Farsi HQ whatever their faction speaks, Russian included.
                // The language comes from the player's own unit class first, which is the faction's language
                // and always there (AshTray on Discord, 18 Oct: still Farsi for an East faction); when the player's own
                // voice gave no language, the side's voice was left.
                private _myVoice = speaker player;
                private _langs = (getArray (configFile >> "CfgVehicles" >> typeOf player >> "identityTypes")) select { (_x find "Language") == 0 };
                if (_langs isEqualTo []) then {
                    _langs = (getArray (configFile >> "CfgVoice" >> _myVoice >> "identityTypes")) select { (_x find "Language") == 0 };
                };
                // Left alone when the side's HQ voice already speaks it, so a NATO player keeps the HQ voice.
                private _hqLangs = getArray (configFile >> "CfgVoice" >> (speaker ALIVE_PR_HQ) >> "identityTypes");
                if (count _langs > 0 && {(_langs findIf { _x in _hqLangs }) < 0}) then {
                    private _pool = ("getNumber (_x >> 'scope') == 2" configClasses (configFile >> "CfgVoice")) select {
                        private _ids = getArray (_x >> "identityTypes");
                        (_ids findIf { _x in _langs }) > -1
                    };
                    _pool = (_pool apply { configName _x }) - [_myVoice];
                    if (count _pool > 0) then { ALIVE_PR_HQ setSpeaker (selectRandom _pool) };
                };
                ALIVE_PR_HQ kbAddtopic["ALIVE_PR_protocol", "a3\modules_f\supports\kb\protocol.bikb"];

            };

            // Initialise interaction key if undefined
            if (isNil "SELF_INTERACTION_KEY") then {SELF_INTERACTION_KEY = [221,[false,false,false]];};

            TRACE_2("Menu pre-req",SELF_INTERACTION_KEY,ALIVE_fnc_logisticsMenuDef);

            // Initialise main menu
            [
                    "player",
                    [] call ALiVE_fnc_menuKeys,
                    -9500,
                    [
                            "call ALIVE_fnc_PRMenuDef",
                            ["main", "alive_flexiMenu_rscPopup"]
                    ]
            ] call CBA_fnc_flexiMenu_Add;

        };
    };
    case "start": {

        // set module as startup complete
        _logic setVariable ["startupComplete", true];

        if(isServer) then {

            waituntil {!(isnil "ALIVE_profileSystemInit")};

            // start listening for logcom events
            [_logic,"listen"] call MAINCLASS;

            // Player resupply delivers via LOGCOM (the Military Logistics
            // module) and has no delivery pipeline of its own: a request raised
            // with no mil_logistics module placed is never answered. Warn the
            // mission maker - but ONLY when no LOGCOM is actually placed. A
            // module that IS placed registers during its own startup, which is
            // blocking and can take minutes on heavy missions (it waits on its
            // synced commander's objective analysis before registering); a fixed
            // timeout used to fire this warning before that finished, a false
            // alarm. Discriminate on the count of PLACED modules, not a timer.
            [] spawn {
                private _placedLogcom = count (allMissionObjects "ALiVE_mil_logistics");

                if (_placedLogcom == 0) then {
                    // none placed - genuine misconfiguration, no race possible
                    ["ALiVE Player Combat Logistics: no Military Logistics (LOGCOM) module placed - player resupply requests cannot be fulfilled. Place a Military Logistics module synced to an AI Commander for the players' side."] call ALIVE_fnc_dumpR;
                } else {
                    // module(s) placed - wait for them to register through their
                    // (sometimes slow) startup. Stay silent while waiting; only
                    // a genuine hang (nothing registered after a generous cap)
                    // warrants a diagnostic, and it points at startup, not a
                    // missing module
                    private _registered = false;
                    private _tries = 0;
                    waitUntil {
                        uiSleep 5;
                        _tries = _tries + 1;
                        if (!isNil "ALIVE_MLGlobalRegistry") then {
                            private _mods = [ALIVE_MLGlobalRegistry, "getModules"] call ALIVE_fnc_MLGlobalRegistry;
                            _registered = !isNil "_mods" && {count (_mods select 1) > 0};
                        };
                        _registered || (_tries >= 120)  // 10 min safety cap
                    };
                    if (!_registered) then {
                        ["ALiVE Player Combat Logistics: %1 Military Logistics module(s) placed but none registered after several minutes - a module may be stuck in startup (check that each is synced to an AI Commander).", _placedLogcom] call ALIVE_fnc_dumpR;
                    };
                };
            };

        };

    };
    case "listen": {
        private["_listenerID"];

        _listenerID = [ALIVE_eventLog, "addListener",[_logic, ["LOGCOM_RESPONSE","LOGCOM_STATUS_RESPONSE"]]] call ALIVE_fnc_eventLog;
        _logic setVariable ["listenerID", _listenerID];
    };
    case "handleEvent": {

        private["_event","_eventData"];

        if(typeName _args == "ARRAY") then {

            _event = _args;

            // a response event from LOGCOM has been received.
            // if the we are a dedicated server,
            // dispatch the event to the player who requested it
            if((isServer && isMultiplayer) || isDedicated) then {

                private ["_eventData","_playerID","_player"];

                _eventData = [_event, "data"] call ALIVE_fnc_hashGet;

                _playerID = _eventData select 1;

                _player = objNull;
                {
                    if (getPlayerUID _x == _playerID) exitWith {
                        _player = _x;
                    };
                } forEach playableUnits;

                if !(isNull _player) then {
                    [_event,"ALIVE_fnc_PRTabletEventToClient",_player,false,false] spawn BIS_fnc_MP;
                };

            }else{

                // the player is the server

                [_logic, "handleLOGCOMResponse", _event] call MAINCLASS;

            };

        };
    };
    case "handleLOGCOMResponse": {

        // event handler for LOGOM_RESPONSE
        // events

        private["_event","_eventData","_message","_requestID","_side","_sideObject","_selectedDeliveryValue",
        "_radioMessage","_radioBroadcast","_markers","_audio"];

        if(typeName _args == "ARRAY") then {

            _event = _args;
            _eventData = [_event, "data"] call ALIVE_fnc_hashGet;
            _message = [_event, "message"] call ALIVE_fnc_hashGet;

            _requestID = _eventData select 0;

            _side = [_logic,"side"] call MAINCLASS;
            _sideObject = [_side] call ALIVE_fnc_sideTextToObject;
            _selectedDeliveryValue = [_logic,"selectedDeliveryListValue"] call MAINCLASS;

            _audio = [_logic,"pr_audio"] call MAINCLASS;

            private _HQ = switch (_sideObject) do {
                case WEST: {
                    "BLU"
                };
                case EAST: {
                    "OPF"
                };
                case RESISTANCE: {
                    "IND"
                };
                default {
                    "HQ"
                };
            };

            _radioMessage = "";

            if (_audio) then {
                player kbAddtopic["ALIVE_PR_protocol", "a3\modules_f\supports\kb\protocol.bikb"];
            };

            switch(_message) do {
                case "ACKNOWLEDGED":{

                    // LOGCOM has received and accepted the request
                    if (_audio) then {

                        ALIVE_PR_HQ kbTell [player, "ALIVE_PR_protocol", "Drop_Acknowledged", "GROUP"];
                        // spoken only, so the Radio Log page gets the words
                        ["HQ", "Request acknowledged, stand by"] call ALIVE_fnc_radioLog;

                    } else {

                        _radioMessage = "Request acknowledged, stand by";

                        _radioBroadcast = [player,_radioMessage,"side",_sideObject,false,true,false,true,_HQ];

                        [_radioBroadcast,"ALIVE_fnc_radioBroadcast",true,false] spawn BIS_fnc_MP;
                    };


                };
                case "REQUEST_INSERTION":{

                    // LOGCOM has selected insertion point for request

                    switch(_selectedDeliveryValue) do {
                        case "PR_AIRDROP": {
                            _radioMessage = "Cargo lift in flight to requested destination";
                        };
                        case "PR_HELI_INSERT": {
                            _radioMessage = "Rotary wing units have been loaded with requested payload";
                        };
                        case "PR_STANDARD": {
                            _radioMessage = "Convoy units have been loaded with requested payload";
                        };
                    };

                    _radioBroadcast = [player,_radioMessage,"side",_sideObject,false,true,false,true,_HQ];

                    [_radioBroadcast,"ALIVE_fnc_radioBroadcast",true,false] spawn BIS_fnc_MP;


                };
                case "REQUEST_ENROUTE":{

                    // LOGCOM request has arrived at destination point

                    switch(_selectedDeliveryValue) do {
                        case "PR_HELI_INSERT": {
                            _radioMessage = "Rotary wing units are on way to destination";
                        };
                        case "PR_STANDARD": {
                            _radioMessage = "Convoy units are on way to destination";
                        };
                    };

                    _radioBroadcast = [player,_radioMessage,"side",_sideObject,false,true,false,true,_HQ];

                    [_radioBroadcast,"ALIVE_fnc_radioBroadcast",true,false] spawn BIS_fnc_MP;


                };
                case "REQUEST_ARRIVED":{

                    // LOGCOM request has arrived at destination point

                    switch(_selectedDeliveryValue) do {
                        case "PR_HELI_INSERT": {
                            _radioMessage = "Rotary wing units have arrived at the destination. Commencing unloading";
                        };
                        case "PR_STANDARD": {
                            _radioMessage = "Convoy units have arrived at the destination. Commencing unloading";
                        };
                    };

                    _radioBroadcast = [player,_radioMessage,"side",_sideObject,false,true,false,true,_HQ];

                    [_radioBroadcast,"ALIVE_fnc_radioBroadcast",true,false] spawn BIS_fnc_MP;


                };
                case "REQUEST_NOT_LANDED";   // delivered, but for ordered helicopters that couldn't land and went back (#1397)
                case "REQUEST_DELIVERED":{

                    // LOGCOM has delivered the request

                    private ["_position","_isWaiting","_marker","_markers","_markerLabel"];

                    // Once per request. A second delivery answer for the same request (logistics can send one as the
                    // transport turns for home and another when it is back) made new markers under the same names,
                    // which failed, and the 30 s clean-up was a workaround for that.
                    if ((_logic getVariable ["PR_deliveredRequest", -1]) isEqualTo _requestID) exitWith {};
                    _logic setVariable ["PR_deliveredRequest", _requestID];

                    // param (not select) so a short payload can't throw -- airdrop deliveries
                    // historically sent a 2-element payload and crashed this handler. (#944)
                    _position = _eventData param [2, []];
                    _isWaiting = _eventData param [3, false];
                    _markerLabel = "";

                    // [how many couldn't land, whether they were all that was asked for]: then there's no destination to mark
                    private _turnedBack = if (_message == "REQUEST_NOT_LANDED") then { _eventData param [5, 1] } else { 0 };
                    private _nothingCame = _turnedBack > 0 && {_eventData param [6, true]};
                    if (_nothingCame) then { _position = [] };

                    if (_audio && {_turnedBack == 0}) then {

                        ALIVE_PR_HQ kbTell [player, "ALIVE_PR_protocol", "Drop_Accomplished", "GROUP"];

                    };

                    switch(_selectedDeliveryValue) do {
                        case "PR_AIRDROP": {
                            _radioMessage = "Airdrop request completed";
                            _markerLabel = "Airdrop destination";
                        };
                        case "PR_HELI_INSERT": {
                            _radioMessage = "Rotary wing insertion request completed";
                            _markerLabel = "Heli Insert destination";
                        };
                        case "PR_STANDARD": {
                            _radioMessage = "Convoy request completed";
                            _markerLabel = "Convoy destination";
                        };
                        case "PR_COLLECT": {
                            _radioMessage = localize "STR_ALIVE_HUB_COLLECTED";
                            _markerLabel = "Hub";
                        };
                    };

                    if (_turnedBack > 0) then {
                        _radioMessage = if (_nothingCame) then { localize "STR_ALIVE_PR_HELI_NOT_LANDED" } else { format [localize "STR_ALIVE_PR_HELI_SOME_NOT_LANDED", _turnedBack] };
                    };

                    // an aircraft that stands away from the hub: how far, which way and its grid (#1396)
                    if (_message == "REQUEST_DELIVERED") then {
                        {
                            _x params ["_at", "_class", "_far", "_bearing"];
                            _radioMessage = _radioMessage + ". " + format [localize "STR_ALIVE_HUB_AIR_WHERE", getText (configFile >> "CfgVehicles" >> _class >> "displayName"), _far, [_bearing, 3] call CBA_fnc_formatNumber, mapGridPosition _at];
                        } forEach (_eventData param [8, []]);
                    };

                    if(_isWaiting && {_turnedBack == 0}) then {
                        _radioMessage = format["%1, Payload transport vehicle is RTB.",_radioMessage];
                    };

                    // ordered helicopters can come down a long way off, as in woods: the grids of those outside the circle
                    private _helisAt = _eventData param [7, []];
                    if (count _position > 0) then {
                        private _grids = [];
                        { if ((_x distance2D _position) > 150) then { _grids pushBackUnique mapGridPosition _x } } forEach _helisAt;
                        if (_grids isNotEqualTo []) then { _radioMessage = _radioMessage + " " + format [localize "STR_ALIVE_PR_HELI_LANDED_AT", _grids joinString ", "] };
                    };

                    _radioBroadcast = [player,_radioMessage,"side",_sideObject,false,true,false,true,_HQ];

                    [_radioBroadcast,"ALIVE_fnc_radioBroadcast",true,false] spawn BIS_fnc_MP;


                    // A request's own pin goes when it is sent (resetRequest), so one here is for the player's next request and
                    // stays. It was taken away, with the items chosen for it, when the last delivery was reported

                    // display destination markers

                    if(count _position > 0) then {

                        { deleteMarkerLocal _x } forEach ["PR_DESTINATION_M1", "PR_DESTINATION_M2"] + (allMapMarkers select { (_x find "PR_CRATE_") == 0 });
                        _markers = [];

                        _marker = createMarkerLocal ["PR_DESTINATION_M1", _position];
                        _marker setMarkerShapeLocal "Icon";
                        _marker setMarkerSizeLocal [0.75, 0.75];
                        ["pin", [_marker, "mil_dot_noShadow", "supplyRequest", "ColorYellow"]] call ALiVE_fnc_mapPins;
                        _marker setMarkerTextLocal _markerLabel;
                        _markers pushback _marker;

                        _marker = createMarkerLocal ["PR_DESTINATION_M2", _position];
                        _marker setMarkerShapeLocal "Ellipse";
                        _marker setMarkerSizeLocal [150, 150];
                        _marker setMarkerColorLocal "ColorYellow";
                        _marker setMarkerAlphaLocal 0.5;
                        _markers pushback _marker;

                        // boats collected at a hub are out on the water, up to 300 m from it: each is marked
                        {
                            _marker = createMarkerLocal [format ["PR_CRATE_BOAT%1", _forEachIndex], _x];
                            _marker setMarkerShapeLocal "Icon";
                            _marker setMarkerTypeLocal "mil_box";
                            _marker setMarkerColorLocal "ColorYellow";
                            _marker setMarkerSizeLocal [0.6, 0.6];
                            _marker setMarkerTextLocal localize "STR_ALIVE_PR_KIND_BOAT";
                            _markers pushback _marker;
                        } forEach (_eventData param [4, []]);
                        // and aircraft stand where there was room for them (#1396)
                        {
                            _marker = createMarkerLocal [format ["PR_CRATE_AIR%1", _forEachIndex], _x select 0];
                            _marker setMarkerShapeLocal "Icon";
                            _marker setMarkerTypeLocal "mil_box";
                            _marker setMarkerColorLocal "ColorYellow";
                            _marker setMarkerSizeLocal [0.6, 0.6];
                            _marker setMarkerTextLocal localize "STR_ALIVE_PR_KIND_AIR";
                            _markers pushback _marker;
                        } forEach (_eventData param [8, []]);
                        // and each ordered helicopter where it came down (#1397)
                        {
                            _marker = createMarkerLocal [format ["PR_CRATE_HELI%1", _forEachIndex], _x];
                            _marker setMarkerShapeLocal "Icon";
                            _marker setMarkerTypeLocal "mil_box";
                            _marker setMarkerColorLocal "ColorYellow";
                            _marker setMarkerSizeLocal [0.6, 0.6];
                            _marker setMarkerTextLocal localize "STR_ALIVE_PR_HELI_MARKER";
                            _markers pushback _marker;
                        } forEach _helisAt;

                        [_logic,"destinationMarker",_markers] call MAINCLASS;

                    };

                    // set the tablet state to reset, unless the next request is being put together
                    if (([_logic,"marker"] call MAINCLASS) isEqualTo [] && {([_logic,"payloadListValues"] call MAINCLASS) isEqualTo []}) then {
                        [_logic,"state","RESET"] call MAINCLASS;
                    };

                    // The destination stays marked for 10 minutes (it went after 30 s, and a tester was still looking
                    // for a dropped crate 15 minutes later), and each supply crate inside its circle is pinned where it
                    // is, followed if it is moved. Only this delivery's own timer takes the markers down.
                    if (count _position > 0) then {
                        private _token = diag_tickTime;
                        _logic setVariable ["PR_destinationToken", _token];
                        // crates that were already there when the request was sent are not this delivery's (#1091)
                        private _before = _logic getVariable ["PR_cratesBefore", createHashMap];
                        private _skip = _before getOrDefault [_requestID, []];
                        _before deleteAt _requestID;
                        [_logic, _position, _token, _skip] spawn {
                            params ["_logic", "_position", "_token", ["_skip", []]];
                            private _crates = [];
                            private _until = diag_tickTime + 600;
                            while { diag_tickTime < _until && {(_logic getVariable ["PR_destinationToken", -1]) isEqualTo _token} } do {
                                // a crate can still be coming down when the answer arrives, so new ones are looked for each pass
                                {
                                    if (!(_x in _crates) && {!(_x in _skip)}) then {
                                        private _m = createMarkerLocal [format ["PR_CRATE_%1", count _crates], getPos _x];
                                        if (_m != "") then {
                                            _m setMarkerShapeLocal "Icon";
                                            _m setMarkerTypeLocal "mil_box";
                                            _m setMarkerColorLocal "ColorYellow";
                                            _m setMarkerSizeLocal [0.6, 0.6];
                                            _m setMarkerTextLocal "Supplies";
                                            _crates pushBack _x;
                                        };
                                    };
                                } forEach ((_position nearObjects ["ReammoBox_F", 150]) + (_position nearObjects ["Slingload_base_F", 150]));
                                { if (!isNull _x) then { (format ["PR_CRATE_%1", _forEachIndex]) setMarkerPosLocal (getPos _x) } } forEach _crates;
                                sleep 10;
                            };
                            if ((_logic getVariable ["PR_destinationToken", -1]) isEqualTo _token) then {
                                { deleteMarkerLocal _x } forEach ([_logic,"destinationMarker"] call MAINCLASS);
                                { deleteMarkerLocal (format ["PR_CRATE_%1", _forEachIndex]) } forEach _crates;
                            };
                        };
                    };

                };
                case "REQUEST_LOST":{

                    // LOGCOM has lost the request enroute

                    switch(_selectedDeliveryValue) do {
                        case "PR_HELI_INSERT": {

                            if (_audio) then {

                                ALIVE_PR_HQ kbTell [player, "ALIVE_PR_protocol", "Drop_Destroyed", "GROUP"];

                            };

                            _radioMessage = "Rotary wing units have been destroyed enroute to destination";
                        };
                        case "PR_STANDARD": {
                            _radioMessage = "Convoy units have been destroyed enroute to destination";
                        };
                    };

                    _radioBroadcast = [player,_radioMessage,"side",_sideObject,false,true,false,true,_HQ];

                    [_radioBroadcast,"ALIVE_fnc_radioBroadcast",true,false] spawn BIS_fnc_MP;

                    // A request's own pin goes when it is sent (resetRequest), so one here is for the player's next request and
                    // stays. It was taken away, with the items chosen for it, when the last delivery was reported

                    // set the tablet state to reset, unless the next request is being put together
                    if (([_logic,"marker"] call MAINCLASS) isEqualTo [] && {([_logic,"payloadListValues"] call MAINCLASS) isEqualTo []}) then {
                        [_logic,"state","RESET"] call MAINCLASS;
                    };


                };
                case "DENIED_FORCEPOOL":{

                    // LOGCOM has denied the request due to insufficient forces

                    _radioMessage = "Your request for support has been denied. Insufficient resources available";

                    _radioBroadcast = [player,_radioMessage,"side",_sideObject,false,true,false,true,_HQ];

                    [_radioBroadcast,"ALIVE_fnc_radioBroadcast",true,false] spawn BIS_fnc_MP;

                    // clear request markers

                    _markers = [_logic,"marker"] call MAINCLASS;

                    if(count _markers > 0) then {
                        deleteMarkerLocal (_markers select 0);
                    };

                    [_logic,"marker",[]] call MAINCLASS;

                    // set the tablet state to reset

                    [_logic,"state","RESET"] call MAINCLASS;

                };
                case "DENIED_HUB_ROOM";
                case "DENIED_HUB_WATER";
                case "DENIED_HUB":{

                    // LOGCOM refused a Collect at a Hub: the server's own checks on the hub, the player and
                    // what was asked for (#1091)

                    _radioMessage = switch (_message) do {
                        case "DENIED_HUB_WATER": { format [localize "STR_ALIVE_HUB_NO_WATER", ["boatRange"] call ALIVE_fnc_hub] };
                        case "DENIED_HUB_ROOM": { format [localize "STR_ALIVE_HUB_NO_AIR_ROOM", ((_eventData param [9, []]) apply { getText (configFile >> "CfgVehicles" >> _x >> "displayName") }) joinString ", ", ["airRange"] call ALIVE_fnc_hub] };
                        default { localize "STR_ALIVE_HUB_REFUSED" };
                    };

                    _radioBroadcast = [player,_radioMessage,"side",_sideObject,false,true,false,true,_HQ];

                    [_radioBroadcast,"ALIVE_fnc_radioBroadcast",true,false] spawn BIS_fnc_MP;

                    _markers = [_logic,"marker"] call MAINCLASS;

                    if(count _markers > 0) then {
                        deleteMarkerLocal (_markers select 0);
                    };

                    [_logic,"marker",[]] call MAINCLASS;

                    [_logic,"state","RESET"] call MAINCLASS;

                };
                case "DENIED_NOT_IN_CATALOGUE":{

                    // LOGCOM refused it: something on it is on the tablet's Never list

                    _radioMessage = "Your request for support has been denied. Something on it is not in the tablet catalogue";

                    _radioBroadcast = [player,_radioMessage,"side",_sideObject,false,true,false,true,_HQ];

                    [_radioBroadcast,"ALIVE_fnc_radioBroadcast",true,false] spawn BIS_fnc_MP;

                    _markers = [_logic,"marker"] call MAINCLASS;

                    if(count _markers > 0) then {
                        deleteMarkerLocal (_markers select 0);
                    };

                    [_logic,"marker",[]] call MAINCLASS;

                    [_logic,"state","RESET"] call MAINCLASS;

                };
                case "DENIED_NOT_AVAILABLE":{

                    // LOGCOM has no insertion point to deliver from

                    _radioMessage = "Your request for support has been denied. No insertion point is available";

                    _radioBroadcast = [player,_radioMessage,"side",_sideObject,false,true,false,true,_HQ];

                    [_radioBroadcast,"ALIVE_fnc_radioBroadcast",true,false] spawn BIS_fnc_MP;

                    // clear request markers

                    _markers = [_logic,"marker"] call MAINCLASS;

                    if(count _markers > 0) then {
                        deleteMarkerLocal (_markers select 0);
                    };

                    [_logic,"marker",[]] call MAINCLASS;

                    // set the tablet state to reset

                    [_logic,"state","RESET"] call MAINCLASS;

                };
                case "DENIED_FORCE_CREATION":{

                    // LOGCOM has denied the request because the force pool did not result in any profiles created

                    _radioMessage = "Your request for support has been denied. The forces requested are not available";

                    _radioBroadcast = [player,_radioMessage,"side",_sideObject,false,true,false,true,_HQ];

                    [_radioBroadcast,"ALIVE_fnc_radioBroadcast",true,false] spawn BIS_fnc_MP;

                    // clear request markers

                    _markers = [_logic,"marker"] call MAINCLASS;

                    if(count _markers > 0) then {
                        deleteMarkerLocal (_markers select 0);
                    };

                    [_logic,"marker",[]] call MAINCLASS;

                    // set the tablet state to reset

                    [_logic,"state","RESET"] call MAINCLASS;

                };
                case "DENIED_WAITING_INIT":{

                    // LOGCOM has denied the request because the force pool did not result in any profiles created

                    _radioMessage = "Your request for support has been denied. LOGCOM is still setting up.";

                    _radioBroadcast = [player,_radioMessage,"side",_sideObject,false,true,false,true,_HQ];

                    [_radioBroadcast,"ALIVE_fnc_radioBroadcast",true,false] spawn BIS_fnc_MP;

                    // clear request markers

                    _markers = [_logic,"marker"] call MAINCLASS;

                    if(count _markers > 0) then {
                        deleteMarkerLocal (_markers select 0);
                    };

                    [_logic,"marker",[]] call MAINCLASS;

                    // set the tablet state to reset

                    [_logic,"state","RESET"] call MAINCLASS;

                };
                case "DENIED_FACTION_HANDLER_NOT_FOUND":{

                    // LOGCOM has denied the request because no mil logistics modules for this faction have been found

                    _radioMessage = "Your request for support has been denied. No military logistics supply chain found for your players faction.";

                    _radioBroadcast = [player,_radioMessage,"side",_sideObject,false,true,false,true,_HQ];

                    [_radioBroadcast,"ALIVE_fnc_radioBroadcast",true,false] spawn BIS_fnc_MP;

                    // clear request markers

                    _markers = [_logic,"marker"] call MAINCLASS;

                    if(count _markers > 0) then {
                        deleteMarkerLocal (_markers select 0);
                    };

                    [_logic,"marker",[]] call MAINCLASS;

                    // set the tablet state to reset

                    [_logic,"state","RESET"] call MAINCLASS;

                };
                case "STATUS":{

                    // LOGCOM has responded with the current request status

                    disableSerialization;

                    [_logic,"statusListOptions",[]] call MAINCLASS;
                    [_logic,"statusListValues",[]] call MAINCLASS;
                    [_logic,"statusListIndex",DEFAULT_SELECTED_INDEX] call MAINCLASS;
                    [_logic,"statusListValue",DEFAULT_SELECTED_VALUE] call MAINCLASS;

                    private ["_payloadStatusList","_payloadRequests","_options","_values","_payloadRequest","_payloadState",
                    "_stateLabel","_rowData","_payloadID","_payloadPositions","_payloadDistance","_payloadType","_typeLabel"];

                    _payloadStatusList = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_StatusList);
                    // Shown only while the status screen is the one up: a reply landing on the
                    // request screen drew the list over it.
                    _payloadStatusList ctrlShow ([_logic,"state"] call MAINCLASS == "REQUEST_SENT");

                    lbClear _payloadStatusList;

                    _payloadRequests = _eventData select 2;
                    _options = [];
                    _values = [];

                    {

                        _payloadRequest = _x;
                        _payloadType = _payloadRequest select 0;
                        _payloadID = _payloadRequest select 1;
                        _payloadState = _payloadRequest select 2;
                        _payloadPositions = _payloadRequest select 3;

                        _typeLabel = '';

                        switch(_payloadType) do {
                            case 'PR_STANDARD':{
                                _typeLabel = 'Convoy Request';
                            };
                            case 'PR_HELI_INSERT':{
                                _typeLabel = 'Heli Insert Request';
                            };
                            case 'PR_AIRDROP':{
                                _typeLabel = 'Airdrop Request';
                            };
                            case 'PR_COLLECT':{
                                _typeLabel = 'Hub Collection';
                            };
                        };

                        _payloadID = format["ID: %1",_payloadID];

                        _payloadDistance = 'Unknown';

                        if(count _payloadPositions > 0) then {
                            _payloadDistance = player distance (_payloadPositions select 0);
                            _payloadDistance = format["%1m",_payloadDistance];
                        };

                        _stateLabel = '';

                        switch(_payloadState) do {
                            case 'playerRequested':{
                                _stateLabel = 'Requested';
                            };
                            case 'transportLoad':{
                                _stateLabel = 'Loading';
                            };
                            case 'transportLoadWait':{
                                _stateLabel = 'Loading';
                            };
                            case 'transportStart':{
                                _stateLabel = 'Loading';
                            };
                            case 'transportTravel':{
                                _stateLabel = 'Enroute';
                            };
                            case 'transportComplete':{
                                _stateLabel = 'Enroute';
                            };
                            case 'transportUnloadWait':{
                                _stateLabel = 'Unloading';
                            };
                            case 'transportReturn':{
                                _stateLabel = 'RTB';
                            };
                            case 'transportReturnWait':{
                                _stateLabel = 'RTB';
                            };
                            case 'airdropWait':{
                                _stateLabel = 'Loading';
                            };
                            // the Airdrop's own stages, which read blank
                            case 'airdropStart':{
                                _stateLabel = 'Loading';
                            };
                            case 'airdropFly':{
                                _stateLabel = 'Enroute';
                            };
                            case 'airdropReturn':{
                                _stateLabel = 'RTB';
                            };
                            case 'airdropReturnWait':{
                                _stateLabel = 'RTB';
                            };
                            case 'heliTransportStart':{
                                _stateLabel = 'Loading';
                            };
                            case 'heliTransport':{
                                _stateLabel = 'Enroute';
                            };
                            case 'heliTransportUnloadWait':{
                                _stateLabel = 'Unloading';
                            };
                            case 'heliTransportComplete':{
                                _stateLabel = 'Complete';
                            };
                            case 'heliTransportReturn':{
                                _stateLabel = 'RTB';
                            };
                            case 'heliTransportReturnWait':{
                                _stateLabel = 'RTB';
                            };
                            case 'eventComplete':{
                                _stateLabel = 'Complete';
                            };
                        };

                        _rowData = [];

                        _options pushBack _payloadRequest;

                        _values pushBack _payloadID;

                        _rowData pushBack format['%1 %2 %3 %4', _payloadID, _typeLabel, _stateLabel, _payloadDistance];

                        _payloadStatusList lnbAddRow _rowData;

                    } foreach _payloadRequests;

                    [_logic,"statusListOptions",_options] call MAINCLASS;
                    [_logic,"statusListValues",_values] call MAINCLASS;

                    _payloadStatusList ctrlSetEventHandler ["LBSelChanged", "['STATUS_LIST_SELECT',[_this]] call ALIVE_fnc_PRTabletOnAction"];

                };
                case "CANCEL_FAILED":{

                    // LOGCOM has denied the request because no mil logistics modules for this faction have been found

                    _radioMessage = "Your request to cancel has been denied. Requested units cannot RTB at this time.";

                    _radioBroadcast = [player,_radioMessage,"side",_sideObject,false,true,false,true,_HQ];

                    [_radioBroadcast,"ALIVE_fnc_radioBroadcast",true,false] spawn BIS_fnc_MP;

                    // clear request markers

                    _markers = [_logic,"marker"] call MAINCLASS;

                    if(count _markers > 0) then {
                        deleteMarkerLocal (_markers select 0);
                    };

                    [_logic,"marker",[]] call MAINCLASS;

                    // set the tablet state to reset

                    [_logic,"state","RESET"] call MAINCLASS;

                };
                case "CANCEL_OK":{

                    // LOGCOM has denied the request because no mil logistics modules for this faction have been found

                    _radioMessage = "Your request for support has been cancelled.";

                    _radioBroadcast = [player,_radioMessage,"side",_sideObject,false,true,false,true,_HQ];

                    [_radioBroadcast,"ALIVE_fnc_radioBroadcast",true,false] spawn BIS_fnc_MP;

                    // clear request markers

                    _markers = [_logic,"marker"] call MAINCLASS;

                    if(count _markers > 0) then {
                        deleteMarkerLocal (_markers select 0);
                    };

                    [_logic,"marker",[]] call MAINCLASS;

                    // set the tablet state to reset

                    [_logic,"state","RESET"] call MAINCLASS;

                };
            };

        };

    };
    case "tabletOnLoad": {

        // on load of the tablet
        // restore state

        if (hasInterface) then {

            [_logic] spawn {

                private ["_logic","_state"];

                _logic = _this select 0;

                sleep 0.5;

                disableSerialization;

                _state = [_logic,"state"] call MAINCLASS;

                switch(_state) do {

                    case "INIT":{

                        // the interface is opened
                        // for the first time

                        [_logic,"showInit"] call MAINCLASS;

                    };

                    case "REQUEST":{

                        // a request is in progress
                        // but not yet sent
                        // restore the values of the request

                        [_logic,"showRequest"] call MAINCLASS;

                    };

                    case "REQUEST_SENT":{

                        // The status screen was open when the tablet closed, so it opens on it again,
                        // fetching the status and restarting its refresh. Resetting to the request
                        // screen left the state on the status screen, and every refresh then drew the
                        // status list over the request screen (AshTray, 10 Oct 2026).

                        ['SHOW_STATUS_CLICK',[[]]] call ALIVE_fnc_PRTabletOnAction;

                    };
                    case "RESET":{

                        // the tablet has just made a request
                        // and the request has been completed
                        // reset the request interface objects

                        [_logic,"resetRequest"] call MAINCLASS;

                    };
                };

                // the restored lists get their pictures, and the preview the payload's last item
                [_logic, "decorateLists", ["LOAD", []]] call MAINCLASS;

                // Hide GPS
                showGPS false;

            };

        };

    };
    case "tabletOnUnLoad": {

        // The machine has an interface? Must be a MP client, SP client or a client that acts as host!
        if (hasInterface) then {

            // clear markers

            private _markers = [_logic,"marker"] call MAINCLASS;
            {deleteMarker _x} foreach _markers;

            _markers = [_logic,"statusMarker"] call MAINCLASS;
            {deleteMarker _x} foreach _markers;

            // The markers of the last delivery stay: they have their own time, 10 minutes or until the next
            // delivery. At a hub the answer comes while the tablet is still open, and closing it took them (#1396)

            // Show GPS
            showGPS true;

        };

    };
    case "tabletOnAction": {

        // The machine has an interface? Must be a MP client, SP client or a client that acts as host!
        if (hasInterface) then {

            if (isnil "_args") exitwith {};

            private ["_action"];

            _action = _args select 0;
            _args = _args select 1;

            switch(_action) do {

                case "OPEN": {

                    ["PRTablet"] call ALiVE_fnc_tabletOpen;

                    // Display Current Force Pool

                    private _forcePoolStatus = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_ForcePool);
                    _forcePoolStatus ctrlsettext "WAITING...";

                    [nil,"getForcePool", [player, faction player]] remoteExecCall [QUOTE(MAINCLASS),2];

                };

                case "DELIVERY_LIST_SELECT": {

                    // user selects on of the delivery type options
                    // the selection will determine what options
                    // are available

                    private ["_deliveryList","_selectedIndex","_deliveryListOptions","_deliveryListValues","_selectedOption","_selectedValue"];

                    _deliveryList = _args select 0 select 0;
                    _selectedIndex = _args select 0 select 1;
                    _deliveryListOptions = [_logic,"deliveryListOptions"] call MAINCLASS;
                    _deliveryListValues = [_logic,"deliveryListValues"] call MAINCLASS;
                    _selectedOption = _deliveryListOptions select _selectedIndex;
                    _selectedValue = _deliveryListValues select _selectedIndex;

                    // set the state as request in progress
                    // store the selected values for later

                    [_logic,"state","REQUEST"] call MAINCLASS;
                    [_logic,"selectedDeliveryListIndex",_selectedIndex] call MAINCLASS;
                    [_logic,"selectedDeliveryListValue",_selectedValue] call MAINCLASS;

                    // set the counts

                    private ["_sizeText","_weightText","_groupText","_vehiclesText","_individualsText","_counts","_countWeight","_countSize","_countGroups","_countVehicles","_countIndividuals"];

                    _weightText = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadWeight);
                    _sizeText = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadSize);
                    _groupText = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadGroups);
                    _vehiclesText = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadVehicles);
                    _individualsText = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadIndividuals);

                    switch(_selectedValue) do {
                        case "PR_AIRDROP": {
                            _counts = [_logic,"countsAir"] call MAINCLASS;
                        };
                        case "PR_HELI_INSERT": {
                            _counts = [_logic,"countsInsert"] call MAINCLASS;
                        };
                        case "PR_COLLECT";
                        case "PR_STANDARD": {
                            _counts = [_logic,"countsConvoy"] call MAINCLASS;
                        };
                    };

                    _countWeight = _counts select 0;
                    _countGroups = _counts select 1;
                    _countVehicles = _counts select 2;
                    _countIndividuals = _counts select 3;
                    _countSize = _counts select 4;

                    _sizeText ctrlSetText format["%1 of %2 size",0,_countSize];
                    _weightText ctrlSetText format["%1 of %2 weight",0,_countWeight];
                    _groupText ctrlSetText format["%1 of %2 groups",0,_countGroups];
                    _vehiclesText ctrlSetText format["%1 of %2 vehicles",0,_countVehicles];
                    _individualsText ctrlSetText format["%1 of %2 individuals",0,_countIndividuals];

                    // Collect at a hub: say straight away if the player isn't at a hub, or isn't let in at
                    // this one (Jman, 29 Oct: it only showed on Request, after the list was picked). The
                    // Request button asks again, as the player may walk to a hub meanwhile.
                    private _hubStatus = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadStatus);
                    private _hubWarnings = [localize "STR_ALIVE_HUB_STAND_AT", localize "STR_ALIVE_HUB_NOT_ALLOWED", format [localize "STR_ALIVE_HUB_NO_WATER", ["boatRange"] call ALIVE_fnc_hub]];
                    if (_selectedValue == "PR_COLLECT") then {
                        private _atHub = ["nearHub", [player]] call ALIVE_fnc_hub;
                        private _warn = call {
                            if (isNull _atHub) exitWith { _hubWarnings select 0 };
                            if !(["mayCollect", [player, _atHub]] call ALIVE_fnc_hub) exitWith { _hubWarnings select 1 };
                            // allowed here, but the boats its lists hold are left out: no water near
                            [_logic, "collectCatalogue"] call MAINCLASS;
                            if (_logic getVariable ["ALiVE_PR_hubBoatsCut", false]) exitWith { _hubWarnings select 2 };
                            ""
                        };
                        if (_warn != "" || {(ctrlText _hubStatus) in _hubWarnings}) then {
                            _hubStatus ctrlSetText _warn;
                            _hubStatus ctrlSetTextColor [0.729,0.216,0.235,1];
                        };
                    } else {
                        // another delivery: the warning no longer applies
                        if ((ctrlText _hubStatus) in _hubWarnings) then { _hubStatus ctrlSetText "" };
                    };

                    // reset the supply list

                    private ["_supplyList","_selectedSupplyListOptions","_selectedSupplyListValues","_selectedSupplyListDepth"];

                    _supplyList = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_SupplyList);

                    _selectedSupplyListOptions = [_logic,"selectedSupplyListOptions"] call MAINCLASS;
                    _selectedSupplyListValues = [_logic,"selectedSupplyListValues"] call MAINCLASS;
                    _selectedSupplyListDepth = [_logic,"selectedSupplyListDepth"] call MAINCLASS;

                    // only the choices that lead to something for this delivery (the list is filtered again once the vehicle cache is ready)
                    [_logic, "supplySearchClear", [false]] call MAINCLASS;
                    private _topChoices = [_logic, "supplyTop"] call MAINCLASS;
                    _selectedSupplyListOptions set [0, _topChoices];
                    _selectedSupplyListValues set [0, +_topChoices];
                    [_logic,"selectedSupplyListOptions",_selectedSupplyListOptions] call MAINCLASS;
                    [_logic,"selectedSupplyListValues",_selectedSupplyListValues] call MAINCLASS;

                    lbClear _supplyList;

                    {
                        _supplyList lbAdd format["%1", _x];
                    } forEach (_selectedSupplyListOptions select 0);

                    _supplyList ctrlSetEventHandler ["LBSelChanged", "['SUPPLY_LIST_SELECT',[_this]] call ALIVE_fnc_PRTabletOnAction"];

                    [_logic,"selectedSupplyListDepth",0] call MAINCLASS;

                    // reset the reinforce list

                    private ["_reinforceList","_selectedReinforceListOptions","_selectedReinforceListValues","_selectedReinforceListDepth"];

                    _reinforceList = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_ReinforceList);

                    _selectedReinforceListOptions = [_logic,"selectedReinforceListOptions"] call MAINCLASS;
                    _selectedReinforceListValues = [_logic,"selectedReinforceListValues"] call MAINCLASS;
                    _selectedReinforceListDepth = [_logic,"selectedReinforceListDepth"] call MAINCLASS;

                    // only Individuals or Groups that hold something
                    private _reinforceTop = [_logic, "reinforceTop"] call MAINCLASS;
                    _selectedReinforceListOptions set [0, _reinforceTop];
                    _selectedReinforceListValues set [0, +_reinforceTop];
                    [_logic,"selectedReinforceListOptions",_selectedReinforceListOptions] call MAINCLASS;
                    [_logic,"selectedReinforceListValues",_selectedReinforceListValues] call MAINCLASS;

                    lbClear _reinforceList;

                    {
                        _reinforceList lbAdd format["%1", _x];
                    } forEach (_selectedReinforceListOptions select 0);

                    _reinforceList ctrlSetEventHandler ["LBSelChanged", "['REINFORCE_LIST_SELECT',[_this]] call ALIVE_fnc_PRTabletOnAction"];

                    [_logic,"selectedReinforceListDepth",0] call MAINCLASS;

                    // reset the payload list

                    private ["_payloadListOptions","_payloadListValues","_payloadList"];

                    _payloadList = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadList);
                    _payloadListOptions = [_logic,"payloadListOptions"] call MAINCLASS;
                    _payloadListValues = [_logic,"payloadListValues"] call MAINCLASS;

                    _payloadListOptions = [];
                    _payloadListValues = [];

                    [_logic,"payloadListOptions",_payloadListOptions] call MAINCLASS;
                    [_logic,"payloadListValues",_payloadListValues] call MAINCLASS;

                    lbClear _payloadList;

                    _payloadList ctrlSetEventHandler ["LBSelChanged", "['PAYLOAD_LIST_SELECT',[_this]] call ALIVE_fnc_PRTabletOnAction"];

                    // reset the map

                    private ["_map","_markers"];

                    _map = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_Map);

                    _map ctrlSetEventHandler ["MouseButtonDown", "['MAP_CLICK',[_this]] call ALIVE_fnc_PRTabletOnAction"];
                    uinamespace setVariable ["PRMapClickMode", "MAP_CLICK"]; // #698 remember the live click mode so the terrain toggle restores it after the map swap

                    _markers = [_logic,"marker"] call MAINCLASS;

                    if(count _markers > 0) then {
                        deleteMarkerLocal (_markers select 0);
                    };

                    // enable send button

                    private ["_payloadRequestButton"];

                    _payloadRequestButton = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_ButtonRequest);
                    _payloadRequestButton ctrlShow true;
                    _payloadRequestButton ctrlSetEventHandler ["MouseButtonClick", "['PAYLOAD_REQUEST_CLICK',[_this]] call ALIVE_fnc_PRTabletOnAction"];

                };

                // the supply list's search box (Jman, 30 Oct; as the FOB build menu's): the items of every
                // folder whose name or class name holds the text
                case "ADD_CLICK": {
                    [_logic, "addPending"] call MAINCLASS;
                };

                case "SUPPLY_SEARCH": {
                    private _box = PR_getControl(PRTablet_CTRL_MainDisplay, PRTablet_CTRL_SupplySearch);
                    private _text = ctrlText _box;
                    if (_text isEqualTo (uiNamespace getVariable ["ALiVE_PR_lastSearch", ""])) exitWith {};
                    uiNamespace setVariable ["ALiVE_PR_lastSearch", _text];
                    if (_text == "") exitWith { [_logic, "supplySearchClear", [true]] call MAINCLASS };
                    private _hits = [_logic, "supplySearch", _text] call MAINCLASS;
                    private _o = [_logic,"selectedSupplyListOptions"] call MAINCLASS;
                    private _v = [_logic,"selectedSupplyListValues"] call MAINCLASS;
                    private _p = [_logic,"selectedSupplyListParents"] call MAINCLASS;
                    _o set [1, ["<< Back"] + (_hits select 0)];
                    _v set [1, ["<< Back"] + (_hits select 1)];
                    _p set [0, "Search"];
                    [_logic,"selectedSupplyListOptions",_o] call MAINCLASS;
                    [_logic,"selectedSupplyListValues",_v] call MAINCLASS;
                    [_logic,"selectedSupplyListParents",_p] call MAINCLASS;
                    [_logic,"selectedSupplyListDepth",1] call MAINCLASS;
                    _logic setVariable ["ALiVE_PR_searchRows", [[""] + (_hits select 3), [""] + (_hits select 2)]];
                    private _supplyList = PR_getControl(PRTablet_CTRL_MainDisplay, PRTablet_CTRL_SupplyList);
                    lbClear _supplyList;
                    {
                        private _index = _supplyList lbAdd format ["%1", _x];
                        if (_index > 0) then { _supplyList lbSetTooltip [_index, (_v select 1) select _index] };
                    } forEach (_o select 1);
                };

                case "SUPPLY_LIST_SELECT": {

                    // supply list select
                    // the user selects an option from the list

                    private ["_supplyList","_selectedIndex","_selectedDeliveryValue","_selectedSupplyListOptions","_selectedSupplyListValues","_selectedSupplyListDepth",
                    "_selectedSupplyListParents","_selectedListOptions","_selectedListValues","_selectedOption","_selectedValue","_sortedVehicles",
                    "_updateList","_options","_values","_vehicleClasses","_displayName","_faction","_side"];

                    _supplyList = _args select 0 select 0;
                    _selectedIndex = _args select 0 select 1;
                    _selectedDeliveryValue = [_logic,"selectedDeliveryListValue"] call MAINCLASS;
                    _selectedSupplyListOptions = [_logic,"selectedSupplyListOptions"] call MAINCLASS;
                    _selectedSupplyListValues = [_logic,"selectedSupplyListValues"] call MAINCLASS;
                    _selectedSupplyListDepth = [_logic,"selectedSupplyListDepth"] call MAINCLASS;
                    _selectedSupplyListParents = [_logic,"selectedSupplyListParents"] call MAINCLASS;
                    _selectedListOptions = _selectedSupplyListOptions select _selectedSupplyListDepth;
                    _selectedListValues = _selectedSupplyListValues select _selectedSupplyListDepth;
                    _selectedOption = _selectedListOptions select _selectedIndex;
                    _selectedValue = _selectedListValues select _selectedIndex;

                    // a click only picks a row out; Add puts an item in the payload (Jman, 30 Oct)
                    [_logic, "pendingAdd", []] call MAINCLASS;

                    // a search result is picked out for Add; << Back leaves the search
                    private _searchRows = _logic getVariable ["ALiVE_PR_searchRows", []];
                    if (_searchRows isNotEqualTo [] && {_selectedSupplyListDepth == 1}) exitWith {
                        if (_selectedValue == "<< Back") then {
                            [_logic, "supplySearchClear", [true]] call MAINCLASS;
                        } else {
                            if (_selectedIndex < count (_searchRows select 0)) then {
                                [_logic, "pendingAdd", [PRTablet_CTRL_SupplyList, _selectedIndex, _supplyList lbText _selectedIndex, "SUPPLY", _selectedValue, [(_searchRows select 0) select _selectedIndex, (_searchRows select 1) select _selectedIndex, _selectedValue]]] call MAINCLASS;
                            };
                        };
                    };

                    _sortedVehicles = [_logic,"sortedVehicles"] call MAINCLASS;
                    // Ensure _sortedVehicles is a valid hash regardless of init timing.
                    // DEFAULT_SORTED_VEHICLES is [] (plain array) — replace with an
                    // empty hash so all downstream ALIVE_fnc_hashGet calls are safe.
                    if (isNil "_sortedVehicles" || {!(_sortedVehicles isEqualType [])} || {count _sortedVehicles < 2}) then {
                        if (missionNamespace getVariable ["ALiVE_sup_player_resupply_debug", false]) then {["SUP_PR SUPPLY_LIST_SELECT - sortedVehicles not yet initialised (type: %1, count: %2), using empty hash", typeName _sortedVehicles, count (_sortedVehicles)] call ALiVE_fnc_dump;};
                        _sortedVehicles = [] call ALiVE_fnc_hashCreate;
                    };
                    _faction = [_logic,"faction"] call MAINCLASS;
                    _side = [_logic,"side"] call MAINCLASS;

                    _updateList = false;

                    _selectedSupplyListParents set [_selectedSupplyListDepth,_selectedValue];
                    [_logic,"selectedSupplyListParents",_selectedSupplyListParents] call MAINCLASS;

                    if(_selectedValue == "<< Back") then {

                        // go back a level

                        _selectedSupplyListDepth = _selectedSupplyListDepth - 1;

                        [_logic,"selectedSupplyListDepth",_selectedSupplyListDepth] call MAINCLASS;

                        _options = _selectedSupplyListOptions select _selectedSupplyListDepth;
                        _values = _selectedSupplyListValues select _selectedSupplyListDepth;

                        lbClear _supplyList;

                        {
                            _supplyList lbAdd format["%1", _x];
                        } forEach _options;

                    }else{

                        switch(_selectedSupplyListDepth) do {
                            case 0: {

                                // selected something from the top level
                                // get vehicle categories for the selected
                                // top level option

                                _updateList = true;

                                private _cats = [_logic, "supplyCategories", [_selectedValue]] call MAINCLASS;
                                _selectedSupplyListOptions set [1, _cats select 0];
                                _selectedSupplyListValues set [1, _cats select 1];

                            };
                            case 1: {

                                // a folder by kind: its items, each with the category the delivery reads
                                if ((_selectedValue select [0, 5]) == "KIND:") exitWith {
                                    _updateList = true;
                                    private _folder = [_logic, "supplyFolder", [_selectedSupplyListParents select 0, _selectedValue]] call MAINCLASS;
                                    _selectedSupplyListOptions set [2, ["<< Back"] + (_folder select 0)];
                                    _selectedSupplyListValues set [2, ["<< Back"] + (_folder select 1)];
                                    _logic setVariable ["ALiVE_PR_rowCategories", [""] + (_folder select 2)];
                                };

                                // selected something from the second level
                                // get vehicle classes for the selected category

                                // If cache is still building show message and abort
                                if (isNil "ALIVE_PR_vehicleCacheReady" || {!ALIVE_PR_vehicleCacheReady}) then {
                                    lbClear _supplyList;
                                    _supplyList lbAdd localize "STR_ALIVE_PR_UI_LOADING";
                                    // Store the pending category so the spawn can auto-refresh when ready
                                    ALIVE_PR_pendingSupplyCategory = _selectedValue;
                                    _updateList = false;

                                    // Launch a watcher that updates the progress % in the listbox entry
                                    // until the cache finishes. Runs in its own spawn for UI access.
                                    [_supplyList] spawn {
                                        private _ctrl = _this select 0;
                                        disableSerialization;
                                        private _lastPct = -1;
                                        waitUntil {
                                            sleep 0.5;
                                            private _pct = if (isNil "ALIVE_PR_vehicleCachePercent") then { 0 } else { ALIVE_PR_vehicleCachePercent };
                                            if (_pct != _lastPct && {!isNull _ctrl} && {lbSize _ctrl > 0}) then {
                                                _ctrl lbSetText [0, format [localize "STR_ALIVE_PR_UI_LOADING_PCT", _pct]];
                                                _lastPct = _pct;
                                            };
                                            (!isNil "ALIVE_PR_vehicleCacheReady" && {ALIVE_PR_vehicleCacheReady})
                                        };
                                    };
                                } else {

                                _updateList = true;

                                _options = ["<< Back"];
                                _values = ["<< Back"];

                                _vehicleClasses = [_sortedVehicles,_selectedValue] call ALIVE_fnc_hashGet;

                                if (!isNil "_vehicleClasses" && {(_selectedSupplyListParents param [0, ""]) == "Vehicles"}) then { _vehicleClasses = [_logic, "boatsOnly", [_selectedValue, _vehicleClasses]] call MAINCLASS };

                                // Under Combat Supplies only the crates of a category are listed. A
                                // category is offered there when it holds one crate, and the rest of
                                // it can be vehicles (a Support category holds trucks as well as pods).
                                if (!isNil "_vehicleClasses" && {(_selectedSupplyListParents param [0, ""]) == "Combat Supplies"}) then {
                                    _vehicleClasses = _vehicleClasses select {
                                        _x isKindOf "Ammo" || {_x isKindOf "ReammoBox"} || {_x isKindOf "AmmoBox"} || {_x isKindOf "ReammoBox_F"}
                                        || {(_x in ALiVE_PR_WHITELIST || {_x in (missionNamespace getVariable ["ALiVE_PR_ALSO", []])} || {_x in (missionNamespace getVariable ["ALiVE_PR_HUB_ALSO", []])}) && {!(_x isKindOf "AllVehicles")}}
                                    };
                                };

                                private ["_deliveryType","_maxWeight","_counts"];

                                _deliveryType = [_logic,"selectedDeliveryListValue"] call MAINCLASS;

                                switch(_deliveryType) do {
                                    case "PR_AIRDROP": {
                                        _counts = [_logic,"countsAir"] call MAINCLASS;
                                    };
                                    case "PR_HELI_INSERT": {
                                        _counts = [_logic,"countsInsert"] call MAINCLASS;
                                    };
                                    case "PR_COLLECT";
                                    case "PR_STANDARD": {
                                        _counts = [_logic,"countsConvoy"] call MAINCLASS;
                                    };
                                };

                                _maxWeight = _counts select 0;

                                {
                                    private ["_slingable"];

                                    // Use pre-computed cache — avoids live getText/getObjectWeight
                                    // config reads (including createVehicleLocal) per vehicle
                                    private _cached = [ALIVE_PR_vehicleCache, _x, ["", 0]] call ALIVE_fnc_hashGet;
                                    _displayName = _cached select 0;
                                    private _cachedMass = _cached select 1;

                                    // Make sure item is not too heavy to transport based on delivery type
                                    if (_deliveryType == "PR_HELI_INSERT" || _deliveryType == "PR_AIRDROP") then {

                                        _slingable = count ([(configFile >> "CfgVehicles" >> _x >> "slingLoadCargoMemoryPoints")] call ALiVE_fnc_getConfigValue) > 0;

                                        If (!_slingable && _deliveryType == "PR_HELI_INSERT" && (_selectedValue == "Car" || _selectedValue == "Ship")) then {
                                            // Don't display
                                        } else {
                                            if (_cachedMass < _maxWeight) then {
                                                _options pushback _displayName;
                                                _values pushback _x;
                                            };
                                        };

                                    } else {

                                        if (_deliveryType in ["PR_STANDARD", "PR_COLLECT"]) then {
                                            _options pushback _displayName;
                                            _values pushback _x;
                                        };
                                    };

                                } forEach _vehicleClasses;

                                _selectedSupplyListOptions set [2,_options];
                                _selectedSupplyListValues set [2,_values];

                                }; // end cache ready else

                            };
                            case 2: {

                                private ["_payloadListOptions","_payloadListValues","_payloadList","_selectedParents"];

                                // selected something from the third level
                                // a vehicle has been selected..

                                // Guard: reject empty, placeholder or << Back selections
                                if (_selectedValue isEqualTo "" || _selectedValue isEqualTo "<< Back" || _selectedOption isEqualTo "Please wait, loading data...") exitWith {};

                                _selectedParents = +_selectedSupplyListParents;
                                // picked from a folder by kind: the delivery reads the item's own category
                                private _rowCategories = _logic getVariable ["ALiVE_PR_rowCategories", []];
                                if (((_selectedParents param [1, ""]) select [0, 5]) == "KIND:" && {_selectedIndex < count _rowCategories}) then {
                                    _selectedParents set [1, _rowCategories select _selectedIndex];
                                };

                                [_logic, "pendingAdd", [PRTablet_CTRL_SupplyList, _selectedIndex, _supplyList lbText _selectedIndex, "SUPPLY", _selectedValue, _selectedParents]] call MAINCLASS;

                            };
                        };

                        if(_updateList) then {

                            // update the list options based
                            // on the last selection

                            _selectedSupplyListDepth = _selectedSupplyListDepth + 1;

                            [_logic,"selectedSupplyListDepth",_selectedSupplyListDepth] call MAINCLASS;
                            [_logic,"selectedSupplyListOptions",_selectedSupplyListOptions] call MAINCLASS;
                            [_logic,"selectedSupplyListValues",_selectedSupplyListValues] call MAINCLASS;

                            _options = _selectedSupplyListOptions select _selectedSupplyListDepth;
                            _values = _selectedSupplyListValues select _selectedSupplyListDepth;

                            lbClear _supplyList;

                            {
                                private _index = _supplyList lbAdd format["%1", _x];

                                // an item row's tooltip is its class (the rows are filtered, so a row is no index into the category)
                                if (_selectedSupplyListDepth == 2 && _index > 0 && {_index < count _values}) then {
                                    _supplyList lbSetTooltip [_index, format ["%1", _values select _index]];
                                };
                            } forEach _options;

                        };

                    };

                };

                case "REINFORCE_LIST_SELECT": {

                    // reinforce list select
                    // the user selects an option from the list

                    private ["_reinforceList","_selectedIndex","_selectedDeliveryValue","_selectedReinforceListOptions","_selectedReinforceListValues","_selectedReinforceListDepth",
                    "_selectedReinforceListParents","_selectedListOptions","_selectedListValues","_selectedOption","_selectedValue","_sortedVehicles","_sortedGroups",
                    "_updateList","_options","_values","_vehicleClasses","_displayName","_factions","_categories","_groups","_blacklistOptions","_faction","_side"];

                    _reinforceList = _args select 0 select 0;
                    _selectedIndex = _args select 0 select 1;
                    [_logic, "pendingAdd", []] call MAINCLASS;
                    _selectedDeliveryValue = [_logic,"selectedDeliveryListValue"] call MAINCLASS;
                    _selectedReinforceListOptions = [_logic,"selectedReinforceListOptions"] call MAINCLASS;
                    _selectedReinforceListValues = [_logic,"selectedReinforceListValues"] call MAINCLASS;
                    _selectedReinforceListDepth = [_logic,"selectedReinforceListDepth"] call MAINCLASS;
                    _selectedReinforceListParents = [_logic,"selectedReinforceListParents"] call MAINCLASS;
                    _selectedListOptions = _selectedReinforceListOptions select _selectedReinforceListDepth;
                    _selectedListValues = _selectedReinforceListValues select _selectedReinforceListDepth;
                    _selectedOption = _selectedListOptions select _selectedIndex;
                    _selectedValue = _selectedListValues select _selectedIndex;
                    _sortedVehicles = [_logic,"sortedVehicles"] call MAINCLASS;
                    // Ensure _sortedVehicles is a valid hash regardless of init timing.
                    if (isNil "_sortedVehicles" || {!(_sortedVehicles isEqualType [])} || {count _sortedVehicles < 2}) then {
                        if (missionNamespace getVariable ["ALiVE_sup_player_resupply_debug", false]) then {["SUP_PR REINFORCE_LIST_SELECT - sortedVehicles not yet initialised (type: %1, count: %2), using empty hash", typeName _sortedVehicles, count (_sortedVehicles)] call ALiVE_fnc_dump;};
                        _sortedVehicles = [] call ALiVE_fnc_hashCreate;
                    };
                    _sortedGroups = [_logic,"sortedGroups"] call MAINCLASS;
                    // Ensure _sortedGroups is a valid hash regardless of init timing.
                    // DEFAULT_SORTED_GROUPS is [] (plain array) — replace with an
                    // empty hash so all downstream ALIVE_fnc_hashGet calls are safe.
                    if (isNil "_sortedGroups" || {!(_sortedGroups isEqualType [])} || {count _sortedGroups < 2}) then {
                        _sortedGroups = [] call ALiVE_fnc_hashCreate;
                        if (missionNamespace getVariable ["ALiVE_sup_player_resupply_debug", false]) then {["SUP_PR - sortedGroups not yet initialised, using empty hash"] call ALiVE_fnc_dump;};
                    };
                    _faction = [_logic,"faction"] call MAINCLASS;
                    _side = [_logic,"side"] call MAINCLASS;

                    _updateList = false;

                    _selectedReinforceListParents set [_selectedReinforceListDepth,_selectedValue];
                    [_logic,"selectedReinforceListParents",_selectedReinforceListParents] call MAINCLASS;

                    if(_selectedValue == "<< Back") then {

                        // go back a level

                        _selectedReinforceListDepth = _selectedReinforceListDepth - 1;

                        [_logic,"selectedReinforceListDepth",_selectedReinforceListDepth] call MAINCLASS;

                        _options = _selectedReinforceListOptions select _selectedReinforceListDepth;
                        _values = _selectedReinforceListValues select _selectedReinforceListDepth;

                        lbClear _reinforceList;

                        {
                            _reinforceList lbAdd format["%1", _x];
                        } forEach _options;

                    }else{

                        switch(_selectedReinforceListDepth) do {
                            case 0: {

                                // selected something from the top level
                                // get vehicle categories for the selected
                                // top level option

                                _updateList = true;

                                switch(_selectedValue) do {
                                    case "Individuals": {

                                        // Build categories from sortedVehicles that contain Man-type units.
                                        // The original static options ("Men", "MenRecon" etc.) are vanilla
                                        // category names that don't exist in mod factions like RHS.
                                        // Instead we scan the faction's actual vehicle categories and
                                        // keep only those that contain at least one Man classname.
                                        _options = ["<< Back"];
                                        _values  = ["<< Back"];

                                        {
                                            private _catKey = _x;
                                            private _classList = [_sortedVehicles, _catKey] call ALIVE_fnc_hashGet;
                                            if (!isNil "_classList" && {_classList isEqualType []} && {count _classList > 0}) then {
                                                // Check if any vehicle in this category is a Man
                                                private _hasMen = false;
                                                { if (_x isKindOf "Man") exitWith { _hasMen = true; }; } forEach _classList;
                                                if (_hasMen && !(_catKey in _values)) then {
                                                    // Strip mod prefix (e.g. "rhs_vehclass_infantry" -> "Infantry")
                                                    private _parts = [_catKey, "_"] call CBA_fnc_split;
                                                    private _catName = (_parts select (count _parts - 1)) call CBA_fnc_capitalize;
                                                    _options pushBack _catName;
                                                    _values  pushBack _catKey;
                                                };
                                            };
                                        } forEach (_sortedVehicles select 1);

                                        _selectedReinforceListOptions set [1,_options];
                                        _selectedReinforceListValues  set [1,_values];
                                    };
                                    case "Groups": {

                                        _options = ["<< Back"];
                                        _values = _options;
                                        _factions = _sortedGroups select 1;
                                        _options = _options + _factions;

                                        {

                                            if (_x != "<< Back") then {
                                                private _displayName = getText(configfile >> "CfgFactionClasses" >> _x >> "displayName");

                                                if (missionNamespace getVariable ["ALiVE_sup_player_resupply_debug", false]) then {["Set %1 to %2", _x, _displayName] call ALiVE_fnc_dump;};
                                                _options set [_foreachindex, _displayName];
                                                _values set [_foreachindex, _x];
                                            };

                                        } forEach _options;

                                        _selectedReinforceListOptions set [1,_options];
                                        _selectedReinforceListValues set [1,_values];

                                    };
                                };

                            };
                            case 1: {

                                _updateList = true;

                                if(_selectedReinforceListParents select 0 == "Groups") then {

                                    // selected a group faction
                                    // display categories

                                    _options = ["<< Back"];
                                    _values = _options;
                                    _categories = [_sortedGroups,_selectedValue] call ALIVE_fnc_hashGet;
                                    // Guard: faction key may not exist in sortedGroups (e.g. no CfgGroups entry)
                                    if (isNil "_categories" || {!(_categories isEqualType [])} || {count _categories < 2}) then {
                                        if (missionNamespace getVariable ["ALiVE_sup_player_resupply_debug", false]) then {["SUP_PR REINFORCE depth1 - no categories for faction '%1', skipping", _selectedValue] call ALiVE_fnc_dump;};
                                        _categories = [] call ALiVE_fnc_hashCreate;
                                    };
                                    _categories = _categories select 1;
                                    _options = _options + _categories;

                                    private ["_staticOptions"];

                                    // STATIC OPTIONS ARE BLACKLIST OPTIONS

                                    // attempt to get options by faction: the one being browsed, not the player's own. The list is by
                                    // CfgGroups folder, and some factions keep their groups in a folder of another name
                                    private _browsed = _selectedValue;
                                    if (!isNil "ALIVE_factionCustomMappings" && {!(_browsed in (ALIVE_factionDefaultResupplyGroupOptions select 1))}) then {
                                        private _owners = (ALIVE_factionCustomMappings select 1) select {
                                            ([[ALIVE_factionCustomMappings, _x] call ALIVE_fnc_hashGet, "GroupFactionName", ""] call ALIVE_fnc_hashGet) isEqualTo _browsed
                                        };
                                        if (_owners isNotEqualTo []) then { _browsed = [_owners select 0, _faction] select (_faction in _owners) };
                                    };
                                    _staticOptions = [ALIVE_factionDefaultResupplyGroupOptions,_browsed,[]] call ALIVE_fnc_hashGet;

                                    // if no options found for the faction use side options
                                    if(count _staticOptions == 0) then {
                                        _staticOptions = [ALIVE_sideDefaultResupplyGroupOptions,_side] call ALIVE_fnc_hashGet;
                                        ["Player Resupply", _browsed, "resupply group options", _side] call ALiVE_fnc_reportVanillaFallback;
                                    };

                                    // Collect at a hub takes the convoy's list: the table has no entry for it, and the missing list
                                    // emptied the whole level, << Back too (Jman, 30 Oct)
                                    _blacklistOptions = [_staticOptions, [_selectedDeliveryValue, "PR_STANDARD"] select (_selectedDeliveryValue == "PR_COLLECT"), []] call ALIVE_fnc_hashGet;
                                    if !(_blacklistOptions isEqualType []) then { _blacklistOptions = [] };

                                    _options = _options - _blacklistOptions;

                                    private _groupfaction = _faction;

                                    if(!isNil "ALIVE_factionCustomMappings") then {
                                        if(_groupfaction in (ALIVE_factionCustomMappings select 1)) then {
                                            private _customMappings = [ALIVE_factionCustomMappings, _groupfaction] call ALIVE_fnc_hashGet;
                                            _groupfaction = [_customMappings, "GroupFactionName"] call ALIVE_fnc_hashGet;
                                        };
                                    };

                                    {

                                        if (_x != "<< Back") then {
                                            // named from the faction being browsed, not the player's own (Jman, 30 Oct)
                                            private _displayName = getText(configFile >> "CfgGroups" >> _side >> _selectedValue >> _x >> "name");
                                            if (_displayName == "") then { _displayName = getText(configFile >> "CfgGroups" >> _side >> _groupFaction >> _x >> "name") };

                                            _options set [_foreachindex, _displayName];
                                            _values set [_foreachindex, _x];
                                        };

                                    } forEach _options;

                                    _selectedReinforceListOptions set [2,_options];
                                    _selectedReinforceListValues set [2,_values];

                                }else{

                                    // Individuals depth-1: user selected a vehicle category containing Man units.
                                    // List only the Man-type classnames from that category.

                                    _options = ["<< Back"];
                                    _values  = ["<< Back"];

                                    private _classList = [_sortedVehicles, _selectedValue] call ALIVE_fnc_hashGet;
                                    if (!isNil "_classList" && {_classList isEqualType []}) then {
                                        {
                                            if (_x isKindOf "Man") then {
                                                private _displayName = getText (configFile >> "CfgVehicles" >> _x >> "displayName");
                                                if (_displayName isEqualTo "") then { _displayName = _x; };
                                                _options pushBack _displayName;
                                                _values  pushBack _x;
                                            };
                                        } forEach _classList;
                                    };

                                    _selectedReinforceListOptions set [2,_options];
                                    _selectedReinforceListValues  set [2,_values];

                                }; // end else (Individuals)

                            }; // end if Groups/Individuals
                            case 2: {

                                if(_selectedReinforceListParents select 0 == "Groups") then {

                                    // selected a group category
                                    // display groups

                                    _updateList = true;

                                    _categories = [_sortedGroups,_selectedReinforceListParents select 1] call ALIVE_fnc_hashGet;
                                    _groups = [_categories,_selectedReinforceListParents select 2] call ALIVE_fnc_hashGet;

                                    // Guard: category or group key may not exist
                                    if (isNil "_groups" || {!(_groups isEqualType [])} || {count _groups < 3}) then {
                                        if (missionNamespace getVariable ["ALiVE_sup_player_resupply_debug", false]) then {["SUP_PR REINFORCE depth2 - no groups for category '%1' faction '%2', skipping", _selectedReinforceListParents select 2, _selectedReinforceListParents select 1] call ALiVE_fnc_dump;};
                                        _options = ["<< Back"];
                                        _values = ["<< Back"];
                                    } else {
                                        _options = ["<< Back"];
                                        _values = ["<< Back"];
                                        // groups with a boat in them are left out: a group is set down on land
                                        private _folder = _selectedReinforceListParents select 1;
                                        private _folders = [_folder];
                                        if (!isNil "ALIVE_factionCustomMappings" && {_folder in (ALIVE_factionCustomMappings select 1)}) then {
                                            _folders pushBackUnique ([[ALIVE_factionCustomMappings, _folder] call ALIVE_fnc_hashGet, "GroupFactionName", _folder] call ALIVE_fnc_hashGet);
                                        };
                                        private _category = _selectedReinforceListParents select 2;
                                        {
                                            private _group = _x;
                                            private _boat = false;
                                            {
                                                private _from = _x;
                                                {
                                                    if (("isClass _x && {getText (_x >> 'vehicle') isKindOf 'Ship'}" configClasses (configFile >> "CfgGroups" >> _from >> _x >> _category >> _group)) isNotEqualTo []) then { _boat = true };
                                                } forEach _folders;
                                            } forEach ["West", "East", "Indep"];
                                            if (!_boat) then {
                                                _values pushBack _group;
                                                _options pushBack ((_groups select 2) select _forEachIndex);
                                            };
                                        } forEach (_groups select 1);
                                    };

                                    _selectedReinforceListOptions set [3,_options];
                                    _selectedReinforceListValues set [3,_values];

                                }else{

                                    // a soldier: picked out for Add
                                    if (_selectedValue isEqualTo "<< Back") exitWith {};
                                    [_logic, "pendingAdd", [PRTablet_CTRL_ReinforceList, _selectedIndex, _reinforceList lbText _selectedIndex, "REINFORCE", _selectedValue, +_selectedReinforceListParents]] call MAINCLASS;

                                };

                            };
                            case 3: {

                                // a group: picked out for Add
                                if (_selectedValue isEqualTo "<< Back") exitWith {};
                                [_logic, "pendingAdd", [PRTablet_CTRL_ReinforceList, _selectedIndex, _reinforceList lbText _selectedIndex, "REINFORCE", _selectedValue, +_selectedReinforceListParents]] call MAINCLASS;

                            };
                        };

                        if(_updateList) then {

                            // update the list options based
                            // on the last selection

                            _selectedReinforceListDepth = _selectedReinforceListDepth + 1;

                            [_logic,"selectedReinforceListDepth",_selectedReinforceListDepth] call MAINCLASS;
                            [_logic,"selectedReinforceListOptions",_selectedReinforceListOptions] call MAINCLASS;
                            [_logic,"selectedReinforceListValues",_selectedReinforceListValues] call MAINCLASS;
                            
                            
                            // Fix for empty options! 
                            private _listFix = _reinforceList;
                            lbClear _listFix;
                            {
                            	private _indx = _listFix lbAdd format["%1", _x];
                            	if (_indx > 0) then {
                            		if (_options select _indx == "") then {
                            			_options set [_indx, (_values select _indx)];
                            		};
                            	};
                            } forEach _options;
                            
                            _options = _selectedReinforceListOptions select _selectedReinforceListDepth;
                            _values = _selectedReinforceListValues select _selectedReinforceListDepth;

                            lbClear _reinforceList;

                            {
                                private _index = _reinforceList lbAdd format["%1", _x];

                                if (_index > 0) then {
                                    private _tooltip = "";

                                    // Groups
                                    if (_selectedReinforceListDepth == 3) then {
                                        // the row's own class: the rows are filtered, so a row is no index into the category
                                        _tooltip = _values param [_index, ""];
                                    } else {
                                        // Individuals
                                        if (_selectedReinforceListDepth == 2 && _selectedReinforceListParents select 0 == "Individuals") then {
                                            private _vehicleClasses = [_sortedVehicles, _selectedValue] call ALIVE_fnc_hashGet;
                                            _tooltip = _vehicleClasses select (_index - 1);
                                        };

                                        if (_selectedReinforceListDepth == 2 && _selectedReinforceListParents select 0 == "Groups") then { 
                                           _tooltip = _values param [_index, ""];
                                        };
                                        
                                    };

                                    _reinforceList lbSetTooltip [_index, _tooltip];
                                };
                            } forEach _options;

                        };

                    };

                };

                case "PAYLOAD_LIST_SELECT": {

                    // user selects one of the payload items

                    private ["_payloadList","_selectedIndex","_payloadListOptions","_payloadListValues","_selectedOption","_selectedValue"];

                    _payloadList = _args select 0 select 0;
                    _selectedIndex = _args select 0 select 1;
                    _payloadListOptions = [_logic,"payloadListOptions"] call MAINCLASS;
                    _payloadListValues = [_logic,"payloadListValues"] call MAINCLASS;
                    // no row (the list was cleared after a Remove)
                    if (_selectedIndex < 0 || {_selectedIndex >= count _payloadListValues}) exitWith {};

                    _selectedOption = _payloadListOptions select _selectedIndex;
                    _selectedValue = _payloadListValues select _selectedIndex;

                    [_logic,"payloadListIndex",_selectedIndex] call MAINCLASS;
                    [_logic,"payloadListValue",_selectedValue] call MAINCLASS;


                    // enable delete button

                    private ["_payloadDeleteButton"];

                    _payloadDeleteButton = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadDelete);
                    _payloadDeleteButton ctrlShow true;
                    _payloadDeleteButton ctrlSetEventHandler ["MouseButtonClick", "['PAYLOAD_DELETE_CLICK',[_this]] call ALIVE_fnc_PRTabletOnAction"];

                    // populate info text

                    private ["_payloadInfoText","_payloadInfo","_payloadOption","_payloadType","_payloadOptionsCombo","_payloadComboValues"];

                    _payloadOptionsCombo = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadOptions);
                    _payloadOptionsCombo ctrlShow false;

                    _payloadComboValues = [_logic,"payloadComboValues"] call MAINCLASS;

                    _payloadInfoText = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadInfo);
                    _payloadInfo = _selectedValue select 1;
                    _payloadOption = _selectedValue select 2;
                    _payloadType = _payloadInfo select 0;

                    // [">>>>>>>>>> %1 %2 %3", _payloadInfo, _payloadOption, _payloadType] call ALiVE_fnc_dump;

                    private ["_displayName","_vehsize","_weight","_class"];

                    if (_payloadType != "Groups") then {

                        _class = _selectedValue select 0;
                        _displayName = [(configFile >> "CfgVehicles" >> _class >> "displayName")] call ALiVE_fnc_getConfigValue;
                        _vehsize = [(configFile >> "CfgVehicles" >> _class >> "mapSize")] call ALiVE_fnc_getConfigValue;
                        _weight = [_class] call ALIVE_fnc_getObjectWeight;
                        _faction = [(configFile >> "CfgVehicles" >> _class >> "faction")] call ALiVE_fnc_getConfigValue;
                        _faction = [((_faction call ALiVE_fnc_configGetFactionClass) >> "displayname")] call ALiVE_fnc_getConfigValue;
                        _side = [[[(configFile >> "CfgVehicles" >> _class >> "side")] call ALiVE_fnc_getConfigValue] call ALIVE_fnc_sideNumberToText] call ALIVE_fnc_sideTextToLong;
                    };

                    disableSerialization;

                    switch(_payloadType) do {
                        case "Vehicles":{
                            _payloadInfoText ctrlSetText format["Empty vehicle: %1, Size: %2m, Weight: %3kg", _displayName, _vehsize, _weight];
                        };
                        case "Defence Stores":{
                            _payloadInfoText ctrlSetText format["Defence Stores: %1, Size: %2m, Weight: %3kg", _displayName, _vehsize, _weight];
                        };
                        case "Combat Supplies":{
                            _payloadInfoText ctrlSetText format["Combat Supplies: %1, Size: %2m, Weight: %3kg", _displayName, _vehsize, _weight];
                        };
                        case "Individuals":{
                            _payloadInfoText ctrlSetText format["Individual Reinforcements: %1, Faction: %2, Side: %3", _displayName, _faction, _side];

                            // enable the options combo

                            _payloadOptionsCombo ctrlShow true;

                            _payloadOptionsCombo lbSetCurSel (_payloadComboValues find _payloadOption);

                        };
                        case "Groups":{
                            _payloadInfoText ctrlSetText format["Group Reinforcements:"];

                            // enable the options combo

                            _payloadOptionsCombo ctrlShow true;

                            _payloadOptionsCombo lbSetCurSel (_payloadComboValues find _payloadOption);


                        };
                    };

                };

                case "PAYLOAD_DELETE_CLICK": {

                    // delete selected option
                    // from the payload list

                    private ["_payloadDeleteButton","_payloadList","_selectedIndex","_payloadListOptions","_payloadListValues","_delete"];

                    _payloadDeleteButton = _args select 0 select 0;
                    _payloadList = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadList);
                    _selectedIndex = lbCurSel _payloadList;
                    _payloadListOptions = [_logic,"payloadListOptions"] call MAINCLASS;
                    _payloadListValues = [_logic,"payloadListValues"] call MAINCLASS;
                    // Remove with nothing highlighted does nothing
                    if (_selectedIndex < 0 || {_selectedIndex >= count _payloadListValues}) exitWith {};

                    _payloadListOptions set [_selectedIndex,"del"];
                    _payloadListValues set [_selectedIndex,"del"];

                    _delete = ["del"];

                    _payloadListOptions = _payloadListOptions - _delete;
                    _payloadListValues = _payloadListValues - _delete;

                    [_logic,"payloadListOptions",_payloadListOptions] call MAINCLASS;
                    [_logic,"payloadListValues",_payloadListValues] call MAINCLASS;

                    _payloadList lbDelete _selectedIndex;

                    // nothing is highlighted after a Remove, so the next Remove needs a fresh pick
                    _payloadList lbSetCurSel -1;
                    (PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadInfo)) ctrlSetText "";
                    (PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadOptions)) ctrlShow false;

                    [_logic,"payloadUpdated"] call MAINCLASS;

                };

                case "PAYLOAD_COMBO_SELECT": {

                    // a group or individuals options
                    // have been set update the values
                    // of the item

                    private ["_payloadOptionsCombo","_selectedIndex","_payloadComboOptions","_payloadComboValues","_selectedOption","_selectedValue"];

                    _payloadOptionsCombo = _args select 0 select 0;
                    _selectedIndex = _args select 0 select 1;
                    _payloadComboOptions = [_logic,"payloadComboOptions"] call MAINCLASS;
                    _payloadComboValues = [_logic,"payloadComboValues"] call MAINCLASS;

                    _selectedOption = _payloadComboOptions select _selectedIndex;
                    _selectedValue = _payloadComboValues select _selectedIndex;

                    private ["_payloadList","_selectedPayloadIndex","_payloadListOptions","_payloadListValues","_selectedPayloadItem","_selectedPayloadValue"];

                    _payloadList = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadList);
                    _selectedPayloadIndex = lbCurSel _payloadList;
                    _payloadListOptions = [_logic,"payloadListOptions"] call MAINCLASS;
                    _payloadListValues = [_logic,"payloadListValues"] call MAINCLASS;

                    _selectedPayloadItem = _payloadListOptions select _selectedPayloadIndex;
                    _selectedPayloadValue = _payloadListValues select _selectedPayloadIndex;

                    _selectedPayloadValue set [2,_selectedValue];


                };

                case "MAP_CLICK": {

                    // on map click, clear existing
                    // markers, create a marker with
                    // details of the delivery type

                    private ["_button","_posX","_posY","_map","_position","_markers","_marker","_markerLabel","_selectedDeliveryValue"];

                    _button = _args select 0 select 1;
                    _posX = _args select 0 select 2;
                    _posY = _args select 0 select 3;

                    if(_button == 0) then {

                        _markers = [_logic,"marker"] call MAINCLASS;
                        _selectedDeliveryValue = [_logic,"selectedDeliveryListValue"] call MAINCLASS;

                        if(count _markers > 0) then {
                            deleteMarkerLocal (_markers select 0);
                        };

                        _map = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_Map);

                        _position = _map ctrlMapScreenToWorld [_posX, _posY];
                        // the mission's set-down spot near the click, if it has one (Set Down At)
                        _position = [_logic, "setDownAt", _position] call MAINCLASS;

                        ctrlMapAnimClear _map;
                        _map ctrlMapAnimAdd [0.5, ctrlMapScale _map, _position];
                        ctrlMapAnimCommit _map;

                        switch(_selectedDeliveryValue) do {
                            case "PR_AIRDROP": {
                                _markerLabel = "Air Drop";
                            };
                            case "PR_HELI_INSERT": {
                                _markerLabel = "Heli Insert";
                            };
                            case "PR_STANDARD": {
                                _markerLabel = "Convoy";
                            };
                        };

                        _marker = createMarkerLocal [format["%1%2",MTEMPLATE,"marker"],_position];
                        _marker setMarkerAlphaLocal 1;
                        _marker setMarkerTextLocal _markerLabel;
                        ["pin", [_marker, "hd_End_noShadow", "routeEnd", markerColor _marker]] call ALiVE_fnc_mapPins;

                        [_logic,"marker",[_marker]] call MAINCLASS;
                        [_logic,"destination",_position] call MAINCLASS;

                    };

                };

                case "MAP_CLICK_NULL": {

                    // map click on status
                    // do nothing

                };

                case "PAYLOAD_REQUEST_CLICK": {

                    // payload requested
                    // if the payload and map marker
                    // are correct send the event
                    // if not output warning message

                    private ["_markers","_payloadReady","_status"];

                    _markers = [_logic,"marker"] call MAINCLASS;
                    _payloadReady = [_logic,"payloadReady"] call MAINCLASS;
                    _audio = [_logic,"pr_audio"] call MAINCLASS;

                    _status = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadStatus);

                    // Collect at a Hub needs no map point: the player stands at the hub, and must be let in there.
                    // The server asks the same again before anything is made.
                    private _collectHub = objNull;
                    if (([_logic,"selectedDeliveryListValue"] call MAINCLASS) == "PR_COLLECT") then {
                        _collectHub = ["nearHub", [player]] call ALIVE_fnc_hub;
                        _markers = [];
                        if (isNull _collectHub) exitWith {
                            _status ctrlSetText localize "STR_ALIVE_HUB_STAND_AT";
                            _status ctrlSetTextColor [0.729,0.216,0.235,1];
                        };
                        if !(["mayCollect", [player, _collectHub]] call ALIVE_fnc_hub) exitWith {
                            _status ctrlSetText localize "STR_ALIVE_HUB_NOT_ALLOWED";
                            _status ctrlSetTextColor [0.729,0.216,0.235,1];
                            _collectHub = objNull;
                        };
                        // boats picked at another hub, or away from one
                        if ((([_logic,"payloadListValues"] call MAINCLASS) findIf { (_x select 0) isKindOf "Ship" }) > -1 && {!([_logic, "hubWater", _collectHub] call MAINCLASS)}) exitWith {
                            _status ctrlSetText format [localize "STR_ALIVE_HUB_NO_WATER", ["boatRange"] call ALIVE_fnc_hub];
                            _status ctrlSetTextColor [0.729,0.216,0.235,1];
                            _collectHub = objNull;
                        };
                        private _airMax = ["airLimit"] call ALIVE_fnc_hub;
                        if (({ ((_x select 1) param [0, ""]) isEqualTo "Vehicles" && {(_x select 0) isKindOf "Air"} } count ([_logic,"payloadListValues"] call MAINCLASS)) > _airMax) exitWith {
                            _status ctrlSetText format [localize "STR_ALIVE_HUB_AIR_LIMIT", _airMax];
                            _status ctrlSetTextColor [0.729,0.216,0.235,1];
                            _collectHub = objNull;
                        };
                        _markers = [_collectHub];
                        [_logic,"destination",getPosATL _collectHub] call MAINCLASS;
                    };

                    if(count _markers > 0) then {

                        if(_payloadReady) then {

                            _status ctrlSetText localize "STR_ALIVE_PR_UI_SENDING";
                            _status ctrlSetTextColor [0.384,0.439,0.341,1];

                            // prepare the payload

                            private ["_side","_faction","_destination","_deliveryType","_selectedDeliveryValue","_payloadListValues","_emptyVehicles",
                            "_payload","_staticIndividuals","_joinIndividuals","_reinforceIndividuals","_staticGroups","_joinGroups",
                            "_reinforceGroups","_payloadClass","_payloadInfo","_payloadType","_payloadOrders","_requestID","_forceMakeup",
                            "_event","_eventID","_playerID"];

                            _side = [_logic,"side"] call MAINCLASS;
                            _faction = [_logic,"faction"] call MAINCLASS;
                            _destination = [_logic,"destination"] call MAINCLASS;
                            _deliveryType = [_logic,"selectedDeliveryListValue"] call MAINCLASS;
                            _payloadListValues = [_logic,"payloadListValues"] call MAINCLASS;

                            _emptyVehicles = [];
                            _payload = [];
                            _staticIndividuals = [];
                            _joinIndividuals = [];
                            _reinforceIndividuals = [];
                            _staticGroups = [];
                            _joinGroups = [];
                            _reinforceGroups = [];

                            {
                                _payloadClass = _x select 0;
                                _payloadInfo = _x select 1;
                                _payloadType = _payloadInfo select 0;

                                private ["_faction","_vehicleType","_customMappings","_groups","_groupNames"];

                                _faction = _payloadInfo select 1;

                                // hacks for RHS support..
                                // ------------------------------------------------------------------------

                                if!([_faction, "rhs_"] call CBA_fnc_find == -1) then {

                                    if(_payloadType == "Vehicles") then {

                                        _vehicleType = _payloadInfo select 1;
                                        switch(_vehicleType) do {
                                            case "rhs_vehclass_car":{
                                                _payloadInfo set [1,"Car"];
                                            };
                                            case "rhs_vehclass_truck":{
                                                _payloadInfo set [1,"Car"];
                                            };
                                            case "rhs_vehclass_ifv":{
                                                _payloadInfo set [1,"Armored"];
                                            };
                                            case "rhs_vehclass_apc":{
                                                _payloadInfo set [1,"Armored"];
                                            };
                                            case "rhs_vehclass_tank":{
                                                _payloadInfo set [1,"Armored"];
                                            };
                                            case "rhs_vehclass_helicopter":{
                                                _payloadInfo set [1,"Air"];
                                            };
                                        };

                                    };

                                    // Only nine of the factions this branch fires for have custom mappings recorded,
                                    // and the branch fires for every faction whose name carries the mod prefix. Asking
                                    // about one of the others answers with nothing, and the very next line hands that
                                    // nothing back as the thing to look inside, which stops the request being built at
                                    // all: no acknowledgement, and the resupply simply never turns up. Tested for the
                                    // same way the same lookup is tested further up this file.
                                    if(_payloadType == "Groups"
                                        && {!isNil "ALIVE_factionCustomMappings"}
                                        && {_faction in (ALIVE_factionCustomMappings select 1)}) then {

                                        _customMappings = [ALIVE_factionCustomMappings, _faction] call ALIVE_fnc_hashGet;
                                        // a mapping need not list its groups by name, and with no default the loop below threw a script error
                                        _groups = [_customMappings, "Groups", [] call ALIVE_fnc_hashCreate] call ALIVE_fnc_hashGet;

                                        //_groups call ALIVE_fnc_inspectHash;

                                        {
                                            _groupNames = [_groups, _x] call ALIVE_fnc_hashGet;


                                            //_groupNames call ALIVE_fnc_inspectArray;

                                            if(_payloadClass in _groupNames) then {
                                                _payloadInfo set [2,_x];
                                            };
                                        } forEach (_groups select 1);

                                    };

                                };

                                // end hacks for RHS support..
                                // ------------------------------------------------------------------------

                                switch(_payloadType) do {
                                    case "Vehicles":{
                                        _emptyVehicles pushback [_payloadClass,_payloadInfo];
                                    };
                                    case "Defence Stores":{
                                        _payload pushback _payloadClass;
                                    };
                                    case "Combat Supplies":{
                                        _payload pushback _payloadClass;
                                    };
                                    case "Individuals":{
                                        _payloadOrders = _x select 2;
                                        switch(_payloadOrders) do {
                                            case "Join":{
                                                _joinIndividuals pushback [_payloadClass,_payloadInfo];
                                            };
                                            case "Static":{
                                                _staticIndividuals pushback [_payloadClass,_payloadInfo];
                                            };
                                            case "Reinforce":{
                                                _reinforceIndividuals pushback [_payloadClass,_payloadInfo];
                                            };
                                        };
                                    };
                                    case "Groups":{
                                        _payloadOrders = _x select 2;
                                        switch(_payloadOrders) do {
                                            case "Join":{
                                                _joinGroups pushback [_payloadClass,_payloadInfo];
                                            };
                                            case "Static":{
                                                _staticGroups pushback [_payloadClass,_payloadInfo];
                                            };
                                            case "Reinforce":{
                                                _reinforceGroups pushback [_payloadClass,_payloadInfo];
                                            };
                                        };
                                    };
                                };

                            } forEach _payloadListValues;

                            _requestID = floor(time);

                            _forceMakeup = [_requestID,_payload,_emptyVehicles,_staticIndividuals,_joinIndividuals,_reinforceIndividuals,_staticGroups,_joinGroups,_reinforceGroups];

                            // the crates already near the destination get no Supplies marker when this request arrives (#1091)
                            [_logic, "noteCratesBefore", [_requestID, _destination]] call MAINCLASS;

                            // send the event

                            _playerID = getPlayerUID player;

                            _event = ['LOGCOM_REQUEST', [_destination,_faction,_side,_forceMakeup,_deliveryType,_playerID] + ([[], [_collectHub call BIS_fnc_netId]] select (_deliveryType == "PR_COLLECT")),"PR"] call ALIVE_fnc_event;

                            if(isServer) then {
                                [ALIVE_eventLog, "addEvent",_event] call ALIVE_fnc_eventLog;
                            }else{
                                [[_event],"ALIVE_fnc_addEventToServer",false,false] spawn BIS_fnc_MP;
                            };

                            // display radio message

                            private ["_side","_sideObject","_callSignPlayer","_radioMessage","_radioBroadcast"];


                            if (_audio) then {

                                player kbTell [ALIVE_PR_HQ, "ALIVE_PR_protocol", "Drop_Request", "GROUP"];
                                [groupId group player, "Requesting logistics support at the supplied location"] call ALIVE_fnc_radioLog;

                            } else {

                                _side = [_logic,"side"] call MAINCLASS;
                                _sideObject = [_side] call ALIVE_fnc_sideTextToObject;

                                private _HQ = switch (_sideObject) do {
                                    case WEST: {
                                        "BLU"
                                    };
                                    case EAST: {
                                        "OPF"
                                    };
                                    case RESISTANCE: {
                                        "IND"
                                    };
                                    default {
                                        "HQ"
                                    };
                                };

                                _callSignPlayer = format ["%1", group player];

                                _radioMessage = "Requesting logistics support at the supplied location";

                                _radioBroadcast = [player,_radioMessage,"side",_sideObject,true,false,true,false,_HQ];

                                [_radioBroadcast,"ALIVE_fnc_radioBroadcast",true,false] spawn BIS_fnc_MP;
                            };

                            // Reset after a succesful request
                            [_logic,"resetRequest"] call MAINCLASS;
                        }else{
                            _status ctrlSetText localize "STR_ALIVE_PR_UI_REFUSED";
                            _status ctrlSetTextColor [0.729,0.216,0.235,1];
                        };

                    }else{
                        // a Collect turned down above has said why already
                        if (([_logic,"selectedDeliveryListValue"] call MAINCLASS) != "PR_COLLECT") then {
                            _status ctrlSetText localize "STR_ALIVE_PR_UI_SELECT_DEST";
                            _status ctrlSetTextColor [0.729,0.216,0.235,1];
                        };
                    };

                };

                case "SHOW_STATUS_CLICK": {

                    private ["_side","_faction","_requestID","_playerID","_event"];

                    _side = [_logic,"side"] call MAINCLASS;
                    _faction = [_logic,"faction"] call MAINCLASS;
                    _requestID = floor(time);
                    _playerID = getPlayerUID player;

                    _event = ['LOGCOM_STATUS_REQUEST', [_faction,_side,_requestID,_playerID],"PR"] call ALIVE_fnc_event;

                    if(isServer) then {
                        [ALIVE_eventLog, "addEvent",_event] call ALIVE_fnc_eventLog;
                    }else{
                        [[_event],"ALIVE_fnc_addEventToServer",false,false] spawn BIS_fnc_MP;
                    };

                    // set the interface state and launch the status refresh poller

                    [_logic,"showStatus"] call MAINCLASS;

                    // Poll every 15 s while the status screen is showing.
                    // Stops automatically when the player navigates back to the request screen.
                    [_logic] spawn {
                        private _statusLogic = _this select 0;
                        // Stops when the tablet closes too: reopening on the status screen starts a new one.
                        while { [_statusLogic,"state"] call MAINCLASS == "REQUEST_SENT" && {!isNull (findDisplay PRTablet_CTRL_MainDisplay)} } do {
                            sleep 15;
                            if ([_statusLogic,"state"] call MAINCLASS != "REQUEST_SENT" || {isNull (findDisplay PRTablet_CTRL_MainDisplay)}) exitWith {};
                            private _side     = [_statusLogic,"side"]    call MAINCLASS;
                            private _faction  = [_statusLogic,"faction"] call MAINCLASS;
                            private _playerID = getPlayerUID player;
                            private _requestID = floor(time);
                            private _pollEvent = ['LOGCOM_STATUS_REQUEST', [_faction,_side,_requestID,_playerID],"PR"] call ALIVE_fnc_event;
                            if(isServer) then {
                                [ALIVE_eventLog, "addEvent",_pollEvent] call ALIVE_fnc_eventLog;
                            }else{
                                [[_pollEvent],"ALIVE_fnc_addEventToServer",false,false] spawn BIS_fnc_MP;
                            };
                            if (missionNamespace getVariable ["ALiVE_sup_player_resupply_debug", false]) then {["SUP_PR - status auto-refresh fired"] call ALiVE_fnc_dump;};
                        };
                    };

                };

                case "SHOW_REQUEST_CLICK": {

                    // Leaving the status screen says so, which ends its 15 s refresh. Left on the
                    // status state, every refresh drew the status list over the request screen.
                    [_logic,"state","RESET"] call MAINCLASS;

                    // set the interface state

                    [_logic,"showRequest"] call MAINCLASS;

                };

                case "STATUS_LIST_SELECT": {

                    // user selects one of the payload items

                    private ["_statusList","_statusIndex","_statusListOptions","_statusListValues","_selectedOption","_selectedValue"];

                    _statusList = _args select 0 select 0;
                    _statusIndex = _args select 0 select 1;
                    _statusListOptions = [_logic,"statusListOptions"] call MAINCLASS;
                    _statusListValues = [_logic,"statusListValues"] call MAINCLASS;

                    _selectedOption = _statusListOptions select _statusIndex;
                    _selectedValue = _statusListValues select _statusIndex;

                    [_logic,"statusListIndex",_selectedIndex] call MAINCLASS;
                    [_logic,"statusListValue",_selectedValue] call MAINCLASS;

                    // enable delete button

                    private ["_payloadType","_payloadStatusButtonL1","_payloadStatusButtonR1"];

                    _payloadType = _selectedOption select 0;

                    _payloadStatusButtonL1 = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_ButtonL1);
                    _payloadStatusButtonL1 ctrlSetText localize "STR_ALIVE_PR_UI_CANCEL_REQUEST";
                    _payloadStatusButtonL1 ctrlShow true;
                    _payloadStatusButtonL1 ctrlSetEventHandler ["MouseButtonClick", "['STATUS_CANCEL_CLICK',[_this]] call ALIVE_fnc_PRTabletOnAction"];

                    if(_payloadType == 'PR_STANDARD' || _payloadType == 'PR_HELI_INSERT') then {

                        _payloadStatusButtonR1 = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_ButtonR1);
                        _payloadStatusButtonR1 ctrlSetText localize "STR_ALIVE_PR_UI_SHOW_DETAILS";
                        _payloadStatusButtonR1 ctrlShow true;
                        _payloadStatusButtonR1 ctrlSetEventHandler ["MouseButtonClick", "['STATUS_DETAILS_SHOW',[_this]] call ALIVE_fnc_PRTabletOnAction"];

                    };

                };

                case "STATUS_CANCEL_CLICK": {

                    private ["_statusListOptions","_statusListIndex","_statusListValue","_selectedOption"];

                    _statusListOptions = [_logic,"statusListOptions"] call MAINCLASS;

                    _statusListIndex = [_logic,"statusListIndex"] call MAINCLASS;
                    _statusListValue = [_logic,"statusListValue"] call MAINCLASS;

                    _selectedOption = _statusListOptions select _statusListIndex;

                    private ["_selectedRequestID","_side","_faction","_requestID","_playerID","_event"];

                    _selectedRequestID = _selectedOption select 1;

                    _side = [_logic,"side"] call MAINCLASS;
                    _faction = [_logic,"faction"] call MAINCLASS;
                    _requestID = floor(time);
                    _playerID = getPlayerUID player;

                    _event = ['LOGCOM_CANCEL_REQUEST', [_faction,_side,_requestID,_playerID,_selectedRequestID],"PR"] call ALIVE_fnc_event;

                    if(isServer) then {
                        [ALIVE_eventLog, "addEvent",_event] call ALIVE_fnc_eventLog;
                    }else{
                        [[_event],"ALIVE_fnc_addEventToServer",false,false] spawn BIS_fnc_MP;
                    };

                };

                case "STATUS_DETAILS_SHOW": {

                    private ["_statusListOptions","_statusListIndex","_statusListValue","_selectedOption"];

                    _statusListOptions = [_logic,"statusListOptions"] call MAINCLASS;

                    _statusListIndex = [_logic,"statusListIndex"] call MAINCLASS;
                    _statusListValue = [_logic,"statusListValue"] call MAINCLASS;

                    _selectedOption = _statusListOptions select _statusListIndex;

                    private ["_positions","_payloadStatusButtonL1","_payloadStatusButtonR1","_payloadStatusMap","_markers","_marker"];

                    _positions = _selectedOption select 3;

                    _payloadStatusButtonL1 = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_ButtonL1);
                    _payloadStatusButtonL1 ctrlShow false;

                    _payloadStatusButtonR1 = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_ButtonR1);
                    _payloadStatusButtonR1 ctrlSetText localize "STR_ALIVE_PR_UI_HIDE_DETAILS";
                    _payloadStatusButtonR1 ctrlShow true;
                    _payloadStatusButtonR1 ctrlSetEventHandler ["MouseButtonClick", "['STATUS_DETAILS_HIDE',[_this]] call ALIVE_fnc_PRTabletOnAction"];

                    _payloadStatusMap = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_StatusMap);
                    _payloadStatusMap ctrlShow true;

                    if(count _positions > 0) then {

                        _position = _positions select 0;

                        ctrlMapAnimClear _payloadStatusMap;
                        _payloadStatusMap ctrlMapAnimAdd [0.5, ctrlMapScale _payloadStatusMap, _position];
                        ctrlMapAnimCommit _payloadStatusMap;

                        _markers = [];

                        _marker = createMarkerLocal ["PR_STATUS_M1", _position];
                        _marker setMarkerShapeLocal "Icon";
                        _marker setMarkerSizeLocal [0.75, 0.75];
                        ["pin", [_marker, "mil_dot_noShadow", "supplyRequest", "ColorYellow"]] call ALiVE_fnc_mapPins;
                        _marker setMarkerTextLocal "Request Location";
                        _markers pushback _marker;

                        _marker = createMarkerLocal ["PR_STATUS_M2", _position];
                        _marker setMarkerShape "Ellipse";
                        _marker setMarkerSize [150, 150];
                        _marker setMarkerColor "ColorYellow";
                        _marker setMarkerAlpha 0.5;
                        _markers pushback _marker;

                        [_logic,"statusMarker",_markers] call MAINCLASS;

                    };

                };

                case "STATUS_DETAILS_HIDE": {

                    private ["_statusMarker","_payloadStatusButtonL1","_payloadStatusButtonR1","_payloadStatusMap"];

                    _statusMarker = [_logic,"statusMarker"] call MAINCLASS;

                    if(count _statusMarker > 0) then {
                        {
                            deleteMarkerLocal _x;
                        } foreach _statusMarker;
                    };

                    [_logic,"statusMarker",[]] call MAINCLASS;

                    _payloadStatusButtonL1 = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_ButtonL1);
                    _payloadStatusButtonL1 ctrlShow true;

                    _payloadStatusButtonR1 = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_ButtonR1);
                    _payloadStatusButtonR1 ctrlSetText localize "STR_ALIVE_PR_UI_SHOW_DETAILS";
                    _payloadStatusButtonR1 ctrlShow true;
                    _payloadStatusButtonR1 ctrlSetEventHandler ["MouseButtonClick", "['STATUS_DETAILS_SHOW',[_this]] call ALIVE_fnc_PRTabletOnAction"];

                    _payloadStatusMap = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_StatusMap);
                    _payloadStatusMap ctrlShow false;

                };

            };

            // whatever the action filled the lists with, each row gets its picture
            [_logic, "decorateLists", [_action, _args]] call MAINCLASS;

        };

    };

    // A picture on every row of the Supply, Reinforce and Payload lists, and a preview of the item
    // last added or picked in the payload, shown only on the request screen with the map
    case "decorateLists": {
        if (!hasInterface || {isNull (findDisplay PRTablet_CTRL_MainDisplay)}) exitWith {};
        _args params [["_action", ""], ["_actionArgs", []]];
        private _sideName = switch ([_logic, "side"] call MAINCLASS) do { case "EAST": {"East"}; case "GUER": {"Indep"}; case "CIV": {"Civilian"}; default {"West"} };

        // [row picture, preview picture] for a list value: a vehicle or soldier class, or a group
        // named under [Groups, faction, category]
        private _pictures = {
            params [["_value", ""], ["_parents", []]];
            private _result = ["", ""];
            if (_value isEqualType "" && {_value != ""}) then {
                private _cfg = configFile >> "CfgVehicles" >> _value;
                if (isClass _cfg && {getNumber (_cfg >> "scope") >= 1}) then {
                    // a soldier's role icon; anything else its editor picture, the thumbnail the preview shows
                    // (Jman, 30 Oct), else its picture. Never the plain object icon, a white square in the list.
                    // Checked once a class, so a mod's missing file isn't asked for on every draw.
                    private _rowCache = missionNamespace getVariable "ALiVE_PR_rowPictures";
                    if (isNil "_rowCache") then { _rowCache = createHashMap; ALiVE_PR_rowPictures = _rowCache };
                    private _row = _rowCache get _value;
                    if (isNil "_row") then {
                        _row = "";
                        if (_value isKindOf "Man") then {
                            _row = getText (_cfg >> "icon");
                            if (isText (configFile >> "CfgVehicleIcons" >> _row)) then { _row = getText (configFile >> "CfgVehicleIcons" >> _row) };
                            if !("\" in _row) then { _row = "" };
                        } else {
                            private _exists = { params ["_f"]; _f != "" && {fileExists _f || {fileExists (_f + ".paa")}} };
                            {
                                if (_row == "" && {"\" in _x} && {[_x] call _exists}) then { _row = _x };
                            } forEach [getText (_cfg >> "editorPreview"), getText (_cfg >> "picture")];
                        };
                        _rowCache set [_value, _row];
                    };
                    _result = [_row, getText (_cfg >> "editorPreview")];
                } else {
                    if (_parents isEqualType [] && {count _parents > 2} && {(_parents select 0) isEqualTo "Groups"}) then {
                        private _group = configFile >> "CfgGroups" >> _sideName >> (_parents select 1) >> (_parents select 2) >> _value;
                        if (isClass _group) then {
                            // the group's map marker, and its leader's picture for the preview
                            private _icon = getText (_group >> "icon");
                            private _units = "isClass _x" configClasses _group;
                            private _leader = if (_units isEqualTo []) then { "" } else { getText ((_units select 0) >> "vehicle") };
                            if !("\" in _icon) then {
                                _icon = getText (configFile >> "CfgVehicles" >> _leader >> "icon");
                                if (isText (configFile >> "CfgVehicleIcons" >> _icon)) then { _icon = getText (configFile >> "CfgVehicleIcons" >> _icon) };
                            };
                            _result = [["", _icon] select ("\" in _icon), getText (configFile >> "CfgVehicles" >> _leader >> "editorPreview")];
                        };
                    };
                };
            };
            _result
        };

        private _listsChanged = !(_action in ["MAP_CLICK", "MAP_CLICK_NULL", "PAYLOAD_LIST_SELECT", "PAYLOAD_COMBO_SELECT", "STATUS_LIST_SELECT", "STATUS_DETAILS_SHOW", "STATUS_DETAILS_HIDE", "STATUS_CANCEL_CLICK"]);
        if (_listsChanged) then {
            {
                _x params ["_idc", "_valuesKey", "_depthKey", "_parentsKey"];
                private _ctrl = (findDisplay PRTablet_CTRL_MainDisplay) displayCtrl _idc;
                private _all = [_logic, _valuesKey] call MAINCLASS;
                private _depth = [_logic, _depthKey] call MAINCLASS;
                private _parents = [_logic, _parentsKey] call MAINCLASS;
                if (isNil "_parents") then { _parents = [] };
                private _values = [];
                if (!isNil "_all" && {_all isEqualType []} && {!isNil "_depth"} && {_depth isEqualType 0} && {_depth >= 0} && {_depth < count _all}) then { _values = _all select _depth };
                if !(_values isEqualType []) then { _values = [] };
                // a list showing something other than its values (the loading line) keeps no pictures
                private _match = (lbSize _ctrl) == count _values;
                for "_i" from 0 to (lbSize _ctrl - 1) do {
                    if (_match) then { _ctrl lbSetPicture [_i, ([_values select _i, _parents] call _pictures) select 0] } else { _ctrl lbSetPicture [_i, ""] };
                };
            } forEach [
                [PRTablet_CTRL_SupplyList, "selectedSupplyListValues", "selectedSupplyListDepth", "selectedSupplyListParents"],
                [PRTablet_CTRL_ReinforceList, "selectedReinforceListValues", "selectedReinforceListDepth", "selectedReinforceListParents"]
            ];
        };

        // the payload's entries are [value, the parents it was picked under, ...]
        private _payload = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadList);
        private _entries = [_logic, "payloadListValues"] call MAINCLASS;
        if (isNil "_entries" || {!(_entries isEqualType [])}) then { _entries = [] };
        private _entryPictures = { if (_this isEqualType []) then { [_this param [0, ""], _this param [1, []]] call _pictures } else { ["", ""] } };
        if (_listsChanged) then {
            for "_i" from 0 to ((lbSize _payload) min (count _entries)) - 1 do {
                _payload lbSetPicture [_i, ((_entries select _i) call _entryPictures) select 0];
            };
        };

        // Add is live while a picked item is still highlighted, Remove while a payload row is;
        // both sit on the payload's heading, so they show with the request lists
        private _requestShown = ctrlShown (PR_getControl(PRTablet_CTRL_MainDisplay, PRTablet_CTRL_SupplyList));
        private _pickLive = [_logic, "pendingLive"] call MAINCLASS;
        private _addButton = PR_getControl(PRTablet_CTRL_MainDisplay, PRTablet_CTRL_PayloadAdd);
        if (!isNull _addButton) then {
            _addButton ctrlShow _requestShown;
            _addButton ctrlEnable _pickLive;
        };
        private _removeButton = PR_getControl(PRTablet_CTRL_MainDisplay, PRTablet_CTRL_PayloadDelete);
        _removeButton ctrlShow _requestShown;
        _removeButton ctrlEnable (lbCurSel _payload > -1 && {lbCurSel _payload < count _entries});
        _removeButton ctrlSetEventHandler ["MouseButtonClick", "['PAYLOAD_DELETE_CLICK',[_this]] call ALIVE_fnc_PRTabletOnAction"];

        private _preview = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_Preview);
        private _count = count _entries;
        private _before = uiNamespace getVariable ["ALiVE_PR_previewCount", 0];
        uiNamespace setVariable ["ALiVE_PR_previewCount", _count];
        if (_count == 0) then {
            _preview ctrlSetText "";
        } else {
            private _shown = -1;
            if (_action == "PAYLOAD_LIST_SELECT") then {
                _shown = (_actionArgs param [0, []]) param [1, -1];
            } else {
                if ((_action != "OPEN" && {_count > _before}) || {_action == "LOAD"}) then { _shown = _count - 1 };
                if (_count < _before) then { _shown = lbCurSel _payload; if (_shown < 0) then { _preview ctrlSetText "" } };
            };
            if (_shown >= 0 && {_shown < _count}) then {
                _preview ctrlSetText (((_entries select _shown) call _entryPictures) select 1);
            };
        };
        // a picked item shows in the preview before it's added
        if (_pickLive && {_action in ["SUPPLY_LIST_SELECT", "REINFORCE_LIST_SELECT"]}) then {
            private _pending = _logic getVariable ["ALiVE_PR_pendingAdd", []];
            _preview ctrlSetText (([_pending select 4, _pending select 5] call _pictures) select 1);
        };
        private _search = PR_getControl(PRTablet_CTRL_MainDisplay, PRTablet_CTRL_SupplySearch);
        if (!isNull _search) then {
            _search ctrlShow (ctrlShown (PR_getControl(PRTablet_CTRL_MainDisplay, PRTablet_CTRL_SupplyList)));
            _search ctrlEnable (!isNil "ALIVE_PR_vehicleCacheReady" && {ALIVE_PR_vehicleCacheReady});
        };
        // the box is as wide as a 16:9 editor picture at its height, so the picture sits on the map's left edge
        private _box = ctrlPosition _preview;
        _preview ctrlSetPosition [_box select 0, _box select 1, ((_box select 3) / pixelH) * (16 / 9) * pixelW, _box select 3];
        _preview ctrlCommit 0;
        _preview ctrlShow (ctrlShown (PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_Map)));
    };

    case "payloadUpdated": {

        // payload updated
        // calculate weights and
        // counts

        if (hasInterface) then {

            private ["_payloadListOptions","_payloadListValues","_selectedDeliveryValue","_currentWeight","_currentSize",
            "_currentGroups","_currentVehicles","_currentIndividuals","_payloadInfo","_payloadType","_payloadClass","_itemWeight","_itemSize"];

            _payloadListOptions = [_logic,"payloadListOptions"] call MAINCLASS;
            _payloadListValues = [_logic,"payloadListValues"] call MAINCLASS;
            _selectedDeliveryValue = [_logic,"selectedDeliveryListValue"] call MAINCLASS;

            _currentWeight = 0;
            _currentSize = 0;
            _currentGroups = 0;
            _currentVehicles = 0;
            _currentIndividuals = 0;

            {
                _payloadClass = _x select 0;
                _payloadInfo = _x select 1;
                _payloadType = _payloadInfo select 0;

                switch(_payloadType) do {
                    case "Vehicles":{
                        _currentVehicles = _currentVehicles + 1;
                    };
                    case "Defence Stores":{
                        // get object weight
                        _itemWeight = [_payloadClass] call ALIVE_fnc_getObjectWeight;
                        _currentWeight = _currentWeight + _itemWeight;

                        // get object size
                        _itemSize = [_payloadClass] call ALIVE_fnc_getObjectSize;
                        _currentSize = _currentSize + _itemSize;
                    };
                    case "Combat Supplies":{
                        // get object weight
                        _itemWeight = [_payloadClass] call ALIVE_fnc_getObjectWeight;
                        _currentWeight = _currentWeight + _itemWeight;

                        // get object size
                        _itemSize = [_payloadClass] call ALIVE_fnc_getObjectSize;
                        _currentSize = _currentSize + _itemSize;
                    };
                    case "Individuals":{
                        _currentIndividuals = _currentIndividuals + 1;
                    };
                    case "Groups":{
                        _currentGroups = _currentGroups + 1;
                    };
                };

            } forEach _payloadListValues;

            // set the counts

            private ["_weightText","_sizeText","_groupText","_vehiclesText","_individualsText","_counts","_countWeight","_countGroups",
            "_countVehicles","_countIndividuals","_countSize","_payloadReady"];

            _weightText = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadWeight);
            _sizeText = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadSize);
            _groupText = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadGroups);
            _vehiclesText = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadVehicles);
            _individualsText = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadIndividuals);

            switch(_selectedDeliveryValue) do {
                case "PR_AIRDROP": {
                    _counts = [_logic,"countsAir"] call MAINCLASS;
                };
                case "PR_HELI_INSERT": {
                    _counts = [_logic,"countsInsert"] call MAINCLASS;
                };
                case "PR_COLLECT";
                case "PR_STANDARD": {
                    _counts = [_logic,"countsConvoy"] call MAINCLASS;
                };
            };

            _countWeight = _counts select 0;
            _countGroups = _counts select 1;
            _countVehicles = _counts select 2;
            _countIndividuals = _counts select 3;
            _countSize = _counts select 4;

            _weightText ctrlSetText format["%1 of %2 weight",_currentWeight,_countWeight];
            _sizeText ctrlSetText format["%1 of %2 size",_currentSize,_countSize];
            _groupText ctrlSetText format["%1 of %2 groups",_currentGroups,_countGroups];
            _vehiclesText ctrlSetText format["%1 of %2 vehicles",_currentVehicles,_countVehicles];
            _individualsText ctrlSetText format["%1 of %2 individuals",_currentIndividuals,_countIndividuals];

            _payloadReady = true;

            if(_currentWeight > _countWeight) then {
                _payloadReady = false;
                _weightText ctrlSetTextColor [0.729,0.216,0.235,1];
            }else{
                _weightText ctrlSetTextColor [0.384,0.439,0.341,1];
            };

            if(_currentSize > _countSize) then {
                _payloadReady = false;
                _sizeText ctrlSetTextColor [0.729,0.216,0.235,1];
            }else{
                _sizeText ctrlSetTextColor [0.384,0.439,0.341,1];
            };

            if(_currentGroups > _countGroups) then {
                _payloadReady = false;
                _groupText ctrlSetTextColor [0.729,0.216,0.235,1];
            }else{
                _groupText ctrlSetTextColor [0.384,0.439,0.341,1];
            };

            if(_currentVehicles > _countVehicles) then {
                _payloadReady = false;
                _vehiclesText ctrlSetTextColor [0.729,0.216,0.235,1];
            }else{
                _vehiclesText ctrlSetTextColor [0.384,0.439,0.341,1];
            };

            if(_currentIndividuals > _countIndividuals) then {
                _payloadReady = false;
                _individualsText ctrlSetTextColor [0.729,0.216,0.235,1];
            }else{
                _individualsText ctrlSetTextColor [0.384,0.439,0.341,1];
            };

            [_logic,"payloadReady",_payloadReady] call MAINCLASS;

        };

    };

    case "showInit": {

        // reset status markers

        private ["_statusMarker"];

        _statusMarker = [_logic,"statusMarker"] call MAINCLASS;

        if(count _statusMarker > 0) then {
            {
                deleteMarkerLocal _x;
            } foreach _statusMarker;
        };

        [_logic,"statusMarker",[]] call MAINCLASS;

        // Display Current Force Pool
        // Kick off a server-side fetch immediately; a background poller will
        // keep the display live every 30 s while the tablet is open.

        private ["_forcePool","_forcePoolStatus"];
        _forcePoolStatus = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_ForcePool);
        _forcePoolStatus ctrlSetText localize "STR_ALIVE_PR_UI_FORCEPOOL_FETCHING";
        _forcePoolStatus ctrlShow true;

        [nil,"getForcePool", [player, faction player]] remoteExecCall [QUOTE(MAINCLASS),2];

        // Background poller: re-fetches every 30 s until the tablet is closed
        [_logic, faction player] spawn {
            private _pollLogic   = _this select 0;
            private _pollFaction = _this select 1;
            while { [_pollLogic,"state"] call MAINCLASS != "REQUEST_SENT" } do {
                sleep 30;
                [nil,"getForcePool", [player, _pollFaction]] remoteExecCall [QUOTE(MAINCLASS),2];
            };
        };
        // setup the delivery type list
        private ["_deliveryList","_deliveryListOptions","_deliveryListValues","_selectedDeliveryListIndex"];

        _deliveryList = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_DeliveryList);
        _deliveryListOptions = [_logic,"deliveryListOptions"] call MAINCLASS;
        _deliveryListValues = [_logic,"deliveryListValues"] call MAINCLASS;

        lbClear _deliveryList;

        {
            _deliveryList lbAdd format["%1", _x];
        } forEach _deliveryListOptions;

        _deliveryList ctrlSetEventHandler ["LBSelChanged", "['DELIVERY_LIST_SELECT',[_this]] call ALIVE_fnc_PRTabletOnAction"];

        // disable delete button

        private ["_payloadDeleteButton"];

        _payloadDeleteButton = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadDelete);
        _payloadDeleteButton ctrlShow false;

        // setup and disable payload selection combo

        private ["_payloadOptionsCombo","_payloadComboOptions","_payloadComboValues","_selectedPayloadComboIndex"];

        _payloadOptionsCombo = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadOptions);
        _payloadOptionsCombo ctrlShow false;

        _payloadComboOptions = [_logic,"payloadComboOptions"] call MAINCLASS;
        _payloadComboValues = [_logic,"payloadComboValues"] call MAINCLASS;
        _selectedPayloadComboIndex = [_logic,"payloadComboIndex"] call MAINCLASS;

        lbClear _payloadOptionsCombo;

        {
            _payloadOptionsCombo lbAdd format["%1", _x];
        } forEach _payloadComboOptions;

        _payloadOptionsCombo ctrlSetEventHandler ["LBSelChanged", "['PAYLOAD_COMBO_SELECT',[_this]] call ALIVE_fnc_PRTabletOnAction"];

        // disable request button

        private ["_payloadRequestButton"];

        _payloadRequestButton = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_ButtonRequest);
        _payloadRequestButton ctrlShow false;

        // disable the request status fields

        private ["_payloadStatusTitle","_payloadStatusText","_payloadStatusList","_payloadStatusButton","_payloadStatusButtonL1","_payloadStatusButtonR1","_payloadStatusMap"];

        _payloadStatusButton = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_ButtonStatus);
        _payloadStatusButton ctrlShow true;
        _payloadStatusButton ctrlSetText localize "STR_ALIVE_PR_UI_SHOW_STATUS";
        _payloadStatusButton ctrlSetEventHandler ["MouseButtonClick", "['SHOW_STATUS_CLICK',[_this]] call ALIVE_fnc_PRTabletOnAction"];

        // the first page: Back goes to the C2ISTAR menu, like the other tablets (Jman 19 Oct)
        private _backButton = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_ButtonBack);
        _backButton ctrlShow !(isNil "ALiVE_c2istar_fnc_backToMenu");
        _backButton ctrlSetEventHandler ["MouseButtonClick", "if (isNil 'ALiVE_c2istar_fnc_backToMenu') then { closeDialog 0 } else { [] call ALiVE_c2istar_fnc_backToMenu }"];

        _payloadStatusTitle = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_StatusTitle);
        _payloadStatusTitle ctrlShow false;

        _payloadStatusText = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_StatusText);
        _payloadStatusText ctrlShow false;

        _payloadStatusList = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_StatusList);
        _payloadStatusList ctrlShow false;

        _payloadStatusButtonL1 = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_ButtonL1);
        _payloadStatusButtonL1 ctrlShow false;

        _payloadStatusButtonR1 = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_ButtonR1);
        _payloadStatusButtonR1 ctrlShow false;

        _payloadStatusMap = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_StatusMap);
        _payloadStatusMap ctrlShow false;


         [nil,"getForcePool", [player, faction player]] remoteExecCall [QUOTE(MAINCLASS),2];
    };

    case "getForcePool": {

        _args params ["_player","_faction"];

        // remoteExecCall runs unscheduled - spawn so we can sleep/waituntil
        [_player, _faction] spawn {
            params ["_player","_faction"];

            // Wait until MIL_LOG has init and the global pool hash exists
            waituntil { !(isnil "ALIVE_globalForcePool") };

            // Wait until this faction's pool entry has been registered.
            // Capped at 60 s in case the faction is simply not in the pool.
            private _waited = 0;
            waituntil {
                sleep 2;
                _waited = _waited + 2;
                (_faction in (ALIVE_globalForcePool select 1)) || (_waited >= 60)
            };

            private _forcePool = [MOD(globalForcePool),_faction, 0] call ALiVE_fnc_hashGet;
            if (_forcePool isEqualType "") then { _forcePool = parseNumber _forcePool; };

            [nil,"displayForcePool", [_faction,_forcePool]] remoteExecCall [QUOTE(MAINCLASS),_player];
        };

    };

    case "displayForcePool": {

        _args params ["_faction","_forcePool"];

        disableSerialization;
        private _forcePoolStatus = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_ForcePool);
        if (!isNull _forcePoolStatus) then {
            _forcePoolStatus ctrlSetText format [localize "STR_ALIVE_PR_UI_FORCEPOOL", _forcePool];
            _forcePoolStatus ctrlShow true;
        };

    };

    case "showRequest": {

        // a request is in progress
        // but not yet sent
        // restore the values of the request

        private ["_map"];

        // setup the map

        _map = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_Map);

        _map ctrlSetEventHandler ["MouseButtonDown", "['MAP_CLICK',[_this]] call ALIVE_fnc_PRTabletOnAction"];
        uinamespace setVariable ["PRMapClickMode", "MAP_CLICK"]; // #698 remember the live click mode so the terrain toggle restores it after the map swap

        _map ctrlShow true;

        // reset status markers

        private ["_statusMarker"];

        _statusMarker = [_logic,"statusMarker"] call MAINCLASS;

        if(count _statusMarker > 0) then {
            {
                deleteMarkerLocal _x;
            } foreach _statusMarker;
        };

        [_logic,"statusMarker",[]] call MAINCLASS;

        // restore other ui elements

        private ["_deliveryTitle","_supplyTitle","_reinforceTitle","_payloadTitle","_payloadInfo","_payloadStatus","_payloadWeight","_payloadSize","_payloadGroups","_payloadVehicles","_payloadIndividuals"];

        _deliveryTitle = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_DeliveryTypeTitle);
        _deliveryTitle ctrlShow true;

        _supplyTitle = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_SupplyListTitle);
        _supplyTitle ctrlShow true;

        _reinforceTitle = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_ReinforceListTitle);
        _reinforceTitle ctrlShow true;

        _payloadTitle = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadListTitle);
        _payloadTitle ctrlShow true;

        _payloadInfo = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadInfo);
        _payloadInfo ctrlShow true;

        _payloadStatus = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadStatus);
        _payloadStatus ctrlShow true;

        _payloadWeight = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadWeight);
        _payloadWeight ctrlShow true;

        _payloadSize = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadSize);
        _payloadSize ctrlShow true;

        _payloadGroups = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadGroups);
        _payloadGroups ctrlShow true;

        _payloadVehicles = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadVehicles);
        _payloadVehicles ctrlShow true;

        _payloadIndividuals = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadIndividuals);
        _payloadIndividuals ctrlShow true;

        // restore the delivery type list

        private ["_deliveryList","_deliveryListOptions","_deliveryListValues","_selectedDeliveryListIndex"];

        _deliveryList = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_DeliveryList);
        _deliveryListOptions = [_logic,"deliveryListOptions"] call MAINCLASS;
        _deliveryListValues = [_logic,"deliveryListValues"] call MAINCLASS;
        _selectedDeliveryListIndex = [_logic,"selectedDeliveryListIndex"] call MAINCLASS;

        lbClear _deliveryList;

        {
            _deliveryList lbAdd format["%1", _x];
        } forEach _deliveryListOptions;

        _deliveryList lbSetCurSel _selectedDeliveryListIndex;

        _deliveryList ctrlSetEventHandler ["LBSelChanged", "['DELIVERY_LIST_SELECT',[_this]] call ALIVE_fnc_PRTabletOnAction"];

        _deliveryList ctrlShow true;

        // restore the payload list

        private ["_payloadListOptions","_payloadListValues","_payloadList"];

        _payloadList = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadList);
        _payloadListOptions = [_logic,"payloadListOptions"] call MAINCLASS;
        _payloadListValues = [_logic,"payloadListValues"] call MAINCLASS;

        lbClear _payloadList;

        {
            _payloadList lbAdd format["%1", _x];
        } forEach _payloadListOptions;

        _payloadList ctrlSetEventHandler ["LBSelChanged", "['PAYLOAD_LIST_SELECT',[_this]] call ALIVE_fnc_PRTabletOnAction"];

        _payloadList ctrlShow true;

        // setup the supply list

        private ["_supplyList","_selectedSupplyListOptions","_selectedSupplyListValues","_selectedSupplyListDepth"];

        _supplyList = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_SupplyList);

        _selectedSupplyListOptions = [_logic,"selectedSupplyListOptions"] call MAINCLASS;
        _selectedSupplyListValues = [_logic,"selectedSupplyListValues"] call MAINCLASS;
        [_logic,"selectedSupplyListDepth",0] call MAINCLASS;

        // only the choices that lead to something for this delivery (the list is filtered again once the vehicle cache is ready)
        [_logic, "supplySearchClear", [false]] call MAINCLASS;
        private _topChoices = [_logic, "supplyTop"] call MAINCLASS;
        _selectedSupplyListOptions set [0, _topChoices];
        _selectedSupplyListValues set [0, +_topChoices];
        [_logic,"selectedSupplyListOptions",_selectedSupplyListOptions] call MAINCLASS;
        [_logic,"selectedSupplyListValues",_selectedSupplyListValues] call MAINCLASS;

        lbClear _supplyList;

        {
            _supplyList lbAdd format["%1", _x];
        } forEach (_selectedSupplyListOptions select 0);

        _supplyList ctrlSetEventHandler ["LBSelChanged", "['SUPPLY_LIST_SELECT',[_this]] call ALIVE_fnc_PRTabletOnAction"];

        _supplyList ctrlShow true;

        // setup the reinforce list

        private ["_reinforceList","_selectedReinforceListOptions","_selectedReinforceListValues","_selectedReinforceListDepth"];

        _reinforceList = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_ReinforceList);

        _selectedReinforceListOptions = [_logic,"selectedReinforceListOptions"] call MAINCLASS;
        _selectedReinforceListValues = [_logic,"selectedReinforceListValues"] call MAINCLASS;
        [_logic,"selectedReinforceListDepth",0] call MAINCLASS;

        // only Individuals or Groups that hold something
        private _reinforceTop = [_logic, "reinforceTop"] call MAINCLASS;
        _selectedReinforceListOptions set [0, _reinforceTop];
        _selectedReinforceListValues set [0, +_reinforceTop];
        [_logic,"selectedReinforceListOptions",_selectedReinforceListOptions] call MAINCLASS;
        [_logic,"selectedReinforceListValues",_selectedReinforceListValues] call MAINCLASS;

        lbClear _reinforceList;

        {
            _reinforceList lbAdd format["%1", _x];
        } forEach (_selectedReinforceListOptions select 0);

        _reinforceList ctrlSetEventHandler ["LBSelChanged", "['REINFORCE_LIST_SELECT',[_this]] call ALIVE_fnc_PRTabletOnAction"];

        _reinforceList ctrlShow true;

        // disable delete button

        private ["_payloadDeleteButton"];

        _payloadDeleteButton = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadDelete);

        _payloadDeleteButton ctrlShow false;

        // setup and disable payload selection combo

        private ["_payloadOptionsCombo","_payloadComboOptions","_payloadComboValues","_selectedPayloadComboIndex"];

        _payloadOptionsCombo = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadOptions);

        _payloadOptionsCombo ctrlShow false;

        _payloadComboOptions = [_logic,"payloadComboOptions"] call MAINCLASS;
        _payloadComboValues = [_logic,"payloadComboValues"] call MAINCLASS;
        _selectedPayloadComboIndex = [_logic,"payloadComboIndex"] call MAINCLASS;

        lbClear _payloadOptionsCombo;

        {
            _payloadOptionsCombo lbAdd format["%1", _x];
        } forEach _payloadComboOptions;

        _payloadOptionsCombo ctrlSetEventHandler ["LBSelChanged", "['PAYLOAD_COMBO_SELECT',[_this]] call ALIVE_fnc_PRTabletOnAction"];

        // enable request button

        private ["_payloadRequestButton"];

        _payloadRequestButton = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_ButtonRequest);
        _payloadRequestButton ctrlShow true;
        _payloadRequestButton ctrlSetText localize "STR_ALIVE_PR_UI_SEND_REQUEST";
        _payloadRequestButton ctrlSetEventHandler ["MouseButtonClick", "['PAYLOAD_REQUEST_CLICK',[_this]] call ALIVE_fnc_PRTabletOnAction"];

        // disable the request status fields

        private ["_payloadStatusTitle","_payloadStatusText","_payloadStatusList","_payloadStatusButton","_payloadStatusButtonL1","_payloadStatusButtonR1","_payloadStatusMap"];

        _payloadStatusButton = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_ButtonStatus);
        _payloadStatusButton ctrlShow true;
        _payloadStatusButton ctrlSetText localize "STR_ALIVE_PR_UI_SHOW_STATUS";
        _payloadStatusButton ctrlSetEventHandler ["MouseButtonClick", "['SHOW_STATUS_CLICK',[_this]] call ALIVE_fnc_PRTabletOnAction"];

        // the first page: Back goes to the C2ISTAR menu, like the other tablets (Jman 19 Oct)
        private _backButton = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_ButtonBack);
        _backButton ctrlShow !(isNil "ALiVE_c2istar_fnc_backToMenu");
        _backButton ctrlSetEventHandler ["MouseButtonClick", "if (isNil 'ALiVE_c2istar_fnc_backToMenu') then { closeDialog 0 } else { [] call ALiVE_c2istar_fnc_backToMenu }"];

        _payloadStatusTitle = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_StatusTitle);
        _payloadStatusTitle ctrlShow false;

        _payloadStatusText = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_StatusText);
        _payloadStatusText ctrlShow false;

        _payloadStatusList = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_StatusList);
        _payloadStatusList ctrlShow false;

        _payloadStatusButtonL1 = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_ButtonL1);
        _payloadStatusButtonL1 ctrlShow false;

        _payloadStatusButtonR1 = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_ButtonR1);
        _payloadStatusButtonR1 ctrlShow false;

        _payloadStatusMap = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_StatusMap);
        _payloadStatusMap ctrlShow false;

        // set paylist

        [_logic,"payloadUpdated"] call MAINCLASS;

    };

    case "resetRequest": {

        // reset map marker

        private ["_markers"];

        _markers = [_logic,"marker"] call MAINCLASS;

        if(count _markers > 0) then {
            deleteMarkerLocal (_markers select 0);
        };

        [_logic,"marker",[]] call MAINCLASS;
        [_logic,"destination",[]] call MAINCLASS;

        // the last delivery's own markers stay on the map for their time (see tabletOnUnLoad)

        // reset status markers

        private ["_statusMarker"];

        _statusMarker = [_logic,"statusMarker"] call MAINCLASS;

        if(count _statusMarker > 0) then {
            {
                deleteMarkerLocal _x;
            } foreach _statusMarker;
        };

        [_logic,"statusMarker",[]] call MAINCLASS;

        // restore other ui elements

        private ["_map","_deliveryTitle","_supplyTitle","_reinforceTitle","_payloadTitle","_payloadInfo","_payloadStatus","_payloadWeight","_payloadSize","_payloadGroups","_payloadVehicles","_payloadIndividuals"];

        _map = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_Map);
        _map ctrlShow true;

        // Give the map its click back. Sending a request turns clicking off so the
        // player cannot move a destination that is already on its way, and showing
        // the map again here was not enough on its own: the control was visible but
        // still carrying the do-nothing handler.
        //
        // Nothing else put it back either. The only other place that restores it sits
        // in the delivery-type-changed handler, so it fired when the player picked a
        // DIFFERENT type and never when they asked for the same one twice. Ask for two
        // air drops in a row and the second one had a map that could not be clicked,
        // while a convoy in between appeared to fix it.
        _map ctrlSetEventHandler ["MouseButtonDown", "['MAP_CLICK',[_this]] call ALIVE_fnc_PRTabletOnAction"];
        uinamespace setVariable ["PRMapClickMode", "MAP_CLICK"]; // keep the terrain toggle in step (#698)

        _deliveryTitle = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_DeliveryTypeTitle);
        _deliveryTitle ctrlShow true;

        _supplyTitle = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_SupplyListTitle);
        _supplyTitle ctrlShow true;

        _reinforceTitle = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_ReinforceListTitle);
        _reinforceTitle ctrlShow true;

        _payloadTitle = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadListTitle);
        _payloadTitle ctrlShow true;

        private ["_deliveryList","_deliveryListOptions","_deliveryListValues","_selectedDeliveryListIndex"];

        _deliveryList = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_DeliveryList);
        _deliveryListOptions = [_logic,"deliveryListOptions"] call MAINCLASS;
        _deliveryListValues = [_logic,"deliveryListValues"] call MAINCLASS;
        _selectedDeliveryListIndex = [_logic,"selectedDeliveryListIndex"] call MAINCLASS;

        lbClear _deliveryList;

        {
            _deliveryList lbAdd format["%1", _x];
        } forEach _deliveryListOptions;

        _deliveryList lbSetCurSel _selectedDeliveryListIndex;

        _deliveryList ctrlSetEventHandler ["LBSelChanged", "['DELIVERY_LIST_SELECT',[_this]] call ALIVE_fnc_PRTabletOnAction"];

        _deliveryList ctrlShow true;

        // reset the payload list

        private ["_payloadListOptions","_payloadListValues","_payloadList"];

        [_logic,"payloadListOptions",[]] call MAINCLASS;
        [_logic,"payloadListValues",[]] call MAINCLASS;

        _payloadList = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadList);
        _payloadListOptions = [_logic,"payloadListOptions"] call MAINCLASS;
        _payloadListValues = [_logic,"payloadListValues"] call MAINCLASS;

        lbClear _payloadList;

        {
            _payloadList lbAdd format["%1", _x];
        } forEach _payloadListOptions;

        _payloadList ctrlSetEventHandler ["LBSelChanged", "['PAYLOAD_LIST_SELECT',[_this]] call ALIVE_fnc_PRTabletOnAction"];

        _payloadList ctrlShow true;

        // setup the supply list

        private ["_supplyList","_selectedSupplyListOptions","_selectedSupplyListValues","_selectedSupplyListDepth"];

        _supplyList = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_SupplyList);

        _selectedSupplyListOptions = [_logic,"selectedSupplyListOptions"] call MAINCLASS;
        _selectedSupplyListValues = [_logic,"selectedSupplyListValues"] call MAINCLASS;
        [_logic,"selectedSupplyListDepth",0] call MAINCLASS;

        // only the choices that lead to something for this delivery (the list is filtered again once the vehicle cache is ready)
        [_logic, "supplySearchClear", [false]] call MAINCLASS;
        private _topChoices = [_logic, "supplyTop"] call MAINCLASS;
        _selectedSupplyListOptions set [0, _topChoices];
        _selectedSupplyListValues set [0, +_topChoices];
        [_logic,"selectedSupplyListOptions",_selectedSupplyListOptions] call MAINCLASS;
        [_logic,"selectedSupplyListValues",_selectedSupplyListValues] call MAINCLASS;

        lbClear _supplyList;

        {
            _supplyList lbAdd format["%1", _x];
        } forEach (_selectedSupplyListOptions select 0);

        _supplyList ctrlSetEventHandler ["LBSelChanged", "['SUPPLY_LIST_SELECT',[_this]] call ALIVE_fnc_PRTabletOnAction"];

        _supplyList ctrlShow true;

        // setup the reinforce list

        private ["_reinforceList","_selectedReinforceListOptions","_selectedReinforceListValues","_selectedReinforceListDepth"];

        _reinforceList = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_ReinforceList);

        _selectedReinforceListOptions = [_logic,"selectedReinforceListOptions"] call MAINCLASS;
        _selectedReinforceListValues = [_logic,"selectedReinforceListValues"] call MAINCLASS;
        [_logic,"selectedReinforceListDepth",0] call MAINCLASS;

        // only Individuals or Groups that hold something
        private _reinforceTop = [_logic, "reinforceTop"] call MAINCLASS;
        _selectedReinforceListOptions set [0, _reinforceTop];
        _selectedReinforceListValues set [0, +_reinforceTop];
        [_logic,"selectedReinforceListOptions",_selectedReinforceListOptions] call MAINCLASS;
        [_logic,"selectedReinforceListValues",_selectedReinforceListValues] call MAINCLASS;

        lbClear _reinforceList;

        {
            _reinforceList lbAdd format["%1", _x];
        } forEach (_selectedReinforceListOptions select 0);

        _reinforceList ctrlSetEventHandler ["LBSelChanged", "['REINFORCE_LIST_SELECT',[_this]] call ALIVE_fnc_PRTabletOnAction"];

        _reinforceList ctrlShow true;

        // disable delete button

        private ["_payloadDeleteButton"];

        _payloadDeleteButton = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadDelete);

        _payloadDeleteButton ctrlShow false;

        // setup and disable payload selection combo

        private ["_payloadOptionsCombo","_payloadComboOptions","_payloadComboValues","_selectedPayloadComboIndex"];

        _payloadOptionsCombo = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadOptions);

        _payloadOptionsCombo ctrlShow false;

        _payloadComboOptions = [_logic,"payloadComboOptions"] call MAINCLASS;
        _payloadComboValues = [_logic,"payloadComboValues"] call MAINCLASS;
        _selectedPayloadComboIndex = [_logic,"payloadComboIndex"] call MAINCLASS;

        lbClear _payloadOptionsCombo;

        {
            _payloadOptionsCombo lbAdd format["%1", _x];
        } forEach _payloadComboOptions;

        _payloadOptionsCombo ctrlSetEventHandler ["LBSelChanged", "['PAYLOAD_COMBO_SELECT',[_this]] call ALIVE_fnc_PRTabletOnAction"];

        // enable request button

        private ["_payloadRequestButton"];

        _payloadRequestButton = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_ButtonRequest);
        _payloadRequestButton ctrlShow true;
        _payloadRequestButton ctrlSetText localize "STR_ALIVE_PR_UI_SEND_REQUEST";
        _payloadRequestButton ctrlSetEventHandler ["MouseButtonClick", "['PAYLOAD_REQUEST_CLICK',[_this]] call ALIVE_fnc_PRTabletOnAction"];

        // disable the request status fields

        private ["_payloadStatusTitle","_payloadStatusText","_payloadStatusList","_payloadStatusButton","_payloadStatusButtonL1","_payloadStatusButtonR1","_payloadStatusMap"];

        [_logic,"requestStatus",[]] call MAINCLASS;

        _payloadStatusButton = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_ButtonStatus);
        _payloadStatusButton ctrlShow true;
        _payloadStatusButton ctrlSetText localize "STR_ALIVE_PR_UI_SHOW_STATUS";
        _payloadStatusButton ctrlSetEventHandler ["MouseButtonClick", "['SHOW_STATUS_CLICK',[_this]] call ALIVE_fnc_PRTabletOnAction"];

        // the first page: Back goes to the C2ISTAR menu, like the other tablets (Jman 19 Oct)
        private _backButton = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_ButtonBack);
        _backButton ctrlShow !(isNil "ALiVE_c2istar_fnc_backToMenu");
        _backButton ctrlSetEventHandler ["MouseButtonClick", "if (isNil 'ALiVE_c2istar_fnc_backToMenu') then { closeDialog 0 } else { [] call ALiVE_c2istar_fnc_backToMenu }"];

        _payloadStatusTitle = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_StatusTitle);
        _payloadStatusTitle ctrlShow false;

        _payloadStatusText = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_StatusText);
        _payloadStatusText ctrlShow false;

        _payloadStatusList = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_StatusList);
        _payloadStatusList ctrlShow false;

        _payloadStatusButtonL1 = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_ButtonL1);
        _payloadStatusButtonL1 ctrlShow false;

        _payloadStatusButtonR1 = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_ButtonR1);
        _payloadStatusButtonR1 ctrlShow false;

        _payloadStatusMap = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_StatusMap);
        _payloadStatusMap ctrlShow false;

    };

    case "showStatus": {

        // payload requested
        // disable request inerface
        // display the status interface

        if (hasInterface) then {

            private ["_map","_deliveryTitle","_deliveryList","_supplyTitle","_supplyList","_reinforceTitle","_reinforceList",
            "_payloadTitle","_payloadList","_payloadInfo","_payloadStatus","_payloadWeight","_payloadSize","_payloadGroups","_payloadVehicles",
            "_payloadIndividuals","_payloadDeleteButton","_payloadOptionsCombo","_payloadRequestButton"];

            _map = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_Map);
            _map ctrlSetEventHandler ["MouseButtonDown", "['MAP_CLICK_NULL',[_this]] call ALIVE_fnc_PRTabletOnAction"];
            uinamespace setVariable ["PRMapClickMode", "MAP_CLICK_NULL"]; // #698 remember the disabled click mode so the terrain toggle keeps it after the map swap

            _deliveryTitle = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_DeliveryTypeTitle);
            _deliveryTitle ctrlShow false;

            _deliveryList = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_DeliveryList);
            _deliveryList ctrlShow false;

            _supplyTitle = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_SupplyListTitle);
            _supplyTitle ctrlShow false;

            _supplyList = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_SupplyList);
            _supplyList ctrlShow false;

            _reinforceTitle = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_ReinforceListTitle);
            _reinforceTitle ctrlShow false;

            _reinforceList = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_ReinforceList);
            _reinforceList ctrlShow false;

            _payloadTitle = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadListTitle);
            _payloadTitle ctrlShow false;

            _payloadList = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadList);
            _payloadList ctrlShow false;

            _payloadInfo = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadInfo);
            _payloadInfo ctrlShow false;

            _payloadStatus = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadStatus);
            _payloadStatus ctrlShow false;

            _payloadWeight = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadWeight);
            _payloadWeight ctrlShow false;

            _payloadSize = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadSize);
            _payloadSize ctrlShow false;

            _payloadGroups = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadGroups);
            _payloadGroups ctrlShow false;

            _payloadVehicles = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadVehicles);
            _payloadVehicles ctrlShow false;

            _payloadIndividuals = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadIndividuals);
            _payloadIndividuals ctrlShow false;

            _payloadDeleteButton = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadDelete);
            _payloadDeleteButton ctrlShow false;

            _payloadOptionsCombo = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_PayloadOptions);
            _payloadOptionsCombo ctrlShow false;

            _map = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_Map);
            _map ctrlShow false;

            // display request status text

            private ["_payloadRequestButton","_payloadStatusButton","_payloadStatusList","_payloadStatusTitle","_payloadStatusButtonL1","_payloadStatusButtonR1","_payloadStatusMap"];

            _payloadRequestButton = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_ButtonRequest);
            _payloadRequestButton ctrlShow false;

            // Back steps back to the request page; Show Status, which used to turn into Back here, steps aside
            _payloadStatusButton = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_ButtonStatus);
            _payloadStatusButton ctrlShow false;
            private _backButton = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_ButtonBack);
            _backButton ctrlShow true;
            _backButton ctrlSetEventHandler ["MouseButtonClick", "['SHOW_REQUEST_CLICK',[_this]] call ALIVE_fnc_PRTabletOnAction"];

            _payloadStatusList = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_StatusList);
            _payloadStatusList ctrlShow true;

            _payloadStatusTitle = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_StatusTitle);
            _payloadStatusTitle ctrlShow true;
            _payloadStatusTitle ctrlSetText localize "STR_ALIVE_PR_UI_STATUS_TITLE";

            _payloadStatusButtonL1 = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_ButtonL1);
            _payloadStatusButtonL1 ctrlShow false;

            _payloadStatusButtonR1 = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_ButtonR1);
            _payloadStatusButtonR1 ctrlShow false;

            _payloadStatusMap = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_StatusMap);
            _payloadStatusMap ctrlShow false;

            /*
            _payloadStatusText = PR_getControl(PRTablet_CTRL_MainDisplay,PRTablet_CTRL_StatusText);
            _payloadStatusText ctrlShow true;
            */

            [_logic,"state","REQUEST_SENT"] call MAINCLASS;
        };

    };

};

TRACE_1("PR - output",_result);
_result;
