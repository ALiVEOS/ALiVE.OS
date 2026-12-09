// ALiVE 3 index v3.1, made 2026-12-07 by the ALiVE web indexer, building positions measured
private["_worldName"];

_worldName = tolower(worldName);

["SETTING UP MAP: 3rdmap_niger_terrain (ALiVE 3 index v3.1, 2026-12-07)"] call ALiVE_fnc_dump;

ALiVE_indexVersion = ["3.1", "2026-12-07", "web", true];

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

 if (tolower(_worldName) == "3rdmap_niger_terrain") then {
    ALIVE_Indexing_Blacklist = ALIVE_Indexing_Blacklist + [
        "a3\roads_f\roads\road_w10_a5_73_r200.p3d",
        "a3\roads_f\roads_new\road_w10_a19_392_r65.p3d",
        "a3\roads_f\roads_new\road_w10_a51_566_r20.p3d",
        "a3\roads_f\roads_new\road_w10_a9_549_r60.p3d",
        "a3\roads_f\roads_new\road_w10_a9_897_r55.p3d",
        "a3\roads_f\roads_new\road_w10_l10_term.p3d",
        "ca\structures_e\ind\ind_oil_mine\ind_oil_tower_ruins_ep1.p3d",
        "jbad_misc\misc_opium\jbad_rawopium.p3d",
        "jbad_structures\ind\ind_coltan_mine\jbad_misc_coltan_sand_heap.p3d",
        "jbad_structures\opxmisc2\gate\jbad_opx2_gateblue.p3d",
        "jbad_structures\opxmisc2\gate\jbad_opx2_gategreen.p3d",
        "jbad_structures\opxmisc2\gate\jbad_opx2_gatered.p3d",
        "jbad_structures\opxmisc2\wall\jbad_opx2_wall4.p3d",
        "jbad_structures\opxmisc2\wall\jbad_opx2_wall4_pillar.p3d",
        "jbad_structures\opxmisc2\wall\jbad_opx2_wall4b.p3d",
        "jbad_structures\opxmisc2\wall\jbad_opx2_wall6.p3d",
        "jbad_structures\opxmisc2\wall\jbad_opx2_wall6_pillar.p3d",
        "jbad_structures\opxmisc2\wall\jbad_opx2_wall8.p3d",
        "jbad_structures\sidewalks\jbad_sidewalk.p3d",
        "jbad_structures\sidewalks\jbad_sidewalklong.p3d",
        "jbad_structures\walls\fences\jbad_fencepost_end.p3d",
        "jbad_structures\walls\wall_l\jbad_wall_l_mosque_1.p3d",
        "jbad_structures\walls\wall_l\jbad_wall_l_mosque_2.p3d",
        "jbad_structures\walls\wall_l\jbad_wallentrance.p3d",
        "jbad_structures\walls\wall_l\jbad_wallwin.p3d",
        "jbad_vehicles\trucks\jbad_trailerbox.p3d"
    ];

    ALIVE_militaryBuildingTypes = ALIVE_militaryBuildingTypes + [
        "a3\structures_f\mil\fortification\hbarriertower_f.p3d",
        "a3\structures_f_enoch\civilian\police\policestation_01_f.p3d",
        "a3\structures_f_enoch\military\airfield\servicehangar_01_l_f.p3d",
        "a3\structures_f_enoch\military\airfield\servicehangar_01_r_f.p3d",
        "a3\structures_f_enoch\military\barracks\barracks_03_f.p3d",
        "a3\structures_f_enoch\military\barracks\barracks_04_f.p3d",
        "a3\structures_f_enoch\military\barracks\guardtower_02_f.p3d",
        "a3\structures_f_exp\infrastructure\airports\airport_01_controltower_f.p3d",
        "a3\structures_f_exp\infrastructure\airports\airport_02_controltower_f.p3d",
        "a3\structures_f_exp\military\emplacements\emplacementgun_01_d_mossy_f.p3d",
        "a3\structures_f_orange\humanitarian\camps\medicaltent_01_f.p3d",
        "ca\misc_e\barrack2_ep1.p3d",
        "ca\misc_e\fortified_nest_small_ep1.p3d",
        "ca\structures_e\mil\mil_guardhouse_ep1.p3d",
        "ca\structures_e\mil\mil_hangar_ep1.p3d",
        "jbad_structures\ind\hangar_2\jbad_hangar_2.p3d",
        "jbad_structures\mil\jbad_mil_barracks.p3d",
        "jbad_structures\mil\jbad_mil_guardhouse.p3d",
        "jbad_structures\mil\jbad_mil_house.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_policestation.p3d"
    ];

    ALIVE_militaryParkingBuildingTypes = ALIVE_militaryParkingBuildingTypes + [
        "a3\structures_f_enoch\civilian\police\policestation_01_f.p3d",
        "ca\structures_e\mil\mil_hangar_ep1.p3d",
        "jbad_structures\ind\hangar_2\jbad_hangar_2.p3d",
        "jbad_structures\mil\jbad_mil_barracks.p3d"
    ];

    ALIVE_militarySupplyBuildingTypes = ALIVE_militarySupplyBuildingTypes + [
        "a3\structures_f_enoch\civilian\police\policestation_01_f.p3d",
        "ca\structures_e\mil\mil_hangar_ep1.p3d",
        "jbad_structures\ind\hangar_2\jbad_hangar_2.p3d",
        "jbad_structures\mil\jbad_mil_barracks.p3d"
    ];

    ALIVE_militaryHQBuildingTypes = ALIVE_militaryHQBuildingTypes + [
        "a3\structures_f_enoch\civilian\police\policestation_01_f.p3d",
        "ca\structures_e\mil\mil_hangar_ep1.p3d",
        "jbad_structures\mil\jbad_mil_barracks.p3d"
    ];

    ALIVE_militaryFieldworkBuildingTypes = ALIVE_militaryFieldworkBuildingTypes + [
        "a3\structures_f_enoch\military\barracks\guardtower_02_f.p3d",
        "ca\misc_e\fortified_nest_small_ep1.p3d"
    ];

    ALIVE_airBuildingTypes = ALIVE_airBuildingTypes + [
        "a3\structures_f_enoch\military\airfield\servicehangar_01_l_f.p3d",
        "a3\structures_f_enoch\military\airfield\servicehangar_01_r_f.p3d",
        "ca\roads\runway_end0.p3d",
        "ca\roads\runway_end128.p3d",
        "ca\roads\runway_main_tcross.p3d",
        "ca\roads\runway_poj_tcross.p3d",
        "ca\roads\runway_pojdraha.p3d",
        "ca\structures_e\mil\mil_hangar_ep1.p3d",
        "jbad_structures\ind\hangar_2\jbad_hangar_2.p3d"
    ];

    ALIVE_militaryAirBuildingTypes = ALIVE_militaryAirBuildingTypes + [
        "a3\structures_f_enoch\military\airfield\servicehangar_01_l_f.p3d",
        "a3\structures_f_enoch\military\airfield\servicehangar_01_r_f.p3d",
        "ca\roads\runway_end128.p3d",
        "ca\roads\runway_main_tcross.p3d",
        "ca\roads\runway_poj_tcross.p3d",
        "ca\structures_e\mil\mil_hangar_ep1.p3d",
        "jbad_structures\ind\hangar_2\jbad_hangar_2.p3d"
    ];

    ALiVE_HeliBuildingTypes = ALiVE_HeliBuildingTypes + [
        "a3\structures_f\mil\helipads\helipadcircle_f.p3d"
    ];

    ALIVE_militaryHeliBuildingTypes = ALIVE_militaryHeliBuildingTypes + [
        "a3\structures_f\mil\helipads\helipadcircle_f.p3d"
    ];

    ALIVE_civilianSettlementBuildingTypes = ALIVE_civilianSettlementBuildingTypes + [
        "a3\structures_f\households\slum\cargo_house_slum_f.p3d",
        "a3\structures_f\households\slum\slum_house01_f.p3d",
        "a3\structures_f\households\slum\slum_house02_f.p3d",
        "a3\structures_f\households\slum\slum_house03_f.p3d",
        "a3\structures_f\households\wip\unfinished_building_02_f.p3d",
        "a3\structures_f\ind\shed\i_shed_ind_f.p3d",
        "a3\structures_f\ind\shed\u_shed_ind_f.p3d",
        "a3\structures_f_enoch\civilian\police\policestation_01_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_09_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_11_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_12_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_14_f.p3d",
        "a3\structures_f_enoch\industrial\farms\greenhouse_01_damaged_f.p3d",
        "a3\structures_f_enoch\industrial\farms\greenhouse_01_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garagerow_01_small_f.p3d",
        "a3\structures_f_enoch\industrial\houses\workshop_01_grey_f.p3d",
        "a3\structures_f_enoch\industrial\sheds\i_shed_ind_old_f.p3d",
        "a3\structures_f_enoch\industrial\sheds\industrialshed_01_f.p3d",
        "a3\structures_f_exp\civilian\house_big_01\house_big_01_f.p3d",
        "a3\structures_f_exp\civilian\house_small_02\house_small_02_f.p3d",
        "a3\structures_f_exp\civilian\house_small_05\house_small_05_f.p3d",
        "a3\structures_f_exp\civilian\sheds\shed_01_f.p3d",
        "a3\structures_f_exp\civilian\sheds\shed_02_f.p3d",
        "a3\structures_f_exp\civilian\sheds\shed_03_f.p3d",
        "a3\structures_f_exp\civilian\sheds\shed_03_ruins_f.p3d",
        "a3\structures_f_exp\civilian\sheds\shed_05_f.p3d",
        "a3\structures_f_exp\civilian\sheds\shed_05_ruins_f.p3d",
        "a3\structures_f_exp\civilian\sheds\shed_07_f.p3d",
        "a3\structures_f_exp\civilian\slum_01\slum_01_f.p3d",
        "a3\structures_f_exp\civilian\slum_02\slum_02_f.p3d",
        "a3\structures_f_exp\civilian\slum_03\slum_03_f.p3d",
        "a3\structures_f_exp\civilian\slum_04\slum_04_f.p3d",
        "a3\structures_f_exp\civilian\slum_05\slum_05_f.p3d",
        "a3\structures_f_exp\commercial\fuelstation_02\fuelstation_02_workshop_f.p3d",
        "a3\structures_f_exp\cultural\church_02\church_02_ruins_f.p3d",
        "ca\buildings2\shed_small\shed_m01.p3d",
        "ca\buildings2\shed_wooden\shed_wooden.p3d",
        "ca\buildings\misc\stanek_1.p3d",
        "ca\buildings\misc\stanek_1b.p3d",
        "ca\buildings\podesta_1_stairs4.p3d",
        "ca\buildings\ruins\hut_old02_ruins.p3d",
        "ca\buildings\ruins\sara_stodola3_ruins.p3d",
        "ca\buildings\ruins\sara_stodola_ruins.p3d",
        "ca\structures\ind_quarry\ind_quarry_ruins.p3d",
        "ca\structures\shed_ind\shed_ind02.p3d",
        "ca\structures\shed_ind\shed_ind02_dam.p3d",
        "ca\structures_e\housec\house_c_1_dam_ep1.p3d",
        "ca\structures_e\housec\house_c_5_ep1.p3d",
        "ca\structures_e\housel\house_l_9_ruins_ep1.p3d",
        "ca\structures_e\ind\ind_garage01\ind_garage01_ep1.p3d",
        "ca\structures_e\misc\misc_market\kiosk_ep1.p3d",
        "ca\structures_e\misc\misc_market\market_stalls_01_ep1.p3d",
        "ca\structures_e\misc\shed_w03_ep1.p3d",
        "jbad_structures\afghan_house_a\a_minaret\jbad_a_minaret.p3d",
        "jbad_structures\afghan_house_a\a_minaret_porto\jbad_a_minaret_porto.p3d",
        "jbad_structures\afghan_house_a\a_mosque_small\jbad_a_mosque_small_1.p3d",
        "jbad_structures\afghan_house_a\a_mosque_small\jbad_a_mosque_small_2.p3d",
        "jbad_structures\afghan_house_a\a_villa\jbad_a_villa.p3d",
        "jbad_structures\afghan_houses\jbad_fp1.p3d",
        "jbad_structures\afghan_houses\jbad_house2_basehide.p3d",
        "jbad_structures\afghan_houses\jbad_house2_basehide_ruins.p3d",
        "jbad_structures\afghan_houses\jbad_house3.p3d",
        "jbad_structures\afghan_houses\jbad_house3_ruins.p3d",
        "jbad_structures\afghan_houses\jbad_house5.p3d",
        "jbad_structures\afghan_houses\jbad_house6.p3d",
        "jbad_structures\afghan_houses\jbad_house7.p3d",
        "jbad_structures\afghan_houses\jbad_house7_ruins.p3d",
        "jbad_structures\afghan_houses\jbad_house8.p3d",
        "jbad_structures\afghan_houses\jbad_house_1.p3d",
        "jbad_structures\afghan_houses_c\jbad_house_c_1.p3d",
        "jbad_structures\afghan_houses_c\jbad_house_c_10.p3d",
        "jbad_structures\afghan_houses_c\jbad_house_c_10_ruins.p3d",
        "jbad_structures\afghan_houses_c\jbad_house_c_11.p3d",
        "jbad_structures\afghan_houses_c\jbad_house_c_11_ruins.p3d",
        "jbad_structures\afghan_houses_c\jbad_house_c_12.p3d",
        "jbad_structures\afghan_houses_c\jbad_house_c_12_ruins.p3d",
        "jbad_structures\afghan_houses_c\jbad_house_c_1_ruins.p3d",
        "jbad_structures\afghan_houses_c\jbad_house_c_1_v2.p3d",
        "jbad_structures\afghan_houses_c\jbad_house_c_2.p3d",
        "jbad_structures\afghan_houses_c\jbad_house_c_2_ruins.p3d",
        "jbad_structures\afghan_houses_c\jbad_house_c_3.p3d",
        "jbad_structures\afghan_houses_c\jbad_house_c_3_ruins.p3d",
        "jbad_structures\afghan_houses_c\jbad_house_c_4.p3d",
        "jbad_structures\afghan_houses_c\jbad_house_c_9.p3d",
        "jbad_structures\afghan_houses_c\jbad_house_c_9_ruins.p3d",
        "jbad_structures\afghan_houses_old\jbad_house_1_old.p3d",
        "jbad_structures\afghan_houses_old\jbad_house_1_old_ruins.p3d",
        "jbad_structures\afghan_houses_old\jbad_house_3_old.p3d",
        "jbad_structures\afghan_houses_old\jbad_house_3_old_ruins.p3d",
        "jbad_structures\afghan_houses_old\jbad_house_4_old.p3d",
        "jbad_structures\afghan_houses_old\jbad_house_4_old_ruins.p3d",
        "jbad_structures\afghan_houses_old\jbad_house_6_old.p3d",
        "jbad_structures\afghan_houses_old\jbad_house_6_old_ruins.p3d",
        "jbad_structures\afghan_houses_old\jbad_house_7_old.p3d",
        "jbad_structures\afghan_houses_old\jbad_house_7_old_ruins.p3d",
        "jbad_structures\afghan_houses_old\jbad_house_8_old.p3d",
        "jbad_structures\afghan_houses_old\jbad_house_8_old_ruins.p3d",
        "jbad_structures\afghan_houses_old\jbad_house_9_old.p3d",
        "jbad_structures\afghan_houses_old\jbad_house_9_old_ruins.p3d",
        "jbad_structures\ind\ind_sawmill\jbad_ind_sawmill.p3d",
        "jbad_structures\ind\ind_sawmill\jbad_ind_sawmillpen.p3d",
        "jbad_structures\ind\ind_workshop01\jbad_ind_workshop01_01.p3d",
        "jbad_structures\ind\ind_workshop01\jbad_ind_workshop01_02.p3d",
        "jbad_structures\ind\ind_workshop01\jbad_ind_workshop01_03.p3d",
        "jbad_structures\ind\ind_workshop01\jbad_ind_workshop01_l.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_apartmentcomplex4.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_big_b.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_big_c.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_big_e.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_big_f.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_complex5.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_construct1_ruins.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_construct2.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_construct3.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_construct4.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_corner2.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_cornershop1.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_garage1.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_garages.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_h1.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_h2.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_h3.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_h6.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_hut1.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_hut2.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_hut3.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_hut4.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_hut_invert1.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_long1.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_mosque1.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_shack.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_shop1.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_shop3.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_shop3b.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_shrine.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_store1.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_stores2.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_stores3.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_tower2_ruins.p3d",
        "jbad_structures\opxmisc2\market\jbad_opx2_marketstand2.p3d",
        "jbad_structures\shops\jbad_grainstore3.p3d",
        "z\arm\addons\sahel\data\houses\arm_hut01.p3d",
        "z\arm\addons\sahel\data\houses\arm_hut02.p3d",
        "z\arm\addons\sahel\data\houses\arm_hut03.p3d",
        "z\arm\addons\sahel\data\houses\arm_hut04.p3d"
    ];

    ALIVE_civilianHQBuildingTypes = ALIVE_civilianHQBuildingTypes + [
        "a3\structures_f_enoch\civilian\police\policestation_01_f.p3d",
        "jbad_structures\afghan_house_a\a_villa\jbad_a_villa.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_big_b.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_big_e.p3d"
    ];

    ALIVE_civilianPopulationBuildingTypes = ALIVE_civilianPopulationBuildingTypes + [
        "a3\structures_f\households\slum\cargo_house_slum_f.p3d",
        "a3\structures_f\households\slum\slum_house01_f.p3d",
        "a3\structures_f\households\slum\slum_house02_f.p3d",
        "a3\structures_f\households\slum\slum_house03_f.p3d",
        "a3\structures_f_enoch\civilian\police\policestation_01_f.p3d",
        "a3\structures_f_exp\civilian\house_big_01\house_big_01_f.p3d",
        "a3\structures_f_exp\civilian\house_small_02\house_small_02_f.p3d",
        "a3\structures_f_exp\civilian\house_small_05\house_small_05_f.p3d",
        "a3\structures_f_exp\civilian\slum_01\slum_01_f.p3d",
        "a3\structures_f_exp\civilian\slum_02\slum_02_f.p3d",
        "a3\structures_f_exp\civilian\slum_03\slum_03_f.p3d",
        "a3\structures_f_exp\civilian\slum_05\slum_05_f.p3d",
        "a3\structures_f_exp\commercial\fuelstation_02\fuelstation_02_workshop_f.p3d",
        "ca\buildings\podesta_1_stairs4.p3d",
        "ca\structures_e\housec\house_c_1_dam_ep1.p3d",
        "ca\structures_e\housec\house_c_5_ep1.p3d",
        "jbad_structures\afghan_house_a\a_minaret_porto\jbad_a_minaret_porto.p3d",
        "jbad_structures\afghan_house_a\a_mosque_small\jbad_a_mosque_small_1.p3d",
        "jbad_structures\afghan_house_a\a_villa\jbad_a_villa.p3d",
        "jbad_structures\afghan_houses\jbad_fp1.p3d",
        "jbad_structures\afghan_houses\jbad_house2_basehide.p3d",
        "jbad_structures\afghan_houses\jbad_house3.p3d",
        "jbad_structures\afghan_houses\jbad_house5.p3d",
        "jbad_structures\afghan_houses\jbad_house6.p3d",
        "jbad_structures\afghan_houses\jbad_house7.p3d",
        "jbad_structures\afghan_houses\jbad_house8.p3d",
        "jbad_structures\afghan_houses\jbad_house_1.p3d",
        "jbad_structures\afghan_houses_c\jbad_house_c_1.p3d",
        "jbad_structures\afghan_houses_c\jbad_house_c_10.p3d",
        "jbad_structures\afghan_houses_c\jbad_house_c_11.p3d",
        "jbad_structures\afghan_houses_c\jbad_house_c_12.p3d",
        "jbad_structures\afghan_houses_c\jbad_house_c_1_v2.p3d",
        "jbad_structures\afghan_houses_c\jbad_house_c_2.p3d",
        "jbad_structures\afghan_houses_c\jbad_house_c_3.p3d",
        "jbad_structures\afghan_houses_c\jbad_house_c_4.p3d",
        "jbad_structures\afghan_houses_c\jbad_house_c_9.p3d",
        "jbad_structures\afghan_houses_old\jbad_house_1_old.p3d",
        "jbad_structures\afghan_houses_old\jbad_house_3_old.p3d",
        "jbad_structures\afghan_houses_old\jbad_house_4_old.p3d",
        "jbad_structures\afghan_houses_old\jbad_house_6_old.p3d",
        "jbad_structures\afghan_houses_old\jbad_house_7_old.p3d",
        "jbad_structures\afghan_houses_old\jbad_house_8_old.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_apartmentcomplex4.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_big_b.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_big_c.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_big_e.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_big_f.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_complex5.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_corner2.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_cornershop1.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_h1.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_h2.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_h3.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_hut1.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_hut2.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_hut3.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_hut4.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_hut_invert1.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_long1.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_shop1.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_shop3.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_shop3b.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_store1.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_stores2.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_stores3.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_tower2_ruins.p3d",
        "jbad_structures\opxmisc2\market\jbad_opx2_marketstand2.p3d",
        "jbad_structures\shops\jbad_grainstore3.p3d"
    ];

    ALIVE_civilianPowerBuildingTypes = ALIVE_civilianPowerBuildingTypes + [
        "a3\structures_f\ind\solarpowerplant\spp_transformer_f.p3d",
        "jbad_structures\ind\ind_powerstation\jbad_ind_powerstation.p3d"
    ];

    ALIVE_civilianCommsBuildingTypes = ALIVE_civilianCommsBuildingTypes + [
        "a3\structures_f\ind\transmitter_tower\tbox_f.p3d",
        "a3\structures_f\ind\transmitter_tower\ttowerbig_1_f.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_radiomast.p3d"
    ];

    ALIVE_civilianMarineBuildingTypes = ALIVE_civilianMarineBuildingTypes + [
        "z\arm\addons\sahel\data\houses\arm_hut01a.p3d",
        "z\arm\addons\sahel\data\houses\arm_hut01b.p3d",
        "z\arm\addons\sahel\data\houses\arm_hut01c.p3d",
        "z\arm\addons\sahel\data\houses\arm_hut02a.p3d",
        "z\arm\addons\sahel\data\houses\arm_hut02b.p3d",
        "z\arm\addons\sahel\data\houses\arm_hut02c.p3d",
        "z\arm\addons\sahel\data\houses\arm_hut03a.p3d",
        "z\arm\addons\sahel\data\houses\arm_hut03b.p3d",
        "z\arm\addons\sahel\data\houses\arm_hut03c.p3d",
        "z\arm\addons\sahel\data\houses\arm_hut04a.p3d",
        "z\arm\addons\sahel\data\houses\arm_hut04b.p3d",
        "z\arm\addons\sahel\data\houses\arm_hut04c.p3d",
        "z\arm\addons\sahel\data\houses\arm_hut05.p3d",
        "z\arm\addons\sahel\data\houses\arm_hut05a.p3d",
        "z\arm\addons\sahel\data\houses\arm_hut05b.p3d",
        "z\arm\addons\sahel\data\houses\arm_hut05c.p3d"
    ];

    ALIVE_civilianFuelBuildingTypes = ALIVE_civilianFuelBuildingTypes + [
        "a3\structures_f\ind\fuelstation\fuelstation_build_f.p3d",
        "a3\structures_f\ind\fuelstation\fuelstation_feed_f.p3d",
        "a3\structures_f\ind\fuelstation\fuelstation_shed_f.p3d",
        "a3\structures_f_enoch\industrial\dieselpowerplant_01\dp_smalltank_old_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_storagebin_big_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_storagebin_medium_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_storagebin_small_f.p3d",
        "jbad_structures\ind\ind_fuelstation\jbad_ind_fuelstation_build.p3d",
        "jbad_structures\ind\ind_fuelstation\jbad_ind_fuelstation_shed.p3d",
        "jbad_structures\ind\ind_oil_mine\jbad_ind_oil_tower.p3d"
    ];

    ALIVE_civilianConstructionBuildingTypes = ALIVE_civilianConstructionBuildingTypes + [
        "a3\structures_f\dominants\wip\wip_f.p3d",
        "a3\structures_f\ind\crane\crane_f.p3d",
        "a3\structures_f_exp\industrial\dieselpowerplant_01\dpp_01_smallfactory_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_heap_bagasse_f.p3d",
        "ca\structures_e\ind\ind_coltan_mine\ind_coltan_main_ep1.p3d",
        "jbad_structures\opxbuildings2\jbad_opx2_construct1_ruins.p3d"
    ];

};
