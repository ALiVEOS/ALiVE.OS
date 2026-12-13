// ALiVE 3 index v3.1, made 2026-12-12 by the ALiVE web indexer, building positions measured
private["_worldName"];

_worldName = tolower(worldName);

["SETTING UP MAP: chasiv_yar_winter (ALiVE 3 index v3.1, 2026-12-12)"] call ALiVE_fnc_dump;

ALiVE_indexVersion = ["3.1", "2026-12-12", "web", true];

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

 if (tolower(_worldName) == "chasiv_yar_winter") then {
    ALIVE_Indexing_Blacklist = ALIVE_Indexing_Blacklist + [
        "a3\roads_f\roads_new\path_w7_a4_211_r200.p3d",
        "a3\roads_f\roads_new\path_w7_a60_161_r12.p3d",
        "a3\roads_f\roads_new\path_w7_l6_3.p3d",
        "a3\roads_f\roads_new\path_w7_l7_term.p3d",
        "a3\weapons_f\ammo\cartridge_762.p3d",
        "a3\weapons_f\empty.p3d",
        "ca\buildings2\shed_small\shed_m02.p3d",
        "ca\misc2\bagfenceround.p3d",
        "ca\misc2\table\table.p3d",
        "ca\structures\misc\armory\pneu\pneu.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_blue_1_5m_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_blue_3m_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_blue_3m_3x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_blue_gate_3m.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_green_3m_3x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_green_door.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_green_gate_3m.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_red_door.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_02\rhs_fence_type_02_red_gate_3m.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_03\rhs_fence_type_03_red_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_03\rhs_fence_type_03_red_3x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_04\rhs_fence_type_04_brown_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_04\rhs_fence_type_04_gray_1x.p3d",
        "rhsterracore\addons\rhs_structures_misc\fences\type_04\rhs_fence_type_04_gray_3x.p3d",
        "rhsterracore\addons\rhs_structures_misc\playground\rhs_playground_27.p3d"
    ];

    ALIVE_militaryBuildingTypes = ALIVE_militaryBuildingTypes + [
        "a3\structures_f_enoch\civilian\police\policestation_01_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_04_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_04_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\sawmills\sawmill_01_illuminati_tower_f.p3d",
        "a3\structures_f_enoch\military\airfield\controltower_02_ruins_f.p3d",
        "a3\structures_f_enoch\military\barracks\guardbox_01_brown_f.p3d",
        "a3\structures_f_enoch\military\barracks\guardhouse_03_f.p3d",
        "a3\structures_f_exp\industrial\surfacemine_01\sm_01_shed_unfinished_f.p3d",
        "ca\buildings\hangar_2.p3d",
        "ca\buildings\tents\camo_box.p3d",
        "ca\roads\asf25.p3d",
        "ca\structures_pmc\ind\hopper_old_pmc.p3d"
    ];

    ALIVE_militaryParkingBuildingTypes = ALIVE_militaryParkingBuildingTypes + [
        "a3\structures_f_enoch\industrial\farms\barn_04_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_f.p3d",
        "ca\buildings\hangar_2.p3d",
        "ca\roads\asf25.p3d"
    ];

    ALIVE_militarySupplyBuildingTypes = ALIVE_militarySupplyBuildingTypes + [
        "a3\structures_f_enoch\industrial\farms\barn_04_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_f.p3d",
        "a3\structures_f_exp\industrial\surfacemine_01\sm_01_shed_unfinished_f.p3d",
        "ca\buildings\hangar_2.p3d"
    ];

    ALIVE_civilianSettlementBuildingTypes = ALIVE_civilianSettlementBuildingTypes + [
        "a3\props_f_enoch\civilian\forest\deerstand_02_f.p3d",
        "a3\structures_f\households\addons\i_garage_v2_f.p3d",
        "a3\structures_f\households\slum\cargo_house_slum_f.p3d",
        "a3\structures_f\households\wip\unfinished_building_01_f.p3d",
        "a3\structures_f\ind\shed\i_shed_ind_f.p3d",
        "a3\structures_f\ind\shed\u_shed_ind_f.p3d",
        "a3\structures_f_argo\civilian\house_big01\house_big_01_b_pink_ruins_f.p3d",
        "a3\structures_f_argo\civilian\house_big01\house_big_01_b_yellow_ruins_f.p3d",
        "a3\structures_f_argo\civilian\house_big02\house_big_02_b_blue_ruins_f.p3d",
        "a3\structures_f_argo\civilian\house_big02\house_big_02_b_yellow_ruins_f.p3d",
        "a3\structures_f_argo\civilian\house_small01\house_small_01_b_brown_ruins_f.p3d",
        "a3\structures_f_argo\civilian\house_small01\house_small_01_b_pink_ruins_f.p3d",
        "a3\structures_f_argo\civilian\house_small02\house_small_02_b_blue_ruins_f.p3d",
        "a3\structures_f_argo\civilian\house_small02\house_small_02_b_brown_ruins_f.p3d",
        "a3\structures_f_argo\industrial\agriculture\barn_01_brown_f.p3d",
        "a3\structures_f_argo\industrial\agriculture\barn_01_grey_f.p3d",
        "a3\structures_f_argo\industrial\agriculture\shed_08_brown_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\camps\camp_house_01_brown_f.p3d",
        "a3\structures_f_enoch\civilian\camps\camp_house_01_brown_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\camps\caravan_01_rust_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1b01_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1b01_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w01_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w02_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w03_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w04_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w04_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w05_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w05_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w06_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w06_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w07_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w07_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w08_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w08_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w09_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w09_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w10_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w11_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w12_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w13_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2b02_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2b02_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2b03_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2b04_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2w01_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2w01_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2w02_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2w03_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2w04_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2w05_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\medical\healthcenter_01_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\police\policestation_01_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_09_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_10_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_11_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_12_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_13_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_14_f.p3d",
        "a3\structures_f_enoch\commercial\villagestore_01\villagestore_01_ruins_f.p3d",
        "a3\structures_f_enoch\cultural\orthodoxchurches\orthodoxchurch_02_f.p3d",
        "a3\structures_f_enoch\cultural\orthodoxchurches\orthodoxchurch_03_f.p3d",
        "a3\structures_f_enoch\industrial\coalplant_01\coalplant_01_loadinghouse_f.p3d",
        "a3\structures_f_enoch\industrial\coalplant_01\coalplant_01_mainbuilding_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_02_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_03_large_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_03_small_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_04_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_04_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\farms\greenhouse_01_damaged_f.p3d",
        "a3\structures_f_enoch\industrial\farms\greenhouse_01_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garagerow_01_large_f.p3d",
        "a3\structures_f_enoch\industrial\houses\workshop_01_grey_f.p3d",
        "a3\structures_f_enoch\industrial\houses\workshop_02_f.p3d",
        "a3\structures_f_enoch\industrial\houses\workshop_02_grey_f.p3d",
        "a3\structures_f_enoch\industrial\houses\workshop_03_grey_f.p3d",
        "a3\structures_f_enoch\industrial\houses\workshop_04_f.p3d",
        "a3\structures_f_enoch\industrial\houses\workshop_05_f.p3d",
        "a3\structures_f_enoch\industrial\mines\mine_01_warehouse_f.p3d",
        "a3\structures_f_enoch\industrial\sawmills\sawmill_01_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\sheds\i_shed_ind_old_f.p3d",
        "a3\structures_f_enoch\industrial\sheds\industrialshed_01_f.p3d",
        "a3\structures_f_enoch\industrial\sheds\industrialshed_01_ruins_f.p3d",
        "a3\structures_f_enoch\infrastructure\railways\rail_station_big_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_big_01_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_big_01_half_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_big_02_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_big_02_half_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_big_03_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_big_03_half_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_big_04_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_small_01_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_small_01_half_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_small_02_f.p3d",
        "a3\structures_f_exp\civilian\garages\garageshelter_01_f.p3d",
        "a3\structures_f_exp\civilian\house_small_02\house_small_02_ruins_f.p3d",
        "a3\structures_f_exp\civilian\house_small_04\house_small_04_ruins_f.p3d",
        "a3\structures_f_exp\civilian\house_small_05\house_small_05_ruins_f.p3d",
        "a3\structures_f_exp\civilian\sheds\shed_03_f.p3d",
        "a3\structures_f_exp\civilian\sheds\shed_05_f.p3d",
        "a3\structures_f_exp\commercial\addons\addon_01_ruins_f.p3d",
        "a3\structures_f_exp\commercial\addons\addon_03_ruins_f.p3d",
        "a3\structures_f_exp\commercial\addons\addon_04_f.p3d",
        "a3\structures_f_exp\commercial\addons\addon_04_ruins_f.p3d",
        "a3\structures_f_exp\commercial\addons\addon_05_ruins_f.p3d",
        "a3\structures_f_exp\commercial\market\metalshelter_02_ruins_f.p3d",
        "a3\structures_f_exp\commercial\shop_town_01\shop_town_01_ruins_f.p3d",
        "a3\structures_f_exp\commercial\shop_town_02\shop_town_02_ruins_f.p3d",
        "a3\structures_f_exp\commercial\shop_town_03\shop_town_03_ruins_f.p3d",
        "a3\structures_f_exp\commercial\warehouses\warehouse_03_f.p3d",
        "a3\structures_f_exp\commercial\warehouses\warehouse_03_ruins_f.p3d",
        "a3\structures_f_exp\industrial\port\warehouse_01_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_generalbuilding_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_warehouse_f.p3d",
        "a3\structures_f_exp\industrial\surfacemine_01\sm_01_shed_f.p3d",
        "a3\structures_f_exp\industrial\surfacemine_01\sm_01_shed_unfinished_f.p3d",
        "ca\buildings2\farm_cowshed\farm_cowshed_a.p3d",
        "ca\buildings2\farm_cowshed\farm_cowshed_b.p3d",
        "ca\buildings2\farm_cowshed\farm_cowshed_c.p3d",
        "ca\buildings2\ind_cementworks\ind_pec\ind_pec_03a.p3d",
        "ca\buildings2\ind_workshop01\ind_workshop01_box.p3d",
        "ca\buildings\afbarabizna.p3d",
        "ca\buildings\aut_zast.p3d",
        "ca\buildings\bouda2_vnitrek.p3d",
        "ca\buildings\hut_old02.p3d",
        "ca\buildings\statek_hl_bud.p3d",
        "ca\buildings\statek_kulna.p3d",
        "ca\buildings\zastavka_jih.p3d",
        "ca\buildings\zastavka_sever.p3d",
        "ca\roads\asf25.p3d",
        "ca\structures\house\housev2\housev2_03b.p3d",
        "ca\structures\ind_quarry\ind_quarry.p3d",
        "cup\terrains\cup_terrains_buildings\tenement\tenement_01.p3d",
        "cup\terrains\cup_terrains_buildings\warehouse\mezzanine\mezzanine_01.p3d",
        "cup\terrains\cup_terrains_buildings\warehouse\mezzanine\mezzanine_02a.p3d",
        "cup\terrains\cup_terrains_buildings\warehouse\mezzanine\mezzanine_03a.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_5f\rhs_hruschevka_5f_l_02_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_5f\rhs_hruschevka_5f_l_03_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_5f\rhs_hruschevka_5f_m_02_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_5f\rhs_hruschevka_5f_r_02_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_5f\ruins\rhs_hruschevka_5f_l_01_ruins.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_5f\ruins\rhs_hruschevka_5f_m_01_ruins.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_5f\ruins\rhs_hruschevka_5f_r_01_ruins.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_9f\rhs_hruschevka_9f_01_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_9f\rhs_hruschevka_9f_02_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_9f\rhs_hruschevka_9f_03_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_9f\rhs_hruschevka_9f_04_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_9f\rhs_hruschevka_9f_05_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_9f\rhs_hruschevka_9f_06_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian_2\dormitory_5_floor\rhs_dormitory_5f_l_01_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian_2\dormitory_5_floor\rhs_dormitory_5f_l_02_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian_2\dormitory_5_floor\rhs_dormitory_5f_l_03_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian_2\dormitory_5_floor\rhs_dormitory_5f_r_01_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian_2\dormitory_5_floor\rhs_dormitory_5f_r_02_dam.p3d",
        "rhsterracore\addons\rhs_structures_misc\garages\garage_type_01\rhs_garage_type_01_gray.p3d",
        "rhsterracore\addons\rhs_structures_misc\garages\garage_type_01\rhs_garage_type_01_green.p3d",
        "rhsterracore\addons\rhs_structures_public\kinder\rhs_kinder_01_l.p3d",
        "rhsterracore\addons\rhs_structures_public\kinder\rhs_kinder_01_r.p3d",
        "rhsterracore\addons\rhs_structures_village\village_garage_01\rhs_village_garage_01_t3.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_02\rhs_village_house_02_t1_dam.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_02\rhs_village_house_02_t2_dam.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_02\rhs_village_house_02_t3.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_02\rhs_village_house_02_t3_dam.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_02\rhs_village_house_02_t4.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_02\rhs_village_house_02_t5_dam.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_03\rhs_village_house_03_t1.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_03\rhs_village_house_03_t1_dam.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_03\rhs_village_house_03_t2.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_03\rhs_village_house_03_t3.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_04\rhs_village_house_04_t3.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_04\rhs_village_house_04_t3_dam.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_04\rhs_village_house_04_t4_dam.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_04\rhs_village_house_04_t5.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_t1.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_t2_dam.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_t3.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_t3_dam.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_t4.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_t5.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_t5_dam.p3d"
    ];

    ALIVE_civilianHQBuildingTypes = ALIVE_civilianHQBuildingTypes + [
        "a3\structures_f_enoch\civilian\houses\house_2b02_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2b04_f.p3d",
        "a3\structures_f_enoch\cultural\orthodoxchurches\orthodoxchurch_02_f.p3d",
        "a3\structures_f_enoch\cultural\orthodoxchurches\orthodoxchurch_03_f.p3d",
        "a3\structures_f_exp\civilian\house_small_04\house_small_04_ruins_f.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_9f\rhs_hruschevka_9f_05_dam.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_t3.p3d"
    ];

    ALIVE_civilianPopulationBuildingTypes = ALIVE_civilianPopulationBuildingTypes + [
        "a3\structures_f\households\slum\cargo_house_slum_f.p3d",
        "a3\structures_f\households\wip\unfinished_building_01_f.p3d",
        "a3\structures_f_argo\industrial\agriculture\barn_01_brown_f.p3d",
        "a3\structures_f_argo\industrial\agriculture\barn_01_grey_f.p3d",
        "a3\structures_f_enoch\civilian\camps\camp_house_01_brown_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1b01_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w02_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w03_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w04_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w05_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w06_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w07_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w08_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w09_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w10_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2b02_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2b04_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2w01_f.p3d",
        "a3\structures_f_enoch\cultural\orthodoxchurches\orthodoxchurch_02_f.p3d",
        "a3\structures_f_enoch\cultural\orthodoxchurches\orthodoxchurch_03_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garagerow_01_large_f.p3d",
        "a3\structures_f_enoch\infrastructure\railways\rail_station_big_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_big_04_f.p3d",
        "a3\structures_f_exp\civilian\house_small_04\house_small_04_ruins_f.p3d",
        "a3\structures_f_exp\commercial\addons\addon_04_f.p3d",
        "a3\structures_f_exp\commercial\warehouses\warehouse_03_f.p3d",
        "a3\structures_f_exp\industrial\surfacemine_01\sm_01_shed_f.p3d",
        "ca\buildings2\farm_cowshed\farm_cowshed_a.p3d",
        "ca\buildings2\farm_cowshed\farm_cowshed_b.p3d",
        "ca\buildings2\farm_cowshed\farm_cowshed_c.p3d",
        "ca\buildings\aut_zast.p3d",
        "ca\buildings\bouda2_vnitrek.p3d",
        "ca\roads\asf25.p3d",
        "cup\terrains\cup_terrains_buildings\tenement\tenement_01.p3d",
        "cup\terrains\cup_terrains_buildings\warehouse\mezzanine\mezzanine_02a.p3d",
        "cup\terrains\cup_terrains_buildings\warehouse\mezzanine\mezzanine_03a.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_5f\rhs_hruschevka_5f_l_02_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_5f\rhs_hruschevka_5f_l_03_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_5f\rhs_hruschevka_5f_m_02_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_5f\rhs_hruschevka_5f_r_02_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_9f\rhs_hruschevka_9f_01_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_9f\rhs_hruschevka_9f_02_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_9f\rhs_hruschevka_9f_03_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_9f\rhs_hruschevka_9f_04_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_9f\rhs_hruschevka_9f_05_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian\multistory\hruschevka_9f\rhs_hruschevka_9f_06_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian_2\dormitory_5_floor\rhs_dormitory_5f_l_01_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian_2\dormitory_5_floor\rhs_dormitory_5f_l_02_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian_2\dormitory_5_floor\rhs_dormitory_5f_l_03_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian_2\dormitory_5_floor\rhs_dormitory_5f_r_01_dam.p3d",
        "rhsterracore\addons\rhs_structures_civilian_2\dormitory_5_floor\rhs_dormitory_5f_r_02_dam.p3d",
        "rhsterracore\addons\rhs_structures_public\kinder\rhs_kinder_01_l.p3d",
        "rhsterracore\addons\rhs_structures_public\kinder\rhs_kinder_01_r.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_02\rhs_village_house_02_t3.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_02\rhs_village_house_02_t4.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_03\rhs_village_house_03_t1.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_03\rhs_village_house_03_t2.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_03\rhs_village_house_03_t3.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_04\rhs_village_house_04_t3.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_04\rhs_village_house_04_t5.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_t1.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_t3.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_t4.p3d",
        "rhsterracore\addons\rhs_structures_village\village_house_05\rhs_village_house_05_t5.p3d"
    ];

    ALIVE_civilianPowerBuildingTypes = ALIVE_civilianPowerBuildingTypes + [
        "a3\structures_f\ind\solarpowerplant\spp_transformer_f.p3d",
        "a3\structures_f_enoch\industrial\houses\waterstation_01_f.p3d",
        "a3\structures_f_enoch\industrial\power\substation_01_f.p3d",
        "a3\structures_f_enoch\military\radar\mobileradar_01_generator_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_chimney_f.p3d"
    ];

    ALIVE_civilianCommsBuildingTypes = ALIVE_civilianCommsBuildingTypes + [
        "a3\structures_f\ind\transmitter_tower\tbox_f.p3d",
        "a3\structures_f\ind\transmitter_tower\ttowersmall_1_f.p3d",
        "ca\buildings\telek1.p3d"
    ];

    ALIVE_civilianMarineBuildingTypes = ALIVE_civilianMarineBuildingTypes + [
        "ca\buildings2\a_crane_02\a_crane_02a.p3d",
        "ca\buildings2\a_crane_02\a_crane_02b.p3d"
    ];

    ALIVE_civilianRailBuildingTypes = ALIVE_civilianRailBuildingTypes + [
        "a3\props_f_exp\infrastructure\railways\locomotive_01_v1_f.p3d",
        "a3\props_f_exp\infrastructure\railways\locomotive_01_v2_f.p3d",
        "a3\structures_f_enoch\infrastructure\railways\rail_station_big_f.p3d",
        "a3\structures_f_enoch\infrastructure\railways\rail_station_small_f.p3d",
        "ca\structures\rail\rail_station_big\rail_station_big.p3d"
    ];

    ALIVE_civilianFuelBuildingTypes = ALIVE_civilianFuelBuildingTypes + [
        "ca\structures_pmc\ind\fuelstation\fuelstation_feed_pmc.p3d"
    ];

    ALIVE_civilianConstructionBuildingTypes = ALIVE_civilianConstructionBuildingTypes + [
        "a3\structures_f\dominants\wip\wip_f.p3d",
        "a3\structures_f_enoch\industrial\coalplant_01\coalplant_01_mainbuilding_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_04_f.p3d",
        "a3\structures_f_enoch\infrastructure\bridges\bridge_metal_01_25m_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_boilerbuilding_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_clarifier_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_washer_f.p3d",
        "a3\structures_f_exp\industrial\surfacemine_01\sm_01_shed_unfinished_f.p3d",
        "ca\buildings2\ind_cementworks\ind_silovelke\ind_silovelke_01.p3d",
        "ca\structures_e\ind\ind_coltan_mine\ind_coltan_main_ep1.p3d",
        "cup\terrains\cup_terrains_buildings\warehouse\mezzanine\mezzanine_02a.p3d",
        "cup\terrains\cup_terrains_buildings\warehouse\mezzanine\mezzanine_03a.p3d"
    ];

};
