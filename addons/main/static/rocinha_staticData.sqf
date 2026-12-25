// ALiVE 3 index v3.1, made 2026-12-25 by the ALiVE web indexer, building positions measured
private["_worldName"];

_worldName = tolower(worldName);

["SETTING UP MAP: rocinha (ALiVE 3 index v3.1, 2026-12-25)"] call ALiVE_fnc_dump;

ALiVE_indexVersion = ["3.1", "2026-12-25", "web", true];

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

 if (tolower(_worldName) == "rocinha") then {
    ALIVE_Indexing_Blacklist = ALIVE_Indexing_Blacklist + [
        "favela_props\models\lombada.p3d",
        "favela_props\models\orelhao.p3d"
    ];

    ALIVE_militaryBuildingTypes = ALIVE_militaryBuildingTypes + [
        "jbad_structures\mil\jbad_mil_barracks.p3d",
        "jbad_structures\mil\jbad_mil_guardhouse.p3d",
        "mm_buildings2\police_station\policestation.p3d"
    ];

    ALIVE_militaryParkingBuildingTypes = ALIVE_militaryParkingBuildingTypes + [
        "jbad_structures\mil\jbad_mil_barracks.p3d",
        "mm_buildings2\police_station\policestation.p3d"
    ];

    ALIVE_militarySupplyBuildingTypes = ALIVE_militarySupplyBuildingTypes + [
        "jbad_structures\mil\jbad_mil_barracks.p3d",
        "mm_buildings2\police_station\policestation.p3d"
    ];

    ALIVE_militaryHQBuildingTypes = ALIVE_militaryHQBuildingTypes + [
        "jbad_structures\mil\jbad_mil_barracks.p3d",
        "mm_buildings2\police_station\policestation.p3d"
    ];

    ALIVE_civilianSettlementBuildingTypes = ALIVE_civilianSettlementBuildingTypes + [
        "a3\structures_f_exp\commercial\multistorybuilding_01\multistorybuilding_01_f.p3d",
        "a3\structures_f_exp\commercial\multistorybuilding_03\multistorybuilding_03_f.p3d",
        "a3\structures_f_exp\commercial\multistorybuilding_04\multistorybuilding_04_f.p3d",
        "a3\structures_f_exp\commercial\shop_city_01\shop_city_01_f.p3d",
        "a3\structures_f_exp\commercial\shop_city_05\shop_city_05_f.p3d",
        "jbad_structures\afghan_houses\jbad_house2_basehide.p3d",
        "jbad_structures\afghan_houses\jbad_house3.p3d",
        "jbad_structures\afghan_houses\jbad_house5.p3d",
        "jbad_structures\afghan_houses\jbad_house6.p3d",
        "jbad_structures\afghan_houses\jbad_house7.p3d",
        "jbad_structures\afghan_houses\jbad_house8.p3d",
        "jbad_structures\afghan_houses_c\jbad_house_c_10.p3d",
        "jbad_structures\afghan_houses_c\jbad_house_c_1_v2.p3d",
        "jbad_structures\afghan_houses_c\jbad_house_c_2.p3d",
        "jbad_structures\afghan_houses_c\jbad_house_c_3.p3d",
        "jbad_structures\afghan_houses_c\jbad_house_c_9.p3d",
        "jbad_structures\generalstore\jbad_a_generalstore_01.p3d",
        "jbad_structures\generalstore\jbad_a_generalstore_01a.p3d"
    ];

    ALIVE_civilianHQBuildingTypes = ALIVE_civilianHQBuildingTypes + [
        "jbad_structures\generalstore\jbad_a_generalstore_01a.p3d"
    ];

    ALIVE_civilianPopulationBuildingTypes = ALIVE_civilianPopulationBuildingTypes + [
        "a3\structures_f_exp\commercial\multistorybuilding_01\multistorybuilding_01_f.p3d",
        "a3\structures_f_exp\commercial\multistorybuilding_04\multistorybuilding_04_f.p3d",
        "a3\structures_f_exp\commercial\shop_city_01\shop_city_01_f.p3d",
        "jbad_structures\afghan_houses\jbad_house2_basehide.p3d",
        "jbad_structures\afghan_houses\jbad_house3.p3d",
        "jbad_structures\afghan_houses\jbad_house5.p3d",
        "jbad_structures\afghan_houses\jbad_house6.p3d",
        "jbad_structures\afghan_houses\jbad_house7.p3d",
        "jbad_structures\afghan_houses\jbad_house8.p3d",
        "jbad_structures\afghan_houses_c\jbad_house_c_10.p3d",
        "jbad_structures\afghan_houses_c\jbad_house_c_1_v2.p3d",
        "jbad_structures\afghan_houses_c\jbad_house_c_2.p3d",
        "jbad_structures\afghan_houses_c\jbad_house_c_3.p3d",
        "jbad_structures\afghan_houses_c\jbad_house_c_9.p3d",
        "jbad_structures\generalstore\jbad_a_generalstore_01.p3d",
        "jbad_structures\generalstore\jbad_a_generalstore_01a.p3d"
    ];

};
