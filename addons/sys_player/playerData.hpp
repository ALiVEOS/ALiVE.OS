// Define player data getting and setting
#define FILLER_ITEM QUOTE(ItemWatch);

if (hasInterface) then {
    PLACEHOLDERCOUNT = 0;
};

getContainerMagazines = {
    private ["_target","_container","_magazines","_contMags"];
    _target = (_this select 0);
    _container = (_this select 1);
    _magazines = magazinesAmmoFull _target;
    TRACE_1("Mags", _magazines);
    _contMags = [];
    {
        private "_mag";
        _mag = _x;
        if ( toLower(_mag select 4) == _container && !(getnumber (configFile>>"CfgMagazines">>(_mag select 0)>>"count") == 1) && !(_mag select 2)) then {
            if(MOD(sys_player) getvariable ["saveAmmo", false]) then {
                    _contMags set [count _contMags, [_mag select 0, _mag select 1]];
            } else {
                    _contMags set [count _contMags, [_mag select 0, getnumber (configFile>>"CfgMagazines">>(_mag select 0)>>"count")]];
            };
        };
    } foreach _magazines;
    _contMags;
};

getWeaponMagazine = {
        private ["_target","_magazine","_weap"];
        _target = (_this select 0);
        _weap = (_this select 1);
        _magazine = [];
        {
            if ( (_x select 3) == _weap && (_x select 2) ) then {
                if(MOD(sys_player) getvariable ["saveAmmo", false]) then {
                        _magazine set [count _magazine, [_x select 0, _x select 1]];
                } else {
                        _magazine set [count _magazine, [_x select 0, getnumber (configFile>>"CfgMagazines">>(_x select 0)>>"count")]];
                };
            };
        } foreach (magazinesAmmoFull _target);
        _magazine;
};

addItemToUniformOrVest = {
    private ["_target","_item","_result"];
    _target = _this select 0;
    _item = _this select 1;
    if(typename _item == "ARRAY") then {
        if(_item select 0 != "") then {
            TRACE_2("adding item array", _target, _item);
            _target addMagazine _item; // add to client

//            ["server",QMOD(sys_player),[[(_this select 0), _item],{(_this select 0) addMagazine (_this select 1);}]] call ALIVE_fnc_BUS; // Do it on server as addMagazine array is not global
        };
    } else {
        if(_item != "") then {
            if(isClass(configFile>>"CfgMagazines">>_item)) then {
                    TRACE_2("adding item magazine", _target, _item);
                    _target addMagazine _item;
            } else {
                if(isClass(configFile>>"CfgWeapons">>_item>>"WeaponSlotsInfo") && getNumber(configFile>>"CfgWeapons">>_item>>"showempty")==1) then {
                    TRACE_2("adding item weapon", _target, _item);
                    _target addWeaponGlobal _item;
                } else {
                    TRACE_2("adding item", _target, _item);
                    _target addItem _item;
                };
            };
        };
    };
};

fillContainer = {
    //Fill up uniform, vest, backpack with placeholder objects to ensure correct load when restored
    private ["_target","_container","_count","_loaded"];
    _target = _this select 0;
    _container = _this select 1;
    _count = PLACEHOLDERCOUNT;
    _loaded = false;
    while{!_loaded} do {
            private "_currentLoad";
            if (_container == "uniform") then {
                _currentLoad = loadUniform _target;
            } else {
                _currentLoad = loadVest _target;
            };
            _target addItem FILLER_ITEM;
//            ["server",QMOD(sys_player),[[(_this select 0), "ItemWatch"],{(_this select 0) addItem (_this select 1);}]] call ALIVE_fnc_BUS; // Do it on server as addItem is not global
            if (_container == "uniform") then {
                if (loadUniform _target == _currentLoad) then {_loaded = true;};
            } else {
                if (loadVest _target == _currentLoad) then {_loaded = true;};
            };
            PLACEHOLDERCOUNT = PLACEHOLDERCOUNT + 1;
    };
    TRACE_2("Added Filler items", PLACEHOLDERCOUNT - _count, PLACEHOLDERCOUNT);
};

GVAR(UNIT_DATA) = [
        ["lastSaveTime",{ dateToNumber date;}, "SKIP"],
        ["puid",{ getPlayerUID (_this select 0);}, "SKIP"],
        ["name",{ name (_this select 0);}, {(_this select 0) setName (_this select 1);}],
        ["speaker",{ speaker (_this select 0);}, {(_this select 0) setSpeaker (_this select 1);}],
        ["nameSound",{ nameSound (_this select 0);}, {(_this select 0) setNameSound (_this select 1);}],
        ["pitch",{ pitch (_this select 0);}, {(_this select 0) setPitch (_this select 1);}],
        ["face",{ face (_this select 0);}, {(_this select 0) setFace (_this select 1);}],
        ["class",{typeof  (_this select 0);}, {[MOD(sys_player), "checkPlayer", [(_this select 0), (_this select 1)]] call ALIVE_fnc_Player;}],
        ["rating",{rating  (_this select 0);}, {(_this select 0) addrating (_this select 1);}],
        ["rank",{rank (_this select 0);}, {(_this select 0) setUnitRank (_this select 1);}],
        ["group",{group  (_this select 0);}, "SKIP"], // {[(_this select 0)] joinSilent (_this select 1);}
        // Put back by the server (ALIVE_fnc_player "getPlayer"), where the group's owner is known: selectLeader needs the group local
        ["leader", {(leader  (_this select 0) == (_this select 0));}, "SKIP"],
        // Whether the player's group opted out of C2ISTAR's automatic orders. The opt-out lives on the
        // group, which a reload rebuilds, so it went back to opted in. Only a true is put back: a
        // groupmate saved before the opt-out must not switch it on again for the whole group. A save
        // made before this field existed has no value for it and the restore skips it.
        ["ordersOptOut", {(group (_this select 0)) getVariable ["ALiVE_mil_c2istar_playerOrdersOptOut", false];},
            {if ((_this select 1) isEqualTo true) then {(group (_this select 0)) setVariable ["ALiVE_mil_c2istar_playerOrdersOptOut", true, true]};}],
        // The player's traits: the game's own (medic, engineer, explosive specialist, UAV hacker, the
        // camouflage, audible and load coefficients, and any a mission added) and ACE's medic, engineer
        // and EOD flags. A mission that hands them out from a loadout script at the start lost them
        // on a restore (NeisAEL, 30 Oct). Traits exist only on the player's own machine, so it shares
        // them and the restore sets them there.
        // A save made before this field existed has no value for it and the restore skips it.
        ["traits", {
            private _unit = _this select 0;
            private _known = ["audiblecoef", "camouflagecoef", "engineer", "explosivespecialist", "loadcoef", "medic", "staminadraincoef", "uavhacker"];
            // the player's machine shares them (fnc_player.sqf), each marked custom or not; a custom trait's
            // value comes from getUnitTrait, as getAllUnitTraits only says "custom"
            private _list = _unit getVariable QGVAR(traits);
            if (isNil "_list") then {
                _list = if (local _unit) then { (getAllUnitTraits _unit) apply { private _n = _x select 0; [_n, _unit getUnitTrait _n, (_x select 1) isEqualTo "custom"] } } else { [] };
            };
            [
                _list apply { [_x select 0, _x select 1, _x param [2, !(toLower (_x select 0) in _known)]] },
                ["ace_medical_medicClass", "ACE_IsEngineer", "ACE_isEOD"] select { !isNil {_unit getVariable _x} } apply { [_x, _unit getVariable _x] }
            ]
        }, {
            params ["_unit", "_traits"];
            if !(_traits isEqualType [] && {count _traits == 2}) exitWith {};
            { [_unit, _x] remoteExecCall ["setUnitTrait", _unit] } forEach ((_traits select 0) select { _x isEqualType [] && {count _x == 3} });
            { _unit setVariable [_x select 0, _x select 1, true] } forEach ((_traits select 1) select { _x isEqualType [] && {count _x == 2} });
        }],
        // The men the player recruited (Recruitment module): class, kit, skill, damage and where
        // they stood from the player. They're put back round the player once the player's own
        // position is restored, and only into a group that has no recruits already, so a second
        // restore can't double them.
        ["recruits", {
            private _p = _this select 0;
            // Only this player's own: everyone in a group saw the same men, and each would have
            // brought them back.
            ((units group _p) select { alive _x && {!isPlayer _x} && {_x getVariable ["ALiVE_recruited", false]} && {(_x getVariable ["ALiVE_recruitedBy", ""]) == getPlayerUID _p} }) apply {
                [typeOf _x, getUnitLoadout _x, _x getVariable ["ALiVE_recruitSkill", skill _x], damage _x, (getPosATL _x) vectorDiff (getPosATL _p), _x getVariable ["ALiVE_recruitCode", ""], _x getVariable ["ALiVE_recruitCost", 0]]
            }
        }, {
            if !((_this select 1) isEqualType []) exitWith {};
            if ((_this select 1) isEqualTo []) exitWith {};
            _this spawn {
                params ["_p", "_list"];
                sleep 3;
                private _uid = getPlayerUID _p;
                if (((units group _p) findIf { (_x getVariable ["ALiVE_recruitedBy", ""]) == _uid }) > -1) exitWith {};
                {
                    _x params [["_class", "", [""]], ["_loadout", [], [[]]], ["_skill", -1, [0]], ["_damage", 0, [0]], ["_offset", [0,0,0], [[]]], ["_code", "", [""]], ["_cost", 0, [0, ""]]];
                    if (isClass (configFile >> "CfgVehicles" >> _class)) then {
                        private _u = (group _p) createUnit [_class, (getPosATL _p) vectorAdd _offset, [], 3, "NONE"];
                        [_u] joinSilent (group _p);
                        if (_loadout isNotEqualTo []) then { _u setUnitLoadout _loadout };
                        if (_skill >= 0) then { _u setSkill _skill; _u setVariable ["ALiVE_recruitSkill", _skill, true] };
                        _u setDamage _damage;
                        _u setVariable ["ALiVE_recruited", true, true];
                        _u setVariable ["ALiVE_recruitedBy", _uid, true];
                        // what he cost, so the Recruitment module gives his Dismiss back with the refund
                        if (_cost isEqualType "") then { _cost = parseNumber _cost };
                        _u setVariable ["ALiVE_recruitCost", _cost, true];
                        // the Recruitment module's code, run on him again as it was when he joined
                        if (_code != "") then { _u setVariable ["ALiVE_recruitCode", _code, true]; _u call compile _code };
                    };
                } forEach _list;
            };
        }]
        // View distance and terrain grid aren't saved: they're each player's own settings, held
        // inside the View Distance module's limits. They were read from unit variables that
        // nothing set, so every reconnect put the player back to 1500 m and grid 25.
        // Identity?
];

GVAR(POSITION_DATA) = [
    ["position",{getposATL  (_this select 0);}, {(_this select 0) setposATL (_this select 1);}],
    ["dir",{getDir  (_this select 0);}, {(_this select 0) setdir (_this select 1);}],
    ["anim",{    _animState = animationState (_this select 0); _animStateChars = toArray _animState;
        _animP = toString [_animStateChars select 5, _animStateChars select 6, _animStateChars select 7]; _thisstance = "";
        switch (_animP) do
        {
            case "erc":
            {
                //diag_log ["player is standing"];
                _thisstance = "Stand";
            };
            case "knl":
            {
                //diag_log ["player is kneeling"];
                _thisstance = "Crouch";
            };
            case "pne":
            {
                //diag_log ["player is prone"];
                _thisstance = "Lying";
            };
        };
        _thisstance;
     }, {(_this select 0) playActionNow (_this select 1);}],
    ["side", { side (group (_this select 0));}, "SKIP"],
    // The vehicle by its vehicleID (vehicleVarName for one named in the editor), and the seat as
    // [role, cargo index, turret path] from the crew list. A passenger used to be saved as "NONE", which
    // nothing put back, so a player saved in the back came back on foot beside the vehicle.
    ["vehicle",{
        private _veh = vehicle (_this select 0);
        if (_veh == (_this select 0)) exitWith {"NONE"};
        private _id = _veh getVariable ["vehicleID", vehicleVarName _veh];
        if (_id isEqualTo "") then {"NONE"} else {_id};
    }, {(_this select 0) setVariable ["vehicle", (_this select 1), true];}
    ],
    ["seat", {
        private _unit = _this select 0;
        private _veh = vehicle _unit;
        if (_veh == _unit) exitWith {"NONE"};
        private _row = ((fullCrew _veh) select {(_x select 0) isEqualTo _unit}) param [0, []];
        if (_row isEqualTo []) exitWith {"NONE"};
        [toLower (_row select 1), _row select 2, _row select 3]
    }, {
        params ["_unit", "_seat"];
        private _id = _unit getVariable ["vehicle", "NONE"];
        if (!(_id isEqualType "") || {_id in ["NONE", ""]}) exitWith {};
        private _i = vehicles findIf {(_x getVariable ["vehicleID", vehicleVarName _x]) == _id};
        if (_i < 0) exitWith {};
        private _veh = vehicles select _i;
        // a save from before: "driver", "gunner" or "commander", and anything else was a passenger
        if (_seat isEqualType "") then {
            _seat = if (_seat in ["driver", "gunner", "commander"]) then {[_seat, -1, []]} else {["cargo", -1, []]};
        };
        if !(_seat isEqualType []) exitWith {};
        // The rest of the restore (kit, stance) can move them out again as it runs, and a move made while the
        // vehicle changes hands is lost: tried again every 2 s until they sit in it.
        [_unit, _veh, _seat] spawn {
            params ["_unit", "_veh", "_seat"];
            _seat params [["_r", "cargo"], ["_idx", -1], ["_path", []]];
            for "_try" from 1 to 5 do {
                if (!alive _unit || {isNull _veh} || {vehicle _unit == _veh}) exitWith {};
                switch (true) do {
                    case (_r == "driver"): { _unit assignAsDriver _veh; _unit moveInDriver _veh };
                    case (_r == "cargo"): {
                        if (_idx >= 0) then { _unit assignAsCargoIndex [_veh, _idx]; _unit moveInCargo [_veh, _idx] } else { _unit assignAsCargo _veh; _unit moveInCargo _veh };
                    };
                    case (_path isNotEqualTo []): { _unit assignAsTurret [_veh, _path]; _unit moveInTurret [_veh, _path] };
                    case (_r == "gunner"): { _unit assignAsGunner _veh; _unit moveInGunner _veh };
                    case (_r == "commander"): { _unit assignAsCommander _veh; _unit moveInCommander _veh };
                    default { _unit moveInAny _veh };
                };
                sleep 2;
            };
            if (alive _unit && {!isNull _veh} && {vehicle _unit != _veh}) then {
                ["SYS_PLAYER - %1 could not be put back in %2 (%3)", name _unit, _veh, _r] call ALiVE_fnc_dump;
            };
        };
    }]
];

GVAR(HEALTH_DATA) = [
    ["damage",{damage  (_this select 0);}, {(_this select 0) setdamage (_this select 1);}],
    ["lifestate",{ lifestate  (_this select 0);}, {
        if (tolower(_this select 1) == "unconscious") then {
            (_this select 0) setUnconscious true;
        };
    }],
    ["head_hit",{(_this select 0) getVariable ["head_hit",0];}, {(_this select 0) setVariable ["head_hit",(_this select 1),true];}],
    ["body",{(_this select 0) getVariable ["body",0];}, {(_this select 0) setVariable ["body",(_this select 1),true];}],
    ["hands",{ (_this select 0) getVariable ["hands",0];}, {(_this select 0) setVariable ["hands",(_this select 1),true];}],
    ["legs",{(_this select 0) getVariable ["legs",0];}, {(_this select 0) setVariable ["legs",(_this select 1),true];}],
    ["fatigue",{ getFatigue (_this select 0);}, {(_this select 0) setFatigue (_this select 1);}],
    ["bleeding",{ getBleedingRemaining (_this select 0);}, {(_this select 0) setBleedingRemaining (_this select 1);}],
    ["oxygen",{ getOxygenRemaining (_this select 0);}, {(_this select 0) setOxygenRemaining (_this select 1);}],
    // ACE medical (wounds, bandages, stitches, fractures, blood, pain, medication, tourniquets), with ACE's own
    // save and restore, so a player comes back as hurt as they left (AshTray on Discord, 16 Oct). Last in the
    // list so it is applied after the plain damage above.
    ["aceMedical",{
        if (isNil "ace_medical_fnc_serializeState") then {""} else {[_this select 0] call ace_medical_fnc_serializeState};
    }, {
        private _state = _this select 1;
        if (!isNil "ace_medical_fnc_deserializeState" && {_state isEqualType ""} && {_state != ""}) then {
            [_this select 0, _state] call ace_medical_fnc_deserializeState;
        };
    }],
    // ACE thirst and hunger (0 to 100), kept on the player by ACE Field Rations, which sends them to the server
    // every few seconds; -1 when it is not loaded, and then nothing is put back (AshTray, #1132)
    ["aceThirst",{ (_this select 0) getVariable ["acex_field_rations_thirst", -1] }, {
        if ((_this select 1) isEqualType 0 && {(_this select 1) >= 0}) then { (_this select 0) setVariable ["acex_field_rations_thirst", _this select 1, true] };
    }],
    ["aceHunger",{ (_this select 0) getVariable ["acex_field_rations_hunger", -1] }, {
        if ((_this select 1) isEqualType 0 && {(_this select 1) >= 0}) then { (_this select 0) setVariable ["acex_field_rations_hunger", _this select 1, true] };
    }]
];

GVAR(LOADOUT_DATA) = [

    ["assignedItemMagazines", {
        // The magazine loaded in each assigned item (a designator's battery), read from
        // magazinesAmmoFull. Selecting each item to ask for its magazine raised it and put the
        // player back on their weapon's main muzzle, and gear is now read on every timed save.
        private ["_target","_magazines","_items"];
        _target = (_this select 0);
        _magazines = [];
        _items = assignedItems _target;
        {
            if ((_x select 2) && {(_x select 4) in _items}) then {
                _magazines set [count _magazines, _x select 0];
            };
        } forEach (magazinesAmmoFull _target);
        _magazines;},
     {
        removeBackpack (_this select 0);
        (_this select 0) addbackpack "B_Bergen_mcamo"; // as a place to put items temporarily
        {
            [(_this select 0), _x] call addItemToUniformOrVest;
        } foreach (_this select 1);
    }],
    ["primaryWeaponMagazine", { [(_this select 0), 1] call getWeaponmagazine;},
     { removeAllWeapons (_this select 0);
//         ["server",QMOD(sys_player),[[(_this select 0)],{removeAllWeapons (_this select 0);}]] call ALIVE_fnc_BUS; // RemoveAllWeapons is not global
         {
                (_this select 0) addMagazine _x;
         } foreach (_this select 1);
    }],
    ["primaryweapon", {primaryWeapon (_this select 0);}, {
        (_this select 0) addWeaponGlobal (_this select 1);
    }],
    ["primaryWeaponItems", {primaryWeaponItems (_this select 0);}, {
        private ["_target","_primw"];
        _target = _this select 0;
        {
            _target removePrimaryWeaponItem _x;
        } foreach (primaryWeaponItems _target);
        {
            if (_x !="" && !(_x in (primaryWeaponItems _target))) then {
                _target addPrimaryWeaponItem _x;
            };
        } foreach (_this select 1);
    }],
    ["handgunWeaponMagazine", { [(_this select 0), 2] call getWeaponmagazine;},
     {
         {
                (_this select 0) addMagazine _x;
         } foreach (_this select 1);
         //[0, {['post mags: %1', magazinesAmmoFull _this];},  (_this select 0)] call ALiVE_fnc_dump call CBA_fnc_globalExecute;
    }],
    ["handgunWeapon", {handgunWeapon (_this select 0);}, {
        (_this select 0) addWeaponGlobal (_this select 1);
    }],
    ["handgunItems", {handgunItems (_this select 0);}, {
        {
            (_this select 0) removeHandGunItem _x;
        } foreach (handgunItems (_this select 0));
        {
            if (_x !="" && !(_x in (handgunItems (_this select 0)))) then {
                (_this select 0) addHandGunItem _x;
            };
        } foreach (_this select 1);
    }],
    ["secondaryWeaponMagazine", { [(_this select 0), 4] call getWeaponmagazine;},
     {
         {
                (_this select 0) addMagazine _x;
         } foreach (_this select 1);
    }],
    ["secondaryWeapon", {secondaryWeapon (_this select 0);}, {
        if ((_this select 1) != "") then {
            (_this select 0) addWeaponGlobal (_this select 1);
        };
        removeBackpack (_this select 0);
    }],
    ["secondaryWeaponItems", {secondaryWeaponItems (_this select 0);}, {
        private ["_target","_primw"];
        _target = _this select 0;
        {
            if (_x !="" && !(_x in (secondaryWeaponItems _target))) then {
                _target addsecondaryWeaponItem _x;
            };
        } foreach (_this select 1);
    }],

    ["uniform", {uniform (_this select 0);}, {
        //if (uniform (_this select 0) != (_this select 1)) then {
                removeUniform (_this select 0);
                //[0, {['remove uniform: %1', uniform _this];},  (_this select 0)] call ALiVE_fnc_dump call CBA_fnc_globalExecute;

                if ((_this select 0) isUniformAllowed (_this select 1)) then {
                    (_this select 0) addUniform (_this select 1);
                } else {
                    (_this select 0) forceAddUniform (_this select 1);
                };
                // Check to see uniform state on client and server
                //[0, {['add uniform: %1', uniform _this];},  (_this select 0)] call ALiVE_fnc_dump call CBA_fnc_globalExecute;

                {
                    (_this select 0) removeItemFromUniform _x;
//                    ["server",QMOD(sys_player),[[(_this select 0), _x],{(_this select 0) removeItemFromUniform (_this select 1);}]] call ALIVE_fnc_BUS; // removeItemFromUniform is not global
                    //[0, {['uniformItems pre: %1', uniformItems _this];},  (_this select 0)] call ALiVE_fnc_dump call CBA_fnc_globalExecute;
                } foreach uniformItems (_this select 0);
        /*} else {

                [0, {['server no change uniform: %1', uniform _this];},  (_this select 0)] call ALiVE_fnc_dump call CBA_fnc_globalExecute;
                [0, {['server remove uniform items: %1', uniformItems _this];},  (_this select 0)] call ALiVE_fnc_dump call CBA_fnc_globalExecute;
        };*/
    }],

    ["uniformItems", {
        private ["_uniformItems"];
        _uniformItems = [];
        {

            if ( getnumber (configFile>>"CfgMagazines">>_x>>"count") == 1 || !isClass (configFile>>"CfgMagazines">>_x) ) then {
                TRACE_1("Uniform Item", _x);
                _uniformItems set [count _uniformItems, _x];
            };
        } foreach uniformItems (_this select 0);
        _uniformItems;
     }, {
        private ["_acreActive"];
        PLACEHOLDERCOUNT = 0;
        _acreActive = isClass(configFile >> "CfgPatches" >> "acre_main");
        {
            //[(_this select 0), _x] call addItemToUniformOrVest;
            if ((_acreActive) && {_x call acre_api_fnc_isRadio}) then
            {
                (_this select 0) addItemToUniform (_x call acre_api_fnc_getBaseRadio);
            }
            else
            {
                (_this select 0) addItemToUniform _x;
            };
           // (_this select 0) addItemToUniform _x;
//            ["server",QMOD(sys_player),[[(_this select 0), _x],{(_this select 0) addItemToUniform (_this select 1);}]] call ALIVE_fnc_BUS; // addItemToUniform is not global
        } foreach (_this select 1);
        //[0, {['uniformItems: %1', uniformItems _this];},  (_this select 0)] call ALiVE_fnc_dump call CBA_fnc_globalExecute;
    }],
    ["uniformMagazines", {
        private ["_uniformMags"];
        _uniformMags = [];
        _uniformMags = [(_this select 0), "uniform"] call getContainerMagazines;
        _uniformMags;
    },{
        {
            [(_this select 0), _x] call addItemToUniformOrVest;
        } foreach (_this select 1);
        //[0, {['uni mags: %1', magazinesAmmoFull _this];},  (_this select 0)] call ALiVE_fnc_dump call CBA_fnc_globalExecute;
        [(_this select 0),"uniform"] call fillContainer;
    }],
    ["vest", {vest (_this select 0);}, {
                removeVest (_this select 0);
                //[0, {['remove vest: %1', vest _this];},  (_this select 0)] call ALiVE_fnc_dump call CBA_fnc_globalExecute;

                (_this select 0) addVest (_this select 1);
                // Check to see vest state on client and server
                //[0, {['add vest: %1', vest _this];},  (_this select 0)] call ALiVE_fnc_dump call CBA_fnc_globalExecute;

                {
                    (_this select 0) removeItemFromVest _x;
//                    ["server",QMOD(sys_player),[[(_this select 0), _x],{(_this select 0) removeItemFromVest (_this select 1);}]] call ALIVE_fnc_BUS; // removeItemFromVest is not global
                } foreach vestItems (_this select 0);
    }],
    ["vestItems", {
        private ["_vestItems"];
        _vestItems = [];
        {
            if ( getnumber (configFile>>"CfgMagazines">>_x>>"count") == 1 || !isClass (configFile>>"CfgMagazines">>_x) ) then {
                TRACE_1("Vest Item", _x);
                _vestItems set [count _vestItems, _x];
            };
        } foreach vestItems (_this select 0);
        _vestItems;
    }, {
        private ["_acreActive"];
        _acreActive = isClass(configFile >> "CfgPatches" >> "acre_main");
        {
            if ((_acreActive) && {_x call acre_api_fnc_isRadio}) then
            {
                (_this select 0) addItemToVest (_x call acre_api_fnc_getBaseRadio);
            }
            else
            {
                (_this select 0) addItemToVest _x;
            };
            //(_this select 0) addItemToVest _x;
//            ["server",QMOD(sys_player),[[(_this select 0), _x],{(_this select 0) addItemToVest (_this select 1);}]] call ALIVE_fnc_BUS; // addItemToVest is not global
        } foreach (_this select 1);
        //[0, {['vestItems: %1', vestItems _this];},  (_this select 0)] call ALiVE_fnc_dump call CBA_fnc_globalExecute;
    }],
    ["vestMagazines", {
        private ["_vestMags"];
        _vestMags = [];
        _vestMags = [(_this select 0), "vest"] call getContainerMagazines;
        _vestMags;
    },{
        {
            [(_this select 0), _x] call addItemToUniformOrVest;
        } foreach (_this select 1);
        //[0, {['vest mags: %1', magazinesAmmoFull _this];},  (_this select 0)] call ALiVE_fnc_dump call CBA_fnc_globalExecute;
        [(_this select 0),"vest"] call fillContainer;
    }],
    ["backpack", {backpack (_this select 0);}, {
        removeBackpack (_this select 0);
        if ((_this select 1) != "") then {
            TRACE_1("Adding Backpack", (_this select 1));
            (_this select 0) addBackpack (_this select 1);
        };
    }],
    ["backpackCargo", {
        private ["_cargo","_backpacks"];
        _cargo = getbackpackcargo (unitbackpack (_this select 0));
        TRACE_1("",_cargo);
        _backpacks = [];
        {
            for "_i" from 1 to ((_cargo select 1) select _foreachindex) do {
                _backpacks set [count _backpacks, _x];
            };
        } foreach (_cargo select 0);
        _backpacks;
    },{
        private ["_acreActive","_target"];
        clearAllItemsFromBackpack (_this select 0);
        _acreActive = isClass(configFile >> "CfgPatches" >> "acre_main");
        _target = _this select 0;
        {
            private "_item";
            _item = _x;
            if(_item != "") then {
                if(getNumber(configFile>>"CfgVehicles">>_item>>"isbackpack")==1) then {
                    TRACE_2("adding item to backpack", _target, _item);
                    if ((_acreActive) && {_x call acre_api_fnc_isRadio}) then
                    {
                        (unitBackpack _target) addItemCargoGlobal [(_item call acre_api_fnc_getBaseRadio),1];
                    }
                    else
                    {
                        (unitBackpack _target) addBackpackCargoGlobal [_item,1];
                    };
                    //(unitBackpack _target) addBackpackCargoGlobal [_item,1];
                };
            };
        } foreach (_this select 1);
    }],
    ["backpackMagazines", {
        private ["_bpMags"];
        _bpMags = [];
        _bpMags = [(_this select 0), "Backpack"] call getContainerMagazines;
        _bpMags;
    },{
        {
            [(_this select 0), _x] call addItemToUniformOrVest;
        } foreach (_this select 1);
    }],
    ["backpackitems", {
        private ["_bp"];
        _bp = [];
        {
            if ( getnumber (configFile>>"CfgMagazines">>_x>>"count") == 1 || !isClass (configFile>>"CfgMagazines">>_x) ) then {
                    _bp set [count _bp, _x];
            };
        } foreach backpackitems (_this select 0);
        _bp;
    }, {
        private ["_target","_acreActive"];
        _target = _this select 0;
        _acreActive = isClass(configFile >> "CfgPatches" >> "acre_main");
        {
            private "_item";
            _item = _x;
            TRACE_2("adding item to backpack", _target, _item);
            if(_item != "") then {
                    if(isClass(configFile>>"CfgWeapons">>_item>>"WeaponSlotsInfo") && getNumber(configFile>>"CfgWeapons">>_item>>"showempty")==1) then {
                        (unitBackpack _target) addWeaponCargoGlobal [_item,1];
                    } else {
                        if ((_acreActive) && {_x call acre_api_fnc_isRadio}) then
                        {
                           (unitBackpack _target) addItemCargoGlobal [(_item call acre_api_fnc_getBaseRadio),1];
                        }
                        else
                        {
                            if (_item == "ItemRadio") then {
                                (unitBackpack _target) addItemCargoGlobal [_item,1];
                            } else {
                                _target addItem _item;
                            };
                        };
                            //_target addItem _item;
                        };
            };
        } foreach (_this select 1);
        // remove item placeholders from vest and uniform
        TRACE_2("Removing placeholder items", FILLER_ITEM, PLACEHOLDERCOUNT);
        for "_i" from 1 to PLACEHOLDERCOUNT do {
            _target removeItem FILLER_ITEM;
//            ["server",QMOD(sys_player),[[(_this select 0), "ItemWatch"],{(_this select 0) removeItem (_this select 1);}]] call ALIVE_fnc_BUS; // removeItem is not global
        };
    }],
    ["headgear", {
        private ["_data", "_headgear"];
        _data = headgear (_this select 0);
        _data;
    }, {
        removeHeadgear (_this select 0);
        (_this select 0) addHeadgear (_this select 1);
    }],
    ["assigneditems", {
        private ["_data", "_goggles", "_target"];
        _target = (_this select 0);
        _data = assignedItems _target;
        _goggles = goggles _target;
           if((_goggles != "") && !(_goggles in _data)) then {
            _data set [count _data, _goggles];
        };
        _data;
    }, {
        removeAllAssignedItems (_this select 0);
        removeGoggles (_this select 0);
        {
            // Straight into its slot. Added to the inventory first and then assigned, an item was lost when the
            // uniform, vest and backpack, filled just before, had no room left: a GPS, a radio (#1238).
            // Binoculars and designators (type 4096) are weapons; goggles have a slot of their own
            private _cfg = configFile >> "CfgWeapons" >> _x;
            if (isClass (configFile >> "CfgGlasses" >> _x)) then {
                (_this select 0) addGoggles _x;
            } else {
                if (isClass _cfg && {getNumber (_cfg >> "type") == 4096}) then {
                    (_this select 0) addWeaponGlobal _x;
                } else {
                    (_this select 0) linkItem _x;
                };
            };
        } foreach (_this select 1);
    }],
    ["weaponstate", {
        private ["_currentweapon","_currentmode","_isFlash","_isIR","_weapLow","_data"];
        if (typeof (vehicle (_this select 0)) == typeof (_this select 0)) then {
            _currentweapon = (weaponState (_this select 0)) select 1;
            _currentmode = (weaponState (_this select 0)) select 2;
            _isFlash = (_this select 0) isFlashlightOn _currentweapon;
            _isIR = (_this select 0) isIRLaserOn _currentweapon;
            _nvg = currentVisionMode (_this select 0);
            _weapLow = weaponLowered (_this select 0);
            _data = [_currentweapon, _currentmode, _isFlash, _isIR, _nvg, _weapLow];
        } else { // Player in vehicle
            _currentweapon = currentWeapon (_this select 0);
            _data = [_currentweapon];
        };
        _data;
    }, {

        TRACE_2("", typeof vehicle (_this select 0), typeof (_this select 0));
        if (typeof (vehicle (_this select 0)) == typeof (_this select 0)) then {
            private ["_ammo","_target","_weap"];
            _target = _this select 0;
            _weap = ((_this select 1) select 0);
            // Set weapon
            _target selectWeapon _weap;
            // Set firemode
            if (count (_this select 1) > 1) then {
                _ammo = _target ammo _weap;
                _target setAmmo [_weap, 0];
                (_this select 0) forceWeaponFire [_weap, (_this select 1) select 1];
                _target setAmmo [_weap, _ammo];
                // Set magazine?
                // (_this select 0) action ["SwitchMagazine", (_this select 0), (_this select 0), ((_this select 1) select 1)];
                // Set NVG
                if ( ((_this select 1) select 4) == 1 ) then {
                    (_this select 0) action ["nvGoggles", (_this select 0)];
                } else {
                    (_this select 0) action ["nvGogglesOff", (_this select 0)];
                };
                // Set Gun Light
                if ((_this select 1) select 2) then {
                    (_this select 0) action ["GunLightOn", (_this select 0)];
                };
                // Set IR Laser
                if ((_this select 1) select 3) then {
                    (_this select 0) action ["IRLaserOn", (_this select 0)];
                };
                // Lower Weapon
                if ((_this select 1) select 5) then {
                    (_this select 0) action ["WeaponOnBack", (_this select 0)];
                };
            };
        } else { // Player in vehicle
            (_this select 0) selectWeapon ((_this select 1) select 0);
        };
    }],
    // The shoulder insignia (#1228). The game keeps it on the uniform, which the loadout above replaced, so it is set
    // again once the uniform is on; the game's own function shows it to everyone. Older saves have none and are skipped
    ["insignia", {
        (_this select 0) call BIS_fnc_getUnitInsignia
    }, {
        params ["_unit", "_class"];
        if (isNil "_class" || {!(_class isEqualType "")} || {_class == ""}) exitWith {};
        [_unit, _class] call BIS_fnc_setUnitInsignia;
    }],
    // ACE Hearing: ear plugs in, and electronic hearing protection on (AshTray, #1186). ACE keeps both on the
    // unit, not in the inventory, so the gear above can't carry them. Restored the way ACE's own loadout
    // handler does it: the unit variables, then a volume update on the player's machine. Without ACE the
    // value is [false, false] and nothing changes; older saves have no value and are skipped.
    ["aceHearing", {
        [(_this select 0) getVariable ["ACE_hasEarPlugsIn", false], (_this select 0) getVariable ["ACE_hasEHP", false]]
    }, {
        params ["_unit", "_state"];
        if (isNil "_state" || {isNil "ace_hearing_fnc_updateHearingProtection"} || {!(_state isEqualTypeArray [true, true])}) exitWith {};
        _state params ["_plugs", "_ehp"];
        _unit setVariable ["ACE_hasEarPlugsIn", _plugs, true];
        _unit setVariable ["ACE_hasEHP", _ehp, true];
        // gear is restored on the player's own machine: ACE's protection level, then the volume, read the new state
        // (only with ACE's combat deafness on, as ACE itself runs them only then)
        if (local _unit && {_unit == player} && {missionNamespace getVariable ["ace_hearing_enableCombatDeafness", false]}) then {
            -1 call ace_hearing_fnc_updateHearingProtection;
            true call ace_hearing_fnc_updateVolume;
        };
    }]

];

GVAR(SCORE_DATA) = [
    ["score",{score  (_this select 0);},  {(_this select 0) addScore (_this select 1);}]
];
