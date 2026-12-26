// ALiVE 3 index v3.1, made 2026-12-26 by the ALiVE web indexer, building positions measured
private["_worldName"];

_worldName = tolower(worldName);

["SETTING UP MAP: hpr_december (ALiVE 3 index v3.1, 2026-12-26)"] call ALiVE_fnc_dump;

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

ALiVE_mapCompositionType = "Bocage";
[ALIVE_mapBounds, worldName, 11008] call ALIVE_fnc_hashSet;

 if (tolower(_worldName) == "hpr_december") then {
    ALIVE_Indexing_Blacklist = ALIVE_Indexing_Blacklist + [
        "hpr_december_data\hpr_snowdrift5_fencelc.p3d",
        "hpr_december_data\hpr_snowdrift6_fencelc.p3d"
    ];

    ALIVE_militaryBuildingTypes = ALIVE_militaryBuildingTypes + [
        "ww2\spe_structures\civilian\church\spe_church_belltower_03.p3d",
        "ww2\spe_structures\civilian\dominants\spe_townhall.p3d",
        "ww2\spe_structures\civilian\house\spe_house_arch_02.p3d",
        "ww2\spe_structures\civilian\house\spe_manor_house.p3d",
        "ww2\spe_structures\ruins\spe_house_arch_02_ruins.p3d",
        "ww2\spe_structures\ruins\spe_townhall_ruins.p3d",
        "ww2\spe_structures\spe_a3_cultural\spe_a3_church_04_lightblue_damaged.p3d",
        "ww2\spe_structures\spe_a3_cultural\spe_a3_church_04_white_red_damaged.p3d"
    ];

    ALIVE_militaryParkingBuildingTypes = ALIVE_militaryParkingBuildingTypes + [
        "ww2\spe_structures\civilian\church\spe_church_belltower_03.p3d",
        "ww2\spe_structures\spe_a3_cultural\spe_a3_church_04_lightblue_damaged.p3d",
        "ww2\spe_structures\spe_a3_cultural\spe_a3_church_04_white_red_damaged.p3d"
    ];

    ALIVE_militaryHQBuildingTypes = ALIVE_militaryHQBuildingTypes + [
        "ww2\spe_structures\civilian\dominants\spe_townhall.p3d",
        "ww2\spe_structures\civilian\house\spe_house_arch_02.p3d",
        "ww2\spe_structures\civilian\house\spe_manor_house.p3d",
        "ww2\spe_structures\spe_a3_cultural\spe_a3_church_04_lightblue_damaged.p3d",
        "ww2\spe_structures\spe_a3_cultural\spe_a3_church_04_white_red_damaged.p3d"
    ];

    ALIVE_civilianSettlementBuildingTypes = ALIVE_civilianSettlementBuildingTypes + [
        "a3\structures_f_enoch\civilian\sheds\shed_10_f.p3d",
        "a3\structures_f_enoch\cultural\church_04\church_04_lightblue_damaged_f.p3d",
        "a3\structures_f_enoch\cultural\church_04\church_04_small_damaged_f.p3d",
        "a3\structures_f_enoch\cultural\church_04\church_04_small_red_f.p3d",
        "a3\structures_f_enoch\cultural\church_04\church_04_white_red_damaged_f.p3d",
        "a3\structures_f_enoch\cultural\church_05\church_05_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_02_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_big_01_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_big_01_half_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_big_02_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_big_02_half_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_big_03_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_big_03_half_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_small_01_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_small_01_half_f.p3d",
        "a3\structures_f_enoch\ruins\houseruin_small_02_f.p3d",
        "ww2\spe_structures2\civilian\house\spe_townhouse_01.p3d",
        "ww2\spe_structures2\civilian\house\spe_townhouse_02.p3d",
        "ww2\spe_structures2\civilian\house\spe_townhouse_03.p3d",
        "ww2\spe_structures2\cultural\abbaye\spe_abbaye_church.p3d",
        "ww2\spe_structures\civilian\church\spe_church_front.p3d",
        "ww2\spe_structures\civilian\church\spe_church_hallway.p3d",
        "ww2\spe_structures\civilian\church\spe_church_rear_01.p3d",
        "ww2\spe_structures\civilian\church\spe_church_rear_02.p3d",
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
        "ww2\spe_structures\civilian\house\spe_house_thatch_04.p3d",
        "ww2\spe_structures\civilian\house\spe_manor_house.p3d",
        "ww2\spe_structures\commercial\office\spe_office_small_01.p3d",
        "ww2\spe_structures\commercial\office\spe_office_small_02.p3d",
        "ww2\spe_structures\commercial\shops\spe_shop_01.p3d",
        "ww2\spe_structures\commercial\shops\spe_shop_02.p3d",
        "ww2\spe_structures\commercial\shops\spe_shop_03.p3d",
        "ww2\spe_structures\commercial\shops\spe_shop_04.p3d",
        "ww2\spe_structures\industrial\agriculture\spe_barn_01.p3d",
        "ww2\spe_structures\industrial\agriculture\spe_farmhouse_01.p3d",
        "ww2\spe_structures\ruins\spe_barn_01_ruins.p3d",
        "ww2\spe_structures\ruins\spe_corner_house_01c_ruins.p3d",
        "ww2\spe_structures\ruins\spe_corner_house_03_ruins.p3d",
        "ww2\spe_structures\ruins\spe_corner_house_05_ruins.p3d",
        "ww2\spe_structures\ruins\spe_house_arch_01_ruins.p3d",
        "ww2\spe_structures\ruins\spe_house_big_04_ruins.p3d",
        "ww2\spe_structures\ruins\spe_house_small_01_ruins.p3d",
        "ww2\spe_structures\ruins\spe_house_thatch_03_ruins.p3d",
        "ww2\spe_structures\ruins\spe_house_thatch_05_ruins.p3d",
        "ww2\spe_structures\ruins\spe_office_small_01_ruins.p3d",
        "ww2\spe_structures\ruins\spe_office_small_02_ruins.p3d",
        "ww2\spe_structures\ruins\spe_shop_01_ruins.p3d",
        "ww2\spe_structures\ruins\spe_shop_02_ruins.p3d",
        "ww2\spe_structures\ruins\spe_shop_03_ruins.p3d",
        "ww2\spe_structures\ruins\spe_shop_04_ruins.p3d",
        "ww2\spe_structures\spe_a3_agriculture\spe_a3_barn_01_brown.p3d",
        "ww2\spe_structures\spe_a3_agriculture\spe_a3_barn_01_grey.p3d",
        "ww2\spe_structures\spe_a3_camps\spe_a3_caravan_01_green.p3d",
        "ww2\spe_structures\spe_a3_cultural\spe_a3_church_04_lightblue_damaged.p3d",
        "ww2\spe_structures\spe_a3_cultural\spe_a3_church_04_white_damaged.p3d",
        "ww2\spe_structures\spe_a3_cultural\spe_a3_church_04_white_red_damaged.p3d"
    ];

    ALIVE_civilianHQBuildingTypes = ALIVE_civilianHQBuildingTypes + [
        "ww2\spe_structures\civilian\house\spe_bunkhouse.p3d",
        "ww2\spe_structures\civilian\house\spe_house_big_01.p3d",
        "ww2\spe_structures\civilian\house\spe_house_big_03.p3d",
        "ww2\spe_structures\civilian\house\spe_manor_house.p3d"
    ];

    ALIVE_civilianPopulationBuildingTypes = ALIVE_civilianPopulationBuildingTypes + [
        "a3\structures_f_enoch\cultural\church_05\church_05_f.p3d",
        "ww2\spe_structures2\civilian\house\spe_townhouse_01.p3d",
        "ww2\spe_structures2\civilian\house\spe_townhouse_02.p3d",
        "ww2\spe_structures2\civilian\house\spe_townhouse_03.p3d",
        "ww2\spe_structures2\cultural\abbaye\spe_abbaye_church.p3d",
        "ww2\spe_structures\civilian\church\spe_church_front.p3d",
        "ww2\spe_structures\civilian\church\spe_church_hallway.p3d",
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
        "ww2\spe_structures\civilian\house\spe_house_thatch_04.p3d",
        "ww2\spe_structures\civilian\house\spe_manor_house.p3d",
        "ww2\spe_structures\commercial\office\spe_office_small_01.p3d",
        "ww2\spe_structures\commercial\office\spe_office_small_02.p3d",
        "ww2\spe_structures\commercial\shops\spe_shop_01.p3d",
        "ww2\spe_structures\commercial\shops\spe_shop_02.p3d",
        "ww2\spe_structures\commercial\shops\spe_shop_03.p3d",
        "ww2\spe_structures\commercial\shops\spe_shop_04.p3d",
        "ww2\spe_structures\industrial\agriculture\spe_barn_01.p3d",
        "ww2\spe_structures\industrial\agriculture\spe_farmhouse_01.p3d",
        "ww2\spe_structures\spe_a3_agriculture\spe_a3_barn_01_brown.p3d",
        "ww2\spe_structures\spe_a3_cultural\spe_a3_church_04_lightblue_damaged.p3d",
        "ww2\spe_structures\spe_a3_cultural\spe_a3_church_04_white_damaged.p3d",
        "ww2\spe_structures\spe_a3_cultural\spe_a3_church_04_white_red_damaged.p3d"
    ];

};
