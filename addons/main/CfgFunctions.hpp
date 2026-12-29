class cfgFunctions {
    class PREFIX {
        class COMPONENT {
            class buttonAbort {
                description = "Calls any scripts required when the user disconnects";
                file = "\x\alive\addons\main\fnc_buttonAbort.sqf";
                ALIVE_RECOMPILE;
            };
            class lists {
                description = "Named lists of what players may have, and the one set of rules the FOB, tablet and hub read them by";
                file = "\x\alive\addons\main\fnc_lists.sqf";
                ALIVE_RECOMPILE;
            };
            class mapPins {
                description = "The map label layer: names of ALiVE markers placed clear of each other";
                file = "\x\alive\addons\main\fnc_mapPins.sqf";
                ALIVE_RECOMPILE;
            };
            class mapPinsLayout {
                description = "Where each adopted marker name goes on one map";
                file = "\x\alive\addons\main\fnc_mapPinsLayout.sqf";
                ALIVE_RECOMPILE;
            };
            class mapPinsDraw {
                description = "Draw handler for the map label layer";
                file = "\x\alive\addons\main\fnc_mapPinsDraw.sqf";
                ALIVE_RECOMPILE;
            };
            class aliveInit {
                description = "ALiVE init function";
                file = "\x\alive\addons\main\fnc_aliveInit.sqf";
                ALIVE_RECOMPILE;
            };
            class Nuke {
                description = "Fires a Nuke at given position";
                file = "\x\alive\addons\main\fnc_Nuke.sqf";
                ALIVE_RECOMPILE;
            };
            class isModuleSynced {
                description = "Checks if modules are synced";
                file = "\x\alive\addons\main\fnc_isModuleSynced.sqf";
                ALIVE_RECOMPILE;
            };
            class isModuleAvailable {
                description = "Checks if modules are available";
                file = "\x\alive\addons\main\fnc_isModuleAvailable.sqf";
                ALIVE_RECOMPILE;
            };
            class siteWho {
                description = "Who may act on a player site (FOB, Logistics hub, rally point): the shared Who Can check";
                file = "\x\alive\addons\main\fnc_siteWho.sqf";
                ALIVE_RECOMPILE;
            };
            class siteClock {
                description = "The clock every player site that goes down shares (FOB, Logistics hub, rally point), its map markers and notifications";
                file = "\x\alive\addons\main\fnc_siteClock.sqf";
                ALIVE_RECOMPILE;
            };
            class siteWhoDialog {
                description = "The Permissions window every player site shares (FOB, Logistics hub)";
                file = "\x\alive\addons\main\fnc_siteWhoDialog.sqf";
                ALIVE_RECOMPILE;
            };
            class playerHasAccessRole {
                description = "Shared rank, slot and condition gate for the player modules";
                file = "\x\alive\addons\main\fnc_playerHasAccessRole.sqf";
                ALIVE_RECOMPILE;
            };
            class groupHasRadio {
                description = "Whether a group has a working radio (#1189)";
                file = "\x\alive\addons\main\fnc_groupHasRadio.sqf";
                ALIVE_RECOMPILE;
            };
            class playerHasAccessItems {
                description = "Shared access-item gate for the player tablet/menu modules";
                file = "\x\alive\addons\main\fnc_playerHasAccessItems.sqf";
                ALIVE_RECOMPILE;
            };
            class versioning {
                description = "Warns or kicks players on version mismatch";
                file = "\x\alive\addons\main\fnc_versioning.sqf";
                ALIVE_RECOMPILE;
            };
            class modConflicts {
                description = "Finds mods that interfere with ALiVE, reports them and keeps ALiVE's AI out of them";
                file = "\x\alive\addons\main\fnc_modConflicts.sqf";
                ALIVE_RECOMPILE;
            };
            class AIConcealment {
                description = "How easily soldiers are noticed in grass and bushes";
                file = "\x\alive\addons\main\fnc_AIConcealment.sqf";
                ALIVE_RECOMPILE;
            };
            class lambs {
                description = "Integrate setting: LAMBS Danger fights ALiVE's ground groups under ALiVE's orders";
                file = "\x\alive\addons\main\fnc_lambs.sqf";
                ALIVE_RECOMPILE;
            };
            class lambsRemote {
                description = "Integrate setting: the calls between a group's owner and the server, checked against their sender";
                file = "\x\alive\addons\main\fnc_lambsRemote.sqf";
                ALIVE_RECOMPILE;
            };
            class isModuleInitialised {
                description = "Checks if given modules are initialised";
                file = "\x\alive\addons\main\fnc_isModuleInitialised.sqf";
                ALIVE_RECOMPILE;
            };
            class normalizeFlexiMenuActions {
                description = "Converts CBA flexiMenu code-block actions to string form required by buttonSetAction";
                file = "\x\alive\addons\main\fnc_normalizeFlexiMenuActions.sqf";
                ALIVE_RECOMPILE;
            };
            class spawnObjectiveObjects {
                description = "Parses the objectiveObjects setVariable string from a module logic and spawns the picked classes around the supplied center (#875 shared helper)";
                file = "\x\alive\addons\main\fnc_spawnObjectiveObjects.sqf";
                ALIVE_RECOMPILE;
            };
            class registerForceUpright {
                description = "Tags an entity for force-upright orientation and records its position-grid key for re-application after ALiVE virtualisation cycles";
                file = "\x\alive\addons\main\fnc_registerForceUpright.sqf";
                ALIVE_RECOMPILE;
            };
            class neighbourAwareSearchCap {
                description = "Returns a search-radius ceiling capped at half-distance to the nearest sibling ALiVE placement-class module logic, clamped to [floor, ceiling]";
                file = "\x\alive\addons\main\fnc_neighbourAwareSearchCap.sqf";
                ALIVE_RECOMPILE;
            };
            class pauseModule {
                description = "Pauses given module(s)";
                file = "\x\alive\addons\main\fnc_pauseModule.sqf";
                ALIVE_RECOMPILE;
            };
            class unPauseModule {
                description = "activates given module(s) after pausing";
                file = "\x\alive\addons\main\fnc_unPauseModule.sqf";
                ALIVE_RECOMPILE;
            };
            class pauseModulesAuto {
                description = "Adds EHs to pause all main modules if no players are on server";
                file = "\x\alive\addons\main\fnc_pauseModulesAuto.sqf";
                ALIVE_RECOMPILE;
            };
            class ZEUSinit {
                description = "Initialises Zeus for ALiVE";
                file = "\x\alive\addons\main\fnc_ZEUSinit.sqf";
                ALIVE_RECOMPILE;
            };
            class mainTablet {
                description = "ALiVE Main Tablet";
                file = "\x\alive\addons\main\fnc_mainTablet.sqf";
                ALIVE_RECOMPILE;
            };
            class AI_Distributor {
                description = "Distributes AI to all headless clients";
                file = "\x\alive\addons\main\fnc_AI_Distributor.sqf";
                ALIVE_RECOMPILE;
            };
            class staticDataHandler {
                description = "Serializes loading of staticData";
                file = "\x\alive\addons\main\fnc_staticDataHandler.sqf";
                ALIVE_RECOMPILE;
            };
            class edenValidateOpcomFactions {
                description = "3DEN editor-time validator: warns when OPCOM factions aren't provided by synced placement modules";
                file = "\x\alive\addons\main\fnc_edenValidateOpcomFactions.sqf";
                preInit = 1;
                ALIVE_RECOMPILE;
            };
            class edenValidateFactionCompilerSync {
                description = "3DEN editor-time validator: warns when sys_factioncompiler categories have vehicles synced directly instead of crew";
                file = "\x\alive\addons\main\fnc_edenValidateFactionCompilerSync.sqf";
                preInit = 1;
                ALIVE_RECOMPILE;
            };
            class edenArtilleryDependencyCheck {
                description = "3DEN editor-time advisory: warns when Military AI Commander Artillery is placed with no source of artillery batteries";
                file = "\x\alive\addons\main\fnc_edenArtilleryDependencyCheck.sqf";
                preInit = 1;
                ALIVE_RECOMPILE;
            };
            class getVehicleBoundingBox {
                description = "Returns cached [length, width, height] bbox dimensions for a vehicle classname";
                file = "\x\alive\addons\main\fnc_getVehicleBoundingBox.sqf";
                ALIVE_RECOMPILE;
            };
            class findVehicleSpawnPosition {
                description = "Unified vehicle spawn-position validator with bbox-aware footprint check + side-of-road placement";
                file = "\x\alive\addons\main\fnc_findVehicleSpawnPosition.sqf";
                ALIVE_RECOMPILE;
            };
            class claimGround {
                description = "Claim a placed vehicle's ground while the placement modules place";
                file = "\x\alive\addons\main\fnc_claimGround.sqf";
                ALIVE_RECOMPILE;
            };
            class heliGunnersArm {
                description = "Let an AI helicopter's door gunners fire back while its pilot flies on";
                file = "\x\alive\addons\main\fnc_heliGunnersArm.sqf";
                ALIVE_RECOMPILE;
            };
            class findCompositionSpawnPosition {
                description = "Unified composition spawn-position validator (envelope-aware footprint + airfield exclusion + mode bundles for camps / FieldHQ / civilian / roadblock)";
                file = "\x\alive\addons\main\fnc_findCompositionSpawnPosition.sqf";
                ALIVE_RECOMPILE;
            };
            class findBatterySpawnPosition {
                description = "Finds one clear spot for a gun in a battery, spread from the guns already placed - one wide validator search in place of the thirty six narrow ring searches each placement module had grown its own copy of";
                file = "\x\alive\addons\main\fnc_findBatterySpawnPosition.sqf";
                ALIVE_RECOMPILE;
            };
            class getCompositionRadius {
                description = "Returns cached composition diameter in metres - walks CfgGroups>Empty config, doubles max-from-origin object distance, adds 5m buffer";
                file = "\x\alive\addons\main\fnc_getCompositionRadius.sqf";
                ALIVE_RECOMPILE;
            };
            class activateReserve {
                description = "Reserve-pool activation tick (one cluster per call) - shared across mil_placement / civ_placement / mil_placement_custom / civ_placement_custom via the cluster's reserveModuleClass hash entry";
                file = "\x\alive\addons\main\fnc_activateReserve.sqf";
                ALIVE_RECOMPILE;
            };
            class reserveWatch {
                description = "Starts the reserve-activation watcher for a placement module's objectives and lists them for saving";
                file = "\x\alive\addons\main\fnc_reserveWatch.sqf";
                ALIVE_RECOMPILE;
            };
            class reservePersist {
                description = "Saves the placement modules' unwoken reserves and brings them back on a persistent load";
                file = "\x\alive\addons\main\fnc_reservePersist.sqf";
                ALIVE_RECOMPILE;
            };
            class tabletBox {
                description = "Returns [x,y,w,h] of the screen box every ALiVE tablet is drawn in, so script-positioned artwork matches the GUI_GRID layout the controls use";
                file = "\x\alive\addons\main\fnc_tabletBox.sqf";
                ALIVE_RECOMPILE;
            };
            class tabletFrameBox {
                description = "Returns [x,y,w,h] of the box the tablet artwork is drawn in, the 1160-wide frame or the wide Modern one";
                file = "\x\alive\addons\main\fnc_tabletFrameBox.sqf";
                ALIVE_RECOMPILE;
            };
            class tabletEra {
                description = "Which tablet artwork this player sees: the player's Addon Options choice, the mission's, or by terrain and soldier";
                file = "\x\alive\addons\main\fnc_tabletEra.sqf";
                ALIVE_RECOMPILE;
            };
            class tabletOpen {
                description = "Opens an ALiVE tablet dialog in the player's era: frame artwork, key fonts and the wide Modern stretch";
                file = "\x\alive\addons\main\fnc_tabletOpen.sqf";
                ALIVE_RECOMPILE;
            };
            class getAirfieldGeometry {
                description = "Returns runway and taxiway segments around a position (mil_ato attrs + ALiVE_runway tags + BI substring matches)";
                file = "\x\alive\addons\main\fnc_getAirfieldGeometry.sqf";
                ALIVE_RECOMPILE;
            };
            class getRunwayCentreline {
                description = "Derives a usable runway centreline near a position for terrains with no ILS config data";
                file = "\x\alive\addons\main\fnc_getRunwayCentreline.sqf";
                ALIVE_RECOMPILE;
            };
            class buildAirsideCache {
                description = "Reduces every airfield on the terrain to cached bounding circles and capsules once at mission start, so airside tests later cost no engine query";
                file = "\x\alive\addons\main\fnc_buildAirsideCache.sqf";
                ALIVE_RECOMPILE;
            };
            class diagnostics {
                description = "Starts the development-build diagnostics on the server: a snapshot every 30 s and the event ring, for the War Room";
                file = "\x\alive\addons\main\fnc_diagnostics.sqf";
                ALIVE_RECOMPILE;
            };
            class diagEvent {
                description = "Records one diagnostics event for the War Room in a development build";
                file = "\x\alive\addons\main\fnc_diagEvent.sqf";
                ALIVE_RECOMPILE;
            };
            class reportsForWarRoom {
                description = "Every SPOTREP, SITREP and PATROLREP filed, from the server's stores, as plain rows for the War Room's live map";
                file = "\x\alive\addons\main\fnc_reportsForWarRoom.sqf";
                ALIVE_RECOMPILE;
            };
            class isAirside {
                description = "True when a position is on airfield surface ground movement should keep off: runway, approach strips, taxiway or parking. Hot path, cached arithmetic only";
                file = "\x\alive\addons\main\fnc_isAirside.sqf";
                ALIVE_RECOMPILE;
            };
            class airsideClear {
                description = "Moves a position off airfield surface by the shortest push that clears it, or returns it unchanged when it cannot";
                file = "\x\alive\addons\main\fnc_airsideClear.sqf";
                ALIVE_RECOMPILE;
            };
            class airsideLegBypass {
                description = "Returns intermediate positions routing a straight leg around airfield surface, or empty when the leg is already clear";
                file = "\x\alive\addons\main\fnc_airsideLegBypass.sqf";
                ALIVE_RECOMPILE;
            };
            class isAirfieldPosition {
                description = "True when a position is a recognised airfield for a given airframe: on or beside a runway, or on a helipad for rotary and VTOL";
                file = "\x\alive\addons\main\fnc_isAirfieldPosition.sqf";
                ALIVE_RECOMPILE;
            };
            class findRunwayClear {
                description = "Returns input position unchanged when clear of runway/taxiway segments by `_clearance`m beyond halfWidth, or a perpendicular-nudged position otherwise. One-shot waypoint / unit-sweep helper";
                file = "\x\alive\addons\main\fnc_findRunwayClear.sqf";
                ALIVE_RECOMPILE;
            };
            class listFactionAAUnits {
                description = "Feeder for ALiVE_AAUnitChoiceMulti - returns AA-shape CfgVehicles classes for a faction as 6-tuples [class, display, side, role, category, source]";
                file = "\x\alive\addons\main\fnc_listFactionAAUnits.sqf";
                ALIVE_RECOMPILE;
            };
            class edenAAUnitChoiceLoad {
                description = "Eden attributeLoad handler for ALiVE_AAUnitChoiceMulti (faction-aware AA unit multi-select listbox + Role filter + override field)";
                file = "\x\alive\addons\main\fnc_edenAAUnitChoiceLoad.sqf";
                ALIVE_RECOMPILE;
            };
            class edenAAUnitChoiceSave {
                description = "Eden attributeSave handler for ALiVE_AAUnitChoiceMulti";
                file = "\x\alive\addons\main\fnc_edenAAUnitChoiceSave.sqf";
                ALIVE_RECOMPILE;
            };
            class findAirSpawnPosition {
                description = "Unified air-unit spawn-position validator: helipad/hangar/apron/field cascade, runway+taxiway exclusion, door verification";
                file = "\x\alive\addons\main\fnc_findAirSpawnPosition.sqf";
                ALIVE_RECOMPILE;
            };
            class menuKeys {
                description = "Every key bound to an ALiVE action, modifiers included, for the menu system";
                file = "\x\alive\addons\main\fnc_menuKeys.sqf";
                ALIVE_RECOMPILE;
            };
            class anyPlayerCanSee {
                description = "True if any alive player within range can see the target (view-cone + LoS) - deferral gate for visible-state changes";
                file = "\x\alive\addons\main\fnc_anyPlayerCanSee.sqf";
                ALIVE_RECOMPILE;
            };
            class isHeldObjective {
                description = "Checks for a friendly or allied group and fewer than three hostile groups in the objective radius using group profiles. Requires TACOM reserve status by default.";
                file = "\x\alive\addons\main\fnc_isHeldObjective.sqf";
                ALIVE_RECOMPILE;
            };
            class listFactionVehicleClasses {
                description = "Feeder for ALiVE_FactionStaticDataChoice - returns kind-filtered CfgVehicles classes per faction";
                file = "\x\alive\addons\main\fnc_listFactionVehicleClasses.sqf";
                ALIVE_RECOMPILE;
            };
            class edenFactionStaticDataLoad {
                description = "Eden attributeLoad handler for ALiVE_FactionStaticDataChoice (multi-select listbox + override field)";
                file = "\x\alive\addons\main\fnc_edenFactionStaticDataLoad.sqf";
                ALIVE_RECOMPILE;
            };
            class edenFactionStaticDataSave {
                description = "Eden attributeSave handler for ALiVE_FactionStaticDataChoice";
                file = "\x\alive\addons\main\fnc_edenFactionStaticDataSave.sqf";
                ALIVE_RECOMPILE;
            };
            class resolvePreferredGarrisonPositions {
                description = "Garrison resolver: parses canonical Class=index,index string into a hash of preferred building positions";
                file = "\x\alive\addons\main\fnc_resolvePreferredGarrisonPositions.sqf";
                ALIVE_RECOMPILE;
            };
            class resolveFactionStaticChoice {
                description = "Module-init resolver: parses canonical FACTION=class string and merges into target static-data registry hash";
                file = "\x\alive\addons\main\fnc_resolveFactionStaticChoice.sqf";
                ALIVE_RECOMPILE;
            };
            class edenTaskTypeChoiceLoad {
                description = "Eden attributeLoad handler for ALiVE_TaskTypeChoice (flat-list task-type multi-select with override field)";
                file = "\x\alive\addons\main\fnc_edenTaskTypeChoiceLoad.sqf";
                ALIVE_RECOMPILE;
            };
            class edenTaskTypeChoiceSave {
                description = "Eden attributeSave handler for ALiVE_TaskTypeChoice";
                file = "\x\alive\addons\main\fnc_edenTaskTypeChoiceSave.sqf";
                ALIVE_RECOMPILE;
            };
            class resolveTaskTypeChoice {
                description = "Module-init resolver for flat-list task-type registries (e.g. ALIVE_autoGeneratedTasks)";
                file = "\x\alive\addons\main\fnc_resolveTaskTypeChoice.sqf";
                ALIVE_RECOMPILE;
            };
            class listFactionCompositions {
                description = "Feeder for ALiVE_CompositionChoice - returns [class, displayName] pairs for compositions valid for a given faction";
                file = "\x\alive\addons\main\fnc_listFactionCompositions.sqf";
                ALIVE_RECOMPILE;
            };
            class edenCompositionChoiceLoad {
                description = "Eden attributeLoad handler for ALiVE_CompositionChoice (faction-aware composition multi-select listbox + override field)";
                file = "\x\alive\addons\main\fnc_edenCompositionChoiceLoad.sqf";
                ALIVE_RECOMPILE;
            };
            class edenCompositionChoiceSave {
                description = "Eden attributeSave handler for ALiVE_CompositionChoice";
                file = "\x\alive\addons\main\fnc_edenCompositionChoiceSave.sqf";
                ALIVE_RECOMPILE;
            };
            class edenFilteredMultiSelectLoad {
                description = "Eden attributeLoad handler for ALiVE_FilteredMultiSelect_Base derivatives (single-axis filtered listbox + override edit, consolidated structured-format storage)";
                file = "\x\alive\addons\main\fnc_edenFilteredMultiSelectLoad.sqf";
                ALIVE_RECOMPILE;
            };
            class edenFilteredMultiSelectSave {
                description = "Eden attributeSave handler for ALiVE_FilteredMultiSelect_Base derivatives";
                file = "\x\alive\addons\main\fnc_edenFilteredMultiSelectSave.sqf";
                ALIVE_RECOMPILE;
            };
            class edenFactionTierChoiceLoad {
                description = "Eden attributeLoad handler for ALiVE_FactionTierChoice (swap-selection per-tier picker - all factions visible, filter cycles which tier's ticks display)";
                file = "\x\alive\addons\main\fnc_edenFactionTierChoiceLoad.sqf";
                ALIVE_RECOMPILE;
            };
            class edenFactionTierChoiceSave {
                description = "Eden attributeSave handler for ALiVE_FactionTierChoice";
                file = "\x\alive\addons\main\fnc_edenFactionTierChoiceSave.sqf";
                ALIVE_RECOMPILE;
            };
        };
    };
};
