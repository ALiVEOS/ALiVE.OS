#include "\x\alive\addons\sup_player_resupply\script_component.hpp"
SCRIPT(hub);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_hub

Description:
The Logistics Hub module (#1091). Every object synced to it is a hub of its side. A player of that
side standing at one can choose Collect at a Hub on the Player Logistics tablet: the requisition is
set out beside them straight away, with no convoy and no wait, and paid from the force pool as a
delivery would be. Who Can Collect picks who may (anyone on the side, group leaders, players
carrying a Player Logistics access item, named players; admins always), and the hub's own Only
These, Never and Also lists narrow or widen the tablet's catalogue for what is collected there.

Players' machines only ask, to show or hide the tablet; Military Logistics asks the server again
("validateCollect") before anything is made.

Synced to Military Logistics, each hub is also a point the AI Commanders of its side supply from:
a delivery or a resupply convoy sets off from the nearest one, as from the commander's own position.

A hub can be lost: destroyed, dismantled by the enemy with nobody of its side within 60 m, or
dismantled by its own side (Who Can Dismantle; admins always). While it is down nothing is
collected there and it supplies nothing. With a Repair Time it comes back after that many seconds.

The module's settings exist only on the server, as Eden puts them there, so the server publishes
what players' machines need: on each hub ALiVE_hub = [side, alive, radius, module], on each module
ALiVE_hub_settings = [side, radius, who, names, only, never, also, enemy can dismantle, dismantle
time, repair time, dismantle who, dismantle names, list name], and the list of hubs as ALiVE_hub_list. A hub's name is ALiVE_hub_name on it (a mission can set it in the
object's init: this setVariable ["ALiVE_hub_name", "Hub Kilo"]), and while it is down with a Repair Time,
ALiVE_hub_backAt is when it comes back. Manage Hub on the hub opens ALIVE_fnc_hubManage's window.

Parameters:
    ["init", [module]] - server: reads the settings, tags the synced objects
    ["build", [module, where, most, spacing]] - server, spawned: Build Hubs; where is FIELDHQ (beside each Field HQ
        Military Placement sets out for the module's side), HQ (at each AI Commander of the side) or FIELDHQ_HQ
    ["buildAt", [module, centre, envelope, faction, kind]] - server: one such hub, a small supplies layout clear of
        the envelope (a diameter) round the centre, with one of its crates tagged; kind is FIELDHQ, HQ or SUPPLY;
        with Hubs In Buildings on Prefer or Only, crates inside a building near the centre instead (buildInside)
    ["buildInside", [module, centre, reach, kind]] - server: a hub inside the nearest building within reach that can
        hold one, its crate tagged; objNull when there is none
    ["tag", [object, module]] - server: makes the object one of the module's hubs, with its hold actions
    ["settings", [module]] - the settings above, any machine
    ["markers", []] - a player's machine: keeps a map marker on each working hub of the player's side
    ["label", [hub]] - the hub's name, or "Logistics Hub" and its grid when it has none
    ["kindKey", [kind]], ["builtKey", [name, kind]] - the text key of a built hub's name; "" from builtKey once renamed
    ["cleanName", [text]] - a name as a hub may carry it: no markup characters, at most 32 letters
    ["rename", [hubNetId, name]] - server, through ALIVE_fnc_hubRequest: the Manage Hub window's Rename
    ["rules", [module, kind]] - Who Can Collect (kind "COLLECT", the default) or Who Can Dismantle
        ("DISMANTLE") as [rules, names]: an admin's in-game change, or the module's
    ["catalogueRules", [module, hub]] - the module's List and three lists under the tablet's Never and
        List kinds, read by ALIVE_fnc_lists
    ["tabletModule"] - the Player Combat Logistics module, objNull when there is none
    ["unitSide", [unit]] - the unit's side as text, a civilian-side player counted by faction
    ["nearHub", [unit]] - the nearest working hub of the unit's side within its radius, or objNull
    ["isAdmin", [unit]] - a logged-in or voted admin, or anyone in single player
    ["mayWho", [unit, rules, names, owner]] - whether Who Can Collect style rules let the unit in; owner is the
        hub's ALiVE_hub_owner, the id of the player who placed it ("" when synced in Eden: Owner then means leaders)
    ["mayCollect", [unit, hub]] - an admin, or let in by the hub's module
    ["mayDismantle", [unit, hub]] - the same, for its own side's Dismantle in the Manage Hub window
    ["sideCatalogue", [sideText]] - server: every class the tablet could list for that side, lower case
    ["validateCollect", [hubNetId, playerID, faction, forceMakeup, sender]] - server: "" when the requisition
        may be collected, else why not; with the player, hub and module. sender is the machine the
        request came from, as ALIVE_fnc_addEventToServer noted it (-1 when it came from the server's own machine)
    ["collectCost", [forceMakeup]] - what a collected requisition takes from the force pool
    ["commanderFactions", [side, mlModules]] - server: the factions of those modules' AI Commanders of that side
    ["nodeAdd", [hub]] - server: the hub joins its side's supply network, for every such faction
    ["nodeRemove", [hubNetId]] - server: it leaves it again (a delivery's units merged into it stay as a plain node)
    ["permissions", [rules, names, hubNetId, kind, dismantleRules, dismantleNames]] - server, through
        ALIVE_fnc_hubRequest: a change to Who Can Collect (kind "COLLECT", the default), Who Can Dismantle
        ("DISMANTLE") or both ("BOTH", from the Manage Hub window, with the last two), for one hub's module
        or (hubNetId "") for every module. Admins only, as on FOBs. Saved (permSave) when the mission saves
    ["permReset", [hubNetId]] - server, through ALIVE_fnc_hubRequest: an admin drops that change on the
        hub's module, so its own settings apply again
    ["permKey", [module]] - the name a module's change is saved under: where the module stands, to the metre,
        which stays the same from one start to the next where an object id doesn't
    ["permCanSave"] - server: whether the change is kept over a restart: with ALiVE Data, or with Player FOBs'
        Persistent on (then in the server's profile, as the FOBs are)
    ["permStoreKey"] - server: the name the changes are saved under, beside the FOBs
    ["permLoad", [module]] - server: the saved change put back on the module, once the save has been read
    ["permSave"] - server: every module's change written, and the hubs a Zeus made or the module built
    ["supplyWatch", [module, most, spacing, ageSeconds]] - server: Build Hubs At Supply Points, a hub at each
        place Military Logistics has delivered to and kept units at for the age, within the cap and spacing
    ["zeusRestore", [rows]] - server, from the read: the hubs a Zeus made before the restart put back, and the
        built hubs on their restored layouts, down ones still down for the rest of their repair time
    ["dismantle", [hubNetId]] - server, through ALIVE_fnc_hubRequest: a player's hold action finished
    ["hubDown", [hubNetId, destroyed, byName, byEnemy]] - server: the hub stops working, and with a
        Repair Time comes back later
    ["hubRestore", [hubNetId]] - server: the hub works again, rebuilt if it can't be mended
    ["siteLabel", [hubNetId, forMap]] - how the down, back and lost notifications name it; with forMap true, the
        label ALiVE_fnc_siteClock's down marker is worded from on each player's machine
    The War Room's live map, on the server with no player; byText names who in the RPT. Each returns [ok, message
    key, its arguments], the key being why not when ok is false:
    ["admin", [op, [hubNetId, ...], byText]] - op "rename" [hubNetId, name] (an empty name clears it) or
        "permReset" [hubNetId]
    ["adminPause", [hubNetId, on, byText]] - the hub stays up and on the map but takes no collections and supplies
        nothing while paused (ALiVE_hub_paused on it); kept over a restart when the mission saves
    ["adminMove", [hubNetId, posATL, dir, byText]] - a working hub moved, with its supply point; a Zeus's or a
        built one is saved at its new place
    ["adminRemove", [hubNetId, byText]] - the hub is no hub any more, for good: unlike hubDown it never comes back,
        also after a restart when the mission saves. The object stays
    ["statsDeparture", [hubNetId, eventID]], ["statsEventDone", [eventID]] - server, from Military Logistics: a
        delivery sets off from the hub, or its event is over. ALiVE_hub_stats on the hub is [deliveries from it
        still under way, the serverTime the last one set off or -1]

The registry entry (ALiVE_hub_registry, by net id) is [side, alive, module, offers Collect, Military Logistics
modules, class, posATL, dir, up, name, owner, Zeus or built (0-3), built at, paused, key where it was first made].

Returns:
See above

Examples:
(begin example)
["nearHub", [player]] call ALIVE_fnc_hub;
// an admin, from the debug console: only group leaders may collect at the hub being looked at
["permissions", ["LEADER", "", cursorObject call BIS_fnc_netId]] remoteExecCall ["ALIVE_fnc_hubRequest", 2];
(end)

Author:
Jman
---------------------------------------------------------------------------- */

params [["_op", ""], ["_args", []]];
if !(_args isEqualType []) then { _args = [_args] };

// One line in the RPT when any Hub module has Debug on
private _debug = { if (missionNamespace getVariable ["ALiVE_hub_debug", false]) then { _this call ALiVE_fnc_dump } };

private _result = nil;

// Sent straight here by remoteExec from another machine, only a question is answered: anything that changes a hub
// comes from the server itself, or from a player's request the hub, rally point, FOB or Zeus code has already
// checked, which carries that code's own name down the call chain (as ALiVE_fnc_siteClock accepts), or from the
// hub's own Deleted or MPKilled event (_ALiVE_hubEvent). The stats ops
// are left open, as Military Logistics calls them while it handles a player's remote-executed request.
if (isRemoteExecuted && {remoteExecutedOwner != 2} && {isNil "_ALiVE_hubCaller"} && {isNil "_ALiVE_rallyInner"}
    && {isNil "_ALiVE_fobCaller"} && {isNil "_ALiVE_zeusCaller"} && {isNil "_ALiVE_hubEvent"} && {!(_op in [
    "label", "kindKey", "builtKey", "cleanName", "settings", "rules", "catalogueRules", "tabletModule", "unitSide", "nearHub", "isAdmin",
    "mayWho", "mayCollect", "mayDismantle", "sideCatalogue", "commanderFactions", "collectCost", "validateCollect",
    "permKey", "permCanSave", "permStoreKey", "keyAt", "siteLabel", "statsDeparture", "statsEventDone"
])}) exitWith {
    ["ALiVE Logistics Hub - refused %1 sent by remoteExec from machine %2", _op, remoteExecutedOwner] call ALiVE_fnc_dumpR;
    nil
};

switch (_op) do {

    // A map marker on each working hub of this player's side (Jman, 29 Oct: hubs had none), on this
    // machine only: ALiVE's resupply pin with the name written by the map label layer, or Arma's
    // supply marker. Redrawn when a hub goes up or down, or the player changes side. One watch per
    // machine however many Hub modules start it.
    case "markers": {
        if (!hasInterface || {!isNil "ALiVE_hub_markerLoop"}) exitWith {};
        ALiVE_hub_markerLoop = [] spawn {
            waitUntil { sleep 2; !isNull player && {!isNil "ALiVE_hub_list"} };
            private _had = [];
            private _sig = [];
            while { true } do {
                private _side = ["unitSide", [player]] call ALIVE_fnc_hub;
                private _hubs = (missionNamespace getVariable ["ALiVE_hub_list", []]) select {
                    !isNull _x && {(_x getVariable ["ALiVE_hub", []]) params [["_s", ""], ["_a", false]]; _a && {_s == _side}}
                };
                private _type = ["pinType", ["b_support", "supplyrequest"]] call ALiVE_fnc_mapPins;
                private _now = [_side, _type] + (_hubs apply { [(getPosATL _x) apply { round _x }, _x getVariable ["ALiVE_hub_name", ""]] });
                if (_now isNotEqualTo _sig) then {
                    _sig = _now;
                    { ["release", [_x]] call ALiVE_fnc_mapPins; deleteMarkerLocal _x } forEach _had;
                    _had = [];
                    private _colour = switch (_side) do { case "EAST": {"ColorEAST"}; case "GUER": {"ColorGUER"}; default {"ColorWEST"} };
                    {
                        private _m = createMarkerLocal [format ["ALiVE_hubMarker_%1", _forEachIndex], getPosATL _x];
                        _m setMarkerTypeLocal _type;
                        _m setMarkerColorLocal ([_colour, "Default"] select (_type != "b_support"));
                        ["adopt", [_m, ["label", [_x]] call ALIVE_fnc_hub, 80, _colour, {}, [], "auto"]] call ALiVE_fnc_mapPins;
                        _had pushBack _m;
                    } forEach _hubs;
                };
                sleep 5;
            };
        };
    };

    case "label": {
        _args params [["_hub", objNull, [objNull]]];
        private _n = if (isNull _hub) then { "" } else { _hub getVariable ["ALiVE_hub_name", ""] };
        // a built hub still under the name the server gave it reads in this machine's language
        private _k = if (isNull _hub) then { ["", ""] } else { _hub getVariable ["ALiVE_hub_nameKey", ["", ""]] };
        if (_k isEqualTypeArray ["", ""] && {(_k select 0) != ""} && {(_k select 1) isEqualTo _n}) exitWith { _result = localize (_k select 0) };
        _result = if (_n isEqualType "" && {_n != ""}) then { _n } else { format [localize "STR_ALIVE_HUB_MARKER", mapGridPosition _hub] };
    };

    // the text key a built hub is named by: FIELDHQ, HQ or SUPPLY
    case "kindKey": {
        _args params [["_kind", "", [""]]];
        _result = switch (_kind) do { case "FIELDHQ": {"STR_ALIVE_HUB_FIELD_NAME"}; case "SUPPLY": {"STR_ALIVE_HUB_SUPPLY_NAME"}; default {"STR_ALIVE_HUB_HQ_NAME"} };
    };

    // server: that key while a built hub still has the name it was built with, "" once it was renamed or for any other hub
    case "builtKey": {
        _args params [["_name", "", [""]], ["_kind", "", [""]]];
        private _key = ["kindKey", [_kind]] call ALIVE_fnc_hub;
        _result = ["", _key] select (_kind != "" && {_name != ""} && {_name == (["cleanName", [localize _key]] call ALIVE_fnc_hub)});
    };

    case "cleanName": {
        _args params [["_text", "", [""]]];
        // quotes too: a hub's name goes into marker text and hints as well
        _result = ["cleanName", [_text, 32, [34, 39]]] call ALiVE_fnc_siteWho;
    };

    // A name from the Manage Hub window: admins, and players of the hub's side Who Can Dismantle lets in
    case "rename": {
        _result = false;
        _args params [["_netId", "", [""]], ["_name", "", [""]]];
        if (isNil "_ALiVE_hubCaller") exitWith {};
        private _caller = _ALiVE_hubCaller;
        if (isNull _caller || {isNil "ALiVE_hub_registry"} || {!(_netId in ALiVE_hub_registry)}) exitWith {};
        private _e = ALiVE_hub_registry get _netId;
        private _hub = _netId call BIS_fnc_objectFromNetId;
        if (isNull _hub) exitWith {};
        private _may = (["isAdmin", [_caller]] call ALIVE_fnc_hub)
            || {(["unitSide", [_caller]] call ALIVE_fnc_hub) == (_e select 0) && {["mayDismantle", [_caller, _hub]] call ALIVE_fnc_hub}};
        if (!_may) exitWith {
            ["notify", ["STR_ALIVE_HUB_REFUSED_NOT_ALLOWED", []]] remoteExecCall ["ALIVE_fnc_hubManage", owner _caller];
            ["ALiVE Logistics Hub - %1 asked to rename %2, refused: Who Can Dismantle doesn't let them", name _caller, _netId] call ALiVE_fnc_dump;
        };
        _name = ["cleanName", [_name]] call ALIVE_fnc_hub;
        _hub setVariable ["ALiVE_hub_name", _name, true];
        _e set [9, _name];
        ["ALiVE Logistics Hub - %1 named %2 at %3 [%4]", name _caller, typeOf _hub, mapGridPosition _hub, _name] call ALiVE_fnc_dump;
        // a Zeus's hub is kept over a restart under its name
        if ((_e param [11, 0]) > 0) then { ["permSave"] call ALIVE_fnc_hub };
        if (_name == "") then {
            ["notify", ["STR_ALIVE_HUB_RENAME_CLEARED", []]] remoteExecCall ["ALIVE_fnc_hubManage", owner _caller];
        } else {
            ["notify", ["STR_ALIVE_HUB_RENAMED", [_name]]] remoteExecCall ["ALIVE_fnc_hubManage", owner _caller];
        };
        _result = true;
    };

    case "init": {
        _args params [["_logic", objNull, [objNull]]];
        if (isNull _logic || {!isServer}) exitWith {};
        if !(isNil {_logic getVariable "ALiVE_hub_settings"}) exitWith {};
        _logic setVariable ["moduleType", "ALIVE_HUB"];
        _logic setVariable ["startupComplete", false];

        // Settings: a Combo arrives as text, an Edit as text or (an older save) a number
        private _text = { params ["_name", "_default"]; private _v = _logic getVariable [_name, _default]; if (_v isEqualType "") then { _v } else { str _v } };
        private _side = toUpper (["hub_side", "WEST"] call _text);
        if !(_side in ["WEST", "EAST", "GUER"]) then { _side = "WEST" };
        private _radius = parseNumber (["hub_radius", "30"] call _text);
        if (_radius <= 0) then { _radius = 30 };
        _radius = (_radius max 2) min 200;
        private _who = toUpper (["hub_collect_who", "SIDE"] call _text);
        _who = ["filter", [_who, ["SIDE", "LEADER", "OWNER", "ITEM", "LIST"]]] call ALiVE_fnc_siteWho;
        private _names = ["hub_collect_list", ""] call _text;
        private _dismantle = (toLower (["hub_dismantle", "true"] call _text)) in ["true", "1", "yes"];
        private _dismantleTime = parseNumber (["hub_dismantle_time", "15"] call _text);
        if (_dismantleTime <= 0) then { _dismantleTime = 15 };
        _dismantleTime = (_dismantleTime max 1) min 120;
        private _repairTime = (parseNumber (["hub_repair_time", "0"] call _text)) max 0;
        private _dWho = toUpper (["hub_dismantle_who", "SIDE"] call _text);
        _dWho = ["filter", [_dWho, ["SIDE", "LEADER", "OWNER", "ITEM", "LIST"]]] call ALiVE_fnc_siteWho;
        // a named list (List, or Custom and its name), read under the three lists
        private _list = toUpper (["hub_list", ""] call _text);
        if (_list == "CUSTOM") then { _list = (["hub_list_name", ""] call _text) trim [" ", 0] };
        // Trade In Vehicles: OFF, ENEMY or ANY, and the share a vehicle of the player's own side pays
        private _trade = toUpper (["hub_trade_in", "OFF"] call _text);
        if !(_trade in ["OFF", "ENEMY", "ANY"]) then { _trade = "OFF" };
        private _tradeOwn = parseNumber (["hub_trade_own", "0.75"] call _text);
        if !(_tradeOwn in [0.5, 0.75, 1]) then { _tradeOwn = 0.75 };
        // Taken When Held (Jman, 4 Nov): a down hub comes back for the enemy holding its ground when its Repair Time is up
        private _capture = (toLower (["hub_capture", "false"] call _text)) in ["true", "1", "yes"];
        // Offer AI Groups: No takes every group out of what the hub offers (#1201)
        private _groups = !((toLower (["hub_groups", "true"] call _text)) in ["false", "0", "no"]);
        private _settings = [_side, _radius, _who, _names, ["hub_only", ""] call _text, ["hub_never", ""] call _text, ["hub_also", ""] call _text,
            _dismantle, _dismantleTime, _repairTime, _dWho, ["hub_dismantle_list", ""] call _text, _list, _trade, _tradeOwn, _capture, _groups];
        if (_trade != "OFF") then { ALiVE_hub_tradeOn = true; publicVariable "ALiVE_hub_tradeOn" };
        _logic setVariable ["ALiVE_hub_settings", _settings, true];
        // Set Down At: a marker name or object classes, read by setDownAt
        _logic setVariable ["ALiVE_hub_setDownText", (["hub_setdown", ""] call _text) trim [" ", 0], true];
        // the module's lists in the RPT now, whichever of it and the tablet starts first
        ["catalogueRules", [_logic]] call ALIVE_fnc_hub;

        private _debugOn = (toLower (["hub_debug", "false"] call _text)) in ["true", "1", "yes"];
        if (_debugOn) then { ALiVE_hub_debug = true; publicVariable "ALiVE_hub_debug" };

        if (isNil "ALiVE_hub_registry") then { ALiVE_hub_registry = createHashMap };
        if (isNil "ALiVE_hub_modules") then { ALiVE_hub_modules = [] };
        if (isNil "ALiVE_hub_list") then { ALiVE_hub_list = [] };
        ALiVE_hub_modules pushBackUnique _logic;
        // an admin's change from before a restart, when the mission saves
        ["permLoad", [_logic]] call ALIVE_fnc_hub;

        // What the module is synced to. Collect needs Player Combat Logistics; Military Logistics
        // is what pays for it.
        private _synced = synchronizedObjects _logic;
        private _collect = (_synced findIf { typeOf _x == "ALiVE_SUP_PLAYER_RESUPPLY" }) > -1;
        private _mlMods = _synced select { typeOf _x == "ALiVE_mil_logistics" };
        _logic setVariable ["ALiVE_hub_collect", _collect, true];
        // for the Manage Hub window: whether the AI Commanders supply from these hubs
        _logic setVariable ["ALiVE_hub_supplies", _mlMods isNotEqualTo [], true];
        if (!_collect && {_mlMods isEqualTo []}) then {
            ["ALiVE Logistics Hub: the module at %1 is synced to neither Player Combat Logistics nor Military Logistics, so its hubs do nothing. Sync it to one or both.", mapGridPosition _logic] call ALiVE_fnc_dumpR;
        };

        // The hubs: the objects synced to it, as a static object
        private _hubs = [];
        {
            private _o = _x;
            switch (true) do {
                case (_o isKindOf "Logic"): {};
                case (_o isKindOf "EmptyDetector"): {
                    ["ALiVE Logistics Hub: a trigger is synced to the module at %1; a hub must be an object, so it is left out", mapGridPosition _logic] call ALiVE_fnc_dumpR;
                };
                case (_o isKindOf "AllVehicles"): {
                    ["ALiVE Logistics Hub: %1 is a vehicle or a soldier; a hub must be a static object, so it is left out", typeOf _o] call ALiVE_fnc_dumpR;
                };
                case (isSimpleObject _o): {
                    ["ALiVE Logistics Hub: %1 at %2 is a simple object, which can't carry what players' machines read, so it is left out", typeOf _o, mapGridPosition _o] call ALiVE_fnc_dumpR;
                };
                case ((_o call BIS_fnc_netId) in ALiVE_hub_registry): {
                    ["ALiVE Logistics Hub: %1 at %2 is synced to two Hub modules; the first one keeps it", typeOf _o, mapGridPosition _o] call ALiVE_fnc_dumpR;
                };
                default { _hubs pushBack _o };
            };
        } forEach _synced;
        // Build Hubs (#1091): OFF, FIELDHQ, HQ or FIELDHQ_HQ, with Most Built Hubs and Spacing
        // and At Supply Points (SUPPLY, alone or after the others), with Supply Point Age and what those hubs offer
        private _build = toUpper (["hub_build", "OFF"] call _text);
        if !(_build in ["OFF", "FIELDHQ", "HQ", "FIELDHQ_HQ", "SUPPLY", "FIELDHQ_SUPPLY", "HQ_SUPPLY", "FIELDHQ_HQ_SUPPLY"]) then { _build = "OFF" };
        private _buildParts = _build splitString "_";
        private _buildAge = parseNumber (["hub_build_age", "10"] call _text);
        if (_buildAge <= 0) then { _buildAge = 10 };
        _buildAge = ((round _buildAge) min 120) * 60;
        // supply point hubs offer supplies and ammo only unless the module says the full catalogue
        _logic setVariable ["ALiVE_hub_supplyCut", toUpper (["hub_build_supply_offer", "SUPPLIES"] call _text) != "FULL", true];
        // Hubs In Buildings: NEVER (a layout on open ground), PREFER (a building near the spot, else a layout), ONLY
        private _inBuildings = toUpper (["hub_build_buildings", "NEVER"] call _text);
        if !(_inBuildings in ["NEVER", "PREFER", "ONLY"]) then { _inBuildings = "NEVER" };
        _logic setVariable ["ALiVE_hub_inBuildings", _inBuildings];
        // MCS Containers At Built Hubs: with MCS loaded, a hub built from a layout is an MCS command post with a
        // medical container beside it (ALiVE_fnc_MCSCompat "hubContainers")
        _logic setVariable ["ALiVE_hub_mcs", (toLower (["hub_build_mcs", "false"] call _text)) == "true" && {!isNil "ALiVE_fnc_MCSCompat"} && {["loaded"] call ALiVE_fnc_MCSCompat}];
        private _buildMax = parseNumber (["hub_build_max", "3"] call _text);
        if (_buildMax <= 0) then { _buildMax = 3 };
        _buildMax = (round _buildMax) min 20;
        private _buildSpacing = ((parseNumber (["hub_build_spacing", "1000"] call _text)) max 0) min 10000;
        if (_hubs isEqualTo [] && {_build == "OFF"}) then {
            ["ALiVE Logistics Hub: no object is synced to the module at %1, so it has no hubs", mapGridPosition _logic] call ALiVE_fnc_dumpR;
        };
        _logic setVariable ["ALiVE_hub_mlMods", _mlMods];
        { ["tag", [_x, _logic]] call ALIVE_fnc_hub } forEach _hubs;
        publicVariable "ALiVE_hub_list";
        // every player's machine, joining later too, keeps the hubs on its map
        ["markers", []] remoteExec ["ALIVE_fnc_hub", 0, "ALiVE_hub_markers"];
        // Trade In too: a mission whose own side's hub had it off showed no action and nothing in the RPT (#1116)
        ["ALiVE Logistics Hub: %1 hubs of side %2, radius %3 m, Who Can Collect [%4], Collect %5, enemy can dismantle %6, repair %7 s, Who Can Dismantle [%8], Trade In %9%10",
            count _hubs, _side, _radius, _who, ["off (not synced to Player Combat Logistics)", "on"] select _collect, _dismantle, _repairTime, _dWho,
            _trade, ["", format [" (own side pays %1)", _tradeOwn]] select (_trade == "ANY")] call _debug;

        // The side's catalogue, what can't work, and the hubs' place in the supply network, worked
        // out off the frame
        [_logic, _side, _collect, _mlMods, _hubs] spawn {
            params ["_logic", "_side", "_collect", "_mlMods", "_hubs"];
            if (_collect) then { ["sideCatalogue", [_side]] call ALIVE_fnc_hub };
            private _commanderSides = {
                ((synchronizedObjects _this) select { (_x getVariable ["moduleType", ""]) == "ALIVE_OPCOM" && {!isNil {_x getVariable "handler"}} }) apply { [_x getVariable "handler", "side", ""] call ALIVE_fnc_hashGet }
            };
            if (_collect) then {
                // Asked once one serving the side is ready, or once every one has started: asked when the first
                // was ready, the side's own (still starting, on a big mission some minutes later) was missed and
                // the warning blamed a mission that was set up right (#1169)
                private _mls = (entities "Module_F") select { typeOf _x == "ALiVE_mil_logistics" };
                private _fnc_served = { (_mls findIf { _x getVariable ["initialAnalysisComplete", false] && {_side in (_x call _commanderSides)} }) > -1 };
                private _t0 = time;
                waitUntil { sleep 5; time - _t0 > 1200 || _fnc_served || {(_mls findIf { !(_x getVariable ["initialAnalysisComplete", false]) }) < 0} };
                private _served = [-1, 0] select (call _fnc_served);
                if (_served < 0) then {
                    ["ALiVE Logistics Hub: Collect is on at the module at %1, but no Military Logistics module serves side %2, so requisitions at these hubs will be refused", mapGridPosition _logic, _side] call ALiVE_fnc_dumpR;
                };
            };
            // Supply points: once Military Logistics has set up its network, after its first look at
            // the objectives
            if (_mlMods isEqualTo []) exitWith {};
            private _t1 = time;
            waitUntil { sleep 5; time - _t1 > 600 || {(_mlMods findIf { !(_x getVariable ["initialAnalysisComplete", false]) }) < 0} };
            // Only now: an AI Commander sets up its side some time after the mission starts, so checked
            // straight away (with Collect off nothing waited first) every commander looked missing (RaptorSKA, Discord)
            {
                if !(_side in (_x call _commanderSides)) then {
                    ["ALiVE Logistics Hub: the Military Logistics module at %1 has no AI Commander of side %2, so the hubs of the module at %3 are no supply point for it", mapGridPosition _x, _side, mapGridPosition _logic] call ALiVE_fnc_dumpR;
                };
            } forEach _mlMods;
            if (isNil "ALIVE_ML_supplyNetwork") exitWith {
                ["ALiVE Logistics Hub: Military Logistics has no supply network after 10 minutes, so the hubs of the module at %1 are no supply point", mapGridPosition _logic] call ALiVE_fnc_dumpR;
            };
            { ["nodeAdd", [_x]] call ALIVE_fnc_hub } forEach _hubs;
        };
        if ("FIELDHQ" in _buildParts || {"HQ" in _buildParts}) then { ["build", [_logic, _build, _buildMax, _buildSpacing]] spawn ALIVE_fnc_hub };
        if ("SUPPLY" in _buildParts) then { ["supplyWatch", [_logic, _buildMax, _buildSpacing, _buildAge]] spawn ALIVE_fnc_hub };

        _logic setVariable ["startupComplete", true, true];
    };

    // Build Hubs (#1091): small supplies layouts that become hubs of this module, as if they had been synced in Eden,
    // where the side's logistics already runs from. At Field HQ: beside each Field HQ Military Placement sets out
    // for the side (the Military Placement modules synced to this one, or with none synced, every one of the side).
    // At HQ: at each AI Commander of the side, the spot its logistics sets off from (the commanders synced to this
    // module, else those synced to its Military Logistics modules, else every one of the side). Field HQs first,
    // then HQs, up to Most Built Hubs, and none within Spacing of another hub of the side. From there each is an
    // ordinary hub: Collect, the catalogue, losing and repair, its marker and its place as a supply point.
    case "build": {
        _args params [["_logic", objNull, [objNull]], ["_mode", "OFF", [""]], ["_max", 3, [0]], ["_spacing", 1000, [0]]];
        if (!isServer || {isNull _logic}) exitWith {};
        private _side = (["settings", [_logic]] call ALIVE_fnc_hub) select 0;
        private _synced = synchronizedObjects _logic;
        private _where = mapGridPosition _logic;
        // [kind, centre, envelope, faction, source module]
        private _sites = [];
        private _t0 = time;
        private _parts = _mode splitString "_";
        if ("FIELDHQ" in _parts) then {
            private _isMP = { typeOf _this == "ALiVE_mil_placement" };
            private _mps = _synced select { _x call _isMP };
            private _named = _mps isNotEqualTo [];
            if (!_named) then { _mps = (entities "Module_F") select { _x call _isMP } };
            if (_mps isEqualTo []) exitWith {
                // to the server log only when the module builds at HQs too: those still get their hubs, and a
                // mission placing its HQs with Custom placement (no Field HQs) read it as an error (#1178)
                private _msg = format ["ALiVE Logistics Hub: Build Hubs is At Field HQ at the module at %1, but the mission has no Military Placement module, so no hub is built at a Field HQ", _where];
                if ("HQ" in _parts) then { [_msg] call ALiVE_fnc_dump } else { [_msg] call ALiVE_fnc_dumpR };
            };
            // a Field HQ is set out during Military Placement's start; wait for all of them to finish
            waitUntil { sleep 5; time - _t0 > 900 || {(_mps findIf { !(_x getVariable ["startupComplete", false]) }) < 0} };
            {
                private _fhq = _x getVariable ["ALiVE_fieldHQ", []];
                switch (true) do {
                    case (_fhq isEqualTo []): {
                        if (_named) then {
                            ["ALiVE Logistics Hub: the Military Placement module at %1 set out no Field HQ (Create Field HQ off, no HQ objective or no clear spot), so no hub is built there", mapGridPosition _x] call ALiVE_fnc_dumpR;
                        };
                    };
                    case ((str ((_fhq select 2) call ALiVE_fnc_factionSide)) != _side): {
                        if (_named) then {
                            ["ALiVE Logistics Hub: the Military Placement module at %1 is faction %2, not of the hub's side %3, so no hub is built there", mapGridPosition _x, _fhq select 2, _side] call ALiVE_fnc_dumpR;
                        };
                    };
                    default { _sites pushBack ["FIELDHQ", _fhq select 0, _fhq select 1, _fhq select 2, _x] };
                };
            } forEach _mps;
        };
        if ("HQ" in _parts) then {
            private _isOP = { typeOf _this == "ALiVE_mil_opcom" };
            private _ops = _synced select { _x call _isOP };
            private _named = _ops isNotEqualTo [];
            if (!_named) then {
                { _ops append ((synchronizedObjects _x) select { _x call _isOP }) } forEach (_logic getVariable ["ALiVE_hub_mlMods", []]);
                _ops = _ops arrayIntersect _ops;
            };
            if (_ops isEqualTo []) then { _ops = (entities "Module_F") select { _x call _isOP } };
            if (_ops isEqualTo []) exitWith {
                ["ALiVE Logistics Hub: Build Hubs is At HQ at the module at %1, but the mission has no AI Commander module, so no hub is built at an HQ", _where] call ALiVE_fnc_dumpR;
            };
            waitUntil { sleep 5; time - _t0 > 900 || {(_ops findIf { isNil {_x getVariable "handler"} }) < 0} };
            {
                private _h = _x getVariable "handler";
                private _pos = position _x;
                if (isNil "_h") then {
                    ["ALiVE Logistics Hub: the AI Commander at %1 had not started after 15 minutes, so no hub is built at it", mapGridPosition _x] call ALiVE_fnc_dumpR;
                } else {
                    private _facs = [_h, "factions", []] call ALIVE_fnc_hashGet;
                    switch (true) do {
                        case (([_h, "side", ""] call ALIVE_fnc_hashGet) != _side): {
                            if (_named) then {
                                ["ALiVE Logistics Hub: the AI Commander at %1 is not of the hub's side %2, so no hub is built at it", mapGridPosition _x, _side] call ALiVE_fnc_dumpR;
                            };
                        };
                        // a commander starting from a ship, or one left over water: no ground to build on
                        case (surfaceIsWater _pos): {
                            ["ALiVE Logistics Hub: the AI Commander at %1 stands over water, so no hub is built at it", mapGridPosition _x] call ALiVE_fnc_dumpR;
                        };
                        case (_facs isEqualTo []): {};
                        default { _sites pushBack ["HQ", _pos, 0, _facs select 0, _x] };
                    };
                };
            } forEach _ops;
        };
        if (_sites isEqualTo []) exitWith {};
        // ALiVE Data puts the saved layouts back during its start; the built hubs on them are tagged again from the save
        if (["ALiVE_sys_data"] call ALiVE_fnc_isModuleAvailable) then {
            private _t2 = diag_tickTime;
            waitUntil { sleep 1; (!isNil "ALIVE_sys_data" && {ALIVE_sys_data getVariable ["startupComplete", false]}) || {diag_tickTime - _t2 > 300} };
        };
        if !(isNil QMOD(COMPOSITIONS_LOADED)) exitWith {
            ["ALiVE Logistics Hub: the layouts came from the saved mission, so the module at %1 builds no hub this time; the hubs built before the restart come back on them", _where] call ALiVE_fnc_dumpR;
        };
        private _built = [];
        {
            _x params ["_kind", "_centre", "_env", "_faction", "_src"];
            private _label = ["the AI Commander's HQ", "the Field HQ"] select (_kind == "FIELDHQ");
            private _others = (missionNamespace getVariable ["ALiVE_hub_list", []]) select { !isNull _x && {((_x getVariable ["ALiVE_hub", []]) param [0, ""]) == _side} };
            // the nearest hub of the side, so the RPT names the one that is in the way
            private _nearD = 1e9;
            { _nearD = _nearD min (_x distance2D _centre) } forEach _others;
            switch (true) do {
                // two Hub modules of a side build one hub at a place, not two
                case (!isNull (_src getVariable ["ALiVE_hub_builtHere", objNull])): {};
                case (count _built >= _max): {
                    ["ALiVE Logistics Hub: the module at %1 has built its Most Built Hubs (%2), so none at %3 at %4", _where, _max, _label, mapGridPosition _centre] call ALiVE_fnc_dumpR;
                };
                case (_nearD < _spacing): {
                    ["ALiVE Logistics Hub: a hub of side %1 stands %2 m from %3 at %4, inside the Spacing of %5 m, so no hub is built there", _side, round _nearD, _label, mapGridPosition _centre, _spacing] call ALiVE_fnc_dumpR;
                };
                default {
                    private _hub = ["buildAt", [_logic, _centre, _env, _faction, _kind]] call ALIVE_fnc_hub;
                    if (!isNil "_hub" && {!isNull _hub}) then { _src setVariable ["ALiVE_hub_builtHere", _hub]; _built pushBack _hub };
                };
            };
        } forEach _sites;
        ["ALiVE Logistics Hub: the module at %1 built %2 hubs of side %3: %4", _where, count _built, _side,
            _built apply { [_x getVariable ["ALiVE_hub_built", ""], typeOf _x, mapGridPosition _x] }] call ALiVE_fnc_dumpR;
        if (_built isEqualTo []) exitWith {};
        publicVariable "ALiVE_hub_list";
        // kept over a restart with ALiVE Data
        ["permSave"] call ALIVE_fnc_hub;
        // their place in the supply network, as for the synced hubs
        private _mlMods = _logic getVariable ["ALiVE_hub_mlMods", []];
        if (_mlMods isEqualTo []) exitWith {};
        private _t1 = time;
        waitUntil { sleep 5; time - _t1 > 600 || {(_mlMods findIf { !(_x getVariable ["initialAnalysisComplete", false]) }) < 0} };
        if (isNil "ALIVE_ML_supplyNetwork") exitWith {};
        { ["nodeAdd", [_x]] call ALIVE_fnc_hub } forEach _built;
    };

    // At Supply Points (#1091): every minute, the places Military Logistics has delivered to for the side's commanders
    // and still has units at (its supply network's delivery nodes). One that has stood for Supply Point Age gets a
    // hub, the oldest first, one a minute, within Most Built Hubs (every hub the module built counts, bar ones lost
    // for good) and never within Spacing, or 500 m, of a hub of the side: a delivery within 500 m of one merges into it.
    // From then on it is an ordinary hub: it stays while it stands, whatever becomes of the delivered units.
    case "supplyWatch": {
        _args params [["_logic", objNull, [objNull]], ["_max", 3, [0]], ["_spacing", 1000, [0]], ["_age", 600, [0]]];
        if (!isServer || {isNull _logic}) exitWith {};
        private _side = (["settings", [_logic]] call ALIVE_fnc_hub) select 0;
        private _where = mapGridPosition _logic;
        private _mlMods = _logic getVariable ["ALiVE_hub_mlMods", []];
        if (_mlMods isEqualTo []) exitWith {
            ["ALiVE Logistics Hub: Build Hubs at the module at %1 includes At Supply Points, but the module is not synced to Military Logistics, where the supply points come from, so no hub is built at one", _where] call ALiVE_fnc_dumpR;
        };
        private _t0 = time;
        waitUntil { sleep 10; time - _t0 > 900 || {(_mlMods findIf { !(_x getVariable ["initialAnalysisComplete", false]) }) < 0} };
        if (isNil "ALIVE_ML_supplyNetwork") exitWith {
            ["ALiVE Logistics Hub: Military Logistics has no supply network after 15 minutes, so the module at %1 builds no hub at a supply point", _where] call ALiVE_fnc_dumpR;
        };
        // after a restart the hubs built before it are back first, so they count
        if (["ALiVE_sys_data"] call ALiVE_fnc_isModuleAvailable) then {
            private _t2 = diag_tickTime;
            waitUntil { sleep 1; (!isNil "ALIVE_sys_data" && {ALIVE_sys_data getVariable ["startupComplete", false]}) || {diag_tickTime - _t2 > 300} };
            sleep 30;
        };
        private _factions = ["commanderFactions", [_side, _mlMods]] call ALIVE_fnc_hub;
        if (_factions isEqualTo []) exitWith {
            ["ALiVE Logistics Hub: the Military Logistics synced to the module at %1 serves no AI Commander of side %2, so no hub is built at a supply point", _where, _side] call ALiVE_fnc_dumpR;
        };
        private _gap = _spacing max 500;
        private _repair = ((["settings", [_logic]] call ALIVE_fnc_hub) select 9) > 0;
        ["ALiVE Logistics Hub: the module at %1 builds hubs at supply points of %2 that have stood %3 min, up to %4 built hubs, %5 m apart", _where, _factions, round (_age / 60), _max, round _gap] call _debug;
        // [first seen, position, faction] by faction and position to the metre
        private _seen = createHashMap;
        private _full = false;
        while { !isNull _logic } do {
            sleep 60;
            // working, or down and coming back: a hub lost for good no longer counts or blocks its ground
            private _counts = { (_this select 1) || {_repair} };
            private _mine = (values ALiVE_hub_registry) select { (_x param [2, objNull]) isEqualTo _logic && {(_x param [12, ""]) != ""} && {_x call _counts} };
            if (count _mine >= _max) then {
                if (!_full) then {
                    _full = true;
                    ["ALiVE Logistics Hub: the module at %1 has built its Most Built Hubs (%2), so no more at supply points", _where, _max] call ALiVE_fnc_dumpR;
                };
                continue;
            };
            _full = false;
            private _now = time;
            private _live = [];
            private _plain = 0;
            {
                private _fac = _x;
                {
                    if (!(_x param [2, false]) && {(_x param [3, ""]) != "HUB"}) then { _plain = _plain + 1 };
                    if (!(_x param [2, false]) && {(_x param [3, ""]) != "HUB"} && {((_x param [1, []]) findIf { !isNil {[ALIVE_profileHandler, "getProfile", _x] call ALIVE_fnc_profileHandler} }) > -1}) then {
                        private _p = _x select 0;
                        private _key = format ["%1:%2:%3", _fac, round (_p select 0), round (_p select 1)];
                        _live pushBack _key;
                        if !(_key in _seen) then { _seen set [_key, [_now, _p, _fac]] };
                    };
                } forEach ([ALIVE_ML_supplyNetwork, _fac, []] call ALIVE_fnc_hashGet);
            } forEach _factions;
            { if !(_x in _live) then { _seen deleteAt _x } } forEach (keys _seen);
            private _others = (missionNamespace getVariable ["ALiVE_hub_list", []]) select {
                !isNull _x && {((_x getVariable ["ALiVE_hub", []]) param [0, ""]) == _side}
                && {(ALiVE_hub_registry getOrDefault [_x call BIS_fnc_netId, []]) call { _this isNotEqualTo [] && {(_this select 1) || {((["settings", [_this select 2]] call ALIVE_fnc_hub) select 9) > 0}} }}
            };
            private _pick = [];
            {
                _y params ["_since", "_p", "_fac"];
                if (_now - _since >= _age && {_pick isEqualTo [] || {_since < (_pick select 0)}} && {(_others findIf { (_x distance2D _p) < _gap }) < 0}) then {
                    _pick = [_since, _p, _fac, _x];
                };
            } forEach _seen;
            if (_pick isEqualTo []) then {
                // each waiting supply point: grid, seconds it has stood, metres to the nearest hub of the side
                ["ALiVE Logistics Hub: the module at %1 sees %2 delivery point(s), %3 with live units; none ready yet: %4", _where, _plain, count _seen,
                    (values _seen) apply { private _v = _x; [mapGridPosition (_v select 1), round (_now - (_v select 0)),
                        [round selectMin (_others apply { _x distance2D (_v select 1) }), -1] select (_others isEqualTo [])] }] call _debug;
                continue;
            };
            _pick params ["", "_p", "_fac", "_key"];
            // tried once: with no clear spot it is tried again after another Supply Point Age
            _seen deleteAt _key;
            private _hub = ["buildAt", [_logic, _p, 0, _fac, "SUPPLY"]] call ALIVE_fnc_hub;
            if (isNil "_hub" || {isNull _hub}) then { continue };
            ["ALiVE Logistics Hub: the module at %1 built a hub at the supply point at %2 (%3), %4 m from it", _where, mapGridPosition _p, _fac, round (_hub distance2D _p)] call ALiVE_fnc_dumpR;
            publicVariable "ALiVE_hub_list";
            ["permSave"] call ALIVE_fnc_hub;
            ["nodeAdd", [_hub]] call ALIVE_fnc_hub;
        };
    };

    case "buildAt": {
        _args params [["_logic", objNull, [objNull]], ["_centre", [0,0,0], [[]]], ["_clear", 0, [0]], ["_faction", "", [""]], ["_kind", "FIELDHQ", [""]]];
        _result = objNull;
        private _label = switch (_kind) do { case "FIELDHQ": {"the Field HQ"}; case "SUPPLY": {"the supply point"}; default {"the AI Commander's HQ"} };
        // Hubs In Buildings: a building first, as far out as the layout search below would go
        private _inBuildings = _logic getVariable ["ALiVE_hub_inBuildings", "NEVER"];
        if (_inBuildings != "NEVER") then {
            _result = ["buildInside", [_logic, _centre, switch (_kind) do { case "HQ": {400}; case "SUPPLY": {300}; default {150} }, _kind]] call ALIVE_fnc_hub;
        };
        if (!isNull _result) exitWith {};
        if (_inBuildings == "ONLY") exitWith {
            ["ALiVE Logistics Hub: no building that can hold a hub near %1 at %2, and Hubs In Buildings is Only, so none is built there", _label, mapGridPosition _centre] call ALiVE_fnc_dumpR;
        };
        private _compType = ["Military", "Guerrilla"] select ((_faction call ALiVE_fnc_factionSide) == RESISTANCE);
        private _comp = selectRandom ([_compType, ["Supplies"], ["Small"], _faction] call ALiVE_fnc_getCompositions);
        if (isNil "_comp") then { _comp = selectRandom ([_compType, ["FieldHQ"], ["Small"], _faction] call ALiVE_fnc_getCompositions) };
        if (isNil "_comp") exitWith {
            ["ALiVE Logistics Hub: no Supplies or Field HQ layout of size Small for faction %1, so no hub is built at %2 at %3", _faction, _label, mapGridPosition _centre] call ALiVE_fnc_dumpR;
        };
        private _env = [_comp] call ALiVE_fnc_getCompositionRadius;
        // both envelopes are diameters: the layout stands clear of what is at the centre by half of each, and 5 m
        private _gap = (_clear + _env) / 2 + 5;
        // A commander usually stands in a base, among roads, runways and buildings, where the open-ground check of a
        // Field HQ finds nothing (Stratis Air Base, NUC 20 Nov): there the roadside check and a wider search
        // A supply point is often a town or a held objective: open ground first, then the roadside check
        private _searches = switch (_kind) do { case "HQ": {[["military", 400]]}; case "SUPPLY": {[["fieldhq", 150], ["military", 300]]}; default {[["fieldhq", 150]]} };
        private _spot = [];
        private _reach = 150;
        {
            _x params ["_mode", "_far"];
            _reach = _far;
            for "_try" from 1 to 10 do {
                if (_spot isNotEqualTo []) exitWith {};
                private _found = [_centre getPos [_gap + 10, random 360], 20 + (_reach - 20) * _try / 10, _env, _mode] call ALiVE_fnc_findCompositionSpawnPosition;
                if (count _found > 0 && {((_found select 0) distance2D _centre) >= _gap}) then { _spot = _found };
            };
        } forEach _searches;
        if (_spot isEqualTo []) exitWith {
            ["ALiVE Logistics Hub: no clear spot for a hub within %1 m of %2 at %3, so none is built there", round (_gap + _reach + 10), _label, mapGridPosition _centre] call ALiVE_fnc_dumpR;
        };
        private _pos = _spot select 0;
        // facing the centre
        private _dir = _pos getDir _centre;
        [_comp, _pos, _dir, _faction] call ALiVE_fnc_spawnComposition;
        private _made = (_pos nearestObject "ALIVE_DemoCharge_Remote_Ammo") getVariable ["ALiVE_x_lib_COMPOSITION_OBJECTS", []];
        // the counter: an ammo box, else the biggest crate, container or box of the layout
        private _rank = {
            if (_this isKindOf "ReammoBox_F") exitWith { 3 };
            if ((toLower typeOf _this) regexMatch ".*(cargobox|cargo10|cargo20|cargonet|paperbox|crate|milboxes|woodenbox).*") exitWith { 2 };
            0
        };
        private _counter = objNull;
        private _score = -1;
        {
            if (!isNull _x && {alive _x} && {!isSimpleObject _x} && {!(_x isKindOf "AllVehicles")}) then {
                private _r = _x call _rank;
                if (_r > 0) then {
                    private _s = _r * 1000 + sizeOf typeOf _x;
                    if (_s > _score) then { _score = _s; _counter = _x };
                };
            };
        } forEach _made;
        // a layout with no crate in it gets one
        if (isNull _counter) then {
            _counter = createVehicle ["Land_CargoBox_V1_F", _pos, [], 3, "NONE"];
            _counter setDir _dir;
        };
        // MCS Containers At Built Hubs: the command post is the hub instead, the layout's crates stay as they are
        if (_logic getVariable ["ALiVE_hub_mcs", false]) then {
            private _mcs = ["hubContainers", [_pos, (["settings", [_logic]] call ALIVE_fnc_hub) select 0, "Logistics Hub"]] call ALiVE_fnc_MCSCompat;
            if (_mcs isEqualType [] && {count _mcs == 2} && {!isNull (_mcs select 0)}) then { _counter = _mcs select 0 };
        };
        if ((_counter getVariable ["ALiVE_hub_name", ""]) == "") then {
            _counter setVariable ["ALiVE_hub_name", localize (["kindKey", [_kind]] call ALIVE_fnc_hub)];
        };
        _counter setVariable ["ALiVE_hub_built", _kind, true];
        // saved over a restart as the Zeus hubs are, under 3
        _counter setVariable ["ALiVE_hub_zeus", 3];
        ["tag", [_counter, _logic]] call ALIVE_fnc_hub;
        ["ALiVE Logistics Hub: built %1 at %2 (%3 m from %4), hub object %5", configName _comp, mapGridPosition _pos, round (_pos distance2D _centre), _label, typeOf _counter] call _debug;
        _result = _counter;
    };

    // A hub inside a building: the nearest House or Building within reach that an insurgent installation could also use
    // (enterable, can be destroyed, big enough, no tower, nothing installed in it), not the one at the centre (a Field HQ's
    // own) and none another hub stands in, with at least one indoor spot under its roof. The hub's crate goes on the lowest
    // one, a crate and a sack on the next two where the building has them;
    // the building is the layout. Only the hub's crate comes back after a restart, as for the layouts' other objects.
    case "buildInside": {
        _args params [["_logic", objNull, [objNull]], ["_centre", [0,0,0], [[]]], ["_reach", 150, [0]], ["_kind", "FIELDHQ", [""]]];
        _result = objNull;
        if (isNil "ALiVE_fnc_INS_buildingSuitable") then { call ALiVE_fnc_INS_helpers };
        private _hubs = (missionNamespace getVariable ["ALiVE_hub_list", []]) select { !isNull _x };
        // indoor spots of this building only, with a roof over them, lowest first
        private _indoor = {
            private _s = ([_this] call ALIVE_fnc_getBuildingPositions) select {
                private _a = ATLtoASL _x;
                lineIntersects [_a vectorAdd [0, 0, 0.5], _a vectorAdd [0, 0, 2.5]]
            };
            [_s, [], { _x select 2 }, "ASCEND"] call BIS_fnc_sortBy
        };
        private _spots = [];
        private _near = nearestObjects [_centre, ["House", "Building"], _reach];
        // why each building was passed over, for the RPT when none will do
        private _why = [0, 0, 0, 0];
        private _i = _near findIf {
            private _b = _x;
            switch (true) do {
                case ((_b distance2D _centre) <= 12 || {!alive _b}): { _why set [0, (_why select 0) + 1]; false };
                case ((_hubs findIf { (_x distance2D _b) < 25 }) > -1): { _why set [1, (_why select 1) + 1]; false };
                case !([_b] call ALiVE_fnc_INS_buildingSuitable): { _why set [2, (_why select 2) + 1]; false };
                default {
                    _spots = _b call _indoor;
                    if (_spots isEqualTo []) then { _why set [3, (_why select 3) + 1] };
                    _spots isNotEqualTo []
                };
            }
        };
        if (_i < 0) exitWith {
            ["ALiVE Logistics Hub: %1 buildings within %2 m of %3: %4 at the centre or destroyed, %5 with a hub in them, %6 unsuitable (not enterable, cannot be destroyed, too small, a tower, or holding an installation), %7 with no spot under the roof", count _near, _reach, mapGridPosition _centre, _why select 0, _why select 1, _why select 2, _why select 3] call _debug;
        };
        private _building = _near select _i;
        private _counter = createVehicle ["Land_PaperBox_closed_F", [0, 0, 0], [], 0, "CAN_COLLIDE"];
        _counter setPosATL (_spots select 0);
        _counter setDir (random 360);
        {
            if (count _spots > _forEachIndex + 1) then {
                private _o = createVehicle [_x, [0, 0, 0], [], 0, "CAN_COLLIDE"];
                _o setPosATL (_spots select (_forEachIndex + 1));
                _o setDir (random 360);
            };
        } forEach ["Land_WoodenCrate_01_F", "Land_Sack_F"];
        _counter setVariable ["ALiVE_hub_name", localize (["kindKey", [_kind]] call ALIVE_fnc_hub)];
        _counter setVariable ["ALiVE_hub_built", _kind, true];
        _counter setVariable ["ALiVE_hub_zeus", 3];
        _counter setVariable ["ALiVE_hub_building", typeOf _building, true];
        ["tag", [_counter, _logic]] call ALIVE_fnc_hub;
        ["ALiVE Logistics Hub: built a hub inside %1 at %2 (%3 m from the centre), hub object %4", typeOf _building, mapGridPosition _building, round (_building distance2D _centre), typeOf _counter] call _debug;
        _result = _counter;
    };

    // One object becomes a hub: in the registry, its state broadcast, on the public list, a handler for
    // its destruction and the enemy's dismantle hold action. The actions are added once and never removed:
    // their conditions read the hub's state, so they hide while it is down and show again after a repair.
    // A hub taken by the enemy keeps its new side through a rebuild, and a Zeus's through a restart: [object, module, side]
    case "tag": {
        _args params [["_hub", objNull, [objNull]], ["_logic", objNull, [objNull]], ["_sideNow", "", [""]]];
        if (!isServer || {isNull _hub} || {isNull _logic}) exitWith {};
        private _s = ["settings", [_logic]] call ALIVE_fnc_hub;
        private _side = [_s select 0, _sideNow] select (_sideNow in ["WEST", "EAST", "GUER"]);
        // BIS_fnc_netId, not netId: in single player every object has the same netId
        private _netId = _hub call BIS_fnc_netId;
        // side, alive, owning module, offers Collect, source Military Logistics modules, and what a
        // rebuild needs: class, position, direction, up vector
        // and its name, set in Eden, by a Zeus or from the Manage Hub window
        private _name = ["cleanName", [_hub getVariable ["ALiVE_hub_name", ""]]] call ALIVE_fnc_hub;
        _hub setVariable ["ALiVE_hub_name", _name, true];
        // a built hub's name was written in the server's language: each player's machine shows it in its own ("label")
        private _nameKey = ["builtKey", [_name, _hub getVariable ["ALiVE_hub_built", ""]]] call ALIVE_fnc_hub;
        if (_nameKey != "") then { _hub setVariable ["ALiVE_hub_nameKey", [_nameKey, _name], true] };
        // and who put it there (Owner in Who Can Collect and Who Can Dismantle): the player's id when a Zeus
        // placed it, nothing for a hub synced in Eden, where Owner means group leaders, as on a FOB with no deployer
        private _owner = _hub getVariable ["ALiVE_hub_owner", ""];
        if !(_owner isEqualType "") then { _owner = "" };
        _hub setVariable ["ALiVE_hub_owner", _owner, true];
        // where it was first made, kept through a rebuild, so a pause or a removal from the War Room finds it again after
        // a restart (as does where it stands now)
        private _key = _hub getVariable ["ALiVE_hub_firstKey", ""];
        if !(_key isEqualType "" && {_key != ""}) then { _key = ["keyAt", [getPosATL _hub]] call ALIVE_fnc_hub };
        _hub setVariable ["ALiVE_hub_firstKey", _key];
        private _keys = [_key, ["keyAt", [getPosATL _hub]] call ALIVE_fnc_hub];
        // removed for good from the War Room before the restart: no hub
        if ((_keys arrayIntersect (missionNamespace getVariable ["ALiVE_hub_removedKeys", []])) isNotEqualTo []) exitWith {
            ["ALiVE Logistics Hub - %1 at %2 was removed before the restart, so it is no hub", typeOf _hub, mapGridPosition _hub] call ALiVE_fnc_dump;
        };
        private _paused = (_hub getVariable ["ALiVE_hub_paused", false]) isEqualTo true
            || {(_keys arrayIntersect (missionNamespace getVariable ["ALiVE_hub_pausedKeys", []])) isNotEqualTo []};
        _hub setVariable ["ALiVE_hub_paused", _paused, true];
        if !((_hub getVariable ["ALiVE_hub_stats", []]) isEqualTypeArray [0, 0]) then { _hub setVariable ["ALiVE_hub_stats", [0, -1], true] };
        // whether a Zeus made it (ALiVE_hub_zeus: 1 on an object, 2 a container put down) or the module built it (3), kept
        // over a restart, then what a built one was built at (FIELDHQ or HQ), whether it is paused and where it was first made
        ALiVE_hub_registry set [_netId, [_side, true, _logic, _logic getVariable ["ALiVE_hub_collect", false], _logic getVariable ["ALiVE_hub_mlMods", []],
            typeOf _hub, getPosATL _hub, getDir _hub, vectorUp _hub, _name, _owner, _hub getVariable ["ALiVE_hub_zeus", 0], _hub getVariable ["ALiVE_hub_built", ""], _paused, _key]];
        _hub setVariable ["ALiVE_hub_backAt", -1, true];
        _hub setVariable ["ALiVE_hub", [_side, true, _s select 1, _logic], true];
        ALiVE_hub_list pushBackUnique _hub;

        // MPKilled, not Killed: Killed fires only where the object is local, and a crate can move to a player's machine
        _hub addMPEventHandler ["MPKilled", {
            params ["_hub"];
            // the game's own event, so it passes the check on calls from another machine (an object can be
            // deleted or destroyed inside a call a player sent)
            private _ALiVE_hubEvent = true;
            if (isServer) then { ["hubDown", [_hub call BIS_fnc_netId, true]] call ALIVE_fnc_hub };
        }];
        // deleted by Zeus or a script: down as if destroyed, so the AI stop sending convoys from an empty spot
        _hub setVariable ["ALiVE_hub_netId", _netId];
        _hub addEventHandler ["Deleted", {
            params ["_hub"];
            private _ALiVE_hubEvent = true;
            ["hubDown", [_hub getVariable ["ALiVE_hub_netId", ""], true]] call ALIVE_fnc_hub;
        }];

        private _icon = "\a3\ui_f\data\IGUI\Cfg\holdactions\holdAction_unbind_ca.paa";
        private _done = {
            params ["_target"];
            ["dismantle", [_target call BIS_fnc_netId]] remoteExecCall ["ALIVE_fnc_hubRequest", 2];
        };
        // the enemy: none of the hub's side within 60 m, as for the insurgents' roadblocks
        if (_s select 7) then {
            [_hub, localize "STR_ALIVE_HUB_ACTION_DISMANTLE", _icon, _icon,
                "_this distance2D _target < (8 max ((sizeOf typeOf _target) / 2)) && {(_target getVariable ['ALiVE_hub', []]) params [['_s', ''], ['_a', false]]; _a && {private _hs = [_s] call ALIVE_fnc_sideTextToObject; [side group _this, _hs] call BIS_fnc_sideIsEnemy && {({alive _x && {side group _x == _hs}} count (_target nearEntities [['CAManBase', 'LandVehicle', 'StaticWeapon'], 60])) == 0}}}",
                "_caller distance2D _target < (8 max ((sizeOf typeOf _target) / 2))", {}, {}, _done, {}, [], _s select 8, 6, false
            // a dedicated server has no player to hold it
            ] remoteExec ["BIS_fnc_holdActionAdd", [0, -2] select isDedicated, "ALiVE_hub_enemy_" + _netId];
        };
        // Manage Hub, for its own side, which is also where it dismantles its hub (Who Can Dismantle, admins always)
        ["action", [_hub]] remoteExec ["ALIVE_fnc_hubManage", [0, -2] select isDedicated, "ALiVE_hub_manage_" + _netId];
    };

    case "settings": {
        _args params [["_logic", objNull, [objNull]]];
        _result = if (isNull _logic) then { nil } else { _logic getVariable "ALiVE_hub_settings" };
        if (isNil "_result" || {!(_result isEqualType [])} || {count _result < 12}) then { _result = ["WEST", 10, "SIDE", "", "", "", "", true, 15, 0, "SIDE", ""] };
    };

    case "rules": {
        _args params [["_logic", objNull, [objNull]], ["_kind", "COLLECT", [""]]];
        private _dismantle = _kind == "DISMANTLE";
        _result = if (isNull _logic) then { [] } else { _logic getVariable [["ALiVE_hub_perm_collect", "ALiVE_hub_perm_dismantle"] select _dismantle, []] };
        if !(_result isEqualTypeArray ["", ""]) then {
            private _s = ["settings", [_logic]] call ALIVE_fnc_hub;
            _result = [[_s select 2, _s select 3], [_s select 10, _s select 11]] select _dismantle;
        };
    };

    // Kept per machine once the settings are there: the lists are parsed against this machine's config
    case "catalogueRules": {
        _args params [["_logic", objNull, [objNull]], ["_hub", objNull, [objNull]]];
        // a hub built at a supply point offers what the module's lists allow, cut to supplies and ammo (the
        // SUPPLIES list), unless the module offers the full catalogue there
        if (!isNull _hub && {!isNull _logic} && {(_hub getVariable ["ALiVE_hub_built", ""]) == "SUPPLY"} && {_logic getVariable ["ALiVE_hub_supplyCut", false]}) exitWith {
            _result = _logic getVariable "ALiVE_hub_catRulesSupply";
            if (isNil "_result") then {
                _result = ["merge", [["catalogueRules", [_logic]] call ALIVE_fnc_hub, ["get", "SUPPLIES"] call ALIVE_fnc_lists]] call ALIVE_fnc_lists;
                // kept only once the module's own rules are kept, so a player's machine asks again after its tablet starts
                if (!isNil {_logic getVariable "ALiVE_hub_catRules"}) then { _logic setVariable ["ALiVE_hub_catRulesSupply", _result] };
            };
        };
        _result = if (isNull _logic) then { nil } else { _logic getVariable "ALiVE_hub_catRules" };
        if (isNil "_result") then {
            private _s = if (isNull _logic) then { nil } else { _logic getVariable "ALiVE_hub_settings" };
            if (isNil "_s") exitWith { _result = createHashMap };
            private _own = ["parse", [_s select 4, _s select 5, _s select 6]] call ALIVE_fnc_PRCatalogueRules;
            if !(_s param [16, true]) then { _own set ["noGroups", true] };
            private _listName = _s param [12, ""];
            // a name no list has is Not set, as the tooltip says: the engine logs it, and the hub follows the tablet
            if (_listName isEqualType "" && {_listName != ""} && {!(isClass (missionConfigFile >> "CfgALiVELists" >> _listName) || {isClass (configFile >> "CfgALiVELists" >> _listName)})}) then {
                ["ALiVE Lists: no list named %1 (CfgALiVELists), so the Logistics Hub module at %2 is left as Not set", _listName, mapGridPosition _logic] call ALiVE_fnc_dumpR;
                if (isServer) then { ["problem", format ["the Logistics Hub at %1: List %2 isn't a list, so it's left as Not set", mapGridPosition _logic, _listName]] call ALIVE_fnc_lists };
                _listName = "";
            };
            if (_listName isEqualType "" && {_listName != ""}) then {
                _own = ["merge", [["get", _listName] call ALIVE_fnc_lists, _own, false, true]] call ALIVE_fnc_lists;
            };
            // under the tablet's rules: its Never always wins and its List's kinds stay cut, with Also
            // (the tablet's or the hub's) adding past them as it does on the tablet. The tablet's Only
            // These is already the side catalogue's, so the hub's own Only These counts here.
            private _pr = ["tabletModule"] call ALIVE_fnc_hub;
            private _prRules = if (isNull _pr) then { nil } else { _pr getVariable "pr_catalogueRules" };
            private _keep = true;
            if (isNil "_prRules" && {!isNull _pr}) then {
                // the server reads the tablet's lists itself if the hub asks first; the tablet's own
                // start clears this hub's copy. A player's machine waits for its own tablet.
                if (isServer) then { _prRules = ["parseLogic", _pr] call ALIVE_fnc_PRCatalogueRules } else { _keep = false };
            };
            _result = _own;
            if (!isNil "_prRules") then {
                // a tablet left on its default list cuts only a hub that has no List or Only
                // These list of its own, so the hub's default follows the tablet's
                private _hubChose = (_listName isEqualType "" && {_listName != ""}) || {_own getOrDefault ["onlyObjects", false]};
                private _cut = !(_prRules getOrDefault ["onlyObjects", false]) && {!(_prRules getOrDefault ["listDefault", false]) || {!_hubChose}};
                private _tablet = createHashMapFromArray [
                    ["neverClasses", _prRules getOrDefault ["neverClasses", []]],
                    ["neverGroups", _prRules getOrDefault ["neverGroups", []]],
                    ["neverGear", _prRules getOrDefault ["neverGear", []]],
                    ["noGroups", _prRules getOrDefault ["noGroups", false]],
                    ["kinds", [[], _prRules getOrDefault ["kinds", []]] select _cut],
                    ["vehicleKinds", [[], _prRules getOrDefault ["vehicleKinds", []]] select _cut],
                    ["staticTier", [-1, _prRules getOrDefault ["staticTier", -1]] select _cut],
                    // what the tablet adds by its Also it offers at a hub too, unless the hub's own
                    // lists leave it out
                    ["alsoClasses", (_prRules getOrDefault ["alsoClasses", []]) select { ["allows", [_own, _x]] call ALIVE_fnc_lists }],
                    ["alsoGear", (_prRules getOrDefault ["alsoGear", []]) select { ["allows", [_own, _x]] call ALIVE_fnc_lists }],
                    ["alsoGroups", (_prRules getOrDefault ["alsoGroups", []]) select { ["allowsGroup", [_own, _x select 0, _x select 1]] call ALIVE_fnc_lists }]
                ];
                _result = ["merge", [_tablet, _own]] call ALIVE_fnc_lists;
                // the tablet starts these hubs from its catalogue before its default list cut it (#1399)
                if (_hubChose && {!_cut}) then { _result set ["ownList", true] };
            };
            // aircraft are only offered where the hub's own settings ask for them (#1396): a List of its own, or the
            // class named in Only These or Also. Not set follows the tablet, and goes on offering none (airOffered)
            _result set ["airList", _listName isEqualType "" && {_listName != ""}];
            _result set ["airNamed", ((_own getOrDefault ["onlyClasses", []]) + (_own getOrDefault ["alsoClasses", []])) apply { toLower _x }];
            if (_keep) then {
                _logic setVariable ["ALiVE_hub_catRules", _result];
                // which list these hubs use, once a module, on the server
                if (isServer && {isNil {_logic getVariable "ALiVE_hub_listReported"}}) then {
                    _logic setVariable ["ALiVE_hub_listReported", true];
                    // the hub's own rules, so its typed names aren't mixed with the tablet's
                    ["report", [format ["Logistics Hub module at %1 (%2)", mapGridPosition _logic, _s select 0], [_listName, ""] select !(_listName isEqualType ""), false,
                        _own, ["no tablet lists over it", "under the resupply tablet's lists"] select (!isNil "_prRules")]] call ALIVE_fnc_PRCatalogueRules;
                    // Only These narrows what the hub's side offers: a class the side doesn't have was left out
                    // with no word, so a mod's trucks named there never showed (#1201). Say which, and that Also
                    // is the list that adds them.
                    private _sideCat = ["sideCatalogue", [_s select 0]] call ALIVE_fnc_hub;
                    private _outside = (_own getOrDefault ["onlyClasses", []]) select { isClass (configFile >> "CfgVehicles" >> _x) && {!((toLower _x) in _sideCat)} };
                    private _drones = ((_own getOrDefault ["onlyClasses", []]) + (_own getOrDefault ["alsoClasses", []])) select { _x isKindOf "Air" && {getNumber (configFile >> "CfgVehicles" >> _x >> "isUav") > 0} };
                    if (_drones isNotEqualTo []) then {
                        ["ALiVE Lists:   this hub names %1, but a hub doesn't offer drones, so they are left out", _drones joinString ", "] call ALiVE_fnc_dump;
                    };
                    if (_outside isNotEqualTo []) then {
                        ["ALiVE Lists:   Only These names %1, which side %2 doesn't offer, so this hub leaves them out; name them in Also to offer them", _outside joinString ", ", _s select 0] call ALiVE_fnc_dump;
                        ["problem", format ["Logistics Hub at %1: Only These names %2, which side %3 doesn't offer; name them in Also to offer them", mapGridPosition _logic, _outside joinString ", ", _s select 0]] call ALIVE_fnc_lists;
                    };
                };
            };
        };
    };

    // The tablet's module (Player Combat Logistics), found before its own start has run
    case "tabletModule": {
        _result = missionNamespace getVariable ["ALIVE_SUP_PLAYER_RESUPPLY", objNull];
        if (isNull _result) then { _result = (allMissionObjects "ALiVE_sup_player_resupply") param [0, objNull] };
    };

    case "unitSide": {
        _args params [["_unit", objNull, [objNull]]];
        private _sideText = [[side group _unit] call ALIVE_fnc_sideObjectToNumber] call ALIVE_fnc_sideNumberToText;
        if (_sideText == "CIV") then {
            _sideText = [[(faction _unit) call ALiVE_fnc_factionSide] call ALIVE_fnc_sideObjectToNumber] call ALIVE_fnc_sideNumberToText;
        };
        _result = _sideText;
    };

    // The ACE menu asks this every frame it is open: a mission with no hubs stops at the first test,
    // and one with hubs reads a handful of distances from the published list
    case "nearHub": {
        _args params [["_unit", objNull, [objNull]]];
        _result = objNull;
        if (isNull _unit || {isNil "ALiVE_hub_list"} || {ALiVE_hub_list isEqualTo []}) exitWith {};
        private _sideText = ["unitSide", [_unit]] call ALIVE_fnc_hub;
        private _best = 1e9;
        {
            private _info = _x getVariable ["ALiVE_hub", []];
            if (_info isEqualTypeArray ["", true, 0, objNull] && {_info select 1} && {(_info select 0) == _sideText} && {!(_x getVariable ["ALiVE_hub_paused", false])}) then {
                private _d = _unit distance _x;
                if (_d <= (_info select 2) && {_d < _best}) then { _best = _d; _result = _x };
            };
        } forEach ALiVE_hub_list;
    };

    // Where a collection at this hub is set down (arismagicgr, #1091 thread): the hub object's own ALiVE_hub_setDown
    // (a marker name, an object or a position), else the module's Set Down At (a marker name, or object classes of
    // which the nearest within the Collect Radius), else the hub itself. A spot over 300 m away is not used.
    // [hub] -> position ATL
    case "setDownAt": {
        _args params [["_hub", objNull, [objNull]]];
        _result = getPosATL _hub;
        if (isNull _hub) exitWith {};
        private _info = _hub getVariable ["ALiVE_hub", []];
        private _logic = _info param [3, objNull];
        private _radius = _info param [2, 30];
        private _fromText = {
            params ["_t"];
            if !(_t isEqualType "") exitWith { [] };
            _t = _t trim [" ", 0];
            if (_t == "") exitWith { [] };
            if ((getMarkerPos _t) isNotEqualTo [0, 0, 0]) exitWith { getMarkerPos _t };
            private _classes = (_t splitString ", ;") select { isClass (configFile >> "CfgVehicles" >> _x) };
            if (_classes isEqualTo []) exitWith { [] };
            private _near = (nearestObjects [_hub, _classes, _radius]) select { _x != _hub };
            if (_near isEqualTo []) exitWith { [] };
            getPosATL (_near select 0)
        };
        private _own = _hub getVariable ["ALiVE_hub_setDown", ""];
        private _pos = switch (true) do {
            case (_own isEqualType objNull): { if (isNull _own) then { [] } else { getPosATL _own } };
            case (_own isEqualType [] && {count _own >= 2} && {(_own select [0, 2]) findIf { !(_x isEqualType 0) } < 0}): { +_own };
            default { [_own] call _fromText };
        };
        if (_pos isEqualTo [] && {!isNull _logic}) then { _pos = [_logic getVariable ["ALiVE_hub_setDownText", ""]] call _fromText };
        if (_pos isEqualTo []) exitWith {};
        if (count _pos < 3) then { _pos = [_pos select 0, _pos select 1, 0] };
        if (_pos distance2D _hub > 300) exitWith {
            // said once a hub: the tablet and Recycle ask this over and over
            if (_hub getVariable ["ALiVE_hub_farSaid", false]) exitWith {};
            _hub setVariable ["ALiVE_hub_farSaid", true];
            ["ALiVE Logistics Hub - the set-down spot for the hub at %1 is %2 m away, over 300 m, so collections are set down at the hub", mapGridPosition _hub, round (_pos distance2D _hub)] call ALiVE_fnc_dumpR;
        };
        _result = _pos;
    };

    // Water for boats at a hub (#1369): how far from the set-down spot it may be, in metres
    case "boatRange": { _result = 300 };

    // The nearest free water to the hub's set-down spot, one spot for each boat asked for: at least 2 m deep, 25 m from
    // any other boat, and nothing overhead, so none is made under a pier. Fewer than asked for, or none, when there isn't
    // enough. ALIVE_fnc_getClosestSea gives the hub's own spot when it finds no sea.
    // [hub, number of boats] -> positions
    case "boatSpots": {
        _args params [["_hub", objNull, [objNull]], ["_n", 1, [0]]];
        _result = [];
        if (isNull _hub || {_n < 1}) exitWith {};
        private _centre = ["setDownAt", [_hub]] call ALIVE_fnc_hub;
        private _range = ["boatRange"] call ALIVE_fnc_hub;
        private _taken = (nearestObjects [_centre, ["Ship"], _range + 30, true]) apply { getPosATL _x };
        private _clear = {
            params ["_x0", "_y0"];
            [[0, 0], [8, 0], [-8, 0], [0, 8], [0, -8], [6, 6], [6, -6], [-6, 6], [-6, -6]] findIf {
                private _px = _x0 + (_x select 0); private _py = _y0 + (_x select 1);
                (lineIntersectsSurfaces [[_px, _py, 15], [_px, _py, -0.5], objNull, objNull, true, 1, "GEOM", "FIRE"]) isNotEqualTo []
            } < 0
        };
        for "_i" from 1 to _n do {
            private _p = [objNull, "findNavigableWater", [_centre, _range, _taken, 25, 0, _clear]] call ALIVE_fnc_ML;
            if (_p isEqualTo []) exitWith {};
            _taken pushBack _p;
            _result pushBack _p;
        };
    };

    // Whether a hub offers this aircraft (#1396): a helicopter or plane its lists allow, where the hub has a List of
    // its own or names the class. No drones: one made without its crew can't be connected to. The tablet and the
    // server both ask here. [the hub's catalogueRules, class] -> true or false
    case "airOffered": {
        _args params ["_rules", ["_class", "", [""]]];
        _result = (_class isKindOf "Helicopter" || {_class isKindOf "Plane"})
            && {(_rules getOrDefault ["airList", false]) || {(toLower _class) in (_rules getOrDefault ["airNamed", []])}}
            && {getNumber (configFile >> "CfgVehicles" >> _class >> "isUav") == 0}
            && {["allows", [_rules, _class]] call ALIVE_fnc_PRCatalogueRules};
    };
    // the most aircraft in one request, and how far from the set-down spot one may stand, in metres
    case "airLimit": { _result = 2 };
    case "airRange": { _result = 300 };

    // Sets an aircraft down with the middle of its outline on the spot, as many models have their own middle a metre or
    // more off, level with the ground and at rest. [aircraft, position, direction]
    case "airPut": {
        _args params ["_v", "_p", "_dir"];
        _v setDir _dir;
        (boundingBoxReal _v) params ["_min", "_max"];
        private _off = _v vectorModelToWorld [((((_min select 0) + (_max select 0)) / 2) max -5) min 5, ((((_min select 1) + (_max select 1)) / 2) max -5) min 5, 0];
        private _at = [(_p select 0) - (_off select 0), (_p select 1) - (_off select 1), 0.1];
        _v setPosATL _at;
        _v setVectorUp surfaceNormal _at;
        _v setVelocity [0, 0, 0];
    };

    // Whether the ground is too steep to set a car, truck or tank down on: more than 12 degrees (scheduled callers or not)
    // [position] -> true or false
    case "tooSteep": { _result = (surfaceNormal (_args select 0)) select 2 < 0.978 };

    // The nearest free ground within 90 m that is no steeper than that under the whole vehicle, for a hub on a slope: 90 m
    // keeps it close enough to the hub for Recycle. It looks outwards, a spot every 5 m, and has the shared search check
    // each one that is flat enough. (scheduled callers)
    // [class, position] -> [position, direction], [] when there is none
    case "flatSpot": {
        _args params ["_class", "_centre"];
        _result = [];
        private _r = ((([_class] call ALiVE_fnc_getVehicleBoundingBox) select [0, 2]) call BIS_fnc_greatestNum) / 2;
        private _tries = 0;
        for "_ring" from 1 to 18 do {
            private _n = ceil (_ring * 2 * pi);
            private _from = random 360;
            for "_i" from 0 to (_n - 1) do {
                private _p = _centre getPos [_ring * 5, _from + _i * 360 / _n];
                _p set [2, 0];
                if (([_p] + ([0, 60, 120, 180, 240, 300] apply { _p getPos [_r, _x] })) findIf { surfaceIsWater _x || {["tooSteep", [_x]] call ALIVE_fnc_hub} } < 0) then {
                    _tries = _tries + 1;
                    // "centre": this spot or none, not a road or field further off
                    _result = [_class, _p, 1, "centre"] call ALiVE_fnc_findVehicleSpawnPosition;
                };
                if (_result isNotEqualTo [] || {_tries >= 40}) exitWith {};
            };
            if (_result isNotEqualTo [] || {_tries >= 40}) exitWith {};
        };
    };

    // Where an aircraft collected at this hub goes (#1396): the hub's Set Down At spot when it has one with room, else
    // a helipad with room, else the nearest open flat ground. Never a
    // hangar, as 15 m are kept to every building, vehicle and player, and never a runway or taxiway. (scheduled callers)
    // [hub, class] -> [position, direction], [] when there is no room
    case "airSpot": {
        _args params [["_hub", objNull, [objNull]], ["_class", "", [""]]];
        _result = [];
        if (isNull _hub || {_class == ""}) exitWith {};
        private _centre = ["setDownAt", [_hub]] call ALIVE_fnc_hub;
        private _range = ["airRange"] call ALIVE_fnc_hub;
        ([_class] call ALiVE_fnc_getVehicleBoundingBox) params ["_len", "_wid"];
        private _r = (_len max _wid) / 2;
        private _gap = 15;
        // from its rotor or wing tips to the next tree, bush, rock or wall
        private _gapSmall = 4;
        // The runways and taxiways around, looked for once a hub and in small pieces: asked for all at once, the engine
        // lists everything within 500 m and the server stands still for up to a quarter of a second
        (_hub getVariable ["ALiVE_hub_strips", [[], []]]) params ["_from", "_geometry"];
        if (_from isNotEqualTo _centre) then {
            _geometry = [[], []];
            private _out = _range + 80;
            for "_tx" from -_out to _out step 76 do {
                for "_ty" from -_out to _out step 76 do {
                    if (sqrt (_tx * _tx + _ty * _ty) < _out + 54) then {
                        private _found = [[(_centre select 0) + _tx, (_centre select 1) + _ty, 0], 65, false] call ALiVE_fnc_getAirfieldGeometry;
                        { (_geometry select 0) pushBackUnique _x } forEach (_found select 0);
                        { (_geometry select 1) pushBackUnique _x } forEach (_found select 1);
                    };
                };
            };
            _hub setVariable ["ALiVE_hub_strips", [+_centre, _geometry]];
        };
        private _strips = (_geometry select 0) + (_geometry select 1);
        // from the spot to the nearest edge of a thing, measured in the thing's own directions
        private _edge = {
            params ["_o", "_p"];
            (boundingBoxReal _o) params ["_min", "_max"];
            private _m = _o worldToModel [_p select 0, _p select 1, (position _o) select 2];
            private _dx = (((_min select 0) - (_m select 0)) max ((_m select 0) - (_max select 0))) max 0;
            private _dy = (((_min select 1) - (_m select 1)) max ((_m select 1) - (_max select 1))) max 0;
            sqrt (_dx * _dx + _dy * _dy)
        };
        private _tall = { (boundingBoxReal _this) params ["_min", "_max"]; (_max select 2) - (_min select 2) >= 1 };
        // the game has cargo containers among its loose things, not its buildings: one the size of a vehicle counts as a building
        private _container = { (boundingBoxReal _this) params ["_min", "_max"]; (_max select 2) - (_min select 2) >= 1.5 && {((_max select 0) - (_min select 0)) max ((_max select 1) - (_min select 1)) >= 2.5} };
        private _paved = { private _s = toLower surfaceType _this; (["asphalt", "concrete", "road", "runway", "pave", "tarmac"] findIf { _x in _s }) > -1 };
        private _solid = ["BUILDING", "HOUSE", "BUNKER", "FORTRESS", "CHURCH", "CHAPEL", "HOSPITAL", "FUELSTATION", "LIGHTHOUSE", "VIEW-TOWER", "WATERTOWER", "TRANSMITTER", "STACK", "RUIN", "TOURISM", "BUSSTOP", "QUAY", "SHIPWRECK", "POWERSOLAR", "POWERWAVE", "POWERWIND"];
        private _small = ["TREE", "SMALL TREE", "BUSH", "WALL", "FENCE", "ROCK", "ROCKS", "POWER LINES", "HIDE", "FOUNTAIN", "CROSS", "RAILWAY"];
        // [position, whether to refuse a narrow paved strip: one the airfield data missed is probably a taxiway]
        private _room = {
            params ["_p", "_strict"];
            if (surfaceIsWater _p || {([0, 45, 90, 135, 180, 225, 270, 315] findIf { private _q = _p getPos [_r, _x]; surfaceIsWater _q || {isOnRoad _q} }) > -1}) exitWith { false };
            if (isOnRoad _p || {[_p, _r + 2, [1, 2]] call ALiVE_fnc_isAirside}) exitWith { false };
            if ((_strips findIf {
                _x params ["_a", "_b", "_half"];
                private _l = _a distance2D _b;
                private _n = if (_l < 0.1) then { _a } else {
                    private _t = ((((_p select 0) - (_a select 0)) * ((_b select 0) - (_a select 0)) + ((_p select 1) - (_a select 1)) * ((_b select 1) - (_a select 1))) / (_l * _l) max 0) min 1;
                    [(_a select 0) + _t * ((_b select 0) - (_a select 0)), (_a select 1) + _t * ((_b select 1) - (_a select 1)), 0]
                };
                _p distance2D _n < _r + _half + 2
            }) > -1) exitWith { false };
            if (_strict && {_p call _paved} && {([0, 45, 90, 135] findIf { !((_p getPos [_r, _x]) call _paved) && {!((_p getPos [_r, _x + 180]) call _paved)} }) > -1}) exitWith { false };
            if ((surfaceNormal _p) select 2 < 0.985) exitWith { false };
            // the height of the ground under it, end to end
            private _h = getTerrainHeightASL _p;
            if (([0, 45, 90, 135, 180, 225, 270, 315] findIf { abs ((getTerrainHeightASL (_p getPos [_r, _x])) - _h) > (_r * 0.12) max 0.5 }) > -1) exitWith { false };
            // a pad the air commander keeps for one of its aircraft, or another module made for a landing
            if ((nearestObjects [_p, ["HeliH", "Land_HelipadEmpty_F"], 10, true]) findIf { (_x getVariable ["ALiVE_atoStamped", false]) || {(_x getVariable ["ALiVE_padOwner", ""]) isNotEqualTo ""} } > -1) exitWith { false };
            private _far = ((nearestObjects [_p, ["LandVehicle", "Air", "Ship", "House", "Building", "ThingX"], _r + _gap + 45, true]) select { !(_x isKindOf "ThingX") || {_x call _container} }) + (nearestTerrainObjects [_p, _solid, _r + _gap + 45, false, true]);
            if ((_far findIf { !isObjectHidden _x && {!(_x isKindOf "ParachuteBase")} && {_x call _tall} && {([_x, _p] call _edge) < _r + _gap} }) > -1) exitWith { false };
            if ((allPlayers findIf { alive _x && {!(_x isKindOf "HeadlessClient_F")} && {_x distance2D _p < _r + _gap} }) > -1) exitWith { false };
            if ((nearestTerrainObjects [_p, _small, _r * 1.1 + _gapSmall, false, true]) isNotEqualTo []) exitWith { false };
            private _close = (nearestObjects [_p, [], _r + 8, true]) - (nearestTerrainObjects [_p, [], _r + 10, false, true]);
            (_close findIf {
                !isObjectHidden _x && {!(_x isKindOf "Logic")} && {!(_x isKindOf "Animal")} && {!(_x isKindOf "WeaponHolder")} && {((getModelInfo _x) select 0) != ""}
                && {_x isKindOf "CAManBase" || {(((boundingBoxReal _x) select 1) select 2) - (((boundingBoxReal _x) select 0) select 2) > 0.5}}
                && {([_x, _p] call _edge) < _r + 1.5}
            }) < 0
        };

        // the hub's own spot first, facing as its marker or object does
        if (_centre distance2D _hub > 1 && {[_centre, false] call _room}) then {
            private _own = _hub getVariable ["ALiVE_hub_setDown", ""];
            if (_own isEqualType "" && {(_own trim [" ", 0]) == ""}) then { _own = ((_hub getVariable ["ALiVE_hub", []]) param [3, objNull]) getVariable ["ALiVE_hub_setDownText", ""] };
            private _dir = switch (true) do {
                case (_own isEqualType objNull): { getDir _own };
                case (_own isEqualType "" && {(getMarkerPos (_own trim [" ", 0])) isNotEqualTo [0, 0, 0]}): { markerDir (_own trim [" ", 0]) };
                default { private _o = (nearestObjects [_centre, [], 1, true]) param [0, objNull]; if (isNull _o) then { random 360 } else { getDir _o } };
            };
            _result = [[_centre select 0, _centre select 1, 0], _dir];
        };
        if (_result isNotEqualTo []) exitWith {};

        // Then the nearest spot with room, looked for outwards from there: helipads first, then any open ground. The shared
        // search has the last word on each, as it knows the hangar doors, what is virtual and the spots others were just
        // given. It holds each one it gives for a minute; the ones turned down here are let go of at the end
        private _refused = [];
        // The helipads are looked for in small pieces as well, each time, as one can be put up or taken away: a look over the
        // whole area at once can hold the server up for a tenth of a second where nobody has been yet
        private _pads = [];
        for "_tx" from -_range to _range step 76 do {
            for "_ty" from -_range to _range step 76 do {
                if (sqrt (_tx * _tx + _ty * _ty) < _range + 54) then {
                    { _pads pushBackUnique _x } forEach (nearestObjects [[(_centre select 0) + _tx, (_centre select 1) + _ty, 0], ["HeliH", "HelipadCircle_F", "HelipadSquare_F", "Land_HelipadEmpty_F", "Land_HelipadSquare_F", "Land_HelipadCircle_F"], 65, true]);
                };
            };
        };
        _pads = (_pads select { _x distance2D _centre <= _range && {!(_x getVariable ["ALiVE_atoStamped", false])} }) apply { [_x distance2D _centre, _pads find _x, _x] };
        _pads sort true;
        private _asked = 0;
        {
            private _at = position (_x select 2);
            if ([_at, false] call _room) then {
                _asked = _asked + 1;
                private _s = [_class, _at, 2, "helipad", objNull, "", [], _gapSmall, _geometry] call ALiVE_fnc_findAirSpawnPosition;
                if (_s isNotEqualTo []) then {
                    if ([_s select 0, false] call _room) then { _result = [[(_s select 0) select 0, (_s select 0) select 1, 0], _s select 1] } else { _refused pushBack (_s select 0) };
                };
            };
            if (_result isNotEqualTo [] || {_asked >= 12}) exitWith {};
        } forEach _pads;
        ALiVE_airSpawnRegistry = (missionNamespace getVariable ["ALiVE_airSpawnRegistry", []]) select { !((_x select 0) in _refused) };
        if (_result isNotEqualTo []) exitWith {};
        private _tries = 0;
        for "_i" from 0 to 503 do {
            private _p = _centre getPos [_range * (floor (_i / 8)) / 62, ((_i mod 8) * 45) + (random 45)];
            if ([_p, true] call _room) then {
                _tries = _tries + 1;
                private _s = [_class, _p, 1, "field", objNull, "", [], _gapSmall, _geometry] call ALiVE_fnc_findAirSpawnPosition;
                if (_s isNotEqualTo []) then { _result = [[(_s select 0) select 0, (_s select 0) select 1, 0], _s select 1] };
            };
            if (_result isNotEqualTo [] || {_tries >= 20}) exitWith {};
        };
        if (_result isNotEqualTo []) exitWith {};
        // That look steps over a small flat place on hilly ground, so a closer one follows: a spot every 5 to 10 m, most
        // of them turned down on their slope alone. It stops after 10 seconds
        private _stop = diag_tickTime + 10;
        _tries = 0;
        for "_ring" from 1 to floor (_range / 5) do {
            private _n = ceil (_ring * 5 * 2 * pi / 10);
            private _from = random 360;
            for "_i" from 0 to (_n - 1) do {
                private _p = _centre getPos [_ring * 5, _from + _i * 360 / _n];
                if ((surfaceNormal _p) select 2 >= 0.985 && {[_p, true] call _room}) then {
                    _tries = _tries + 1;
                    private _s = [_class, _p, 1, "field", objNull, "", [], _gapSmall, _geometry] call ALiVE_fnc_findAirSpawnPosition;
                    if (_s isNotEqualTo []) then { _result = [[(_s select 0) select 0, (_s select 0) select 1, 0], _s select 1] };
                };
                if (_result isNotEqualTo [] || {_tries >= 40} || {diag_tickTime > _stop}) exitWith {};
            };
            if (_result isNotEqualTo [] || {_tries >= 40} || {diag_tickTime > _stop}) exitWith {};
        };
    };

    // Whether a boat or aircraft made at a hub is close enough to it for Recycle: a boat is made out on the water and an
    // aircraft where there's room for it, so further off than the 100 m everything else gets
    // [boat or aircraft, hub] -> true or false
    case "boatAtHub": {
        _args params [["_o", objNull, [objNull]], ["_hub", objNull, [objNull]]];
        // the set-down spot is at most 300 m from the hub, so one further off than both ranges needs no look at it
        _result = !isNull _hub && {_o isKindOf "Ship" || {_o isKindOf "Air"}} && {_o distance2D _hub < 700} && {_o distance2D (["setDownAt", [_hub]] call ALIVE_fnc_hub) <= (["boatRange"] call ALIVE_fnc_hub) + 50};
    };

    case "isAdmin": {
        _result = ["isAdmin", _args] call ALiVE_fnc_siteWho;
    };

    // Who Can Collect: any ticked rule lets the unit in, through the check every site shares
    // (ALiVE_fnc_siteWho). No admin test here; mayCollect makes it.
    case "mayWho": {
        _args params [["_unit", objNull, [objNull]], ["_rules", "", [""]], ["_names", "", [""]], ["_owner", "", [""]]];
        _rules = ["filter", [_rules, ["SIDE", "LEADER", "OWNER", "ITEM", "LIST"]]] call ALiVE_fnc_siteWho;
        _result = ["mayWho", [_unit, _rules, _names, _owner]] call ALiVE_fnc_siteWho;
    };

    case "mayCollect": {
        _args params [["_unit", objNull, [objNull]], ["_hub", objNull, [objNull]]];
        _result = false;
        if (isNull _unit || {isNull _hub}) exitWith {};
        private _info = _hub getVariable ["ALiVE_hub", []];
        if !(_info isEqualTypeArray ["", true, 0, objNull]) exitWith {};
        if (["isAdmin", [_unit]] call ALIVE_fnc_hub) exitWith { _result = true };
        // one the enemy took: the module's rules were written for the other side, so anyone of its side
        if ((_info select 0) != ((["settings", [_info select 3]] call ALIVE_fnc_hub) select 0)) exitWith { _result = (["unitSide", [_unit]] call ALIVE_fnc_hub) == (_info select 0) };
        (["rules", [_info select 3]] call ALIVE_fnc_hub) params ["_rules", "_names"];
        _result = ["mayWho", [_unit, _rules, _names, _hub getVariable ["ALiVE_hub_owner", ""]]] call ALIVE_fnc_hub;
    };

    case "mayDismantle": {
        _args params [["_unit", objNull, [objNull]], ["_hub", objNull, [objNull]]];
        _result = false;
        if (isNull _unit || {isNull _hub}) exitWith {};
        private _info = _hub getVariable ["ALiVE_hub", []];
        if !(_info isEqualTypeArray ["", true, 0, objNull]) exitWith {};
        if (["isAdmin", [_unit]] call ALIVE_fnc_hub) exitWith { _result = true };
        // one the enemy took: the module's rules were written for the other side, so anyone of its side
        if ((_info select 0) != ((["settings", [_info select 3]] call ALIVE_fnc_hub) select 0)) exitWith { _result = (["unitSide", [_unit]] call ALIVE_fnc_hub) == (_info select 0) };
        (["rules", [_info select 3, "DISMANTLE"]] call ALIVE_fnc_hub) params ["_rules", "_names"];
        _result = ["mayWho", [_unit, _rules, _names, _hub getVariable ["ALiVE_hub_owner", ""]]] call ALIVE_fnc_hub;
    };

    // What the tablet could list for a side, built once per side with the tablet's own sort (scope 2,
    // the side or no side, the mission's blacklist and whitelist): a hashmap of lower-case class names
    case "sideCatalogue": {
        _args params [["_sideText", "WEST", [""]]];
        // kept in a local: the tablet's start swaps in a fresh map while a hub may still be sorting,
        // and an early build then lands in the old one
        private _store = missionNamespace getVariable "ALiVE_HUB_sideCatalogue";
        if (isNil "_store") then { _store = createHashMap; ALiVE_HUB_sideCatalogue = _store };
        _result = _store get _sideText;
        if (isNil "_result") then {
            private _black = missionNamespace getVariable "ALiVE_PR_BLACKLIST";
            private _white = missionNamespace getVariable ["ALiVE_PR_WHITELIST", []];
            // a hub that starts before the tablet reads the tablet's lists itself, so the collect
            // check never ignores them; the tablet's own start clears this copy
            if (isNil "_black") then {
                _black = [];
                private _pr = ["tabletModule"] call ALIVE_fnc_hub;
                if (!isNull _pr && {isServer}) then {
                    private _r = _pr getVariable "pr_catalogueRules";
                    if (isNil "_r") then { _r = ["parseLogic", _pr] call ALIVE_fnc_PRCatalogueRules };
                    _black = _r getOrDefault ["neverClasses", []];
                    _white = _r getOrDefault ["onlyClasses", []];
                };
            };
            if !(_black isEqualType []) then { _black = [] };
            if !(_white isEqualType []) then { _white = [] };
            private _sorted = [_sideText, _black, _white] call ALIVE_fnc_sortCFGVehiclesByClass;
            _result = createHashMap;
            { { _result set [toLower _x, true] } forEach _x } forEach (_sorted select 2);
            _store set [_sideText, _result];
            ["ALiVE Logistics Hub: side %1 catalogue holds %2 classes", _sideText, count _result] call _debug;
        };
    };

    // The factions of the AI Commanders of a side among those synced to these Military Logistics modules
    case "commanderFactions": {
        _args params [["_side", "", [""]], ["_mlMods", [], [[]]]];
        _result = [];
        {
            {
                if ((_x getVariable ["moduleType", ""]) == "ALIVE_OPCOM" && {!isNil {_x getVariable "handler"}}) then {
                    private _h = _x getVariable "handler";
                    if (([_h, "side", ""] call ALIVE_fnc_hashGet) == _side) then {
                        { _result pushBackUnique _x } forEach ([_h, "factions", []] call ALIVE_fnc_hashGet);
                    };
                };
            } forEach (synchronizedObjects _x);
        } forEach _mlMods;
    };

    // A hub in the supply network is [position, profile IDs, false, "HUB", its netId]: Military Logistics
    // counts it while it is there, with no profiles of its own
    case "nodeAdd": {
        _args params [["_hub", objNull, [objNull]]];
        _result = 0;
        if (!isServer || {isNull _hub} || {isNil "ALIVE_ML_supplyNetwork"} || {isNil "ALiVE_hub_registry"}) exitWith {};
        private _netId = _hub call BIS_fnc_netId;
        private _entry = ALiVE_hub_registry getOrDefault [_netId, []];
        if (count _entry < 5 || {!(_entry select 1)} || {(_entry param [13, false]) isEqualTo true}) exitWith {};
        private _factions = ["commanderFactions", [_entry select 0, _entry select 4]] call ALIVE_fnc_hub;
        // a hub built at a supply point stands in for the delivery's node there: its units go into the hub's node,
        // and back to a plain node if the hub leaves the network
        private _takeOver = (_hub getVariable ["ALiVE_hub_built", ""]) == "SUPPLY";
        {
            private _nodes = [ALIVE_ML_supplyNetwork, _x, []] call ALIVE_fnc_hashGet;
            if ((_nodes findIf { (_x param [4, ""]) isEqualTo _netId }) < 0) then {
                private _ids = [];
                if (_takeOver) then {
                    for "_i" from (count _nodes - 1) to 0 step -1 do {
                        private _n = _nodes select _i;
                        if (!(_n param [2, false]) && {(_n param [3, ""]) != "HUB"} && {((_n select 0) distance2D _hub) < 500}) then {
                            _ids append (_n select 1);
                            _nodes deleteAt _i;
                        };
                    };
                };
                _nodes pushBack [getPosATL _hub, _ids arrayIntersect _ids, false, "HUB", _netId];
                [ALIVE_ML_supplyNetwork, _x, _nodes] call ALIVE_fnc_hashSet;
            };
        } forEach _factions;
        _result = count _factions;
        ["ALiVE Logistics Hub: %1 at %2 is a supply point for %3", typeOf _hub, mapGridPosition _hub, _factions] call _debug;
    };

    case "nodeRemove": {
        _args params [["_netId", "", [""]]];
        if (!isServer || {_netId == ""} || {isNil "ALIVE_ML_supplyNetwork"}) exitWith {};
        {
            private _nodes = [ALIVE_ML_supplyNetwork, _x, []] call ALIVE_fnc_hashGet;
            private _i = _nodes findIf { (_x param [4, ""]) isEqualTo _netId };
            if (_i > -1) then {
                private _ids = (_nodes select _i) select 1;
                // a delivery that finished beside the hub merged its units in: they stay as a plain node
                if (_ids isEqualTo []) then { _nodes deleteAt _i } else { _nodes set [_i, [(_nodes select _i) select 0, _ids]] };
                [ALIVE_ML_supplyNetwork, _x, _nodes] call ALIVE_fnc_hashSet;
            };
        } forEach (ALIVE_ML_supplyNetwork select 1);
    };

    // What a collected requisition takes from the pool, counted as a delivery counts what it makes:
    // one a vehicle, one a group, one each kind of soldiers asked for, one the crates and stores
    case "collectCost": {
        _args params [["_fm", [], [[]]]];
        private _n = 0;
        if ((_fm param [1, []]) isNotEqualTo []) then { _n = _n + 1 };
        _n = _n + count (_fm param [2, []]);
        { if ((_fm param [_x, []]) isNotEqualTo []) then { _n = _n + 1 } } forEach [3, 4, 5];
        { _n = _n + count (_fm param [_x, []]) } forEach [6, 7, 8];
        _result = _n;
    };

    // Everything a collect must pass before anything is made. The faction and the class lists come
    // from the player's machine, so each is checked against the hub here.
    case "validateCollect": {
        _args params [["_netId", "", [""]], ["_playerID", "", [""]], ["_faction", "", [""]], ["_fm", [], [[]]], ["_sender", -1, [0]]];
        _result = ["", objNull, objNull, objNull];
        private _why = call {
            if !(isServer) exitWith { "not the server" };
            if (isNil "ALiVE_hub_registry" || {!(_netId in ALiVE_hub_registry)}) exitWith { format ["%1 is no hub", _netId] };
            (ALiVE_hub_registry get _netId) params ["_hubSide", "_alive", "_logic", "_collect"];
            private _hub = _netId call BIS_fnc_objectFromNetId;
            if (isNull _hub || {!_alive}) exitWith { "the hub is down" };
            if (((ALiVE_hub_registry get _netId) param [13, false]) isEqualTo true) exitWith { "the hub is paused" };
            if (!_collect) exitWith { "the hub's module isn't synced to Player Combat Logistics" };
            private _i = playableUnits findIf { getPlayerUID _x == _playerID };
            private _player = if (_i > -1) then { playableUnits select _i } else { if (!isMultiplayer && {hasInterface}) then { player } else { objNull } };
            if (isNull _player || {isMultiplayer && {_playerID == "" || {!isPlayer _player}}}) exitWith { format ["no player %1", _playerID] };
            // a request sent from one machine in another player's name: the tablet only ever sends its
            // own player's, so the machine that sent it must be the player's. A player on the server's
            // own machine (a hosted game's host) sends straight to the event log, so has no sender.
            if (isMultiplayer && {_sender != ([owner _player, -1] select (local _player))}) exitWith { format ["%1's request came from another machine", name _player] };
            _result set [1, _player]; _result set [2, _hub]; _result set [3, _logic];
            if ((["unitSide", [_player]] call ALIVE_fnc_hub) != _hubSide) exitWith { format ["%1 is not of side %2", name _player, _hubSide] };
            if (_faction == "" || {!isClass (configFile >> "CfgFactionClasses" >> _faction) && {isNil "ALIVE_factionCustomMappings" || {!(_faction in (ALIVE_factionCustomMappings select 1))}}}) exitWith { format ["no faction %1", _faction] };
            if (([[_faction call ALiVE_fnc_factionSide] call ALIVE_fnc_sideObjectToNumber] call ALIVE_fnc_sideNumberToText) != _hubSide) exitWith { format ["faction %1 is not of side %2", _faction, _hubSide] };
            private _radius = (["settings", [_logic]] call ALIVE_fnc_hub) select 1;
            if (_player distance _hub > _radius + 2) exitWith { format ["%1 is %2 m from the hub", name _player, round (_player distance _hub)] };
            if !(["mayCollect", [_player, _hub]] call ALIVE_fnc_hub) exitWith { format ["%1 may not collect here (Who Can Collect)", name _player] };

            // the shape the tablet sends, and nothing else: crates as class names, vehicles and soldiers
            // as [class, info], groups as [group, [kind, faction, category]]. Anything else is refused,
            // as is a vehicle among the crates or a vehicle among the soldiers.
            private _isPair = { _x isEqualType [] && {(_x param [0, 0]) isEqualType ""} };
            if (count _fm < 9 || {(_fm select [1, 8]) findIf { !(_x isEqualType []) } > -1}) exitWith { "a malformed request" };
            if ((_fm select 1) findIf { !(_x isEqualType "") } > -1) exitWith { "a malformed request" };
            if ({ (_fm select _x) findIf { !(call _isPair) } > -1 } count [2, 3, 4, 5, 6, 7, 8] > 0) exitWith { "a malformed request" };
            if ({ (_fm select _x) findIf { !((_x param [1, 0]) isEqualType []) } > -1 } count [6, 7, 8] > 0) exitWith { "a malformed request" };
            if (count (_fm select 1) > 30) exitWith { "over the load of crates and stores" };
            // a static weapon is a land vehicle to the engine, but the tablet sends it with the defence stores, so it may be
            // here (#1348). One that can be driven counts as a vehicle
            if ((_fm select 1) findIf {
                _x isKindOf "Man" || {_x isKindOf "Air"} || {_x isKindOf "Ship"}
                || {_x isKindOf "LandVehicle" && {!(_x isKindOf "StaticWeapon") || {getNumber (configFile >> "CfgVehicles" >> _x >> "hasDriver") > 0}}}
            } > -1) exitWith { "a vehicle or soldier among the crates" };
            if ((_fm select 2) findIf { !((_x select 0) isKindOf "AllVehicles") || {(_x select 0) isKindOf "Man"} } > -1) exitWith { "something other than a vehicle among the vehicles" };
            if ({ (_fm select _x) findIf { !((_x select 0) isKindOf "Man") } > -1 } count [3, 4, 5] > 0) exitWith { "something other than a soldier among the soldiers" };

            // convoy limits: 5 groups, 5 vehicles, 8 soldiers
            private _groups = 0; { _groups = _groups + count (_fm param [_x, []]) } forEach [6, 7, 8];
            private _men = 0; { _men = _men + count (_fm param [_x, []]) } forEach [3, 4, 5];
            if (_groups > 5 || {count (_fm param [2, []]) > 5} || {_men > 8}) exitWith { "over the convoy limit" };
            if (({ (_x select 0) isKindOf "Air" } count (_fm select 2)) > (["airLimit"] call ALIVE_fnc_hub)) exitWith { "too many aircraft" };
            if (["collectCost", [_fm]] call ALIVE_fnc_hub == 0) exitWith { "nothing asked for" };

            // every class: in the side's catalogue or an Also list, then the hub's lists
            private _sideCat = ["sideCatalogue", [_hubSide]] call ALIVE_fnc_hub;
            private _hubRules = ["catalogueRules", [_logic, _hub]] call ALIVE_fnc_hub;
            private _pr = missionNamespace getVariable ["ALIVE_SUP_PLAYER_RESUPPLY", objNull];
            private _prRules = if (isNull _pr) then { createHashMap } else { _pr getVariable ["pr_catalogueRules", createHashMap] };
            private _alsoLower = ((_hubRules getOrDefault ["alsoClasses", []]) + (_prRules getOrDefault ["alsoClasses", []])) apply { toLower _x };
            private _classes = (_fm param [1, []]) select { _x isEqualType "" };
            { { _classes pushBack (_x select 0) } forEach (_fm select _x) } forEach [2, 3, 4, 5];
            private _bad = _classes findIf {
                !(_x isEqualType "") || {!isClass (configFile >> "CfgVehicles" >> _x)}
                || {!((toLower _x) in _sideCat) && {!((toLower _x) in _alsoLower)}}
                || {!(["allows", [_hubRules, _x]] call ALIVE_fnc_PRCatalogueRules)}
                || {_x isKindOf "Air" && {!(["airOffered", [_hubRules, _x]] call ALIVE_fnc_hub)}}
            };
            if (_bad > -1) exitWith { format ["%1 is not offered at this hub", _classes select _bad] };

            // every group: one of the side's, under its faction, and allowed by the hub's lists
            private _sideConfig = configFile >> "CfgGroups" >> (["West", "East", "Indep"] select ((["WEST", "EAST", "GUER"] find _hubSide) max 0));
            private _badGroup = "";
            {
                {
                    if (_badGroup != "") exitWith {};
                    _x params [["_group", ""], ["_info", []]];
                    private _gFaction = if (_info isEqualType []) then { _info param [1, ""] } else { "" };
                    private _ok = _group isEqualType "" && {_gFaction isEqualType ""} && {_gFaction != ""};
                    if (_ok) then {
                        // the groups may sit under the faction a custom mapping names (Guerilla for BLU_G_F)
                        private _folders = [_gFaction];
                        if (!isNil "ALIVE_factionCustomMappings" && {_gFaction in (ALIVE_factionCustomMappings select 1)}) then {
                            private _m = [ALIVE_factionCustomMappings, _gFaction] call ALIVE_fnc_hashGet;
                            private _f = [_m, "GroupFactionName", ""] call ALIVE_fnc_hashGet;
                            if (_f isEqualType "" && {_f != ""}) then { _folders pushBackUnique _f };
                        };
                        private _gFactionSide = if (isClass (configFile >> "CfgFactionClasses" >> _gFaction)) then { [[_gFaction call ALiVE_fnc_factionSide] call ALIVE_fnc_sideObjectToNumber] call ALIVE_fnc_sideNumberToText } else { "" };
                        _ok = _gFactionSide == _hubSide && {
                            (_folders findIf {
                                private _fc = _sideConfig >> _x;
                                isClass _fc && {(("true" configClasses _fc) findIf { isClass (_x >> _group) }) > -1}
                            }) > -1
                        } && {["allowsGroup", [_hubRules, _gFaction, _group]] call ALIVE_fnc_PRCatalogueRules};
                    };
                    if (!_ok) then { _badGroup = format ["%1", _group] };
                } forEach (_fm param [_x, []]);
            } forEach [6, 7, 8];
            if (_badGroup != "") exitWith { format ["the group %1 is not offered at this hub", _badGroup] };

            // a boat needs water near the hub, a spot for each (#1369)
            private _boats = { (_x select 0) isKindOf "Ship" } count (_fm select 2);
            if (_boats > 0 && {count (["boatSpots", [_hub, _boats]] call ALIVE_fnc_hub) < _boats}) exitWith { "no water" };
            ""
        };
        _result set [0, _why];
    };

    // A change to Who Can Collect or Who Can Dismantle, through ALIVE_fnc_hubRequest only. Kept over a
    // restart when the mission saves (permCanSave), until an admin picks Use module settings.
    case "permissions": {
        _result = false;
        _args params [["_rules", "", [""]], ["_names", "", [""]], ["_netId", "", [""]], ["_kind", "COLLECT", [""]], ["_dRules", "", [""]], ["_dNames", "", [""]]];
        if (isNil "_ALiVE_hubCaller") exitWith {};
        private _caller = _ALiVE_hubCaller;
        _kind = toUpper _kind;
        if !(_kind in ["COLLECT", "DISMANTLE", "BOTH"]) exitWith {};
        private _what = switch (_kind) do { case "DISMANTLE": {"dismantle"}; case "BOTH": {"collect and dismantle"}; default {"collect"} };
        if (isNull _caller) exitWith {};
        // admins only, as on FOBs: Who Can Dismantle defaults to the whole side, and the players it lets in
        // could otherwise rewrite who may use the hub (Jman, 1 Nov)
        if !(["isAdmin", [_caller]] call ALIVE_fnc_hub) exitWith {
            ["ALiVE Logistics Hub - %1 asked to change who can %2, but is no admin", name _caller, _what] call ALiVE_fnc_dump;
            if (_kind == "BOTH") then { ["notify", ["STR_ALIVE_HUB_REFUSED_ADMIN", []]] remoteExecCall ["ALIVE_fnc_hubManage", owner _caller] };
        };
        private _clean = {
            params ["_r", "_n"];
            [["filter", [_r, ["SIDE", "LEADER", "OWNER", "ITEM", "LIST"]]] call ALiVE_fnc_siteWho, ["cleanNames", [_n]] call ALiVE_fnc_siteWho]
        };
        ([_rules, _names] call _clean) params ["_rules", "_names"];
        ([_dRules, _dNames] call _clean) params ["_dRules", "_dNames"];
        if (_netId != "" && {isNil "ALiVE_hub_registry" || {!(_netId in ALiVE_hub_registry)}}) exitWith {
            ["ALiVE Logistics Hub - %1 named %2, which is no hub, so nothing changed", name _caller, _netId] call ALiVE_fnc_dump;
            ["ALiVE", localize "STR_ALIVE_HUB_PERMISSIONS_NONE"] remoteExec ["ALIVE_fnc_sendHint", owner _caller];
        };
        private _modules = if (_netId == "") then { missionNamespace getVariable ["ALiVE_hub_modules", []] } else { [(ALiVE_hub_registry get _netId) select 2] };
        if (_kind == "BOTH") exitWith {
            { _x setVariable ["ALiVE_hub_perm_collect", [_rules, _names], true]; _x setVariable ["ALiVE_hub_perm_dismantle", [_dRules, _dNames], true]; _x setVariable ["ALiVE_hub_permChanged", true] } forEach _modules;
            ["permSave"] call ALIVE_fnc_hub;
            ["ALiVE Logistics Hub - %1 set who can collect to [%2] list [%3], who can dismantle to [%4] list [%5], on %6 module(s)", name _caller, _rules, _names, _dRules, _dNames, count _modules] call ALiVE_fnc_dump;
            ["notify", ["STR_ALIVE_HUB_PERMISSIONS_SET_BOTH", [count _modules]]] remoteExecCall ["ALIVE_fnc_hubManage", owner _caller];
            _result = true;
        };
        { _x setVariable [["ALiVE_hub_perm_collect", "ALiVE_hub_perm_dismantle"] select (_kind == "DISMANTLE"), [_rules, _names], true]; _x setVariable ["ALiVE_hub_permChanged", true] } forEach _modules;
        ["permSave"] call ALIVE_fnc_hub;
        ["ALiVE Logistics Hub - %1 set who can %2 to [%3], list [%4], on %5 module(s)", name _caller, _what, _rules, _names, count _modules] call ALiVE_fnc_dump;
        ["ALiVE", format [localize (["STR_ALIVE_HUB_PERMISSIONS_SET", "STR_ALIVE_HUB_PERMISSIONS_SET_DISMANTLE"] select (_kind == "DISMANTLE")), count _modules]] remoteExec ["ALIVE_fnc_sendHint", owner _caller];
        _result = true;
    };

    // An admin drops the in-game change on a hub's module, through ALIVE_fnc_hubRequest only
    case "permReset": {
        _result = false;
        _args params [["_netId", "", [""]]];
        if (isNil "_ALiVE_hubCaller") exitWith {};
        private _caller = _ALiVE_hubCaller;
        if (isNull _caller) exitWith {};
        if !(["isAdmin", [_caller]] call ALIVE_fnc_hub) exitWith {
            ["notify", ["STR_ALIVE_HUB_REFUSED_ADMIN", []]] remoteExecCall ["ALIVE_fnc_hubManage", owner _caller];
        };
        if (isNil "ALiVE_hub_registry" || {!(_netId in ALiVE_hub_registry)}) exitWith {};
        private _m = (ALiVE_hub_registry get _netId) select 2;
        _m setVariable ["ALiVE_hub_perm_collect", nil, true];
        _m setVariable ["ALiVE_hub_perm_dismantle", nil, true];
        _m setVariable ["ALiVE_hub_permChanged", true];
        ["permSave"] call ALIVE_fnc_hub;
        ["ALiVE Logistics Hub - %1 put who can collect and dismantle back to the module's settings, on the module at %2", name _caller, mapGridPosition _m] call ALiVE_fnc_dump;
        ["notify", ["STR_ALIVE_HUB_PERMISSIONS_RESET", []]] remoteExecCall ["ALIVE_fnc_hubManage", owner _caller];
        _result = true;
    };

    case "permKey": {
        _args params [["_m", objNull, [objNull]]];
        private _p = getPosATL _m;
        _result = format ["%1:%2", round (_p select 0), round (_p select 1)];
    };

    case "permCanSave": {
        private _fob = missionNamespace getVariable ["ALiVE_sup_fob", objNull];
        _result = (!isNil "ALIVE_sys_data" && {!(missionNamespace getVariable ["ALIVE_sys_data_DISABLED", true])})
            || {!isNull _fob && {[_fob, "attribute", ["fob_persistent"]] call ALiVE_fnc_FOB}};
    };

    case "permStoreKey": {
        _result = if (isNil "ALIVE_sys_data_GROUP_ID") then {
            format ["ALiVE_HUB_%1:%2", [missionName, "%20", "-"] call CBA_fnc_replace, worldName]
        } else {
            (["_HUB"] call ALiVE_fnc_storeKeys) select 0
        };
    };

    // The saved changes are read once, after ALiVE Data has started; a module set up later is given
    // its change straight away. A module an admin changed before the read keeps that change.
    case "permLoad": {
        _args params [["_m", objNull, [objNull]]];
        if (!isServer) exitWith {};
        private _apply = {
            private _m = _this;
            if (_m getVariable ["ALiVE_hub_permChanged", false]) exitWith {};
            private _key = ["permKey", [_m]] call ALIVE_fnc_hub;
            private _row = ALiVE_hub_permStore param [ALiVE_hub_permStore findIf { (_x param [0, ""]) == _key }, []];
            if (_row isEqualTo []) exitWith {};
            private _tokens = ["SIDE", "LEADER", "OWNER", "ITEM", "LIST"];
            {
                _x params ["_var", "_v"];
                if (_v isEqualTypeArray ["", ""]) then {
                    _m setVariable [_var, [["filter", [_v select 0, _tokens]] call ALiVE_fnc_siteWho, ["cleanNames", [_v select 1]] call ALiVE_fnc_siteWho], true];
                };
            } forEach [["ALiVE_hub_perm_collect", _row param [1, []]], ["ALiVE_hub_perm_dismantle", _row param [2, []]]];
            ["ALiVE Logistics Hub - the module at %1 has who can collect %2 and who can dismantle %3, as an admin set them before the restart",
                mapGridPosition _m, _m getVariable ["ALiVE_hub_perm_collect", "(its own)"], _m getVariable ["ALiVE_hub_perm_dismantle", "(its own)"]] call ALiVE_fnc_dump;
        };
        if (!isNil "ALiVE_hub_permStore") exitWith { if (!isNull _m) then { _m call _apply } };
        if (!isNil "ALiVE_hub_permLoading") exitWith {};
        ALiVE_hub_permLoading = true;
        [_apply] spawn {
            params ["_apply"];
            private _t0 = diag_tickTime;
            private _zeus = [];
            if (["ALiVE_sys_data"] call ALiVE_fnc_isModuleAvailable) then {
                waitUntil { sleep 1; (!isNil "ALIVE_sys_data" && {!isNil "ALIVE_sys_data_DISABLED"} && {ALIVE_sys_data getVariable ["startupComplete", false]}) || {diag_tickTime - _t0 > 300} };
            };
            private _store = [];
            private _marks = [];
            if (["permCanSave"] call ALIVE_fnc_hub) then {
                private _key = ["permStoreKey"] call ALIVE_fnc_hub;
                private _plain = [];
                if (!isNil "ALIVE_sys_data" && {!(missionNamespace getVariable ["ALIVE_sys_data_DISABLED", true])}) then {
                    if (isNil "ALiVE_hub_dataHandler") then {
                        ALiVE_hub_dataHandler = [nil, "create"] call ALIVE_fnc_Data;
                        [ALiVE_hub_dataHandler, "storeType", true] call ALIVE_fnc_Data;
                    };
                    private _doc = [ALiVE_hub_dataHandler, "read", ["sup_fob", [], _key]] call ALIVE_fnc_Data;
                    if (_doc isEqualType [] && {count _doc > 0}) then {
                        private _d = [_doc, "data"] call CBA_fnc_hashGet;
                        if (!isNil "_d") then { _plain = _d };
                    };
                } else {
                    _plain = profileNamespace getVariable [_key, []];
                };
                if (_plain isEqualType [] && {(_plain param [0, ""]) isEqualTo "v1"}) then {
                    _store = (_plain param [1, []]) select { _x isEqualType [] && {(_x param [0, 0]) isEqualType ""} };
                    // the hubs a Zeus made, put back below
                    _zeus = (_plain param [2, []]) select { _x isEqualTypeParams [0, "", "", "", [], 0, []] };
                    _marks = _plain param [3, []];
                };
                if (_store isNotEqualTo []) then { ["ALiVE Logistics Hub - %1 saved permission change(s) read from %2", count _store, _key] call ALiVE_fnc_dump };
            };
            ALiVE_hub_permStore = _store;
            { _x call _apply } forEach (missionNamespace getVariable ["ALiVE_hub_modules", []]);
            // paused and removed from the War Room before the restart: the hubs up now, and any put back after this
            if (_marks isEqualType [] && {count _marks == 2}) then {
                private _flat = { private _k = []; { if (_x isEqualType []) then { { if (_x isEqualType "" && {_x != ""}) then { _k pushBackUnique _x } } forEach _x } } forEach _this; _k };
                ALiVE_hub_pausedKeys = (_marks select 0) call _flat;
                ALiVE_hub_removed = (_marks select 1) select { _x isEqualTypeArray ["", ""] };
                ALiVE_hub_removedKeys = ALiVE_hub_removed call _flat;
                private _n = [0, 0];
                {
                    private _o = _x call BIS_fnc_objectFromNetId;
                    private _k = [_y param [14, ""], ["keyAt", [[getPosATL _o, _y select 6] select (isNull _o)]] call ALIVE_fnc_hub];
                    if ((_k arrayIntersect ALiVE_hub_removedKeys) isNotEqualTo []) then {
                        ["adminRemove", [_x, "the save", true]] call ALIVE_fnc_hub; _n set [1, (_n select 1) + 1];
                    } else {
                        if ((_k arrayIntersect ALiVE_hub_pausedKeys) isNotEqualTo []) then { ["adminPause", [_x, true, "the save"]] call ALIVE_fnc_hub; _n set [0, (_n select 0) + 1] };
                    };
                } forEach +(missionNamespace getVariable ["ALiVE_hub_registry", createHashMap]);
                if (_n isNotEqualTo [0, 0]) then { ["ALiVE Logistics Hub - from before the restart: %1 hub(s) paused again, %2 removed again", _n select 0, _n select 1] call ALiVE_fnc_dump };
            };
            if (_zeus isNotEqualTo []) then { ["zeusRestore", [_zeus]] call ALIVE_fnc_hub };
        };
    };

    // Every module's change, by where it stands, over what was read: a module this mission doesn't
    // have (a Zeus hub's from an earlier start) keeps its row
    case "permSave": {
        if (!isServer || {!(["permCanSave"] call ALIVE_fnc_hub)}) exitWith {};
        if (isNil "ALiVE_hub_permStore") exitWith {
            [] spawn { private _ALiVE_hubEvent = true; waitUntil { sleep 1; !isNil "ALiVE_hub_permStore" }; ["permSave"] call ALIVE_fnc_hub };
        };
        private _store = +ALiVE_hub_permStore;
        {
            private _key = ["permKey", [_x]] call ALIVE_fnc_hub;
            private _c = _x getVariable ["ALiVE_hub_perm_collect", []];
            private _d = _x getVariable ["ALiVE_hub_perm_dismantle", []];
            private _i = _store findIf { (_x param [0, ""]) == _key };
            if (_i > -1) then { _store deleteAt _i };
            if (_c isEqualTypeArray ["", ""] || {_d isEqualTypeArray ["", ""]}) then { _store pushBack [_key, _c, _d] };
        } forEach (missionNamespace getVariable ["ALiVE_hub_modules", []]);
        ALiVE_hub_permStore = _store;
        // and the hubs a Zeus made: [1 on an object or 2 a container put down, side, module (permKey), class, posATL, dir,
        // up, name, owner], where they were made (a destroyed one is rebuilt there); with any from an earlier start that
        // couldn't be put back this time (its module gone), so they aren't lost. The hubs the module built (3) add what
        // they were built at and the seconds left until a down one is back (-1 up, 0 lost for good)
        private _zeus = +(missionNamespace getVariable ["ALiVE_hub_zeusKept", []]);
        {
            private _z = _y param [11, 0];
            if (_z in [1, 2, 3]) then {
                _y params ["_side", "_alive", "_logic", "", "", "_class", "_pos", "_dir", "_up", ["_name", ""], ["_owner", ""]];
                // where it stands now, settled, when it is there; else where it was made
                private _o = _x call BIS_fnc_objectFromNetId;
                if (!isNull _o && {alive _o}) then { _pos = getPosATL _o; _dir = getDir _o; _up = vectorUp _o };
                private _row = [_z, _side, ["permKey", [_logic]] call ALIVE_fnc_hub, _class, _pos, _dir, _up, _name, _owner];
                if (_z == 3) then {
                    private _left = -1;
                    if (!_alive) then { _left = ["left", ["hub:" + _x]] call ALiVE_fnc_siteClock; _left = [0, 1 max round _left] select (_left >= 0) };
                    _row append [_y param [12, ""], _left];
                };
                _zeus pushBack _row;
            };
        } forEach (missionNamespace getVariable ["ALiVE_hub_registry", createHashMap]);
        // the hubs the War Room paused or removed, by where they were first made and where they stand
        private _paused = [];
        {
            if ((_y param [13, false]) isEqualTo true) then {
                private _o = _x call BIS_fnc_objectFromNetId;
                _paused pushBack [_y param [14, ""], ["keyAt", [[getPosATL _o, _y select 6] select (isNull _o)]] call ALIVE_fnc_hub];
            };
        } forEach (missionNamespace getVariable ["ALiVE_hub_registry", createHashMap]);
        private _key = ["permStoreKey"] call ALIVE_fnc_hub;
        private _plain = ["v1", _store, _zeus, [_paused, missionNamespace getVariable ["ALiVE_hub_removed", []]]];
        if (!isNil "ALIVE_sys_data" && {!(missionNamespace getVariable ["ALIVE_sys_data_DISABLED", true])}) then {
            if (isNil "ALiVE_hub_dataHandler") then {
                ALiVE_hub_dataHandler = [nil, "create"] call ALIVE_fnc_Data;
                [ALiVE_hub_dataHandler, "storeType", true] call ALIVE_fnc_Data;
            };
            private _doc = [[["data", _plain]]] call CBA_fnc_hashCreate;
            // the War Room backend updates a document by its revision, as for the FOBs
            private _prev = [ALiVE_hub_dataHandler, "read", ["sup_fob", [], _key]] call ALIVE_fnc_Data;
            if (_prev isEqualType [] && {count _prev > 0}) then {
                private _rev = [_prev, "_rev"] call CBA_fnc_hashGet;
                if (!isNil "_rev") then { [_doc, "_rev", _rev] call CBA_fnc_hashSet };
            };
            [ALiVE_hub_dataHandler, "write", ["sup_fob", _doc, false, _key]] call ALIVE_fnc_Data;
        } else {
            profileNamespace setVariable [_key, _plain];
            saveProfileNamespace;
        };
        ["ALiVE Logistics Hub - %1 permission change(s) and %2 Zeus or built hub(s) saved to %3", count _store, count _zeus, _key] call ALiVE_fnc_dump;
        _result = true;
    };

    // server, from the read: the hubs a Zeus made before the restart, once every Hub module has started. Each takes
    // its own module back (by where the module stands), else one of its side; with neither it is kept in the save for
    // a later start. One made on an object comes back on that object when the mission has it again; a container put
    // down is put down again. They keep their names and owners.
    case "zeusRestore": {
        _args params [["_rows", [], [[]]]];
        if (!isServer || {_rows isEqualTo []}) exitWith {};
        [_rows] spawn {
            params ["_rows"];
            private _t0 = time;
            waitUntil { sleep 2; ((allMissionObjects "ALiVE_sup_logistics_hub") findIf { isNil {_x getVariable "ALiVE_hub_settings"} }) < 0 || {time - _t0 > 120} };
            private _kept = [];
            private _made = [];
            private _down = [];
            {
                _x params ["_z", "_side", "_modKey", "_class", "_pos", "_dir", "_up", ["_name", ""], ["_owner", ""], ["_kind", ""], ["_left", -1]];
                // a built hub comes back only on its restored layout: without one the module builds afresh, and one
                // lost for good stays lost
                if (_z == 3 && {isNil QMOD(COMPOSITIONS_LOADED) || {_left == 0}}) then { continue };
                private _mods = missionNamespace getVariable ["ALiVE_hub_modules", []];
                private _i = _mods findIf { !isNull _x && {(["permKey", [_x]] call ALIVE_fnc_hub) == _modKey} };
                if (_i < 0) then { _i = _mods findIf { !isNull _x && {((["settings", [_x]] call ALIVE_fnc_hub) select 0) == _side} } };
                if (_i < 0) then {
                    _kept pushBack _x;
                    ["ALiVE Logistics Hub - the Zeus hub %1 at %2 has no %3 Hub module this time, so it waits in the save", _class, mapGridPosition _pos, _side] call ALiVE_fnc_dump;
                } else {
                    private _hub = objNull;
                    if (_z in [1, 3]) then {
                        // a built hub's crate is in its restored layout, where the layout first set it down
                        private _near = (nearestObjects [_pos, [_class], [3, 10] select (_z == 3)]) select { alive _x && {!((_x call BIS_fnc_netId) in ALiVE_hub_registry)} };
                        if (_near isNotEqualTo []) then { _hub = _near select 0 };
                    };
                    // a container put down, or a built hub's crate the layout didn't have (one was added)
                    if (_z == 2 || {_z == 3 && {isNull _hub}}) then {
                        _hub = createVehicle [_class, _pos, [], 0, "CAN_COLLIDE"];
                        _hub setDir _dir;
                        _hub setVectorUp _up;
                        _hub setPosATL _pos;
                        // Player Logistics no longer saves a hub's crate (#1210); a copy an older save of it made here goes
                        if (!isNil "ALiVE_SYS_LOGISTICS") then { [ALiVE_SYS_LOGISTICS, "ownedClean", _hub] call ALiVE_fnc_logistics };
                    };
                    if (isNull _hub) then {
                        ["ALiVE Logistics Hub - the Zeus hub on a %1 at %2 is left out: the mission doesn't have that object now", _class, mapGridPosition _pos] call ALiVE_fnc_dump;
                    } else {
                        _hub setVariable ["ALiVE_hub_name", _name];
                        _hub setVariable ["ALiVE_hub_owner", _owner];
                        _hub setVariable ["ALiVE_hub_zeus", _z];
                        if (_z == 3) then {
                            _hub setVariable ["ALiVE_hub_built", _kind, true];
                            if (_left > 0) then { _down pushBack [_hub, _left] };
                            // a command post hub (MCS Containers At Built Hubs): powered again, its medical container back
                            if (typeOf _hub == "Land_MCS_CommandPost_F" && {!isNil "ALiVE_fnc_MCSCompat"} && {["loaded"] call ALiVE_fnc_MCSCompat}) then {
                                ["hubContainers", [getPosATL _hub, _side, "Logistics Hub", _hub]] call ALiVE_fnc_MCSCompat;
                            };
                        };
                        // a side other than its module's only when that module lets the enemy take hubs
                        private _ms = ["settings", [_mods select _i]] call ALIVE_fnc_hub;
                        _made pushBack [_hub, _mods select _i, ["", _side] select (_side != (_ms select 0) && {_ms param [15, false]})];
                    };
                };
            } forEach _rows;
            ALiVE_hub_zeusKept = _kept;
            if (_made isEqualTo []) exitWith {};
            // a moment for players' machines to learn of the new objects before their hold actions are sent
            sleep 1;
            { ["tag", _x] call ALIVE_fnc_hub } forEach _made;
            // a built hub that was down before the restart is down still, back after the rest of its repair time,
            // with no notification: nothing was lost just now
            {
                _x params ["_hub", "_left"];
                private _netId = _hub call BIS_fnc_netId;
                private _e = ALiVE_hub_registry get _netId;
                _e set [1, false];
                private _logic = _e select 2;
                _hub setVariable ["ALiVE_hub", [_e select 0, false, (["settings", [_logic]] call ALIVE_fnc_hub) select 1, _logic], true];
                _hub setVariable ["ALiVE_hub_backAt", ([time, serverTime] select isMultiplayer) + _left, true];
                ["start", ["hub:" + _netId, _left, "ALIVE_fnc_hub", ["hubRestore", [_netId]], [_e select 0, _e select 6, ["siteLabel", [_netId, true]] call ALIVE_fnc_hub, "back"]]] call ALiVE_fnc_siteClock;
            } forEach _down;
            publicVariable "ALiVE_hub_list";
            ["ALiVE Logistics Hub - %1 hub(s) a Zeus made or the module built before the restart are back: %2", count _made, _made apply { [typeOf (_x select 0), mapGridPosition (_x select 0), (_x select 0) getVariable ["ALiVE_hub_name", ""], (_x select 0) getVariable ["ALiVE_hub_built", ""], ((_x select 0) getVariable ["ALiVE_hub", []]) param [1, false]] }] call ALiVE_fnc_dump;
            // supply points once Military Logistics has its network, as the synced hubs are
            private _t1 = time;
            waitUntil { sleep 5; !isNil "ALIVE_ML_supplyNetwork" || {time - _t1 > 600} };
            { ["nodeAdd", [_x select 0]] call ALIVE_fnc_hub } forEach _made;
        };
    };

    // A player's dismantle hold action finished; everything it showed on their machine is asked again
    // Trade In Vehicles (AshTray, 1 Nov): a vehicle driven to one of the side's hubs, given up for a share
    // of the one point a vehicle takes from the force pool: half for anything not of the player's side, the
    // module's share for his own, less for damage. What doesn't make a whole point is kept for the
    // faction toward the next. [vehicle netId] -> true when traded
    // A towed or captured artillery piece counts as a vehicle too (#1145): its gunner trades it in; other static weapons don't.
    case "tradeIn": {
        _result = false;
        _args params [["_vid", "", [""]]];
        if (isNil "_ALiVE_hubCaller") exitWith {};
        private _caller = _ALiVE_hubCaller;
        private _v = _vid call BIS_fnc_objectFromNetId;
        private _tell = { params ["_key", ["_a", []]]; ["notify", [_key, _a]] remoteExecCall ["ALIVE_fnc_hubManage", owner _caller] };
        if (isNull _caller || {!alive _caller} || {isNull _v}) exitWith {};
        if (!alive _v || {!(_v isKindOf "LandVehicle" || {_v isKindOf "Air"} || {_v isKindOf "Ship"})} || {_v isKindOf "StaticWeapon" && {!([_v] call ALIVE_fnc_isArtillery)}}) exitWith { ["STR_ALIVE_HUB_TRADE_REFUSED_WHAT"] call _tell };
        private _hub = ["nearHub", [_caller]] call ALIVE_fnc_hub;
        if (isNull _hub) exitWith { ["STR_ALIVE_HUB_TRADE_REFUSED_FAR"] call _tell };
        private _info = _hub getVariable ["ALiVE_hub", []];
        private _s = ["settings", [_info param [3, objNull]]] call ALIVE_fnc_hub;
        private _mode = _s param [13, "OFF"];
        if (_mode == "OFF") exitWith { ["STR_ALIVE_HUB_TRADE_REFUSED_OFF"] call _tell };
        if (_v distance _hub > (_info param [2, 30])) exitWith { ["STR_ALIVE_HUB_TRADE_REFUSED_FAR"] call _tell };
        if (vehicle _caller != _v && {_caller distance _v > 8}) exitWith { ["STR_ALIVE_HUB_TRADE_REFUSED_FAR"] call _tell };
        if !(["mayCollect", [_caller, _hub]] call ALIVE_fnc_hub) exitWith { ["STR_ALIVE_HUB_REFUSED_NOT_ALLOWED"] call _tell };
        if ((crew _v) findIf { alive _x && {_x != _caller} } > -1) exitWith { ["STR_ALIVE_HUB_TRADE_REFUSED_CREWED"] call _tell };
        // made at a hub or a FOB, or recruited: those go back with Recycle or Dismiss, at what was paid
        if (!isNil {_v getVariable "ALiVE_hub_made"} || {!isNil {_v getVariable "ALiVE_FOB_object"}} || {!isNil {_v getVariable "ALiVE_recruitCost"}}) exitWith { ["STR_ALIVE_HUB_TRADE_REFUSED_MADE"] call _tell };
        // whose it is: its faction's side, else its class's side
        private _cfgSide = getNumber (configOf _v >> "side");
        private _vSide = [(faction _v) call ALiVE_fnc_factionSide] call ALIVE_fnc_sideObjectToNumber;
        if !(_vSide in [0, 1, 2, 3]) then { _vSide = _cfgSide };
        private _vSideText = [_vSide] call ALIVE_fnc_sideNumberToText;
        // but the side that last crewed it counts first: compiled groups of one side often drive another's
        // vehicles, and a GUER group's BLUFOR truck read as the player's own (AshTray, 12 Nov). The crew's side
        // is the one ALiVE left on it (its profile's side, kept on the vehicle once a player gets in and the profile
        // goes), else its profile's while it is still profiled, else that of a dead crewman still inside.
        private _crewSide = _v getVariable ["ALiVE_lastCrewSide", ""];
        if !(_crewSide isEqualType "" && {_crewSide in ["WEST", "EAST", "GUER"]}) then { _crewSide = "" };
        private _pid = _v getVariable ["profileID", ""];
        if (_crewSide == "" && {_pid isEqualType ""} && {_pid != ""} && {!isNil "ALIVE_profileHandler"}) then {
            private _p = [ALIVE_profileHandler, "getProfile", _pid] call ALIVE_fnc_profileHandler;
            if (!isNil "_p") then {
                private _ps = [_p, "side"] call ALIVE_fnc_hashGet;
                if (!isNil "_ps" && {_ps isEqualType ""}) then { _crewSide = _ps };
            };
        };
        if !(_crewSide in ["WEST", "EAST", "GUER"]) then {
            _crewSide = "";
            private _dead = (crew _v) select { !alive _x && {_x isKindOf "CAManBase"} };
            if !(_dead isEqualTo []) then { _crewSide = [getNumber (configOf (_dead select 0) >> "side")] call ALIVE_fnc_sideNumberToText };
            if !(_crewSide in ["WEST", "EAST", "GUER"]) then { _crewSide = "" };
        };
        if (_crewSide != "") then { _vSideText = _crewSide };
        private _me = ["unitSide", [_caller]] call ALIVE_fnc_hub;
        private _own = _vSideText == _me || {_crewSide == "" && {faction _v == faction _caller}};
        private _enemy = !_own && {_vSideText in ["WEST", "EAST", "GUER"]} && {[[_me] call ALIVE_fnc_sideTextToObject, [_vSideText] call ALIVE_fnc_sideTextToObject] call BIS_fnc_sideIsEnemy};
        if (_mode == "ENEMY" && {!_enemy}) exitWith { ["STR_ALIVE_HUB_TRADE_REFUSED_NOTENEMY"] call _tell };
        private _faction = faction _caller;
        if (isNil "ALIVE_globalForcePool" || {!(_faction in (ALIVE_globalForcePool select 1))}) exitWith { ["STR_ALIVE_HUB_TRADE_REFUSED_NOPOOL"] call _tell };
        private _share = [0.5, _s param [14, 0.75]] select _own;
        private _worth = (round (_share * (1 - (damage _v max 0 min 1)) * 100)) / 100;
        if (_worth <= 0) exitWith { ["STR_ALIVE_HUB_TRADE_REFUSED_WRECK"] call _tell };

        private _class = typeOf _v;
        private _dmg = (round (damage _v * 100)) / 100;
        if (vehicle _caller == _v) then { moveOut _caller };
        { if (!alive _x) then { deleteVehicle _x } } forEach crew _v;
        deleteVehicle _v;
        if (isNil "ALiVE_hub_tradeCarry") then { ALiVE_hub_tradeCarry = createHashMap };
        private _sum = (ALiVE_hub_tradeCarry getOrDefault [_faction, 0]) + _worth;
        private _whole = floor (_sum + 0.001);
        ALiVE_hub_tradeCarry set [_faction, (round ((_sum - _whole) * 100)) / 100 max 0];
        private _pool = [ALIVE_globalForcePool, _faction, 0] call ALIVE_fnc_hashGet;
        if (_pool isEqualType "") then { _pool = parseNumber _pool };
        if (_whole > 0) then { [ALIVE_globalForcePool, _faction, _pool + _whole] call ALIVE_fnc_hashSet };
        // the trader's Logistics tablet shows the new pool now, not at its next 30 s check (AshTray, #1182)
        [nil, "displayForcePool", [_faction, _pool + _whole]] remoteExecCall ["ALIVE_fnc_PR", _caller];
        ["STR_ALIVE_HUB_TRADED", [_worth, _whole, _pool + _whole, ALiVE_hub_tradeCarry get _faction]] call _tell;
        ["ALiVE Logistics Hub - %1 traded in %2 (%3, damage %4) at %5: worth %6, %7 added to %8's force pool (now %9), %10 kept",
            name _caller, _class, format ["%1%2", ["other", "own side"] select _own, ["", format [", last crewed by %1", _crewSide]] select (_crewSide != "")], _dmg, _hub call BIS_fnc_netId, _worth, _whole, _faction, _pool + _whole, ALiVE_hub_tradeCarry get _faction] call ALiVE_fnc_dump;
        _result = true;
    };

    case "dismantle": {
        _result = false;
        _args params [["_netId", "", [""]]];
        if (isNil "_ALiVE_hubCaller") exitWith {};
        private _caller = _ALiVE_hubCaller;
        if (isNull _caller || {!alive _caller} || {isNil "ALiVE_hub_registry"} || {!(_netId in ALiVE_hub_registry)}) exitWith {};
        private _e = ALiVE_hub_registry get _netId;
        private _hub = _netId call BIS_fnc_objectFromNetId;
        private _why = call {
            if (!(_e select 1) || {isNull _hub}) exitWith { "the hub is down" };
            // a large building is reached at its walls, not its centre
            if (_caller distance2D _hub > (10 max ((sizeOf typeOf _hub) / 2 + 2))) exitWith { format ["%1 is %2 m from it", name _caller, round (_caller distance2D _hub)] };
            if ((["unitSide", [_caller]] call ALIVE_fnc_hub) == (_e select 0)) exitWith {
                ["", format ["%1 may not dismantle it (Who Can Dismantle)", name _caller]] select !(["mayDismantle", [_caller, _hub]] call ALIVE_fnc_hub)
            };
            private _hs = [_e select 0] call ALIVE_fnc_sideTextToObject;
            if !((["settings", [_e select 2]] call ALIVE_fnc_hub) select 7) exitWith { "the enemy can't dismantle it" };
            if !([side group _caller, _hs] call BIS_fnc_sideIsEnemy) exitWith { format ["%1 is not its enemy", name _caller] };
            // its side's soldiers, spawned, or held by ALiVE as profiles not spawned (a spawned one is already counted above)
            if (({alive _x && {side group _x == _hs}} count (_hub nearEntities [["CAManBase", "LandVehicle", "StaticWeapon"], 60])) > 0
                || {!isNil "ALiVE_profileSystem" && {(([getPosATL _hub, 60, [_e select 0, "entity"], true] call ALIVE_fnc_getNearProfiles) findIf { !([_x, "active", false] call ALIVE_fnc_hashGet) }) >= 0}}) exitWith {
                ["ALiVE", localize "STR_ALIVE_HUB_DISMANTLE_DEFENDED"] remoteExec ["ALIVE_fnc_sendHint", owner _caller];
                "its side is within 60 m"
            };
            ""
        };
        if (_why != "") exitWith {
            ["ALiVE Logistics Hub - %1 asked to dismantle %2, refused: %3", name _caller, _netId, _why] call ALiVE_fnc_dump;
        };
        private _enemy = (["unitSide", [_caller]] call ALIVE_fnc_hub) != (_e select 0);
        ["hubDown", [_netId, false, name _caller, _enemy]] call ALIVE_fnc_hub;
        if (_enemy) then {
            ["ALiVE", format [localize "STR_ALIVE_HUB_DISMANTLED_BY_US", mapGridPosition _hub]] remoteExec ["ALIVE_fnc_sendHint", side group _caller];
            ["HQ", format [localize "STR_ALIVE_HUB_DISMANTLED_BY_US", mapGridPosition _hub], "side"] remoteExec ["ALIVE_fnc_radioLog", side group _caller];
            ["record", [str side group _caller, "HQ", format [localize "STR_ALIVE_HUB_DISMANTLED_BY_US", mapGridPosition _hub]]] call ALIVE_fnc_radioLogStore;
        };
        _result = true;
    };

    case "hubDown": {
        _args params [["_netId", "", [""]], ["_destroyed", false, [false]], ["_by", "", [""]], ["_enemy", false, [false]]];
        if (!isServer || {isNil "ALiVE_hub_registry"} || {!(_netId in ALiVE_hub_registry)}) exitWith {};
        private _e = ALiVE_hub_registry get _netId;
        if !(_e select 1) exitWith {};
        _e set [1, false];
        private _logic = _e select 2;
        private _s = ["settings", [_logic]] call ALIVE_fnc_hub;
        private _hub = _netId call BIS_fnc_objectFromNetId;
        if (!isNull _hub) then { _hub setVariable ["ALiVE_hub", [_e select 0, false, _s select 1, _logic], true] };
        ["nodeRemove", [_netId]] call ALIVE_fnc_hub;
        private _grid = mapGridPosition (_e select 6);
        private _repair = _s select 9;
        private _label = ["siteLabel", [_netId]] call ALIVE_fnc_hub;
        // destroyed: down or lost, worded as every site's is (ALiVE_fnc_siteClock); dismantled says by whom
        if (_destroyed) then {
            ["notify", [["lost", "down"] select (_repair > 0), _e select 0, _label, _repair / 60]] call ALiVE_fnc_siteClock;
        } else {
            private _msg = if (_enemy) then { format [localize "STR_ALIVE_HUB_DISMANTLED", _grid] } else { format [localize "STR_ALIVE_HUB_DISMANTLED_OWN", _grid, _by] };
            ["ALiVE", _msg] remoteExec ["ALIVE_fnc_sendHint", [_e select 0] call ALIVE_fnc_sideTextToObject];
            ["HQ", _msg, "side"] remoteExec ["ALIVE_fnc_radioLog", [_e select 0] call ALIVE_fnc_sideTextToObject];
            // kept by the server too, so the side's log has it even with none of its players on
            ["record", [_e select 0, "HQ", _msg]] call ALIVE_fnc_radioLogStore;
        };
        ["ALiVE Logistics Hub: %1 at %2 is down (%3)", _e select 5, _grid, ["dismantled", "destroyed"] select _destroyed] call _debug;

        // a repair later on the sites' shared clock, which also puts it on its side's maps; going down
        // again before then starts the wait again
        if (_repair > 0) then {
            // when it comes back, for the Manage Hub window
            if (!isNull _hub) then { _hub setVariable ["ALiVE_hub_backAt", ([time, serverTime] select isMultiplayer) + _repair, true] };
            ["start", ["hub:" + _netId, _repair, "ALIVE_fnc_hub", ["hubRestore", [_netId]], [_e select 0, _e select 6, ["siteLabel", [_netId, true]] call ALIVE_fnc_hub, "back"]]] call ALiVE_fnc_siteClock;
        };
        // a built hub is saved down, with its repair time left, or lost
        if ((_e param [11, 0]) == 3) then { ["permSave"] call ALIVE_fnc_hub };
    };

    // where a hub stands, to the metre, as the saves find it: "x:y"
    case "keyAt": {
        _args params [["_p", [0, 0, 0], [[]]]];
        _result = format ["%1:%2", round (_p param [0, 0]), round (_p param [1, 0])];
    };

    // The War Room's live map, on the server with no player (never through ALIVE_fnc_hubRequest, never from another
    // machine). [ok, message key, its arguments]
    case "admin";
    case "adminPause";
    case "adminMove";
    case "adminRemove": {
        _result = [false, "", []];
        if (!isServer || {!isNil "_ALiVE_hubCaller"} || {isRemoteExecuted && {remoteExecutedOwner != 2}}) exitWith {};
        private _sub = _op;
        private _a = _args;
        private _by = "";
        switch (_op) do {
            case "admin": { _args params [["_o", "", [""]], ["_x2", [], [[]]], ["_b", "", [""]]]; _sub = _o; _a = _x2; _by = _b };
            case "adminPause": { _by = _args param [2, ""] };
            case "adminMove": { _by = _args param [3, ""] };
            case "adminRemove": { _by = _args param [1, ""] };
        };
        if !(_by isEqualType "" && {_by != ""}) exitWith {};
        private _netId = _a param [0, ""];
        if (!(_netId isEqualType "") || {isNil "ALiVE_hub_registry"} || {!(_netId in ALiVE_hub_registry)}) exitWith { _result = [false, "STR_ALIVE_HUB_PERMISSIONS_NONE", []] };
        private _e = ALiVE_hub_registry get _netId;
        private _hub = _netId call BIS_fnc_objectFromNetId;
        private _label = ["label", [_hub]] call ALIVE_fnc_hub;
        if ((_e param [9, ""]) != "") then { _label = _e select 9 };
        switch (_sub) do {
            case "rename": {
                private _name = _a param [1, ""];
                if !(_name isEqualType "") exitWith {};
                _name = ["cleanName", [_name]] call ALIVE_fnc_hub;
                if (!isNull _hub) then { _hub setVariable ["ALiVE_hub_name", _name, true] };
                _e set [9, _name];
                ["ALiVE Logistics Hub - %1 named %2 at %3 [%4]", _by, _e select 5, mapGridPosition (_e select 6), _name] call ALiVE_fnc_dump;
                if ((_e param [11, 0]) > 0) then { ["permSave"] call ALIVE_fnc_hub };
                _result = [true, ["STR_ALIVE_HUB_RENAMED", "STR_ALIVE_HUB_RENAME_CLEARED"] select (_name == ""), [[_name], []] select (_name == "")];
            };
            case "permReset": {
                private _m = _e select 2;
                _m setVariable ["ALiVE_hub_perm_collect", nil, true];
                _m setVariable ["ALiVE_hub_perm_dismantle", nil, true];
                _m setVariable ["ALiVE_hub_permChanged", true];
                ["permSave"] call ALIVE_fnc_hub;
                ["ALiVE Logistics Hub - %1 put who can collect and dismantle back to the module's settings, on the module at %2", _by, mapGridPosition _m] call ALiVE_fnc_dump;
                _result = [true, "STR_ALIVE_HUB_PERMISSIONS_RESET", []];
            };
            case "adminPause": {
                private _on = _a param [1, true];
                if !(_on isEqualType true) exitWith {};
                _e set [13, _on];
                if (!isNull _hub) then { _hub setVariable ["ALiVE_hub_paused", _on, true] };
                // no supply from it while paused; back in the network when it works again
                if (_on) then { ["nodeRemove", [_netId]] call ALIVE_fnc_hub } else { if (!isNull _hub) then { ["nodeAdd", [_hub]] call ALIVE_fnc_hub } };
                if (_by != "the save") then {
                    ["permSave"] call ALIVE_fnc_hub;
                    ["ALiVE Logistics Hub - %1 %2 %3 at %4", _by, ["resumed", "paused"] select _on, _label, mapGridPosition (_e select 6)] call ALiVE_fnc_dump;
                };
                _result = [true, ["STR_ALIVE_HUB_ADMIN_RESUMED", "STR_ALIVE_HUB_ADMIN_PAUSED"] select _on, [_label]];
            };
            case "adminMove": {
                _a params ["", ["_pos", [], [[]]], ["_dir", 0, [0]]];
                if !(_pos isEqualTypeParams [0, 0]) exitWith {};
                if (isNull _hub || {!alive _hub} || {!(_e select 1)}) exitWith { _result = [false, "STR_ALIVE_HUB_ADMIN_DOWN", [_label]] };
                private _from = mapGridPosition _hub;
                _pos = [_pos select 0, _pos select 1, 0];
                _hub setDir _dir;
                _hub setPosATL _pos;
                _hub setVectorUp (surfaceNormal _pos);
                _hub setVelocity [0, 0, 0];
                // a hub can be a physics object (a cargo container is): moved, it settled somewhere else on a player's
                // machine, one far off above all (21 m away and 2.6 m up, with the server's own copy at rest at the
                // spot, so nothing put it right). Put down again as it settles, every machine ends where the server is
                [_hub, _pos, _dir] spawn {
                    params ["_h", "_p", "_d"];
                    {
                        sleep _x;
                        if (isNull _h || {!alive _h}) exitWith {};
                        _h setDir _d;
                        _h setPosATL _p;
                        _h setVectorUp (surfaceNormal _p);
                        _h setVelocity [0, 0, 0];
                    } forEach [1, 2, 4];
                };
                _e set [6, getPosATL _hub];
                _e set [7, getDir _hub];
                _e set [8, vectorUp _hub];
                // its supply point follows it (players' map markers follow by themselves)
                ["nodeRemove", [_netId]] call ALIVE_fnc_hub;
                ["nodeAdd", [_hub]] call ALIVE_fnc_hub;
                ["permSave"] call ALIVE_fnc_hub;
                ["ALiVE Logistics Hub - %1 moved %2 from %3 to %4", _by, _label, _from, mapGridPosition _hub] call ALiVE_fnc_dump;
                _result = [true, "STR_ALIVE_HUB_ADMIN_MOVED", [_label, mapGridPosition _hub]];
            };
            case "adminRemove": {
                // no repair later, no actions, no supply point, off the list and the map
                ["cancel", ["hub:" + _netId]] call ALiVE_fnc_siteClock;
                remoteExec ["", "ALiVE_hub_enemy_" + _netId];
                remoteExec ["", "ALiVE_hub_own_" + _netId];
                remoteExec ["", "ALiVE_hub_manage_" + _netId];
                ["nodeRemove", [_netId]] call ALIVE_fnc_hub;
                ALiVE_hub_registry deleteAt _netId;
                ALiVE_hub_list = ALiVE_hub_list select { !isNull _x && {_x != _hub} };
                publicVariable "ALiVE_hub_list";
                if (!isNull _hub) then {
                    _hub setVariable ["ALiVE_hub", nil, true];
                    _hub setVariable ["ALiVE_hub_backAt", nil, true];
                    _hub setVariable ["ALiVE_hub_paused", nil, true];
                    _hub setVariable ["ALiVE_hub_stats", nil, true];
                };
                // never back, also after a restart: kept by where it was first made and where it stands
                if (_by != "the save") then {
                    if (isNil "ALiVE_hub_removed") then { ALiVE_hub_removed = [] };
                    private _k = [_e param [14, ""], ["keyAt", [[getPosATL _hub, _e select 6] select (isNull _hub)]] call ALIVE_fnc_hub];
                    ALiVE_hub_removed pushBack _k;
                    if (isNil "ALiVE_hub_removedKeys") then { ALiVE_hub_removedKeys = [] };
                    { if (_x != "") then { ALiVE_hub_removedKeys pushBackUnique _x } } forEach _k;
                    ["permSave"] call ALIVE_fnc_hub;
                    ["ALiVE Logistics Hub - %1 removed %2 at %3 for good", _by, _label, mapGridPosition (_e select 6)] call ALiVE_fnc_dump;
                };
                _result = [true, "STR_ALIVE_HUB_ADMIN_REMOVED", [_label]];
            };
        };
    };

    // Military Logistics: a delivery sets off from a hub, or a delivery's event is over. ALiVE_hub_stats on the hub,
    // read by the War Room's live map: [deliveries from it still under way, serverTime the last one set off or -1]
    case "statsDeparture": {
        _args params [["_netId", "", [""]], ["_eventID", ""]];
        if (!isServer || {_netId == ""}) exitWith {};
        if (isNil "ALiVE_hub_queue") then { ALiVE_hub_queue = createHashMap };
        private _ids = ALiVE_hub_queue getOrDefault [_netId, []];
        _ids pushBackUnique _eventID;
        ALiVE_hub_queue set [_netId, _ids];
        private _hub = _netId call BIS_fnc_objectFromNetId;
        if (!isNull _hub) then { _hub setVariable ["ALiVE_hub_stats", [count _ids, [time, serverTime] select isMultiplayer], true] };
    };
    case "statsEventDone": {
        _args params [["_eventID", ""]];
        if (!isServer || {isNil "ALiVE_hub_queue"}) exitWith {};
        {
            if (_eventID in _y) then {
                _y deleteAt (_y find _eventID);
                private _hub = _x call BIS_fnc_objectFromNetId;
                if (!isNull _hub) then { _hub setVariable ["ALiVE_hub_stats", [count _y, (_hub getVariable ["ALiVE_hub_stats", [0, -1]]) param [1, -1]], true] };
            };
        } forEach ALiVE_hub_queue;
    };

    // how every site's notifications and map name it: by its name, else by its grid
    case "siteLabel": {
        _args params [["_netId", "", [""]], ["_forMap", false, [false]]];
        private _e = (missionNamespace getVariable ["ALiVE_hub_registry", createHashMap]) getOrDefault [_netId, []];
        private _name = _e param [9, ""];
        // for the map marker each player's machine writes: the keys, put into words there
        if (_forMap) exitWith {
            private _key = ["builtKey", [_name, _e param [12, ""]]] call ALIVE_fnc_hub;
            _result = switch (true) do {
                case (_key != ""): { ["STR_ALIVE_SITE_HUB_NAMED", _key, true] };
                case (_name != ""): { ["STR_ALIVE_SITE_HUB_NAMED", _name] };
                default { ["STR_ALIVE_SITE_HUB", mapGridPosition (_e param [6, [0, 0, 0]])] };
            };
        };
        _result = if (_name != "") then { format [localize "STR_ALIVE_SITE_HUB_NAMED", _name] } else { format [localize "STR_ALIVE_SITE_HUB", mapGridPosition (_e param [6, [0, 0, 0]])] };
    };

    case "hubRestore": {
        _args params [["_netId", "", [""]]];
        if (!isServer || {isNil "ALiVE_hub_registry"} || {!(_netId in ALiVE_hub_registry)}) exitWith {};
        private _e = ALiVE_hub_registry get _netId;
        // back by its repair time or by other means: either way no wait is left
        ["cancel", ["hub:" + _netId]] call ALiVE_fnc_siteClock;
        if (_e select 1) exitWith {};
        private _label = ["siteLabel", [_netId]] call ALIVE_fnc_hub;
        _e params ["_side", "", "_logic", "", "", "_class", "_pos", "_dir", "_up", ["_name", ""], ["_owner", ""]];
        private _hub = _netId call BIS_fnc_objectFromNetId;
        // Taken When Held: the enemy holding its ground now, with none of its side there, has it back as theirs
        private _was = _side;
        if ((["settings", [_logic]] call ALIVE_fnc_hub) param [15, false]) then {
            private _taker = ["holder", [_pos, _side, 60]] call ALiVE_fnc_siteClock;
            if (_taker != "") then { _side = _taker; _e set [0, _taker] };
        };
        // mended where it stands, and its ruins cleared; a dismantled hub has none, so nothing nearby is touched
        if (isNull _hub || {!alive _hub}) then {
            if (!isNull _hub) then { _hub setDamage 0 };
            { if ((_x distance2D _pos) <= 10) then { deleteVehicle _x } } forEach (nearestObjects [_pos, ["Ruins_F"], 15]);
        };
        if (isNull _hub || {!alive _hub}) then {
            // it can't be mended: a new one of the same kind in the same place, a hub under its own id
            if (!isNull _hub) then { deleteVehicle _hub };
            remoteExec ["", "ALiVE_hub_enemy_" + _netId];
            remoteExec ["", "ALiVE_hub_own_" + _netId];
            remoteExec ["", "ALiVE_hub_manage_" + _netId];
            ALiVE_hub_registry deleteAt _netId;
            ALiVE_hub_list = ALiVE_hub_list select { !isNull _x && {_x != _hub} };
            _hub = createVehicle [_class, _pos, [], 0, "CAN_COLLIDE"];
            // it keeps its name and its owner, and a Zeus's stays one
            _hub setVariable ["ALiVE_hub_name", _name];
            _hub setVariable ["ALiVE_hub_owner", _owner];
            _hub setVariable ["ALiVE_hub_zeus", _e param [11, 0]];
            _hub setVariable ["ALiVE_hub_paused", _e param [13, false], true];
            _hub setVariable ["ALiVE_hub_firstKey", _e param [14, ""]];
            if ((_e param [12, ""]) != "") then { _hub setVariable ["ALiVE_hub_built", _e select 12, true] };
            _hub setDir _dir;
            _hub setVectorUp _up;
            _hub setPosATL _pos;
            // a moment for players' machines to learn of the new object before its hold actions are sent
            if (canSuspend) then { sleep 1 };
            ["tag", [_hub, _logic, _side]] call ALIVE_fnc_hub;
            publicVariable "ALiVE_hub_list";
            ["ALiVE Logistics Hub: %1 at %2 could not be mended, so a new one stands in its place", _class, mapGridPosition _pos] call _debug;
        } else {
            _e set [1, true];
            _hub setVariable ["ALiVE_hub", [_side, true, (["settings", [_logic]] call ALIVE_fnc_hub) select 1, _logic], true];
            _hub setVariable ["ALiVE_hub_backAt", -1, true];
        };
        ["nodeAdd", [_hub]] call ALIVE_fnc_hub;
        // a built hub is saved up again (a Zeus's below, when taken)
        if ((_hub getVariable ["ALiVE_hub_zeus", 0]) == 3) then { ["permSave"] call ALIVE_fnc_hub };
        if (_side == _was) exitWith { ["notify", ["back", _side, _label]] call ALiVE_fnc_siteClock };
        ["notify", ["lost", _was, _label]] call ALiVE_fnc_siteClock;
        ["notify", ["taken", _side, _label]] call ALiVE_fnc_siteClock;
        ["ALiVE Logistics Hub - %1 at %2 was taken by %3 from %4", _class, mapGridPosition _pos, _side, _was] call ALiVE_fnc_dump;
        // a Zeus's hub is saved with its new side
        if ((_hub getVariable ["ALiVE_hub_zeus", 0]) in [1, 2]) then { ["permSave"] call ALIVE_fnc_hub };
    };
};

if (isNil "_result") then { nil } else { _result }
