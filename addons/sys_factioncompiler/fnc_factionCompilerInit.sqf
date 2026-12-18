#include "\x\alive\addons\sys_factioncompiler\script_component.hpp"
SCRIPT(factionCompilerInit);

params [
    ["_logic", objNull, [objNull]],
    ["_syncedObjects", [], [[]]]
];

// Module callbacks do not consistently provide non-unit sync peers in the second
// argument, so resolve the live sync graph from the module itself.
_syncedObjects = synchronizedObjects _logic;

if (!isServer) exitWith {true};
if (isNull _logic) exitWith {false};

private _moduleID = [_logic, true] call ALIVE_fnc_dumpModuleInit;

private _parseBool = {
    params [["_value", false]];

    if (_value isEqualType true) exitWith {_value};
    if (_value isEqualType "") exitWith {(toLower _value) isEqualTo "true"};

    false
};

call ALiVE_fnc_staticDataHandler;

if (isNil "ALIVE_compiledFactions") then {
    ALIVE_compiledFactions = [] call ALIVE_fnc_hashCreate;
};

private _debug = [(_logic getVariable ["debug", false])] call _parseBool;
private _deleteTemplates = [(_logic getVariable ["deleteTemplates", true])] call _parseBool;
private _overrideMode = _logic getVariable ["overrideMode", "NewFaction"];
// "Auto": a class that dresses itself at random (3CB Factions, Project OPFOR) keeps its own clothes where the
// template's are ones it could have rolled itself; "Template": every unit gets the template's kit, as before (#1251)
private _unitGear = _logic getVariable ["unitGear", "Auto"];
if !(_overrideMode isEqualType "") then { _overrideMode = "NewFaction" };
if !(_overrideMode in ["NewFaction", "OverrideCategories"]) then { _overrideMode = "NewFaction" };
private _isOverride = _overrideMode isEqualTo "OverrideCategories";
private _requestedFactionId = _logic getVariable ["factionId", "ALIVE_CUSTOM_FACTION"];
if !(_requestedFactionId isEqualType "") then {
    _requestedFactionId = str _requestedFactionId;
};
private _factionId = _requestedFactionId;
private _normalizedFactionId = [];
private _lastWasUnderscore = false;
private _hasIdentifierChar = false;
{
    private _charCode = _x;
    private _isAlphaNumeric = (_charCode >= 48 && _charCode <= 57) || {(_charCode >= 65 && _charCode <= 90) || (_charCode >= 97 && _charCode <= 122)};

    if (_isAlphaNumeric) then {
        _normalizedFactionId pushBack _charCode;
        _lastWasUnderscore = false;
        _hasIdentifierChar = true;
    } else {
        if !(_lastWasUnderscore) then {
            _normalizedFactionId pushBack 95;
            _lastWasUnderscore = true;
        };
    };
} forEach (toArray _factionId);

_factionId = toString _normalizedFactionId;
if (!_hasIdentifierChar || {_factionId isEqualTo ""}) then {
    _factionId = "ALIVE_CUSTOM_FACTION";
};
// Say so when the typed id changed, as anything that names the faction by the typed id won't find it.
if !(_factionId isEqualTo _requestedFactionId) then {
    if (_hasIdentifierChar) then {
        ["Faction compiler: Faction ID ""%1"" is used as %2 (letters, digits and underscores only), so refer to it by that name", _requestedFactionId, _factionId] call ALIVE_fnc_dump;
    } else {
        ["Faction compiler: Faction ID ""%1"" has no letters or digits, so it is used as %2; refer to it by that name", _requestedFactionId, _factionId] call ALIVE_fnc_dump;
    };
};

private _displayName = _logic getVariable ["displayName", _factionId];
if !(_displayName isEqualType "") then {
    _displayName = str _displayName;
};
if (_displayName isEqualTo "") then {
    _displayName = _factionId;
};

// Read from "faction" key (set by attribute expression) with
// "proxyFaction" as a legacy fallback for missions saved against
// the earlier internal-key name.
private _proxyFaction = _logic getVariable ["faction", _logic getVariable ["proxyFaction", "OPF_F"]];
if !(_proxyFaction isEqualType "") then {
    _proxyFaction = str _proxyFaction;
};
if (_proxyFaction isEqualTo "") then {
    _proxyFaction = "OPF_F";
};

private _moduleSourceId = netId _logic;
if (_moduleSourceId isEqualTo "") then {
    _moduleSourceId = str _logic;
};

private _ownsExistingId = (_logic getVariable ["compiledFactionId", ""]) isEqualTo _factionId;
private _collisionReason = "";
private _collisionOwner = "";
private _collisionSourceId = "";

if (_factionId in (ALIVE_compiledFactions select 1)) then {
    private _existingFactionData = [ALIVE_compiledFactions, _factionId] call ALIVE_fnc_hashGet;
    private _existingSourceModule = [_existingFactionData, "sourceModule", objNull] call ALIVE_fnc_hashGet;
    private _existingSourceModuleId = [_existingFactionData, "sourceModuleId", ""] call ALIVE_fnc_hashGet;

    if ((isNull _existingSourceModule && {!_ownsExistingId && {_existingSourceModuleId != _moduleSourceId}}) || {!isNull _existingSourceModule && {!(_existingSourceModule isEqualTo _logic)}}) then {
        _collisionReason = "compiled faction";
        _collisionOwner = [_existingFactionData, "displayName", _factionId] call ALIVE_fnc_hashGet;
        _collisionSourceId = _existingSourceModuleId;
    };
};

if (_collisionReason isEqualTo "" && {!isNil "ALIVE_factionCustomMappings"} && {_factionId in (ALIVE_factionCustomMappings select 1)}) then {
    private _existingMapping = [ALIVE_factionCustomMappings, _factionId] call ALIVE_fnc_hashGet;
    private _mappingIsCompiled = [_existingMapping, "CompiledFaction", false] call ALIVE_fnc_hashGet;
    private _existingSourceModule = [_existingMapping, "SourceModule", objNull] call ALIVE_fnc_hashGet;
    private _existingSourceModuleId = [_existingMapping, "SourceModuleId", ""] call ALIVE_fnc_hashGet;
    private _mappingOwnedByCurrentModule = _mappingIsCompiled && {(!isNull _existingSourceModule && {_existingSourceModule isEqualTo _logic}) || {(isNull _existingSourceModule) && {_ownsExistingId || {_existingSourceModuleId isEqualTo _moduleSourceId}}}};

    if (!_mappingOwnedByCurrentModule) then {
        // OverrideCategories mode is the explicit "stack on top of an
        // existing curated/inferred faction" path - allow it through.
        // Still reject if a DIFFERENT compiler already overrode the
        // same id (ambiguous ownership).
        private _allowOverride = _isOverride && {!_mappingIsCompiled};
        if (!_allowOverride) then {
            _collisionReason = if (_mappingIsCompiled) then {"compiled faction mapping"} else {"custom faction mapping"};
            _collisionOwner = [_existingMapping, "DisplayName", [_existingMapping, "FactionName", _factionId] call ALIVE_fnc_hashGet] call ALIVE_fnc_hashGet;
            _collisionSourceId = _existingSourceModuleId;
        };
    };
};

// New faction mode needs an id of its own. Given one the game already has, such as BLU_F, its
// mapping took that faction over for everything that asks for its groups afterwards. Override
// categories is the mode for changing a faction that exists.
if (_collisionReason isEqualTo "" && {!_isOverride}) then {
    private _factionClass = configFile >> "CfgFactionClasses" >> _factionId;
    if !(isClass _factionClass) then { _factionClass = missionConfigFile >> "CfgFactionClasses" >> _factionId };
    if (isClass _factionClass) then {
        _collisionReason = "faction";
        _collisionOwner = getText (_factionClass >> "displayName");
        if (_collisionOwner isEqualTo "") then { _collisionOwner = configName _factionClass };
    };
};

// What a synced object gives as a template: a soldier as he is, or for a vehicle, its crew. A vehicle placed with its
// crew in it can be synced itself instead of one of the crew: its commander's group is taken, vehicle and all. A
// drone's crew is the game's hidden UAV AI in a group of its own, so there's no one to sync in Eden: the drone itself
// is synced, and a drone placed empty is crewed here. Any other empty vehicle has nobody to take and is left out.
private _fnc_templateMan = {
    params ["_o"];
    if (_o isKindOf "CAManBase") exitWith { [objNull, _o] select (side _o != sideLogic) };
    if (_o isKindOf "Logic" || {!(_o isKindOf "AllVehicles")}) exitWith { objNull };
    if (unitIsUAV _o && {(crew _o) isEqualTo []}) then { createVehicleCrew _o };
    private _crew = (crew _o) select { alive _x };
    if (_crew isEqualTo []) exitWith {
        ["Faction compiler [%1] left out %2: it has no crew. Place it with its crew in it, or sync one of its crew instead", _factionId, typeOf _o] call ALIVE_fnc_dump;
        objNull
    };
    private _commander = effectiveCommander _o;
    [_crew select 0, _commander] select (_commander in _crew)
};

if !(_collisionReason isEqualTo "") exitWith {
    private _collisionSourceText = if (_collisionSourceId isEqualTo "") then {""} else {format [" (module %1)", _collisionSourceId]};
    _logic setVariable ["factionId", _requestedFactionId, true];
    _logic setVariable ["compiledFactionId", "", true];
    _logic setVariable ["compiledProxyFaction", "", true];
    _logic setVariable ["compiledFactionSide", "", true];
    _logic setVariable ["compiledFactionDisplayName", _displayName, true];
    _logic setVariable ["compiledFactionGroupCount", 0, true];
    _logic setVariable ["compiledFactionError", if (_collisionReason isEqualTo "faction") then {
        format ["Faction id %1 is the game's own faction %2: use a new id, or Override categories to change that faction", _factionId, _collisionOwner]
    } else {
        format ["Duplicate compiled faction id %1", _factionId]
    }, true];
    ["Warning Faction compiler [%1] rejected normalized id %2 (requested %3) because it collides with existing %4 %5%6; modules synced to it use their own faction instead", _displayName, _factionId, _requestedFactionId, _collisionReason, _collisionOwner, _collisionSourceText] call ALIVE_fnc_dumpR;
    // The template units go as they would after a compile: the groups on the side of the first
    // one. Left behind they'd be live units in the mission.
    if (_deleteTemplates) then {
        private _templateSide = sideUnknown;
        {
            if ((typeOf _x) isEqualTo "ALiVE_sys_factioncompiler_category") then {
                {
                    private _man = [_x] call _fnc_templateMan;
                    if (!isNull _man) then {
                        private _group = group _man;
                        if (_templateSide isEqualTo sideUnknown) then { _templateSide = side _group };
                        if ((side _group) isEqualTo _templateSide) then {
                            private _vehicles = [];
                            {
                                if !((vehicle _x) isEqualTo _x) then { _vehicles pushBackUnique (vehicle _x) };
                                deleteVehicle _x;
                            } forEach (units _group);
                            { deleteVehicle _x } forEach _vehicles;
                            _group call ALiVE_fnc_DeleteGroupRemote;
                        };
                    };
                } forEach (synchronizedObjects _x);
            };
        } forEach _syncedObjects;
    };
    [_logic, false, _moduleID] call ALIVE_fnc_dumpModuleInit;
    false
};
private _groupsByCategory = [] call ALIVE_fnc_hashCreate;
private _compiledGroups = [] call ALIVE_fnc_hashCreate;
private _unitClasses = [];
private _vehicleClasses = [];
private _templateGroups = [];
private _leftOutGroups = [];
private _templateVehicles = [];
private _sideText = "";
private _groupIndex = 0;
private _standardCategories = ["Infantry", "SpecOps", "Motorized", "Motorized_MTP", "Mechanized", "Mechanized_MTP", "Armored", "Air", "Naval", "Support", "Artillery"];
{
    [_groupsByCategory, _x, []] call ALIVE_fnc_hashSet;
} forEach _standardCategories;

{
    if ((typeOf _x) isEqualTo "ALiVE_sys_factioncompiler_category") then {
        private _categoryModule = _x;
        private _category = _categoryModule getVariable ["category", "Infantry"];
        if (_category isEqualTo "") then {
            _category = "Infantry";
        };

        private _categoryGroups = [_groupsByCategory, _category, []] call ALIVE_fnc_hashGet;

        {
            private _unit = [_x] call _fnc_templateMan;
            if (!isNull _unit) then {
                private _group = group _unit;
                if !(isNull _group) then {
                    if !(_group in _templateGroups) then {
                        private _leader = leader _group;
                        if !(isNull _leader) then {
                            private _groupSideNumber = [side _group] call ALIVE_fnc_sideObjectToNumber;
                            private _groupSideText = [_groupSideNumber] call ALIVE_fnc_sideNumberToText;

                            if (_sideText isEqualTo "") then {
                                _sideText = _groupSideText;
                            };

                            if (_sideText isEqualTo _groupSideText) then {
                                private _leaderPos = getPosATL _leader;
                                private _leaderDir = getDir _leader;
                                private _unitEntries = [];
                                private _groupVehicles = [];
                                private _vehicleEntries = [];

                                {
                                    private _member = _x;
                                    private _memberPos = getPosATL _member;
                                    private _unitData = [] call ALIVE_fnc_hashCreate;
                                    private _memberClass = typeOf _member;

                                    [_unitData, "class", _memberClass] call ALIVE_fnc_hashSet;
                                    [_unitData, "rank", rank _member] call ALIVE_fnc_hashSet;
                                    [_unitData, "damage", damage _member] call ALIVE_fnc_hashSet;
                                    [_unitData, "loadout", getUnitLoadout _member] call ALIVE_fnc_hashSet;
                                    [_unitData, "offsetDistance", _leader distance2D _member] call ALIVE_fnc_hashSet;
                                    [_unitData, "offsetBearing", (_leader getDir _member) - _leaderDir] call ALIVE_fnc_hashSet;
                                    [_unitData, "offsetHeight", (_memberPos select 2) - (_leaderPos select 2)] call ALIVE_fnc_hashSet;

                                    _unitEntries pushBack _unitData;
                                    _unitClasses pushBackUnique _memberClass;

                                    private _vehicle = vehicle _member;
                                    if !(_vehicle isEqualTo _member) then {
                                        _groupVehicles pushBackUnique _vehicle;
                                        _templateVehicles pushBackUnique _vehicle;
                                    };
                                } forEach (units _group);

                                {
                                    private _vehicle = _x;
                                    private _vehiclePos = getPosATL _vehicle;
                                    private _vehicleClass = typeOf _vehicle;
                                    private _vehicleData = [] call ALIVE_fnc_hashCreate;

                                    [_vehicleData, "class", _vehicleClass] call ALIVE_fnc_hashSet;
                                    [_vehicleData, "directionOffset", (getDir _vehicle) - _leaderDir] call ALIVE_fnc_hashSet;
                                    [_vehicleData, "damage", _vehicle call ALIVE_fnc_vehicleGetDamage] call ALIVE_fnc_hashSet;
                                    [_vehicleData, "fuel", fuel _vehicle] call ALIVE_fnc_hashSet;
                                    [_vehicleData, "ammo", _vehicle call ALIVE_fnc_vehicleGetAmmo] call ALIVE_fnc_hashSet;
                                    [_vehicleData, "engineOn", isEngineOn _vehicle] call ALIVE_fnc_hashSet;
                                    [_vehicleData, "canFire", canFire _vehicle] call ALIVE_fnc_hashSet;
                                    [_vehicleData, "canMove", canMove _vehicle] call ALIVE_fnc_hashSet;
                                    [_vehicleData, "needReload", needReload _vehicle] call ALIVE_fnc_hashSet;
                                    [_vehicleData, "offsetDistance", _leader distance2D _vehicle] call ALIVE_fnc_hashSet;
                                    [_vehicleData, "offsetBearing", (_leader getDir _vehicle) - _leaderDir] call ALIVE_fnc_hashSet;
                                    [_vehicleData, "offsetHeight", (_vehiclePos select 2) - (_leaderPos select 2)] call ALIVE_fnc_hashSet;
                                    [_vehicleData, "assignment", [_vehicle, _group] call ALIVE_fnc_vehicleAssignmentToProfileVehicleAssignment] call ALIVE_fnc_hashSet;

                                    _vehicleEntries pushBack _vehicleData;
                                    _vehicleClasses pushBackUnique _vehicleClass;
                                } forEach _groupVehicles;

                                _groupIndex = _groupIndex + 1;
                                private _groupId = format ["%1_GROUP_%2", _factionId, _groupIndex];
                                private _groupName = groupId _group;
                                if (_groupName isEqualTo "") then {
                                    _groupName = format ["%1 %2", _category, _groupIndex];
                                };

                                private _groupData = [] call ALIVE_fnc_hashCreate;
                                [_groupData, "groupId", _groupId] call ALIVE_fnc_hashSet;
                                [_groupData, "name", _groupName] call ALIVE_fnc_hashSet;
                                [_groupData, "category", _category] call ALIVE_fnc_hashSet;
                                [_groupData, "side", _groupSideText] call ALIVE_fnc_hashSet;
                                [_groupData, "units", _unitEntries] call ALIVE_fnc_hashSet;
                                [_groupData, "vehicles", _vehicleEntries] call ALIVE_fnc_hashSet;

                                [ _compiledGroups, _groupId, _groupData ] call ALIVE_fnc_hashSet;
                                _categoryGroups pushBack _groupId;
                                _templateGroups pushBack _group;

                                if (_debug) then {
                                    ["Faction compiler [%1] captured group %2 in %3", _factionId, _groupId, _category] call ALIVE_fnc_dump;
                                };
                            } else {
                                // Said every time, not only with Debug on: a group left out without a
                                // word showed up only as part of the faction never appearing. Once per
                                // group, as every synced member of it comes through here.
                                if !(_group in _leftOutGroups) then {
                                    _leftOutGroups pushBack _group;
                                    ["Faction compiler [%1] left out group %2: it is %3, and the faction is %4, the side of the first group it took",
                                        _factionId, groupId _group, _groupSideText, _sideText] call ALIVE_fnc_dump;
                                };
                            };
                        };
                    };
                };
            };
        } forEach (synchronizedObjects _categoryModule);

        [ _groupsByCategory, _category, _categoryGroups ] call ALIVE_fnc_hashSet;
    };
} forEach _syncedObjects;

if (_groupIndex == 0) exitWith {
    _logic setVariable ["factionId", _requestedFactionId, true];
    _logic setVariable ["compiledFactionId", "", true];
    _logic setVariable ["compiledProxyFaction", "", true];
    _logic setVariable ["compiledFactionSide", "", true];
    _logic setVariable ["compiledFactionDisplayName", _displayName, true];
    _logic setVariable ["compiledFactionGroupCount", 0, true];
    _logic setVariable ["compiledFactionError", "No template groups captured", true];
    if (_debug) then {
        ["Faction compiler [%1] found no template groups", _factionId] call ALIVE_fnc_dump;
    };
    [_logic, false, _moduleID] call ALIVE_fnc_dumpModuleInit;
    false
};

private _typeMappings = [] call ALIVE_fnc_hashCreate;
{
    [_typeMappings, _x, _x] call ALIVE_fnc_hashSet;
} forEach _standardCategories;

// Decide whether to write a fresh mapping (NewFaction mode, or
// OverrideCategories with no existing mapping to merge into) or
// merge into an existing curated/inferred mapping. In merge mode
// we mutate the existing mapping in place so categories not
// touched by this compiler keep their original group lists from
// the curated config.
private _existingMapping = if (_isOverride && {!isNil "ALIVE_factionCustomMappings"} && {_factionId in (ALIVE_factionCustomMappings select 1)}) then {
    [ALIVE_factionCustomMappings, _factionId] call ALIVE_fnc_hashGet
} else {
    nil
};

private _mapping = if (!isNil "_existingMapping") then {
    // Merge: replace only the categories that have compiled groups,
    // keep everything else (Inferred flag, GroupFactionTypes, other
    // categories' group lists, etc.). Set CompiledFaction so the
    // dispatch in fnc_createProfilesFromGroupConfig routes through
    // the compiler; non-compiled categories' group classes still
    // resolve through the standard config path on fallback.
    private _existingGroups = [_existingMapping, "Groups", [] call ALIVE_fnc_hashCreate] call ALIVE_fnc_hashGet;

    // The second half of this, and the reason a captured category used to be ignored.
    //
    // A faction may send a category somewhere else on the way to a lookup. This one asks for
    // its armour under vn_b_group_armor_army and its special forces under vn_b_group_men_sog,
    // so that categories it lists no groups for fall through to the faction's own. Others hand
    // over a list of group names outright instead of a single name. Either way it is consulted
    // BEFORE the lists written below, so a list stored under Armored was then asked for under
    // vn_b_group_armor_army, never found, and the faction's own groups answered instead. Every
    // category captured here looked as though it had been ignored, which is what was reported:
    // the module said it had taken five groups and the mission filled up with the stock ones.
    //
    // So a captured category is made to point at itself. A category that was NOT captured keeps
    // whatever it had, because that is still how it reaches the faction's own groups. Both the
    // single name and the list have to be stood aside for a captured category, since neither
    // will match the name its list was stored under.
    //
    // Both writes are driven off the SAME test in the SAME pass on purpose. Written apart they
    // could drift, and a category left with a name of its own but no list to find would resolve
    // to the bare word Armored as though it were a group, and place nobody at all, without a
    // word said. That is worse than the fault being fixed here.
    private _existingTypes = [_existingMapping, "GroupFactionTypes", [] call ALIVE_fnc_hashCreate] call ALIVE_fnc_hashGet;

    {
        private _category = _x;
        private _categoryGroups = [_groupsByCategory, _category, []] call ALIVE_fnc_hashGet;
        if (count _categoryGroups > 0) then {
            [_existingGroups, _category, _categoryGroups] call ALIVE_fnc_hashSet;
            [_existingTypes, _category, _category] call ALIVE_fnc_hashSet;
        };
    } forEach _standardCategories;

    [_existingMapping, "Groups", _existingGroups] call ALIVE_fnc_hashSet;
    // Written back deliberately. Asking for a key that is not there hands back a copy of the
    // default rather than something attached to the mapping, so without this the work above
    // would be lost on a faction that had nothing of its own to say about categories.
    [_existingMapping, "GroupFactionTypes", _existingTypes] call ALIVE_fnc_hashSet;

    [_existingMapping, "CompiledFaction", true] call ALIVE_fnc_hashSet;
    [_existingMapping, "DisplayName", _displayName] call ALIVE_fnc_hashSet;
    [_existingMapping, "SourceModule", _logic] call ALIVE_fnc_hashSet;
    [_existingMapping, "SourceModuleId", _moduleSourceId] call ALIVE_fnc_hashSet;
    _existingMapping
} else {
    // Overriding a faction that has no mapping of its own lands here rather than in
    // the merge branch above, and the two lines below used to make that unusable.
    //
    // The redirect: Override mode ignores the Proxy Faction setting, so pointing the
    // redirect at the proxy sent every lookup for a category we did NOT capture off to
    // a different faction's groups. It points at the faction being overridden instead,
    // so its untouched categories still resolve against its own config.
    //
    // The category list: every standard category is seeded empty further up, and a
    // category that is PRESENT but EMPTY is worse than one that is absent. The group
    // lookup treats it as authoritative, hands back a sentinel and never falls through
    // to the faction's real groups, so overriding Air alone silently emptied Infantry,
    // Armored and the rest. The merge branch already guards against this; this one did
    // not, and that is the whole of the reported fault.
    //
    // Both are confined to Override mode so New Faction keeps behaving exactly as it did.
    private _redirectFaction = if (_isOverride) then {_factionId} else {_proxyFaction};

    private _mappingGroups = _groupsByCategory;
    if (_isOverride) then {
        _mappingGroups = [] call ALIVE_fnc_hashCreate;
        {
            private _categoryGroups = [_groupsByCategory, _x, []] call ALIVE_fnc_hashGet;
            if (count _categoryGroups > 0) then {
                [_mappingGroups, _x, _categoryGroups] call ALIVE_fnc_hashSet;
            };
        } forEach _standardCategories;
    };

    private _newMapping = [] call ALIVE_fnc_hashCreate;
    [_newMapping, "Side", _sideText] call ALIVE_fnc_hashSet;
    [_newMapping, "GroupSideName", _sideText] call ALIVE_fnc_hashSet;
    [_newMapping, "FactionName", _factionId] call ALIVE_fnc_hashSet;
    [_newMapping, "ConfigFactionName", _redirectFaction] call ALIVE_fnc_hashSet;
    [_newMapping, "GroupFactionName", _redirectFaction] call ALIVE_fnc_hashSet;
    [_newMapping, "GroupFactionTypes", _typeMappings] call ALIVE_fnc_hashSet;
    [_newMapping, "Groups", _mappingGroups] call ALIVE_fnc_hashSet;
    [_newMapping, "CompiledFaction", true] call ALIVE_fnc_hashSet;
    [_newMapping, "DisplayName", _displayName] call ALIVE_fnc_hashSet;
    [_newMapping, "SourceModule", _logic] call ALIVE_fnc_hashSet;
    [_newMapping, "SourceModuleId", _moduleSourceId] call ALIVE_fnc_hashSet;
    _newMapping
};

private _factionData = [] call ALIVE_fnc_hashCreate;
[_factionData, "factionId", _factionId] call ALIVE_fnc_hashSet;
[_factionData, "displayName", _displayName] call ALIVE_fnc_hashSet;
[_factionData, "proxyFaction", _proxyFaction] call ALIVE_fnc_hashSet;
[_factionData, "side", _sideText] call ALIVE_fnc_hashSet;
[_factionData, "groupsByCategory", _groupsByCategory] call ALIVE_fnc_hashSet;
[_factionData, "compiledGroups", _compiledGroups] call ALIVE_fnc_hashSet;
[_factionData, "unitClasses", _unitClasses] call ALIVE_fnc_hashSet;
[_factionData, "vehicleClasses", _vehicleClasses] call ALIVE_fnc_hashSet;
[_factionData, "sourceModule", _logic] call ALIVE_fnc_hashSet;
[_factionData, "sourceModuleId", _moduleSourceId] call ALIVE_fnc_hashSet;
[_factionData, "unitGear", _unitGear] call ALIVE_fnc_hashSet;
[ALIVE_compiledFactions, _factionId, _factionData] call ALIVE_fnc_hashSet;
// Only write to ALIVE_factionCustomMappings when we built a fresh
// mapping. In merge mode the existing entry was mutated in place.
if (isNil "_existingMapping") then {
    [ALIVE_factionCustomMappings, _factionId, _mapping] call ALIVE_fnc_hashSet;
};

_logic setVariable ["factionId", _factionId, true];
_logic setVariable ["compiledFactionId", _factionId, true];
_logic setVariable ["compiledProxyFaction", _proxyFaction, true];
_logic setVariable ["compiledFactionSide", _sideText, true];
_logic setVariable ["compiledFactionDisplayName", _displayName, true];
_logic setVariable ["compiledFactionGroupCount", _groupIndex, true];
_logic setVariable ["compiledFactionError", "", true];

// A new faction borrows whatever its template groups don't cover from its Proxy Faction, which starts as vanilla CSAT.
// Left there, CSAT vehicles and supply boxes can turn up with nothing in the RPT to say where they came from (F574)
if (!_isOverride && {_proxyFaction isEqualTo "OPF_F"}) then {
    [format ["Faction Compiler (%1)", _displayName], _proxyFaction, "its Proxy Faction setting was not changed"] call ALiVE_fnc_reportDefaultFaction;
};

if (_deleteTemplates) then {
    {
        if !(isNull _x) then {
            {
                if !(isNull _x) then {
                    deleteVehicle _x;
                };
            } forEach (units _x);

            _x call ALiVE_fnc_DeleteGroupRemote;
        };
    } forEach _templateGroups;

    {
        if !(isNull _x) then {
            deleteVehicle _x;
        };
    } forEach _templateVehicles;
};

if (_debug) then {
    // Report the mode that was actually chosen. This used to be worked out from
    // whether a mapping already existed, so overriding a faction that had none
    // reported itself as building a new faction, which is exactly the opposite of
    // what it was doing and sent a diagnosis down the wrong path.
    private _modeLabel = if (_isOverride) then {
        if (!isNil "_existingMapping") then {
            "override-categories (merged into existing mapping)"
        } else {
            format ["override-categories (first mapping for %1)", _factionId]
        };
    } else {
        format ["new-faction (proxy %1)", _proxyFaction]
    };
    ["Faction compiler [%1] registered %2 groups for side %3 - mode: %4", _factionId, _groupIndex, _sideText, _modeLabel] call ALIVE_fnc_dump;
};

// Always say which categories Override mode leaves alone. Those keep the faction's
// own groups with their own kit, which is easy to mistake for the compiled loadout
// not being applied.
if (_isOverride) then {
    private _replaced = _standardCategories select {count ([_groupsByCategory, _x, []] call ALIVE_fnc_hashGet) > 0};
    private _kept = _standardCategories - _replaced;
    if (count _kept > 0) then {
        ["Faction compiler [%1] override: replaced %2; these keep %1's own groups and loadouts: %3", _factionId, _replaced joinString ", ", _kept joinString ", "] call ALIVE_fnc_dump;
    };
};

[_logic, false, _moduleID] call ALIVE_fnc_dumpModuleInit;
true

