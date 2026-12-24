// ===============================================================================
// AMBIENT SPAWN SETTINGS
// The controllers read these values at each step. A change in the debug console (server) works at once.
// N = number of players outside the base.
// ===============================================================================

// BUDGET: the sum of the costs of all ambient groups and sites. Budget = base + perPlayer * (N - 1)
OPEX_ambient_enemyBudgetBase = 10;
OPEX_ambient_enemyBudgetPerPlayer = 1;
OPEX_ambient_friendBudgetBase = 6;
OPEX_ambient_friendBudgetPerPlayer = 0.5;

// TIME (seconds)
OPEX_ambient_interval = 60;			// time between two successful spawns
OPEX_ambient_retryInterval = 20;	// time to the next attempt after a failed one (example: no valid position)
OPEX_ambient_cooldown = 300;		// a destroyed group or site keeps its cost for this time

// CHANCE THAT AN ATTEMPT IS AN ENEMY ONE (0 to 1), the rest is friendly
OPEX_ambient_enemyChance = 0.9;

// TYPES: [name, cost (about the number of units), limit, weight, function]
OPEX_ambient_enemyTypes = [
	["Patrol",			4,	3,	1.0,	"Gemini_fnc_ambientEnemyPatrols2"],
	["Bivouac",			4,	1,	0.8,	"Gemini_fnc_ambientEnemyBivouacs2"],
	["Ambush",			10,	1,	0.5,	"Gemini_fnc_ambientEnemyAmbushes2"],
	["Cache",			6,	1,	0.3,	"Gemini_fnc_ambientEnemyCaches2"],
	["Garrison",		15,	1,	0.3,	"Gemini_fnc_ambientEnemyGarrisons2"],
	["Roadblock",		10,	1,	0.3,	"Gemini_fnc_ambientEnemyRoadblocks2"],
	["Reinforcement",	5,	2,	0.5,	"Gemini_fnc_ambientEnemyReinforcements2"],
	["IED",				0,	5,	0.5,	"Gemini_fnc_ambientEnemyIEDs2"]
];
OPEX_ambient_friendTypes = [
	["Patrol",			6,	2,	0.8,	"Gemini_fnc_ambientFriendlyPatrols2"],
	["Roadblock",		9,	1,	0.1,	"Gemini_fnc_ambientFriendlyRoadblocks2"],
	["Air",				2,	1,	0.1,	"Gemini_fnc_ambientFriendlyAir2"]
];
OPEX_ambient_playersPerIED = 5; // 1 IED for each 5 players (at least 1, at most the limit above)

// BOSSES: at most one for each task
OPEX_ambient_bossEnabled = true;
OPEX_ambient_bossChance = 0.35;
OPEX_ambient_bossMinPlayers = 6;
OPEX_ambient_bossCost = 8;
OPEX_ambient_bossDelay = [300, 1200];	// the boss comes in this time after the start of the task (minimum, maximum)
OPEX_ambient_bossTypes = ["humvee", 25, "mortar", 25, "manpads", 20, "aaGun", 20, "armored", 10];

// CIVILIANS: maximum = base + perPlayer * (N - 1)
OPEX_ambient_civBase = 20;
OPEX_ambient_civPerPlayer = 2;
OPEX_ambient_civCarsBase = 3;
OPEX_ambient_civCarsPerPlayer = 0.31;

// ENEMY SKILL: [minimum, middle, maximum]
OPEX_enemy_skillAccuracy = [0.10, 0.15, 0.20];
OPEX_enemy_skillAccuracyElite = [0.20, 0.25, 0.30];	// marksmen and boss crews
OPEX_enemy_skillShake = [0.10, 0.20, 0.30];
OPEX_enemy_skillSpotTime = [0.40, 0.55, 0.70];
OPEX_enemy_skillCourage = [0.50, 0.70, 0.90];
