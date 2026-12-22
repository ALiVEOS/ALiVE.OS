// One task type per C2ISTAR task, showing Arma's own icon for that kind of task (the same one as its map
// pin), so the task list and the on-screen task pin tint it by task state like Arma's own types. The
// icons are the game's, not copies. Used by ALiVE_fnc_taskHandlerClient (setSimpleTaskType) when the
// player has ALiVE pins on in Map pins and markers.
class CfgTaskTypes
{
    class alive_pin_aiddelivery
    {
        displayName = "$STR_ALIVE_NAME_AID_DELIVERY";
        icon = "\A3\ui_f\data\map\vehicleicons\iconparachute_ca.paa";
        icon3D = "\A3\ui_f\data\map\vehicleicons\iconparachute_ca.paa";
    };
    class alive_pin_medicaloutreach
    {
        displayName = "$STR_ALIVE_NAME_MEDICAL_OUTREACH";
        icon = "\A3\ui_f\data\igui\cfg\simpleTasks\types\heal_ca.paa";
        icon3D = "\A3\ui_f\data\igui\cfg\simpleTasks\types\heal_ca.paa";
    };
    class alive_pin_marketreopening
    {
        displayName = "$STR_ALIVE_NAME_MARKET_REOPENING";
        icon = "\A3\ui_f\data\igui\cfg\simpleTasks\types\container_ca.paa";
        icon3D = "\A3\ui_f\data\igui\cfg\simpleTasks\types\container_ca.paa";
    };
    class alive_pin_securecommunityevent
    {
        displayName = "$STR_ALIVE_NAME_SECURE_COMMUNITY_EVENT";
        icon = "\A3\ui_f\data\igui\cfg\simpleTasks\types\meet_ca.paa";
        icon3D = "\A3\ui_f\data\igui\cfg\simpleTasks\types\meet_ca.paa";
    };
    class alive_pin_meetlocalleader
    {
        displayName = "$STR_ALIVE_NAME_MEET_LOCAL_LEADER";
        icon = "\A3\ui_f\data\igui\cfg\simpleTasks\types\talk_ca.paa";
        icon3D = "\A3\ui_f\data\igui\cfg\simpleTasks\types\talk_ca.paa";
    };
    class alive_pin_repaircriticalservice
    {
        displayName = "$STR_ALIVE_NAME_REPAIR_CRITICAL_SERVICE";
        icon = "\A3\ui_f\data\igui\cfg\simpleTasks\types\repair_ca.paa";
        icon3D = "\A3\ui_f\data\igui\cfg\simpleTasks\types\repair_ca.paa";
    };
    class alive_pin_checkpointpartnership
    {
        displayName = "$STR_ALIVE_NAME_CHECKPOINT_PARTNERSHIP";
        icon = "\A3\ui_f\data\igui\cfg\simpleTasks\types\documents_ca.paa";
        icon3D = "\A3\ui_f\data\igui\cfg\simpleTasks\types\documents_ca.paa";
    };
    class alive_pin_civassault
    {
        displayName = "$STR_ALIVE_NAME_CIVILIAN_ASSAULT";
        icon = "\A3\ui_f\data\igui\cfg\simpleTasks\types\danger_ca.paa";
        icon3D = "\A3\ui_f\data\igui\cfg\simpleTasks\types\danger_ca.paa";
    };
    class alive_pin_informantexfiltration
    {
        displayName = "$STR_ALIVE_NAME_INFORMANT_EXFILTRATION";
        icon = "\A3\ui_f\data\igui\cfg\simpleTasks\types\exit_ca.paa";
        icon3D = "\A3\ui_f\data\igui\cfg\simpleTasks\types\exit_ca.paa";
    };
    class alive_pin_vipescort
    {
        displayName = "$STR_ALIVE_NAME_VIP_ESCORT";
        icon = "\A3\ui_f\data\map\vehicleicons\iconmancommander_ca.paa";
        icon3D = "\A3\ui_f\data\map\vehicleicons\iconmancommander_ca.paa";
    };
    class alive_pin_rescue
    {
        displayName = "$STR_ALIVE_NAME_RESCUE";
        icon = "\A3\ui_f\data\igui\cfg\simpleTasks\types\help_ca.paa";
        icon3D = "\A3\ui_f\data\igui\cfg\simpleTasks\types\help_ca.paa";
    };
    class alive_pin_csar
    {
        displayName = "$STR_ALIVE_NAME_COMBAT_SEARCH_AND_RESCUE";
        icon = "\A3\ui_f\data\igui\cfg\simpleTasks\types\heli_ca.paa";
        icon3D = "\A3\ui_f\data\igui\cfg\simpleTasks\types\heli_ca.paa";
    };
    class alive_pin_transportinsertion
    {
        displayName = "$STR_ALIVE_NAME_TRANSPORT_INSERTION";
        icon = "\A3\ui_f\data\igui\cfg\simpleTasks\types\land_ca.paa";
        icon3D = "\A3\ui_f\data\igui\cfg\simpleTasks\types\land_ca.paa";
    };
    class alive_pin_supplyconvoy
    {
        displayName = "$STR_ALIVE_NAME_SUPPLY_CONVOY";
        icon = "\A3\ui_f\data\igui\cfg\simpleTasks\types\truck_ca.paa";
        icon3D = "\A3\ui_f\data\igui\cfg\simpleTasks\types\truck_ca.paa";
    };
    class alive_pin_protectconvoy
    {
        displayName = "$STR_ALIVE_NAME_PROTECT_CONVOY";
        icon = "\A3\ui_f\data\map\vehicleicons\icontruck_ca.paa";
        icon3D = "\A3\ui_f\data\map\vehicleicons\icontruck_ca.paa";
    };
    class alive_pin_assassination
    {
        displayName = "$STR_ALIVE_NAME_ASSASSINATION";
        icon = "\A3\ui_f\data\igui\cfg\simpleTasks\types\kill_ca.paa";
        icon3D = "\A3\ui_f\data\igui\cfg\simpleTasks\types\kill_ca.paa";
    };
    class alive_pin_destroyvehicles
    {
        displayName = "$STR_ALIVE_NAME_DESTROY_VEHICLES";
        icon = "\A3\ui_f\data\igui\cfg\simpleTasks\types\destroy_ca.paa";
        icon3D = "\A3\ui_f\data\igui\cfg\simpleTasks\types\destroy_ca.paa";
    };
    class alive_pin_destroyinfantry
    {
        displayName = "$STR_ALIVE_NAME_DESTROY_INFANTRY";
        icon = "\A3\ui_f\data\igui\cfg\simpleTasks\types\rifle_ca.paa";
        icon3D = "\A3\ui_f\data\igui\cfg\simpleTasks\types\rifle_ca.paa";
    };
    class alive_pin_destroybuilding
    {
        displayName = "$STR_ALIVE_NAME_DESTROY_BUILDING";
        icon = "\A3\ui_f\data\igui\cfg\simpleTasks\types\mine_ca.paa";
        icon3D = "\A3\ui_f\data\igui\cfg\simpleTasks\types\mine_ca.paa";
    };
    class alive_pin_sabotagebuilding
    {
        displayName = "$STR_ALIVE_NAME_SABOTAGE_BUILDING";
        icon = "\A3\ui_f\data\map\vehicleicons\iconexplosivegp_ca.paa";
        icon3D = "\A3\ui_f\data\map\vehicleicons\iconexplosivegp_ca.paa";
    };
    class alive_pin_stopsaboteur
    {
        displayName = "$STR_ALIVE_NAME_STOP_THE_SABOTEUR";
        icon = "\A3\ui_f\data\map\vehicleicons\iconexplosivegp_ca.paa";
        icon3D = "\A3\ui_f\data\map\vehicleicons\iconexplosivegp_ca.paa";
    };
    class alive_pin_removeied
    {
        displayName = "$STR_ALIVE_NAME_REMOVE_IED";
        icon = "\A3\ui_f\data\igui\cfg\simpleTasks\types\search_ca.paa";
        icon3D = "\A3\ui_f\data\igui\cfg\simpleTasks\types\search_ca.paa";
    };
    class alive_pin_insurgencydestroyassets
    {
        displayName = "$STR_ALIVE_NAME_DESTROY_INSURGENT_ASSETS";
        icon = "\A3\ui_f\data\map\vehicleicons\iconcratewpns_ca.paa";
        icon3D = "\A3\ui_f\data\map\vehicleicons\iconcratewpns_ca.paa";
    };
    class alive_pin_insurgencypatrol
    {
        displayName = "$STR_ALIVE_NAME_INSURGENCY_PATROL";
        icon = "\A3\ui_f\data\igui\cfg\simpleTasks\types\walk_ca.paa";
        icon3D = "\A3\ui_f\data\igui\cfg\simpleTasks\types\walk_ca.paa";
    };
    class alive_pin_cas
    {
        displayName = "$STR_ALIVE_NAME_CLOSE_AIR_SUPPORT";
        icon = "\A3\ui_f\data\igui\cfg\simpleTasks\types\plane_ca.paa";
        icon3D = "\A3\ui_f\data\igui\cfg\simpleTasks\types\plane_ca.paa";
    };
    class alive_pin_sead
    {
        displayName = "$STR_ALIVE_NAME_SUPPRESS_AIR_DEFENCES";
        icon = "\A3\ui_f\data\igui\cfg\simpleTasks\types\target_ca.paa";
        icon3D = "\A3\ui_f\data\igui\cfg\simpleTasks\types\target_ca.paa";
    };
    class alive_pin_dca
    {
        displayName = "$STR_ALIVE_NAME_DEFENSIVE_COUNTER_AIR";
        icon = "\A3\ui_f\data\map\vehicleicons\iconstaticaa_ca.paa";
        icon3D = "\A3\ui_f\data\map\vehicleicons\iconstaticaa_ca.paa";
    };
    class alive_pin_oca
    {
        displayName = "$STR_ALIVE_NAME_OFFENSIVE_COUNTER_AIR";
        icon = "\A3\ui_f\data\igui\cfg\simpleTasks\types\takeoff_ca.paa";
        icon3D = "\A3\ui_f\data\igui\cfg\simpleTasks\types\takeoff_ca.paa";
    };
    class alive_pin_laze
    {
        displayName = "$STR_ALIVE_NAME_LAZE_TARGET";
        icon = "\A3\ui_f\data\igui\cfg\simpleTasks\types\navigate_ca.paa";
        icon3D = "\A3\ui_f\data\igui\cfg\simpleTasks\types\navigate_ca.paa";
    };
    class alive_pin_firemission
    {
        displayName = "$STR_ALIVE_NAME_FIRE_MISSION";
        icon = "\A3\ui_f\data\igui\cfg\simpleTasks\types\target_ca.paa";
        icon3D = "\A3\ui_f\data\igui\cfg\simpleTasks\types\target_ca.paa";
    };
    class alive_pin_reconobjective
    {
        displayName = "$STR_ALIVE_NAME_RECON_OBJECTIVE";
        icon = "\A3\ui_f\data\igui\cfg\simpleTasks\types\scout_ca.paa";
        icon3D = "\A3\ui_f\data\igui\cfg\simpleTasks\types\scout_ca.paa";
    };
    class alive_pin_wiretap
    {
        displayName = "$STR_ALIVE_NAME_WIRETAP";
        icon = "\A3\ui_f\data\igui\cfg\simpleTasks\types\listen_ca.paa";
        icon3D = "\A3\ui_f\data\igui\cfg\simpleTasks\types\listen_ca.paa";
    };
    class alive_pin_captureobjective
    {
        displayName = "$STR_ALIVE_NAME_CAPTURE_OBJECTIVE";
        icon = "\A3\ui_f\data\map\markers\military\objective_ca.paa";
        icon3D = "\A3\ui_f\data\map\markers\military\objective_ca.paa";
    };
    class alive_pin_milassault
    {
        displayName = "$STR_ALIVE_NAME_ASSAULT";
        icon = "\A3\ui_f\data\igui\cfg\simpleTasks\types\attack_ca.paa";
        icon3D = "\A3\ui_f\data\igui\cfg\simpleTasks\types\attack_ca.paa";
    };
    class alive_pin_mildefence
    {
        displayName = "$STR_ALIVE_NAME_DEFENCE";
        icon = "\A3\ui_f\data\igui\cfg\simpleTasks\types\defend_ca.paa";
        icon3D = "\A3\ui_f\data\igui\cfg\simpleTasks\types\defend_ca.paa";
    };
};
