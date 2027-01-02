#include "\x\alive\addons\sup_command\script_component.hpp"
SCRIPT(commandHandler);

/* ----------------------------------------------------------------------------
Function: MAINCLASS
Description:
Server side command handling

Parameters:
Nil or Object - If Nil, return a new instance. If Object, reference an existing instance.
String - The selected function
Array - The selected parameters

Returns:
Any - The new instance or the result of the selected function and parameters

Attributes:


Examples:
(begin example)
// create a command handler
_logic = [nil, "create"] call ALiVE_fnc_commandHandler;

// init command handler
_result = [_logic, "init"] call ALiVE_fnc_commandHandler;

(end)

See Also:

Author:
SpyderBlack / ARJay
Jman

Peer reviewed:
nil
---------------------------------------------------------------------------- */

#define SUPERCLASS  ALiVE_fnc_baseClassHash
#define MAINCLASS   ALiVE_fnc_commandHandler

private ["_result"];

TRACE_1("groupHandler - input",_this);

params [
    ["_logic", objNull, [objNull,[]]],
    ["_operation", "", [""]],
    ["_args", objNull, [objNull,[],"",0,true,false]]
];

#define MTEMPLATE "ALiVE_COMMANDHANDLER_%1"

// Only the server, or a player's tablet through ALiVE_fnc_SCOMTabletEventToServer, may drive the
// handler. That route checks who sent the event and marks its scope; nothing in ALiVE remote-executes
// the handler itself. A client that calls it directly, which a mission allowing remote calls to any
// function would let through, could otherwise change a group's leader, rewrite its waypoints or put
// a unit into it, as none of those operations look at who asked.
if (isRemoteExecuted && {remoteExecutedOwner != 2} && {isNil "_ALiVE_scomTabletCaller"}) exitWith {
    ["ALiVE Command - refused %1 from a direct remote call by client %2", _operation, remoteExecutedOwner] call ALiVE_fnc_dump;
};

switch(_operation) do {

    case "destroy": {

        [_logic, "debug", false] call MAINCLASS;
        if (isServer) then {
            [_logic, "destroy"] call SUPERCLASS;
        };

    };

    case "debug": {

        private["_tasks"];

        if(typeName _args != "BOOL") then {
            _args = [_logic,"debug"] call ALiVE_fnc_hashGet;
        } else {
            [_logic,"debug",_args] call ALiVE_fnc_hashSet;
        };
        ASSERT_TRUE(typeName _args == "BOOL",str _args);

        _result = _args;

    };

    case "init": {

        if (isServer) then {

            // if server, initialise module game logic

            [_logic,"super"] call ALiVE_fnc_hashRem;
            [_logic,"class",MAINCLASS] call ALiVE_fnc_hashSet;

            // set defaults

            [_logic,"debug",false] call ALiVE_fnc_hashSet;

            if ([QMOD(sys_profile)] call ALiVE_fnc_isModuleAvailable) then {
                waituntil {!(isnil "ALiVE_profileSystemInit")};
            };

            // The handler is authoritative on dedicated servers as well as a
            // hosted session. UID ownership lets disconnect cleanup release only
            // this player's pin when several players use the same profile.
            if ((missionNamespace getVariable ["ALiVE_SCOMDisconnectEH",-1]) < 0) then {
                private _disconnectEH = addMissionEventHandler ["HandleDisconnect",{
                    params ["_unit","_id","_uid"];
                    if (_uid != "" && {!isNil "ALIVE_commandHandler"}) then {
                        // Capture the occupied role before the engine retires the
                        // disconnected player object. The asynchronous cleanup may
                        // otherwise run after that object has already become null.
                        private _disconnectState = [];
                        if (!isNull _unit) then {
                            private _vehicle = vehicle _unit;
                            private _vehicleRole = [];
                            if !(_vehicle isEqualTo _unit) then {
                                private _rowIndex = (fullCrew [_vehicle,"",false]) findIf {(_x select 0) isEqualTo _unit};
                                if (_rowIndex >= 0) then {
                                    private _row = (fullCrew [_vehicle,"",false]) select _rowIndex;
                                    _vehicleRole = [toLower (_row param [1,"",[""]]),_row param [2,-1,[0]],_row param [3,[],[[]]]];
                                };
                            } else {
                                _vehicle = objNull;
                            };
                            _disconnectState = [getPosATL _unit,getDir _unit,getUnitLoadout _unit,damage _unit,_vehicle,_vehicleRole,alive _unit];
                        };
                        [ALIVE_commandHandler,"opsCleanupJoin",[_uid,_unit,_disconnectState]] spawn ALiVE_fnc_commandHandler;
                    };
                    false
                }];
                missionNamespace setVariable ["ALiVE_SCOMDisconnectEH",_disconnectEH];
            };

            // Dedicated-server fallback for missions whose client respawn event
            // is delayed or replaced. The server waits until the new object has
            // a UID, then resumes any takeover session already owned by that UID.
            if ((missionNamespace getVariable ["ALiVE_SCOMSelectedPlayerEH",-1]) < 0) then {
                private _selectedPlayerEH = addMissionEventHandler ["OnUserSelectedPlayer",{
                    params ["_networkID","_playerObject"];
                    if (!isNull _playerObject && {!isNil "ALIVE_commandHandler"}) then {
                        [_playerObject] spawn {
                            params ["_playerObject"];
                            private _deadline = diag_tickTime + 20;
                            waitUntil {
                                sleep 0.05;
                                isNull _playerObject || {getPlayerUID _playerObject != ""} || {diag_tickTime >= _deadline}
                            };
                            if (!isNull _playerObject && {getPlayerUID _playerObject != ""} && {!isNil "ALIVE_commandHandler"}) then {
                                private _playerID = getPlayerUID _playerObject;
                                private _sessionKey = format ["opsInstantJoinSession_%1",_playerID];
                                private _session = [ALIVE_commandHandler,_sessionKey,[]] call ALiVE_fnc_hashGet;
                                if !(_session isEqualTo []) then {
                                    private _sessionPlayer = [_session,"player",objNull] call ALiVE_fnc_hashGet;
                                    private _status = [_session,"status",""] call ALiVE_fnc_hashGet;
                                    if (!(_playerObject isEqualTo _sessionPlayer) || {_status in ["AWAITING_RESPAWN","RESPAWN_PROCESSING","CHOOSING_REPLACEMENT"]}) then {
                                        [ALIVE_commandHandler,"opsJoinPlayerRespawned",[_playerID,_playerObject,objNull]] spawn ALiVE_fnc_commandHandler;
                                    };
                                };
                            };
                        };
                    };
                }];
                missionNamespace setVariable ["ALiVE_SCOMSelectedPlayerEH",_selectedPlayerEH];
            };

            TRACE_1("After module init",_logic);

        };

    };

    case "handleEvent": {

        // Joining, taking over and spectating wait on things, so they run in a script of their own. A spawned
        // script still counts as sent from the player's machine but doesn't see the mark the tablet's route
        // set, so it is named again here: what gets this far has already passed the check at the top.
        private _runOp = {
            [_logic, _this, _data] spawn {
                private _ALiVE_scomTabletCaller = objNull;
                _this call MAINCLASS;
            };
        };

        if (_args isEqualType []) then {

            _args params ["_type","_data"];

            private _debug = [_logic,"debug"] call ALiVE_fnc_hashGet;
            if (_debug) then {
                ["----------------------------------------------------------------------------------------"] call ALiVE_fnc_dump;
                ["Command Handler - %1 Event received", _type] call ALiVE_fnc_dump;
                _data call ALiVE_fnc_inspectArray;
            };

            switch (_type) do {

                case "INTEL_TYPE_SELECT": {

                    [_logic, "intelTypeSelected", _data] call MAINCLASS;

                };

                case "INTEL_OPCOM_SELECT": {

                    [_logic, "intelOPCOMSelected", _data] call MAINCLASS;

                };

                case "OPS_DATA_PREPARE": {

                    [_logic,"opsDataPrepare", _data] call MAINCLASS;

                };

                case "OPS_OPCOM_SELECT": {

                    [_logic,"opsOPCOMSelected", _data] call MAINCLASS;

                };

                case "OPS_GET_PROFILE": {

                    [_logic,"opsGetProfile", _data] call MAINCLASS;

                };

                case "OPS_GET_PROFILE_WAYPOINTS": {

                    [_logic,"opsGetProfileWaypoints", _data] call MAINCLASS;

                };

                case "OPS_CLEAR_PROFILE_WAYPOINTS": {

                    [_logic,"opsClearProfileWaypoints", _data] call MAINCLASS;

                };

                case "OPS_APPLY_PROFILE_WAYPOINTS": {

                    [_logic,"opsApplyProfileWaypoints", _data] call MAINCLASS;

                };

                case "OPS_JOIN_GROUP": {

                    private _playerID = if (_data isEqualType [] && {count _data > 0}) then {_data select 0} else {""};
                    [_logic,format ["opsInstantJoinCancelled_%1",_playerID],false] call ALiVE_fnc_hashSet;
                    "opsJoinGroup" call _runOp;

                };

                case "OPS_TAKEOVER_UNIT": {

                    "opsTakeoverUnit" call _runOp;

                };

                case "OPS_JOIN_HANDOFF_COMPLETE": {

                    "opsJoinHandoffComplete" call _runOp;

                };

                case "OPS_JOIN_PLAYER_KILLED": {

                    [_logic,"opsJoinPlayerKilled",_data] call MAINCLASS;

                };

                case "OPS_JOIN_PLAYER_RESPAWNED": {

                    "opsJoinPlayerRespawned" call _runOp;

                };

                case "OPS_CANCEL_JOIN_ACTIVE": {

                    private _playerID = if (_data isEqualType [] && {count _data > 0}) then {_data select 0} else {""};
                    [_logic,format ["opsInstantJoinCancelled_%1",_playerID],true] call ALiVE_fnc_hashSet;
                    "opsCancelJoinActive" call _runOp;

                };

                case "OPS_JOIN_RESTORE_COMPLETE": {

                    "opsJoinRestoreComplete" call _runOp;

                };

                case "OPS_CANCEL_JOIN_PREP": {

                    private _playerID = if (_data isEqualType [] && {count _data > 0}) then {_data select 0} else {""};
                    [_logic,format ["opsInstantJoinCancelled_%1",_playerID],true] call ALiVE_fnc_hashSet;
                    [_logic,"opsCancelJoinPrep", _data] call MAINCLASS;

                };

                case "OPS_SPECTATE_GROUP": {

                    "opsSpectateGroup" call _runOp;

                };

                case "OPS_LOCK_GROUP": {

                    [_logic,"opsLockGroup", _data] call MAINCLASS;

                };

                case "OPS_GET_OBJECTIVES": {

                    [_logic,"opsGetObjectives", _data] call MAINCLASS;

                };

                case "INTEL_GET_LOG": {

                    [_logic,"intelGetLog", _data] call MAINCLASS;

                };

                case "INTEL_GET_PICTURE": {

                    [_logic,"intelGetPicture", _data] call MAINCLASS;

                };

                case "INTEL_ORDER": {

                    [_logic,"intelOrder", _data] call MAINCLASS;

                };

                case "INTEL_GET_SETTINGS": {

                    [_logic,"intelSettings", _data] call MAINCLASS;

                };

                case "INTEL_CONTROL": {

                    [_logic,"intelControl", _data] call MAINCLASS;

                };

                case "INTEL_AIR_MINE": {

                    [_logic,"intelAirMine", _data] call MAINCLASS;

                };

                case "INTEL_AIR_CANCEL": {

                    [_logic,"intelAirCancel", _data] call MAINCLASS;

                };

                case "INTEL_WAR_GO": {

                    [_logic,"intelWarGo", _data] call MAINCLASS;

                };

                case "CMD_SEAT_STATUS": {

                    [_logic,"cmdSeatStatus", _data select [0, 1]] call MAINCLASS;

                };

                case "CMD_SEAT_TAKE": {

                    [_logic,"cmdSeatTake", _data select [0, 1]] call MAINCLASS;

                };

                case "CMD_SEAT_RELEASE": {

                    [_logic,"cmdSeatRelease", _data select [0, 2]] call MAINCLASS;

                };

                case "CMD_SEAT_OFFER": {

                    [_logic,"cmdSeatOffer", _data select [0, 2]] call MAINCLASS;

                };

                case "CMD_SEAT_ANSWER": {

                    [_logic,"cmdSeatAnswer", _data select [0, 2]] call MAINCLASS;

                };

                case "CMD_SEAT_DEPUTY": {

                    [_logic,"cmdSeatDeputy", _data select [0, 3]] call MAINCLASS;

                };

                case "OPS_ADD_OBJECTIVE": {

                    // a marker is only ever linked by the server's own marker watch
                    [_logic,"opsAddObjective", _data select [0, 4]] call MAINCLASS;

                };

                case "OPS_CANCEL_OBJECTIVE": {

                    [_logic,"opsCancelObjective", _data] call MAINCLASS;

                };

                case "OPS_MOVE_OBJECTIVE": {

                    [_logic,"opsMoveObjective", _data] call MAINCLASS;

                };

                default {

                    // every client-reachable event has an explicit case above; never
                    // forward an arbitrary client-supplied string as an operation name
                    // (would let a crafted event invoke "destroy" / "init" / "debug")

                    if (_debug) then {
                        ["Command Handler - unknown event type %1 dropped", _type] call ALiVE_fnc_dump;
                    };

                };

            };

        };

    };

    case "opsDataPrepare": {

        if (_args isEqualType []) then {

            _args params ["_playerID","_limit","_side","_faction"];

            private _debug = [_logic,"debug"] call ALiVE_fnc_hashGet;

            // never trust the client-sent limit/side/faction - a crafted event could
            // pass "ALL" to enumerate every commander. Re-derive from the caller.

            _limit = [_logic,"opsLimit","SIDE"] call ALiVE_fnc_hashGet;
            private _callerPlayer = [_playerID] call ALiVE_fnc_getPlayerByUID;
            if (isNull _callerPlayer) exitWith {};
            _side = [_logic,"opsPlayerSideText",_callerPlayer] call MAINCLASS;
            _faction = faction _callerPlayer;

            // get opcoms available by limit set on intel

            private _opcomData = [];

            if (!isnil "OPCOM_INSTANCES") then {
                {
                    private _opcom = _x;
                    private _opcomID = [_opcom,"opcomID"] call ALiVE_fnc_hashGet;
                    private _opcomName = [_opcom,"name"] call ALiVE_fnc_hashGet;
                    private _opcomSide = [_opcom,"side"] call ALiVE_fnc_hashGet;
					
                    switch(_limit) do {
                        case "SIDE": {
							private _opcomSide = [_opcom,"side"] call ALiVE_fnc_hashGet;
							
                            if (_side == _opcomSide) then {
                                _opcomData pushBack [_opcomID,_opcomName,_opcomSide];
                            };
                        };
                        case "FACTION": {
                            private _opcomFactions = [_opcom,"factions"] call ALiVE_fnc_HashGet;

                            if (_faction in _opcomFactions) then {
                                _opcomData pushBack [_opcomID,_opcomName,_opcomSide];
                            };
                        };
                        case "ALL": {
                            _opcomData pushBack [_opcomID,_opcomName,_opcomSide];
                        };
                    };
                } foreach OPCOM_INSTANCES;
            };

            // send the data back to the players SCOM tablet

            private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
            ["OPS_SIDES_AVAILABLE", [_playerID,_opcomData]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player];

        };

    };

    case "opsOPCOMSelected": {

        if (_args isEqualType []) then {

            _args params [["_playerID","",[""]],["_selOpcom",[],[[]]]];

            if (count _selOpcom < 3) exitWith {};

            private _selOpcomID = (_selOpcom select 0);
            private _side = (_selOpcom select 2);

            // authorize the caller for this commander before returning its group state
            private _opcom = [_logic,"opsFindOPCOM", _selOpcomID] call MAINCLASS;
            if !([_logic,"opsCallerAuthorizedForOpcom",[_playerID,_opcom,"opsLimit"]] call MAINCLASS) exitWith {
                private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
                ["OPS_GROUPS", [_playerID,_side,[]]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player];
            };
			
            // get groups state for the selected opcom

            private _groups = [];
            {
                private _opcom = _x;
                private _opcomID = [_opcom,"opcomID"] call ALiVE_fnc_hashGet;

                if (_selOpcomID == _opcomID) then {
		        private _opcomFactions = [_opcom,"factions"] call ALiVE_fnc_hashGet;
		        // Under an Ops Limit of Faction a player can only order their own faction's groups
		        // (opsCallerAuthorizedForProfile), so only those are listed.
		        if (([_logic,"opsLimit","SIDE"] call ALiVE_fnc_hashGet) == "FACTION") then {
		            private _caller = [_playerID] call ALiVE_fnc_getPlayerByUID;
		            _opcomFactions = _opcomFactions select { !isNull _caller && {_x == faction _caller} };
		        };
		        // Every faction's profiles go into one lookup first, so each unit type is ONE list covering
		        // them all. It was 8 lists per faction, and the tablet reads 8, so a commander's second
		        // faction was never listed.
		        private _ownProfiles = createHashMap;
		        {
		            { _ownProfiles set [_x, true] } forEach ([MOD(profileHandler),"getProfilesByFaction", _x] call ALiVE_fnc_profileHandler);
		        } foreach _opcomFactions;

				{
							
					private _data = [];
					private _typeUnits = [_opcom,_x, []] call ALiVE_fnc_HashGet;

					{
						if (_x in _ownProfiles) then {

							private _profile = [MOD(profileHandler),"getProfile", _x] call ALiVE_fnc_profileHandler;

							if (!isnil "_profile") then {
								// Some OPCOM vehicle buckets contain the vehicle profile ID.
								// Tablet orders operate on entity/group profiles, so resolve the
								// vehicle to the entity commanding it before exposing it to the UI.
								if ((_profile select 2 select 5) == "vehicle") then {
									private _entityIDs = _profile select 2 select 8;
									if !(_entityIDs isEqualTo []) then {
										_profile = [MOD(profileHandler),"getProfile", _entityIDs select 0] call ALiVE_fnc_profileHandler;
									};
								};

								if (!isnil "_profile" && {(_profile select 2 select 5) == "entity"}) then {
									private _profileID = _profile select 2 select 4;
									private _position = _profile select 2 select 2;
									private _busy = [_profile,"busy",false] call ALiVE_fnc_hashGet;
									_data pushBackUnique [_profileID,_position,_busy];
								};
							};
						};

					} foreach _typeUnits;

					_groups pushBack _data;
				} foreach ["infantry","motorized","mechanized","armored","air","sea","artillery","AAA"];
					
                };
            } foreach OPCOM_INSTANCES;

            // send the data back to the players SCOM tablet

            private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
            ["OPS_GROUPS", [_playerID,_side,_groups]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player];

        };

    };

    case "opsGetProfile": {

        if (_args isEqualType []) then {

            _args params ["_playerID","_profileID"];

            // get profile

            private _profile = [MOD(profileHandler),"getProfile", _profileID] call ALiVE_fnc_profileHandler;

            if (!isnil "_profile") then {

                // Tablet group actions are defined on entity/group profiles.
                // Reject a stale or crafted vehicle profile ID.
                if ((_profile select 2 select 5) != "entity") exitWith {
                    private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
                    ["OPS_RESET", []] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player];
                };

                if !([_logic,"opsCallerAuthorizedForProfile",[_playerID,_profile]] call MAINCLASS) exitwith {
                    private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
                    ["OPS_RESET", []] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player];
                };

                // send the data back to the players SCOM tablet

                private _waypoints = _profile select 2 select 16;               // waypoints
                _waypointPositions = _waypoints apply {(_x select 2) select 0}; // position

                private _profileData = [
                    _profile select 2 select 1,     // active
                    _profile select 2 select 3,     // side
                    _profile select 2 select 2,     // position
                    _profile select 2 select 13,    // group
                    _waypointPositions,
                    [_profile,"busy"] call ALiVE_fnc_hashGet
                ];

                private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
                ["OPS_PROFILE", [_playerID,_profileData]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player];

            } else {

                private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
                ["OPS_RESET", []] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player];

            };

        };

    };

    case "opsGetProfileWaypoints": {

        if (_args isEqualType []) then {

            _args params ["_playerID","_profileID"];

            private _debug = [_logic,"debug"] call ALiVE_fnc_hashGet;

            // get profile

            private _profile = [MOD(profileHandler),"getProfile", _profileID] call ALiVE_fnc_profileHandler;

            if !(isnil "_profile") then {

                if ((_profile select 2 select 5) != "entity") exitWith {
                    private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
                    ["OPS_RESET", []] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player];
                };

                if !([_logic,"opsCallerAuthorizedForProfile",[_playerID,_profile]] call MAINCLASS) exitwith {
                    private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
                    ["OPS_RESET", []] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player];
                };

                // send the data back to the players SCOM tablet

                private _waypoints = _profile select 2 select 16; // waypoints
                private _waypointsArray = _waypoints apply {_x select 2};

                private _profileData = [
                    _profile select 2 select 1,     // active
                    _profile select 2 select 3,     // side
                    _profile select 2 select 2,     // position
                    _profile select 2 select 13,    // group
                    _waypointsArray
                ];

                private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
                ["OPS_PROFILE_WAYPOINTS", [_playerID,_profileData]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player];

            } else {

                private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
                ["OPS_RESET", []] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player];

            };
        };

    };

    case "opsClearProfileWaypoints": {

        if (_args isEqualType []) then {

            _args params ["_playerID","_profileID"];

            private _debug = [_logic,"debug"] call ALiVE_fnc_hashGet;

            // get profile

            private _profile = [MOD(profileHandler), "getProfile", _profileID] call ALiVE_fnc_profileHandler;

            if (!isnil "_profile") then {

                if ((_profile select 2 select 5) != "entity") exitWith {
                    private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
                    ["OPS_RESET", []] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player];
                };

                if !([_logic,"opsCallerAuthorizedForProfile",[_playerID,_profile]] call MAINCLASS) exitwith {
                    private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
                    ["OPS_RESET", []] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player];
                };

                // clear waypoints

                [_profile, 'clearWaypoints'] call ALiVE_fnc_profileEntity;

                // send the data back to the players SCOM tablet

                _profileData = [
                    _profile select 2 select 1,      // active
                    _profile select 2 select 3,     // side
                    _profile select 2 select 2,     // position
                    _profile select 2 select 13,    // group
                    []                              // waypoints
                ];

                private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
                ["OPS_PROFILE_WAYPOINTS_CLEARED", [_playerID,_profileData]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player];

            } else {

                private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
                ["OPS_RESET", []] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player];

            };

        };

    };

    case "opsApplyProfileWaypoints": {

        if (_args isEqualType []) then {

            _args params ["_playerID","_profileID","_updatedWaypoints"];

            private _debug = [_logic,"debug"] call ALiVE_fnc_hashGet;

            // get profile

            private _profile = [MOD(profileHandler), "getProfile", _profileID] call ALiVE_fnc_profileHandler;

            if (!isnil "_profile") then {

                if ((_profile select 2 select 5) != "entity") exitWith {
                    private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
                    ["OPS_RESET", []] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player];
                };

                if !([_logic,"opsCallerAuthorizedForProfile",[_playerID,_profile]] call MAINCLASS) exitwith {
                    private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
                    ["OPS_RESET", []] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player];
                };

                // set busy

                [_profile,"busy",true] call ALiVE_fnc_profileEntity;
                [_profile,"busyReason","tablet"] call ALIVE_fnc_hashSet;

                // clear waypoints

                [_profile, "clearWaypoints"] call ALiVE_fnc_profileEntity;

                {
                    private _waypointData = _x;
                    private _waypointType = _waypointData select 2;

                    if (_waypointType == "LAND OFF" || {_waypointType == "LAND HOVER"}) then {

                        private _waypointPosition = _waypointData select 0;
                        private _wp = [_waypointPosition,15] call ALiVE_fnc_createProfileWaypoint;

                        [_profile,"addWaypoint",_wp] call ALiVE_fnc_profileEntity;

                        private _helipad = "Land_HelipadEmpty_F" createVehicle _waypointPosition;
                        _helipad setVariable ["ALiVE_padOwner", "sup_command", true];

                        [_profile,_helipad,_waypointType] spawn {
                            params ["_profile","_helipad","_waypointType"];

                            private _timeTaken = time;

                            waituntil {
                                sleep 5;

                                ([_profile,"active"] call ALiVE_fnc_hashGet || {time - _timeTaken > 600})
                            };

                            if ([_profile,"active"] call ALiVE_fnc_hashGet) then {
                                private _group = _profile select 2 select 13;

                                waitUntil {
                                    sleep 2;

                                    unitReady (leader _group)
                                };

                                [_profile,"clearWaypoints"] call ALiVE_fnc_profileEntity;    // waypoint doesn't seem to complete when you use land command

                                if (_waypointType == "LAND OFF") then {
                                    [vehicle leader _group,"LAND"] call ALiVE_fnc_landRemote;
                                } else {
                                    [vehicle leader _group,"GET OUT"] call ALiVE_fnc_landRemote;
                                };

                                sleep 60;
                                deleteVehicle _helipad;
                            } else {
                                deleteVehicle _helipad;
                            };

                        };

                    } else {

                        private _wp = [_waypointData select 0] call ALiVE_fnc_createProfileWaypoint;
                        _wp set [2,_waypointData];

                        [_profile,"addWaypoint", _wp] call ALiVE_fnc_profileEntity;

                    };
                } foreach _updatedWaypoints;

                private _waypoints = _profile select 2 select 16;
                private _waypointsArray = _waypoints apply {_x select 2};

                private _profileData = [
                    _profile select 2 select 1,     // active
                    _profile select 2 select 3,     // side
                    _profile select 2 select 2,     // position
                    _profile select 2 select 13,    // group
                    _waypointsArray                 // waypoints
                ];

                private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
                ["OPS_PROFILE_WAYPOINTS_UPDATED", [_playerID,_profileData]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player];

            } else {

                private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
                ["OPS_RESET", []] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player];

            };
        };

    };

    case "opsAcquireProfilePin": {

        if (_args isEqualType [] && {count _args >= 3}) then {
            _args params ["_playerID","_profileID","_profile"];
            private _pinKey = format ["opsInstantJoinPin_%1",_profileID];
            private _pin = [_logic,_pinKey,[]] call ALiVE_fnc_hashGet;

            if (_pin isEqualTo []) then {
                private _priorSpawnType = [_profile,"spawnType"] call ALiVE_fnc_profileEntity;
                if (isNil "_priorSpawnType" || {!(_priorSpawnType isEqualType [])}) then {_priorSpawnType = []};
                _pin = [_profile,_priorSpawnType,[]];
            };

            private _owners = _pin param [2,[],[[]]];
            _owners pushBackUnique _playerID;
            _pin set [2,_owners];
            [_logic,_pinKey,_pin] call ALiVE_fnc_hashSet;
            [_profile,"spawnType",["preventDespawn"]] call ALiVE_fnc_profileEntity;
            _result = true;
        };

    };

    case "opsReleaseProfilePin": {

        if (_args isEqualType [] && {count _args >= 2}) then {
            _args params ["_playerID","_profileID"];
            private _pinKey = format ["opsInstantJoinPin_%1",_profileID];
            private _pin = [_logic,_pinKey,[]] call ALiVE_fnc_hashGet;

            if !(_pin isEqualTo []) then {
                private _owners = _pin param [2,[],[[]]];
                _owners = _owners - [_playerID];
                if (_owners isEqualTo []) then {
                    private _profile = _pin select 0;
                    private _priorSpawnType = _pin param [1,[],[[]]];
                    if !(isNil "_profile") then {[_profile,"spawnType",_priorSpawnType] call ALiVE_fnc_profileEntity};
                    [_logic,_pinKey,[]] call ALiVE_fnc_hashSet;
                } else {
                    _pin set [2,_owners];
                    [_logic,_pinKey,_pin] call ALiVE_fnc_hashSet;
                };
            };
        };

    };

    case "opsJoinGroup": {

        if (_args isEqualType []) then {

            _args params ["_playerID","_profileID"];
            private _cancelKey = format ["opsInstantJoinCancelled_%1",_playerID];
            if ([_logic,_cancelKey,false] call ALiVE_fnc_hashGet) exitWith {};
            private _profile = [MOD(profileHandler), "getProfile", _profileID] call ALiVE_fnc_profileHandler;
            private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;

            private _sendFailure = {
                if (!isNull _player) then {
                    ["OPS_GROUP_JOIN_READY",[_playerID,[objNull]]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient",_player];
                };
            };

            if (isnil "_profile") exitWith {call _sendFailure};
            if ((_profile select 2 select 5) != "entity") exitWith {call _sendFailure};
            if !([_logic,"opsCallerAuthorizedForProfile",[_playerID,_profile]] call MAINCLASS) exitWith {call _sendFailure};
            if !([_logic,"scomOpsAllowInstantJoin",false] call ALiVE_fnc_hashGet) exitWith {call _sendFailure};
            if (isNull _player) exitWith {};

            // Keep the real player body at its saved location. Force-spawn and
            // temporarily pin the profile instead of using player proximity as
            // an activation shortcut.
            private _prepKey = format ["opsInstantJoinPrep_%1",_playerID];
            private _previousPrep = [_logic,_prepKey,[]] call ALiVE_fnc_hashGet;
            if (count _previousPrep >= 2) then {
                [_logic,"opsReleaseProfilePin",[_playerID,_previousPrep select 1]] call MAINCLASS;
            };

            [_logic,"opsAcquireProfilePin",[_playerID,_profileID,_profile]] call MAINCLASS;
            [_logic,_prepKey,[_profile,_profileID]] call ALiVE_fnc_hashSet;
            _player hideObjectGlobal true;

            if !(_profile select 2 select 1) then {
                [_profile,"spawn"] call ALiVE_fnc_profileEntity;
            };

            // Activation can fail (for example a profile cannot spawn). Never
            // strand the player on an endless loading splash.
            private _deadline = diag_tickTime + 30;
            waitUntil {
                sleep 0.5;
                isNull _player || {[_logic,_cancelKey,false] call ALiVE_fnc_hashGet} || {_profile select 2 select 1} || {diag_tickTime >= _deadline}
            };

            if ([_logic,_cancelKey,false] call ALiVE_fnc_hashGet) exitWith {};
            if (isNull _player) exitWith {};
            if !(_profile select 2 select 1) exitWith {call _sendFailure};

            private _group = _profile select 2 select 13;
            private _availableUnits = [];
            private _unitDeadline = diag_tickTime + 20;
            waitUntil {
                sleep 0.25;
                _group = _profile select 2 select 13;
                if (!isNull _group) then {
                    _availableUnits = (units _group) select {alive _x && {!isPlayer _x} && {simulationEnabled _x}};
                };
                isNull _player || {[_logic,_cancelKey,false] call ALiVE_fnc_hashGet} || {!(_availableUnits isEqualTo [])} || {diag_tickTime >= _unitDeadline}
            };

            if ([_logic,_cancelKey,false] call ALiVE_fnc_hashGet) exitWith {};
            if (isNull _player) exitWith {};
            if (_availableUnits isEqualTo []) exitWith {call _sendFailure};

            ["OPS_GROUP_JOIN_READY",[_playerID,_availableUnits]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient",_player];
        };

    };

    case "opsApplyGroupLeadership": {

        if (_args isEqualType [] && {count _args >= 2}) then {
            _args params ["_targetGroup","_leader",["_forceFollow",false]];
            if (!isNull _targetGroup && {!isNull _leader} && {_leader in units _targetGroup}) then {
                if (local _targetGroup) then {
                    _targetGroup selectLeader _leader;
                    if (_forceFollow) then {
                        {
                            if (!(_x isEqualTo _leader) && {alive _x} && {!isPlayer _x}) then {
                                doStop _x;
                                _x doFollow _leader;
                            };
                        } forEach units _targetGroup;
                    };
                } else {
                    private _groupOwner = groupOwner _targetGroup;
                    if (_groupOwner < 2) then {_groupOwner = 2};
                    ["OPS_APPLY_GROUP_LEADERSHIP",[_targetGroup,_leader,_forceFollow]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient",_groupOwner];
                };
            };
        };

    };

    case "opsApplyTakeoverWaypoints": {

        if (_args isEqualType [] && {count _args >= 2}) then {
            _args params ["_targetGroup","_mode",["_snapshot",[]]];
            if (!isNull _targetGroup) then {
                private _event = ["OPS_APPLY_TAKEOVER_WAYPOINTS",[_targetGroup,_mode,_snapshot]];
                if (local _targetGroup) then {
                    _event call ALiVE_fnc_SCOMTabletEventToClient;
                } else {
                    private _groupOwner = groupOwner _targetGroup;
                    if (_groupOwner < 2) then {_groupOwner = 2};
                    _event remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient",_groupOwner];
                };
            };
        };

    };

    case "opsSuspendProfileWaypoints": {

        _result = false;
        if (_args isEqualType [] && {count _args >= 4}) then {
            _args params ["_playerID","_profileID","_profile","_targetGroup"];
            if (_playerID != "" && {_profileID != ""} && {_profile isEqualType []} && {!(_profile isEqualTo [])} && {!isNull _targetGroup}) then {
                private _stateKey = format ["opsInstantJoinWaypoints_%1",_profileID];
                private _state = [_logic,_stateKey,[]] call ALiVE_fnc_hashGet;

                if (_state isEqualTo []) then {
                    private _engineWaypoints = waypoints _targetGroup;
                    private _snapshot = [];
                    private _waypointCount = count _engineWaypoints;
                    private _currentIndex = (currentWaypoint _targetGroup) max 1;
                    private _isCycling = (_engineWaypoints findIf {waypointType _x == "CYCLE"}) >= 0;
                    private _captureWaypoint = {
                        params ["_index"];
                        if (_index >= 0 && {_index < _waypointCount}) then {
                            private _waypoint = _engineWaypoints select _index;
                            private _position = waypointPosition _waypoint;
                            if (count _position >= 2 && {!((_position select [0,2]) isEqualTo [0,0])}) then {
                                _snapshot pushBack ([_waypoint] call ALiVE_fnc_waypointToProfileWaypoint);
                            };
                        };
                    };

                    if (_currentIndex < _waypointCount) then {
                        for "_i" from _currentIndex to (_waypointCount - 1) do {[_i] call _captureWaypoint};
                    };
                    if (_isCycling && {_currentIndex > 1}) then {
                        for "_i" from 1 to ((_currentIndex min _waypointCount) - 1) do {[_i] call _captureWaypoint};
                    };

                    _state = [_targetGroup,_snapshot,[]];
                    [_logic,"opsApplyTakeoverWaypoints",[_targetGroup,"CLEAR",[]]] call MAINCLASS;
                };

                private _owners = _state select 2;
                _owners pushBackUnique _playerID;
                _state set [2,_owners];
                [_logic,_stateKey,_state] call ALiVE_fnc_hashSet;
                [_profile,"isPlayer",true] call ALiVE_fnc_hashSet;
                _result = true;
            };
        };

    };

    case "opsResumeProfileWaypoints": {

        if (_args isEqualType [] && {count _args >= 4}) then {
            _args params ["_playerID","_profileID","_profile","_targetGroup"];
            if (_profileID != "") then {
                private _stateKey = format ["opsInstantJoinWaypoints_%1",_profileID];
                private _state = [_logic,_stateKey,[]] call ALiVE_fnc_hashGet;
                private _stateWasFound = !(_state isEqualTo []);
                private _stillPlayerControlled = false;
                if !(_state isEqualTo []) then {
                    private _owners = _state select 2;
                    private _ownerIndex = _owners find _playerID;
                    if (_ownerIndex >= 0) then {_owners deleteAt _ownerIndex};
                    _stillPlayerControlled = !(_owners isEqualTo []);

                    if (_owners isEqualTo []) then {
                        private _resumeGroup = _targetGroup;
                        if (isNull _resumeGroup && {_profile isEqualType []} && {!(_profile isEqualTo [])}) then {
                            _resumeGroup = [_profile,"group",grpNull] call ALiVE_fnc_hashGet;
                        };
                        if (isNull _resumeGroup) then {_resumeGroup = _state select 0};
                        if (!isNull _resumeGroup) then {
                            [_logic,"opsApplyTakeoverWaypoints",[_resumeGroup,"RESTORE",_state select 1]] call MAINCLASS;
                        };
                        [_logic,_stateKey,[]] call ALiVE_fnc_hashSet;
                    } else {
                        _state set [2,_owners];
                        [_logic,_stateKey,_state] call ALiVE_fnc_hashSet;
                    };
                };

                if (_stateWasFound && {_profile isEqualType []} && {!(_profile isEqualTo [])}) then {
                    [_profile,"isPlayer",_stillPlayerControlled] call ALiVE_fnc_hashSet;
                };
            };
        };

    };

    case "opsRecreateTakeoverUnit": {

        // Unit creation must execute wherever the AI group is local. Dispatch
        // through the already-global SCOM module, then wait for a narrowly
        // addressed public result from that owner (server, HC, or player client).
        _result = [false,"INVALID_RECREATE_REQUEST",objNull];
        if (_args isEqualType [] && {count _args >= 6}) then {
            _args params ["_playerID","_targetGroup","_snapshot","_profileID","_profileIndex","_wasLeader"];
            if (!isNull _targetGroup && {_snapshot isEqualType []} && {count _snapshot >= 11}) then {
                private _attempt = 0;
                while {_attempt < 3 && {!(_result select 0)}} do {
                    _attempt = _attempt + 1;
                    private _resultKey = format ["ALiVE_SCOMRecreate_%1_%2_%3",_playerID,floor (diag_tickTime * 1000),floor (random 1000000000)];
                    missionNamespace setVariable [_resultKey,nil];
                    private _owner = groupOwner _targetGroup;
                    if (_owner < 2) then {_owner = 2};
                    private _event = ["OPS_RECREATE_TAKEOVER_UNIT",[
                        _resultKey,_targetGroup,_snapshot,_profileID,_profileIndex,_wasLeader
                    ]];
                    if (local _targetGroup) then {
                        _event call ALiVE_fnc_SCOMTabletEventToClient;
                    } else {
                        _event remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient",_owner];
                    };

                    private _deadline = diag_tickTime + 6;
                    waitUntil {
                        sleep 0.05;
                        !isNil {missionNamespace getVariable _resultKey} || {diag_tickTime >= _deadline}
                    };
                    private _ownerResult = missionNamespace getVariable [_resultKey,[]];
                    missionNamespace setVariable [_resultKey,nil];
                    if (_ownerResult isEqualType [] && {count _ownerResult >= 3}) then {
                        private _candidate = _ownerResult param [2,objNull,[objNull]];
                        if ((_ownerResult select 0) && {!isNull _candidate} && {alive _candidate} && {!isPlayer _candidate} && {group _candidate isEqualTo _targetGroup}) then {
                            _result = [true,"",_candidate];
                        } else {
                            _result = [false,_ownerResult param [1,"RECREATE_REJECTED",[""]],objNull];
                        };
                    } else {
                        _result = [false,"RECREATE_OWNER_TIMEOUT",objNull];
                    };
                };
            };
        };

    };

    case "opsTakeoverUnit": {

        if (_args isEqualType [] && {count _args >= 2}) then {
            _args params ["_playerID","_selected"];
            private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
            private _sessionKey = format ["opsInstantJoinSession_%1",_playerID];
            private _prepKey = format ["opsInstantJoinPrep_%1",_playerID];
            private _prep = [_logic,_prepKey,[]] call ALiVE_fnc_hashGet;

            private _sendFailure = {
                params ["_message"];
                if (!isNull _player) then {
                    _player hideObjectGlobal false;
                    ["OPS_JOIN_HANDOFF_RESULT",[false,_message]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient",_player];
                };
            };

            if (isNull _player || {isNull _selected} || {!alive _selected} || {isPlayer _selected}) exitWith {
                ["INVALID_TARGET"] call _sendFailure;
            };
            if (count _prep < 2) exitWith {["PREPARATION_EXPIRED"] call _sendFailure};
            private _existingSession = [_logic,_sessionKey,[]] call ALiVE_fnc_hashGet;
            private _continuing = !(_existingSession isEqualTo []) && {
                ([_existingSession,"status",""] call ALiVE_fnc_hashGet) == "CHOOSING_REPLACEMENT"
            };
            if (!(_existingSession isEqualTo []) && {!_continuing}) exitWith {
                ["SESSION_ALREADY_ACTIVE"] call _sendFailure;
            };

            private _profile = _prep select 0;
            private _profileID = _prep select 1;
            if (isNil "_profile") exitWith {["PROFILE_UNAVAILABLE"] call _sendFailure};
            private _targetGroup = _profile select 2 select 13;
            if (isNull _targetGroup || {!(_selected in units _targetGroup)}) exitWith {
                ["TARGET_NO_LONGER_IN_GROUP"] call _sendFailure;
            };
            private _reservation = _selected getVariable ["ALiVE_SCOMTakeoverUID",""];
            // A death continuation still owns this session. A stale reservation
            // from that same player must not lock them out of the promoted unit;
            // reservations belonging to anyone else are still respected.
            if (_continuing && {_reservation == _playerID}) then {
                _selected setVariable ["ALiVE_SCOMTakeoverUID",nil,true];
                _reservation = "";
            };
            if (_reservation != "") exitWith {
                ["TARGET_ALREADY_RESERVED"] call _sendFailure;
            };

            private _captureVehicleRole = {
                params ["_unit"];
                private _vehicle = vehicle _unit;
                if (_vehicle isEqualTo _unit) exitWith {[objNull,[]]};
                private _rowIndex = (fullCrew [_vehicle,"",false]) findIf {(_x select 0) isEqualTo _unit};
                if (_rowIndex < 0) exitWith {[_vehicle,[]]};
                private _row = (fullCrew [_vehicle,"",false]) select _rowIndex;
                [_vehicle,[toLower (_row param [1,"",[""]]),_row param [2,-1,[0]],_row param [3,[],[[]]]]]
            };

            private _targetVehicleRole = [_selected] call _captureVehicleRole;
            private _originalVehicleRole = [_player] call _captureVehicleRole;
            private _originalGroup = group _player;
            private _originalSide = if (isNull _originalGroup) then {side _player} else {side _originalGroup};
            private _session = if (_continuing) then {_existingSession} else {[] call ALiVE_fnc_hashCreate};
            [_session,"profile",_profile] call ALiVE_fnc_hashSet;
            [_session,"profileID",_profileID] call ALiVE_fnc_hashSet;
            [_session,"player",_player] call ALiVE_fnc_hashSet;
            [_session,"selected",_selected] call ALiVE_fnc_hashSet;
            [_session,"targetGroup",_targetGroup] call ALiVE_fnc_hashSet;
            private _profileLeader = if (_profile isEqualType []) then {[_profile,"leader",objNull] call ALiVE_fnc_hashGet} else {objNull};
            // Group leadership can take a network frame to settle after the
            // previous player leader respawns. The profile reference is the
            // authoritative fallback during that short locality transition.
            private _targetWasLeader = ((leader _targetGroup) isEqualTo _selected) || {_profileLeader isEqualTo _selected};
            [_session,"targetWasLeader",_targetWasLeader] call ALiVE_fnc_hashSet;
            private _profileUnits = [_profile,"units",[]] call ALiVE_fnc_hashGet;
            private _profileIndex = if (_profileUnits isEqualType []) then {_profileUnits find _selected} else {-1};
            if (_profileIndex < 0) then {_profileIndex = _selected getVariable ["profileIndex",-1]};
            [_session,"profileIndex",_profileIndex] call ALiVE_fnc_hashSet;
            [_session,"selectedDeleted",false] call ALiVE_fnc_hashSet;
            [_session,"targetState",[
                getPosATL _selected,
                getDir _selected,
                [rank _selected,name _selected,face _selected,speaker _selected,pitch _selected],
                getUnitLoadout _selected,
                damage _selected,
                _targetVehicleRole select 0,
                _targetVehicleRole select 1
            ]] call ALiVE_fnc_hashSet;
            [_session,"targetSnapshot",[
                typeOf _selected,
                getPosATL _selected,
                getDir _selected,
                [rank _selected,name _selected,face _selected,speaker _selected,pitch _selected],
                getUnitLoadout _selected,
                damage _selected,
                _targetVehicleRole select 0,
                _targetVehicleRole select 1,
                skill _selected,
                unitPos _selected,
                _selected getVariable ["ALiVE_ignore_HC",false]
            ]] call ALiVE_fnc_hashSet;
            [_session,"originalGroup",_originalGroup] call ALiVE_fnc_hashSet;
            [_session,"originalSide",_originalSide] call ALiVE_fnc_hashSet;
            [_session,"originalWasLeader",!isNull _originalGroup && {(leader _originalGroup) isEqualTo _player}] call ALiVE_fnc_hashSet;
            [_session,"originalState",[
                getPosATL _player,
                getDir _player,
                [rank _player,name _player,face _player,speaker _player,pitch _player],
                getUnitLoadout _player,
                damage _player,
                _originalVehicleRole select 0,
                _originalVehicleRole select 1
            ]] call ALiVE_fnc_hashSet;
            [_session,"status","PREPARING"] call ALiVE_fnc_hashSet;
            [_logic,_sessionKey,_session] call ALiVE_fnc_hashSet;

            // AI commanders commonly lock their assigned vehicles. A scripted
            // move-in can bypass the general lock, but the player would then be
            // unable to dismount or re-enter. Unlock the vehicle and every seat
            // while it is still local to the server-owned AI crew.
            private _targetVehicle = _targetVehicleRole select 0;
            if (!isNull _targetVehicle) then {
                _targetVehicle setVehicleLock "UNLOCKED";
                if (local _targetVehicle) then {
                    _targetVehicle lockDriver false;
                    _targetVehicle lockCargo false;
                    {_targetVehicle lockTurret [_x,false]} forEach (allTurrets [_targetVehicle,true]);
                };
            };

            _selected setVariable ["ALiVE_SCOMTakeoverUID",_playerID,true];
            moveOut _selected;
            unassignVehicle _selected;
            _selected allowDamage false;
            _selected enableSimulationGlobal false;
            _selected hideObjectGlobal true;

            // A garrisoned group the player takes over is let off its posts so it can follow him.
            [objNull, "releaseGarrisonHold", units _targetGroup] call ALIVE_fnc_profileEntity;
            [_player] joinSilent _targetGroup;
            private _joinDeadline = diag_tickTime + 8;
            waitUntil {
                sleep 0.1;
                (group _player isEqualTo _targetGroup) || {diag_tickTime >= _joinDeadline}
            };

            if !(group _player isEqualTo _targetGroup) exitWith {
                _selected hideObjectGlobal false;
                _selected enableSimulationGlobal true;
                _selected allowDamage true;
                _selected setVariable ["ALiVE_SCOMTakeoverUID",nil,true];
                private _targetState = [_session,"targetState"] call ALiVE_fnc_hashGet;
                _targetState params ["_position","_direction","_identity","_loadout","_damage","_vehicle","_vehicleRole"];
                _selected setDir _direction;
                _selected setPosATL _position;
                if (!isNull _vehicle && {alive _vehicle} && {count _vehicleRole > 0}) then {
                    switch (toLower (_vehicleRole param [0,"",[""]])) do {
                        case "driver": {_selected assignAsDriver _vehicle; _selected moveInDriver _vehicle};
                        case "gunner": {_selected assignAsGunner _vehicle; _selected moveInGunner _vehicle};
                        case "commander": {_selected assignAsCommander _vehicle; _selected moveInCommander _vehicle};
                        case "turret": {
                            private _turretPath = _vehicleRole param [2,[],[[]]];
                            _selected assignAsTurret [_vehicle,_turretPath];
                            _selected moveInTurret [_vehicle,_turretPath];
                        };
                        case "cargo": {
                            private _cargoIndex = _vehicleRole param [1,-1,[0]];
                            if (_cargoIndex >= 0) then {
                                _selected assignAsCargoIndex [_vehicle,_cargoIndex];
                                _selected moveInCargo [_vehicle,_cargoIndex];
                            } else {
                                _selected assignAsCargo _vehicle;
                                _selected moveInCargo _vehicle;
                            };
                        };
                    };
                };
                if ([_session,"targetWasLeader",false] call ALiVE_fnc_hashGet) then {
                    [_logic,"opsApplyGroupLeadership",[_targetGroup,_selected,true]] call MAINCLASS;
                };
                if (!isNull _originalGroup) then {[_player] joinSilent _originalGroup};
                [_logic,_sessionKey,[]] call ALiVE_fnc_hashSet;
                ["GROUP_JOIN_FAILED"] call _sendFailure;
            };

            ["OPS_JOIN_HANDOFF",[
                _playerID,_player,_selected,_targetGroup,[_session,"targetState"] call ALiVE_fnc_hashGet
            ]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient",_player];
        };

    };

    case "opsJoinHandoffComplete": {

        if (_args isEqualType [] && {count _args >= 3}) then {
            _args params ["_playerID","_selected","_success",["_failureReason",""]];
            private _sessionKey = format ["opsInstantJoinSession_%1",_playerID];
            private _session = [_logic,_sessionKey,[]] call ALiVE_fnc_hashGet;
            if !(_session isEqualTo []) then {
                private _player = [_session,"player",objNull] call ALiVE_fnc_hashGet;
                private _reserved = [_session,"selected",objNull] call ALiVE_fnc_hashGet;
                private _targetGroup = [_session,"targetGroup",grpNull] call ALiVE_fnc_hashGet;
                if (!isNull _player && {_reserved isEqualTo _selected}) then {
                    private _applied = _success && {group _player isEqualTo _targetGroup};
                    private _profile = [_session,"profile",[]] call ALiVE_fnc_hashGet;
                    private _profileIndex = [_session,"profileIndex",-1] call ALiVE_fnc_hashGet;

                    // Commit the replacement only after the client confirms that
                    // its real player object has inherited the target state. The
                    // selected AI is then genuinely removed; there is no hidden
                    // formation member or parked proxy left behind.
                    if (_applied && {!isNull _reserved}) then {
                        private _profileUnits = if (_profile isEqualType []) then {[_profile,"units",[]] call ALiVE_fnc_hashGet} else {[]};
                        if (_profileUnits isEqualType []) then {
                            private _foundIndex = _profileUnits find _reserved;
                            if (_foundIndex >= 0) then {_profileIndex = _foundIndex};
                        };
                        // Never commit the destructive half of the exchange unless
                        // the selected object can be replaced in its exact profile
                        // slot. That keeps a stale profile from losing a unit.
                        _applied = _profileUnits isEqualType [] && {_profileIndex >= 0} && {_profileIndex < count _profileUnits} && {
                            (_profileUnits select _profileIndex) isEqualTo _reserved
                        };
                        // Transfer leadership while the reserved AI still exists.
                        // Deleting a local group leader first makes Arma promote a
                        // temporary successor and can leave a dedicated server
                        // unable to select the player as leader on the next pass.
                        if (_applied && {[_session,"targetWasLeader",false] call ALiVE_fnc_hashGet}) then {
                            private _leaderDeadline = diag_tickTime + 8;
                            private _nextLeaderAttempt = 0;
                            waitUntil {
                                sleep 0.1;
                                if (diag_tickTime >= _nextLeaderAttempt) then {
                                    [_logic,"opsApplyGroupLeadership",[_targetGroup,_player,true]] call MAINCLASS;
                                    _nextLeaderAttempt = diag_tickTime + 0.5;
                                };
                                (leader _targetGroup isEqualTo _player) || {diag_tickTime >= _leaderDeadline}
                            };
                            _applied = leader _targetGroup isEqualTo _player;
                        };
                        if (_applied) then {
                            _reserved allowDamage false;
                            _reserved hideObjectGlobal true;
                            deleteVehicle _reserved;
                            private _deleteDeadline = diag_tickTime + 3;
                            waitUntil {
                                sleep 0.05;
                                isNull _reserved || {isNull (group _reserved)} || {diag_tickTime >= _deleteDeadline}
                            };
                            _applied = isNull _reserved || {isNull (group _reserved)};
                        };

                        if (_applied) then {
                            _profileUnits set [_profileIndex,_player];
                            [_profile,"units",_profileUnits] call ALiVE_fnc_hashSet;
                            _player setVariable ["profileID",[_session,"profileID",""] call ALiVE_fnc_hashGet,true];
                            _player setVariable ["profileIndex",_profileIndex,true];
                            private _savedSnapshot = [_session,"targetSnapshot",[]] call ALiVE_fnc_hashGet;
                            _player setVariable ["ALiVE_ignore_HC",_savedSnapshot param [10,false,[true]],true];
                            [_session,"profileIndex",_profileIndex] call ALiVE_fnc_hashSet;
                            [_session,"selected",objNull] call ALiVE_fnc_hashSet;
                            [_session,"selectedDeleted",true] call ALiVE_fnc_hashSet;
                        };
                    };

                    if (_applied && {[_session,"targetWasLeader",false] call ALiVE_fnc_hashGet}) then {
                        private _leaderDeadline = diag_tickTime + 8;
                        private _nextLeaderAttempt = 0;
                        waitUntil {
                            sleep 0.1;
                            if (diag_tickTime >= _nextLeaderAttempt) then {
                                [_logic,"opsApplyGroupLeadership",[_targetGroup,_player,true]] call MAINCLASS;
                                _nextLeaderAttempt = diag_tickTime + 0.5;
                            };
                            (leader _targetGroup isEqualTo _player) || {diag_tickTime >= _leaderDeadline}
                        };
                        _applied = leader _targetGroup isEqualTo _player;
                        if (_applied && {_profile isEqualType []}) then {
                            [_profile,"leader",_player] call ALiVE_fnc_hashSet;
                        };
                    };

                    if (_applied) then {
                        private _profileID = [_session,"profileID",""] call ALiVE_fnc_hashGet;
                        [_logic,"opsSuspendProfileWaypoints",[_playerID,_profileID,_profile,_targetGroup]] call MAINCLASS;
                        _player hideObjectGlobal false;
                        [_session,"status","ACTIVE"] call ALiVE_fnc_hashSet;
                        [_logic,_sessionKey,_session] call ALiVE_fnc_hashSet;
                    } else {
                        [_session,"status","FAILED"] call ALiVE_fnc_hashSet;
                        [_logic,_sessionKey,_session] call ALiVE_fnc_hashSet;
                    };
                    ["OPS_JOIN_HANDOFF_RESULT",[_applied,if (_applied) then {"ACTIVE"} else {if (_failureReason != "") then {_failureReason} else {"HANDOFF_FAILED"}}]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient",_player];
                };
            };
        };

    };

    case "opsJoinPlayerKilled": {

        if (_args isEqualType [] && {count _args >= 1}) then {
            private _playerID = _args select 0;
            private _sessionKey = format ["opsInstantJoinSession_%1",_playerID];
            private _session = [_logic,_sessionKey,[]] call ALiVE_fnc_hashGet;
            if !(_session isEqualTo []) then {
                private _status = [_session,"status",""] call ALiVE_fnc_hashGet;
                if !(_status in ["AWAITING_RESPAWN","CHOOSING_REPLACEMENT"]) then {
                    private _player = [_session,"player",objNull] call ALiVE_fnc_hashGet;
                    private _selected = [_session,"selected",objNull] call ALiVE_fnc_hashGet;
                    private _targetGroup = [_session,"targetGroup",grpNull] call ALiVE_fnc_hashGet;

                    private _profile = [_session,"profile",[]] call ALiVE_fnc_hashGet;
                    private _selectedDeleted = [_session,"selectedDeleted",false] call ALiVE_fnc_hashGet;

                    // Once committed, the player occupies the selected AI's
                    // profile slot. A player death is therefore the one real role
                    // casualty; no second, hidden AI corpse needs to be manufactured.
                    if (_selectedDeleted && {!isNull _player} && {_profile isEqualType []}) then {
                        private _profileUnits = [_profile,"units",[]] call ALiVE_fnc_hashGet;
                        if (_profileUnits isEqualType [] && {_player in _profileUnits}) then {
                            [_profile,"handleDeath",_player] call ALiVE_fnc_profileEntity;
                        };
                        _player setVariable ["profileID",nil,true];
                        _player setVariable ["profileIndex",nil,true];
                        _player setVariable ["ALiVE_ignore_HC",nil,true];
                    } else {
                        // A pre-commit handoff failure still owns a real selected
                        // AI. Put it back into service rather than deleting it.
                        if (!isNull _selected) then {
                        _selected enableSimulationGlobal true;
                        _selected hideObjectGlobal false;
                        _selected allowDamage true;
                        _selected setVariable ["ALiVE_SCOMTakeoverUID",nil,true];
                        };
                    };

                    if (!isNull _targetGroup) then {
                        // Only remove a reservation left by this exact session.
                        // This also clears a stale value left by an interrupted
                        // handoff before the successor was promoted.
                        {
                            if ((_x getVariable ["ALiVE_SCOMTakeoverUID",""]) == _playerID) then {
                                _x setVariable ["ALiVE_SCOMTakeoverUID",nil,true];
                            };
                        } forEach units _targetGroup;

                        private _nextLeaderIndex = (units _targetGroup) findIf {
                            alive _x && {!isPlayer _x} && {simulationEnabled _x}
                        };
                        if (_nextLeaderIndex >= 0) then {
                            private _nextLeader = (units _targetGroup) select _nextLeaderIndex;
                            [_session,"replacementLeader",_nextLeader] call ALiVE_fnc_hashSet;
                            [_logic,"opsApplyGroupLeadership",[_targetGroup,_nextLeader,true]] call MAINCLASS;
                            if (_profile isEqualType []) then {[_profile,"leader",_nextLeader] call ALiVE_fnc_hashSet};
                        };
                    };

                    [_session,"selected",objNull] call ALiVE_fnc_hashSet;
                    [_session,"status","AWAITING_RESPAWN"] call ALiVE_fnc_hashSet;
                    [_logic,_sessionKey,_session] call ALiVE_fnc_hashSet;
                };
            };
        };

    };

    case "opsJoinPlayerRespawned": {

        if (_args isEqualType [] && {count _args >= 1}) then {
            private _playerID = _args select 0;
            private _sessionKey = format ["opsInstantJoinSession_%1",_playerID];
            private _session = [];
            private _sessionDeadline = diag_tickTime + 10;

            waitUntil {
                sleep 0.05;
                _session = [_logic,_sessionKey,[]] call ALiVE_fnc_hashGet;
                !(_session isEqualTo []) || {diag_tickTime >= _sessionDeadline}
            };

            private _reportedPlayer = _args param [1,objNull,[objNull]];
            private _player = objNull;
            if (!isNull _reportedPlayer && {alive _reportedPlayer} && {getPlayerUID _reportedPlayer == _playerID}) then {
                _player = _reportedPlayer;
            } else {
                _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
            };
            if (isNull _player) exitWith {};

            private _sendReplacementChooser = {
                params ["_session","_player"];
                private _profileID = [_session,"profileID",""] call ALiVE_fnc_hashGet;
                private _targetGroup = [_session,"targetGroup",grpNull] call ALiVE_fnc_hashGet;
                private _availableUnits = [];
                if (!isNull _targetGroup) then {
                    _availableUnits = (units _targetGroup) select {
                        alive _x && {!isPlayer _x} && {simulationEnabled _x} &&
                        {(_x getVariable ["ALiVE_SCOMTakeoverUID",""]) == ""}
                    };
                };
                _player hideObjectGlobal true;
                ["OPS_JOIN_RESPAWN_READY",[_playerID,_profileID,_player,_availableUnits]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient",_player];
            };

            if (_session isEqualTo []) exitWith {
                _player hideObjectGlobal false;
                ["OPS_JOIN_RESPAWN_READY",[_playerID,"",_player,[]]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient",_player];
            };

            private _status = [_session,"status",""] call ALiVE_fnc_hashGet;
            if (_status == "CHOOSING_REPLACEMENT") exitWith {
                [_session,_player] call _sendReplacementChooser;
            };
            if (_status == "RESPAWN_PROCESSING") exitWith {};
            if (_status != "AWAITING_RESPAWN") then {
                private _previousPlayer = [_session,"player",objNull] call ALiVE_fnc_hashGet;
                if (isNull _previousPlayer || {!alive _previousPlayer}) then {
                    [_logic,"opsJoinPlayerKilled",[_playerID,_previousPlayer]] call MAINCLASS;
                    _session = [_logic,_sessionKey,[]] call ALiVE_fnc_hashGet;
                    _status = [_session,"status",""] call ALiVE_fnc_hashGet;
                };
            };

            if (_status != "AWAITING_RESPAWN") exitWith {
                _player hideObjectGlobal false;
                ["OPS_JOIN_RESPAWN_READY",[_playerID,"",_player,[]]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient",_player];
            };

            // Serialize the client Respawn EH and the dedicated-server
            // OnUserSelectedPlayer fallback. Whichever arrives first owns this
            // transition; a later duplicate can safely reuse the chooser state.
            [_session,"status","RESPAWN_PROCESSING"] call ALiVE_fnc_hashSet;
            [_logic,_sessionKey,_session] call ALiVE_fnc_hashSet;

            private _profile = [_session,"profile"] call ALiVE_fnc_hashGet;
            private _profileID = [_session,"profileID",""] call ALiVE_fnc_hashGet;
            private _targetGroup = [_session,"targetGroup",grpNull] call ALiVE_fnc_hashGet;
            private _originalGroup = [_session,"originalGroup",grpNull] call ALiVE_fnc_hashGet;
            private _originalSide = [_session,"originalSide",side _player] call ALiVE_fnc_hashGet;

            // A mission respawn can inherit the takeover group. Detach the new
            // body on the server before the chooser appears, while leaving the
            // exact ALiVE profile pinned and physical.
            if (isNull _originalGroup) then {
                _originalGroup = createGroup _originalSide;
            };
            [_player] joinSilent _originalGroup;
            private _joinDeadline = diag_tickTime + 8;
            waitUntil {
                sleep 0.1;
                (group _player isEqualTo _originalGroup) || {diag_tickTime >= _joinDeadline}
            };
            if !(group _player isEqualTo _originalGroup) then {
                _originalGroup = createGroup _originalSide;
                [_player] joinSilent _originalGroup;
                _joinDeadline = diag_tickTime + 8;
                waitUntil {
                    sleep 0.1;
                    (group _player isEqualTo _originalGroup) || {diag_tickTime >= _joinDeadline}
                };
            };

            if !(group _player isEqualTo _originalGroup) exitWith {
                [_session,"status","AWAITING_RESPAWN"] call ALiVE_fnc_hashSet;
                [_logic,_sessionKey,_session] call ALiVE_fnc_hashSet;
                _player hideObjectGlobal false;
                ["OPS_JOIN_RESPAWN_READY",[_playerID,"",_player,[]]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient",_player];
            };

            // The killed player may have owned the AI group when succession was
            // first requested. Once the respawn body has been detached, repeat
            // and verify the promotion before presenting the chooser. This makes
            // the successor stable on a dedicated server and keeps the profile's
            // leader reference in sync with the engine group.
            if (!isNull _targetGroup) then {
                {
                    if ((_x getVariable ["ALiVE_SCOMTakeoverUID",""]) == _playerID) then {
                        _x setVariable ["ALiVE_SCOMTakeoverUID",nil,true];
                    };
                } forEach units _targetGroup;

                private _replacementLeader = [_session,"replacementLeader",objNull] call ALiVE_fnc_hashGet;
                if (isNull _replacementLeader || {!alive _replacementLeader} || {!(_replacementLeader in units _targetGroup)} || {isPlayer _replacementLeader}) then {
                    private _currentLeader = leader _targetGroup;
                    if (!isNull _currentLeader && {alive _currentLeader} && {!isPlayer _currentLeader} && {_currentLeader in units _targetGroup}) then {
                        _replacementLeader = _currentLeader;
                    } else {
                        private _replacementIndex = (units _targetGroup) findIf {
                            alive _x && {!isPlayer _x} && {simulationEnabled _x}
                        };
                        _replacementLeader = if (_replacementIndex >= 0) then {(units _targetGroup) select _replacementIndex} else {objNull};
                    };
                };

                if (!isNull _replacementLeader) then {
                    private _leaderDeadline = diag_tickTime + 8;
                    private _nextLeaderAttempt = 0;
                    waitUntil {
                        sleep 0.1;
                        if (diag_tickTime >= _nextLeaderAttempt) then {
                            [_logic,"opsApplyGroupLeadership",[_targetGroup,_replacementLeader,true]] call MAINCLASS;
                            _nextLeaderAttempt = diag_tickTime + 0.5;
                        };
                        (leader _targetGroup isEqualTo _replacementLeader) || {diag_tickTime >= _leaderDeadline}
                    };

                    private _settledLeader = leader _targetGroup;
                    if (!isNull _settledLeader && {alive _settledLeader} && {!isPlayer _settledLeader}) then {
                        _replacementLeader = _settledLeader;
                    };
                    [_session,"replacementLeader",_replacementLeader] call ALiVE_fnc_hashSet;
                    if (_profile isEqualType []) then {[_profile,"leader",_replacementLeader] call ALiVE_fnc_hashSet};
                };
            };

            private _captureVehicleRole = {
                params ["_unit"];
                private _vehicle = vehicle _unit;
                if (_vehicle isEqualTo _unit) exitWith {[objNull,[]]};
                private _rowIndex = (fullCrew [_vehicle,"",false]) findIf {(_x select 0) isEqualTo _unit};
                if (_rowIndex < 0) exitWith {[_vehicle,[]]};
                private _row = (fullCrew [_vehicle,"",false]) select _rowIndex;
                [_vehicle,[toLower (_row param [1,"",[""]]),_row param [2,-1,[0]],_row param [3,[],[[]]]]]
            };
            private _originalVehicleRole = [_player] call _captureVehicleRole;

            _player hideObjectGlobal true;
            [_session,"player",_player] call ALiVE_fnc_hashSet;
            [_session,"selected",objNull] call ALiVE_fnc_hashSet;
            [_session,"originalGroup",_originalGroup] call ALiVE_fnc_hashSet;
            [_session,"originalSide",_originalSide] call ALiVE_fnc_hashSet;
            [_session,"originalState",[
                getPosATL _player,
                getDir _player,
                [rank _player,name _player,face _player,speaker _player,pitch _player],
                getUnitLoadout _player,
                damage _player,
                _originalVehicleRole select 0,
                _originalVehicleRole select 1
            ]] call ALiVE_fnc_hashSet;
            [_session,"status","CHOOSING_REPLACEMENT"] call ALiVE_fnc_hashSet;
            [_logic,_sessionKey,_session] call ALiVE_fnc_hashSet;

            [_session,_player] call _sendReplacementChooser;
        };

    };

    case "opsCleanupJoin": {

        if (_args isEqualType [] && {count _args >= 1}) then {
            private _playerID = _args select 0;
            private _disconnectUnit = _args param [1,objNull,[objNull]];
            private _disconnectState = _args param [2,[],[[]]];
            private _sessionKey = format ["opsInstantJoinSession_%1",_playerID];
            private _prepKey = format ["opsInstantJoinPrep_%1",_playerID];
            private _session = [_logic,_sessionKey,[]] call ALiVE_fnc_hashGet;
            private _profileID = "";
            private _cleanupComplete = true;

            if !(_session isEqualTo []) then {
                _profileID = [_session,"profileID",""] call ALiVE_fnc_hashGet;
                private _selected = [_session,"selected",objNull] call ALiVE_fnc_hashGet;
                private _source = [_session,"player",_disconnectUnit] call ALiVE_fnc_hashGet;
                private _targetGroup = [_session,"targetGroup",grpNull] call ALiVE_fnc_hashGet;
                private _profile = [_session,"profile",[]] call ALiVE_fnc_hashGet;
                private _status = [_session,"status",""] call ALiVE_fnc_hashGet;
                private _selectedDeleted = [_session,"selectedDeleted",false] call ALiVE_fnc_hashGet;
                private _currentState = [_session,"currentTargetState",[]] call ALiVE_fnc_hashGet;
                if (_status != "RESTORING" && {count _disconnectState >= 6}) then {
                    _currentState = _disconnectState select [0,6];
                };

                if (_selectedDeleted && {_status in ["ACTIVE","FAILED","RESTORING","RECREATE_FAILED"]}) then {
                    private _sourceAlive = if (count _disconnectState >= 7) then {_disconnectState select 6} else {!isNull _source && {alive _source}};
                    if (!_sourceAlive) then {
                        if (!isNull _source && {_profile isEqualType []}) then {
                            private _profileUnits = [_profile,"units",[]] call ALiVE_fnc_hashGet;
                            if (_profileUnits isEqualType [] && {_source in _profileUnits}) then {
                                [_profile,"handleDeath",_source] call ALiVE_fnc_profileEntity;
                            };
                        };
                    } else {
                        private _snapshot = +([_session,"targetSnapshot",[]] call ALiVE_fnc_hashGet);
                        if (count _snapshot >= 11 && {count _currentState >= 6}) then {
                            _snapshot set [1,_currentState select 0];
                            _snapshot set [2,_currentState select 1];
                            _snapshot set [4,_currentState select 2];
                            _snapshot set [5,_currentState select 3];
                            _snapshot set [6,_currentState select 4];
                            _snapshot set [7,_currentState select 5];
                        };
                        if (!isNull _source) then {moveOut _source; unassignVehicle _source};
                        private _profileUnits = if (_profile isEqualType []) then {[_profile,"units",[]] call ALiVE_fnc_hashGet} else {[]};
                        private _profileIndex = if (_profileUnits isEqualType []) then {_profileUnits find _source} else {-1};
                        if (_profileIndex < 0) then {_profileIndex = [_session,"profileIndex",-1] call ALiVE_fnc_hashGet};
                        private _recreate = [_logic,"opsRecreateTakeoverUnit",[
                            _playerID,_targetGroup,_snapshot,_profileID,_profileIndex,[_session,"targetWasLeader",false] call ALiVE_fnc_hashGet
                        ]] call MAINCLASS;
                        _cleanupComplete = _recreate select 0;
                        if (_cleanupComplete) then {
                            private _replacement = _recreate select 2;
                            if (_profileUnits isEqualType [] && {_profileIndex >= 0} && {_profileIndex < count _profileUnits}) then {
                                _profileUnits set [_profileIndex,_replacement];
                                [_profile,"units",_profileUnits] call ALiVE_fnc_hashSet;
                            };
                            if ([_session,"targetWasLeader",false] call ALiVE_fnc_hashGet && {_profile isEqualType []} && {!(_profile isEqualTo [])}) then {
                                [_profile,"leader",_replacement] call ALiVE_fnc_hashSet
                            };
                        } else {
                            [_session,"status","RECREATE_FAILED"] call ALiVE_fnc_hashSet;
                            [_logic,_sessionKey,_session] call ALiVE_fnc_hashSet;
                        };
                    };
                } else {
                    // The handoff had not committed yet, so the original object
                    // still exists and only needs to be made physical again.
                    if (!isNull _selected) then {
                        _selected enableSimulationGlobal true;
                        _selected hideObjectGlobal false;
                        _selected allowDamage true;
                        _selected setVariable ["ALiVE_SCOMTakeoverUID",nil,true];
                        if ([_session,"targetWasLeader",false] call ALiVE_fnc_hashGet) then {
                            [_logic,"opsApplyGroupLeadership",[_targetGroup,_selected,true]] call MAINCLASS;
                        };
                    };
                };

                if (!isNull _source) then {
                    _source setVariable ["profileID",nil,true];
                    _source setVariable ["profileIndex",nil,true];
                    _source setVariable ["ALiVE_ignore_HC",nil,true];
                };
                if (_cleanupComplete) then {
                    [_logic,"opsResumeProfileWaypoints",[_playerID,_profileID,_profile,_targetGroup]] call MAINCLASS;
                };
            } else {
                private _prep = [_logic,_prepKey,[]] call ALiVE_fnc_hashGet;
                if (count _prep >= 2) then {_profileID = _prep select 1};
            };

            if (_cleanupComplete && {_profileID != ""}) then {
                [_logic,"opsReleaseProfilePin",[_playerID,_profileID]] call MAINCLASS;
            };
            if (_cleanupComplete) then {
                [_logic,format ["opsInstantJoinCancelled_%1",_playerID],true] call ALiVE_fnc_hashSet;
                [_logic,_prepKey,[]] call ALiVE_fnc_hashSet;
                [_logic,_sessionKey,[]] call ALiVE_fnc_hashSet;
            };
        };

    };

    case "opsCancelJoinActive": {

        if (_args isEqualType [] && {count _args >= 1}) then {
            private _playerID = _args select 0;
            private _sessionKey = format ["opsInstantJoinSession_%1",_playerID];
            private _prepKey = format ["opsInstantJoinPrep_%1",_playerID];
            private _session = [_logic,_sessionKey,[]] call ALiVE_fnc_hashGet;
            private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;

            if (_session isEqualTo []) exitWith {
                private _position = if (isNull _player) then {[]} else {getPosATL _player};
                [_logic,"opsCancelJoinPrep",[_playerID,_position]] call MAINCLASS;
                if (!isNull _player) then {
                    _player allowDamage true;
                    ["OPS_JOIN_RESTORE_RESULT",[true,"NO_ACTIVE_SESSION"]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient",_player];
                };
            };

            _player = [_session,"player",_player] call ALiVE_fnc_hashGet;
            private _selected = [_session,"selected",objNull] call ALiVE_fnc_hashGet;

            if (isNull _player || {!alive _player}) exitWith {
                [_logic,"opsJoinPlayerKilled",[_playerID,_player]] call MAINCLASS;
            };

            private _status = [_session,"status",""] call ALiVE_fnc_hashGet;
            if (_status == "RESTORING") exitWith {};
            if (_status in ["AWAITING_RESPAWN","RESPAWN_PROCESSING","CHOOSING_REPLACEMENT"]) exitWith {
                private _profileID = [_session,"profileID",""] call ALiVE_fnc_hashGet;
                private _profile = [_session,"profile",[]] call ALiVE_fnc_hashGet;
                private _targetGroup = [_session,"targetGroup",grpNull] call ALiVE_fnc_hashGet;
                [_logic,"opsResumeProfileWaypoints",[_playerID,_profileID,_profile,_targetGroup]] call MAINCLASS;
                if (_profileID != "") then {[_logic,"opsReleaseProfilePin",[_playerID,_profileID]] call MAINCLASS};
                _player hideObjectGlobal false;
                _player allowDamage true;
                _player setVariable ["profileID",nil,true];
                _player setVariable ["profileIndex",nil,true];
                _player setVariable ["ALiVE_ignore_HC",nil,true];
                [_logic,_prepKey,[]] call ALiVE_fnc_hashSet;
                [_logic,_sessionKey,[]] call ALiVE_fnc_hashSet;
                ["OPS_JOIN_RESTORE_RESULT",[true,"CANCELLED_REPLACEMENT_SELECTION"]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient",_player];
            };

            private _captureVehicleRole = {
                params ["_unit"];
                private _vehicle = vehicle _unit;
                if (_vehicle isEqualTo _unit) exitWith {[objNull,[]]};
                private _rowIndex = (fullCrew [_vehicle,"",false]) findIf {(_x select 0) isEqualTo _unit};
                if (_rowIndex < 0) exitWith {[_vehicle,[]]};
                private _row = (fullCrew [_vehicle,"",false]) select _rowIndex;
                [_vehicle,[toLower (_row param [1,"",[""]]),_row param [2,-1,[0]],_row param [3,[],[[]]]]]
            };
            private _currentVehicleRole = [_player] call _captureVehicleRole;
            [_session,"currentTargetState",[
                getPosATL _player,getDir _player,getUnitLoadout _player,damage _player,
                _currentVehicleRole select 0,_currentVehicleRole select 1
            ]] call ALiVE_fnc_hashSet;

            private _originalGroup = [_session,"originalGroup",grpNull] call ALiVE_fnc_hashGet;
            if (isNull _originalGroup) then {
                _originalGroup = createGroup ([_session,"originalSide",side _player] call ALiVE_fnc_hashGet);
                [_session,"originalGroup",_originalGroup] call ALiVE_fnc_hashSet;
            };

            [_player] joinSilent _originalGroup;
            private _joinDeadline = diag_tickTime + 8;
            waitUntil {
                sleep 0.1;
                (group _player isEqualTo _originalGroup) || {diag_tickTime >= _joinDeadline}
            };

            if !(group _player isEqualTo _originalGroup) exitWith {
                ["OPS_JOIN_RESTORE_RESULT",[false,"ORIGINAL_GROUP_JOIN_FAILED"]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient",_player];
            };

            [_session,"status","RESTORING"] call ALiVE_fnc_hashSet;
            [_logic,_sessionKey,_session] call ALiVE_fnc_hashSet;
            ["OPS_JOIN_RESTORE",[
                _playerID,_player,_originalGroup,[_session,"originalState"] call ALiVE_fnc_hashGet
            ]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient",_player];
        };

    };

    case "opsJoinRestoreComplete": {

        if (_args isEqualType [] && {count _args >= 2}) then {
            _args params ["_playerID","_success"];
            private _sessionKey = format ["opsInstantJoinSession_%1",_playerID];
            private _prepKey = format ["opsInstantJoinPrep_%1",_playerID];
            private _session = [_logic,_sessionKey,[]] call ALiVE_fnc_hashGet;
            if !(_session isEqualTo []) then {
                private _player = [_session,"player",objNull] call ALiVE_fnc_hashGet;
                private _selected = [_session,"selected",objNull] call ALiVE_fnc_hashGet;
                private _targetGroup = [_session,"targetGroup",grpNull] call ALiVE_fnc_hashGet;
                private _currentState = [_session,"currentTargetState",[]] call ALiVE_fnc_hashGet;
                private _profile = [_session,"profile",[]] call ALiVE_fnc_hashGet;
                private _profileID = [_session,"profileID",""] call ALiVE_fnc_hashGet;
                private _roleRestored = true;

                if ([_session,"selectedDeleted",false] call ALiVE_fnc_hashGet) then {
                    _roleRestored = count _currentState >= 6;
                    private _snapshot = +([_session,"targetSnapshot",[]] call ALiVE_fnc_hashGet);
                    if (_roleRestored && {count _snapshot >= 11}) then {
                        _snapshot set [1,_currentState select 0];
                        _snapshot set [2,_currentState select 1];
                        _snapshot set [4,_currentState select 2];
                        _snapshot set [5,_currentState select 3];
                        _snapshot set [6,_currentState select 4];
                        _snapshot set [7,_currentState select 5];

                        private _profileUnits = if (_profile isEqualType []) then {[_profile,"units",[]] call ALiVE_fnc_hashGet} else {[]};
                        private _profileIndex = if (_profileUnits isEqualType []) then {_profileUnits find _player} else {-1};
                        if (_profileIndex < 0) then {_profileIndex = [_session,"profileIndex",-1] call ALiVE_fnc_hashGet};
                        private _recreate = [_logic,"opsRecreateTakeoverUnit",[
                            _playerID,_targetGroup,_snapshot,_profileID,_profileIndex,[_session,"targetWasLeader",false] call ALiVE_fnc_hashGet
                        ]] call MAINCLASS;
                        _roleRestored = _recreate select 0;
                        if (_roleRestored) then {
                            _selected = _recreate select 2;
                            if (_profileUnits isEqualType [] && {_profileIndex >= 0} && {_profileIndex < count _profileUnits}) then {
                                _profileUnits set [_profileIndex,_selected];
                                [_profile,"units",_profileUnits] call ALiVE_fnc_hashSet;
                            };
                            if ([_session,"targetWasLeader",false] call ALiVE_fnc_hashGet && {_profile isEqualType []} && {!(_profile isEqualTo [])}) then {
                                [_profile,"leader",_selected] call ALiVE_fnc_hashSet
                            };
                            [_session,"selected",_selected] call ALiVE_fnc_hashSet;
                        };
                    } else {
                        _roleRestored = false;
                    };
                    _success = _success && _roleRestored;
                };

                if (!([_session,"selectedDeleted",false] call ALiVE_fnc_hashGet) && {!isNull _selected} && {count _currentState >= 6}) then {
                    if (!isNull _targetGroup && {!(_selected in units _targetGroup)}) then {
                        [_selected] joinSilent _targetGroup;
                        private _joinDeadline = diag_tickTime + 8;
                        waitUntil {
                            sleep 0.1;
                            (group _selected isEqualTo _targetGroup) || {diag_tickTime >= _joinDeadline}
                        };
                        _success = _success && {group _selected isEqualTo _targetGroup};
                    };
                    _currentState params ["_position","_direction","_loadout","_damage","_vehicle","_vehicleRole"];
                    _selected enableSimulationGlobal true;
                    moveOut _selected;
                    unassignVehicle _selected;
                    if (count _loadout > 0) then {_selected setUnitLoadout _loadout};
                    _selected setDir _direction;
                    _selected setPosATL _position;
                    _selected setDamage (_damage min 0.95);

                    if (!isNull _vehicle && {alive _vehicle} && {count _vehicleRole > 0}) then {
                        private _roleKind = toLower (_vehicleRole param [0,"",[""]]);
                        switch (_roleKind) do {
                            case "driver": {_selected assignAsDriver _vehicle; _selected moveInDriver _vehicle};
                            case "gunner": {_selected assignAsGunner _vehicle; _selected moveInGunner _vehicle};
                            case "commander": {_selected assignAsCommander _vehicle; _selected moveInCommander _vehicle};
                            case "turret": {
                                private _turretPath = _vehicleRole param [2,[],[[]]];
                                _selected assignAsTurret [_vehicle,_turretPath];
                                _selected moveInTurret [_vehicle,_turretPath];
                            };
                            case "cargo": {
                                private _cargoIndex = _vehicleRole param [1,-1,[0]];
                                if (_cargoIndex >= 0) then {
                                    _selected assignAsCargoIndex [_vehicle,_cargoIndex];
                                    _selected moveInCargo [_vehicle,_cargoIndex];
                                } else {
                                    _selected assignAsCargo _vehicle;
                                    _selected moveInCargo _vehicle;
                                };
                            };
                        };
                    };

                    _selected allowDamage true;
                    _selected hideObjectGlobal false;
                    _selected setVariable ["ALiVE_SCOMTakeoverUID",nil,true];
                    if (!isNull _targetGroup && {[_session,"targetWasLeader",false] call ALiVE_fnc_hashGet}) then {
                        [_logic,"opsApplyGroupLeadership",[_targetGroup,_selected,true]] call MAINCLASS;
                    };
                };

                private _originalGroup = [_session,"originalGroup",grpNull] call ALiVE_fnc_hashGet;
                if (!isNull _player) then {
                    _player hideObjectGlobal false;
                    if (_roleRestored) then {
                        _player setVariable ["profileID",nil,true];
                        _player setVariable ["profileIndex",nil,true];
                        _player setVariable ["ALiVE_ignore_HC",nil,true];
                    };
                    if (!isNull _originalGroup && {[_session,"originalWasLeader",false] call ALiVE_fnc_hashGet}) then {
                        [_logic,"opsApplyGroupLeadership",[_originalGroup,_player,true]] call MAINCLASS;
                    };
                };

                if (_roleRestored) then {
                    [_logic,"opsResumeProfileWaypoints",[_playerID,_profileID,_profile,_targetGroup]] call MAINCLASS;
                    if (_profileID != "") then {
                        [_logic,"opsReleaseProfilePin",[_playerID,_profileID]] call MAINCLASS;
                    };
                    [_logic,_prepKey,[]] call ALiVE_fnc_hashSet;
                    [_logic,_sessionKey,[]] call ALiVE_fnc_hashSet;
                } else {
                    [_session,"status","RECREATE_FAILED"] call ALiVE_fnc_hashSet;
                    [_logic,_sessionKey,_session] call ALiVE_fnc_hashSet;
                };

                if (!isNull _player) then {
                    ["OPS_JOIN_RESTORE_RESULT",[_success,if (_success) then {"RESTORED"} else {"RESTORE_FAILED"}]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient",_player];
                };
            };
        };

    };

    case "opsCancelJoinPrep": {

        if (_args isEqualType [] && {count _args >= 2}) then {
            _args params ["_playerID","_initialPosition"];
            [_logic,format ["opsInstantJoinCancelled_%1",_playerID],true] call ALiVE_fnc_hashSet;
            private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;

            private _prepKey = format ["opsInstantJoinPrep_%1",_playerID];
            private _prep = [_logic,_prepKey,[]] call ALiVE_fnc_hashGet;
            if (count _prep >= 2) then {
                [_logic,"opsReleaseProfilePin",[_playerID,_prep select 1]] call MAINCLASS;
                [_logic,_prepKey,[]] call ALiVE_fnc_hashSet;
            };

            if (!isNull _player) then {
                if (_initialPosition isEqualType [] && {count _initialPosition >= 2}) then {
                    _player setPos _initialPosition;
                };
                _player hideObjectGlobal false;
            };
        };

    };

    case "opsSpectateGroup": {

        if (_args isEqualType []) then {

            _args params ["_playerID","_profileID"];

            private _debug = [_logic,"debug"] call ALiVE_fnc_hashGet;

            // get profile

            private _profile = [MOD(profileHandler), "getProfile", _profileID] call ALiVE_fnc_profileHandler;

            if !(isnil "_profile") then {

                if !([_logic,"opsCallerAuthorizedForProfile",[_playerID,_profile]] call MAINCLASS) exitwith {
                    private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
                    ["OPS_RESET", [_playerID,[]]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player];
                };

                // enforce the Spectate toggle server-side, not just in the UI
                if !([_logic,"scomOpsAllowSpectate",false] call ALiVE_fnc_hashGet) exitwith {
                    private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
                    ["OPS_RESET", [_playerID,[]]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player];
                };

                private _faction = _profile select 2 select 29;
                private _position = _profile select 2 select 2;
                private _vehiclesInCommandOf = _profile select 2 select 8;

                _position = _position getPos [50, random 360];

                if (surfaceIsWater _position) then {
                    _position = [_position] call ALiVE_fnc_getClosestLand;
                };

                private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;

                if (!isnil "_player") then {

                    _player hideObjectGlobal true;

                    // with Share Places between Players on, the group they watch comes in before the others waiting
                    _player setVariable ["ALiVE_fairMovedTo", [_profileID, time]];
                    _player setPos _position;

                    waitUntil {_profile select 2 select 1}; // active

                    sleep 2;

                    private _group = _profile select 2 select 13;
                    private _unit = selectRandom (units _group);

                    private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
                    ["OPS_GROUP_SPECTATE_READY", [_playerID,[_unit]]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player];

                };

            } else {

                private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
                ["OPS_RESET", [_playerID,[]]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player];

            };
        };

    };

    case "opsLockGroup": {

        if (_args isEqualType []) then {

            _args params [["_playerID","",[""]],["_profileID","",[""]],["_lock",false,[false]]];

            private _profile = [MOD(profileHandler),"getProfile", _profileID] call ALiVE_fnc_profileHandler;

            if (isnil "_profile") exitwith {
                private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
                ["OPS_RESET", [_playerID,[]]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player];
            };

            if !([_logic,"opsCallerAuthorizedForProfile",[_playerID,_profile]] call MAINCLASS) exitwith {
                private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
                ["OPS_RESET", [_playerID,[]]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player];
            };

            [_profile,"busy", _lock] call ALiVE_fnc_hashSet;
            [_profile,"busyReason", ["", "tablet"] select _lock] call ALIVE_fnc_hashSet;

            private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
            ["OPS_GROUP_LOCK_UPDATED", [_playerID,[_profileID,_lock]]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player];

        };

    };

    case "intelTypeSelected": {

        if (_args isEqualType []) then {

            _args params ["_playerID","_type","_limit","_side","_faction"];

            private _debug = [_logic,"debug"] call ALiVE_fnc_hashGet;

            // never trust the client-sent limit/side/faction - re-derive from the
            // caller against the authoritative Intel-tab limit

            _limit = [_logic,"intelLimit","SIDE"] call ALiVE_fnc_hashGet;
            private _callerPlayer = [_playerID] call ALiVE_fnc_getPlayerByUID;
            if (isNull _callerPlayer) exitWith {};
            _side = [_logic,"opsPlayerSideText",_callerPlayer] call MAINCLASS;
            _faction = faction _callerPlayer;

            switch (_type) do {

                case "Objectives": {

                    private["_objectiveData","_opcom","_opcomFactions","_opcomSide"];

                    // get opcoms available by limit set on intel

                    _opcomData = [];

                    if (!isnil "OPCOM_INSTANCES") then {

                        {
                            	private _opcom = _x;
				private _opcomID = [_opcom,"opcomID"] call ALiVE_fnc_hashGet;
				private _opcomName = [_opcom,"name"] call ALiVE_fnc_hashGet;
				private _opcomSide = [_opcom,"side"] call ALiVE_fnc_hashGet;
							
				switch(_limit) do {
					case "SIDE": {
						private _opcomSide = [_opcom,"side"] call ALiVE_fnc_hashGet;
									
						if (_side == _opcomSide) then {
							_opcomData pushBack [_opcomID,_opcomName,_opcomSide];
						};
					};
					case "FACTION": {
						private _opcomFactions = [_opcom,"factions"] call ALiVE_fnc_HashGet;

						if (_faction in _opcomFactions) then {
							_opcomData pushBack [_opcomID,_opcomName,_opcomSide];
						};
					};
					case "ALL": {
						_opcomData pushBack [_opcomID,_opcomName,_opcomSide];
					};
				};

                        } foreach OPCOM_INSTANCES;

                    };

                    // send the data back to the players SCOM tablet

                    private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
                    ["OPCOM_SIDES_AVAILABLE", [_playerID,_opcomData]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player];

                };

                case "Marking": {

                    private[
                        "_opcoms","_profilesBySide","_knownEnemiesBySide","_opcom","_profileByType",
                        "_profIDs","_typeData","_profile","_profilePosition","_attackID"
                    ];

                    // get inactive profiles available by limit set on intel

                    _opcoms = [];
                    _profilesBySide = [[],[],[]];   // east, west, indep
                    _knownEnemiesBySide = [[],[],[]];

                    if (!isnil "OPCOM_instances") then {

                        switch(_limit) do {
                            case "SIDE": {
                                {
                                    if (_side == ([_x,"side","WEST"] call ALiVE_fnc_hashGet)) then {
                                        _opcoms pushback _x;
                                    };
                                } foreach OPCOM_instances;
                            };
                            case "FACTION": {
                                {
                                    if (_faction in ([_x,"factions",[]] call ALiVE_fnc_hashGet)) then {
                                        _opcoms pushback _x;
                                    };
                                } foreach OPCOM_instances;
                            };
                            case "ALL": {
                                _opcoms = OPCOM_instances;
                            };
                        };

                        {
                            _opcom = _x;
                            _profileByType = [];
                            _side = [_opcom,"side","WEST"] call ALiVE_fnc_hashGet;

                            {
                                _profIDs = [_opcom,_x,[]] call ALiVE_fnc_hashGet;
                                _typeData = [];

                                {
                                    _profile = [MOD(profileHandler), "getProfile", _x] call ALiVE_fnc_profileHandler;

                                    if !(isnil "_profile") then {
                                        _profilePosition = _profile select 2 select 2;
                                        _attackID = [_profile,"attackID", ""] call ALiVE_fnc_hashGet;
                                        _typeData pushback [_profilePosition,_attackID];
                                    };
                                } foreach _profIDs;

                                _profileByType pushback _typeData;
                            } foreach ["infantry","motorized","mechanized","armored","artillery","AAA","air","sea"];

                            switch (_side) do {
                                case "EAST": {(_profilesBySide select 0) pushback _profileByType};
                                case "WEST": {(_profilesBySide select 1) pushback _profileByType};
                                case "GUER": {(_profilesBySide select 2) pushback _profileByType};
                            };

                            private _knownEnemies = [_opcom,"knownentities",[]] call ALiVE_fnc_hashGet; // visible enemy - [id,pos]
                            {
                                private _profile = [MOD(profileHandler), "getProfile", _x select 0] call ALiVE_fnc_profileHandler;

                                if !(isnil "_profile") then {
                                    _side = _profile select 2 select 3;

                                    switch (_side) do {
                                        case "EAST": {(_knownEnemiesBySide select 0) pushbackunique (_x select 1)};
                                        case "WEST": {(_knownEnemiesBySide select 1) pushbackunique (_x select 1)};
                                        case "GUER": {(_knownEnemiesBySide select 2) pushbackunique (_x select 1)};
                                    };
                                };
                                false
                            } count _knownEnemies;
                            false
                        } count _opcoms;

                    };

                    // send the data back to the players SCOM tablet

                    private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
                    ["UNIT_MARKING", [_playerID,_profilesBySide,_knownEnemiesBySide]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player];

                };

                case "IMINT": {

                    // enforce the Image Intelligence toggle server-side, not just in the UI
                    if !([_logic,"scomOpsAllowImageIntelligence",false] call ALiVE_fnc_hashGet) exitwith {
                        private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
                        ["IMINT_SOURCES_AVAILABLE", [_playerID,[]]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player];
                    };

                    private ["_sources","_transportArray","_casArray"];

                    // return all possible IMINT sources

                    _sources = [];

                    _side = [_side] call ALiVE_fnc_sideTextToObject;

                    if !(isnil "NEO_radioLogic") then {

                        // add aerial combat support vehicles

                        _transportArray = NEO_radioLogic getVariable [format ["NEO_radioTrasportArray_%1", _side], []];
                        {
                            private _veh = _x select 0;
                            private _name = _x select 2;
                            _sources pushback [_veh,_name]
                        } foreach _transportArray;

                        _casArray = NEO_radioLogic getVariable [format ["NEO_radioCasArray_%1", _side], []];
                        {
                            private _veh = _x select 0;
                            private _name = _x select 2;
                            _sources pushback [_veh,_name]
                        } foreach _casArray;

                    };

                    // add all uavs connected to a unit

                    {
                        if (side group _x == _side) then {

                            // get unit connected uav if one exists

                            private _connectedUAV = getConnectedUAV _x;

                            if !(isnull _connectedUAV) then {
                                private _droneType = getText (configFile >> "CfgVehicles" >> (typeOf _connectedUAV) >> "displayName");
                                private _name = format ["%1 - %2", _droneType, name _x];

                                _sources pushback [_connectedUAV,_name];
                            };

                            // if unit is in non-CS air vehicle and is driver, add vehicle

                            private _vehicle = vehicle _x;
                            if (_vehicle != _x && {driver _vehicle == _x} && {_vehicle isKindOf "Air"} && {!(_vehicle getVariable ["ALiVE_CombatSupport",false])}) then {

                                // ensure unit is not uav ai logic...
                                if !(unitIsUAV _x) then {
                                    private _vehicleName = getText (configFile >> "CfgVehicles" >> (typeOf _vehicle) >> "displayName");
                                    private _name = format ["%1 - %2", _vehicleName, name _x];

                                    _sources pushback [_vehicle,_name];
                                };
                            };
                        };

                        false
                    } count allUnits;

                    // send the data back to the players SCOM tablet

                    private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
                    ["IMINT_SOURCES_AVAILABLE", [_playerID,_sources]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player];

                };

            };

        };

    };

    case "intelOPCOMSelected": {

        if (_args isEqualType []) then {

            _args params [["_playerID","",[""]],["_selOpcom",[],[[]]]];

            if (count _selOpcom < 1) exitWith {};

            private _selOpcomID = (_selOpcom select 0);
            private _debug = [_logic,"debug"] call ALiVE_fnc_hashGet;

            // authorize the caller for this commander before returning objective intel
            private _authOpcom = [_logic,"opsFindOPCOM", _selOpcomID] call MAINCLASS;
            if !([_logic,"opsCallerAuthorizedForOpcom",[_playerID,_authOpcom,"intelLimit"]] call MAINCLASS) exitWith {
                private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
                ["OPCOM_OBJECTIVES", [_playerID,[]]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player];
            };

            // get objective state by selected opcom

            private _objectiveData = [];

            // The groups on each objective, each with what it is doing there, only for a commander on the player's own side
            // or a friendly one (#1234). The groups were looked up with "_" for "_x", so none was ever found and sent.
            private _caller = [_playerID] call ALiVE_fnc_getPlayerByUID;
            private _opcomSideObj = if (isNil "_authOpcom") then { sideUnknown } else { [[_authOpcom, "side", ""] call ALiVE_fnc_hashGet] call ALIVE_fnc_sideTextToObject };
            private _friendly = !isNull _caller && {_opcomSideObj isEqualType west} && {_opcomSideObj != sideUnknown} && {((side group _caller) getFriend _opcomSideObj) >= 0.6};
            private _place = {
                private _l = nearestLocations [_this, ["NameCityCapital", "NameCity", "NameVillage", "NameLocal", "Hill", "Airport"], 700];
                if (_l isNotEqualTo [] && {text (_l select 0) != ""}) then { text (_l select 0) } else { "grid " + mapGridPosition _this }
            };

            if (!isnil "OPCOM_instances") then {

                {
                    private _opcom = _x;
                    private _opcomID = [_opcom,"opcomID"] call ALiVE_fnc_hashGet;

                    if (_selOpcomID == _opcomID) then {

                        {
                            private _center = [_x,"center",[]] call ALiVE_fnc_hashGet;
                            private _size = [_x,"size",150] call ALiVE_fnc_hashGet;
                            private _tacom_state = [_x,"tacom_state","unassigned"] call ALiVE_fnc_hashGet;
                            private _opcom_state = [_x,"opcom_state","unassigned"] call ALiVE_fnc_hashGet;
                            private _section = [_x,"section"] call ALiVE_fnc_hashGet;

                            private _sections = [];

                            if (!isnil "_section" && {_friendly}) then {
                                private _task = switch (toLower _opcom_state) do {
                                    case "attack";
                                    case "attacking": { "Attacking" };
                                    case "defend";
                                    case "defending": { "Defending" };
                                    case "reserve";
                                    case "reserving": { "Holding" };
                                    default { switch (toLower _tacom_state) do { case "recon": { "Scouting" }; case "capture": { "Taking" }; default { "Moving to" } } };
                                };
                                private _label = format ["%1 %2", _task, _center call _place];
                                {
                                    private _profile = [MOD(profileHandler),"getProfile", _x] call ALiVE_fnc_profileHandler;

                                    if !(isnil "_profile") then {
                                        private _position = _profile select 2 select 2;
                                        private _dir = _position getDir _center;

                                        _sections pushBack [_position,_dir,_label];
                                    };
                                } foreach _section;
                            };

                            _objectiveData pushBack [_size,_center,_tacom_state,_opcom_state,_sections];

                        } foreach ([_opcom,"objectives",[]] call ALiVE_fnc_HashGet);

                    };

                } foreach OPCOM_INSTANCES;

            };

            // with debug on: what the Intel tab gets, each objective's groups by their label (#1234)
            if (_debug) then {
                ["SCOM - intel on commander %1 for %2: %3 objectives, groups %4", _selOpcomID, _playerID, count _objectiveData, (_objectiveData apply { (_x select 4) apply { _x param [2, ""] } }) select { _x isNotEqualTo [] }] call ALiVE_fnc_dump;
            };

            // send the data back to the players SCOM tablet

            private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
            ["OPCOM_OBJECTIVES", [_playerID,_objectiveData]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player];

        };
    };

    case "opsFindOPCOM": {

        // resolve a selected-opcom ID to its live OPCOM handler, nil if gone

        private _selOpcomID = _args;

        if !(_selOpcomID isEqualType "") exitWith {};   // crafted non-string id - treat as not found

        if (!isnil "OPCOM_instances") then {
            private _index = OPCOM_instances findIf { ([_x,"opcomID",""] call ALiVE_fnc_hashGet) == _selOpcomID };
            if (_index != -1) then {
                _result = OPCOM_instances select _index;
            };
        };

    };

    case "opsPlayerSideText": {

        // ALiVE side text (EAST/WEST/GUER) for a player unit - server-side mirror
        // of the client chain in fnc_SCOM init (keep the two in sync)

        private _unit = _args;
        _result = "";

        if (isNull _unit) exitWith {};

        private _sideNumber = [side group _unit] call ALIVE_fnc_sideObjectToNumber;
        private _sideText = [_sideNumber] call ALIVE_fnc_sideNumberToText;

        if (_sideText == "CIV") then {
            private _factionSide = (faction _unit) call ALiVE_fnc_factionSide;
            _sideNumber = [_factionSide] call ALIVE_fnc_sideObjectToNumber;
            _sideText = [_sideNumber] call ALIVE_fnc_sideNumberToText;
        };

        _result = _sideText;

    };

    case "opsCallerAuthorizedForOpcom": {

        // may the authenticated player direct or inspect this already-resolved
        // commander, under the server-side limit at _limitKey ("opsLimit" for the
        // Ops tab, "intelLimit" for the Intel tab). "ALL" is the GM cross-side mode

        _args params ["_playerID","_opcom",["_limitKey","opsLimit",[""]]];

        _result = true;

        if (isnil "_opcom") exitWith {};    // no commander to protect - the op's own missing path answers

        private _limit = [_logic,_limitKey,"SIDE"] call ALiVE_fnc_hashGet;
        if (_limit == "ALL") exitWith {};

        _result = false;

        private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
        if (isNull _player) exitWith {};

        if (_limit == "FACTION") then {
            // any case: a faction's units may write it b_araf for the class B_ARAF
            _result = (([_opcom,"factions",[]] call ALiVE_fnc_hashGet) findIf { _x == faction _player }) > -1;
        } else {
            _result = ([_logic,"opsPlayerSideText",_player] call MAINCLASS) == ([_opcom,"side",""] call ALiVE_fnc_hashGet);
        };

    };

    case "opsCallerAuthorizedForProfile": {

        // gate for group/profile ops - honours the same limit the list builder used
        // (ALL passes, FACTION compares faction, otherwise side) so a crafted event
        // cannot reach a profile the tablet would never have listed

        _args params ["_playerID","_profile"];

        _result = false;

        if (isnil "_profile") exitWith {};

        private _limit = [_logic,"opsLimit","SIDE"] call ALiVE_fnc_hashGet;
        if (_limit == "ALL") exitWith {_result = true};

        private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
        if (isNull _player) exitWith {};

        if (_limit == "FACTION") then {
            _result = (faction _player) == (_profile select 2 select 29);
        } else {
            _result = ([_logic,"opsPlayerSideText",_player] call MAINCLASS) == (_profile select 2 select 3);
        };

    };

    case "opsSendObjectivesDenied": {

        // reply with an EMPTY objectives snapshot - never packs commander data

        _args params ["_playerID","_selOpcom"];

        private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
        ["OPS_OBJECTIVES", [_playerID,[_selOpcom,[],[false,0,false,"Not authorized for this commander"]]]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player];

    };

    case "opsSendObjectives": {

        // pack the selected commander's objectives IN ARRAY ORDER (array order
        // is the commander's priority queue) and reply with a full snapshot -
        // every mutation op ends here so the client never tracks indices

        if (_args isEqualType []) then {

            _args params ["_playerID","_selOpcom",["_statusText","",[""]]];

            private _selOpcomID = _selOpcom select 0;
            private _opcom = [_logic,"opsFindOPCOM", _selOpcomID] call MAINCLASS;

            // single reply sink for the objectives flow - deny when the caller is not
            // authorized for a resolved commander, so no pre-gate reply path (e.g. the
            // "objectives disabled" branch of the mutation ops) can leak its objectives
            if (!isnil "_opcom" && {!([_logic,"opsCallerAuthorizedForOpcom",[_playerID,_opcom,"opsLimit"]] call MAINCLASS)}) exitwith {
                [_logic,"opsSendObjectivesDenied",[_playerID,_selOpcom]] call MAINCLASS;
            };

            private _objectiveData = [];

            if (isnil "_opcom") then {
                if (_statusText == "") then {_statusText = "Commander no longer available"};
            } else {
                // rebuild the selection tuple from the resolved commander so the quota
                // count and the echoed label are authoritative, not client-supplied
                _selOpcom = [
                    [_opcom,"opcomID",_selOpcomID] call ALiVE_fnc_hashGet,
                    [_opcom,"name",""] call ALiVE_fnc_hashGet,
                    [_opcom,"side",""] call ALiVE_fnc_hashGet
                ];

                // An insurgency commander takes player objectives as well (#974): with nobody free it
                // borrows insurgents from its other operations, never an installation's guards.
                call {
                    {
                        _objectiveData pushBack [
                            [_x,"objectiveID",""] call ALiVE_fnc_hashGet,
                            [_x,"center",[]] call ALiVE_fnc_hashGet,
                            [_x,"size",150] call ALiVE_fnc_hashGet,
                            [_x,"opcom_state","unassigned"] call ALiVE_fnc_hashGet,
                            [_x,"objectiveType","unknown"] call ALiVE_fnc_hashGet,
                            [_x,"playerCreated",false] call ALiVE_fnc_hashGet,
                            // who set it: "player", "warroom" or "zeus"
                            [_x,"issuedBy","player"] call ALiVE_fnc_hashGet
                        ];
                    } foreach ([_opcom,"objectives",[]] call ALiVE_fnc_HashGet);
                };
            };

            private _enabled = [_logic,"playerObjectivesEnabled",false] call ALiVE_fnc_hashGet;
            private _cooldown = [_logic,"playerObjectiveCooldown",300] call ALiVE_fnc_hashGet;
            private _maxObjectives = [_logic,"maxPlayerObjectives",3] call ALiVE_fnc_hashGet;
            private _cooldowns = [_logic,"playerObjectiveCooldowns"] call ALiVE_fnc_hashGet;

            private _cooldownRemaining = 0;
            if (!isnil "_cooldowns") then {
                private _lastDesignation = [_cooldowns,_playerID,-999999] call ALiVE_fnc_hashGet;
                _cooldownRemaining = 0 max (_cooldown - (time - _lastDesignation));
            };

            // only count against a resolved commander's side - never a client-supplied one
            private _maxReached = false;
            if (!isnil "_opcom") then {
                _maxReached = ([_logic,"opsCountPlayerObjectives", _selOpcom select 2] call MAINCLASS) >= _maxObjectives;
            };

            // the Commander seat's refusal, if it stops this player: the tablet greys Designate and says why
            private _seatWhy = "";
            if (!isnil "_opcom" && {!([_logic,"cmdMayDirect",[_playerID,_selOpcom select 2]] call MAINCLASS)}) then {
                _seatWhy = [_logic,"cmdWhyNot",[_playerID,_selOpcom select 2]] call MAINCLASS;
            };

            private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
            ["OPS_OBJECTIVES", [_playerID,[_selOpcom,_objectiveData,[_enabled,_cooldownRemaining,_maxReached,_statusText,_seatWhy]]]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player];

        };

    };

    case "opsCountPlayerObjectives": {

        // player-designated objectives currently active across all commanders
        // of the given side; Zeus's own are outside the players' cap

        private _side = _args;
        private _count = 0;

        if (!isnil "OPCOM_instances") then {
            {
                if (([_x,"side",""] call ALiVE_fnc_hashGet) == _side) then {
                    _count = _count + ({[_x,"playerCreated",false] call ALiVE_fnc_hashGet && {([_x,"issuedBy","player"] call ALiVE_fnc_hashGet) != "zeus"}} count ([_x,"objectives",[]] call ALiVE_fnc_HashGet));
                };
            } foreach OPCOM_instances;
        };

        _result = _count;

    };

    case "intelGetLog": {

        // Tablet Intel Log (Eric on Discord, 25 Oct): the caller's side and faction and the Intel limit are
        // the server's own, never the client's

        if (_args isEqualType []) then {

            _args params [["_playerID","",[""]]];

            private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
            if (isNull _player) exitWith {};

            private _rows = [];
            if (!isNil "ALIVE_fnc_intelLog" && {missionNamespace getVariable ["ALiVE_c2istar_intelLogEnabled", false]}) then {
                _rows = ["list", [[_logic,"opsPlayerSideText",_player] call MAINCLASS, faction _player, [_logic,"intelLimit","SIDE"] call ALiVE_fnc_hashGet]] call ALIVE_fnc_intelLog;
            };

            ["INTEL_LOG", [_playerID, _rows]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player];

        };

    };

    case "intelGetPicture": {

        // Tablet Commander's Picture: what the caller's own side's commanders have found out about the objectives they
        // are finding out about (Battlefield Recon). The side is the server's own, never the client's; each
        // commander also passes the Intel limit, and sends positions only when its Intel Markers setting is on.
        // Reply: [uid, mode, [[faction, stance, Intel Wait minutes, positions shared, rows], ...], [[faction, seconds left
        // holding after a capture, its place, seconds left to prepare, its place, tasks asked for], ...], [[commander id,
        // name, side], ...] (the Objectives view)]

        if (_args isEqualType []) then {

            _args params [["_playerID","",[""]]];

            private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
            if (isNull _player) exitWith {};

            // the C2ISTAR setting; a mission made before it existed reads as Read only
            private _mode = missionNamespace getVariable ["ALiVE_c2istar_commanderPicture", "READ"];
            private _out = [];
            private _notes = [];

            if (_mode != "OFF" && {!isNil "OPCOM_instances"}) then {
                private _side = [_logic,"opsPlayerSideText",_player] call MAINCLASS;
                {
                    private _opcom = _x;
                    if (([_opcom,"side",""] call ALiVE_fnc_hashGet) == _side
                        && {[_opcom,"intelCycle",false] call ALiVE_fnc_hashGet}
                        && {[_logic,"opsCallerAuthorizedForOpcom",[_playerID,_opcom,"intelLimit"]] call MAINCLASS}) then {
                        private _withPos = [_opcom,"intelMarkers",false] call ALiVE_fnc_hashGet;
                        _out pushBack [
                            ([_opcom,"factions",[]] call ALiVE_fnc_hashGet) param [0, ""],
                            [_opcom,"controltype",""] call ALiVE_fnc_hashGet,
                            round (([_opcom,"intelTimeout",1200] call ALiVE_fnc_hashGet) / 60),
                            _withPos,
                            [_opcom,"intelPicture",[_withPos]] call ALiVE_fnc_OPCOM
                        ];
                    };
                } forEach OPCOM_instances;
                // what holds each of the side's commanders back right now, for the status line: the pause after a
                // capture and the preparations before an assault (any of its commanders, finding out first or not)
                {
                    private _opcom = _x;
                    if (([_opcom,"side",""] call ALiVE_fnc_hashGet) == _side
                        && {[_logic,"opsCallerAuthorizedForOpcom",[_playerID,_opcom,"intelLimit"]] call MAINCLASS}) then {
                        private _module = [_opcom,"module",objNull] call ALiVE_fnc_hashGet;
                        if (!isNull _module) then {
                            private _occLeft = round (((_module getVariable ["ALiVE_Occ_holdUntil", -1]) - time) max 0);
                            private _occPlace = _module getVariable ["ALiVE_Occ_place", ""];
                            if (_occLeft > 0 && {_occPlace == ""}) then {
                                private _o = ([_opcom,"objectivesByID",createHashMap] call ALiVE_fnc_hashGet) getOrDefault [_module getVariable ["ALiVE_Occ_objectiveID", ""], []];
                                if (_o isNotEqualTo []) then { _occPlace = "grid " + mapGridPosition ([_o,"center",[0,0,0]] call ALiVE_fnc_hashGet) };
                            };
                            private _prep = (_module getVariable ["ALiVE_prep_state", ""]) == "requested";
                            // the force pool of the Military Logistics module that supplies this commander's first
                            // faction: [pool (-1 Infinite), income each payment, minutes apart, paused], [] when none does
                            private _fpFaction = toLower (([_opcom,"factions",[]] call ALiVE_fnc_hashGet) param [0, ""]);
                            private _rate = [];
                            if (!isNil "ALIVE_MLGlobalRegistry" && {_fpFaction != ""}) then {
                                private _mls = [ALIVE_MLGlobalRegistry, "getModules"] call ALIVE_fnc_MLGlobalRegistry;
                                if (!isNil "_mls") then {
                                    {
                                        private _ml = [_mls, _x] call ALIVE_fnc_hashGet;
                                        private _fs = [];
                                        { _fs append ((_x param [1, []]) apply { toLower _x }) } forEach (_ml getVariable ["factions", []]);
                                        if (_rate isEqualTo [] && {_fpFaction in _fs}) then { _rate = [_ml, "incomeRate"] call ALIVE_fnc_ML };
                                    } forEach (_mls select 1);
                                };
                            };
                            // Assault: [grid of the target, wave number, seconds to the next wave], [] when it has none
                            private _assault = [];
                            private _aID = _module getVariable ["ALiVE_Assault_targetID", ""];
                            if (([_opcom,"controltype",""] call ALiVE_fnc_hashGet) == "assault" && {_aID != ""}) then {
                                private _o = ([_opcom,"objectivesByID",createHashMap] call ALiVE_fnc_hashGet) getOrDefault [_aID, []];
                                if (_o isNotEqualTo []) then {
                                    _assault = ["grid " + mapGridPosition ([_o,"center",[0,0,0]] call ALiVE_fnc_hashGet), _module getVariable ["ALiVE_Assault_waveNo", 0],
                                        round (((_module getVariable ["ALiVE_Assault_nextWaveAt", -1]) - time) max 0)];
                                };
                            };
                            _notes pushBack [
                                ([_opcom,"factions",[]] call ALiVE_fnc_hashGet) param [0, ""],
                                _occLeft,
                                _occPlace,
                                [0, round (((_module getVariable ["ALiVE_prep_deadline", -1]) - time) max 0)] select _prep,
                                ["", _module getVariable ["ALiVE_prep_place", ""]] select _prep,
                                [0, count (_module getVariable ["ALiVE_prep_taskIDs", []])] select _prep,
                                _rate,
                                _assault
                            ];
                        };
                    };
                } forEach OPCOM_instances;
            };

            // the side's commanders this player may give objectives, as the Operations page lists them ([id, name, side]),
            // those finding out first; the Commander page's Objectives view uses the first
            private _cmdrs = [];
            if (!isNil "OPCOM_instances") then {
                private _side = [_logic,"opsPlayerSideText",_player] call MAINCLASS;
                private _later = [];
                {
                    if (([_x,"side",""] call ALiVE_fnc_hashGet) == _side
                        && {[_logic,"opsCallerAuthorizedForOpcom",[_playerID,_x,"opsLimit"]] call MAINCLASS}) then {
                        private _entry = [[_x,"opcomID"] call ALiVE_fnc_hashGet, [_x,"name"] call ALiVE_fnc_hashGet, [_x,"side"] call ALiVE_fnc_hashGet];
                        if ([_x,"intelCycle",false] call ALiVE_fnc_hashGet) then { _cmdrs pushBack _entry } else { _later pushBack _entry };
                    };
                } forEach OPCOM_instances;
                _cmdrs append _later;
            };

            ["INTEL_PICTURE", [_playerID, _mode, _out, _notes, _cmdrs]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player];

        };

    };

    case "intelMayControl": {

        // may this player change this commander from the tablet: C2ISTAR's Commander's Picture at Read and orders, the
        // Ops limit, and the C2ISTAR Commander Controls setting (admins only, the default, or anyone the Ops limit
        // admits). The host and singleplayer count as an admin. [player, uid, commander]

        // With the Commander seat on, its holder may too, and anyone else only while the seat lets them give orders.
        _args params ["_player","_playerID","_opcom"];
        private _opcomSide = [_opcom,"side",""] call ALiVE_fnc_hashGet;
        _result = (missionNamespace getVariable ["ALiVE_c2istar_commanderPicture", "READ"]) == "ORDERS"
            && {[_logic,"opsCallerAuthorizedForOpcom",[_playerID,_opcom,"opsLimit"]] call MAINCLASS}
            && {!isMultiplayer || {owner _player == 2} || {(admin owner _player) > 0}
                || {[_logic,"cmdIsHolder",[_playerID,_opcomSide]] call MAINCLASS}
                || {(missionNamespace getVariable ["ALiVE_c2istar_commanderControls", "ADMIN"]) == "OPS"
                    && {[_logic,"cmdMayDirect",[_playerID,_opcomSide]] call MAINCLASS}}};

    };

    case "intelMayStance": {

        // may this player change a commander's stance from the tablet even without intelMayControl: the C2ISTAR
        // menu's own rule, Player OPCOM Stance Control on and a C2ISTAR access item or ALiVE tablet carried. [player]

        _args params ["_player"];
        _result = (missionNamespace getVariable ["ALIVE_OPCOM_StanceControlEnabled", false])
            && {!isNil QMOD(MIL_C2ISTAR)}
            && {[
                [MOD(MIL_C2ISTAR),"c2_item"] call ALIVE_fnc_C2ISTAR,
                [MOD(MIL_C2ISTAR),"c2_item_custom"] call ALIVE_fnc_C2ISTAR,
                ["ALIVE_Tablet"],
                _player
            ] call ALIVE_fnc_playerHasAccessItems}
            && {[MOD(MIL_C2ISTAR), _player] call ALIVE_fnc_playerHasAccessRole};

    };

    case "intelWhyReadOnly": {

        // why intelMayControl said no, for the tablet's note: "PICTURE" (Commander's Picture isn't Read and orders),
        // "OPS" (the Ops limit doesn't cover this commander) or "CONTROLS" (Commander Controls is Admins only).
        // [uid, commander]

        _args params ["_playerID","_opcom"];
        _result = switch (true) do {
            case ((missionNamespace getVariable ["ALiVE_c2istar_commanderPicture", "READ"]) != "ORDERS"): { "PICTURE" };
            case (!([_logic,"opsCallerAuthorizedForOpcom",[_playerID,_opcom,"opsLimit"]] call MAINCLASS)): { "OPS" };
            // someone else holds the Commander seat, or nobody does and the seat lets nobody else give orders
            case (!([_logic,"cmdMayDirect",[_playerID,[_opcom,"side",""] call ALiVE_fnc_hashGet]] call MAINCLASS)): { "SEAT" };
            default { "CONTROLS" };
        };

    };

    case "intelSettings": {

        // the commander's settings for the tablet: each of the caller's own side's commanders under the Ops limit.
        // Reply: [uid, stance changes allowed, [[commander ID, faction, stance, paused, holding until Go, changing stance,
        // finds out first, Intel Wait minutes, sure enough percent, may change, seconds to next wave, may change stance,
        // why read-only ("" when it may change)], ...]]

        if (_args isEqualType []) then {

            _args params [["_playerID","",[""]]];
            private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
            if (isNull _player) exitWith {};
            private _out = [];
            if ((missionNamespace getVariable ["ALiVE_c2istar_commanderPicture", "READ"]) != "OFF" && {!isNil "OPCOM_instances"}) then {
                private _side = [_logic,"opsPlayerSideText",_player] call MAINCLASS;
                // the C2ISTAR menu's stance rule, and the Commander seat's
                private _mayStance = [_logic,"intelMayStance",[_player]] call MAINCLASS
                    && {[_logic,"cmdMayDirect",[_playerID,_side]] call MAINCLASS};
                {
                    private _opcom = _x;
                    if (([_opcom,"side",""] call ALiVE_fnc_hashGet) == _side
                        && {[_logic,"opsCallerAuthorizedForOpcom",[_playerID,_opcom,"opsLimit"]] call MAINCLASS}) then {
                        private _may = [_logic,"intelMayControl",[_player,_playerID,_opcom]] call MAINCLASS;
                        _out pushBack [
                            [_opcom,"opcomID",""] call ALiVE_fnc_hashGet,
                            ([_opcom,"factions",[]] call ALiVE_fnc_hashGet) param [0, ""],
                            [_opcom,"controltype",""] call ALiVE_fnc_hashGet,
                            [_opcom,"pause",false] call ALiVE_fnc_hashGet,
                            [_opcom,"startPaused",false] call ALiVE_fnc_hashGet,
                            [_opcom,"stanceChangeInProgress",false] call ALiVE_fnc_hashGet,
                            [_opcom,"intelCycle",false] call ALiVE_fnc_hashGet,
                            round (([_opcom,"intelTimeout",1200] call ALiVE_fnc_hashGet) / 60),
                            round (([_opcom,"intelConfidence",0.5] call ALiVE_fnc_hashGet) * 100),
                            _may,
                            // Assault: seconds to its next wave, -1 with no target yet
                            [-1, round ((((([_opcom,"module",objNull] call ALiVE_fnc_hashGet) getVariable ["ALiVE_Assault_nextWaveAt", -1]) - time)) max 0)]
                                select (([_opcom,"controltype",""] call ALiVE_fnc_hashGet) == "assault"
                                    && {((([_opcom,"module",objNull] call ALiVE_fnc_hashGet) getVariable ["ALiVE_Assault_targetID", ""]) != "")}),
                            _may || {_mayStance},
                            ["", [_logic,"intelWhyReadOnly",[_playerID,_opcom]] call MAINCLASS] select !_may,
                            [_opcom,"startAborted",false] call ALiVE_fnc_hashGet
                        ];
                    };
                } forEach OPCOM_instances;
            };
            ["INTEL_SETTINGS", [_playerID, missionNamespace getVariable ["ALIVE_OPCOM_StanceControlEnabled", false], _out]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player];

        };

    };

    case "intelControl": {

        // a change from the tablet's commander settings: [uid, commander ID, "PAUSE"|"STANCE"|"WAIT"|"SURE"|"WAVE", value].
        // The commander must be on the caller's own side and the caller allowed to change it (intelMayControl);
        // one change every 2 seconds per player. Changes last until the mission is loaded from a save

        if (_args isEqualType []) then {

            _args params [["_playerID","",[""]],["_id","",[""]],["_kind","",[""]],["_value",0,[0,true,""]]];
            private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
            if (isNull _player) exitWith {};
            private _reply = { ["INTEL_ORDER_ACK", [_playerID, _this]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player] };
            if (isNil "OPCOM_instances") exitWith {};

            private _side = [_logic,"opsPlayerSideText",_player] call MAINCLASS;
            private _i = OPCOM_instances findIf { ([_x,"opcomID",""] call ALiVE_fnc_hashGet) == _id && {([_x,"side",""] call ALiVE_fnc_hashGet) == _side} };
            if (_i < 0) exitWith { "That commander isn't on your side." call _reply };
            private _opcom = OPCOM_instances select _i;
            // a stance change also goes through on the C2ISTAR menu's own rule (intelMayStance)
            if (!([_logic,"intelMayControl",[_player,_playerID,_opcom]] call MAINCLASS)
                && {!(_kind == "STANCE" && {[_logic,"intelMayStance",[_player]] call MAINCLASS} && {[_logic,"cmdMayDirect",[_playerID,_side]] call MAINCLASS})}) exitWith {
                (switch ([_logic,"intelWhyReadOnly",[_playerID,_opcom]] call MAINCLASS) do {
                    case "PICTURE": { "Commander's Picture on the C2ISTAR module is Read only, so the tablet can't change the commander." };
                    case "OPS": { "The Ops limit on the C2ISTAR module doesn't let you change this commander." };
                    case "SEAT": { [_logic,"cmdWhyNot",[_playerID,_side]] call MAINCLASS };
                    default { "Only admins can change the commander from the tablet (Commander Controls on the C2ISTAR module)." };
                }) call _reply;
            };
            if (isNil "ALiVE_c2istar_controlTimes") then { ALiVE_c2istar_controlTimes = createHashMap };
            if (time < (ALiVE_c2istar_controlTimes getOrDefault [_playerID, -10]) + 2) exitWith {};
            ALiVE_c2istar_controlTimes set [_playerID, time];
            if ([_opcom,"startAborted",false] call ALiVE_fnc_hashGet) exitWith {
                "This commander never started, so it takes no orders. The server's RPT says why." call _reply;
            };
            if ([_opcom,"stanceChangeInProgress",false] call ALiVE_fnc_hashGet) exitWith {
                "The commander is changing stance. Try again in a minute." call _reply;
            };

            switch (_kind) do {
                case "PAUSE": {
                    if !(_value isEqualType true) exitWith {};
                    if ([_opcom,"startPaused",false] call ALiVE_fnc_hashGet) exitWith { "This commander is holding until Go." call _reply };
                    if (([_opcom,"pause",false] call ALiVE_fnc_hashGet) isEqualTo _value) exitWith {};
                    // the pause waits for the commander to finish starting, so it runs scheduled
                    [_opcom, _value] spawn { params ["_o","_v"]; [_o,"pause",_v] call ALiVE_fnc_OPCOM };
                    ["SCOM commander settings: %1 %2 commander %3", name _player, ["resumed", "paused"] select _value, _id] call ALiVE_fnc_dump;
                    (["Commander resumed.", "Commander paused. Groups already moving carry on."] select _value) call _reply;
                };
                case "STANCE": {
                    if !(missionNamespace getVariable ["ALIVE_OPCOM_StanceControlEnabled", false]) exitWith { "The mission maker hasn't allowed stance changes." call _reply };
                    if (!(_value isEqualType "") || {!(_value in ["invasion","occupation","asymmetric","dugin","assault","frontline"])}) exitWith {};
                    if (([_opcom,"controltype",""] call ALiVE_fnc_hashGet) == _value) exitWith {};
                    if !([_opcom,"startupComplete",false] call ALiVE_fnc_hashGet) exitWith { "The commander is still starting. Try again shortly." call _reply };
                    // the same latch the C2ISTAR menu's stance change uses
                    [_opcom,"stanceChangeInProgress",true] call ALiVE_fnc_hashSet;
                    [_opcom, _value] spawn {
                        params ["_o","_v"];
                        private _ALiVE_stanceCaller = true;
                        [_o,"changeControlType",[_v]] call ALiVE_fnc_OPCOM;
                        [_o,"stanceChangeInProgress",false] call ALiVE_fnc_hashSet;
                    };
                    ["SCOM commander settings: %1 set commander %2 to %3", name _player, _id, _value] call ALiVE_fnc_dump;
                    "Changing stance. It takes about a minute." call _reply;
                };
                case "WAIT": {
                    if !(_value isEqualType 0) exitWith {};
                    private _min = (round (([_opcom,"intelTimeout",1200] call ALiVE_fnc_hashGet) / 60) + _value) max 1 min 120;
                    [_opcom,"intelTimeout",_min * 60] call ALiVE_fnc_hashSet;
                    (format ["Intel Wait is now %1 min.", _min]) call _reply;
                };
                case "SURE": {
                    if !(_value isEqualType 0) exitWith {};
                    private _pct = (round (([_opcom,"intelConfidence",0.5] call ALiVE_fnc_hashGet) * 100) + _value) max 10 min 100;
                    [_opcom,"intelConfidence",_pct / 100] call ALiVE_fnc_hashSet;
                    (format ["The commander now attacks when %1%2 sure.", _pct, "%"]) call _reply;
                };
                // Assault: the next wave goes now
                case "WAVE": {
                    if ([_opcom,"assaultWaveNow"] call ALiVE_fnc_OPCOM) then {
                        ["SCOM commander settings: %1 sent commander %2's next Assault wave now", name _player, _id] call ALiVE_fnc_dump;
                        "The next wave goes as soon as there are groups free to send." call _reply;
                    } else {
                        "The commander has no Assault target to send a wave at." call _reply;
                    };
                };
            };

        };

    };

    case "intelAirMine": {

        // the caller's own air requests for the tablet's Air tab: [uid]. Reply: [uid, [[request ID, type, state, grid, asked at], ...]]

        if (_args isEqualType []) then {
            _args params [["_playerID","",[""]]];
            private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
            if (isNull _player) exitWith {};
            private _rows = [];
            if (!isNil "ALIVE_fnc_ATOKernel" && {(missionNamespace getVariable ["ALiVE_c2istar_commanderPicture", "READ"]) != "OFF"}) then {
                _rows = [objNull, "playerRequests", _playerID] call ALIVE_fnc_ATOKernel;
                if (isNil "_rows" || {!(_rows isEqualType [])}) then { _rows = [] };
            };
            ["INTEL_AIR_MINE", [_playerID, _rows]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player];
        };

    };

    case "intelAirCancel": {

        // the caller cancels one of their own air requests: [uid, request ID]. One every 2 seconds per player

        if (_args isEqualType []) then {
            _args params [["_playerID","",[""]],["_reqId","",[""]]];
            private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
            if (isNull _player || {isNil "ALIVE_fnc_ATOKernel"}) exitWith {};
            private _reply = { ["INTEL_ORDER_ACK", [_playerID, _this]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player] };
            if (isNil "ALiVE_c2istar_controlTimes") then { ALiVE_c2istar_controlTimes = createHashMap };
            if (time < (ALiVE_c2istar_controlTimes getOrDefault [_playerID, -10]) + 2) exitWith {};
            ALiVE_c2istar_controlTimes set [_playerID, time];
            private _r = [objNull, "playerCancel", [_playerID, _reqId]] call ALIVE_fnc_ATOKernel;
            if (isNil "_r") then { _r = "none" };
            ["SCOM air requests: %1 cancel %2: %3", name _player, _reqId, _r] call ALiVE_fnc_dump;
            (switch (_r) do {
                case "cancelled": { "Air request cancelled." };
                case "not yours": { "That request isn't yours." };
                case "over": { "That request is already over." };
                default { "The air commander has no such request." };
            }) call _reply;
        };

    };

    case "intelWarGo": {

        // Start the war (Hold Until Go): [uid]. An admin, the host, or the player in singleplayer, with the
        // Commander's Picture page on, while a commander is holding

        if (_args isEqualType []) then {

            _args params [["_playerID","",[""]]];

            private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
            if (isNull _player) exitWith {};
            private _reply = { ["INTEL_ORDER_ACK", [_playerID, _this]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player] };

            if ((missionNamespace getVariable ["ALiVE_c2istar_commanderPicture", "READ"]) == "OFF") exitWith {};
            if !(missionNamespace getVariable ["ALiVE_OPCOM_held", false]) exitWith {
                "The war has already started." call _reply;
            };
            if !(!isMultiplayer || {owner _player == 2} || {(admin owner _player) > 0}) exitWith {
                "Only an admin can start the war." call _reply;
            };
            private _n = [nil, "go", name _player] call ALiVE_fnc_OPCOM;
            ["SCOM Commander's Picture: %1 gave Go, %2 commanders start", name _player, _n] call ALiVE_fnc_dump;
            "Go given. The AI Commanders are starting." call _reply;

        };

    };

    case "intelOrder": {

        // Commander's Picture orders: [uid, "GO"|"LOOK"|"STRIKE", objective ID]. Only with C2ISTAR's setting at Read and
        // orders, only for an objective one of the caller's own side's commanders is still finding out about, under the
        // Ops limit, and not more than once a minute per objective or once every two minutes per player

        if (_args isEqualType []) then {

            _args params [["_playerID","",[""]],["_kind","",[""]],["_oid","",[""]]];

            private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
            if (isNull _player) exitWith {};
            private _reply = { ["INTEL_ORDER_ACK", [_playerID, _this]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player] };

            if ((missionNamespace getVariable ["ALiVE_c2istar_commanderPicture", "READ"]) != "ORDERS") exitWith {
                "The mission maker hasn't allowed orders from the tablet." call _reply;
            };
            if !(_kind in ["GO","LOOK","STRIKE"]) exitWith {};

            private _side = [_logic,"opsPlayerSideText",_player] call MAINCLASS;
            // the Commander seat: while someone holds command, only they (and admins) give picture orders
            if !([_logic,"cmdMayDirect",[_playerID,_side]] call MAINCLASS) exitWith {
                ([_logic,"cmdWhyNot",[_playerID,_side]] call MAINCLASS) call _reply;
            };
            private _opcoms = (missionNamespace getVariable ["OPCOM_instances", []]) select {
                ([_x,"side",""] call ALiVE_fnc_hashGet) == _side
                && {[_logic,"opsCallerAuthorizedForOpcom",[_playerID,_x,"opsLimit"]] call MAINCLASS}
            };
            // the order itself is shared with the War Room's entry (ALiVE_fnc_SCOMCmdrPictureOrder)
            (([_logic,"intelOrderFor",[_opcoms,_kind,_oid,name _player,"u" + _playerID,_player,_side]] call MAINCLASS) select 2) call _reply;

        };

    };

    case "intelOrderFor": {

        // One Commander's Picture order for commanders the caller has already chosen and authorised:
        // [commanders, "GO"|"LOOK"|"STRIKE", objective ID, who for the radio, caller's cooldown key, player or objNull,
        // side text]. The objective must be one of theirs still being found out about (Strike: until it is taken); one
        // order a minute per objective, one every two minutes per caller. Returns [ok, code, text]; the code is "" on
        // success, else gone / attackin / notattacking / novehicles / noair / objwait / callerwait / looked. With no
        // player, Strike asks the air commander in the side's name.

        _args params ["_opcoms","_kind","_oid","_name","_userKey",["_player",objNull],["_side",""]];

        private _opcom = nil;
        private _obj = nil;
        {
            if ([_x,"intelCycle",false] call ALiVE_fnc_hashGet) then {
                private _byID = [_x,"objectivesByID"] call ALiVE_fnc_hashGet;
                if (!isNil "_byID") then {
                    private _o = _byID get _oid;
                    if (!isNil "_o") exitWith { _opcom = _x; _obj = _o };
                };
            };
            if (!isNil "_obj") exitWith {};
        } forEach _opcoms;
        _result = [false,"gone","That objective isn't one your commander is working on."];
        if (isNil "_obj") exitWith {};

        private _place = [[_obj,"center",[0,0,0]] call ALiVE_fnc_hashGet] call ALIVE_fnc_taskGetNearestLocationName;
        private _intel = [_obj,"intel"] call ALiVE_fnc_hashGet;
        if (isNil "_intel") exitWith {};
        // Go now and Look again only while it is still finding out; Strike until the objective is taken
        if (_kind != "STRIKE" && {(_intel select 6) >= 0}) exitWith { _result = [false,"attackin",format ["The attack on %1 has already gone in.", _place]] };
        private _known = [[], []];
        private _macc = objNull;
        if (_kind == "STRIKE") then {
            _known = [_opcom,"intelKnownVehicles",[_obj,1]] call ALiVE_fnc_OPCOM;
            _macc = ((entities "Module_F") select { (typeOf _x) isEqualTo "ALiVE_mil_ato" }) param [0, objNull];
        };
        // as the picture has it: still finding out, or going in and not yet taken
        if (_kind == "STRIKE" && {(_intel select 6) >= 0} && {(_intel param [13, false]) || {!(([_obj,"opcom_state",""] call ALiVE_fnc_hashGet) in ["attack","attacking"])}}) exitWith {
            _result = [false,"notattacking",format ["The commander isn't attacking %1 any more.", _place]];
        };
        if (_kind == "STRIKE" && {(_known select 0) isEqualTo []}) exitWith { _result = [false,"novehicles",format ["No enemy vehicles are known at %1.", _place]] };
        if (_kind == "STRIKE" && {isNull _macc}) exitWith { _result = [false,"noair","There's no air commander in this mission to ask."] };

        if (isNil "ALiVE_c2istar_orderTimes") then { ALiVE_c2istar_orderTimes = createHashMap };
        if (time - (ALiVE_c2istar_orderTimes getOrDefault ["o" + _oid, -1e9]) < 60) exitWith {
            _result = [false,"objwait",format ["Give the commander a minute before the next order on %1.", _place],
                ceil (60 - (time - (ALiVE_c2istar_orderTimes get ("o" + _oid))))];
        };
        if (time - (ALiVE_c2istar_orderTimes getOrDefault [_userKey, -1e9]) < 120) exitWith {
            _result = [false,"callerwait","Give the commander two minutes between your orders.",
                ceil (120 - (time - (ALiVE_c2istar_orderTimes get _userKey)))];
        };

        private _text = "";
        private _code = "";
        if (_kind == "STRIKE") then {
            private _at = (_known select 1) select 0;
            private _asked = if (isNull _player) then {
                [_macc,"playerRequest",[objNull,"CAS",_at,[_side] call ALiVE_fnc_sideTextToObject,_name]] call ALIVE_fnc_ATOKernel
            } else {
                [_macc,"playerRequest",[_player,"CAS",_at]] call ALIVE_fnc_ATOKernel
            };
            if (_asked) then {
                _text = format ["Air support asked for on the latest vehicle seen at %1, grid %2. Asked by %3.", _place, mapGridPosition _at, _name];
            } else {
                _text = "No air commander flies close air support for your side.";
                _code = "noair";
            };
        };
        if (_kind == "GO") then {
            if ([_opcom,"intelRelease",[_obj,_name]] call ALiVE_fnc_OPCOM) then {
                _text = format ["The attack on %1 goes ahead now. Ordered by %2.", _place, _name];
            };
        };
        if (_kind == "LOOK") then {
            ([_opcom,"intelLook",_obj] call ALiVE_fnc_OPCOM) params ["_done","_air"];
            if (_done) then {
                _text = format ["The commander looks again at %1 for up to 10 minutes, unless it becomes sure first%2. Asked by %3.", _place,
                    ["", ", and asks for another air recce"] select _air, _name];
            } else {
                _text = format ["The commander has already looked again twice at %1.", _place];
                _code = "looked";
            };
        };
        if (_text == "") exitWith { _result = [false,"attackin",format ["The attack on %1 has already gone in.", _place]] };
        if (_code == "") then {
            ALiVE_c2istar_orderTimes set ["o" + _oid, time];
            ALiVE_c2istar_orderTimes set [_userKey, time];
            [_opcom,"opRadio",_text] call ALiVE_fnc_OPCOM;
            ["[OPCOM INTEL] %1 %2: tablet order %3 by %4", [_opcom,"side",""] call ALiVE_fnc_hashGet, _oid, _kind, _name] call ALiVE_fnc_dump;
        };
        _result = [_code == "",_code,_text];

    };

    case "opsGetObjectives": {

        if (_args isEqualType []) then {

            _args params [["_playerID","",[""]],["_selOpcom",[],[[]]]];

            if (count _selOpcom < 3) exitwith {};

            private _opcom = [_logic,"opsFindOPCOM", _selOpcom select 0] call MAINCLASS;

            if !([_logic,"opsCallerAuthorizedForOpcom",[_playerID,_opcom,"opsLimit"]] call MAINCLASS) exitwith {
                [_logic,"opsSendObjectivesDenied",[_playerID,_selOpcom]] call MAINCLASS;
            };

            [_logic,"opsSendObjectives",[_playerID,_selOpcom,""]] call MAINCLASS;

        };

    };

    case "opsAddObjective": {

        if (_args isEqualType []) then {

            // intent: "take" or "hold"; "recon" from a map marker sends a group to look (the tablet's two buttons, or a map marker's text); "" leaves the
            // commander to judge from who's there, as before. A marker's request also gets its answer in chat.
            _args params [["_playerID","",[""]],["_selOpcom",[],[[]]],["_pos",[],[[]]],["_intent","",[""]],["_marker","",[""]]];

            if (count _selOpcom < 3 || {count _pos < 2}) exitwith {};
            if !(_intent in ["", "take", "hold", "recon", "sad", "ambush"]) then { _intent = "" };

            private _fnc_reply = {
                params ["_text"];
                [_logic,"opsSendObjectives",[_playerID,_selOpcom,_text]] call MAINCLASS;
                if (_marker != "" && {_text != ""}) then {
                    private _who = [_playerID] call ALiVE_fnc_getPlayerByUID;
                    if (!isNull _who) then { [format ["ALiVE: %1", _text]] remoteExecCall ["systemChat", _who] };
                };
            };

            // server-side enforcement - the client greying is cosmetic only

            private _enabled = [_logic,"playerObjectivesEnabled",false] call ALiVE_fnc_hashGet;
            if !(_enabled) exitwith {
                ["Player objectives are disabled"] call _fnc_reply;
            };

            // resolve + authorize the commander first, so the quota and side used
            // below come from the real commander, not the client-supplied triple

            private _opcom = [_logic,"opsFindOPCOM", _selOpcom select 0] call MAINCLASS;

            if !([_logic,"opsCallerAuthorizedForOpcom",[_playerID,_opcom,"opsLimit"]] call MAINCLASS) exitwith {
                [_logic,"opsSendObjectivesDenied",[_playerID,_selOpcom]] call MAINCLASS;
                if (_marker != "") then { ["You can't direct that commander"] call _fnc_reply };
            };

            // the Commander seat: while someone holds command, only they (and admins) give the commander objectives
            private _opcomSide = if (isnil "_opcom") then {""} else {[_opcom,"side",""] call ALiVE_fnc_hashGet};
            if (_opcomSide != "" && {!([_logic,"cmdMayDirect",[_playerID,_opcomSide]] call MAINCLASS)}) exitwith {
                [[_logic,"cmdWhyNot",[_playerID,_opcomSide]] call MAINCLASS] call _fnc_reply;
            };

            // the checks and the order itself are shared with the War Room's entry (ALiVE_fnc_SCOMCmdrObjectiveOrder)
            private _r = [_logic,"opsAddObjectiveFor",[_opcom,_pos,_intent,_playerID]] call MAINCLASS;
            _r params ["_ok","_code","_text",["_objectiveID",""]];

            if (_ok) then {
                private _who = [_playerID] call ALiVE_fnc_getPlayerByUID;
                [_logic,"cmdSideNotify",[_opcomSide, format ["Commander (%1): %2 at grid %3.", if (isNull _who) then {"?"} else {name _who},
                    switch (_intent) do { case "take": {"take"}; case "hold": {"hold"}; case "recon": {"recon"}; case "sad": {"search and destroy"}; case "ambush": {"ambush"}; default {"objective"} },
                    mapGridPosition _pos], _pos]] call MAINCLASS;
            };

            // a marker that made it: deleting the marker takes the objective away again
            if (_ok && {_marker != ""} && {_objectiveID isEqualType ""} && {_objectiveID != ""}) then {
                private _byMarker = [_logic,"playerObjectiveMarkers",[] call ALiVE_fnc_hashCreate] call ALiVE_fnc_hashGet;
                [_byMarker,_marker,[_objectiveID,_playerID,+_selOpcom]] call ALiVE_fnc_hashSet;
                [_logic,"playerObjectiveMarkers",_byMarker] call ALiVE_fnc_hashSet;
            };

            [_text] call _fnc_reply;

        };

    };

    case "opsAddObjectiveFor": {

        // One objective or order for a commander that the caller has already resolved and authorised, with every
        // check the tablet makes. _cooldownKey is whose cooldown it counts against: a player's UID, or the War Room's
        // key for a side. Returns [ok, code, text, objective id or seconds left]; the code is "" on success, else
        // nocommander / cooldown / asym / dugin / busy / nogroup / notready / quota. Unscheduled callers only: the
        // cooldown and the cap are read and written in one go. _source is who set it ("player", "warroom" or "zeus"),
        // kept on the objective as issuedBy: a Zeus objective is outside the players' cap, and only its source cancels it.

        _args params ["_opcom",["_pos",[],[[]]],["_intent","",[""]],["_cooldownKey","",[""]],["_source","player",[""]]];
        if !(_source in ["player","warroom","zeus"]) then { _source = "player" };

        _result = [false,"nocommander","No commander to take it"];

        if (isnil "_opcom") exitwith {};

        private _opcomSide = [_opcom,"side",""] call ALiVE_fnc_hashGet;
        private _controlType = [_opcom,"controltype",""] call ALiVE_fnc_hashGet;

        private _cooldown = [_logic,"playerObjectiveCooldown",300] call ALiVE_fnc_hashGet;
        private _cooldowns = [_logic,"playerObjectiveCooldowns"] call ALiVE_fnc_hashGet;
        private _lastDesignation = [_cooldowns,_cooldownKey,-999999] call ALiVE_fnc_hashGet;

        if (time - _lastDesignation < _cooldown) exitwith {
            private _remaining = ceil (_cooldown - (time - _lastDesignation));
            _result = [false,"cooldown",format ["Objective cooldown: %1s remaining", _remaining],_remaining];
        };

        // Recon (NeisAEL on Discord, 17 Oct): the commander sends its nearest free foot group to look at the place
        // and report, as its own recon orders do. It isn't an objective the commander keeps, so the cap doesn't
        // count it and deleting the marker doesn't call the group back.
        // obj sad and obj ambush go the same way, given their orders by the commander's addTimedTask
        if (_intent in ["recon", "sad", "ambush"]) exitwith {
            // an insurgency commander has no TACOM to send scouts with; two at a time per commander at most
            if (_controlType == "asymmetric") exitwith { _result = [false,"asym","This commander doesn't take orders like that"] };
            // a Dug In commander keeps everyone where they are
            if (_controlType == "dugin") exitwith { _result = [false,"dugin","This commander holds its ground and won't send anyone out"] };
            if ({ [_x,"manualTask",false] call ALiVE_fnc_hashGet && {!([_x,"deleted",false] call ALiVE_fnc_hashGet)} } count ([_opcom,"objectives",[]] call ALiVE_fnc_hashGet) >= 2) exitwith {
                _result = [false,"busy","Two of your orders are already out: wait for one to finish"];
            };
            // the group the commander itself would pick: nearest, not on another objective, not ordered, not in
            // reserve, not fixed in place, not across water; never a player's, nor one already queued for an order
            private _TACOM = [_opcom,"TACOM_FSM",-1] call ALiVE_fnc_hashGet;
            private _queued = [];
            if (_TACOM isEqualType 0 && {_TACOM > 0}) then {
                // only an order waiting for TACOM names its groups (["manual_order", [order, objective, groups]]); the
                // queue's other entries carry an objective id or orders in that place
                {
                    if ((_x param [0, ""]) isEqualTo "manual_order") then {
                        private _groups = (_x param [1, []]) param [2, []];
                        if (_groups isEqualType []) then { _queued append _groups };
                    };
                } forEach (_TACOM getFSMVariable ["_TACOM_QUEUE",[]]);
            };
            private _profilesById = [ALiVE_profileHandler,"profilesById"] call ALiVE_fnc_hashGet;
            private _free = ([_opcom,"NearestAvailableSection",[_pos,4,["infantry"]]] call ALiVE_fnc_OPCOM) select {
                private _p = _profilesById get _x;
                !isNil "_p" && {!((_p select 2) param [30, false])} && {!(_x in _queued)}
            };
            // none free: one from a quiet objective (in reserve or idle) that keeps at least one other group,
            // so no garrison is left empty
            if (_free isEqualTo []) then {
                private _infantry = [_opcom,"infantry",[]] call ALiVE_fnc_hashGet;
                {
                    if (([_x,"opcom_state",""] call ALiVE_fnc_hashGet) in ["reserve","reserving","idle"]) then {
                        private _section = ([_x,"section",[]] call ALiVE_fnc_hashGet) select { _x in _infantry };
                        if (count ([_x,"section",[]] call ALiVE_fnc_hashGet) >= 2) then {
                            _free append (_section select {
                                private _p = _profilesById get _x;
                                !isNil "_p" && {!((_p select 2) param [30, false])} && {!(_x in _queued)}
                                && {!([_p,"busy",false] call ALiVE_fnc_hashGet)}
                                && {isNil "ALIVE_profileStationary" || {!([ALIVE_profileStationary, _x, false] call ALiVE_fnc_hashGet)}}
                                && {!([(_p select 2 select 2), _pos] call ALiVE_fnc_crossesSea)}
                            });
                        };
                    };
                } forEach ([_opcom,"objectives",[]] call ALiVE_fnc_hashGet);
                _free = [_free, [], { ((_profilesById get _x) select 2 select 2) distance2D _pos }, "ASCEND"] call BIS_fnc_sortBy;
            };
            if (_free isEqualTo []) exitwith { _result = [false,"nogroup","No group is free to send"] };
            private _scout = _free select 0;
            private _from = round (((_profilesById get _scout) select 2 select 2) distance2D _pos);
            private _task = if (_intent == "recon") then {
                [_opcom,"addTask",["recon",_pos,[_scout]]] call ALiVE_fnc_OPCOM
            } else {
                [_opcom,"addTimedTask",[_intent,_pos,[_scout],600]] call ALiVE_fnc_OPCOM
            };
            if (isNil "_task") exitwith { _result = [false,"notready","The commander can't take orders just now"] };
            [_cooldowns,_cooldownKey,time] call ALiVE_fnc_hashSet;
            _result = [true,"",format [switch (_intent) do {
                case "sad": {"Search and destroy ordered: a group %1 m away is on its way, for ten minutes"};
                case "ambush": {"Ambush ordered: a group %1 m away will lie in wait there for ten minutes"};
                default {"Recon ordered: a group %1 m away is going to look at it from a distance"};
            }, _from],""];
        };

        private _maxObjectives = [_logic,"maxPlayerObjectives",3] call ALiVE_fnc_hashGet;
        private _playerObjectiveCount = [_logic,"opsCountPlayerObjectives", _opcomSide] call MAINCLASS;

        if (_playerObjectiveCount >= _maxObjectives) exitwith {
            _result = [false,"quota","Maximum player objectives reached"];
        };

        // a Dug In commander holds what it has and takes on nothing new: its order table only answers the
        // objectives it already holds, so a new one would be accepted and then never acted on
        if (_controlType == "dugin") exitwith { _result = [false,"dugin","This commander holds its ground and won't take on new objectives"] };

        // front-insert as unassigned - OPCOM classifies it on the next
        // analysis cycle, and front array position makes it the first
        // pick within its state bucket

        // monotonic counter keeps IDs unique even when two designations
        // drain from the remoteExec queue in the same server frame

        private _counter = ([_logic,"playerObjectiveCounter",0] call ALiVE_fnc_hashGet) + 1;

        private _opcomID = [_opcom,"opcomID",""] call ALiVE_fnc_hashGet;
        private _objectiveID = format ["%1_player_obj_%2", _opcomID, _counter];
        // the counter starts again each session, while objectives kept across a save keep their ids
        private _byID = [_opcom,"objectivesByID",createHashMap] call ALiVE_fnc_hashGet;
        while {_objectiveID in _byID} do {
            _counter = _counter + 1;
            _objectiveID = format ["%1_player_obj_%2", _opcomID, _counter];
        };
        [_logic,"playerObjectiveCounter",_counter] call ALiVE_fnc_hashSet;

        // taken or held as the player asked, or judged by the commander when he didn't say
        private _state = ["unassigned", "attack"] select (_intent == "take");
        private _objective = [_opcom,"addObjective",[_objectiveID,_pos,100,"custom",100,_state,"none",_opcomID,true,true]] call ALiVE_fnc_OPCOM;
        if (isNil "_objective") exitwith { _result = [false,"notready","The commander can't take orders just now"] };
        if (_intent != "") then { [_objective,"playerIntent",_intent] call ALiVE_fnc_hashSet };
        [_objective,"issuedBy",_source] call ALiVE_fnc_hashSet;
        [_cooldowns,_cooldownKey,time] call ALiVE_fnc_hashSet;

        _result = [true,"",switch (_intent) do { case "take": {"Objective designated: take it"}; case "hold": {"Objective designated: hold it"}; default {"Objective designated"} },_objectiveID];

    };

    case "opsWatchMarkers": {

        // A player can also set an objective from the map: a marker whose text starts "obj take" or "obj hold" is
        // sent through opsAddObjective for his side's commander, with every check the tablet's request gets.
        // Deleting that marker cancels the objective. "obj recon" sends a group to look instead,
        // and deleting that marker does nothing. Server only, installed once. Note: like everything a
        // client's own scripts can do, a marker can be made in another player's name by a client running script.

        if (!isServer || {!isNil "ALiVE_SCOM_markerWatch"}) exitWith {};
        ALiVE_SCOM_markerWatch = true;

        // the player who placed a marker: the engine names him, or a player-made marker's name carries his
        // owner id ("_USER_DEFINED #<id>/...")
        ALiVE_fnc_SCOMMarkerOwner = {
            params ["_marker", ["_owner", objNull]];
            private _m = _marker splitString "#/";
            if (count _m < 2 || {(_m select 0) != "_USER_DEFINED "}) exitWith { objNull };
            private _id = _m select 1;
            private _i = allPlayers findIf { getPlayerID _x == _id };
            private _named = if (_i < 0) then { objNull } else { allPlayers select _i };
            // the engine's word and the name's must agree when the engine gives one
            if (!isNull _owner && {_owner != _named}) exitWith { objNull };
            _named
        };

        addMissionEventHandler ["MarkerCreated", {
            params ["_marker", "_channel", ["_owner", objNull]];
            if ((_marker find "_USER_DEFINED") != 0) exitWith {};
            [_marker, _owner] spawn {
                params ["_marker", "_owner"];
                // the text can arrive just after the marker
                sleep 0.5;
                private _words = (toLower (markerText _marker)) splitString " ";
                if (count _words < 2 || {(_words select 0) != "obj"} || {!((_words select 1) in ["take", "hold", "recon", "sad", "ambush"])}) exitWith {};
                private _player = [_marker, _owner] call ALiVE_fnc_SCOMMarkerOwner;
                if (isNull _player || {isNil "ALIVE_commandHandler"}) exitWith {};
                private _h = ALIVE_commandHandler;
                private _sideText = [_h,"opsPlayerSideText",_player] call ALiVE_fnc_commandHandler;
                private _uid = getPlayerUID _player;
                // the first commander of his side that he's allowed to direct
                private _mine = (missionNamespace getVariable ["OPCOM_instances", []]) select {
                    ([_x,"side",""] call ALiVE_fnc_hashGet) == _sideText
                    && {[_h,"opsCallerAuthorizedForOpcom",[_uid,_x,"opsLimit"]] call ALiVE_fnc_commandHandler}
                };
                if (_mine isEqualTo []) exitWith {
                    ["ALiVE: no commander of your side takes objectives from you"] remoteExecCall ["systemChat", _player];
                };
                private _opcom = _mine select 0;
                private _intent = _words select 1;
                private _sel = [[_opcom,"opcomID",""] call ALiVE_fnc_hashGet, [_opcom,"name",""] call ALiVE_fnc_hashGet, _sideText];
                // in one go, so two markers at once can't both pass the cooldown and the cap
                isNil { [_h,"opsAddObjective",[_uid,_sel,getMarkerPos _marker,_intent,_marker]] call ALiVE_fnc_commandHandler };
            };
        }];

        addMissionEventHandler ["MarkerDeleted", {
            params ["_marker"];
            if (isNil "ALIVE_commandHandler") exitWith {};
            private _byMarker = [ALIVE_commandHandler,"playerObjectiveMarkers",[] call ALiVE_fnc_hashCreate] call ALiVE_fnc_hashGet;
            private _entry = [_byMarker,_marker] call ALiVE_fnc_hashGet;
            if (isNil "_entry") exitWith {};
            _entry params ["_objectiveID", "_uid", "_sel"];
            [_byMarker,_marker] call ALiVE_fnc_hashRem;
            // taken away here on the server, so it goes even when the player who set it has left
            private _opcom = [ALIVE_commandHandler,"opsFindOPCOM", _sel select 0] call ALiVE_fnc_commandHandler;
            if (isNil "_opcom") exitWith {};
            private _objective = [_opcom,"getObjectiveByID",_objectiveID] call ALiVE_fnc_OPCOM;
            if (isNil "_objective" || {!([_objective,"playerCreated",false] call ALiVE_fnc_hashGet)}) exitWith {};
            // with the Commander seat on, only a player who may still give orders takes it away; anyone else's
            // marker just stops pointing at it
            private _side = [_opcom,"side",""] call ALiVE_fnc_hashGet;
            if !([ALIVE_commandHandler,"cmdMayDirect",[_uid,_side]] call ALiVE_fnc_commandHandler) exitWith {};
            private _center = [_objective,"center",[0,0,0]] call ALiVE_fnc_hashGet;
            [_opcom,"removeObjective",_objectiveID] call ALiVE_fnc_OPCOM;
            [ALIVE_commandHandler,"cmdSideNotify",[_side, format ["Commander: objective at grid %1 cancelled.", mapGridPosition _center], _center]] call ALiVE_fnc_commandHandler;
        }];

    };

    case "opsCancelObjective": {

        if (_args isEqualType []) then {

            _args params [["_playerID","",[""]],["_selOpcom",[],[[]]],["_objectiveID","",[""]]];

            if (count _selOpcom < 3) exitwith {};

            // same server-side gate as opsAddObjective - the tablet UI is not
            // the only way to reach this op

            if !([_logic,"playerObjectivesEnabled",false] call ALiVE_fnc_hashGet) exitwith {
                [_logic,"opsSendObjectives",[_playerID,_selOpcom,"Player objectives are disabled"]] call MAINCLASS;
            };

            private _opcom = [_logic,"opsFindOPCOM", _selOpcom select 0] call MAINCLASS;

            if !([_logic,"opsCallerAuthorizedForOpcom",[_playerID,_opcom,"opsLimit"]] call MAINCLASS) exitwith {
                [_logic,"opsSendObjectivesDenied",[_playerID,_selOpcom]] call MAINCLASS;
            };

            if (isnil "_opcom") exitwith {
                [_logic,"opsSendObjectives",[_playerID,_selOpcom,""]] call MAINCLASS;
            };

            private _opcomSide = [_opcom,"side",""] call ALiVE_fnc_hashGet;
            if !([_logic,"cmdMayDirect",[_playerID,_opcomSide]] call MAINCLASS) exitwith {
                [_logic,"opsSendObjectives",[_playerID,_selOpcom,[_logic,"cmdWhyNot",[_playerID,_opcomSide]] call MAINCLASS]] call MAINCLASS;
            };

            private _objective = [_opcom,"getObjectiveByID",_objectiveID] call ALiVE_fnc_OPCOM;

            if (isnil "_objective") exitwith {
                [_logic,"opsSendObjectives",[_playerID,_selOpcom,"Objective no longer exists"]] call MAINCLASS;
            };

            // only player-designated objectives may be cancelled

            if !([_objective,"playerCreated",false] call ALiVE_fnc_hashGet) exitwith {
                [_logic,"opsSendObjectives",[_playerID,_selOpcom,"Only player-designated objectives can be cancelled"]] call MAINCLASS;
            };

            // one set by Zeus or the War Room is cancelled only there
            private _source = [_objective,"issuedBy","player"] call ALiVE_fnc_hashGet;
            if (_source != "player") exitwith {
                [_logic,"opsSendObjectives",[_playerID,_selOpcom,["The War Room set that objective, so only the War Room can cancel it","Zeus set that objective, so only Zeus can cancel it"] select (_source == "zeus")]] call MAINCLASS;
            };

            [_opcom,"removeObjective",_objectiveID] call ALiVE_fnc_OPCOM;

            private _who = [_playerID] call ALiVE_fnc_getPlayerByUID;
            private _at = [_objective,"center",[0,0,0]] call ALiVE_fnc_hashGet;
            [_logic,"cmdSideNotify",[_opcomSide, format ["Commander (%1): objective at grid %2 cancelled.", if (isNull _who) then {"?"} else {name _who}, mapGridPosition _at], _at]] call MAINCLASS;

            [_logic,"opsSendObjectives",[_playerID,_selOpcom,"Objective cancelled"]] call MAINCLASS;

        };

    };

    case "opsMoveObjective": {

        if (_args isEqualType []) then {

            _args params [["_playerID","",[""]],["_selOpcom",[],[[]]],["_objectiveID","",[""]],["_direction",0,[0]]];

            if (count _selOpcom < 3) exitwith {};

            // same server-side gate as opsAddObjective - reordering the
            // commander's priority queue is exactly what the toggle gates

            if !([_logic,"playerObjectivesEnabled",false] call ALiVE_fnc_hashGet) exitwith {
                [_logic,"opsSendObjectives",[_playerID,_selOpcom,"Player objectives are disabled"]] call MAINCLASS;
            };

            private _opcom = [_logic,"opsFindOPCOM", _selOpcom select 0] call MAINCLASS;

            if !([_logic,"opsCallerAuthorizedForOpcom",[_playerID,_opcom,"opsLimit"]] call MAINCLASS) exitwith {
                [_logic,"opsSendObjectivesDenied",[_playerID,_selOpcom]] call MAINCLASS;
            };

            if (isnil "_opcom") exitwith {
                [_logic,"opsSendObjectives",[_playerID,_selOpcom,""]] call MAINCLASS;
            };

            private _opcomSide = [_opcom,"side",""] call ALiVE_fnc_hashGet;
            if !([_logic,"cmdMayDirect",[_playerID,_opcomSide]] call MAINCLASS) exitwith {
                [_logic,"opsSendObjectives",[_playerID,_selOpcom,[_logic,"cmdWhyNot",[_playerID,_opcomSide]] call MAINCLASS]] call MAINCLASS;
            };

            // recompute the index server-side - the FSM churns the array, a
            // client-held index may be stale by the time the event arrives

            private _objectives = [_opcom,"objectives",[]] call ALiVE_fnc_HashGet;
            private _index = _objectives findIf { ([_x,"objectiveID",""] call ALiVE_fnc_hashGet) == _objectiveID };

            if (_index == -1) exitwith {
                [_logic,"opsSendObjectives",[_playerID,_selOpcom,"Objective no longer exists"]] call MAINCLASS;
            };

            [_opcom,"reorderObjective",[_objectiveID,_index + _direction]] call ALiVE_fnc_OPCOM;

            [_logic,"opsSendObjectives",[_playerID,_selOpcom,""]] call MAINCLASS;

        };

    };

    // ---- The Commander seat (C2ISTAR's Commander Seat setting): one player per side directs its AI Commanders ----
    // Seats live on the server in ALiVE_SCOM_commandSeats: side text -> [uid, name, taken at, gone since (-1 while
    // connected)]. ALiVE_SCOM_seatHolders, [[side text, name], ...], is public so every machine can show who holds them.

    case "cmdSeatOn": {
        _result = (missionNamespace getVariable ["ALiVE_c2istar_commanderSeat", "OFF"]) == "SIDE";
    };

    case "cmdSeatHolder": {

        // the side's seat: [uid, name, taken at, gone since], or [] when nobody holds it. [side text]

        private _seats = missionNamespace getVariable ["ALiVE_SCOM_commandSeats", createHashMap];
        _result = +(_seats getOrDefault [_args, []]);

    };

    case "cmdIsHolder": {

        // does this player hold his side's seat: [uid, side text]

        _args params [["_playerID","",[""]],["_side","",[""]]];
        private _holder = [_logic,"cmdSeatHolder",_side] call MAINCLASS;
        _result = [_logic,"cmdSeatOn"] call MAINCLASS && {_holder isNotEqualTo []} && {(_holder select 0) == _playerID};

    };

    case "cmdIsDeputy": {

        // is this player one of the side's deputies: [uid, side text]. Only while the seat and C2ISTAR's Deputies are
        // on and the side has a holder

        _args params [["_playerID","",[""]],["_side","",[""]]];
        _result = [_logic,"cmdSeatOn"] call MAINCLASS
            && {missionNamespace getVariable ["ALiVE_c2istar_commanderSeatDeputies", false]}
            && {([_logic,"cmdSeatHolder",_side] call MAINCLASS) isNotEqualTo []}
            && {(((missionNamespace getVariable ["ALiVE_SCOM_commandDeputies", createHashMap]) getOrDefault [_side, []]) findIf { (_x select 0) == _playerID }) >= 0};

    };

    case "cmdMayDirect": {

        // the seat's own check, made on top of the Ops limit and the other settings: [uid, side text]. True with the
        // seat off, for an admin, for the side's seat holder, and with the seat empty when the mission maker lets
        // anyone allowed give orders then

        _args params [["_playerID","",[""]],["_side","",[""]]];
        _result = true;
        if !([_logic,"cmdSeatOn"] call MAINCLASS) exitWith {};
        private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
        if (!isNull _player && {["isAdmin", [_player]] call ALiVE_fnc_siteWho}) exitWith {};
        private _holder = [_logic,"cmdSeatHolder",_side] call MAINCLASS;
        _result = if (_holder isEqualTo []) then {
            (missionNamespace getVariable ["ALiVE_c2istar_commanderSeatEmpty", "ANYONE"]) == "ANYONE"
        } else {
            // the holder, or one of the deputies they named
            (_holder select 0) == _playerID || {[_logic,"cmdIsDeputy",[_playerID,_side]] call MAINCLASS}
        };

    };

    case "cmdWhyNot": {

        // the tablet's words for a refusal by cmdMayDirect: [uid, side text]

        _args params [["_playerID","",[""]],["_side","",[""]]];
        private _holder = [_logic,"cmdSeatHolder",_side] call MAINCLASS;
        _result = if (_holder isEqualTo []) then {
            "Nobody holds command of your side. Take command to give the commander orders."
        } else {
            format ["%1 holds command of your side, so only they can give the commander orders.", _holder select 1]
        };

    };

    case "cmdMayTake": {

        // may this player take his side's seat: the Who Can rules on the C2ISTAR module, and admins always. [player]

        private _player = _args;
        _result = false;
        if (isNull _player) exitWith {};
        if (["isAdmin", [_player]] call ALiVE_fnc_siteWho) exitWith { _result = true };
        _result = ["mayWho", [
            _player,
            missionNamespace getVariable ["ALiVE_c2istar_commanderSeatWho", "LEADER,ITEM"],
            missionNamespace getVariable ["ALiVE_c2istar_commanderSeatList", ""],
            ""
        ]] call ALiVE_fnc_siteWho;

    };

    case "cmdSidePlayers": {

        // the players of a side, as the tablet works sides out. [side text]

        private _side = _args;
        _result = allPlayers select { isPlayer _x && {([_logic,"opsPlayerSideText",_x] call MAINCLASS) == _side} };

    };

    case "cmdSideNotify": {

        // tell a side what its commander was ordered or who holds command: a chat line for each of its players and,
        // with C2ISTAR's Intel Log on, a line there that late joiners can read. Only while the seat is on, so a
        // mission without it is told nothing new. [side text, text, position or []]

        _args params [["_side","",[""]],["_text","",[""]],["_pos",[],[[]]]];
        if (_side == "" || {_text == ""} || {!([_logic,"cmdSeatOn"] call MAINCLASS)}) exitWith {};
        private _players = [_logic,"cmdSidePlayers",_side] call MAINCLASS;
        if (_players isNotEqualTo []) then { [format ["ALiVE: %1", _text]] remoteExecCall ["systemChat", _players] };
        if (count _pos >= 2 && {!isNil "ALIVE_fnc_intelLog"}) then {
            ["add", [_side, "", "order", _pos, _text, "", "commander"]] call ALIVE_fnc_intelLog;
        };

    };

    case "cmdSeatPublish": {

        // refresh the public list of who holds each seat

        private _seats = missionNamespace getVariable ["ALiVE_SCOM_commandSeats", createHashMap];
        private _list = [];
        { _list pushBack [_x, _y select 1] } forEach _seats;
        missionNamespace setVariable ["ALiVE_SCOM_seatHolders", _list, true];

    };

    case "cmdSeatSet": {

        // put a player in a side's seat, or empty it: [side text, player or objNull, the side's notification]

        _args params [["_side","",[""]],["_player",objNull,[objNull]],["_text","",[""]]];
        if (_side == "") exitWith {};
        private _seats = missionNamespace getVariable ["ALiVE_SCOM_commandSeats", createHashMap];
        if (isNull _player) then {
            _seats deleteAt _side;
        } else {
            _seats set [_side, [getPlayerUID _player, name _player, time, -1]];
        };
        ALiVE_SCOM_commandSeats = _seats;
        (missionNamespace getVariable ["ALiVE_SCOM_seatRestored", createHashMap]) deleteAt _side;
        // a hand-over offered by the last commander no longer stands, and their deputies go with them
        (missionNamespace getVariable ["ALiVE_SCOM_seatOffers", createHashMap]) deleteAt _side;
        (missionNamespace getVariable ["ALiVE_SCOM_commandDeputies", createHashMap]) deleteAt _side;
        [_logic,"cmdSeatPublish"] call MAINCLASS;
        ["SCOM Commander seat: %1 - %2", _side, _text] call ALiVE_fnc_dump;
        [_logic,"cmdSideNotify",[_side,_text,[]]] call MAINCLASS;
        // every tablet of the side redraws its seat line
        {
            [_logic,"cmdSeatStatus",[getPlayerUID _x]] call MAINCLASS;
        } forEach ([_logic,"cmdSidePlayers",_side] call MAINCLASS);

    };

    case "cmdSeatStatus": {

        // the seat as the tablet shows it: [uid]. Reply CMD_SEAT: [uid, [seat on, side text, holder's name or "",
        // you hold it, you may take it, you may give orders, why not ("" when you may), offered to you by ("" for none),
        // deputies on, the deputies ([uid, name] pairs for the holder, names for the rest), you are a deputy]]

        _args params [["_playerID","",[""]]];
        private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
        if (isNull _player) exitWith {};
        private _on = [_logic,"cmdSeatOn"] call MAINCLASS;
        private _side = [_logic,"opsPlayerSideText",_player] call MAINCLASS;
        private _holder = [_logic,"cmdSeatHolder",_side] call MAINCLASS;
        private _mine = _holder isNotEqualTo [] && {(_holder select 0) == _playerID};
        private _may = [_logic,"cmdMayDirect",[_playerID,_side]] call MAINCLASS;
        private _offer = (missionNamespace getVariable ["ALiVE_SCOM_seatOffers", createHashMap]) getOrDefault [_side, []];
        private _offeredBy = "";
        if (_offer isNotEqualTo [] && {(_offer select 1) == _playerID} && {time - (_offer select 2) < 60}) then {
            _offeredBy = _holder param [1, ""];
        };
        private _depOn = _on && {missionNamespace getVariable ["ALiVE_c2istar_commanderSeatDeputies", false]};
        private _deps = [[], (missionNamespace getVariable ["ALiVE_SCOM_commandDeputies", createHashMap]) getOrDefault [_side, []]] select (_depOn && {_holder isNotEqualTo []});
        ["CMD_SEAT", [_playerID, [
            _on,
            _side,
            _holder param [1, ""],
            _mine,
            _on && {!_mine} && {[_logic,"cmdMayTake",_player] call MAINCLASS},
            _may,
            ["", [_logic,"cmdWhyNot",[_playerID,_side]] call MAINCLASS] select !_may,
            _offeredBy,
            _depOn,
            [_deps apply { _x select 1 }, +_deps] select _mine,
            [_logic,"cmdIsDeputy",[_playerID,_side]] call MAINCLASS
        ]]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player];

    };

    case "cmdSeatTake": {

        // take command of the caller's side: [uid]. With the seat on, under the Who Can rules (admins always), and only
        // while nobody else holds it. An admin takes it even from someone else

        _args params [["_playerID","",[""]]];
        private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
        if (isNull _player || {!([_logic,"cmdSeatOn"] call MAINCLASS)}) exitWith {};
        private _reply = { ["INTEL_ORDER_ACK", [_playerID, _this]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player] };
        private _side = [_logic,"opsPlayerSideText",_player] call MAINCLASS;
        if !(_side in ["WEST","EAST","GUER"]) exitWith { "Your side has no commander to take." call _reply };
        private _holder = [_logic,"cmdSeatHolder",_side] call MAINCLASS;
        if (_holder isNotEqualTo [] && {(_holder select 0) == _playerID}) exitWith { "You already hold command." call _reply };
        private _admin = ["isAdmin", [_player]] call ALiVE_fnc_siteWho;
        if (_holder isNotEqualTo [] && {!_admin}) exitWith { (format ["%1 already holds command.", _holder select 1]) call _reply };
        if !([_logic,"cmdMayTake",_player] call MAINCLASS) exitWith { "The mission maker hasn't let you take command." call _reply };
        [_logic,"cmdSeatSet",[_side,_player,format ["%1 has taken command.", name _player]]] call MAINCLASS;
        "You hold command of your side." call _reply;

    };

    case "cmdSeatRelease": {

        // stand down: [uid] for the caller's own seat. An admin may name a side to relieve its commander: [uid, side text]

        _args params [["_playerID","",[""]],["_sideAsked","",[""]]];
        private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
        if (isNull _player) exitWith {};
        private _reply = { ["INTEL_ORDER_ACK", [_playerID, _this]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player] };
        private _side = [_logic,"opsPlayerSideText",_player] call MAINCLASS;
        private _admin = ["isAdmin", [_player]] call ALiVE_fnc_siteWho;
        if (_admin && {_sideAsked in ["WEST","EAST","GUER"]}) then { _side = _sideAsked };
        private _holder = [_logic,"cmdSeatHolder",_side] call MAINCLASS;
        if (_holder isEqualTo []) exitWith { "Nobody holds command." call _reply };
        private _mine = (_holder select 0) == _playerID;
        if (!_mine && {!_admin}) exitWith { "Only the commander or an admin can do that." call _reply };
        [_logic,"cmdSeatSet",[_side,objNull,[format ["%1 has been relieved of command by an admin.", _holder select 1], format ["%1 has stood down from command.", _holder select 1]] select _mine]] call MAINCLASS;
        (["Commander relieved.", "You have stood down."] select _mine) call _reply;

    };

    case "cmdSeatOffer": {

        // hand command to another player of the side: [uid, the other player's uid]. They have a minute to accept

        _args params [["_playerID","",[""]],["_toID","",[""]]];
        private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
        if (isNull _player) exitWith {};
        private _reply = { ["INTEL_ORDER_ACK", [_playerID, _this]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player] };
        private _side = [_logic,"opsPlayerSideText",_player] call MAINCLASS;
        if !([_logic,"cmdIsHolder",[_playerID,_side]] call MAINCLASS) exitWith { "Only the commander can hand over command." call _reply };
        private _to = [_toID] call ALiVE_fnc_getPlayerByUID;
        if (isNull _to || {_toID == _playerID} || {([_logic,"opsPlayerSideText",_to] call MAINCLASS) != _side}) exitWith { "Hand command to another player of your side." call _reply };
        if !([_logic,"cmdMayTake",_to] call MAINCLASS) exitWith { (format ["%1 isn't allowed to take command.", name _to]) call _reply };
        private _offers = missionNamespace getVariable ["ALiVE_SCOM_seatOffers", createHashMap];
        _offers set [_side, [_playerID, _toID, time]];
        ALiVE_SCOM_seatOffers = _offers;
        (format ["Command offered to %1. They have a minute to accept.", name _to]) call _reply;
        [_logic,"cmdSeatStatus",[_toID]] call MAINCLASS;
        [format ["ALiVE: %1 offers you command of your side. Open the tablet's Command page to accept.", name _player]] remoteExecCall ["systemChat", _to];

    };

    case "cmdSeatAnswer": {

        // the answer to a hand-over: [uid, accepted]. The offer must be theirs, under a minute old, from the commander
        // who still holds the seat, and they must still be allowed to take it

        _args params [["_playerID","",[""]],["_yes",false,[false]]];
        private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
        if (isNull _player) exitWith {};
        private _reply = { ["INTEL_ORDER_ACK", [_playerID, _this]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player] };
        private _side = [_logic,"opsPlayerSideText",_player] call MAINCLASS;
        private _offers = missionNamespace getVariable ["ALiVE_SCOM_seatOffers", createHashMap];
        private _offer = _offers getOrDefault [_side, []];
        if (_offer isEqualTo [] || {(_offer select 1) != _playerID}) exitWith { "There is no offer of command for you." call _reply };
        _offers deleteAt _side;
        private _from = [_offer select 0] call ALiVE_fnc_getPlayerByUID;
        if (time - (_offer select 2) >= 60 || {!([_logic,"cmdIsHolder",[_offer select 0,_side]] call MAINCLASS)}) exitWith { "That offer has run out." call _reply };
        if (!_yes) exitWith {
            "Offer declined." call _reply;
            if (!isNull _from) then { [format ["ALiVE: %1 declined command.", name _player]] remoteExecCall ["systemChat", _from] };
        };
        if !([_logic,"cmdMayTake",_player] call MAINCLASS) exitWith { "The mission maker hasn't let you take command." call _reply };
        [_logic,"cmdSeatSet",[_side,_player,format ["%1 has handed command to %2.", [name _from, "The commander"] select (isNull _from), name _player]]] call MAINCLASS;
        "You hold command of your side." call _reply;

    };

    case "cmdSeatDeputy": {

        // name or drop a deputy: [uid, the other player's uid, "ADD"|"DROP"]. Up to two per side, named by the seat
        // holder (or an admin, for the other player's side). A deputy sets objectives and gives orders like the holder;
        // deputies are never saved and go when the seat changes hands or is freed

        _args params [["_playerID","",[""]],["_toID","",[""]],["_what","",[""]]];
        private _player = [_playerID] call ALiVE_fnc_getPlayerByUID;
        if (isNull _player) exitWith {};
        private _reply = { ["INTEL_ORDER_ACK", [_playerID, _this]] remoteExecCall ["ALiVE_fnc_SCOMTabletEventToClient", _player] };
        if (!([_logic,"cmdSeatOn"] call MAINCLASS) || {!(missionNamespace getVariable ["ALiVE_c2istar_commanderSeatDeputies", false])}) exitWith { "Deputies are switched off." call _reply };
        if !(_what in ["ADD","DROP"]) exitWith {};
        private _to = [_toID] call ALiVE_fnc_getPlayerByUID;
        private _side = [_logic,"opsPlayerSideText",_player] call MAINCLASS;
        private _holds = [_logic,"cmdIsHolder",[_playerID,_side]] call MAINCLASS;
        private _admin = ["isAdmin", [_player]] call ALiVE_fnc_siteWho;
        if (!_holds && {_admin} && {!isNull _to}) then { _side = [_logic,"opsPlayerSideText",_to] call MAINCLASS };
        private _holder = [_logic,"cmdSeatHolder",_side] call MAINCLASS;
        if ((!_holds && {!_admin}) || {_holder isEqualTo []}) exitWith { "Only the seat holder names deputies." call _reply };
        private _all = missionNamespace getVariable ["ALiVE_SCOM_commandDeputies", createHashMap];
        private _deps = _all getOrDefault [_side, []];
        private _i = _deps findIf { (_x select 0) == _toID };
        private _resend = { { [_logic,"cmdSeatStatus",[getPlayerUID _x]] call MAINCLASS } forEach ([_logic,"cmdSidePlayers",_side] call MAINCLASS) };
        if (_what == "DROP") exitWith {
            if (_i < 0) exitWith { "That player isn't a deputy." call _reply };
            private _name = (_deps select _i) select 1;
            _deps deleteAt _i;
            _all set [_side, _deps];
            ALiVE_SCOM_commandDeputies = _all;
            ["SCOM Commander seat: %1 deputy removed: %2", _side, _name] call ALiVE_fnc_dump;
            [_logic,"cmdSideNotify",[_side,format ["%1 is no longer a deputy commander.", _name],[]]] call MAINCLASS;
            (format ["%1 is no longer a deputy.", _name]) call _reply;
            call _resend;
        };
        if (_i >= 0) exitWith { "That player is already a deputy." call _reply };
        if (isNull _to || {_toID == (_holder select 0)}) exitWith { "Pick another player of your side." call _reply };
        if (([_logic,"opsPlayerSideText",_to] call MAINCLASS) != _side) exitWith { "That player is on another side." call _reply };
        if !([_logic,"cmdMayTake",_to] call MAINCLASS) exitWith { "That player is not allowed to command." call _reply };
        if (count _deps >= 2) exitWith { "The deputy list is full." call _reply };
        _deps pushBack [_toID, name _to];
        _all set [_side, _deps];
        ALiVE_SCOM_commandDeputies = _all;
        ["SCOM Commander seat: %1 deputy named: %2", _side, name _to] call ALiVE_fnc_dump;
        [_logic,"cmdSideNotify",[_side,format ["%1 is now a deputy commander and can give the AI Commander orders.", name _to],[]]] call MAINCLASS;
        [format ["ALiVE: %1 has made you a deputy commander. You can set objectives and give the AI Commander orders.", _holder select 1]] remoteExecCall ["systemChat", _to];
        (format ["%1 is now a deputy.", name _to]) call _reply;
        call _resend;

    };

    case "cmdSeatSave": {

        // Keep Player Objectives Across Saves: each side's commander seat is saved with the mission, for sides with a
        // persistent commander. Called by every commander's save; written only when it has changed, since each
        // write saves the whole data file. Server only.

        if (!isServer) exitWith {};
        if (isNil "ALIVE_sys_data" || {missionNamespace getVariable ["ALIVE_sys_data_DISABLED", true]}) exitWith {};
        private _list = [];
        if ((missionNamespace getVariable ["ALiVE_c2istar_keepObjectives", false]) && {[_logic,"cmdSeatOn"] call MAINCLASS}) then {
            private _kept = ((missionNamespace getVariable ["OPCOM_instances", []]) select { [_x,"persistent",false] call ALiVE_fnc_hashGet }) apply { [_x,"side",""] call ALiVE_fnc_hashGet };
            { if (_x in _kept) then { _list pushBack [_x, _y select 0, _y select 1] } } forEach (missionNamespace getVariable ["ALiVE_SCOM_commandSeats", createHashMap]);
        };
        if (_list isEqualTo (missionNamespace getVariable ["ALiVE_SCOM_seatSaved", []])) exitWith {};
        ALiVE_SCOM_seatSaved = +_list;
        // the local data store's read sets these without private; declared here so it can't change a caller's
        private _uid = ""; private _keys = [];
        if (isNil "ALiVE_SCOM_dataHandler") then {
            ALiVE_SCOM_dataHandler = [nil, "create"] call ALIVE_fnc_Data;
            [ALiVE_SCOM_dataHandler, "storeType", true] call ALIVE_fnc_Data;
        };
        private _key = format ["%1-SCOMSEAT", ([""] call ALiVE_fnc_storeKeys) select 0];
        private _doc = [[["data", _list]]] call CBA_fnc_hashCreate;
        // the War Room backend updates a document by its revision, as for the commanders' own records
        private _prev = [ALiVE_SCOM_dataHandler, "read", ["mil_opcom", [], _key]] call ALIVE_fnc_Data;
        if (_prev isEqualType [] && {count _prev > 0}) then {
            private _rev = [_prev, "_rev"] call CBA_fnc_hashGet;
            if (!isNil "_rev") then { [_doc, "_rev", _rev] call CBA_fnc_hashSet };
        };
        [ALiVE_SCOM_dataHandler, "write", ["mil_opcom", _doc, false, _key]] call ALIVE_fnc_Data;
        ["SCOM Commander seat: saved %1", _list apply { format ["%1 %2", _x select 0, _x select 2] }] call ALiVE_fnc_dump;

    };

    case "cmdSeatLoad": {

        // the seats saved by cmdSeatSave, put back at mission start when Keep Player Objectives Across Saves is still
        // on, the seat is still one per side and the side still has a persistent commander. A restored holder gets
        // at least five minutes to come back once the first player is in. Server, scheduled (it waits for ALiVE Data).

        if (!isServer || {!canSuspend}) exitWith {};
        private _t0 = diag_tickTime;
        waitUntil { sleep 1; (!isNil "ALiVE_c2istar_commanderSeat" && {!isNil "ALIVE_sys_data_DISABLED"} && {!isNil "OPCOM_instances"}) || {diag_tickTime - _t0 > 60} };
        if (isNil "ALIVE_sys_data" || {missionNamespace getVariable ["ALIVE_sys_data_DISABLED", true]}) exitWith {};
        if (isNil "ALiVE_SCOM_dataHandler") then {
            ALiVE_SCOM_dataHandler = [nil, "create"] call ALIVE_fnc_Data;
            [ALiVE_SCOM_dataHandler, "storeType", true] call ALIVE_fnc_Data;
        };
        private _key = format ["%1-SCOMSEAT", ([""] call ALiVE_fnc_storeKeys) select 0];
        private _plain = [];
        // the local data store's read sets these without private; declared here so it can't change a caller's
        private _uid = ""; private _keys = [];
        private _doc = [ALiVE_SCOM_dataHandler, "read", ["mil_opcom", [], _key]] call ALIVE_fnc_Data;
        if (_doc isEqualType [] && {count _doc > 0}) then {
            private _d = [_doc, "data"] call CBA_fnc_hashGet;
            if (!isNil "_d" && {_d isEqualType []}) then { _plain = _d };
        };
        // what is stored now, so the next save writes only if the seats differ from it (an empty list clears it)
        ALiVE_SCOM_seatSaved = +_plain;
        if (_plain isEqualTo []) exitWith {};
        // the commanders' persistence is read once they have started
        waitUntil { sleep 1; ((OPCOM_instances findIf { !([_x,"startupComplete",false] call ALiVE_fnc_hashGet) && {!([_x,"startAborted",false] call ALiVE_fnc_hashGet)} }) < 0) || {diag_tickTime - _t0 > 300} };
        private _why = switch (true) do {
            case !(missionNamespace getVariable ["ALiVE_c2istar_keepObjectives", false]): { "Keep Player Objectives Across Saves is off" };
            case !([_logic,"cmdSeatOn"] call MAINCLASS): { "the Commander seat is off" };
            default { "" };
        };
        if (_why != "") exitWith { ["SCOM Commander seat: saved seats not restored: %1", _why] call ALiVE_fnc_dump };
        private _kept = ((missionNamespace getVariable ["OPCOM_instances", []]) select { [_x,"persistent",false] call ALiVE_fnc_hashGet }) apply { [_x,"side",""] call ALiVE_fnc_hashGet };
        private _seats = missionNamespace getVariable ["ALiVE_SCOM_commandSeats", createHashMap];
        if (isNil "ALiVE_SCOM_seatRestored") then { ALiVE_SCOM_seatRestored = createHashMap };
        {
            _x params [["_side","",[""]], ["_uid","",[""]], ["_name","",[""]]];
            switch (true) do {
                case (_side == "" || {_uid == ""}): {};
                case !(_side in _kept): { ["SCOM Commander seat: saved seat for %1 not restored: the side has no persistent commander", _side] call ALiVE_fnc_dump };
                // someone has taken it already in this session
                case (_side in _seats): {};
                default {
                    _seats set [_side, [_uid, _name, time, -1]];
                    ALiVE_SCOM_seatRestored set [_side, true];
                    ["SCOM Commander seat: seat restored for %1 (%2)", _side, _name] call ALiVE_fnc_dump;
                };
            };
        } forEach _plain;
        ALiVE_SCOM_commandSeats = _seats;
        [_logic,"cmdSeatPublish"] call MAINCLASS;

    };

    case "cmdSeatWatch": {

        // server, once: a commander who disconnects keeps the seat for the Free The Seat After time and gets it back on
        // rejoining; one who changes side loses it. Checked every 20 seconds

        if (!isServer || {!isNil "ALiVE_SCOM_seatWatch"}) exitWith {};
        ALiVE_SCOM_seatWatch = true;
        if (isNil "ALiVE_SCOM_commandSeats") then { ALiVE_SCOM_commandSeats = createHashMap };
        [_logic,"cmdSeatPublish"] call MAINCLASS;
        // the saved seat's name, so Clear Current Mission's Data clears it too
        if (isNil "ALiVE_storeSuffixes") then { ALiVE_storeSuffixes = [] };
        ALiVE_storeSuffixes pushBackUnique "-SCOMSEAT";

        [_logic] spawn {
            params ["_logic"];
            [_logic,"cmdSeatLoad"] call ALiVE_fnc_commandHandler;
            while {true} do {
                sleep 20;
                private _seats = missionNamespace getVariable ["ALiVE_SCOM_commandSeats", createHashMap];
                private _release = missionNamespace getVariable ["ALiVE_c2istar_commanderSeatRelease", 180];
                private _restored = missionNamespace getVariable ["ALiVE_SCOM_seatRestored", createHashMap];
                private _anyone = (allPlayers - entities "HeadlessClient_F") isNotEqualTo [];
                {
                    // each seat checked and freed in one go, so a take, hand-over or return in between can't be undone
                    isNil {
                    // the stored entry itself, so marking it away or back sticks
                    private _y = _seats getOrDefault [_x, []];
                    if (_y isEqualTo []) exitWith {};
                    _y params ["_uid", "_name", "", "_goneSince"];
                    private _player = [_uid] call ALiVE_fnc_getPlayerByUID;
                    private _why = "";
                    // a seat restored from the save waits for the first player before its away time starts, and gives
                    // its holder at least five minutes to load in
                    private _wasSaved = _x in _restored;
                    if (isNull _player) then {
                        if (_wasSaved && {!_anyone}) exitWith {};
                        if (_goneSince < 0) then {
                            _y set [3, time];
                            ["SCOM Commander seat: %1's commander %2 is away", _x, _name] call ALiVE_fnc_dump;
                        } else {
                            if (time - _goneSince >= ([_release, _release max 300] select _wasSaved)) then {
                                _why = format ["%1 has been away too long, so the seat is free.", _name];
                                if (_wasSaved) then { ["SCOM Commander seat: restored seat freed for %1", _x] call ALiVE_fnc_dump };
                            };
                        };
                    } else {
                        // back in: from now on an ordinary seat
                        _restored deleteAt _x;
                        if (_goneSince >= 0) then {
                            _y set [3, -1];
                            ["SCOM Commander seat: %1's commander %2 is back", _x, _name] call ALiVE_fnc_dump;
                        };
                        // a dead player waiting to respawn has no group, so their side reads wrong until they're back
                        if (alive _player && {([_logic,"opsPlayerSideText",_player] call ALiVE_fnc_commandHandler) != _x}) then {
                            _why = format ["%1 has changed side, so the seat is free.", _name];
                        };
                    };
                    if (_why != "") then { [_logic,"cmdSeatSet",[_x,objNull,_why]] call ALiVE_fnc_commandHandler };
                    };
                } forEach (keys _seats);
                // a deputy who has changed side is dropped; one who is away or dead keeps the place until the seat
                // changes hands
                isNil {
                    private _all = missionNamespace getVariable ["ALiVE_SCOM_commandDeputies", createHashMap];
                    private _changed = [];
                    {
                        private _side = _x;
                        private _keep = _y select {
                            private _p = [_x select 0] call ALiVE_fnc_getPlayerByUID;
                            isNull _p || {!alive _p} || {([_logic,"opsPlayerSideText",_p] call ALiVE_fnc_commandHandler) == _side}
                        };
                        if (count _keep != count _y) then { _changed pushBack [_side, _keep] };
                    } forEach _all;
                    {
                        _x params ["_side", "_keep"];
                        _all set [_side, _keep];
                        ["SCOM Commander seat: %1 deputy dropped after a side change", _side] call ALiVE_fnc_dump;
                        [_logic,"cmdSideNotify",[_side,"A deputy commander has changed side and is no longer a deputy.",[]]] call ALiVE_fnc_commandHandler;
                        { [_logic,"cmdSeatStatus",[getPlayerUID _x]] call ALiVE_fnc_commandHandler } forEach ([_logic,"cmdSidePlayers",_side] call ALiVE_fnc_commandHandler);
                    } forEach _changed;
                };
            };
        };

    };

    default {
        _result = _this call SUPERCLASS;
    };

};

TRACE_1("commandHandler - output",_result);

if !(isnil "_result") then {_result} else {nil};
