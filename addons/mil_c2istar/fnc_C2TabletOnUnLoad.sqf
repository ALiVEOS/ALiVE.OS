#include "\x\alive\addons\mil_c2istar\script_component.hpp"
SCRIPT(C2TabletOnUnLoad);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_C2TabletOnUnLoad
Description:

On unload of C2 tablet interface

Parameters:

Returns:

See Also:

Author:
ARJay
Jman

Peer Reviewed:
nil
---------------------------------------------------------------------------- */

[MOD(MIL_C2ISTAR),"tabletOnUnLoad"] call ALIVE_fnc_C2ISTAR;

// #1150 and takes them off again
if !(isNil "ALiVE_SYS_marker") then { [ALiVE_SYS_marker, "tabletClose"] call ALIVE_fnc_marker };
