// ALiVE 3 index v3.1, made 2026-12-27 by the ALiVE web indexer, building positions measured
private["_worldName"];

_worldName = tolower(worldName);

["SETTING UP MAP: optre_arcadia (ALiVE 3 index v3.1, 2026-12-27)"] call ALiVE_fnc_dump;

ALiVE_indexVersion = ["3.1", "2026-12-27", "web", true];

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

ALiVE_mapCompositionType = "Pacific";

 if (tolower(_worldName) == "optre_arcadia") then {
    ALIVE_Indexing_Blacklist = ALIVE_Indexing_Blacklist + [
        "optre_buildings\cityobjects\optre_bench2.p3d",
        "optre_buildings\cityobjects\optre_dumpster_closed_01.p3d",
        "optre_buildings\cityobjects\optre_dumpster_closed_02.p3d",
        "optre_buildings\cityobjects\rectangular_plant_box.p3d",
        "optre_buildings\containers\shipping_crate_lg_locked_amg.p3d",
        "optre_buildings\containers\shipping_crate_lg_locked_bxr.p3d",
        "optre_buildings\containers\shipping_crate_lg_locked_cobb1.p3d",
        "optre_buildings\containers\shipping_crate_lg_locked_cobb2.p3d",
        "optre_buildings\containers\shipping_crate_lg_locked_cobb3.p3d",
        "optre_buildings\containers\shipping_crate_lg_locked_feud.p3d",
        "optre_buildings\containers\shipping_crate_lg_locked_jot1.p3d",
        "optre_buildings\containers\shipping_crate_lg_locked_leth.p3d",
        "optre_buildings\containers\shipping_crate_lg_locked_mt.p3d",
        "optre_buildings\containers\shipping_crate_lg_locked_nap1.p3d",
        "optre_buildings\containers\shipping_crate_lg_locked_nap2.p3d",
        "optre_buildings\containers\shipping_crate_lg_locked_sin1.p3d",
        "optre_buildings\containers\shipping_crate_lg_locked_trax1.p3d",
        "optre_buildings\containers\shipping_crate_lg_locked_trax2.p3d",
        "optre_buildings\containers\shipping_crate_lg_locked_trax3.p3d",
        "optre_buildings\containers\shipping_crate_lg_open.p3d",
        "optre_buildings\containers\shipping_crate_sm.p3d",
        "optre_buildings\containers\shipping_crate_sm_open.p3d",
        "optre_buildings\military\optre_blast_barrier.p3d",
        "optre_buildings\military\optre_industrial_fence.p3d",
        "optre_buildings\military\optre_milwall_gate.p3d",
        "optre_buildings\military\optre_milwall_gatexl.p3d",
        "optre_buildings\military\optre_milwall_hub.p3d",
        "optre_buildings\military\optre_milwall_segment.p3d",
        "optre_buildings\misc\koth_playset.p3d",
        "optre_buildings\terraces\terrace_ec1_corner_45.p3d",
        "optre_buildings\terraces\terrace_ec1_corner_45inv.p3d",
        "optre_buildings\terraces\terrace_ec1_filler.p3d",
        "optre_buildings\terraces\terrace_ec1_stairs2l.p3d",
        "optre_buildings\terraces\terrace_ec1_stairs2r.p3d",
        "optre_buildings\terraces\terrace_ec2_straight.p3d",
        "optre_buildings\terraces\terrace_nm_corner.p3d",
        "optre_buildings\terraces\terrace_nm_pedbridge.p3d",
        "optre_buildings\terraces\terrace_nm_pedend2.p3d",
        "optre_buildings\terraces\terrace_nm_ramp_l.p3d",
        "optre_buildings\terraces\terrace_nm_ramp_r.p3d",
        "optre_buildings\terraces\terrace_nm_stairs2l.p3d",
        "optre_buildings\terraces\terrace_nm_stairs2r.p3d",
        "optre_buildings\terraces\terrace_nm_straight.p3d",
        "optre_buildings\walls\districtwall_corner.p3d",
        "optre_buildings\walls\districtwall_gateway.p3d",
        "optre_buildings\walls\districtwall_straight.p3d",
        "optre_fc_fr\optre_fc_fr_pipewall_end.p3d",
        "optre_fc_fr\optre_fc_fr_pipewall_straight.p3d",
        "optre_rail\station.p3d",
        "optre_rail\track_long.p3d",
        "optre_rail\track_short.p3d",
        "optre_rail\track_turn45.p3d",
        "optre_rail\tunnel_end.p3d"
    ];

    ALIVE_militaryBuildingTypes = ALIVE_militaryBuildingTypes + [
        "a3\structures_f\ind\airport\airport_tower_f.p3d",
        "a3\structures_f\mil\barracks\i_barracks_v2_f.p3d",
        "a3\structures_f\mil\bunker\bunker_f.p3d",
        "a3\structures_f\mil\cargo\cargo_house_v2_f.p3d",
        "a3\structures_f\mil\cargo\cargo_hq_v2_f.p3d",
        "a3\structures_f\mil\cargo\cargo_patrol_v2_f.p3d",
        "a3\structures_f\mil\fortification\hbarriertower_f.p3d",
        "a3\structures_f\mil\offices\miloffices_v1_f.p3d",
        "a3\structures_f\mil\radar\radar_f.p3d",
        "a3\structures_f\mil\radar\radar_small_f.p3d",
        "a3\structures_f\research\dome_big_f.p3d",
        "a3\structures_f\research\dome_small_f.p3d",
        "a3\structures_f\research\research_house_v1_f.p3d",
        "a3\structures_f\research\research_hq_f.p3d",
        "a3\structures_f_argo\military\bunkers\bunker_01_big_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_04_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_f.p3d",
        "a3\structures_f_enoch\industrial\sawmills\sawmill_01_illuminati_tower_f.p3d",
        "a3\structures_f_enoch\military\barracks\controltower_01_f.p3d",
        "a3\structures_f_exp\industrial\port\guardhouse_01_f.p3d",
        "a3\structures_f_exp\infrastructure\airports\airport_01_controltower_f.p3d",
        "a3\structures_f_exp\infrastructure\airports\airport_02_hangar_left_f.p3d",
        "a3\structures_f_exp\infrastructure\airports\airport_02_terminal_f.p3d",
        "a3\structures_f_exp\military\barracks_01\barracks_01_grey_f.p3d",
        "a3\structures_f_exp\military\containerbases\cargo_house_v4_f.p3d",
        "a3\structures_f_exp\military\containerbases\cargo_hq_v4_f.p3d",
        "a3\structures_f_exp\military\containerbases\cargo_patrol_v4_f.p3d",
        "a3\structures_f_exp\military\containerbases\cargo_tower_v4_f.p3d",
        "a3\structures_f_exp\military\fortifications\hbarrier_01_big_tower_green_f.p3d",
        "optre_buildings\buildings\optre_guardshack_mil.p3d",
        "optre_buildings\military\optre_hard_tent_grn.p3d",
        "optre_buildings\military\optre_medical_tent_grn.p3d",
        "optre_buildings\military\optre_watchtower_jungle.p3d",
        "optre_fc_fr\optre_fc_fr_pipewall_waystation.p3d",
        "optre_fc_fr\optre_fr_bunker_main.p3d",
        "optre_fc_fr\optre_fr_bunker_ramp.p3d",
        "optre_fc_fr\optre_fr_bunker_wall.p3d"
    ];

    ALIVE_militaryParkingBuildingTypes = ALIVE_militaryParkingBuildingTypes + [
        "a3\structures_f\mil\barracks\i_barracks_v2_f.p3d",
        "a3\structures_f\mil\offices\miloffices_v1_f.p3d",
        "a3\structures_f\research\dome_big_f.p3d",
        "a3\structures_f\research\dome_small_f.p3d",
        "a3\structures_f\research\research_hq_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_04_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_f.p3d",
        "a3\structures_f_exp\infrastructure\airports\airport_02_terminal_f.p3d",
        "a3\structures_f_exp\military\barracks_01\barracks_01_grey_f.p3d",
        "a3\structures_f_exp\military\containerbases\cargo_hq_v4_f.p3d",
        "a3\structures_f_exp\military\containerbases\cargo_tower_v4_f.p3d"
    ];

    ALIVE_militarySupplyBuildingTypes = ALIVE_militarySupplyBuildingTypes + [
        "a3\structures_f\mil\barracks\i_barracks_v2_f.p3d",
        "a3\structures_f\mil\cargo\cargo_hq_v2_f.p3d",
        "a3\structures_f\mil\offices\miloffices_v1_f.p3d",
        "a3\structures_f\research\dome_big_f.p3d",
        "a3\structures_f\research\dome_small_f.p3d",
        "a3\structures_f\research\research_hq_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_04_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_f.p3d",
        "a3\structures_f_exp\infrastructure\airports\airport_02_terminal_f.p3d",
        "a3\structures_f_exp\military\barracks_01\barracks_01_grey_f.p3d",
        "a3\structures_f_exp\military\containerbases\cargo_hq_v4_f.p3d",
        "a3\structures_f_exp\military\containerbases\cargo_patrol_v4_f.p3d",
        "a3\structures_f_exp\military\containerbases\cargo_tower_v4_f.p3d",
        "optre_buildings\military\optre_hard_tent_grn.p3d",
        "optre_fc_fr\optre_fr_bunker_main.p3d"
    ];

    ALIVE_militaryHQBuildingTypes = ALIVE_militaryHQBuildingTypes + [
        "a3\structures_f\mil\barracks\i_barracks_v2_f.p3d",
        "a3\structures_f\mil\cargo\cargo_hq_v2_f.p3d",
        "a3\structures_f\mil\offices\miloffices_v1_f.p3d",
        "a3\structures_f\research\dome_big_f.p3d",
        "a3\structures_f\research\dome_small_f.p3d",
        "a3\structures_f\research\research_hq_f.p3d",
        "a3\structures_f_exp\infrastructure\airports\airport_02_terminal_f.p3d",
        "a3\structures_f_exp\military\barracks_01\barracks_01_grey_f.p3d",
        "a3\structures_f_exp\military\containerbases\cargo_hq_v4_f.p3d",
        "a3\structures_f_exp\military\containerbases\cargo_tower_v4_f.p3d",
        "optre_fc_fr\optre_fr_bunker_main.p3d"
    ];

    ALIVE_militaryFieldworkBuildingTypes = ALIVE_militaryFieldworkBuildingTypes + [
        "a3\structures_f_argo\military\bunkers\bunker_01_big_f.p3d",
        "optre_buildings\military\optre_watchtower_jungle.p3d",
        "optre_fc_fr\optre_fr_bunker_main.p3d",
        "optre_fc_fr\optre_fr_bunker_ramp.p3d",
        "optre_fc_fr\optre_fr_bunker_wall.p3d"
    ];

    ALIVE_airBuildingTypes = ALIVE_airBuildingTypes + [
        "a3\structures_f_exp\infrastructure\airports\airport_01_hangar_f.p3d",
        "a3\structures_f_exp\infrastructure\airports\airport_02_hangar_left_f.p3d",
        "a3\structures_f_exp\infrastructure\airports\airport_02_hangar_right_f.p3d"
    ];

    ALIVE_militaryAirBuildingTypes = ALIVE_militaryAirBuildingTypes + [
        "a3\structures_f_exp\infrastructure\airports\airport_01_hangar_f.p3d",
        "a3\structures_f_exp\infrastructure\airports\airport_02_hangar_left_f.p3d",
        "a3\structures_f_exp\infrastructure\airports\airport_02_hangar_right_f.p3d"
    ];

    ALiVE_HeliBuildingTypes = ALiVE_HeliBuildingTypes + [
        "a3\structures_f\mil\helipads\helipadsquare_f.p3d",
        "optre_buildings\military\optre_catwalk_helipad.p3d"
    ];

    ALIVE_militaryHeliBuildingTypes = ALIVE_militaryHeliBuildingTypes + [
        "a3\structures_f\mil\helipads\helipadsquare_f.p3d",
        "optre_buildings\military\optre_catwalk_helipad.p3d"
    ];

    ALIVE_civilianSettlementBuildingTypes = ALIVE_civilianSettlementBuildingTypes + [
        "a3\props_f_enoch\civilian\forest\deerstand_01_f.p3d",
        "a3\structures_f\civ\offices\offices_01_v1_f.p3d",
        "a3\structures_f\households\addons\i_garage_v2_f.p3d",
        "a3\structures_f\households\slum\cargo_house_slum_f.p3d",
        "a3\structures_f\households\slum\slum_house01_f.p3d",
        "a3\structures_f\households\slum\slum_house02_f.p3d",
        "a3\structures_f\households\slum\slum_house03_f.p3d",
        "a3\structures_f\households\wip\unfinished_building_01_f.p3d",
        "a3\structures_f\households\wip\unfinished_building_02_f.p3d",
        "a3\structures_f\ind\reservoirtank\reservoirtower_f.p3d",
        "a3\structures_f\ind\shed\i_shed_ind_f.p3d",
        "a3\structures_f_argo\commercial\supermarket_01\supermarket_01_malden_f.p3d",
        "a3\structures_f_enoch\industrial\coalplant_01\coalplant_01_loadinghouse_f.p3d",
        "a3\structures_f_enoch\industrial\coalplant_01\coalplant_01_mainbuilding_f.p3d",
        "a3\structures_f_enoch\industrial\dieselpowerplant_01\dp_bigtank_old_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_04_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_f.p3d",
        "a3\structures_f_enoch\industrial\houses\workshop_01_grey_f.p3d",
        "a3\structures_f_enoch\industrial\houses\workshop_02_grey_f.p3d",
        "a3\structures_f_enoch\industrial\houses\workshop_03_grey_f.p3d",
        "a3\structures_f_enoch\industrial\houses\workshop_04_grey_f.p3d",
        "a3\structures_f_enoch\industrial\sawmills\sawmill_01_f.p3d",
        "a3\structures_f_exp\civilian\sheds\shed_02_f.p3d",
        "a3\structures_f_exp\civilian\sheds\shed_03_f.p3d",
        "a3\structures_f_exp\civilian\sheds\shed_05_f.p3d",
        "a3\structures_f_exp\civilian\sheds\shed_07_f.p3d",
        "a3\structures_f_exp\civilian\slum_01\slum_01_f.p3d",
        "a3\structures_f_exp\civilian\slum_02\slum_02_f.p3d",
        "a3\structures_f_exp\civilian\slum_03\slum_03_f.p3d",
        "a3\structures_f_exp\civilian\slum_04\slum_04_f.p3d",
        "a3\structures_f_exp\civilian\slum_04\slum_04_ruins_f.p3d",
        "a3\structures_f_exp\civilian\slum_05\slum_05_f.p3d",
        "a3\structures_f_exp\commercial\multistorybuilding_01\multistorybuilding_01_f.p3d",
        "a3\structures_f_exp\commercial\multistorybuilding_03\multistorybuilding_03_f.p3d",
        "a3\structures_f_exp\commercial\multistorybuilding_04\multistorybuilding_04_f.p3d",
        "a3\structures_f_exp\commercial\supermarket_01\supermarket_01_f.p3d",
        "a3\structures_f_exp\commercial\warehouses\warehouse_03_f.p3d",
        "a3\structures_f_exp\industrial\port\warehouse_01_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_generalbuilding_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_warehouse_f.p3d",
        "a3\structures_f_exp\industrial\surfacemine_01\sm_01_shed_f.p3d",
        "optre_buildings\buildings\apartment4a.p3d",
        "optre_buildings\buildings\apartment8a.p3d",
        "optre_buildings\buildings\building01.p3d",
        "optre_buildings\buildings\building_lapartment.p3d",
        "optre_buildings\buildings\city_block_area.p3d",
        "optre_buildings\buildings\garage_uncovered_b.p3d",
        "optre_buildings\buildings\small_warehouse.p3d",
        "optre_buildings\buildings\urban_building_01.p3d",
        "optre_buildings\buildings\urban_building_02.p3d",
        "optre_buildings\buildings\urban_building_03.p3d",
        "optre_buildings\buildings\urban_building_04.p3d",
        "optre_buildings\buildings\urban_building_05.p3d",
        "optre_buildings\cityobjects\optican_kiosk_lg.p3d",
        "optre_buildings\cityobjects\optican_kiosk_sm.p3d",
        "optre_buildings\cityobjects\small_plaza.p3d",
        "optre_buildings\farm\farmhouse_1.p3d",
        "optre_buildings\towers\base_tower.p3d",
        "optre_buildings\towers\can_tower1.p3d",
        "optre_buildings\towers\can_tower2.p3d",
        "optre_buildings\towers\can_tower3.p3d",
        "optre_buildings\towers\gen_tower.p3d",
        "optre_buildings\towers\panel_tower.p3d",
        "optre_buildings\towers\sail_tower.p3d"
    ];

    ALIVE_civilianHQBuildingTypes = ALIVE_civilianHQBuildingTypes + [
        "a3\structures_f\civ\offices\offices_01_v1_f.p3d",
        "optre_buildings\buildings\urban_building_03.p3d"
    ];

    ALIVE_civilianPopulationBuildingTypes = ALIVE_civilianPopulationBuildingTypes + [
        "a3\structures_f\civ\offices\offices_01_v1_f.p3d",
        "a3\structures_f\households\slum\cargo_house_slum_f.p3d",
        "a3\structures_f\households\slum\slum_house01_f.p3d",
        "a3\structures_f\households\slum\slum_house02_f.p3d",
        "a3\structures_f\households\slum\slum_house03_f.p3d",
        "a3\structures_f\households\wip\unfinished_building_01_f.p3d",
        "a3\structures_f_argo\commercial\supermarket_01\supermarket_01_malden_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_f.p3d",
        "a3\structures_f_enoch\industrial\sawmills\sawmill_01_f.p3d",
        "a3\structures_f_exp\civilian\slum_01\slum_01_f.p3d",
        "a3\structures_f_exp\civilian\slum_02\slum_02_f.p3d",
        "a3\structures_f_exp\civilian\slum_03\slum_03_f.p3d",
        "a3\structures_f_exp\civilian\slum_05\slum_05_f.p3d",
        "a3\structures_f_exp\commercial\multistorybuilding_01\multistorybuilding_01_f.p3d",
        "a3\structures_f_exp\commercial\multistorybuilding_04\multistorybuilding_04_f.p3d",
        "a3\structures_f_exp\commercial\supermarket_01\supermarket_01_f.p3d",
        "a3\structures_f_exp\commercial\warehouses\warehouse_03_f.p3d",
        "a3\structures_f_exp\industrial\surfacemine_01\sm_01_shed_f.p3d",
        "optre_buildings\buildings\building01.p3d",
        "optre_buildings\buildings\small_warehouse.p3d",
        "optre_buildings\buildings\urban_building_01.p3d",
        "optre_buildings\buildings\urban_building_02.p3d",
        "optre_buildings\buildings\urban_building_03.p3d",
        "optre_buildings\cityobjects\optican_kiosk_lg.p3d",
        "optre_buildings\farm\farmhouse_1.p3d"
    ];

    ALIVE_civilianPowerBuildingTypes = ALIVE_civilianPowerBuildingTypes + [
        "a3\structures_f\ind\dieselpowerplant\dp_smallfactory_f.p3d",
        "a3\structures_f\ind\dieselpowerplant\dp_transformer_f.p3d",
        "a3\structures_f\ind\solarpowerplant\solarpanel_1_f.p3d",
        "a3\structures_f\ind\solarpowerplant\spp_panel_f.p3d",
        "a3\structures_f\ind\solarpowerplant\spp_tower_f.p3d",
        "a3\structures_f\ind\solarpowerplant\spp_transformer_f.p3d",
        "a3\structures_f_enoch\industrial\power\powerstation_01_f.p3d",
        "a3\structures_f_enoch\industrial\smokestacks\smokestack_01_f.p3d",
        "a3\structures_f_exp\industrial\dieselpowerplant_01\dpp_01_transformer_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_chimney_f.p3d"
    ];

    ALIVE_civilianCommsBuildingTypes = ALIVE_civilianCommsBuildingTypes + [
        "a3\structures_f\ind\transmitter_tower\communication_f.p3d",
        "a3\structures_f\ind\transmitter_tower\ttowerbig_1_f.p3d",
        "a3\structures_f\ind\transmitter_tower\ttowerbig_2_f.p3d",
        "a3\structures_f\ind\transmitter_tower\ttowersmall_1_f.p3d",
        "optre_buildings\towers\amg_tower.p3d"
    ];

    ALIVE_civilianMarineBuildingTypes = ALIVE_civilianMarineBuildingTypes + [
        "a3\structures_f_exp\industrial\port\warehouse_02_f.p3d",
        "a3\structures_f_exp\naval\piers\pierwooden_02_16m_f.p3d"
    ];

    ALIVE_civilianRailBuildingTypes = ALIVE_civilianRailBuildingTypes + [
        "optre_rail\tunnel_maint.p3d"
    ];

    ALIVE_civilianFuelBuildingTypes = ALIVE_civilianFuelBuildingTypes + [
        "a3\structures_f\ind\dieselpowerplant\dp_bigtank_f.p3d",
        "a3\structures_f\ind\dieselpowerplant\dp_smalltank_f.p3d",
        "a3\structures_f_enoch\industrial\dieselpowerplant_01\dp_bigtank_old_f.p3d",
        "a3\structures_f_enoch\industrial\dieselpowerplant_01\dp_smalltank_old_f.p3d",
        "a3\structures_f_exp\industrial\port\storagetank_01_small_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_crystallizertowers_f.p3d"
    ];

    ALIVE_civilianConstructionBuildingTypes = ALIVE_civilianConstructionBuildingTypes + [
        "a3\structures_f\dominants\wip\wip_f.p3d",
        "a3\structures_f\ind\crane\crane_f.p3d",
        "a3\structures_f_enoch\industrial\coalplant_01\coalplant_01_mainbuilding_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_04_f.p3d",
        "a3\structures_f_enoch\industrial\sawmills\sawmill_01_f.p3d",
        "a3\structures_f_exp\industrial\dieselpowerplant_01\dpp_01_smallfactory_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_boilerbuilding_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_clarifier_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_condenser_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_crystallizer_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_diffuser_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_heap_bagasse_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_washer_f.p3d"
    ];

};
