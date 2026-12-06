// ALiVE 3 index v3.1, made 2026-12-05 by the ALiVE web indexer, building positions measured
private["_worldName"];

_worldName = tolower(worldName);

["SETTING UP MAP: grave_bridge (ALiVE 3 index v3.1, 2026-12-05)"] call ALiVE_fnc_dump;

ALiVE_indexVersion = ["3.1", "2026-12-05", "web", true];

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

ALiVE_mapCompositionType = "Bocage";

 if (tolower(_worldName) == "grave_bridge") then {
    ALIVE_Indexing_Blacklist = ALIVE_Indexing_Blacklist + [
        "ww2\spe_structures2\industrial\mine\spe_mine_crane.p3d",
        "ww2\spe_structures2\industrial\mine\spe_mine_entrance.p3d",
        "ww2\spe_structures2\industrial\mine\spe_mineoven_tall.p3d",
        "ww2\spe_structures2\infrastructure\platforms\spe_platform_corner_135.p3d",
        "ww2\spe_structures2\military\spe_tarp_corner_l.p3d",
        "ww2\spe_structures2\military\spe_tarp_corner_r.p3d",
        "ww2\spe_structures2\military\spe_tarp_side.p3d",
        "ww2\spe_structures2\military\spe_tarp_small_02_r.p3d",
        "ww2\spe_structures2\military\spe_trenchlogwall_01_post.p3d",
        "ww2\spe_structures2\military\spe_trenchlogwall_01_roof.p3d",
        "ww2\spe_structures\items\civilian\spe_coffeetable.p3d",
        "ww2\spe_structures\items\civilian\spe_sidetable_01.p3d",
        "ww2\spe_structures\military\spe_maintenancecrane.p3d",
        "ww2\spe_structures\military\spe_netting_01.p3d",
        "ww2\spe_structures\military\spe_netting_02.p3d",
        "ww2\spe_structures\military\spe_radio_ger.p3d",
        "ww2\spe_structures\military\supplies\spe_ammocrate_us_01.p3d",
        "ww2\spe_structures\military\supplies\spe_ammocrate_us_04.p3d",
        "ww2\spe_structures\military\trenches\spe_cnc_trench_135_ext.p3d",
        "ww2\spe_structures\military\trenches\spe_cnc_trench_90_int.p3d"
    ];

    ALIVE_militaryBuildingTypes = ALIVE_militaryBuildingTypes + [
        "a3\structures_f_enoch\industrial\farms\barn_04_f.p3d",
        "a3\structures_f_enoch\military\barracks\guardbox_01_brown_f.p3d",
        "a3\structures_f_enoch\military\barracks\guardbox_01_green_f.p3d",
        "a3\structures_f_enoch\military\barracks\guardbox_01_smooth_f.p3d",
        "a3\structures_f_enoch\military\bunkers\bunker_02_light_left_f.p3d",
        "a3\structures_f_enoch\military\bunkers\bunker_02_light_right_f.p3d",
        "a3\structures_f_enoch\military\bunkers\bunker_02_right_f.p3d",
        "a3\structures_f_enoch\military\radar\radar_01_kitchen_f.p3d",
        "ww2\spe_structures\civilian\church\spe_church_belltower_01.p3d",
        "ww2\spe_structures\civilian\church\spe_church_belltower_02.p3d",
        "ww2\spe_structures\civilian\church\spe_church_belltower_03.p3d",
        "ww2\spe_structures\civilian\dominants\spe_chateau_01.p3d",
        "ww2\spe_structures\civilian\dominants\spe_townhall.p3d",
        "ww2\spe_structures\civilian\house\spe_house_arch_02.p3d",
        "ww2\spe_structures\civilian\house\spe_manor_house.p3d",
        "ww2\spe_structures\military\casemate\spe_h134.p3d",
        "ww2\spe_structures\military\casemate\spe_h612.p3d",
        "ww2\spe_structures\military\casemate\spe_h667.p3d",
        "ww2\spe_structures\military\spe_guardbox.p3d",
        "ww2\spe_structures\spe_a3_cultural\spe_a3_church_04_white_red_damaged.p3d"
    ];

    ALIVE_militaryParkingBuildingTypes = ALIVE_militaryParkingBuildingTypes + [
        "a3\structures_f_enoch\industrial\farms\barn_04_f.p3d",
        "ww2\spe_structures\civilian\church\spe_church_belltower_01.p3d",
        "ww2\spe_structures\civilian\church\spe_church_belltower_03.p3d",
        "ww2\spe_structures\civilian\dominants\spe_chateau_01.p3d",
        "ww2\spe_structures\military\casemate\spe_h134.p3d",
        "ww2\spe_structures\military\spe_guardbox.p3d",
        "ww2\spe_structures\spe_a3_cultural\spe_a3_church_04_white_red_damaged.p3d"
    ];

    ALIVE_militarySupplyBuildingTypes = ALIVE_militarySupplyBuildingTypes + [
        "a3\structures_f_enoch\industrial\farms\barn_04_f.p3d",
        "ww2\spe_structures\civilian\dominants\spe_chateau_01.p3d",
        "ww2\spe_structures\military\casemate\spe_h667.p3d"
    ];

    ALIVE_militaryHQBuildingTypes = ALIVE_militaryHQBuildingTypes + [
        "ww2\spe_structures\civilian\dominants\spe_chateau_01.p3d",
        "ww2\spe_structures\civilian\dominants\spe_townhall.p3d",
        "ww2\spe_structures\civilian\house\spe_house_arch_02.p3d",
        "ww2\spe_structures\civilian\house\spe_manor_house.p3d",
        "ww2\spe_structures\spe_a3_cultural\spe_a3_church_04_white_red_damaged.p3d"
    ];

    ALIVE_militaryFieldworkBuildingTypes = ALIVE_militaryFieldworkBuildingTypes + [
        "a3\structures_f_enoch\military\bunkers\bunker_02_light_left_f.p3d",
        "a3\structures_f_enoch\military\bunkers\bunker_02_light_right_f.p3d",
        "a3\structures_f_enoch\military\bunkers\bunker_02_right_f.p3d"
    ];

    ALIVE_civilianSettlementBuildingTypes = ALIVE_civilianSettlementBuildingTypes + [
        "a3\props_f_enoch\civilian\forest\deerstand_01_f.p3d",
        "a3\props_f_enoch\civilian\forest\feedshack_01_f.p3d",
        "a3\structures_f_argo\industrial\agriculture\shed_08_brown_f.p3d",
        "a3\structures_f_argo\industrial\agriculture\shed_08_grey_f.p3d",
        "a3\structures_f_enoch\civilian\camps\camp_house_01_brown_f.p3d",
        "a3\structures_f_enoch\civilian\camps\camp_house_01_brown_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\camps\caravan_01_rust_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w13_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_09_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_10_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_11_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_12_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_13_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_14_f.p3d",
        "a3\structures_f_enoch\cultural\castleruins\castleruins_01_bastion_f.p3d",
        "a3\structures_f_enoch\cultural\chapel_02\chapel_02_white_f.p3d",
        "a3\structures_f_enoch\cultural\chapel_02\chapel_02_yellow_f.p3d",
        "a3\structures_f_enoch\cultural\church_04\church_04_red_f.p3d",
        "a3\structures_f_enoch\industrial\cementworks\cementworks_01_brick_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_02_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_03_large_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_03_small_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_04_f.p3d",
        "a3\structures_f_enoch\industrial\farms\cowshed_01_a_f.p3d",
        "a3\structures_f_enoch\industrial\farms\cowshed_01_b_f.p3d",
        "a3\structures_f_enoch\industrial\farms\cowshed_01_c_f.p3d",
        "a3\structures_f_enoch\industrial\houses\workshop_02_f.p3d",
        "a3\structures_f_enoch\industrial\houses\workshop_02_grey_f.p3d",
        "a3\structures_f_enoch\industrial\sawmills\sawmill_01_f.p3d",
        "a3\structures_f_enoch\industrial\sheds\i_shed_ind_old_f.p3d",
        "a3\structures_f_enoch\industrial\sheds\industrialshed_01_f.p3d",
        "a3\structures_f_enoch\infrastructure\railways\rail_warehouse_small_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_big_01_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_big_01_half_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_big_02_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_big_03_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_big_03_half_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_small_02_f.p3d",
        "a3\structures_f_exp\civilian\house_native_01\house_native_01_f.p3d",
        "a3\structures_f_exp\civilian\house_native_02\house_native_02_f.p3d",
        "a3\structures_f_exp\civilian\sheds\shed_03_f.p3d",
        "a3\structures_f_exp\civilian\sheds\shed_07_f.p3d",
        "ww2\spe_structures2\civilian\house\spe_townhouse_01.p3d",
        "ww2\spe_structures2\civilian\house\spe_townhouse_02.p3d",
        "ww2\spe_structures2\civilian\house\spe_townhouse_03.p3d",
        "ww2\spe_structures2\cultural\abbaye\spe_abbaye_church.p3d",
        "ww2\spe_structures2\cultural\abbaye\spe_abbaye_crypt.p3d",
        "ww2\spe_structures2\cultural\abbaye\spe_abbaye_library.p3d",
        "ww2\spe_structures2\cultural\abbaye\spe_abbaye_tail_right.p3d",
        "ww2\spe_structures2\cultural\chapel\spe_chapel_01.p3d",
        "ww2\spe_structures2\industrial\mine\spe_mine_office.p3d",
        "ww2\spe_structures2\industrial\mine\spe_mine_platform.p3d",
        "ww2\spe_structures2\industrial\mine\spe_mine_shed.p3d",
        "ww2\spe_structures\civilian\church\spe_church_front.p3d",
        "ww2\spe_structures\civilian\church\spe_church_rear_02.p3d",
        "ww2\spe_structures\civilian\dominants\spe_chateau_01.p3d",
        "ww2\spe_structures\civilian\house\spe_bunkhouse.p3d",
        "ww2\spe_structures\civilian\house\spe_corner_house_01.p3d",
        "ww2\spe_structures\civilian\house\spe_corner_house_01b.p3d",
        "ww2\spe_structures\civilian\house\spe_corner_house_01c.p3d",
        "ww2\spe_structures\civilian\house\spe_corner_house_02.p3d",
        "ww2\spe_structures\civilian\house\spe_corner_house_03.p3d",
        "ww2\spe_structures\civilian\house\spe_corner_house_04.p3d",
        "ww2\spe_structures\civilian\house\spe_corner_house_05.p3d",
        "ww2\spe_structures\civilian\house\spe_corner_house_06.p3d",
        "ww2\spe_structures\civilian\house\spe_house_arch_01.p3d",
        "ww2\spe_structures\civilian\house\spe_house_big_01.p3d",
        "ww2\spe_structures\civilian\house\spe_house_big_02.p3d",
        "ww2\spe_structures\civilian\house\spe_house_big_03.p3d",
        "ww2\spe_structures\civilian\house\spe_house_big_04.p3d",
        "ww2\spe_structures\civilian\house\spe_house_small_01.p3d",
        "ww2\spe_structures\civilian\house\spe_house_small_02.p3d",
        "ww2\spe_structures\civilian\house\spe_house_small_03.p3d",
        "ww2\spe_structures\civilian\house\spe_house_small_04.p3d",
        "ww2\spe_structures\civilian\house\spe_house_thatch_01.p3d",
        "ww2\spe_structures\civilian\house\spe_house_thatch_02.p3d",
        "ww2\spe_structures\civilian\house\spe_house_thatch_03.p3d",
        "ww2\spe_structures\civilian\house\spe_house_thatch_04.p3d",
        "ww2\spe_structures\civilian\house\spe_house_thatch_05.p3d",
        "ww2\spe_structures\civilian\house\spe_manor_house.p3d",
        "ww2\spe_structures\commercial\office\spe_office_small_01.p3d",
        "ww2\spe_structures\commercial\office\spe_office_small_02.p3d",
        "ww2\spe_structures\commercial\shops\spe_shop_01.p3d",
        "ww2\spe_structures\commercial\shops\spe_shop_02.p3d",
        "ww2\spe_structures\commercial\shops\spe_shop_03.p3d",
        "ww2\spe_structures\commercial\shops\spe_shop_04.p3d",
        "ww2\spe_structures\industrial\agriculture\spe_barn_01.p3d",
        "ww2\spe_structures\industrial\agriculture\spe_barn_thatch_01.p3d",
        "ww2\spe_structures\industrial\agriculture\spe_barn_thatch_02.p3d",
        "ww2\spe_structures\industrial\agriculture\spe_farmhouse_01.p3d",
        "ww2\spe_structures\infrastructure\water_tower\spe_water_tower_01.p3d",
        "ww2\spe_structures\ruins\spe_house_arch_01_ruins.p3d",
        "ww2\spe_structures\ruins\spe_house_small_01_ruins.p3d",
        "ww2\spe_structures\ruins\spe_office_small_01_ruins.p3d",
        "ww2\spe_structures\spe_a3_agriculture\spe_a3_barn_01_brown.p3d",
        "ww2\spe_structures\spe_a3_agriculture\spe_a3_barn_01_grey.p3d",
        "ww2\spe_structures\spe_a3_camps\spe_a3_caravan_01_green.p3d",
        "ww2\spe_structures\spe_a3_cultural\spe_a3_church_04_white_red_damaged.p3d"
    ];

    ALIVE_civilianHQBuildingTypes = ALIVE_civilianHQBuildingTypes + [
        "ww2\spe_structures2\cultural\abbaye\spe_abbaye_crypt.p3d",
        "ww2\spe_structures\civilian\dominants\spe_chateau_01.p3d",
        "ww2\spe_structures\civilian\house\spe_bunkhouse.p3d",
        "ww2\spe_structures\civilian\house\spe_house_big_01.p3d",
        "ww2\spe_structures\civilian\house\spe_house_big_03.p3d",
        "ww2\spe_structures\civilian\house\spe_manor_house.p3d"
    ];

    ALIVE_civilianPopulationBuildingTypes = ALIVE_civilianPopulationBuildingTypes + [
        "a3\structures_f_enoch\civilian\camps\camp_house_01_brown_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w13_f.p3d",
        "a3\structures_f_enoch\cultural\church_04\church_04_red_f.p3d",
        "a3\structures_f_enoch\industrial\sawmills\sawmill_01_f.p3d",
        "a3\structures_f_exp\civilian\house_native_01\house_native_01_f.p3d",
        "a3\structures_f_exp\civilian\house_native_02\house_native_02_f.p3d",
        "ww2\spe_structures2\civilian\house\spe_townhouse_01.p3d",
        "ww2\spe_structures2\civilian\house\spe_townhouse_02.p3d",
        "ww2\spe_structures2\civilian\house\spe_townhouse_03.p3d",
        "ww2\spe_structures2\cultural\abbaye\spe_abbaye_church.p3d",
        "ww2\spe_structures2\cultural\abbaye\spe_abbaye_library.p3d",
        "ww2\spe_structures2\cultural\chapel\spe_chapel_01.p3d",
        "ww2\spe_structures2\industrial\mine\spe_mine_office.p3d",
        "ww2\spe_structures\civilian\church\spe_church_front.p3d",
        "ww2\spe_structures\civilian\house\spe_bunkhouse.p3d",
        "ww2\spe_structures\civilian\house\spe_corner_house_01.p3d",
        "ww2\spe_structures\civilian\house\spe_corner_house_01b.p3d",
        "ww2\spe_structures\civilian\house\spe_corner_house_01c.p3d",
        "ww2\spe_structures\civilian\house\spe_corner_house_02.p3d",
        "ww2\spe_structures\civilian\house\spe_corner_house_03.p3d",
        "ww2\spe_structures\civilian\house\spe_corner_house_04.p3d",
        "ww2\spe_structures\civilian\house\spe_corner_house_05.p3d",
        "ww2\spe_structures\civilian\house\spe_corner_house_06.p3d",
        "ww2\spe_structures\civilian\house\spe_house_arch_01.p3d",
        "ww2\spe_structures\civilian\house\spe_house_big_01.p3d",
        "ww2\spe_structures\civilian\house\spe_house_big_02.p3d",
        "ww2\spe_structures\civilian\house\spe_house_big_03.p3d",
        "ww2\spe_structures\civilian\house\spe_house_big_04.p3d",
        "ww2\spe_structures\civilian\house\spe_house_small_01.p3d",
        "ww2\spe_structures\civilian\house\spe_house_small_02.p3d",
        "ww2\spe_structures\civilian\house\spe_house_small_03.p3d",
        "ww2\spe_structures\civilian\house\spe_house_small_04.p3d",
        "ww2\spe_structures\civilian\house\spe_house_thatch_01.p3d",
        "ww2\spe_structures\civilian\house\spe_house_thatch_02.p3d",
        "ww2\spe_structures\civilian\house\spe_house_thatch_03.p3d",
        "ww2\spe_structures\civilian\house\spe_house_thatch_04.p3d",
        "ww2\spe_structures\civilian\house\spe_house_thatch_05.p3d",
        "ww2\spe_structures\civilian\house\spe_manor_house.p3d",
        "ww2\spe_structures\commercial\office\spe_office_small_01.p3d",
        "ww2\spe_structures\commercial\office\spe_office_small_02.p3d",
        "ww2\spe_structures\commercial\shops\spe_shop_01.p3d",
        "ww2\spe_structures\commercial\shops\spe_shop_02.p3d",
        "ww2\spe_structures\commercial\shops\spe_shop_03.p3d",
        "ww2\spe_structures\commercial\shops\spe_shop_04.p3d",
        "ww2\spe_structures\industrial\agriculture\spe_barn_01.p3d",
        "ww2\spe_structures\industrial\agriculture\spe_barn_thatch_01.p3d",
        "ww2\spe_structures\industrial\agriculture\spe_farmhouse_01.p3d",
        "ww2\spe_structures\spe_a3_agriculture\spe_a3_barn_01_brown.p3d",
        "ww2\spe_structures\spe_a3_cultural\spe_a3_church_04_white_red_damaged.p3d"
    ];

    ALIVE_civilianMarineBuildingTypes = ALIVE_civilianMarineBuildingTypes + [
        "a3\structures_f_exp\naval\piers\pierwooden_01_hut_f.p3d"
    ];

    ALIVE_civilianFuelBuildingTypes = ALIVE_civilianFuelBuildingTypes + [
        "ww2\spe_structures\infrastructure\water_tower\spe_water_tower_01.p3d"
    ];

    ALIVE_civilianConstructionBuildingTypes = ALIVE_civilianConstructionBuildingTypes + [
        "a3\structures_f_enoch\industrial\farms\barn_04_f.p3d",
        "a3\structures_f_enoch\industrial\sawmills\sawmill_01_f.p3d"
    ];

};
