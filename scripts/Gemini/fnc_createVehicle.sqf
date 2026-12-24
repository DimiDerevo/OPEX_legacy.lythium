// example: _vehicle = ["Land_LampShabby_F", player, 90, true, "distance", false] call Gemini_fnc_createVehicle;

// EXECUTING ON SERVER ONLY
if (!isServer) exitWith {};
waitUntil {!isNil "OPEX_params_ready"};
waitUntil {OPEX_params_ready};

// GETTING ARGUMENTS
private ["_vehicleType"];
private _vehicleTypes = param [0, "B_QuadBike_01_F", ["", []]]; if (typeName _vehicleTypes == "ARRAY") then {_vehicleType = selectRandom _vehicleTypes} else {_vehicleType = _vehicleTypes};
private _position = param [1, [0,0,0], [[], objNull]]; if (typeName _position == "OBJECT") then {_position = position _position};
private _direction = param [2, random 360, [0]];
private _destroyable = param [3, true, [true]];
private _lifeTime = param [4, "distance", [""]];
private _canBeCarried = param [5, false, [false]];

// CREATING VEHICLE
// The object gets its final position in one frame, because the callers read this position immediately.
// Simulation and damage stay off for the first seconds, so a collision at the spawn point does no harm.
private _vehicle = objNull;
private _isItem = false;
isNil
	{
		_vehicle = createVehicle [_vehicleType, [_position select 0, _position select 1, 0], [], 0, "CAN_COLLIDE"];
		_vehicle enableSimulationGlobal false;
		_vehicle allowDamage false;
		_isItem = (!(_vehicle isKindOf "car")) && (!(_vehicle isKindOf "tank")) && (!(_vehicle isKindOf "air")) && (!(_vehicle isKindOf "ship"));
		_vehicle setDir _direction;
		_vehicle setPosATL [_position select 0, _position select 1, [0.25, 0] select _isItem];
		_vehicle setVectorUp (surfaceNormal _position);
	};

// SETTING VEHICLE NAME (REQUIRED FOR SEVERAL SCRIPTS)
if ((_vehicle isKindOf "car") || (_vehicle isKindOf "tank") || (_vehicle isKindOf "air") || (_vehicle isKindOf "ship")) then
	{
		private _emptyVehicleID = "OPEX_vehicle_" + (str (round (random 99999))); // example: "OPEX_vehicle_12345"
		[_vehicle, _emptyVehicleID] remoteExecCall ["Gemini_fnc_setVehicleVarName", 0, _vehicle];
	};

// SETTING VEHICLE
_vehicle setFuel (0.5 + (random 0.5));
[_vehicle, _destroyable, _isItem] spawn
	{
		params ["_vehicle", "_destroyable", "_isItem"];
		sleep 1;
		// the caller can turn or move the object after its creation, so it is aligned with the ground again
		if (isNull attachedTo _vehicle) then {_vehicle setVectorUp (surfaceNormal (getPosATL _vehicle))};
		_vehicle setDamage 0;
		sleep 1;
		if (_destroyable) then {_vehicle enableSimulationGlobal true};
		_vehicle setDamage 0;
		sleep 1;
		if (_destroyable) then {_vehicle allowDamage true; _vehicle setDamage 0};
		if (!(typeOf _vehicle in OPEX_friendly_drones)) then {_vehicle enableDynamicSimulation true};
		_vehicle setDamage 0;

		// SETTING ITEMS ON THE GROUND
		if (_isItem && {isNull attachedTo _vehicle}) then {_vehicle setPosATL [(getPosATL _vehicle) select 0, (getPosATL _vehicle) select 1, 0]};

		_vehicle setVariable ["OPEX_spawnDone", true]; // from now on the damage of the object stays (used by the save loader)
	};

// SETTING CARGO
clearWeaponCargoGlobal _vehicle;
clearMagazineCargoGlobal _vehicle;
clearItemCargoGlobal _vehicle;
clearBackpackCargoGlobal _vehicle;
// if (_vehicle isKindOf "air") then {_vehicle addBackpackCargoGlobal [selectRandom OPEX_friendly_parachutes, (_vehicle emptyPositions "cargo") + (_vehicle emptyPositions "driver") + (_vehicle emptyPositions "gunner")  + (_vehicle emptyPositions "commander")]};

// LOADING INTEL (RANDOMLY, IN ENEMY VEHICLES)
if (isNil "OPEX_civilian_vehicles") then {OPEX_civilian_vehicles = []};
if (isNil "OPEX_civilian_boats") then {OPEX_civilian_boats = []};
if ((typeOf _vehicle) in (OPEX_enemy_transportTrucks + OPEX_enemy_fuelTrucks + OPEX_enemy_transportCars + OPEX_enemy_combatCars + OPEX_enemy_boats + OPEX_enemy_armored + OPEX_civilian_vehicles + OPEX_civilian_boats)) then
	{
		[_vehicle, ["STR_action_searchVehicle", "white"], "\a3\ui_f\data\IGUI\Cfg\holdactions\holdAction_search_ca.paa", "\a3\ui_f\data\IGUI\Cfg\holdactions\holdAction_search_ca.paa", "(_target distance2D _this < 6) && (alive _target)", "(_target distance2D _this < 6) && (alive _target)", {}, {}, {_this call Gemini_fnc_searchVehicle}, {}, [], 10, 0, false, false, false] remoteExec ["Gemini_fnc_holdActionAdd", 0, _vehicle];
		private _intelProbability = 0;
		if ((typeOf _vehicle) in (OPEX_enemy_transportTrucks + OPEX_enemy_fuelTrucks + OPEX_enemy_transportCars + OPEX_enemy_combatCars + OPEX_enemy_boats + OPEX_enemy_armored)) then {_intelProbability = 15} else {_intelProbability = 3};
		if (round (random 100) <= _intelProbability) then {_vehicle setVariable ["intel", round (random 25), true]} else {_vehicle setVariable ["intel", 0, true]};
	};

[_vehicle] call Gemini_fnc_setVehicleLoadout;
if (_vehicle isKindoF "LOP_Nissan_PKM_base") then {_vehicle addMagazinesTurret ["rhs_mag_762x54mm_100", [0], random [2, 4, 7]]};

// INITIALIZING MUSIC RECEIVER
if ((_vehicle isKindOf "landVehicle") || (_vehicle isKindOf "air") || (_vehicle isKindOf "ship") || (_vehicle isKindOf "tank")) then {waitUntil {!isNil "Gemini_fnc_vehicleMusicReceiver_initVehicle"}; 0 = [_vehicle] spawn Gemini_fnc_vehicleMusicReceiver_initVehicle};

// SETTING IF VEHICLE CAN BE CARRIED OR NOT (FOR SMALL OBJECTS)
_vehicle setVariable ["R3F_LOG_disabled", _canBeCarried, true];

// DEBUGGING
if ((OPEX_debug) && (!isNil "_vehicle")) then {
	private _markerColor = "Default";
	if ((_vehicle isKindOf "air") || (_vehicle isKindOf "tank") || (_vehicle isKindOf "car") || (_vehicle isKindOf "ship")) then {_markerColor = "ColorBlack"} else {_markerColor = "ColorGrey"};
	[[format ["OPEX_marker_%1", random 100000], getPosATL _vehicle, "ICON", "mil_dot", [0.8, 0.8], 0, "Solid", _markerColor, 1, ""], "zeus", _lifeTime, _vehicle] spawn Gemini_fnc_createMarker2;
};

// DELETING VEHICLE WHEN USELESS
[_vehicle, _lifeTime] call Gemini_fnc_setLifeTime;

// RETURNING CREATED VEHICLE
_vehicle