// ALiVE 3 index v3.1, made 2026-12-06 by the ALiVE web indexer, building positions measured
private["_worldName"];

_worldName = tolower(worldName);

["SETTING UP MAP: ivachev (ALiVE 3 index v3.1, 2026-12-06)"] call ALiVE_fnc_dump;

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

ALiVE_mapCompositionType = "Woodland";

 if (tolower(_worldName) == "ivachev") then {
    ALIVE_Indexing_Blacklist = ALIVE_Indexing_Blacklist + [
        "ww2\objects_m\structures\if_buildings_m\ww2_sarai_big.p3d",
        "ww2\objects_m\structures\if_buildingsrw_m\ww2_shed_w01.p3d",
        "ww2\objects_m\structures\if_buildingsrw_m\ww2_wicker_fence_short.p3d",
        "ww2\objects_m\structures\if_buildingsrw_m\ww2_zed_civil.p3d",
        "ww2\objects_m\structures\if_buildingsrw_m\ww2_zed_civil_down.p3d"
    ];

    ALIVE_militaryBuildingTypes = ALIVE_militaryBuildingTypes + [
        "ww2\objects_m\structures\if_buildingsrw_m\ww2_posed.p3d"
    ];

    ALIVE_militarySupplyBuildingTypes = ALIVE_militarySupplyBuildingTypes + [
        "ww2\objects_m\structures\if_buildingsrw_m\ww2_posed.p3d"
    ];

    ALIVE_civilianSettlementBuildingTypes = ALIVE_civilianSettlementBuildingTypes + [
        "a3\props_f_enoch\civilian\forest\deerstand_02_f.p3d",
        "a3\structures_f_enoch\industrial\farms\barn_02_f.p3d",
        "ca\buildings\bouda1.p3d",
        "ca\buildings\bouda3.p3d",
        "ca\buildings\dulni_bs.p3d",
        "ww2\objects_m\structures\if_buildings_m\ww2_banya.p3d",
        "ww2\objects_m\structures\if_buildings_m\ww2_banya_destroyed.p3d",
        "ww2\objects_m\structures\if_buildings_m\ww2_chik_house.p3d",
        "ww2\objects_m\structures\if_buildings_m\ww2_chik_house2.p3d",
        "ww2\objects_m\structures\if_buildings_m\ww2_dom_pl_big.p3d",
        "ww2\objects_m\structures\if_buildings_m\ww2_dom_pl_big2.p3d",
        "ww2\objects_m\structures\if_buildings_m\ww2_dom_pl_big_damage.p3d",
        "ww2\objects_m\structures\if_buildings_m\ww2_dom_pl_sml.p3d",
        "ww2\objects_m\structures\if_buildings_m\ww2_dom_pol.p3d",
        "ww2\objects_m\structures\if_buildings_m\ww2_kladovka_1.p3d",
        "ww2\objects_m\structures\if_buildings_m\ww2_sarai_mid.p3d",
        "ww2\objects_m\structures\if_buildings_m\ww2_well.p3d",
        "ww2\objects_m\structures\if_buildingsrw_m\ww2_shed_m01.p3d",
        "ww2\objects_m\structures\if_buildingsrw_m\ww2_shed_w02.p3d",
        "ww2\objects_m\structures\if_buildingsrw_m\ww2_shed_w03.p3d"
    ];

    ALIVE_civilianHQBuildingTypes = ALIVE_civilianHQBuildingTypes + [
        "ww2\objects_m\structures\if_buildings_m\ww2_dom_pol.p3d"
    ];

    ALIVE_civilianPopulationBuildingTypes = ALIVE_civilianPopulationBuildingTypes + [
        "ww2\objects_m\structures\if_buildings_m\ww2_chik_house2.p3d",
        "ww2\objects_m\structures\if_buildings_m\ww2_dom_pl_big_damage.p3d",
        "ww2\objects_m\structures\if_buildings_m\ww2_dom_pl_sml.p3d",
        "ww2\objects_m\structures\if_buildings_m\ww2_dom_pol.p3d",
        "ww2\objects_m\structures\if_buildings_m\ww2_sarai_mid.p3d",
        "ww2\objects_m\structures\if_buildingsrw_m\ww2_shed_m01.p3d"
    ];

    ALIVE_civilianConstructionBuildingTypes = ALIVE_civilianConstructionBuildingTypes + [
        "ca\structures\ind_sawmill\ind_sawmillpen.p3d"
    ];

};
