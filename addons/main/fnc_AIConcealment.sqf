#include "\x\alive\addons\main\script_component.hpp"
SCRIPT(AIConcealment);

/* ----------------------------------------------------------------------------
Function: ALiVE_fnc_AIConcealment

Description:
How easily soldiers are noticed in grass and bushes. The game's own sight-blocking grass stops below a
metre, so a crouched or standing man in tall grass is noticed as if he stood in the open. Each machine
looks after the soldiers it runs (a player on his own machine, AI on the server or a headless client)
and lowers the game's camouflage trait while a man has grass or bushes round him. The trait shortens
the distance at which the AI notices him; it does nothing about an enemy the AI already knows of.

That is the second setting, off by default: a group that knows of an enemy it can no longer make out, because
of grass, bushes or whatever else is in the way, loses him for a few seconds and then looks again. It has him
back at once when he fires at it, runs or comes close. Each machine does this for the AI groups it runs.

The value is the man's own one times a factor, and his own one is put back when he leaves the cover,
runs, fires, gets into a vehicle or dies, and when the setting is turned off. A man who changes machine
keeps his value and the new machine carries on from there. A man
with no cover is never written to. Another script that sets the trait meanwhile is followed: its value
becomes the man's own.

An enemy goes by the value his own machine has for a man, and the game takes many seconds to pass a change on.
So each round's changes are sent to the server at once, in one message, and from there to the headless clients.

Work is limited per machine, not per soldier: ten rounds a second, two men looked at in each, and up to
fifteen men with a lowered value checked for running, vehicles and having walked out of their cover. So cover
may take a while to count in a large battle, but it stops counting within seconds. AI groups with no enemy group
within 500 m are left out: nobody is there to notice them.

Parameters:
String - The operation
Array - Its arguments

Operations:
init - [module] every machine, at mission start: read the settings, start the handler
switch - [on, losing sight on] on the server: turn it on or off for everyone while the mission runs; the second
    is left as it is when it isn't given
guard - find add-ons that change how soldiers are noticed (CfgALiVEFoliageMods) and leave it to them. One that
    works on the server or a headless client counts for everyone, one on a player's machine for that machine
    only. One that is set to cover players only leaves the AI to ALiVE. ALiVE stays aside until the mission ends, even if the add-on is turned off meanwhile
tick - the per-machine round, from the per-frame handler
surface - [surface type] the ground plants a surface grows: [share of the ground, height in metres]
contact - look at one enemy of one group: can the group still make him out?
hidden - [group, enemy] is he out of the group's sight?
given away - [leader, enemy, distance] he is close, runs or has just fired
release - [everyone] end the lost contacts that are over, or all of them
still - [unit] a man with a lowered value has moved: is he still in grass? Much cheaper than cover
cover - [unit] how much of him grass and bushes hide, 0 to 1
man - [unit] look at one man and set or restore his value
share - [changes] changes of other machines' men: [[unit, value], ...]. The server takes them only from the machine
    that runs the man, and never a value above his own; the headless clients take them only from the server
shots - [men] men of other machines who have just fired, so that the AI groups here don't lose them. Passed on like share
catch up - on the server, asked by a headless client when it starts: send it every lowered value there is, so that one that
    joins late or comes back doesn't go by old ones
restore - [unit] give a man his own value back
original - [unit] his own value, whatever is set on him now
respawned - [new unit, old unit] a player's new body keeps none of what was set on the old one

Returns:
surface, cover, original, hidden - as above; the others nothing

Author:
Jman
---------------------------------------------------------------------------- */

#define TRAIT "camouflageCoef"
#define STATE "ALiVE_AIC"
// his own value, known to every machine; only set on a man whose own value isn't 1
#define OWN "ALiVE_AIC_own"
// the value goes along when a man changes machine, but what this machine knows of him doesn't. So every value
// set here has two decimals plus this, and any machine can tell a lowered value from a man's own
#define MARK 0.003719
#define IS_MARKED(val) (abs ((val) - (round (((val) - MARK) * 100)) / 100 - MARK) < 0.000002)
// faster than a quick walk, in metres a second, squared
#define RUN_SQR 6.25
// seconds after a shot before cover counts again
#define FIRED_FOR 8
// while he goes on firing, the other machines are told again after this many seconds
#define TELL_AFTER 4
// the clutter models are taller than what a player sees standing up
#define GRASS_SCALE 0.6
#define PLANT_RADIUS 3
// men looked at in one round, ten rounds a second
#define LOOKS 2
// only men whose group leader has the leader of an enemy group within this distance
#define ENEMY_NEAR 500
// a man this far from where he was last looked at has moved, in metres, squared
#define MOVED_SQR 9
// losing sight: never nearer than this, for this many seconds, and how far a man in the open is made out
#define LOSE_NEAR 25
#define LOSE_FOR 8
#define OPEN_RANGE 150
// which machine a call came from. The engine names a player's machine but never a headless client, so that one sends its
// own number along, and the server takes the number only if it is a headless client's
#define SENDER (if (isRemoteExecuted && {remoteExecutedOwner > 0}) then { remoteExecutedOwner } else { [clientOwner, _claimed] select (isServer && {((entities "HeadlessClient_F") findIf { owner _x == _claimed }) > -1}) })

params [["_operation", "", [""]], ["_args", [], [[]]], ["_claimed", -1, [0]]];

private _result = nil;

switch (_operation) do {

    // what runs all the time comes first: a switch is read from the top
    case "tick": {
        // an add-on's switch has its final value once CBA has settled the settings
        if (isNil "cba_settings_ready") exitWith {};
        if (ALiVE_AIC_known isNotEqualTo []) then { ["guard"] call ALiVE_fnc_AIConcealment };
        // nobody is touched before the server has said whether an add-on is in charge
        if (isNil "ALiVE_AIC_aside") then {
            if (isServer) then { ALiVE_AIC_aside = []; publicVariable "ALiVE_AIC_aside" };
        };
        if (isNil "ALiVE_AIC_aside") exitWith {};
        if (ALiVE_AIC_changes isNotEqualTo []) then {
            if (isServer) then { ["share", [ALiVE_AIC_changes]] call ALiVE_fnc_AIConcealment } else {
                ["share", [ALiVE_AIC_changes], clientOwner] remoteExecCall ["ALiVE_fnc_AIConcealment", 2];
            };
            ALiVE_AIC_changes = [];
        };
        if (ALiVE_AIC_shots isNotEqualTo []) then {
            if (isServer) then { ["shots", [ALiVE_AIC_shots]] call ALiVE_fnc_AIConcealment } else {
                ["shots", [ALiVE_AIC_shots], clientOwner] remoteExecCall ["ALiVE_fnc_AIConcealment", 2];
            };
            ALiVE_AIC_shots = [];
        };
        private _aside = ALiVE_AIC_aside isNotEqualTo [] || {ALiVE_AIC_here isNotEqualTo []};
        if (_aside && {isNil "ALiVE_AIC_said"}) then {
            ALiVE_AIC_said = true;
            private _names = +ALiVE_AIC_aside;
            { _names pushBackUnique _x } forEach ALiVE_AIC_here;
            ["ALiVE foliage: %1 changes how easily soldiers are noticed, so ALiVE leaves it to that add-on %2", _names joinString ", ",
                ["on this machine", "for everyone"] select (ALiVE_AIC_aside isNotEqualTo [])] call ALiVE_fnc_dump;
        };
        if (_aside || {!ALiVE_foliageHiding}) exitWith {
            // turned off, or left to an add-on, while the mission runs: everybody gets his own value back, once
            { ["restore", [_x]] call ALiVE_fnc_AIConcealment } forEach +ALiVE_AIC_low;
            if (ALiVE_AIC_lost isNotEqualTo []) then { ["release", [true]] call ALiVE_fnc_AIConcealment };
            // once, men who came from another machine with a lowered value; where only this machine is aside, now and then
            if (time >= ALiVE_AIC_sweepAt) then {
                ALiVE_AIC_sweepAt = if (_aside && {ALiVE_AIC_aside isEqualTo []}) then { time + 5 } else { 1e10 };
                { ["restore", [_x]] call ALiVE_fnc_AIConcealment } forEach (allUnits select { local _x });
            };
        };
        ALiVE_AIC_sweepAt = 0;

        if (time >= ALiVE_AIC_listAt) then {
            ALiVE_AIC_listAt = time + 5;
            private _sides = [west, east, independent];
            private _leaders = _sides apply { private _side = _x; ((allGroups select { side _x == _side }) apply { leader _x }) - [objNull] };
            ALiVE_AIC_men = [];
            {
                private _side = _x;
                private _enemies = [];
                { if (_side != _x && {(_side getFriend _x) < 0.6}) then { _enemies append (_leaders select _forEachIndex) } } forEach _sides;
                if (_enemies isNotEqualTo []) then {
                    {
                        if ((_enemies inAreaArray [getPosATL _x, ENEMY_NEAR, ENEMY_NEAR]) isNotEqualTo []) then {
                            ALiVE_AIC_men append ((units _x) select { local _x });
                        };
                    } forEach (_leaders select _forEachIndex);
                };
            } forEach _sides;
            // whoever has no enemy near any more gets his own value back, a few each round
            ALiVE_AIC_out = ALiVE_AIC_low - ALiVE_AIC_men;
            if (hasInterface) then { ALiVE_AIC_out = ALiVE_AIC_out - [player] };
            ALiVE_AIC_low = ALiVE_AIC_low select { !isNull _x };
            // AI groups that know of an enemy
            ALiVE_AIC_groups = if (ALiVE_foliageLosing) then {
                allGroups select { local _x && {!isPlayer leader _x} && {!isNull (leader _x findNearestEnemy leader _x)} }
            } else { [] };
        };
        if (ALiVE_AIC_lost isNotEqualTo []) then { ["release", [!ALiVE_foliageLosing]] call ALiVE_fnc_AIConcealment };
        if (ALiVE_foliageLosing && {ALiVE_AIC_groups isNotEqualTo []}) then { ["contact"] call ALiVE_fnc_AIConcealment };

        if (ALiVE_AIC_out isNotEqualTo []) then {
            { ["restore", [_x]] call ALiVE_fnc_AIConcealment } forEach (ALiVE_AIC_out select [0, 5]);
            ALiVE_AIC_out deleteRange [0, 5];
        };

        // men with a lowered value: anyone who runs, boards a vehicle, dies, leaves this machine or his cover loses it at once
        private _count = count ALiVE_AIC_low;
        if (_count > 0) then {
            private _drop = [];
            private _moved = 0;
            for "_i" from 1 to (15 min _count) do {
                private _next = (ALiVE_AIC_lowNext + 1) mod _count;
                private _unit = ALiVE_AIC_low select _next;
                if (!isNull _unit) then {
                    if (!alive _unit || {!isNull objectParent _unit} || {!local _unit} || {vectorMagnitudeSqr velocity _unit > RUN_SQR} || {!isNil "ALiVE_AIC_notPlayers" && {isPlayer _unit}}) then { _drop pushBack _unit } else {
                        private _spot = _unit getVariable ["ALiVE_AIC_spot", []];
                        if (_spot isNotEqualTo [] && {(getPosATL _unit) distanceSqr (_spot select 0) > MOVED_SQR}) then {
                            _moved = _moved + 1;
                            if (["still", [_unit]] call ALiVE_fnc_AIConcealment) then {
                                // still in grass: keep the value, and have a full look when it's his turn
                                _unit setVariable ["ALiVE_AIC_spot", [getPosATL _unit, "", 0, 0]];
                            } else { _drop pushBack _unit };
                        };
                    };
                };
                ALiVE_AIC_lowNext = _next;
                // the rest next round
                if (_moved >= 6) exitWith {};
            };
            { ["restore", [_x]] call ALiVE_fnc_AIConcealment } forEach _drop;
        };

        private _fnc_look = {
            _looks = _looks + 1;
            ["man", [_this]] call ALiVE_fnc_AIConcealment;
            // a man in cover needs a full look less often: having left it is found out above
            _this setVariable ["ALiVE_AIC_at", time + (if (isPlayer _this) then { 0.5 } else { [2, 5] select (!isNil {_this getVariable STATE}) })];
        };
        private _looks = 0;
        // the player on this machine never waits in the queue
        if (hasInterface && {!isNull player} && {local player} && {time >= (player getVariable ["ALiVE_AIC_at", 0])}) then { player call _fnc_look };
        // the lowered men get half the looks, everybody else the rest, and what that leaves goes to the lowered men again
        {
            _x params ["_which", "_limit"];
            private _list = [ALiVE_AIC_men, +ALiVE_AIC_low] select (_which == 1);
            private _n = count _list;
            private _tries = 12 min _n;
            while { _tries > 0 && {_looks < _limit} } do {
                _tries = _tries - 1;
                private _at = ((ALiVE_AIC_next select _which) + 1) mod _n;
                ALiVE_AIC_next set [_which, _at];
                private _unit = _list select _at;
                if (!isNull _unit && {time >= (_unit getVariable ["ALiVE_AIC_at", 0])} && {_which == 1 || {isNil {_unit getVariable STATE}}}) then { _unit call _fnc_look };
            };
        } forEach [[1, LOOKS / 2], [0, LOOKS], [1, LOOKS]];
    };

    case "man": {
        _args params ["_unit"];
        // his shots are noted from his first look on, in cover or not; the handler stays on him
        if (local _unit && {alive _unit} && {isNil {_unit getVariable "ALiVE_AIC_eh"}}) then {
            _unit setVariable ["ALiVE_AIC_eh", _unit addEventHandler ["FiredMan", {
                params ["_unit"];
                _unit setVariable ["ALiVE_AIC_fired", time + FIRED_FOR];
                // the AI groups he fires at may be run by another machine, and that one doesn't see his shots by itself
                if (isMultiplayer && {ALiVE_foliageLosing} && {time >= (_unit getVariable ["ALiVE_AIC_toldAt", 0])}) then {
                    _unit setVariable ["ALiVE_AIC_toldAt", time + TELL_AFTER];
                    ALiVE_AIC_shots pushBack _unit;
                };
                if (!isNil {_unit getVariable STATE}) then { ["restore", [_unit]] call ALiVE_fnc_AIConcealment };
            }]];
        };
        // players an add-on looks after are left alone, like men who can't be in cover at all
        if (!local _unit || {!alive _unit} || {!isNil "ALiVE_AIC_notPlayers" && {isPlayer _unit}} || {!isNull objectParent _unit} || {!isNull attachedTo _unit}
            || {time < (_unit getVariable ["ALiVE_AIC_fired", -1])} || {vectorMagnitudeSqr velocity _unit > RUN_SQR}) exitWith {
            ["restore", [_unit]] call ALiVE_fnc_AIConcealment;
        };
        // a man who hasn't moved since is in the same cover: [where, stance, cover, good until]
        private _pos = getPosATL _unit;
        private _stance = stance _unit;
        private _cover = 0;
        private _last = _unit getVariable ["ALiVE_AIC_spot", []];
        if (_last isNotEqualTo [] && {(_last select 1) == _stance} && {time < (_last select 3)} && {(_pos distanceSqr (_last select 0)) < 0.25}) then {
            _cover = _last select 2;
        } else {
            _cover = ["cover", [_unit]] call ALiVE_fnc_AIConcealment;
            _unit setVariable ["ALiVE_AIC_spot", [_pos, _stance, _cover, time + 30]];
        };
        if (_cover == 0) exitWith { ["restore", [_unit]] call ALiVE_fnc_AIConcealment };

        private _own = ["original", [_unit]] call ALiVE_fnc_AIConcealment;
        // a mission that all but hides him needs no help
        if (_own < 0.05) exitWith { ["restore", [_unit]] call ALiVE_fnc_AIConcealment };
        // the distance he is noticed at goes with the square root of the value (measured), and the strength is a share of
        // the distance. Never so low that he isn't noticed close by: a lying man is harder to notice to begin with
        private _factor = ((1 - ALiVE_AIC_strength * _cover) ^ 2) max ([0.1, 0.25] select (_stance == "PRONE"));
        private _new = (round (_own * (round (_factor * 20)) / 20 * 100)) / 100 + MARK;
        private _state = _unit getVariable [STATE, []];
        // unchanged, and nobody else has touched it
        if (_state isNotEqualTo [] && {(_state select 0) == _own} && {abs ((_state select 1) - _new) < 0.001}
            && {abs ((_unit getUnitTrait TRAIT) - _new) < 0.001}) exitWith {};
        if ((_unit getVariable [OWN, 1]) != _own) then { _unit setVariable [OWN, _own, true] };
        _unit setUnitTrait [TRAIT, _new];
        // the value as the game reads it back, to tell our own from another script's
        _unit setVariable [STATE, [_own, _unit getUnitTrait TRAIT]];
        if (isMultiplayer) then { ALiVE_AIC_changes pushBack [_unit, _new] };
        ALiVE_AIC_low pushBackUnique _unit;
    };

    case "still": {
        _args params ["_unit"];
        private _pos = getPosATL _unit;
        _result = false;
        if ((_pos select 2) > 0.3 || {surfaceIsWater _pos} || {isOnRoad _pos} || {insideBuilding _unit > 0.1}) exitWith {};
        // reckoned for a man standing up, so that short grass doesn't count
        (ALiVE_AIC_surfaces getOrDefault [surfaceType _pos, [0, 0]]) params ["_share", "_height"];
        _result = _share * (1 min (_height / 1.6)) >= 0.15;
    };

    case "cover": {
        _args params ["_unit"];
        _result = 0;
        private _pos = getPosATL _unit;
        // on a floor, a wall or a bridge, on a road, at sea or in a house there is no grass
        if ((_pos select 2) > 0.3 || {surfaceIsWater _pos} || {isOnRoad _pos} || {insideBuilding _unit > 0.1}) exitWith {};
        (["surface", [surfaceType _pos]] call ALiVE_fnc_AIConcealment) params ["_share", "_height"];
        private _head = 0.3 max ((eyePos _unit select 2) - (getPosASL _unit select 2));
        private _open = 1 - _share * (1 min (_height / _head));
        {
            if (damage _x < 1 && {!isObjectHidden _x}) then { _open = _open * 0.65 };
        } forEach ((nearestTerrainObjects [_unit, ["BUSH", "SMALL TREE"], PLANT_RADIUS, false, true]) select [0, 3]);
        _result = 1 - _open;
        if (_result < 0.15) exitWith { _result = 0 };
        // an open shed isn't a building to insideBuilding, but nothing grows under its roof
        private _eye = eyePos _unit;
        private _above = lineIntersectsSurfaces [_eye, _eye vectorAdd [0, 0, 15], _unit, objNull, true, 1, "GEOM", "NONE"];
        if (_above isNotEqualTo [] && {(_above select 0 select 2) isKindOf "House"}) then { _result = 0 };
    };

    case "surface": {
        _args params ["_surface"];
        _result = ALiVE_AIC_surfaces getOrDefault [_surface, []];
        if (_result isEqualTo []) then {
            private _plants = configFile >> "CfgSurfaceCharacters" >> getText (configFile >> "CfgSurfaces" >> (_surface select [1]) >> "character");
            private _chances = getArray (_plants >> "probability");
            private _share = 0;
            private _sum = 0;
            {
                private _chance = _chances param [_forEachIndex, 0];
                private _height = ALiVE_AIC_heights getOrDefault [_x, -1];
                if (_height < 0) then {
                    _height = 0;
                    private _cfg = configFile >> "CfgWorlds" >> worldName >> "clutter" >> _x;
                    private _model = getText (_cfg >> "model");
                    if (_model != "") then {
                        if ((_model select [0, 1]) == "\") then { _model = _model select [1] };
                        private _object = createSimpleObject [_model, [0, 0, 1000], true];
                        if (!isNull _object) then {
                            (boundingBoxReal _object) params ["_low", "_high"];
                            _height = ((_high select 2) - (_low select 2)) * ((getNumber (_cfg >> "scaleMin")) + (getNumber (_cfg >> "scaleMax"))) / 2;
                            deleteVehicle _object;
                        };
                    };
                    ALiVE_AIC_heights set [_x, _height];
                };
                // flowers, stones and stubble hide nobody
                if (_height >= 0.3) then { _share = _share + _chance; _sum = _sum + _chance * _height };
            } forEach getArray (_plants >> "names");
            _result = [_share min 1, if (_share > 0) then { GRASS_SCALE * _sum / _share } else { 0 }];
            ALiVE_AIC_surfaces set [_surface, _result];
        };
    };

    case "original": {
        _args params ["_unit"];
        // both read in one go: scheduled code (the player save) must not be interrupted between them
        isNil {
            _result = _unit getUnitTrait TRAIT;
            private _state = _unit getVariable [STATE, []];
            // no value to be had from some of the dead
            if (isNil "_result") exitWith { _result = _state param [0, _unit getVariable [OWN, 1]] };
            if (_state isNotEqualTo [] && {abs (_result - (_state select 1)) < 0.001}) exitWith { _result = _state select 0 };
            // lowered by another machine, or on the body he had before
            if (IS_MARKED(_result)) then { _result = _unit getVariable [OWN, 1] };
        };
    };

    case "share": {
        _args params [["_changes", [], [[]]]];
        private _from = SENDER;
        if (!isServer && {_from != 2}) exitWith {};
        private _taken = _changes select {
            _x params [["_unit", objNull, [objNull]], ["_value", -1, [0]]];
            !isNull _unit && {_value >= 0} && {_value <= (_unit getVariable [OWN, 1]) + 0.001}
                && {!isServer || {owner _unit == _from} || {_from == clientOwner && {local _unit}}}
        };
        { if (!local (_x select 0)) then { (_x select 0) setUnitTrait [TRAIT, _x select 1] } } forEach _taken;
        if (!isServer || {_taken isEqualTo []}) exitWith {};
        private _others = ((entities "HeadlessClient_F") apply { owner _x }) - [0, 2, _from];
        if (_others isNotEqualTo []) then { ["share", [_taken]] remoteExecCall ["ALiVE_fnc_AIConcealment", _others] };
    };

    case "shots": {
        _args params [["_men", [], [[]]]];
        private _from = SENDER;
        if (!isServer && {_from != 2}) exitWith {};
        private _taken = _men select {
            _x isEqualType objNull && {!isNull _x} && {!isServer || {owner _x == _from} || {_from == clientOwner && {local _x}}}
        };
        { if (!local _x) then { _x setVariable ["ALiVE_AIC_fired", time + FIRED_FOR] } } forEach _taken;
        if (!isServer || {_taken isEqualTo []}) exitWith {};
        private _others = ((entities "HeadlessClient_F") apply { owner _x }) - [0, 2, _from];
        if (_others isNotEqualTo []) then { ["shots", [_taken]] remoteExecCall ["ALiVE_fnc_AIConcealment", _others] };
    };

    case "catch up": {
        private _to = SENDER;
        if (!isServer || {_to == clientOwner}) exitWith {};
        private _lowered = [];
        {
            private _now = _x getUnitTrait TRAIT;
            if (!isNil "_now" && {IS_MARKED(_now)} && {owner _x != _to}) then { _lowered pushBack [_x, _now] };
        } forEach allUnits;
        if (_lowered isNotEqualTo []) then { ["share", [_lowered]] remoteExecCall ["ALiVE_fnc_AIConcealment", _to] };
    };

    case "restore": {
        _args params ["_unit"];
        if (isNil "ALiVE_AIC_low") exitWith {};
        ALiVE_AIC_low deleteAt (ALiVE_AIC_low find _unit);
        if (isNull _unit) exitWith {};
        private _state = _unit getVariable [STATE, []];
        private _now = _unit getUnitTrait TRAIT;
        // the game has no value to give for some of the dead: nothing to put back
        if (isNil "_now") exitWith { _unit setVariable [STATE, nil] };
        if (_state isEqualTo [] && {!IS_MARKED(_now)}) exitWith {};
        private _own = ["original", [_unit]] call ALiVE_fnc_AIConcealment;
        if (local _unit) then {
            _unit setUnitTrait [TRAIT, _own];
            // a script has raised his own value meanwhile: the others have to know before they are told of it
            if (_own > (_unit getVariable [OWN, 1])) then { _unit setVariable [OWN, _own, true] };
            if (isMultiplayer) then { ALiVE_AIC_changes pushBack [_unit, _own] };
        };
        _unit setVariable [STATE, nil];
    };

    case "contact": {
        ALiVE_AIC_groupNext = (ALiVE_AIC_groupNext + 1) mod (count ALiVE_AIC_groups);
        private _group = ALiVE_AIC_groups select ALiVE_AIC_groupNext;
        if (isNull _group || {!local _group}) exitWith {};
        private _leader = leader _group;
        // men on foot only, the next one of his enemies each time
        private _enemies = (_leader targets [true, 400]) select { _x isKindOf "CAManBase" && {isNull objectParent _x} };
        if (_enemies isEqualTo []) exitWith {};
        private _at = ((_group getVariable ["ALiVE_AIC_enemy", -1]) + 1) mod (count _enemies);
        _group setVariable ["ALiVE_AIC_enemy", _at];
        private _enemy = _enemies select _at;
        if (ALiVE_AIC_lost findIf { (_x select 0) isEqualTo _group && {(_x select 1) isEqualTo _enemy} } > -1) exitWith {};
        if (["hidden", [_group, _enemy]] call ALiVE_fnc_AIConcealment) then {
            _group ignoreTarget [_enemy, true];
            ALiVE_AIC_lost pushBack [_group, _enemy, time + LOSE_FOR];
        };
    };

    case "hidden": {
        _args params ["_group", "_enemy"];
        _result = false;
        private _leader = leader _group;
        private _distance = _leader distance _enemy;
        if (["given away", [_leader, _enemy, _distance]] call ALiVE_fnc_AIConcealment) exitWith {};
        // in grass or bushes and further off than he can be made out in them
        private _cover = ["cover", [_enemy]] call ALiVE_fnc_AIConcealment;
        if (_cover > 0 && {_distance > OPEN_RANGE * (1 - ALiVE_AIC_strength * _cover)}) exitWith { _result = true };
        // or something is in the way for the leader and another of his men
        private _head = eyePos _enemy;
        private _men = [_leader] + ((units _group - [_leader]) select [0, 1]);
        _result = (_men findIf { ([_x, "VIEW", _enemy] checkVisibility [eyePos _x, _head]) > 0.15 }) < 0;
    };

    case "given away": {
        _args params ["_leader", "_enemy", "_distance"];
        _result = _distance < LOSE_NEAR || {vectorMagnitudeSqr velocity _enemy > RUN_SQR}
            || {time < (_enemy getVariable ["ALiVE_AIC_fired", -1])}
            || {private _endangered = (_leader targetKnowledge _enemy) select 3; _endangered > 0 && {time - _endangered < FIRED_FOR}};
    };

    case "release": {
        _args params [["_everyone", false, [false]]];
        ALiVE_AIC_lost = ALiVE_AIC_lost select {
            _x params ["_group", "_enemy", "_until"];
            private _keep = !_everyone && {time < _until} && {!isNull _group} && {alive _enemy} && {local _group}
                && {!(["given away", [leader _group, _enemy, leader _group distance _enemy]] call ALiVE_fnc_AIConcealment)};
            if (!_keep && {!isNull _group} && {!isNull _enemy}) then { _group ignoreTarget [_enemy, false] };
            _keep
        };
    };

    case "init": {
        _args params [["_module", objNull, [objNull]]];
        private _strength = toUpper (_module getVariable ["ALiVE_FoliageStrength", "NORMAL"]);
        // one switch for everybody: what the server has set since the start wins over the module
        if (isNil "ALiVE_foliageHiding") then {
            // the build of 29 Dec 2026 had a separate on/off setting; missions saved with it may still hold a "false"
            ALiVE_foliageHiding = _strength != "OFF" && {(_module getVariable ["ALiVE_FoliageHiding", "true"]) in [true, "true"]};
        };
        if (isNil "ALiVE_foliageLosing") then {
            ALiVE_foliageLosing = (_module getVariable ["ALiVE_FoliageLosing", "true"]) in [true, "true"];
        };
        // turned on later in a mission that started with it off: Normal
        if !(_strength in ["LOW", "HIGH"]) then { _strength = "NORMAL" };
        ALiVE_AIC_strength = switch (_strength) do { case "LOW": { 0.5 }; case "HIGH": { 0.85 }; default { 0.7 } };

        // a group's hand-over uses these too
        if (isNil "ALiVE_AIC_low") then { ALiVE_AIC_low = []; ALiVE_AIC_men = []; ALiVE_AIC_changes = []; ALiVE_AIC_shots = [] };
        if (!isNil "ALiVE_AIC_handler") exitWith {};

        // the loaded add-ons that do their work on this kind of machine: [name, its switch, that unset, for everyone, its setting for whom]
        ALiVE_AIC_here = [];
        ALiVE_AIC_known = [];
        {
            private _runs = getArray (_x >> "runs");
            private _wide = (isServer && {"server" in _runs}) || {!isServer && {!hasInterface} && {"hc" in _runs}};
            if (isClass (configFile >> "CfgPatches" >> getText (_x >> "patch")) && {_wide || {hasInterface && {"player" in _runs}}}) then {
                ALiVE_AIC_known pushBack [getText (_x >> "name"), getText (_x >> "switch"), getNumber (_x >> "unset") == 1, _wide, getText (_x >> "whom")];
            };
        } forEach ("true" configClasses (configFile >> "CfgALiVEFoliageMods"));

        ALiVE_AIC_surfaces = createHashMap;
        ALiVE_AIC_heights = createHashMap;
        ALiVE_AIC_next = [0, 0];
        ALiVE_AIC_lowNext = 0;
        ALiVE_AIC_listAt = 0;
        ALiVE_AIC_groups = [];
        ALiVE_AIC_groupNext = 0;
        ALiVE_AIC_lost = [];
        ALiVE_AIC_sweepAt = 0;
        ALiVE_AIC_out = [];
        ALiVE_AIC_handler = [{ ["tick"] call ALiVE_fnc_AIConcealment }, 0.1, []] call CBA_fnc_addPerFrameHandler;
        if (!isServer && {!hasInterface}) then { ["catch up", [], clientOwner] remoteExecCall ["ALiVE_fnc_AIConcealment", 2] };
        if (hasInterface) then {
            ["unit", { params ["_new", "_old"]; ["respawned", [_new, _old]] call ALiVE_fnc_AIConcealment }] call CBA_fnc_addPlayerEventHandler;
        };
        ["ALiVE foliage: how easily soldiers are noticed in grass and bushes: %1", ["off", format ["on, strength %1, AI loses hidden targets: %2", _strength, ["no", "yes"] select ALiVE_foliageLosing]] select ALiVE_foliageHiding] call ALiVE_fnc_dump;
    };

    case "switch": {
        _args params [["_on", true, [true]], ["_losing", nil, [true]]];
        if (!isServer) exitWith {};
        if (!isNil "_losing") then {
            ALiVE_foliageLosing = _losing;
            publicVariable "ALiVE_foliageLosing";
        };
        ALiVE_foliageHiding = _on;
        publicVariable "ALiVE_foliageHiding";
    };

    case "guard": {
        {
            _x params ["_name", "_switch", "_unset", "_wide", "_whom"];
            if (_switch != "" && {(missionNamespace getVariable [_switch, _unset]) isNotEqualTo true}) then { continue };
            if (_whom != "" && {(missionNamespace getVariable [_whom, 0]) isEqualTo 0}) then {
                // players only, for now: the setting is read again every round
                if (isNil "ALiVE_AIC_notPlayers") then {
                    ALiVE_AIC_notPlayers = true;
                    publicVariable "ALiVE_AIC_notPlayers";
                    ["ALiVE foliage: %1 changes how easily players are noticed, so ALiVE leaves the players to that add-on and looks after the AI only", _name] call ALiVE_fnc_dump;
                };
            } else {
                ALiVE_AIC_known set [_forEachIndex, 0];
                ALiVE_AIC_here pushBackUnique _name;
                if (_wide) then {
                    ALiVE_AIC_aside = +(missionNamespace getVariable ["ALiVE_AIC_aside", []]);
                    ALiVE_AIC_aside pushBackUnique _name;
                    publicVariable "ALiVE_AIC_aside";
                };
            };
        } forEach ALiVE_AIC_known;
        ALiVE_AIC_known = ALiVE_AIC_known - [0];
    };

    case "respawned": {
        _args params [["_new", objNull], ["_old", objNull]];
        if (isNull _new || {isNull _old} || {_new isEqualTo _old} || {alive _old}) exitWith {};
        ["restore", [_old]] call ALiVE_fnc_AIConcealment;
        // what the old body was given may have come along
        private _own = _old getVariable [OWN, 1];
        if (_own != 1) then { _new setVariable [OWN, _own, true] };
        ["restore", [_new]] call ALiVE_fnc_AIConcealment;
        // the new body gets a handler of its own at its first look
        private _eh = _new getVariable ["ALiVE_AIC_eh", -1];
        if (_eh >= 0) then { _new removeEventHandler ["FiredMan", _eh] };
        _new setVariable ["ALiVE_AIC_eh", nil];
        _new setVariable ["ALiVE_AIC_fired", nil];
    };
};

if (isNil "_result") then { nil } else { _result }
