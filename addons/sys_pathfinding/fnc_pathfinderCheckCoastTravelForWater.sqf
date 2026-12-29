
    params ["_sectorAPos","_sectorBPos"];
    private _waterTravel = false;
    private _dist = _sectorAPos distance _sectorBPos;
    // 1 at least: both places can be the same, which would divide by zero
    private _inc = (ceil(_dist / 15)) max 1;
    private _stepDistance = _dist / _inc;
    private _waterDistance = 0;
    private _seaLevel = missionNamespace getVariable ["ALiVE_pathfinding_seaLevel", 0];
    private _a = ((_sectorBPos select 0) - (_sectorAPos select 0)) / _inc;
    private _b = ((_sectorBPos select 1) - (_sectorAPos select 1)) / _inc;

    for "_i" from 0 to _inc do {
        if (getTerrainHeightASL [(_sectorAPos select 0) + (_a*_i),(_sectorAPos select 1) + (_b*_i)] < _seaLevel) then {
            _waterTravel = true;
            // Accumulate the WATER SPAN in metres - each underwater sample covers
            // one step of ~_dist/_inc m (~15 m). (Was "+ _inc", the step COUNT not
            // a length, which made _waterDistance far too small at subsector scale
            // and defeated the "_waterDistance < 100" ford limit - letting land
            // units cross wide open water.)
            _waterDistance = _waterDistance + _stepDistance;
        };

    };
    
    [_waterTravel,_waterDistance];
