/*
    Faction runtime, version 1. Shipped inside every faction mod exported from ALiVE; needs CBA only.
    Gives a soldier the loadout stored on his class (ALiVE_FS_loadout[]), on the machine he is local to.
    Called by CBA with [_unit, _mode]:
      "init"     InitPost, a frame after he is made. Once per machine. On the server, a man a player is about
                 to take over is left to "local" on that player's machine.
      "respawn"  Respawn, one frame later.
      "local"    he has just become local here (handed to a headless client, or taken over by a player).
    Left alone: a unit with ALiVE_OverrideLoadout set, and a unit whose gear no longer matches his class
    (the mission gave him something else) unless the class says ALiVE_FS_force = 1.
    ALiVE_FS_aceMedic (1 medic, 2 doctor) and ALiVE_FS_aceEngineer (2 advanced) are put on him first, as
    ACE's own variables, so they hold for a unit the mission dressed too.
    "local" always makes that comparison, force or not: the game sometimes puts a unit back to his class
    gear when he changes owner, and only a unit in exactly his class gear is dressed again.
    The third parameter names another config class to read the ALiVE_FS_ entries from (used by tests).
    Gear pools (ALiVE_FS_pools[], class ALiVE_FS_Pools_<tag>): one weighted random pick per pool goes into
    the loadout first; the code is a copy of ALiVE_fnc_fsPoolRoll in ALiVE's sys_orbatcreator, keep them alike.
    An empty pick ({} for a weapon, "" for the rest) is "Nothing": the slot is left empty.
    "local" gives him the picks he already has (ALiVE_FS_picks) instead of drawing again: only a man still in his
    class gear gets this far, so a new draw would take the item from some of them and never give one back.
    His class names a weapon class of the faction (ALiVE_FS_weapon) where the weapon has attachments, so that Eden
    shows them. In play he always has the real weapon: from the stored loadout, or swapped in when he keeps the
    mission's gear, so that a saved or dropped weapon never needs this faction (#1384).
    Author: Jman
*/
params [["_unit", objNull, [objNull]], ["_mode", "init", [""]], ["_cfg", configNull, [configNull]]];

if (is3DEN || {isNull _unit} || {!alive _unit} || {!local _unit}) exitWith {false};
if (isNull _cfg) then { _cfg = configOf _unit };
if (getNumber (_cfg >> "ALiVE_FS_owned") != 1) exitWith {false};

// ACE medical and engineer training from his class, whatever gear the mission gave him. ACE reads these levels
// from a variable on the unit only. A number already there (the mission's, or ACE's Eden attribute) is kept;
// ACE's own true/false for an engineer is not a level, so it gives way. Without ACE nothing reads them.
{
    _x params ["_entry", "_var"];
    private _n = getNumber (_cfg >> _entry);
    if (_n > 0 && {!((_unit getVariable [_var, false]) isEqualType 0)}) then { _unit setVariable [_var, _n, true] };
} forEach [["ALiVE_FS_aceMedic", "ace_medical_medicClass"], ["ALiVE_FS_aceEngineer", "ACE_IsEngineer"]];

// the real weapon for a class of the faction, with the attachments and magazines he has; nothing else is touched
private _realWeapons = {
    private _guns = (getUnitLoadout _unit) select [0, 3];
    private _set = [nil, nil, nil, nil, nil, nil, nil, nil, nil, nil];
    private _any = false;
    {
        if (count _x > 0) then {
            private _real = getText (configFile >> "CfgWeapons" >> (_x select 0) >> "ALiVE_FS_weapon");
            if !(_real isEqualTo "") then { _x set [0, _real]; _set set [_forEachIndex, _x]; _any = true };
        };
    } forEach _guns;
    if (_any) then { _unit setUnitLoadout _set };
};
if (_unit getVariable ["ALiVE_OverrideLoadout", false]) exitWith { call _realWeapons; false };
if (_mode == "init" && {_unit getVariable ["ALiVE_FS_done", false]}) exitWith {false};
// The server makes a joining player's unit (a slot without AI) and hands it to his machine a frame later. The uniform,
// vest and backpack put on him in between are lost on the way, so his own machine dresses him, by "local" (#1368).
// ALiVE does the same on its servers, also for older exports (#1349, main\XEH_preInit.sqf); this is for servers without it.
if (_mode == "init" && {isMultiplayer} && {isServer} && {isPlayer _unit} && {isDedicated || {!isNull player && {!(_unit isEqualTo player)}}}) exitWith {
    _unit setVariable ["ALiVE_FS_done", true];
    false
};

private _loadout = getArray (_cfg >> "ALiVE_FS_loadout");
if (count _loadout != 10) exitWith {false};

if (getNumber (_cfg >> "ALiVE_FS_noRandom") == 1) then { _unit setVariable ["BIS_enableRandomization", false] };

// is he still in the gear his class gives a new unit?
private _asClass = true;
if (_mode == "local" || {getNumber (_cfg >> "ALiVE_FS_force") != 1}) then {
    private _now = getUnitLoadout _unit;
    private _class = getUnitLoadout (typeOf _unit);
    // headgear and facewear are randomised by the game, and radio mods swap the map, radio and GPS:
    // none of those is the mission dressing the unit
    { _class set [_x, _now select _x] } forEach [6, 7, 9];
    // the rifle, launcher and pistol by their base weapon only: a weapon class with attachments built in
    // (LinkedItems), or a mod that changes the attachments or the loaded magazine, is still its class gear.
    // Compared with them, a Studio loadout was skipped, attachments and all (milfmadness, #orbatron).
    private _norm = { params ["_l"]; _l = +_l; { private _w = _l select _x; if (_w isEqualType [] && {count _w > 0}) then { _l set [_x, toLower ([_w select 0] call BIS_fnc_baseWeapon)] } } forEach [0, 1, 2]; _l };
    _now = [_now] call _norm;
    _class = [_class] call _norm;
    _asClass = _now isEqualTo _class;
    if (!_asClass) then {
        // said once per class on this machine, naming what differed, so a skipped loadout is never silent
        private _said = missionNamespace getVariable ["ALiVE_FS_skipSaid", []];
        if !((typeOf _unit) in _said) then {
            _said pushBack (typeOf _unit);
            missionNamespace setVariable ["ALiVE_FS_skipSaid", _said];
            private _slots = ["rifle", "launcher", "pistol", "uniform", "vest", "backpack", "headgear", "facewear", "binoculars", "items"];
            diag_log format ["ALiVE faction: %1 (%2) kept the gear the mission gave the unit, not its Studio loadout: its %3 differs from the class loadout. A class with ALiVE_FS_force = 1 is always dressed.",
                typeOf _unit, _mode, ((_slots select { private _i = _slots find _x; !((_now select _i) isEqualTo (_class select _i)) }) joinString ", ")];
        };
    };
};

// this machine only: another machine that takes him over looks at his gear, not at a flag
_unit setVariable ["ALiVE_FS_done", true];
if (!_asClass) exitWith { call _realWeapons; false };

// gear pools: one weighted random pick each (a copy of ALiVE_fnc_fsPoolRoll)
private _root = configFile >> ("ALiVE_FS_Pools_" + getText (_cfg >> "ALiVE_FS_tag"));
private _pools = (getArray (_cfg >> "ALiVE_FS_pools")) apply { [getNumber (_root >> _x >> "slot"), getArray (_root >> _x >> "items"), getArray (_root >> _x >> "weights")] };
if (count _pools > 0) then {
    _loadout = +_loadout;
    // clothing first, then the rifle, handgun and launcher, so the order the pools were ticked in makes no difference:
    // spare magazines never go into a vest that is about to be taken away
    private _ordered = [];
    { private _s = _x; _ordered append (_pools select { (_x param [0, -1]) isEqualTo _s }) } forEach [3, 4, 5, 0, 1, 2, 6, 7];
    private _picks = [];
    private _had = if (_mode == "local") then { _unit getVariable ["ALiVE_FS_picks", []] } else { [] };
    {
        _x params [["_slot", -1], ["_items", []], ["_weights", []]];
        private _n = -1;
        if (count _items > 0 && {count _items == count _weights}) then {
            _n = _had param [_forEachIndex, -1];
            if (_n < 0 || {_n >= count _items}) then {
                private _numbers = [];
                { _numbers pushBack _forEachIndex } forEach _items;
                _n = _numbers selectRandomWeighted _weights;
            };
            private _pick = _items select _n;
            private _at = [0, 2, 1, 3, 4, 5, 6, 7] param [_slot, -1];
            switch (true) do {
                case (_slot in [0, 1, 2] && {_pick isEqualType []} && {count _pick > 0}): {
                    private _old = _loadout select _at;
                    _loadout set [_at, +_pick];
                    private _oldMags = if (_old isEqualType [] && {count _old > 0}) then { ([_old select 0] call BIS_fnc_compatibleMagazines) apply { toLower _x } } else { [] };
                    private _newMags = ([_pick select 0] call BIS_fnc_compatibleMagazines) apply { toLower _x };
                    private _mag = (_pick param [4, []]) param [0, ""];
                    if (_mag isEqualTo "") then { _mag = ([_pick select 0] call BIS_fnc_compatibleMagazines) param [0, ""] };
                    if !(_mag isEqualTo "") then {
                        private _ammo = getNumber (configFile >> "CfgMagazines" >> _mag >> "count");
                        private _swapped = 0;
                        {
                            private _box = _loadout select _x;
                            if (_box isEqualType [] && {count _box > 1}) then {
                                {
                                    private _what = _x select 0;
                                    if (_what isEqualType "" && {(toLower _what) in _oldMags} && {!((toLower _what) in _newMags)}) then {
                                        (_box select 1) set [_forEachIndex, [_mag, _x param [1, 1], _ammo]];
                                        _swapped = _swapped + 1;
                                    };
                                } forEach (_box select 1);
                            };
                        } forEach [3, 4, 5];
                        if (_swapped == 0 && {_oldMags isEqualTo []}) then {
                            private _box = [4, 3, 5] findIf { private _b = _loadout select _x; _b isEqualType [] && {count _b > 1} };
                            if (_box >= 0) then { ((_loadout select ([4, 3, 5] select _box)) select 1) pushBack [_mag, 2, _ammo] };
                        };
                    };
                };
                // "Nothing": the slot is left empty, and the spare magazines of the weapon go too, unless a weapon he keeps takes them
                case (_slot in [1, 2] && {_pick isEqualTo []}): {
                    private _old = _loadout select _at;
                    _loadout set [_at, []];
                    if (_old isEqualType [] && {count _old > 0}) then {
                        private _gone = ([_old select 0] call BIS_fnc_compatibleMagazines) apply { toLower _x };
                        {
                            if (_x isEqualType [] && {count _x > 0}) then { _gone = _gone - (([_x select 0] call BIS_fnc_compatibleMagazines) apply { toLower _x }) };
                        } forEach (_loadout select [0, 3]);
                        {
                            private _box = _loadout select _x;
                            if (_box isEqualType [] && {count _box > 1}) then {
                                _box set [1, (_box select 1) select { !((_x select 0) isEqualType "") || {!((toLower (_x select 0)) in _gone)} }];
                            };
                        } forEach [3, 4, 5];
                    };
                };
                // "Nothing" for a vest or backpack: what was in it goes too
                case (_slot in [4, 5] && {_pick isEqualTo ""}): { _loadout set [_at, []] };
                case (_slot in [3, 4, 5] && {_pick isEqualType ""} && {!(_pick isEqualTo "")}): {
                    private _old = _loadout select _at;
                    _loadout set [_at, [_pick, if (_old isEqualType [] && {count _old > 1}) then { +(_old select 1) } else { [] }]];
                };
                case (_slot in [6, 7] && {_pick isEqualType ""}): { _loadout set [_at, _pick] };
                default {};
            };
        };
        _picks pushBack _n;
    } forEach _ordered;
    // on every machine, for the one that takes him over
    if !(_picks isEqualTo _had) then { _unit setVariable ["ALiVE_FS_picks", _picks, true] };
};

_unit setUnitLoadout _loadout;

private _insignia = getText (_cfg >> "ALiVE_FS_insignia");
if (_insignia != "") then { [_unit, _insignia] call BIS_fnc_setUnitInsignia };

private _face = getText (_cfg >> "ALiVE_FS_face");
private _speaker = getText (_cfg >> "ALiVE_FS_speaker");
if (_face != "" || {_speaker != ""}) then { [_unit, _face, _speaker] call BIS_fnc_setIdentity };

true
