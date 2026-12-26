// ALiVE 3 index v3.1, made 2026-11-03 by the ALiVE web indexer, building positions measured
private["_worldName"];

_worldName = tolower(worldName);

["SETTING UP MAP: rtbf_november_seven (ALiVE 3 index v3.1, 2026-11-03)"] call ALiVE_fnc_dump;

ALiVE_indexVersion = ["3.1", "2026-11-03", "web", true];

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

ALiVE_mapCompositionType = "Jungle";

 if (tolower(_worldName) == "rtbf_november_seven") then {
    ALIVE_Indexing_Blacklist = ALIVE_Indexing_Blacklist + [
        "vn\objects_f_vietnam\usarmy\furniture\vn_prop_sandbag_02.p3d",
        "vn\structures_f_vietnam_02\usarmy\fort\vn_b_trench_05_01.p3d",
        "vn\structures_f_vietnam_02\usarmy\fort\vn_b_trench_05_03.p3d",
        "vn\structures_f_vietnam_02\usarmy\fort\vn_b_trench_20_01.p3d",
        "vn\structures_f_vietnam_02\usarmy\fort\vn_b_trench_45_01.p3d",
        "vn\structures_f_vietnam_02\usarmy\fort\vn_b_trench_90_01.p3d",
        "vn\structures_f_vietnam_02\usarmy\fort\vn_b_trench_cross_01.p3d",
        "vn\structures_f_vietnam_02\usarmy\fort\vn_b_trench_tee_01.p3d"
    ];

    ALIVE_militaryBuildingTypes = ALIVE_militaryBuildingTypes + [
        "vn\structures_f_vietnam_02\usarmy\building\vn_barracks_01.p3d",
        "vn\structures_f_vietnam_02\usarmy\building\vn_barracks_03.p3d",
        "vn\structures_f_vietnam_02\usarmy\building\vn_barracks_03_01.p3d",
        "vn\structures_f_vietnam_02\usarmy\building\vn_barracks_03_02.p3d",
        "vn\structures_f_vietnam_02\usarmy\building\vn_barracks_03_03.p3d",
        "vn\structures_f_vietnam_02\usarmy\building\vn_barracks_03_04.p3d",
        "vn\structures_f_vietnam_02\usarmy\building\vn_barracks_04_01.p3d",
        "vn\structures_f_vietnam_02\usarmy\building\vn_barracks_04_02.p3d",
        "vn\structures_f_vietnam_02\usarmy\building\vn_guardhouse_01.p3d",
        "vn\structures_f_vietnam_02\usarmy\building\vn_latrine_01.p3d",
        "vn\structures_f_vietnam_02\usarmy\building\vn_shower_01.p3d",
        "vn\structures_f_vietnam_02\usarmy\building\vn_tent_02_03.p3d",
        "vn\structures_f_vietnam_02\usarmy\building\vn_tent_02_04.p3d",
        "vn\structures_f_vietnam_02\usarmy\building\vn_tent_mash_01_04.p3d",
        "vn\structures_f_vietnam_02\usarmy\fort\vn_b_gunpit_01.p3d",
        "vn\structures_f_vietnam_02\usarmy\fort\vn_b_tower_01.p3d",
        "vn\structures_f_vietnam_02\usarmy\fort\vn_b_trench_bunker_01_01.p3d",
        "vn\structures_f_vietnam_02\usarmy\fort\vn_b_trench_bunker_03_02.p3d",
        "vn\structures_f_vietnam_02\usarmy\fort\vn_b_trench_bunker_03_04.p3d",
        "vn\structures_f_vietnam_02\usarmy\fort\vn_b_trench_firing_03.p3d",
        "vn\structures_f_vietnam_02\usarmy\fort\vn_b_trench_firing_05.p3d",
        "vn\vn_buildings\vn_army_hut3_long_int.p3d",
        "vn\vn_buildings\vn_army_hut_int.p3d",
        "vn\vn_buildings\vn_army_hut_storrage.p3d",
        "vn\vn_structures_f_enoch\military\barracks\vn_guardtower_01_f.p3d"
    ];

    ALIVE_militaryParkingBuildingTypes = ALIVE_militaryParkingBuildingTypes + [
        "vn\structures_f_vietnam_02\usarmy\building\vn_barracks_03_03.p3d"
    ];

    ALIVE_militarySupplyBuildingTypes = ALIVE_militarySupplyBuildingTypes + [
        "vn\structures_f_vietnam_02\usarmy\building\vn_barracks_03_03.p3d",
        "vn\structures_f_vietnam_02\usarmy\building\vn_barracks_03_04.p3d",
        "vn\structures_f_vietnam_02\usarmy\building\vn_barracks_04_01.p3d",
        "vn\structures_f_vietnam_02\usarmy\building\vn_barracks_04_02.p3d",
        "vn\structures_f_vietnam_02\usarmy\building\vn_tent_02_03.p3d",
        "vn\structures_f_vietnam_02\usarmy\building\vn_tent_02_04.p3d",
        "vn\structures_f_vietnam_02\usarmy\building\vn_tent_mash_01_04.p3d",
        "vn\structures_f_vietnam_02\usarmy\fort\vn_b_trench_bunker_01_01.p3d",
        "vn\structures_f_vietnam_02\usarmy\fort\vn_b_trench_bunker_03_04.p3d",
        "vn\vn_buildings\vn_army_hut3_long_int.p3d"
    ];

    ALIVE_militaryHQBuildingTypes = ALIVE_militaryHQBuildingTypes + [
        "vn\structures_f_vietnam_02\usarmy\building\vn_barracks_03_02.p3d",
        "vn\structures_f_vietnam_02\usarmy\building\vn_barracks_03_03.p3d",
        "vn\structures_f_vietnam_02\usarmy\building\vn_barracks_03_04.p3d",
        "vn\structures_f_vietnam_02\usarmy\building\vn_barracks_04_01.p3d",
        "vn\structures_f_vietnam_02\usarmy\building\vn_barracks_04_02.p3d",
        "vn\structures_f_vietnam_02\usarmy\fort\vn_b_trench_bunker_03_02.p3d",
        "vn\structures_f_vietnam_02\usarmy\fort\vn_b_trench_bunker_03_04.p3d"
    ];

    ALIVE_militaryFieldworkBuildingTypes = ALIVE_militaryFieldworkBuildingTypes + [
        "vn\structures_f_vietnam_02\usarmy\fort\vn_b_gunpit_01.p3d",
        "vn\structures_f_vietnam_02\usarmy\fort\vn_b_tower_01.p3d",
        "vn\structures_f_vietnam_02\usarmy\fort\vn_b_trench_05_01.p3d",
        "vn\structures_f_vietnam_02\usarmy\fort\vn_b_trench_05_03.p3d",
        "vn\structures_f_vietnam_02\usarmy\fort\vn_b_trench_20_01.p3d",
        "vn\structures_f_vietnam_02\usarmy\fort\vn_b_trench_45_01.p3d",
        "vn\structures_f_vietnam_02\usarmy\fort\vn_b_trench_90_01.p3d",
        "vn\structures_f_vietnam_02\usarmy\fort\vn_b_trench_bunker_01_01.p3d",
        "vn\structures_f_vietnam_02\usarmy\fort\vn_b_trench_bunker_03_02.p3d",
        "vn\structures_f_vietnam_02\usarmy\fort\vn_b_trench_bunker_03_04.p3d",
        "vn\structures_f_vietnam_02\usarmy\fort\vn_b_trench_cross_01.p3d",
        "vn\structures_f_vietnam_02\usarmy\fort\vn_b_trench_firing_03.p3d",
        "vn\structures_f_vietnam_02\usarmy\fort\vn_b_trench_firing_05.p3d",
        "vn\structures_f_vietnam_02\usarmy\fort\vn_b_trench_tee_01.p3d",
        "vn\vn_structures_f_enoch\military\barracks\vn_guardtower_01_f.p3d"
    ];

    ALiVE_HeliBuildingTypes = ALiVE_HeliBuildingTypes + [
        "vn\structures_f_vietnam_02\usarmy\fort\vn_b_helipad_01.p3d"
    ];

    ALIVE_militaryHeliBuildingTypes = ALIVE_militaryHeliBuildingTypes + [
        "vn\structures_f_vietnam_02\usarmy\fort\vn_b_helipad_01.p3d"
    ];

    ALIVE_civilianSettlementBuildingTypes = ALIVE_civilianSettlementBuildingTypes + [
        "vn\vn_structures_f_exp_02\civilian\school_01\vn_school_01_f.p3d"
    ];

    ALIVE_civilianPopulationBuildingTypes = ALIVE_civilianPopulationBuildingTypes + [
        "vn\vn_structures_f_exp_02\civilian\school_01\vn_school_01_f.p3d"
    ];

    ALIVE_civilianCommsBuildingTypes = ALIVE_civilianCommsBuildingTypes + [
        "vn\vn_structures_f\ind\transmitter_tower\vn_ttowersmall_2_f.p3d"
    ];

};
