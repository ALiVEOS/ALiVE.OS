// Project OPFOR: logistics lists for ALiVE (convoys, air transport, ambient vehicles, supply boxes).
// Built from the mod's own vehicles. A faction that isn't loaded is never looked up, so these lines are harmless without the mod.

// LOP_AA (Afghan National Army and Police)
[ALIVE_factionDefaultSupports, "LOP_AA", ["LOP_AA_Truck","LOP_AA_Ural","LOP_AA_Ural_open","LOP_AA_Offroad","LOP_AA_Offroad_Police","LOP_AA_M998_D_4DR","LOP_AA_M1025_D"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "LOP_AA", ["rhs_mags_crate","rhs_gear_crate","rhs_launcher_crate","rhs_weapon_crate","rhs_spec_weapons_crate"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "LOP_AA", ["LOP_AA_Ural","LOP_AA_Ural_open"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultAirTransport, "LOP_AA", ["LOP_AA_Mi8MT_Cargo","LOP_AA_Mi8MTV3_FAB","LOP_AA_Mi8MTV3_UPK23"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "LOP_AA", ["ALIVE_B_supplyCrate_F","B_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// LOP_AFR (African Militia)
[ALIVE_factionDefaultSupports, "LOP_AFR", ["LOP_AFR_Truck","LOP_AFR_Offroad","LOP_AFR_Landrover"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "LOP_AFR", ["rhs_mags_crate","rhs_gear_crate","rhs_launcher_crate","rhs_weapon_crate","rhs_spec_weapons_crate"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "LOP_AFR", ["LOP_AFR_Landrover","LOP_AFR_BTR60"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "LOP_AFR", ["ALIVE_I_supplyCrate_F","I_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// LOP_AFR_OPF (African Militia)
[ALIVE_factionDefaultSupports, "LOP_AFR_OPF", ["LOP_AFR_OPF_Truck","LOP_AFR_OPF_Offroad","LOP_AFR_OPF_Landrover"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "LOP_AFR_OPF", ["rhs_mags_crate","rhs_gear_crate","rhs_launcher_crate","rhs_weapon_crate","rhs_spec_weapons_crate"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "LOP_AFR_OPF", ["LOP_AFR_OPF_Landrover","LOP_AFR_OPF_BTR60"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "LOP_AFR_OPF", ["ALIVE_O_supplyCrate_F","O_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// LOP_AM (Middle Eastern Militia)
[ALIVE_factionDefaultSupports, "LOP_AM", ["LOP_AM_Truck","LOP_AM_Offroad","LOP_AM_Landrover","LOP_AM_UAZ","LOP_AM_UAZ_Open"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "LOP_AM", ["rhs_mags_crate","rhs_gear_crate","rhs_launcher_crate","rhs_weapon_crate","rhs_spec_weapons_crate"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "LOP_AM", ["LOP_AM_Landrover","LOP_AM_UAZ","LOP_AM_BTR60"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "LOP_AM", ["ALIVE_I_supplyCrate_F","I_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// LOP_AM_OPF (Middle Eastern Militia)
[ALIVE_factionDefaultSupports, "LOP_AM_OPF", ["LOP_AM_OPF_Truck","LOP_AM_OPF_Offroad","LOP_AM_OPF_Landrover","LOP_AM_OPF_UAZ","LOP_AM_OPF_UAZ_Open"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "LOP_AM_OPF", ["rhs_mags_crate","rhs_gear_crate","rhs_launcher_crate","rhs_weapon_crate","rhs_spec_weapons_crate"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "LOP_AM_OPF", ["LOP_AM_OPF_Landrover","LOP_AM_OPF_UAZ","LOP_AM_OPF_BTR60"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "LOP_AM_OPF", ["ALIVE_O_supplyCrate_F","O_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// LOP_BH (Boko Haram)
[ALIVE_factionDefaultSupports, "LOP_BH", ["LOP_BH_Truck","LOP_BH_Offroad","LOP_BH_Landrover"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "LOP_BH", ["rhs_mags_crate","rhs_gear_crate","rhs_launcher_crate","rhs_weapon_crate","rhs_spec_weapons_crate"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "LOP_BH", ["LOP_BH_Landrover"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "LOP_BH", ["ALIVE_O_supplyCrate_F","O_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// LOP_CDF (CDF (Project OPFOR))
[ALIVE_factionDefaultSupports, "LOP_CDF", ["LOP_CDF_KAMAZ_Repair","LOP_CDF_KAMAZ_Fuel","LOP_CDF_KAMAZ_Ammo","LOP_CDF_KAMAZ_Medical","LOP_CDF_KAMAZ_Covered","LOP_CDF_KAMAZ_Transport","LOP_CDF_Ural","LOP_CDF_Ural_open","LOP_CDF_Truck","LOP_CDF_UAZ","LOP_CDF_UAZ_Open","LOP_CDF_Offroad"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "LOP_CDF", ["rhs_mags_crate","rhs_gear_crate","rhs_launcher_crate","rhs_weapon_crate","rhs_spec_weapons_crate"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "LOP_CDF", ["LOP_CDF_KAMAZ_Covered","LOP_CDF_KAMAZ_Transport","LOP_CDF_Ural","LOP_CDF_Ural_open"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultAirTransport, "LOP_CDF", ["LOP_CDF_Mi8MT_Cargo","LOP_CDF_Mi8MTV3_FAB","LOP_CDF_Mi8MTV3_UPK23"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "LOP_CDF", ["ALIVE_B_supplyCrate_F","B_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// LOP_ChDKZ (ChDKZ (Project OPFOR))
[ALIVE_factionDefaultSupports, "LOP_ChDKZ", ["LOP_ChDKZ_Ural","LOP_ChDKZ_Ural_open","LOP_ChDKZ_UAZ","LOP_ChDKZ_UAZ_Open"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "LOP_ChDKZ", ["rhs_mags_crate","rhs_gear_crate","rhs_launcher_crate","rhs_weapon_crate","rhs_spec_weapons_crate"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "LOP_ChDKZ", ["LOP_ChDKZ_Ural","LOP_ChDKZ_Ural_open"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultAirTransport, "LOP_ChDKZ", ["LOP_ChDKZ_Mi8MT_Cargo","LOP_ChDKZ_Mi8MTV3_FAB","LOP_ChDKZ_Mi8MTV3_UPK23"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "LOP_ChDKZ", ["ALIVE_O_supplyCrate_F","O_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// LOP_GRE (Hellenic Armed Forces)
[ALIVE_factionDefaultSupports, "LOP_GRE", ["LOP_GRE_HEMTT_Repair_D","LOP_GRE_HEMTT_Ammo_D","LOP_GRE_HEMTT_Fuel_D","LOP_GRE_HEMTT_Medical_D","LOP_GRE_HEMTT_Transport_D","LOP_GRE_HEMTT_Covered_D","LOP_GRE_HEMTT_Mover_D","LOP_GRE_HEMTT_Box_D","LOP_GRE_Truck","LOP_GRE_M998_D_4DR","LOP_GRE_M1025_D"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "LOP_GRE", ["rhs_mags_crate","rhs_gear_crate","rhs_launcher_crate","rhs_weapon_crate","rhs_spec_weapons_crate"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "LOP_GRE", ["LOP_GRE_HEMTT_Transport_D","LOP_GRE_HEMTT_Covered_D"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "LOP_GRE", ["ALIVE_B_supplyCrate_F","B_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// LOP_IA (Iraqi Armed Forces)
[ALIVE_factionDefaultSupports, "LOP_IA", ["LOP_IA_HEMTT_Repair_D","LOP_IA_HEMTT_Ammo_D","LOP_IA_HEMTT_Fuel_D","LOP_IA_HEMTT_Medical_D","LOP_IA_HEMTT_Transport_D","LOP_IA_HEMTT_Covered_D","LOP_IA_HEMTT_Mover_D","LOP_IA_HEMTT_Box_D","LOP_IA_Truck","LOP_IA_Ural","LOP_IA_Ural_open","LOP_IA_Offroad","LOP_IA_M998_D_4DR","LOP_IA_M1025_D"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "LOP_IA", ["rhs_mags_crate","rhs_gear_crate","rhs_launcher_crate","rhs_weapon_crate","rhs_spec_weapons_crate"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "LOP_IA", ["LOP_IA_HEMTT_Transport_D","LOP_IA_HEMTT_Covered_D","LOP_IA_Ural","LOP_IA_Ural_open"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultAirTransport, "LOP_IA", ["LOP_IA_Mi8MT_Cargo","LOP_IA_Mi8MTV3_FAB","LOP_IA_Mi8MTV3_UPK23"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "LOP_IA", ["ALIVE_B_supplyCrate_F","B_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// LOP_IRA (Irish Republican Army)
[ALIVE_factionDefaultSupports, "LOP_IRA", ["LOP_IRA_Truck","LOP_IRA_Offroad","LOP_IRA_Landrover"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "LOP_IRA", ["rhs_mags_crate","rhs_gear_crate","rhs_launcher_crate","rhs_weapon_crate","rhs_spec_weapons_crate"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "LOP_IRA", ["LOP_IRA_Landrover"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "LOP_IRA", ["ALIVE_O_supplyCrate_F","O_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// LOP_IRAN (Iranian Armed Forces)
[ALIVE_factionDefaultSupports, "LOP_IRAN", ["LOP_IRAN_KAMAZ_Repair","LOP_IRAN_KAMAZ_Fuel","LOP_IRAN_KAMAZ_Ammo","LOP_IRAN_KAMAZ_Medical","LOP_IRAN_KAMAZ_Covered","LOP_IRAN_KAMAZ_Transport","LOP_IRAN_Ural","LOP_IRAN_Ural_open","LOP_IRAN_UAZ","LOP_IRAN_UAZ_Open"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "LOP_IRAN", ["rhs_mags_crate","rhs_gear_crate","rhs_launcher_crate","rhs_weapon_crate","rhs_spec_weapons_crate"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "LOP_IRAN", ["LOP_IRAN_KAMAZ_Covered","LOP_IRAN_KAMAZ_Transport","LOP_IRAN_Ural","LOP_IRAN_Ural_open"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultAirTransport, "LOP_IRAN", ["LOP_IRAN_Mi8MT_Cargo","LOP_IRAN_Mi8MTV3_FAB","LOP_IRAN_Mi8MTV3_UPK23","LOP_IRAN_CH47F"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "LOP_IRAN", ["ALIVE_I_supplyCrate_F","I_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// LOP_ISTS (Islamic State)
[ALIVE_factionDefaultSupports, "LOP_ISTS", ["LOP_ISTS_Truck","LOP_ISTS_M998_D_4DR","LOP_ISTS_M1025_D","LOP_ISTS_Offroad","LOP_ISTS_Landrover"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "LOP_ISTS", ["rhs_mags_crate","rhs_gear_crate","rhs_launcher_crate","rhs_weapon_crate","rhs_spec_weapons_crate"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "LOP_ISTS", ["LOP_ISTS_Landrover","LOP_ISTS_BTR60"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "LOP_ISTS", ["ALIVE_I_supplyCrate_F","I_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// LOP_ISTS_OPF (Islamic State)
[ALIVE_factionDefaultSupports, "LOP_ISTS_OPF", ["LOP_ISTS_OPF_Truck","LOP_ISTS_OPF_M998_D_4DR","LOP_ISTS_OPF_M1025_D","LOP_ISTS_OPF_Offroad","LOP_ISTS_OPF_Landrover"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "LOP_ISTS_OPF", ["rhs_mags_crate","rhs_gear_crate","rhs_launcher_crate","rhs_weapon_crate","rhs_spec_weapons_crate"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "LOP_ISTS_OPF", ["LOP_ISTS_OPF_Landrover","LOP_ISTS_OPF_BTR60"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "LOP_ISTS_OPF", ["ALIVE_O_supplyCrate_F","O_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// LOP_NAPA (Chernarussian National Insurgents)
[ALIVE_factionDefaultSupports, "LOP_NAPA", ["LOP_NAPA_Truck","LOP_NAPA_Offroad","LOP_NAPA_Landrover"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "LOP_NAPA", ["rhs_mags_crate","rhs_gear_crate","rhs_launcher_crate","rhs_weapon_crate","rhs_spec_weapons_crate"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "LOP_NAPA", ["LOP_NAPA_Landrover"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "LOP_NAPA", ["ALIVE_I_supplyCrate_F","I_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// LOP_NK (Korean People's Army)
[ALIVE_factionDefaultSupports, "LOP_NK", ["LOP_NK_Ural","LOP_NK_Ural_open","LOP_NK_UAZ","LOP_NK_UAZ_Open"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "LOP_NK", ["rhs_mags_crate","rhs_gear_crate","rhs_launcher_crate","rhs_weapon_crate","rhs_spec_weapons_crate"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "LOP_NK", ["LOP_NK_Ural","LOP_NK_Ural_open"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "LOP_NK", ["ALIVE_O_supplyCrate_F","O_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// LOP_PESH (Kurdish Peshmerga Forces)
[ALIVE_factionDefaultSupports, "LOP_PESH", ["LOP_PESH_HEMTT_Repair_D","LOP_PESH_HEMTT_Ammo_D","LOP_PESH_HEMTT_Fuel_D","LOP_PESH_HEMTT_Medical_D","LOP_PESH_HEMTT_Transport_D","LOP_PESH_HEMTT_Covered_D","LOP_PESH_HEMTT_Mover_D","LOP_PESH_HEMTT_Box_D","LOP_PESH_Truck","LOP_PESH_Offroad","LOP_PESH_M998_D_4DR","LOP_PESH_M1025_D"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "LOP_PESH", ["rhs_mags_crate","rhs_gear_crate","rhs_launcher_crate","rhs_weapon_crate","rhs_spec_weapons_crate"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "LOP_PESH", ["LOP_PESH_HEMTT_Transport_D","LOP_PESH_HEMTT_Covered_D"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "LOP_PESH", ["ALIVE_B_supplyCrate_F","B_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// LOP_PESH_IND (Kurdish Peshmerga Forces)
[ALIVE_factionDefaultSupports, "LOP_PESH_IND", ["LOP_PESH_IND_HEMTT_Repair_D","LOP_PESH_IND_HEMTT_Ammo_D","LOP_PESH_IND_HEMTT_Fuel_D","LOP_PESH_IND_HEMTT_Medical_D","LOP_PESH_IND_HEMTT_Transport_D","LOP_PESH_IND_HEMTT_Covered_D","LOP_PESH_IND_HEMTT_Mover_D","LOP_PESH_IND_HEMTT_Box_D","LOP_PESH_IND_Truck","LOP_PESH_IND_Offroad","LOP_PESH_IND_M998_D_4DR","LOP_PESH_IND_M1025_D"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "LOP_PESH_IND", ["rhs_mags_crate","rhs_gear_crate","rhs_launcher_crate","rhs_weapon_crate","rhs_spec_weapons_crate"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "LOP_PESH_IND", ["LOP_PESH_IND_HEMTT_Transport_D","LOP_PESH_IND_HEMTT_Covered_D"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "LOP_PESH_IND", ["ALIVE_I_supplyCrate_F","I_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// LOP_PMC (Private Military Company)
[ALIVE_factionDefaultSupports, "LOP_PMC", ["LOP_PMC_Truck","LOP_PMC_Van_Cargo","LOP_PMC_Van_Trans","LOP_PMC_Offroad","LOP_PMC_SUV","LOP_PMC_UAZ","LOP_PMC_UAZ_Open","LOP_PMC_M1025_W"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "LOP_PMC", ["rhs_mags_crate","rhs_gear_crate","rhs_launcher_crate","rhs_weapon_crate","rhs_spec_weapons_crate"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "LOP_PMC", ["LOP_PMC_Van_Trans"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultAirTransport, "LOP_PMC", ["LOP_PMC_Mi8AMT","LOP_PMC_AW159"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "LOP_PMC", ["ALIVE_I_supplyCrate_F","I_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// LOP_RACS (Royal Army Corps of Sahrani)
[ALIVE_factionDefaultSupports, "LOP_RACS", ["LOP_RACS_Truck","LOP_RACS_Offroad","LOP_RACS_Landrover"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "LOP_RACS", ["rhs_mags_crate","rhs_gear_crate","rhs_launcher_crate","rhs_weapon_crate","rhs_spec_weapons_crate"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "LOP_RACS", ["LOP_RACS_Landrover"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultAirTransport, "LOP_RACS", ["LOP_RACS_UH60M"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "LOP_RACS", ["ALIVE_I_supplyCrate_F","I_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// LOP_SLA (Sahrani Liberation Army)
[ALIVE_factionDefaultSupports, "LOP_SLA", ["LOP_SLA_Ural","LOP_SLA_Ural_open","LOP_SLA_UAZ","LOP_SLA_UAZ_Open"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "LOP_SLA", ["rhs_mags_crate","rhs_gear_crate","rhs_launcher_crate","rhs_weapon_crate","rhs_spec_weapons_crate"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "LOP_SLA", ["LOP_SLA_Ural","LOP_SLA_Ural_open"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultAirTransport, "LOP_SLA", ["LOP_SLA_Mi8MT_Cargo","LOP_SLA_Mi8MTV3_FAB","LOP_SLA_Mi8MTV3_UPK23"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "LOP_SLA", ["ALIVE_O_supplyCrate_F","O_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// LOP_SYR (Syrian Armed Forces)
[ALIVE_factionDefaultSupports, "LOP_SYR", ["LOP_SYR_KAMAZ_Repair","LOP_SYR_KAMAZ_Fuel","LOP_SYR_KAMAZ_Ammo","LOP_SYR_KAMAZ_Medical","LOP_SYR_KAMAZ_Covered","LOP_SYR_KAMAZ_Transport","LOP_SYR_Ural","LOP_SYR_Ural_open","LOP_SYR_UAZ","LOP_SYR_UAZ_Open"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "LOP_SYR", ["rhs_mags_crate","rhs_gear_crate","rhs_launcher_crate","rhs_weapon_crate","rhs_spec_weapons_crate"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "LOP_SYR", ["LOP_SYR_KAMAZ_Covered","LOP_SYR_KAMAZ_Transport","LOP_SYR_Ural","LOP_SYR_Ural_open"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "LOP_SYR", ["ALIVE_O_supplyCrate_F","O_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// LOP_TKA (Takistani Armed Forces)
[ALIVE_factionDefaultSupports, "LOP_TKA", ["LOP_TKA_Ural","LOP_TKA_Ural_open","LOP_TKA_UAZ","LOP_TKA_UAZ_Open"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "LOP_TKA", ["rhs_mags_crate","rhs_gear_crate","rhs_launcher_crate","rhs_weapon_crate","rhs_spec_weapons_crate"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "LOP_TKA", ["LOP_TKA_Ural","LOP_TKA_Ural_open"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultAirTransport, "LOP_TKA", ["LOP_TKA_Mi8MT_Cargo","LOP_TKA_Mi8MTV3_FAB","LOP_TKA_Mi8MTV3_UPK23"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "LOP_TKA", ["ALIVE_O_supplyCrate_F","O_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// LOP_TRK (Turkish Armed Forces)
[ALIVE_factionDefaultSupports, "LOP_TRK", ["LOP_TRK_HEMTT_Repair_D","LOP_TRK_HEMTT_Ammo_D","LOP_TRK_HEMTT_Fuel_D","LOP_TRK_HEMTT_Medical_D","LOP_TRK_HEMTT_Transport_D","LOP_TRK_HEMTT_Covered_D","LOP_TRK_HEMTT_Mover_D","LOP_TRK_HEMTT_Box_D","LOP_TRK_Landrover"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "LOP_TRK", ["rhs_mags_crate","rhs_gear_crate","rhs_launcher_crate","rhs_weapon_crate","rhs_spec_weapons_crate"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "LOP_TRK", ["LOP_TRK_HEMTT_Transport_D","LOP_TRK_HEMTT_Covered_D"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "LOP_TRK", ["ALIVE_I_supplyCrate_F","I_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// LOP_UA (Ultranationalists)
[ALIVE_factionDefaultSupports, "LOP_UA", ["LOP_UA_Ural_fuel","LOP_UA_Ural","LOP_UA_Ural_open","LOP_UA_UAZ","LOP_UA_UAZ_Open"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "LOP_UA", ["rhs_mags_crate","rhs_gear_crate","rhs_launcher_crate","rhs_weapon_crate","rhs_spec_weapons_crate"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "LOP_UA", ["LOP_UA_Ural","LOP_UA_Ural_open"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultAirTransport, "LOP_UA", ["LOP_UA_Mi8MT_Cargo","LOP_UA_Mi8MTV3_FAB","LOP_UA_Mi8MTV3_UPK23"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "LOP_UA", ["ALIVE_I_supplyCrate_F","I_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// LOP_UKR (Ukrainian Armed Forces)
[ALIVE_factionDefaultSupports, "LOP_UKR", ["LOP_UKR_KAMAZ_Repair","LOP_UKR_KAMAZ_Fuel","LOP_UKR_KAMAZ_Ammo","LOP_UKR_KAMAZ_Medical","LOP_UKR_KAMAZ_Covered","LOP_UKR_KAMAZ_Transport","LOP_UKR_Ural","LOP_UKR_Ural_open","LOP_UKR_UAZ","LOP_UKR_UAZ_Open"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "LOP_UKR", ["rhs_mags_crate","rhs_gear_crate","rhs_launcher_crate","rhs_weapon_crate","rhs_spec_weapons_crate"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "LOP_UKR", ["LOP_UKR_KAMAZ_Covered","LOP_UKR_KAMAZ_Transport","LOP_UKR_Ural","LOP_UKR_Ural_open"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultAirTransport, "LOP_UKR", ["LOP_UKR_Mi8MT_Cargo","LOP_UKR_Mi8MTV3_FAB","LOP_UKR_Mi8MTV3_UPK23"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "LOP_UKR", ["ALIVE_I_supplyCrate_F","I_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// LOP_UN (United Nations)
[ALIVE_factionDefaultSupports, "LOP_UN", ["LOP_UN_Ural","LOP_UN_Ural_open","LOP_UN_UAZ","LOP_UN_UAZ_Open","LOP_UN_Offroad"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "LOP_UN", ["rhs_mags_crate","rhs_gear_crate","rhs_launcher_crate","rhs_weapon_crate","rhs_spec_weapons_crate"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "LOP_UN", ["LOP_UN_Ural","LOP_UN_Ural_open"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultAirTransport, "LOP_UN", ["LOP_UN_Mi8MT_Cargo","LOP_UN_Mi8MTV3_FAB","LOP_UN_Mi8MTV3_UPK23"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "LOP_UN", ["ALIVE_I_supplyCrate_F","I_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// LOP_US (United Armed Forces of Novorossiya)
[ALIVE_factionDefaultSupports, "LOP_US", ["LOP_US_Ural","LOP_US_Ural_open","LOP_US_UAZ","LOP_US_UAZ_Open"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "LOP_US", ["rhs_mags_crate","rhs_gear_crate","rhs_launcher_crate","rhs_weapon_crate","rhs_spec_weapons_crate"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "LOP_US", ["LOP_US_Ural","LOP_US_Ural_open"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "LOP_US", ["ALIVE_O_supplyCrate_F","O_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// LOP_UVF (Ulster Volunteer Force)
[ALIVE_factionDefaultSupports, "LOP_UVF", ["LOP_UVF_Truck","LOP_UVF_Offroad","LOP_UVF_Landrover"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "LOP_UVF", ["rhs_mags_crate","rhs_gear_crate","rhs_launcher_crate","rhs_weapon_crate","rhs_spec_weapons_crate"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "LOP_UVF", ["LOP_UVF_Landrover"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "LOP_UVF", ["ALIVE_I_supplyCrate_F","I_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;
