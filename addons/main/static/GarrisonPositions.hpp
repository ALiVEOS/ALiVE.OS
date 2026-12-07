/*
 * Garrison building defaults
 */

ALIVE_garrisonPositions = [] call ALIVE_fnc_hashCreate;
[ALIVE_garrisonPositions, "Land_Cargo_HQ_V1_F", [6,7,8]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions, "Land_Cargo_HQ_V2_F", [6,7,8]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions, "Land_Cargo_HQ_V3_F", [6,7,8]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions, "Land_Medevac_HQ_V1_F", [6,7,8]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions, "Land_Cargo_Tower_V3_F", [15,12,8]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions, "Land_Cargo_Tower_V2_F", [15,12,8]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions, "Land_Cargo_Tower_V1_F", [15,12,8]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions, "Land_Cargo_Patrol_V1_F", [1]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions, "Land_Cargo_Patrol_V2_F", [1]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions, "Land_Cargo_Patrol_V3_F", [1]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions, "Land_CarService_F", [2,5]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions, "Land_u_Barracks_V2_F", [36,37,35,34,32,33,40,44]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions, "Land_i_Barracks_V1_F", [36,37,35,34,32,33,40,44]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions, "Land_i_Barracks_V2_F", [36,37,35,34,32,33,40,44]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions, "Land_BagBunker_Small_F", [2,3]] call ALIVE_fnc_hashSet;
// towers with no building positions (#1194): seated on the measured platform spots in ALIVE_fnc_groupGarrison
[ALIVE_garrisonPositions, "Land_BagBunker_Tower_F", []] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions, "Land_HBarrierTower_F", []] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions, "Land_Fort_Watchtower", []] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions, "Land_Fort_Watchtower_EP1", []] call ALIVE_fnc_hashSet;

// APEX
[ALIVE_garrisonPositions,"Land_Barracks_01_dilapidated_F", [0,34,1,18,17,35,36,37,10,11,12,13,14,15,16,19,20,2,3,4,5,6,7,8,9,21,22,23,24,25,26,27,28,29,30,31,32]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_BagBunker_01_large_green_F", [1,3,5,0,11,12,6,4,2,7,8,9,10]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_BagBunker_01_small_green_F", [2,3]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_Cargo_House_V4_F", [1]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_Cargo_HQ_V4_F", [2,3,4,5,6,7,8,9,10,11,12,13]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_Cargo_Patrol_V4_F", [1,2]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_Cargo_Tower_V4_F", [0,5,3,4,6,7,17,1,16,12,13,15,1,2,8,9,10,11,14]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_PillboxBunker_01_big_F", [2,0,3,1,4,5]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_PillboxBunker_01_hex_F", [0,2,3,1,4]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_PillboxBunker_01_rectangle_F", [2,3,4]] call ALIVE_fnc_hashSet;

// VN
[ALIVE_garrisonPositions,"Land_vn_b_tower_01", [1]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_pillboxbunker_01_big_f", [1,4]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_pillboxbunker_02_hex_f", [6]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_guardtower_01_f", [1,2,4]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_guardtower_02_f", [1]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_guardtower_04_f", [0]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_bunker_small_01", [1,2]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_o_tower_03", [4]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_o_tower_02", [4]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_o_tower_01", [4]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_airport_01_controltower_f", [11,12,13]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_tropo_antenna_01", [2,8,3,4]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_guardhouse_01", [2,4]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_b_trench_bunker_04_01", [4,5,6]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_bunker_big_02", [6,7,10,13,14]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_tower_signal_01", [2]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_o_platform_06", [3]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_hut_tower_02", [1]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_hut_tower_01", [1]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_o_bunker_02", [2]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_o_shelter_01", [0]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_cave_04_01", [53,54,4,6,8,16,24,42,45]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_cave_04", [53,54,4,6,8,16,24,42,45]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_cave_03_01", [53,54,5,11,20,24,32,41,43]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_cave_03", [53,54,5,11,20,24,32,41,43]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_cave_02_01", [53,54,1,4,7,10,16,18,24,26,34,36,41]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_cave_02", [53,54,1,4,7,10,16,18,24,26,34,36,41]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_cave_01_01", [53,54,1,4,6,11,16,19,24,33,43,50]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_cave_05", [0,45,1,44,38,31,24,18,15,10]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_cave_06", [0,2,14,18]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_cave_07", [0,7,3]] call ALIVE_fnc_hashSet;
// Cam Lao Nam caves and bunkers garrisons never used (scan of the map, 2 Dec 2026). The cave is the same model as
// cave_01_01; the three SOG pillbox and sandbag bunkers take the lists of the Apex ones they copy. The rest have
// no picked seats yet, so the garrison uses every position the model carries.
[ALIVE_garrisonPositions,"Land_vn_cave_01", [53,54,1,4,6,11,16,19,24,33,43,50]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_pillboxbunker_01_hex_f", [0,2,3,1,4]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_pillboxbunker_01_rectangle_f", [2,3,4]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_bagbunker_01_small_green_f", [2,3]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_bunker_big_01", []] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_o_bunker_01", []] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_o_bunker_03", []] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_o_bunker_04", []] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_b_trench_bunker_01_01", []] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_b_trench_bunker_01_02", []] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_b_trench_bunker_01_03", []] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_b_trench_bunker_02_01", []] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_b_trench_bunker_02_02", []] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_b_trench_bunker_02_03", []] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_b_trench_bunker_02_04", []] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_b_trench_bunker_03_01", []] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_b_trench_bunker_03_02", []] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_b_trench_bunker_03_03", []] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_b_trench_bunker_03_04", []] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_b_trench_bunker_05_01", []] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_b_trench_bunker_05_02", []] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_b_trench_bunker_06_01", []] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_vn_b_trench_bunker_06_02", []] call ALIVE_fnc_hashSet;

// SPE
[ALIVE_garrisonPositions,"Land_SPE_Barn_01", [0,1,2,3,4,5,6,7,8]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_SPE_Manor_House_ruins", [0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_SPE_Corner_house_02_ruins", [0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_SPE_Corner_house_05_ruins", [0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_SPE_House_Arch_01_ruins", [0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_SPE_House_Big_04_ruins", [0,1,2,3,4,5,6,7,8,9,10]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_SPE_House_Small_01_ruins", [0,1,2,3,4,5]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_SPE_Church_BellTower_01", [0,1,2,3,4,5]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_SPE_Church_BellTower_02", [0,1,2,3,4,5,6,7]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_SPE_Church_BellTower_03", [0,1,2,3,4]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_SPE_Tent_01", [0,1,2,3,4]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_SPE_Tent_02", [0,1,2,3,4]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_SPE_Tent_03", [0,1,2,3,4]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_SPE_Abbaye_R_Tower", [0,1,2,3,4,5,6,7]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_SPE_Abbaye_R_Tower_Corner", [0,1,2,3,4,5,6,7]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_SPE_Abbaye_R_Tower_End", [0,1,2,3,4,5,6,7]] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_SPE_Church_Evroult_TallTower", [0,1,2,3,4,5]] call ALIVE_fnc_hashSet;

// Composition props used by the stock camp / outpost / Field HQ layouts
// (#887 follow-up: spawned compositions stand empty). Empty index list =
// no authored seats; the garrison logic uses engine buildingPos when the
// prop has them, else synthesises a ring of standing positions around it.
// Deliberately NOT listed: bag fences, H-barriers, razorwire, furniture -
// they would flood the sweep and seat AI on tables.
[ALIVE_garrisonPositions,"Land_TentDome_F", []] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_TentA_F", []] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"CamoNet_BLUFOR_open_F", []] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"CamoNet_OPFOR_open_F", []] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"CamoNet_INDP_open_F", []] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"CamoNet_BLUFOR_F", []] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"CamoNet_OPFOR_F", []] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"CamoNet_INDP_F", []] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"CamoNet_BLUFOR_big_F", []] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"CamoNet_OPFOR_big_F", []] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"CamoNet_INDP_big_F", []] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_BagBunker_Large_F", []] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_BagBunker_Tower_F", []] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_Cargo_House_V1_F", []] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_Cargo_House_V2_F", []] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_Cargo_House_V3_F", []] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_HBarrierTower_F", []] call ALIVE_fnc_hashSet;
[ALIVE_garrisonPositions,"Land_CncShelter_F", []] call ALIVE_fnc_hashSet;
