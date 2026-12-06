// Town tasks (ALiVE_fnc_civTask): what a town's civilians can ask players to bring in.
//
// The server reads missionConfigFile >> "CfgALiVECivilianTasks" first, then this one, so a mission class with the
// same name replaces the class below and a new name adds one. The class is left open, so a mod can add its own.
//
// Each class:
//   cfgPatchesName - the entry is left out when this addon is not loaded ("" = always in)
//   factions[]     - civilian factions whose towns ask for it (empty = any)
//   weight         - its chance against the other entries a town can ask for
//   title, offer   - a short title, and what the civilian says ($STR_ keys or plain text); offer takes %1 = count
//   items[]        - the classes that count, in any mix, in one box
//   count          - how many in all
//   reward         - hostility taken off that town for the players' side
//   timeLimit      - seconds before an unfinished task lapses (0 = never)
//   kind           - "deliver" (default), "repair" or "build"
//   targets[]      - repair and build: classes that count as the town's well (or other structure)
//   models[]       - repair and build: parts of a model's file name that count too, for the map's own objects,
//                    which often have no class
//   build[]        - build: {class, cfgPatchesName} pairs, tried in order; the first whose addon is loaded is placed
//
// A repair task is offered only in a town with a standing well, and mends it at the hand-in if it is damaged. A build
// task is offered only in a town with none standing and a clear spot for one, away from roads and military objectives;
// the hand-in places it there. Should the spot be taken by then, the items are still taken at half the reward.
//
// An entry asking for any of the module's Humanitarian Items (its water and rations) is left out, with one line in the
// server's log: Hand Over Crate takes those, so the same box would pay twice.
// The ACE classes stand in the lists beside the vanilla ones: with ACE medical a first aid kit in a box is often one
// of these, and any class in the list counts.

class CfgALiVECivilianTasks {
    class MedicalSupplies {
        cfgPatchesName = "";
        factions[] = {};
        weight = 1;
        title = "$STR_ALIVE_CIV_TASK_MEDICAL_TITLE";
        offer = "$STR_ALIVE_CIV_TASK_MEDICAL_OFFER";
        items[] = {"FirstAidKit", "ACE_fieldDressing", "ACE_elasticBandage", "ACE_packingBandage", "ACE_quikclot"};
        count = 6;
        reward = 15;
        timeLimit = 3600;
    };
    class ClinicKit {
        cfgPatchesName = "";
        factions[] = {};
        weight = 1;
        title = "$STR_ALIVE_CIV_TASK_CLINIC_TITLE";
        offer = "$STR_ALIVE_CIV_TASK_CLINIC_OFFER";
        items[] = {"Medikit", "ACE_surgicalKit", "ACE_personalAidKit"};
        count = 1;
        reward = 15;
        timeLimit = 3600;
    };
    class RepairTools {
        cfgPatchesName = "";
        factions[] = {};
        weight = 1;
        title = "$STR_ALIVE_CIV_TASK_TOOLS_TITLE";
        offer = "$STR_ALIVE_CIV_TASK_TOOLS_OFFER";
        items[] = {"ToolKit"};
        count = 2;
        reward = 15;
        timeLimit = 3600;
    };
    class RepairWell {
        kind = "repair";
        cfgPatchesName = "";
        factions[] = {};
        weight = 1;
        title = "$STR_ALIVE_CIV_TASK_TOOLS_TITLE";
        offer = "$STR_ALIVE_CIV_TASK_REPAIR_OFFER";
        items[] = {"ToolKit"};
        count = 2;
        reward = 25;
        timeLimit = 3600;
        targets[] = {"Land_StoneWell_01_F", "Land_ConcreteWell_01_F", "Land_ConcreteWell_02_F", "Land_Misc_Well_C_EP1", "Land_Misc_Well_L_EP1"};
        models[] = {"stonewell", "concretewell", "misc_well_", "lib_well", "ww2_well", "vill_well", "opxmisc\well.p3d"};
    };
    class VillageWell {
        kind = "build";
        cfgPatchesName = "";
        factions[] = {};
        weight = 1;
        title = "$STR_ALIVE_CIV_TASK_TOOLS_TITLE";
        offer = "$STR_ALIVE_CIV_TASK_BUILD_OFFER";
        items[] = {"ToolKit"};
        count = 3;
        reward = 30;
        timeLimit = 3600;
        targets[] = {"Land_StoneWell_01_F", "Land_ConcreteWell_01_F", "Land_ConcreteWell_02_F", "Land_Misc_Well_C_EP1", "Land_Misc_Well_L_EP1"};
        models[] = {"stonewell", "concretewell", "misc_well_", "lib_well", "ww2_well", "vill_well", "opxmisc\well.p3d"};
        build[] = {{"Land_Misc_Well_C_EP1", ""}, {"Land_StoneWell_01_F", ""}, {"Land_ConcreteWell_01_F", ""}};
    };
};
