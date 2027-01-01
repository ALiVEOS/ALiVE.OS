#include "\x\alive\addons\sup_multispawn\script_component.hpp"
SCRIPT(multispawn);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_multispawn
Description:
XXXXXXXXXX

Parameters:
Nil or Object - If Nil, return a new instance. If Object, reference an existing instance.
String - The selected function
Array - The selected parameters

Returns:
Any - The new instance or the result of the selected function and parameters

Attributes:
Boolean - debug - Debug enabled
Boolean - enabled - Enabled or disable module

Parameters:
none

The popup menu will change to show status as functions are enabled and disabled.

Examples:
(begin example)
Create instance by placing editor module and specifiying name myModule
(end)

See Also:
- <ALIVE_fnc_multispawnInit>
- <ALIVE_fnc_multispawnMenuDef>

Author:
WobbleyHeadedBob, Highhead
Jman

Peer reviewed:
nil
---------------------------------------------------------------------------- */

#define SUPERCLASS ALIVE_fnc_baseClassHash
#define MAINCLASS ALiVE_fnc_Multispawn

private ["_logic","_operation","_args","_result"];

PARAMS_1(_logic);
DEFAULT_PARAM(1,_operation,"");
DEFAULT_PARAM(2,_args,[]);

//Listener for special purposes
if (!isnil QMOD(SUP_MULTISPAWN) && {MOD(SUP_MULTISPAWN) getvariable [QGVAR(LISTENER),false]}) then {
    _blackOps = ["selectVehicle"];

    if !(_operation in _blackOps) then {
        _check = "nothing"; if !(isnil "_args") then {_check = _args};

        ["op: %1 | args: %2",_operation,_check] call ALiVE_fnc_DumpR;
    };
};

switch(_operation) do {
        case "create": {
                if (isServer) then {

                    // Ensure only one module is used
                    if !(isNil QUOTE(ADDON)) then {
                        _logic = ADDON;
                        ERROR_WITH_TITLE(str _logic, localize "STR_ALIVE_MULTISPAWN_ERROR1");
                    } else {
                        _logic = (createGroup sideLogic) createUnit [QUOTE(ADDON), [0,0], [], 0, "NONE"];
                        ADDON = _logic;
                    };

                    //Push to clients
                    PublicVariable QUOTE(ADDON);
                };

                TRACE_1("Waiting for object to be ready",true);

                waituntil {!isnil QUOTE(ADDON)};

                TRACE_1("Creating class on all localities",true);

                // initialise module game logic on all localities
                ADDON setVariable ["super", SUPERCLASS];
                ADDON setVariable ["class", MAINCLASS];

                _result = ADDON;
        };
        case "init": {
                /*
                MODEL - no visual just reference data
                - server side object only
                - enabled/disabled
                */

                // Ensure only one module is used
                if (isServer && !(isNil "ALIVE_SUP_multispawn")) exitWith {
                        ERROR_WITH_TITLE(str _logic, localize "STR_ALIVE_multispawn_ERROR1");
                };

                //Only one init per instance is allowed
                if !(isnil {_logic getVariable "initGlobal"}) exitwith {["SUP MULTISPAWN - Only one init process per instance allowed! Exiting..."] call ALiVE_fnc_dump};

                //Start init
                _logic setVariable ["initGlobal", false];

                if (isServer) then {
                        // if server, initialise module game logic
                        _logic setVariable ["super",SUPERCLASS];
                        _logic setVariable ["class",ALIVE_FNC_MULTISPAWN];

                        MOD(SUP_MULTISPAWN) = _logic;

                        GVAR(DEBUG) = (_logic getvariable ["debug","false"]) =="true";
                        GVAR(MULTISPAWN_TYPE) = _logic getvariable ["spawntype","forwardspawn"];
                        GVAR(RESPAWN_WITH_GEAR) = (_logic getvariable ["respawnWithGear","true"]) == "true";

                        // Create Store
                        GVAR(STORE) = [] call ALIVE_fnc_hashCreate;

                        private _sideMarkers = createHashMap;
                        {
                            _id = _x;

                            if !(getNumber((_id call ALiVE_fnc_configGetFactionClass) >> "side") > 3) then {

                                // The side's respawn marker, one made at the module if the mission has none. Looked up once
                                // for each side, as there can be over 1,600 factions.
                                private _factionSide = _id call ALiVE_fnc_factionSide;
                                private _respawnMarker = _sideMarkers getOrDefault [str _factionSide, ""];
                                if (_respawnMarker == "") then {
                                    _respawnMarker = [_logic, "respawnMarker", _factionSide] call MAINCLASS;
                                    if (_respawnMarker == "") then {
                                        _respawnMarker = format ["Respawn_%1", _factionSide];
                                        createMarker [_respawnMarker, getposATL _logic];
                                    };
                                    _sideMarkers set [str _factionSide, _respawnMarker];
                                };

                                // Create FactionHash
                                _factionData = [] call ALIVE_fnc_hashCreate;

                                //Set Defaults
                                [_factionData,QGVAR(RESPAWNPOSITION), getmarkerPos _respawnMarker] call ALiVE_fnc_HashSet;
                                [_factionData,QGVAR(MULTISPAWN_TYPE),_logic getvariable ["spawntype","forwardspawn"]] call ALiVE_fnc_HashSet;
                                [_factionData,QGVAR(RESPAWN_WITH_GEAR), (_logic getvariable ["respawnWithGear","false"]) == "true"] call ALiVE_fnc_HashSet;
                                // The box is read as a number of seconds: compiling it as code threw on a typo
                                // and let anything that wasn't a number through. Anything else keeps 60.
                                private _timeoutText = _logic getvariable ["timeout","60"];
                                private _timeoutValue = if (_timeoutText isEqualType 0) then {_timeoutText} else {
                                    private _chars = toArray ((_timeoutText splitString " ") joinString "");
                                    if (count _chars > 0 && {(_chars findIf {!(_x == 46 || {_x >= 48 && {_x <= 57}})}) < 0}) then {
                                        parseNumber _timeoutText
                                    } else {
                                        if (count _chars > 0) then {
                                            ["ALiVE_SUP_MULTISPAWN - Respawn Timeout ""%1"" isn't a number of seconds, so 60 is used.", _timeoutText] call ALiVE_fnc_Dump;
                                        };
                                        60
                                    };
                                };
                                [_factionData,QGVAR(TIMEOUT),_timeoutValue] call ALiVE_fnc_HashSet;
                                [_factionData,QGVAR(VEHICLETYPE), [MOD(SUP_MULTISPAWN),"selectDefaultVehicle",_id call ALiVE_fnc_factionSide] call ALiVE_fnc_Multispawn] call ALiVE_fnc_HashSet;

                                //Override vehicles from synchronised objects
                                {

                                    _vehicle = vehicle _x;

                                    if (faction _vehicle == _id) then {
                                        switch (GVAR(MULTISPAWN_TYPE)) do {
                                            case ("insertion") : {
                                                // Create / position insertion marker
                                                _m = (format["ALiVE_SUP_MULTISPAWN_INSERTION_%1",_id]);
                                                if !(_m call ALiVE_fnc_markerExists) then {_m = (format["ALiVE_SUP_MULTISPAWN_INSERTION_%1",_id]); createMarker [_m, getposATL _x]} else {_m setmarkerpos (getposASL (vehicle _x))};

                                                [_factionData,QGVAR(PLAYERQUEUE), []] call ALiVE_fnc_HashSet;
                                                [_factionData,QGVAR(INSERTING), false] call ALiVE_fnc_HashSet;
                                                [_factionData,QGVAR(INSERTION_TRANSPORT), nil] call ALiVE_fnc_HashSet;

                                                [_factionData,QGVAR(VEHICLETYPE), typeOf _vehicle] call ALiVE_fnc_HashSet;

                                                {deletevehicle _x} foreach (units group (driver _vehicle)); deletevehicle _vehicle;
                                            };
                                            case ("vehicle") : {
                                                // Any vehicle the faction's players can ride in: it was cars only, so a
                                                // synced tank, helicopter or boat was left out without a word. Static
                                                // weapons and parachutes are land and air vehicles to the engine, so
                                                // they're kept out, or a synced mortar could take the truck's place.
                                                if (({_vehicle isKindOf _x} count ["LandVehicle","Air","Ship"] > 0) && {({_vehicle isKindOf _x} count ["StaticWeapon","ParachuteBase"]) == 0}) exitwith {
                                                    call compile (format["ALiVE_SUP_MULTISPAWN_RESPAWNVEHICLE_%1 = _x",_id]);
                                                    Publicvariable (format["ALiVE_SUP_MULTISPAWN_RESPAWNVEHICLE_%1",_id]);

                                                    [_factionData,QGVAR(VEHICLETYPE), typeOf (vehicle _x)] call ALiVE_fnc_HashSet;
                                                };
                                            };
                                        };
                                     };
                                } foreach (synchronizedObjects _logic);

                                // once for every faction in the game, so only with Debug on: over 1,600 lines at each start
                                // with RHS and 3CB loaded (21 Nov)
                                if (GVAR(DEBUG)) then { _factionData call ALiVE_fnc_InspectHash };

                                [GVAR(STORE),_id,_factionData] call ALiVE_fnc_HashSet;
                            };
                        } foreach ([] call ALiVE_fnc_configGetFactions);

                        PublicVariable QGVAR(DEBUG);
                        PublicVariable QGVAR(MULTISPAWN_TYPE);
                        PublicVariable QGVAR(RESPAWN_WITH_GEAR);

                        PublicVariable QMOD(SUP_MULTISPAWN);
                        _logic setVariable ["init",true,true];
                } else {

                };

                // and wait for game logic to initialise
                // TODO merge into lazy evaluation
                waitUntil {!isNil QMOD(SUP_MULTISPAWN) && {MOD(SUP_MULTISPAWN) getVariable ["init",false]}};

                /*
                VIEW - purely visual
                - initialise menu
                - frequent check to modify menu and display status (ALIVE_fnc_multispawnsmenuDef)
                */

                //Initialise locals if client and not HC
                if(hasInterface) then {
                    Waituntil {!isnil QGVAR(MULTISPAWN_TYPE)};

                    private ["_respawn","_respawnFaction","_pos"];

                    waituntil {!isnull player};

                    // Set local respawn positions
                    _respawn = [_logic, "respawnMarker", side group player] call MAINCLASS;
                    _respawnFaction = format["ALiVE_SUP_MULTISPAWN_RESPAWN_%1",faction player];
                    _respawnGroup = format["ALiVE_SUP_MULTISPAWN_RESPAWNGROUP_%1",groupID (group player)];

                    // With none, a marker of ALiVE's own is made. Also when the side only has numbered ones
                    // (respawn_west_1) and this player's group or faction has its own place: that place is added,
                    // and the mission's marker stays where it is.
                    if (_respawn == "" || {
                        (_respawnGroup call ALiVE_fnc_markerExists || {_respawnFaction call ALiVE_fnc_markerExists})
                        && {([_logic, "respawnMarker", [side group player, true]] call MAINCLASS) == ""}
                    }) then {
                        _respawn = format ["Respawn_%1", side group player];
                        createMarkerLocal [_respawn, getposATL _logic];
                    };

                    // Defaults
                    if (_respawnGroup call ALiVE_fnc_markerExists) then {
                        _pos = (getmarkerPos _respawnGroup);

                        if (missionNamespace getVariable [QGVAR(DEBUG), false]) then {["ALiVE_SUP_MULTISPAWN - Using respawn point %2 at %1!",_pos,_respawnGroup] call ALiVE_fnc_Dump;};
                    } else {
                        if (_respawnFaction call ALiVE_fnc_markerExists) then {
                            _pos = (getmarkerPos _respawnFaction);

                            if (missionNamespace getVariable [QGVAR(DEBUG), false]) then {["ALiVE_SUP_MULTISPAWN - Using respawn point %2 at %1!",_pos,_respawnFaction] call ALiVE_fnc_Dump;};
                        } else {
                            _pos = getMarkerPos _respawn;

                            if (missionNamespace getVariable [QGVAR(DEBUG), false]) then {["ALiVE_SUP_MULTISPAWN - Using default respawn point %2 at %1!",_pos,_respawn] call ALiVE_fnc_Dump;};
                        };
                    };

                    // Apply Defaults
                    _respawn setmarkerPosLocal _pos;

                    // Apply Params
                    switch (GVAR(MULTISPAWN_TYPE)) do {

                        //Nothing
                        case ("none") : {};

                        //Initialise a local "killed"-EH
                        case ("forwardspawn") : {
                            //Not compatible with revive
                            if ([QMOD(SYS_REVIVE)] call ALiVE_fnc_isModuleAvailable) exitwith {["SUP MULTISPAWN - Revive is enabled, exiting Multispawn!"] call ALiVE_fnc_dump};

                            // A mission using the game's own respawn menu (the MenuPosition template): Forward Spawn used
                            // to put a second picker on a black screen straight after it, and ENTER moved the player off
                            // the spot they had chosen there. Now the squad mates, rally points and hubs go into that
                            // menu instead, beside the bases, mobile HQs and FOBs, and the player spawns where they pick.
                            private _templates = getMissionConfigValue [format ["respawnTemplates%1", side group player], getMissionConfigValue ["respawnTemplates", []]];
                            if (_templates isEqualType [] && {(_templates findIf {_x isEqualType "" && {_x == "MenuPosition"}}) >= 0}) exitwith {
                                ["SUP MULTISPAWN - The mission's respawn menu (MenuPosition) is in use: squad mates, rally points and hubs are added to it"] call ALiVE_fnc_dump;
                                [_logic, "menuPositions"] call MAINCLASS;

                                // Respawn with Gear, as in the other types (#1401). With MenuInventory the player picks a
                                // loadout in the menu, and that one counts.
                                if ((_templates findIf {_x isEqualType "" && {_x == "MenuInventory"}}) >= 0) exitwith {};

                                player addEventHandler ["KILLED", {
                                    if (!isnil "ALiVE_SYS_PLAYER_LOADOUT_DATA" && {GVAR(RESPAWN_WITH_GEAR)}) then {GVAR(PLAYERGEAR) = [objNull, [_this select 0]] call ALiVE_fnc_setGear};
                                }];

                                // Given back here and now, not in a spawned script: a mission that restores gear itself
                                // (onPlayerRespawn.sqf) runs after this and replaces it whole, where two scripts at once
                                // could mix the two. Used once, so a respawn without a death never brings back old gear.
                                player addEventHandler ["RESPAWN", {
                                    if (!isNil "ALiVE_SYS_PLAYER_LOADOUT_DATA" && {GVAR(RESPAWN_WITH_GEAR)} && {!isNil QGVAR(PLAYERGEAR)}) then {
                                        [objNull, [_this select 0, GVAR(PLAYERGEAR)]] call ALiVE_fnc_getGear;
                                    };
                                    GVAR(PLAYERGEAR) = nil;
                                }];
                            };

                            waituntil {!isnull player};

                            if (missionNamespace getVariable [QGVAR(DEBUG), false]) then {["SUP MULTISPAWN - Forward Spawn EH placed at %1...", time] call ALiVE_fnc_dump;};

                            player addEventHandler ["KILLED",{
                                if (!isnil "ALiVE_SYS_PLAYER_LOADOUT_DATA" && {GVAR(RESPAWN_WITH_GEAR)}) then {GVAR(PLAYERGEAR) = [objNull, [_this select 0]] call ALiVE_fnc_setGear};
                            }];

                            player addEventHandler ["RESPAWN", {
                                [] spawn {
                                    waituntil {!isnull player};

                                    if (!isNil "ALiVE_SYS_PLAYER_LOADOUT_DATA" && {GVAR(RESPAWN_WITH_GEAR)} && {!isNil QGVAR(PLAYERGEAR)}) then {_hdl = [objNull, [player,GVAR(PLAYERGEAR)]] spawn ALiVE_fnc_getGear};

                                    sleep 3;
                                    titleText ["", "PLAIN"];
                                };


                                [] spawn ALiVE_fnc_ForwardSpawn;
                            }];
                        };

                        case ("insertion") : {

                            waituntil {!isnull player};

                            if (missionNamespace getVariable [QGVAR(DEBUG), false]) then {["SUP MULTISPAWN - Insertion EH placed at %1...", time] call ALiVE_fnc_dump;};

                            player addEventHandler ["KILLED", {
                                if (!isnil "ALiVE_SYS_PLAYER_LOADOUT_DATA" && {GVAR(RESPAWN_WITH_GEAR)}) then {GVAR(PLAYERGEAR) = [objNull, [_this select 0]] call ALiVE_fnc_setGear};

                                [] spawn {
                                    waituntil {playerRespawnTime <= 3};

                                    titleText ["Respawning...", "BLACK OUT", 2];
                                };
                            }];

                            player addEventHandler ["RESPAWN", {
                                [] spawn {
                                    waituntil {!isnull player};

                                    if (!isNil "ALiVE_SYS_PLAYER_LOADOUT_DATA" && {GVAR(RESPAWN_WITH_GEAR)} && {!isNil QGVAR(PLAYERGEAR)}) then {_hdl = [objNull, [player,GVAR(PLAYERGEAR)]] spawn ALiVE_fnc_getGear};

                                    [[ALiVE_SUP_MULTISPAWN,"collect",player], "ALiVE_fnc_MultiSpawn", false, false] call BIS_fnc_MP;

                                    sleep 3;
                                    titleText ["", "PLAIN"];
                                };
                            }];

                            //Initial insertion, theoretically conflicts with SYS Player, TBD: make it an option to insert already on first start or only on respawn.
                            //[[ALiVE_SUP_MULTISPAWN,"collect",player], "ALiVE_fnc_MultiSpawn", false, false] call BIS_fnc_MP;
                        };

                        case ("vehicle") : {

                            private ["_respawnVehicle"];

                            waituntil {!isnull player};

                            _respawnVehicle = !isnil {call compile (format["ALiVE_SUP_MULTISPAWN_RESPAWNVEHICLE_%1",faction player])};

                            // Without its vehicle, say so once and put the handlers on all the same: Respawn with
                            // Gear lives in them, and each respawn looks for the vehicle again, so one named after
                            // this check still counts.
                            if !(!isnil "_respawnVehicle" && {_respawnVehicle}) then {
                                ["ALiVE_SUP_MULTISPAWN - Please place a vehicle with name ALiVE_SUP_MULTISPAWN_RESPAWNVEHICLE_%1... Defaulting to regular respawn point!",faction player] call ALiVE_fnc_DumpR;
                            } else {
                                if (missionNamespace getVariable [QGVAR(DEBUG), false]) then {["SUP MULTISPAWN - Vehicle EH placed at %1...", time] call ALiVE_fnc_dump;};
                            };

                            player addEventHandler ["KILLED", {
                                if (!isnil "ALiVE_SYS_PLAYER_LOADOUT_DATA" && {GVAR(RESPAWN_WITH_GEAR)}) then {GVAR(PLAYERGEAR) = [objNull, [_this select 0]] call ALiVE_fnc_setGear};

                                [] spawn {
                                    waituntil {playerRespawnTime <= 3};

                                    titleText ["Respawning...", "BLACK OUT", 2];
                                };
                            }];

                            player addEventHandler ["RESPAWN", {
                                [] spawn {
                                    waituntil {!isnull player};

                                    if (!isNil "ALiVE_SYS_PLAYER_LOADOUT_DATA" && {GVAR(RESPAWN_WITH_GEAR)} && {!isNil QGVAR(PLAYERGEAR)}) then {_hdl = [objNull, [player,GVAR(PLAYERGEAR)]] spawn ALiVE_fnc_getGear};

                                    if !(isnil {call compile (format["ALiVE_SUP_MULTISPAWN_RESPAWNVEHICLE_%1",faction player])}) then {
                                        _v = call compile format["ALiVE_SUP_MULTISPAWN_RESPAWNVEHICLE_%1",faction player];

                                        if !(alive _v) exitwith {["ALiVE_SUP_MULTISPAWN - No ALiVE_SUP_MULTISPAWN_RESPAWNVEHICLE_%1 available... Exiting!",faction player] call ALiVE_fnc_dump};
                                        // A passenger seat if one is free: a tank or an attack helicopter may have
                                        // none. Otherwise beside it, but only on dry ground, so nobody is put in
                                        // the air beside a flying one or in the sea beside a boat; there they stay
                                        // at the normal respawn point.
                                        if ((_v emptyPositions "Cargo") > 0) then {
                                            player moveInCargo _v;
                                        } else {
                                            // isTouchingGround can read false for a vehicle another machine owns,
                                            // as the respawn vehicle is on a dedicated server, so being under a
                                            // metre off the ground counts too.
                                            if ((isTouchingGround _v || {((getPos _v) select 2) < 1}) && {!(surfaceIsWater (getPosASL _v))}) then {
                                                player setPosATL ([getPosATL _v, 10] call CBA_fnc_RandPos);
                                            } else {
                                                if (missionNamespace getVariable [QGVAR(DEBUG), false]) then {["SUP MULTISPAWN - %1 has no free passenger seat and isn't on dry ground, so the player stays at the respawn point", typeOf _v] call ALiVE_fnc_dump};
                                            };
                                        };
                                    };

                                    sleep 3;
                                    titleText ["", "PLAIN"];
                                };
                            }];
                        };

                        case ("building") : {

                            private ["_respawnBuilding"];

                            waituntil {!isnull player};

                            private _buildingMarker = format["ALiVE_SUP_MULTISPAWN_RESPAWNBUILDING_%1",faction player];

                            // Without its marker there's no building to use, so say so once. The handlers still
                            // go on: Respawn with Gear lives in them, and each respawn looks for the marker again,
                            // so one a mission places or moves later is used. The old check tested the building
                            // for nil, and a lookup that finds nothing gives a null object, so it never fired.
                            if !(_buildingMarker call ALiVE_fnc_markerExists) then {
                                ["ALiVE_SUP_MULTISPAWN - Please place a ALiVE_SUP_MULTISPAWN_RESPAWNBUILDING_%1 marker near a building... Defaulting to regular respawn point!",faction player] call ALiVE_fnc_dumpR;
                            } else {
                                _respawnBuilding = nearestObject [getmarkerpos _buildingMarker, "Building"];
                                if (missionNamespace getVariable [QGVAR(DEBUG), false]) then {["SUP MULTISPAWN - Building EH placed at %1...", getposATL _respawnBuilding] call ALiVE_fnc_dump;};
                            };

                            player addEventHandler ["KILLED", {
                                if (!isnil "ALiVE_SYS_PLAYER_LOADOUT_DATA" && {GVAR(RESPAWN_WITH_GEAR)}) then {GVAR(PLAYERGEAR) = [objNull, [_this select 0]] call ALiVE_fnc_setGear};

                                [] spawn {
                                    waituntil {playerRespawnTime <= 4};

                                    titleText ["Respawning...", "BLACK OUT", 3];
                                };
                            }];

                            player addEventHandler ["RESPAWN", {
                                [] spawn {
                                    waituntil {!isnull player};

                                    if (!isNil "ALiVE_SYS_PLAYER_LOADOUT_DATA" && {GVAR(RESPAWN_WITH_GEAR)} && {!isNil QGVAR(PLAYERGEAR)}) then {_hdl = [objNull, [player,GVAR(PLAYERGEAR)]] spawn ALiVE_fnc_getGear};

                                    private _buildingMarker = format["ALiVE_SUP_MULTISPAWN_RESPAWNBUILDING_%1",faction player];
                                    _b = if (_buildingMarker call ALiVE_fnc_markerExists) then {nearestObject [getmarkerpos _buildingMarker, "Building"]} else {objNull};

                                    if (alive _b) then {
                                        _p = [_b] call ALIVE_fnc_getMaxBuildingPositions;

                                        if (_p >= 0) then {player setpos (_b buildingpos (floor random (_p + 1)))} else {player setPosATL ([getPosATL _b, 20] call CBA_fnc_RandPos)};
                                    } else {
                                        // A missing marker was reported once at the start; a marker with no building left
                                        // by it is worth a line each time.
                                        if (_buildingMarker call ALiVE_fnc_markerExists) then {
                                            ["ALiVE_SUP_MULTISPAWN - No ALiVE_SUP_MULTISPAWN_RESPAWNBUILDING_%1 available... Exiting!",faction player] call ALiVE_fnc_Dump;
                                        };
                                    };

                                    sleep 3;
                                    titleText ["", "PLAIN"];
                                };
                            }];
                        };

                        default {};
                    };
                };
        };

        // The respawn marker a side already has, or "" for none. "Respawn_GUER" and "Respawn_CIV" come first, for
        // missions made around ALiVE's old names, then the game's own respawn_guerrila and respawn_civilian, then
        // the first other one that starts as the side's do (respawn_west_1), as the game's respawn menu counts them.
        // [side, true] leaves those others out.
        case "respawnMarker": {
            _args = if (_args isEqualType []) then {_args} else {[_args]};
            _args params [["_side", sideUnknown], ["_ownNameOnly", false]];

            private _prefix = toLower format ["respawn_%1", _side];
            private _names = [_prefix];
            if (_side == resistance) then { _names pushBack "respawn_guerrila" };
            if (_side == civilian) then { _names pushBack "respawn_civilian" };

            private _markers = allMapMarkers select { (toLower _x) find _prefix == 0 };
            _markers sort true;

            _result = "";
            {
                private _name = _x;
                private _at = _markers findIf { (toLower _x) == _name };
                if (_at >= 0) exitWith { _result = _markers select _at };
            } forEach _names;

            if (_result == "" && {!_ownNameOnly} && {_markers isNotEqualTo []}) then { _result = _markers select 0 };
        };

        // The game's respawn menu, on a player's machine: each living squad mate, each rally point the player
        // may use and each working hub of their side is a place to respawn, for this player only. A squad mate
        // in a vehicle with a free seat puts the player in that seat (the game's own rule for a unit). Kept in
        // step every 3 s: the list is made again when someone joins, leaves or dies, a point or hub comes or
        // goes, or the player has respawned as a new unit. A Player FOB's respawn point is made by the FOB
        // itself, so FOB rally rows are left out here.
        case "menuPositions": {
            if (!hasInterface || {!isNil QGVAR(MENU_LOOP)}) exitWith {};
            GVAR(MENU_LOOP) = [] spawn {
                // a position added on a client before the mission has started isn't sent on
                waitUntil { sleep 1; !isNull player && {time > 0} };
                private _added = [];
                private _sig = [];
                while { true } do {
                    private _want = [];
                    {
                        if (alive _x && {_x != player}) then {
                            _want pushBack [_x, format [localize "STR_ALIVE_multispawn_POS_MATE", name _x]];
                        };
                    } forEach (units group player);
                    // rally points keep travel's rules: none while the player waits between trips, and none with
                    // enemies near it (the server's answer to the last check, as ALiVE's virtual groups count)
                    if (!isNil "ALiVE_fnc_rallyPoint" && {(missionNamespace getVariable ["ALiVE_rallyPoints", []]) isNotEqualTo []}) then {
                        ["menuCheck", [player]] remoteExecCall ["ALiVE_fnc_rallyPoint", 2];
                        private _waiting = (missionNamespace getVariable ["ALiVE_rallyNext_" + ([str player, getPlayerUID player] select (isPlayer player)), 0]) > time;
                        private _blocked = missionNamespace getVariable ["ALiVE_rallyMenuBlocked", []];
                        if (!_waiting) then {
                            {
                                _x params ["_name", "_posASL", "_obj", ["_fob", ""]];
                                if (_fob == "" && {!isNull _obj} && {!(_obj in _blocked)}) then {
                                    _want pushBack [_obj, format [localize "STR_ALIVE_multispawn_POS_RALLY", _name]];
                                };
                            } forEach (["list", [player]] call ALiVE_fnc_rallyPoint);
                        };
                    };
                    if (!isNil "ALIVE_fnc_hub" && {!isNil "ALiVE_hub_list"}) then {
                        private _side = ["unitSide", [player]] call ALIVE_fnc_hub;
                        {
                            (_x getVariable ["ALiVE_hub", []]) params [["_s", ""], ["_up", false]];
                            if (!isNull _x && {_up} && {_s == _side}) then {
                                _want pushBack [_x, format [localize "STR_ALIVE_multispawn_POS_HUB", ["label", [_x]] call ALIVE_fnc_hub]];
                            };
                        } forEach ALiVE_hub_list;
                    };
                    private _now = [player] + _want;
                    if (_now isNotEqualTo _sig) then {
                        _sig = _now;
                        // an id under 0 means the game already had that place for this player and added nothing
                        { if ((_x select 1) >= 0) then { _x call BIS_fnc_removeRespawnPosition } } forEach _added;
                        _added = _want apply { [player, _x select 0, _x select 1] call BIS_fnc_addRespawnPosition };
                    };
                    sleep 3;
                };
            };
        };

        case "selectDefaultVehicle": {
            if (isnil "_args") exitwith {};

            private ["_side"];

            _side = _args;

            {if ((_x call ALiVE_fnc_ClassSide) == _side) then {_result = _x}} foreach ["B_Heli_Transport_01_F","O_Heli_Light_02_F","I_Heli_Transport_02_F"];
        };

        case "convertStringToArray": {
            if !(isnil "_args") then {
                if(typeName _args == "STRING") then {
                    if !(_args == "") then {
                        _args = [_args, " ", ""] call CBA_fnc_replace;
                        _args = [_args, "[", ""] call CBA_fnc_replace;
                        _args = [_args, "]", ""] call CBA_fnc_replace;
                        _args = [_args, "'", ""] call CBA_fnc_replace;
                        _args = [_args, """", ""] call CBA_fnc_replace;
                        _args = [_args, ","] call CBA_fnc_split;

                        if(count _args > 0) then {
                            _result = _args;
                        };
                    } else {
                        _result = [];
                    };
                } else {
                    if(typeName _args == "ARRAY") then {
                        _result = _args;
                    };
                };
            };
        };

        case "loader": {
            if !(isServer) exitwith {};

            private ["_player","_transport","_timer"];

            _player = [_args] param [0, objNull, [objNull]];
            _factionData = [GVAR(STORE),faction _player] call ALiVE_fnc_HashGet;

            [[_logic,"disablePlayer",_player], "ALiVE_fnc_MultiSpawn", owner _player, false] call BIS_fnc_MP;

            sleep 2;
            // never left on the waiting screen: 5 minutes past the insertion wait and still not aboard, the player
            // is let go where he respawned
            private _giveUpAt = time + ([_factionData,QGVAR(TIMEOUT),60] call ALiVE_fnc_HashGet) + 300;
            waituntil {
                sleep 1;

                _transport = [_factionData,QGVAR(INSERTION_TRANSPORT)] call ALiVE_fnc_HashGet;
                if (time > _giveUpAt) exitWith {
                    ["ALiVE_SUP_MULTISPAWN - %1 waited too long for an insertion; let go where he respawned", name _player] call ALiVE_fnc_Dump;
                    true
                };

                // Player obvject must be existing and alive
                if (!isnil "_player" && {alive _player}) then {

                    // Update every 30 seconds
                    if (isnil "_timer" || {time - _timer > 30}) then {
                        ALiVE_SUP_MULTISPAWN_TXT_LISTENER = format["Time to liftoff: T %1 minutes!",floor((call compile(format["ALiVE_SUP_MULTISPAWN_COUNTDOWN_%1",faction _player]))/60)];
                        (owner _player) PublicVariableClient "ALiVE_SUP_MULTISPAWN_TXT_LISTENER";

                        _timer = time;
                    };
                    !isnil "_transport" && {_player in _transport};
                } else {
                    true;
                };
            };
            sleep 2;

            [[_logic,"enablePlayer",_player], "ALiVE_fnc_MultiSpawn", owner _player, false] call BIS_fnc_MP;
        };

        case "enablePlayer": {
            if !(hasInterface) exitwith {};

            private ["_player"];

            _player = [_args] param [0, objNull, [objNull]];

            if !(player == _player) exitwith {};

            _player enableSimulation true; _player hideObjectGlobal false;
            _player setcaptive false; 1 fadesound 1; // disableUserinput false;

            _player setvariable [QGVAR(LOADER),false,true];
        };

        case "disablePlayer": {
            if !(hasInterface) exitwith {};

            private ["_player","_tgts"];

            _player = [_args] param [0, objNull, [objNull]];

            if !(player == _player) exitwith {};

            _player setvariable [QGVAR(LOADER),true,true];

            _player setcaptive true; 1 fadesound 0; // disableUserinput true;
            _player enableSimulation false; _player hideObjectGlobal true;

            _tgts = []; {if (({isPlayer _x} count (units _x)) == 0) then {_tgts pushback (leader _x)}} foreach allGroups;

            _loader = [
                _tgts,
                "Preparing insertion vehicle...",
                300,
                300,
                90,
                1,
                [],
                0,
                [[_player],{!((_this select 0) getvariable ["ALiVE_SUP_MULTISPAWN_LOADER",false])}]
            ] spawn ALiVE_fnc_establishingShotCustom;
        };

        case "insert": {
            if !(isServer) exitwith {};

            private ["_StartPos","_EndPos","_transport","_TransportType","_side","_queue","_faction"];

            _startPos = _args param [0, [0,0,100], [[]]];
            _endPos = _args param [1, getMarkerPos ([_logic, "respawnMarker", west] call MAINCLASS), [[]]];
            _faction = _args param [2, "BLU_F", [""]];
            _timeOut = _args param [3, 30, [-1]];
            _time = time;

            if (isnil "_faction") exitwith {["ALiVE_SUP_MULTISPAWN - faction not found when checking queue! Exiting queue..."]};

            //////////////////////////////////////////////
            // Pre Start Checks

            _factionData = [GVAR(STORE),_faction] call ALiVE_fnc_HashGet;
            _TransportType = [_factionData,QGVAR(VEHICLETYPE),"B_Heli_Transport_01_F"] call ALiVE_fnc_HashGet;
            _cargoCount = getNumber(configFile >> "cfgVehicles" >> _TransportType >> "transportSoldier");

            if ([_factionData,QGVAR(INSERTING),false] call ALiVE_fnc_HashGet) exitwith {};
            [_factionData,QGVAR(INSERTING),true] call ALiVE_fnc_HashSet;
            //////////////////////////////////////////////


            //////////////////////////////////////////////
            // Conditions to be true to start insertion

            waituntil {
                sleep 1;

                call compile format["ALiVE_SUP_MULTISPAWN_COUNTDOWN_%1 = (time - _time - _timeOut)",_faction];
                _queue = ([_factionData, QGVAR(PLAYERQUEUE),[]] call ALiVE_fnc_HashGet) - [objNull];

                (
                    (time - _time > _timeOut) // timeout has passed

                    || // or

                    {count _queue >= _cargoCount} // Cargo is full
                )

                && // and

                {isNil {[_factionData, QGVAR(INSERTION_TRANSPORT)] call ALiVE_fnc_HashGet}} // former insertion is finished
            };

            //////////////////////////////////////////////

            //////////////////////////////////////////////
            // Start Insertion

            _dataSet = [_startpos, 0, _TransportType, _TransportType call ALiVE_fnc_classSide] call bis_fnc_spawnvehicle;

            _transport = _dataSet select 0;
            _units = _dataSet select 1;
            _group = _dataSet select 2;

            {
                [[[_x,_transport], {
                    (_this select 0) moveInCargo (_this select 1);
                }], "BIS_fnc_spawn", owner _x, false, false] call BIS_fnc_MP;
                sleep 1;
            } foreach _queue;

            [_factionData, QGVAR(PLAYERQUEUE), []] call ALiVE_fnc_HashSet;
            [_factionData,QGVAR(INSERTION_TRANSPORT), _transport] call ALiVE_fnc_HashSet;
            _transport setvariable [QGVAR(INSERTION_TRANSPORT),_dataSet];

            // The helicopter sets down on clear, level ground near the insertion point rather than on the point
            // itself, which can sit on a slope, in trees or against a wall. It stays within 150 m, as the mission maker
            // put the point there on purpose, and lands on the point only when nowhere near it is clear.
            private _insertionPoint = +_EndPos;
            private _lz = [_insertionPoint, 150, 12, 0.25, 15, 400, 10] call ALiVE_fnc_findFlatArea;
            // Nothing clear of trees and rocks: level ground with no buildings is still better than the point itself.
            if (_lz isEqualTo _insertionPoint) then { _lz = [_insertionPoint, 150, 12, 0.25, 15, 400] call ALiVE_fnc_findFlatArea };
            if (_lz isEqualTo _insertionPoint) then {
                if (isNil QGVAR(lzFallbackLogged)) then {
                    GVAR(lzFallbackLogged) = true;
                    ["ALiVE Multispawn - no clear, level ground within 150 m of the insertion point %1, so the helicopter lands on the point itself", _insertionPoint] call ALiVE_fnc_dump;
                };
            } else {
                _EndPos = _lz;
            };
            ["ALiVE Multispawn - the insertion helicopter lands at %1, %2 m from the insertion point %3, on a %4 degree slope", _EndPos, round (_EndPos distance2D _insertionPoint), _insertionPoint, round (acos (((surfaceNormal _EndPos) select 2) min 1))] call ALiVE_fnc_dump;

            _heliPad = "Land_HelipadEmpty_F" createVehicleLocal _EndPos;

            _wp = _group addWaypoint [_EndPos, 0];
            _wp setWaypointType "MOVE";
            _wp setWaypointBehaviour "CARELESS";
            _wp setWaypointSpeed "FULL";
            _wp setWaypointStatements ["true", "
                (group this) setspeedmode 'LIMITED';
                if ((vehicle this) iskindof 'Air') then {(vehicle this) land 'land'};
            "];
            //////////////////////////////////////////////


            //////////////////////////////////////////////
            // Conditions for finished insertion
            waituntil {
                sleep 1;

                isNil "_transport" || {!alive _transport} || {!canMove _transport}

                ||

                {
                    ((getpos _transport) select 2) < 1 &&
                    {{_x in _transport} count ([] call BIS_fnc_ListPlayers) == 0}
                }
            };
            //////////////////////////////////////////////


            //////////////////////////////////////////////
            // Finalising

            [_factionData,QGVAR(INSERTING),false] call ALiVE_fnc_HashSet;

            private ["_data"];

            if (isNil "_transport" || {!alive _transport} || {!canMove _transport}) then {

                _data = +_dataSet;

                (_data select 0) setvariable [QGVAR(INSERTION_TRANSPORT),nil];
                [_factionData,QGVAR(INSERTION_TRANSPORT)] call ALiVE_fnc_HashRem;

                sleep 60;

                {deleteVehicle _x} foreach (_data select 1);
                (_data select 2) call ALiVE_fnc_DeleteGroupRemote;

                deleteVehicle (_data select 0);
            } else {
                // The insertion is over once its passengers are out: the next one goes with a helicopter of its own
                // rather than waiting for this one to get home. It used to wait, and a helicopter told to land at
                // the drop-off often never took off again, so a second respawn sat on the waiting screen for good
                // (milfmadness on Discord, 23 Oct)
                _data = +_dataSet;
                (_data select 0) setvariable [QGVAR(INSERTION_TRANSPORT),nil];
                [_factionData,QGVAR(INSERTION_TRANSPORT)] call ALiVE_fnc_HashRem;

                _transport land "NONE";
                _wp = _group addWaypoint [_StartPos, 0];
                _wp setWaypointType "MOVE";
                _wp setWaypointSpeed "FULL";
                _wp setWaypointBehaviour "CARELESS";

                _group setCurrentWaypoint _wp;
                _group move _StartPos;

                //////////////////////////////////////////////
                // Home, or gone after 3 minutes whatever happens
                private _leftAt = time;
                waituntil {
                    sleep 1;

                    (isNil "_transport" || {!alive _transport} || {!canMove _transport})

                    ||

                    {_transport distance2D _StartPos < 100}

                    ||

                    {time - _leftAt > 180}
                };
                //////////////////////////////////////////////

                {deleteVehicle _x} foreach (_data select 1);
                (_data select 2) call ALiVE_fnc_DeleteGroupRemote;

                deleteVehicle (_data select 0);
            };

            deleteVehicle _heliPad;
            //////////////////////////////////////////////
        };

        case "collect": {
            if !(isServer) exitwith {};

            private ["_player","_insertion","_destination","_transport","_timeout"];

            _player = [_args] param [0, objNull, [objNull]];

            _factionData = [GVAR(STORE),faction _player] call ALiVE_fnc_HashGet;
            _transport = [_factionData,QGVAR(INSERTION_TRANSPORT)] call ALiVE_fnc_HashGet;
            _inserting = [_factionData,QGVAR(INSERTING),false] call ALiVE_fnc_HashGet;
            _timeout = [_factionData,QGVAR(TIMEOUT),60] call ALiVE_fnc_HashGet;

            if ((format["ALiVE_SUP_MULTISPAWN_INSERTION_%1",faction _player]) call ALiVE_fnc_markerExists) then {_insertion = getMarkerPos (format["ALiVE_SUP_MULTISPAWN_INSERTION_%1",faction _player])} else {
                // Nothing synced to start the transport from: it came in from map position 1000,1000,
                // often at sea or off the map. It starts over the module now, and the RPT says why.
                ["ALiVE_SUP_MULTISPAWN - no insertion point for faction %1: sync an insertion object to the module. The transport starts over the module instead.", faction _player] call ALiVE_fnc_Dump;
                _insertion = (getPosATL _logic) vectorAdd [0,0,100];
            };
            if ((format["ALiVE_SUP_MULTISPAWN_DESTINATION_%1",faction _player]) call ALiVE_fnc_markerExists) then {_destination = getMarkerPos (format["ALiVE_SUP_MULTISPAWN_DESTINATION_%1",faction _player])} else {_destination = getMarkerPos ([_logic, "respawnMarker", (faction _player) call ALiVE_fnc_factionSide] call MAINCLASS)};

            if !(!isnil "_insertion" && {!isnil "_destination"} && {!isnil "_player" && {!isnull _player}} && {!isnil "_timeout"}) exitwith {};

            if (!isnil "_transport" && {_inserting}) then {
                [[[_player,_transport], {(_this select 0) moveInCargo (_this select 1)}], "BIS_fnc_spawn", owner _player, false] call BIS_fnc_MP;
            } else {
                [_factionData,QGVAR(PLAYERQUEUE),([_factionData,QGVAR(PLAYERQUEUE),[]] call ALiVE_fnc_HashGet) + [_player]] call ALiVE_fnc_HashSet;

                [_logic,"loader",_player] spawn ALiVE_fnc_MultiSpawn;
                [_logic,"insert",[_insertion,_destination,faction _player,_timeout]] spawn ALiVE_fnc_MultiSpawn;
            };
        };

        case "destroy": {
                if (isServer) then {
                        // if server
                        _logic setVariable ["super", nil];
                        _logic setVariable ["class", nil];
                        _logic setVariable ["init", nil];
                        // and publicVariable to clients

                        MOD(MULTISPAWN) = _logic;
                        publicVariable QMOD(MULTISPAWN);
                };

                if(hasInterface) then {
                        // remove main menu
                        [
                                "player",
                                [] call ALiVE_fnc_menuKeys,
                                -9500,
                                [
                                        "call ALIVE_fnc_multispawnMenuDef",
                                        ["main", "alive_flexiMenu_rscPopup"]
                                ]
                        ] call CBA_fnc_flexiMenu_Remove;
                };
        };
        default {
                private["_err"];
                _err = format["%1 does not support %2 operation", _logic, _operation];
                ERROR_WITH_TITLE(str _logic,_err);
        };
};

if !(isnil "_result") then {
    if (!isnil QMOD(SUP_MULTISPAWN) && {MOD(SUP_MULTISPAWN) getvariable [QGVAR(LISTENER),false]}) then {
        ["op: %1 | result: %2",_operation,_result] call ALiVE_fnc_DumpR;
    };

    _result;
};
