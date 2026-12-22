/*
 * One-way strike drones from add-ons: fixed-wing drones (Shahed, FP-1 and the like) that fly to a target and blow up on it.
 *
 * The Military AI Commander's Strike Drones pick from these when Drone Class is blank: a type of the commander's own
 * faction, then of its side, then the side's vanilla fixed-wing UAV (ALIVE_fnc_OPCOMstrikeDrone).
 * Quadcopters don't belong here: those are the IED module's and the commanders' FPV drones.
 *
 * Key: a vehicle class. Any class that inherits from it counts too, so an add-on's base class is enough.
 * Value: variables kept on the drone while it flies, [name, value] each. They turn the add-on's own warhead and flight
 * scripts off, or it would steer itself or blow up twice. [] when the add-on has none.
 *
 * Left out, as they always blow up when shot down and it can't be turned off: MQ-4A/Ababil-3 (Workshop 2993027556)
 * and Switchblade (2797736391). A mission maker can still name one in Drone Class.
 *
 * A mission adds its own in init.sqf, after ALiVE has started:
 *     ALiVE_strikeDroneTypes set ["MY_Shahed_Base", []];
 */

ALiVE_strikeDroneTypes = createHashMapFromArray [
    // 3CB Factions
    ["UK3CB_Shahed_base",       []],
    // Geran-2 & Shahed-136 (3018590213) with its jet Shahed-238, and Shahed-136 (Fixed) (3713237958)
    ["shahed_base_F",           [["shahed_done", true], ["shahed_launchUntil", 1e10]]],
    ["shahed_238_base",         [["shahed_done", true], ["shahed_launchUntil", 1e10]]],
    // FirePoint FP-1/FP-2 (3697138380)
    ["fp1_base_F",              []],
    ["FRTZ_FP2_UAV",            [["FRTZ_FP2_detonated", true]]],
    // Geran-5 (3788802944); its _Autonomous classes fly themselves and are not listed
    ["geran5_manual_base_F",    [["geran5_warheadDetonated", true]]],
    // Morok (3851645399)
    ["KBA_MRK_O_Airborne",      [["MRK_onRail", true]]],
    ["KBA_MRK_B_Airborne",      [["MRK_onRail", true]]],
    ["KBA_MRK_I_Airborne",      [["MRK_onRail", true]]],
    // FP-1 by Banderlog (3851868591)
    ["liutiy_kamikaze_uav",     [["liutiy_ap", false], ["liutiy_armTime", 1e10]]],
    // Geran-2 & 3 (3841555581)
    ["GDT_Geran2_F",            [["GLR_onRamp", true]]],
    // Gerbera (3618402081), Molniya (3687474225)
    ["gerbera_base_F",          []],
    ["molniya_base_F",          []],
    // UAV-290 (3782361160)
    ["uav290_base_F",           [["uav290_warheadDetonated", true]]]
];

// Made for players to place and fly, and never used by ALiVE, not even when named in Drone Class:
// Geran 4 Seeker (3779340690) and Geran-4 Seeker (3848654730)
ALiVE_strikeDroneRefused = ["geran_uav_o", "geran_uav_b", "geran_uav_i", "G4T_SeekerUAV_Base_F", "G4Test_SideRamp_Base_F"];
