params ["_side","_support","_callsign"];

switch (_support) do
{
    // ground transport (#690): its order loop stops and it isn't replaced; off every side's list
    case "GROUND" :
    {
        private _list = ["Ground", _side] call NEO_fnc_csList;
        private _entry = _list param [_list findIf { (_x select 2) == _callsign }, []];
        if (_entry isEqualTo []) exitWith { if (["remove", ["GROUND", _side, _callsign]] call NEO_fnc_csWaiting) exitWith {}; ["Support with callsign %1 not found in Ground transport units", _callsign] call ALiVE_fnc_Dump };
        _entry params ["_vehicle", "_group"];
        // stop its order loop first: deleting the vehicle would otherwise end it as a loss and respawn it.
        // The handle is kept on the vehicle (server-side): the broadcast list can't carry one.
        private _brain = _vehicle getVariable ["NEO_groundBrain", scriptNull];
        if (_brain isEqualType scriptNull && {!isNull _brain}) then { terminate _brain };
        _vehicle setVariable ["NEO_groundRemoved", true, true];
        _vehicle setVariable ["NEO_radioGroundRun", -1, true];
        { ["Ground", _x, "drop", _vehicle] call NEO_fnc_csListChange } forEach [WEST, EAST, RESISTANCE, CIVILIAN];
        { if (!isPlayer _x) then { deleteVehicle _x } } forEach (crew _vehicle);
        deleteVehicle _vehicle;
        _group call ALiVE_fnc_DeleteGroupRemote;
    };

    case "TRANSPORT" :
    {
        private _transportArray = ["Trasport", _side] call NEO_fnc_csList;
        private _index = _transportArray findif { (_x select 2) == _callsign };

        if (_index != -1) then
        {
            private _transportToRemove = _transportArray select _index;
            _transportToRemove params ["_vehicle","_group","_callsign","_fsm"];

            _fsm setFSMVariable ["_removeFSM", true];
            { ["Trasport", _x, "drop", _vehicle] call NEO_fnc_csListChange } forEach [WEST, EAST, RESISTANCE, CIVILIAN];

            {
                if (!isPlayer _x) then {
                    deletevehicle _x;
                }
            } forEach (crew _vehicle);

            deleteVehicle _vehicle;
            _group call ALiVE_fnc_DeleteGroupRemote;
        }
        else
        {
            // lost already and waiting for its replacement: that one doesn't come any more
            if !(["remove", ["TRANS", _side, _callsign]] call NEO_fnc_csWaiting) then {
                ["Support with callsign %1 not found in Transport units", _callsign] call ALiVE_fnc_Dump;
            };
        };
    };

    case "CAS" :
    {
        private _casArray = ["Cas", _side] call NEO_fnc_csList;
        private _index = _casArray findIf { (_x select 2) == _callsign };

        if (_index != -1) then
        {
            private _casToRemove = _casArray select _index;
            _casToRemove params ["_vehicle","_group","_callsign","_fsm"];

            _fsm setFSMVariable ["_removeFSM", true];
            { ["Cas", _x, "drop", _vehicle] call NEO_fnc_csListChange } forEach [WEST, EAST, RESISTANCE, CIVILIAN];

            {
                if (!isPlayer _x) then {
                    deletevehicle _x;
                };
            } forEach (crew _vehicle);

            deleteVehicle _vehicle;
            _group call ALiVE_fnc_DeleteGroupRemote;
        }
        else
        {
            // lost already and waiting for its replacement: that one doesn't come any more
            if !(["remove", ["CAS", _side, _callsign]] call NEO_fnc_csWaiting) then {
                ["Support with callsign %1 not found in Cas units", _callsign] call ALiVE_fnc_Dump;
            };
        };
    };

    case "ARTY" :
    {
        private _artyArray = ["Arty", _side] call NEO_fnc_csList;
        private _index = _artyArray findIf { (_x select 2) == _callsign };

        if (_index != -1) then
        {
            private _artyToRemove = _artyArray select _index;
            _artyToRemove params ["_leader","_group","_callsign","_units","_roundAvailable","_fsm"];

            _fsm setFSMVariable ["_removeFSM", true];
            { ["Arty", _x, "drop", _group] call NEO_fnc_csListChange } forEach [WEST, EAST, RESISTANCE, CIVILIAN];

            deleteVehicle _leader;

            { deletevehicle _x } forEach (units _group);
            _group call ALiVE_fnc_DeleteGroupRemote;

            { deleteVehicle _x } forEach _units;
        }
        else
        {
            // lost already and waiting for its replacement: that one doesn't come any more
            if !(["remove", ["ARTY", _side, _callsign]] call NEO_fnc_csWaiting) then {
                ["Support with callsign %1 not found in Arty units", _callsign] call ALiVE_fnc_Dump;
            };
        };
    };
};