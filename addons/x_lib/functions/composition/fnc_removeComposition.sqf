#include "\x\alive\addons\x_lib\script_component.hpp"
SCRIPT(removeComposition);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_removeComposition

Description:
Removes a spawned composition. Anyone up on it is set down on the ground, unhurt, and a guard held at his post there is let go

Parameters:
Array - position
Number - radius

Returns: nothing

Examples:
(begin example)
//
_result = [getpos player,50] call ALIVE_fnc_removeComposition;
(end)

See Also:

Author:
Highhead
Jman
---------------------------------------------------------------------------- */

params ["_position","_radius"];

//["- Removing  Composition: %1", _this] call ALiVE_fnc_dump;

private _compositions = if (isNil QMOD(PCOMPOSITIONS)) then { [[],[]] } else { [MOD(PCOMPOSITIONS),"compositions",[[],[]]] call ALiVE_fnc_HashGet };
private _positions = _compositions param [0,[]];
private _removed = [];

{
    private _compositionPosition = _x;

    if (_compositionPosition distance _position < _radius) then {
        _removed pushBack _x;

        // The composition's own handler is the charge that carries its object list. The nearest charge of any kind
        // was taken, and an insurgent roadblock's "disable" action keeps a second hidden charge on the same spot:
        // when that one was the nearer, the list came back empty, nothing was deleted and the roadblock stayed
        // standing after the "disabled" message (#1275). An IED's charge close by could be picked the same way
        private _handlers = (nearestObjects [_compositionPosition, ["ALIVE_DemoCharge_Remote_Ammo"], 5]) select {
            (_x getVariable [QGVAR(COMPOSITION_OBJECTS),[]]) isNotEqualTo []
        };
        private _dataHandler = _handlers param [0, objNull];
        private _objects = _dataHandler getvariable [QGVAR(COMPOSITION_OBJECTS),[]];

        ["ALiVE Remove Composition - at %1: %2 object(s) removed%3", mapGridPosition _compositionPosition, {!isNull _x} count _objects,
            ["", "; no object list was found for it within 5 m"] select (isNull _dataHandler)] call ALiVE_fnc_dump;

        // Guards on its towers were left standing in the air where the floor had been (#1331), as a man held on a post
        // doesn't fall. In one step, so nobody is caught between the two
        isNil {
            private _gone = _objects select { !isNull _x };
            private _fnc_inside = {
                params ["_asl"];
                (_gone findIf {
                    (boundingBoxReal _x) params ["_lo", "_hi"];
                    private _m = _x worldToModel (ASLToAGL _asl);
                    (_m select 0) > (_lo select 0) - 0.7 && {(_m select 0) < (_hi select 0) + 0.7}
                        && {(_m select 1) > (_lo select 1) - 0.7} && {(_m select 1) < (_hi select 1) + 0.7}
                        && {(_m select 2) > (_lo select 2) - 0.7} && {(_m select 2) < (_hi select 2) + 0.7}
                }) > -1
            };
            // where he comes to stand: the ground, or whatever is under him that isn't part of it, as a bridge
            private _fnc_floor = {
                params ["_asl", ["_skip", []]];
                private _z = (getTerrainHeightASL _asl) max ([-1e6, 0] select (surfaceIsWater _asl));
                {
                    {
                        _x params ["_at", "", "_obj", "_parent"];
                        if (!isNull _parent && {!(_parent in _gone)} && {!(_obj in _gone)} && {!(_parent in _skip)} && {!(_obj in _skip)} && {!(_parent isKindOf "CAManBase")}) then { _z = _z max (_at select 2) };
                    } forEach (lineIntersectsSurfaces [_asl vectorAdd [0, 0, 0.5], [_asl select 0, _asl select 1, (getTerrainHeightASL _asl) - 0.1], objNull, objNull, true, 20, _x, "NONE"]);
                } forEach ["GEOM", "ROADWAY"];
                [_asl select 0, _asl select 1, _z]
            };
            // nothing solid that stays behind, as a wall or a wreck, from one place on the ground to another beside it, nor over it
            private _fnc_clear = {
                params ["_from", "_to"];
                private _past = _to vectorAdd ((_from vectorFromTo _to) vectorMultiply 0.4);
                private _side = ((_from vectorFromTo _to) vectorCrossProduct [0, 0, 1]) vectorMultiply 0.35;
                private _lines = [[_to, _to, 0.3]];
                {
                    private _off = _side vectorMultiply _x;
                    { _lines pushBack [_from vectorAdd _off, _past vectorAdd _off, _x] } forEach [0.5, 1.2];
                } forEach [-1, 0, 1];
                (_lines findIf {
                    _x params ["_a", "_b", "_up"];
                    private _end = _b vectorAdd [0, 0, [_up, 1.9] select (_a isEqualTo _b)];
                    ((lineIntersectsSurfaces [_a vectorAdd [0, 0, _up], _end, objNull, objNull, true, 20, "GEOM", "NONE"]) findIf {
                        _x params ["", "", "_obj", "_parent"];
                        !isNull _obj && {!(_obj in _gone)} && {!(_parent in _gone)} && {!(_obj isKindOf "CAManBase")}
                    }) > -1
                }) < 0
            };
            // the ruins of its own blown up pieces, which stay behind: nobody is set down on one, as there is no way off it
            private _dead = _gone select { !alive _x };
            private _ruins = [];
            if (_dead isNotEqualTo []) then {
                _ruins = (nearestObjects [_compositionPosition, [], _radius + 15, true]) select {
                    private _r = _x;
                    (toLower typeOf _r) find "ruin" > -1 && {(_dead findIf { (_x distance2D _r) < 3 }) > -1}
                };
            };
            private _fnc_onRuin = {
                params ["_asl"];
                (_ruins findIf {
                    (boundingBoxReal _x) params ["_lo", "_hi"];
                    private _m = _x worldToModel (ASLToAGL _asl);
                    (_m select 0) > (_lo select 0) - 0.5 && {(_m select 0) < (_hi select 0) + 0.5}
                        && {(_m select 1) > (_lo select 1) - 0.5} && {(_m select 1) < (_hi select 1) + 0.5}
                }) > -1
            };
            // somebody on that spot already: set down there a moment ago, or standing there all along
            private _fnc_taken = {
                params ["_at", "_who"];
                (_down findIf { ((_x select 1) distance2D _at) < 1 }) > -1
                    || {(_near findIf { _x != _who && {alive _x} && {isNull objectParent _x} && {(_x distance2D _at) < 1} && {abs (((getPosASL _x) select 2) - (_at select 2)) < 1.5} && {private _man = _x; (_down findIf { (_x select 0) == _man }) < 0} }) > -1}
            };
            // a crate or a gun of it that somebody has carried off since doesn't count
            private _reach = 5 + selectMax ([0] + ((_gone select { (_x distance2D _compositionPosition) < 100 }) apply { (_x distance2D _compositionPosition) + (sizeOf typeOf _x) / 2 }));
            private _crews = [];
            { if (_x isKindOf "AllVehicles" && {!(_x isKindOf "CAManBase")}) then { _crews append (crew _x) } } forEach _gone;
            private _near = nearestObjects [_compositionPosition, ["CAManBase"], _reach, true];
            { _near pushBackUnique _x } forEach _crews;
            private _down = [];
            private _letGo = [];
            {
                private _asl = getPosASL _x;
                private _inside = [_asl] call _fnc_inside;
                private _floor = [_asl] call _fnc_floor;
                // on or over a ruin, with nothing but the ground below it: its own guards, or men left in the air there. Not a
                // player, the men with one, the dead, nor somebody on the floor of a house or a wall beside it
                private _ground = getTerrainHeightASL _asl;
                private _onRuin = _ruins isNotEqualTo [] && {alive _x} && {!isPlayer _x} && {_inside || {!isPlayer leader _x}}
                    && {[_asl] call _fnc_onRuin}
                    && {_inside || {(_asl select 2) - _ground > 0.5} || {_x getVariable ["ALiVE_garrisonHeld", false]}}
                    && {(([_asl, _ruins] call _fnc_floor) select 2) - _ground < 0.3};
                // a tower that has been blown up can sink away under its guards, who are held where its floor was
                private _left = _ruins isNotEqualTo [] && {alive _x} && {!isPlayer _x} && {_x getVariable ["ALiVE_garrisonHeld", false]};
                if (_x in _crews || {_onRuin && {isNull objectParent _x}} || {(_inside || {_left}) && {isNull objectParent _x} && {((_asl select 2) - (_floor select 2)) > 0.5}}) then {
                    // beside the ruin, on the nearest clear ground
                    if (_onRuin) then {
                        private _free = [];
                        for "_out" from 2 to 14 do {
                            for "_i" from 0 to 11 do {
                                private _to = _asl getPos [_out, 30 * _i];
                                private _beside = [_to select 0, _to select 1, getTerrainHeightASL _to];
                                if (!surfaceIsWater _beside && {!([_beside] call _fnc_onRuin)} && {!([_beside, _x] call _fnc_taken)}
                                    && {[_beside vectorAdd [0.6, 0, 0], _beside] call _fnc_clear}
                                    // and no roof, rock or bridge over it
                                    && {((([_beside vectorAdd [0, 0, 8]] call _fnc_floor) select 2) - (_beside select 2)) < 0.3}) exitWith { _free = _beside };
                            };
                            if (_free isNotEqualTo []) exitWith {};
                        };
                        if (_free isNotEqualTo []) then { _floor = _free } else {
                            ["ALiVE Remove Composition - at %1: no clear ground within 14 m for a man on a ruin", mapGridPosition _compositionPosition] call ALiVE_fnc_dump;
                        };
                    };
                    // two men one above the other, or one over a man on the ground, end up side by side, where there is clear, level ground for it
                    if ([_floor, _x] call _fnc_taken) then {
                        private _free = [];
                        for "_i" from 0 to 7 do {
                            private _to = _asl getPos [1.3, 45 * _i];
                            private _beside = [[_to select 0, _to select 1, _asl select 2]] call _fnc_floor;
                            if (!surfaceIsWater _beside && {!([_beside] call _fnc_onRuin)} && {abs ((_beside select 2) - (_floor select 2)) < 0.7}
                                && {!([_beside, _x] call _fnc_taken)}
                                && {[_floor, _beside] call _fnc_clear}) exitWith { _free = _beside };
                        };
                        if (_free isNotEqualTo []) then { _floor = _free };
                    };
                    _down pushBack [_x, _floor, [[], _asl] select _onRuin];
                    _letGo pushBackUnique _x;
                };
                // held at a low post, behind sandbags that are going too
                if (_inside && {_x getVariable ["ALiVE_garrisonHeld", false]}) then { _letGo pushBackUnique _x };
            } forEach _near;
            // one drawn off, or still on his way up to a post there, would be put on it later, in the air. A post
            // is remembered after he has left it, so one held somewhere else by now, or long gone, is left alone. One thrown
            // off a tower by the blast lies further from his post, and is still held
            {
                private _spot = _x getVariable ["ALiVE_garrisonSpot", []];
                if (count _spot > 2 && {(_spot select 2) > 0.5} && {(_spot distance2D _compositionPosition) < _reach} && {(_x distance2D _spot) < (if (_x getVariable ["ALiVE_garrisonHeld", false]) then { [3, 25] select (_ruins isNotEqualTo [] && {((getPosATL _x) select 2) < 0.5}) } else { [150, 1e9] select ((_x getVariable ["ALiVE_garrisonWalk", 0]) isNotEqualTo 0) })} && {private _at = ATLToASL _spot; [_at] call _fnc_inside || {_ruins isNotEqualTo [] && {[_at] call _fnc_onRuin} && {(([_at, _ruins] call _fnc_floor) select 2) - (getTerrainHeightASL _at) < 0.3}}}) then { _letGo pushBackUnique _x };
                // and its guards on the ground, held or still on their way: they stayed held where the roadblock had been. They can
                // stand well outside it, so it goes by the roadblock their group guards, not by how far off they are
                if (_spot isNotEqualTo [] && {_x getVariable ["ALiVE_garrisonHeld", false] || {(_x getVariable ["ALiVE_garrisonWalk", 0]) isNotEqualTo 0}}
                    && {(group _x) getVariable ["ALiVE_garrisonPinAnyway", false]}
                    && {(((group _x) getVariable ["ALiVE_garrisonRoadblock", [-1e6, 0, 0]]) distance2D _compositionPosition) < _reach}) then { _letGo pushBackUnique _x };
            } forEach allUnits;

            // where each man is local: out of the gun, onto the ground, and no harm from the drop for the moment it takes
            private _fnc_land = {
                params ["_man", "_floor"];
                if (isNull _man) exitWith {};
                if (alive _man && {isDamageAllowed _man}) then {
                    _man allowDamage false;
                    [{ if (!isNull _this) then { _this allowDamage true } }, _man, 3] call CBA_fnc_waitAndExecute;
                };
                if (!isNull objectParent _man) then { moveOut _man };
                _man setPosASL _floor;
                _man setVelocity [0, 0, 0];
            };
            { if (local (_x select 0)) then { _x call _fnc_land } else { [_x, _fnc_land] remoteExecCall ["call", _x select 0] } } forEach _down;

            // Hidden first and deleted a second later. Deleted outright, the pieces stayed in the way for the AI: it went on
            // planning round walls that were gone, and nobody could walk off the spot, not even men who came there later.
            { _x hideObjectGlobal true } forEach _gone;
            [{ { deleteVehicle _x } forEach _this }, _gone, 1] call CBA_fnc_waitAndExecute;
            // Player Logistics keeps a record of a piece blown up or used by a player: out of its store now, or a save would
            // bring it back after a restart
            if (!isNil QMOD(SYS_LOGISTICS) && {!isNil "ALiVE_sys_logistics_STORE"}) then {
                {
                    if (!isNil {_x getVariable "ALiVE_sys_logistics_ID"} && {!([MOD(SYS_LOGISTICS), "keyTaken", _x] call ALiVE_fnc_logistics)}) then {
                        [MOD(SYS_LOGISTICS), "removeObject", [_x]] call ALiVE_fnc_logistics;
                    };
                } forEach _gone;
            };

            { if (local (_x select 0)) then { _x call _fnc_land } } forEach _down;
            _letGo = _letGo select { alive _x && {!isPlayer _x} };
            { _x setVariable ["ALiVE_garrisonSpot", nil] } forEach _letGo;
            if (_letGo isNotEqualTo [] && {!isNil "ALIVE_fnc_profileEntity"}) then { [objNull, "releaseGarrisonHold", _letGo] call ALIVE_fnc_profileEntity };
            // one told to stop on his post can stay stopped when let go, and a leader keeps his whole group there, whatever it is
            // ordered next. A leader is moved to where he stands, which ends that, and the others follow him. Men a player leads
            // are left to the player
            private _fnc_unstop = {
                params ["_man"];
                if (!alive _man || {currentCommand _man != "STOP"}) exitWith {};
                if (leader _man == _man) then { _man doMove (getPosATL _man) } else { _man doFollow (leader _man) };
            };
            // asked a second time: the order to follow, given just now, can be lost and the man still be on "stop" a moment later
            private _fnc_unstopAll = {
                params ["_men", "_fnc"];
                { if (local _x) then { [_x] call _fnc } else { [[_x], _fnc] remoteExecCall ["call", _x] } } forEach (_men select { alive _x && {!isPlayer leader _x} && {!(_x getVariable ["ALiVE_garrisonHeld", false])} });
            };
            [_letGo, _fnc_unstop] call _fnc_unstopAll;
            { [_fnc_unstopAll, [_letGo, _fnc_unstop], _x] call CBA_fnc_waitAndExecute } forEach [1.5, 4];
            // and again for anyone still up there: a man on another machine, or a gunner who got out a moment later. One who
            // has walked off since is left alone
            if (_down isNotEqualTo []) then {
                private _fnc_again = {
                    {
                        _x params ["_man", "_floor", "_ruin"];
                        if (!isNull _man && {!isPlayer _man} && {isNull objectParent _man}
                            && {((_man distance2D _floor) < 2.5 && {((getPosASL _man) select 2) - (_floor select 2) > 0.5})
                                || {_ruin isNotEqualTo [] && {(_man distance2D _ruin) < 1} && {(_floor distance2D _ruin) > 1.5}}}) then {
                            _man setPosASL _floor;
                        };
                    } forEach _this;
                };
                { [_fnc_again, _down, _x] call CBA_fnc_waitAndExecute } forEach [0.3, 1, 4];
            };
            if (_letGo isNotEqualTo [] || {_down isNotEqualTo []}) then {
                ["ALiVE Remove Composition - at %1: %2 man/men on it set down on the ground, %3 let go of their posts", mapGridPosition _compositionPosition, count _down, count _letGo] call ALiVE_fnc_dump;
            };
        };
        if (!isNull _dataHandler) then {deleteVehicle _dataHandler};
    };
} foreach _positions;

// The lists are read again here and changed in one step (#1362). Two removals at almost the same moment each worked on
// their own copy, and the later one wrote the other's entry back, so that roadblock stood there again after a load.
// New lists instead of deleting from the ones in use: another removal may be going through those right now, and would
// skip an entry when they got shorter
isNil {
    if (_removed isNotEqualTo [] && {!isNil QMOD(PCOMPOSITIONS)}) then {
        private _now = [MOD(PCOMPOSITIONS),"compositions",[[],[]]] call ALiVE_fnc_HashGet;
        private _data = _now param [1,[]];
        private _keptPositions = [];
        private _keptData = [];
        {
            // a place without data, as an older save can have, can't be built after a load: it goes too, so the lists stay in step
            private _entry = _data param [_forEachIndex,[]];
            if (_entry isNotEqualTo [] && {!(_x in _removed)}) then {
                _keptPositions pushBack _x;
                _keptData pushBack _entry;
            };
        } forEach (_now param [0,[]]);
        _now set [0,_keptPositions];
        _now set [1,_keptData];
    };

    if (!isNil "ALiVE_CIV_PLACEMENT_ROADBLOCKS") then {
        ALiVE_CIV_PLACEMENT_ROADBLOCKS = ALiVE_CIV_PLACEMENT_ROADBLOCKS select { _x distance _position >= _radius };
    };
};
