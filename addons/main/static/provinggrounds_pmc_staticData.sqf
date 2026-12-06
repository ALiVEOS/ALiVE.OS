// ALiVE 3 index v3.1, made 2026-12-06 by the ALiVE web indexer, building positions measured
private["_worldName"];

_worldName = tolower(worldName);

["SETTING UP MAP: provinggrounds_pmc (ALiVE 3 index v3.1, 2026-12-06)"] call ALiVE_fnc_dump;

ALiVE_indexVersion = ["3.1", "2026-12-06", "web", true];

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

 if (tolower(_worldName) == "provinggrounds_pmc") then {
    ALIVE_Indexing_Blacklist = ALIVE_Indexing_Blacklist + [
        "ca\roads_pmc\sidewalks\sw_c_turn_pmc.p3d"
    ];

    ALIVE_militaryBuildingTypes = ALIVE_militaryBuildingTypes + [
        "ca\structures_pmc\ind\hopper_old_pmc.p3d"
    ];

    ALIVE_civilianSettlementBuildingTypes = ALIVE_civilianSettlementBuildingTypes + [
        "ca\structures_pmc\buildings\generalstore\generalstore_01a_pmc.p3d",
        "ca\structures_pmc\misc\shed\shed_w02_pmc.p3d",
        "ca\structures_pmc\misc\shed\shed_w03_pmc.p3d"
    ];

    ALIVE_civilianPopulationBuildingTypes = ALIVE_civilianPopulationBuildingTypes + [
        "ca\structures_pmc\buildings\generalstore\generalstore_01a_pmc.p3d"
    ];

    ALIVE_civilianFuelBuildingTypes = ALIVE_civilianFuelBuildingTypes + [
        "ca\structures_pmc\ind\fuelstation\fuelstation_build_pmc.p3d",
        "ca\structures_pmc\ind\fuelstation\fuelstation_feed_pmc.p3d",
        "ca\structures_pmc\ind\fuelstation\fuelstation_shed_pmc.p3d"
    ];

};
