// ALiVE 3 index v3.1, made 2026-12-05 by the ALiVE web indexer, building positions measured
private["_worldName"];

_worldName = tolower(worldName);

["SETTING UP MAP: swu_france_benouville (ALiVE 3 index v3.1, 2026-12-05)"] call ALiVE_fnc_dump;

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

 if (tolower(_worldName) == "swu_france_benouville") then {
    ALIVE_Indexing_Blacklist = ALIVE_Indexing_Blacklist + [
        "a3\animals_f\cl_leaf2.p3d",
        "a3\animals_f\cl_leaf3.p3d",
        "a3\data_f_enoch\data\virtualsound_01_f.p3d",
        "ww2\spe_structures2\items\civilian\spe_wheel.p3d",
        "ww2\spe_structures\civilian\church\spe_church_bell.p3d",
        "ww2\spe_structures\infrastructure\spe_mud_decal.p3d",
        "ww2\spe_structures\items\agriculture\spe_apple_single_vis.p3d",
        "ww2\spe_structures\items\civilian\spe_chateautable_01.p3d",
        "ww2\spe_structures\items\civilian\spe_coffeetable.p3d",
        "ww2\spe_structures\military\spe_maintenancecrane.p3d",
        "ww2\spe_structures\military\spe_radio_ger.p3d",
        "ww2\spe_structures\military\supplies\spe_pak40box_01.p3d",
        "ww2_swu\assets_m\vehicles\wrecks_m\swu_if_kfz1_wreck.p3d",
        "ww2_swu\assets_m\vehicles\wrecks_m\swu_if_opelblitz_wreck.p3d",
        "ww2_swu\assets_m\vehicles\wrecks_m\swu_if_opelblitz_wreck2.p3d",
        "ww2_swu\objects_m\misc\ww2_falloffs_m\swu_ww2_falloff_flat.p3d",
        "ww2_swu\objects_m\misc\ww2_falloffs_m\swu_ww2_falloff_high.p3d",
        "ww2_swu\objects_m\misc\ww2_falloffs_m\swu_ww2_falloff_high_concave.p3d",
        "ww2_swu\objects_m\misc\ww2_falloffs_m\swu_ww2_falloff_high_convex.p3d",
        "ww2_swu\objects_m\misc\ww2_falloffs_m\swu_ww2_falloff_high_end01.p3d",
        "ww2_swu\objects_m\misc\ww2_falloffs_m\swu_ww2_falloff_high_end02.p3d",
        "ww2_swu\objects_m\misc\ww2_falloffs_m\swu_ww2_falloff_small.p3d",
        "ww2_swu\objects_m\misc\ww2_falloffs_m\swu_ww2_falloff_small_concave.p3d",
        "ww2_swu\objects_m\misc\ww2_falloffs_m\swu_ww2_falloff_small_convex.p3d",
        "ww2_swu\objects_m\misc\ww2_falloffs_m\swu_ww2_falloff_small_end01.p3d",
        "ww2_swu\objects_m\misc\ww2_falloffs_m\swu_ww2_falloff_small_end02.p3d",
        "ww2_swu\objects_m\misc\ww2_misc_m\ground_decals\summer\light\swu_decal_mud_road_light_1.p3d",
        "ww2_swu\objects_m\misc\ww2_misc_m\ground_decals\summer\light\swu_decal_mud_road_light_2.p3d",
        "ww2_swu\objects_m\misc\ww2_misc_m\ground_decals\summer\light\swu_decal_mud_road_light_3.p3d",
        "ww2_swu\objects_m\misc\ww2_misc_m\ground_decals\summer\light\swu_decal_mud_road_light_4.p3d",
        "ww2_swu\objects_m\misc\ww2_misc_m\ground_decals\summer\swu_decal_mud_road_1.p3d",
        "ww2_swu\objects_m\misc\ww2_misc_m\ground_decals\summer\swu_decal_mud_road_2.p3d",
        "ww2_swu\objects_m\misc\ww2_misc_m\ground_decals\summer\swu_decal_mud_road_3.p3d",
        "ww2_swu\objects_m\misc\ww2_misc_m\ground_decals\summer\swu_decal_mud_road_5.p3d",
        "ww2_swu\objects_m\misc\ww2_misc_m\ground_decals\summer\swu_decal_mud_road_8.p3d",
        "ww2_swu\objects_m\misc\ww2_misc_m\ground_decals\summer\swu_mud_wet_step.p3d",
        "ww2_swu\objects_m\misc\ww2_misc_m\oderbruch\swu_ww2_powerwire_1x15m.p3d",
        "ww2_swu\objects_m\misc\ww2_misc_m\oderbruch\swu_ww2_wall_fence_metal_1.p3d",
        "ww2_swu\objects_m\misc\ww2_misc_m\oderbruch\swu_ww2_wall_fence_metal_1_pole.p3d",
        "ww2_swu\objects_m\misc\ww2_misc_m\oderbruch\swu_ww2_wall_fence_wood_4.p3d",
        "ww2_swu\objects_m\misc\ww2_misc_m\swu_ww2_bunker_stove.p3d",
        "ww2_swu\objects_m\misc\ww2_misc_m\swu_ww2_bunker_stoveextended.p3d",
        "ww2_swu\objects_m\misc\ww2_misc_m\swu_ww2_church_bench.p3d",
        "ww2_swu\objects_m\misc\ww2_obstacles_m\swu_ww2_tetra.p3d",
        "ww2_swu\objects_m\misc\ww2_supplies_m\swu_ww2_wooden_barrel_large_onside.p3d",
        "ww2_swu\objects_m\misc\ww2_walls_m\swu_ww2_vineyardfence_wooden.p3d",
        "ww2_swu\objects_m\misc\ww2_walls_m\swu_ww2_vineyardfence_wooden_half.p3d",
        "ww2_swu\objects_m\misc\ww2_walls_m\swu_ww2_wooden_fence_01.p3d",
        "ww2_swu\objects_m\misc\ww2_walls_m\swu_ww2_wooden_fence_hole.p3d",
        "ww2_swu\objects_m\misc\ww2_walls_m\swu_ww2_wooden_fence_post.p3d",
        "ww2_swu\objects_m\structures\if_buildings_m\swu_ww2_well.p3d",
        "ww2_swu\objects_m\structures\ww2_pegasus_bridge_m\swu_ww2_pegasus_bridge.p3d",
        "ww2_swu\objects_m\structures\ww2_pegasus_bridge_m\swu_ww2_pegasus_bridge_control.p3d",
        "ww2_swu\objects_m\structures\ww2_pegasus_bridge_m\swu_ww2_pegasus_bridge_pathlod.p3d",
        "ww2_swu\objects_m\structures\ww2_pegasus_bridge_m\swu_ww2_ranville_bridge.p3d",
        "ww2_swu\objects_m\structures\ww2_pegasus_bridge_m\swu_ww2_ranville_bridge_end_01.p3d",
        "ww2_swu\objects_m\structures\ww2_pegasus_bridge_m\swu_ww2_ranville_bridge_pathlod.p3d",
        "ww2_swu\objects_m\structures\ww2_pegasus_bridge_m\swu_ww2_river_outlet.p3d",
        "ww2_swu\objects_m\structures\ww2_trenches_m\swu_ww2_dug_out_roof_gravel.p3d",
        "ww2_swu\objects_m\structures\ww2_trenches_m\swu_ww2_parapet_gravel.p3d",
        "ww2_swu\objects_m\structures\ww2_trenches_m\swu_ww2_swu_corrugated_roof.p3d",
        "ww2_swu\objects_m\structures\ww2_trenches_m\swu_ww2_swu_trench_corner_dirt.p3d",
        "ww2_swu\objects_m\structures\ww2_trenches_m\swu_ww2_swu_trench_end_dirt.p3d",
        "ww2_swu\objects_m\structures\ww2_trenches_m\swu_ww2_swu_trench_long_dirt.p3d",
        "ww2_swu\objects_m\structures\ww2_trenches_m\swu_ww2_swu_trench_short_dirt.p3d",
        "ww2_swu\objects_m\structures\ww2_trenches_m\swu_ww2_swu_trench_short_half_dirt.p3d",
        "ww2_swu\objects_m\structures\ww2_trenches_m\swu_ww2_swu_trench_tjunction_dirt.p3d"
    ];

    ALIVE_militaryBuildingTypes = ALIVE_militaryBuildingTypes + [
        "ww2\spe_structures\civilian\church\spe_church_belltower_01.p3d",
        "ww2\spe_structures\civilian\church\spe_church_belltower_02.p3d",
        "ww2\spe_structures\civilian\church\spe_church_belltower_03.p3d",
        "ww2\spe_structures\civilian\dominants\spe_chateau_01.p3d",
        "ww2\spe_structures\civilian\dominants\spe_townhall.p3d",
        "ww2\spe_structures\civilian\house\spe_house_arch_02.p3d",
        "ww2\spe_structures\civilian\house\spe_manor_house.p3d",
        "ww2\spe_structures\military\casemate\spe_58c.p3d",
        "ww2\spe_structures\military\casemate\spe_h134.p3d",
        "ww2\spe_structures\military\casemate\spe_h607.p3d",
        "ww2\spe_structures\military\casemate\spe_h612.p3d",
        "ww2\spe_structures\military\casemate\spe_h630.p3d",
        "ww2\spe_structures\military\casemate\spe_h667.p3d",
        "ww2\spe_structures\military\spe_guardbox.p3d",
        "ww2_swu\objects_m\structures\ww2_bunkers_m\swu_ww2_bunker_aa.p3d",
        "ww2_swu\objects_m\structures\ww2_bunkers_m\swu_ww2_bunker_aa_camo.p3d",
        "ww2_swu\objects_m\structures\ww2_bunkers_m\swu_ww2_bunker_aa_camonet.p3d",
        "ww2_swu\objects_m\structures\ww2_bunkers_m\swu_ww2_bunker_rs65a_pegasus.p3d",
        "ww2_swu\objects_m\structures\ww2_bunkers_m\swu_ww2_frost_hq_bunker.p3d"
    ];

    ALIVE_militaryParkingBuildingTypes = ALIVE_militaryParkingBuildingTypes + [
        "ww2\spe_structures\civilian\church\spe_church_belltower_01.p3d",
        "ww2\spe_structures\civilian\church\spe_church_belltower_03.p3d",
        "ww2\spe_structures\civilian\dominants\spe_chateau_01.p3d",
        "ww2\spe_structures\military\casemate\spe_h134.p3d",
        "ww2\spe_structures\military\spe_guardbox.p3d"
    ];

    ALIVE_militarySupplyBuildingTypes = ALIVE_militarySupplyBuildingTypes + [
        "ww2\spe_structures\civilian\dominants\spe_chateau_01.p3d",
        "ww2\spe_structures\military\casemate\spe_h607.p3d",
        "ww2\spe_structures\military\casemate\spe_h667.p3d",
        "ww2_swu\objects_m\structures\ww2_bunkers_m\swu_ww2_bunker_rs65a_pegasus.p3d",
        "ww2_swu\objects_m\structures\ww2_bunkers_m\swu_ww2_frost_hq_bunker.p3d"
    ];

    ALIVE_militaryHQBuildingTypes = ALIVE_militaryHQBuildingTypes + [
        "ww2\spe_structures\civilian\dominants\spe_chateau_01.p3d",
        "ww2\spe_structures\civilian\dominants\spe_townhall.p3d",
        "ww2\spe_structures\civilian\house\spe_house_arch_02.p3d",
        "ww2\spe_structures\civilian\house\spe_manor_house.p3d",
        "ww2\spe_structures\military\casemate\spe_h630.p3d",
        "ww2_swu\objects_m\structures\ww2_bunkers_m\swu_ww2_frost_hq_bunker.p3d"
    ];

    ALIVE_militaryFieldworkBuildingTypes = ALIVE_militaryFieldworkBuildingTypes + [
        "ww2_swu\objects_m\structures\ww2_bunkers_m\swu_ww2_bunker_aa.p3d",
        "ww2_swu\objects_m\structures\ww2_bunkers_m\swu_ww2_bunker_aa_camo.p3d",
        "ww2_swu\objects_m\structures\ww2_bunkers_m\swu_ww2_bunker_aa_camonet.p3d",
        "ww2_swu\objects_m\structures\ww2_bunkers_m\swu_ww2_bunker_rs65a_pegasus.p3d",
        "ww2_swu\objects_m\structures\ww2_bunkers_m\swu_ww2_frost_hq_bunker.p3d",
        "ww2_swu\objects_m\structures\ww2_trenches_m\swu_ww2_swu_trench_corner_dirt.p3d",
        "ww2_swu\objects_m\structures\ww2_trenches_m\swu_ww2_swu_trench_end_dirt.p3d",
        "ww2_swu\objects_m\structures\ww2_trenches_m\swu_ww2_swu_trench_long_dirt.p3d",
        "ww2_swu\objects_m\structures\ww2_trenches_m\swu_ww2_swu_trench_short_dirt.p3d",
        "ww2_swu\objects_m\structures\ww2_trenches_m\swu_ww2_swu_trench_tjunction_dirt.p3d"
    ];

    ALIVE_civilianSettlementBuildingTypes = ALIVE_civilianSettlementBuildingTypes + [
        "a3\props_f_enoch\civilian\forest\feedshack_01_f.p3d",
        "a3\structures_f_enoch\civilian\camps\caravan_01_rust_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w08_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_1w10_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\houses\house_2b01_ruins_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_09_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_10_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_11_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_12_f.p3d",
        "a3\structures_f_enoch\civilian\sheds\shed_14_f.p3d",
        "a3\structures_f_enoch\cultural\castleruins\castleruins_01_bastion_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_02_f.p3d",
        "a3\structures_f_enoch\industrial\farms\cowshed_01_a_f.p3d",
        "a3\structures_f_enoch\industrial\farms\cowshed_01_b_f.p3d",
        "a3\structures_f_enoch\industrial\farms\cowshed_01_c_f.p3d",
        "a3\structures_f_enoch\industrial\farms\greenhouse_01_f.p3d",
        "a3\structures_f_exp\civilian\sheds\shed_02_f.p3d",
        "ww2\spe_structures2\civilian\house\spe_townhouse_01.p3d",
        "ww2\spe_structures2\civilian\house\spe_townhouse_02.p3d",
        "ww2\spe_structures2\civilian\house\spe_townhouse_03.p3d",
        "ww2\spe_structures2\commercial\shop\spe_shop_05.p3d",
        "ww2\spe_structures2\cultural\abbaye\spe_abbaye_tail_right.p3d",
        "ww2\spe_structures2\cultural\chapel\spe_chapel_01.p3d",
        "ww2\spe_structures2\industrial\mine\spe_mine_office.p3d",
        "ww2\spe_structures\civilian\church\spe_church_front.p3d",
        "ww2\spe_structures\civilian\church\spe_church_rear_01.p3d",
        "ww2\spe_structures\civilian\dominants\spe_chateau_01.p3d",
        "ww2\spe_structures\civilian\house\spe_bunkhouse.p3d",
        "ww2\spe_structures\civilian\house\spe_corner_house_01.p3d",
        "ww2\spe_structures\civilian\house\spe_corner_house_01b.p3d",
        "ww2\spe_structures\civilian\house\spe_corner_house_01c.p3d",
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
        "ww2\spe_structures\civilian\house\spe_manor_house.p3d",
        "ww2\spe_structures\commercial\office\spe_office_small_02.p3d",
        "ww2\spe_structures\commercial\shops\spe_shop_01.p3d",
        "ww2\spe_structures\commercial\shops\spe_shop_02.p3d",
        "ww2\spe_structures\commercial\shops\spe_shop_03.p3d",
        "ww2\spe_structures\commercial\shops\spe_shop_04.p3d",
        "ww2\spe_structures\industrial\agriculture\spe_barn_01.p3d",
        "ww2\spe_structures\industrial\agriculture\spe_barn_thatch_01.p3d",
        "ww2\spe_structures\industrial\agriculture\spe_barn_thatch_02.p3d",
        "ww2\spe_structures\industrial\agriculture\spe_farmhouse_01.p3d",
        "ww2\spe_structures\ruins\spe_house_big_04_ruins.p3d",
        "ww2\spe_structures\spe_a3_camps\spe_a3_caravan_01_green.p3d",
        "ww2_swu\objects_m\structures\if_buildings_m\swu_ww2_banya_destroyed.p3d",
        "ww2_swu\objects_m\structures\if_buildings_m\swu_ww2_chik_house2.p3d",
        "ww2_swu\objects_m\structures\if_buildings_m\swu_ww2_city_house_2floor.p3d",
        "ww2_swu\objects_m\structures\if_buildingsfrance_m\swu_ww2_city_house_2e_lone_3_france.p3d",
        "ww2_swu\objects_m\structures\if_buildingsfrance_m\swu_ww2_city_house_2e_lone_france.p3d",
        "ww2_swu\objects_m\structures\if_buildingsfrance_m\swu_ww2_corner_house_2e_3_france.p3d",
        "ww2_swu\objects_m\structures\if_buildingsfrance_m\swu_ww2_corner_house_2e_4_france.p3d",
        "ww2_swu\objects_m\structures\if_buildingsrw_m\swu_ww2_shed_m01.p3d"
    ];

    ALIVE_civilianHQBuildingTypes = ALIVE_civilianHQBuildingTypes + [
        "ww2\spe_structures\civilian\dominants\spe_chateau_01.p3d",
        "ww2\spe_structures\civilian\house\spe_bunkhouse.p3d",
        "ww2\spe_structures\civilian\house\spe_house_big_01.p3d",
        "ww2\spe_structures\civilian\house\spe_house_big_03.p3d",
        "ww2\spe_structures\civilian\house\spe_manor_house.p3d",
        "ww2_swu\objects_m\structures\if_buildingsfrance_m\swu_ww2_city_house_2e_lone_france.p3d"
    ];

    ALIVE_civilianPopulationBuildingTypes = ALIVE_civilianPopulationBuildingTypes + [
        "ww2\spe_structures2\civilian\house\spe_townhouse_01.p3d",
        "ww2\spe_structures2\civilian\house\spe_townhouse_02.p3d",
        "ww2\spe_structures2\civilian\house\spe_townhouse_03.p3d",
        "ww2\spe_structures2\commercial\shop\spe_shop_05.p3d",
        "ww2\spe_structures2\cultural\chapel\spe_chapel_01.p3d",
        "ww2\spe_structures2\industrial\mine\spe_mine_office.p3d",
        "ww2\spe_structures\civilian\church\spe_church_front.p3d",
        "ww2\spe_structures\civilian\house\spe_bunkhouse.p3d",
        "ww2\spe_structures\civilian\house\spe_corner_house_01.p3d",
        "ww2\spe_structures\civilian\house\spe_corner_house_01b.p3d",
        "ww2\spe_structures\civilian\house\spe_corner_house_01c.p3d",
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
        "ww2\spe_structures\civilian\house\spe_manor_house.p3d",
        "ww2\spe_structures\commercial\office\spe_office_small_02.p3d",
        "ww2\spe_structures\commercial\shops\spe_shop_01.p3d",
        "ww2\spe_structures\commercial\shops\spe_shop_02.p3d",
        "ww2\spe_structures\commercial\shops\spe_shop_03.p3d",
        "ww2\spe_structures\commercial\shops\spe_shop_04.p3d",
        "ww2\spe_structures\industrial\agriculture\spe_barn_01.p3d",
        "ww2\spe_structures\industrial\agriculture\spe_barn_thatch_01.p3d",
        "ww2\spe_structures\industrial\agriculture\spe_farmhouse_01.p3d",
        "ww2_swu\objects_m\structures\if_buildingsfrance_m\swu_ww2_city_house_2e_lone_3_france.p3d",
        "ww2_swu\objects_m\structures\if_buildingsfrance_m\swu_ww2_city_house_2e_lone_france.p3d",
        "ww2_swu\objects_m\structures\if_buildingsfrance_m\swu_ww2_corner_house_2e_3_france.p3d",
        "ww2_swu\objects_m\structures\if_buildingsfrance_m\swu_ww2_corner_house_2e_4_france.p3d"
    ];

    ALIVE_civilianMarineBuildingTypes = ALIVE_civilianMarineBuildingTypes + [
        "a3\structures_f_exp\naval\piers\pierwooden_02_16m_f.p3d"
    ];

};
