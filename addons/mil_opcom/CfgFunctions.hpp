class cfgFunctions {
        class PREFIX {
                class COMPONENT {
                        class frontMapDelta {
                            file = "\x\alive\addons\mil_opcom\fnc_frontMapDelta.sqf";
                            ALIVE_RECOMPILE;
                        };
                        class frontMapSync {
                            file = "\x\alive\addons\mil_opcom\fnc_frontMapSync.sqf";
                            ALIVE_RECOMPILE;
                        };
                        class OPCOM {
                                description = "The main class";
                                file = "\x\alive\addons\mil_opcom\fnc_OPCOM.sqf";
                                ALIVE_RECOMPILE;
                        };
                        class OPCOMPlacementDefault {
                                description = "A placement area's readiness or reserve setting left at Default: the synced commander's value (#1155)";
                                file = "\x\alive\addons\mil_opcom\fnc_OPCOMPlacementDefault.sqf";
                                ALIVE_RECOMPILE;
                        };
                        class OPCOMInit {
                                description = "The module initialisation function";
                                file = "\x\alive\addons\mil_opcom\fnc_OPCOMInit.sqf";
                                ALIVE_RECOMPILE;
                        };
                        class OPCOMpositions {
                                description = "Selects OPCOM objective positions of given state";
                                file = "\x\alive\addons\mil_opcom\fnc_OPCOMpositions.sqf";
                                ALIVE_RECOMPILE;
                        };
                        class OPCOMLoadData {
                                description = "Loads OPCOM state from DB";
                                file = "\x\alive\addons\mil_opcom\fnc_OPCOMLoadData.sqf";
                                ALIVE_RECOMPILE;
                        };
                        class OPCOMSaveData {
                                description = "Saves OPCOM state from DB";
                                file = "\x\alive\addons\mil_opcom\fnc_OPCOMSaveData.sqf";
                                ALIVE_RECOMPILE;
                        };
                        class OPCOMjoinNearestGroup {
                                description = "Joins the given unit to the nearest group of given state (attacking/defending)";
                                file = "\x\alive\addons\mil_opcom\fnc_OPCOMjoinNearestGroup.sqf";
                                ALIVE_RECOMPILE;
                        };
                        class OPCOMJoinObjective {
                                description = "Joins the given unit to a group that is attacking/defending the selected objective!";
                                file = "\x\alive\addons\mil_opcom\fnc_OPCOMJoinObjective.sqf";
                                ALIVE_RECOMPILE;
                        };
                        class OPCOMToggleInstallations {
                                description = "Toggles Installation markers on / off";
                                file = "\x\alive\addons\mil_opcom\fnc_OPCOMToggleInstallations.sqf";
                                ALIVE_RECOMPILE;
                        };
                        class OPCOMHVT {
                                description = "The AI Commander's high value target";
                                file = "\x\alive\addons\mil_opcom\fnc_OPCOMHVT.sqf";
                                ALIVE_RECOMPILE;
                        };
                        class OPCOMAsymmetricState {
                                description = "Returns installation and profiled force counts for asymmetric OPCOM instances";
                                file = "\x\alive\addons\mil_opcom\fnc_OPCOMAsymmetricState.sqf";
                                ALIVE_RECOMPILE;
                        };
                        class OPCOMExportInstallations {
                                description = "Writes an Asymmetric commander's installations and roadblocks out as SQF that marks each one, for Eden or a mission";
                                file = "\x\alive\addons\mil_opcom\fnc_OPCOMExportInstallations.sqf";
                                ALIVE_RECOMPILE;
                        };
                        class updateSectorHostility {
                                description = "Updates the current sector of position with given value";
                                file = "\x\alive\addons\mil_opcom\fnc_updateSectorHostility.sqf";
                                ALIVE_RECOMPILE;
                        };
                        class INS_helpers {
                                description = "Loads the parent function for the Insurgency helper functions";
                                file = "\x\alive\addons\mil_opcom\fnc_INS_helpers.sqf";
                                ALIVE_RECOMPILE;
                        };
                        class INS_disableBuildingInstallations {
                                description = "Disables asymmetric installations registered on a building";
                                file = "\x\alive\addons\mil_opcom\fnc_INS_disableBuildingInstallations.sqf";
                                ALIVE_RECOMPILE;
                        };
                        class OPCOMDropIntel {
                                description = "Drops Intel by chance";
                                file = "\x\alive\addons\mil_opcom\fnc_OPCOMDropIntel.sqf";
                                ALIVE_RECOMPILE;
                        };
                        class OPCOMgetHighestPrioObjective {
                                description = "Drops Intel by chance";
                                file = "\x\alive\addons\mil_opcom\fnc_OPCOMgetHighestPrioObjective.sqf";
                                ALIVE_RECOMPILE;
                        };  
                        class OPCOMIncrementStartForceStrength {
                                description = "Increment StartForceStrength of targeted side of OPCOM_INSTANCES";
                                file = "\x\alive\addons\mil_opcom\fnc_OPCOMIncrementStartForceStrength.sqf";
                                ALIVE_RECOMPILE;
                        };
                        class OPCOMdecrementStartForceStrength {
                                description = "decrement StartForceStrength of targeted side of OPCOM_INSTANCES";
                                file = "\x\alive\addons\mil_opcom\fnc_OPCOMdecrementStartForceStrength.sqf";
                                ALIVE_RECOMPILE;
                        };
                        class OPCOMPlayerSightings {
                                description = "Players' Sightings: what players' groups know of the enemy reaches the AI commanders";
                                file = "\x\alive\addons\mil_opcom\fnc_OPCOMPlayerSightings.sqf";
                                ALIVE_RECOMPILE;
                        };
                        class OPCOMIntelMarkers {
                                description = "Intel Markers: what the commander knows of an objective, on its side's maps";
                                file = "\x\alive\addons\mil_opcom\fnc_OPCOMIntelMarkers.sqf";
                                ALIVE_RECOMPILE;
                        };
                        class OPCOMtrenches {
                                description = "Issue #22: trenches dug by the commander, along the front, or at a mission maker's markers";
                                file = "\x\alive\addons\mil_opcom\fnc_OPCOMtrenches.sqf";
                                ALIVE_RECOMPILE;
                        };
                        class fieldworksOrder {
                                description = "Issue #1264: the War Room lists, prices, digs and fills dug positions for a side";
                                file = "\x\alive\addons\mil_opcom\fnc_fieldworksOrder.sqf";
                                ALIVE_RECOMPILE;
                        };
                        class fieldworksRequest {
                                description = "Issue #1264: the players' and Zeus's dig and fill requests, checked on the server";
                                file = "\x\alive\addons\mil_opcom\fnc_fieldworksRequest.sqf";
                                ALIVE_RECOMPILE;
                        };
                        class fieldworksInit {
                                description = "Issue #1264: the ALiVE Fieldworks module";
                                file = "\x\alive\addons\mil_opcom\fnc_fieldworksInit.sqf";
                                ALIVE_RECOMPILE;
                        };
                        class fieldworksActions {
                                description = "Issue #1264: the players' Dig Trench Here and Fill In This Trench actions";
                                file = "\x\alive\addons\mil_opcom\fnc_fieldworksActions.sqf";
                                ALIVE_RECOMPILE;
                        };
                        class fieldworksZeus {
                                description = "Issue #1264: Zeus's Dig Trench and Fill In Trench modules";
                                file = "\x\alive\addons\mil_opcom\fnc_fieldworksZeus.sqf";
                                ALIVE_RECOMPILE;
                        };
                        class OPCOMsecurityPatrols {
                                description = "Issue #1087: reserve groups patrol between quiet rear objectives";
                                file = "\x\alive\addons\mil_opcom\fnc_OPCOMsecurityPatrols.sqf";
                                ALIVE_RECOMPILE;
                        };
                        class OPCOMcoverage {
                                description = "Issue #1092: the territory, presence and garrison watch Coverage patrols walk by";
                                file = "\x\alive\addons\mil_opcom\fnc_OPCOMcoverage.sqf";
                                ALIVE_RECOMPILE;
                        };
                        class OPCOMdroneSupport {
                                description = "Drone Support: groups attacking an objective send drones at hostiles there";
                                file = "\x\alive\addons\mil_opcom\fnc_OPCOMdroneSupport.sqf";
                                ALIVE_RECOMPILE;
                        };
                        class OPCOMstrikeDrone {
                                description = "Issue #1328: one-way strike drones, on the commander's own, with the artillery or with attacks";
                                file = "\x\alive\addons\mil_opcom\fnc_OPCOMstrikeDrone.sqf";
                                ALIVE_RECOMPILE;
                        };
                        class OPCOMfriendlyDisableInstallations {
                                description = "Issue #697: friendly AI disables enemy asymmetric installations via proximity presence and/or friendly OPCOM capture of the objective";
                                file = "\x\alive\addons\mil_opcom\fnc_OPCOMfriendlyDisableInstallations.sqf";
                                ALIVE_RECOMPILE;
                        };
                                              
                };
        };
};
