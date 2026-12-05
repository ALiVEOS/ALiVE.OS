/*
    Author: Jman
    Date: 04/12/2026

    Description:
        Nobody is left shut in a landing craft (Jman, UTST3, 4 Dec: killed on the beach, respawned on a squadmate and
        found in an empty LCVP with the ramp up and no way out). Checked every second, whatever put the unit there (the
        respawn menu moves the new unit to the chosen squadmate after the Respawn event, so a one-off check can miss it):
        - on foot in a craft's hold with the ramp up for 5 s: seated in it at the ship, put ashore anywhere else
          (a mission craft the server has beached, ramp down, never counts: in UTST6 a player who got out by hand
          there was read as shut in, so the client's ramp phase is not trusted alone)
        - seated for 5 s in a mission craft that is closing its ramp or heading back out from the beach (its UTAH_state):
          put ashore. A craft running in or waiting at its mooring is left alone.
        Both go through utah_fnc_boardBoat, which puts them beside a squadmate on land, a rally point, or the beachhead.

    Parameter(s):
        0: OBJECT - a unit to watch until it dies (a NUC test stand-in); objNull (default) watches the player, through
           every respawn

    Returns:
        nothing
*/

params [["_who", objNull, [objNull]]];

private _fixed = !isNull _who;
private _since = -1;
while { !_fixed || {alive _who} } do {
    sleep 1;
    private _u = [player, _who] select _fixed;
    private _craft = objNull;
    if (alive _u && {local _u}) then {
        if (isNull objectParent _u) then {
            {
                private _rel = _x worldToModel (ASLToAGL getPosASL _u);
                (boundingBoxReal _x) params ["_lo", "_hi"];
                if ((_rel select 0) > (_lo select 0) && {(_rel select 0) < (_hi select 0)} && {(_rel select 1) > (_lo select 1)} && {(_rel select 1) < (_hi select 1)}
                    && {(_rel select 2) > (_lo select 2)} && {(_rel select 2) < (_hi select 2)} && {(_x doorPhase "ramp_rotate") < 0.5}
                    && {!((_x getVariable ["UTAH_state", ""]) in ["ramp", "beached"])}) exitWith { _craft = _x };
            } forEach ((_u nearEntities [["Ship"], 12]) select { getArray (configOf _x >> "cargoDoors") isNotEqualTo [] });
        } else {
            private _v = objectParent _u;
            // only a mission craft closing its ramp or heading back out (UTAH_state from the server's craft loop)
            if (_v isKindOf "Ship" && {(_v getVariable ["UTAH_state", ""]) in ["closing", "returning"]}) then { _craft = _v };
        };
    };
    if (isNull _craft) then { _since = -1 } else {
        if (_since < 0) then { _since = time };
        if (time - _since >= 5) then {
            _since = -1;
            [_u, _craft] call utah_fnc_boardBoat;
        };
    };
};
