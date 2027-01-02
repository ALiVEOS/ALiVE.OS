#include "\x\alive\addons\sys_profile\script_component.hpp"
SCRIPT(profilesLoadData);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_profilesLoadData

Description:
Load profile system persistence state via sys_data

Parameters:

Returns:

Examples:
(begin example)
// save profile data
_result = call ALIVE_fnc_profilesLoadData;
(end)

See Also:
ALIVE_fnc_profilesLoadData

Author:
ARJay
Jman
---------------------------------------------------------------------------- */

private ["_result","_profiles"];

if !(isServer) exitwith {};

_result = false;

if(ALIVE_loadProfilesPersistent) then {

    if (isServer) then {

        if (!isNil "ALIVE_sys_data" && {!ALIVE_sys_data_DISABLED}) then {

            if(ALiVE_SYS_DATA_DEBUG_ON) then {
                [true, "ALiVE Profile System persistence load data started", "psper"] call ALIVE_fnc_timer;
            };

            /*
            [["ALiVE_LOADINGSCREEN"],"BIS_fnc_startLoadingScreen",true,false] call BIS_fnc_MP;
            */

            //["ALIVE_SYS_PROFILE","ALIVE_MIL_OPCOM","ALIVE_AMB_CIV_POPULATION","ALIVE_MIL_LOGISTICS","ALIVE_SYS_AISKILL"] call ALiVE_fnc_pauseModule;

            if(isNil "ALiVE_sysProfileLastLoadTime" || {time - ALiVE_sysProfileLastLoadTime > 300}) then {

                ALiVE_sysProfileLastLoadTime = time;

                _profiles = [ALIVE_profileHandler,"loadProfileData"] call ALIVE_fnc_profileHandler;

                // A valid save can have no surviving profiles. Still reset/import it
                // so placement does not recreate the initial forces after a reload.
                if (!isNil "_profiles"
                    && {[_profiles] call ALIVE_fnc_isHash}
                    && {(_profiles select 1) isEqualType []}
                    && {(_profiles select 2) isEqualType []}
                    && {count (_profiles select 1) == count (_profiles select 2)}
                ) then {

                    ALiVE_sysProfileLastLoadTime = time;

                    // said plainly, debug or not: a save with no forces in it reads the same as a lost one otherwise
                    if ((_profiles select 1) isEqualTo []) then {
                        ["Virtual AI System - the save's AI forces part is EMPTY (no profiles in it); nothing is placed again"] call ALiVE_fnc_dump;
                    } else {
                        ["Virtual AI System - %1 profiles loaded from the save", count (_profiles select 1)] call ALiVE_fnc_dump;
                    };

                    // The save decides which forces there are, so the squads from the editor go, as what the placement modules
                    // place does. One added to the mission after the save was made is not in it, and went without a word.
                    private _fromEditor = (([ALIVE_profileHandler, "getProfiles"] call ALIVE_fnc_profileHandler) select 2) select {
                        ([_x, "type", ""] call ALIVE_fnc_hashGet) == "entity" && {!([_x, "isPlayer", false] call ALIVE_fnc_hashGet)}
                    };
                    if (_fromEditor isNotEqualTo []) then {
                        ["Virtual AI System - %1 squad(s) placed in the editor were taken off the map, as the save decides which forces there are; %3. First ones: %2",
                            count _fromEditor, (_fromEditor select [0, 8]) apply { [([_x, "unitClasses", []] call ALIVE_fnc_hashGet) param [0, ""], ([_x, "position", [0, 0]] call ALIVE_fnc_hashGet) select [0, 2] apply { round _x }] },
                            ["one added to the mission after the save was made is not in it. To get it, start the mission without its save",
                                "one synced to the module after the save was made is added after the load"] select (missionNamespace getVariable ["ALiVE_editorSquadsListed", false])] call ALiVE_fnc_dump;
                    };

                    [ALIVE_profileHandler,"reset"] call ALIVE_fnc_profileHandler;

                    //_profiles call ALIVE_fnc_inspectHash;

                    [ALIVE_profileHandler,"importProfileData",_profiles] call ALIVE_fnc_profileHandler;

                }else{

                    ["Virtual AI System - the save has NO AI forces part (missing), so the forces are placed from the start; a first start has none"] call ALiVE_fnc_dump;

                    ALIVE_loadProfilesPersistent = false;

                    // The mission does have a save, only the forces aren't in it (Persistent was still No when it was made, say):
                    // the host or an admin is told on screen as well (ALiVE_fnc_aliveInit). What this session wrote is no save yet
                    private _written = missionNamespace getVariable ["ALiVE_storeFile_written", createHashMap];
                    private _hasSave = ["", "_DATA"] findIf {
                        private _key = ([_x] call ALiVE_fnc_storeKeys) select 0;
                        private _store = ["get", _key] call ALiVE_fnc_storeFile;
                        !(_key in _written) && {!isNil "_store"} && {[_store] call ALIVE_fnc_isHash} && {(_store select 1) isNotEqualTo []}
                    };
                    if (_hasSave > -1) then {
                        ALiVE_forcesNotSaved = "STR_ALIVE_FORCES_NOT_IN_SAVE";
                        publicVariable "ALiVE_forcesNotSaved";
                    };

                };

            }else{

                if(ALiVE_SYS_DATA_DEBUG_ON) then {
                    ["SAVE PROFILE DATA Please wait at least 5 minutes before saving again!"] call ALiVE_fnc_dump;
                };

            };

            //["ALIVE_SYS_PROFILE","ALIVE_MIL_OPCOM","ALIVE_AMB_CIV_POPULATION","ALIVE_MIL_LOGISTICS","ALIVE_SYS_AISKILL"] call ALiVE_fnc_unPauseModule;

            /*
            [["ALiVE_LOADINGSCREEN"],"BIS_fnc_endLoadingScreen",true,false] call BIS_fnc_MP;
            */

            if(ALiVE_SYS_DATA_DEBUG_ON) then {
                [false, "ALiVE Profile System persistence load data complete","psper"] call ALIVE_fnc_timer;
            };
        }else{

            if(ALiVE_SYS_DATA_DEBUG_ON) then {
                ["LOAD PROFILE DATA SYS DATA not existing or disabled!"] call ALiVE_fnc_dump;
            };

            ALIVE_loadProfilesPersistent = false;

        };
    }else{

        if(ALiVE_SYS_DATA_DEBUG_ON) then {
            ["LOAD PROFILE DATA Not run on server! exiting..."] call ALiVE_fnc_dump;
        };

        ALIVE_loadProfilesPersistent = false;
    };
};

_result
