#include "\x\alive\addons\x_lib\script_component.hpp"
SCRIPT(configGetRandomGroup);

/* ----------------------------------------------------------------------------
Function: ALIVE_fnc_configGetRandomGroup

Description:
Get a group from the config files by group name

Parameters:
String - type Infantry,Motorized,Mechanized,Armored,Air
String - faction
String - side East,West,Guer,Civ

Returns:
String group name

Examples:
(begin example)
// get random group config group
_result = ["Infantry","OPF_F"] call ALIVE_fnc_configGetRandomGroup;
(end)

See Also:

Author:
ARJay
Jman
---------------------------------------------------------------------------- */

private ["_factionConfig","_factionSide","_typeConfig","_groups","_class","_countUnits", "_unit","_group","_groupName","_customMappings","_groupFactionTypes","_customGroup","_mappedType"];

params [
    ["_type","Infantry"],
    ["_faction","OPF_F"],
    ["_side","EAST"]
];

// the faction as asked for: a mapping below swaps _faction for the faction whose groups it borrows
private _askedFaction = _faction;

// ["Side: %1 Type: %2 Faction: %3",_side,_type,_faction] call ALIVE_fnc_dump;

_customGroup = false;

if(!isNil "ALIVE_factionCustomMappings") then {
    if(_faction in (ALIVE_factionCustomMappings select 1)) then {
        _customMappings = [ALIVE_factionCustomMappings, _faction] call ALIVE_fnc_hashGet;
        // _customMappings call ALIVE_fnc_inspectHash;
        _side = [_customMappings, "GroupSideName"] call ALIVE_fnc_hashGet;
        //_faction = [_customMappings, "FactionName"] call ALIVE_fnc_hashGet;
        _faction = [_customMappings, "GroupFactionName"] call ALIVE_fnc_hashGet;
        _groupFactionTypes = [_customMappings, "GroupFactionTypes"] call ALIVE_fnc_hashGet;
        _mappedType = [_groupFactionTypes, _type] call ALIVE_fnc_hashGet;


        if!(isNil "_mappedType") then {
            _type = _mappedType;
        };

        if("Groups" in (_customMappings select 1)) then {

            _groups = [_customMappings, "Groups"] call ALIVE_fnc_hashGet;

            //["Groups: %1",_groups] call ALIVE_fnc_dump;

            if (count (_groups select 1) > 0) then {

                if(_type in (_groups select 1)) then {

                    _groups = [_groups, _type] call ALIVE_fnc_hashGet;

                    if(count _groups > 0) then {
                        // Blacklisted groups are left out of the draw, as the config path below
                        // does. Left in, placement subtracted them after the draw and those
                        // objectives were simply a group short for compiled and RHS-style
                        // factions (F260); now another group of the type is drawn instead.
                        private _allowed = if (isNil "ALiVE_PLACEMENT_GROUPBLACKLIST") then { _groups } else { _groups - ALiVE_PLACEMENT_GROUPBLACKLIST };
                        _groupName = if (count _allowed > 0) then { selectRandom _allowed } else { "FALSE" };
                    }else{
                        // The category is listed for this faction but holds nothing, so
                        // nothing can be picked and the config path below is skipped.
                        // Both sibling branches say so; this one used to fail in silence,
                        // which is why an empty category could quietly stop a faction
                        // fielding anything and take a live regression to track down.
                        ["Warning Side: %1 Faction: %3 lists %2 but has no groups in it, so nothing will spawn for that category",_side,_type,_faction] call ALIVE_fnc_dump;
                        _groupName = "FALSE";
                    };

                    _customGroup = true;

                } else {
                    // A compiled faction only lists the categories its templates
                    // actually captured, so every other category arriving here is the
                    // designed hand-off to the faction's own config, not a fault. Left
                    // unguarded it warns on every lookup for every untouched category
                    // and reads as though the faction were broken.
                    if !([_customMappings, "CompiledFaction", false] call ALIVE_fnc_hashGet) then {
                        ["Warning Side: %1 Faction: %3 could not find a %2 group",_side,_type,_faction] call ALIVE_fnc_dump;
                    };
                    _factionConfig = _faction call ALiVE_fnc_configGetFactionClass;

                    _factionSide = getNumber(_factionConfig >> "side");
                    _side = _factionSide call ALIVE_fnc_sideNumberToText;
                };
            } else {
                ["Warning Side: %1 Faction: %3 maybe incorrectly configured for (Group Type: %2)",_side,_type,_faction] call ALiVE_fnc_dump;
                _factionConfig = _faction call ALiVE_fnc_configGetFactionClass;

                _factionSide = getNumber(_factionConfig >> "side");
                _side = _factionSide call ALIVE_fnc_sideNumberToText;
            };
        };
    }else{
        _factionConfig = _faction call ALiVE_fnc_configGetFactionClass;

        _factionSide = getNumber(_factionConfig >> "side");
        _side = _factionSide call ALIVE_fnc_sideNumberToText;
    };
}else{
    _factionConfig = _faction call ALiVE_fnc_configGetFactionClass;

    _factionSide = getNumber(_factionConfig >> "side");
    _side = _factionSide call ALIVE_fnc_sideNumberToText;
};

if(_side == "GUER") then {
    _side = "INDEP";
};

// If someone accidentally defined mappings as groups revert back to basics
if(typename _type == "ARRAY") then {
    _type = _this select 0;
};

// ["Side: %1 Type: %2 Faction: %3",_side,_type,_faction] call ALIVE_fnc_dump;

if!(_customGroup) then {

    _typeConfig = (_faction call ALiVE_fnc_configGetFactionGroups) >> _type;

    _groups = [];

    // Groups that are never picked at random but are still offered in Player Resupply
    private _neverRandom = missionNamespace getVariable ["ALiVE_PLACEMENT_RANDOMGROUPBLACKLIST", []];

    // ["Config: %1",_typeConfig] call ALIVE_fnc_dump;

    for "_i" from 0 to count _typeConfig -1 do {
        _class = _typeConfig select _i;

        if (isClass _class && !((configName _class) in ALiVE_PLACEMENT_GROUPBLACKLIST) && {!((configName _class) in _neverRandom)}) then {

            _countUnits = 0;
            for "_y" from 0 to count _class -1 do {
                _unit = _class select _y;

                if (isClass _unit) then {
                    _countUnits = _countUnits + 1;
                };
            };

            if(_countUnits > 0) then {
                _groups pushback _class;
            };
        };
    };


		_groupName = "";


	  if (isNil "_mappedType") then { 
	  	_mappedType = [];
	  };
	  
	  if ((typeName _mappedType) == "STRING") then {
			 _groupName = _mappedType; 
		};
		
		if (count _groups == 0 && count _mappedType == 1) then {
			_groupName = [_mappedType] call ALiVE_fnc_toString; 
		};


		if(count _groups > 0) then {
		 // A faction that declares rarity = 1 under CfgALiVEFactions has its groups drawn by their
		 // rarityGroup (0.05 to 1, half when unset), so a rare group turns up rarely; every other
		 // faction is drawn evenly, as always.
		 private _weighted = !isNil "ALiVE_factionConfigDeclared" && {_askedFaction isEqualType ""}
		 	&& {((ALiVE_factionConfigDeclared getOrDefault [toLower _askedFaction, createHashMap]) getOrDefault ["rarity", false])};
		 _group = if (_weighted) then {
		 	_groups selectRandomWeighted (_groups apply { if (isNumber (_x >> "rarityGroup")) then { (getNumber (_x >> "rarityGroup")) max 0.05 min 1 } else { 0.5 } })
		 } else {
		 	_groups select floor(random count _groups)
		 };
		 _groupName = configName _group;

		 // A name this faction also uses in another category goes out as category>name, so
		 // the group spawned is the one drawn and not its namesake (#79).
		 if (isNil "ALiVE_groupConfigDuplicates") then { [] call ALIVE_fnc_groupGenerateConfigData };
		 if (ALiVE_groupConfigDuplicates getOrDefault [format ["%1_%2", _faction, _groupName], false]) then {
		 	_groupName = format ["%1>%2", configName _typeConfig, _groupName];
		 };
		};

		if (_groupName == "") then { 
		 _groupName = "FALSE";  
		};  
     
    if (_groupName != "FALSE" && ALiVE_SYS_PROFILE_DEBUG_ON) then {
     ["ALIVE_fnc_configGetRandomGroup -  _groupName: %1", _groupName] call ALIVE_fnc_dump;
    };

};

_groupName