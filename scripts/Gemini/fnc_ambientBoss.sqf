/*
	Spawns one strong enemy near a random player (server only).
	[entry (HASHMAP), type (STRING, optional)] spawn Gemini_fnc_ambientBoss;
	Types: "humvee", "armored", "manpads", "mortar", "aaGun"
*/

params ["_entry", ["_type", "", [""]]];

if (OPEX_playingPlayers isEqualTo []) exitWith {};
if (_type == "") then {_type = selectRandomWeighted OPEX_ambient_bossTypes};
private _player = selectRandom OPEX_playingPlayers;
private _radius = [OPEX_spawnDistanceMini, OPEX_spawnDistanceMaxi * 0.9];
private _squad = grpNull;

switch (_type) do {
	case "humvee" : {
		_squad = [OPEX_enemy_side1, ["motorized"], 4, _player, _radius, "patrol", _player, OPEX_enemy_AIskill, 100, "distance", true, OPEX_enemy_bossCars] call Gemini_fnc_spawnSquad;
	};
	case "armored" : {
		_squad = [OPEX_enemy_side1, ["armored"], 8, _player, _radius, "patrol", _player, OPEX_enemy_AIskill, 100, "distance", true] call Gemini_fnc_spawnSquad;
	};
	case "manpads" : {
		_squad = [OPEX_enemy_side1, ["infantry"], 2, _player, _radius, "patrol", _player, OPEX_enemy_AIskill, 100, "distance", true] call Gemini_fnc_spawnSquad;
		if (!isNil "_squad" && {!isNull _squad}) then {
			[OPEX_enemy_side1, _squad, [OPEX_enemy_AA], (leader _squad) getPos [5, random 360], OPEX_enemy_AIskill, false, "distance"] call Gemini_fnc_createUnit;
		};
	};
	default {
		// mortar or AA gun
		private _pos = ["land_isolated", _player, _radius select 0, _radius select 1, 10] call Gemini_fnc_findPos;
		if (_pos isEqualTo [0,0,0]) exitWith {};
		if ([_pos, [west], 300] call Gemini_fnc_areEnemiesNearby) exitWith {};
		private _isMortar = _type == "mortar";
		private _composition = ["compositions\aa_360.sqf", "compositions\mortar_360.sqf"] select _isMortar;
		private _statics = [OPEX_enemy_AAstatics, OPEX_enemy_mortarStatics] select _isMortar;
		[_pos, random 360, [OPEX_enemy_side1] call (compile (preprocessFileLineNumbers _composition))] call BIS_fnc_ObjectsMapper;
		{
			_x setVectorUp (surfaceNormal (position _x));
			_x setPosATL [(getPos _x select 0), (getPos _x select 1), 0];
			[_x] call Gemini_fnc_setLifeTime;
		} forEach ((nearestObjects [_pos, ["all"], 10]) select {!(_x isKindOf "CAManBase")});

		_squad = [OPEX_enemy_side1, ["infantry"], 4, _pos, [2, 10], "talk", [], OPEX_enemy_AIskill, 100] call Gemini_fnc_spawnSquad;
		if (isNil "_squad" || {isNull _squad}) exitWith {};
		private _guns = (nearestObjects [_pos, ["StaticWeapon"], 10]) select {(typeOf _x) in _statics};
		if (_guns isNotEqualTo []) then {
			private _gun = _guns select 0;
			private _gunner = (units _squad) select ((count units _squad) - 1);
			_gunner assignAsGunner _gun;
			_gunner moveInGunner _gun;
			[_gun, OPEX_enemy_side1, 25] spawn Gemini_fnc_boardVehicleIfDanger; // replaces a killed gunner
		};
	};
};

if (isNil "_squad" || {isNull _squad}) exitWith {};

{
	_x setSkill ["aimingAccuracy", random OPEX_enemy_skillAccuracyElite];
} forEach (units _squad);
[_entry, _squad] call Gemini_fnc_ambientWatch;

// GENERAL WARNING (WITHOUT A POSITION)
{["Base", "STR_radio_hostileMovements"] remoteExec ["Gemini_fnc_commandChat", _x]} forEach OPEX_playingPlayers;

// DEBUGGING
if (OPEX_debug) then {
	systemChat format ["AMBIENT BOSS READY ! (%1)", _type];
	diag_log text format ["[AMBIENT] boss %1 at %2, %3 units", _type, getPosATL (leader _squad), count units _squad];
	[[format ["OPEX_debugMarker_ambient_%1", random 100000], getPosATL (leader _squad), "ICON", "mil_warning", [0.8, 0.8], 0, "Solid", "ColorRed", 1, "BOSS: " + _type], "zeus", "distance", _squad] spawn Gemini_fnc_createMarker2;
};
