// ALiVE 3 index v3.1, made 2026-12-02 by the ALiVE web indexer, building positions measured
private["_worldName"];

_worldName = tolower(worldName);

["SETTING UP MAP: m_37udp135559s40 (ALiVE 3 index v3.1, 2026-12-02)"] call ALiVE_fnc_dump;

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

 if (tolower(_worldName) == "m_37udp135559s40") then {
    ALIVE_Indexing_Blacklist = ALIVE_Indexing_Blacklist + [
        "a3\data_f\particleeffects\shard\shard2.p3d",
        "a3\roads_f\roads_new\path_w7_a1_27_r600.p3d",
        "a3\roads_f\roads_new\path_w7_a4_211_r200.p3d",
        "a3\roads_f\roads_new\path_w7_a60_161_r12.p3d",
        "a3\roads_f\roads_new\path_w7_l6_3.p3d",
        "a3\roads_f\roads_new\path_w7_l7_term.p3d",
        "a3\roads_f\roads_new\road_w10_l18.p3d",
        "a3\structures_f\data\doorlocks\planks_2.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_5f\ruins\rhs_ruin_heap_01.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_01\rhs_fence_type_01_brown_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_01\rhs_fence_type_01_brown_3x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_01\rhs_fence_type_01_gray_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_01\rhs_fence_type_01_gray_3x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_01\rhs_fence_type_01_green_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_01\rhs_fence_type_01_red_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_01\rhs_fence_type_01_red_pole.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_blue_1_5m_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_blue_3m_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_blue_3m_3x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_blue_door.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_blue_gate_3m.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_blue_pole_01.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_brown_1_5m_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_brown_3m_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_brown_door.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_brown_gate_4m.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_gray_3m_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_gray_door.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_gray_gate_3m.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_green_1_5m_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_green_door.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_green_gate_3m.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_red_3m_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_red_door.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_red_gate_3m.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_03\rhs_fence_type_03_blue_worn_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_03\rhs_fence_type_03_gray_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_03\rhs_fence_type_03_gray_worn_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_04\rhs_fence_type_04_brown_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_04\rhs_fence_type_04_gray_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_04\rhs_fence_type_04_gray_3x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_05\rhs_fence_type_05_blue_1x_01.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_06\rhs_fence_type_06_green_net_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_06\rhs_fence_type_06_red_door.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_06\rhs_fence_type_06_red_gate.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_06\rhs_fence_type_06_red_sheet_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_09\rhs_fence_type_09_1x_01.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_09\rhs_fence_type_09_1x_02.p3d",
        "rhsterracore\addons\rhs_structures_misc\playground\rhs_playground_06.p3d",
        "rhsterracore\addons\rhs_structures_misc\playground\rhs_playground_14.p3d",
        "rhsterracore\addons\rhs_structures_misc\playground\rhs_playground_17.p3d"
    ];

    ALIVE_militaryBuildingTypes = ALIVE_militaryBuildingTypes + [
        "a3\structures_f_enoch\civilian\police\policestation_01_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_04_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_04_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_ruins_f.p3d",
        "a3\structures_f_enoch\military\airfield\controltower_02_ruins_f.p3d",
        "a3\structures_f_enoch\military\airfield\servicehangar_01_l_f.p3d",
        "a3\structures_f_enoch\military\airfield\servicehangar_01_r_f.p3d",
        "a3\structures_f_enoch\military\barracks\barracks_02_ruins_f.p3d",
        "a3\structures_f_enoch\military\barracks\barracks_03_f.p3d",
        "a3\structures_f_enoch\military\barracks\controltower_01_ruins_f.p3d",
        "a3\structures_f_enoch\military\barracks\guardbox_01_brown_ruins_f.p3d",
        "a3\structures_f_enoch\military\barracks\guardbox_01_green_ruins_f.p3d",
        "a3\structures_f_enoch\military\barracks\guardbox_01_smooth_ruins_f.p3d",
        "a3\structures_f_enoch\military\barracks\guardhouse_03_f.p3d",
        "a3\structures_f_enoch\military\radar\radar_01_hq_f.p3d",
        "a3\structures_f_enoch\military\radar\radar_01_kitchen_ruins_f.p3d",
        "a3\structures_f_exp\military\containerbases\cargo_house_v4_ruins_f.p3d",
        "ca\structures\mil\mil_house_dam.p3d",
        "cup\terrains\cup_terrains_buildings\bunker\bunker_garage.p3d"
    ];

    ALIVE_militaryParkingBuildingTypes = ALIVE_militaryParkingBuildingTypes + [
        "a3\structures_f_enoch\industrial\farms\barn_04_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_f.p3d",
        "a3\structures_f_enoch\military\radar\radar_01_hq_f.p3d"
    ];

    ALIVE_militarySupplyBuildingTypes = ALIVE_militarySupplyBuildingTypes + [
        "a3\structures_f_enoch\industrial\farms\barn_04_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_f.p3d",
        "a3\structures_f_enoch\military\radar\radar_01_hq_f.p3d"
    ];

    ALIVE_militaryHQBuildingTypes = ALIVE_militaryHQBuildingTypes + [
        "a3\structures_f_enoch\military\radar\radar_01_hq_f.p3d"
    ];

    ALIVE_militaryFieldworkBuildingTypes = ALIVE_militaryFieldworkBuildingTypes + [
        "cup\terrains\cup_terrains_buildings\bunker\bunker_garage.p3d"
    ];

    ALIVE_airBuildingTypes = ALIVE_airBuildingTypes + [
        "a3\structures_f_enoch\military\airfield\servicehangar_01_l_f.p3d",
        "a3\structures_f_enoch\military\airfield\servicehangar_01_r_f.p3d"
    ];

    ALIVE_militaryAirBuildingTypes = ALIVE_militaryAirBuildingTypes + [
        "a3\structures_f_enoch\military\airfield\servicehangar_01_l_f.p3d",
        "a3\structures_f_enoch\military\airfield\servicehangar_01_r_f.p3d"
    ];

    ALIVE_civilianSettlementBuildingTypes = ALIVE_civilianSettlementBuildingTypes + [
        "a3\props_f_enoch\civilian\forest\deerstand_02_f.p3d",
        "a3\structures_f\households\addons\i_garage_v2_f.p3d",
        "a3\structures_f\households\house_big01\d_house_big_01_v1_f.p3d",
        "a3\structures_f\households\house_big02\d_house_big_02_v1_f.p3d",
        "a3\structures_f\households\house_shop01\d_shop_01_v1_f.p3d",
        "a3\structures_f\households\house_shop01\u_shop_01_v1_f.p3d",
        "a3\structures_f\households\house_shop02\d_shop_02_v1_f.p3d",
        "a3\structures_f\ind\factory\factory_main_ruins_f.p3d",
        "a3\structures_f\ind\shed\u_shed_ind_f.p3d",
        "a3\structures_f_argo\civilian\house_big01\house_big_01_b_blue_ruins_f.p3d",
        "a3\structures_f_argo\civilian\house_big01\house_big_01_b_yellow_ruins_f.p3d",
        "a3\structures_f_argo\civilian\house_small02\house_small_02_b_v1_ruins_f.p3d",
        "a3\structures_f_argo\civilian\stone_shed_01\stone_shed_01_b_white_ruins_f.p3d",
        "a3\structures_f_argo\industrial\agriculture\barn_01_brown_ruins_f.p3d",
        "a3\structures_f_argo\industrial\agriculture\barn_01_grey_f.p3d",
        "a3\structures_f_argo\industrial\agriculture\shed_08_brown_f.p3d",
        "a3\structures_f_enoch\civilian\camps\camp_house_01_brown_f.p3d",
        "a3\structures_f_enoch\civilian\camps\camp_house_01_brown_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\camps\caravan_01_rust_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1b01_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1b01_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w01_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w02_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w03_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w04_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w05_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w07_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w08_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w09_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w13_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2b01_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2b02_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2b03_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2b04_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2w01_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2w02_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2w03_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2w05_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\medical\healthcenter_01_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\police\policestation_01_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_09_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_10_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_10_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_11_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_12_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_12_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_13_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_14_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_14_ruins_f.p3d",
        "a3\structures_f_enoch\commercial\villagestore_01\villagestore_01_f.p3d",
        "a3\structures_f_enoch\industrial\coalplant_01\coalplant_01_loadinghouse_f.p3d",
        "a3\structures_f_enoch\industrial\coalplant_01\coalplant_01_mainbuilding_f.p3d",
        "a3\structures_f_enoch\industrial\dieselpowerplant_01\dpp_01_mainfactory_old_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_02_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_03_large_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_03_small_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_03_small_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_04_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_04_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\farms\greenhouse_01_damaged_f.p3d",
        "a3\structures_f_enoch\industrial\farms\greenhouse_01_f.p3d",
        "a3\structures_f_enoch\industrial\farms\greenhouse_01_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garagerow_01_large_f.p3d",
        "a3\structures_f_enoch\industrial\houses\workshop_01_f.p3d",
        "a3\structures_f_enoch\industrial\houses\workshop_01_grey_f.p3d",
        "a3\structures_f_enoch\industrial\houses\workshop_01_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\houses\workshop_02_f.p3d",
        "a3\structures_f_enoch\industrial\houses\workshop_02_grey_f.p3d",
        "a3\structures_f_enoch\industrial\houses\workshop_02_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\houses\workshop_03_grey_f.p3d",
        "a3\structures_f_enoch\industrial\houses\workshop_03_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\houses\workshop_04_f.p3d",
        "a3\structures_f_enoch\industrial\houses\workshop_05_grey_f.p3d",
        "a3\structures_f_enoch\industrial\houses\workshop_05_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\mines\mine_01_warehouse_f.p3d",
        "a3\structures_f_enoch\industrial\sawmills\sawmill_01_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\sheds\industrialshed_01_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_big_01_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_big_01_half_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_big_02_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_big_02_half_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_big_03_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_big_03_half_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_big_04_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_small_01_f.p3d",
        "a3\structures_f_exp\civilian\garages\garageshelter_01_ruins_f.p3d",
        "a3\structures_f_exp\civilian\house_native_01\house_native_01_ruins_f.p3d",
        "a3\structures_f_exp\civilian\house_small_01\house_small_01_ruins_f.p3d",
        "a3\structures_f_exp\civilian\house_small_02\house_small_02_f.p3d",
        "a3\structures_f_exp\civilian\house_small_05\house_small_05_ruins_f.p3d",
        "a3\structures_f_exp\civilian\sheds\shed_01_f.p3d",
        "a3\structures_f_exp\civilian\sheds\shed_01_ruins_f.p3d",
        "a3\structures_f_exp\civilian\sheds\shed_03_f.p3d",
        "a3\structures_f_exp\civilian\sheds\shed_05_ruins_f.p3d",
        "a3\structures_f_exp\civilian\sheds\shed_07_ruins_f.p3d",
        "a3\structures_f_exp\civilian\slum_02\slum_02_f.p3d",
        "a3\structures_f_exp\civilian\slum_03\slum_03_f.p3d",
        "a3\structures_f_exp\civilian\slum_03\slum_03_ruins_f.p3d",
        "a3\structures_f_exp\commercial\addons\addon_04_f.p3d",
        "a3\structures_f_exp\commercial\addons\addon_04_ruins_f.p3d",
        "ca\buildings2\farm_cowshed\farm_cowshed_a.p3d",
        "ca\buildings2\farm_cowshed\farm_cowshed_b.p3d",
        "ca\buildings2\farm_cowshed\farm_cowshed_c.p3d",
        "ca\buildings2\houseblocks\houseblock_c\houseblock_c3_ruins.p3d",
        "ca\buildings2\houseruins\r_barn_w_01.p3d",
        "ca\buildings2\houseruins\r_housev2_03b.p3d",
        "ca\buildings2\ind_cementworks\ind_vysypka\ind_vysypka.p3d",
        "ca\buildings2\ind_cementworks\ind_vysypka\ind_vysypka_ruins.p3d",
        "ca\buildings2\shed_small\shed_m01.p3d",
        "ca\buildings2\shed_small\shed_m01_ruins.p3d",
        "ca\buildings2\shed_small\shed_m03.p3d",
        "ca\buildings2\shed_small\shed_w03.p3d",
        "ca\buildings\ruins\hut_old02_ruins.p3d",
        "ca\buildings\ruins\stanice_ruins.p3d",
        "ca\structures\a_municipaloffice\a_municipaloffice_ruins.p3d",
        "ca\structures\house\a_hospital\a_hospital.p3d",
        "ca\structures\house\a_hospital\a_hospital_ruins.p3d",
        "ca\structures\house\a_office02\a_office02_dam.p3d",
        "ca\structures\house\housebt\houseb_tenement_ruins.p3d",
        "ca\structures\house\housev2\housev2_03.p3d",
        "ca\structures\shed\shed_small\shed_w4_ruins.p3d",
        "cup\terrains\cup_terrains_buildings\tenement\tenement_01.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_5f\rhs_hruschevka_5f_l_02_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_5f\rhs_hruschevka_5f_l_03_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_5f\rhs_hruschevka_5f_r_02_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_5f\rhs_hruschevka_5f_r_03_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian_2\dormitory_5_floor\rhs_dormitory_5f_l_01_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian_2\dormitory_5_floor\rhs_dormitory_5f_r_01_dam.p3d",
        "rhsterracore\addons\rhs_structures_misc\garages\garage_brick_01\rhs_garage_brick_01.p3d",
        "rhsterracore\addons\rhs_structures_misc\garages\garage_brick_01\rhs_garage_brick_02.p3d",
        "rhsterracore\addons\rhs_structures_misc\garages\garage_type_01\rhs_garage_type_01_blue.p3d",
        "rhsterracore\addons\rhs_structures_misc\garages\garage_type_01\rhs_garage_type_01_gray.p3d",
        "rhsterracore\addons\rhs_structures_misc\garages\garage_type_01\rhs_garage_type_01_gray_clean.p3d",
        "rhsterracore\addons\rhs_structures_misc\garages\garage_type_01\rhs_garage_type_01_green.p3d",
        "rhsterracore\addons\rhs_structures_misc\garages\garage_type_01\rhs_garage_type_01_green_clean.p3d",
        "rhsterracore\addons\rhs_structures_misc\garages\garage_type_01\rhs_garage_type_01_red.p3d",
        "rhsterracore\addons\rhs_structures_public\kinder\rhs_kinder_01_l.p3d",
        "rhsterracore\addons\rhs_structures_public\kinder\rhs_kinder_01_r.p3d",
        "rhsterracore\addons\rhs_structures_public_2\hospital\rhs_hospital_fw.p3d",
        "rhsterracore\addons\rhs_structures_public_2\hospital\rhs_hospital_lw.p3d",
        "rhsterracore\addons\rhs_structures_public_2\hospital\rhs_hospital_rw.p3d",
        "rhsterracore\addons\rhs_structures_village\village_garage_01\rhs_village_garage_01_ruin.p3d",
        "rhsterracore\addons\rhs_structures_village\village_garage_01\rhs_village_garage_01_t1.p3d",
        "rhsterracore\addons\rhs_structures_village\village_garage_01\rhs_village_garage_01_t2.p3d",
        "rhsterracore\addons\rhs_structures_village\village_garage_01\rhs_village_garage_01_t3.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_01\rhs_village_house_01_ruin.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_01\rhs_village_house_01_t2_dam.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_02\rhs_village_house_02_ruin.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_02\rhs_village_house_02_t1_dam.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_02\rhs_village_house_02_t2_dam.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_02\rhs_village_house_02_t3_dam.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_02\rhs_village_house_02_t4_dam.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_02\rhs_village_house_02_t5_dam.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_03\rhs_village_house_03_ruin.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_03\rhs_village_house_03_t1_dam.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_03\rhs_village_house_03_t2_dam.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_03\rhs_village_house_03_t4_dam.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_04\rhs_village_house_04_ruin.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_04\rhs_village_house_04_t2_dam.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_04\rhs_village_house_04_t3_dam.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_04\rhs_village_house_04_t4_dam.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_ruin.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_t1_dam.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_t3_dam.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_t4_dam.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_t5_dam.p3d"
    ];

    ALIVE_civilianHQBuildingTypes = ALIVE_civilianHQBuildingTypes + [
        "a3\structures_f_enoch\civilian\houses\house_2b02_f.p3d",
        "ca\buildings2\houseruins\r_barn_w_01.p3d",
        "ca\structures\house\a_hospital\a_hospital.p3d",
        "rhsterracore\addons\rhs_structures_public_2\hospital\rhs_hospital_fw.p3d",
        "rhsterracore\addons\rhs_structures_public_2\hospital\rhs_hospital_lw.p3d",
        "rhsterracore\addons\rhs_structures_public_2\hospital\rhs_hospital_rw.p3d"
    ];

    ALIVE_civilianPopulationBuildingTypes = ALIVE_civilianPopulationBuildingTypes + [
        "a3\structures_f\households\house_big02\d_house_big_02_v1_f.p3d",
        "a3\structures_f\households\house_shop01\d_shop_01_v1_f.p3d",
        "a3\structures_f\households\house_shop01\u_shop_01_v1_f.p3d",
        "a3\structures_f_argo\civilian\stone_shed_01\stone_shed_01_b_white_ruins_f.p3d",
        "a3\structures_f_argo\industrial\agriculture\barn_01_grey_f.p3d",
        "a3\structures_f_enoch\civilian\camps\camp_house_01_brown_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1b01_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w02_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w03_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w04_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w07_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w08_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w09_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2b02_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2w01_f.p3d",
        "a3\structures_f_enoch\commercial\villagestore_01\villagestore_01_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garagerow_01_large_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_big_04_f.p3d",
        "a3\structures_f_exp\civilian\house_small_02\house_small_02_f.p3d",
        "a3\structures_f_exp\civilian\slum_02\slum_02_f.p3d",
        "a3\structures_f_exp\civilian\slum_03\slum_03_f.p3d",
        "a3\structures_f_exp\commercial\addons\addon_04_f.p3d",
        "ca\buildings2\farm_cowshed\farm_cowshed_a.p3d",
        "ca\buildings2\farm_cowshed\farm_cowshed_b.p3d",
        "ca\buildings2\farm_cowshed\farm_cowshed_c.p3d",
        "ca\buildings2\houseruins\r_barn_w_01.p3d",
        "ca\buildings2\houseruins\r_housev2_03b.p3d",
        "ca\structures\house\a_hospital\a_hospital.p3d",
        "cup\terrains\cup_terrains_buildings\tenement\tenement_01.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_5f\rhs_hruschevka_5f_l_02_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_5f\rhs_hruschevka_5f_l_03_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_5f\rhs_hruschevka_5f_r_02_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_5f\rhs_hruschevka_5f_r_03_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian_2\dormitory_5_floor\rhs_dormitory_5f_l_01_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian_2\dormitory_5_floor\rhs_dormitory_5f_r_01_dam.p3d",
        "rhsterracore\addons\rhs_structures_public\kinder\rhs_kinder_01_l.p3d",
        "rhsterracore\addons\rhs_structures_public\kinder\rhs_kinder_01_r.p3d",
        "rhsterracore\addons\rhs_structures_public_2\hospital\rhs_hospital_fw.p3d",
        "rhsterracore\addons\rhs_structures_public_2\hospital\rhs_hospital_lw.p3d",
        "rhsterracore\addons\rhs_structures_public_2\hospital\rhs_hospital_rw.p3d"
    ];

    ALIVE_civilianPowerBuildingTypes = ALIVE_civilianPowerBuildingTypes + [
        "a3\structures_f_enoch\industrial\houses\waterstation_01_f.p3d",
        "a3\structures_f_enoch\industrial\power\powerstation_01_f.p3d",
        "a3\structures_f_enoch\military\radar\mobileradar_01_generator_f.p3d"
    ];

    ALIVE_civilianFuelBuildingTypes = ALIVE_civilianFuelBuildingTypes + [
        "a3\structures_f\ind\fuelstation\fuelstation_build_f.p3d",
        "a3\structures_f\ind\fuelstation\fuelstation_feed_f.p3d",
        "a3\structures_f\ind\fuelstation\fuelstation_shed_f.p3d",
        "a3\structures_f_enoch\industrial\dieselpowerplant_01\dp_smalltank_old_f.p3d",
        "ca\buildings2\ind_cementworks\ind_expedice\ind_expedice_3.p3d"
    ];

    ALIVE_civilianConstructionBuildingTypes = ALIVE_civilianConstructionBuildingTypes + [
        "a3\structures_f\dominants\wip\wip_f.p3d",
        "a3\structures_f_enoch\industrial\coalplant_01\coalplant_01_mainbuilding_f.p3d",
        "a3\structures_f_enoch\industrial\dieselpowerplant_01\dpp_01_mainfactory_old_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_04_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_heap_bagasse_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_washer_f.p3d"
    ];

};
