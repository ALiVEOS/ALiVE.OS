#include "\x\alive\addons\mil_c2istar\script_component.hpp"
SCRIPT(C2TabletEventToClient);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_C2TabletEventToClient
Description:

Transfers event from server module to client instance

Parameters:
Array - event hash

Returns:

See Also:

Author:
ARJay
Jman

Peer Reviewed:
nil
---------------------------------------------------------------------------- */

// A reply can reach a player whose C2ISTAR module hasn't started yet (just joined, or a reply to everyone sent while
// it was still loading): ALIVE_mil_c2istar was undefined and the reply threw. It waits up to 30 seconds for the
// module, as remoteExec runs it where it may wait, and is dropped with one line in the RPT if the module never comes
if (isNil QMOD(MIL_C2ISTAR) && {canSuspend}) then {
    private _until = diag_tickTime + 30;
    waitUntil { sleep 0.5; !isNil QMOD(MIL_C2ISTAR) || {diag_tickTime > _until} };
};
if (isNil QMOD(MIL_C2ISTAR)) exitWith {
    ["C2ISTAR - a tablet reply reached this machine before its C2ISTAR module started, so it was dropped"] call ALiVE_fnc_dump;
};

[MOD(MIL_C2ISTAR),"handleServerResponse",_this] call ALIVE_fnc_C2ISTAR;
