/*
	Spawns ambient groups and sites near the players (server only).
	All values are in settings\ambient\default.sqf.

	Each group or site is an entry (HASHMAP) in OPEX_ambientEntries: side ("enemy" / "friend"), type, cost, handle, state, closeAt.
	States: "spawning" -> "active" (set by Gemini_fnc_ambientWatch) -> "closing" (cost stays until closeAt)
	A spawn script that ends in the state "spawning" found no position. The controller removes this entry.
*/

if (!isServer) exitWith {};
waitUntil {!isNil "OPEX_params_ready"}; waitUntil {OPEX_params_ready};
waitUntil {!isNil "OPEX_playingPlayers"};
waitUntil {!isNil "OPEX_spawnDistanceMaxi"};
waitUntil {!isNil "OPEX_validBuildings"};
waitUntil {!isNil "OPEX_assignedTask"};

[] call Gemini_fnc_ambientEnemyIEDsInit;
OPEX_ambientSpawnHandlerLoop = true;
OPEX_ambientEntries = [];
DD_playingPlayersTest = 0; // more than 0: use this number in place of the real player count
DD_disableAmbientSpawnRed = false;
DD_disableAmbientSpawnBlue = false;

private _nextAttempt = 0;
private _taskActive = false;
private _bossAt = -1; // -1: no boss for this task

while {true} do {
	sleep 5;

	// REMOVING CLOSED AND FAILED ENTRIES
	private _failed = OPEX_ambientEntries select {((_x get "state") == "spawning") && {scriptDone (_x get "handle")}};
	if (_failed isNotEqualTo []) then {
		_nextAttempt = _nextAttempt min (time + OPEX_ambient_retryInterval);
		{_x set ["state", "failed"]} forEach _failed;
		if ((_failed findIf {(_x get "type") == "Boss"}) != -1) then {_bossAt = time + 60}; // the boss found no position: trying again
	};
	OPEX_ambientEntries = OPEX_ambientEntries select {((_x get "state") != "failed") && {!(((_x get "state") == "closing") && {time >= (_x get "closeAt")})}};

	// ONE CHANCE FOR A BOSS IN EACH TASK
	if (OPEX_assignedTask && !_taskActive) then {
		_bossAt = [-1, time + (OPEX_ambient_bossDelay select 0) + random ((OPEX_ambient_bossDelay select 1) - (OPEX_ambient_bossDelay select 0))] select (random 1 < OPEX_ambient_bossChance);
		if (OPEX_debug) then {diag_log text format ["[AMBIENT] new task, boss: %1", _bossAt > 0]};
	};
	if (!OPEX_assignedTask) then {_bossAt = -1};
	_taskActive = OPEX_assignedTask;

	if (OPEX_ambientSpawnHandlerLoop && {OPEX_playingPlayers isNotEqualTo []}) then {
		private _players = [count OPEX_playingPlayers, DD_playingPlayersTest] select (DD_playingPlayersTest > 0);

		// BOSS
		if (OPEX_ambient_bossEnabled && !DD_disableAmbientSpawnRed && {_bossAt > 0} && {time >= _bossAt} && {_players >= OPEX_ambient_bossMinPlayers}) then {
			_bossAt = -1;
			private _entry = createHashMapFromArray [["side", "enemy"], ["type", "Boss"], ["cost", OPEX_ambient_bossCost], ["state", "spawning"]];
			_entry set ["handle", [_entry] spawn Gemini_fnc_ambientBoss];
			OPEX_ambientEntries pushBack _entry;
		};

		// NORMAL SPAWN: one script at a time
		if ((time >= _nextAttempt) && {(OPEX_ambientEntries findIf {(_x get "state") == "spawning"}) == -1}) then {
			_nextAttempt = time + OPEX_ambient_interval;

			private _isEnemy = random 1 < OPEX_ambient_enemyChance;
			private _side = ["friend", "enemy"] select _isEnemy;
			private _types = [OPEX_ambient_friendTypes, OPEX_ambient_enemyTypes] select _isEnemy;
			private _budget = floor (if (_isEnemy)
				then {OPEX_ambient_enemyBudgetBase + OPEX_ambient_enemyBudgetPerPlayer * (_players - 1)}
				else {OPEX_ambient_friendBudgetBase + OPEX_ambient_friendBudgetPerPlayer * (_players - 1)});
			private _entries = OPEX_ambientEntries select {(_x get "side") == _side};
			private _used = 0;
			{_used = _used + (_x get "cost")} forEach _entries;

			// TYPES THAT FIT IN THE FREE BUDGET. The weight goes down when the type comes near its limit
			private _candidates = [];
			{
				_x params ["_name", "_cost", "_limit", "_weight"];
				private _count = {(_x get "type") == _name} count _entries;
				if (_name == "IED") then {_limit = _limit min (1 max (ceil (_players / OPEX_ambient_playersPerIED)))};
				if ((_count < _limit) && {_cost <= (_budget - _used)}) then {_candidates append [_x, _weight * (1 - _count / _limit)]};
			} forEach _types;

			private _disabled = [DD_disableAmbientSpawnBlue, DD_disableAmbientSpawnRed] select _isEnemy;
			if (!_disabled && {_candidates isNotEqualTo []}) then {
				(selectRandomWeighted _candidates) params ["_name", "_cost", "", "", "_function"];
				private _entry = createHashMapFromArray [["side", _side], ["type", _name], ["cost", _cost], ["state", "spawning"]];
				_entry set ["handle", [_entry] spawn (missionNamespace getVariable _function)];
				OPEX_ambientEntries pushBack _entry;
				if (OPEX_debug) then {diag_log text format ["[AMBIENT] try %1 %2 (cost %3) | players %4 | budget %5/%6 used", _side, _name, _cost, _players, _used, _budget]};
			};
		};
	};
};
