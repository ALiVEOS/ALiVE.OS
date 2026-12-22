class CfgVehicles {
    class Logic;
    class Module_F : Logic
    {
        class AttributesBase { class Edit; class Combo; class ModuleDescription; };
    };
    class ModuleAliveBase : Module_F
    {
        class AttributesBase : AttributesBase { class ALiVE_ModuleSubTitle; };
        class ModuleDescription;
    };
        class ADDON : ModuleAliveBase
        {
                scope = 2;
                displayName = "$STR_ALIVE_ied";
                function = "ALIVE_fnc_iedInit";
                isGlobal = 2;
                isPersistent = 0;
                author = MODULE_AUTHOR;
                functionPriority = 130;
                icon = "x\alive\addons\mil_ied\icon_mil_ied.paa";
                picture = "x\alive\addons\mil_ied\icon_mil_ied.paa";
                class Attributes : AttributesBase
                {
                        // ---- General --------------------------------------------------------
                        class HDR_GENERAL : ALiVE_ModuleSubTitle { property = "ALiVE_mil_ied_HDR_GENERAL"; displayName = "$STR_ALIVE_HDR_GENERAL"; };
                        class debug : Combo
                        {
                                property = "ALiVE_mil_ied_debug"; displayName = "$STR_ALIVE_IED_DEBUG"; tooltip = "$STR_ALIVE_IED_DEBUG_COMMENT"; defaultValue = """0""";
                                class Values { class Yes { name="$STR_ALIVE_OPT_YES"; value=1; }; class No { name="$STR_ALIVE_OPT_NO"; value=0; default=1; }; };
                        };
                        class persistence : Combo
                        {
                                property = "ALiVE_mil_ied_persistence"; displayName = "$STR_ALIVE_IED_PERSISTENCE"; tooltip = "$STR_ALIVE_IED_PERSISTENCE_COMMENT"; defaultValue = """0""";
                                class Values { class Yes { name="$STR_ALIVE_OPT_YES"; value=1; }; class No { name="$STR_ALIVE_OPT_NO"; value=0; default=1; }; };
                        };
                        class taor : Edit { property = "ALiVE_mil_ied_taor"; displayName = "$STR_ALIVE_IED_TAOR"; tooltip = "$STR_ALIVE_IED_TAOR_COMMENT"; defaultValue = """"""; };
                        class blacklist : Edit { property = "ALiVE_mil_ied_blacklist"; displayName = "$STR_ALIVE_IED_BLACKLIST"; tooltip = "$STR_ALIVE_IED_BLACKLIST_COMMENT"; defaultValue = """"""; };
                        class AI_Triggerable : Combo
                        {
                                property = "ALiVE_mil_ied_AI_Triggerable"; displayName = "$STR_ALIVE_IED_AI_TRIGGER"; tooltip = "$STR_ALIVE_IED_AI_TRIGGER_COMMENT"; defaultValue = """0""";
                                class Values { class No{name="$STR_ALIVE_OPT_NO";value=0;default=1;}; class Yes{name="$STR_ALIVE_OPT_YES";value=1;}; };
                        };
                        class integrationChoice
                        {
                                property     = "ALiVE_mil_ied_integrationChoice";
                                displayName  = "$STR_ALIVE_IED_INTEGRATION";
                                tooltip      = "$STR_ALIVE_IED_INTEGRATION_COMMENT";
                                control      = "ALiVE_IntegrationChoice";
                                // typeName + expression + defaultValue wire the attribute value
                                // into Eden's SQM serialization + mission-load entity-apply path.
                                // attributeSave explicitly stores the string into Eden's "value"
                                // slot (via setVariable on the control), which is what Eden reads
                                // when emitting the SQM. At mission start, expression fires with
                                // _value = the serialized string and lands it on the logic
                                // variable `integrationChoice` that fnc_IED.sqf's init reads.
                                typeName     = "STRING";
                                expression   = "_this setVariable ['integrationChoice', _value];";
                                defaultValue = """_auto""";
                        };
                        // ---- IED Threat -----------------------------------------------------
                        class HDR_IED : ALiVE_ModuleSubTitle { property = "ALiVE_mil_ied_HDR_IED"; displayName = "$STR_ALIVE_HDR_IED_THREAT"; };
                        class IED_Threat : Combo
                        {
                                property = "ALiVE_mil_ied_IED_Threat"; displayName = "$STR_ALIVE_IED_IED_THREAT"; tooltip = "$STR_ALIVE_IED_IED_THREAT_COMMENT"; defaultValue = """0""";
                                class Values { class None{name="$STR_ALIVE_OPT_NONE";value=0;default=1;}; class Low{name="$STR_ALIVE_OPT_LOW";value=50;}; class Med{name="$STR_ALIVE_OPT_MEDIUM";value=100;}; class High{name="$STR_ALIVE_OPT_HIGH";value=200;}; class Extreme{name="$STR_ALIVE_OPT_EXTREME";value=350;}; };
                        };
                        class IED_Starting_Threat : Combo
                        {
                                property = "ALiVE_mil_ied_IED_Starting_Threat"; displayName = "$STR_ALIVE_IED_IED_STARTING_THREAT"; tooltip = "$STR_ALIVE_IED_IED_STARTING_THREAT_COMMENT"; defaultValue = """0""";
                                class Values { class None{name="$STR_ALIVE_OPT_NONE";value=0;default=1;}; class Low{name="$STR_ALIVE_OPT_LOW";value=50;}; class Med{name="$STR_ALIVE_OPT_MEDIUM";value=100;}; class High{name="$STR_ALIVE_OPT_HIGH";value=200;}; class Extreme{name="$STR_ALIVE_OPT_EXTREME";value=350;}; };
                        };
                        class IED_Detection : Combo
                        {
                                property = "ALiVE_mil_ied_IED_Detection"; displayName = "$STR_ALIVE_IED_IED_DETECTION"; tooltip = "$STR_ALIVE_IED_IED_DETECTION_COMMENT"; defaultValue = """1""";
                                class Values { class None{name="$STR_ALIVE_OPT_NONE";value=0;}; class Text{name="$STR_ALIVE_OPT_TEXT";value=1;default=1;}; class Audio{name="$STR_ALIVE_OPT_AUDIO";value=2;}; };
                        };
                        class IED_Detection_Device : Edit { property = "ALiVE_mil_ied_IED_Detection_Device"; displayName = "$STR_ALIVE_IED_IED_DETECTION_DEVICE"; tooltip = "$STR_ALIVE_IED_IED_DETECTION_DEVICE_COMMENT"; defaultValue = """MineDetector"""; };
                        class IED_Dicker_Chance : Edit { property = "ALiVE_mil_ied_IED_Dicker_Chance"; displayName = "$STR_ALIVE_IED_DICKER_CHANCE"; tooltip = "$STR_ALIVE_IED_DICKER_CHANCE_COMMENT"; defaultValue = """0"""; };
                        class IED_Dicker_Type : Edit { property = "ALiVE_mil_ied_IED_Dicker_Type"; displayName = "$STR_ALIVE_IED_DICKER_TYPE"; tooltip = "$STR_ALIVE_IED_DICKER_TYPE_COMMENT"; defaultValue = """"""; };
                        // a vehicle's jammer (RHS DUKE, or a listed class) stops a trigger man setting his IED off (armIED)
                        class IED_Jammer_Radius : Edit { property = "ALiVE_mil_ied_IED_Jammer_Radius"; displayName = "$STR_ALIVE_IED_JAMMER_RADIUS"; tooltip = "$STR_ALIVE_IED_JAMMER_RADIUS_COMMENT"; defaultValue = """150"""; };
                        class IED_Jammer_Vehicles : Edit { property = "ALiVE_mil_ied_IED_Jammer_Vehicles"; displayName = "$STR_ALIVE_IED_JAMMER_VEHICLES"; tooltip = "$STR_ALIVE_IED_JAMMER_VEHICLES_COMMENT"; defaultValue = """"""; };
                        // a backpack, weapon or item carried by a man (player or AI), within its own smaller radius (iedJammerNear)
                        class IED_Jammer_Carried : Edit { property = "ALiVE_mil_ied_IED_Jammer_Carried"; displayName = "$STR_ALIVE_IED_JAMMER_CARRIED"; tooltip = "$STR_ALIVE_IED_JAMMER_CARRIED_COMMENT"; defaultValue = """"""; };
                        class IED_Jammer_Carried_Radius : Edit { property = "ALiVE_mil_ied_IED_Jammer_Carried_Radius"; displayName = "$STR_ALIVE_IED_JAMMER_CARRIED_RADIUS"; tooltip = "$STR_ALIVE_IED_JAMMER_CARRIED_RADIUS_COMMENT"; defaultValue = """50"""; };
                        // A squad of the nearest hostile force comes in after a blast (ALiVE_fnc_IEDAmbush)
                        class IED_Ambush_Chance : Edit { property = "ALiVE_mil_ied_IED_Ambush_Chance"; displayName = "$STR_ALIVE_IED_AMBUSH_CHANCE"; tooltip = "$STR_ALIVE_IED_AMBUSH_CHANCE_COMMENT"; defaultValue = """0"""; };
                        // it comes in after the blast, or is already lying near the IED
                        class IED_Ambush_Waiting : Combo
                        {
                                property = "ALiVE_mil_ied_IED_Ambush_Waiting"; displayName = "$STR_ALIVE_IED_AMBUSH_WAITING"; tooltip = "$STR_ALIVE_IED_AMBUSH_WAITING_COMMENT"; defaultValue = """0""";
                                class Values { class After{name="$STR_ALIVE_IED_AMBUSH_WAITING_NO";value="0";default=1;}; class Waiting{name="$STR_ALIVE_IED_AMBUSH_WAITING_YES";value="1";}; };
                        };
                        // An area whose IEDs were all cleared stays clear, or is armed again after this many in-game hours
                        class IED_Rearm_Cleared : Combo
                        {
                                property = "ALiVE_mil_ied_IED_Rearm_Cleared"; displayName = "$STR_ALIVE_IED_REARM_CLEARED"; tooltip = "$STR_ALIVE_IED_REARM_CLEARED_COMMENT"; defaultValue = """0""";
                                class Values { class Never{name="$STR_ALIVE_OPT_NEVER";value=0;default=1;}; class H6{name="$STR_ALIVE_OPT_AFTER_6_HOURS";value=6;}; class H24{name="$STR_ALIVE_OPT_AFTER_24_HOURS";value=24;}; class H72{name="$STR_ALIVE_OPT_AFTER_3_DAYS";value=72;}; };
                        };
                        // ---- Suicide Bombers ------------------------------------------------
                        class HDR_BOMBER : ALiVE_ModuleSubTitle { property = "ALiVE_mil_ied_HDR_BOMBER"; displayName = "$STR_ALIVE_HDR_SUICIDE_BOMBERS"; };
                        class Bomber_Threat : Combo
                        {
                                property = "ALiVE_mil_ied_Bomber_Threat"; displayName = "$STR_ALIVE_IED_BOMBER_THREAT"; tooltip = "$STR_ALIVE_IED_BOMBER_THREAT_COMMENT"; defaultValue = """0""";
                                class Values { class None{name="$STR_ALIVE_OPT_NONE";value=0;default=1;}; class Low{name="$STR_ALIVE_OPT_LOW";value=10;}; class Med{name="$STR_ALIVE_OPT_MEDIUM";value=20;}; class High{name="$STR_ALIVE_OPT_HIGH";value=30;}; class Extreme{name="$STR_ALIVE_OPT_EXTREME";value=50;}; };
                        };
                        class Bomber_Type : Edit { property = "ALiVE_mil_ied_Bomber_Type"; displayName = "$STR_ALIVE_IED_BOMBER_TYPE"; tooltip = "$STR_ALIVE_IED_BOMBER_TYPE_COMMENT"; defaultValue = """"""; };
                        class Bomber_Vest : Edit { property = "ALiVE_mil_ied_Bomber_Vest"; displayName = "$STR_ALIVE_IED_BOMBER_VEST"; tooltip = "$STR_ALIVE_IED_BOMBER_VEST_COMMENT"; defaultValue = """V_ALiVE_Suicide_Vest"""; };
                        class Bomber_Dispatch : Combo
                        {
                                property = "ALiVE_mil_ied_Bomber_Dispatch"; displayName = "$STR_ALIVE_IED_BOMBER_DISPATCH"; tooltip = "$STR_ALIVE_IED_BOMBER_DISPATCH_COMMENT"; defaultValue = """true""";
                                class Values { class Yes{name="$STR_ALIVE_OPT_YES";value="true";default=1;}; class No{name="$STR_ALIVE_OPT_NO";value="false";}; };
                        };
                        // how long before another is sent, and how far that wait reaches (bomberDispatch)
                        class Bomber_Dispatch_Wait : Edit { property = "ALiVE_mil_ied_Bomber_Dispatch_Wait"; displayName = "$STR_ALIVE_IED_BOMBER_DISPATCH_WAIT"; tooltip = "$STR_ALIVE_IED_BOMBER_DISPATCH_WAIT_COMMENT"; defaultValue = """10"""; };
                        class Bomber_Dispatch_Spread : Edit { property = "ALiVE_mil_ied_Bomber_Dispatch_Spread"; displayName = "$STR_ALIVE_IED_BOMBER_DISPATCH_SPREAD"; tooltip = "$STR_ALIVE_IED_BOMBER_DISPATCH_SPREAD_COMMENT"; defaultValue = """50"""; };
                        class Bomber_Dispatch_Share : Edit { property = "ALiVE_mil_ied_Bomber_Dispatch_Share"; displayName = "$STR_ALIVE_IED_BOMBER_DISPATCH_SHARE"; tooltip = "$STR_ALIVE_IED_BOMBER_DISPATCH_SHARE_COMMENT"; defaultValue = """150"""; };
                        // ---- FPV Drones (bomberDispatch, createFPVDrone) ---------------------
                        class HDR_DRONE : ALiVE_ModuleSubTitle { property = "ALiVE_mil_ied_HDR_DRONE"; displayName = "$STR_ALIVE_HDR_FPV_DRONES"; };
                        class Drone_Threat : Combo
                        {
                                property = "ALiVE_mil_ied_Drone_Threat"; displayName = "$STR_ALIVE_IED_DRONE_THREAT"; tooltip = "$STR_ALIVE_IED_DRONE_THREAT_COMMENT"; defaultValue = """0""";
                                class Values { class None{name="$STR_ALIVE_OPT_NONE";value=0;default=1;}; class Low{name="$STR_ALIVE_OPT_LOW";value=10;}; class Med{name="$STR_ALIVE_OPT_MEDIUM";value=20;}; class High{name="$STR_ALIVE_OPT_HIGH";value=30;}; class Extreme{name="$STR_ALIVE_OPT_EXTREME";value=50;}; };
                        };
                        class Drone_Launchers : Combo
                        {
                                property = "ALiVE_mil_ied_Drone_Launchers"; displayName = "$STR_ALIVE_IED_DRONE_LAUNCHERS"; tooltip = "$STR_ALIVE_IED_DRONE_LAUNCHERS_COMMENT"; defaultValue = """ALL""";
                                class Values { class All{name="$STR_ALIVE_OPT_EVERY_AI_COMMANDER";value="ALL";default=1;}; class Insurgent{name="$STR_ALIVE_OPT_INSURGENT_COMMANDERS_ONLY";value="INSURGENT";}; };
                        };
                        // only groups with a UAV operator launch drones (#1188); No keeps the old behaviour
                        class Drone_Operators : Combo
                        {
                                property = "ALiVE_mil_ied_Drone_Operators"; displayName = "$STR_ALIVE_IED_DRONE_OPERATORS"; tooltip = "$STR_ALIVE_IED_DRONE_OPERATORS_COMMENT"; defaultValue = """false""";
                                class Values { class No{name="$STR_ALIVE_OPT_NO";value="false";default=1;}; class Yes{name="$STR_ALIVE_OPT_YES";value="true";}; };
                        };
                        class Drone_Roam : Combo
                        {
                                property = "ALiVE_mil_ied_Drone_Roam"; displayName = "$STR_ALIVE_IED_DRONE_ROAM"; tooltip = "$STR_ALIVE_IED_DRONE_ROAM_COMMENT"; defaultValue = """0""";
                                class Values { class None{name="$STR_ALIVE_OPT_NONE";value=0;default=1;}; class Low{name="$STR_ALIVE_OPT_LOW";value=10;}; class Med{name="$STR_ALIVE_OPT_MEDIUM";value=20;}; class High{name="$STR_ALIVE_OPT_HIGH";value=30;}; };
                        };
                        class Drone_Dropper : Combo
                        {
                                property = "ALiVE_mil_ied_Drone_Dropper"; displayName = "$STR_ALIVE_IED_DRONE_DROPPER"; tooltip = "$STR_ALIVE_IED_DRONE_DROPPER_COMMENT"; defaultValue = """0""";
                                class Values { class None{name="$STR_ALIVE_OPT_NONE";value=0;default=1;}; class Some{name="$STR_ALIVE_OPT_A_QUARTER";value=25;}; class Half{name="$STR_ALIVE_OPT_HALF";value=50;}; class All{name="$STR_ALIVE_OPT_ALL";value=100;}; };
                        };
                        class Drone_Max : Edit { property = "ALiVE_mil_ied_Drone_Max"; displayName = "$STR_ALIVE_IED_DRONE_MAX"; tooltip = "$STR_ALIVE_IED_DRONE_MAX_COMMENT"; defaultValue = """2"""; };
                        class Drone_Wait : Edit { property = "ALiVE_mil_ied_Drone_Wait"; displayName = "$STR_ALIVE_IED_DRONE_WAIT"; tooltip = "$STR_ALIVE_IED_DRONE_WAIT_COMMENT"; defaultValue = """10"""; };
                        class Drone_Range : Edit { property = "ALiVE_mil_ied_Drone_Range"; displayName = "$STR_ALIVE_IED_DRONE_RANGE"; tooltip = "$STR_ALIVE_IED_DRONE_RANGE_COMMENT"; defaultValue = """2000"""; };
                        class Drone_Battery : Edit { property = "ALiVE_mil_ied_Drone_Battery"; displayName = "$STR_ALIVE_IED_DRONE_BATTERY"; tooltip = "$STR_ALIVE_IED_DRONE_BATTERY_COMMENT"; defaultValue = """10"""; };
                        class Drone_Charge : Combo
                        {
                                property = "ALiVE_mil_ied_Drone_Charge"; displayName = "$STR_ALIVE_IED_DRONE_CHARGE"; tooltip = "$STR_ALIVE_IED_DRONE_CHARGE_COMMENT"; defaultValue = """MEDIUM""";
                                class Values { class Small{name="$STR_ALIVE_OPT_SMALL";value="SMALL";}; class Medium{name="$STR_ALIVE_OPT_MEDIUM";value="MEDIUM";default=1;}; class Large{name="$STR_ALIVE_OPT_LARGE";value="LARGE";}; };
                        };
                        class Drone_Targets : Combo
                        {
                                property = "ALiVE_mil_ied_Drone_Targets"; displayName = "$STR_ALIVE_IED_DRONE_TARGETS"; tooltip = "$STR_ALIVE_IED_DRONE_TARGETS_COMMENT"; defaultValue = """PLAYERS""";
                                class Values { class Players{name="$STR_ALIVE_IED_DRONE_TARGETS_PLAYERS";value="PLAYERS";default=1;}; class All{name="$STR_ALIVE_IED_DRONE_TARGETS_ALL";value="ALL";}; };
                        };
                        // how it flies, and whether it evades when shot at (#1293)
                        class Drone_Evasion : Combo
                        {
                                property = "ALiVE_mil_ied_Drone_Evasion"; displayName = "$STR_ALIVE_IED_DRONE_EVASION"; tooltip = "$STR_ALIVE_IED_DRONE_EVASION_COMMENT"; defaultValue = """MIXED""";
                                class Values { class Off{name="$STR_ALIVE_IED_DRONE_EVASION_OFF";value="OFF";}; class Normal{name="$STR_ALIVE_IED_DRONE_LEVEL_NORMAL";value="NORMAL";}; class Mixed{name="$STR_ALIVE_IED_DRONE_EVASION_MIXED";value="MIXED";default=1;}; class Above{name="$STR_ALIVE_IED_DRONE_EVASION_ABOVE";value="ABOVE";}; };
                        };
                        // how soon AI soldiers notice it (#1293)
                        class Drone_Detect : Combo
                        {
                                property = "ALiVE_mil_ied_Drone_Detect"; displayName = "$STR_ALIVE_IED_DRONE_DETECT"; tooltip = "$STR_ALIVE_IED_DRONE_DETECT_COMMENT"; defaultValue = """NORMAL""";
                                class Values { class Normal{name="$STR_ALIVE_IED_DRONE_DETECT_NORMAL";value="NORMAL";default=1;}; class VeryLow{name="$STR_ALIVE_IED_DRONE_DETECT_VERYLOW";value="VERYLOW";}; };
                        };
                        class Drone_LAFS : Combo
                        {
                                property = "ALiVE_mil_ied_Drone_LAFS"; displayName = "$STR_ALIVE_IED_DRONE_LAFS"; tooltip = "$STR_ALIVE_IED_DRONE_LAFS_COMMENT"; defaultValue = """OFF""";
                                class Values { class Off{name="$STR_ALIVE_IED_DRONE_LAFS_OFF";value="OFF";default=1;}; class Both{name="$STR_ALIVE_IED_DRONE_LAFS_BOTH";value="BOTH";}; };
                        };
                        class Drone_Abandoned : Combo
                        {
                                property = "ALiVE_mil_ied_Drone_Abandoned"; displayName = "$STR_ALIVE_IED_DRONE_ABANDONED"; tooltip = "$STR_ALIVE_IED_DRONE_ABANDONED_COMMENT"; defaultValue = """false""";
                                class Values { class No{name="$STR_ALIVE_OPT_NO";value="false";default=1;}; class Yes{name="$STR_ALIVE_OPT_YES";value="true";}; };
                        };
                        class Drone_Boats : Combo
                        {
                                property = "ALiVE_mil_ied_Drone_Boats"; displayName = "$STR_ALIVE_IED_DRONE_BOATS"; tooltip = "$STR_ALIVE_IED_DRONE_BOATS_COMMENT"; defaultValue = """false""";
                                class Values { class No{name="$STR_ALIVE_OPT_NO";value="false";default=1;}; class Yes{name="$STR_ALIVE_OPT_YES";value="true";}; };
                        };
                        class Drone_Jammed : Combo
                        {
                                property = "ALiVE_mil_ied_Drone_Jammed"; displayName = "$STR_ALIVE_IED_DRONE_JAMMED"; tooltip = "$STR_ALIVE_IED_DRONE_JAMMED_COMMENT"; defaultValue = """true""";
                                class Values { class Yes{name="$STR_ALIVE_OPT_YES";value="true";default=1;}; class No{name="$STR_ALIVE_OPT_NO";value="false";}; };
                        };
                        class Drone_ShotDown : Combo
                        {
                                property = "ALiVE_mil_ied_Drone_ShotDown"; displayName = "$STR_ALIVE_IED_DRONE_SHOTDOWN"; tooltip = "$STR_ALIVE_IED_DRONE_SHOTDOWN_COMMENT"; defaultValue = """50""";
                                class Values { class Never{name="$STR_ALIVE_OPT_NEVER";value="false";}; class C25{name="25 %";value="25";}; class C50{name="50 %";value="50";default=1;}; class C75{name="75 %";value="75";}; class Always{name="$STR_ALIVE_OPT_ALWAYS";value="true";}; };
                        };
                        class Drone_Class : Edit { property = "ALiVE_mil_ied_Drone_Class"; displayName = "$STR_ALIVE_IED_DRONE_CLASS"; tooltip = "$STR_ALIVE_IED_DRONE_CLASS_COMMENT"; defaultValue = """"""; };
                        class Drone_DropperClass : Edit { property = "ALiVE_mil_ied_Drone_DropperClass"; displayName = "$STR_ALIVE_IED_DRONE_DROPPERCLASS"; tooltip = "$STR_ALIVE_IED_DRONE_DROPPERCLASS_COMMENT"; defaultValue = """"""; };
                        // ---- Vehicle-Borne IED ----------------------------------------------
                        class HDR_VBIED : ALiVE_ModuleSubTitle { property = "ALiVE_mil_ied_HDR_VBIED"; displayName = "$STR_ALIVE_HDR_VEHICLE_BORNE_IED"; };
                        class VB_IED_Threat : Combo
                        {
                                property = "ALiVE_mil_ied_VB_IED_Threat"; displayName = "$STR_ALIVE_IED_VB_IED_THREAT"; tooltip = "$STR_ALIVE_IED_VB_IED_THREAT_COMMENT"; defaultValue = """0""";
                                class Values { class None{name="$STR_ALIVE_OPT_NONE";value=0;default=1;}; class Low{name="$STR_ALIVE_OPT_LOW";value=10;}; class Med{name="$STR_ALIVE_OPT_MEDIUM";value=20;}; class High{name="$STR_ALIVE_OPT_HIGH";value=50;}; class Extreme{name="$STR_ALIVE_OPT_EXTREME";value=70;}; };
                        };
                        class VB_IED_Side : Combo
                        {
                                property = "ALiVE_mil_ied_VB_IED_Side"; displayName = "$STR_ALIVE_IED_VB_IED_SIDE"; tooltip = "$STR_ALIVE_IED_VB_IED_SIDE_COMMENT"; defaultValue = """CIV""";
                                class Values { class Civ{name="CIV";value="CIV";default=1;}; class East{name="EAST";value="EAST";}; class West{name="WEST";value="WEST";}; class Ind{name="IND";value="GUER";}; };
                        };
                        // What gives a car bomb away (ALiVE_fnc_vbiedTells)
                        class VB_Tell_Load : Combo
                        {
                                property = "ALiVE_mil_ied_VB_Tell_Load"; displayName = "$STR_ALIVE_IED_VB_TELL_LOAD"; tooltip = "$STR_ALIVE_IED_VB_TELL_LOAD_COMMENT"; defaultValue = """1""";
                                class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=1;default=1;}; class No{name="$STR_ALIVE_OPT_NO";value=0;}; };
                        };
                        class VB_Tell_Low : Combo
                        {
                                property = "ALiVE_mil_ied_VB_Tell_Low"; displayName = "$STR_ALIVE_IED_VB_TELL_LOW"; tooltip = "$STR_ALIVE_IED_VB_TELL_LOW_COMMENT"; defaultValue = """0""";
                                class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=1;}; class No{name="$STR_ALIVE_OPT_NO";value=0;default=1;}; };
                        };
                        class VB_Tell_Beep : Combo
                        {
                                property = "ALiVE_mil_ied_VB_Tell_Beep"; displayName = "$STR_ALIVE_IED_VB_TELL_BEEP"; tooltip = "$STR_ALIVE_IED_VB_TELL_BEEP_COMMENT"; defaultValue = """1""";
                                class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=1;default=1;}; class No{name="$STR_ALIVE_OPT_NO";value=0;}; };
                        };
                        class VB_Tell_Detector : Combo
                        {
                                property = "ALiVE_mil_ied_VB_Tell_Detector"; displayName = "$STR_ALIVE_IED_VB_TELL_DETECTOR"; tooltip = "$STR_ALIVE_IED_VB_TELL_DETECTOR_COMMENT"; defaultValue = """1""";
                                class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=1;default=1;}; class No{name="$STR_ALIVE_OPT_NO";value=0;}; };
                        };
                        class VB_Tell_Driver : Combo
                        {
                                property = "ALiVE_mil_ied_VB_Tell_Driver"; displayName = "$STR_ALIVE_IED_VB_TELL_DRIVER"; tooltip = "$STR_ALIVE_IED_VB_TELL_DRIVER_COMMENT"; defaultValue = """1""";
                                class Values { class Yes{name="$STR_ALIVE_OPT_YES";value=1;default=1;}; class No{name="$STR_ALIVE_OPT_NO";value=0;}; };
                        };
                        // how far from its target, and from any player, a driven car bomb starts (createDrivenVBIED)
                        class VB_Min_Distance : Edit { property = "ALiVE_mil_ied_VB_Min_Distance"; displayName = "$STR_ALIVE_IED_VB_MIN_DISTANCE"; tooltip = "$STR_ALIVE_IED_VB_MIN_DISTANCE_COMMENT"; defaultValue = """300"""; };
                        class Locs_IED : Combo
                        {
                                property = "ALiVE_mil_ied_Locs_IED"; displayName = "$STR_ALIVE_IED_LOCS_IED"; tooltip = "$STR_ALIVE_IED_LOCS_IED_COMMENT"; defaultValue = """0""";
                                class Values { class Random{name="$STR_ALIVE_OPT_RANDOM";value=0;default=1;}; class Occupied{name="$STR_ALIVE_OPT_ENEMY_OCCUPIED_AREAS";value=1;}; class Unoccupied{name="$STR_ALIVE_OPT_UNOCCUPIED";value=2;}; };
                        };
                        // ---- Engineer Challenge ---------------------------------------------
                        class HDR_ENGINEER : ALiVE_ModuleSubTitle { property = "ALiVE_mil_ied_HDR_ENGINEER"; displayName = "$STR_ALIVE_HDR_ENGINEER_CHALLENGE"; };
                        class IED_Engineer_Challenge : Combo
                        {
                                property = "ALiVE_mil_ied_IED_Engineer_Challenge";
                                displayName = "$STR_ALIVE_IED_ENGINEER_CHALLENGE";
                                tooltip = "$STR_ALIVE_IED_ENGINEER_CHALLENGE_COMMENT";
                                defaultValue = """1""";
                                class Values { class No{name="$STR_ALIVE_OPT_NO";value=0;}; class Yes{name="$STR_ALIVE_OPT_YES";value=1;default=1;}; };
                        };
                        class IED_Engineer_Trip_Base : Combo
                        {
                                property = "ALiVE_mil_ied_IED_Engineer_Trip_Base";
                                displayName = "$STR_ALIVE_IED_ENGINEER_TRIP_BASE";
                                tooltip = "$STR_ALIVE_IED_ENGINEER_TRIP_BASE_COMMENT";
                                defaultValue = """0.02""";
                                class Values
                                {
                                        class Gentle { name="$STR_ALIVE_OPT_GENTLE_0_01"; value=0.01; };
                                        class Default { name="$STR_ALIVE_OPT_DEFAULT_0_02"; value=0.02; default=1; };
                                        class Aggressive { name="$STR_ALIVE_OPT_AGGRESSIVE_0_04"; value=0.04; };
                                        class Brutal { name="$STR_ALIVE_OPT_BRUTAL_0_08"; value=0.08; };
                                };
                        };
                        class IED_Engineer_Trip_ThresholdMin : Combo
                        {
                                property = "ALiVE_mil_ied_IED_Engineer_Trip_ThresholdMin";
                                displayName = "$STR_ALIVE_IED_ENGINEER_TRIP_THRESHOLDMIN";
                                tooltip = "$STR_ALIVE_IED_ENGINEER_TRIP_THRESHOLDMIN_COMMENT";
                                defaultValue = """0.7""";
                                class Values
                                {
                                        class Low { name="$STR_ALIVE_OPT_LOW_0_5"; value=0.5; };
                                        class Default { name="$STR_ALIVE_OPT_DEFAULT_0_7"; value=0.7; default=1; };
                                        class High { name="$STR_ALIVE_OPT_HIGH_1_0"; value=1.0; };
                                        class VHigh { name="$STR_ALIVE_OPT_VERY_HIGH_1_5"; value=1.5; };
                                };
                        };
                        class IED_Engineer_Trip_ThresholdMax : Combo
                        {
                                property = "ALiVE_mil_ied_IED_Engineer_Trip_ThresholdMax";
                                displayName = "$STR_ALIVE_IED_ENGINEER_TRIP_THRESHOLDMAX";
                                tooltip = "$STR_ALIVE_IED_ENGINEER_TRIP_THRESHOLDMAX_COMMENT";
                                defaultValue = """1.3""";
                                class Values
                                {
                                        class Low { name="$STR_ALIVE_OPT_LOW_1_0"; value=1.0; };
                                        class Default { name="$STR_ALIVE_OPT_DEFAULT_1_3"; value=1.3; default=1; };
                                        class High { name="$STR_ALIVE_OPT_HIGH_1_8"; value=1.8; };
                                        class VHigh { name="$STR_ALIVE_OPT_VERY_HIGH_2_5"; value=2.5; };
                                };
                        };
                        class IED_Engineer_Decay_Rate : Combo
                        {
                                property = "ALiVE_mil_ied_IED_Engineer_Decay_Rate";
                                displayName = "$STR_ALIVE_IED_ENGINEER_DECAY_RATE";
                                tooltip = "$STR_ALIVE_IED_ENGINEER_DECAY_RATE_COMMENT";
                                defaultValue = """0.01""";
                                class Values
                                {
                                        class Slow { name="$STR_ALIVE_OPT_SLOW_0_005"; value=0.005; };
                                        class Default { name="$STR_ALIVE_OPT_DEFAULT_0_01"; value=0.01; default=1; };
                                        class Fast { name="$STR_ALIVE_OPT_FAST_0_02"; value=0.02; };
                                        class Instant { name="$STR_ALIVE_OPT_INSTANT_0_05"; value=0.05; };
                                };
                        };

                        class HDR_DISARM : ALiVE_ModuleSubTitle { property = "ALiVE_mil_ied_HDR_DISARM"; displayName = "$STR_ALIVE_HDR_DISARMING"; };
                        class IED_Engineer_Disarm_BaseTime : Edit
                        {
                                property = "ALiVE_mil_ied_IED_Engineer_Disarm_BaseTime";
                                displayName = "$STR_ALIVE_IED_ENGINEER_DISARM_BASETIME";
                                tooltip = "$STR_ALIVE_IED_ENGINEER_DISARM_BASETIME_COMMENT";
                                defaultValue = """60""";
                                typeName = "NUMBER";
                        };
                        class IED_Engineer_Disarm_NewDeviceBase : Combo
                        {
                                property = "ALiVE_mil_ied_IED_Engineer_Disarm_NewDeviceBase";
                                displayName = "$STR_ALIVE_IED_ENGINEER_DISARM_NEWDEVICE";
                                tooltip = "$STR_ALIVE_IED_ENGINEER_DISARM_NEWDEVICE_COMMENT";
                                defaultValue = """0.75""";
                                class Values
                                {
                                        class Often { name="$STR_ALIVE_OPT_OFTEN_0_60"; value=0.60; };
                                        class Default { name="$STR_ALIVE_OPT_DEFAULT_0_75"; value=0.75; default=1; };
                                        class Rare { name="$STR_ALIVE_OPT_RARE_0_85"; value=0.85; };
                                        class VRare { name="$STR_ALIVE_OPT_VERY_RARE_0_95"; value=0.95; };
                                };
                        };
                        // ---- Object Classes -------------------------------------------------
                        class HDR_CLASSES : ALiVE_ModuleSubTitle { property = "ALiVE_mil_ied_HDR_CLASSES"; displayName = "$STR_ALIVE_HDR_OBJECT_CLASSES"; };
                        class roadIEDClasses : Edit { property = "ALiVE_mil_ied_roadIEDClasses"; displayName = "$STR_ALIVE_IED_ROAD_IED_CLASSES"; tooltip = "$STR_ALIVE_IED_ROAD_CLASSES_COMMENT"; defaultValue = """ALIVE_IEDUrbanSmall_Remote_Ammo,ALIVE_IEDLandSmall_Remote_Ammo,ALIVE_IEDUrbanBig_Remote_Ammo,ALIVE_IEDLandBig_Remote_Ammo"""; };
                        class roadIEDClasses_additional : Edit
                        {
                                property = "ALiVE_mil_ied_roadIEDClasses_additional";
                                displayName = "$STR_ALIVE_IED_ROADIED_ADDITIONAL";
                                tooltip = "$STR_ALIVE_IED_ROADIED_ADDITIONAL_COMMENT";
                                defaultValue = """""";
                        };
                        class roadIEDClasses_autoDetect : Combo
                        {
                                property = "ALiVE_mil_ied_roadIEDClasses_autoDetect";
                                displayName = "$STR_ALIVE_IED_ROADIED_AUTODETECT";
                                tooltip = "$STR_ALIVE_IED_ROADIED_AUTODETECT_COMMENT";
                                defaultValue = """0""";
                                class Values
                                {
                                        class Auto { name = "$STR_ALIVE_OPT_AUTO_FOLLOW_INTEGRATION"; value = 0; default = 1; };
                                        class Yes  { name = "$STR_ALIVE_OPT_YES_ALWAYS_MERGE"; value = 1; };
                                        class No   { name = "$STR_ALIVE_OPT_NO_IGNORE_INTEGRATION"; value = 2; };
                                };
                        };
                        class urbanIEDClasses : Edit { property = "ALiVE_mil_ied_urbanIEDClasses"; displayName = "$STR_ALIVE_IED_URBAN_IED_CLASSES"; tooltip = "$STR_ALIVE_IED_URBAN_CLASSES_COMMENT"; defaultValue = """ALIVE_IEDUrbanSmall_Remote_Ammo,ALIVE_IEDUrbanBig_Remote_Ammo,Land_JunkPile_F,Land_GarbageContainer_closed_F,Land_GarbageBags_F,Land_Tyres_F,Land_GarbagePallet_F,Land_Basket_F,Land_Sack_F,Land_Sacks_goods_F,Land_Sacks_heap_F,Land_BarrelTrash_F"""; };
                        class urbanIEDClasses_additional : Edit
                        {
                                property = "ALiVE_mil_ied_urbanIEDClasses_additional";
                                displayName = "$STR_ALIVE_IED_URBANIED_ADDITIONAL";
                                tooltip = "$STR_ALIVE_IED_URBANIED_ADDITIONAL_COMMENT";
                                defaultValue = """""";
                        };
                        class urbanIEDClasses_autoDetect : Combo
                        {
                                property = "ALiVE_mil_ied_urbanIEDClasses_autoDetect";
                                displayName = "$STR_ALIVE_IED_URBANIED_AUTODETECT";
                                tooltip = "$STR_ALIVE_IED_URBANIED_AUTODETECT_COMMENT";
                                defaultValue = """0""";
                                class Values
                                {
                                        class Auto { name = "$STR_ALIVE_OPT_AUTO_FOLLOW_INTEGRATION"; value = 0; default = 1; };
                                        class Yes  { name = "$STR_ALIVE_OPT_YES_ALWAYS_MERGE"; value = 1; };
                                        class No   { name = "$STR_ALIVE_OPT_NO_IGNORE_INTEGRATION"; value = 2; };
                                };
                        };

                        class HDR_CLUTTER : ALiVE_ModuleSubTitle { property = "ALiVE_mil_ied_HDR_CLUTTER"; displayName = "$STR_ALIVE_HDR_CLUTTER_CLASSES"; };
                        // clutter with no IED by it, and clutter on top of an IED (createIED, #1286)
                        class Clutter_Decoys : Combo
                        {
                                property = "ALiVE_mil_ied_Clutter_Decoys"; displayName = "$STR_ALIVE_IED_CLUTTER_DECOYS"; tooltip = "$STR_ALIVE_IED_CLUTTER_DECOYS_COMMENT"; defaultValue = """0""";
                                class Values { class None{name="$STR_ALIVE_OPT_NONE";value=0;default=1;}; class Few{name="$STR_ALIVE_OPT_FEW_3_SPOTS_PER_AREA";value=3;}; class Some{name="$STR_ALIVE_OPT_SOME_6_SPOTS_PER_AREA";value=6;}; class Many{name="$STR_ALIVE_OPT_MANY_12_SPOTS_PER_AREA";value=12;}; };
                        };
                        class Clutter_Cover : Combo
                        {
                                property = "ALiVE_mil_ied_Clutter_Cover"; displayName = "$STR_ALIVE_IED_CLUTTER_COVER"; tooltip = "$STR_ALIVE_IED_CLUTTER_COVER_COMMENT"; defaultValue = """0""";
                                class Values { class No{name="$STR_ALIVE_OPT_NO";value=0;default=1;}; class Yes{name="$STR_ALIVE_OPT_YES";value=1;}; };
                        };
                        class clutterClasses : Edit { property = "ALiVE_mil_ied_clutterClasses"; displayName = "$STR_ALIVE_IED_CLUTTER_CLASSES"; tooltip = "$STR_ALIVE_IED_CLUTTER_CLASSES_COMMENT"; defaultValue = """Land_JunkPile_F,Land_GarbageContainer_closed_F,Land_GarbageBags_F,Land_Tyres_F,Land_GarbagePallet_F,Land_Basket_F,Land_Sack_F,Land_Sacks_goods_F,Land_Sacks_heap_F,Land_BarrelTrash_F"""; };
                        class clutterClasses_additional : Edit
                        {
                                property = "ALiVE_mil_ied_clutterClasses_additional";
                                displayName = "$STR_ALIVE_IED_CLUTTER_ADDITIONAL";
                                tooltip = "$STR_ALIVE_IED_CLUTTER_ADDITIONAL_COMMENT";
                                defaultValue = """""";
                        };
                        class clutterClasses_autoDetect : Combo
                        {
                                property = "ALiVE_mil_ied_clutterClasses_autoDetect";
                                displayName = "$STR_ALIVE_IED_CLUTTER_AUTODETECT";
                                tooltip = "$STR_ALIVE_IED_CLUTTER_AUTODETECT_COMMENT";
                                defaultValue = """0""";
                                class Values
                                {
                                        class Auto { name = "$STR_ALIVE_OPT_AUTO_FOLLOW_INTEGRATION"; value = 0; default = 1; };
                                        class Yes  { name = "$STR_ALIVE_OPT_YES_ALWAYS_MERGE"; value = 1; };
                                        class No   { name = "$STR_ALIVE_OPT_NO_IGNORE_INTEGRATION"; value = 2; };
                                };
                        };
                        class ModuleDescription : ModuleDescription {};
                };
                class ModuleDescription
                {
                    description[] = {"$STR_ALIVE_IED_COMMENT","","$STR_ALIVE_IED_USAGE"};
                    // IED's runtime iterates its own synchronizedObjects looking
                    // for ALiVE_mil_OPCOM at fnc_IED.sqf:521 to decide whether
                    // to set up starting-threat triggers. Declaration never
                    // existed on the IED side; added under the symmetric-sync
                    // convention and to support editor-time validator checks.
                    sync[] = {"ALiVE_mil_OPCOM"};
                    class ALiVE_mil_OPCOM { description[] = {"$STR_ALIVE_OPCOM_COMMENT","","$STR_ALIVE_OPCOM_USAGE"}; position=0; direction=0; optional=1; duplicate=1; };
                };
        };
        class Thing;
        class ALiVE_IED : Thing { author="ALiVE Mod Team"; _generalMacro="ALiVE_IED"; model="\A3\Weapons_F\empty.p3d"; icon="iconObject"; vehicleClass="Objects"; destrType="DestructTent"; cost=250; ace_minedetector_detectable=1; };
        class ALIVE_IEDUrbanSmall_Remote_Ammo : ALiVE_IED { scope=2; scopeCurator=2; displayName=""; model="\A3\Weapons_F\Explosives\IED_urban_small"; };
        class ALIVE_IEDLandSmall_Remote_Ammo : ALIVE_IEDUrbanSmall_Remote_Ammo { model="\A3\Weapons_F\Explosives\IED_land_small"; };
        class ALIVE_IEDUrbanBig_Remote_Ammo : ALIVE_IEDUrbanSmall_Remote_Ammo { model="\A3\Weapons_F\Explosives\IED_urban_big"; };
        class ALIVE_IEDLandBig_Remote_Ammo : ALIVE_IEDUrbanSmall_Remote_Ammo { model="\A3\Weapons_F\Explosives\IED_land_big"; };
        class ALIVE_DemoCharge_Remote_Ammo : ALIVE_IEDUrbanSmall_Remote_Ammo { model="\A3\Weapons_F\explosives\c4_charge_small"; };
        class ALIVE_SatchelCharge_Remote_Ammo : ALIVE_IEDUrbanSmall_Remote_Ammo { model="\A3\Weapons_F\Explosives\satchel"; };
};
