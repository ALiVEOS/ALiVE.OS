// Arma 3 Aegis: logistics lists for ALiVE (convoys, air transport, ambient vehicles, supply boxes).
// Aegis needs the Western Sahara Creator DLC; these lists name only classes that load with Western Sahara alone
// (Aegis's Expeditionary Forces and Reaction Forces parts are left out, as they only load with those DLC).
// Only the factions Aegis adds are listed; the stock factions Aegis changes keep their own lists.
// Attack helicopters are kept out of air transport.
// Built from the mod's own vehicles. A faction that isn't loaded is never looked up, so these lines are harmless without the mod.

// BLU_A_F (BAF)
[ALIVE_factionDefaultSupports, "BLU_A_F", ["B_A_Truck_01_ammo_F","B_A_Truck_01_fuel_F","B_A_Truck_01_medical_F","B_A_Truck_01_Repair_F","B_A_Truck_01_mover_F","B_A_Truck_01_box_F","B_A_Truck_01_transport_F","B_A_Truck_01_covered_F","B_A_Truck_01_flatbed_F","B_A_Truck_01_cargo_F","B_A_LSV_01_AT_F","B_A_LSV_01_light_F","B_A_MRAP_03_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "BLU_A_F", ["Box_NATO_Ammo_F","Box_NATO_Wps_F","Box_NATO_WpsLaunch_F","Box_NATO_WpsSpecial_F","Box_NATO_AmmoOrd_F","Box_NATO_Grenades_F","Box_NATO_Support_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "BLU_A_F", ["B_A_Truck_01_transport_F","B_A_Truck_01_covered_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultAirTransport, "BLU_A_F", ["B_A_Heli_light_03_unarmed_F","Aegis_B_A_Heli_Transport_02_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "BLU_A_F", ["ALIVE_B_supplyCrate_F","B_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// BLU_A_tna_F (BAF (Pacific))
[ALIVE_factionDefaultSupports, "BLU_A_tna_F", ["B_A_Truck_01_ammo_tna_F","B_A_Truck_01_fuel_tna_F","B_A_Truck_01_medical_tna_F","B_A_Truck_01_Repair_tna_F","B_A_Truck_01_mover_tna_F","B_A_Truck_01_box_tna_F","B_A_Truck_01_transport_tna_F","B_A_Truck_01_covered_tna_F","B_A_Truck_01_flatbed_tna_F","B_A_Truck_01_cargo_tna_F","B_A_LSV_01_AT_tna_F","B_A_LSV_01_light_tna_F","B_A_MRAP_03_tna_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "BLU_A_tna_F", ["Box_NATO_Ammo_F","Box_NATO_Wps_F","Box_NATO_WpsLaunch_F","Box_NATO_WpsSpecial_F","Box_NATO_AmmoOrd_F","Box_NATO_Grenades_F","Box_NATO_Support_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "BLU_A_tna_F", ["B_A_Truck_01_transport_tna_F","B_A_Truck_01_covered_tna_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultAirTransport, "BLU_A_tna_F", ["B_A_Heli_light_03_unarmed_tna_F","Aegis_B_A_Heli_Transport_02_tna_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "BLU_A_tna_F", ["ALIVE_B_supplyCrate_F","B_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// BLU_A_wdl_F (BAF (Woodland))
[ALIVE_factionDefaultSupports, "BLU_A_wdl_F", ["B_A_Truck_01_ammo_wdl_F","B_A_Truck_01_fuel_wdl_F","B_A_Truck_01_medical_wdl_F","B_A_Truck_01_Repair_wdl_F","B_A_Truck_01_mover_wdl_F","B_A_Truck_01_box_wdl_F","B_A_Truck_01_transport_wdl_F","B_A_Truck_01_covered_wdl_F","B_A_Truck_01_flatbed_wdl_F","B_A_Truck_01_cargo_wdl_F","B_A_LSV_01_AT_wdl_F","B_A_LSV_01_light_wdl_F","B_A_MRAP_03_wdl_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "BLU_A_wdl_F", ["Box_NATO_Ammo_F","Box_NATO_Wps_F","Box_NATO_WpsLaunch_F","Box_NATO_WpsSpecial_F","Box_NATO_AmmoOrd_F","Box_NATO_Grenades_F","Box_NATO_Support_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "BLU_A_wdl_F", ["B_A_Truck_01_transport_wdl_F","B_A_Truck_01_covered_wdl_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultAirTransport, "BLU_A_wdl_F", ["B_A_Heli_light_03_unarmed_wdl_F","Aegis_B_A_Heli_Transport_02_wdl_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "BLU_A_wdl_F", ["ALIVE_B_supplyCrate_F","B_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// BLU_CTRG_tna_F (CTRG (Pacific))
[ALIVE_factionDefaultSupports, "BLU_CTRG_tna_F", ["B_CTRG_LSV_01_light_F","B_CTRG_LSV_01_AT_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "BLU_CTRG_tna_F", ["Box_NATO_Ammo_F","Box_NATO_Wps_F","Box_NATO_WpsLaunch_F","Box_NATO_WpsSpecial_F","Box_NATO_AmmoOrd_F","Box_NATO_Grenades_F","Box_NATO_Support_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultAirTransport, "BLU_CTRG_tna_F", ["B_CTRG_Heli_Transport_01_tropic_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "BLU_CTRG_tna_F", ["ALIVE_B_supplyCrate_F","B_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// BLU_EAF_ard_F (LDF (Arid))
[ALIVE_factionDefaultSupports, "BLU_EAF_ard_F", ["Aegis_B_E_Truck_02_ammo_ard_F","Aegis_B_E_Truck_02_fuel_ard_F","Aegis_B_E_Truck_02_medical_ard_F","Aegis_B_E_Van_02_medevac_ard_F","Aegis_B_E_Truck_02_ard_F","Aegis_B_E_Truck_02_transport_ard_F","Aegis_B_E_Truck_02_box_ard_F","Aegis_B_E_Truck_02_MRL_ard_F","Aegis_B_E_Truck_02_cargo_ard_F","Aegis_B_E_Truck_02_flatbed_ard_F","Aegis_B_E_Van_02_transport_ard_F","Aegis_B_E_Van_02_Vehicle_ard_F","Aegis_B_E_Offroad_01_ard_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "BLU_EAF_ard_F", ["Box_NATO_Ammo_F","Box_NATO_Wps_F","Box_NATO_WpsLaunch_F","Box_NATO_WpsSpecial_F","Box_NATO_AmmoOrd_F","Box_NATO_Grenades_F","Box_NATO_Support_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "BLU_EAF_ard_F", ["Aegis_B_E_Truck_02_ard_F","Aegis_B_E_Truck_02_transport_ard_F","Aegis_B_E_Van_02_transport_ard_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultAirTransport, "BLU_EAF_ard_F", ["Aegis_B_E_Heli_Light_03_unarmed_ard_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "BLU_EAF_ard_F", ["ALIVE_B_supplyCrate_F","B_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// BLU_EAF_F (LDF)
[ALIVE_factionDefaultSupports, "BLU_EAF_F", ["Aegis_B_E_Truck_02_ammo_F","Aegis_B_E_Truck_02_fuel_F","Aegis_B_E_Truck_02_medical_F","Aegis_B_E_Van_02_medevac_F","Aegis_B_E_Truck_02_F","Aegis_B_E_Truck_02_transport_F","Aegis_B_E_Truck_02_box_F","Aegis_B_E_Truck_02_MRL_F","Aegis_B_E_Truck_02_cargo_lxWS","Aegis_B_E_Truck_02_flatbed_lxWS","Aegis_B_E_Van_02_MP_F","Aegis_B_E_Van_02_transport_F","Aegis_B_E_Van_02_Vehicle_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "BLU_EAF_F", ["Box_NATO_Ammo_F","Box_NATO_Wps_F","Box_NATO_WpsLaunch_F","Box_NATO_WpsSpecial_F","Box_NATO_AmmoOrd_F","Box_NATO_Grenades_F","Box_NATO_Support_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "BLU_EAF_F", ["Aegis_B_E_Truck_02_F","Aegis_B_E_Truck_02_transport_F","Aegis_B_E_Van_02_MP_F","Aegis_B_E_Van_02_transport_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultAirTransport, "BLU_EAF_F", ["Aegis_B_E_Heli_Light_03_unarmed_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "BLU_EAF_F", ["ALIVE_B_supplyCrate_F","B_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// IND_E_ard_F (LDF (Arid))
[ALIVE_factionDefaultSupports, "IND_E_ard_F", ["Aegis_I_E_Truck_02_ammo_ard_F","Aegis_I_E_Truck_02_fuel_ard_F","Aegis_I_E_Truck_02_medical_ard_F","Aegis_I_E_Van_02_medevac_ard_F","Aegis_I_E_Truck_02_ard_F","Aegis_I_E_Truck_02_transport_ard_F","Aegis_I_E_Truck_02_box_ard_F","Aegis_I_E_Truck_02_MRL_ard_F","Aegis_I_E_Truck_02_cargo_ard_F","Aegis_I_E_Truck_02_flatbed_ard_F","Aegis_I_E_Van_02_transport_ard_F","Aegis_I_E_Van_02_vehicle_ard_F","Aegis_I_E_Offroad_01_ard_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "IND_E_ard_F", ["Box_IND_Ammo_F","Box_IND_Wps_F","Box_IND_WpsLaunch_F","Box_IND_WpsSpecial_F","Box_IND_AmmoOrd_F","Box_IND_Grenades_F","Box_IND_Support_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "IND_E_ard_F", ["Aegis_I_E_Truck_02_ard_F","Aegis_I_E_Truck_02_transport_ard_F","Aegis_I_E_Van_02_transport_ard_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultAirTransport, "IND_E_ard_F", ["Aegis_I_E_Heli_Light_03_unarmed_ard_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "IND_E_ard_F", ["ALIVE_I_supplyCrate_F","I_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// IND_Raven_F (Raven Security)
[ALIVE_factionDefaultSupports, "IND_Raven_F", ["Aegis_I_Raven_Truck_02_F","I_Raven_MRAP_02_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "IND_Raven_F", ["Box_IND_Ammo_F","Box_IND_Wps_F","Box_IND_WpsLaunch_F","Box_IND_WpsSpecial_F","Box_IND_AmmoOrd_F","Box_IND_Grenades_F","Box_IND_Support_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "IND_Raven_F", ["Aegis_I_Raven_Truck_02_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultAirTransport, "IND_Raven_F", ["I_Raven_Heli_Light_02_dynamicLoadout_ard_F","I_Raven_Heli_Light_02_unarmed_ard_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "IND_Raven_F", ["ALIVE_I_supplyCrate_F","I_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// OPF_A_F (Argana)
[ALIVE_factionDefaultSupports, "OPF_A_F", ["O_A_Truck_02_medical_F","O_A_Truck_02_Ammo_F","O_A_Truck_02_fuel_F","O_A_Truck_02_cargo_F","O_A_Truck_02_flatbed_F","Aegis_O_A_Truck_02_aa_F","O_A_Truck_02_F","O_A_Truck_02_transport_F","O_A_Truck_02_box_F","O_A_LSV_02_AT_F","O_A_Quadbike_01_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "OPF_A_F", ["Box_East_Ammo_F","Box_East_Wps_F","Box_East_WpsLaunch_F","Box_East_WpsSpecial_F","Box_East_AmmoOrd_F","Box_East_Grenades_F","Box_East_Support_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "OPF_A_F", ["O_A_Truck_02_F","O_A_Truck_02_transport_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultAirTransport, "OPF_A_F", ["O_A_Heli_Light_02_dynamicLoadout_F","O_A_Heli_Light_02_unarmed_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "OPF_A_F", ["ALIVE_O_supplyCrate_F","O_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// OPF_CD_F (China (Desert))
[ALIVE_factionDefaultSupplies, "OPF_CD_F", ["Box_East_Ammo_F","Box_East_Wps_F","Box_East_WpsLaunch_F","Box_East_WpsSpecial_F","Box_East_AmmoOrd_F","Box_East_Grenades_F","Box_East_Support_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "OPF_CD_F", ["ALIVE_O_supplyCrate_F","O_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// OPF_R_ard_F (Russia (Arid))
[ALIVE_factionDefaultSupports, "OPF_R_ard_F", ["O_R_Truck_02_medical_ard_F","O_R_Truck_02_Ammo_ard_F","O_R_Truck_02_fuel_ard_F","O_R_Truck_03_repair_ard_F","O_R_Truck_03_ammo_ard_F","O_R_Truck_03_fuel_ard_F","O_R_Truck_03_medical_ard_F","O_R_Truck_02_cargo_ard_F","O_R_Truck_02_flatbed_ard_F","Aegis_O_R_Truck_02_aa_ard_F","O_R_Truck_02_ard_F","O_R_Truck_02_transport_ard_F","O_R_Truck_02_box_ard_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "OPF_R_ard_F", ["Box_East_Ammo_F","Box_East_Wps_F","Box_East_WpsLaunch_F","Box_East_WpsSpecial_F","Box_East_AmmoOrd_F","Box_East_Grenades_F","Box_East_Support_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "OPF_R_ard_F", ["O_R_Truck_02_ard_F","O_R_Truck_02_transport_ard_F","O_R_Truck_03_transport_ard_F","O_R_Truck_03_covered_ard_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultAirTransport, "OPF_R_ard_F", ["O_R_Heli_Light_02_dynamicLoadout_ard_F","O_R_Heli_Light_02_unarmed_ard_F","O_R_Heli_Transport_04_covered_ard_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "OPF_R_ard_F", ["ALIVE_O_supplyCrate_F","O_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// OPF_Raven_F (Raven Security)
[ALIVE_factionDefaultSupports, "OPF_Raven_F", ["Aegis_O_Raven_Truck_02_F","O_Raven_MRAP_02_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "OPF_Raven_F", ["Box_East_Ammo_F","Box_East_Wps_F","Box_East_WpsLaunch_F","Box_East_WpsSpecial_F","Box_East_AmmoOrd_F","Box_East_Grenades_F","Box_East_Support_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "OPF_Raven_F", ["Aegis_O_Raven_Truck_02_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultAirTransport, "OPF_Raven_F", ["O_Raven_Heli_Light_02_dynamicLoadout_F","O_Raven_Heli_Light_02_unarmed_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "OPF_Raven_F", ["ALIVE_O_supplyCrate_F","O_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// OPF_V_tna_F (Viper (Pacific))
[ALIVE_factionDefaultSupports, "OPF_V_tna_F", ["O_V_LSV_02_AT_ghex_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "OPF_V_tna_F", ["Box_East_Ammo_F","Box_East_Wps_F","Box_East_WpsLaunch_F","Box_East_WpsSpecial_F","Box_East_AmmoOrd_F","Box_East_Grenades_F","Box_East_Support_F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "OPF_V_tna_F", ["ALIVE_O_supplyCrate_F","O_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;
