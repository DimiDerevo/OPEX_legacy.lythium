/*
	Keeps the cost of an ambient group, site or object in the budget, and frees it at the end.
	The controller (fnc_ambientSpawnController.sqf) creates the entry.
	- destroyed: the entry closes after OPEX_ambient_cooldown
	- the players left the area: the entry closes at once

	[entry (HASHMAP), object (GROUP, OBJECT or POSITION), side of the units (SIDE, only for a position)] call Gemini_fnc_ambientWatch;
*/

params ["_entry", "_object", ["_side", OPEX_enemy_side1]];

_entry set ["state", "active"];

[_entry, _object, _side] spawn {
	params ["_entry", "_object", "_side"];
	private _pos = switch (true) do {
		case (_object isEqualType grpNull)	: {getPosATL (leader _object)};
		case (_object isEqualType objNull)	: {getPosATL _object};
		default								  {_object};
	};
	private _destroyed = false;
	private _left = false;

	waitUntil {
		sleep 5;
		switch (true) do {
			case (_object isEqualType grpNull) : {
				private _alive = (units _object) select {alive _x};
				_destroyed = _alive isEqualTo [];
				if (!_destroyed) then {_pos = getPosATL (_alive select 0)};
			};
			case (_object isEqualType objNull) : {
				_destroyed = !alive _object;
				if (!_destroyed) then {_pos = getPosATL _object};
			};
			default {
				// a site: wait until its spawn script is done, then look for living units
				_destroyed = (scriptDone (_entry getOrDefault ["handle", scriptNull])) && {!([_pos, [_side], 200] call Gemini_fnc_areEnemiesNearby)};
			};
		};
		// aircraft fly far from the players, so only their end counts
		if (!((_object isEqualType objNull) && {_object isKindOf "Air"})) then {
			_left = !([_pos] call Gemini_fnc_isPlayerNearby);
		};
		_destroyed || _left
	};

	// the cleaning script can delete the units of a group that the players left: this is no kill
	if (_destroyed && {!([_pos, OPEX_spawnDistanceMaxi] call Gemini_fnc_isPlayerNearby)}) then {_left = true};

	_entry set ["closeAt", [time + OPEX_ambient_cooldown, time] select _left];
	_entry set ["state", "closing"];
};
