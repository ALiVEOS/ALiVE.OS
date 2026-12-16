// 2035: Russian Armed Forces: logistics lists for ALiVE (convoys, air transport, ambient vehicles, supply boxes).
// min_rf_pacific has no soldiers in the mod, so it has no lists.
// Built from the mod's own vehicles. A faction that isn't loaded is never looked up, so these lines are harmless without the mod.

// min_rf (Russia)
[ALIVE_factionDefaultSupports, "min_rf", ["min_rf_truck_ammo","min_rf_truck_medical","min_rf_truck_fuel","min_rf_truck_covered","min_rf_truck_transport","min_rf_truck_box","min_rf_gaz_2330"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "min_rf", ["Box_min_rf_Ammo","Box_min_rf_Wps","Box_min_rf_Launchers","Box_min_rf_Special","Box_min_rf_Ordnance","Box_min_rf_Grenades","Box_min_rf_Support","Box_min_rf_AmmoVeh"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "min_rf", ["min_rf_truck_covered","min_rf_truck_transport"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultAirTransport, "min_rf", ["min_rf_heli_light_black","min_rf_heli_light_unarmed_black"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "min_rf", ["ALIVE_O_supplyCrate_F","O_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// min_rf_desert (Russia (Desert))
[ALIVE_factionDefaultSupports, "min_rf_desert", ["min_rf_truck_ammo_desert","min_rf_truck_medical_desert","min_rf_truck_fuel_desert","min_rf_truck_covered_desert","min_rf_truck_transport_desert","min_rf_truck_box_desert","min_rf_gaz_2330_desert"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "min_rf_desert", ["Box_min_rf_Ammo","Box_min_rf_Wps","Box_min_rf_Launchers","Box_min_rf_Special","Box_min_rf_Ordnance","Box_min_rf_Grenades","Box_min_rf_Support","Box_min_rf_AmmoVeh"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "min_rf_desert", ["min_rf_truck_covered_desert","min_rf_truck_transport_desert"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultAirTransport, "min_rf_desert", ["min_rf_heli_light_grey","min_rf_heli_light_unarmed_grey"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "min_rf_desert", ["ALIVE_O_supplyCrate_F","O_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// min_rf_winter (Russia (Winter))
[ALIVE_factionDefaultSupports, "min_rf_winter", ["min_rf_truck_ammo_winter","min_rf_truck_medical_winter","min_rf_truck_fuel_winter","min_rf_truck_covered_winter","min_rf_truck_transport_winter","min_rf_truck_box_winter","min_rf_gaz_2330_winter"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "min_rf_winter", ["Box_min_rf_Ammo","Box_min_rf_Wps","Box_min_rf_Launchers","Box_min_rf_Special","Box_min_rf_Ordnance","Box_min_rf_Grenades","Box_min_rf_Support","Box_min_rf_AmmoVeh"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "min_rf_winter", ["min_rf_truck_covered_winter","min_rf_truck_transport_winter"]] call ALIVE_fnc_hashSet;
// The winter faction has no helicopters of its own, so it uses the Russia (black) Ka-60s
[ALIVE_factionDefaultAirTransport, "min_rf_winter", ["min_rf_heli_light_black","min_rf_heli_light_unarmed_black"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "min_rf_winter", ["ALIVE_O_supplyCrate_F","O_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;
