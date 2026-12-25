#include "\x\alive\addons\sup_combatSupport\script_component.hpp"
SCRIPT(combatSupport);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_combatSupport
Description:
Creates the server side object to store settings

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
// Create instance by placing editor module and specifying name myModule
(end)

See Also:
- <ALIVE_fnc_combatSupportInit>
- <ALIVE_fnc_combatSupportRWGExec>

Author:
NEO, adapted by Gunny for ALiVE
Jman
---------------------------------------------------------------------------- */

#define SUPERCLASS nil
#define DEFAULT_TRANSPORT_TASKS ["Pickup", "Land", "Land (Eng off)", "Move", "Circle", "Insertion", "Paradrop", "Slingload", "Unhook", "Medevac"]

private ["_logic","_operation","_args"];

PARAMS_1(_logic);
DEFAULT_PARAM(1,_operation,"");
DEFAULT_PARAM(2,_args,[]);

switch(_operation) do {
        case "init": {
                /*
                MODEL - no visual just reference data
                - server side object only
                - enabled/disabled
                */

                // Ensure only one module is used
                if (isServer && !(isNil "ALIVE_combatSupport")) exitWith {
                        ERROR_WITH_TITLE(str _logic, localize "STR_ALIVE_CS_ERROR1");
                };

                //Only one init per instance is allowed
                if !(isnil {_logic getVariable "initGlobal"}) exitwith {["SUP COMBATSUPPORT - Only one init process per instance allowed! Exiting..."] call ALiVE_fnc_dump};

                //Start init
                _logic setVariable ["initGlobal", false];

                //Load Functions on all localities and wait for the init to have passed
                call ALiVE_fnc_combatSupportFncInit;

                //Create basics on server
                if (isServer) then {

                        // loaded, not just started (the handler sets it false while it loads)
                        waitUntil {missionNamespace getVariable ["ALiVE_STATIC_DATA_LOADED", false]};

                        // if server, initialise module game logic
                        _logic setVariable ["super", SUPERCLASS];
                        _logic setVariable ["class", ALIVE_fnc_combatSupport];

                        //not publicVariable to clients yet to let it init before
                        NEO_radioLogic = _logic;

                        // fallback matches the Eden default (600s = 10 mins) - the old "3" fallback made
                        // script-created modules respawn destroyed assets after 3 SECONDS
                        _CS_Set_Respawn = NEO_radioLogic getvariable ["combatsupport_respawn","600"];
                        CS_RESPAWN = parsenumber(_CS_Set_Respawn);
                        // typed since #1079: a blank or nonsense value keeps the old default
                        if (CS_RESPAWN <= 0) then { CS_RESPAWN = 600 };
                        if (isNil "ALiVE_CS_respawnReg") then { ALiVE_CS_respawnReg = createHashMap };
                        // A blank limit means no limit, as a negative one already did (it counts down
                        // and never reaches 0): read as 0, blank turned replacement off.
                        _CAS_SET_RESPAWN_LIMIT = NEO_radioLogic getvariable ["combatsupport_casrespawnlimit","3"];
                        CAS_RESPAWN_LIMIT = if (_CAS_SET_RESPAWN_LIMIT isEqualTo "") then {-1} else {parsenumber(_CAS_SET_RESPAWN_LIMIT)};
                        _TRANS_SET_RESPAWN_LIMIT = NEO_radioLogic getvariable ["combatsupport_transportrespawnlimit","3"];
                        TRANS_RESPAWN_LIMIT = if (_TRANS_SET_RESPAWN_LIMIT isEqualTo "") then {-1} else {parsenumber(_TRANS_SET_RESPAWN_LIMIT)};
                        _GROUND_SET_RESPAWN_LIMIT = NEO_radioLogic getvariable ["combatsupport_groundrespawnlimit","3"];
                        GROUND_RESPAWN_LIMIT = if (_GROUND_SET_RESPAWN_LIMIT isEqualTo "") then {-1} else {parsenumber(_GROUND_SET_RESPAWN_LIMIT)};
                        _ARTY_SET_RESPAWN_LIMIT = NEO_radioLogic getvariable ["combatsupport_artyrespawnlimit","3"];
                        ARTY_RESPAWN_LIMIT = if (_ARTY_SET_RESPAWN_LIMIT isEqualTo "") then {-1} else {parsenumber(_ARTY_SET_RESPAWN_LIMIT)};

                        // Enable Debug attribute drives the module-wide diagnostic gate read by the
                        // CAS engagement/rearm scripts and the resupply watchdog. Bool when binarised,
                        // STRING "0"/"1" on -packonly builds - coerce like the audio attribute below.
                        private _csDebug = NEO_radioLogic getVariable ["combatsupport_debug", false];
                        if !(_csDebug isEqualType true) then { _csDebug = parseNumber format ["%1", _csDebug] > 0; };
                        ALiVE_sup_combatsupport_debug = _csDebug;
                        publicVariable "ALiVE_sup_combatsupport_debug";

                        _audio = NEO_radioLogic getvariable ["combatsupport_audio",true];
                        // Defensive coercion: combatsupport_audio is a Combo and Eden returns it as BOOL
                        // when the PBO is binarised (normal production builds) but as STRING "0"/"1" when
                        // packed without binarisation (AddonBuilder -packonly dev builds). Normalise once
                        // here and PV back so the downstream UI handlers and FSMs that read this off
                        // NEO_radioLogic always see a bool and don't choke on `if (_audio) then`.
                        if !(_audio isEqualType true) then { _audio = parseNumber format ["%1", _audio] > 0; };
                        NEO_radioLogic setVariable ["combatsupport_audio", _audio, true];
                        // Keep Order Markers: bool when binarised, "0"/"1" on a packed build, like audio
                        private _orderMarkers = NEO_radioLogic getVariable ["combatsupport_ordermarkers", true];
                        if !(_orderMarkers isEqualType true) then { _orderMarkers = parseNumber format ["%1", _orderMarkers] > 0; };
                        NEO_radioLogic setVariable ["combatsupport_ordermarkers", _orderMarkers, true];
                        // Share With Friendly Sides (A. Ares on Discord, 27 Oct): No keeps each side's supports to its
                        // own players; bool when binarised, "0"/"1" on a packed build, like audio
                        private _shareFriendly = NEO_radioLogic getVariable ["combatsupport_sharefriendly", true];
                        if !(_shareFriendly isEqualType true) then { _shareFriendly = parseNumber format ["%1", _shareFriendly] > 0; };
                        NEO_radioLogic setVariable ["combatsupport_sharefriendly", _shareFriendly, true];
                        // Ground Transport Avoids Known Enemy (Jman, 4 Nov): bool when binarised, "0"/"1" on a packed build
                        private _groundAvoid = NEO_radioLogic getVariable ["combatsupport_groundavoid", false];
                        if !(_groundAvoid isEqualType true) then { _groundAvoid = parseNumber format ["%1", _groundAvoid] > 0; };
                        NEO_radioLogic setVariable ["combatsupport_groundavoid", _groundAvoid, true];
                        // Air Transport Avoids Known Enemy (A. Ares on Discord, 4 Nov): same, for helicopters
                        private _airAvoid = NEO_radioLogic getVariable ["combatsupport_airavoid", false];
                        if !(_airAvoid isEqualType true) then { _airAvoid = parseNumber format ["%1", _airAvoid] > 0; };
                        NEO_radioLogic setVariable ["combatsupport_airavoid", _airAvoid, true];

                        // #940 follow-up: "Support Access" attribute. Default "First player only"
                        // restricts support-calling to one operator per side; "All players" is the
                        // opt-out (the post-#940 every-tablet-holder-can-call behaviour). Normalise
                        // like audio (bool when binarised, "0"/"1" string on -packonly builds) and PV.
                        private _singleOperator = NEO_radioLogic getVariable ["combatsupport_singleoperator", true];
                        if !(_singleOperator isEqualType true) then { _singleOperator = parseNumber format ["%1", _singleOperator] > 0; };
                        NEO_radioLogic setVariable ["combatsupport_singleoperator", _singleOperator, true];

                        // Commander artillery on call: 0 off, 1 the AI Commander's mortars, 2 all its
                        // batteries. A number or "0"/"1"/"2" depending on the build; normalise and PV.
                        private _artyCmdr = NEO_radioLogic getVariable ["combatsupport_artycommander", 0];
                        if (_artyCmdr isEqualType true) then { _artyCmdr = [0, 1] select _artyCmdr };
                        _artyCmdr = parseNumber format ["%1", _artyCmdr];
                        if !(_artyCmdr in [0, 1, 2]) then { _artyCmdr = 0 };
                        NEO_radioLogic setVariable ["combatsupport_artycommander", _artyCmdr, true];

                        // Access items are set on the module logic by the Eden attribute expression, which runs
                        // server-side with no broadcast flag. The client menu gates read them off NEO_radioLogic,
                        // so on a dedicated server they never arrive and fall back to the LaserDesignators
                        // default, silently ignoring the mission's access-item choice. Broadcast them like the
                        // audio and single-operator attributes above. (#958)
                        NEO_radioLogic setVariable ["combatsupport_item", NEO_radioLogic getVariable ["combatsupport_item","LaserDesignators"], true];
                        NEO_radioLogic setVariable ["combatsupport_item_custom", NEO_radioLogic getVariable ["combatsupport_item_custom",""], true];
                        // rank, slot and condition access, read on each player's machine (ALIVE_fnc_playerHasAccessRole)
                        { NEO_radioLogic setVariable [_x, NEO_radioLogic getVariable [_x, ""], true] } forEach ["ALiVE_accessRank", "ALiVE_accessSlots", "ALiVE_accessCondition"];

                        // When restricted, the SERVER owns a single operator slot per side and keeps
                        // it filled: if the slot is empty or its holder has left, hand it to another
                        // connected same-side player. This auto-fills at start (the first ready player
                        // becomes the operator) and reopens the slot when the operator disconnects.
                        if (_singleOperator) then {
                            private _csOperatorMaintenance = {
                                {
                                    private _side = _x;
                                    private _key = format ["CS_operatorUID_%1", _side];
                                    private _ownerUID = NEO_radioLogic getVariable [_key, ""];
                                    // Bucket by the client-published playerSide (stable slot side) so the slot key
                                    // matches the client's read and survives a captive/renegade side flip; fall back
                                    // to the live side until a client has published it (fnc_combatSupportAddClientMenu).
                                    private _sidePlayers = (allPlayers - entities "HeadlessClient_F") select {(_x getVariable ["ALiVE_CS_playerSide", side _x]) == _side};
                                    private _ownerHere = (_sidePlayers findIf {getPlayerUID _x == _ownerUID}) != -1;
                                    if (!_ownerHere) then {
                                        private _newUID = if (count _sidePlayers > 0) then { getPlayerUID (_sidePlayers select 0) } else { "" };
                                        if (_newUID != _ownerUID) then {
                                            NEO_radioLogic setVariable [_key, _newUID, true];
                                        };
                                    };
                                } forEach [WEST, EAST, RESISTANCE, CIVILIAN];
                            };
                            call _csOperatorMaintenance;
                            [_csOperatorMaintenance, 3] call CBA_fnc_addPerFrameHandler;
                        };

                        // Commander's guns (F509): the tablet may call the AI Commander's own batteries.
                        // The ordnance a battery can offer, by vehicle class (or its live gun), cached with
                        // an empty answer kept so a class the config walk cannot read is not walked every
                        // 10 s. An empty answer still offers HE: the fire mission's live-gun fallback finds
                        // the magazine, as it does for the commander's own missions.
                        ALiVE_CS_cmdrOrdCache = createHashMap;
                        ALiVE_CS_fnc_cmdrOrdnance = {
                            params ["_vClass", ["_veh", objNull]];
                            if (_vClass == "") exitWith { ["HE"] };
                            private _ords = ALiVE_CS_cmdrOrdCache get _vClass;
                            // an empty answer asks the live gun again (#950) only when its kinds of magazine or its gunner
                            // have changed since it was last asked: a rocket battery's rounds are none of HE, SMOKE or ILLUM,
                            // so asking it on every 10 s pass held a frame for up to 0.7 s
                            private _ask = isNil "_ords";
                            private _seen = [];
                            if (!isNull _veh && {_ask || {_ords isEqualTo []}}) then {
                                private _mags = (magazinesAllTurrets _veh) apply { _x select 0 };
                                _mags = _mags arrayIntersect _mags;
                                _mags sort true;
                                _seen = [_mags, alive gunner _veh];
                                if (!(_seen isEqualTo (_veh getVariable ["ALiVE_CS_ordAsked", []]))) then { _ask = true };
                            };
                            if (_ask) then {
                                if (!isNull _veh) then { _veh setVariable ["ALiVE_CS_ordAsked", _seen] };
                                _ords = ([_vClass, _veh] select (!isNull _veh)) call ALiVE_fnc_GetArtyRounds;
                                _ords = ["HE", "SMOKE", "ILLUM"] select { _x in _ords };
                                ALiVE_CS_cmdrOrdCache set [_vClass, _ords];
                            };
                            if (_ords isEqualTo []) then { ["HE"] } else { _ords }
                        };
                        // Each side's commander batteries as the tablet needs them, published on
                        // NEO_radioLogic every 10 s when they change (players who join later get them too):
                        // [position, reach, minimum reach, kind, ordnance, rounds per mission, ready]
                        if (_artyCmdr > 0) then {
                            private _fnc_cmdrBoard = {
                                if (isNil "ALIVE_profileHandler") exitWith {};
                                private _mode = NEO_radioLogic getVariable ["combatsupport_artycommander", 0];
                                {
                                    private _side = _x;
                                    private _sideText = toUpper str _side;
                                    private _board = [];
                                    {
                                        private _inst = _x;
                                        private _prof = _inst getVariable ["intensityProfile", [420,120,75,6,2,1,90]];
                                        private _free = (_inst getVariable ["activeMissions", 0]) < (_prof select 5);
                                        // an asymmetric commander answers with mortars only, as its own requests do
                                        private _mortarsOnly = _mode == 1 || {_sideText in (_inst getVariable ["asymSides", []])} || {
                                            ((missionNamespace getVariable ["OPCOM_instances", []]) findIf {
                                                _x isEqualType [] && {toUpper ([_x, "side", ""] call ALiVE_fnc_hashGet) == _sideText} && {([_x, "controltype", ""] call ALiVE_fnc_hashGet) == "asymmetric"}
                                            }) >= 0
                                        };
                                        {
                                            private _rec = _x;
                                            private _recSide = [_rec, "side", ""] call ALiVE_fnc_hashGet;
                                            private _recSideText = if (_recSide isEqualType west) then { toUpper str _recSide } else { toUpper _recSide };
                                            private _kind = [_rec, "kind", "gun"] call ALiVE_fnc_hashGet;
                                            if (_recSideText == _sideText && {!_mortarsOnly || {_kind == "mortar"}}) then {
                                                private _ep = [ALIVE_profileHandler, "getProfile", [_rec, "entityID", ""] call ALiVE_fnc_hashGet] call ALIVE_fnc_profileHandler;
                                                if (!isNil "_ep") then {
                                                    private _pos = [_ep, "position"] call ALiVE_fnc_hashGet;
                                                    private _vClass = "";
                                                    private _veh = objNull;
                                                    private _vp = [ALIVE_profileHandler, "getProfile", ([_rec, "vehicleIDs", []] call ALiVE_fnc_hashGet) param [0, ""]] call ALIVE_fnc_profileHandler;
                                                    if (!isNil "_vp") then {
                                                        _vClass = [_vp, "vehicleClass", ""] call ALiVE_fnc_hashGet;
                                                        if ([_vp, "active", false] call ALiVE_fnc_hashGet) then { _veh = [_vp, "vehicle", objNull] call ALiVE_fnc_hashGet };
                                                    };
                                                    // a battery that has not yet measured its reach has only a rough
                                                    // default; the fire mission's own range check has the last word
                                                    private _reach = ([_rec, "maxRange", 0] call ALiVE_fnc_hashGet) * ([1.25, 0.95] select ([_rec, "probed", false] call ALiVE_fnc_hashGet));
                                                    private _ready = ([_rec, "state", ""] call ALiVE_fnc_hashGet) == "IDLE"
                                                        && {time > ([_rec, "cooldownUntil", 0] call ALiVE_fnc_hashGet)}
                                                        && {([_rec, "rounds", 0] call ALiVE_fnc_hashGet) > 0}
                                                        && {_free};
                                                    _board pushBack [
                                                        [10 * round ((_pos select 0) / 10), 10 * round ((_pos select 1) / 10)],
                                                        round _reach,
                                                        round (([_rec, "minRange", 300] call ALiVE_fnc_hashGet) max 300),
                                                        _kind, [_vClass, _veh] call ALiVE_CS_fnc_cmdrOrdnance, _prof select 3, _ready
                                                    ];
                                                };
                                            };
                                        } forEach (_inst getVariable ["batteryRegistry", []]);
                                    } forEach (missionNamespace getVariable ["ALIVE_MilArtilleryInstances", []]);
                                    private _key = format ["NEO_radioCmdrArtyBoard_%1", _side];
                                    if !(_board isEqualTo (NEO_radioLogic getVariable [_key, []])) then {
                                        NEO_radioLogic setVariable [_key, _board, true];
                                    };
                                } forEach [WEST, EAST, RESISTANCE];
                            };
                            [_fnc_cmdrBoard, 10] call CBA_fnc_addPerFrameHandler;
                        };

                        _transportArrays = [];
                        _groundArrays = [];
                        _casArrays = [];
                        _artyArrays = [];
                        _sides = [WEST,EAST,RESISTANCE,CIVILIAN];

                        private _appendPylonLoadOutCode = {
                            private _entry = param [0, objNull];
                            private _code = param [1, ""];

                            private _pylonMagazines = getPylonMagazines _entry;

                            if (count _pylonMagazines > 0) then {
                                private _codeArray = [_code, ";"] call CBA_fnc_split;
                                // a plane's pylons all go to the pilot (see NEO_fnc_casPylonsToPilot); a helicopter's stay with their seats
                                private _pylonSet = ["setPylonLoadOut [_forEachIndex + 1, _x]", "setPylonLoadOut [_forEachIndex + 1, _x, true, [-1]]"] select (_entry isKindOf "Plane");
                                _codeArray pushBack (format ["{(_this select 0) %1} forEach %2", _pylonSet, _pylonMagazines]);
                                _code = [_codeArray, ";"] call CBA_fnc_join;
                            };

                            _code;
                        };

                        if (missionNamespace getVariable ["ALiVE_sup_combatsupport_debug", false]) then { ["CS - synchronizedObjects: %1, _count: %2",synchronizedObjects _logic, count synchronizedObjects _logic] call ALiVE_fnc_dump; };

                        for "_i" from 0 to ((count synchronizedObjects _logic)-1) do {

                            _entry = vehicle ((synchronizedObjects _logic) select _i);
                            _type = _entry getvariable ["CS_TYPE","CAS"];
                            _cargoCount = getNumber(configFile >> "cfgVehicles" >> typeOf _entry >> "transportSoldier");
                            
                        if (missionNamespace getVariable ["ALiVE_sup_combatsupport_debug", false]) then { ["CS - _entry: %1, _type: %2, _cargoCount: %3",_entry,_type,_cargoCount] call ALiVE_fnc_dump; };

                            if (_entry isKindOf "Air") then {
                                switch (toLower(_type)) do {
                                    case ("cas") : {
                                        private ["_position","_callsign","_type"];

                                        _callsign = _entry getvariable ["CS_CALLSIGN",groupID (group _entry)];
                                        _height = _entry getvariable ["CS_HEIGHT",0];
                                        _code = _entry getvariable ["CS_CODE",""];
                                        _code = [_code,"this","(_this select 0)"] call CBA_fnc_replace;
                                        _code = [_entry, _code] call _appendPylonLoadOutCode;

                                        _position = getposATL _entry; if !(isTouchingGround _entry) then { _position set [2, 0] }; // kept on a deck or roof, not in flight
                                        _id = [_position] call ALiVE_fnc_getNearestAirportID;
                                        _type = typeOf _entry;
                                        _direction =  getDir _entry;
                                        // after a load Player Logistics has moved it to where it was saved; its stand is where it was placed, as for one
                                        // synced to a support module below (RSS7's A-10 took the saved spot, on the taxi route, as its stand, 19 Nov)
                                        private _placed = _entry getVariable ["ALiVE_sys_logistics_PLACED", []];
                                        if (_placed isEqualType [] && {count _placed > 1} && {(_placed select 0) isEqualType []} && {count (_placed select 0) > 1}) then {
                                            _position = +(_placed select 0); if (!isTouchingGround _entry || {(_position select 2) < 1.5}) then { _position set [2, 0] };
                                            _direction = _placed select 1;
                                            _id = [_position] call ALiVE_fnc_getNearestAirportID;
                                        };

                                        _casArray = [_position,_direction, _type, _callsign, _id,_code,_height];
                                        _entry setVariable ["ALiVE_CS_placedFor_CAS", toUpper _callsign];
                                        _casArrays pushback _casArray;
                                    };

                                    case ("transport") : {
                                        private ["_position","_callsign","_type","_slingloading","_containers","_tasks"];

                                        _callsign = _entry getvariable ["CS_CALLSIGN",groupID (group _entry)];
                                        _height = _entry getvariable ["CS_HEIGHT",0];
                                        _code = _entry getvariable ["CS_CODE",""];
                                        _code = [_code,"this","(_this select 0)"] call CBA_fnc_replace;
                                        _code = [_entry, _code] call _appendPylonLoadOutCode;
                                        _slingloading = _entry getvariable ["CS_SLINGLOADING",true];
                                        _containers = _entry getvariable ["CS_CONTAINERS",0];

                                        _position = getposATL _entry; if !(isTouchingGround _entry) then { _position set [2, 0] }; // kept on a deck or roof, not in flight
                                        _id = [_position] call ALiVE_fnc_getNearestAirportID;
                                        _type = typeOf _entry;
                                        _direction =  getDir _entry;
                                        // after a load Player Logistics has moved it to where it was saved; its stand is where it was placed, as for one
                                        // synced to a support module below (RSS7's A-10 took the saved spot, on the taxi route, as its stand, 19 Nov)
                                        private _placed = _entry getVariable ["ALiVE_sys_logistics_PLACED", []];
                                        if (_placed isEqualType [] && {count _placed > 1} && {(_placed select 0) isEqualType []} && {count (_placed select 0) > 1}) then {
                                            _position = +(_placed select 0); if (!isTouchingGround _entry || {(_position select 2) < 1.5}) then { _position set [2, 0] };
                                            _direction = _placed select 1;
                                            _id = [_position] call ALiVE_fnc_getNearestAirportID;
                                        };

                                        LOG(_slingloading);

                                        if (!_slingloading) then {
                                            _tasks = DEFAULT_TRANSPORT_TASKS - ["Slingload","Unhook"];
                                        } else {
                                            _tasks = DEFAULT_TRANSPORT_TASKS;
                                        };

                                        _transportArray = [_position,_direction,_type, _callsign,_tasks,_code,_height,_slingloading,_containers];
                                        _entry setVariable ["ALiVE_CS_placedFor_TRANS", toUpper _callsign];
                                        _transportArrays pushback _transportArray;
                                    };
                                    case ("hybrid"): {
                                        private ["_position","_callsign","_type","_slingloading","_containers","_tasks"];

                                        _callsign = _entry getvariable ["CS_CALLSIGN",groupID (group _entry)];
                                        _height = _entry getvariable ["CS_HEIGHT",0];
                                        _code = _entry getvariable ["CS_CODE",""];
                                        _code = [_code,"this","(_this select 0)"] call CBA_fnc_replace;
                                        _code = [_entry, _code] call _appendPylonLoadOutCode;
                                        _slingloading = _entry getvariable ["CS_SLINGLOADING",true];
                                        _containers = _entry getvariable ["CS_CONTAINERS",0];

                                        _position = getposATL _entry; if !(isTouchingGround _entry) then { _position set [2, 0] }; // kept on a deck or roof, not in flight
                                        _id = [_position] call ALiVE_fnc_getNearestAirportID;
                                        _type = typeOf _entry;
                                        _direction =  getDir _entry;
                                        // after a load Player Logistics has moved it to where it was saved; its stand is where it was placed, as for one
                                        // synced to a support module below (RSS7's A-10 took the saved spot, on the taxi route, as its stand, 19 Nov)
                                        private _placed = _entry getVariable ["ALiVE_sys_logistics_PLACED", []];
                                        if (_placed isEqualType [] && {count _placed > 1} && {(_placed select 0) isEqualType []} && {count (_placed select 0) > 1}) then {
                                            _position = +(_placed select 0); if (!isTouchingGround _entry || {(_position select 2) < 1.5}) then { _position set [2, 0] };
                                            _direction = _placed select 1;
                                            _id = [_position] call ALiVE_fnc_getNearestAirportID;
                                        };

                                        LOG(_slingloading);

                                        if (!_slingloading) then {
                                            _tasks = DEFAULT_TRANSPORT_TASKS - ["Slingload","Unhook"];
                                        } else {
                                            _tasks = DEFAULT_TRANSPORT_TASKS;
                                        };

                                        _transportArray = [_position,_direction,_type, _callsign,_tasks,_code,_height,_slingloading,_containers];
                                        _entry setVariable ["ALiVE_CS_placedFor_TRANS", toUpper _callsign];
                                        _transportArrays pushback _transportArray;

                                        _casArray = [_position,_direction, _type, _callsign, _id,_code,_height];
                                        _entry setVariable ["ALiVE_CS_placedFor_CAS", toUpper _callsign];
                                        _casArrays pushback _casArray;
                                    };
                                };
                            } else {
                                // A gun synced with no CS_TYPE is artillery, the only kind a ground
                                // vehicle can be, rather than dropped as the CAS default with a warning.
                                // A vehicle the game doesn't treat as artillery still gets the warning.
                                if (!(_entry isKindOf "Logic") && {isNil {_entry getVariable "CS_TYPE"}} && {getNumber (configOf _entry >> "artilleryScanner") > 0 || {[typeOf _entry] call ALIVE_fnc_isArtillery}}) then {
                                    _type = "arty";
                                    ["ALIVE_fnc_combatSupport - %1 is synced to Combat Support with no CS_TYPE; it is a gun, so it has been added as artillery", typeOf _entry] call ALiVE_fnc_dump;
                                };
                                switch (tolower(_type)) do {
                                   case ("arty") : {
                                        private ["_position","_callsign","_type"];

                                        _position = getposATL _entry; if !(isTouchingGround _entry) then { _position set [2, 0] }; // kept on a deck or roof, not in flight
                                        _direction =  getDir _entry;
                                        _class = typeOf _entry;

                                           _callsign = _entry getvariable ["CS_CALLSIGN",groupID (group _entry)];
                                           // an empty gun has no group yet, so it would have no name on the tablet
                                           if (_callsign == "") then { _callsign = format ["%1 %2", getText (configOf _entry >> "displayName"), _i + 1] };

                                        _he = ["HE",parsenumber(_entry getvariable ["CS_artillery_he","30"])];
                                        _illum = ["ILLUM",parsenumber(_entry getvariable ["CS_artillery_illum","30"])];
                                        _smoke = ["SMOKE",parsenumber(_entry getvariable ["CS_artillery_smoke","30"])];
                                        _wp = ["WP",parsenumber(_entry getvariable ["CS_artillery_wp","30"])];
                                        _guided = ["SADARM",parsenumber(_entry getvariable ["CS_artillery_guided","30"])];
                                        _cluster = ["CLUSTER",parsenumber(_entry getvariable ["CS_artillery_cluster","30"])];
                                        _lg = ["LASER",parsenumber(_entry getvariable ["CS_artillery_lg","30"])];
                                        _mine = ["MINE",parsenumber(_entry getvariable ["CS_artillery_mine","30"])];
                                        _atmine = ["AT MINE",parsenumber(_entry getvariable ["CS_artillery_atmine","30"])];
                                        _rockets = ["ROCKETS",parsenumber(_entry getvariable ["CS_artillery_rockets","16"])];

                                        _ordnance = [_he,_illum,_smoke,_wp,_guided,_cluster,_lg,_mine,_atmine, _rockets];
                                        _code = _entry getvariable ["CS_CODE",""];
                                        _code = [_code,"this","(_this select 0)"] call CBA_fnc_replace;
                                        // the gun itself last, as below; no Military Logistics and no relocating, as before
                                        _artyArray = [_position,_class, _callsign,3,_ordnance,_code,0,0,0,_entry];
                                        _entry setVariable ["ALiVE_CS_placedFor_ARTY", toUpper _callsign];
                                        _artyArrays pushback _artyArray;
                                    };
                                    default {
                                        // A vehicle synced here that is not an
                                        // aircraft can only be artillery, and
                                        // CS_TYPE defaults to CAS, so a gun
                                        // synced without the variable set lands
                                        // in this switch carrying "cas", matches
                                        // nothing, and used to be dropped without
                                        // a word. The mission maker sees a synced
                                        // vehicle that never appears on the
                                        // tablet and nothing anywhere saying why.
                                        //
                                        // A SUPPORT SUB-MODULE IS NOT THAT CASE and
                                        // must stay silent. The switch below this one
                                        // picks up ALiVE_sup_cas, ALiVE_sup_transport
                                        // and ALiVE_sup_artillery by their own type;
                                        // they only reach HERE because `vehicle` on a
                                        // module logic returns the logic itself, which
                                        // is not air, so they fall through this switch
                                        // by design. Warning about them announced that
                                        // something had been ignored while it carried
                                        // on working, which is what a tester reported
                                        // the day this warning shipped.
                                        // Single quotes throughout. SQF escapes a
                                        // double quote by doubling it, not with a
                                        // backslash, and a backslash here is a
                                        // parse error that takes the whole file
                                        // with it. Single quotes need no escaping.
                                        if !(_entry isKindOf "Logic") then {
                                            ["ALIVE_fnc_combatSupport - %1 is synced to Combat Support as a ground vehicle but its CS_TYPE is '%2', and the only value a ground vehicle can take is 'arty', so it has been ignored. Put this in its init field: this setVariable ['CS_TYPE', 'arty'];",
                                                typeOf _entry, _type] call ALiVE_fnc_dumpR;
                                        };
                                    };
                                };
                            };

                            // a support module's own Respawn Time and Respawn Limit (#1079), by kind and callsign
                            private _csMod = (synchronizedObjects _logic) select _i;
                            private _csKind = ["alive_sup_cas", "alive_sup_transport", "alive_sup_ground", "alive_sup_artillery"] find toLower typeOf _csMod;
                            if (_csKind >= 0) then {
                                private _pre = ["cas", "transport", "ground", "artillery"] select _csKind;
                                private _num = { params ["_v"]; if (_v isEqualType 0) exitWith { _v }; if (_v isEqualType "" && {(_v trim [" ", 0]) != ""}) exitWith { parseNumber _v }; -1 };
                                private _rt = [_csMod getVariable [_pre + "_respawn_time", ""]] call _num;
                                private _rl = [_csMod getVariable [_pre + "_respawn_limit", ""]] call _num;
                                if (_rt >= 0 || {_rl >= 0}) then {
                                    ALiVE_CS_respawnReg set [(["CAS", "TRANS", "GROUND", "ARTY"] select _csKind) + "|" + toUpper (_csMod getVariable [_pre + "_callsign", ""]), [[-1, _rt] select (_rt > 0), _rl]];
                                };
                            };
                            // A vehicle synced to a support module is that asset, used where it stands:
                            // the first one of the right kind (aircraft for CAS and Transport, a ground
                            // vehicle for Ground, a gun for Artillery). sys_profile leaves it alone.
                            private _fnc_syncedAsset = {
                                params ["_mod", "_callsign", "_what", "_kind"];
                                // one players took from it in an earlier session (#1202) is theirs, not the asset
                                private _found = ((synchronizedObjects _mod) apply { vehicle _x }) select {
                                    alive _x && {!(_x getVariable ["ALiVE_CS_takenByPlayers", false])} && {switch (_what) do {
                                        case "air": { _x isKindOf "Air" };
                                        case "ground": { _x isKindOf "LandVehicle" && {!(_x isKindOf "StaticWeapon")} };
                                        default { _x isKindOf "LandVehicle" };
                                    }}
                                };
                                if (_found isEqualTo []) exitWith { objNull };
                                private _asset = _found select 0;
                                private _left = (_found - [_asset]) select { _what != "gun" || {isNull group _asset} || {!(group _x isEqualTo group _asset)} };
                                // tagged so the build below takes this one, wherever it stands (a deck, a roof),
                                // by kind and callsign as the respawn register keys them
                                _asset setVariable ["ALiVE_CS_syncedFor", _kind + "|" + toUpper _callsign];
                                ["COMBAT SUPPORT - %1 uses the %2 synced to it at %3%4", _callsign, typeOf _asset, mapGridPosition _asset,
                                    ["", format ["; %1 other synced vehicle(s) are not used", count _left]] select (_left isNotEqualTo [])] call ALiVE_fnc_dump;
                                _asset
                            };
                            // where Eden put a synced vehicle, its base: after a load Player Logistics has already
                            // moved it to its saved spot, and RTB would take it there (AshTray on Discord, 4 Nov).
                            // The build below finds the vehicle by its tag wherever it stands now.
                            private _fnc_placed = {
                                params ["_o"];
                                _o getVariable ["ALiVE_sys_logistics_PLACED", [getPosATL _o, getDir _o]]
                            };
                            switch (typeOf ((synchronizedObjects _logic) select _i)) do {
                                case ("ALiVE_sup_cas") : {
                                    private ["_position","_callsign","_type"];

                                    _position = getposATL ((synchronizedObjects _logic) select _i);
                                    _callsign = ((synchronizedObjects _logic) select _i) getvariable ["cas_callsign","EAGLE ONE"];
                                    _type = ((synchronizedObjects _logic) select _i) getvariable ["cas_type","B_Heli_Attack_01_F"];
                                    // custom classname override always wins when filled
                                    private _typeCustom = [((synchronizedObjects _logic) select _i) getvariable ["cas_type_custom",""], " ", ""] call CBA_fnc_replace;
                                    if (_typeCustom != "") then { _type = _typeCustom };
                                    _heightset = ((synchronizedObjects _logic) select _i) getvariable ["cas_height","0"];
                                    _direction =  getDir ((synchronizedObjects _logic) select _i);
                                    private _synced = [(synchronizedObjects _logic) select _i, _callsign, "air", "CAS"] call _fnc_syncedAsset;
                                    if (!isNull _synced) then { ([_synced] call _fnc_placed) params ["_pp", "_pd"]; _position = +_pp; _type = typeOf _synced; _direction = _pd };
                                    // one placed flying comes back on the ground below, as before: its height is kept only on a deck or roof
                                    if (!isNull _synced && {!isTouchingGround _synced}) then { _position set [2, 0] };
                                    _id = [_position] call ALiVE_fnc_getNearestAirportID;
                                    _height = parsenumber(_heightset);
                                    _code = ((synchronizedObjects _logic) select _i) getvariable ["cas_code",""];
                                    _code = [_code,"this","(_this select 0)"] call CBA_fnc_replace;
                                    // Military Logistics Simulation module attrs. These are Combo attrs without
                                    // typeName, which Eden always stores as STRING ("0" / "1") regardless of whether
                                    // the PBO is binarised. parseNumber accepts a STRING directly and returns the
                                    // numeric value - NO str() wrapper. (Other ALiVE call sites use `parseNumber str`
                                    // because they read Edit attrs with typeName=NUMBER where Eden stores NUMBER and
                                    // parseNumber can't read that without the str() conversion; we're the opposite
                                    // case.)
                                    _casLogistics = parseNumber (((synchronizedObjects _logic) select _i) getvariable ["cas_logistics","0"]);
                                    _casLogisticsSource = parseNumber (((synchronizedObjects _logic) select _i) getvariable ["cas_logisticssource","0"]);

                                    // Same check the transport branch below already does. Without it a
                                    // mistyped or mod-dependent classname gave a callsign in the support
                                    // menu that never produced an aircraft, and said nothing. (#1035)
                                    if (isClass (configFile >> "CfgVehicles" >> _type)) then {
                                        _casArray = [_position,_direction, _type, _callsign, _id,_code,_height,_casLogistics,_casLogisticsSource];
                                        _casArrays pushback _casArray;
                                    } else {
                                        [
                                            "COMBAT SUPPORT - CAS %1 ignored: vehicle class '%2' is unavailable. Load its required mod or select an available vehicle.",
                                            _callsign, _type
                                        ] call ALiVE_fnc_dump;
                                    };
                                };
                                case ("ALiVE_SUP_TRANSPORT") : {
                                    private ["_position","_callsign","_type","_slingloading","_containers","_tasks"];

                                    _position = getposATL ((synchronizedObjects _logic) select _i);
                                    _callsign = ((synchronizedObjects _logic) select _i) getvariable ["transport_callsign","RODEO TWO"];
                                    _type = ((synchronizedObjects _logic) select _i) getvariable ["transport_type","B_Heli_Transport_01_camo_F"];
                                    // custom classname override always wins when filled
                                    private _typeCustom = [((synchronizedObjects _logic) select _i) getvariable ["transport_type_custom",""], " ", ""] call CBA_fnc_replace;
                                    if (_typeCustom != "") then { _type = _typeCustom };
                                    _heightset = ((synchronizedObjects _logic) select _i) getvariable ["transport_height","0"];
                                    _height = parsenumber(_heightset);
                                    _direction =  getDir ((synchronizedObjects _logic) select _i);
                                    private _synced = [(synchronizedObjects _logic) select _i, _callsign, "air", "TRANS"] call _fnc_syncedAsset;
                                    if (!isNull _synced) then { ([_synced] call _fnc_placed) params ["_pp", "_pd"]; _position = +_pp; _type = typeOf _synced; _direction = _pd };
                                    // one placed flying comes back on the ground below, as before: its height is kept only on a deck or roof
                                    if (!isNull _synced && {!isTouchingGround _synced}) then { _position set [2, 0] };
                                    _code = ((synchronizedObjects _logic) select _i) getvariable ["transport_code",""];
                                    _code = [_code,"this","(_this select 0)"] call CBA_fnc_replace;


                                    _slingloading = ((synchronizedObjects _logic) select _i) getvariable ["transport_slingloading",true];
                                    // Defensive coercion for the upstream attrs. When the PBO is binarised by
                                    // Mikero (the usual production pipeline) Eden returns _slingloading as BOOL
                                    // and _containers as NUMBER, matching the defaults and expected downstream
                                    // usage (`!_slingloading`, `_containers > 0`). When the PBO is packed without
                                    // binarisation (AddonBuilder -packonly, used for fast dev iteration) Eden
                                    // returns these as STRING ("0"/"1"). The isEqualType guards here no-op on
                                    // binarised builds and only trigger on the un-binarised dev path.
                                    if !(_slingloading isEqualType true) then { _slingloading = parseNumber format ["%1", _slingloading] > 0; };
                                    _containers = ((synchronizedObjects _logic) select _i) getvariable ["transport_containers",0];
                                    if !(_containers isEqualType 0) then { _containers = parseNumber format ["%1", _containers]; };
                                    // Military Logistics Simulation module attrs - Combo without typeName, Eden
                                    // always returns STRING. Bare parseNumber handles STRING directly.
                                    _transportLogistics = parseNumber (((synchronizedObjects _logic) select _i) getvariable ["transport_logistics","0"]);
                                    _transportLogisticsSource = parseNumber (((synchronizedObjects _logic) select _i) getvariable ["transport_logisticssource","0"]);

                                    // Eden Combo attribute round-trips the Yes/No choice as a
                                    // STRING in SQM ("true"/"false"). getVariable returns that
                                    // string verbatim, and the `!` below throws
                                    // "Type String, expected Bool" on load. Normalise to Bool
                                    // once here so downstream consumers (_tasks switch below
                                    // and the transport FSM at line ~473) receive a clean Bool.
                                    if (_slingloading isEqualType "") then {
                                        _slingloading = (_slingloading == "true");
                                    };

                                    LOG(_slingloading);

                                    if (!_slingloading) then {
                                        _tasks = DEFAULT_TRANSPORT_TASKS - ["Slingload","Unhook"];
                                    } else {
                                        _tasks = DEFAULT_TRANSPORT_TASKS;
                                    };

                                    if (isClass (configFile >> "CfgVehicles" >> _type)) then {
                                        _transportArray = [_position,_direction,_type, _callsign,_tasks,_code,_height,_slingloading, _containers,_transportLogistics,_transportLogisticsSource];
                                        _transportArrays pushback _transportArray;
                                    } else {
                                        [
                                            "COMBAT SUPPORT - Transport %1 ignored: vehicle class '%2' is unavailable. Load its required mod or select an available vehicle.",
                                            _callsign, _type
                                        ] call ALiVE_fnc_dump;
                                    };
                                };
                                // Ground transport (#690): [pos, dir, class, callsign, code, logistics, logistics source, disarm chance, road check]
                                case ("ALiVE_SUP_GROUND") : {
                                    private _m = (synchronizedObjects _logic) select _i;
                                    private _gType = _m getVariable ["ground_type", "B_Truck_01_covered_F"];
                                    private _gCustom = [_m getVariable ["ground_type_custom", ""], " ", ""] call CBA_fnc_replace;
                                    if (_gCustom != "") then { _gType = _gCustom };
                                    private _gCallsign = _m getVariable ["ground_callsign", "MULE ONE"];
                                    private _gCode = [_m getVariable ["ground_code", ""], "this", "(_this select 0)"] call CBA_fnc_replace;
                                    // Combo and Edit attributes come back as strings ("0"/"1", "70"), or as
                                    // numbers on a binarised build: read either
                                    private _num = { if (_this isEqualType 0) then { _this } else { parseNumber format ["%1", _this] } };
                                    private _gLogistics = ((_m getVariable ["ground_logistics", "0"]) call _num) > 0;
                                    private _gSource = (_m getVariable ["ground_logisticssource", "0"]) call _num;
                                    private _gChance = (_m getVariable ["ground_disarm_chance", "70"]) call _num;
                                    private _gCheck = ((_m getVariable ["ground_mine_check", "1"]) call _num) > 0;
                                    // #1146: seconds a road patrol stops at each end; empty or not a number gives 30
                                    private _gWaitRaw = _m getVariable ["ground_patrol_wait", "30"];
                                    private _gWait = if (_gWaitRaw isEqualType "" && {(_gWaitRaw splitString " ") isEqualTo []}) then { 30 } else { _gWaitRaw call _num };
                                    _gWait = (_gWait max 0) min 600;
                                    private _gPos = getPosATL _m;
                                    private _gDir = getDir _m;
                                    // The synced transport players took in an earlier session (#1202) stays theirs where Player
                                    // Logistics put it back: its Eden crew go, and a new one of its class comes from its base
                                    {
                                        private _took = _x;
                                        { if (!isPlayer _x) then { _took deleteVehicleCrew _x } } forEach crew _took;
                                        ([_took] call _fnc_placed) params ["_tp", "_td"];
                                        _gPos = +_tp; _gType = typeOf _took; _gDir = _td;
                                        ["COMBAT SUPPORT - %1's %2 at %3 was taken by players, so it stays theirs and a new one comes from its base", _gCallsign, typeOf _took, mapGridPosition _took] call ALiVE_fnc_dump;
                                    } forEach (((synchronizedObjects _m) apply { vehicle _x }) select { alive _x && {_x isKindOf "LandVehicle"} && {_x getVariable ["ALiVE_CS_takenByPlayers", false]} });
                                    private _synced = [_m, _gCallsign, "ground", "GROUND"] call _fnc_syncedAsset;
                                    if (!isNull _synced) then { ([_synced] call _fnc_placed) params ["_pp", "_pd"]; _gPos = +_pp; _gType = typeOf _synced; _gDir = _pd };
                                    if (isClass (configFile >> "CfgVehicles" >> _gType)) then {
                                        _groundArrays pushBack [_gPos, _gDir, _gType, _gCallsign, _gCode, _gLogistics, _gSource, _gChance, _gCheck, _gWait];
                                    } else {
                                        ["COMBAT SUPPORT - Ground transport %1 ignored: vehicle class '%2' is unavailable. Load its required mod or select an available vehicle.", _gCallsign, _gType] call ALiVE_fnc_dump;
                                    };
                                };
                                case ("ALiVE_sup_artillery") : {
                                    private ["_position","_callsign","_type"];

                                    _position = getposATL ((synchronizedObjects _logic) select _i);
                                    _callsign = ((synchronizedObjects _logic) select _i) getvariable ["artillery_callsign","FOX SEVEN"];
                                    _class = ((synchronizedObjects _logic) select _i) getvariable ["artillery_type","B_MBT_01_arty_F"];
                                    // custom classname override always wins when filled
                                    private _classCustom = [((synchronizedObjects _logic) select _i) getvariable ["artillery_type_custom",""], " ", ""] call CBA_fnc_replace;
                                    if (_classCustom != "") then { _class = _classCustom };
                                    // A gun synced to this artillery module is the battery: its group is taken
                                    // over where it stands, whatever class the module names. Without one the
                                    // battery is built at the module, adopting only a gun of its class within
                                    // 5 m of it. sys_profile leaves synced guns to Combat Support.
                                    private _gun = [(synchronizedObjects _logic) select _i, _callsign, "gun", "ARTY"] call _fnc_syncedAsset;
                                    if (!isNull _gun) then { _position = getPosATL _gun; _class = typeOf _gun };
                                    _setherounds = ((synchronizedObjects _logic) select _i) getvariable ["artillery_he","30"];
                                    _setillumrounds = ((synchronizedObjects _logic) select _i) getvariable ["artillery_illum","30"];
                                    _setsmokerounds = ((synchronizedObjects _logic) select _i) getvariable ["artillery_smoke","30"];
                                    _setwprounds = ((synchronizedObjects _logic) select _i) getvariable ["artillery_wp","30"];
                                    _setguidedrounds = ((synchronizedObjects _logic) select _i) getvariable ["artillery_guided","30"];
                                    _setclusterrounds = ((synchronizedObjects _logic) select _i) getvariable ["artillery_cluster","30"];
                                    _setlgrounds = ((synchronizedObjects _logic) select _i) getvariable ["artillery_lg","30"];
                                    _setminerounds = ((synchronizedObjects _logic) select _i) getvariable ["artillery_mine","30"];
                                    _setatminerounds = ((synchronizedObjects _logic) select _i) getvariable ["artillery_atmine","30"];
                                    _setrocketrounds = ((synchronizedObjects _logic) select _i) getvariable ["artillery_rockets","16"];

                                    _direction =  getDir ((synchronizedObjects _logic) select _i);
                                    _code = ((synchronizedObjects _logic) select _i) getvariable ["artillery_code",""];
                                    _code = [_code,"this","(_this select 0)"] call CBA_fnc_replace;

                                    _herounds = parsenumber(_setherounds);
                                    _illumrounds = parsenumber(_setillumrounds);
                                    _smokerounds = parsenumber(_setsmokerounds);
                                    _wprounds = parsenumber(_setwprounds);
                                    _guidedrounds = parsenumber(_setguidedrounds);
                                    _clusterrounds = parsenumber(_setclusterrounds);
                                    _lgrounds = parsenumber(_setlgrounds);
                                    _minerounds = parsenumber(_setminerounds);
                                    _atminerounds = parsenumber(_setatminerounds);
                                    _rocketrounds = parsenumber(_setrocketrounds);

                                    _he = ["HE",_herounds];
                                    _illum = ["ILLUM",_illumrounds];
                                    _smoke = ["SMOKE",_smokerounds];
                                    _wp = ["WP",_wprounds];
                                    _guided = ["SADARM",_guidedrounds];
                                    _cluster = ["CLUSTER",_clusterrounds];
                                    _lg = ["LASER",_lgrounds];
                                    _mine = ["MINE",_minerounds];
                                    _atmine = ["AT MINE",_atminerounds];
                                    _rockets = ["ROCKETS", _rocketrounds];

                                   _ordnance = [_he,_illum,_smoke,_wp,_guided,_cluster,_lg,_mine,_atmine, _rockets];
                                    // Military Logistics Simulation module attrs - Combo without typeName, Eden
                                    // always returns STRING. Bare parseNumber handles STRING directly.
                                    _artyLogistics = parseNumber (((synchronizedObjects _logic) select _i) getvariable ["artillery_logistics","0"]);
                                    _artyLogisticsSource = parseNumber (((synchronizedObjects _logic) select _i) getvariable ["artillery_logisticssource","0"]);

                                    // Whether this battery may relocate to a new firing position when a
                                    // target is out of range. Combined at use-time with a config check -
                                    // an emplaced gun stays put no matter what this says.
                                    // Defaults to 0 (off), matching the module default, so a mission
                                    // saved before this setting existed keeps its old behaviour.
                                    _artyRelocate = parseNumber (((synchronizedObjects _logic) select _i) getvariable ["artillery_relocate","0"]);

                                    // As above. An artillery classname that does not resolve produced a
                                    // callsign with no battery behind it. (#1035)
                                    // The mortar teams are CfgGroups names, not vehicles, and the battery
                                    // builder below has its own case for them, so they pass too; the
                                    // vehicle check alone threw them out with a log line.
                                    if (isClass (configFile >> "CfgVehicles" >> _class) || {_class in ["BUS_Support_Mort","BUS_MotInf_MortTeam","OIA_MotInf_MortTeam","OI_support_Mort","HAF_MotInf_MortTeam","HAF_Support_Mort"]}) then {
                                        _artyArray = [_position,_class, _callsign,3,_ordnance,_code,_artyLogistics,_artyLogisticsSource,_artyRelocate,_gun];
                                        _artyArrays pushback _artyArray;
                                    } else {
                                        [
                                            "COMBAT SUPPORT - Artillery %1 ignored: vehicle class '%2' is unavailable. Load its required mod or select an available vehicle.",
                                            _callsign, _class
                                        ] call ALiVE_fnc_dump;
                                    };
                                };
                            };
                        };

                        SUP_CASARRAYS  = _casArrays; PublicVariable "SUP_CASARRAYS";
                        SUP_TRANSPORTARRAYS  = _transportArrays; PublicVariable "SUP_TRANSPORTARRAYS";
                        SUP_ARTYARRAYS = _artyArrays; PublicVariable "SUP_ARTYARRAYS";
                        SUP_GROUNDARRAYS = _groundArrays; PublicVariable "SUP_GROUNDARRAYS";

                        {
                            NEO_radioLogic setVariable [format ["NEO_radioTrasportArray_%1", _x], [],true];
                            NEO_radioLogic setVariable [format ["NEO_radioCasArray_%1", _x], [],true];
                            NEO_radioLogic setVariable [format ["NEO_radioArtyArray_%1", _x], [],true];
                            NEO_radioLogic setVariable [format ["NEO_radioGroundArray_%1", _x], [],true];
                        } foreach _sides;

                        private ["_t", "_c", "_a"];
                        _t = [];
                        _c = [];
                        _a = [];

                        // #887 - a synced editor asset can already be profiled (the
                        // editor-unit sweep runs before this module inits). A profiled
                        // support asset belongs to the AI commander and drives off on
                        // its orders while also serving player calls. Forget any such
                        // profiles, and mark the asset so no later profile sweep
                        // captures it and other modules recognise the ownership.
                        private _fnc_shieldFromProfiler = {
                            params ["_veh", "_grp"];
                            if (!isNil "ALIVE_profileHandler") then {
                                {
                                    private _profileID = _x getVariable ["profileID", ""];
                                    if (_profileID != "") then {
                                        private _profile = [ALIVE_profileHandler, "getProfile", _profileID] call ALIVE_fnc_profileHandler;
                                        if (!isNil "_profile") then {
                                            [ALIVE_profileHandler, "unregisterProfile", _profile] call ALIVE_fnc_profileHandler;
                                        };
                                        _x setVariable ["profileID", nil];
                                    };
                                } forEach ([_veh] + (crew _veh));
                            };
                            _veh setVariable ["ALIVE_CombatSupport", true];
                            _veh setVariable ["ALIVE_profileIgnore", true];
                            if (!isNull _grp) then { _grp setVariable ["ALIVE_profileIgnore", true]; };
                        };

                        // [position, airport id] -> [takeoff spot, heading], or [] to leave the plane where it is. Only an
                        // airfield whose taxi-off route is 2 points (the runway, end to end) gives a spot, and only for a
                        // plane more than 40 m off that line: elsewhere the engine has a route from the stand.
                        private _fnc_casRunwayStart = {
                            params ["_pos", "_airport"];
                            private _cfg = configFile >> "CfgWorlds" >> worldName;
                            if (_airport > 0) then {
                                private _secondary = _cfg >> "SecondaryAirports";
                                _cfg = if (_airport <= count _secondary) then { _secondary select (_airport - 1) } else { configNull };
                            };
                            if (isNull _cfg) exitWith { [] };
                            private _route = getArray (_cfg >> "ilsTaxiOff");
                            if (count _route != 4) exitWith { [] };
                            private _a = [_route select 0, _route select 1, 0];
                            private _b = [_route select 2, _route select 3, 0];
                            private _len = _a distance2D _b;
                            if (_len < 300) exitWith { [] };
                            private _along = _a vectorFromTo _b;
                            private _rel = [_pos select 0, _pos select 1, 0] vectorDiff _a;
                            private _t = ((_rel vectorDotProduct _along) max 0) min _len;
                            if (((_a vectorAdd (_along vectorMultiply _t)) distance2D _pos) < 40) exitWith { [] };
                            private _nearB = (_pos distance2D _b) < (_pos distance2D _a);
                            private _from = [_a, _b] select _nearB;
                            private _to = [_b, _a] select _nearB;
                            private _heading = _from getDir _to;
                            [_from getPos [30, _heading], _heading]
                        };


                        // Transport

                        {
                            private ["_pos", "_dir", "_type", "_callsign", "_tasks", "_code","_Height","_side","_slingloading","_cont"];
                            // the height is kept when it stands on something (a carrier deck, a rooftop pad): set to 0 it
                            // came back on the sea floor or inside the building
                            _pos = _x select 0; if ((_pos select 2) < 1.5) then { _pos set [2, 0] };
                            _dir = _x select 1;
                            _type = _x select 2;
                            _callsign = toUpper (_x select 3);
                            _tasks = _x select 4;
                            _code =  _x select 5;
                            _height = _x select 6;
                            _slingloading = _x select 7;
                            _cont = _x select 8;

                            _transportfsm = "\x\alive\addons\sup_combatSupport\scripts\NEO_radio\fsms\transport.fsm";
                            _faction = gettext(configfile >> "CfgVehicles" >> _type >> "faction");
                            _side = getNumber(configfile >> "CfgVehicles" >> _type >> "side");

                            switch (_side) do {
                                case 0 : {_side = EAST};
                                case 1 : {_side = WEST};
                                case 2 : {_side = RESISTANCE};
                                default {_side = EAST};
                            };

                            private ["_veh","_grp","_crew"];

                            _veh = vehicles select { alive _x && {(_x getVariable ["ALiVE_CS_syncedFor", ""]) == "TRANS|" + _callsign} };
                            // one synced straight to the module may have rolled away since its position was read, or another of its type
                            // may have rolled onto that spot: the aircraft registered under this callsign is the one to use
                            if (_veh isEqualTo []) then {
                                _veh = vehicles select { alive _x && {(_x getVariable ["ALiVE_CS_placedFor_TRANS", ""]) == _callsign} };
                                if (count _veh > 1) then { _veh = [_veh, [_pos], { _x distance2D _input0 }, "ASCEND"] call BIS_fnc_sortBy };
                            };
                            if (_veh isEqualTo []) then { _veh = nearestObjects [ASLToAGL ATLToASL _pos, [_type], 5] };

                            if (count _veh == 0) then {
                                _grp = createGroup _side;
                                _grp setVariable ["ALIVE_profileIgnore", true];
                                _veh = createVehicle [_type, _pos, [], 0, "CAN_COLLIDE"];
                                _veh setVariable ["ALIVE_CombatSupport", true]; _veh setVariable ["ALIVE_profileIgnore", true]; // before its crew: the profiler must not take it in that gap (#1210)
                                if (!isNil "ALiVE_SYS_LOGISTICS") then { [ALiVE_SYS_LOGISTICS, "ownedClean", _veh] call ALiVE_fnc_logistics }; // a copy an older save made of it goes (#1210)
                                // made on a slope its stand is moved off below (NEO_fnc_csClearStand): held still until then. Left to itself, a
                                // Blackfoot on Quickstart's 18 degree CAS stand slid down the hill and was destroyed (6 Dec)
                                if (_height <= 0 && {(_pos select 2) < 1.5} && {((surfaceNormal _pos) select 2) < 0.985}) then { _veh enableSimulationGlobal false };
                                _veh setDir _dir;
                                _veh setPosATL _pos;

                                If(_height > 0) then {_veh setposasl [getposASL _veh select 0, getposASL _veh select 1, _height]; _veh setVelocity [0,0,-1]} else {_veh setPosATL _pos};

                                createVehicleCrew _veh;
                                _crew = crew _veh;
                                _crew joinSilent _grp;
                                _grp addVehicle _veh;

                             } else {
                                _veh = _veh select 0;
                                // an empty aircraft placed for it gets its crew here
                                if (isNull driver _veh) then {
                                    _grp = createGroup _side;
                                    _grp setVariable ["ALIVE_profileIgnore", true];
                                    createVehicleCrew _veh;
                                    (crew _veh) joinSilent _grp;
                                    _grp addVehicle _veh;
                                } else {
                                    // one placed with a crew serves its crew's side, as a ground transport does
                                    _side = side group driver _veh;
                                };
                                _grp = group (driver _veh);
                            };

                            // kept out of other AI mods (LAMBS, VCOM) under Guard, as the rest of ALiVE's groups are
                            ["guard", [group driver _veh]] call ALiVE_fnc_modConflicts;

                            [_veh, _grp] call _fnc_shieldFromProfiler;

                            _ffvTurrets = [_type,true,true,false,true] call ALIVE_fnc_configGetVehicleTurretPositions;
                            _gunnerTurrets = [_type,false,true,true,true] call ALIVE_fnc_configGetVehicleTurretPositions;
                            _ffvTurrets = _ffvTurrets - _gunnerTurrets;

                            if(count _ffvTurrets > 0) then
                            {
                                for "_i" from 0 to (count _ffvTurrets)-1 do
                                    {
                                          _turretPath = _ffvTurrets call BIS_fnc_arrayPop;
                                         [_veh turretUnit _turretPath] join grpNull;
                                         deleteVehicle (_veh turretUnit _turretPath);
                                    };
                            };

                             _veh lockDriver true;
                            [_grp,0] setWaypointPosition [(getPos _veh),0];

                            _codeArray = [_code, ";"] call CBA_fnc_split;
                            {
                                if (_x != "") then {
                                    [_veh, _x] spawn {
                                        private ["_veh", "_spawn"];
                                        _veh = _this select 0;
                                        _spawn = compile(_this select 1);
                                        [_veh] spawn _spawn;
                                    };
                                };
                            } forEach _codeArray;

                            //Set Group ID
                            [[(units _grp select 0),_callsign], "fnc_setGroupID", false, false] spawn BIS_fnc_MP;

                            // its stand off every taxi route (NEO_fnc_csClearStand), and the aircraft on it
                            if (_height <= 0) then {
                                _pos = [_veh, _pos, _callsign] call NEO_fnc_csClearStand;
                                _dir = _veh getVariable ["NEO_csStandDir", _dir];
                                // released just before the move, not after it: released after, the aircraft was put on its stand while held, and
                                // the game threw it 20 m up as it let go, killing one of its crew (6 Dec)
                                if (!simulationEnabled _veh) then { _veh enableSimulationGlobal true };
                                [_veh, _pos, _dir] call NEO_fnc_csToStand;
                            };

                            // Check vehicle can slingload
                            private "_slingvalue";
                            _slingvalue = [(configFile >> "CfgVehicles" >> _type >> "slingLoadMaxCargoMass")] call ALiVE_fnc_getConfigValue;
                            if (!isNil "_slingvalue" && _slingloading) then {
                                _slingloading = _slingvalue > 0;
                            } else {
                                _slingloading = false;
                            };

                            // Spawn containers and cargo nets if slingloading is enabled?
                            if (_cont > 0) then {
                                private ["_containers"];
                                _containers = [ALIVE_factionDefaultContainers,_faction,[]] call ALIVE_fnc_hashGet;

                                if(count _containers == 0) then {
                                    _containers = [ALIVE_sideDefaultContainers,str(_side),[]] call ALIVE_fnc_hashGet;
                                    ["Combat Support", _faction, "containers", str _side] call ALiVE_fnc_reportVanillaFallback;
                                };

                                If (count _containers > 0) then {

                                    for "_i" from 1 to _cont do {
                                        private ["_veh","_position","_container"];
                                        _container = selectRandom _containers;
                                        _position = [
                                            _pos,
                                            (sizeOf _type),
                                            (sizeOf _type) + (sizeOf _container) * 2,
                                            (sizeOf _container),
                                            0,
                                            0.5,
                                            0,
                                            [],
                                            [_pos getpos [25, random(360)],
                                            _pos getpos [25, random(360)]]
                                        ] call bis_fnc_findSafePos;
                                        _veh = createVehicle [_container, _position, [], 5, "NONE"];
                                    };

                                };

                            };

                            // set ownership flag for other modules
                            _veh setVariable ["ALIVE_CombatSupport", true];
                            if (!isNil "ALiVE_SYS_LOGISTICS") then { [ALiVE_SYS_LOGISTICS, "ownedClean", _veh] call ALiVE_fnc_logistics }; // a copy an older save made of it goes (#1210)
                            _veh setVariable ["NEO_transportAvailableTasks", _tasks, true];

                            // Military Logistics Simulation settings.
                            private _logisticsEnabled = if (count _x > 9) then {(_x select 9) > 0} else {false};
                            private _logisticsSource = if (count _x > 10) then {_x select 10} else {0};
                            _veh setVariable ["ALIVE_logistics_enabled", _logisticsEnabled, true];
                            _veh setVariable ["ALIVE_logistics_source", _logisticsSource, true];

                            private _fsmHandle = [_veh, _grp, _callsign, _pos, _dir, _height, _type, CS_RESPAWN,_code, _audio, _slingloading] execFSM _transportfsm;

                            _t = NEO_radioLogic getVariable [format ["NEO_radioTrasportArray_%1", _side], []];
                            _t pushback ([_veh, _grp, _callsign, _fsmHandle]);

                            NEO_radioLogic setVariable [format ["NEO_radioTrasportArray_%1", _side], _t,true];

                        } forEach SUP_TRANSPORTARRAYS;

                        // Ground transport (#690): each one is listed for its own side and every friendly side
                        {
                            _x params ["_gPos", "_gDir", "_gType", "_gCallsign", "_gCode", "_gLogistics", "_gSource", "_gChance", "_gCheck", ["_gWait", 30]];
                            _gPos = +_gPos; if ((_gPos select 2) < 1.5) then { _gPos set [2, 0] }; // a deck or pier height is kept
                            [_gType, _gPos, _gDir, toUpper _gCallsign, _gCode, [_gLogistics, _gSource, _gChance, _gCheck, _gWait]] call NEO_fnc_groundSpawn;
                        } forEach SUP_GROUNDARRAYS;

                        // CAS

                        {
                            private ["_pos", "_dir", "_type", "_callsign", "_airport", "_code","_side"];
                            // the height is kept when it stands on something (a carrier deck, a rooftop pad): set to 0 it
                            // came back on the sea floor or inside the building
                            _pos = _x select 0; if ((_pos select 2) < 1.5) then { _pos set [2, 0] };
                            _dir = _x select 1;
                            _type = _x select 2;
                            _callsign = toUpper (_x select 3);
                            _airport = _x select 4;
                            _code = _x select 5;
                            _height = _x select 6;

                            _faction = gettext(configfile >> "CfgVehicles" >> _type >> "faction");
                            _side = getNumber(configfile >> "CfgVehicles" >> _type >> "side");
                            _casfsm = "\x\alive\addons\sup_combatSupport\scripts\NEO_radio\fsms\cas.fsm";

                            switch (_side) do {
                                case 0 : {_side = EAST};
                                case 1 : {_side = WEST};
                                case 2 : {_side = RESISTANCE};
                                default {_side = EAST};
                            };

                            private ["_veh","_grp","_crew"];

                            _veh = vehicles select { alive _x && {(_x getVariable ["ALiVE_CS_syncedFor", ""]) == "CAS|" + _callsign} };
                            // one synced straight to the module may have rolled away since its position was read, or another of its type
                            // may have rolled onto that spot: the aircraft registered under this callsign is the one to use
                            if (_veh isEqualTo []) then {
                                _veh = vehicles select { alive _x && {(_x getVariable ["ALiVE_CS_placedFor_CAS", ""]) == _callsign} };
                                if (count _veh > 1) then { _veh = [_veh, [_pos], { _x distance2D _input0 }, "ASCEND"] call BIS_fnc_sortBy };
                            };
                            if (_veh isEqualTo []) then { _veh = nearestObjects [ASLToAGL ATLToASL _pos, [_type], 5] };

                            if (count _veh == 0) then {
                                _grp = createGroup _side;
                                _grp setVariable ["ALIVE_profileIgnore", true];
                                _veh = createVehicle [_type, _pos, [], 0, "CAN_COLLIDE"];
                                _veh setVariable ["ALIVE_CombatSupport", true]; _veh setVariable ["ALIVE_profileIgnore", true]; // before its crew: the profiler must not take it in that gap (#1210)
                                if (!isNil "ALiVE_SYS_LOGISTICS") then { [ALiVE_SYS_LOGISTICS, "ownedClean", _veh] call ALiVE_fnc_logistics }; // a copy an older save made of it goes (#1210)
                                // made on a slope its stand is moved off below (NEO_fnc_csClearStand): held still until then. Left to itself, a
                                // Blackfoot on Quickstart's 18 degree CAS stand slid down the hill and was destroyed (6 Dec)
                                if (_height <= 0 && {(_pos select 2) < 1.5} && {((surfaceNormal _pos) select 2) < 0.985}) then { _veh enableSimulationGlobal false };
                                _veh setDir _dir;
                                _veh setPosATL _pos;

                                If(_height > 0) then {_veh setposasl [getposASL _veh select 0, getposASL _veh select 1, _height]; _veh setVelocity [0,0,-1]} else {_veh setPosATL _pos};

                                if (getNumber(configFile >> "CfgVehicles" >> _type >> "isUav") == 1) then {
                                    createVehicleCrew _veh;
                                } else {
                                    createVehicleCrew _veh;
                                    _crew = crew _veh;
                                    _crew joinSilent _grp;
                                    _grp addVehicle _veh;
                                };
                             } else {
                                _veh = _veh select 0;
                                // an empty aircraft placed for it gets its crew here
                                if (isNull driver _veh) then {
                                    createVehicleCrew _veh;
                                    if (getNumber (configFile >> "CfgVehicles" >> _type >> "isUav") != 1) then {
                                        _grp = createGroup _side;
                                        _grp setVariable ["ALIVE_profileIgnore", true];
                                        (crew _veh) joinSilent _grp;
                                        _grp addVehicle _veh;
                                    };
                                } else {
                                    // one placed with a crew serves its crew's side, as a ground transport does
                                    _side = side group driver _veh;
                                };
                                _grp = group (driver _veh);
                            };

                            // kept out of other AI mods (LAMBS, VCOM) under Guard, as the rest of ALiVE's groups are
                            ["guard", [group driver _veh]] call ALiVE_fnc_modConflicts;

                            [_veh, _grp] call _fnc_shieldFromProfiler;

                                _ffvTurrets = [_type,true,true,false,true] call ALIVE_fnc_configGetVehicleTurretPositions;
                                _gunnerTurrets = [_type,false,true,true,true] call ALIVE_fnc_configGetVehicleTurretPositions;
                                _ffvTurrets = _ffvTurrets - _gunnerTurrets;

                           if(count _ffvTurrets > 0) then
                            {
                                for "_i" from 0 to (count _ffvTurrets)-1 do
                                    {
                                          _turretPath = _ffvTurrets call BIS_fnc_arrayPop;
                                         [_veh turretUnit _turretPath] join grpNull;
                                         deleteVehicle (_veh turretUnit _turretPath);
                                    };
                            };


                             // a two-seater's back-seat pylons (the S.O.G. F-4C's bombs) go to the pilot, who flies the attack
                             [_veh] call NEO_fnc_casPylonsToPilot;
                             _veh lockDriver true;
                            [_grp,0] setWaypointPosition [(getPos _veh),0];


                            _codeArray = [_code, ";"] call CBA_fnc_split;
                            {
                                if (_x != "") then {
                                    [_veh, _x] spawn {
                                        private ["_veh", "_spawn"];
                                        _veh = _this select 0;
                                        _spawn = compile(_this select 1);
                                        // After cas.fsm's first state, which refuels, re-arms and repairs the aircraft and
                                        // sets this variable in the same go. Started at once, the mission maker's code
                                        // raced that reset, so an ammo or fuel change of theirs held only if it ran
                                        // second (F296). Bounded, so a state machine that never starts can't hold it.
                                        private _by = time + 30;
                                        waitUntil { sleep 0.2; isNull _veh || {!isNil {_veh getVariable "ALIVE_CombatSupport_Base"}} || {time > _by} };
                                        [_veh] spawn _spawn;
                                    };
                                };
                            } forEach _codeArray;

                            // Set Group ID
                            [[(units _grp select 0),_callsign], "fnc_setGroupID", false, false] spawn BIS_fnc_MP;

                            // set ownership flag for other modules
                            _veh setVariable ["ALIVE_CombatSupport", true];

                            // Military Logistics Simulation settings.
                            private _logisticsEnabled = if (count _x > 7) then {(_x select 7) > 0} else {false};
                            private _logisticsSource = if (count _x > 8) then {_x select 8} else {0};
                            _veh setVariable ["ALIVE_logistics_enabled", _logisticsEnabled, true];
                            _veh setVariable ["ALIVE_logistics_source", _logisticsSource, true];

                            // A plane that starts on the ground at an airfield whose only taxi route is the runway itself
                            // (Kunduz River's main field) has no way from its stand to the runway, so it drives cross-country
                            // into whatever is in the way. It starts on the runway instead, at the end nearer its stand and
                            // facing down it; an A-10 lifted off cleanly from either end there. A plane already on the
                            // runway, or at an airfield with a real taxi route, stays where it was put.
                            private _onRunwayStart = false;
                            if (_veh isKindOf "Plane" && {_height <= 0} && {(_pos select 2) < 1.5} && {_airport >= 0} && {_airport < 100}) then {
                                private _start = [_pos, _airport] call _fnc_casRunwayStart;
                                if (_start isNotEqualTo []) then {
                                    _onRunwayStart = true;
                                    _pos = _start select 0;
                                    _dir = _start select 1;
                                    // held since it was made on a slope (above): released before the move, as on its stand below
                                    if (!simulationEnabled _veh) then { _veh enableSimulationGlobal true };
                                    _veh setVelocity [0, 0, 0];
                                    _veh setDir _dir;
                                    _veh setPosATL _pos;
                                    _veh setVectorUp [0, 0, 1];
                                };
                            };

                            // its stand off every taxi route (NEO_fnc_csClearStand), and the aircraft on it: the hold's snap-back
                            // and a respawn both use this stand
                            if (!_onRunwayStart && {_height <= 0}) then {
                                _pos = [_veh, _pos, _callsign] call NEO_fnc_csClearStand;
                                _dir = _veh getVariable ["NEO_csStandDir", _dir];
                                // released just before the move, not after it: released after, the aircraft was put on its stand while held, and
                                // the game threw it 20 m up as it let go, killing one of its crew (6 Dec)
                                if (!simulationEnabled _veh) then { _veh enableSimulationGlobal true };
                                [_veh, _pos, _dir] call NEO_fnc_csToStand;
                            };

                            //FSM
                            private _fsmHandle = [_veh, _grp, _callsign, _pos, _airport, _dir, _height, _type, CS_RESPAWN, _code, _audio] execFSM _casfsm;

                            _c = NEO_radioLogic getVariable [format ["NEO_radioCasArray_%1", _side], []];
                            _c pushback ([_veh, _grp, _callsign, _fsmHandle]);

                            NEO_radioLogic setVariable [format ["NEO_radioCasArray_%1", _side], _c,true];

                        } forEach SUP_CASARRAYS;



                        // ARTY

                        {
                            private ["_pos", "_class", "_callsign", "_unitCount", "_rounds", "_code", "_roundsUnit", "_roundsAvailable", "_canMove", "_units", "_grp", "_vehDir","_tempclass","_side","_artyBatteries"];
                            _pos = _x select 0; _pos set [2, 0];
                            _class = _x select 1;
                            _callsign = toUpper (_x select 2);
                            _unitCount = round (_x select 3); if (_unitCount > 4) then { _unitCount = 4 }; if (_unitCount < 1) then { _unitCount = 1 };
                            _rounds = _x select 4;
                            _code = _x select 5;
                            
                        ["CS - _class: %1, _callsign: %2, _unitCount: %3, _rounds: %4",_class, _callsign, _unitCount, _rounds] call ALiVE_fnc_dump;             
                            

                            if (_class in ["BUS_Support_Mort","BUS_MotInf_MortTeam","OIA_MotInf_MortTeam","OI_support_Mort","HAF_MotInf_MortTeam","HAF_Support_Mort"]) then {
                                // Force _unitCount to 1 to prevent spawning 3x3 units when _class is from CfgGroups
                                _unitCount = 1;
                                private _letter = _class select [0,1];

                                switch (_letter) do {
                                    case "O" : {_tempclass = "O_Mortar_01_F"};
                                    case "B" : {_tempclass = "B_Mortar_01_F"};
                                    case "H" : {_tempclass = "I_Mortar_01_F"};
                                    default {_tempclass = "B_Mortar_01_F"};
                                };

                                _side = getNumber(configfile >> "CfgVehicles" >> _tempclass >> "side");
                            } else {
                                _side = getNumber(configfile >> "CfgVehicles" >> _class >> "side");
                            };

                            switch (_side) do {
                                case 0 : {_side = EAST};
                                case 1 : {_side = WEST};
                                case 2 : {_side = RESISTANCE};
                                default {_side = EAST};
                            };

                            if (!isNil "_tempclass") then {
                                _roundsUnit = _tempclass call ALiVE_fnc_GetArtyRounds;
                            } else {
                                _roundsUnit = _class call ALiVE_fnc_GetArtyRounds;
                            };

                            if (missionNamespace getVariable ["ALiVE_sup_combatsupport_debug", false]) then { ["CS - _roundsUnit: %1",_roundsUnit] call ALiVE_fnc_dump; };


                            _roundsAvailable = [];
                            // Can this battery physically reposition? Derived from config, not from a
                            // hardcoded class list. The old list named only vanilla + SPE classes, so
                            // EVERY modded piece (RHS, CUP, 3CB) was treated as immobile - including
                            // self-propelled guns like the M109, which obviously can drive.
                            private _fnc_canRelocate = {
                                params ["_c"];
                                // Not a CfgVehicles class -> a group entry (infantry mortar team); they walk.
                                if (isNull (configFile >> "CfgVehicles" >> _c)) exitWith { true };
                                // Anything with a road speed drives itself.
                                if ((getNumber (configFile >> "CfgVehicles" >> _c >> "maxSpeed")) > 0) exitWith { true };
                                // Static mortars are man-portable; other emplaced guns are not.
                                (_c isKindOf "StaticMortar")
                            };
                            // Mission-maker switch (Allow Repositioning) AND physical capability.
                            // Opt-in: the array default matches the module default of off, so an
                            // array built before this field existed leaves the battery as it was.
                            _canMove = ([_class] call _fnc_canRelocate) && {(_x param [8,0]) > 0};
                            _units = [];
                            _artyBatteries = [];
                            _vehDir = 0;

                            private ["_veh","_grp","_crew"];

                            // Guns an older save had kept: Player Logistics saved the guns made below, and its load made them again
                            // at each start, on the battery's spots. They piled up at each restart, and one standing on the spot
                            // below was taken as the whole battery (Kellys Heroes, 9 Dec: 18 M109s at 062116, FOX EIGHT down to
                            // one gun). Once the load is done, any the load made there goes, unless it was placed in Eden or players
                            // have used it: taken (#1202), bought, kept for players (#1210), someone in it, ACE cargo or anything
                            // placed on it, or moved since the load put it back
                            // 60 m: each gun goes 15 m from the battery, and up to 40 m further when its spot is taken, as the old
                            // copies took them; two batteries can share the ground (Kellys Heroes: FOX SEVEN and EIGHT, 50 m across)
                            // a synced gun is waited for longer: its base is where the load puts it (#1343)
                            private _syncedGun = _x param [9, objNull];
                            private _loadBy = [180, 600] select (!isNull _syncedGun);
                            // turned off, Player Logistics loads nothing and there is nothing to wait for
                            if (!isNil "ALiVE_SYS_LOGISTICS" && {!((ALiVE_SYS_LOGISTICS getVariable ["DISABLELOG", false]) isEqualTo true)}) then {
                                waitUntil { sleep 1; (missionNamespace getVariable ["ALiVE_sys_logistics_LOADED", false]) isEqualTo true || {time > _loadBy} };
                                private _old = (nearestObjects [_pos, [_class], 60]) select {
                                    private _id = _x getVariable ["ALiVE_sys_logistics_ID", ""];
                                    private _rec = if (_id isEqualType "" && {_id != ""} && {!isNil "ALiVE_sys_logistics_STORE"}) then { [ALiVE_sys_logistics_STORE, _id] call ALiVE_fnc_HashGet } else { nil };
                                    !isNil "_rec"
                                    && {(_x getVariable ["ALiVE_sys_logistics_MADE", false]) isEqualTo true}
                                    && {!((_x getVariable ["ALiVE_sys_logistics_START", false]) isEqualTo true)}
                                    && {!((_x getVariable ["ALiVE_sys_logistics_KEEP", false]) isEqualTo true)}
                                    && {(_x getVariable ["ALiVE_recruitedVehicleBy", ""]) isEqualTo ""}
                                    && {!((_x getVariable ["ALIVE_CombatSupport", false]) isEqualTo true)}
                                    && {!((_x getVariable ["ALiVE_CS_takenByPlayers", false]) isEqualTo true)}
                                    && {(crew _x) isEqualTo []}
                                    && {(_x getVariable ["ace_cargo_loaded", []]) isEqualTo []}
                                    && {((_x getVariable ["ALiVE_sys_logistics_CARGO_PLACED", []]) select { !isNull _x }) isEqualTo []}
                                    && {(attachedObjects _x) isEqualTo []}
                                    && {
                                        private _at = [_rec, "ALiVE_SYS_LOGISTICS_POSITION", []] call ALiVE_fnc_HashGet;
                                        _at isEqualType [] && {count _at >= 2} && {(_x distance2D _at) < 5}
                                    }
                                };
                                {
                                    ["COMBAT SUPPORT - Artillery %1: removed a %2 at %3 that an older save had kept at the battery's spot (%4, %5 m away), so its own guns are made there", _callsign, typeOf _x, mapGridPosition _x, mapGridPosition _pos, round (_x distance2D _pos)] call ALiVE_fnc_dump;
                                    [ALiVE_SYS_LOGISTICS, "removeObject", [_x]] call ALiVE_fnc_logistics;
                                    deleteVehicle _x;
                                } forEach _old;
                                if (_old isNotEqualTo []) then { sleep 0.5 };
                            };

                            _veh = nearestObjects [_pos, [_class], 5];
                            // the gun synced to the module, wherever it stands: the load above can have moved it to its saved spot since
                            // its position was read. Not found there, a new battery was built beside it. Where it stands is its base, as
                            // when it relocates (#1343)
                            if (!isNull _syncedGun && {alive _syncedGun}) then {
                                _veh = [_syncedGun];
                                _pos = getPosATL _syncedGun; _pos set [2, 0];
                            };
                            
    
                             if (_class == "SPE_leFH18" && _side != playerSide) then {
                             	 if (count _veh > 0) then {_veh = _veh select 0; _grp = group _veh} else {_veh = nil; _grp = createGroup playerSide};
                             } else {
                               if (count _veh > 0) then {_veh = _veh select 0; _grp = group _veh} else {_veh = nil; _grp = createGroup _side; _grp setVariable ["ALIVE_profileIgnore", true]};
                             };
                             // an empty gun placed for the battery gets its crew here, in a group of the
                             // battery's side (an enemy-side leFH18 serves the players, as above)
                             if (!isNil "_veh" && {(crew _veh) isEqualTo []}) then {
                                 createVehicleCrew _veh;
                                 if ((crew _veh) isEqualTo []) exitWith {
                                     ["COMBAT SUPPORT - Artillery %1: the %2 has no crew and none could be made for it", _callsign, _class] call ALiVE_fnc_dump;
                                 };
                                 if (isNull _grp) then { _grp = createGroup ([_side, playerSide] select (_class == "SPE_leFH18" && {_side != playerSide})) };
                                 (crew _veh) joinSilent _grp;
                             };
                             

                            if (!isNil "_veh") then {
                                [_veh, _grp] call _fnc_shieldFromProfiler;
                                [_veh] call NEO_fnc_artyKeepRounds;
                                // a gun already in the mission is adopted, not made, so its crew is guarded here, as the
                                // crews made below are
                                ["guard", [_grp]] call ALiVE_fnc_modConflicts;
                            };

                            if (isnil "_veh") then {
                                private ["_vehPos","_i"];
                                for "_i" from 1 to _unitCount do
                                {
                                    private ["_veh","_sptarr"];
                                    _vehPos = _pos getPos [15, _vehDir]; _vehPos set [2, 0];
                                    // Each gun goes on the nearest clear ground to its spot. A spot another battery's gun already stands
                                    // on (two batteries 30 m apart share one) threw one gun off and its crew got out; a spot on a fence
                                    // destroyed the gun as it was made (Operation Cobra's third US mortar, on barbed wire, 29 Nov).
                                    // _tempclass is nil for a battery of its own class: read only when set
                                    private _room = _vehPos findEmptyPosition [0, 40, if (isNil "_tempclass") then { _class } else { _tempclass }];
                                    if (_room isNotEqualTo []) then { _vehPos = _room; _vehPos set [2, 0] };

                                    if (isNil "_tempclass") then {
                                        _veh = createVehicle [_class, _vehPos, [], 0, "CAN_COLLIDE"];
                                        _veh setVariable ["ALIVE_CombatSupport", true]; _veh setVariable ["ALIVE_profileIgnore", true]; // before its crew: the profiler must not take it in that gap (#1210)
                                        _artyBatteries pushback _veh;
                                    } else {
                                        _veh = createVehicle [_tempclass, _vehPos, [], 0, "CAN_COLLIDE"];
                                        _veh setVariable ["ALIVE_CombatSupport", true]; _veh setVariable ["ALIVE_profileIgnore", true]; // before its crew: the profiler must not take it in that gap (#1210)
                                        _artyBatteries pushback _veh;
                                    };
                                    [_veh] call NEO_fnc_artyKeepRounds;
                                    _veh setDir _vehDir;
                                    _veh setPosATL _vehPos;
                                    _veh lock true;
                                    _vehDir = _vehDir + 90;


                                   // ["fnc_combatsupport.sqf - playerSide: %1, _side: %2", playerSide, _side] call ALiVE_fnc_dump;
                                    if (_class == "SPE_leFH18" && _side != playerSide) then {
                                    	
																				// create crew members for the vehicle
																				_vehicleKind = _class call ALIVE_fnc_vehicleGetKindOf;
																				_crew = "SPE_57mm_M1" call ALIVE_fnc_configGetVehicleCrew;
																				_vehiclePositions = [_class] call ALIVE_fnc_configGetVehicleEmptyPositions;
																			//	["fnc_combatsupport.sqf - _vehiclePositions: %1", _vehiclePositions] call ALiVE_fnc_dump; 
																				_countCrewPositions = 0;

																				// count all non cargo positions except "StaticWeapon"
																				_crewCountPositions = count _vehiclePositions;
																				 if (_vehicleKind != "StaticWeapon") then {
																				 	_crewCountPositions = count _vehiclePositions -3;
																				 };
																				
																			//	 ["fnc_combatsupport.sqf - _crewCountPositions: %1, _vehiclePositions: %2", _crewCountPositions, _vehiclePositions] call ALiVE_fnc_dump; 
																				 
																				for "_i" from 0 to _crewCountPositions -1  do {
																				    _countCrewPositions = _countCrewPositions + (_vehiclePositions select _i);
																				};
																				
																		//	 ["fnc_combatsupport.sqf - _countCrewPositions: %1", _countCrewPositions] call ALiVE_fnc_dump; 	
	
																			_vehicleUnits = [];          
                                    	for "_i" from 0 to _countCrewPositions -1 do {
                                    	   _vehicleCrewUnit = _grp createUnit [_crew, getPosATL _veh, [], 0, "FORM"];
                                    	//   ["fnc_combatsupport.sqf - _vehicleCrewUnit: %1, typeName _vehicleCrewUnit", _vehicleCrewUnit, typeName _vehicleCrewUnit] call ALiVE_fnc_dump; 
                                    	   _vehicleUnits pushback _vehicleCrewUnit;
                                    	}; 
                                    	
                                    	//	["fnc_combatsupport.sqf - _vehicleUnits: %1", _vehicleUnits] call ALiVE_fnc_dump; 
  
																					_assignments = [[],[],[],[],[],[]];
																					for "_i" from 0 to (count _vehiclePositions)-1 do {   
																					  if (_vehiclePositions select _i >0) then {
																					  	for "_z" from 0 to (_vehiclePositions select _i) -1 do {
																					  		 (_assignments select _i) append [(_vehicleUnits select 0)];
																					  	   _vehicleUnits deleteAt 0;
																					  	};
																					  	_vehicleUnits sort true; 
																					  };  
																					};   
																		/*		 	
																		["fnc_combatsupport.sqf - _assignments: %1", _assignments] call ALiVE_fnc_dump; 	    
																	  ["fnc_combatsupport.sqf - _vehicleUnits: %1", _vehicleUnits] call ALiVE_fnc_dump; 	           	
																		*/
                                    _result = [_assignments, _veh] call ALIVE_fnc_vehicleMoveIn;
                                    	 
                                    	
                                    } else {
                                      createVehicleCrew _veh;
                                    };
																		  
                                    
                                    _crew = crew _veh;
                                    _crew joinSilent _grp;
                                    _grp addVehicle _veh;

                                    // set ownership flag for other modules
                                    _veh setVariable ["ALIVE_CombatSupport", true];
                                    // the crews stay on the server, where the battery's missions are run: a crew member out of the gun
                                    // used to take the whole battery to a headless client
                                    { _x setVariable ["ALiVE_ignore_HC", true, true] } forEach _crew;

                                    // kept out of other AI mods (LAMBS, VCOM) under Guard, as the rest of ALiVE's groups are
                                    ["guard", [group driver _veh]] call ALiVE_fnc_modConflicts;

                                    [_veh, _grp] call _fnc_shieldFromProfiler;

                                    if (_i == 1) then {leader _grp setRank "CAPTAIN"};

                                    // Add leader and assistant if a mortar weapon, in order to use BIS pack and unpack functions
                                    if (_class in ["O_Mortar_01_F", "B_Mortar_01_F","I_Mortar_01_F","BUS_Support_Mort","BUS_MotInf_MortTeam","OIA_MotInf_MortTeam","OI_support_Mort","HAF_MotInf_MortTeam","HAF_Support_Mort"]) then {
                                        private ["_tl","_sl","_newgrp","_cars"];
                                        private _prefix = _class select [0,1];

                                        if (_prefix == "H") then {
                                            _prefix = "I";
                                        };

                                        _tl = format ["%1_soldier_TL_F", _prefix];
                                        _sl = format ["%1_soldier_F", _prefix];
                                        _newgrp = [_vehPos, _side, [_tl, _sl],[],[],[],[],[],_vehDir] call BIS_fnc_spawnGroup;
                                        // Flagged like the gun, or the AI Distributor hands the battery to a
                                        // headless client over these 2 on foot.
                                        { _x setVariable ["ALIVE_CombatSupport", true] } forEach (units _newgrp);
                                        (units _newgrp) joinSilent _grp;
                                        ["guard", [_grp]] call ALiVE_fnc_modConflicts;

                                        _sptarr = _grp getVariable ["supportWeaponArray",[]];
                                        _sptarr pushback _veh;
                                        _grp setvariable ["supportWeaponArray", _sptarr];
                                    };

                                    _units pushback _veh;
                                };
                                if (_class in ["BUS_MotInf_MortTeam","OIA_MotInf_MortTeam","HAF_MotInf_MortTeam"]) then {
                                    _cars = [2, faction (leader _grp),"Car"] call ALiVE_fnc_findVehicleType;
                                    if (count _cars > 0) then {
                                        for "_i" from 1 to ceil((count (units _grp))/4) do {
                                            private "_car";
                                            _car = createVehicle [_cars select 0, [position (leader _grp),1,100,1,0,4,0] call bis_fnc_findSafePos, [], 0, "NONE"];
                                            _car setVariable ["ALIVE_CombatSupport", true]; _car setVariable ["ALIVE_profileIgnore", true]; // before its crew: the profiler must not take it in that gap (#1210)
                                            _grp addVehicle _car;
                                            _artyBatteries pushback _car;
                                        };
                                    };
                                };
                                // As the Eden branch below sets it: a fire mission splits its rounds over
                                // this many guns and a mortar team's unpack waits for this many tubes, so
                                // the default of 3 left a 1-tube team firing a third of every mission.
                                _grp setVariable ["supportWeaponCount",count _units];
                            } else {
                                // A soldier on foot is his own vehicle, so beside an emplaced gun such as a
                                // mortar he counted as a gun, and so did a truck with the team's driver in
                                // it: every mission's rounds were split over things that can't fire them.
                                // For an emplaced gun only emplaced guns count. A self-propelled battery
                                // keeps everyone in the list: its move orders go to that list, and a
                                // leader left out of them would call his guns back.
                                private _emplaced = _veh isKindOf "StaticWeapon";
                                {
                                    private _v = vehicle _x;
                                    // one of a synced gun's battery is saved as the gun is (#1343)
                                    if (!isNull _syncedGun && {!(_v isKindOf "CAManBase")}) then { _v setVariable ["ALiVE_CS_syncedGroup", true] };
                                    // Every member keeps the lock and the flag, counted or not: the AI
                                    // Distributor hands a group to a headless client when any member's
                                    // vehicle lacks the flag, and the battery can't fire from there.
                                    _v lock true;
                                    _v setVariable ["ALIVE_CombatSupport", true];
                                    if ((!_emplaced || {_v isKindOf "StaticWeapon"}) && {!(_v in _units)}) then {
                                        _units pushback _v;
                                    };
                                } foreach units _grp;
                                _grp setVariable ["supportWeaponCount",count _units];

                                // The Code field runs on the vehicles in this list, and only the branch
                                // that spawns guns filled it, so an adopted gun never ran it. The vehicles
                                // counted above go in: the guns alone beside an emplaced gun, every
                                // vehicle of a self-propelled battery.
                                {
                                    if !(_x isKindOf "CAManBase") then {
                                        _artyBatteries pushBack _x;
                                    };
                                } forEach _units;
                            };

                            { _x setVariable ["NEO_radioArtyModule", [leader _grp, _callsign], true] } forEach _units;

                            [_grp,0] setWaypointPosition [_pos,0];
                            [[(units _grp select 0),_callsign], "fnc_setGroupID", false, false] spawn BIS_fnc_MP;


                            _codeArray = [_code, ";"] call CBA_fnc_split;
                            {
                                _vehicle = _x;
                                {
                                    if (_x != "") then {
                                        [_vehicle, _x] spawn {
                                            private ["_vehicle", "_spawn"];
                                            _vehicle = _this select 0;
                                            _spawn = compile(_this select 1);
                                            [_vehicle] spawn _spawn;
                                        };
                                    };
                                } forEach _codeArray;
                            } forEach _artyBatteries;

                            // #950 - the guns exist by now, so re-ask with a live one.
                            // The classname scan further up runs before they spawn, and
                            // rocket artillery mounts its launcher at spawn - so that
                            // scan resolves no ordnance and the tablet comes up empty.
                            // An Eden-placed gun adopted through the nearestObjects
                            // branch is asked itself: it is the module's own class,
                            // where the first vehicle of its group may not be.
                            // Only overwrite on a real answer: never let a gun the
                            // classname scan already resolved lose its rounds here.
                            private _probeGun = if (!isNil "_veh") then {
                                _veh
                            } else {
                                if (count _artyBatteries > 0) then { _artyBatteries select 0 } else { objNull }
                            };
                            if (!isNull _probeGun) then {
                                private _liveRounds = _probeGun call ALiVE_fnc_GetArtyRounds;
                                if !(_liveRounds isEqualTo []) then {
                                    _roundsUnit = _liveRounds;
                                    ["CS - _roundsUnit (live gun): %1",_roundsUnit] call ALiVE_fnc_dump;
                                };
                            };

                            // #1129 - Spearhead's Calliope answers CLUSTER only: each M8 rocket is a carrier that
                            // becomes one shell. Missions stock it with Number of ROCKET Rounds, which then offered
                            // nothing, so a gun whose sole round is such a salvo takes that count too (fired from
                            // the same magazine by ALIVE_fnc_getArtyMagazineType).
                            if (_roundsUnit isEqualTo ["CLUSTER"]) then {
                                private _salvoMags = (([_class, typeOf _probeGun] select (!isNull _probeGun)) call ALIVE_fnc_getArtyMagazines) select { ["ROCKET SALVO", _x] call ALIVE_fnc_isMagazineOfOrdnanceType };
                                if (_salvoMags isNotEqualTo []) then {
                                    _roundsUnit = ["CLUSTER", "ROCKETS"];
                                    ["CS - _roundsUnit (rocket salvo, #1129): %1",_roundsUnit] call ALiVE_fnc_dump;
                                };
                            };

                            //Validate rounds
                            {
                                if ((_x select 0) in _roundsUnit) then
                                {
                                    _roundsAvailable pushback _x;
                                };
                            } forEach _rounds;

                            // a missile launcher (the MK41 VLS, 23 Oct): no more rounds than the missiles it carries, and
                            // nobody takes it over with a UAV terminal (it's a UAV to the game), which would leave the
                            // radio unable to fire it and its count wrong
                            if (!isNull _probeGun) then {
                                _roundsAvailable = [_probeGun, _artyBatteries + [_probeGun], _roundsAvailable] call NEO_fnc_artyLauncherSetup;
                            };

                            if (missionNamespace getVariable ["ALiVE_sup_combatsupport_debug", false]) then { ["CS - _roundsAvailable: %1",_roundsAvailable] call ALiVE_fnc_dump; };

                            leader _grp setVariable ["NEO_radioArtyBatteryRounds", _roundsAvailable, true];

                            // Military Logistics Simulation settings.
                            private _logisticsEnabled = if (count _x > 6) then {(_x select 6) > 0} else {false};
                            private _logisticsSource = if (count _x > 7) then {_x select 7} else {0};
                            // Store default rounds for resupply service to restore.
                            private _defaultRounds = +_roundsAvailable;
                            // Set on each tank vehicle in the battery.
                            {
                                _x setVariable ["ALIVE_logistics_enabled", _logisticsEnabled, true];
                                _x setVariable ["ALIVE_logistics_source", _logisticsSource, true];
                                _x setVariable ["ALIVE_resupply_defaultRounds", _defaultRounds, true];
                            } forEach _units;
                            // Also set on leader - the registry keys artillery by leader _grp, not by vehicle,
                            // and NEO_radioArtyBatteryRounds is tracked on the leader.
                            private _leader = leader _grp;
                            _leader setVariable ["ALIVE_logistics_enabled", _logisticsEnabled, true];
                            _leader setVariable ["ALIVE_logistics_source", _logisticsSource, true];
                            _leader setVariable ["ALIVE_resupply_defaultRounds", _defaultRounds, true];
                            // Store a ref to a primary vehicle so the watchdog can read fuel/damage off the tank
                            // and the service fn can rearm it, not the soldier leader.
                            if (count _units > 0) then {
                                _leader setVariable ["ALIVE_resupply_primaryVehicle", _units select 0, true];
                            };

                            // Keep the battery on its emplacement unless repositioning was
                            // allowed. The battery FSM sets COMBAT / RED so the guns engage
                            // freely, and Arma reads COMBAT as licence to manoeuvre - so a
                            // self-propelled piece drives off looking for a better spot. It
                            // was measured 167m from its emplacement with waypoint 1/1 still
                            // current, so nothing had re-tasked it; the crew simply drove.
                            // Towed and static pieces never showed this because they cannot
                            // move at all.
                            //
                            // Disabling PATH stops the driver plotting anywhere while leaving
                            // the turret, tracking and firing untouched. Same idea as the
                            // mortar teams, which disable movement on the gunner and
                            // assistant when a tube is set up.
                            if (!_canMove) then {
                                {
                                    _x disableAI "PATH";
                                } forEach (units _grp);
                            };

                            //FSM
                            private _fsmHandle = [_units, _grp, _callsign, _pos, _roundsAvailable, _canMove, _class, leader _grp, _code, _audio, _side] execFSM "\x\alive\addons\sup_combatSupport\scripts\NEO_radio\fsms\alivearty.fsm";

                            _a = NEO_radioLogic getVariable [format ["NEO_radioArtyArray_%1", _side], []];
                            _a pushback ([leader _grp, _grp, _callsign, _units, _roundsAvailable, _fsmHandle]);

                            NEO_radioLogic setVariable [format ["NEO_radioArtyArray_%1", _side], _a, true];

                            // A player's battery is expected to hold its emplacement. It has been seen
                            // hundreds of metres from where it was placed with no known cause - the
                            // battery's own scatter is only 20-50m and the relocate branch is gated, so
                            // neither accounts for it. Report a drift once per excursion with enough
                            // state (waypoint, behaviour, combat mode) to identify what moved it, rather
                            // than discovering it after the fact with the evidence gone.
                            [_grp, _callsign, +_pos, _class] spawn {
                                params ["_grp","_callsign","_origin","_class"];
                                private _reported = false;
                                while {!isNull _grp && {count (units _grp) > 0}} do {
                                    sleep 30;
                                    private _ldr = leader _grp;
                                    if (!isNull _ldr && {alive _ldr}) then {
                                        private _drift = (getPosATL _ldr) distance2D _origin;
                                        if (_drift > 100 && {!_reported}) then {
                                            _reported = true;
                                            ["CS ARTY DRIFT - battery %1 (%2) is %3m from its emplacement. origin=%4 now=%5 waypoint=%6/%7 behaviour=%8 combatMode=%9 canFire=%10",
                                                _callsign, _class, round _drift, _origin, getPosATL _ldr,
                                                currentWaypoint _grp, count (waypoints _grp),
                                                behaviour _ldr, combatMode _grp, canFire (vehicle _ldr)] call ALiVE_fnc_dumpR;
                                        };
                                        // Re-arm once it settles back, so a repeat excursion is reported too.
                                        if (_drift <= 100) then { _reported = false; };
                                    };
                                };
                            };

                        } forEach SUP_ARTYARRAYS;




                        for "_i" from 0 to ((count _sides)-1) do {
                            _sideIn = _sides select _i;

                            {
                                if (!(_sideIn == _x) && {(_sideIn getfriend _x >= 0.6)} && {NEO_radioLogic getVariable ["combatsupport_sharefriendly", true]}) then {
                                    private ["_sideInArray","_xArray"];
                                    _sideInArray = NEO_radioLogic getVariable format["NEO_radioTrasportArray_%1", _sideIn];
                                    _xArray = NEO_radioLogic getVariable format["NEO_radioTrasportArray_%1", _x];

                                    if (count _xArray > 0) then {
                                        _add = [];
                                        {
                                            _vehicle = _x select 0;
                                            if (({_vehicle == _x select 0} count _sideInArray) == 0) then {
                                                _add pushback _x;
                                            };
                                        } foreach _xArray;
                                        NEO_radioLogic setVariable [format ["NEO_radioTrasportArray_%1", _sideIn], _sideInArray + _add,true];
                                    };

                                    private ["_sideInArray","_xArray"];
                                    _sideInArray = NEO_radioLogic getVariable format["NEO_radioCasArray_%1", _sideIn];
                                    _xArray = NEO_radioLogic getVariable format["NEO_radioCasArray_%1", _x];

                                    if (count _xArray > 0) then {
                                        _add = [];
                                        {
                                            _vehicle = _x select 0;
                                            if (({_vehicle == _x select 0} count _sideInArray) == 0) then {
                                                _add pushback _x;
                                            };
                                        } foreach _xArray;
                                        NEO_radioLogic setVariable [format ["NEO_radioCasArray_%1", _sideIn], _sideInArray + _add,true];
                                    };

                                    private ["_sideInArray","_xArray"];
                                    _sideInArray = NEO_radioLogic getVariable format["NEO_radioArtyArray_%1", _sideIn];
                                    _xArray = NEO_radioLogic getVariable format["NEO_radioArtyArray_%1", _x];

                                    if (count _xArray > 0) then {
                                        _add = [];
                                        {
                                            _vehicle = _x select 0;
                                            if (({_vehicle == _x select 0} count _sideInArray) == 0) then {
                                                _add pushback _x;
                                            };
                                        } foreach _xArray;
                                        NEO_radioLogic setVariable [format ["NEO_radioArtyArray_%1", _sideIn], _sideInArray + _add,true];
                                    };
                                };
                            } foreach _sides;
                        };

                        // --- Military Logistics Simulation: start watchdog ---
                        // The watchdog scans NEO_radio per-side arrays each tick, so respawned
                        // assets are picked up automatically. No static registry to maintain here.
                        missionNamespace setVariable ["ALIVE_resupply_activeCount", 0, true];

                        if (["ALiVE_mil_logistics"] call ALIVE_fnc_isModuleAvailable) then {
                            [] spawn ALIVE_fnc_resupplyWatchdog;
                        } else {
                            ["CS WARNING: Military Logistics Simulation requires a Military Logistics module to be placed in the mission - watchdog not started."] call ALiVE_fnc_dump;
                        };

                        private _findVehicleTypeFactions = [];
                        {
                            private _class = _x param [2, ""];
                            if (_class != "") then {
                                _findVehicleTypeFactions pushBackUnique getText (configFile >> "CfgVehicles" >> _class >> "faction");
                            };
                        } forEach (SUP_CASARRAYS + SUP_TRANSPORTARRAYS + SUP_GROUNDARRAYS);
                        {
                            private _class = _x param [1, ""];
                            if (_class != "") then {
                                _findVehicleTypeFactions pushBackUnique getText (configFile >> "CfgVehicles" >> _class >> "faction");
                            };
                        } forEach SUP_ARTYARRAYS;
                        [_findVehicleTypeFactions] call ALiVE_fnc_initFindVehicleTypeCache;

                        //Now PV the logic to all clients indicate its ready
                        _logic setVariable ["init", true,true];
                        publicVariable "NEO_radioLogic";
                   };

                // and wait for game logic to initialise
                waitUntil {!isNil "NEO_radioLogic" && {NEO_radioLogic getVariable ["init", false]}};

                /*
                VIEW - purely visual
                */
                //if there is a real screen it must be a player so hand out the actions and menu items
                if (hasInterface) then {    
                    // Client interface install moved to ALIVE_fnc_combatSupportAddClientMenu
                    // so JIP / late-join clients (which never run this one-shot module pass)
                    // can install it too via XEH_postInit -- otherwise only players present
                    // at mission start get the support tablet menu (#940).
                    call ALIVE_fnc_combatSupportAddClientMenu;
                };
            };
        case "destroy": {
                if (isServer) then {
                        // if server
                        _logic setVariable ["super", nil];
                        _logic setVariable ["class", nil];
                        _logic setVariable ["init", nil];
                        // and publicVariable to clients
                        NEO_radioLogic = _logic;
                        publicVariable "NEO_radioLogic";
                };

                if(hasInterface) then {

                };
        };
        default {
                private["_err"];
                _err = format["%1 does not support %2 operation", _logic, _operation];
                ERROR_WITH_TITLE(str _logic,_err);
        };
};
