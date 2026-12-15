// The engine supplies the requesting client owner. The only client input is
// its last applied publication sequence, with zero for a missing baseline.
if (!isServer
    || {!isRemoteExecuted}
    || {isRemoteExecutedJIP}
    || {remoteExecutedOwner <= 2}
) exitWith {};

if !(_this isEqualType [] && {count _this == 1} && {(_this select 0) isEqualType 0}) exitWith {};

private _clientAppliedSequence = _this select 0;
if (!finite _clientAppliedSequence
    || {_clientAppliedSequence < 0}
    || {_clientAppliedSequence != floor _clientAppliedSequence}
) exitWith {};

// Serve only the last complete publication. A probe never triggers a build.
private _latestPublication = localNamespace getVariable ["ALiVE_frontMapPublished", []];
if (_latestPublication isEqualTo [] || {_clientAppliedSequence >= (_latestPublication select 0)}) exitWith {};

// Reserve the five-second cooldown before scanning players for this owner.
private _requestingOwnerId = remoteExecutedOwner;
private _nextSyncTimeByOwner = localNamespace getVariable ["ALiVE_frontMapSyncLimits", createHashMap];
private _nowSeconds = diag_tickTime;
if (_nowSeconds < (_nextSyncTimeByOwner getOrDefault [_requestingOwnerId, -1])) exitWith {};

_nextSyncTimeByOwner set [_requestingOwnerId, _nowSeconds + 5];
localNamespace setVariable ["ALiVE_frontMapSyncLimits", _nextSyncTimeByOwner];

if ((allPlayers findIf {
    owner _x == _requestingOwnerId && {isPlayer _x} && {!(_x isKindOf "HeadlessClient_F")}
}) < 0) exitWith {};

// A zero base sequence tells this client to replace its state with the full snapshot.
_latestPublication params ["_targetSequence", "_opcomRevision", "_territory", "_commanderRows"];
[0, _targetSequence, _opcomRevision, [_territory, _commanderRows]] remoteExecCall ["ALiVE_fnc_frontMapReceive", _requestingOwnerId];
