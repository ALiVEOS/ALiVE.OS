#include "script_component.hpp"

LOG(MSG_INIT);

// Fieldworks (#22): a mission maker's trenches, rectangle markers named ALiVE_trench_line_<anything>, dug at the start
// in any mission, with or without an AI Commander. The obstacle belt and floor grass are the first AI Commander's,
// or wire and cut grass with none. Dug again from the markers at every start, so a save needs nothing for them
if (isServer) then {
    [] spawn {
        waitUntil { sleep 1; time > 10 };
        if ((allMapMarkers findIf { ((toLower _x) find "alive_trench_line_") == 0 }) < 0) exitWith {};
        waitUntil { sleep 1; !isNil "ALiVE_fnc_OPCOMtrenches" };
        private _m = (entities "ALiVE_mil_OPCOM") param [0, objNull];
        private _grass = true;
        private _belt = 1;
        if (!isNull _m) then {
            _grass = (toLower format ["%1", _m getVariable ["trenchFloorGrass", "cut"]]) != "overgrown";
            _belt = switch (toLower format ["%1", _m getVariable ["trenchBelt", "wire"]]) do { case "none": { 0 }; case "hedgehogs": { 2 }; default { 1 } };
        };
        [[_grass, _belt], "markers"] call ALiVE_fnc_OPCOMtrenches;
    };
};
