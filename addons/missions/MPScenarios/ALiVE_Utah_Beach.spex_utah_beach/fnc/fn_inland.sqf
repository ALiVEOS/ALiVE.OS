/*
    utah_fnc_inland (server)

    German content inland of the beach (build step 4: plan items 21, 25, 31):
      - 3 radio posts (WN5's command post, La Madeleine, the HQ at Sainte-Marie-du-Mont): a radioman and 2 riflemen
        each. UTAH_radioLive counts the posts whose radioman lives; the German counter-attacks size themselves by it
        (utah_fnc_tasks). Optional task "Cut German communications"
      - snipers along the roads inland, 2 per leg, in a bush or tree line beside the road
      - Panzerschreck teams of 2 at the inland ends of the exits and on the approach to Pouppeville
    Snipers and Panzerschreck teams exist only while US soldiers are near: made when one is within 700 m, removed
    (if alive) once none is within 1000 m. All of them are static and outside the profile system.

    Spots are chosen when the mission starts, from the map: a bush or tree 15-60 m from points along each leg.

    Author: Jman
*/
if (!isServer) exitWith {};

private _ger = [east, west, independent] select ((getNumber (configFile >> "CfgFactionClasses" >> "SPE_WEHRMACHT" >> "side")) min 2);
private _sea = 64;
waitUntil { sleep 1; !isNil "UTAH_exitPos" };
private _placeOf = {
    params ["_name", "_else"];
    private _l = (nearestLocations [_else, ["NameVillage", "NameCity", "NameLocal", "NameCityCapital"], 2500]) select { (toLower text _x) find (toLower _name) > -1 };
    if (_l isEqualTo []) then { _else } else { locationPosition (_l select 0) }
};
private _exit2 = UTAH_exitPos select 0;
private _exit3 = UTAH_exitPos select 1;
private _pouppeville = ["Pouppeville", [5650, 750, 0]] call _placeOf;
private _stMarie = ["Marie", [4450, 450, 0]] call _placeOf;
private _stMartin = ["Martin", [3950, 3050, 0]] call _placeOf;
private _madeleine = ["Madeleine", _exit2 getPos [350, _sea + 180]] call _placeOf;

private _cls = { params ["_c", "_else"]; if (isClass (configFile >> "CfgVehicles" >> _c)) then { _c } else { _else } };
private _rifleman = ["SPE_GER_rifleman", "SPE_GER_radioman"] call _cls;
private _radioman = ["SPE_GER_radioman", _rifleman] call _cls;
private _sniper = ["SPE_GER_scout_sniper", _rifleman] call _cls;
// the Panzerschreck man: an SPE German whose weapons include the RPzB
private _at = ("(configName _x) find 'SPE_GER_' == 0 && {getNumber (_x >> 'scope') == 2} && {((getArray (_x >> 'weapons')) findIf { private _w = toLower _x; (_w find 'rpzb') > -1 || {(_w find 'panzerschreck') > -1} }) > -1}" configClasses (configFile >> "CfgVehicles")) apply { configName _x };
_at = if (_at isEqualTo []) then { _rifleman } else { _at select 0 };

private _tune = {
    params ["_u", "_aim"];
    _u setVariable ["ALiVE_ignore_HC", true, true];
    _u setVariable ["ALIVE_profileIgnore", true, true];
    _u disableAI "PATH";
    _u setSkill ["aimingAccuracy", _aim];
    _u setSkill ["aimingSpeed", 0.5];
    _u setSkill ["spotDistance", 0.9];
    _u setSkill ["spotTime", 0.9];
    _u setSkill ["courage", 1];
    _u allowFleeing 0;
};
private _newGroup = {
    private _g = createGroup [_this, true];
    _g setVariable ["ALIVE_profileIgnore", true, true];
    _g
};

// ---- the radio posts
UTAH_radioPosts = [];
{
    _x params ["_name", "_pos"];
    private _p = _pos findEmptyPosition [0, 40, "Land_WoodenBox_F"];
    if (_p isEqualTo []) then { _p = _pos };
    private _g = _ger call _newGroup;
    private _op = _g createUnit [_radioman, _p, [], 0, "CAN_COLLIDE"];
    [_op, 0.3] call _tune;
    _op setUnitPos "MIDDLE";
    for "_i" from 1 to 2 do {
        private _u = _g createUnit [_rifleman, _p getPos [6, 120 * _i], [], 2, "NONE"];
        [_u, 0.3] call _tune;
        _u setUnitPos "MIDDLE";
    };
    _g setBehaviour "AWARE";
    _g setCombatMode "YELLOW";
    _op setVariable ["UTAH_post", _name];
    UTAH_radioPosts pushBack [_name, _op, _p];
} forEach [["WN5's command post", _exit2 getPos [180, _sea + 180]], ["La Madeleine", _madeleine], ["Sainte-Marie-du-Mont", _stMarie]];
UTAH_radioLive = count UTAH_radioPosts;
["| Utah Beach - %1 German radio posts at %2", UTAH_radioLive, UTAH_radioPosts apply { mapGridPosition (_x select 2) }] call ALiVE_fnc_dump;

[] spawn {
    waitUntil { sleep 5; missionNamespace getVariable ["UTAH_beachOpen", false] };
    [independent, "utah_radios", ["German radio posts call up the reserves. Silence the radiomen at WN5's command post, La Madeleine and Sainte-Marie-du-Mont, and the counter-attacks will be smaller.", "Cut German communications (optional)", ""], objNull, "CREATED", -1, true, "radio", true] call BIS_fnc_taskCreate;
    private _marked = [];
    waitUntil {
        sleep 10;
        {
            _x params ["_name", "_op", "_p"];
            // a post goes on the map once a US soldier is within 150 m of it
            if (!(_name in _marked) && {((_p nearEntities [["CAManBase"], 150]) findIf { alive _x && {side group _x == independent} }) > -1}) then {
                _marked pushBack _name;
                private _m = createMarker ["UTAH_radio_" + str _forEachIndex, _p];
                _m setMarkerType "mil_triangle"; _m setMarkerColor "ColorOPFOR"; _m setMarkerText ("Radio: " + _name);
            };
            if (!alive _op && {(_op getVariable ["UTAH_silent", false]) isEqualTo false}) then {
                _op setVariable ["UTAH_silent", true];
                UTAH_radioLive = { alive (_x select 1) } count UTAH_radioPosts;
                [format ["German radio traffic from %1 has gone silent.", _name]] remoteExec ["utah_fnc_hint", 0];
                ["| Utah Beach - radio post %1 silent, %2 left", _name, UTAH_radioLive] call ALiVE_fnc_dump;
                deleteMarker ("UTAH_radio_" + str _forEachIndex);
            };
        } forEach UTAH_radioPosts;
        UTAH_radioLive == 0
    };
    ["utah_radios", "SUCCEEDED", true] call BIS_fnc_taskSetState;
};

// ---- the snipers and Panzerschreck teams: [kind, position, facing]
private _spots = [];
// a bush or tree 15-60 m beside a point, else the point
private _cover = {
    params ["_pt"];
    private _o = (nearestTerrainObjects [_pt, ["BUSH", "TREE", "SMALL TREE", "HIDE"], 60, true, true]) select { (_x distance2D _pt) > 15 };
    if (_o isEqualTo []) then { _pt } else { getPosATL (_o select 0) }
};
// the legs inland: from each exit's inland end to the villages
{
    _x params ["_from", "_to"];
    private _len = _from distance2D _to;
    private _dir = _from getDir _to;
    { _spots pushBack ["sniper", [_from getPos [_len * _x, _dir]] call _cover, _dir + 180] } forEach [0.3, 0.65];
} forEach [[_exit2 getPos [150, _sea + 180], _pouppeville], [_exit2 getPos [150, _sea + 180], _stMarie], [_exit3 getPos [150, _sea + 180], _stMartin]];
// Panzerschreck teams at the inland end of each exit, and on the road into Pouppeville
{
    _x params ["_pt", "_face"];
    _spots pushBack ["at", [_pt] call _cover, _face];
} forEach [[_exit2 getPos [250, _sea + 180], _sea], [_exit3 getPos [250, _sea + 180], _sea], [_pouppeville getPos [300, _pouppeville getDir _exit2], _pouppeville getDir _exit2]];
["| Utah Beach - inland: %1 sniper spots, %2 Panzerschreck spots (class %3)", { (_x select 0) == "sniper" } count _spots, { (_x select 0) == "at" } count _spots, _at] call ALiVE_fnc_dump;

UTAH_inland = _spots apply { _x + [grpNull] };
[_ger, _sniper, _at, _rifleman, _tune, _newGroup] spawn {
    params ["_ger", "_sniper", "_at", "_rifleman", "_tune", "_newGroup"];
    private _usNear = { params ["_p", "_r"]; ((_p nearEntities [["CAManBase", "LandVehicle"], _r]) findIf { alive _x && {side group _x == independent} && {isNil "UTAH_airborne" || {group _x != UTAH_airborne}} }) > -1 };
    while { true } do {
        {
            _x params ["_kind", "_p", "_face", "_g"];
            if (isNull _g) then {
                if ([_p, 700] call _usNear && {!(_x param [4, false])}) then {
                    _g = _ger call _newGroup;
                    if (_kind == "sniper") then {
                        private _u = _g createUnit [_sniper, _p, [], 0, "CAN_COLLIDE"];
                        [_u, 0.35] call _tune;
                        _u setDir _face;
                        _u setUnitPos "DOWN";
                        // a pause after each shot, so a sniper is a threat to find rather than a machine gun
                        _u addEventHandler ["FiredMan", {
                            params ["_u"];
                            if (_u getVariable ["UTAH_resting", false]) exitWith {};
                            _u setVariable ["UTAH_resting", true];
                            _u spawn { _this disableAI "AUTOTARGET"; _this disableAI "TARGET"; sleep (20 + random 20); _this enableAI "AUTOTARGET"; _this enableAI "TARGET"; _this setVariable ["UTAH_resting", false] };
                        }];
                    } else {
                        private _u = _g createUnit [_at, _p, [], 0, "CAN_COLLIDE"];
                        [_u, 0.4] call _tune;
                        _u setDir _face;
                        // two spare rockets, carried as if the loader had them
                        private _rk = getArray (configFile >> "CfgWeapons" >> secondaryWeapon _u >> "magazines");
                        if (_rk isNotEqualTo []) then { _u addMagazines [_rk select 0, 2] };
                        private _l = _g createUnit [_rifleman, _p getPos [3, _face + 90], [], 0, "CAN_COLLIDE"];
                        [_l, 0.3] call _tune;
                        _l setDir _face;
                        { _x setUnitPos "DOWN" } forEach units _g;
                        _g setCombatMode "BLUE";
                        _u addEventHandler ["FiredMan", {
                            if (missionNamespace getVariable ["UTAH_schreckSaid", false]) exitWith {};
                            UTAH_schreckSaid = true;
                            ["Panzerschreck! Infantry forward to clear the hedgerows."] remoteExec ["utah_fnc_hint", 0];
                        }];
                    };
                    _g setBehaviour "AWARE";
                    _x set [3, _g];
                };
            } else {
                private _alive = (units _g) select { alive _x };
                // gone for good once its men are dead
                if (_alive isEqualTo []) then { _x set [3, grpNull]; _x set [4, true]; continue };
                if !([_p, 1000] call _usNear) then {
                    { deleteVehicle _x } forEach _alive;
                    _x set [3, grpNull];
                    continue;
                };
                // a Panzerschreck team holds fire until a US tank is close
                if (_kind == "at" && {(combatMode _g) == "BLUE"}) then {
                    private _tanks = (_p nearEntities [["Tank"], 130]) select { alive _x && {side group _x == independent} };
                    if (_tanks isNotEqualTo []) then {
                        _g setCombatMode "RED";
                        { _x setUnitPos "MIDDLE"; _x doTarget (_tanks select 0); _x doFire (_tanks select 0) } forEach _alive;
                    };
                };
            };
        } forEach UTAH_inland;
        sleep 5;
    };
};
