// ALiVE 3 index v3.1, made 2026-12-26 by the ALiVE web indexer, building positions measured
private["_worldName"];

_worldName = tolower(worldName);

["SETTING UP MAP: 3as_tatooine (ALiVE 3 index v3.1, 2026-12-26)"] call ALiVE_fnc_dump;

ALiVE_indexVersion = ["3.1", "2026-12-26", "web", true];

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
[ALIVE_mapBounds, worldName, 15360] call ALIVE_fnc_hashSet;

 if (tolower(_worldName) == "3as_tatooine") then {
    ALIVE_Indexing_Blacklist = ALIVE_Indexing_Blacklist + [
        "3as\3as_environment\cliffs_tatooine\cliff1.p3d",
        "3as\3as_environment\cliffs_tatooine\cliff10.p3d",
        "3as\3as_environment\cliffs_tatooine\cliff11.p3d",
        "3as\3as_environment\cliffs_tatooine\cliff2.p3d",
        "3as\3as_environment\cliffs_tatooine\cliff3.p3d",
        "3as\3as_environment\cliffs_tatooine\cliff4.p3d",
        "3as\3as_environment\cliffs_tatooine\cliff5.p3d",
        "3as\3as_environment\cliffs_tatooine\cliff6.p3d",
        "3as\3as_environment\cliffs_tatooine\cliff7.p3d",
        "3as\3as_environment\cliffs_tatooine\cliff8.p3d",
        "3as\3as_environment\cliffs_tatooine\cliff9.p3d",
        "3as\3as_imperial\model\3as_imperial_tower_des.p3d",
        "3as\3as_platforms\platforms\baseplate_50x50.p3d",
        "3as\3as_props\crates\models\barrel_small.p3d",
        "3as\3as_props\crates\models\big_box_3.p3d",
        "3as\3as_props\crates\models\crate3-1.p3d",
        "3as\3as_props\crates\models\crate5-3.p3d",
        "3as\3as_props\crates\models\large_crate.p3d",
        "3as\3as_props\crates\models\large_crate_stack1.p3d",
        "3as\3as_props\crates\models\large_crate_stack2.p3d",
        "3as\3as_props\crates\models\large_crate_stack3.p3d",
        "3as\3as_props\crates\models\small_box_1.p3d",
        "3as\3as_props\crates\models\small_box_3.p3d",
        "3as\3as_props\crates\models\small_box_4.p3d",
        "3as\3as_props\crates\models\small_box_7.p3d",
        "3as\3as_props\crates\models\small_crate.p3d",
        "3as\3as_props\crates\models\small_crate_stack1.p3d",
        "3as\3as_props\crates\models\small_crate_stack2.p3d",
        "3as\3as_props\debris\models\debris2.p3d",
        "3as\3as_props\debris\models\debris3.p3d",
        "3as\3as_props\debris\models\debris4.p3d",
        "3as\3as_props\debris\models\debris5.p3d",
        "3as\3as_props\debris\models\debris6.p3d",
        "3as\3as_props\debris\models\debris7.p3d",
        "3as\3as_props\debris\models\debris8.p3d",
        "3as\3as_props\debris\models\debris9.p3d",
        "3as\3as_structures\barricades\barricade.p3d",
        "3as\3as_structures\barricades\barricade2_c.p3d",
        "3as\3as_structures\barricades\hbarrier_large_2.p3d",
        "3as\3as_structures\city\walls\city_wall_desert.p3d",
        "3as\3as_structures\city\walls\city_wall_turn_90_desert.p3d",
        "3as\3as_structures\shieldgenerator\3as_shieldgenerator_ruin.p3d",
        "3as\3as_structures\trenches\trench_long.p3d",
        "3as\3as_structures\trenches\trench_short_single.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_cantina1.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_hut2.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_hut3.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_landingpad.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_market.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_moistureevaporator.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_podracingbridge.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_podracingstands.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_podracingtower.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_tower2.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_wall1.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_wallarch.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_wallpillar.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_wallpillarshort.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_wallshort.p3d",
        "3as\prop_tatooine\props\model\3as_tatooine_generator.p3d",
        "3as\prop_tatooine\shade\model\shade1blue.p3d",
        "3as\prop_tatooine\shade\model\shade1brown.p3d",
        "3as\prop_tatooine\shade\model\shade1red.p3d",
        "3as\prop_tatooine\shade\model\shade2blue.p3d",
        "3as\prop_tatooine\shade\model\shade2brown.p3d",
        "3as\prop_tatooine\shade\model\shade2red.p3d",
        "3as\prop_tatooine\shade\model\shade3blue.p3d",
        "3as\prop_tatooine\shade\model\shade4blue.p3d",
        "3as\prop_tatooine\shade\model\shade5blue.p3d",
        "3as\prop_tatooine\shade\model\shade5brown.p3d",
        "3as\prop_tatooine\shade\model\shade5red.p3d",
        "3as\prop_tatooine\shade\model\shade6blue.p3d",
        "3as\prop_tatooine\shade\model\shade6brown.p3d",
        "3as\prop_tatooine\shade\model\shade6yellow.p3d",
        "3as\prop_tatooine_jabbaspalace\jabbaspalace\model\3as_tatooine_90.p3d",
        "3as\prop_tatooine_jabbaspalace\jabbaspalace\model\3as_tatooine_arch.p3d",
        "3as\prop_tatooine_jabbaspalace\jabbaspalace\model\3as_tatooine_commonroom.p3d",
        "3as\prop_tatooine_jabbaspalace\jabbaspalace\model\3as_tatooine_end.p3d",
        "3as\prop_tatooine_jabbaspalace\jabbaspalace\model\3as_tatooine_generatorroom.p3d",
        "3as\prop_tatooine_jabbaspalace\jabbaspalace\model\3as_tatooine_hallway90.p3d",
        "3as\prop_tatooine_jabbaspalace\jabbaspalace\model\3as_tatooine_jabbapalace_door.p3d",
        "3as\prop_tatooine_jabbaspalace\jabbaspalace\model\3as_tatooine_jabbapalace_mainentrance.p3d",
        "3as\prop_tatooine_jabbaspalace\jabbaspalace\model\3as_tatooine_jabbaspalace.p3d",
        "3as\prop_tatooine_jabbaspalace\jabbaspalace\model\3as_tatooine_jabbaspalacetowerlarge.p3d",
        "3as\prop_tatooine_jabbaspalace\jabbaspalace\model\3as_tatooine_jabbaspalacetowermedium.p3d",
        "3as\prop_tatooine_jabbaspalace\jabbaspalace\model\3as_tatooine_jabbaspalacetowersmall.p3d",
        "3as\prop_tatooine_jabbaspalace\jabbaspalace\model\3as_tatooine_large2door.p3d",
        "3as\prop_tatooine_jabbaspalace\jabbaspalace\model\3as_tatooine_largearch.p3d",
        "3as\prop_tatooine_jabbaspalace\jabbaspalace\model\3as_tatooine_largeend.p3d",
        "3as\prop_tatooine_jabbaspalace\jabbaspalace\model\3as_tatooine_largehallway.p3d",
        "3as\prop_tatooine_jabbaspalace\jabbaspalace\model\3as_tatooine_roomlarge.p3d",
        "3as\prop_tatooine_jabbaspalace\jabbaspalace\model\3as_tatooine_roommedium.p3d",
        "3as\prop_tatooine_jabbaspalace\jabbaspalace\model\3as_tatooine_roomsmall.p3d",
        "3as\prop_tatooine_jabbaspalace\jabbaspalace\model\3as_tatooine_short.p3d",
        "3as\prop_tatooine_jabbaspalace\jabbaspalace\model\3as_tatooine_stairs.p3d",
        "3as\prop_tatooine_jabbaspalace\jabbaspalace\model\3as_tatooine_straight.p3d",
        "3as\prop_tatooine_jabbaspalace\jabbaspalace\model\3as_tatooine_t.p3d",
        "3as\prop_tatooine_jabbaspalace\jabbaspalace\model\3as_tatooine_workshop.p3d",
        "3as\prop_tatooine_jabbaspalace\jabbaspalace\model\3as_tatooine_x.p3d"
    ];

    ALIVE_militaryBuildingTypes = ALIVE_militaryBuildingTypes + [
        "3as\3as_imperial\model\3as_imperial_barrack.p3d",
        "3as\3as_imperial\model\3as_imperial_tower.p3d",
        "3as\3as_structures\shieldgenerator\3as_tent.p3d",
        "3as\3as_structures\trenches\trench_inverse_corner.p3d"
    ];

    ALIVE_militarySupplyBuildingTypes = ALIVE_militarySupplyBuildingTypes + [
        "3as\3as_imperial\model\3as_imperial_barrack.p3d",
        "3as\3as_structures\shieldgenerator\3as_tent.p3d"
    ];

    ALIVE_militaryHQBuildingTypes = ALIVE_militaryHQBuildingTypes + [
        "3as\3as_imperial\model\3as_imperial_barrack.p3d"
    ];

    ALIVE_airBuildingTypes = ALIVE_airBuildingTypes + [
        "3as\prop_tatooine\buildings\model\3as_tatooine_spaceport.p3d",
        "3as\prop_tatooine_jabbaspalace\jabbaspalace\model\3as_tatooine_jabbapalace_hangar.p3d"
    ];

    ALIVE_civilianAirBuildingTypes = ALIVE_civilianAirBuildingTypes + [
        "3as\prop_tatooine\buildings\model\3as_tatooine_spaceport.p3d",
        "3as\prop_tatooine_jabbaspalace\jabbaspalace\model\3as_tatooine_jabbapalace_hangar.p3d"
    ];

    ALIVE_civilianSettlementBuildingTypes = ALIVE_civilianSettlementBuildingTypes + [
        "3as\prop_tatooine\buildings\model\3as_tatooine_cantina2.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_house1.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_house10.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_house11.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_house12.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_house13.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_house14.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_house15.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_house16.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_house17.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_house18.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_house2.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_house3.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_house4.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_house5.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_house6.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_house7.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_house8.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_house9.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_hut1.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_lukeshome.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_spaceport.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_tower1.p3d",
        "3as\prop_tatooine_jabbaspalace\jabbaspalace\model\3as_tatooine_jabbapalace_hangar.p3d",
        "3as\prop_tatooine_jabbaspalace\jabbaspalace\model\3as_tatooine_jabbapalace_large1door.p3d",
        "3as\prop_tatooine_jabbaspalace\jabbaspalace\model\3as_tatooine_jabbapalace_throneroom.p3d"
    ];

    ALIVE_civilianHQBuildingTypes = ALIVE_civilianHQBuildingTypes + [
        "3as\prop_tatooine\buildings\model\3as_tatooine_cantina2.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_lukeshome.p3d",
        "3as\prop_tatooine_jabbaspalace\jabbaspalace\model\3as_tatooine_jabbapalace_hangar.p3d",
        "3as\prop_tatooine_jabbaspalace\jabbaspalace\model\3as_tatooine_jabbapalace_throneroom.p3d"
    ];

    ALIVE_civilianPopulationBuildingTypes = ALIVE_civilianPopulationBuildingTypes + [
        "3as\prop_tatooine\buildings\model\3as_tatooine_cantina2.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_house1.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_house10.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_house11.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_house12.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_house13.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_house14.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_house15.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_house16.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_house17.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_house18.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_house2.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_house3.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_house4.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_house5.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_house6.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_house8.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_house9.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_lukeshome.p3d",
        "3as\prop_tatooine_jabbaspalace\jabbaspalace\model\3as_tatooine_jabbapalace_large1door.p3d",
        "3as\prop_tatooine_jabbaspalace\jabbaspalace\model\3as_tatooine_jabbapalace_throneroom.p3d"
    ];

};
