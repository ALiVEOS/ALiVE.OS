// Only the server (owner 2) may send live packets to a graphical client.
// Joining clients request a current snapshot instead of replaying old messages.
if (isServer
    || {!hasInterface}
    || {!isRemoteExecuted}
    || {remoteExecutedOwner != 2}
    || {isRemoteExecutedJIP}
) exitWith {};

if (isNil "ALiVE_c2istar_fnc_checkFront" || {isNil "ALiVE_c2istar_fnc_drawFront"}) exitWith {};

// Publication sequences order the packets. The OPCOM revision identifies the source data.
params ["_baseSequence", "_targetSequence", "_opcomRevision", "_payload"];
private _pendingPackets = ALiVE_c2istar_frontInbox;
private _lastAcceptedSequence = ALiVE_c2istar_frontTail;

// The applied sequence can lag behind packets already accepted into the queue.
if (_targetSequence <= (ALiVE_c2istar_frontPublication param [0, 0])) exitWith {};

if (_baseSequence == 0) then {
    // Base zero carries [territory, commander rows]. A full snapshot can replace
    // the queue even when it targets the same sequence as the last queued delta.
    if (_targetSequence < _lastAcceptedSequence) exitWith {};

    // Advancing the epoch cancels any partial decode or render of the old state.
    ALiVE_c2istar_frontEpoch = ALiVE_c2istar_frontEpoch + 1;
    ALiVE_c2istar_frontInbox = [_this];
    ALiVE_c2istar_frontTail = _targetSequence;
    call ALiVE_c2istar_fnc_drawFront;
} else {
    if (_targetSequence <= _lastAcceptedSequence) exitWith {};

    // Only contiguous deltas can extend the queue. Probe for recovery on gaps or overflow.
    if (_baseSequence != _lastAcceptedSequence
        || {_targetSequence != _lastAcceptedSequence + 1}
        || {count _pendingPackets >= 4}
    ) exitWith {
        call ALiVE_c2istar_fnc_checkFront;
    };

    _pendingPackets pushBack _this;
    ALiVE_c2istar_frontTail = _targetSequence;
    call ALiVE_c2istar_fnc_drawFront;
};
