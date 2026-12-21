/*
 * Gunships: aircraft whose guns fire out of the side, so they work a target by circling it
 * (left-hand, guns on the inside of the turn) rather than by diving at it.
 *
 * Combat Support CAS (loiter task) and the Air Commander's CAS sorties fly any aircraft listed
 * here on a gunship orbit, with ALiVE_fnc_gunshipStation aiming and firing its side guns.
 *
 * Key: a vehicle class (upper case). Any class that inherits from it counts too.
 * Value: [orbit height above the ground (m), orbit radius (m), search radius round the target (m)]
 *
 * A fourth value, true, is for a type whose side guns have been tested with it: it circles on Attack and on Search and
 * Destroy as well, its guns are aimed with the lead they need, and it is put on its stand from the air at the end. A type
 * without it circles on Loiter only, and attacks and flies home like any other plane.
 *
 * The armed Blackfish is left out: in tests it hovered near the target instead of circling it, so it
 * keeps its usual attack runs.
 *
 * A mission adds its own in init.sqf, after ALiVE has started:
 *     ALiVE_gunshipTypes set [toUpper "MY_Gunship_F", [800, 1000, 300]];
 */

ALiVE_gunshipTypes = createHashMapFromArray [
    // USAF Mod AC-130U Spooky II (USAF AC-130 add-on)
    ["USAF_AC130U",                 [900, 1200, 400, true]],
    // 3CB Factions AC-47 Spooky
    ["UK3CB_B_AC47_HIDF",           [500, 700, 300]],
    ["UK3CB_KRG_B_AC47",            [500, 700, 300]],
    ["UK3CB_KRG_I_AC47",            [500, 700, 300]],
    ["UK3CB_KRG_O_AC47",            [500, 700, 300]],
    ["UK3CB_TKA_B_AC47",            [500, 700, 300]],
    ["UK3CB_TKA_I_AC47",            [500, 700, 300]],
    ["UK3CB_TKA_O_AC47",            [500, 700, 300]],
    // CUP AC-47 Spooky
    ["CUP_B_AC47_SPOOKY_USA",       [500, 700, 300]],
    // S.O.G. Nickel Steel AC-119K
    ["VNX_B_AIR_AC119_01_01",       [600, 900, 300]],
    ["VNX_I_AIR_AC119_01_01",       [600, 900, 300]]
];
