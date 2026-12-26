// ALiVE 3 index v3.1, made 2026-10-09 by the ALiVE web indexer, building positions measured
private["_worldName"];

_worldName = tolower(worldName);

["SETTING UP MAP: 3as_sullust (ALiVE 3 index v3.1, 2026-10-09)"] call ALiVE_fnc_dump;

ALiVE_indexVersion = ["3.1", "2026-10-09", "web", true];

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

 if (tolower(_worldName) == "3as_sullust") then {
    ALIVE_Indexing_Blacklist = ALIVE_Indexing_Blacklist + [
        "3as\3as_imperial\model\3as_endorplatform.p3d",
        "3as\3as_imperial\model\3as_fuel_silo.p3d",
        "3as\3as_imperial\model\3as_fuel_silo_grey.p3d",
        "3as\3as_imperial\model\3as_fuel_silo_yellow.p3d",
        "3as\3as_imperial\model\3as_imperial_checkpoint.p3d",
        "3as\3as_imperial\model\3as_imperial_checkpoint_long.p3d",
        "3as\3as_imperial\model\3as_imperial_radar.p3d",
        "3as\3as_imperial\model\bunker\3as_imp_bunker_entry_back.p3d",
        "3as\3as_imperial\model\bunker\3as_imp_bunker_entry_locked.p3d",
        "3as\3as_imperial\model\turbotower\3as_imp_turbo_tower.p3d",
        "3as\3as_platforms\platforms\baseplate_10x10.p3d",
        "3as\3as_platforms\platforms\baseplate_10x10_thin.p3d",
        "3as\3as_platforms\platforms\baseplate_20x20.p3d",
        "3as\3as_platforms\platforms\baseplate_30x30.p3d",
        "3as\3as_platforms\platforms\baseplate_40x40.p3d",
        "3as\3as_platforms\platforms\baseplate_40x40_corner_thin.p3d",
        "3as\3as_platforms\platforms\baseplate_50x50.p3d",
        "3as\3as_props\crates\models\3as_small_fuel_barrel.p3d",
        "3as\3as_props\crates\models\barrel_3.p3d",
        "3as\3as_props\crates\models\barrel_4.p3d",
        "3as\3as_props\crates\models\boxbarricade2.p3d",
        "3as\3as_props\crates\models\boxbarricade3.p3d",
        "3as\3as_props\crates\models\boxbarricade4.p3d",
        "3as\3as_props\crates\models\boxbarricade5.p3d",
        "3as\3as_props\crates\models\boxbarricade6.p3d",
        "3as\3as_props\crates\models\boxbarricade7.p3d",
        "3as\3as_props\crates\models\crate3-1.p3d",
        "3as\3as_props\crates\models\crate5-3.p3d",
        "3as\3as_props\crates\models\large_crate.p3d",
        "3as\3as_props\crates\models\large_crate1.p3d",
        "3as\3as_props\crates\models\large_crate2.p3d",
        "3as\3as_props\crates\models\large_crate_8.p3d",
        "3as\3as_props\crates\models\large_crate_stack1.p3d",
        "3as\3as_props\crates\models\large_crate_stack2.p3d",
        "3as\3as_props\crates\models\largecrate_3.p3d",
        "3as\3as_props\crates\models\largecrate_6.p3d",
        "3as\3as_props\crates\models\mediumcrate_dva.p3d",
        "3as\3as_props\crates\models\mediumcrate_kamino.p3d",
        "3as\3as_props\crates\models\mediumcratestack1.p3d",
        "3as\3as_props\crates\models\mediumcratestack2.p3d",
        "3as\3as_props\crates\models\mediumcratestack3.p3d",
        "3as\3as_props\crates\models\small_box_1.p3d",
        "3as\3as_props\crates\models\small_box_10.p3d",
        "3as\3as_props\crates\models\small_box_11.p3d",
        "3as\3as_props\crates\models\small_box_12.p3d",
        "3as\3as_props\crates\models\small_box_13.p3d",
        "3as\3as_props\crates\models\small_box_2.p3d",
        "3as\3as_props\crates\models\small_box_3.p3d",
        "3as\3as_props\crates\models\small_box_4.p3d",
        "3as\3as_props\crates\models\small_box_6.p3d",
        "3as\3as_props\crates\models\small_box_7.p3d",
        "3as\3as_props\crates\models\small_box_9.p3d",
        "3as\3as_props\crates\models\small_crate.p3d",
        "3as\3as_props\crates\models\small_crate_stack1.p3d",
        "3as\3as_props\crates\models\supply_small.p3d",
        "3as\3as_props\debris\models\3as_junk_heap.p3d",
        "3as\3as_props\debris\models\3as_scrap_pile.p3d",
        "3as\3as_props\debris\models\debris2.p3d",
        "3as\3as_props\debris\models\debris3.p3d",
        "3as\3as_props\debris\models\debris4.p3d",
        "3as\3as_props\debris\models\debris5.p3d",
        "3as\3as_props\debris\models\debris6.p3d",
        "3as\3as_props\debris\models\debris7.p3d",
        "3as\3as_props\debris\models\debris8.p3d",
        "3as\3as_props\debris\models\debris9.p3d",
        "3as\3as_props\furniture\models\3as_bench.p3d",
        "3as\3as_props\furniture\models\3as_couch_triple.p3d",
        "3as\3as_props\furniture\models\3as_cupboard.p3d",
        "3as\3as_props\furniture\models\3as_cy_table.p3d",
        "3as\3as_props\furniture\models\3as_hologame.p3d",
        "3as\3as_props\furniture\models\3as_sq_table.p3d",
        "3as\3as_props\furniture\models\3as_sq_table_c.p3d",
        "3as\3as_props\furniture\models\3as_stool.p3d",
        "3as\3as_props\furniture\models\3as_workbench.p3d",
        "3as\3as_props\furniture\models\3as_workbench_c.p3d",
        "3as\3as_props\furniture\models\3as_workbench_r.p3d",
        "3as\3as_props\furniture\models\3as_workbench_r1.p3d",
        "3as\3as_props\furniture\models\3as_workbench_s.p3d",
        "3as\3as_props\generators\models\3as_generator_box.p3d",
        "3as\3as_props\generators\models\3as_generator_box_l.p3d",
        "3as\3as_props\generators\models\3as_generator_cy_s.p3d",
        "3as\3as_props\generators\models\3as_generator_cy_t.p3d",
        "3as\3as_props\generators\models\3as_generator_cy_t_des.p3d",
        "3as\3as_props\generators\models\3as_generator_pylon.p3d",
        "3as\3as_props\generators\models\3as_generator_sq_l.p3d",
        "3as\3as_props\generators\models\3as_generator_sq_l_des.p3d",
        "3as\3as_props\generators\models\3as_generator_sq_s.p3d",
        "3as\3as_props\generators\models\3as_turbine.p3d",
        "3as\3as_props\generators\models\3as_turbine_des.p3d",
        "3as\3as_props\laserwalls\model\3as_wall_laser_corner_v2.p3d",
        "3as\3as_props\laserwalls\model\3as_wall_laser_door_v2.p3d",
        "3as\3as_props\laserwalls\model\3as_wall_laser_v2.p3d",
        "3as\3as_props\pipes\models\3as_pipe_ten_bacta.p3d",
        "3as\3as_props\pipes\models\3as_pipe_ten_fluid.p3d",
        "3as\3as_props\pipes\models\3as_pipe_ten_lava.p3d",
        "3as\3as_props\pipes\models\cisfuelpipes.p3d",
        "3as\3as_props\pipes\models\cisfuelpipesend.p3d",
        "3as\3as_props\pipes\models\cisfuelpump1.p3d",
        "3as\3as_props\pipes\models\cisfuelpump2.p3d",
        "3as\3as_props\pipes\models\pipe_45.p3d",
        "3as\3as_props\pipes\models\pipe_45_triple.p3d",
        "3as\3as_props\pipes\models\pipe_90.p3d",
        "3as\3as_props\pipes\models\pipe_90_triple.p3d",
        "3as\3as_props\pipes\models\pipe_five.p3d",
        "3as\3as_props\pipes\models\pipe_pillar.p3d",
        "3as\3as_props\pipes\models\pipe_ramp.p3d",
        "3as\3as_props\pipes\models\pipe_ten.p3d",
        "3as\3as_props\pipes\models\pipe_ten_triple.p3d",
        "3as\3as_props\pipes\models\pipe_twenty.p3d",
        "3as\3as_props\pipes\models\pipe_twenty_triple.p3d",
        "3as\3as_props\sensors\models\3as_large_sensor.p3d",
        "3as\3as_props\sensors\models\3as_small_sensor.p3d",
        "3as\3as_props\terminals\models\datacenters\3as_t_data_gar.p3d",
        "3as\3as_props\terminals\models\datacenters\3as_t_data_imp.p3d",
        "3as\3as_props\terminals\models\datacenters\3as_t_data_reb.p3d",
        "3as\3as_props\terminals\models\extras\3as_t_radio.p3d",
        "3as\3as_props\terminals\models\holotables\3as_t_holotable_imp.p3d",
        "3as\3as_props\terminals\models\short\3as_t_short_buttons_imp.p3d",
        "3as\3as_props\terminals\models\short\3as_t_short_communicator_imp.p3d",
        "3as\3as_props\terminals\models\short\3as_t_short_corner_imp.p3d",
        "3as\3as_props\terminals\models\short\3as_t_short_corner_inverted_imp.p3d",
        "3as\3as_props\terminals\models\short\3as_t_short_end_imp.p3d",
        "3as\3as_props\terminals\models\short\3as_t_short_imp.p3d",
        "3as\3as_props\terminals\models\short\3as_t_short_lever_imp.p3d",
        "3as\3as_props\terminals\models\short\3as_t_short_screen_imp.p3d",
        "3as\3as_props\terminals\models\walls\3as_t_screen.p3d",
        "3as\3as_props\terminals\number_pad.p3d",
        "3as\3as_props\terminals\terminal_console.p3d",
        "3as\3as_props\terminals\terminal_short.p3d",
        "3as\3as_ships\isd\model\isd_blast_door_frame.p3d",
        "3as\3as_ships\isd\model\isd_corridor_door_double_side.p3d",
        "3as\3as_ships\isd\model\isd_corridor_door_one_side.p3d",
        "3as\3as_ships\isd\model\isd_corridor_intersection.p3d",
        "3as\3as_ships\isd\model\isd_corridor_stairs.p3d",
        "3as\3as_ships\isd\model\isd_corridor_straight.p3d",
        "3as\3as_ships\isd\model\isd_corridor_turn.p3d",
        "3as\3as_ships\isd\model\isd_hangar_ceiling_side.p3d",
        "3as\3as_ships\isd\model\isd_hangar_elevator.p3d",
        "3as\3as_ships\isd\model\isd_hangar_floor_ceiling.p3d",
        "3as\3as_ships\isd\model\isd_hangar_side_lights.p3d",
        "3as\3as_ships\isd\model\isd_hangar_support_frame.p3d",
        "3as\3as_ships\isd\model\isd_hangar_tie_rail.p3d",
        "3as\3as_ships\isd\model\isd_hangar_wall_side.p3d",
        "3as\3as_ships\isd\model\isd_room_medium.p3d",
        "3as\3as_ships\isd\model\isd_room_small.p3d",
        "3as\3as_ships\isd\model\isd_small_door.p3d",
        "3as\3as_ships\isd\model\isd_wall_piece_pipe.p3d",
        "3as\3as_ships\isd\model\isd_wall_piece_round.p3d",
        "3as\3as_structures2\bridge\3as_bridge.p3d",
        "3as\3as_structures2\bridge\3as_bridge_ramp.p3d",
        "3as\3as_structures2\bridge\3as_bridge_ramp_connector.p3d",
        "3as\3as_structures2\civilianstructures\models\3as_gas_station_pavillion.p3d",
        "3as\3as_structures2\genericfob\model\3as_fobbuilding2sa.p3d",
        "3as\3as_structures2\genericfob\model\3as_fobbuilding2sb.p3d",
        "3as\3as_structures2\genericfob\model\3as_fobbuilding2sc.p3d",
        "3as\3as_structures2\genericfob\model\3as_fobwall1l.p3d",
        "3as\3as_structures2\genericfob\model\3as_fobwall1pillar.p3d",
        "3as\3as_structures2\genericfob\model\3as_fobwall1s.p3d",
        "3as\3as_structures2\hbarriers\models\3as_hbarricade.p3d",
        "3as\3as_structures2\hbarriers\models\3as_hbarrier_1.p3d",
        "3as\3as_structures2\hbarriers\models\3as_hbarrier_3.p3d",
        "3as\3as_structures2\hbarriers\models\3as_hbarrier_5.p3d",
        "3as\3as_structures2\hbarriers\models\3as_hbarrier_big.p3d",
        "3as\3as_structures2\hbarriers\models\3as_hbarrier_big4.p3d",
        "3as\3as_structures2\hbarriers\models\3as_hbarrier_big6.p3d",
        "3as\3as_structures2\hbarriers\models\3as_hbarrier_ramp.p3d",
        "3as\3as_structures2\hbarriers\models\3as_hbarrier_tower.p3d",
        "3as\3as_structures2\hbarriers\models\3as_hbarrierwall_4.p3d",
        "3as\3as_structures2\hbarriers\models\3as_hbarrierwall_4r.p3d",
        "3as\3as_structures2\hbarriers\models\3as_hbarrierwall_6.p3d",
        "3as\3as_structures2\hbarriers\models\3as_hbarrierwall_corner.p3d",
        "3as\3as_structures2\hbarriers\models\3as_hbarrierwall_corner3.p3d",
        "3as\3as_structures2\hbarriers\models\3as_hbarrierwall_corridorwalk.p3d",
        "3as\3as_structures2\marketplace\models\3as_vendor_table.p3d",
        "3as\3as_structures2\marketplace\models\3as_vendor_table_blue.p3d",
        "3as\3as_structures2\marketplace\models\3as_vendor_table_full.p3d",
        "3as\3as_structures2\marketplace\models\3as_vendor_table_full_blue.p3d",
        "3as\3as_structures2\marketplace\models\3as_vendor_table_full_green.p3d",
        "3as\3as_structures2\marketplace\models\3as_vendor_table_full_red.p3d",
        "3as\3as_structures\barricades\barricade3.p3d",
        "3as\3as_structures\catwalk\catwalk90.p3d",
        "3as\3as_structures\catwalk\catwalkend.p3d",
        "3as\3as_structures\catwalk\catwalkmediumplatform.p3d",
        "3as\3as_structures\catwalk\catwalksmallplatform.p3d",
        "3as\3as_structures\catwalk\catwalkstair.p3d",
        "3as\3as_structures\catwalk\catwalkt.p3d",
        "3as\3as_structures\catwalk\catwalkt_extended.p3d",
        "3as\3as_structures\catwalk\catwalstraight1.p3d",
        "3as\3as_structures\city\walls\city_wall.p3d",
        "3as\3as_structures\fob\3as_cis_wall_platform_large_hanging_v2.p3d",
        "3as\3as_structures\fob\fob_door.p3d",
        "3as\3as_structures\fob\light.p3d",
        "3as\3as_structures\interiors\platform_1x2.p3d",
        "3as\3as_structures\interiors\platform_1x3.p3d",
        "3as\3as_structures\interiors\venator_door_static.p3d",
        "3as\3as_structures\lights\3as_fob_light_imp.p3d",
        "3as\3as_structures\lights\3as_light_s_dome.p3d",
        "3as\3as_structures\lights\3as_light_s_gar.p3d",
        "3as\3as_structures\lights\3as_light_s_imp.p3d",
        "3as\3as_structures\lights\3as_light_s_small.p3d",
        "3as\3as_structures\lights\3as_light_s_tall.p3d",
        "3as\3as_structures\modularplatforms\modularplatformstraight.p3d",
        "3as\prop_naboo\model\3as_naboo_light.p3d",
        "3as\prop_naboo\model\3as_naboo_wall_light.p3d",
        "3as\prop_orto_plut\interiors\model\3as_orto_command_base.p3d",
        "3as\prop_orto_plut\interiors\model\3as_orto_hangar.p3d",
        "3as\prop_orto_plut\interiors\model\3as_orto_hangar_door.p3d",
        "3as\prop_orto_plut\interiors\model\3as_orto_room_small.p3d",
        "3as\prop_sullust\models\catwalks\3as_sullust_2x2_catwalk.p3d",
        "3as\prop_sullust\models\catwalks\3as_sullust_4x01_catwalk_support.p3d",
        "3as\prop_sullust\models\catwalks\3as_sullust_4x01_catwalk_support_cliff.p3d",
        "3as\prop_sullust\models\catwalks\3as_sullust_4x12_catwalk.p3d",
        "3as\prop_sullust\models\catwalks\3as_sullust_4x12_catwalk_detailed.p3d",
        "3as\prop_sullust\models\catwalks\3as_sullust_4x2_catwalk.p3d",
        "3as\prop_sullust\models\catwalks\3as_sullust_4x4_catwalk.p3d",
        "3as\prop_sullust\models\catwalks\3as_sullust_4x4_catwalk_45.p3d",
        "3as\prop_sullust\models\catwalks\3as_sullust_4x4_catwalk_45_detailed.p3d",
        "3as\prop_sullust\models\catwalks\3as_sullust_4x4_catwalk_90.p3d",
        "3as\prop_sullust\models\catwalks\3as_sullust_4x4_catwalk_90_grill.p3d",
        "3as\prop_sullust\models\catwalks\3as_sullust_4x4_catwalk_detailed.p3d",
        "3as\prop_sullust\models\catwalks\3as_sullust_4x4_catwalk_grill.p3d",
        "3as\prop_sullust\models\catwalks\3as_sullust_4x4_catwalk_stairs.p3d",
        "3as\prop_sullust\models\catwalks\3as_sullust_4x4_support.p3d",
        "3as\prop_sullust\models\catwalks\3as_sullust_4x8_catwalk.p3d",
        "3as\prop_sullust\models\catwalks\3as_sullust_4x8_catwalk_detailed.p3d",
        "3as\prop_sullust\models\extras\3as_sullust_gate.p3d",
        "3as\prop_sullust\models\extras\3as_sullust_gate_s.p3d",
        "3as\prop_sullust\models\extras\3as_sullust_miner.p3d",
        "3as\prop_sullust\models\factory\3as_sullust_cart.p3d",
        "3as\prop_sullust\models\factory\3as_sullust_cart_long.p3d",
        "3as\prop_sullust\models\factory\3as_sullust_con.p3d",
        "3as\prop_sullust\models\factory\3as_sullust_con_90.p3d",
        "3as\prop_sullust\models\factory\3as_sullust_con_chute.p3d",
        "3as\prop_sullust\models\factory\3as_sullust_con_long.p3d",
        "3as\prop_sullust\models\factory\3as_sullust_con_stand.p3d",
        "3as\prop_sullust\models\factory\3as_sullust_crane.p3d",
        "3as\prop_sullust\models\factory\3as_sullust_factory_archway.p3d",
        "3as\prop_sullust\models\factory\3as_sullust_factory_arm.p3d",
        "3as\prop_sullust\models\factory\3as_sullust_factory_arm_1.p3d",
        "3as\prop_sullust\models\factory\3as_sullust_factory_grate_floor.p3d",
        "3as\prop_sullust\models\factory\3as_sullust_factory_light_green.p3d",
        "3as\prop_sullust\models\factory\3as_sullust_factory_light_red.p3d",
        "3as\prop_sullust\models\factory\3as_sullust_factory_light_white.p3d",
        "3as\prop_sullust\models\factory\3as_sullust_factory_light_yellow.p3d",
        "3as\prop_sullust\models\factory\3as_sullust_factory_machinery.p3d",
        "3as\prop_sullust\models\factory\3as_sullust_factory_machinery_1.p3d",
        "3as\prop_sullust\models\factory\3as_sullust_factory_machinery_2.p3d",
        "3as\prop_sullust\models\factory\3as_sullust_factory_tower.p3d",
        "3as\prop_sullust\models\factory\3as_sullust_factory_tower_1.p3d",
        "3as\prop_sullust\models\factory\3as_sullust_fan.p3d",
        "3as\prop_sullust\models\factory\3as_sullust_frame_l.p3d",
        "3as\prop_sullust\models\factory\3as_sullust_frame_s.p3d",
        "3as\prop_sullust\models\factory\3as_sullust_skip.p3d",
        "3as\prop_sullust\models\factory\3as_sullust_skip_full.p3d",
        "3as\prop_sullust\models\lava\3as_lava_tile_10x10.p3d",
        "3as\prop_sullust\models\lava\3as_lava_tile_25x25.p3d",
        "3as\prop_sullust\models\lava\3as_lava_tile_5x5.p3d",
        "3as\prop_sullust\models\platforms\3as_sullust_fuel_platform_large.p3d",
        "3as\prop_sullust\models\platforms\3as_sullust_fuel_platform_small.p3d",
        "3as\prop_sullust\models\platforms\3as_sullust_fuel_platform_small_des.p3d",
        "3as\prop_sullust\models\platforms\sullust_platform_large.p3d",
        "3as\prop_sullust\models\platforms\sullust_platform_large_end.p3d",
        "3as\prop_sullust\models\platforms\sullust_platform_large_pillar.p3d",
        "3as\prop_sullust\models\platforms\sullust_platform_large_ramp.p3d",
        "3as\prop_sullust\models\platforms\sullust_platform_small.p3d",
        "3as\prop_sullust\models\platforms\sullust_platform_small_arrow.p3d",
        "3as\prop_sullust\models\platforms\sullust_platform_small_end.p3d",
        "3as\prop_sullust\models\platforms\sullust_platform_small_pillar.p3d",
        "3as\prop_sullust\models\platforms\sullust_platform_small_strut.p3d",
        "3as\prop_sullust\models\platforms\sullust_platform_strut.p3d",
        "3as\prop_sullust\models\platforms\sullust_platform_wedge.p3d",
        "3as\prop_sullust\models\platforms\sullust_platform_wedge_ramp.p3d",
        "3as\prop_sullust\models\railings\sullust_fence.p3d",
        "3as\prop_sullust\models\railings\sullust_railing_10.p3d",
        "3as\prop_sullust\models\railings\sullust_railing_35.p3d",
        "3as\prop_sullust\models\railings\sullust_railing_5.p3d",
        "3as\prop_sullust\models\vents\3as_sullust_vent_1_large.p3d",
        "3as\prop_sullust\models\vents\3as_sullust_vent_1_small.p3d",
        "3as\prop_sullust\models\vents\3as_sullust_vent_2_large.p3d",
        "3as\prop_sullust\models\vents\3as_sullust_vent_steam.p3d",
        "3as\prop_tatooine\buildings\model\3as_tatooine_moistureevaporator.p3d",
        "3as\prop_tatooine\props\model\3as_tatooine_generator.p3d",
        "3as\prop_tatooine\shade\model\shade1blue.p3d",
        "3as\prop_tatooine\shade\model\shade1brown.p3d",
        "3as\prop_tatooine\shade\model\shade1red.p3d",
        "3as\prop_tatooine\shade\model\shade2blue.p3d",
        "3as\prop_tatooine\shade\model\shade2brown.p3d",
        "3as\prop_tatooine\shade\model\shade2red.p3d",
        "3as\prop_tatooine\shade\model\shade3blue.p3d",
        "3as\prop_tatooine\shade\model\shade4blue.p3d",
        "3as\prop_tatooine\shade\model\shade5blue.p3d",
        "3as\prop_tatooine\shade\model\shade5brown.p3d",
        "3as\prop_tatooine\shade\model\shade5red.p3d",
        "3as\prop_tatooine\shade\model\shade6blue.p3d",
        "3as\prop_tatooine\shade\model\shade6brown.p3d",
        "3as\prop_tatooine\shade\model\shade6yellow.p3d",
        "a3\map_altis\data\water\test_ad_quarry01.p3d",
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_shredder_f.p3d"
    ];

    ALIVE_militaryBuildingTypes = ALIVE_militaryBuildingTypes + [
        "3as\3as_imperial\model\3as_imperial_barrack.p3d",
        "3as\3as_imperial\model\3as_imperial_fuel_pod.p3d",
        "3as\3as_imperial\model\3as_imperial_tower.p3d",
        "3as\3as_imperial\model\bunker\3as_imp_bunker_entry.p3d",
        "3as\3as_imperial\model\turbotower\3as_imp_turbo_tower_r.p3d",
        "3as\3as_ships\venator\left_hangar.p3d",
        "3as\3as_structures2\genericfob\model\3as_fobbuilding1g.p3d",
        "3as\3as_structures2\genericfob\model\3as_fobbuilding1la.p3d",
        "3as\3as_structures2\genericfob\model\3as_fobbuilding1lb.p3d",
        "3as\3as_structures2\genericfob\model\3as_fobbuilding1lc.p3d",
        "3as\3as_structures2\genericfob\model\3as_fobbuilding1ma.p3d",
        "3as\3as_structures2\genericfob\model\3as_fobbuilding1mb.p3d",
        "3as\3as_structures2\genericfob\model\3as_fobbuilding1mc.p3d",
        "3as\3as_structures2\genericfob\model\3as_fobbuilding1sa.p3d",
        "3as\3as_structures2\genericfob\model\3as_fobbuilding1sb.p3d",
        "3as\3as_structures2\genericfob\model\3as_fobbuilding2la.p3d",
        "3as\3as_structures2\genericfob\model\3as_fobbuilding2lb.p3d",
        "3as\3as_structures2\genericfob\model\3as_fobbuilding2lc.p3d",
        "3as\3as_structures2\genericfob\model\3as_fobbuilding2ma.p3d",
        "3as\3as_structures2\genericfob\model\3as_fobbuilding2mb.p3d",
        "3as\3as_structures2\genericfob\model\3as_fobbuilding2mc.p3d",
        "3as\3as_structures2\genericfob\model\3as_guardshack.p3d",
        "3as\3as_structures2\hbarriers\models\3as_hbarrier_bunker.p3d"
    ];

    ALIVE_militaryParkingBuildingTypes = ALIVE_militaryParkingBuildingTypes + [
        "3as\3as_ships\venator\left_hangar.p3d",
        "3as\3as_structures2\genericfob\model\3as_fobbuilding2la.p3d",
        "3as\3as_structures2\genericfob\model\3as_fobbuilding2lb.p3d",
        "3as\3as_structures2\genericfob\model\3as_fobbuilding2mb.p3d",
        "3as\3as_structures2\genericfob\model\3as_fobbuilding2mc.p3d"
    ];

    ALIVE_militarySupplyBuildingTypes = ALIVE_militarySupplyBuildingTypes + [
        "3as\3as_imperial\model\3as_imperial_barrack.p3d",
        "3as\3as_structures2\genericfob\model\3as_fobbuilding1g.p3d",
        "3as\3as_structures2\genericfob\model\3as_fobbuilding1mb.p3d",
        "3as\3as_structures2\genericfob\model\3as_fobbuilding1mc.p3d",
        "3as\3as_structures2\genericfob\model\3as_fobbuilding2lc.p3d",
        "3as\3as_structures2\genericfob\model\3as_fobbuilding2ma.p3d"
    ];

    ALIVE_militaryHQBuildingTypes = ALIVE_militaryHQBuildingTypes + [
        "3as\3as_imperial\model\3as_imperial_barrack.p3d",
        "3as\3as_structures2\genericfob\model\3as_fobbuilding1g.p3d",
        "3as\3as_structures2\genericfob\model\3as_fobbuilding1la.p3d",
        "3as\3as_structures2\genericfob\model\3as_fobbuilding1lb.p3d",
        "3as\3as_structures2\genericfob\model\3as_fobbuilding1lc.p3d",
        "3as\3as_structures2\genericfob\model\3as_fobbuilding2la.p3d",
        "3as\3as_structures2\genericfob\model\3as_fobbuilding2ma.p3d"
    ];

    ALIVE_militaryFieldworkBuildingTypes = ALIVE_militaryFieldworkBuildingTypes + [
        "3as\3as_imperial\model\bunker\3as_imp_bunker_entry.p3d"
    ];

    ALiVE_HeliBuildingTypes = ALiVE_HeliBuildingTypes + [
        "3as\3as_structures\landingpads\pad_imp.p3d",
        "3as\3as_structures\landingpads\pad_reb.p3d"
    ];

    ALIVE_militaryHeliBuildingTypes = ALIVE_militaryHeliBuildingTypes + [
        "3as\3as_structures\landingpads\pad_imp.p3d",
        "3as\3as_structures\landingpads\pad_reb.p3d"
    ];

    ALIVE_civilianPowerBuildingTypes = ALIVE_civilianPowerBuildingTypes + [
        "3as\3as_props\generators\models\3as_generator_imp.p3d"
    ];

    ALIVE_civilianCommsBuildingTypes = ALIVE_civilianCommsBuildingTypes + [
        "3as\3as_imperial\model\turbotower\3as_imp_turbo_tower_r.p3d"
    ];

    ALIVE_civilianFuelBuildingTypes = ALIVE_civilianFuelBuildingTypes + [
        "3as\3as_imperial\model\3as_imperial_fuel_pod.p3d"
    ];

    ALIVE_civilianConstructionBuildingTypes = ALIVE_civilianConstructionBuildingTypes + [
        "a3\structures_f_exp\industrial\sugarcanefactory_01\scf_01_condenser_f.p3d"
    ];

};
