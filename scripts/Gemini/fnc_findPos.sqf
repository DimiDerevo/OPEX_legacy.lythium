/*
	AUTHOR :
		Gemini (gemini.69@free.fr)

	DESCRIPTION :
		This script allows to find a random position according to several parameters.

	SYNTAX :
		<position> = [<type>, <center>, <minDistance>, <maxDistance>, <space>, <maxGrad>, <checkPlayers>] call Gemini_fnc_findPos;

	PARAMETERS :
		<type>			(STRING or ARRAY of STRING)		the required position type
		<center>		(ARRAY or OBJECT)				the position or object we are starting the research
		<minDistance>	(NUMBER)						the minimum distance from center
		<maxDistance>	(NUMBER)						the maximim distance from center
		<space>			(NUMBER)						the minimum distance from any object
		<maxGrad>		(NUMBER)						the maximum terrain gradient (land types only) - default: 0.3
		<checkPlayers>	(BOOL)							true: the position is at least OPEX_spawnDistanceMini from each playing player
														default: true if <maxDistance> is 50 or more. A shorter search is a detail of a place that the caller already checked

	RETURNED VALUE :
		A valid [X, Y, Z] position (or [0,0,0] if no valid position has been found)

	EXAMPLES :
		_position = ["land", player, 0, 250, 5] call Gemini_fnc_findPos; // any land position around player (inside a radius of 250 meters and at least 5 meters from any object)
		_position = ["overwatch", player, 100, 500] call Gemini_fnc_findPos; // any overwatch position around player (inside a radius of 500 meters and at least far from 100 meters)
		_position = [["city", "village"], player, 0, 1000] call Gemini_fnc_findPos; // any city or village around player (inside a radius of 1000 meters)
*/

// GETTING PARAMETERS
private _type = param [0, "land", ["", []]];
private _center = param [1, OPEX_mapCenter, [objNull, []]]; if (typeName _center isEqualTo "OBJECT") then {_center = position _center};
private _minDistance = param [2, OPEX_spawnDistanceMini, [0]];
private _maxDistance = param [3, OPEX_spawnDistanceMaxi, [0]];
private _space = param [4, 0, [0]];
private _maxGrad = param [5, 0.3, [0]];
private _checkPlayers = param [6, _maxDistance >= 50, [true]];
if (count _center == 2) then {_center = _center + [0]};

// INITIALIZING MAIN VARIABLES
private _position = [0,0,0];
private _validPos = [0,0,0];
private _attempts = 0;
private _maxAttempts = 100;

// THE FULL SEARCH AREA IS TOO CLOSE TO A PLAYER: NO POSITION CAN BE VALID
if (_checkPlayers && {(OPEX_playingPlayers findIf {(_x distance2D _center) + _maxDistance <= OPEX_spawnDistanceMini}) != -1}) then {_maxAttempts = 0};

// DEFINING CONDITIONS (they read _position, and each one runs only if the type needs it)
private _isInRange = {((_position distance2D _center) >= _minDistance) && ((_position distance2D _center) <= _maxDistance)};
private _isInSafeArea = {(OPEX_locations_safe findIf {_this inArea _x}) != -1};
private _isFarFromPlayers = {!_checkPlayers || {!([_position, OPEX_spawnDistanceMini] call Gemini_fnc_isPlayerNearby)}};
private _isAllowed = {(call _isInRange) && {!(_position call _isInSafeArea)} && {call _isFarFromPlayers}};
private _isFarRoad = {([_position nearRoads 100] call Gemini_fnc_sanitizeRoads) isEqualTo []};

switch (true) do
	{
		// ANY FREE POSITION ON THE GROUND
		case (_type in ["any", "land", "land_isolated", "land_noRoad"]):
			{
				private _isLand = _type != "any";
				private _fallback = [0,0,0];
				private _blocked = 0;

				// a short search that starts in the safe area stays possible (example: a unit in the base)
				private _forbiddenAreas = if ((_maxDistance < OPEX_spawnDistanceMini) && {_center call _isInSafeArea}) then {[]} else {OPEX_locations_safe};

				private _extraConditions = switch _type do
					{
						case "land_isolated"	:	{{(call _isFarRoad) && {(nearestTerrainObjects [_position, ["House","Building"], 50, false]) isEqualTo []}}};
						case "land_noRoad"		:	{{([_position nearRoads 25] call Gemini_fnc_sanitizeRoads) isEqualTo []}};
						default						{{true}};
					};

				while {(_validPos isEqualTo [0,0,0]) && (_attempts < _maxAttempts)} do
					{
						_attempts = _attempts + 1;
						_position = [_center, _minDistance, _maxDistance, [0, _space] select _isLand, 0, [0, _maxGrad] select _isLand, 0, _forbiddenAreas, [[0,0,0],[0,0,0]]] call BIS_fnc_findSafePos;

						// a result with 3 elements is the default position: 3000 random points failed, so a new call is useless
						if (count _position == 3) exitWith {};
						_position pushBack 0;

						if ((call _isFarFromPlayers) && {!_isLand || {!(_position call Gemini_fnc_isInsideBuilding)}} && {call _extraConditions}) then
							{
								// BIS_fnc_findSafePos sees only terrain objects, so vehicles, units and placed objects are checked here
								if (_isLand && {_space > 0} && {(nearestObjects [_position, ["House", "Building", "AllVehicles", "ThingX"], _space, true]) isNotEqualTo []})
									then
										{
											_fallback = _position;
											_blocked = _blocked + 1;
											if (_blocked >= 20) then {_validPos = _fallback}; // a crowded area: a tight position is better than no position
										}
									else {_validPos = _position};
							};
					};
				if (_validPos isEqualTo [0,0,0]) then {_validPos = _fallback};
			};

		// HIGH POSITION WITH A VIEW OF THE CENTER
		case (_type isEqualTo "overwatch"):
			{
				while {(_validPos isEqualTo [0,0,0]) && (_attempts < _maxAttempts)} do
					{
						_attempts = _attempts + 1;
						_position = [_center, _maxDistance, _minDistance, 5] call BIS_fnc_findOverwatch;
						if ((_position distance2D _center) < 1) exitWith {}; // the function returns the center if it finds nothing
						_position = [_position select 0, _position select 1, 0];
						if ((call _isAllowed) && {call _isFarRoad}) then {_validPos = _position};
					};
			};

		// NATURAL PLACES
		case (_type in ["forest", "hill"]):
			{
				private _isForest = _type == "forest";
				private _expression = ["(1 + hills) * (1 - sea)", "(1 + forest + trees) * (1 - sea) * (1 - houses)"] select _isForest;
				while {(_validPos isEqualTo [0,0,0]) && (_attempts < _maxAttempts)} do
					{
						_attempts = _attempts + 1;
						private _places = selectBestPlaces [_center, _maxDistance, _expression, _maxDistance / 10, 1];
						if (_places isNotEqualTo []) then
							{
								_position = _places select 0 select 0;
								_position = [_position select 0, _position select 1, 0];
								if ((call _isAllowed) && {call _isFarRoad} && {!_isForest || {((_position isFlatEmpty [-1, -1, 0.3, 1 max _space * 0.1, -1]) isNotEqualTo []) && {(nearestTerrainObjects [_position, ["House","Building"], 100, false]) isEqualTo []}}}) then {_validPos = _position};
							};
					};
			};

		// WATER
		case (_type isEqualTo "water"):
			{
				while {(_validPos isEqualTo [0,0,0]) && (_attempts < _maxAttempts)} do
					{
						_attempts = _attempts + 1;
						_position = _center getPos [_minDistance + (random ((_maxDistance - _minDistance) max 0)), random 360];
						_position = [_position select 0, _position select 1, 0];
						if ((surfaceIsWater _position) && {call _isAllowed} && {[_position, _space] call Gemini_fnc_isEmptyPos}) then {_validPos = _position};
					};
			};

		// ROADS, BUILDINGS AND LOCATIONS: ONE LIST OF CANDIDATES, THEN RANDOM ITEMS FROM IT
		default
			{
				private _isRoad = _type isEqualTo "road";
				private _candidates = [];
				if (_maxAttempts > 0) then
					{
						{
							_candidates append (switch _x do
								{
									case "road"		:	{_center nearRoads _maxDistance};
									case "building"	:	{[_center, _maxDistance] call Gemini_fnc_findBuildings};
									case "city"		:	{OPEX_locations_cities inAreaArray [_center, _maxDistance, _maxDistance]};
									case "village"	:	{OPEX_locations_villages inAreaArray [_center, _maxDistance, _maxDistance]};
									case "industry"	:	{OPEX_locations_industrial inAreaArray [_center, _maxDistance, _maxDistance]};
									case "military"	:	{OPEX_locations_military inAreaArray [_center, _maxDistance, _maxDistance]};
									case "isolated"	:	{OPEX_locations_isolated inAreaArray [_center, _maxDistance, _maxDistance]};
									default				{[]};
								});
						} forEach ([_type, [_type]] select (_type isEqualType ""));
					};
				while {(_validPos isEqualTo [0,0,0]) && (_attempts < _maxAttempts) && (_candidates isNotEqualTo [])} do
					{
						private _candidate = _candidates deleteAt (floor (random (count _candidates)));
						_position = position _candidate;
						if ((call _isInRange) && {!_isRoad || {([[_candidate]] call Gemini_fnc_sanitizeRoads) isNotEqualTo []}}) then
							{
								_attempts = _attempts + 1;
								if ((call _isAllowed) && {!_isRoad || {!(_position call Gemini_fnc_isInsideBuilding)}}) then {_validPos = _position};
							};
					};
			};
	};

// DEBUGGING
if (OPEX_debug) then
	{
		diag_log text format ["[findPos.sqf called from: %9] Searching for position of type '%1', %2, %3 attempts | args: [%4, %5, %6, %7, %8]", _type, _validPos, _attempts, _type, _center, _minDistance, _maxDistance, _space, _fnc_scriptNameParent];
	};

// RETURNING FOUND POSITION
_validPos