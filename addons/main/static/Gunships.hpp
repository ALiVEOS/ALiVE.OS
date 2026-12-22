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
 * Destroy as well, its guns are aimed with the lead they need, and it is put on its stand from the air at the end.
 * "home" puts it on its stand from the air at the end and nothing more. A type without either circles on Loiter only,
 * and attacks and flies home like any other plane.
 *
 * The armed Blackfish is left out: in tests it hovered near the target instead of circling it, so it
 * keeps its usual attack runs.
 *
 * A fifth value is for a type whose guns are the pilot's and fixed out of its left side: how far below the wing they point,
 * in degrees. The pilot fires them when the turn brings them onto an enemy, on Loiter, Attack and Search and Destroy.
 *
 * A mission adds its own in init.sqf, after ALiVE has started:
 *     ALiVE_gunshipTypes set [toUpper "MY_Gunship_F", [800, 1000, 300]];
 */

ALiVE_gunshipTypes = createHashMapFromArray [
    // USAF Mod AC-130U Spooky II (USAF AC-130 add-on)
    ["USAF_AC130U",                 [900, 1200, 400, true]],
    // 3CB Factions AC-47 Spooky
    ["UK3CB_B_AC47_HIDF",           [500, 700, 300, "home"]],
    ["UK3CB_KRG_B_AC47",            [500, 700, 300, "home"]],
    ["UK3CB_KRG_I_AC47",            [500, 700, 300, "home"]],
    ["UK3CB_KRG_O_AC47",            [500, 700, 300, "home"]],
    ["UK3CB_TKA_B_AC47",            [500, 700, 300, "home"]],
    ["UK3CB_TKA_I_AC47",            [500, 700, 300, "home"]],
    ["UK3CB_TKA_O_AC47",            [500, 700, 300, "home"]],
    // CUP AC-47 Spooky: its miniguns are the pilot's, fixed out of the left side 12 degrees below the wing. From about
    // 600 m up and 700 m out they cross the target on the turn
    ["CUP_B_AC47_SPOOKY_USA",       [600, 700, 300, "home", 12]],
    // S.O.G. Nickel Steel AC-119K: its gunners only line up with the aiming the AC-130U has (the game's own aim check
    // never passes for its GAU-2 pods), and it comes home the same way
    ["VNX_B_AIR_AC119_01_01",       [600, 900, 300, true]],
    ["VNX_I_AIR_AC119_01_01",       [600, 900, 300, true]]
];
