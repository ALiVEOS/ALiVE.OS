/*
    utah_fnc_hint (every machine with a player): a mission hint, also put in the chat log so it is not missed.
    Called by the server: [text] remoteExec ["utah_fnc_hint", 0]

    Author: Jman
*/
params [["_text", "", [""]]];
if (!hasInterface || {_text == ""}) exitWith {};
hint _text;
systemChat _text;
