// ALiVE 3 index v3.1, made 2026-12-15 by the ALiVE web indexer, building positions measured
private["_worldName"];

_worldName = tolower(worldName);

["SETTING UP MAP: penha (ALiVE 3 index v3.1, 2026-12-15)"] call ALiVE_fnc_dump;

ALiVE_indexVersion = ["3.1", "2026-12-15", "web", true];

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

 if (tolower(_worldName) == "penha") then {
    ALIVE_Indexing_Blacklist = ALIVE_Indexing_Blacklist + [
        "favela_props\models\cpx\cpx_girder_01.p3d",
        "favela_props\models\cpx\cpx_girder_02.p3d"
    ];

    ALIVE_militaryBuildingTypes = ALIVE_militaryBuildingTypes + [
        "a3\structures_f\mil\bagbunker\bagbunker_small_f.p3d",
        "a3\structures_f\mil\barracks\i_barracks_v1_f.p3d",
        "a3\structures_f\research\research_hq_f.p3d"
    ];

    ALIVE_militaryParkingBuildingTypes = ALIVE_militaryParkingBuildingTypes + [
        "a3\structures_f\mil\barracks\i_barracks_v1_f.p3d",
        "a3\structures_f\research\research_hq_f.p3d"
    ];

    ALIVE_militarySupplyBuildingTypes = ALIVE_militarySupplyBuildingTypes + [
        "a3\structures_f\mil\barracks\i_barracks_v1_f.p3d",
        "a3\structures_f\research\research_hq_f.p3d"
    ];

    ALIVE_militaryHQBuildingTypes = ALIVE_militaryHQBuildingTypes + [
        "a3\structures_f\mil\barracks\i_barracks_v1_f.p3d",
        "a3\structures_f\research\research_hq_f.p3d"
    ];

    ALiVE_HeliBuildingTypes = ALiVE_HeliBuildingTypes + [
        "a3\structures_f\mil\helipads\helipadcivil_f.p3d",
        "a3\structures_f\mil\helipads\helipadrescue_f.p3d"
    ];

    ALIVE_militaryHeliBuildingTypes = ALIVE_militaryHeliBuildingTypes + [
        "a3\structures_f\mil\helipads\helipadcivil_f.p3d",
        "a3\structures_f\mil\helipads\helipadrescue_f.p3d"
    ];

    ALIVE_civilianSettlementBuildingTypes = ALIVE_civilianSettlementBuildingTypes + [
        "a3\structures_f\dominants\church\church_01_v1_f.p3d",
        "favela_props\models\barraco_01.p3d",
        "favela_props\models\barraco_02.p3d",
        "favela_props\models\barraco_03.p3d",
        "favela_props\models\barraco_04.p3d",
        "favela_props\models\barraco_05.p3d",
        "favela_props\models\barraco_06.p3d",
        "favela_props\models\barraco_11.p3d",
        "favela_props\models\barraco_12.p3d",
        "favela_props\models\barraco_13.p3d",
        "favela_props\models\barraco_14.p3d",
        "favela_props\models\barraco_15.p3d",
        "favela_props\models\barraco_17.p3d",
        "favela_props\models\barraco_19.p3d",
        "favela_props\models\barraco_20.p3d",
        "favela_props\models\barraco_21.p3d",
        "favela_props\models\barraco_22.p3d",
        "favela_props\models\barraco_3.p3d",
        "favela_props\models\barraco_4.p3d",
        "favela_props\models\barraco_5.p3d",
        "favela_props\models\barraco_6.p3d",
        "favela_props\models\cpx\cpx_casa_01.p3d",
        "favela_props\models\cpx\cpx_casa_06.p3d",
        "favela_props\models\cpx\cpx_casa_08.p3d",
        "favela_props\models\cpx\cpx_casa_14.p3d",
        "favela_props\models\cpx\cpx_casa_15.p3d",
        "favela_props\models\cpx\cpx_casa_17.p3d",
        "favela_props\models\cpx\cpx_casa_20.p3d",
        "favela_props\models\cpx\cpx_casa_21.p3d",
        "favela_props\models\cpx\cpx_casa_24.p3d",
        "favela_props\models\cpx\cpx_casa_26.p3d",
        "favela_props\models\cpx\cpx_casa_29.p3d",
        "favela_props\models\cpx\cpx_casa_39.p3d",
        "favela_props\models\cpx\cpx_casa_41.p3d",
        "favela_props\models\gn_barraco01.p3d",
        "favela_props\models\gn_barraco02.p3d",
        "favela_props\models\prediocda.p3d",
        "favela_props\models\upp.p3d"
    ];

    ALIVE_civilianHQBuildingTypes = ALIVE_civilianHQBuildingTypes + [
        "favela_props\models\upp.p3d"
    ];

    ALIVE_civilianPopulationBuildingTypes = ALIVE_civilianPopulationBuildingTypes + [
        "a3\structures_f\dominants\church\church_01_v1_f.p3d"
    ];

};
