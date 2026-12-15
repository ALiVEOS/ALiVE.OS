// Only the server builds deltas between completed publications.
if (!isServer || {isRemoteExecuted && {remoteExecutedOwner != 2}}) exitWith { [] };

// The publication sequence advances independently of the internal OPCOM revision.
params ["_previousPublication", "_currentPublication"];
_previousPublication params ["_baseSequence", "", "_previousTerritory", "_previousCommanderRows"];
_currentPublication params ["_targetSequence", "_opcomRevision", "_currentTerritory", "_currentCommanderRows"];

// Each changed vector uses one splice [start index, removal count, replacement values].
// An empty splice keeps the previous vector. Compare whole slices in native code.
private _buildSplice = {
    params ["_previousValues", "_currentValues"];
    if (_previousValues isEqualTo _currentValues) exitWith { [] };

    // Find the longest matching prefix by halving the remaining search range.
    private _shorterLength = (count _previousValues) min (count _currentValues);
    private _prefixLength = 0;
    private _searchLength = _shorterLength;

    while {_searchLength > 0} do {
        private _probeLength = ceil (_searchLength / 2);
        if ((_previousValues select [_prefixLength, _probeLength]) isEqualTo
            (_currentValues select [_prefixLength, _probeLength])) then {
            _prefixLength = _prefixLength + _probeLength;
            _searchLength = _searchLength - _probeLength;
        } else {
            _searchLength = _probeLength - 1
        };
    };

    // Search from the end without overlapping the prefix, even for a pure insertion or deletion.
    private _suffixLength = 0;
    _searchLength = _shorterLength - _prefixLength;

    while {_searchLength > 0} do {
        private _probeLength = ceil (_searchLength / 2);
        private _candidateSuffixLength = _suffixLength + _probeLength;
        if ((_previousValues select [count _previousValues - _candidateSuffixLength, _probeLength]) isEqualTo
            (_currentValues select [count _currentValues - _candidateSuffixLength, _probeLength])) then {
            _suffixLength = _candidateSuffixLength;
            _searchLength = _searchLength - _probeLength;
        } else {
            _searchLength = _probeLength - 1
        };
    };

    [
        _prefixLength,
        count _previousValues - _prefixLength - _suffixLength,
        _currentValues select [_prefixLength, count _currentValues - _prefixLength - _suffixLength]
    ]
};

// An empty edge patch keeps all sides. A wrapped list replaces the side order,
// so omitted sides disappear and [[]] clears every side.
private _edgePatch = [];
private _previousEdges = _previousTerritory select 4;

if (_previousEdges isNotEqualTo (_currentTerritory select 4)) then {
    private _sidePatches = [];
    {
        _x params ["_side", "_currentCoordinates"];
        private _previousSideIndex = _previousEdges findIf { (_x select 0) == _side };
        private _previousCoordinates = if (_previousSideIndex < 0) then {
            []
        } else {
            _previousEdges select _previousSideIndex select 1
        };

        _sidePatches pushBack [_side, [_previousCoordinates, _currentCoordinates] call _buildSplice];
    } forEach (_currentTerritory select 4);

    _edgePatch = [_sidePatches];
};

// The payload carries timestamp and cell size, then changes to ownership runs,
// attack arrows, edge coordinates and commander rows, in decoder order.
[_baseSequence, _targetSequence, _opcomRevision, [
    _currentTerritory select 0,
    _currentTerritory select 1,
    [_previousTerritory select 2, _currentTerritory select 2] call _buildSplice,
    [_previousTerritory select 3, _currentTerritory select 3] call _buildSplice,
    _edgePatch,
    [_previousCommanderRows, _currentCommanderRows] call _buildSplice
]]
