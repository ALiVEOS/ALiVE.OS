// Mods known to interfere with ALiVE, read by ALiVE_fnc_modConflicts.
//
// One class per mod:
//   name        - shown to players and admins
//   patches[]   - CfgPatches classes; any one loaded means the mod is loaded
//   missionVar  - a variable a mission-script version of the mod sets ("" when it has none)
//   effect      - what it does to ALiVE
//   handling    - what Guard does about it ("" when the mod gives no way to leave ALiVE's AI out)
//   groupVars[] - set true on each group ALiVE makes, under Guard
//   unitVars[]  - set true on each unit ALiVE makes, under Guard
//   unitVarsWithBehaviour[] - set true on each unit only while ALiVE's own Soldier Behaviour is on
//   vehicleVars[] - set true on each vehicle ALiVE makes or crews, under Guard (optional)
//   integrates  - 1 when the Integrate setting hands ALiVE's profiled groups to the mod (ALiVE_fnc_lambs)
//   integrateHandling - what Integrate does about it
// The variables are each mod's own documented opt-outs, set public so they hold on a headless client.
class CfgALiVEModConflicts {
    class LAMBS_Danger {
        name = "LAMBS Danger";
        patches[] = {"lambs_danger"};
        missionVar = "";
        effect = "its group tactics (flanking, assaulting, hiding from vehicles) move ALiVE's groups off the orders their commander gave them";
        handling = "LAMBS group tactics are turned off for ALiVE's groups; each soldier keeps his own LAMBS reactions, unless ALiVE's Soldier Behaviour is on";
        groupVars[] = {"lambs_danger_disableGroupAI"};
        unitVars[] = {};
        unitVarsWithBehaviour[] = {"lambs_danger_disableAI"};
        integrates = 1;
        integrateHandling = "LAMBS fights ALiVE's ground groups with its tactics, tasks and radio, while ALiVE's commanders keep the orders, reserves, artillery and intelligence; aircraft, boats and artillery crews stay under Guard";
    };
    class VCOM_AI {
        name = "VCOM AI";
        patches[] = {"VCOM_AI"};
        missionVar = "Vcm_ActivateAI";
        effect = "it takes over the movement, formations and skills of ALiVE's groups";
        handling = "VCOM is switched off for ALiVE's groups and soldiers";
        groupVars[] = {"Vcm_Disable"};
        // VCOM reads its calls for help off each soldier, not the group, so the soldiers carry it too
        unitVars[] = {"Vcm_Disable"};
        unitVarsWithBehaviour[] = {};
    };
    class ASR_AI3 {
        name = "ASR AI3";
        patches[] = {"asr_ai3_main"};
        missionVar = "";
        effect = "it sets the skills and reactions of ALiVE's soldiers, over the AI Skill module's settings";
        handling = "ALiVE's soldiers are left out of ASR AI3";
        groupVars[] = {};
        unitVars[] = {"asr_ai_exclude"};
        unitVarsWithBehaviour[] = {};
    };
    class A3_Command {
        name = "A3 Command";
        patches[] = {"A3C_CORE"};
        missionVar = "";
        effect = "it treats the AI groups of any side no player is fighting (every group, with no players in) as a player's own: they stop attacking on their own and never flee, their other AI mods are turned off, and on a dedicated server they are taken back off a headless client";
        handling = "ALiVE's groups are left out of A3 Command, which also keeps them off its command map; a group a player leads stays A3 Command's";
        groupVars[] = {"A3C_HC_BLACKLIST"};
        unitVars[] = {};
        unitVarsWithBehaviour[] = {};
    };
    class BHL_AI {
        name = "BHL AI";
        patches[] = {"BHL_AI"};
        missionVar = "";
        effect = "it takes over the landing of AI helicopters with a Transport Unload, Get Out or Land waypoint, ALiVE's included. ALiVE's resupply helicopters land as usual";
        handling = "";
        groupVars[] = {};
        unitVars[] = {};
        unitVarsWithBehaviour[] = {};
    };
    class DCO_SoldierFSM {
        name = "DCO Soldier FSM";
        patches[] = {"soldierFSM"};
        missionVar = "";
        effect = "it takes over how ALiVE's soldiers react in a fight (dodging, hunting, hunkering down, surrendering) and moves ALiVE's groups to the machine it runs on";
        handling = "ALiVE's groups and soldiers are left out of DCO Soldier FSM";
        // its init, group hand-over (setGroupOwner) and battlefield scans all skip a group or unit carrying it
        groupVars[] = {"SFSM_Excluded"};
        unitVars[] = {"SFSM_Excluded"};
        unitVarsWithBehaviour[] = {};
    };
    class Drongos_AirOps {
        name = "Drongo's Air Operations";
        patches[] = {"DrongosAirOps"};
        missionVar = "";
        effect = "it takes ALiVE's aircraft for its own patrols and air strikes";
        handling = "ALiVE's groups are left out of Drongo's Air Operations";
        groupVars[] = {"daoExclude"};
        unitVars[] = {};
        unitVarsWithBehaviour[] = {};
    };
    class Drongos_AIFireSupport {
        name = "Drongo's AI Fire Support";
        patches[] = {"DrongosAIfireSupport"};
        missionVar = "";
        effect = "it uses ALiVE's artillery and aircraft for its own fire missions";
        handling = "ALiVE's groups are left out of Drongo's AI Fire Support";
        groupVars[] = {"dafsExclude"};
        unitVars[] = {};
        unitVarsWithBehaviour[] = {};
    };
    class Drongos_CommandEnhancement {
        name = "Drongo's Command Enhancement";
        patches[] = {"DrongosCommandEnhancement"};
        missionVar = "";
        effect = "it lists ALiVE's groups on its command tablet, so players can give them orders";
        handling = "ALiVE's groups are left out of Drongo's Command Enhancement and off its tablet; a group a player leads stays the player's";
        groupVars[] = {"dceExclude"};
        unitVars[] = {};
        unitVarsWithBehaviour[] = {};
    };
    class AI_HeliDecelerate {
        name = "AI Helicopter Decelerate No Climbing";
        patches[] = {"AHDNC_main"};
        missionVar = "";
        effect = "it changes how AI helicopters slow down before landing, ALiVE's transport and resupply helicopters included";
        handling = "";
        groupVars[] = {};
        unitVars[] = {};
        unitVarsWithBehaviour[] = {};
    };
    class DLRP {
        name = "Dismount Loop & Run Over Prevention System";
        patches[] = {"DPS_Main"};
        missionVar = "";
        effect = "it decides when the crews and passengers of ALiVE's ground vehicles get in and out, and turns LAMBS group tactics off and on for the groups it manages";
        handling = "ALiVE's soldiers and vehicles are left out of Dismount Loop & Run Over Prevention System";
        groupVars[] = {};
        // read on each soldier and on the vehicle
        unitVars[] = {"DPS_Excluded"};
        unitVarsWithBehaviour[] = {};
        vehicleVars[] = {"DPS_Excluded"};
    };
    class HBQ_AdvancedDriving {
        name = "HBQ Advanced Driving AI";
        patches[] = {"hbq_advanced_driving_ai"};
        missionVar = "";
        effect = "it drives ALiVE's ground vehicles, and its unstuck routine can move or delete one (crew included) without ALiVE's profile system knowing";
        handling = "ALiVE's vehicles are left out of HBQ Advanced Driving AI";
        groupVars[] = {};
        unitVars[] = {};
        unitVarsWithBehaviour[] = {};
        // stops every loop it runs on that vehicle; the mod has no switch for its unstuck routine alone
        vehicleVars[] = {"HBQAD_Disable"};
    };
    class Drongos_MapPopulation {
        name = "Drongo's Map Population";
        patches[] = {"DrongosMapPopulation"};
        missionVar = "";
        effect = "its Caching module hides ALiVE's groups, switches off their AI and can stop their simulation, and its Info Share module passes contacts between them";
        handling = "ALiVE's groups are left out of Drongo's Map Population caching and info sharing";
        // read in Scripts\Caching\CheckGroup.sqf and Scripts\InfoShare\Start.sqf
        groupVars[] = {"dmpCacheExclude", "dmpInfoShareExclude"};
        unitVars[] = {};
        unitVarsWithBehaviour[] = {};
    };
    class LAFS {
        name = "Light AI Fire Support";
        patches[] = {"LAFS_patches"};
        missionVar = "";
        effect = "it takes ALiVE's artillery, mortar and spotter groups as its own fire support";
        handling = "ALiVE's groups are left out of Light AI Fire Support";
        // read in LightAIFireSupport\Scripts\Scan\fn_groupScan.sqf (allGroups filter)
        groupVars[] = {"LAFS_var_ignoreGroup"};
        unitVars[] = {};
        unitVarsWithBehaviour[] = {};
    };
    class bCombat {
        name = "bCombat";
        patches[] = {"bcombat"};
        missionVar = "";
        effect = "it replaces the danger behaviour of every soldier, ALiVE's included";
        handling = "";
        groupVars[] = {};
        unitVars[] = {};
        unitVarsWithBehaviour[] = {};
    };
    class TPW_MODS {
        name = "TPW MODS";
        patches[] = {"TPW_MODS"};
        missionVar = "";
        effect = "it adds its own civilians, traffic and fights next to ALiVE's, and puts hit and damage handlers on every soldier near the player";
        handling = "";
        groupVars[] = {};
        unitVars[] = {};
        unitVarsWithBehaviour[] = {};
    };
    class Immortal_AIPathfinder {
        name = "Immortal's AI Pathfinder Improvement";
        patches[] = {"AIPathfinderImprovement"};
        missionVar = "";
        effect = "it gives detour moves to every AI soldier on foot with a move or attack waypoint, ALiVE's included";
        handling = "";
        groupVars[] = {};
        unitVars[] = {};
        unitVarsWithBehaviour[] = {};
    };
    // Pinned Down: Feat of Arms is one mod of several parts, each its own addon. The three that order groups about
    // have a way out and go under Guard; the three that work on every soldier have none (the class below).
    class PinnedDown_FOA {
        name = "Pinned Down: Feat of Arms";
        patches[] = {"PD_Conductor", "PD_Cover_And_Concealment", "PD_Tracks_And_Boots"};
        missionVar = "";
        effect = "it sends ALiVE's groups to reinforce other groups on a waypoint of its own, moves their soldiers to cover and into buildings, and decides when the passengers of ALiVE's ground vehicles get out and back in";
        handling = "ALiVE's groups are left out of its Conductor and its Cover and Concealment, and ALiVE's vehicles out of its Tracks and Boots";
        // PDCO_noConductorControl: read in pd_conductor\functions\dispatch\fn_inspectGroupOwnership.sqf, which every
        // support lease goes through. PDMT_exclusiveMovement: the "another mod owns this group's movement" flag read
        // in pd_cover_concealment\functions\fn_canUseCover.sqf, the one gate for every soldier Cover may move
        groupVars[] = {"PDCO_noConductorControl", "PDMT_exclusiveMovement"};
        unitVars[] = {};
        unitVarsWithBehaviour[] = {};
        // read in pd_tracks_and_boots\functions\fn_isEligibleVehicle.sqf (its vehicle scan)
        vehicleVars[] = {"PDTB_ignore"};
    };
    class PinnedDown_FOA_Soldiers {
        name = "Pinned Down: Feat of Arms (suppression, surrender and medical)";
        patches[] = {"PinnedDown", "mky_surrender_sameas_spe", "PD_MedicalSolution"};
        missionVar = "";
        effect = "it puts its own suppression and medical handlers on every soldier, ALiVE's included, lowers their aiming skills while they are under fire, and makes a fleeing group surrender, moving its soldiers into groups of its own";
        handling = "";
        groupVars[] = {};
        unitVars[] = {};
        unitVarsWithBehaviour[] = {};
    };
};

// Add-ons that change how easily soldiers are noticed. ALiVE's own setting for it (ALiVE_fnc_AIConcealment)
// leaves it to them.
// patch  - CfgPatches class of the part that does it
// runs[] - where that part works: "server", "hc" (headless client), "player" (a player's machine)
// switch - the add-on's own on/off variable, "" when it has none; unset = what counts while it has no value
// whom   - its variable for whom it covers, where 0 means players only; "" when it has none
class CfgALiVEFoliageMods {
    class RVC {
        name = "Realistic Vegetation Concealment";
        patch = "RVC";
        runs[] = {"server", "hc"};
        switch = "RVC_enabled";
        unset = 1;
        whom = "";
    };
    class HATG {
        name = "Hide Among The Grass";
        patch = "hatg_core";
        runs[] = {"player"};
        // it works only when the server has it too, and the server says so with this
        switch = "hatg_serverActivated";
        unset = 0;
        whom = "";
    };
    class RealGrass {
        name = "CoB RealGrass";
        patch = "cobrg_main";
        runs[] = {"server", "hc", "player"};
        switch = "cobrg_enabled";
        unset = 1;
        whom = "";
    };
    class ACSTG {
        name = "ACSTG AI Cannot See Through Grass";
        patch = "HIG_grassH";
        runs[] = {"player"};
        switch = "";
        unset = 1;
        whom = "";
    };
    class DynamicCamo {
        name = "Dynamic Camo System";
        patch = "DYNCAS_core";
        runs[] = {"server"};
        switch = "DYNCAS_enabled";
        unset = 1;
        whom = "DYNCAS_targetList";
    };
    class RealEngine {
        name = "Real Engine";
        patch = "real_camosystem";
        runs[] = {"server", "hc"};
        switch = "";
        unset = 1;
        whom = "";
    };
    class TFL_DynamicConcealment {
        name = "TFL - Dynamic Concealment";
        patch = "tfl_camo";
        runs[] = {"server", "hc", "player"};
        switch = "TFL_camo_enabled";
        unset = 1;
        whom = "";
    };
};
