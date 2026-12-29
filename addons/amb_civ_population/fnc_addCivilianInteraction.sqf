/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_addCivilianInteraction
Description:
    Adds the ALiVE civilian interaction action to a unit. For civilians without
    AdvCiv active, attaches a standalone Interact action linked to the
    ALiVE_civInteractHandler. If the unit already has AdvCiv enabled, no action
    is added here as the Interact option is provided within the AdvCiv order menu.
Parameters:
    _this select 0: OBJECT - The civilian unit to add the interaction to
Returns:
    Nil
See Also:
    ALIVE_fnc_advciv_orderMenu
Author:
    Jman (advanced civs)
Peer Reviewed:
    nil
---------------------------------------------------------------------------- */

params ["_unit"];

// Cheap synchronous rejects first -- no point spawning for a non-civ or blacklisted unit.
if (side _unit != CIVILIAN) exitWith {};
if (_unit getVariable ["ALiVE_advciv_blacklist", false]) exitWith {};
// An animal is a man to the engine and on the civilian side, so rabbits, goats and hens could be talked to. A mod's own
// animal may not come from the game's Animal class, so what it runs on is looked at too
if (_unit isKindOf "Animal" || {"animal" in toLower getText (configOf _unit >> "simulation")}) exitWith {};

// Idempotence (#959). This per-civilian clientInit is no longer the sole attach path: a
// client-side catch-all sweep in XEH_postInit also calls this to recover civilians whose
// clientInit raced the interaction handler or never fired on a dedicated client. The
// per-MACHINE "resolved" guard (addAction is local, so NEVER broadcast) lets both callers
// run without stacking duplicate actions. Cheap skip here avoids re-spawning for handled civs.
if (_unit getVariable ["ALiVE_civInteract_resolved", false]) exitWith {};

// The interaction handler (ALiVE_civInteractHandler) is built per-machine and only after
// the server's `waterItems` broadcast arrives (fnc_civInteract case "init"); it is never
// publicVariable'd. On a non-host / JIP client a civilian's one-shot clientInit can fire
// BEFORE the handler exists, so the old plain isNil gate silently dropped the addAction and
// non-host players got no interaction option (#937). Wait for the handler in a spawn (so the
// clientInit EH returns immediately), then attach the action -- mirrors the ACE branch.
[_unit] spawn {
    params ["_unit"];

    // Without a Civilian Population module the handler never comes, so there is nothing to wait for or to log. Looked at
    // once the mission runs, when every module is there; one a script makes later is covered by the catch-all sweep
    waitUntil { sleep 0.5; time > 0 || {isNull _unit} };
    if (isNil "ALiVE_civInteractHandler" && {isNil "ALiVE_CivInteract_Logic"} && {(entities "ALiVE_amb_civ_population") isEqualTo []}) exitWith {};

    private _waitStart = diag_tickTime;
    waitUntil {
        sleep 0.5;
        (!isNil "ALiVE_civInteractHandler") || {diag_tickTime - _waitStart > 120} || {isNull _unit} || {!alive _unit}
    };
    if (isNull _unit || {!alive _unit}) exitWith {};
    // Looked at again after the wait: an outbreak zombie made from a civilian class can still read as a civilian when
    // he is made, and joins his own side a moment later. He was offered as someone to talk to
    if (side _unit != CIVILIAN || {_unit getVariable ["ALiVE_zombie", false]}) exitWith {};
    if (isNil "ALiVE_civInteractHandler") exitWith {
        // Handler never arrived inside the 120 s window. On a dedicated client the module
        // handler can build minutes in (~228 s in the #959 repro), so this fires for civil-
        // ians present early. The catch-all PFH re-attempts them once the handler exists;
        // log so the miss is visible in the RPT instead of silently dropping the action.
        ["[Civ Interact] handler wait timed out for %1 -- catch-all will retry", _unit] call ALiVE_fnc_dump;
    };
    // Claim this civ atomically (no suspension between read and write) so a near-simultaneous
    // catch-all call for the same civ cannot stack a second action.
    if (_unit getVariable ["ALiVE_civInteract_resolved", false]) exitWith {};
    _unit setVariable ["ALiVE_civInteract_resolved", true];
    private _uiMode = missionNamespace getVariable ["ALiVE_amb_civ_population_UIMode", "AUTO"];
    private _hasAdvCiv = _unit getVariable ["ALiVE_advciv_active", false];

    // Match the range to ALiVE_advciv_orderMenuRange for visual consistency;
    // fall back to 4 m if AdvCiv hasn't set it (module not loaded).
    private _range = if (!isNil "ALiVE_advciv_orderMenuRange") then {
        ALiVE_advciv_orderMenuRange
    } else {
        4
    };
    // Not while the player drags or carries a body with ACE, and not on a civilian who is
    // unconscious (ACE or vanilla): a carried unconscious civilian otherwise showed the action (#1025).
    // And only on the civilian under the crosshair: cursorObject is the first thing the view line hits, so a
    // civilian behind a wall or a closed door no longer offers the action through it (A. Ares, 22 Oct). Last, and
    // lazy, so it only runs once the cheaper checks have passed.
    private _cond = format ["alive _target && !(_target getVariable ['ALiVE_advciv_blacklist', false]) && _this distance _target < %1 && !(_this getVariable ['ace_dragging_isDragging', false]) && !(_this getVariable ['ace_dragging_isCarrying', false]) && !(_target getVariable ['ACE_isUnconscious', false]) && lifeState _target != 'INCAPACITATED' && {cursorObject isEqualTo _target}", _range];

    switch (_uiMode) do {

        // CLASSIC: preserve the pre-Phase-5 behaviour. Non-AdvCiv civilians
        // get a standalone "Interact" addAction; AdvCiv civilians get the
        // Interact option embedded in fnc_advciv_orderMenu's sprawl.
        case "CLASSIC": {
            if (!_hasAdvCiv) then {
                _unit addAction [
                    ("Interact") call ALiVE_fnc_actionTitle,
                    {[ALiVE_civInteractHandler, "openMenu", _this select 0] call ALiVE_fnc_civInteract},
                    "",
                    50,
                    true,
                    false,
                    "",
                    _cond,
                    _range
                ];
            };
        };

        // AUTO / DIALOG / ACE: add a single "Talk to Civilian" entry
        // regardless of AdvCiv state. This replaces the ~15-item scroll-
        // wheel sprawl from fnc_advciv_orderMenu + fnc_addCivilianActions
        // (both early-exit in non-CLASSIC modes) with one discoverable
        // entry point that opens the dialog.
        //   Skip the addAction only when UIMode is ACE (force ACE-only
        //   UX). AUTO keeps BOTH the addAction and the ACE branch
        //   available so players have a scroll-wheel fallback when the
        //   ACE interact menu is awkward to hold on a moving civilian.
        default {
            if (_uiMode != "ACE") then {
                _unit addAction [
                    ("Talk to Civilian") call ALiVE_fnc_actionTitle,
                    {[ALiVE_civInteractHandler, "openMenu", _this select 0] call ALiVE_fnc_civInteract},
                    "",
                    50,
                    true,
                    false,
                    "",
                    _cond,
                    _range
                ];
            };
        };
    };
};
