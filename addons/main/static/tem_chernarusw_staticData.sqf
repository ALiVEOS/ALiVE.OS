// ALiVE 3 index v3.1, made 2026-12-23 by the ALiVE web indexer, building positions measured
private["_worldName"];

_worldName = tolower(worldName);

["SETTING UP MAP: tem_chernarusw (ALiVE 3 index v3.1, 2026-12-23)"] call ALiVE_fnc_dump;

ALiVE_indexVersion = ["3.1", "2026-12-23", "web", true];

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

 if (tolower(_worldName) == "tem_chernarusw") then {
    ALIVE_Indexing_Blacklist = ALIVE_Indexing_Blacklist + [
        "ww2\objects_m\structures\if_buildingsrw_m\ww2_shed_w01.p3d"
    ];

    ALIVE_militaryBuildingTypes = ALIVE_militaryBuildingTypes + [
        "a3\structures_f_enoch\military\barracks\barracks_02_f.p3d",
        "a3\structures_f_enoch\military\barracks\barracks_03_f.p3d",
        "a3\structures_f_enoch\military\barracks\barracks_04_f.p3d",
        "a3\structures_f_enoch\military\barracks\barracks_04_ruins_f.p3d",
        "a3\structures_f_enoch\military\barracks\barracks_05_f.p3d",
        "a3\structures_f_enoch\military\barracks\guardbox_01_brown_f.p3d",
        "a3\structures_f_enoch\military\barracks\guardtower_01_f.p3d",
        "ca\misc3\tent_east.p3d",
        "ca\structures\mil\mil_barracks.p3d",
        "ca\structures\mil\mil_barracks_i.p3d",
        "ca\structures\mil\mil_barracks_l.p3d",
        "ca\structures_e\mil\mil_guardhouse_ruins_ep1.p3d",
        "ca\structures_pmc\buildings\bunker\bunker_pmc.p3d"
    ];

    ALIVE_militaryParkingBuildingTypes = ALIVE_militaryParkingBuildingTypes + [
        "a3\structures_f_enoch\military\barracks\barracks_02_f.p3d",
        "a3\structures_f_enoch\military\barracks\barracks_05_f.p3d"
    ];

    ALIVE_militarySupplyBuildingTypes = ALIVE_militarySupplyBuildingTypes + [
        "a3\structures_f_enoch\military\barracks\barracks_02_f.p3d",
        "a3\structures_f_enoch\military\barracks\barracks_05_f.p3d",
        "ca\misc3\tent_east.p3d"
    ];

    ALIVE_militaryFieldworkBuildingTypes = ALIVE_militaryFieldworkBuildingTypes + [
        "a3\structures_f_enoch\military\barracks\guardtower_01_f.p3d"
    ];

    ALIVE_civilianSettlementBuildingTypes = ALIVE_civilianSettlementBuildingTypes + [
        "a3\props_f_enoch\civilian\forest\feedshack_01_f.p3d",
        "a3\structures_f_enoch\civilian\camps\camp_house_01_brown_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w03_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w08_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w09_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w10_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w12_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w13_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2w05_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_09_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_11_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_12_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_13_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_14_f.p3d",
        "a3\structures_f_enoch\cultural\castleruins\castleruins_01_bastion_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_03_small_f.p3d",
        "a3\structures_f_enoch\industrial\houses\factory_02_ruins_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_big_01_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_big_01_half_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_big_02_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_big_02_half_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_big_03_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_big_03_half_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_small_01_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_small_01_half_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_small_02_f.p3d",
        "ca\buildings2\a_pub\a_pub_01.p3d",
        "ca\buildings2\ind_workshop01\ind_workshop01_box.p3d",
        "ca\buildings2\shed_small\shed_w03.p3d",
        "ca\buildings\kulna.p3d",
        "ca\structures\house\a_stationhouse\a_stationhouse_ruins.p3d",
        "ca\structures\house\church_02\church_02_ruins.p3d",
        "ca\structures\house\church_05r\church_05r.p3d",
        "ca\structures\ind\ind_stack_big_ruins.p3d",
        "ww2\objects_m\structures\cup_structureswinter_m\barn_w\cup_barn_w_01_dam_w.p3d",
        "ww2\objects_m\structures\if_buildings2winter_m\ww2_dlc1_apteka_w.p3d",
        "ww2\objects_m\structures\if_buildings2winter_m\ww2_dlc1_city_house_2e_lone_3_w.p3d",
        "ww2\objects_m\structures\if_buildings2winter_m\ww2_dlc1_corner_house_2e_5_w.p3d",
        "ww2\objects_m\structures\if_buildings2winter_m\ww2_dlc1_corner_house_3_w.p3d",
        "ww2\objects_m\structures\if_buildings2winter_m\ww2_dlc1_house_1floor_pol_w.p3d",
        "ww2\objects_m\structures\if_buildings2winter_m\ww2_dlc1_house_2e_arc1_w.p3d",
        "ww2\objects_m\structures\if_buildings2winter_m\ww2_dlc1_kirpich_1floor_w.p3d",
        "ww2\objects_m\structures\if_buildingsrw_m\ww2_shed_w02.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_admin2_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_admin_damaged_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_admin_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_apteka_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_banya_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_central_3e_1_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_chik_house_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_city_house_2e_lone_2_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_city_house_2e_lone_3_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_city_house_2e_lone_damaged_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_city_house_2e_lone_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_city_house_2e_shops_damaged_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_city_house_2e_shops_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_city_shop_1e_2_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_city_shop_1e_damaged_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_city_shop_1e_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_corner_house_1_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_corner_house_1b_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_corner_house_1c_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_corner_house_2e_2_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_corner_house_2e_3_damaged_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_corner_house_2e_3_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_corner_house_2e_4_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_corner_house_2e_5_damaged_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_corner_house_2e_5_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_corner_house_3_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_countryside_house_2_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_cr_mid_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_dom_pl_avrg_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_dom_pl_big2_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_dom_pl_big_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_dom_pl_sml_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_dom_pol_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_hata_1_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_hata_2_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_house_1floor_pol_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_house_2e_1_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_house_2e_arc1_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_house_2e_arc2_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_house_city1e_1_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_house_city1e_2_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_house_small_1_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_kirpich_1floor_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_kladovka2_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_sarai_big_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_sarai_mid_w.p3d"
    ];

    ALIVE_civilianHQBuildingTypes = ALIVE_civilianHQBuildingTypes + [
        "a3\structures_f_enoch\civilian\houses\house_2w05_f.p3d",
        "ca\buildings2\a_pub\a_pub_01.p3d",
        "ww2\objects_m\structures\if_buildings2winter_m\ww2_dlc1_city_house_2e_lone_3_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_city_house_2e_lone_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_house_city1e_1_w.p3d"
    ];

    ALIVE_civilianPopulationBuildingTypes = ALIVE_civilianPopulationBuildingTypes + [
        "a3\structures_f_enoch\civilian\camps\camp_house_01_brown_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w03_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w08_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w09_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w10_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w12_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w13_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2w05_f.p3d",
        "ca\buildings2\a_pub\a_pub_01.p3d",
        "ww2\objects_m\structures\cup_structureswinter_m\barn_w\cup_barn_w_01_dam_w.p3d",
        "ww2\objects_m\structures\if_buildings2winter_m\ww2_dlc1_city_house_2e_lone_3_w.p3d",
        "ww2\objects_m\structures\if_buildings2winter_m\ww2_dlc1_corner_house_2e_5_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_banya_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_city_house_2e_lone_2_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_city_house_2e_lone_damaged_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_city_house_2e_lone_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_city_house_2e_shops_damaged_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_city_house_2e_shops_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_city_shop_1e_2_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_city_shop_1e_damaged_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_city_shop_1e_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_corner_house_2e_2_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_corner_house_2e_5_damaged_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_corner_house_2e_5_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_countryside_house_2_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_cr_mid_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_dom_pl_avrg_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_dom_pl_big2_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_dom_pl_big_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_dom_pol_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_hata_1_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_house_2e_1_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_house_2e_arc2_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_house_city1e_1_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_kladovka2_w.p3d",
        "ww2\objects_m\structures\if_buildingswinter_m\ww2_sarai_mid_w.p3d"
    ];

    ALIVE_civilianMarineBuildingTypes = ALIVE_civilianMarineBuildingTypes + [
        "ca\buildings\majak2.p3d",
        "ca\structures\nav_boathouse\nav_boathouse.p3d",
        "ca\structures\nav_boathouse\nav_boathouse_pierl.p3d",
        "ca\structures\nav_boathouse\nav_boathouse_pierr.p3d",
        "ca\structures\nav_boathouse\nav_boathouse_piert.p3d"
    ];

    ALIVE_civilianRailBuildingTypes = ALIVE_civilianRailBuildingTypes + [
        "ca\structures\rail\railway\rails_bridge_40.p3d"
    ];

    ALIVE_civilianConstructionBuildingTypes = ALIVE_civilianConstructionBuildingTypes + [
        "ca\structures\ind_sawmill\ind_sawmillpen.p3d"
    ];

};
