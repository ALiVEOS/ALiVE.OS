// BWMod: logistics lists for ALiVE (convoys, air transport, ambient vehicles, supply boxes).
// Built from the mod's own vehicles. A faction that isn't loaded is never looked up, so these lines are harmless without the mod.

// BWA3_Faction_Fleck (Bundeswehr (Flecktarn))
[ALIVE_factionDefaultSupports, "BWA3_Faction_Fleck", ["BWA3_Multi_Fleck","BWA3_Eagle_Fleck","BWA3_Eagle_FLW100_Fleck"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "BWA3_Faction_Fleck", ["BWA3_Box_Ammo","BWA3_Box_Weapons","BWA3_Box_Launchers","BWA3_Box_SpecialWeapons","BWA3_Box_Explosives","BWA3_Box_Support"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "BWA3_Faction_Fleck", ["BWA3_Dingo2_FLW200_GMW_Fleck","BWA3_Dingo2_FLW200_M2_Fleck","BWA3_Dingo2_FLW100_MG3_Fleck"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultAirTransport, "BWA3_Faction_Fleck", ["BWA3_NH90_TTH_M3M_Fleck","BWA3_NH90_TTH_Fleck"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "BWA3_Faction_Fleck", ["ALIVE_B_supplyCrate_F","B_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// BWA3_Faction_Multi (Bundeswehr (Multitarn))
[ALIVE_factionDefaultSupports, "BWA3_Faction_Multi", ["BWA3_Multi_Fleck","BWA3_Eagle_Fleck","BWA3_Eagle_FLW100_Fleck"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "BWA3_Faction_Multi", ["BWA3_Box_Ammo","BWA3_Box_Weapons","BWA3_Box_Launchers","BWA3_Box_SpecialWeapons","BWA3_Box_Explosives","BWA3_Box_Support"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "BWA3_Faction_Multi", ["BWA3_Dingo2_FLW200_GMW_Fleck","BWA3_Dingo2_FLW200_M2_Fleck","BWA3_Dingo2_FLW100_MG3_Fleck"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultAirTransport, "BWA3_Faction_Multi", ["BWA3_NH90_TTH_M3M_Fleck","BWA3_NH90_TTH_Fleck"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "BWA3_Faction_Multi", ["ALIVE_B_supplyCrate_F","B_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;

// BWA3_Faction_Tropen (Bundeswehr (Tropentarn))
[ALIVE_factionDefaultSupports, "BWA3_Faction_Tropen", ["BWA3_Multi_Tropen","BWA3_Eagle_Tropen","BWA3_Eagle_FLW100_Tropen"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultSupplies, "BWA3_Faction_Tropen", ["BWA3_Box_Ammo","BWA3_Box_Weapons","BWA3_Box_Launchers","BWA3_Box_SpecialWeapons","BWA3_Box_Explosives","BWA3_Box_Support"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultTransport, "BWA3_Faction_Tropen", ["BWA3_Dingo2_FLW200_M2_Tropen","BWA3_Dingo2_FLW200_GMW_Tropen","BWA3_Dingo2_FLW100_MG3_Tropen"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultAirTransport, "BWA3_Faction_Tropen", ["BWA3_NH90_TTH_M3M_Tropen","BWA3_NH90_TTH_Tropen"]] call ALIVE_fnc_hashSet;
[ALIVE_factionDefaultContainers, "BWA3_Faction_Tropen", ["ALIVE_B_supplyCrate_F","B_CargoNet_01_ammo_F","CargoNet_01_box_F"]] call ALIVE_fnc_hashSet;
