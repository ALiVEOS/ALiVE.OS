/* 
* Filename:
* initServer.sqf
*
* Description:
* Executed only on server when mission is started.
* 
* Creation date: 05/04/2021
* 
* */
// ====================================================================================
["Initialize", [true]] call BIS_fnc_dynamicGroups;
	
if (isDedicated) then  { 
	disableRemoteSensors true; 
};

[] spawn {
     while {true} do {
          {
               if (!isNull (getAssignedCuratorUnit _x)) then {
                    _x addCuratorEditableObjects [allUnits + vehicles,true];
               };
          } count allCurators;
          sleep 10;
     };
};

// Returns array of dates for given year when moon is at its fullest
fnc_fullMoonDates =
{
	private _year = param [0, 2035];
	private ["_date", "_phase", "_fullMoonDate"];
	private _fullMoonPhase = 1;
	private _waxing = false;
	private _fullMoonDates = [];
	for "_i" from dateToNumber [_year, 1, 1, 0, 0] to dateToNumber [_year, 12, 31, 23, 59] step 1 / 365 do
	{
		_date = numberToDate [_year, _i];
		_phase = moonPhase _date;

		call
		{
			if (_phase > _fullMoonPhase) exitWith
			{
				_waxing = true;
				_fullMoonDate = _date;
			};

			if (_waxing) exitWith
			{
				_waxing = false;
				_fullMoonDates pushBack _fullMoonDate;
			};
		};

		_fullMoonPhase = _phase;
	};

	_fullMoonDates;
}; 	

// A random full moon date in 1944 at 08:00, for a fresh campaign only. With Save Mission Time on, ALiVE has restored the
// saved date before this runs, and setting a new one here threw it away at every restart. The Daytime
// parameter has set its own hour over it by now (06:00 unless an admin picks another), so the saved one is set again
private _savedDate = if (isNil "ALiVE_sys_data_mission_data") then { [] } else {
    [ALiVE_sys_data_mission_data, "date", []] call CBA_fnc_hashGet
};
if (_savedDate isEqualType [] && {count _savedDate == 5}) then {
    setDate _savedDate;
} else {
    setDate selectRandom (1944 call fnc_fullMoonDates);
    skipTime 8;
};
0 setOvercast 0.1;  
0 setRain 0;  
0 setfog 0.01; 
forceWeatherChange;

SPE_IFS_CASAvailability_Side = [east, west, independent];
publicVariable "SPE_IFS_CASAvailability_Side";

[] spawn {
    waitUntil {!isNil "ALiVE_REQUIRE_INITIALISED" && time > 120};
    ALiVE_Helper_opcomEventListener = compile preprocessFileLineNumbers "Scripts\opcomEventListener.sqf";
    opcomEventListener = [nil,"create", ["ALiVE_Helper_opcomEventListener"]] call ALiVE_Helper_opcomEventListener;
};

["someId", "onPlayerConnected", {
	if (({isPlayer _x} count playableUnits) > 0 || OPCOM_TOGGLE) then { ["ALIVE_MIL_OPCOM"] call ALiVE_fnc_unPauseModule; OPCOM_TOGGLE = false; };
}] call BIS_fnc_addStackedEventHandler;
 
["someId", "onPlayerDisconnected", {
	if ( ({isPlayer _x} count playableUnits) == 0 ) then { ["ALIVE_MIL_OPCOM"] call ALiVE_fnc_pauseModule; OPCOM_TOGGLE = true; };
}] call BIS_fnc_addStackedEventHandler;