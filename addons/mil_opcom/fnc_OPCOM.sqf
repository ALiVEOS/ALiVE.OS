//#define DEBUG_MODE_FULL
#include "\x\alive\addons\mil_opcom\script_component.hpp"
SCRIPT(OPCOM);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_OPCOM
Description:
Virtual AI Controller (WIP)

Base class for OPCOM objects to inherit from

Parameters:
Nil or Object - If Nil, return a new instance. If Object, reference an existing instance.
String - The selected function
Array - The selected parameters

Returns:
Any - The new instance or the result of the selected function and parameters

Attributes:
Boolean - debug - Debug enable, disable or refresh
init
createhashobject
createobjectivesbydistance
objectives
analyzeclusteroccupation
setorders
setSectionOrders
confirmOrder
releaseOrder
setObjectiveSection
rebuildObjectiveIndexes
synchronizeorders
NearestAvailableSection
setstatebyclusteroccupation
selectordersbystate

Examples:
(begin example)
// create OPCOM objectives of SEP (ingame object for now) objectives and distance
_objectives = [_logic, "createobjectivesbydistance",SEP] call ALIVE_fnc_OPCOM;
(end)

See Also:

Author:
Highhead
Jman
Goldwep

Peer reviewed:
nil
---------------------------------------------------------------------------- */

#define SUPERCLASS ALIVE_fnc_baseClassHash
#define MAINCLASS ALIVE_fnc_OPCOM

TRACE_1("OPCOM - input",_this);

params [
    ["_logic", objNull, [objNull,[],""]],
    ["_operation", "", [""]],
    ["_args", objNull, [objNull,grpNull,[],"",0,true,false]]
];
private _result = nil;

/*
_blackOps = ["id"];

if !(_operation in _blackOps) then {
    _check = "nothing"; if !(isnil "_args") then {_check = _args};

    ["op: %1 | args: %2",_operation,_check] call ALiVE_fnc_DumpR;
};
*/

#define MTEMPLATE "ALiVE_OPCOM_%1"
#define GET_OBJECTIVE_DEBUG_MARKER(ID) (format [MTEMPLATE, ID])

PROFILE_SCOPE(OPERATION, _operation)

switch (_operation) do {
    case "create": {
        private ["_logic"];

        _logic = (createGroup sideLogic) createUnit [QUOTE(ADDON), [0,0], [], 0, "NONE"];

        TRACE_1("Creating class on all localities",true);

        // initialise module game logic on all localities
        _logic setVariable ["super", SUPERCLASS];
        _logic setVariable ["class", MAINCLASS];

        _result = _logic;
    };

    case "init": {
        if (isServer) then {
            _logic setVariable ["super", SUPERCLASS];
            _logic setVariable ["class", MAINCLASS];
            _logic setVariable ["moduleType", "ALIVE_OPCOM"];

            if (isnil QUOTE(ADDON)) then {
                ADDON = _logic;

                PublicVariable QUOTE(ADDON);
            };
            TRACE_1("After module init",_logic);

            TRACE_1("Starting process",_logic);

            _logic setVariable ["startupComplete", false];
            [_logic,"start"] call MAINCLASS;
            // "start" ends early for a commander with no groups, no objectives, a faction another commander has or
            // factions of two sides (validateStartupState). It will never run, so nothing may wait for it (#1370)
            private _started = _logic getVariable "handler";
            if (!isNil "_started" && {_started isEqualType []} && {!([_started,"startupComplete",false] call ALiVE_fnc_HashGet)}
                && {([_started,"OPCOM_FSM",-1] call ALiVE_fnc_HashGet) isEqualTo -1}) then {
                [_started,"startAborted",true] call ALiVE_fnc_HashSet;
            };
            _logic setVariable ["startupComplete", true, true];
        };
    };

    case "start": {
        if (!isServer) exitwith {};

        // parse module parameters

        private _customNameParam = _logic getvariable ["customName",""];
        // War on Drugs (#1080): this commander's IED factories are drug labs
        private _drugLabs = (toLower format ["%1", _logic getvariable ["drugLabs", "false"]]) in ["true", "1"];
        // and its smugglers run from each lab to a nearby town and back (ALiVE_fnc_INS_smugglerRunner)
        private _drugSmugglers = !((toLower format ["%1", _logic getvariable ["drugSmugglers", "true"]]) in ["false", "0"]);
        private _type = _logic getvariable ["controltype","invasion"];
        private _occupation = (parseNumber format ["%1", _logic getvariable ["asym_occupation",-100]])/100;
        private _intelChance = (parseNumber format ["%1", _logic getvariable ["intelchance",-100]])/100;
        // Intel Chance from HVTs and Leaders (#1229), percent; blank keeps them on the side's Intel Chance (-1)
        private _intelChanceLeaders = format ["%1", _logic getVariable ["intelChanceLeaders", ""]];
        _intelChanceLeaders = if (_intelChanceLeaders == "") then { -1 } else { ((parseNumber _intelChanceLeaders) max 0 min 100) / 100 };
        // High value target (#625): how long, in seconds, new attacks pause once he's killed; 0 is off,
        // -1 stops them for the rest of the mission, -2 takes the module's Pause After Kill (minutes)
        private _hvt = parseNumber format ["%1", _logic getvariable ["hvt", 0]];
        if (_hvt == -2) then { _hvt = (((parseNumber format ["%1", _logic getVariable ["hvtPauseMins", 15]]) max 0) * 60) max 1 };
        // Occupation pause (The Horny Latino on Discord, 19 Oct): minutes an Occupation commander holds new attacks after
        // each capture while players clear up and meet the locals; 0 (the default) is off
        private _occPauseMins = (parseNumber format ["%1", _logic getVariable ["occPauseMins", 0]]) max 0;
        // Focused Assault: one target at a time; every Wave Interval minutes another Groups Per Wave join the attack on
        // it until it falls, then the next target. Groups Per Wave 0 sends every group that's free
        private _assaultWaveMins = (parseNumber format ["%1", _logic getVariable ["assaultWaveMins", 15]]) max 1;
        private _assaultWaveGroups = (parseNumber format ["%1", _logic getVariable ["assaultWaveGroups", 4]]) max 0;
        // Assault Targets: marker or object variable names, in the order they're attacked
        private _assaultTargets = (((format ["%1", _logic getVariable ["assaultTargets", ""]]) splitString ",") apply { _x trim [" ", 0] }) select { _x != "" };
        // Assault Order: "inorder", or "pocket" (the objectives within Pocket Radius of a target are taken before it)
        private _assaultOrder = toLower format ["%1", _logic getVariable ["assaultOrder", "inorder"]];
        private _assaultPocketRadius = (parseNumber format ["%1", _logic getVariable ["assaultPocketRadius", 1500]]) max 0;
        // Preparation tasks (The Horny Latino on Discord, 19 Oct): an Invasion commander's attacks wait for a player
        // wiretap task at the objective, or for Preparation Timeout minutes; off by default
        private _prepTasks = (toLower format ["%1", _logic getVariable ["prepTasks", "false"]]) in ["true", "1"];
        private _prepTimeout = ((parseNumber format ["%1", _logic getVariable ["prepTimeoutMins", 15]]) max 1) * 60;
        // Choice After Recon (Will501 on Discord, 22 Oct): after a recon, players take the targets or hand them over
        private _prepChoice = (toLower format ["%1", _logic getVariable ["prepChoice", "false"]]) in ["true", "1"];
        // Players Can Call the Timing (#1232, arismagicgr): from the OPCOM Orders menu, players finish the preparations
        // early or ask for More Time minutes more, up to twice per objective; off by default
        private _prepPlayerTiming = (toLower format ["%1", _logic getVariable ["prepPlayerTiming", "false"]]) in ["true", "1"];
        private _prepMoreTime = ((parseNumber format ["%1", _logic getVariable ["prepMoreTimeMins", 10]]) max 1) * 60;
        // Preparation Tasks How Often (Eric and Will501 on Discord, 23 Oct): the share of attacks that get them
        private _prepOften = switch (toLower format ["%1", _logic getVariable ["prepOften", "all"]]) do { case "many": { 2/3 }; case "few": { 1/3 }; default { 1 } };
        // how many tasks an operation hands out (The Horny Latino on Discord, 20 Oct): Invasion preparation tasks per
        // objective, and Occupation clean-up tasks per capture. 0 and 0 (the default) keep one wiretap for Invasion and
        // every clean-up kind for Occupation
        private _opTasksMin = (parseNumber format ["%1", _logic getVariable ["opTasksMin", 0]]) max 0;
        private _opTasksMax = (parseNumber format ["%1", _logic getVariable ["opTasksMax", 0]]) max 0;
        // Tasks Only Against Known Enemy (A. Ares on Discord, 21 Oct): those tasks aim only at what this commander has
        // found, so they don't give hidden positions away; off by default
        private _opTasksKnownOnly = (toLower format ["%1", _logic getVariable ["opTasksKnownOnly", "false"]]) in ["true", "1"];
        // Battlefield Recon (Ando on Discord): an Invasion or Occupation commander finds out what is at an objective
        // before its assault goes in (intelCollect, intelReady); off by default
        private _intelCycle = (toLower format ["%1", _logic getVariable ["intelCycle", "false"]]) in ["true", "1"];
        // Recon By Special Forces Only (Spicy on Discord, #1167): with Battlefield Recon on, a recon goes only to special
        // forces groups, and waits for one rather than taking another group; off by default
        // Players' Recon Tasks (localjedi_. on Discord, 9 Dec): No keeps the players out of recon. The commander's own
        // ground and air recon carry on; it gives no recon task to players. On by default
        private _playerReconTasks = !((toLower format ["%1", _logic getVariable ["playerReconTasks", "true"]]) in ["false", "0"]);
        private _reconSpecOpsOnly = _intelCycle && {(toLower format ["%1", _logic getVariable ["reconSpecOpsOnly", "false"]]) in ["true", "1"]};
        // Targets Only What It Knows (A. Ares, #1141): an Invasion, Occupation or Assault commander counts an objective as
        // the enemy's, or under threat, only from enemies its side has seen or been told of; off by default
        private _knownTargets = (toLower format ["%1", _logic getVariable ["knownTargets", "false"]]) in ["true", "1"];
        private _intelConfidence = ((parseNumber format ["%1", _logic getVariable ["intelConfidence", 0.5]]) max 0) min 1;
        private _intelTimeout = ((parseNumber format ["%1", _logic getVariable ["intelTimeoutMins", 20]]) max 1) * 60;
        // Intel Markers: what it finds out is shown on its own side's maps (intelMarkers); off by default
        private _intelMarkers = (toLower format ["%1", _logic getVariable ["intelMarkers", "false"]]) in ["true", "1"];
        // Follow The Players Up (Occupation): no attack of its own; it garrisons what players clear (kawi0756, 25 Oct)
        private _followPlayers = (toLower format ["%1", _logic getVariable ["followPlayers", "false"]]) in ["true", "1"];
        // Hold Until Go: the commander orders nothing until an admin gives Go (see case "go")
        private _holdForGo = (toLower format ["%1", _logic getVariable ["holdForGo", "false"]]) in ["true", "1"];
        // Tactical Reinforcement Requests (A. Ares on Discord, 26 Oct): a group losing a fight asks for the nearest free group
        private _callForHelp = (toLower format ["%1", _logic getVariable ["callForHelp", "false"]]) in ["true", "1"];
        // Calls Need A Radio (#1189, AshTrayBY): NO, ANY or LR; read by groupHeard, callForHelp and the LAMBS calls
        private _radioCalls = toUpper format ["%1", _logic getVariable ["radioCalls", "NO"]];
        if !(_radioCalls in ["ANY", "LR"]) then { _radioCalls = "NO" };
        private _radioCustom = format ["%1", _logic getVariable ["radioCustom", ""]];
        // Players' Sightings (Jman, 7 Dec): what players' groups know of the enemy reaches the commander; on by default
        private _playerSightings = (toLower format ["%1", _logic getVariable ["playerSightings", "true"]]) in ["true", "1"];
        // Report Mission Critical Events (TheLogatron on Discord, 18 Nov): a few moments told to the side over the HQ radio
        private _keyMoments = (toLower format ["%1", _logic getVariable ["keyMoments", "false"]]) in ["true", "1"];
        // Force Report (Jman, 27 Nov): minutes between reports of the commander's own strength to its side, 0 for none
        private _forceReport = parseNumber format ["%1", _logic getVariable ["forceReport", "0"]];
        // Reconstitute Groups (ashtray_by on Discord, 13 Nov): a worn-out group is swapped for a fresh one and filled up at the rear
        private _relieveWorn = (toLower format ["%1", _logic getVariable ["relieveWorn", "true"]]) in ["true", "1"];
        // Stage Forward (#1236, arismagicgr): spare groups at objectives far behind the front move up to the held
        // objectives nearest it, so attacks set out from there; off by default
        private _stageForward = (toLower format ["%1", _logic getVariable ["stageForward", "false"]]) in ["true", "1"];
        // Frontline (Jman, 11 Dec): the front is where the objectives it holds meet those it doesn't. It attacks only
        // objectives within Front Depth metres of one it holds, defends the front first, and keeps Rear Garrison groups at
        // each objective far behind it while Stage Forward moves the rest up. C2ISTAR draws the front on the map
        private _frontDepth = format ["%1", _logic getVariable ["frontDepth", "1500"]];
        _frontDepth = if (_frontDepth == "") then { 1500 } else { (parseNumber _frontDepth) max 300 };
        private _frontRearKeep = format ["%1", _logic getVariable ["frontRearGarrison", "1"]];
        _frontRearKeep = if (_frontRearKeep == "") then { 1 } else { (round parseNumber _frontRearKeep) max 1 };
        // Fieldworks (#22, Jman 11 Dec): trenches the commander digs. Trenches at Held Objectives 0-20; Dig Along the
        // Front (Frontline), Distance Behind the Line and Front Trench Length; the obstacle belt, the floor grass and
        // what each trench costs from the force pool
        private _fieldTrenches = (round parseNumber format ["%1", _logic getVariable ["fieldTrenches", "0"]]) max 0 min 20;
        private _frontTrenches = (toLower format ["%1", _logic getVariable ["frontTrenches", "false"]]) in ["true", "1"];
        private _frontTrenchBack = format ["%1", _logic getVariable ["frontTrenchBack", "150"]];
        _frontTrenchBack = if (_frontTrenchBack == "") then { 150 } else { (parseNumber _frontTrenchBack) max 30 min 1000 };
        private _frontTrenchLength = format ["%1", _logic getVariable ["frontTrenchLength", "400"]];
        _frontTrenchLength = if (_frontTrenchLength == "") then { 400 } else { (parseNumber _frontTrenchLength) max 40 min 4000 };
        // Front Digs per Hour and Old Front Trenches: how fast a moved front is dug, and what happens to a front
        // trench the line has left behind (kept, filled in, or kept as a rear trench)
        private _frontDigsPerHour = format ["%1", _logic getVariable ["frontDigsPerHour", "6"]];
        _frontDigsPerHour = if (_frontDigsPerHour == "") then { 6 } else { (parseNumber _frontDigsPerHour) max 1 min 60 };
        private _oldFrontTrenches = toLower format ["%1", _logic getVariable ["oldFrontTrenches", "rear"]];
        if !(_oldFrontTrenches in ["keep", "fill", "rear"]) then { _oldFrontTrenches = "rear" };
        private _trenchBelt = switch (toLower format ["%1", _logic getVariable ["trenchBelt", "wire"]]) do { case "none": { 0 }; case "hedgehogs": { 2 }; default { 1 } };
        private _trenchFloorGrass = (toLower format ["%1", _logic getVariable ["trenchFloorGrass", "cut"]]) != "overgrown";
        private _trenchCost = format ["%1", _logic getVariable ["trenchCost", "1"]];
        _trenchCost = if (_trenchCost == "") then { 1 } else { (parseNumber _trenchCost) max 0 };
        // Rescue Downed Air Crews (Spicy on Discord, #1159): a motorised group fetches its own side's downed crews
        private _rescueAirCrews = (toLower format ["%1", _logic getVariable ["rescueAirCrews", "false"]]) in ["true", "1"];
        // Start From Ship (Ando on Discord, 24 Oct): the starting force is aboard a static ship and lands by helicopter
        private _shipStart = (toLower format ["%1", _logic getVariable ["shipStart", "false"]]) in ["true", "1"];
        private _shipInf = floor ((parseNumber format ["%1", _logic getVariable ["shipInfantry", 6]]) max 0);
        // motorised groups aboard too: their vehicles are flown ashore under heavy lift helicopters
        private _shipMot = floor ((parseNumber format ["%1", _logic getVariable ["shipMotorised", 0]]) max 0);
        // special forces groups aboard too (localjedi_ on Discord, #1277). They go ashore as infantry does, so they are
        // counted with the infantry aboard, and shipSpecOps says how many of those are special forces
        private _shipSpec = floor ((parseNumber format ["%1", _logic getVariable ["shipSpecOps", 0]]) max 0);
        // groups per wave and seconds between waves (TheLogatron on Discord, 26 Oct); 2 and 200 were the fixed pacing
        private _shipWaveSize = floor ((parseNumber format ["%1", _logic getVariable ["shipWaveSize", 2]]) max 1);
        private _shipWaveGap = (parseNumber format ["%1", _logic getVariable ["shipWaveGap", 200]]) max 0;
        // a wave waits while a player is this close to the ship (TheLogatron on Discord, 12 Nov); 1500 was the fixed
        // distance, 0 sends it whoever is near
        private _shipHoldRadius = (parseNumber format ["%1", _logic getVariable ["shipHoldRadius", 1500]]) max 0;
        // Go Ashore By (Start From Ship): "auto", by helicopter when the faction has its own, else by boat; "boats",
        // by boat first, by helicopter when there are no boats or no beach
        private _shipLandBy = toLower format ["%1", _logic getVariable ["shipLandBy", "auto"]];
        if !(_shipLandBy in ["auto", "boats"]) then { _shipLandBy = "auto" };
        // Phase 4: faction sources, all unioned below.
        //   factions       : multi-select listbox (primary UX,
        //                    ORIGINAL property so old `factions`
        //                    Edit data loads via multi-select
        //                    Load handler's CSV/array parser)
        //   factionsManual : Edit field (manual override for
        //                    unloaded mod factions)
        //   faction1-4     : hidden legacy slots, applied via
        //                    ALiVE_HiddenAttribute expression
        //                    so old missions that picked
        //                    factions through the pre-Phase-4
        //                    single-faction dropdowns still
        //                    work
        private _factions = [_logic getvariable ["factions",[]]] call ALiVE_fnc_parseArrayFromString;
        private _factionsManual = [_logic getvariable ["factionsManual",[]]] call ALiVE_fnc_parseArrayFromString;
        // Town-Only / Base-Only Factions (optional): a faction kept to civilian or to military objectives,
        // for example police in the towns and the army at the bases. Lower case, compared with each profile's faction.
        private _townFactions = ([_logic getvariable ["townFactions",""]] call ALiVE_fnc_parseArrayFromString) apply {toLower _x};
        private _baseFactions = ([_logic getvariable ["baseFactions",""]] call ALiVE_fnc_parseArrayFromString) apply {toLower _x};
        private _faction1 = _logic getvariable ["faction1",""];
        private _faction2 = _logic getvariable ["faction2",""];
        private _faction3 = _logic getvariable ["faction3",""];
        private _faction4 = _logic getvariable ["faction4",""];
        private _simultanObjectives = parseNumber format ["%1", _logic getvariable ["simultanObjectives",10]];
        private _minAgents = parseNumber format ["%1", _logic getvariable ["minAgents",2]];
        private _asymForceLimit = floor (parseNumber format ["%1", _logic getvariable ["asymForceLimit",-1]]);
        // Task Group Range: how far away a group can be when the asymmetric commander picks it for a town task (0 = no limit)
        private _asymTaskRange = (parseNumber format ["%1", _logic getvariable ["asymTaskRange",0]]) max 0;
        private _recruitCycleMin = (parseNumber format ["%1", _logic getvariable ["recruitCycleMin",30]]) max 0;
        // Harassing Fire (Eric on Discord, 22 Oct): an Asymmetric commander's mortar attacks, and the shortest wait between them
        private _harassFire = (toLower format ["%1", _logic getVariable ["asymHarassFire", "false"]]) in ["true", "1"];
        private _harassCycle = (parseNumber format ["%1", _logic getVariable ["asymHarassCycle", 20]]) max 1;
        private _recruitCycleMax = (parseNumber format ["%1", _logic getvariable ["recruitCycleMax",60]]) max _recruitCycleMin;

        private _recruitAttemptLimit = floor (parseNumber format ["%1", _logic getvariable ["recruitAttemptLimit",0]]);
        _recruitAttemptLimit = _recruitAttemptLimit max -1;

        private _recruitSuccessChance = ((parseNumber format ["%1", _logic getvariable ["recruitSuccessChance",50]]) max 0) min 100;
        // Chance a new Recruitment HQ raises a task to kill its recruiter (#426).
        private _recruiterTaskChance = ((parseNumber format ["%1", _logic getvariable ["recruiterTaskChance",0]]) max 0) min 100;
        // Recruiters: a recruiter in each Recruitment HQ, and killing him stops that town recruiting for a while.
        private _recruiters = (toLower format ["%1", _logic getvariable ["recruiters", "false"]]) in ["true", "1"];
        // ... his class (empty: an officer, as the HVT), his guards and how many recruitments a kill costs (#1088)
        private _recruiterClass = format ["%1", _logic getvariable ["recruiterClass", ""]];
        private _recruiterGuards = ((parseNumber format ["%1", _logic getvariable ["recruiterGuards", 2]]) max 0) min 8;
        private _recruiterSkips = ((parseNumber format ["%1", _logic getvariable ["recruiterSkips", 1]]) max 1) min 10;
        private _recruiterWalks = (toLower format ["%1", _logic getvariable ["recruiterWalks", "false"]]) in ["true", "1"];
        private _recruiterFlees = (toLower format ["%1", _logic getvariable ["recruiterFlees", "false"]]) in ["true", "1"];
        private _recruiterBoost = ((parseNumber format ["%1", _logic getvariable ["recruiterBoost", 1]]) max 1) min 2;
        // Frontline Minefields (#979): none, few or many.
        private _frontlineMinefields = toLower format ["%1", _logic getvariable ["frontlineMinefields","none"]];
        // Prepared Defences (#233): none, few or many.
        private _preparedDefences = toLower format ["%1", _logic getvariable ["preparedDefences","none"]];
        // Drone Support: none, few or many (read each pass by fnc_OPCOMdroneSupport)
        private _droneSupport = toLower format ["%1", _logic getvariable ["droneSupport","none"]];
        // Security Patrols (#1087): the share of reserve groups that patrol between rear objectives.
        private _securityPatrols = switch (toLower format ["%1", _logic getvariable ["securityPatrols","none"]]) do {
            case "few": { 0.25 }; case "some": { 0.5 }; case "many": { 0.75 }; default { 0 };
        };
        // Security Patrols mode (#1092): Objectives walks the rear objectives, Coverage walks the coldest ground; and the reach of a patrol from home in either
        private _securityPatrolMode = if ((toLower format ["%1", _logic getvariable ["securityPatrolMode","objectives"]]) == "coverage") then { "coverage" } else { "objectives" };
        private _securityPatrolReach = ((parseNumber format ["%1", _logic getvariable ["securityPatrolReach", 3000]]) max 500) min 10000;
        // read first on the profile simulator's busiest path, so a mission without Coverage pays nothing for it
        if (_securityPatrolMode == "coverage" && {_securityPatrols > 0}) then { ALiVE_coverageActive = true };
        // Coordinated Attacks (#207): on each leg of an attack the faster groups wait before setting off.
        private _arriveTogether = (toLower format ["%1", _logic getvariable ["arriveTogether","false"]]) == "true";
        // Preparation Fire (#207): the commander's guns fire on an objective's defenders before it is assaulted.
        private _prepFire = (toLower format ["%1", _logic getvariable ["prepFire","false"]]) == "true";
        // Flanking Attacks (A. Ares on Discord, 24 Oct): one group holds the defenders, the others go round the side.
        private _flanking = (toLower format ["%1", _logic getvariable ["flanking","false"]]) == "true";
        // Mech Inf Dismount (Spicy on Discord, 24 Nov): passengers get out 150-300 m short
        // of an objective they are sent to capture and go in on foot; they get back in for a later order further away.
        private _dismount = (toLower format ["%1", _logic getvariable ["dismount","true"]]) == "true";
        private _hostilityPresenceMultiplier = (parseNumber format ["%1", _logic getvariable ["hostilityPresenceMultiplier",1]]) max 0;
        private _hostilityInstallationMultiplier = (parseNumber format ["%1", _logic getvariable ["hostilityInstallationMultiplier",1]]) max 0;
        private _hostilityInstallationInterval = ((parseNumber format ["%1", _logic getvariable ["hostilityInstallationInterval",10]]) max 0) * 60;
        private _taskProfileCountOverridesRaw = _logic getvariable ["taskProfileCountOverrides",""];
        private _taskProfileTypeOverridesRaw = _logic getvariable ["taskProfileTypeOverrides",""];
        private _civicRecruitmentMultiplier = (parseNumber format ["%1", _logic getvariable ["civicRecruitmentMultiplier",1]]) max 0;
        private _civicInstallationMultiplier = (parseNumber format ["%1", _logic getvariable ["civicInstallationMultiplier",1]]) max 0;
        private _civicRetaliationChanceRaw = (parseNumber format ["%1", _logic getvariable ["civicRetaliationChance",0]]) max 0;
        private _civicRetaliationChance = if (_civicRetaliationChanceRaw >= 1) then {
            (_civicRetaliationChanceRaw min 100) / 100
        } else {
            _civicRetaliationChanceRaw min 1
        };
        private _civicRetaliationIntensity = (parseNumber format ["%1", _logic getvariable ["civicRetaliationIntensity",1]]) max 0;
        private _debug = ((_logic getvariable ["debug","false"]) == "true");
        private _persistent = ((_logic getvariable ["persistent","false"]) == "true");
        // The editor stores this as text, but a module made by script can hold a number, and
        // call compile on a number throws.
        private _reinforcements = _logic getvariable ["reinforcements","0.9"];
        if !(_reinforcements isEqualType 0) then {_reinforcements = call compile _reinforcements};
        // a percentage typed beside the dropdown wins when filled in (19 Oct 2026); 1 or less is read as a fraction
        private _reinforcementsTyped = format ["%1", _logic getVariable ["reinforcementsTyped", ""]];
        if (_reinforcementsTyped != "") then { _reinforcements = parseNumber _reinforcementsTyped; if (_reinforcements > 1) then { _reinforcements = _reinforcements / 100 } };
        // Reinforcements Match the Enemy (TheBigDog90 on Discord, 26 Oct): off by default, and never for an Asymmetric
        // commander, which has no reinforcement request
        private _reinforceMatchEnemy = ((toLower format ["%1", _logic getVariable ["reinforceMatchEnemy", "false"]]) in ["true", "1"]) && {_type != "asymmetric"};
        // These three are Military Logistics settings now (#1155). A Mil Log synced to this commander that sets
        // them wins; one left at Default ("") keeps what this commander has, which in an older mission is the value
        // saved on it before the move (the hidden attributes in CfgVehicles.hpp), else the defaults above
        private _thrFrom = "this commander";
        private _matchSet = false;
        {
            private _mlTyped = format ["%1", _x getVariable ["reinforceThresholdTyped", ""]];
            private _mlThr = format ["%1", _x getVariable ["reinforceThreshold", ""]];
            if (_thrFrom == "this commander") then {
                if (_mlTyped != "") then {
                    _reinforcements = parseNumber _mlTyped; if (_reinforcements > 1) then { _reinforcements = _reinforcements / 100 };
                    _thrFrom = "Military Logistics (typed)";
                } else {
                    if (_mlThr != "") then { _reinforcements = parseNumber _mlThr; _thrFrom = "Military Logistics" };
                };
            };
            // Default ("") leaves this commander's own; No ("false") and Yes ("true") set it, the first Mil Log that does
            private _mlMatch = toLower format ["%1", _x getVariable ["reinforceMatchEnemy", ""]];
            if (!_matchSet && {_mlMatch in ["true", "1", "false", "0"]}) then { _reinforceMatchEnemy = (_mlMatch in ["true", "1"]) && {_type != "asymmetric"}; _matchSet = true };
        } forEach ((synchronizedObjects _logic) select { typeOf _x == "ALiVE_mil_logistics" });
        ["OPCOM (%1) reinforcement request threshold %2 (from %3), match the enemy %4", _type, _reinforcements, _thrFrom, _reinforceMatchEnemy] call ALiVE_fnc_dump;
        private _roadblocks = (parseNumber format ["%1", _logic getvariable ["roadblocks",1]]) > 0;
        // Terrain Tie-break (16 Nov 2026): among objectives of equal priority, high ground and road junctions come first
        private _terrainPriority = ((toLower format ["%1", _logic getVariable ["terrainPriority", "false"]]) in ["true", "1"]) && {_type != "asymmetric"};
        // Installation Types (#1081): what an Asymmetric commander may set up, as lower-case keys
        private _insTypes = (toLower format ["%1", _logic getvariable ["asymInstallations", "factory,depot,recruit,ied,suicide,sabotage,ambush,roadblocks"]]) splitString ", ";
        // #697 Phase 2.1: AI-driven friendly destroy of enemy asymmetric
        // installations. Read the mode string here; the behavioural
        // implementation lands in follow-up commits (proximity first,
        // then objective-capture). Valid values: "off", "proximity",
        // "capture", "both". Default "proximity" preserves the nicer
        // UX the issue asked for without forcing "both" on mission-
        // makers upgrading.
        private _friendlyDisableMode = _logic getvariable ["asym_friendlyDisableInstallations","proximity"];
        // how many minutes friendly forces must stay near an installation before it counts as taken apart (#1230)
        private _friendlyDisableMinutes = parseNumber format ["%1", _logic getvariable ["asym_friendlyDisableMinutes", 5]];

        // Insurgency Event Messages (#1280): Hide on any insurgent commander keeps them from players for the mission.
        // Public, as the roadblock's message is sent by the player who cleared it
        if (_type == "asymmetric" && {(toLower format ["%1", _logic getVariable ["asym_eventMessages", "show"]]) == "hide"}) then {
            ALiVE_INS_hideEventMessages = true;
            publicVariable "ALiVE_INS_hideEventMessages";
            ["OPCOM (%1) insurgency event messages are hidden from players", _type] call ALiVE_fnc_dump;
        };

        // Issue #355 - asymmetric progressive recruitment. Controls
        // whether insurgent recruitment unlocks heavier vehicle
        // tiers as aggregate hostility rises. "off" preserves the
        // legacy infantry-only recruitment behaviour. Runtime
        // logic lives in fnc_INS_helpers.sqf's recruitment loop
        // + sampleOpcomHostility / classifyGroupTier /
        // buildTieredGroupRoster helpers.
        private _asymEscalationIntensity = _logic getvariable ["asym_escalationIntensity","off"];

        // #861: configurable per-OPCOM list of CfgVehicles parent
        // class names whose group entries are excluded from the
        // asymmetric tiered roster. Default matches the previous
        // hard-coded behaviour (no tanks / planes / helis / ships)
        // so existing missions keep working without a touch;
        // mission-makers running state-backed insurgent factions
        // can edit the comma-separated list to widen recruitment.
        private _asymExcludeRaw = _logic getVariable ["asym_excludeKinds", "Tank,Plane,Helicopter,Ship"];
        private _asymExcludeKinds = [];
        {
            private _t = _x;
            while {count _t > 0 && {(_t select [0, 1]) == " "}} do { _t = _t select [1] };
            while {count _t > 0 && {(_t select [count _t - 1, 1]) == " "}} do { _t = _t select [0, count _t - 1] };
            if (_t != "") then { _asymExcludeKinds pushBackUnique _t };
        } forEach ([_asymExcludeRaw, ","] call CBA_fnc_split);

        private _position = getposATL _logic;

        //Priority rule: if the Phase-4 sources (`factions`
        //multi-select and/or `factionsManual` free-text
        //override) have any non-empty entries, they are the
        //sole source of truth - the hidden legacy faction1-4
        //slots are IGNORED. Only when BOTH Phase-4 sources
        //are empty do we fall back to legacy slots (so
        //pre-Phase-4 missions that haven't been re-opened /
        //re-saved in the new Eden still run with their old
        //single-select picks).
        //
        //Previously this union'd all four sources, which let
        //pre-Phase-4 legacy defaults (typically "BLU_F" in
        //faction1) pollute the runtime faction list any time
        //a migrated mission's mission-maker picked a
        //different faction in the new multi-select. Priority
        //model means the mission-maker's explicit multi-
        //select choice is authoritative and the hidden
        //legacy data is inert until needed.
        //
        //All entries still deduped and filtered for empty /
        //"NONE" sentinel regardless of source.
        private _primary = _factions + _factionsManual;
        private _primaryNonEmpty = ({typeName _x == "STRING" && {_x != ""} && {_x != "NONE"}} count _primary) > 0;
        private _allFactionSources = if (_primaryNonEmpty) then {
            _primary
        } else {
            [_faction1, _faction2, _faction3, _faction4]
        };
        _factions = [];
        {
            if (typeName _x == "STRING" && {_x != ""} && {_x != "NONE"} && {!(_x in _factions)}) then {
                _factions pushBack _x;
            };
        } forEach _allFactionSources;

        //Pre-Phase-4 the implicit default came from faction1's
        //"BLU_F" defaultValue (the four single-faction slots
        //guaranteed _factions had at least one entry). Phase 4
        //preserves the same fallback so a misconfigured module
        //doesn't crash on the _factions select 0 below - just
        //logs a warning so the mission-maker can see they need
        //to populate Factions.
        private _usedDefaultFaction = _factions isEqualTo [];
        if (_usedDefaultFaction) then {
            _factions pushBack "BLU_F";
        };

        private _taskProfileCountOverrides = [_logic, "parseTaskProfileCountOverrides", _taskProfileCountOverridesRaw] call MAINCLASS;
        private _taskProfileTypeOverrides = [_logic, "parseTaskProfileTypeOverrides", _taskProfileTypeOverridesRaw] call MAINCLASS;

        // Outbreak: a faction listed as zombies answers the zombie side only once the Virtual AI module has set
        // it up, and that module may start after this one. Not forever: without a Virtual AI module nothing waits.
        // No sleep in these checks: on a hosted game's briefing screen mission time stands still,
        // so a sleep wouldn't return until the briefing ends and the commander would start late
        private _zombieWait = time + 60;
        waitUntil { !isNil "ALiVE_GAMEMODE" || {time > _zombieWait} };
        if ((missionNamespace getVariable ["ALiVE_GAMEMODE", ""]) == "outbreak") then {
            waitUntil { !isNil "ALiVE_zombieFactionsReady" || {time > _zombieWait} };
            if (isNil "ALiVE_zombieFactionsReady") then {
                ["ALiVE OPCOM - Outbreak: the Virtual AI module never set up the zombie factions, so %1 is read by its config side", _factions select 0] call ALiVE_fnc_dumpR;
            };
        };

        // determine side

        private _side = [(_factions select 0) call ALiVE_fnc_factionSide] call ALiVE_fnc_sideToSideText;
        if (_side == "NULL") then {
            ["ALiVE OPCOM init ERROR: AI Commander has invalid side. Factions = %1", _factions] call ALiVE_fnc_Dump;
            _side = "EAST";
        };

        // Outbreak: the zombie side is at war with every other side, so a human faction sharing it has the
        // mission's own side relations overruled, and its men are prey to the zombies and can't shoot back.
        if ((missionNamespace getVariable ["ALiVE_GAMEMODE", ""]) == "outbreak" && {_side == toUpper (missionNamespace getVariable ["ALiVE_ZOMBIESIDE", "EAST"])} && {((_factions apply { toLower _x }) - (missionNamespace getVariable ["ALiVE_zombieFactions", []])) isNotEqualTo []}) then {
            ["ALiVE OPCOM - Outbreak: AI Commander factions %1 are on %2, the zombie side. Zombies attack them and they can't shoot back, and the zombie side is at war with every other side. Put human factions on another side.", _factions, _side] call ALiVE_fnc_dumpR;
        };

        if (_side == "CIV" && {(missionNamespace getVariable ["ALiVE_GAMEMODE", ""]) == "outbreak"}) then {
            ["ALiVE OPCOM - Outbreak: AI Commander factions %1 are civilian and not listed as zombies on the Virtual AI module, so they'd command as civilians. List them under the zombie factions there.", _factions] call ALiVE_fnc_dumpR;
        };

        ([_side] call ALiVE_fnc_getSideAllegiances) params ["_sidesEnemy","_sidesFriendly"];
        // the helper only reports how the OTHER sides align, so our own side is
        // absent from both lists. The occupation analysis bins nearby profiles by
        // side membership, so ours has to be listed friendly - without it an
        // objective our own troops hold matches neither list, reads as unheld and
        // gets ordered attacked.
        _sidesFriendly pushBackUnique _side;

        // set custom name

        private _customName = if (isNil "_customNameParam" || _customNameParam == "") then {
            //set default Name as "[SIDE] Commander" if none provided for backwords compatibility
            format ["%1 Commander", [_side] call Alive_fnc_sideTextToLong]
        } else {
            _customNameParam
        };

        // the civilians' answers and C2ISTAR's tasks name drug labs once any commander has them
        if (_drugLabs) then { missionNamespace setVariable ["ALiVE_INS_drugLabsAny", true, true] };

        // A name the mission maker gave this commander is what its side's HQ radio messages open with
        // (ALIVE_fnc_radioBroadcast), on every machine. The first named commander of a side keeps it.
        if (!isNil "_customNameParam" && {_customNameParam isEqualType ""} && {_customNameParam != ""}) then {
            private _callsigns = missionNamespace getVariable ["ALiVE_commanderCallsigns", createHashMap];
            if !(_side in _callsigns) then {
                _callsigns set [_side, _customNameParam];
                missionNamespace setVariable ["ALiVE_commanderCallsigns", _callsigns, true];
            };
        };

        if (_usedDefaultFaction) then {
            [
                "ALiVE OPCOM init WARNING: AI Commander '%1' has no factions configured (Factions multi-select empty AND Additional Factions empty). Defaulting to ['BLU_F']. Pick at least one faction in the Factions multi-select to silence this.",
                _customName
            ] call ALiVE_fnc_Dump;
        };

        //Finally set common data

        private _opcomID = str (floor (_position select 0)) + str (floor (_position select 1));

        private _handler = [[
            ["class", QUOTE(MAINCLASS)],
            ["side", _side],
            ["factions", _factions],
            ["sidesenemy", _sidesEnemy],
            ["sidesfriendly", _sidesFriendly],
            ["position", _position],
            ["simultanobjectives", _simultanObjectives],
            ["minAgents", _minAgents],
            ["asymForceLimit", _asymForceLimit],
            ["asymTaskRange", _asymTaskRange],
            ["townFactions", _townFactions],
            ["baseFactions", _baseFactions],
            ["recruitCycleMin", _recruitCycleMin],
            ["harassFire", _harassFire],
            ["harassCycle", _harassCycle],
            // the first not before one interval has gone by
            ["harassNextAt", time + 60 * _harassCycle],
            ["recruitCycleMax", _recruitCycleMax],
            ["recruitAttemptLimit", _recruitAttemptLimit],
            ["recruitSuccessChance", _recruitSuccessChance],
            ["recruiterTaskChance", _recruiterTaskChance],
            ["recruiters", _recruiters],
            ["recruiterClass", _recruiterClass],
            ["recruiterGuards", _recruiterGuards],
            ["recruiterSkips", _recruiterSkips],
            ["recruiterWalks", _recruiterWalks],
            ["recruiterFlees", _recruiterFlees],
            ["recruiterBoost", _recruiterBoost],
            ["frontlineMinefields", _frontlineMinefields],
            ["preparedDefences", _preparedDefences],
            ["droneSupport", _droneSupport],
            ["securityPatrols", _securityPatrols],
            ["securityPatrolMode", _securityPatrolMode],
            ["securityPatrolReach", _securityPatrolReach],
            ["arriveTogether", _arriveTogether],
            ["prepFire", _prepFire],
            ["flanking", _flanking],
            ["dismount", _dismount],
            ["hostilityPresenceMultiplier", _hostilityPresenceMultiplier],
            ["hostilityInstallationMultiplier", _hostilityInstallationMultiplier],
            ["hostilityInstallationInterval", _hostilityInstallationInterval],
            ["taskProfileCountOverrides", _taskProfileCountOverrides],
            ["taskProfileTypeOverrides", _taskProfileTypeOverrides],
            ["civicRecruitmentMultiplier", _civicRecruitmentMultiplier],
            ["civicInstallationMultiplier", _civicInstallationMultiplier],
            ["civicRetaliationChance", _civicRetaliationChance],
            ["civicRetaliationIntensity", _civicRetaliationIntensity],
            ["opcomID", _opcomID],
            ["debug", _debug],
            ["persistent", _persistent],
            ["module", _logic],
            ["reinforcements", _reinforcements],
            ["reinforceMatchEnemy", _reinforceMatchEnemy],
            ["asym_occupation", _occupation],
            ["controltype", _type],
            ["intelchance", _intelChance],
            ["hvt", _hvt],
            ["occPauseMins", _occPauseMins],
            ["assaultWaveMins", _assaultWaveMins],
            ["assaultWaveGroups", _assaultWaveGroups],
            ["assaultTargets", _assaultTargets],
            ["assaultOrder", _assaultOrder],
            ["assaultPocketRadius", _assaultPocketRadius],
            // Invasion and Occupation both (A. Ares on Discord, 22 Oct); the type is checked when an attack is picked,
            // so a commander switched from one to the other part way through keeps it
            ["prepTasks", _prepTasks],
            ["prepChoice", _prepChoice],
            ["prepPlayerTiming", _prepPlayerTiming],
            ["prepMoreTime", _prepMoreTime],
            ["prepOften", _prepOften],
            ["prepTimeout", _prepTimeout],
            ["opTasksMin", _opTasksMin],
            ["opTasksMax", _opTasksMax],
            ["opTasksKnownOnly", _opTasksKnownOnly],
            ["intelCycle", _intelCycle],
            ["reconSpecOpsOnly", _reconSpecOpsOnly],
            ["playerReconTasks", _playerReconTasks],
            ["knownTargets", _knownTargets],
            ["intelConfidence", _intelConfidence],
            ["intelTimeout", _intelTimeout],
            ["intelMarkers", _intelMarkers],
            ["followPlayers", _followPlayers],
            ["callForHelp", _callForHelp],
            ["radioCalls", _radioCalls],
            ["radioCustom", _radioCustom],
            ["playerSightings", _playerSightings],
            ["keyMoments", _keyMoments],
            ["relieveWorn", _relieveWorn],
            ["stageForward", _stageForward],
            ["frontDepth", _frontDepth],
            ["frontRearKeep", _frontRearKeep],
            ["fieldTrenches", _fieldTrenches],
            ["frontTrenches", _frontTrenches],
            ["frontTrenchBack", _frontTrenchBack],
            ["frontTrenchLength", _frontTrenchLength],
            ["frontDigsPerHour", _frontDigsPerHour],
            ["oldFrontTrenches", _oldFrontTrenches],
            ["trenchBelt", _trenchBelt],
            ["trenchFloorGrass", _trenchFloorGrass],
            ["trenchCost", _trenchCost],
            ["rescueAirCrews", _rescueAirCrews],
            // true while it waits for Go; only "go" clears it, so the empty-server pause and the save menu can't lift it
            ["startPaused", false],
            // per group: [peak men, men last pass, time of the last loss, time it last asked]; runtime only, not saved
            ["helpState", createHashMap],
            // per group that was answered: [enemy, helpers, time]
            ["helpSent", createHashMap],
            // per group: calls in a row nobody could answer, for the player task after the third
            ["helpUnanswered", createHashMap],
            // the force aboard as [infantry, motorised, 0 x 6], in getForceStrength's order; checked after the handler is made
            ["shipStart", _shipStart],
            ["shipAboard", [_shipInf + _shipSpec, _shipMot, 0, 0, 0, 0, 0, 0]],
            ["shipSpecOps", _shipSpec],
            ["shipWaveSize", _shipWaveSize],
            ["shipWaveGap", _shipWaveGap],
            ["shipHoldRadius", _shipHoldRadius],
            ["shipLandBy", _shipLandBy],
            // waves whose vehicles no helicopter could lift: three and the motorised groups are left out
            ["shipMotRefused", 0],
            // motorised waves that came back empty with no reason given (enemy at the landing, the lift throttled):
            // six in a row and the motorised groups are left out, so ordinary reinforcement can start again
            ["shipMotWaits", 0],
            ["shipPads", []],
            ["shipEvents", []],
            ["shipSent", createHashMap],
            ["shipLaunchBusy", false],
            ["shipBeachheadID", ""],
            ["roadblocks", _roadblocks],
            ["terrainPriority", _terrainPriority],
            ["insTypes", _insTypes],
            ["drugLabs", _drugLabs],
            ["drugSmugglers", _drugSmugglers],
            ["friendlyDisableMode", _friendlyDisableMode],
            ["friendlyDisableMinutes", _friendlyDisableMinutes max 0],
            ["asymEscalationIntensity", _asymEscalationIntensity],
            ["asymExcludeKinds", _asymExcludeKinds],
            ["name", _customName],
            ["objectives", []],
            ["objectivesByID", createHashMap],
            ["profileObjectiveAssignment", createHashMap],
            ["pendingorders", []]
        ]] call ALIVE_fnc_hashCreate;

        // the name this commander goes by in the RPT (#1151): its side, its variable name when it has one, and its
        // factions, so two commanders on one side can be told apart
        private _logVar = vehicleVarName _logic;
        [_handler, "logName", format ["%1%2 (%3)", _side, [" " + _logVar, ""] select (_logVar == ""), _factions joinString ", "]] call ALiVE_fnc_HashSet;

        _logic setVariable ["handler", _handler];

        //Add to OPCOM_instances global array for easier access

        // In one unbroken step: commanders start side by side, and one could find the list missing, the other make
        // it and add itself, then the first make it again and wipe the other out. That commander then went unsaved,
        // so a restart rebuilt its objectives from scratch (KH, 26 Nov: both commanders logged as m_73).
        isNil {
            if (isnil "OPCOM_instances") then {
                OPCOM_instances = [];
            };
            private _index = OPCOM_instances pushback _handler;
            missionnamespace setvariable [format ["OPCOM_%1", _index], _handler];
        };
        // what each commander fights, published for players' tablets: on a dedicated server OPCOM_instances is the
        // server's alone, so C2ISTAR's enemy faction filter found nothing there and listed every faction (NeisAEL on
        // Discord, 23 Oct)
        ALiVE_OPCOM_factionsPublic = (OPCOM_instances select { _x isEqualType [] }) apply { [[_x, "sidesenemy", []] call ALiVE_fnc_HashGet, [_x, "factions", []] call ALiVE_fnc_HashGet] };
        publicVariable "ALiVE_OPCOM_factionsPublic";
        if (_playerSightings) then { ["server"] call ALiVE_fnc_OPCOMPlayerSightings };

        // Start From Ship: find the ship and its helipads, and check the force can leave it; any gap starts on land
        if (_shipStart) then {
            private _why = "";
            private _ship = objNull;
            if !(_type in ["invasion", "occupation", "frontline"]) then {
                _why = "which needs an Invasion, Occupation or Frontline commander";
            } else {
                _ship = [nil, "findStartShip", _position] call ALiVE_fnc_OPCOM;
                if (isNull _ship) then { _why = "but no ship lies within 400 m of the module" };
                if (_why == "" && {(allMissionObjects "ALiVE_mil_logistics") isEqualTo []}) then { _why = "but there is no Military Logistics module to fly the force ashore" };
            };
            // the transport helicopters are checked at the first wave, once Military Logistics has added any of its own
            if (_why != "") exitWith {
                ["AI Commander '%1' is set to Start From Ship, %2; starting on land instead", _customName, _why] call ALiVE_fnc_dumpR;
                [_handler, "shipStart", false] call ALiVE_fnc_hashSet;
                [_handler, "shipAboard", [0, 0, 0, 0, 0, 0, 0, 0]] call ALiVE_fnc_hashSet;
            };
            // the helipads are memory points on the ship's parts (helipad_1_pos to helipad_6_pos on the EF ship)
            private _pads = [];
            // the ship's own objects: the deck search below takes only these as deck
            private _own = [_ship] + (attachedObjects _ship);
            private _parts = (getArray (configFile >> "CfgVehicles" >> typeOf _ship >> "multiStructureParts")) apply { if (_x isEqualType []) then { _x select 0 } else { _x } };
            _parts = _parts select { _x isEqualType "" };
            {
                private _part = nearestObjects [getPosASL _ship, [_x], 400] param [0, objNull];
                if (!isNull _part) then {
                    _own pushBackUnique _part;
                    for "_i" from 1 to 6 do {
                        private _rel = _part selectionPosition [format ["helipad_%1_pos", _i], "Memory"];
                        if (_rel isNotEqualTo [0, 0, 0]) then {
                            private _p = _part modelToWorldWorld _rel;
                            _pads pushBack [_p select 0, _p select 1, (_p select 2) + 1];
                        };
                    };
                };
            } forEach _parts;
            // no helipad points (the base game carrier and destroyer, A. Ares on Discord, 24 Oct): flat open deck found by
            // looking straight down on the ship, up to 6 spots 30 m apart. The ship's middle 20 m up, used before, is
            // inside the carrier's hull and the destroyer's superstructure. Only the ship's own deck counts: anything else
            // flat nearby (a Naval Legends invisible platform carrying a gun, 150 m from the ship on Utah, 4 Dec) or
            // standing on the deck reads as no deck there.
            if (_pads isEqualTo []) then {
                private _c = getPosASL _ship;
                private _down = {
                    private _h = lineIntersectsSurfaces [[_this select 0, _this select 1, (_c select 2) + 80], [_this select 0, _this select 1, (_c select 2) - 2], objNull, objNull, true, 1, "GEOM", "NONE"];
                    if (_h isEqualTo []) exitWith { -999 };
                    (_h select 0) params ["_hitPos", "", "_hitObj", "_hitParent"];
                    if ((_hitObj in _own) || {_hitParent in _own}) then { _hitPos select 2 } else { -999 }
                };
                private _flat = [];
                for "_dx" from -200 to 200 step 10 do {
                    for "_dy" from -200 to 200 step 10 do {
                        private _p = [(_c select 0) + _dx, (_c select 1) + _dy];
                        private _z = _p call _down;
                        if (_z > (_c select 2) + 3 && {[0, 45, 90, 135, 180, 225, 270, 315] findIf { abs ((([_p select 0, _p select 1, 0] getPos [7, _x]) call _down) - _z) > 0.6 } < 0}) then {
                            _flat pushBack [_p select 0, _p select 1, _z + 1];
                        };
                    };
                };
                {
                    private _p = _x;
                    if (count _pads < 6 && {_pads findIf { (_x distance2D _p) < 30 } < 0}) then { _pads pushBack _p };
                } forEach _flat;
                if (_pads isNotEqualTo []) then { ["OPCOM SHIP - AI Commander '%1': %2 has no helipad points, %3 flat spots found on deck: %4", _customName, typeOf _ship, count _pads, _pads apply { _x apply { round _x } }] call ALiVE_fnc_dump } else {
                    // no flat open deck (a Naval Legends ship): the ship's own deck straight below its middle, flat or not, so
                    // the men made there stand on it rather than fall from 20 m up
                    private _z = [_c select 0, _c select 1] call _down;
                    if (_z > -999) then { _pads = [[_c select 0, _c select 1, _z + 1]] };
                    ["OPCOM SHIP - AI Commander '%1': %2 has no helipad points and no flat open deck; the force gathers %3", _customName, typeOf _ship,
                        ["20 m above the ship's middle", format ["on the deck at its middle, %1 m up", round (_z + 1)]] select (_z > -999)] call ALiVE_fnc_dump;
                };
            };
            if (_pads isEqualTo []) then { private _p = getPosASL _ship; _pads = [[_p select 0, _p select 1, (_p select 2) + 20]] };
            [_handler, "shipPads", _pads] call ALiVE_fnc_hashSet;
            [_handler, "shipHandle", [typeOf _ship, getPosASL _ship, netId _ship]] call ALiVE_fnc_hashSet;
            ["OPCOM SHIP - AI Commander '%1' starts aboard %2 (%3): %4 parts, %5 helipads, aboard %6", _customName, typeOf _ship, netId _ship, count _parts, count _pads, [_handler, "shipAboard"] call ALiVE_fnc_hashGet] call ALiVE_fnc_dump;
        };

        // Issue #697 Phases 2.2 + 2.3: periodic scan lets
        // friendly AI automatically disable this OPCOM's
        // asymmetric installations (IED factory / Recruitment HQ
        // / Weapons depot) via two independent triggers -
        // proximity presence (friendly units within ~150 m of
        // the installation) and objective capture (a friendly
        // OPCOM has a "defending" objective overlapping the
        // insurgent objective). Gated on asymmetric controltype
        // AND friendlyDisableMode != "off" - the validator
        // function itself decides which trigger branch to run
        // per the mode value. Loop self-terminates when the
        // OPCOM's module logic is deleted - the dispose path
        // calls deleteVehicle _module, so `isNull _module`
        // becomes true on the next wake and the loop breaks.
        if (_type == "asymmetric" && {_friendlyDisableMode != "off"}) then {
            [_handler] spawn {
                params ["_handler"];
                private _SCAN_INTERVAL = 30; // seconds between scans
                while {true} do {
                    sleep _SCAN_INTERVAL;
                    private _module = [_handler, "module", objNull] call ALiVE_fnc_HashGet;
                    if (isNull _module) exitWith {};
                    [_handler] call ALIVE_fnc_OPCOMfriendlyDisableInstallations;
                };
            };
        };

        // An insurgent commander marks the civilians its groups have been among, every minute
        if (_type == "asymmetric") then {
            [_handler] spawn {
                params ["_handler"];
                while {true} do {
                    sleep 60;
                    private _module = [_handler, "module", objNull] call ALiVE_fnc_HashGet;
                    if (isNull _module) exitWith {};
                    if (!isNil "ALiVE_fnc_INS_contactSweep") then { [_handler] call ALiVE_fnc_INS_contactSweep };
                };
            };
        };

        // Tactical Reinforcement Requests: a minute-by-minute check of the commander's own groups. Not for an insurgent
        // commander: insurgency.fsm has no contact response to reuse. Quiet while the commander is paused
        if (_callForHelp && {_type != "asymmetric"}) then {
            [_handler] spawn {
                params ["_handler"];
                sleep 120; // let scanTroops fill the pools first
                while {true} do {
                    sleep 60;
                    private _module = [_handler, "module", objNull] call ALiVE_fnc_HashGet;
                    if (isNull _module) exitWith {};
                    // and not while Dug In, which sends nobody out after a contact (the stance can change mid-mission)
                    if (!([_handler, "pause", false] call ALiVE_fnc_HashGet) && {([_handler, "controltype", ""] call ALiVE_fnc_HashGet) != "dugin"}) then {
                        // each pass runs on its own and is waited for: a script error in one pass (a group record
                        // read while it was being cleared) ends that pass only, not the loop
                        private _pass = [_handler] spawn { [_this select 0, "callForHelp"] call ALiVE_fnc_OPCOM };
                        waitUntil { sleep 1; scriptDone _pass };
                    };
                };
            };
        };

        // Reconstitute Groups: a minute-by-minute look at the commander's groups, after 5 minutes for the first orders to go
        // out. Not for an insurgent commander, and quiet while paused or Dug In, which keeps everyone where they are
        if (_relieveWorn && {_type != "asymmetric"}) then {
            [_handler] spawn {
                params ["_handler"];
                sleep 300;
                while {true} do {
                    sleep 60;
                    private _module = [_handler, "module", objNull] call ALiVE_fnc_HashGet;
                    if (isNull _module) exitWith {};
                    if (!([_handler, "pause", false] call ALiVE_fnc_HashGet) && {([_handler, "controltype", ""] call ALiVE_fnc_HashGet) != "dugin"}) then {
                        // each pass runs on its own and is waited for: a script error in one pass (a group record
                        // read while it was being cleared) ends that pass only, not the loop
                        private _pass = [_handler] spawn { [_this select 0, "relieveWorn"] call ALiVE_fnc_OPCOM };
                        waitUntil { sleep 1; scriptDone _pass };
                    };
                };
            };
        };

        // Reinforcements left at the drop point (#1211): a minute-by-minute look for groups Military Logistics left
        // holding one, handed to the reserve of an objective the commander holds. Not for an insurgent commander, and
        // quiet while paused or Dug In
        if (_type != "asymmetric") then {
            [_handler] spawn {
                params ["_handler"];
                sleep 300;
                while {true} do {
                    sleep 60;
                    private _module = [_handler, "module", objNull] call ALiVE_fnc_HashGet;
                    if (isNull _module) exitWith {};
                    if (!([_handler, "pause", false] call ALiVE_fnc_HashGet) && {([_handler, "controltype", ""] call ALiVE_fnc_HashGet) != "dugin"}) then {
                        [_handler, "adoptDropIdle"] call ALiVE_fnc_OPCOM;
                    };
                };
            };
        };

        // an attack or defence left with none of its groups goes back to be ordered again (emptyOrderSweep)
        [_handler] spawn {
            params ["_handler"];
            sleep 120;
            while {true} do {
                private _module = [_handler, "module", objNull] call ALiVE_fnc_HashGet;
                if (isNull _module) exitWith {};
                if (!([_handler, "pause", false] call ALiVE_fnc_HashGet)
                    && {([_handler, "controltype", ""] call ALiVE_fnc_HashGet) in ["invasion", "occupation", "assault", "frontline", "dugin"]}) then {
                    [_handler, "emptyOrderSweep"] call ALiVE_fnc_OPCOM;
                };
                sleep 60;
            };
        };

        // Stage Forward (#1236): every 5 minutes, after the first 10, spare groups at the rear move up to the front. Not
        // for an insurgent commander, and quiet while paused or Dug In. A Frontline commander always does it, so the loop
        // runs for any commander (one can be switched to Frontline later) and looks at the type each time
        [_handler] spawn {
            params ["_handler"];
            sleep 600;
            while {true} do {
                private _module = [_handler, "module", objNull] call ALiVE_fnc_HashGet;
                if (isNull _module) exitWith {};
                private _now = [_handler, "controltype", ""] call ALiVE_fnc_HashGet;
                if (!([_handler, "pause", false] call ALiVE_fnc_HashGet)
                    && {_now == "frontline" || {([_handler, "stageForward", false] call ALiVE_fnc_HashGet) && {_now in ["invasion", "occupation", "assault", "frontline"]}}}) then {
                    [_handler, "stageForward"] call ALiVE_fnc_OPCOM;
                };
                sleep 300;
            };
        };

        // The front line is worked out for all commanders together, from the frame handler, and their rows with it.
        [_handler, "startFront"] call ALiVE_fnc_OPCOM;

        // Fieldworks (#22): the trenches this commander digs, and those a saved mission had, dug again. Trenches at
        // Held Objectives (0-20): a straight 60 m trench in front of an objective it holds, facing the nearest
        // enemy-held objective (or the nearest enemy group), the objective nearest the enemy first, one a pass. A
        // Frontline commander with Dig Along the Front also lines its front line: segments of up to 40 m set back
        // Distance Behind the Line toward its own side, each dug once it has stood still for 15 min, up to Front
        // Trench Length in all. Each costs Force Pool Cost per Trench from its side's force pool (nothing is dug
        // when the pool is short), at most Front Digs per Hour. Only front trenches within 300 m of where the line now
        // puts them count against the length; one left further behind for half an hour is kept, filled in (Old Front
        // Trenches: Fill In, out of every player's sight) or kept as a rear trench. Nothing is dug within the spawn
        // radius of a player. Every 5 minutes, after the first 3. Not for an insurgent commander (one switched to it keeps what it dug)
        [_handler] spawn {
            params ["_handler"];
            private _tooFew = createHashMap;
            private _seen = createHashMap;
            private _begun = time;
            // front digs in the last hour, and since when each front trench has been behind the line
            private _frontDigTimes = [];
            private _behind = createHashMap;
            sleep 30;
            while {true} do {
                private _module = [_handler, "module", objNull] call ALiVE_fnc_HashGet;
                if (isNull _module) exitWith {};
                private _sideText = [_handler, "side", "EAST"] call ALiVE_fnc_HashGet;
                private _side = [_sideText] call ALiVE_fnc_sideTextToObject;
                private _type = [_handler, "controltype", ""] call ALiVE_fnc_HashGet;
                private _id = [_handler, "opcomID", ""] call ALiVE_fnc_HashGet;
                private _trenches = [_handler, "trenches", []] call ALiVE_fnc_HashGet;
                private _belt = [_handler, "trenchBelt", 1] call ALiVE_fnc_HashGet;
                private _grass = [_handler, "trenchFloorGrass", true] call ALiVE_fnc_HashGet;
                private _cost = [_handler, "trenchCost", 1] call ALiVE_fnc_HashGet;
                private _faction = ([_handler, "factions", []] call ALiVE_fnc_HashGet) param [0, ""];
                if (_faction isEqualType []) then { _faction = _faction param [0, ""] };
                private _log = [_handler, "logName", _sideText] call ALiVE_fnc_HashGet;

                // a saved mission's trenches first (checked every pass, so a load that finishes late is picked up).
                // Players near one at load see it dug: it was there
                private _saved = [_handler, "trenchesSaved", []] call ALiVE_fnc_HashGet;
                if (_saved isNotEqualTo []) then {
                    [_handler, "trenchesSaved", []] call ALiVE_fnc_HashSet;
                    {
                        _x params [["_e0", [0,0,0]], ["_e1", [0,0,0]], ["_dir", 0], ["_len", 60], ["_sb", 1], ["_sg", true], ["_kind", "held"], ["_oid", ""], ["_joints", [[], []]], ["_wType", "trench"], ["_wBy", ""], ["_wAt", 0], ["_wUid", ""]];
                        // a War Room, player or Zeus dug position (#1264) is planned by its type; everything else is a straight trench
                        private _plan = if (_wType == "trench") then {
                            [[(_e0 vectorAdd _e1) vectorMultiply 0.5, _dir, _len, _oid, true, false, _joints, ["", format ["%1-front-", _id]] select (_kind in ["front", "rear"])], "plan"] call ALiVE_fnc_OPCOMtrenches
                        } else {
                            [[(_e0 vectorAdd _e1) vectorMultiply 0.5, _dir, _wType, _oid, true, false, false], "planWork"] call ALiVE_fnc_OPCOMtrenches
                        };
                        if ((_plan get "veto") == "") then {
                            _plan set ["cutGrass", _sg];
                            _plan set ["belt", _sb];
                            private _record = [[_plan], "build"] call ALiVE_fnc_OPCOMtrenches;
                            _record set ["kind", _kind];
                            if (_kind in ["warroom", "player", "zeus"]) then { _record set ["type", _wType]; _record set ["by", _wBy]; _record set ["dugAt", _wAt]; _record set ["uid", _wUid]; _record set ["length", _len] };
                            _trenches pushBack _record;
                            ["OPCOM %1: saved trench at %2 dug again", _log, mapGridPosition _e0] call ALiVE_fnc_dump;
                        } else {
                            // the ground can't take it now (another mod's terrain, a changed map): it still counts
                            _trenches pushBack (createHashMapFromArray [["oid", _oid], ["ends", [_e0, _e1]], ["dir", _dir], ["length", _len], ["belt", _sb], ["cutGrass", _sg],
                                ["kind", _kind], ["type", _wType], ["by", _wBy], ["dugAt", _wAt], ["uid", _wUid], ["orig", []], ["keys", []], ["pieces", []], ["hidden", []]]);
                            ["OPCOM %1: saved trench at %2 not dug again: %3", _log, mapGridPosition _e0, _plan get "veto"] call ALiVE_fnc_dump;
                        };
                    } forEach _saved;
                    [_handler, "trenches", _trenches] call ALiVE_fnc_HashSet;
                };

                private _go = _type != "asymmetric" && {time - _begun >= 180} && {!([_handler, "pause", false] call ALiVE_fnc_HashGet)};
                private _heldStates = ["defend", "defending", "reserve", "reserving", "idle"];
                private _objectives = ([_handler, "objectives", []] call ALiVE_fnc_HashGet) select { !([_x, "deleted", false] call ALiVE_fnc_HashGet) };
                private _dugAt = _trenches apply { private _e = _x get "ends"; ((_e select 0) vectorAdd (_e select 1)) vectorMultiply 0.5 };
                private _fnc_dig = {
                    params ["_plan", "_kind", "_what"];
                    if !([[_faction, _cost], "spendPool"] call ALiVE_fnc_OPCOMtrenches) exitWith {
                        ["OPCOM %1: no trench %2: the force pool is too low (it costs %3)", _log, _what, _cost] call ALiVE_fnc_dump;
                        false
                    };
                    _plan set ["cutGrass", _grass];
                    _plan set ["belt", _belt];
                    private _record = [[_plan], "build"] call ALiVE_fnc_OPCOMtrenches;
                    _record set ["kind", _kind];
                    _trenches pushBack _record;
                    _dugAt pushBack (((_record get "ends") select 0) vectorAdd ((_record get "ends") select 1) vectorMultiply 0.5);
                    [_handler, "trenches", _trenches] call ALiVE_fnc_HashSet;
                    ["OPCOM %1: trench of %2 m dug %3, facing %4, %5 vertices, %6 pieces (%7)", _log, round (_plan get "length"), _what, round (_plan get "dir"),
                        count (_record get "orig"), count (_record get "pieces"), [_record get "set", "no pieces"] select ((_record get "set") == "")] call ALiVE_fnc_dump;
                    true
                };

                // Trenches at Held Objectives
                private _max = [_handler, "fieldTrenches", 0] call ALiVE_fnc_HashGet;
                if (_go && {_max > 0} && {({(_x getOrDefault ["kind", "held"]) == "held"} count _trenches) < _max}) then {
                    private _held = _objectives select {
                        private _oid = [_x, "objectiveID", ""] call ALiVE_fnc_HashGet;
                        ([_x, "opcom_state", ""] call ALiVE_fnc_HashGet) in _heldStates
                        && {(_trenches findIf { (_x get "oid") == _oid }) < 0}
                        && {time - (_tooFew getOrDefault [_oid, -1e6]) > 1800}
                    };
                    // where the enemy is: the centres of objectives hostile commanders hold
                    private _enemyPos = [];
                    {
                        private _o = _x;
                        private _oSide = [[_o, "side", "EAST"] call ALiVE_fnc_HashGet] call ALiVE_fnc_sideTextToObject;
                        if ((_side getFriend _oSide) < 0.6) then {
                            {
                                if (([_x, "opcom_state", ""] call ALiVE_fnc_HashGet) in _heldStates) then { _enemyPos pushBack ([_x, "center", [0,0,0]] call ALiVE_fnc_HashGet) };
                            } forEach ([_o, "objectives", []] call ALiVE_fnc_HashGet);
                        };
                    } forEach (missionNamespace getVariable ["OPCOM_instances", []]);
                    private _foes = ((missionNamespace getVariable ["OPCOM_instances", []]) apply { [_x, "side", ""] call ALiVE_fnc_HashGet }) select { _x != "" && {(_side getFriend ([_x] call ALiVE_fnc_sideTextToObject)) < 0.6} };
                    // the objective of ours nearest the enemy, within 3 km of it, first; not one with a trench close by
                    private _best = []; private _bestD = 3000;
                    {
                        private _c = [_x, "center", [0,0,0]] call ALiVE_fnc_HashGet;
                        private _size = ([_x, "size", 150] call ALiVE_fnc_HashGet) max 100;
                        if ((_dugAt findIf { (_x distance2D _c) < (_size + 60) }) < 0) then {
                            private _toward = [];
                            private _d = 1e9;
                            { if ((_x distance2D _c) < _d) then { _d = _x distance2D _c; _toward = _x } } forEach _enemyPos;
                            if (_toward isEqualTo []) then {
                                {
                                    private _near = [_c, 3000, [_x, "entity"]] call ALIVE_fnc_getNearProfiles;
                                    { private _p = [_x, "position", [0,0,0]] call ALiVE_fnc_HashGet; if ((_p distance2D _c) < _d) then { _d = _p distance2D _c; _toward = _p } } forEach _near;
                                } forEach _foes;
                            };
                            if (_toward isNotEqualTo [] && {_d < _bestD}) then { _bestD = _d; _best = [_x, _c, _toward, _size] };
                        };
                    } forEach _held;
                    if (_best isNotEqualTo []) then {
                        _best params ["_objective", "_c", "_toward", "_size"];
                        private _oid = [_objective, "objectiveID", ""] call ALiVE_fnc_HashGet;
                        private _dir = _c getDir _toward;
                        // 20 m beyond the edge facing the enemy, or the nearest spot along that edge that takes it
                        private _plan = createHashMap; private _veto = "";
                        {
                            _x params ["_out", "_shift"];
                            _plan = [[(_c getPos [_size + _out, _dir]) getPos [_shift, _dir + 90], _dir, 60, _oid, false], "plan"] call ALiVE_fnc_OPCOMtrenches;
                            _veto = _plan get "veto";
                            if (_veto == "" || {(_veto find "player") >= 0} || {(_veto find "terrain cell") >= 0}) exitWith {};
                        } forEach [[20, 0], [20, 30], [20, -30], [40, 0], [20, 60], [20, -60], [40, 30], [40, -30]];
                        if (_veto != "") then {
                            // a player close by is waited out; anything about the ground waits half an hour
                            if ((_veto find "player") < 0) then { _tooFew set [_oid, time] };
                            ["OPCOM %1: no trench in front of %2: %3", _log, mapGridPosition _c, _veto] call ALiVE_fnc_dump;
                        } else {
                            [_plan, "held", format ["in front of %1", mapGridPosition _c]] call _fnc_dig;
                        };
                    };
                };

                // Dig Along the Front (Frontline)
                if (_go && {_type == "frontline"} && {[_handler, "frontTrenches", false] call ALiVE_fnc_HashGet}) then {
                    private _row = ((missionNamespace getVariable ["ALiVE_frontLiveRows", []]) select { (_x select 0) == _id }) param [0, []];
                    private _heldPos = (_objectives select { ([_x, "opcom_state", ""] call ALiVE_fnc_HashGet) in _heldStates }) apply { [_x, "center", [0,0,0]] call ALiVE_fnc_HashGet };
                    if (_row isNotEqualTo [] && {_heldPos isNotEqualTo []}) then {
                        private _home = [0, 0, 0];
                        { _home = _home vectorAdd [_x select 0, _x select 1, 0] } forEach _heldPos;
                        _home = _home vectorMultiply (1 / count _heldPos);
                        private _back = [_handler, "frontTrenchBack", 150] call ALiVE_fnc_HashGet;
                        private _cap = [_handler, "frontTrenchLength", 400] call ALiVE_fnc_HashGet;
                        private _segs = [];
                        { _segs append ([[_x, _home, _back, 40, 3], "frontSegments"] call ALiVE_fnc_OPCOMtrenches) } forEach (_row select 2);
                        // a segment counts as still when one at the same spot (to 50 m) and facing (to 15 deg) was there before
                        private _now = createHashMap;
                        {
                            _x params ["_c", "_dir"];
                            private _k = format ["%1_%2_%3", round ((_c select 0) / 50), round ((_c select 1) / 50), round (_dir / 15)];
                            _now set [_k, [(_seen getOrDefault [_k, [time]]) select 0, _x]];
                        } forEach _segs;
                        _seen = _now;
                        // how far a point is from the current line (any of its pieces)
                        private _fnc_lineDist = {
                            params ["_p"];
                            private _best = 1e9;
                            {
                                private _line = _x;
                                for "_i" from 0 to (count _line - 2) do {
                                    private _p0 = [(_line select _i) select 0, (_line select _i) select 1, 0];
                                    private _p1 = [(_line select (_i + 1)) select 0, (_line select (_i + 1)) select 1, 0];
                                    private _d = _p1 vectorDiff _p0;
                                    private _l2 = (_d vectorDotProduct _d) max 0.01;
                                    private _k = ((((_p vectorDiff _p0) vectorDotProduct _d) / _l2) max 0) min 1;
                                    _best = _best min (_p distance2D (_p0 vectorAdd (_d vectorMultiply _k)));
                                };
                            } forEach (_row select 2);
                            _best
                        };
                        // only the front trenches within 300 m of where the line now puts them count against its length; one the line has left
                        // behind for half an hour is kept, filled in (out of every player's sight) or becomes a rear trench
                        private _far = _back + 300;
                        private _old = [_handler, "oldFrontTrenches", "rear"] call ALiVE_fnc_HashGet;
                        private _spawnR = missionNamespace getVariable ["ALIVE_spawnRadius", 300];
                        if !(_spawnR isEqualType 0) then { _spawnR = 300 };
                        private _dugLen = 0;
                        private _gone = [];
                        {
                            if ((_x getOrDefault ["kind", ""]) == "front") then {
                                private _e = _x get "ends";
                                private _mid = ((_e select 0) vectorAdd (_e select 1)) vectorMultiply 0.5;
                                private _k = _x get "oid";
                                if (([[_mid select 0, _mid select 1, 0]] call _fnc_lineDist) <= _far) then {
                                    _dugLen = _dugLen + (_x getOrDefault ["length", 40]);
                                    _behind deleteAt _k;
                                } else {
                                    private _since = _behind getOrDefault [_k, time];
                                    _behind set [_k, _since];
                                    if (time - _since >= (missionNamespace getVariable ["ALiVE_OPCOM_frontBehind", 1800])) then {
                                        switch (_old) do {
                                            case "fill": {
                                                if (([_mid, _spawnR max 300] call ALiVE_fnc_anyPlayersInRange) == 0) then {
                                                    [[_x], "restore"] call ALiVE_fnc_OPCOMtrenches;
                                                    _gone pushBack _x;
                                                    _behind deleteAt _k;
                                                    ["OPCOM %1: front trench at %2 filled in, the front has moved on", _log, mapGridPosition _mid] call ALiVE_fnc_dump;
                                                };
                                            };
                                            case "rear": {
                                                _x set ["kind", "rear"];
                                                _behind deleteAt _k;
                                                ["OPCOM %1: front trench at %2 kept as a rear trench, the front has moved on", _log, mapGridPosition _mid] call ALiVE_fnc_dump;
                                            };
                                            default {};
                                        };
                                    };
                                };
                            };
                        } forEach _trenches;
                        if (_gone isNotEqualTo []) then {
                            _trenches = _trenches - _gone;
                            _dugAt = _trenches apply { private _e = _x get "ends"; ((_e select 0) vectorAdd (_e select 1)) vectorMultiply 0.5 };
                            [_handler, "trenches", _trenches] call ALiVE_fnc_HashSet;
                        };
                        _frontDigTimes = _frontDigTimes select { time - _x < 3600 };
                        private _perHour = [_handler, "frontDigsPerHour", 6] call ALiVE_fnc_HashGet;
                        private _digs = 0;
                        {
                            _y params ["_since", "_seg"];
                            _seg params ["_c", "_dir", "_l", ["_jS", []], ["_jE", []]];
                            if (_digs < 3 && {count _frontDigTimes < _perHour} && {_dugLen + _l <= _cap} && {time - _since >= (missionNamespace getVariable ["ALiVE_OPCOM_frontSettle", 900])} && {time - (_tooFew getOrDefault [_x, -1e6]) > 1800}
                                && {(_dugAt findIf { (_x distance2D _c) < 30 }) < 0}) then {
                                private _plan = [[_c, _dir, _l, format ["%1-front-%2", _id, _x], false, false, [_jS, _jE], format ["%1-front-", _id]], "plan"] call ALiVE_fnc_OPCOMtrenches;
                                private _veto = _plan get "veto";
                                // too steep where the line puts it (FLM, 12 Dec: on Stratis nearly every spot was): try a little
                                // nearer the enemy or further back, then a little along, for a stretch of flatter ground. A moved
                                // stretch stands alone, so it doesn't share its corners with the next one
                                private _c0 = _c;
                                if ((_veto find "the ground falls") >= 0) then {
                                    private _fw = [sin _dir, cos _dir, 0]; private _al = [cos _dir, -(sin _dir), 0];
                                    {
                                        private _cS = (_c vectorAdd (_fw vectorMultiply (_x select 0))) vectorAdd (_al vectorMultiply (_x select 1));
                                        if ((_dugAt findIf { (_x distance2D _cS) < 30 }) >= 0) then { continue };
                                        private _pS = [[_cS, _dir, _l, format ["%1-front-%2-%3", _id, round (_cS select 0), round (_cS select 1)], false, false, [[], []], format ["%1-front-", _id]], "plan"] call ALiVE_fnc_OPCOMtrenches;
                                        if ((_pS get "veto") == "") exitWith { _plan = _pS; _veto = ""; _c = _cS };
                                    } forEach [[-25, 0], [25, 0], [-50, 0], [50, 0], [0, -20], [0, 20], [-25, -20], [-25, 20]];
                                };
                                if (_veto != "") then {
                                    if ((_veto find "player") < 0) then { _tooFew set [_x, time] };
                                    // tried again at every pass while the spot stays unsuitable, so only with the commander's debug on
                                    if ([_handler, "debug", false] call ALiVE_fnc_HashGet) then { ["OPCOM %1: no front trench at %2: %3", _log, mapGridPosition _c, _veto] call ALiVE_fnc_dump };
                                } else {
                                    if ([_plan, "front", format ["along the front at %1%2", mapGridPosition _c, ["", format [", %1 m from where the line put it, that ground being too steep", round (_c distance2D _c0)]] select ((_c distance2D _c0) > 1)]] call _fnc_dig) then { _dugLen = _dugLen + _l; _digs = _digs + 1; _frontDigTimes pushBack time };
                                };
                            };
                        } forEach _seen;
                    };
                };

                // Manning: each trench or dug position this commander dug, and each a War Room or Zeus dug for its side, is held by
                // one infantry group given the garrison command on its firing positions (a placement module's garrisons close by
                // take them too). The group holding a trench's objective is tried first, then the groups of objectives within
                // 600 m that the commander is holding back to defend or in reserve, nearest first (those it is least likely to
                // send on an attack), then the nearest group within 500 m under no other command. A group the commander gives
                // another order, or that dies, lets the trench go, and another is looked for five minutes later
                // (ALiVE_OPCOM_trenchReman). Saved and loaded trenches are manned again the same way
                if !([_handler, "pause", false] call ALiVE_fnc_HashGet) then {
                    {
                        private _rec = _x;
                        private _e = _rec get "ends";
                        private _mid = ((_e select 0) vectorAdd (_e select 1)) vectorMultiply 0.5;
                        if ((_rec getOrDefault ["manBy", ""]) != "") then {
                            private _was = _rec get "manBy";
                            if ([[_rec], "release"] call ALiVE_fnc_OPCOMtrenches) then {
                                _rec set ["manFree", time];
                                ["OPCOM %1: group %2 left the trench at %3 after %4 min", _log, _was, mapGridPosition _mid, round ((time - (_rec getOrDefault ["manSince", time])) / 60)] call ALiVE_fnc_dump;
                            };
                        } else {
                            if ((_rec getOrDefault ["kind", "held"]) in ["held", "front", "rear", "warroom", "zeus"]
                                && {(_rec getOrDefault ["posts", []]) isNotEqualTo []}
                                && {time - (_rec getOrDefault ["manFree", -1e6]) > (missionNamespace getVariable ["ALiVE_OPCOM_trenchReman", 300])}) then {
                                private _oid = _rec getOrDefault ["oid", ""];
                                private _o = _objectives findIf { ([_x, "objectiveID", ""] call ALiVE_fnc_HashGet) == _oid };
                                private _section = if (_o < 0) then { [] } else { +([_objectives select _o, "section", []] call ALiVE_fnc_HashGet) };
                                private _pool = (_objectives select {
                                    ([_x, "opcom_state", ""] call ALiVE_fnc_HashGet) in ["defend", "defending", "reserve", "reserving"]
                                        && {(([_x, "center", [0, 0, 0]] call ALiVE_fnc_HashGet) distance2D _mid) < 600}
                                }) apply { [(([_x, "center", [0, 0, 0]] call ALiVE_fnc_HashGet) distance2D _mid), _x] };
                                _pool sort true;
                                { { _section pushBackUnique _x } forEach ([_x select 1, "section", []] call ALiVE_fnc_HashGet) } forEach _pool;
                                private _by = [[_rec, _sideText, _section, 500], "man"] call ALiVE_fnc_OPCOMtrenches;
                                if (_by != "") then {
                                    ["OPCOM %1: group %2 sent to man the trench at %3 (%4 firing positions)", _log, _by, mapGridPosition _mid, count (_rec get "posts")] call ALiVE_fnc_dump;
                                } else {
                                    _rec set ["manFree", time];
                                    // asked again every 5 minutes for each empty trench, so only with the commander's debug on
                                    if ([_handler, "debug", false] call ALiVE_fnc_HashGet) then { ["OPCOM %1: no group free to man the trench at %2", _log, mapGridPosition _mid] call ALiVE_fnc_dump };
                                };
                            };
                        };
                    } forEach _trenches;
                };
                sleep (missionNamespace getVariable ["ALiVE_OPCOM_trenchPass", 300]);
            };
        };

        // Rescue Downed Air Crews: C2ISTAR's CSAR watcher hands over a crew nobody can be tasked to rescue, and asks
        // first only while this is set. Without C2ISTAR nothing spots the crews, which is said once.
        if (_rescueAirCrews && {_type != "asymmetric"}) then {
            ALiVE_opcom_rescueAirCrews = true;
            [_handler] spawn {
                params ["_handler"];
                sleep 120;
                if (isNil "ALIVE_taskHandler") then {
                    ["OPCOM RESCUE - %1: Rescue Downed Air Crews is on but there is no C2ISTAR module, so no downed crew will be spotted", [_handler, "side", ""] call ALiVE_fnc_HashGet] call ALiVE_fnc_dumpR;
                };
            };
        };

        // Force Report: the first report after one interval, then every interval; none while paused
        if (_forceReport > 0) then {
            [_handler, _forceReport * 60] spawn {
                params ["_handler", "_gap"];
                while {true} do {
                    sleep _gap;
                    private _module = [_handler, "module", objNull] call ALiVE_fnc_HashGet;
                    if (isNull _module) exitWith {};
                    if !([_handler, "pause", false] call ALiVE_fnc_HashGet) then { [_handler, "forceReport"] call ALiVE_fnc_OPCOM };
                };
            };
        };

        // Security Patrols (#1087): every 2 minutes, once the commander has had 10 to settle its reserves
        if (_securityPatrols > 0) then {
            [_handler] spawn {
                params ["_handler"];
                sleep 600;
                while {true} do {
                    private _module = [_handler, "module", objNull] call ALiVE_fnc_HashGet;
                    if (isNull _module) exitWith {};
                    if !([_handler, "pause", false] call ALiVE_fnc_HashGet) then {
                        [_handler] call ALIVE_fnc_OPCOMsecurityPatrols;
                    };
                    sleep 120;
                };
            };
        };

        // Drone Support: every 30 s; the pass itself does nothing while the setting is None, so it can be
        // changed during the mission
        [_handler] spawn {
            params ["_handler"];
            private _state = createHashMap;
            sleep 60;
            while {true} do {
                private _module = [_handler, "module", objNull] call ALiVE_fnc_HashGet;
                if (isNull _module) exitWith {};
                if !([_handler, "pause", false] call ALiVE_fnc_HashGet) then {
                    [_handler, _state] call ALIVE_fnc_OPCOMdroneSupport;
                };
                sleep 30;
            };
        };

        // Strike Drones (#1328): the same, but with the setting on None nothing is started, so it can't be turned on during
        // the mission. The list is read by the artillery module, for the requests it shares
        private _droneModule = [_handler, "module", objNull] call ALiVE_fnc_HashGet;
        if ((["level", [_droneModule]] call ALIVE_fnc_OPCOMstrikeDrone) isNotEqualTo []) then {
            isNil {
                if (isNil "ALiVE_strikeDroneCommanders") then { ALiVE_strikeDroneCommanders = [] };
                ALiVE_strikeDroneCommanders pushBackUnique _droneModule;
            };
            private _ways = ["ways", [_droneModule]] call ALIVE_fnc_OPCOMstrikeDrone;
            if (_ways isEqualTo ["ARTILLERY"] && {!(["ALiVE_mil_artillery"] call ALiVE_fnc_isModuleAvailable)}) then {
                ["ALiVE OPCOM %1 - Strike Drones only share the artillery's requests, but there is no Military Artillery module, so none will be sent",
                    [_handler, "logName", ""] call ALiVE_fnc_HashGet] call ALiVE_fnc_dump;
            };
            if (_ways isNotEqualTo ["ARTILLERY"]) then {
                [_handler, _droneModule] spawn {
                    params ["_handler", "_module"];
                    private _state = createHashMap;
                    sleep 75;
                    while { !isNull _module } do {
                        ["pass", [_handler, _state]] call ALIVE_fnc_OPCOMstrikeDrone;
                        sleep 30;
                    };
                };
            };
        };

        if (["ALiVE_mil_c2istar"] call ALIVE_fnc_isModuleAvailable) then {
            // G2 intel pipeline setup for each synced C2ISTAR.
            // Wrapped in a spawn because the waituntil on the
            // C2ISTAR's startupComplete flag otherwise blocks
            // this OPCOM's init: C2ISTAR's own init can take
            // ~14 s (player-side resolution + static data
            // loading), and holding OPCOM init open that long
            // locks the module init phase. Latent bug -
            // previously masked because the C2ISTAR USAGE text
            // told mission-makers never to sync it, so the
            // foreach saw an empty list. Now that the USAGE
            // text recommends syncing (per the issue that
            // surfaced this), the wait is actually reached.
            // Asynchronous G2 creation is safe: OPCOM's init
            // doesn't consume the G2 reference; it's only used
            // later by the "listen" / spotrep paths which no-op
            // while G2 is nil (_G2 getVariable checks handle
            // absence gracefully).
            [_logic, _handler, _side] spawn {
                params ["_logic", "_handler", "_side"];
                {
                    if (typeof _x == "ALiVE_mil_c2istar") then {
                        waituntil {_x getVariable ["startupComplete",false]};
                        
                        // Read opcomIntelSides from the SPECIFIC C2ISTAR
                        // that's synced to this OPCOM (the foreach
                        // iteration variable), not the global ALIVE_MIL_C2ISTAR
                        // singleton - the global tracks only the
                        // last-initialised module and would skip per-
                        // sync configuration in a multi-C2ISTAR mission.
                        private _displayIntel = [_x,"displayIntel"] call ALiVE_fnc_C2ISTAR;
                        private _opcomIntelSides = [_x,"opcomIntelSides"] call ALiVE_fnc_C2ISTAR;
                        if (_displayIntel && {_side in _opcomIntelSides}) then {
                            private _G2 = [nil,"create", [_handler]] call ALiVE_fnc_G2;
                            [_G2,"start"] call ALiVE_fnc_G2;
                            [_handler,"G2", _G2] call ALiVE_fnc_hashSet;
                        };
                    };
                } foreach (synchronizedObjects _logic);
            };
        };

        //Spread Intel Information for this OPCOMs side
        missionnamespace setvariable [
            format ["ALiVE_MIL_OPCOM_INTELCHANCE_%1", [_side] call ALiVE_fnc_SideTextToObject],
            _intelChance,
            true
        ];
        // and the chance from its HVTs and group leaders (#1229), -1 when they take the one above
        missionnamespace setvariable [
            format ["ALiVE_MIL_OPCOM_INTELCHANCE_LEADER_%1", [_side] call ALiVE_fnc_SideTextToObject],
            _intelChanceLeaders,
            true
        ];

        // find synced CQB modules, wait for their init to finish, store them
        private _syncedCQBModules = (synchronizedObjects _logic) select {typeof _x == "ALiVE_mil_cqb"};
        {
            waituntil { _x getVariable ["startupComplete", false] };
        } foreach _syncedCQBModules;

        [_handler,"CQB", _syncedCQBModules] call ALiVE_fnc_HashSet;

        //Set dynamic data depending on type, like section sizes
        switch (_type) do {
            // Frontline attacks and defends with Invasion's numbers; where it may attack is what differs
            case ("invasion");
            case ("frontline") : {
                [_handler, "sectionsamount_attack", 4] call ALiVE_fnc_HashSet;
                [_handler, "sectionsamount_reserve", 1] call ALiVE_fnc_HashSet;
                [_handler, "sectionsamount_defend", 2] call ALiVE_fnc_HashSet;
            };
            case ("occupation") : {
                [_handler, "sectionsamount_attack", 4] call ALiVE_fnc_HashSet;
                [_handler, "sectionsamount_reserve", 1] call ALiVE_fnc_HashSet;
                [_handler, "sectionsamount_defend", 5] call ALiVE_fnc_HashSet;
            };
            // Dug In (WoodenPlankGames, Discord 30 Oct): never attacks. Defend is 5 as on Occupation: a section of 5
            // or more may call on groups holding another objective, which is how they come to help (they're sent
            // back after), and parked vehicles are never called
            case ("dugin") : {
                [_handler, "sectionsamount_attack", 0] call ALiVE_fnc_HashSet;
                [_handler, "sectionsamount_reserve", 1] call ALiVE_fnc_HashSet;
                [_handler, "sectionsamount_defend", 5] call ALiVE_fnc_HashSet;
            };
            // Assault: a wave is Groups Per Wave groups (0, every free group); defence and reserve as on Invasion
            case ("assault") : {
                [_handler, "sectionsamount_attack", [_assaultWaveGroups, 99] select (_assaultWaveGroups == 0)] call ALiVE_fnc_HashSet;
                [_handler, "sectionsamount_reserve", 1] call ALiVE_fnc_HashSet;
                [_handler, "sectionsamount_defend", 2] call ALiVE_fnc_HashSet;
            };
            case ("asymmetric") : {
                [_handler, "sectionsamount_attack", 1] call ALiVE_fnc_HashSet;
                [_handler, "sectionsamount_reserve", 1] call ALiVE_fnc_HashSet;
                [_handler, "sectionsamount_defend", 1] call ALiVE_fnc_HashSet;

                //initialise INS helpers
                call ALiVE_fnc_INS_helpers;

                // Issue #355: build a tiered group roster
                // per faction now that the INS helpers are
                // loaded. Each call to
                // ALiVE_fnc_INS_buildTieredGroupRoster
                // walks the faction's CfgGroups, classifies
                // each group via INS_classifyGroupTier
                // (excludes tanks/jets/helis/ships), and
                // buckets the rest into infantry/light/medium.
                // Cached on the handler so the recruitment
                // loop picks from the pre-built roster each
                // cycle instead of re-walking CfgGroups.
                private _tieredGroupRoster = [] call ALiVE_fnc_hashCreate;
                private _excludeKinds = [_handler, "asymExcludeKinds", ["Tank", "Plane", "Helicopter", "Ship"]] call ALiVE_fnc_HashGet;
                // With Recruit Only What Placements Place on (off by default), recruitment follows the
                // placement modules synced to this commander: when every one of them places no AA, no group
                // carrying an AA vehicle is recruited, and when every one sets Armour or Mechanised to 0, no
                // wheeled APC is. Military Placement's blank means "calculated", so only a
                // typed 0 counts there; Custom Military Objective's 0 already means none.
                private _placements = (synchronizedObjects _logic) select { typeOf _x in ["ALiVE_mil_placement", "ALiVE_mil_placement_custom"] };
                private _dropKinds = [];
                private _follow = (toLower format ["%1", _logic getVariable ["asym_recruitFollowsPlacements", "false"]]) in ["true", "1"];
                if (_follow && {_placements isNotEqualTo []}) then {
                    private _zero = {
                        params ["_module", "_key", "_blankIsZero"];
                        private _v = _module getVariable [_key, ""];
                        if (_v isEqualType 0) exitWith { _v == 0 };
                        _v = _v splitString " " joinString "";
                        if (_v == "") exitWith { _blankIsZero };
                        parseNumber _v == 0
                    };
                    if ((_placements findIf { !([_x, "aaCount", true] call _zero) }) < 0) then { _dropKinds pushBack "aa" };
                    if ((_placements findIf {
                        private _cmp = typeOf _x == "ALiVE_mil_placement_custom";
                        !([_x, "customArmourCount", _cmp] call _zero) && {!([_x, "customMechanisedCount", _cmp] call _zero)}
                    }) < 0) then { _dropKinds pushBack "apc" };
                    if (_dropKinds isNotEqualTo []) then {
                        ["ALiVE OPCOM asymmetric recruits follow the %1 synced placement modules: no %2", count _placements, _dropKinds apply { toUpper _x }] call ALiVE_fnc_dump;
                    };
                };
                {
                    private _factionRoster = [_x, _excludeKinds, _dropKinds] call ALiVE_fnc_INS_buildTieredGroupRoster;
                    [_tieredGroupRoster, _x, _factionRoster] call ALiVE_fnc_hashSet;
                    ["ALiVE OPCOM asymmetric recruits for %1: %2 infantry, %3 light, %4 medium groups", _x, count (_factionRoster select 0), count (_factionRoster select 1), count (_factionRoster select 2)] call ALiVE_fnc_dump;
                } foreach _factions;
                [_handler,"tieredGroupRoster", _tieredGroupRoster] call ALiVE_fnc_HashSet;
                [_handler,"escalationLevel", "infantry"] call ALiVE_fnc_HashSet;

                private _syncedCQBModules = [_handler,"CQB", []] call ALiVE_fnc_HashGet;
                [_syncedCQBModules] call ALiVE_fnc_resetCQB;
            };
        };

        ([_handler, ["sectionsamount_attack","sectionsamount_defend","sectionsamount_reserve"]] call ALiVE_fnc_hashGetMany) params [
            "_sectionAmountAttack",
            "_sectionAmountDefend",
            "_sectionAmountReserve"
        ];

        private _attackSectionCount = [_handler,"getTaskProfileCount", ["attack", _sectionAmountAttack]] call MAINCLASS;
        private _defendSectionCount = [_handler,"getTaskProfileCount", ["defend", _sectionAmountDefend]] call MAINCLASS;
        private _reserveSectionCount = [_handler,"getTaskProfileCount", ["reserve", _sectionAmountReserve]] call MAINCLASS;

        [_handler,"sectionsamount_attack", _attackSectionCount] call ALiVE_fnc_HashSet;
        [_handler,"sectionsamount_defend", _defendSectionCount] call ALiVE_fnc_HashSet;
        [_handler,"sectionsamount_reserve", _reserveSectionCount] call ALiVE_fnc_HashSet;

        /*
        CONTROLLER  - coordination
        */

        if !(["ALiVE_sys_profile"] call ALiVE_fnc_isModuleAvailable) exitwith {
            ["No Virtual AI system module was found! Please use this module in your mission!"] call ALIVE_fnc_dumpR;
        };

        //Wait for virtual profiles ready, output debug for tracing mission makers errors (like forgetting Virtual AI System module)
        //Checked every second, but logged at once and then only every 30 seconds
        private _waitFrom = diag_tickTime;
        private _waitSaid = -1e9;
        while {
            (isnil "ALiVE_ProfileHandler") || { !([ALiVE_ProfileSystem,"startupComplete",false] call ALIVE_fnc_hashGet) }
        } do {
            if (diag_tickTime - _waitSaid >= 30) then {
                _waitSaid = diag_tickTime;
                ["OPCOM Waiting for Virtual AI System... (%1 s so far)", round (_waitSaid - _waitFrom)] call ALiVE_fnc_dump;
            };
            sleep 1;
        };

        //Wait for sector grid to be ready
        //waituntil {["OPCOM Waiting for Sector Grid System..."] call ALiVE_fnc_dump; count (([([ALIVE_sectorGrid, "positionToSector", [1,1,0]] call ALIVE_fnc_sectorGrid),"data"] call ALIVE_fnc_hashGet) select 1) > 0};

        private _objectives = [];
        private _fromSave = false;

        // The starting forces are saved under a name built from this commander's
        // position, which only it knows. Passing it makes it known to Clear Current
        // Mission's Data, and moves a save from before saves were kept per map to
        // this map's name before the load below reads it.
        [format ["-OPCOM_%1-starting-forces", [_handler,"opcomID"] call CBA_fnc_hashGet]] call ALiVE_fnc_storeMigrate;
        // the high value target and the operation in hand are saved the same way, so Clear Current Mission's Data
        // has to know their names too, or a cleared mission loads a dead target and a leftover pause. Both came after
        // saves were kept per map, so there is nothing old to move: listing the names is enough, without two more
        // passes over the store.
        if (isNil "ALiVE_storeSuffixes") then { ALiVE_storeSuffixes = [] };
        ALiVE_storeSuffixes pushBackUnique format ["-OPCOM_%1-hvt", [_handler,"opcomID"] call CBA_fnc_hashGet];
        ALiVE_storeSuffixes pushBackUnique format ["-OPCOM_%1-opstate", [_handler,"opcomID"] call CBA_fnc_hashGet];
        ALiVE_storeSuffixes pushBackUnique format ["-OPCOM_%1-ship", [_handler,"opcomID"] call CBA_fnc_hashGet];
        ALiVE_storeSuffixes pushBackUnique format ["-OPCOM_%1-trenches", [_handler,"opcomID"] call CBA_fnc_hashGet];
        ALiVE_storeSuffixes pushBackUnique format ["-OPCOM_%1-strength", [_handler,"opcomID"] call CBA_fnc_hashGet];

        //Load Data from DB
        if (_persistent && { !isNil "ALIVE_sys_data" } && {!ALIVE_sys_data_DISABLED}) then {
            _objectives = [_handler,"loadObjectivesDB"] call MAINCLASS;
            _fromSave = count _objectives > 0;

            ["OPCOM loaded %1 objectives from DB!", count _objectives] call ALiVE_fnc_dump;
            // why none came back, debug or not: no objectives part in the save, an empty one, or none of this commander's
            if (_objectives isEqualTo []) then {
                private _raw = if (isNil QGVAR(OBJECTIVES_DB_LOAD)) then { false } else { GVAR(OBJECTIVES_DB_LOAD) param [0, false] };
                private _why = if !(_raw isEqualType [] && {count _raw > 2} && {(_raw select 2) isEqualType []}) then {
                    "the save has NO objectives part (missing); a first start has none"
                } else {
                    if ((_raw select 2) isEqualTo []) then { "the save's objectives part is EMPTY" } else { format ["the save holds %1 objectives, none of them this commander's", count (_raw select 2)] }
                };
                ["OPCOM %1 - no saved objectives: %2, so its objectives are made afresh", [_handler,"opcomID",""] call CBA_fnc_hashGet, _why] call ALiVE_fnc_dump;
            };
        
            // Load starting forces
            // records taken over from a moved module (loadObjectivesDB) are read under its old id until the next save
            private _from = [_handler,"adoptedFrom",""] call ALiVE_fnc_HashGet;
            private _key = format ["%1-OPCOM_%2-starting-forces", ([""] call ALiVE_fnc_storeKeys) select 0, [_handler,"opcomID"] call CBA_fnc_hashGet];
            private _result = [GVAR(DATAHANDLER),"read", ["mil_opcom", [], _key]] call ALIVE_fnc_Data;
            if (!(_result isEqualType []) && {_from != ""}) then { _result = [GVAR(DATAHANDLER),"read", ["mil_opcom", [], format ["%1-OPCOM_%2-starting-forces", ([""] call ALiVE_fnc_storeKeys) select 0, _from]]] call ALIVE_fnc_Data };

            if (_result isEqualType []) then {
                private _startingForces = [_result,"data"] call CBA_fnc_hashGet;
                // the original starting strength, which a capture's rise or cut is counted from (fnc_ML OPCOM_CAPTURE)
                private _base = [_result, "base"] call CBA_fnc_hashGet;
                // "baseFrom" marks an original taken from a strength scan; a save without it either had no original or
                // copied it from the starting strength saved (b2030a7b), which may already have been raised
                if (isNil "_base" || {!(_base isEqualType [])} || {count _base != 8} || {([_result, "baseFrom", ""] call CBA_fnc_hashGet) != "scan"}) then {
                    // A save from before the original was kept (#1202) can carry a starting strength raised by every
                    // capture with no limit. The commander then always looked short and kept asking for reinforcements
                    // that stood idle at its drop point, and each restart kept them. The first strength scan after this
                    // load sets the starting strength and its original afresh (scanTroops), as at a first start.
                    [_handler, "startForceStrengthSaved", _startingForces] call CBA_fnc_hashSet;
                } else {
                    [_handler,"startForceStrength", _startingForces] call CBA_fnc_hashSet;
                    [_handler, "startForceStrengthBase", _base] call CBA_fnc_hashSet;
                };
            };

            // The high value target, so a saved mission doesn't place a second one
            _key = format ["%1-OPCOM_%2-hvt", ([""] call ALiVE_fnc_storeKeys) select 0, [_handler,"opcomID"] call CBA_fnc_hashGet];
            _result = [GVAR(DATAHANDLER),"read", ["mil_opcom", [], _key]] call ALIVE_fnc_Data;
            if (!(_result isEqualType []) && {_from != ""}) then { _result = [GVAR(DATAHANDLER),"read", ["mil_opcom", [], format ["%1-OPCOM_%2-hvt", ([""] call ALiVE_fnc_storeKeys) select 0, _from]]] call ALIVE_fnc_Data };
            if (_result isEqualType [] && {!isNil {[_result,"data"] call CBA_fnc_hashGet}}) then {
                [_handler,"hvtRecord", [_result,"data"] call CBA_fnc_hashGet] call CBA_fnc_hashSet;
            };

            // the operation in hand at the save (The Horny Latino on Discord, 21 Oct: a pause's clean-up tasks were
            // gone after a load, and the commander moved straight on): its pause and preparations carry on
            _key = format ["%1-OPCOM_%2-opstate", ([""] call ALiVE_fnc_storeKeys) select 0, [_handler,"opcomID"] call CBA_fnc_hashGet];
            _result = [GVAR(DATAHANDLER),"read", ["mil_opcom", [], _key]] call ALIVE_fnc_Data;
            if (!(_result isEqualType []) && {_from != ""}) then { _result = [GVAR(DATAHANDLER),"read", ["mil_opcom", [], format ["%1-OPCOM_%2-opstate", ([""] call ALiVE_fnc_storeKeys) select 0, _from]]] call ALIVE_fnc_Data };
            if (_result isEqualType [] && {!isNil {[_result,"data"] call CBA_fnc_hashGet}}) then {
                [_handler, "opResume", [_result,"data"] call CBA_fnc_hashGet] call MAINCLASS;
            };

            // Start From Ship: what is still aboard at the save
            _key = format ["%1-OPCOM_%2-ship", ([""] call ALiVE_fnc_storeKeys) select 0, [_handler,"opcomID"] call CBA_fnc_hashGet];
            _result = [GVAR(DATAHANDLER),"read", ["mil_opcom", [], _key]] call ALIVE_fnc_Data;
            if (!(_result isEqualType []) && {_from != ""}) then { _result = [GVAR(DATAHANDLER),"read", ["mil_opcom", [], format ["%1-OPCOM_%2-ship", ([""] call ALiVE_fnc_storeKeys) select 0, _from]]] call ALIVE_fnc_Data };
            if ([_handler, "shipStart", false] call ALiVE_fnc_hashGet && {_result isEqualType []} && {([_result,"data"] call CBA_fnc_hashGet) isEqualType []}) then {
                [_handler, "shipAboard", [_result,"data"] call CBA_fnc_hashGet] call ALiVE_fnc_hashSet;
                // a save from before #1277 has only infantry aboard
                private _specLeft = [_result,"specops"] call CBA_fnc_hashGet;
                [_handler, "shipSpecOps", if (!isNil "_specLeft" && {_specLeft isEqualType 0}) then { _specLeft } else { 0 }] call ALiVE_fnc_hashSet;
                // a beaten landing (#1387); a save from before it has none of these
                private _shipRead = {
                    params ["_k", "_d"];
                    private _v = [_result, _k] call CBA_fnc_hashGet;
                    if (isNil "_v" || {!(_v isEqualType _d)}) then { _d } else { _v }
                };
                [_handler, "shipMotWaits", ["motWaits", 0] call _shipRead] call ALiVE_fnc_hashSet;
                [_handler, "shipLeftAboard", ["leftAboard", 0] call _shipRead] call ALiVE_fnc_hashSet;
                [_handler, "shipPaid", ["paid", 0] call _shipRead] call ALiVE_fnc_hashSet;
                private _ago = ["refillAgo", -1] call _shipRead;
                if (_ago >= 0) then { [_handler, "shipRefillAt", time - _ago] call ALiVE_fnc_hashSet };
                [_handler, "shipRefillDue", ["canRefill", false] call _shipRead] call ALiVE_fnc_hashSet;
            };

            // Fieldworks (#22): its trenches at the save, dug again by its fieldworks loop
            _key = format ["%1-OPCOM_%2-trenches", ([""] call ALiVE_fnc_storeKeys) select 0, [_handler,"opcomID"] call CBA_fnc_hashGet];
            _result = [GVAR(DATAHANDLER),"read", ["mil_opcom", [], _key]] call ALIVE_fnc_Data;
            if (!(_result isEqualType []) && {_from != ""}) then { _result = [GVAR(DATAHANDLER),"read", ["mil_opcom", [], format ["%1-OPCOM_%2-trenches", ([""] call ALiVE_fnc_storeKeys) select 0, _from]]] call ALIVE_fnc_Data };
            if (_result isEqualType [] && {([_result,"data"] call CBA_fnc_hashGet) isEqualType []}) then {
                [_handler, "trenchesSaved", [_result,"data"] call CBA_fnc_hashGet] call ALiVE_fnc_hashSet;
                // Fieldworks Permissions as an admin left them (the first commander loaded sets them for everyone)
                private _perm = [_result, "fwPerm", []] call CBA_fnc_hashGet;
                if (isNil "ALiVE_fieldworksPerm" && {!isNil "_perm"} && {_perm isEqualTypeArray [[], []]}
                    && {(_perm select 0) isEqualTypeArray ["", ""]} && {(_perm select 1) isEqualTypeArray ["", ""]}) then {
                    ALiVE_fieldworksPerm = _perm;
                    publicVariable "ALiVE_fieldworksPerm";
                };
            };

            // Reconstitute Groups: the full strength of each group that had lost men at the save. Without it the men it had left
            // counted as its full strength after a load, and it was never filled up again. Only when the groups themselves came
            // from the save: in a fresh start the same number belongs to another group
            _key = format ["%1-OPCOM_%2-strength", ([""] call ALiVE_fnc_storeKeys) select 0, [_handler,"opcomID"] call CBA_fnc_hashGet];
            _result = [GVAR(DATAHANDLER),"read", ["mil_opcom", [], _key]] call ALIVE_fnc_Data;
            if (!(_result isEqualType []) && {_from != ""}) then { _result = [GVAR(DATAHANDLER),"read", ["mil_opcom", [], format ["%1-OPCOM_%2-strength", ([""] call ALiVE_fnc_storeKeys) select 0, _from]]] call ALIVE_fnc_Data };
            private _strengthSaved = if (_result isEqualType []) then { [_result,"data"] call CBA_fnc_hashGet };
            if (!isNil "_strengthSaved" && {_strengthSaved isEqualType []} && {_strengthSaved isNotEqualTo []}) then {
                // whether the groups came from the save is known once the Virtual AI System has started
                private _until = diag_tickTime + 120;
                waitUntil { !isNil "ALIVE_profileSystemInit" || {diag_tickTime > _until} };
                if (!isNil "ALIVE_profileSystemInit" && {missionNamespace getVariable ["ALIVE_loadProfilesPersistent", false]}) then {
                    private _strength = createHashMap;
                    {
                        if (_x isEqualType [] && {_x isEqualTypeArray ["", []]}) then {
                            // as "relieveWorn" keeps it: the most men, their classes, no loss and no relief yet
                            _strength set [_x select 0, [count (_x select 1), +(_x select 1), -1e9, -1e9]];
                        };
                    } forEach _strengthSaved;
                    [_handler, "reliefState", _strength] call ALiVE_fnc_hashSet;
                    ["OPCOM loaded the full strength of %1 groups that had lost men", count _strength] call ALiVE_fnc_dump;
                };
            };

            [_handler,"objectives", _objectives] call ALiVE_fnc_hashSet;
            [_handler,"rebuildObjectiveIndexes"] call MAINCLASS;
        };

        //If no data was loaded from DB then get objectives data from other modules or synced Location modules!
        if (_objectives isequalto []) then {
            private _placementObjectives = [];
            {
                private _moduleObjectives = [_handler,"getModuleObjectives", _x] call MAINCLASS;
                if (!isnil "_moduleObjectives") then {
                    _placementObjectives append _moduleObjectives;
                };
            } foreach (synchronizedObjects _logic);

            private _objectiveSortStrategy = switch (_type) do {
                case ("occupation") :   { "strategic" };
                case ("dugin")      :   { "strategic" };
                case ("invasion")   :   { "distance" };
                case ("frontline")  :   { "distance" };
                case ("assault")    :   { "distance" };
                case ("asymmetric") :   { "asymmetric" };
            };

            _objectives = [_handler,"createObjectives", [_placementObjectives,_objectiveSortStrategy]] call MAINCLASS;

            ["OPCOM created %1 new objectives!", count _objectives] call ALiVE_fnc_dump;
        };

        ///////////
        //Validate
        ///////////

        private _isValid = [_handler,"validateStartupState"] call MAINCLASS;

        if (!_isValid) exitwith {};

        ///////////
        //Startup
        ///////////

        // Perform initial cluster occupation and troops analysis as MP modules are finished
        private _clusterOccupationAnalysis = if (isnil QMOD(REQUIRE_INITIALISED)) then {
            [{
                params ["_handler","_sidesFriendly","_sidesEnemy"];
                [_handler,"analyzeclusteroccupation", [_sidesFriendly, _sidesEnemy]] call MAINCLASS;
            }, [_handler,_sidesFriendly,_sidesEnemy]] call CBA_fnc_directCall;
        } else {
            [_handler,"analyzeclusteroccupation", [_sidesFriendly, _sidesEnemy]] call MAINCLASS;
        };

        private _forcesInit = if (isnil QMOD(REQUIRE_INITIALISED)) then {
            [{
                [_this select 0, "scantroops"] call ALiVE_fnc_OPCOM
            }, [_handler]] call CBA_fnc_directCall;
        } else {
            [_handler, "scantroops"] call ALiVE_fnc_OPCOM;
        };

        // its objectives are marked now, so the front line may count them (startFront)
        [_handler, "firstLookDone", true] call ALiVE_fnc_HashSet;
        ["OPCOM %1 Initial analysis done...", [_handler, "logName", _side] call ALiVE_fnc_HashGet] call ALiVE_fnc_dump;

        // Hold Until Go: paused before its FSMs start, which read the pause when they begin, so nothing is ordered in
        // between. A campaign loaded from a save started its war before it was saved, and a Go already given stands.
        // The air commander is held with it (it plans sorties of its own); Military Logistics answers only requests
        if (_holdForGo && {!_fromSave} && {!(missionNamespace getVariable ["ALiVE_OPCOM_goGiven", false])}) then {
            [_handler,"startPaused",true] call ALiVE_fnc_HashSet;
            [_handler,"pause",true] call ALiVE_fnc_HashSet;
            ALiVE_OPCOM_held = true;
            publicVariable "ALiVE_OPCOM_held";
            if (isNil "ALiVE_OPCOM_heldATO") then {
                ALiVE_OPCOM_heldATO = true;
                [] spawn { ["ALIVE_MIL_ATO"] call ALiVE_fnc_pauseModule };
            };
            ["OPCOM %1 holds until Go is given", [_handler, "logName", _side] call ALiVE_fnc_HashGet] call ALiVE_fnc_dump;
        };

        ["OPCOM and TACOM %1 starting...",[_handler, "logName", _side] call ALiVE_fnc_HashGet] call ALiVE_fnc_Dump;

        // Dug In: the ground vehicles at the objectives it holds are parked where they are before anything is ordered
        if (_type == "dugin") then { [_handler, "dugInPin"] call MAINCLASS };

        switch _type do {
            case "occupation": {
                private _opcomFSM = [_handler] execFSM "\x\alive\addons\mil_opcom\opcom.fsm";
                private _tacomFSM = [_handler] execFSM "\x\alive\addons\mil_opcom\tacom.fsm";

                [_handler,"OPCOM_FSM", _opcomFSM] call ALiVE_fnc_HashSet;
                [_handler,"TACOM_FSM", _tacomFSM] call ALiVE_fnc_HashSet;
            };
            case "dugin": {
                private _opcomFSM = [_handler] execFSM "\x\alive\addons\mil_opcom\opcom.fsm";
                private _tacomFSM = [_handler] execFSM "\x\alive\addons\mil_opcom\tacom.fsm";

                [_handler,"OPCOM_FSM", _opcomFSM] call ALiVE_fnc_HashSet;
                [_handler,"TACOM_FSM", _tacomFSM] call ALiVE_fnc_HashSet;
            };
            case "invasion";
            case "frontline": {
                private _opcomFSM = [_handler] execFSM "\x\alive\addons\mil_opcom\opcom.fsm";
                private _tacomFSM = [_handler] execFSM "\x\alive\addons\mil_opcom\tacom.fsm";

                [_handler,"OPCOM_FSM", _opcomFSM] call ALiVE_fnc_HashSet;
                [_handler,"TACOM_FSM", _tacomFSM] call ALiVE_fnc_HashSet;
            };
            case "assault": {
                private _opcomFSM = [_handler] execFSM "\x\alive\addons\mil_opcom\opcom.fsm";
                private _tacomFSM = [_handler] execFSM "\x\alive\addons\mil_opcom\tacom.fsm";

                [_handler,"OPCOM_FSM", _opcomFSM] call ALiVE_fnc_HashSet;
                [_handler,"TACOM_FSM", _tacomFSM] call ALiVE_fnc_HashSet;
            };
            case "asymmetric": {
                private _fsm = [_handler] execFSM "\x\alive\addons\mil_opcom\insurgency.fsm";

                [_handler,"OPCOM_FSM", _fsm] call ALiVE_fnc_HashSet;
            };
        };

        // Frontline minefields (#979). An invasion or occupation commander with Frontline
        // Minefields set lays a small field in front of each held objective that faces the enemy:
        // anti-tank mines on the roads into it, anti-personnel mines elsewhere, in a band beyond
        // its edge facing the nearest enemy-held objective (or the nearest enemy group). Its own
        // side and friendly sides are told where the mines are. Few allows 2 fields, Many 6; one
        // field per objective, at most one every 5 min; never within 300 m of a player. Fields stay until cleared.
        // The mines still in the ground are kept on their objective, so a saved mission lays them again on load.
        if (_type in ["occupation","invasion","dugin","assault","frontline"]) then {
            [_handler] spawn {
                params ["_handler"];
                sleep 180;
                private _side = [[_handler,"side","EAST"] call ALiVE_fnc_HashGet] call ALiVE_fnc_sideTextToObject;
                private _tooFew = createHashMap;
                while { !isNil "_handler" && {!([_handler,"stopped",false] call ALiVE_fnc_HashGet)} } do {
                    // Fields saved with the mission come back first, checked every pass so a load that
                    // finishes late is still picked up. A field cleared before the save comes back empty,
                    // still counting against the limit, as it did before the save.
                    private _fields = [_handler,"minefields",[]] call ALiVE_fnc_HashGet;
                    private _restored = 0;
                    {
                        private _oid = [_x,"objectiveID",""] call ALiVE_fnc_HashGet;
                        private _saved = [_x,"minefield",[]] call ALiVE_fnc_HashGet;
                        if (_saved isEqualType [] && {[_x,"minefieldLaid",false] call ALiVE_fnc_HashGet} && {(_fields findIf { (_x select 0) == _oid }) < 0}) then {
                            private _mines = []; private _classes = [];
                            {
                                _x params [["_cls", "APERSMine", [""]], ["_pos", [], [[]]]];
                                if (_pos isNotEqualTo []) then {
                                    private _m = createMine [_cls, _pos, [], 0];
                                    { if ((_side getFriend _x) >= 0.6) then { _x revealMine _m } } forEach [west, east, resistance];
                                    _mines pushBack _m; _classes pushBack _cls;
                                };
                            } forEach _saved;
                            _fields pushBack [_oid, [_x,"center",[0,0,0]] call ALiVE_fnc_HashGet, _mines, _classes];
                            _restored = _restored + 1;
                        };
                    } forEach ([_handler,"objectives",[]] call ALiVE_fnc_HashGet);
                    [_handler,"minefields",_fields] call ALiVE_fnc_HashSet;
                    if (_restored > 0) then { ["OPCOM %1: %2 saved minefield(s) laid again", ([_handler, "logName", str _side] call ALiVE_fnc_HashGet), _restored] call ALiVE_fnc_dump };
                    private _setting = toLower ([_handler,"frontlineMinefields","none"] call ALiVE_fnc_HashGet);
                    private _max = switch (_setting) do { case "few": {2}; case "many": {6}; default {0} };
                    private _fields = [_handler,"minefields",[]] call ALiVE_fnc_HashGet;
                    // What each field still has in the ground goes on its objective, which is what a save keeps.
                    {
                        _x params ["_oid", "_c", "_mines", ["_classes", []]];
                        private _o = [_handler,"getobjectivebyid",_oid] call ALiVE_fnc_OPCOM;
                        if (!isNil "_o" && {_o isEqualType []}) then {
                            private _left = [];
                            { if (!isNull _x && {alive _x}) then { _left pushBack [_classes param [_forEachIndex, "APERSMine"], getPosATL _x] } } forEach _mines;
                            [_o,"minefield",_left] call ALiVE_fnc_HashSet;
                        };
                    } forEach _fields;
                    if (_max > 0 && {count _fields < _max} && {!([_handler,"pause",false] call ALiVE_fnc_HashGet)}) then {
                        private _side = [[_handler,"side","EAST"] call ALiVE_fnc_HashGet] call ALiVE_fnc_sideTextToObject;
                        private _held = ([_handler,"objectives",[]] call ALiVE_fnc_HashGet) select {
                            private _oid = [_x,"objectiveID",""] call ALiVE_fnc_HashGet;
                            ([_x,"opcom_state",""] call ALiVE_fnc_HashGet) in ["defend","defending","reserve","reserving","idle"]
                            && {(_fields findIf { (_x select 0) == _oid }) < 0}
                            && {time - (_tooFew getOrDefault [_oid, -1e6]) > 1800}
                        };
                        // Where the enemy is: the centres of objectives hostile commanders hold.
                        private _enemyPos = [];
                        {
                            private _o = _x;
                            private _oSide = [[_o,"side","EAST"] call ALiVE_fnc_HashGet] call ALiVE_fnc_sideTextToObject;
                            if ((_side getFriend _oSide) < 0.6) then {
                                {
                                    if (([_x,"opcom_state",""] call ALiVE_fnc_HashGet) in ["defend","defending","reserve","reserving","idle"]) then {
                                        _enemyPos pushBack ([_x,"center",[0,0,0]] call ALiVE_fnc_HashGet);
                                    };
                                } forEach ([_o,"objectives",[]] call ALiVE_fnc_HashGet);
                            };
                        } forEach (missionNamespace getVariable ["OPCOM_instances", []]);
                        // The objective of ours nearest the enemy, within 3 km of it, goes first.
                        private _best = []; private _bestD = 3000;
                        {
                            private _c = [_x,"center",[0,0,0]] call ALiVE_fnc_HashGet;
                            private _toward = [];
                            private _d = 1e9;
                            { if ((_x distance2D _c) < _d) then { _d = _x distance2D _c; _toward = _x } } forEach _enemyPos;
                            if (_toward isEqualTo []) then {
                                private _foes = ((missionNamespace getVariable ["OPCOM_instances", []]) apply { [_x,"side",""] call ALiVE_fnc_HashGet }) select { (_side getFriend ([_x] call ALiVE_fnc_sideTextToObject)) < 0.6 };
                                {
                                    private _near = [_c, 3000, [_x, "entity"]] call ALIVE_fnc_getNearProfiles;
                                    { private _p = [_x,"position",[0,0,0]] call ALiVE_fnc_HashGet; if ((_p distance2D _c) < _d) then { _d = _p distance2D _c; _toward = _p } } forEach _near;
                                } forEach _foes;
                            };
                            if (_toward isNotEqualTo [] && {_d < _bestD} && {([_c, 300] call ALiVE_fnc_anyPlayersInRange) == 0}) then { _bestD = _d; _best = [_x, _c, _toward] };
                        } forEach _held;
                        if (_best isNotEqualTo []) then {
                            _best params ["_objective", "_c", "_toward"];
                            private _size = ([_objective,"size",150] call ALiVE_fnc_HashGet) max 100;
                            private _dir = _c getDir _toward;
                            private _mines = []; private _classes = [];
                            private _tries = 0;
                            while { count _mines < 12 && {_tries < 60} } do {
                                _tries = _tries + 1;
                                private _p = (_c getPos [_size + 40 + random 120, _dir]) getPos [(random 160) - 80, _dir + 90];
                                if (!surfaceIsWater _p && {((nearestBuilding _p) distance2D _p) > 8} && {([_p, 300] call ALiVE_fnc_anyPlayersInRange) == 0} && {isNil "ALiVE_fnc_isAirside" || {!([_p, 5] call ALiVE_fnc_isAirside)}}) then {
                                    private _onRoad = (_p nearRoads 6) isNotEqualTo [];
                                    private _cls = ["APERSMine", "ATMine"] select _onRoad;
                                    private _m = createMine [_cls, _p, [], 0];
                                    {
                                        if ((_side getFriend _x) >= 0.6) then { _x revealMine _m };
                                    } forEach [west, east, resistance];
                                    _mines pushBack _m; _classes pushBack _cls;
                                };
                            };
                            // Too few spots to make a field (buildings, water, an airfield): take them up and try
                            // this objective again on a later pass rather than leave a mine or two on their own.
                            if (count _mines < 6) exitWith {
                                { deleteVehicle _x } forEach _mines;
                                _tooFew set [[_objective,"objectiveID",""] call ALiVE_fnc_HashGet, time];
                            };
                            _fields pushBack [[_objective,"objectiveID",""] call ALiVE_fnc_HashGet, _c, _mines, _classes];
                            private _saveList = []; { _saveList pushBack [_classes select _forEachIndex, getPosATL _x] } forEach _mines; [_objective,"minefield",_saveList] call ALiVE_fnc_HashSet; [_objective,"minefieldLaid",true] call ALiVE_fnc_HashSet;
                            [_handler,"minefields",_fields] call ALiVE_fnc_HashSet;
                            ["OPCOM %1: minefield of %2 mines laid in front of %3, facing %4", ([_handler, "logName", str _side] call ALiVE_fnc_HashGet), count _mines, mapGridPosition _c, round _dir] call ALiVE_fnc_dump;
                        };
                    };
                    sleep 300;
                };
            };
        };

        // Prepared Defences (#233). An invasion or occupation commander with Prepared Defences set
        // digs in: an objective held for 10 minutes gets a small fort (one of the faction's Fort
        // compositions) at its edge facing the enemy. Few allows 3, Many 8; at most one every 5 min,
        // never within 300 m of a player, and not where fortifications already stand (which also
        // covers a fort restored from a save).
        if (_type in ["occupation","invasion","dugin","assault","frontline"]) then {
            [_handler] spawn {
                params ["_handler"];
                private _heldSince = createHashMap;
                private _skip = createHashMap;
                // Cheaper passes (KH 27 Nov, 1.7 FPS for 30 s): every held objective was searched again on every
                // pass until one fort went up, at about 0.3 to 0.65 s for the composition list and 0.15 to 0.46 s
                // for the site search each, with frames up to 200 ms. Now the lists are built once per size, a
                // place where no site was found waits 30 minutes before it is tried again, at most two searches are
                // made per pass with a pause between them, and an objective standing on an airfield is left out
                private _retryAt = createHashMap;
                private _compsBySize = createHashMap;
                private _fnc_comps = {
                    params ["_sizeTag", "_faction", "_sideText"];
                    private _key = _sizeTag + _faction;
                    if (_key in _compsBySize) exitWith { _compsBySize get _key };
                    private _comps = ["Military", ["Fort"], [_sizeTag], _faction] call ALiVE_fnc_getCompositions;
                    private _own = _comps select { (configName _x) find _faction >= 0 };
                    if (_own isEqualTo []) then {
                        private _tag = switch (_sideText) do { case "WEST": {"_BLU_"}; case "EAST": {"_OPF_"}; case "GUER": {"_IND_"}; default {"_CIV_"} };
                        _own = _comps select { (configName _x) find _tag >= 0 };
                        if (_own isEqualTo []) then { _own = _comps select { private _n = configName _x; ["_BLU_","_OPF_","_IND_"] findIf { _n find _x >= 0 } < 0 } };
                    };
                    if (_own isNotEqualTo []) then { _comps = _own };
                    _compsBySize set [_key, _comps];
                    _comps
                };
                private _pausedAt = -1;
                sleep 180;
                while { !isNil "_handler" && {!([_handler,"stopped",false] call ALiVE_fnc_HashGet)} } do {
                    private _max = switch (toLower ([_handler,"preparedDefences","none"] call ALiVE_fnc_HashGet)) do { case "few": {3}; case "many": {8}; default {0} };
                    private _built = [_handler,"defences",[]] call ALiVE_fnc_HashGet;
                    // A paused commander builds nothing, and the time it spends paused doesn't count
                    // as holding: each clock is moved on by the length of the pause when it resumes.
                    private _paused = [_handler,"pause",false] call ALiVE_fnc_HashGet;
                    if (_paused) then {
                        if (_pausedAt < 0) then { _pausedAt = time };
                    } else {
                        if (_pausedAt >= 0) then {
                            private _gap = time - _pausedAt;
                            { _heldSince set [_x, (_heldSince get _x) + _gap] } forEach (keys _heldSince);
                            _pausedAt = -1;
                        };
                    };
                    // How long each objective has been held, kept every pass so a lost and retaken
                    // objective starts again, however many forts are already up.
                    {
                        private _oid = [_x,"objectiveID",""] call ALiVE_fnc_HashGet;
                        if (([_x,"opcom_state",""] call ALiVE_fnc_HashGet) in ["defend","defending","reserve","reserving","idle"]) then {
                            if !(_oid in _heldSince) then { _heldSince set [_oid, time] };
                        } else {
                            _heldSince deleteAt _oid;
                        };
                    } forEach ([_handler,"objectives",[]] call ALiVE_fnc_HashGet);
                    if (!_paused && {_max > 0} && {count _built < _max}) then {
                        private _sideText = [_handler,"side","EAST"] call ALiVE_fnc_HashGet;
                        private _side = [_sideText] call ALiVE_fnc_sideTextToObject;
                        private _candidates = [];
                        {
                            private _oid = [_x,"objectiveID",""] call ALiVE_fnc_HashGet;
                            if (_oid in _heldSince && {time - (_heldSince get _oid) >= (missionNamespace getVariable ["ALiVE_OPCOM_defenceHold", 600])} && {!(_oid in _built)} && {!(_oid in _skip)} && {time >= (_retryAt getOrDefault [_oid, 0])}) then { _candidates pushBack _x };
                        } forEach ([_handler,"objectives",[]] call ALiVE_fnc_HashGet);
                        private _searches = 0;
                        private _foes = ((missionNamespace getVariable ["OPCOM_instances", []]) apply { [_x,"side",""] call ALiVE_fnc_HashGet }) select { _x != "" && {(_side getFriend ([_x] call ALiVE_fnc_sideTextToObject)) < 0.6} };
                        {
                            private _objective = _x;
                            private _oid = [_objective,"objectiveID",""] call ALiVE_fnc_HashGet;
                            private _c = [_objective,"center",[0,0,0]] call ALiVE_fnc_HashGet;
                            private _size = ([_objective,"size",150] call ALiVE_fnc_HashGet) max 50;
                            if (([_c, 300 + _size] call ALiVE_fnc_anyPlayersInRange) > 0) then { continue };
                            // already fortified (by placement, or a fort restored from a save): count it as done
                            if (count (nearestObjects [_c, ["Land_BagBunker_Small_F","Land_BagFence_Round_F","Land_HBarrier_3_F","Land_HBarrier_5_F"], _size + 60]) > 4) then { _skip set [_oid, true]; continue };
                            if (_searches >= 2) then { break };
                            // Face the nearest enemy group within 3 km, else a random edge.
                            private _toward = []; private _d = 3000;
                            {
                                { private _p = [_x,"position",[0,0,0]] call ALiVE_fnc_HashGet; if ((_p distance2D _c) < _d) then { _d = _p distance2D _c; _toward = _p } } forEach ([_c, 3000, [_x, "entity"]] call ALIVE_fnc_getNearProfiles);
                            } forEach _foes;
                            private _dir = if (_toward isEqualTo []) then { random 360 } else { _c getDir _toward };
                            private _faction = ([_handler,"factions",[]] call ALiVE_fnc_HashGet) param [0, ""];
                            // the faction's own forts first: the pool holds every faction's. A faction
                            // with none of its own (RHS and most mods) takes its side's vanilla ones
                            // or the unmarked ones, never another side's
                            private _comps = ["Small", _faction, _sideText] call _fnc_comps;
                            if (_comps isEqualTo []) then { _skip set [_oid, true]; continue };
                            private _comp = selectRandom _comps;
                            private _r = ([_comp] call ALiVE_fnc_getCompositionRadius) max 8;
                            // Through the composition site check, which keeps a fort off slopes, roads,
                            // buildings and water; the engine's own search took ground up to a 0.25 gradient
                            // and left forts leaning on hillsides.
                            private _from = _c getPos [(_size * 0.6) max 30, _dir];
                            // a start point on an airfield: a fort is never allowed on the airside, so no search is made
                            if (!isNil "ALiVE_fnc_isAirside" && {[_from] call ALiVE_fnc_isAirside}) then { _retryAt set [_oid, time + 1800]; continue };
                            if (_searches > 0) then { sleep 2 };
                            _searches = _searches + 1;
                            private _site = [_from, 80, _r, "military", _dir] call ALiVE_fnc_findCompositionSpawnPosition;
                            // no clear ground near this one: it is tried again in 30 minutes
                            if (_site isEqualTo []) then { _retryAt set [_oid, time + 1800]; continue };
                            private _pos = _site select 0;
                            if ((_pos distance2D _c) > (_size + 200) || {(_pos nearRoads (_r + 4)) isNotEqualTo []} || {([_pos, 300] call ALiVE_fnc_anyPlayersInRange) > 0} || {!isNil "ALiVE_fnc_isAirside" && {[_pos, _r] call ALiVE_fnc_isAirside}}) then { _retryAt set [_oid, time + 1800]; continue };
                            [_comp, _pos, _dir, _faction] call ALiVE_fnc_spawnComposition;
                            // players can take it apart once they've cleared the area (ALIVE_fnc_addDismantleAction)
                            [_pos, _r + 5, "fortifications"] call ALIVE_fnc_addDismantleAction;
                            _built pushBack _oid;
                            ["OPCOM %1: prepared defences (%2) built at %3, facing %4", ([_handler, "logName", str _side] call ALiVE_fnc_HashGet), configName _comp, mapGridPosition _pos, round _dir] call ALiVE_fnc_dump;
                            break;
                        } forEach _candidates;
                        [_handler,"defences",_built] call ALiVE_fnc_HashSet;
                    };
                    // Second stage, Many only: an objective that has kept its fort for another 30 minutes
                    // gets a medium fort on one flank, up to 4 per commander, under the same rules.
                    if (!_paused && {_max == 8}) then {
                        private _medium = [_handler,"defencesMedium",[]] call ALiVE_fnc_HashGet;
                        private _sideText = [_handler,"side","EAST"] call ALiVE_fnc_HashGet;
                        if (count _medium < 4) then {
                            private _searchesM = 0;
                            {
                                private _objective = _x;
                                private _oid = [_objective,"objectiveID",""] call ALiVE_fnc_HashGet;
                                if (_oid in _built && {!(_oid in _medium)} && {!((_oid + "_medium") in _skip)} && {time >= (_retryAt getOrDefault [_oid + "_medium", 0])} && {_oid in _heldSince}
                                    && {time - (_heldSince get _oid) >= 4 * (missionNamespace getVariable ["ALiVE_OPCOM_defenceHold", 600])}
                                    && {([_objective,"opcom_state",""] call ALiVE_fnc_HashGet) in ["defend","defending","reserve","reserving","idle"]}) then {
                                    private _c = [_objective,"center",[0,0,0]] call ALiVE_fnc_HashGet;
                                    private _size = ([_objective,"size",150] call ALiVE_fnc_HashGet) max 50;
                                    if (([_c, 300 + _size] call ALiVE_fnc_anyPlayersInRange) > 0) then { continue };
                                    private _faction = ([_handler,"factions",[]] call ALiVE_fnc_HashGet) param [0, ""];
                                    if (_searchesM >= 2) then { break };
                                    private _comps = ["Medium", _faction, _sideText] call _fnc_comps;
                                    if (_comps isEqualTo []) then { _skip set [_oid + "_medium", true]; continue };
                                    // The medium forts are wide (median radius about 30 m) and ground that clear is
                                    // rarely found by a town, so the narrower ones are used and 18 m of clear ground
                                    // around the centre is enough, searched out to 150 m.
                                    private _narrow = _comps select { ([_x] call ALiVE_fnc_getCompositionRadius) <= 28 };
                                    if (_narrow isNotEqualTo []) then { _comps = _narrow };
                                    private _comp = selectRandom _comps;
                                    private _rFull = ([_comp] call ALiVE_fnc_getCompositionRadius) max 10;
                                    private _r = _rFull min 18;
                                    private _dir = random 360;
                                    private _from = _c getPos [(_size * 0.6) max 30, _dir];
                                    if (!isNil "ALiVE_fnc_isAirside" && {[_from] call ALiVE_fnc_isAirside}) then { _retryAt set [_oid + "_medium", time + 1800]; continue };
                                    if (_searchesM > 0) then { sleep 2 };
                                    _searchesM = _searchesM + 1;
                                    private _site = [_from, 150, _rFull, "military", _dir] call ALiVE_fnc_findCompositionSpawnPosition;
                                    if (_site isEqualTo []) then { _retryAt set [_oid + "_medium", time + 1800]; continue };
                                    private _pos = _site select 0;
                                    if ((_pos distance2D _c) > (_size + 200) || {(_pos nearRoads (_rFull + 4)) isNotEqualTo []} || {([_pos, 300] call ALiVE_fnc_anyPlayersInRange) > 0} || {!isNil "ALiVE_fnc_isAirside" && {[_pos, _rFull] call ALiVE_fnc_isAirside}}) then { _retryAt set [_oid + "_medium", time + 1800]; continue };
                                    [_comp, _pos, _c getDir _pos, _faction] call ALiVE_fnc_spawnComposition;
                                    // players can take it apart once they've cleared the area (ALIVE_fnc_addDismantleAction)
                                    [_pos, _rFull + 5, "fortifications"] call ALIVE_fnc_addDismantleAction;
                                    _medium pushBack _oid;
                                    ["OPCOM %1: prepared defences extended (%2) at %3", _sideText, configName _comp, mapGridPosition _pos] call ALiVE_fnc_dump;
                                    break;
                                };
                            } forEach ([_handler,"objectives",[]] call ALiVE_fnc_HashGet);
                            [_handler,"defencesMedium",_medium] call ALiVE_fnc_HashSet;
                        };
                    };
                    sleep 300;
                };
            };
        };

        // Set startup complete and end loading screen if init has passed or an error occurred

        [_handler,"listen"] call MAINCLASS;

        [_factions] call ALiVE_fnc_initFindVehicleTypeCache;

        [_handler,"startupComplete", true] call ALiVE_fnc_HashSet;

        ["place", [_handler]] spawn ALiVE_fnc_OPCOMHVT;

    };

    case "listen": {
        private _G2 = [_logic,"G2"] call ALiVE_fnc_hashGet;
        if (isnil "_G2") exitwith {};
    
        private _listenerID = [ALiVE_eventLog, "addListener", [_logic, [
            "PROFILE_ATTACK_START",
            "PROFILE_ATTACK_END"
        ]]] call ALiVE_fnc_eventLog;
        [_logic,"listenerID", _listenerID] call ALiVE_fnc_hashSet;
    };

    case "handleEvent": {
        private _event = _args;

        private _eventData = [_event,"data"] call ALiVE_fnc_hashGet;
        private _eventOpcomID = _eventData select 0;

        private _opcomSide = [_logic, "side"] call ALiVE_fnc_HashGet;
        private _type = [_event,"type"] call ALiVE_fnc_hashGet;

        switch (_type) do {
            case "PROFILE_ATTACK_START": {
                _eventData params ["_attackID","_attackerID","_targets","_attackPosition","_attackerSide","_maxRange","_cyclesLeft"];

                if (_opcomSide == _attackerSide) then {
                    [_logic,"createSpotrepForProfiles", _targets] call MAINCLASS;
                };
            };

            // Battlefield Recon: ATO on the recce asked for an objective (intelCollect), [request ID, state, aircraft]
            case "ATO_RECCE_REPORT": {
                _eventData params [["_requestId", "", [""]], ["_state", "", [""]], ["_aircraft", [], [[]]]];
                if (_requestId == "") exitWith {};
                private _objective = ([_logic, "objectives", []] call ALiVE_fnc_HashGet) select {
                    private _i = [_x, "intel"] call ALiVE_fnc_HashGet;
                    !isNil "_i" && {(_i param [9, ""]) == _requestId}
                };
                if (_objective isNotEqualTo []) then { [_logic, "intelAir", [_objective select 0, _state, _aircraft]] call MAINCLASS };
            };

            case "PROFILE_ATTACK_END": {
                _eventData params ["_attackID","_attackerID","_targetsLeft","_targetsKilled","_attackPosition","_attackerSide","_timeStarted","_maxRange","_cyclesLeft"];

                if (_opcomSide == _attackerSide) then {
                    private _G2 = [_logic,"G2"] call ALiVE_fnc_hashGet;
                    if (!isnil "_G2") then {
                        [_G2,"removeProfileSpotreps", _targetsKilled] call ALiVE_fnc_G2;
                    };
                };
            };
        };
    };

    case "createSpotrepForProfiles": {
        private _profiles = _args;

        private _G2 = [_logic,"G2"] call ALiVE_fnc_hashGet;
        if (isnil "_G2") exitwith {};

        {
            private _spotrepData = [_G2,"buildSpotrepForProfile", [_x,0]] call ALiVE_fnc_G2;
            //If the profile was dead when trying to process ALive_fnc_G2, spotrepdata would return null, skip this profile
            if (isnil "_spotrepData") then { continue };
            [_G2,"createSpotrep", _spotrepData] call ALiVE_fnc_G2;
        } foreach _profiles;
    };

    case "getModuleObjectives": {
        private _module = _args;
        private _moduleType = typeof _module;

        private _controlType = [_logic,"controltype"] call ALiVE_fnc_HashGet;

        // mil_placement_garrison deliberately NOT in the list - the module is
        // designed to place profile groups / vehicles at a fixed position
        // (with module direction driving placement orientation). Syncing
        // it to an OPCOM causes OPCOM to sweep its units into the
        // objective pool and redeploy them, which defeats the module's
        // purpose. Profile sources for OPCOM's faction still count through
        // the spe module's own spawns, just not as OPCOM-managed objectives.
        if (_moduleType in [
            "ALiVE_mil_placement",
            "ALiVE_civ_placement",
            "ALiVE_civ_placement_custom",
            "ALiVE_mil_placement_custom"
        ]) exitwith {
            // wait for module to finish init
            waituntil { _module getVariable ["startupComplete", false] };
            // Set to Placement Only (#1026): its units are placed, its objectives are no commander's.
            if (_module getVariable ["ALiVE_placementOnly", false]) exitWith {
                ["OPCOM - %1 is set to Placement Only, so its objectives are left out", _module] call ALiVE_fnc_dump;
                _result = [];
            };

            private _moduleObjectives = [_module,"objectives",objNull, []] call ALIVE_fnc_OOsimpleOperation;

            // Stamp objectiveType per source-module class so downstream
            // marker / C2ISTAR / tour consumers can differentiate which
            // placement module each objective came from. Previously all
            // classes defaulted to "MIL" (via the HashGet default at
            // the assignment sites), giving mission-makers no way to tell
            // OPCOM-held objectives apart on the map. Issue #809.
            private _modLabel = switch _moduleType do {
                case "ALiVE_mil_placement":        {"MIL"};
                case "ALiVE_mil_placement_custom": {"CUS"};
                case "ALiVE_civ_placement":        {"CIV"};
                case "ALiVE_civ_placement_custom": {"CCU"};
                default {"MIL"};
            };
            {
                [_x,"objectiveType", _modLabel] call ALiVE_fnc_HashSet;
            } forEach _moduleObjectives;

            if (_controlType == "asymmetric" && {_moduleType in ["ALiVE_civ_placement","ALiVE_civ_placement_custom"]}) then {
                private _asymmetricInstallationCountOverrides = [_handler,"parseAsymmetricInstallationCountOverrides", _module getVariable ["asymmetricInstallationCountOverrides", ""] ] call MAINCLASS;

                if (count (_asymmetricInstallationCountOverrides select 1) > 0) then {
                    private _overrideSource = format ["%1_%2", typeOf _module, str _module];

                    {
                        [_x, "asymmetricInstallationCountOverrides", _asymmetricInstallationCountOverrides] call ALiVE_fnc_HashSet;
                        [_x, "asymmetricInstallationOverrideSource", _overrideSource] call ALiVE_fnc_HashSet;
                    } foreach _moduleObjectives;
                };
            };

            _result = _moduleObjectives;
        };

        //Is it a synced editor location-gamelogic?
        if (_module iskindof "LocationBase_F") then {
            //These two values can be overwritten with f.e. *this setvariable ["size",700]* in init-field of editorobject...
            private _size = _module getvariable ["size", 150];
            private _priority = _module getvariable ["priority", 200];
            
            private _objectiveType = getText(configfile >> "CfgVehicles" >> (typeOf _module) >> "displayName");

            private _objective = [[
                ["center", getposATL _module],
                ["size", _size],
                ["objectiveType", _objectiveType],
                ["priority", _priority],
                ["clusterID", ""]
            ]] call ALiVE_fnc_hashCreate;

            _result = [_objective];
        };
    };

    // Find any active objectives where the assigned profiles have no waypoints
    // and reset their state so it can be reconsidered for new orders
    case "cleanupduplicatesections": {
        private _objectives = [_logic,"objectives",[]] call ALiVE_fnc_HashGet;
        private _profilesByID = [ALiVE_profileHandler,"profilesById"] call ALiVE_fnc_hashGet;
        private _size_reserve = [_logic,"sectionsamount_reserve",1] call ALiVE_fnc_HashGet;
        private _factions = [_logic,"factions"] call ALiVE_fnc_HashGet;

        private _idlestates = ["unassigned","idle"];
        private _emptyManual = [];

        {
            private _objective = _x;
            private _section = [_objective,"section",[]] call ALiVE_fnc_HashGet;

            private _sectionWaypoints = 0;
            {
                private _profile = _profilesByID get _x;

                if !(isnil "_profile") then {
                    private _profileWaypoints = _profile select 2 select 16;
                    _sectionWaypoints = _sectionWaypoints + (count _profileWaypoints);
                    // a one-off order whose route is still being worked out isn't an empty one: a worn group on its
                    // way back lost its order here (#1383)
                    if ([_objective,"manualTask",false] call ALiVE_fnc_HashGet) then {
                        _sectionWaypoints = _sectionWaypoints + count ([_profile,"pendingWaypointPaths",[]] call ALiVE_fnc_HashGet);
                    };
                } else {
                    [_logic,"resetProfileOrders", _x] call ALiVE_fnc_OPCOM;
                };
            } foreach _section;

            private _state = [_objective,"opcom_state",[]] call ALiVE_fnc_HashGet;
            if (!(_state in _idlestates) && {count _section > 0} && {_sectionWaypoints == 0}) then {
                {[_logic,"resetProfileOrders", _x] call ALiVE_fnc_OPCOM} forEach (+_section);
                [_logic,"resetObjective", ([_objective,"objectiveID"] call ALiVE_fnc_HashGet)] call ALiVE_fnc_OPCOM;
            };
            // a one-off order (addTask: a player's recon, say) whose group has died has nothing left to do; not one
            // still waiting for its group
            if (
                [_objective,"manualTask",false] call ALiVE_fnc_HashGet
                && {([_objective,"section",[]] call ALiVE_fnc_HashGet) isEqualTo []}
                && {time - ([_objective,"manualSince",time] call ALiVE_fnc_HashGet) > 300}
            ) then {
                _emptyManual pushBack ([_objective,"objectiveID",""] call ALiVE_fnc_HashGet);
            };
        } foreach _objectives;
        { [_logic,"removeObjective",_x] call ALiVE_fnc_OPCOM } forEach _emptyManual;

        private _pendingOrders = [_logic,"pendingorders",[]] call ALiVE_fnc_HashGet;
        private _ordersToRemove = [];

        {
            _x params ["","_profileID","","_orderTime"];

            private _dead = isNil { _profilesByID get _profileID };
            private _timeout = (time - _orderTime) > 3600;

            if (_dead || {_timeout}) then {
                _ordersToRemove pushBack _forEachIndex;
            };
        } forEach _pendingOrders;

        [_pendingOrders,_ordersToRemove] call ALiVE_fnc_deleteAtMany;
    };

    case "NearestAvailableSection": {

        private ["_radius","_troopsunsorted","_types","_pos","_size","_troops","_busy","_section","_reserved","_profileIDs","_profile","_profileObjectiveAssignment"];

        _args params [
            "_pos",
            "_size",
            ["_types", ["infantry"]],
            ["_objectiveType", ""],
            ["_freeOnly", false],
            ["_preferSpecOps", false],
            ["_sizeBase", -1]
        ];

        // Town-Only / Base-Only Factions: a civilian objective takes no base-only faction, any other objective
        // no town-only one. Without an objective type (or with both lists empty) every faction may go.
        private _barredFactions = if (_objectiveType == "") then {[]} else {
            if (_objectiveType in ["CIV","CCU"]) then {[_logic,"baseFactions",[]] call ALiVE_fnc_HashGet} else {[_logic,"townFactions",[]] call ALiVE_fnc_HashGet};
        };

        // Get troops from current OPCOM analysis
        _troops = []; {_troops = _troops + ([_logic,_x,[]] call ALiVE_fnc_HashGet)} foreach _types;

        //subtract busy and reserved profiles
        _busy = +([_logic,"pendingorders",[]] call ALiVE_fnc_HashGet);

        _profileObjectiveAssignment = [_logic,"profileObjectiveAssignment"] call ALiVE_fnc_HashGet;
        _busy append (keys _profileObjectiveAssignment);

        _reserved = [_logic,"ProfileIDsReserve", []] call ALiVE_fnc_HashGet;
        _busy = _busy - _reserved;

        // If great amount of troops is requested reroute profiles if needed (never for _freeOnly, an Assault wave).
        // An attack grown by the idle reserve asks by its size before that, so it never takes groups off other objectives
        private _rerouteAt = if (_sizeBase < 0) then {_size} else {_sizeBase};
        _troops = if (_rerouteAt >= 5 && {!_freeOnly}) then { _troops - _reserved } else { _troops - (_busy + _reserved) };

        // Read shared search settings once per section request.
        private _searchSide = [_logic,"side","EAST"] call ALiVE_fnc_HashGet;
        private _pathfindingEnabled = [Alive_profileSystem,"pathfinding"] call ALiVE_fnc_hashGet;
        private _seaProfileIDs = [_logic,"sea",[]] call ALiVE_fnc_HashGet;

        // Foot groups and water: a group on foot walks straight to its objective and only gets a boat at sea
        // when one can carry it (the Sea Transport setting). One that can't would end up swimming, so it is
        // not picked for an objective across water. A faction's boats are looked up once per group size.
        private _seaMode = toLower ([Alive_profileSystem,"seaTransport","auto"] call ALiVE_fnc_hashGet);
        if (isNil "ALiVE_OPCOM_boatFits") then { ALiVE_OPCOM_boatFits = createHashMap };
        private _fnc_hasBoat = {
            params ["_p"];
            if (_seaMode == "never") exitWith {false};
            if (_seaMode == "always" || {toUpper ([_p,"side",""] call ALiVE_fnc_HashGet) == "CIV"}) exitWith {true};
            private _faction = [_p,"faction",""] call ALiVE_fnc_HashGet;
            private _seats = (count ([_p,"positions",[]] call ALiVE_fnc_HashGet)) - 1;
            private _key = format ["%1|%2", _faction, _seats];
            private _has = ALiVE_OPCOM_boatFits get _key;
            if (isNil "_has") then {
                _has = count ([_seats, [_faction], "SHIP"] call ALiVE_fnc_findVehicleType) > 0;
                ALiVE_OPCOM_boatFits set [_key, _has];
            };
            _has
        };
        // Whether the straight line to the objective crosses the sea: the way a virtual group moves, on foot or in a land
        // vehicle. With pathfinding on, _isSeaTravel below only asks whether a way round by land exists, and groups sent
        // round the Pyrgos bay walked and drove across it instead. Kept per profile for this request, as the search below
        // widens and sees the same groups again
        private _straightSea = createHashMap;
        private _crossesStraight = {
            private _c = _straightSea get _profileID;
            if (isNil "_c") then {
                _c = [[_profile,"position",[0,0,0]] call ALiVE_fnc_HashGet, _pos] call ALiVE_fnc_crossesSea;
                _straightSea set [_profileID, _c];
            };
            _c
        };
        // an objective across an inlet can still be reached by land (#1375)
        private _landWayRound = { [_logic,"landWayRound",[_profile,_pos]] call MAINCLASS };
        private _footCanGo = { ([_profile] call _fnc_hasBoat) || {!(call _crossesStraight)} || {call _landWayRound} };

        // Filter troops. Nearest first, and only until the section is full: with a crowd of groups next to the
        // objective (about 200 at an HQ on the MSI, 13 Nov), testing every one of them, sea and path checks
        // included, took up to three minutes on a busy server, and the order ran out before it was done.
        // Cheap tests go first and a group keeps its answer as the search widens. A recon order that prefers
        // SpecOps still looks at all of them, as it picks SpecOps groups before nearer ones.
        private _troopSet = createHashMap;
        { _troopSet set [_x, true] } forEach _troops;
        private _checked = createHashMap;
        private _fnc_valid = {
            // only a plain "not busy" passes: a group being removed has lost the mark, or gives something else for it
            if !(([_profile,"busy",true] call ALiVE_fnc_HashGet) isEqualTo false) exitWith {false};
            if !(_profileID in _troopSet) exitWith {false};
            if (!isNil "ALIVE_profileStationary" && {[ALIVE_profileStationary, _profileID, false] call ALIVE_fnc_hashGet}) exitWith {false};
            if (_barredFactions isNotEqualTo [] && {toLower format ["%1", [_profile,"faction",""] call ALiVE_fnc_HashGet] in _barredFactions}) exitWith {false};

            // Static AA gate: profiles registered as "static" in
            // ALIVE_aaProfileBehaviour (populated by mil_placement
            // / mil_placement_custom AA spawn) skip section
            // composition - keeps emplaced AA at its spawn point
            // instead of being repositioned on attack / defend
            // orders. Roaming AA passes through as a normal
            // force unit.
            private _aaBehVal = if (!isNil "ALIVE_aaProfileBehaviour") then {
                [ALIVE_aaProfileBehaviour, _profileID] call ALIVE_fnc_hashGet
            } else { nil };
            if (!isNil "_aaBehVal" && {_aaBehVal isEqualType ""} && {_aaBehVal == "static"}) exitWith {false};

            // the sea and path tests last, as they cost the most
            private _commander = (count ([_profile,"vehiclesInCommandOf",[]] call ALIVE_fnc_hashGet) > 0);
            private _isSeaTravel = if (_pathfindingEnabled) then { //Use new pathfinding function instead of straight line check
                {[Alive_pathfinder,"layer1SeaTravelCheck",[[_profile,"position",[0,0,0]] call ALiVE_fnc_HashGet,_pos]] call Alive_fnc_pathfinder;}
            } else {
                {[[_profile,"position",[0,0,0]] call ALiVE_fnc_HashGet,_pos] call ALiVE_fnc_crossesSea}
            };
            // A boat goes where the way there is by sea, or, already on the water, to an objective on the coast: one
            // 349 m off a beach was never sent to the town on it, as a straight run in crosses no sea (#943)
            private _boatCanGo = {
                (call _isSeaTravel) || {surfaceIsWater ([_profile,"position",[0,0,0]] call ALiVE_fnc_HashGet) && {call _objectiveCoastal}}
            };
            if (_commander) then {if (_profileID in _seaProfileIDs) then {call _boatCanGo} else {if (call _crossesStraight) then {call _landWayRound} else {!(call _isSeaTravel)}}} else {call _footCanGo}
        };
        // whether the objective has water within 600 m, looked at once per request and only when a boat asks
        private _coastal = -1;
        private _objectiveCoastal = {
            if (_coastal isEqualTo -1) then {
                _coastal = ([0, 45, 90, 135, 180, 225, 270, 315] findIf { private _b = _x; ([300, 600] findIf { surfaceIsWater (_pos getPos [_x, _b]) }) >= 0 }) >= 0;
            };
            _coastal
        };

        _radius = 2000;
        while
        {
            private _nearProfiles = [_pos, _radius, [_searchSide,"entity"]] call ALIVE_fnc_getNearProfiles;
            private _byDistance = [];
            {
                if (!isNil "_x") then {_byDistance pushBack [([_x,"position",_pos] call ALiVE_fnc_HashGet) distance _pos, _forEachIndex]};
            } forEach _nearProfiles;
            _byDistance sort true;

            _troopsUnsorted = [];
            {
                private _profile = _nearProfiles select (_x select 1);
                private _profileID = [_profile,"profileID",""] call ALiVE_fnc_HashGet;
                private _ok = _checked get _profileID;
                if (isNil "_ok") then {
                    _ok = call _fnc_valid;
                    _checked set [_profileID, _ok];
                };
                if (_ok) then {_troopsUnsorted pushBack _profile};
                if (!_preferSpecOps && {count _troopsUnsorted >= _size}) exitWith {};
            } forEach _byDistance;

            // Expand only while the current radius cannot fill the section.
            ((count _troopsUnsorted < _size) && {_radius < 15000});
        } do {
            _radius = _radius + 2000;
        };

        // An attack grown by a large idle reserve (TACOM's _sizeBase) takes its extra groups from where the idle groups
        // pile up, not from those nearest the target: on the MSI (13 Nov) the ~190 groups at Loy Manara were never the
        // nearest to any target, so the bigger attacks were filled from the front and the pile stayed. The pile is the
        // 500 m square holding the most idle groups (25 or more) within 10 km of the target; short of that, the
        // nearest groups fill the section as before.
        if (_sizeBase >= 0 && {_size > _sizeBase} && {!_preferSpecOps} && {count _troopsUnsorted > _sizeBase}) then {
            private _profilesById = [ALiVE_profileHandler,"profilesById"] call ALiVE_fnc_hashGet;
            private _cells = createHashMap;
            {
                private _p = _profilesById get _x;
                // groups of 1 or 2 men (sentry pairs guarding a base) are left where they are: as padding they'd take
                // a group's place in the attack and add next to nothing to it
                if (!isNil "_p" && {([_p,"unitCount",0] call ALiVE_fnc_HashGet) >= 3}) then {
                    private _ppos = [_p,"position",[0,0,0]] call ALiVE_fnc_HashGet;
                    private _key = [floor ((_ppos select 0) / 500), floor ((_ppos select 1) / 500)];
                    (_cells getOrDefault [_key, [], true]) pushBack _p;
                };
            } forEach _troops;
            private _best = [];
            private _bestKey = [];
            {
                private _centre = [(_x select 0) * 500 + 250, (_x select 1) * 500 + 250, 0];
                if (count _y > count _best && {_centre distance2D _pos < 10000}) then { _best = _y; _bestKey = _x };
            } forEach _cells;
            if (count _best >= 25) then {
                // the attack's own groups are the nearest as before, but sentry pairs are passed over for the next
                // nearest when there are enough others, and the pile gives the rest
                private _big = _troopsUnsorted select { ([_x,"unitCount",0] call ALiVE_fnc_HashGet) >= 3 };
                private _chosen = (if (count _big >= _sizeBase) then {_big} else {_troopsUnsorted}) select [0, _sizeBase];
                private _centre = [(_bestKey select 0) * 500 + 250, (_bestKey select 1) * 500 + 250, 0];
                private _pile = [_best, [_centre], { ([_x,"position",[0,0,0]] call ALiVE_fnc_HashGet) distance2D _Input0 }, "ASCEND"] call ALiVE_fnc_SortBy;
                {
                    if (count _chosen >= _size) exitWith {};
                    private _profile = _x;
                    private _profileID = [_profile,"profileID",""] call ALiVE_fnc_HashGet;
                    private _ok = _checked get _profileID;
                    if (isNil "_ok") then {
                        _ok = call _fnc_valid;
                        _checked set [_profileID, _ok];
                    };
                    if (_ok && {!(_profile in _chosen)}) then { _chosen pushBack _profile };
                } forEach _pile;
                // the nearest ones fill anything the pile could not
                { if (count _chosen < _size && {!(_x in _chosen)}) then { _chosen pushBack _x } } forEach (_big + _troopsUnsorted);
                _troopsUnsorted = _chosen;
            };
        };

        //Sort by distance
        _troops = [_troopsUnsorted,[_pos],
                    {([_x,"position",_Input0] call ALiVE_fnc_HashGet) distance _Input0}
                        ,"ASCEND",
                    {!isnil "_x" && {count _x > 2}}
                    ] call ALiVE_fnc_SortBy;

        // A recon order goes to the faction's SpecOps groups first, nearest first, then to the nearest of
        // the rest. A profile keeps only its group's class name, so the category is read back from the
        // faction's group config, through its custom mapping when it has one.
        if (_preferSpecOps) then {
            if (isNil "ALIVE_groupConfig" || {isNil "ALiVE_GROUP_CONFIG_DATA_GENERATED"}) then { [] call ALIVE_fnc_groupGenerateConfigData };
            if (isNil "ALiVE_OPCOM_specOpsGroups") then { ALiVE_OPCOM_specOpsGroups = createHashMap };
            private _specOps = [];
            private _others = [];
            {
                if (isNil "_x") then { continue };
                private _faction = [_x,"faction",""] call ALiVE_fnc_HashGet;
                private _name = [_x,"objectType",""] call ALiVE_fnc_HashGet;
                private _key = format ["%1|%2", _faction, _name];
                private _is = ALiVE_OPCOM_specOpsGroups get _key;
                if (isNil "_is") then {
                    _is = false;
                    if (_faction isEqualType "" && {_name isEqualType ""} && {_name != ""}) then {
                        private _groupFaction = _faction;
                        private _type = "SpecOps";
                        if (!isNil "ALIVE_factionCustomMappings" && {_faction in (ALIVE_factionCustomMappings select 1)}) then {
                            private _mappings = [ALIVE_factionCustomMappings, _faction] call ALIVE_fnc_hashGet;
                            _groupFaction = [_mappings, "GroupFactionName", _faction] call ALIVE_fnc_hashGet;
                            private _mapped = [[_mappings, "GroupFactionTypes", [] call ALIVE_fnc_hashCreate] call ALIVE_fnc_hashGet, "SpecOps"] call ALIVE_fnc_hashGet;
                            if (!isNil "_mapped" && {_mapped isEqualType ""}) then { _type = _mapped };
                            private _groups = [_mappings, "Groups", []] call ALIVE_fnc_hashGet;
                            if ([_groups] call ALiVE_fnc_isHash && {_type in (_groups select 1)}) then {
                                private _listed = [_groups, _type, []] call ALIVE_fnc_hashGet;
                                if (_listed isEqualType [] && {_name in _listed}) then { _is = true };
                            };
                        };
                        if (!_is) then {
                            // a name the faction also uses in another category is kept as category>name too
                            private _cfg = [ALIVE_groupConfig, format ["%1_%2>%3", _groupFaction, _type, _name], configNull] call ALIVE_fnc_hashGet;
                            if (isNull _cfg) then {
                                _cfg = [ALIVE_groupConfig, format ["%1_%2", _groupFaction, _name], configNull] call ALIVE_fnc_hashGet;
                                if (!isNull _cfg) then {
                                    private _path = configHierarchy _cfg;
                                    _is = count _path > 1 && {(configName (_path select (count _path - 2))) == _type};
                                };
                            } else {
                                _is = true;
                            };
                        };
                    };
                    ALiVE_OPCOM_specOpsGroups set [_key, _is];
                };
                if (_is) then { _specOps pushBack _x } else { _others pushBack _x };
            } forEach _troops;
            // Recon By Special Forces Only: the rest are left out, so with no special forces group free the recon waits
            _troops = if ([_logic, "reconSpecOpsOnly", false] call ALiVE_fnc_HashGet) then { _specOps } else { _specOps + _others };
        };

        //Collect to section
        _section = [];
        {
            if (count _section == _size) exitwith {};

            if (!isnil "_x") then {_section pushback ([_x,"profileID",""] call ALiVE_fnc_HashGet)};
        } foreach _troops;

        _result = _section;

    };

    ///////////////////////////////////////////////////
    // Scan position for nearby profiles belonging to
    // the passed sides.
    // Returns array of all found profiles
    ///////////////////////////////////////////////////

    // Whether a group can't go to a place because the straight line there crosses the sea, the way a virtual
    // group moves. Boats and aircraft can always go. A land vehicle can't. A group on foot can when a boat can
    // carry it at sea: the Sea Transport setting, and a boat in its faction that seats it (Jman 4 Nov: the
    // quick reaction response, and an order for a group already on an objective, sent groups across the bay)
    // The ship a Start From Ship commander starts from, for a position (the module's): a static ship within 400 m, else
    // a ship that can sail, left where it was placed (every Naval Legends ship is one, TheLogatron on Discord, 28 Oct):
    // a large one, 40 m or more, not a submarine and not a boat. objNull for none. Also read by the profile system, which
    // must leave this ship real (fnc_createProfilesFromUnits).
    case "findStartShip": {
        private _position = _args;
        _result = nearestObjects [_position, ["StaticShip"], 400] param [0, objNull];
        if (isNull _result) then {
            private _sailing = (nearestObjects [_position, ["Ship"], 400]) select {
                alive _x && {!(_x isKindOf "Submarine")} && {sizeOf typeOf _x >= 40}
            };
            if (_sailing isNotEqualTo []) then { _result = _sailing select 0 };
        };
    };

    // Whether a group whose straight line to an objective crosses the sea can go round by land (#1375). Only with
    // pathfinding on, as its route then follows the land. The way round may be 3 km, or three times the straight line
    // if that's longer. False until the way is known, a few seconds after it's first asked for: the commander looks at
    // the objective again on its next pass.
    case "landWayRound": {
        _args params ["_profile","_to"];
        _result = false;
        if (isNil "ALiVE_pathfinder" || {!([ALiVE_profileSystem,"pathfinding",false] call ALiVE_fnc_hashGet)}) exitWith {};
        private _from = [_profile,"position",[0,0,0]] call ALiVE_fnc_HashGet;
        if (surfaceIsWater _from) exitWith {};
        // boats and aircraft keep to their own rules
        private _profileID = [_profile,"profileID",""] call ALiVE_fnc_HashGet;
        if (_profileID in ([_logic,"sea",[]] call ALiVE_fnc_HashGet) || {_profileID in ([_logic,"air",[]] call ALiVE_fnc_HashGet)}) exitWith {};
        private _onFoot = ([_profile,"vehiclesInCommandOf",[]] call ALiVE_fnc_hashGet) isEqualTo [] && {([_profile,"vehiclesInCargoOf",[]] call ALiVE_fnc_hashGet) isEqualTo []};
        private _way = [ALiVE_pathfinder,"landDistance",[_from,_to,_onFoot]] call ALiVE_fnc_pathfinder;
        _result = _way >= 0 && {_way <= ((3 * (_from distance2D _to)) max 3000)};
    };

    case "seaBlocked": {
        _args params ["_profile","_to"];
        _result = false;
        if (isNil "_profile" || {isNil "_to"} || {count _to < 2}) exitWith {};
        private _profileID = [_profile,"profileID",""] call ALiVE_fnc_HashGet;
        if (_profileID in ([_logic,"sea",[]] call ALiVE_fnc_HashGet) || {_profileID in ([_logic,"air",[]] call ALiVE_fnc_HashGet)}) exitWith {};
        private _vehicles = [_profile,"vehiclesInCommandOf",[]] call ALIVE_fnc_hashGet;
        private _floats = false;
        {
            private _vp = [ALIVE_profileHandler,"getProfile",_x] call ALIVE_fnc_profileHandler;
            if (!isNil "_vp" && {([_vp,"objectType",""] call ALiVE_fnc_HashGet) in ["Ship","Helicopter","Plane"]}) exitWith { _floats = true };
        } forEach (_vehicles + ([_profile,"vehiclesInCargoOf",[]] call ALIVE_fnc_hashGet));
        if (_floats) exitWith {};
        private _from = [_profile,"position",[0,0,0]] call ALiVE_fnc_HashGet;
        // one on the water (a shoreline group, or one stranded out at sea) is judged from the nearest land, so it can
        // still be sent home but can't wade off the beach and across the bay
        if (surfaceIsWater _from) then { _from = [_from] call ALiVE_fnc_getClosestLand };
        if (surfaceIsWater _from) exitWith {};
        // the straight line is walked every 50 m, and 150 m of water in a row is sea. crossesSea looks every 250 m
        // for two wet points running, so a line that clips a bay came and went as the group moved 150 m
        private _len = _from distance2D _to;
        private _dir = _from getDir _to;
        private _run = 0;
        private _wet = false;
        for "_d" from 50 to (_len - 50) step 50 do {
            if (surfaceIsWater (_from getPos [_d, _dir])) then { _run = _run + 1 } else { _run = 0 };
            if (_run >= 4) exitWith { _wet = true };
        };
        if (!_wet) exitWith {};
        if (_vehicles isNotEqualTo []) exitWith { _result = true };
        private _seaMode = toLower ([Alive_profileSystem,"seaTransport","auto"] call ALiVE_fnc_hashGet);
        if (_seaMode == "never") exitWith { _result = true };
        if (_seaMode == "always" || {toUpper ([_profile,"side",""] call ALiVE_fnc_HashGet) == "CIV"}) exitWith {};
        if (isNil "ALiVE_OPCOM_boatFits") then { ALiVE_OPCOM_boatFits = createHashMap };
        private _faction = [_profile,"faction",""] call ALiVE_fnc_HashGet;
        private _seats = (count ([_profile,"positions",[]] call ALiVE_fnc_HashGet)) - 1;
        private _key = format ["%1|%2", _faction, _seats];
        private _has = ALiVE_OPCOM_boatFits get _key;
        if (isNil "_has") then {
            _has = count ([_seats, [_faction], "SHIP"] call ALiVE_fnc_findVehicleType) > 0;
            ALiVE_OPCOM_boatFits set [_key, _has];
        };
        _result = !_has;
    };

    case "findProfilesNearPosition": {
        _args params ["_pos","_sides","_requireVisibility"];
        _pos = [_pos select 0, _pos select 1, 0];

        if (_requireVisibility) then {
            _pos = ATLtoASL _pos;
            _pos set [2,(_pos select 2) + 2];
        };

        private _nearEnemies = [];

        private _nearProfiles = [_pos, 800, [_sides,"entity"]] call ALIVE_fnc_getNearProfiles;
        {
            // a group wiped out since the search is an empty list by now, or one part way through being emptied, so its
            // ID and position are copied out first and it's left out (KH, 18 Dec)
            ((_x select 2) select [0, 5]) params ["", "", ["_profilePosition", 0], "", ["_profileID", 0]];
            if !(_profilePosition isEqualTypeParams [0,0,0] && {_profileID isEqualType ""}) then { continue };

            if (_requireVisibility) then {
                private _profilePosASL = ATLtoASL [_profilePosition select 0, _profilePosition select 1, 0];
                _profilePosASL set [2,(_profilePosASL select 2) + 2];

                if (_profilePosition distance _pos < 500 && { !(terrainIntersectASL [_profilePosASL, _pos]) }) then {
                    _nearEnemies pushbackunique [_profileID, _profilePosition]; // [id,pos]
                };
            } else {
                _nearEnemies pushbackunique [_profileID, _profilePosition]; // [id,pos]
            };
        } foreach _nearProfiles;

        _result = _nearEnemies;
    };

    case "attackentity";
    case "attackEntity": {
        ASSERT_TRUE(_args isequaltype [],str _args);

        private ["_target","_reserved","_sides","_size","_type","_proIDs","_knownE","_attackedE","_pos","_profiles","_profileIDs","_profile","_section","_profileID","_i","_waypoints","_posAttacker","_dist","_rtb","_fireSupport","_vehicleProfile","_vehicleType","_ATOtype"];

        _target = _args select 0;
        _size = _args select 1;
        _type = _args select 2;
        // Tactical Reinforcement Requests: profiles never to send (the hurt group asking for help); the three-argument
        // callers are unchanged
        private _exclude = _args param [3, []];

        _section = [];
        _profileIDs = [];
        _profiles = [];
        _dist = 1000;

        private _profilesById = [ALiVE_ProfileHandler,"profilesById"] call ALiVE_fnc_hashGet;
        
        _profile = _profilesById get _target;
        if (isnil "_profile") exitwith {_result = []}; //Exit early
        
        _side = [_logic,"side"] call ALiVE_fnc_HashGet;
        _factions = [_logic,"factions"] call ALiVE_fnc_HashGet;
        _sides = [_logic,"sidesenemy",["EAST"]] call ALiVE_fnc_HashGet;
        // copies: the pruning below marks entries in place, and the help loop may be reading the stored arrays
        _knownE = +([_logic,"knownentities",[]] call ALiVE_fnc_HashGet);
        _attackedE = +([_logic,"attackedentities",[]] call ALiVE_fnc_HashGet);
        _reserved = [_logic,"ProfileIDsReserve",[]] call ALiVE_fnc_HashGet;
        _pos = [_profile,"position"] call ALiVE_fnc_HashGet;

        _vehicles = ([_profile,"vehicleAssignments",[[],[]]] call ALIVE_fnc_hashGet) select 1;
        if (count _vehicles > 0) then {
            _vehicleProfile = _profilesById get (_vehicles select 0);
        };


        {
            _proIDs = [ALIVE_profileHandler, "getProfilesBySide",_x] call ALIVE_fnc_profileHandler;
            _profileIDs = _profileIDs + _proIDs;
        } foreach _sides;

        {
            if ((isnil "_x") || {_x select 0 == _target} || {!((_x select 0) in _profileIDs)}) then {
                _knownE set [_foreachIndex,"x"];
            };
        } foreach _knownE;
        _knownE = _knownE - ["x"];
        [_logic,"knownentities",_knownE] call ALiVE_fnc_HashSet;

        {
            if ((isnil "_x") || {time - (_x select 3) > 90} || {!((_x select 0) in _profileIDs)}) then {
                _attackedE set [_foreachIndex,"x"];
            };
        } foreach _attackedE;
        _attackedE = _attackedE - ["x"];
        [_logic,"attackedentities",_attackedE] call ALiVE_fnc_HashSet;

        // request-rate lever: when the mil_artillery "Call-for-fire rate" setting
        // is above Normal it broadcasts [contactsPerScan, cooldownSeconds]. Here
        // we fan a fresh ARTY_REQUEST across several known enemy contacts per scan
        // (not just the lead target below), each on its own short artillery
        // cooldown, independent of the 90s maneuver cooldown above. [0,0] (Normal,
        // or no artillery module) skips this block entirely - maneuver behaviour
        // is unchanged, so this is additive and default-off.
        // _side is already the side TEXT here ("EAST"), so str would wrap it in
        // quote characters and build a key the artillery module never publishes
        private _artyRate = missionNamespace getVariable [format ["ALIVE_MilArtillery_requestRate_%1", toUpper _side], [0,0]];
        if ((_artyRate select 0) > 0 && {["ALiVE_mil_artillery"] call ALiVE_fnc_IsModuleAvailable}) then {
            private _artyMax = _artyRate select 0;
            private _artyCd = _artyRate select 1;
            private _artyReq = [_logic,"artyRequestedEntities",[]] call ALiVE_fnc_HashGet;
            {
                if ((isnil "_x") || {time - (_x select 1) > _artyCd} || {!((_x select 0) in _profileIDs)}) then {
                    _artyReq set [_foreachIndex,"x"];
                };
            } forEach _artyReq;
            _artyReq = _artyReq - ["x"];
            private _artyAsym = ([_logic,"controltype",""] call ALiVE_fnc_HashGet) == "asymmetric";
            private _artySideObj = [_side] call ALiVE_fnc_sideTextToObject;
            private _artyFaction = _factions select 0;
            private _artyFired = 0;
            private _artyEvents = [];
            {
                if (_artyFired >= _artyMax) exitWith {};
                if (!isnil "_x" && {_x isEqualType []} && {count _x > 0}) then {
                    private _cID = _x select 0;
                    if (({!(isnil "_x") && {_x isEqualType []} && {(_x select 0) == _cID}} count _artyReq) < 1) then {
                        private _cProfile = _profilesById get _cID;
                        if (!isnil "_cProfile") then {
                            private _cPos = [_cProfile,"position"] call ALiVE_fnc_HashGet;
                            // _cID is still a member of _knownE (unlike the #887
                            // block, where _target was pruned at the top), so its
                            // own entry supplies the "self" count - no 1+ seed, or
                            // the weight would run one high and relax selectivity.
                            private _cContacts = ({
                                !isnil "_x" && {_x isEqualType []} && {count _x > 0} && {
                                    private _kP = _profilesById get (_x select 0);
                                    !isnil "_kP" && {([_kP,"position"] call ALiVE_fnc_HashGet) distance2D _cPos < 200}
                                }
                            } count _knownE);
                            private _aE = ['ARTY_REQUEST', [_cID, _cPos, _cContacts, _artySideObj, _artyFaction, _artyAsym],"OPCOM"] call ALIVE_fnc_event;
                            _artyEvents pushBack _aE;
                            _artyReq pushBack [_cID, time];
                            _artyFired = _artyFired + 1;
                        };
                    };
                };
            } forEach _knownE;

            if (_artyEvents isNotEqualTo []) then {
                [ALIVE_eventLog,"addEvents", _artyEvents] call ALIVE_fnc_eventLog;
            };

            [_logic,"artyRequestedEntities", _artyReq] call ALiVE_fnc_HashSet;
        };

        if ({!(isnil "_x") && {_x select 0 == _target}} count _attackedE < 1) then {
            ([_logic, ["infantry","motorized","mechanized","armored","artillery","AAA","air"]] call ALiVE_fnc_hashGetMany) params [
                "_infantry","_motorized","_mechanized","_armored","_artillery","_AAA","_air"
            ];

            switch (_type) do {
                case ("infantry") : {
                    _profiles = _infantry;
                    _dist = 1000;
                };
                case ("motorized") : {
                    _profiles = _motorized;
                    _dist = 3000;
                };
                case ("mechanized") : {
                    _profiles = _mechanized;
                };
                case ("armored") : {
                    _profiles = _armored;
                    _dist = 3000;
                };
                case ("artillery") : {
                    _profiles = _artillery;
                    _dist = 5000;
                    _fireSupport = true;
                };
                case ("AAA") : {
                    _profiles = _AAA;
                    _dist = 5000;
                };
                case ("air") : {
                    _profiles = _air;
                    _dist = 30000;
                    _rtb = true;
                };
                default {
                    _profiles = _infantry;
                };
            };


            if (!isnil "_rtb" && {["ALiVE_mil_ATO"] call ALiVE_fnc_IsModuleAvailable}) exitwith {
                _ATOtype = "CAS";

                // ["Calling ATO event"] call ALiVE_fnc_DumpR;

                _args = [
                    "RED",	// ROE
                    200,
                    "FULL",
                    0.1,
                    0.1,
                    2000,	// RADIUS
                    10,
                    [_target]  // TARGETS either profile or unit
                ];
                _event = ['ATO_REQUEST', [_ATOtype, [_side] call ALiVE_fnc_sideTextToObject, _factions select 0, _pos, _args],"OPCOM"] call ALIVE_fnc_event;
                _eventID = [ALIVE_eventLog,"addEvent", _event] call ALIVE_fnc_eventLog;

                _attackedE pushback [_target,_pos,_section,time];
                [_logic,"attackedentities", _attackedE] call ALiVE_fnc_HashSet;
            };

            // #887 - with the AI artillery module present, every contact
            // response also asks for a fire mission on the target: fires
            // precede maneuver. The QRF type switch above never selects
            // "artillery" (types come from the target vehicle class), so
            // gating the request on it meant no commander ever fired a
            // round. The artillery module's own gates (contact count,
            // range, cooldown, ammunition, concurrency) decide whether a
            // battery actually answers, so asking costs nothing when the
            // guns are busy, dry or out of range
            if (["ALiVE_mil_artillery"] call ALiVE_fnc_IsModuleAvailable) then {
                private _targetProfile = _profilesById get _target;
                if (!isnil "_targetProfile") then {
                    private _targetPos = [_targetProfile,"position"] call ALiVE_fnc_HashGet;

                    // contact weight: the target itself counts (it was pruned
                    // from the known-entities list above, so start at 1) plus
                    // known enemies near it - the artillery module applies
                    // its minimum-contact rule to this count
                    private _contacts = 1;
                    {
                        if (!isnil "_x" && {_x isEqualType []} && {count _x > 0}) then {
                            private _kProfile = _profilesById get (_x select 0);
                            if (!isnil "_kProfile") then {
                                if (([_kProfile,"position"] call ALiVE_fnc_HashGet) distance2D _targetPos < 200) then {
                                    _contacts = _contacts + 1;
                                };
                            };
                        };
                    } foreach _knownE;

                    private _asym = ([_logic,"controltype",""] call ALiVE_fnc_HashGet) == "asymmetric";

                    private _aEvent = ['ARTY_REQUEST', [_target, _targetPos, _contacts, [_side] call ALiVE_fnc_sideTextToObject, _factions select 0, _asym],"OPCOM"] call ALIVE_fnc_event;
                    [ALIVE_eventLog,"addEvent", _aEvent] call ALIVE_fnc_eventLog;
                };
            };

            // artillery sections themselves hold position and answer with
            // fire missions instead of driving at the enemy like line units
            if (!isnil "_fireSupport") exitwith {
                _attackedE pushback [_target,_pos,_section,time];
                [_logic,"attackedentities", _attackedE] call ALiVE_fnc_HashSet;
            };

            // with none of the asked-for kind, the first kind it has goes, and only as far as that kind
            // would go for its own call: an aircraft's 30 km reach sent trucks and foot groups 8 to 13 km
            // after a helicopter
            if (count _profiles == 0) then {
                {
                    _x params ["_kind", "_reach"];
                    if (_kind isnotequalto []) exitwith {
                        _profiles = _kind;
                        _dist = _reach;
                        _rtb = nil;
                    };
                } foreach [[_armored,3000],[_mechanized,1000],[_motorized,3000],[_infantry,1000]];
            };

            if (count _profiles > 0) then {

                // A QRF only needs _size sections (normally one or two). Query
                // the profile spatial grid instead of sorting every section in
                // the force, then keep a distance-ordered bounded candidate set.
                private _eligibleProfileIDs = createHashMap;
                {_eligibleProfileIDs set [_x, true]} forEach _profiles;
                private _nearProfiles = [_pos, _dist, [_side,"entity"]] call ALiVE_fnc_getNearProfiles;
                private _candidates = [];
                {
                    private _candidateProfile = _x;
                    private _profileID = [_candidateProfile,"profileID",""] call ALiVE_fnc_HashGet;

                    if (!isnil "_candidateProfile" && {_eligibleProfileIDs getOrDefault [_profileID, false]}) then {
                        private _candidatePos = [_candidateProfile, "position", []] call ALiVE_fnc_HashGet;
                        if !(_candidatePos isEqualTypeParams [0,0,0]) then { continue }; // wiped out since the search
                        private _aaBehVal = if (!isNil "ALIVE_aaProfileBehaviour") then {
                            [ALIVE_aaProfileBehaviour, _profileID] call ALIVE_fnc_hashGet
                        } else { nil };
                        private _isStaticAA = !isNil "_aaBehVal" && {typeName _aaBehVal == "STRING"} && {_aaBehVal == "static"};

                        private _candidateDistance = _pos distance _candidatePos;
                        if (_candidateDistance < _dist && {!(_profileID in _exclude)} && {!(_profileID in _reserved)} && {!_isStaticAA} && {!(!isNil "ALIVE_profileStationary" && {[ALIVE_profileStationary, _profileID, false] call ALIVE_fnc_hashGet})}
                            && {!([_logic,"seaBlocked",[_candidateProfile,_pos]] call MAINCLASS)}) then {
                            private _candidateWaypoints = [_candidateProfile,"waypoints"] call ALIVE_fnc_hashGet;

                            if (({!(isnil "_x") && {_profileID in (_x select 2)}} count _attackedE) < 1 && {count _candidateWaypoints <= 2}) then {
                                private _candidate = [_candidateDistance, _profileID, _candidateProfile, _candidatePos];
                                private _insertAt = _candidates findIf {(_candidate select 0) < (_x select 0)};
                                if (_insertAt < 0) then {
                                    _candidates pushBack _candidate;
                                } else {
                                    _candidates insert [_insertAt, [_candidate]];
                                };
                                if (count _candidates > _size) then {
                                    _candidates deleteAt _size;
                                };
                            };
                        };
                    };
                } forEach _nearProfiles;

                {
                    _x params ["_candidateDistance", "_profileID", "_profile", "_posAttacker"];
                    private _profileWaypoint = [];

                    if (!isnil "_rtb") then {
                        _profileWaypoint = [_posAttacker, 50] call ALIVE_fnc_createProfileWaypoint;
                        [_profileWaypoint,"statements",["true",
                            format["
                                if !(isServer) exitwith {};

                                _profile = [ALiVE_ProfileHandler,'getProfile',%1] call ALiVE_fnc_profileHandler;
                                _active = [_profile,'active',false] call ALiVE_fnc_HashGet;

                                if (_active) then {
                                    _group = _profile select 2 select 13;
                                    _group setSpeedmode 'LIMITED';
                                    {(vehicle _x) land 'LAND'} foreach (units _group);
                                } else {
                                    _vehicleProfiles = [_profile,'vehiclesInCommandOf',[]] call ALIVE_fnc_hashGet;

                                    {
                                        _vehicleProfile = [ALiVE_ProfileHandler,'getProfile',_x] call ALiVE_fnc_ProfileHandler;
                                        [_vehicleProfile,'engineOn',false] call ALIVE_fnc_HashSet;
                                    } foreach _vehicleProfiles;
                                };
                            ",str(_profileID)]
                        ]] call ALIVE_fnc_hashSet;

                        [_profile,"insertWaypoint",_profileWaypoint] call ALIVE_fnc_profileEntity;
                    };

                    _profileWaypoint = [_pos, 50, "MOVE", "FULL", 50, [], "LINE"] call ALIVE_fnc_createProfileWaypoint;
                    [_profile,"insertWaypoint",_profileWaypoint] call ALIVE_fnc_profileEntity;
                    // Integrate: LAMBS hunts the target down once the group is close
                    ["order", [_profileID, "attack", _pos, _target, -1]] call ALiVE_fnc_lambs;
                    _section pushBack _profileID;
                } forEach _candidates;

                if (count _section > 0) then {
                    _attackedE pushback [_target,_pos,_section,time];
                    [_logic,"attackedentities",_attackedE] call ALiVE_fnc_HashSet;
                    //player sidechat format["Group %1 is attacked by %2",_target, _section];
                };
            } else {
                ["OPCOM has no troops to respond on TACOM request for QRF on %1 of type %2",_target,_type] call ALiVE_fnc_DumpR;
            };
        } else {
            //player sidechat format["Target %1 already beeing attacked, dead or not existing for any reason...!",_target];
        };

        _result = _section;
    };

    ///////////////////////////////////////////////////
    // Tactical Reinforcement Requests (A. Ares on Discord, 26 Oct): a group that has lost
    // half the men it had when the fight started, with an enemy still within
    // 500 m, asks for two free groups that can reach that enemy. The answer is
    // attackEntity aimed at the enemy with the hurt group excluded, so it keeps
    // that case's reach rules and artillery request. Its own cooldown lives in
    // helpState; an enemy already in attackedentities is skipped, and help asks
    // for the same 2 sections TACOM sends, so whichever answers first the enemy
    // gets the full response.
    // Returns [[hurtID, enemyID, helpers], ...] for this pass.
    ///////////////////////////////////////////////////

    case "callForHelp": {
        if (!isServer) exitWith { _result = [] };

        private _HELP_RATIO    = 0.5;  // ask once strength is at or below this share of the peak
        private _HELP_MIN_LOST = 2;    // and at least this many men are gone (no 2-man false alarms)
        private _HELP_RECENT   = 120;  // seconds since the last loss for the fight to count as live
        private _HELP_RESET    = 300;  // seconds without a loss before what is left counts as full strength
        private _HELP_COOLDOWN = 120;  // seconds between asks by the same group
        private _HELP_MAX      = 2;    // attackEntity calls per pass, answered or not
        private _HELP_RANGE    = 500;  // the enemy has to be this close to the hurt group
        // Players as the last resort (AshTray on Discord, 6 Nov): a group whose calls nobody could answer this many times
        // in a row hands the fight to the nearest player group on its side within reach, as a Destroy Infantry task.
        // The group then stays quiet for the hold, as the players are on the way
        private _HELP_PLAYER_AFTER = 3;
        private _HELP_PLAYER_RANGE = 3000;
        private _HELP_PLAYER_HOLD  = 1800;

        private _factions  = [_logic, "factions", []] call ALiVE_fnc_HashGet;
        private _state     = [_logic, "helpState", createHashMap] call ALiVE_fnc_HashGet;
        private _sentMap   = [_logic, "helpSent", createHashMap] call ALiVE_fnc_HashGet;
        private _unanswered = [_logic, "helpUnanswered", createHashMap] call ALiVE_fnc_HashGet;
        if !(_unanswered isEqualType createHashMap) then { _unanswered = createHashMap; [_logic, "helpUnanswered", _unanswered] call ALiVE_fnc_HashSet };
        // the nearest player group free to take a task, as C2ISTAR picks one for the commander's own orders: not opted
        // out of automatic orders, not already on a task, allowed this kind of task. Only while automatic player tasks
        // are on and the mission's automatic task list allows Destroy Infantry. Returns the task's ID, or "" when none
        private _fnc_playerHelp = {
            params ["_hurtID", "_hurtPos", "_enemyID", "_enemyPos"];
            if (isNil "ALIVE_MIL_C2ISTAR" || {isNil "ALIVE_taskHandler"} || {isNil "ALIVE_eventLog"} || {isNil "ALiVE_fnc_playerOrders"}) exitWith {""};
            if !(missionNamespace getVariable ["ALiVE_c2istar_autoPlayerTasks", true]) exitWith {""};
            // an unset or empty list allows every type, as for the commander's own orders
            private _list = missionNamespace getVariable ["ALIVE_autoGeneratedTasks", []];
            if (_list isEqualType [] && {_list isNotEqualTo []} && {(_list findIf { _x isEqualType "" && {_x == "DestroyInfantry"} }) < 0}) exitWith {""};
            private _enemy = _profilesById get _enemyID;
            if (isNil "_enemy") exitWith {""};
            private _enemyFaction = [_enemy, "faction", ""] call ALiVE_fnc_HashGet;
            if (_enemyFaction == "") exitWith {""};
            private _g = ["selectEligibleGroup", [_mySide, "", _hurtPos, "DestroyInfantry"]] call ALiVE_fnc_playerOrders;
            if (isNil "_g" || {!(_g isEqualType [])} || {count _g < 10}) exitWith {""};
            _g params ["_group", "_groupID", "", "_ids", "_names", "", "", "_groupPos", "", "_groupFaction"];
            if ((_groupPos distance2D _hurtPos) > _HELP_PLAYER_RANGE) exitWith {""};
            private _taskID = format ["HELP_%1_%2", _groupID, floor time];
            private _taskData = [_taskID, "OPCOM", _mySide, _groupFaction, "DestroyInfantry", "Map", +_enemyPos, [_ids, _names], _enemyFaction, "Y", "Group"];
            [ALIVE_eventLog, "addEvent", ["TASK_GENERATE", _taskData, "OPCOM"] call ALIVE_fnc_event] call ALIVE_fnc_eventLog;
            private _place = [_hurtPos] call ALIVE_fnc_taskGetNearestLocationName;
            if (isNil "_place" || {!(_place isEqualType "")} || {_place == ""}) then { _place = "grid " + mapGridPosition _hurtPos };
            [_logic, "opRadio", format ["A friendly unit is pinned down near %1 and no support is in reach. %2, move to assist.", _place, groupId _group]] call ALiVE_fnc_OPCOM;
            ["OPCOM HELP - %1: group %2 still alone after %3 calls, Destroy Infantry task %4 given to player group %5 (%6 m away)",
                _mySide, _hurtID, _HELP_PLAYER_AFTER, _taskID, groupId _group, round (_groupPos distance2D _hurtPos)] call ALiVE_fnc_dump;
            _taskID
        };
        private _reserved  = [_logic, "ProfileIDsReserve", []] call ALiVE_fnc_HashGet;
        private _mySide    = [_logic, "side", "WEST"] call ALiVE_fnc_HashGet;
        private _profilesById = [ALiVE_ProfileHandler, "profilesById"] call ALiVE_fnc_hashGet;
        private _playerIDs = allPlayers apply { _x getVariable ["profileID", ""] };
        private _poolNames = ["infantry", "motorized", "mechanized", "armored"];
        private _pools = [_logic, _poolNames] call ALiVE_fnc_hashGetMany;
        private _poolReach = [1000, 3000, 1000, 3000]; // attackEntity's _dist for each kind

        private _ids = [];
        { _ids append ([ALiVE_ProfileHandler, "getProfilesByFaction", _x] call ALiVE_fnc_ProfileHandler) } forEach _factions;

        private _sent = [];
        private _calls = 0;
        private _seen = createHashMap;
        {
            private _id = _x;
            private _profile = _profilesById get _id;
            if (!isNil "_profile" && {([_profile, "type", ""] call ALiVE_fnc_HashGet) == "entity"} && {!(_id in _playerIDs)}) then {
                private _count = [_profile, "unitCount", 0] call ALiVE_fnc_HashGet;
                _seen set [_id, true];

                // [peak, last count, time of the last loss, time it last asked]
                private _s = _state getOrDefault [_id, [_count, _count, -1e9, -1e9]];
                _s params ["_peak", "_last", "_lostAt", "_askedAt"];
                if (_count < _last) then { _lostAt = time };
                if (_count > _peak) then { _peak = _count };
                // the fight is over: what is left is the new full strength
                if (_count < _peak && {time - _lostAt > _HELP_RESET}) then { _peak = _count; _unanswered deleteAt _id };
                _state set [_id, [_peak, _count, _lostAt, _askedAt]];

                if (_calls < _HELP_MAX
                    && {_count > 0}
                    && {_peak - _count >= _HELP_MIN_LOST}
                    && {_count <= _peak * _HELP_RATIO}
                    && {time - _lostAt <= _HELP_RECENT}
                    && {time - _askedAt > _HELP_COOLDOWN}
                    && {!(_id in _reserved)}
                    // Calls Need A Radio (#1189): a hurt group with no radio, and none within 300 m, can't ask
                    && {[_logic, "groupHeard", _profile] call MAINCLASS}) then {

                    private _pos = [_profile, "position", [0,0,0]] call ALiVE_fnc_HashGet;

                    // the enemy it is fighting: what TACOM's last scan found within range, else a fresh look.
                    // Both give [id, pos] pairs. Only a group that lost men in the last 2 minutes gets this far
                    private _near = ([_logic, "knownentities", []] call ALiVE_fnc_HashGet) select {
                        !isNil "_x" && {_x isEqualType []} && {count _x > 1} && {!isNil {_profilesById get (_x select 0)}}
                        && {((_x select 1) distance2D _pos) < _HELP_RANGE}
                    };
                    if (_near isEqualTo []) then {
                        _near = ([_logic, "scanForNearEnemies", [_pos, true]] call MAINCLASS) select { ((_x select 1) distance2D _pos) < _HELP_RANGE };
                    };
                    _near = [_near, [], { (_x select 1) distance2D _pos }, "ASCEND"] call BIS_fnc_sortBy;

                    // an enemy the commander is already dealing with (an attackedentities entry under 90 s old) is
                    // skipped and nothing is stamped, so the group asks again next minute once that entry has aged out
                    private _attacked = ([_logic, "attackedentities", []] call ALiVE_fnc_HashGet) select {
                        !isNil "_x" && {_x isEqualType []} && {count _x > 3} && {time - (_x select 3) <= 90}
                    };
                    private _enemyID = "";
                    {
                        private _cID = _x select 0;
                        if ((_attacked findIf { (_x select 0) == _cID }) < 0) exitWith { _enemyID = _cID };
                    } forEach _near;

                    if (_enemyID != "") then {
                        private _enemyPos = (_near select (_near findIf { (_x select 0) == _enemyID })) select 1;

                        // the hurt group's own kind first, then the others, each only when it has a group in reach of
                        // the enemy; a kind whose groups turn out to be busy hands on to the next
                        private _own = _pools findIf { !isNil "_x" && {_x isEqualType []} && {_id in _x} };
                        private _order = if (_own < 0) then { [0, 1, 2, 3] } else { [_own] + ([0, 1, 2, 3] - [_own]) };
                        private _candidates = ([_enemyPos, 3000, [_mySide, "entity"]] call ALIVE_fnc_getNearProfiles) apply {
                            [[_x, "profileID", ""] call ALiVE_fnc_HashGet, ([_x, "position", [0,0,0]] call ALiVE_fnc_HashGet) distance _enemyPos]
                        };
                        _candidates = _candidates select { (_x select 0) != _id };
                        private _helpers = [];
                        private _helpType = "";
                        private _tried = [];
                        {
                            private _pool = _pools select _x;
                            private _reach = _poolReach select _x;
                            if (_helpers isEqualTo [] && {_calls < _HELP_MAX} && {!isNil "_pool"} && {_pool isEqualType []}
                                && {(_candidates findIf { (_x select 1) < _reach && {(_x select 0) in _pool} }) >= 0}) then {
                                _helpType = _poolNames select _x;
                                _tried pushBack _helpType;
                                _calls = _calls + 1;
                                // 2 sections, as TACOM sends to an infantry contact: whichever answers first holds the
                                // enemy's attackedentities entry for 90 s, so help must not answer with less
                                private _r = [_logic, "attackEntity", [_enemyID, 2, _helpType, [_id]]] call MAINCLASS;
                                if (!isNil "_r" && {_r isEqualType []}) then { _helpers = _r };
                            };
                        } forEach _order;

                        // the cooldown starts only once someone is on the way; a group nobody could answer asks
                        // again next minute, for as long as its losses are recent
                        if (_helpers isNotEqualTo []) then {
                            _unanswered deleteAt _id;
                            _askedAt = time;
                            _state set [_id, [_peak, _count, _lostAt, _askedAt]];
                            _sent pushBack [_id, _enemyID, _helpers];
                            _sentMap set [_id, [_enemyID, _helpers, time]];
                            ["OPCOM HELP - %1: group %2 down to %3 of %4 asked for help against %5, %6 sent (%7)",
                                _mySide, _id, _count, _peak, _enemyID, _helpers, _helpType] call ALiVE_fnc_dump;
                        } else {
                            if (_tried isEqualTo []) then {
                                // no kind had a group in reach, so none was asked. "tried []" read as the commander
                                // ignoring the groups it has (AshTray on Discord, 6 Nov): say how far off the nearest
                                // of each kind is instead
                                private _nearest = [];
                                {
                                    private _kind = _x;
                                    private _pool = _pools select _forEachIndex;
                                    if (!isNil "_pool" && {_pool isEqualType []}) then {
                                        private _best = 1e9;
                                        {
                                            private _p = _profilesById get _x;
                                            if (_x != _id && {!isNil "_p"}) then {
                                                _best = _best min (([_p, "position", [0,0,0]] call ALiVE_fnc_HashGet) distance2D _enemyPos);
                                            };
                                        } forEach _pool;
                                        if (_best < 1e9) then { _nearest pushBack format ["%1 %2 km", _kind, (round (_best / 100)) / 10] };
                                    };
                                } forEach _poolNames;
                                ["OPCOM HELP - %1: group %2 down to %3 of %4 asked for help against %5, no group within reach (1 km for infantry and mechanized, 3 km for motorized and armored; nearest: %6)",
                                    _mySide, _id, _count, _peak, _enemyID, ["none left", _nearest joinString ", "] select (_nearest isNotEqualTo [])] call ALiVE_fnc_dump;
                            } else {
                                ["OPCOM HELP - %1: group %2 down to %3 of %4 asked for help against %5, nobody free (tried %6)",
                                    _mySide, _id, _count, _peak, _enemyID, _tried] call ALiVE_fnc_dump;
                            };
                            private _n = (_unanswered getOrDefault [_id, 0]) + 1;
                            _unanswered set [_id, _n];
                            if (_n >= _HELP_PLAYER_AFTER) then {
                                if (([_id, _pos, _enemyID, _enemyPos] call _fnc_playerHelp) != "") then {
                                    // quiet for the hold: the cooldown test passes again once it is over
                                    _unanswered deleteAt _id;
                                    _askedAt = time + _HELP_PLAYER_HOLD - _HELP_COOLDOWN;
                                    _state set [_id, [_peak, _count, _lostAt, _askedAt]];
                                };
                            };
                        };
                    };
                };
            };
        } forEach _ids;

        // forget groups that no longer exist, so the maps don't grow for the life of the mission
        { if !(_x in _seen) then { _state deleteAt _x } } forEach (keys _state);
        { if !(_x in _seen) then { _sentMap deleteAt _x } } forEach (keys _sentMap);
        { if !(_x in _seen) then { _unanswered deleteAt _x } } forEach (keys _unanswered);

        _result = _sent;
    };

    // Rescue Downed Air Crews (#1159): C2ISTAR's CSAR watcher hands over its own side's downed crew when there is nobody
    // on the side to give a rescue task to. Called unscheduled with [men, side text, aircraft class, hull key]; true when
    // a commander takes them, and only then does the caller take them out of the profile system. One rescue per commander at a time, and a
    // man who ejects a moment after the others joins the rescue still waiting for his crew to land.
    case "rescueCrew": {
        _result = false;
        if (!isServer || {isNil "OPCOM_instances"}) exitWith {};
        _args params [["_men", []], ["_sideText", ""], ["_class", ""], ["_hullKey", ""]];
        if !(_men isEqualType []) exitWith {};
        _men = _men select { _x isEqualType objNull && {alive _x} && {!isPlayer _x} };
        if (_men isEqualTo []) exitWith {};
        private _faction = faction (_men select 0);
        private _fnc_takes = {
            params ["_h", "_byFaction"];
            _h isEqualType [] && {count _h > 2}
            && {([_h, "rescueAirCrews", false] call ALiVE_fnc_HashGet) isEqualTo true}
            && {([_h, "side", ""] call ALiVE_fnc_HashGet) == _sideText}
            && {([_h, "controltype", ""] call ALiVE_fnc_HashGet) != "asymmetric"}
            && {!_byFaction || {_faction in ([_h, "factions", []] call ALiVE_fnc_HashGet)}}
        };
        // the commander of the crew's own faction, else any on its side
        private _i = OPCOM_instances findIf { [_x, true] call _fnc_takes };
        if (_i < 0) then { _i = OPCOM_instances findIf { [_x, false] call _fnc_takes } };
        if (_i < 0) exitWith {};
        private _h = OPCOM_instances select _i;
        private _name = getText (configFile >> "CfgVehicles" >> _class >> "displayName");
        if (_name == "") then { _name = _class };

        // [hull key, men, stage]
        private _job = [_h, "rescueJob", []] call ALiVE_fnc_HashGet;
        if (_job isEqualType [] && {_job isNotEqualTo []}) exitWith {
            if ((_job select 0) == _hullKey && {(_job select 2) == "landing"}) then {
                { (_job select 1) pushBackUnique _x } forEach _men;
                _result = true;
            } else {
                ["OPCOM RESCUE - %1: %2 crew from a %3 came down while another rescue is under way, so nobody goes for them", _sideText, count _men, _name] call ALiVE_fnc_dump;
            };
        };
        _job = [_hullKey, +_men, "landing"];
        [_h, "rescueJob", _job] call ALiVE_fnc_HashSet;
        _result = true;
        ["OPCOM RESCUE - %1: %2 crew from a %3 are down at grid %4, a rescue is being arranged", _sideText, count _men, _name, mapGridPosition (_men select 0)] call ALiVE_fnc_dump;

        [_h, _job, _name] spawn {
            params ["_logic", "_job", "_name"];
            private _RANGE = 6000;     // furthest a rescue group is sent from
            private _CLEAR = 500;      // no known enemy this close to the crew before anyone goes in
            private _WAIT  = 900;      // seconds to find a group before the crew is given up
            private _LEG   = 1200;     // seconds for each leg, out and back
            private _side = [_logic, "side", ""] call ALiVE_fnc_HashGet;
            private _factions = [_logic, "factions", []] call ALiVE_fnc_HashGet;
            private _men = _job select 1;
            private _fnc_left = { _men select { !isNull _x && {alive _x} } };
            private _fnc_say = { ["OPCOM RESCUE - %1: %2", _side, _this] call ALiVE_fnc_dump };
            private _fnc_retire = {
                private _left = call _fnc_left;
                if (_left isNotEqualTo []) then { ["retirePilots", "", [_left, "retire"], [], false] call ALIVE_fnc_taskCSAR };
            };
            private _fnc_known = {
                params ["_p"];
                (([_logic, "knownentities", []] call ALiVE_fnc_HashGet) findIf {
                    !isNil "_x" && {_x isEqualType []} && {count _x > 1} && {(_x select 1) isEqualType []} && {((_x select 1) distance2D _p) < _CLEAR}
                }) >= 0
            };

            // 1. down: out of the seat, chute or wreck once on the ground, onto safe ground, and held there
            private _until = time + 180;
            waitUntil {
                sleep 2;
                private _left = call _fnc_left;
                _left isEqualTo [] || {time > _until}
                || {(_left findIf { private _v = vehicle _x; ((getPosATL _v) select 2) > 3 || {abs (speed _v) > 3} }) < 0}
            };
            _job set [2, "waiting"];
            {
                private _unit = _x;
                if !(isNull objectParent _unit) then {
                    if (local _unit) then { moveOut _unit } else { [_unit] remoteExecCall ["moveOut", _unit] };
                };
                private _spot = ["findRestSpot", "", [getPosATL _unit, _unit], [], false] call ALIVE_fnc_taskCSAR;
                if (_spot isEqualTo []) then {
                    ["retirePilots", "", [[_unit], "retire"], [], false] call ALIVE_fnc_taskCSAR;
                    _men deleteAt (_men find _unit);
                } else {
                    if ((_spot distance2D _unit) > 0.5) then { _unit setPosATL _spot };
                    _unit setVariable ["ALIVE_csarHeld", true, true];
                    ["pilotHold", "", [_unit], [], false] remoteExec ["ALIVE_fnc_taskCSAR", _unit];
                };
            } forEach (call _fnc_left);
            if ((call _fnc_left) isEqualTo []) exitWith {
                [_logic, "rescueJob", []] call ALiVE_fnc_HashSet;
                format ["nobody from the %1 is left to rescue", _name] call _fnc_say;
            };
            private _at = getPosATL ((call _fnc_left) select 0);

            // 2. the nearest free motorised or mechanised group within reach, with a seat for each man
            private _force = ""; private _kind = "";
            private _why = "";
            _until = time + _WAIT;
            while { _force == "" && {time < _until} && {(call _fnc_left) isNotEqualTo []} } do {
                _why = "";
                if ([_at] call _fnc_known) then { _why = format ["a known enemy is within %1 m of them", _CLEAR] } else {
                    // a group with a free seat for each man first; the men ride on as a count, so a full one will do
                    private _full = ""; private _fullKind = "";
                    {
                        private _k = _x;
                        private _c = ([_logic, "NearestAvailableSection", [_at, 1, [_k], "MIL", true]] call MAINCLASS) param [0, ""];
                        private _p = if (_c isEqualType "" && {_c != ""}) then { [ALIVE_profileHandler, "getProfile", _c] call ALIVE_fnc_profileHandler };
                        if (!isNil "_p" && {!([_p, "busy", false] call ALiVE_fnc_HashGet)}
                            && {(([_p, "position", [0,0,0]] call ALiVE_fnc_HashGet) distance2D _at) <= _RANGE}) then {
                            private _seats = 0;
                            {
                                private _vp = [ALIVE_profileHandler, "getProfile", _x] call ALIVE_fnc_profileHandler;
                                if (!isNil "_vp") then { private _e = _vp call ALIVE_fnc_profileVehicleAssignmentGetEmptyPositions; _seats = _seats + ((_e param [4, 0]) max 0) + ((_e param [5, 0]) max 0) };
                            } forEach ([_p, "vehiclesInCommandOf", []] call ALiVE_fnc_HashGet);
                            if !([_logic, "seaBlocked", [_p, _at]] call MAINCLASS) then {
                                if (_seats >= count (call _fnc_left)) exitWith { _force = _c; _kind = _k };
                                if (_full == "") then { _full = _c; _fullKind = _k };
                            };
                        };
                        if (_force != "") exitWith {};
                    } forEach ["motorized", "mechanized"];
                    if (_force == "" && {_full != ""}) then { _force = _full; _kind = _fullKind };
                    if (_force == "") then { _why = format ["no free motorised or mechanised group is within %1 km", _RANGE / 1000] };
                };
                if (_force == "") then { sleep 20 };
            };
            if (_force == "") exitWith {
                call _fnc_retire;
                [_logic, "rescueJob", []] call ALiVE_fnc_HashSet;
                format ["nobody went for the %1 crew at grid %2: %3", _name, mapGridPosition _at, [_why, "they did not survive"] select ((call _fnc_left) isEqualTo [])] call _fnc_say;
            };

            // where it brings them: a logistics hub, else the HQ, else the nearest quiet objective, else where it started
            private _profile = [ALIVE_profileHandler, "getProfile", _force] call ALIVE_fnc_profileHandler;
            private _from = [_profile, "position", [0,0,0]] call ALiVE_fnc_HashGet;
            private _picks = [];
            if (!isNil "ALIVE_ML_supplyNetwork") then {
                private _hubs = []; private _hqs = [];
                {
                    {
                        if (_x isEqualType [] && {count _x > 0} && {(_x select 0) isEqualType []}) then {
                            if ((_x param [3, ""]) isEqualTo "HUB") then { _hubs pushBack [_x select 0, "a logistics hub"] } else {
                                if (_x param [2, false]) then { _hqs pushBack [_x select 0, "the commander's HQ"] };
                            };
                        };
                    } forEach ([ALIVE_ML_supplyNetwork, _x, []] call ALIVE_fnc_hashGet);
                } forEach _factions;
                _picks append ([_hubs, [], { (_x select 0) distance2D _at }, "ASCEND"] call BIS_fnc_sortBy);
                _picks append _hqs;
            };
            private _quiet = (([_logic, "objectives", []] call ALiVE_fnc_HashGet) select {
                !([_x, "deleted", false] call ALiVE_fnc_HashGet)
                && {([_x, "opcom_state", ""] call ALiVE_fnc_HashGet) in ["reserve", "reserving", "idle"]}
                && {!([_x, "manualTask", false] call ALiVE_fnc_HashGet)}
            }) apply { [[_x, "center", [0,0,0]] call ALiVE_fnc_HashGet, format ["objective %1", [_x, "objectiveID", ""] call ALiVE_fnc_HashGet]] };
            _picks append ([_quiet, [], { (_x select 0) distance2D _at }, "ASCEND"] call BIS_fnc_sortBy);
            private _r = _picks findIf {
                private _p = _x select 0;
                count _p > 1 && {!surfaceIsWater _p} && {(_p distance2D _at) > _CLEAR} && {!([_p] call _fnc_known)}
                && {!([_logic, "seaBlocked", [_profile, _p]] call MAINCLASS)}
            };
            (if (_r < 0) then { [_from, "where the group started"] } else { _picks select _r }) params ["_rear", "_rearWhat"];

            // held under a one-off objective while it is out, as a pulled-back group is, so the commander leaves it be
            private _objectivesByID = [_logic, "objectivesByID", createHashMap] call ALiVE_fnc_HashGet;
            private _seq = ([_logic, "manualTaskSequence", 0] call ALiVE_fnc_HashGet) + 1;
            private _mid = format ["%1_manual_%2", [_logic, "opcomID", "OPCOM"] call ALiVE_fnc_HashGet, _seq];
            while { !isNil {_objectivesByID get _mid} } do {
                _seq = _seq + 1;
                _mid = format ["%1_manual_%2", [_logic, "opcomID", "OPCOM"] call ALiVE_fnc_HashGet, _seq];
            };
            [_logic, "manualTaskSequence", _seq] call ALiVE_fnc_HashSet;
            private _hold = [_logic, "addObjective", [_mid, _at, 100, "internal", 100, "internal"]] call MAINCLASS;
            [_hold, "manualTask", true] call ALiVE_fnc_HashSet;
            [_hold, "manualSince", time] call ALiVE_fnc_HashSet;
            [_logic, "setObjectiveSection", [_hold, [_force]]] call MAINCLASS;

            private _fnc_send = {
                params ["_dest", "_speed"];
                [_profile, "clearWaypoints"] call ALIVE_fnc_profileEntity;
                [_profile, "clearActiveCommands"] call ALIVE_fnc_profileEntity;
                [_profile, "addWaypoint", [_dest, 30, "MOVE", _speed, 40, [], "NO CHANGE", "NO CHANGE", "AWARE"] call ALIVE_fnc_createProfileWaypoint] call ALIVE_fnc_profileEntity;
                private _stay = [_dest, 0, "HOLD", "LIMITED", 30, [], "NO CHANGE", "YELLOW", "AWARE"] call ALIVE_fnc_createProfileWaypoint;
                // never completes on its own: the group waits there for the next leg
                [_stay, "statements", ["false", ""]] call ALiVE_fnc_hashSet;
                [_profile, "addWaypoint", _stay] call ALIVE_fnc_profileEntity;
            };
            private _fnc_gone = {
                _profile = [ALIVE_profileHandler, "getProfile", _force] call ALIVE_fnc_profileHandler;
                isNil "_profile" || {isNil {([_logic, "objectivesByID", createHashMap] call ALiVE_fnc_HashGet) get _mid}}
            };
            private _fnc_handBack = {
                if (!isNil "_profile") then {
                    [_profile, "clearWaypoints"] call ALIVE_fnc_profileEntity;
                    [_profile, "clearActiveCommands"] call ALIVE_fnc_profileEntity;
                };
                if (!isNil {([_logic, "objectivesByID", createHashMap] call ALiVE_fnc_HashGet) get _mid}) then { [_logic, "removeObjective", _mid] call MAINCLASS };
                [_logic, "rescueJob", []] call ALiVE_fnc_HashSet;
            };
            private _fnc_near = { params ["_p", "_d"]; (([_profile, "position", [0,0,0]] call ALiVE_fnc_HashGet) distance2D _p) < _d };

            _job set [2, "out"];
            [_at, "FULL"] call _fnc_send;
            format ["%1 group %2 goes for %3 crew from the %4 at grid %5, %6 m away, and will bring them to %7",
                _kind, _force, count (call _fnc_left), _name, mapGridPosition _at, round (_from distance2D _at), _rearWhat] call _fnc_say;

            // 3. out to the crew
            _until = time + _LEG;
            waitUntil { sleep 10; (call _fnc_gone) || {(call _fnc_left) isEqualTo []} || {time > _until} || {[_at, 75] call _fnc_near} };
            if (call _fnc_gone) exitWith { call _fnc_handBack; call _fnc_retire; format ["group %1 was lost on its way to the %2 crew", _force, _name] call _fnc_say };
            if ((call _fnc_left) isEqualTo []) exitWith { call _fnc_handBack; format ["the %1 crew died before group %2 reached them", _name, _force] call _fnc_say };
            if !([_at, 75] call _fnc_near) exitWith { call _fnc_handBack; call _fnc_retire; format ["group %1 did not reach the %2 crew in %3 minutes", _force, _name, _LEG / 60] call _fnc_say };

            // 4. aboard: with the group spawned the men walk to its vehicle first, and ride on as a count
            private _g = _profile select 2 select 13;
            if (_profile select 2 select 1 && {_g isEqualType grpNull} && {!isNull _g}) then {
                private _ride = vehicle leader _g;
                {
                    private _unit = _x;
                    if (local _unit) then {
                        { _unit enableAI _x } forEach ["MOVE", "PATH"];
                        _unit setUnitPos "AUTO";
                        _unit doMove (getPosATL _ride);
                    };
                } forEach (call _fnc_left);
                private _walk = time + 30;
                waitUntil { sleep 1; time > _walk || {((call _fnc_left) findIf { (_x distance2D _ride) > 8 }) < 0} };
            };
            private _carried = count (call _fnc_left);
            { private _grp = group _x; deleteVehicle _x; _grp call ALiVE_fnc_DeleteGroupRemote } forEach (call _fnc_left);
            _job set [2, "back"];
            [_rear, "NORMAL"] call _fnc_send;
            format ["group %1 picked up %2 crew from the %3 and is bringing them to %4", _force, _carried, _name, _rearWhat] call _fnc_say;

            // 5. back to the rear, then handed back to the commander
            _until = time + _LEG;
            waitUntil { sleep 10; (call _fnc_gone) || {time > _until} || {[_rear, 100] call _fnc_near} };
            if (call _fnc_gone) exitWith { call _fnc_handBack; format ["group %1 was lost on the way back, with %2 crew from the %3", _force, _carried, _name] call _fnc_say };
            private _home = [_rear, 100] call _fnc_near;
            call _fnc_handBack;
            if (_home) then {
                format ["group %1 brought %2 crew from the %3 back to %4", _force, _carried, _name, _rearWhat] call _fnc_say;
            } else {
                format ["group %1 did not reach %2 in %3 minutes; the %4 crew from the %5 count as back", _force, _rearWhat, _LEG / 60, _carried, _name] call _fnc_say;
            };
        };
    };

    // Reinforcements left at the drop point (#1211). Military Logistics leaves each delivered group holding its drop point
    // with a garrison order, saved with it, until the commander needs it. The commander only takes the groups nearest a
    // target, so most stayed at the rear drop point for good: one server had 170 groups standing at one spot after a
    // day. Every minute, a group of this commander's still holding a drop point after 10 minutes goes to the reserve
    // of an objective the commander holds, a few at a time, so later orders can draw on it. Each objective takes a
    // share by its size, and the less-held ones go first. A group in a section or an order, a player's group, a parked,
    // Dug In or stationary group, and a Static order bought at a Logistics Hub are left alone. A save made before this
    // still has its pile, and it clears the same way.
    case "adoptDropIdle": {
        _result = 0;
        if (!isServer) exitWith {};

        private _WAIT = 600;    // seconds a group has held a drop point before it is handed out
        private _MAX  = 4;      // groups handed out a pass

        private _state = [_logic, "dropIdleSeen", createHashMap] call ALiVE_fnc_HashGet;
        if !(_state isEqualType createHashMap) then { _state = createHashMap };
        [_logic, "dropIdleSeen", _state] call ALiVE_fnc_HashSet;

        private _side = [_logic, "side", "EAST"] call ALiVE_fnc_HashGet;
        private _factions = ([_logic, "factions", []] call ALiVE_fnc_HashGet) apply { toLower _x };
        private _profilesById = [ALiVE_ProfileHandler, "profilesById"] call ALiVE_fnc_hashGet;
        private _playerIDs = allPlayers apply { _x getVariable ["profileID", ""] };
        private _reserved = [_logic, "ProfileIDsReserve", []] call ALiVE_fnc_HashGet;
        private _pending = ([_logic, "pendingorders", []] call ALiVE_fnc_HashGet) apply { _x select 1 };
        private _assignment = [_logic, "profileObjectiveAssignment", createHashMap] call ALiVE_fnc_HashGet;
        private _relief = [_logic, "reliefActive", createHashMap] call ALiVE_fnc_HashGet;
        if !(_relief isEqualType createHashMap) then { _relief = createHashMap };
        private _objectives = ([_logic, "objectives", []] call ALiVE_fnc_HashGet) select { !([_x, "deleted", false] call ALiVE_fnc_HashGet) };
        private _dugIn = [];
        { _dugIn append ([_x, "dugInMembers", []] call ALiVE_fnc_HashGet) } forEach _objectives;

        // a Static order bought at a Logistics Hub holds the hub itself, and stays there
        private _hubs = [];
        if (!isNil "ALIVE_ML_supplyNetwork") then {
            {
                {
                    if (_x isEqualType [] && {count _x > 3} && {(_x select 0) isEqualType []} && {(_x select 3) isEqualTo "HUB"}) then { _hubs pushBack (_x select 0) };
                } forEach ([ALIVE_ML_supplyNetwork, _x, []] call ALIVE_fnc_hashGet);
            } forEach ([_logic, "factions", []] call ALiVE_fnc_HashGet);
        };

        // groups holding a drop point: on foot, under Military Logistics' garrison order and nothing else to do
        private _idle = [];
        private _seen = createHashMap;
        {
            private _id = _x;
            private _p = _profilesById get _id;
            if (!isNil "_p" && {([_p, "type", ""] call ALiVE_fnc_HashGet) == "entity"}
                && {toLower ([_p, "faction", ""] call ALiVE_fnc_HashGet) in _factions}
                && {!(_id in _playerIDs)} && {!(_id in _reserved)} && {!(_id in _pending)} && {!(_id in _dugIn)}
                && {!(_id in _assignment)} && {!(_id in _relief)}
                && {!([_p, "busy", false] call ALiVE_fnc_HashGet)}
                && {!([_p, "isPlayer", false] call ALiVE_fnc_HashGet)}
                && {isNil "ALIVE_profileStationary" || {!([ALIVE_profileStationary, _id, false] call ALIVE_fnc_hashGet)}}) then {
                private _cmds = [_p, "activeCommands", []] call ALiVE_fnc_HashGet;
                // Military Logistics' order is [200, "false", point]; a Static Defence hold carries a fourth value
                private _i = _cmds findIf { (_x param [0, ""]) == "ALIVE_fnc_managedGarrison" && {count (_x param [2, []]) == 3} };
                if (_i >= 0 && {count _cmds == 1}) then {
                    private _at = ((_cmds select _i) select 2) select 2;
                    if (_at isEqualType [] && {count _at >= 2} && {(_hubs findIf { (_x distance2D _at) < 50 }) < 0}
                        && {(([_p, "position", [0,0,0]] call ALiVE_fnc_HashGet) distance2D _at) < 300}) then {
                        private _since = _state getOrDefault [_id, time];
                        _seen set [_id, _since];
                        if (time - _since >= _WAIT) then { _idle pushBack [_id, _p, _at] };
                    };
                };
            };
        } forEach ([_logic, "infantry", []] call ALiVE_fnc_HashGet);
        // a group that left the drop point starts its 10 minutes again if it is ever back
        _state = _seen;
        [_logic, "dropIdleSeen", _state] call ALiVE_fnc_HashSet;

        // logged when the counts change, not every minute they stay the same
        if (count _seen > 0 && {([_logic, "dropIdleLogged", []] call ALiVE_fnc_HashGet) isNotEqualTo [count _seen, count _idle]}) then {
            ["OPCOM %1: %2 group(s) holding a drop point, %3 of them for 10 minutes or more",
                [_logic, "logName", _side] call ALiVE_fnc_HashGet, count _seen, count _idle] call ALiVE_fnc_dump;
        };
        [_logic, "dropIdleLogged", [count _seen, count _idle]] call ALiVE_fnc_HashSet;
        if (_idle isEqualTo []) exitWith {};

        // held objectives, and how many groups each may hold in reserve: one per 100 m of its size, 2 to 6
        private _held = _objectives select {
            ([_x, "opcom_state", ""] call ALiVE_fnc_HashGet) in ["reserve", "reserving", "defend", "defending", "idle"]
            && {!([_x, "manualTask", false] call ALiVE_fnc_HashGet)}
            && {!(([_x, "objectiveType", ""] call ALiVE_fnc_HashGet) in ["internal"])}
        };
        if (_held isEqualTo []) exitWith {};
        private _room = _held apply {
            private _cap = 2 max (ceil (([_x, "size", 150] call ALiVE_fnc_HashGet) / 100)) min 6;
            _cap - count ([_x, "section", []] call ALiVE_fnc_HashGet)
        };

        // the longest-waiting first
        _idle = [_idle, [], { _state getOrDefault [_x select 0, time] }, "ASCEND"] call BIS_fnc_sortBy;
        private _given = createHashMap;
        {
            if (_result >= _MAX) exitWith {};
            _x params ["_id", "_p", "_at"];
            // the nearest held objective with room, the emptier first among those within 1 km of the nearest
            private _choices = [];
            {
                if ((_room select _forEachIndex) > 0) then {
                    private _c = [_x, "center", [0,0,0]] call ALiVE_fnc_HashGet;
                    if !([_at, _c] call ALiVE_fnc_crossesSea) then { _choices pushBack [_at distance2D _c, _forEachIndex] };
                };
            } forEach _held;
            if (_choices isNotEqualTo []) then {
                _choices sort true;
                private _near = (_choices select 0) select 0;
                _choices = _choices select { (_x select 0) < _near + 1000 };
                _choices = [_choices, [], { -(_room select (_x select 1)) }, "ASCEND"] call BIS_fnc_sortBy;
                private _k = (_choices select 0) select 1;
                private _objective = _held select _k;
                private _objID = [_objective, "objectiveID", ""] call ALiVE_fnc_HashGet;
                private _objPos = [_objective, "center", [0,0,0]] call ALiVE_fnc_HashGet;

                // the drop point's order ends here; the reserve order takes over
                [_p, "clearWaypoints"] call ALIVE_fnc_profileEntity;
                [_p, "clearActiveCommands"] call ALIVE_fnc_profileEntity;
                private _section = [_objective, "section", []] call ALiVE_fnc_HashGet;
                [_logic, "setObjectiveSection", [_objective, _section + [_id]]] call MAINCLASS;
                [_logic, "setSectionOrders", [_objective, _objID, "reserve", [[_objPos, _id]]]] call MAINCLASS;

                _room set [_k, (_room select _k) - 1];
                _state deleteAt _id;
                _result = _result + 1;
                (_given getOrDefault [_objID, [_objPos, 0], true]) set [1, ((_given get _objID) select 1) + 1];
            };
        } forEach _idle;

        {
            ["OPCOM %1 reserve: %2 idle group(s) from the drop point sent to %3 at grid %4",
                [_logic, "logName", _side] call ALiVE_fnc_HashGet, _y select 1, _x, mapGridPosition (_y select 0)] call ALiVE_fnc_dump;
        } forEach _given;
    };

    // Frontline (Jman, 11 Dec): the objectives a Frontline commander may attack, as a hashmap of objective IDs: those
    // not held within Front Depth of one it holds. An empty map means no limit (it holds nothing yet, or nothing is in
    // reach), so it takes the nearest as Invasion would rather than stall
    case "frontReach": {
        _result = createHashMap;
        private _depth = [_logic, "frontDepth", 1500] call ALiVE_fnc_HashGet;
        private _heldStates = ["reserve", "reserving", "defend", "defending", "idle"];
        private _objectives = ([_logic, "objectives", []] call ALiVE_fnc_HashGet) select { !([_x, "deleted", false] call ALiVE_fnc_HashGet) };
        private _held = (_objectives select { ([_x, "opcom_state", ""] call ALiVE_fnc_HashGet) in _heldStates }) apply { [_x, "center", [0,0,0]] call ALiVE_fnc_HashGet };
        if (_held isEqualTo []) exitWith {};
        {
            if !(([_x, "opcom_state", ""] call ALiVE_fnc_HashGet) in _heldStates) then {
                private _c = [_x, "center", [0,0,0]] call ALiVE_fnc_HashGet;
                if ((_held findIf { (_x distance2D _c) <= _depth }) >= 0) then { _result set [[_x, "objectiveID", ""] call ALiVE_fnc_HashGet, true] };
            };
        } forEach _objectives;
    };

    // The front line belongs to the mission, not to the first commander: one frame handler for all of them, started once
    // (registration can overlap during module init). It used to be a script like any other, and on a server with 750 scripts
    // waiting one update took over two hours (#1347). ALiVE_frontDirty asks for an update: set while one runs, the next one
    // follows straight after it with what is so by then. Several requests need only one.
    case "startFront": {
        if (!isServer) exitWith {};
        isNil {
            ALiVE_frontDirty = true;
            if (!isNil "ALiVE_frontDriver") exitWith {};
            ALiVE_frontDriver = [{
                params ["_state"];
                _state params ["_giveUpWaiting", "_allUp", "_nextUpdate", "_earliestUpdate", "_nextLook"];
                private _mapSent = false;
                if (time >= _nextLook) then {
                    _state set [4, time + 0.5];
                    // a finished front goes out to the players from here, 15 s or more after the last one
                    private _due = missionNamespace getVariable ["ALiVE_frontMapDue", -1];
                    if (_due >= 0 && {diag_tickTime >= _due}) then { _mapSent = true; [[], "frontMap", ["wake", 0, _due]] call ALiVE_fnc_OPCOM };

                    if (isNil "ALiVE_frontPass") then {
                        // The first ground waits until ALiVE is up and every commander, whatever its type, has looked at who
                        // is where and marked what it holds. One still loading its save holds nothing yet, so the other side
                        // was given nearly the whole map (Jman, 21 Dec, Takistan: 33 s from the first commander's start to
                        // the last one's look, against a limit of 30). Until then no front is drawn at all. A commander whose
                        // start ended without a look (no objectives) isn't waited for, and at 5 minutes the front starts
                        // anyway, so a missing or stale flag never strands the first revision. One that is later still asks
                        // for an update itself, with its first objective
                        if (!_allUp) then {
                            _allUp = (missionNamespace getVariable [QMOD(REQUIRE_INITIALISED), false]) && {
                                ((missionNamespace getVariable ["OPCOM_INSTANCES", []]) findIf {
                                    private _commanderModule = [_x, "module", objNull] call ALiVE_fnc_HashGet;
                                    !isNull _commanderModule
                                    && {!([_x, "firstLookDone", false] call ALiVE_fnc_HashGet)}
                                    && {!(_commanderModule getVariable ["startupComplete", true])}
                                }) < 0
                            };
                            if (!_allUp && {time >= _giveUpWaiting}) then {
                                _allUp = true;
                                ["OPCOM front line: ALiVE or a commander was still starting after 5 minutes, so the front is drawn without waiting any longer"] call ALiVE_fnc_dump;
                            };
                            if (_allUp) then { _state set [1, true] };
                        };
                        if (_allUp && {time >= _nextUpdate || {ALiVE_frontDirty && {time >= _earliestUpdate}}}) then {
                            // at most one start in 5 seconds, however many objectives change
                            _state set [2, time + ((missionNamespace getVariable ["ALiVE_frontStyle", []]) param [13, 60])];
                            _state set [3, time + 5];
                            ALiVE_frontDirty = false;
                            private _frontlineCommanders = (missionNamespace getVariable ["OPCOM_INSTANCES", []]) select {
                                ([_x, "controltype", ""] call ALiVE_fnc_HashGet) == "frontline"
                                && {!isNull ([_x, "module", objNull] call ALiVE_fnc_HashGet)}
                            };
                            private _maxFrontDepthM = 500;
                            {
                                _maxFrontDepthM = _maxFrontDepthM max (([_x, "frontDepth", 1500] call ALiVE_fnc_HashGet) min 5000);
                            } forEach _frontlineCommanders;
                            if (_frontlineCommanders isNotEqualTo [] || {count ((missionNamespace getVariable ["ALiVE_frontSnapshot", []]) param [3, createHashMap]) > 0}) then {
                                [[], "updateFront", [_maxFrontDepthM, _frontlineCommanders]] call ALiVE_fnc_OPCOM;
                            };
                        };
                    };
                };
                // sending the map takes a frame's share and more of its own
                if (_mapSent || {isNil "ALiVE_frontPass"}) exitWith {};

                // This frame's share of the update under way. At 25 fps and more it is the 3 ms a script gets in a frame anyway,
                // on a slower server down to half of that. The clock is looked at between the slices of a step, so a frame
                // can go over by one slice
                ALiVE_frontPass params ["_fsSteps", "_fsNames", "_fsGather", "_fsValues", "_fsStep", "_fsDone", "_fsItems", "_fsCount", "_fsSlice", "_fsBroken"];
                if (_fsBroken || {diag_tickTime - (_fsValues select (_fsNames find "_t0")) > 1800 && {_fsStep > 0}}) exitWith {
                    // the last frame never got to its end, or half an hour has gone without the update getting to its own. What is kept between updates may be half changed, so it goes
                    ["OPCOM front line: an update stopped halfway (step %1). The next one, in a minute, is worked out from nothing", (_fsSteps select (_fsStep max 0)) select 0] call ALiVE_fnc_dump;
                    ALiVE_frontTerritoryState = nil; ALiVE_frontTerritoryCache = nil; ALiVE_frontRowsRevision = nil; ALiVE_frontPass = nil;
                    _state set [2, time + 60]; _state set [3, time + 60];
                };
                ALiVE_frontPass set [9, true];
                // diag_tickTime gets coarse when a server has been up for hours (4 ms steps after 9), so the time of day counts too
                private _fsBegan = diag_tickTime;
                private _fsClock = { systemTimeUTC params ["", "", "", "", "", "_s", "_ms"]; 1000 * _s + _ms };
                private _fsBeganMs = call _fsClock;
                private _fsShare = linearConversion [15, 25, diag_fps, 1.5, 3, true];
                private _fsOver = false; private _fsStuck = false; private _fsYield = false; private _fsSlices = 0;
                private _stageDone = false; private _skipTo = ""; private _itemsBefore = 0;
                _fsValues params _fsNames;
                while {
                    !_fsOver && {!_fsStuck} && {!_fsYield} && {_fsSlices < 150} && {1000 * (diag_tickTime - _fsBegan) < _fsShare}
                    && {((call _fsClock) - _fsBeganMs + 60000) mod 60000 < _fsShare}
                } do {
                    _fsSlices = _fsSlices + 1;
                    if (_fsDone >= _fsCount) then {
                        _fsStep = _fsStep + 1;
                        if (_fsStep >= count _fsSteps) exitWith { _fsOver = true };
                        _fsSlice = (_fsSteps select _fsStep) select 1;
                        // below 0: it has something bigger to do in one go, so it begins with a new frame
                        if (_fsSlice < 0 && {_fsSlices > 1}) exitWith { _fsStep = _fsStep - 1; _fsYield = true };
                        _fsSlice = abs _fsSlice;
                        _fsItems = call ((_fsSteps select _fsStep) select 2);
                        if (isNil "_fsItems") exitWith { _fsStuck = true };
                        _fsCount = if (_fsItems isEqualType []) then { count _fsItems } else { [_fsItems, 1e9] select (_fsItems < 0) };
                        _fsDone = 0;
                        if (_skipTo != "") then {
                            _fsStep = (_fsSteps findIf { (_x select 0) == _skipTo }) - 1;
                            _skipTo = ""; _fsCount = 0;
                        };
                    } else {
                        private _fsWork = (_fsSteps select _fsStep) select 3;
                        if (_fsItems isEqualType []) then {
                            _itemsBefore = _fsDone;
                            _fsWork forEach (_fsItems select [_fsDone, _fsSlice]);
                            _fsDone = _fsDone + _fsSlice;
                        } else {
                            if (_fsItems < 0) then {
                                _stageDone = false;
                                for "_itemNo" from 1 to _fsSlice do { call _fsWork };
                                if (_stageDone) then { _fsDone = _fsCount };
                            } else {
                                for "_itemNo" from _fsDone to ((_fsDone + _fsSlice) min _fsCount) - 1 do _fsWork;
                                _fsDone = _fsDone + _fsSlice;
                            };
                        };
                    };
                };
                private _fsMs = 1000 * (diag_tickTime - _fsBegan);
                if (_fsMs > ((missionNamespace getVariable ["ALiVE_frontWorstFrame", [0, ""]]) select 0)) then { ALiVE_frontWorstFrame = [_fsMs, (_fsSteps param [_fsStep, ["end"]]) select 0] };
                if (_fsOver) then {
                    ALiVE_frontPass = nil;
                    _state set [2, time + ((missionNamespace getVariable ["ALiVE_frontStyle", []]) param [13, 60])];
                } else {
                    ALiVE_frontPass = [_fsSteps, _fsNames, _fsGather, call _fsGather, _fsStep, _fsDone, _fsItems, _fsCount, _fsSlice, _fsStuck];
                };
            }, 0, [time + 300, false, 0, 0, 0]] call CBA_fnc_addPerFrameHandler;
        };
    };

    // A read never starts work. Keep the returned paths independent of the worker's cache.
    case "frontTerritory": {
        _result = createHashMap;
        if (!isServer) exitWith {};
        private _completedFront = missionNamespace getVariable ["ALiVE_frontSnapshot", []];
        { _result set [_x, +_y] } forEach (_completedFront param [1, createHashMap]);
    };
    // Frontline territory (Jman 11 Dec, after maps of Verdun 1916, the Western Front 1918 and Ukraine 2024, and
    // Spyder's influence front): the ground each side holds, and the front as the edge where two sides' ground meets.
    // A grid of cells (200 m by default, set on C2ISTAR, at least a 120th of the map) gets a force from each side:
    // every objective a side holds pushes out its side's force, fading with distance (stronger for bigger
    // objectives), and so do its groups, more weakly (Groups Bend the Front, Group Force), counted only where the
    // enemy's commander has spotted them, so the front never shows the enemy what it can't know (when no other side
    // has a commander, a side's own groups count). Objectives no one holds give no force. A cell goes to the side
    // with the most force, and the shading runs right up to the line. Cells
    // further than Front Depth from every held objective go to the side holding the nearest one, so there are no
    // holes behind a line. The front of a side is the line where its force equals the strongest enemy force, traced
    // through the cells (marching squares, so it runs diagonally and curves), rounded off (Chaikin, two passes) and
    // only within Front Depth of a held objective; pockets and patches smaller than Smallest Pocket are left out.
    // Groups count only in clusters (Cluster Radius) of at least Smallest Force to Bend the Front men, tanks and
    // armoured cars weighed by Armour Weight; a cluster's force grows with its men and reaches Group Reach.
    // Worked out again when an objective changes hands or an attack starts, otherwise at most once per Front Update
    // Interval. Territory in ALiVE_frontMapPublished is [serverTime, cell size, [[row, first column, last column, side],
    // ...] runs of squares wholly one side's, [[side, [x,y] from, [x,y] to], ...] attacks under way, [[side, [x1,y1,
    // x2,y2, x3,y3, ...]], ...] triangles shading the squares the front cuts through]. x and y of 0 are the world's
    // south-west corner; the squares lie between cell centres, so a run covers x from (first column + 0.5) * cell to
    // (last column + 1.5) * cell and y from (row + 0.5) * cell to (row + 1.5) * cell. A side is "WEST", "EAST" or
    // "GUER", as in the commander rows. The sea gets no shading. Returns a
    // hashmap side -> its front lines [[[x,y], ...], ...]
    // One update of the front line: the steps it is made of, handed to the frame handler (startFront), which works them off a
    // little each frame. Each step is [name, how many items between two looks at the clock (below 0: it begins with a new frame), what makes its list,
    // what is done with each item]. The list is an array (each item is _x), a number (that many items, counted in _itemNo)
    // or -1 (over and over until _stageDone). _skipTo sends it on to another step. Everything the steps share is in _names:
    // those are kept between the frames, so none of them is made private in a step. Anything else a step makes is gone with it.
    // The groups, objectives and commanders are read in the first steps and not looked at again, so a change while an update
    // runs doesn't mix two situations in the map: it sets ALiVE_frontDirty, and the next update follows straight after.
    case "updateFront": {
        if (!isServer || {!isNil "ALiVE_frontPass"}) exitWith {};
        _args params ["_maxFrontDepthM", "_frontlineCommanders"];
        private _names = [
            "_maxFrontDepthM", "_frontlineCommanders", "_debugEnabled", "_result", "_scopeByCommander", "_sampledStates", "_publishFrontSnapshot", "_heldStates", "_configuredCellSizeM",
            "_groupsBend", "_groupForce", "_minPocket", "_minMen", "_clusterR", "_groupReach", "_armour", "_objectiveByLocation", "_contestedLocationKeys",
            "_claimsByLocation", "_contestedPoints", "_contestedObjectiveLog", "_emptyIdleCountBySide", "_attackArrows", "_attacksByCommander", "_enemySidesBySide", "_commanderSides", "_observerSideByProfile",
            "_groupSides", "_commanderReads", "_knownRows", "_objectiveRows", "_groupSpotsBySide", "_countedGroups", "_fieldSpots", "_roadblockSpots", "_pinnedBy",
            "_profileIDs", "_profileList", "_baseAreaKeys", "_baseSides", "_baseMarkers", "_takeRatio", "_placeKeys", "_placeList", "_claimKeys",
            "_claimLists", "_standingSides", "_countingSides", "_openKeys", "_lastStanding", "_lastCounting", "_nearestOpen", "_nearSpots", "_guardsByKey",
            "_lookAtOpen", "_heldPoints", "_influencePoints", "_territorySignature", "_territoryCache", "_t0", "_fr0", "_cellSizeM", "_gridWidth",
            "_cellCount", "_sides", "_fnc_filled", "_groups", "_byId", "_gridState", "_rebuildGrid", "_previousInfluencePoints", "_bForce",
            "_reachCount", "_sea", "_wet", "_owner", "_margins", "_squareOwners", "_edgePieces", "_frontSquares", "_previousClusterCells",
            "_fallbackCells", "_hSea", "_vSea", "_clusters", "_counted", "_bends", "_clusterSignature", "_dirtyMask", "_dirtyCells",
            "_markCellDirty", "_fnc_splat", "_splatRows", "_fnc_push", "_objCells", "_removedPoints", "_addedPoints", "_groupForces", "_clusterCells",
            "_objMask", "_clusterMask", "_allCells", "_ownerBefore", "_heldBySide", "_changedHeldBySide", "_recomputedMask", "_pinCandidates", "_keep",
            "_t1", "_pocketChangedOwner", "_fnc_setTo", "_offGround", "_pinCellsByPoint", "_updateCellMargin", "_objectiveLayout", "_pinCoverageCache", "_pinIndexByCell",
            "_pendingPins", "_pinsCached", "_cachedPinLists", "_pinIndicesByCell", "_effectivePinLists", "_affectedPinIndices", "_newPins", "_pinRows", "_cellsByObjectiveIndex",
            "_objectiveIndicesByCell", "_coverRows", "_near4", "_reusePocket", "_nearbyCells", "_a1", "_seen", "_comp", "_around",
            "_patchAt", "_seedCell", "_patchSide", "_flips", "_t2", "_edgeDataChanged", "_squareTemplates", "_dirtyRows", "_dirtySquares",
            "_outerChunks", "_outerPlaces", "_outerCount", "_tq", "_runsByRow", "_ownershipRuns", "_edgePiecesBySide", "_edgeTriangles", "_tr", "_orderedFrontSquares", "_mixed", "_contourCache",
            "_contourCells", "_contourOwners", "_opposingSidesByLine", "_sideNo", "_sd", "_v", "_contourMargins", "_contourInput", "_priorContour",
            "_reuseContour", "_adj", "_pt", "_acr", "_add", "_chains", "_walkKeys", "_walkNo", "_walkRound",
            "_walkAt", "_ch", "_chain", "_chainNo", "_part", "_at", "_l", "_la", "_closed",
            "_len", "_ar", "_votes", "_m", "_ma", "_round", "_roundedLine", "_runsA", "_lastA",
            "_lines", "_acrLines", "_frontRevision", "_rowJobs", "_rowObjectives"
        ];
        private _stages = [
            ["commanders", 1, {
                // Snapshot fields: revision, side lines, side cues, scopes keyed by commander ID.
                _scopeByCommander = createHashMap;
                _sampledStates = [];
                // Only completed, newly allocated results cross this boundary. Mutable grid state
                // stays in the worker. The triangles and the opposite side along each line matter
                // independently of the ownership runs.
                _publishFrontSnapshot = {
                    params ["_territoryCellSizeM", "_territoryRuns", "_territoryArrows", "_territoryTriangles", "_opposingSidesByLine"];
                    private _previousTerritory = missionNamespace getVariable ["ALiVE_frontLiveTerritory", []];
                    private _territoryChanged = (_previousTerritory param [1, 0]) != _territoryCellSizeM || {(_previousTerritory param [2, []]) isNotEqualTo _territoryRuns} || {(_previousTerritory param [3, []]) isNotEqualTo _territoryArrows} || {(_previousTerritory param [4, []]) isNotEqualTo _territoryTriangles};
                    private _previousSnapshot = missionNamespace getVariable ["ALiVE_frontSnapshot", [0]];
                    if (_territoryChanged || {_result isNotEqualTo (_previousSnapshot param [1, createHashMap])} || {_opposingSidesByLine isNotEqualTo (_previousSnapshot param [2, createHashMap])} || {_scopeByCommander isNotEqualTo (_previousSnapshot param [3, createHashMap])}) then {
                        private _revision = (_previousSnapshot select 0) + 1;
                        // one taken out while this was worked out has no row to wait for
                        private _there = (missionNamespace getVariable ["OPCOM_INSTANCES", []]) apply { [_x, "opcomID", ""] call ALiVE_fnc_HashGet };
                        private _requiredCommanders = (keys _scopeByCommander) select {
                            private _side = (_scopeByCommander get _x) select 0;
                            _x in _there && {(_result getOrDefault [_side, []]) isNotEqualTo []}
                        };
                        isNil {
                            if (_territoryChanged) then {
                                missionNamespace setVariable ["ALiVE_frontLiveTerritory", [round serverTime, _territoryCellSizeM, _territoryRuns, _territoryArrows, _territoryTriangles]];
                            };
                            missionNamespace setVariable ["ALiVE_frontSnapshot", [_revision, _result, _opposingSidesByLine, _scopeByCommander]];
                            [[], "frontMap", ["begin", _revision, _requiredCommanders]] call ALiVE_fnc_OPCOM;
                        };
                    };
                };
                _heldStates = ["reserve", "reserving", "defend", "defending", "idle"];
                (missionNamespace getVariable ["ALiVE_frontStyle", []]) params [["_s0", 0], ["_s1", 0], ["_s2", 0], ["_s3", 0], ["_s4", 0], ["_s5", 0], ["_s6", 0], ["_s7", 0], ["_s8", 0], ["_s9", 0],
                    ["_style0", 200], ["_style1", true], ["_style2", 0.25], ["_interval", 60], ["_style3", 4], ["_style4", 20], ["_style5", 300], ["_style6", 1000], ["_style7", 8]];
                _configuredCellSizeM = _style0; _groupsBend = _style1; _groupForce = _style2; _minPocket = _style3; _minMen = _style4; _clusterR = _style5; _groupReach = _style6; _armour = _style7;
                // every objective once (commanders often share them), with the side that holds it and its size
                _objectiveByLocation = createHashMap;
                _contestedLocationKeys = [];
                _claimsByLocation = createHashMap;
                _contestedPoints = [];
                _contestedObjectiveLog = [];
                _emptyIdleCountBySide = createHashMap;
                _attackArrows = []; _attacksByCommander = []; _enemySidesBySide = createHashMap;
                _commanderSides = [];
                _observerSideByProfile = createHashMap;     // profile IDs some commander has spotted -> that commander's side
                _groupSides = [];
                _result = createHashMap;
                _t0 = diag_tickTime; _fr0 = diag_frameNo;
                _debugEnabled = (_frontlineCommanders findIf { [_x, "debug", false] call ALiVE_fnc_HashGet }) >= 0;
                _commanderReads = []; _knownRows = []; _objectiveRows = [];
                (missionNamespace getVariable ["OPCOM_INSTANCES", []]) select [0]
            }, {
                private _commander = _x;
                private _commanderSide = [_commander, "side", ""] call ALiVE_fnc_HashGet;
                if (_commanderSide != "" && {!(_commanderSide in _commanderSides)}) then { _commanderSides pushBack _commanderSide };
                { if !(_x in _groupSides) then { _groupSides pushBack _x } } forEach ([_commanderSide] + ([_commander, "sidesenemy", []] call ALiVE_fnc_HashGet));
                if (_commanderSide != "") then { _enemySidesBySide set [_commanderSide, [_commander, "sidesenemy", []] call ALiVE_fnc_HashGet] };
                // what it has spotted and its objectives are read in the next two steps, a few at a time
                private _known = [_commander, "knownentities", []] call ALiVE_fnc_HashGet;
                for "_from" from 0 to (count _known - 1) step 50 do { _knownRows pushBack [_known select [_from, 50], _commanderSide] };
                private _commanderObjectives = [_commander, "objectives", []] call ALiVE_fnc_HashGet;
                for "_from" from 0 to (count _commanderObjectives - 1) step 8 do { _objectiveRows pushBack [count _commanderReads, _commanderObjectives select [_from, 8]] };
                _commanderReads pushBack [_commander, _commanderSide, [], [], []];
            }],
            ["spotted", 1, {
                _knownRows
            }, {
                _x params ["_known", "_commanderSide"];
                {
                    if (!isNil "_x" && {_x isEqualType []} && {count _x > 1}) then { _observerSideByProfile set [_x select 0, _commanderSide] };
                } forEach _known;
            }],
            ["objectives", 1, {
                _objectiveRows
            }, {
                _x params ["_readNo", "_objectives"];
                (_commanderReads select _readNo) params ["", "_commanderSide", "_attackTargetCenters", "_heldCenters", "_heldObjectives"];
                {
                    // Read this objective's CBA hash once. Find each key by name, since
                    // restored and newly created objectives may have different key orders.
                    if !(_x isEqualType [] && {count _x >= 3}) then { continue };
                    private _fieldNames = _x select 1;
                    private _values = _x select 2;
                    private _fieldIndex = _fieldNames find "deleted";
                    if (_fieldIndex >= 0 && {_values select _fieldIndex}) then { continue };
                    _fieldIndex = _fieldNames find "center";
                    private _center = if (_fieldIndex < 0) then { [0,0,0] } else { _values select _fieldIndex };
                    private _locationKey = format ["%1_%2", round ((_center select 0) / 20), round ((_center select 1) / 20)];
                    _fieldIndex = _fieldNames find "opcom_state";
                    private _objectiveState = if (_fieldIndex < 0) then { "" } else { _values select _fieldIndex };
                    if (_objectiveState == "attacking") then { _attackTargetCenters pushBack _center };
                    private _isHeld = _objectiveState in _heldStates;
                    // idle with no troops in its section: counted for the log (AS 11 Dec, a suspect for ground held twice)
                    if (_isHeld) then {
                        _heldCenters pushBack _center;
                        _fieldIndex = _fieldNames find "objectiveID";
                        _heldObjectives pushBack [if (_fieldIndex < 0) then { "" } else { _values select _fieldIndex }, +_center];
                        _fieldIndex = _fieldNames find "section";
                        private _sectionSize = if (_fieldIndex < 0) then { 0 } else { count (_values select _fieldIndex) };
                        if (_objectiveState == "idle" && {_sectionSize == 0}) then { _emptyIdleCountBySide set [_commanderSide, (_emptyIdleCountBySide getOrDefault [_commanderSide, 0]) + 1] };
                        (_claimsByLocation getOrDefault [_locationKey, [], true]) pushBack [_commanderSide, _sectionSize, _objectiveState in ["defend", "defending"]];
                    };
                    _sampledStates pushBack [_x, _objectiveState];
                    if !(_locationKey in _objectiveByLocation) then {
                        _fieldIndex = _fieldNames find "size";
                        private _objectiveSizeM = if (_fieldIndex < 0) then { 150 } else { _values select _fieldIndex };
                        _objectiveByLocation set [_locationKey, [round (_center select 0), round (_center select 1), "", round (_objectiveSizeM max 50)]];
                    };
                } forEach _objectives;
            }],
            ["scopes", 1, {
                _commanderReads
            }, {
                _x params ["_commander", "_commanderSide", "_attackTargetCenters", "_heldCenters", "_heldObjectives"];
                if ((_frontlineCommanders findIf { _x isEqualRef _commander }) >= 0 && {_heldObjectives isNotEqualTo []}) then {
                    private _commanderDepthM = ([_commander, "frontDepth", 1500] call ALiVE_fnc_HashGet) max 500 min 5000;
                    _scopeByCommander set [[_commander, "opcomID", ""] call ALiVE_fnc_HashGet, [_commanderSide, _commanderDepthM, _heldObjectives]];
                };
                // attacks under way: the arrows are made further down, once it is settled who has each objective two sides hold
                if (_heldCenters isNotEqualTo [] && {_attackTargetCenters isNotEqualTo []}) then { _attacksByCommander pushBack [_commanderSide, _heldCenters, _attackTargetCenters] };
            }],
            ["groups", 10, {
                // each side's groups as [x, y, men]
                _groupSpotsBySide = createHashMap;
                // the same groups for objectives nobody holds, further down: [x, y, number], the number into _countedGroups with
                // each one's [side, men]. Roadblock guards apart: by the pin and not by busyReason, which a restart turns into
                // "post", and at the roadblock's own place, held in their order, not where their leader happens to walk. A
                // roadblock's patrols have the same pin but walk 150 m round it, so they count as any other men do. A group with
                // no men left doesn't count there
                _countedGroups = []; _fieldSpots = []; _roadblockSpots = [];
                _pinnedBy = if (isNil "ALIVE_profileStationaryBy") then { createHashMap } else { (ALIVE_profileStationaryBy select 1) createHashMapFromArray (ALIVE_profileStationaryBy select 2) };
                // a list of the groups there are now: one added or taken out while this runs is seen by the next update
                private _profilesById = if (isNil "ALiVE_ProfileHandler") then { createHashMap } else { [ALiVE_ProfileHandler, "profilesById", createHashMap] call ALiVE_fnc_hashGet };
                _profileIDs = keys _profilesById; _profileList = values _profilesById;
                count _profileIDs
            }, {
                private _x = _profileIDs select _itemNo; private _y = _profileList select _itemNo;
                if (([_y, "type", ""] call ALiVE_fnc_hashGet) == "entity") then {
                    private _spot = [_y, "position", []] call ALiVE_fnc_hashGet;
                    if (_spot isEqualType [] && {count _spot >= 2}) then {
                        private _side = [_y, "side", ""] call ALiVE_fnc_hashGet;
                        private _men = count ([_y, "unitClasses", []] call ALiVE_fnc_hashGet);
                        (_groupSpotsBySide getOrDefault [_side, [], true]) pushBack [_spot select 0, _spot select 1, _men max 1];
                        if (_men > 0 && {_side in _groupSides}) then {
                            private _order = if ((_pinnedBy getOrDefault [_x, ""]) isEqualTo "roadblock") then { ([_y, "activeCommands", []] call ALiVE_fnc_hashGet) param [0, []] } else { [] };
                            if ((_order param [0, ""]) == "ALIVE_fnc_garrison") then {
                                private _place = ((_order param [2, [], [[]]]) param [14, [], [[]]]) param [0, [], [[]]];
                                if (count _place < 2) then { _place = _spot };
                                _roadblockSpots pushBack [_place select 0, _place select 1, count _countedGroups];
                            } else {
                                _fieldSpots pushBack [_spot select 0, _spot select 1, count _countedGroups];
                            };
                            _countedGroups pushBack [_side, _men];
                        };
                    };
                };
            }],
            ["markers", 30, {
                // a side's own base is its ground (Jman 14 Dec: on Takistan the BLUFOR main base, an airfield packed with BLUFOR
                // groups and with no objective of its own on it, lay in ground shaded as the enemy's).
                // - An area marker (rectangle or ellipse) named ALiVE_base_west, ALiVE_base_east or ALiVE_base_guer, numbered
                //   forms too, is that side's base: it is filled with held points of the side 600 m apart (closer, and they
                //   add up to swallow an enemy objective beside the base), so the area is its ground. A side's respawn marker drawn as an area counts the same way. Hostile men at twice the side's
                //   own men inside the area take all of it.
                // - A respawn marker that is only an icon (respawn_west, respawn_east, respawn_guerrila and numbered forms)
                //   counts as one held point at 150 m, the size an objective with none of its own is given, and the middle of
                //   the side's men within 600 m of it as a second (to the nearest 100 m, so men moving about the base do not
                //   have the ground worked out again every pass). Who stands there counts further down as for any objective.
                // A side with no such marker gets nothing new
                _baseAreaKeys = [];
                _baseSides = [["WEST", "respawn_west", "alive_base_west"], ["EAST", "respawn_east", "alive_base_east"], ["GUER", "respawn_guerrila", "alive_base_guer"]];
                _baseMarkers = [[], [], []];
                {
                    _x params ["_baseSide"];
                    // a side no AI Commander plays is hostile to the commanders that list it as an enemy
                    if !(_baseSide in _enemySidesBySide) then { _enemySidesBySide set [_baseSide, (keys _enemySidesBySide) select { _baseSide in (_enemySidesBySide get _x) }] };
                } forEach _baseSides;
                allMapMarkers
            }, {
                private _marker = _x; private _name = toLower _x;
                {
                    if (_name find (_x select 1) == 0 || {_name find (_x select 2) == 0}) then { (_baseMarkers select _forEachIndex) pushBack _marker };
                } forEach _baseSides;
            }],
            ["bases", 1, {
                private _baseRows = [];
                { private _base = _x; { _baseRows pushBack [_base, _x] } forEach (_baseMarkers select _forEachIndex) } forEach _baseSides;
                _baseRows
            }, {
                _x params ["_base", "_marker"];
                _base params ["_baseSide", "_respawnPrefix", "_areaPrefix"];
                private _fnc_basePoint = {
                    params ["_px", "_py", "_side"];
                    private _key = format ["base_%1_%2", round (_px / 20), round (_py / 20)];
                    if !(_key in _objectiveByLocation) then {
                        _objectiveByLocation set [_key, [round _px, round _py, "", 150]];
                        (_claimsByLocation getOrDefault [_key, [], true]) pushBack [_side, 1, true];
                    };
                    _key
                };
                private _basePos = getMarkerPos _marker;
                (getMarkerSize _marker) params [["_halfA", 0], ["_halfB", 0]];
                if ((markerShape _marker) in ["RECTANGLE", "ELLIPSE"] && {_halfA >= 100 || {_halfB >= 100}}) then {
                    // the whole area: taken as one by hostile men at twice the side's own inside it
                    private _fnc_menInArea = { private _men = 0; { _men = _men + (_x select 2) } forEach ((_groupSpotsBySide getOrDefault [_this, []]) inAreaArray _marker); _men };
                    private _ownMen = _baseSide call _fnc_menInArea;
                    private _areaSide = _baseSide; private _mostMen = 0;
                    {
                        private _menThere = _x call _fnc_menInArea;
                        if (_menThere > _mostMen && {_menThere >= _ownMen * 2}) then { _mostMen = _menThere; _areaSide = _x };
                    } forEach (_enemySidesBySide getOrDefault [_baseSide, []]);
                    private _markerDir = markerDir _marker;
                    // a little wider than the marker, so a point that falls on its edge is kept
                    private _areaWithEdge = [_basePos, _halfA + 10, _halfB + 10, _markerDir, (markerShape _marker) == "RECTANGLE"];
                    private _stepsA = floor (_halfA / 600); private _stepsB = floor (_halfB / 600);
                    private _made = 0;
                    for "_stepA" from -_stepsA to _stepsA do {
                        for "_stepB" from -_stepsB to _stepsB do {
                            // along and across the marker, which is turned clockwise by its direction
                            private _spot = [(_basePos select 0) + 600 * (_stepA * cos _markerDir + _stepB * sin _markerDir), (_basePos select 1) + 600 * (_stepB * cos _markerDir - _stepA * sin _markerDir), 0];
                            if (_made < 60 && {(_stepA == 0 && {_stepB == 0}) || {_spot inArea _areaWithEdge}}) then {
                                _baseAreaKeys pushBack ([_spot select 0, _spot select 1, _areaSide] call _fnc_basePoint);
                                _made = _made + 1;
                            };
                        };
                    };
                } else {
                    if ((toLower _marker) find _respawnPrefix == 0) then {
                        [_basePos select 0, _basePos select 1, _baseSide] call _fnc_basePoint;
                        private _ownSpots = (_groupSpotsBySide getOrDefault [_baseSide, []]) inAreaArray [[_basePos select 0, _basePos select 1, 0], 600, 600, 0, false];
                        private _ownMen = 0; private _sumX = 0; private _sumY = 0;
                        { _ownMen = _ownMen + (_x select 2); _sumX = _sumX + (_x select 0) * (_x select 2); _sumY = _sumY + (_x select 1) * (_x select 2) } forEach _ownSpots;
                        if (_ownMen > 0) then { [100 * round (_sumX / _ownMen / 100), 100 * round (_sumY / _ownMen / 100), _baseSide] call _fnc_basePoint };
                    };
                };
            }],
            ["claims", 2, {
                // how many times the other side's men a side needs to have an objective it does not hold alone
                _takeRatio = 2;
                // an objective two sides hold (each commander keeps its own list, so both can have it as defend, reserve or idle:
                // 41 of 110 on Altis, 11 Dec) goes to the side with troops in its section; with troops from both or neither it
                // is contested and held by no one, so the front runs through it
                _claimKeys = keys _claimsByLocation; _claimLists = values _claimsByLocation;
                count _claimKeys
            }, {
                private _x = _claimKeys select _itemNo; private _y = _claimLists select _itemNo;
                private _locationClaims = _y;
                private _objectivePoint = _objectiveByLocation get _x;
                private _claimingSides = []; { if !((_x select 0) in _claimingSides) then { _claimingSides pushBack (_x select 0) } } forEach _locationClaims;
                if (count _claimingSides == 1) then { _objectivePoint set [2, _claimingSides select 0] } else {
                    _contestedLocationKeys pushBack _x;
                    private _occupiedSides = []; { if ((_x select 1) > 0 && {!((_x select 0) in _occupiedSides)}) then { _occupiedSides pushBack (_x select 0) } } forEach _locationClaims;
                    // troops from neither: a side defending it has it over a side only keeping it in reserve or idle (Jman 14
                    // Dec: on Takistan the objective beside the BLUFOR main base, defended by BLUFOR and listed in reserve by
                    // the enemy with nobody from either on it, counted for no one, and the base lay in enemy ground). Two sides
                    // both defending it, or neither, leave it contested as before
                    if (_occupiedSides isEqualTo []) then {
                        private _defendingSides = []; { if (_x param [2, false] && {!((_x select 0) in _defendingSides)}) then { _defendingSides pushBack (_x select 0) } } forEach _locationClaims;
                        if (count _defendingSides == 1) then { _occupiedSides = _defendingSides };
                    };
                    // troops from both, or still nobody's: who stands there counts here too (Spicy, 21 Dec: on Korsac the power
                    // plant both commanders claimed was full of OPFOR tanks with no BLUFOR near, yet lay in BLUFOR's ground with a
                    // BLUFOR attack arrow starting on it). The side with at least twice the men of each other claimant within the
                    // objective's size has it; sides that aren't enemies of each other leave it contested
                    if (count _occupiedSides != 1) then {
                        private _circle = [[_objectivePoint select 0, _objectivePoint select 1, 0], _objectivePoint select 3, _objectivePoint select 3, 0, false];
                        private _menBySide = _claimingSides apply { private _men = 0; { _men = _men + (_x select 2) } forEach ((_groupSpotsBySide getOrDefault [_x, []]) inAreaArray _circle); _men };
                        private _mostMen = selectMax _menBySide;
                        private _strongest = _claimingSides select (_menBySide find _mostMen);
                        private _enemies = _enemySidesBySide getOrDefault [_strongest, []];
                        if (_mostMen > 0 && {(_claimingSides findIf { _x != _strongest && {!(_x in _enemies) || {_mostMen < _takeRatio * (_menBySide select (_claimingSides find _x))}} }) < 0}) then { _occupiedSides = [_strongest] };
                    };
                    if (count _occupiedSides == 1) then { _objectivePoint set [2, _occupiedSides select 0] } else {
                        // contested: every side that claims it pulls the same at its own spot, so the front runs through or
                        // right beside it (AS 11 Dec); no side's held ground, no pin
                        { _contestedPoints pushBack [_objectivePoint select 0, _objectivePoint select 1, _x, _objectivePoint select 3] } forEach _claimingSides;
                    };
                    // each double-held objective logged with each side's troops there (AS 11 Dec, to confirm the rule)
                    private _nearestPlace = if (_debugEnabled) then { nearestLocation [[_objectivePoint select 0, _objectivePoint select 1], ""] } else { locationNull };
                    _contestedObjectiveLog pushBack format ["%1 (%2) %3 -> %4", mapGridPosition [_objectivePoint select 0, _objectivePoint select 1], if (isNull _nearestPlace) then { "" } else { text _nearestPlace }, _locationClaims apply { [_x select 0, _x select 1] }, ["contested", _objectivePoint select 2] select (count _occupiedSides == 1)];
                };
            }],
            ["holders", 3, {
                // logged in parts, a long line being cut short in the log
                if (_contestedObjectiveLog isNotEqualTo (missionNamespace getVariable ["ALiVE_frontTwiceLog", []])) then {
                    missionNamespace setVariable ["ALiVE_frontTwiceLog", _contestedObjectiveLog];
                    if (_debugEnabled) then { for "_logOffset" from 0 to (count _contestedObjectiveLog - 1) step 6 do { ["OPCOM front territory: held by two sides (grid, place, [side, troops], goes to): %1", _contestedObjectiveLog select [_logOffset, 6]] call ALiVE_fnc_dump }; };
                };
                // who stands there counts (Jman 14 Dec: on Takistan an objective BLUFOR's commander still listed as held was
                // shaded BLUFOR's with 13 enemy groups inside its circle against 3 BLUFOR groups at its rim, and BLUFOR's attack
                // arrows began at its centre). An objective where a side hostile to its holder has at least twice the holder's
                // men within its size goes to that side for the ground and the arrows; of two hostile sides, to the one with
                // more men there. A holder with nobody inside loses it to any hostile men there. Men are counted group by
                // group (a vehicle's crew with its group) where they are now, spawned or not, so a force passing through
                // counts while it is inside. Only what the front shows changes: the commanders' own lists and orders are left
                // alone
                _placeKeys = keys _objectiveByLocation; _placeList = values _objectiveByLocation;
                count _placeKeys
            }, {
                private _x = _placeKeys select _itemNo; private _y = _placeList select _itemNo;
                private _holderSide = _y select 2;
                if (_holderSide != "" && {!(_x in _baseAreaKeys)}) then {
                    private _circle = [[_y select 0, _y select 1, 0], _y select 3, _y select 3, 0, false];
                    private _fnc_menInside = { private _men = 0; { _men = _men + (_x select 2) } forEach ((_groupSpotsBySide getOrDefault [_this, []]) inAreaArray _circle); _men };
                    private _holderMen = _holderSide call _fnc_menInside;
                    private _mostMen = 0; private _taker = "";
                    {
                        private _menThere = _x call _fnc_menInside;
                        if (_menThere > _mostMen && {_menThere >= _holderMen * _takeRatio}) then { _mostMen = _menThere; _taker = _x };
                    } forEach (_enemySidesBySide getOrDefault [_holderSide, []]);
                    if (_taker != "") then { _y set [2, _taker] };
                };
            }],
            ["roadblocks", 4, {
                // an objective nobody holds goes to the side whose men stand on it, for the ground only (Ares, 25 Dec: a town nobody
                // held, with five OPFOR roadblocks round it, lay in INDFOR's ground). Two sides both claiming one is another matter,
                // settled above. The strongest side there has it with twice the men of every other side that counts there. Who counts:
                // - roadblock guards: they stand still, so one group is enough. Roadblocks are built on the roads round an
                //   objective, up to 230 m beyond its size, so they count 250 m out, each for the one objective whose edge is
                //   nearest. Where that is one a side holds, or it stands on ground a side holds, it counts for none
                // - a side's other men: only within the objective's size, and from as many as a force needs to bend the front, or
                //   half that where they counted last time. So a squad passing through neither takes the ground nor takes it away
                // With nothing held anywhere there is no front, and nothing is looked at
                _standingSides = createHashMap; _countingSides = createHashMap;
                _openKeys = (keys _objectiveByLocation) select { ((_objectiveByLocation get _x) select 2) == "" && {!(_x in _claimsByLocation)} };
                _lookAtOpen = _openKeys isNotEqualTo [] && {_countedGroups isNotEqualTo []} && {(_placeList findIf { (_x select 2) != "" }) >= 0};
                _lastStanding = missionNamespace getVariable ["ALiVE_frontStandingSides", createHashMap];
                _lastCounting = missionNamespace getVariable ["ALiVE_frontCountingSides", createHashMap];
                _nearestOpen = createHashMap;       // roadblock group -> [metres from the edge, objective]
                if (_lookAtOpen && {_roadblockSpots isNotEqualTo []}) then { _openKeys } else { [] }
            }, {
                private _key = _x;
                (_objectiveByLocation get _key) params ["_centerX", "_centerY", "", "_sizeM"];
                {
                    private _fromEdge = (_x distance2D [_centerX, _centerY]) - _sizeM;
                    if (_fromEdge < ((_nearestOpen getOrDefault [_x select 2, [1e9]]) select 0)) then { _nearestOpen set [_x select 2, [_fromEdge, _key]] };
                } forEach (_roadblockSpots inAreaArray [[_centerX, _centerY, 0], _sizeM + 250, _sizeM + 250, 0, false]);
            }],
            ["roadblocksHeld", 6, {
                _nearSpots = [];
                if (count _nearestOpen > 0) then {
                    _nearSpots = _roadblockSpots select { (_x select 2) in _nearestOpen };
                    _placeList
                } else { [] }
            }, {
                private _y = _x;
                if ((_y select 2) != "") then {
                    _y params ["_centerX", "_centerY", "", "_sizeM"];
                    {
                        private _fromEdge = (_x distance2D [_centerX, _centerY]) - _sizeM;
                        if (_fromEdge <= 0 || {_fromEdge <= ((_nearestOpen getOrDefault [_x select 2, [1e9]]) select 0)}) then { _nearestOpen deleteAt (_x select 2) };
                    } forEach (_nearSpots inAreaArray [[_centerX, _centerY, 0], _sizeM + 250, _sizeM + 250, 0, false]);
                };
            }],
            ["standing", 3, {
                _guardsByKey = createHashMap;
                { (_guardsByKey getOrDefault [_y select 1, [], true]) pushBack _x } forEach _nearestOpen;
                if (_lookAtOpen) then { _openKeys } else { [] }
            }, {
                private _key = _x;
                private _point = _objectiveByLocation get _key;
                private _guards = _guardsByKey getOrDefault [_key, []];
                private _inside = _fieldSpots inAreaArray [[_point select 0, _point select 1, 0], _point select 3, _point select 3, 0, false];
                if (_guards isNotEqualTo [] || {_inside isNotEqualTo []}) then {
                    private _menThere = createHashMap; private _othersThere = createHashMap;
                    { (_countedGroups select _x) params ["_side", "_men"]; _menThere set [_side, (_menThere getOrDefault [_side, 0]) + _men] } forEach _guards;
                    { (_countedGroups select (_x select 2)) params ["_side", "_men"]; _othersThere set [_side, (_othersThere getOrDefault [_side, 0]) + _men] } forEach _inside;
                    private _countedBefore = _lastCounting getOrDefault [_key, []];
                    private _counting = (keys _othersThere) select { (_othersThere get _x) >= ([_minMen, _minMen / 2] select (_x in _countedBefore)) };
                    if (_counting isNotEqualTo []) then { _countingSides set [_key, _counting] };
                    { _menThere set [_x, (_menThere getOrDefault [_x, 0]) + (_othersThere get _x)] } forEach _counting;
                    if (count _menThere > 0) then {
                        private _mostMen = selectMax (values _menThere);
                        private _strongest = ((keys _menThere) select { (_menThere get _x) == _mostMen }) select 0;
                        if (((keys _menThere) findIf { _x != _strongest && {_mostMen < _takeRatio * (_menThere get _x)} }) < 0) then { _standingSides set [_key, _strongest] };
                    };
                };
            }],
            ["arrows", 1, {
                { (_objectiveByLocation get _x) set [2, _y] } forEach _standingSides;
                if (_debugEnabled && {_standingSides isNotEqualTo _lastStanding}) then {
                    ["OPCOM front territory: held by nobody, the ground goes to who stands there: %1", (keys _standingSides) apply { private _point = _objectiveByLocation get _x; [mapGridPosition [_point select 0, _point select 1], _point select 3, _standingSides get _x] }] call ALiVE_fnc_dump;
                };
                ALiVE_frontStandingSides = _standingSides; ALiVE_frontCountingSides = _countingSides;
                // attacks under way: from the nearest objective the side holds to the one it attacks. An objective that went to
                // another side above is no start for an arrow (Jman 14 Dec: on Takistan a BLUFOR attack arrow began at an
                // objective the enemy's troops stood on); with none left there is no arrow
                private _arrowRows = [];
                {
                    _x params ["_arrowSide", "_heldCenters", "_attackTargetCenters"];
                    private _ownCenters = _heldCenters select {
                        private _settled = _objectiveByLocation getOrDefault [format ["%1_%2", round ((_x select 0) / 20), round ((_x select 1) / 20)], []];
                        (_settled param [2, ""]) in ["", _arrowSide]
                    };
                    if (_ownCenters isNotEqualTo []) then { { _arrowRows pushBack [_arrowSide, _ownCenters, _x] } forEach _attackTargetCenters };
                } forEach _attacksByCommander;
                _arrowRows
            }, {
                _x params ["_arrowSide", "_ownCenters", "_attackTarget"];
                private _originsByDistance = [_ownCenters, [], { _x distance2D _attackTarget }, "ASCEND"] call BIS_fnc_sortBy;
                _attackArrows pushBack [_arrowSide, [round ((_originsByDistance select 0) select 0), round ((_originsByDistance select 0) select 1)], [round (_attackTarget select 0), round (_attackTarget select 1)]];
            }],
            ["bending", 1, {
                // A section becoming empty only changes ownership where several sides claim one place.
                ALiVE_frontContested = _contestedLocationKeys;
                private _objectivePoints = values _objectiveByLocation;
                _objectivePoints sort true;
                _heldPoints = _objectivePoints select { (_x select 2) != "" };
                // those nobody holds come last: where two overlap, the ground is drawn for the first in the list. They are marked with
                // a fifth value, true, and push the front far less than one a commander holds (AS 25 Dec: one roadblock of 8 men gave
                // its side 35 square km on Altis, as much as its commander holding the place): see _fnc_push and the nearest held
                // objectives further down
                if (count _standingSides > 0) then {
                    _heldPoints = ((keys _objectiveByLocation) select { !(_x in _standingSides) }) apply { _objectiveByLocation get _x };
                    _heldPoints = _heldPoints select { (_x select 2) != "" };
                    _heldPoints sort true;
                    private _standingPoints = (keys _standingSides) apply { _objectiveByLocation get _x };
                    _standingPoints sort true;
                    _heldPoints append (_standingPoints apply { _x + [true] });
                };
                _contestedPoints sort true;
                // the objectives that give force: held ones, and each claimant of a contested one
                _influencePoints = _heldPoints + _contestedPoints;
                if (_heldPoints isEqualTo [] || {count _scopeByCommander == 0}) exitWith {
                    if (!isNil "ALiVE_frontSnapshot") then {
                        [(worldSize / 120) max _configuredCellSizeM, [], [], [], createHashMap] call _publishFrontSnapshot;
                    };
                    _skipTo = "rows"; []
                };
                // worked out again when an objective changes hands, an attack starts or a setting changes, otherwise at most
                // once per interval (the groups move all the time)
                // the settings and the places of the forces big enough to bend the front decide whether anything needs
                // working out again. The objectives' own ground (their force, the sea, which cells are near the front) is
                // kept between passes and worked out again only when an objective changes hands (AS 11 Dec: a whole pass
                // took 9 to 12 s on Altis)
                _territorySignature = [_maxFrontDepthM, _heldPoints, _contestedPoints, _configuredCellSizeM, _groupsBend, _groupForce, _minPocket, _minMen, _clusterR, _groupReach, _armour];
                _territoryCache = missionNamespace getVariable ["ALiVE_frontTerritoryCache", []];
                // The timer is central. Even early updates check the observed force clusters below.
                // the per-pass lines only with the AI Commander's Debug on; otherwise one short line every 10 minutes (AS 12 Dec:
                // a live server's log)
                _cellSizeM = (worldSize / 120) max _configuredCellSizeM;
                _gridWidth = ceil (worldSize / _cellSizeM);
                _cellCount = _gridWidth * _gridWidth;
                _sides = [];
                { if !((_x select 2) in _sides) then { _sides pushBack (_x select 2) } } forEach _heldPoints;
                // filled by doubling: a value at a time, one map-sized list took several milliseconds
                _fnc_filled = { params ["_v"]; private _a = [_v]; while { count _a < _cellCount } do { _a = _a + _a }; _a resize _cellCount; _a };

                // the groups that bend the front: [x, y, side], spotted by an enemy commander (or no enemy commander exists)
                _groups = [];
                private _groupRows = [];
                if (_groupsBend && {_groupForce > 0}) then {
                    _byId = [ALiVE_ProfileHandler, "profilesById"] call ALiVE_fnc_hashGet;
                    {
                        private _gs = _x;
                        private _unwatched = (_commanderSides - [_gs]) isEqualTo [];
                        private _ids = [ALIVE_profileHandler, "getProfilesBySide", _gs] call ALIVE_fnc_profileHandler;
                        for "_from" from 0 to (count _ids - 1) step 8 do { _groupRows pushBack [_gs, _unwatched, _ids select [_from, 8]] };
                        if !(_gs in _sides) then { _sides pushBack _gs };
                    } forEach _groupSides;
                };
                _groupRows
            }, {
                _x params ["_gs", "_unwatched", "_ids"];
                {
                    if (_unwatched || {(_observerSideByProfile getOrDefault [_x, _gs]) != _gs}) then {
                        private _p = _byId get _x;
                        if (!isNil "_p" && {([_p, "type", ""] call ALiVE_fnc_HashGet) == "entity"}) then {
                            private _pos = [_p, "position", [0,0,0]] call ALiVE_fnc_HashGet;
                            if !(surfaceIsWater _pos) then {
                                // its men, and armour by weight: a tank counts as Armour Weight men, an armoured car as
                                // three quarters of it, its crew of about 3 included
                                private _men = count ([_p, "unitClasses", []] call ALiVE_fnc_HashGet);
                                {
                                    private _groupProfile = _byId get _x;
                                    if (!isNil "_groupProfile") then {
                                        private _vc = [_groupProfile, "vehicleClass", ""] call ALiVE_fnc_HashGet;
                                        if (_vc isKindOf "Tank") then { _men = _men + ((_armour - 3) max 0) } else { if (_vc isKindOf "Wheeled_APC_F") then { _men = _men + ((0.75 * _armour - 3) max 0) } };
                                    };
                                } forEach ((([_p, "vehicleAssignments", [[], []]] call ALIVE_fnc_hashGet) param [1, []]) select { _x isEqualType "" });
                                _groups pushBack [_pos select 0, _pos select 1, _gs, _men max 1];
                            };
                        };
                    };
                } forEach _ids;
            }],
            ["grid", 15, {
                // Kept between passes (AS 11 Dec: a whole pass took 8 to 12 s on Altis, where an objective changes hands most
                // minutes): per side the objectives' force, how many objectives reach each cell (the front runs only through
                // those), the sea; each cell's side and, per side, its force less the strongest enemy force (positive on its
                // side of the front, so the shading meets the line exactly); each square's shading. A pass works out again only
                // the cells that changed: the reach of each objective that changed hands, and the cells the counted clusters
                // reach now or reached last pass. Cells no force reaches take the side of the nearest held objective
                private _allSides = +_sides;
                { if !(_x in _allSides) then { _allSides pushBack _x } } forEach (_groupSides + _commanderSides);
                _allSides sort true;
                _sides = _allSides;
                private _gridSignature = [_maxFrontDepthM, _cellSizeM, _allSides, _minPocket, 3]; // v3 stores per-side pulls in the fallback map
                _gridState = missionNamespace getVariable ["ALiVE_frontTerritoryState", []];
                _rebuildGrid = (_gridState param [0, []]) isNotEqualTo _gridSignature;
                if (_rebuildGrid) then {
                    _bForce = createHashMap; { _bForce set [_x, [0] call _fnc_filled] } forEach _sides;
                    _margins = createHashMap; { _margins set [_x, [0] call _fnc_filled] } forEach _sides;
                    _sea = [false] call _fnc_filled; _wet = [false] call _fnc_filled;
                    // the sea halfway along the edges between cell centres too, so the shading follows the coast more closely
                    _hSea = [false] call _fnc_filled; _vSea = [false] call _fnc_filled;
                    _gridState = [_gridSignature, [], _bForce, [0] call _fnc_filled, _sea, _wet, [""] call _fnc_filled, _margins, [""] call _fnc_filled, createHashMap, createHashMap, [], createHashMap, [], _hSea, _vSea];
                    missionNamespace setVariable ["ALiVE_frontTerritoryState", _gridState];
                    _cellCount
                } else { 0 }
            }, {
                private _k = _itemNo; private _i = _k mod _gridWidth; private _j = floor (_k / _gridWidth);
                if (surfaceIsWater [(_i + 0.5) * _cellSizeM, (_j + 0.5) * _cellSizeM]) then { _sea set [_k, true] };
                if (_i < _gridWidth - 1) then { _hSea set [_k, surfaceIsWater [(_i + 1) * _cellSizeM, (_j + 0.5) * _cellSizeM]] };
                if (_j < _gridWidth - 1) then { _vSea set [_k, surfaceIsWater [(_i + 0.5) * _cellSizeM, (_j + 1) * _cellSizeM]] };
                if (_i < _gridWidth - 1 && {_j < _gridWidth - 1}) then { _wet set [_k, surfaceIsWater [(_i + 1) * _cellSizeM, (_j + 1) * _cellSizeM]] };
            }],
            ["clusters", 1, {
                _previousInfluencePoints = _gridState select 1; _bForce = _gridState select 2; _reachCount = _gridState select 3; _sea = _gridState select 4; _wet = _gridState select 5;
                _owner = _gridState select 6; _margins = _gridState select 7; _squareOwners = _gridState select 8; _edgePieces = _gridState select 9; _frontSquares = _gridState select 10;
                _previousClusterCells = _gridState select 11; _fallbackCells = _gridState select 12; _hSea = _gridState select 14; _vSea = _gridState select 15;

                // groups within Cluster Radius of each other count as one force (Jman 11 Dec: a lone squad never bulges the line); a
                // cluster smaller than Smallest Force to Bend the Front gives none. Its force grows with its men (Group Force a
                // squad of 10), never more than 0.45, under the weakest held objective's, so it can't beat one on its own
                _clusters = [];
                _groups
            }, {
                private _g = _x;
                private _hit = _clusters select { ((_x select 0) == (_g select 2)) && {(((_x select 1) inAreaArray [[_g select 0, _g select 1, 0], _clusterR + 5, _clusterR + 5, 0, false]) findIf { (_x distance2D [_g select 0, _g select 1]) < _clusterR }) >= 0} };
                private _into = [_g select 2, [[_g select 0, _g select 1]], _g select 3];
                { _clusters deleteAt (_clusters find _x); (_into select 1) append (_x select 1); _into set [2, (_into select 2) + (_x select 2)] } forEach _hit;
                _clusters pushBack _into;
            }],
            ["clusterForces", 1, {
                _counted = [];
                _clusters
            }, {
                _x params ["_sd", "_ps", "_men"];
                if (_men >= _minMen) then {
                    private _c = [0, 0]; { _c = [(_c select 0) + (_x select 0), (_c select 1) + (_x select 1)] } forEach _ps;
                    _c = [(_c select 0) / count _ps, (_c select 1) / count _ps];
                    private _spread = 0; { _spread = _spread max (_x distance2D _c) } forEach _ps;
                    _counted pushBack [_sd, _c select 0, _c select 1, _men, _spread];
                };
            }],
            ["changes", 2, {
                _bends = count _counted;
                // nothing to work out when no objective changed hands and no counted cluster moved a cell or changed size
                _clusterSignature = _counted apply { [_x select 0, round ((_x select 1) / _cellSizeM), round ((_x select 2) / _cellSizeM), _x select 3, round ((_x select 4) / _cellSizeM)] };
                _clusterSignature sort true;
                if (!_rebuildGrid && {(_territoryCache param [0, []]) isEqualTo _territorySignature} && {(_territoryCache param [3, []]) isEqualTo _clusterSignature}) exitWith {
                    _result = _territoryCache select 1;
                    _territoryCache set [2, serverTime];
                    [_territoryCache select 4, _territoryCache select 5, _attackArrows, _territoryCache select 6, _territoryCache select 7] call _publishFrontSnapshot;
                    if (_debugEnabled) then { ["OPCOM front territory: no objective changed hands and no force big enough to bend the front moved, nothing to work out (%1 groups, %2 clusters, %3 ms)", count _groups, count _clusters, round ((diag_tickTime - _t0) * 1000)] call ALiVE_fnc_dump; };
                    _skipTo = "rows"; []
                };

                // the cells to work out again
                _dirtyMask = [false] call _fnc_filled; _dirtyCells = [];
                _markCellDirty = { if !(_dirtyMask select _this) then { _dirtyMask set [_this, true]; _dirtyCells pushBack _this } };
                // a force spread over the cells round [_x0, _y0] out to _reach, added to (or taken off) array _f; _nearAdd 1 or
                // -1 for an objective, 0 for a cluster; each cell reached noted in _list. Written down as rows of cells here and
                // worked out in the next step
                _splatRows = [];
                _fnc_splat = {
                    params ["_x0", "_y0", "_w", "_R", "_reach", "_f", "_nearAdd", "_list", ["_newHolderForce", []]];
                    private _ci = floor (_x0 / _cellSizeM); private _cj = floor (_y0 / _cellSizeM); private _cr = ceil (_reach / _cellSizeM);
                    private _R2 = _R * _R; private _reach2 = _reach * _reach;
                    private _iFrom = (_ci - _cr) max 0; private _iTo = (_ci + _cr) min (_gridWidth - 1);
                    for "_j" from ((_cj - _cr) max 0) to ((_cj + _cr) min (_gridWidth - 1)) do {
                        _splatRows pushBack [_x0, _y0, _w, _R2, _reach2, _f, _nearAdd, _list, _newHolderForce, _j, _iFrom, _iTo];
                    };
                };
                // an objective's force: [strength, metres to half of it, metres it reaches]. One nobody holds has the smallest there is,
                // and only as far out as its roadblocks can stand. The front is drawn only through cells some objective reaches, so its
                // cells are counted as reached a little further out, or its ground had no line round it far from every held one
                _fnc_push = {
                    params ["", "", "", "_sizeM", ["_onlyStanding", false]];
                    if (_onlyStanding) then { [0.5, _sizeM max 150, (_sizeM + 250) max (1.5 * _cellSizeM)] } else { [((_sizeM / 200) max 0.5) min 2, (_sizeM max 150) * 2, _maxFrontDepthM] };
                };
                // objectives that changed hands: the old holder's force taken off, the new one's added
                _objCells = [];
                _removedPoints = _previousInfluencePoints - _influencePoints; _addedPoints = _influencePoints - _previousInfluencePoints;
                // A single ownership transfer with the same footprint affects both
                // forces in exactly the same cells. The reach count remains unchanged.
                private _singleTransfer = count _removedPoints == 1 && {count _addedPoints == 1} && {
                    private _removed = _removedPoints select 0;
                    private _added = _addedPoints select 0;
                    (_removed select 0) isEqualTo (_added select 0) && {(_removed select 1) isEqualTo (_added select 1)} && {(_removed select 3) isEqualTo (_added select 3)} && {count _removed == count _added}
                };
                _groupForces = createHashMap;
                _clusterCells = [];
                // a cell many objectives reach is noted once, or a first update made a list of some 400,000
                _objMask = [false] call _fnc_filled; _clusterMask = [false] call _fnc_filled;
                private _changeRows = if (_singleTransfer) then { [["transfer"]] } else { (_removedPoints apply { ["point", _x, -1] }) + (_addedPoints apply { ["point", _x, 1] }) };
                // the clusters' force too, this pass's and last pass's cells
                _changeRows + (_counted apply { ["cluster", _x] })
            }, {
                _x params ["_kind", ["_change", []], ["_sign", 1]];
                switch (_kind) do {
                    case "transfer": {
                        (_removedPoints select 0) params ["_centerX", "_centerY", "_previousSide"];
                        ((_removedPoints select 0) call _fnc_push) params ["_strength", "_halfM", "_reachM"];
                        private _newSide = (_addedPoints select 0) select 2;
                        [_centerX, _centerY, -_strength, _halfM, _reachM, _bForce get _previousSide, 0, _objCells, _bForce get _newSide] call _fnc_splat;
                    };
                    case "point": {
                        (_change call _fnc_push) params ["_strength", "_halfM", "_reachM"];
                        private _force = _bForce get (_change select 2);
                        if (count _change > 4) then {
                            [_change select 0, _change select 1, _sign * _strength, _halfM, _reachM, _force, 0, _objCells] call _fnc_splat;
                            [_change select 0, _change select 1, 0, _halfM, _reachM + 1.5 * _cellSizeM, _force, _sign, _objCells] call _fnc_splat;
                        } else {
                            [_change select 0, _change select 1, _sign * _strength, _halfM, _reachM, _force, _sign, _objCells] call _fnc_splat;
                        };
                    };
                    case "cluster": {
                        _change params ["_clusterSide", "_cx", "_cy", "_men", "_spread"];
                        if !(_clusterSide in _groupForces) then { _groupForces set [_clusterSide, [0] call _fnc_filled] };
                        [_cx, _cy, (_groupForce * _men / 10) min 0.45, 250 + _spread, (_groupReach + _spread) max (1.5 * _cellSizeM), _groupForces get _clusterSide, 0, _clusterCells] call _fnc_splat;
                    };
                };
            }],
            ["forces", 3, {
                _splatRows
            }, {
                _x params ["_x0", "_y0", "_w", "_R2", "_reach2", "_f", "_nearAdd", "_list", "_newHolderForce", "_j", "_iFrom", "_iTo"];
                private _transfer = _newHolderForce isNotEqualTo [];
                private _noted = [_clusterMask, _objMask] select (_list isEqualRef _objCells);
                private _dy = (_j + 0.5) * _cellSizeM - _y0;
                private _base = _j * _gridWidth;
                for "_i" from _iFrom to _iTo do {
                    private _dx = (_i + 0.5) * _cellSizeM - _x0;
                    private _d2 = _dx * _dx + _dy * _dy;
                    if (_d2 <= _reach2) then {
                        private _k = _base + _i;
                        private _forceDelta = _w / (1 + _d2 / _R2);
                        _f set [_k, (_f select _k) + _forceDelta];
                        if (_transfer) then { _newHolderForce set [_k, (_newHolderForce select _k) - _forceDelta] };
                        if (_nearAdd != 0) then { _reachCount set [_k, (_reachCount select _k) + _nearAdd] };
                        if !(_noted select _k) then { _noted set [_k, true]; _list pushBack _k };
                    };
                };
            }],
            ["marks", 50, {
                // in this order: the cells of objectives that changed hands; those each of them had its ground or the shading bent
                // round, which can reach further than its force (an objective larger than Front Depth kept its old side's colour
                // out there after it was lost); the cells taking the nearest held objective's side, which may have a new
                // nearest; the clusters' cells, this pass's and last pass's
                private _cells = +_objCells;
                { _cells append (((_gridState param [16, createHashMap]) getOrDefault [_x, []]) apply { _x select 0 }) } forEach _removedPoints;
                if (_removedPoints isNotEqualTo [] || {_addedPoints isNotEqualTo []}) then { _cells append (keys _fallbackCells) };
                _cells append _clusterCells; _cells append _previousClusterCells;
                _cells
            }, {
                _x call _markCellDirty;
            }],
            ["allCells", 60, {
                _allCells = [];
                if (_rebuildGrid) then { _cellCount } else { 0 }
            }, {
                _allCells pushBack _itemNo;
                _itemNo call _markCellDirty;
            }],
            ["cells", 2, {
                // each cell worked out again decided by the strongest force
                _ownerBefore = +_owner;
                // All fallback cells use the same held objectives.
                // Insert sides in held-point order to retain the original tie break.
                _heldBySide = createHashMap;
                _changedHeldBySide = createHashMap;
                {
                    private _sideObjectives = _heldBySide getOrDefault [_x select 2, [], true];
                    _sideObjectives pushBack _x;
                } forEach (_heldPoints select { count _x < 5 });      // those nobody holds give no ground beyond their reach

                // A contested claimant still supplies force but no longer counts as held.
                // Compare the held lists separately when that distinction changed.
                private _previousSignature = _territoryCache param [0, []];
                private _changedHeld = _removedPoints + _addedPoints;
                if ((_previousSignature param [2, []]) isNotEqualTo _contestedPoints) then {
                    private _previousHeld = _previousSignature param [1, []];
                    _changedHeld = (_previousHeld - _heldPoints) + (_heldPoints - _previousHeld);
                };
                {
                    (_changedHeldBySide getOrDefault [_x select 2, [], true]) pushBack _x;
                } forEach (_changedHeld select { count _x < 5 });
                _dirtyCells
            }, {
                private _cell = _x;
                if !(_sea select _cell) then {
                    private _forces = _sides apply { ((_bForce get _x) select _cell) + (if (_x in _groupForces) then { (_groupForces get _x) select _cell } else { 0 }) };
                    private _topForce = selectMax _forces;
                    // a dead heat: only objectives two sides both claim reach here, each side pulling the same, so the cell
                    // is settled as one no force reaches (Jman 12 Dec: the first side by name took them all, a square-cornered
                    // corridor of its colour running out to a contested objective)
                    if (_topForce <= 1e-6 || {({ _x > _topForce - 1e-6 } count _forces) > 1}) then {
                        // no force here: each side's pull from its 3 nearest held objectives, weighted by distance, and the
                        // side pulling hardest has it; the value is how much harder, so the edge between two such areas bends
                        // with the objectives round it (AS 11 Dec: straight lines, nearest objective only, looked ruled)
                        private _cellX = (_cell mod _gridWidth + 0.5) * _cellSizeM; private _cellY = (floor (_cell / _gridWidth) + 0.5) * _cellSizeM;
                        // A side's pull only depends on its three nearest held positions. Check both
                        // arrivals and departures against the old third distance, including ties.
                        // Keep evaluating sides in the original order, even when their pulls are reused.
                        private _previousPulls = _fallbackCells getOrDefault [_cell, createHashMap];
                        private _nextPulls = createHashMap;
                        private _pulls = createHashMap;
                        {
                            private _cachedPull = _previousPulls getOrDefault [_x, []];
                            if (_cachedPull isEqualTo [] || {
                                private _thirdDistanceSq = _cachedPull select 1;
                                _thirdDistanceSq < 0 || {((_changedHeldBySide getOrDefault [_x, []]) findIf {
                                    ((_x select 0) - _cellX) ^ 2 + ((_x select 1) - _cellY) ^ 2 <= _thirdDistanceSq
                                }) >= 0}
                            }) then {
                                private _squaredDistances = _y apply { ((_x select 0) - _cellX) ^ 2 + ((_x select 1) - _cellY) ^ 2 };
                                _squaredDistances sort true;
                                private _sidePull = 0;
                                { _sidePull = _sidePull + 1 / (_x + _cellSizeM * _cellSizeM) } forEach (_squaredDistances select [0, 3]);
                                _cachedPull = [_sidePull, _squaredDistances param [2, -1]];
                            };
                            _nextPulls set [_x, _cachedPull];
                            _pulls set [_x, _cachedPull select 0];
                        } forEach _heldBySide;
                        private _strongestPull = -1; private _winningSide = "";
                        { if (_y > _strongestPull) then { _strongestPull = _y; _winningSide = _x } } forEach _pulls;
                        _owner set [_cell, _winningSide];
                        {
                            private _side = _x;
                            private _ownPull = _pulls getOrDefault [_side, 0];
                            private _rivalPull = 0; { if (_x != _side) then { _rivalPull = _rivalPull max _y } } forEach _pulls;
                            private _margin = if (_ownPull <= 0) then { -0.5 } else { if (_rivalPull <= 0) then { 0.5 } else { (0.01 * ln (_ownPull / _rivalPull)) max -0.5 min 0.5 } };
                            if (abs _margin < 1e-5) then { _margin = [-1e-5, 1e-5] select (_side == _winningSide) };
                            (_margins get _side) set [_cell, _margin];
                        } forEach _sides;
                        _fallbackCells set [_cell, _nextPulls];
                    } else {
                        private _winningSideIndex = _forces find _topForce;
                        _owner set [_cell, _sides select _winningSideIndex];
                        // the strongest and the next: each side's force less the strongest other
                        private _otherForces = +_forces; _otherForces deleteAt _winningSideIndex;
                        private _nextForce = if (_otherForces isEqualTo []) then { 0 } else { selectMax _otherForces };
                        { (_margins get _x) set [_cell, (_forces select _forEachIndex) - ([_topForce, _nextForce] select (_forEachIndex == _winningSideIndex))] } forEach _sides;
                        _fallbackCells deleteAt _cell;
                    };
                };
            }],
            ["frontCells", 25, {
                // after the first pass, the pockets and the shading are looked at again only where a cell changed side or sits
                // next to another side's (where the front runs): elsewhere a cell keeps its side and only its value moved
                // (AS 11 Dec: an objective changing hands redid 3,000 cells)
                _recomputedMask = +_dirtyMask; _pinCandidates = _dirtyCells;
                _keep = [];
                if (_rebuildGrid) then { [] } else { _dirtyCells }
            }, {
                private _k = _x; private _o = _owner select _k;
                private _i = _k mod _gridWidth; private _j = floor (_k / _gridWidth);
                if (_o != (_ownerBefore select _k)
                    || {_i > 0 && {(_owner select (_k - 1)) != _o}} || {_i < _gridWidth - 1 && {(_owner select (_k + 1)) != _o}}
                    || {_j > 0 && {(_owner select (_k - _gridWidth)) != _o}} || {_j < _gridWidth - 1 && {(_owner select (_k + _gridWidth)) != _o}}) then { _keep pushBack _k } else { _dirtyMask set [_k, false] };
            }],
            ["pinsTouched", 50, {
                if (!_rebuildGrid) then { _dirtyCells = _keep };
                _t1 = diag_tickTime;
                _pocketChangedOwner = false;
                _fnc_setTo = {
                    _pocketChangedOwner = true;
                    params ["_k", "_to"];
                    _owner set [_k, _to];
                    { (_margins get _x) set [_k, [-0.001, 0.001] select (_x == _to)] } forEach _sides;
                    _k call _markCellDirty;
                };
                // the ground under each held objective, out to its size (the cell it is in at least), is always its holder's
                // (AS 11 Dec: held objectives showed inside the enemy's shading where a bigger enemy objective nearby outweighed
                // them); pockets and strips leave it alone
                _offGround = { (_owner select ((floor ((_x select 1) / _cellSizeM)) * _gridWidth + floor ((_x select 0) / _cellSizeM))) != (_x select 2) } count _heldPoints;
                // out to the objective's size (a cell at least) its holder's; out to twice that the values are bent so its
                // side's edge falls on the circle (AS 11 Dec: pinned squares made boxes with straight sides). Each objective's
                // cells [cell, how far inside the circle in cells, inside] are worked out once and kept; they are applied again
                // only for an objective new this pass or with a cell worked out again
                _pinCellsByPoint = _gridState param [16, createHashMap];
                if (_rebuildGrid || {count _gridState < 17}) then { _pinCellsByPoint = createHashMap; _gridState set [16, _pinCellsByPoint] };
                _updateCellMargin = {
                    params ["_cell", "_affectedSide", "_newMargin"];
                    private _sideMargins = _margins get _affectedSide;
                    if (abs ((_sideMargins select _cell) - _newMargin) > 1e-4) then { _sideMargins set [_cell, _newMargin]; _cell call _markCellDirty };
                };
                // Cache pin coverage by position and size. Store the winning objective's index
                // so a change of side is visible without rebuilding the two lookup tables.
                _objectiveLayout = _heldPoints apply { [_x select 0, _x select 1, _x select 3] };
                _pinCoverageCache = _gridState param [17, []];
                _pinIndexByCell = createHashMap;
                _pendingPins = [];
                _affectedPinIndices = createHashMap;
                _pinsCached = count _pinCoverageCache >= 4 && {(_pinCoverageCache select 0) isEqualTo _objectiveLayout};
                if (_pinsCached) then {
                    _pinIndexByCell = _pinCoverageCache select 1;
                    _cachedPinLists = _pinCoverageCache select 2;
                    _pinIndicesByCell = _pinCoverageCache select 3;
                    // Outside a pin, cells covered by any other pin are always skipped.
                    // Keep the complete lists for layout changes, plus a lazy filtered view.
                    _effectivePinLists = _pinCoverageCache param [4, []];
                    _pinCoverageCache set [4, _effectivePinLists];
                    _pinCandidates
                } else { [] }
            }, {
                { _affectedPinIndices set [_x, true] } forEach (_pinIndicesByCell getOrDefault [_x, []]);
            }],
            ["pinsKept", 2, {
                if (_pinsCached) then { _heldPoints } else { [] }
            }, {
                private _objectiveIndex = _itemsBefore + _forEachIndex;
                if (_objectiveIndex in _affectedPinIndices || {_x in _addedPoints}) then {
                    private _cachedPinCells = _cachedPinLists select _objectiveIndex;
                    if !(_x in _pinCellsByPoint) then { _pinCellsByPoint set [_x, _cachedPinCells] };
                    private _effectiveCells = _effectivePinLists param [_objectiveIndex, []];
                    if (_effectiveCells isEqualTo []) then {
                        _effectiveCells = _cachedPinCells select { (_x select 2) || {!((_x select 0) in _pinIndexByCell)} };
                        _effectivePinLists set [_objectiveIndex, _effectiveCells];
                    };
                    _pendingPins pushBack [_x select 2, _effectiveCells];
                };
            }],
            ["pinsMissing", 4, {
                _newPins = createHashMap; _pinRows = [];
                if (_pinsCached) then { [] } else { _heldPoints }
            }, {
                if (_x in _pinCellsByPoint || {_x in _newPins}) then { continue };
                _x params ["_objectiveX", "_objectiveY", "", "_objectiveSizeM"];
                private _pinCells = []; _newPins set [_x, _pinCells];
                private _pinRadiusM = _objectiveSizeM max _cellSizeM;
                private _centerColumn = floor (_objectiveX / _cellSizeM); private _centerRow = floor (_objectiveY / _cellSizeM); private _searchRadiusCells = ceil (2 * _pinRadiusM / _cellSizeM);
                for "_row" from ((_centerRow - _searchRadiusCells) max 0) to ((_centerRow + _searchRadiusCells) min (_gridWidth - 1)) do {
                    _pinRows pushBack [_pinCells, _objectiveX, _objectiveY, _pinRadiusM, _centerColumn, _centerRow, _searchRadiusCells, _row];
                };
            }],
            ["pinRows", 2, {
                _pinRows
            }, {
                _x params ["_pinCells", "_objectiveX", "_objectiveY", "_pinRadiusM", "_centerColumn", "_centerRow", "_searchRadiusCells", "_row"];
                for "_column" from ((_centerColumn - _searchRadiusCells) max 0) to ((_centerColumn + _searchRadiusCells) min (_gridWidth - 1)) do {
                    private _cell = _row * _gridWidth + _column;
                    if (_sea select _cell) then { continue };
                    private _distanceM = sqrt (((_column + 0.5) * _cellSizeM - _objectiveX) ^ 2 + ((_row + 0.5) * _cellSizeM - _objectiveY) ^ 2);
                    if (_distanceM < 2 * _pinRadiusM) then { _pinCells pushBack [_cell, (_pinRadiusM - _distanceM) / _cellSizeM, _distanceM <= _pinRadiusM || {_column == _centerColumn && {_row == _centerRow}}] };
                };
            }],
            ["pinsNew", 1, {
                { _pinCellsByPoint set [_x, _y] } forEach _newPins;
                _cellsByObjectiveIndex = []; _objectiveIndicesByCell = createHashMap; _coverRows = [];
                if (_pinsCached) then { [] } else { _heldPoints }
            }, {
                private _pinCells = _pinCellsByPoint get _x;
                if (_x in _newPins || {_x in _addedPoints} || {(_pinCells findIf { _recomputedMask select (_x select 0) }) >= 0}) then { _pendingPins pushBack [_x select 2, _pinCells] };
                private _objectiveIndex = count _cellsByObjectiveIndex;
                _cellsByObjectiveIndex pushBack _pinCells;
                for "_from" from 0 to (count _pinCells - 1) step 40 do { _coverRows pushBack [_objectiveIndex, _pinCells select [_from, 40]] };
            }],
            ["pinCover", 1, {
                _coverRows
            }, {
                _x params ["_objectiveIndex", "_pinCells"];
                {
                    private _coveredCellIndex = _x select 0;
                    (_objectiveIndicesByCell getOrDefault [_coveredCellIndex, [], true]) pushBack _objectiveIndex;
                    if ((_x select 2) && {!(_coveredCellIndex in _pinIndexByCell)}) then { _pinIndexByCell set [_coveredCellIndex, _objectiveIndex] };
                } forEach _pinCells;
            }],
            ["pins", 1, {
                if (!_pinsCached) then { _gridState set [17, [_objectiveLayout, _pinIndexByCell, _cellsByObjectiveIndex, _objectiveIndicesByCell]] };
                private _rows = [];
                { _x params ["_pinSide", "_pinCells"]; for "_from" from 0 to (count _pinCells - 1) step 20 do { _rows pushBack [_pinSide, _pinCells select [_from, 20]] } } forEach _pendingPins;
                _rows
            }, {
                _x params ["_pinSide", "_cellsToPin"];
                {
                    _x params ["_cell", "_pinMarginCells", "_insidePin"];
                    if (_insidePin) then {
                        if (((_heldPoints select (_pinIndexByCell get _cell)) select 2) == _pinSide) then {
                            if ((_owner select _cell) != _pinSide) then { _owner set [_cell, _pinSide]; _cell call _markCellDirty };
                            // Keep the existing pin order and tolerance. Update each affected
                            // margin directly instead of dispatching a script for every side.
                            {
                                private _sideMargins = _margins get _x;
                                private _newMargin = [(-_pinMarginCells) min -0.001, _pinMarginCells max 0.001] select (_x == _pinSide);
                                if (abs ((_sideMargins select _cell) - _newMargin) > 1e-4) then {
                                    _sideMargins set [_cell, _newMargin];
                                    _cell call _markCellDirty;
                                };
                            } forEach _sides;
                        };
                    } else {
                        // outside the circle: its side a little short of it, the owner here a little past it
                        private _owningSide = _owner select _cell;
                        if (_owningSide != _pinSide && {_owningSide != ""} && {!(_cell in _pinIndexByCell)}) then {
                            if (((_margins get _pinSide) select _cell) < _pinMarginCells) then { [_cell, _pinSide, _pinMarginCells] call _updateCellMargin };
                            if (((_margins get _owningSide) select _cell) > -_pinMarginCells) then { [_cell, _owningSide, (-_pinMarginCells) max 0.001] call _updateCellMargin };
                        };
                    };
                } forEach _cellsToPin;
            }],
            ["nearby", 30, {
                // patches of one side smaller than Smallest Pocket go to the side around them (a lone group doesn't leave a
                // speck of colour), looked for only round the cells worked out again
                _near4 = [[1, 0], [-1, 0], [0, 1], [0, -1]];
                // A pass that made no assignments is still a fixed point for the same
                // ordered seeds, owners and pin layout. Compare all owners because a
                // connected pocket may extend well beyond its seed's neighbours.
                private _stablePocket = _gridState param [19, []];
                _reusePocket = !_rebuildGrid && {count _stablePocket == 3} && {(_stablePocket select 2) isEqualRef _pinIndexByCell} &&
                    {(_stablePocket select 0) isEqualTo _dirtyCells} && {(_stablePocket select 1) isEqualTo _owner};
                _a1 = createHashMap;
                if (!_rebuildGrid && {!_reusePocket}) then { _dirtyCells } else { [] }
            }, {
                private _k = _x; private _i = _k mod _gridWidth; private _j = floor (_k / _gridWidth);
                _a1 set [_k, true];
                if (_i > 0) then { _a1 set [_k - 1, true] }; if (_i < _gridWidth - 1) then { _a1 set [_k + 1, true] };
                if (_j > 0) then { _a1 set [_k - _gridWidth, true] }; if (_j < _gridWidth - 1) then { _a1 set [_k + _gridWidth, true] };
            }],
            ["patches", 10, {
                _nearbyCells = if (_rebuildGrid) then { _allCells } else { keys _a1 };
                // the first pass: every patch on the map found once, each cell visited once
                if (_minPocket > 1 && {_rebuildGrid}) then {
                    _seen = [false] call _fnc_filled;
                    _comp = []; _patchAt = 0; _seedCell = 0;
                    -1
                } else { 0 }
            }, {
                if (_stageDone) exitWith {};
                if (_patchAt < count _comp) then {
                    private _k = _comp select _patchAt; _patchAt = _patchAt + 1;
                    private _i = _k mod _gridWidth; private _j = floor (_k / _gridWidth);
                    {
                        private _ii = _i + (_x select 0); private _jj = _j + (_x select 1);
                        if (_ii >= 0 && {_ii < _gridWidth} && {_jj >= 0} && {_jj < _gridWidth}) then {
                            private _kk = _jj * _gridWidth + _ii;
                            private _o = _owner select _kk;
                            if (_o == _patchSide) then { if !(_seen select _kk) then { _seen set [_kk, true]; _comp pushBack _kk } } else {
                                if (_o != "") then { _around set [_o, (_around getOrDefault [_o, 0]) + 1] };
                            };
                        };
                    } forEach _near4;
                } else {
                    if (_comp isNotEqualTo [] && {count _comp < _minPocket} && {(_comp findIf { _x in _pinIndexByCell }) < 0}) then {
                        private _to = ""; private _most = 0;
                        { if (_y > _most) then { _most = _y; _to = _x } } forEach _around;
                        if (_to != "") then { { [_x, _to] call _fnc_setTo } forEach _comp };
                    };
                    _comp = []; _patchAt = 0;
                    if (_seedCell >= _cellCount) exitWith { _stageDone = true };
                    private _k0 = _seedCell; _seedCell = _seedCell + 1;
                    _patchSide = _owner select _k0;
                    if (_patchSide != "" && {!(_seen select _k0)}) then { _comp = [_k0]; _seen set [_k0, true]; _around = createHashMap };
                };
            }],
            ["pockets", 5, {
                if (_minPocket > 1 && {!_rebuildGrid}) then { _seen = createHashMap; _nearbyCells } else { [] }
            }, {
                private _seedAt = _x;
                private _pocketSide = _owner select _seedAt;
                if (_pocketSide == "" || {_seedAt in _seen}) then { continue };
                // a cell with enough neighbours of its own side is in a patch too big to be a pocket
                private _seedColumn = _seedAt mod _gridWidth; private _seedRow = floor (_seedAt / _gridWidth);
                private _friendlyNeighborCount = 0;
                if (_seedColumn > 0 && {(_owner select (_seedAt - 1)) == _pocketSide}) then { _friendlyNeighborCount = _friendlyNeighborCount + 1 };
                if (_seedColumn < _gridWidth - 1 && {(_owner select (_seedAt + 1)) == _pocketSide}) then { _friendlyNeighborCount = _friendlyNeighborCount + 1 };
                if (_seedRow > 0 && {(_owner select (_seedAt - _gridWidth)) == _pocketSide}) then { _friendlyNeighborCount = _friendlyNeighborCount + 1 };
                if (_seedRow < _gridWidth - 1 && {(_owner select (_seedAt + _gridWidth)) == _pocketSide}) then { _friendlyNeighborCount = _friendlyNeighborCount + 1 };
                if (_friendlyNeighborCount + 1 >= _minPocket) then { continue };
                private _pocketCells = [_seedAt]; _seen set [_seedAt, true];
                private _aroundIt = createHashMap;
                private _qAt = 0; private _big = false;
                while { _qAt < count _pocketCells && {!_big} } do {
                    private _k = _pocketCells select _qAt; _qAt = _qAt + 1;
                    private _i = _k mod _gridWidth; private _j = floor (_k / _gridWidth);
                    {
                        private _ii = _i + (_x select 0); private _jj = _j + (_x select 1);
                        if (_ii >= 0 && {_ii < _gridWidth} && {_jj >= 0} && {_jj < _gridWidth}) then {
                            private _kk = _jj * _gridWidth + _ii;
                            private _o = _owner select _kk;
                            if (_o == _pocketSide) then { if !(_kk in _seen) then { _seen set [_kk, true]; _pocketCells pushBack _kk } } else {
                                if (_o != "") then { _aroundIt set [_o, (_aroundIt getOrDefault [_o, 0]) + 1] };
                            };
                        };
                    } forEach _near4;
                    if (count _pocketCells >= _minPocket) then { _big = true };
                };
                if (!_big && {(_pocketCells findIf { _x in _pinIndexByCell }) < 0}) then {
                    private _to = ""; private _most = 0;
                    { if (_y > _most) then { _most = _y; _to = _x } } forEach _aroundIt;
                    if (_to != "") then { { [_x, _to] call _fnc_setTo } forEach _pocketCells };
                };
            }],
            ["strips", 20, {
                // strips of a side's ground a cell wide between two pieces of another side's (AS 11 Dec: a sliver of EAST's
                // ground cut a bulge off WEST's main ground) go to the side either side of them, two passes, each cell changed
                // at once so the next one sees it, so the bulge joins up and the line wraps round it
                _flips = 0;
                _nearbyCells
            }, {
                private _k = _x;
                private _o = _owner select _k;
                if (_o == "" || {_k in _pinIndexByCell}) then { continue };
                private _i = _k mod _gridWidth; private _j = floor (_k / _gridWidth);
                private _to = "";
                if (_i > 0 && {_i < _gridWidth - 1}) then {
                    private _l = _owner select (_k - 1); private _r = _owner select (_k + 1);
                    if (_l == _r && {_l != ""} && {_l != _o}) then { _to = _l };
                };
                if (_to == "" && {_j > 0} && {_j < _gridWidth - 1}) then {
                    private _d = _owner select (_k - _gridWidth); private _u = _owner select (_k + _gridWidth);
                    if (_d == _u && {_d != ""} && {_d != _o}) then { _to = _d };
                };
                if (_to != "") then { [_k, _to] call _fnc_setTo; _flips = _flips + 1 };
            }],
            ["stripsAgain", 20, {
                if (_flips == 0) then { [] } else { _nearbyCells }
            }, {
                private _k = _x;
                private _o = _owner select _k;
                if (_o == "" || {_k in _pinIndexByCell}) then { continue };
                private _i = _k mod _gridWidth; private _j = floor (_k / _gridWidth);
                private _to = "";
                if (_i > 0 && {_i < _gridWidth - 1}) then {
                    private _l = _owner select (_k - 1); private _r = _owner select (_k + 1);
                    if (_l == _r && {_l != ""} && {_l != _o}) then { _to = _l };
                };
                if (_to == "" && {_j > 0} && {_j < _gridWidth - 1}) then {
                    private _d = _owner select (_k - _gridWidth); private _u = _owner select (_k + _gridWidth);
                    if (_d == _u && {_d != ""} && {_d != _o}) then { _to = _d };
                };
                if (_to != "") then { [_k, _to] call _fnc_setTo; _flips = _flips + 1 };
            }],
            ["allSquares", 50, {
                if (!_rebuildGrid && {!_reusePocket} && {!_pocketChangedOwner}) then {
                    _gridState set [19, [_dirtyCells, _owner select [0], _pinIndexByCell]];
                };
                _t2 = diag_tickTime;

                // the shading, on the squares between cell centres (so it meets the line exactly), worked out again for the
                // squares round the cells that changed: a square wholly one side's is told by its corners' sides alone; one the
                // front crosses is cut along it into triangles, [side, [x,y, x,y, x,y, ...]] (Jman 11 Dec: square shading stepped
                // past the smooth line), and noted for the line. A sea corner counts as no one's, a square whose middle is sea
                // (a bay between four land cells) gets none
                // Rebuild full-square runs only for rows with at least one changed label.
                _edgeDataChanged = _rebuildGrid || {count _territoryCache < 8};
                // Geometry is local to this grid. Discard its samples on any grid rebuild.
                _squareTemplates = _gridState param [18, createHashMap];
                if (count _gridState < 19) then { _gridState set [18, _squareTemplates] };
                _dirtyRows = createHashMap;
                _dirtySquares = createHashMap;
                // the strip between the outermost cell centres and the map's edge (#1382), in pieces of 8 cells along each side of
                // the map (0 left, 1 right, 2 bottom, 3 top): the ones to work out again
                _outerChunks = createHashMap;
                _outerCount = ceil ((_gridWidth - 1) / 8);
                if (_rebuildGrid) then { for "_piece" from 0 to (4 * _outerCount - 1) do { _outerChunks set [_piece, true] } };
                if (_rebuildGrid) then { _cellCount } else { 0 }
            }, {
                if (_itemNo mod _gridWidth < _gridWidth - 1 && {_itemNo < _cellCount - _gridWidth}) then { _dirtySquares set [_itemNo, true] };
            }],
            ["changedSquares", 30, {
                if (_rebuildGrid) then { [] } else { _dirtyCells }
            }, {
                private _cellColumn = _x mod _gridWidth; private _cellRow = floor (_x / _gridWidth);
                // Adjacent squares in the original order, using the cell's flat index.
                if (_cellRow < _gridWidth - 1) then {
                    if (_cellColumn < _gridWidth - 1) then { _dirtySquares set [_x, true] };
                    if (_cellColumn > 0) then { _dirtySquares set [_x - 1, true] };
                };
                if (_cellRow > 0) then {
                    if (_cellColumn < _gridWidth - 1) then { _dirtySquares set [_x - _gridWidth, true] };
                    if (_cellColumn > 0) then { _dirtySquares set [_x - _gridWidth - 1, true] };
                };
                if (_cellColumn == 0 || {_cellRow == 0} || {_cellColumn == _gridWidth - 1} || {_cellRow == _gridWidth - 1}) then {
                    {
                        _x params ["_onSide", "_along"];
                        private _mapSide = _forEachIndex;
                        if (_onSide) then {
                            // a cell where two pieces meet belongs to both
                            { if (_x >= 0 && {_x < _outerCount}) then { _outerChunks set [_mapSide * _outerCount + _x, true] } } forEach [floor (_along / 8), floor ((_along - 1) / 8)];
                        };
                    } forEach [[_cellColumn == 0, _cellRow], [_cellColumn == _gridWidth - 1, _cellRow], [_cellRow == 0, _cellColumn], [_cellRow == _gridWidth - 1, _cellColumn]];
                };
            }],
            ["squares", 1, {
                keys _dirtySquares
            }, {
                private _square = _x;
                private _row = floor (_square / _gridWidth);
                // open sea (four sea corners, sea at every edge middle and in the middle): nothing to shade, and half of
                // Altis' squares are this (AS 11 Dec: the squares took most of the first pass)
                if ((_sea select _square) && {_sea select (_square + 1)} && {_sea select (_square + _gridWidth)} && {_sea select (_square + _gridWidth + 1)} && {_wet select _square}
                    && {_hSea select _square} && {_vSea select (_square + 1)} && {_hSea select (_square + _gridWidth)} && {_vSea select _square}) then {
                    if (!_rebuildGrid && {(_squareOwners select _square) != ""}) then { _dirtyRows set [_row,true] };
                    if (!_edgeDataChanged && {_square in _edgePieces}) then { _edgeDataChanged = true };
                    _frontSquares deleteAt _square; _squareOwners set [_square, ""]; _edgePieces deleteAt _square;
                    continue;
                };
                // inland and one side's at all four corners: wholly that side's, no more to work out
                private _cornerSide = _owner select _square;
                if (_cornerSide != "" && {_cornerSide == (_owner select (_square + 1))} && {_cornerSide == (_owner select (_square + _gridWidth))} && {_cornerSide == (_owner select (_square + _gridWidth + 1))}
                    && {!(_wet select _square)} && {!(_hSea select _square)} && {!(_vSea select (_square + 1))} && {!(_hSea select (_square + _gridWidth))} && {!(_vSea select _square)}) then {
                    if (!_rebuildGrid && {(_squareOwners select _square) != _cornerSide}) then { _dirtyRows set [_row,true] };
                    if (!_edgeDataChanged && {_square in _edgePieces}) then { _edgeDataChanged = true };
                    _frontSquares deleteAt _square; _squareOwners set [_square, _cornerSide]; _edgePieces deleteAt _square;
                    continue;
                };
                private _cornerIndices = [_square, _square + 1, _square + _gridWidth + 1, _square + _gridWidth];
                private _solidOwner = "";
                private _o0 = _owner select _square;
                // the sea's cells have no side, so four corners of one side are all land
                // the four edge middles: bottom, right, top, left
                private _ms = [_hSea select _square, _vSea select (_square + 1), _hSea select (_square + _gridWidth), _vSea select _square];
                private _same = _o0 != "" && {_o0 == (_owner select (_square + 1))} && {_o0 == (_owner select (_square + _gridWidth))} && {_o0 == (_owner select (_square + _gridWidth + 1))};
                private _coast = (_ms findIf { _x }) >= 0;
                if (_coast) then { _same = false };
                private _anySea = !_same && {(_cornerIndices findIf { _sea select _x }) >= 0};
                if (!_anySea && {!(_same || {_coast && {_o0 != ""} && {(_cornerIndices findIf { (_owner select _x) != _o0 }) < 0}})} && {(_cornerIndices findIf { (_reachCount select _x) <= 0 }) < 0}) then { _frontSquares set [_square, true] } else { _frontSquares deleteAt _square };
                private _tris = [];
                private _wt = _wet select _square;
                if (_same && {!_wt}) then { _solidOwner = _o0 } else {
                    // the square as 8 triangles round its middle (corner, edge middle, corner, ...), each cut to the part on
                    // the side's side of the front and on land, so no piece reaches past the shore (AS 11 Dec: one polygon
                    // per square bent inwards at the coast and stepped). A sea point counts as no one's; the crossing between
                    // land and sea is the coast, found by halving
                    private _column = _square mod _gridWidth;
                    private _corners = [[_column, _row], [_column + 1, _row], [_column + 1, _row + 1], [_column, _row + 1]] apply { [((_x select 0) + 0.5) * _cellSizeM, ((_x select 1) + 0.5) * _cellSizeM] };
                    private _rimPoints = []; private _rimWaterFlags = [];
                    for "_corner" from 0 to 3 do {
                        private _nextCorner = (_corner + 1) mod 4;
                        _rimPoints pushBack (_corners select _corner); _rimWaterFlags pushBack (_sea select (_cornerIndices select _corner));
                        _rimPoints pushBack [((_corners select _corner select 0) + (_corners select _nextCorner select 0)) / 2, ((_corners select _corner select 1) + (_corners select _nextCorner select 1)) / 2];
                        _rimWaterFlags pushBack (_ms select _corner);
                    };
                    private _squareCenter = [(_column + 1) * _cellSizeM, (_row + 1) * _cellSizeM];
                    {
                        private _shadedSide = _x; private _sideMargins = _margins get _shadedSide;
                        private _cornerMargins = _cornerIndices apply { if (_sea select _x) then { -0.001 } else { _sideMargins select _x } };
                        // no corner on this side's side: the middles are means of the corners, so none of the square is
                        if ((_cornerMargins findIf { _x > 0 }) < 0) then { continue };
                        private _rimMargins = [];
                        for "_corner" from 0 to 3 do {
                            _rimMargins pushBack (_cornerMargins select _corner);
                            _rimMargins pushBack ([((_cornerMargins select _corner) + (_cornerMargins select ((_corner + 1) mod 4))) / 2, -0.001] select (_ms select _corner));
                        };
                        private _centerMargin = [((_cornerMargins select 0) + (_cornerMargins select 1) + (_cornerMargins select 2) + (_cornerMargins select 3)) / 4, -0.001] select _wt;
                        private _pos = ({ _x > 0 } count _rimMargins) + ([0, 1] select (_centerMargin > 0));
                        // inland, with the front crossing once (no saddle), the square's part is one shape with no inward
                        // corner: one fan of 2 or 3 triangles instead of 8 (fewer to draw each frame)
                        private _inland = !_wt && {(_rimWaterFlags findIf { _x }) < 0};
                        private _cpos = _cornerMargins apply { _x > 0 };
                        private _saddle = (_cpos select 0) == (_cpos select 2) && {(_cpos select 1) == (_cpos select 3)} && {(_cpos select 0) != (_cpos select 1)};
                        if (_pos == 9) then { _solidOwner = _shadedSide } else {
                            if (_pos > 0 && {_inland} && {!_saddle}) then {
                                private _poly = [];
                                for "_q" from 0 to 3 do {
                                    private _va = _cornerMargins select _q; private _vb = _cornerMargins select ((_q + 1) mod 4);
                                    private _pa = _corners select _q; private _pb = _corners select ((_q + 1) mod 4);
                                    if (_va > 0) then { _poly pushBack _pa };
                                    if ((_va > 0) != (_vb > 0)) then {
                                        private _den = _va - _vb; if (abs _den < 1e-9) then { _den = 1e-9 };
                                        private _tt = (_va / _den) max 0 min 1;
                                        _poly pushBack [(_pa select 0) + ((_pb select 0) - (_pa select 0)) * _tt, (_pa select 1) + ((_pb select 1) - (_pa select 1)) * _tt];
                                    };
                                };
                                private _flat = [];
                                private _p0 = _poly select 0;
                                for "_r" from 1 to (count _poly - 2) do {
                                    { _flat append [round (_x select 0), round (_x select 1)] } forEach [_p0, _poly select _r, _poly select (_r + 1)];
                                };
                                if (_flat isNotEqualTo []) then { _tris pushBack [_shadedSide, _flat] };
                                _pos = 0;
                            };
                            if (_pos > 0) then {
                                // When every dry vertex is positive, clipping depends only on the
                                // square's fixed vertices and the terrain answers, never on force
                                // magnitudes or the side name. All wet vertices are strictly negative.
                                private _uniformCoverage = _pos == (({ !_x } count _rimWaterFlags) + ([1, 0] select _wt));
                                private _template = if (_uniformCoverage) then { _squareTemplates getOrDefault [_square, []] } else { [] };
                                private _priorSamples = _template param [0, []];
                                private _changedSample = _priorSamples findIf { (surfaceIsWater (_x select 0)) isNotEqualTo (_x select 1) };
                                if (_template isNotEqualTo [] && {_changedSample < 0}) then {
                                    _tris pushBack [_shadedSide, _template select 1];
                                    continue;
                                };
                                private _samples = [];
                                private _triangleCoords = [];
                                for "_point" from 0 to 7 do {
                                    private _nextPoint = (_point + 1) mod 8;
                                    // A triangle entirely on one side needs no clipping.
                                    private _margin = _rimMargins select _point;
                                    private _nextMargin = _rimMargins select _nextPoint;
                                    if (_centerMargin <= 0 && {_margin <= 0} && {_nextMargin <= 0}) then { continue };
                                    private _vertices = [_squareCenter, _rimPoints select _point, _rimPoints select _nextPoint];
                                    if (_centerMargin > 0 && {_margin > 0} && {_nextMargin > 0}) then {
                                        { _triangleCoords append [round (_x select 0), round (_x select 1)] } forEach _vertices;
                                        continue;
                                    };
                                    private _vertexMargins = [_centerMargin, _margin, _nextMargin];
                                    private _vertexWaterFlags = [_wt, _rimWaterFlags select _point, _rimWaterFlags select _nextPoint];
                                    private _poly = [];
                                    for "_e" from 0 to 2 do {
                                        private _e2 = (_e + 1) mod 3;
                                        private _va = _vertexMargins select _e; private _vb = _vertexMargins select _e2;
                                        private _pa = _vertices select _e; private _pb = _vertices select _e2;
                                        if (_va > 0) then { _poly pushBack _pa };
                                        if ((_va > 0) != (_vb > 0)) then {
                                            private _sa = _vertexWaterFlags select _e; private _sb = _vertexWaterFlags select _e2;
                                            private _tt = 0;
                                            if (_sa != _sb) then {
                                                private _lo = 0; private _hi = 1;
                                                for "_hv" from 1 to 5 do {
                                                    private _m = (_lo + _hi) / 2;
                                                    private _samplePosition = [(_pa select 0) + ((_pb select 0) - (_pa select 0)) * _m, (_pa select 1) + ((_pb select 1) - (_pa select 1)) * _m];
                                                    // On a mismatch, consume the already checked prefix exactly once.
                                                    // The original search chooses all remaining sample positions.
                                                    private _sampleIndex = count _samples;
                                                    private _w = if (_sampleIndex > _changedSample) then { surfaceIsWater _samplePosition } else {
                                                        ((_priorSamples select _sampleIndex) select 1) != (_sampleIndex == _changedSample)
                                                    };
                                                    if (_uniformCoverage) then { _samples pushBack [_samplePosition, _w] };
                                                    if (_w isEqualTo _sb) then { _hi = _m } else { _lo = _m };
                                                };
                                                _tt = (_lo + _hi) / 2;
                                            } else {
                                                private _den = _va - _vb; if (abs _den < 1e-9) then { _den = 1e-9 };
                                                _tt = (_va / _den) max 0 min 1;
                                            };
                                            _poly pushBack [(_pa select 0) + ((_pb select 0) - (_pa select 0)) * _tt, (_pa select 1) + ((_pb select 1) - (_pa select 1)) * _tt];
                                        };
                                    };
                                    // a triangle cut by a straight line leaves 3 or 4 corners, never bent inwards
                                    private _p0 = _poly select 0;
                                    for "_r" from 1 to (count _poly - 2) do {
                                        { _triangleCoords append [round (_x select 0), round (_x select 1)] } forEach [_p0, _poly select _r, _poly select (_r + 1)];
                                    };
                                };
                                if (_triangleCoords isNotEqualTo []) then {
                                    if (_uniformCoverage) then { _squareTemplates set [_square, [_samples, _triangleCoords]] };
                                    _tris pushBack [_shadedSide, _triangleCoords];
                                };
                            };
                        };
                    } forEach _sides;
                };
                if (!_rebuildGrid && {(_squareOwners select _square) != _solidOwner}) then { _dirtyRows set [_row,true] };
                _squareOwners set [_square, _solidOwner];
                if (!_edgeDataChanged && {_tris isNotEqualTo (_edgePieces getOrDefault [_square, []])}) then { _edgeDataChanged = true };
                if (_tris isEqualTo []) then { _edgePieces deleteAt _square } else { _edgePieces set [_square, _tris] };
            }],
            ["runs", 1, {
                _tq = diag_tickTime;
                // runs of squares wholly one side's, row by row, and the cut squares gathered side by side
                _runsByRow = _gridState param [13, []];
                private _rebuildAllRows = _rebuildGrid || {count _runsByRow != _gridWidth - 1};
                if (_rebuildAllRows) then { _runsByRow = []; _runsByRow resize (_gridWidth - 1); _runsByRow = _runsByRow apply { [] }; _gridState set [13, _runsByRow] };
                if (_rebuildAllRows) then { for "_row" from 0 to (_gridWidth - 2) do { _dirtyRows set [_row, true] } };
                keys _dirtyRows
            }, {
                private _j = _x;
                private _runs = [];
                private _s = -1; private _o = ""; private _base = _j * _gridWidth;
                for "_i" from 0 to (_gridWidth - 2) do {
                    private _full = _squareOwners select (_base + _i);
                    if (_full != _o) then { if (_s >= 0 && {_o != ""}) then { _runs pushBack [_j, _s, _i - 1, _o] }; _s = _i; _o = _full };
                };
                if (_s >= 0 && {_o != ""}) then { _runs pushBack [_j, _s, _gridWidth - 2, _o] };
                _runsByRow set [_j, _runs];
            }],
            ["outerStrips", 1, {
                // The squares run between cell centres, so the shading used to stop half a cell short of the map's edge (#1382).
                // The missing strip goes in with the cut squares' triangles, under numbers no square has. Where the strip is
                // land, how deep, and where its shore is are worked out once for a grid and kept
                _outerPlaces = _gridState param [21, createHashMap];
                _gridState set [21, _outerPlaces];
                keys _outerChunks
            }, {
                private _piece = _x;
                private _mapSide = floor (_piece / _outerCount); private _firstCell = (_piece mod _outerCount) * 8;
                private _lastCell = (_firstCell + 8) min (_gridWidth - 1);
                private _farSide = _mapSide in [1, 3]; private _upright = _mapSide < 2;
                private _start = [0.5 * _cellSizeM, (_gridWidth - 0.5) * _cellSizeM] select _farSide;
                private _width = [_start, worldSize - _start] select _farSide;
                // on some map sizes the last cell centre is on or past the edge already
                if (_width < 5) then { continue };
                private _fnc_ground = {
                    params ["_along", "_out"];
                    private _off = [_start - _out, _start + _out] select _farSide;
                    [[_along, _off], [_off, _along]] select _upright
                };
                private _fnc_cell = { if (_upright) then { _this * _gridWidth + ([0, _gridWidth - 1] select _farSide) } else { _this + ([0, _cellCount - _gridWidth] select _farSide) } };

                private _places = _outerPlaces getOrDefault [_piece, []];
                if (_places isEqualTo []) then {
                    // [metres along the side, sea, the cells it lies between, how far from the first to the second]
                    private _raw = [];
                    private _alongSea = [_hSea, _vSea] select _upright;
                    // the left and right strips take the map's corners in as well
                    if (_upright && {_firstCell == 0}) then { private _c = 0 call _fnc_cell; _raw pushBack [0, surfaceIsWater ([1, 0] call _fnc_ground), _c, _c, 0] };
                    for "_n" from _firstCell to _lastCell do {
                        private _c = _n call _fnc_cell;
                        _raw pushBack [(_n + 0.5) * _cellSizeM, _sea select _c, _c, _c, 0];
                        if (_n < _lastCell) then { _raw pushBack [(_n + 1) * _cellSizeM, _alongSea select _c, _c, (_n + 1) call _fnc_cell, 0.5] };
                    };
                    if (_upright && {_lastCell == _gridWidth - 1} && {worldSize - (_lastCell + 0.5) * _cellSizeM >= 5}) then {
                        private _c = _lastCell call _fnc_cell; _raw pushBack [worldSize, surfaceIsWater ([worldSize - 1, 0] call _fnc_ground), _c, _c, 0];
                    };
                    {
                        _x params ["_along", "_wetHere", "_cellA", "_cellB", "_part"];
                        if (_forEachIndex > 0) then {
                            (_raw select (_forEachIndex - 1)) params ["_alongBefore", "_wetBefore", "_beforeA", "_beforeB", "_partBefore"];
                            if (_wetHere != _wetBefore) then {
                                // the shore between the two, found by halving: a place on land and one in the sea at the same spot
                                private _lo = _alongBefore; private _hi = _along;
                                for "_half" from 1 to 5 do {
                                    private _m = (_lo + _hi) / 2;
                                    if ((surfaceIsWater ([_m, 0] call _fnc_ground)) isEqualTo _wetHere) then { _hi = _m } else { _lo = _m };
                                };
                                private _m = (_lo + _hi) / 2;
                                private _before = floor (_m / _cellSizeM - 0.5) max 0;
                                private _shore = [_m, 0, _before call _fnc_cell, ((_before + 1) min (_gridWidth - 1)) call _fnc_cell, (_m / _cellSizeM - 0.5 - _before) max 0];
                                private _land = +_shore; _land set [1, -1];
                                _places append ([[_land, _shore], [_shore, _land]] select _wetBefore);
                            };
                        };
                        _places pushBack [_along, [-1, 0] select _wetHere, _cellA, _cellB, _part];
                    } forEach _raw;
                    // how far out the land goes from each place, down to its first water
                    {
                        if ((_x select 1) < 0) then {
                            private _along = (_x select 0) max 1 min (worldSize - 1);
                            private _dry = 0; private _wetAt = -1;
                            for "_quarter" from 1 to 4 do {
                                private _out = _width * _quarter / 4;
                                if (surfaceIsWater ([_along, _out min (_width - 1)] call _fnc_ground)) exitWith { _wetAt = _out };
                                _dry = _out;
                            };
                            if (_wetAt >= 0) then {
                                for "_half" from 1 to 4 do {
                                    private _m = (_dry + _wetAt) / 2;
                                    if (surfaceIsWater ([_along, _m] call _fnc_ground)) then { _wetAt = _m } else { _dry = _m };
                                };
                            };
                            _x set [1, _dry];
                        };
                    } forEach _places;
                    _outerPlaces set [_piece, _places];
                };

                private _sidesHere = [];
                for "_n" from _firstCell to _lastCell do { _sidesHere pushBackUnique (_owner select (_n call _fnc_cell)) };
                private _pieces = [];
                {
                    private _shadedSide = _x;
                    if (_shadedSide == "") then { continue };
                    private _sideMargins = _margins get _shadedSide;
                    private _flat = [];
                    private _fnc_triangle = {
                        // corners anticlockwise, as the squares' are; nothing for one without any ground in it
                        private _corners = _this apply { (_x call _fnc_ground) apply { round _x } };
                        _corners params ["_a", "_b", "_c"];
                        private _turn = ((_b select 0) - (_a select 0)) * ((_c select 1) - (_a select 1)) - ((_c select 0) - (_a select 0)) * ((_b select 1) - (_a select 1));
                        if (abs _turn < 1) exitWith {};
                        if (_turn < 0) then { _corners = [_a, _c, _b] };
                        { _flat append _x } forEach _corners;
                    };
                    private _fnc_quad = {
                        params ["_t0", "_d0", "_t1", "_d1"];
                        [[_t0, 0], [_t1, 0], [_t1, _d1]] call _fnc_triangle;
                        [[_t0, 0], [_t1, _d1], [_t0, _d0]] call _fnc_triangle;
                    };
                    // stretches that are land all the way out are joined up
                    private _joined = [];
                    private _fnc_flush = { if (_joined isNotEqualTo []) then { [_joined select 0, _width, _joined select 1, _width] call _fnc_quad; _joined = [] } };
                    private _values = _places apply {
                        _x params ["", "", "_cellA", "_cellB", "_part"];
                        private _ab = [_cellA, _cellB] apply {
                            if (_sea select _x) then { -0.001 } else { private _v = _sideMargins select _x; if ((_owner select _x) == _shadedSide) then { _v max 0.00001 } else { _v } }
                        };
                        (_ab select 0) + ((_ab select 1) - (_ab select 0)) * _part
                    };
                    for "_n" from 1 to (count _places - 1) do {
                        (_places select (_n - 1)) params ["_t0", "_d0"]; (_places select _n) params ["_t1", "_d1"];
                        private _v0 = _values select (_n - 1); private _v1 = _values select _n;
                        if ((_v0 <= 0 && {_v1 <= 0}) || {_d0 <= 0 && {_d1 <= 0}} || {_t1 - _t0 < 0.5}) then { call _fnc_flush; continue };
                        // the front crosses here: this side's part only, up to where the line meets the outermost centres
                        if ((_v0 > 0) != (_v1 > 0)) then {
                            private _cut = (_v0 / (_v0 - _v1)) max 0 min 1;
                            private _tc = _t0 + (_t1 - _t0) * _cut; private _dc = _d0 + (_d1 - _d0) * _cut;
                            if (_v0 > 0) then { _t1 = _tc; _d1 = _dc } else { call _fnc_flush; _t0 = _tc; _d0 = _dc };
                        };
                        if (_d0 >= _width - 0.01 && {_d1 >= _width - 0.01}) then {
                            if (_joined isEqualTo []) then { _joined = [_t0, _t1] } else { _joined set [1, _t1] };
                        } else {
                            call _fnc_flush;
                            [_t0, _d0, _t1, _d1] call _fnc_quad;
                        };
                    };
                    call _fnc_flush;
                    if (_flat isNotEqualTo []) then { _pieces pushBack [_shadedSide, _flat] };
                } forEach _sidesHere;
                private _pieceKey = _cellCount + _piece;
                if (!_edgeDataChanged && {_pieces isNotEqualTo (_edgePieces getOrDefault [_pieceKey, []])}) then { _edgeDataChanged = true };
                if (_pieces isEqualTo []) then { _edgePieces deleteAt _pieceKey } else { _edgePieces set [_pieceKey, _pieces] };
            }],
            ["edges", 20, {
                _ownershipRuns = [];
                { _ownershipRuns append _x } forEach _runsByRow;
                // Reuse the completed side arrays only when all changed squares kept
                // their exact pieces. Ownership runs alone cannot establish this.
                _edgePiecesBySide = createHashMap;
                if (_edgeDataChanged) then { private _sortedEdgeSquares = keys _edgePieces; _sortedEdgeSquares sort true; _sortedEdgeSquares } else { [] }
            }, {
                { (_edgePiecesBySide getOrDefault [_x select 0, [], true]) pushBack (_x select 1) } forEach (_edgePieces get _x);
            }],
            ["frontSquares", -20, {
                _edgeTriangles = if (_edgeDataChanged) then {
                    private _trianglesBySide = [];
                    { _trianglesBySide pushBack [_x, flatten _y] } forEach _edgePiecesBySide;
                    _trianglesBySide sort true;
                    _trianglesBySide
                } else { _territoryCache select 6 };
                _tr = diag_tickTime;
                _orderedFrontSquares = keys _frontSquares;
                _mixed = [];
                // The contour walk depends on square order and every corner's owner
                // and margin. Recheck the later objective, endpoint and direction tests.
                _contourCache = _gridState param [20, createHashMap];
                _gridState set [20, _contourCache];
                _contourCells = [];
                _contourOwners = [];
                _orderedFrontSquares
            }, {
                _mixed pushBack [_x mod _gridWidth, floor (_x / _gridWidth)];
                private _corners = [_x, _x + 1, _x + _gridWidth, _x + _gridWidth + 1];
                _contourCells append _corners;
                _contourOwners append (_corners apply { _owner select _x });
            }],
            ["sides", 1, {
                _gridState set [1, _influencePoints];
                _gridState set [11, _clusterCells];

                _opposingSidesByLine = createHashMap;
                // each side's front: where its force less the strongest enemy force is 0, traced square by square between cell
                // centres (marching squares) with the crossing placed along each edge by the two values, so the line runs
                // diagonally and curves. Squares touching the sea or beyond Front Depth are left out
                _sideNo = -1;
                []
            }, {}],
            ["side", 60, {
                _sideNo = _sideNo + 1;
                if (_sideNo >= count _sides) exitWith { _skipTo = "finish"; [] };
                _sd = _sides select _sideNo;
                _v = _margins get _sd;
                _contourMargins = [];
                _contourCells
            }, {
                _contourMargins pushBack (_v select _x);
            }],
            ["trace", 2, {
                _contourInput = [_orderedFrontSquares, _contourOwners, _contourMargins];
                _priorContour = _contourCache getOrDefault [_sd, []];
                _reuseContour = (_priorContour param [0, []]) isEqualTo _contourInput;
                _adj = createHashMap;
                _pt = createHashMap;
                // each crossing's other side: who holds the cell on the far side of the line from this side (the two-sided
                // line's colour there, AS 11 Dec)
                _acr = createHashMap;
                _add = { params ["_a", "_b"]; private _l = _adj getOrDefault [_a, []]; _l pushBack _b; _adj set [_a, _l]; _l = _adj getOrDefault [_b, []]; _l pushBack _a; _adj set [_b, _l] };
                if (_reuseContour) then { [] } else { _mixed }
            }, {
                _x params ["_i", "_j"];
                {
                    private _k00 = _j * _gridWidth + _i; private _k10 = _k00 + 1; private _k01 = _k00 + _gridWidth; private _k11 = _k01 + 1;
                    private _a = _v select _k00; private _b = _v select _k10; private _c = _v select _k11; private _d = _v select _k01;
                    private _case = ([0, 1] select (_a > 0)) + ([0, 2] select (_b > 0)) + ([0, 4] select (_c > 0)) + ([0, 8] select (_d > 0));
                    if (_case == 0 || {_case == 15}) then { continue };
                    if ((_sea select _k00) || {_sea select _k10} || {_sea select _k01} || {_sea select _k11}) then { continue };
                    private _x0 = (_i + 0.5) * _cellSizeM; private _y0 = (_j + 0.5) * _cellSizeM;
                    // the four edges: 0 bottom, 1 right, 2 top, 3 left, each named once across the grid
                    private _e = [[_i, _j, 0], [_i + 1, _j, 1], [_i, _j + 1, 0], [_i, _j, 1]];
                    {
                        if !((_e select _forEachIndex) in _pt) then {
                            _x params ["_p", "_q", "_ax", "_ay", "_bx", "_by", "_kp", "_kq"];
                            private _den = _p - _q; if (abs _den < 1e-9) then { _den = 1e-9 };
                            private _t = (_p / _den) max 0 min 1;
                            _pt set [_e select _forEachIndex, [_ax + (_bx - _ax) * _t, _ay + (_by - _ay) * _t]];
                            if ((_p > 0) != (_q > 0)) then {
                                private _o = _owner select ([_kp, _kq] select (_p > 0));
                                _acr set [_e select _forEachIndex, ["", _o] select (_o != _sd)];
                            };
                        };
                    } forEach [
                        [_a, _b, _x0, _y0, _x0 + _cellSizeM, _y0, _k00, _k10],
                        [_b, _c, _x0 + _cellSizeM, _y0, _x0 + _cellSizeM, _y0 + _cellSizeM, _k10, _k11],
                        [_d, _c, _x0, _y0 + _cellSizeM, _x0 + _cellSizeM, _y0 + _cellSizeM, _k01, _k11],
                        [_a, _d, _x0, _y0, _x0, _y0 + _cellSizeM, _k00, _k01]
                    ];
                    _e params ["_e0", "_e1", "_e2", "_e3"];
                    private _mid = (_a + _b + _c + _d) > 0;
                    switch (_case) do {
                        case 1;  case 14: { [_e3, _e0] call _add };
                        case 2;  case 13: { [_e0, _e1] call _add };
                        case 3;  case 12: { [_e3, _e1] call _add };
                        case 4;  case 11: { [_e1, _e2] call _add };
                        case 6;  case 9:  { [_e0, _e2] call _add };
                        case 7;  case 8:  { [_e3, _e2] call _add };
                        case 5:  { if (_mid) then { [_e0, _e1] call _add; [_e2, _e3] call _add } else { [_e3, _e0] call _add; [_e1, _e2] call _add } };
                        case 10: { if (_mid) then { [_e3, _e0] call _add; [_e1, _e2] call _add } else { [_e0, _e1] call _add; [_e2, _e3] call _add } };
                    };
                } forEach [0];
            }],
            ["chains", 15, {
                // chains: from the ends first (degree 1), then round the loops
                if (_reuseContour) then {
                    _chains = _priorContour select 1;
                    _pt = _priorContour select 2;
                    _acr = _priorContour select 3;
                    0
                } else {
                    _chains = []; _ch = [];
                    _walkKeys = keys _adj; _walkNo = 0; _walkRound = 1;
                    -1
                }
            }, {
                if (_stageDone) exitWith {};
                if (_ch isNotEqualTo []) exitWith {
                    // one step along the chain in hand
                    private _nb = _adj getOrDefault [_walkAt, []];
                    if (_nb isEqualTo []) exitWith { if (count _ch > 1) then { _chains pushBack _ch }; _ch = [] };
                    private _w = _nb deleteAt 0;
                    private _back = _adj getOrDefault [_w, []];
                    private _bi = _back find _walkAt; if (_bi >= 0) then { _back deleteAt _bi };
                    _ch pushBack _w; _walkAt = _w;
                };
                if (_walkNo >= count _walkKeys) exitWith { if (_walkRound == 1) then { _walkRound = 2; _walkNo = 0 } else { _stageDone = true } };
                private _key = _walkKeys select _walkNo; _walkNo = _walkNo + 1;
                private _links = count (_adj get _key);
                if ([_links == 1, _links > 0] select (_walkRound - 1)) then { _ch = [_key]; _walkAt = _key };
            }],
            ["lines", 1, {
                if (!_reuseContour) then { _contourCache set [_sd, [_contourInput, _chains, _pt, _acr]] };
                // to the ground; scraps left out, and closed pockets smaller than Smallest Pocket; then rounded off:
                // Chaikin, two passes, the ends of an open line kept
                _lines = []; _acrLines = [];
                _chainNo = 0; _part = "next";
                -1
            }, {
                if (_stageDone) exitWith {};
                switch (_part) do {
                    case "next": {
                        if (_chainNo >= count _chains) exitWith { _stageDone = true };
                        _chain = _chains select _chainNo; _chainNo = _chainNo + 1;
                        _closed = (_chain select 0) isEqualTo (_chain select (count _chain - 1));
                        _l = []; _la = []; _len = 0; _ar = 0; _at = 0; _part = "points";
                    };
                    // its points, with its length if it is open and the ground inside it if it is closed
                    case "points": {
                        for "_q0" from _at to ((_at + 25) min (count _chain) - 1) do {
                            private _name = _chain select _q0; private _point = _pt get _name;
                            _la pushBack (_acr getOrDefault [_name, ""]);
                            if (_q0 > 0) then {
                                private _before = _l select (_q0 - 1);
                                if (_closed) then { _ar = _ar + (_before select 0) * (_point select 1) - (_point select 0) * (_before select 1) } else { _len = _len + (_before distance2D _point) };
                            };
                            _l pushBack _point;
                        };
                        _at = _at + 25;
                        if (_at < count _chain) exitWith {};
                        private _keepLine = count _l >= 3;
                        // an open scrap shorter than two cells is dropped (AS 11 Dec: a loose piece on the north tip)
                        if (_keepLine && {!_closed}) then { _keepLine = _len >= 2 * _cellSizeM };
                        if (_keepLine && {_closed}) then {
                            _keepLine = (abs _ar) / 2 >= (_minPocket max 1) * _cellSizeM * _cellSizeM;
                            // a small pocket round a held objective is that objective's pin and keeps its line (AS 11 Dec: pins
                            // shaded with no line round them)
                            if (!_keepLine) then {
                                private _poly = _l apply { [_x select 0, _x select 1, 0] };
                                _keepLine = (_heldPoints findIf { [_x select 0, _x select 1, 0] inPolygon _poly }) >= 0;
                            };
                        };
                        // an open line stops a square short of the sea (squares touching it aren't traced), so an end next to
                        // the sea is carried on along its last stretch to the shore, at most 3 cells (AS 11 Dec: a Stratis line
                        // stopped short of the west coast with the shading running on past it)
                        if (_keepLine && {!_closed} && {count _l >= 2}) then {
                            {
                                _x params ["_iE", "_iP"];
                                private _e = _l select _iE; private _pv = _l select _iP;
                                private _dl = _e distance2D _pv;
                                if (_dl > 1) then {
                                    private _ux = ((_e select 0) - (_pv select 0)) / _dl; private _uy = ((_e select 1) - (_pv select 1)) / _dl;
                                    private _hit = [];
                                    for "_s" from 10 to (3 * _cellSizeM) step 10 do {
                                        private _rimPoint = [(_e select 0) + _ux * _s, (_e select 1) + _uy * _s];
                                        if (surfaceIsWater _rimPoint) exitWith { _hit = _rimPoint };
                                    };
                                    if (_hit isNotEqualTo []) then { if (_iE == 0) then { _l = [_hit] + _l; _la = [_la select 0] + _la } else { _l pushBack _hit; _la pushBack (_la select (count _la - 1)) } };
                                };
                            } forEach [[count _l - 1, count _l - 2], [0, 1]];
                        };
                        _part = ["next", "turn"] select _keepLine;
                        _votes = 0; _at = 0;
                    };
                    // turned so this side's ground is on its left (the two-sided line's own half): each stretch looks
                    // at the cells a little to its left and right
                    case "turn": {
                        for "_q0" from _at to ((_at + 12) min (count _l - 1) - 1) do {
                            private _a = _l select _q0; private _b = _l select (_q0 + 1);
                            private _dx = (_b select 0) - (_a select 0); private _dy = (_b select 1) - (_a select 1);
                            private _ln = sqrt (_dx * _dx + _dy * _dy);
                            if (_ln > 0.01) then {
                                private _mx = ((_a select 0) + (_b select 0)) / 2; private _my = ((_a select 1) + (_b select 1)) / 2;
                                private _ox = -_dy / _ln * 0.6 * _cellSizeM; private _oy = _dx / _ln * 0.6 * _cellSizeM;
                                private _iL = floor ((_mx + _ox) / _cellSizeM); private _jL = floor ((_my + _oy) / _cellSizeM);
                                private _iR = floor ((_mx - _ox) / _cellSizeM); private _jR = floor ((_my - _oy) / _cellSizeM);
                                if (_iL >= 0 && {_iL < _gridWidth} && {_jL >= 0} && {_jL < _gridWidth} && {_iR >= 0} && {_iR < _gridWidth} && {_jR >= 0} && {_jR < _gridWidth}) then {
                                    _votes = _votes + ([-1, 1] select ((_v select (_jL * _gridWidth + _iL)) > (_v select (_jR * _gridWidth + _iR))));
                                };
                            };
                        };
                        _at = _at + 12;
                        if (_at < count _l - 1) exitWith {};
                        if (_votes < 0) then { reverse _l; reverse _la };
                        _round = 1; _m = [_l select 0]; _ma = [_la select 0]; _at = 0; _part = "smooth";
                    };
                    case "smooth": {
                        for "_q0" from _at to ((_at + 20) min (count _l - 1) - 1) do {
                            private _a = _l select _q0; private _b = _l select (_q0 + 1);
                            _m pushBack [0.75 * (_a select 0) + 0.25 * (_b select 0), 0.75 * (_a select 1) + 0.25 * (_b select 1)];
                            _m pushBack [0.25 * (_a select 0) + 0.75 * (_b select 0), 0.25 * (_a select 1) + 0.75 * (_b select 1)];
                            _ma append [_la select _q0, _la select (_q0 + 1)];
                        };
                        _at = _at + 20;
                        if (_at < count _l - 1) exitWith {};
                        _m pushBack (_l select (count _l - 1)); _ma pushBack (_la select (count _la - 1));
                        _l = _m; _la = _ma; _at = 0;
                        if (_round == 1) then { _round = 2; _m = [_l select 0]; _ma = [_la select 0] } else { _roundedLine = []; _runsA = []; _lastA = -1; _part = "write" };
                    };
                    case "write": {
                        // the other sides are sent in runs, [first point, side] only where the side changes
                        for "_q0" from _at to ((_at + 40) min (count _l) - 1) do {
                            private _point = _l select _q0; private _across = _la select _q0;
                            _roundedLine pushBack [round (_point select 0), round (_point select 1)];
                            if (_lastA isEqualType -1 || {_across != _lastA}) then { _runsA pushBack [_q0, _across]; _lastA = _across };
                        };
                        _at = _at + 40;
                        if (_at < count _l) exitWith {};
                        _lines pushBack _roundedLine; _acrLines pushBack _runsA;
                        _part = "next";
                    };
                };
            }],
            ["lineEnds", 1, {
                if (_lines isNotEqualTo []) then { _result set [_sd, _lines]; _opposingSidesByLine set [_sd, _acrLines] };
                // a line should end only at the coast, the map's edge or Front Depth; any other end is logged to be looked at
                _lines
            }, {
                if !((_x select 0) isEqualTo (_x select (count _x - 1))) then {
                    {
                        private _e = _x;
                        private _ci = floor ((_e select 0) / _cellSizeM - 0.5); private _cj = floor ((_e select 1) / _cellSizeM - 0.5);
                        private _ok = _ci <= 0 || {_cj <= 0} || {_ci >= _gridWidth - 2} || {_cj >= _gridWidth - 2};
                        if (!_ok) then {
                            { private _kk = (_cj + (_x select 1)) * _gridWidth + _ci + (_x select 0); if ((_sea select _kk) || {(_reachCount select _kk) <= 0}) exitWith { _ok = true } } forEach [[0,0],[1,0],[0,1],[1,1],[-1,0],[0,-1],[2,0],[0,2],[-1,-1],[2,2]];
                        };
                        if (!_ok && {_debugEnabled}) then { ["OPCOM front territory: %1 line ends inland at %2", _sd, mapGridPosition _e] call ALiVE_fnc_dump };
                    } forEach [_x select 0, _x select (count _x - 1)];
                };
            }],
            ["nextSide", 1, {
                _skipTo = "side";
                []
            }, {}],
            ["finish", -20, {
                missionNamespace setVariable ["ALiVE_frontAcross", _opposingSidesByLine];
                missionNamespace setVariable ["ALiVE_frontTerritoryCache", [_territorySignature, _result, serverTime, _clusterSignature, _cellSizeM, _ownershipRuns, _edgeTriangles, _opposingSidesByLine]];
                [_cellSizeM, _ownershipRuns, _attackArrows, _edgeTriangles, _opposingSidesByLine] call _publishFrontSnapshot;
                // A script may write the objective hash directly while a long pass is suspended.
                // Keep this pass intact and let the worker take one more look at the latest state.
                _sampledStates
            }, {
                if (!ALiVE_frontDirty && {([_x select 0, "opcom_state", ""] call ALiVE_fnc_HashGet) != (_x select 1)}) then { ALiVE_frontDirty = true };
            }],
            ["log", 1, {
                private _t3 = diag_tickTime;
                private _worstFrame = missionNamespace getVariable ["ALiVE_frontWorstFrame", [0, ""]];
                // with Debug off, every 10 minutes: updates worked out, how long each took from start to end, squares redone
                private _ps = missionNamespace getVariable ["ALiVE_frontPassStats", [0, 0, 0, 0, serverTime]];
                _ps params ["_pN", "_pWorst", "_pSum", "_pSq", "_pSince"];
                private _pRun = _t3 - _t0;
                _ps = [_pN + 1, _pWorst max _pRun, _pSum + _pRun, _pSq + count _dirtySquares, _pSince];
                if (!_debugEnabled && {serverTime - _pSince >= 600}) then {
                    ["OPCOM front territory: %1 updates in the last %2 min, %3 s each on average and %4 s at worst, at most %5 ms in one frame (%6), %7 squares redone, server %8 fps", _ps select 0, round ((serverTime - _pSince) / 60), round ((_ps select 2) / ((_ps select 0) max 1)), round (_ps select 1), (round (10 * (_worstFrame select 0))) / 10, _worstFrame select 1, _ps select 3, round diag_fps] call ALiVE_fnc_dump;
                    _ps = [0, 0, 0, 0, serverTime];
                    ALiVE_frontWorstFrame = [0, ""];
                };
                missionNamespace setVariable ["ALiVE_frontPassStats", _ps];
                if (_debugEnabled) then {
                    ["OPCOM front territory: %1 held objectives, %2 groups (%8 of %9 clusters big enough to bend it), %3 x %3 cells of %4 m, %5 runs, %6 attack(s), worked out in %7 ms (%10: groups and forces %11 ms, pockets %13 ms, shading and lines %14 ms); before pinning %15 held objective(s) stood on another side's ground, %16 held by two sides at once, %18 of them contested: %19; server %20 fps; %21 frames, at most %22 ms in one of them (%26); %23 of the double-held went to the side with troops there; shading split: %24 squares in %25 ms, lines %27 ms", count _heldPoints, count _groups, _gridWidth, round _cellSizeM, count _ownershipRuns, count _attackArrows, round ((_t3 - _t0) * 1000), _bends, count _clusters, format ["%1 cells worked out again", count _dirtyCells], round ((_t1 - _t0) * 1000), 0, round ((_t2 - _t1) * 1000), round ((_t3 - _t2) * 1000), _offGround, count _contestedLocationKeys, _emptyIdleCountBySide, count (_contestedPoints apply { [_x select 0, _x select 1] } arrayIntersect (_contestedPoints apply { [_x select 0, _x select 1] })), ((_contestedPoints apply { mapGridPosition [_x select 0, _x select 1] }) arrayIntersect (_contestedPoints apply { mapGridPosition [_x select 0, _x select 1] })) select [0, 12], round diag_fps, diag_frameNo - _fr0, round (_worstFrame select 0), count _contestedLocationKeys - count ((_contestedPoints apply { [_x select 0, _x select 1] }) arrayIntersect (_contestedPoints apply { [_x select 0, _x select 1] })), count _dirtySquares, round ((_tq - _t2) * 1000), _worstFrame select 1, round ((_t3 - _tr) * 1000)] call ALiVE_fnc_dump;
                    ALiVE_frontWorstFrame = [0, ""];
                };
                []
            }, {}],
            ["rows", 1, {
                // each commander's own line and front objectives, once for each front that was finished. They used to be fetched by a script
                // of each commander's, and the map got nothing new before all of those had had their turn
                _frontRevision = (missionNamespace getVariable ["ALiVE_frontSnapshot", [0]]) select 0;
                _rowJobs = []; _rowObjectives = [];
                if (_frontRevision == (missionNamespace getVariable ["ALiVE_frontRowsRevision", 0])) then { [] } else { (missionNamespace getVariable ["OPCOM_INSTANCES", []]) select [0] }
            }, {
                private _commander = _x;
                ALiVE_frontSnapshot params ["", "_linesBySide", "", "_scopes"];
                (_scopes getOrDefault [[_commander, "opcomID", ""] call ALiVE_fnc_HashGet, []]) params [["_commanderSide", ""], ["_commanderDepthM", 0], ["_heldObjectives", []]];
                private _points = [];
                { _points append _x } forEach (_linesBySide getOrDefault [_commanderSide, []]);
                if (_points isNotEqualTo []) then { { _rowObjectives pushBack [count _rowJobs, _points, _commanderDepthM, _x] } forEach _heldObjectives };
                _rowJobs pushBack [_commander, []];
            }],
            ["rowObjectives", 1, {
                _rowObjectives
            }, {
                _x params ["_rowNo", "_points", "_commanderDepthM", "_heldObjective"];
                private _center = _heldObjective select 1;
                if ((_points inAreaArray [[_center select 0, _center select 1, 0], _commanderDepthM, _commanderDepthM, 0, false]) isNotEqualTo []) then { ((_rowJobs select _rowNo) select 1) pushBack (_heldObjective select 0) };
            }],
            ["rowWrite", -1, {
                ALiVE_frontRowsRevision = _frontRevision;
                _rowJobs
            }, {
                _x params ["_commander", "_frontObjectives"];
                // not for one taken out since
                if (((missionNamespace getVariable ["OPCOM_INSTANCES", []]) findIf { _x isEqualRef _commander }) >= 0) then { [_commander, "frontLine", [_frontObjectives]] call ALiVE_fnc_OPCOM };
            }]
        ];
        private _values = _names apply { 0 };
        _values set [0, _maxFrontDepthM]; _values set [1, _frontlineCommanders];
        // [steps, names, what gathers their values, values, step, items done, items, how many, items at a time, stopped halfway]
        ALiVE_frontPass = [_stages, _names, compile format ["[%1]", _names joinString ","], _values, -1, 0, [], 0, 1, false];
        _result = true;
    };

    // Server only, entered unscheduled. OPCOM keeps reading the current simulation data.
    // The map gets one immutable pair only after every required row has read this revision.
    case "frontMap": {
        if (!isServer || {isRemoteExecuted && {remoteExecutedOwner != 2}}) exitWith {};
        _args params ["_event", "_revision", "_value"];
        private _published = localNamespace getVariable ["ALiVE_frontMapPublished", [0, 0, [], []]];
        private _scheduledFor = missionNamespace getVariable ["ALiVE_frontMapDue", -1];
        private _assembly = missionNamespace getVariable ["ALiVE_frontMapAssembly", []];
        private _ready = missionNamespace getVariable ["ALiVE_frontMapReady", []];

        if (_event == "wake" && {_scheduledFor != _value}) exitWith {};
        if (_event == "begin") then {
            // Keep the previous complete pair eligible until the new rows are in.
            _assembly = [_revision, _value, +_value];
            ALiVE_frontMapAssembly = _assembly;
        };
        if (_event == "row") then {
            if ((_assembly param [0, -1]) == _revision) then {
                private _waiting = _assembly select 2;
                private _index = _waiting find _value;
                if (_index >= 0) then { _waiting deleteAt _index } else { _assembly = [] };
            } else { _assembly = [] };
        };
        if (_event in ["begin", "row"]) then {
            if (_assembly isNotEqualTo [] && {(_assembly select 2) isEqualTo []}) then {
                private _required = _assembly select 1;
                // Both producers replace records rather than mutating published arrays.
                private _rows = (missionNamespace getVariable ["ALiVE_frontLiveRows", []]) select { (_x select 0) in _required };
                // A line is traced between cell centres, so one that runs off the map ended half a cell short of its edge (#1382).
                // The map's copy goes straight on to the edge, or to the shore. The trenches and the front objectives keep the traced one
                private _cell = ALiVE_frontLiveTerritory param [1, 0];
                if (_cell > 0) then {
                    private _first = round (0.5 * _cell);
                    private _lastCentre = (ceil (worldSize / _cell) - 0.5) * _cell;
                    private _last = if (worldSize - _lastCentre >= 5) then { round _lastCentre } else { -1e9 };
                    private _box = [_first, round _lastCentre];
                    // An end next to the sea has been carried on along its last slant, past the outermost centres. The strip's
                    // shading goes straight out from where the line crosses them, so the end is taken back to that place first.
                    // [the line from there on, how many of its points went]
                    private _fnc_takeBack = {
                        params ["_points"];
                        _box params ["_lo", "_hi"];
                        private _in = _points findIf { (_x select 0) >= _lo && {(_x select 0) <= _hi} && {(_x select 1) >= _lo} && {(_x select 1) <= _hi} };
                        if (_in < 1) exitWith { [_points, 0] };
                        private _from = _points select (_in - 1); private _to = _points select _in;
                        // the last of the box's sides it comes in over
                        private _cut = 0; private _axis = 0; private _bound = _lo;
                        {
                            private _a = _from select _x; private _b = _to select _x;
                            private _limit = if (_a < _lo) then { _lo } else { if (_a > _hi) then { _hi } else { _a } };
                            if (_limit != _a) then {
                                private _t = (_limit - _a) / (_b - _a);
                                if (_t >= _cut) then { _cut = _t; _axis = _x; _bound = _limit };
                            };
                        } forEach [0, 1];
                        private _place = [0, 1] apply { round ((_from select _x) + ((_to select _x) - (_from select _x)) * _cut) };
                        _place set [_axis, _bound];
                        private _rest = _points select [_in];
                        if (_place distance2D _to < 1) then { [_rest, _in] } else { [[_place] + _rest, _in - 1] }
                    };
                    private _fnc_goOn = {
                        params ["_px", "_py"];
                        private _to = switch (true) do {
                            case (_px == _first): { [0, _py] };
                            case (_px == _last): { [round worldSize, _py] };
                            case (_py == _first): { [_px, 0] };
                            case (_py == _last): { [_px, round worldSize] };
                            default { [] };
                        };
                        if (_to isEqualTo []) exitWith { [] };
                        private _dist = _this distance2D _to;
                        private _dirX = ((_to select 0) - _px) / _dist; private _dirY = ((_to select 1) - _py) / _dist;
                        private _land = _dist;
                        for "_s" from 0 to _dist step 10 do {
                            if (surfaceIsWater [_px + _dirX * (_s min (_dist - 1)), _py + _dirY * (_s min (_dist - 1))]) exitWith { _land = _s };
                        };
                        if (_land < 5) exitWith { [] };
                        [round (_px + _dirX * _land), round (_py + _dirY * _land)]
                    };
                    // [lines, the other sides along them], new lists where something is added
                    private _fnc_toEdge = {
                        params ["_lines", "_cues"];
                        private _newLines = []; private _newCues = [];
                        {
                            private _line = _x; private _cue = _cues param [_forEachIndex, []];
                            if (count _line > 1 && {(_line select 0) isNotEqualTo (_line select (count _line - 1))}) then {
                                ([_line] call _fnc_takeBack) params ["_kept", "_gone"];
                                if (_gone > 0) then {
                                    // the point numbers move down with it; of the stretches that begin before the new end, the last one holds there
                                    private _shifted = [];
                                    {
                                        private _at = ((_x select 0) - _gone) max 0;
                                        if (_shifted isNotEqualTo [] && {((_shifted select -1) select 0) == _at}) then { _shifted deleteAt (count _shifted - 1) };
                                        _shifted pushBack [_at, _x select 1];
                                    } forEach _cue;
                                    _cue = _shifted;
                                };
                                private _turned = +_kept; reverse _turned;
                                _line = ([_turned] call _fnc_takeBack) select 0; reverse _line;
                                if (count _line < 2) then { _line = _x; _cue = _cues param [_forEachIndex, []] };
                                private _lastPoint = count _line - 1;
                                _cue = _cue select { (_x select 0) == 0 || {(_x select 0) < _lastPoint} };
                                private _head = (_line select 0) call _fnc_goOn;
                                private _tail = (_line select (count _line - 1)) call _fnc_goOn;
                                if (_head isNotEqualTo []) then {
                                    _line = [_head] + _line;
                                    // the points after it have moved up by one; the first stretch now begins at the new point
                                    _cue = _cue apply { [[(_x select 0) + 1, 0] select ((_x select 0) == 0), _x select 1] };
                                };
                                if (_tail isNotEqualTo []) then { _line = _line + [_tail] };
                            };
                            _newLines pushBack _line; _newCues pushBack _cue;
                        } forEach _lines;
                        [_newLines, _newCues]
                    };
                    _rows = _rows apply {
                        private _row = _x select [0];
                        ([_row select 2, _row param [6, []]] call _fnc_toEdge) params ["_newLines", "_newCues"];
                        _row set [2, _newLines];
                        if (count _row > 6 && {(_row select 6) isNotEqualTo []}) then { _row set [6, _newCues] };
                        if (count _row > 5) then { _row set [5, ([_row select 5, []] call _fnc_toEdge) select 0] };
                        _row
                    };
                };
                _ready = [_revision, ALiVE_frontLiveTerritory, _rows];
                ALiVE_frontMapReady = _ready;
                ALiVE_frontMapAssembly = [];
            } else { _ready = [] };
        };
        if (_event == "remove") then {
            // The dirty refresh will replace the territory. Never resurrect a removed row from a timer.
            if (_assembly isNotEqualTo [] && {_value in (_assembly select 1)}) then { ALiVE_frontMapAssembly = [] };
            if (_ready isEqualTo []) then { _ready = _published select [1] };
            private _remaining = (_ready select 2) select { (_x select 0) != _value };
            if (count _remaining != count (_ready select 2)) then {
                _ready = [_ready select 0, _ready select 1, _remaining];
                ALiVE_frontMapReady = _ready;
            } else { _ready = [] };
        };
        if (_ready isEqualTo []) exitWith {};
        private _now = diag_tickTime;
        private _deadline = (missionNamespace getVariable ["ALiVE_frontMapLastSent", -15]) + 15;
        // the front line's frame handler sends it once it is due, in a frame with nothing else of the front's in it
        if (_event != "wake" || {_now < _deadline}) exitWith {
            if (_scheduledFor < 0 || {_event == "wake"}) then { ALiVE_frontMapDue = _deadline max _now };
        };
        ALiVE_frontMapDue = -1;
        ALiVE_frontMapReady = [];
        _ready params ["_sourceRevision", "_territory", "_rows"];
        private _oldTerritory = _published select 2;
        private _oldRows = _published select 3;
        // Rounded server times are metadata, never a version or a reason to send a heartbeat.
        private _territoryChanged = _oldTerritory isEqualTo [] || {(_territory select [1]) isNotEqualTo (_oldTerritory select [1])};
        private _rowsChanged = count _rows != count _oldRows;
        if (!_rowsChanged) then {
            {
                private _old = _oldRows select _forEachIndex;
                if ((_x select [0, 4]) isNotEqualTo (_old select [0, 4]) || {(_x select [5]) isNotEqualTo (_old select [5])}) exitWith { _rowsChanged = true };
            } forEach _rows;
        };
        if (!_territoryChanged && {!_rowsChanged}) exitWith {};

        ALiVE_frontMapLastSent = _now;
        // Keep the full pair private. A persistent capability flag wakes both current and
        // joining clients. Only targeted recovery sends the full pair across the network.
        private _packet = [(_published select 0) + 1, _sourceRevision, _territory, _rows];
        localNamespace setVariable ["ALiVE_frontMapPublished", _packet];
        ALiVE_frontMapPublished = _packet;
        if ((_published select 0) == 0) then {
            missionNamespace setVariable ["ALiVE_frontMapProtocol", 1, true];
        } else {
            if (isMultiplayer) then {
                private _delta = [_published, _packet] call ALiVE_fnc_frontMapDelta;
                _delta remoteExecCall ["ALiVE_fnc_frontMapReceive", -2];
            };
        };
        private _mirror = missionNamespace getVariable ["ALiVE_frontMapLegacyClients", false];
        missionNamespace setVariable ["ALiVE_frontTerritory", _territory, _mirror && {_territoryChanged}];
        missionNamespace setVariable ["ALiVE_frontLines", _rows, _mirror && {_rowsChanged}];
        // Hosts receive no public-variable event for their own transmission.
        if (hasInterface && {!isNil "ALiVE_c2istar_fnc_drawFront"}) then { call ALiVE_c2istar_fnc_drawFront };
    };


    // Frontline: the front line itself, for the map and the trenches: the edge of the ground this commander's side
    // holds (frontTerritory). Rows in ALiVE_frontMapPublished are [[opcomID, side, [[[x,y], ...], ...] lines,
    // frontObjectiveIDs, serverTime, previous lines, opposing side cues], ...]. The previous lines are the
    // ones before the last change, drawn faint. A commander that is not Frontline (or holds nothing) has its row taken
    // out. Returns its lines
    case "frontLine": {
        _result = [];
        if (!isServer) exitWith {};
        private _completedFront = missionNamespace getVariable ["ALiVE_frontSnapshot", []];
        if (count _completedFront < 4) exitWith {};
        _completedFront params ["_completedRevision", "_linesBySide", "_opposingSidesByLine", "_scopeByCommander"];
        private _commanderID = [_logic, "opcomID", ""] call ALiVE_fnc_HashGet;
        private _commanderScope = _scopeByCommander getOrDefault [_commanderID, []];
        private _commanderSide = [_logic, "side", "EAST"] call ALiVE_fnc_HashGet;
        private _commanderLines = [];
        private _frontObjectiveIDs = [];
        private _opposingSideCues = [];
        if ((_commanderScope param [0, ""]) == _commanderSide && {([_logic, "controltype", ""] call ALiVE_fnc_HashGet) == "frontline"}) then {
            _commanderScope params ["", "_commanderDepthM", "_heldObjectives"];
            _commanderLines = _linesBySide getOrDefault [_commanderSide, []];
            if (_commanderLines isNotEqualTo []) then {
                _opposingSideCues = _opposingSidesByLine getOrDefault [_commanderSide, []];
                // Ownership uses the deepest front. Each commander applies its own depth here.
                // The frame handler has looked them up already, a few a frame, and hands them over.
                _frontObjectiveIDs = if (_args isEqualType [] && {(_args param [0, false]) isEqualType []}) then { _args select 0 } else {
                    (_heldObjectives select {
                        private _center = _x select 1;
                        (_commanderLines findIf { (_x findIf { (_x distance2D _center) <= _commanderDepthM }) >= 0 }) >= 0
                    }) apply { _x select 0 }
                };
            };
        };

        // Commit only the current revision and
        // replace just our row, preserving the other commander's update and line history.
        isNil {
            if (_completedRevision == ((missionNamespace getVariable ["ALiVE_frontSnapshot", [0]]) select 0)) then {
                private _liveRows = (missionNamespace getVariable ["ALiVE_frontLiveRows", []]) select [0];
                private _commanderRowIndex = _liveRows findIf { (_x select 0) == _commanderID };
                private _previousRow = if (_commanderRowIndex < 0) then { [] } else { _liveRows select _commanderRowIndex };
                if (_commanderLines isEqualTo []) then {
                    if (_commanderRowIndex >= 0) then {
                        _liveRows deleteAt _commanderRowIndex;
                        missionNamespace setVariable ["ALiVE_frontLiveRows", _liveRows];
                    };
                } else {
                    private _linesChanged = (_previousRow param [2, []]) isNotEqualTo _commanderLines;
                    if (_linesChanged || {(_previousRow select 1) != _commanderSide} || {(_previousRow select 3) isNotEqualTo _frontObjectiveIDs} || {(_previousRow param [6, []]) isNotEqualTo _opposingSideCues}) then {
                        private _historyLines = if (_linesChanged) then { _previousRow param [2, []] } else { _previousRow param [5, []] };
                        if ((_previousRow param [1, ""]) != _commanderSide) then { _historyLines = [] };
                        _liveRows set [[_commanderRowIndex, count _liveRows] select (_commanderRowIndex < 0), [_commanderID, _commanderSide, _commanderLines, _frontObjectiveIDs, round serverTime, _historyLines, _opposingSideCues]];
                        missionNamespace setVariable ["ALiVE_frontLiveRows", _liveRows];
                    };
                };
                [[], "frontMap", ["row", _completedRevision, _commanderID]] call ALiVE_fnc_OPCOM;
            };
        };
        if (_commanderLines isNotEqualTo [] && {[_logic, "debug", false] call ALiVE_fnc_HashGet}) then {
            ["OPCOM %1 front line: %2 front objective(s), %3 line(s), %4 points", [_logic, "logName", _commanderSide] call ALiVE_fnc_HashGet, count _frontObjectiveIDs, count _commanderLines, count (flatten _commanderLines) / 2] call ALiVE_fnc_dump;
        };
        _result = +_commanderLines;
    };

    // An objective left "attacking" or "defending" with none of its groups alive or still on it: KH, 16 Dec, an
    // objective read "OPFOR Defending" on the map with its three groups over a kilometre off, two of them gone. Seen
    // so on two checks a minute apart, an attack goes back to "attack" and a defence to "idle", so the commander can
    // order it again, and the map stops showing an order nobody is carrying out. Returns how many were reset
    case "emptyOrderSweep": {
        _result = 0;
        if (!isServer) exitWith {};
        private _profilesById = [ALiVE_ProfileHandler, "profilesById"] call ALiVE_fnc_hashGet;
        private _seen = [_logic, "emptyOrderSeen", createHashMap] call ALiVE_fnc_HashGet;
        if !(_seen isEqualType createHashMap) then { _seen = createHashMap };
        private _now = createHashMap;
        {
            private _state = [_x, "opcom_state", ""] call ALiVE_fnc_HashGet;
            if (_state in ["attacking", "defending"] && {!([_x, "deleted", false] call ALiVE_fnc_HashGet)}) then {
                private _id = [_x, "objectiveID", ""] call ALiVE_fnc_HashGet;
                private _section = [_x, "section", []] call ALiVE_fnc_HashGet;
                if ((_section findIf { !isNil {_profilesById get _x} }) < 0) then {
                    if (_seen getOrDefault [_id, false]) then {
                        private _next = ["idle", "attack"] select (_state == "attacking");
                        if (_section isNotEqualTo []) then { [_logic, "setObjectiveSection", [_x, []]] call MAINCLASS };
                        [_x, "opcom_state", _next] call ALiVE_fnc_HashSet;
                        [_x, "tacom_state", "none"] call ALiVE_fnc_HashSet;
                        [_x, "opcom_orders", "none"] call ALiVE_fnc_HashSet;
                        ALiVE_frontDirty = true;
                        _result = _result + 1;
                        ["OPCOM %1: %2 was still %3 with none of its groups left, so it is %4 again", [_logic, "logName", [_logic, "side", ""] call ALiVE_fnc_HashGet] call ALiVE_fnc_HashGet,
                            _id, _state, _next] call ALiVE_fnc_dump;
                    } else {
                        _now set [_id, true];
                    };
                };
            };
        } forEach ([_logic, "objectives", []] call ALiVE_fnc_HashGet);
        [_logic, "emptyOrderSeen", _now] call ALiVE_fnc_HashSet;
    };

    // Stage Forward (#1236, arismagicgr: objectives 5 to 10 km on were attacked by groups setting out from the first
    // ones). The front is the held objective nearest an objective not yet held; held objectives within 1 km of that
    // distance are the forward ones. A group in reserve at a held objective more than 3 km further back than the front
    // is handed to a forward objective's reserve, as a reinforcement left at a drop point is (adoptDropIdle), so the
    // next attack, which takes the nearest groups, finds it there. Each rear objective keeps 1 group, a forward one
    // takes up to 1 per 100 m of its size (2 to 6), and at most 4 groups move a pass, the furthest back first.
    // Returns how many moved
    case "stageForward": {
        _result = 0;
        if (!isServer) exitWith {};

        private _GAP = 3000;    // how much further back than the front an objective must be to give up groups
        private _MAX = 4;       // groups moved a pass

        private _side = [_logic, "side", "EAST"] call ALiVE_fnc_HashGet;
        private _objectives = ([_logic, "objectives", []] call ALiVE_fnc_HashGet) select { !([_x, "deleted", false] call ALiVE_fnc_HashGet) };
        private _heldStates = ["reserve", "reserving", "defend", "defending", "idle"];
        private _held = _objectives select {
            ([_x, "opcom_state", ""] call ALiVE_fnc_HashGet) in _heldStates
            && {!([_x, "manualTask", false] call ALiVE_fnc_HashGet)}
            && {!(([_x, "objectiveType", ""] call ALiVE_fnc_HashGet) in ["internal"])}
        };
        private _open = (_objectives select { !(([_x, "opcom_state", ""] call ALiVE_fnc_HashGet) in _heldStates) }) apply { [_x, "center", [0,0,0]] call ALiVE_fnc_HashGet };
        if (count _held < 2 || {_open isEqualTo []}) exitWith {};

        // each held objective's distance to the nearest objective not yet held
        private _front = _held apply {
            private _c = [_x, "center", [0,0,0]] call ALiVE_fnc_HashGet;
            private _d = 1e10;
            { _d = _d min (_c distance2D _x) } forEach _open;
            _d
        };
        private _d0 = selectMin _front;

        private _profilesById = [ALiVE_ProfileHandler, "profilesById"] call ALiVE_fnc_hashGet;
        private _playerIDs = allPlayers apply { _x getVariable ["profileID", ""] };
        private _pending = ([_logic, "pendingorders", []] call ALiVE_fnc_HashGet) apply { _x select 1 };
        private _relief = [_logic, "reliefActive", createHashMap] call ALiVE_fnc_HashGet;
        if !(_relief isEqualType createHashMap) then { _relief = createHashMap };
        private _dugIn = [];
        { _dugIn append ([_x, "dugInMembers", []] call ALiVE_fnc_HashGet) } forEach _objectives;

        // the forward objectives and the room in each
        private _fwd = [];
        {
            if ((_front select _forEachIndex) <= _d0 + 1000) then {
                private _cap = 2 max (ceil (([_x, "size", 150] call ALiVE_fnc_HashGet) / 100)) min 6;
                private _room = _cap - count ([_x, "section", []] call ALiVE_fnc_HashGet);
                if (_room > 0) then { _fwd pushBack [_x, _room] };
            };
        } forEach _held;
        if (_fwd isEqualTo []) exitWith {};

        // the rear objectives in reserve, the furthest back first, and the groups each can spare
        private _rear = [];
        {
            if ((_front select _forEachIndex) > _d0 + _GAP && {([_x, "opcom_state", ""] call ALiVE_fnc_HashGet) in ["reserve", "reserving", "idle"]}) then {
                _rear pushBack [_front select _forEachIndex, _forEachIndex];
            };
        } forEach _held;
        if (_rear isEqualTo []) exitWith {};
        _rear sort false;

        private _moved = [];
        {
            if (count _moved >= _MAX) exitWith {};
            private _from = _held select (_x select 1);
            private _fromPos = [_from, "center", [0,0,0]] call ALiVE_fnc_HashGet;
            private _spare = ([_from, "section", []] call ALiVE_fnc_HashGet) select {
                private _p = _profilesById get _x;
                !isNil "_p" && {([_p, "type", ""] call ALiVE_fnc_HashGet) == "entity"}
                && {!(_x in _playerIDs)} && {!(_x in _pending)} && {!(_x in _dugIn)} && {!(_x in _relief)}
                && {!([_p, "busy", false] call ALiVE_fnc_HashGet)}
                && {!([_p, "isPlayer", false] call ALiVE_fnc_HashGet)}
                && {isNil "ALIVE_profileStationary" || {!([ALIVE_profileStationary, _x, false] call ALIVE_fnc_hashGet)}}
            };
            // 1 group stays to hold it; on Frontline, Rear Garrison groups
            private _stay = if (([_logic, "controltype", ""] call ALiVE_fnc_HashGet) == "frontline") then { [_logic, "frontRearKeep", 1] call ALiVE_fnc_HashGet } else { 1 };
            private _keep = (count ([_from, "section", []] call ALiVE_fnc_HashGet)) - _stay;
            {
                if (count _moved >= _MAX || {_keep <= 0}) exitWith {};
                private _id = _x;
                private _p = _profilesById get _id;
                private _at = [_p, "position", _fromPos] call ALiVE_fnc_HashGet;
                // the forward objective nearest the group with room, not across the sea
                private _choices = [];
                {
                    _x params ["_o", "_room"];
                    private _c = [_o, "center", [0,0,0]] call ALiVE_fnc_HashGet;
                    if (_room > 0 && {!([_at, _c] call ALiVE_fnc_crossesSea)}) then { _choices pushBack [_at distance2D _c, _forEachIndex] };
                } forEach _fwd;
                if (_choices isNotEqualTo []) then {
                    _choices sort true;
                    private _k = (_choices select 0) select 1;
                    private _to = (_fwd select _k) select 0;
                    private _toID = [_to, "objectiveID", ""] call ALiVE_fnc_HashGet;
                    private _toPos = [_to, "center", [0,0,0]] call ALiVE_fnc_HashGet;
                    // its reserve order at the rear ends here; the forward objective's takes over
                    [_p, "clearWaypoints"] call ALIVE_fnc_profileEntity;
                    [_p, "clearActiveCommands"] call ALIVE_fnc_profileEntity;
                    [_logic, "setObjectiveSection", [_to, ([_to, "section", []] call ALiVE_fnc_HashGet) + [_id]]] call MAINCLASS;
                    [_logic, "setSectionOrders", [_to, _toID, "reserve", [[_toPos, _id]]]] call MAINCLASS;
                    (_fwd select _k) set [1, ((_fwd select _k) select 1) - 1];
                    _keep = _keep - 1;
                    _moved pushBack [_id, [_from, "objectiveID", ""] call ALiVE_fnc_HashGet, _toID, round (_fromPos distance2D _toPos)];
                };
            } forEach _spare;
        } forEach _rear;

        _result = count _moved;
        if (_moved isNotEqualTo []) then {
            ["OPCOM %1 stage forward: %2 group(s) moved up to the front (%3 m from the nearest objective not held): %4",
                [_logic, "logName", _side] call ALiVE_fnc_HashGet, count _moved, round _d0, _moved apply { format ["%1 %2>%3 %4 m", _x select 0, _x select 1, _x select 2, _x select 3] }] call ALiVE_fnc_dump;
        };
    };

    // Reconstitute Groups (ashtray_by on Discord, 13 Nov). Every minute, a group holding or taking an objective that is
    // out of the fight and worn out hands its place to a fresh group of its own kind and pulls back to the rear to be
    // filled up. Worn: no loss for 5 minutes, no known enemy within 500 m and not in combat, and under half the most men
    // it has had, 2 men or fewer, or (spawned) most of its men out of ammunition. At most 2 a pass, and 15 minutes
    // between reliefs of one group. Players, reserves, Dug In posts, player and timed orders, groups on their way
    // somewhere, and groups in a call for help are left alone. No fresh group free means no relief.
    // The fresh group is a free one of the same kind, else one taken from a reserve objective that keeps at least one.
    // The rear is the nearest Logistics Hub of the side, else the commander's HQ, else the nearest reserve objective,
    // skipping any with a known enemy within 500 m, and one within 3 km before any further off (#1383). There an infantry group gets its missing men back from the Military
    // Logistics force pool (one point a man; free with an infinite pool) and a spawned one is rearmed. It goes back to
    // the commander once it is above half strength again; one that can't be filled up (a vehicle group, an empty pool,
    // no Military Logistics) stays there as a garrison.
    case "relieveWorn": {
        _result = [];
        if (!isServer) exitWith {};

        private _QUIET    = 300;   // seconds without a loss
        private _RANGE    = 500;   // no known enemy this close, to the group or to the rear it goes to
        private _COOLDOWN = 900;   // seconds between reliefs of one group
        private _RETRY    = 300;   // seconds before a worn group nobody could relieve is looked at again
        private _MAX      = 2;     // reliefs a pass
        private _AT_OBJ   = 500;   // how near its objective a group has to be to count as holding or taking it
        private _NEAR     = 3000;  // a place this near is taken before any further off, whatever it is

        private _state = [_logic, "reliefState", createHashMap] call ALiVE_fnc_HashGet;
        if !(_state isEqualType createHashMap) then { _state = createHashMap };
        [_logic, "reliefState", _state] call ALiVE_fnc_HashSet;
        // groups pulled back, to the one-off objective that holds them at the rear
        private _active = [_logic, "reliefActive", createHashMap] call ALiVE_fnc_HashGet;
        if !(_active isEqualType createHashMap) then { _active = createHashMap };
        [_logic, "reliefActive", _active] call ALiVE_fnc_HashSet;

        private _mySide      = [_logic, "side", "WEST"] call ALiVE_fnc_HashGet;
        private _factions    = [_logic, "factions", []] call ALiVE_fnc_HashGet;
        private _profilesById = [ALiVE_ProfileHandler, "profilesById"] call ALiVE_fnc_hashGet;
        private _playerIDs   = allPlayers apply { _x getVariable ["profileID", ""] };
        private _reserved    = [_logic, "ProfileIDsReserve", []] call ALiVE_fnc_HashGet;
        private _pending     = ([_logic, "pendingorders", []] call ALiVE_fnc_HashGet) apply { _x select 1 };
        private _assignment  = [_logic, "profileObjectiveAssignment", createHashMap] call ALiVE_fnc_HashGet;
        private _objectivesByID = [_logic, "objectivesByID", createHashMap] call ALiVE_fnc_HashGet;
        private _objectives  = ([_logic, "objectives", []] call ALiVE_fnc_HashGet) select { !([_x, "deleted", false] call ALiVE_fnc_HashGet) };
        private _poolNames   = ["infantry", "motorized", "mechanized", "armored"];
        private _pools       = [_logic, _poolNames] call ALiVE_fnc_hashGetMany;
        private _known       = ([_logic, "knownentities", []] call ALiVE_fnc_HashGet) select {
            !isNil "_x" && {_x isEqualType []} && {count _x > 1} && {(_x select 1) isEqualType []}
        };
        private _fnc_enemyNear = { params ["_p"]; (_known findIf { ((_x select 1) distance2D _p) < _RANGE }) >= 0 };

        // groups in a call for help, asking or answering, within the last 5 minutes
        private _helping = [];
        private _helpSent = [_logic, "helpSent", createHashMap] call ALiVE_fnc_HashGet;
        if (_helpSent isEqualType createHashMap) then {
            { if (time - ((_y param [2, -1e9])) < 300) then { _helping pushBack _x; _helping append (_y param [1, []]) } } forEach _helpSent;
        };
        private _dugIn = [];
        { _dugIn append ([_x, "dugInMembers", []] call ALiVE_fnc_HashGet) } forEach _objectives;

        // forget pulled-back groups that are gone, and their holding objective with them
        {
            if (isNil {_profilesById get _x}) then {
                if (!isNil {_objectivesByID get _y}) then { [_logic, "removeObjective", _y] call MAINCLASS };
                _active deleteAt _x;
            };
        } forEach +_active;

        private _fnc_kind = {
            params ["_id"];
            _pools findIf { !isNil "_x" && {_x isEqualType []} && {_id in _x} }
        };

        // where a pulled-back group goes: [position, what it is] or []
        private _fnc_rear = {
            params ["_profile", "_from", "_fromObjID"];
            private _picks = [];
            if (!isNil "ALIVE_ML_supplyNetwork") then {
                private _hubs = []; private _hqs = [];
                {
                    {
                        if (_x isEqualType [] && {count _x > 0} && {(_x select 0) isEqualType []}) then {
                            if ((_x param [3, ""]) isEqualTo "HUB") then { _hubs pushBack [_x select 0, "a logistics hub"] } else {
                                if (_x param [2, false]) then { _hqs pushBack [_x select 0, "the commander's HQ"] };
                            };
                        };
                    } forEach ([ALIVE_ML_supplyNetwork, _x, []] call ALIVE_fnc_hashGet);
                } forEach _factions;
                _picks append ([_hubs, [], { (_x select 0) distance2D _from }, "ASCEND"] call BIS_fnc_sortBy);
                _picks append _hqs;
            };
            private _rest = (_objectives select {
                ([_x, "opcom_state", ""] call ALiVE_fnc_HashGet) in ["reserve", "reserving", "idle"]
                && {([_x, "objectiveID", ""] call ALiVE_fnc_HashGet) != _fromObjID}
                && {!([_x, "manualTask", false] call ALiVE_fnc_HashGet)}
            }) apply { [[_x, "center", [0,0,0]] call ALiVE_fnc_HashGet, format ["reserve objective %1", [_x, "objectiveID", ""] call ALiVE_fnc_HashGet]] };
            _picks append ([_rest, [], { (_x select 0) distance2D _from }, "ASCEND"] call BIS_fnc_sortBy);
            private _fnc_safe = {
                params ["_p"];
                count _p > 1 && {!surfaceIsWater _p} && {(_p distance2D _from) > _RANGE} && {!([_p] call _fnc_enemyNear)}
                && {!([_logic, "seaBlocked", [_profile, _p]] call MAINCLASS)}
            };
            // the HQ used to come before any quiet objective, however far off it was: 6.8 km for one man on foot (#1383)
            private _i = _picks findIf { ((_x select 0) distance2D _from) <= _NEAR && {[_x select 0] call _fnc_safe} };
            if (_i < 0) then { _i = _picks findIf { ((_x select 0) distance2D _from) > _NEAR && {[_x select 0] call _fnc_safe} } };
            if (_i < 0) then { [] } else { _picks select _i }
        };

        // a group that is itself worn is never the fresh one
        private _fnc_fit = {
            params ["_fid"];
            private _fs = _state getOrDefault [_fid, []];
            private _fp = _profilesById get _fid;
            if (isNil "_fp") exitWith { false };
            private _n = [_fp, "unitCount", 0] call ALiVE_fnc_HashGet;
            private _m = (_fs param [0, _n]) max _n;
            _n >= _m * 0.5 && {_n > 2 || {_m <= 2}}
        };
        // a free group of this kind for the objective, else one from a reserve objective that keeps at least one
        private _fnc_fresh = {
            params ["_kind", "_objPos", "_objType", "_skip"];
            private _f = ([_logic, "NearestAvailableSection", [_objPos, 1, [_kind], _objType, true]] call MAINCLASS) param [0, ""];
            if (_f isEqualType "" && {_f != ""} && {!(_f in _skip)} && {[_f] call _fnc_fit}) exitWith { [_f, "free"] };
            private _pool = _pools select (_poolNames find _kind);
            if (isNil "_pool" || {!(_pool isEqualType [])}) exitWith { [] };
            private _best = []; private _bestD = 3000;
            {
                private _objID = [_x, "objectiveID", ""] call ALiVE_fnc_HashGet;
                private _section = [_x, "section", []] call ALiVE_fnc_HashGet;
                if (([_x, "opcom_state", ""] call ALiVE_fnc_HashGet) in ["reserve", "reserving", "idle"] && {count _section > 1}
                    && {!([_x, "manualTask", false] call ALiVE_fnc_HashGet)}) then {
                    {
                        private _p = _profilesById get _x;
                        if (!isNil "_p" && {_x in _pool} && {!(_x in _skip)} && {!(_x in _playerIDs)} && {!(_x in _pending)}
                            && {!(_x in _dugIn)} && {!([_p, "busy", false] call ALiVE_fnc_HashGet)} && {[_x] call _fnc_fit}) then {
                            private _d = ([_p, "position", [0,0,0]] call ALiVE_fnc_HashGet) distance2D _objPos;
                            if (_d < _bestD) then { _bestD = _d; _best = [_x, format ["from reserve objective %1", _objID]] };
                        };
                    } forEach _section;
                };
            } forEach _objectives;
            _best
        };

        private _relieved = 0;
        private _seen = createHashMap;
        private _ids = [];
        { _ids append ([ALiVE_ProfileHandler, "getProfilesByFaction", _x] call ALiVE_fnc_ProfileHandler) } forEach _factions;
        {
            private _id = _x;
            private _profile = _profilesById get _id;
            if (!isNil "_profile" && {([_profile, "type", ""] call ALiVE_fnc_HashGet) == "entity"} && {!(_id in _playerIDs)}) then {
                _seen set [_id, true];
                private _classes = +([_profile, "unitClasses", []] call ALiVE_fnc_HashGet);
                private _count = count _classes;
                // [most men it has had, its classes then, time of the last loss, time it was last looked at for relief]
                private _s = _state getOrDefault [_id, [_count, +_classes, -1e9, -1e9]];
                _s params ["_most", "_full", "_lostAt", "_triedAt", ["_last", _count]];
                if (_count < _last) then { _lostAt = time };
                if (_count > _most) then { _most = _count; _full = +_classes };
                _state set [_id, [_most, _full, _lostAt, _triedAt, _count]];

                private _kindIdx = [_id] call _fnc_kind;
                private _objID = _assignment getOrDefault [_id, ""];
                private _objective = if (_objID isEqualType "" && {_objID != ""}) then { _objectivesByID get _objID };

                if (_relieved < _MAX && {_count > 0} && {_kindIdx >= 0} && {!isNil "_objective"}
                    && {time - _lostAt > _QUIET} && {time - _triedAt > _COOLDOWN}
                    && {!(_id in _active)} && {!(_id in _reserved)} && {!(_id in _pending)} && {!(_id in _dugIn)} && {!(_id in _helping)}
                    && {!([_profile, "busy", false] call ALiVE_fnc_HashGet)}
                    && {!([_objective, "manualTask", false] call ALiVE_fnc_HashGet)}) then {

                    private _pos = [_profile, "position", [0,0,0]] call ALiVE_fnc_HashGet;
                    private _objPos = [_objective, "center", [0,0,0]] call ALiVE_fnc_HashGet;
                    private _spawned = _profile select 2 select 1;
                    private _g = _profile select 2 select 13;
                    private _units = if (_spawned && {_g isEqualType grpNull} && {!isNull _g}) then { (units _g) select { alive _x } } else { [] };

                    private _why = "";
                    if (_count < _most * 0.5) then { _why = format ["%1 of %2 men", _count, _most] } else {
                        if (_count <= 2 && {_most > 2}) then { _why = format ["%1 men left", _count] } else {
                            if (_units isNotEqualTo [] && {(({ !someAmmo _x } count _units) * 2) >= count _units}) then { _why = "low on ammunition" };
                        };
                    };

                    if (_why != "" && {(_pos distance2D _objPos) < _AT_OBJ} && {!([_pos] call _fnc_enemyNear)}
                        && {_units isEqualTo [] || {behaviour (leader _g) != "COMBAT"}}) then {
                        _state set [_id, [_most, _full, _lostAt, time - _COOLDOWN + _RETRY, _count]];
                        private _kind = _poolNames select _kindIdx;
                        private _rear = [_profile, _pos, _objID] call _fnc_rear;
                        private _fresh = if (_rear isEqualTo []) then { [] } else {
                            [_kind, _objPos, [_objective, "objectiveType", "MIL"] call ALiVE_fnc_HashGet, [_id] + (keys _active)] call _fnc_fresh
                        };
                        if (_rear isEqualTo [] || {_fresh isEqualTo []}) then {
                            private _reason = if (_rear isEqualTo []) then { "there is nowhere safe behind it to go" } else { format ["no fresh %1 group is free", _kind] };
                            ["OPCOM RELIEVE - %1: group %2 at objective %3 is worn (%4) but %5, so it stays",
                                _mySide, _id, _objID, _why, _reason] call ALiVE_fnc_dump;
                        } else {
                            _fresh params ["_freshID", "_freshFrom"];
                            _rear params ["_rearPos", "_rearWhat"];
                            _relieved = _relieved + 1;
                            _state set [_id, [_most, _full, _lostAt, time, _count]];

                            // the fresh group takes the worn one's place, with the order the objective is under
                            private _op = switch ([_objective, "opcom_state", ""] call ALiVE_fnc_HashGet) do {
                                case "attack"; case "attacking": { "capture" };
                                case "defend"; case "defending": { "defend" };
                                default { "reserve" };
                            };
                            private _section = [_objective, "section", []] call ALiVE_fnc_HashGet;
                            [_logic, "setObjectiveSection", [_objective, (_section - [_id]) + [_freshID]]] call MAINCLASS;
                            [_logic, "setSectionOrders", [_objective, _objID, _op, [[_objPos, _freshID]]]] call MAINCLASS;

                            // the worn group is held at the rear under a one-off objective, as a player's timed order is,
                            // so the commander leaves it alone on the way and while it is filled up
                            private _manualTaskSequence = ([_logic, "manualTaskSequence", 0] call ALiVE_fnc_HashGet) + 1;
                            private _mid = format ["%1_manual_%2", [_logic, "opcomID", "OPCOM"] call ALiVE_fnc_HashGet, _manualTaskSequence];
                            while { !isNil {_objectivesByID get _mid} } do {
                                _manualTaskSequence = _manualTaskSequence + 1;
                                _mid = format ["%1_manual_%2", [_logic, "opcomID", "OPCOM"] call ALiVE_fnc_HashGet, _manualTaskSequence];
                            };
                            [_logic, "manualTaskSequence", _manualTaskSequence] call ALiVE_fnc_HashSet;
                            private _hold = [_logic, "addObjective", [_mid, _rearPos, 100, "internal", 100, "internal"]] call MAINCLASS;
                            [_hold, "manualTask", true] call ALiVE_fnc_HashSet;
                            [_hold, "manualSince", time] call ALiVE_fnc_HashSet;
                            [_logic, "setObjectiveSection", [_hold, [_id]]] call MAINCLASS;
                            _active set [_id, _mid];

                            [_profile, "clearWaypoints"] call ALIVE_fnc_profileEntity;
                            [_profile, "clearActiveCommands"] call ALIVE_fnc_profileEntity;
                            private _dest = _rearPos getPos [20 + random 40, random 360];
                            [_profile, "addWaypoint", [_dest, 30, "MOVE", "NORMAL", 50, [], "NO CHANGE", "NO CHANGE", "AWARE"] call ALIVE_fnc_createProfileWaypoint] call ALIVE_fnc_profileEntity;
                            private _stay = [_dest, 0, "HOLD", "LIMITED", 30, [], "NO CHANGE", "YELLOW", "SAFE"] call ALIVE_fnc_createProfileWaypoint;
                            // never completes on its own: the group waits there until it is handed back
                            [_stay, "statements", ["false", ""]] call ALiVE_fnc_hashSet;
                            [_profile, "addWaypoint", _stay] call ALIVE_fnc_profileEntity;

                            ["OPCOM RELIEVE - %1: group %2 at objective %3 is worn (%4); %5 group %6 (%7) takes its place and it pulls back to %8, %9 m away",
                                _mySide, _id, _objID, _why, _kind, _freshID, _freshFrom, _rearWhat, round (_pos distance2D _rearPos)] call ALiVE_fnc_dump;
                            _result pushBack [_id, _freshID, _rearPos];

                            // 20 minutes to get there, or half as long again as the way takes it if that is more
                            private _speed = (((_profile select 2) param [22, []]) param [1, 4]) * ([ALIVE_profileSystem, "speedModifier", 1] call ALiVE_fnc_HashGet);
                            private _time = 1200 max (1.5 * (_pos distance2D _dest) / (_speed max 1));
                            [_logic, _id, _mid, _dest, _rearWhat, _kind, _time, _RANGE] spawn {
                                params ["_logic", "_id", "_mid", "_dest", "_rearWhat", "_kind", "_time", "_range"];
                                private _side = [_logic, "side", ""] call ALiVE_fnc_HashGet;
                                private _name = [_logic, "logName", format ["%1", _side]] call ALiVE_fnc_HashGet;
                                private _fnc_profile = { [ALIVE_profileHandler, "getProfile", _id] call ALIVE_fnc_profileHandler };
                                private _fnc_pos = { private _p = call _fnc_profile; if (isNil "_p") then { [0,0,0] } else { [_p, "position", [0,0,0]] call ALiVE_fnc_HashGet } };
                                private _fnc_spawned = { private _p = call _fnc_profile; !isNil "_p" && {_p select 2 select 1} };
                                // why there is nothing left to do, "" while there is: the group is gone, a player or a task
                                // holds it, or its order to go back is gone
                                private _fnc_ended = {
                                    private _p = call _fnc_profile;
                                    if (isNil "_p") exitWith { "it was lost" };
                                    if !(([_p, "busy", false] call ALiVE_fnc_HashGet) isEqualTo false) exitWith { "a player or a task has taken it over" };
                                    if ((([_logic, "profileObjectiveAssignment", createHashMap] call ALiVE_fnc_HashGet) getOrDefault [_id, ""]) isNotEqualTo _mid) exitWith { "it no longer has its order to go back" };
                                    ""
                                };
                                private _fnc_there = { ((call _fnc_pos) distance2D _dest) < 100 };
                                // at the rear, or out of time somewhere on the way with no known enemy near it
                                private _until = time + _time;
                                private _fnc_ready = {
                                    (call _fnc_there) || {
                                        time > _until && {
                                            private _at = call _fnc_pos;
                                            (([_logic, "knownentities", []] call ALiVE_fnc_HashGet) findIf {
                                                !isNil "_x" && {_x isEqualType []} && {count _x > 1} && {(_x select 1) isEqualType []} && {((_x select 1) distance2D _at) < _range}
                                            }) < 0
                                        }
                                    }
                                };
                                private _fnc_where = {
                                    private _at = call _fnc_pos;
                                    if (call _fnc_there) then { _rearWhat } else { format ["grid %1, %2 m short of %3", mapGridPosition _at, round (_at distance2D _dest), _rearWhat] }
                                };
                                // the last place it was seen, for the line about a lost group
                                private _last = "";
                                private _why = "";
                                private _fnc_over = {
                                    _why = call _fnc_ended;
                                    if (_why == "") then { _last = call _fnc_where };
                                    _why != ""
                                };
                                // one time through here for every way it can end early
                                private _fnc_close = {
                                    ["OPCOM RELIEVE - %1: group %2, last at %3, is not filled up: %4", _name, _id, _last, _why] call ALiVE_fnc_dump;
                                    ([_logic, "reliefActive", createHashMap] call ALiVE_fnc_HashGet) deleteAt _id;
                                    private _hold = ([_logic, "objectivesByID", createHashMap] call ALiVE_fnc_HashGet) get _mid;
                                    if (!isNil "_hold") then {
                                        // taken off its section first, so that removing the objective doesn't touch the group
                                        [_logic, "setObjectiveSection", [_hold, []]] call ALiVE_fnc_OPCOM;
                                        [_logic, "removeObjective", _mid] call ALiVE_fnc_OPCOM;
                                    };
                                };

                                waitUntil { sleep 10; (call _fnc_over) || {call _fnc_there} || {time > _until} };
                                if (_why != "") exitWith { call _fnc_close };
                                private _profile = call _fnc_profile;
                                if (isNil "_profile") exitWith { _why = "it was lost"; call _fnc_close };

                                // rearmed where it lives, which can be a headless client
                                private _g = _profile select 2 select 13;
                                if (_profile select 2 select 1 && {_g isEqualType grpNull} && {!isNull _g}) then {
                                    { [_x, 1] remoteExec ["setVehicleAmmo", _x] } forEach (((units _g) apply { vehicle _x }) arrayIntersect ((units _g) apply { vehicle _x }));
                                };
                                // filled up only while virtual, as men added to a spawned group would only appear when it
                                // next spawns; a spawned one is given up to 10 minutes to go virtual
                                private _wait = time + 600;
                                waitUntil { sleep 10; (call _fnc_over) || {!(call _fnc_spawned)} || {time > _wait} };
                                if (_why != "") exitWith { call _fnc_close };
                                _profile = call _fnc_profile;
                                if (isNil "_profile") exitWith { _why = "it was lost"; call _fnc_close };

                                // still spawned, and still short of men: it used to stay worn for good (#1383). Now it is filled
                                // up as soon as it is virtual, with no known enemy near it. A vehicle group can't be, so it isn't waited for
                                private _mostSoFar = (([_logic, "reliefState", createHashMap] call ALiVE_fnc_HashGet) getOrDefault [_id, []]) param [0, 0];
                                private _countSoFar = count ([_profile, "unitClasses", []] call ALiVE_fnc_HashGet);
                                private _short = !(_countSoFar > _mostSoFar * 0.5 && {_countSoFar > 2 || {_mostSoFar <= 2}})
                                    && {([_profile, "vehiclesInCommandOf", []] call ALiVE_fnc_HashGet) isEqualTo []};
                                if (_profile select 2 select 1 && _short) then {
                                    ["OPCOM RELIEVE - %1: group %2 at %3 has %4 of %5 men and has to wait until no player is near it",
                                        _name, _id, call _fnc_where, _countSoFar, _mostSoFar] call ALiVE_fnc_dump;
                                };
                                if (_short) then {
                                    waitUntil { sleep 10; (call _fnc_over) || {!(call _fnc_spawned) && {call _fnc_ready}} };
                                    _profile = call _fnc_profile;
                                };
                                if (_why == "" && {isNil "_profile"}) then { _why = "it was lost" };
                                if (_why != "") exitWith { call _fnc_close };
                                _rearWhat = call _fnc_where;

                                private _st = ([_logic, "reliefState", createHashMap] call ALiVE_fnc_HashGet) getOrDefault [_id, []];
                                private _most = _st param [0, 0];
                                private _full = _st param [1, []];
                                private _classes = [_profile, "unitClasses", []] call ALiVE_fnc_HashGet;
                                private _added = 0;
                                private _note = "";
                                // a short one has just waited for this; one short of a few men only is not filled up beside an enemy
                                private _clear = _short || {call _fnc_ready};
                                if (_clear && {!(_profile select 2 select 1)} && {count _classes < _most} && {([_profile, "vehiclesInCommandOf", []] call ALiVE_fnc_HashGet) isEqualTo []}) then {
                                    // the men it is missing, by class, from what it had at its strongest
                                    private _have = +_classes;
                                    private _need = [];
                                    { private _i = _have find _x; if (_i < 0) then { _need pushBack _x } else { _have deleteAt _i } } forEach _full;
                                    private _faction = [_profile, "faction", ""] call ALiVE_fnc_HashGet;
                                    // the Military Logistics module that pays for this faction, and what it has
                                    private _moduleID = "";
                                    private _module = objNull;
                                    if (!isNil "ALIVE_MLGlobalRegistry" && {!isNil "ALIVE_globalForcePool"}) then {
                                        private _modules = [ALIVE_MLGlobalRegistry, "modules"] call ALIVE_fnc_hashGet;
                                        {
                                            private _m = [_modules, _x] call ALIVE_fnc_hashGet;
                                            if (!isNil "_m" && {_m isEqualType objNull} && {!isNull _m}
                                                && {((_m getVariable ["factions", []]) findIf { _x isEqualType [] && {_faction in (_x param [1, []])} }) >= 0}) then {
                                                if (_moduleID == "") then { _moduleID = _x; _module = _m };
                                            };
                                        } forEach (_modules select 1);
                                    };
                                    if (_moduleID == "") then { _note = "no Military Logistics module pays for its faction" } else {
                                        private _infinite = (parseNumber format ["%1", [_module, "forcePool"] call ALIVE_fnc_ML]) == 100000;
                                        private _pool = [ALIVE_globalForcePool, _faction, 0] call ALIVE_fnc_hashGet;
                                        if (_pool isEqualType "") then { _pool = parseNumber _pool };
                                        private _n = if (_infinite) then { count _need } else { (count _need) min (floor (_pool max 0)) };
                                        private _at = [_profile, "position", [0,0,0]] call ALiVE_fnc_HashGet;
                                        for "_i" from 0 to (_n - 1) do { [_profile, "addUnit", [_need select _i, _at, 0, "PRIVATE"]] call ALIVE_fnc_profileEntity };
                                        _added = _n;
                                        if (_n > 0 && {!_infinite}) then {
                                            [ALIVE_MLGlobalRegistry, "updateGlobalForcePool", [_moduleID, _pool - _n]] call ALIVE_fnc_MLGlobalRegistry;
                                        };
                                        if (_n < count _need) then { _note = format ["the %1 force pool had %2 left", _faction, _pool] };
                                    };
                                } else {
                                    if (count _classes < _most) then {
                                        _note = if (_profile select 2 select 1) then { "it was still spawned" } else { if (!_clear) then { "a known enemy is near it" } else { format ["a %1 group can't take men without seats", _kind] } };
                                    };
                                };
                                private _count = count ([_profile, "unitClasses", []] call ALiVE_fnc_HashGet);
                                if (_count > _most * 0.5 && {_count > 2 || {_most <= 2}}) then {
                                    // fit again: handed back to the commander, as a player's timed order is
                                    [_profile, "clearWaypoints"] call ALIVE_fnc_profileEntity;
                                    [_profile, "clearActiveCommands"] call ALIVE_fnc_profileEntity;
                                    ([_logic, "reliefActive", createHashMap] call ALiVE_fnc_HashGet) deleteAt _id;
                                    [_logic, "removeObjective", _mid] call ALiVE_fnc_OPCOM;
                                    ["OPCOM RELIEVE - %1: group %2 at %3 is back to %4 of %5 men (%6 added) and is free for the commander again",
                                        ([_logic, "logName", format ["%1", _side]] call ALiVE_fnc_HashGet), _id, _rearWhat, _count, _most, _added] call ALiVE_fnc_dump;
                                } else {
                                    ["OPCOM RELIEVE - %1: group %2 at %3 has %4 of %5 men (%6 added; %7) and stays there as a garrison",
                                        ([_logic, "logName", format ["%1", _side]] call ALiVE_fnc_HashGet), _id, _rearWhat, _count, _most, _added, _note] call ALiVE_fnc_dump;
                                };
                            };
                        };
                    };
                };
            };
        } forEach _ids;

        // forget groups that no longer exist, so the map doesn't grow for the life of the mission
        { if !(_x in _seen) then { _state deleteAt _x } } forEach (keys _state);
    };

    ///////////////////////////////////////////////////
    // Creates a new waypoint for the profile to move to the passed position
    // Sets var on TACOM to signal completion once WP is reached
    ///////////////////////////////////////////////////

    case "setorders";
    case "setOrders": {
        _args params ["_pos","_profileID","_objectiveID","_orders"];

        private _profileWaypoints = [_logic,"setSectionOrders",
            [
                [],
                _objectiveID,
                _orders,
                [[_pos,_profileID]]
            ]] call MAINCLASS;
        _result = _profileWaypoints param [0,[]];
    };

    case "setSectionOrders": {
        _args params ["_targetObjective","_objectiveID","_orders","_orderBatch",["_orderID",-1]];

        if (_orderBatch isEqualTo []) exitWith {
            _result = [];
        };

        private _TACOM_FSM = [_logic,"TACOM_FSM"] call ALiVE_fnc_HashGet;

        // defensive guard, not required under correct operation
        // if a profile was given multiple orders, select the last order
        private _ordersByProfileID = createHashMap;
        {
            _ordersByProfileID set [_x select 1, _x];
        } forEach _orderBatch;
        _orderBatch = values _ordersByProfileID;
        // TACOM supplies the objective after PREPARE_ORDERS has already updated
        // its section through setObjectiveSection. Legacy setorders callers do
        // not supply it, so retain defensive assignment reconciliation for them.
        if (_targetObjective isEqualTo []) then {
            private _objectivesByID = [_logic,"objectivesByID"] call ALiVE_fnc_HashGet;
            _targetObjective = _objectivesByID get _objectiveID;

            if !(isNil "_targetObjective") then {
                private _section = [_targetObjective,"section",[]] call ALiVE_fnc_HashGet;
                [_logic,"setObjectiveSection", [_targetObjective,_section]] call MAINCLASS;
            };
        };

        // A group picked for an objective may since be on the far side of the sea from its point (it moved, or the
        // point is set off the objective), and a virtual group walks or drives straight there. It gets no order
        // and leaves the objective's section, so another group can be picked
        private _profilesByIDSea = [ALiVE_profileHandler,"profilesById"] call ALiVE_fnc_hashGet;
        // unless there is a way round by land: then it goes by points on that way (#1375). A group already given the
        // objective goes however long the way is, as it may have come some way towards it since. Its own point is moved
        // to the objective's side of the water: scouting, 500 m short on the last leg
        private _roundLegs = createHashMap;
        if (!isNil "_targetObjective" && {_targetObjective isNotEqualTo []} && {!isNil "ALiVE_pathfinder"} && {[ALiVE_profileSystem,"pathfinding",false] call ALiVE_fnc_hashGet}) then {
            private _centre = +([_targetObjective,"center",[0,0,0]] call ALiVE_fnc_HashGet);
            {
                _x params ["_to","_profileID"];
                private _p = _profilesByIDSea get _profileID;
                if (!isNil "_p" && {[_logic,"seaBlocked",[_p, _centre]] call MAINCLASS || {[_logic,"seaBlocked",[_p, _to]] call MAINCLASS}}) then {
                    private _from = [_p,"position",_centre] call ALiVE_fnc_HashGet;
                    private _onFoot = ([_p,"vehiclesInCommandOf",[]] call ALiVE_fnc_hashGet) isEqualTo [] && {([_p,"vehiclesInCargoOf",[]] call ALiVE_fnc_hashGet) isEqualTo []};
                    private _points = if (surfaceIsWater _from) then { [] } else { [ALiVE_pathfinder,"landWayPoints",[_from,_centre,_onFoot]] call ALiVE_fnc_pathfinder };
                    if (_points isNotEqualTo []) then {
                        _roundLegs set [_profileID, _points];
                        private _last = _points select -1;
                        if (_orders == "recon") then {
                            _to = _centre getPos [500 min (_last distance2D _centre), _centre getDir _last];
                            if (surfaceIsWater _to) then { _to = +_last };
                        } else {
                            if ((([_to, _centre] call ALiVE_fnc_pathfinderCheckCoastTravelForWater) select 1) > 30) then { _to = _centre };
                        };
                        _x set [0, [_to select 0, _to select 1, 0]];
                    };
                };
            } forEach _orderBatch;
        };
        private _wet = (_orderBatch select {
            private _p = _profilesByIDSea get (_x select 1);
            !isNil "_p" && {!((_x select 1) in _roundLegs)} && {[_logic,"seaBlocked",[_p, _x select 0]] call MAINCLASS}
        }) apply { _x select 1 };
        if (_wet isNotEqualTo []) then {
            _orderBatch = _orderBatch select { !((_x select 1) in _wet) };
            if (!isNil "_targetObjective" && {_targetObjective isNotEqualTo []}) then {
                [_logic,"setObjectiveSection", [_targetObjective, ([_targetObjective,"section",[]] call ALiVE_fnc_HashGet) - _wet]] call MAINCLASS;
            };
            ["OPCOM %1 - %2 not sent to objective %3: the way there crosses the sea", [_logic, "logName", [_logic,"side",""] call ALiVE_fnc_HashGet] call ALiVE_fnc_HashGet, _wet, _objectiveID] call ALiVE_fnc_dump;
        };
        if (_orderBatch isEqualTo []) exitWith { _result = [] };

        private _pendingOrders = [_logic,"pendingorders",[]] call ALiVE_fnc_HashGet;
        {
            if !(isNil {_ordersByProfileID get (_x select 1)}) then {
                _pendingOrders deleteAt _forEachIndex;
            };
        } forEachReversed _pendingOrders;

        private _profilesByID = [ALiVE_profileHandler,"profilesById"] call ALiVE_fnc_hashGet;
        private _profileWaypoints = [];

        // Flanking Attacks (A. Ares on Discord, 24 Oct). A capture where recon found defenders, by three or more
        // ground groups, is split. One group holds: the heaviest (armour, then mechanised, motorised, infantry),
        // nearest the objective. It moves to a point 300 m short on its own line, waits there for the others and then
        // closes in with them, so it never charges in alone. Its line is the main approach. Every other group within 60
        // degrees of that line swings round on the side it stands on: a point 500 m out at 45 degrees off the line,
        // then one 400 m out at 90 degrees, then the objective. One standing further round already flanks and goes
        // straight in. A point that falls in water, or too near or far from the objective, drops that group's swing.
        // Asymmetric commanders send single groups, so never flank. A group on its swing has more waypoints than a
        // quick reaction call takes, so it isn't sent to help elsewhere until the capture is over.
        private _supportID = "";
        private _supportHold = [];
        // a group going round by land has its points already, and never flanks
        private _legs = _roundLegs;
        if ([_logic,"flanking",false] call ALiVE_fnc_HashGet && {_orders == "capture"} && {!isNil "_targetObjective"} && {_targetObjective isNotEqualTo []}
            && {([_targetObjective,"danger",-1] call ALiVE_fnc_HashGet) > 0}
            && {([_logic,"controltype",""] call ALiVE_fnc_HashGet) != "asymmetric"}) then {
            private _air = [_logic,"air",[]] call ALiVE_fnc_HashGet;
            private _ground = (_orderBatch apply { _x select 1 }) select { !(_x in _air) && {!(_x in _roundLegs)} && {!isNil {_profilesByID get _x}} };
            if (count _ground < 3) exitWith {};
            private _center = [_targetObjective,"center",[0,0,0]] call ALiVE_fnc_HashGet;
            private _posOf = { [_profilesByID get _this,"position",_center] call ALiVE_fnc_HashGet };
            {
                private _pool = _ground arrayIntersect ([_logic,_x,[]] call ALiVE_fnc_HashGet);
                if (_pool isNotEqualTo []) exitWith {
                    _pool = [_pool, [], { (_x call _posOf) distance2D _center }, "ASCEND"] call BIS_fnc_sortBy;
                    _supportID = _pool select 0;
                };
            } forEach ["armored","mechanized","motorized","infantry"];
            if (_supportID == "") then { _supportID = _ground select 0 };
            private _supportPos = _supportID call _posOf;
            private _approach = _center getDir _supportPos;
            _supportHold = if ((_supportPos distance2D _center) <= 300) then { +_supportPos } else { _center getPos [300, _approach] };
            if (surfaceIsWater _supportHold) then { _supportHold = +_supportPos };
            private _fnc_point = {
                params ["_dist","_dir"];
                private _p = _center getPos [_dist, _dir];
                if (surfaceIsWater _p) then { _p = [_p, 0, 150, 5, 0, 0.5, 0, [], [_p, _p]] call BIS_fnc_findSafePos };
                if (surfaceIsWater _p || {(_p distance2D _center) < 200} || {(_p distance2D _center) > 600}) then { [] } else { [_p select 0, _p select 1, 0] }
            };
            private _left = 0;
            private _right = 0;
            {
                if (_x != _supportID) then {
                    private _off = (((_center getDir (_x call _posOf)) - _approach) + 540) mod 360 - 180;
                    if (abs _off <= 60) then {
                        private _side = if (_off < 0 || {_off == 0 && {random 1 < 0.5}}) then { -1 } else { 1 };
                        private _arc = [500, _approach + 45 * _side] call _fnc_point;
                        private _flank = [400, _approach + 90 * _side] call _fnc_point;
                        if (_arc isNotEqualTo [] && {_flank isNotEqualTo []}) then {
                            _legs set [_x, [_arc, _flank]];
                            if (_side < 0) then { _left = _left + 1 } else { _right = _right + 1 };
                        };
                    };
                };
            } forEach _ground;
            ["OPCOM %1 - flanking attack on objective %2: %3 holds %4 m out, %5 swing left, %6 right, %7 straight in", [_logic,"side",""] call ALiVE_fnc_HashGet,
                _objectiveID, _supportID, round (_supportHold distance2D _center), _left, _right, count _ground - 1 - _left - _right] call ALiVE_fnc_dump;
        };
        // the length of a group's way in: its own position, its swing points, the objective
        private _fnc_pathLength = {
            params ["_from","_profileID","_to"];
            private _pts = [_from] + (_legs getOrDefault [_profileID, []]) + [_to];
            private _len = 0;
            for "_i" from 1 to (count _pts - 1) do { _len = _len + ((_pts select (_i - 1)) distance2D (_pts select _i)) };
            _len
        };

        // Coordinated Attacks (#207). The groups of an attack set off at once at their own speed, so the
        // armour reached the objective minutes before the infantry. Each ground group's time to its point is
        // estimated from the straight distance and its normal speed (a vehicle's by 1.3, for the roads it keeps
        // to), and a group that would arrive 20 s or more before the slowest waits where it is for the difference
        // (at most 15 minutes) before setting off. Only the two legs of an attack: the move to the points round
        // the objective, and the capture from there. Aircraft are left as they were: held, a spawned helicopter
        // would take off and hover where it stood.
        private _delays = createHashMap;
        if ([_logic,"arriveTogether",false] call ALiVE_fnc_HashGet && {_orders in ["recon","capture"]} && {count _orderBatch > 1}) then {
            private _air = [_logic,"air",[]] call ALiVE_fnc_HashGet;
            private _foot = [_logic,"infantry",[]] call ALiVE_fnc_HashGet;
            private _etas = [];
            {
                _x params ["_pos","_profileID"];
                private _profile = _profilesByID get _profileID;
                // the group that holds waits for the others anyway (Flanking Attacks)
                if (!isNil "_profile" && {!(_profileID in _air)} && {_profileID != _supportID}) then {
                    private _speed = (([_profile,"speedPerSecond",[1,1,1]] call ALiVE_fnc_HashGet) param [1, 1]) max 0.5;
                    private _eta = ([[_profile,"position",_pos] call ALiVE_fnc_HashGet, _profileID, _pos] call _fnc_pathLength) / _speed;
                    if !(_profileID in _foot) then { _eta = _eta * 1.3 };
                    _etas pushBack [_profileID, _eta];
                };
            } forEach _orderBatch;
            if (_etas isNotEqualTo []) then {
                private _slowest = selectMax (_etas apply { _x select 1 });
                {
                    _x params ["_profileID","_eta"];
                    private _wait = (_slowest - _eta) min 900;
                    if (_wait >= 20) then { _delays set [_profileID, _wait] };
                } forEach _etas;
            };
        };
        // Preparation Fire (#207). The assault on an objective where recon found the enemy is preceded by a call
        // for fire on its defenders: the group nearest its centre, weighted by the others within 200 m of it, as
        // the commander's contact reports ask, and with an Air Component Commander a CAS request on it too, which
        // the Air Commander decides. The artillery module decides whether a battery answers (range,
        // rounds, cooldown, its friendly check). Its check is made once, before a ranging round and the volley, so
        // the assault holds where it stands for 150 s first, by the same wait as Coordinated Attacks, rather
        // than closing on the target under its own guns. Not asked with a friendly group already within 250 m of
        // the target (the section on the objective as the order is issued again), nor more than once per
        // objective in 15 minutes.
        private _prepHold = 0;
        if ([_logic,"prepFire",false] call ALiVE_fnc_HashGet && {_orders == "capture"} && {!isNil "_targetObjective"} && {_targetObjective isNotEqualTo []}
            && {([_targetObjective,"danger",-1] call ALiVE_fnc_HashGet) > 0}
            && {time - ([_targetObjective,"prepFireAt",-1e9] call ALiVE_fnc_HashGet) > 900}
            && {(_orderBatch findIf { !isNil {_profilesByID get (_x select 1)} }) > -1}
            && {["ALiVE_mil_artillery"] call ALiVE_fnc_IsModuleAvailable || {["ALiVE_mil_ATO"] call ALiVE_fnc_IsModuleAvailable}}) then {
            private _center = [_targetObjective,"center",[0,0,0]] call ALiVE_fnc_HashGet;
            private _sidesEnemy = [_logic,"sidesenemy",[]] call ALiVE_fnc_HashGet;
            private _defenders = [];
            // Battlefield Recon: the guns fire on where the side has seen the enemy there in the last 10 minutes, the
            // newer of the objective's intel and the commander's own sightings, not on what is there unseen
            private _intelPF = [_targetObjective, "intel"] call ALiVE_fnc_HashGet;
            if (!isNil "_intelPF" && {[_logic, "intelCycle", false] call ALiVE_fnc_HashGet}) then {
                private _seenPF = [_logic, "knownSeen"] call ALiVE_fnc_HashGet;
                private _cands = (_intelPF select 4) apply { [_x select 0, _x select 1, _x select 2] };
                if (!isNil "_seenPF") then {
                    { if ((_x find "report_") != 0 && {time - (_y select 1) <= 600} && {((_y select 0) distance2D _center) < 250}) then { _cands pushBack [_x, _y select 0, _y select 1] } } forEach _seenPF;
                };
                {
                    _x params ["_cid", "_cpos", "_ctime"];
                    private _k = if (isNil "_seenPF") then { nil } else { _seenPF get _cid };
                    if (!isNil "_k" && {(_k select 1) > _ctime}) then { _cpos = _k select 0; _ctime = _k select 1 };
                    if (time - _ctime <= 600 && {(_cpos distance2D _center) < 250} && {(_defenders findIf { (_x select 0) == _cid }) < 0}
                        && {!isNil {[ALiVE_ProfileHandler, "getProfile", _cid] call ALiVE_fnc_ProfileHandler}}) then { _defenders pushBack [_cid, _cpos] };
                } forEach _cands;
                if (_defenders isEqualTo []) then {
                    ["[OPCOM INTEL] %1 %2: no preparation fire, nobody seen there in the last 10 minutes", [_logic, "logName", [_logic,"side",""] call ALiVE_fnc_HashGet] call ALiVE_fnc_HashGet, _objectiveID] call ALiVE_fnc_dump;
                };
            } else {
                _defenders = ([_logic,"findProfilesNearPosition",[_center,_sidesEnemy,false]] call MAINCLASS) select { ((_x select 1) distance2D _center) < 250 };
            };
            if (_defenders isEqualTo []) exitWith {};
            _defenders = [_defenders, [], { (_x select 1) distance2D _center }, "ASCEND"] call BIS_fnc_sortBy;
            (_defenders select 0) params ["_targetID","_targetPos"];
            private _side = [_logic,"side","EAST"] call ALiVE_fnc_HashGet;
            private _ownSides = ([_logic,"sidesfriendly",[]] call ALiVE_fnc_HashGet) + [_side];
            if (([_targetPos, 250, [_ownSides,"entity"]] call ALIVE_fnc_getNearProfiles) isNotEqualTo []) exitWith {};
            private _contacts = { ((_x select 1) distance2D _targetPos) < 200 } count _defenders;
            private _factions = [_logic,"factions",[]] call ALiVE_fnc_HashGet;
            private _asym = ([_logic,"controltype",""] call ALiVE_fnc_HashGet) == "asymmetric";
            [_targetObjective,"prepFireAt",time] call ALiVE_fnc_HashSet;
            private _asked = [];
            if (["ALiVE_mil_artillery"] call ALiVE_fnc_IsModuleAvailable) then {
                private _event = ['ARTY_REQUEST', [_targetID, _targetPos, _contacts, [_side] call ALiVE_fnc_sideTextToObject, _factions param [0, ""], _asym],"OPCOM"] call ALIVE_fnc_event;
                [ALIVE_eventLog,"addEvent", _event] call ALIVE_fnc_eventLog;
                _asked pushBack "artillery";
            };
            // and CAS from the Air Commander (arismagicgr, #1169): the ground commander only asks, the same request its
            // defence and its answer to enemy armour send (attackEntity); the Air Commander decides whether to fly it
            if (["ALiVE_mil_ATO"] call ALiVE_fnc_IsModuleAvailable) then {
                private _casArgs = ["RED", 200, "FULL", 0.1, 0.1, 2000, 10, [_targetID]];
                private _event = ['ATO_REQUEST', ["CAS", [_side] call ALiVE_fnc_sideTextToObject, _factions param [0, ""], _targetPos, _casArgs],"OPCOM"] call ALIVE_fnc_event;
                [ALIVE_eventLog,"addEvent", _event] call ALIVE_fnc_eventLog;
                _asked pushBack "CAS";
            };
            _prepHold = 150;
            ["OPCOM %1 - preparation fire asked (%7) on objective %2: %3 contact(s) at the nearest defenders (%6), %4 m from its centre; the assault holds %5 s", _side, _objectiveID,
                _contacts, round (_targetPos distance2D _center), _prepHold, _targetID, _asked joinString " and "] call ALiVE_fnc_dump;
        };
        // aircraft don't hold (a spawned helicopter would take off and hover)
        private _airIDs = [_logic,"air",[]] call ALiVE_fnc_HashGet;
        private _issuedAt = time;
        private _dismount = [_logic,"dismount",false] call ALiVE_fnc_HashGet;
        private _debug = [_logic,"debug",false] call ALiVE_fnc_HashGet;

        // Flanking Attacks: the holding group goes in once the last group swinging round should be at its side
        private _supportRelease = 0;
        if (_supportID != "") then {
            private _foot = [_logic,"infantry",[]] call ALiVE_fnc_HashGet;
            private _center = [_targetObjective,"center",[0,0,0]] call ALiVE_fnc_HashGet;
            {
                private _profile = _profilesByID get _x;
                private _speed = (([_profile,"speedPerSecond",[1,1,1]] call ALiVE_fnc_HashGet) param [1, 1]) max 0.5;
                // to its flank point: the last leg in is about as long as the holding group's own
                private _pts = [[_profile,"position",_center] call ALiVE_fnc_HashGet] + (_legs get _x);
                private _len = 0;
                for "_i" from 1 to (count _pts - 1) do { _len = _len + ((_pts select (_i - 1)) distance2D (_pts select _i)) };
                private _eta = (_len / _speed) * ([1.3, 1] select (_x in _foot));
                _supportRelease = _supportRelease max ((_delays getOrDefault [_x, 0]) + _eta);
            } forEach (keys _legs);
            _supportRelease = (_supportRelease + _prepHold) min 1200;
        };

        {
            _x params ["_pos","_profileID"];
            private _profile = _profilesByID get _profileID;

            if !(isNil "_profile") then {
                // Mech Inf Dismount: passengers on foot from an earlier dismount get back in for an order
                // further off than the dismount distance; nearer, they walk
                private _mounted = _dismount && {!(_profileID in _airIDs)};
                if (_mounted && {(([_profile,"position",_pos] call ALiVE_fnc_HashGet) distance2D _pos) > 300}) then {
                    [[], "remountSection", [_profile, _debug]] call MAINCLASS;
                };
                [_profile,"clearWaypoints"] call ALIVE_fnc_profileEntity;
                [_profile,"clearActiveCommands"] call ALIVE_fnc_profileEntity;

                private _profileWaypoint = [_pos,15] call ALIVE_fnc_createProfileWaypoint;
                private _message = ["completed",[_profileID,_objectiveID,_orders]];
                private _statements = format ["[{private _queue = %1 getFSMVariable [""_TACOM_QUEUE"",[]]; _queue pushBack %2; %1 setFSMVariable [""_TACOM_QUEUE"",_queue];}, [], 1 + (random 9)] call CBA_fnc_waitAndExecute",_TACOM_FSM,_message];
                [_profileWaypoint, [
                    ["statements",["true",_statements]],
                    ["behaviour","AWARE"],
                    ["speed","NORMAL"]
                ]] call ALiVE_fnc_hashSetMany;

                private _wait = (_delays getOrDefault [_profileID, 0]) + ([_prepHold, 0] select (_profileID in _airIDs));
                if (_wait > 0) then {
                    // a waypoint where the group stands that completes only once the wait is over, then the order
                    // itself. It keeps the group on a waypoint meanwhile (the sweep of finished orders would
                    // otherwise hand it back) and needs nothing to release it, so an order reset or replaced
                    // meanwhile can't leave the group stuck. Time starts again after a saved game is loaded, so
                    // an earlier time than the order's means a reload, and the group goes at once.
                    private _here = +([_profile,"position",_pos] call ALiVE_fnc_HashGet);
                    private _waitPoint = [_here,0,"MOVE","NORMAL",0,[],"NO CHANGE","NO CHANGE","AWARE"] call ALIVE_fnc_createProfileWaypoint;
                    [_waitPoint,"statements",[format ["time > %1 || {time < %2}", _issuedAt + _wait, _issuedAt], ""]] call ALiVE_fnc_hashSet;
                    [_profile,"addWaypoint",_waitPoint] call ALIVE_fnc_profileEntity;
                };
                // Flanking Attacks: the swing round the side, or the holding group's stop short of the objective and its
                // wait there for the others (the same wait as above)
                {
                    [_profile,"addWaypoint",[_x,0,"MOVE","NORMAL",30,[],"NO CHANGE","NO CHANGE","AWARE"] call ALIVE_fnc_createProfileWaypoint] call ALIVE_fnc_profileEntity;
                } forEach (_legs getOrDefault [_profileID, []]);
                if (_profileID == _supportID) then {
                    [_profile,"addWaypoint",[_supportHold,0,"MOVE","NORMAL",30,[],"NO CHANGE","NO CHANGE","AWARE"] call ALIVE_fnc_createProfileWaypoint] call ALIVE_fnc_profileEntity;
                    if (_supportRelease > 0) then {
                        private _holdPoint = [_supportHold,0,"MOVE","NORMAL",0,[],"NO CHANGE","NO CHANGE","AWARE"] call ALIVE_fnc_createProfileWaypoint;
                        [_holdPoint,"statements",[format ["time > %1 || {time < %2}", _issuedAt + _supportRelease, _issuedAt], ""]] call ALiVE_fnc_hashSet;
                        [_profile,"addWaypoint",_holdPoint] call ALIVE_fnc_profileEntity;
                    };
                };
                // Mech Inf Dismount: on a capture, a group with passengers in a land vehicle it drives stops
                // 150-300 m short on its way in (where it already is, if nearer) and they get out there; the group
                // then goes on with the men on foot. The waypoint's statement does it, spawned or virtual
                if (_mounted && {_orders == "capture"}) then {
                    private _pass = false;
                    {
                        private _vp = _profilesByID get _x;
                        if (!isNil "_vp" && {(_vp select 2 select 11) isKindOf "LandVehicle"}) then {
                            private _seats = ([_profile select 2 select 7, _x, []] call ALiVE_fnc_HashGet) param [2, []];
                            if (((_seats param [4, []]) + (_seats param [5, []])) isNotEqualTo []) exitWith { _pass = true };
                        };
                    } forEach (_profile select 2 select 8);
                    if (!_pass) exitWith {};
                    private _legsHere = _legs getOrDefault [_profileID, []];
                    private _from = switch (true) do {
                        case (_profileID == _supportID): { _supportHold };
                        case (_legsHere isNotEqualTo []): { _legsHere select (count _legsHere - 1) };
                        default { [_profile,"position",_pos] call ALiVE_fnc_HashGet };
                    };
                    private _short = 150 + random 150;
                    private _stop = if ((_from distance2D _pos) <= _short) then { +_from } else { _pos getPos [_short, _pos getDir _from] };
                    if (surfaceIsWater _stop) then { _stop = [_stop, 0, 100, 5, 0, 0.5, 0, [], [_stop, _stop]] call BIS_fnc_findSafePos };
                    if (surfaceIsWater _stop) exitWith {};
                    private _stopPoint = [[_stop select 0, _stop select 1, 0],0,"MOVE","NORMAL",30,[],"NO CHANGE","NO CHANGE","AWARE"] call ALIVE_fnc_createProfileWaypoint;
                    // run on the server: a waypoint statement of a group on a headless client is run there
                    [_stopPoint,"statements",["true", format ["if (isServer) then {[[],""dismountSection"",[""%1"",%2]] call ALiVE_fnc_OPCOM} else {[[],""dismountSection"",[""%1"",%2]] remoteExecCall [""ALiVE_fnc_OPCOM"",2]}", _profileID, _debug]]] call ALiVE_fnc_hashSet;
                    [_profile,"addWaypoint",_stopPoint] call ALIVE_fnc_profileEntity;
                };
                [_profile,"addWaypoint",_profileWaypoint] call ALIVE_fnc_profileEntity;
                // Integrate: the kind of order, so LAMBS can fight it the right way once the group is there
                ["order", [_profileID, _orders, _pos, _objectiveID, -1]] call ALiVE_fnc_lambs;
                _pendingOrders pushBack [_pos,_profileID,_objectiveID,_issuedAt,_orderID];
                _profileWaypoints pushBack _profileWaypoint;
            };
        } forEach _orderBatch;

        // Report Mission Critical Events: with Coordinated Attacks, the side hears when the last held group of the assault sets
        // off, if that group still has this order then (a reload, a new order or its loss in the meantime says nothing)
        if (_orders == "capture" && {count _delays > 0} && {[_logic,"keyMoments",false] call ALiVE_fnc_HashGet}) then {
            private _lastID = "";
            private _lastWait = -1;
            { if (_y > _lastWait) then { _lastWait = _y; _lastID = _x } } forEach _delays;
            private _place = if (!isNil "_targetObjective" && {_targetObjective isNotEqualTo []}) then {
                [[_targetObjective,"center",[0,0,0]] call ALiVE_fnc_HashGet] call ALIVE_fnc_taskGetNearestLocationName
            } else { "the objective" };
            [{
                params ["_logic", "_pid", "_at", "_place"];
                if ((([_logic,"pendingorders",[]] call ALiVE_fnc_HashGet) findIf { (_x select 1) == _pid && {(_x select 3) == _at} }) < 0) exitWith {};
                [_logic, "opRadio", [format ["All callsigns, assault elements are in position. Commence assault on %1. Out.", _place], true]] call ALiVE_fnc_OPCOM;
            }, [_logic, _lastID, _issuedAt, _place], _lastWait + _prepHold] call CBA_fnc_waitAndExecute;
        };

        // the War Room's live feed (Statistics): one AttackOrdered per batch of groups sent to take an objective
        if (_orders == "capture" && {_profileWaypoints isNotEqualTo []} && {!isNil "ALIVE_sys_statistics_fnc_feedEvent"}) then {
            private _c = if (!isNil "_targetObjective" && {_targetObjective isNotEqualTo []}) then { [_targetObjective,"center",[0,0,0]] call ALiVE_fnc_HashGet } else { [0,0,0] };
            // named as ObjectiveLost names it: a grid reference when no place is near (a blank name at 13:11, Old Peppers 6 Dec)
            private _attackName = "";
            if (_c isNotEqualTo [0,0,0]) then {
                _attackName = [_c] call ALIVE_fnc_taskGetNearestLocationName;
                if (isNil "_attackName" || {!(_attackName isEqualType "")} || {_attackName == ""}) then { _attackName = "grid " + mapGridPosition _c };
            };
            [["Event","AttackOrdered"], ["side",[_logic,"side",""] call ALiVE_fnc_HashGet], ["objectiveId",_objectiveID],
                ["name", _attackName],
                ["pos",[round (_c select 0), round (_c select 1)]], ["groups",count _profileWaypoints], ["orders",_orders]
            ] call ALIVE_sys_statistics_fnc_feedEvent;
        };

        _result = _profileWaypoints;
    };

    // Mech Inf Dismount: run (on the server) by the stop short of a captured objective.
    // The group's passengers (cargo and passenger-turret seats of land vehicles it drives) lose their seats in the
    // profile; spawned, they get out and stay out. The crew keep theirs. A profile with men out of their seats moves at
    // walking pace while virtual (profileVehicleAssignmentsGetSpeedPerSecond), and a save keeps the seats as they are.
    // Running it twice does nothing more
    case "dismountSection": {
        _args params ["_profileID", ["_debug", false]];
        if (isNil "ALIVE_profileHandler") exitWith {};
        private _profile = [ALIVE_profileHandler, "getProfile", _profileID] call ALIVE_fnc_profileHandler;
        if (isNil "_profile") exitWith {};
        private _active = _profile select 2 select 1;
        private _units = _profile select 2 select 21;
        private _out = [];
        {
            private _vehID = _x;
            private _vp = [ALIVE_profileHandler, "getProfile", _vehID] call ALIVE_fnc_profileHandler;
            private _a = [_profile select 2 select 7, _vehID, []] call ALiVE_fnc_HashGet;
            if (isNil "_vp" || {_a isEqualTo []} || {!((_vp select 2 select 11) isKindOf "LandVehicle")}) then { continue };
            private _seats = _a select 2;
            if (((_seats select 4) + (_seats select 5)) isEqualTo []) then { continue };
            private _men = [];
            if (_active) then {
                private _byUnit = [_a, _units] call ALIVE_fnc_profileVehicleAssignmentIndexesToUnits;
                _men = ((_byUnit select 4) + (_byUnit select 5)) select { !isNull _x && {alive _x} };
            };
            private _new = [_vehID, _a select 1, [+(_seats select 0), +(_seats select 1), +(_seats select 2), +(_seats select 3), [], []]];
            [_profile, "addVehicleAssignment", _new] call ALIVE_fnc_profileEntity;
            [_vp, "addVehicleAssignment", _new] call ALIVE_fnc_profileVehicle;
            if (_men isNotEqualTo []) then {
                // and on a headless client the vehicle waits where it stands until they are out: there it drove on while they were
                // told to get out, and they stayed aboard (on the server it stops for them by itself). It is let go after 30 s at the
                // latest, or when they are out or it is gone, wherever it is by then; the server lets it go too after 40 s, in case
                // the headless client is gone in between
                // lets the vehicle go, from wherever it runs: speed and the held driver's path planning back, once
                private _release = {
                    params ["_veh", "_driver"];
                    if (!isNull _veh && {_veh getVariable ["ALiVE_OPCOM_dismountHold", false]}) then {
                        _veh setVariable ["ALiVE_OPCOM_dismountHold", nil, true];
                        if (local _veh) then { _veh forceSpeed -1 } else { [_veh, -1] remoteExecCall ["forceSpeed", _veh] };
                    };
                    if (!isNull _driver && {_driver getVariable ["ALiVE_OPCOM_dismountHold", false]}) then {
                        _driver setVariable ["ALiVE_OPCOM_dismountHold", nil, true];
                        if (local _driver) then { _driver enableAI "PATH" } else { [_driver, "PATH"] remoteExecCall ["enableAI", _driver] };
                    };
                };
                private _get = {
                    params ["_men", "_veh", "_release"];
                    { unassignVehicle _x; [_x] allowGetIn false; [_x] orderGetIn false } forEach _men;
                    if (isServer || {isNull _veh} || {!local _veh} || {(_men findIf { objectParent _x == _veh }) < 0}) exitWith {};
                    // slowing it is not enough (it reversed on): its driver stops planning a path until then
                    private _driver = driver _veh;
                    _veh forceSpeed 0;
                    _veh setVariable ["ALiVE_OPCOM_dismountHold", true, true];
                    if (!isNull _driver && {local _driver} && {_driver checkAIFeature "PATH"}) then { _driver disableAI "PATH"; _driver setVariable ["ALiVE_OPCOM_dismountHold", true, true] };
                    [_veh, _driver, _men, time, _release] spawn {
                        params ["_veh", "_driver", "_men", "_t0", "_release"];
                        waitUntil { sleep 1; time - _t0 > 30 || {!alive _veh} || {(_men findIf { alive _x && {objectParent _x == _veh} }) < 0} };
                        [_veh, _driver] call _release;
                    };
                };
                private _ride = _vp select 2 select 10;
                if (local (_men select 0)) then { [_men, _ride, _release] call _get } else {
                    [[_men, _ride, _release], _get] remoteExec ["call", _men select 0];
                    [{ params ["_veh", "_driver", "_release"]; [_veh, _driver] call _release }, [_ride, driver _ride, _release], 40] call CBA_fnc_waitAndExecute;
                };
            };
            _out append ((_seats select 4) + (_seats select 5));
        } forEach +(_profile select 2 select 8);
        if (_debug && {_out isNotEqualTo []}) then {
            ["OPCOM - %1: %2 passengers dismount at %3 (%4)", _profileID, count _out, mapGridPosition ([_profile, "position", [0, 0, 0]] call ALiVE_fnc_HashGet), ["virtual", "spawned"] select _active] call ALiVE_fnc_dump;
        };
        _result = count _out;
    };

    // ...and back in: men of the group without a seat are given the free seats of the land vehicles it drives again
    // (ALIVE_fnc_createProfileVehicleAssignment); spawned, they are ordered in
    case "remountSection": {
        _args params ["_profile", ["_debug", false]];
        _result = 0;
        private _cmd = _profile select 2 select 8;
        if (_cmd isEqualTo []) exitWith {};
        private _before = (_profile select 2 select 7) call ALIVE_fnc_profileVehicleAssignmentsGetCount;
        if (_before >= (_profile select 2 select 12)) exitWith {};
        if (_profile select 2 select 1) then {
            private _men = (_profile select 2 select 21) select { !isNull _x && {alive _x} };
            if (_men isNotEqualTo []) then {
                private _let = { { [_x] allowGetIn true } forEach _this };
                if (local (_men select 0)) then { _men call _let } else { [_men, _let] remoteExec ["call", _men select 0] };
            };
        };
        {
            private _vp = [ALIVE_profileHandler, "getProfile", _x] call ALIVE_fnc_profileHandler;
            if (!isNil "_vp" && {(_vp select 2 select 11) isKindOf "LandVehicle"}) then {
                [_profile, _vp, true, true] call ALIVE_fnc_createProfileVehicleAssignment;
            };
        } forEach +_cmd;
        _result = ((_profile select 2 select 7) call ALIVE_fnc_profileVehicleAssignmentsGetCount) - _before;
        if (_debug && {_result > 0}) then {
            ["OPCOM - %1: %2 men get back in for an order further off", _profile select 2 select 4, _result] call ALiVE_fnc_dump;
        };
    };

    case "confirmOrder": {
        // An accepted order's groups are OPCOM's to track from here. Taking the order ID
        // off their pending entries means a duplicate or stale confirmation that turns up
        // later can never release groups that are legitimately on an accepted order.
        private _orderID = _args;
        _result = 0;

        if !(_orderID isEqualType 0 && {_orderID > 0}) exitWith {};

        {
            if ((_x param [4,-1]) isEqualTo _orderID) then {
                _x set [4,-1];
                _result = _result + 1;
            };
        } forEach ([_logic,"pendingorders",[]] call ALiVE_fnc_HashGet);
    };

    case "releaseOrder": {
        // TACOM hands out the waypoints and marks the groups busy before it confirms, so
        // an order OPCOM then rejects (expired, late or stale) left its groups walking to
        // a dead objective and kept out of new sections until the one hour sweep in
        // cleanupduplicatesections. Release exactly the groups this order stamped.
        // Manual and legacy orders stamp -1 and are never released here.
        private _orderID = _args;
        _result = [];

        if !(_orderID isEqualType 0 && {_orderID > 0}) exitWith {};

        // collect first: resetProfileOrders deletes from pendingorders as it goes
        private _profileIDs = [];
        {
            if ((_x param [4,-1]) isEqualTo _orderID) then {_profileIDs pushBack (_x select 1)};
        } forEach ([_logic,"pendingorders",[]] call ALiVE_fnc_HashGet);

        if (_profileIDs isEqualTo []) exitWith {};

        private _profilesByID = [ALiVE_profileHandler,"profilesById"] call ALiVE_fnc_hashGet;
        {
            private _profile = _profilesByID get _x;
            if !(isNil "_profile") then {
                // the waypoint carries a "completed" statement for this order, so leaving it
                // would have the group report a completion for an order that no longer
                // exists when it arrives
                [_profile,"clearWaypoints"] call ALIVE_fnc_profileEntity;
                [_profile,"clearActiveCommands"] call ALIVE_fnc_profileEntity;
            };
            [_logic,"resetProfileOrders",_x] call MAINCLASS;
        } forEach _profileIDs;

        if ([_logic,"debug",false] call ALiVE_fnc_HashGet) then {
            ["OPCOM %1 released %2 group(s) from dead order %3: %4",
                [_logic, "logName", [_logic,"side","EAST"] call ALiVE_fnc_HashGet] call ALiVE_fnc_HashGet, count _profileIDs, _orderID, _profileIDs] call ALiVE_fnc_dump;
        };

        _result = _profileIDs;
    };

    // An attack short of groups takes the groups waiting for other attacks that haven't started either, nearest first
    // (#1374). They move only when that fills the section: the attack then starts in the same pass, so no group is
    // handed back and forth, and a commander that is short all round keeps every group where it is, as before.
    // Returns the objective's section, changed or not.
    case "joinWaitingGroups": {
        _args params ["_objective","_need"];

        private _section = +([_objective,"section",[]] call ALiVE_fnc_HashGet);
        _result = _section;
        private _missing = _need - count _section;
        if (_missing <= 0) exitWith {};

        private _taken = createHashMap;
        { _taken set [_x select 1, true] } forEach ([_logic,"pendingorders",[]] call ALiVE_fnc_HashGet);
        { _taken set [_x, true] } forEach ([_logic,"ProfileIDsReserve",[]] call ALiVE_fnc_HashGet);
        { _taken set [_x, true] } forEach _section;
        // boats go only where the way is by sea, which the picking of a section tests
        { _taken set [_x, true] } forEach ([_logic,"sea",[]] call ALiVE_fnc_HashGet);

        // the same faction limits as in NearestAvailableSection
        private _barred = [_logic, ["townFactions","baseFactions"] select (([_objective,"objectiveType","MIL"] call ALiVE_fnc_HashGet) in ["CIV","CCU"]), []] call ALiVE_fnc_HashGet;
        private _pos = [_objective,"center"] call ALiVE_fnc_HashGet;
        private _profilesById = [ALiVE_profileHandler,"profilesById"] call ALiVE_fnc_HashGet;
        private _waiting = [];
        {
            // an attack still waiting for its first groups: nothing scouted, nothing sent, not asked for by players
            if (
                !(_x isEqualRef _objective)
                && {([_x,"opcom_state",""] call ALiVE_fnc_HashGet) in ["unassigned","attack"]}
                && {!(([_x,"tacom_state","none"] call ALiVE_fnc_HashGet) in ["recon","capture"])}
                && {([_x,"danger",-1] call ALiVE_fnc_HashGet) < 0}
                && {([_x,"playerIntent",""] call ALiVE_fnc_HashGet) == ""}
                && {!([_x,"manualTask",false] call ALiVE_fnc_HashGet)}
            ) then {
                {
                    private _profile = _profilesById get _x;
                    if (
                        !isNil "_profile"
                        && {!(_x in _taken)}
                        && {([_profile,"busy",true] call ALiVE_fnc_HashGet) isEqualTo false}
                        && {isNil "ALIVE_profileStationary" || {!([ALIVE_profileStationary, _x, false] call ALIVE_fnc_hashGet)}}
                        && {!(toLower format ["%1", [_profile,"faction",""] call ALiVE_fnc_HashGet] in _barred)}
                        && {!([_profile,"isPlayer",false] call ALiVE_fnc_HashGet)}
                    ) then {
                        _waiting pushBack [([_profile,"position",_pos] call ALiVE_fnc_HashGet) distance2D _pos, _x];
                    };
                } forEach ([_x,"section",[]] call ALiVE_fnc_HashGet);
            };
        } forEach ([_logic,"objectives",[]] call ALiVE_fnc_HashGet);
        if (count _waiting < _missing) exitWith {};

        // the way there last, as it costs the most, and for the nearest 12 at most
        _waiting sort true;
        _waiting = _waiting select [0, 12];
        private _joining = [];
        {
            if (count _joining >= _missing) exitWith {};
            private _profileID = _x select 1;
            private _profile = _profilesById get _profileID;
            if (!([_logic,"seaBlocked",[_profile, _pos]] call MAINCLASS) || {[_logic,"landWayRound",[_profile, _pos]] call MAINCLASS}) then { _joining pushBackUnique _profileID };
        } forEach _waiting;
        if (count _joining < _missing) exitWith {};

        [_logic,"setObjectiveSection",[_objective, _section + _joining]] call MAINCLASS;
        _result = [_objective,"section",[]] call ALiVE_fnc_HashGet;
        ["OPCOM %1 - %2 waiting for other attacks join the attack on objective %3", [_logic, "logName", [_logic,"side",""] call ALiVE_fnc_HashGet] call ALiVE_fnc_HashGet, _joining, [_objective,"objectiveID",""] call ALiVE_fnc_HashGet] call ALiVE_fnc_dump;
    };

    case "setObjectiveSection": {
        _args params ["_objective","_newSection"];

        if (isNil "_objective" || {!(_objective isEqualType [])}) exitWith {
            _result = [[],[],[]];
        };

        private _objectiveID = [_objective,"objectiveID",""] call ALiVE_fnc_HashGet;
        private _oldSection = +([_objective,"section",[]] call ALiVE_fnc_HashGet);
        _newSection = _newSection arrayIntersect _newSection; // deduplicate section

        private _addedProfileIDs = _newSection - _oldSection;
        private _removedProfileIDs = (_oldSection - _newSection) arrayIntersect (_oldSection - _newSection);

        private _reassignedProfileIDs = [];
        private _emptiedObjectiveIDs = [];
        private _objectivesByID = [_logic,"objectivesByID"] call ALiVE_fnc_HashGet;
        private _profileObjectiveAssignment = [_logic,"profileObjectiveAssignment"] call ALiVE_fnc_HashGet;

        _objectivesByID set [_objectiveID,_objective];

        {
            // a removed profile with no objective has no entry: "" never matches an objective ID
            private _assignedObjectiveID = _profileObjectiveAssignment getOrDefault [_x, ""];
            if (_assignedObjectiveID isEqualTo _objectiveID) then {
                _profileObjectiveAssignment deleteAt _x;
            };
        } forEach _removedProfileIDs;

        {
            private _profileID = _x;
            private _assignedObjectiveID = _profileObjectiveAssignment get _profileID;

            if !(isNil "_assignedObjectiveID") then {
                if (_assignedObjectiveID isNotEqualTo _objectiveID) then {
                    private _assignedObjective = _objectivesByID get _assignedObjectiveID;

                    if !(isNil "_assignedObjective") then {
                        if !(_assignedObjective isEqualRef _objective) then {
                            private _assignedSection = [_assignedObjective,"section",[]] call ALiVE_fnc_HashGet;
                            private _remainingSection = _assignedSection - [_profileID];

                            if (_remainingSection isNotEqualTo _assignedSection) then {
                                [_assignedObjective,"section",_remainingSection] call ALiVE_fnc_HashSet;
                                [_assignedObjective,"sectionAssist",[]] call ALiVE_fnc_HashSet;

                                if (_remainingSection isEqualTo []) then {
                                    _emptiedObjectiveIDs pushBackUnique _assignedObjectiveID;
                                };
                            };
                        };
                    };

                    _reassignedProfileIDs pushBackUnique _profileID;
                };
            };

            _profileObjectiveAssignment set [_profileID,_objectiveID];
        } forEach _newSection;

        [_objective,"section",_newSection] call ALiVE_fnc_HashSet;
        if (!isNil "ALiVE_frontContested" && {ALiVE_frontContested isNotEqualTo []} && {!ALiVE_frontDirty}) then {
            private _objectivesToCheck = +_emptiedObjectiveIDs;
            if ((_oldSection isEqualTo []) != (_newSection isEqualTo [])) then { _objectivesToCheck pushBack _objectiveID };
            if ((_objectivesToCheck findIf {
                private _center = [_objectivesByID get _x, "center", [0,0,0]] call ALiVE_fnc_HashGet;
                (format ["%1_%2", round ((_center select 0) / 20), round ((_center select 1) / 20)]) in ALiVE_frontContested
            }) >= 0) then { ALiVE_frontDirty = true };
        };
        if (_removedProfileIDs isNotEqualTo [] || {_newSection isEqualTo []}) then {
            [_objective,"sectionAssist",[]] call ALiVE_fnc_HashSet;
        };

        if (_reassignedProfileIDs isNotEqualTo []) then {
            private _profileIDsReserve = [_logic,"ProfileIDsReserve",[]] call ALiVE_fnc_HashGet;
            {
                private _reserveIndex = _profileIDsReserve find _x;
                if (_reserveIndex != -1) then {
                    _profileIDsReserve deleteAt _reserveIndex;
                };
            } forEach _reassignedProfileIDs;
        };

        {
            [_logic,"resetObjective",_x] call MAINCLASS;
        } forEach _emptiedObjectiveIDs;

        _result = [_addedProfileIDs,_removedProfileIDs,_reassignedProfileIDs];
    };

    ///////////////////////////////////////////////////
    // Called when a profile has compeleted waypoint
    // that was created for a TACOM order
    // Returns whether or not any remaining waypoints
    // for that order remain
    ///////////////////////////////////////////////////

    case "synchronizeorders";
    case "synchronizeOrders": {
        private _profileIDInput = _args;
        private _pendingOrders = [_logic,"pendingorders", []] call ALiVE_fnc_HashGet;
        private _profilePendingOrderIndex = _pendingOrders findIf { (_x select 1) == _profileIDInput };

        if (_profilePendingOrderIndex == -1) exitWith {
            _result = false;
        };

        private _profilePendingOrder = _pendingOrders deleteAt _profilePendingOrderIndex;
        private _objectiveIDToCheck = _profilePendingOrder select 2;

        private _profilesByID = [ALiVE_profileHandler,"profilesById"] call ALiVE_fnc_hashGet;
        private _hasRemainingOrders = false;

        {
            _x params ["","_profileID","_objectiveID","_orderTime"];

            if (_objectiveID == _objectiveIDToCheck) then {
                private _dead = isNil { _profilesByID get _profileID };
                private _timeout = (time - _orderTime) > 3600;

                if (_dead || {_timeout}) then {
                    _pendingOrders deleteAt _forEachIndex;
                } else {
                    _hasRemainingOrders = true;
                };
            };
        } forEachReversed _pendingOrders;

        _result = !_hasRemainingOrders;

        // A group that has arrived waits for the rest of its order only so long (#1291, AshTray 13 Dec: an objective
        // read "attacking" for 41 minutes with two groups standing on it and no enemy near, as the other two sent
        // never came). The check above only runs when a group arrives, so with the last ones stuck or sent
        // elsewhere nothing looked again until the one hour limit. Now, 5 minutes after a group arrives to an
        // order still waiting on others, those others are let go of and this group reports in again, which
        // completes the stage with the groups that are there. The late groups keep walking and join when they arrive
        private _syncKey = format ["%1|%2", [_logic, "opcomID", ""] call ALiVE_fnc_HashGet, _objectiveIDToCheck];
        private _issuedAt = _profilePendingOrder param [3, 0];
        if (isNil "ALiVE_OPCOM_ordersSynced") then { ALiVE_OPCOM_ordersSynced = createHashMap };
        if (_result) then {
            ALiVE_OPCOM_ordersSynced set [_syncKey, _issuedAt];
        } else {
            [{
                params ["_logic", "_row", "_syncKey"];
                _row params ["", "_profileID", "_objectiveID", ["_issuedAt", 0]];
                // the rest came in meanwhile and the stage is done, or another group that was waiting has already gone on
                if ((ALiVE_OPCOM_ordersSynced getOrDefault [_syncKey, -1]) isEqualTo _issuedAt) exitWith {};
                if ((ALiVE_OPCOM_ordersSynced getOrDefault [_syncKey + "|on", -1]) isEqualTo _issuedAt) exitWith {};
                private _pendingOrders = [_logic, "pendingorders", []] call ALiVE_fnc_HashGet;
                // still waiting on someone sent there with this group or before it. Groups sent there since are left to
                // their own order: the first of those to arrive looks again in its turn
                private _waiting = _pendingOrders select { (_x select 2) == _objectiveID };
                private _late = _waiting select { (_x param [3, 0]) <= _issuedAt };
                if (_late isEqualTo [] || {count _late < count _waiting}) exitWith {};
                // this group is still there to report, with no newer order of its own
                if (isNil { ([ALiVE_profileHandler, "profilesById"] call ALiVE_fnc_hashGet) get _profileID }) exitWith {};
                if ((_pendingOrders findIf { (_x select 1) == _profileID }) >= 0) exitWith {};
                private _objective = [_logic, "getobjectivebyid", _objectiveID] call ALiVE_fnc_OPCOM;
                if (isNil "_objective" || {[_objective, "deleted", false] call ALiVE_fnc_HashGet}) exitWith {};
                private _tacomFSM = [_logic, "TACOM_FSM", -1] call ALiVE_fnc_HashGet;
                if (isNil "_tacomFSM" || {_tacomFSM isEqualType 0 && {_tacomFSM <= 0}} || {completedFSM _tacomFSM}) exitWith {};
                { _pendingOrders deleteAt (_pendingOrders find _x) } forEach _late;
                _pendingOrders pushBack _row;
                ALiVE_OPCOM_ordersSynced set [_syncKey + "|on", _issuedAt];
                ["ALiVE OPCOM %1: %2 has waited %3 min at %4 for %5 group(s) of its order that have not arrived, so it goes on without them", [_logic, "side", ""] call ALiVE_fnc_HashGet,
                    _profileID, round ((missionNamespace getVariable ["ALiVE_OPCOM_arrivalWait", 300]) / 60), _objectiveID, count _late] call ALiVE_fnc_dump;
                private _queue = _tacomFSM getFSMVariable ["_TACOM_QUEUE", []];
                _queue pushBack ["completed", [_profileID, _objectiveID, [_objective, "tacom_state", "none"] call ALiVE_fnc_HashGet]];
                _tacomFSM setFSMVariable ["_TACOM_QUEUE", _queue];
            }, [_logic, _profilePendingOrder, _syncKey], missionNamespace getVariable ["ALiVE_OPCOM_arrivalWait", 300]] call CBA_fnc_waitAndExecute;
        };
    };

    /*
        Clears existing orders for a given profile
    */
    case "resetorders";
    case "resetProfileOrders": {
        private _profileID = _args;

        // reset reserve queue if there is an entry for the entitiy
        private _profileIDsReserve = [_logic,"ProfileIDsReserve", []] call ALiVE_fnc_HashGet;
        _profileIDsReserve deleteat (_profileIDsReserve find _profileID);

        // reset pending orders if there is an entry for the entitiy
        private _pendingOrders = [_logic,"pendingorders", []] call ALiVE_fnc_HashGet;
        private _pendingOrderIndex = _pendingOrders findIf { (_x select 1) == _profileID };
        if (_pendingOrderIndex != -1) then {
            _pendingOrders deleteAt _pendingOrderIndex;
        };

        // if entity is assigned to objective, remove it
        // if objective then has no profiles assigned, reset objective

        // Remove the profile directly from its assigned objective. The fallback
        // scan repairs legacy or externally-mutated section data without keeping
        // the linear search on the normal order-reset path.
        private _objectivesByID = [_logic,"objectivesByID"] call ALiVE_fnc_HashGet;
        private _profileObjectiveAssignment = [_logic,"profileObjectiveAssignment"] call ALiVE_fnc_HashGet;
        private _assignedObjectiveID = _profileObjectiveAssignment get _profileID;
        private _assignmentRemoved = false;

        if !(isNil "_assignedObjectiveID") then {
            private _assignedObjective = _objectivesByID get _assignedObjectiveID;

            if !(isNil "_assignedObjective") then {
                private _section = [_assignedObjective,"section",[]] call ALiVE_fnc_HashGet;
                private _sectionProfileIndex = _section find _profileID;

                if (_sectionProfileIndex != -1) then {
                    private _remainingSection = _section - [_profileID];
                    [_logic,"setObjectiveSection",[_assignedObjective,_remainingSection]] call MAINCLASS;
                    _assignmentRemoved = true;

                    if (_remainingSection isEqualTo []) then {
                        [_logic,"resetObjective",_assignedObjectiveID] call MAINCLASS;
                    };
                };
            };
        };

        _profileObjectiveAssignment deleteAt _profileID;

        if (!_assignmentRemoved) then {
            {
                private _objective = _x;
                private _section = [_objective,"section",[]] call ALiVE_fnc_HashGet;
                private _sectionProfileIndex = _section find _profileID;

                if (_sectionProfileIndex != -1) exitWith {
                    private _objectiveID = [_objective,"objectiveID",""] call ALiVE_fnc_HashGet;
                    private _remainingSection = _section - [_profileID];
                    [_logic,"setObjectiveSection",[_objective,_remainingSection]] call MAINCLASS;

                    if (_remainingSection isEqualTo []) then {
                        [_logic,"resetObjective",_objectiveID] call MAINCLASS;
                    };
                };
            } forEach ([_logic,"objectives",[]] call ALiVE_fnc_HashGet);
        };

        // if the profile is inactive with no activeCommands, start ambient movement
        private _profile = [ALIVE_profileHandler,"getProfile", _profileID] call ALIVE_fnc_profileHandler;
        if !(isnil "_profile") then {
            private _active = [_profile,"active", false] call ALIVE_fnc_HashGet;
            private _activeCommands = [_profile,"activeCommands", []] call ALIVE_fnc_HashGet;

            // an artillery group is left without orders on purpose: it holds its spot for fire missions (#1207)
            private _isArtyGroup = (([_profile,"vehiclesInCommandOf",[]] call ALIVE_fnc_HashGet) findIf {
                private _v = [ALIVE_profileHandler,"getProfile",_x] call ALIVE_fnc_profileHandler;
                !isNil "_v" && {[[_v,"vehicleClass",""] call ALIVE_fnc_HashGet] call ALIVE_fnc_isArtillery}
            }) > -1;
            if (!_active && { _activeCommands isequalto [] } && {!_isArtyGroup}) then {
                [_profile,"clearActiveCommands"] call ALIVE_fnc_profileEntity;
                [_profile,"setActiveCommand", ["ALIVE_fnc_ambientMovement","spawn",[200,"SAFE",[0,0,0]]]] call ALIVE_fnc_profileEntity;
            };
        };

        _result = true;
    };

    case "getOPCOMbyid";
    case "getOPCOMByID": {
        ASSERT_TRUE(_args isequaltype "", str _args);

        private _opcomIndex = OPCOM_instances findIf { ([_x,"opcomID",""] call ALiVE_fnc_HashGet) == _args };
        if (_opcomIndex != -1) then {
            _result = OPCOM_instances select _opcomIndex;
        };

    };

    case "getobjectivebyid";
    case "getObjectiveByID": {
        private _id = _args;

        if (!isnil "_logic" && {_logic isequaltype []} && {_logic isnotequalto []}) then {
            private _objectivesByID = [_logic,"objectivesByID"] call ALiVE_fnc_HashGet;
            _result = _objectivesByID get _id;
        } else {
            {
                private _objectivesByID = [_x,"objectivesByID"] call ALiVE_fnc_HashGet;
                private _objective = _objectivesByID get _id;
                if !(isNil "_objective") exitWith {
                    _result = _objective;
                };
            } foreach OPCOM_INSTANCES;
        };
    };

    case "rebuildObjectiveIndexes": {
        private _objectivesByID = createHashMap;
        private _profileObjectiveAssignment = createHashMap;
        private _objectives = [_logic,"objectives",[]] call ALiVE_fnc_HashGet;
        private _objectivesEmptiedByRepair = [];

        {
            private _objective = _x;
            private _objectiveID = [_objective,"objectiveID",""] call ALiVE_fnc_HashGet;
            _objectivesByID set [_objectiveID,_objective];
        } forEach _objectives;

        {
            private _objective = _x;
            private _objectiveID = [_objective,"objectiveID",""] call ALiVE_fnc_HashGet;
            private _section = [_objective,"section",[]] call ALiVE_fnc_HashGet;
            private _normalizedSection = [];

            {
                private _assignedObjectiveID = _profileObjectiveAssignment get _x;

                if (isNil "_assignedObjectiveID") then {
                    _profileObjectiveAssignment set [_x,_objectiveID];
                    _normalizedSection pushBack _x;
                } else {
                    if (_assignedObjectiveID isEqualTo _objectiveID) then {
                        _normalizedSection pushBackUnique _x;
                    };
                };
            } forEach _section;

            if (_normalizedSection isNotEqualTo _section) then {
                [_objective,"section",_normalizedSection] call ALiVE_fnc_HashSet;
                [_objective,"sectionAssist",[]] call ALiVE_fnc_HashSet;

                if (_section isNotEqualTo [] && {_normalizedSection isEqualTo []}) then {
                    _objectivesEmptiedByRepair pushBackUnique _objectiveID;
                };
            };
        } forEach _objectives;

        [_logic,"objectivesByID", _objectivesByID] call ALiVE_fnc_HashSet;
        [_logic,"profileObjectiveAssignment", _profileObjectiveAssignment] call ALiVE_fnc_HashSet;

        {
            [_logic,"resetObjective", _x] call MAINCLASS;
        } forEach _objectivesEmptiedByRepair;

        _result = [_objectivesByID,_profileObjectiveAssignment];
    };

    case "sortObjectives": {
        if(isnil "_args") then {
            _args = [_logic,"objectives"] call ALIVE_fnc_hashGet;
        } else {
            private ["_side","_color"];

            private _debug = [_logic,"debug",false] call ALiVE_fnc_HashGet;

            private _type = _args;
            private _objectives = [_logic,"objectives",[]] call ALiVE_fnc_HashGet;
            private _asym_occupation = [_logic,"asym_occupation",-1] call ALiVE_fnc_HashGet;
            private _roadblocks = [_logic,"roadblocks",true] call ALiVE_fnc_HashGet;

            // A single objective with a missing or malformed center position throws a
            // Generic error inside the sort callbacks below (they read the raw hash
            // values array: _x select 2 select 1), which aborts OPCOM init entirely and
            // hangs the mission on the loading screen. An objective with no position
            // cannot be sorted or tasked, so drop it here and name it in the RPT.
            _objectives = _objectives select {
                private _center = if (_x isEqualType [] && {count _x > 2 && {(_x select 2) isEqualType [] && {count (_x select 2) > 1}}}) then {(_x select 2) select 1};
                private _valid = !isNil "_center" && {_center isEqualType [] && {count _center >= 2 && {(_center select 0) isEqualType 0 && {(_center select 1) isEqualType 0}}}};

                if (!_valid) then {
                    ["OPCOM dropped objective with invalid center position! objectiveID: %1, objectiveType: %2, center: %3",
                        [_x,"objectiveID","unknown"] call ALiVE_fnc_HashGet,
                        [_x,"objectiveType","unknown"] call ALiVE_fnc_HashGet,
                        if (isNil "_center") then {"nil"} else {str _center}
                    ] call ALiVE_fnc_dump;
                };

                _valid
            };

            switch (_type) do {
                //by distance
                case ("distance") : {
                    _objectives = [_objectives,[_logic],{
                        _final = ([_Input0, "position"] call ALIVE_fnc_HashGet) distance (_x select 2 select 1);

                        //["OPCOM Priority calculated %1",_final] call ALiVE_fnc_dumpR;

                        _final = _final*(1-(random 0.33));

                        //["OPCOM Priority randomized with a variety of one third in relation to distance %1 ",_final] call ALiVE_fnc_dumpR;

                        _final
                    },"ASCEND"] call ALiVE_fnc_SortBy;
                };

                //by size and height
                case ("strategic") : {
                    _objectives = [_objectives,[_logic],{
                        _height = (ATLtoASL [(_x select 2 select 1) select 0,(_x select 2 select 1) select 1,0]) select 2;
                        _value1 = (_x select 2 select 2);
                        _value2 = (_x select 2 select 4);
                        _value3 = (_height/2);
                        _value4 = ((([_Input0, "position"] call ALIVE_fnc_HashGet) distance (_x select 2 select 1))/10);

                        _final = (_value1 + _value2 + _value3) - _value4;

                        //["OPCOM Priority calculated %1",_final] call ALiVE_fnc_dumpR;

                        _final = _final*(1-(random 0.33));

                        //["OPCOM Priority randomized with a variety of one third in relation to size, height, distance, cluster priority %1",_final] call ALiVE_fnc_dumpR;

                        _final
                    },"DESCEND"] call ALiVE_fnc_SortBy;
                };

                case ("asymmetric") : {
                    _objectivesCiv = +_objectives;
                    _objectivesMil = +_objectives;

                    // Custom objectives are stamped "CUS" (Cust. Obj.) and "CCU" (Cust. Civ. Obj.)
                    // above, so they count with military and civilian objectives here. Filtering on
                    // "CIV" and "MIL" alone dropped every custom objective from an insurgency.
                    _objectivesFilteredCiv = [_objectivesCiv,[_logic],{(([_Input0, "position"] call ALIVE_fnc_HashGet) distance (_x select 2 select 1))*(1-(random 0.20))},"ASCEND",{([_x,"objectiveType","MIL"] call ALiVE_fnc_HashGet) in ["CIV","CCU"]}] call ALiVE_fnc_SortBy;
                    _objectivesFilteredMil = [_objectivesMil,[_logic],{(([_Input0, "position"] call ALIVE_fnc_HashGet) distance (_x select 2 select 1))*(1-(random 0.20))},"ASCEND",{([_x,"objectiveType","MIL"] call ALiVE_fnc_HashGet) in ["MIL","CUS"]}] call ALiVE_fnc_SortBy;

                    _objectives = _objectivesFilteredCiv + _objectivesFilteredMil;

                    //["OPCOM Asymmetric Priority randomized with a variety of one fifth in relation to distance"] call ALiVE_fnc_dumpR;

                    _factions = [_logic,"factions",["OPF_F"]] call ALiVE_fnc_HashGet;
                    _sidesEnemy = [_logic,"sidesenemy",["WEST"]] call ALiVE_fnc_HashGet;
                    _sidesFriendly = [_logic,"sidesfriendly",["EAST"]] call ALiVE_fnc_HashGet;
                    _CQB = [_logic,"CQB",[]] call ALiVE_fnc_HashGet;

                    //Convert CQB modules
                    _CQB = +_CQB; {_CQB set [_foreachIndex,[[],"convertObject",_x] call ALiVE_fnc_OPCOM]} foreach _CQB;

                    private _overrideObjectiveIDs = [_logic,"seedAsymmetricInstallations",_objectives] call ALiVE_fnc_OPCOM;

                    {
                        private _objective = _x;
                        private _objectiveID = [_objective,"objectiveID",""] call ALiVE_fnc_HashGet;
                        private _created = false;

                        if (!(_objectiveID in _overrideObjectiveIDs) && {random 1 < _asym_occupation}) then {
                            private _center = [_objective,"center"] call ALiVE_fnc_HashGet;
                            private _size = [_objective,"size",-1] call ALiVE_fnc_HashGet;
                            private _dominantFaction = [_center, _size] call ALiVE_fnc_getDominantFaction;

                            if (isnil "_dominantFaction" || {!(([[_dominantFaction call ALiVE_fnc_factionSide] call ALiVE_fnc_SideObjectToNumber] call ALiVE_fnc_SideNumberToText) in _sidesEnemy)}) then {
                                private _buildingTypes = [];
                                private _roadTypes = [];
                                // whether any building here can take one: the first suitable building is enough
                                private _availableBuildings = [_center,_size,1] call ALiVE_fnc_INS_filterObjectiveBuildings;
                                private _availableRoads = _center nearRoads _size;

                                if (count _availableBuildings > 0) then {
                                    _buildingTypes = ["HQ","depot","factory"] select { [_logic, ["recruit", _x] select (_x != "HQ")] call ALiVE_fnc_INS_typeAllowed };
                                };

                                if (count _availableRoads > 0) then {
                                    _roadTypes = ["ied"] select { [_logic, _x] call ALiVE_fnc_INS_typeAllowed };
                                    if (_roadblocks && {[_logic, "roadblocks"] call ALiVE_fnc_INS_typeAllowed}) then {_roadTypes pushBack "roadblocks"};
                                };

                                private _preferredType = "";
                                private _fallbackTypes = [];

                                if (count _buildingTypes > 0) then {
                                    _preferredType = selectRandom _buildingTypes;
                                    _fallbackTypes = (_buildingTypes - [_preferredType]);
                                };

                                if (count _roadTypes > 0 && {(random 1) < 0.45 || count _buildingTypes == 0}) then {
                                    _preferredType = selectRandom _roadTypes;
                                    _fallbackTypes = (_roadTypes - [_preferredType]) + _buildingTypes;
                                };

                                if (_preferredType != "") then {
                                    _created = [_logic,"createAsymmetricInstallation",[_preferredType,_center,_preferredType in ["HQ","depot","factory"],_objective]] call ALiVE_fnc_OPCOM;

                                    if (!_created) then {
                                        {
                                            if (!_created) then {
                                                _created = [_logic,"createAsymmetricInstallation",[_x,_center,_x in ["HQ","depot","factory"],_objective]] call ALiVE_fnc_OPCOM;
                                            };
                                        } foreach _fallbackTypes;
                                    };
                                };
                            };
                        };
                    } foreach _objectives;
                };

                case ("size") : {};

                default {};
            };
            _objectives = _objectives select {
                !([_x,"deleted",false] call ALiVE_fnc_HashGet)
            };
            [_logic,"objectives",_objectives] call ALiVE_fnc_HashSet;
            [_logic,"rebuildObjectiveIndexes"] call MAINCLASS;

            if (_debug) then {
                [_logic,"createObjectiveDebugMarkers", _objectives] call MAINCLASS;
            };

            _args = _objectives;
        };

        _result = _args;
    };

    case "resetObjective": {
        if (!isnil "_args") then {
            private _objectiveID = _args;

            private _objective = [_logic,"getObjectiveByID", _objectiveID] call MAINCLASS;
            if (isnil "_objective") exitwith {
                _result = [_logic,"objectives", []] call ALIVE_fnc_hashGet;
            };

            private _previousTacomState = [_objective,"tacom_state", "none"] call ALiVE_fnc_hashGet;
            private _objectiveType = [_objective,"objectiveType", "MIL"] call ALiVE_fnc_hashGet;
            [_logic,"setObjectiveSection",[_objective,[]]] call MAINCLASS;

            [_objective, [
                ["tacom_state", "none"],
                ["opcom_state", "unassigned"],
                ["danger", -1],
                ["opcom_orders", "none"],
                ["objectiveType", _objectiveType]
            ]] call ALiVE_fnc_hashSetMany;

            ([_logic, ["opcomID","side","factions"]] call ALiVE_fnc_hashGetMany) params ["_opcomID","_side","_factions"];

            private _event = ['TACOM_ORDER_COMPLETE', [_opcomID,_objective,_previousTacomState,_side,_factions, false, []], "TACOM"] call ALIVE_fnc_event; //TODO: this should be elsewhere
            [ALIVE_eventLog,"addEvent", _event] call ALIVE_fnc_eventLog;

            private _debug = [_logic,"debug", false] call ALiVE_fnc_HashGet;
            if (_debug) then {
                private _marker = GET_OBJECTIVE_DEBUG_MARKER(_objectiveID);
                _marker setMarkerColor "ColorWhite";
            };
        };

        _result = [_logic,"objectives", []] call ALIVE_fnc_hashGet;
    };

    case "initObjective": {
        if(isnil "_args") then {
                _args = [_logic,"objectives",[]] call ALIVE_fnc_hashGet;
        } else {
            ASSERT_TRUE(typeName _args == "STRING",str _args);
            private ["_objective"];

            //{
                _id = _args;

                _factions = [_logic,"factions",["OPF_F"]] call ALiVE_fnc_HashGet;
                _sidesEnemy = [_logic,"sidesenemy",["WEST"]] call ALiVE_fnc_HashGet;
                _sidesFriendly = [_logic,"sidesfriendly",["EAST"]] call ALiVE_fnc_HashGet;
                _CQB = [_logic,"CQB",[]] call ALiVE_fnc_HashGet;
                _debug = [_logic,"debug",false] call ALiVE_fnc_HashGet;

                _objective = [_logic,"getObjectiveByID",_id] call ALiVE_fnc_OPCOM;
                _center = [_objective,"center"] call AliVE_fnc_HashGet;
                _size = [_objective,"size"] call AliVE_fnc_HashGet;

                //Convert CQB modules
                _CQB = +_CQB; {_CQB set [_foreachIndex,[[],"convertObject",_x] call ALiVE_fnc_OPCOM]} foreach _CQB;

                // Get sector data
                _sector = [ALIVE_sectorGrid, "positionToSector", _center] call ALIVE_fnc_sectorGrid;
                _sectorData = [_sector,"data",["",[],[],nil]] call ALIVE_fnc_hashGet;
                _entitiesBySide = [_sectorData, "entitiesBySide",["",[],[],nil]] call ALIVE_fnc_hashGet;
                _agents = [];

                // Get amb civilian clusterdata
                if ("clustersCiv" in (_sectorData select 1)) then {

                    if (isnil "ALIVE_agentHandler") exitwith {};

                    _civClusters = [_sectorData,"clustersCiv"] call ALIVE_fnc_hashGet;
                    _settlementClusters = [_civClusters,"settlement",[]] call ALIVE_fnc_hashGet;
                    _agentClusterData = [ALIVE_agentHandler,"agentsByCluster",["",[],[],nil]] call ALiVE_fnc_hashGet;

                    if (count _settlementClusters <= 0) exitwith {};

                    _settlementClusters = [_settlementClusters,[_center],{_Input0 distance (_x select 0)},"ASCEND"] call ALiVE_fnc_SortBy;
                    _agents =  ([_agentClusterData,_settlementClusters select 0 select 1,["",[],[],nil]] call ALiVE_fnc_HashGet) select 1;

                    [_objective,"agents",_agents] call ALiVE_fnc_HashSet;
                };

                _factory = [_logic,"convertObject",[_objective,"factory",[]] call ALiVE_fnc_HashGet] call ALiVE_fnc_OPCOM;
                _HQ = [_logic,"convertObject",[_objective,"HQ",[]] call ALiVE_fnc_HashGet] call ALiVE_fnc_OPCOM;
                _ambush = [_logic,"convertObject",[_objective,"ambush",[]] call ALiVE_fnc_HashGet] call ALiVE_fnc_OPCOM;
                _depot = [_logic,"convertObject",[_objective,"depot",[]] call ALiVE_fnc_HashGet] call ALiVE_fnc_OPCOM;
                _sabotage = [_logic,"convertObject",[_objective,"sabotage",[]] call ALiVE_fnc_HashGet] call ALiVE_fnc_OPCOM;
                _ied = [_logic,"convertObject",[_objective,"ied",[]] call ALiVE_fnc_HashGet] call ALiVE_fnc_OPCOM;
                _suicide = [_logic,"convertObject",[_objective,"suicide",[]] call ALiVE_fnc_HashGet] call ALiVE_fnc_OPCOM;
                _roadblocks = [_logic,"convertObject",[_objective,"roadblocks",[]] call ALiVE_fnc_HashGet] call ALiVE_fnc_OPCOM;

                if (alive _factory) then {[time,_center,_id,_size,selectRandom _factions,[_objective,"factory",[]] call ALiVE_fnc_HashGet,_sidesEnemy,_agents,+_CQB] spawn ALiVE_fnc_INS_factory};
                if (alive _HQ) then {[time,_center,_id,_size,selectRandom _factions,[_objective,"HQ",[]] call ALiVE_fnc_HashGet,_sidesEnemy,_agents,+_CQB] spawn ALiVE_fnc_INS_recruit};
                if (alive _depot) then {[time,_center,_id,_size,selectRandom _factions,[_objective,"depot",[]] call ALiVE_fnc_HashGet,_sidesEnemy,_agents,+_CQB] spawn ALiVE_fnc_INS_depot};
                if (alive _roadblocks) then {[time,_center,_id,_size,selectRandom _factions,[_objective,"roadblocks",[]] call ALiVE_fnc_HashGet,_sidesEnemy,_agents,+_CQB,_logic call ALiVE_fnc_INS_roadblockGuns] spawn ALiVE_fnc_INS_roadblocks};
                if (alive _ied) then {[time,_center,_id,_size,selectRandom _factions,[_objective,"ied",[]] call ALiVE_fnc_HashGet,_sidesEnemy,_agents] spawn ALiVE_fnc_INS_ied};
                if (alive _ambush) then {[time,_center,_id,_size,selectRandom _factions,[_objective,"ambush",[]] call ALiVE_fnc_HashGet,_sidesEnemy,_agents] spawn ALiVE_fnc_INS_ambush};

                if (alive _sabotage) then {
                    private ["_buildings","_target"];

                    //Selecting tallest enterable building as target...
                    if (isnil "_buildings" || {count _buildings > 0}) then {
                        if (isnil "_buildings") then {_buildings = [_center, _size] call ALiVE_fnc_getEnterableHouses};

                        _buildings = [_buildings,[],{

                            _maxHeight = -999;
                            if (alive _x && {!((typeOf _x) isKindOf "House_Small_F")}) then {

                            if !((getText(configfile >> "CfgVehicles" >> (typeOf _x) >> "destrType")) == "DestructNo") then {
                                    _bbr = boundingBoxReal _x;
                                    _p1 = _bbr select 0; _p2 = _bbr select 1;
                                    _maxHeight = abs((_p2 select 2)-(_p1 select 2));
                                };
                            };
                            _maxHeight

                        },"DESCEND"] call ALiVE_fnc_SortBy;

                        if (count _buildings > 0) then {_target = _buildings select 0; _target = [[],"convertObject",_target] call ALiVE_fnc_OPCOM} else {_target = [[],"convertObject",objNull] call ALiVE_fnc_OPCOM};
                    };

                    [time,_center,_id,_size,selectRandom _factions,[_objective,"sabotage",[]] call ALiVE_fnc_HashGet,_target,_sidesEnemy,_agents] spawn ALiVE_fnc_INS_sabotage;
                };

                if (alive _suicide) then {
                    private ["_civFactions"];

                    _civFactions = [];

                    // Get civilian factions of existing groups
                    {if ((side leader _x) == CIVILIAN) then {_civFactions = (_civFactions - [faction leader _x]) + [faction leader _x]}} foreach allgroups;

                    // Get civilian factions from Amb Civs
                    If (!isnil "ALiVE_Agenthandler") then {
                        _AllAgents = [ALiVE_Agenthandler,"agents",["",[],[],nil]] call ALiVE_fnc_HashGet;
                        if (count (_AllAgents select 2) > 0) exitwith {_civFactions = _civFactions + [[(_AllAgents select 2 select 0),"faction","CIV_F"] call ALiVE_fnc_HashGet]};
                    };

                    [time,_center,_id,_size,selectRandom _factions,[_objective,"suicide",[]] call ALiVE_fnc_HashGet,_sidesEnemy,_agents,_civFactions] spawn ALiVE_fnc_INS_suicide;
                };

                if (alive _roadblocks) then {
                    if (!isnil "ALiVE_CIV_PLACEMENT_ROADBLOCKS") then {
                        {
                            // Reset "disable"-action on exisiting roadblocks at the objective once at mission start
                            if (_center distance _x < (_size + 50) && {count (nearestObjects [_x, ["ALIVE_DemoCharge_Remote_Ammo"],2]) < 2}) then {
                                [_x] call ALiVE_fnc_INS_addRoadblockHoldActionWhenReady;
                            };
                        } foreach ALiVE_CIV_PLACEMENT_ROADBLOCKS;
                    };
                };

                //Set default data
                //[_objective,"opcom_orders","none"] call AliVE_fnc_HashSet;
                //[_objective,"tacom_state","none"] call AliVE_fnc_HashSet;
                //[_objective,"opcom_state","unassigned"] call AliVE_fnc_HashSet;
                //[_objective,"section",[]] call AliVE_fnc_HashSet;
                [_objective,"objectiveType",[_objective,"objectiveType","MIL"] call AliVE_fnc_HashGet] call AliVE_fnc_HashSet;

                // debug ---------------------------------------
                if (_debug) then {
                    GET_OBJECTIVE_DEBUG_MARKER(_args) setMarkerColor "ColorWhite";
                };
                // debug ---------------------------------------

            //} call CBA_fnc_DirectCall;

            _args = [_logic,"objectives",[]] call ALIVE_fnc_hashGet;
        };
        _result = _args;
    };

    case "removeObjective": {
        if !(isServer) exitwith {[_logic,_operation,_args] remoteExec ["ALiVE_fnc_OPCOM",2]};

        if (isnil "_args") then {
            _result = [_logic,"objectives",[]] call ALIVE_fnc_hashGet;
        } else {
            ASSERT_TRUE(_args isequaltype "", str _args);

            private _objectiveID = _args;

            private _objectives = [_logic,"objectives", []] call ALiVE_fnc_HashGet;
            private _objectivesByID = [_logic,"objectivesByID"] call ALiVE_fnc_HashGet;
            private _objective = _objectivesByID get _objectiveID;
            private _objectiveIndex = if (isNil "_objective") then {
                -1
            } else {
                _objectives findIf { _x isEqualRef _objective }
            };

            if (_objectiveIndex != -1) then {
                private _section = [_objective,"section",[]] call ALiVE_fnc_HashGet;
                private _manualTask = [_objective,"manualTask",false] call ALiVE_fnc_HashGet;

                [_objective,"deleted", true] call ALiVE_fnc_hashSet;
                ALiVE_frontDirty = true;

                if (_manualTask) then {
                    // Remove transient objectives from the indexes first so
                    // profile cleanup cannot reset them and emit a second,
                    // contradictory completion event.
                    _objectives deleteAt _objectiveIndex;
                    _objectivesByID deleteAt _objectiveID;
                    { [_logic,"resetProfileOrders", _x] call ALiVE_fnc_OPCOM } forEach (+_section);
                } else {
                    { [_logic,"resetProfileOrders", _x] call ALiVE_fnc_OPCOM } forEach (+_section);
                    [_logic,"resetObjective", _objectiveID] call ALiVE_fnc_OPCOM;

                    _objectives deleteAt _objectiveIndex;
                    _objectivesByID deleteAt _objectiveID;
                };
            };

            // clean up markers

            deleteMarker GET_OBJECTIVE_DEBUG_MARKER(_objectiveID);

            private _controlType = ([_logic, "controltype", ""] call ALiVE_fnc_HashGet); 
            if (_controlType == "asymmetric") then {
                {
                    deleteMarker _x;
                } forEach [
                    _objectiveID,
                    format ["%1_Hostility", _objectiveID],
                    format ["%1_actions", _objectiveID],
                    format ["hq_%1", _objectiveID],
                    format ["depot_%1", _objectiveID],
                    format ["factory_%1", _objectiveID],
                    format ["ambush_%1", _objectiveID],
                    format ["sabotage_%1", _objectiveID],
                    format ["ied_%1", _objectiveID],
                    format ["suicide_%1", _objectiveID],
                    format ["roadblocks_%1", _objectiveID]
                ];
            };

            _result = _objectives;
        };
    };

    case "reorderObjective": {
        if !(isServer) exitwith {[_logic,_operation,_args] remoteExec ["ALiVE_fnc_OPCOM",2]};

        _args params [
            ["_objectiveID", "", [""]],
            ["_newIndex", 0, [0]]
        ];

        private _objectives = [_logic,"objectives", []] call ALiVE_fnc_HashGet;
        private _objectivesByID = [_logic,"objectivesByID"] call ALiVE_fnc_HashGet;
        private _objective = _objectivesByID get _objectiveID;
        private _objectiveIndex = if (isNil "_objective") then {
            -1
        } else {
            _objectives findIf { _x isEqualRef _objective }
        };

        if (_objectiveIndex != -1) then {
            _newIndex = 0 max _newIndex min (count _objectives - 1);

            // in-place move on the live array reference. Array position is the
            // commander's de-facto priority queue (selectordersbystate picks the
            // first match per state), and every async consumer resolves
            // objectives by ID or hash reference, so reordering is safe mid-run.
            //
            // INVOKE UNSCHEDULED ONLY: the deleteAt+insert is two statements, so a
            // scheduler yield between them would let an observer (an OPCOM analyze
            // pass) transiently see the array with this objective absent, skipping
            // it for one cycle. The current callers are all unscheduled; a future
            // scheduled caller must wrap this op or make the move atomic.
            private _movedObjective = _objectives deleteAt _objectiveIndex;
            _objectives insert [_newIndex, [_movedObjective]];
        };

        _result = _objectives;
    };

    case "findReinforcementBase": {
            _AO = [];
            _FOB = [];
            {
                private ["_state","_orders"];

                _orders = [_x,"opcom_orders",""] call ALiVE_fnc_HashGet;
                _state = [_x,"opcom_state",""] call ALiVE_fnc_HashGet;

                if (_orders in ["attack","defend"]) then {_AO pushback _x} else {
                    if (_state in ["reserve","reserving","idle"]) then {
                        _FOB pushback _x;
                    };
                };
            } foreach ([_logic,"objectives",[]] call ALiVE_fnc_HashGet);

            if (count _FOB > 0 && {count _AO > 0}) then {
                _FOB = [_FOB,[[_AO select 0,"center",[0,0,0]] call ALiVE_fnc_HashGet],{_input0 distance ([_x,"center",[0,0,0]] call ALiVE_fnc_HashGet)},"ASCEND"] call ALiVE_fnc_SortBy;

                _result = _FOB select 0;
            } else {
                if (count _FOB > 0) then {
                    _result = _FOB select 0;
                };
            };

            // A commander holding nothing asked for no reinforcements at all, so once it lost or never took an
            // objective it was stuck with what it had (RSS7, 16 Nov: 4 groups against 286, its force pool untouched
            // all evening). It falls back to its Military Logistics module, else its own module, as long as that
            // spot is on land and no enemy stands within 800 m of it.
            if (isNil "_result") then {
                private _factions = [_logic, "factions", []] call ALiVE_fnc_HashGet;
                private _spots = [];
                if (!isNil "ALIVE_MLGlobalRegistry") then {
                    private _modules = [ALIVE_MLGlobalRegistry, "modules", [] call ALIVE_fnc_hashCreate] call ALIVE_fnc_hashGet;
                    {
                        private _mlFactions = [];
                        { _mlFactions append (_x param [1, []]) } forEach (_x getVariable ["factions", []]);
                        if (!isNull _x && {(_mlFactions arrayIntersect _factions) isNotEqualTo []}) then { _spots pushBack getPosATL _x };
                    } forEach (_modules select 2);
                };
                private _module = [_logic, "module", objNull] call ALiVE_fnc_HashGet;
                if (!isNull _module) then { _spots pushBack getPosATL _module };
                private _sidesEnemy = [_logic, "sidesenemy", []] call ALiVE_fnc_HashGet;
                {
                    private _spot = _x;
                    if (!surfaceIsWater _spot && {(_sidesEnemy findIf { ([_spot, 800, [_x, "entity"]] call ALIVE_fnc_getNearProfiles) isNotEqualTo [] }) < 0}) exitWith {
                        _result = [] call ALiVE_fnc_hashCreate;
                        [_result, "center", _spot] call ALiVE_fnc_hashSet;
                        [_result, "objectiveID", "fallback"] call ALiVE_fnc_hashSet;
                        ["OPCOM - %1 holds no objective; reinforcements come in at %2", [_logic, "opcomID", ""] call ALiVE_fnc_HashGet, _spot apply { round _x }] call ALiVE_fnc_dump;
                    };
                } forEach _spots;

                // Both overrun, the base taken: the nearest open ground to them, 1 to 6 km out, with no enemy within
                // 800 m. With only the spots themselves, a commander whose base had fallen never asked again (RSS7,
                // 17 Nov: six enemy groups within 800 m of BLUFOR's modules at Rasman, its force pool full).
                if (isNil "_result" && {_spots isNotEqualTo []}) then {
                    private _fnc_clear = { params ["_p"]; !surfaceIsWater _p && {(_sidesEnemy findIf { ([_p, 800, [_x, "entity"]] call ALIVE_fnc_getNearProfiles) isNotEqualTo [] }) < 0} };
                    private _found = [];
                    for "_r" from 1000 to 6000 step 1000 do {
                        {
                            private _from = _x;
                            { private _p = _from getPos [_r, _x]; if ([_p] call _fnc_clear) exitWith { _found = _p } } forEach [0, 45, 90, 135, 180, 225, 270, 315];
                            if (_found isNotEqualTo []) exitWith {};
                        } forEach _spots;
                        if (_found isNotEqualTo []) exitWith {};
                    };
                    if (_found isNotEqualTo []) then {
                        _result = [] call ALiVE_fnc_hashCreate;
                        [_result, "center", _found] call ALiVE_fnc_hashSet;
                        [_result, "objectiveID", "fallback"] call ALiVE_fnc_hashSet;
                        ["OPCOM - %1 holds no objective and its base is overrun; reinforcements come in at %2, %3 m from it", [_logic, "opcomID", ""] call ALiVE_fnc_HashGet, mapGridPosition _found, round (_found distance2D (_spots select 0))] call ALiVE_fnc_dump;
                    } else {
                        ["OPCOM - %1 holds no objective and has no open ground within 6 km of its base; no reinforcements can be called", [_logic, "opcomID", ""] call ALiVE_fnc_HashGet] call ALiVE_fnc_dumpR;
                    };
                };
            };
    };

    // A player's search-and-destroy or ambush order (NeisAEL on Discord, 17 Oct): the given groups are taken off the
    // commander's hands under a one-off objective, as addTask does, but given their orders here rather than through
    // TACOM, and handed back after _seconds (or when the objective has gone, the group dead).
    //   "sad":    to the place, then search and destroy within 150 m, weapons free, then stay there
    //   "ambush": to the place, then hide and hold fire (a hold that never completes on its own) until an enemy comes
    //             within 80 m or the group is already fighting, then fight
    // Both end in a hold that never completes, so the commander's sweep of finished orders doesn't hand the group back
    // early and turn the place into an ordinary objective. On hand-back the orders are cleared and the group set back
    // to its usual combat mode, so it doesn't sit there holding fire.
    case "addTimedTask": {
        _args params [["_type", "", [""]], ["_pos", [], [[]]], ["_section", [], [[]]], ["_seconds", 600, [0]]];
        if !(_type in ["sad", "ambush"]) exitWith {};
        if ((count _pos) < 2 || {_section isEqualTo []}) exitWith {};
        _section = (_section select {_x isEqualType ""}) arrayIntersect _section;

        private _objectivesByID = [_logic,"objectivesByID"] call ALiVE_fnc_HashGet;
        private _manualTaskSequence = [_logic,"manualTaskSequence",0] call ALiVE_fnc_HashGet;
        private _manualObjectiveID = "";
        while {
            _manualTaskSequence = _manualTaskSequence + 1;
            _manualObjectiveID = format ["%1_manual_%2",[_logic,"opcomID","OPCOM"] call ALiVE_fnc_HashGet,_manualTaskSequence];
            !(isNil {_objectivesByID get _manualObjectiveID})
        } do {};
        [_logic,"manualTaskSequence",_manualTaskSequence] call ALiVE_fnc_HashSet;

        _objective = [_logic,"addObjective",[_manualObjectiveID,_pos,100,"internal",100,"internal"]] call ALiVE_fnc_OPCOM;
        [_objective,"manualTask",true] call ALiVE_fnc_HashSet;
        [_objective,"manualSince",time] call ALiVE_fnc_HashSet;
        // the commander now counts these groups as busy and leaves them alone
        [_logic,"setObjectiveSection",[_objective,_section]] call ALiVE_fnc_OPCOM;

        {
            private _profile = [ALIVE_profileHandler,"getProfile",_x] call ALIVE_fnc_profileHandler;
            if (!isNil "_profile") then {
                [_profile,"clearWaypoints"] call ALIVE_fnc_profileEntity;
                [_profile,"clearActiveCommands"] call ALIVE_fnc_profileEntity;
                private _approach = _pos getPos [random 30, random 360];
                [_profile,"addWaypoint",[_approach,15,"MOVE","NORMAL",30,[],"NO CHANGE","NO CHANGE","AWARE"] call ALIVE_fnc_createProfileWaypoint] call ALIVE_fnc_profileEntity;
                if (_type == "sad") then {
                    [_profile,"addWaypoint",[_pos,150,"SAD","NORMAL",50,[],"LINE","RED","COMBAT"] call ALIVE_fnc_createProfileWaypoint] call ALIVE_fnc_profileEntity;
                    private _stay = [_pos,50,"HOLD","NORMAL",10,[],"NO CHANGE","RED","COMBAT"] call ALIVE_fnc_createProfileWaypoint;
                    [_stay,"statements",["false",""]] call ALiVE_fnc_hashSet;
                    [_profile,"addWaypoint",_stay] call ALIVE_fnc_profileEntity;
                } else {
                    private _hold = [_approach,0,"HOLD","LIMITED",10,[],"NO CHANGE","GREEN","STEALTH"] call ALIVE_fnc_createProfileWaypoint;
                    // never completes by itself, spawned or virtual: the group stays put until handed back
                    [_hold,"statements",["false",""]] call ALiVE_fnc_hashSet;
                    [_profile,"addWaypoint",_hold] call ALIVE_fnc_profileEntity;
                };
                // Integrate: a search and destroy is hunted with LAMBS; an ambush keeps off the radio
                ["order", [_x, _type, _pos, _manualObjectiveID, time + _seconds]] call ALiVE_fnc_lambs;
            };
        } forEach _section;

        // handed back on the clock; an ambush is sprung by enemies coming close
        [_logic, _manualObjectiveID, _section, _type, _seconds] spawn {
            params ["_logic", "_id", "_section", "_type", "_seconds"];
            private _until = time + _seconds;
            while { time < _until && {!isNil {([_logic,"objectivesByID"] call ALiVE_fnc_HashGet) get _id}} } do {
                sleep 5;
                // checked every time: a group that despawns and spawns again comes back holding fire
                if (_type == "ambush") then {
                    {
                        private _profile = [ALIVE_profileHandler,"getProfile",_x] call ALIVE_fnc_profileHandler;
                        if (!isNil "_profile" && {_profile select 2 select 1}) then {
                            private _g = _profile select 2 select 13;
                            if (_g isEqualType grpNull && {!isNull _g} && {combatMode _g != "RED"}) then {
                                private _leader = leader _g;
                                // a parked vehicle has no side of its own: only men, or vehicles with a live crew
                                private _near = (_leader nearEntities [["CAManBase","LandVehicle"], 80]) findIf {
                                    alive _x && {_x isKindOf "CAManBase" || {(crew _x) findIf {alive _x} > -1}} && {(side _g getFriend side _x) < 0.6}
                                } > -1;
                                if (_near || {behaviour _leader == "COMBAT"}) then {
                                    // where the group lives, which can be a headless client
                                    [_g, "RED"] remoteExec ["setCombatMode", groupOwner _g];
                                    [_g, "COMBAT"] remoteExec ["setBehaviour", groupOwner _g];
                                };
                            };
                        };
                    } forEach _section;
                };
            };
            if (!isNil {([_logic,"objectivesByID"] call ALiVE_fnc_HashGet) get _id}) then {
                // as releaseOrder does: the never-ending hold would otherwise keep the group there for good
                {
                    private _profile = [ALIVE_profileHandler,"getProfile",_x] call ALIVE_fnc_profileHandler;
                    if (!isNil "_profile") then {
                        [_profile,"clearWaypoints"] call ALIVE_fnc_profileEntity;
                        [_profile,"clearActiveCommands"] call ALIVE_fnc_profileEntity;
                        private _g = _profile select 2 select 13;
                        if (_profile select 2 select 1 && {_g isEqualType grpNull} && {!isNull _g}) then {
                            [_g, "YELLOW"] remoteExec ["setCombatMode", groupOwner _g];
                            [_g, "AWARE"] remoteExec ["setBehaviour", groupOwner _g];
                            [_g, "NORMAL"] remoteExec ["setSpeedMode", groupOwner _g];
                        };
                    };
                } forEach _section;
                [_logic,"removeObjective",_id] call ALiVE_fnc_OPCOM;
            };
        };

        _result = _objective;
    };

    case "addTask": {
        _args params [
            ["_operation", "", [""]],
            ["_pos", [], [[]]],
            ["_section", [], [[]]]
        ];

        if !(_operation in ["recon","capture","defend","reserve"]) exitWith {
            ["OPCOM addTask ignored unsupported operation %1",_operation] call ALiVE_fnc_Dump;
        };
        if ((count _pos) < 2) exitWith {
            ["OPCOM addTask ignored invalid position %1",_pos] call ALiVE_fnc_Dump;
        };

        // Manual orders own exactly the supplied profile IDs. Invalid entries are
        // discarded and duplicate IDs are collapsed before the request is queued.
        _section = (_section select {_x isEqualType ""}) arrayIntersect _section;

        _TACOM_FSM = [_logic,"TACOM_FSM"] call ALiVE_fnc_HashGet;
        if (isNil "_TACOM_FSM" || {_TACOM_FSM <= 0} || {completedFSM _TACOM_FSM}) exitWith {
            ["OPCOM addTask ignored because TACOM is unavailable"] call ALiVE_fnc_Dump;
        };

        private _objectivesByID = [_logic,"objectivesByID"] call ALiVE_fnc_HashGet;
        private _manualTaskSequence = [_logic,"manualTaskSequence",0] call ALiVE_fnc_HashGet;
        private _manualObjectiveID = "";
        while {
            _manualTaskSequence = _manualTaskSequence + 1;
            _manualObjectiveID = format ["%1_manual_%2",[_logic,"opcomID","OPCOM"] call ALiVE_fnc_HashGet,_manualTaskSequence];
            !(isNil {_objectivesByID get _manualObjectiveID})
        } do {};
        [_logic,"manualTaskSequence",_manualTaskSequence] call ALiVE_fnc_HashSet;

        _objective = [_logic,"addObjective",[_manualObjectiveID,_pos,100,"internal",100,"internal"]] call ALiVE_fnc_OPCOM;
        [_objective,"manualTask",true] call ALiVE_fnc_HashSet;
        // when it was given: empty until TACOM hands it its group, so cleanupduplicatesections waits before
        // taking one with no group left away
        [_objective,"manualSince",time] call ALiVE_fnc_HashSet;

        // The request is self-contained. TACOM assigns the supplied section only
        // when this FIFO entry reaches the head of its queue.
        private _tacomQueue = _TACOM_FSM getFSMVariable ["_TACOM_QUEUE",[]];
        _tacomQueue pushBack ["manual_order",[_operation,_objective,+_section]];
        _TACOM_FSM setFSMVariable ["_TACOM_QUEUE",_tacomQueue];

        _result = _objective;
    };

    case "pause": {
        if(isNil "_args") then {
            // if no new value was provided return current setting
            _args = [_logic,"pause",objNull,false] call ALIVE_fnc_OOsimpleOperation;
        } else {
                // if a new value was provided set groups list
                ASSERT_TRUE(typeName _args == "BOOL",str typeName _args);

                // a commander holding until Go stays paused until "go"
                if (!_args && {[_logic,"startPaused",false] call ALiVE_fnc_HashGet}) exitWith {
                    ["OPCOM %1 is holding until Go: resume ignored", [_logic, "logName", [_logic,"side",""] call ALiVE_fnc_HashGet] call ALiVE_fnc_HashGet] call ALiVE_fnc_dump;
                };

                // Nothing to release on a commander that is not paused. A player joining resumes the modules from an
                // event handler, which cannot wait for a commander still starting up.
                if (!_args && {!([_logic,"pause",objNull,false] call ALIVE_fnc_OOsimpleOperation)}) exitWith {};

                // A commander still starting is waited for, 10 minutes at most. One that stopped its own start never gets
                // there, and Server Save and Exit waited here for good (#1370)
                private _running = {[_logic,"startupComplete",false] call ALiVE_fnc_HashGet && {([_logic,"OPCOM_FSM",-1] call ALiVE_fnc_HashGet) > -1} && {!isNil {([_logic,"OPCOM_FSM",-1] call ALiVE_fnc_HashGet) getFSMVariable "_pause"}}};
                private _waitFrom = diag_tickTime;
                waituntil {call _running || {[_logic,"startAborted",false] call ALiVE_fnc_HashGet} || {diag_tickTime - _waitFrom > 600}};
                if !(call _running) exitWith {
                    [
                        ["OPCOM %1 had not started after 10 minutes, so it isn't paused", "OPCOM %1 never started, so there is nothing to pause"] select ([_logic,"startAborted",false] call ALiVE_fnc_HashGet),
                        [_logic, "logName", [_logic,"side",""] call ALiVE_fnc_HashGet] call ALiVE_fnc_HashGet
                    ] call ALiVE_fnc_dump;
                    // a resume still counts: its FSMs read this when they start
                    if (!_args) then { [_logic,"pause",false] call ALiVE_fnc_HashSet };
                    _args = false;
                };

                private ["_state"];

                _state = [_logic,"pause",objNull,false] call ALIVE_fnc_OOsimpleOperation;
                if (_state && _args) exitwith {};

                //Set value
                _args = [_logic,"pause",_args,false] call ALIVE_fnc_OOsimpleOperation;

                _OPCOM_FSM = [_logic,"OPCOM_FSM",-1] call ALiVE_fnc_HashGet;
                _TACOM_FSM = [_logic,"TACOM_FSM",-1] call ALiVE_fnc_HashGet;

                _TACOM_FSM setFSMvariable ["_pause",_args];
                _OPCOM_FSM setFSMvariable ["_pause",_args];

                ["Pausing state of %1 instance set to %2!",QMOD(ADDON),_args] call ALiVE_fnc_dump;
        };
        _result = _args;
    };

    case "stop": {
        private ["_opcomID","_opcomFSM","_tacomFSM"];

        _opcomID = [_logic,"opcomID",""] call ALiVE_fnc_HashGet;
        _opcomFSM = [_logic, "OPCOM_FSM",-1] call ALiVE_fnc_HashGet;
        _tacomFSM = [_logic, "TACOM_FSM",-1] call ALiVE_fnc_HashGet;

        if (_tacomFSM != -1) then {
            _tacomFSM setFSMvariable ["_exitFSM",true];
            _tacomFSM setFSMvariable ["_busy",false];
            waituntil {sleep 1; isnil {[_this select 0, "TACOM_FSM"] call ALiVE_fnc_HashGet}};
        };
        if (_opcomFSM != -1) then {
            _opcomFSM setFSMvariable ["_exitFSM",true];
            _opcomFSM setFSMvariable ["_busy",false];
            waituntil {sleep 1; isnil {[_this select 0, "OPCOM_FSM"] call ALiVE_fnc_HashGet}};
        };

        ["OPCOM stopped..."] call ALiVE_fnc_dump;

        _result = true;
    };

    case "createhashobject": {
        if (isServer) then {
            _result = [] call ALIVE_fnc_hashCreate;
            [_result,"super"] call ALIVE_fnc_hashRem;
            [_result,"class"] call ALIVE_fnc_hashRem;
        };
    };

    case "parseTaskProfileCountOverrides": {
        private _overrides = [] call ALIVE_fnc_hashCreate;

        if (isNil "_args") exitWith {
            _result = _overrides;
        };

        private _entries = _args;
        if (_entries isEqualType "") then {
            if (_entries == "") exitWith {
                _result = _overrides;
            };

            // text that is not a list (a bracket short) compiles to nothing and left _entries
            // undefined, an error on screen at mission start rather than the override ignored
            private _text = _entries;
            _entries = call compile _text;
            if (isNil "_entries") then {
                ["ALiVE OPCOM: a typed override is not a list and is ignored, check its brackets: %1", _text] call ALiVE_fnc_dump;
            };
        };

        if (isNil "_entries" || {!(_entries isEqualType [])}) exitWith {
            _result = _overrides;
        };

        {
            if (_x isEqualType [] && {count _x >= 2}) then {
                private _taskRaw = _x select 0;
                private _count = _x select 1;

                if (_taskRaw isEqualType "" && {_taskRaw != ""} && {_count isEqualType 0} && {_count >= 0}) then {
                    private _task = toLower _taskRaw;
                    [_overrides,_task,floor _count] call ALiVE_fnc_hashSet;
                };
            };
        } forEach _entries;

        _result = _overrides;
    };

    case "parseTaskProfileTypeOverrides": {
        private _overrides = [] call ALIVE_fnc_hashCreate;

        if (isNil "_args") exitWith {
            _result = _overrides;
        };

        private _entries = _args;
        if (_entries isEqualType "") then {
            if (_entries == "") exitWith {
                _result = _overrides;
            };

            // text that is not a list (a bracket short) compiles to nothing and left _entries
            // undefined, an error on screen at mission start rather than the override ignored
            private _text = _entries;
            _entries = call compile _text;
            if (isNil "_entries") then {
                ["ALiVE OPCOM: a typed override is not a list and is ignored, check its brackets: %1", _text] call ALiVE_fnc_dump;
            };
        };

        if (isNil "_entries" || {!(_entries isEqualType [])}) exitWith {
            _result = _overrides;
        };

        {
            if (_x isEqualType [] && {count _x >= 2}) then {
                private _taskRaw = _x select 0;
                private _rawTypes = _x select 1;
                private _types = [];

                if (_taskRaw isEqualType "" && {_taskRaw != ""} && {_rawTypes isEqualType []}) then {
                    private _task = toLower _taskRaw;
                    {
                        if (_x isEqualType "") then {
                            private _type = switch (toLower _x) do {
                                case "infantry": {"infantry"};
                                case "motorized": {"motorized"};
                                case "mechanized": {"mechanized"};
                                case "armored": {"armored"};
                                case "artillery": {"artillery"};
                                case "aaa": {"AAA"};
                                case "air": {"air"};
                                case "sea": {"sea"};
                                default {""};
                            };

                            if (_type != "") then {
                                _types pushBackUnique _type;
                            };
                        };
                    } forEach _rawTypes;

                    if (count _rawTypes == 0 || {count _types > 0}) then {
                        [_overrides,_task,_types] call ALiVE_fnc_hashSet;
                    };
                };
            };
        } forEach _entries;

        _result = _overrides;
    };

    case "normalizeAsymmetricInstallationType": {
        if (isNil "_args" || {!(_args isEqualType "")}) exitWith {
            _result = "";
        };

        _result = switch (toLower _args) do {
            case "hq";
            case "recruit";
            case "recruitmenthq";
            case "recruitment_hq": {"HQ"};
            case "depot": {"depot"};
            case "factory";
            case "iedfactory";
            case "ied_factory": {"factory"};
            case "ied": {"ied"};
            case "roadblock";
            case "roadblocks": {"roadblocks"};
            default {""};
        };
    };

    case "parseAsymmetricInstallationCountOverrides": {
        private _overrides = [] call ALIVE_fnc_hashCreate;

        if (isNil "_args") exitWith {
            _result = _overrides;
        };

        private _entries = _args;
        if (_entries isEqualType "") then {
            if (_entries == "") exitWith {
                _result = _overrides;
            };

            // text that is not a list (a bracket short) compiles to nothing and left _entries
            // undefined, an error on screen at mission start rather than the override ignored
            private _text = _entries;
            _entries = call compile _text;
            if (isNil "_entries") then {
                ["ALiVE OPCOM: a typed override is not a list and is ignored, check its brackets: %1", _text] call ALiVE_fnc_dump;
            };
        };

        if (isNil "_entries" || {!(_entries isEqualType [])}) exitWith {
            _result = _overrides;
        };

        {
            if (_x isEqualType [] && {count _x >= 2}) then {
                private _rawType = _x select 0;
                private _count = _x select 1;

                if (_rawType isEqualType "" && {_rawType != ""} && {_count isEqualType 0} && {_count >= 0}) then {
                    private _type = [_logic, "normalizeAsymmetricInstallationType", _rawType] call ALiVE_fnc_OPCOM;

                    if (_type != "") then {
                        [_overrides, _type, floor _count] call ALiVE_fnc_hashSet;
                    };
                };
            };
        } forEach _entries;

        _result = _overrides;
    };

    case "createAsymmetricInstallation": {
        if !(isServer) exitWith {
            _result = false;
        };

        _args params [
            ["_type", "", [""]],
            ["_target", [0,0,0], [[], objNull]],
            ["_useClosestBuilding", false, [true]],
            ["_objectiveRef", objNull, [objNull, [], "", []]]
        ];

        private _installationType = [_logic, "normalizeAsymmetricInstallationType", _type] call ALiVE_fnc_OPCOM;
        if (_installationType == "") exitWith {
            _result = false;
        };

        if (([_logic, "controltype", ""] call ALiVE_fnc_HashGet) != "asymmetric") exitWith {
            _result = false;
        };

        // Installation Types (#1081): every installation the commander creates comes through here
        if !([_logic, ["recruit", toLower _installationType] select (_installationType != "HQ")] call ALiVE_fnc_INS_typeAllowed) exitWith {
            _result = false;
        };

        private _anchorPos = [];
        if (_target isEqualType objNull) then {
            if (!isNull _target) then {
                _anchorPos = getPosATL _target;
            };
        } else {
            if (_target isEqualType [] && {count _target >= 2}) then {
                _anchorPos = +_target;
            };
        };

        if (_anchorPos isEqualTo []) exitWith {
            _result = false;
        };

        private _objectiveSearchPos = +_anchorPos;
        private _objective = [];

        if !isNil "_objectiveRef" then {
            if ([_objectiveRef] call ALIVE_fnc_isHash) then {
                _objective = _objectiveRef;
            } else {
                if (_objectiveRef isEqualType "" && {_objectiveRef != ""}) then {
                    _objective = [_logic, "getObjectiveByID", _objectiveRef] call ALiVE_fnc_OPCOM;
                } else {
                    if (_objectiveRef isEqualType [] && {count _objectiveRef >= 2}) then {
                        _objectiveSearchPos = +_objectiveRef;
                    };
                };
            };
        };

        if !([_objective] call ALIVE_fnc_isHash) then {
            private _nearestDistance = -1;

            {
                private _candidateCenter = [_x, "center", []] call ALiVE_fnc_HashGet;

                if !(_candidateCenter isEqualTo []) then {
                    private _distance = _objectiveSearchPos distance2D _candidateCenter;
                    if (_nearestDistance < 0 || {_distance < _nearestDistance}) then {
                        _nearestDistance = _distance;
                        _objective = _x;
                    };
                };
            } foreach ([_logic, "objectives", []] call ALiVE_fnc_HashGet);
        };

        if !([_objective] call ALIVE_fnc_isHash) exitWith {
            _result = false;
        };

        private _objectiveID = [_objective, "objectiveID", ""] call ALiVE_fnc_HashGet;
        private _center = [_objective, "center", []] call ALiVE_fnc_HashGet;
        private _size = [_objective, "size", 0] call ALiVE_fnc_HashGet;
        if (_objectiveID == "" || {_center isEqualTo []}) exitWith {
            _result = false;
        };

        private _existing = [_logic, "convertObject", [_objective, _installationType, []] call ALiVE_fnc_HashGet] call ALiVE_fnc_OPCOM;
        if (alive _existing) exitWith {
            _result = false;
        };

        private _factions = [_logic, "factions", ["OPF_F"]] call ALiVE_fnc_HashGet;
        if (count _factions == 0) then {
            _factions = ["OPF_F"];
        };

        private _sidesEnemy = [_logic, "sidesenemy", ["WEST"]] call ALiVE_fnc_HashGet;
        private _CQB = [_logic, "CQB", []] call ALiVE_fnc_HashGet;
        _CQB = +_CQB;
        {
            _CQB set [_foreachIndex, [[],"convertObject", _x] call ALiVE_fnc_OPCOM];
        } foreach _CQB;

        private _agents = [_objective, "agents", []] call ALiVE_fnc_HashGet;
        if (_agents isEqualTo [] && {!isNil "ALIVE_sectorGrid"} && {!isNil "ALIVE_agentHandler"}) then {
            private _sector = [ALIVE_sectorGrid, "positionToSector", _center] call ALIVE_fnc_sectorGrid;
            private _sectorData = [_sector, "data", ["", [], [], nil]] call ALIVE_fnc_hashGet;

            if ("clustersCiv" in (_sectorData select 1)) then {
                private _civClusters = [_sectorData, "clustersCiv"] call ALIVE_fnc_hashGet;
                private _settlementClusters = [_civClusters, "settlement", []] call ALIVE_fnc_hashGet;
                private _agentClusterData = [ALIVE_agentHandler, "agentsByCluster", ["", [], [], nil]] call ALiVE_fnc_hashGet;

                if (count _settlementClusters > 0) then {
                    _settlementClusters = [_settlementClusters, [_center], {_Input0 distance (_x select 0)}, "ASCEND"] call ALiVE_fnc_SortBy;
                    _agents = ([_agentClusterData, _settlementClusters select 0 select 1, ["", [], [], nil]] call ALiVE_fnc_HashGet) select 1;
                    [_objective, "agents", _agents] call ALiVE_fnc_HashSet;
                };
            };
        };

        private _spawnPos = +_anchorPos;
        private _selectedTarget = objNull;
        private _created = false;

        if (_installationType in ["HQ", "factory", "depot"]) then {
            private _locallyUsedBuildings = [];
            private _externallyUsedBuildings = [];

            {
                private _occupied = [_logic, "convertObject", [_objective, _x, []] call ALiVE_fnc_HashGet] call ALiVE_fnc_OPCOM;
                if (alive _occupied) then {
                    _locallyUsedBuildings pushBackUnique _occupied;
                };
            } foreach ["factory", "HQ", "depot"];

            {
                private _candidateObjective = _x;
                if (([_candidateObjective, "objectiveID", ""] call ALiVE_fnc_HashGet) != _objectiveID) then {
                    {
                        private _occupied = [_logic, "convertObject", [_candidateObjective, _x, []] call ALiVE_fnc_HashGet] call ALiVE_fnc_OPCOM;
                        if (alive _occupied) then {
                            _externallyUsedBuildings pushBackUnique _occupied;
                        };
                    } foreach ["factory", "HQ", "depot"];
                };
            } foreach ([_logic, "objectives", []] call ALiVE_fnc_HashGet);

            // The nearest suitable building to the anchor that no objective uses; failing that, the nearest
            // one only this objective uses. Found nearest first, stopping at the first that passes, rather than
            // checking every building in the objective and sorting them (the same choice, far fewer checks).
            if (_target isEqualType objNull && {!isNull _target} && {alive _target} && {!(_target in _externallyUsedBuildings)} && {[_target] call ALiVE_fnc_INS_buildingSuitable}) then {
                _selectedTarget = _target;
            };

            if (isNull _selectedTarget) then {
                private _nearest = [_center, _size, 1, _anchorPos, _externallyUsedBuildings + _locallyUsedBuildings] call ALiVE_fnc_INS_filterObjectiveBuildings;
                if (_nearest isEqualTo []) then {
                    _nearest = [_center, _size, 1, _anchorPos, _externallyUsedBuildings] call ALiVE_fnc_INS_filterObjectiveBuildings;
                };
                if (_nearest isNotEqualTo []) then {
                    if (_useClosestBuilding || {(_anchorPos distance2D (_nearest select 0)) <= 15}) then {
                        _selectedTarget = _nearest select 0;
                    };
                };
            };

            if (alive _selectedTarget) then {
                _spawnPos = getPosATL _selectedTarget;
                [_objective, _installationType, [[],"convertObject", _selectedTarget] call ALiVE_fnc_OPCOM] call ALiVE_fnc_HashSet;
                _created = true;
            };
        } else {
            if (_installationType == "ied") then {
                if !(isnil "ALiVE_MIL_IED") then {
                    private _placeholders = ((nearestobjects [_spawnPos, ["Static"], 150]) + (_spawnPos nearRoads 150));
                    if (count _placeholders > 0) then {
                        _selectedTarget = _placeholders select 0;
                    } else {
                        _selectedTarget = _spawnPos nearestObject "building";
                    };
                    [_objective, "ied", [[],"convertObject", _selectedTarget] call ALiVE_fnc_OPCOM] call ALiVE_fnc_HashSet;
                    _created = true;
                };
            } else {
                if (_installationType == "roadblocks") then {
                    private _roadblockCap = ceil (_size / 200);
                    private _existingRoadblockCount = if (isnil "ALiVE_CIV_PLACEMENT_ROADBLOCKS") then {
                        0
                    } else {
                        {_spawnPos distance _x < _size} count ALiVE_CIV_PLACEMENT_ROADBLOCKS
                    };

                    if (_existingRoadblockCount < _roadblockCap) then {
                        private _roadblockFaction = [_spawnPos, _size] call ALiVE_fnc_getDominantFaction;

                        if !(isNil "_roadblockFaction") then {
                            private _candidateRoads = _spawnPos nearRoads (_size + 20);
                            // All three have to hold, as in createRoadblock: with OR almost every road passed.
                            _candidateRoads = _candidateRoads select {
                                _x distance _spawnPos >= (_size - 10) && {isOnRoad _x} && {(str _x) find "invisible" == -1}
                            };

                            private _existingRoadblocks = if (isnil "ALiVE_CIV_PLACEMENT_ROADBLOCKS") then {[]} else {ALiVE_CIV_PLACEMENT_ROADBLOCKS};
                            private _viableRoadIndex = _candidateRoads findIf {
                                private _road = _x;

                                ({_road distance _x < 100} count _existingRoadblocks) == 0
                                && {isOnRoad _road}
                                && {count (roadsConnectedTo _road) > 0}
                                && {((nearestBuilding position _road) distance2D position _road) >= 20}
                                && {!(position _road isFlatEmpty [-1, -1, 0.3, 10, -1] isEqualTo [])}
                            };

                            if (_viableRoadIndex >= 0) then {
                                [_objective, "roadblocks", [[],"convertObject", _spawnPos nearestObject "building"] call ALiVE_fnc_OPCOM] call ALiVE_fnc_HashSet;
                                _created = true;
                            };
                        };
                    };
                };
            };
        };

        if !_created exitWith {
            _result = false;
        };

        private _faction = selectRandom _factions;
        switch (_installationType) do {
            case "factory": {
                [time, _center, _objectiveID, _size, _faction, _selectedTarget, _sidesEnemy, _agents, +_CQB] spawn ALiVE_fnc_INS_factory;
            };
            case "depot": {
                [time, _center, _objectiveID, _size, _faction, _selectedTarget, _sidesEnemy, _agents, +_CQB] spawn ALiVE_fnc_INS_depot;
            };
            case "HQ": {
                [time, _center, _objectiveID, _size, _faction, _selectedTarget, _sidesEnemy, _agents, +_CQB] spawn ALiVE_fnc_INS_recruit;
            };
            case "ied": {
                [time, _spawnPos, _objectiveID, _size, _faction, _selectedTarget, _sidesEnemy, _agents] spawn ALiVE_fnc_INS_ied;
            };
            case "roadblocks": {
                [time, _spawnPos, _objectiveID, _size, _faction, objNull, _sidesEnemy, _agents, +_CQB, _logic call ALiVE_fnc_INS_roadblockGuns] spawn ALiVE_fnc_INS_roadblocks;
            };
        };

        _result = true;
    };

    case "seedAsymmetricInstallations": {
        if (isNil "_args") then {
            _args = [_logic, "objectives", []] call ALiVE_fnc_HashGet;
        };

        private _objectives = _args;
        private _debug = [_logic, "debug", false] call ALiVE_fnc_HashGet;
        private _handledObjectiveIDs = [];
        private _processedSources = [];

        {
            private _objective = _x;
            private _sourceKey = [_objective, "asymmetricInstallationOverrideSource", ""] call ALiVE_fnc_HashGet;
            private _overrides = [_objective, "asymmetricInstallationCountOverrides", []] call ALiVE_fnc_HashGet;

            if (_sourceKey != "" && {[_overrides] call ALIVE_fnc_isHash} && {count (_overrides select 1) > 0} && {!(_sourceKey in _processedSources)}) then {
                _processedSources pushBack _sourceKey;

                private _groupObjectives = [];
                {
                    if (([_x, "asymmetricInstallationOverrideSource", ""] call ALiVE_fnc_HashGet) == _sourceKey) then {
                        _groupObjectives pushBack _x;
                        private _groupObjectiveID = [_x, "objectiveID", ""] call ALiVE_fnc_HashGet;
                        if (_groupObjectiveID != "") then {
                            _handledObjectiveIDs pushBackUnique _groupObjectiveID;
                        };
                    };
                } foreach _objectives;

                {
                    private _installationType = _x;
                    private _requestedCount = [_overrides, _installationType, 0] call ALiVE_fnc_HashGet;
                    private _createdCount = 0;
                    private _usedObjectiveIDs = [];

                    if (_requestedCount > 0) then {
                        {
                            private _objectiveCandidate = _x;
                            private _candidateObjectiveID = [_objectiveCandidate, "objectiveID", ""] call ALiVE_fnc_HashGet;

                            if (_createdCount < _requestedCount && {!(_candidateObjectiveID in _usedObjectiveIDs)}) then {
                                private _createdInstallation = [_logic, "createAsymmetricInstallation", [_installationType, [_objectiveCandidate, "center", []] call ALiVE_fnc_HashGet, _installationType in ["HQ", "depot", "factory"], _objectiveCandidate]] call ALiVE_fnc_OPCOM;

                                if (_createdInstallation) then {
                                    _createdCount = _createdCount + 1;
                                    _usedObjectiveIDs pushBack _candidateObjectiveID;
                                };
                            };
                        } foreach _groupObjectives;
                    };

                    if (_debug && {_requestedCount > _createdCount}) then {
                        ["OPCOM asymmetric installation overrides requested %1 %2 installations but only placed %3.", _requestedCount, _installationType, _createdCount] call ALiVE_fnc_dump;
                    };
                } foreach ["HQ", "factory", "depot", "ied", "roadblocks"];
            };
        } foreach _objectives;

        _result = _handledObjectiveIDs;
    };

    case "getTaskProfileCount": {
        _args params [
            ["_task","",[""]],
            ["_default",0,[0]],
            ["_fallbackTask","",[""]]
        ];

        _result = _default;

        private _overrides = [_logic,"taskProfileCountOverrides",[]] call ALiVE_fnc_hashGet;
        if !([_overrides] call ALIVE_fnc_isHash) exitWith {};

        private _taskOverride = [_overrides, toLower _task] call ALiVE_fnc_hashGet;
        if (!isnil "_taskOverride" && {_taskOverride isEqualType 0}) exitwith {
            _result = _taskOverride;
        };

        private _fallbackTaskOverride = [_overrides, toLower _fallbackTask] call ALiVE_fnc_hashGet;
        if (!isnil "_fallbackTaskOverride" && {_fallbackTaskOverride isEqualType 0}) exitwith {
            _result = _fallbackTaskOverride;
        };
    };

    case "getTaskProfileTypes": {
        _args params [
            ["_task","",[""]],
            ["_default",[],[[]]],
            ["_fallbackTask","",[""]]
        ];

        _result = +_default;

        private _overrides = [_logic,"taskProfileTypeOverrides",[]] call ALiVE_fnc_hashGet;
        if !([_overrides] call ALIVE_fnc_isHash) exitWith {};

        private _found = false;
        {
            if (!_found) then {
                private _taskKey = toLower _x;

                if (_taskKey != "") then {
                    private _override = [_overrides,_taskKey,"__ALIVE_MISSING__"] call ALiVE_fnc_hashGet;

                    if (_override isEqualType []) then {
                        _result = +_override;
                        _found = true;
                    };
                };
            };
        } forEach [_task,_fallbackTask];
    };

    case "convertObject": {
        private ["_object"];

        if !(isNil "_args") then {
            if (typeName _args == "ARRAY") then {

                _object = objNull;

                if (count _args == 2) then {
                    _object = (_args select 0) nearestObject (_args select 1);

                    if (isnil "_object" || {!alive _object}) then {
                        _objects = (_args select 0) nearEntities [_args select 1,1];

                        if (count _objects > 0) then {_object = _objects select 0};
                    };
                };
            } else {
                if(typeName _args == "OBJECT") then {
                    if (alive _args) then {_object = [[getposATL _args select 0,getposATL _args select 1],typeOf _args]} else {_object = []};
                };
            };
            _result = _object;
        };
    };

    case "saveData": {
        private ["_objectives","_exportObjectives","_objective","_objectiveID","_exportObjective","_objectivesGlobal","_save","_messages","_message","_saveResult"];

        if (isServer && {!isNil "ALIVE_sys_data"} && {!ALIVE_sys_data_DISABLED}) then {

            private ["_exportProfiles","_async","_missionName"];

            if(ALiVE_SYS_DATA_DEBUG_ON) then {
                ["OPCOM - SAVE DATA TRIGGERED"] call ALiVE_fnc_dump;
            };

            _result = [false,[]];
            // the intel picture (Battlefield Recon) is rebuilt as it is needed, so it is never saved
            _blacklist = ["code","actions","intel","intelMarked","intelMarkLast","intelExploitedAt","intelExploitText","intelGoBy","intelLookUntil","intelLooks"];

            //Save only every 60 seconds, bad hack because of this http://dev.withsix.com/issues/74321
            //For normal each instance would save their own objectives but the hack collects all objectives of all OPCOMs on one save, FIFO principle
            if (isnil QGVAR(OBJECTIVES_DB_SAVE) || {!(isnil QGVAR(OBJECTIVES_DB_SAVE)) && {time - (GVAR(OBJECTIVES_DB_SAVE) select 1) > 300}}) then {

                _objectivesGlobal = [];
                // objectives set by players, Zeus or the War Room are kept only when C2ISTAR's Keep Player
                // Objectives Across Saves is on; timed orders (recon, search and destroy, ambush) never are
                private _keepPlayer = missionNamespace getVariable ["ALiVE_c2istar_keepObjectives", false];
                {
                    if ([_x,"persistent",false] call ALIVE_fnc_HashGet) then {
                        // a player FOB's objective is saved with the FOB and re-added by Player FOBs on load, so
                        // saving it here too would give the commander two of it after a restart
                        _objectivesGlobal = _objectivesGlobal + (([_x, "objectives",[]] call ALiVE_fnc_HashGet) select {(_keepPlayer || {!([_x,"playerCreated",false] call ALiVE_fnc_HashGet)}) && {!([_x,"manualTask",false] call ALiVE_fnc_HashGet)} && {([_x,"fobID",""] call ALiVE_fnc_HashGet) == ""}});
                    };
                } foreach OPCOM_INSTANCES;

                GVAR(OBJECTIVES_DB_SAVE) = [_objectivesGlobal,time];
                if (ALiVE_SYS_DATA_DEBUG_ON) then {
                    {
                        ["OPCOM - SAVE DATA Objective prepared for DB: %1",_x] call ALiVE_fnc_dump;
                    } foreach (GVAR(OBJECTIVES_DB_SAVE) select 0);
                };
                _save = true;
            };
            // the 5 minute gate covers the shared objective save only; every commander's own records
            // (starting forces, HVT, operation state, ship) are written below on every save (#1124)
            private _saveObjectives = !isNil "_save";
            if (_saveObjectives && {count (GVAR(OBJECTIVES_DB_SAVE) select 0) == 0}) then {
                ["SAVE OPCOM DATA Dataset is empty, not saving objectives...!"] call ALiVE_fnc_dump;
                _saveObjectives = false;
            };
            if (isNil "_save") then {
                ["OPCOM - SAVE DATA objectives already saved in the last 5 minutes, saving %1's own records only", [_logic, "opcomID", ""] call ALiVE_fnc_HashGet] call ALiVE_fnc_dump;
            };

            if(ALiVE_SYS_DATA_DEBUG_ON) then {
                ["OPCOM - SAVE DATA - SYS DATA EXISTS"] call ALiVE_fnc_dump;
            };

            if (isNil QGVAR(DATAHANDLER)) then {

                if(ALiVE_SYS_DATA_DEBUG_ON) then {
                    ["OPCOM - CREATE DATA HANDLER!"] call ALiVE_fnc_dump;
                };

                GVAR(DATAHANDLER) = [nil, "create"] call ALIVE_fnc_Data;
                [GVAR(DATAHANDLER),"storeType",true] call ALIVE_fnc_Data;
                };

            _async = false; // Wait for response from server
            _missionName = ([""] call ALiVE_fnc_storeKeys) select 0; // group, mission and map

            if (_saveObjectives) then {
                _exportObjectives = [] call ALIVE_fnc_hashCreate;

                // each commander's type goes with its objectives, so a load can tell the type was changed in Eden since
                // with its side and factions, so a commander whose module is moved in Eden can find them again (loadObjectivesDB)
                private _typeByID = OPCOM_INSTANCES apply { [[_x,"opcomID",""] call ALiVE_fnc_HashGet, [_x,"controltype",""] call ALiVE_fnc_HashGet, [_x,"side",""] call ALiVE_fnc_HashGet, [_x,"factions",[]] call ALiVE_fnc_HashGet] };

                {
                    _objective = _x;
                    _objectiveID = [_objective,"objectiveID",""] call ALiVE_fnc_HashGet;

                    _exportObjective = [_objective, [], []] call ALIVE_fnc_hashCopy;

                    if([_exportObjective, "_rev"] call ALIVE_fnc_hashGet == "") then {
                        [_exportObjective, "_rev"] call ALIVE_fnc_hashRem;
                    };

                    {[_exportObjective, _x] call ALIVE_fnc_hashRem} foreach _blacklist;

                    private _ownerID = [_objective,"opcomID",""] call ALiVE_fnc_HashGet;
                    private _owner = _typeByID findIf { (_x select 0) == _ownerID };
                    if (_owner >= 0) then {
                        ((_typeByID select _owner) select [1, 3]) params ["_savedType", "_savedSide", "_savedFactions"];
                        [_exportObjective, "savedType", _savedType] call ALIVE_fnc_hashSet;
                        [_exportObjective, "savedSide", _savedSide] call ALIVE_fnc_hashSet;
                        [_exportObjective, "savedFactions", +_savedFactions] call ALIVE_fnc_hashSet;
                    };

                    [_exportObjectives, _objectiveID, _exportObjective] call ALIVE_fnc_hashSet;

                    if(ALiVE_SYS_DATA_DEBUG_ON) then {
                        ["OPCOM - EXPORT READY OBJECTIVE:"] call ALiVE_fnc_dump;
                        _exportObjective call ALIVE_fnc_inspectHash;
                    };


                } forEach (GVAR(OBJECTIVES_DB_SAVE) select 0);


                _message = format["ALiVE OPCOM - Preparing to save %1 objectives..",count(_exportObjectives select 1)];
                _messages = _result select 1;
                _messages pushback _message;

                if(ALiVE_SYS_DATA_DEBUG_ON) then {
                    ["OPCOM - SAVE DATA NOW - MISSION NAME: %1! PLEASE WAIT...",_missionName] call ALiVE_fnc_dump;
                };

                _saveResult = [GVAR(DATAHANDLER), "bulkSave", ["mil_opcom", _exportObjectives, _missionName, _async]] call ALIVE_fnc_Data;
                _result set [0,_saveResult];

                _message = format["ALiVE OPCOM - Save Result: %1",_saveResult];
                _messages = _result select 1;
                _messages pushback _message;
            };

            // Save starting forces (every session to allow users to modify the array and persist it)
            if (!isnil {[_logic,"startForceStrength"] call ALiVE_fnc_HashGet}) then {
                private _key = format ["%1-OPCOM_%2-starting-forces", _missionName, [_logic, "opcomID"] call CBA_fnc_hashGet];
                private _prev = [GVAR(DATAHANDLER), "read", ["mil_opcom", [], _key]] call ALIVE_fnc_Data;

                private _startForceStrength = [_logic,"startForceStrength"] call ALiVE_fnc_HashGet;
                private _data = [[["data", _startForceStrength]]] call CBA_fnc_hashCreate;
                private _base = [_logic, "startForceStrengthBase", []] call ALiVE_fnc_HashGet;
                if (_base isEqualType [] && {count _base == 8}) then { [_data, "base", _base] call CBA_fnc_hashSet; [_data, "baseFrom", "scan"] call CBA_fnc_hashSet };

                if (_prev isEqualType []) then {
                    private _rev = [_prev, "_rev"] call CBA_fnc_hashGet;

                    if (!isNil {_rev}) then {
                        [_data, "_rev", _rev] call CBA_fnc_hashSet;
                    };
                };

                [GVAR(DATAHANDLER), "write", ["mil_opcom", _data, false, _key]] call ALIVE_fnc_Data;
            };

            // The high value target: who he is, whether he's still alive, and what's left of the
            // attack pause if he isn't
            private _hvtRecord = +([_logic,"hvtRecord",[]] call ALiVE_fnc_HashGet);
            if (_hvtRecord isNotEqualTo []) then {
                // a commander that stopped its own start never set the pause's clock, so what was loaded is kept (#1370)
                if !([_logic,"startAborted",false] call ALiVE_fnc_HashGet) then { _hvtRecord set [3, ((([_logic,"module"] call ALiVE_fnc_HashGet) getVariable ["ALiVE_HVT_holdUntil", -1]) - time) max 0] };
                private _key = format ["%1-OPCOM_%2-hvt", _missionName, [_logic, "opcomID"] call CBA_fnc_hashGet];
                private _prev = [GVAR(DATAHANDLER), "read", ["mil_opcom", [], _key]] call ALIVE_fnc_Data;
                private _data = [[["data", _hvtRecord]]] call CBA_fnc_hashCreate;
                if (_prev isEqualType []) then {
                    private _rev = [_prev, "_rev"] call CBA_fnc_hashGet;
                    if (!isNil {_rev}) then { [_data, "_rev", _rev] call CBA_fnc_hashSet };
                };
                [GVAR(DATAHANDLER), "write", ["mil_opcom", _data, false, _key]] call ALIVE_fnc_Data;
            };

            // the operation in hand: what's left of a pause after a capture and where, and the objectives whose
            // preparations are already done (written every save, so a finished pause isn't brought back)
            private _opKey = format ["%1-OPCOM_%2-opstate", _missionName, [_logic, "opcomID"] call CBA_fnc_hashGet];
            private _opPrev = [GVAR(DATAHANDLER), "read", ["mil_opcom", [], _opKey]] call ALIVE_fnc_Data;
            private _opData = [[["data", [_logic, "opState"] call MAINCLASS]]] call CBA_fnc_hashCreate;
            if (_opPrev isEqualType []) then {
                private _rev = [_opPrev, "_rev"] call CBA_fnc_hashGet;
                if (!isNil {_rev}) then { [_opData, "_rev", _rev] call CBA_fnc_hashSet };
            };
            [GVAR(DATAHANDLER), "write", ["mil_opcom", _opData, false, _opKey]] call ALIVE_fnc_Data;

            // the Commander seat, kept with Keep Player Objectives Across Saves (written only when it has changed)
            // (an admin's SERVER SAVE AND EXIT can bring the save here from their machine: the mark lets the seat be saved then too)
            if (!isNil "ALIVE_commandHandler") then { private _ALiVE_scomTabletCaller = objNull; [ALIVE_commandHandler, "cmdSeatSave"] call ALiVE_fnc_commandHandler };

            // Start From Ship: the groups still aboard
            if ([_logic, "shipStart", false] call ALiVE_fnc_hashGet) then {
                private _shipKey = format ["%1-OPCOM_%2-ship", _missionName, [_logic, "opcomID"] call CBA_fnc_hashGet];
                private _shipPrev = [GVAR(DATAHANDLER), "read", ["mil_opcom", [], _shipKey]] call ALIVE_fnc_Data;
                // a wave Military Logistics has just sent is saved with the groups ashore and in the air, so it comes off the
                // force aboard here too: shipLaunch takes it off up to 10 seconds later, and a save in between landed it twice
                private _shipAboard = +([_logic, "shipAboard", [0,0,0,0,0,0,0,0]] call ALiVE_fnc_hashGet);
                private _shipSpec = [_logic, "shipSpecOps", 0] call ALiVE_fnc_hashGet;
                {
                    private _left = ([_logic, "shipSent", createHashMap] call ALiVE_fnc_hashGet) getOrDefault [_x param [3, ""], -1];
                    if (_left isEqualType []) then {
                        _shipAboard set [0, ((_shipAboard select 0) - (_left select 0)) max 0];
                        _shipAboard set [1, ((_shipAboard select 1) - (_left select 1)) max 0];
                        if (_x param [4, false]) then { _shipSpec = (_shipSpec - (_left select 0)) max 0 };
                    };
                } forEach ([_logic, "shipEvents", []] call ALiVE_fnc_hashGet);
                private _shipData = [[["data", _shipAboard], ["specops", _shipSpec]]] call CBA_fnc_hashCreate;
                // a beaten landing (#1387): refused vehicle waves in a row, vehicles left aboard for good, groups paid for and
                // not landed, seconds since the last refill (-1: none yet), and whether the force pool can pay for another
                {
                    [_shipData, _x select 0, _x select 1] call CBA_fnc_hashSet;
                } forEach [
                    ["motWaits", [_logic, "shipMotWaits", 0] call ALiVE_fnc_hashGet],
                    ["leftAboard", [_logic, "shipLeftAboard", 0] call ALiVE_fnc_hashGet],
                    ["paid", ([_logic, "shipPaid", 0] call ALiVE_fnc_hashGet) min (_shipAboard select 0)],
                    ["refillAgo", if (isNil {[_logic, "shipRefillAt"] call ALiVE_fnc_hashGet}) then { -1 } else { round (time - ([_logic, "shipRefillAt"] call ALiVE_fnc_hashGet)) }],
                    ["canRefill", ([_logic, "shipPool", 0] call MAINCLASS) > 0]
                ];
                if (_shipPrev isEqualType []) then {
                    private _rev = [_shipPrev, "_rev"] call CBA_fnc_hashGet;
                    if (!isNil {_rev}) then { [_shipData, "_rev", _rev] call CBA_fnc_hashSet };
                };
                [GVAR(DATAHANDLER), "write", ["mil_opcom", _shipData, false, _shipKey]] call ALIVE_fnc_Data;
            };

            // Fieldworks (#22): where each of its trenches runs, so it is dug again on load (the game doesn't save the
            // ground). Written every save, so one gone since isn't brought back
            private _trKey = format ["%1-OPCOM_%2-trenches", _missionName, [_logic, "opcomID"] call CBA_fnc_hashGet];
            private _trPrev = [GVAR(DATAHANDLER), "read", ["mil_opcom", [], _trKey]] call ALIVE_fnc_Data;
            private _trData = [[["data", ([_logic, "trenches", []] call ALiVE_fnc_hashGet) apply {
                private _e = _x get "ends";
                [_e select 0, _e select 1, _x getOrDefault ["dir", 0], _x getOrDefault ["length", (_e select 0) distance2D (_e select 1)],
                    _x getOrDefault ["belt", 1], _x getOrDefault ["cutGrass", true], _x getOrDefault ["kind", "held"], _x getOrDefault ["oid", ""], _x getOrDefault ["joints", [[], []]],
                    _x getOrDefault ["type", "trench"], _x getOrDefault ["by", ""], _x getOrDefault ["dugAt", 0], _x getOrDefault ["uid", ""]]
            }]]] call CBA_fnc_hashCreate;
            // and who may dig and fill in, as an admin set it in game (Fieldworks Permissions), kept over a restart
            [_trData, "fwPerm", missionNamespace getVariable ["ALiVE_fieldworksPerm", []]] call CBA_fnc_hashSet;
            if (_trPrev isEqualType []) then {
                private _rev = [_trPrev, "_rev"] call CBA_fnc_hashGet;
                if (!isNil {_rev}) then { [_trData, "_rev", _rev] call CBA_fnc_hashSet };
            };
            [GVAR(DATAHANDLER), "write", ["mil_opcom", _trData, false, _trKey]] call ALIVE_fnc_Data;

            // Reconstitute Groups: [group, the classes of its most men] for each group short of men now, so that it is still
            // filled up after a load. Written every save, so one filled up since isn't kept
            private _stKey = format ["%1-OPCOM_%2-strength", _missionName, [_logic, "opcomID"] call CBA_fnc_hashGet];
            private _stPrev = [GVAR(DATAHANDLER), "read", ["mil_opcom", [], _stKey]] call ALIVE_fnc_Data;
            private _stList = [];
            private _stState = [_logic, "reliefState", createHashMap] call ALiVE_fnc_hashGet;
            if (_stState isEqualType createHashMap) then {
                {
                    private _stFull = _y param [1, []];
                    private _stProfile = [ALiVE_profileHandler, "getProfile", _x] call ALiVE_fnc_profileHandler;
                    if (!isNil "_stProfile" && {count ([_stProfile, "unitClasses", []] call ALiVE_fnc_hashGet) < count _stFull}) then { _stList pushBack [_x, +_stFull] };
                } forEach _stState;
            };
            private _stData = [[["data", _stList]]] call CBA_fnc_hashCreate;
            if (_stPrev isEqualType []) then {
                private _rev = [_stPrev, "_rev"] call CBA_fnc_hashGet;
                if (!isNil {_rev}) then { [_stData, "_rev", _rev] call CBA_fnc_hashSet };
            };
            [GVAR(DATAHANDLER), "write", ["mil_opcom", _stData, false, _stKey]] call ALIVE_fnc_Data;

            if(ALiVE_SYS_DATA_DEBUG_ON) then {
                ["OPCOM - SAVE DATA RESULT (maybe truncated in RPT, dont worry): %1",_saveResult] call ALiVE_fnc_dump;
                ["OPCOM - SAVE DATA SAVING COMPLETE!"] call ALiVE_fnc_dump;
            };
        };
    };

    case "loadData": {
        private ["_stopped","_result"];

        if !(isServer && {!(isNil "ALIVE_sys_data")} && {!(ALIVE_sys_data_DISABLED)}) exitwith {["LOAD OPCOM DATA FROM DB NOT POSSIBLE! NO SYS DATA MODULE AVAILABLE OR NOT DEDICATED!"] call ALiVE_fnc_dumpR};

        //Stop OPCOM
        _stopped = [_logic,"stop"] call ALiVE_fnc_OPCOM;

        //Load from DB
        _objectives = [_logic,"loadObjectivesDB"] call ALiVE_fnc_OPCOM;

        //Reset objectives
        [_logic,"objectives",_objectives] call ALiVE_fnc_HashSet;
        [_logic,"rebuildObjectiveIndexes"] call MAINCLASS;

        //Restart OPCOM
        switch ([_logic,"controltype","invasion"] call ALiVE_fnc_HashGet) do {
            case ("dugin") : {
                _OPCOM = [_logic] call {
                    _handler = _this select 0;

                    _OPCOM = [_handler] execFSM "\x\alive\addons\mil_opcom\opcom.fsm";
                    _TACOM = [_handler] execFSM "\x\alive\addons\mil_opcom\tacom.fsm";

                    [_handler, "OPCOM_FSM",_OPCOM] call ALiVE_fnc_HashSet;
                    [_handler, "TACOM_FSM",_TACOM] call ALiVE_fnc_HashSet;
                };
            };
            case ("occupation") : {
                _OPCOM = [_logic] call {
                    _handler = _this select 0;

                    _OPCOM = [_handler] execFSM "\x\alive\addons\mil_opcom\opcom.fsm";
                    _TACOM = [_handler] execFSM "\x\alive\addons\mil_opcom\tacom.fsm";

                    [_handler, "OPCOM_FSM",_OPCOM] call ALiVE_fnc_HashSet;
                    [_handler, "TACOM_FSM",_TACOM] call ALiVE_fnc_HashSet;
                };
            };
            case ("assault") : {
                _OPCOM = [_logic] call {
                    _handler = _this select 0;

                    _OPCOM = [_handler] execFSM "\x\alive\addons\mil_opcom\opcom.fsm";
                    _TACOM = [_handler] execFSM "\x\alive\addons\mil_opcom\tacom.fsm";

                    [_handler, "OPCOM_FSM",_OPCOM] call ALiVE_fnc_HashSet;
                    [_handler, "TACOM_FSM",_TACOM] call ALiVE_fnc_HashSet;
                };
            };
            case ("invasion");
            case ("frontline") : {
                _OPCOM = [_logic] call {
                    _handler = _this select 0;

                    _OPCOM = [_handler] execFSM "\x\alive\addons\mil_opcom\opcom.fsm";
                    _TACOM = [_handler] execFSM "\x\alive\addons\mil_opcom\tacom.fsm";

                    [_handler, "OPCOM_FSM",_OPCOM] call ALiVE_fnc_HashSet;
                    [_handler, "TACOM_FSM",_TACOM] call ALiVE_fnc_HashSet;
                };
            };
            case ("asymmetric") : {
                _OPCOM = [_logic] execFSM "\x\alive\addons\mil_opcom\insurgency.fsm";

                [_logic, "OPCOM_FSM",_OPCOM] call ALiVE_fnc_HashSet;
                [_logic, "TACOM_FSM",-1] call ALiVE_fnc_HashSet;
            };
        };

        if(ALiVE_SYS_DATA_DEBUG_ON) then {
            ["OPCOM - LOAD DATA Imported %1 objectives from DB!",count ([_logic,"objectives",[]] call ALiVE_fnc_HashGet)] call ALiVE_fnc_dump;
        };

        _result = _objectives;
    };

    case "loadObjectivesDB": {
        private _opcomID = [_logic,"opcomID",""] call ALiVE_fnc_HashGet;
        private _objectives = [];

        _result = [];

        if (!isServer) exitwith {};

        if (!isNil "ALIVE_sys_data" && {!ALIVE_sys_data_DISABLED}) then {
            private ["_importProfiles","_result","_i"];

            //defaults
            private _async = false;
            private _missionName = ([""] call ALiVE_fnc_storeKeys) select 0; // group, mission and map

            if (ALiVE_SYS_DATA_DEBUG_ON) then {
                ["OPCOM - LOAD DATA  - MISSION: %1",_missionName] call ALiVE_fnc_dump;
            };

            //Load only every 5 minutes
            if (isnil QGVAR(OBJECTIVES_DB_LOAD) || {!(isnil QGVAR(OBJECTIVES_DB_LOAD)) && {time - (GVAR(OBJECTIVES_DB_LOAD) select 1) > 300}}) then {

                if (ALiVE_SYS_DATA_DEBUG_ON) then {
                    ["OPCOM - LOAD DATA  FROM DB, PLEASE WAIT..."] call ALiVE_fnc_dump;
                };

                if (isNil QGVAR(DATAHANDLER)) then {

                    if (ALiVE_SYS_DATA_DEBUG_ON) then {
                        ["OPCOM - CREATE DATA HANDLER!"] call ALiVE_fnc_dump;
                    };

                    GVAR(DATAHANDLER) = [nil, "create"] call ALIVE_fnc_Data;
                    [GVAR(DATAHANDLER),"storeType",true] call ALIVE_fnc_Data;
                };

                GVAR(OBJECTIVES_DB_LOAD) = [[GVAR(DATAHANDLER), "bulkLoad", ["mil_opcom", _missionName, _async]] call ALIVE_fnc_Data,time];

                //Exit if no loaded data
                if (((typeName (GVAR(OBJECTIVES_DB_LOAD) select 0)) == "BOOL") && {!(GVAR(OBJECTIVES_DB_LOAD) select 0)}) exitwith {};

                if (ALiVE_SYS_DATA_DEBUG_ON) then {
                    ["OPCOM - LOAD DATA %1 OBJECTIVES LOADED FROM DB!",count ((GVAR(OBJECTIVES_DB_LOAD) select 0) select 2)] call ALiVE_fnc_dump;
                };
            } else {

                if (ALiVE_SYS_DATA_DEBUG_ON) then {
                    ["OPCOM - LOAD DATA FROM CACHE!"] call ALiVE_fnc_dump;
                };
            };

            _result = GVAR(OBJECTIVES_DB_LOAD) select 0;

            if (!(isnil "_result") && {typename _result == "ARRAY"} && {count _result > 0} && {count (_result select 2) > 0}) then {

                _objectives = [];
                {
                    _id = [_x,"opcomID",""] call ALiVE_fnc_HashGet;

                    if (_id == _opcomID) then {

                        //["LOAD OPCOM DATA RESETTING RESULT %1/%2!",_foreachIndex,(count _objectives)] call ALiVE_fnc_dump;

                        _rev = [_x,"_rev",""] call ALiVE_fnc_HashGet;

                        [_x, "_id"] call ALIVE_fnc_hashRem;
                        [_x, "_rev"] call ALIVE_fnc_hashRem;

                        [_x,"_rev",_rev] call ALiVE_fnc_HashSet;

                        _objectives pushback _x;
                    };
                } foreach (_result select 2);

                // None of the save is this commander's. Its id is built from where its module sits, so a module moved
                // in Eden since the save finds nothing under the new id, and its records sit under the old one with no
                // commander to own them (#1108). Such records are taken over when it is clear whose they are: saves
                // from this build carry each commander's side and factions; an older save only when exactly one set
                // of records and exactly one commander are left without a match. The pick and the claim are one
                // unscheduled step, so two commanders starting together can't take the same records.
                if (_objectives isEqualTo []) then {
                    private _saved = _result select 2;
                    private _mySide = [_logic,"side",""] call ALiVE_fnc_HashGet;
                    private _myFactions = +([_logic,"factions",[]] call ALiVE_fnc_HashGet);
                    _myFactions sort true;
                    private _took = "";
                    private _why = "";
                    private _orphans = [];
                    isNil {
                        // every commander in the mission, from its module, as OPCOM_instances may not hold them all yet
                        private _here = (entities "ALiVE_mil_OPCOM") apply { private _p = getPosATL _x; str (floor (_p select 0)) + str (floor (_p select 1)) };
                        { if (_x isEqualType []) then { _here pushBackUnique ([_x,"opcomID",""] call ALiVE_fnc_HashGet) } } forEach (missionNamespace getVariable ["OPCOM_instances", []]);
                        private _savedIDs = [];
                        { _savedIDs pushBackUnique ([_x,"opcomID",""] call ALiVE_fnc_HashGet) } forEach _saved;
                        if (isNil QGVAR(adoptClaims)) then { GVAR(adoptClaims) = createHashMap };
                        // a set this commander took earlier counts again (a reload reads the store, which keeps the old id until the next save)
                        _orphans = _savedIDs select { _x != "" && {!(_x in _here)} && {(GVAR(adoptClaims) getOrDefault [_x, _opcomID]) == _opcomID} };
                        private _sideOf = {
                            private _id = _this;
                            private _first = _saved select (_saved findIf { ([_x,"opcomID",""] call ALiVE_fnc_HashGet) == _id });
                            private _f = [_first,"savedFactions",[]] call ALiVE_fnc_HashGet;
                            if (_f isEqualType []) then { _f = +_f; _f sort true } else { _f = [] };
                            [[_first,"savedSide",""] call ALiVE_fnc_HashGet, _f]
                        };
                        private _tagged = _orphans select { ((_x call _sideOf) select 0) != "" };
                        private _mine = _tagged select { (_x call _sideOf) isEqualTo [_mySide, _myFactions] };
                        private _untagged = _orphans - _tagged;
                        // the commanders that, like this one, found nothing of their own
                        private _empty = _here select { !(_x in _savedIDs) };
                        switch (true) do {
                            case (count _mine == 1): { _took = _mine select 0 };
                            case (count _mine > 1): { _why = format ["%1 sets of records were saved by a commander of the same side and factions", count _mine] };
                            case (count _untagged == 1 && {count _empty == 1}): { _took = _untagged select 0 };
                            case (count _untagged > 1): { _why = format ["%1 sets of records from an older save could be this commander's", count _untagged] };
                            case (count _untagged == 1): { _why = format ["%1 commanders have no saved records, so it is not clear which one moved", count _empty] };
                            default {};
                        };
                        if (_took != "") then { GVAR(adoptClaims) set [_took, _opcomID] };
                    };

                    if (_took != "") then {
                        {
                            if (([_x,"opcomID",""] call ALiVE_fnc_HashGet) == _took) then {
                                private _rev = [_x,"_rev",""] call ALiVE_fnc_HashGet;
                                [_x, "_id"] call ALIVE_fnc_hashRem;
                                [_x, "_rev"] call ALIVE_fnc_hashRem;
                                [_x,"_rev",_rev] call ALiVE_fnc_HashSet;
                                // the objectiveID keeps the old id inside it; it is only ever matched whole, so the
                                // profiles' orders and the tasks that name it still find it
                                [_x,"opcomID",_opcomID] call ALiVE_fnc_HashSet;
                                _objectives pushback _x;
                            };
                        } foreach _saved;
                        // the commander's other records are read under the old id until its next save writes them under the new one
                        [_logic,"adoptedFrom",_took] call ALiVE_fnc_HashSet;
                        if (isNil "ALiVE_storeSuffixes") then { ALiVE_storeSuffixes = [] };
                        { ALiVE_storeSuffixes pushBackUnique format ["-OPCOM_%1-%2", _took, _x] } forEach ["starting-forces","hvt","opstate","ship","trenches","strength"];
                        ["OPCOM %1 (%2) took over the saved records of %3 (its module was moved in Eden since the save): %4 objectives", _opcomID, _mySide, _took, count _objectives] call ALiVE_fnc_dump;
                    } else {
                        if (_why != "") then {
                            ["OPCOM %1 (%2) found no saved records of its own. The save holds records of %3, which belong to no commander here, but %4, so it starts fresh. Move its module back to where it was saved, or clear the mission's data", _opcomID, _mySide, _orphans, _why] call ALiVE_fnc_dump;
                        };
                    };
                };

                private _keys = [
                    "objectiveID","center","size","objectiveType","priority","opcom_state","clusterID","opcomID",
                    "opcom_orders","danger","sectionAssist","section","tacom_state",
                    "factory","HQ","ambush","depot","sabotage","ied","suicide","roadblocks",
                    "actionsFulfilled",
                    // Frontline Minefields (#979): the mines left in each field, so they are laid again
                    "minefield","minefieldLaid",
                    // Dug In: the groups that hold each objective and the vehicles parked there
                    "dugInMembers","dugInPinned",
                    "_rev",
                    // set by players, Zeus or the War Room (Keep Player Objectives Across Saves): the tablet's
                    // labels, the cap and who may cancel it all read these
                    "playerCreated","playerIntent","issuedBy"
                ];

                // with Keep Player Objectives Across Saves off, any kept from an earlier session are dropped
                // (they would otherwise come back until the next save left them out)
                if !(missionNamespace getVariable ["ALiVE_c2istar_keepObjectives", false]) then {
                    _objectives = _objectives select { !(([_x,"playerCreated",false] call ALiVE_fnc_HashGet) in [true, "true"]) };
                };

                // Rebuild objectives in correct index-order
                private _savedTypes = [];
                private _loadControl = [_logic,"controltype","invasion"] call ALiVE_fnc_HashGet;
                private _attacksAgain = !(_loadControl in ["asymmetric","dugin"]) && {_loadControl != "occupation" || {!([_logic,"followPlayers",false] call ALiVE_fnc_HashGet)}};
                {
                    //["LOAD OPCOM DATA CLEANING HASH %1/%2!",_foreachIndex,(count _objectives)] call ALiVE_fnc_dump;

                    private _entry = _x;
                    _savedTypes pushBackUnique ([_entry,"savedType",""] call ALiVE_fnc_HashGet);

                    private _target = [nil,"createhashobject"] call ALIVE_fnc_OPCOM;

                    {
                        _data = [_entry,_x] call ALiVE_fnc_HashGet;

                        if !(isnil "_data") then {
                            [_target,_x,_data] call ALiVE_fnc_HashSet;
                        } else {
                            [_target,_x] call ALiVE_fnc_HashRem;
                        };
                    } foreach _keys;
                    // a stored true can come back as text from some data stores; the readers want a bool
                    if (([_target,"playerCreated",false] call ALiVE_fnc_HashGet) isEqualTo "true") then { [_target,"playerCreated",true] call ALiVE_fnc_HashSet };

                    // The groups' orders aren't kept, so an attack under way at the save is ordered again. Until it is, for 10 minutes at
                    // most, the place isn't taken for one this commander holds (#1344, analyzeclusteroccupation). Read here, as the
                    // resets below clear the state. A side that doesn't attack by itself gets no mark: insurgents, Dug In and Follow
                    // The Players Up
                    if (_attacksAgain && {([_target,"opcom_state",""] call ALiVE_fnc_HashGet) isEqualTo "attacking"}) then { [_target,"attackUntil", time + 600] call ALiVE_fnc_HashSet };

                    // A place held at the save by a group assigned to it stays held until a group is assigned again, for 10 minutes at
                    // most and only while no enemy is near (analyzeclusteroccupation). The load lets that group go, and when it stood
                    // further off the place became nobody's. A mark still on it at the save (saved again within those minutes) counts too.
                    // Only when the groups came from the save as well: in a fresh start the same number belongs to another group
                    if (missionNamespace getVariable ["ALIVE_loadProfilesPersistent", false] && {_loadControl != "asymmetric"} && {([_entry,"savedType",""] call ALiVE_fnc_HashGet) != "asymmetric"}) then {
                        private _savedGroups = [_target,"section",[]] call ALiVE_fnc_HashGet;
                        if (([_entry,"heldUntil",-1] call ALiVE_fnc_HashGet) > -1
                            || {([_target,"opcom_state",""] call ALiVE_fnc_HashGet) in ["defend","defending","reserve","reserving","idle"]
                                && {_savedGroups isEqualType []} && {(_savedGroups findIf { !isNil {[ALiVE_ProfileHandler,"getProfile",_x] call ALiVE_fnc_ProfileHandler} }) > -1}}
                        ) then { [_target,"heldUntil", time + 600] call ALiVE_fnc_HashSet };
                    };

                    _objectives set [_foreachIndex, _target];
                } foreach _objectives;

                [_logic,"objectives", _objectives] call ALiVE_fnc_HashSet;
                [_logic,"rebuildObjectiveIndexes"] call MAINCLASS;
                [_logic,"clusteroccupation", []] call ALiVE_fnc_HashSet;
                [_logic,"clusteroccupationPrevious", []] call ALiVE_fnc_HashSet;

                private _i = 10;

                _objectives = [_logic,"objectives", []] call ALiVE_fnc_HashGet;
                {
                    private _entry = _x;

                    if (_i == 10) then {
                        _i = 0;

                        if(ALiVE_SYS_DATA_DEBUG_ON) then {
                            ["OPCOM - LOAD DATA REBUILDING OBJECTIVE %1/%2!", _foreachIndex, (count _objectives)] call ALiVE_fnc_dump;
                        };
                    };

                    _i = _i + 1;

                    private _oID = [_entry,"objectiveID", ""] call ALiVE_fnc_HashGet;
                    private _section = [_entry,"section", []] call ALiVE_fnc_HashGet;

                    if !(isnil "_section") then {
                        { [_logic,"resetProfileOrders", _x] call ALiVE_fnc_OPCOM } forEach (+_section);
                    };

                    if !(isnil "_oID") then {
                        switch ([_logic,"controltype","invasion"] call ALiVE_fnc_HashGet) do {
                            case ("asymmetric") : {
                                [_logic,"initObjective", _oID] call ALiVE_fnc_OPCOM;
                            };
                            default {
                                [_logic,"resetObjective", _oID] call ALiVE_fnc_OPCOM;
                            };
                        };
                    };
                } foreach _objectives;

                [_logic,"objectives", _objectives] call ALiVE_fnc_HashSet;
                [_logic,"rebuildObjectiveIndexes"] call MAINCLASS;

                // The commander's type was changed in Eden since the save (say Asymmetric to Invasion): put the
                // objectives in the new type's order, as switching type mid-mission does. Saves from before the
                // type was saved say nothing, and keep their order. Like a mid-mission switch, it builds no new
                // insurgent installations on the way.
                private _loadType = [_logic,"controltype","invasion"] call ALiVE_fnc_HashGet;
                _savedTypes = _savedTypes - [""];
                if (_savedTypes isNotEqualTo [] && {!(_loadType in _savedTypes)}) then {
                    private _sortType = switch (_loadType) do {
                        case "occupation": {"strategic"};
                        case "dugin": {"strategic"};
                        case "invasion": {"distance"};
                        case "frontline": {"distance"};
                        case "assault": {"distance"};
                        default {"asymmetric"};
                    };
                    private _occupation = [_logic,"asym_occupation",-1] call ALiVE_fnc_HashGet;
                    [_logic,"asym_occupation",-1] call ALiVE_fnc_HashSet;
                    [_logic,"sortObjectives",_sortType] call MAINCLASS;
                    [_logic,"asym_occupation",_occupation] call ALiVE_fnc_HashSet;
                    ["AI Commander %1 was saved as %2 and starts as %3: its %4 saved objectives are put in the new order", [_logic,"name",""] call ALiVE_fnc_HashGet, _savedTypes joinString "/", _loadType, count _objectives] call ALiVE_fnc_dump;
                    // Saved while Dug In and started as something else: the vehicles Dug In parked are let go, as a
                    // switch out of Dug In during the mission does. They came back pinned with the profiles and
                    // nothing else releases them, so they stood where they were parked for the rest of the campaign.
                    if ("dugin" in _savedTypes && {_loadType != "dugin"}) then { [_logic, "dugInUnpin"] call MAINCLASS };
                };
                _objectives = [_logic,"objectives", []] call ALiVE_fnc_HashGet;

                if (ALiVE_SYS_DATA_DEBUG_ON) then {
                    ["OPCOM - LOAD DATA IMPORTED %1 OBJECTIVES FROM DB!", count _objectives] call ALiVE_fnc_dump;
                };
            } else {
                if (ALiVE_SYS_DATA_DEBUG_ON) then {
                    ["OPCOM - LOAD DATA LOADING FROM DB FAILED!"] call ALiVE_fnc_dump;
                };
            };
        } else {
            if (ALiVE_SYS_DATA_DEBUG_ON) then {
                ["OPCOM - LOAD DATA FROM DB NOT POSSIBLE! NO SYS DATA MODULE AVAILABLE!"] call ALiVE_fnc_dumpR;
            };
        };

        _result = _objectives;
    };

    case "objectives": {
        if (isnil "_args") then {
            _result = [_logic,"objectives", []] call ALIVE_fnc_hashGet;
        } else {
            if (_args isequaltype []) then {
                [_logic,"objectives", _args] call ALIVE_fnc_hashSet;
                [_logic,"rebuildObjectiveIndexes"] call MAINCLASS;
                _result = _args;
            };
        };
    };

    case "findOPCOMByAllegiance": {
        if (_args isequaltype "") then {
            private _identifier = tolower _args;

            private _matches = {
                private _factions = ([_x,"factions", []] call ALiVE_fnc_HashGet) apply { tolower _x };
                private _side = tolower ([_x,"side", ""] call ALiVE_fnc_HashGet);

                (_identifier == _side) || { _identifier in _factions }
            };
            // one that stopped its own start only when no other fits: it never runs (#1370)
            private _opcomIndex = OPCOM_instances findif { !([_x,"startAborted",false] call ALiVE_fnc_HashGet) && _matches };
            if (_opcomIndex == -1) then { _opcomIndex = OPCOM_instances findif _matches };

            if (_opcomIndex != -1) then {
                _result = OPCOM_instances select _opcomIndex;
            };
        };
    };

    case "addObjective": {
        // allow users to pass side or faction classname for _logic
        //
        // A statement, not an expression. This used to be _logic = if (...) then {...},
        // and a then-block's value is its last statement: here the "not found" check,
        // an if whose condition is false whenever a commander IS found, so it gave nil.
        // Every side or faction string therefore replaced the commander it had just
        // found with nil and left at the nil check below, adding nothing and saying
        // nothing. A side string still reaches only the first commander of that side.
        if (_logic isequaltype "") then {
            private _identifier = _logic;
            _logic = [nil,"findOPCOMByAllegiance", _identifier] call ALiVE_fnc_OPCOM;

            if (isnil  "_logic") then {
                ["OPCOM operation 'addObjective' didn't find an OPCOM for faction or side %1!", _identifier] call ALiVE_fnc_dump;
            };
        };

        // params turns a missing or nil _args into objNull, so isNil never caught it and
        // a call with no objective details added an empty one at the map's corner. The
        // test now asks for what the asserts below require.
        if (isnil "_logic" || {!(_args isequaltype [])} || {count _args < 3}) exitwith {};

        ASSERT_TRUE(_args isequaltype [], str _args);
        ASSERT_TRUE(count _args > 2 ,str _args);

        private _debug = [_logic,"debug", false] call ALIVE_fnc_HashGet;
        private _side = [_logic,"side", "EAST"] call ALIVE_fnc_HashGet;

        _args params [
            ["_id", "", [""]],
            ["_pos", [0,0,0], [[]]],
            ["_size", 50, [-1]],
            ["_type", "unknown", [""]],
            ["_priority", 100, [-1]],
            ["_opcomState", "unassigned", [""]],
            ["_clusterID", "none", [""]],
            ["_opcomID", [_logic,"opcomID", ""] call ALiVE_fnc_HashGet, [""]],
            ["_playerCreated", false, [false]],
            ["_insertAtFront", false, [false]]
        ];

        // An objective centred on a runway or taxiway sent its groups to stop there, in the way of every aircraft using
        // it: on CUP Takistan, two motorised groups and their vehicles held 1 m from Rasman's runway centreline (6 Dec).
        // Its centre is moved clear, the same way every time, so the same objective added again still matches.
        // One a player placed is left where it was put. A saved campaign's objectives are loaded as saved, not through here
        private _asGiven = +_pos;
        if (!_playerCreated && {!isNil "ALiVE_airsideFields"} && {!isNil "ALiVE_fnc_airsideClear"}) then { _pos = [_pos, [1, 2]] call ALiVE_fnc_airsideClear };
        // then 30 m further the same way: just clear, the groups gathered round it still stood inside the runway strip
        if ((_pos distance2D _asGiven) > 0.5) then {
            private _further = _asGiven getPos [(_asGiven distance2D _pos) + 30, _asGiven getDir _pos];
            if !([_further, 0, [1, 2]] call ALiVE_fnc_isAirside) then { _pos = [_further select 0, _further select 1, _pos param [2, 0]] };
        };

        // The same objective added again (same id, same place) hands back the one already there.
        // A script-added objective is saved with the commander's own, so a mission that adds it
        // at every start gave a persistent commander two under one id from its second session
        // on, and removeObjective only ever took out the indexed one. An id that is already in
        // use somewhere else is still added, as before, but now says so.
        private _existing = ([_logic,"objectivesByID"] call ALiVE_fnc_HashGet) get _id;
        if (!isNil "_existing" && {!([_existing,"deleted",false] call ALiVE_fnc_HashGet)}) then {
            private _there = [_existing,"center",[0,0,0]] call ALiVE_fnc_HashGet;
            // as given too: one a mission adds at every start was saved where it was given before centres were moved off runways
            if ((_there distance2D _pos) < 1 || {(_there distance2D _asGiven) < 1}) then {
                _result = _existing;
            } else {
                ["OPCOM operation 'addObjective': objective id %1 is already in use at %2, adding a second at %3 under the same id", _id, _there, _pos] call ALiVE_fnc_dump;
            };
        };
        if (!isNil "_result") exitwith {
            if (_debug) then {
                ["OPCOM operation 'addObjective': objective %1 is already there, keeping it", _id] call ALiVE_fnc_dump;
            };
        };

        // playerCreated must stay AFTER _rev. The FSMs read the objective value
        // array POSITIONALLY: objectiveID(0), center(1), size(2), objectiveType(3),
        // priority(4) and opcom_state(5) are all read by index in opcom.fsm/tacom.fsm.
        // NEVER reorder keys 0-9; only ever append new keys after _rev.
        private _objective = [[
            ["objectiveID", _id],
            ["center", _pos],
            ["size", _size],
            ["objectiveType", _type],
            ["priority", _priority],
            ["opcom_state", _opcomState],
            ["clusterID", _clusterID],
            ["opcomID", _opcomID],
            ["deleted", false],
            ["_rev", ""],
            ["playerCreated", _playerCreated]
        ]] call ALIVE_fnc_hashCreate;

        if (_debug) then {
            [_logic,"createObjectiveDebugMarkers", [_objective]] call MAINCLASS;
        };

        private _objectives = [_logic,"objectives"] call ALiVE_fnc_HashGet;

        // hashGet returns the live array reference, so mutating in place is
        // visible to the FSMs without a HashSet. Front insertion puts the
        // objective first in its opcom_state bucket (selectordersbystate takes
        // the first array-order match), making it the commander's top priority.
        if (_insertAtFront) then {
            _objectives insert [0, [_objective]];
        } else {
            _objectives pushback _objective;
        };

        private _objectivesByID = [_logic,"objectivesByID"] call ALiVE_fnc_HashGet;
        _objectivesByID set [_id,_objective];
        ALiVE_frontDirty = true;

        _result = _objective;
    };

    /*

    */

    case "createObjectives";
    case "createobjectives": {
        if (isnil "_args") exitwith {
            _result = [_logic,"objectives"] call ALIVE_fnc_hashGet;
        };

        _args params ["_objectives","_sortingStrategy"];

        ([_logic, ["position","side","factions","debug","opcomID"]] call ALiVE_fnc_hashGetMany) params [
            "_startpos",
            "_side",
            "_factions",
            ["_debug", false],
            ["_opcomID", ""]
        ];

        private _terrainPriority = [_logic, "terrainPriority", false] call ALiVE_fnc_hashGet;

        private _unsortedObjectives = _objectives apply {
            private _target = _x;

            ([_target, ["center","size","objectiveType","priority","clusterID","asymmetricInstallationCountOverrides","asymmetricInstallationOverrideSource"]] call ALiVE_fnc_hashGetMany) params [
                "_pos",
                "_size",
                "_type",
                "_priority",
                "_clusterID",
                ["_asymmetricInstallationCountOverrides", []],
                ["_asymmetricInstallationOverrideSource", ""]
            ];

            [_pos,_size,_type,_priority,_clusterID,_opcomID,_asymmetricInstallationCountOverrides,_asymmetricInstallationOverrideSource]
        };

        // create objectives
        
        {
            private _id = format ["OPCOM_%1_objective_%2_%3", _opcomID, _foreachIndex, diag_ticktime];

            _x params [
                "_pos",
                "_size",
                "_type",
                "_priority",
                "_clusterID",
                "_opcomID",
                "_asymmetricInstallationCountOverrides",
                "_asymmetricInstallationOverrideSource"
            ];

            private _opcomState = "unassigned";

            // Terrain Tie-break: up to 0.9 is added to the priority, so it only reorders objectives whose priority
            // was equal (cluster priorities are whole numbers). Nothing changes with the option off.
            if (_terrainPriority && {_priority isEqualType 0}) then {
                // run in one go: about 2 ms an objective unscheduled, against 45 ms spread over frames
                private _terrainScore = 0;
                isNil { _terrainScore = [_pos] call ALiVE_fnc_clusterTerrainScore };
                _priority = _priority + ((round (_terrainScore * 90)) / 100);
            };

            private _createdObjective = [_logic,"addObjective", [_id,_pos,_size,_type,_priority,_opcomState,_clusterID,_opcomID]] call ALiVE_fnc_OPCOM;

            private _isSeededAsymmetricObjective = _asymmetricInstallationCountOverrides isnotequalto [];
            if (_isSeededAsymmetricObjective) then {
                [_createdObjective,"asymmetricInstallationCountOverrides", _asymmetricInstallationCountOverrides] call ALiVE_fnc_HashSet;
                [_createdObjective,"asymmetricInstallationOverrideSource", _asymmetricInstallationOverrideSource] call ALiVE_fnc_HashSet;
            };
        } foreach _unsortedObjectives;

        [_logic,"sortObjectives", _sortingStrategy] call ALiVE_fnc_OPCOM;

        _result = [_logic,"objectives", []] call ALiVE_fnc_HashGet;
    };

    case "createObjectiveDebugMarkers": {
        private _objectives = if (_args isequaltype []) then { _args } else { [_logic,"objectives"] call ALiVE_fnc_HashGet };
        private _fullObjectiveIDList = ([_logic,"objectives"] call ALiVE_fnc_HashGet) apply { [_x,"objectiveID"] call ALiVE_fnc_HashGet };

        private _sideSettings = createHashMapFromArray [
            ["EAST", ["COLORRED", 0]],
            ["WEST", ["COLORBLUE", 1]],
            ["GUER", ["COLORGREEN", 2]]
        ];

        {
            private _id = [_x,"objectiveID",""] call ALiVE_fnc_HashGet;
            private _pos = [_x,"center",[0,0,0]] call ALiVE_fnc_HashGet;
            private _type = [_x,"objectiveType",""] call ALiVE_fnc_HashGet;
            private _side = [_logic,"side","EAST"] call ALiVE_fnc_HashGet;

            (_sideSettings getordefault [_side, ["COLORWHITE", 3]]) params [
                "_color",
                "_yOffsetMultipler"
            ];
            
            _pos set [1, (_pos select 1) + (3 * _yOffsetMultipler)];
            
            private _priorityIndex = _fullObjectiveIDList find _id;

            private _debugMarkerID = GET_OBJECTIVE_DEBUG_MARKER(_id);
            deleteMarker _debugMarkerID;

            [
                _debugMarkerID,
                ["opcom", _pos] call ALiVE_fnc_debugMarkerOffset,
                "ICON",
                [0.5,0.5],
                _color,
                format["%1 #%2 (%3)", _side, _priorityIndex, _type],
                "mil_dot",
                "FDiagonal",
                0,
                0.5
            ] call ALIVE_fnc_createMarkerGlobal;
        } foreach _objectives;
    };

    case "nearestObjectives": {
        ASSERT_TRUE(typeName _args == "ARRAY" && {count _args >= 1},str _args);

        private ["_state","_pos","_objectives","_tmp"];

        _pos = _args select 0;
        _state = _args select 1; if (isnil "_state") then {_state = "attacking"};

        _objectives = [_logic,"objectives",[]] call ALiVE_fnc_HashGet;

        if (count _objectives == 0) exitwith {_result = []};

        _tmp = []; {if (([_x,"opcom_state",""] call ALiVE_fnc_HashGet) == _state) then {_tmp pushback _x}} foreach _objectives;
        _tmp = [_tmp,[_pos],{_Input0 distance ([_x,"center",[0,0,0]] call ALiVE_fnc_HashGet)},"ASCEND"] call ALiVE_fnc_SortBy;

        _result = +_tmp;
    };

    case "nearestEntity": {
        ASSERT_TRUE(_args isequaltype [] && {count _args >= 1},str _args);

        private ["_objectives","_state"];

        _args params ["_unit", ["_state","attacking"]];

        private _pos = getposATL _unit;
        private _faction = faction _unit;

        private _objectives = [_logic,"nearestObjectives", [_pos,_state]] call ALiVE_fnc_OPCOM;
        if (_objectives isequalto []) exitwith {};

        private _profilesById = [ALiVE_profileHandler,"profilesById"] call ALiVE_fnc_hashGet;
        {
            if !(isnil {_profilesById get _x}) exitwith {_result = _x}
        } foreach ([_objectives select 0,"section"] call ALiVE_fnc_HashGet);
    };

    case "joinObjectiveClient": {
        ASSERT_TRUE(typeName _args == "ARRAY",str _args);

        private ["_positions","_pos"];

        _args params [
            ["_unit", player, [objNull]],
            ["_objectives", [], [[]]],
            ["_color", "COLORYELLOW", [""]]
        ];

        // The pick is made on the machine of the unit asking. Asking where the unit is local,
        // not whether this machine has a screen, sends a client's request on from a
        // player-hosted server instead of opening the map for the host. The unit is read
        // first: the old check used _unit before these params, which only worked while the
        // caller's own _unit showed through, so a unit local to a dedicated server (an AI
        // soldier) sent the call back to the server, where _unit was undefined, without end.
        // Only the server forwards, since only there does owner name a machine.
        if (isNull _unit) exitwith {};
        if !(local _unit) exitwith {
            if (isServer) then {[_logic,_operation,_args] remoteExec ["ALiVE_fnc_OPCOM",owner _unit]};
        };
        if !(hasInterface) exitwith {};

        // Only run function if objectives are provided
        if (count _objectives == 0) exitwith {[localize "STR_ALIVE_OPCOM", "OPCOM currently has no assault objectives in his list!"] call ALIVE_fnc_sendHint};

        // Mark objectives, this handy function should be moved to x lib
        _fnc_createMarkerArray = {
            private ["_markers"];

            params [
                ["_positions", [], [[]]],
                ["_color", "COLORYELLOW", [""]],
                ["_shape", "RECTANGLE", [""]],
                ["_size", [500, 500], [[]]],
                ["_type", "EMPTY", [""]],
                ["_text", "", [""]],
                ["_brush", "SOLID", [""]],
                ["_alpha", 0.5, [-1]]
            ];

            _markers = [];
            {
                _m = createMarkerLocal [str(_x), _x];
                _m setMarkerShapeLocal _shape;
                _m setMarkerSizeLocal _size;
                _m setMarkerTypeLocal _type;
                _m setMarkerColorLocal _color;
                _m setMarkerTextLocal _text;
                _m setMarkerBrushLocal _brush;
                _m setMarkerAlphaLocal _alpha;

                _markers pushback _m;
            } foreach _positions;

            _markers;
        };
        _positions = []; {_positions pushback ([_x,"center"] call ALiVE_fnc_Hashget)} foreach _objectives;
        [_positions,_color,"RECTANGLE",[500,500],"EMPTY","","FDiagonal",0.5] call _fnc_createMarkerArray;

        // Select position on map
        openmap true; [localize "STR_ALIVE_OPCOM", "Click on map to select objective!"] call ALIVE_fnc_sendHint;
        ALiVE_MIL_OPCOM_CLICKPOS = nil; onMapSingleclick "ALiVE_MIL_OPCOM_CLICKPOS = _pos; onMapSingleclick ''";
        waituntil {!isnil "ALiVE_MIL_OPCOM_CLICKPOS"}; _pos = ALiVE_MIL_OPCOM_CLICKPOS;
        ALiVE_MIL_OPCOM_CLICKPOS = nil; [localize "STR_ALIVE_OPCOM", "Objective selected! Please wait while OPCOM is preparing the operation..."] call ALIVE_fnc_sendHint;

        // Get nearest objective from that position
        _objectives = [_objectives,[_pos],{_Input0 distance ([_x,"center"] call ALiVE_fnc_HashGet)},"ASCEND"] call ALiVE_fnc_SortBy;

        [_logic,"joinObjectiveServer",[_unit,_objectives select 0]] call ALiVE_fnc_OPCOM;

        openmap false;

        // Remove markers
        {deleteMarkerLocal str(_x)} foreach _positions;
    };

    case "joinObjectiveServer": {
        ASSERT_TRUE(typeName _args == "ARRAY",str _args);

        private ["_section","_entityID","_profile","_error","_players"];

        // Execute on Server only
        if !(isServer) exitwith {[_logic,_operation,_args] remoteExec ["ALiVE_fnc_OPCOM",2]};

        _args params [
            ["_unit", objNull, [objNull]],
            ["_objective", [], [[]]]
        ];

        _section = ([_objective,"section",[]] call ALiVE_fnc_HashGet) - [_unit getvariable ["profileID",""]];
        if (count _section <= 0) then {_error = "OPCOM responds that the select section is destroyed!"};

        private _profilesById = [ALiVE_profileHandler,"profilesById"] call ALiVE_fnc_hashGet;

        _profile = _profilesById get (_section select 0);
        if (isnil "_profile") then {_error = "OPCOM reports that the assigned group is already dead!"};
        
        _profileUnit = _profilesById get (_unit getvariable ["profileID",""]);
        if (isnil "_profileUnit") then {_error = "OPCOM reports that players group cannot be assigned!"};

        if !(isnil "_error") exitwith {[localize "STR_ALIVE_OPCOM", _error] call ALIVE_fnc_sendHint; ["%1",_error] call ALiVE_fnc_Dump};

        _players = []; {if (isPlayer _x) then {_players pushback _x}} foreach (units group _unit);

        {{titleText ['Preparing Insertion...', 'BLACK OUT',2]} remoteExec ["BIS_fnc_Spawn",owner _x]; sleep 0.2} foreach _players;

        sleep 5;

        // with Share Places between Players on, the group he is moved to comes in at once
        _unit setVariable ["ALiVE_fairMovedTo", [_section select 0, time]];
        _unit setposATL ([_profile,"position"] call ALiVE_fnc_HashGet);

        waituntil {sleep 1; [_profile,"active"] call ALiVE_fnc_HashGet};

        _units = [_profile,"units"] call ALIVE_fnc_hashGet;
        _group = group (_units select 0);

        (units (group _unit)) join _group;

        sleep 5;

        if ((vehicle leader _group) == (leader _group)) then {
            {_x setposATL (formationPosition _x)} foreach (units (group _unit));

            //_x addBackpack "B_Parachute" is local - applause
            //_pos set [2,1000];
            //{_x addBackpack "B_Parachute"; _x setPosATL _pos} foreach _groupUnits;
        } else {
            {_x setposATL ([getposATL leader _group,50] call CBA_fnc_RandPos); _x moveInCargo (vehicle leader _group)} foreach (units (group _unit));
        };

        [_profileUnit, "clearWaypoints"] call ALIVE_fnc_profileEntity;
        {[_profileUnit, "addWaypoint", _x] call ALIVE_fnc_profileEntity} foreach ([_profile,"waypoints",[]] call ALiVE_fnc_HashGet);

        {{titleText ['Inserting...', 'BLACK IN',2]} remoteExec ["BIS_fnc_Spawn",owner _x]; sleep 0.2} foreach _players;
    };


    ///////////////////////////////////////////////////
    // Scan all objectives for nearby profiles
    // Sort into owned / contested / enemy owned objectives
    // Sets opcom_state for each objective based on occupation
    ///////////////////////////////////////////////////

    case "analyzeclusteroccupation": {
        _args params ["_sidesFriendly","_sidesEnemy"];

        private _objectives = [_logic,"objectives", []] call ALiVE_fnc_HashGet;

        private _occupationGrid = [ALiVE_profileSystem,"spacialGridProfiles"] call ALiVE_fnc_hashGet;

        private _friendlyObjectives = [];
        private _enemyObjectives = [];
        private _contestedObjectives = [];
        // Targets Only What It Knows (#1141): only enemies seen or reported in the last 30 minutes (knownEnemy) count, by
        // their profile, or within 300 m of where one was reported. An objective whose enemies nobody has seen is left
        // unassigned: TACOM sends a few groups to look first (its danger is unknown), and the full attack follows once
        // they have seen what is there. Unseen enemies by an objective it holds bring no defend order either.
        private _knownTargets = [_logic, "knownTargets", false] call ALiVE_fnc_HashGet
            && {([_logic, "controltype", ""] call ALiVE_fnc_HashGet) in ["invasion", "occupation", "assault", "frontline"]};
        private _knownIDs = createHashMap;
        private _knownPos = [];
        private _unseenObjectives = [];
        private _stillHeld = [];
        if (_knownTargets) then {
            ([_logic, "knownEnemy"] call MAINCLASS) params ["_kIDs", "_kPos"];
            { _knownIDs set [_x, true] } forEach _kIDs;
            _knownPos = _kPos select { _x isEqualType [] && {count _x > 1} };
        };
        // Groups that look rather than take (#1266): those TACOM has out on a reconnaissance, and players getting an
        // objective ready on this commander's preparation tasks. Neither makes a place it doesn't hold its own
        private _reconIDs = createHashMap;
        {
            if (([_x, "tacom_state", ""] call ALiVE_fnc_HashGet) isEqualTo "recon") then {
                { if (_x isEqualType "") then { _reconIDs set [_x, true] } } forEach ([_x, "section", []] call ALiVE_fnc_HashGet);
            };
        } forEach _objectives;
        private _claimModule = [_logic, "module", objNull] call ALiVE_fnc_HashGet;
        private _prepFor = if ((_claimModule getVariable ["ALiVE_prep_state", ""]) == "requested") then { _claimModule getVariable ["ALiVE_prep_objectiveID", ""] } else { "" };
        {
            private _objective = _x;

            private _id = [_objective,"objectiveID"] call ALiVE_fnc_HashGet;
            private _pos = [_objective,"center"] call ALiVE_fnc_HashGet;

            private _section = [_objective,"section", []] call ALiVE_fnc_HashGet;
            if (_section isequalto []) then {
                [_objective, [
                    ["opcom_state", "unassigned"],
                    ["opcom_orders", "none"],
                    ["danger", -1]
                ]] call ALiVE_fnc_hashSetMany;
            };

            private _candidates = _occupationGrid call ["findInRange", [_pos, 500, false, true, false]];
            private _nearFriendlies = [];
            private _nearEnemies = [];
            private _unseenInside = false;
            private _claimR = ([_objective, "size", 150] call ALiVE_fnc_HashGet) max 100;
            {
                // copied out in one go: a group wiped out between the check and the lines after it empties its own list
                private _values = (_x select 2) select [0, 6];
                // a profile partway through "destroy" can hold a list in these slots, and == on a list throws
                if ((_values param [3, 0]) isEqualType "" && {(_values param [5, 0]) isEqualTo "entity"} && {(_values param [2, 0]) isEqualTypeParams [0,0,0]}) then {
                    private _side = _values select 3;
                    private _friendly = _side in _sidesFriendly;
                    if ((_friendly || {_side in _sidesEnemy}) && {((_values select 2) distance _pos) <= 500}) then {
                        if (_friendly) then {
                            _nearFriendlies pushBack _x;
                        } else {
                            private _ep = _values select 2;
                            if (!_knownTargets || {(_values select 4) in _knownIDs} || {(_knownPos findIf { (_x distance2D _ep) < 300 }) > -1}) then {
                                _nearEnemies pushBack _x;
                            } else {
                                _unseenObjectives pushBackUnique _id;
                                if ((_ep distance2D _pos) <= _claimR) then { _unseenInside = true };
                            };
                        };
                    };
                };
            } forEach _candidates;

            // A player's objective set to be taken or held (sup_command): taken once only the side's own are
            // there, so it settles like any held objective; until then, while nobody's on it, take is an attack.
            // Hold is an attack too while only the enemy is there (through the same caps and holds as any attack)
            // and a defence otherwise.
            private _intent = [_objective,"playerIntent",""] call ALiVE_fnc_HashGet;
            if (_intent != "") then {
                private _ownOnly = _nearFriendlies isnotequalto [] && {_nearEnemies isequalto []};
                private _enemyOnly = _nearFriendlies isequalto [] && {_nearEnemies isnotequalto []};
                if (_intent == "take" && {_ownOnly}) then {
                    [_objective,"playerIntent",""] call ALiVE_fnc_HashSet;
                } else {
                    if (_section isequalto []) then {
                        private _nextObjectiveState = ["defend", "attack"] select (_intent == "take" || {_enemyOnly});
                        if (([_objective, "opcom_state", ""] call ALiVE_fnc_HashGet) != _nextObjectiveState) then {
                            [_objective,"opcom_state", _nextObjectiveState] call ALiVE_fnc_HashSet;
                            ALiVE_frontDirty = true;
                        };
                    };
                };
            };

            // determine objective state from near entities

            // Held needs someone at it (#1266): not knowing of an enemy there isn't holding it. A group passing within 500 m
            // of the centre, such as players going quietly to a wiretap, made the objective "ours": its Field HQ moved in
            // to defend it and the assault's preparation ended "is ours already". A place it doesn't hold yet becomes
            // its own only once one of its groups is inside the objective (its size, 100 m at least); one it already
            // holds stays held while its groups are within 500 m, as before. A reconnaissance group, or players on this
            // commander's preparation tasks there, never make it its own: once they saw the enemy there it was marked to be
            // defended, and the preparation ended "is ours already" all the same. Nor does any group while an enemy
            // nobody has seen is inside the objective with it; that is the only use made of one
            private _isHeld = ([_objective, "opcom_state", ""] call ALiVE_fnc_HashGet) in ["defend", "defending", "reserve", "reserving"];
            private _claimers = if (_isHeld) then { _nearFriendlies } else {
                _nearFriendlies select {
                    private _v = _x select 2;
                    !((_v param [4, ""]) in _reconIDs) && {_prepFor == "" || {_id != _prepFor} || {!((_v param [30, false]) isEqualTo true)}}
                }
            };
            private _heldOrAt = _claimers isNotEqualTo [] && {
                _isHeld || {_nearEnemies isNotEqualTo []} || {
                    !_unseenInside && {(_claimers findIf { private _at = (_x select 2) param [2, 0]; _at isEqualTypeParams [0,0,0] && {(_at distance2D _pos) <= _claimR} }) > -1}
                }
            };
            if (_heldOrAt) then {
                if (_nearEnemies isequalto []) then {
                    _friendlyObjectives pushback [_id, _nearFriendlies, _nearEnemies];
                } else {
                    _contestedObjectives pushback [_id, _nearFriendlies, _nearEnemies];
                };
            } else {
                if (_nearEnemies isnotequalto []) then {
                    _enemyObjectives pushback [_id, _nearFriendlies, _nearEnemies];
                };
            };

            // held at the save, and no group assigned again yet (loadObjectivesDB)
            private _heldUntil = [_objective,"heldUntil",-1] call ALiVE_fnc_HashGet;
            if (_heldUntil > -1) then {
                if (_heldUntil > time && {_section isEqualTo []} && {_nearEnemies isEqualTo []} && {_intent == ""}) then {
                    if (!_heldOrAt) then { _stillHeld pushBack [_id, [], []] };
                } else {
                    [_objective,"heldUntil",-1] call ALiVE_fnc_HashSet;
                };
            };
        } foreach _objectives;

        // the War Room's live feed (Statistics): an objective this side now holds alone that an enemy held at the last
        // look that found only one side there. Taking an empty one isn't a capture, so it isn't sent.
        if (!isNil "ALIVE_sys_statistics_fnc_feedEvent") then {
            if (isNil "ALiVE_opcom_feedHeld") then { ALiVE_opcom_feedHeld = createHashMap };
            private _opcomID = [_logic,"opcomID",""] call ALiVE_fnc_HashGet;
            private _first = !(_opcomID in ALiVE_opcom_feedHeld);
            private _held = ALiVE_opcom_feedHeld getOrDefault [_opcomID, createHashMap, true];
            private _mySide = [_logic,"side",""] call ALiVE_fnc_HashGet;
            // one objective's name, position and type for an event: [name, pos, type], or [] if it is gone
            private _describe = {
                private _obj = ([_logic,"objectivesByID",createHashMap] call ALiVE_fnc_HashGet) get _this;
                if (isNil "_obj") exitWith { [] };
                private _c = [_obj,"center",[0,0,0]] call ALiVE_fnc_HashGet;
                private _loc = nearestLocations [_c, ["NameCityCapital","NameCity","NameVillage","NameLocal","Airport","Hill"], 1000];
                private _name = if (_loc isEqualTo []) then {""} else {text (_loc select 0)};
                // a blank name only: the nearest location had no name on some maps, or none lay within 1 km, and the
                // War Room showed a blank objective (Old Peppers, 3 Dec). Named as the commander's radio names it,
                // a grid reference when nothing is near
                if (_name == "") then {
                    _name = [_c] call ALIVE_fnc_taskGetNearestLocationName;
                    if (isNil "_name" || {!(_name isEqualType "")} || {_name == ""}) then { _name = "grid " + mapGridPosition _c };
                };
                [_name, [round (_c select 0), round (_c select 1)], [_obj,"objectiveType",""] call ALiVE_fnc_HashGet]
            };
            {
                private _id = _x select 0;
                // the side of the first enemy group still there: one wiped out since the look above is an empty list by now
                // (KH, 18 Dec). With none left, the next look decides
                private _sides = ((_x select 2) apply { (_x select 2) param [3, 0] }) select { _x isEqualType "" };
                if (_sides isEqualTo []) then { continue };
                private _by = _sides select 0;
                private _was = _held getOrDefault [_id, ""];
                if (isNil "_was") then { _was = "" }; // an empty value stored before
                _held set [_id, _by];
                // ObjectiveLost: this side held it alone at the last look, an enemy holds it alone now
                // once per objective and side a minute: two commanders on one side each saw the same loss, and the War Room
                // got it twice in the same second (Old Peppers, 6 Dec)
                if (isNil "ALiVE_opcom_lostSent") then { ALiVE_opcom_lostSent = createHashMap };
                private _lostKey = format ["%1|%2", _id, _mySide];
                if (!_first && {_was == _mySide} && {time - (ALiVE_opcom_lostSent getOrDefault [_lostKey, -1e9]) > 60}) then {
                    ALiVE_opcom_lostSent set [_lostKey, time];
                    private _d = _id call _describe;
                    if (_d isNotEqualTo []) then {
                        [["Event","ObjectiveLost"], ["objectiveId",_id], ["name",_d select 0], ["side",_mySide], ["bySide",_by],
                            ["pos",_d select 1], ["objectiveType",_d select 2]] call ALIVE_sys_statistics_fnc_feedEvent;
                    };
                };
            } forEach _enemyObjectives;
            {
                private _id = _x select 0;
                private _was = _held getOrDefault [_id, ""];
                if (isNil "_was") then { _was = "" }; // an empty value stored before
                _held set [_id, _mySide];
                if (!_first && {_was != ""} && {_was != _mySide}) then {
                    private _d = _id call _describe;
                    if (_d isNotEqualTo []) then {
                        [["Event","ObjectiveTaken"], ["objectiveId",_id], ["name",_d select 0],
                            ["side",_mySide], ["fromSide",_was], ["pos",_d select 1], ["objectiveType",_d select 2]
                        ] call ALIVE_sys_statistics_fnc_feedEvent;
                    };
                };
            } forEach _friendlyObjectives;
        };

        // the objectives with enemies near that this side doesn't know of, for tests and the debug log
        if (_knownTargets) then {
            [_logic, "unseenEnemyObjectives", _unseenObjectives] call ALiVE_fnc_HashSet;
            if ([_logic, "debug", false] call ALiVE_fnc_HashGet && {_unseenObjectives isNotEqualTo []}) then {
                ["OPCOM %1 - enemies nobody has seen at %2, not counted (Targets Only What It Knows)", [_logic, "logName", [_logic, "side", ""] call ALiVE_fnc_HashGet] call ALiVE_fnc_HashGet, _unseenObjectives] call ALiVE_fnc_dump;
            };
        };

        // Report Mission Critical Events: an objective this side takes, one it loses, and one it holds that a strong enemy force
        // comes against (3 or more enemy groups the side knows of). Judged against the last look that found only one side
        // there, so taking an empty place, or the first look of the mission, says nothing. A capture the occupation pause
        // already reports ("... is secured") isn't said twice
        if ([_logic, "keyMoments", false] call ALiVE_fnc_HashGet) then {
            // kept on the module, out of the commander's saved state: after a load the first look starts afresh
            private _kmModule = [_logic, "module"] call ALiVE_fnc_HashGet;
            private _first = isNil { _kmModule getVariable "ALiVE_km_held" };
            if (_first) then { _kmModule setVariable ["ALiVE_km_held", createHashMap] };
            private _kmHeld = _kmModule getVariable "ALiVE_km_held";
            private _byID = [_logic, "objectivesByID", createHashMap] call ALiVE_fnc_HashGet;
            private _occSays = (([_logic, "occPauseMins", 0] call ALiVE_fnc_HashGet) isEqualType 0) && {([_logic, "occPauseMins", 0] call ALiVE_fnc_HashGet) > 0}
                && {([_logic, "controltype", ""] call ALiVE_fnc_HashGet) == "occupation"};
            private _kmPlace = {
                private _o = _byID get _this;
                if (isNil "_o") exitWith { "" };
                private _c = [_o, "center", [0,0,0]] call ALiVE_fnc_HashGet;
                private _n = [_c] call ALIVE_fnc_taskGetNearestLocationName;
                if (isNil "_n" || {!(_n isEqualType "")} || {_n == ""}) then { _n = "grid " + mapGridPosition _c };
                _n
            };
            // Ours means the commander holds it (defending it or keeping it in reserve), not just that only our groups
            // stood there at the last look: a recon team passing through a place made it "ours", and the next look that
            // found the enemy there reported it lost (#1178, a place never taken). The insurgent commander keeps no such
            // state, so it goes by who is there, as before
            private _kmAsym = ([_logic, "controltype", ""] call ALiVE_fnc_HashGet) == "asymmetric";
            {
                private _id = _x select 0;
                private _o = _byID get _id;
                if (_kmAsym || {!isNil "_o" && {([_o, "opcom_state", ""] call ALiVE_fnc_HashGet) in ["defend", "defending", "reserve", "reserving"]}}) then {
                    if (!_first && {(_kmHeld getOrDefault [_id, ""]) == "E"} && {!_occSays}) then {
                        [_logic, "keyMoment", [format ["All units, %1 is ours.", _id call _kmPlace], "taken_" + _id]] call MAINCLASS;
                    };
                    _kmHeld set [_id, "F"];
                };
            } forEach _friendlyObjectives;
            {
                private _id = _x select 0;
                if (!_first && {(_kmHeld getOrDefault [_id, ""]) == "F"}) then {
                    [_logic, "keyMoment", [format ["All units, we have lost %1 to the enemy.", _id call _kmPlace], "lost_" + _id]] call MAINCLASS;
                };
                _kmHeld set [_id, "E"];
            } forEach _enemyObjectives;
            {
                _x params ["_id", "", "_en"];
                if (!_first && {(_kmHeld getOrDefault [_id, ""]) == "F"} && {count _en >= 3}) then {
                    [_logic, "keyMoment", [format ["All units, %1 is under attack by %2 enemy groups.", _id call _kmPlace, count _en], "attack_" + _id]] call MAINCLASS;
                };
            } forEach _contestedObjectives;
        };

        private _clusterOccupation = [_friendlyObjectives, _enemyObjectives, _contestedObjectives, time];
        // the look before this one is kept as well: a place whose defenders were wiped out just before this look is
        // already the enemy's in it, and Military Logistics asks whether this side held a place another side has taken
        [_logic,"clusteroccupationPrevious", [_logic,"clusteroccupation", []] call ALiVE_fnc_HashGet] call ALiVE_fnc_HashSet;
        [_logic,"clusteroccupation", _clusterOccupation] call AliVE_fnc_HashSet;

        private _controltype = [_logic,"controltype", "invasion"] call ALiVE_fnc_HashGet;

        // An objective this commander was attacking when the mission was saved has no groups after the load. With both sides near it
        // it read as held and to be defended, so the front line counted both sides as holding it, and a roadblock there no longer
        // gave its side the ground (#1344). It waits as an attack until groups are ordered there or its time is up
        // (loadObjectivesDB)
        if (_controltype != "dugin") then {
            private _byID = [_logic,"objectivesByID", createHashMap] call ALiVE_fnc_HashGet;
            private _stillDefend = [];
            _enemyObjectives = _enemyObjectives + []; // the look stored above keeps its own list
            {
                private _objective = _byID getOrDefault [_x select 0, []];
                private _until = if (_objective isEqualTo []) then { -1 } else { [_objective,"attackUntil", -1] call ALiVE_fnc_HashGet };
                if (_until > time && {([_objective,"section", []] call ALiVE_fnc_HashGet) isEqualTo []} && {([_objective,"playerIntent", ""] call ALiVE_fnc_HashGet) == ""}) then {
                    _enemyObjectives pushBack _x;
                } else {
                    if (_until > -1) then { [_objective,"attackUntil", -1] call ALiVE_fnc_HashSet };
                    _stillDefend pushBack _x;
                };
            } forEach _contestedObjectives;
            _contestedObjectives = _stillDefend;
            // one it has taken since is its own: an enemy coming back finds it defended
            {
                private _objective = _byID getOrDefault [_x select 0, []];
                if (_objective isNotEqualTo [] && {([_objective,"attackUntil", -1] call ALiVE_fnc_HashGet) > -1}) then { [_objective,"attackUntil", -1] call ALiVE_fnc_HashSet };
            } forEach _friendlyObjectives;
        };

        // a new list: the look stored above keeps its own, as nobody stands at these places
        if (_stillHeld isNotEqualTo []) then { _friendlyObjectives = _friendlyObjectives + _stillHeld };

        private _prios = switch (_controltype) do {
            case ("invasion");
            case ("frontline") : {
                [
                    [_friendlyObjectives,"reserve"],
                    [_enemyObjectives,"attack"],
                    [_contestedObjectives,"defend"]
                ]
            };

            case ("assault") : {
                [
                    [_friendlyObjectives,"reserve"],
                    [_enemyObjectives,"attack"],
                    [_contestedObjectives,"defend"]
                ]
            };

            case ("occupation") : {
                [
                    [_friendlyObjectives,"reserve"],
                    [_enemyObjectives,"attack"],
                    [_contestedObjectives,"defend"]
                ]
            };
            // Dug In marks enemy objectives the same way, but its order table never picks "attack"
            case ("dugin") : {
                [
                    [_friendlyObjectives,"reserve"],
                    [_enemyObjectives,"attack"],
                    [_contestedObjectives,"defend"]
                ]
            };
            case ("asymmetric") : {
                [
                    [_friendlyObjectives,"reserve"],
                    [_enemyObjectives,"attack"],
                    [_contestedObjectives,"defend"]
                ]
            };
        };

        {
            _x params ["_objectives","_operation"];
            [_logic,"setstatebyclusteroccupation", [_objectives,_operation]] call ALiVE_fnc_OPCOM;
        } foreach _prios;

        _result = _clusterOccupation;
    };

    ///////////////////////////////////////////////////
    // Scan position for nearby, visible enemy profiles.
    // Returns array of all found enemies
    ///////////////////////////////////////////////////

    ///////////////////////////////////////////////////
    // Calls Need A Radio (#1189, AshTrayBY): can this group be heard by the commander? Yes when the setting is No, when
    // it has a living, conscious soldier with a radio of the kind set, or when a friendly group with one is within
    // 300 m to pass on what it sees, as a runner would. Takes an entity profile or a group. Each group's own answer
    // is kept for 20 s, as the scan asks about every group each minute
    ///////////////////////////////////////////////////

    case "groupHeard": {
        private _mode = [_logic, "radioCalls", "NO"] call ALiVE_fnc_HashGet;
        if !(_mode in ["ANY", "LR"]) exitWith { _result = true };
        // a group gone or a profile not found is not dropped for want of a radio
        if (isNil "_args" || {_args isEqualTo objNull} || {_args isEqualTo grpNull}) exitWith { _result = true };
        private _custom = [_logic, "radioCustom", ""] call ALiVE_fnc_HashGet;
        private _cache = [_logic, "radioCache"] call ALiVE_fnc_HashGet;
        if (isNil "_cache") then { _cache = createHashMap; [_logic, "radioCache", _cache] call ALiVE_fnc_HashSet };
        private _fnc_own = {
            params ["_subject"];
            // a group by a key of its own: its name is given again to a new group once it is deleted
            private _key = if (_subject isEqualType grpNull) then {
                private _k = _subject getVariable "ALiVE_radioKey";
                if (isNil "_k") then {
                    ALiVE_radioKeyNext = (missionNamespace getVariable ["ALiVE_radioKeyNext", 0]) + 1;
                    _k = format ["g%1", ALiVE_radioKeyNext];
                    _subject setVariable ["ALiVE_radioKey", _k];
                };
                _k
            } else { [_subject, "profileID", ""] call ALiVE_fnc_HashGet };
            private _hit = _cache get _key;
            if (!isNil "_hit" && {time - (_hit select 0) < 20}) exitWith { _hit select 1 };
            private _has = [_subject, _mode, _custom] call ALiVE_fnc_groupHasRadio;
            _cache set [_key, [time, _has]];
            _has
        };
        if ([_args] call _fnc_own) exitWith { _result = true };
        private _pos = if (_args isEqualType grpNull) then { getPosATL leader _args } else { [_args, "position", [0,0,0]] call ALiVE_fnc_HashGet };
        // the group's own profile is not another group within reach: the profile ID is kept on its men, not the group
        private _self = if (_args isEqualType grpNull) then { (leader _args) getVariable ["profileID", ""] } else { [_args, "profileID", ""] call ALiVE_fnc_HashGet };
        private _selfGroup = if (_args isEqualType grpNull) then { _args } else { [_args, "group", grpNull] call ALiVE_fnc_HashGet };
        private _sides = [[_logic, "side", "WEST"] call ALiVE_fnc_HashGet] + ([_logic, "sidesfriendly", []] call ALiVE_fnc_HashGet);
        private _near = [];
        { _near append ([_pos, 300, [_x, "entity"]] call ALIVE_fnc_getNearProfiles) } forEach (_sides arrayIntersect _sides);
        _near = _near select { ([_x, "profileID", ""] call ALiVE_fnc_HashGet) != _self && {isNull _selfGroup || {([_x, "group", grpNull] call ALiVE_fnc_HashGet) isNotEqualTo _selfGroup}} };
        _result = (_near findIf { [_x] call _fnc_own }) > -1;
    };

    case "scanForNearEnemies": {
        _args params ["_position",["_requireVisibility", true]];

        private _sidesEnemy = [_logic,"sidesenemy", ["EAST"]] call ALiVE_fnc_HashGet;

        _result = [_logic,"findProfilesNearPosition", [_position,_sidesEnemy,_requireVisibility]] call MAINCLASS;
    };

    ///////////////////////////////////////////////////
    // Scan all controlled profiles for nearby enemy profiles.
    // Wipes existing knownentities data.
    // Returns array of all found enemies
    ///////////////////////////////////////////////////

    case "scanFriendliesForNearEnemies": {

        // Internal TACOM workers defer publication until their generation is accepted.
        private _publishResult = if (_args isEqualType []) then {_args param [0,true]} else {true};

        private _factions = [_logic,"factions",[]] call ALiVE_fnc_HashGet;

        private _controlledProfileIDs = [];
        {
            _controlledProfileIDs append ([ALiVE_ProfileHandler,"getProfilesByFaction",_x] call ALiVE_fnc_ProfileHandler);
        } foreach _factions;

        private _profilesById = [ALiVE_ProfileHandler,"profilesById"] call ALiVE_fnc_hashGet;

        private _knownEntities = [];
        {
            private _profile = _profilesById get _x;

            if (!isnil "_profile") then {
                private _pos = [_profile,"position",[]] call ALiVE_fnc_HashGet;
                if !(_pos isEqualTypeParams [0,0,0]) then { continue }; // wiped out a moment ago
                private _nearEnemies = [_logic,"scanForNearEnemies", [_pos,true]] call MAINCLASS;

                // Calls Need A Radio (#1189): what a group without a radio sees, with no radio group within 300 m, never
                // reaches the commander, so it sends nobody, asks for no fire and gives no spot report on it
                if (_nearEnemies isNotEqualTo [] && {!([_logic,"groupHeard",_profile] call MAINCLASS)}) then {
                    if ([_logic,"debug",false] call ALiVE_fnc_HashGet) then {
                        ["OPCOM RADIO - %1: group %2 at %3 sees %4 enemy group(s) but has no radio and none within 300 m, so the commander doesn't hear of them",
                            [_logic,"side",""] call ALiVE_fnc_HashGet, _x, mapGridPosition _pos, count _nearEnemies] call ALiVE_fnc_dump;
                    };
                    _nearEnemies = [];
                };

                {
                    _knownEntities pushbackunique _x;
                } foreach _nearEnemies;
            };
        } foreach _controlledProfileIDs;

        // Players' Sightings: enemies a player group on this side or a friendly one knows of, seen in the last 90 s;
        // with Calls Need A Radio on, only from a player group that can be heard
        if ([_logic, "playerSightings", false] call ALiVE_fnc_HashGet && {!isNil "ALiVE_OPCOM_playerSightings"}) then {
            private _sides = [[_logic, "side", "WEST"] call ALiVE_fnc_HashGet] + ([_logic, "sidesfriendly", []] call ALiVE_fnc_HashGet);
            private _enemy = [_logic, "sidesenemy", ["EAST"]] call ALiVE_fnc_HashGet;
            private _have = _knownEntities apply { _x select 0 };
            private _heard = createHashMap;
            {
                _y params ["_pos", "_seen", "_grp", "_sideText"];
                if (time - _seen < 90 && {_sideText in _sides} && {!(_x in _have)}) then {
                    private _profile = _profilesById get _x;
                    if (!isNil "_profile" && {([_profile, "side", ""] call ALiVE_fnc_HashGet) in _enemy}) then {
                        private _ok = _heard getOrDefaultCall [hashValue _grp, { [_logic, "groupHeard", _grp] call MAINCLASS }, true];
                        if (_ok) then { _knownEntities pushBack [_x, _pos]; _have pushBack _x };
                    };
                };
            } forEach ALiVE_OPCOM_playerSightings;
        };

        if (_publishResult) then {
            // remembered for Tasks Only Against Known Enemy: [id, last seen position, when], so what was spotted
            // stays known for a while after it goes out of sight, whether or not C2ISTAR shows intel. The C2ISTAR
            // module's own Tasks Only Against Known Enemy reads it too (ALIVE_fnc_taskKnownEnemy), and so does
            // Reinforcements Match the Enemy
            if ([_logic, "opTasksKnownOnly", false] call ALiVE_fnc_HashGet || {[_logic, "reinforceMatchEnemy", false] call ALiVE_fnc_HashGet} || {[_logic, "intelCycle", false] call ALiVE_fnc_HashGet} || {[_logic, "knownTargets", false] call ALiVE_fnc_HashGet} || {missionNamespace getVariable ["ALiVE_c2istar_tasksKnownOnly", false]}) then {
                private _seen = [_logic, "knownSeen"] call ALiVE_fnc_HashGet;
                if (isNil "_seen") then { _seen = createHashMap; [_logic, "knownSeen", _seen] call ALiVE_fnc_HashSet };
                // every reader looks back 30 minutes, so older sightings go here too, between reinforcement requests
                { if (time - (_y select 1) > 1800) then { _seen deleteAt _x } } forEach +_seen;
                { _seen set [_x select 0, [_x select 1, time]] } forEach _knownEntities;
            };
            private _knownEntitiesIds = _knownEntities apply {_x select 0};
            [_logic,"createSpotrepForProfiles",_knownEntitiesIds] call MAINCLASS;
            [_logic,"knownentities",_knownEntities] call ALiVE_fnc_HashSet;
        };

        _result = _knownEntities;

    };

    case "scantroops";
    case "scanTroops" : {
        private ["_inf","_mot","_mech","_arm","_air","_sea","_profileIDs","_artilleryClasses","_AAA","_AAAClasses"];

        private _factions = [_logic,"factions"] call ALiVE_fnc_HashGet;

        private _profileIDs = [];
        {
            _profileIDs append +([ALIVE_profileHandler,"getProfilesByFaction", _x] call ALIVE_fnc_profileHandler);
        } foreach _factions;

        private _inf = [];
        private _mot = [];
        private _AAA = [];
        // groups the scan leaves out of the infantry, and why, for the strength line below (#1202)
        private _skipVehicle = 0;
        private _skipStationary = 0;
        private _dropGarrison = 0;
        private _skipDelivery = 0;
        private _arm = [];
        private _air = [];
        private _sea = [];
        private _mech = [];
        private _arty = [];

        if (isnil "_profileIDs" || {count _profileIDs == 0}) exitwith {
            [_logic, [
                ["infantry", _inf],
                ["motorized", _mot],
                ["mechanized", _mech],
                ["armored", _arm],
                ["artillery", _arty],
                ["AAA", _AAA],
                ["air", _air],
                ["sea", _sea],
                ["currentForceStrength", [0,0,0,0,0,0,0,0]]
            ]] call ALiVE_fnc_HashSetMany;

            _result = [_inf,_mot,_mech,_arm,_air,_sea,_arty,_AAA];
        };

        private _profilesById = [ALiVE_profileHandler,"profilesById"] call ALiVE_fnc_hashGet;

        // A crew of this commander driving a vehicle of a faction it does not command (an allied boat or truck placed
        // in Eden) was in no troop list: the vehicle is not among this commander's profiles, and the entity branch below
        // skips any group with a vehicle. Such a vehicle is read with the rest, unless another commander owns its faction.
        private _otherFactions = [];
        {
            _otherFactions append ([_x,"factions",[]] call ALiVE_fnc_hashGet);
        } forEach (missionNamespace getVariable ["OPCOM_instances",[]]);
        _otherFactions = _otherFactions - _factions;

        {
            private _crewID = _x;
            private _crew = _profilesById get _crewID;

            if (!isNil "_crew" && {([_crew,"type",""] call ALIVE_fnc_hashGet) == "entity"}) then {
                {
                    private _vehicle = _profilesById get _x;

                    if (!isNil "_vehicle") then {
                        private _vehicleFaction = [_vehicle,"faction",""] call ALIVE_fnc_hashGet;

                        if (
                            !(_vehicleFaction in _factions) &&
                            {!(_vehicleFaction in _otherFactions)} &&
                            {_crewID in ([_vehicle,"entitiesInCommandOf",[]] call ALIVE_fnc_hashGet)}
                        ) then {
                            _profileIDs pushBackUnique _x;
                        };
                    };
                } forEach (([_crew,"vehicleAssignments",["",[],[],nil]] call ALIVE_fnc_hashGet) select 1);
            };
        } forEach +_profileIDs;

        private _playerProfileIDs = allPlayers apply { _x getVariable ["profileID", ""] };
        private _vehicleRoleCache = createHashMap;
        {
            private ["_profile","_assignments","_type","_objectType","_vehicleClass","_busy"];

            _profile = _profilesById get _x;

            if !(isnil "_profile") then {

                _type = [_profile,"type",""] call ALIVE_fnc_hashGet;
                _objectType = [_profile,"objectType",""] call ALIVE_fnc_hashGet;
                _vehicleClass = [_profile,"vehicleClass",""] call ALIVE_fnc_hashGet;

                switch (tolower _type) do {
                    case ("vehicle") : {
                        _assignments = [_profile,"entitiesInCommandOf",[]] call ALIVE_fnc_hashGet;

                        // A crew removed without freeing its vehicle left its ID here, and the ID was saved
                        // and loaded with the vehicle every session, so TACOM logged one more "NULL profile
                        // passed to FSM" each time (#1073). Drop such IDs from the vehicle itself, which also
                        // heals a campaign saved before this.
                        if ((_assignments findIf {isNil {_profilesById get _x}}) != -1) then {
                            private _vehicleAssignments = _profile select 2 select 7;
                            private _inCargoOf = [_profile,"entitiesInCargoOf",[]] call ALIVE_fnc_hashGet;
                            {
                                if (isNil {_profilesById get _x}) then {
                                    _assignments deleteAt (_assignments find _x);
                                    _inCargoOf deleteAt (_inCargoOf find _x);
                                    [_vehicleAssignments,_x,nil] call ALIVE_fnc_hashSet;
                                };
                            } forEach +_assignments;
                        };

                        // The driver of a Military Logistics delivery truck is no fighting group (#1351): counted, the trucks
                        // at a supply point made up for lost infantry and too few reinforcements were asked for, and listed,
                        // they were sent at the enemy. Their IDs carry ML_TRUCK_TAG (fnc_ML.sqf). Any other group driving
                        // such a truck still counts.
                        _assignments = _assignments select { (_x find "-mltruck-") < 0 };

                        if ((count (_assignments)) > 0) then {

                            // Dont collect vehicles with player profiles assigned
                            if ((_playerProfileIDs findIf {_x in _assignments}) >= 0) exitwith {};

                            // artillery and AA hold and fire regardless of
                            // chassis - wheeled launchers and SPGs (BM-21,
                            // DANA, CAESAR) carry objectType car/truck and
                            // must not be waypointed at the enemy as QRF
                            private _vehicleRoles = _vehicleRoleCache get _vehicleClass;
                            if (isNil "_vehicleRoles") then {
                                _vehicleRoles = [
                                    [_vehicleClass] call ALiVE_fnc_isArtillery,
                                    [_vehicleClass] call ALiVE_fnc_isAA
                                ];
                                _vehicleRoleCache set [_vehicleClass, _vehicleRoles];
                            };
                            if ((_vehicleRoles select 0) || {_vehicleRoles select 1}) exitwith {
                                if (_vehicleRoles select 0) then {{if !(_x in _arty) then {_arty pushback _x}} foreach _assignments};
                                if (_vehicleRoles select 1) then {{if !(_x in _AAA) then {_AAA pushback _x}} foreach _assignments};
                            };

                            switch (tolower _objectType) do {
                                case "car": {
                                    { _mot pushbackunique _x } foreach _assignments;
                                };
                                case "tank": {
                                    { _arm pushbackunique _x } foreach _assignments;
                                };
                                case "armored": {
                                    { _mech pushbackunique _x } foreach _assignments;
                                };
                                case "truck": {
                                    { _mot pushbackunique _x } foreach _assignments;
                                };
                                case "ship": {
                                    { _sea pushbackunique _x } foreach _assignments;
                                };

                                /* // Since ATO is in place do not control air assets and pilots
                                case "helicopter": {
                                        {if !(_x in _air) then {_air pushback _x}} foreach _assignments;
                                };
                                case "plane": {
                                        {if !(_x in _air) then {_air pushback _x}} foreach _assignments;
                                };
                                */
                            };
                        };
                    };

                    case ("entity") : {
                        // a delivery truck's driver, on foot too (see the vehicles above)
                        if ((_x find "-mltruck-") >= 0) exitWith { _skipDelivery = _skipDelivery + 1 };

                        _assignments = ([_profile,"vehicleAssignments",["",[],[],nil]] call ALIVE_fnc_hashGet) select 1;

                        // A virtual group riding only in the cargo of vehicles nobody drives (a dropped-off or
                        // dismounted driver) was in no troop list: the vehicle branch only lists the crew in
                        // command, and this branch skipped any group with a vehicle. It sat parked for hours, so
                        // it is taken out of those vehicles and listed as infantry. Spawned groups, players, busy and
                        // held groups, and the crews of static guns, are left as they are.
                        if (
                            count _assignments > 0 &&
                            {!([_profile,"active",false] call ALIVE_fnc_hashGet)} &&
                            {!([_profile,"busy",false] call ALIVE_fnc_hashGet)} &&
                            {!([_profile,"isPlayer",false] call ALIVE_fnc_hashGet)} &&
                            {!(!isNil "ALIVE_profileStationary" && {[ALIVE_profileStationary, _x, false] call ALIVE_fnc_hashGet})}
                        ) then {
                            private _vehProfiles = _assignments apply { [ALIVE_profileHandler,"getProfile",_x] call ALIVE_fnc_profileHandler };
                            if (
                                (_vehProfiles findIf {
                                    isNil "_x" || {!(_x isEqualType [])} || {([_x,"entitiesInCommandOf",[]] call ALIVE_fnc_hashGet) isNotEqualTo []}
                                    // only a vehicle someone drives: a static gun's crew is never listed in command of it
                                    || {!(([_x,"vehicleClass",""] call ALIVE_fnc_hashGet) isKindOf "LandVehicle")}
                                    || {([_x,"vehicleClass",""] call ALIVE_fnc_hashGet) isKindOf "StaticWeapon"}
                                }) == -1
                            ) then {
                                private _wasIn = +_assignments;
                                { [_profile, _x] call ALIVE_fnc_removeProfileVehicleAssignment } forEach _vehProfiles;
                                ["ALiVE OPCOM - %1 was riding in driverless %2, taken out and listed as infantry", _x, _wasIn] call ALiVE_fnc_dump;
                                _assignments = ([_profile,"vehicleAssignments",["",[],[],nil]] call ALIVE_fnc_hashGet) select 1;
                            };
                        };

                        // Groups with a pilot in them used to be left out, but a crew on foot is one whose aircraft
                        // is gone (shot down, or left on a pad): air crews flying for the air commander are aboard,
                        // or not profiles at all. Left out, they stood in a field and were saved with the campaign
                        // for good, so they are now taken on as infantry like any other group on foot.
                        if (
                            count _assignments == 0 && // entity is not assigned to a vehicle
                            {!([_profile,"isPlayer",false] call ALIVE_fnc_hashGet)} && // not a player
                            {!(!isNil "ALIVE_profileStationary" && {[ALIVE_profileStationary, _x, false] call ALIVE_fnc_hashGet})} // not a held roadblock / stationary garrison
                            ) then {
                            _inf pushback _x;
                            if ((([_profile,"activeCommands",[]] call ALIVE_fnc_hashGet) findIf { (_x param [0, ""]) == "ALIVE_fnc_managedGarrison" }) > -1) then { _dropGarrison = _dropGarrison + 1 };
                        } else {
                            if !([_profile,"isPlayer",false] call ALIVE_fnc_hashGet) then {
                                if (count _assignments > 0) then { _skipVehicle = _skipVehicle + 1 } else { _skipStationary = _skipStationary + 1 };
                            };
                        };
                    };
                };
            };
        } foreach _profileIDs;

        [_logic, [
            ["infantry", _inf],
            ["motorized", _mot],
            ["mechanized", _mech],
            ["armored", _arm],
            ["artillery", _arty],
            ["AAA", _AAA],
            ["air", _air],
            ["sea", _sea]
        ]] call ALiVE_fnc_HashSetMany;

        _count = [
            count _inf,
            count _mot,
            count _mech,
            count _arm,
            count _air,
            count _sea,
            count _arty,
            count _AAA
        ];

        if (isnil {[_logic,"startForceStrength"] call ALiVE_fnc_HashGet}) then {
            // Start From Ship: the force aboard counts in the starting strength, so losses ashore are made up later
            private _start = +_count;
            if ([_logic, "shipStart", false] call ALiVE_fnc_HashGet) then {
                private _aboard = [_logic, "shipAboard", [0,0,0,0,0,0,0,0]] call ALiVE_fnc_HashGet;
                { _start set [_forEachIndex, _x + (_aboard select _forEachIndex)] } forEach _count;
            };
            [_logic,"startForceStrength", _start] call ALiVE_fnc_HashSet;
            [_logic,"startForceStrengthBase", +_start] call ALiVE_fnc_HashSet;
            private _saved = [_logic, "startForceStrengthSaved"] call ALiVE_fnc_HashGet;
            if (!isNil "_saved") then {
                private _savedSum = 0; { _savedSum = _savedSum + _x } forEach _saved;
                private _newSum = 0; { _newSum = _newSum + _x } forEach _start;
                ["ALiVE OPCOM %1: saved starting strength %2 %3 reset to %4 %5 (current), as the save didn't record the original. Earlier losses won't be reinforced.",
                    [_logic,"side",""] call ALiVE_fnc_HashGet, _savedSum, _saved, _newSum, _start] call ALiVE_fnc_dump;
                [_logic, "startForceStrengthSaved"] call ALIVE_fnc_hashRem;
            };
        };
        _currentForceStrength = [_logic,"currentForceStrength",_count] call ALiVE_fnc_HashSet;

        // One line a scan: what the commander counts against what it started with, and the groups it doesn't
        // count. A side that kept asking for reinforcements with ~150 squads idle at one drop point (#1202)
        // left nothing in the RPT to say whether those squads were counted.
        private _startNow = [_logic,"startForceStrength",[]] call ALiVE_fnc_HashGet;
        private _startSum = 0; { _startSum = _startSum + _x } forEach _startNow;
        private _countSum = 0; { _countSum = _countSum + _x } forEach _count;
        // logged when a figure changes, not at every scan while they stay the same
        private _strengthNow = +[_startNow, _count, _skipVehicle, _skipStationary, _dropGarrison, _skipDelivery];
        if (([_logic, "strengthLogged", []] call ALiVE_fnc_HashGet) isNotEqualTo _strengthNow) then {
            [_logic, "strengthLogged", _strengthNow] call ALiVE_fnc_HashSet;
            ["ALiVE OPCOM %1 strength: start %2 %3, now %4 %5, ratio %6. Groups not counted as infantry: %7 listed in a vehicle (counted with it when they drive it), %8 held stationary. Infantry with a garrison order: %9. Delivery truck drivers left out: %10",
                [_logic,"side",""] call ALiVE_fnc_HashGet, _startSum, _startNow, _countSum, _count,
                if (_startSum > 0) then { (_countSum / _startSum) toFixed 2 } else { "-" },
                _skipVehicle, _skipStationary, _dropGarrison, _skipDelivery] call ALiVE_fnc_dump;
        };

        _result = [_inf,_mot,_mech,_arm,_air,_sea,_arty,_AAA];
    };

    ///////////////////////////////////////////////////
    // Sets the opcom_state of each passed objective to the passed state
    // Prevents new state from being set if it violates the normal flow of states
    ///////////////////////////////////////////////////

    case "setstatebyclusteroccupation": {
        _args params ["_objectives","_operation"];

        private _idleStates = switch (_operation) do {
            case "unassigned":  { ["internal","unassigned"] };
            case "attack" :     { ["internal","attack","attacking","defend","defending"] };
            case "defend" :     { ["internal","defend","defending","attack","attacking"] };
            case "reserve":     { ["internal","attack","attacking","defend","defending","reserve","reserving","idle"] };
            default             { ["internal","reserve","reserving","idle"] };
        };

        {
            private _objectiveID = _x select 0;

            private _target = [_logic,"getObjectiveByID", _objectiveID] call ALiVE_fnc_OPCOM;
            if (!isnil "_target" && {!([_target,"deleted", false] call ALiVE_fnc_hashGet)}) then {
                private _opcomState = [_target,"opcom_state"] call ALiVE_fnc_HashGet;
                if !(_opcomState in _idleStates) then {
                    [_target,"opcom_state", _operation] call ALiVE_fnc_HashSet;
                    ALiVE_frontDirty = true;
                };
            };
        } foreach _objectives;
    };

    ///////////////////////////////////////////////////
    // Preparation tasks (The Horny Latino on Discord, 19 Oct): before an Invasion or Occupation commander (Occupation
    // from 22 Oct, A. Ares on Discord) attacks a new objective,
    // players on its side are given preparation tasks there, and the attack waits for them or the module's Preparation
    // Timeout, whichever comes first. One preparation at a time per commander. True when the attack may go ahead;
    // anything that stops a task being given (no players, no C2ISTAR, nobody there) means no wait at all.
    // 20 Oct: Fewest and Most Tasks per Operation set how many; besides the wiretap a task can be to destroy the AA and
    // mortar emplacements there, the enemy vehicles there, or an insurgent installation nearby, each only where there is
    // something to destroy; and the side is told on the radio when the preparations are asked for and when the assault
    // goes ahead.
    ///////////////////////////////////////////////////
    case "prepReady": {
        private _objective = _args;
        _result = true;
        if !([_logic, "prepTasks", false] call ALiVE_fnc_HashGet) exitWith {};
        // a conventional commander only: an insurgent one has no attacks to prepare
        if !(([_logic, "controltype", ""] call ALiVE_fnc_HashGet) in ["invasion", "occupation", "assault", "frontline"]) exitWith {};
        private _module = [_logic, "module"] call ALiVE_fnc_HashGet;
        // no attack while a pause after a capture or a high value target hold is on, so nothing is prepared then
        // either: the preparation and its timeout would run out inside the hold
        if (time < (_module getVariable ["ALiVE_HVT_holdUntil", -1]) || {!([_logic, "occPauseOpen"] call ALiVE_fnc_OPCOM)}) exitWith { _result = false };
        private _objectiveID = [_objective, "objectiveID", ""] call ALiVE_fnc_HashGet;
        private _state = _module getVariable ["ALiVE_prep_state", ""];
        private _prepFor = _module getVariable ["ALiVE_prep_objectiveID", ""];
        // finished for this objective, either way: it goes ahead (kept per objective, as one is asked about both
        // before its recon and before its attack, with others' in between)
        private _cleared = _module getVariable ["ALiVE_prep_cleared", []];
        // Choice After Recon (Will501 on Discord, 22 Oct): once the recon has reported, players say whether they take
        // the targets themselves (the second round of tasks, as before) or hand them to the commander, which sends its
        // own units against what they found while they stay in overwatch. Their answer is only recorded (prepAnswer);
        // it is acted on here, in the commander's own pass. No answer by the Preparation Timeout counts as handing over
        private _prepEnd = {
            params ["_why", "_say"];
            private _pf = _module getVariable ["ALiVE_prep_objectiveID", ""];
            private _cl = _module getVariable ["ALiVE_prep_cleared", []];
            _cl pushBackUnique _pf;
            _module setVariable ["ALiVE_prep_cleared", _cl];
            _module setVariable ["ALiVE_prep_state", "done"];
            _module setVariable ["ALiVE_prep_choice", ""];
            [_logic, "prepFlag"] call ALiVE_fnc_OPCOM;
            ["OPCOM %1: the attack on %2 goes ahead (%3)", [_logic, "logName", [_logic, "side", ""] call ALiVE_fnc_HashGet] call ALiVE_fnc_HashGet, _pf, _why] call ALiVE_fnc_dump;
            if (([_logic, "prepCancelTasks"] call ALiVE_fnc_OPCOM) > 0 && {_say != ""}) then { _say = _say + " Remaining preparation tasks are cancelled." };
            if (_say != "") then { [_logic, "opRadio", _say] call ALiVE_fnc_OPCOM };
        };
        // the recon's targets still worth sending anyone at (A. Ares on Discord, 22 Oct): a group with someone alive in
        // it, a vehicle or emplacement with a crew; a group wiped out is gone from the profiles altogether
        private _prepAlive = {
            (_module getVariable ["ALiVE_prep_choiceTargets", []]) select {
                private _p = [ALIVE_profileHandler, "getProfile", _x] call ALIVE_fnc_profileHandler;
                if (isNil "_p") then { false } else {
                    if (([_p, "type", ""] call ALiVE_fnc_HashGet) == "vehicle") then {
                        ([_p, "entitiesInCommandOf", []] call ALiVE_fnc_HashGet) isNotEqualTo []
                    } else {
                        !([_p, "active", false] call ALiVE_fnc_HashGet) || {({alive _x} count units ([_p, "group", grpNull] call ALiVE_fnc_HashGet)) > 0}
                    }
                }
            }
        };
        // one step of a choice in hand; true while it still holds the attack
        private _prepChoiceStep = {
            private _c = _module getVariable ["ALiVE_prep_choice", ""];
            private _place = _module getVariable ["ALiVE_prep_place", "the objective"];
            private _late = _c == "pending" && {time > (_module getVariable ["ALiVE_prep_deadline", -1])};
            private _hold = false;
            if (_c == "pending" && {!_late}) then { _hold = true };
            if (_c == "hand" || {_late}) then {
                private _alive = call _prepAlive;
                if (_alive isEqualTo []) then {
                    ["handed over, nothing left", format ["Nothing left of the targets at %1. The assault goes ahead.", _place]] call _prepEnd;
                } else {
                    // up to 4 targets, each from the first pool with a free section in reach (motorized and armour
                    // reach 3 km, infantry and mechanized 1 km)
                    // one order per target (each raises a fire request where there is artillery), from the first pool
                    // with one of its sections in that pool's reach
                    private _sent = [];
                    private _pools = [_logic, ["infantry", "motorized", "mechanized", "armored"]] call ALiVE_fnc_hashGetMany;
                    private _mySide = [_logic, "side", "WEST"] call ALiVE_fnc_HashGet;
                    {
                        private _t = _x;
                        private _tp = [ALIVE_profileHandler, "getProfile", _t] call ALIVE_fnc_profileHandler;
                        if (count _sent < 4 && {!isNil "_tp"}) then {
                            private _tpos = [_tp, "position", [0,0,0]] call ALiVE_fnc_HashGet;
                            private _near = ([_tpos, 3000, [_mySide, "entity"]] call ALIVE_fnc_getNearProfiles) apply {
                                [[_x, "profileID", ""] call ALiVE_fnc_HashGet, ([_x, "position", [0,0,0]] call ALiVE_fnc_HashGet) distance _tpos]
                            };
                            private _type = "";
                            {
                                private _pool = _x;
                                private _reach = [1000, 3000, 1000, 3000] select _forEachIndex;
                                if (_type == "" && {!isNil "_pool"} && {_pool isEqualType []} && {(_near findIf { (_x select 1) < _reach && {(_x select 0) in _pool} }) >= 0}) then {
                                    _type = ["infantry", "motorized", "mechanized", "armored"] select _forEachIndex;
                                };
                            } forEach _pools;
                            if (_type != "") then {
                                private _g = [_logic, "attackEntity", [_t, 1, _type]] call ALiVE_fnc_OPCOM;
                                if (!isNil "_g" && {_g isEqualType []}) then { _sent append _g };
                            };
                        };
                    } forEach _alive;
                    if (_sent isEqualTo []) then {
                        ["handed over, no units free", format ["No units free to take the targets at %1. The assault goes ahead.", _place]] call _prepEnd;
                    } else {
                        // the main assault waits a while, so it doesn't take the same sections off their targets
                        _module setVariable ["ALiVE_prep_choice", "handed"];
                        _module setVariable ["ALiVE_prep_handedUntil", time + 300];
                        [_logic, "prepFlag"] call ALiVE_fnc_OPCOM;
                        ["OPCOM %1: %2 handed over (%3): %4 of %5 targets alive, sections %6 sent", [_logic, "side", ""] call ALiVE_fnc_HashGet,
                            _module getVariable ["ALiVE_prep_objectiveID", ""], ["by the players", "no answer"] select _late, count _alive,
                            count (_module getVariable ["ALiVE_prep_choiceTargets", []]), _sent] call ALiVE_fnc_dump;
                        private _who = [format ["%1 sections are", count _sent], "1 section is"] select (count _sent == 1);
                        [_logic, "opRadio", [
                            format ["Understood. %1 moving on the targets at %2. Stay in overwatch.", _who, _place],
                            format ["No answer from the recon at %1. The commander takes the targets itself: %2 moving in.", _place, toLower _who]
                        ] select _late] call ALiVE_fnc_OPCOM;
                        _hold = true;
                    };
                };
            };
            if (_c == "handed") then {
                private _alive = call _prepAlive;
                if (_alive isNotEqualTo [] && {time < (_module getVariable ["ALiVE_prep_handedUntil", -1])}) then { _hold = true } else {
                    ["handed over", [format ["The assault at %1 is going ahead.", _place],
                        format ["The targets at %1 are down. The assault is going ahead.", _place]] select (_alive isEqualTo [])] call _prepEnd;
                };
            };
            _hold
        };
        // The place the preparation is for has been taken since it was asked for (#1178): its tasks are stood down
        // rather than left open, and nobody is told the assault is two minutes away. Taken as the intel picture
        // says it, so the radio and the tablet agree
        if (_state == "requested" && {_prepFor != ""}) then {
            private _pfObj = [_logic, "getObjectiveByID", _prepFor] call ALiVE_fnc_OPCOM;
            if (isNil "_pfObj") exitWith {};
            private _pfIntel = [_pfObj, "intel", []] call ALiVE_fnc_HashGet;
            if ((_pfIntel isEqualType [] && {_pfIntel param [13, false]})
                || {([_pfObj, "opcom_state", ""] call ALiVE_fnc_HashGet) in ["defend", "defending", "reserve", "reserving"]}) then {
                ["already taken", format ["%1 is ours already.", _module getVariable ["ALiVE_prep_place", "the objective"]]] call _prepEnd;
                _state = "done";
            };
        };
        // Finish Preparations Now (#1232): a player called it from the OPCOM Orders menu (prepFinish), so the assault
        // goes ahead now, whatever is still open, a recon's choice or a hand-over included
        if (_state == "requested" && {_module getVariable ["ALiVE_prep_finishNow", false]}) then {
            _module setVariable ["ALiVE_prep_finishNow", false];
            ["finished early by the players", format ["Understood. Preparations at %1 are over. All units, the assault is going ahead.", _module getVariable ["ALiVE_prep_place", "the objective"]]] call _prepEnd;
            _state = "done";
        };
        if (_objectiveID in _cleared || {_prepFor == _objectiveID && {_state in ["done", "expired"]}}) exitWith {};
        // one in hand for another objective holds this one back, so players get one at a time
        if (_state == "requested" && {_prepFor != _objectiveID}) exitWith {
            // a recon's choice in hand is settled first, through to its hand-over
            if ((_module getVariable ["ALiVE_prep_choice", ""]) in ["pending", "hand", "handed"]) exitWith { call _prepChoiceStep; _result = false };
            // unless that one has run out of time
            if (time <= (_module getVariable ["ALiVE_prep_deadline", -1])) then { _result = false } else {
                _module setVariable ["ALiVE_prep_state", "expired"];
                _cleared pushBackUnique _prepFor;
                _module setVariable ["ALiVE_prep_cleared", _cleared];
                ["OPCOM %1: the preparation for %2 ran out of time", [_logic, "logName", [_logic, "side", ""] call ALiVE_fnc_HashGet] call ALiVE_fnc_HashGet, _prepFor] call ALiVE_fnc_dump;
                private _gone = ([_logic, "prepCancelTasks"] call ALiVE_fnc_OPCOM) > 0;
                [_logic, "opRadio", format ["Out of time at %1. The assault goes ahead without the preparations.%2", _module getVariable ["ALiVE_prep_place", "the objective"], ["", " Remaining preparation tasks are cancelled."] select _gone]] call ALiVE_fnc_OPCOM;
                [_logic, "prepFlag"] call ALiVE_fnc_OPCOM;
                _result = false;
            };
        };
        // Recon first (Javen on Discord, 22 Oct): with Tasks Only Against Known Enemy and nothing known, the players were
        // sent to reconnoitre. Once they have reported, a second round of tasks goes after what they found, inside the
        // same Preparation Timeout
        private _reconID = _module getVariable ["ALiVE_prep_reconID", ""];
        private _round2 = false;
        // (told by the recon's report, which names its task: the task's rows are deleted the moment it finishes)
        if (_state == "requested" && {_prepFor == _objectiveID} && {_reconID != ""} && {!(_module getVariable ["ALiVE_prep_round2Done", false])}
            && {time <= (_module getVariable ["ALiVE_prep_deadline", -1])}) then {
            _round2 = ((missionNamespace getVariable ["ALiVE_reconReports", []]) findIf { (_x param [5, ""]) == _reconID }) >= 0;
        };
        // Choice After Recon: the recon has reported, so the players are asked before any second round
        private _choiceRow = [];
        if (_round2) then {
            private _reports = missionNamespace getVariable ["ALiVE_reconReports", []];
            _choiceRow = _reports select (_reports findIf { (_x param [5, ""]) == _reconID });
        };
        // asked only when the recon found something to take or hand over
        if (_round2 && {[_logic, "prepChoice", false] call ALiVE_fnc_HashGet} && {(_module getVariable ["ALiVE_prep_choice", ""]) == ""}
            && {(_choiceRow param [3, []]) isNotEqualTo []}) then {
            private _row = _choiceRow;
            // the targets the players were told about, kept here (a report row is dropped after an hour)
            _module setVariable ["ALiVE_prep_choiceTargets", +(_row param [3, []])];
            _module setVariable ["ALiVE_prep_choice", "pending"];
            private _sideText = [_logic, "side", "WEST"] call ALiVE_fnc_HashGet;
            [_logic, "prepFlag"] call ALiVE_fnc_OPCOM;
            private _n = count (_row param [3, []]);
            ["OPCOM %1: the recon at %2 reported %3 targets, asking the players (choice pending)", _sideText, _objectiveID, _n] call ALiVE_fnc_dump;
            [_logic, "opRadio", format ["Recon at %1 is complete, %2 spotted. Take the targets yourselves, or hand them to the commander? Answer from the OPCOM Orders menu.",
                _module getVariable ["ALiVE_prep_place", "the objective"], [format ["%1 targets", _n], "1 target"] select (_n == 1)]] call ALiVE_fnc_OPCOM;
        };
        if (_state == "requested" && {_prepFor == _objectiveID} && {(_module getVariable ["ALiVE_prep_choice", ""]) in ["pending", "hand", "handed"]}) exitWith {
            _result = !(call _prepChoiceStep);
        };
        if (_state == "requested" && {!_round2}) exitWith {
            // every task asked for: one still open holds the attack; one C2ISTAR never made is given 2 minutes
            private _ids = _module getVariable ["ALiVE_prep_taskIDs", [_module getVariable ["ALiVE_prep_taskID", ""]]];
            private _all = ([ALiVE_TaskHandler, "tasks", ["", [], [], nil]] call ALiVE_fnc_HashGet) select 2;
            private _young = time - (_module getVariable ["ALiVE_prep_requestedAt", -1]) <= 120;
            private _open = 0; private _made = 0; private _won = 0; private _lost = 0;
            // a task's own (root) row says how it stands: its stages' rows are marked Succeeded as each ends, so the
            // first stage done used to count as the task done. A finished task's rows are deleted, so its outcome comes
            // from what C2ISTAR kept when it finished (F529)
            private _finished = missionNamespace getVariable ["ALiVE_c2istar_finishedTasks", createHashMap];
            {
                private _id = _x;
                private _root = _all select { (_x select 0) == _id };
                private _states = if (_root isNotEqualTo []) then { [(_root select 0) select 8] } else {
                    if (_id in _finished) then { [_finished get _id] } else { (_all select { ((_x select 0) find _id) == 0 }) apply { _x select 8 } }
                };
                // the recon is still watching while any of its OP stages is open (OP 1 is _c2, OP 2 _c3)
                if (_id == _reconID) then {
                    private _obs = (_all select { (_x select 0) in [_id + "_c2", _id + "_c3"] }) apply { _x select 8 };
                    if ((_obs findIf { !(_x in ["Succeeded", "Failed", "Canceled"]) }) >= 0) then { _states = ["Assigned"] };
                };
                if (_states isEqualTo []) then { if (_young) then { _open = _open + 1 } } else {
                    _made = _made + 1;
                    if ("Succeeded" in _states) then { _won = _won + 1 } else {
                        if ((_states findIf { !(_x in ["Failed", "Canceled"]) }) >= 0) then { _open = _open + 1 } else {
                            // a task the players dismissed (cancelled on the tablet, #1232) is set aside, not failed
                            if ("Failed" in _states) then { _lost = _lost + 1 };
                        };
                    };
                };
            } forEach _ids;
            private _why = "";
            if (_open == 0) then { _why = ["no task made", ["failed", "done"] select (_won > 0 || {_lost == 0})] select (_made > 0) };
            if (_why == "" && {time > (_module getVariable ["ALiVE_prep_deadline", -1])}) then { _why = "time up" };
            // two minutes before the deadline, tasks still open: HQ says so once, as what is unfinished then is
            // cancelled when the assault goes in (prepCancelTasks)
            private _deadline = _module getVariable ["ALiVE_prep_deadline", -1];
            if (_why == "" && {_open > 0} && {time > _deadline - 120} && {(_module getVariable ["ALiVE_prep_warned", -1]) != _deadline}) then {
                _module setVariable ["ALiVE_prep_warned", _deadline];
                [_logic, "opRadio", format ["Two minutes to the assault at %1. Finish what you can, Over.", _module getVariable ["ALiVE_prep_place", "the objective"]]] call ALiVE_fnc_OPCOM;
            };
            if (_why == "") exitWith { _result = false };
            _module setVariable ["ALiVE_prep_state", ["expired", "done"] select (_why == "done")];
            [_logic, "prepFlag"] call ALiVE_fnc_OPCOM;
            _cleared pushBackUnique _objectiveID;
            _module setVariable ["ALiVE_prep_cleared", _cleared];
            ["OPCOM %1: the attack on %2 goes ahead (preparation %3, %4 of %5 tasks done)", [_logic, "logName", [_logic, "side", ""] call ALiVE_fnc_HashGet] call ALiVE_fnc_HashGet, _objectiveID, _why, _won, count _ids] call ALiVE_fnc_dump;
            private _place = _module getVariable ["ALiVE_prep_place", "the objective"];
            private _say = switch (_why) do {
                case "done": { [format ["Preparations at %1 are over. All units, the assault is going ahead.", _place], format ["Preparations at %1 are complete. All units, the assault is going ahead.", _place]] select (_won > 0) };
                case "time up": { format ["Out of time at %1. The assault goes ahead without the preparations.%2", _place, ["", " Remaining preparation tasks are cancelled."] select (([_logic, "prepCancelTasks"] call ALiVE_fnc_OPCOM) > 0)] };
                case "failed": { format ["The preparations at %1 have failed. The assault goes ahead regardless.", _place] };
                default { "" };
            };
            if (_say != "") then { [_logic, "opRadio", _say] call ALiVE_fnc_OPCOM };
        };
        // a new objective: ask for the tasks
        private _side = [_logic, "side", "WEST"] call ALiVE_fnc_HashGet;
        // Preparation Tasks How Often: only some attacks get them; one that doesn't goes ahead as usual
        if (random 1 >= ([_logic, "prepOften", 1] call ALiVE_fnc_HashGet)) exitWith {
            _cleared pushBackUnique _objectiveID;
            _module setVariable ["ALiVE_prep_cleared", _cleared];
            ["OPCOM %1: no preparation tasks for %2 this time (Preparation Tasks How Often), the attack goes ahead", ([_logic, "logName", format ["%1", _side]] call ALiVE_fnc_HashGet), _objectiveID] call ALiVE_fnc_dump;
        };
        private _players = [_logic, "prepTestPlayers", []] call ALiVE_fnc_HashGet;      // a test sets this; empty in play
        if (_players isEqualTo []) then {
            private _p = [_side] call ALiVE_fnc_getPlayersDataSource;
            _players = [_p select 1, _p select 0];
            // a group that opted out of automatic orders (OPCOM Orders menu) gets no preparation tasks either
            // (Will501 on Discord, 23 Oct)
            private _keep = [];
            {
                private _uid = _x;
                private _i = allPlayers findIf { getPlayerUID _x == _uid };
                if (_i < 0 || {!((group (allPlayers select _i)) getVariable ["ALiVE_mil_c2istar_playerOrdersOptOut", false])}) then { _keep pushBack _forEachIndex };
            } forEach (_players select 0);
            _players = [_keep apply { (_players select 0) select _x }, _keep apply { (_players select 1) select _x }];
        };
        private _center = [_objective, "center", [0,0,0]] call ALiVE_fnc_HashGet;
        private _sidesEnemy = [_logic, "sidesenemy", []] call ALiVE_fnc_HashGet;
        // the faction holding the objective, from the enemy groups within 500 m
        private _enemyFaction = "";
        {
            private _near = [_center, 500, [_x, "entity"]] call ALIVE_fnc_getNearProfiles;
            if (_enemyFaction == "" && {_near isNotEqualTo []}) then { _enemyFaction = [_near select 0, "faction", ""] call ALiVE_fnc_HashGet };
        } forEach _sidesEnemy;
        if (isNil "ALIVE_MIL_C2ISTAR" || {isNil "ALiVE_TaskHandler"} || {isNil "ALIVE_eventLog"} || {(_players select 0) isEqualTo []}
            || {!(missionNamespace getVariable ["ALiVE_c2istar_autoPlayerTasks", true])} || {_enemyFaction == ""}) exitWith {
            // nobody to give it to: the attack goes ahead, and the objective is asked about again once players are on;
            // nobody holding it: no task to set, ever. In the middle of a preparation (a recon's second round) it keeps
            // waiting for the tasks already out, and the round is tried again on a later check
            if (_round2) exitWith { _result = false };
            if (_enemyFaction == "") then {
                _cleared pushBackUnique _objectiveID;
                _module setVariable ["ALiVE_prep_cleared", _cleared];
                ["OPCOM %1: no preparation task for %2 (no enemy groups there), the attack goes ahead", ([_logic, "logName", format ["%1", _side]] call ALiVE_fnc_HashGet), _objectiveID] call ALiVE_fnc_dump;
            };
        };
        // what there is to do there, the wiretap always: a comms building at the objective if there is one (matched by
        // model, as C2ISTAR's own index does); with none, the task puts up its own comms site
        private _radius = ([_objective, "size", 150] call ALiVE_fnc_HashGet) max 300;
        private _comms = (missionNamespace getVariable ["ALIVE_civilianCommsBuildingTypes", []]) apply { toLower _x };
        private _building = objNull;
        if (_comms isNotEqualTo []) then {
            {
                private _m = toLower ((getModelInfo _x) select 1);
                if (alive _x && {(_comms findIf { (_m find _x) > -1 }) > -1}) exitWith { _building = _x };
            } forEach (nearestObjects [_center, ["House", "Building"], ([_objective, "size", 150] call ALiVE_fnc_HashGet) max 150]);
        };
        private _kinds = [["Wiretap", [_building]]];
        // the enemy's vehicles there: AA and mortar emplacements (static AA, mortars, and AA vehicles) apart from the rest;
        // up to 3 of each, aircraft and boats left out
        private _empl = [];
        private _vehs = [];
        // Tasks Only Against Known Enemy: only the vehicles whose crews this commander has spotted
        private _knownOnly = [_logic, "opTasksKnownOnly", false] call ALiVE_fnc_HashGet;
        private _known = if (_knownOnly) then { [_logic, "knownEnemy"] call ALiVE_fnc_OPCOM } else { [[], []] };
        {
            {
                private _cls = [_x, "vehicleClass", ""] call ALiVE_fnc_HashGet;
                private _id = [_x, "profileID", ""] call ALiVE_fnc_HashGet;
                if (_cls != "" && {_id != ""} && {!(_cls isKindOf "Air")} && {!(_cls isKindOf "Ship")}
                    && {!_knownOnly || {[_logic, "knownVehicle", [_x, _known]] call ALiVE_fnc_OPCOM}}) then {
                    if (_cls isKindOf "StaticMortar" || {_cls isKindOf "StaticAAWeapon"}
                        || {getText (configFile >> "CfgVehicles" >> _cls >> "editorSubcategory") == "EdSubcat_AAs"}) then {
                        if (count _empl < 3) then { _empl pushBack _id };
                    } else {
                        if (count _vehs < 3 && {!(_cls isKindOf "StaticWeapon")}) then { _vehs pushBack _id };
                    };
                };
            } forEach ([_center, _radius, [_x, "vehicle"]] call ALIVE_fnc_getNearProfiles);
        } forEach _sidesEnemy;
        if (_empl isNotEqualTo []) then { _kinds pushBack ["DestroyVehicles", _empl, "AA and mortar emplacements"] };
        if (_vehs isNotEqualTo []) then { _kinds pushBack ["DestroyVehicles", _vehs, "enemy vehicles"] };
        // an insurgent installation within 2 km (recruitment HQ, arms cache or IED factory)
        if (!isNil "ALIVE_fnc_taskGetInsurgencyLocation") then {
            private _found = false;
            // with Tasks Only Against Known Enemy, only the side holding the objective: the task looks for that side's
            // nearest installation, so that's the one that has to be known
            private _insSides = _sidesEnemy;
            if (_knownOnly) then { _insSides = [[[(_enemyFaction call ALiVE_fnc_factionSide)] call ALIVE_fnc_sideObjectToNumber] call ALIVE_fnc_sideNumberToText] };
            {
                private _ins = [_center, "Map", _x] call ALIVE_fnc_taskGetInsurgencyLocation;
                if (!_found && {_ins isEqualType []} && {count _ins > 1} && {(_ins select 1) isEqualType []} && {count (_ins select 1) >= 2}
                    && {((_ins select 1) distance2D _center) < 2000}
                    && {!_knownOnly || {[_logic, "knownPlace", [_ins select 1, _known]] call ALiVE_fnc_OPCOM}}) then { _found = true };
            } forEach _insSides;
            if (_found) then { _kinds pushBack ["InsurgencyDestroyAssets", [], "insurgent installation"] };
        };
        // the second round, after a recon: only what it has made known, every kind of it
        if (_round2) exitWith {
            _module setVariable ["ALiVE_prep_round2Done", true];
            private _more = _kinds select { !((_x select 0) in ["Wiretap", "ReconObjective"]) };
            private _place2 = _module getVariable ["ALiVE_prep_place", "the objective"];
            if (_more isEqualTo []) exitWith {
                ["OPCOM %1: the recon at %2 found nothing to add to the preparations", ([_logic, "logName", format ["%1", _side]] call ALiVE_fnc_HashGet), _objectiveID] call ALiVE_fnc_dump;
                [_logic, "opRadio", format ["Recon at %1 is complete. Nothing there for further preparations.", _place2]] call ALiVE_fnc_OPCOM;
                _result = false;
            };
            private _faction2 = ([_logic, "factions", [""]] call ALiVE_fnc_HashGet) param [0, ""];
            private _ids2 = _module getVariable ["ALiVE_prep_taskIDs", []];
            {
                _x params ["_type", "_extra"];
                private _taskID = format ["PREP_%1_%2_r%3", _objectiveID, floor time, _forEachIndex];
                private _taskData = [_taskID, "OPCOM", _side, _faction2, _type, "Map", +_center, _players, _enemyFaction, "Y", "Side"];
                if (_extra isNotEqualTo []) then { _taskData pushBack _extra };
                [ALIVE_eventLog, "addEvent", ["TASK_GENERATE", _taskData, "OPCOM"] call ALIVE_fnc_event] call ALIVE_fnc_eventLog;
                _ids2 pushBack _taskID;
            } forEach _more;
            _module setVariable ["ALiVE_prep_taskIDs", _ids2];
            _module setVariable ["ALiVE_prep_requestedAt", time];
            ["OPCOM %1: the recon at %2 found %3; tasks added", ([_logic, "logName", format ["%1", _side]] call ALiVE_fnc_HashGet), _objectiveID, _more apply { _x param [2, _x select 0] }] call ALiVE_fnc_dump;
            [_logic, "opRadio", format ["Recon at %1 is complete. %2 issued against what it found.", _place2,
                [format ["%1 more tasks", count _more], "1 more task"] select (count _more == 1)]] call ALiVE_fnc_OPCOM;
            _result = false;
        };
        // how many: 0 and 0 keep the wiretap alone; otherwise between the fewest and the most, no more than there are kinds
        private _lo = [_logic, "opTasksMin", 0] call ALiVE_fnc_HashGet;
        private _hi = [_logic, "opTasksMax", 0] call ALiVE_fnc_HashGet;
        private _chosen = [_kinds select 0];
        if (_lo > 0 || {_hi > 0}) then {
            if (_hi < _lo) then { _hi = _lo };
            private _n = ((_lo + floor random (_hi - _lo + 1)) max 1) min (count _kinds);
            _chosen = (_kinds call BIS_fnc_arrayShuffle) select [0, _n];
        };
        // Recon first (Javen on Discord, 22 Oct): with Tasks Only Against Known Enemy and nothing known there, the players
        // are sent to reconnoitre it as well, whatever Fewest and Most say, and what they report brings a second round
        _module setVariable ["ALiVE_prep_reconID", ""];
        _module setVariable ["ALiVE_prep_round2Done", false];
        _module setVariable ["ALiVE_prep_choice", ""];
        _module setVariable ["ALiVE_prep_choiceTargets", []];
        private _reconKind = [];
        if (_knownOnly && {count _kinds == 1} && {!isNil "ALIVE_fnc_taskReconObjective"} && {[_logic, "playerReconTasks", true] call ALiVE_fnc_HashGet}) then {
            _reconKind = ["ReconObjective", [], "reconnaissance"];
            _chosen = [_reconKind] + _chosen;
        };
        private _faction = ([_logic, "factions", [""]] call ALiVE_fnc_HashGet) param [0, ""];
        private _ids = [];
        {
            _x params ["_type", "_extra"];
            private _taskID = format ["PREP_%1_%2_%3", _objectiveID, floor time, _forEachIndex];
            private _taskData = [_taskID, "OPCOM", _side, _faction, _type, "Map", +_center, _players, _enemyFaction, "Y", "Side"];
            if (_extra isNotEqualTo []) then { _taskData pushBack _extra };
            [ALIVE_eventLog, "addEvent", ["TASK_GENERATE", _taskData, "OPCOM"] call ALIVE_fnc_event] call ALIVE_fnc_eventLog;
            _ids pushBack _taskID;
            if (_x isEqualTo _reconKind) then { _module setVariable ["ALiVE_prep_reconID", _taskID] };
        } forEach _chosen;
        private _place = [_center] call ALIVE_fnc_taskGetNearestLocationName;
        if (isNil "_place" || {!(_place isEqualType "")} || {_place == ""}) then { _place = "grid " + mapGridPosition _center };
        _module setVariable ["ALiVE_prep_objectiveID", _objectiveID];
        _module setVariable ["ALiVE_prep_taskIDs", _ids];
        _module setVariable ["ALiVE_prep_taskID", _ids select 0];
        _module setVariable ["ALiVE_prep_place", _place];
        _module setVariable ["ALiVE_prep_requestedAt", time];
        _module setVariable ["ALiVE_prep_deadline", time + ([_logic, "prepTimeout", 900] call ALiVE_fnc_HashGet)];
        _module setVariable ["ALiVE_prep_moreTimeUsed", 0];
        _module setVariable ["ALiVE_prep_finishNow", false];
        _module setVariable ["ALiVE_prep_state", "requested"];
        [_logic, "prepFlag"] call ALiVE_fnc_OPCOM;
        ["OPCOM %1: the attack on %2 waits for %3 at %4", ([_logic, "logName", format ["%1", _side]] call ALiVE_fnc_HashGet), _objectiveID, _chosen apply { _x param [2, _x select 0] }, mapGridPosition _center] call ALiVE_fnc_dump;
        [_logic, "opRadio", format ["The operation at %1 is not ready until the preparations are complete. %2 issued.", _place,
            [format ["%1 tasks", count _ids], "1 task"] select (count _ids == 1)]] call ALiVE_fnc_OPCOM;
        _result = false;
    };

    // Choice After Recon: whether any commander on this side is waiting for the players' answer, published for the
    // OPCOM Orders menu (one flag per side, so it stays up while any of them is still waiting)
    case "prepFlag": {
        private _sideText = [_logic, "side", "WEST"] call ALiVE_fnc_HashGet;
        private _any = (missionNamespace getVariable ["OPCOM_instances", []]) findIf {
            private _m = [_x, "module"] call ALiVE_fnc_HashGet;
            ([_x, "side", ""] call ALiVE_fnc_HashGet) == _sideText && {!isNil "_m"} && {(_m getVariable ["ALiVE_prep_choice", ""]) == "pending"}
        };
        missionNamespace setVariable [format ["ALiVE_prep_choicePending_%1", _sideText], _any >= 0, true];
        _result = _any >= 0;
        // Players Can Call the Timing (#1232): whether a commander on this side, with the setting on, has preparations
        // in hand, for the Finish Preparations Now and Ask for More Time entries; sent only when it changes
        private _active = (missionNamespace getVariable ["OPCOM_instances", []]) findIf {
            private _m = [_x, "module"] call ALiVE_fnc_HashGet;
            ([_x, "side", ""] call ALiVE_fnc_HashGet) == _sideText && {!isNil "_m"} && {[_x, "prepPlayerTiming", false] call ALiVE_fnc_HashGet}
                && {(_m getVariable ["ALiVE_prep_state", ""]) == "requested"}
        };
        private _activeVar = format ["ALiVE_prep_active_%1", _sideText];
        if ((missionNamespace getVariable [_activeVar, false]) != (_active >= 0)) then { missionNamespace setVariable [_activeVar, _active >= 0, true] };
    };

    // Players Can Call the Timing (#1232, arismagicgr): "finish" or "more", from a player through ALiVE_fnc_playerOrders.
    // Finish is only recorded here and acted on in prepReady, in the commander's own pass; More Time moves the deadline
    // at once, up to twice per objective. Returns "" when nothing was in hand, else what was done: "finish", "more",
    // or "nomore" when the extensions are used up
    case "prepTiming": {
        private _module = [_logic, "module"] call ALiVE_fnc_HashGet;
        _result = "";
        if (isNil "_module" || {!([_logic, "prepPlayerTiming", false] call ALiVE_fnc_HashGet)} || {(_module getVariable ["ALiVE_prep_state", ""]) != "requested"}) exitWith {};
        private _place = _module getVariable ["ALiVE_prep_place", "the objective"];
        private _logName = [_logic, "logName", [_logic, "side", ""] call ALiVE_fnc_HashGet] call ALiVE_fnc_HashGet;
        if (_args == "finish") exitWith {
            _module setVariable ["ALiVE_prep_finishNow", true];
            ["OPCOM %1: the players finished the preparations for %2 early", _logName, _module getVariable ["ALiVE_prep_objectiveID", ""]] call ALiVE_fnc_dump;
            _result = "finish";
        };
        if (_args == "more") exitWith {
            private _used = _module getVariable ["ALiVE_prep_moreTimeUsed", 0];
            if (_used >= 2) exitWith { _result = "nomore" };
            private _add = [_logic, "prepMoreTime", 600] call ALiVE_fnc_HashGet;
            private _deadline = (_module getVariable ["ALiVE_prep_deadline", time]) max time;
            _module setVariable ["ALiVE_prep_deadline", _deadline + _add];
            _module setVariable ["ALiVE_prep_moreTimeUsed", _used + 1];
            ["OPCOM %1: the players asked for more time at %2, %3 s added (%4 of 2), %5 s left", _logName, _module getVariable ["ALiVE_prep_objectiveID", ""], _add, _used + 1, round (_deadline + _add - time)] call ALiVE_fnc_dump;
            [_logic, "opRadio", format ["Roger. %1 more minutes for the preparations at %2. The assault waits until then, Over.", round (_add / 60), _place]] call ALiVE_fnc_OPCOM;
            _result = "more";
        };
    };

    // The attack goes ahead before every preparation task is done (A. Ares on Discord, 23 Oct: a Wiretap stayed open
    // after the assault went in): each still open is taken off the task handler as a player's cancelled order is
    // (locks released, rows and markers gone), and its players get one "Task cancelled" popup for it, not one per
    // stage. HQ warns two minutes before (prepReady). Returns how many were cancelled
    case "prepCancelTasks": {
        private _module = [_logic, "module"] call ALiVE_fnc_HashGet;
        _result = 0;
        if (isNil "_module" || {isNil "ALiVE_TaskHandler"}) exitWith {};
        private _ids = _module getVariable ["ALiVE_prep_taskIDs", []];
        private _all = ([ALiVE_TaskHandler, "tasks", ["", [], [], nil]] call ALiVE_fnc_HashGet) select 2;
        private _managed = [ALiVE_TaskHandler, "managedTaskParams", [] call ALiVE_fnc_hashCreate] call ALiVE_fnc_HashGet;
        {
            private _id = _x;
            private _root = _all select { (_x select 0) == _id };
            if (_root isNotEqualTo [] && {!(((_root select 0) select 8) in ["Succeeded", "Failed", "Canceled"])}) then {
                private _row = +(_root select 0);
                // a Wiretap's "Setup Wiretap" action stays on its building otherwise, and finishing it would announce
                // a wiretap with no task behind it: marked done, which hides the action everywhere
                if ("Wiretap" in (_row param [12, ""]) && {_id in (_managed select 1)}) then {
                    private _tp = [_managed, _id] call ALiVE_fnc_hashGet;
                    { if (_x isEqualType objNull && {!isNull _x}) then { _x setVariable ["ALiVE_Task_Wiretapped", true, true] } } forEach ([_tp, "targets", []] call ALiVE_fnc_hashGet);
                };
                // marked Canceled first, which gives its players the "cancelled" popup and closes its steps, so
                // neither the task nor a step is left showing on the War Room map (#1197); then taken off
                private _upd = +_row; _upd set [8, "Canceled"];
                [ALIVE_eventLog, "addEvent", ["TASK_UPDATE", _upd, "OPCOM"] call ALiVE_fnc_event] call ALiVE_fnc_eventLog;
                private _event = ["TASK_DELETE", [_id, _row select 1, _row select 2], "OPCOM"] call ALiVE_fnc_event;
                [ALIVE_eventLog, "addEvent", _event] call ALiVE_fnc_eventLog;
                _result = _result + 1;
            };
        } forEach _ids;
        _module setVariable ["ALiVE_prep_taskIDs", []];
        if (_result > 0) then {
            ["OPCOM %1: preparation for %2 over, %3 tasks cancelled", [_logic, "logName", [_logic, "side", ""] call ALiVE_fnc_HashGet] call ALiVE_fnc_HashGet, _module getVariable ["ALiVE_prep_objectiveID", ""], _result] call ALiVE_fnc_dump;
        };
    };

    // Choice After Recon: a player's answer, "take" or "hand", only recorded while one is asked for; prepReady acts on
    // it in the commander's own pass. True when it was taken
    case "prepAnswer": {
        private _module = [_logic, "module"] call ALiVE_fnc_HashGet;
        _result = false;
        if (!isNil "_module" && {_args in ["take", "hand"]} && {(_module getVariable ["ALiVE_prep_choice", ""]) == "pending"}) then {
            _module setVariable ["ALiVE_prep_choice", _args];
            [_logic, "prepFlag"] call ALiVE_fnc_OPCOM;
            ["OPCOM %1: the players answered %2 for %3", [_logic, "logName", [_logic, "side", ""] call ALiVE_fnc_HashGet] call ALiVE_fnc_HashGet, _args, _module getVariable ["ALiVE_prep_objectiveID", ""]] call ALiVE_fnc_dump;
            _result = true;
        };
    };

    ///////////////////////////////////////////////////
    // Reinforcements Match the Enemy (TheBigDog90 on Discord, 26 Oct): the enemy this commander's units have seen in
    // the last 30 minutes (knownSeen and the latest scan), as [infantry, motorised, mechanised, armour] group counts.
    // A group counts once, as the heaviest vehicle it crews, with artillery and AA as armour since the request sends
    // them there; a group riding in another group's vehicle is infantry, and aircraft and boat crews are left out.
    // Not knownEnemy: its C2ISTAR intel part doesn't age out at 30 minutes
    ///////////////////////////////////////////////////
    case "seenEnemyMix": {
        private _ids = [];
        private _seen = [_logic, "knownSeen"] call ALiVE_fnc_HashGet;
        if (!isNil "_seen") then {
            { if (time - (_y select 1) > 1800) then { _seen deleteAt _x } else { _ids pushBack _x } } forEach +_seen;
        };
        {
            if (_x isEqualType [] && {count _x > 0} && {!((_x select 0) in _ids)}) then { _ids pushBack (_x select 0) };
        } forEach ([_logic, "knownentities", []] call ALiVE_fnc_HashGet);

        private _profilesById = [ALiVE_ProfileHandler, "profilesById"] call ALiVE_fnc_hashGet;
        private _roles = createHashMap;
        private _mix = [0, 0, 0, 0];
        {
            private _profile = _profilesById get _x;
            // a player's report also stores place keys, which resolve to no profile
            if (!isNil "_profile" && {([_profile, "type", ""] call ALiVE_fnc_HashGet) == "entity"} && {!([_profile, "isPlayer", false] call ALiVE_fnc_HashGet)}) then {
                private _id = _x;
                // -2 on foot, -1 crews only aircraft or boats, 1 motorised, 2 mechanised, 3 armour
                private _rank = -2;
                {
                    private _veh = _profilesById get _x;
                    if (!isNil "_veh" && {_id in ([_veh, "entitiesInCommandOf", []] call ALiVE_fnc_HashGet)}) then {
                        private _class = [_veh, "vehicleClass", ""] call ALiVE_fnc_HashGet;
                        private _r = _roles get _class;
                        if (isNil "_r") then {
                            _r = if (([_class] call ALiVE_fnc_isArtillery) || {[_class] call ALiVE_fnc_isAA}) then { 3 } else {
                                switch (toLower ([_veh, "objectType", ""] call ALiVE_fnc_HashGet)) do {
                                    case "tank": { 3 };
                                    case "armored": { 2 };
                                    case "car": { 1 };
                                    case "truck": { 1 };
                                    default { -1 };
                                }
                            };
                            _roles set [_class, _r];
                        };
                        _rank = _rank max _r;
                    };
                } forEach (([_profile, "vehicleAssignments", ["", [], [], nil]] call ALiVE_fnc_HashGet) select 1);
                if (_rank == -2) then { _rank = 0 };
                if (_rank >= 0) then { _mix set [_rank, (_mix select _rank) + 1] };
            };
        } forEach _ids;
        _result = _mix;
    };

    ///////////////////////////////////////////////////
    // Reinforcements Match the Enemy: reshapes a reinforcement request, [8 types as scanTroops counts them], so half
    // of it replaces losses and half follows the enemy seen (seenEnemyMix). The number of groups is the losses, but
    // never more than the commander is short of its starting strength. A type it didn't start with may be asked for
    // when one of its factions has groups of it, Military Logistics is allowed to send it, and Logistics hasn't come
    // back empty for it twice running
    ///////////////////////////////////////////////////
    case "matchEnemyReinforce": {
        _args params [["_diff", [], [[]]], ["_startCount", 0, [0]], ["_currentCount", 0, [0]]];
        _result = +_diff;
        if (count _diff < 8) exitWith {};

        private _side = [_logic, "side", "WEST"] call ALiVE_fnc_HashGet;
        private _debug = [_logic, "debug", false] call ALiVE_fnc_HashGet;
        private _factions = [_logic, "factions", []] call ALiVE_fnc_HashGet;

        // the request's four ground kinds; artillery and AA go out as armour (opcom.fsm adds 3, 6 and 7)
        private _L = [_diff select 0, _diff select 1, _diff select 2, (_diff select 3) + (_diff select 6) + (_diff select 7)];
        private _sumL = 0;
        { _sumL = _sumL + _x } forEach _L;
        // The gaps are counted per type and a type above its start counts as 0, so once this setting has grown a
        // type, adding the gaps up would ask for more than was lost, every cycle. The overall shortfall caps it
        private _T = (_sumL min (_startCount - _currentCount)) max 0;

        // which kinds the enemy half may go to; infantry always. What the factions have is looked up once, at the
        // first request, when every faction module has finished loading
        private _fieldable = [_logic, "reinforceFieldable"] call ALiVE_fnc_HashGet;
        if (isNil "_fieldable") then {
            _fieldable = [true];
            {
                private _kinds = _x;
                _fieldable pushBack ((_factions findIf {
                    private _faction = _x;
                    (_kinds findIf { ([_x, _faction] call ALIVE_fnc_configGetRandomGroup) != "FALSE" }) >= 0
                }) >= 0);
            } forEach [["Motorized", "Motorized_MTP"], ["Mechanized"], ["Armored"]];
            [_logic, "reinforceFieldable", _fieldable] call ALiVE_fnc_HashSet;
        };
        private _allowed = [true, true, true, true];
        // this side's Military Logistics module, as sup_fob finds it; with more than one, the one that serves one of
        // this commander's factions, as Logistics routes a request by faction
        private _ml = (allMissionObjects "ALiVE_mil_logistics") select { ([_x, "side"] call ALiVE_fnc_ML) == _side };
        if (_ml isNotEqualTo []) then {
            // Logistics keeps its factions as [side, [factions]], one entry per commander synced to it
            private _mine = _ml select {
                private _mlf = [];
                { if (_x isEqualType [] && {count _x > 1} && {(_x select 1) isEqualType []}) then { _mlf append (_x select 1) } } forEach ([[_x, "factions"] call ALiVE_fnc_ML] param [0, [], [[]]]);
                (_factions findIf { _x in _mlf }) >= 0
            };
            _ml = if (_mine isNotEqualTo []) then { _mine select 0 } else { _ml select 0 };
            { _allowed set [_forEachIndex + 1, [_ml, _x] call ALiVE_fnc_ML] } forEach ["allowMotorisedReinforcement", "allowMechanisedReinforcement", "allowArmourReinforcement"];
        };
        // Logistics draws its groups at random and drops any with an excluded vehicle, so two empty draws can be bad
        // luck: a kind closed that way opens again after 3 requests, which costs at most one wasted ask
        private _closedFor = [_logic, "reinforceClosedFor", [0, 0, 0, 0]] call ALiVE_fnc_HashGet;
        private _open = [true];
        {
            private _kind = _x;
            private _i = _forEachIndex + 1;
            private _empty = (count _factions > 0) && {({ (missionNamespace getVariable [format ["ALiVE_ML_noGroups_%1_%2", _x, _kind], 0]) >= 2 } count _factions) == count _factions};
            if (_empty) then {
                _closedFor set [_i, (_closedFor select _i) + 1];
                if ((_closedFor select _i) >= 3) then {
                    { missionNamespace setVariable [format ["ALiVE_ML_noGroups_%1_%2", _x, _kind], 0] } forEach _factions;
                    _closedFor set [_i, 0];
                };
            } else {
                _closedFor set [_i, 0];
            };
            _open pushBack ((_fieldable select _i) && {_allowed select _i} && {!_empty});
        } forEach ["Motorized", "Mechanized", "Armored"];
        [_logic, "reinforceClosedFor", _closedFor] call ALiVE_fnc_HashSet;

        // the enemy seen; a kind it can't have goes to the next lighter one it can
        private _E = [_logic, "seenEnemyMix"] call MAINCLASS;
        for "_i" from 3 to 1 step -1 do {
            if !(_open select _i) then {
                private _j = _i - 1;
                while { !(_open select _j) } do { _j = _j - 1 };
                _E set [_j, (_E select _j) + (_E select _i)];
                _E set [_i, 0];
            };
        };
        private _sumE = 0;
        { _sumE = _sumE + _x } forEach _E;

        // half replaces losses and half follows the enemy; with nothing seen, losses only
        private _R = [0, 0, 0, 0];
        if (_T > 0) then {
            private _w = [0, 1, 2, 3] apply {
                if (_sumE > 0) then { 0.5 * (_L select _x) / _sumL + 0.5 * (_E select _x) / _sumE } else { (_L select _x) / _sumL }
            };
            private _exact = _w apply { _T * _x };
            _R = _exact apply { floor _x };
            private _left = _T;
            { _left = _left - _x } forEach _R;
            // the groups left over go to the largest fractions, so the request adds up to _T
            private _order = [0, 1, 2, 3] apply { [(_exact select _x) - (_R select _x), _x] };
            _order sort false;
            for "_k" from 0 to (_left min 4) - 1 do {
                private _idx = (_order select _k) select 1;
                _R set [_idx, (_R select _idx) + 1];
            };
        };

        // what one request can bring: 8 infantry and 5 of each vehicle kind (opcom.fsm, then Military Logistics).
        // What doesn't fit goes to the next lighter kind it can have; past 8 infantry it is left out, as it is today
        // A kind it can't have gets none, so its share of the losses goes lighter too instead of being dropped by Logistics
        private _caps = [8, 5, 5, 5];
        for "_i" from 3 to 1 step -1 do {
            private _over = (_R select _i) - ([0, _caps select _i] select (_open select _i));
            if (_over > 0) then {
                _R set [_i, (_R select _i) - _over];
                private _j = _i - 1;
                while { !(_open select _j) } do { _j = _j - 1 };
                _R set [_j, (_R select _j) + _over];
            };
        };
        private _dropped = ((_R select 0) - 8) max 0;
        _R set [0, (_R select 0) min 8];

        _result = [_R select 0, _R select 1, _R select 2, _R select 3, _diff select 4, _diff select 5, 0, 0];

        if (_debug) then {
            ["OPCOM %1 reinforcements match the enemy: enemy seen %2, own losses %3, short of start by %4, kinds open %5, request %6%7", _side, _E, _L, _startCount - _currentCount, _open, _R,
                ["", format [", %1 left out over the limits", _dropped]] select (_dropped > 0)] call ALiVE_fnc_dumpR;
        };
    };

    // Battlefield Recon (Ando on Discord): an intelligence cycle before an assault. When the first attack order on an
    // objective that nobody has looked at is confirmed, collection starts (intelCollect); TACOM's recon groups report what
    // they see (intelReport); players can be sent to reconnoitre it too; and the move from recon to capture waits
    // (intelHold) until intelReady says the commander knows enough. Per objective, under "intel", plain arrays so a
    // save never meets a HashMap (it is left out of saves anyway, see saveData):
    // [0 requested at, 1 air state, 2 ground state, 3 player state, 4 contacts [[id, pos, time, source]], 5 looks
    // [[pos, time]], 6 released at (-1 while collecting), 7 why it was released, 8 the players' recon task ID, 9 the air
    // recon's request ID, 10 that ID already sent, 11 when ATO accepted the recce (-1 until then), 12 the recce is over,
    // 13 gone over once taken (intelExploit)]
    // A source's state is "open" while it may still report, "closed" once it has or never will.
    case "intelCollect": {
        private _objective = _args;
        _result = false;
        if !([_logic, "intelCycle", false] call ALiVE_fnc_HashGet) exitWith {};
        if !(([_logic, "controltype", ""] call ALiVE_fnc_HashGet) in ["invasion", "occupation", "assault", "frontline"]) exitWith {};
        // only an objective TACOM will reconnoitre first: one it has looked at goes straight to capture, as before
        if (([_objective, "danger", -1] call ALiVE_fnc_HashGet) >= 0) exitWith {};
        private _old = [_objective, "intel"] call ALiVE_fnc_HashGet;
        if (!isNil "_old" && {(_old select 6) < 0}) exitWith {};
        private _side = [_logic, "side", "WEST"] call ALiVE_fnc_HashGet;
        private _objectiveID = [_objective, "objectiveID", ""] call ALiVE_fnc_HashGet;
        private _center = [_objective, "center", [0,0,0]] call ALiVE_fnc_HashGet;
        private _intel = [time, "closed", "open", "closed", [], [], -1, "", "", "", false, -1, false, false];
        // the air: the recce that follows the attack order (REQUEST_RECON) carries this request ID, and ATO says how it goes
        if (["ALiVE_mil_ato"] call ALiVE_fnc_isModuleAvailable && {["ALiVE_mil_ato"] call ALiVE_fnc_isModuleInitialised} && {!isNil "ALIVE_eventLog"}) then {
            _intel set [1, "open"];
            _intel set [9, format ["OPCOM_%1_%2", _objectiveID, floor time]];
            if (isNil {[_logic, "intelListenerID"] call ALiVE_fnc_HashGet}) then {
                [_logic, "intelListenerID", [ALIVE_eventLog, "addListener", [_logic, ["ATO_RECCE_REPORT"]]] call ALIVE_fnc_eventLog] call ALiVE_fnc_HashSet;
            };
        };
        // the players: a recon task, unless Preparation Tasks already sent them to reconnoitre this one
        private _module = [_logic, "module"] call ALiVE_fnc_HashGet;
        private _taskID = "";
        if ((_module getVariable ["ALiVE_prep_objectiveID", ""]) == _objectiveID) then { _taskID = _module getVariable ["ALiVE_prep_reconID", ""] };
        // nor when Preparation Tasks have run here and are over (done or out of time): the players had their tasks, the assault goes in after it,
        // and by then the commander has moved on to preparing the next objective, so the check above no longer matches.
        // A second recon order came while the side's forces were already fighting in the objective (#1169)
        private _prepHad = _objectiveID in (_module getVariable ["ALiVE_prep_cleared", []]);
        if (_taskID == "" && {!_prepHad} && {[_logic, "playerReconTasks", true] call ALiVE_fnc_HashGet} && {!isNil "ALIVE_fnc_taskReconObjective"} && {!isNil "ALIVE_MIL_C2ISTAR"} && {!isNil "ALiVE_TaskHandler"} && {!isNil "ALIVE_eventLog"}
            && {missionNamespace getVariable ["ALiVE_c2istar_autoPlayerTasks", true]}) then {
            private _players = [_logic, "prepTestPlayers", []] call ALiVE_fnc_HashGet;      // a test sets this; empty in play
            if (_players isEqualTo []) then { private _p = [_side] call ALiVE_fnc_getPlayersDataSource; _players = [_p select 1, _p select 0] };
            private _enemyFaction = "";
            {
                private _near = [_center, 500, [_x, "entity"]] call ALIVE_fnc_getNearProfiles;
                if (_enemyFaction == "" && {_near isNotEqualTo []}) then { _enemyFaction = [_near select 0, "faction", ""] call ALiVE_fnc_HashGet };
            } forEach ([_logic, "sidesenemy", []] call ALiVE_fnc_HashGet);
            if ((_players select 0) isNotEqualTo [] && {_enemyFaction != ""}) then {
                private _faction = ([_logic, "factions", [""]] call ALiVE_fnc_HashGet) param [0, ""];
                _taskID = format ["INTEL_%1_%2", _objectiveID, floor time];
                [ALIVE_eventLog, "addEvent", ["TASK_GENERATE", [_taskID, "OPCOM", _side, _faction, "ReconObjective", "Map", +_center, _players, _enemyFaction, "Y", "Side"], "OPCOM"] call ALIVE_fnc_event] call ALIVE_fnc_eventLog;
            };
        };
        if (_taskID != "") then { _intel set [3, "open"]; _intel set [8, _taskID] };
        // what the side already knows there (seen in the last 30 minutes), kept with when it was seen, so a place the
        // enemy fell back to from one just taken starts partly known and its Find is shorter
        private _seeded = 0;
        private _seenC = [_logic, "knownSeen"] call ALiVE_fnc_HashGet;
        if (!isNil "_seenC") then {
            private _rC = ([_objective, "size", 150] call ALiVE_fnc_HashGet) max 200;
            {
                if ((_x find "report_") != 0 && {time - (_y select 1) <= 1800} && {((_y select 0) distance2D _center) <= _rC * 1.5}
                    && {!isNil {[ALiVE_ProfileHandler, "getProfile", _x] call ALiVE_fnc_ProfileHandler}}) then {
                    (_intel select 4) pushBack [_x, _y select 0, _y select 1, "known"];
                    _seeded = _seeded + 1;
                };
            } forEach _seenC;
        };
        [_objective, "intel", _intel] call ALiVE_fnc_HashSet;
        ["[OPCOM INTEL] %1 %2: collection ordered (ground recon%3%4)%5", _side, _objectiveID, ["", ", air recon " + (_intel select 9)] select ((_intel select 9) != ""),
            ["", ", players' recon task " + _taskID] select (_taskID != ""), ["", format [" (%1 known there before anyone looked)", _seeded]] select (_seeded > 0)] call ALiVE_fnc_dump;
        // the side hears it for the place Analyse sent the commander to next, not for every attack
        if (_seeded > 0 && {([_logic, "intelNextID", ""] call ALiVE_fnc_HashGet) == _objectiveID}) then {
            [_logic, "intelNextID", ""] call ALiVE_fnc_HashSet;
            [_logic, "opRadio", format ["Moving on %1. %2 enemy %3 already known there.", [_center] call ALIVE_fnc_taskGetNearestLocationName, _seeded, ["groups are", "group is"] select (_seeded == 1)]] call MAINCLASS;
        };
        if (_seeded > 0) then { [_logic, "intelMarkers", [_objective]] call MAINCLASS };
        _result = true;
    };

    // [objective, state, aircraft]: how the air recon for an objective goes, from ATO (ATO_RECCE_REPORT) or REQUEST_RECON.
    // The air source is "open" when asked for, "accepted" once ATO takes it, "watching" while the aircraft is over the
    // objective (checked every minute while the intel is still wanted), and "closed" when it is turned down, never sent,
    // unanswered, or the aircraft leave, are lost or have watched for 15 minutes
    case "intelAir": {
        _args params ["_objective", ["_state", "", [""]], ["_aircraft", [], [[]]]];
        _result = false;
        private _intel = [_objective, "intel"] call ALiVE_fnc_HashGet;
        // nothing is wanted once the assault has gone ahead
        if (isNil "_intel" || {(_intel select 6) >= 0}) exitWith {};
        private _air = _intel select 1;
        private _side = [_logic, "side", ""] call ALiVE_fnc_HashGet;
        private _objectiveID = [_objective, "objectiveID", ""] call ALiVE_fnc_HashGet;
        private _close = {
            _intel set [1, "closed"];
            ["[OPCOM INTEL] %1 %2: %3", ([_logic, "logName", format ["%1", _side]] call ALiVE_fnc_HashGet), _objectiveID, _this] call ALiVE_fnc_dump;
        };
        switch (_state) do {
            // the request ID goes to ATO once, so a refusal is about this recce: asked for, or accepted then held too long
            case "denied": { if (_air in ["open", "accepted"]) then { "air recon turned down" call _close } };
            case "notsent": { if (_air == "open" && {!(_intel param [10, false])}) then { "no air recon sent" call _close } };
            case "unanswered": { if (_air == "open") then { "no answer about the air recon" call _close } };
            case "done": {
                _intel set [12, true];
                if (_air != "closed") then { format ["the air recon has left (%1 contacts known there)", count (_intel select 4)] call _close };
            };
            // ATO: the recce's last aircraft is home or lost. A report already on its way can't open it again
            case "complete": {
                _intel set [12, true];
                if (_air != "closed") then { format ["the air recon is home (%1 contacts known there)", count (_intel select 4)] call _close };
            };
            case "accepted": {
                if (_air == "open") then {
                    _intel set [1, "accepted"];
                    if ((_intel param [14, -1]) < 0) then { _intel set [11, time] };
                    ["[OPCOM INTEL] %1 %2: air recon accepted", ([_logic, "logName", format ["%1", _side]] call ALiVE_fnc_HashGet), _objectiveID] call ALiVE_fnc_dump;
                };
            };
            case "onstation": {
                // a recce that comes late is still watched, as long as the assault waits
                if (_air == "watching") exitWith {};
                _intel set [1, "watching"];
                ["[OPCOM INTEL] %1 %2: air recon on station (%3 aircraft)", ([_logic, "logName", format ["%1", _side]] call ALiVE_fnc_HashGet), _objectiveID, count _aircraft] call ALiVE_fnc_dump;
                [_logic, _objective, _aircraft select { _x isEqualType objNull && {!isNull _x} }] spawn {
                    params ["_logic", "_objective", "_aircraft"];
                    private _center = [_objective, "center", [0,0,0]] call ALiVE_fnc_HashGet;
                    private _r = ([_objective, "size", 150] call ALiVE_fnc_HashGet) max 200;
                    private _sidesEnemy = [_logic, "sidesenemy", []] call ALiVE_fnc_HashGet;
                    private _until = time + 900;
                    while {
                        private _intel = [_objective, "intel"] call ALiVE_fnc_HashGet;
                        !isNil "_intel" && {(_intel select 6) < 0} && {(_intel select 1) == "watching"} && {time < _until}
                        && {(_aircraft findIf { alive _x }) > -1} && {!([_objective, "deleted", false] call ALiVE_fnc_HashGet)}
                    } do {
                        {
                            private _from = getPosASL _x;
                            if (alive _x && {(_x distance2D _center) < 2500}) then {
                                // seen from the aircraft: no ground in the way, as findProfilesNearPosition looks from the ground
                                private _ids = [];
                                private _poss = [];
                                {
                                    private _p = [_x, "position", []] call ALiVE_fnc_HashGet;
                                    if (count _p > 1) then {
                                        private _to = ATLtoASL [_p select 0, _p select 1, 0];
                                        _to set [2, (_to select 2) + 2];
                                        if !(terrainIntersectASL [_from, _to]) then {
                                            _ids pushBack ([_x, "profileID", ""] call ALiVE_fnc_HashGet);
                                            _poss pushBack _p;
                                        };
                                    };
                                } forEach ([_center, _r * 1.5, [_sidesEnemy, "entity"]] call ALIVE_fnc_getNearProfiles);
                                // the side of the objective it looked from
                                [_logic, "intelReport", [_objective, "air", _ids, _poss, _center getPos [_r, _center getDir _x]]] call ALiVE_fnc_OPCOM;
                            };
                        } forEach _aircraft;
                        sleep 60;
                    };
                    [_logic, "intelAir", [_objective, "done"]] call ALiVE_fnc_OPCOM;
                };
            };
        };
        _result = true;
    };

    // [objective, source "air"|"ground"|"player", entity profile IDs, their positions, where it was seen from]
    case "intelReport": {
        _args params ["_objective", "_source", ["_ids", [], [[]]], ["_poss", [], [[]]], ["_look", [], [[]]]];
        _result = 0;
        private _intel = [_objective, "intel"] call ALiVE_fnc_HashGet;
        if (isNil "_intel") exitWith {};
        // what anyone saw is known to the commander as a whole, for Tasks Only Against Known Enemy too
        [_logic, "reportSeen", [_ids, _poss]] call MAINCLASS;
        private _center = [_objective, "center", [0,0,0]] call ALiVE_fnc_HashGet;
        private _r = ([_objective, "size", 150] call ALiVE_fnc_HashGet) max 200;
        private _contacts = _intel select 4;
        {
            private _id = _x;
            private _p = _poss param [_forEachIndex, []];
            if (_p isEqualType [] && {count _p > 1} && {(_p distance2D _center) <= _r * 1.5}) then {
                private _i = _contacts findIf { (_x select 0) == _id };
                if (_i < 0) then { _contacts pushBack [_id, _p, time, _source] } else { _contacts set [_i, [_id, _p, time, _source]] };
            };
        } forEach _ids;
        if (count _contacts > 500) then { _contacts deleteRange [0, count _contacts - 500] };
        if (_look isNotEqualTo []) then { (_intel select 5) pushBack [_look, time] };
        // the ground recon scans once, and the players' recon reports once
        if (_source in ["ground", "player"]) then { _intel set [[2, 3] select (_source == "player"), "closed"] };
        if (_source == "air" && {(_intel select 1) == "closed"} && {!(_intel param [12, false])}) then { _intel set [1, "open"] };
        ["[OPCOM INTEL] %1 %2: %3 report, %4 seen, %5 contacts known there", [_logic, "logName", [_logic, "side", ""] call ALiVE_fnc_HashGet] call ALiVE_fnc_HashGet, [_objective, "objectiveID", ""] call ALiVE_fnc_HashGet, _source, count _ids, count _contacts] call ALiVE_fnc_dump;
        // what counts for danger: groups still in the game, seen there in the last 15 minutes
        _result = { time - (_x select 2) <= 900 && {!isNil {[ALiVE_ProfileHandler, "getProfile", _x select 0] call ALiVE_fnc_ProfileHandler}} } count _contacts;
        // once TACOM has looked (danger 0 or more), a later report can only make it look more dangerous. Before that it
        // stays -1, which is what sends TACOM's recon in the first place
        private _danger = [_objective, "danger", -1] call ALiVE_fnc_HashGet;
        if (_danger >= 0 && {_result > _danger}) then {
            [_objective, "danger", _result] call ALiVE_fnc_HashSet;
            ["[OPCOM INTEL] %1 %2: danger raised to %3 by a %4 report", [_logic, "logName", [_logic, "side", ""] call ALiVE_fnc_HashGet] call ALiVE_fnc_HashGet, [_objective, "objectiveID", ""] call ALiVE_fnc_HashGet, _result, _source] call ALiVE_fnc_dump;
        };
        [_logic, "intelMarkers", [_objective]] call MAINCLASS;
    };

    // objective: [confidence 0 to 1, contacts]. Sure (1) when what was seen, or seen from, covers at least two of the four
    // quarters around the objective in the last 10 minutes; less than that counts for less, and nothing after 30 minutes
    case "intelAssess": {
        private _objective = _args;
        _result = [1, []];
        private _intel = [_objective, "intel"] call ALiVE_fnc_HashGet;
        if (isNil "_intel") exitWith {};
        private _center = [_objective, "center", [0,0,0]] call ALiVE_fnc_HashGet;
        private _r = ([_objective, "size", 150] call ALiVE_fnc_HashGet) max 200;
        // the players' recon: its report (ALIVE_fnc_taskReconObjective) is [side, position, time, group ids, group
        // positions, task ID], and reporting closes that source
        private _taskID = _intel select 8;
        if (_taskID != "" && {(_intel select 3) == "open"}) then {
            private _i = (missionNamespace getVariable ["ALiVE_reconReports", []]) findIf { (_x param [5, ""]) == _taskID };
            if (_i > -1) then {
                private _rep = (missionNamespace getVariable ["ALiVE_reconReports", []]) select _i;
                [_logic, "intelReport", [_objective, "player", _rep param [3, []], _rep param [4, []], _rep param [1, []]]] call MAINCLASS;
            } else {
                // a task that ended without a report (failed, cancelled, or never given to anyone) closes the source too
                if (!isNil "ALiVE_TaskHandler" && {isNil {[ALiVE_TaskHandler, "getTask", _taskID] call ALIVE_fnc_taskHandler}} && {time - (_intel select 0) > 60}) then { _intel set [3, "closed"] };
            };
        };
        // an air recon ATO has said nothing about after 10 minutes (no ATO answers for this side, or it was dropped) is given
        // up; one ATO accepted is waited for, as long as the Intel Wait allows
        if ((_intel select 1) == "open" && {time - ((_intel select 0) max (_intel param [14, -1])) > 600}) then {
            [_logic, "intelAir", [_objective, "unanswered"]] call MAINCLASS;
        };
        _intel set [4, (_intel select 4) select { time - (_x select 2) <= 1800 }];
        _intel set [5, (_intel select 5) select { time - (_x select 1) <= 1800 }];
        _result = [_logic, "intelScore", _objective] call MAINCLASS;
    };

    // objective: how sure the commander is there, [0..1, contacts seen in the last 30 minutes], from where and how lately
    // anyone looked. Reads only, so the tablet can ask as often as it likes without moving the cycle on
    case "intelScore": {
        private _objective = _args;
        _result = [1, []];
        private _intel = [_objective, "intel"] call ALiVE_fnc_HashGet;
        if (isNil "_intel") exitWith {};
        private _center = [_objective, "center", [0,0,0]] call ALiVE_fnc_HashGet;
        private _r = ([_objective, "size", 150] call ALiVE_fnc_HashGet) max 200;
        private _contacts = (_intel select 4) select { time - (_x select 2) <= 1800 };
        private _looks = (_intel select 5) select { time - (_x select 1) <= 1800 };
        private _quarters = [];
        private _newest = -1;
        {
            _x params ["_p", "_t"];
            if ((_p distance2D _center) <= _r * 3) then { _quarters pushBackUnique (floor ((_center getDir _p) / 90) min 3) };
            _newest = _newest max _t;
        } forEach ((_looks apply { [_x select 0, _x select 1] }) + (_contacts apply { [_x select 1, _x select 2] }));
        private _coverage = (count _quarters) / 4;
        private _age = time - _newest;
        private _conf = if (_newest < 0) then { 0 } else {
            if (_coverage >= 0.5 && {_age <= 600}) then { 1 } else { _coverage * ((1 - ((_age - 600) max 0) / 1200) max 0) }
        };
        _result = [_conf, _contacts];
    };

    // objective: true when its assault may go ahead. Always, unless Battlefield Recon is collecting there: then once
    // the commander is sure enough, everyone sent has reported, or the Intel Wait has run out
    case "intelReady": {
        private _objective = _args;
        _result = true;
        if !([_logic, "intelCycle", false] call ALiVE_fnc_HashGet) exitWith {};
        private _intel = [_objective, "intel"] call ALiVE_fnc_HashGet;
        if (isNil "_intel" || {(_intel select 6) >= 0}) exitWith {};
        private _assess = [_logic, "intelAssess", _objective] call MAINCLASS;
        private _goBy = [_objective, "intelGoBy", ""] call ALiVE_fnc_HashGet;
        // a player's Look again (tablet): for its 10 minutes only being sure enough, or a Go now, lets the assault go
        private _looking = time < ([_objective, "intelLookUntil", -1] call ALiVE_fnc_HashGet);
        private _why = switch (true) do {
            case (_goBy != ""): { format ["ordered by %1", _goBy] };
            case ((_assess select 0) >= ([_logic, "intelConfidence", 0.5] call ALiVE_fnc_HashGet)): { "sure enough" };
            case (_looking): { "" };
            case ((_intel select 3) == "closed" && {(_intel select 8) != ""} && {(_intel select 2) == "closed"}): { "the players' recon has reported" };
            case ((_intel select [1, 3]) isEqualTo ["closed", "closed", "closed"]): { "everyone sent has reported" };
            // counted from when ATO took the recce, if it did, so a slow recce that is coming still gets its full wait
            case (time - ((_intel select 0) max (_intel param [11, -1])) >= ([_logic, "intelTimeout", 1200] call ALiVE_fnc_HashGet)): { "the Intel Wait ran out" };
            default { "" };
        };
        if (_why == "") exitWith { _result = false };
        _intel set [6, time];
        _intel set [7, _why];
        // what was found sets how dangerous it looks, for TACOM's call for help on the way in
        [_objective, "danger", round ((count (_assess select 1)) max ([_objective, "danger", 0] call ALiVE_fnc_HashGet))] call ALiVE_fnc_HashSet;
        ["[OPCOM INTEL] %1 %2: the assault goes ahead, %3 (%4 contacts, sure %5 after %6 s)", [_logic, "side", ""] call ALiVE_fnc_HashGet, [_objective, "objectiveID", ""] call ALiVE_fnc_HashGet,
            _why, count (_assess select 1), (round ((_assess select 0) * 100)) / 100, round (time - (_intel select 0))] call ALiVE_fnc_dump;
        [_logic, "intelMarkers", [_objective, _assess]] call MAINCLASS;
        [_logic, "intelCancelRecon", _objective] call MAINCLASS;
    };

    // objective: the players' recon task this commander gave for it (intelCollect), once it no longer waits on it (the
    // assault has gone ahead, or the objective was let go). AshTray on Discord, 5 Nov: a Reconnoitre task stayed
    // assigned after the objective had been cleared. Taken off as prepCancelTasks takes off a preparation task, with
    // one "Task cancelled" popup. Returns true when one was cancelled
    case "intelCancelRecon": {
        private _objective = _args;
        _result = false;
        private _intel = [_objective, "intel"] call ALiVE_fnc_HashGet;
        if (isNil "_intel" || {isNil "ALiVE_TaskHandler"}) exitWith {};
        private _id = _intel select 8;
        if (_id == "") exitWith {};
        _intel set [3, "closed"];
        private _all = ([ALiVE_TaskHandler, "tasks", ["", [], [], nil]] call ALiVE_fnc_HashGet) select 2;
        private _root = _all select { (_x select 0) == _id };
        if (_root isEqualTo [] || {((_root select 0) select 8) in ["Succeeded", "Failed", "Canceled"]}) exitWith {};
        private _row = +(_root select 0);
        // marked Canceled first, as prepCancelTasks does (#1197)
        private _upd = +_row; _upd set [8, "Canceled"];
        [ALIVE_eventLog, "addEvent", ["TASK_UPDATE", _upd, "OPCOM"] call ALiVE_fnc_event] call ALiVE_fnc_eventLog;
        [ALIVE_eventLog, "addEvent", ["TASK_DELETE", [_id, _row select 1, _row select 2], "OPCOM"] call ALiVE_fnc_event] call ALiVE_fnc_eventLog;
        ["[OPCOM INTEL] %1 %2: the players' recon task %3 cancelled, no longer needed", [_logic, "side", ""] call ALiVE_fnc_HashGet,
            [_objective, "objectiveID", ""] call ALiVE_fnc_HashGet, _id] call ALiVE_fnc_dump;
        _result = true;
    };

    // [objective, assessment if already made]: with Intel Markers on, what the commander knows of it goes to the maps of the
    // players on its side (ALiVE_fnc_OPCOMIntelMarkers), joiners included; a picture the same as the last one isn't sent
    // again. The markers are named for this commander and objective, so two commanders at one town keep their own. The
    // first time, a watch starts that takes them off once the objective is no longer being attacked: taken, given up
    // (an enemy objective is labelled "attack" again then) or removed
    case "intelMarkers": {
        _args params ["_objective", ["_assess", []]];
        _result = false;
        if !([_logic, "intelMarkers", false] call ALiVE_fnc_HashGet) exitWith {};
        private _intel = [_objective, "intel"] call ALiVE_fnc_HashGet;
        if (isNil "_intel") exitWith {};
        private _sideObj = switch ([_logic, "side", ""] call ALiVE_fnc_HashGet) do {
            case "WEST": { west }; case "EAST": { east }; case "GUER": { resistance }; default { sideUnknown };
        };
        if (_sideObj == sideUnknown) exitWith {};
        private _id = format ["%1_%2", [_logic, "opcomID", ""] call ALiVE_fnc_HashGet, [_objective, "objectiveID", ""] call ALiVE_fnc_HashGet];
        private _jip = "ALiVE_intel_" + _id;
        if (_assess isEqualTo []) then { _assess = [_logic, "intelAssess", _objective] call MAINCLASS };
        private _dots = (_assess select 1) apply {
            private _p = [ALIVE_profileHandler, "getProfile", _x select 0] call ALIVE_fnc_profileHandler;
            private _s = if (isNil "_p") then { "" } else { [_p, "side", ""] call ALiVE_fnc_HashGet };
            [_x select 1, switch (_s) do { case "WEST": { "ColorBLUFOR" }; case "EAST": { "ColorOPFOR" }; case "GUER": { "ColorIndependent" }; default { "ColorRed" } }]
        };
        // red once it is as sure as this commander needs to be (Intel Needed Before Attacking)
        private _sure = (_assess select 0) >= ([_logic, "intelConfidence", 0.5] call ALiVE_fnc_HashGet);
        private _picture = [[_objective, "center", [0,0,0]] call ALiVE_fnc_HashGet, ([_objective, "size", 150] call ALiVE_fnc_HashGet) max 200, _assess select 0, _dots select [0, 100], _sure];
        if (_picture isEqualTo ([_objective, "intelMarkLast", []] call ALiVE_fnc_HashGet)) exitWith {};
        [_objective, "intelMarkLast", _picture] call ALiVE_fnc_HashSet;
        [_id, _picture] remoteExecCall ["ALiVE_fnc_OPCOMIntelMarkers", _sideObj, _jip];
        if !([_objective, "intelMarked", false] call ALiVE_fnc_HashGet) then {
            [_objective, "intelMarked", true] call ALiVE_fnc_HashSet;
            [_objective, _id, _sideObj, _jip] spawn {
                params ["_objective", "_id", "_sideObj", "_jip"];
                waitUntil {
                    sleep 15;
                    [_objective, "deleted", false] call ALiVE_fnc_HashGet
                    || {([_objective, "opcom_state", ""] call ALiVE_fnc_HashGet) != "attacking"}
                };
                [_objective, "intelMarked", false] call ALiVE_fnc_HashSet;
                [_objective, "intelMarkLast", []] call ALiVE_fnc_HashSet;
                remoteExecCall ["", _jip];
                [_id, []] remoteExecCall ["ALiVE_fnc_OPCOMIntelMarkers", _sideObj];
            };
        };
        _result = true;
    };

    // Exploit (Battlefield Recon): once an objective this commander was finding out about has changed hands to its
    // side (the occupation look, not the capture groups' arrival), or one it held came through a fight, it goes over what
    // its side saw there. Each group seen is judged only from what the side knows: gone from the game where it was last
    // seen, destroyed; seen again since, farther off, falling back (towards the nearest objective that covers where it was
    // last seen); otherwise unaccounted for. Called unscheduled after each occupation look, as intelAnalyse may reorder
    // the objectives. Returns [[objectiveID, seen, destroyed, [[towardID, groups], ...], unaccounted, falling back], ...]
    case "intelExploit": {
        _result = [];
        if !([_logic, "intelCycle", false] call ALiVE_fnc_HashGet) exitWith {};
        if !(([_logic, "controltype", ""] call ALiVE_fnc_HashGet) in ["invasion", "occupation", "assault", "frontline"]) exitWith {};
        private _now = [_logic, "clusteroccupation", []] call ALiVE_fnc_HashGet;
        private _prev = [_logic, "clusteroccupationPrevious", []] call ALiVE_fnc_HashGet;
        if (count _prev < 3 || {count _now < 3}) exitWith {};
        private _prevEnemy = (_prev select 1) apply { _x select 0 };
        private _prevContested = (_prev select 2) apply { _x select 0 };
        private _byID = [_logic, "objectivesByID"] call ALiVE_fnc_HashGet;
        if (isNil "_byID") exitWith {};
        private _objectives = [_logic, "objectives", []] call ALiVE_fnc_HashGet;
        private _seen = [_logic, "knownSeen"] call ALiVE_fnc_HashGet;
        private _side = [_logic, "side", ""] call ALiVE_fnc_HashGet;
        {
            private _oid = _x select 0;
            private _obj = _byID get _oid;
            if (!isNil "_obj" && {_oid in _prevEnemy || {_oid in _prevContested}} && {time - ([_obj, "intelExploitedAt", -1e9] call ALiVE_fnc_HashGet) >= 600}) then {
                private _intel = [_obj, "intel"] call ALiVE_fnc_HashGet;
                // taken: its assault went ahead in the last 30 minutes and this picture hasn't been gone over yet. An
                // objective taken long ago, lost and back again isn't judged on that old picture
                private _taken = !isNil "_intel" && {(_intel select 6) >= 0} && {time - (_intel select 6) <= 1800} && {!(_intel param [13, false])};
                private _held = !_taken && {_oid in _prevContested} && {([_obj, "opcom_state", ""] call ALiVE_fnc_HashGet) in ["defend", "defending", "reserve", "reserving", "idle"]};
                if (_taken || _held) then {
                    [_obj, "intelExploitedAt", time] call ALiVE_fnc_HashSet;
                    if (_taken) then { _intel set [13, true] };
                    private _center = [_obj, "center", [0,0,0]] call ALiVE_fnc_HashGet;
                    private _r = ([_obj, "size", 150] call ALiVE_fnc_HashGet) max 200;
                    private _sightings = [];
                    if (_taken) then {
                        _sightings = (_intel select 4) apply { [_x select 0, _x select 1, _x select 2] };
                    } else {
                        if (!isNil "_seen") then {
                            // the attackers seen at it in the last 30 minutes
                            { if ((_x find "report_") != 0 && {time - (_y select 1) <= 1800} && {((_y select 0) distance2D _center) <= _r * 1.5}) then { _sightings pushBack [_x, _y select 0, _y select 1] } } forEach _seen;
                        };
                    };
                    private _destroyed = 0;
                    private _unaccounted = 0;
                    private _back = 0;
                    private _toward = createHashMap;
                    {
                        _x params ["_id", "_p", "_t"];
                        private _prof = [ALiVE_ProfileHandler, "getProfile", _id] call ALiVE_fnc_ProfileHandler;
                        private _k = if (isNil "_seen") then { nil } else { _seen get _id };
                        // where it was last seen: a newer sighting than the one at the objective wins
                        private _newer = !isNil "_k" && {(_k select 1) > _t};
                        private _lastP = if (_newer) then { _k select 0 } else { _p };
                        switch (true) do {
                            case (isNil "_prof" && {(_lastP distance2D _center) <= _r * 1.5}): { _destroyed = _destroyed + 1 };
                            // a held objective's fight: only what was destroyed there is known for sure
                            case (_held): {};
                            case (!isNil "_prof" && {_newer} && {((_k select 0) distance2D _center) > _r * 1.5}): {
                                _back = _back + 1;
                                private _lp = _k select 0;
                                private _best = "";
                                private _bestD = 1e9;
                                {
                                    private _oc = [_x, "center", [0,0,0]] call ALiVE_fnc_HashGet;
                                    private _d = _lp distance2D _oc;
                                    if (!(_x isEqualRef _obj) && {([_x, "opcom_state", ""] call ALiVE_fnc_HashGet) in ["attack", "unassigned"]}
                                        && {_d <= 3 * (([_x, "size", 150] call ALiVE_fnc_HashGet) max 200)} && {_d < _bestD}) then {
                                        _bestD = _d;
                                        _best = [_x, "objectiveID", ""] call ALiVE_fnc_HashGet;
                                    };
                                } forEach _objectives;
                                if (_best != "") then { _toward set [_best, (_toward getOrDefault [_best, 0]) + 1] };
                            };
                            default { _unaccounted = _unaccounted + 1 };
                        };
                    } forEach _sightings;
                    private _towardList = [];
                    { _towardList pushBack [_x, _y] } forEach _toward;
                    _towardList = [_towardList, [], { _x select 1 }, "DESCEND"] call BIS_fnc_sortBy;
                    ["[OPCOM INTEL] %1 %2 %3: %4 groups seen there, %5 destroyed, %6 last seen falling back (%7), %8 unaccounted for", _side, _oid, ["held", "taken"] select _taken,
                        count _sightings, _destroyed, _back, (_towardList apply { format ["%1 toward %2", _x select 1, _x select 0] }) joinString ", ", _unaccounted] call ALiVE_fnc_dump;
                    // a held objective is only worth a word when the enemy lost groups there
                    if (_held) then { _unaccounted = 0 };
                    private _ex = [_oid, [_destroyed, count _sightings] select _taken, _destroyed, _towardList, _unaccounted, _back];
                    if (_taken || {_destroyed > 0}) then { [_logic, "intelAnalyse", _ex] call MAINCLASS };
                    _result pushBack _ex;
                };
            };
        } forEach (_now select 0);
    };

    // Analyse: what Exploit found decides what comes next. The objective most of the fallen-back groups were last seen
    // heading for goes to the front of the commander's list, as long as it is one it may attack, and the side hears why.
    // Its Find then starts from what is already known there (intelCollect). Nothing seen, nothing said or changed
    case "intelAnalyse": {
        _args params ["_oid", "_seenN", "_destroyed", "_toward", "_unaccounted", "_back"];
        _result = "";
        private _byID = [_logic, "objectivesByID"] call ALiVE_fnc_HashGet;
        if (isNil "_byID") exitWith {};
        private _obj = _byID get _oid;
        if (isNil "_obj" || {_seenN < 1}) exitWith {};
        private _side = [_logic, "side", ""] call ALiVE_fnc_HashGet;
        private _place = [[_obj, "center", [0,0,0]] call ALiVE_fnc_HashGet] call ALIVE_fnc_taskGetNearestLocationName;
        private _next = "";
        private _nextPlace = "";
        if (_toward isNotEqualTo []) then {
            (_toward select 0) params ["_nid", "_groups"];
            private _nobj = _byID get _nid;
            if (!isNil "_nobj" && {_groups >= 1} && {([_nobj, "opcom_state", ""] call ALiVE_fnc_HashGet) in ["attack", "unassigned"]}) then {
                [_logic, "reorderObjective", [_nid, 0]] call MAINCLASS;
                [_logic, "intelNextID", _nid] call ALiVE_fnc_HashSet;
                _next = _nid;
                _nextPlace = [[_nobj, "center", [0,0,0]] call ALiVE_fnc_HashGet] call ALIVE_fnc_taskGetNearestLocationName;
                ["[OPCOM INTEL] %1: %2 moved to the front, %3 groups last seen heading there from %4", ([_logic, "logName", format ["%1", _side]] call ALiVE_fnc_HashGet), _nid, _groups, _oid] call ALiVE_fnc_dump;
            };
        };
        private _text = format ["At %1, %2 seen: %3 destroyed", _place, [format ["%1 enemy groups were", _seenN], "1 enemy group was"] select (_seenN == 1), _destroyed];
        if (_back > 0) then {
            _text = _text + format [", %1 last seen falling back%2", _back, ["", " toward " + _nextPlace] select (_nextPlace != "")];
        };
        if (_unaccounted > 0) then { _text = _text + format [", %1 not accounted for", _unaccounted] };
        _text = _text + ".";
        if (_next != "") then { _text = _text + format [" %1 is next.", _nextPlace] };
        [_obj, "intelExploitText", format ["%1 %2", [daytime, "HH:MM"] call BIS_fnc_timeToString, _text]] call ALiVE_fnc_HashSet;
        [_logic, "opRadio", _text] call MAINCLASS;
        _result = _next;
    };

    // the tablet's Commander's Picture: one plain row per objective this commander is finding out about or has found out
    // about, newest first, at most 20. With _withPos false (the commander's Intel Markers off) no position leaves the
    // server: the rows carry counts only. Reads only (intelScore), never moves the cycle on.
    // Row: [objectiveID, place, grid, centre, radius, state, seconds since, sure 0..1, sure enough, air, ground, players,
    // players' task title, contacts [[kind, grid, position, age, source]] (6 newest), contact count, vehicle count,
    // why it went in, danger, looks [position], what was found once it fell, Look agains used]
    case "intelPicture": {
        _args params [["_withPos", false, [false]]];
        _result = [];
        if !([_logic, "intelCycle", false] call ALiVE_fnc_HashGet) exitWith {};
        private _bar = [_logic, "intelConfidence", 0.5] call ALiVE_fnc_HashGet;
        private _rows = [];
        {
            private _obj = _x;
            private _intel = [_obj, "intel"] call ALiVE_fnc_HashGet;
            if (!isNil "_intel") then {
                private _center = [_obj, "center", [0,0,0]] call ALiVE_fnc_HashGet;
                private _r = ([_obj, "size", 150] call ALiVE_fnc_HashGet) max 200;
                private _score = [_logic, "intelScore", _obj] call MAINCLASS;
                private _opState = [_obj, "opcom_state", ""] call ALiVE_fnc_HashGet;
                private _state = switch (true) do {
                    case ((_intel select 6) < 0): { "looking" };
                    case (_intel param [13, false]): { "taken" };
                    case (_opState in ["attack", "attacking"]): { "going in" };
                    case (_opState in ["defend", "defending", "reserve", "reserving", "idle"]): { "taken" };
                    default { "let go" };
                };
                private _taskTitle = "";
                if ((_intel select 8) != "" && {!isNil "ALiVE_TaskHandler"}) then {
                    private _task = [ALiVE_TaskHandler, "getTask", _intel select 8] call ALIVE_fnc_taskHandler;
                    if (!isNil "_task" && {_task isEqualType []}) then { _taskTitle = _task param [5, ""]; if !(_taskTitle isEqualType "") then { _taskTitle = "" } };
                };
                private _contacts = +(_score select 1);
                _contacts = [_contacts, [], { _x select 2 }, "DESCEND"] call BIS_fnc_sortBy;
                private _veh = 0;
                private _shown = [];
                {
                    _x params ["_id", "_p", "_t", ["_src", ""]];
                    private _prof = [ALiVE_ProfileHandler, "getProfile", _id] call ALiVE_fnc_ProfileHandler;
                    private _kind = switch (true) do {
                        case (isNil "_prof"): { "lost" };
                        case (([_prof, "type", ""] call ALiVE_fnc_HashGet) == "vehicle"): { "vehicle" };
                        case (count (([_prof, "vehicleAssignments", [[],[]]] call ALiVE_fnc_HashGet) select 1) > 0): { "vehicle" };
                        default { "group" };
                    };
                    if (_kind == "vehicle") then { _veh = _veh + 1 };
                    if (count _shown < 6) then {
                        _shown pushBack [_kind, if (_withPos) then { mapGridPosition _p } else { "" }, if (_withPos) then { _p } else { [] }, round (time - _t), _src];
                    };
                } forEach _contacts;
                private _looks = if (_withPos) then {
                    (((_intel select 5) select { time - (_x select 1) <= 1800 }) apply { _x select 0 }) select [0, 20]
                } else { [] };
                _rows pushBack [
                    [_obj, "objectiveID", ""] call ALiVE_fnc_HashGet,
                    [_center] call ALIVE_fnc_taskGetNearestLocationName,
                    mapGridPosition _center, _center, _r, _state,
                    round (time - (_intel select 0)), _score select 0, (_score select 0) >= _bar,
                    _intel select 1, _intel select 2, _intel select 3, _taskTitle,
                    _shown, count _contacts, _veh, _intel select 7,
                    [_obj, "danger", -1] call ALiVE_fnc_HashGet, _looks,
                    [_obj, "intelExploitText", ""] call ALiVE_fnc_HashGet,
                    [_obj, "intelLooks", 0] call ALiVE_fnc_HashGet
                ];
            };
        } forEach ([_logic, "objectives", []] call ALiVE_fnc_HashGet);
        _rows = [_rows, [], { _x select 6 }, "ASCEND"] call BIS_fnc_sortBy;
        _result = _rows select [0, 20];
    };

    // [objective, how many]: the vehicles the commander knows are at an objective, from what its intel has seen, the most
    // recently seen first: [[profile IDs], [where each was last seen]]. Used by the strike that follows the attack order
    // and by a player's Strike from the tablet
    case "intelKnownVehicles": {
        _args params ["_objective", ["_max", 3]];
        _result = [[], []];
        private _intel = [_objective, "intel"] call ALiVE_fnc_HashGet;
        if (isNil "_intel" || {isNil "ALiVE_ProfileHandler"}) exitWith {};
        private _newest = +(_intel select 4);
        reverse _newest;
        {
            private _id = _x select 0;
            if (count (_result select 0) < _max && {!(_id in (_result select 0))}) then {
                private _kp = [ALiVE_ProfileHandler, "getProfile", _id] call ALiVE_fnc_ProfileHandler;
                if (!isNil "_kp" && {count (([_kp, "vehicleAssignments", [[],[]]] call ALIVE_fnc_hashGet) select 1) > 0}) then {
                    (_result select 0) pushBack _id;
                    (_result select 1) pushBack (_x select 1);
                };
            };
        } forEach _newest;
    };

    // a player's Go now from the tablet: [objective, player name]. The assault goes ahead at the next look (intelHold
    // checks every 15 seconds), or at once if the commander is already asking. Returns true when it was still waiting
    case "intelRelease": {
        _args params ["_objective", ["_by", "a player", [""]]];
        _result = false;
        private _intel = [_objective, "intel"] call ALiVE_fnc_HashGet;
        if (isNil "_intel" || {(_intel select 6) >= 0}) exitWith {};
        [_objective, "intelGoBy", _by] call ALiVE_fnc_HashSet;
        [_logic, "intelReady", _objective] call MAINCLASS;
        _result = true;
    };

    // a player's Look again from the tablet: [objective]. The commander waits up to 10 minutes more there unless it
    // becomes sure first, and asks the air commander for another recce when the last one is over. Twice at most.
    // Returns [done, air asked again]
    case "intelLook": {
        private _objective = _args;
        _result = [false, false];
        private _intel = [_objective, "intel"] call ALiVE_fnc_HashGet;
        if (isNil "_intel" || {(_intel select 6) >= 0}) exitWith {};
        private _n = [_objective, "intelLooks", 0] call ALiVE_fnc_HashGet;
        if (_n >= 2) exitWith {};
        [_objective, "intelLooks", _n + 1] call ALiVE_fnc_HashSet;
        [_objective, "intelLookUntil", time + 600] call ALiVE_fnc_HashSet;
        private _air = false;
        if ((_intel select 1) != "open" && {(_intel select 1) != "accepted"} && {(_intel select 1) != "watching"}
            && {["ALiVE_mil_ato"] call ALiVE_fnc_isModuleAvailable} && {["ALiVE_mil_ato"] call ALiVE_fnc_isModuleInitialised} && {!isNil "ALIVE_eventLog"}) then {
            private _oid = [_objective, "objectiveID", ""] call ALiVE_fnc_HashGet;
            private _reqID = format ["OPCOM_%1_%2", _oid, floor time];
            if (isNil {[_logic, "intelListenerID"] call ALiVE_fnc_HashGet}) then {
                [_logic, "intelListenerID", [ALIVE_eventLog, "addListener", [_logic, ["ATO_RECCE_REPORT"]]] call ALIVE_fnc_eventLog] call ALiVE_fnc_HashSet;
            };
            _intel set [1, "open"];
            _intel set [9, _reqID];
            _intel set [10, true];
            _intel set [12, false];
            if (count _intel < 15) then { _intel resize 15 };
            _intel set [14, time];
            // the same recce the attack order asks for (REQUEST_RECON), over the objective
            private _center = [_objective, "center", [0,0,0]] call ALiVE_fnc_HashGet;
            private _side = [_logic, "side", "WEST"] call ALiVE_fnc_HashGet;
            private _factions = [_logic, "factions", []] call ALiVE_fnc_HashGet;
            private _building = (nearestObjects [_center, ["House"], 150]) param [0, objNull];
            private _reqData = ["Recce", [_side] call ALiVE_fnc_sideTextToObject, _factions select 0, _center,
                ["GREEN", 1200, "NORMAL", 0.1, 0.75, 1000, 15, [[_building], []] select (isNull _building)], _reqID];
            [ALIVE_eventLog, "addEvent", ['ATO_REQUEST', _reqData, "OPCOM"] call ALIVE_fnc_event] call ALIVE_fnc_eventLog;
            _air = true;
        };
        ["[OPCOM INTEL] %1 %2: a player asked to look again (%3 of 2)%4", [_logic, "side", ""] call ALiVE_fnc_HashGet,
            [_objective, "objectiveID", ""] call ALiVE_fnc_HashGet, _n + 1, ["", ", air recon asked again"] select _air] call ALiVE_fnc_dump;
        _result = [true, _air];
    };

    // objective: its recon is done but intelReady says wait. The groups stay where they are, and once it is ready the
    // recon's completion goes back on the commander's queue, so the capture is ordered as it would have been. An
    // objective no longer being attacked (lost, given up, removed) is let go
    case "intelHold": {
        private _objective = _args;
        ["[OPCOM INTEL] %1 %2: the assault waits for intel", [_logic, "logName", [_logic, "side", ""] call ALiVE_fnc_HashGet] call ALiVE_fnc_HashGet, [_objective, "objectiveID", ""] call ALiVE_fnc_HashGet] call ALiVE_fnc_dump;
        [_logic, _objective] spawn {
            params ["_logic", "_objective"];
            waitUntil {
                sleep 15;
                [_objective, "deleted", false] call ALiVE_fnc_HashGet
                || {([_objective, "opcom_state", ""] call ALiVE_fnc_HashGet) != "attacking"}
                || {[_logic, "intelReady", _objective] call ALiVE_fnc_OPCOM}
            };
            if ([_objective, "deleted", false] call ALiVE_fnc_HashGet || {([_objective, "opcom_state", ""] call ALiVE_fnc_HashGet) != "attacking"}) exitWith {
                [_logic, "intelCancelRecon", _objective] call ALiVE_fnc_OPCOM;
            };
            private _fsm = [_logic, "OPCOM_FSM", -1] call ALiVE_fnc_HashGet;
            private _queue = _fsm getFSMVariable ["_OPCOM_QUEUE", []];
            _queue pushBack ["completed", ["recon", _objective]];
            _fsm setFSMVariable ["_OPCOM_QUEUE", _queue];
        };
        _result = true;
    };

    // Dug In (WoodenPlankGames, Discord 30 Oct). [profile IDs] or nothing for all: every group of this commander's
    // factions at an objective it holds is written on that objective as one of its own ("dugInMembers"), so a group
    // sent to help elsewhere is sent back there. Ground vehicles among them are parked where they are, with the same
    // pin roadblock guards use ("dugInPinned"); aircraft and boats are left to fly and sail. The lists are on the
    // objective, which is saved with the commander, and the pin is saved with the profile.
    // "unassigned" counts as held: that's every objective just after the start or a change of stance, before the
    // first look at who is where, and parking then is what keeps the vehicles from being sent off by the first orders
    case "dugInPin": {
        private _only = if (_args isEqualType []) then { _args } else { [] };
        private _side = [_logic, "side", "EAST"] call ALiVE_fnc_HashGet;
        private _factions = ([_logic, "factions", []] call ALiVE_fnc_HashGet) apply { toLower _x };
        if (isNil "ALIVE_profileStationary") then { ALIVE_profileStationary = [] call ALIVE_fnc_hashCreate };
        private _objectives = [_logic, "objectives", []] call ALiVE_fnc_HashGet;
        private _held = _objectives select { ([_x, "opcom_state", ""] call ALiVE_fnc_HashGet) in ["unassigned", "reserve", "reserving", "defend", "defending", "idle"] };
        private _members = 0;
        private _pinned = 0;
        // a group already written on one objective keeps that one as its home
        private _known = [];
        { _known append ([_x, "dugInMembers", []] call ALiVE_fnc_HashGet) } forEach _objectives;
        // a group with an order still running is never parked: clearing its waypoint would leave the order open
        private _ordered = ([_logic, "pendingorders", []] call ALiVE_fnc_HashGet) apply { _x select 1 };
        // nor one on its way to defend somewhere, or held by another objective, as it passes
        private _sections = _objectives apply {
            [_x, [_x, "section", []] call ALiVE_fnc_HashGet, ([_x, "opcom_state", ""] call ALiVE_fnc_HashGet) in ["defend", "defending"]]
        };

        private _take = {
            params ["_objective", "_profile"];
            private _pid = [_profile, "profileID", ""] call ALiVE_fnc_HashGet;
            if (_pid == "" || {!(toLower ([_profile, "faction", ""] call ALiVE_fnc_HashGet) in _factions)}) exitWith {};
            if !(_pid in _known) then {
                private _mine = [_objective, "dugInMembers", []] call ALiVE_fnc_HashGet;
                _mine pushBack _pid;
                [_objective, "dugInMembers", _mine] call ALiVE_fnc_HashSet;
                _known pushBack _pid;
                _members = _members + 1;
            };
            private _parked = [_objective, "dugInPinned", []] call ALiVE_fnc_HashGet;
            if (_pid in _parked || {_pid in _ordered}) exitWith {};
            private _vehIDs = [_profile, "vehiclesInCommandOf", []] call ALiVE_fnc_HashGet;
            private _aa = if (!isNil "ALIVE_aaProfileBehaviour") then { [ALIVE_aaProfileBehaviour, _pid] call ALIVE_fnc_hashGet } else { nil };
            private _ground = _vehIDs isNotEqualTo [] && {(_vehIDs findIf {
                private _vp = [ALIVE_profileHandler, "getProfile", _x] call ALIVE_fnc_profileHandler;
                private _class = if (isNil "_vp") then { "" } else { [_vp, "vehicleClass", ""] call ALiVE_fnc_HashGet };
                _class isKindOf "Air" || {_class isKindOf "Ship"}
            }) < 0};
            private _moving = _sections findIf { (_x select 2 || {!((_x select 0) isEqualTo _objective)}) && {_pid in (_x select 1)} } >= 0;
            if (_ground && {isNil "_aa"} && {!_moving}) then {
                [_profile, "clearWaypoints"] call ALIVE_fnc_profileEntity;
                [_profile, "clearActiveCommands"] call ALIVE_fnc_profileEntity;
                [ALIVE_profileStationary, _pid, true] call ALIVE_fnc_hashSet; if (isNil "ALIVE_profileStationaryBy") then { ALIVE_profileStationaryBy = [] call ALIVE_fnc_hashCreate }; [ALIVE_profileStationaryBy, _pid, "dugin"] call ALIVE_fnc_hashSet;
                _parked pushBack _pid;
                [_objective, "dugInPinned", _parked] call ALiVE_fnc_HashSet;
                _pinned = _pinned + 1;
            };
        };

        if (_only isEqualTo []) then {
            {
                private _objective = _x;
                private _r = ([_objective, "size", 150] call ALiVE_fnc_HashGet) + 50;
                {
                    [_objective, _x] call _take;
                } forEach ([[_objective, "center", [0,0,0]] call ALiVE_fnc_HashGet, _r, [_side, "entity"]] call ALIVE_fnc_getNearProfiles);
            } forEach _held;
        } else {
            // named groups (a reserve vehicle just crewed, which can stand a few hundred metres out) go to the
            // nearest objective it holds within a kilometre
            {
                private _profile = [ALIVE_profileHandler, "getProfile", _x] call ALIVE_fnc_profileHandler;
                if (!isNil "_profile" && {_held isNotEqualTo []}) then {
                    private _pos = [_profile, "position", [0,0,0]] call ALiVE_fnc_HashGet;
                    private _near = [_held, [_pos], { _input0 distance2D ([_x, "center", [0,0,0]] call ALiVE_fnc_HashGet) }, "ASCEND"] call BIS_fnc_sortBy;
                    private _objective = _near select 0;
                    if ((_pos distance2D ([_objective, "center", [0,0,0]] call ALiVE_fnc_HashGet)) < 1000) then {
                        [_objective, _profile] call _take;
                    };
                };
            } forEach _only;
        };

        if (_members + _pinned > 0) then {
            ["[OPCOM DUGIN] %1: %2 groups now hold an objective, %3 ground vehicle groups parked", ([_logic, "logName", format ["%1", _side]] call ALiVE_fnc_HashGet), _members, _pinned] call ALiVE_fnc_dump;
        };
        _result = _pinned;
    };

    // Leaving Dug In: only the vehicles Dug In parked are let go, never a roadblock's or a composition's
    case "dugInUnpin": {
        private _freed = 0;
        {
            private _objective = _x;
            {
                if (!isNil "ALIVE_profileStationary") then { [ALIVE_profileStationary, _x] call ALIVE_fnc_hashRem; if (!isNil "ALIVE_profileStationaryBy") then { [ALIVE_profileStationaryBy, _x] call ALIVE_fnc_hashRem } };
                private _profile = [ALIVE_profileHandler, "getProfile", _x] call ALIVE_fnc_profileHandler;
                if (!isNil "_profile") then { [_profile, "busy", false] call ALiVE_fnc_HashSet };
                _freed = _freed + 1;
            } forEach ([_objective, "dugInPinned", []] call ALiVE_fnc_HashGet);
            [_objective, "dugInPinned", []] call ALiVE_fnc_HashSet;
            [_objective, "dugInMembers", []] call ALiVE_fnc_HashSet;
        } forEach ([_logic, "objectives", []] call ALiVE_fnc_HashGet);
        ["[OPCOM DUGIN] %1: %2 parked vehicle groups free to move", [_logic, "logName", [_logic, "side", ""] call ALiVE_fnc_HashGet] call ALiVE_fnc_HashGet, _freed] call ALiVE_fnc_dump;
        _result = _freed;
    };

    // [profile ID]: the objective a Dug In group holds, or nothing if it isn't one of them
    case "dugInHome": {
        private _pid = _args;
        _result = nil;
        {
            if (_pid in ([_x, "dugInMembers", []] call ALiVE_fnc_HashGet)) exitWith { _result = _x };
        } forEach ([_logic, "objectives", []] call ALiVE_fnc_HashGet);
    };

    // What this commander knows of the enemy (A. Ares on Discord, 21 Oct), for Tasks Only Against Known Enemy:
    // [entity profile IDs, their last known positions], from what its units have seen in the last 30 minutes, its spot
    // reports (when C2ISTAR shows intel) and the groups its units can see now
    case "knownEnemy": {
        private _ids = [];
        private _pos = [];
        private _seen = [_logic, "knownSeen"] call ALiVE_fnc_HashGet;
        if (!isNil "_seen") then {
            {
                if (time - (_y select 1) > 1800) then { _seen deleteAt _x } else { _ids pushBack _x; _pos pushBack (_y select 0) };
            } forEach +_seen;
        };
        private _G2 = [_logic, "G2"] call ALiVE_fnc_HashGet;
        if (!isNil "_G2") then {
            private _reports = _G2 getVariable ["spotrepsByProfileID", createHashMap];
            {
                if !(_x in _ids) then {
                    _ids pushBack _x;
                    _pos pushBack (_y getOrDefault ["position", [0,0,0]]);
                };
            } forEach _reports;
        };
        {
            if (_x isEqualType [] && {count _x > 1} && {!((_x select 0) in _ids)}) then {
                _ids pushBack (_x select 0);
                _pos pushBack (_x select 1);
            };
        } forEach ([_logic, "knownentities", []] call ALiVE_fnc_HashGet);
        // and what players reported from a reconnaissance task (ALIVE_fnc_taskReconObjective): [side, position, time,
        // group ids, group positions], for this side, in the last 30 minutes
        private _mySide = [_logic, "side", "WEST"] call ALiVE_fnc_HashGet;
        {
            _x params ["_rSide", "", "_rTime", ["_rIds", []], ["_rPos", []]];
            if (_rSide == _mySide && {time - _rTime <= 1800}) then {
                { if !(_x in _ids) then { _ids pushBack _x; _pos pushBack (_rPos param [_forEachIndex, [0,0,0]]) } } forEach _rIds;
            };
        } forEach (missionNamespace getVariable ["ALiVE_reconReports", []]);
        _result = [_ids, _pos];
    };

    // What players tell this commander (A. Ares on Discord, 23 Oct): [entity profile IDs, their positions, the places
    // reported] from a spot report, a prisoner's or a civilian's answer, remembered as if its own units had seen them
    // (ALIVE_fnc_taskKnownEnemy "report"). Each place is kept too, under a key no profile has, so a hideout or a parked
    // vehicle reported with no group beside it still counts as known (knownPlace, knownVehicle). Known for the next 30
    // minutes, like the rest of "knownEnemy"; older entries are dropped here as well
    case "reportSeen": {
        _args params [["_ids", [], [[]]], ["_poss", [], [[]]], ["_places", [], [[]]]];
        private _seen = [_logic, "knownSeen"] call ALiVE_fnc_HashGet;
        if (isNil "_seen") then { _seen = createHashMap; [_logic, "knownSeen", _seen] call ALiVE_fnc_HashSet };
        { if (time - (_y select 1) > 1800) then { _seen deleteAt _x } } forEach +_seen;
        { if (_x isEqualType "") then { _seen set [_x, [_poss param [_forEachIndex, [0,0,0]], time]] } } forEach _ids;
        { if (_x isEqualType [] && {count _x > 1}) then { _seen set [format ["report_%1_%2", round (_x select 0), round (_x select 1)], [_x, time]] } } forEach _places;
        _result = count _ids;
    };

    // [vehicle profile, knownEnemy's answer]: true when a group crewing it has been seen, or it stands within 100 m of
    // where a seen group was (they saw the gun, not just the gunners: an empty or uncrewed one too)
    case "knownVehicle": {
        _args params ["_vehicle", "_known"];
        private _crew = [_vehicle, "entitiesInCommandOf", []] call ALiVE_fnc_HashGet;
        _result = (_crew findIf { _x in (_known select 0) }) > -1;
        if (!_result) then {
            private _vp = [_vehicle, "position", []] call ALiVE_fnc_HashGet;
            if (_vp isEqualType [] && {count _vp > 1}) then {
                _result = ((_known select 1) findIf { _x isEqualType [] && {count _x > 1} && {(_x distance2D _vp) < 100} }) > -1;
            };
        };
    };

    // [position, knownEnemy's answer]: true when the commander can know what is at a place: a spotted enemy group was
    // last seen within 300 m of it, or one of its own groups is within 500 m (as close as its units see, scanning)
    case "knownPlace": {
        _args params ["_place", "_known"];
        _result = ((_known select 1) findIf { _x isEqualType [] && {count _x > 1} && {(_x distance2D _place) < 300} }) > -1;
        if (!_result) then {
            _result = ([_place, 500, [[_logic, "side", "WEST"] call ALiVE_fnc_HashGet, "entity"]] call ALIVE_fnc_getNearProfiles) isNotEqualTo [];
        };
    };

    // a radio call to the commander's side from its HQ (The Horny Latino on Discord, 20 Oct); the last one sent is kept
    // on the module for tests
    ///////////////////////////////////////////////////
    // Go (Hold Until Go): every commander holding lets go and starts, and the air commander with them.
    // Server only; the caller has already checked who may give it. [name of who gave it]
    ///////////////////////////////////////////////////
    case "go": {
        if !(isServer) exitWith {};
        private _by = if (_args isEqualType "") then {_args} else {""};
        missionNamespace setVariable ["ALiVE_OPCOM_goGiven", true];
        private _held = (missionNamespace getVariable ["OPCOM_instances", []]) select { [_x,"startPaused",false] call ALiVE_fnc_HashGet };
        _result = count _held;
        // Auto Pause has the modules stopped because nobody is on (a Go from the server's console): they are only let
        // go here, and start with the rest when a player joins
        private _autoPaused = !isNil "ALiVE_main_PAUSEMODULES_PAUSED";
        {
            [_x,"startPaused",false] call ALiVE_fnc_HashSet;
            if (!_autoPaused) then { [_x] spawn { params ["_h"]; [_h,"pause",false] call ALiVE_fnc_OPCOM } };
            [_x, "opRadio", "All units, commence operations."] call ALiVE_fnc_OPCOM;
        } forEach _held;
        if !(isNil "ALiVE_OPCOM_heldATO") then {
            ALiVE_OPCOM_heldATO = nil;
            if (!_autoPaused) then { [] spawn { ["ALIVE_MIL_ATO"] call ALiVE_fnc_unPauseModule } };
        };
        ALiVE_OPCOM_held = false;
        publicVariable "ALiVE_OPCOM_held";
        ["OPCOM Go given by %1: %2 commanders start%3", _by, _result, ["", " when a player joins, as Auto Pause has the modules stopped"] select _autoPaused] call ALiVE_fnc_dump;
    };

    // Report Mission Critical Events: one radio line for the side, if the setting is on. [text, key]: the same key is said at most
    // once in 10 minutes, and the commander says at most one of these a minute, so a busy fight doesn't fill the
    // radio; a line held back is dropped (in the RPT with debug on). Military Logistics calls it for a delivery
    case "keyMoment": {
        _args params [["_text", "", [""]], ["_key", "", [""]]];
        _result = false;
        if (_text == "" || {!([_logic, "keyMoments", false] call ALiVE_fnc_HashGet)}) exitWith {};
        private _kmModule = [_logic, "module"] call ALiVE_fnc_HashGet;
        private _said = _kmModule getVariable "ALiVE_km_said";
        if (isNil "_said") then { _said = createHashMap; _kmModule setVariable ["ALiVE_km_said", _said] };
        if (time - (_said getOrDefault ["", -1e9]) < 60 || {time - (_said getOrDefault [_key, -1e9]) < 600}) exitWith {
            if ([_logic, "debug", false] call ALiVE_fnc_HashGet) then { ["OPCOM %1 - key moment held back (too soon): %2", [_logic, "logName", [_logic, "side", ""] call ALiVE_fnc_HashGet] call ALiVE_fnc_HashGet, _text] call ALiVE_fnc_dump };
        };
        _said set ["", time];
        if (_key != "") then { _said set [_key, time] };
        [_logic, "opRadio", [_text, true]] call MAINCLASS;
        ["OPCOM %1 - key moment: %2", [_logic, "logName", [_logic, "side", ""] call ALiVE_fnc_HashGet] call ALiVE_fnc_HashGet, _text] call ALiVE_fnc_dump;
        _result = true;
    };

    // Force Report: one HQ radio line to the commander's own side with its groups in the field by type, as the last
    // troop scan counted them (currentForceStrength: infantry, motorised, mechanised, armour, air, naval, artillery,
    // anti-air), only the types it has, and the Military Logistics reinforcement pool left for its factions. Air is
    // the Air Commander's and isn't in the scan. Returns the line said
    case "forceReport": {
        _result = "";
        private _c = [_logic, "currentForceStrength", []] call ALiVE_fnc_HashGet;
        if !(_c isEqualType []) then { _c = [] };
        private _parts = [];
        private _total = 0;
        {
            private _n = _c param [_forEachIndex, 0];
            if (_n isEqualType 0 && {_n > 0}) then { _parts pushBack format ["%1 %2", _n, _x]; _total = _total + _n };
        } forEach ["infantry", "motorised", "mechanised", "armour", "air", "naval", "artillery", "anti-air"];
        private _poolOut = -1;
        private _text = if (_parts isEqualTo []) then { "Force report: no groups in the field." } else {
            format ["Force report: %1 %2 in the field (%3).", _total, ["groups", "group"] select (_total == 1), _parts joinString ", "]
        };
        if (!isNil "ALIVE_globalForcePool") then {
            private _pool = 0;
            private _any = false;
            {
                private _p = [ALIVE_globalForcePool, _x] call ALIVE_fnc_hashGet;
                if (!isNil "_p" && {_p isEqualType 0}) then { _pool = _pool + _p; _any = true };
            } forEach ([_logic, "factions", []] call ALiVE_fnc_HashGet);
            if (_any) then { _poolOut = round (_pool max 0); _text = _text + format [" Reinforcement pool: %1.", _poolOut] };
        };
        [_logic, "opRadio", [_text, true]] call MAINCLASS;
        // the War Room's live feed (Statistics): the same report as numbers; pool -1 when the side has none
        if (!isNil "ALIVE_sys_statistics_fnc_feedEvent") then {
            private _n = { private _v = _c param [_this, 0]; [0, _v] select (_v isEqualType 0) };
            private _start = [_logic, "startForceStrength", []] call ALiVE_fnc_HashGet;
            if !(_start isEqualType []) then { _start = [] };
            private _startTotal = 0;
            { if (_x isEqualType 0) then { _startTotal = _startTotal + _x } } forEach (_start select [0, 8]);
            [["Event","ForceReport"], ["side",[_logic, "side", ""] call ALiVE_fnc_HashGet],
                ["infantry",0 call _n], ["motorised",1 call _n], ["mechanised",2 call _n], ["armour",3 call _n],
                ["air",4 call _n], ["naval",5 call _n], ["artillery",6 call _n], ["antiair",7 call _n],
                ["total",_total], ["startTotal",_startTotal], ["pool",_poolOut]
            ] call ALIVE_sys_statistics_fnc_feedEvent;
        };
        ["OPCOM %1 - %2", [_logic, "logName", [_logic, "side", ""] call ALiVE_fnc_HashGet] call ALiVE_fnc_HashGet, _text] call ALiVE_fnc_dump;
        _result = _text;
    };

    // a line to the side from HQ. [text, true]: a Key Moment or Force Report, which each player sees the way they chose in
    // Addon Options > ALiVE > Game > AI Commander announcements (ALiVE_prefCommanderMessages)
    case "opRadio": {
        private _text = _args;
        private _announce = false;
        if (_args isEqualType []) then { _text = _args param [0, ""]; _announce = _args param [1, false] };
        if (!(_text isEqualType "") || {_text == ""}) exitWith {};
        private _side = [_logic, "side", "WEST"] call ALiVE_fnc_HashGet;
        ([_logic, "module"] call ALiVE_fnc_HashGet) setVariable ["ALiVE_op_lastRadio", _text];
        if (isNil "ALIVE_fnc_radioBroadcastToSide") exitWith {};
        private _msg = [objNull, _text, "side", [_side] call ALiVE_fnc_sideTextToObject, false, false, false, true, "HQ"];
        if (_announce isEqualTo true) then { _msg append [false, false, false, "side", "ALiVE_prefCommanderMessages"] };
        [_side, _msg] call ALIVE_fnc_radioBroadcastToSide;
        // the War Room's live feed (Statistics): the commander's key moments (a force report goes as ForceReport)
        if (_announce isEqualTo true && {!isNil "ALIVE_sys_statistics_fnc_feedEvent"} && {(_text find "Force report:") != 0}) then {
            [["Event","CommanderRadio"], ["side",_side], ["text",_text], ["key",true]] call ALIVE_sys_statistics_fnc_feedEvent;
        };
    };

    ///////////////////////////////////////////////////
    // Occupation pause (The Horny Latino on Discord, 19 Oct): after a capture the commander holds new attacks for the
    // module's Pause After Capture and gives players clean-up or hearts-and-minds tasks round the place it took. It moves
    // on when those tasks are all closed or the timer runs out, whichever comes first; with no tasks the timer governs.
    // Defence, reserve and reinforcement go on as usual.
    ///////////////////////////////////////////////////
    case "occPauseStart": {
        // [objective, seconds left] when a saved pause is resumed after a load; the objective alone otherwise
        private _objective = _args;
        private _left = -1;
        if (_args isEqualType [] && {count _args == 2} && {(_args select 1) isEqualType 0}) then { _objective = _args select 0; _left = _args select 1 };
        private _mins = [_logic,"occPauseMins",0] call ALiVE_fnc_HashGet;
        if (!(_mins isEqualType 0) || {_mins <= 0} || {([_logic,"controltype",""] call ALiVE_fnc_HashGet) != "occupation"}) exitWith {};
        private _module = [_logic,"module"] call ALiVE_fnc_HashGet;
        private _sideText = [_logic,"side","WEST"] call ALiVE_fnc_HashGet;
        // a second capture while paused extends the hold rather than starting it again
        _module setVariable ["ALiVE_Occ_holdUntil", (time + ([_mins * 60, _left] select (_left > 0))) max (_module getVariable ["ALiVE_Occ_holdUntil", -1])];
        _module setVariable ["ALiVE_Occ_raisedAt", time];
        _module setVariable ["ALiVE_Occ_objectiveID", [_objective,"objectiveID",""] call ALiVE_fnc_HashGet];
        private _center = [_objective,"center",[0,0,0]] call ALiVE_fnc_HashGet;
        private _objID = [_objective,"objectiveID","obj"] call ALiVE_fnc_HashGet;
        private _civ = ([_objective,"objectiveType","MIL"] call ALiVE_fnc_HashGet) in ["CIV","CCU"];
        private _types = [["RemoveIED","DestroyVehicles"],["AidDelivery","MeetLocalLeader"]] select _civ;
        if (_civ) then {
            // only the civic families the mission left switched on
            // (unset when C2ISTAR hasn't said: no filter; set and empty means the mission switched them all off)
            if (!isNil "ALIVE_civicEnabledTaskFamilies") then {
                private _families = ALIVE_civicEnabledTaskFamilies apply { toUpper _x };
                _types = _types select { (toUpper _x) in _families };
            };
        };
        // Tasks Only Against Known Enemy (A. Ares on Discord, 21 Oct): the vehicles to destroy are the spotted ones round
        // the objective, up to 3, and with none that task isn't given (left to itself it picks the nearest enemy vehicle,
        // seen or not). Removing IEDs is left out: its IED is the nearest one the IED module placed, which nobody has seen.
        // Before the Fewest and Most pick, so it chooses among what can be given
        private _knownVehs = [];
        if ([_logic, "opTasksKnownOnly", false] call ALiVE_fnc_HashGet) then {
            private _known = [_logic, "knownEnemy"] call ALiVE_fnc_OPCOM;
            private _radius = ([_objective, "size", 150] call ALiVE_fnc_HashGet) max 300;
            {
                {
                    private _id = [_x, "profileID", ""] call ALiVE_fnc_HashGet;
                    private _cls = [_x, "vehicleClass", ""] call ALiVE_fnc_HashGet;
                    if (count _knownVehs < 3 && {_id != ""} && {!(_cls isKindOf "Air")} && {!(_cls isKindOf "Ship")}
                        && {[_logic, "knownVehicle", [_x, _known]] call ALiVE_fnc_OPCOM}) then { _knownVehs pushBack _id };
                } forEach ([_center, _radius, [_x, "vehicle"]] call ALIVE_fnc_getNearProfiles);
            } forEach ([_logic, "sidesenemy", []] call ALiVE_fnc_HashGet);
            _types = _types - ["RemoveIED"];
            if (_knownVehs isEqualTo []) then { _types = _types - ["DestroyVehicles"] };
        };
        // Fewest and Most Tasks per Operation pick how many of them (0 and 0: all of them)
        private _lo = [_logic, "opTasksMin", 0] call ALiVE_fnc_HashGet;
        private _hi = [_logic, "opTasksMax", 0] call ALiVE_fnc_HashGet;
        if ((_lo > 0 || {_hi > 0}) && {_types isNotEqualTo []}) then {
            if (_hi < _lo) then { _hi = _lo };
            _types = (_types call BIS_fnc_arrayShuffle) select [0, ((_lo + floor random (_hi - _lo + 1)) max 1) min (count _types)];
        };
        // a test's stand-in players ([ids, names], as for the preparation tasks); in play, the side's own
        private _tp = [_logic, "prepTestPlayers", []] call ALiVE_fnc_HashGet;
        private _players = if (_tp isEqualTo []) then { [_sideText] call ALiVE_fnc_getPlayersDataSource } else { [_tp select 1, _tp select 0] };
        // this capture's own tasks only: one left open from a pause the timer ended doesn't hold this one
        _module setVariable ["ALiVE_Occ_pauseTasks", []];
        if (!(missionNamespace getVariable ["ALiVE_c2istar_autoPlayerTasks", true]) || {isNil "ALIVE_eventLog"}
            || {isNil "ALIVE_taskHandler"} || {(_players select 1) isEqualTo []} || {_types isEqualTo []}) then {
            ["OPCOM %1: holding new attacks for %2 min after taking %3 (no tasks to give, so the timer decides)", _sideText, _mins, _objID] call ALiVE_fnc_dump;
        } else {
            // the clean-up tasks look for the first hostile commander's lead faction
            private _mySide = [_sideText] call ALiVE_fnc_sideTextToObject;
            private _enemyFaction = "";
            {
                private _theirSide = [[_x,"side","CIV"] call ALiVE_fnc_HashGet] call ALiVE_fnc_sideTextToObject;
                if (_enemyFaction == "" && {(_mySide getFriend _theirSide) < 0.6}) then {
                    _enemyFaction = ([_x,"factions",[]] call ALiVE_fnc_HashGet) param [0, ""];
                };
            } forEach (missionNamespace getVariable ["OPCOM_instances", []]);
            private _ids = [];
            private _faction = ([_logic,"factions",[]] call ALiVE_fnc_HashGet) param [0, ""];
            {
                private _id = format ["occpause_%1_%2_%3", [_logic,"opcomID",""] call ALiVE_fnc_HashGet, round time, _forEachIndex];
                private _taskData = [_id, "OPCOM", _sideText, _faction, _x, "Map", +_center,
                    [_players select 1, _players select 0], _enemyFaction, "Y", "Side"];
                if (_x == "DestroyVehicles" && {_knownVehs isNotEqualTo []}) then { _taskData pushBack _knownVehs };
                [ALIVE_eventLog, "addEvent", ["TASK_GENERATE", _taskData, "OPCOM"] call ALIVE_fnc_event] call ALIVE_fnc_eventLog;
                _ids pushBack _id;
            } forEach _types;
            _module setVariable ["ALiVE_Occ_pauseTasks", _ids];
            ["OPCOM %1: holding new attacks for up to %2 min after taking %3; tasks %4 at %5", _sideText, _mins, _objID, _types, mapGridPosition _center] call ALiVE_fnc_dump;
            // and tell the side what comes next
            private _place = [_center] call ALIVE_fnc_taskGetNearestLocationName;
            if (isNil "_place" || {!(_place isEqualType "")} || {_place == ""}) then { _place = "grid " + mapGridPosition _center };
            _module setVariable ["ALiVE_Occ_place", _place];
            [_logic, "opRadio", [format ["%1 is secured. All units, clear the area before the operation moves on.", _place],
                format ["%1 is secured. All units prepare for aid relief to the affected area.", _place]] select _civ] call ALiVE_fnc_OPCOM;
        };
        // one watcher wakes the commander as soon as the hold ends, rather than at its next 5 minute cycle
        if !(_module getVariable ["ALiVE_Occ_watcher", false]) then {
            _module setVariable ["ALiVE_Occ_watcher", true];
            [_logic, _module] spawn {
                params ["_h", "_module"];
                waitUntil { sleep 10; [_h,"occPauseOpen"] call ALiVE_fnc_OPCOM };
                _module setVariable ["ALiVE_Occ_watcher", false];
                private _fsm = [_h,"OPCOM_FSM",-1] call ALiVE_fnc_HashGet;
                if (_fsm isEqualType 0 && {_fsm > -1}) then {
                    private _q = _fsm getFSMVariable ["_OPCOM_QUEUE", []];
                    _q pushBack ["analyze", nil];
                    _fsm setFSMVariable ["_OPCOM_QUEUE", _q];
                };
                ["OPCOM %1: the pause after a capture is over (%2), moving on", [_h,"side",""] call ALiVE_fnc_HashGet,
                    _module getVariable ["ALiVE_Occ_endWhy", "the time is up"]] call ALiVE_fnc_dump;
                // the side hears it only when it was told the pause began (tasks were given)
                private _place = _module getVariable ["ALiVE_Occ_place", ""];
                if (_place != "") then {
                    _module setVariable ["ALiVE_Occ_place", ""];
                    [_h, "opRadio", format ["Operations at %1 are complete. The operation moves on.", _place]] call ALiVE_fnc_OPCOM;
                };
            };
        };
    };

    // the operation in hand, for a persistent save: [seconds left on a pause after a capture, its objective, the
    // objectives whose preparations are done, Assault's [target, wave number, seconds to the next wave], what it has
    // seen of the enemy as [id, position, seconds ago] (Targets Only What It Knows, #1141; under 30 minutes old)]
    case "opState": {
        private _module = [_logic,"module"] call ALiVE_fnc_HashGet;
        private _left = (((_module getVariable ["ALiVE_Occ_holdUntil", -1]) - time) max 0);
        private _aID = _module getVariable ["ALiVE_Assault_targetID", ""];
        _result = [round _left, [_module getVariable ["ALiVE_Occ_objectiveID", ""], ""] select (_left <= 0), +(_module getVariable ["ALiVE_prep_cleared", []]),
            [[], [_aID, _module getVariable ["ALiVE_Assault_waveNo", 0], round (((_module getVariable ["ALiVE_Assault_nextWaveAt", -1]) - time) max 0)]] select (_aID != ""),
            if ([_logic, "knownTargets", false] call ALiVE_fnc_HashGet) then {
                private _seen = [_logic, "knownSeen"] call ALiVE_fnc_HashGet;
                if (isNil "_seen") then { [] } else { (_seen toArray false) select { time - ((_x select 1) select 1) <= 1800 } apply { [_x select 0, (_x select 1) select 0, round (time - ((_x select 1) select 1))] } }
            } else { [] }];
    };

    // after a load: the preparations already done stay done, and a pause that was running holds attacks again at once
    // and, once a player of the side is in (or the time runs out first), gives its tasks again for the time it had left
    case "opResume": {
        private _st = _args;
        if !(_st isEqualType []) exitWith {};
        _st params [["_left", 0], ["_objID", ""], ["_cleared", []], ["_assault", []], ["_knownSeen", []]];
        private _module = [_logic,"module"] call ALiVE_fnc_HashGet;
        // Targets Only What It Knows: what it had seen is known again for the rest of its 30 minutes
        if (_knownSeen isEqualType [] && {_knownSeen isNotEqualTo []}) then {
            private _seen = [_logic, "knownSeen"] call ALiVE_fnc_HashGet;
            if (isNil "_seen") then { _seen = createHashMap; [_logic, "knownSeen", _seen] call ALiVE_fnc_HashSet };
            {
                _x params [["_kID", "", [""]], ["_kPos", [], [[]]], ["_kAge", 0, [0]]];
                if (_kID != "" && {count _kPos > 1} && {_kAge <= 1800}) then { _seen set [_kID, [_kPos, time - _kAge]] };
            } forEach _knownSeen;
            ["OPCOM %1: %2 enemy sightings known again after the load", [_logic, "logName", [_logic,"side",""] call ALiVE_fnc_HashGet] call ALiVE_fnc_HashGet, count _seen] call ALiVE_fnc_dump;
        };
        if (_cleared isEqualType [] && {_cleared isNotEqualTo []}) then { _module setVariable ["ALiVE_prep_cleared", +_cleared] };
        // Assault: the target and its waves carry on, the next one after the time it had left
        if (_assault isEqualType [] && {count _assault == 3}) then {
            _assault params [["_aID", "", [""]], ["_aNo", 0, [0]], ["_aLeft", 0, [0]]];
            if (_aID == "") exitWith {};
            _module setVariable ["ALiVE_Assault_targetID", _aID, true];
            _module setVariable ["ALiVE_Assault_waveNo", _aNo, true];
            _module setVariable ["ALiVE_Assault_nextWaveAt", time + _aLeft, true];
            ["OPCOM %1: Assault carries on after the load, wave %2 on %3, the next in %4 s", [_logic, "logName", [_logic,"side",""] call ALiVE_fnc_HashGet] call ALiVE_fnc_HashGet, _aNo, _aID, _aLeft] call ALiVE_fnc_dump;
        };
        if (!(_left isEqualType 0) || {_left <= 0} || {_objID == ""}) exitWith {};
        private _deadline = time + _left;
        _module setVariable ["ALiVE_Occ_holdUntil", _deadline];
        _module setVariable ["ALiVE_Occ_objectiveID", _objID];
        ["OPCOM %1: a pause after taking %2 carries on after the load, %3 s left", [_logic, "logName", [_logic,"side",""] call ALiVE_fnc_HashGet] call ALiVE_fnc_HashGet, _objID, round _left] call ALiVE_fnc_dump;
        [_logic, _deadline, _objID] spawn {
            params ["_h", "_deadline", "_objID"];
            private _side = [_h,"side","WEST"] call ALiVE_fnc_HashGet;
            waitUntil {
                sleep 5;
                time > _deadline || {!isNil "ALIVE_taskHandler" && {(([_h, "prepTestPlayers", []] call ALiVE_fnc_HashGet) isNotEqualTo []
                    || {((([_side] call ALiVE_fnc_getPlayersDataSource) select 1) isNotEqualTo [])})}}
            };
            if (time >= _deadline) exitWith {};
            private _i = ([_h,"objectives",[]] call ALiVE_fnc_HashGet) findIf { ([_x,"objectiveID",""] call ALiVE_fnc_HashGet) == _objID };
            if (_i < 0) exitWith {};
            [_h, "occPauseStart", [([_h,"objectives",[]] call ALiVE_fnc_HashGet) select _i, _deadline - time]] call ALiVE_fnc_OPCOM;
        };
    };

    // Focused Assault. With Assault Targets set, the target is the first place on that list it doesn't hold (the
    // objective nearest the marker or object named, within 500 m), and once it holds them all it carries on as
    // Invasion. Otherwise it's the objective it doesn't hold with the highest Objective priority, the nearest first
    // among equals (the list is in distance order). With Assault Order Pocket, the objectives it doesn't hold within
    // Pocket Radius of that target come first, nearest first, and then the target. Whichever it picks stays the target
    // until it falls (["assaultTarget", objectives] -> objective or []). A wave on it waits Wave Interval minutes after the last one confirmed there; the
    // first wave on a new target goes at once (["assaultWaveOpen", objective] -> bool). TACOM confirming a wave starts
    // the wait (["assaultWaveSent", objective]). The timer lives on the module: ALiVE_Assault_targetID,
    // ALiVE_Assault_waveNo, ALiVE_Assault_nextWaveAt (mission time)
    case "assaultTarget": {
        private _objectives = _args;
        _result = [];
        private _open = _objectives select { ([_x, "opcom_state", ""] call ALiVE_fnc_HashGet) in ["unassigned", "attack", "attacking"] };
        if (_open isEqualTo []) exitWith {};
        private _module = [_logic, "module", objNull] call ALiVE_fnc_HashGet;
        private _current = if (isNull _module) then { "" } else { _module getVariable ["ALiVE_Assault_targetID", ""] };
        private _i = _open findIf { ([_x, "objectiveID", ""] call ALiVE_fnc_HashGet) == _current };
        if (_i >= 0) exitWith { _result = _open select _i };

        // the Assault Targets list, in its order
        private _listed = [];
        private _warned = [_logic, "assaultTargetsWarned", []] call ALiVE_fnc_HashGet;
        {
            private _name = _x;
            private _pos = [];
            if (getMarkerType _name != "") then {
                _pos = getMarkerPos _name;
            } else {
                private _o = missionNamespace getVariable [_name, objNull];
                if (_o isEqualType objNull && {!isNull _o}) then { _pos = getPosATL _o };
            };
            private _best = [];
            private _bestDist = 500;
            if (_pos isNotEqualTo []) then {
                {
                    private _d = ([_x, "center", [0,0,0]] call ALiVE_fnc_HashGet) distance2D _pos;
                    if (_d < _bestDist) then { _best = _x; _bestDist = _d };
                } forEach _objectives;
            };
            if (_best isEqualTo []) then {
                if !(_name in _warned) then {
                    _warned pushBack _name;
                    ["OPCOM %1: Assault target %2 is no marker or named object with an objective within 500 m, so it's left out",
                        [_logic, "logName", [_logic, "side", ""] call ALiVE_fnc_HashGet] call ALiVE_fnc_HashGet, _name] call ALiVE_fnc_dump;
                };
            } else {
                if ((_listed findIf { _x isEqualRef _best }) < 0) then { _listed pushBack _best };
            };
        } forEach ([_logic, "assaultTargets", []] call ALiVE_fnc_HashGet);
        [_logic, "assaultTargetsWarned", _warned] call ALiVE_fnc_HashSet;
        if (_listed isNotEqualTo []) then {
            private _todo = _listed select { private _l = _x; (_open findIf { _x isEqualRef _l }) >= 0 };
            if (_todo isNotEqualTo []) exitWith { _result = _todo select 0 };
            // every place on the list is held: carry on as Invasion (a fresh script, as the switch waits for this
            // decision loop to stop)
            if !([_logic, "assaultListDone", false] call ALiVE_fnc_HashGet) then {
                [_logic, "assaultListDone", true] call ALiVE_fnc_HashSet;
                ["OPCOM %1: every Assault target is held, so it carries on as Invasion", [_logic, "logName", [_logic, "side", ""] call ALiVE_fnc_HashGet] call ALiVE_fnc_HashGet] call ALiVE_fnc_dump;
                [_logic] spawn { params ["_logic"]; private _ALiVE_stanceCaller = true; [_logic, "changeControlType", ["invasion"]] call ALiVE_fnc_OPCOM };
            };
        };
        if (_result isEqualTo []) then {
            _result = _open select 0;
            private _best = parseNumber format ["%1", [_result, "priority", 0] call ALiVE_fnc_HashGet];
            {
                private _p = parseNumber format ["%1", [_x, "priority", 0] call ALiVE_fnc_HashGet];
                if (_p > _best) then { _result = _x; _best = _p };
            } forEach _open;
        };
        // Pocket: the places round it first
        private _radius = [_logic, "assaultPocketRadius", 1500] call ALiVE_fnc_HashGet;
        if (([_logic, "assaultOrder", "inorder"] call ALiVE_fnc_HashGet) == "pocket" && {_radius > 0}) then {
            private _c = [_result, "center", [0,0,0]] call ALiVE_fnc_HashGet;
            private _pocket = _result;
            private _ring = _open select { !(_x isEqualRef _pocket) && {(([_x, "center", [0,0,0]] call ALiVE_fnc_HashGet) distance2D _c) < _radius} };
            if (_ring isNotEqualTo []) then { _result = _ring select 0 };
        };
    };
    case "assaultWaveOpen": {
        private _module = [_logic, "module", objNull] call ALiVE_fnc_HashGet;
        private _id = [_args, "objectiveID", ""] call ALiVE_fnc_HashGet;
        _result = isNull _module || {
            time >= (_module getVariable ["ALiVE_Assault_retryAt", -1])
            && {(_module getVariable ["ALiVE_Assault_targetID", ""]) != _id || {time >= (_module getVariable ["ALiVE_Assault_nextWaveAt", -1])}}
        };
    };
    // the next wave at the current target goes now, not after the rest of Wave Interval (["assaultWaveNow"] -> true
    // when there is a target to send it at)
    case "assaultWaveNow": {
        _result = false;
        private _module = [_logic, "module", objNull] call ALiVE_fnc_HashGet;
        if (isNull _module || {([_logic, "controltype", ""] call ALiVE_fnc_HashGet) != "assault"}) exitWith {};
        if ((_module getVariable ["ALiVE_Assault_targetID", ""]) == "") exitWith {};
        _module setVariable ["ALiVE_Assault_nextWaveAt", time, true];
        _module setVariable ["ALiVE_Assault_retryAt", -1];
        private _fsm = [_logic, "OPCOM_FSM", -1] call ALiVE_fnc_HashGet;
        if (_fsm isNotEqualTo -1 && {!completedFSM _fsm}) then {
            private _q = _fsm getFSMVariable ["_OPCOM_QUEUE", []];
            _q pushBack ["analyze", nil];
            _fsm setFSMVariable ["_OPCOM_QUEUE", _q];
        };
        _result = true;
    };
    // a wave TACOM turned down (no free groups, say) tries again in a minute rather than on the very next pass
    case "assaultWaveRetry": {
        private _module = [_logic, "module", objNull] call ALiVE_fnc_HashGet;
        if (isNull _module) exitWith {};
        _module setVariable ["ALiVE_Assault_retryAt", time + 60];
    };
    case "assaultWaveSent": {
        private _module = [_logic, "module", objNull] call ALiVE_fnc_HashGet;
        if (isNull _module) exitWith {};
        private _id = [_args, "objectiveID", ""] call ALiVE_fnc_HashGet;
        private _mins = [_logic, "assaultWaveMins", 15] call ALiVE_fnc_HashGet;
        private _n = 1;
        if ((_module getVariable ["ALiVE_Assault_targetID", ""]) == _id) then { _n = (_module getVariable ["ALiVE_Assault_waveNo", 0]) + 1 };
        _module setVariable ["ALiVE_Assault_targetID", _id, true];
        _module setVariable ["ALiVE_Assault_waveNo", _n, true];
        _module setVariable ["ALiVE_Assault_nextWaveAt", time + _mins * 60, true];
        ["OPCOM %1: assault wave %2 on %3 (%4 groups there now), the next in %5 min", [_logic, "side", ""] call ALiVE_fnc_HashGet, _n, _id,
            count ([_args, "section", []] call ALiVE_fnc_HashGet), _mins] call ALiVE_fnc_dump;

        // During a steady fight the decision loop only looks at its orders when something reports in, or every 5 minutes,
        // so once the next wave is due this asks it to look every 20 seconds until a wave goes, the commander leaves
        // Assault or nothing is left to take
        private _old = [_logic, "assaultWatch", scriptNull] call ALiVE_fnc_HashGet;
        if (!isNull _old) then { terminate _old };
        [_logic, "assaultWatch", [_logic, _module] spawn {
            params ["_logic", "_module"];
            private _fsm = [_logic, "OPCOM_FSM", -1] call ALiVE_fnc_HashGet;
            waitUntil { sleep 5; time >= (_module getVariable ["ALiVE_Assault_nextWaveAt", 0]) };
            while {
                ([_logic, "controltype", ""] call ALiVE_fnc_HashGet) == "assault"
                && {([_logic, "OPCOM_FSM", -1] call ALiVE_fnc_HashGet) isEqualTo _fsm}
                && {!completedFSM _fsm}
                && {([_logic, "assaultTarget", [_logic, "objectives", []] call ALiVE_fnc_HashGet] call ALiVE_fnc_OPCOM) isNotEqualTo []}
            } do {
                if (time >= (_module getVariable ["ALiVE_Assault_retryAt", -1])) then {
                    private _queue = _fsm getFSMVariable ["_OPCOM_QUEUE", []];
                    if ((_queue findIf { (_x param [0, ""]) isEqualTo "analyze" }) < 0) then {
                        _queue pushBack ["analyze", nil];
                        _fsm setFSMVariable ["_OPCOM_QUEUE", _queue];
                    };
                };
                sleep 20;
            };
        }] call ALiVE_fnc_HashSet;
    };

    // true while no pause is running: the time is up, or every task it gave players is closed
    case "occPauseOpen": {
        private _module = [_logic,"module"] call ALiVE_fnc_HashGet;
        _result = true;
        if (time < (_module getVariable ["ALiVE_Occ_holdUntil", -1])) then {
            private _ids = _module getVariable ["ALiVE_Occ_pauseTasks", []];
            if (_ids isNotEqualTo [] && {!([_logic,"occPauseTasksOpen"] call ALiVE_fnc_OPCOM)}) then {
                _module setVariable ["ALiVE_Occ_holdUntil", -1];
                _module setVariable ["ALiVE_Occ_pauseTasks", []];
                _module setVariable ["ALiVE_Occ_endWhy", "its tasks are done"];
            } else {
                _result = false;
                _module setVariable ["ALiVE_Occ_endWhy", "the time is up"];
            };
        };
    };

    // true while one of the pause's tasks is still open. A finished task's record is taken off the handler, so with
    // none left the pause is over only if one of them finished (kept by id in ALiVE_c2istar_finishedTasks). When
    // none could be made at all (nothing to build there), the timer decides, as with no tasks to give: such a pause
    // used to end 2 minutes in, a 30 minute hold included (#1120 RPT, Jman 20 Nov)
    case "occPauseTasksOpen": {
        private _module = [_logic,"module"] call ALiVE_fnc_HashGet;
        private _ids = _module getVariable ["ALiVE_Occ_pauseTasks", []];
        _result = false;
        if (_ids isEqualTo [] || {isNil "ALIVE_taskHandler"}) exitWith {};
        private _records = (([ALIVE_taskHandler,"tasks",["",[],[],nil]] call ALiVE_fnc_HashGet) select 2) select {
            private _rid = _x select 0;
            (_ids findIf { (_rid find _x) == 0 }) >= 0
        };
        if (_records isEqualTo []) exitWith {
            private _finished = missionNamespace getVariable ["ALiVE_c2istar_finishedTasks", createHashMap];
            _result = (_ids findIf { _x in _finished }) < 0;
        };
        _result = (_records findIf { !((_x select 8) in ["Succeeded","Failed","Canceled"]) }) >= 0;
    };

    ///////////////////////////////////////////////////
    // Finds the highest priority objective with the passed state
    // and determines its next orders
    ///////////////////////////////////////////////////

    case "selectordersbystate": {
        private _state = _args;

        private _module = [_logic,"module"] call ALiVE_fnc_HashGet;
        private _objectives = [_logic, "objectives", []] call AliVE_fnc_HashGet;
        private _OPCOM_FSM = [_logic,"OPCOM_FSM",-1] call ALiVE_fnc_HashGet;
        private _OPCOM_SKIP_OBJECTIVES = _OPCOM_FSM getFSMvariable ["_OPCOM_SKIP_OBJECTIVES", []];

        // Synced triggers all fired, and no pause after the high value target was killed (#625)
        private _allSyncedTriggersActivated = {((typeof _x) == "EmptyDetector") && {!(triggerActivated _x)}} count (synchronizedObjects _module) == 0
            && {time >= (_module getVariable ["ALiVE_HVT_holdUntil", -1])}
            && {[_logic,"occPauseOpen"] call ALiVE_fnc_OPCOM};

        // Follow The Players Up: an attack only where players ordered one or to retake a place it had garrisoned
        private _followUp = [_logic, "followPlayers", false] call ALiVE_fnc_HashGet && {([_logic, "controltype", ""] call ALiVE_fnc_HashGet) == "occupation"};

        private _targetObjectiveIndex = _objectives findIf {
            private _objectiveID = [_x, "objectiveID"] call AliVE_fnc_HashGet;
            private _objectiveState = [_x, "opcom_state"] call AliVE_fnc_HashGet;

            !(_objectiveID in _OPCOM_SKIP_OBJECTIVES) &&
            _objectiveState == _state &&
            { !(_objectiveState in ["attack","unassigned"]) || { _allSyncedTriggersActivated && {[_logic, "prepReady", _x] call ALiVE_fnc_OPCOM} } } &&
            { !_followUp || {!(_objectiveState in ["attack","unassigned"])} || {([_x, "playerIntent", ""] call ALiVE_fnc_HashGet) != ""} || {[_x, "followHeld", false] call ALiVE_fnc_HashGet} }
        };

        if (_targetObjectiveIndex != -1) then {
            private _targetObjective = _objectives select _targetObjectiveIndex;

            private _nextOrders = switch (_state) do {
                case "attack": { "attack" };
                case "unassigned": { "attack" };
                case "defend": { "defend" };
                case "reserve": { "reserve" };
            };

            [_targetObjective,"opcom_orders", _nextOrders] call AliVE_fnc_HashSet;
            _result = ["execute", _targetObjective];
        };
    };

    case "sectionsamount_attack": {
        if !(_args isequaltype 0) then {
            _result = [_logic, "sectionsamount_attack"] call ALiVE_fnc_HashGet;
        } else {
            [_logic,"sectionsamount_attack", _args] call ALiVE_fnc_HashSet;

            private _tacom = [_logic,"TACOM_FSM"] call ALiVE_fnc_HashGet;
            _tacom setFSMVariable ["_sectionsamount_attack", _args];
        };
    };

    case "sectionsamount_reserve": {
        if !(_args isequaltype 0) then {
            _result = [_logic,"sectionsamount_reserve"] call ALiVE_fnc_HashGet;
        } else {
            [_logic,"sectionsamount_reserve", _args] call ALiVE_fnc_HashSet;

            private _tacom = [_logic,"TACOM_FSM"] call ALiVE_fnc_HashGet;
            _tacom setFSMVariable ["_sectionsamount_reserve", _args];
        };
    };

    case "sectionsamount_defend": {
        if !(_args isequaltype 0) then {
            _result = [_logic,"sectionsamount_defend"] call ALiVE_fnc_HashGet;
        } else {
            [_logic,"sectionsamount_defend", _args] call ALiVE_fnc_HashSet;

            private _tacom = [_logic, "TACOM_FSM"] call ALiVE_fnc_HashGet;
            _tacom setFSMVariable ["_sectionsamount_defend", _args];
        };
    };


    case "destroy": {
        if (_logic isequaltype objnull) then {
            _logic = _logic getVariable "handler";
        };

        private _OPCOM_FSM = [_logic,"OPCOM_FSM", -1] call ALiVE_fnc_HashGet;
        private _TACOM_FSM = [_logic,"TACOM_FSM", -1] call ALiVE_fnc_HashGet;
        private _module = [_logic,"module", objNull] call ALiVE_fnc_HashGet;

        _TACOM_FSM setFSMvariable ["_exitFSM", true];
        _OPCOM_FSM setFSMvariable ["_exitFSM", true];

        OPCOM_instances = OPCOM_instances - [_logic];
        ALiVE_frontDirty = true;
        private _removedCommanderID = [_logic, "opcomID", ""] call ALiVE_fnc_HashGet;
        isNil {
            private _liveRows = missionNamespace getVariable ["ALiVE_frontLiveRows", []];
            private _remainingRows = _liveRows select { (_x select 0) != _removedCommanderID };
            if (count _remainingRows < count _liveRows) then {
                missionNamespace setVariable ["ALiVE_frontLiveRows", _remainingRows];
            };
            [[], "frontMap", ["remove", 0, _removedCommanderID]] call ALiVE_fnc_OPCOM;
        };
        // what each commander fights, published for players' tablets: on a dedicated server OPCOM_instances is the
        // server's alone, so C2ISTAR's enemy faction filter found nothing there and listed every faction (NeisAEL on
        // Discord, 23 Oct)
        ALiVE_OPCOM_factionsPublic = (OPCOM_instances select { _x isEqualType [] }) apply { [[_x, "sidesenemy", []] call ALiVE_fnc_HashGet, [_x, "factions", []] call ALiVE_fnc_HashGet] };
        publicVariable "ALiVE_OPCOM_factionsPublic";

        _module setVariable ["super", nil];
        _module setVariable ["class", nil];

        private _group = group _module;

        deleteVehicle _module;
        deletegroup _group;

        _logic = nil;
    };

    case "debug": {
        if !(_args isequaltype true) then {
            _args = [_logic,"debug"] call ALIVE_fnc_hashGet;
        } else {
            [_logic,"debug", _args] call ALIVE_fnc_hashSet;
        };

        _result = _args;
    };

    case "OPCOM_monitor": {
        ASSERT_TRUE(_args isequaltype true, str _args);

        private _enableMonitor = _args;

        private _hdl = [_logic,"monitor", false] call AliVE_fnc_HashGet;
        private _debug = [_logic,"debug", false] call ALiVE_fnc_HashGet;

        if (!(_enableMonitor) && {!(_hdl isequaltype true)}) then {
            terminate _hdl;
            [_logic,"monitor", nil] call AliVE_fnc_HashSet;

            if (_debug) then {
                ["OPCOM and TACOM monitoring ended..."] call ALIVE_fnc_dumpR;
            };
        } else {
            _hdl = _logic spawn {
                private _debug = [_this,"debug", false] call ALiVE_fnc_HashGet;
                if (_debug) then {
                    ["OPCOM and TACOM monitoring started..."] call ALIVE_fnc_dumpR;
                };

                private _FSM_OPCOM = [_this,"OPCOM_FSM"] call AliVE_fnc_HashGet;
                private _FSM_TACOM = [_this,"TACOM_FSM"] call AliVE_fnc_HashGet;

                private _OPCOM_OBJECTIVES = [_this,"objectives",[]] call AliVE_fnc_HashGet;

                if (isnil QGVAR(MONITOR_FULL)) then {GVAR(MONITOR_FULL) = false};

                while {true} do {
                    private _state = _FSM_OPCOM getfsmvariable "_OPCOM_status";
                    private _OPCOM_busy = _FSM_OPCOM getfsmvariable "_busy";
                    private _side = _FSM_OPCOM getfsmvariable "_side";
                    private _cycleTime = _FSM_OPCOM getfsmvariable "_cycleTime";
                    private _timestamp = floor(time - (_FSM_OPCOM getfsmvariable "_timestamp"));
                    private _OPC_DATA = _FSM_OPCOM getfsmvariable ["_OPCOM_DATA",[]];
                    private _OPC_QUEUE = _FSM_OPCOM getfsmvariable ["_OPCOM_QUEUE",[]];
                    private _state_TACOM = _FSM_TACOM getfsmvariable "_TACOM_status";
                    private _TACOM_busy = _FSM_TACOM getfsmvariable "_busy";

                    //Exit if FSM has ended
                    if (isnil "_cycleTime") exitwith {["Exiting OPCOM Monitor"] call ALiVE_fnc_Dump};

                    private _maxLimit = _cycleTime + ((count allunits) * 2);

                    if (GVAR(MONITOR_FULL)) then {

                        private _currentForceStrength = [_this,"currentForceStrength", []] call ALiVE_fnc_HashGet;

                        private _states = [] call ALiVE_fnc_HashCreate;

                        {
                            private _objective = _x;
                            private _state = [_objective,"opcom_state", "none"] call ALiVE_fnc_Hashget;

                            [_states,_state, ([_states, _state, 0] call ALiVE_fnc_HashGet) + 1] call ALiVE_fnc_HashSet;
                        } foreach _OPCOM_OBJECTIVES;

                        hintsilent (parsetext format[
                            "OPC state: %1 (%2s %3)<br/>TAC state: %4 (%5)<br/>OPC data: %6<br/>OPC processes queued: %7<br/><br/>OPC states: %8<br/>OPC statecount: %9<br/>OPC forces: %10",
                            _state,_timestamp,_OPCOM_busy,_state_TACOM,_TACOM_busy,_OPC_DATA,count _OPC_QUEUE,_states select 1,_states select 2,_currentForceStrength,_maxLimit
                        ]);
                    };

                    if (_timestamp > _maxLimit) then {
                        if (_debug) then {
                            private _message = parsetext (format[
                                "<t align=left>OPCOM side: %1<br/><br/>WARNING! Max. duration exceeded!<br/>state OPCOM: %2<br/>state TACOM: %4<br/>duration: %3</t>",
                                _side,
                                _state,
                                _timestamp,
                                _state_TACOM
                            ]);
                            [_message] call ALIVE_fnc_dump;
                            hintsilent _message;

                            if (_timestamp > 900) then {
                                _FSM_OPCOM setfsmvariable ["_OPCOM_DATA",[]];
                                _FSM_OPCOM setfsmvariable ["_busy",false];
                            };
                        };
                    };

                    sleep 1;
                };
            };

            [_logic,"monitor", _hdl] call AliVE_fnc_HashSet;
        };

        _result = _hdl;
    };

    case "changeControlType": {
        // Only the server's own stance paths may switch a commander: the C2ISTAR
        // menu and the Command tablet check who is asking first, then call this
        // with _ALiVE_stanceCaller set. A client remote-calling it directly
        // would skip those checks, so that is refused.
        if (isRemoteExecuted && {remoteExecutedOwner != 2} && {isNil "_ALiVE_stanceCaller"}) exitWith {
            ["ALiVE_fnc_OPCOM | refused changeControlType from a direct remote call by client %1", remoteExecutedOwner] call ALiVE_fnc_dump;
        };
        // Execute on Server only — OPCOM state (FSM handles, objectives,
        // controltype) lives in a server-local hash, so a client-side call
        // would tear down nothing and misreport "startup not complete".
        if !(isServer) exitwith {[_logic,_operation,_args] remoteExec ["ALiVE_fnc_OPCOM",2]};

        _args params ["_newControlType"];

        _result = false;

        if !(_newControlType in ["invasion","occupation","asymmetric","dugin","assault","frontline"]) exitwith {
            ["ALiVE_fnc_OPCOM | Operation '%1' | Invalid value for _newControlType %2, must be one of %3", _operation, _newControlType, ["invasion","occupation","asymmetric","dugin","assault","frontline"]] call ALiVE_fnc_Dump;
        };

        if !([_logic,"startupComplete", false] call ALiVE_fnc_hashGet) exitwith {
            ["ALiVE_fnc_OPCOM | Operation '%1' | Cannot change control type, OPCOM has not finished startup", _operation] call ALiVE_fnc_Dump;
        };

        private _existingControlType = [_logic,"controltype"] call ALiVE_fnc_hashGet;
        if (_newControlType == _existingControlType) exitwith {};
        // switched to Assault again: its targets list is worked through afresh
        if (_newControlType == "assault") then { [_logic, "assaultListDone", false] call ALiVE_fnc_hashSet };
        // Start From Ship needs a conventional commander: an Asymmetric one leaves anything still aboard there
        if (!(_newControlType in ["invasion","occupation","assault","frontline"]) && {[_logic, "shipStart", false] call ALiVE_fnc_hashGet}) then {
            ["AI Commander %1 switched to %2: Start From Ship is off and the groups still aboard stay there", [_logic, "name", ""] call ALiVE_fnc_hashGet, _newControlType] call ALiVE_fnc_dump;
            [_logic, "shipStart", false] call ALiVE_fnc_hashSet;
            [_logic, "shipAboard", [0,0,0,0,0,0,0,0]] call ALiVE_fnc_hashSet;
        };

        private _conventionalTypes = ["invasion","occupation","dugin","assault","frontline"];

        private _opcomFSM = [_logic,"OPCOM_FSM",-1] call ALiVE_fnc_HashGet;
        private _tacomFSM = [_logic,"TACOM_FSM",-1] call ALiVE_fnc_HashGet;

        // Terminate active controllers before replacing their objective set.
        // Asymmetric OPCOMs do not have a TACOM FSM, hence the -1 sentinel.
        if (_tacomFSM != -1) then {
            _tacomFSM setFSMvariable ["_exitFSM", true];
            _tacomFSM setFSMvariable ["_busy", false];
            waitUntil {
                sleep 1;
                isNil {[_logic, "TACOM_FSM"] call ALiVE_fnc_HashGet}
            };
        };
        if (_opcomFSM != -1) then {
            _opcomFSM setFSMvariable ["_exitFSM", true];
            _opcomFSM setFSMvariable ["_busy", false];
            waitUntil {
                sleep 1;
                isNil {[_logic, "OPCOM_FSM"] call ALiVE_fnc_HashGet}
            };
        };

        // leaving Dug In: the vehicles it parked are free to move again (the list of them is on the objectives)
        if (_existingControlType == "dugin") then { [_logic, "dugInUnpin"] call MAINCLASS };

        // remove objectives

        private _objectives = +([_logic,"objectives"] call ALiVE_fnc_HashGet);
        {
            [_logic,"removeObjective", [_x,"objectiveID"] call ALiVE_fnc_hashGet] call MAINCLASS;
        } foreach _objectives;

        private _sortType = switch (_newControlType) do {
            case "occupation": {"strategic"};
            case "dugin": {"strategic"};
            case "invasion": {"distance"};
            case "frontline": {"distance"};
            case "assault": {"distance"};
            default {"asymmetric"};
        };
        // What an Asymmetric commander built on each objective (its HQ, depot, factory, IEDs, roadblocks and the
        // rest) and how far it has got. The new objectives are made from scratch, so without this a switch away
        // and back would forget installations still standing on the map. Matched to the new objective by centre.
        private _carryKeys = ["HQ","depot","factory","ambush","sabotage","ied","suicide","roadblocks","actions","actionsFulfilled"];
        private _carried = _objectives apply {
            private _old = _x;
            [[_old,"center",[]] call ALiVE_fnc_hashGet, _carryKeys apply { [_old, _x] call ALiVE_fnc_hashGet }]
        };

        _objectives = [_logic,"objectives",
            [_logic,"createObjectives", [_objectives,_sortType]] call MAINCLASS
        ] call MAINCLASS;

        private _carriedCount = 0;
        {
            private _new = _x;
            private _center = [_new,"center",[]] call ALiVE_fnc_hashGet;
            private _i = _carried findIf { (_x select 0) isEqualTo _center };
            if (_i >= 0) then {
                private _values = (_carried select _i) select 1;
                {
                    private _value = _values select _forEachIndex;
                    if (!isNil "_value" && {!(_value isEqualTo [])}) then {
                        [_new, _x, _value] call ALiVE_fnc_hashSet;
                        if (_forEachIndex < 8) then { _carriedCount = _carriedCount + 1 };
                    };
                } forEach _carryKeys;
                _carried deleteAt _i;
            };
        } forEach _objectives;
        if (_carriedCount > 0) then {
            ["AI Commander %1 switched to %2: %3 installation record(s) kept on the objectives", [_logic, "name", ""] call ALiVE_fnc_hashGet, _newControlType, _carriedCount] call ALiVE_fnc_dump;
        };
        [_logic,"pendingorders", []] call ALiVE_fnc_hashSet;

        [_logic,"controltype", _newControlType] call ALiVE_fnc_hashSet;
        ALiVE_frontDirty = true;

        // a preparation in hand (and a question to the players) doesn't carry over to the new type; what is cleared stays
        private _prepModule = [_logic, "module"] call ALiVE_fnc_HashGet;
        if (!isNil "_prepModule") then {
            _prepModule setVariable ["ALiVE_prep_state", ""];
            _prepModule setVariable ["ALiVE_prep_choice", ""];
            _prepModule setVariable ["ALiVE_prep_choiceTargets", []];
            [_logic, "prepFlag"] call ALiVE_fnc_OPCOM;
        };

        // into or out of Dug In or Assault: how many groups an order takes, as the module's start would have set them
        if (({_x in ["dugin","assault"]} count [_newControlType, _existingControlType]) > 0 && {_newControlType in _conventionalTypes}) then {
            private _wave = [_logic, "assaultWaveGroups", 4] call ALiVE_fnc_HashGet;
            private _amounts = switch (_newControlType) do {
                case "dugin": { [0, 1, 5] };
                case "assault": { [[_wave, 99] select (_wave == 0), 1, 2] };
                case "occupation": { [4, 1, 5] };
                default { [4, 1, 2] };
            };
            [_logic, "sectionsamount_attack", _amounts select 0] call ALiVE_fnc_HashSet;
            [_logic, "sectionsamount_reserve", _amounts select 1] call ALiVE_fnc_HashSet;
            [_logic, "sectionsamount_defend", _amounts select 2] call ALiVE_fnc_HashSet;
        };
        if (_newControlType == "dugin") then { [_logic, "dugInPin"] call MAINCLASS };

        // reboot FSMs

        if (_newControlType in _conventionalTypes) then {
            private _newOPCOMFSM = [_logic] execFSM "\x\alive\addons\mil_opcom\opcom.fsm";
            private _newTACOMFSM = [_logic] execFSM "\x\alive\addons\mil_opcom\tacom.fsm";
            [_logic,"OPCOM_FSM", _newOPCOMFSM] call ALiVE_fnc_HashSet;
            [_logic,"TACOM_FSM", _newTACOMFSM] call ALiVE_fnc_HashSet;
        } else {
            // load ins helpers if not already loaded
            if (isnil "ALiVE_fnc_INS_getOpcomByObjective") then {
                call ALiVE_fnc_INS_helpers;
            };

            private _newOPCOMFSM = [_logic] execFSM "\x\alive\addons\mil_opcom\insurgency.fsm";
            [_logic,"OPCOM_FSM", _newOPCOMFSM] call ALiVE_fnc_HashSet;
            [_logic,"TACOM_FSM", -1] call ALiVE_fnc_HashSet;
        };

        _result = true;
    };

    case "state": {

        private _skipKeys = ["objectivesByID","profileObjectiveAssignment"];

        if (_args isequaltype []) then {
            // Restore state
            private _newState = _args;
            if !([_newState] call ALiVE_fnc_isHash) exitwith {
                ["ALiVE_fnc_OPCOM operation %1 - Passed state is not a hash", _operation] call ALiVE_fnc_Dump;
            };

            private _newStateKeys = _newState select 1;
            private _newStateValues = _newState select 2;

            {
                if !(_x in _skipKeys) then {
                    private _newValue = _newStateValues select _foreachindex;

                    [_logic, _x, _newValue] call ALiVE_fnc_hashSet;
                };
            } foreach _newStateKeys;

            [_logic,"rebuildObjectiveIndexes"] call MAINCLASS;
        } else {
            // extract state
            private _allKeys = _logic select 1;
            private _keys = _allKeys - (["super","class"] + _skipKeys);
            private _values = _logic select 2;
            
            private _keyValuePairs = _keys apply {
                [_x, _values select (_allKeys find _x)]
            };

            private _state = [_keyValuePairs] call ALIVE_fnc_hashCreate;

            _result = _state;
        };
    };

    ///////////////////////////////////////////////////
    // Start From Ship (Ando on Discord, 24 Oct): fly the force still aboard ashore in helicopter waves. Called spawned
    // from the OPCOM FSM in place of a reinforcement request while anything is aboard. A group leaves the count only
    // once Military Logistics stamps the wave as sent, so a refused or lost wave is asked for again next cycle
    ///////////////////////////////////////////////////
    case "shipLaunch": {
        if ([_logic, "shipLaunchBusy", false] call ALiVE_fnc_HashGet) exitWith {};
        [_logic, "shipLaunchBusy", true] call ALiVE_fnc_HashSet;
        // read again at the end: a switch between Invasion and Occupation mid-landing starts a new FSM
        private _fsmDone = {
            [_logic, "shipLaunchBusy", false] call ALiVE_fnc_HashSet;
            private _f = [_logic, "OPCOM_FSM", -1] call ALiVE_fnc_HashGet;
            if (_f isEqualType 0 && {_f != -1}) then { _f setFSMVariable ["_reinforcementsInProgress", false] };
        };
        private _name = [_logic, "name", ""] call ALiVE_fnc_HashGet;
        private _pads = [_logic, "shipPads", []] call ALiVE_fnc_HashGet;
        private _handle = [_logic, "shipHandle", ["", [0,0,0], ""]] call ALiVE_fnc_HashGet;
        private _shipPos = _handle select 1;
        private _factions = [_logic, "factions", []] call ALiVE_fnc_HashGet;
        private _side = [_logic, "side", "WEST"] call ALiVE_fnc_HashGet;

        // the motorised groups can't leave the ship: they come off the force aboard and the starting strength. With _owed
        // they stay in the starting strength, so ordinary reinforcement makes them up from the force pool (#1387)
        private _dropMotorised = {
            params ["_why", ["_owed", false]];
            private _aboard = +([_logic, "shipAboard", [0,0,0,0,0,0,0,0]] call ALiVE_fnc_HashGet);
            private _left = _aboard select 1;
            if (_left <= 0) exitWith {};
            private _start = +([_logic, "startForceStrength", []] call ALiVE_fnc_HashGet);
            if (!_owed && {count _start > 1}) then { _start set [1, ((_start select 1) - _left) max 0]; [_logic, "startForceStrength", _start] call ALiVE_fnc_HashSet };
            [_logic, "shipLeftAboard", ([_logic, "shipLeftAboard", 0] call ALiVE_fnc_HashGet) + _left] call ALiVE_fnc_HashSet;
            _aboard set [1, 0];
            [_logic, "shipAboard", _aboard] call ALiVE_fnc_HashSet;
            ["AI Commander '%1' is set to Start From Ship with %2 motorised groups aboard, but %3, so they are left out", _name, _left, _why] call ALiVE_fnc_dumpR;
        };

        // credit the waves Logistics has sent (it writes them into shipSent by token, as the event it holds is a
        // copy of ours); a wave it no longer holds and never sent was refused, and is asked for again. A wave it
        // still holds, waiting for a player to move off the ship or for helicopters, stays counted however long
        private _credit = {
            private _events = [_logic, "shipEvents", []] call ALiVE_fnc_HashGet;
            private _sentMap = [_logic, "shipSent", createHashMap] call ALiVE_fnc_HashGet;
            private _aboard = +([_logic, "shipAboard", [0,0,0,0,0,0,0,0]] call ALiVE_fnc_HashGet);
            private _held = [];
            {
                private _q = [_x, "eventQueue"] call ALIVE_fnc_ML;
                if (!isNil "_q") then { _held append ((_q select 1)) };
            } forEach (allMissionObjects "ALiVE_mil_logistics");
            private _keep = [];
            {
                _x params ["_ev", "_asked", "_at", "_token", ["_specWave", false]];
                private _sent = _sentMap getOrDefault [_token, -1];
                private _id = [_ev, "id", -1] call ALiVE_fnc_HashGet;
                if (_sent isEqualType []) then {
                    _sentMap deleteAt _token;
                    _aboard set [0, ((_aboard select 0) - (_sent select 0)) max 0];
                    _aboard set [1, ((_aboard select 1) - (_sent select 1)) max 0];
                    if (_specWave) then { [_logic, "shipSpecOps", (([_logic, "shipSpecOps", 0] call ALiVE_fnc_HashGet) - (_sent select 0)) max 0] call ALiVE_fnc_HashSet };
                    ["OPCOM SHIP - %1: a wave left the ship with %2 infantry and %3 motorised groups; still aboard %4", _name, _sent select 0, _sent select 1, _aboard select [0, 2]] call ALiVE_fnc_dump;
                    // groups too big for any helicopter were split in two or three by Logistics: the extra groups come ashore
                    // too, so they join the starting strength, or the commander reads the force as over strength
                    private _split = _sent param [4, 0];
                    if (_split > 0) then {
                        {
                            private _st = +([_logic, _x, []] call ALiVE_fnc_HashGet);
                            if (count _st > 0) then { _st set [0, (_st select 0) + _split]; [_logic, _x, _st] call ALiVE_fnc_HashSet };
                        } forEach ["startForceStrength", "startForceStrengthBase"];
                        ["OPCOM SHIP - %1: %2 infantry group(s) of that wave were split to fit the helicopters; the starting strength counts them", _name, _split] call ALiVE_fnc_dump;
                    };
                    // no helicopter could lift this wave's vehicles: asked again, up to three times in a row
                    if (_sent param [2, false]) then {
                        private _refused = ([_logic, "shipMotRefused", 0] call ALiVE_fnc_HashGet) + 1;
                        [_logic, "shipMotRefused", _refused] call ALiVE_fnc_HashSet;
                        ["OPCOM SHIP - %1: no helicopter could lift a wave's vehicles (%2 of 3)", _name, _refused] call ALiVE_fnc_dump;
                    };
                    if ((_sent select 1) > 0) then {
                        [_logic, "shipMotRefused", 0] call ALiVE_fnc_HashSet;
                        [_logic, "shipMotWaits", 0] call ALiVE_fnc_HashSet;
                    };
                    // landing craft: Logistics found no beach its boats could reach (asked again, up to three times)
                    if (_sent param [3, false]) then {
                        private _seaRefused = ([_logic, "shipSeaRefused", 0] call ALiVE_fnc_HashGet) + 1;
                        [_logic, "shipSeaRefused", _seaRefused] call ALiVE_fnc_HashSet;
                        ["OPCOM SHIP - %1: Military Logistics found no beach for the boats (%2 of 3)", _name, _seaRefused] call ALiVE_fnc_dump;
                    };
                    if ((_sent select 0) > 0) then { [_logic, "shipSeaRefused", 0] call ALiVE_fnc_HashSet };
                } else {
                    if ((_id in _held) || {time - _at < 120}) then { _keep pushBack _x } else {
                        ["OPCOM SHIP - %1: Military Logistics turned down a wave of %2 infantry and %3 motorised groups; it is asked for again", _name, _asked select 0, _asked select 1] call ALiVE_fnc_dump;
                        if ((_asked select 1) > 0) then {
                            [_logic, "shipMotWaits", ([_logic, "shipMotWaits", 0] call ALiVE_fnc_HashGet) + 1] call ALiVE_fnc_HashSet;
                        };
                    };
                };
            } forEach _events;
            [_logic, "shipEvents", _keep] call ALiVE_fnc_HashSet;
            [_logic, "shipAboard", _aboard] call ALiVE_fnc_HashSet;
            if (([_logic, "shipMotRefused", 0] call ALiVE_fnc_HashGet) >= 3) then {
                [_logic, "shipMotRefused", 0] call ALiVE_fnc_HashSet;
                ["no helicopter could lift their vehicles after three tries"] call _dropMotorised;
            };
            // with no infantry left aboard, nothing more can clear the landing for the vehicles, and the commander gets no
            // ordinary reinforcements while they wait: two refusals in a row are enough then (#1387)
            private _motWaits = [_logic, "shipMotWaits", 0] call ALiVE_fnc_HashGet;
            if (_motWaits >= 6) then {
                [_logic, "shipMotWaits", 0] call ALiVE_fnc_HashSet;
                ["Military Logistics turned down six waves of them in a row"] call _dropMotorised;
            } else {
                if (_motWaits >= 2 && {(_aboard select 0) == 0}) then {
                    [_logic, "shipMotWaits", 0] call ALiVE_fnc_HashSet;
                    ["Military Logistics turned down two waves of them in a row and there is no infantry aboard to clear the landing", true] call _dropMotorised;
                };
            };
            _keep
        };

        // nothing leaves the ship without a transport helicopter: picked as Military Logistics picks them, the
        // factions' own, else the side's unless Limit Transport To Faction is on
        private _heli = [];
        if (!isNil "ALIVE_factionDefaultAirTransport") then {
            { _heli append ([ALIVE_factionDefaultAirTransport, _x, []] call ALIVE_fnc_hashGet) } forEach _factions;
        };
        // Landing craft (TheBigDog90 on Discord, 24 Oct): a faction with no transport helicopter of its own, as in a
        // WWII faction, puts its infantry ashore in its own boats (seating at least 4) before it borrows the side's
        // helicopters, which for a WWII side are the game's modern ones. With neither, the side's helicopters, then the
        // boats of the side's other commanders (whose factions Military Logistics serves) unless Limit Transport To
        // Faction is on. A faction with a helicopter of its own uses boats only when Go Ashore By says boats first (A.
        // Ares on Discord), and then the side's other commanders' boats come before any helicopter.
        private _fnc_boats = {
            private _found = ([4, _this, "Ship"] call ALiVE_fnc_findVehicleType) - ALiVE_PLACEMENT_VEHICLEBLACKLIST;
            _found select { _x isKindOf "Ship" && {!(_x isKindOf "StaticShip")} && {!(_x isKindOf "Submarine")}
                && {getNumber (configFile >> "CfgVehicles" >> _x >> "transportSoldier") >= 4} }
        };
        // the boats of the side's other commanders, unless Military Logistics limits transport to the faction
        private _fnc_sideBoats = {
            private _found = [];
            if (((allMissionObjects "ALiVE_mil_logistics") findIf { [_x, "limitTransportToFaction"] call ALIVE_fnc_ML }) < 0) then {
                private _sideFacs = [];
                {
                    if (_x isEqualType [] && {([_x, "side", ""] call ALiVE_fnc_HashGet) == _side}) then {
                        { _sideFacs pushBackUnique _x } forEach ([_x, "factions", []] call ALiVE_fnc_HashGet);
                    };
                } forEach OPCOM_instances;
                _sideFacs = _sideFacs - _factions;
                if (_sideFacs isNotEqualTo []) then { _found = _sideFacs call _fnc_boats };
            };
            _found
        };
        private _byBoat = ([_logic, "shipLandBy", "auto"] call ALiVE_fnc_HashGet) == "boats";
        private _boats = [];
        if (_byBoat || {(_heli select { _x isKindOf "Helicopter" }) isEqualTo []}) then { _boats = _factions call _fnc_boats };
        if (_byBoat && {_boats isEqualTo []}) then { _boats = call _fnc_sideBoats };
        if (_boats isEqualTo [] && {(_heli select { _x isKindOf "Helicopter" }) isEqualTo []} && {!isNil "ALIVE_sideDefaultAirTransport"}) then {
            _heli = +([ALIVE_sideDefaultAirTransport, _side, []] call ALIVE_fnc_hashGet);
            { ["AI Commander", _x, "air transport", _side] call ALiVE_fnc_reportVanillaFallback } forEach _factions;
        };
        // nothing can leave the ship: the force aboard is gone, so it leaves the starting strength too
        private _dropAll = {
            params ["_why"];
            ["AI Commander '%1' is set to Start From Ship but %2, so nothing can leave the ship", _name, _why] call ALiVE_fnc_dumpR;
            private _start = [_logic, "startForceStrength", []] call ALiVE_fnc_HashGet;
            private _aboard = [_logic, "shipAboard", [0,0,0,0,0,0,0,0]] call ALiVE_fnc_HashGet;
            if (count _start == count _aboard) then {
                private _less = +_start;
                { _less set [_forEachIndex, (_x - (_aboard select _forEachIndex)) max 0] } forEach _start;
                [_logic, "startForceStrength", _less] call ALiVE_fnc_HashSet;
            };
            [_logic, "shipStart", false] call ALiVE_fnc_HashSet;
            [_logic, "shipAboard", [0,0,0,0,0,0,0,0]] call ALiVE_fnc_HashSet;
            // groups shipRestock paid for that never left go back to the force pool
            private _paid = ([_logic, "shipPaid", 0] call ALiVE_fnc_HashGet) min (_aboard param [0, 0]);
            if (_paid > 0) then { [_logic, "shipPool", _paid] call ALiVE_fnc_OPCOM };
            [_logic, "shipPaid", 0] call ALiVE_fnc_HashSet;
        };

        if (_boats isEqualTo [] && {(_heli select { _x isKindOf "Helicopter" }) isEqualTo []}) then { _boats = call _fnc_sideBoats };
        if ((_heli select { _x isKindOf "Helicopter" }) isEqualTo [] && {_boats isEqualTo []}) exitWith {
            [format ["neither faction %1 nor its side has a transport helicopter or a boat that carries troops", _factions]] call _dropAll;
            call _fsmDone;
        };
        // by boat, a motorised group gets a landing craft of its own and is made on the beach as it lands (TheLogatron on
        // Discord, 26 Oct); by helicopter, a vehicle goes ashore slung under one that can lift more than a tonne, as
        // Military Logistics asks of its sling helicopters
        if (_boats isEqualTo []) then {
            private _lift = 0;
            { _lift = _lift max getNumber (configFile >> "CfgVehicles" >> _x >> "slingLoadMaxCargoMass") } forEach (_heli select { _x isKindOf "Helicopter" });
            if (_lift <= 1000) then { [format ["no helicopter of %1 or its side can lift a vehicle", _factions]] call _dropMotorised };
        };

        private _pending = call _credit;
        private _aboard = [_logic, "shipAboard", [0,0,0,0,0,0,0,0]] call ALiVE_fnc_HashGet;
        // groups already asked for and not yet stamped are not asked for twice
        private _askedInf = 0; private _askedMot = 0; private _askedSpec = 0;
        {
            _askedInf = _askedInf + ((_x select 1) select 0); _askedMot = _askedMot + ((_x select 1) select 1);
            if (_x param [4, false]) then { _askedSpec = _askedSpec + ((_x select 1) select 0) };
        } forEach _pending;
        private _waveSize = [_logic, "shipWaveSize", 2] call ALiVE_fnc_HashGet;
        private _waveGap = [_logic, "shipWaveGap", 200] call ALiVE_fnc_HashGet;
        // a cycle asks for 8 infantry and 4 motorised groups at most, or one whole wave when the waves are bigger
        private _infantry = (((_aboard select 0) - _askedInf) max 0) min (8 max _waveSize);
        private _motorized = (((_aboard select 1) - _askedMot) max 0) min (4 max _waveSize);
        // how many of those infantry are special forces: they go first
        private _special = (((([_logic, "shipSpecOps", 0] call ALiVE_fnc_HashGet) min (_aboard select 0)) - _askedSpec) max 0) min _infantry;

        // the landing: the objective nearest the ship that the commander is attacking or holding, else the nearest of all
        private _objectives = [_logic, "objectives", []] call ALiVE_fnc_HashGet;
        private _ordered = _objectives select { ([_x, "opcom_orders", ""] call ALiVE_fnc_HashGet) in ["attack", "defend"] };
        if (_ordered isEqualTo []) then { _ordered = _objectives };
        private _beach = [];
        private _best = 1e10;
        {
            private _c = [_x, "center", []] call ALiVE_fnc_HashGet;
            if (count _c > 1 && {(_c distance2D _shipPos) < _best}) then { _best = _c distance2D _shipPos; _beach = _x };
        } forEach _ordered;

        if (_beach isEqualTo [] || {_infantry + _motorized == 0}) exitWith {
            if (_beach isEqualTo []) then { ["OPCOM SHIP - %1: no objective to land at; the force stays aboard until one is synced", _name] call ALiVE_fnc_dumpR };
            // waves already asked for and still held: wait for them before asking again
            if (_pending isNotEqualTo []) then { sleep 60 };
            call _fsmDone;
        };

        private _position = [_beach, "center"] call ALiVE_fnc_HashGet;

        // boats need a beach: the shore between the ship and the landing, else the shore nearest it (within
        // 1.5 km). None, or three waves Logistics couldn't land, and nothing can leave the ship.
        if (_boats isNotEqualTo []) then {
            // a landing whose centre is in the shallows (a tidal beach such as Utah) aims for the nearest dry ground
            // within 500 m, as the shore search finds nothing when its destination is water (TheLogatron on Discord, 5 Nov)
            private _landAt = _position;
            if (surfaceIsWater _landAt) then {
                _landAt = [];
                for "_r" from 25 to 500 step 25 do {
                    { private _p = _position getPos [_r, _x]; if !(surfaceIsWater _p) exitWith { _landAt = _p } } forEach [0, 30, 60, 90, 120, 150, 180, 210, 240, 270, 300, 330];
                    if (_landAt isNotEqualTo []) exitWith {};
                };
                if (_landAt isEqualTo []) then { _landAt = _position };
            };
            private _shore = [_shipPos, _landAt] call ALIVE_fnc_findNearestShore;
            if (_shore isEqualTo [0,0,0] || {(_shore distance2D _landAt) > 1500}) then {
                _shore = [0,0,0];
                for "_r" from 250 to 1500 step 250 do {
                    {
                        private _w = _landAt getPos [_r, _x];
                        if (surfaceIsWater _w && {(getTerrainHeightASL _w) < -2}) exitWith { _shore = [_w, _landAt] call ALIVE_fnc_findNearestShore };
                    } forEach [0, 30, 60, 90, 120, 150, 180, 210, 240, 270, 300, 330];
                    if (_shore isNotEqualTo [0,0,0]) exitWith {};
                };
            };
            if (_shore isEqualTo [0,0,0]) then { _boats = [] };
        };
        if ((_boats isEqualTo [] && {(_heli select { _x isKindOf "Helicopter" }) isEqualTo []}) || {([_logic, "shipSeaRefused", 0] call ALiVE_fnc_HashGet) >= 3}) exitWith {
            [format ["its boats have no beach to land on within 1.5 km of %1", [_position] call ALIVE_fnc_taskGetNearestLocationName]] call _dropAll;
            [_logic, "shipSeaRefused", 0] call ALiVE_fnc_HashSet;
            call _fsmDone;
        };

        // a refill after a lost landing (#1387, groups paid for by shipRestock) that flies in lands together: as many groups as
        // the ship has helipads, 6 at most, and never fewer than Groups Per Ship Wave. Two at a time were beaten one after the
        // other, and the commander never had the groups for an attack
        if (_boats isEqualTo [] && {([_logic, "shipPaid", 0] call ALiVE_fnc_HashGet) > 0}) then { _waveSize = _waveSize max ((count _pads) min 6) };

        [_logic, "shipBeachheadID", [_beach, "objectiveID", ""] call ALiVE_fnc_HashGet] call ALiVE_fnc_HashSet;
        ["OPCOM SHIP - %1 lands %2 infantry (%6 special forces) and %3 motorised groups at %4 (%5 m from the ship)", _name, _infantry, _motorized, [_position] call ALIVE_fnc_taskGetNearestLocationName, round _best, _special] call ALiVE_fnc_dump;

        // the factions that have special forces groups, or recon groups among their infantry, which Logistics sends for a
        // faction without: a special forces wave isn't asked of one with neither
        private _specFactions = if (_special > 0) then { _factions select { (["SpecOps", _x] call ALIVE_fnc_configGetRandomGroup) != "FALSE" } } else { [] };
        if (_special > 0 && {_specFactions isEqualTo []}) then {
            _specFactions = _factions select {
                private _recon = false;
                for "_draw" from 1 to 60 do { if ("recon" in toLower (["Infantry", _x] call ALIVE_fnc_configGetRandomGroup)) exitWith { _recon = true } };
                _recon
            };
        };
        if (_special > 0 && {_specFactions isEqualTo []}) then {
            ["AI Commander '%1' is set to start with special forces groups aboard its ship, but %2 has none, so infantry groups take their place", _name, _factions] call ALiVE_fnc_dumpR;
            _specFactions = _factions;
        };

        // Groups Per Wave and Seconds Between Waves (2 and 200 by default): the special forces first, in waves of their own, then the infantry, then the motorised groups
        // in waves of their own, as Logistics would seat infantry in the sling helicopters of a mixed wave
        private _wave = 0;
        while { _infantry + _motorized > 0 } do {
            private _specNow = _special > 0;
            private _inf = ([_infantry, _special] select _specNow) min _waveSize;
            if (_specNow) then { _special = _special - _inf };
            private _mot = if (_inf > 0) then { 0 } else { _motorized min _waveSize };
            _infantry = _infantry - _inf;
            _motorized = _motorized - _mot;
            private _from = _pads select (_wave mod (count _pads));
            private _event = ['LOGCOM_REQUEST', [_position, selectRandom ([_factions, _specFactions] select _specNow), _side, [_inf, _mot, 0, 0, 0, 0], ["HELI_INSERT", "SEA_INSERT"] select (_boats isNotEqualTo [])], "OPCOM"] call ALIVE_fnc_event;
            [_event, "shipLaunch", true] call ALiVE_fnc_HashSet;
            [_event, "shipSpecOps", _specNow] call ALiVE_fnc_HashSet;
            [_event, "shipBoats", _boats] call ALiVE_fnc_HashSet;
            [_event, "departurePosition", _from] call ALiVE_fnc_HashSet;
            [_event, "shipPads", _pads] call ALiVE_fnc_HashSet;
            [_event, "shipDestination", _position] call ALiVE_fnc_HashSet;
            [_event, "shipHoldRadius", [_logic, "shipHoldRadius", 1500] call ALiVE_fnc_HashGet] call ALiVE_fnc_HashSet;
            // Military Logistics answers by this token, into this commander's shipSent
            private _token = format ["%1-%2-%3", [_logic, "opcomID", ""] call ALiVE_fnc_HashGet, round time, _wave];
            [_event, "shipToken", _token] call ALiVE_fnc_HashSet;
            [_event, "shipOpcomID", [_logic, "opcomID", ""] call ALiVE_fnc_HashGet] call ALiVE_fnc_HashSet;
            private _events = [_logic, "shipEvents", []] call ALiVE_fnc_HashGet;
            _events pushBack [_event, [_inf, _mot], time, _token, _specNow];
            [ALIVE_eventLog, "addEvent", _event] call ALIVE_fnc_eventLog;
            _wave = _wave + 1;
            sleep (if (_infantry + _motorized > 0) then { _waveGap } else { 10 });
        };

        // wait for the stamps, then the next cycle raises any wave still owed
        private _until = time + 900;
        waitUntil { sleep 10; call _credit; ([_logic, "shipEvents", []] call ALiVE_fnc_HashGet) isEqualTo [] || {time > _until} };
        _aboard = [_logic, "shipAboard", [0,0,0,0,0,0,0,0]] call ALiVE_fnc_HashGet;
        if ((_aboard select 0) + (_aboard select 1) == 0) then {
            private _leftAboard = [_logic, "shipLeftAboard", 0] call ALiVE_fnc_HashGet;
            if (_leftAboard > 0) then {
                ["OPCOM SHIP - %1: all the infantry has left the ship, %2 motorised groups could not be landed", _name, _leftAboard] call ALiVE_fnc_dump;
            } else {
                ["OPCOM SHIP - %1: everyone is ashore; reinforcements now come from the ground it holds", _name] call ALiVE_fnc_dump;
            };
            [_logic, "shipPaid", 0] call ALiVE_fnc_HashSet;
            // Report Mission Critical Events: said once
            if ([_logic, "keyMoments", false] call ALiVE_fnc_HashGet && {!([_logic, "shipAshoreSaid", false] call ALiVE_fnc_HashGet)}) then {
                [_logic, "shipAshoreSaid", true] call ALiVE_fnc_HashSet;
                private _say = if (_leftAboard > 0) then {
                    "All units, all our infantry has left the ship. The vehicles can't land and are staying aboard."
                } else {
                    "All units, the whole landing force is ashore."
                };
                [_logic, "opRadio", [_say, true]] call ALiVE_fnc_OPCOM;
            };
            [_logic, "shipBeachheadID", ""] call ALiVE_fnc_HashSet;
        };
        call _fsmDone;
    };

    ///////////////////////////////////////////////////
    // Start From Ship: the landing was beaten (#1387). The commander holds no ground and has fewer groups left, ashore or in
    // the air, than one attack needs. With none left it never asked again and its force pool stood unused; with one or two,
    // ordinary reinforcements came in far from the landing and too late to attack. The infantry it is short of is paid for
    // from the pool and put aboard, and shipLaunch lands it like any other wave: never more than it started with, and not
    // sooner than 30 minutes after the last time, the wait an ordinary request keeps before it asks again for groups that
    // never came (opcom.fsm, reinforcePending). With an empty pool or no Military Logistics for the side, nothing happens.
    // Called by the OPCOM FSM at each look. Returns the groups put aboard, 0 when this isn't its case, and -1 when it is but
    // the wait isn't over: the FSM then sends no ordinary request either
    ///////////////////////////////////////////////////
    case "shipRestock": {
        _result = 0;
        if !([_logic, "shipStart", false] call ALiVE_fnc_HashGet) exitWith {};
        if ([_logic, "shipLaunchBusy", false] call ALiVE_fnc_HashGet || {([_logic, "shipEvents", []] call ALiVE_fnc_HashGet) isNotEqualTo []}) exitWith {};
        private _aboard = +([_logic, "shipAboard", [0,0,0,0,0,0,0,0]] call ALiVE_fnc_HashGet);
        if ((_aboard select 0) + (_aboard select 1) > 0) exitWith {};

        private _ratio = parseNumber format ["%1", [_logic, "reinforcements", 0.9] call ALiVE_fnc_HashGet];
        if (_ratio <= 0) exitWith {};

        // every living group that isn't an air crew, a held garrison, a delivery driver or a player. The strength count
        // leaves out groups riding in a helicopter or boat, so they are counted here
        private _groups = 0;
        {
            {
                private _p = [ALIVE_profileHandler, "getProfile", _x] call ALIVE_fnc_profileHandler;
                if (!isNil "_p" && {([_p, "type", ""] call ALIVE_fnc_hashGet) == "entity"}
                    && {(_x find "-mltruck-") < 0}
                    && {!([_p, "isPlayer", false] call ALIVE_fnc_hashGet)}
                    && {([_p, "unitCount", 1] call ALIVE_fnc_hashGet) > 0}
                    && {!(!isNil "ALIVE_profileStationary" && {[ALIVE_profileStationary, _x, false] call ALIVE_fnc_hashGet})}
                ) then {
                    private _drives = [_p, "vehiclesInCommandOf", []] call ALIVE_fnc_hashGet;
                    private _flies = _drives isNotEqualTo [] && {(_drives findIf {
                        private _v = [ALIVE_profileHandler, "getProfile", _x] call ALIVE_fnc_profileHandler;
                        isNil "_v" || {!(([_v, "vehicleClass", ""] call ALIVE_fnc_hashGet) isKindOf "Air")}
                    }) < 0};
                    if (!_flies) then { _groups = _groups + 1 };
                };
            } forEach ([ALIVE_profileHandler, "getProfilesByFaction", _x] call ALIVE_fnc_profileHandler);
        } forEach ([_logic, "factions", []] call ALiVE_fnc_HashGet);

        private _start = 0;
        { if (_forEachIndex < 4) then { _start = _start + _x } } forEach ([_logic, "startForceStrength", []] call ALiVE_fnc_HashGet);
        if (_groups > 0) then {
            // an Assault wave goes with whatever it has, and Dug In never attacks: for those only none left counts
            private _needs = if (([_logic, "controltype", ""] call ALiVE_fnc_HashGet) in ["assault", "dugin"]) then { 1 } else { [_logic, "sectionsamount_attack", 4] call ALiVE_fnc_HashGet };
            // ground it holds, as findReinforcementBase counts it, gets ordinary reinforcements
            private _held = ([_logic, "objectives", []] call ALiVE_fnc_HashGet) findIf {
                !(([_x, "opcom_orders", ""] call ALiVE_fnc_HashGet) in ["attack", "defend"])
                && {([_x, "opcom_state", ""] call ALiVE_fnc_HashGet) in ["reserve", "reserving", "idle"]}
            };
            if (_groups >= _needs || {_held > -1} || {_start <= 0} || {(_groups / _start) >= _ratio}) then { _start = 0 };
        };
        // with the groups it still has, no more than the infantry it started with, and 8 groups at a time, as an ordinary request
        private _want = (_start - _groups) min ((([_logic, "startForceStrengthBase", []] call ALiVE_fnc_HashGet) param [0, 0]) - _groups) min 8;
        if (_want <= 0 || {([_logic, "shipPool", 0] call ALiVE_fnc_OPCOM) <= 0}) exitWith {};
        // ordinary reinforcements asked for and still on their way, or too soon after the last time
        private _wait = missionNamespace getVariable ["ALiVE_OPCOM_shipRefillWait", 1800];
        if ((([_logic, "reinforcePending", []] call ALiVE_fnc_HashGet) findIf { time - (_x select 0) < 1800 }) > -1
            || {time - ([_logic, "shipRefillAt", -1e9] call ALiVE_fnc_HashGet) < _wait}) exitWith { _result = -1 };
        private _got = 0;
        if (_want > 0) then { _got = [_logic, "shipPool", -_want] call ALiVE_fnc_OPCOM };
        if (_got <= 0) exitWith {};

        _aboard set [0, _got];
        [_logic, "shipAboard", _aboard] call ALiVE_fnc_HashSet;
        [_logic, "shipPaid", _got] call ALiVE_fnc_HashSet;
        [_logic, "shipRefillAt", time] call ALiVE_fnc_HashSet;
        ["OPCOM SHIP - %1: the landing is beaten, %4 group(s) left; %2 infantry groups from the force pool are put aboard and land next; not again for %3 s", [_logic, "name", ""] call ALiVE_fnc_HashGet, _got, _wait, _groups] call ALiVE_fnc_dump;
        if ([_logic, "keyMoments", false] call ALiVE_fnc_HashGet) then {
            [_logic, "opRadio", [["All units, the landing force has been lost. Fresh infantry is coming ashore from the ship.", "All units, the landing force has taken heavy losses. Fresh infantry is coming ashore from the ship."] select (_groups > 0), true]] call ALiVE_fnc_OPCOM;
        };
        _result = _got;
    };

    // take groups from the force pool of the Military Logistics module that serves this commander (a negative number), or
    // give them back (a positive one). Returns how many groups moved: never more than the pool holds, 0 with no such
    // module or with its infantry reinforcement off. 0 moves nothing and returns how many could be taken
    case "shipPool": {
        private _change = _args;
        _result = 0;
        if (isNil "ALIVE_globalForcePool" || {isNil "ALIVE_MLGlobalRegistry"}) exitWith {};
        private _factions = [_logic, "factions", []] call ALiVE_fnc_HashGet;
        private _side = [_logic, "side", "WEST"] call ALiVE_fnc_HashGet;
        // the module that supplies one of its factions, else one of its side, as Military Logistics picks them
        private _ml = objNull;
        private _sideML = objNull;
        {
            if (!isNull _x) then {
                private _theirs = [];
                { _theirs append (_x param [1, []]) } forEach (_x getVariable ["factions", []]);
                if (isNull _ml && {(_theirs arrayIntersect _factions) isNotEqualTo []}) then { _ml = _x };
                if (isNull _sideML && {([_x, "side"] call ALIVE_fnc_ML) isEqualTo _side}) then { _sideML = _x };
            };
        } forEach (([ALIVE_MLGlobalRegistry, "modules", [] call ALIVE_fnc_hashCreate] call ALIVE_fnc_hashGet) select 2);
        if (isNull _ml) then { _ml = _sideML };
        if (isNull _ml) exitWith {};
        if (_change <= 0 && {!([_ml, "allowInfantryReinforcement"] call ALIVE_fnc_ML)}) exitWith {};
        private _faction = (((_ml getVariable ["factions", []]) param [0, []]) param [1, []]) param [0, ""];
        private _pool = [ALIVE_globalForcePool, _faction, 0] call ALIVE_fnc_hashGet;
        if (_pool isEqualType "") then { _pool = parseNumber _pool };
        if (_change < 0) then { _change = -((-_change) min floor (_pool max 0)) };
        if (_args isEqualTo 0) exitWith { _result = floor (_pool max 0) };
        if (_change == 0) exitWith {};
        [ALIVE_MLGlobalRegistry, "updateGlobalForcePool", [[_ml, "registryID"] call ALIVE_fnc_ML, _pool + _change]] call ALIVE_fnc_MLGlobalRegistry;
        ["OPCOM SHIP - %1: force pool %2 -> %3", [_logic, "name", ""] call ALiVE_fnc_HashGet, _pool, _pool + _change] call ALiVE_fnc_dump;
        _result = abs _change;
    };

    case "validateStartupState": {
        // Taken off the commander itself, the way everything else below is. This used to be read
        // from the arguments of the call, and the one place that makes the call passes none, so
        // it was always nothing at all. Asking nothing what it is synchronised to answers with an
        // empty list and no complaint, so the check compared the commander's factions against
        // nothing and reported every one of them as unmatched, on every mission, whatever the
        // synced placement modules actually offered.
        private _opcomModule = [_logic, "module", objNull] call ALiVE_fnc_HashGet;

        _result = false;

        private _debug = [_logic,"debug"] call ALiVE_fnc_HashGet;
        private _customName = [_logic,"name"] call ALiVE_fnc_HashGet;
        private _side = [_logic,"side"] call ALiVE_fnc_HashGet;
        private _factions = [_logic,"factions"] call ALiVE_fnc_HashGet;
        private _objectives = [_logic,"objectives"] call ALiVE_fnc_HashGet;

        private _objectiveCount = count _objectives;

        // exit if there are no objectives
        if (_objectiveCount == 0) exitwith {
            [
                "Aborting OPCOM Init... There are 0 objectives for OPCOM instance with factions %1! Please assign Military or Civilian Placement Objectives!",
                _factions
            ] call ALIVE_fnc_dumpR;
        };

        // warning for excessive objective count
        if (_objectiveCount > 80) then {
            [
                "There are %1 objectives for OPCOM instance with factions %2! This may result in decreased performance, suggested objective count is below 80!",
                _objectiveCount,
                _factions
            ] call ALIVE_fnc_dump;
        };

        //Check if there are any profiles available.
        //
        // The factions the placement modules synced to this commander place, named in the no-groups warning below
        // when a missing faction isn't among them. That's the commonest OPCOM-init misconfiguration: faction X picked
        // here, the synced Mil Placement left on its default, so there are no groups for X and the commander won't
        // run. A synced placement of another side is fine on its own: a commander controls every profile of its
        // factions wherever they were placed, and a synced placement gives it objectives, not forces (objectives
        // shared between sides are made this way). The Eden check in main/fnc_edenValidateOpcomFactions.sqf works
        // the same way.
        private _parsePlacementFactions = {
            params ["_value"];
            private _parsed = [];
            if (_value isEqualType []) exitWith {
                {
                    if (_x isEqualType "" && {_x != ""} && {_x != "NONE"} && {!(_x in _parsed)}) then {
                        _parsed pushBack _x;
                    };
                } forEach _value;
                _parsed
            };
            if !(_value isEqualType "") exitWith { [] };
            if (_value == "") exitWith { [] };
            private _s = _value;
            _s = [_s, " ", ""] call CBA_fnc_replace;
            _s = [_s, "[", ""] call CBA_fnc_replace;
            _s = [_s, "]", ""] call CBA_fnc_replace;
            _s = [_s, """", ""] call CBA_fnc_replace;
            {
                if (_x != "" && {_x != "NONE"} && {!(_x in _parsed)}) then {
                    _parsed pushBack _x;
                };
            } forEach ([_s, ","] call CBA_fnc_split);
            _parsed
        };

        private _availableFactions = [];
        private _customPlacementClasses = ["ALiVE_civ_placement_custom","ALiVE_mil_placement_custom"];
        {
            // mil_placement_garrison omitted - see rationale at the placement-class
            // iteration above.
            private _placementType = typeOf _x;
            if (_placementType in ["ALiVE_mil_placement","ALiVE_civ_placement","ALiVE_civ_placement_custom","ALiVE_mil_placement_custom"]) then {
                // A Custom Faction Compiler synced to the placement module decides the faction it
                // places, ahead of its Force Factions, so it decides what it supplies here too.
                private _compiledFaction = [_x] call ALiVE_fnc_factionCompilerResolveForModule;
                private _placementFactions = if (_compiledFaction != "") then {[_compiledFaction]} else {[_x getVariable ["factions", ""]] call _parsePlacementFactions};
                private _legacyPlacementFactions = [];
                if (count _placementFactions == 0) then {
                    _legacyPlacementFactions = [_x getVariable ["faction", ""]] call _parsePlacementFactions;
                    private _legacyIsDefault = (count _legacyPlacementFactions == 1) && {(_legacyPlacementFactions select 0) == "BLU_F"};
                    private _legacyBlocksInheritance = (_placementType in _customPlacementClasses) && {_legacyIsDefault};
                    if (!_legacyBlocksInheritance) then {
                        _placementFactions = +_legacyPlacementFactions;
                    };
                };
                if ((count _placementFactions == 0) && {_placementType in _customPlacementClasses}) then {
                    _placementFactions = +_factions;
                };
                if ((count _placementFactions == 0) && {count _legacyPlacementFactions > 0}) then {
                    _placementFactions = +_legacyPlacementFactions;
                };
                {
                    if (!(_x in _availableFactions)) then {
                        _availableFactions pushBack _x;
                    };
                } forEach _placementFactions;
            };
        } forEach (synchronizedObjects _opcomModule);

        // Verify that OPCOM has at least one group
        // Warn for factions with no groups

        private _playerProfiles = ([ALiVE_profileHandler, "getPlayerEntities"] call ALIVE_fnc_profileHandler) select 1;

        private _opcomProfileCount = 0;
        private _factionsWithNoGroups = [];
        {
            private _factionProfiles = [ALIVE_profileHandler,"getProfilesByFaction", _x] call ALIVE_fnc_profileHandler;
            _factionProfiles = _factionProfiles - _playerProfiles;

            _opcomProfileCount = _opcomProfileCount + (count _factionProfiles);

            if (_factionProfiles isequalto []) then {
                _factionsWithNoGroups pushback _x;
            };
        } foreach _factions;

        if (_factionsWithNoGroups isnotequalto [] && {!([_logic, "shipStart", false] call ALiVE_fnc_HashGet)}) then {
            private _syncedHint = "";
            if (_availableFactions isNotEqualTo [] && {(_factionsWithNoGroups findIf {!(_x in _availableFactions)}) >= 0}) then {
                _syncedHint = format [" The placement modules synced to AI Commander '%1' place [%2]: set one to the missing faction, or leave a synced custom objective's Force Factions empty so it takes this Commander's.",
                    _customName, _availableFactions joinString ", "];
            };
            [
                "There are no groups for OPCOM faction(s) %1! %2%3",
                _factionsWithNoGroups,
                "Please ensure you have configured a Mil Placement or Mil Placement (Civ Obj) module for this faction (or faction units are synced to Virtual AI module). If so, please check groups are correctly configured for this faction.",
                _syncedHint
            // side chat only with the commander's debug on: a faction kept as a placeholder is a mission maker's
            // choice, and the single player or the host was being told about it at the start. The RPT always gets it.
            ] call ([ALIVE_fnc_dump, ALIVE_fnc_dumpR] select (_debug isEqualTo true));
        };

        // Start From Ship: the force is aboard, so a commander with no groups ashore yet still starts
        private _shipAboard = [_logic, "shipAboard", [0,0,0,0,0,0,0,0]] call ALiVE_fnc_HashGet;
        private _fromShip = ([_logic, "shipStart", false] call ALiVE_fnc_HashGet) && {(_shipAboard select 0) + (_shipAboard select 1) > 0
            // or its landing was beaten before the save, and the force pool can send another (#1387)
            || {[_logic, "shipRefillDue", false] call ALiVE_fnc_HashGet}};
        if (_opcomProfileCount == 0 && {!_fromShip}) exitwith {
            ["Aborting OPCOM Init... There are no groups for OPCOM with factions %1", _factions] call ALIVE_fnc_dumpR;
        };

        // validate no other opcom is configured with any of our factions
        
        private _otherOPCOMS = OPCOM_instances - [_logic];

        private _factionsWithOtherOPCOMS = [];
        private _offendingOPCOMFactions = [];
        {
            _otherOPCOM = _x;

            // wait until init has passed on that instance
            waituntil { !(isnil {[_otherOPCOM, "factions"] call ALiVE_fnc_HashGet}) };

            private _otherOPCOMFactions = [_otherOPCOM,"factions"] call ALiVE_fnc_HashGet;

            private _factionsInCommon = _factions arrayintersect _otherOPCOMFactions;

            if (_factionsInCommon isnotequalto []) then {
                _offendingOPCOMFactions = _otherOPCOMFactions;

                { _factionsWithOtherOPCOMS pushbackunique _x } foreach _factionsInCommon;
            };
        } foreach _otherOPCOMS;

        if (_factionsWithOtherOPCOMS isnotequalto []) exitwith {
            [
                "Aborting OPCOM Init... Factions %1 are already used by another OPCOM that has factions %2! Please change the faction!",
                _factionsWithOtherOPCOMS,
                _offendingOPCOMFactions
            ] call ALIVE_fnc_dumpR;
        };

        // Still there? Awesome, verify that all factions are on the same side

        private _factionSides = _factions apply {
            [_x call ALiVE_fnc_factionSide] call ALiVE_fnc_sideToSideText
        };

        private _testSide = _factionSides select 0;
        private _differingSideIndex = _factionSides findIf { _x != _testSide };
        if (_differingSideIndex != -1) exitwith {
            ["Aborting OPCOM Init... There are factions from different sides within this OPCOM %1! Please only select one side per OPCOM!", _factions] call ALIVE_fnc_dumpR;
        };

        if (_debug) then {
            ["OPCOM %1 starts with %2 profiles and %3 objectives!", ([_logic, "logName", format ["%1", _side]] call ALiVE_fnc_HashGet), _opcomProfileCount, _objectiveCount] call ALIVE_fnc_dumpR;
        };

        _result = true;
    };

    // keep operation for backwards compat
    case "convert": {
        _result = [_args] call ALiVE_fnc_parseArrayFromString;
    };

    default {
        _result = [_logic, _operation, _args] call SUPERCLASS;
    };
};

PROFILE_SCOPE_END(OPERATION)
TRACE_1("OPCOM - output", _result);

if !(isnil "_result") then {_result} else {nil};
