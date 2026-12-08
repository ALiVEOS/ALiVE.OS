#include "script_component.hpp"

// _id = [] spawn ALIVE_fnc_markerInit;
// Map Markers And Drawings Too (#1203): once the Require ALiVE module is up, each player's map hides the plain
// map markers and drawings other players place, when the mission asks for it
if (hasInterface) then {
    [] spawn {
        private _until = diag_tickTime + 120;
        waitUntil { sleep 1; (!isNil QMOD(require) && {!isNull player}) || {diag_tickTime > _until} };
        if (isNil QMOD(require)) exitWith {};
        [objNull, "vanillaInit"] call ALIVE_fnc_marker;
    };
};
