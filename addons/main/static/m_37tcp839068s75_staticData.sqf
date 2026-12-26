// ALiVE 3 index v3.1, made 2026-12-02 by the ALiVE web indexer, building positions measured
private["_worldName"];

_worldName = tolower(worldName);

["SETTING UP MAP: m_37tcp839068s75 (ALiVE 3 index v3.1, 2026-12-02)"] call ALiVE_fnc_dump;

ALiVE_indexVersion = ["3.1", "2026-12-02", "web", true];

ALIVE_Indexing_Blacklist = [];
ALIVE_militaryBuildingTypes = [];
ALIVE_militaryParkingBuildingTypes = [];
ALIVE_militarySupplyBuildingTypes = [];
ALIVE_militaryHQBuildingTypes = [];
ALIVE_militaryFieldworkBuildingTypes = [];
ALIVE_airBuildingTypes = [];
ALIVE_militaryAirBuildingTypes = [];
ALIVE_civilianAirBuildingTypes = [];
ALiVE_HeliBuildingTypes = [];
ALIVE_militaryHeliBuildingTypes = [];
ALIVE_civilianHeliBuildingTypes = [];
ALIVE_civilianSettlementBuildingTypes = [];
ALIVE_civilianHQBuildingTypes = [];
ALIVE_civilianPopulationBuildingTypes = [];
ALIVE_civilianPowerBuildingTypes = [];
ALIVE_civilianCommsBuildingTypes = [];
ALIVE_civilianMarineBuildingTypes = [];
ALIVE_civilianRailBuildingTypes = [];
ALIVE_civilianFuelBuildingTypes = [];
ALIVE_civilianConstructionBuildingTypes = [];

ALiVE_mapCompositionType = "Woodland";

 if (tolower(_worldName) == "m_37tcp839068s75") then {
    ALIVE_Indexing_Blacklist = ALIVE_Indexing_Blacklist + [
        "a3\characters_f\footstep_r.p3d",
        "a3\data_f\particleeffects\shard\shard2.p3d",
        "a3\data_f\particleeffects\wallpart\wallpart2.p3d",
        "a3\props_f_decade\civilian\camping\lantern_01_f.p3d",
        "a3\props_f_decade\military\decorative\battlefieldcross_01_f.p3d",
        "a3\props_f_enoch\military\camps\tentlamp_01_standing_f.p3d",
        "a3\props_f_jets\military\trolley\proxies\prop_missile_aa_08_f.p3d",
        "a3\roads_f\roads_new\city_w10_l9_5.p3d",
        "a3\roads_f\roads_new\path_w7_a0_802_r500.p3d",
        "a3\roads_f\roads_new\path_w7_a4_211_r200.p3d",
        "a3\roads_f\roads_new\path_w7_a63_503_r12.p3d",
        "a3\roads_f\roads_new\path_w7_a7_443_r97.p3d",
        "a3\roads_f\roads_new\path_w7_a9_549_r42.p3d",
        "a3\roads_f\roads_new\path_w7_l7_term.p3d",
        "a3\structures_f\data\doorlocks\planks_2.p3d",
        "a3\structures_f\data\doorlocks\sandbags_1.p3d",
        "a3\structures_f_enoch\furniture\school_equipment\basketball_korb.p3d",
        "a3\structures_f_enoch\industrial\houses\waterstation_01_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\power\powerstation_01_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\smokestacks\smokestack_01_ruins_f.p3d",
        "a3\weapons_f\ammo\stone_2.p3d",
        "a3\weapons_f_destroyer\ammo\missile_cruise_01_f.p3d",
        "a3\weapons_f_exp\launchers\rpg7\rocket_rpg7_item.p3d",
        "a3\weapons_f_orange\ammo\bombcluster_02_cap_f.p3d",
        "a3\weapons_f_orange\ammo\bombcluster_02_f.p3d",
        "a3\weapons_f_orange\ammo\leaflet_05_west_f.p3d",
        "a3\weapons_f_orange\explosives\bombcluster_02_uxo1_f.p3d",
        "a3\weapons_f_sams\ammo\bomb_05_f_fly.p3d",
        "a3\weapons_f_tank\launchers\vorona\vorona_tube_heat.p3d",
        "aim_asrpobjs\safe.p3d",
        "gm\gm_weapons\gm_cannons\gm_122mm_2a18\gm_122mm_case.p3d",
        "rhsafrf\addons\rhs_c_heavyweapons\rhs_casing_122mm.p3d",
        "rhsafrf\addons\rhs_mi28\rhs_mi28_wreck.p3d",
        "rhsafrf\addons\rhs_t72\rhs_t90am_destturret.p3d",
        "rhsafrf\addons\rhs_weapons\crates\rhs_3ya40_1_single.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\kinder\rhs_fence_02_gate_01.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\metal\rhs_fence_03_pole_01.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_01\rhs_fence_type_01_red_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_01\rhs_fence_type_01_red_pole.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_brown_door.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_03\rhs_fence_type_03_blue_worn_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_03\rhs_fence_type_03_gray_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_03\rhs_fence_type_03_gray_3x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_03\rhs_fence_type_03_gray_worn_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_03\rhs_fence_type_03_gray_worn_3x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_04\rhs_fence_type_04_brown_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_05\rhs_fence_type_05_blue_1x_02.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_05\rhs_fence_type_05_blue_2x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_05\rhs_fence_type_05_gray_2x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_06\rhs_fence_type_06_red_door.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_08\rhs_fence_type_08_01_1x_02.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_08\rhs_fence_type_08_01_1x_03.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_08\rhs_fence_type_08_01_3x_01.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_08\rhs_fence_type_08_01_3x_02.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_08\rhs_fence_type_08_02_1x_01.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_08\rhs_fence_type_08_02_1x_02.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_08\rhs_fence_type_08_02_1x_03.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_08\rhs_fence_type_08_02_1x_04.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_08\rhs_fence_type_08_02_1x_05.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_08\rhs_fence_type_08_02_1x_06.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_09\rhs_fence_type_09_1x_01.p3d",
        "rhsterracore\addons\rhs_structures_misc\furniture\rhs_matress_folded.p3d",
        "rhsterracore\addons\rhs_structures_misc\playground\rhs_playground_20.p3d",
        "rhsterracore\addons\rhs_structures_misc\walls\square\rhs_wall_cnc_08_x3_01.p3d",
        "rhsterracore\addons\rhs_structures_misc\walls\squarebig\rhs_wall_cnc_10_x3_01.p3d",
        "roadbarrier\roadbarrier_bag_curve.p3d",
        "roadbarrier\roadbarrier_bag_long.p3d",
        "roadbarrier\roadbarrier_block_pillbox.p3d",
        "roadbarrier\roadbarrier_block_single.p3d",
        "x\peer_trenches\addons\vehicles\data\trenches\straight\trench_straight.p3d",
        "x\peer_trenches\addons\vehicles\data\utils\floor.p3d"
    ];

    ALIVE_militaryBuildingTypes = ALIVE_militaryBuildingTypes + [
        "a3\structures_f\mil\radar\radar_small_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\police\policestation_01_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_04_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_04_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\sawmills\sawmill_01_illuminati_tower_f.p3d",
        "a3\structures_f_enoch\military\barracks\barracks_03_ruins_f.p3d",
        "a3\structures_f_enoch\military\barracks\barracks_04_f.p3d",
        "a3\structures_f_enoch\military\barracks\barracks_04_ruins_f.p3d",
        "a3\structures_f_enoch\military\barracks\barracks_05_ruins_f.p3d",
        "a3\structures_f_enoch\military\barracks\barracks_06_ruins_f.p3d",
        "a3\structures_f_enoch\military\barracks\controltower_01_ruins_f.p3d",
        "a3\structures_f_enoch\military\barracks\guardhouse_02_f.p3d",
        "a3\structures_f_enoch\military\barracks\guardhouse_02_ruins_f.p3d",
        "a3\structures_f_enoch\military\barracks\guardhouse_03_f.p3d",
        "a3\structures_f_enoch\military\barracks\guardhouse_03_gate_f.p3d",
        "a3\structures_f_enoch\military\barracks\guardhouse_03_ruins_f.p3d",
        "a3\structures_f_enoch\military\radar\mobileradar_01_radar_f.p3d",
        "a3\structures_f_enoch\military\radar\radar_01_cooler_f.p3d",
        "a3\structures_f_enoch\military\radar\radar_01_hq_f.p3d",
        "a3\structures_f_enoch\military\radar\radar_01_hq_ruins_f.p3d",
        "a3\structures_f_enoch\military\radar\radar_01_kitchen_f.p3d",
        "a3\structures_f_exp\industrial\surfacemine_01\sm_01_shed_unfinished_f.p3d",
        "a3\structures_f_exp\military\fortifications\bagbunker_01_small_green_f.p3d"
    ];

    ALIVE_militaryParkingBuildingTypes = ALIVE_militaryParkingBuildingTypes + [
        "a3\structures_f_enoch\industrial\farms\barn_04_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_f.p3d",
        "a3\structures_f_enoch\military\radar\radar_01_hq_f.p3d"
    ];

    ALIVE_militarySupplyBuildingTypes = ALIVE_militarySupplyBuildingTypes + [
        "a3\structures_f_enoch\industrial\farms\barn_04_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_f.p3d",
        "a3\structures_f_enoch\military\radar\radar_01_hq_f.p3d",
        "a3\structures_f_exp\industrial\surfacemine_01\sm_01_shed_unfinished_f.p3d",
        "a3\structures_f_exp\military\fortifications\bagbunker_01_small_green_f.p3d"
    ];

    ALIVE_militaryHQBuildingTypes = ALIVE_militaryHQBuildingTypes + [
        "a3\structures_f_enoch\military\radar\radar_01_hq_f.p3d"
    ];

    ALIVE_militaryFieldworkBuildingTypes = ALIVE_militaryFieldworkBuildingTypes + [
        "a3\structures_f_exp\military\fortifications\bagbunker_01_small_green_f.p3d"
    ];

    ALIVE_civilianSettlementBuildingTypes = ALIVE_civilianSettlementBuildingTypes + [
        "a3\props_f_enoch\civilian\forest\feedshack_01_f.p3d",
        "a3\structures_f\households\addons\i_garage_v2_f.p3d",
        "a3\structures_f\households\slum\cargo_house_slum_f.p3d",
        "a3\structures_f\ind\shed\i_shed_ind_f.p3d",
        "a3\structures_f\ind\shed\u_shed_ind_f.p3d",
        "a3\structures_f_argo\civilian\house_big02\house_big_02_b_pink_ruins_f.p3d",
        "a3\structures_f_argo\civilian\house_big02\house_big_02_b_yellow_ruins_f.p3d",
        "a3\structures_f_argo\civilian\house_small01\house_small_01_b_yellow_ruins_f.p3d",
        "a3\structures_f_argo\civilian\house_small02\house_small_02_b_blue_ruins_f.p3d",
        "a3\structures_f_argo\industrial\agriculture\barn_01_grey_f.p3d",
        "a3\structures_f_enoch\civilian\camps\camp_house_01_brown_f.p3d",
        "a3\structures_f_enoch\civilian\camps\camp_house_01_brown_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\camps\caravan_01_rust_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1b01_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w02_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w03_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w04_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w05_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w06_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w07_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w08_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w10_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w11_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w12_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w13_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w13_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2b01_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2b02_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2b03_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2b04_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2w02_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2w02_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2w04_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2w05_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\medical\healthcenter_01_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\police\policestation_01_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_09_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_10_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_10_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_11_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_12_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_12_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_13_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_14_ruins_f.p3d",
        "a3\structures_f_enoch\commercial\villagestore_01\villagestore_01_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\cementworks\cementworks_01_brick_f.p3d",
        "a3\structures_f_enoch\industrial\cementworks\cementworks_01_grey_f.p3d",
        "a3\structures_f_enoch\industrial\coalplant_01\coalplant_01_loadinghouse_f.p3d",
        "a3\structures_f_enoch\industrial\coalplant_01\coalplant_01_mainbuilding_f.p3d",
        "a3\structures_f_enoch\industrial\dieselpowerplant_01\dpp_01_mainfactory_old_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_03_large_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_03_large_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_03_small_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_04_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_04_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\farms\cowshed_01_a_f.p3d",
        "a3\structures_f_enoch\industrial\farms\cowshed_01_a_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\farms\cowshed_01_b_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\farms\cowshed_01_c_f.p3d",
        "a3\structures_f_enoch\industrial\farms\cowshed_01_c_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\farms\greenhouse_01_damaged_f.p3d",
        "a3\structures_f_enoch\industrial\farms\greenhouse_01_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garagerow_01_large_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garagerow_01_small_f.p3d",
        "a3\structures_f_enoch\industrial\houses\workshop_01_grey_f.p3d",
        "a3\structures_f_enoch\industrial\houses\workshop_01_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\houses\workshop_02_f.p3d",
        "a3\structures_f_enoch\industrial\houses\workshop_02_grey_f.p3d",
        "a3\structures_f_enoch\industrial\houses\workshop_02_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\houses\workshop_03_grey_f.p3d",
        "a3\structures_f_enoch\industrial\houses\workshop_04_f.p3d",
        "a3\structures_f_enoch\industrial\houses\workshop_04_grey_f.p3d",
        "a3\structures_f_enoch\industrial\houses\workshop_04_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\houses\workshop_05_grey_f.p3d",
        "a3\structures_f_enoch\industrial\houses\workshop_05_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\mines\mine_01_warehouse_f.p3d",
        "a3\structures_f_enoch\industrial\sheds\i_shed_ind_old_f.p3d",
        "a3\structures_f_enoch\industrial\sheds\industrialshed_01_f.p3d",
        "a3\structures_f_enoch\industrial\smokestacks\smokestack_01_factory_f.p3d",
        "a3\structures_f_enoch\infrastructure\railways\rail_warehouse_small_ruins_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_big_02_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_big_02_half_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_big_03_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_small_01_half_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_small_02_f.p3d",
        "a3\structures_f_exp\civilian\garages\garageshelter_01_ruins_f.p3d",
        "a3\structures_f_exp\civilian\house_big_01\house_big_01_ruins_f.p3d",
        "a3\structures_f_exp\civilian\house_small_02\house_small_02_ruins_f.p3d",
        "a3\structures_f_exp\civilian\house_small_04\house_small_04_ruins_f.p3d",
        "a3\structures_f_exp\civilian\house_small_05\house_small_05_ruins_f.p3d",
        "a3\structures_f_exp\civilian\sheds\shed_02_f.p3d",
        "a3\structures_f_exp\civilian\sheds\shed_03_ruins_f.p3d",
        "a3\structures_f_exp\civilian\sheds\shed_05_ruins_f.p3d",
        "a3\structures_f_exp\civilian\sheds\shed_07_f.p3d",
        "a3\structures_f_exp\civilian\sheds\shed_07_ruins_f.p3d",
        "a3\structures_f_exp\commercial\addons\addon_02_ruins_f.p3d",
        "a3\structures_f_exp\commercial\addons\addon_03_ruins_f.p3d",
        "a3\structures_f_exp\commercial\addons\addon_04_ruins_f.p3d",
        "a3\structures_f_exp\commercial\addons\addon_05_ruins_f.p3d",
        "a3\structures_f_exp\commercial\fuelstation_02\fuelstation_02_workshop_f.p3d",
        "a3\structures_f_exp\commercial\shop_town_01\shop_town_01_f.p3d",
        "a3\structures_f_exp\commercial\shop_town_01\shop_town_01_ruins_f.p3d",
        "a3\structures_f_exp\commercial\shop_town_04\shop_town_04_ruins_f.p3d",
        "a3\structures_f_exp\commercial\warehouses\warehouse_03_f.p3d",
        "a3\structures_f_exp\commercial\warehouses\warehouse_03_ruins_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_warehouse_f.p3d",
        "a3\structures_f_exp\industrial\surfacemine_01\sm_01_shed_unfinished_f.p3d",
        "rhsterracore\addons\rhs_structures_village\village_garage_01\rhs_village_garage_01_ruin.p3d",
        "rhsterracore\addons\rhs_structures_village\village_garage_01\rhs_village_garage_01_t3.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_01\rhs_village_house_01_ruin.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_02\rhs_village_house_02_ruin.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_02\rhs_village_house_02_t1_dam.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_02\rhs_village_house_02_t5_dam.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_03\rhs_village_house_03_ruin.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_03\rhs_village_house_03_t3_dam.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_04\rhs_village_house_04_ruin.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_ruin.p3d"
    ];

    ALIVE_civilianHQBuildingTypes = ALIVE_civilianHQBuildingTypes + [
        "a3\structures_f_exp\civilian\house_small_04\house_small_04_ruins_f.p3d"
    ];

    ALIVE_civilianPopulationBuildingTypes = ALIVE_civilianPopulationBuildingTypes + [
        "a3\structures_f\households\slum\cargo_house_slum_f.p3d",
        "a3\structures_f_argo\civilian\house_big02\house_big_02_b_pink_ruins_f.p3d",
        "a3\structures_f_argo\industrial\agriculture\barn_01_grey_f.p3d",
        "a3\structures_f_enoch\civilian\camps\camp_house_01_brown_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w10_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w13_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2w02_f.p3d",
        "a3\structures_f_enoch\industrial\cementworks\cementworks_01_grey_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garagerow_01_large_f.p3d",
        "a3\structures_f_exp\civilian\house_small_04\house_small_04_ruins_f.p3d",
        "a3\structures_f_exp\commercial\fuelstation_02\fuelstation_02_workshop_f.p3d",
        "a3\structures_f_exp\commercial\shop_town_01\shop_town_01_f.p3d",
        "a3\structures_f_exp\commercial\warehouses\warehouse_03_f.p3d"
    ];

    ALIVE_civilianPowerBuildingTypes = ALIVE_civilianPowerBuildingTypes + [
        "a3\structures_f\ind\solarpowerplant\spp_transformer_f.p3d",
        "a3\structures_f_enoch\industrial\houses\waterstation_01_f.p3d",
        "a3\structures_f_enoch\industrial\power\powerstation_01_f.p3d",
        "a3\structures_f_enoch\industrial\power\substation_01_f.p3d",
        "a3\structures_f_enoch\industrial\smokestacks\smokestack_01_f.p3d",
        "a3\structures_f_enoch\military\radar\mobileradar_01_generator_f.p3d"
    ];

    ALIVE_civilianCommsBuildingTypes = ALIVE_civilianCommsBuildingTypes + [
        "a3\structures_f\ind\transmitter_tower\tbox_f.p3d",
        "a3\structures_f\ind\transmitter_tower\ttowerbig_2_f.p3d",
        "a3\structures_f\ind\transmitter_tower\ttowersmall_1_f.p3d"
    ];

    ALIVE_civilianFuelBuildingTypes = ALIVE_civilianFuelBuildingTypes + [
        "a3\structures_f_enoch\industrial\dieselpowerplant_01\dp_smalltank_old_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_crystallizertowers_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_storagebin_medium_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_storagebin_small_f.p3d",
        "a3\structures_f_exp\industrial\surfacemine_01\sm_01_reservoirtower_f.p3d"
    ];

    ALIVE_civilianConstructionBuildingTypes = ALIVE_civilianConstructionBuildingTypes + [
        "a3\structures_f\dominants\wip\wip_f.p3d",
        "a3\structures_f_enoch\industrial\cementworks\cementworks_01_grey_f.p3d",
        "a3\structures_f_enoch\industrial\coalplant_01\coalplant_01_mainbuilding_f.p3d",
        "a3\structures_f_enoch\industrial\dieselpowerplant_01\dpp_01_mainfactory_old_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_04_f.p3d",
        "a3\structures_f_enoch\industrial\smokestacks\smokestack_01_factory_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_condenser_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_crystallizer_f.p3d",
        "a3\structures_f_exp\industrial\surfacemine_01\sm_01_shed_unfinished_f.p3d"
    ];

};
