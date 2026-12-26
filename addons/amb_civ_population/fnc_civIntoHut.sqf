#include "\x\alive\addons\amb_civ_population\script_component.hpp"
SCRIPT(civIntoHut);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_civIntoHut

Description:
Takes a civilian who is standing under a raised hut up to his home inside it.

The AI can't climb into most huts on stilts. Sent home, a civilian stops on the ground under his
own floor (issue 1342: 2 of 81 got into the S.O.G. huts on Khe Sanh). He is only moved
to the hut his home is in, to the nearest covered position with nobody on it, and never where a player could see it.
A building with a covered storey below the floor over his head is an ordinary house, and he is left alone.

Parameters:
Object - Civilian, on foot
Array - His home position (the height is not used)

Returns:
Number - 0: not under a raised floor, 1: under one and still there, 2: moved up into his home

Examples:
(begin example)
private _result = [_unit, _homePosition] call ALIVE_fnc_civIntoHut;
(end)

See Also:
- <ALIVE_fnc_advciv_ambientLife>
- <ALIVE_fnc_cc_sleep>

Author:
Jman
---------------------------------------------------------------------------- */

// In one go: called from a script that can pause, a player could come into view between the check and the move
if (canSuspend) exitWith {
    private _call = _this;
    private _result = 0;
    isNil { _result = _call call ALIVE_fnc_civIntoHut };
    _result
};

params [["_unit", objNull, [objNull]], ["_home", [], [[]]]];

#define MAX_RISE 7
#define STOREY 1.5
#define FELL_WITHIN 60
#define SEEN_NEAR 100
#define SEEN_FAR 500
#define MAX_VIEWS 4

if (isNull _unit || {count _home < 2} || {!alive _unit} || {!isNull objectParent _unit}) exitWith { 0 };
// Detained, restrained, under a player's order, following a player or blacklisted: leave him be
if (_unit getVariable ["detained", false] || {_unit getVariable ["ALiVE_advciv_blacklist", false]}) exitWith { 0 };
if ((_unit getVariable ["ALiVE_advciv_state", ""]) == "ORDERED") exitWith { 0 };
if ((units group _unit) findIf { isPlayer _x } > -1) exitWith { 0 };
if (!isNil "ALiVE_fnc_advciv_isRestrained" && {[_unit] call ALiVE_fnc_advciv_isRestrained}) exitWith { 0 };
// he has to be on the ground itself, not on a floor
if ((getPosATL _unit) select 2 > 0.5) exitWith { 0 };

private _feet = getPosASL _unit;
private _over = lineIntersectsSurfaces [_feet vectorAdd [0, 0, 0.8], _feet vectorAdd [0, 0, MAX_RISE], _unit, objNull, true, 1, "GEOM", "NONE"];
if (_over isEqualTo []) exitWith { 0 };
private _hut = (_over select 0) select 2;
if (isNull _hut || {!(_hut isKindOf "House")}) exitWith { 0 };

// Its positions: on the floor over his head, or on a covered storey below that floor. Some hut floors are
// only 1 m up on a slope, so the floor he is under is the measure, not the height above the ground.
private _floor = ((_over select 0) select 0) select 2;
private _house = false;
private _his = false;
private _raised = [];
{
    private _spot = AGLToASL _x;
    private _rise = (_spot select 2) - _floor;
    // His hut if his home is any position off the ground in it, the open deck too. The river huts stand
    // over water, where ALiVE takes their open deck for an indoor position.
    if (_spot distance2D _home < 1.5 && {(_spot select 2) - (_feet select 2) > 0.7}) then { _his = true };
    if (_rise > -0.2) then {
        // covered in the same way as ALIVE_fnc_findIndoorHousePositions, which chose his home
        if (_rise < 2 && {lineIntersects [_spot vectorAdd [0, 0, 0.5], _spot vectorAdd [0, 0, 2.5], _unit]}) then { _raised pushBack _spot };
    } else {
        // a high ceiling counts too
        if (_rise < -STOREY && {lineIntersects [_spot vectorAdd [0, 0, 0.5], _spot vectorAdd [0, 0, 8], _unit]}) then { _house = true };
    };
} forEach (_hut buildingPos -1);
if (_house || {_raised isEqualTo []}) exitWith { 0 };

// Under a hut, but it isn't his
if (!_his) exitWith { 1 };

// A few hut floors don't hold a man at every position. Back on the ground within a minute of being moved:
// he fell, so that position isn't used for him again.
(_unit getVariable ["ALiVE_civIntoHut", [-1e6, [], []]]) params ["_movedAt", "_lastSpot", "_bad"];
if (time - _movedAt < FELL_WITHIN && {_lastSpot isNotEqualTo []}) then { _bad pushBackUnique _lastSpot };

// The position nearest his own that nobody is standing on
private _sorted = (_raised select { private _r = _x; (_bad findIf { _x distance _r < 0.3 }) < 0 }) apply { [_x distance2D _home, _x] };
_sorted sort true;
private _free = _sorted findIf {
    private _spot = _x select 1;
    ((ASLToAGL _spot) nearEntities ["CAManBase", 3]) findIf {
        _x != _unit && {_x distance2D _spot < 0.8} && {abs ((getPosASL _x select 2) - (_spot select 2)) < 1}
    } < 0
};
if (_free < 0) exitWith { _unit setVariable ["ALiVE_civIntoHut", [-1e6, [], _bad]]; 1 };
private _to = (_sorted select _free) select 1;

// Everyone who could see him: players (a dead one is still watching), the drones they fly, and Zeus, whose module ALiVE keeps at the camera
private _views = [];
{
    // the outside camera too, as metres back, to the side and up: which way he is looking isn't known
    _views pushBack [eyePos _x, vehicle _x, [[[3, 0, 1], [2, -2, 1], [2, 2, 1]], [[8, 0, 3], [15, 0, 5]]] select !isNull objectParent _x];
    { if (!isNull _x) then { _views pushBack [getPosASL _x, _x, []] } } forEach [getConnectedUAV _x, getAssignedCuratorLogic _x];
} forEach (allPlayers - entities "HeadlessClient_F");
_views = _views select { (_x select 0) vectorDistance _feet < SEEN_FAR };

// Never while one of them is near, wherever he is looking. Further off, never if any part of the man, where he is now
// or where he would be, is in a clear line from there or from the camera behind the player.
// One point at eye height missed 4 in 10 of the places he could be seen from. Each viewer costs about 0.8 ms, so with
// more than MAX_VIEWS of them about he simply waits.
if (count _views > MAX_VIEWS || {(_views findIf { (_x select 0) vectorDistance _feet < SEEN_NEAR }) > -1}) exitWith { 1 };
private _seen = _views findIf {
    _x params ["_eye", "_body", "_cameras"];
    private _dir = _eye getDir _feet;
    private _ahead = [sin _dir, cos _dir, 0];
    private _right = [cos _dir, -sin _dir, 0];
    private _middle = [];
    { private _place = _x; { _middle pushBack (_place vectorAdd [0, 0, _x]) } forEach [0.3, 0.9, 1.6] } forEach [_feet, _to];
    private _across = _right vectorMultiply 0.22;
    private _sides = (_middle apply { _x vectorAdd _across }) + (_middle apply { _x vectorDiff _across });
    private _clear = {
        params ["_from", "_point"];
        !terrainIntersectASL [_from, _point]
        && {(lineIntersectsSurfaces [_from, _point, _body, _unit, true, 1, "VIEW", "NONE"]) isEqualTo []}
    };
    // the eyes look for his middle and both shoulders, the cameras only for his middle
    ((_middle + _sides) findIf { [_eye, _x] call _clear }) > -1
    || {(_cameras findIf {
        _x params ["_back", "_side", "_up"];
        private _camera = (_eye vectorDiff (_ahead vectorMultiply _back)) vectorAdd (_right vectorMultiply _side) vectorAdd [0, 0, _up];
        (_middle findIf { [_camera, _x] call _clear }) > -1
    }) > -1}
};
if (_seen > -1) exitWith { 1 };

doStop _unit;
_unit setVelocity [0, 0, 0];
_unit setPosASL _to;
_unit setVariable ["ALiVE_civIntoHut", [time, _to, _bad]];
2
