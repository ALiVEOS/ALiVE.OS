// ALiVE 3 index v3.1, made 2026-10-16 by the ALiVE web indexer, building positions measured
private["_worldName"];

_worldName = tolower(worldName);

["SETTING UP MAP: dagger_island_summer (ALiVE 3 index v3.1, 2026-10-16)"] call ALiVE_fnc_dump;

ALiVE_indexVersion = ["3.1", "2026-10-16", "web", true];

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

 if (tolower(_worldName) == "dagger_island_summer") then {
    ALIVE_Indexing_Blacklist = ALIVE_Indexing_Blacklist + [
        "a3\air_f\heli_light_02\heli_light_02_wreck_f.p3d",
        "a3\air_f_beta\heli_attack_01\heli_attack_01_wreck_f.p3d",
        "a3\air_f_beta\heli_transport_01\heli_transport_01_wreck_f.p3d",
        "a3\air_f_beta\heli_transport_02\heli_transport_02_wreck_f.p3d",
        "a3\air_f_exp\vtol_01\vtol_01_vehicle_wreck_f.p3d",
        "a3\air_f_gamma\plane_fighter_03\plane_fighter_03_wreck_f.p3d",
        "a3\air_f_heli\heli_transport_03\heli_transport_03_wreck_f.p3d",
        "a3\animals_f\fishes\data\anim\catshark_skeleton.p3d",
        "a3\characters_f_tank\uniforms\u_tank_crew_f.p3d",
        "a3\props_f_aow\items\decorative\foldedflag_01_f.p3d",
        "a3\props_f_enoch\military\decontamination\pressurehose_01_curveshort_f.p3d",
        "a3\props_f_enoch\military\decontamination\pressurehose_01_sbend_f.p3d",
        "a3\props_f_enoch\military\decontamination\pressurehose_01_straightshort_f.p3d",
        "a3\props_f_enoch\military\decontamination\tarp_01_large_black_f.p3d",
        "a3\props_f_enoch\military\decontamination\tarp_01_large_green_f.p3d",
        "a3\props_f_exp\military\camps\device_slingloadable_f.p3d",
        "a3\soft_f_beta\truck_01\truck_01_wreck_f.p3d",
        "a3\soft_f_gamma\truck_01\truck_01_box_wreck_f.p3d",
        "a3\soft_f_gamma\truck_01\truck_01_fuel_wreck_f.p3d",
        "a3\soft_f_gamma\truck_01\truck_01_mover_wreck_f.p3d",
        "a3\structures_f\training\steel_plate_f.p3d",
        "a3\structures_f_tank\military\fortifications\dragonsteeth_01_4x2_new_f.p3d",
        "a3\weapons_f\chemlight\chemlight_green_lit.p3d",
        "a3\weapons_f\chemlight\chemlight_yellow_lit.p3d",
        "a3\weapons_f\debris.p3d",
        "a3\weapons_f\items\medikit.p3d",
        "drc_custom_billboards\drc_amphibrange_billboard.p3d",
        "drc_custom_billboards\drc_armory_billboard.p3d",
        "drc_custom_billboards\drc_be_deadly_billboard.p3d",
        "drc_custom_billboards\drc_boatramps_billboard.p3d",
        "drc_custom_billboards\drc_briefingarea_billboard.p3d",
        "drc_custom_billboards\drc_campdagger_billboard.p3d",
        "drc_custom_billboards\drc_campdaggermap_billboard.p3d",
        "drc_custom_billboards\drc_commplan_billboard.p3d",
        "drc_custom_billboards\drc_commstower_billboard.p3d",
        "drc_custom_billboards\drc_dagger22_billboard.p3d",
        "drc_custom_billboards\drc_deepdivearea_billboard.p3d",
        "drc_custom_billboards\drc_ditcflag_billboard.p3d",
        "drc_custom_billboards\drc_diveopsdock_billboard.p3d",
        "drc_custom_billboards\drc_divetown_billboard.p3d",
        "drc_custom_billboards\drc_donotenter_billboard.p3d",
        "drc_custom_billboards\drc_drr1_billboard.p3d",
        "drc_custom_billboards\drc_drr2_billboard.p3d",
        "drc_custom_billboards\drc_drr3_billboard.p3d",
        "drc_custom_billboards\drc_drr4_billboard.p3d",
        "drc_custom_billboards\drc_drr5_billboard.p3d",
        "drc_custom_billboards\drc_drr6_billboard.p3d",
        "drc_custom_billboards\drc_drr7_billboard.p3d",
        "drc_custom_billboards\drc_fobjackal_billboard.p3d",
        "drc_custom_billboards\drc_ftxrange_billboard.p3d",
        "drc_custom_billboards\drc_heloairfield_billboard.p3d",
        "drc_custom_billboards\drc_impactarea_billboard.p3d",
        "drc_custom_billboards\drc_islandmap_billboard.p3d",
        "drc_custom_billboards\drc_mobilerange1_billboard.p3d",
        "drc_custom_billboards\drc_mobilerange2_billboard.p3d",
        "drc_custom_billboards\drc_motorpool_billboard.p3d",
        "drc_custom_billboards\drc_moutfacility_billboard.p3d",
        "drc_custom_billboards\drc_moutgrg_billboard.p3d",
        "drc_custom_billboards\drc_objalphagrg_billboard.p3d",
        "drc_custom_billboards\drc_objbravogrg_billboard.p3d",
        "drc_custom_billboards\drc_objcharliegrg_billboard.p3d",
        "drc_custom_billboards\drc_objdeltagrg_billboard.p3d",
        "drc_custom_billboards\drc_objechogrg_billboard.p3d",
        "drc_custom_billboards\drc_objectivealpha_billboard.p3d",
        "drc_custom_billboards\drc_objectivebravo_billboard.p3d",
        "drc_custom_billboards\drc_objectivecharlie_billboard.p3d",
        "drc_custom_billboards\drc_objectivedelta_billboard.p3d",
        "drc_custom_billboards\drc_objectiveecho_billboard.p3d",
        "drc_custom_billboards\drc_objectivefoxtrot_billboard.p3d",
        "drc_custom_billboards\drc_objectivegolf_billboard.p3d",
        "drc_custom_billboards\drc_objfoxtrotgrg_billboard.p3d",
        "drc_custom_billboards\drc_objgolfgrg_billboard.p3d",
        "drc_custom_billboards\drc_oplynch_billboard.p3d",
        "drc_custom_billboards\drc_opnorth_billboard.p3d",
        "drc_custom_billboards\drc_opromad_billboard.p3d",
        "drc_custom_billboards\drc_opsouth_billboard.p3d",
        "drc_custom_billboards\drc_rangea1_billboard.p3d",
        "drc_custom_billboards\drc_rangea2_billboard.p3d",
        "drc_custom_billboards\drc_rangea3_billboard.p3d",
        "drc_custom_billboards\drc_rangea4_billboard.p3d",
        "drc_custom_billboards\drc_rangeb1_billboard.p3d",
        "drc_custom_billboards\drc_rangeb2_billboard.p3d",
        "drc_custom_billboards\drc_rangec1_billboard.p3d",
        "drc_custom_billboards\drc_rangecomplexmap_billboard.p3d",
        "drc_custom_billboards\drc_rangefacility_billboard.p3d",
        "drc_custom_billboards\drc_rivronops_billboard.p3d",
        "drc_custom_billboards\drc_shoothouse_billboard.p3d",
        "drc_custom_billboards\drc_sniperrange_billboard.p3d",
        "drc_custom_billboards\drc_sotacc_billboard.p3d",
        "drc_custom_billboards\drc_stagingarea_billboard.p3d",
        "drc_custom_billboards\drc_trainingunit_billboard.p3d",
        "drc_custom_billboards\drc_trenchcomplex_billboard.p3d",
        "drc_custom_billboards\drc_victoryairbase_billboard.p3d",
        "drc_custom_billboards\drc_victoryairbasemap_billboard.p3d",
        "drc_custom_billboards\drc_viperairbase_billboard.p3d",
        "drc_custom_billboards\drc_viperairbasemap_billboard.p3d",
        "drc_custom_billboards\drc_zeusr1_billboard.p3d",
        "drc_custom_billboards\drc_zeusr2_billboard.p3d",
        "drc_custom_billboards\drc_zeusr3_billboard.p3d",
        "drc_custom_billboards\drc_zeusr4_billboard.p3d",
        "drc_custom_billboards\drc_zeusr5_billboard.p3d"
    ];

    ALIVE_militaryBuildingTypes = ALIVE_militaryBuildingTypes + [
        "a3\structures_f\ind\airport\airport_tower_f.p3d",
        "a3\structures_f\mil\cargo\cargo_house_v1_f.p3d",
        "a3\structures_f\mil\cargo\cargo_house_v2_f.p3d",
        "a3\structures_f\mil\cargo\cargo_patrol_v1_f.p3d",
        "a3\structures_f\mil\cargo\cargo_patrol_v2_f.p3d",
        "a3\structures_f\mil\cargo\cargo_tower_v1_f.p3d",
        "a3\structures_f\mil\cargo\medevac_house_v1_f.p3d",
        "a3\structures_f\mil\offices\miloffices_v1_f.p3d",
        "a3\structures_f\mil\radar\radar_f.p3d",
        "a3\structures_f\mil\radar\radar_small_f.p3d",
        "a3\structures_f_argo\military\bunkers\bunker_01_big_f.p3d",
        "a3\structures_f_argo\military\bunkers\bunker_01_hq_f.p3d",
        "a3\structures_f_argo\military\bunkers\bunker_01_small_f.p3d",
        "a3\structures_f_argo\military\bunkers\bunker_01_tall_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_ruins_f.p3d",
        "a3\structures_f_enoch\military\airfield\controltower_02_f.p3d",
        "a3\structures_f_enoch\military\barracks\barracks_02_f.p3d",
        "a3\structures_f_enoch\military\barracks\barracks_03_f.p3d",
        "a3\structures_f_enoch\military\barracks\barracks_04_f.p3d",
        "a3\structures_f_enoch\military\barracks\controltower_01_f.p3d",
        "a3\structures_f_enoch\military\barracks\guardtower_01_f.p3d",
        "a3\structures_f_enoch\military\camps\cargoplatform_01_f.p3d",
        "a3\structures_f_enoch\military\radar\mobileradar_01_radar_f.p3d",
        "a3\structures_f_enoch\military\radar\radar_01_cooler_f.p3d",
        "a3\structures_f_exp\infrastructure\airports\airport_02_controltower_f.p3d",
        "a3\structures_f_exp\infrastructure\airports\airport_02_hangar_left_f.p3d",
        "a3\structures_f_exp\infrastructure\airports\airport_02_terminal_f.p3d",
        "a3\structures_f_exp\military\fortifications\bagbunker_01_small_green_f.p3d",
        "a3\structures_f_exp\military\fortifications\hbarrier_01_big_tower_green_f.p3d",
        "a3\structures_f_exp\military\fortifications\hbarrier_01_tower_green_f.p3d",
        "a3\structures_f_exp\military\pillboxes\pillboxbunker_01_big_f.p3d",
        "a3\structures_f_exp\military\pillboxes\pillboxbunker_01_hex_f.p3d",
        "a3\structures_f_exp\military\pillboxes\pillboxbunker_01_rectangle_f.p3d",
        "a3\structures_f_orange\humanitarian\camps\medicaltent_01_floor_dark_f.p3d",
        "a3\supplies_f_heli\slingload\slingload_01_repair_f.p3d"
    ];

    ALIVE_militaryParkingBuildingTypes = ALIVE_militaryParkingBuildingTypes + [
        "a3\structures_f\mil\cargo\cargo_tower_v1_f.p3d",
        "a3\structures_f\mil\offices\miloffices_v1_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_f.p3d",
        "a3\structures_f_enoch\military\barracks\barracks_02_f.p3d",
        "a3\structures_f_exp\infrastructure\airports\airport_02_terminal_f.p3d"
    ];

    ALIVE_militarySupplyBuildingTypes = ALIVE_militarySupplyBuildingTypes + [
        "a3\structures_f\mil\cargo\cargo_tower_v1_f.p3d",
        "a3\structures_f\mil\offices\miloffices_v1_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_f.p3d",
        "a3\structures_f_enoch\military\barracks\barracks_02_f.p3d",
        "a3\structures_f_exp\infrastructure\airports\airport_02_terminal_f.p3d",
        "a3\structures_f_exp\military\fortifications\bagbunker_01_small_green_f.p3d"
    ];

    ALIVE_militaryHQBuildingTypes = ALIVE_militaryHQBuildingTypes + [
        "a3\structures_f\mil\cargo\cargo_tower_v1_f.p3d",
        "a3\structures_f\mil\offices\miloffices_v1_f.p3d",
        "a3\structures_f_exp\infrastructure\airports\airport_02_terminal_f.p3d"
    ];

    ALIVE_militaryFieldworkBuildingTypes = ALIVE_militaryFieldworkBuildingTypes + [
        "a3\structures_f_argo\military\bunkers\bunker_01_big_f.p3d",
        "a3\structures_f_argo\military\bunkers\bunker_01_hq_f.p3d",
        "a3\structures_f_argo\military\bunkers\bunker_01_small_f.p3d",
        "a3\structures_f_argo\military\bunkers\bunker_01_tall_f.p3d",
        "a3\structures_f_enoch\military\barracks\guardtower_01_f.p3d",
        "a3\structures_f_exp\military\fortifications\bagbunker_01_small_green_f.p3d",
        "a3\structures_f_exp\military\pillboxes\pillboxbunker_01_big_f.p3d",
        "a3\structures_f_exp\military\pillboxes\pillboxbunker_01_hex_f.p3d",
        "a3\structures_f_exp\military\pillboxes\pillboxbunker_01_rectangle_f.p3d"
    ];

    ALIVE_airBuildingTypes = ALIVE_airBuildingTypes + [
        "a3\structures_f\ind\airport\hangar_f.p3d",
        "a3\structures_f\mil\tenthangar\tenthangar_v1_f.p3d",
        "a3\structures_f_exp\infrastructure\airports\airport_02_hangar_left_f.p3d",
        "a3\structures_f_exp\infrastructure\airports\airport_02_hangar_right_f.p3d"
    ];

    ALIVE_militaryAirBuildingTypes = ALIVE_militaryAirBuildingTypes + [
        "a3\structures_f\ind\airport\hangar_f.p3d",
        "a3\structures_f\mil\tenthangar\tenthangar_v1_f.p3d",
        "a3\structures_f_exp\infrastructure\airports\airport_02_hangar_left_f.p3d",
        "a3\structures_f_exp\infrastructure\airports\airport_02_hangar_right_f.p3d"
    ];

    ALiVE_HeliBuildingTypes = ALiVE_HeliBuildingTypes + [
        "a3\structures_f\mil\helipads\helipadcircle_f.p3d",
        "a3\structures_f\mil\helipads\helipadrescue_f.p3d",
        "a3\structures_f\mil\helipads\helipadsquare_f.p3d"
    ];

    ALIVE_militaryHeliBuildingTypes = ALIVE_militaryHeliBuildingTypes + [
        "a3\structures_f\mil\helipads\helipadcircle_f.p3d",
        "a3\structures_f\mil\helipads\helipadrescue_f.p3d",
        "a3\structures_f\mil\helipads\helipadsquare_f.p3d"
    ];

    ALIVE_civilianSettlementBuildingTypes = ALIVE_civilianSettlementBuildingTypes + [
        "a3\props_f_enoch\civilian\forest\deerstand_01_f.p3d",
        "a3\props_f_enoch\civilian\forest\deerstand_02_f.p3d",
        "a3\structures_f\civ\chapels\chapel_v2_ruins_f.p3d",
        "a3\structures_f\households\addons\i_garage_v1_dam_f.p3d",
        "a3\structures_f\households\addons\i_garage_v2_f.p3d",
        "a3\structures_f\households\house_big01\d_house_big_01_v1_f.p3d",
        "a3\structures_f\households\house_big01\i_house_big_01_v1_f.p3d",
        "a3\structures_f\households\house_big01\i_house_big_01_v2_f.p3d",
        "a3\structures_f\households\house_big02\i_house_big_02_v2_f.p3d",
        "a3\structures_f\households\house_big02\i_house_big_02_v3_f.p3d",
        "a3\structures_f\households\house_shop01\i_shop_01_v1_f.p3d",
        "a3\structures_f\households\house_shop01\i_shop_01_v2_f.p3d",
        "a3\structures_f\households\house_shop01\i_shop_01_v3_f.p3d",
        "a3\structures_f\households\house_shop02\i_shop_02_v2_f.p3d",
        "a3\structures_f\households\house_shop02\i_shop_02_v3_f.p3d",
        "a3\structures_f\households\house_small01\i_house_small_01_v2_f.p3d",
        "a3\structures_f\households\house_small02\d_house_small_02_v1_f.p3d",
        "a3\structures_f\households\house_small02\i_house_small_02_v1_f.p3d",
        "a3\structures_f\households\house_small02\i_house_small_02_v2_f.p3d",
        "a3\structures_f\households\house_small02\i_house_small_02_v3_f.p3d",
        "a3\structures_f\households\house_small03\i_house_small_03_v1_f.p3d",
        "a3\structures_f\households\stone_big\d_stone_housebig_v1_f.p3d",
        "a3\structures_f\households\stone_big\i_stone_housebig_v1_dam_f.p3d",
        "a3\structures_f\households\stone_big\i_stone_housebig_v2_dam_f.p3d",
        "a3\structures_f\households\stone_big\i_stone_housebig_v2_f.p3d",
        "a3\structures_f\households\stone_big\i_stone_housebig_v3_dam_f.p3d",
        "a3\structures_f\households\stone_big\i_stone_housebig_v3_f.p3d",
        "a3\structures_f\households\stone_shed\i_stone_shed_v1_dam_f.p3d",
        "a3\structures_f\households\stone_shed\i_stone_shed_v1_f.p3d",
        "a3\structures_f\households\stone_small\i_stone_housesmall_v1_dam_f.p3d",
        "a3\structures_f\households\stone_small\i_stone_housesmall_v1_f.p3d",
        "a3\structures_f\households\stone_small\i_stone_housesmall_v2_dam_f.p3d",
        "a3\structures_f\households\stone_small\i_stone_housesmall_v2_f.p3d",
        "a3\structures_f\households\stone_small\i_stone_housesmall_v3_dam_f.p3d",
        "a3\structures_f\households\wip\unfinished_building_01_f.p3d",
        "a3\structures_f\households\wip\unfinished_building_02_f.p3d",
        "a3\structures_f_argo\civilian\house_big01\i_house_big_01_b_blue_f.p3d",
        "a3\structures_f_argo\civilian\house_big01\i_house_big_01_b_brown_f.p3d",
        "a3\structures_f_argo\civilian\house_big01\i_house_big_01_b_pink_f.p3d",
        "a3\structures_f_argo\civilian\house_big01\i_house_big_01_b_white_f.p3d",
        "a3\structures_f_argo\civilian\house_big02\i_house_big_02_b_blue_f.p3d",
        "a3\structures_f_argo\civilian\house_big02\i_house_big_02_b_brown_f.p3d",
        "a3\structures_f_argo\civilian\house_big02\i_house_big_02_b_white_f.p3d",
        "a3\structures_f_argo\civilian\house_big02\i_house_big_02_b_yellow_f.p3d",
        "a3\structures_f_argo\civilian\house_small01\i_house_small_01_b_blue_f.p3d",
        "a3\structures_f_argo\civilian\house_small01\i_house_small_01_b_pink_f.p3d",
        "a3\structures_f_argo\civilian\house_small01\i_house_small_01_b_whiteblue_f.p3d",
        "a3\structures_f_argo\civilian\house_small01\i_house_small_01_b_yellow_f.p3d",
        "a3\structures_f_argo\civilian\house_small02\i_house_small_02_b_blue_f.p3d",
        "a3\structures_f_argo\civilian\house_small02\i_house_small_02_b_yellow_f.p3d",
        "a3\structures_f_argo\civilian\house_small02\i_house_small_02_c_blue_f.p3d",
        "a3\structures_f_argo\civilian\stone_house_big_01\i_stone_house_big_01_b_clay_f.p3d",
        "a3\structures_f_argo\civilian\stone_shed_01\i_stone_shed_01_b_clay_f.p3d",
        "a3\structures_f_argo\civilian\stone_shed_01\i_stone_shed_01_b_raw_f.p3d",
        "a3\structures_f_argo\commercial\shop_02\i_shop_02_b_white_f.p3d",
        "a3\structures_f_enoch\civilian\camps\camp_house_01_brown_f.p3d",
        "a3\structures_f_enoch\civilian\camps\camp_house_01_brown_ruins_f.p3d",
        "a3\structures_f_enoch\cultural\chapel_02\chapel_02_white_damaged_f.p3d",
        "a3\structures_f_enoch\cultural\orthodoxchurches\orthodoxchurch_03_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\coalplant_01\coalplant_01_loadinghouse_f.p3d",
        "a3\structures_f_enoch\industrial\coalplant_01\coalplant_01_loadinghouse_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\coalplant_01\coalplant_01_mainbuilding_f.p3d",
        "a3\structures_f_enoch\industrial\dieselpowerplant_01\dp_bigtank_old_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garagerow_01_large_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garagerow_01_large_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garagerow_01_small_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\houses\factory_02_f.p3d",
        "a3\structures_f_exp\commercial\fuelstation_01\fuelstation_01_shop_f.p3d",
        "a3\structures_f_exp\commercial\market\metalshelter_02_f.p3d",
        "a3\structures_f_exp\commercial\market\metalshelter_02_ruins_f.p3d",
        "a3\structures_f_exp\commercial\warehouses\warehouse_03_f.p3d",
        "a3\structures_f_exp\industrial\port\warehouse_01_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_warehouse_f.p3d",
        "a3\structures_f_exp\industrial\surfacemine_01\sm_01_shed_f.p3d"
    ];

    ALIVE_civilianHQBuildingTypes = ALIVE_civilianHQBuildingTypes + [
        "a3\structures_f_argo\civilian\house_big01\i_house_big_01_b_blue_f.p3d",
        "a3\structures_f_argo\civilian\house_big01\i_house_big_01_b_brown_f.p3d",
        "a3\structures_f_argo\civilian\house_big01\i_house_big_01_b_pink_f.p3d",
        "a3\structures_f_argo\civilian\house_big02\i_house_big_02_b_yellow_f.p3d"
    ];

    ALIVE_civilianPopulationBuildingTypes = ALIVE_civilianPopulationBuildingTypes + [
        "a3\structures_f\households\house_big01\i_house_big_01_v1_f.p3d",
        "a3\structures_f\households\house_big01\i_house_big_01_v2_f.p3d",
        "a3\structures_f\households\house_big02\i_house_big_02_v2_f.p3d",
        "a3\structures_f\households\house_big02\i_house_big_02_v3_f.p3d",
        "a3\structures_f\households\house_shop01\i_shop_01_v1_f.p3d",
        "a3\structures_f\households\house_shop01\i_shop_01_v2_f.p3d",
        "a3\structures_f\households\house_shop01\i_shop_01_v3_f.p3d",
        "a3\structures_f\households\house_shop02\i_shop_02_v2_f.p3d",
        "a3\structures_f\households\house_shop02\i_shop_02_v3_f.p3d",
        "a3\structures_f\households\house_small01\i_house_small_01_v2_f.p3d",
        "a3\structures_f\households\house_small02\i_house_small_02_v1_f.p3d",
        "a3\structures_f\households\house_small02\i_house_small_02_v2_f.p3d",
        "a3\structures_f\households\house_small02\i_house_small_02_v3_f.p3d",
        "a3\structures_f\households\house_small03\i_house_small_03_v1_f.p3d",
        "a3\structures_f\households\stone_big\i_stone_housebig_v1_dam_f.p3d",
        "a3\structures_f\households\stone_big\i_stone_housebig_v2_dam_f.p3d",
        "a3\structures_f\households\stone_big\i_stone_housebig_v2_f.p3d",
        "a3\structures_f\households\stone_big\i_stone_housebig_v3_dam_f.p3d",
        "a3\structures_f\households\stone_big\i_stone_housebig_v3_f.p3d",
        "a3\structures_f\households\stone_shed\i_stone_shed_v1_f.p3d",
        "a3\structures_f\households\stone_small\i_stone_housesmall_v1_dam_f.p3d",
        "a3\structures_f\households\stone_small\i_stone_housesmall_v1_f.p3d",
        "a3\structures_f\households\stone_small\i_stone_housesmall_v2_dam_f.p3d",
        "a3\structures_f\households\stone_small\i_stone_housesmall_v2_f.p3d",
        "a3\structures_f\households\stone_small\i_stone_housesmall_v3_dam_f.p3d",
        "a3\structures_f\households\wip\unfinished_building_01_f.p3d",
        "a3\structures_f_argo\civilian\house_big01\i_house_big_01_b_blue_f.p3d",
        "a3\structures_f_argo\civilian\house_big01\i_house_big_01_b_brown_f.p3d",
        "a3\structures_f_argo\civilian\house_big01\i_house_big_01_b_pink_f.p3d",
        "a3\structures_f_argo\civilian\house_big01\i_house_big_01_b_white_f.p3d",
        "a3\structures_f_argo\civilian\house_big02\i_house_big_02_b_blue_f.p3d",
        "a3\structures_f_argo\civilian\house_big02\i_house_big_02_b_brown_f.p3d",
        "a3\structures_f_argo\civilian\house_big02\i_house_big_02_b_white_f.p3d",
        "a3\structures_f_argo\civilian\house_big02\i_house_big_02_b_yellow_f.p3d",
        "a3\structures_f_argo\civilian\house_small01\i_house_small_01_b_blue_f.p3d",
        "a3\structures_f_argo\civilian\house_small01\i_house_small_01_b_pink_f.p3d",
        "a3\structures_f_argo\civilian\house_small01\i_house_small_01_b_whiteblue_f.p3d",
        "a3\structures_f_argo\civilian\house_small01\i_house_small_01_b_yellow_f.p3d",
        "a3\structures_f_argo\civilian\house_small02\i_house_small_02_b_blue_f.p3d",
        "a3\structures_f_argo\civilian\house_small02\i_house_small_02_b_yellow_f.p3d",
        "a3\structures_f_argo\civilian\house_small02\i_house_small_02_c_blue_f.p3d",
        "a3\structures_f_argo\civilian\stone_house_big_01\i_stone_house_big_01_b_clay_f.p3d",
        "a3\structures_f_argo\civilian\stone_shed_01\i_stone_shed_01_b_raw_f.p3d",
        "a3\structures_f_argo\commercial\shop_02\i_shop_02_b_white_f.p3d",
        "a3\structures_f_enoch\civilian\camps\camp_house_01_brown_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garagerow_01_large_f.p3d",
        "a3\structures_f_exp\commercial\fuelstation_01\fuelstation_01_shop_f.p3d",
        "a3\structures_f_exp\commercial\warehouses\warehouse_03_f.p3d",
        "a3\structures_f_exp\industrial\surfacemine_01\sm_01_shed_f.p3d"
    ];

    ALIVE_civilianPowerBuildingTypes = ALIVE_civilianPowerBuildingTypes + [
        "a3\structures_f_enoch\industrial\houses\waterstation_01_f.p3d",
        "a3\structures_f_enoch\industrial\power\powerstation_01_f.p3d",
        "a3\structures_f_enoch\military\radar\mobileradar_01_generator_f.p3d"
    ];

    ALIVE_civilianCommsBuildingTypes = ALIVE_civilianCommsBuildingTypes + [
        "a3\structures_f\ind\transmitter_tower\tbox_f.p3d",
        "a3\structures_f\ind\transmitter_tower\ttowerbig_1_f.p3d",
        "a3\structures_f\ind\transmitter_tower\ttowerbig_2_f.p3d",
        "a3\structures_f\ind\transmitter_tower\ttowersmall_1_f.p3d"
    ];

    ALIVE_civilianMarineBuildingTypes = ALIVE_civilianMarineBuildingTypes + [
        "a3\structures_f\dominants\lighthouse\lighthouse_f.p3d",
        "a3\structures_f\naval\piers\pier_f.p3d",
        "a3\structures_f\naval\piers\pier_small_f.p3d",
        "a3\structures_f_exp\industrial\port\mobilecrane_01_f.p3d",
        "a3\structures_f_exp\industrial\port\warehouse_02_f.p3d",
        "a3\structures_f_exp\naval\piers\pierwooden_01_10m_norails_f.p3d"
    ];

    ALIVE_civilianFuelBuildingTypes = ALIVE_civilianFuelBuildingTypes + [
        "a3\structures_f\ind\dieselpowerplant\dp_smalltank_f.p3d",
        "a3\structures_f\ind\reservoirtank\reservoirtank_airport_f.p3d",
        "a3\structures_f_argo\commercial\fuelstation_01\fuelstation_01_pump_malevil_f.p3d",
        "a3\structures_f_exp\industrial\port\storagetank_01_large_f.p3d"
    ];

    ALIVE_civilianConstructionBuildingTypes = ALIVE_civilianConstructionBuildingTypes + [
        "a3\structures_f\ind\factory\factory_main_f.p3d",
        "a3\structures_f_enoch\industrial\coalplant_01\coalplant_01_mainbuilding_f.p3d",
        "a3\structures_f_enoch\infrastructure\bridges\bridge_metal_01_25m_f.p3d"
    ];

};
