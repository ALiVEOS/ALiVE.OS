// ALiVE 3 index v3.1, made 2026-12-19 by the ALiVE web indexer, building positions measured
private["_worldName"];

_worldName = tolower(worldName);

["SETTING UP MAP: pobeda (ALiVE 3 index v3.1, 2026-12-19)"] call ALiVE_fnc_dump;

ALiVE_indexVersion = ["3.1", "2026-12-19", "web", true];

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

 if (tolower(_worldName) == "pobeda") then {
    ALIVE_Indexing_Blacklist = ALIVE_Indexing_Blacklist + [
        "a3\missions_f_oldman\props\dummyitemsmall_f.p3d",
        "a3\props_f_decade\military\decorative\battlefieldcross_01_f.p3d",
        "a3\props_f_orange\humanitarian\camps\bodybag_01_empty_f.p3d",
        "a3\props_f_orange\humanitarian\camps\stethoscope_01_f.p3d",
        "a3\roads_f\roads_new\city_w10_l10_term.p3d",
        "a3\roads_f\roads_new\mainroad_w10_a0_241_r5000.p3d",
        "a3\roads_f\roads_new\path_w7_a0_802_r500.p3d",
        "a3\roads_f\roads_new\path_w7_a63_503_r12.p3d",
        "a3\roads_f\roads_new\path_w7_a7_443_r97.p3d",
        "a3\roads_f\roads_new\path_w7_l6_3.p3d",
        "a3\roads_f\roads_new\path_w7_l7_7.p3d",
        "a3\roads_f\roads_new\road_w10_a9_897_r55.p3d",
        "a3\roads_f\roads_new\road_w10_l10_term.p3d",
        "a3\roads_f\roads_new\road_w10_l11.p3d",
        "a3\roads_f\roads_new\road_w10_l18.p3d",
        "a3\roads_f\roads_new\road_w10_l9.p3d",
        "a3\soft_f_enoch\ugv_02\ugv_02_f_ndetector.p3d",
        "a3\soft_f_orange\van_02\van_02_transport_tire_f.p3d",
        "a3\structures_f\data\doorlocks\barrier_1.p3d",
        "a3\structures_f\data\doorlocks\lock_1.p3d",
        "a3\structures_f\data\doorlocks\lock_2.p3d",
        "a3\structures_f\data\doorlocks\lock_3.p3d",
        "a3\structures_f\data\doorlocks\lock_4.p3d",
        "a3\structures_f\data\doorlocks\lock_5.p3d",
        "a3\structures_f\data\doorlocks\lock_6.p3d",
        "a3\structures_f\data\doorlocks\lock_7.p3d",
        "a3\structures_f\data\doorlocks\planks_2.p3d",
        "a3\structures_f_bootcamp\vr\blocks\vr_block_04_f.p3d",
        "a3\structures_f_enoch\furniture\school_equipment\lab_teacher_bench.p3d",
        "a3\structures_f_enoch\industrial\dieselpowerplant_01\dp_smalltank_old_ruins_f.p3d",
        "a3\structures_f_oldman\decals\decal_bulletholes_big_01_f.p3d",
        "a3\structures_f_oldman\decals\decal_bulletholes_small_02_f.p3d",
        "a3\weapons_f\ammo\stone_2.p3d",
        "a3\weapons_f\dummyheadgear.p3d",
        "a3\weapons_f\empty.p3d",
        "a3\weapons_f\explosives\ied_land_big.p3d",
        "a3\weapons_f_orange\ammo\bombcluster_02_cap_f.p3d",
        "a3\weapons_f_orange\explosives\trainingmine_f.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\kinder\rhs_fence_02_gate_01.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\kinder\rhs_fence_02_pole_01.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\kinder\rhs_fence_02_x1_01.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\metal\rhs_fence_03_pole_01.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\metal\rhs_fence_03_pole_corner_01.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_01\rhs_fence_type_01_brown_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_01\rhs_fence_type_01_brown_3x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_01\rhs_fence_type_01_gray_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_01\rhs_fence_type_01_gray_3x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_01\rhs_fence_type_01_green_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_01\rhs_fence_type_01_green_3x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_01\rhs_fence_type_01_green_pole.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_01\rhs_fence_type_01_red_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_01\rhs_fence_type_01_red_3x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_01\rhs_fence_type_01_red_pole.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_blue_door.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_blue_gate_4m.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_brown_3m_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_brown_door.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_brown_gate_4m.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_gray_door.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_gray_gate_3m.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_green_3m_3x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_green_door.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_green_pole_01.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_red_door.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_red_gate_3m.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_red_pole_01.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_03\rhs_fence_type_03_blue_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_03\rhs_fence_type_03_brown_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_03\rhs_fence_type_03_gray_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_03\rhs_fence_type_03_gray_3x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_03\rhs_fence_type_03_gray_worn_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_03\rhs_fence_type_03_gray_worn_3x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_03\rhs_fence_type_03_red_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_03\rhs_fence_type_03_red_3x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_04\rhs_fence_type_04_brown_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_05\rhs_fence_type_05_blue_1x_02.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_05\rhs_fence_type_05_blue_2x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_05\rhs_fence_type_05_gray_2x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_06\rhs_fence_type_06_black_door_gate.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_06\rhs_fence_type_06_blue_sheet_2x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_06\rhs_fence_type_06_green_sheet_2x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_06\rhs_fence_type_06_red_door.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_06\rhs_fence_type_06_red_door_gate.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_07\rhs_fence_type_07_green_gate.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_08\rhs_fence_type_08_01_1x_01.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_08\rhs_fence_type_08_01_1x_02.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_08\rhs_fence_type_08_01_1x_04.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_08\rhs_fence_type_08_01_1x_06.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_08\rhs_fence_type_08_01_3x_01.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_08\rhs_fence_type_08_01_3x_02.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_08\rhs_fence_type_08_02_1x_01.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_08\rhs_fence_type_08_02_1x_02.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_08\rhs_fence_type_08_02_1x_03.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_08\rhs_fence_type_08_02_1x_04.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_08\rhs_fence_type_08_02_1x_05.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_08\rhs_fence_type_08_02_1x_06.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_08\rhs_fence_type_08_pole.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_09\rhs_fence_type_09_1x_01.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_09\rhs_fence_type_09_1x_02.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_09\rhs_fence_type_09_1x_03.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_09\rhs_fence_type_09_3x_02.p3d",
        "rhsterracore\addons\rhs_structures_misc\furniture\rhs_matress_folded.p3d",
        "rhsterracore\addons\rhs_structures_misc\playground\rhs_playground_20.p3d",
        "rhsterracore\addons\rhs_structures_misc\walls\squarebig\rhs_wall_cnc_09_x1_01.p3d",
        "rhsterracore\addons\rhs_structures_misc\walls\squarebig\rhs_wall_cnc_10_x1_01.p3d",
        "rhsterracore\addons\rhs_structures_misc\walls\squarebig\rhs_wall_cnc_10_x3_01.p3d"
    ];

    ALIVE_militaryBuildingTypes = ALIVE_militaryBuildingTypes + [
        "a3\structures_f\mil\cargo\cargo_house_v2_f.p3d",
        "a3\structures_f_argo\military\bunkers\bunker_01_big_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_04_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_04_ruins_f.p3d",
        "a3\structures_f_enoch\military\barracks\guardhouse_02_f.p3d",
        "a3\structures_f_enoch\military\barracks\guardhouse_02_grey_f.p3d",
        "a3\structures_f_exp\military\fortifications\bagbunker_01_large_green_f.p3d",
        "a3\structures_f_exp\military\fortifications\hbarrier_01_big_tower_green_f.p3d",
        "a3\structures_f_exp\military\fortifications\hbarrier_01_tower_green_f.p3d"
    ];

    ALIVE_militaryParkingBuildingTypes = ALIVE_militaryParkingBuildingTypes + [
        "a3\structures_f_enoch\industrial\farms\barn_04_f.p3d"
    ];

    ALIVE_militarySupplyBuildingTypes = ALIVE_militarySupplyBuildingTypes + [
        "a3\structures_f_enoch\industrial\farms\barn_04_f.p3d"
    ];

    ALIVE_militaryFieldworkBuildingTypes = ALIVE_militaryFieldworkBuildingTypes + [
        "a3\structures_f_argo\military\bunkers\bunker_01_big_f.p3d",
        "a3\structures_f_exp\military\fortifications\bagbunker_01_large_green_f.p3d"
    ];

    ALIVE_civilianSettlementBuildingTypes = ALIVE_civilianSettlementBuildingTypes + [
        "a3\props_f_enoch\civilian\forest\feedshack_01_f.p3d",
        "a3\structures_f\households\addons\i_garage_v2_f.p3d",
        "a3\structures_f\ind\carservice\carservice_f.p3d",
        "a3\structures_f\ind\shed\i_shed_ind_f.p3d",
        "a3\structures_f\ind\shed\u_shed_ind_f.p3d",
        "a3\structures_f_argo\civilian\stone_shed_01\i_stone_shed_01_b_white_f.p3d",
        "a3\structures_f_enoch\civilian\camps\camp_house_01_brown_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w05_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w08_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w10_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w13_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2w02_f.p3d",
        "a3\structures_f_enoch\civilian\medical\healthcenter_01_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_09_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_10_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_11_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_12_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_14_f.p3d",
        "a3\structures_f_enoch\commercial\villagestore_01\villagestore_01_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_04_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_04_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\farms\cowshed_01_a_f.p3d",
        "a3\structures_f_enoch\industrial\farms\cowshed_01_b_f.p3d",
        "a3\structures_f_enoch\industrial\farms\cowshed_01_b_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\farms\cowshed_01_c_f.p3d",
        "a3\structures_f_enoch\industrial\farms\greenhouse_01_damaged_f.p3d",
        "a3\structures_f_enoch\industrial\farms\greenhouse_01_f.p3d",
        "a3\structures_f_enoch\industrial\farms\greenhouse_01_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\houses\workshop_04_grey_f.p3d",
        "a3\structures_f_enoch\industrial\sheds\industrialshed_01_f.p3d",
        "a3\structures_f_enoch\infrastructure\railways\rail_warehouse_small_f.p3d",
        "a3\structures_f_exp\civilian\sheds\shed_01_f.p3d",
        "a3\structures_f_exp\civilian\sheds\shed_02_f.p3d",
        "a3\structures_f_exp\civilian\sheds\shed_07_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_warehouse_f.p3d",
        "a3\structures_f_exp\industrial\surfacemine_01\sm_01_shed_f.p3d",
        "rhsterracore\addons\rhs_structures_village\village_garage_01\rhs_village_garage_01_t1.p3d",
        "rhsterracore\addons\rhs_structures_village\village_garage_01\rhs_village_garage_01_t2.p3d",
        "rhsterracore\addons\rhs_structures_village\village_garage_01\rhs_village_garage_01_t3.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_01\rhs_village_house_01_t1.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_01\rhs_village_house_01_t2.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_01\rhs_village_house_01_t2_dam.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_01\rhs_village_house_01_t3.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_02\rhs_village_house_02_ruin.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_02\rhs_village_house_02_t1.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_02\rhs_village_house_02_t3.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_02\rhs_village_house_02_t3_dam.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_02\rhs_village_house_02_t4.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_02\rhs_village_house_02_t5_dam.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_03\rhs_village_house_03_t1.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_03\rhs_village_house_03_t1_dam.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_03\rhs_village_house_03_t2.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_03\rhs_village_house_03_t3.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_03\rhs_village_house_03_t3_dam.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_04\rhs_village_house_04_ruin.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_04\rhs_village_house_04_t1.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_04\rhs_village_house_04_t2.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_04\rhs_village_house_04_t3.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_04\rhs_village_house_04_t3_dam.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_ruin.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_t1.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_t1_dam.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_t2.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_t3.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_t4.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_t4_dam.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_t5.p3d"
    ];

    ALIVE_civilianHQBuildingTypes = ALIVE_civilianHQBuildingTypes + [
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_t3.p3d"
    ];

    ALIVE_civilianPopulationBuildingTypes = ALIVE_civilianPopulationBuildingTypes + [
        "a3\structures_f\ind\carservice\carservice_f.p3d",
        "a3\structures_f_argo\civilian\stone_shed_01\i_stone_shed_01_b_white_f.p3d",
        "a3\structures_f_enoch\civilian\camps\camp_house_01_brown_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w05_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w08_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w10_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w13_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2w02_f.p3d",
        "a3\structures_f_enoch\civilian\medical\healthcenter_01_f.p3d",
        "a3\structures_f_enoch\commercial\villagestore_01\villagestore_01_f.p3d",
        "a3\structures_f_exp\industrial\surfacemine_01\sm_01_shed_f.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_01\rhs_village_house_01_t1.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_01\rhs_village_house_01_t2.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_01\rhs_village_house_01_t3.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_02\rhs_village_house_02_t1.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_02\rhs_village_house_02_t3.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_02\rhs_village_house_02_t4.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_03\rhs_village_house_03_t1.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_03\rhs_village_house_03_t2.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_03\rhs_village_house_03_t3.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_04\rhs_village_house_04_t1.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_04\rhs_village_house_04_t2.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_04\rhs_village_house_04_t3.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_t1.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_t2.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_t3.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_t4.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_t5.p3d"
    ];

    ALIVE_civilianPowerBuildingTypes = ALIVE_civilianPowerBuildingTypes + [
        "a3\structures_f\ind\solarpowerplant\spp_transformer_f.p3d",
        "a3\structures_f_enoch\industrial\power\powerstation_01_f.p3d",
        "a3\structures_f_enoch\military\radar\mobileradar_01_generator_f.p3d"
    ];

    ALIVE_civilianCommsBuildingTypes = ALIVE_civilianCommsBuildingTypes + [
        "a3\structures_f\ind\transmitter_tower\ttowerbig_1_f.p3d",
        "a3\structures_f\ind\transmitter_tower\ttowerbig_2_f.p3d"
    ];

    ALIVE_civilianMarineBuildingTypes = ALIVE_civilianMarineBuildingTypes + [
        "a3\structures_f_exp\naval\piers\pierwooden_02_16m_f.p3d"
    ];

    ALIVE_civilianFuelBuildingTypes = ALIVE_civilianFuelBuildingTypes + [
        "a3\structures_f\ind\fuelstation\fuelstation_feed_f.p3d",
        "a3\structures_f\ind\fuelstation_small\fs_feed_f.p3d",
        "a3\structures_f_exp\commercial\fuelstation_02\fuelstation_02_pump_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_storagebin_small_f.p3d"
    ];

    ALIVE_civilianConstructionBuildingTypes = ALIVE_civilianConstructionBuildingTypes + [
        "a3\structures_f_enoch\industrial\farms\barn_04_f.p3d"
    ];

};
