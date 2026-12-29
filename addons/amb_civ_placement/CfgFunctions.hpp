class cfgFunctions {
        class PREFIX {
                class COMPONENT {
                        class AMBCP {
                                description = "The main class";
                                file = "\x\alive\addons\amb_civ_placement\fnc_AMBCP.sqf";
                                ALIVE_RECOMPILE;
                        };
                        class AMBCPInit {
                                description = "The module initialisation function";
                                file = "\x\alive\addons\amb_civ_placement\fnc_AMBCPInit.sqf";
                                ALIVE_RECOMPILE;
                        };
                        class AMBCPFindHomes {
                                description = "Finds the civilian homes among a town's buildings";
                                file = "\x\alive\addons\amb_civ_placement\fnc_AMBCPFindHomes.sqf";
                                ALIVE_RECOMPILE;
                        };
                        class AMBCPSpawnAnimalGroups {
                                description = "Spawn the supplied ambient animal groups";
                                file = "\x\alive\addons\amb_civ_placement\fnc_AMBCPSpawnAnimalGroups.sqf";
                                ALIVE_RECOMPILE;
                        };
                        class AMBCPDespawnAnimalGroups {
                                description = "Despawn the supplied ambient animal groups";
                                file = "\x\alive\addons\amb_civ_placement\fnc_AMBCPDespawnAnimalGroups.sqf";
                                ALIVE_RECOMPILE;
                        };
                };
        };
};
