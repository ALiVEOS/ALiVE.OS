// ALiVE 3 index v3.1, made 2026-12-31 by the ALiVE web indexer, building positions measured
private["_worldName"];

_worldName = tolower(worldName);

["SETTING UP MAP: tb_herat (ALiVE 3 index v3.1, 2026-12-31)"] call ALiVE_fnc_dump;

ALiVE_indexVersion = ["3.1", "2026-12-31", "web", true];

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

 if (tolower(_worldName) == "tb_herat") then {
    ALIVE_Indexing_Blacklist = ALIVE_Indexing_Blacklist + [
        "ha_painted\01.p3d",
        "ha_painted\02.p3d",
        "ha_painted\03.p3d",
        "ha_painted\04.p3d",
        "ha_painted\10.p3d",
        "ha_painted\11.p3d",
        "ha_painted\12.p3d",
        "ha_painted\13.p3d",
        "ha_painted\14.p3d",
        "ha_painted\15.p3d",
        "ha_painted\16.p3d",
        "ha_painted\17.p3d",
        "ha_painted\18.p3d",
        "ha_painted\19.p3d",
        "ha_painted\20.p3d",
        "ha_painted\21.p3d",
        "ha_painted\22.p3d",
        "ha_painted\24.p3d",
        "ha_painted\25.p3d",
        "ha_painted\26.p3d",
        "ha_painted\27.p3d",
        "ha_painted\28.p3d",
        "ha_painted\29.p3d",
        "ha_painted\31.p3d",
        "ha_painted\32.p3d",
        "ha_painted\33.p3d",
        "ha_painted\34.p3d",
        "ha_painted\f01.p3d",
        "ha_painted\f02.p3d",
        "ha_painted\f03.p3d",
        "ha_painted\f04.p3d",
        "ha_painted\f05.p3d",
        "ha_painted\f06.p3d",
        "ha_painted\f07.p3d",
        "ha_painted\f08.p3d",
        "ha_painted\f09.p3d",
        "ha_painted\f10.p3d",
        "ha_painted\f11.p3d",
        "ha_painted\f12.p3d",
        "ha_painted\f13.p3d",
        "ha_painted\f14.p3d",
        "ha_painted\f15.p3d",
        "ha_painted\g2.p3d",
        "ha_painted\g3.p3d",
        "me_af_lod0\me_af_hd_artemisia_dry.p3d",
        "me_af_lod0\me_af_hd_artemisia_open.p3d",
        "me_af_lod0\me_af_hd_artemisia_small.p3d",
        "me_af_lod0\me_af_hd_boxthorn_tangle.p3d",
        "me_af_lod0\me_af_hd_camelthorn_mat.p3d",
        "me_af_lod0\me_af_hd_camelthorn_scatter.p3d",
        "me_af_lod0\me_af_hd_cannabis_broad.p3d",
        "me_af_lod0\me_af_hd_cannabis_irregular.p3d",
        "me_af_lod0\me_af_hd_cannabis_patch.p3d",
        "me_af_lod0\me_af_hd_cannabis_small.p3d",
        "me_af_lod0\me_af_hd_cannabis_tall.p3d",
        "me_af_lod0\me_af_hd_caper_pad.p3d",
        "me_af_lod0\me_af_hd_ephedra_low.p3d",
        "me_af_lod0\me_af_hd_ephedra_wide.p3d",
        "me_af_lod0\me_af_hd_grass_bank.p3d",
        "me_af_lod0\me_af_hd_grass_fan.p3d",
        "me_af_lod0\me_af_hd_grass_flat.p3d",
        "me_af_lod0\me_af_hd_grass_straw.p3d",
        "me_af_lod0\me_af_hd_juniper_old.p3d",
        "me_af_lod0\me_af_hd_limb_antler.p3d",
        "me_af_lod0\me_af_hd_limb_sweep.p3d",
        "me_af_lod0\me_af_hd_litter_plane.p3d",
        "me_af_lod0\me_af_hd_litter_poplar.p3d",
        "me_af_lod0\me_af_hd_maize_patch.p3d",
        "me_af_lod0\me_af_hd_mulberry_lacuna.p3d",
        "me_af_lod0\me_af_hd_mulberry_parched.p3d",
        "me_af_lod0\me_af_hd_mulberry_yard.p3d",
        "me_af_lod0\me_af_hd_mulberry_young.p3d",
        "me_af_lod0\me_af_hd_pistachio_dry.p3d",
        "me_af_lod0\me_af_hd_pistachio_low.p3d",
        "me_af_lod0\me_af_hd_plane_old.p3d",
        "me_af_lod0\me_af_hd_poplar_shard.p3d",
        "me_af_lod0\me_af_hd_poplar_spire.p3d",
        "me_af_lod0\me_af_hd_poppy_capsules.p3d",
        "me_af_lod0\me_af_hd_poppy_pink.p3d",
        "me_af_lod0\me_af_hd_poppy_white.p3d",
        "me_af_lod0\me_af_hd_snag_candelabra.p3d",
        "me_af_lod0\me_af_hd_snag_fork.p3d",
        "me_af_lod0\me_af_hd_snag_lattice.p3d",
        "me_af_lod0\me_af_hd_snag_tall.p3d",
        "me_af_lod0\me_af_hd_straw_awn.p3d",
        "me_af_lod0\me_af_hd_straw_gust.p3d",
        "me_af_lod0\me_af_hd_tamarisk_dry.p3d",
        "me_af_lod0\me_af_hd_thorn_dead.p3d",
        "me_af_lod0\me_af_hd_thorn_dense.p3d",
        "me_af_lod0\me_af_hd_thorn_low.p3d",
        "me_af_lod0\me_af_hd_tumble_round.p3d",
        "me_af_lod0\me_af_hd_vine_full.p3d",
        "me_af_lod0\me_af_hd_vine_sparse.p3d",
        "me_af_lod0\me_af_hd_vine_young.p3d",
        "me_af_lod0\me_af_hd_weed_ditch.p3d",
        "me_af_lod0\me_af_hd_weed_dock.p3d",
        "me_af_lod0\me_af_hd_weed_road.p3d",
        "me_af_lod0\me_af_hd_weed_thistle.p3d",
        "me_af_lod0\me_af_hd_willow_bank.p3d",
        "tb_airlights\data\tb_al_bar5.p3d",
        "tb_airlights\data\tb_al_bar5m.p3d",
        "tb_airlights\data\tb_al_cross4.p3d",
        "tb_airlights\data\tb_al_edge_ww.p3d",
        "tb_airlights\data\tb_al_edge_yw.p3d",
        "tb_airlights\data\tb_al_guard.p3d",
        "tb_airlights\data\tb_al_inset.p3d",
        "tb_airlights\data\tb_al_side3.p3d",
        "tb_airlights\data\tb_al_strobe.p3d",
        "tb_herat\data\lights\tb_padflood.p3d",
        "tb_herat\data\papi\tb_papi_1.p3d",
        "tb_herat\data\papi\tb_papi_2.p3d",
        "tb_herat\data\papi\tb_papi_3.p3d",
        "tb_herat\data\papi\tb_papi_4.p3d",
        "tb_herat\data\tb_bridgedeck.p3d"
    ];

    ALIVE_militaryBuildingTypes = ALIVE_militaryBuildingTypes + [
        "a3\structures_f\mil\bagbunker\bagbunker_small_f.p3d",
        "a3\structures_f\mil\bagbunker\bagbunker_tower_f.p3d",
        "a3\structures_f\mil\offices\miloffices_v1_f.p3d",
        "a3\structures_f_enoch\military\barracks\barracks_02_f.p3d",
        "a3\structures_f_enoch\military\barracks\barracks_04_f.p3d",
        "a3\structures_f_enoch\military\barracks\barracks_05_f.p3d",
        "ca\buildings\hangar_2.p3d",
        "ca\misc_e\fort_watchtower_ep1.p3d",
        "ca\misc_e\fortified_nest_big_ep1.p3d",
        "ca\misc_e\fortified_nest_small_ep1.p3d",
        "ca\structures_e\mil\mil_barracks_ep1.p3d",
        "ca\structures_e\mil\mil_guardhouse_ep1.p3d",
        "ca\structures_e\mil\mil_hangar_ep1.p3d",
        "ca\structures_e\mil\mil_repair_center_ep1.p3d",
        "tb_bagram_tower\data\tb_bagram_tower.p3d",
        "ts_hangar\ts_hangar.p3d",
        "ts_house\ts_barracks.p3d",
        "ts_house\ts_gearroom.p3d",
        "ts_house\ts_guardbooth.p3d",
        "ts_house\ts_teamroom.p3d",
        "ts_house\ts_toc.p3d",
        "ts_house\ts_watchtower.p3d"
    ];

    ALIVE_militaryParkingBuildingTypes = ALIVE_militaryParkingBuildingTypes + [
        "a3\structures_f\mil\offices\miloffices_v1_f.p3d",
        "a3\structures_f_enoch\military\barracks\barracks_02_f.p3d",
        "a3\structures_f_enoch\military\barracks\barracks_05_f.p3d",
        "ca\buildings\hangar_2.p3d",
        "ca\structures_e\mil\mil_hangar_ep1.p3d",
        "ts_house\ts_barracks.p3d"
    ];

    ALIVE_militarySupplyBuildingTypes = ALIVE_militarySupplyBuildingTypes + [
        "a3\structures_f\mil\offices\miloffices_v1_f.p3d",
        "a3\structures_f_enoch\military\barracks\barracks_02_f.p3d",
        "a3\structures_f_enoch\military\barracks\barracks_05_f.p3d",
        "ca\buildings\hangar_2.p3d",
        "ca\structures_e\mil\mil_hangar_ep1.p3d",
        "ts_house\ts_gearroom.p3d"
    ];

    ALIVE_militaryHQBuildingTypes = ALIVE_militaryHQBuildingTypes + [
        "a3\structures_f\mil\offices\miloffices_v1_f.p3d",
        "ca\structures_e\mil\mil_hangar_ep1.p3d",
        "ts_house\ts_toc.p3d"
    ];

    ALIVE_militaryFieldworkBuildingTypes = ALIVE_militaryFieldworkBuildingTypes + [
        "ca\misc_e\fortified_nest_big_ep1.p3d",
        "ca\misc_e\fortified_nest_small_ep1.p3d",
        "ts_house\ts_watchtower.p3d"
    ];

    ALIVE_airBuildingTypes = ALIVE_airBuildingTypes + [
        "a3\structures_f\ind\airport\hangar_f.p3d",
        "a3\structures_f_exp\infrastructure\airports\airport_01_hangar_f.p3d",
        "ca\buildings\hangar_2.p3d",
        "ca\structures_e\mil\mil_hangar_ep1.p3d",
        "tb_bagram_tower\data\tb_bagram_tower.p3d",
        "ts_hangar\ts_hangar.p3d"
    ];

    ALIVE_militaryAirBuildingTypes = ALIVE_militaryAirBuildingTypes + [
        "a3\structures_f\ind\airport\hangar_f.p3d",
        "a3\structures_f_exp\infrastructure\airports\airport_01_hangar_f.p3d",
        "ca\buildings\hangar_2.p3d",
        "ca\structures_e\mil\mil_hangar_ep1.p3d",
        "tb_bagram_tower\data\tb_bagram_tower.p3d",
        "ts_hangar\ts_hangar.p3d"
    ];

    ALIVE_civilianSettlementBuildingTypes = ALIVE_civilianSettlementBuildingTypes + [
        "a3\structures_f_enoch\industrial\dieselpowerplant_01\dp_bigtank_old_f.p3d",
        "a3\structures_f_enoch\industrial\sheds\i_shed_ind_old_f.p3d",
        "a3\structures_f_exp\civilian\house_small_01\house_small_01_f.p3d",
        "a3\structures_f_exp\civilian\sheds\shed_02_f.p3d",
        "a3\structures_f_exp\commercial\market\metalshelter_02_f.p3d",
        "a3\structures_f_exp\commercial\warehouses\warehouse_03_f.p3d",
        "a3\structures_f_exp\industrial\port\warehouse_01_f.p3d",
        "ca\misc_e\camonet_east_ep1.p3d",
        "ca\misc_e\tent_east_ep1.p3d",
        "ca\structures_e\housea\a_mosque_small\a_mosque_small_1_ep1.p3d",
        "ca\structures_e\housea\a_mosque_small\a_mosque_small_2_ep1.p3d",
        "ca\structures_e\housek\house_k_1_ep1.p3d",
        "ca\structures_e\housek\house_k_3_dam_ep1.p3d",
        "ca\structures_e\housek\house_k_3_ep1.p3d",
        "ca\structures_e\housek\house_k_5_dam_ep1.p3d",
        "ca\structures_e\housek\house_k_5_ep1.p3d",
        "ca\structures_e\housek\house_k_6_dam_ep1.p3d",
        "ca\structures_e\housek\house_k_6_ep1.p3d",
        "ca\structures_e\housek\house_k_7_dam_ep1.p3d",
        "ca\structures_e\housek\house_k_7_ep1.p3d",
        "ca\structures_e\housek\house_k_8_dam_ep1.p3d",
        "ca\structures_e\housek\house_k_8_ep1.p3d",
        "ca\structures_e\housel\house_l_1_ep1.p3d",
        "ca\structures_e\housel\house_l_3_dam_ep1.p3d",
        "ca\structures_e\housel\house_l_3_ep1.p3d",
        "ca\structures_e\housel\house_l_3_ruins_ep1.p3d",
        "ca\structures_e\housel\house_l_4_dam_ep1.p3d",
        "ca\structures_e\housel\house_l_4_ep1.p3d",
        "ca\structures_e\housel\house_l_4_ruins_ep1.p3d",
        "ca\structures_e\housel\house_l_6_dam_ep1.p3d",
        "ca\structures_e\housel\house_l_6_ep1.p3d",
        "ca\structures_e\housel\house_l_6_ruins_ep1.p3d",
        "ca\structures_e\housel\house_l_7_dam_ep1.p3d",
        "ca\structures_e\housel\house_l_7_ep1.p3d",
        "ca\structures_e\housel\house_l_7_ruins_ep1.p3d",
        "ca\structures_e\housel\house_l_8_dam_ep1.p3d",
        "ca\structures_e\housel\house_l_8_ep1.p3d",
        "ca\structures_e\housel\house_l_8_ruins_ep1.p3d",
        "ca\structures_e\housel\house_l_9_ep1.p3d",
        "ca\structures_e\housel\house_l_9_ruins_ep1.p3d",
        "ca\structures_e\ind\ind_garage01\ind_garage01_ep1.p3d",
        "ca\structures_e\misc\misc_market\market_stalls_01_ep1.p3d",
        "ca\structures_e\misc\shed_m01_ep1.p3d",
        "ca\structures_e\misc\shed_w02_ep1.p3d",
        "ca\structures_e\misc\shed_w03_ep1.p3d"
    ];

    ALIVE_civilianHQBuildingTypes = ALIVE_civilianHQBuildingTypes + [
        "ca\structures_e\housea\a_mosque_small\a_mosque_small_1_ep1.p3d",
        "ca\structures_e\housek\house_k_7_dam_ep1.p3d"
    ];

    ALIVE_civilianPopulationBuildingTypes = ALIVE_civilianPopulationBuildingTypes + [
        "a3\structures_f_exp\civilian\house_small_01\house_small_01_f.p3d",
        "a3\structures_f_exp\commercial\warehouses\warehouse_03_f.p3d",
        "ca\structures_e\housea\a_mosque_small\a_mosque_small_1_ep1.p3d",
        "ca\structures_e\housea\a_mosque_small\a_mosque_small_2_ep1.p3d",
        "ca\structures_e\housek\house_k_1_ep1.p3d",
        "ca\structures_e\housek\house_k_3_dam_ep1.p3d",
        "ca\structures_e\housek\house_k_3_ep1.p3d",
        "ca\structures_e\housek\house_k_5_dam_ep1.p3d",
        "ca\structures_e\housek\house_k_5_ep1.p3d",
        "ca\structures_e\housek\house_k_6_dam_ep1.p3d",
        "ca\structures_e\housek\house_k_6_ep1.p3d",
        "ca\structures_e\housek\house_k_7_dam_ep1.p3d",
        "ca\structures_e\housek\house_k_7_ep1.p3d",
        "ca\structures_e\housek\house_k_8_dam_ep1.p3d",
        "ca\structures_e\housek\house_k_8_ep1.p3d",
        "ca\structures_e\housel\house_l_1_ep1.p3d",
        "ca\structures_e\housel\house_l_3_dam_ep1.p3d",
        "ca\structures_e\housel\house_l_3_ep1.p3d",
        "ca\structures_e\housel\house_l_4_dam_ep1.p3d",
        "ca\structures_e\housel\house_l_4_ep1.p3d",
        "ca\structures_e\housel\house_l_6_dam_ep1.p3d",
        "ca\structures_e\housel\house_l_6_ep1.p3d",
        "ca\structures_e\housel\house_l_7_dam_ep1.p3d",
        "ca\structures_e\housel\house_l_7_ep1.p3d",
        "ca\structures_e\housel\house_l_8_dam_ep1.p3d",
        "ca\structures_e\housel\house_l_8_ep1.p3d",
        "ca\structures_e\housel\house_l_9_ep1.p3d"
    ];

    ALIVE_civilianPowerBuildingTypes = ALIVE_civilianPowerBuildingTypes + [
        "a3\structures_f\ind\solarpowerplant\spp_transformer_f.p3d",
        "ca\structures_e\misc\misc_powerline\powlines_transformer1_ep1.p3d"
    ];

    ALIVE_civilianCommsBuildingTypes = ALIVE_civilianCommsBuildingTypes + [
        "a3\structures_f\ind\transmitter_tower\tbox_f.p3d",
        "ca\structures_e\misc\com_tower_ep1.p3d"
    ];

    ALIVE_civilianMarineBuildingTypes = ALIVE_civilianMarineBuildingTypes + [
        "a3\structures_f_exp\industrial\port\warehouse_02_f.p3d"
    ];

    ALIVE_civilianFuelBuildingTypes = ALIVE_civilianFuelBuildingTypes + [
        "a3\structures_f_enoch\industrial\dieselpowerplant_01\dp_bigtank_old_f.p3d",
        "ca\structures_e\ind\ind_fuelstation\ind_fuelstation_feed_ep1.p3d",
        "ca\structures_e\ind\ind_fuelstation\ind_fuelstation_shed_ep1.p3d"
    ];

};
