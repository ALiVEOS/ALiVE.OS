// ALiVE 3 index v3.1, made 2026-12-20 by the ALiVE web indexer, building positions measured
private["_worldName"];

_worldName = tolower(worldName);

["SETTING UP MAP: oberlausitz (ALiVE 3 index v3.1, 2026-12-20)"] call ALiVE_fnc_dump;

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

ALiVE_mapCompositionType = "Woodland";

 if (tolower(_worldName) == "oberlausitz") then {
    ALIVE_Indexing_Blacklist = ALIVE_Indexing_Blacklist + [
        "a3\misc_f\helpers\usertexture1m.p3d",
        "a3\props_f_enoch\military\camps\tentsolar_01_f.p3d",
        "a3\structures_f\data\doorlocks\sandbags_1.p3d",
        "ca\buildings2\shed_small\shed_m02.p3d",
        "ca\roads2\kr_t_mud_mud.p3d",
        "ca\roads\asf12.p3d",
        "ca\roads\asf12_var_1.p3d",
        "ca\roads\asfaltka6konec.p3d",
        "ca\roads\kr_new_sil_sil_t.p3d",
        "ca\roads\sil10 100.p3d",
        "ca\roads\sil10 25.p3d",
        "ca\roads\sil10 50.p3d",
        "ca\roads\sil12.p3d",
        "ca\roads\sil6.p3d",
        "ca\roads\smazat6.p3d",
        "deox_obj\deox_carport_a1.p3d",
        "deox_obj\deox_carport_a2.p3d",
        "hag_objects\hag_wall\hag_wall.p3d",
        "hotze_schilder_taunus\model\30.p3d",
        "hotze_schilder_taunus\model\50.p3d",
        "hotze_schilder_taunus\model\70.p3d",
        "hotze_schilder_taunus\model\80.p3d",
        "kpfs_kaserne\wall\bw_wall.p3d",
        "mxdorfschild\mxdorfschild.p3d",
        "taunus_markierung\model\m_50km.p3d",
        "taunus_misc\sidewalks\place_1.p3d",
        "xcam\xcam_groundelements\waldweg.p3d",
        "xcam_indust_buildings\models\xcam_build_01_g.p3d",
        "xcam_woodworks\rotten\rotten_ramp_2m_30.p3d"
    ];

    ALIVE_militaryBuildingTypes = ALIVE_militaryBuildingTypes + [
        "a3\structures_f\mil\barracks\i_barracks_v2_f.p3d",
        "a3\structures_f\mil\bunker\bunker_f.p3d",
        "a3\structures_f\mil\radar\radar_small_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_04_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_f.p3d",
        "a3\structures_f_enoch\industrial\sawmills\sawmill_01_illuminati_tower_f.p3d",
        "a3\structures_f_enoch\military\airfield\servicehangar_01_l_f.p3d",
        "a3\structures_f_enoch\military\airfield\servicehangar_01_r_f.p3d",
        "a3\structures_f_enoch\military\barracks\barracks_03_f.p3d",
        "a3\structures_f_enoch\military\barracks\barracks_04_f.p3d",
        "a3\structures_f_enoch\military\barracks\barracks_05_f.p3d",
        "a3\structures_f_enoch\military\barracks\guardbox_01_smooth_f.p3d",
        "a3\structures_f_enoch\military\barracks\guardhouse_02_grey_f.p3d",
        "a3\structures_f_enoch\military\barracks\guardhouse_03_f.p3d",
        "a3\structures_f_enoch\military\barracks\guardtower_02_f.p3d",
        "a3\structures_f_enoch\military\bunkers\bunker_02_left_f.p3d",
        "a3\structures_f_enoch\military\bunkers\bunker_02_right_f.p3d",
        "a3\structures_f_enoch\military\camps\connectortent_01_floor_dark_f.p3d",
        "a3\structures_f_enoch\military\radar\mobileradar_01_radar_f.p3d",
        "a3\structures_f_enoch\military\radar\mobileradar_01_radar_ruins_f.p3d",
        "a3\structures_f_enoch\military\radar\radar_01_hq_f.p3d",
        "a3\structures_f_enoch\military\radar\radar_01_hq_ruins_f.p3d",
        "a3\structures_f_exp\industrial\port\guardhouse_01_f.p3d",
        "a3\structures_f_exp\military\emplacements\emplacementgun_01_d_mossy_f.p3d",
        "a3\structures_f_exp\military\pillboxes\pillboxbunker_01_big_f.p3d",
        "a3\structures_f_exp\military\pillboxes\pillboxbunker_01_hex_f.p3d",
        "a3\structures_f_exp\military\pillboxes\pillboxbunker_01_rectangle_f.p3d",
        "ca\buildings\budova5.p3d",
        "ca\buildings\hangar_2.p3d",
        "ca\buildings\hlidac_budka.p3d",
        "ca\buildings\ruins\budova5_ruins.p3d",
        "ca\roads\asf10 100.p3d",
        "ca\roads\asf25.p3d",
        "ca\roads\asf6.p3d",
        "ca\roads\ces25.p3d",
        "ca\roads\ces6.p3d",
        "ca\roads\ces6konec.p3d",
        "ca\roads\ces_d10 25.p3d",
        "ca\roads\ces_d25.p3d",
        "ca\structures\mil\mil_controltower.p3d",
        "cup\terrains\cup_terrains_buildings\bunker\bunker_garage.p3d",
        "kpfs_kaserne\fzhalle\fzhalle.p3d",
        "kpfs_kaserne\sports_hall.p3d",
        "kpfs_kaserne\wachhaus.p3d",
        "mbg\mbg_celle2_objects\mbg_hangar_1.p3d",
        "mbg\mbg_celle2_objects\mbg_hangar_2.p3d",
        "mbg\mbg_celle2_objects\mbg_hangar_3.p3d",
        "mbg\mbg_celle2_objects\mbg_hangar_end.p3d",
        "mbg\mbg_killhouses_a3\m\mbg_shoothouse_1.p3d",
        "mbg\mbg_killhouses_a3\m\mbg_warehouse.p3d",
        "mbg_buildings_3\m\airport\mbg_atc_base.p3d",
        "mbg_buildings_3\m\airport\mbg_atc_tower.p3d"
    ];

    ALIVE_militaryParkingBuildingTypes = ALIVE_militaryParkingBuildingTypes + [
        "a3\structures_f\mil\barracks\i_barracks_v2_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_04_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_f.p3d",
        "a3\structures_f_enoch\military\barracks\barracks_05_f.p3d",
        "a3\structures_f_enoch\military\radar\radar_01_hq_f.p3d",
        "ca\buildings\hangar_2.p3d",
        "ca\roads\asf10 100.p3d",
        "ca\roads\asf25.p3d",
        "ca\roads\asf6.p3d",
        "ca\roads\ces25.p3d",
        "ca\roads\ces6.p3d",
        "ca\roads\ces6konec.p3d",
        "ca\roads\ces_d10 25.p3d",
        "ca\roads\ces_d25.p3d",
        "ca\structures\mil\mil_controltower.p3d",
        "kpfs_kaserne\fzhalle\fzhalle.p3d"
    ];

    ALIVE_militarySupplyBuildingTypes = ALIVE_militarySupplyBuildingTypes + [
        "a3\structures_f\mil\barracks\i_barracks_v2_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_04_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_f.p3d",
        "a3\structures_f_enoch\military\barracks\barracks_05_f.p3d",
        "a3\structures_f_enoch\military\radar\radar_01_hq_f.p3d",
        "ca\buildings\hangar_2.p3d",
        "ca\structures\mil\mil_controltower.p3d"
    ];

    ALIVE_militaryHQBuildingTypes = ALIVE_militaryHQBuildingTypes + [
        "a3\structures_f\mil\barracks\i_barracks_v2_f.p3d",
        "a3\structures_f_enoch\military\radar\radar_01_hq_f.p3d",
        "ca\structures\mil\mil_controltower.p3d",
        "mbg\mbg_killhouses_a3\m\mbg_warehouse.p3d",
        "mbg_buildings_3\m\airport\mbg_atc_base.p3d"
    ];

    ALIVE_militaryFieldworkBuildingTypes = ALIVE_militaryFieldworkBuildingTypes + [
        "a3\structures_f_enoch\military\barracks\guardtower_02_f.p3d",
        "a3\structures_f_enoch\military\bunkers\bunker_02_left_f.p3d",
        "a3\structures_f_enoch\military\bunkers\bunker_02_right_f.p3d",
        "a3\structures_f_exp\military\pillboxes\pillboxbunker_01_big_f.p3d",
        "a3\structures_f_exp\military\pillboxes\pillboxbunker_01_hex_f.p3d",
        "a3\structures_f_exp\military\pillboxes\pillboxbunker_01_rectangle_f.p3d",
        "cup\terrains\cup_terrains_buildings\bunker\bunker_garage.p3d"
    ];

    ALIVE_airBuildingTypes = ALIVE_airBuildingTypes + [
        "a3\structures_f\ind\airport\hangar_f.p3d",
        "a3\structures_f_enoch\military\airfield\servicehangar_01_l_f.p3d",
        "a3\structures_f_enoch\military\airfield\servicehangar_01_r_f.p3d",
        "mbg\mbg_celle2_objects\mbg_hangar_1.p3d",
        "mbg\mbg_celle2_objects\mbg_hangar_2.p3d",
        "mbg\mbg_celle2_objects\mbg_hangar_3.p3d",
        "mbg\mbg_celle2_objects\mbg_hangar_end.p3d",
        "mbg_buildings_3\m\airport\mbg_atc_base.p3d",
        "mbg_buildings_3\m\airport\mbg_atc_tower.p3d"
    ];

    ALIVE_militaryAirBuildingTypes = ALIVE_militaryAirBuildingTypes + [
        "a3\structures_f\ind\airport\hangar_f.p3d",
        "a3\structures_f_enoch\military\airfield\servicehangar_01_l_f.p3d",
        "a3\structures_f_enoch\military\airfield\servicehangar_01_r_f.p3d",
        "mbg\mbg_celle2_objects\mbg_hangar_1.p3d",
        "mbg\mbg_celle2_objects\mbg_hangar_2.p3d",
        "mbg\mbg_celle2_objects\mbg_hangar_3.p3d",
        "mbg\mbg_celle2_objects\mbg_hangar_end.p3d",
        "mbg_buildings_3\m\airport\mbg_atc_base.p3d"
    ];

    ALiVE_HeliBuildingTypes = ALiVE_HeliBuildingTypes + [
        "a3\structures_f\mil\helipads\helipadrescue_f.p3d",
        "mbg_buildings_3\m\airport\mbg_atc_tower.p3d"
    ];

    ALIVE_militaryHeliBuildingTypes = ALIVE_militaryHeliBuildingTypes + [
        "a3\structures_f\mil\helipads\helipadrescue_f.p3d"
    ];

    ALIVE_civilianSettlementBuildingTypes = ALIVE_civilianSettlementBuildingTypes + [
        "a3\props_f_enoch\civilian\forest\deerstand_01_f.p3d",
        "a3\props_f_enoch\civilian\forest\deerstand_02_f.p3d",
        "a3\props_f_enoch\civilian\forest\feedshack_01_f.p3d",
        "a3\structures_f\civ\chapels\chapel_small_v1_f.p3d",
        "a3\structures_f\civ\chapels\chapel_small_v2_f.p3d",
        "a3\structures_f\dominants\castle\castle_01_tower_f.p3d",
        "a3\structures_f\households\addons\i_garage_v2_f.p3d",
        "a3\structures_f\households\house_big01\d_house_big_01_v1_f.p3d",
        "a3\structures_f\households\house_big02\i_house_big_02_v1_f.p3d",
        "a3\structures_f\households\house_shop02\i_shop_02_v1_f.p3d",
        "a3\structures_f\households\house_small01\i_house_small_01_v1_f.p3d",
        "a3\structures_f\households\house_small02\i_house_small_02_v3_f.p3d",
        "a3\structures_f\households\wip\unfinished_building_01_f.p3d",
        "a3\structures_f\ind\carservice\carservice_f.p3d",
        "a3\structures_f\ind\shed\i_shed_ind_f.p3d",
        "a3\structures_f\ind\shed\u_shed_ind_f.p3d",
        "a3\structures_f_argo\cultural\church\church_01_v2_f.p3d",
        "a3\structures_f_argo\industrial\agriculture\barn_01_brown_f.p3d",
        "a3\structures_f_argo\industrial\agriculture\barn_01_grey_f.p3d",
        "a3\structures_f_argo\industrial\agriculture\shed_08_brown_f.p3d",
        "a3\structures_f_argo\industrial\agriculture\shed_08_grey_f.p3d",
        "a3\structures_f_enoch\civilian\camps\camp_house_01_brown_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1b01_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w07_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2b02_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2w01_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2w04_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2w05_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_09_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_10_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_11_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_14_f.p3d",
        "a3\structures_f_enoch\cultural\chapel_02\chapel_02_white_f.p3d",
        "a3\structures_f_enoch\cultural\chapel_02\chapel_02_yellow_f.p3d",
        "a3\structures_f_enoch\cultural\church_04\church_04_lightblue_f.p3d",
        "a3\structures_f_enoch\cultural\church_04\church_04_small_red_f.p3d",
        "a3\structures_f_enoch\cultural\church_04\church_04_white_f.p3d",
        "a3\structures_f_enoch\cultural\church_04\church_04_white_red_f.p3d",
        "a3\structures_f_enoch\industrial\cementworks\cementworks_01_brick_f.p3d",
        "a3\structures_f_enoch\industrial\cementworks\cementworks_01_grey_f.p3d",
        "a3\structures_f_enoch\industrial\dieselpowerplant_01\dp_bigtank_old_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_02_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_03_large_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_03_small_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_04_f.p3d",
        "a3\structures_f_enoch\industrial\farms\cowshed_01_a_f.p3d",
        "a3\structures_f_enoch\industrial\farms\cowshed_01_b_f.p3d",
        "a3\structures_f_enoch\industrial\farms\cowshed_01_c_f.p3d",
        "a3\structures_f_enoch\industrial\farms\greenhouse_01_damaged_f.p3d",
        "a3\structures_f_enoch\industrial\farms\greenhouse_01_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garagerow_01_large_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garagerow_01_large_ruins_f.p3d",
        "a3\structures_f_enoch\industrial\houses\factory_02_f.p3d",
        "a3\structures_f_enoch\industrial\mines\mine_01_warehouse_f.p3d",
        "a3\structures_f_enoch\industrial\sawmills\sawmill_01_f.p3d",
        "a3\structures_f_enoch\industrial\sheds\industrialshed_01_f.p3d",
        "a3\structures_f_enoch\industrial\smokestacks\smokestack_01_factory_f.p3d",
        "a3\structures_f_enoch\infrastructure\railways\rail_station_big_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_small_02_f.p3d",
        "a3\structures_f_exp\civilian\house_native_01\house_native_01_ruins_f.p3d",
        "a3\structures_f_exp\civilian\house_native_02\house_native_02_f.p3d",
        "a3\structures_f_exp\civilian\sheds\shed_01_f.p3d",
        "a3\structures_f_exp\civilian\sheds\shed_02_f.p3d",
        "a3\structures_f_exp\civilian\sheds\shed_03_f.p3d",
        "a3\structures_f_exp\civilian\sheds\shed_05_f.p3d",
        "a3\structures_f_exp\commercial\addons\addon_05_f.p3d",
        "a3\structures_f_exp\commercial\fuelstation_01\fuelstation_01_shop_f.p3d",
        "a3\structures_f_exp\commercial\fuelstation_01\fuelstation_01_workshop_f.p3d",
        "a3\structures_f_exp\commercial\multistorybuilding_03\multistorybuilding_03_f.p3d",
        "a3\structures_f_exp\commercial\multistorybuilding_04\multistorybuilding_04_f.p3d",
        "a3\structures_f_exp\commercial\shop_city_07\shop_city_07_f.p3d",
        "a3\structures_f_exp\commercial\warehouses\warehouse_03_f.p3d",
        "a3\structures_f_exp\cultural\church_03\church_03_f.p3d",
        "a3\structures_f_exp\industrial\port\warehouse_01_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_generalbuilding_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_warehouse_f.p3d",
        "a3\structures_f_exp\industrial\surfacemine_01\sm_01_shed_f.p3d",
        "ca\buildings2\a_generalstore_01\a_generalstore_01.p3d",
        "ca\buildings2\farm_cowshed\farm_cowshed_a_dam.p3d",
        "ca\buildings2\farm_cowshed\farm_cowshed_b_dam.p3d",
        "ca\buildings2\farm_cowshed\farm_cowshed_c_dam.p3d",
        "ca\buildings2\houseblocks\houseblock_d\houseblock_d1_ruins.p3d",
        "ca\buildings2\houseruins\r_housev2_03b.p3d",
        "ca\buildings2\ind_garage01\ind_garage01.p3d",
        "ca\buildings2\shed_small\shed_w01.p3d",
        "ca\buildings\dulni_bs.p3d",
        "ca\buildings\dum_mesto.p3d",
        "ca\buildings\dum_mesto_in_open.p3d",
        "ca\buildings\dum_zboreny.p3d",
        "ca\buildings\garaz.p3d",
        "ca\buildings\garaz_long_open.p3d",
        "ca\buildings\hut_old02.p3d",
        "ca\buildings\sara_domek_sedy.p3d",
        "ca\buildings\sara_stodola.p3d",
        "ca\buildings\sara_stodola2.p3d",
        "ca\buildings\sara_zluty_statek_in.p3d",
        "ca\buildings\statek_hl_bud.p3d",
        "ca\buildings\statek_kulna.p3d",
        "ca\buildings\tovarna1.p3d",
        "ca\buildings\zalchata.p3d",
        "ca\buildings\zastavka_jih.p3d",
        "ca\buildings\zastavka_sever.p3d",
        "ca\roads\asf10 100.p3d",
        "ca\roads\asf25.p3d",
        "ca\roads\asf6.p3d",
        "ca\roads\ces25.p3d",
        "ca\roads\ces6.p3d",
        "ca\roads\ces6konec.p3d",
        "ca\roads\ces_d10 25.p3d",
        "ca\roads\ces_d25.p3d",
        "ca\roads\silnice_mesto_zvs.p3d",
        "ca\structures\barn_w\barn_w_01.p3d",
        "ca\structures\house\a_hospital\a_hospital.p3d",
        "ca\structures\house\a_office02\a_office02_dam.p3d",
        "ca\structures\house\a_stationhouse\a_stationhouse.p3d",
        "ca\structures\house\housev2\housev2_02_interier.p3d",
        "ca\structures\house\housev2\housev2_04_interier.p3d",
        "ca\structures\house\housev\housev_2t1.p3d",
        "cup\terrains\cup_terrains_buildings\warehouse\mezzanine\mezzanine_01a.p3d",
        "cup\terrains\cup_terrains_buildings\warehouse\mezzanine\mezzanine_02a.p3d",
        "cup\terrains\cup_terrains_buildings\warehouse\mezzanine\mezzanine_03.p3d",
        "deox_obj2\deox_vkasten.p3d",
        "deox_obj2\deox_wall03nba.p3d",
        "deox_obj\deox_house_b1.p3d",
        "deox_obj\deox_house_c1.p3d",
        "deox_obj\deox_house_d_l1.p3d",
        "deox_obj\deox_house_d_l3.p3d",
        "deox_obj\deox_house_d_l4.p3d",
        "deox_obj\deox_house_d_r1.p3d",
        "deox_obj\deox_house_d_r3.p3d",
        "deox_obj\deox_house_d_r4.p3d",
        "glascontainer\glascontainer.p3d",
        "hag_objects\hag_garage\hag_garage.p3d",
        "mbg\mbg_celle2_objects\mbg_companybuilding_1.p3d",
        "mbg\mbg_killhouses_a3\m\mbg_killhouse_1.p3d",
        "mbg\mbg_killhouses_a3\m\mbg_killhouse_2.p3d",
        "mbg\mbg_killhouses_a3\m\mbg_killhouse_3.p3d",
        "mbg\mbg_killhouses_a3\m\mbg_killhouse_4.p3d",
        "mbg\mbg_killhouses_a3\m\mbg_killhouse_5.p3d",
        "mbg_buildings_3\m\commercial\mbg_ger_pub_1.p3d",
        "mbg_buildings_3\m\commercial\mbg_ger_pub_2.p3d",
        "mbg_buildings_3\m\commercial\mbg_ger_supermarket_1.p3d",
        "mbg_buildings_3\m\commercial\mbg_ger_supermarket_2.p3d",
        "mbg_buildings_3\m\commercial\mbg_ger_supermarket_3.p3d",
        "mbg_buildings_3\m\commercial\mbg_ger_supermarket_4.p3d",
        "mbg_buildings_3\m\housing\mbg_ger_estate_1.p3d",
        "mbg_buildings_3\m\housing\mbg_ger_estate_2.p3d",
        "mbg_buildings_3\m\housing\mbg_ger_hus_1.p3d",
        "mbg_buildings_3\m\housing\mbg_ger_hus_2.p3d",
        "mbg_buildings_3\m\housing\mbg_ger_hus_3.p3d",
        "mbg_buildings_3\m\housing\mbg_ger_hus_4.p3d",
        "mbg_buildings_3\m\housing\mbg_ger_rhus_1.p3d",
        "mbg_buildings_3\m\housing\mbg_ger_rhus_2.p3d",
        "mbg_buildings_3\m\housing\mbg_ger_rhus_3.p3d",
        "mbg_buildings_3\m\housing\mbg_ger_rhus_4.p3d",
        "mbg_buildings_3\m\housing\mbg_ger_rhus_5.p3d",
        "mbg_buildings_3\m\misc\mbg_garage_single_d.p3d",
        "mxfuelstation\max_fuelstation.p3d",
        "wl\wl_buildings\wl_house_01_a.p3d",
        "wl\wl_buildings\wl_house_02_a.p3d",
        "wl\wl_buildings\wl_house_03_a.p3d",
        "wl\wl_buildings\wl_house_04_a.p3d",
        "wl\wl_buildings\wl_house_05_a.p3d"
    ];

    ALIVE_civilianHQBuildingTypes = ALIVE_civilianHQBuildingTypes + [
        "a3\structures_f_enoch\civilian\houses\house_2b02_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2w04_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2w05_f.p3d",
        "ca\buildings\dum_mesto_in_open.p3d",
        "ca\structures\house\a_hospital\a_hospital.p3d",
        "ca\structures\house\a_stationhouse\a_stationhouse.p3d",
        "mbg\mbg_celle2_objects\mbg_companybuilding_1.p3d",
        "wl\wl_buildings\wl_house_02_a.p3d"
    ];

    ALIVE_civilianPopulationBuildingTypes = ALIVE_civilianPopulationBuildingTypes + [
        "a3\structures_f\civ\chapels\chapel_small_v1_f.p3d",
        "a3\structures_f\households\house_big02\i_house_big_02_v1_f.p3d",
        "a3\structures_f\households\house_shop02\i_shop_02_v1_f.p3d",
        "a3\structures_f\households\house_small01\i_house_small_01_v1_f.p3d",
        "a3\structures_f\households\house_small02\i_house_small_02_v3_f.p3d",
        "a3\structures_f\households\wip\unfinished_building_01_f.p3d",
        "a3\structures_f\ind\carservice\carservice_f.p3d",
        "a3\structures_f_argo\cultural\church\church_01_v2_f.p3d",
        "a3\structures_f_argo\industrial\agriculture\barn_01_brown_f.p3d",
        "a3\structures_f_argo\industrial\agriculture\barn_01_grey_f.p3d",
        "a3\structures_f_enoch\civilian\camps\camp_house_01_brown_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1b01_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w07_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2b02_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2w01_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2w04_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2w05_f.p3d",
        "a3\structures_f_enoch\cultural\church_04\church_04_lightblue_f.p3d",
        "a3\structures_f_enoch\cultural\church_04\church_04_white_f.p3d",
        "a3\structures_f_enoch\cultural\church_04\church_04_white_red_f.p3d",
        "a3\structures_f_enoch\industrial\cementworks\cementworks_01_grey_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garageoffice_01_f.p3d",
        "a3\structures_f_enoch\industrial\garages\garagerow_01_large_f.p3d",
        "a3\structures_f_enoch\industrial\sawmills\sawmill_01_f.p3d",
        "a3\structures_f_enoch\infrastructure\railways\rail_station_big_f.p3d",
        "a3\structures_f_exp\civilian\house_native_02\house_native_02_f.p3d",
        "a3\structures_f_exp\commercial\fuelstation_01\fuelstation_01_shop_f.p3d",
        "a3\structures_f_exp\commercial\fuelstation_01\fuelstation_01_workshop_f.p3d",
        "a3\structures_f_exp\commercial\multistorybuilding_04\multistorybuilding_04_f.p3d",
        "a3\structures_f_exp\commercial\shop_city_07\shop_city_07_f.p3d",
        "a3\structures_f_exp\commercial\warehouses\warehouse_03_f.p3d",
        "a3\structures_f_exp\cultural\church_03\church_03_f.p3d",
        "a3\structures_f_exp\industrial\surfacemine_01\sm_01_shed_f.p3d",
        "ca\buildings2\a_generalstore_01\a_generalstore_01.p3d",
        "ca\buildings2\houseruins\r_housev2_03b.p3d",
        "ca\buildings\dum_mesto_in_open.p3d",
        "ca\buildings\sara_domek_sedy.p3d",
        "ca\buildings\sara_stodola.p3d",
        "ca\buildings\sara_stodola2.p3d",
        "ca\buildings\sara_zluty_statek_in.p3d",
        "ca\roads\asf10 100.p3d",
        "ca\roads\asf25.p3d",
        "ca\roads\asf6.p3d",
        "ca\roads\ces25.p3d",
        "ca\roads\ces6.p3d",
        "ca\roads\ces6konec.p3d",
        "ca\roads\ces_d10 25.p3d",
        "ca\roads\ces_d25.p3d",
        "ca\structures\barn_w\barn_w_01.p3d",
        "ca\structures\house\a_hospital\a_hospital.p3d",
        "ca\structures\house\a_stationhouse\a_stationhouse.p3d",
        "ca\structures\house\housev2\housev2_02_interier.p3d",
        "ca\structures\house\housev2\housev2_04_interier.p3d",
        "cup\terrains\cup_terrains_buildings\warehouse\mezzanine\mezzanine_01a.p3d",
        "cup\terrains\cup_terrains_buildings\warehouse\mezzanine\mezzanine_02a.p3d",
        "deox_obj2\deox_vkasten.p3d",
        "deox_obj2\deox_wall03nba.p3d",
        "deox_obj\deox_house_c1.p3d",
        "deox_obj\deox_house_d_l3.p3d",
        "deox_obj\deox_house_d_l4.p3d",
        "deox_obj\deox_house_d_r1.p3d",
        "deox_obj\deox_house_d_r3.p3d",
        "deox_obj\deox_house_d_r4.p3d",
        "mbg\mbg_celle2_objects\mbg_companybuilding_1.p3d",
        "mbg\mbg_killhouses_a3\m\mbg_killhouse_1.p3d",
        "mbg\mbg_killhouses_a3\m\mbg_killhouse_2.p3d",
        "mbg\mbg_killhouses_a3\m\mbg_killhouse_3.p3d",
        "mbg\mbg_killhouses_a3\m\mbg_killhouse_4.p3d",
        "mbg\mbg_killhouses_a3\m\mbg_killhouse_5.p3d",
        "mbg_buildings_3\m\commercial\mbg_ger_pub_1.p3d",
        "mbg_buildings_3\m\commercial\mbg_ger_pub_2.p3d",
        "mbg_buildings_3\m\commercial\mbg_ger_supermarket_1.p3d",
        "mbg_buildings_3\m\commercial\mbg_ger_supermarket_2.p3d",
        "mbg_buildings_3\m\commercial\mbg_ger_supermarket_3.p3d",
        "mbg_buildings_3\m\commercial\mbg_ger_supermarket_4.p3d",
        "mbg_buildings_3\m\housing\mbg_ger_estate_1.p3d",
        "mbg_buildings_3\m\housing\mbg_ger_hus_1.p3d",
        "mbg_buildings_3\m\housing\mbg_ger_hus_2.p3d",
        "mbg_buildings_3\m\housing\mbg_ger_hus_3.p3d",
        "mbg_buildings_3\m\housing\mbg_ger_hus_4.p3d",
        "mbg_buildings_3\m\housing\mbg_ger_rhus_1.p3d",
        "mbg_buildings_3\m\housing\mbg_ger_rhus_2.p3d",
        "mbg_buildings_3\m\housing\mbg_ger_rhus_3.p3d",
        "mbg_buildings_3\m\housing\mbg_ger_rhus_4.p3d",
        "mbg_buildings_3\m\housing\mbg_ger_rhus_5.p3d",
        "wl\wl_buildings\wl_house_01_a.p3d",
        "wl\wl_buildings\wl_house_02_a.p3d",
        "wl\wl_buildings\wl_house_03_a.p3d",
        "wl\wl_buildings\wl_house_04_a.p3d",
        "wl\wl_buildings\wl_house_05_a.p3d"
    ];

    ALIVE_civilianPowerBuildingTypes = ALIVE_civilianPowerBuildingTypes + [
        "a3\structures_f\ind\solarpowerplant\solarpanel_1_f.p3d",
        "a3\structures_f\ind\solarpowerplant\spp_mirror_f.p3d",
        "a3\structures_f\ind\solarpowerplant\spp_panel_broken_f.p3d",
        "a3\structures_f\ind\solarpowerplant\spp_panel_f.p3d",
        "a3\structures_f\ind\solarpowerplant\spp_tower_f.p3d",
        "a3\structures_f\ind\solarpowerplant\spp_transformer_f.p3d",
        "a3\structures_f_enoch\industrial\power\substation_01_f.p3d",
        "a3\structures_f_enoch\industrial\smokestacks\smokestack_01_f.p3d",
        "a3\structures_f_enoch\military\radar\mobileradar_01_generator_f.p3d",
        "ca\buildings2\misc_powerstation\misc_powerstation.p3d",
        "ca\misc3\powergenerator\powergenerator.p3d",
        "ca\structures_e\ind\ind_powerstation\ind_powerstation_ep1.p3d",
        "ca\structures_e\misc\misc_powerline\powlines_transformer1_ep1.p3d"
    ];

    ALIVE_civilianCommsBuildingTypes = ALIVE_civilianCommsBuildingTypes + [
        "a3\structures_f\ind\transmitter_tower\tbox_f.p3d",
        "a3\structures_f\ind\transmitter_tower\ttowerbig_2_f.p3d",
        "ca\buildings\telek1.p3d",
        "ca\buildings\vysilac_fm.p3d"
    ];

    ALIVE_civilianMarineBuildingTypes = ALIVE_civilianMarineBuildingTypes + [
        "a3\structures_f\naval\piers\pier_small_f.p3d",
        "a3\structures_f_exp\industrial\port\containerline_01_f.p3d",
        "a3\structures_f_exp\industrial\port\containerline_02_f.p3d",
        "a3\structures_f_exp\industrial\port\containerline_03_f.p3d",
        "a3\structures_f_exp\industrial\port\mobilecrane_01_hook_f.p3d",
        "a3\structures_f_exp\industrial\port\warehouse_02_f.p3d",
        "a3\structures_f_exp\naval\piers\pierwooden_01_16m_f.p3d",
        "a3\structures_f_exp\naval\piers\pierwooden_02_16m_f.p3d",
        "a3\structures_f_exp\naval\piers\pierwooden_02_hut_f.p3d"
    ];

    ALIVE_civilianRailBuildingTypes = ALIVE_civilianRailBuildingTypes + [
        "a3\structures_f_enoch\infrastructure\railways\rail_station_big_f.p3d",
        "a3\structures_f_enoch\infrastructure\railways\rail_station_small_f.p3d"
    ];

    ALIVE_civilianFuelBuildingTypes = ALIVE_civilianFuelBuildingTypes + [
        "a3\structures_f\ind\fuelstation_small\fs_feed_f.p3d",
        "a3\structures_f\ind\fuelstation_small\fs_roof_f.p3d",
        "a3\structures_f\ind\reservoirtank\reservoirtank_v1_f.p3d",
        "a3\structures_f_argo\commercial\fuelstation_01\fuelstation_01_pump_malevil_f.p3d",
        "a3\structures_f_enoch\industrial\dieselpowerplant_01\dp_bigtank_old_f.p3d",
        "a3\structures_f_enoch\industrial\dieselpowerplant_01\dp_smalltank_old_f.p3d",
        "a3\structures_f_exp\commercial\fuelstation_02\fuelstation_02_pump_f.p3d",
        "a3\structures_f_exp\commercial\fuelstation_02\fuelstation_02_roof_f.p3d",
        "a3\structures_f_exp\industrial\port\storagetank_01_large_f.p3d",
        "a3\structures_f_exp\industrial\port\storagetank_01_small_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_storagebin_medium_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_storagebin_small_f.p3d",
        "a3\structures_f_exp\industrial\surfacemine_01\sm_01_reservoirtower_f.p3d",
        "ca\buildings\benzina_schnell.p3d",
        "mxfuelstation\max_fuelstation.p3d"
    ];

    ALIVE_civilianConstructionBuildingTypes = ALIVE_civilianConstructionBuildingTypes + [
        "a3\structures_f\ind\crane\crane_f.p3d",
        "a3\structures_f\ind\dieselpowerplant\dp_mainfactory_f.p3d",
        "a3\structures_f_enoch\industrial\cementworks\cementworks_01_grey_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_04_f.p3d",
        "a3\structures_f_enoch\industrial\sawmills\sawmill_01_f.p3d",
        "a3\structures_f_enoch\industrial\smokestacks\smokestack_01_factory_f.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_washer_f.p3d",
        "ca\buildings2\ind_cementworks\ind_silovelke\ind_silovelke_01.p3d",
        "ca\buildings\misc\leseni2x.p3d",
        "ca\buildings\misc\leseni4x.p3d",
        "ca\structures\ind_sawmill\ind_sawmill.p3d",
        "ca\structures\ind_sawmill\ind_sawmillpen.p3d",
        "cup\terrains\cup_terrains_buildings\warehouse\mezzanine\mezzanine_01a.p3d",
        "cup\terrains\cup_terrains_buildings\warehouse\mezzanine\mezzanine_02a.p3d"
    ];

};
