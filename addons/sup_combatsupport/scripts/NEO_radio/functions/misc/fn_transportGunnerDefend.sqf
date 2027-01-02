/*
    NEO_fnc_transportGunnerDefend
    #530: let a transport's turret door gunners return fire while the AI pilot keeps flying
    its route uninterrupted.

    Measured on the rig (a Ghost Hawk past 8 riflemen 300 m off its track, 11 Oct): door
    gunners only fire while they are in the PILOT's group. Moved into a group of their own
    (the first version of this) they never fired once, even at COMBAT/RED with the enemy
    known. They are also silenced by combat mode BLUE, and by TARGET switched off on the
    pilot, who leads the group. What works and keeps the pilot calm: the crew stays one
    CARELESS group with combat mode YELLOW, only the pilot's AUTOCOMBAT is off, and a light
    loop shows the gunners the nearest hostile and orders the shot (unaided, a helicopter
    crew barely spots infantry: nothing known after 30 s hovering 300 m away). Run as the
    FSM sets the crew up, that fired 48 rounds and hit 4 of 8 men on a fly-past with the
    route unchanged, and the pilot stayed CARELESS hovering under fire. Only men in armed
    turrets count as gunners: a copilot's seat is a turret too.

    A ground transport (#690) uses this too, and there the CARELESS gunner doesn't always carry over: a Marshall driving
    past a rifleman 150 m off its way never fired its guns (12 of 12 drives, #1394), though its gunner knew him and had him
    as his target. With the gunners alone set to AWARE it did, and the driver, still CARELESS, kept to the way. Tracked
    vehicles and roof guns fire at CARELESS as well, and go on firing at combat mode BLUE, so in Hold fire and while the
    crew works on a mine the gunners' FIREWEAPON is off.

    Params: 0: _chopper <OBJECT> - the transport
    Server-side only (the Combat Support transport crew is server-local).
    Author: Jman
*/

params ["_chopper"];
if (!isServer) exitWith {};
if (isNull _chopper) exitWith {};

private _grp = group driver _chopper;
private _gunners = ((allTurrets _chopper) select { (_chopper weaponsTurret _x) isNotEqualTo [] }) apply { _chopper turretUnit _x } select {
    !isNull _x && {_x != driver _chopper} && {!isPlayer _x}
};
if (_gunners isEqualTo []) exitWith {}; // unarmed transport - nothing to do
_chopper setVariable ["NEO_radioGunnerDefendArmed", true, true];

// targeting back on for the whole crew (the FSM's init switches it off), the pilot kept from
// escalating to COMBAT (that is what makes an AI helicopter hover or break off)
{ _x enableAI "TARGET"; _x enableAI "AUTOTARGET" } forEach (crew _chopper select {!isPlayer _x});
(driver _chopper) disableAI "AUTOCOMBAT";
// default the master switch on; the tablet ROE combo (fn_setROE) flips it to hold
_chopper setVariable ["NEO_radioGunnerDefendOn", true, true];
_grp setCombatMode "YELLOW";
// a crew's leader, the driver, can order his own vehicle to attack what he sees; then it no longer drives where it is sent,
// and its guns stay silent (#1394). The gunners get their targets from the loop below
if (_chopper isKindOf "LandVehicle") then { _grp enableAttack false };

// engagement loop: pick the nearest hostile with line of sight and put the gunners onto it
[_chopper] spawn {
    params ["_chopper"];
    private _last = grpNull; // the crew's group, a ground transport's only
    private _fnc_mayFire = {
        params ["_man", "_may"];
        // remembered on him, as the feature itself can only be read where he is local. Told again each time round while he
        // is held, in case he was handed to another machine, and once when it's over
        if (_may && {!(_man getVariable ["NEO_gunnerHeld", false])}) exitWith {};
        if (_may isEqualTo (_man getVariable ["NEO_gunnerHeld", false])) then { _man setVariable ["NEO_gunnerHeld", !_may, true] };
        private _do = ["disableAI", "enableAI"] select _may;
        if (local _man) then { if (_may) then { _man enableAI "FIREWEAPON" } else { _man disableAI "FIREWEAPON" } } else { [_man, "FIREWEAPON"] remoteExecCall [_do, _man] };
    };
    while { alive _chopper && {alive driver _chopper} } do {
        private _grp = group driver _chopper;
        private _gside = side _grp;
        private _gunners = ((allTurrets _chopper) select { (_chopper weaponsTurret _x) isNotEqualTo [] }) apply { _chopper turretUnit _x } select {
            alive _x && {_x != driver _chopper} && {!isPlayer _x}
        };
        if (_gunners isEqualTo []) exitWith {};
        private _fire = (_chopper getVariable ["NEO_radioGunnerDefendOn", true]) && {!(_chopper getVariable ["NEO_groundDefendPaused", false])};
        // AWARE while they may fire, CARELESS again while they may not: an AWARE gunner also picks targets by himself.
        // Set where the gunner is local, as a mission can keep the crew on a headless client
        if (_chopper isKindOf "LandVehicle") then {
            {
                private _careless = combatBehaviour _x == "CARELESS";
                if (_careless isEqualTo _fire) then {
                    private _to = ["CARELESS", "AWARE"] select _fire;
                    if (local _x) then { _x setCombatBehaviour _to } else { [_x, _to] remoteExecCall ["setCombatBehaviour", _x] };
                };
            } forEach _gunners;
            // neither CARELESS nor combat mode BLUE stops a gun that had been ordered onto a target, so its gunner can't fire
            // at all for as long as that lasts. The others of the crew can: one may have left the gunner's seat meanwhile
            { [_x, _fire || {!(_x in _gunners)}] call _fnc_mayFire } forEach (units _grp select { !isPlayer _x });
            _last = _grp;
        };
        private _t = objNull;
        private _td = 1e9;
        {
            if (alive _x && {side _x != _gside} && {side _x != civilian}
                && {(_gside getFriend (side _x)) < 0.6} && {(_x distance _chopper) < _td}
                && {lineIntersectsSurfaces [eyePos _chopper, aimPos _x, _chopper, _x] isEqualTo []}) then {
                _td = _x distance _chopper;
                _t = _x;
            };
        } forEach (_chopper nearEntities [["Man","Car","Tank","Air","Ship"], 800]);

        // a ground transport (#690) holds fire while its crew deals with an IED or mine
        if (!isNull _t && {_fire}) then {
            // given where the gunner is local, as above
            if (local _grp) then { _grp reveal [_t, 4] } else { [_grp, [_t, 4]] remoteExecCall ["reveal", _grp] };
            { if (local _x) then { _x doTarget _t; _x doFire _t } else { [_x, _t] remoteExecCall ["doTarget", _x]; [_x, _t] remoteExecCall ["doFire", _x] } } forEach _gunners;
        };
        sleep 2.5;
    };
    // it ends with the driver or the gunners: whoever is left may fire again
    { [_x, true] call _fnc_mayFire } forEach units _last;
};
