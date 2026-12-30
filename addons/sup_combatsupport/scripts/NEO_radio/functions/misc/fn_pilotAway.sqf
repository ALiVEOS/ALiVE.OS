/*
    NEO_fnc_pilotAway
    #1409: true while a Combat Support aircraft's own pilot is out of the seat because of somebody else's AI, and until the pilot
    has its order again. The aircraft counts as "ready" in that moment, so the order scripts took it for arrived and went on to
    land it far from the place. ALiVE_fnc_unitReadyRemote asks this for the aircraft NEO_fnc_pilotSeatWatch looks after.
    Params: [aircraft]
    Author: Jman
*/
params ["_veh"];
(_veh getVariable ["NEO_pilotHold", false]) || {
    (_veh getVariable ["NEO_pilotSeat", []]) params [["_pilot", objNull], ["_own", []], ["_grp", grpNull], ["_failed", false]];
    // a pilot who can't come back, or didn't get in: whoever is flying is taken as before
    !_failed && {alive _pilot} && {driver _veh != _pilot} && {!isPlayer _pilot} && {lifeState _pilot != "INCAPACITATED"}
    && {(_pilot distance _veh) <= 60} && {!isNull ([_veh, _own, _grp] call NEO_fnc_driverStranger)}
}
