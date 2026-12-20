// ALiVE 3 index v3.1, made 2026-12-20 by the ALiVE web indexer, building positions measured
private["_worldName"];

_worldName = tolower(worldName);

["SETTING UP MAP: dibrova (ALiVE 3 index v3.1, 2026-12-20)"] call ALiVE_fnc_dump;

ALiVE_indexVersion = ["3.1", "2026-12-20", "web", true];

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

ALiVE_mapCompositionType = "Bocage";

 if (tolower(_worldName) == "dibrova") then {
    ALIVE_Indexing_Blacklist = ALIVE_Indexing_Blacklist + [
        "a3\data_f\particleeffects\shard\shard2.p3d",
        "a3\data_f\particleeffects\shard\shard4.p3d",
        "a3\data_f\particleeffects\wallpart\wallpart2.p3d",
        "a3\props_f_enoch\military\camps\tentsolar_01_folded_f.p3d",
        "a3\roads_f\roads_new\road_w10_a1_261_r1000.p3d",
        "a3\roads_f\roads_new\road_w10_a51_566_r20.p3d",
        "a3\roads_f\roads_new\road_w10_a63_025_r20.p3d",
        "a3\roads_f\roads_new\road_w10_l10_term.p3d",
        "a3\weapons_f\chemlight\chemlight_yellow_lit.p3d",
        "a3\weapons_f\mines\rake.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_01\rhs_fence_type_01_red_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_01\rhs_fence_type_01_red_3x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_01\rhs_fence_type_01_red_pole.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_brown_door.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_gray_1_5m_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_gray_3m_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_gray_door.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_green_3m_3x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_green_door.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_green_gate_3m.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_red_3m_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_red_3m_3x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_red_door.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_red_gate_4m.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_03\rhs_fence_type_03_gray_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_03\rhs_fence_type_03_gray_3x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_04\rhs_fence_type_04_brown_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_04\rhs_fence_type_04_gray_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_04\rhs_fence_type_04_gray_3x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_06\rhs_fence_type_06_green_sheet_2x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_08\rhs_fence_type_08_02_1x_03.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_09\rhs_fence_type_09_1x_02.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_09\rhs_fence_type_09_1x_03.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_09\rhs_fence_type_09_3x_02.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_09\rhs_fence_type_09_3x_03.p3d",
        "rhsterracore\addons\rhs_structures_misc\furniture\rhs_kitchen_stove_01.p3d",
        "rhsterracore\addons\rhs_structures_misc\furniture\rhs_matress_folded.p3d",
        "rhsterracore\addons\rhs_structures_misc\walls\base\rhs_wall_cnc_base_01.p3d",
        "rhsterracore\addons\rhs_structures_misc\walls\simplebig\rhs_wall_cnc_06_x3_01.p3d"
    ];

    ALIVE_militaryBuildingTypes = ALIVE_militaryBuildingTypes + [
        "a3\props_f_enoch\military\camps\tentsolar_01_folded_f.p3d",
        "a3\structures_f\mil\barracks\i_barracks_v1_dam_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_04_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_f.p3d",
        "a3\structures_f_enoch\military\barracks\controltower_01_f.p3d",
        "a3\structures_f_enoch\military\barracks\guardbox_01_brown_ruins_f.p3d",
        "a3\structures_f_enoch\military\barracks\guardhouse_03_f.p3d",
        "a3\structures_f_enoch\military\barracks\guardtower_02_f.p3d",
        "a3\structures_f_enoch\military\radar\mobileradar_01_radar_f.p3d",
        "a3\structures_f_enoch\military\radar\radar_01_cooler_f.p3d",
        "a3\structures_f_enoch\military\radar\radar_01_hq_f.p3d",
        "a3\structures_f_enoch\military\radar\radar_01_kitchen_f.p3d",
        "a3\structures_f_exp\industrial\surfacemine_01\sm_01_shed_unfinished_f.p3d",
        "a3\structures_f_heli\furniture\officecabinet_01_f.p3d",
        "rhsterracore\addons\rhs_structures_misc_2\garage_military\rhs_garage_military_02.p3d"
    ];

    ALIVE_militaryParkingBuildingTypes = ALIVE_militaryParkingBuildingTypes + [
        "a3\structures_f_enoch\industrial\farms\barn_04_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_f.p3d",
        "a3\structures_f_enoch\military\radar\radar_01_hq_f.p3d",
        "rhsterracore\addons\rhs_structures_misc_2\garage_military\rhs_garage_military_02.p3d"
    ];

    ALIVE_militarySupplyBuildingTypes = ALIVE_militarySupplyBuildingTypes + [
        "a3\structures_f_enoch\industrial\farms\barn_04_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_f.p3d",
        "a3\structures_f_enoch\military\radar\radar_01_hq_f.p3d",
        "a3\structures_f_exp\industrial\surfacemine_01\sm_01_shed_unfinished_f.p3d",
        "rhsterracore\addons\rhs_structures_misc_2\garage_military\rhs_garage_military_02.p3d"
    ];

    ALIVE_militaryHQBuildingTypes = ALIVE_militaryHQBuildingTypes + [
        "a3\structures_f_enoch\military\radar\radar_01_hq_f.p3d"
    ];

    ALIVE_militaryFieldworkBuildingTypes = ALIVE_militaryFieldworkBuildingTypes + [
        "a3\structures_f_enoch\military\barracks\guardtower_02_f.p3d"
    ];

    ALIVE_civilianSettlementBuildingTypes = ALIVE_civilianSettlementBuildingTypes + [
        "a3\structures_f\households\slum\cargo_house_slum_f.p3d",
        "a3\structures_f\households\slum\slum_house02_f.p3d",
        "a3\structures_f\ind\shed\i_shed_ind_f.p3d",
        "a3\structures_f_enoch\civilian\camps\camp_house_01_brown_f.p3d",
        "a3\structures_f_enoch\civilian\camps\camp_house_01_brown_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\camps\caravan_01_rust_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1b01_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w12_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w13_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2b01_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2b02_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2b04_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_09_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_10_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_11_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_12_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_13_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_14_f.p3d",
        "a3\structures_f_enoch\commercial\villagestore_01\villagestore_01_ruins_f.p3d",
        "a3\structures_f_enoch\cultural\chapel_01\chapel_01_f.p3d",
        "a3\structures_f_enoch\cultural\orthodoxchurches\orthodoxchurch_03_f.p3d",
        "a3\structures_f_enoch\industrial\cementworks\cementworks_01_brick_f.p3d",
        "a3\structures_f_enoch\industrial\cementworks\cementworks_01_grey_f.p3d",
        "a3\structures_f_enoch\industrial\coalplant_01\coalplant_01_loadinghouse_f.p3d",
        "a3\structures_f_enoch\industrial\coalplant_01\coalplant_01_mainbuilding_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_02_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_03_large_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_03_small_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_04_f.p3d",
        "a3\structures_f_enoch\industrial\farms\cowshed_01_a_f.p3d",
        "a3\structures_f_enoch\industrial\farms\cowshed_01_b_f.p3d",
        "a3\structures_f_enoch\industrial\farms\cowshed_01_c_f.p3d",
        "a3\structures_f_enoch\industrial\farms\greenhouse_01_f.p3d",
        "a3\structures_f_enoch\industrial\farms\greenhouse_01_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garagerow_01_large_f.p3d",
        "a3\structures_f_enoch\industrial\sawmills\sawmill_01_f.p3d",
        "a3\structures_f_enoch\industrial\sawmills\sawmill_01_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\sheds\i_shed_ind_old_f.p3d",
        "a3\structures_f_enoch\industrial\sheds\industrialshed_01_f.p3d",
        "a3\structures_f_enoch\industrial\smokestacks\smokestack_01_factory_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_big_02_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_big_02_half_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_big_03_half_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_big_04_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_small_01_half_f.p3d",
        "a3\structures_f_exp\civilian\garages\garageshelter_01_ruins_f.p3d",
        "a3\structures_f_exp\civilian\house_big_01\house_big_01_ruins_f.p3d",
        "a3\structures_f_exp\civilian\house_native_02\house_native_02_ruins_f.p3d",
        "a3\structures_f_exp\civilian\house_small_01\house_small_01_ruins_f.p3d",
        "a3\structures_f_exp\civilian\house_small_03\house_small_03_ruins_f.p3d",
        "a3\structures_f_exp\civilian\sheds\shed_01_ruins_f.p3d",
        "a3\structures_f_exp\civilian\sheds\shed_02_f.p3d",
        "a3\structures_f_exp\civilian\sheds\shed_02_ruins_f.p3d",
        "a3\structures_f_exp\civilian\sheds\shed_03_f.p3d",
        "a3\structures_f_exp\civilian\sheds\shed_05_f.p3d",
        "a3\structures_f_exp\civilian\sheds\shed_05_ruins_f.p3d",
        "a3\structures_f_exp\civilian\sheds\shed_07_ruins_f.p3d",
        "a3\structures_f_exp\commercial\shop_town_01\shop_town_01_ruins_f.p3d",
        "a3\structures_f_exp\commercial\warehouses\warehouse_03_ruins_f.p3d",
        "a3\structures_f_exp\industrial\surfacemine_01\sm_01_shed_f.p3d",
        "a3\structures_f_exp\industrial\surfacemine_01\sm_01_shed_unfinished_f.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_5f\rhs_hruschevka_5f_l_01_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_5f\rhs_hruschevka_5f_r_01_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_5f\ruins\rhs_hruschevka_5f_l_01_ruins.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_9f\rhs_hruschevka_9f_02.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_9f\rhs_hruschevka_9f_02_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_9f\rhs_hruschevka_9f_04.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_9f\rhs_hruschevka_9f_04_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian_2\dormitory_5_floor\rhs_dormitory_5f_l_01_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian_2\dormitory_5_floor\rhs_dormitory_5f_r_01_dam.p3d",
        "rhsterracore\addons\rhs_structures_misc\garages\garage_brick_01\rhs_garage_brick_01.p3d",
        "rhsterracore\addons\rhs_structures_misc\garages\garage_brick_01\rhs_garage_brick_02.p3d",
        "rhsterracore\addons\rhs_structures_misc\garages\garage_type_01\rhs_garage_type_01_blue.p3d",
        "rhsterracore\addons\rhs_structures_misc\garages\garage_type_01\rhs_garage_type_01_gray.p3d",
        "rhsterracore\addons\rhs_structures_misc\garages\garage_type_01\rhs_garage_type_01_gray_clean.p3d",
        "rhsterracore\addons\rhs_structures_misc\garages\garage_type_01\rhs_garage_type_01_green.p3d",
        "rhsterracore\addons\rhs_structures_misc\garages\garage_type_01\rhs_garage_type_01_red.p3d",
        "rhsterracore\addons\rhs_structures_public_3\goverment\rhs_gov_left.p3d",
        "rhsterracore\addons\rhs_structures_public_3\goverment\rhs_gov_right.p3d",
        "rhsterracore\addons\rhs_structures_village\village_garage_01\rhs_village_garage_01_t1.p3d",
        "rhsterracore\addons\rhs_structures_village\village_garage_01\rhs_village_garage_01_t2.p3d",
        "rhsterracore\addons\rhs_structures_village\village_garage_01\rhs_village_garage_01_t3.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_01\rhs_village_house_01_ruin.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_01\rhs_village_house_01_t1.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_01\rhs_village_house_01_t2.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_01\rhs_village_house_01_t3.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_02\rhs_village_house_02_t1.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_02\rhs_village_house_02_t1_dam.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_02\rhs_village_house_02_t2.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_02\rhs_village_house_02_t3.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_02\rhs_village_house_02_t4.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_02\rhs_village_house_02_t5.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_03\rhs_village_house_03_t1.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_03\rhs_village_house_03_t2.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_03\rhs_village_house_03_t3.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_03\rhs_village_house_03_t3_dam.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_04\rhs_village_house_04_t2.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_04\rhs_village_house_04_t3.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_04\rhs_village_house_04_t4.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_04\rhs_village_house_04_t5.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_ruin.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_t1.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_t3.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_t3_dam.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_t4.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_t5.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_t5_dam.p3d"
    ];

    ALIVE_civilianHQBuildingTypes = ALIVE_civilianHQBuildingTypes + [
        "a3\structures_f_enoch\cultural\orthodoxchurches\orthodoxchurch_03_f.p3d",
        "rhsterracore\addons\rhs_structures_public_3\goverment\rhs_gov_left.p3d",
        "rhsterracore\addons\rhs_structures_public_3\goverment\rhs_gov_right.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_t3.p3d"
    ];

    ALIVE_civilianPopulationBuildingTypes = ALIVE_civilianPopulationBuildingTypes + [
        "a3\structures_f\households\slum\cargo_house_slum_f.p3d",
        "a3\structures_f\households\slum\slum_house02_f.p3d",
        "a3\structures_f_enoch\civilian\camps\camp_house_01_brown_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1b01_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w13_f.p3d",
        "a3\structures_f_enoch\cultural\orthodoxchurches\orthodoxchurch_03_f.p3d",
        "a3\structures_f_enoch\industrial\cementworks\cementworks_01_grey_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garagerow_01_large_f.p3d",
        "a3\structures_f_enoch\industrial\sawmills\sawmill_01_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_big_04_f.p3d",
        "a3\structures_f_exp\industrial\surfacemine_01\sm_01_shed_f.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_5f\rhs_hruschevka_5f_l_01_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_5f\rhs_hruschevka_5f_r_01_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_9f\rhs_hruschevka_9f_02.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_9f\rhs_hruschevka_9f_02_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_9f\rhs_hruschevka_9f_04.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_9f\rhs_hruschevka_9f_04_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian_2\dormitory_5_floor\rhs_dormitory_5f_l_01_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian_2\dormitory_5_floor\rhs_dormitory_5f_r_01_dam.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_01\rhs_village_house_01_t1.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_01\rhs_village_house_01_t2.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_01\rhs_village_house_01_t3.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_02\rhs_village_house_02_t1.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_02\rhs_village_house_02_t2.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_02\rhs_village_house_02_t3.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_02\rhs_village_house_02_t4.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_02\rhs_village_house_02_t5.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_03\rhs_village_house_03_t1.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_03\rhs_village_house_03_t2.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_03\rhs_village_house_03_t3.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_04\rhs_village_house_04_t2.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_04\rhs_village_house_04_t3.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_04\rhs_village_house_04_t4.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_04\rhs_village_house_04_t5.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_t1.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_t3.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_t4.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_t5.p3d"
    ];

    ALIVE_civilianPowerBuildingTypes = ALIVE_civilianPowerBuildingTypes + [
        "a3\structures_f\ind\dieselpowerplant\dp_transformer_f.p3d",
        "a3\structures_f\ind\solarpowerplant\spp_mirror_f.p3d",
        "a3\structures_f\ind\solarpowerplant\spp_transformer_f.p3d",
        "a3\structures_f_enoch\industrial\houses\waterstation_01_f.p3d",
        "a3\structures_f_enoch\industrial\power\powerstation_01_f.p3d",
        "a3\structures_f_enoch\military\radar\mobileradar_01_generator_f.p3d"
    ];

    ALIVE_civilianCommsBuildingTypes = ALIVE_civilianCommsBuildingTypes + [
        "a3\structures_f\ind\transmitter_tower\communication_f.p3d",
        "a3\structures_f\ind\transmitter_tower\tbox_f.p3d",
        "a3\structures_f\ind\transmitter_tower\ttowerbig_1_f.p3d",
        "a3\structures_f\ind\transmitter_tower\ttowersmall_1_f.p3d",
        "a3\structures_f\ind\transmitter_tower\ttowersmall_2_f.p3d"
    ];

    ALIVE_civilianMarineBuildingTypes = ALIVE_civilianMarineBuildingTypes + [
        "a3\structures_f_exp\industrial\port\containerline_02_f.p3d",
        "a3\structures_f_exp\industrial\port\containerline_03_f.p3d",
        "a3\structures_f_exp\industrial\port\mobilecrane_01_f.p3d",
        "a3\structures_f_exp\naval\piers\pierwooden_01_dock_f.p3d",
        "a3\structures_f_exp\naval\piers\pierwooden_02_16m_f.p3d",
        "a3\structures_f_exp\naval\piers\pierwooden_02_hut_f.p3d"
    ];

    ALIVE_civilianRailBuildingTypes = ALIVE_civilianRailBuildingTypes + [
        "a3\props_f_exp\infrastructure\railways\railwaycar_01_sugarcane_empty_f.p3d"
    ];

    ALIVE_civilianFuelBuildingTypes = ALIVE_civilianFuelBuildingTypes + [
        "a3\structures_f\ind\dieselpowerplant\dp_smalltank_f.p3d",
        "a3\structures_f\ind\fuelstation\fuelstation_build_f.p3d",
        "a3\structures_f\ind\fuelstation\fuelstation_feed_f.p3d",
        "a3\structures_f\ind\fuelstation\fuelstation_shed_f.p3d",
        "a3\structures_f_enoch\industrial\dieselpowerplant_01\dp_smalltank_old_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_crystallizertowers_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_storagebin_small_f.p3d"
    ];

    ALIVE_civilianConstructionBuildingTypes = ALIVE_civilianConstructionBuildingTypes + [
        "a3\structures_f_enoch\industrial\cementworks\cementworks_01_grey_f.p3d",
        "a3\structures_f_enoch\industrial\coalplant_01\coalplant_01_mainbuilding_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_04_f.p3d",
        "a3\structures_f_enoch\industrial\sawmills\sawmill_01_f.p3d",
        "a3\structures_f_enoch\industrial\smokestacks\smokestack_01_factory_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_condenser_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_crystallizer_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_diffuser_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_feeder_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_heap_bagasse_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_washer_f.p3d",
        "a3\structures_f_exp\industrial\surfacemine_01\sm_01_shed_unfinished_f.p3d"
    ];

};
