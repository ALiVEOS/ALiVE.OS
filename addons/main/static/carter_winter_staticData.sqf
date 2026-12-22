// ALiVE 3 index v3.1, made 2026-12-21 by the ALiVE web indexer, building positions measured
private["_worldName"];

_worldName = tolower(worldName);

["SETTING UP MAP: carter_winter (ALiVE 3 index v3.1, 2026-12-21)"] call ALiVE_fnc_dump;

ALiVE_indexVersion = ["3.1", "2026-12-21", "web", true];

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

ALiVE_mapCompositionType = "Desert";
[ALIVE_mapBounds, worldName, 8192] call ALIVE_fnc_hashSet;

 if (tolower(_worldName) == "carter_winter") then {
    ALIVE_Indexing_Blacklist = ALIVE_Indexing_Blacklist + [
        "a3\structures_f\ind\factory\factory_main_ruins_f.p3d",
        "ca\buildings2\rail_house_01\rail_house_01_ruins.p3d",
        "ca\buildings2\shed_small\shed_m02.p3d",
        "ca\buildings\kasna.p3d",
        "ca\structures\house\a_fuelstation\a_fuelstation_shed_ruins.p3d",
        "ca\structures\misc\armory\pneu\pneu.p3d",
        "dc2_houseruins\oblomki\a3_oblomki.p3d",
        "dc2_houseruins\railway\rails_podium.p3d",
        "dc2_houseruins\terrace\terrace_k_2_ep1.p3d",
        "dc2_houseruins\trash_opxmisc2\misc_garb_heap_argument.p3d",
        "dc2_houseruins\trash_opxmisc2\opx2_trash.p3d",
        "dc2_wreck\car_hatchback_mod.p3d",
        "dc2_wreck\car_sedan_mod.p3d",
        "dc2_wreck\ikarus_blue.p3d",
        "dc2_wreck\ikarus_red.p3d",
        "dc2_wreck\lada_red.p3d",
        "dc2_wreck\lada_white.p3d",
        "dc2_wreck\lada_yellow.p3d",
        "dc2_wreck\volha_blue.p3d",
        "dc2_wreck\volha_gray.p3d"
    ];

    ALIVE_militaryBuildingTypes = ALIVE_militaryBuildingTypes + [
        "a3\structures_f\mil\barracks\i_barracks_v1_f.p3d",
        "a3\structures_f\mil\barracks\u_barracks_v2_f.p3d",
        "a3\structures_f\mil\cargo\cargo_patrol_v2_f.p3d",
        "ca\buildings\ammostore2.p3d",
        "ca\buildings\fuelstation_army.p3d",
        "ca\buildings\garaz_bez_tanku.p3d",
        "ca\buildings\hangar_2.p3d",
        "ca\buildings\misc\lampa_vysoka.p3d",
        "ca\buildings\repair_center.p3d",
        "ca\structures\ind_sawmill\ind_illuminanttower.p3d",
        "ca\structures\mil\mil_barracks.p3d",
        "ca\structures\mil\mil_barracks_i.p3d",
        "ca\structures\mil\mil_barracks_l.p3d",
        "ca\structures\mil\mil_controltower.p3d",
        "ca\structures\mil\mil_controltower_dam.p3d",
        "ca\structures\mil\mil_guardhouse.p3d",
        "ca\structures\mil\mil_guardhouse_no_interior_cup.p3d",
        "ca\structures\mil\mil_house.p3d",
        "ca\structures\mil\mil_house_dam.p3d",
        "ca\structures_e\mil\mil_barracks_i_ep1.p3d",
        "ca\structures_pmc\buildings\bunker\bunker_pmc.p3d"
    ];

    ALIVE_militaryParkingBuildingTypes = ALIVE_militaryParkingBuildingTypes + [
        "a3\structures_f\mil\barracks\i_barracks_v1_f.p3d",
        "a3\structures_f\mil\barracks\u_barracks_v2_f.p3d",
        "ca\buildings\hangar_2.p3d",
        "ca\structures\mil\mil_controltower.p3d",
        "ca\structures\mil\mil_house.p3d"
    ];

    ALIVE_militarySupplyBuildingTypes = ALIVE_militarySupplyBuildingTypes + [
        "a3\structures_f\mil\barracks\i_barracks_v1_f.p3d",
        "a3\structures_f\mil\barracks\u_barracks_v2_f.p3d",
        "ca\buildings\hangar_2.p3d",
        "ca\structures\mil\mil_controltower.p3d",
        "ca\structures\mil\mil_house.p3d"
    ];

    ALIVE_militaryHQBuildingTypes = ALIVE_militaryHQBuildingTypes + [
        "a3\structures_f\mil\barracks\i_barracks_v1_f.p3d",
        "a3\structures_f\mil\barracks\u_barracks_v2_f.p3d",
        "ca\structures\mil\mil_controltower.p3d",
        "ca\structures\mil\mil_house.p3d"
    ];

    ALIVE_airBuildingTypes = ALIVE_airBuildingTypes + [
        "a3\structures_f\ind\airport\hangar_f.p3d",
        "ca\roads2\runwayold_80_dirt.p3d"
    ];

    ALIVE_militaryAirBuildingTypes = ALIVE_militaryAirBuildingTypes + [
        "a3\structures_f\ind\airport\hangar_f.p3d",
        "ca\roads2\runwayold_80_dirt.p3d"
    ];

    ALiVE_HeliBuildingTypes = ALiVE_HeliBuildingTypes + [
        "ca\misc\heli_h_army.p3d"
    ];

    ALIVE_militaryHeliBuildingTypes = ALIVE_militaryHeliBuildingTypes + [
        "ca\misc\heli_h_army.p3d"
    ];

    ALIVE_civilianSettlementBuildingTypes = ALIVE_civilianSettlementBuildingTypes + [
        "a3\structures_f\dominants\castle\castle_01_tower_f.p3d",
        "a3\structures_f\households\addons\i_garage_v1_dam_f.p3d",
        "a3\structures_f\households\addons\i_garage_v2_f.p3d",
        "a3\structures_f\households\house_big01\d_house_big_01_v1_f.p3d",
        "a3\structures_f\households\house_big01\u_house_big_01_v1_dam_f.p3d",
        "a3\structures_f\households\house_big02\d_house_big_02_v1_f.p3d",
        "a3\structures_f\households\house_big02\u_house_big_02_v1_dam_f.p3d",
        "a3\structures_f\households\house_shop01\d_shop_01_v1_f.p3d",
        "a3\structures_f\households\house_shop01\u_shop_01_v1_dam_f.p3d",
        "a3\structures_f\households\house_shop02\d_shop_02_v1_f.p3d",
        "a3\structures_f\households\house_small01\i_house_small_01_v1_dam_f.p3d",
        "a3\structures_f\households\house_small01\i_house_small_01_v2_dam_f.p3d",
        "a3\structures_f\households\house_small01\i_house_small_01_v3_dam_f.p3d",
        "a3\structures_f\households\house_small01\u_house_small_01_v1_dam_f.p3d",
        "a3\structures_f\households\house_small02\d_house_small_02_v1_f.p3d",
        "a3\structures_f\households\house_small02\u_house_small_02_v1_f.p3d",
        "a3\structures_f\households\house_small03\i_house_small_03_v1_dam_f.p3d",
        "a3\structures_f\households\slum\cargo_house_slum_f.p3d",
        "a3\structures_f\households\slum\slum_house01_f.p3d",
        "a3\structures_f\households\slum\slum_house02_f.p3d",
        "a3\structures_f\households\slum\slum_house03_f.p3d",
        "a3\structures_f\households\stone_big\d_stone_housebig_v1_f.p3d",
        "a3\structures_f\households\stone_big\i_stone_housebig_v2_dam_f.p3d",
        "a3\structures_f\households\stone_shed\i_stone_shed_v1_dam_f.p3d",
        "a3\structures_f\households\stone_shed\i_stone_shed_v1_f.p3d",
        "a3\structures_f\households\stone_shed\i_stone_shed_v2_f.p3d",
        "a3\structures_f\households\stone_shed\i_stone_shed_v3_dam_f.p3d",
        "a3\structures_f\households\stone_small\d_stone_housesmall_v1_f.p3d",
        "a3\structures_f\households\stone_small\i_stone_housesmall_v1_f.p3d",
        "a3\structures_f\households\stone_small\i_stone_housesmall_v2_f.p3d",
        "a3\structures_f\households\stone_small\i_stone_housesmall_v3_f.p3d",
        "a3\structures_f\households\wip\unfinished_building_01_f.p3d",
        "a3\structures_f\households\wip\unfinished_building_02_f.p3d",
        "a3\structures_f\ind\reservoirtank\reservoirtower_f.p3d",
        "a3\structures_f\ind\shed\u_shed_ind_f.p3d",
        "a3\structures_f\ind\solarpowerplant\spp_tower_ruins_f.p3d",
        "a3\structures_f_argo\civilian\house_big01\house_big_01_b_blue_ruins_f.p3d",
        "a3\structures_f_argo\civilian\house_big01\house_big_01_b_brown_ruins_f.p3d",
        "a3\structures_f_argo\civilian\house_big01\house_big_01_b_pink_ruins_f.p3d",
        "a3\structures_f_argo\civilian\house_big01\house_big_01_b_yellow_ruins_f.p3d",
        "a3\structures_f_argo\civilian\house_big02\house_big_02_b_blue_ruins_f.p3d",
        "a3\structures_f_argo\civilian\house_big02\house_big_02_b_brown_ruins_f.p3d",
        "a3\structures_f_argo\civilian\house_big02\house_big_02_b_pink_ruins_f.p3d",
        "a3\structures_f_argo\civilian\house_big02\house_big_02_b_yellow_ruins_f.p3d",
        "a3\structures_f_argo\civilian\house_small01\house_small_01_b_blue_ruins_f.p3d",
        "a3\structures_f_argo\civilian\house_small01\house_small_01_b_brown_ruins_f.p3d",
        "a3\structures_f_argo\civilian\house_small01\house_small_01_b_pink_ruins_f.p3d",
        "a3\structures_f_argo\civilian\house_small01\house_small_01_b_yellow_ruins_f.p3d",
        "a3\structures_f_argo\civilian\house_small02\house_small_02_b_blue_ruins_f.p3d",
        "a3\structures_f_argo\civilian\stone_house_big_01\i_stone_house_big_01_b_clay_f.p3d",
        "a3\structures_f_argo\civilian\stone_shed_01\i_stone_shed_01_b_clay_f.p3d",
        "a3\structures_f_argo\civilian\stone_shed_01\i_stone_shed_01_b_raw_f.p3d",
        "a3\structures_f_argo\industrial\agriculture\barn_01_grey_f.p3d",
        "a3\structures_f_argo\industrial\agriculture\barn_01_grey_ruins_f.p3d",
        "a3\structures_f_argo\industrial\agriculture\shed_08_grey_f.p3d",
        "a3\structures_f_exp\civilian\house_small_04\house_small_04_ruins_f.p3d",
        "a3\structures_f_exp\civilian\house_small_05\house_small_05_ruins_f.p3d",
        "a3\structures_f_exp\civilian\sheds\shed_07_f.p3d",
        "a3\structures_f_exp\commercial\addons\addon_01_ruins_f.p3d",
        "a3\structures_f_exp\commercial\addons\addon_02_ruins_f.p3d",
        "a3\structures_f_exp\commercial\addons\addon_03_ruins_f.p3d",
        "a3\structures_f_exp\commercial\addons\addon_04_ruins_f.p3d",
        "a3\structures_f_exp\commercial\fuelstation_02\fuelstation_02_workshop_f.p3d",
        "a3\structures_f_exp\commercial\shop_town_01\shop_town_01_ruins_f.p3d",
        "a3\structures_f_exp\commercial\shop_town_03\shop_town_03_ruins_f.p3d",
        "ca\buildings2\barn_metal\barn_metal.p3d",
        "ca\buildings2\farm_cowshed\farm_cowshed_a.p3d",
        "ca\buildings2\farm_cowshed\farm_cowshed_a_ruins.p3d",
        "ca\buildings2\farm_cowshed\farm_cowshed_b.p3d",
        "ca\buildings2\farm_cowshed\farm_cowshed_c.p3d",
        "ca\buildings2\houseblocks\houseblock_b\houseblock_b2_ruins.p3d",
        "ca\buildings2\ind_cementworks\ind_pec\ind_pec_03a.p3d",
        "ca\buildings2\ind_garage01\ind_garage01.p3d",
        "ca\buildings2\ind_workshop01\ind_workshop01_01.p3d",
        "ca\buildings2\ind_workshop01\ind_workshop01_02.p3d",
        "ca\buildings2\ind_workshop01\ind_workshop01_03.p3d",
        "ca\buildings2\ind_workshop01\ind_workshop01_04.p3d",
        "ca\buildings2\ind_workshop01\ind_workshop01_box.p3d",
        "ca\buildings2\ind_workshop01\ind_workshop01_l.p3d",
        "ca\buildings2\shed_small\shed_m01.p3d",
        "ca\buildings2\shed_small\shed_m03.p3d",
        "ca\buildings2\shed_small\shed_w01.p3d",
        "ca\buildings2\shed_small\shed_w02.p3d",
        "ca\buildings2\shed_small\shed_w03.p3d",
        "ca\buildings2\shed_wooden\shed_wooden.p3d",
        "ca\buildings\afbarabizna.p3d",
        "ca\buildings\afdum_mesto2.p3d",
        "ca\buildings\afdum_mesto2l.p3d",
        "ca\buildings\afdum_mesto3.p3d",
        "ca\buildings\bouda_garaz.p3d",
        "ca\buildings\bouda_plech.p3d",
        "ca\buildings\dum_zboreny.p3d",
        "ca\buildings\dum_zboreny_total.p3d",
        "ca\buildings\garaz.p3d",
        "ca\buildings\garaz_long_open.p3d",
        "ca\buildings\garaz_mala.p3d",
        "ca\buildings\hospital.p3d",
        "ca\buildings\kulna.p3d",
        "ca\buildings\sara_hasic_zbroj.p3d",
        "ca\buildings\sara_stodola.p3d",
        "ca\buildings\sara_stodola2.p3d",
        "ca\buildings\sara_stodola3.p3d",
        "ca\buildings\statek_kulna.p3d",
        "ca\buildings\zastavka_sever.p3d",
        "ca\structures\a_municipaloffice\a_municipaloffice_ruins.p3d",
        "ca\structures\house\a_fuelstation\a_fuelstation_build.p3d",
        "ca\structures\house\a_hospital\a_hospital_ruins.p3d",
        "ca\structures\house\a_office02\a_office02.p3d",
        "ca\structures\house\a_stationhouse\a_stationhouse_ruins.p3d",
        "ca\structures\house\church_03\church_03_ruins.p3d",
        "ca\structures\house\church_05r\church_05r.p3d",
        "ca\structures\house\housebt\houseb_tenement_ruins.p3d",
        "ca\structures\house\housev2\housev2_02_interier.p3d",
        "ca\structures\house\housev2\housev2_03_dam.p3d",
        "ca\structures\house\housev2\housev2_03b.p3d",
        "ca\structures\house\housev2\housev2_03b_dam.p3d",
        "ca\structures\house\housev2\housev2_04_interier.p3d",
        "ca\structures\house\housev2\housev2_04_interier_dam.p3d",
        "ca\structures\house\housev\housev_2i.p3d",
        "ca\structures\house\housev\housev_2l.p3d",
        "ca\structures\ind\ind_stack_big.p3d",
        "ca\structures\shed\shed_small\shed_w4.p3d",
        "ca\structures\shed\shed_small\shed_w4_ruins.p3d",
        "ca\structures\shed_ind\shed_ind02.p3d",
        "ca\structures_e\housea\a_office01\a_office01_ep1.p3d",
        "ca\structures_e\housec\house_c_11_ep1.p3d",
        "ca\structures_e\housec\house_c_4_dam_ep1.p3d",
        "ca\structures_e\housec\house_c_5_v1_dam_ep1.p3d",
        "ca\structures_e\housec\house_c_5_v3_dam_ep1.p3d",
        "ca\structures_e\housek\terrace_k_1_ep1.p3d",
        "ca\structures_e\ind\ind_garage01\ind_garage01_ep1.p3d",
        "dc2_houseruins\afbarabizna_mod\afbarabizna_mod.p3d",
        "dc2_houseruins\house_blocks\houseblock_a3_ruins.p3d",
        "dc2_houseruins\house_blocks\houseblock_a3_ruins_i.p3d",
        "dc2_houseruins\house_blocks\houseblock_b2_ruins_i.p3d",
        "dc2_houseruins\house_blocks\houseblock_b5_ruins.p3d",
        "dc2_houseruins\house_blocks\houseblock_b5_ruins_i.p3d",
        "dc2_houseruins\house_blocks\houseblock_b6_ruins.p3d",
        "dc2_houseruins\house_blocks\houseblock_b6_ruins_i.p3d",
        "dc2_houseruins\house_blocks\houseblock_c1_ruins.p3d",
        "dc2_houseruins\house_blocks\houseblock_c1_ruins_i.p3d",
        "dc2_houseruins\house_blocks\houseblock_c3_ruins.p3d",
        "dc2_houseruins\house_blocks\houseblock_c3_ruins_i.p3d",
        "dc2_houseruins\house_blocks\houseblock_c4_ruins.p3d",
        "dc2_houseruins\house_blocks\houseblock_c4_ruins_i.p3d",
        "dc2_houseruins\house_blocks\houseblock_c5_ruins.p3d",
        "dc2_houseruins\house_blocks\houseblock_c5_ruins_i.p3d",
        "dc2_houseruins\house_blocks\houseblock_d1_ruins.p3d",
        "dc2_houseruins\house_blocks\houseblock_d1_ruins_i.p3d",
        "dc2_houseruins\house_takistan\house_c_11_dam_ep1_mod.p3d",
        "dc2_houseruins\house_takistan\house_c_11_dam_ep1_mod_i.p3d",
        "dc2_houseruins\house_takistan\house_c_12_dam_ep1_mod.p3d",
        "dc2_houseruins\house_takistan\house_c_9_dam_ep1_mod.p3d",
        "dc2_houseruins\kiosk_a3\kiosk_blueking_argmnt.p3d",
        "dc2_houseruins\lights_off\generalstore\a_generalstore_01_mod.p3d",
        "dc2_houseruins\lights_off\generalstore\pmc\generalstore_01a_pmc_mod.p3d",
        "dc2_houseruins\lights_off\ind_vysypka\ind_vysypka_mod.p3d",
        "dc2_houseruins\owp_cb\ruins\owp_cb_b1_ruins.p3d",
        "dc2_houseruins\station_house_moded\stationhouse_mod.p3d",
        "dc2_houseruins\tovarna1_mod\tovarna1_mod.p3d"
    ];

    ALIVE_civilianHQBuildingTypes = ALIVE_civilianHQBuildingTypes + [
        "a3\structures_f\households\house_small01\i_house_small_01_v3_dam_f.p3d",
        "a3\structures_f_exp\civilian\house_small_04\house_small_04_ruins_f.p3d",
        "ca\buildings\hospital.p3d",
        "ca\structures_e\housea\a_office01\a_office01_ep1.p3d",
        "ca\structures_e\housec\house_c_4_dam_ep1.p3d",
        "ca\structures_e\housec\house_c_5_v3_dam_ep1.p3d"
    ];

    ALIVE_civilianPopulationBuildingTypes = ALIVE_civilianPopulationBuildingTypes + [
        "a3\structures_f\households\house_big01\u_house_big_01_v1_dam_f.p3d",
        "a3\structures_f\households\house_big02\d_house_big_02_v1_f.p3d",
        "a3\structures_f\households\house_big02\u_house_big_02_v1_dam_f.p3d",
        "a3\structures_f\households\house_shop01\d_shop_01_v1_f.p3d",
        "a3\structures_f\households\house_shop01\u_shop_01_v1_dam_f.p3d",
        "a3\structures_f\households\house_small01\i_house_small_01_v1_dam_f.p3d",
        "a3\structures_f\households\house_small01\i_house_small_01_v2_dam_f.p3d",
        "a3\structures_f\households\house_small01\i_house_small_01_v3_dam_f.p3d",
        "a3\structures_f\households\house_small01\u_house_small_01_v1_dam_f.p3d",
        "a3\structures_f\households\house_small02\u_house_small_02_v1_f.p3d",
        "a3\structures_f\households\house_small03\i_house_small_03_v1_dam_f.p3d",
        "a3\structures_f\households\slum\cargo_house_slum_f.p3d",
        "a3\structures_f\households\slum\slum_house01_f.p3d",
        "a3\structures_f\households\slum\slum_house02_f.p3d",
        "a3\structures_f\households\slum\slum_house03_f.p3d",
        "a3\structures_f\households\stone_big\i_stone_housebig_v2_dam_f.p3d",
        "a3\structures_f\households\stone_shed\i_stone_shed_v1_f.p3d",
        "a3\structures_f\households\stone_shed\i_stone_shed_v2_f.p3d",
        "a3\structures_f\households\stone_small\i_stone_housesmall_v1_f.p3d",
        "a3\structures_f\households\stone_small\i_stone_housesmall_v2_f.p3d",
        "a3\structures_f\households\stone_small\i_stone_housesmall_v3_f.p3d",
        "a3\structures_f\households\wip\unfinished_building_01_f.p3d",
        "a3\structures_f_argo\civilian\house_big01\house_big_01_b_brown_ruins_f.p3d",
        "a3\structures_f_argo\civilian\house_big02\house_big_02_b_pink_ruins_f.p3d",
        "a3\structures_f_argo\civilian\stone_house_big_01\i_stone_house_big_01_b_clay_f.p3d",
        "a3\structures_f_argo\civilian\stone_shed_01\i_stone_shed_01_b_raw_f.p3d",
        "a3\structures_f_argo\industrial\agriculture\barn_01_grey_f.p3d",
        "a3\structures_f_exp\civilian\house_small_04\house_small_04_ruins_f.p3d",
        "a3\structures_f_exp\commercial\fuelstation_02\fuelstation_02_workshop_f.p3d",
        "ca\buildings2\barn_metal\barn_metal.p3d",
        "ca\buildings2\farm_cowshed\farm_cowshed_a.p3d",
        "ca\buildings2\farm_cowshed\farm_cowshed_b.p3d",
        "ca\buildings2\farm_cowshed\farm_cowshed_c.p3d",
        "ca\buildings2\ind_workshop01\ind_workshop01_01.p3d",
        "ca\buildings2\ind_workshop01\ind_workshop01_l.p3d",
        "ca\buildings\afdum_mesto3.p3d",
        "ca\buildings\bouda_garaz.p3d",
        "ca\buildings\sara_stodola.p3d",
        "ca\buildings\sara_stodola2.p3d",
        "ca\structures\house\a_fuelstation\a_fuelstation_build.p3d",
        "ca\structures\house\housev2\housev2_02_interier.p3d",
        "ca\structures\house\housev2\housev2_04_interier.p3d",
        "ca\structures\house\housev2\housev2_04_interier_dam.p3d",
        "ca\structures\house\housev\housev_2l.p3d",
        "ca\structures_e\housea\a_office01\a_office01_ep1.p3d",
        "ca\structures_e\housec\house_c_11_ep1.p3d",
        "ca\structures_e\housec\house_c_4_dam_ep1.p3d",
        "ca\structures_e\housec\house_c_5_v1_dam_ep1.p3d",
        "ca\structures_e\housec\house_c_5_v3_dam_ep1.p3d",
        "ca\structures_e\housek\terrace_k_1_ep1.p3d",
        "dc2_houseruins\kiosk_a3\kiosk_blueking_argmnt.p3d",
        "dc2_houseruins\lights_off\generalstore\a_generalstore_01_mod.p3d",
        "dc2_houseruins\lights_off\generalstore\pmc\generalstore_01a_pmc_mod.p3d",
        "dc2_houseruins\station_house_moded\stationhouse_mod.p3d"
    ];

    ALIVE_civilianPowerBuildingTypes = ALIVE_civilianPowerBuildingTypes + [
        "a3\structures_f\ind\dieselpowerplant\dp_transformer_f.p3d",
        "ca\buildings2\misc_powerstation\misc_powerstation.p3d",
        "ca\buildings\trafostanica_velka.p3d"
    ];

    ALIVE_civilianMarineBuildingTypes = ALIVE_civilianMarineBuildingTypes + [
        "ca\buildings2\a_crane_02\a_crane_02a.p3d",
        "ca\buildings2\a_crane_02\a_crane_02b.p3d"
    ];

    ALIVE_civilianRailBuildingTypes = ALIVE_civilianRailBuildingTypes + [
        "ca\buildings2\rail_house_01\rail_house_01.p3d",
        "ca\structures\rail\rail_station_big\rail_station_big.p3d",
        "ca\structures\rail\railway\rails_bridge_40.p3d",
        "dc2_houseruins\station_house_moded\stationhouse_mod.p3d"
    ];

    ALIVE_civilianFuelBuildingTypes = ALIVE_civilianFuelBuildingTypes + [
        "a3\structures_f\ind\dieselpowerplant\dp_bigtank_f.p3d",
        "a3\structures_f\ind\dieselpowerplant\dp_smalltank_f.p3d",
        "ca\buildings2\ind_tank\ind_tankbig.p3d",
        "ca\structures\house\a_fuelstation\a_fuelstation_build.p3d"
    ];

    ALIVE_civilianConstructionBuildingTypes = ALIVE_civilianConstructionBuildingTypes + [
        "a3\structures_f\ind\airport\airport_tower_dam_f.p3d",
        "a3\structures_f\ind\dieselpowerplant\dp_mainfactory_f.p3d",
        "a3\structures_f\ind\factory\factory_main_f.p3d",
        "ca\buildings2\ind_cementworks\ind_pec\ind_pec_03.p3d",
        "ca\structures\ind_sawmill\ind_sawmill.p3d",
        "ca\structures\ind_sawmill\ind_sawmillpen.p3d",
        "dc2_houseruins\lights_off\malykomin\ind_malykomin_mod.p3d"
    ];

};
