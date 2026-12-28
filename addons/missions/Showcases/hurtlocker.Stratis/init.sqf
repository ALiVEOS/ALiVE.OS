#ifndef execNow
#define execNow call compile preprocessfilelinenumbers
#endif

0 fadesound 0;

titleText ["The ALiVE Team presents...", "BLACK IN",9999];

sleep 1;

titleText ["A L i V E   |   H u r t   L o c k e r", "BLACK IN",9999];

sleep 5;

titleText ["
Stratis is reeling from a brutal insurgency campaign. After the war only small pockets of local militia survive. However, IED's litter the landscape, its your job to identify and disarm IEDs to ensure the safety of the civilian population. Beware local militia who control the towns and villages.
", "BLACK IN",9999];

sleep 15;

titleText ["
Orders are to recon the towns and villages across Stratis to determine threat. Clear all enemy within boundaries in order to regain control of the island. There is an extreme threat of IEDs, VB-IEDs and highly likely that militia have established roadblocks on roads leading into towns and villages. Some civilians still live there, so check your targets. Watch for explosive drones, and for ambushes near IEDs. You must disarm, disable or destroy all IEDs to make the island safe for them again. Your small team has transport support available from the local airfield.
", "BLACK IN",9999];

sleep 30;

titleText ["A L i V E   |   H u r t   L o c k e r", "BLACK IN",5];
15 fadesound 1;

_object = player;
_camx = getposATL _Object select 0;
_camy = getposATL _Object select 1;
_camz = getposATL _Object select 2;

_cam = "camera" CamCreate [_camx +100 ,_camy - 100,50];

_cam CamSetTarget _object;
_cam CameraEffect ["Internal","Back"];
_cam CamCommit 0;

_cam camsetpos [_camx -15 ,_camy + 15,3];
_cam CamCommit 10;

// disable AI slots
disabledAI = 1;

sleep 7;

_cam CameraEffect ["Terminate","Back"];
CamDestroy _cam;

// Tell the player where the tablets are: without one, Combat Support isn't in the ALiVE menu.
// Only the player who can use it: Support Access is First player only here, one player on each side
if (hasInterface && {call ALIVE_fnc_combatSupportIsOperator}) then {
    sleep 3;

    // two short messages: the side panel only has room for four lines under the title
    private _title = "<t size='1.5' color='#68a7b7' shadow='1'>HURT LOCKER</t><br/>";
    {
        ["openSideSmall", 0.4] call ALIVE_fnc_displayMenu;
        ["setSideSmallText", format ["%1<t>%2</t>", _title, _x]] call ALIVE_fnc_displayMenu;
        sleep 15;
    } forEach [
        "Transport helicopters are available. Take an ALiVE tablet from a support supply box at the start.",
        "With the tablet, press the ALiVE menu key (App key by default). Pick Commander Actions, then Combat Support."
    ];
};
